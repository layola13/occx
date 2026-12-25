(* Cli completeness deepening round 61: live-test
   helper-body ampersand surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-60 transcribed the helper definitions,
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
   trailing-comma, semicolon, colon, equals and pipe
   surfaces, but no round registered the ampersand
   characters the 141 helper fns themselves spell --
   the single borrows round 45 counted from the
   operand side and the two halves of every logical-and
   round 40 counted as one operator.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files (string/
   comment/raw-string aware, nested fn bodies excluded
   from their parent and counted in their own row --
   the nested StopDaemon drop signature's &mut self
   stays in the parent row, as rounds 40/45 counted
   it -- closure bodies included; the fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   the (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-60 rows
   exactly with async agreement): 496 entries in 78
   helpers, the other 63 spelling no ampersand
   in-body.  Async-led: 40 of 55 async helpers carry
   380 entries against 38 of 86 sync carrying 116.
   Domains integration 414 entries in 51 helpers,
   exec 42/16, support 21/7, doctor 19/4; 39 files
   define helpers, 28 carry entries; max 155 in
   worktree_start_and_fork, then daemon_startup 105 --
   the two scenario helpers hold 260 of the 496, the
   next widest packaged_daemon_launch at 16.  The
   subject is the operand head for a single ampersand
   (identifier, path, array/[] for a slice literal,
   literal for a string literal, whose contents are
   never copied) and the left-hand head for either
   half of a logical-and; the detail is
   prev:<preceding token class>/next:<operand form>
   for a single ampersand and rhs:<first right-hand
   head> on either logical-and half; the int is the
   brace depth of the ampersand inside the helper
   body (0 at body top level; struct and json! braces
   count, so it is syntactic nesting, not block
   nesting alone).  Head names and counts only, no
   fixture values.

   - Shared_ampersand 333 in 68 helpers (245 async
     against 88 sync), the argument spine seen from
     the spelling side: prev open-paren 252, comma
     70, equals 9, pipe 1 (the |tool| &tool[..]
     closure tail) and open-bracket 1; next ident
     220, field-chain 70, path-call 17, macro 8,
     call 7, index-chain 7, deref 2, string 2.
     Subjects output 21, source 19, bytes 17, server
     15, self/program 13, codex 11, managed 10.
   - Slice_ampersand 27 in 10 helpers (25 async
     against 2 sync): array literal 21 (prev comma
     19, open-paren 2 -- the argv-word arrays) and
     empty slice &[] 6 (open-paren 4, colon 2, the
     sparse_paths struct field pair).
   - Mutable_ampersand 15 in 12 helpers (14 async
     against 1 sync, the nested drop receiver):
     prev open-paren 12 (mut-ident 10, mut-array 2),
     comma/equals/word:in 1 each (the &mut queries
     iterable and the select status = &mut exit);
     subjects line/self/array 2 each.  With the one
     &mut dyn type below, 16 &mut spellings in all.
   - Reference_type_ampersand 12 in 6 helpers, every
     one async: wiremock::Request 4 and str 4
     (next type-path 8; prev colon 6, open-paren 2),
     [u8] 3 (next slice-type; prev comma 2, colon
     1), and the sole &mut (dyn AsyncRead + Unpin)
     behind prev colon/next mut-dyn.  No lifetime is
     ever spelled: zero &'a forms in any helper body.
   - Reference_pattern_ampersand 1, the sole pattern
     borrow: for &byte in bytes in feed, prev
     word:for/next pattern at depth 0, sync.  No
     ampersand in a match arm, let, closure parameter
     pattern or if-let pattern anywhere.
   - Logical_and_left_ampersand 54 and
     Logical_and_right_ampersand 54, the same 12
     helpers (42 async against 12 sync on each side):
     daemon_startup 24 of the 54 operators,
     worktree_start_and_fork 13, assert_metric_point/
     run_cloud_sandbox_command/
     find_session_file_containing_marker 3 each,
     packaged_daemon_launch 2, six helpers 1 each.
     Left heads literal 12, starts_with/cfg/Some 4
     each, success/disabling 3 each; right heads
     contains 15, command/starts_with/matches/ready
     3 each, the let-chain rhs:let:Some and
     rhs:let:Ok 2 each.  Depth never exceeds 7 and
     12 of the 54 sit at depth 0.  No bitwise-and,
     and-assign or reference-pattern pair occurs
     anywhere: every single ampersand is a borrow,
     type or pattern reference, and every adjacent
     pair is a logical-and, decided by adjacency
     alone.
   - 147 distinct subjects, literal 26 the mode
     (24 logical-and halves plus the 2 string
     borrows), then array 23, output 22; 68 singleton
     subjects.  58 distinct details,
     prev:open-paren/next:ident 163 the mode, then
     prev:open-paren/next:field-chain 59,
     prev:comma/next:ident 51, rhs:contains 30; 9
     singleton details.  Preceding tokens over the
     388 singles: open-paren 272, comma 92, equals
     10, colon 10, word:in/pipe/word:for/open-bracket
     1 each.  Brace depth 0 holds 212 entries, 1
     holds 102, 2 holds 73, 3 holds 32, 4 holds 23,
     5 holds 30, 6 holds 6, 7 holds 16, 8 none, 9
     the deepest 2 (both daemon_startup comma-led
     idents).  Kinds per helper: 57 carry one, 9
     two, 6 three, 4 four, 2 six (daemon_startup and
     worktree_start_and_fork, every kind but the
     pattern), 63 none; 10 helpers carry both a
     single and a logical-and, 2 logical-and only
     (assert_metric_point and
     find_session_file_containing_marker).  Doctor is
     shared-only (19 of 19), support shared plus the
     one slice, exec holds 3 of the 54 logical-ands
     and no pattern.

   Outside the taxonomy, counted here: the 141
   bodies spell 496 ampersand characters outside
   strings and comments and every one is entered
   above -- 388 singles and 108 inside the 54
   logical-and operators; no ampersand hides in an
   attribute or a macro definition, and the 196
   ampersand spellings in the 141 helper signatures
   themselves (104 helpers, &Path/&str parameters
   and &self/&mut self receivers, round 45's count)
   sit outside the body by construction.  Recheck of
   rounds 40/45/60 against this extractor
   (registered, earlier rounds not rewritten): the
   row set, order and async flags reproduce round 60
   exactly; the 388 singles reproduce round 45 entry
   for entry -- kind, subject and depth agree on all
   388, its form/ctx detail read here as prev/next
   spelling; the 54 logical-ands reproduce round
   40's And_and count, helper set, left heads, right
   heads and depths exactly, entered here as two
   halves where it entered one operator.  Extractor
   deviations found and fixed this round, each pinned
   by the goldens: the &String::from_utf8_lossy path
   first read as a string-literal borrow until the
   masked-string placeholder was required to stand
   alone, and the nested drop signature first lost
   its &mut self until nested bodies were excluded
   without their signatures.  The 漏登记 is the
   ampersand layer itself: 496 characters no round
   registered as a surface, in particular the 108
   logical-and halves and the 272 open-paren-led
   argument borrows.  No production deviation found
   this round (test-only surface, no production cli
   code touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-60 rows (exact set and order equality on
   file/name/line, async agreement), the single-kind
   totals against the round-45 registry and the
   logical-and total against round 40's And_and
   entries, and pin every kind, subject and shape,
   per-domain splits and depths.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper ampersand data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)


type helper_ampersand_kind =
  | Shared_ampersand
  | Slice_ampersand
  | Mutable_ampersand
  | Reference_type_ampersand
  | Reference_pattern_ampersand
  | Logical_and_left_ampersand
  | Logical_and_right_ampersand

type helper_ampersand_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_ampersand_case = {
  ham_file : string;
  ham_name : string;
  ham_line : int;
  ham_async : bool;
  ham_entries :
    (helper_ampersand_kind * string * string * int) list;
      (* kind, operand/left-hand head, prev/next or
         rhs form, brace depth, in body order *)
}

let ham file name line async_ entries =
  {
    ham_file = file;
    ham_name = name;
    ham_line = line;
    ham_async = async_;
    ham_entries = entries;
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

let live_helper_ampersand_cases =
  [

    (* cli/tests/app_server.rs *)
    ham "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    ham "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Logical_and_left_ampersand, "literal", "rhs:initial", 0);
      (Logical_and_right_ampersand, "literal", "rhs:initial", 0);
      (Shared_ampersand, "package", "prev:open-paren/next:field-chain",
      1); (Shared_ampersand, "serde_json::json",
      "prev:open-paren/next:macro", 0); (Logical_and_left_ampersand,
      "literal", "rhs:initial", 0); (Logical_and_right_ampersand,
      "literal", "rhs:initial", 0); (Shared_ampersand, "package",
      "prev:open-paren/next:ident", 1); (Shared_ampersand, "result",
      "prev:open-paren/next:field-chain", 0); (Shared_ampersand,
      "result", "prev:open-paren/next:field-chain", 0);
      (Shared_ampersand, "result", "prev:open-paren/next:field-chain",
      0); (Shared_ampersand, "dedicated", "prev:open-paren/next:ident",
      1); (Shared_ampersand, "standalone", "prev:open-paren/next:ident",
      1); (Shared_ampersand, "refused",
      "prev:open-paren/next:field-chain", 1); (Shared_ampersand,
      "package", "prev:open-paren/next:field-chain", 1);
      (Shared_ampersand, "replaced", "prev:open-paren/next:field-chain",
      1); (Shared_ampersand, "replaced",
      "prev:open-paren/next:field-chain", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    ham "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Shared_ampersand, "codex", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "release_name", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "codex_source",
      "prev:open-paren/next:ident", 1); (Shared_ampersand, "managed",
      "prev:comma/next:ident", 1); (Shared_ampersand, "managed",
      "prev:open-paren/next:ident", 1); (Shared_ampersand,
      "codex_source", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "managed", "prev:comma/next:ident", 0);
      (Shared_ampersand, "codex_source", "prev:open-paren/next:ident",
      1); (Shared_ampersand, "managed", "prev:comma/next:ident", 1);
      (Shared_ampersand, "release_name", "prev:comma/next:ident", 0);
      (Shared_ampersand, "state", "prev:open-paren/next:ident", 0)];
    ham "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Shared_ampersand, "self", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0); (Shared_ampersand, "output",
      "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Shared_ampersand, "record", "prev:open-paren/next:ident", 0)];
    ham "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    ham "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    ham "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Shared_ampersand, "pid", "prev:comma/next:field-chain", 1);
      (Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    ham "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    ham "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Shared_ampersand, "user_config", "prev:comma/next:ident", 0);
      (Shared_ampersand, "AbsolutePathBuf::from_absolute_path",
      "prev:open-paren/next:path-call", 0)];
    ham "cli/tests/cloud_config.rs" "new" 105 true
      [(Shared_ampersand, "fixture", "prev:equals/next:field-chain", 0);
      (Shared_ampersand, "fixture", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/cloud_config.rs" "command" 142 false [];
    ham "cli/tests/cloud_config.rs" "output" 160 true
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0); (Shared_ampersand, "output",
      "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    ham "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Reference_type_ampersand, "str", "prev:colon/next:type-path",
      0)];
    ham "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Shared_ampersand, "fixture", "prev:equals/next:field-chain", 0);
      (Slice_ampersand, "array", "prev:open-paren/next:array", 0);
      (Shared_ampersand, "server", "prev:comma/next:field-chain", 0);
      (Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0); (Logical_and_left_ampersand, "success", "rhs:contains", 0);
      (Logical_and_right_ampersand, "success", "rhs:contains", 0)];

    (* cli/tests/common/remote_exec.rs *)
    ham "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Shared_ampersand, "model", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "model", "prev:open-paren/next:field-chain",
      0); (Slice_ampersand, "array", "prev:open-paren/next:array", 0)];
    ham "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Shared_ampersand, "self", "prev:open-paren/next:field-chain",
      0)];

    (* cli/tests/daemon_startup.rs *)
    ham "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [];
    ham "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Reference_type_ampersand, "str", "prev:colon/next:type-path",
      0); (Shared_ampersand, "codex", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "model", "prev:equals/next:ident", 0);
      (Logical_and_left_ampersand, "mismatch", "rhs:command", 0);
      (Logical_and_right_ampersand, "mismatch", "rhs:command", 0);
      (Shared_ampersand, "workspace_path", "prev:open-paren/next:ident",
      0); (Logical_and_left_ampersand, "bedrock_onboarding",
      "rhs:custom_oss", 0); (Logical_and_right_ampersand,
      "bedrock_onboarding", "rhs:custom_oss", 0);
      (Logical_and_left_ampersand, "starts_with", "rhs:starts_with", 2);
      (Logical_and_right_ampersand, "starts_with", "rhs:starts_with",
      2); (Logical_and_left_ampersand, "starts_with", "rhs:matches", 2);
      (Logical_and_right_ampersand, "starts_with", "rhs:matches", 2);
      (Reference_type_ampersand, "str",
      "prev:open-paren/next:type-path", 0); (Reference_type_ampersand,
      "[u8]", "prev:comma/next:slice-type", 0); (Shared_ampersand,
      "codex", "prev:open-paren/next:ident", 1); (Shared_ampersand,
      "managed", "prev:comma/next:ident", 1); (Shared_ampersand,
      "codex", "prev:open-paren/next:ident", 1); (Shared_ampersand,
      "managed", "prev:comma/next:ident", 1); (Shared_ampersand,
      "codex", "prev:open-paren/next:ident", 1); (Shared_ampersand,
      "managed", "prev:comma/next:ident", 1); (Shared_ampersand, "home",
      "prev:open-paren/next:field-chain", 2);
      (Logical_and_left_ampersand, "mismatch", "rhs:disabling", 1);
      (Logical_and_right_ampersand, "mismatch", "rhs:disabling", 1);
      (Shared_ampersand, "codex", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "env", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "workspace_path", "prev:open-paren/next:ident",
      2); (Shared_ampersand, "started",
      "prev:open-paren/next:field-chain", 2); (Shared_ampersand,
      "pid_file", "prev:open-paren/next:ident", 2);
      (Logical_and_left_ampersand, "literal", "rhs:elevated", 1);
      (Logical_and_right_ampersand, "literal", "rhs:elevated", 1);
      (Logical_and_left_ampersand, "disabling", "rhs:persisted", 2);
      (Logical_and_right_ampersand, "disabling", "rhs:persisted", 2);
      (Reference_type_ampersand, "[u8]", "prev:colon/next:slice-type",
      2); (Shared_ampersand, "sessions", "prev:open-paren/next:ident",
      3); (Logical_and_left_ampersand, "cfg", "rhs:command", 1);
      (Logical_and_right_ampersand, "cfg", "rhs:command", 1);
      (Shared_ampersand, "args", "prev:comma/next:ident", 1);
      (Shared_ampersand, "workspace_path", "prev:comma/next:ident", 1);
      (Shared_ampersand, "env", "prev:comma/next:ident", 1);
      (Shared_ampersand, "None", "prev:comma/next:ident", 1);
      (Slice_ampersand, "[]", "prev:open-paren/next:empty-slice", 1);
      (Reference_type_ampersand, "str",
      "prev:open-paren/next:type-path", 1); (Reference_type_ampersand,
      "[u8]", "prev:comma/next:slice-type", 1); (Shared_ampersand,
      "String::from_utf8_lossy", "prev:open-paren/next:path-call", 3);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 3);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 3);
      (Mutable_ampersand, "queries", "prev:word:in/next:mut-ident", 3);
      (Logical_and_left_ampersand, "is_empty", "rhs:contains", 4);
      (Logical_and_right_ampersand, "is_empty", "rhs:contains", 4);
      (Logical_and_left_ampersand, "literal", "rhs:is_none_or", 3);
      (Logical_and_right_ampersand, "literal", "rhs:is_none_or", 3);
      (Logical_and_left_ampersand, "front", "rhs:contains", 3);
      (Logical_and_right_ampersand, "front", "rhs:contains", 3);
      (Logical_and_left_ampersand, "literal", "rhs:ready", 4);
      (Logical_and_right_ampersand, "literal", "rhs:ready", 4);
      (Logical_and_left_ampersand, "paren", "rhs:any", 4);
      (Logical_and_right_ampersand, "paren", "rhs:any", 4);
      (Shared_ampersand, "pid_file", "prev:open-paren/next:ident", 6);
      (Logical_and_left_ampersand, "literal", "rhs:contains", 5);
      (Logical_and_right_ampersand, "literal", "rhs:contains", 5);
      (Logical_and_left_ampersand, "paren", "rhs:is_ok_and", 5);
      (Logical_and_right_ampersand, "paren", "rhs:is_ok_and", 5);
      (Shared_ampersand, "pid_file", "prev:open-paren/next:ident", 5);
      (Logical_and_left_ampersand, "disabling", "rhs:ready", 4);
      (Logical_and_right_ampersand, "disabling", "rhs:ready", 4);
      (Shared_ampersand, "pid_file", "prev:open-paren/next:ident", 5);
      (Shared_ampersand, "fs::read", "prev:open-paren/next:path-call",
      5); (Logical_and_left_ampersand, "trust_restart", "rhs:ready", 4);
      (Logical_and_right_ampersand, "trust_restart", "rhs:ready", 4);
      (Shared_ampersand, "codex", "prev:open-paren/next:ident", 5);
      (Shared_ampersand, "env", "prev:open-paren/next:ident", 5);
      (Shared_ampersand, "workspace_path", "prev:open-paren/next:ident",
      5); (Shared_ampersand, "restarted",
      "prev:open-paren/next:field-chain", 5);
      (Logical_and_left_ampersand, "is_empty", "rhs:contains", 3);
      (Logical_and_right_ampersand, "is_empty", "rhs:contains", 3);
      (Logical_and_left_ampersand, "literal:1", "rhs:is_some_and", 5);
      (Logical_and_right_ampersand, "literal:1", "rhs:is_some_and", 5);
      (Shared_ampersand, "workspace_path", "prev:open-paren/next:deref",
      5); (Shared_ampersand, "home", "prev:open-paren/next:deref", 5);
      (Shared_ampersand, "pid_file", "prev:open-paren/next:ident", 5);
      (Shared_ampersand, "fs::read", "prev:open-paren/next:path-call",
      7); (Logical_and_left_ampersand, "disabling", "rhs:persisted", 7);
      (Logical_and_right_ampersand, "disabling", "rhs:persisted", 7);
      (Logical_and_left_ampersand, "split_once", "rhs:let:Some", 7);
      (Logical_and_right_ampersand, "split_once", "rhs:let:Some", 7);
      (Shared_ampersand, "codex", "prev:comma/next:ident", 9);
      (Shared_ampersand, "workspace_path", "prev:comma/next:ident", 9);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 7);
      (Shared_ampersand, "String::from_utf8_lossy",
      "prev:open-paren/next:path-call", 7); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 7); (Shared_ampersand, "pid_file",
      "prev:open-paren/next:ident", 5); (Shared_ampersand,
      "existing_daemon", "prev:equals/next:ident", 4);
      (Shared_ampersand, "pid_file", "prev:open-paren/next:ident", 5);
      (Logical_and_left_ampersand, "matches", "rhs:matches", 1);
      (Logical_and_right_ampersand, "matches", "rhs:matches", 1);
      (Logical_and_left_ampersand, "elevated", "rhs:command", 0);
      (Logical_and_right_ampersand, "elevated", "rhs:command", 0);
      (Logical_and_left_ampersand, "literal", "rhs:let:Ok", 0);
      (Logical_and_right_ampersand, "literal", "rhs:let:Ok", 0);
      (Shared_ampersand, "result", "prev:equals/next:ident", 0);
      (Shared_ampersand, "codex", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "env", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "model", "prev:equals/next:ident", 0);
      (Shared_ampersand, "tool", "prev:pipe/next:index-chain", 2);
      (Shared_ampersand, "stopped", "prev:open-paren/next:field-chain",
      0)];

    (* cli/tests/debug_clear_memories.rs *)
    ham "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    ham "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    ham "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Shared_ampersand, "server", "prev:open-paren/next:ident", 1)];
    ham "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    ham "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];

    (* cli/tests/doctor_path_safety.rs *)
    ham "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Shared_ampersand, "home", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "program", "prev:comma/next:ident", 1);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "home", "prev:comma/next:ident", 1);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "program", "prev:comma/next:ident", 0);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "program", "prev:comma/next:ident", 1);
      (Shared_ampersand, "bin", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "executable", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "std::env::var_os",
      "prev:open-paren/next:path-call", 0)];
    ham "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Shared_ampersand, "self", "prev:open-paren/next:field-chain",
      0); (Shared_ampersand, "self", "prev:open-paren/next:field-chain",
      0); (Shared_ampersand, "self", "prev:comma/next:field-chain", 0);
      (Shared_ampersand, "self", "prev:comma/next:field-chain", 0);
      (Shared_ampersand, "self", "prev:comma/next:field-chain", 0)];

    (* cli/tests/exec_server.rs *)
    ham "cli/tests/exec_server.rs" "codex_command" 64 false [];
    ham "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Shared_ampersand, "config_server", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "auth_path", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "serde_json::json",
      "prev:open-paren/next:macro", 0); (Shared_ampersand,
      "auth_server", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "auth_server", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "auth_server",
      "prev:open-paren/next:ident", 2); (Shared_ampersand,
      "auth_server", "prev:open-paren/next:ident", 1);
      (Reference_type_ampersand, "wiremock::Request",
      "prev:colon/next:type-path", 0); (Shared_ampersand, "auth_path",
      "prev:open-paren/next:ident", 2); (Shared_ampersand, "auth_path",
      "prev:open-paren/next:ident", 2); (Shared_ampersand, "registry",
      "prev:open-paren/next:ident", 0); (Shared_ampersand, "registry",
      "prev:open-paren/next:ident", 0); (Shared_ampersand, "registry",
      "prev:comma/next:field-chain", 0); (Shared_ampersand, "output",
      "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    ham "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Shared_ampersand, "request", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [];
    ham "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Shared_ampersand, "encoded", "prev:open-paren/next:ident", 0)];
    ham "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Mutable_ampersand, "line", "prev:open-paren/next:mut-ident", 1);
      (Shared_ampersand, "line", "prev:open-paren/next:ident", 1)];
    ham "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Logical_and_left_ampersand, "len", "rhs:all", 1);
      (Logical_and_right_ampersand, "len", "rhs:all", 1);
      (Logical_and_left_ampersand, "Some", "rhs:as_str", 3);
      (Logical_and_right_ampersand, "Some", "rhs:as_str", 3);
      (Logical_and_left_ampersand, "attributes_match", "rhs:is_none_or",
      1); (Logical_and_right_ampersand, "attributes_match",
      "rhs:is_none_or", 1)];

    (* cli/tests/features.rs *)
    ham "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    ham "cli/tests/login.rs" "codex_command" 33 false [];
    ham "cli/tests/login.rs" "workload_identity_command" 39 false [];
    ham "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    ham "cli/tests/login.rs" "read_auth_json" 59 false
      [(Shared_ampersand, "auth_json", "prev:open-paren/next:ident", 0)];

    (* cli/tests/marketplace_add.rs *)
    ham "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    ham "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    ham "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    ham "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Slice_ampersand, "[]", "prev:colon/next:empty-slice", 1)];
    ham "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    ham "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    ham "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    ham "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    ham "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Shared_ampersand, "format", "prev:open-paren/next:macro", 0);
      (Shared_ampersand, "servers", "prev:open-paren/next:ident", 0)];

    (* cli/tests/mcp_login.rs *)
    ham "cli/tests/mcp_login.rs" "new" 41 true
      [(Slice_ampersand, "array", "prev:comma/next:array", 0)];
    ham "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    ham "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Shared_ampersand, "self", "prev:open-paren/next:field-chain",
      0); (Reference_type_ampersand, "wiremock::Request",
      "prev:colon/next:type-path", 0); (Shared_ampersand, "request",
      "prev:open-paren/next:field-chain", 1); (Shared_ampersand, "self",
      "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Shared_ampersand, "format", "prev:open-paren/next:macro", 1);
      (Shared_ampersand, "self", "prev:open-paren/next:field-chain", 0);
      (Shared_ampersand, "self", "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/mcp_login.rs" "start" 136 true
      [(Mutable_ampersand, "stdout", "prev:open-paren/next:mut-ident",
      0); (Mutable_ampersand, "transcript", "prev:comma/next:mut-ident",
      0); (Mutable_ampersand, "stderr",
      "prev:open-paren/next:mut-ident", 3)];
    ham "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Mutable_ampersand, "line", "prev:open-paren/next:mut-ident", 2);
      (Shared_ampersand, "line", "prev:open-paren/next:ident", 2)];
    ham "cli/tests/mcp_login.rs" "callback" 201 false
      [(Shared_ampersand, "params", "prev:open-paren/next:index-chain",
      0); (Shared_ampersand, "params", "prev:comma/next:index-chain",
      0)];
    ham "cli/tests/mcp_login.rs" "finish" 212 true
      [(Mutable_ampersand, "self", "prev:open-paren/next:mut-ident", 1)];
    ham "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Shared_ampersand, "fixture", "prev:open-paren/next:field-chain",
      0); (Shared_ampersand, "output",
      "prev:open-paren/next:field-chain", 0); (Shared_ampersand,
      "authorization_url", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "tokens", "prev:open-paren/next:index-chain",
      0); (Shared_ampersand, "verifier",
      "prev:open-paren/next:field-chain", 0); (Shared_ampersand,
      "std::fs::read", "prev:open-paren/next:path-call", 0)];

    (* cli/tests/plugin_cli.rs *)
    ham "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    ham "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    ham "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    ham "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Slice_ampersand, "[]", "prev:colon/next:empty-slice", 1)];
    ham "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    ham "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    ham "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    ham "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    ham "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "source_path",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    ham "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "source_path",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "source_path",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "source_path",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Shared_ampersand, "bundled_root", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "bundled_source",
      "prev:open-paren/next:ident", 0); (Shared_ampersand,
      "runtime_root", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "runtime_source",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Shared_ampersand, "custom_root", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "configured_local_marketplace",
      "prev:comma/next:call", 0); (Shared_ampersand, "custom_source",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Shared_ampersand, "config_path", "prev:open-paren/next:ident",
      0); (Logical_and_left_ampersand, "skipping", "rhs:starts_with",
      1); (Logical_and_right_ampersand, "skipping", "rhs:starts_with",
      1)];
    ham "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    ham "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    ham "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    ham "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    ham "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Shared_ampersand, "json", "prev:comma/next:macro", 0);
      (Mutable_ampersand, "prefix", "prev:open-paren/next:mut-ident",
      0); (Shared_ampersand, "output",
      "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Mutable_ampersand, "header", "prev:open-paren/next:mut-ident",
      1)];
    ham "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Shared_ampersand, "server", "prev:open-paren/next:ident", 0)];
    ham "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Shared_ampersand, "source", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "manifest", "prev:comma/next:field-chain", 0)];
    ham "cli/tests/plugin_cli.rs" "run" 1295 true [];
    ham "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    ham "cli/tests/queue.rs" "socket_test_home" 31 false [];
    ham "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    ham "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    ham "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [];

    (* cli/tests/rollout_trace.rs *)
    ham "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Shared_ampersand, "reduced", "prev:open-paren/next:field-chain",
      0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    ham "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Shared_ampersand, "codex", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "codex", "prev:open-paren/next:ident", 1)];
    ham "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Shared_ampersand, "AbsolutePathBuf::from_absolute_path",
      "prev:open-paren/next:path-call", 0); (Shared_ampersand, "server",
      "prev:open-paren/next:ident", 0); (Mutable_ampersand, "cli",
      "prev:open-paren/next:mut-ident", 0); (Shared_ampersand, "output",
      "prev:open-paren/next:field-chain", 0);
      (Logical_and_left_ampersand, "cfg", "rhs:code", 0);
      (Logical_and_right_ampersand, "cfg", "rhs:code", 0);
      (Logical_and_left_ampersand, "Some", "rhs:contains", 0);
      (Logical_and_right_ampersand, "Some", "rhs:contains", 0);
      (Logical_and_left_ampersand, "cfg", "rhs:contains", 0);
      (Logical_and_right_ampersand, "cfg", "rhs:contains", 0);
      (Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    ham "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Shared_ampersand, "control", "prev:open-paren/next:field-chain",
      1)];

    (* cli/tests/sandbox_tty.rs *)
    ham "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Shared_ampersand, "args", "prev:comma/next:ident", 0);
      (Shared_ampersand, "None", "prev:comma/next:ident", 0);
      (Slice_ampersand, "[]", "prev:open-paren/next:empty-slice", 0);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 2);
      (Logical_and_left_ampersand, "sent_input", "rhs:contains", 2);
      (Logical_and_right_ampersand, "sent_input", "rhs:contains", 2);
      (Shared_ampersand, "output", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "output", "prev:open-paren/next:ident", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    ham "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Logical_and_left_ampersand, "success", "rhs:contains", 0);
      (Logical_and_right_ampersand, "success", "rhs:contains", 0);
      (Shared_ampersand, "probe", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Shared_ampersand, "probe", "prev:open-paren/next:field-chain",
      0); (Logical_and_left_ampersand, "success", "rhs:contains", 0);
      (Logical_and_right_ampersand, "success", "rhs:contains", 0)];
    ham "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    ham "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Mutable_ampersand, "output", "prev:open-paren/next:mut-ident",
      0)];
    ham "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Shared_ampersand, "line", "prev:open-paren/next:ident", 0)];
    ham "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    ham "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    ham "cli/tests/worktree.rs" "git" 20 false
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
    ham "cli/tests/worktree.rs" "feed" 44 false
      [(Reference_pattern_ampersand, "byte",
      "prev:word:for/next:pattern", 0); (Shared_ampersand, "self",
      "prev:open-paren/next:field-chain", 2);
      (Logical_and_left_ampersand, "starts_with", "rhs:starts_with", 2);
      (Logical_and_right_ampersand, "starts_with", "rhs:starts_with",
      2); (Shared_ampersand, "self", "prev:open-paren/next:field-chain",
      2)];
    ham "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Shared_ampersand, "None", "prev:comma/next:ident", 0);
      (Slice_ampersand, "[]", "prev:open-paren/next:empty-slice", 0);
      (Mutable_ampersand, "exit", "prev:equals/next:mut-ident", 3);
      (Shared_ampersand, "String::from_utf8_lossy",
      "prev:open-paren/next:path-call", 4); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 4); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 4); (Shared_ampersand, "result",
      "prev:open-paren/next:ident", 0)];
    ham "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Shared_ampersand, "home", "prev:open-bracket/next:ident", 0);
      (Shared_ampersand, "source", "prev:comma/next:ident", 0);
      (Shared_ampersand, "launcher", "prev:comma/next:ident", 0);
      (Shared_ampersand, "launcher", "prev:comma/next:field-chain", 0);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 0);
      (Slice_ampersand, "array", "prev:comma/next:array", 0);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 0);
      (Slice_ampersand, "array", "prev:comma/next:array", 0);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 0);
      (Slice_ampersand, "array", "prev:comma/next:array", 0);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "launcher", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "home", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "home", "prev:comma/next:ident", 0);
      (Mutable_ampersand, "self", "prev:open-paren/next:mut-ident", 1);
      (Shared_ampersand, "bin", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "managed", "prev:comma/next:ident", 1);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "managed", "prev:comma/next:ident", 1);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "managed", "prev:comma/next:ident", 1);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "env", "prev:open-paren/next:ident", 1);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 2);
      (Slice_ampersand, "array", "prev:comma/next:array", 2);
      (Reference_type_ampersand, "wiremock::Request",
      "prev:colon/next:type-path", 1); (Shared_ampersand, "server",
      "prev:open-paren/next:ident", 1); (Shared_ampersand, "server",
      "prev:open-paren/next:ident", 1); (Reference_type_ampersand,
      "wiremock::Request", "prev:colon/next:type-path", 1);
      (Shared_ampersand, "observed_source",
      "prev:open-paren/next:ident", 3); (Slice_ampersand, "array",
      "prev:comma/next:array", 3); (Shared_ampersand, "observed_pool",
      "prev:open-paren/next:ident", 4); (Logical_and_left_ampersand,
      "starts_with", "rhs:contains", 4); (Logical_and_right_ampersand,
      "starts_with", "rhs:contains", 4); (Shared_ampersand, "path",
      "prev:open-paren/next:field-chain", 4); (Shared_ampersand,
      "checkout", "prev:open-paren/next:ident", 3); (Slice_ampersand,
      "array", "prev:comma/next:array", 3); (Shared_ampersand,
      "fs::read", "prev:open-paren/next:path-call", 3);
      (Shared_ampersand, "checkout", "prev:open-paren/next:ident", 3);
      (Shared_ampersand, "server", "prev:open-paren/next:ident", 1);
      (Logical_and_left_ampersand, "literal", "rhs:is_empty", 1);
      (Logical_and_right_ampersand, "literal", "rhs:is_empty", 1);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 3);
      (Shared_ampersand, "fork", "prev:comma/next:ident", 3);
      (Shared_ampersand, "source", "prev:comma/next:ident", 3);
      (Shared_ampersand, "isolated", "prev:comma/next:ident", 3);
      (Shared_ampersand, "source", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "program", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "untrusted_args", "prev:comma/next:ident", 2);
      (Shared_ampersand, "launcher", "prev:comma/next:ident", 2);
      (Shared_ampersand, "env", "prev:comma/next:ident", 2);
      (Logical_and_left_ampersand, "literal", "rhs:fork", 1);
      (Logical_and_right_ampersand, "literal", "rhs:fork", 1);
      (Shared_ampersand, "client_home", "prev:open-paren/next:ident",
      2); (Shared_ampersand, "client_db", "prev:open-paren/next:ident",
      2); (Shared_ampersand, "args", "prev:comma/next:ident", 1);
      (Shared_ampersand, "launcher", "prev:comma/next:ident", 1);
      (Shared_ampersand, "client_env", "prev:comma/next:ident", 1);
      (Shared_ampersand, "None", "prev:comma/next:ident", 1);
      (Slice_ampersand, "[]", "prev:open-paren/next:empty-slice", 1);
      (Shared_ampersand, "body", "prev:open-paren/next:ident", 5);
      (Logical_and_left_ampersand, "literal", "rhs:is_some_and", 7);
      (Logical_and_right_ampersand, "literal", "rhs:is_some_and", 7);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 5);
      (Shared_ampersand, "text", "prev:open-paren/next:ident", 5);
      (Logical_and_left_ampersand, "auth_failure", "rhs:contains", 5);
      (Logical_and_right_ampersand, "auth_failure", "rhs:contains", 5);
      (Logical_and_left_ampersand, "contains", "rhs:contains", 5);
      (Logical_and_right_ampersand, "contains", "rhs:contains", 5);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 5);
      (Logical_and_left_ampersand, "fork", "rhs:let:Ok", 1);
      (Logical_and_right_ampersand, "fork", "rhs:let:Ok", 1);
      (Shared_ampersand, "observed", "prev:equals/next:ident", 1);
      (Shared_ampersand, "home", "prev:open-paren/next:ident", 4);
      (Shared_ampersand, "thread_id", "prev:comma/next:ident", 4);
      (Shared_ampersand, "String::from_utf8_lossy",
      "prev:open-paren/next:path-call", 6); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 6); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 6); (Logical_and_left_ampersand,
      "literal", "rhs:analytics", 1); (Logical_and_right_ampersand,
      "literal", "rhs:analytics", 1); (Logical_and_left_ampersand,
      "analytics", "rhs:matches", 1); (Logical_and_right_ampersand,
      "analytics", "rhs:matches", 1); (Shared_ampersand,
      "String::from_utf8_lossy", "prev:open-paren/next:path-call", 4);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 4);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 4);
      (Shared_ampersand, "client_db", "prev:open-paren/next:ident", 3);
      (Shared_ampersand, "body", "prev:open-paren/next:field-chain", 7);
      (Logical_and_left_ampersand, "literal", "rhs:attribute", 7);
      (Logical_and_right_ampersand, "literal", "rhs:attribute", 7);
      (Shared_ampersand, "String::from_utf8_lossy",
      "prev:open-paren/next:path-call", 7); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 7); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 7); (Logical_and_left_ampersand,
      "matches", "rhs:is_ok", 1); (Logical_and_right_ampersand,
      "matches", "rhs:is_ok", 1); (Logical_and_left_ampersand, "fork",
      "rhs:backend", 2); (Logical_and_right_ampersand, "fork",
      "rhs:backend", 2); (Shared_ampersand, "String::from_utf8_lossy",
      "prev:open-paren/next:path-call", 6); (Shared_ampersand, "bytes",
      "prev:open-paren/next:ident", 6); (Shared_ampersand,
      "String::from_utf8_lossy", "prev:open-paren/next:path-call", 3);
      (Shared_ampersand, "bytes", "prev:open-paren/next:ident", 3);
      (Logical_and_left_ampersand, "cfg", "rhs:contains", 1);
      (Logical_and_right_ampersand, "cfg", "rhs:contains", 1);
      (Shared_ampersand, "request", "prev:open-paren/next:field-chain",
      1); (Shared_ampersand, "update", "prev:equals/next:index-chain",
      3); (Shared_ampersand, "next_owner", "prev:open-paren/next:ident",
      1); (Shared_ampersand, "checkout", "prev:open-paren/next:ident",
      1); (Slice_ampersand, "array", "prev:comma/next:array", 1);
      (Shared_ampersand, "expected", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "launcher", "prev:open-paren/next:field-chain",
      2); (Shared_ampersand, "home", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "sqlite", "prev:open-paren/next:field-chain",
      2); (Shared_ampersand, "next_owner", "prev:open-paren/next:ident",
      2); (Shared_ampersand, "db", "prev:open-paren/next:ident", 2);
      (Shared_ampersand, "home_config", "prev:open-paren/next:ident",
      2); (Shared_ampersand, "home_config",
      "prev:open-paren/next:ident", 2); (Shared_ampersand, "cache",
      "prev:open-paren/next:ident", 3); (Shared_ampersand,
      "codex_config::loader::project_trust_key",
      "prev:open-paren/next:path-call", 5); (Shared_ampersand,
      "checkout", "prev:open-paren/next:ident", 5); (Shared_ampersand,
      "server", "prev:open-paren/next:ident", 2); (Shared_ampersand,
      "source", "prev:open-paren/next:ident", 2); (Slice_ampersand,
      "array", "prev:comma/next:array", 2); (Shared_ampersand,
      "program", "prev:open-paren/next:ident", 2); (Slice_ampersand,
      "array", "prev:comma/next:array", 2); (Shared_ampersand,
      "launcher", "prev:comma/next:ident", 2); (Shared_ampersand, "env",
      "prev:comma/next:ident", 2); (Shared_ampersand, "source",
      "prev:open-paren/next:ident", 2); (Slice_ampersand, "array",
      "prev:comma/next:array", 2); (Shared_ampersand, "cache",
      "prev:open-paren/next:ident", 3); (Shared_ampersand,
      "codex_config::loader::project_trust_key",
      "prev:open-paren/next:path-call", 5); (Shared_ampersand, "source",
      "prev:open-paren/next:field-chain", 5); (Shared_ampersand,
      "server", "prev:open-paren/next:ident", 2); (Shared_ampersand,
      "program", "prev:open-paren/next:ident", 2); (Slice_ampersand,
      "array", "prev:comma/next:array", 2); (Shared_ampersand,
      "launcher", "prev:comma/next:ident", 2); (Shared_ampersand, "env",
      "prev:comma/next:ident", 2); (Shared_ampersand, "literal",
      "prev:open-paren/next:string", 2); (Shared_ampersand, "literal",
      "prev:open-paren/next:string", 2); (Shared_ampersand, "source",
      "prev:open-paren/next:ident", 2); (Slice_ampersand, "array",
      "prev:comma/next:array", 2); (Slice_ampersand, "array",
      "prev:comma/next:array", 2); (Shared_ampersand, "home_config",
      "prev:open-paren/next:ident", 2); (Shared_ampersand, "cache",
      "prev:open-paren/next:ident", 3); (Shared_ampersand, "source",
      "prev:open-paren/next:ident", 0); (Slice_ampersand, "array",
      "prev:comma/next:array", 0); (Shared_ampersand, "source",
      "prev:open-paren/next:ident", 0); (Slice_ampersand, "array",
      "prev:comma/next:array", 0); (Shared_ampersand, "program",
      "prev:open-paren/next:ident", 0); (Slice_ampersand, "array",
      "prev:comma/next:array", 0); (Shared_ampersand, "launcher",
      "prev:comma/next:ident", 0); (Shared_ampersand, "env",
      "prev:comma/next:ident", 0); (Shared_ampersand, "source",
      "prev:open-paren/next:ident", 0); (Slice_ampersand, "array",
      "prev:comma/next:array", 0); (Shared_ampersand, "format",
      "prev:open-paren/next:macro", 0); (Shared_ampersand, "retained",
      "prev:open-paren/next:field-chain", 0)];
    ham "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    ham "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    ham "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [];

    (* exec/tests/suite/approval_policy.rs *)
    ham "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Shared_ampersand, "server", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "server", "prev:open-paren/next:ident", 0)];
    ham "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    ham "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Shared_ampersand, "request", "prev:open-paren/next:field-chain",
      0)];

    (* exec/tests/suite/daybreak.rs *)
    ham "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
    ham "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Shared_ampersand, "json", "prev:open-paren/next:macro", 0);
      (Shared_ampersand, "catalog", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "json", "prev:open-paren/next:macro", 0);
      (Shared_ampersand, "server", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "server", "prev:open-paren/next:ident", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    ham "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    ham "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [];

    (* exec/tests/suite/resume.rs *)
    ham "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Logical_and_left_ampersand, "Some", "rhs:let:Some", 2);
      (Logical_and_right_ampersand, "Some", "rhs:let:Some", 2);
      (Logical_and_left_ampersand, "get", "rhs:and_then", 2);
      (Logical_and_right_ampersand, "get", "rhs:and_then", 2);
      (Logical_and_left_ampersand, "Some", "rhs:contains", 2);
      (Logical_and_right_ampersand, "Some", "rhs:contains", 2)];
    ham "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    ham "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [];
    ham "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Shared_ampersand, "response_id", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "message_id", "prev:open-paren/next:ident",
      0); (Shared_ampersand, "response_id",
      "prev:open-paren/next:ident", 0)];
    ham "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    ham "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Slice_ampersand, "array", "prev:comma/next:array", 0);
      (Shared_ampersand, "codex_linux_sandbox_exe",
      "prev:comma/next:ident", 0); (Shared_ampersand, "None",
      "prev:comma/next:ident", 0)];
    ham "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Shared_ampersand, "permission_profile",
      "prev:open-paren/next:ident", 0); (Shared_ampersand,
      "command_cwd", "prev:comma/next:ident", 0); (Shared_ampersand,
      "sandbox_cwd", "prev:comma/next:ident", 0)];
    ham "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [];
    ham "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Shared_ampersand, "buf", "prev:equals/next:index-chain", 1);
      (Shared_ampersand, "msg", "prev:comma/next:index-chain", 1)];
    ham "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Shared_ampersand, "sandbox_cwd", "prev:comma/next:ident", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    ham "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Shared_ampersand, "workspace", "prev:open-paren/next:ident", 0)];
    ham "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Shared_ampersand, "file_system_policy",
      "prev:open-paren/next:ident", 0)];
    ham "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    ham "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    ham "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    ham "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    ham "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    ham "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    ham "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Shared_ampersand, "proceed", "prev:open-paren/next:ident", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    ham "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    ham "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Shared_ampersand, "fifo", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "fifo", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "server", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "args", "prev:comma/next:field-chain", 0);
      (Shared_ampersand, "test", "prev:open-paren/next:ident", 0);
      (Shared_ampersand, "server", "prev:comma/next:ident", 0);
      (Reference_type_ampersand, "dyn", "prev:colon/next:mut-dyn", 0);
      (Mutable_ampersand, "array", "prev:open-paren/next:mut-array", 0);
      (Shared_ampersand, "pid", "prev:comma/next:ident", 0);
      (Mutable_ampersand, "array", "prev:open-paren/next:mut-array", 0)];

    (* exec/tests/suite/worktree.rs *)
    ham "exec/tests/suite/worktree.rs" "git" 24 false
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
    ham "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Shared_ampersand, "output", "prev:open-paren/next:field-chain",
      0)];
  ]

let live_helper_ampersand_case_count =
  List.length live_helper_ampersand_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.ham_file c.ham_name c.ham_line)
       live_helper_ampersand_cases)

let all_entries =
  List.concat_map (fun c -> c.ham_entries)
    live_helper_ampersand_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.ham_entries)
       live_helper_ampersand_cases)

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
      + if domain_of_file c.ham_file = domain then
          List.length c.ham_entries
        else 0)
    0 live_helper_ampersand_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.ham_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.ham_entries)
        else 0)
    0 live_helper_ampersand_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.ham_file = domain)
       live_helper_ampersand_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.ham_file = domain
         && c.ham_entries <> [])
       live_helper_ampersand_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.ham_entries))
         = n)
       live_helper_ampersand_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.ham_async = async_ then
          List.length c.ham_entries
        else 0)
    0 live_helper_ampersand_cases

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
              c.ham_entries)))
    0 live_helper_ampersand_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)


let live_helper_ampersand_goldens_check () =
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
  let round60_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_pipe_surface
           in
           key c.hpi_file c.hpi_name c.hpi_line)
         Codex_cli_live_test_helper_pipe_surface
         .live_helper_pipe_cases)
  in
  let borrow_entries =
    List.concat_map
      (fun c ->
        let open
          Codex_cli_live_test_helper_borrow_surface
        in
        c.hb_entries)
      Codex_cli_live_test_helper_borrow_surface
      .live_helper_borrow_cases
  in
  let borrow_kind_count kind =
    List.length
      (List.filter (fun (k, _, _, _) -> k = kind)
         borrow_entries)
  in
  let and_and_count =
    List.length
      (List.filter
         (fun (k, _, _, _) ->
           k
           = Codex_cli_live_test_helper_operator_surface
             .And_and)
         (List.concat_map
            (fun c ->
              let open
                Codex_cli_live_test_helper_operator_surface
              in
              c.ho_entries)
            Codex_cli_live_test_helper_operator_surface
            .live_helper_operator_cases))
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-60 rows",
      live_helper_ampersand_case_count = 141
      && row_keys = registry_keys
      && row_keys = round60_keys );
    ( "row order and async flags agree with round 60, \
       55 async",
      List.length
        (List.filter (fun c -> c.ham_async)
           live_helper_ampersand_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_pipe_surface
             in
             c.ham_file = d.hpi_file
             && c.ham_name = d.hpi_name
             && c.ham_line = d.hpi_line
             && c.ham_async = d.hpi_async)
           live_helper_ampersand_cases
           Codex_cli_live_test_helper_pipe_surface
           .live_helper_pipe_cases );
    ( "496 entries in 78 helpers, 63 spelling none",
      List.length all_entries = 496
      && List.length
           (List.filter
              (fun c -> c.ham_entries <> [])
              live_helper_ampersand_cases)
         = 78 );
    ( "async 380 against sync 116 entries, 40 async \
       and 38 sync helpers carrying",
      entries_of_async true = 380
      && entries_of_async false = 116
      && List.length
           (List.filter
              (fun c -> c.ham_async && c.ham_entries <> [])
              live_helper_ampersand_cases)
         = 40
      && List.length
           (List.filter
              (fun c ->
                (not c.ham_async) && c.ham_entries <> [])
              live_helper_ampersand_cases)
         = 38 );
    ( "414 integration, 42 exec, 21 support, 19 doctor \
       entries",
      domain_entries Integration_helper = 414
      && domain_entries Exec_helper = 42
      && domain_entries Support_helper = 21
      && domain_entries Doctor_helper = 19 );
    ( "95/32/5/9 rows, 51/16/4/7 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 51
      && domain_cases_with_entries Exec_helper = 16
      && domain_cases_with_entries Doctor_helper = 4
      && domain_cases_with_entries Support_helper = 7 );
    ( "39 files define helpers, 28 carry entries",
      distinct
        (List.map (fun c -> c.ham_file)
           live_helper_ampersand_cases)
      = 39
      && distinct
           (List.map (fun c -> c.ham_file)
              (List.filter
                 (fun c -> c.ham_entries <> [])
                 live_helper_ampersand_cases))
         = 28 );
    ( "max 155 entries in one helper, top two hold \
       260, next 16",
      max_entries None = 155
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.ham_name = "worktree_start_and_fork"
                 || c.ham_name = "daemon_startup"
               then List.length c.ham_entries
               else 0)
           0 live_helper_ampersand_cases
         = 260
      && List.for_all
           (fun c ->
             c.ham_name <> "packaged_daemon_launch"
             || List.length c.ham_entries = 16)
           live_helper_ampersand_cases );
    ( "Shared_ampersand 333 in 68: output 21, source \
       19, bytes 17, prev open-paren 252",
      kind_count Shared_ampersand = 333
      && kind_cases Shared_ampersand = 68
      && kind_subject_count Shared_ampersand "output"
         = 21
      && kind_subject_count Shared_ampersand "source"
         = 19
      && kind_subject_count Shared_ampersand "bytes"
         = 17
      && kind_detail_contains_count Shared_ampersand
           "prev:open-paren/"
         = 252
      && kind_detail_count Shared_ampersand
           "prev:open-paren/next:ident"
         = 163
      && kind_detail_count Shared_ampersand
           "prev:open-paren/next:field-chain"
         = 59 );
    ( "shared next forms ident 220, field-chain 70, \
       path-call 17, deref and string 2",
      kind_detail_contains_count Shared_ampersand
        "/next:ident"
      = 220
      && kind_detail_contains_count Shared_ampersand
           "/next:field-chain"
         = 70
      && kind_detail_contains_count Shared_ampersand
           "/next:path-call"
         = 17
      && kind_detail_contains_count Shared_ampersand
           "/next:deref"
         = 2
      && kind_detail_contains_count Shared_ampersand
           "/next:string"
         = 2
      && kind_detail_count Shared_ampersand
           "prev:pipe/next:index-chain"
         = 1 );
    ( "Slice_ampersand 27 in 10: array 21, empty \
       slice 6, prev comma 19",
      kind_count Slice_ampersand = 27
      && kind_cases Slice_ampersand = 10
      && kind_subject_count Slice_ampersand "array" = 21
      && kind_subject_count Slice_ampersand "[]" = 6
      && kind_detail_count Slice_ampersand
           "prev:comma/next:array"
         = 19
      && kind_detail_count Slice_ampersand
           "prev:colon/next:empty-slice"
         = 2 );
    ( "Mutable_ampersand 15 in 12: line/self/array 2, \
       prev open-paren 12",
      kind_count Mutable_ampersand = 15
      && kind_cases Mutable_ampersand = 12
      && kind_subject_count Mutable_ampersand "line" = 2
      && kind_subject_count Mutable_ampersand "self" = 2
      && kind_subject_count Mutable_ampersand "array" = 2
      && kind_detail_contains_count Mutable_ampersand
           "prev:open-paren/"
         = 12
      && kind_detail_count Mutable_ampersand
           "prev:word:in/next:mut-ident"
         = 1
      && kind_detail_count Mutable_ampersand
           "prev:equals/next:mut-ident"
         = 1 );
    ( "Reference_type_ampersand 12 in 6, all async: \
       str and wiremock::Request 4, [u8] 3, dyn 1",
      kind_count Reference_type_ampersand = 12
      && kind_cases Reference_type_ampersand = 6
      && kind_subject_count Reference_type_ampersand
           "str"
         = 4
      && kind_subject_count Reference_type_ampersand
           "wiremock::Request"
         = 4
      && kind_subject_count Reference_type_ampersand
           "[u8]"
         = 3
      && kind_subject_count Reference_type_ampersand
           "dyn"
         = 1
      && kind_detail_count Reference_type_ampersand
           "prev:colon/next:mut-dyn"
         = 1
      && List.for_all
           (fun c ->
             (not
                (List.exists
                   (fun (k, _, _, _) ->
                     k = Reference_type_ampersand)
                   c.ham_entries))
             || c.ham_async)
           live_helper_ampersand_cases );
    ( "sole Reference_pattern_ampersand is for &byte, \
       sync, depth 0",
      kind_count Reference_pattern_ampersand = 1
      && kind_cases Reference_pattern_ampersand = 1
      && kind_subject_count
           Reference_pattern_ampersand "byte"
         = 1
      && kind_detail_count Reference_pattern_ampersand
           "prev:word:for/next:pattern"
         = 1 );
    ( "Logical_and_left/right 54 each in 12: literal \
       12, rhs:contains 15, let-chain 2 each",
      kind_count Logical_and_left_ampersand = 54
      && kind_count Logical_and_right_ampersand = 54
      && kind_cases Logical_and_left_ampersand = 12
      && kind_cases Logical_and_right_ampersand = 12
      && kind_subject_count Logical_and_left_ampersand
           "literal"
         = 12
      && kind_detail_count Logical_and_left_ampersand
           "rhs:contains"
         = 15
      && kind_detail_count Logical_and_left_ampersand
           "rhs:let:Some"
         = 2
      && kind_detail_count Logical_and_left_ampersand
           "rhs:let:Ok"
         = 2 );
    ( "singles 388, adjacent pairs 54: no bitwise-and \
       or and-assign",
      kind_count Shared_ampersand
      + kind_count Slice_ampersand
      + kind_count Mutable_ampersand
      + kind_count Reference_type_ampersand
      + kind_count Reference_pattern_ampersand
      = 388
      && kind_count Logical_and_left_ampersand = 54 );
    ( "single kinds equal round-45 registry, logical \
       halves equal round-40 And_and",
      borrow_kind_count
        Codex_cli_live_test_helper_borrow_surface
        .Shared_borrow
      = kind_count Shared_ampersand
      && borrow_kind_count
           Codex_cli_live_test_helper_borrow_surface
           .Slice_borrow
         = kind_count Slice_ampersand
      && borrow_kind_count
           Codex_cli_live_test_helper_borrow_surface
           .Mutable_borrow
         = kind_count Mutable_ampersand
      && borrow_kind_count
           Codex_cli_live_test_helper_borrow_surface
           .Reference_type
         = kind_count Reference_type_ampersand
      && borrow_kind_count
           Codex_cli_live_test_helper_borrow_surface
           .Reference_pattern
         = kind_count Reference_pattern_ampersand
      && and_and_count
         = kind_count Logical_and_left_ampersand );
    ( "preceding tokens over singles: open-paren 272, \
       comma 92, equals and colon 10",
      kind_detail_contains_count Shared_ampersand
          "prev:open-paren/"
      + kind_detail_contains_count Slice_ampersand
          "prev:open-paren/"
      + kind_detail_contains_count Mutable_ampersand
          "prev:open-paren/"
      + kind_detail_contains_count
          Reference_type_ampersand "prev:open-paren/"
      = 272
      && kind_detail_contains_count Shared_ampersand
           "prev:comma/"
         + kind_detail_contains_count Slice_ampersand
             "prev:comma/"
         + kind_detail_contains_count Mutable_ampersand
             "prev:comma/"
         + kind_detail_contains_count
             Reference_type_ampersand "prev:comma/"
         = 92 );
    ( "one/two/three/four/six kinds 57/9/6/4/2, empty \
       63, no five or seven",
      cases_with_kind_count 1 = 57
      && cases_with_kind_count 2 = 9
      && cases_with_kind_count 3 = 6
      && cases_with_kind_count 4 = 4
      && cases_with_kind_count 6 = 2
      && cases_with_kind_count 0 = 63
      && cases_with_kind_count 5 = 0
      && cases_with_kind_count 7 = 0 );
    ( "147 distinct subjects, literal 26 the mode; 58 \
       distinct details, ident detail 163",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 147
      && subject_count "literal" = 26
      && subject_count "array" = 23
      && subject_count "output" = 22
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 58
      && detail_count "prev:open-paren/next:ident"
         = 163
      && detail_count "rhs:contains" = 30 );
    ( "doctor shared-only; support shared plus slice; \
       exec 3 logical-ands, no pattern",
      domain_kind_count Doctor_helper Shared_ampersand
      = 19
      && domain_entries Doctor_helper = 19
      && domain_kind_count Support_helper
           Slice_ampersand
         = 1
      && domain_kind_count Exec_helper
           Logical_and_left_ampersand
         = 3
      && domain_kind_count Exec_helper
           Reference_pattern_ampersand
         = 0
      && domain_kind_count Integration_helper
           Logical_and_left_ampersand
         = 51 );
    ( "brace depth 0/1/2/3/4/5/6/7/8/9 as \
       212/102/73/32/23/30/6/16/0/2",
      depth_count 0 = 212
      && depth_count 1 = 102
      && depth_count 2 = 73
      && depth_count 3 = 32
      && depth_count 4 = 23
      && depth_count 5 = 30
      && depth_count 6 = 6
      && depth_count 7 = 16
      && depth_count 8 = 0
      && depth_count 9 = 2 );
  ]
