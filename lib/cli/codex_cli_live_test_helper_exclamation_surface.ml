(* Cli completeness deepening round 62: live-test
   helper-body exclamation surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-61 transcribed the helper definitions,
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
   trailing-comma, semicolon, colon, equals, pipe and
   ampersand surfaces, but no round registered the
   exclamation characters the 141 helper fns
   themselves spell as one surface -- the macro bangs
   round 37 counted from the invocation side and the
   negation and not-equal bangs round 40 counted as
   operators.  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their parent
   and counted in their own row, closure bodies
   included; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-61 rows exactly with
   async agreement): 464 entries in 79 helpers, the
   other 62 spelling no exclamation in-body.
   Async-led: 46 of 55 async helpers carry 354
   entries against 33 of 86 sync carrying 110.
   Domains integration 390 entries in 48 helpers,
   exec 58/23, support 12/6, doctor 4/2; 39 files
   define helpers, 27 carry entries; max 98 in
   daemon_startup, then worktree_start_and_fork 89
   and packaged_daemon_launch 44 -- the three
   scenario helpers hold 231 of the 464.  The subject
   is the qualified macro name as written for a macro
   bang, the terminal operand head for a negation
   (last postfix call or bare name, round 40's
   subject) and the left-hand terminal head for a
   not-equal; the detail is delim:<delimiter>/
   prev:<preceding token class before the macro
   name> for a macro bang, prev:<preceding token
   class>/next:<operand form> for a negation and
   rhs:<right-hand head, deref stripped> for a
   not-equal; the int is the brace depth of the
   exclamation inside the helper body (0 at body top
   level; struct and json! braces count, so it is
   syntactic nesting, not block nesting alone).
   Head names and counts only, no fixture values.

   - Macro_exclamation 375 in 74 helpers (285 async
     against 90 sync), the assertion/format spine
     seen from the spelling side: delim paren 346,
     bracket 21 (every vec!), brace 8 (tokio::select
     7 and insta::allow_duplicates); prev semicolon
     136, open-brace 53, equals 45, open-paren 39,
     comma 19, word:if 18 (cfg! guards and negated
     conditions), close-brace 17, colon 9, ampersand
     8 (borrowed format!/json! arguments), body-start
     7, fat-arrow 7, or-or 6, bang 4 (the negated
     matches! pair counted again below as negations),
     close-bracket/and-and 2 each, equal-equal/pipe/
     open-bracket 1 each.  Subjects format 70,
     assert 68, assert_eq 58, ensure 37, json 25,
     matches 23, vec 21; 44 path-qualified
     (serde_json::json 14, anyhow::ensure 8,
     tokio::select 7, anyhow::bail 6,
     insta::assert_snapshot 3, six singletons);
     26 distinct subjects, 9 singletons.
   - Negation_exclamation 75 in 21 helpers (58 async
     against 17 sync): prev open-paren 31 (assert!/
     ensure! arguments), word:if 23, and-and 11,
     word:while 6, open-brace 3, pipe 1 (the |c|
     closure tail); next call 59, name 12, macro 4
     (every one !matches!).  Subjects exists 16,
     contains 14, success 9, is_empty 7, starts_with
     and matches 4 each, any 3; 22 distinct subjects,
     12 singletons.  The next:call count reads 59
     here against round 40's operand:call 57 because
     the feed literal-receiver starts_with pair is a
     call from the spelling side where round 40
     entered it as operand:name; subjects and depths
     agree entry for entry.
   - Not_equal_exclamation 14 in 5 helpers (11 async
     against 3 sync): rhs Some 7 (the credential-
     store and and_then guards), literal 2,
     previous_pid 2 (both deref-stripped
     *previous_pid), existing_daemon/elevated/
     literal:0 1 each; subjects and_then 3,
     cli_auth_credentials_store/as_deref/command/
     read 2 each, Some/exists/code 1 each; depth 0
     holds 6, 1 holds 4, 5 the deepest 4.  No
     never-type, macro-definition or attribute bang
     occurs in any helper body: every exclamation is
     a macro, negation or not-equal bang, decided by
     adjacency alone.
   - 54 distinct subjects, format 70 the mode, then
     assert 68, assert_eq 58, matches 27 across kinds
     (23 macro plus 4 negation), exists 17 (16
     negation plus 1 not-equal); 43 distinct details,
     delim:paren/prev:semicolon 135 the mode, then
     delim:paren/prev:open-brace 49 and
     delim:paren/prev:equals 38.  Brace depth 0
     holds 190 entries, 1 holds 123, 2 holds 65, 3
     holds 17, 4 holds 12, 5 holds 39, 6 holds 8, 7
     holds 4, 8 the deepest 6 (all macro bangs).
     Kinds per helper: 60 carry one (55 macro-only, 4
     negation-only, 1 not-equal-only), 17 two (15
     macro+negation, 2 macro+not-equal), 2 all three
     (daemon_startup and worktree_start_and_fork), 62
     none.  Doctor is macro-only (4 of 4), support
     macro plus negation, exec holds 3 of the 14
     not-equals.

   Outside the taxonomy, counted here: the 141
   bodies spell 464 exclamation characters outside
   strings and comments and every one is entered
   above -- 375 macro bangs, 75 negations and the 14
   bangs inside the not-equal operators; no
   exclamation hides in an attribute or a macro
   definition inside a helper body.  Recheck of
   rounds 37/40/61 against this extractor
   (registered, earlier rounds not rewritten): the
   row set, order and async flags reproduce round 61
   exactly; the 375 macro bangs reproduce round 37
   entry for entry -- per-helper counts and qualified
   names in body order agree on all 375, its
   delimiter/first-argument detail read here as
   delim/prev spelling; the 75 negations and 14
   not-equals reproduce round 40's Negation and
   Not_equal entries entry for entry on subject and
   depth, with the single form-reading difference
   for the feed literal pair noted above.
   Extractor deviations found and fixed this round,
   each pinned by the goldens: the negation operand
   scan first overran the condition block brace into
   the guarded body (send/from_millis subjects) until
   the operand was parsed as a postfix chain, and
   the not-equal depth first read 0 until the
   parenthesis-matching counter stopped shadowing
   the brace depth.  The 漏登记 is the
   exclamation layer itself: 464 characters no round
   registered as a surface, in particular the 136
   semicolon-led statement macros and the 31
   open-paren-led assert/ensure negations.  No
   production deviation found this round (test-only
   surface, no production cli code touched).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-61 rows
   (exact set and order equality on file/name/line,
   async agreement), the macro total and per-helper
   counts against the round-37 registry and the
   negation/not-equal totals against round 40's
   entries, and pin every kind, subject and shape,
   per-domain splits and depths.  Nothing here runs
   a test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper exclamation data is upstream
   semantics copied 1:1; head names and counts only,
   no fixture values). *)



type helper_exclamation_kind =
  | Macro_exclamation
  | Negation_exclamation
  | Not_equal_exclamation

type helper_exclamation_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_exclamation_case = {
  hex_file : string;
  hex_name : string;
  hex_line : int;
  hex_async : bool;
  hex_entries :
    (helper_exclamation_kind * string * string * int) list;
      (* kind, macro/operand/left-hand head, delim/prev,
         prev/next or rhs form, brace depth, in body
         order *)
}

let hex file name line async_ entries =
  {
    hex_file = file;
    hex_name = name;
    hex_line = line;
    hex_async = async_;
    hex_entries = entries;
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

let live_helper_exclamation_cases =
  [


    (* cli/tests/app_server.rs *)
    hex "cli/tests/app_server.rs" "codex_command" 14 false
      [];

    (* cli/tests/app_server_daemon/package.rs *)
    hex "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "cfg", "delim:paren/prev:word:if", 0);
      (Macro_exclamation, "cfg", "delim:paren/prev:word:if", 0);
      (Macro_exclamation, "serde_json::json",
      "delim:paren/prev:ampersand", 0); (Macro_exclamation, "env",
      "delim:paren/prev:colon", 1); (Macro_exclamation, "ensure",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert",
      "delim:paren/prev:open-brace", 2); (Negation_exclamation,
      "exists", "prev:open-paren/next:call", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 1); (Negation_exclamation,
      "success", "prev:open-paren/next:call", 1); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "assert", "delim:paren/prev:open-brace", 2);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 2);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 1);
      (Negation_exclamation, "success", "prev:open-paren/next:call", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:open-brace", 2);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 2);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert_ne", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:close-brace", 1);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 1);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert_ne", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 1);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:open-brace",
      2); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:close-brace", 1); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:open-brace", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hex "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Macro_exclamation, "cfg", "delim:paren/prev:word:if", 0);
      (Macro_exclamation, "format", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "format", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 1)];
    hex "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [];
    hex "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Macro_exclamation, "format", "delim:paren/prev:or-or", 0)];
    hex "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [];
    hex "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Negation_exclamation, "success", "prev:word:if/next:call", 1);
      (Macro_exclamation, "ensure", "delim:paren/prev:close-brace", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hex "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [];

    (* cli/tests/cloud_config.rs *)
    hex "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Not_equal_exclamation, "cli_auth_credentials_store", "rhs:Some",
      0); (Not_equal_exclamation, "as_deref", "rhs:Some", 0);
      (Macro_exclamation, "eprintln", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 0)];
    hex "cli/tests/cloud_config.rs" "new" 105 true
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/cloud_config.rs" "command" 142 false
      [];
    hex "cli/tests/cloud_config.rs" "output" 160 true
      [(Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:body-start",
      0)];
    hex "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Macro_exclamation, "json", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Macro_exclamation, "format", "delim:paren/prev:comma", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Negation_exclamation, "success", "prev:open-paren/next:call", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hex "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Negation_exclamation, "try_exists", "prev:word:while/next:call",
      1); (Macro_exclamation, "format", "delim:paren/prev:equals", 0)];
    hex "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [];

    (* cli/tests/daemon_startup.rs *)
    hex "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Macro_exclamation, "format", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 1);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 1)];
    hex "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Macro_exclamation, "anyhow::ensure",
      "delim:paren/prev:close-bracket", 0); (Macro_exclamation,
      "matches", "delim:paren/prev:equals", 0); (Macro_exclamation,
      "matches", "delim:paren/prev:equals", 0); (Macro_exclamation,
      "vec", "delim:bracket/prev:open-paren", 1); (Macro_exclamation,
      "format", "delim:paren/prev:comma", 0); (Macro_exclamation,
      "format", "delim:paren/prev:open-brace", 1); (Macro_exclamation,
      "matches", "delim:paren/prev:word:if", 0); (Not_equal_exclamation,
      "command", "rhs:literal", 0); (Macro_exclamation, "matches",
      "delim:paren/prev:equals", 0); (Negation_exclamation,
      "bedrock_onboarding", "prev:word:if/next:name", 0);
      (Negation_exclamation, "custom_oss", "prev:and-and/next:name", 0);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 1);
      (Macro_exclamation, "matches", "delim:paren/prev:word:if", 0);
      (Negation_exclamation, "starts_with", "prev:open-brace/next:call",
      2); (Negation_exclamation, "starts_with",
      "prev:and-and/next:call", 2); (Negation_exclamation, "matches",
      "prev:and-and/next:macro", 2); (Macro_exclamation, "matches",
      "delim:paren/prev:bang", 2); (Macro_exclamation, "vec",
      "delim:bracket/prev:equals", 0); (Macro_exclamation, "matches",
      "delim:paren/prev:word:if", 0); (Macro_exclamation, "cfg",
      "delim:paren/prev:word:if", 1); (Not_equal_exclamation, "command",
      "rhs:literal", 1); (Macro_exclamation, "matches",
      "delim:paren/prev:word:if", 1); (Negation_exclamation,
      "disabling", "prev:and-and/next:name", 1); (Macro_exclamation,
      "ensure", "delim:paren/prev:semicolon", 2); (Macro_exclamation,
      "matches", "delim:paren/prev:word:if", 1); (Negation_exclamation,
      "persisted", "prev:and-and/next:name", 2); (Macro_exclamation,
      "unreachable", "delim:paren/prev:fat-arrow", 3);
      (Macro_exclamation, "serde_json::json", "delim:paren/prev:equals",
      3); (Macro_exclamation, "serde_json::json",
      "delim:paren/prev:equals", 3); (Macro_exclamation, "format",
      "delim:paren/prev:open-paren", 3); (Macro_exclamation, "format",
      "delim:paren/prev:comma", 3); (Macro_exclamation, "cfg",
      "delim:paren/prev:word:if", 1); (Macro_exclamation, "vec",
      "delim:bracket/prev:equals", 2); (Macro_exclamation, "vec",
      "delim:bracket/prev:equals", 1); (Macro_exclamation,
      "tokio::select", "delim:brace/prev:equals", 3);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 4);
      (Negation_exclamation, "contains", "prev:open-paren/next:call",
      4); (Negation_exclamation, "is_empty", "prev:word:if/next:call",
      4); (Negation_exclamation, "is_whitespace", "prev:pipe/next:call",
      3); (Negation_exclamation, "contains", "prev:word:if/next:call",
      5); (Negation_exclamation, "any", "prev:and-and/next:call", 4);
      (Negation_exclamation, "contains", "prev:and-and/next:call", 5);
      (Negation_exclamation, "is_ok_and", "prev:open-paren/next:call",
      5); (Not_equal_exclamation, "Some", "rhs:existing_daemon", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 6);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 6);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Macro_exclamation, "matches", "delim:paren/prev:word:if", 4);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Negation_exclamation, "contains", "prev:open-paren/next:call",
      5); (Macro_exclamation, "format", "delim:paren/prev:equals", 5);
      (Macro_exclamation, "codex_utils_cargo_bin::find_resource",
      "delim:paren/prev:equals", 5); (Macro_exclamation,
      "insta::with_settings", "delim:paren/prev:semicolon", 5);
      (Macro_exclamation, "insta::assert_snapshot",
      "delim:paren/prev:open-brace", 6); (Macro_exclamation, "ensure",
      "delim:paren/prev:semicolon", 5); (Not_equal_exclamation, "read",
      "rhs:previous_pid", 5); (Macro_exclamation, "ensure",
      "delim:paren/prev:open-brace", 6); (Macro_exclamation, "ensure",
      "delim:paren/prev:open-brace", 6); (Negation_exclamation,
      "persisted", "prev:and-and/next:name", 7); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 7); (Macro_exclamation,
      "serde_json::json", "delim:paren/prev:comma", 7);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 5);
      (Macro_exclamation, "format", "delim:paren/prev:open-paren", 8);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 8);
      (Macro_exclamation, "format", "delim:paren/prev:equal-equal", 8);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 8);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 8);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 8);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Not_equal_exclamation, "read", "rhs:previous_pid", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 5);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Not_equal_exclamation, "exists", "rhs:elevated", 5);
      (Macro_exclamation, "ensure", "delim:paren/prev:open-brace", 5);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 5);
      (Negation_exclamation, "elevated", "prev:word:if/next:name", 5);
      (Macro_exclamation, "insta::assert_snapshot",
      "delim:paren/prev:semicolon", 6); (Macro_exclamation,
      "anyhow::bail", "delim:paren/prev:close-brace", 2);
      (Macro_exclamation, "matches", "delim:paren/prev:word:if", 1);
      (Macro_exclamation, "matches", "delim:paren/prev:and-and", 1);
      (Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 2);
      (Macro_exclamation, "format", "delim:paren/prev:or-or", 1);
      (Macro_exclamation, "anyhow::bail", "delim:paren/prev:open-brace",
      2); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "vec", "delim:bracket/prev:open-paren",
      1); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      2); (Macro_exclamation, "ensure", "delim:paren/prev:close-brace",
      0)];

    (* cli/tests/debug_clear_memories.rs *)
    hex "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [];

    (* cli/tests/debug_models.rs *)
    hex "cli/tests/debug_models.rs" "codex_command" 6 false
      [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hex "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Macro_exclamation, "format", "delim:paren/prev:comma", 0)];
    hex "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [];
    hex "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [];

    (* cli/tests/doctor_path_safety.rs *)
    hex "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Macro_exclamation, "format", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "anyhow::ensure",
      "delim:paren/prev:semicolon", 1); (Macro_exclamation, "format",
      "delim:paren/prev:open-paren", 1)];
    hex "cli/tests/doctor_path_safety.rs" "command" 118 false
      [];

    (* cli/tests/exec_server.rs *)
    hex "cli/tests/exec_server.rs" "codex_command" 64 false
      [];
    hex "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Macro_exclamation, "serde_json::json",
      "delim:paren/prev:open-paren", 0); (Macro_exclamation, "format",
      "delim:paren/prev:comma", 0); (Macro_exclamation,
      "serde_json::json", "delim:paren/prev:ampersand", 0);
      (Macro_exclamation, "serde_json::json",
      "delim:paren/prev:open-paren", 0); (Negation_exclamation,
      "matches", "prev:word:if/next:macro", 0); (Macro_exclamation,
      "matches", "delim:paren/prev:bang", 0); (Macro_exclamation,
      "unreachable", "delim:paren/prev:fat-arrow", 2);
      (Macro_exclamation, "matches", "delim:paren/prev:word:if", 1);
      (Macro_exclamation, "serde_json::json",
      "delim:paren/prev:open-paren", 1); (Macro_exclamation, "matches",
      "delim:paren/prev:word:if", 1); (Macro_exclamation, "matches",
      "delim:paren/prev:word:if", 0); (Macro_exclamation,
      "serde_json::json", "delim:paren/prev:open-paren", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Negation_exclamation, "success", "prev:open-paren/next:call", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [];
    hex "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [];
    hex "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Macro_exclamation, "tokio::select",
      "delim:brace/prev:open-brace", 1)];
    hex "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [];
    hex "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Macro_exclamation, "anyhow::bail",
      "delim:paren/prev:open-brace", 2); (Macro_exclamation,
      "anyhow::ensure", "delim:paren/prev:open-brace", 2)];
    hex "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];

    (* cli/tests/features.rs *)
    hex "cli/tests/features.rs" "codex_command" 22 false
      [];

    (* cli/tests/login.rs *)
    hex "cli/tests/login.rs" "codex_command" 33 false
      [];
    hex "cli/tests/login.rs" "workload_identity_command" 39 false
      [];
    hex "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hex "cli/tests/login.rs" "read_auth_json" 59 false
      [];

    (* cli/tests/marketplace_add.rs *)
    hex "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [];
    hex "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hex "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [];
    hex "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hex "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [];

    (* cli/tests/marketplace_upgrade.rs *)
    hex "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [];

    (* cli/tests/mcp_add_remove.rs *)
    hex "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [];

    (* cli/tests/mcp_list.rs *)
    hex "cli/tests/mcp_list.rs" "codex_command" 32 false
      [];
    hex "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Macro_exclamation, "format", "delim:paren/prev:ampersand", 0)];

    (* cli/tests/mcp_login.rs *)
    hex "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hex "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:pipe", 0);
      (Macro_exclamation, "format", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "format", "delim:paren/prev:comma", 0)];
    hex "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Macro_exclamation, "json", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "format", "delim:paren/prev:colon", 1);
      (Macro_exclamation, "format", "delim:paren/prev:colon", 1);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:ampersand", 1);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/mcp_login.rs" "start" 136 true
      [(Macro_exclamation, "format", "delim:paren/prev:open-paren", 2)];
    hex "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Macro_exclamation, "bail", "delim:paren/prev:open-brace", 3)];
    hex "cli/tests/mcp_login.rs" "callback" 201 false
      [];
    hex "cli/tests/mcp_login.rs" "finish" 212 true
      [(Macro_exclamation, "tokio::try_join",
      "delim:paren/prev:open-brace", 1)];
    hex "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      0); (Macro_exclamation, "format", "delim:paren/prev:open-paren",
      0); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      0); (Macro_exclamation, "assert", "delim:paren/prev:open-brace",
      1); (Negation_exclamation, "contains",
      "prev:open-paren/next:call", 1); (Macro_exclamation, "assert",
      "delim:paren/prev:semicolon", 1); (Negation_exclamation,
      "contains", "prev:open-paren/next:call", 1); (Macro_exclamation,
      "insta::allow_duplicates", "delim:brace/prev:close-brace", 0);
      (Macro_exclamation, "insta::assert_snapshot",
      "delim:paren/prev:open-brace", 1); (Macro_exclamation, "assert",
      "delim:paren/prev:close-brace", 0); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 0); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 0); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 0); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 0); (Negation_exclamation,
      "is_empty", "prev:open-paren/next:call", 0); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:close-brace", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "vec", "delim:bracket/prev:comma", 0);
      (Macro_exclamation, "json", "delim:paren/prev:open-bracket", 0)];

    (* cli/tests/plugin_cli.rs *)
    hex "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Macro_exclamation, "format", "delim:paren/prev:body-start", 0)];
    hex "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [];
    hex "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [];
    hex "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hex "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hex "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hex "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hex "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [];
    hex "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Negation_exclamation, "skipping", "prev:word:if/next:name", 1);
      (Macro_exclamation, "format", "delim:paren/prev:comma", 0)];
    hex "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [];
    hex "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [];
    hex "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hex "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Macro_exclamation, "format", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Macro_exclamation, "json", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "format", "delim:paren/prev:colon", 2);
      (Macro_exclamation, "json", "delim:paren/prev:ampersand", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Negation_exclamation, "contains", "prev:open-paren/next:call",
      0)];
    hex "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [];
    hex "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Macro_exclamation, "format", "delim:paren/prev:comma", 0);
      (Macro_exclamation, "json", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:colon", 2);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Macro_exclamation, "json", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "json", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];
    hex "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hex "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Macro_exclamation, "ensure", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(Macro_exclamation, "json", "delim:paren/prev:body-start", 0)];

    (* cli/tests/queue.rs *)
    hex "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hex "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      0); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      0); (Macro_exclamation, "json", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "json", "delim:paren/prev:fat-arrow", 1);
      (Macro_exclamation, "json", "delim:paren/prev:fat-arrow", 1);
      (Macro_exclamation, "json", "delim:paren/prev:fat-arrow", 1);
      (Macro_exclamation, "matches", "delim:paren/prev:word:if", 0);
      (Macro_exclamation, "json", "delim:paren/prev:comma", 1);
      (Macro_exclamation, "json", "delim:paren/prev:comma", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 2);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 2)];
    hex "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "matches", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "matches", "delim:paren/prev:equals", 0)];
    hex "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Negation_exclamation, "try_exists", "prev:word:while/next:call",
      1)];
    hex "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Negation_exclamation, "success", "prev:open-paren/next:call", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 0)];

    (* cli/tests/rollout_trace.rs *)
    hex "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hex "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Macro_exclamation, "assert", "delim:paren/prev:open-brace", 1)];
    hex "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:comma", 0);
      (Macro_exclamation, "vec", "delim:bracket/prev:comma", 0);
      (Not_equal_exclamation, "cli_auth_credentials_store", "rhs:Some",
      0); (Not_equal_exclamation, "as_deref", "rhs:Some", 0);
      (Macro_exclamation, "eprintln", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "cfg", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "cfg", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hex "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Macro_exclamation, "eprintln", "delim:paren/prev:open-brace",
      1); (Macro_exclamation, "eprintln", "delim:paren/prev:open-brace",
      2)];

    (* cli/tests/sandbox_tty.rs *)
    hex "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Negation_exclamation, "sent_input", "prev:word:if/next:name",
      2); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      0); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hex "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Negation_exclamation, "success", "prev:word:if/next:call", 0);
      (Macro_exclamation, "eprintln", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "anyhow::ensure",
      "delim:paren/prev:close-brace", 0)];
    hex "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Negation_exclamation, "success", "prev:word:if/next:call", 0);
      (Macro_exclamation, "eprintln", "delim:paren/prev:open-brace", 1);
      (Macro_exclamation, "anyhow::ensure",
      "delim:paren/prev:close-brace", 0)];
    hex "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hex "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      0)];
    hex "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Macro_exclamation, "assert_ne", "delim:paren/prev:semicolon",
      0)];
    hex "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];

    (* cli/tests/update.rs *)
    hex "cli/tests/update.rs" "codex_command" 6 false
      [];

    (* cli/tests/worktree.rs *)
    hex "cli/tests/worktree.rs" "git" 20 false
      [(Macro_exclamation, "anyhow::ensure",
      "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/worktree.rs" "feed" 44 false
      [(Negation_exclamation, "starts_with",
      "prev:word:while/next:call", 2); (Negation_exclamation,
      "starts_with", "prev:and-and/next:call", 2)];
    hex "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Macro_exclamation, "tokio::select",
      "delim:brace/prev:open-brace", 2); (Macro_exclamation,
      "anyhow::ensure", "delim:paren/prev:open-brace", 5);
      (Negation_exclamation, "is_empty", "prev:word:if/next:call", 4);
      (Negation_exclamation, "matches", "prev:word:if/next:macro", 0);
      (Macro_exclamation, "matches", "delim:paren/prev:bang", 0);
      (Not_equal_exclamation, "code", "rhs:literal:0", 0);
      (Macro_exclamation, "writeln", "delim:paren/prev:equals", 1);
      (Macro_exclamation, "assert_ne", "delim:paren/prev:close-brace",
      0); (Macro_exclamation, "format", "delim:paren/prev:or-or", 0)];
    hex "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Macro_exclamation, "format", "delim:paren/prev:comma", 0);
      (Macro_exclamation, "anyhow::ensure",
      "delim:paren/prev:close-bracket", 0); (Macro_exclamation, "cfg",
      "delim:paren/prev:word:if", 1); (Macro_exclamation, "vec",
      "delim:bracket/prev:equals", 0); (Macro_exclamation, "vec",
      "delim:bracket/prev:open-paren", 0); (Macro_exclamation,
      "serde_json::json", "delim:paren/prev:open-paren", 2);
      (Macro_exclamation, "serde_json::json",
      "delim:paren/prev:open-paren", 1); (Negation_exclamation,
      "contains", "prev:and-and/next:call", 4); (Macro_exclamation,
      "format", "delim:paren/prev:comma", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 3); (Macro_exclamation,
      "format", "delim:paren/prev:comma", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 2); (Negation_exclamation,
      "exists", "prev:open-paren/next:call", 2); (Macro_exclamation,
      "tokio::select", "delim:brace/prev:open-brace", 3);
      (Negation_exclamation, "is_user_turn", "prev:word:if/next:name",
      5); (Macro_exclamation, "anyhow::bail",
      "delim:paren/prev:open-brace", 6); (Negation_exclamation,
      "is_empty", "prev:word:if/next:call", 5); (Macro_exclamation,
      "assert", "delim:paren/prev:open-brace", 2); (Macro_exclamation,
      "assert_ne", "delim:paren/prev:semicolon", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 2); (Negation_exclamation,
      "exists", "prev:open-paren/next:call", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 2); (Negation_exclamation,
      "fork", "prev:word:if/next:name", 1); (Macro_exclamation,
      "tokio::select", "delim:brace/prev:close-brace", 4);
      (Negation_exclamation, "is_empty", "prev:word:if/next:call", 6);
      (Negation_exclamation, "analytics", "prev:and-and/next:name", 1);
      (Macro_exclamation, "matches", "delim:paren/prev:and-and", 1);
      (Negation_exclamation, "contains", "prev:word:while/next:call",
      3); (Negation_exclamation, "is_empty", "prev:word:if/next:call",
      4); (Macro_exclamation, "format", "delim:paren/prev:or-or", 2);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:open-brace",
      3); (Macro_exclamation, "tokio::select",
      "delim:brace/prev:open-brace", 5); (Negation_exclamation,
      "is_empty", "prev:word:if/next:call", 7); (Macro_exclamation,
      "format", "delim:paren/prev:or-or", 3); (Macro_exclamation,
      "assert", "delim:paren/prev:open-brace", 4); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 1); (Negation_exclamation,
      "contains", "prev:open-paren/next:call", 1);
      (Negation_exclamation, "matches", "prev:word:if/next:macro", 1);
      (Macro_exclamation, "matches", "delim:paren/prev:bang", 1);
      (Macro_exclamation, "writeln", "delim:paren/prev:equals", 2);
      (Macro_exclamation, "matches", "delim:paren/prev:word:if", 1);
      (Negation_exclamation, "fork", "prev:word:if/next:name", 2);
      (Negation_exclamation, "contains", "prev:word:while/next:call",
      5); (Macro_exclamation, "format", "delim:paren/prev:or-or", 4);
      (Macro_exclamation, "cfg", "delim:paren/prev:equals", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 1);
      (Negation_exclamation, "contains", "prev:open-paren/next:call",
      1); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      3); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      2); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:close-brace", 2); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 2); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:open-brace", 3);
      (Macro_exclamation, "anyhow::bail", "delim:paren/prev:fat-arrow",
      4); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:close-brace", 3); (Macro_exclamation, "assert",
      "delim:paren/prev:open-brace", 2); (Macro_exclamation, "format",
      "delim:paren/prev:open-brace", 2); (Macro_exclamation, "format",
      "delim:paren/prev:open-brace", 2); (Macro_exclamation, "format",
      "delim:paren/prev:open-brace", 2); (Macro_exclamation,
      "assert_ne", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:semicolon", 1); (Macro_exclamation,
      "format", "delim:paren/prev:equals", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 2); (Macro_exclamation,
      "assert", "delim:paren/prev:close-brace", 1); (Macro_exclamation,
      "assert", "delim:paren/prev:semicolon", 1); (Negation_exclamation,
      "contains", "prev:open-paren/next:call", 1); (Macro_exclamation,
      "assert", "delim:paren/prev:open-brace", 2); (Macro_exclamation,
      "assert_eq", "delim:paren/prev:close-brace", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 1);
      (Macro_exclamation, "serde_json::json",
      "delim:paren/prev:open-paren", 2); (Macro_exclamation, "format",
      "delim:paren/prev:colon", 5); (Macro_exclamation, "assert",
      "delim:paren/prev:semicolon", 2); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 2); (Macro_exclamation,
      "serde_json::json", "delim:paren/prev:open-paren", 2);
      (Macro_exclamation, "format", "delim:paren/prev:colon", 5);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 2);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 2);
      (Negation_exclamation, "contains", "prev:open-paren/next:call",
      2); (Negation_exclamation, "any", "prev:open-brace/next:call", 3);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 2);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 2);
      (Negation_exclamation, "exists", "prev:open-paren/next:call", 2);
      (Negation_exclamation, "any", "prev:open-brace/next:call", 1);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "format", "delim:paren/prev:ampersand", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];
    hex "cli/tests/worktree.rs" "drop" 279 false
      [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hex "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Macro_exclamation, "vec", "delim:bracket/prev:body-start", 0)];
    hex "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      0); (Macro_exclamation, "vec", "delim:bracket/prev:colon", 1);
      (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hex "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];
    hex "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hex "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hex "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Macro_exclamation, "assert", "delim:paren/prev:body-start", 0)];
    hex "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Macro_exclamation, "concat", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "json", "delim:paren/prev:ampersand", 0);
      (Macro_exclamation, "json", "delim:paren/prev:ampersand", 0);
      (Macro_exclamation, "format", "delim:paren/prev:comma", 0);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "json", "delim:paren/prev:open-paren", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hex "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0)];
    hex "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Negation_exclamation, "exists", "prev:word:if/next:call", 0)];

    (* exec/tests/suite/resume.rs *)
    hex "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Negation_exclamation, "is_file", "prev:word:if/next:call", 1);
      (Negation_exclamation, "ends_with", "prev:word:if/next:call", 1)];
    hex "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [];
    hex "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Not_equal_exclamation, "and_then", "rhs:Some", 1);
      (Not_equal_exclamation, "and_then", "rhs:Some", 1);
      (Not_equal_exclamation, "and_then", "rhs:Some", 1)];
    hex "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0)];
    hex "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hex "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [];
    hex "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Macro_exclamation, "eprintln", "delim:paren/prev:close-brace",
      0)];
    hex "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0)];
    hex "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "assert_eq", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      1); (Macro_exclamation, "assert", "delim:paren/prev:semicolon",
      1)];
    hex "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Macro_exclamation, "vec", "delim:bracket/prev:equals", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hex "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [];
    hex "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [];
    hex "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Macro_exclamation, "vec", "delim:bracket/prev:comma", 0)];
    hex "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hex "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0)];
    hex "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0);
      (Negation_exclamation, "success", "prev:open-paren/next:call", 0);
      (Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];
    hex "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Macro_exclamation, "assert_eq", "delim:paren/prev:body-start",
      0)];
    hex "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0)];
    hex "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Macro_exclamation, "format", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "format", "delim:paren/prev:open-paren", 0);
      (Macro_exclamation, "format", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "vec", "delim:bracket/prev:equals", 0);
      (Negation_exclamation, "exists", "prev:word:while/next:call", 1)];

    (* exec/tests/suite/server_error_exit.rs *)
    hex "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [];
    hex "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Macro_exclamation, "core_test_support::skip_if_no_network",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation,
      "core_test_support::skip_if_sandbox",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation,
      "serde_json::json", "delim:paren/prev:equals", 0);
      (Macro_exclamation, "format", "delim:paren/prev:colon", 1);
      (Macro_exclamation, "vec", "delim:bracket/prev:open-paren", 0);
      (Macro_exclamation, "tokio::select", "delim:brace/prev:semicolon",
      0); (Macro_exclamation, "anyhow::bail",
      "delim:paren/prev:fat-arrow", 1); (Macro_exclamation, "assert",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 0); (Macro_exclamation, "assert_eq",
      "delim:paren/prev:semicolon", 0)];

    (* exec/tests/suite/worktree.rs *)
    hex "exec/tests/suite/worktree.rs" "git" 24 false
      [(Macro_exclamation, "assert", "delim:paren/prev:semicolon", 0)];
    hex "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Macro_exclamation, "assert", "delim:paren/prev:body-start", 0)];
  ]

let live_helper_exclamation_case_count =
  List.length live_helper_exclamation_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hex_file c.hex_name c.hex_line)
       live_helper_exclamation_cases)

let all_entries =
  List.concat_map (fun c -> c.hex_entries)
    live_helper_exclamation_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hex_entries)
       live_helper_exclamation_cases)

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
      + if domain_of_file c.hex_file = domain then
          List.length c.hex_entries
        else 0)
    0 live_helper_exclamation_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hex_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hex_entries)
        else 0)
    0 live_helper_exclamation_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hex_file = domain)
       live_helper_exclamation_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hex_file = domain
         && c.hex_entries <> [])
       live_helper_exclamation_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hex_entries))
         = n)
       live_helper_exclamation_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hex_async = async_ then
          List.length c.hex_entries
        else 0)
    0 live_helper_exclamation_cases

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
              c.hex_entries)))
    0 live_helper_exclamation_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)




let live_helper_exclamation_goldens_check () =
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
  let round61_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_ampersand_surface
           in
           key c.ham_file c.ham_name c.ham_line)
         Codex_cli_live_test_helper_ampersand_surface
         .live_helper_ampersand_cases)
  in
  let macro_per_helper_agree =
    List.for_all2
      (fun c d ->
        let open
          Codex_cli_live_test_helper_macro_surface
        in
        c.hex_file = d.hm_file
        && c.hex_name = d.hm_name
        && c.hex_line = d.hm_line
        && List.length
             (List.filter
                (fun (k, _, _, _) ->
                  k = Macro_exclamation)
                c.hex_entries)
           = List.length d.hm_entries
        && List.map
             (fun (_, s, _, _) -> s)
             (List.filter
                (fun (k, _, _, _) ->
                  k = Macro_exclamation)
                c.hex_entries)
           = List.map (fun (_, s, _, _) -> s) d.hm_entries)
      live_helper_exclamation_cases
      Codex_cli_live_test_helper_macro_surface
      .live_helper_macro_cases
  in
  let operator_entries =
    List.concat_map
      (fun c ->
        let open
          Codex_cli_live_test_helper_operator_surface
        in
        c.ho_entries)
      Codex_cli_live_test_helper_operator_surface
      .live_helper_operator_cases
  in
  let operator_kind_count kind =
    List.length
      (List.filter (fun (k, _, _, _) -> k = kind)
         operator_entries)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-61 rows",
      live_helper_exclamation_case_count = 141
      && row_keys = registry_keys
      && row_keys = round61_keys );
    ( "row order and async flags agree with round 61, \
       55 async",
      List.length
        (List.filter (fun c -> c.hex_async)
           live_helper_exclamation_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_ampersand_surface
             in
             c.hex_file = d.ham_file
             && c.hex_name = d.ham_name
             && c.hex_line = d.ham_line
             && c.hex_async = d.ham_async)
           live_helper_exclamation_cases
           Codex_cli_live_test_helper_ampersand_surface
           .live_helper_ampersand_cases );
    ( "464 entries in 79 helpers, 62 spelling none",
      List.length all_entries = 464
      && List.length
           (List.filter
              (fun c -> c.hex_entries <> [])
              live_helper_exclamation_cases)
         = 79 );
    ( "async 354 against sync 110 entries, 46 async \
       and 33 sync helpers carrying",
      entries_of_async true = 354
      && entries_of_async false = 110
      && List.length
           (List.filter
              (fun c -> c.hex_async && c.hex_entries <> [])
              live_helper_exclamation_cases)
         = 46
      && List.length
           (List.filter
              (fun c ->
                (not c.hex_async) && c.hex_entries <> [])
              live_helper_exclamation_cases)
         = 33 );
    ( "390 integration, 58 exec, 12 support, 4 doctor \
       entries",
      domain_entries Integration_helper = 390
      && domain_entries Exec_helper = 58
      && domain_entries Support_helper = 12
      && domain_entries Doctor_helper = 4 );
    ( "95/32/5/9 rows, 48/23/2/6 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 48
      && domain_cases_with_entries Exec_helper = 23
      && domain_cases_with_entries Doctor_helper = 2
      && domain_cases_with_entries Support_helper = 6 );
    ( "39 files define helpers, 27 carry entries",
      distinct
        (List.map (fun c -> c.hex_file)
           live_helper_exclamation_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hex_file)
              (List.filter
                 (fun c -> c.hex_entries <> [])
                 live_helper_exclamation_cases))
         = 27 );
    ( "max 98 entries in one helper, top three hold \
       231, next 19",
      max_entries None = 98
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hex_name = "daemon_startup"
                 || c.hex_name
                    = "worktree_start_and_fork"
                 || c.hex_name
                    = "packaged_daemon_launch"
               then List.length c.hex_entries
               else 0)
           0 live_helper_exclamation_cases
         = 231
      && List.for_all
           (fun c ->
             c.hex_name
             <> "assert_no_browser_exchanges_pasted_callback_and_saves_credentials"
             || List.length c.hex_entries = 19)
           live_helper_exclamation_cases );
    ( "Macro_exclamation 375 in 74: format 70, assert \
       68, assert_eq 58, ensure 37",
      kind_count Macro_exclamation = 375
      && kind_cases Macro_exclamation = 74
      && kind_subject_count Macro_exclamation "format"
         = 70
      && kind_subject_count Macro_exclamation "assert"
         = 68
      && kind_subject_count Macro_exclamation
           "assert_eq"
         = 58
      && kind_subject_count Macro_exclamation "ensure"
         = 37
      && kind_subject_count Macro_exclamation
           "serde_json::json"
         = 14 );
    ( "macro delim paren 346, bracket 21, brace 8; \
       prev semicolon 136, open-brace 53",
      kind_detail_contains_count Macro_exclamation
          "delim:paren/"
      = 346
      && kind_detail_contains_count Macro_exclamation
           "delim:bracket/"
         = 21
      && kind_detail_contains_count Macro_exclamation
           "delim:brace/"
         = 8
      && kind_detail_contains_count Macro_exclamation
           "/prev:semicolon"
         = 136
      && kind_detail_contains_count Macro_exclamation
           "/prev:open-brace"
         = 53
      && kind_detail_contains_count Macro_exclamation
           "/prev:bang"
         = 4 );
    ( "Negation_exclamation 75 in 21: exists 16, \
       contains 14, success 9, is_empty 7",
      kind_count Negation_exclamation = 75
      && kind_cases Negation_exclamation = 21
      && kind_subject_count Negation_exclamation
           "exists"
         = 16
      && kind_subject_count Negation_exclamation
           "contains"
         = 14
      && kind_subject_count Negation_exclamation
           "success"
         = 9
      && kind_subject_count Negation_exclamation
           "is_empty"
         = 7
      && kind_subject_count Negation_exclamation
           "matches"
         = 4 );
    ( "negation prev open-paren 31, word:if 23, \
       and-and 11; next call 59, name 12, macro 4",
      kind_detail_contains_count Negation_exclamation
          "prev:open-paren/"
      = 31
      && kind_detail_contains_count
           Negation_exclamation "prev:word:if/"
         = 23
      && kind_detail_contains_count
           Negation_exclamation "prev:and-and/"
         = 11
      && kind_detail_contains_count
           Negation_exclamation "/next:call"
         = 59
      && kind_detail_contains_count
           Negation_exclamation "/next:name"
         = 12
      && kind_detail_contains_count
           Negation_exclamation "/next:macro"
         = 4 );
    ( "Not_equal_exclamation 14 in 5: rhs Some 7, \
       literal and previous_pid 2",
      kind_count Not_equal_exclamation = 14
      && kind_cases Not_equal_exclamation = 5
      && kind_detail_count Not_equal_exclamation
           "rhs:Some"
         = 7
      && kind_detail_count Not_equal_exclamation
           "rhs:literal"
         = 2
      && kind_detail_count Not_equal_exclamation
           "rhs:previous_pid"
         = 2
      && kind_subject_count Not_equal_exclamation
           "and_then"
         = 3 );
    ( "375+75+14 reconciles 464: no never-type or \
       attribute bang",
      kind_count Macro_exclamation
      + kind_count Negation_exclamation
      + kind_count Not_equal_exclamation
      = 464 );
    ( "macro per-helper counts and names equal \
       round-37 registry entry for entry",
      macro_per_helper_agree );
    ( "negation and not-equal totals equal round-40 \
       Negation and Not_equal entries",
      operator_kind_count
        Codex_cli_live_test_helper_operator_surface
        .Negation
      = kind_count Negation_exclamation
      && operator_kind_count
           Codex_cli_live_test_helper_operator_surface
           .Not_equal
         = kind_count Not_equal_exclamation );
    ( "one/two/three kinds 60/17/2, empty 62",
      cases_with_kind_count 1 = 60
      && cases_with_kind_count 2 = 17
      && cases_with_kind_count 3 = 2
      && cases_with_kind_count 0 = 62 );
    ( "54 distinct subjects, format 70 the mode; 43 \
       distinct details, semicolon detail 135",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 54
      && subject_count "format" = 70
      && subject_count "matches" = 27
      && subject_count "exists" = 17
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 43
      && detail_count "delim:paren/prev:semicolon"
         = 135 );
    ( "doctor macro-only; support no not-equal; exec \
       3 not-equals, integration 68 negations",
      domain_kind_count Doctor_helper
        Macro_exclamation
      = 4
      && domain_entries Doctor_helper = 4
      && domain_kind_count Support_helper
           Not_equal_exclamation
         = 0
      && domain_kind_count Exec_helper
           Not_equal_exclamation
         = 3
      && domain_kind_count Integration_helper
           Negation_exclamation
         = 68 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       190/123/65/17/12/39/8/4/6",
      depth_count 0 = 190
      && depth_count 1 = 123
      && depth_count 2 = 65
      && depth_count 3 = 17
      && depth_count 4 = 12
      && depth_count 5 = 39
      && depth_count 6 = 8
      && depth_count 7 = 4
      && depth_count 8 = 6 );
  ]

