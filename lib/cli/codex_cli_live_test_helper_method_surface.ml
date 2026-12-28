(* Cli completeness deepening round 42: live-test
   helper-body method-call surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-41 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator and projection surfaces,
   but no round extracted the method calls the 141
   helper fns themselves spell -- round 41 counted
   them only outside its taxonomy (2,121 plain + 20
   turbofish of the 2,541 dot tokens), and the
   domain rounds each took their own slice (join,
   context, into, collect) without registering the
   call layer as a surface.  This module transcribes
   that surface 1:1 per helper, in body order, over
   all 67 live-test .rs files (string/comment/
   raw-string aware, nested fn bodies excluded from
   their parent and counted in their own row,
   closure bodies included; the fn census reconciles
   exactly 565 = 424 cases + 141 helpers, the
   (file, name, line) row set and order equal the
   round-20 Helper_fn set and the round-41 rows
   exactly with async agreement): 2,141 entries in
   130 helpers, the other 11 calling no method
   in-body.  Async-led: 53 of 55 async helpers
   carry entries (1,518) against 77 of 86 sync
   (623).  Domains integration 1,711 entries in 88
   helpers, exec 289/28, support 72/9, doctor 69/5;
   all 39 helper files carry entries; max 487 in
   worktree_start_and_fork, then daemon_startup
   366 -- the two hold 853 of the 2,141.  The kind
   is the receiver form, the subject is the method
   name, the detail is the receiver terminal
   (ident:/field:/index:/try: name, chain:/assoc:/
   call:/turbofish-call: callee name for a call
   receiver, macro: name, await, tuple:<n>,
   literal:string/array/number, paren:range; a
   +turbofish suffix marks a turbofish call, string
   values are never copied), the int is the brace
   depth of the call inside the helper body (0 at
   body top level; struct and json! braces count,
   so it is syntactic nesting, not block nesting
   alone).

   - Ident_receiver 884 in 114 helpers, 148 methods
     on 207 receivers: path 100 and join 99 (the
     fixture-path pair), contains 49, push_back 32,
     insert 28; receivers home 52, codex_home 42,
     output 40, steps/source 38, env 31.
   - Call_receiver 865 in 89, 118 methods: join 88,
     env 53, context 46, and 40, args 37,
     env_remove 31 -- the builder/command chains.
     Detail chain: 733 (chain:path 66, chain:env
     55, chain:join 48, chain:and 40), assoc: 127
     (assoc:new 59), turbofish-call: 3 (the two
     collect::<Vec<_>>().join and one
     from_str::<Value>(..).ok), call: 2 (free-fn
     receivers configure/marketplace_install_root).
   - String_receiver 149 in 16, only 6 methods:
     into 102 and to_string 35 are 137 of the 149,
     then to_vec 6, repeat 3, starts_with 2,
     to_owned 1 -- literal-to-owned conversion is
     the whole surface.
   - Field_receiver 101 in 47: success 34 on
     field:status 36 (the exit-status read), path
     28 on field:home 15 / field:url 7, take 6;
     24 methods on 23 fields.
   - Index_receiver 46 in 10, 8 methods: as_array
     23 and as_str 13 (JSON payload reads), clone
     4, as_i64 2; index:chained 8, index:body and
     index:point 5.
   - Try_receiver 41 in 21, 22 methods: iter 6,
     join/context/len/success 3 each; try:context
     15, try:from_utf8 6, try:canonicalize 3,
     try:double 3 (await??), try:await 2.
   - Await_receiver 36 in 17, 5 methods, all
     failure-channel: context 24, expect 5,
     with_context 4, map 2, map_err 1.
   - The tail kinds: Tuple_receiver 6 in 3, every
     one tuple:0 (output/clear 2, push/remove 1,
     round 41's six self.0 method calls);
     Array_receiver 5 in 2 (map 4, into_iter 1 on
     array literals); Macro_receiver 4 in 4
     (macro:format 3, macro:json 1); Paren_receiver
     3, every one paren:range (map 2, contains 1);
     Numeric_receiver 1, the sole numeric-literal
     into.  No path-qualified constant receiver,
     no deref or reference receiver spelled.
   - Turbofish calls 20: collect 18, parse 2, on
     call receivers 18, try 1, ident 1; the other
     2,121 are plain.  Subjects: 229 distinct
     methods, 79 singletons, 56 methods with >= 10
     calls hold 1,689 entries; join 192, path 128,
     into 113, context 79, to_string 76, env 71,
     contains 60 lead.  414 distinct details,
     literal:string 149 the mode.  Depth 0 holds
     1,095 entries, depth >= 4 holds 220, max
     depth 8 (depth 5 alone 100, struct/json!
     nesting in the scenario helpers).  Kinds per
     helper: 30 one, 49 two, 30 three, 9 four,
     7 five, 2 six, 1 eight, 2 nine, none seven or
     more beyond nine.  Doctor uses only call/
     ident/field receivers (48/17/4), support five
     kinds, exec nine, integration eleven (every
     kind but numeric).
   - Outside the taxonomy, counted here: the
     2,541 dot tokens of round 41 reconcile exactly
     as 198 named fields + 10 tuple fields + 2,121
     plain method calls + 20 turbofish method
     calls + 191 await + 1 range dot; no other dot
     form exists in helper bodies.

   Recheck of rounds 26/32/34/35/41 against this
   extractor (registered, earlier rounds not
   rewritten): round 26's await 191 reproduces
   exactly outside the taxonomy, 36 of them
   directly method-chained here; round 32's
   expect 29, context 79 and with_context 10
   reproduce as subjects (context split call 46 /
   await 24 / ident 6 / try 3); round 34's
   outside-taxonomy join 192, clone 28, as_str 27,
   len 20, is_empty 17, into_owned 10, chars 7
   and its collect 28 (turbofish 18), map 29,
   insert 28, iter 22, into_iter 19, flatten 15,
   extend 20 reproduce exactly, its take 6 + 7
   non-iterator as subject take 13; round 35's
   into 113 reproduces (string 102, ident 6,
   call 4, numeric 1); round 41's dot census and
   its six self.0 method calls reproduce as the
   Tuple_receiver row.  The 漏登记 is the
   method-call layer itself: 2,141 calls no round
   registered as a surface, in particular the 733
   chain receivers, 149 string-literal conversions
   and 36 await-chained failure channels.  No
   production deviation found this round (test-only
   surface, no production cli code touched).
   Goldens cross-check the row set against the
   round-20 Helper_fn registry and the round-41
   rows (exact set and order equality on
   file/name/line, async agreement), pin every
   aggregate and per-domain split, the subject/
   detail shapes, depths and overlaps.  Nothing
   here runs a test; live replay of the 424 stays
   with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper method-call data is upstream
   semantics copied 1:1; method names, receiver
   terminals and counts only, no string or fixture
   values). *)

type helper_method_kind =
  | Ident_receiver
  | Call_receiver
  | String_receiver
  | Field_receiver
  | Index_receiver
  | Try_receiver
  | Await_receiver
  | Tuple_receiver
  | Array_receiver
  | Macro_receiver
  | Paren_receiver
  | Numeric_receiver

type helper_method_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_method_case = {
  hm_file : string;
  hm_name : string;
  hm_line : int;
  hm_async : bool;
  hm_entries :
    (helper_method_kind * string * string * int)
    list;
      (* kind, method name, receiver detail, brace
         depth, in body order *)
}

let hm file name line async_ entries =
  {
    hm_file = file;
    hm_name = name;
    hm_line = line;
    hm_async = async_;
    hm_entries = entries;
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

let live_helper_method_cases =
  [


    (* cli/tests/app_server.rs *)
    hm "cli/tests/app_server.rs" "codex_command" 14 false
      [(Ident_receiver, "env", "ident:cmd", 0); (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hm "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Field_receiver, "path", "field:home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "join", "ident:standalone", 1);
        (Field_receiver, "path", "field:home", 1); (Call_receiver, "join", "chain:path", 1); (Ident_receiver, "join", "ident:package", 1);
        (Ident_receiver, "join", "ident:standalone", 0); (Ident_receiver, "join", "ident:package", 0); (Ident_receiver, "join", "ident:package", 0);
        (Ident_receiver, "join", "ident:package", 1); (Ident_receiver, "join", "ident:package", 0); (Ident_receiver, "join", "ident:standalone", 1);
        (Ident_receiver, "join", "ident:standalone", 1); (Ident_receiver, "join", "ident:standalone", 0); (Call_receiver, "canonicalize", "chain:join", 0);
        (Field_receiver, "path", "field:home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "join", "ident:state", 1);
        (Ident_receiver, "join", "ident:state", 3); (Ident_receiver, "join", "ident:state", 0); (Field_receiver, "canonicalize", "field:codex", 0);
        (Ident_receiver, "command", "ident:daemon", 0); (Call_receiver, "args", "chain:command", 0); (Call_receiver, "output", "chain:args", 0);
        (Call_receiver, "context", "chain:output", 0); (Field_receiver, "success", "field:status", 0); (Call_receiver, "contains", "assoc:from_utf8_lossy", 0);
        (Field_receiver, "path", "field:home", 0); (Call_receiver, "canonicalize", "chain:path", 0); (Try_receiver, "join", "try:canonicalize", 0);
        (Ident_receiver, "canonicalize", "ident:initial_root", 0); (Try_receiver, "join", "try:canonicalize", 0); (Call_receiver, "to_str", "chain:join", 0);
        (Call_receiver, "context", "chain:to_str", 0); (Field_receiver, "canonicalize", "field:codex", 0); (Ident_receiver, "join", "ident:standalone", 0);
        (Call_receiver, "canonicalize", "chain:join", 0); (Ident_receiver, "join", "ident:state", 0); (Call_receiver, "exists", "chain:join", 0);
        (Ident_receiver, "join", "ident:state", 2); (Call_receiver, "exists", "chain:join", 2); (Ident_receiver, "pid", "ident:daemon", 1);
        (Ident_receiver, "join", "ident:initial_root", 1); (Ident_receiver, "join", "ident:dedicated", 1); (Ident_receiver, "canonicalize", "ident:initial_current", 1);
        (Ident_receiver, "pid", "ident:daemon", 1); (Ident_receiver, "join", "ident:state", 1); (Ident_receiver, "command", "ident:daemon", 1);
        (Call_receiver, "args", "chain:command", 1); (Call_receiver, "output", "chain:args", 1); (Field_receiver, "success", "field:status", 1);
        (Call_receiver, "contains", "assoc:from_utf8_lossy", 1); (Ident_receiver, "pid", "ident:daemon", 1); (Ident_receiver, "canonicalize", "ident:initial_current", 1);
        (Ident_receiver, "exists", "ident:current", 2); (Ident_receiver, "join", "ident:package", 1); (Ident_receiver, "command", "ident:daemon", 1);
        (Call_receiver, "args", "chain:command", 1); (Call_receiver, "output", "chain:args", 1); (Field_receiver, "success", "field:status", 1);
        (Ident_receiver, "pid", "ident:daemon", 1); (Ident_receiver, "canonicalize", "ident:initial_current", 1); (Ident_receiver, "exists", "ident:current", 2);
        (Ident_receiver, "join", "ident:package", 1); (Ident_receiver, "command", "ident:daemon", 1); (Call_receiver, "args", "chain:command", 1);
        (Call_receiver, "output", "chain:args", 1); (Field_receiver, "success", "field:status", 1); (Ident_receiver, "pid", "ident:daemon", 1);
        (Ident_receiver, "join", "ident:state", 1); (Call_receiver, "exists", "chain:join", 1); (Ident_receiver, "join", "ident:state", 1);
        (Call_receiver, "exists", "chain:join", 1); (Ident_receiver, "join", "ident:current", 1); (Call_receiver, "to_str", "chain:join", 1);
        (Call_receiver, "context", "chain:to_str", 1); (Ident_receiver, "canonicalize", "ident:current", 1); (Ident_receiver, "join", "ident:dedicated", 1);
        (Call_receiver, "exists", "chain:join", 1); (Ident_receiver, "join", "ident:state", 1); (Ident_receiver, "join", "ident:current", 1);
        (Ident_receiver, "join", "ident:original", 2); (Ident_receiver, "lifecycle", "ident:daemon", 1); (Ident_receiver, "lifecycle", "ident:daemon", 1);
        (Ident_receiver, "join", "ident:standalone", 1); (Call_receiver, "canonicalize", "chain:join", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hm "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Call_receiver, "tempdir_in", "assoc:new", 0); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0);
        (Ident_receiver, "join", "ident:standalone", 0); (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0);
        (Ident_receiver, "parent", "ident:managed", 0); (Call_receiver, "context", "chain:parent", 0); (Call_receiver, "env", "assoc:new", 1);
        (Ident_receiver, "path", "ident:home", 1); (Call_receiver, "arg", "chain:env", 1); (Call_receiver, "output", "chain:arg", 1);
        (Field_receiver, "success", "field:status", 1); (Call_receiver, "is_err", "assoc:hard_link", 0); (Ident_receiver, "join", "ident:standalone", 0);
        (Call_receiver, "join", "assoc:from", 0); (Ident_receiver, "join", "ident:standalone", 0); (Ident_receiver, "path", "ident:home", 0);
        (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "join", "ident:state", 0)];
    hm "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Ident_receiver, "env", "ident:command", 0); (Field_receiver, "path", "field:home", 0)];
    hm "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Ident_receiver, "command", "ident:self", 0); (Call_receiver, "args", "chain:command", 0); (Call_receiver, "output", "chain:args", 0);
        (Field_receiver, "success", "field:status", 0)];
    hm "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Field_receiver, "path", "field:home", 0); (Call_receiver, "join", "chain:path", 0); (Call_receiver, "join", "chain:join", 0);
        (Call_receiver, "with_context", "assoc:read", 0); (Index_receiver, "as_u64", "index:try", 0); (Call_receiver, "context", "chain:as_u64", 0)];
    hm "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Field_receiver, "take", "field:unmanaged", 0); (Ident_receiver, "kill", "ident:child", 1); (Ident_receiver, "wait", "ident:child", 1);
        (Ident_receiver, "lifecycle", "ident:self", 0); (Ident_receiver, "pid", "ident:self", 0)];
    hm "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Call_receiver, "context", "assoc:try_from", 0)];
    hm "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Call_receiver, "args", "assoc:new", 1); (Ident_receiver, "to_string", "ident:pid", 1); (Call_receiver, "output", "chain:args", 1);
        (Call_receiver, "context", "chain:output", 1); (Field_receiver, "success", "field:status", 1); (Ident_receiver, "trim", "ident:state", 1);
        (Call_receiver, "starts_with", "chain:trim", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hm "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Tuple_receiver, "output", "tuple:0", 0)];

    (* cli/tests/cloud_config.rs *)
    hm "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Ident_receiver, "uri", "ident:server", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Field_receiver, "as_deref", "field:chatgpt_base_url", 0);
        (Ident_receiver, "as_str", "ident:chatgpt_base_url", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "account_id", "assoc:new", 0);
        (Call_receiver, "chatgpt_account_id", "chain:account_id", 0); (Call_receiver, "chatgpt_user_id", "chain:chatgpt_account_id", 0); (Call_receiver, "plan_type", "chain:chatgpt_user_id", 0);
        (Ident_receiver, "uri", "ident:server", 0)];
    hm "cli/tests/cloud_config.rs" "new" 105 true
      [(Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0); (Call_receiver, "expect", "chain:respond_with", 0);
        (Call_receiver, "mount", "chain:expect", 0)];
    hm "cli/tests/cloud_config.rs" "command" 142 false
      [(Ident_receiver, "kill_on_drop", "ident:command", 0); (Call_receiver, "current_dir", "chain:kill_on_drop", 0); (Field_receiver, "path", "field:codex_home", 0);
        (Call_receiver, "env", "chain:current_dir", 0); (Field_receiver, "path", "field:codex_home", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "args", "chain:env_remove", 0)];
    hm "cli/tests/cloud_config.rs" "output" 160 true
      [(Ident_receiver, "command", "ident:self", 0); (Try_receiver, "output", "try:command", 0); (Field_receiver, "success", "field:status", 0);
        (Ident_receiver, "join", "ident:args", 0)];
    hm "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Field_receiver, "path", "field:codex_home", 0); (Call_receiver, "join", "chain:path", 0)];
    hm "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Ident_receiver, "reset", "ident:server", 0); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0); (Call_receiver, "expect", "chain:respond_with", 0);
        (Call_receiver, "mount", "chain:expect", 0)];
    hm "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Ident_receiver, "output", "ident:command", 0); (Field_receiver, "success", "field:status", 0)];
    hm "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Try_receiver, "context", "try:await", 0); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_string", "assoc:new", 0); (Call_receiver, "mount", "chain:respond_with", 0);
        (Field_receiver, "path", "field:codex_home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "command", "ident:fixture", 0);
        (Ident_receiver, "uri", "ident:server", 0); (Ident_receiver, "env", "ident:command", 0); (Ident_receiver, "output", "ident:command", 0);
        (Field_receiver, "success", "field:status", 0); (Ident_receiver, "contains", "ident:stderr", 0); (Ident_receiver, "received_requests", "ident:server", 0);
        (Await_receiver, "context", "await", 0); (Ident_receiver, "iter", "ident:requests", 0); (Call_receiver, "map", "chain:iter", 0);
        (Field_receiver, "path", "field:url", 0); (Call_receiver, "collect", "chain:map", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hm "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Call_receiver, "and", "assoc:given", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "expect", "chain:respond_with", 0);
        (Call_receiver, "mount_as_scoped", "chain:expect", 0); (Ident_receiver, "uri", "ident:model", 0); (Call_receiver, "with_root_config", "assoc:new", 0);
        (Call_receiver, "write", "call:configure", 0); (Call_receiver, "with_program", "assoc:builder", 0); (Call_receiver, "with_codex_home", "chain:with_program", 0);
        (Call_receiver, "with_plugin_startup_tasks", "chain:with_codex_home", 0); (Call_receiver, "without_managed_config", "chain:with_plugin_startup_tasks", 0); (Call_receiver, "with_args", "chain:without_managed_config", 0);
        (Call_receiver, "with_env_overrides", "chain:with_args", 0); (Call_receiver, "build", "chain:with_env_overrides", 0); (Ident_receiver, "as_path", "ident:socket_path", 1);
        (Call_receiver, "try_exists", "chain:as_path", 1); (Ident_receiver, "as_path", "ident:socket_path", 0); (Call_receiver, "display", "chain:as_path", 0);
        (String_receiver, "to_string", "literal:string", 1); (String_receiver, "to_string", "literal:string", 1); (Ident_receiver, "request_typed", "ident:app", 0);
        (Ident_receiver, "to_path_buf", "ident:codex", 1)];
    hm "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Ident_receiver, "env", "ident:command", 0); (Field_receiver, "path", "field:caller_home", 0); (Call_receiver, "current_dir", "chain:env", 0);
        (Field_receiver, "path", "field:caller_home", 0); (Call_receiver, "kill_on_drop", "chain:current_dir", 0)];

    (* cli/tests/daemon_startup.rs *)
    hm "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Ident_receiver, "join", "ident:proc", 0); (Ident_receiver, "canonicalize", "ident:executable", 0); (Ident_receiver, "join", "ident:proc", 0);
        (Ident_receiver, "canonicalize", "ident:cwd", 0); (Ident_receiver, "join", "ident:proc", 0); (String_receiver, "repeat", "literal:string", 0);
        (Ident_receiver, "len", "ident:token", 0); (String_receiver, "repeat", "literal:string", 0); (Ident_receiver, "len", "ident:LEGACY_RESUME_TOKEN", 0);
        (String_receiver, "to_string", "literal:string", 0); (Ident_receiver, "split", "ident:environment", 1); (Call_receiver, "any", "chain:split", 1);
        (Ident_receiver, "as_bytes", "ident:expected", 1)];
    hm "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Ident_receiver, "starts_with", "ident:command", 0); (Ident_receiver, "starts_with", "ident:command", 0); (Try_receiver, "canonicalize", "try:cargo_bin", 0);
        (Ident_receiver, "path", "ident:workspace", 0); (Call_receiver, "canonicalize", "chain:path", 0); (Call_receiver, "tempdir_in", "assoc:new", 0);
        (Call_receiver, "env", "assoc:new", 0); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "arg", "chain:env", 0);
        (Call_receiver, "output", "chain:arg", 0); (Field_receiver, "success", "field:status", 0); (Ident_receiver, "starts_with", "ident:command", 0);
        (Ident_receiver, "join", "ident:workspace_path", 1); (Ident_receiver, "join", "ident:workspace_path", 1); (Ident_receiver, "path", "ident:home", 0);
        (Call_receiver, "join", "chain:path", 0); (String_receiver, "to_string", "literal:string", 1); (Ident_receiver, "uri", "ident:model", 1);
        (String_receiver, "to_string", "literal:string", 1); (String_receiver, "to_string", "literal:string", 1); (String_receiver, "to_string", "literal:string", 1);
        (Ident_receiver, "path", "ident:home", 1); (Call_receiver, "join", "chain:path", 1); (Call_receiver, "collect", "assoc:vars+turbofish", 0);
        (Ident_receiver, "remove", "ident:env", 1); (Ident_receiver, "path", "ident:home", 1); (Ident_receiver, "path", "ident:user_home", 1);
        (Call_receiver, "join", "chain:path", 1); (Ident_receiver, "insert", "ident:env", 1); (String_receiver, "into", "literal:string", 1);
        (Ident_receiver, "path", "ident:user_home", 1); (Call_receiver, "display", "chain:path", 1); (Call_receiver, "to_string", "chain:display", 1);
        (Ident_receiver, "entry", "ident:env", 1); (String_receiver, "into", "literal:string", 1); (Call_receiver, "or_default", "chain:entry", 1);
        (Ident_receiver, "display", "ident:workspace_path", 1); (Ident_receiver, "insert", "ident:env", 0); (String_receiver, "into", "literal:string", 0);
        (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "display", "chain:path", 0); (Call_receiver, "to_string", "chain:display", 0);
        (Ident_receiver, "insert", "ident:env", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "path", "ident:home", 0);
        (Call_receiver, "display", "chain:path", 0); (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "remove", "ident:env", 0);
        (Ident_receiver, "remove", "ident:env", 0); (Ident_receiver, "retain", "ident:env", 1); (Ident_receiver, "starts_with", "ident:key", 2);
        (Ident_receiver, "starts_with", "ident:key", 2); (Ident_receiver, "as_str", "ident:key", 2); (Ident_receiver, "insert", "ident:env", 1);
        (String_receiver, "into", "literal:string", 1); (Ident_receiver, "into", "ident:token", 1); (Ident_receiver, "insert", "ident:env", 1);
        (String_receiver, "into", "literal:string", 1); (Ident_receiver, "into", "ident:LEGACY_RESUME_TOKEN", 1); (Ident_receiver, "insert", "ident:env", 1);
        (String_receiver, "into", "literal:string", 1); (String_receiver, "into", "literal:string", 1); (String_receiver, "to_string", "literal:string", 0);
        (Ident_receiver, "path", "ident:home", 1); (Call_receiver, "join", "chain:path", 1); (Call_receiver, "join", "chain:join", 1);
        (Ident_receiver, "path", "ident:home", 1); (Call_receiver, "join", "chain:path", 1); (Call_receiver, "or_else", "assoc:hard_link", 1);
        (Ident_receiver, "path", "ident:home", 2); (Call_receiver, "join", "chain:path", 2); (Ident_receiver, "path", "ident:home", 2);
        (Call_receiver, "join", "chain:path", 2); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0);
        (Ident_receiver, "insert", "ident:env", 3); (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3);
        (Ident_receiver, "insert", "ident:env", 3); (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3);
        (Ident_receiver, "remove", "ident:env", 3); (Ident_receiver, "remove", "ident:env", 3); (Ident_receiver, "insert", "ident:env", 3);
        (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3); (Ident_receiver, "insert", "ident:env", 3);
        (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3); (Call_receiver, "env_clear", "assoc:new", 2);
        (Call_receiver, "envs", "chain:env_clear", 2); (Call_receiver, "current_dir", "chain:envs", 2); (Call_receiver, "args", "chain:current_dir", 2);
        (Call_receiver, "output", "chain:args", 2); (Field_receiver, "success", "field:status", 2); (Ident_receiver, "path", "ident:home", 3);
        (Call_receiver, "to_path_buf", "chain:path", 3); (Call_receiver, "try_into", "chain:to_path_buf", 3); (Ident_receiver, "state_db_path", "ident:sqlite", 3);
        (Ident_receiver, "extend", "ident:args", 2); (Array_receiver, "map", "literal:array", 2); (Ident_receiver, "extend", "ident:args", 2);
        (Array_receiver, "map", "literal:array", 2); (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "extend", "ident:args", 2);
        (Array_receiver, "map", "literal:array", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (Ident_receiver, "extend", "ident:args", 3);
        (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push", "ident:args", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push", "ident:args", 3);
        (String_receiver, "into", "literal:string", 3); (Ident_receiver, "push_front", "ident:steps", 3); (Ident_receiver, "push", "ident:args", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "extend", "ident:args", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "strip_prefix", "ident:command", 2); (Ident_receiver, "push", "ident:args", 3); (Ident_receiver, "into", "ident:action", 3);
        (Ident_receiver, "push_back", "ident:steps", 3); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3);
        (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "push_back", "ident:steps", 3); (Ident_receiver, "remove", "ident:env", 2); (Ident_receiver, "push_back", "ident:steps", 2);
        (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "extend", "ident:args", 2);
        (Ident_receiver, "into", "ident:command", 2); (String_receiver, "into", "literal:string", 2); (Ident_receiver, "path", "ident:home", 3);
        (Call_receiver, "join", "chain:path", 3); (Ident_receiver, "join", "ident:sessions", 3); (Ident_receiver, "push_back", "ident:steps", 3);
        (Ident_receiver, "push_back", "ident:steps", 3); (Ident_receiver, "push_back", "ident:steps", 2); (Ident_receiver, "insert", "ident:env", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (Ident_receiver, "clone", "ident:codex", 2);
        (Ident_receiver, "as_os_str", "ident:program", 1); (Ident_receiver, "writer_sender", "ident:session", 1); (Ident_receiver, "recv", "ident:stdout", 4);
        (Ident_receiver, "front", "ident:steps", 4); (Call_receiver, "is_some_and", "chain:front", 4); (Ident_receiver, "send", "ident:writer", 5);
        (String_receiver, "to_vec", "literal:string", 5); (Ident_receiver, "push_str", "ident:output", 3); (Ident_receiver, "process", "ident:screen", 3);
        (Ident_receiver, "contains", "ident:output", 4); (Ident_receiver, "is_empty", "ident:query", 4); (Ident_receiver, "contains", "ident:output", 4);
        (Ident_receiver, "send", "ident:writer", 5); (Ident_receiver, "to_vec", "ident:reply", 5); (Ident_receiver, "rfind", "ident:output", 3);
        (Call_receiver, "is_none_or", "chain:rfind", 3); (Index_receiver, "contains", "index:output", 3); (Ident_receiver, "screen", "ident:screen", 3);
        (Call_receiver, "contents", "chain:screen", 3); (Call_receiver, "chars", "chain:contents", 3); (Call_receiver, "filter", "chain:chars", 3);
        (Ident_receiver, "is_whitespace", "ident:c", 3); (Call_receiver, "collect", "chain:filter", 3); (Ident_receiver, "front", "ident:steps", 3);
        (Ident_receiver, "contains", "ident:text", 3); (Ident_receiver, "screen", "ident:screen", 5); (Call_receiver, "contents", "chain:screen", 5);
        (Ident_receiver, "contains", "ident:initial_agents_screen", 5); (Ident_receiver, "screen", "ident:screen", 4); (Call_receiver, "contents", "chain:screen", 4);
        (Call_receiver, "split_whitespace", "chain:contents", 4); (Call_receiver, "any", "chain:split_whitespace", 4); (Call_receiver, "is_ok", "assoc:from_string", 5);
        (Ident_receiver, "contains", "ident:output", 5); (Call_receiver, "is_ok_and", "assoc:read", 5); (Ident_receiver, "contains", "ident:text", 5);
        (Ident_receiver, "path", "ident:home", 5); (Call_receiver, "join", "chain:path", 5); (Index_receiver, "is_null", "index:chained", 6);
        (Call_receiver, "env_clear", "assoc:new", 5); (Call_receiver, "envs", "chain:env_clear", 5); (Call_receiver, "current_dir", "chain:envs", 5);
        (Call_receiver, "args", "chain:current_dir", 5); (Call_receiver, "kill_on_drop", "chain:args", 5); (Call_receiver, "output", "chain:kill_on_drop", 5);
        (Field_receiver, "success", "field:status", 5); (Ident_receiver, "send", "ident:writer", 5); (Ident_receiver, "to_vec", "ident:input", 5);
        (Ident_receiver, "pop_front", "ident:steps", 4); (Ident_receiver, "clear", "ident:output", 4); (Ident_receiver, "is_empty", "ident:steps", 3);
        (Ident_receiver, "contains", "ident:text", 3); (Ident_receiver, "path", "ident:home", 5); (Call_receiver, "join", "chain:path", 5);
        (Call_receiver, "is_dir", "chain:join", 5); (Ident_receiver, "matches", "ident:text", 5); (Call_receiver, "count", "chain:matches", 5);
        (Ident_receiver, "split_once", "ident:text", 5); (Call_receiver, "is_some_and", "chain:split_once", 5); (Ident_receiver, "contains", "ident:before", 5);
        (Ident_receiver, "screen", "ident:screen", 5); (Call_receiver, "contents", "chain:screen", 5); (Ident_receiver, "path", "ident:home", 5);
        (Call_receiver, "join", "chain:path", 5); (Ident_receiver, "contains", "ident:config", 5); (Ident_receiver, "screen", "ident:screen", 5);
        (Call_receiver, "contents", "chain:screen", 5); (Macro_receiver, "replace", "macro:format", 5); (Ident_receiver, "to_string_lossy", "ident:workspace_path", 5);
        (Call_receiver, "replace", "chain:replace", 5); (Ident_receiver, "path", "ident:home", 5); (Call_receiver, "to_string_lossy", "chain:path", 5);
        (Call_receiver, "replace", "chain:replace", 5); (Call_receiver, "replace", "chain:replace", 5); (Call_receiver, "replace", "chain:replace", 5);
        (Ident_receiver, "lines", "ident:transition", 5); (Call_receiver, "map", "chain:lines", 5); (Call_receiver, "collect", "chain:map+turbofish", 5);
        (Call_receiver, "join", "turbofish-call:collect", 5); (Ident_receiver, "parent", "ident:snapshot", 6); (Call_receiver, "context", "chain:parent", 6);
        (Ident_receiver, "as_ref", "ident:existing_daemon", 5); (Call_receiver, "context", "chain:as_ref", 5); (Ident_receiver, "contains", "ident:text", 6);
        (Ident_receiver, "contains", "ident:text", 6); (Ident_receiver, "path", "ident:home", 7); (Call_receiver, "join", "chain:path", 7);
        (Ident_receiver, "contains", "ident:text", 5); (Ident_receiver, "path", "ident:home", 5); (Call_receiver, "join", "chain:path", 5);
        (Call_receiver, "exists", "chain:join", 5); (Ident_receiver, "screen", "ident:screen", 5); (Call_receiver, "contents", "chain:screen", 5);
        (Ident_receiver, "split_whitespace", "ident:status", 5); (Call_receiver, "find", "chain:split_whitespace", 5); (Call_receiver, "is_ok", "assoc:from_string", 5);
        (Ident_receiver, "exists", "ident:pid_file", 5); (Ident_receiver, "to_str", "ident:codex", 5); (Call_receiver, "context", "chain:to_str", 5);
        (Array_receiver, "map", "literal:array", 5); (Ident_receiver, "encode", "ident:STANDARD", 5); (Call_receiver, "join", "chain:map", 5);
        (Ident_receiver, "encode", "ident:STANDARD", 5); (Ident_receiver, "to_str", "ident:workspace_path", 5); (Call_receiver, "context", "chain:to_str", 5);
        (Ident_receiver, "as_str", "ident:restore", 5); (Ident_receiver, "send", "ident:writer", 6); (Ident_receiver, "as_bytes", "ident:input", 6);
        (Call_receiver, "to_vec", "chain:as_bytes", 6); (Ident_receiver, "split_once", "ident:output", 7); (Ident_receiver, "split_once", "ident:tail", 7);
        (Ident_receiver, "rsplit_once", "ident:frame", 8); (Call_receiver, "context", "chain:rsplit_once", 8); (Ident_receiver, "split_once", "ident:body", 8);
        (Call_receiver, "context", "chain:split_once", 8); (Ident_receiver, "strip_prefix", "ident:owner", 8); (Call_receiver, "context", "chain:strip_prefix", 8);
        (Try_receiver, "parse", "try:context+turbofish", 8); (Ident_receiver, "split_once", "ident:time", 8); (Call_receiver, "context", "chain:split_once", 8);
        (Call_receiver, "timestamp", "assoc:now", 8); (Call_receiver, "abs_diff", "chain:timestamp", 8); (Ident_receiver, "parse", "ident:time+turbofish", 8);
        (Ident_receiver, "clear", "ident:output", 8); (Ident_receiver, "recv", "ident:stdout", 7); (Await_receiver, "context", "await", 7);
        (Ident_receiver, "process", "ident:screen", 7); (Ident_receiver, "push_str", "ident:output", 7); (Ident_receiver, "exists", "ident:pid_file", 5);
        (Ident_receiver, "as_ref", "ident:existing_daemon", 5); (Call_receiver, "context", "chain:as_ref", 5); (Ident_receiver, "path", "ident:home", 5);
        (Call_receiver, "join", "chain:path", 5); (Call_receiver, "exists", "chain:join", 5); (Ident_receiver, "path", "ident:home", 5);
        (Call_receiver, "join", "chain:path", 5); (Call_receiver, "exists", "chain:join", 5); (Ident_receiver, "exists", "ident:pid_file", 5);
        (Ident_receiver, "exists", "ident:pid_file", 5); (Ident_receiver, "screen", "ident:screen", 6); (Call_receiver, "contents", "chain:screen", 6);
        (Ident_receiver, "lines", "ident:contents", 6); (Call_receiver, "find", "chain:lines", 6); (Ident_receiver, "contains", "ident:line", 6);
        (Call_receiver, "context", "chain:find", 6); (Ident_receiver, "trim", "ident:warning", 6); (Ident_receiver, "screen", "ident:screen", 2);
        (Call_receiver, "contents", "chain:screen", 2); (Ident_receiver, "with_context", "ident:result", 1); (Ident_receiver, "front", "ident:steps", 1);
        (Call_receiver, "map_or", "chain:front", 1); (Ident_receiver, "screen", "ident:screen", 1); (Call_receiver, "contents", "chain:screen", 1);
        (Ident_receiver, "terminate", "ident:session", 1); (Call_receiver, "env_clear", "assoc:new", 0); (Call_receiver, "envs", "chain:env_clear", 0);
        (Call_receiver, "args", "chain:envs", 0); (Call_receiver, "output", "chain:args", 0); (Ident_receiver, "terminate", "ident:session", 0);
        (Ident_receiver, "as_slice", "ident:requests", 1); (Ident_receiver, "len", "ident:requests", 2); (Ident_receiver, "message_input_texts", "ident:after", 1);
        (Call_receiver, "iter", "chain:message_input_texts", 1); (Call_receiver, "any", "chain:iter", 1); (Call_receiver, "codex_home", "assoc:default", 1);
        (Ident_receiver, "path", "ident:home", 1); (Call_receiver, "to_path_buf", "chain:path", 1); (Call_receiver, "cli_overrides", "chain:codex_home", 1);
        (String_receiver, "into", "literal:string", 1); (String_receiver, "into", "literal:string", 1); (Call_receiver, "build", "chain:cli_overrides", 1);
        (Field_receiver, "value", "field:web_search_mode", 1); (Ident_receiver, "body_json", "ident:request", 2); (Index_receiver, "as_array", "index:body", 2);
        (Call_receiver, "context", "chain:as_array", 2); (Try_receiver, "iter", "try:context", 2); (Call_receiver, "find", "chain:iter", 2);
        (Ident_receiver, "map", "ident:search", 2); (Ident_receiver, "as_ref", "ident:expected", 2); (Field_receiver, "success", "field:status", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hm "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Ident_receiver, "env", "ident:cmd", 0)];

    (* cli/tests/debug_models.rs *)
    hm "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Ident_receiver, "env", "ident:cmd", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hm "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Call_receiver, "and", "assoc:given", 1); (Call_receiver, "respond_with", "chain:and", 1); (Call_receiver, "insert_header", "assoc:new", 1);
        (Call_receiver, "mount", "chain:respond_with", 1); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0);
        (Ident_receiver, "uri", "ident:server", 0)];
    hm "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Ident_receiver, "current_dir", "ident:command", 0); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "env", "chain:current_dir", 0);
        (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "stdin", "chain:env", 0); (Ident_receiver, "env_remove", "ident:command", 1)];
    hm "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Call_receiver, "args", "assoc:new", 0); (Call_receiver, "env", "chain:args", 0); (Call_receiver, "stdin", "chain:env", 0);
        (Call_receiver, "output", "chain:stdin", 0); (Call_receiver, "context", "chain:output", 0); (Call_receiver, "context", "assoc:from_slice", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hm "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Ident_receiver, "path", "ident:root", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "path", "ident:root", 0);
        (Call_receiver, "join", "chain:path", 0); (Call_receiver, "env", "assoc:new", 1); (Call_receiver, "arg", "chain:env", 1);
        (Call_receiver, "output", "chain:arg", 1); (Field_receiver, "success", "field:status", 1); (Call_receiver, "is_err", "assoc:hard_link", 0);
        (Ident_receiver, "path", "ident:root", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "join", "ident:workspace", 0);
        (Ident_receiver, "path", "ident:root", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "join", "ident:workspace", 0);
        (Ident_receiver, "join", "ident:home", 0); (Ident_receiver, "join", "ident:bin", 2); (Ident_receiver, "join", "ident:bin", 1);
        (Ident_receiver, "join", "ident:bin", 0); (Call_receiver, "chain", "assoc:once", 0); (Call_receiver, "unwrap_or_default", "assoc:var_os", 0)];
    hm "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Ident_receiver, "current_dir", "ident:command", 0); (Call_receiver, "env", "chain:current_dir", 0); (Call_receiver, "env", "chain:env", 0);
        (Field_receiver, "path", "field:root", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0); (Field_receiver, "join", "field:workspace", 0);
        (Call_receiver, "env", "chain:env", 0); (Field_receiver, "join", "field:home", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env", "chain:env_remove", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "timeout", "chain:env", 0)];

    (* cli/tests/exec_server.rs *)
    hm "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Ident_receiver, "env", "ident:cmd", 0)];
    hm "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0); (Call_receiver, "respond_with", "chain:and", 0);
        (Call_receiver, "set_body_json", "assoc:new", 0); (Call_receiver, "expect", "chain:respond_with", 0); (Call_receiver, "mount", "chain:expect", 0);
        (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "uri", "ident:config_server", 0);
        (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0); (Call_receiver, "and", "assoc:given", 0);
        (Call_receiver, "and", "chain:and", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0);
        (Call_receiver, "with_priority", "chain:respond_with", 0); (Call_receiver, "up_to_n_times", "chain:with_priority", 0); (Call_receiver, "expect", "chain:up_to_n_times", 0);
        (Call_receiver, "mount", "chain:expect", 0); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "respond_with", "chain:and", 0);
        (Call_receiver, "with_priority", "chain:respond_with", 0); (Call_receiver, "expect", "chain:with_priority", 0); (Call_receiver, "mount", "chain:expect", 0);
        (Call_receiver, "and", "assoc:given", 2); (Call_receiver, "and", "chain:and", 2); (Call_receiver, "respond_with", "chain:and", 2);
        (Call_receiver, "with_priority", "chain:respond_with", 2); (Call_receiver, "up_to_n_times", "chain:with_priority", 2); (Call_receiver, "expect", "chain:up_to_n_times", 2);
        (Call_receiver, "mount", "chain:expect", 2); (Call_receiver, "set_body_json", "assoc:new", 1); (Ident_receiver, "set_delay", "ident:response", 2);
        (Call_receiver, "and", "assoc:given", 1); (Call_receiver, "and", "chain:and", 1); (Call_receiver, "respond_with", "chain:and", 1);
        (Call_receiver, "with_priority", "chain:respond_with", 1); (Call_receiver, "expect", "chain:with_priority", 1); (Call_receiver, "mount", "chain:expect", 1);
        (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "respond_with", "chain:and", 0); (Ident_receiver, "send", "ident:credential_change_tx", 1); (Call_receiver, "set_body_json", "assoc:new", 1);
        (Call_receiver, "with_priority", "chain:respond_with", 0); (Call_receiver, "up_to_n_times", "chain:with_priority", 0); (Call_receiver, "expect", "chain:up_to_n_times", 0);
        (Call_receiver, "mount", "chain:expect", 0); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "and", "chain:and", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "with_priority", "chain:respond_with", 0);
        (Call_receiver, "expect", "chain:with_priority", 0); (Call_receiver, "mount", "chain:expect", 0); (Ident_receiver, "current_dir", "ident:command", 0);
        (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "env", "chain:current_dir", 0); (Ident_receiver, "path", "ident:home", 0);
        (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "env", "chain:env_remove", 0); (Ident_receiver, "uri", "ident:auth_server", 0);
        (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env", "chain:env_remove", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "args", "chain:env", 0); (Ident_receiver, "uri", "ident:registry", 0);
        (Call_receiver, "kill_on_drop", "chain:args", 0); (Ident_receiver, "output", "ident:command", 0); (Ident_receiver, "is_ok", "ident:result", 0);
        (Ident_receiver, "received_requests", "ident:auth_server", 0); (Await_receiver, "map", "await", 0); (Ident_receiver, "len", "ident:requests", 0);
        (Ident_receiver, "try_recv", "ident:credential_change_rx", 0); (Ident_receiver, "is_ok", "ident:credential_update", 0); (Try_receiver, "context", "try:credential_update", 0);
        (Field_receiver, "success", "field:status", 0); (Ident_receiver, "verify", "ident:registry", 0); (Ident_receiver, "verify", "ident:auth_server", 0);
        (Ident_receiver, "verify", "ident:config_server", 0); (Ident_receiver, "received_requests", "ident:registry", 0); (Await_receiver, "context", "await", 0);
        (Try_receiver, "len", "try:context", 0)];
    hm "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Ident_receiver, "accept", "ident:listener", 0); (Await_receiver, "context", "await", 0); (Await_receiver, "context", "await", 0);
        (Try_receiver, "map_err", "try:context", 0)];
    hm "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Ident_receiver, "received_requests", "ident:registry", 0); (Await_receiver, "context", "await", 0); (Ident_receiver, "iter", "ident:requests", 0);
        (Call_receiver, "find", "chain:iter", 0); (Field_receiver, "path", "field:url", 0); (Call_receiver, "ends_with", "chain:path", 0);
        (Call_receiver, "context", "chain:find", 0); (Index_receiver, "clone", "index:body", 0); (Call_receiver, "map_err", "assoc:from_value", 0)];
    hm "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Ident_receiver, "next", "ident:environment", 2); (Ident_receiver, "send", "ident:harness", 3); (Ident_receiver, "next", "ident:harness", 2);
        (Ident_receiver, "send", "ident:environment", 3)];
    hm "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Ident_receiver, "push", "ident:encoded", 0); (Ident_receiver, "write_all", "ident:stdin", 0); (Ident_receiver, "flush", "ident:stdin", 0)];
    hm "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Ident_receiver, "read_line", "ident:stdout", 1); (Index_receiver, "as_i64", "index:message", 1); (Ident_receiver, "get", "ident:message", 2);
        (Call_receiver, "is_none", "chain:get", 2)];
    hm "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Ident_receiver, "iter", "ident:payloads", 0); (Call_receiver, "flat_map", "chain:iter", 0); (Index_receiver, "as_array", "index:payload", 0);
        (Call_receiver, "into_iter", "chain:as_array", 0); (Call_receiver, "flatten", "chain:into_iter", 0); (Call_receiver, "flat_map", "chain:flat_map", 0);
        (Index_receiver, "as_array", "index:resource", 0); (Call_receiver, "into_iter", "chain:as_array", 0); (Call_receiver, "flatten", "chain:into_iter", 0);
        (Call_receiver, "flat_map", "chain:flat_map", 0); (Index_receiver, "as_array", "index:scope", 0); (Call_receiver, "into_iter", "chain:as_array", 0);
        (Call_receiver, "flatten", "chain:into_iter", 0); (Call_receiver, "filter", "chain:flat_map", 0); (Index_receiver, "as_str", "index:metric", 0);
        (Call_receiver, "flat_map", "chain:filter", 0); (Array_receiver, "into_iter", "literal:array", 1); (Call_receiver, "find_map", "chain:into_iter", 1);
        (Index_receiver, "as_array", "index:chained", 1); (Call_receiver, "into_iter", "chain:find_map", 1); (Call_receiver, "flatten", "chain:into_iter", 1);
        (Call_receiver, "any", "chain:flat_map", 0); (Index_receiver, "as_array", "index:point", 1); (Call_receiver, "map", "chain:as_array", 1);
        (Call_receiver, "unwrap_or_default", "chain:map", 1); (Ident_receiver, "len", "ident:actual_attributes", 1); (Ident_receiver, "len", "ident:attributes", 1);
        (Ident_receiver, "iter", "ident:attributes", 1); (Call_receiver, "all", "chain:iter", 1); (Ident_receiver, "iter", "ident:actual_attributes", 2);
        (Call_receiver, "any", "chain:iter", 2); (Index_receiver, "as_str", "index:actual", 3); (Index_receiver, "as_str", "index:chained", 3);
        (Index_receiver, "as_i64", "index:point", 1); (Call_receiver, "or_else", "chain:as_i64", 1); (Index_receiver, "as_str", "index:point", 1);
        (Try_receiver, "parse", "try:as_str", 1); (Call_receiver, "ok", "chain:parse", 1); (Ident_receiver, "is_none_or", "ident:value", 1)];

    (* cli/tests/features.rs *)
    hm "cli/tests/features.rs" "codex_command" 22 false
      [(Ident_receiver, "env", "ident:cmd", 0)];

    (* cli/tests/login.rs *)
    hm "cli/tests/login.rs" "codex_command" 33 false
      [(Ident_receiver, "env", "ident:cmd", 0)];
    hm "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Ident_receiver, "env_remove", "ident:command", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env", "chain:env_remove", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0)];
    hm "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Ident_receiver, "join", "ident:codex_home", 0)];
    hm "cli/tests/login.rs" "read_auth_json" 59 false
      [(Ident_receiver, "join", "ident:codex_home", 0)];

    (* cli/tests/marketplace_add.rs *)
    hm "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Ident_receiver, "env", "ident:cmd", 0)];
    hm "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:source", 0);
        (Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:source", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hm "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Ident_receiver, "env", "ident:cmd", 0)];
    hm "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hm "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Call_receiver, "join", "call:marketplace_install_root", 0); (Ident_receiver, "join", "ident:root", 0); (Ident_receiver, "join", "ident:root", 0);
        (Ident_receiver, "join", "ident:root", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hm "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Ident_receiver, "env", "ident:cmd", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hm "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Ident_receiver, "env", "ident:cmd", 0)];

    (* cli/tests/mcp_list.rs *)
    hm "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Ident_receiver, "env", "ident:cmd", 0)];
    hm "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Ident_receiver, "insert", "ident:servers", 0); (String_receiver, "to_string", "literal:string", 0); (Call_receiver, "replace_mcp_servers", "assoc:new", 0);
        (Call_receiver, "apply_blocking", "chain:replace_mcp_servers", 0)];

    (* cli/tests/mcp_login.rs *)
    hm "cli/tests/mcp_login.rs" "new" 41 true
      [];
    hm "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Ident_receiver, "uri", "ident:server", 0); (Ident_receiver, "map", "ident:client_secret", 0); (Call_receiver, "unwrap_or_default", "chain:map", 0);
        (Ident_receiver, "is_empty", "ident:scopes", 0); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0);
        (Ident_receiver, "mount_oauth", "ident:fixture", 0)];
    hm "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Call_receiver, "and", "assoc:given", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0);
        (Field_receiver, "uri", "field:server", 1); (Field_receiver, "uri", "field:server", 1); (Ident_receiver, "is_some", "ident:client_secret", 1);
        (Call_receiver, "mount", "chain:respond_with", 0); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "into_owned", "assoc:parse", 1); (Call_receiver, "collect", "chain:into_owned", 1); (Ident_receiver, "get", "ident:body", 1);
        (Call_receiver, "map", "chain:get", 1); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0);
        (Call_receiver, "mount", "chain:respond_with", 0)];
    hm "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Field_receiver, "uri", "field:server", 0); (Ident_receiver, "push_str", "ident:challenge", 1); (Call_receiver, "and", "assoc:given", 0);
        (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "insert_header", "assoc:new", 0); (Call_receiver, "mount", "chain:respond_with", 0);
        (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0);
        (Call_receiver, "mount", "chain:respond_with", 0)];
    hm "cli/tests/mcp_login.rs" "start" 136 true
      [(Call_receiver, "kill_on_drop", "assoc:new", 0); (Call_receiver, "current_dir", "chain:kill_on_drop", 0); (Field_receiver, "path", "field:home", 0);
        (Call_receiver, "env", "chain:current_dir", 0); (Field_receiver, "path", "field:home", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "args", "chain:env", 0); (Call_receiver, "stdin", "chain:args", 0);
        (Call_receiver, "stdout", "chain:stdin", 0); (Call_receiver, "stderr", "chain:stdout", 0); (Call_receiver, "spawn", "chain:stderr", 0);
        (Field_receiver, "take", "field:stdout", 0); (Call_receiver, "context", "chain:take", 0); (Field_receiver, "take", "field:stderr", 2);
        (Ident_receiver, "take", "ident:stderr_pipe", 3); (Call_receiver, "read_to_string", "chain:take", 3); (Ident_receiver, "context", "ident:error", 2)];
    hm "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Ident_receiver, "read_line", "ident:stdout", 2); (Ident_receiver, "push_str", "ident:transcript", 2); (Ident_receiver, "starts_with", "ident:line", 2);
        (Ident_receiver, "trim", "ident:line", 3); (Await_receiver, "context", "await", 0)];
    hm "cli/tests/mcp_login.rs" "callback" 201 false
      [(Field_receiver, "query_pairs", "field:authorization_url", 0); (Call_receiver, "into_owned", "chain:query_pairs", 0); (Call_receiver, "collect", "chain:into_owned", 0);
        (Ident_receiver, "query_pairs_mut", "ident:callback", 0); (Call_receiver, "append_pair", "chain:query_pairs_mut", 0); (Call_receiver, "append_pair", "chain:append_pair", 0);
        (Call_receiver, "append_pair", "chain:append_pair", 0)];
    hm "cli/tests/mcp_login.rs" "finish" 212 true
      [(Field_receiver, "wait_with_output", "field:child", 1); (Field_receiver, "read_to_string", "field:stdout", 1); (Await_receiver, "context", "await", 0);
        (Field_receiver, "into_bytes", "field:transcript", 0)];
    hm "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Ident_receiver, "start", "ident:fixture", 0); (Field_receiver, "to_string", "field:authorization_url", 0); (Field_receiver, "query_pairs", "field:authorization_url", 0);
        (Call_receiver, "into_owned", "chain:query_pairs", 0); (Call_receiver, "collect", "chain:into_owned", 0); (Ident_receiver, "get", "ident:params", 0);
        (Call_receiver, "map", "chain:get", 0); (Ident_receiver, "callback", "ident:login", 0); (Field_receiver, "as_mut", "field:stdin", 0);
        (Call_receiver, "context", "chain:as_mut", 0); (Try_receiver, "write_all", "try:context", 0); (Macro_receiver, "as_bytes", "macro:format", 0);
        (Ident_receiver, "finish", "ident:login", 0); (Field_receiver, "success", "field:status", 0); (Ident_receiver, "contains", "ident:stdout", 1);
        (Ident_receiver, "contains", "ident:stderr", 1); (Ident_receiver, "replace", "ident:stdout", 1); (Ident_receiver, "contains", "ident:stderr", 0);
        (Field_receiver, "received_requests", "field:server", 0); (Await_receiver, "context", "await", 0); (Ident_receiver, "iter", "ident:requests", 0);
        (Call_receiver, "filter", "chain:iter", 0); (Field_receiver, "path", "field:url", 0); (Call_receiver, "collect", "chain:filter", 0);
        (Ident_receiver, "len", "ident:tokens", 0); (Call_receiver, "into_owned", "assoc:parse", 0); (Call_receiver, "collect", "chain:into_owned", 0);
        (Ident_receiver, "remove", "ident:exchange", 0); (Call_receiver, "context", "chain:remove", 0); (Paren_receiver, "contains", "paren:range", 0);
        (Ident_receiver, "len", "ident:verifier", 0); (Index_receiver, "is_empty", "index:params", 0); (String_receiver, "to_string", "literal:string", 0);
        (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0);
        (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0);
        (Index_receiver, "clone", "index:params", 0); (String_receiver, "to_string", "literal:string", 0); (Field_receiver, "clone", "field:issuer", 0);
        (Ident_receiver, "insert", "ident:expected_exchange", 1); (String_receiver, "to_string", "literal:string", 1); (Ident_receiver, "to_string", "ident:client_secret", 1);
        (Field_receiver, "path", "field:home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "into_values", "ident:credentials", 0);
        (Call_receiver, "collect", "chain:into_values+turbofish", 0)];

    (* cli/tests/plugin_cli.rs *)
    hm "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Ident_receiver, "display", "ident:root", 0); (Ident_receiver, "len", "ident:MARKETPLACE_HEADER", 0)];
    hm "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Ident_receiver, "env", "ident:cmd", 0); (Ident_receiver, "env", "ident:cmd", 0)];
    hm "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Ident_receiver, "current_dir", "ident:cmd", 0)];
    hm "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hm "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Ident_receiver, "join", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Ident_receiver, "join", "ident:source", 0); (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "join", "ident:source", 0);
        (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "join", "ident:source", 0);
        (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "join", "ident:source", 0);
        (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0)];
    hm "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hm "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hm "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:source", 0); (Ident_receiver, "path", "ident:source", 0);
        (Call_receiver, "to_string_lossy", "chain:path", 0); (Call_receiver, "into_owned", "chain:to_string_lossy", 0); (Ident_receiver, "path", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:source", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:source", 0); (Ident_receiver, "path", "ident:source", 0);
        (Call_receiver, "to_string_lossy", "chain:path", 0); (Call_receiver, "into_owned", "chain:to_string_lossy", 0); (Ident_receiver, "path", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:source", 0); (Call_receiver, "to_string_lossy", "chain:path", 0);
        (Call_receiver, "into_owned", "chain:to_string_lossy", 0); (Ident_receiver, "path", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:source", 0); (Call_receiver, "join", "chain:path", 0);
        (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "path", "ident:source", 0); (Call_receiver, "join", "chain:path", 0);
        (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "path", "ident:source", 0);
        (Call_receiver, "to_string_lossy", "chain:path", 0); (Call_receiver, "into_owned", "chain:to_string_lossy", 0); (Ident_receiver, "path", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0); (Call_receiver, "join", "chain:join", 0);
        (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "display", "ident:bundled_root", 0); (Call_receiver, "to_string", "chain:display", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:cache_home", 0); (Call_receiver, "join", "chain:path", 0);
        (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0);
        (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "display", "ident:runtime_root", 0); (Call_receiver, "to_string", "chain:display", 0);
        (Ident_receiver, "path", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0);
        (Call_receiver, "join", "chain:join", 0); (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "display", "ident:custom_root", 0);
        (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "path", "ident:codex_home", 0)];
    hm "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Ident_receiver, "join", "ident:codex_home", 0); (Ident_receiver, "lines", "ident:config", 0); (Ident_receiver, "starts_with", "ident:line", 1);
        (Ident_receiver, "push", "ident:rewritten", 2); (Ident_receiver, "join", "ident:rewritten", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0)];
    hm "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0)];
    hm "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Ident_receiver, "failure", "ident:assert", 0); (Call_receiver, "stderr", "chain:failure", 0); (Call_receiver, "stderr", "chain:stderr", 0);
        (Call_receiver, "stderr", "chain:stderr", 0); (Ident_receiver, "display", "ident:source", 0); (Call_receiver, "to_string", "chain:display", 0);
        (Call_receiver, "stderr", "chain:stderr", 0)];
    hm "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Ident_receiver, "failure", "ident:assert", 0); (Call_receiver, "stderr", "chain:failure", 0); (Call_receiver, "stderr", "chain:stderr", 0);
        (Call_receiver, "stderr", "chain:stderr", 0); (Ident_receiver, "display", "ident:source", 0); (Call_receiver, "to_string", "chain:display", 0);
        (Call_receiver, "stderr", "chain:stderr", 0)];
    hm "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Paren_receiver, "map", "paren:range", 0); (Call_receiver, "collect", "chain:map+turbofish", 0); (Ident_receiver, "path", "ident:source", 0);
        (Macro_receiver, "to_string", "macro:json", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Try_receiver, "args", "try:codex_command", 0);
        (Call_receiver, "args", "chain:args", 0); (Call_receiver, "assert", "chain:args", 0); (Call_receiver, "success", "chain:assert", 0);
        (Ident_receiver, "get_output", "ident:complete", 0); (Field_receiver, "len", "field:stdout", 0); (Call_receiver, "env", "assoc:new", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "env", "chain:env", 0); (Ident_receiver, "path", "ident:codex_home", 0);
        (Call_receiver, "current_dir", "chain:env", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "args", "chain:current_dir", 0);
        (Call_receiver, "args", "chain:args", 0); (Call_receiver, "stdout", "chain:args", 0); (Call_receiver, "stderr", "chain:stdout", 0);
        (Call_receiver, "spawn", "chain:stderr", 0); (Field_receiver, "take", "field:stdout", 0); (Call_receiver, "context", "chain:take", 0);
        (Ident_receiver, "read_exact", "ident:stdout", 0); (Ident_receiver, "wait_with_output", "ident:child", 0); (Field_receiver, "success", "field:status", 0);
        (Try_receiver, "contains", "try:from_utf8", 0)];
    hm "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Ident_receiver, "set_size", "ident:header", 1); (Ident_receiver, "len", "ident:contents", 1); (Ident_receiver, "set_mode", "ident:header", 1);
        (Ident_receiver, "set_cksum", "ident:header", 1); (Ident_receiver, "append_data", "ident:archive", 1); (Ident_receiver, "as_bytes", "ident:contents", 1);
        (Ident_receiver, "into_inner", "ident:archive", 0); (Try_receiver, "finish", "try:into_inner", 0)];
    hm "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "uri", "ident:server", 0);
        (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "account_id", "assoc:new", 0); (Call_receiver, "chatgpt_account_id", "chain:account_id", 0);
        (Ident_receiver, "uri", "ident:server", 2); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "and", "chain:and", 0); (Call_receiver, "and", "chain:and", 0); (Call_receiver, "respond_with", "chain:and", 0);
        (Call_receiver, "set_body_json", "assoc:new", 0); (Ident_receiver, "clone", "ident:plugin", 1); (Call_receiver, "mount", "chain:respond_with", 0)];
    hm "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Field_receiver, "path", "field:home", 0); (Try_receiver, "join", "try:canonicalize_existing_preserving_symlinks", 0); (Call_receiver, "join", "chain:join", 0);
        (Ident_receiver, "to_string", "ident:manifest", 0); (Field_receiver, "path", "field:home", 0); (Call_receiver, "join", "chain:path", 0);
        (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "join", "ident:source", 0); (Call_receiver, "join", "chain:join", 0);
        (Call_receiver, "join", "chain:join", 0); (Ident_receiver, "to_string", "ident:manifest", 0); (Ident_receiver, "join", "ident:source", 2);
        (Call_receiver, "join", "chain:join", 2)];
    hm "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Call_receiver, "current_dir", "assoc:new", 0); (Field_receiver, "path", "field:home", 0); (Call_receiver, "env", "chain:current_dir", 0);
        (Field_receiver, "path", "field:home", 0); (Call_receiver, "env", "chain:env", 0); (Field_receiver, "path", "field:home", 0);
        (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env", "chain:env_remove", 0); (Call_receiver, "args", "chain:env", 0); (Call_receiver, "output", "chain:args", 0)];
    hm "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Ident_receiver, "run", "ident:self", 0); (Field_receiver, "success", "field:status", 0)];
    hm "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hm "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hm "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Ident_receiver, "next", "ident:websocket", 0); (Await_receiver, "context", "await", 0); (Ident_receiver, "to_text", "ident:initialize", 0);
        (Ident_receiver, "send", "ident:websocket", 0); (Ident_receiver, "to_string", "ident:initialized_response", 0); (Call_receiver, "into", "chain:to_string", 0);
        (Ident_receiver, "next", "ident:websocket", 0); (Await_receiver, "context", "await", 0); (Ident_receiver, "to_text", "ident:initialized", 0);
        (Ident_receiver, "next", "ident:websocket", 0); (Await_receiver, "context", "await", 0); (Ident_receiver, "to_text", "ident:request", 0);
        (Ident_receiver, "send", "ident:websocket", 0); (Ident_receiver, "to_string", "ident:result", 0); (Call_receiver, "into", "chain:to_string", 0);
        (Ident_receiver, "next", "ident:websocket", 2); (Await_receiver, "context", "await", 2); (Ident_receiver, "to_text", "ident:rpc", 2);
        (Index_receiver, "clone", "index:rpc", 2); (Ident_receiver, "send", "ident:websocket", 2); (Ident_receiver, "to_string", "ident:reply", 2);
        (Call_receiver, "into", "chain:to_string", 2)];
    hm "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0); (Ident_receiver, "local_addr", "ident:listener", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "to_path_buf", "chain:path", 0); (Ident_receiver, "accept", "ident:listener", 1);
        (Ident_receiver, "as_path", "ident:server_home", 1); (Ident_receiver, "as_str", "ident:endpoint", 1); (Ident_receiver, "as_str", "ident:endpoint", 1);
        (Call_receiver, "env", "assoc:new", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "env", "chain:env", 0);
        (Call_receiver, "args", "chain:env", 0); (Call_receiver, "args", "chain:args", 0); (Ident_receiver, "then_some", "ident:resume", 0);
        (Call_receiver, "args", "chain:args", 0); (Call_receiver, "output", "chain:args", 0); (Await_receiver, "with_context", "await", 0);
        (Call_receiver, "into_owned", "assoc:from_utf8_lossy", 0)];
    hm "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Ident_receiver, "try_exists", "ident:socket_path", 1)];
    hm "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "try_into", "chain:path", 0); (Ident_receiver, "path", "ident:codex_home", 0);
        (Ident_receiver, "as_path", "ident:socket_path", 0); (Call_receiver, "parent", "chain:as_path", 0); (Call_receiver, "context", "chain:parent", 0);
        (Ident_receiver, "as_path", "ident:socket_path", 0); (Ident_receiver, "accept", "ident:listener", 1); (Ident_receiver, "env_remove", "ident:command", 1);
        (Ident_receiver, "env", "ident:command", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "env", "chain:env", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "env_remove", "chain:env", 0); (Call_receiver, "args", "chain:env_remove", 0);
        (Call_receiver, "args", "chain:args", 0); (Call_receiver, "args", "chain:args", 0); (Call_receiver, "output", "chain:args", 0);
        (Ident_receiver, "abort", "ident:server", 0); (Field_receiver, "success", "field:status", 0); (Try_receiver, "contains", "try:from_utf8", 0);
        (Ident_receiver, "state_db_path", "ident:sqlite", 0); (Call_receiver, "exists", "chain:state_db_path", 0)];

    (* cli/tests/rollout_trace.rs *)
    hm "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Call_receiver, "env", "assoc:new", 0); (Call_receiver, "args", "chain:env", 0); (Call_receiver, "arg", "chain:args", 0);
        (Call_receiver, "output", "chain:arg", 0); (Field_receiver, "success", "field:status", 0); (Ident_receiver, "join", "ident:bundle", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hm "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Ident_receiver, "arg", "ident:cmd", 1); (Call_receiver, "arg", "chain:arg", 1); (Field_receiver, "success", "field:status", 0);
        (Try_receiver, "starts_with", "try:from_utf8", 1)];
    hm "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Ident_receiver, "uri", "ident:server", 0); (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "join", "chain:path", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Ident_receiver, "path", "ident:codex_home", 0); (String_receiver, "to_string", "literal:string", 0);
        (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0); (Ident_receiver, "clone", "ident:chatgpt_base_url", 0);
        (Field_receiver, "as_deref", "field:chatgpt_base_url", 0); (Ident_receiver, "as_str", "ident:chatgpt_base_url", 0); (Ident_receiver, "path", "ident:codex_home", 0);
        (Call_receiver, "account_id", "assoc:new", 0); (Call_receiver, "chatgpt_account_id", "chain:account_id", 0); (Call_receiver, "chatgpt_user_id", "chain:chatgpt_account_id", 0);
        (Call_receiver, "plan_type", "chain:chatgpt_user_id", 0); (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "and", "chain:and", 0);
        (Call_receiver, "and", "chain:and", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0);
        (Call_receiver, "expect", "chain:respond_with", 0); (Call_receiver, "mount", "chain:expect", 0); (Ident_receiver, "current_dir", "ident:cli", 0);
        (Ident_receiver, "path", "ident:codex_home", 0); (Call_receiver, "env", "chain:current_dir", 0); (Ident_receiver, "path", "ident:codex_home", 0);
        (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env", "chain:env", 0); (Call_receiver, "env_remove", "chain:env", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "env_remove", "chain:env_remove", 0);
        (Call_receiver, "env_remove", "chain:env_remove", 0); (Call_receiver, "args", "chain:env_remove", 0); (Call_receiver, "args", "chain:args", 0);
        (Ident_receiver, "as_str", "ident:chatgpt_base_url_override", 0); (Call_receiver, "arg", "chain:args", 0); (Call_receiver, "args", "chain:arg", 0);
        (Call_receiver, "arg", "chain:args", 0); (Ident_receiver, "output", "ident:cli", 0); (Ident_receiver, "received_requests", "ident:server", 0);
        (Await_receiver, "context", "await", 0); (Try_receiver, "into_iter", "try:context", 0); (Call_receiver, "map", "chain:into_iter", 0);
        (Field_receiver, "path", "field:url", 0); (Call_receiver, "to_string", "chain:path", 0); (Call_receiver, "collect", "chain:map", 0);
        (Field_receiver, "code", "field:status", 0); (Ident_receiver, "contains", "ident:stderr", 0); (Ident_receiver, "contains", "ident:stderr", 0);
        (Field_receiver, "success", "field:status", 0); (Field_receiver, "code", "field:status", 0); (Ident_receiver, "verify", "ident:server", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hm "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Ident_receiver, "contains", "ident:stderr", 0); (Ident_receiver, "contains", "ident:stderr", 0); (Ident_receiver, "contains", "ident:stderr", 0);
        (Call_receiver, "args", "assoc:new", 1); (Call_receiver, "output", "chain:args", 1); (Call_receiver, "contains", "assoc:from_utf8_lossy", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hm "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Ident_receiver, "recv", "ident:stdout_rx", 1); (Ident_receiver, "extend_from_slice", "ident:output", 2); (Call_receiver, "contains", "assoc:from_utf8_lossy", 2);
        (Ident_receiver, "writer_sender", "ident:session", 3); (Call_receiver, "send", "chain:writer_sender", 3); (String_receiver, "to_vec", "literal:string", 3);
        (Await_receiver, "context", "await", 0); (Ident_receiver, "contains", "ident:output", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hm "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Call_receiver, "args", "assoc:new", 0); (Call_receiver, "output", "chain:args", 0); (Field_receiver, "success", "field:status", 0);
        (Call_receiver, "contains", "assoc:from_utf8_lossy", 0); (Field_receiver, "success", "field:status", 0)];
    hm "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0); (Call_receiver, "args", "assoc:new", 0);
        (Call_receiver, "env", "chain:args", 0); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "output", "chain:env", 0);
        (Field_receiver, "success", "field:status", 0); (Ident_receiver, "contains", "ident:stderr", 0); (Ident_receiver, "contains", "ident:stderr", 0);
        (Field_receiver, "success", "field:status", 0)];
    hm "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Ident_receiver, "path", "ident:home", 0); (Call_receiver, "join", "chain:path", 0); (Call_receiver, "arg", "assoc:new", 0);
        (Call_receiver, "env", "chain:arg", 0); (Ident_receiver, "path", "ident:home", 0); (Call_receiver, "stdin", "chain:env", 0);
        (Call_receiver, "stdout", "chain:stdin", 0); (Call_receiver, "stderr", "chain:stdout", 0); (Call_receiver, "kill_on_drop", "chain:stderr", 0);
        (Call_receiver, "spawn", "chain:kill_on_drop", 0)];
    hm "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Field_receiver, "take", "field:stdin", 0); (Call_receiver, "context", "chain:take", 0); (Field_receiver, "take", "field:stdout", 0);
        (Call_receiver, "context", "chain:take", 0); (Call_receiver, "lines", "assoc:new", 0)];
    hm "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Ident_receiver, "next_line", "ident:output", 0); (Try_receiver, "context", "try:double", 0)];
    hm "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Ident_receiver, "wait", "ident:child", 0); (Try_receiver, "success", "try:double", 0)];

    (* cli/tests/update.rs *)
    hm "cli/tests/update.rs" "codex_command" 6 false
      [(Ident_receiver, "env", "ident:cmd", 0)];

    (* cli/tests/worktree.rs *)
    hm "cli/tests/worktree.rs" "git" 20 false
      [(Call_receiver, "current_dir", "assoc:new", 0); (Call_receiver, "args", "chain:current_dir", 0); (Call_receiver, "args", "chain:args", 0);
        (Call_receiver, "output", "chain:args", 0); (Field_receiver, "success", "field:status", 0); (Try_receiver, "trim", "try:from_utf8", 0);
        (Call_receiver, "to_owned", "chain:trim", 0)];
    hm "cli/tests/worktree.rs" "feed" 44 false
      [(Tuple_receiver, "push", "tuple:0", 1); (Ident_receiver, "extend_from_slice", "ident:replies", 2); (Tuple_receiver, "clear", "tuple:0", 2);
        (Ident_receiver, "extend_from_slice", "ident:replies", 2); (Tuple_receiver, "clear", "tuple:0", 2); (String_receiver, "starts_with", "literal:string", 2);
        (String_receiver, "starts_with", "literal:string", 2); (Tuple_receiver, "remove", "tuple:0", 3)];
    hm "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Ident_receiver, "as_os_str", "ident:program", 0); (Ident_receiver, "contains", "ident:output", 3); (Ident_receiver, "recv", "ident:stdout", 3);
        (Ident_receiver, "contains", "ident:output", 5); (Ident_receiver, "push_str", "ident:output", 4); (Ident_receiver, "feed", "ident:queries", 4);
        (Ident_receiver, "is_empty", "ident:replies", 4); (Field_receiver, "writer_sender", "field:session", 5); (Call_receiver, "send", "chain:writer_sender", 5);
        (Ident_receiver, "is_err", "ident:result", 1); (Ident_receiver, "chars", "ident:expected", 1); (Call_receiver, "take", "chain:chars", 1);
        (Call_receiver, "collect", "chain:take+turbofish", 1); (Ident_receiver, "chars", "ident:output", 1); (Call_receiver, "take", "chain:chars", 1);
        (Call_receiver, "collect", "chain:take+turbofish", 1); (Ident_receiver, "is_err", "ident:result", 0); (Field_receiver, "terminate", "field:session", 1);
        (Ident_receiver, "with_context", "ident:result", 0)];
    hm "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Call_receiver, "tempdir_in", "assoc:new", 0); (Ident_receiver, "path", "ident:root", 0); (Try_receiver, "canonicalize", "try:from_absolute_path", 0);
        (Try_receiver, "into_path_buf", "try:canonicalize", 0); (Ident_receiver, "join", "ident:root", 0); (Ident_receiver, "join", "ident:root", 0);
        (Ident_receiver, "join", "ident:root", 0); (Ident_receiver, "join", "ident:launcher", 0); (Ident_receiver, "join", "ident:launcher", 0);
        (Ident_receiver, "join", "ident:launcher", 0); (Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:source", 0);
        (Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:home", 0); (Ident_receiver, "uri", "ident:server", 0);
        (Ident_receiver, "uri", "ident:server", 0); (Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:source", 0);
        (Call_receiver, "account_id", "assoc:new", 0); (Call_receiver, "chatgpt_account_id", "chain:account_id", 0); (Call_receiver, "chatgpt_user_id", "chain:chatgpt_account_id", 0);
        (Call_receiver, "plan_type", "chain:chatgpt_user_id", 0); (Call_receiver, "env", "assoc:new", 0); (Call_receiver, "arg", "chain:env", 0);
        (Call_receiver, "output", "chain:arg", 0); (Field_receiver, "success", "field:status", 0); (Call_receiver, "collect", "assoc:vars", 0);
        (Ident_receiver, "insert", "ident:env", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "display", "ident:home", 0);
        (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "insert", "ident:env", 0); (String_receiver, "into", "literal:string", 0);
        (Ident_receiver, "display", "ident:home", 0); (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "insert", "ident:env", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "remove", "ident:env", 1);
        (Ident_receiver, "join", "ident:home", 1); (Ident_receiver, "join", "ident:bin", 1); (Ident_receiver, "canonicalize", "ident:program", 1);
        (Call_receiver, "or_else", "assoc:hard_link", 1); (Ident_receiver, "join", "ident:home", 1); (Ident_receiver, "join", "ident:home", 1);
        (Ident_receiver, "envs", "ident:daemon_stop", 1); (Call_receiver, "args", "chain:envs", 1); (String_receiver, "into", "literal:string", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Call_receiver, "codex_home", "assoc:default", 0);
        (Ident_receiver, "clone", "ident:home", 0); (Call_receiver, "cli_overrides", "chain:codex_home", 0); (String_receiver, "into", "literal:string", 0);
        (String_receiver, "into", "literal:string", 0); (Call_receiver, "build", "chain:cli_overrides", 0); (Field_receiver, "value", "field:web_search_mode", 0);
        (Ident_receiver, "join", "ident:source", 2); (Ident_receiver, "join", "ident:source", 2); (Call_receiver, "respond_with", "assoc:given", 1);
        (Ident_receiver, "send", "ident:metric_tx", 2); (Field_receiver, "clone", "field:body", 2); (Call_receiver, "set_body_json", "assoc:new", 2);
        (Call_receiver, "mount", "chain:respond_with", 1); (Call_receiver, "and", "assoc:given", 1); (Call_receiver, "respond_with", "chain:and", 1);
        (Call_receiver, "set_body_json", "assoc:new", 1); (Call_receiver, "mount", "chain:respond_with", 1); (Ident_receiver, "clone", "ident:source", 1);
        (Ident_receiver, "join", "ident:home", 1); (Ident_receiver, "clone", "ident:previous", 1); (Call_receiver, "and", "assoc:given", 1);
        (Call_receiver, "respond_with", "chain:and", 1); (Ident_receiver, "lines", "ident:checkouts", 3); (Call_receiver, "filter_map", "chain:lines", 3);
        (Ident_receiver, "strip_prefix", "ident:line", 3); (Call_receiver, "find", "chain:filter_map", 3); (Call_receiver, "starts_with", "assoc:new", 4);
        (Ident_receiver, "contains", "ident:observed_previous", 4); (Ident_receiver, "to_string", "ident:path", 4); (Call_receiver, "context", "chain:find", 3);
        (Try_receiver, "to_owned", "try:context", 3); (Call_receiver, "join", "assoc:new", 3); (Field_receiver, "clone", "field:body", 3);
        (Ident_receiver, "send", "ident:tx", 2); (Call_receiver, "insert_header", "assoc:new", 2); (Call_receiver, "set_body_string", "chain:insert_header", 2);
        (Ident_receiver, "clone", "ident:response", 2); (Call_receiver, "mount", "chain:respond_with", 1); (Ident_receiver, "clone", "ident:worktree_args", 1);
        (Ident_receiver, "is_empty", "ident:previous", 1); (Ident_receiver, "push", "ident:args", 2); (String_receiver, "into", "literal:string", 2);
        (Ident_receiver, "is_empty", "ident:previous", 1); (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (Ident_receiver, "clone", "ident:owner", 3);
        (Call_receiver, "context", "chain:clone", 3); (String_receiver, "to_owned", "literal:string", 3); (Ident_receiver, "extend", "ident:args", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "display", "ident:source", 2); (Call_receiver, "to_string", "chain:display", 2);
        (Ident_receiver, "extend", "ident:args", 2); (String_receiver, "into", "literal:string", 2); (Ident_receiver, "join", "ident:source", 2);
        (Call_receiver, "display", "chain:join", 2); (Call_receiver, "to_string", "chain:display", 2); (Ident_receiver, "extend", "ident:args", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (Ident_receiver, "uri", "ident:server", 2); (Ident_receiver, "push", "ident:args", 1); (Ident_receiver, "into", "ident:prompt", 1);
        (Ident_receiver, "is_empty", "ident:previous", 1); (Ident_receiver, "path", "ident:storage", 3); (Call_receiver, "try_into", "chain:path", 3);
        (Ident_receiver, "state_db_path", "ident:sqlite", 3); (Ident_receiver, "goals_db_path", "ident:sqlite", 3); (Ident_receiver, "clone", "ident:worktree_args", 3);
        (Ident_receiver, "extend", "ident:fork", 3); (String_receiver, "into", "literal:string", 3); (String_receiver, "into", "literal:string", 3);
        (Ident_receiver, "clone", "ident:env", 3); (Ident_receiver, "insert", "ident:isolated", 3); (String_receiver, "into", "literal:string", 3);
        (Ident_receiver, "path", "ident:storage", 3); (Call_receiver, "display", "chain:path", 3); (Call_receiver, "to_string", "chain:display", 3);
        (Ident_receiver, "contains", "ident:output", 3); (Ident_receiver, "clone", "ident:args", 2); (Ident_receiver, "extend", "ident:untrusted_args", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "join", "ident:home", 2); (Call_receiver, "exists", "chain:join", 2);
        (Ident_receiver, "clone", "ident:env", 1); (Ident_receiver, "join", "ident:root", 1); (Ident_receiver, "as_path", "ident:client_home", 1);
        (Call_receiver, "try_into", "chain:as_path", 1); (Call_receiver, "state_db_path", "assoc:new_for_testing", 1); (Ident_receiver, "insert", "ident:client_env", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "display", "ident:client_home", 2); (Call_receiver, "to_string", "chain:display", 2);
        (Ident_receiver, "as_os_str", "ident:program", 1); (Ident_receiver, "recv", "ident:rx", 4); (Ident_receiver, "context", "ident:body", 5);
        (Index_receiver, "as_array", "index:body", 5); (Call_receiver, "is_some_and", "chain:as_array", 5); (Ident_receiver, "iter", "ident:input", 6);
        (Call_receiver, "any", "chain:iter", 6); (Index_receiver, "as_array", "index:item", 7); (Call_receiver, "is_some_and", "chain:as_array", 7);
        (Ident_receiver, "iter", "ident:content", 8); (Call_receiver, "any", "chain:iter", 8); (Ident_receiver, "recv", "ident:stdout", 4);
        (Ident_receiver, "context", "ident:bytes", 5); (Ident_receiver, "push_str", "ident:output", 5); (Ident_receiver, "contains", "ident:output", 5);
        (Ident_receiver, "contains", "ident:output", 5); (Ident_receiver, "feed", "ident:queries", 5); (Ident_receiver, "is_empty", "ident:replies", 5);
        (Ident_receiver, "writer_sender", "ident:session", 6); (Call_receiver, "send", "chain:writer_sender", 6); (Ident_receiver, "is_ok_and", "ident:observed", 2);
        (Ident_receiver, "is_err", "ident:result", 2); (Ident_receiver, "contains", "ident:output", 2); (Ident_receiver, "join", "ident:home", 2);
        (Call_receiver, "exists", "chain:join", 2); (Ident_receiver, "contains", "ident:output", 2); (Ident_receiver, "writer_sender", "ident:session", 3);
        (Call_receiver, "send", "chain:writer_sender", 3); (String_receiver, "to_vec", "literal:string", 3); (Index_receiver, "as_str", "index:metadata", 3);
        (Call_receiver, "context", "chain:as_str", 3); (Try_receiver, "as_deref", "try:await", 4); (Ident_receiver, "recv", "ident:stdout", 5);
        (Ident_receiver, "context", "ident:bytes", 6); (Ident_receiver, "push_str", "ident:output", 6); (Ident_receiver, "feed", "ident:queries", 6);
        (Ident_receiver, "is_empty", "ident:replies", 6); (Ident_receiver, "writer_sender", "ident:session", 7); (Call_receiver, "send", "chain:writer_sender", 7);
        (Await_receiver, "context", "await", 2); (Call_receiver, "and_then", "chain:context", 2); (Ident_receiver, "writer_sender", "ident:session", 2);
        (Call_receiver, "send", "chain:writer_sender", 2); (String_receiver, "to_vec", "literal:string", 2); (Ident_receiver, "contains", "ident:output", 3);
        (Ident_receiver, "recv", "ident:stdout", 4); (Await_receiver, "context", "await", 4); (Ident_receiver, "push_str", "ident:output", 4);
        (Ident_receiver, "feed", "ident:queries", 4); (Ident_receiver, "is_empty", "ident:replies", 4); (Ident_receiver, "writer_sender", "ident:session", 5);
        (Call_receiver, "send", "chain:writer_sender", 5); (Await_receiver, "with_context", "await", 2); (Ident_receiver, "writer_sender", "ident:session", 2);
        (Call_receiver, "send", "chain:writer_sender", 2); (String_receiver, "to_vec", "literal:string", 2); (Ident_receiver, "resize", "ident:session", 4);
        (Ident_receiver, "recv", "ident:metric_rx", 6); (Ident_receiver, "context", "ident:body", 7); (Index_receiver, "as_array", "index:payload", 7);
        (Call_receiver, "into_iter", "chain:as_array", 7); (Call_receiver, "flatten", "chain:into_iter", 7); (Call_receiver, "flat_map", "chain:flatten", 7);
        (Index_receiver, "as_array", "index:resource", 7); (Call_receiver, "into_iter", "chain:as_array", 7); (Call_receiver, "flatten", "chain:into_iter", 7);
        (Call_receiver, "flat_map", "chain:flat_map", 7); (Index_receiver, "as_array", "index:scope", 7); (Call_receiver, "into_iter", "chain:as_array", 7);
        (Call_receiver, "flatten", "chain:into_iter", 7); (Call_receiver, "filter", "chain:flat_map", 7); (Call_receiver, "flat_map", "chain:filter", 7);
        (Index_receiver, "as_array", "index:chained", 7); (Call_receiver, "into_iter", "chain:as_array", 7); (Call_receiver, "flatten", "chain:into_iter", 7);
        (Call_receiver, "any", "chain:flat_map", 7); (Index_receiver, "as_array", "index:point", 7); (Call_receiver, "into_iter", "chain:as_array", 7);
        (Call_receiver, "flatten", "chain:into_iter", 7); (Call_receiver, "any", "chain:flatten", 7); (Ident_receiver, "recv", "ident:stdout", 6);
        (Ident_receiver, "context", "ident:bytes", 7); (Ident_receiver, "push_str", "ident:output", 7); (Ident_receiver, "feed", "ident:queries", 7);
        (Ident_receiver, "is_empty", "ident:replies", 7); (Ident_receiver, "writer_sender", "ident:session", 8); (Call_receiver, "send", "chain:writer_sender", 8);
        (Await_receiver, "with_context", "await", 3); (Ident_receiver, "elapsed", "ident:started", 4); (Ident_receiver, "as_ref", "ident:observed", 1);
        (Call_receiver, "map", "chain:as_ref", 1); (Ident_receiver, "as_ref", "ident:result", 1); (Call_receiver, "map", "chain:as_ref", 1);
        (Ident_receiver, "contains", "ident:output", 1); (Ident_receiver, "is_err", "ident:renamed", 1); (Ident_receiver, "chars", "ident:output", 2);
        (Call_receiver, "take", "chain:chars", 2); (Call_receiver, "collect", "chain:take+turbofish", 2); (Ident_receiver, "is_ok", "ident:renamed", 1);
        (Ident_receiver, "writer_sender", "ident:session", 4); (Call_receiver, "send", "chain:writer_sender", 4); (Ident_receiver, "as_bytes", "ident:input", 4);
        (Call_receiver, "to_vec", "chain:as_bytes", 4); (Ident_receiver, "contains", "ident:output", 5); (Ident_receiver, "recv", "ident:stdout", 6);
        (Await_receiver, "context", "await", 6); (Ident_receiver, "push_str", "ident:output", 6); (Await_receiver, "with_context", "await", 4);
        (Ident_receiver, "writer_sender", "ident:session", 3); (Call_receiver, "send", "chain:writer_sender", 3); (String_receiver, "to_vec", "literal:string", 3);
        (Ident_receiver, "terminate", "ident:session", 2); (Await_receiver, "context", "await", 1); (Ident_receiver, "recv", "ident:stdout", 2);
        (Ident_receiver, "push_str", "ident:output", 3); (Ident_receiver, "contains", "ident:output", 1); (Ident_receiver, "contains", "ident:output", 1);
        (Ident_receiver, "received_requests", "ident:server", 1); (Await_receiver, "context", "await", 1); (Try_receiver, "into_iter", "try:context", 1);
        (Call_receiver, "filter", "chain:into_iter", 1); (Field_receiver, "path", "field:url", 1); (Call_receiver, "map", "chain:filter", 1);
        (Call_receiver, "collect", "chain:map+turbofish", 1); (Ident_receiver, "iter", "ident:metrics", 2); (Call_receiver, "flat_map", "chain:iter", 2);
        (Index_receiver, "as_array", "index:payload", 2); (Call_receiver, "into_iter", "chain:as_array", 2); (Call_receiver, "flatten", "chain:into_iter", 2);
        (Call_receiver, "flat_map", "chain:flat_map", 2); (Index_receiver, "as_array", "index:resource", 2); (Call_receiver, "into_iter", "chain:as_array", 2);
        (Call_receiver, "flatten", "chain:into_iter", 2); (Call_receiver, "flat_map", "chain:flat_map", 2); (Index_receiver, "as_array", "index:scope", 2);
        (Call_receiver, "into_iter", "chain:as_array", 2); (Call_receiver, "flatten", "chain:into_iter", 2); (Call_receiver, "collect", "chain:flat_map+turbofish", 2);
        (Ident_receiver, "iter", "ident:exported", 3); (Call_receiver, "find", "chain:iter", 3); (Call_receiver, "context", "chain:find", 3);
        (Ident_receiver, "iter", "ident:exported", 2); (Call_receiver, "filter", "chain:iter", 2); (Call_receiver, "flat_map", "chain:filter", 2);
        (Index_receiver, "as_array", "index:chained", 2); (Call_receiver, "into_iter", "chain:as_array", 2); (Call_receiver, "flatten", "chain:into_iter", 2);
        (Call_receiver, "next", "chain:flat_map", 2); (Call_receiver, "context", "chain:next", 2); (Index_receiver, "as_array", "index:point", 2);
        (Call_receiver, "context", "chain:as_array", 2); (Try_receiver, "iter", "try:context", 2); (Call_receiver, "map", "chain:iter", 2);
        (Index_receiver, "as_str", "index:attribute", 3); (Call_receiver, "context", "chain:as_str", 3); (Index_receiver, "as_str", "index:chained", 3);
        (Call_receiver, "context", "chain:as_str", 3); (Call_receiver, "collect", "chain:map+turbofish", 2); (Ident_receiver, "insert", "ident:expected_tags", 3);
        (Ident_receiver, "extend", "ident:expected_tags", 3); (Ident_receiver, "iter", "ident:exported", 2); (Call_receiver, "filter", "chain:iter", 2);
        (Call_receiver, "flat_map", "chain:filter", 2); (Index_receiver, "as_array", "index:chained", 2); (Call_receiver, "into_iter", "chain:as_array", 2);
        (Call_receiver, "flatten", "chain:into_iter", 2); (Call_receiver, "collect", "chain:flat_map+turbofish", 2); (Ident_receiver, "len", "ident:observations", 2);
        (Index_receiver, "as_array", "index:observation", 3); (Call_receiver, "context", "chain:as_array", 3); (Try_receiver, "iter", "try:context", 3);
        (Call_receiver, "map", "chain:iter", 3); (Index_receiver, "as_str", "index:attribute", 4); (Call_receiver, "context", "chain:as_str", 4);
        (Index_receiver, "as_str", "index:chained", 4); (Call_receiver, "context", "chain:as_str", 4); (Call_receiver, "collect", "chain:map+turbofish", 3);
        (Ident_receiver, "clone", "ident:expected_tags", 3); (Ident_receiver, "insert", "ident:expected", 3); (Ident_receiver, "insert", "ident:expected", 5);
        (Ident_receiver, "insert", "ident:expected", 5); (Ident_receiver, "is_empty", "ident:metrics", 2); (Ident_receiver, "with_context", "ident:observed", 1);
        (Ident_receiver, "chars", "ident:output", 2); (Call_receiver, "take", "chain:chars", 2); (Call_receiver, "collect", "chain:take+turbofish", 2);
        (Try_receiver, "with_context", "try:with_context", 1); (Ident_receiver, "chars", "ident:output", 2); (Call_receiver, "take", "chain:chars", 2);
        (Call_receiver, "collect", "chain:take+turbofish", 2); (Ident_receiver, "with_context", "ident:renamed", 1); (Ident_receiver, "chars", "ident:output", 2);
        (Call_receiver, "take", "chain:chars", 2); (Call_receiver, "collect", "chain:take+turbofish", 2); (Index_receiver, "as_str", "index:metadata", 1);
        (Call_receiver, "context", "chain:as_str", 1); (Try_receiver, "to_owned", "try:context", 1); (Ident_receiver, "as_ref", "ident:owner", 1);
        (Index_receiver, "as_array", "index:body", 1); (Call_receiver, "context", "chain:as_array", 1); (Try_receiver, "iter", "try:context", 1);
        (Call_receiver, "filter_map", "chain:iter", 1); (Index_receiver, "as_array", "index:item", 1); (Call_receiver, "flatten", "chain:filter_map", 1);
        (Call_receiver, "filter_map", "chain:flatten", 1); (Index_receiver, "as_str", "index:part", 1); (Call_receiver, "collect", "chain:filter_map+turbofish", 1);
        (Call_receiver, "join", "turbofish-call:collect", 1); (Macro_receiver, "replace", "macro:format", 2); (Ident_receiver, "replace", "ident:context", 2);
        (Call_receiver, "contains", "chain:replace", 2); (Ident_receiver, "contains", "ident:context", 1); (Ident_receiver, "contains", "ident:context", 1);
        (Ident_receiver, "contains", "ident:context", 2); (Ident_receiver, "join", "ident:launcher", 2); (Call_receiver, "display", "chain:join", 2);
        (Call_receiver, "to_string", "chain:display", 2); (Index_receiver, "as_array", "index:body", 1); (Call_receiver, "context", "chain:as_array", 1);
        (Try_receiver, "iter", "try:context", 1); (Call_receiver, "find", "chain:iter", 1); (Ident_receiver, "map", "ident:search", 1);
        (Index_receiver, "clone", "index:tool", 1); (Ident_receiver, "contains", "ident:context", 1); (Ident_receiver, "is_empty", "ident:previous", 1);
        (Ident_receiver, "open_read_write_pool", "ident:sqlite", 2); (Ident_receiver, "state_db_path", "ident:sqlite", 2); (Call_receiver, "bind", "assoc:query", 2);
        (Ident_receiver, "to_string_lossy", "ident:launcher", 2); (Call_receiver, "as_ref", "chain:to_string_lossy", 2); (Call_receiver, "bind", "chain:bind", 2);
        (Call_receiver, "execute", "chain:bind", 2); (Ident_receiver, "close", "ident:db", 2); (Ident_receiver, "join", "ident:home", 2);
        (Ident_receiver, "replace", "ident:launcher_config", 2); (Ident_receiver, "join", "ident:home", 2); (Ident_receiver, "exists", "ident:cache", 2);
        (Ident_receiver, "received_requests", "ident:server", 2); (Await_receiver, "context", "await", 2); (Try_receiver, "len", "try:context", 2);
        (Call_receiver, "respond_with", "assoc:given", 2); (Call_receiver, "set_body_json", "assoc:new", 2); (Call_receiver, "with_priority", "chain:respond_with", 2);
        (Call_receiver, "mount", "chain:with_priority", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (Ident_receiver, "clone", "ident:next_owner", 2); (Ident_receiver, "received_requests", "ident:server", 2); (Await_receiver, "context", "await", 2);
        (Try_receiver, "iter", "try:context", 2); (Call_receiver, "skip", "chain:iter", 2); (Call_receiver, "any", "chain:skip", 2);
        (Field_receiver, "path", "field:url", 2); (Ident_receiver, "reset", "ident:server", 2); (Ident_receiver, "exists", "ident:cache", 2);
        (Ident_receiver, "received_requests", "ident:server", 2); (Await_receiver, "context", "await", 2); (Try_receiver, "len", "try:context", 2);
        (Call_receiver, "respond_with", "assoc:given", 2); (Call_receiver, "set_body_json", "assoc:new", 2); (Ident_receiver, "join", "ident:source", 5);
        (Call_receiver, "mount", "chain:respond_with", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2); (String_receiver, "into", "literal:string", 2);
        (Ident_receiver, "join", "ident:source", 2); (Call_receiver, "display", "chain:join", 2); (Call_receiver, "to_string", "chain:display", 2);
        (Ident_receiver, "received_requests", "ident:server", 2); (Await_receiver, "context", "await", 2); (Ident_receiver, "iter", "ident:requests", 2);
        (Call_receiver, "skip", "chain:iter", 2); (Call_receiver, "map", "chain:skip", 2); (Field_receiver, "path", "field:url", 2);
        (Call_receiver, "collect", "chain:map+turbofish", 2); (Ident_receiver, "contains", "ident:paths", 2); (Ident_receiver, "contains", "ident:paths", 2);
        (Ident_receiver, "lines", "ident:after", 2); (Call_receiver, "filter_map", "chain:lines", 2); (Ident_receiver, "strip_prefix", "ident:line", 2);
        (Call_receiver, "find", "chain:filter_map", 2); (Ident_receiver, "lines", "ident:before", 3); (Call_receiver, "any", "chain:lines", 3);
        (Ident_receiver, "strip_prefix", "ident:line", 3); (Call_receiver, "context", "chain:find", 2); (Ident_receiver, "contains", "ident:output", 2);
        (Call_receiver, "join", "assoc:new", 2); (Call_receiver, "exists", "chain:join", 2); (Ident_receiver, "push", "ident:previous", 2);
        (Ident_receiver, "to_owned", "ident:retained", 2); (Ident_receiver, "exists", "ident:cache", 2); (Ident_receiver, "push", "ident:previous", 1);
        (Ident_receiver, "reset", "ident:server", 1); (Ident_receiver, "join", "ident:source", 0); (Ident_receiver, "join", "ident:source", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0);
        (String_receiver, "into", "literal:string", 0); (String_receiver, "into", "literal:string", 0); (Ident_receiver, "display", "ident:source", 0);
        (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "lines", "ident:after", 0); (Call_receiver, "filter_map", "chain:lines", 0);
        (Ident_receiver, "strip_prefix", "ident:line", 0); (Call_receiver, "find", "chain:filter_map", 0); (Ident_receiver, "lines", "ident:before", 1);
        (Call_receiver, "any", "chain:lines", 1); (Ident_receiver, "strip_prefix", "ident:line", 1); (Call_receiver, "context", "chain:find", 0);
        (Ident_receiver, "contains", "ident:output", 0); (Ident_receiver, "replace", "ident:retained", 0); (Ident_receiver, "contains", "ident:output", 0);
        (Ident_receiver, "contains", "ident:output", 0)];
    hm "cli/tests/worktree.rs" "drop" 279 false
      [(Tuple_receiver, "output", "tuple:0", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hm "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Ident_receiver, "to_string", "ident:id", 2); (String_receiver, "to_string", "literal:string", 3)];
    hm "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Ident_receiver, "collect_thread_events", "ident:processor", 0); (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0);
        (String_receiver, "to_string", "literal:string", 1); (String_receiver, "to_string", "literal:string", 1); (Ident_receiver, "collect_thread_events", "ident:processor", 0);
        (String_receiver, "to_string", "literal:string", 1); (String_receiver, "to_string", "literal:string", 2); (Ident_receiver, "final_message", "ident:processor", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hm "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Ident_receiver, "home_path", "ident:test", 0); (Call_receiver, "join", "chain:home_path", 0); (Ident_receiver, "cmd_with_server", "ident:test", 0);
        (Ident_receiver, "arg", "ident:cmd", 0); (Call_receiver, "args", "chain:arg", 0); (Call_receiver, "arg", "chain:args", 0);
        (Call_receiver, "output", "chain:arg", 0); (Field_receiver, "success", "field:status", 0)];
    hm "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hm "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Call_receiver, "is_ok_and", "assoc:from_utf8", 0); (Ident_receiver, "contains", "ident:body", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hm "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Field_receiver, "success", "field:status", 0); (Try_receiver, "lines", "try:from_utf8", 0); (Call_receiver, "filter_map", "chain:lines", 0);
        (Call_receiver, "ok", "turbofish-call:from_str", 0); (Call_receiver, "find", "chain:filter_map", 0); (Call_receiver, "and_then", "chain:find", 0);
        (Index_receiver, "as_str", "index:event", 0); (Call_receiver, "map", "chain:as_str", 0); (Call_receiver, "context", "chain:and_then", 0)];
    hm "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Ident_receiver, "home_path", "ident:test", 0); (Call_receiver, "join", "chain:home_path", 0); (Ident_receiver, "home_path", "ident:test", 0);
        (Call_receiver, "join", "chain:home_path", 0); (Ident_receiver, "home_path", "ident:test", 0); (Call_receiver, "join", "chain:home_path", 0);
        (Ident_receiver, "uri", "ident:server", 0); (Ident_receiver, "display", "ident:catalog", 0); (Call_receiver, "and", "assoc:given", 0);
        (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0); (Call_receiver, "mount", "chain:respond_with", 0);
        (Call_receiver, "and", "assoc:given", 0); (Call_receiver, "respond_with", "chain:and", 0); (Call_receiver, "set_body_json", "assoc:new", 0);
        (Call_receiver, "mount", "chain:respond_with", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hm "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hm "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Ident_receiver, "join", "ident:home_path", 0); (Ident_receiver, "exists", "ident:sessions_dir", 0); (Call_receiver, "into_iter", "assoc:new", 0);
        (Call_receiver, "filter_map", "chain:into_iter", 0); (Call_receiver, "filter", "chain:filter_map", 0); (Ident_receiver, "file_type", "ident:entry", 0);
        (Call_receiver, "is_file", "chain:file_type", 0); (Call_receiver, "filter", "chain:filter", 0); (Ident_receiver, "file_name", "ident:entry", 0);
        (Call_receiver, "to_string_lossy", "chain:file_name", 0); (Call_receiver, "ends_with", "chain:to_string_lossy", 0); (Call_receiver, "count", "chain:filter", 0)];

    (* exec/tests/suite/resume.rs *)
    hm "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Ident_receiver, "file_type", "ident:entry", 1); (Call_receiver, "is_file", "chain:file_type", 1); (Ident_receiver, "file_name", "ident:entry", 1);
        (Call_receiver, "to_string_lossy", "chain:file_name", 1); (Call_receiver, "ends_with", "chain:to_string_lossy", 1); (Ident_receiver, "path", "ident:entry", 1);
        (Ident_receiver, "lines", "ident:content", 1); (Ident_receiver, "next", "ident:lines", 1); (Call_receiver, "is_none", "chain:next", 1);
        (Ident_receiver, "trim", "ident:line", 2); (Call_receiver, "is_empty", "chain:trim", 2); (Ident_receiver, "get", "ident:item", 2);
        (Call_receiver, "and_then", "chain:get", 2); (Ident_receiver, "as_str", "ident:t", 2); (Ident_receiver, "get", "ident:item", 2);
        (Ident_receiver, "get", "ident:payload", 2); (Call_receiver, "and_then", "chain:get", 2); (Ident_receiver, "as_str", "ident:t", 2);
        (Ident_receiver, "get", "ident:payload", 2); (Call_receiver, "map", "chain:get", 2); (Call_receiver, "unwrap_or_default", "chain:map", 2);
        (Call_receiver, "contains", "chain:unwrap_or_default", 2); (Ident_receiver, "to_path_buf", "ident:path", 3)];
    hm "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Call_receiver, "unwrap", "assoc:read_to_string", 0); (Ident_receiver, "lines", "ident:content", 0); (Ident_receiver, "next", "ident:lines", 0);
        (Call_receiver, "expect", "chain:next", 0); (Call_receiver, "expect", "assoc:from_str", 0); (Ident_receiver, "get", "ident:meta", 0);
        (Call_receiver, "and_then", "chain:get", 0); (Ident_receiver, "get", "ident:p", 0); (Call_receiver, "and_then", "chain:and_then", 0);
        (Ident_receiver, "as_str", "ident:v", 0); (Call_receiver, "unwrap_or_default", "chain:and_then", 0); (Call_receiver, "to_string", "chain:unwrap_or_default", 0)];
    hm "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Call_receiver, "unwrap_or_default", "assoc:read_to_string", 0); (Ident_receiver, "lines", "ident:content", 0); (Ident_receiver, "trim", "ident:line", 1);
        (Call_receiver, "is_empty", "chain:trim", 1); (Ident_receiver, "get", "ident:item", 1); (Call_receiver, "and_then", "chain:get", 1);
        (Ident_receiver, "as_str", "ident:t", 1); (Ident_receiver, "get", "ident:item", 1); (Ident_receiver, "get", "ident:payload", 1);
        (Call_receiver, "and_then", "chain:get", 1); (Ident_receiver, "as_str", "ident:t", 1); (Ident_receiver, "get", "ident:payload", 1);
        (Call_receiver, "and_then", "chain:get", 1); (Ident_receiver, "as_str", "ident:r", 1); (Ident_receiver, "get", "ident:payload", 1);
        (Call_receiver, "and_then", "chain:get", 1); (Ident_receiver, "as_array", "ident:v", 1); (Ident_receiver, "iter", "ident:content_items", 1);
        (Call_receiver, "filter", "chain:iter", 1); (Ident_receiver, "get", "ident:entry", 1); (Call_receiver, "and_then", "chain:get", 1);
        (Ident_receiver, "as_str", "ident:t", 1); (Call_receiver, "count", "chain:filter", 1)];
    hm "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hm "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Paren_receiver, "map", "paren:range", 0); (Call_receiver, "collect", "chain:map", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hm "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Call_receiver, "map_err", "assoc:find_codex_linux_sandbox_exe", 0); (Numeric_receiver, "into", "literal:number", 1); (Await_receiver, "map_err", "await", 0);
        (Ident_receiver, "to_string", "ident:err", 0); (Ident_receiver, "direct_command", "ident:exec_request", 0); (Call_receiver, "ok_or_else", "chain:direct_command", 0);
        (Ident_receiver, "arg0", "ident:child", 1); (Ident_receiver, "args", "ident:child", 0); (Field_receiver, "to_abs_path", "field:cwd", 0);
        (Call_receiver, "map_err", "chain:to_abs_path", 0); (Ident_receiver, "to_string", "ident:err", 0); (Ident_receiver, "current_dir", "ident:child", 0);
        (Ident_receiver, "env_clear", "ident:child", 0); (Ident_receiver, "envs", "ident:child", 0); (Ident_receiver, "stdin", "ident:child", 2);
        (Ident_receiver, "stdout", "ident:child", 2); (Call_receiver, "stderr", "chain:stdout", 2); (Ident_receiver, "stdin", "ident:child", 2);
        (Call_receiver, "stdout", "chain:stdin", 2); (Call_receiver, "stderr", "chain:stdout", 2); (Ident_receiver, "kill_on_drop", "ident:child", 0);
        (Call_receiver, "spawn", "chain:kill_on_drop", 0)];
    hm "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Call_receiver, "ok", "assoc:current_dir", 0); (Ident_receiver, "clone", "ident:command_cwd", 0)];
    hm "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(String_receiver, "to_string", "literal:string", 0); (Ident_receiver, "clone", "ident:command_cwd", 0); (Ident_receiver, "wait", "ident:child", 0);
        (Await_receiver, "map", "await", 0); (Ident_receiver, "success", "ident:status", 0); (Call_receiver, "unwrap_or", "chain:map", 0)];
    hm "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Ident_receiver, "as_mut_ptr", "ident:fds", 1); (Ident_receiver, "as_ptr", "ident:msg", 1); (Ident_receiver, "len", "ident:msg", 1);
        (Ident_receiver, "as_mut_ptr", "ident:buf", 1); (Ident_receiver, "len", "ident:buf", 1); (Ident_receiver, "len", "ident:msg", 1);
        (Ident_receiver, "as_mut_ptr", "ident:sfds", 1); (Ident_receiver, "as_ptr", "ident:msg", 1); (Ident_receiver, "len", "ident:msg", 1);
        (Ident_receiver, "as_mut_ptr", "ident:b2", 1); (Ident_receiver, "len", "ident:b2", 1)];
    hm "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Call_receiver, "is_err", "assoc:var", 0); (Ident_receiver, "to_string_lossy", "ident:exe", 1); (Call_receiver, "into_owned", "chain:to_string_lossy", 1);
        (String_receiver, "into", "literal:string", 1); (Call_receiver, "any", "assoc:args", 1); (Ident_receiver, "push", "ident:cmds", 2);
        (String_receiver, "into", "literal:string", 2); (Ident_receiver, "push", "ident:cmds", 1); (Ident_receiver, "into", "ident:test_selector", 1);
        (Call_receiver, "expect", "assoc:current_dir", 1); (Ident_receiver, "clone", "ident:command_cwd", 1); (String_receiver, "into", "literal:string", 1);
        (String_receiver, "into", "literal:string", 1); (Ident_receiver, "wait", "ident:child", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hm "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Call_receiver, "expect", "assoc:new", 0); (Ident_receiver, "path", "ident:temp_dir", 0); (Call_receiver, "join", "chain:path", 0);
        (Call_receiver, "expect", "assoc:create_dir", 0); (Ident_receiver, "canonicalize", "ident:workspace", 0); (Call_receiver, "expect", "chain:canonicalize", 0);
        (Call_receiver, "expect", "assoc:from_absolute_path", 0)];
    hm "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Field_receiver, "push", "field:entries", 0); (Ident_receiver, "clone", "ident:workspace", 0); (Call_receiver, "into", "chain:clone", 0);
        (Field_receiver, "extend", "field:entries", 0); (Ident_receiver, "into_iter", "ident:restricted_paths", 0); (Call_receiver, "map", "chain:into_iter", 0)];
    hm "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hm "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Ident_receiver, "clone", "ident:workspace", 0); (Await_receiver, "expect", "await", 0); (Call_receiver, "wait_with_output", "chain:expect", 0);
        (Await_receiver, "expect", "await", 0)];
    hm "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Ident_receiver, "to_string", "ident:executable", 0); (Ident_receiver, "display", "ident:path", 0); (Call_receiver, "to_string", "chain:display", 0)];
    hm "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Field_receiver, "success", "field:status", 0); (Ident_receiver, "display", "ident:path", 0); (Field_receiver, "is_empty", "field:stdout", 0)];
    hm "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Call_receiver, "expect", "assoc:read_to_string", 0)];
    hm "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0); (Ident_receiver, "to_string", "ident:script", 0);
        (String_receiver, "to_string", "literal:string", 0); (Ident_receiver, "display", "ident:path", 0); (Call_receiver, "to_string", "chain:display", 0)];
    hm "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Ident_receiver, "as_path", "ident:target", 0); (Call_receiver, "file_name", "chain:as_path", 0); (Call_receiver, "expect", "chain:file_name", 0);
        (Call_receiver, "to_string_lossy", "chain:expect", 0); (Ident_receiver, "join", "ident:workspace", 0); (Ident_receiver, "join", "ident:workspace", 0);
        (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0); (String_receiver, "to_string", "literal:string", 0);
        (Ident_receiver, "display", "ident:target", 0); (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "display", "ident:ready", 0);
        (Call_receiver, "to_string", "chain:display", 0); (Ident_receiver, "display", "ident:proceed", 0); (Call_receiver, "to_string", "chain:display", 0);
        (Ident_receiver, "extend", "ident:command", 0); (Ident_receiver, "clone", "ident:workspace", 0); (Await_receiver, "expect", "await", 0);
        (Ident_receiver, "as_path", "ident:ready", 1); (Call_receiver, "exists", "chain:as_path", 1); (Await_receiver, "expect", "await", 0);
        (Call_receiver, "expect", "assoc:write", 0); (Ident_receiver, "wait_with_output", "ident:child", 0); (Await_receiver, "expect", "await", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hm "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Ident_receiver, "cmd_with_server", "ident:test", 0); (Ident_receiver, "get_program", "ident:cmd", 0); (Ident_receiver, "args", "ident:cli", 0);
        (Ident_receiver, "get_args", "ident:cmd", 0); (Call_receiver, "envs", "chain:args", 0); (Ident_receiver, "get_envs", "ident:cmd", 0);
        (Call_receiver, "filter_map", "chain:get_envs", 0); (Ident_receiver, "map", "ident:v", 0); (Call_receiver, "env", "chain:envs", 0);
        (Call_receiver, "current_dir", "chain:env", 0); (Ident_receiver, "cwd_path", "ident:test", 0); (Call_receiver, "arg", "chain:current_dir", 0);
        (Call_receiver, "stdin", "chain:arg", 0); (Call_receiver, "kill_on_drop", "chain:stdin", 0); (Ident_receiver, "arg", "ident:cli", 1);
        (Call_receiver, "stdout", "chain:arg", 1); (Ident_receiver, "stderr", "ident:cli", 1); (Call_receiver, "stdout", "chain:stderr", 1)];
    hm "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Ident_receiver, "cwd_path", "ident:test", 0); (Call_receiver, "join", "chain:cwd_path", 0); (Call_receiver, "arg", "assoc:new", 0);
        (Call_receiver, "status", "chain:arg", 0); (Try_receiver, "success", "try:status", 0); (Call_receiver, "open_receiver", "assoc:new", 0);
        (String_receiver, "repeat", "literal:string", 0); (Ident_receiver, "to_string", "ident:args", 0); (Ident_receiver, "command", "ident:pipe", 0);
        (Ident_receiver, "args", "ident:cli", 0); (Ident_receiver, "arg", "ident:cli", 0); (Ident_receiver, "arg", "ident:cli", 0);
        (Call_receiver, "spawn", "chain:arg", 0); (Ident_receiver, "read_u8", "ident:ready", 1); (Ident_receiver, "wait", "ident:cli", 1);
        (Field_receiver, "as_mut", "field:stdout", 1); (Call_receiver, "expect", "chain:as_mut", 1); (Field_receiver, "as_mut", "field:stderr", 1);
        (Call_receiver, "expect", "chain:as_mut", 1); (Ident_receiver, "read_exact", "ident:reader", 0); (Ident_receiver, "id", "ident:cli", 0);
        (Call_receiver, "expect", "chain:id", 0); (Call_receiver, "to_string", "chain:expect", 0); (Call_receiver, "args", "assoc:new", 0);
        (Call_receiver, "status", "chain:args", 0); (Try_receiver, "success", "try:status", 0); (Ident_receiver, "wait", "ident:cli", 0);
        (Try_receiver, "code", "try:double", 0); (Ident_receiver, "read", "ident:ready", 0)];

    (* exec/tests/suite/worktree.rs *)
    hm "exec/tests/suite/worktree.rs" "git" 24 false
      [(Call_receiver, "current_dir", "assoc:new", 0); (Call_receiver, "args", "chain:current_dir", 0); (Call_receiver, "args", "chain:args", 0);
        (Call_receiver, "output", "chain:args", 0); (Field_receiver, "success", "field:status", 0)];
    hm "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Field_receiver, "success", "field:status", 0); (Try_receiver, "lines", "try:from_utf8", 0); (Call_receiver, "map", "chain:lines", 0);
        (Call_receiver, "collect", "chain:map+turbofish", 0); (Ident_receiver, "iter", "ident:events", 0); (Call_receiver, "find", "chain:iter", 0);
        (Call_receiver, "and_then", "chain:find", 0); (Index_receiver, "as_str", "index:event", 0); (Call_receiver, "map", "chain:and_then", 0);
        (Call_receiver, "context", "chain:map", 0)];
  ]

let live_helper_method_case_count =
  List.length live_helper_method_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hm_file c.hm_name c.hm_line)
       live_helper_method_cases)

let all_entries =
  List.concat_map (fun c -> c.hm_entries)
    live_helper_method_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hm_entries)
       live_helper_method_cases)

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
       (fun (k, _, d, _) ->
         k = kind && contains d needle)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _) -> k = kind && d = detail)
       all_entries)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _) -> k = kind && s = subject)
       all_entries)

let subject_detail_count subject detail =
  List.length
    (List.filter
       (fun (_, s, d, _) -> s = subject && d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let kind_distinct_subjects kind =
  distinct
    (List.filter_map
       (fun (k, s, _, _) ->
         if k = kind then Some s else None)
       all_entries)

let kind_distinct_details kind =
  distinct
    (List.filter_map
       (fun (k, _, d, _) ->
         if k = kind then Some d else None)
       all_entries)

let cases_with_both kinds1 kinds2 =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (k, _, _, _) -> List.mem k kinds1)
           c.hm_entries
         && List.exists
              (fun (k, _, _, _) -> List.mem k kinds2)
              c.hm_entries)
       live_helper_method_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hm_file = domain then
          List.length c.hm_entries
        else 0)
    0 live_helper_method_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hm_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hm_entries)
        else 0)
    0 live_helper_method_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hm_file = domain
         && c.hm_entries <> [])
       live_helper_method_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hm_file = domain)
       live_helper_method_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hm_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hm_entries))
            = n)
       live_helper_method_cases)

let live_helper_method_goldens_check () =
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
  let round41_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_projection_surface
           in
           key c.hp_file c.hp_name c.hp_line)
         Codex_cli_live_test_helper_projection_surface
         .live_helper_projection_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-41 rows",
      live_helper_method_case_count = 141
      && row_keys = registry_keys
      && row_keys = round41_keys );
    ( "row order and async flags agree with round 41, \
       55 async",
      List.length
        (List.filter (fun c -> c.hm_async)
           live_helper_method_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_projection_surface
             in
             c.hm_file = d.hp_file && c.hm_name = d.hp_name
             && c.hm_line = d.hp_line
             && c.hm_async = d.hp_async)
           live_helper_method_cases
           Codex_cli_live_test_helper_projection_surface
           .live_helper_projection_cases );
    ( "2141 entries in 130 helpers, 11 without",
      List.length all_entries = 2141
      && List.length
           (List.filter
              (fun c -> c.hm_entries <> [])
              live_helper_method_cases)
         = 130
      && List.length
           (List.filter
              (fun c -> c.hm_entries = [])
              live_helper_method_cases)
         = 11 );
    ( "async-led: 53 of 55 async (1518), 77 of 86 sync \
       (623) carry entries",
      List.length
        (List.filter
           (fun c -> c.hm_async && c.hm_entries <> [])
           live_helper_method_cases)
      = 53
      && List.length
           (List.filter
              (fun c ->
                (not c.hm_async) && c.hm_entries <> [])
              live_helper_method_cases)
         = 77
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hm_async then
                 List.length c.hm_entries
               else 0)
           0 live_helper_method_cases
         = 1518 );
    ( "1711 integration, 289 exec, 72 support, 69 doctor \
       entries",
      domain_entries Integration_helper = 1711
      && domain_entries Exec_helper = 289
      && domain_entries Support_helper = 72
      && domain_entries Doctor_helper = 69 );
    ( "95/32/9/5 rows, 88/28/9/5 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 88
      && domain_cases Exec_helper = 28
      && domain_cases Support_helper = 9
      && domain_cases Doctor_helper = 5 );
    ( "39 files define helpers, all 39 carry entries",
      distinct
        (List.map (fun c -> c.hm_file)
           live_helper_method_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hm_entries <> [] then Some c.hm_file
                else None)
              live_helper_method_cases)
         = 39 );
    ( "max 487 entries in one helper, two scenario \
       helpers hold 853",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hm_entries))
        0 live_helper_method_cases
      = 487
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hm_name = "worktree_start_and_fork"
                 || c.hm_name = "daemon_startup"
               then List.length c.hm_entries
               else 0)
           0 live_helper_method_cases
         = 853 );
    ( "Ident_receiver 884 in 114, path 100, join 99, \
       home 52",
      kind_count Ident_receiver = 884
      && kind_cases Ident_receiver = 114
      && kind_subject_count Ident_receiver "path" = 100
      && kind_subject_count Ident_receiver "join" = 99
      && kind_detail_count Ident_receiver "ident:home"
         = 52
      && kind_distinct_subjects Ident_receiver = 148
      && kind_distinct_details Ident_receiver = 207 );
    ( "Call_receiver 865 in 89, chain 733, assoc 127, \
       turbofish-call 3, call 2",
      kind_count Call_receiver = 865
      && kind_cases Call_receiver = 89
      && kind_detail_contains_count Call_receiver "chain:"
         = 733
      && kind_detail_contains_count Call_receiver "assoc:"
         = 127
      && kind_detail_contains_count Call_receiver
           "turbofish-call:"
         = 3
      && kind_detail_count Call_receiver "chain:path" = 66
      && kind_detail_count Call_receiver "assoc:new" = 59 );
    ( "String_receiver 149 in 16, into 102, to_string 35, \
       6 methods",
      kind_count String_receiver = 149
      && kind_cases String_receiver = 16
      && kind_subject_count String_receiver "into" = 102
      && kind_subject_count String_receiver "to_string"
         = 35
      && kind_distinct_subjects String_receiver = 6
      && detail_count "literal:string" = 149 );
    ( "Field_receiver 101 in 47, success 34 on \
       field:status 36",
      kind_count Field_receiver = 101
      && kind_cases Field_receiver = 47
      && kind_subject_count Field_receiver "success" = 34
      && kind_detail_count Field_receiver "field:status"
         = 36
      && kind_subject_count Field_receiver "path" = 28 );
    ( "Index_receiver 46, as_array 23, as_str 13, \
       chained 8",
      kind_count Index_receiver = 46
      && kind_cases Index_receiver = 10
      && kind_subject_count Index_receiver "as_array" = 23
      && kind_subject_count Index_receiver "as_str" = 13
      && kind_detail_count Index_receiver "index:chained"
         = 8 );
    ( "Try_receiver 41, try:context 15, double 3, \
       await 2",
      kind_count Try_receiver = 41
      && kind_cases Try_receiver = 21
      && kind_detail_count Try_receiver "try:context" = 15
      && kind_detail_count Try_receiver "try:double" = 3
      && kind_detail_count Try_receiver "try:await" = 2
      && kind_subject_count Try_receiver "iter" = 6 );
    ( "Await_receiver 36 in 17, context 24, expect 5, \
       with_context 4",
      kind_count Await_receiver = 36
      && kind_cases Await_receiver = 17
      && kind_subject_count Await_receiver "context" = 24
      && kind_subject_count Await_receiver "expect" = 5
      && kind_subject_count Await_receiver "with_context"
         = 4
      && kind_distinct_subjects Await_receiver = 5 );
    ( "tail kinds: tuple 6 all tuple:0, array 5, macro 4, \
       paren-range 3, numeric 1",
      kind_count Tuple_receiver = 6
      && kind_detail_count Tuple_receiver "tuple:0" = 6
      && kind_count Array_receiver = 5
      && kind_count Macro_receiver = 4
      && kind_detail_count Macro_receiver "macro:format"
         = 3
      && kind_count Paren_receiver = 3
      && kind_detail_count Paren_receiver "paren:range"
         = 3
      && kind_count Numeric_receiver = 1
      && kind_subject_count Numeric_receiver "into" = 1 );
    ( "turbofish 20: collect 18, parse 2",
      detail_contains_count "+turbofish" = 20
      && subject_count "collect" = 28
      && subject_count "parse" = 3 );
    ( "229 distinct methods, 414 details, join 192, \
       path 128, into 113",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 229
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 414
      && subject_count "join" = 192
      && subject_count "path" = 128
      && subject_count "into" = 113
      && subject_count "context" = 79
      && subject_count "to_string" = 76
      && subject_count "env" = 71 );
    ( "recheck rounds 32/34: expect 29, with_context 10, \
       clone 28, map 29, take 13",
      subject_count "expect" = 29
      && subject_count "with_context" = 10
      && subject_count "clone" = 28
      && subject_count "as_str" = 27
      && subject_count "map" = 29
      && subject_count "insert" = 28
      && subject_count "iter" = 22
      && subject_count "take" = 13 );
    ( "depth 0 holds 1095, depth >= 4 holds 220, max \
       depth 8",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 1095
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 220
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 8 );
    ( "kinds per helper: 30 one, 49 two, 30 three, \
       2 nine, none seven",
      cases_with_kind_count 1 = 30
      && cases_with_kind_count 2 = 49
      && cases_with_kind_count 3 = 30
      && cases_with_kind_count 7 = 0
      && cases_with_kind_count 9 = 2 );
    ( "doctor call/ident/field only 48/17/4, numeric \
       exec-only, tuple integration-only",
      domain_kind_count Doctor_helper Call_receiver = 48
      && domain_kind_count Doctor_helper Ident_receiver
         = 17
      && domain_kind_count Doctor_helper Field_receiver
         = 4
      && domain_kind_count Exec_helper Numeric_receiver
         = 1
      && domain_kind_count Integration_helper
           Tuple_receiver
         = 6
      && domain_kind_count Support_helper String_receiver
         = 2 );
  ]
