(* Cli completeness deepening round 51: live-test
   helper-body pattern surface (2026-12-25; upstream
   52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-50 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator and named-entry surfaces, but no
   round extracted the patterns the 141 helper fns
   themselves spell outside a plain let binding --
   every for/if-let/while-let/let-else/match-arm/
   select-arm/matches! pattern, every closure
   parameter pattern and every destructuring let,
   each previously counted only as a shape or a
   subject head of its own round's taxonomy (round
   39 kept the let forms, round 36 the arm counts,
   round 46 the closure parameter subjects).  This
   module transcribes that surface 1:1 per helper,
   in body order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included, attribute
   spans excluded except the one cfg-gated match
   arm, kept with its +cfg flag; the fn census
   reconciles exactly 565 = 424 cases + 141 helpers,
   the (file, name, line) row set and order equal
   the round-20 Helper_fn set and the round-50 rows
   exactly with async agreement): 261 entries in 48
   helpers, the other 93 spelling no pattern in-body
   beyond plain lets.  Async-led: 29 of 55 async
   helpers carry entries (197) against 19 of 86 sync
   (64).  Domains integration 208 entries in 30
   helpers, exec 48/14, support 2/1, doctor 3/3;
   39 files define helpers, 22 carry entries; max
   70 in worktree_start_and_fork, then
   daemon_startup 56 -- the two scenario helpers
   hold 126 of the 261.  The subject is the pattern
   head as written (bound name, terminal path
   segment, tuple/array for a destructuring, string
   for a string-literal pattern, heads joined by |
   for an or-pattern), the detail is
   form:<ident|wildcard|literal|unit-path|variant|
   tuple|array|struct|or|ref> with /elements:<n>,
   /fields:<n> or /alternatives:<n> where the form
   has parts and +mut/+wildcard/+typed/+guard/
   +chain/+spread/+cfg flags where spelled, the
   int is the brace depth of the pattern inside the
   helper body (0 at body top level; struct and
   json! braces count, so it is syntactic nesting,
   not block nesting alone).  Plain let ident,
   let mut ident and let _ bindings (535 of the
   588 lets) stay with round 39 and are not
   re-entered; fn parameter patterns belong to
   rounds 20/48.

   - Closure_param_pattern 107 in 26 helpers (74
     async against 33 sync, the widest kind; the
     106 parameterised closures of round 46, 105
     one-parameter plus the retain |key, _| pair,
     the 13 empty closures spelling no pattern):
     ident 92, ident+typed 4 (the wiremock
     &Request responders and the let-bound
     |contents: &str|), wildcard 4 plus the one
     typed wildcard, tuple destructure 6 (elements
     2, half carrying a wildcard).  Subjects
     request/metric 9 each, line 7, t/_ 5 each;
     no mut, ref, @ or or-pattern parameter and no
     spelled return type anywhere.
   - Match_arm_pattern 39 in 10 helpers (the 15
     matches of round 36, arms 2/3/4): unit-path
     20 plus the one cfg(unix)-gated
     UnknownMethodVariant arm, or-pattern 8
     (alternatives 2 x4, 3 x2, 4 x2 -- the
     PatCredentialChange and QueueResponse
     dispatches), string-literal 4 (the
     mismatch-command input table), variant 4
     (Ok/Err 2 each), wildcard and catch-all ident
     1 each; no arm guard anywhere.
   - For_pattern 25 in 14 helpers (every for loop,
     the impl Drop for StopDaemon header excluded):
     ident 15, tuple 9 (elements 2 x7, 3 and 4
     once each, one mut element), the sole ref
     pattern &byte in feed; subjects key/line 3
     each.  Matches_pattern 23 in 6, every one
     async: or-pattern 12 (alternatives 2 x7, 3 x3,
     5 and the 9-word command dispatch once each),
     unit-path 6, variant 5 (Ok 5, one guarded,
     one wildcard) -- the command-word alternation
     spine of daemon_startup.
   - If_let_pattern 19 in 10 helpers (15 head
     if-let plus the 4 let-chain && let bindings
     round 36 did not separate): every one variant
     elements:1, Some 16 against Ok 3, wildcard
     element 3, mut element 1.  Let_else_pattern
     14 in 8: Some 9, Ok 4, the one array pattern
     [before, after]; While_let_pattern 3 in 3
     (Some 2, Ok 1, the recv/accept drains).  The
     36 refutable lets reconcile with round 39's
     Variant_binding 35 plus its array let-else.
   - Let_destructure_pattern 17 in 11 helpers:
     tuple 16 (elements 2 x14 -- the channel pairs
     and output triples, 3 x2; mut element 4,
     wildcard element 4) and the sole struct
     pattern SpawnedProcess fields:3+spread+mut
     in run_probe.  Select_arm_pattern 14 in 5,
     every one async (the 7 select! sites):
     ident 11 (bytes 5, message/status/body 2
     each), wildcard 1, the one unit tuple ()
     pattern, guards on 2 branches; no else
     branch anywhere.
     Forms in all: ident 124 (typed 4, guarded 1),
     variant 44 (every one elements:1; Some 27,
     Ok 15, Err 2), tuple 32, unit-path 27,
     or-pattern 20 holding 59 alternatives, wildcard
     7, string-literal 4, array/struct/ref 1 each.
     87 distinct subjects, tuple 32 the mode, 43
     singletons; 29 distinct details, form:ident
     119 the mode.  Brace depth 0 holds 86 entries,
     1 holds 73, 2 holds 44, 3 holds 19, 4 holds
     12, 5 holds 10, 6 holds 4, 7 holds 9, 8 holds
     4.  Kinds per helper: 26 carry one kind, 13
     two, 4 three, 2 four, 1 five, 2 eight (the
     scenario helpers, missing only while-let and
     select respectively); no helper spells all
     nine.  Support carries only the 2 if-let
     patterns of the daemon drop, doctor only 3
     for patterns.

   Outside the taxonomy, counted here: the 588 let
   keywords reconcile exactly as 535 plain bindings
   excluded above plus 53 pattern entries here
   (if-let 15, let-chain 4, while-let 3, let-else
   14, destructure 17); the 251 single-| tokens
   reconcile as 212 closure parameter pipes (106
   closures) plus 39 or-pattern separators, the
   59 alternatives of the 20 or-patterns; the 54
   => tokens reconcile as 39 match arms plus 14
   select arms plus the one insta settings arm,
   which spells no pattern and is not entered.
   Recheck of rounds 36/39/44/46/50 against this
   extractor (registered, earlier rounds not
   rewritten): round 39's let census (588 = 419
   plain + 98 mut + 18 wildcard + 16 tuple + 35
   variant + 1 struct + 1 array) reproduces term
   for term as the 535 excluded plus the 17
   destructure and 36 refutable-let entries, its
   if-let 15 / let-chain 4 / while-let 3 /
   let-else 14 contexts as the kind split, its
   for 26 as 25 For_pattern plus the impl-for
   header; round 36's match 15 / 39 arms,
   matches! 23, guard-if 3 (2 select guards and
   the 1 matches! guard here) and => 54
   reproduce; round 46's 119 closures reproduce
   as 107 parameter patterns plus 13 empty
   closures minus the one two-parameter closure,
   its 39 or-pattern pipes as the separator count
   above; round 44's tuple pattern-bind 35 and
   struct pattern 1 sit inside the tuple/struct
   forms here (32 tuple patterns in all positions
   against its let/for/closure-only census), round
   50's Pattern_field 4 as the fields:3+spread of
   the sole struct pattern.  The漏登记 is the
   pattern layer itself: 261 patterns no round
   registered as a surface, in particular the 39
   match-arm patterns, the 20 or-patterns with
   their 59 alternatives and the 14 select-arm
   patterns.  No production deviation found this
   round (test-only surface, no production cli code
   touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-50 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   form, subject and flag shape, per-domain splits
   and depths.  Nothing here runs a test; live
   replay of the 424 stays with the differential
   loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper pattern data is upstream semantics
   copied 1:1; pattern heads, forms and counts
   only, no string or fixture values). *)

type helper_pattern_kind =
  | Closure_param_pattern
  | Match_arm_pattern
  | For_pattern
  | Matches_pattern
  | If_let_pattern
  | Let_destructure_pattern
  | Let_else_pattern
  | Select_arm_pattern
  | While_let_pattern

type helper_pattern_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_pattern_case = {
  hpat_file : string;
  hpat_name : string;
  hpat_line : int;
  hpat_async : bool;
  hpat_entries :
    (helper_pattern_kind * string * string * int)
    list;
      (* kind, pattern head, form detail, brace
         depth, in body order *)
}

let hpat file name line async_ entries =
  {
    hpat_file = file;
    hpat_name = name;
    hpat_line = line;
    hpat_async = async_;
    hpat_entries = entries;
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

let live_helper_pattern_cases =
  [


    (* cli/tests/app_server.rs *)
    hpat "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hpat "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(For_pattern, "directory", "form:ident", 0);
       (For_pattern, "helper", "form:ident", 0);
       (For_pattern, "log", "form:ident", 2);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2", 0);
       (Match_arm_pattern, "Missing", "form:unit-path", 1);
       (Match_arm_pattern, "Legacy", "form:unit-path", 1);
       (Match_arm_pattern, "Missing", "form:unit-path", 1);
       (Match_arm_pattern, "Legacy", "form:unit-path", 1);
       (If_let_pattern, "Some", "form:variant/elements:1", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hpat "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hpat "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hpat "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hpat "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hpat "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(If_let_pattern, "Some", "form:variant/elements:1+mut", 0);
       (If_let_pattern, "Ok", "form:variant/elements:1", 0)];
    hpat "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hpat "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hpat "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hpat "cli/tests/cloud_config.rs" "for_backend" 59 true [];
    hpat "cli/tests/cloud_config.rs" "new" 105 true
      [(Let_else_pattern, "Some", "form:variant/elements:1", 0)];
    hpat "cli/tests/cloud_config.rs" "command" 142 false [];
    hpat "cli/tests/cloud_config.rs" "output" 160 true [];
    hpat "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hpat "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Closure_param_pattern, "contents", "form:ident+typed", 0)];
    hpat "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hpat "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(If_let_pattern, "Some", "form:variant/elements:1", 0);
       (Closure_param_pattern, "request", "form:ident", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hpat "cli/tests/common/remote_exec.rs" "start" 38 true [];
    hpat "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hpat "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(For_pattern, "tuple", "form:tuple/elements:2", 0);
       (Closure_param_pattern, "byte", "form:ident", 1);
       (Closure_param_pattern, "entry", "form:ident", 1)];
    hpat "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Matches_pattern, "string|string", "form:or/alternatives:2", 0);
       (Matches_pattern, "string|string", "form:or/alternatives:2", 0);
       (If_let_pattern, "Some", "form:variant/elements:1", 0);
       (Matches_pattern, "string|string", "form:or/alternatives:2", 0);
       (Matches_pattern, "string|string", "form:or/alternatives:2", 0);
       (For_pattern, "key", "form:ident", 0);
       (Matches_pattern, "string|string", "form:or/alternatives:2", 0);
       (Closure_param_pattern, "key", "form:ident", 1);
       (Closure_param_pattern, "_", "form:wildcard", 1);
       (Matches_pattern, "string|string|string", "form:or/alternatives:3", 2);
       (Matches_pattern, "string|string|string|string|string|string|string|string|string", "form:or/alternatives:9", 0);
       (Closure_param_pattern, "_", "form:wildcard", 1);
       (Matches_pattern, "string|string|string", "form:or/alternatives:3", 1);
       (Matches_pattern, "string|string", "form:or/alternatives:2", 1);
       (If_let_pattern, "Some", "form:variant/elements:1", 2);
       (Match_arm_pattern, "string", "form:literal", 3);
       (Match_arm_pattern, "string", "form:literal", 3);
       (Match_arm_pattern, "string|string|string", "form:or/alternatives:3", 3);
       (Match_arm_pattern, "_", "form:wildcard", 3);
       (Select_arm_pattern, "bytes", "form:ident", 4);
       (Select_arm_pattern, "tuple", "form:tuple/elements:0+guard", 4);
       (Closure_param_pattern, "tuple", "form:tuple/elements:2+wildcard", 4);
       (Let_else_pattern, "Some", "form:variant/elements:1", 3);
       (For_pattern, "tuple", "form:tuple/elements:2", 3);
       (Closure_param_pattern, "end", "form:ident", 3);
       (Closure_param_pattern, "c", "form:ident", 3);
       (If_let_pattern, "Some", "form:variant/elements:1", 3);
       (Closure_param_pattern, "part", "form:ident", 4);
       (Closure_param_pattern, "pid", "form:ident", 5);
       (Matches_pattern, "string|string|string", "form:or/alternatives:3", 4);
       (Closure_param_pattern, "tuple", "form:tuple/elements:2+wildcard", 5);
       (Let_else_pattern, "Some", "form:variant/elements:1", 5);
       (Closure_param_pattern, "s", "form:ident", 5);
       (Closure_param_pattern, "arg", "form:ident", 5);
       (For_pattern, "tuple", "form:tuple/elements:2", 5);
       (If_let_pattern, "Some", "form:variant/elements:1+wildcard", 7);
       (If_let_pattern, "Some", "form:variant/elements:1+wildcard+chain", 7);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2", 8);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2", 8);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2", 8);
       (If_let_pattern, "Some", "form:variant/elements:1", 4);
       (Closure_param_pattern, "line", "form:ident", 6);
       (Matches_pattern, "string|string|string|string|string", "form:or/alternatives:5", 1);
       (Matches_pattern, "Ok", "form:variant/elements:1", 1);
       (Closure_param_pattern, "tuple", "form:tuple/elements:2+wildcard", 1);
       (If_let_pattern, "Ok", "form:variant/elements:1+chain", 0);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2", 0);
       (If_let_pattern, "Some", "form:variant/elements:1", 0);
       (Let_else_pattern, "array", "form:array/elements:2", 1);
       (Closure_param_pattern, "text", "form:ident", 1);
       (Match_arm_pattern, "Disabled", "form:unit-path", 2);
       (Match_arm_pattern, "Cached", "form:unit-path", 2);
       (Match_arm_pattern, "Live|Indexed", "form:or/alternatives:2", 2);
       (For_pattern, "tuple", "form:tuple/elements:2", 1);
       (Closure_param_pattern, "tool", "form:ident", 2);
       (Closure_param_pattern, "tool", "form:ident", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hpat "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hpat "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hpat "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(For_pattern, "tuple", "form:tuple/elements:3", 0)];
    hpat "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(For_pattern, "name", "form:ident", 0)];
    hpat "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hpat "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(For_pattern, "name", "form:ident", 0)];
    hpat "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hpat "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hpat "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Matches_pattern, "Logout|Unchanged", "form:or/alternatives:2", 0);
       (Match_arm_pattern, "Rotate|UnavailableReplacement|SlowReplacement", "form:or/alternatives:3", 2);
       (Match_arm_pattern, "SwitchAccount", "form:unit-path", 2);
       (Match_arm_pattern, "Logout|Unchanged", "form:or/alternatives:2", 2);
       (Matches_pattern, "UnavailableReplacement", "form:unit-path", 1);
       (Matches_pattern, "SlowReplacement", "form:unit-path", 1);
       (Match_arm_pattern, "Rotate|Unchanged|UnavailableReplacement|SlowReplacement", "form:or/alternatives:4", 1);
       (Match_arm_pattern, "SwitchAccount|Logout", "form:or/alternatives:2", 1);
       (Matches_pattern, "Unchanged", "form:unit-path", 0);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2+mut", 0);
       (Closure_param_pattern, "_", "form:wildcard+typed", 0);
       (Match_arm_pattern, "Rotate|SwitchAccount|UnavailableReplacement|SlowReplacement", "form:or/alternatives:4", 2);
       (Match_arm_pattern, "Logout", "form:unit-path", 2);
       (Match_arm_pattern, "Unchanged", "form:unit-path", 2);
       (Closure_param_pattern, "requests", "form:ident", 0)];
    hpat "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Let_destructure_pattern, "tuple", "form:tuple/elements:2+wildcard", 0)];
    hpat "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Closure_param_pattern, "request", "form:ident", 0)];
    hpat "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Select_arm_pattern, "message", "form:ident", 2);
       (Let_else_pattern, "Some", "form:variant/elements:1", 3);
       (Select_arm_pattern, "message", "form:ident", 2);
       (Let_else_pattern, "Some", "form:variant/elements:1", 3)];
    hpat "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hpat "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hpat "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Closure_param_pattern, "payload", "form:ident", 0);
       (Closure_param_pattern, "resource", "form:ident", 0);
       (Closure_param_pattern, "scope", "form:ident", 0);
       (Closure_param_pattern, "metric", "form:ident", 0);
       (Closure_param_pattern, "metric", "form:ident", 0);
       (Closure_param_pattern, "kind", "form:ident", 1);
       (Closure_param_pattern, "point", "form:ident", 0);
       (Closure_param_pattern, "tuple", "form:tuple/elements:2", 1);
       (Closure_param_pattern, "actual", "form:ident", 2);
       (Closure_param_pattern, "expected", "form:ident", 1)];

    (* cli/tests/features.rs *)
    hpat "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hpat "cli/tests/login.rs" "codex_command" 33 false [];
    hpat "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hpat "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hpat "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hpat "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hpat "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hpat "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hpat "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hpat "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hpat "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hpat "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hpat "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hpat "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hpat "cli/tests/mcp_login.rs" "new" 41 true [];
    hpat "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Closure_param_pattern, "secret", "form:ident", 0)];
    hpat "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Closure_param_pattern, "request", "form:ident+typed", 0)];
    hpat "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(If_let_pattern, "Some", "form:variant/elements:1", 0)];
    hpat "cli/tests/mcp_login.rs" "start" 136 true
      [(Match_arm_pattern, "Ok", "form:variant/elements:1", 1);
       (Match_arm_pattern, "Err", "form:variant/elements:1", 1);
       (If_let_pattern, "Some", "form:variant/elements:1", 2)];
    hpat "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hpat "cli/tests/mcp_login.rs" "callback" 201 false [];
    hpat "cli/tests/mcp_login.rs" "finish" 212 true
      [(Let_destructure_pattern, "tuple", "form:tuple/elements:2+mut+wildcard", 0)];
    hpat "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(If_let_pattern, "Some", "form:variant/elements:1", 0);
       (Closure_param_pattern, "r", "form:ident", 0);
       (If_let_pattern, "Some", "form:variant/elements:1", 0)];

    (* cli/tests/plugin_cli.rs *)
    hpat "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hpat "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hpat "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hpat "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hpat "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hpat "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hpat "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hpat "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Let_destructure_pattern, "tuple", "form:tuple/elements:2", 0)];
    hpat "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hpat "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(For_pattern, "line", "form:ident", 0)];
    hpat "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hpat "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hpat "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hpat "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hpat "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Let_destructure_pattern, "tuple", "form:tuple/elements:2", 0);
       (Closure_param_pattern, "index", "form:ident", 0)];
    hpat "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(For_pattern, "tuple", "form:tuple/elements:2", 0)];
    hpat "cli/tests/plugin_cli.rs" "new" 1222 true [];
    hpat "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hpat "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hpat "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hpat "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hpat "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hpat "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Match_arm_pattern, "Success|ResumeRejected", "form:or/alternatives:2", 1);
       (Match_arm_pattern, "MethodNotFound", "form:unit-path", 1);
       (Match_arm_pattern, "UnknownMethodVariant", "form:unit-path+cfg", 1);
       (Matches_pattern, "ResumeRejected", "form:unit-path", 0);
       (For_pattern, "tuple", "form:tuple/elements:2+mut", 1)];
    hpat "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Matches_pattern, "MethodNotFound", "form:unit-path", 0);
       (Matches_pattern, "ResumeRejected", "form:unit-path", 0);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2+wildcard", 1)];
    hpat "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hpat "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(While_let_pattern, "Ok", "form:variant/elements:1+wildcard", 1);
       (For_pattern, "key", "form:ident", 0)];

    (* cli/tests/rollout_trace.rs *)
    hpat "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hpat "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Let_else_pattern, "Some", "form:variant/elements:1", 0);
       (Closure_param_pattern, "cmd", "form:ident", 0)];
    hpat "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Closure_param_pattern, "request", "form:ident", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hpat "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hpat "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Let_destructure_pattern, "SpawnedProcess", "form:struct/fields:3+spread+mut", 0);
       (While_let_pattern, "Some", "form:variant/elements:1", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpat "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hpat "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hpat "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hpat "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hpat "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hpat "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hpat "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hpat "cli/tests/worktree.rs" "git" 20 false [];
    hpat "cli/tests/worktree.rs" "feed" 44 false
      [(For_pattern, "byte", "form:ref", 0)];
    hpat "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Select_arm_pattern, "status", "form:ident+guard", 3);
       (Select_arm_pattern, "bytes", "form:ident", 3);
       (Let_else_pattern, "Some", "form:variant/elements:1", 4);
       (Matches_pattern, "Ok", "form:variant/elements:1+guard", 0)];
    hpat "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(For_pattern, "path", "form:ident", 0);
       (For_pattern, "key", "form:ident", 0);
       (Closure_param_pattern, "_", "form:wildcard", 1);
       (For_pattern, "tuple", "form:tuple/elements:4", 0);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2+mut", 1);
       (Closure_param_pattern, "request", "form:ident+typed", 1);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:2+mut", 1);
       (Closure_param_pattern, "request", "form:ident+typed", 1);
       (Closure_param_pattern, "line", "form:ident", 3);
       (Closure_param_pattern, "path", "form:ident", 3);
       (Select_arm_pattern, "body", "form:ident", 4);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:3", 5);
       (Closure_param_pattern, "input", "form:ident", 5);
       (Closure_param_pattern, "item", "form:ident", 6);
       (Closure_param_pattern, "content", "form:ident", 7);
       (Closure_param_pattern, "part", "form:ident", 8);
       (Select_arm_pattern, "bytes", "form:ident", 4);
       (Closure_param_pattern, "result", "form:ident", 2);
       (If_let_pattern, "Ok", "form:variant/elements:1+wildcard+chain", 1);
       (Select_arm_pattern, "bytes", "form:ident", 5);
       (Select_arm_pattern, "_", "form:wildcard", 5);
       (Matches_pattern, "Ok", "form:variant/elements:1+wildcard", 1);
       (For_pattern, "reason", "form:ident", 2);
       (Select_arm_pattern, "body", "form:ident", 6);
       (Closure_param_pattern, "resource", "form:ident", 7);
       (Closure_param_pattern, "scope", "form:ident", 7);
       (Closure_param_pattern, "metric", "form:ident", 7);
       (Closure_param_pattern, "metric", "form:ident", 7);
       (Closure_param_pattern, "point", "form:ident", 7);
       (Closure_param_pattern, "attribute", "form:ident", 7);
       (Select_arm_pattern, "bytes", "form:ident", 6);
       (Closure_param_pattern, "result", "form:ident", 1);
       (Closure_param_pattern, "_", "form:wildcard", 1);
       (Matches_pattern, "Ok", "form:variant/elements:1", 1);
       (Matches_pattern, "Ok", "form:variant/elements:1", 1);
       (For_pattern, "tuple", "form:tuple/elements:2", 3);
       (While_let_pattern, "Some", "form:variant/elements:1", 2);
       (Closure_param_pattern, "request", "form:ident", 1);
       (Closure_param_pattern, "request", "form:ident", 1);
       (Closure_param_pattern, "payload", "form:ident", 2);
       (Closure_param_pattern, "resource", "form:ident", 2);
       (Closure_param_pattern, "scope", "form:ident", 2);
       (Closure_param_pattern, "metric", "form:ident", 3);
       (Closure_param_pattern, "metric", "form:ident", 2);
       (Closure_param_pattern, "metric", "form:ident", 2);
       (Closure_param_pattern, "attribute", "form:ident", 2);
       (Closure_param_pattern, "metric", "form:ident", 2);
       (Closure_param_pattern, "metric", "form:ident", 2);
       (For_pattern, "observation", "form:ident", 2);
       (Closure_param_pattern, "attribute", "form:ident", 3);
       (Match_arm_pattern, "string", "form:literal", 4);
       (Match_arm_pattern, "string", "form:literal", 4);
       (Match_arm_pattern, "other", "form:ident", 4);
       (Let_destructure_pattern, "tuple", "form:tuple/elements:3", 1);
       (Closure_param_pattern, "item", "form:ident", 1);
       (Closure_param_pattern, "part", "form:ident", 1);
       (Closure_param_pattern, "tool", "form:ident", 1);
       (Match_arm_pattern, "Disabled", "form:unit-path", 2);
       (Match_arm_pattern, "Cached", "form:unit-path", 2);
       (Match_arm_pattern, "Live", "form:unit-path", 2);
       (Match_arm_pattern, "Indexed", "form:unit-path", 2);
       (Closure_param_pattern, "tool", "form:ident", 1);
       (Closure_param_pattern, "request", "form:ident", 2);
       (Closure_param_pattern, "r", "form:ident", 2);
       (Closure_param_pattern, "line", "form:ident", 2);
       (Closure_param_pattern, "path", "form:ident", 2);
       (Closure_param_pattern, "line", "form:ident", 3);
       (Closure_param_pattern, "line", "form:ident", 0);
       (Closure_param_pattern, "path", "form:ident", 0);
       (Closure_param_pattern, "line", "form:ident", 1)];
    hpat "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hpat "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hpat "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hpat "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hpat "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Let_destructure_pattern, "tuple", "form:tuple/elements:2+wildcard", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hpat "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Closure_param_pattern, "body", "form:ident", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hpat "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Closure_param_pattern, "line", "form:ident", 0);
       (Closure_param_pattern, "event", "form:ident", 0);
       (Closure_param_pattern, "event", "form:ident", 0)];
    hpat "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true [];

    (* exec/tests/suite/ephemeral.rs *)
    hpat "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hpat "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Closure_param_pattern, "entry", "form:ident", 0);
       (Closure_param_pattern, "entry", "form:ident", 0)];

    (* exec/tests/suite/resume.rs *)
    hpat "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(For_pattern, "entry", "form:ident", 0);
       (Match_arm_pattern, "Ok", "form:variant/elements:1", 2);
       (Match_arm_pattern, "Err", "form:variant/elements:1+wildcard", 2);
       (Let_else_pattern, "Ok", "form:variant/elements:1", 1);
       (For_pattern, "line", "form:ident", 1);
       (Let_else_pattern, "Ok", "form:variant/elements:1", 2);
       (Closure_param_pattern, "t", "form:ident", 2);
       (If_let_pattern, "Some", "form:variant/elements:1+chain", 2);
       (Closure_param_pattern, "t", "form:ident", 2)];
    hpat "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Closure_param_pattern, "p", "form:ident", 0);
       (Closure_param_pattern, "v", "form:ident", 0)];
    hpat "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(For_pattern, "line", "form:ident", 0);
       (Let_else_pattern, "Ok", "form:variant/elements:1", 1);
       (Closure_param_pattern, "t", "form:ident", 1);
       (Let_else_pattern, "Some", "form:variant/elements:1", 1);
       (Closure_param_pattern, "t", "form:ident", 1);
       (Closure_param_pattern, "r", "form:ident", 1);
       (Let_else_pattern, "Some", "form:variant/elements:1", 1);
       (Closure_param_pattern, "v", "form:ident", 1);
       (Closure_param_pattern, "entry", "form:ident", 1);
       (Closure_param_pattern, "t", "form:ident", 1)];
    hpat "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hpat "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hpat "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Closure_param_pattern, "err", "form:ident", 0);
       (Closure_param_pattern, "err", "form:ident", 0);
       (If_let_pattern, "Some", "form:variant/elements:1", 0);
       (Closure_param_pattern, "err", "form:ident", 0);
       (Match_arm_pattern, "RedirectForShellTool", "form:unit-path", 1);
       (Match_arm_pattern, "Inherit", "form:unit-path", 1)];
    hpat "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hpat "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_else_pattern, "Ok", "form:variant/elements:1+mut", 0);
       (Closure_param_pattern, "status", "form:ident", 0)];
    hpat "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hpat "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Closure_param_pattern, "a", "form:ident", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hpat "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hpat "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Closure_param_pattern, "tuple", "form:tuple/elements:2", 0)];
    hpat "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hpat "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hpat "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hpat "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hpat "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hpat "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hpat "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hpat "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Closure_param_pattern, "tuple", "form:tuple/elements:2", 0);
       (Closure_param_pattern, "v", "form:ident", 0);
       (Match_arm_pattern, "JsonStdout", "form:unit-path", 1);
       (Match_arm_pattern, "HumanStderr", "form:unit-path", 1)];
    hpat "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Select_arm_pattern, "byte", "form:ident", 1);
       (Select_arm_pattern, "status", "form:ident", 1);
       (Match_arm_pattern, "JsonStdout", "form:unit-path", 1);
       (Match_arm_pattern, "HumanStderr", "form:unit-path", 1)];

    (* exec/tests/suite/worktree.rs *)
    hpat "exec/tests/suite/worktree.rs" "git" 24 false [];
    hpat "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Closure_param_pattern, "event", "form:ident", 0);
       (Closure_param_pattern, "event", "form:ident", 0)];
  ]


let live_helper_pattern_case_count =
  List.length live_helper_pattern_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hpat_file c.hpat_name c.hpat_line)
       live_helper_pattern_cases)

let all_entries =
  List.concat_map (fun c -> c.hpat_entries)
    live_helper_pattern_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hpat_entries)
       live_helper_pattern_cases)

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
      + if domain_of_file c.hpat_file = domain then
          List.length c.hpat_entries
        else 0)
    0 live_helper_pattern_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hpat_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hpat_entries)
        else 0)
    0 live_helper_pattern_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hpat_file = domain)
       live_helper_pattern_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hpat_file = domain
         && c.hpat_entries <> [])
       live_helper_pattern_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hpat_entries))
         = n)
       live_helper_pattern_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hpat_async = async_ then
          List.length c.hpat_entries
        else 0)
    0 live_helper_pattern_cases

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
              c.hpat_entries)))
    0 live_helper_pattern_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_pattern_goldens_check () =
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
  let round50_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_named_entry_surface
           in
           key c.hn_file c.hn_name c.hn_line)
         Codex_cli_live_test_helper_named_entry_surface
         .live_helper_named_entry_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-50 rows",
      live_helper_pattern_case_count = 141
      && row_keys = registry_keys
      && row_keys = round50_keys );
    ( "row order and async flags agree with round 50, \
       55 async",
      List.length
        (List.filter (fun c -> c.hpat_async)
           live_helper_pattern_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_named_entry_surface
             in
             c.hpat_file = d.hn_file
             && c.hpat_name = d.hn_name
             && c.hpat_line = d.hn_line
             && c.hpat_async = d.hn_async)
           live_helper_pattern_cases
           Codex_cli_live_test_helper_named_entry_surface
           .live_helper_named_entry_cases );
    ( "261 entries in 48 helpers, 93 spelling none",
      List.length all_entries = 261
      && List.length
           (List.filter
              (fun c -> c.hpat_entries <> [])
              live_helper_pattern_cases)
         = 48 );
    ( "async 197 against sync 64 entries, 29 async \
       and 19 sync helpers carrying",
      entries_of_async true = 197
      && entries_of_async false = 64
      && List.length
           (List.filter
              (fun c -> c.hpat_async && c.hpat_entries <> [])
              live_helper_pattern_cases)
         = 29
      && List.length
           (List.filter
              (fun c ->
                (not c.hpat_async) && c.hpat_entries <> [])
              live_helper_pattern_cases)
         = 19 );
    ( "208 integration, 48 exec, 2 support, 3 doctor \
       entries",
      domain_entries Integration_helper = 208
      && domain_entries Exec_helper = 48
      && domain_entries Support_helper = 2
      && domain_entries Doctor_helper = 3 );
    ( "95/32/5/9 rows, 30/14/3/1 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 30
      && domain_cases_with_entries Exec_helper = 14
      && domain_cases_with_entries Doctor_helper = 3
      && domain_cases_with_entries Support_helper
         = 1 );
    ( "39 files define helpers, 22 carry entries",
      distinct
        (List.map (fun c -> c.hpat_file)
           live_helper_pattern_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hpat_file)
              (List.filter
                 (fun c -> c.hpat_entries <> [])
                 live_helper_pattern_cases))
         = 22 );
    ( "max 70 entries in one helper, top two hold 126",
      max_entries None = 70
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hpat_name = "worktree_start_and_fork"
                 || c.hpat_name = "daemon_startup"
               then List.length c.hpat_entries
               else 0)
           0 live_helper_pattern_cases
         = 126 );
    ( "Closure_param_pattern 107 in 26, integration \
       81, exec 26, support/doctor none",
      kind_count Closure_param_pattern = 107
      && kind_cases Closure_param_pattern = 26
      && domain_kind_count Integration_helper
           Closure_param_pattern
         = 81
      && domain_kind_count Exec_helper
           Closure_param_pattern
         = 26
      && domain_kind_count Support_helper
           Closure_param_pattern
         = 0
      && domain_kind_count Doctor_helper
           Closure_param_pattern
         = 0 );
    ( "closure params ident 92, typed 4, wildcard 5, \
       tuple 6, request/metric 9 each",
      kind_detail_count Closure_param_pattern
           "form:ident"
         = 92
      && kind_detail_contains_count
           Closure_param_pattern "+typed"
         = 5
      && kind_subject_count Closure_param_pattern "_"
         = 5
      && kind_detail_contains_count
           Closure_param_pattern "form:tuple"
         = 6
      && kind_subject_count Closure_param_pattern
           "request"
         = 9
      && kind_subject_count Closure_param_pattern
           "metric"
         = 9 );
    ( "Match_arm_pattern 39 in 10: unit-path 20, \
       cfg 1, or 8, literal 4, variant 4",
      kind_count Match_arm_pattern = 39
      && kind_cases Match_arm_pattern = 10
      && kind_detail_count Match_arm_pattern
           "form:unit-path"
         = 20
      && kind_detail_contains_count Match_arm_pattern
           "+cfg"
         = 1
      && kind_detail_contains_count Match_arm_pattern
           "form:or"
         = 8
      && kind_detail_count Match_arm_pattern
           "form:literal"
         = 4
      && kind_detail_contains_count Match_arm_pattern
           "form:variant"
         = 4
      && kind_detail_contains_count Match_arm_pattern
           "+guard"
         = 0 );
    ( "For_pattern 25 in 14: ident 15, tuple 9, ref \
       1, doctor 3",
      kind_count For_pattern = 25
      && kind_cases For_pattern = 14
      && kind_detail_count For_pattern "form:ident"
         = 15
      && kind_detail_contains_count For_pattern
           "form:tuple"
         = 9
      && kind_detail_count For_pattern "form:ref" = 1
      && domain_kind_count Doctor_helper For_pattern
         = 3 );
    ( "Matches_pattern 23 in 6, all integration: or \
       12, unit-path 6, variant 5, guard 1",
      kind_count Matches_pattern = 23
      && kind_cases Matches_pattern = 6
      && domain_kind_count Integration_helper
           Matches_pattern
         = 23
      && kind_detail_contains_count Matches_pattern
           "form:or"
         = 12
      && kind_detail_count Matches_pattern
           "form:unit-path"
         = 6
      && kind_detail_contains_count Matches_pattern
           "form:variant"
         = 5
      && kind_detail_contains_count Matches_pattern
           "+guard"
         = 1 );
    ( "If_let_pattern 19 in 10: Some 16, Ok 3, chain \
       4, wildcard element 3",
      kind_count If_let_pattern = 19
      && kind_cases If_let_pattern = 10
      && kind_subject_count If_let_pattern "Some" = 16
      && kind_subject_count If_let_pattern "Ok" = 3
      && kind_detail_contains_count If_let_pattern
           "+chain"
         = 4
      && kind_detail_contains_count If_let_pattern
           "+wildcard"
         = 3 );
    ( "Let_else_pattern 14 in 8: Some 9, Ok 4, array \
       1; While_let_pattern 3 in 3",
      kind_count Let_else_pattern = 14
      && kind_cases Let_else_pattern = 8
      && kind_subject_count Let_else_pattern "Some"
         = 9
      && kind_subject_count Let_else_pattern "Ok" = 4
      && kind_detail_contains_count Let_else_pattern
           "form:array"
         = 1
      && kind_count While_let_pattern = 3
      && kind_cases While_let_pattern = 3
      && kind_subject_count While_let_pattern "Some"
         = 2 );
    ( "Let_destructure_pattern 17 in 11: tuple 16, \
       struct SpawnedProcess 1",
      kind_count Let_destructure_pattern = 17
      && kind_cases Let_destructure_pattern = 11
      && kind_detail_contains_count
           Let_destructure_pattern "form:tuple"
         = 16
      && kind_subject_count Let_destructure_pattern
           "SpawnedProcess"
         = 1
      && kind_detail_count Let_destructure_pattern
           "form:struct/fields:3+spread+mut"
         = 1 );
    ( "Select_arm_pattern 14 in 5: ident-form 12, bytes 5, \
       guard 2, wildcard 1, unit tuple 1",
      kind_count Select_arm_pattern = 14
      && kind_cases Select_arm_pattern = 5
      && kind_detail_contains_count Select_arm_pattern
           "form:ident"
         = 12
      && kind_subject_count Select_arm_pattern "bytes"
         = 5
      && kind_detail_contains_count Select_arm_pattern
           "+guard"
         = 2
      && kind_subject_count Select_arm_pattern "_" = 1
      && kind_detail_count Select_arm_pattern
           "form:tuple/elements:0+guard"
         = 1 );
    ( "forms ident 124, variant 44, tuple 32, \
       unit-path 27, or 20, wildcard 7, literal 4",
      detail_contains_count "form:ident" = 124
      && detail_contains_count "form:variant" = 44
      && detail_contains_count "form:tuple" = 32
      && detail_contains_count "form:unit-path" = 27
      && detail_contains_count "form:or" = 20
      && detail_contains_count "form:wildcard" = 7
      && detail_contains_count "form:literal" = 4 );
    ( "or-pattern alternatives 2/3/4/5/9 as \
       11/5/2/1/1, 59 alternatives, 39 separators",
      detail_count "form:or/alternatives:2" = 11
      && detail_count "form:or/alternatives:3" = 5
      && detail_count "form:or/alternatives:4" = 2
      && detail_count "form:or/alternatives:5" = 1
      && detail_count "form:or/alternatives:9" = 1 );
    ( "one kind 26 helpers, two 13, three 4, four 2, \
       five 1, eight 2, nine none, empty 93",
      cases_with_kind_count 1 = 26
      && cases_with_kind_count 2 = 13
      && cases_with_kind_count 3 = 4
      && cases_with_kind_count 4 = 2
      && cases_with_kind_count 5 = 1
      && cases_with_kind_count 8 = 2
      && cases_with_kind_count 9 = 0
      && cases_with_kind_count 0 = 93 );
    ( "87 distinct subjects, tuple 32 the mode, Some \
       27, Ok 15, 43 singletons",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 87
      && subject_count "tuple" = 32
      && subject_count "Some" = 27
      && subject_count "Ok" = 15
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 43 );
    ( "29 distinct details, form:ident 119 the mode, \
       variant elements:1 33",
      distinct (List.map (fun (_, _, d, _) -> d)
                  all_entries)
      = 29
      && detail_count "form:ident" = 119
      && detail_count "form:variant/elements:1" = 33 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       86/73/44/19/12/10/4/9/4",
      depth_count 0 = 86
      && depth_count 1 = 73
      && depth_count 2 = 44
      && depth_count 3 = 19
      && depth_count 4 = 12
      && depth_count 5 = 10
      && depth_count 6 = 4
      && depth_count 7 = 9
      && depth_count 8 = 4 );
    ( "recheck rounds 39/46: let pattern entries 53, \
       closure params 107, arms 53",
      kind_count If_let_pattern
      + kind_count While_let_pattern
      + kind_count Let_else_pattern
      + kind_count Let_destructure_pattern
      = 53
      && kind_count Closure_param_pattern = 107
      && kind_count Match_arm_pattern
         + kind_count Select_arm_pattern
         = 53 );
  ]
