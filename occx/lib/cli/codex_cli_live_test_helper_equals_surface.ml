(* Cli completeness deepening round 59: live-test
   helper-body equals surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-58 transcribed the helper definitions,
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
   trailing-comma, semicolon and colon surfaces, but
   no round registered the single equals signs the
   141 helper fns themselves spell -- the initializer
   equals behind every binding round 39 counted from
   the name side, the select! arm equals that bind
   each future, and the cfg key equals that gate the
   platform branches.  This module transcribes that
   surface 1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their parent
   and counted in their own row, closure bodies
   included; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-58 rows exactly with
   async agreement): 646 entries in 114 helpers, the
   other 27 spelling no single equals in-body.
   Async-led: 47 of 55 async helpers carry 452
   entries against 67 of 86 sync carrying 194.
   Domains integration 493 entries in 78 helpers,
   exec 101/22, support 34/9, doctor 18/5; 39 files
   define helpers, 38 carry entries; max 120 in
   worktree_start_and_fork, then daemon_startup 104
   -- the two scenario helpers hold 224 of the 646,
   the next widest packaged_daemon_launch at 25.
   The subject is the pattern as written for a let,
   let-else, condition-let or select! arm (type
   ascription stripped), the left-hand side for an
   assignment (index strings as [string]), the key
   for a cfg equals, and the const or format
   argument name; the detail is the right-hand head
   form (path-call:/chain:/call:/macro:/name:/index:
   with the head, string, bool, number, array, if,
   match, ref, paren and kin) with +await/+try flags
   when the initializer extent spells them, the cfg
   shape and platform value for a cfg equals, and
   +guard on the two guarded select! arms; the int
   is the brace depth of the equals inside the helper
   body.  Pattern, key and head names only, no
   fixture values.

   - Let_equals 552 in 112 helpers (388 async
     against 164 sync), the plain statement layer:
     output 23 the modal subject, then wildcard _
     18, mut cmd 15, server 13, home and codex_home
     12; mut subjects 98.  Right-hand heads
     path-call 221 (new+try 60, new 25), chain 176,
     macro 42 (format 19), call 40, if 15, match 12,
     index 11; 257 carry +try and 90 +await.
     Let_else_equals 14 in 8 helpers (Some 9, Ok 4,
     the [before, after] array 1; 9 async) and
     Condition_let_equals 22 in 12 (if_let 15,
     let_chain 4, while_let 3; Some 18, Ok 4; 18
     async) complete the let family at 588.
   - Select_arm_equals 14 in 5 helpers, every one
     async: bytes 5 (every arm a chain:stdout
     recv), message, status and body 2 each, byte,
     () and _ 1 each; the two guarded arms are the
     daemon sleep and the rejected_start status;
     never depth 0, the shallowest arm sits inside
     its select! brace at depth 1 and depths
     1/2/3/4/5/6 hold 2/2/2/4/2/2.
     Assignment_equals 16 in 10 helpers (11 async):
     existing_daemon and skipping 2 each, the other
     12 singletons -- plain names 10, fields
     daemon.codex and output.stdout, derefs *path
     and *query, indexes manifest[string] and
     reply[string]; right hands call:Some 3 and
     bool 3 the modes.  No compound assignment
     anywhere: no +=, -=, *= or /= in any helper.
   - Attribute_cfg_equals 21 in 8 helpers
     (target_os 15, target_arch 6): shapes cfg 7,
     cfg-all 8, cfg-not 2, cfg-not-all 4, values
     macos 12, x86_64 6, linux 3; 20 sit at depth
     0 and the one deep entry is the cfg:linux
     attribute at depth 8 in daemon_startup.
     Macro_cfg_equals 5 in 3 helpers (target_os 4,
     target_env 1): cfg!:macos 3, cfg!:linux and
     cfg!:gnu 1 each, every one depth 0.  The cfg
     layer is 26 equals in all, 19 of them
     target_os.  Const_equals 1, the MODEL_LABEL
     string in daemon_startup, and
     Format_arg_equals 1, the width named argument
     in marketplace_list_row, complete the nine
     kinds; no type-alias, static, discriminant,
     associated-type or generic-default equals
     occurs in-body.
   - 358 distinct subjects, output 23 the mode;
     261 singletons.  261 distinct details,
     path-call:new+try 60 the mode, then
     path-call:new 25 and macro:format 20.  Brace
     depth 0 holds 386 entries, 1 holds 121, 2
     holds 49, 3 holds 32, 4 holds 9, 5 holds 26,
     6 holds 8, 7 holds 9, 8 the deepest 6.  Kinds
     per helper: 85 carry one kind, 19 two, 7
     three, 1 four (packaged_daemon_launch), 1 five
     (worktree_start_and_fork), 1 seven
     (daemon_startup, every kind but macro-cfg and
     format-arg), 27 none.  Doctor carries only let
     and attribute-cfg (14/4), exec no macro-cfg,
     const or format-arg, support no let-else,
     select, assignment, const or format-arg.

   Outside the taxonomy, counted here: the 141
   bodies spell 973 equals characters outside
   strings and comments -- these 646 single equals
   plus 252 inside the 126 equality operators, 14
   in !=, 5 in >=, 1 in <=, 54 in the fat arrows
   and 1 in the inclusive range 43..=128, which
   stay with the operator and control-flow rounds;
   signature and generic-default equals sit outside
   the body.  Recheck of rounds 20/39/57/58 against
   this extractor (registered, earlier rounds not
   rewritten): the row set, order and async flags
   reproduce round 58 exactly; the let family
   552 + 14 + 22 reproduces round 39's 588 bindings
   with its if_let 15, while_let 3, let_chain 4 and
   let_else 14 contexts, its 98 mut and 18 wildcard
   subjects, and its +try 259, +await 95 and both
   69 flags helper for helper; the 16 assignments
   are round 57's 16 Assignment_semicolon entries
   in the same 10 helpers; the 14 select! arms are
   round 39's 14 select branches inside the 54 fat
   arrows (39 match arms, 14 select, 1 insta
   settings); the const equals is round 58's
   MODEL_LABEL const colon seen from the value
   side.  Extractor deviations found and fixed this
   round, each pinned by the goldens: an if/match
   right hand first read its else as let-else (14
   false let-else entries), the inclusive range
   first split at the number lexer into a false
   assignment, a condition-let name before its
   block brace first read as a struct literal, and
   the const type ascription first hid the const
   keyword from the assignment fallback.  The
  漏登记 is the equals layer itself: 646 separators
   no round registered as a surface, in particular
   the 14 select! arm equals and the 26 cfg key
   equals.  No production deviation found this
   round (test-only surface, no production cli code
   touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-58 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   kind, subject and shape, per-domain splits and
   depths.  Nothing here runs a test; live replay
   of the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper equals data is upstream semantics
   copied 1:1; pattern, key and head names and
   counts only, no fixture values). *)


type helper_equals_kind =
  | Let_equals
  | Let_else_equals
  | Condition_let_equals
  | Select_arm_equals
  | Assignment_equals
  | Attribute_cfg_equals
  | Macro_cfg_equals
  | Const_equals
  | Format_arg_equals

type helper_equals_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_equals_case = {
  heq_file : string;
  heq_name : string;
  heq_line : int;
  heq_async : bool;
  heq_entries :
    (helper_equals_kind * string * string * int) list;
      (* kind, pattern/LHS/key/name, RHS head form or
         cfg shape:value, brace depth, in body order *)
}

let heq file name line async_ entries =
  {
    heq_file = file;
    heq_name = name;
    heq_line = line;
    heq_async = async_;
    heq_entries = entries;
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

let live_helper_equals_cases =
  [

    (* cli/tests/app_server.rs *)
    heq "cli/tests/app_server.rs" "codex_command" 14 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    heq "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Let_equals, "mut daemon", "path-call:new+try", 0);
       (Let_equals, "standalone", "chain:daemon", 0);
       (Let_equals, "package", "if", 0);
       (Assignment_equals, "daemon.codex", "chain:package", 0);
       (Let_equals, "target", "macro:format", 0);
       (Macro_cfg_equals, "target_os", "cfg!:macos", 0);
       (Macro_cfg_equals, "target_env", "cfg!:gnu", 0);
       (Let_equals, "cli_selection", "chain:standalone+try", 0);
       (Let_equals, "state", "chain:daemon", 0);
       (Let_equals, "cli_before", "chain:daemon+try", 0);
       (Let_equals, "result", "chain:daemon+try", 0);
       (Let_equals, "output", "path-call:from_slice+try", 0);
       (Let_equals, "dedicated", "chain:daemon+try", 0);
       (Let_equals, "(initial_root, initial_pid_file)", "match", 0);
       (Let_equals, "legacy_updater", "match+try", 0);
       (Let_equals, "initial_current", "chain:initial_root", 1);
       (Let_equals, "current", "chain:dedicated", 1);
       (Let_equals, "original", "chain:initial_current+try", 1);
       (Let_equals, "original_pid", "chain:daemon+try", 1);
       (Let_equals, "settings_before", "path-call:read+try", 1);
       (Let_equals, "refused", "chain:daemon+try", 1);
       (Let_equals, "invalid", "chain:daemon+try", 1);
       (Let_equals, "replaced", "chain:daemon+try", 1);
       (Let_equals, "output", "path-call:from_slice+try", 1);
       (Condition_let_equals, "Some(pid)", "if_let:name:legacy_updater", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    heq "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Let_equals, "home", "path-call:new+try", 0);
       (Let_equals, "codex", "path-call:cargo_bin+try", 0);
       (Let_equals, "codex_source", "path-call:canonicalize+try", 0);
       (Let_equals, "target", "if", 0);
       (Macro_cfg_equals, "target_os", "cfg!:macos", 0);
       (Let_equals, "standalone", "chain:home", 0);
       (Let_equals, "release_name", "macro:format", 0);
       (Let_equals, "managed", "chain:standalone", 0);
       (Attribute_cfg_equals, "target_os", "cfg-all:macos", 0);
       (Attribute_cfg_equals, "target_arch", "cfg-all:x86_64", 0);
       (Attribute_cfg_equals, "target_os", "cfg-not-all:macos", 0);
       (Attribute_cfg_equals, "target_arch", "cfg-not-all:x86_64", 0);
       (Let_equals, "state", "chain:home", 0)];
    heq "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Let_equals, "mut command", "path-call:new", 0)];
    heq "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Let_equals, "output", "chain:self+try", 0)];
    heq "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Let_equals, "record", "path-call:read+try", 0)];
    heq "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Condition_let_equals, "Some(mut child)", "if_let:chain:self", 0);
       (Let_equals, "_", "chain:child", 1); (Let_equals, "_", "chain:child", 1);
       (Let_equals, "_", "chain:self", 0);
       (Condition_let_equals, "Ok(pid)", "if_let:chain:self", 0);
       (Let_equals, "_", "call:signal", 1)];
    heq "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Let_equals, "raw_pid", "path-call:try_from+try", 0)];
    heq "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Let_equals, "deadline", "path-call:now", 0);
       (Let_equals, "output", "path-call:new+try", 1);
       (Let_equals, "state", "path-call:from_utf8_lossy", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    heq "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Let_equals, "_", "chain:self", 0)];

    (* cli/tests/cloud_config.rs *)
    heq "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Let_equals, "server", "path-call:start+await", 0);
       (Let_equals, "chatgpt_base_url", "macro:format", 0);
       (Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "user_config", "macro:format", 0);
       (Let_equals, "bootstrap_config", "call:load_config_toml_with_layer_stack+await+try", 0);
       (Let_equals, "mcp_url", "macro:format", 0)];
    heq "cli/tests/cloud_config.rs" "new" 105 true
      [(Let_else_equals, "Some(fixture)", "path-call:for_backend+await+try", 0);
       (Let_equals, "mcp_url", "ref", 0);
       (Let_equals, "managed_config", "macro:format", 0)];
    heq "cli/tests/cloud_config.rs" "command" 142 false
      [(Let_equals, "mut command", "path-call:new+try", 0)];
    heq "cli/tests/cloud_config.rs" "output" 160 true
      [(Let_equals, "output", "chain:self+await+try", 0)];
    heq "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    heq "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Let_equals, "layer", "closure", 0)];
    heq "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Let_equals, "output", "chain:command+await+try", 0)];
    heq "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Let_equals, "fixture", "path-call:for_backend+await+try", 0);
       (Let_equals, "server", "ref", 0);
       (Condition_let_equals, "Some((config, requirements))", "if_let:name:bundle", 0);
       (Let_equals, "mut command", "chain:fixture+try", 0);
       (Let_equals, "output", "call:timeout+await+try", 0);
       (Let_equals, "stderr", "path-call:from_utf8_lossy", 0);
       (Let_equals, "requests", "chain:server+await+try", 0);
       (Let_equals, "paths", "chain:requests", 0)];

    (* cli/tests/common/remote_exec.rs *)
    heq "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Let_equals, "model", "path-call:start_mock_server+await", 0);
       (Let_equals, "requests", "path-call:given+await+try", 0);
       (Let_equals, "server", "path-call:builder+await+try", 0);
       (Let_equals, "socket_path", "path-call:app_server_control_socket_path+try", 0);
       (Let_equals, "endpoint", "macro:format", 0);
       (Let_equals, "app", "path-call:connect+await+try", 0);
       (Let_equals, "started", "chain:app+await+try", 0)];
    heq "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Let_equals, "mut command", "path-call:new", 0)];

    (* cli/tests/daemon_startup.rs *)
    heq "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Let_equals, "proc", "path-call:from", 0);
       (Let_equals, "environment", "path-call:read+try", 0);
       (Let_equals, "expected", "macro:format", 1)];
    heq "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Const_equals, "MODEL_LABEL", "string", 0);
       (Let_equals, "elevated", "path-call:is_elevated+try", 0);
       (Let_equals, "elevated", "bool", 0);
       (Let_equals, "elevated_launch", "chain:command", 0);
       (Let_equals, "custom_oss", "chain:command", 0);
       (Let_equals, "codex", "path-call:cargo_bin+try", 0);
       (Let_equals, "workspace", "path-call:tempdir+try", 0);
       (Let_equals, "workspace_path", "chain:workspace+try", 0);
       (Let_equals, "home", "path-call:new+try", 0);
       (Let_equals, "home", "path-call:tempdir+try", 0);
       (Attribute_cfg_equals, "target_os", "cfg-all:macos", 0);
       (Attribute_cfg_equals, "target_arch", "cfg-all:x86_64", 0);
       (Let_equals, "mismatch", "chain:command", 0);
       (Let_equals, "bedrock_onboarding", "macro:matches", 0);
       (Let_equals, "trust_restart", "macro:matches", 0);
       (Let_equals, "model", "if+await+try", 0);
       (Condition_let_equals, "Some(model)", "if_let:ref", 0);
       (Let_equals, "persisted", "name:command", 0);
       (Let_equals, "disabling", "macro:matches", 0);
       (Let_equals, "restart", "name:command", 0);
       (Let_equals, "mut env", "path-call:vars", 0);
       (Let_equals, "user_home", "path-call:tempdir+try", 0);
       (Let_equals, "path", "chain:env", 1);
       (Assignment_equals, "*path", "macro:format", 1);
       (Let_equals, "token", "string", 0);
       (Let_equals, "mut args", "macro:vec", 0);
       (Let_equals, "mut steps", "path-call:new", 0);
       (Let_equals, "managed", "chain:home", 1);
       (Let_equals, "pid_file", "chain:home", 0);
       (Let_equals, "result", "async+await+try", 0);
       (Let_equals, "mut existing_daemon", "if+try", 1);
       (Let_equals, "started", "path-call:new+try", 2);
       (Let_equals, "expected", "if+try", 1);
       (Let_equals, "sqlite", "path-call:new_for_testing+try", 3);
       (Let_equals, "missing_id", "string", 2);
       (Condition_let_equals, "Some(action)", "if_let:chain:command", 2);
       (Let_equals, "input", "match", 2);
       (Let_equals, "thread_id", "string", 3);
       (Let_equals, "sessions", "chain:home", 3);
       (Let_equals, "metadata", "macro:json", 3);
       (Let_equals, "message", "macro:json", 3);
       (Let_equals, "program", "if+try", 1);
       (Assignment_equals, "args", "macro:vec", 2);
       (Let_equals, "spawned", "path-call:spawn_pty_process+await+try", 1);
       (Let_equals, "exit", "chain:spawned", 1);
       (Let_equals, "session", "chain:spawned", 1);
       (Let_equals, "writer", "chain:session", 1);
       (Let_equals, "mut stdout", "chain:spawned", 1);
       (Let_equals, "mut output", "path-call:new", 1);
       (Let_equals, "mut initial_agents_screen", "path-call:new", 1);
       (Let_equals, "mut screen", "path-call:new", 1);
       (Let_equals, "mut queries", "macro:vec", 1);
       (Let_equals, "timeout", "path-call:from_secs", 1);
       (Let_equals, "result", "path-call:timeout+await+try", 1);
       (Let_equals, "bytes", "macro:select+await+try", 3);
       (Select_arm_equals, "bytes", "chain:stdout", 4);
       (Select_arm_equals, "()", "path-call:sleep+guard", 4);
       (Let_else_equals, "Some(bytes)", "name:bytes", 3);
       (Assignment_equals, "*query", "string", 5);
       (Let_equals, "text", "chain:screen", 3);
       (Condition_let_equals, "Some((ready, input))", "if_let:chain:steps", 3);
       (Assignment_equals, "initial_agents_screen", "chain:screen", 5);
       (Assignment_equals, "existing_daemon", "call:Some", 6);
       (Assignment_equals, "existing_daemon", "call:Some", 5);
       (Let_equals, "settings", "path-call:from_slice+try", 5);
       (Let_equals, "restarted", "path-call:new+await+try", 5);
       (Let_equals, "hint", "string", 5);
       (Let_equals, "config", "path-call:read_to_string+try", 5);
       (Let_equals, "transition", "macro:format", 5);
       (Let_equals, "transition", "chain:transition", 5);
       (Let_equals, "snapshot", "macro:find_resource+try", 5);
       (Let_equals, "previous_pid", "chain:existing_daemon+try", 5);
       (Let_equals, "settings", "path-call:from_slice+try", 7);
       (Let_equals, "flag", "if", 7); (Let_equals, "status", "chain:screen", 5);
       (Let_else_equals, "Some(id)", "chain:status", 5);
       (Let_equals, "executable", "chain:codex+try", 5);
       (Let_equals, "argv", "array", 5);
       (Let_equals, "cwd", "chain:STANDARD+try", 5);
       (Let_equals, "restore", "macro:format", 5);
       (Condition_let_equals, "Some((_, tail))", "if_let:chain:output", 7);
       (Condition_let_equals, "Some((frame, _))", "let_chain:chain:tail", 7);
       (Let_equals, "(body, mac)", "chain:frame+try", 8);
       (Let_equals, "digest", "path-call:digest", 8);
       (Let_equals, "(owner, time)", "chain:body+try", 8);
       (Let_equals, "pid", "chain:owner+try", 8);
       (Attribute_cfg_equals, "target_os", "cfg:linux", 8);
       (Let_equals, "(time, actual)", "chain:time+try", 8);
       (Let_equals, "bytes", "chain:stdout+await+try", 7);
       (Let_equals, "previous_pid", "chain:existing_daemon+try", 5);
       (Condition_let_equals, "Some(existing_daemon)", "if_let:ref", 4);
       (Let_equals, "contents", "chain:screen", 6);
       (Let_equals, "warning", "chain:contents+try", 6);
       (Let_equals, "status", "path-call:timeout+await+try", 2);
       (Condition_let_equals, "Ok((session, Ok(Ok(()))))", "let_chain:ref", 0);
       (Let_equals, "stopped", "path-call:new+try", 0);
       (Let_equals, "(session, result)", "name:result+try", 0);
       (Condition_let_equals, "Some(model)", "if_let:ref", 0);
       (Let_equals, "requests", "path-call:received_responses_requests+await", 1);
       (Let_else_equals, "[before, after]", "chain:requests", 1);
       (Let_equals, "mode", "path-call:default+await+try", 1);
       (Let_equals, "expected", "match", 1);
       (Let_equals, "body", "chain:request", 2);
       (Let_equals, "search", "index:body+try", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    heq "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/debug_models.rs *)
    heq "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    heq "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Let_equals, "server", "path-call:start+await", 0);
       (Let_equals, "home", "path-call:new+try", 0)];
    heq "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Let_equals, "mut command", "path-call:new+try", 0)];
    heq "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Let_equals, "output", "path-call:new+try", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    heq "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Let_equals, "root", "path-call:new+try", 0);
       (Let_equals, "home", "chain:root", 0);
       (Let_equals, "program", "chain:root", 0);
       (Let_equals, "source", "path-call:cargo_bin+try", 0);
       (Attribute_cfg_equals, "target_os", "cfg-all:macos", 0);
       (Attribute_cfg_equals, "target_arch", "cfg-all:x86_64", 0);
       (Attribute_cfg_equals, "target_os", "cfg-not-all:macos", 0);
       (Attribute_cfg_equals, "target_arch", "cfg-not-all:x86_64", 0);
       (Let_equals, "workspace", "chain:root", 0);
       (Let_equals, "bin", "chain:workspace", 0);
       (Let_equals, "marker", "chain:root", 0);
       (Let_equals, "executable", "chain:bin", 2);
       (Let_equals, "path", "path-call:join_paths+try", 0)];
    heq "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Let_equals, "mut command", "path-call:new", 0)];

    (* cli/tests/exec_server.rs *)
    heq "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];
    heq "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Let_equals, "home", "path-call:new+try", 0);
       (Let_equals, "config_server", "path-call:start+await", 0);
       (Let_equals, "auth_path", "chain:home", 0);
       (Let_equals, "auth_server", "path-call:start+await", 0);
       (Let_equals, "account", "match", 1);
       (Let_equals, "response", "path-call:new", 1);
       (Let_equals, "response", "if", 1);
       (Let_equals, "expected_registry_requests", "match", 0);
       (Let_equals, "second_bearer", "if", 0);
       (Let_equals, "registry", "path-call:start+await", 0);
       (Let_equals, "registration_path", "string", 0);
       (Let_equals, "(credential_change_tx, mut credential_change_rx)", "path-call:unbounded_channel", 0);
       (Let_equals, "result", "match", 1);
       (Let_equals, "_", "chain:credential_change_tx", 1);
       (Let_equals, "mut command", "path-call:new+try", 0);
       (Let_equals, "result", "path-call:timeout+await", 0);
       (Let_equals, "output", "name:result+try", 0);
       (Let_equals, "credential_update", "chain:credential_change_rx", 0)];
    heq "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Let_equals, "(socket, _)", "path-call:timeout+await+try", 0)];
    heq "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Let_equals, "requests", "chain:registry+await+try", 0);
       (Let_equals, "request", "chain:requests+try", 0);
       (Let_equals, "body", "path-call:from_slice+try", 0)];
    heq "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Select_arm_equals, "message", "chain:environment", 2);
       (Let_else_equals, "Some(message)", "name:message", 3);
       (Select_arm_equals, "message", "chain:harness", 2);
       (Let_else_equals, "Some(message)", "name:message", 3)];
    heq "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Let_equals, "mut encoded", "path-call:to_vec+try", 0)];
    heq "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Let_equals, "mut line", "path-call:new", 1);
       (Let_equals, "message", "path-call:from_str+try", 1)];
    heq "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Let_equals, "found", "chain:payloads+try", 0);
       (Let_equals, "actual_attributes", "index:point", 1);
       (Let_equals, "attributes_match", "chain:actual_attributes", 1);
       (Let_equals, "actual_value", "index:point+try", 1)];

    (* cli/tests/features.rs *)
    heq "cli/tests/features.rs" "codex_command" 22 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/login.rs *)
    heq "cli/tests/login.rs" "codex_command" 33 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];
    heq "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Let_equals, "mut command", "call:codex_command+try", 0)];
    heq "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    heq "cli/tests/login.rs" "read_auth_json" 59 false
      [(Let_equals, "auth_json", "path-call:read_to_string+try", 0)];

    (* cli/tests/marketplace_add.rs *)
    heq "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];
    heq "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    heq "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];
    heq "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    heq "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Let_equals, "root", "call:marketplace_install_root", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    heq "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    heq "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/mcp_list.rs *)
    heq "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];
    heq "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Let_equals, "mut servers", "call:load_global_mcp_servers+await+try", 0)];

    (* cli/tests/mcp_login.rs *)
    heq "cli/tests/mcp_login.rs" "new" 41 true
      [];
    heq "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Let_equals, "server", "path-call:start+await", 0);
       (Let_equals, "home", "path-call:new+try", 0);
       (Let_equals, "issuer", "macro:format", 0);
       (Let_equals, "saved_client_secret", "chain:client_secret", 0);
       (Let_equals, "saved_scopes", "if", 0);
       (Let_equals, "fixture", "struct:Self", 0)];
    heq "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Let_equals, "body", "path-call:parse", 1)];
    heq "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Let_equals, "mut challenge", "macro:format", 0);
       (Condition_let_equals, "Some(scope)", "if_let:name:challenge_scope", 0)];
    heq "cli/tests/mcp_login.rs" "start" 136 true
      [(Let_equals, "mut child", "path-call:new+try", 0);
       (Let_equals, "mut stdout", "path-call:new+try", 0);
       (Let_equals, "mut transcript", "path-call:new", 0);
       (Let_equals, "authorization_url", "match+await", 0);
       (Let_equals, "mut stderr", "path-call:new", 2);
       (Condition_let_equals, "Some(stderr_pipe)", "if_let:chain:child", 2);
       (Let_equals, "_", "call:timeout+await", 3)];
    heq "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Let_equals, "mut line", "path-call:new", 2)];
    heq "cli/tests/mcp_login.rs" "callback" 201 false
      [(Let_equals, "params", "chain:self", 0);
       (Let_equals, "mut callback", "path-call:parse+try", 0)];
    heq "cli/tests/mcp_login.rs" "finish" 212 true
      [(Let_equals, "(mut output, _)", "call:timeout+await+try", 0);
       (Assignment_equals, "output.stdout", "chain:self", 0)];
    heq "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Let_equals, "mut login", "chain:fixture+await+try", 0);
       (Let_equals, "authorization_url", "chain:login", 0);
       (Let_equals, "params", "chain:login", 0);
       (Let_equals, "callback", "chain:login+try", 0);
       (Let_equals, "output", "chain:login+await+try", 0);
       (Let_equals, "stdout", "path-call:from_utf8+try", 0);
       (Let_equals, "stderr", "path-call:from_utf8+try", 0);
       (Condition_let_equals, "Some(client_secret)", "if_let:name:client_secret", 0);
       (Let_equals, "requests", "chain:fixture+await+try", 0);
       (Let_equals, "tokens", "chain:requests", 0);
       (Let_equals, "mut exchange", "path-call:parse", 0);
       (Let_equals, "verifier", "chain:exchange+try", 0);
       (Let_equals, "mut expected_exchange", "path-call:from", 0);
       (Condition_let_equals, "Some(client_secret)", "if_let:name:client_secret", 0);
       (Let_equals, "credentials", "path-call:from_slice+try", 0)];

    (* cli/tests/plugin_cli.rs *)
    heq "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Format_arg_equals, "width", "chain:MARKETPLACE_HEADER", 0)];
    heq "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];
    heq "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Let_equals, "mut cmd", "call:codex_command+try", 0)];
    heq "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    heq "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    heq "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    heq "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    heq "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    heq "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "source", "path-call:new+try", 0);
       (Let_equals, "source_path", "chain:source", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "source", "path-call:new+try", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "source", "path-call:new+try", 0);
       (Let_equals, "source_path", "chain:source", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "source", "path-call:new+try", 0);
       (Let_equals, "source_path", "chain:source", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "source", "path-call:new+try", 0);
       (Let_equals, "source_path", "chain:source", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Let_equals, "(codex_home, source)", "call:setup_local_marketplace+try", 0);
       (Let_equals, "bundled_root", "chain:codex_home", 0);
       (Let_equals, "bundled_source", "chain:bundled_root", 0);
       (Let_equals, "cache_home", "path-call:new+try", 0);
       (Let_equals, "runtime_root", "chain:cache_home", 0);
       (Let_equals, "runtime_source", "chain:runtime_root", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "custom_root", "chain:codex_home", 0);
       (Let_equals, "custom_source", "chain:custom_root", 0)];
    heq "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Let_equals, "config_path", "chain:codex_home", 0);
       (Let_equals, "plugin_header", "macro:format", 0);
       (Let_equals, "config", "path-call:read_to_string+try", 0);
       (Let_equals, "mut rewritten", "path-call:new", 0);
       (Let_equals, "mut skipping", "bool", 0);
       (Assignment_equals, "skipping", "bool", 2);
       (Assignment_equals, "skipping", "bool", 2)];
    heq "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Let_equals, "codex_home", "path-call:new+try", 0)];
    heq "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Let_equals, "codex_home", "path-call:new+try", 0)];
    heq "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    heq "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    heq "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Let_equals, "(codex_home, source)", "call:setup_local_marketplace+try", 0);
       (Let_equals, "plugins", "paren", 0);
       (Let_equals, "complete", "call:codex_command+try", 0);
       (Let_equals, "mut child", "path-call:new+try", 0);
       (Let_equals, "mut stdout", "chain:child+try", 0);
       (Let_equals, "mut prefix", "array", 0);
       (Let_equals, "output", "chain:child+await+try", 0)];
    heq "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Let_equals, "mut archive", "path-call:new", 0);
       (Let_equals, "mut header", "path-call:new_gnu", 1)];
    heq "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Let_equals, "home", "path-call:new+try", 0);
       (Let_equals, "server", "path-call:start+await", 0);
       (Let_equals, "plugin", "macro:json", 0)];
    heq "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Let_equals, "source", "call:canonicalize_existing_preserving_symlinks+try", 0);
       (Let_equals, "mut manifest", "macro:json", 0);
       (Assignment_equals, "manifest[string]", "macro:json", 0)];
    heq "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    heq "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Let_equals, "output", "chain:self+await+try", 0)];
    heq "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    heq "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Attribute_cfg_equals, "target_os", "cfg:macos", 0);
       (Let_equals, "home", "path-call:tempdir_in+try", 0);
       (Attribute_cfg_equals, "target_os", "cfg-not:macos", 0);
       (Let_equals, "home", "path-call:new+try", 0)];
    heq "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Let_equals, "mut websocket", "call:accept_async+await+try", 0);
       (Let_equals, "initialize", "chain:websocket+await+try", 0);
       (Let_equals, "initialize", "path-call:from_str+try", 0);
       (Let_equals, "initialized_response", "macro:json", 0);
       (Let_equals, "initialized", "chain:websocket+await+try", 0);
       (Let_equals, "initialized", "path-call:from_str+try", 0);
       (Let_equals, "request", "chain:websocket+await+try", 0);
       (Let_equals, "request", "path-call:from_str+try", 0);
       (Let_equals, "result", "match", 0);
       (Let_equals, "rpc", "chain:websocket+await+try", 2);
       (Let_equals, "rpc", "path-call:from_str+try", 2);
       (Assignment_equals, "reply[string]", "index:rpc", 2)];
    heq "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "listener", "path-call:bind+await+try", 0);
       (Let_equals, "endpoint", "macro:format+try", 0);
       (Let_equals, "remote_first", "macro:matches", 0);
       (Let_equals, "resume", "macro:matches", 0);
       (Let_equals, "server_home", "chain:codex_home", 0);
       (Let_equals, "server", "path-call:spawn+await+try", 0);
       (Let_equals, "(stream, _)", "chain:listener+await+try", 1);
       (Let_equals, "remote_args", "if", 0);
       (Let_equals, "output", "path-call:new+await+try", 0);
       (Let_equals, "request", "path-call:timeout+await+try", 0)];
    heq "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    heq "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Let_equals, "codex_home", "call:socket_test_home+try", 0);
       (Let_equals, "sqlite", "path-call:new_for_testing+try", 0);
       (Let_equals, "socket_path", "path-call:app_server_control_socket_path+try", 0);
       (Let_equals, "listener", "path-call:bind+try", 0);
       (Let_equals, "server", "path-call:spawn+await", 0);
       (Condition_let_equals, "Ok((stream, _))", "while_let:chain:listener+await", 1);
       (Let_equals, "mut command", "path-call:new+try", 0);
       (Let_equals, "output", "chain:command+await+try", 0)];

    (* cli/tests/rollout_trace.rs *)
    heq "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Let_equals, "reduced", "path-call:new+await+try", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    heq "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Let_equals, "codex", "call:cargo_bin+try", 0);
       (Let_else_equals, "Some((home, output))", "call:run_cloud_sandbox_command+await+try", 0)];
    heq "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Let_equals, "server", "path-call:start+await", 0);
       (Let_equals, "chatgpt_base_url", "macro:format", 0);
       (Let_equals, "codex_home", "path-call:new+try", 0);
       (Let_equals, "bootstrap_config", "call:load_config_toml_with_layer_stack+await+try", 0);
       (Let_equals, "chatgpt_base_url_override", "macro:format", 0);
       (Let_equals, "mut cli", "path-call:new", 0);
       (Let_equals, "output", "chain:cli+try", 0);
       (Let_equals, "cloud_bundle_request_paths", "chain:server+await+try", 0);
       (Let_equals, "stderr", "path-call:from_utf8_lossy", 0);
       (Let_equals, "nested_sandbox_unavailable", "paren", 0);
       (Macro_cfg_equals, "target_os", "cfg!:macos", 0);
       (Macro_cfg_equals, "target_os", "cfg!:linux", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    heq "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Attribute_cfg_equals, "target_os", "cfg:linux", 0);
       (Attribute_cfg_equals, "target_os", "cfg:macos", 0);
       (Let_equals, "control", "path-call:new+try", 1)];

    (* cli/tests/sandbox_tty.rs *)
    heq "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Let_equals, "SpawnedProcess { session, mut stdout_rx, exit_rx, .. }", "call:spawn_pty_process+await+try", 0);
       (Let_equals, "mut output", "path-call:new", 0);
       (Let_equals, "mut sent_input", "bool", 0);
       (Let_equals, "code", "path-call:timeout+await+try", 0);
       (Condition_let_equals, "Some(bytes)", "while_let:chain:stdout_rx+await", 1);
       (Assignment_equals, "sent_input", "bool", 3);
       (Let_equals, "output", "path-call:from_utf8_lossy", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    heq "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Let_equals, "probe", "path-call:new+try", 0)];
    heq "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Let_equals, "home", "path-call:new+try", 0);
       (Let_equals, "probe", "path-call:new+try", 0);
       (Let_equals, "stderr", "path-call:from_utf8_lossy", 0)];
    heq "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    heq "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Let_equals, "mut child", "call:spawn_launcher+try", 0);
       (Let_equals, "input", "chain:child+try", 0);
       (Let_equals, "mut output", "path-call:new+try", 0)];
    heq "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Let_equals, "line", "call:timeout+await+try", 0);
       (Let_equals, "event", "path-call:from_str+try", 0)];
    heq "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    heq "cli/tests/update.rs" "codex_command" 6 false
      [(Let_equals, "mut cmd", "path-call:new+try", 0)];

    (* cli/tests/worktree.rs *)
    heq "cli/tests/worktree.rs" "git" 20 false
      [(Let_equals, "output", "path-call:new+try", 0)];
    heq "cli/tests/worktree.rs" "feed" 44 false
      [(Let_equals, "mut replies", "path-call:new", 0)];
    heq "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Let_equals, "spawned", "path-call:spawn_pty_process+await+try", 0);
       (Let_equals, "mut stdout", "chain:spawned", 0);
       (Let_equals, "mut exit", "chain:spawned", 0);
       (Let_equals, "mut output", "path-call:new", 0);
       (Let_equals, "mut queries", "path-call:default", 0);
       (Let_equals, "result", "path-call:timeout+await+try", 0);
       (Select_arm_equals, "status", "mut-ref+guard", 3);
       (Select_arm_equals, "bytes", "chain:stdout", 3);
       (Let_else_equals, "Some(bytes)", "name:bytes", 4);
       (Let_equals, "replies", "chain:queries", 4);
       (Let_equals, "_", "macro:writeln", 1)];
    heq "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Let_equals, "root", "path-call:new+try", 0);
       (Let_equals, "root", "path-call:new+try", 0);
       (Let_equals, "root", "path-call:from_absolute_path+try", 0);
       (Let_equals, "home", "chain:root", 0);
       (Let_equals, "source", "chain:root", 0);
       (Let_equals, "launcher", "chain:root", 0);
       (Let_equals, "server", "path-call:start+await", 0);
       (Let_equals, "program", "path-call:cargo_bin+try", 0);
       (Attribute_cfg_equals, "target_os", "cfg-all:macos", 0);
       (Attribute_cfg_equals, "target_arch", "cfg-all:x86_64", 0);
       (Let_equals, "mut env", "path-call:vars", 0);
       (Let_equals, "_daemon", "if+try", 0);
       (Let_equals, "bin", "chain:home", 1);
       (Let_equals, "managed", "chain:bin", 1);
       (Let_equals, "mut daemon_stop", "path-call:new", 1);
       (Let_equals, "worktree_args", "macro:vec", 0);
       (Let_equals, "requested_search", "path-call:default+await+try", 0);
       (Let_equals, "mut owner", "name:None", 0);
       (Let_equals, "mut previous", "path-call:new", 0);
       (Let_equals, "prompt", "string", 0);
       (Let_equals, "(metric_tx, mut metric_rx)", "path-call:unbounded_channel", 1);
       (Let_equals, "_", "chain:metric_tx", 2);
       (Let_equals, "(tx, mut rx)", "path-call:unbounded_channel", 1);
       (Let_equals, "response", "path-call:create_final_assistant_message_sse_response+try", 1);
       (Let_equals, "observed_source", "chain:source", 1);
       (Let_equals, "observed_pool", "chain:home", 1);
       (Let_equals, "observed_previous", "chain:previous", 1);
       (Let_equals, "observed", "paren+try", 2);
       (Let_equals, "checkouts", "call:git+try", 3);
       (Let_equals, "checkout", "chain:checkouts+try", 3);
       (Let_equals, "metadata", "call:git+try", 3);
       (Let_equals, "metadata", "path-call:from_slice+try", 3);
       (Let_equals, "_", "chain:tx", 2);
       (Let_equals, "mut args", "chain:worktree_args", 1);
       (Let_equals, "live_search", "chain:previous", 1);
       (Let_equals, "storage", "path-call:tempdir+try", 3);
       (Let_equals, "sqlite", "path-call:new_for_testing+try", 3);
       (Let_equals, "mut fork", "chain:worktree_args", 3);
       (Let_equals, "mut isolated", "chain:env", 3);
       (Let_equals, "output", "call:rejected_start+await+try", 3);
       (Let_equals, "mut untrusted_args", "chain:args", 2);
       (Let_equals, "mut client_env", "chain:env", 1);
       (Let_equals, "client_home", "chain:root", 1);
       (Let_equals, "client_db", "path-call:new_for_testing+try", 1);
       (Let_equals, "spawned", "path-call:spawn_pty_process+await+try", 1);
       (Let_equals, "session", "chain:spawned", 1);
       (Let_equals, "mut stdout", "chain:spawned", 1);
       (Let_equals, "mut output", "path-call:new", 1);
       (Let_equals, "mut queries", "path-call:default", 1);
       (Let_equals, "observed", "path-call:timeout+await+try", 1);
       (Select_arm_equals, "body", "chain:rx", 4);
       (Let_equals, "(body, checkout, metadata)", "chain:body+try", 5);
       (Let_equals, "body", "path-call:from_slice+try", 5);
       (Let_equals, "is_user_turn", "index:body", 5);
       (Select_arm_equals, "bytes", "chain:stdout", 4);
       (Let_equals, "bytes", "chain:bytes+try", 5);
       (Let_equals, "text", "path-call:from_utf8_lossy", 5);
       (Let_equals, "replies", "chain:queries", 5);
       (Let_equals, "exit", "path-call:timeout+await+try", 2);
       (Let_equals, "renamed", "if+await+try", 1);
       (Condition_let_equals, "Ok(Ok((_, _, metadata)))", "let_chain:ref", 1);
       (Let_equals, "thread_id", "path-call:from_string+try", 3);
       (Select_arm_equals, "bytes", "chain:stdout", 5);
       (Let_equals, "bytes", "chain:bytes+try", 6);
       (Let_equals, "replies", "chain:queries", 6);
       (Select_arm_equals, "_", "path-call:sleep", 5);
       (Let_equals, "bytes", "chain:stdout+await+try", 4);
       (Let_equals, "replies", "chain:queries", 4);
       (Let_equals, "started", "path-call:now", 3);
       (Let_equals, "wait", "if+try", 3);
       (Select_arm_equals, "body", "chain:metric_rx", 6);
       (Let_equals, "payload", "path-call:from_slice+try", 7);
       (Let_equals, "found", "index:payload", 7);
       (Select_arm_equals, "bytes", "chain:stdout", 6);
       (Let_equals, "bytes", "chain:bytes+try", 7);
       (Let_equals, "replies", "chain:queries", 7);
       (Let_equals, "startup_result", "chain:observed", 1);
       (Let_equals, "_", "macro:writeln", 2);
       (Let_equals, "bytes", "chain:stdout+await+try", 6);
       (Let_equals, "exit", "path-call:timeout+await+try", 1);
       (Let_equals, "_", "path-call:timeout+await", 1);
       (Condition_let_equals, "Some(bytes)", "while_let:chain:stdout+await", 2);
       (Let_equals, "elevated_handoff", "macro:cfg", 1);
       (Let_equals, "metrics", "chain:server+await+try", 1);
       (Let_equals, "exported", "chain:metrics", 2);
       (Let_equals, "update", "chain:exported+try", 3);
       (Let_equals, "update_point", "ref", 3);
       (Let_equals, "point", "chain:exported+try", 2);
       (Let_equals, "tags", "index:point+try", 2);
       (Let_equals, "mut expected_tags", "path-call:from", 2);
       (Let_equals, "observations", "chain:exported", 2);
       (Let_equals, "observation_tags", "index:observation+try", 3);
       (Let_equals, "reason", "index:observation_tags", 3);
       (Let_equals, "mut expected", "chain:expected_tags", 3);
       (Let_equals, "(body, checkout, metadata)", "chain:observed+try", 1);
       (Let_equals, "next_owner", "index:metadata+try", 1);
       (Let_equals, "context", "index:body+try", 1);
       (Let_equals, "expected", "macro:format", 2);
       (Let_equals, "search", "index:body+try", 1);
       (Let_equals, "mode", "if", 1); (Let_equals, "expected", "match", 1);
       (Let_equals, "sqlite", "path-call:new_for_testing+try", 2);
       (Let_equals, "db", "chain:sqlite+await+try", 2);
       (Let_equals, "home_config", "chain:home", 2);
       (Let_equals, "launcher_config", "path-call:read_to_string+try", 2);
       (Let_equals, "cache", "chain:home", 2);
       (Let_equals, "request_count", "chain:server+await+try", 2);
       (Let_equals, "before", "call:git+try", 2);
       (Let_equals, "count", "chain:server+await+try", 2);
       (Let_equals, "output", "call:rejected_start+await+try", 2);
       (Let_equals, "requests", "chain:server+await+try", 2);
       (Let_equals, "paths", "chain:requests", 2);
       (Let_equals, "after", "call:git+try", 2);
       (Let_equals, "retained", "chain:after+try", 2);
       (Let_equals, "metadata", "call:git+try", 2);
       (Assignment_equals, "owner", "call:Some", 1);
       (Let_equals, "before", "call:git+try", 0);
       (Let_equals, "output", "call:rejected_start+await+try", 0);
       (Let_equals, "after", "call:git+try", 0);
       (Let_equals, "retained", "chain:after+try", 0)];
    heq "cli/tests/worktree.rs" "drop" 279 false
      [(Let_equals, "_", "chain:self", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    heq "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    heq "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Let_equals, "mut processor", "path-call:new", 0);
       (Let_equals, "_", "chain:processor", 0);
       (Let_equals, "completed", "chain:processor", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    heq "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Let_equals, "test", "call:test_codex_exec", 0);
       (Let_equals, "server", "path-call:start_mock_server+await", 0);
       (Let_equals, "body", "path-call:sse", 0);
       (Let_equals, "mock", "path-call:mount_sse_once+await", 0);
       (Let_equals, "mut cmd", "chain:test", 0);
       (Let_equals, "output", "chain:cmd+try", 0)];
    heq "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Let_equals, "(stderr, _)", "call:run_exec_with_config+await+try", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    heq "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    heq "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    heq "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Let_equals, "test", "call:test_codex_exec", 0);
       (Let_equals, "server", "path-call:start_mock_server+await", 0);
       (Let_equals, "token", "macro:concat", 0);
       (Let_equals, "catalog", "chain:test", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    heq "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    heq "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Let_equals, "sessions_dir", "chain:home_path", 0)];

    (* exec/tests/suite/resume.rs *)
    heq "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Let_equals, "entry", "match", 1);
       (Let_equals, "path", "chain:entry", 1);
       (Let_else_equals, "Ok(content)", "path-call:read_to_string", 1);
       (Let_equals, "mut lines", "chain:content", 1);
       (Let_else_equals, "Ok(item)", "path-call:from_str", 2);
       (Condition_let_equals, "Some(payload)", "let_chain:chain:item", 2)];
    heq "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Let_equals, "content", "path-call:read_to_string", 0);
       (Let_equals, "mut lines", "chain:content", 0);
       (Let_equals, "meta_line", "chain:lines", 0);
       (Let_equals, "meta", "path-call:from_str", 0)];
    heq "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Let_equals, "content", "path-call:read_to_string", 0);
       (Let_equals, "mut last_count", "number", 0);
       (Let_else_equals, "Ok(item)", "path-call:from_str", 1);
       (Let_else_equals, "Some(payload)", "chain:item", 1);
       (Let_else_equals, "Some(content_items)", "chain:payload", 1);
       (Assignment_equals, "last_count", "chain:content_items", 1)];
    heq "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Let_equals, "response_id", "macro:format", 0);
       (Let_equals, "message_id", "macro:format", 0)];
    heq "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    heq "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Attribute_cfg_equals, "target_os", "cfg:linux", 0);
       (Let_equals, "codex_linux_sandbox_exe", "call:Some+try", 0);
       (Attribute_cfg_equals, "target_os", "cfg:macos", 0);
       (Let_equals, "codex_linux_sandbox_exe", "name:None", 0);
       (Let_equals, "exec_request", "call:build_exec_request+await+try", 0);
       (Let_equals, "command", "chain:exec_request+try", 0);
       (Let_equals, "mut child", "path-call:new", 0);
       (Condition_let_equals, "Some(arg0)", "if_let:chain:command", 0);
       (Let_equals, "native_cwd", "chain:command+try", 0)];
    heq "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Let_equals, "command_cwd", "path-call:current_dir+try", 0);
       (Let_equals, "sandbox_cwd", "chain:command_cwd", 0);
       (Let_equals, "permission_profile", "path-call:read_only", 0)];
    heq "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_equals, "spawn_result", "call:spawn_command_under_sandbox+await", 0);
       (Let_else_equals, "Ok(mut child)", "name:spawn_result", 0)];
    heq "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Let_equals, "mut fds", "array", 1);
       (Let_equals, "r", "path-call:socketpair", 1);
       (Let_equals, "msg", "string", 1);
       (Let_equals, "sent", "path-call:write", 1);
       (Let_equals, "mut buf", "array", 1);
       (Let_equals, "recvd", "path-call:recvfrom", 1);
       (Let_equals, "recvd_slice", "ref", 1);
       (Let_equals, "mut sfds", "array", 1);
       (Let_equals, "sr", "path-call:socketpair", 1);
       (Let_equals, "snt2", "path-call:write", 1);
       (Let_equals, "mut b2", "array", 1);
       (Let_equals, "rcv2", "path-call:recv", 1);
       (Let_equals, "_", "path-call:close", 1);
       (Let_equals, "_", "path-call:close", 1);
       (Let_equals, "_", "path-call:close", 1);
       (Let_equals, "_", "path-call:close", 1)];
    heq "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Let_equals, "exe", "path-call:current_exe+try", 1);
       (Let_equals, "mut cmds", "macro:vec", 1);
       (Let_equals, "mut stdio_policy", "path:RedirectForShellTool", 1);
       (Assignment_equals, "stdio_policy", "path:Inherit", 2);
       (Let_equals, "command_cwd", "path-call:current_dir", 1);
       (Let_equals, "sandbox_cwd", "chain:command_cwd", 1);
       (Let_equals, "mut child", "call:spawn_command_under_sandbox+await+try", 1);
       (Let_equals, "status", "chain:child+await+try", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    heq "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Let_equals, "temp_dir", "path-call:new", 0);
       (Let_equals, "workspace", "chain:temp_dir", 0);
       (Let_equals, "workspace", "path-call:from_absolute_path", 0)];
    heq "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Let_equals, "mut file_system_policy", "path-call:read_only", 0)];
    heq "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    heq "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    heq "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    heq "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Let_equals, "output", "call:run_path_command+await", 0)];
    heq "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    heq "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    heq "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Let_equals, "label", "chain:target", 0);
       (Let_equals, "ready", "chain:workspace", 0);
       (Let_equals, "proceed", "chain:workspace", 0);
       (Let_equals, "script", "macro:format", 0);
       (Let_equals, "mut command", "macro:vec", 0);
       (Let_equals, "child", "call:spawn_command_under_sandbox+await", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    heq "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Let_equals, "cmd", "chain:test", 0);
       (Let_equals, "mut cli", "path-call:new", 0)];
    heq "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Let_equals, "test", "call:test_codex_exec", 0);
       (Let_equals, "server", "path-call:start_mock_server+await", 0);
       (Let_equals, "fifo", "chain:test", 0);
       (Let_equals, "mut ready", "path-call:new+try", 0);
       (Let_equals, "padding", "string-chain", 0);
       (Let_equals, "args", "macro:json", 0);
       (Let_equals, "mut cli", "chain:pipe", 0);
       (Attribute_cfg_equals, "target_os", "cfg:macos", 0);
       (Attribute_cfg_equals, "target_os", "cfg-not:macos", 0);
       (Let_equals, "mut cli", "chain:cli+try", 0);
       (Select_arm_equals, "byte", "chain:ready", 1);
       (Select_arm_equals, "status", "chain:cli", 1);
       (Let_equals, "reader", "match", 0); (Let_equals, "pid", "chain:cli", 0);
       (Let_equals, "deadline", "path-call:now", 0)];

    (* exec/tests/suite/worktree.rs *)
    heq "exec/tests/suite/worktree.rs" "git" 24 false
      [(Let_equals, "output", "path-call:new+try", 0)];
    heq "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Let_equals, "events", "path-call:from_utf8+try", 0)];
  ]

let live_helper_equals_case_count =
  List.length live_helper_equals_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.heq_file c.heq_name c.heq_line)
       live_helper_equals_cases)

let all_entries =
  List.concat_map (fun c -> c.heq_entries)
    live_helper_equals_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.heq_entries)
       live_helper_equals_cases)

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
      + if domain_of_file c.heq_file = domain then
          List.length c.heq_entries
        else 0)
    0 live_helper_equals_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.heq_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.heq_entries)
        else 0)
    0 live_helper_equals_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.heq_file = domain)
       live_helper_equals_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.heq_file = domain
         && c.heq_entries <> [])
       live_helper_equals_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.heq_entries))
         = n)
       live_helper_equals_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.heq_async = async_ then
          List.length c.heq_entries
        else 0)
    0 live_helper_equals_cases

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
              c.heq_entries)))
    0 live_helper_equals_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)



let live_helper_equals_goldens_check () =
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
  let round58_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_colon_surface
           in
           key c.hcol_file c.hcol_name c.hcol_line)
         Codex_cli_live_test_helper_colon_surface
         .live_helper_colon_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-58 rows",
      live_helper_equals_case_count = 141
      && row_keys = registry_keys
      && row_keys = round58_keys );
    ( "row order and async flags agree with round 58, \
       55 async",
      List.length
        (List.filter (fun c -> c.heq_async)
           live_helper_equals_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_colon_surface
             in
             c.heq_file = d.hcol_file
             && c.heq_name = d.hcol_name
             && c.heq_line = d.hcol_line
             && c.heq_async = d.hcol_async)
           live_helper_equals_cases
           Codex_cli_live_test_helper_colon_surface
           .live_helper_colon_cases );
    ( "646 entries in 114 helpers, 27 spelling none",
      List.length all_entries = 646
      && List.length
           (List.filter
              (fun c -> c.heq_entries <> [])
              live_helper_equals_cases)
         = 114 );
    ( "async 452 against sync 194 entries, 47 async \
       and 67 sync helpers carrying",
      entries_of_async true = 452
      && entries_of_async false = 194
      && List.length
           (List.filter
              (fun c -> c.heq_async && c.heq_entries <> [])
              live_helper_equals_cases)
         = 47
      && List.length
           (List.filter
              (fun c ->
                (not c.heq_async) && c.heq_entries <> [])
              live_helper_equals_cases)
         = 67 );
    ( "493 integration, 101 exec, 34 support, 18 \
       doctor entries",
      domain_entries Integration_helper = 493
      && domain_entries Exec_helper = 101
      && domain_entries Support_helper = 34
      && domain_entries Doctor_helper = 18 );
    ( "95/32/5/9 rows, 78/22/5/9 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 78
      && domain_cases_with_entries Exec_helper = 22
      && domain_cases_with_entries Doctor_helper = 5
      && domain_cases_with_entries Support_helper = 9 );
    ( "39 files define helpers, 38 carry entries",
      distinct
        (List.map (fun c -> c.heq_file)
           live_helper_equals_cases)
      = 39
      && distinct
           (List.map (fun c -> c.heq_file)
              (List.filter
                 (fun c -> c.heq_entries <> [])
                 live_helper_equals_cases))
         = 38 );
    ( "max 120 entries in one helper, top two hold \
       224, next 25",
      max_entries None = 120
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.heq_name = "worktree_start_and_fork"
                 || c.heq_name = "daemon_startup"
               then List.length c.heq_entries
               else 0)
           0 live_helper_equals_cases
         = 224
      && List.for_all
           (fun c ->
             c.heq_name <> "packaged_daemon_launch"
             || List.length c.heq_entries = 25)
           live_helper_equals_cases );
    ( "Let_equals 552 in 112: output 23, wildcard 18, \
       mut cmd 15, mut subjects 98",
      kind_count Let_equals = 552
      && kind_cases Let_equals = 112
      && kind_subject_count Let_equals "output" = 23
      && kind_subject_count Let_equals "_" = 18
      && kind_subject_count Let_equals "mut cmd" = 15
      && subject_contains_count "mut " = 105 );
    ( "let right hands path-call:new+try 60, \
       path-call:new 25, macro:format 19 in Let_equals",
      kind_detail_count Let_equals "path-call:new+try"
      = 60
      && kind_detail_count Let_equals "path-call:new"
         = 25
      && kind_detail_count Let_equals "macro:format"
         = 19
      && detail_count "macro:format" = 20
      && kind_detail_count Let_equals "match" = 10
      && kind_detail_count Let_equals "if" = 8 );
    ( "Let_else_equals 14 in 8, Condition_let_equals \
       22 in 12: if_let 15, let_chain 4, while_let 3",
      kind_count Let_else_equals = 14
      && kind_cases Let_else_equals = 8
      && kind_subject_count Let_else_equals
           "[before, after]"
         = 1
      && kind_count Condition_let_equals = 22
      && kind_cases Condition_let_equals = 12
      && kind_detail_contains_count
           Condition_let_equals "if_let:"
         = 15
      && kind_detail_contains_count
           Condition_let_equals "let_chain:"
         = 4
      && kind_detail_contains_count
           Condition_let_equals "while_let:"
         = 3 );
    ( "let family 588 with +try 259, +await 95, both \
       69, round 39 binding layer",
      kind_count Let_equals
      + kind_count Let_else_equals
      + kind_count Condition_let_equals
      = 588
      && List.length
           (List.filter
              (fun (_, _, d, _) -> contains d "+try")
              all_entries)
         = 259
      && List.length
           (List.filter
              (fun (_, _, d, _) -> contains d "+await")
              all_entries)
         = 95
      && List.length
           (List.filter
              (fun (_, _, d, _) ->
                contains d "+await+try")
              all_entries)
         = 69 );
    ( "Select_arm_equals 14 in 5, bytes 5, guarded 2, \
       never depth 0",
      kind_count Select_arm_equals = 14
      && kind_cases Select_arm_equals = 5
      && kind_subject_count Select_arm_equals "bytes"
         = 5
      && kind_detail_contains_count Select_arm_equals
           "+guard"
         = 2
      && List.for_all
           (fun (k, _, _, d) ->
             k <> Select_arm_equals || d >= 1)
           all_entries );
    ( "Assignment_equals 16 in 10: existing_daemon \
       and skipping 2, deref and index pairs",
      kind_count Assignment_equals = 16
      && kind_cases Assignment_equals = 10
      && kind_subject_count Assignment_equals
           "existing_daemon"
         = 2
      && kind_subject_count Assignment_equals
           "skipping"
         = 2
      && kind_subject_count Assignment_equals "*path"
         = 1
      && kind_subject_count Assignment_equals
           "manifest[string]"
         = 1
      && kind_detail_count Assignment_equals
           "call:Some"
         = 3 );
    ( "cfg equals 26: attribute 21, macro 5, \
       target_os 19, target_arch 6",
      kind_count Attribute_cfg_equals = 21
      && kind_cases Attribute_cfg_equals = 8
      && kind_count Macro_cfg_equals = 5
      && kind_cases Macro_cfg_equals = 3
      && subject_count "target_os" = 19
      && subject_count "target_arch" = 6
      && detail_count "cfg!:macos" = 3
      && detail_count "cfg:linux" = 3 );
    ( "Const_equals 1 the MODEL_LABEL, \
       Format_arg_equals 1 the width",
      kind_count Const_equals = 1
      && kind_subject_count Const_equals "MODEL_LABEL"
         = 1
      && kind_detail_count Const_equals "string" = 1
      && kind_count Format_arg_equals = 1
      && kind_subject_count Format_arg_equals "width"
         = 1
      && kind_detail_count Format_arg_equals
           "chain:MARKETPLACE_HEADER"
         = 1 );
    ( "one kind 85 helpers, two 19, three 7, four 1, \
       five 1, seven 1, empty 27",
      cases_with_kind_count 1 = 85
      && cases_with_kind_count 2 = 19
      && cases_with_kind_count 3 = 7
      && cases_with_kind_count 4 = 1
      && cases_with_kind_count 5 = 1
      && cases_with_kind_count 7 = 1
      && cases_with_kind_count 0 = 27 );
    ( "358 distinct subjects, output 23 the mode; 261 \
       distinct details, path-call:new+try 60",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 358
      && subject_count "output" = 23
      && detail_count "path-call:new+try" = 60
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 261 );
    ( "doctor let 14 and attribute-cfg 4 only; exec \
       no macro-cfg; support no select",
      domain_kind_count Doctor_helper Let_equals = 14
      && domain_kind_count Doctor_helper
           Attribute_cfg_equals
         = 4
      && domain_kind_count Exec_helper Macro_cfg_equals
         = 0
      && domain_kind_count Support_helper
           Select_arm_equals
         = 0
      && domain_kind_count Integration_helper
           Let_equals
         = 426 );
    ( "brace depth 0/1/2/3/4/5/6/7/8 as \
       386/121/49/32/9/26/8/9/6",
      depth_count 0 = 386
      && depth_count 1 = 121
      && depth_count 2 = 49
      && depth_count 3 = 32
      && depth_count 4 = 9
      && depth_count 5 = 26
      && depth_count 6 = 8
      && depth_count 7 = 9
      && depth_count 8 = 6 );
  ]
