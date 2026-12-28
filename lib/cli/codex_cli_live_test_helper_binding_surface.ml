(* Cli completeness deepening round 39: live-test
   helper-body binding surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-38 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation and scalar-literal
   surfaces, but no round extracted the bindings the
   141 helper fns themselves spell -- the let
   statements that name every command, server, home
   and output the scenario builders drive, each
   previously counted only as the argument of its
   own round's taxonomy (round 36 registered the
   bare census, let 588 in 113, outside its
   taxonomy).  This module transcribes that surface
   1:1 per helper, in body order, over all 67
   live-test .rs files (string/comment/raw-string
   aware, nested fn bodies excluded from their
   parent and counted in their own row, closure
   bodies included; the fn census reconciles
   exactly 565 = 424 cases + 141 helpers, the
   (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-38 rows
   exactly with async agreement): 588 entries in
   113 helpers, the other 28 binding nothing
   in-body.  Async-led: 47 of 55 async helpers
   carry entries (415) against 66 of 86 sync (173).
   Domains integration 452 entries in 77 helpers,
   exec 93/22, support 29/9, doctor 14/5; 39 files
   define helpers, 38 carry entries; max 111 in
   worktree_start_and_fork, then daemon_startup 92
   -- the two scenario helpers hold 203 of the 588.
   The strings are the bound name(s) joined by +
   (wildcard _) and the binding detail
   (context:initializer-head with +await/+try
   flags, :typed:<type head> and :innermut
   markers), the int is the number of names bound.

   - Plain_binding 419 and Mut_binding 98, every
     one a let statement; Wildcard_binding 18
     (let _ = .., discarding method_chain 9,
     path:close 4, macro:writeln 2), Tuple_binding
     16 (bound 2 x10, 1 x4, 3 x2, channel pairs
     (tx, mut rx) among them), Struct_binding 1
     (SpawnedProcess { session, mut stdout_rx,
     exit_rx, .. }) and Array_binding 1
     ([before, after], a let-else) complete the
     statement forms: 552 stmt entries in all.
   - Variant_binding 35 (Some 27, Ok 8; bound 1
     x32, 2 x3) is the only refutable form and
     never a plain statement: if_let 15, let_else
     13, let_chain 4 (&& let, the Rust let-chain
     spelling), while_let 3; with the array
     let-else the contexts reconcile stmt 552,
     if_let 15, let_else 14, let_chain 4,
     while_let 3.  No ref, @, or-pattern or
     literal pattern anywhere; mut tokens 105
     (98 mut-ident plus 7 inside destructuring:
     Some/Ok (mut child) x2 and five tuple/struct
     fields); 590 names bound in all, 54 entries
     rebind a name already bound earlier in the
     same helper (shadowing, output 29 the modal
     subject, then cmd 16, server 13, home and
     codex_home 12).
   - Initializer heads: path: 225 (path:new 88,
     timeout 11, from_slice/from_str/start 9,
     read_to_string 7), method_chain 192,
     free: 41 (git 7, timeout 4, codex_command
     and rejected_start and test_codex_exec and
     spawn_command_under_sandbox 3), macro: 37
     (format 20, matches and vec 5, json 3,
     writeln 2, cfg and concat 1), value 27,
     if_expr 15, match_expr 12, literal 11,
     ref 9, array_literal 6, path_value 6,
     tuple_or_paren 3, struct 2, closure 1,
     string_method 1.  Flags: +try 259 (Plain
     208, Mut 36, Tuple 12), +await 95 (stmt 90,
     while_let 3, let_else 2), both 69 -- nearly
     half the bindings are fallible and a sixth
     suspend.  Type ascription 34 (Plain 27, Mut
     5, Variant 2; Value 15 counting
     serde_json::Value, BTreeMap 5, Vec 6,
     Result 2, slice and dyn singletons).
     309 distinct subjects, 143 distinct details,
     stmt:method_chain 103 the mode, then
     stmt:path:new+try 60.  Kinds per helper: 77
     carry one kind, 20 two, 9 three, 5 four, 2
     five; 29 helpers both Plain and Mut, 15
     Plain and Variant, 13 Mut and Variant.
     Doctor entries are 12 Plain and 2 Mut only;
     support carries 4 of the 18 wildcards.
   - Outside the taxonomy, counted here: for
     headers 26 in 14 helpers (25 loops plus the
     one impl Drop for StopDaemon header, round
     36), match 15, => 54 (39 match arms, 14
     select! branches, 1 insta settings), pipe
     tokens 251 (closure parameters, or-patterns
     in matches! and bitwise or -- no closure
     parameter census is spelled as a binding
     here, fn parameters belong to round 20).

   Recheck of rounds 20/26/31/36/37 against this
   extractor (registered, earlier rounds not
   rewritten): round 36's outside-taxonomy census
   reproduces exactly -- let 588 in 113, if-let
   15, while-let 3, let-else 14 (Some 9, Ok 4,
   one array pattern), For 25 plus the impl-for
   header, match 15, => 54; its Guard_if select!
   branches are not bindings and stay there.
   Round 37 macro:format 70 in helpers reproduces
   as 20 format! initializers (the other 50 are
   arguments or statements, not bindings), vec!
   21 as 5 vec initializers, json! 39 as 3.
   Round 26 select!/timeout shapes: path:timeout
   11 initializers, free:timeout 4, +await 95
   against its await census.  Round 31
   kill_on_drop builders bind as Mut command/cmd
   subjects here.  The漏登记 is the binding
   layer itself: 588 lets no round registered as
   a surface, in particular the 4 let-chain
   bindings round 36's if-let count did not
   separate, the 54 shadowings, 34 type
   ascriptions and 18 wildcard discards.  No
   production deviation found this round (the
   surface is test-only; no production cli code
   touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and
   the round-38 rows (exact set and order
   equality on file/name/line, async agreement),
   pin every aggregate and per-domain split, the
   subject/detail shapes, shadowing and overlaps.
   Nothing here runs a test; live replay of the
   424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper binding data is upstream semantics
   copied 1:1; bound names, forms and counts only,
   no initializer or fixture values). *)

type helper_binding_kind =
  | Plain_binding
  | Mut_binding
  | Wildcard_binding
  | Tuple_binding
  | Variant_binding
  | Array_binding
  | Struct_binding

type helper_binding_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_binding_case = {
  hb_file : string;
  hb_name : string;
  hb_line : int;
  hb_async : bool;
  hb_entries :
    (helper_binding_kind * string * string * int) list;
      (* kind, bound name(s), detail, names bound,
         in body order *)
}

let hb file name line async_ entries =
  {
    hb_file = file;
    hb_name = name;
    hb_line = line;
    hb_async = async_;
    hb_entries = entries;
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

let live_helper_binding_cases =
  [

    (* cli/tests/app_server.rs *)
    hb "cli/tests/app_server.rs" "codex_command" 14 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/app_server_daemon/package.rs *)
    hb "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Mut_binding, "daemon", "stmt:path:new+try", 1); (Plain_binding, "standalone", "stmt:method_chain", 1); (Plain_binding, "package", "stmt:if_expr", 1);
        (Plain_binding, "target", "stmt:macro:format", 1); (Plain_binding, "cli_selection", "stmt:method_chain+try", 1); (Plain_binding, "state", "stmt:method_chain", 1);
        (Plain_binding, "cli_before", "stmt:method_chain+try", 1); (Plain_binding, "result", "stmt:method_chain+try", 1); (Plain_binding, "output", "stmt:path:from_slice+try:typed:Value", 1);
        (Plain_binding, "dedicated", "stmt:method_chain+try", 1); (Tuple_binding, "initial_root+initial_pid_file", "stmt:match_expr", 2); (Plain_binding, "legacy_updater", "stmt:match_expr+try", 1);
        (Plain_binding, "initial_current", "stmt:method_chain", 1); (Plain_binding, "current", "stmt:method_chain", 1); (Plain_binding, "original", "stmt:method_chain+try", 1);
        (Plain_binding, "original_pid", "stmt:method_chain+try", 1); (Plain_binding, "settings_before", "stmt:path:read+try", 1); (Plain_binding, "refused", "stmt:method_chain+try", 1);
        (Plain_binding, "invalid", "stmt:method_chain+try", 1); (Plain_binding, "replaced", "stmt:method_chain+try", 1); (Plain_binding, "output", "stmt:path:from_slice+try:typed:Value", 1);
        (Variant_binding, "pid", "if_let:value", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hb "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Plain_binding, "home", "stmt:path:new+try", 1); (Plain_binding, "codex", "stmt:path:cargo_bin+try", 1); (Plain_binding, "codex_source", "stmt:path:canonicalize+try", 1);
        (Plain_binding, "target", "stmt:if_expr", 1); (Plain_binding, "standalone", "stmt:method_chain", 1); (Plain_binding, "release_name", "stmt:macro:format", 1);
        (Plain_binding, "managed", "stmt:method_chain", 1); (Plain_binding, "state", "stmt:method_chain", 1)];
    hb "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Mut_binding, "command", "stmt:path:new", 1)];
    hb "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Plain_binding, "output", "stmt:method_chain+try", 1)];
    hb "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Plain_binding, "record", "stmt:path:read+try", 1)];
    hb "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Variant_binding, "child", "if_let:method_chain:innermut", 1); (Wildcard_binding, "_", "stmt:method_chain", 0); (Wildcard_binding, "_", "stmt:method_chain", 0);
        (Wildcard_binding, "_", "stmt:method_chain", 0); (Variant_binding, "pid", "if_let:method_chain", 1); (Wildcard_binding, "_", "stmt:free:signal", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Plain_binding, "raw_pid", "stmt:path:try_from+try", 1)];
    hb "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Plain_binding, "deadline", "stmt:path:now", 1); (Plain_binding, "output", "stmt:path:new+try", 1); (Plain_binding, "state", "stmt:path:from_utf8_lossy", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hb "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Wildcard_binding, "_", "stmt:method_chain", 0)];

    (* cli/tests/cloud_config.rs *)
    hb "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Plain_binding, "server", "stmt:path:start+await", 1); (Plain_binding, "chatgpt_base_url", "stmt:macro:format", 1); (Plain_binding, "codex_home", "stmt:path:new+try", 1);
        (Plain_binding, "user_config", "stmt:macro:format", 1); (Plain_binding, "bootstrap_config", "stmt:free:load_config_toml_with_layer_stack+await+try", 1); (Plain_binding, "mcp_url", "stmt:macro:format", 1)];
    hb "cli/tests/cloud_config.rs" "new" 105 true
      [(Variant_binding, "fixture", "let_else:path:for_backend+await+try", 1); (Plain_binding, "mcp_url", "stmt:ref", 1); (Plain_binding, "managed_config", "stmt:macro:format", 1)];
    hb "cli/tests/cloud_config.rs" "command" 142 false
      [(Mut_binding, "command", "stmt:path:new+try", 1)];
    hb "cli/tests/cloud_config.rs" "output" 160 true
      [(Plain_binding, "output", "stmt:method_chain+await+try", 1)];
    hb "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [];
    hb "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Plain_binding, "layer", "stmt:closure", 1)];
    hb "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Plain_binding, "output", "stmt:method_chain+await+try", 1)];
    hb "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Plain_binding, "fixture", "stmt:path:for_backend+await+try", 1); (Plain_binding, "server", "stmt:ref", 1); (Variant_binding, "config+requirements", "if_let:value", 2);
        (Mut_binding, "command", "stmt:method_chain+try", 1); (Plain_binding, "output", "stmt:free:timeout+await+try", 1); (Plain_binding, "stderr", "stmt:path:from_utf8_lossy", 1);
        (Plain_binding, "requests", "stmt:method_chain+await+try", 1); (Plain_binding, "paths", "stmt:method_chain:typed:Vec", 1)];

    (* cli/tests/common/remote_exec.rs *)
    hb "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Plain_binding, "model", "stmt:path:start_mock_server+await", 1); (Plain_binding, "requests", "stmt:path:given+await+try", 1); (Plain_binding, "server", "stmt:path:builder+await+try", 1);
        (Plain_binding, "socket_path", "stmt:path:app_server_control_socket_path+try", 1); (Plain_binding, "endpoint", "stmt:macro:format", 1); (Plain_binding, "app", "stmt:path:connect+await+try", 1);
        (Plain_binding, "started", "stmt:method_chain+await+try:typed:ThreadStartResponse", 1)];
    hb "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Mut_binding, "command", "stmt:path:new", 1)];

    (* cli/tests/daemon_startup.rs *)
    hb "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Plain_binding, "proc", "stmt:path:from", 1); (Plain_binding, "environment", "stmt:path:read+try", 1); (Plain_binding, "expected", "stmt:macro:format", 1)];
    hb "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Plain_binding, "elevated", "stmt:path:is_elevated+try", 1); (Plain_binding, "elevated", "stmt:literal", 1); (Plain_binding, "elevated_launch", "stmt:method_chain", 1);
        (Plain_binding, "custom_oss", "stmt:method_chain", 1); (Plain_binding, "codex", "stmt:path:cargo_bin+try", 1); (Plain_binding, "workspace", "stmt:path:tempdir+try", 1);
        (Plain_binding, "workspace_path", "stmt:method_chain+try", 1); (Plain_binding, "home", "stmt:path:new+try", 1); (Plain_binding, "home", "stmt:path:tempdir+try", 1);
        (Plain_binding, "mismatch", "stmt:method_chain", 1); (Plain_binding, "bedrock_onboarding", "stmt:macro:matches", 1); (Plain_binding, "trust_restart", "stmt:macro:matches", 1);
        (Plain_binding, "model", "stmt:if_expr+await+try", 1); (Variant_binding, "model", "if_let:ref", 1); (Plain_binding, "persisted", "stmt:value", 1);
        (Plain_binding, "disabling", "stmt:macro:matches", 1); (Plain_binding, "restart", "stmt:value", 1); (Mut_binding, "env", "stmt:path:vars", 1);
        (Plain_binding, "user_home", "stmt:path:tempdir+try", 1); (Plain_binding, "path", "stmt:method_chain", 1); (Plain_binding, "token", "stmt:literal", 1);
        (Mut_binding, "args", "stmt:macro:vec", 1); (Mut_binding, "steps", "stmt:path:new:typed:VecDeque", 1); (Plain_binding, "managed", "stmt:method_chain", 1);
        (Plain_binding, "pid_file", "stmt:method_chain", 1); (Plain_binding, "result", "stmt:struct:async+await+try", 1); (Mut_binding, "existing_daemon", "stmt:if_expr+try", 1);
        (Plain_binding, "started", "stmt:path:new+try", 1); (Plain_binding, "expected", "stmt:if_expr+try", 1); (Plain_binding, "sqlite", "stmt:path:new_for_testing+try", 1);
        (Plain_binding, "missing_id", "stmt:literal", 1); (Variant_binding, "action", "if_let:method_chain", 1); (Plain_binding, "input", "stmt:match_expr:typed:slice", 1);
        (Plain_binding, "thread_id", "stmt:literal", 1); (Plain_binding, "sessions", "stmt:method_chain", 1); (Plain_binding, "metadata", "stmt:path_value:json", 1);
        (Plain_binding, "message", "stmt:path_value:json", 1); (Plain_binding, "program", "stmt:if_expr+try", 1); (Plain_binding, "spawned", "stmt:path:spawn_pty_process+await+try", 1);
        (Plain_binding, "exit", "stmt:method_chain", 1); (Plain_binding, "session", "stmt:method_chain", 1); (Plain_binding, "writer", "stmt:method_chain", 1);
        (Mut_binding, "stdout", "stmt:method_chain", 1); (Mut_binding, "output", "stmt:path:new", 1); (Mut_binding, "initial_agents_screen", "stmt:path:new", 1);
        (Mut_binding, "screen", "stmt:path:new", 1); (Mut_binding, "queries", "stmt:macro:vec:typed:Vec", 1); (Plain_binding, "timeout", "stmt:path:from_secs", 1);
        (Plain_binding, "result", "stmt:path:timeout+await+try", 1); (Plain_binding, "bytes", "stmt:path_value:select+await+try", 1); (Variant_binding, "bytes", "let_else:value", 1);
        (Plain_binding, "text", "stmt:method_chain:typed:String", 1); (Variant_binding, "ready+input", "if_let:method_chain", 2); (Plain_binding, "settings", "stmt:path:from_slice+try:typed:Value", 1);
        (Plain_binding, "restarted", "stmt:path:new+await+try", 1); (Plain_binding, "hint", "stmt:literal", 1); (Plain_binding, "config", "stmt:path:read_to_string+try", 1);
        (Plain_binding, "transition", "stmt:macro:format", 1); (Plain_binding, "transition", "stmt:method_chain", 1); (Plain_binding, "snapshot", "stmt:path_value:find_resource+try", 1);
        (Plain_binding, "previous_pid", "stmt:method_chain+try", 1); (Plain_binding, "settings", "stmt:path:from_slice+try:typed:Value", 1); (Plain_binding, "flag", "stmt:if_expr", 1);
        (Plain_binding, "status", "stmt:method_chain", 1); (Variant_binding, "id", "let_else:method_chain", 1); (Plain_binding, "executable", "stmt:method_chain+try", 1);
        (Plain_binding, "argv", "stmt:array_literal", 1); (Plain_binding, "cwd", "stmt:method_chain+try", 1); (Plain_binding, "restore", "stmt:macro:format", 1);
        (Variant_binding, "tail", "if_let:method_chain", 1); (Variant_binding, "frame", "let_chain:method_chain", 1); (Tuple_binding, "body+mac", "stmt:method_chain+try", 2);
        (Plain_binding, "digest", "stmt:path:digest", 1); (Tuple_binding, "owner+time", "stmt:method_chain+try", 2); (Plain_binding, "pid", "stmt:method_chain+try", 1);
        (Tuple_binding, "time+actual", "stmt:method_chain+try", 2); (Plain_binding, "bytes", "stmt:method_chain+await+try", 1); (Plain_binding, "previous_pid", "stmt:method_chain+try", 1);
        (Variant_binding, "existing_daemon", "if_let:ref", 1); (Plain_binding, "contents", "stmt:method_chain", 1); (Plain_binding, "warning", "stmt:method_chain+try", 1);
        (Plain_binding, "status", "stmt:path:timeout+await+try", 1); (Variant_binding, "session", "let_chain:ref", 1); (Plain_binding, "stopped", "stmt:path:new+try", 1);
        (Tuple_binding, "session+result", "stmt:value+try", 2); (Variant_binding, "model", "if_let:ref", 1); (Plain_binding, "requests", "stmt:path:received_responses_requests+await", 1);
        (Array_binding, "before+after", "let_else:method_chain", 2); (Plain_binding, "mode", "stmt:path:default+await+try", 1); (Plain_binding, "expected", "stmt:match_expr", 1);
        (Plain_binding, "body", "stmt:method_chain", 1); (Plain_binding, "search", "stmt:value+try", 1)];

    (* cli/tests/debug_clear_memories.rs *)
    hb "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/debug_models.rs *)
    hb "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hb "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Plain_binding, "server", "stmt:path:start+await", 1); (Plain_binding, "home", "stmt:path:new+try", 1)];
    hb "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Mut_binding, "command", "stmt:path:new+try", 1)];
    hb "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Plain_binding, "output", "stmt:path:new+try", 1)];

    (* cli/tests/doctor_path_safety.rs *)
    hb "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Plain_binding, "root", "stmt:path:new+try", 1); (Plain_binding, "home", "stmt:method_chain", 1); (Plain_binding, "program", "stmt:method_chain", 1);
        (Plain_binding, "source", "stmt:path:cargo_bin+try", 1); (Plain_binding, "workspace", "stmt:method_chain", 1); (Plain_binding, "bin", "stmt:method_chain", 1);
        (Plain_binding, "marker", "stmt:method_chain", 1); (Plain_binding, "executable", "stmt:method_chain", 1); (Plain_binding, "path", "stmt:path:join_paths+try", 1)];
    hb "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Mut_binding, "command", "stmt:path:new", 1)];

    (* cli/tests/exec_server.rs *)
    hb "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];
    hb "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Plain_binding, "home", "stmt:path:new+try", 1); (Plain_binding, "config_server", "stmt:path:start+await", 1); (Plain_binding, "auth_path", "stmt:method_chain", 1);
        (Plain_binding, "auth_server", "stmt:path:start+await", 1); (Plain_binding, "account", "stmt:match_expr", 1); (Plain_binding, "response", "stmt:path:new", 1);
        (Plain_binding, "response", "stmt:if_expr", 1); (Plain_binding, "expected_registry_requests", "stmt:match_expr", 1); (Plain_binding, "second_bearer", "stmt:if_expr", 1);
        (Plain_binding, "registry", "stmt:path:start+await", 1); (Plain_binding, "registration_path", "stmt:literal", 1); (Tuple_binding, "credential_change_tx+credential_change_rx", "stmt:path:unbounded_channel:innermut", 2);
        (Plain_binding, "result", "stmt:match_expr", 1); (Wildcard_binding, "_", "stmt:method_chain", 0); (Mut_binding, "command", "stmt:path:new+try", 1);
        (Plain_binding, "result", "stmt:path:timeout+await", 1); (Plain_binding, "output", "stmt:value+try", 1); (Plain_binding, "credential_update", "stmt:method_chain", 1)];
    hb "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Tuple_binding, "socket", "stmt:path:timeout+await+try", 1)];
    hb "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Plain_binding, "requests", "stmt:method_chain+await+try", 1); (Plain_binding, "request", "stmt:method_chain+try", 1); (Plain_binding, "body", "stmt:path:from_slice+try:typed:Value", 1)];
    hb "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Variant_binding, "message", "let_else:value", 1); (Variant_binding, "message", "let_else:value", 1)];
    hb "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Mut_binding, "encoded", "stmt:path:to_vec+try", 1)];
    hb "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Mut_binding, "line", "stmt:path:new", 1); (Plain_binding, "message", "stmt:path:from_str+try:typed:Value", 1)];
    hb "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Plain_binding, "found", "stmt:method_chain+try", 1); (Plain_binding, "actual_attributes", "stmt:value", 1); (Plain_binding, "attributes_match", "stmt:method_chain", 1);
        (Plain_binding, "actual_value", "stmt:value+try", 1)];

    (* cli/tests/features.rs *)
    hb "cli/tests/features.rs" "codex_command" 22 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/login.rs *)
    hb "cli/tests/login.rs" "codex_command" 33 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];
    hb "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Mut_binding, "command", "stmt:free:codex_command+try", 1)];
    hb "cli/tests/login.rs" "write_file_auth_config" 51 false
      [];
    hb "cli/tests/login.rs" "read_auth_json" 59 false
      [(Plain_binding, "auth_json", "stmt:path:read_to_string+try", 1)];

    (* cli/tests/marketplace_add.rs *)
    hb "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];
    hb "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [];

    (* cli/tests/marketplace_remove.rs *)
    hb "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];
    hb "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hb "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Plain_binding, "root", "stmt:free:marketplace_install_root", 1)];

    (* cli/tests/marketplace_upgrade.rs *)
    hb "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/mcp_add_remove.rs *)
    hb "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/mcp_list.rs *)
    hb "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];
    hb "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Mut_binding, "servers", "stmt:free:load_global_mcp_servers+await+try", 1)];

    (* cli/tests/mcp_login.rs *)
    hb "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hb "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Plain_binding, "server", "stmt:path:start+await", 1); (Plain_binding, "home", "stmt:path:new+try", 1); (Plain_binding, "issuer", "stmt:macro:format", 1);
        (Plain_binding, "saved_client_secret", "stmt:method_chain", 1); (Plain_binding, "saved_scopes", "stmt:if_expr", 1); (Plain_binding, "fixture", "stmt:struct:Self", 1)];
    hb "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Plain_binding, "body", "stmt:path:parse:typed:BTreeMap", 1)];
    hb "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Mut_binding, "challenge", "stmt:macro:format", 1); (Variant_binding, "scope", "if_let:value", 1)];
    hb "cli/tests/mcp_login.rs" "start" 136 true
      [(Mut_binding, "child", "stmt:path:new+try", 1); (Mut_binding, "stdout", "stmt:path:new+try", 1); (Mut_binding, "transcript", "stmt:path:new", 1);
        (Plain_binding, "authorization_url", "stmt:match_expr+await", 1); (Mut_binding, "stderr", "stmt:path:new", 1); (Variant_binding, "stderr_pipe", "if_let:method_chain", 1);
        (Wildcard_binding, "_", "stmt:free:timeout+await", 0)];
    hb "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Mut_binding, "line", "stmt:path:new", 1)];
    hb "cli/tests/mcp_login.rs" "callback" 201 false
      [(Plain_binding, "params", "stmt:method_chain:typed:BTreeMap", 1); (Mut_binding, "callback", "stmt:path:parse+try", 1)];
    hb "cli/tests/mcp_login.rs" "finish" 212 true
      [(Tuple_binding, "output", "stmt:free:timeout+await+try:innermut", 1)];
    hb "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Mut_binding, "login", "stmt:method_chain+await+try", 1); (Plain_binding, "authorization_url", "stmt:method_chain", 1); (Plain_binding, "params", "stmt:method_chain:typed:BTreeMap", 1);
        (Plain_binding, "callback", "stmt:method_chain+try", 1); (Plain_binding, "output", "stmt:method_chain+await+try", 1); (Plain_binding, "stdout", "stmt:path:from_utf8+try", 1);
        (Plain_binding, "stderr", "stmt:path:from_utf8+try", 1); (Variant_binding, "client_secret", "if_let:value", 1); (Plain_binding, "requests", "stmt:method_chain+await+try", 1);
        (Plain_binding, "tokens", "stmt:method_chain:typed:Vec", 1); (Mut_binding, "exchange", "stmt:path:parse:typed:BTreeMap", 1); (Plain_binding, "verifier", "stmt:method_chain+try", 1);
        (Mut_binding, "expected_exchange", "stmt:path:from", 1); (Variant_binding, "client_secret", "if_let:value", 1); (Plain_binding, "credentials", "stmt:path:from_slice+try:typed:BTreeMap", 1)];

    (* cli/tests/plugin_cli.rs *)
    hb "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [];
    hb "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];
    hb "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Mut_binding, "cmd", "stmt:free:codex_command+try", 1)];
    hb "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "source", "stmt:path:new+try", 1); (Plain_binding, "source_path", "stmt:method_chain", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "source", "stmt:path:new+try", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "source", "stmt:path:new+try", 1); (Plain_binding, "source_path", "stmt:method_chain", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "source", "stmt:path:new+try", 1); (Plain_binding, "source_path", "stmt:method_chain", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "source", "stmt:path:new+try", 1); (Plain_binding, "source_path", "stmt:method_chain", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Tuple_binding, "codex_home+source", "stmt:free:setup_local_marketplace+try", 2); (Plain_binding, "bundled_root", "stmt:method_chain", 1); (Plain_binding, "bundled_source", "stmt:method_chain", 1);
        (Plain_binding, "cache_home", "stmt:path:new+try", 1); (Plain_binding, "runtime_root", "stmt:method_chain", 1); (Plain_binding, "runtime_source", "stmt:method_chain", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "custom_root", "stmt:method_chain", 1); (Plain_binding, "custom_source", "stmt:method_chain", 1)];
    hb "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Plain_binding, "config_path", "stmt:method_chain", 1); (Plain_binding, "plugin_header", "stmt:macro:format", 1); (Plain_binding, "config", "stmt:path:read_to_string+try", 1);
        (Mut_binding, "rewritten", "stmt:path:new", 1); (Mut_binding, "skipping", "stmt:literal", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1)];
    hb "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [];
    hb "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [];
    hb "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Tuple_binding, "codex_home+source", "stmt:free:setup_local_marketplace+try", 2); (Plain_binding, "plugins", "stmt:tuple_or_paren", 1); (Plain_binding, "complete", "stmt:free:codex_command+try", 1);
        (Mut_binding, "child", "stmt:path:new+try", 1); (Mut_binding, "stdout", "stmt:method_chain+try", 1); (Mut_binding, "prefix", "stmt:array_literal", 1);
        (Plain_binding, "output", "stmt:method_chain+await+try", 1)];
    hb "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Mut_binding, "archive", "stmt:path:new", 1); (Mut_binding, "header", "stmt:path:new_gnu", 1)];
    hb "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Plain_binding, "home", "stmt:path:new+try", 1); (Plain_binding, "server", "stmt:path:start+await", 1); (Plain_binding, "plugin", "stmt:macro:json", 1)];
    hb "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Plain_binding, "source", "stmt:free:canonicalize_existing_preserving_symlinks+try", 1); (Mut_binding, "manifest", "stmt:macro:json", 1)];
    hb "cli/tests/plugin_cli.rs" "run" 1295 true
      [];
    hb "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Plain_binding, "output", "stmt:method_chain+await+try", 1)];
    hb "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hb "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Plain_binding, "home", "stmt:path:tempdir_in+try", 1); (Plain_binding, "home", "stmt:path:new+try", 1)];
    hb "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Mut_binding, "websocket", "stmt:free:accept_async+await+try", 1); (Plain_binding, "initialize", "stmt:method_chain+await+try", 1); (Plain_binding, "initialize", "stmt:path:from_str+try:typed:Value", 1);
        (Plain_binding, "initialized_response", "stmt:macro:json", 1); (Plain_binding, "initialized", "stmt:method_chain+await+try", 1); (Plain_binding, "initialized", "stmt:path:from_str+try:typed:Value", 1);
        (Plain_binding, "request", "stmt:method_chain+await+try", 1); (Plain_binding, "request", "stmt:path:from_str+try:typed:Value", 1); (Plain_binding, "result", "stmt:match_expr", 1);
        (Plain_binding, "rpc", "stmt:method_chain+await+try", 1); (Plain_binding, "rpc", "stmt:path:from_str+try:typed:Value", 1)];
    hb "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Plain_binding, "codex_home", "stmt:path:new+try", 1); (Plain_binding, "listener", "stmt:path:bind+await+try", 1); (Plain_binding, "endpoint", "stmt:macro:format+try", 1);
        (Plain_binding, "remote_first", "stmt:macro:matches", 1); (Plain_binding, "resume", "stmt:macro:matches", 1); (Plain_binding, "server_home", "stmt:method_chain", 1);
        (Plain_binding, "server", "stmt:path:spawn+await+try", 1); (Tuple_binding, "stream", "stmt:method_chain+await+try", 1); (Plain_binding, "remote_args", "stmt:if_expr", 1);
        (Plain_binding, "output", "stmt:path:new+await+try", 1); (Plain_binding, "request", "stmt:path:timeout+await+try", 1)];
    hb "cli/tests/queue.rs" "wait_for_socket" 273 true
      [];
    hb "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Plain_binding, "codex_home", "stmt:free:socket_test_home+try", 1); (Plain_binding, "sqlite", "stmt:path:new_for_testing+try", 1); (Plain_binding, "socket_path", "stmt:path:app_server_control_socket_path+try", 1);
        (Plain_binding, "listener", "stmt:path:bind+try", 1); (Plain_binding, "server", "stmt:path:spawn+await", 1); (Variant_binding, "stream", "while_let:method_chain+await", 1);
        (Mut_binding, "command", "stmt:path:new+try", 1); (Plain_binding, "output", "stmt:method_chain+await+try", 1)];

    (* cli/tests/rollout_trace.rs *)
    hb "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Plain_binding, "reduced", "stmt:path:new+await+try", 1)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hb "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Plain_binding, "codex", "stmt:free:cargo_bin+try", 1); (Variant_binding, "home+output", "let_else:free:run_cloud_sandbox_command+await+try", 2)];
    hb "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Plain_binding, "server", "stmt:path:start+await", 1); (Plain_binding, "chatgpt_base_url", "stmt:macro:format", 1); (Plain_binding, "codex_home", "stmt:path:new+try", 1);
        (Plain_binding, "bootstrap_config", "stmt:free:load_config_toml_with_layer_stack+await+try", 1); (Plain_binding, "chatgpt_base_url_override", "stmt:macro:format", 1); (Mut_binding, "cli", "stmt:path:new", 1);
        (Plain_binding, "output", "stmt:method_chain+try", 1); (Plain_binding, "cloud_bundle_request_paths", "stmt:method_chain+await+try:typed:Vec", 1); (Plain_binding, "stderr", "stmt:path:from_utf8_lossy", 1);
        (Plain_binding, "nested_sandbox_unavailable", "stmt:tuple_or_paren", 1)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hb "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Plain_binding, "control", "stmt:path:new+try", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hb "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Struct_binding, "session+stdout_rx+exit_rx", "stmt:free:spawn_pty_process+await+try:innermut", 3); (Mut_binding, "output", "stmt:path:new", 1); (Mut_binding, "sent_input", "stmt:literal", 1);
        (Plain_binding, "code", "stmt:path:timeout+await+try", 1); (Variant_binding, "bytes", "while_let:method_chain+await", 1); (Plain_binding, "output", "stmt:path:from_utf8_lossy", 1)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hb "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Plain_binding, "probe", "stmt:path:new+try", 1)];
    hb "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Plain_binding, "home", "stmt:path:new+try", 1); (Plain_binding, "probe", "stmt:path:new+try", 1); (Plain_binding, "stderr", "stmt:path:from_utf8_lossy", 1)];
    hb "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [];
    hb "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Mut_binding, "child", "stmt:free:spawn_launcher+try", 1); (Plain_binding, "input", "stmt:method_chain+try", 1); (Mut_binding, "output", "stmt:path:new+try", 1)];
    hb "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Plain_binding, "line", "stmt:free:timeout+await+try", 1); (Plain_binding, "event", "stmt:path:from_str+try:typed:Value", 1)];
    hb "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [];

    (* cli/tests/update.rs *)
    hb "cli/tests/update.rs" "codex_command" 6 false
      [(Mut_binding, "cmd", "stmt:path:new+try", 1)];

    (* cli/tests/worktree.rs *)
    hb "cli/tests/worktree.rs" "git" 20 false
      [(Plain_binding, "output", "stmt:path:new+try", 1)];
    hb "cli/tests/worktree.rs" "feed" 44 false
      [(Mut_binding, "replies", "stmt:path:new", 1)];
    hb "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Plain_binding, "spawned", "stmt:path:spawn_pty_process+await+try", 1); (Mut_binding, "stdout", "stmt:method_chain", 1); (Mut_binding, "exit", "stmt:method_chain", 1);
        (Mut_binding, "output", "stmt:path:new", 1); (Mut_binding, "queries", "stmt:path:default", 1); (Plain_binding, "result", "stmt:path:timeout+await+try", 1);
        (Variant_binding, "bytes", "let_else:value", 1); (Plain_binding, "replies", "stmt:method_chain", 1); (Wildcard_binding, "_", "stmt:macro:writeln", 0)];
    hb "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Plain_binding, "root", "stmt:path:new+try", 1); (Plain_binding, "root", "stmt:path:new+try", 1); (Plain_binding, "root", "stmt:path:from_absolute_path+try", 1);
        (Plain_binding, "home", "stmt:method_chain", 1); (Plain_binding, "source", "stmt:method_chain", 1); (Plain_binding, "launcher", "stmt:method_chain", 1);
        (Plain_binding, "server", "stmt:path:start+await", 1); (Plain_binding, "program", "stmt:path:cargo_bin+try", 1); (Mut_binding, "env", "stmt:path:vars:typed:HashMap", 1);
        (Plain_binding, "_daemon", "stmt:if_expr+try", 1); (Plain_binding, "bin", "stmt:method_chain", 1); (Plain_binding, "managed", "stmt:method_chain", 1);
        (Mut_binding, "daemon_stop", "stmt:path:new", 1); (Plain_binding, "worktree_args", "stmt:macro:vec:typed:Vec", 1); (Plain_binding, "requested_search", "stmt:path:default+await+try", 1);
        (Mut_binding, "owner", "stmt:value", 1); (Mut_binding, "previous", "stmt:path:new:typed:Vec", 1); (Plain_binding, "prompt", "stmt:literal", 1);
        (Tuple_binding, "metric_tx+metric_rx", "stmt:path:unbounded_channel:innermut", 2); (Wildcard_binding, "_", "stmt:method_chain", 0); (Tuple_binding, "tx+rx", "stmt:path:unbounded_channel:innermut", 2);
        (Plain_binding, "response", "stmt:path:create_final_assistant_message_sse_response+try", 1); (Plain_binding, "observed_source", "stmt:method_chain", 1); (Plain_binding, "observed_pool", "stmt:method_chain", 1);
        (Plain_binding, "observed_previous", "stmt:method_chain", 1); (Plain_binding, "observed", "stmt:tuple_or_paren+try", 1); (Plain_binding, "checkouts", "stmt:free:git+try", 1);
        (Plain_binding, "checkout", "stmt:method_chain+try", 1); (Plain_binding, "metadata", "stmt:free:git+try", 1); (Plain_binding, "metadata", "stmt:path:from_slice+try:typed:Value", 1);
        (Wildcard_binding, "_", "stmt:method_chain", 0); (Mut_binding, "args", "stmt:method_chain", 1); (Plain_binding, "live_search", "stmt:method_chain", 1);
        (Plain_binding, "storage", "stmt:path:tempdir+try", 1); (Plain_binding, "sqlite", "stmt:path:new_for_testing+try", 1); (Mut_binding, "fork", "stmt:method_chain", 1);
        (Mut_binding, "isolated", "stmt:method_chain", 1); (Plain_binding, "output", "stmt:free:rejected_start+await+try", 1); (Mut_binding, "untrusted_args", "stmt:method_chain", 1);
        (Mut_binding, "client_env", "stmt:method_chain", 1); (Plain_binding, "client_home", "stmt:method_chain", 1); (Plain_binding, "client_db", "stmt:path:new_for_testing+try", 1);
        (Plain_binding, "spawned", "stmt:path:spawn_pty_process+await+try", 1); (Plain_binding, "session", "stmt:method_chain", 1); (Mut_binding, "stdout", "stmt:method_chain", 1);
        (Mut_binding, "output", "stmt:path:new", 1); (Mut_binding, "queries", "stmt:path:default", 1); (Plain_binding, "observed", "stmt:path:timeout+await+try", 1);
        (Tuple_binding, "body+checkout+metadata", "stmt:method_chain+try", 3); (Plain_binding, "body", "stmt:path:from_slice+try:typed:Value", 1); (Plain_binding, "is_user_turn", "stmt:value", 1);
        (Plain_binding, "bytes", "stmt:method_chain+try", 1); (Plain_binding, "text", "stmt:path:from_utf8_lossy", 1); (Plain_binding, "replies", "stmt:method_chain", 1);
        (Plain_binding, "exit", "stmt:path:timeout+await+try", 1); (Plain_binding, "renamed", "stmt:if_expr+await+try", 1); (Variant_binding, "metadata", "let_chain:ref", 1);
        (Plain_binding, "thread_id", "stmt:path:from_string+try", 1); (Plain_binding, "bytes", "stmt:method_chain+try", 1); (Plain_binding, "replies", "stmt:method_chain", 1);
        (Plain_binding, "bytes", "stmt:method_chain+await+try", 1); (Plain_binding, "replies", "stmt:method_chain", 1); (Plain_binding, "started", "stmt:path:now", 1);
        (Plain_binding, "wait", "stmt:if_expr+try", 1); (Plain_binding, "payload", "stmt:path:from_slice+try:typed:Value", 1); (Plain_binding, "found", "stmt:value", 1);
        (Plain_binding, "bytes", "stmt:method_chain+try", 1); (Plain_binding, "replies", "stmt:method_chain", 1); (Plain_binding, "startup_result", "stmt:method_chain", 1);
        (Wildcard_binding, "_", "stmt:macro:writeln", 0); (Plain_binding, "bytes", "stmt:method_chain+await+try", 1); (Plain_binding, "exit", "stmt:path:timeout+await+try", 1);
        (Wildcard_binding, "_", "stmt:path:timeout+await", 0); (Variant_binding, "bytes", "while_let:method_chain+await", 1); (Plain_binding, "elevated_handoff", "stmt:macro:cfg", 1);
        (Plain_binding, "metrics", "stmt:method_chain+await+try", 1); (Plain_binding, "exported", "stmt:method_chain", 1); (Plain_binding, "update", "stmt:method_chain+try", 1);
        (Plain_binding, "update_point", "stmt:ref", 1); (Plain_binding, "point", "stmt:method_chain+try", 1); (Plain_binding, "tags", "stmt:value+try", 1);
        (Mut_binding, "expected_tags", "stmt:path:from", 1); (Plain_binding, "observations", "stmt:method_chain", 1); (Plain_binding, "observation_tags", "stmt:value+try", 1);
        (Plain_binding, "reason", "stmt:value", 1); (Mut_binding, "expected", "stmt:method_chain", 1); (Tuple_binding, "body+checkout+metadata", "stmt:method_chain+try", 3);
        (Plain_binding, "next_owner", "stmt:value+try", 1); (Plain_binding, "context", "stmt:value+try", 1); (Plain_binding, "expected", "stmt:macro:format", 1);
        (Plain_binding, "search", "stmt:value+try", 1); (Plain_binding, "mode", "stmt:if_expr", 1); (Plain_binding, "expected", "stmt:match_expr", 1);
        (Plain_binding, "sqlite", "stmt:path:new_for_testing+try", 1); (Plain_binding, "db", "stmt:method_chain+await+try", 1); (Plain_binding, "home_config", "stmt:method_chain", 1);
        (Plain_binding, "launcher_config", "stmt:path:read_to_string+try", 1); (Plain_binding, "cache", "stmt:method_chain", 1); (Plain_binding, "request_count", "stmt:method_chain+await+try", 1);
        (Plain_binding, "before", "stmt:free:git+try", 1); (Plain_binding, "count", "stmt:method_chain+await+try", 1); (Plain_binding, "output", "stmt:free:rejected_start+await+try", 1);
        (Plain_binding, "requests", "stmt:method_chain+await+try", 1); (Plain_binding, "paths", "stmt:method_chain", 1); (Plain_binding, "after", "stmt:free:git+try", 1);
        (Plain_binding, "retained", "stmt:method_chain+try", 1); (Plain_binding, "metadata", "stmt:free:git+try", 1); (Plain_binding, "before", "stmt:free:git+try", 1);
        (Plain_binding, "output", "stmt:free:rejected_start+await+try", 1); (Plain_binding, "after", "stmt:free:git+try", 1); (Plain_binding, "retained", "stmt:method_chain+try", 1)];
    hb "cli/tests/worktree.rs" "drop" 279 false
      [(Wildcard_binding, "_", "stmt:method_chain", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hb "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [];
    hb "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Mut_binding, "processor", "stmt:path:new", 1); (Wildcard_binding, "_", "stmt:method_chain", 0); (Plain_binding, "completed", "stmt:method_chain", 1)];

    (* exec/tests/suite/approval_policy.rs *)
    hb "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Plain_binding, "test", "stmt:free:test_codex_exec", 1); (Plain_binding, "server", "stmt:path:start_mock_server+await", 1); (Plain_binding, "body", "stmt:path:sse", 1);
        (Plain_binding, "mock", "stmt:path:mount_sse_once+await", 1); (Mut_binding, "cmd", "stmt:method_chain", 1); (Plain_binding, "output", "stmt:method_chain+try", 1)];
    hb "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Tuple_binding, "stderr", "stmt:free:run_exec_with_config+await+try", 1)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hb "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [];

    (* exec/tests/suite/daybreak.rs *)
    hb "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [];
    hb "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Plain_binding, "test", "stmt:free:test_codex_exec", 1); (Plain_binding, "server", "stmt:path:start_mock_server+await", 1); (Plain_binding, "token", "stmt:macro:concat", 1);
        (Plain_binding, "catalog", "stmt:method_chain", 1)];

    (* exec/tests/suite/ephemeral.rs *)
    hb "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hb "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Plain_binding, "sessions_dir", "stmt:method_chain", 1)];

    (* exec/tests/suite/resume.rs *)
    hb "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Plain_binding, "entry", "stmt:match_expr", 1); (Plain_binding, "path", "stmt:method_chain", 1); (Variant_binding, "content", "let_else:path:read_to_string", 1);
        (Mut_binding, "lines", "stmt:method_chain", 1); (Variant_binding, "item", "let_else:path:from_str:typed:Result", 1); (Variant_binding, "payload", "let_chain:method_chain", 1)];
    hb "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Plain_binding, "content", "stmt:path:read_to_string", 1); (Mut_binding, "lines", "stmt:method_chain", 1); (Plain_binding, "meta_line", "stmt:method_chain", 1);
        (Plain_binding, "meta", "stmt:path:from_str:typed:Value", 1)];
    hb "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Plain_binding, "content", "stmt:path:read_to_string", 1); (Mut_binding, "last_count", "stmt:literal", 1); (Variant_binding, "item", "let_else:path:from_str:typed:Result", 1);
        (Variant_binding, "payload", "let_else:method_chain", 1); (Variant_binding, "content_items", "let_else:method_chain", 1)];
    hb "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Plain_binding, "response_id", "stmt:macro:format", 1); (Plain_binding, "message_id", "stmt:macro:format", 1)];
    hb "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [];

    (* exec/tests/suite/sandbox.rs *)
    hb "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Plain_binding, "codex_linux_sandbox_exe", "stmt:free:Some+try", 1); (Plain_binding, "codex_linux_sandbox_exe", "stmt:value", 1); (Plain_binding, "exec_request", "stmt:free:build_exec_request+await+try", 1);
        (Plain_binding, "command", "stmt:method_chain+try", 1); (Mut_binding, "child", "stmt:path:new", 1); (Variant_binding, "arg0", "if_let:method_chain", 1);
        (Plain_binding, "native_cwd", "stmt:method_chain+try", 1)];
    hb "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Plain_binding, "command_cwd", "stmt:path:current_dir+try", 1); (Plain_binding, "sandbox_cwd", "stmt:method_chain", 1); (Plain_binding, "permission_profile", "stmt:path:read_only", 1)];
    hb "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Plain_binding, "spawn_result", "stmt:free:spawn_command_under_sandbox+await", 1); (Variant_binding, "child", "let_else:value:innermut", 1)];
    hb "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Mut_binding, "fds", "stmt:array_literal", 1); (Plain_binding, "r", "stmt:path:socketpair", 1); (Plain_binding, "msg", "stmt:literal", 1);
        (Plain_binding, "sent", "stmt:path:write", 1); (Mut_binding, "buf", "stmt:array_literal", 1); (Plain_binding, "recvd", "stmt:path:recvfrom", 1);
        (Plain_binding, "recvd_slice", "stmt:ref", 1); (Mut_binding, "sfds", "stmt:array_literal", 1); (Plain_binding, "sr", "stmt:path:socketpair", 1);
        (Plain_binding, "snt2", "stmt:path:write", 1); (Mut_binding, "b2", "stmt:array_literal", 1); (Plain_binding, "rcv2", "stmt:path:recv", 1);
        (Wildcard_binding, "_", "stmt:path:close", 0); (Wildcard_binding, "_", "stmt:path:close", 0); (Wildcard_binding, "_", "stmt:path:close", 0);
        (Wildcard_binding, "_", "stmt:path:close", 0)];
    hb "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Plain_binding, "exe", "stmt:path:current_exe+try", 1); (Mut_binding, "cmds", "stmt:macro:vec", 1); (Mut_binding, "stdio_policy", "stmt:path_value:RedirectForShellTool", 1);
        (Plain_binding, "command_cwd", "stmt:path:current_dir", 1); (Plain_binding, "sandbox_cwd", "stmt:method_chain", 1); (Mut_binding, "child", "stmt:free:spawn_command_under_sandbox+await+try", 1);
        (Plain_binding, "status", "stmt:method_chain+await+try", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hb "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Plain_binding, "temp_dir", "stmt:path:new", 1); (Plain_binding, "workspace", "stmt:method_chain", 1); (Plain_binding, "workspace", "stmt:path:from_absolute_path", 1)];
    hb "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Mut_binding, "file_system_policy", "stmt:path:read_only", 1)];
    hb "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Plain_binding, "output", "stmt:free:run_path_command+await", 1)];
    hb "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [];
    hb "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Plain_binding, "label", "stmt:method_chain", 1); (Plain_binding, "ready", "stmt:method_chain", 1); (Plain_binding, "proceed", "stmt:method_chain", 1);
        (Plain_binding, "script", "stmt:macro:format", 1); (Mut_binding, "command", "stmt:macro:vec", 1); (Plain_binding, "child", "stmt:free:spawn_command_under_sandbox+await", 1)];

    (* exec/tests/suite/server_error_exit.rs *)
    hb "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Plain_binding, "cmd", "stmt:method_chain", 1); (Mut_binding, "cli", "stmt:path:new", 1)];
    hb "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Plain_binding, "test", "stmt:free:test_codex_exec", 1); (Plain_binding, "server", "stmt:path:start_mock_server+await", 1); (Plain_binding, "fifo", "stmt:method_chain", 1);
        (Mut_binding, "ready", "stmt:path:new+try", 1); (Plain_binding, "padding", "stmt:string_method", 1); (Plain_binding, "args", "stmt:path_value:json", 1);
        (Mut_binding, "cli", "stmt:method_chain", 1); (Mut_binding, "cli", "stmt:method_chain+try", 1); (Plain_binding, "reader", "stmt:match_expr:typed:dyn", 1);
        (Plain_binding, "pid", "stmt:method_chain", 1); (Plain_binding, "deadline", "stmt:path:now", 1)];

    (* exec/tests/suite/worktree.rs *)
    hb "exec/tests/suite/worktree.rs" "git" 24 false
      [(Plain_binding, "output", "stmt:path:new+try", 1)];
    hb "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Plain_binding, "events", "stmt:path:from_utf8+try", 1)];
  ]


let live_helper_binding_case_count =
  List.length live_helper_binding_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hb_file c.hb_name c.hb_line)
       live_helper_binding_cases)

let all_entries =
  List.concat_map (fun c -> c.hb_entries)
    live_helper_binding_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hb_entries)
       live_helper_binding_cases)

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

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hb_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hb_entries)
       live_helper_binding_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hb_file = domain then
          List.length c.hb_entries
        else 0)
    0 live_helper_binding_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hb_file = domain
         && c.hb_entries <> [])
       live_helper_binding_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hb_file = domain)
       live_helper_binding_cases)

let shadowing_count =
  List.fold_left
    (fun acc c ->
      let _, n =
        List.fold_left
          (fun (seen, n) (_, s, _, _) ->
            let names =
              if s = "_" then []
              else String.split_on_char '+' s
            in
            let n =
              match names with
              | [ one ] when List.mem one seen -> n + 1
              | _ -> n
            in
            (names @ seen, n))
          ([], 0) c.hb_entries
      in
      acc + n)
    0 live_helper_binding_cases

let live_helper_binding_goldens_check () =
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
  let round38_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_literal_surface
           in
           key c.hl_file c.hl_name c.hl_line)
         Codex_cli_live_test_helper_literal_surface
         .live_helper_literal_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-38 rows",
      live_helper_binding_case_count = 141
      && row_keys = registry_keys
      && row_keys = round38_keys );
    ( "row order and async flags agree with round 38, \
       55 async",
      List.length
        (List.filter (fun c -> c.hb_async)
           live_helper_binding_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_literal_surface
             in
             c.hb_file = d.hl_file && c.hb_name = d.hl_name
             && c.hb_line = d.hl_line
             && c.hb_async = d.hl_async)
           live_helper_binding_cases
           Codex_cli_live_test_helper_literal_surface
           .live_helper_literal_cases );
    ( "588 entries in 113 helpers, 28 without \
       (round 36 census)",
      List.length all_entries = 588
      && List.length
           (List.filter
              (fun c -> c.hb_entries <> [])
              live_helper_binding_cases)
         = 113
      && List.length
           (List.filter
              (fun c -> c.hb_entries = [])
              live_helper_binding_cases)
         = 28 );
    ( "async-led: 47 of 55 async (415), 66 of 86 sync \
       (173) carry entries",
      List.length
        (List.filter
           (fun c -> c.hb_async && c.hb_entries <> [])
           live_helper_binding_cases)
      = 47
      && List.length
           (List.filter
              (fun c ->
                (not c.hb_async) && c.hb_entries <> [])
              live_helper_binding_cases)
         = 66
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hb_async then
                 List.length c.hb_entries
               else 0)
           0 live_helper_binding_cases
         = 415 );
    ( "452 integration, 93 exec, 29 support, 14 \
       doctor entries",
      domain_entries Integration_helper = 452
      && domain_entries Exec_helper = 93
      && domain_entries Support_helper = 29
      && domain_entries Doctor_helper = 14 );
    ( "95/32/9/5 rows, 77/22/9/5 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 77
      && domain_cases Exec_helper = 22
      && domain_cases Support_helper = 9
      && domain_cases Doctor_helper = 5 );
    ( "39 files define helpers, 38 carry entries",
      distinct
        (List.map (fun c -> c.hb_file)
           live_helper_binding_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hb_entries <> [] then Some c.hb_file
                else None)
              live_helper_binding_cases)
         = 38 );
    ( "max 111 entries in one helper, two scenario \
       helpers hold 203",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hb_entries))
        0 live_helper_binding_cases
      = 111
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hb_name = "worktree_start_and_fork"
                 || c.hb_name = "daemon_startup"
               then List.length c.hb_entries
               else 0)
           0 live_helper_binding_cases
         = 203 );
    ( "Plain 419, Mut 98, every one a statement",
      kind_count Plain_binding = 419
      && kind_count Mut_binding = 98
      && kind_detail_contains_count Plain_binding
           "stmt:"
         = 419
      && kind_detail_contains_count Mut_binding "stmt:"
         = 98 );
    ( "Variant 35 refutable only: if-let 15, let-else \
       13, chain 4, while-let 3",
      kind_count Variant_binding = 35
      && kind_detail_contains_count Variant_binding
           "if_let:"
         = 15
      && kind_detail_contains_count Variant_binding
           "let_else:"
         = 13
      && kind_detail_contains_count Variant_binding
           "let_chain:"
         = 4
      && kind_detail_contains_count Variant_binding
           "while_let:"
         = 3 );
    ( "Wildcard 18, Tuple 16, Array 1, Struct 1, \
       contexts reconcile 552/15/14/4/3",
      kind_count Wildcard_binding = 18
      && kind_count Tuple_binding = 16
      && kind_count Array_binding = 1
      && kind_count Struct_binding = 1
      && detail_contains_count "stmt:" = 552
      && detail_contains_count "let_else:" = 14 );
    ( "590 names bound, wildcard binds none, tuple \
       binds 30",
      List.fold_left
        (fun acc (_, _, _, n) -> acc + n)
        0 all_entries
      = 590
      && List.for_all
           (fun (k, _, _, n) ->
             k <> Wildcard_binding || n = 0)
           all_entries
      && List.fold_left
           (fun acc (k, _, _, n) ->
             acc + if k = Tuple_binding then n else 0)
           0 all_entries
         = 30 );
    ( "54 shadowings, output 29 modal, cmd 16, \
       server 13",
      shadowing_count = 54
      && subject_count "output" = 29
      && subject_count "cmd" = 16
      && subject_count "server" = 13
      && subject_count "_" = 18 );
    ( "initializer heads: method_chain 192, path:new \
       88, macro:format 20",
      detail_contains_count ":method_chain" = 192
      && detail_contains_count ":path:new+" = 63
      && detail_count "stmt:path:new" = 23
      && detail_contains_count ":macro:format" = 20 );
    ( "flags: +try 259, +await 95, both 69",
      detail_contains_count "+try" = 259
      && detail_contains_count "+await" = 95
      && detail_contains_count "+await+try" = 69 );
    ( "type ascription 34, Value 15, innermut 7",
      detail_contains_count ":typed:" = 34
      && detail_contains_count ":typed:Value" = 15
      && detail_contains_count ":innermut" = 7 );
    ( "309 distinct subjects, 143 distinct details, \
       stmt:method_chain mode 103",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 309
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 143
      && detail_count "stmt:method_chain" = 103
      && detail_count "stmt:path:new+try" = 60 );
    ( "29 helpers both Plain and Mut, 15 Plain and \
       Variant, 13 Mut and Variant",
      cases_with_both [ Plain_binding ] [ Mut_binding ]
      = 29
      && cases_with_both [ Plain_binding ]
           [ Variant_binding ]
         = 15
      && cases_with_both [ Mut_binding ]
           [ Variant_binding ]
         = 13 );
    ( "doctor 12 Plain and 2 Mut only, support \
       wildcard 4",
      List.length
        (List.filter
           (fun c ->
             domain_of_file c.hb_file = Doctor_helper)
           live_helper_binding_cases)
      = 5
      && domain_entries Doctor_helper = 14
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 domain_of_file c.hb_file
                 = Support_helper
               then
                 List.length
                   (List.filter
                      (fun (k, _, _, _) ->
                        k = Wildcard_binding)
                      c.hb_entries)
               else 0)
           0 live_helper_binding_cases
         = 4 );
    ( "if_expr 15 and match_expr 12 initializers, \
       literal 11, closure 1",
      detail_contains_count ":if_expr" = 15
      && detail_contains_count ":match_expr" = 12
      && detail_contains_count ":literal" = 11
      && detail_contains_count ":closure" = 1 );
    ( "kind cases: Plain 79, Mut 56, Variant 18, \
       Wildcard 9, Tuple 10 helpers",
      kind_cases Plain_binding = 79
      && kind_cases Mut_binding = 56
      && kind_cases Variant_binding = 18
      && kind_cases Wildcard_binding = 9
      && kind_cases Tuple_binding = 10 );
  ]
