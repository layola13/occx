(* Cli completeness deepening round 72: live-test
   helper-body brace-group surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-71 transcribed the helper definitions,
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
   comma and paren-group surfaces, but no round
   registered every opening brace the 141 helper fns
   themselves spell in-body as one surface -- round 52
   entered only the 380 block braces and reconciled
   the other 107 in prose, bracket groups got round
   53 and paren groups round 71, so the brace spine
   was the last delimiter layer without its own
   registry.  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their parent
   and counted in their own row, closure bodies
   included, attribute spans and the helper's own
   body brace excluded; fn census reconciles exactly
   565 = 424 cases + 141 helpers, row set and order
   equal the round-20 Helper_fn set and the round-71
   rows with async agreement; extractor validated
   against known totals ? 580, @ 1, ::-era totals
   588 let, 191 await, 10 Self, 196 if, 88 else,
   1,245 semicolons and 1,631 commas): 487 entries
   in 62 helpers, the other 79 spelling no opening
   brace in-body.  Async-led: 35 of 55 async helpers
   carry 389 entries against 27 of 86 sync carrying
   98.  Domains integration 408/39, exec 56/15,
   doctor 7/3, support 16/5; 39 files define helpers,
   24 carry entries; max 131 in daemon_startup, then
   worktree_start_and_fork 112 -- the two hold 243
   of the 487.  The kind is the syntactic seat of the
   opening brace (the fourteen round-52 block kinds
   plus json object, struct literal/pattern, insta
   settings, use group and nested fn), the subject
   the introducer or head name, the detail the
   round-52 form for blocks and fields:<n>[t] (top-
   level field count, t for a trailing comma),
   keys:<name> or items:<n> for the non-block seats,
   the int the brace depth of the opening brace
   inside the helper body (0 at body top level;
   struct and json! braces count, so it is syntactic
   nesting, not block nesting alone).  Head names
   and counts only, no fixture values.

   - Block seats 380 in 53 helpers reproduce round
     52 term for term (kind, subject, detail and
     depth sequence per helper): If_block 193 in 34,
     Else_block 41 in 10, For_block 25 in 14,
     Closure_block 25 in 8, Async_block 17 in 11,
     Arm_block 16 in 7, Match_block 15 in 10,
     Let_else_block 14 in 8, Loop_block 10 in 7,
     While_block 9 in 7, Macro_block 8 in 6,
     Plain_block 4 in 3, Unsafe_block 2 in 2 and
     the one Impl_block (Drop in
     worktree_start_and_fork).
   - Non-block seats 107 in 30 helpers, the layer
     round 52 only reconciled: Json_object 76 in
     16 (fields:1 21, fields:2 counting trailing
     22, widest fields:12, two empty objects;
     depths 0/1/2/3/4/7 as 22/23/18/7/5/1, the
     depth-7 one the interpolated (flag) key in
     daemon_startup), Struct_literal 27 in 16
     (Self 6, TerminalSize 4, MarketplaceConfig-
     Update and TurnCompletedEvent 2 each, widest
     fields:11t; 19 at depth 0), and exactly one
     each of Struct_pattern (SpawnedProcess,
     fields:4, the let destructuring in run_probe),
     Insta_settings (with_settings,
     keys:snapshot_path), Use_group (base64,
     items:2) and Nested_fn (drop, the Drop impl's
     fn brace entered in its parent row while its
     interior counts in its own row).
   - 64 distinct subjects (if 193, json 76, else
     41, for 25), 84 distinct details (cond:plain
     61, form:else 41, fields:1 23 across json and
     struct seats).  Brace depth 0/1/2/3/4/5/6/7/8
     as 162/147/73/30/39/22/6/7/1.  Kinds per
     helper: 79 none, 26 one, 12 two, 9 three, 10
     four, 1 five, 1 six, 1 seven, and the scenario
     helpers at 14 and 15 kinds.
   - Recheck of rounds 52/71 against this extractor
     (registered, earlier rounds not rewritten):
     the 487 opening braces reconcile exactly as
     380 block + 76 json + 27 struct-literal + 1
     struct-pattern + 1 insta settings + 1 use-group
     + 1 nested-fn, reproducing round 52's prose
     reconciliation term for term, and row set,
     order and async flags reproduce round 71
     exactly.  Extractor deviations found and fixed
     this round: a comparison against a capitalised
     variant (initial == InitialDaemon::Missing) and
     against a string literal first read as struct
     literals until a comparison guard was required,
     and single-field shorthand structs (UnixSocket
     and GlobPattern) first missed until end-of-
     interior was accepted as a field terminator.
     The brace layer is the unregistered surface:
     487 opening braces no round registered as one
     surface, in particular the 107 non-block seats
     outside every block taxonomy.  Goldens cross-
     check the row set against the round-20
     Helper_fn registry and the round-71 rows (exact
     set and order equality on file/name/line, async
     agreement), pin the block subsequence against
     round 52 per helper, and pin every kind,
     subject and shape, per-domain splits and
     depths.  Nothing here runs a test; live replay
     of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper brace data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_brace_kind =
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
  | Json_object
  | Struct_literal
  | Struct_pattern
  | Insta_settings
  | Use_group
  | Nested_fn

type helper_brace_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_brace_case = {
  hbrace_file : string;
  hbrace_name : string;
  hbrace_line : int;
  hbrace_async : bool;
  hbrace_entries :
    (helper_brace_kind * string * string * int) list;
      (* kind, introducer or head name, form or
         fields:<n>[t] detail, brace depth, in body
         order *)
}

let hbrace file name line async_ entries =
  {
    hbrace_file = file;
    hbrace_name = name;
    hbrace_line = line;
    hbrace_async = async_;
    hbrace_entries = entries;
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

let live_helper_brace_cases =
  [


    (* cli/tests/app_server.rs *)
    hbrace "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hbrace "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(If_block, "if", "cond:and+has-else", 0); (Else_block, "else",
       "form:else", 0); (For_block, "for", "iter:array-literal", 0);
       (For_block, "for", "iter:array-literal", 0); (If_block, "if",
       "cond:cfg+has-else", 0); (If_block, "if",
       "cond:else-if+cfg+has-else", 0); (Else_block, "else",
       "form:else", 0); (Json_object, "json", "fields:3", 0); (If_block,
       "if", "cond:and", 0); (If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:plain", 1); (For_block, "for",
       "iter:array-literal", 2); (Match_block, "initial", "arms:2", 0);
       (Match_block, "initial", "arms:2", 0); (Arm_block, "initial",
       "parent:match", 1); (If_block, "if", "cond:plain", 0); (If_block,
       "if", "cond:plain", 1); (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:let", 1); (If_block, "if", "cond:plain",
       1); (If_block, "if", "cond:plain", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hbrace "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(If_block, "if", "cond:cfg+has-else", 0); (Else_block, "else",
       "form:else", 0); (Plain_block, "block", "ctx:stmt", 0);
       (If_block, "if", "cond:plain", 0); (Struct_literal, "Self",
       "fields:3t", 0)];
    hbrace "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hbrace "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hbrace "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hbrace "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(If_block, "if", "cond:let", 0); (If_block, "if", "cond:let",
       0)];
    hbrace "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Unsafe_block, "unsafe", "form:unsafe", 0)];
    hbrace "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Loop_block, "loop", "form:loop", 0); (If_block, "if",
       "cond:negated+or", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hbrace "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hbrace "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(If_block, "if", "cond:or", 0); (Struct_literal, "Self",
       "fields:4t", 0)];
    hbrace "cli/tests/cloud_config.rs" "new" 105 true
      [(Let_else_block, "Some", "diverge:return", 0); (Json_object,
       "json", "fields:1t", 0); (Json_object, "json", "fields:1t", 1);
       (Json_object, "json", "fields:3t", 2)];
    hbrace "cli/tests/cloud_config.rs" "command" 142 false [];
    hbrace "cli/tests/cloud_config.rs" "output" 160 true [];
    hbrace "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hbrace "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Closure_block, "contents", "form:closure+typed", 0);
       (Json_object, "json", "fields:1", 1); (Json_object, "json",
       "fields:3", 2); (Json_object, "json", "fields:2t", 0)];
    hbrace "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hbrace "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(If_block, "if", "cond:let", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hbrace "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Async_block, "async", "form:async", 0); (While_block, "while",
       "cond:negated", 1); (Struct_literal,
       "RemoteAppServerConnectArgs", "fields:8t", 0); (Struct_literal,
       "UnixSocket", "fields:1", 1); (Struct_literal, "ThreadStart",
       "fields:2t", 0); (Struct_literal, "Self", "fields:6t", 0)];
    hbrace "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hbrace "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(For_block, "for", "iter:array-literal", 0)];
    hbrace "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(If_block, "if", "cond:plain", 0); (If_block, "if",
       "cond:has-else", 0); (Else_block, "else", "form:else", 0);
       (If_block, "if", "cond:has-else", 0); (If_block, "if",
       "cond:else-if+has-else", 0); (If_block, "if",
       "cond:else-if+has-else", 0); (Else_block, "else", "form:else",
       0); (If_block, "if", "cond:has-else", 0); (If_block, "if",
       "cond:else-if+let+has-else", 0); (If_block, "if",
       "cond:else-if+has-else", 0); (If_block, "if",
       "cond:else-if+matches+and+or+has-else", 0); (If_block, "if",
       "cond:else-if+has-else", 0); (Else_block, "else", "form:else",
       0); (If_block, "if", "cond:has-else", 0); (If_block, "if",
       "cond:else-if+has-else", 0); (Else_block, "else", "form:else",
       0); (If_block, "if", "cond:negated+and", 0); (For_block, "for",
       "iter:array-literal", 0); (If_block, "if", "cond:plain", 0);
       (If_block, "if", "cond:matches", 0); (Closure_block, "key",
       "form:closure", 1); (If_block, "if", "cond:matches+or", 0);
       (If_block, "if", "cond:cfg+has-else", 1); (Else_block, "else",
       "form:else", 1); (If_block, "if", "cond:plain", 1); (If_block,
       "if", "cond:has-else", 2); (Else_block, "else", "form:else", 2);
       (Async_block, "async", "form:async", 0); (If_block, "if",
       "cond:matches+and+or+has-else", 1); (If_block, "if",
       "cond:plain", 2); (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:has-else", 1); (If_block, "if",
       "cond:else-if+matches+has-else", 1); (If_block, "if",
       "cond:plain", 2); (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1); (If_block, "if",
       "cond:else-if+has-else", 1); (If_block, "if",
       "cond:else-if+has-else", 1); (If_block, "if", "cond:plain", 2);
       (If_block, "if", "cond:else-if+has-else", 1); (If_block, "if",
       "cond:else-if+has-else", 1); (If_block, "if",
       "cond:else-if+has-else", 1); (If_block, "if", "cond:has-else",
       2); (Else_block, "else", "form:else", 2); (If_block, "if",
       "cond:else-if+has-else", 1); (If_block, "if",
       "cond:else-if+has-else", 1); (If_block, "if",
       "cond:else-if+and+or+has-else", 1); (If_block, "if", "cond:let",
       2); (If_block, "if", "cond:else-if+has-else", 1); (If_block,
       "if", "cond:else-if+has-else", 1); (If_block, "if",
       "cond:and+has-else", 2); (Else_block, "else", "form:else", 2);
       (Match_block, "command", "arms:4", 2); (If_block, "if",
       "cond:has-else", 2); (Else_block, "else", "form:else", 2);
       (If_block, "if", "cond:has-else", 3); (Else_block, "else",
       "form:else", 3); (If_block, "if", "cond:else-if+has-else", 1);
       (If_block, "if", "cond:else-if+has-else", 1); (Else_block,
       "else", "form:else", 1); (If_block, "if", "cond:has-else", 2);
       (Json_object, "json", "fields:3", 3); (Json_object, "json",
       "fields:8", 4); (Json_object, "json", "fields:3", 3);
       (Json_object, "json", "fields:3", 4); (Else_block, "else",
       "form:else", 2); (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2); (If_block, "if",
       "cond:cfg+and+has-else", 1); (Else_block, "else", "form:else",
       1); (Struct_literal, "TerminalSize", "fields:2t", 1); (If_block,
       "if", "cond:has-else", 1); (Else_block, "else", "form:else", 1);
       (Async_block, "async", "form:async", 1); (Loop_block, "loop",
       "form:loop", 2); (Macro_block, "select", "form:macro", 3);
       (Arm_block, "select", "parent:macro", 4); (Let_else_block,
       "Some", "diverge:break", 3); (If_block, "if", "cond:plain", 3);
       (For_block, "for", "iter:borrow", 3); (If_block, "if",
       "cond:negated+and", 4); (If_block, "if", "cond:and", 3);
       (If_block, "if", "cond:let+and+has-else", 3); (If_block, "if",
       "cond:and", 4); (If_block, "if", "cond:negated", 5);
       (Closure_block, "part", "form:closure", 4); (If_block, "if",
       "cond:and+or", 4); (If_block, "if", "cond:plain", 4); (If_block,
       "if", "cond:plain", 5); (If_block, "if", "cond:and", 5);
       (If_block, "if", "cond:and+or", 5); (If_block, "if", "cond:and",
       4); (If_block, "if", "cond:has-else", 5); (Else_block, "else",
       "form:else", 5); (If_block, "if", "cond:and+has-else", 4);
       (Else_block, "else", "form:else", 4); (If_block, "if",
       "cond:else-if+and", 3); (If_block, "if", "cond:plain", 4);
       (If_block, "if", "cond:matches", 4); (If_block, "if",
       "cond:plain", 4); (If_block, "if", "cond:plain", 4);
       (Insta_settings, "with_settings", "keys:snapshot_path", 5);
       (Plain_block, "block", "ctx:arg+macro:with_settings", 5);
       (If_block, "if", "cond:has-else", 4); (If_block, "if",
       "cond:has-else", 5); (Else_block, "else", "form:else", 5);
       (If_block, "if", "cond:plain", 6); (If_block, "if",
       "cond:and+has-else", 7); (Else_block, "else", "form:else", 7);
       (Json_object, "json", "fields:1", 7); (If_block, "if",
       "cond:else-if+has-else", 4); (If_block, "if",
       "cond:else-if+has-else", 4); (Use_group, "base64", "items:2", 5);
       (Let_else_block, "Some", "diverge:continue", 5); (For_block,
       "for", "iter:array-literal", 5); (Loop_block, "loop",
       "form:loop", 6); (If_block, "if", "cond:let+and", 7); (If_block,
       "if", "cond:plain", 8); (If_block, "if", "cond:else-if+has-else",
       4); (If_block, "if", "cond:else-if+has-else", 4); (If_block,
       "if", "cond:else-if+let+has-else", 4); (If_block, "if",
       "cond:else-if+has-else", 4); (If_block, "if",
       "cond:else-if+has-else", 4); (If_block, "if", "cond:else-if", 4);
       (If_block, "if", "cond:negated", 5); (If_block, "if",
       "cond:matches+and", 1); (If_block, "if", "cond:let+and", 0);
       (If_block, "if", "cond:let", 0); (Let_else_block, "array",
       "diverge:anyhow::bail", 1); (Match_block, "mode", "arms:3", 1);
       (For_block, "for", "iter:array-literal", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hbrace "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hbrace "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hbrace "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(For_block, "for", "iter:array-literal", 0)];
    hbrace "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(For_block, "for", "iter:array-literal", 0)];
    hbrace "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hbrace "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Plain_block, "block", "ctx:stmt", 0); (If_block, "if",
       "cond:plain", 0); (For_block, "for", "iter:array-literal", 0);
       (Plain_block, "block", "ctx:nested", 1); (Struct_literal, "Self",
       "fields:6t", 0)];
    hbrace "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hbrace "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hbrace "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Json_object, "json", "fields:2t", 0); (Json_object, "json",
       "fields:1", 1); (Json_object, "json", "fields:1", 1);
       (Json_object, "json", "fields:1t", 0); (Json_object, "json",
       "fields:4t", 0); (If_block, "if", "cond:matches+negated", 0);
       (Match_block, "change", "arms:3", 1); (If_block, "if",
       "cond:matches", 1); (Json_object, "json", "fields:4t", 1);
       (If_block, "if", "cond:matches+has-else", 1); (Else_block,
       "else", "form:else", 1); (Match_block, "change", "arms:2", 0);
       (If_block, "if", "cond:matches+has-else", 0); (Else_block,
       "else", "form:else", 0); (Closure_block, "_",
       "form:closure+typed+move", 0); (Match_block, "change", "arms:3",
       1); (Json_object, "json", "fields:1t", 1); (Json_object, "json",
       "fields:1", 2)];
    hbrace "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hbrace "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hbrace "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Loop_block, "loop", "form:loop", 0); (Macro_block, "select",
       "form:macro", 1); (Arm_block, "select", "parent:macro", 2);
       (Let_else_block, "Some", "diverge:break", 3); (Arm_block,
       "select", "parent:macro", 2); (Let_else_block, "Some",
       "diverge:break", 3)];
    hbrace "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hbrace "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Loop_block, "loop", "form:loop", 0); (If_block, "if",
       "cond:plain", 1); (If_block, "if", "cond:plain", 1)];
    hbrace "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Closure_block, "metric", "form:closure", 0); (Closure_block,
       "point", "form:closure", 0); (Closure_block, "expected_key",
       "form:closure+tuple", 1); (Closure_block, "actual",
       "form:closure", 2)];

    (* cli/tests/features.rs *)
    hbrace "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hbrace "cli/tests/login.rs" "codex_command" 33 false [];
    hbrace "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hbrace "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hbrace "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hbrace "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hbrace "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hbrace "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hbrace "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Struct_literal, "MarketplaceConfigUpdate", "fields:4t", 0)];
    hbrace "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hbrace "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hbrace "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hbrace "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hbrace "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hbrace "cli/tests/mcp_login.rs" "new" 41 true [];
    hbrace "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(If_block, "if", "cond:has-else", 0); (Else_block, "else",
       "form:else", 0); (Struct_literal, "Self", "fields:3t", 0)];
    hbrace "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Json_object, "json", "fields:8t", 0); (If_block, "if",
       "cond:has-else", 1); (Else_block, "else", "form:else", 1);
       (Closure_block, "request", "form:closure+typed+move", 0);
       (Json_object, "json", "fields:4t", 0)];
    hbrace "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(If_block, "if", "cond:let", 0); (Json_object, "json",
       "fields:3t", 0)];
    hbrace "cli/tests/mcp_login.rs" "start" 136 true
      [(Match_block, "await", "arms:2", 0); (Arm_block, "await",
       "parent:match", 1); (If_block, "if", "cond:let", 2);
       (Struct_literal, "Login", "fields:4t", 0)];
    hbrace "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Async_block, "async", "form:async", 0); (Loop_block, "loop",
       "form:loop", 1); (If_block, "if", "cond:plain", 2); (If_block,
       "if", "cond:plain", 2)];
    hbrace "cli/tests/mcp_login.rs" "callback" 201 false [];
    hbrace "cli/tests/mcp_login.rs" "finish" 212 true
      [(Async_block, "async", "form:async", 0)];
    hbrace "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(If_block, "if", "cond:let", 0); (Macro_block,
       "allow_duplicates", "form:macro", 0); (If_block, "if",
       "cond:let", 0); (Json_object, "json", "fields:8t", 0)];

    (* cli/tests/plugin_cli.rs *)
    hbrace "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hbrace "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hbrace "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hbrace "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Struct_literal, "MarketplaceConfigUpdate", "fields:4t", 0)];
    hbrace "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hbrace "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hbrace "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hbrace "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hbrace "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(For_block, "for", "iter:call", 0); (If_block, "if",
       "cond:plain", 1); (If_block, "if", "cond:and", 1); (If_block,
       "if", "cond:negated", 1)];
    hbrace "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hbrace "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hbrace "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hbrace "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hbrace "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Closure_block, "index", "form:closure", 0); (Json_object,
       "json", "fields:2t", 1); (Json_object, "json", "fields:2", 2);
       (Json_object, "json", "fields:2", 0)];
    hbrace "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(For_block, "for", "iter:array-literal", 0)];
    hbrace "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Json_object, "json", "fields:6", 0); (Json_object, "json",
       "fields:5", 1); (Json_object, "json", "fields:0", 2);
       (Json_object, "json", "fields:2", 0); (Json_object, "json",
       "fields:1", 1); (Struct_literal, "Self", "fields:3t", 0)];
    hbrace "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Json_object, "json", "fields:2", 0); (Json_object, "json",
       "fields:2", 1); (Json_object, "json", "fields:2", 2);
       (Json_object, "json", "fields:9", 0); (Json_object, "json",
       "fields:2", 1)];
    hbrace "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hbrace "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hbrace "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Json_object, "json", "fields:2", 0); (Json_object, "json",
       "fields:9", 1); (Json_object, "json", "fields:2", 2)];

    (* cli/tests/queue.rs *)
    hbrace "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hbrace "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Json_object, "json", "fields:2t", 0); (Json_object, "json",
       "fields:2t", 1); (Match_block, "response", "arms:3", 0);
       (Json_object, "json", "fields:2t", 1); (Json_object, "json",
       "fields:1t", 2); (Json_object, "json", "fields:3t", 3);
       (Json_object, "json", "fields:2t", 1); (Json_object, "json",
       "fields:2", 2); (Json_object, "json", "fields:2t", 1);
       (Json_object, "json", "fields:2t", 2); (If_block, "if",
       "cond:matches", 0); (Json_object, "json", "fields:1", 1);
       (Json_object, "json", "fields:1", 2); (Json_object, "json",
       "fields:2", 3); (Json_object, "json", "fields:1", 4);
       (Json_object, "json", "fields:1", 1); (Json_object, "json",
       "fields:2", 2); (For_block, "for", "iter:array-literal", 1)];
    hbrace "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Async_block, "async", "form:async+move", 0); (If_block, "if",
       "cond:has-else", 0); (Else_block, "else", "form:else", 0)];
    hbrace "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Async_block, "async", "form:async", 0); (While_block, "while",
       "cond:negated", 1)];
    hbrace "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Async_block, "async", "form:async+move", 0); (While_block,
       "while", "cond:let", 1); (For_block, "for", "iter:path", 0)];

    (* cli/tests/rollout_trace.rs *)
    hbrace "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hbrace "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Closure_block, "cmd", "form:closure", 0); (Let_else_block,
       "Some", "diverge:return", 0); (If_block, "if", "cond:plain", 0)];
    hbrace "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(If_block, "if", "cond:or", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hbrace "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(If_block, "if", "cond:or", 0); (If_block, "if", "cond:plain",
       0); (If_block, "if", "cond:plain", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hbrace "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Struct_pattern, "SpawnedProcess", "fields:4", 0); (Async_block,
       "async", "form:async", 0); (While_block, "while", "cond:let", 1);
       (If_block, "if", "cond:negated+and", 2)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hbrace "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(If_block, "if", "cond:negated+and", 0)];
    hbrace "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(If_block, "if", "cond:negated+and+or", 0)];
    hbrace "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hbrace "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hbrace "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hbrace "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hbrace "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hbrace "cli/tests/worktree.rs" "git" 20 false [];
    hbrace "cli/tests/worktree.rs" "feed" 44 false
      [(For_block, "for", "iter:name", 0); (If_block, "if",
       "cond:has-else", 1); (If_block, "if", "cond:else-if+has-else",
       1); (Else_block, "else", "form:else", 1); (While_block, "while",
       "cond:negated+and", 2)];
    hbrace "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Struct_literal, "TerminalSize", "fields:2t", 0); (Async_block,
       "async", "form:async", 0); (Loop_block, "loop", "form:loop", 1);
       (Macro_block, "select", "form:macro", 2); (Arm_block, "select",
       "parent:macro", 3); (Let_else_block, "Some",
       "diverge:anyhow::ensure", 4); (If_block, "if", "cond:negated",
       4); (If_block, "if", "cond:matches+negated", 0); (If_block, "if",
       "cond:plain", 0)];
    hbrace "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(For_block, "for", "iter:array-literal", 0); (For_block, "for",
       "iter:array-literal", 0); (Impl_block, "Drop", "form:impl", 0);
       (Nested_fn, "drop", "form:fn-body", 1); (If_block, "if",
       "cond:has-else", 0); (If_block, "if", "cond:cfg+has-else", 1);
       (Else_block, "else", "form:else", 1); (Else_block, "else",
       "form:else", 0); (For_block, "for", "iter:array-literal", 0);
       (If_block, "if", "cond:plain", 1); (Closure_block, "request",
       "form:closure+typed+move", 1); (Json_object, "json", "fields:0",
       2); (Json_object, "json", "fields:1", 1); (Json_object, "json",
       "fields:1", 2); (Json_object, "json", "fields:3", 3);
       (Closure_block, "request", "form:closure+typed+move", 1);
       (Closure_block, "empty", "form:closure", 2); (Closure_block,
       "path", "form:closure", 3); (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:and", 1); (If_block, "if",
       "cond:has-else", 1); (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2); (Else_block, "else",
       "form:else", 1); (If_block, "if", "cond:plain", 1); (If_block,
       "if", "cond:plain", 1); (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 2); (If_block, "if", "cond:and",
       1); (Struct_literal, "TerminalSize", "fields:2t", 1);
       (Async_block, "async", "form:async", 1); (Loop_block, "loop",
       "form:loop", 2); (Macro_block, "select", "form:macro", 3);
       (Arm_block, "select", "parent:macro", 4); (Closure_block,
       "input", "form:closure", 5); (Closure_block, "item",
       "form:closure", 6); (Closure_block, "content", "form:closure",
       7); (If_block, "if", "cond:negated", 5); (Arm_block, "select",
       "parent:macro", 4); (If_block, "if", "cond:and", 5); (If_block,
       "if", "cond:negated", 5); (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:let+negated+and+has-else", 1);
       (Async_block, "async", "form:async", 2); (Loop_block, "loop",
       "form:loop", 3); (If_block, "if", "cond:plain", 4); (Macro_block,
       "select", "form:macro", 4); (Arm_block, "select", "parent:macro",
       5); (If_block, "if", "cond:negated", 6); (Arm_block, "select",
       "parent:macro", 5); (Else_block, "else", "form:else", 1);
       (If_block, "if", "cond:matches+and", 1); (Async_block, "async",
       "form:async", 2); (While_block, "while", "cond:negated", 3);
       (If_block, "if", "cond:negated", 4); (If_block, "if",
       "cond:plain", 2); (If_block, "if", "cond:plain", 1); (For_block,
       "for", "iter:array-literal", 2); (If_block, "if",
       "cond:has-else", 3); (Struct_literal, "TerminalSize",
       "fields:2t", 4); (Else_block, "else", "form:else", 3);
       (Async_block, "async", "form:async", 3); (Loop_block, "loop",
       "form:loop", 4); (Macro_block, "select", "form:macro", 5);
       (Arm_block, "select", "parent:macro", 6); (If_block, "if",
       "cond:plain", 7); (Arm_block, "select", "parent:macro", 6);
       (If_block, "if", "cond:negated", 7); (If_block, "if",
       "cond:plain", 3); (If_block, "if", "cond:matches+negated+or", 1);
       (If_block, "if", "cond:matches+and+has-else", 1); (If_block,
       "if", "cond:negated+and+has-else", 2); (For_block, "for",
       "iter:array-literal", 3); (Async_block, "async", "form:async",
       4); (While_block, "while", "cond:negated", 5); (Else_block,
       "else", "form:else", 2); (Else_block, "else", "form:else", 1);
       (Async_block, "async", "form:async", 1); (While_block, "while",
       "cond:let", 2); (If_block, "if", "cond:has-else", 1); (If_block,
       "if", "cond:plain", 2); (Closure_block, "attribute",
       "form:closure", 2); (If_block, "if", "cond:has-else", 2);
       (Else_block, "else", "form:else", 2); (If_block, "if",
       "cond:plain", 2); (If_block, "if", "cond:plain", 2); (For_block,
       "for", "iter:name", 2); (Closure_block, "attribute",
       "form:closure", 3); (Match_block, "reason", "arms:3", 3);
       (Arm_block, "reason", "parent:match", 4); (Arm_block, "reason",
       "parent:match", 4); (Else_block, "else", "form:else", 1);
       (Closure_block, "empty", "form:closure", 1); (Closure_block,
       "empty", "form:closure", 1); (Closure_block, "empty",
       "form:closure", 1); (If_block, "if", "cond:plain", 1); (If_block,
       "if", "cond:plain", 1); (If_block, "if", "cond:has-else", 1);
       (Else_block, "else", "form:else", 1); (Match_block, "mode",
       "arms:4", 1); (If_block, "if", "cond:plain", 1); (If_block, "if",
       "cond:plain", 2); (Json_object, "json", "fields:1", 2);
       (Json_object, "json", "fields:1", 3); (Json_object, "json",
       "fields:3", 4); (If_block, "if", "cond:plain", 2); (Json_object,
       "json", "fields:1", 2); (Json_object, "json", "fields:1", 3);
       (Json_object, "json", "fields:3", 4); (Closure_block, "path",
       "form:closure", 2); (If_block, "if", "cond:plain", 2);
       (Closure_block, "path", "form:closure", 0)];
    hbrace "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hbrace "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Struct_literal, "ItemCompletedEvent", "fields:1t", 0);
       (Struct_literal, "ExecThreadItem", "fields:2t", 1);
       (Struct_literal, "AgentMessageItem", "fields:2t", 2);
       (Struct_literal, "TurnCompletedEvent", "fields:1t", 0)];
    hbrace "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Struct_literal, "AgentMessage", "fields:9t", 0);
       (Struct_literal, "TurnCompletedNotification", "fields:2t", 0);
       (Struct_literal, "Turn", "fields:10t", 1); (Struct_literal,
       "CollectedThreadEvents", "fields:2t", 0); (Struct_literal,
       "TurnCompletedEvent", "fields:1t", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hbrace "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hbrace "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hbrace "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hbrace "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hbrace "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Json_object, "json", "fields:3", 0); (Json_object, "json",
       "fields:4", 1); (Json_object, "json", "fields:1", 0);
       (Json_object, "json", "fields:12", 1); (Json_object, "json",
       "fields:2", 2); (Json_object, "json", "fields:1", 2);
       (Json_object, "json", "fields:1", 0); (Json_object, "json",
       "fields:1", 1); (Json_object, "json", "fields:1", 0);
       (Json_object, "json", "fields:3", 1)];

    (* exec/tests/suite/ephemeral.rs *)
    hbrace "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hbrace "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(If_block, "if", "cond:negated", 0)];

    (* exec/tests/suite/resume.rs *)
    hbrace "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(For_block, "for", "iter:path", 0); (Match_block, "entry",
       "arms:2", 1); (If_block, "if", "cond:negated", 1); (If_block,
       "if", "cond:negated", 1); (Let_else_block, "Ok",
       "diverge:continue", 1); (If_block, "if", "cond:plain", 1);
       (For_block, "for", "iter:name", 1); (If_block, "if",
       "cond:plain", 2); (Let_else_block, "Ok", "diverge:continue", 2);
       (If_block, "if", "cond:let+and", 2)];
    hbrace "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hbrace "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(For_block, "for", "iter:call", 0); (If_block, "if",
       "cond:plain", 1); (Let_else_block, "Ok", "diverge:continue", 1);
       (If_block, "if", "cond:plain", 1); (Let_else_block, "Some",
       "diverge:continue", 1); (If_block, "if", "cond:plain", 1);
       (If_block, "if", "cond:plain", 1); (Let_else_block, "Some",
       "diverge:continue", 1)];
    hbrace "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hbrace "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hbrace "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Struct_literal, "ExecParams", "fields:11t", 0); (If_block, "if",
       "cond:let", 0); (Match_block, "stdio_policy", "arms:2", 0);
       (Arm_block, "stdio_policy", "parent:match", 1); (Arm_block,
       "stdio_policy", "parent:match", 1)];
    hbrace "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(If_block, "if", "cond:plain", 0)];
    hbrace "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_else_block, "Ok", "diverge:return", 0)];
    hbrace "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Unsafe_block, "unsafe", "form:unsafe", 0)];
    hbrace "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(If_block, "if", "cond:has-else", 0); (If_block, "if",
       "cond:plain", 1); (Else_block, "else", "form:else", 0)];

    (* exec/tests/suite/seatbelt.rs *)
    hbrace "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hbrace "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hbrace "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Struct_literal, "GlobPattern", "fields:1", 0)];
    hbrace "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hbrace "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hbrace "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hbrace "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hbrace "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hbrace "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Async_block, "async", "form:async", 0); (While_block, "while",
       "cond:negated", 1)];

    (* exec/tests/suite/server_error_exit.rs *)
    hbrace "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Match_block, "self", "arms:2", 0)];
    hbrace "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Json_object, "json", "fields:4t", 0); (Macro_block, "select",
       "form:macro", 0); (Match_block, "pipe", "arms:2", 0)];

    (* exec/tests/suite/worktree.rs *)
    hbrace "exec/tests/suite/worktree.rs" "git" 24 false [];
    hbrace "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]


let live_helper_brace_case_count =
  List.length live_helper_brace_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hbrace_file c.hbrace_name c.hbrace_line)
       live_helper_brace_cases)

let all_entries =
  List.concat_map (fun c -> c.hbrace_entries)
    live_helper_brace_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hbrace_entries)
       live_helper_brace_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hbrace_file = domain then
          List.length c.hbrace_entries
        else 0)
    0 live_helper_brace_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hbrace_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hbrace_entries)
        else 0)
    0 live_helper_brace_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hbrace_file = domain)
       live_helper_brace_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hbrace_file = domain
         && c.hbrace_entries <> [])
       live_helper_brace_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hbrace_entries))
         = n)
       live_helper_brace_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hbrace_async = async_ then
          List.length c.hbrace_entries
        else 0)
    0 live_helper_brace_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hbrace_async = async_ && c.hbrace_entries <> [])
       live_helper_brace_cases)

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hbrace_entries))
    0 live_helper_brace_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n) all_entries)

let is_block_kind = function
  | Json_object | Struct_literal | Struct_pattern
  | Insta_settings | Use_group | Nested_fn ->
      false
  | If_block | Else_block | For_block | Closure_block
  | Async_block | Arm_block | Match_block
  | Let_else_block | Loop_block | While_block
  | Macro_block | Plain_block | Unsafe_block
  | Impl_block ->
      true

let block_kind_name = function
  | If_block -> "If_block"
  | Else_block -> "Else_block"
  | For_block -> "For_block"
  | Closure_block -> "Closure_block"
  | Async_block -> "Async_block"
  | Arm_block -> "Arm_block"
  | Match_block -> "Match_block"
  | Let_else_block -> "Let_else_block"
  | Loop_block -> "Loop_block"
  | While_block -> "While_block"
  | Macro_block -> "Macro_block"
  | Plain_block -> "Plain_block"
  | Unsafe_block -> "Unsafe_block"
  | Impl_block -> "Impl_block"
  | Json_object -> "Json_object"
  | Struct_literal -> "Struct_literal"
  | Struct_pattern -> "Struct_pattern"
  | Insta_settings -> "Insta_settings"
  | Use_group -> "Use_group"
  | Nested_fn -> "Nested_fn"

let live_helper_brace_goldens_check () =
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
  let round71_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_paren_surface
           in
           key c.hparen_file c.hparen_name c.hparen_line)
         Codex_cli_live_test_helper_paren_surface
         .live_helper_paren_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-71 rows",
      live_helper_brace_case_count = 141
      && row_keys = registry_keys
      && row_keys = round71_keys );
    ( "row order and async flags agree with round 71, \
       55 async",
      List.length
        (List.filter (fun c -> c.hbrace_async)
           live_helper_brace_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_paren_surface
             in
             c.hbrace_file = d.hparen_file
             && c.hbrace_name = d.hparen_name
             && c.hbrace_line = d.hparen_line
             && c.hbrace_async = d.hparen_async)
           live_helper_brace_cases
           Codex_cli_live_test_helper_paren_surface
           .live_helper_paren_cases );
    ( "487 entries in 62 helpers, 79 spelling none",
      List.length all_entries = 487
      && List.length
           (List.filter
              (fun c -> c.hbrace_entries <> [])
              live_helper_brace_cases)
         = 62
      && cases_with_kind_count 0 = 79 );
    ( "async 389 in 35 of 55, sync 98 in 27 of 86",
      entries_of_async true = 389
      && cases_with_entries_of_async true = 35
      && entries_of_async false = 98
      && cases_with_entries_of_async false = 27 );
    ( "domains integration 408/39 exec 56/15 doctor \
       7/3 support 16/5",
      domain_entries Integration_helper = 408
      && domain_cases_with_entries Integration_helper = 39
      && domain_entries Exec_helper = 56
      && domain_cases_with_entries Exec_helper = 15
      && domain_entries Doctor_helper = 7
      && domain_cases_with_entries Doctor_helper = 3
      && domain_entries Support_helper = 16
      && domain_cases_with_entries Support_helper = 5
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 24 carry entries",
      distinct
        (List.map (fun c -> c.hbrace_file)
           live_helper_brace_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hbrace_file)
              (List.filter
                 (fun c -> c.hbrace_entries <> [])
                 live_helper_brace_cases))
         = 24 );
    ( "max 131 entries, daemon startup and worktree \
       fork hold 243 of 487",
      max_entries = 131
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hbrace_name = "worktree_start_and_fork"
                 || c.hbrace_name = "daemon_startup"
               then List.length c.hbrace_entries
               else 0)
           0 live_helper_brace_cases
         = 243 );
    ( "block subsequence reproduces round 52 per \
       helper, 380 block seats",
      List.length
        (List.filter
           (fun (k, _, _, _) -> is_block_kind k)
           all_entries)
      = 380
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_block_surface
             in
             c.hbrace_file = d.hblk_file
             && c.hbrace_name = d.hblk_name
             && List.map
                  (fun (k, s, det, n) ->
                    (block_kind_name k, s, det, n))
                  (List.filter
                     (fun (k, _, _, _) -> is_block_kind k)
                     c.hbrace_entries)
                = List.map
                    (fun (k, s, det, n) ->
                      ( (match k with
                         | If_block -> "If_block"
                         | Else_block -> "Else_block"
                         | For_block -> "For_block"
                         | Closure_block -> "Closure_block"
                         | Async_block -> "Async_block"
                         | Arm_block -> "Arm_block"
                         | Match_block -> "Match_block"
                         | Let_else_block -> "Let_else_block"
                         | Loop_block -> "Loop_block"
                         | While_block -> "While_block"
                         | Macro_block -> "Macro_block"
                         | Plain_block -> "Plain_block"
                         | Unsafe_block -> "Unsafe_block"
                         | Impl_block -> "Impl_block"),
                        s, det, n ))
                    d.hblk_entries)
           live_helper_brace_cases
           Codex_cli_live_test_helper_block_surface
           .live_helper_block_cases );
    ( "If_block 193 in 34, Else_block 41 in 10",
      kind_count If_block = 193
      && kind_cases If_block = 34
      && kind_count Else_block = 41
      && kind_cases Else_block = 10 );
    ( "For/Closure 25 each, Async 17, Arm 16, Match \
       15, Let_else 14",
      kind_count For_block = 25
      && kind_cases For_block = 14
      && kind_count Closure_block = 25
      && kind_cases Closure_block = 8
      && kind_count Async_block = 17
      && kind_cases Async_block = 11
      && kind_count Arm_block = 16
      && kind_count Match_block = 15
      && kind_count Let_else_block = 14
      && kind_count Loop_block = 10
      && kind_count While_block = 9
      && kind_count Macro_block = 8
      && kind_count Plain_block = 4
      && kind_count Unsafe_block = 2
      && kind_count Impl_block = 1 );
    ( "Json_object 76 in 16, Struct_literal 27 in 16",
      kind_count Json_object = 76
      && kind_cases Json_object = 16
      && kind_count Struct_literal = 27
      && kind_cases Struct_literal = 16 );
    ( "exactly one struct-pattern, insta-settings, \
       use-group and nested-fn seat",
      kind_count Struct_pattern = 1
      && subject_count "SpawnedProcess" = 1
      && kind_count Insta_settings = 1
      && detail_count "keys:snapshot_path" = 1
      && kind_count Use_group = 1
      && subject_count "base64" = 1
      && detail_count "items:2" = 1
      && kind_count Nested_fn = 1
      && subject_count "drop" = 1 );
    ( "non-block seats 107: integration 79 exec 22 \
       doctor 1 support 5",
      List.length
        (List.filter
           (fun (k, _, _, _) -> not (is_block_kind k))
           all_entries)
      = 107
      && domain_kind_count Integration_helper Json_object
         = 65
      && domain_kind_count Exec_helper Json_object = 11
      && domain_kind_count Doctor_helper Json_object = 0
      && domain_kind_count Support_helper Json_object = 0
      && domain_kind_count Integration_helper
           Struct_literal
         = 10
      && domain_kind_count Exec_helper Struct_literal
         = 11
      && domain_kind_count Doctor_helper Struct_literal
         = 1
      && domain_kind_count Support_helper Struct_literal
         = 5 );
    ( "json fields:1 21, empty 2, widest fields:12; \
       struct Self 6 TerminalSize 4",
      List.length
        (List.filter
           (fun (k, _, d, _) ->
             k = Json_object && d = "fields:1")
           all_entries)
      = 21
      && List.length
           (List.filter
              (fun (k, _, d, _) ->
                k = Json_object && d = "fields:0")
              all_entries)
         = 2
      && detail_count "fields:12" = 1
      && detail_count "fields:11t" = 1
      && subject_count "Self" = 6
      && subject_count "TerminalSize" = 4
      && subject_count "json" = 76 );
    ( "subjects if 193 json 76 else 41 for 25",
      subject_count "if" = 193
      && subject_count "else" = 41
      && subject_count "for" = 25
      && subject_count "async" = 17
      && subject_count "select" = 17 );
    ( "64 distinct subjects, 84 distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 64
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 84
      && detail_count "cond:plain" = 61
      && detail_count "form:else" = 41
      && detail_count "fields:1" = 23 );
    ( "kinds per helper 0/1/2/3/4/5/6/7/14/15 as \
       79/26/12/9/10/1/1/1/1/1",
      cases_with_kind_count 1 = 26
      && cases_with_kind_count 2 = 12
      && cases_with_kind_count 3 = 9
      && cases_with_kind_count 4 = 10
      && cases_with_kind_count 5 = 1
      && cases_with_kind_count 6 = 1
      && cases_with_kind_count 7 = 1
      && cases_with_kind_count 14 = 1
      && cases_with_kind_count 15 = 1
      && cases_with_kind_count 8 = 0 );
    ( "doctor only for/plain/if/struct seats",
      domain_kind_count Doctor_helper For_block = 3
      && domain_kind_count Doctor_helper Plain_block = 2
      && domain_kind_count Doctor_helper If_block = 1
      && domain_kind_count Doctor_helper Closure_block = 0
      && domain_kind_count Support_helper If_block = 5 );
    ( "brace depth 0/1/2/3 as 162/147/73/30, deepest \
       8 holds 1",
      depth_count 0 = 162
      && depth_count 1 = 147
      && depth_count 2 = 73
      && depth_count 3 = 30
      && depth_count 4 = 39
      && depth_count 5 = 22
      && depth_count 8 = 1
      && depth_count 9 = 0 );
  ]
