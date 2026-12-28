(* Cli completeness deepening round 44: live-test
   helper-body constructor / variant surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-43 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call
   and free/path-call surfaces, but no round extracted
   the constructors the 141 helper fns themselves
   spell -- the Ok/Some/None result-and-option spine
   every helper returns through, the Self { .. }
   fixture literals, and the enum variants
   (PatCredentialChange, WebSearchMode, QueueResponse)
   the scenario dispatch matches on, each previously
   counted only outside another round's taxonomy
   (round 43 registered the 244 capitalized
   constructor spellings outside its call taxonomy).
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included, attribute
   spans excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-43 rows exactly with
   async agreement): 396 entries in 111 helpers, the
   other 30 constructing nothing in-body.  Async-led:
   46 of 55 async helpers carry entries (252) against
   65 of 86 sync (144).  Domains integration 271
   entries in 81 helpers, exec 100/19, support 19/7,
   doctor 6/4; 36 of the 39 helper files carry
   entries; max 46 in worktree_start_and_fork, then
   daemon_startup 37 -- the two scenario helpers hold
   83 of the 396.  The subject is the constructor or
   variant name, the detail is qual:<qualifier path>
   for a path variant, turbofish:<type arguments> for
   a turbofish constructor, ctx:<syntactic position>
   (tail/arg/pattern-bind/arm-pattern/field/return/
   compare/arm-value/assign/ref/alt-pattern/
   closure-body, from the neighbouring tokens, so a
   matches! pattern files as arg) and arity:<n> or
   fields:<n> (+spread for a .. rest) where the form
   carries them, the int is the brace depth of the
   constructor inside the helper body (0 at body top
   level; struct and json! braces count, so it is
   syntactic nesting, not block nesting alone).

   - Tuple_constructor 210 in 102 helpers, only four
     subjects: Ok 132, Some 74, Err 3, StopDaemon 1.
     Context tail 96 (the Ok(..) helper return spine),
     pattern-bind 35 (if-let/let-else/while-let
     destructuring), arg 27, compare 19 (== Some(..)
     probes), return 16, arm-value 7, assign 4,
     arm-pattern 4.
   - Turbofish_constructor 11 in 5, every one
     Ok::<_, anyhow::Error>(..), tail 6 and return 5:
     the explicit error-type pin where inference
     cannot see the helper's Result.
   - Path_tuple_variant 22 in 9: Bool 5 (serde_json
     and toml Value), Inherited 4
     (codex_utils_pty::ChildFds), Text 3 (Message),
     TurnCompleted 3 (ThreadEvent), String 2,
     ItemCompleted 2, Ok/Integer/AgentMessage 1 each;
     arg 19, field 2, tail 1.
   - Struct_literal 19 in 12: Self 6 (the fixture
     constructors), MarketplaceConfigUpdate 2,
     TurnCompletedEvent 2, nine singletons (Login,
     ExecParams, the exec event items); arg 14, tail
     2, field 2, assign 1; fields 1..11.  The sole
     Struct_pattern is SpawnedProcess { session,
     mut stdout_rx, exit_rx, .. } (fields:3+spread),
     round 39's one struct binding.
   - Path_struct_variant 8 in 6: TerminalSize 4
     (codex_utils_pty, fields:2), UnixSocket,
     ThreadStart, AgentMessage (fields:9) and
     GlobPattern 1 each; arg 7, field 1.
   - Path_unit_variant 83 in 23, the dispatch
     vocabulary: File 6 (AuthCredentialsStoreMode),
     Unchanged/RedirectForShellTool 5, Disabled/
     Logout/UnavailableReplacement/
     SlowReplacement 4; qualifiers
     PatCredentialChange 23, WebSearchMode 9,
     QueueResponse 7, StdioPolicy 7, InitialDaemon
     5, libc 5 (SIGTERM and the AF_UNIX/SOCK_*
     constants), AuthCredentialsStoreMode 5,
     std::env::consts 4 (ARCH/EXE_SUFFIX).  Context
     arg 35 (matches! probes and call arguments),
     arm-pattern 28, field 6, tail 5, alt-pattern 5.
   - Unit_constructor 42 in 17, every one the prelude
     None: field 20 (struct fields left unset), arg
     7, tail 6, ref 5 (&None patterns), arm-value 2,
     assign 2.  Subject None totals 43 with the one
     path-qualified SandboxType::None.  Every tuple
     form in the surface is arity 1 (243 entries);
     no zero- or multi-argument tuple constructor is
     spelled.  Subjects 68 distinct, 32 singletons,
     the three >= 10 (Ok/Some/None) hold 261 of 396;
     78 distinct details.  Depth 0 holds 187 entries,
     depth >= 4 holds 17, max depth 8.  Kinds per
     helper: 81 one, 14 two, 6 three, 5 four, 2 five,
     3 six, none seven or eight.  Exec is unit-led
     (None 25 of its 100, struct literals 9), doctor
     is tuple-only but one path unit (4 tuple, 1
     struct, 1 unit), support splits 8/3/3/2/2/1,
     integration holds all 11 turbofish pins and the
     sole struct pattern.

   Outside the taxonomy, counted here: 31 capitalized
   paths in non-constructor position -- 10 use-import
   paths inside helper bodies and 21 type-position
   paths (12 turbofish type arguments, 4 let
   annotations, 4 reference types, 1 dyn trait) --
   plus the one tuple-struct declaration
   struct StopDaemon(Command); and bare capitalized
   type/constant names (Value, String, MODEL_LABEL),
   which are the type/constant surface, not
   constructors.  Recheck of rounds 39/43 against
   this extractor (registered, earlier rounds not
   rewritten): round 43's 244 capitalized
   constructors reproduce exactly as the 243 arity-1
   entries here (210 tuple + 11 turbofish + 22 path
   tuple; Ok 144 = 132 + 11 turbofish + 1
   anyhow::Ok, Some 74, Bool 5, Inherited 4, Err 3,
   Text 3, String 2) plus the StopDaemon declaration
   it counted syntactically, its 35 let/for pattern
   positions as the 35 tuple pattern-bind entries
   (36 with the struct pattern); round 39's one
   struct binding reproduces as the sole
   Struct_pattern.  The漏登记 is the constructor
   layer itself: 396 constructions, patterns and
   variant values no round registered as a surface,
   in particular the 42 bare None, 83 path unit
   variants and 27 struct forms.  No production
   deviation found this round (test-only surface, no
   production cli code touched).  Goldens cross-check
   the row set against the round-20 Helper_fn
   registry and the round-43 rows (exact set and
   order equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the subject/detail shapes and depths.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper constructor data is upstream
   semantics copied 1:1; constructor names,
   qualifiers and counts only, no argument or
   fixture values). *)

type helper_constructor_kind =
  | Tuple_constructor
  | Turbofish_constructor
  | Path_tuple_variant
  | Struct_literal
  | Struct_pattern
  | Path_struct_variant
  | Path_unit_variant
  | Unit_constructor

type helper_constructor_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_constructor_case = {
  hco_file : string;
  hco_name : string;
  hco_line : int;
  hco_async : bool;
  hco_entries :
    (helper_constructor_kind * string * string * int)
    list;
      (* kind, constructor/variant name,
         qualifier/context/arity detail, brace depth,
         in body order *)
}

let hco file name line async_ entries =
  {
    hco_file = file;
    hco_name = name;
    hco_line = line;
    hco_async = async_;
    hco_entries = entries;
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

let live_helper_constructor_cases =
  [


    (* cli/tests/app_server.rs *)
    hco "cli/tests/app_server.rs" "codex_command" 14 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hco "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Path_unit_variant, "ARCH", "qual:std::env::consts/ctx:arg", 0);
        (Path_unit_variant, "Missing", "qual:InitialDaemon/ctx:compare", 0);
        (Path_unit_variant, "Missing", "qual:InitialDaemon/ctx:arm-pattern", 1);
        (Path_unit_variant, "Legacy", "qual:InitialDaemon/ctx:arm-pattern", 1);
        (Path_unit_variant, "Missing", "qual:InitialDaemon/ctx:arm-pattern", 1);
        (Unit_constructor, "None", "ctx:tail", 2);
        (Path_unit_variant, "Legacy", "qual:InitialDaemon/ctx:arm-pattern", 1);
        (Tuple_constructor, "Some", "ctx:arm-value/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/app_server_daemon/support.rs *)
    hco "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Path_unit_variant, "ARCH", "qual:std::env::consts/ctx:arg", 1);
        (Path_unit_variant, "ARCH", "qual:std::env::consts/ctx:arg", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Struct_literal, "Self", "ctx:arg/fields:3", 0);
        (Unit_constructor, "None", "ctx:field", 1)];
    hco "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hco "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 0);
        (Path_unit_variant, "SIGTERM", "qual:libc/ctx:arg", 1)];
    hco "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Tuple_constructor, "Ok", "ctx:return/arity:1", 2)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hco "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hco "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Tuple_constructor, "Some", "ctx:arg/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 0);
        (Path_unit_variant, "File", "qual:AuthCredentialsStoreMode/ctx:arg", 0);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Unit_constructor, "None", "ctx:arg", 1);
        (Path_unit_variant, "File", "qual:AuthCredentialsStoreMode/ctx:arg", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Tuple_constructor, "Some", "ctx:arg/arity:1", 0);
        (Struct_literal, "Self", "ctx:arg/fields:4", 0)];
    hco "cli/tests/cloud_config.rs" "new" 105 true
      [(Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Unit_constructor, "None", "ctx:arg", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Tuple_constructor, "Some", "ctx:arg/arity:1", 0)];
    hco "cli/tests/cloud_config.rs" "command" 142 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/cloud_config.rs" "output" 160 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hco "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hco "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Path_tuple_variant, "Ok", "qual:anyhow/ctx:tail/arity:1", 1);
        (Struct_literal, "RemoteAppServerConnectArgs", "ctx:arg/fields:8", 0);
        (Path_struct_variant, "UnixSocket", "qual:RemoteAppServerEndpoint/ctx:field/fields:1", 1);
        (Path_struct_variant, "ThreadStart", "qual:ClientRequest/ctx:arg/fields:2", 0);
        (Path_tuple_variant, "Integer", "qual:RequestId/ctx:field/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Struct_literal, "Self", "ctx:arg/fields:6", 0)];
    hco "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hco "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Tuple_constructor, "Some", "ctx:tail/arity:1", 1); (Unit_constructor, "None", "ctx:tail", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:tail/arity:1", 2); (Unit_constructor, "None", "ctx:tail", 2);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 2); (Unit_constructor, "None", "ctx:ref", 1);
        (Path_struct_variant, "TerminalSize", "qual:codex_utils_pty/ctx:arg/fields:2", 1);
        (Path_tuple_variant, "Inherited", "qual:codex_utils_pty::ChildFds/ctx:arg/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:assign/arity:1", 6);
        (Tuple_constructor, "Some", "ctx:closure-body/arity:1", 5);
        (Tuple_constructor, "Some", "ctx:assign/arity:1", 5);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 5);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 7);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 7);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 4);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:return/arity:1", 4);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:tail/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 0); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:return/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Path_unit_variant, "Disabled", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Unit_constructor, "None", "ctx:arm-value", 2);
        (Path_unit_variant, "Cached", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Tuple_constructor, "Some", "ctx:arm-value/arity:1", 2);
        (Path_tuple_variant, "Bool", "qual:serde_json::Value/ctx:arg/arity:1", 2);
        (Path_unit_variant, "Live", "qual:WebSearchMode/ctx:arg", 2);
        (Path_unit_variant, "Indexed", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Tuple_constructor, "Some", "ctx:arm-value/arity:1", 2);
        (Path_tuple_variant, "Bool", "qual:serde_json::Value/ctx:arg/arity:1", 2);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hco "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/debug_models.rs *)
    hco "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hco "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hco "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Path_unit_variant, "EXE_SUFFIX", "qual:std::env::consts/ctx:arg", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Struct_literal, "Self", "ctx:arg/fields:6", 0)];
    hco "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/exec_server.rs *)
    hco "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Path_unit_variant, "Logout", "qual:PatCredentialChange/ctx:arg", 0);
        (Path_unit_variant, "Unchanged", "qual:PatCredentialChange/ctx:closure-body", 0);
        (Path_unit_variant, "Rotate", "qual:PatCredentialChange/ctx:tail", 2);
        (Path_unit_variant, "UnavailableReplacement", "qual:PatCredentialChange/ctx:alt-pattern", 2);
        (Path_unit_variant, "SlowReplacement", "qual:PatCredentialChange/ctx:arm-pattern", 2);
        (Path_unit_variant, "SwitchAccount", "qual:PatCredentialChange/ctx:arm-pattern", 2);
        (Path_unit_variant, "Logout", "qual:PatCredentialChange/ctx:arg", 2);
        (Path_unit_variant, "Unchanged", "qual:PatCredentialChange/ctx:arm-pattern", 2);
        (Path_unit_variant, "UnavailableReplacement", "qual:PatCredentialChange/ctx:arg", 1);
        (Path_unit_variant, "SlowReplacement", "qual:PatCredentialChange/ctx:arg", 1);
        (Path_unit_variant, "Rotate", "qual:PatCredentialChange/ctx:tail", 1);
        (Path_unit_variant, "Unchanged", "qual:PatCredentialChange/ctx:alt-pattern", 1);
        (Path_unit_variant, "UnavailableReplacement", "qual:PatCredentialChange/ctx:alt-pattern", 1);
        (Path_unit_variant, "SlowReplacement", "qual:PatCredentialChange/ctx:arm-pattern", 1);
        (Path_unit_variant, "SwitchAccount", "qual:PatCredentialChange/ctx:arg", 1);
        (Path_unit_variant, "Logout", "qual:PatCredentialChange/ctx:arm-pattern", 1);
        (Path_unit_variant, "Unchanged", "qual:PatCredentialChange/ctx:arg", 0);
        (Path_unit_variant, "Rotate", "qual:PatCredentialChange/ctx:tail", 2);
        (Path_unit_variant, "SwitchAccount", "qual:PatCredentialChange/ctx:alt-pattern", 2);
        (Path_unit_variant, "UnavailableReplacement", "qual:PatCredentialChange/ctx:alt-pattern", 2);
        (Path_unit_variant, "SlowReplacement", "qual:PatCredentialChange/ctx:arm-pattern", 2);
        (Path_unit_variant, "Logout", "qual:PatCredentialChange/ctx:arm-pattern", 2);
        (Path_unit_variant, "Unchanged", "qual:PatCredentialChange/ctx:arm-pattern", 2);
        (Tuple_constructor, "Ok", "ctx:arm-value/arity:1", 2); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hco "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hco "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 3);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Tuple_constructor, "Some", "ctx:compare/arity:1", 1); (Tuple_constructor, "Ok", "ctx:return/arity:1", 2)];
    hco "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Tuple_constructor, "Some", "ctx:compare/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 1)];

    (* cli/tests/features.rs *)
    hco "cli/tests/features.rs" "codex_command" 22 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/login.rs *)
    hco "cli/tests/login.rs" "codex_command" 33 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/login.rs" "read_auth_json" 59 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/marketplace_add.rs *)
    hco "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hco "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Struct_literal, "MarketplaceConfigUpdate", "ctx:tail/fields:4", 0);
        (Tuple_constructor, "Some", "ctx:field/arity:1", 1)];
    hco "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hco "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hco "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/mcp_list.rs *)
    hco "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/mcp_login.rs *)
    hco "cli/tests/mcp_login.rs" "new" 41 true [];
    hco "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Struct_literal, "Self", "ctx:assign/fields:3", 0); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];
    hco "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0)];
    hco "cli/tests/mcp_login.rs" "start" 136 true
      [(Tuple_constructor, "Ok", "ctx:arm-pattern/arity:1", 1);
        (Tuple_constructor, "Err", "ctx:arm-pattern/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 2);
        (Tuple_constructor, "Err", "ctx:return/arity:1", 2); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0);
        (Struct_literal, "Login", "ctx:arg/fields:4", 0)];
    hco "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Tuple_constructor, "Ok", "ctx:return/arity:1", 3)];
    hco "cli/tests/mcp_login.rs" "callback" 201 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/mcp_login.rs" "finish" 212 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Tuple_constructor, "Some", "ctx:arg/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/plugin_cli.rs *)
    hco "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hco "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Struct_literal, "MarketplaceConfigUpdate", "ctx:tail/fields:4", 0);
        (Unit_constructor, "None", "ctx:field", 1)];
    hco "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hco "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hco "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hco "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hco "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Path_unit_variant, "File", "qual:AuthCredentialsStoreMode/ctx:arg", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Struct_literal, "Self", "ctx:arg/fields:3", 0)];
    hco "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hco "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Path_tuple_variant, "Text", "qual:Message/ctx:arg/arity:1", 0);
        (Path_unit_variant, "Success", "qual:QueueResponse/ctx:tail", 1);
        (Path_unit_variant, "ResumeRejected", "qual:QueueResponse/ctx:arm-pattern", 1);
        (Path_unit_variant, "MethodNotFound", "qual:QueueResponse/ctx:arm-pattern", 1);
        (Path_unit_variant, "UnknownMethodVariant", "qual:QueueResponse/ctx:arm-pattern", 1);
        (Path_tuple_variant, "Text", "qual:Message/ctx:arg/arity:1", 0);
        (Path_unit_variant, "ResumeRejected", "qual:QueueResponse/ctx:arg", 0);
        (Path_tuple_variant, "Text", "qual:Message/ctx:arg/arity:1", 2);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Path_unit_variant, "MethodNotFound", "qual:QueueResponse/ctx:arg", 0);
        (Path_unit_variant, "ResumeRejected", "qual:QueueResponse/ctx:arg", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:tail/arity:1", 1)];
    hco "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/rollout_trace.rs *)
    hco "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hco "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Unit_constructor, "None", "ctx:arg", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Tuple_constructor, "Some", "ctx:arg/arity:1", 0)];
    hco "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Tuple_constructor, "Some", "ctx:arg/arity:1", 0);
        (Path_tuple_variant, "String", "qual:toml::Value/ctx:arg/arity:1", 0);
        (Path_tuple_variant, "String", "qual:toml::Value/ctx:arg/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 0);
        (Path_unit_variant, "File", "qual:AuthCredentialsStoreMode/ctx:arg", 0);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Unit_constructor, "None", "ctx:arg", 1);
        (Path_unit_variant, "File", "qual:AuthCredentialsStoreMode/ctx:arg", 0);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0); (Tuple_constructor, "Some", "ctx:arg/arity:1", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hco "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Tuple_constructor, "Ok", "ctx:return/arity:1", 2);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/sandbox_tty.rs *)
    hco "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Struct_pattern, "SpawnedProcess", "ctx:pattern-bind/fields:3+spread", 0);
        (Unit_constructor, "None", "ctx:ref", 0);
        (Path_tuple_variant, "Inherited", "qual:codex_utils_pty::ChildFds/ctx:arg/arity:1", 0);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 1);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:tail/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hco "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Tuple_constructor, "Ok", "ctx:return/arity:1", 1); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/update.rs *)
    hco "cli/tests/update.rs" "codex_command" 6 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* cli/tests/worktree.rs *)
    hco "cli/tests/worktree.rs" "git" 20 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/worktree.rs" "feed" 44 false [];
    hco "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Unit_constructor, "None", "ctx:ref", 0);
        (Path_struct_variant, "TerminalSize", "qual:codex_utils_pty/ctx:arg/fields:2", 0);
        (Path_tuple_variant, "Inherited", "qual:codex_utils_pty::ChildFds/ctx:arg/arity:1", 0);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:return/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 4);
        (Tuple_constructor, "Ok", "ctx:return/arity:1", 5); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 0);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 0); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Path_unit_variant, "File", "qual:codex_config::types::AuthCredentialsStoreMode/ctx:arg", 0);
        (Tuple_constructor, "Some", "ctx:tail/arity:1", 1);
        (Tuple_constructor, "StopDaemon", "ctx:arg/arity:1", 1); (Unit_constructor, "None", "ctx:tail", 1);
        (Unit_constructor, "None", "ctx:assign", 0);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:tail/arity:1", 3);
        (Unit_constructor, "None", "ctx:ref", 1);
        (Path_struct_variant, "TerminalSize", "qual:codex_utils_pty/ctx:arg/fields:2", 1);
        (Path_tuple_variant, "Inherited", "qual:codex_utils_pty::ChildFds/ctx:arg/arity:1", 1);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:return/arity:1", 5);
        (Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1); (Tuple_constructor, "Some", "ctx:compare/arity:1", 4);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:return/arity:1", 5);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 2); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:tail/arity:1", 3);
        (Path_struct_variant, "TerminalSize", "qual:codex_utils_pty/ctx:arg/fields:2", 4);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:return/arity:1", 8);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 1);
        (Turbofish_constructor, "Ok", "turbofish:_,anyhow::Error/ctx:tail/arity:1", 5);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 2);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 3); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 4);
        (Tuple_constructor, "Some", "ctx:arg/arity:1", 1);
        (Path_unit_variant, "Disabled", "qual:WebSearchMode/ctx:tail", 2);
        (Path_unit_variant, "Disabled", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Unit_constructor, "None", "ctx:arm-value", 2);
        (Path_unit_variant, "Cached", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Tuple_constructor, "Some", "ctx:arm-value/arity:1", 2);
        (Path_tuple_variant, "Bool", "qual:Value/ctx:arg/arity:1", 2);
        (Path_unit_variant, "Live", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Tuple_constructor, "Some", "ctx:arm-value/arity:1", 2);
        (Path_tuple_variant, "Bool", "qual:Value/ctx:arg/arity:1", 2);
        (Path_unit_variant, "Indexed", "qual:WebSearchMode/ctx:arm-pattern", 2);
        (Tuple_constructor, "Some", "ctx:arm-value/arity:1", 2);
        (Path_tuple_variant, "Bool", "qual:Value/ctx:arg/arity:1", 2);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 3);
        (Tuple_constructor, "Some", "ctx:assign/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 1);
        (Path_unit_variant, "MAIN_SEPARATOR_STR", "qual:std::path/ctx:arg", 0);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hco "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Path_tuple_variant, "ItemCompleted", "qual:ThreadEvent/ctx:arg/arity:1", 0);
        (Struct_literal, "ItemCompletedEvent", "ctx:arg/fields:1", 0);
        (Struct_literal, "ExecThreadItem", "ctx:field/fields:2", 1);
        (Path_tuple_variant, "AgentMessage", "qual:ThreadItemDetails/ctx:field/arity:1", 2);
        (Struct_literal, "AgentMessageItem", "ctx:arg/fields:2", 2);
        (Unit_constructor, "None", "ctx:field", 3);
        (Path_tuple_variant, "TurnCompleted", "qual:ThreadEvent/ctx:arg/arity:1", 0);
        (Struct_literal, "TurnCompletedEvent", "ctx:arg/fields:1", 0)];
    hco "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Unit_constructor, "None", "ctx:arg", 0);
        (Path_tuple_variant, "ItemCompleted", "qual:ServerNotification/ctx:arg/arity:1", 0);
        (Path_struct_variant, "AgentMessage", "qual:ThreadItemPayload/ctx:arg/fields:9", 0);
        (Unit_constructor, "None", "ctx:field", 1); (Unit_constructor, "None", "ctx:field", 1);
        (Unit_constructor, "None", "ctx:field", 1); (Unit_constructor, "None", "ctx:field", 1);
        (Unit_constructor, "None", "ctx:field", 1); (Unit_constructor, "None", "ctx:field", 1);
        (Unit_constructor, "None", "ctx:field", 1); (Unit_constructor, "None", "ctx:arg", 0);
        (Path_tuple_variant, "TurnCompleted", "qual:ServerNotification/ctx:arg/arity:1", 0);
        (Struct_literal, "TurnCompletedNotification", "ctx:arg/fields:2", 0);
        (Struct_literal, "Turn", "ctx:field/fields:10", 1); (Unit_constructor, "None", "ctx:field", 2);
        (Unit_constructor, "None", "ctx:field", 2);
        (Path_unit_variant, "Full", "qual:codex_app_server_protocol::TurnItemsView/ctx:field", 2);
        (Path_unit_variant, "Completed", "qual:TurnStatus/ctx:field", 2);
        (Unit_constructor, "None", "ctx:field", 2); (Unit_constructor, "None", "ctx:field", 2);
        (Unit_constructor, "None", "ctx:field", 2); (Unit_constructor, "None", "ctx:field", 2);
        (Struct_literal, "CollectedThreadEvents", "ctx:arg/fields:2", 0);
        (Path_tuple_variant, "TurnCompleted", "qual:ThreadEvent/ctx:arg/arity:1", 1);
        (Struct_literal, "TurnCompletedEvent", "ctx:arg/fields:1", 1);
        (Path_unit_variant, "InitiateShutdown", "qual:CodexStatus/ctx:field", 1);
        (Tuple_constructor, "Some", "ctx:arg/arity:1", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hco "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hco "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hco "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hco "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hco "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hco "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hco "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Tuple_constructor, "Ok", "ctx:arm-pattern/arity:1", 2);
        (Tuple_constructor, "Err", "ctx:arm-pattern/arity:1", 2);
        (Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 2);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 2);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 2);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 2);
        (Tuple_constructor, "Some", "ctx:return/arity:1", 3); (Unit_constructor, "None", "ctx:tail", 0)];
    hco "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hco "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 1);
        (Tuple_constructor, "Some", "ctx:compare/arity:1", 1)];
    hco "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hco "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hco "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Tuple_constructor, "Some", "ctx:assign/arity:1", 0);
        (Path_unit_variant, "NotFound", "qual:io::ErrorKind/ctx:arg", 0);
        (Unit_constructor, "None", "ctx:assign", 0); (Struct_literal, "ExecParams", "ctx:arg/fields:11", 0);
        (Path_unit_variant, "ShellTool", "qual:ExecCapturePolicy/ctx:field", 1);
        (Unit_constructor, "None", "ctx:field", 1); (Unit_constructor, "None", "ctx:field", 1);
        (Path_unit_variant, "UseDefault", "qual:SandboxPermissions/ctx:field", 1);
        (Path_unit_variant, "Disabled", "qual:WindowsSandboxLevel/ctx:field", 1);
        (Unit_constructor, "None", "ctx:field", 1); (Unit_constructor, "None", "ctx:field", 1);
        (Unit_constructor, "None", "ctx:ref", 0);
        (Path_unit_variant, "None", "qual:codex_protocol::sandbox::SandboxType/ctx:arg", 0);
        (Path_unit_variant, "InvalidInput", "qual:io::ErrorKind/ctx:arg", 0);
        (Tuple_constructor, "Some", "ctx:pattern-bind/arity:1", 0);
        (Path_unit_variant, "RedirectForShellTool", "qual:StdioPolicy/ctx:arm-pattern", 1);
        (Path_unit_variant, "Inherit", "qual:StdioPolicy/ctx:arm-pattern", 1)];
    hco "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Tuple_constructor, "Some", "ctx:return/arity:1", 1); (Unit_constructor, "None", "ctx:tail", 0)];
    hco "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Path_unit_variant, "RedirectForShellTool", "qual:StdioPolicy/ctx:arg", 0);
        (Tuple_constructor, "Ok", "ctx:pattern-bind/arity:1", 0)];
    hco "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Path_unit_variant, "AF_UNIX", "qual:libc/ctx:arg", 1);
        (Path_unit_variant, "SOCK_DGRAM", "qual:libc/ctx:arg", 1);
        (Path_unit_variant, "AF_UNIX", "qual:libc/ctx:arg", 1);
        (Path_unit_variant, "SOCK_STREAM", "qual:libc/ctx:arg", 1)];
    hco "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Path_unit_variant, "RedirectForShellTool", "qual:StdioPolicy/ctx:assign", 1);
        (Path_unit_variant, "Inherit", "qual:StdioPolicy/ctx:assign", 2);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 1); (Tuple_constructor, "Some", "ctx:arg/arity:1", 1);
        (Tuple_constructor, "Ok", "ctx:tail/arity:1", 1); (Unit_constructor, "None", "ctx:arg", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hco "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hco "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Path_unit_variant, "Write", "qual:FileSystemAccessMode/ctx:arg", 0);
        (Path_unit_variant, "Restricted", "qual:NetworkSandboxPolicy/ctx:arg", 0)];
    hco "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [(Path_struct_variant, "GlobPattern", "qual:FileSystemPath/ctx:arg/fields:1", 0);
        (Path_unit_variant, "Deny", "qual:FileSystemAccessMode/ctx:arg", 0)];
    hco "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Path_unit_variant, "RedirectForShellTool", "qual:StdioPolicy/ctx:arg", 0)];
    hco "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hco "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hco "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hco "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hco "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Path_unit_variant, "RedirectForShellTool", "qual:StdioPolicy/ctx:arg", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hco "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Path_unit_variant, "JsonStdout", "qual:Self/ctx:arm-pattern", 1);
        (Path_unit_variant, "HumanStderr", "qual:Self/ctx:arm-pattern", 1)];
    hco "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Tuple_constructor, "Ok", "ctx:arg/arity:1", 0); (Tuple_constructor, "Ok", "ctx:arg/arity:1", 0);
        (Path_unit_variant, "JsonStdout", "qual:BlockedPipe/ctx:arm-pattern", 1);
        (Path_unit_variant, "HumanStderr", "qual:BlockedPipe/ctx:arm-pattern", 1);
        (Tuple_constructor, "Some", "ctx:arg/arity:1", 0); (Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];

    (* exec/tests/suite/worktree.rs *)
    hco "exec/tests/suite/worktree.rs" "git" 24 false
      [(Tuple_constructor, "Ok", "ctx:tail/arity:1", 0)];
    hco "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]


let live_helper_constructor_case_count =
  List.length live_helper_constructor_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hco_file c.hco_name c.hco_line)
       live_helper_constructor_cases)

let all_entries =
  List.concat_map (fun c -> c.hco_entries)
    live_helper_constructor_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hco_entries)
       live_helper_constructor_cases)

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

let kind_detail_contains_count kind needle =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && contains d needle)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let kind_distinct_subjects kind =
  distinct
    (List.filter_map
       (fun (k, s, _, _) ->
         if k = kind then Some s else None)
       all_entries)

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hco_file = domain then
          List.length c.hco_entries
        else 0)
    0 live_helper_constructor_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hco_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hco_entries)
        else 0)
    0 live_helper_constructor_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hco_file = domain
         && c.hco_entries <> [])
       live_helper_constructor_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hco_file = domain)
       live_helper_constructor_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hco_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hco_entries))
            = n)
       live_helper_constructor_cases)

let live_helper_constructor_goldens_check () =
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
  let round43_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_call_surface
           in
           key c.hc_file c.hc_name c.hc_line)
         Codex_cli_live_test_helper_call_surface
         .live_helper_call_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-43 rows",
      live_helper_constructor_case_count = 141
      && row_keys = registry_keys
      && row_keys = round43_keys );
    ( "row order and async flags agree with round 43, \
       55 async",
      List.length
        (List.filter (fun c -> c.hco_async)
           live_helper_constructor_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_call_surface
             in
             c.hco_file = d.hc_file
             && c.hco_name = d.hc_name
             && c.hco_line = d.hc_line
             && c.hco_async = d.hc_async)
           live_helper_constructor_cases
           Codex_cli_live_test_helper_call_surface
           .live_helper_call_cases );
    ( "396 entries in 111 helpers, 30 without",
      List.length all_entries = 396
      && List.length
           (List.filter
              (fun c -> c.hco_entries <> [])
              live_helper_constructor_cases)
         = 111
      && List.length
           (List.filter
              (fun c -> c.hco_entries = [])
              live_helper_constructor_cases)
         = 30 );
    ( "async-led: 46 of 55 async (252), 65 of 86 sync \
       (144) carry entries",
      List.length
        (List.filter
           (fun c -> c.hco_async && c.hco_entries <> [])
           live_helper_constructor_cases)
      = 46
      && List.length
           (List.filter
              (fun c ->
                (not c.hco_async) && c.hco_entries <> [])
              live_helper_constructor_cases)
         = 65
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hco_async then
                 List.length c.hco_entries
               else 0)
           0 live_helper_constructor_cases
         = 252 );
    ( "271 integration, 100 exec, 19 support, 6 doctor \
       entries",
      domain_entries Integration_helper = 271
      && domain_entries Exec_helper = 100
      && domain_entries Support_helper = 19
      && domain_entries Doctor_helper = 6 );
    ( "95/32/9/5 rows, 81/19/7/4 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 81
      && domain_cases Exec_helper = 19
      && domain_cases Support_helper = 7
      && domain_cases Doctor_helper = 4 );
    ( "39 files define helpers, 36 carry entries",
      distinct
        (List.map (fun c -> c.hco_file)
           live_helper_constructor_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hco_entries <> [] then
                  Some c.hco_file
                else None)
              live_helper_constructor_cases)
         = 36 );
    ( "max 46 entries in one helper, two scenario \
       helpers hold 83",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hco_entries))
        0 live_helper_constructor_cases
      = 46
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hco_name = "worktree_start_and_fork"
                 || c.hco_name = "daemon_startup"
               then List.length c.hco_entries
               else 0)
           0 live_helper_constructor_cases
         = 83 );
    ( "Tuple_constructor 210 in 102, Ok 132, Some 74, \
       tail 96, pattern-bind 35",
      kind_count Tuple_constructor = 210
      && kind_cases Tuple_constructor = 102
      && kind_subject_count Tuple_constructor "Ok" = 132
      && kind_subject_count Tuple_constructor "Some"
         = 74
      && kind_subject_count Tuple_constructor "Err" = 3
      && kind_detail_contains_count Tuple_constructor
           "ctx:tail/"
         = 96
      && kind_detail_contains_count Tuple_constructor
           "ctx:pattern-bind/"
         = 35
      && kind_distinct_subjects Tuple_constructor = 4 );
    ( "Turbofish_constructor 11 in 5, all Ok::<_, \
       anyhow::Error>, tail 6 return 5",
      kind_count Turbofish_constructor = 11
      && kind_cases Turbofish_constructor = 5
      && kind_subject_count Turbofish_constructor "Ok"
         = 11
      && detail_count
           "turbofish:_,anyhow::Error/ctx:tail/arity:1"
         = 6
      && detail_count
           "turbofish:_,anyhow::Error/ctx:return/arity:1"
         = 5 );
    ( "Path_tuple_variant 22 in 9, Bool 5, Inherited \
       4 all ChildFds",
      kind_count Path_tuple_variant = 22
      && kind_cases Path_tuple_variant = 9
      && kind_subject_count Path_tuple_variant "Bool"
         = 5
      && kind_subject_count Path_tuple_variant
           "Inherited"
         = 4
      && kind_detail_contains_count Path_tuple_variant
           "qual:codex_utils_pty::ChildFds/"
         = 4 );
    ( "Struct_literal 19 in 12, Self 6; sole \
       Struct_pattern SpawnedProcess spread",
      kind_count Struct_literal = 19
      && kind_cases Struct_literal = 12
      && kind_subject_count Struct_literal "Self" = 6
      && kind_count Struct_pattern = 1
      && kind_subject_count Struct_pattern
           "SpawnedProcess"
         = 1
      && detail_count "ctx:pattern-bind/fields:3+spread"
         = 1
      && detail_contains_count "+spread" = 1 );
    ( "Path_struct_variant 8 in 6, TerminalSize 4 all \
       codex_utils_pty",
      kind_count Path_struct_variant = 8
      && kind_cases Path_struct_variant = 6
      && kind_subject_count Path_struct_variant
           "TerminalSize"
         = 4
      && kind_detail_contains_count Path_struct_variant
           "qual:codex_utils_pty/"
         = 4 );
    ( "Path_unit_variant 83 in 23, File 6, \
       PatCredentialChange 23, arm-pattern 28",
      kind_count Path_unit_variant = 83
      && kind_cases Path_unit_variant = 23
      && kind_subject_count Path_unit_variant "File"
         = 6
      && kind_detail_contains_count Path_unit_variant
           "qual:PatCredentialChange/"
         = 23
      && kind_detail_contains_count Path_unit_variant
           "/ctx:arm-pattern"
         = 28
      && kind_detail_contains_count Path_unit_variant
           "qual:WebSearchMode/"
         = 9 );
    ( "Unit_constructor 42 in 17, all None, field 20; \
       subject None 43 with SandboxType::None",
      kind_count Unit_constructor = 42
      && kind_cases Unit_constructor = 17
      && kind_subject_count Unit_constructor "None"
         = 42
      && detail_count "ctx:field" = 20
      && subject_count "None" = 43 );
    ( "68 distinct subjects, 78 details, Ok 144, \
       Some 74, None 43",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 68
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 78
      && subject_count "Ok" = 144
      && subject_count "Some" = 74
      && subject_count "Self" = 6 );
    ( "32 singleton subjects, 3 subjects >= 10 hold \
       261 entries",
      List.length
        (List.filter (fun (_, n) -> n = 1) subject_counts)
      = 32
      && List.length
           (List.filter (fun (_, n) -> n >= 10)
              subject_counts)
         = 3
      && List.fold_left
           (fun acc (_, n) ->
             acc + if n >= 10 then n else 0)
           0 subject_counts
         = 261 );
    ( "recheck round 43: 243 arity-1 entries plus the \
       StopDaemon declaration is its 244",
      detail_contains_count "/arity:1" = 243
      && detail_contains_count "/arity:" = 243
      && detail_contains_count "ctx:pattern-bind" = 36
      && subject_count "StopDaemon" = 1 );
    ( "depth 0 holds 187, depth >= 4 holds 17, max \
       depth 8",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 187
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 17
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 8 );
    ( "kinds per helper: 81 one, 14 two, 6 three, 5 \
       four, 2 five, 3 six",
      cases_with_kind_count 1 = 81
      && cases_with_kind_count 2 = 14
      && cases_with_kind_count 3 = 6
      && cases_with_kind_count 4 = 5
      && cases_with_kind_count 5 = 2
      && cases_with_kind_count 6 = 3
      && cases_with_kind_count 7 = 0 );
    ( "exec unit-led 25, integration holds all 11 \
       turbofish, doctor tuple 4 of 6",
      domain_kind_count Exec_helper Unit_constructor
      = 25
      && domain_kind_count Exec_helper Struct_literal
         = 9
      && domain_kind_count Integration_helper
           Turbofish_constructor
         = 11
      && domain_kind_count Integration_helper
           Tuple_constructor
         = 167
      && domain_kind_count Doctor_helper
           Tuple_constructor
         = 4
      && domain_kind_count Support_helper
           Path_struct_variant
         = 2 );
  ]
