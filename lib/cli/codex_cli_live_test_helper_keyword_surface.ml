(* Cli completeness deepening round 73: live-test
   helper-body keyword-spine surface (2026-12-26;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-72 transcribed the helper definitions,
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
   comma, paren-group and brace-group surfaces, but
   no round registered every Rust keyword the 141
   helper fns themselves spell in-body as one spine:
   let/if/await/mut/else/_/self/Self had their own
   rounds or taxonomy seats, while in, continue,
   return, async, match, use, loop, while, as, move,
   break, const, unsafe, struct, impl, fn, dyn and
   true/false were only ever counted inside another
   round's taxonomy, and eleven strict keywords
   (crate, enum, extern, mod, pub, ref, static,
   super, trait, type, where) were never registered
   as absent in-body.  This module transcribes that
   surface 1:1 per helper, in body order, over all
   67 live-test .rs files (string/comment/raw-string
   aware, nested fn interior excluded from its parent
   and counted in its own row while the fn keyword
   itself is entered in the parent, closure bodies
   included, attribute spans and signatures excluded;
   fn census reconciles exactly 565 = 424 cases +
   141 helpers, row set and order equal the round-20
   Helper_fn set and the round-72 rows with async
   agreement; extractor validated against known
   totals let 588, if 196, else 88, await 191, mut
   123, self 57, Self 10 and 79 standalone
   underscores, all reproduced exactly): 1,589
   entries in 124 helpers, the other 17 spelling no
   keyword in-body.  Async-led: all 55 async helpers
   carry 1,186 entries against 69 of 86 sync carrying
   403.  Domains integration 1,248/84, exec 236/26,
   doctor 34/5, support 71/9; 39 files define
   helpers, 38 carry entries; max 313 in
   worktree_start_and_fork, then daemon_startup 303
   -- the two hold 616 of the 1,589.  The kind is
   the keyword itself, the subject the next
   significant token (head name or punctuation class;
   literal/number for a literal seat), the detail
   prev:<previous significant token class>, the int
   the brace depth of the keyword inside the helper
   body (0 at body top level).  Head names and
   counts only, no fixture values.

   - The registered spine: let 588 in 113 helpers
     (subject mut 98, Some 27, _ 18; prev word:if 15
     if-let, word:while 3 while-let, and-and 4
     let-chains), if 196 in 34 (prev word:else 33
     else-if, subject let 15, bang 23 negated),
     await 191 in 55 (prev dot always; subject try
     80, semi 64), mut 123 in 59, else 88 in 17
     (subject open-brace 55, if 33, matching the
     else-if prev count term for term), _ 79 in 26,
     self 57 in 21 (subject dot 56), Self 10 in 9
     (subject open-brace 6 struct literals, path-sep
     4), false 39 in 15 and true 30 in 19.
   - The never-registered layer: for 26 in 14
     against in 25 in 14 -- the one for without an
     in is the impl Drop for StopDaemon seat (prev
     word:Drop) in worktree_start_and_fork;
     continue 24 in 5, return 23 in 18 (subject Ok
     18, Some 2, Err 1), async 17 in 11 (subject
     open-brace 15 blocks, move 2), match 15 in 10,
     use 12 in 4 (codex_core 4, std 3, tokio 2),
     loop 10 in 7, while 9 in 7 (subject bang 6,
     let 3), as 8 in 4 (subject star 4 pointer
     casts, usize 2, u32/u64 1 each -- the cast
     round entered only the 4 scalar targets), move
     6 in 5 (subject pipe 4 closures, open-brace 2
     async-move blocks), break 4 in 2, const 3 in 2
     (prev star 2 *const libc pointer types in
     unix_sock_body, one MODEL_LABEL const item at
     body start in daemon_startup), unsafe 2 in 2,
     and exactly one each of struct (StopDaemon),
     impl (Drop), fn (drop, the nested Drop fn
     entered in its parent row) and dyn (tokio, the
     AsyncRead trait object in check_sigterm_cleanup).
   - Absent in-body, registered: crate, enum,
     extern, mod, pub, ref, static, super, trait,
     type and where spell zero times across all 141
     helper bodies; 28 of the 39 strict keywords
     appear.  356 distinct subjects (mut 98, semi
     97, open-brace 96, dot 92, try 80), 44 distinct
     details (prev:semi 505, prev:dot 191,
     prev:close-brace 146, prev:open-brace 131,
     prev:word:let 116, prev:start 111).  Keyword
     depth 0/1/2/3/4/5/6/7/8 as
     810/373/172/79/51/58/17/18/11.  Kinds per
     helper: 17 none, 26 one, 28 two, 17 three, 11
     four, 17 five, 6 six, 4 seven, 7 eight, 4 nine,
     1 ten, 1 eleven, and the scenario helpers at 18
     and 20 kinds.  Recheck of rounds 39/49/65/66/67
     against this extractor (registered, earlier
     rounds not rewritten): let/if/else/await/mut/
     self/Self/_ totals reproduce exactly, so the
     keyword layer is the unregistered surface:
     1,589 keyword seats no round registered as one
     spine, in particular the 257 seats of the
     nineteen keywords outside every prior taxonomy
     and the eleven absent keywords.  Goldens cross-
     check the row set against the round-20 Helper_fn
     registry and the round-72 rows (exact set and
     order equality on file/name/line, async
     agreement) and pin every kind, subject and
     detail count, per-domain splits and depths.
     Nothing here runs a test; live replay of the 424
     stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper keyword data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_keyword_kind =
  | Let_kw
  | If_kw
  | Await_kw
  | Mut_kw
  | Else_kw
  | Underscore_kw
  | Self_kw
  | False_kw
  | True_kw
  | For_kw
  | In_kw
  | Continue_kw
  | Return_kw
  | Async_kw
  | Match_kw
  | Use_kw
  | Self_type_kw
  | Loop_kw
  | While_kw
  | As_kw
  | Move_kw
  | Break_kw
  | Const_kw
  | Unsafe_kw
  | Struct_kw
  | Impl_kw
  | Fn_kw
  | Dyn_kw

type helper_keyword_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_keyword_case = {
  hkw_file : string;
  hkw_name : string;
  hkw_line : int;
  hkw_async : bool;
  hkw_entries :
    (helper_keyword_kind * string * string * int) list;
      (* kind, next-token subject, prev:<class> detail,
         brace depth, in body order *)
}

let hkw file name line async_ entries =
  {
    hkw_file = file;
    hkw_name = name;
    hkw_line = line;
    hkw_async = async_;
    hkw_entries = entries;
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

let live_helper_keyword_cases =
  [

    (* cli/tests/app_server.rs *)
    hkw "cli/tests/app_server.rs" "codex_command" 14 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hkw "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "daemon", "prev:word:let", 0);
       (Let_kw, "standalone", "prev:semi", 0); (Let_kw, "package", "prev:semi", 0);
       (If_kw, "action", "prev:equals", 0); (Else_kw, "open-brace", "prev:close-brace", 0);
       (For_kw, "directory", "prev:semi", 0); (In_kw, "open-bracket", "prev:word:directory", 0);
       (For_kw, "helper", "prev:semi", 0); (In_kw, "open-bracket", "prev:word:helper", 0);
       (Let_kw, "target", "prev:close-brace", 0); (If_kw, "cfg", "prev:comma", 0);
       (Else_kw, "if", "prev:close-brace", 0); (If_kw, "cfg", "prev:word:else", 0);
       (Else_kw, "open-brace", "prev:close-brace", 0); (If_kw, "action", "prev:semi", 0);
       (Let_kw, "cli_selection", "prev:close-brace", 0); (Let_kw, "state", "prev:semi", 0);
       (If_kw, "initial", "prev:semi", 0); (If_kw, "action", "prev:semi", 1);
       (For_kw, "log", "prev:open-brace", 2); (In_kw, "open-bracket", "prev:word:log", 2);
       (Let_kw, "cli_before", "prev:semi", 0); (Let_kw, "result", "prev:semi", 0);
       (Let_kw, "output", "prev:semi", 0); (Let_kw, "dedicated", "prev:semi", 0);
       (Let_kw, "open-paren", "prev:semi", 0); (Match_kw, "initial", "prev:equals", 0);
       (Let_kw, "legacy_updater", "prev:semi", 0); (Match_kw, "initial", "prev:equals", 0);
       (If_kw, "action", "prev:semi", 0); (Let_kw, "initial_current", "prev:open-brace", 1);
       (Let_kw, "current", "prev:semi", 1); (Let_kw, "original", "prev:semi", 1);
       (Let_kw, "original_pid", "prev:semi", 1); (Let_kw, "settings_before", "prev:semi", 1);
       (Let_kw, "refused", "prev:semi", 1); (If_kw, "initial", "prev:semi", 1);
       (Let_kw, "invalid", "prev:semi", 1); (If_kw, "initial", "prev:semi", 1);
       (Let_kw, "replaced", "prev:semi", 1); (Let_kw, "output", "prev:semi", 1);
       (If_kw, "let", "prev:semi", 1); (Let_kw, "Some", "prev:word:if", 1); (If_kw, "initial", "prev:semi", 1);
       (If_kw, "action", "prev:close-brace", 0); (False_kw, "close-paren", "prev:comma", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hkw "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Let_kw, "home", "prev:start", 0); (Let_kw, "codex", "prev:semi", 0);
       (Let_kw, "codex_source", "prev:semi", 0); (Let_kw, "target", "prev:semi", 0);
       (If_kw, "cfg", "prev:equals", 0); (Else_kw, "open-brace", "prev:close-brace", 0);
       (Let_kw, "standalone", "prev:semi", 0); (Let_kw, "release_name", "prev:semi", 0);
       (Let_kw, "managed", "prev:semi", 0); (If_kw, "std", "prev:close-brace", 0);
       (Let_kw, "state", "prev:semi", 0); (Self_type_kw, "open-brace", "prev:open-paren", 0)];
    hkw "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "command", "prev:word:let", 0);
       (Self_kw, "dot", "prev:amp", 0); (Self_kw, "dot", "prev:comma", 0)];
    hkw "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Let_kw, "output", "prev:start", 0); (Self_kw, "dot", "prev:equals", 0)];
    hkw "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Let_kw, "record", "prev:start", 0); (Self_kw, "dot", "prev:open-paren", 0);
       (As_kw, "u32", "prev:try", 0)];
    hkw "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(If_kw, "let", "prev:start", 0); (Let_kw, "Some", "prev:word:if", 0);
       (Mut_kw, "child", "prev:open-paren", 0); (Self_kw, "dot", "prev:equals", 0);
       (Let_kw, "_", "prev:open-brace", 1); (Underscore_kw, "equals", "prev:word:let", 1);
       (Let_kw, "_", "prev:semi", 1); (Underscore_kw, "equals", "prev:word:let", 1);
       (Let_kw, "_", "prev:close-brace", 0); (Underscore_kw, "equals", "prev:word:let", 0);
       (Self_kw, "dot", "prev:equals", 0); (If_kw, "let", "prev:semi", 0); (Let_kw, "Ok", "prev:word:if", 0);
       (Self_kw, "dot", "prev:equals", 0); (Let_kw, "_", "prev:open-brace", 1);
       (Underscore_kw, "equals", "prev:word:let", 1)];
    hkw "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Let_kw, "raw_pid", "prev:start", 0); (Unsafe_kw, "open-brace", "prev:open-paren", 0)];
    hkw "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Let_kw, "deadline", "prev:start", 0); (Loop_kw, "open-brace", "prev:semi", 0);
       (Let_kw, "output", "prev:open-brace", 1); (Let_kw, "state", "prev:semi", 1);
       (If_kw, "bang", "prev:semi", 1); (Return_kw, "Ok", "prev:open-brace", 2)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hkw "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Let_kw, "_", "prev:start", 0); (Underscore_kw, "equals", "prev:word:let", 0);
       (Self_kw, "dot", "prev:equals", 0)];

    (* cli/tests/cloud_config.rs *)
    hkw "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Let_kw, "server", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "chatgpt_base_url", "prev:semi", 0); (Let_kw, "codex_home", "prev:semi", 0);
       (Let_kw, "user_config", "prev:semi", 0); (Let_kw, "bootstrap_config", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (If_kw, "bootstrap_config", "prev:semi", 0);
       (Return_kw, "Ok", "prev:semi", 1); (Let_kw, "mcp_url", "prev:semi", 0);
       (Self_type_kw, "open-brace", "prev:open-paren", 0)];
    hkw "cli/tests/cloud_config.rs" "new" 105 true
      [(Let_kw, "Some", "prev:start", 0); (Self_type_kw, "path-sep", "prev:equals", 0);
       (Await_kw, "try", "prev:dot", 0); (Else_kw, "open-brace", "prev:try", 0);
       (Return_kw, "Ok", "prev:open-brace", 1); (Let_kw, "mcp_url", "prev:semi", 0);
       (Let_kw, "managed_config", "prev:semi", 0); (Await_kw, "semi", "prev:dot", 0)];
    hkw "cli/tests/cloud_config.rs" "command" 142 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "command", "prev:word:let", 0);
       (True_kw, "close-paren", "prev:open-paren", 0); (Self_kw, "dot", "prev:open-paren", 0);
       (Self_kw, "dot", "prev:comma", 0)];
    hkw "cli/tests/cloud_config.rs" "output" 160 true
      [(Let_kw, "output", "prev:start", 0); (Self_kw, "dot", "prev:equals", 0); (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Self_kw, "dot", "prev:open-paren", 0); (Self_kw, "dot", "prev:comma", 0)];
    hkw "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Await_kw, "semi", "prev:dot", 0); (Let_kw, "layer", "prev:semi", 0); (Await_kw, "semi", "prev:dot", 0)];
    hkw "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Let_kw, "output", "prev:start", 0); (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Let_kw, "fixture", "prev:start", 0); (Await_kw, "try", "prev:dot", 0);
       (Let_kw, "server", "prev:semi", 0); (If_kw, "let", "prev:semi", 0); (Let_kw, "Some", "prev:word:if", 0);
       (Await_kw, "semi", "prev:dot", 1); (Await_kw, "semi", "prev:dot", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "command", "prev:word:let", 0); (Let_kw, "output", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "stderr", "prev:semi", 0);
       (Let_kw, "requests", "prev:semi", 0); (Await_kw, "dot", "prev:dot", 0);
       (Let_kw, "paths", "prev:semi", 0); (Underscore_kw, "gt", "prev:lt", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hkw "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Let_kw, "model", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "requests", "prev:semi", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "server", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0);
       (Let_kw, "socket_path", "prev:semi", 0); (Async_kw, "open-brace", "prev:comma", 0);
       (While_kw, "bang", "prev:open-brace", 1); (Await_kw, "semi", "prev:dot", 2);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "endpoint", "prev:semi", 0); (Let_kw, "app", "prev:semi", 0);
       (False_kw, "comma", "prev:colon", 1); (True_kw, "comma", "prev:colon", 1);
       (False_kw, "comma", "prev:colon", 1); (Await_kw, "try", "prev:dot", 0);
       (Let_kw, "started", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0);
       (Self_type_kw, "open-brace", "prev:open-paren", 0)];
    hkw "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "command", "prev:word:let", 0);
       (Self_kw, "dot", "prev:amp", 0); (Self_kw, "dot", "prev:comma", 0);
       (Self_kw, "dot", "prev:open-paren", 0); (True_kw, "close-paren", "prev:open-paren", 0)];

    (* cli/tests/daemon_startup.rs *)
    hkw "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Let_kw, "proc", "prev:start", 0); (Let_kw, "environment", "prev:semi", 0);
       (For_kw, "open-paren", "prev:semi", 0); (In_kw, "open-bracket", "prev:close-paren", 0);
       (Let_kw, "expected", "prev:open-brace", 1)];
    hkw "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Const_kw, "MODEL_LABEL", "prev:start", 0); (Let_kw, "elevated", "prev:semi", 0);
       (Let_kw, "elevated", "prev:semi", 0); (False_kw, "semi", "prev:equals", 0);
       (Let_kw, "elevated_launch", "prev:semi", 0); (Let_kw, "custom_oss", "prev:semi", 0);
       (Let_kw, "codex", "prev:semi", 0); (Let_kw, "workspace", "prev:semi", 0);
       (Let_kw, "workspace_path", "prev:semi", 0); (Let_kw, "home", "prev:semi", 0);
       (Let_kw, "home", "prev:semi", 0); (Let_kw, "mismatch", "prev:semi", 0);
       (Let_kw, "bedrock_onboarding", "prev:semi", 0); (Let_kw, "trust_restart", "prev:semi", 0);
       (If_kw, "trust_restart", "prev:semi", 0); (Let_kw, "model", "prev:close-brace", 0);
       (If_kw, "command", "prev:equals", 0); (Await_kw, "comma", "prev:dot", 1);
       (Else_kw, "open-brace", "prev:close-brace", 0); (If_kw, "command", "prev:comma", 0);
       (Else_kw, "if", "prev:close-brace", 0); (If_kw, "command", "prev:word:else", 0);
       (Else_kw, "if", "prev:close-brace", 0); (If_kw, "command", "prev:word:else", 0);
       (Else_kw, "open-brace", "prev:close-brace", 0); (If_kw, "custom_oss", "prev:comma", 0);
       (Else_kw, "if", "prev:close-brace", 0); (If_kw, "let", "prev:word:else", 0);
       (Let_kw, "Some", "prev:word:if", 0); (Else_kw, "if", "prev:close-brace", 0);
       (If_kw, "command", "prev:word:else", 0); (Else_kw, "if", "prev:close-brace", 0);
       (If_kw, "matches", "prev:word:else", 0); (Else_kw, "if", "prev:close-brace", 0);
       (If_kw, "bedrock_onboarding", "prev:word:else", 0); (Else_kw, "open-brace", "prev:close-brace", 0);
       (If_kw, "trust_restart", "prev:comma", 0); (Else_kw, "if", "prev:close-brace", 0);
       (If_kw, "command", "prev:word:else", 0); (Else_kw, "open-brace", "prev:close-brace", 0);
       (Let_kw, "persisted", "prev:semi", 0); (Let_kw, "disabling", "prev:semi", 0);
       (Let_kw, "restart", "prev:semi", 0); (If_kw, "bang", "prev:semi", 0);
       (Let_kw, "mut", "prev:close-brace", 0); (Mut_kw, "env", "prev:word:let", 0);
       (Underscore_kw, "comma", "prev:lt", 0); (Underscore_kw, "shr", "prev:comma", 0);
       (For_kw, "key", "prev:semi", 0); (In_kw, "open-bracket", "prev:word:key", 0);
       (Let_kw, "user_home", "prev:close-brace", 0); (If_kw, "command", "prev:semi", 0);
       (Let_kw, "path", "prev:semi", 1); (Let_kw, "token", "prev:semi", 0); (If_kw, "matches", "prev:semi", 0);
       (Underscore_kw, "pipe", "prev:comma", 1); (Let_kw, "mut", "prev:close-brace", 0);
       (Mut_kw, "args", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "steps", "prev:word:let", 0); (If_kw, "matches", "prev:semi", 0);
       (Let_kw, "managed", "prev:open-brace", 1); (If_kw, "cfg", "prev:open-paren", 1);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Underscore_kw, "pipe", "prev:pipe", 1);
       (If_kw, "command", "prev:semi", 1); (Await_kw, "try", "prev:dot", 2);
       (If_kw, "persisted", "prev:comma", 2); (Else_kw, "open-brace", "prev:close-brace", 2);
       (Let_kw, "pid_file", "prev:close-brace", 0); (Let_kw, "result", "prev:semi", 0);
       (Async_kw, "open-brace", "prev:equals", 0); (Let_kw, "mut", "prev:open-brace", 1);
       (Mut_kw, "existing_daemon", "prev:word:let", 1); (If_kw, "matches", "prev:equals", 1);
       (If_kw, "command", "prev:open-brace", 2); (Let_kw, "started", "prev:close-brace", 2);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Let_kw, "expected", "prev:semi", 1);
       (If_kw, "command", "prev:equals", 1); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "matches", "prev:word:else", 1); (If_kw, "command", "prev:open-brace", 2);
       (Let_kw, "sqlite", "prev:open-brace", 3); (Let_kw, "missing_id", "prev:close-brace", 2);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "command", "prev:word:else", 1);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "command", "prev:word:else", 1);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "command", "prev:word:else", 1);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "custom_oss", "prev:word:else", 1);
       (If_kw, "command", "prev:semi", 2); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "command", "prev:word:else", 1); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "command", "prev:word:else", 1); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "trust_restart", "prev:word:else", 1); (If_kw, "command", "prev:semi", 2);
       (Else_kw, "open-brace", "prev:close-brace", 2); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "command", "prev:word:else", 1); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "command", "prev:word:else", 1); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "elevated_launch", "prev:word:else", 1); (If_kw, "let", "prev:open-brace", 2);
       (Let_kw, "Some", "prev:word:if", 2); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "command", "prev:word:else", 1); (Else_kw, "if", "prev:close-brace", 1);
       (If_kw, "mismatch", "prev:word:else", 1); (If_kw, "disabling", "prev:open-paren", 2);
       (Else_kw, "open-brace", "prev:close-brace", 2); (Let_kw, "input", "prev:semi", 2);
       (Match_kw, "command", "prev:equals", 2); (Underscore_kw, "fat-arrow", "prev:comma", 3);
       (If_kw, "command", "prev:semi", 2); (Else_kw, "open-brace", "prev:close-brace", 2);
       (If_kw, "restart", "prev:semi", 3); (Else_kw, "open-brace", "prev:close-brace", 3);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "command", "prev:word:else", 1);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "bedrock_onboarding", "prev:word:else", 1);
       (Else_kw, "open-brace", "prev:close-brace", 1); (If_kw, "command", "prev:semi", 2);
       (Let_kw, "thread_id", "prev:open-brace", 3); (Let_kw, "sessions", "prev:semi", 3);
       (Let_kw, "metadata", "prev:semi", 3); (Let_kw, "message", "prev:semi", 3);
       (Else_kw, "open-brace", "prev:close-brace", 2); (If_kw, "elevated", "prev:semi", 2);
       (Else_kw, "open-brace", "prev:close-brace", 2); (Let_kw, "program", "prev:semi", 1);
       (If_kw, "cfg", "prev:equals", 1); (Else_kw, "open-brace", "prev:close-brace", 1);
       (Let_kw, "spawned", "prev:semi", 1); (Await_kw, "try", "prev:dot", 1); (Let_kw, "exit", "prev:semi", 1);
       (Let_kw, "session", "prev:semi", 1); (Let_kw, "writer", "prev:semi", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "stdout", "prev:word:let", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "output", "prev:word:let", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "initial_agents_screen", "prev:word:let", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "screen", "prev:word:let", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "queries", "prev:word:let", 1);
       (Let_kw, "timeout", "prev:semi", 1); (If_kw, "disabling", "prev:open-paren", 1);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Let_kw, "result", "prev:semi", 1);
       (Async_kw, "open-brace", "prev:comma", 1); (Loop_kw, "open-brace", "prev:open-brace", 2);
       (Let_kw, "bytes", "prev:open-brace", 3); (If_kw, "steps", "prev:comma", 4);
       (Underscore_kw, "close-paren", "prev:comma", 4); (Await_kw, "try", "prev:dot", 5);
       (Continue_kw, "semi", "prev:semi", 5); (Let_kw, "Some", "prev:semi", 3);
       (Else_kw, "open-brace", "prev:word:bytes", 3); (Break_kw, "close-brace", "prev:open-brace", 4);
       (If_kw, "command", "prev:semi", 3); (For_kw, "open-paren", "prev:close-brace", 3);
       (In_kw, "amp", "prev:close-paren", 3); (Mut_kw, "queries", "prev:amp", 3);
       (If_kw, "bang", "prev:open-brace", 4); (Await_kw, "try", "prev:dot", 5);
       (If_kw, "command", "prev:close-brace", 3); (Continue_kw, "semi", "prev:open-brace", 4);
       (Let_kw, "text", "prev:close-brace", 3); (If_kw, "let", "prev:semi", 3);
       (Let_kw, "Some", "prev:word:if", 3); (If_kw, "command", "prev:open-brace", 4);
       (If_kw, "bang", "prev:semi", 5); (Continue_kw, "semi", "prev:open-brace", 6);
       (If_kw, "open-paren", "prev:close-brace", 4); (Continue_kw, "semi", "prev:open-brace", 5);
       (If_kw, "command", "prev:close-brace", 4); (If_kw, "star", "prev:open-brace", 5);
       (If_kw, "star", "prev:close-brace", 5); (Continue_kw, "semi", "prev:open-brace", 6);
       (If_kw, "open-paren", "prev:close-brace", 5); (Continue_kw, "semi", "prev:open-brace", 6);
       (If_kw, "disabling", "prev:close-brace", 4); (Let_kw, "settings", "prev:semi", 5);
       (If_kw, "persisted", "prev:semi", 5); (True_kw, "close-paren", "prev:eq-eq", 6);
       (Else_kw, "open-brace", "prev:close-brace", 5); (If_kw, "trust_restart", "prev:close-brace", 4);
       (Let_kw, "restarted", "prev:open-brace", 5); (True_kw, "close-paren", "prev:open-paren", 5);
       (Await_kw, "try", "prev:dot", 5); (Else_kw, "open-brace", "prev:close-brace", 4);
       (Await_kw, "try", "prev:dot", 5); (Else_kw, "if", "prev:close-brace", 3);
       (If_kw, "steps", "prev:word:else", 3); (If_kw, "command", "prev:open-brace", 4);
       (If_kw, "matches", "prev:close-brace", 4); (Let_kw, "hint", "prev:open-brace", 5);
       (Underscore_kw, "close-paren", "prev:comma", 5); (If_kw, "trust_restart", "prev:close-brace", 4);
       (Let_kw, "config", "prev:open-brace", 5); (If_kw, "command", "prev:close-brace", 4);
       (Let_kw, "transition", "prev:open-brace", 5); (Let_kw, "transition", "prev:semi", 5);
       (Underscore_kw, "shr", "prev:lt", 5); (Let_kw, "snapshot", "prev:semi", 5);
       (If_kw, "mismatch", "prev:close-brace", 4); (Let_kw, "previous_pid", "prev:open-brace", 5);
       (If_kw, "command", "prev:semi", 5); (Else_kw, "open-brace", "prev:close-brace", 5);
       (If_kw, "restart", "prev:semi", 6); (Let_kw, "settings", "prev:open-brace", 7);
       (Let_kw, "flag", "prev:semi", 7); (If_kw, "disabling", "prev:equals", 7);
       (Else_kw, "open-brace", "prev:close-brace", 7); (False_kw, "close-brace", "prev:colon", 8);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "command", "prev:word:else", 4);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "command", "prev:word:else", 4);
       (Use_kw, "base64", "prev:open-brace", 5); (Use_kw, "sha2", "prev:semi", 5);
       (Let_kw, "status", "prev:semi", 5); (Let_kw, "Some", "prev:semi", 5);
       (Else_kw, "open-brace", "prev:close-paren", 5); (Continue_kw, "semi", "prev:open-brace", 6);
       (Let_kw, "executable", "prev:semi", 5); (Let_kw, "argv", "prev:semi", 5);
       (Let_kw, "cwd", "prev:semi", 5); (Let_kw, "restore", "prev:semi", 5);
       (For_kw, "open-paren", "prev:semi", 5); (In_kw, "open-bracket", "prev:close-paren", 5);
       (Await_kw, "try", "prev:dot", 6); (Loop_kw, "open-brace", "prev:semi", 6);
       (If_kw, "let", "prev:open-brace", 7); (Let_kw, "Some", "prev:word:if", 7);
       (Underscore_kw, "comma", "prev:open-paren", 7); (Let_kw, "Some", "prev:and-and", 7);
       (Underscore_kw, "close-paren", "prev:comma", 7); (Let_kw, "open-paren", "prev:open-brace", 8);
       (Let_kw, "digest", "prev:semi", 8); (Let_kw, "open-paren", "prev:semi", 8);
       (Let_kw, "pid", "prev:semi", 8); (If_kw, "action", "prev:semi", 8);
       (Let_kw, "open-paren", "prev:close-brace", 8); (Break_kw, "semi", "prev:semi", 8);
       (Let_kw, "bytes", "prev:close-brace", 7); (Await_kw, "dot", "prev:dot", 7);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "command", "prev:word:else", 4);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "command", "prev:word:else", 4);
       (Let_kw, "previous_pid", "prev:open-brace", 5); (Else_kw, "if", "prev:close-brace", 4);
       (If_kw, "let", "prev:word:else", 4); (Let_kw, "Some", "prev:word:if", 4);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "elevated_launch", "prev:word:else", 4);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "bedrock_onboarding", "prev:word:else", 4);
       (Else_kw, "if", "prev:close-brace", 4); (If_kw, "command", "prev:word:else", 4);
       (If_kw, "bang", "prev:semi", 5); (Let_kw, "contents", "prev:open-brace", 6);
       (Let_kw, "warning", "prev:semi", 6); (Return_kw, "Ok", "prev:close-brace", 4);
       (Underscore_kw, "comma", "prev:lt", 4); (Await_kw, "semi", "prev:dot", 1);
       (If_kw, "matches", "prev:semi", 1); (Let_kw, "status", "prev:open-brace", 2);
       (Await_kw, "try", "prev:dot", 2); (Underscore_kw, "comma", "prev:lt", 1);
       (Underscore_kw, "close-paren", "prev:comma", 1); (Await_kw, "semi", "prev:dot", 0);
       (If_kw, "elevated", "prev:semi", 0); (Let_kw, "Ok", "prev:and-and", 0);
       (Return_kw, "Ok", "prev:semi", 1); (Let_kw, "stopped", "prev:close-brace", 0);
       (Let_kw, "open-paren", "prev:semi", 0); (If_kw, "let", "prev:semi", 0);
       (Let_kw, "Some", "prev:word:if", 0); (Let_kw, "requests", "prev:open-brace", 1);
       (Await_kw, "semi", "prev:dot", 1); (Let_kw, "open-bracket", "prev:semi", 1);
       (Else_kw, "open-brace", "prev:close-paren", 1); (Let_kw, "mode", "prev:semi", 1);
       (Await_kw, "try", "prev:dot", 1); (Let_kw, "expected", "prev:semi", 1);
       (Match_kw, "mode", "prev:equals", 1); (False_kw, "close-paren", "prev:open-paren", 2);
       (True_kw, "close-paren", "prev:open-paren", 2); (For_kw, "open-paren", "prev:semi", 1);
       (In_kw, "open-bracket", "prev:close-paren", 1); (Let_kw, "body", "prev:open-brace", 2);
       (Let_kw, "search", "prev:semi", 2)];

    (* cli/tests/debug_clear_memories.rs *)
    hkw "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/debug_models.rs *)
    hkw "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hkw "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Let_kw, "server", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0);
       (For_kw, "open-paren", "prev:semi", 0); (In_kw, "open-bracket", "prev:close-paren", 0);
       (Await_kw, "semi", "prev:dot", 1); (Let_kw, "home", "prev:close-brace", 0)];
    hkw "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "command", "prev:word:let", 0);
       (For_kw, "name", "prev:semi", 0); (In_kw, "open-bracket", "prev:word:name", 0)];
    hkw "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Let_kw, "output", "prev:start", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hkw "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Let_kw, "root", "prev:start", 0); (Let_kw, "home", "prev:semi", 0);
       (Let_kw, "program", "prev:semi", 0); (Let_kw, "source", "prev:semi", 0);
       (If_kw, "std", "prev:close-brace", 0); (Let_kw, "workspace", "prev:close-brace", 0);
       (Let_kw, "bin", "prev:semi", 0); (Let_kw, "marker", "prev:semi", 0); (For_kw, "name", "prev:semi", 0);
       (In_kw, "open-bracket", "prev:word:name", 0); (Let_kw, "executable", "prev:open-brace", 2);
       (Let_kw, "path", "prev:semi", 0); (Self_type_kw, "open-brace", "prev:open-paren", 0)];
    hkw "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "command", "prev:word:let", 0);
       (Self_kw, "dot", "prev:amp", 0); (Self_kw, "dot", "prev:amp", 0); (Self_kw, "dot", "prev:amp", 0);
       (Self_kw, "dot", "prev:comma", 0); (Self_kw, "dot", "prev:amp", 0); (Self_kw, "dot", "prev:amp", 0);
       (Self_kw, "dot", "prev:comma", 0); (Self_kw, "dot", "prev:comma", 0)];

    (* cli/tests/exec_server.rs *)
    hkw "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Let_kw, "home", "prev:start", 0); (Let_kw, "config_server", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "auth_path", "prev:semi", 0); (Let_kw, "auth_server", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (False_kw, "comma", "prev:colon", 1);
       (Await_kw, "semi", "prev:dot", 0); (Await_kw, "semi", "prev:dot", 0); (If_kw, "bang", "prev:semi", 0);
       (Let_kw, "account", "prev:open-brace", 1); (Match_kw, "change", "prev:equals", 1);
       (If_kw, "matches", "prev:semi", 1); (Await_kw, "semi", "prev:dot", 2);
       (Let_kw, "response", "prev:close-brace", 1); (False_kw, "comma", "prev:colon", 2);
       (Let_kw, "response", "prev:semi", 1); (If_kw, "matches", "prev:equals", 1);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Await_kw, "semi", "prev:dot", 1);
       (Let_kw, "expected_registry_requests", "prev:close-brace", 0); (Match_kw, "change", "prev:equals", 0);
       (Let_kw, "second_bearer", "prev:semi", 0); (If_kw, "matches", "prev:equals", 0);
       (Else_kw, "open-brace", "prev:close-brace", 0); (Let_kw, "registry", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "registration_path", "prev:semi", 0);
       (Let_kw, "open-paren", "prev:semi", 0); (Mut_kw, "credential_change_rx", "prev:comma", 0);
       (Move_kw, "pipe", "prev:open-paren", 0); (Underscore_kw, "colon", "prev:pipe", 0);
       (Let_kw, "result", "prev:open-brace", 1); (Match_kw, "change", "prev:equals", 1);
       (Let_kw, "_", "prev:semi", 1); (Underscore_kw, "equals", "prev:word:let", 1);
       (Await_kw, "semi", "prev:dot", 0); (Await_kw, "semi", "prev:dot", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "command", "prev:word:let", 0); (True_kw, "close-paren", "prev:open-paren", 0);
       (Let_kw, "result", "prev:semi", 0); (Await_kw, "semi", "prev:dot", 0); (Await_kw, "dot", "prev:dot", 0);
       (Let_kw, "output", "prev:semi", 0); (Let_kw, "credential_update", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Await_kw, "semi", "prev:dot", 0); (Await_kw, "semi", "prev:dot", 0);
       (Await_kw, "dot", "prev:dot", 0); (As_kw, "usize", "prev:word:expected_registry_requests", 0)];
    hkw "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Let_kw, "open-paren", "prev:start", 0); (Underscore_kw, "close-paren", "prev:comma", 0);
       (Await_kw, "dot", "prev:dot", 0); (Await_kw, "dot", "prev:dot", 0)];
    hkw "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Let_kw, "requests", "prev:start", 0); (Await_kw, "dot", "prev:dot", 0);
       (Let_kw, "request", "prev:semi", 0); (Let_kw, "body", "prev:semi", 0)];
    hkw "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Loop_kw, "open-brace", "prev:start", 0); (Let_kw, "Some", "prev:open-brace", 3);
       (Else_kw, "open-brace", "prev:word:message", 3); (Break_kw, "semi", "prev:open-brace", 4);
       (Await_kw, "try", "prev:dot", 3); (Let_kw, "Some", "prev:open-brace", 3);
       (Else_kw, "open-brace", "prev:word:message", 3); (Break_kw, "semi", "prev:open-brace", 4);
       (Await_kw, "try", "prev:dot", 3)];
    hkw "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "encoded", "prev:word:let", 0);
       (Await_kw, "try", "prev:dot", 0); (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Loop_kw, "open-brace", "prev:start", 0); (Let_kw, "mut", "prev:open-brace", 1);
       (Mut_kw, "line", "prev:word:let", 1); (If_kw, "stdout", "prev:semi", 1);
       (Mut_kw, "line", "prev:amp", 1); (Await_kw, "try", "prev:dot", 1);
       (Let_kw, "message", "prev:close-brace", 1); (If_kw, "message", "prev:semi", 1);
       (Return_kw, "Ok", "prev:semi", 2)];
    hkw "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Let_kw, "found", "prev:start", 0); (Let_kw, "actual_attributes", "prev:open-brace", 1);
       (Let_kw, "attributes_match", "prev:semi", 1); (Let_kw, "actual_value", "prev:semi", 1)];

    (* cli/tests/features.rs *)
    hkw "cli/tests/features.rs" "codex_command" 22 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/login.rs *)
    hkw "cli/tests/login.rs" "codex_command" 33 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "command", "prev:word:let", 0)];
    hkw "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hkw "cli/tests/login.rs" "read_auth_json" 59 false
      [(Let_kw, "auth_json", "prev:start", 0)];

    (* cli/tests/marketplace_add.rs *)
    hkw "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hkw "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hkw "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Let_kw, "root", "prev:start", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hkw "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hkw "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/mcp_list.rs *)
    hkw "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "servers", "prev:word:let", 0);
       (Await_kw, "try", "prev:dot", 0)];

    (* cli/tests/mcp_login.rs *)
    hkw "cli/tests/mcp_login.rs" "new" 41 true
      [(Self_type_kw, "path-sep", "prev:start", 0); (Await_kw, "body-tail", "prev:dot", 0)];
    hkw "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Let_kw, "server", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "home", "prev:semi", 0); (Let_kw, "issuer", "prev:semi", 0);
       (Let_kw, "saved_client_secret", "prev:semi", 0); (Let_kw, "saved_scopes", "prev:semi", 0);
       (If_kw, "scopes", "prev:equals", 0); (Else_kw, "open-brace", "prev:close-brace", 0);
       (Let_kw, "fixture", "prev:semi", 0); (Self_type_kw, "open-brace", "prev:equals", 0);
       (Await_kw, "semi", "prev:dot", 0)];
    hkw "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Self_kw, "dot", "prev:colon", 1); (Self_kw, "dot", "prev:comma", 1); (Self_kw, "dot", "prev:comma", 1);
       (True_kw, "comma", "prev:colon", 1); (If_kw, "client_secret", "prev:open-bracket", 1);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Self_kw, "dot", "prev:amp", 0);
       (Await_kw, "semi", "prev:dot", 0); (Move_kw, "pipe", "prev:open-paren", 0);
       (Let_kw, "body", "prev:open-brace", 1); (Underscore_kw, "comma", "prev:lt", 1);
       (Underscore_kw, "gt", "prev:comma", 1); (Self_kw, "dot", "prev:amp", 0);
       (Await_kw, "semi", "prev:dot", 0)];
    hkw "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "challenge", "prev:word:let", 0);
       (Self_kw, "dot", "prev:comma", 0); (If_kw, "let", "prev:semi", 0); (Let_kw, "Some", "prev:word:if", 0);
       (Self_kw, "dot", "prev:amp", 0); (Await_kw, "semi", "prev:dot", 0); (Self_kw, "dot", "prev:colon", 1);
       (Self_kw, "dot", "prev:open-bracket", 1); (Self_kw, "dot", "prev:amp", 0);
       (Await_kw, "semi", "prev:dot", 0)];
    hkw "cli/tests/mcp_login.rs" "start" 136 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "child", "prev:word:let", 0);
       (True_kw, "close-paren", "prev:open-paren", 0); (Self_kw, "dot", "prev:open-paren", 0);
       (Self_kw, "dot", "prev:comma", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "stdout", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "transcript", "prev:word:let", 0); (Let_kw, "authorization_url", "prev:semi", 0);
       (Match_kw, "read_authorization_url", "prev:equals", 0); (Mut_kw, "stdout", "prev:amp", 0);
       (Mut_kw, "transcript", "prev:amp", 0); (Await_kw, "open-brace", "prev:dot", 0);
       (Let_kw, "mut", "prev:open-brace", 2); (Mut_kw, "stderr", "prev:word:let", 2);
       (If_kw, "let", "prev:semi", 2); (Let_kw, "Some", "prev:word:if", 2);
       (Let_kw, "_", "prev:open-brace", 3); (Underscore_kw, "equals", "prev:word:let", 3);
       (Mut_kw, "stderr", "prev:amp", 3); (Await_kw, "semi", "prev:dot", 3);
       (Return_kw, "Err", "prev:close-brace", 2)];
    hkw "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Async_kw, "open-brace", "prev:comma", 0); (Loop_kw, "open-brace", "prev:open-brace", 1);
       (Let_kw, "mut", "prev:open-brace", 2); (Mut_kw, "line", "prev:word:let", 2);
       (If_kw, "stdout", "prev:semi", 2); (Mut_kw, "line", "prev:amp", 2); (Await_kw, "try", "prev:dot", 2);
       (If_kw, "line", "prev:semi", 2); (Return_kw, "Ok", "prev:open-brace", 3);
       (Await_kw, "dot", "prev:dot", 0)];
    hkw "cli/tests/mcp_login.rs" "callback" 201 false
      [(Let_kw, "params", "prev:start", 0); (Underscore_kw, "comma", "prev:lt", 0);
       (Underscore_kw, "gt", "prev:comma", 0); (Self_kw, "dot", "prev:equals", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "callback", "prev:word:let", 0)];
    hkw "cli/tests/mcp_login.rs" "finish" 212 true
      [(Let_kw, "open-paren", "prev:start", 0); (Mut_kw, "output", "prev:open-paren", 0);
       (Underscore_kw, "close-paren", "prev:comma", 0); (Async_kw, "open-brace", "prev:comma", 0);
       (Self_kw, "dot", "prev:open-paren", 1); (Self_kw, "dot", "prev:comma", 1);
       (Mut_kw, "self", "prev:amp", 1); (Self_kw, "dot", "prev:word:mut", 1); (Await_kw, "dot", "prev:dot", 0);
       (Self_kw, "dot", "prev:equals", 0)];
    hkw "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "login", "prev:word:let", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "authorization_url", "prev:semi", 0);
       (Let_kw, "params", "prev:semi", 0); (Underscore_kw, "comma", "prev:lt", 0);
       (Underscore_kw, "gt", "prev:comma", 0); (Let_kw, "callback", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "output", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0);
       (Let_kw, "stdout", "prev:semi", 0); (Let_kw, "stderr", "prev:semi", 0); (If_kw, "let", "prev:semi", 0);
       (Let_kw, "Some", "prev:word:if", 0); (Let_kw, "requests", "prev:semi", 0);
       (Await_kw, "dot", "prev:dot", 0); (Let_kw, "tokens", "prev:semi", 0);
       (Underscore_kw, "gt", "prev:lt", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "exchange", "prev:word:let", 0); (Underscore_kw, "comma", "prev:lt", 0);
       (Underscore_kw, "gt", "prev:comma", 0); (Let_kw, "verifier", "prev:semi", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "expected_exchange", "prev:word:let", 0);
       (If_kw, "let", "prev:semi", 0); (Let_kw, "Some", "prev:word:if", 0);
       (Let_kw, "credentials", "prev:semi", 0); (Underscore_kw, "shr", "prev:lt", 0)];

    (* cli/tests/plugin_cli.rs *)
    hkw "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hkw "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];
    hkw "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hkw "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hkw "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hkw "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hkw "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hkw "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "source", "prev:semi", 0);
       (Let_kw, "source_path", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "source", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "source", "prev:semi", 0);
       (Let_kw, "source_path", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "source", "prev:semi", 0);
       (Let_kw, "source_path", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "source", "prev:semi", 0);
       (Let_kw, "source_path", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Let_kw, "open-paren", "prev:start", 0); (Let_kw, "bundled_root", "prev:semi", 0);
       (Let_kw, "bundled_source", "prev:semi", 0); (Let_kw, "cache_home", "prev:semi", 0);
       (Let_kw, "runtime_root", "prev:semi", 0); (Let_kw, "runtime_source", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "custom_root", "prev:semi", 0);
       (Let_kw, "custom_source", "prev:semi", 0)];
    hkw "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Let_kw, "config_path", "prev:start", 0); (Let_kw, "plugin_header", "prev:semi", 0);
       (Let_kw, "config", "prev:semi", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "rewritten", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "skipping", "prev:word:let", 0); (False_kw, "semi", "prev:equals", 0);
       (For_kw, "line", "prev:semi", 0); (In_kw, "config", "prev:word:line", 0);
       (If_kw, "line", "prev:open-brace", 1); (True_kw, "semi", "prev:equals", 2);
       (Continue_kw, "semi", "prev:semi", 2); (If_kw, "skipping", "prev:close-brace", 1);
       (False_kw, "semi", "prev:equals", 2); (If_kw, "bang", "prev:close-brace", 1)];
    hkw "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Let_kw, "codex_home", "prev:start", 0)];
    hkw "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Let_kw, "codex_home", "prev:start", 0)];
    hkw "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hkw "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hkw "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Let_kw, "open-paren", "prev:start", 0); (Let_kw, "plugins", "prev:semi", 0);
       (Underscore_kw, "shr", "prev:lt", 0); (Let_kw, "complete", "prev:semi", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "child", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "stdout", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "prefix", "prev:word:let", 0); (Mut_kw, "prefix", "prev:amp", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "output", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "archive", "prev:word:let", 0);
       (For_kw, "open-paren", "prev:semi", 0); (In_kw, "open-bracket", "prev:close-paren", 0);
       (Let_kw, "mut", "prev:open-brace", 1); (Mut_kw, "header", "prev:word:let", 1);
       (As_kw, "u64", "prev:close-paren", 1); (Mut_kw, "header", "prev:amp", 1)];
    hkw "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Let_kw, "home", "prev:start", 0); (Let_kw, "server", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "plugin", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Self_type_kw, "open-brace", "prev:open-paren", 0)];
    hkw "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Let_kw, "source", "prev:start", 0); (Self_kw, "dot", "prev:open-paren", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "manifest", "prev:word:let", 0);
       (Self_kw, "dot", "prev:open-paren", 0); (False_kw, "comma", "prev:colon", 1);
       (False_kw, "comma", "prev:colon", 1)];
    hkw "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Self_kw, "dot", "prev:open-paren", 0); (Self_kw, "dot", "prev:comma", 0);
       (Self_kw, "dot", "prev:comma", 0); (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Let_kw, "output", "prev:start", 0); (Self_kw, "dot", "prev:equals", 0); (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [(True_kw, "comma", "prev:colon", 2)];

    (* cli/tests/queue.rs *)
    hkw "cli/tests/queue.rs" "socket_test_home" 31 false
      [(Let_kw, "home", "prev:start", 0); (Let_kw, "home", "prev:semi", 0)];
    hkw "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "websocket", "prev:word:let", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "initialize", "prev:semi", 0);
       (Await_kw, "dot", "prev:dot", 0); (Let_kw, "initialize", "prev:semi", 0);
       (True_kw, "close-paren", "prev:comma", 0); (Let_kw, "initialized_response", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "initialized", "prev:semi", 0);
       (Await_kw, "dot", "prev:dot", 0); (Let_kw, "initialized", "prev:semi", 0);
       (Let_kw, "request", "prev:semi", 0); (Await_kw, "dot", "prev:dot", 0);
       (Let_kw, "request", "prev:semi", 0); (Let_kw, "result", "prev:semi", 0);
       (Match_kw, "response", "prev:equals", 0); (Await_kw, "try", "prev:dot", 0);
       (If_kw, "matches", "prev:semi", 0); (For_kw, "open-paren", "prev:open-brace", 1);
       (Mut_kw, "reply", "prev:comma", 1); (In_kw, "open-bracket", "prev:close-paren", 1);
       (Let_kw, "rpc", "prev:open-brace", 2); (Await_kw, "dot", "prev:dot", 2);
       (Let_kw, "rpc", "prev:semi", 2); (Await_kw, "try", "prev:dot", 2)];
    hkw "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "listener", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "endpoint", "prev:semi", 0);
       (Let_kw, "remote_first", "prev:semi", 0); (Let_kw, "resume", "prev:semi", 0);
       (Let_kw, "server_home", "prev:semi", 0); (Let_kw, "server", "prev:semi", 0);
       (Async_kw, "move", "prev:open-paren", 0); (Move_kw, "open-brace", "prev:word:async", 0);
       (Let_kw, "open-paren", "prev:open-brace", 1); (Underscore_kw, "close-paren", "prev:comma", 1);
       (Await_kw, "try", "prev:dot", 1); (Await_kw, "close-brace", "prev:dot", 1);
       (Let_kw, "remote_args", "prev:semi", 0); (If_kw, "remote_first", "prev:equals", 0);
       (Else_kw, "open-brace", "prev:close-brace", 0); (Let_kw, "output", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "request", "prev:semi", 0); (Await_kw, "dot", "prev:dot", 0)];
    hkw "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Use_kw, "std", "prev:start", 0); (Use_kw, "tokio", "prev:semi", 0);
       (Async_kw, "open-brace", "prev:comma", 0); (While_kw, "bang", "prev:open-brace", 1);
       (Await_kw, "semi", "prev:dot", 2); (Underscore_kw, "comma", "prev:lt", 1);
       (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Let_kw, "codex_home", "prev:start", 0); (Let_kw, "sqlite", "prev:semi", 0);
       (Let_kw, "socket_path", "prev:semi", 0); (Let_kw, "listener", "prev:semi", 0);
       (Let_kw, "server", "prev:semi", 0); (Async_kw, "move", "prev:open-paren", 0);
       (Move_kw, "open-brace", "prev:word:async", 0); (While_kw, "let", "prev:open-brace", 1);
       (Let_kw, "Ok", "prev:word:while", 1); (Underscore_kw, "close-paren", "prev:comma", 1);
       (Await_kw, "open-brace", "prev:dot", 1); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "command", "prev:word:let", 0); (For_kw, "key", "prev:semi", 0);
       (In_kw, "codex_protocol", "prev:word:key", 0); (Let_kw, "output", "prev:close-brace", 0);
       (Await_kw, "try", "prev:dot", 0)];

    (* cli/tests/rollout_trace.rs *)
    hkw "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Let_kw, "reduced", "prev:start", 0); (Await_kw, "try", "prev:dot", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hkw "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Let_kw, "codex", "prev:start", 0); (Let_kw, "Some", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0);
       (Else_kw, "open-brace", "prev:try", 0); (Return_kw, "Ok", "prev:open-brace", 1);
       (If_kw, "output", "prev:semi", 0)];
    hkw "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Let_kw, "server", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "chatgpt_base_url", "prev:semi", 0); (Let_kw, "codex_home", "prev:semi", 0);
       (Let_kw, "bootstrap_config", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0);
       (If_kw, "bootstrap_config", "prev:semi", 0); (Return_kw, "Ok", "prev:semi", 1);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "chatgpt_base_url_override", "prev:semi", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "cli", "prev:word:let", 0); (Mut_kw, "cli", "prev:amp", 0);
       (Let_kw, "output", "prev:semi", 0); (Let_kw, "cloud_bundle_request_paths", "prev:semi", 0);
       (Underscore_kw, "gt", "prev:lt", 0); (Await_kw, "dot", "prev:dot", 0);
       (Let_kw, "stderr", "prev:semi", 0); (Let_kw, "nested_sandbox_unavailable", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hkw "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(If_kw, "stderr", "prev:start", 0); (Return_kw, "Ok", "prev:semi", 1);
       (True_kw, "close-paren", "prev:open-paren", 1); (If_kw, "stderr", "prev:close-brace", 0);
       (Let_kw, "control", "prev:open-brace", 1); (If_kw, "String", "prev:semi", 1);
       (Return_kw, "Ok", "prev:semi", 2); (True_kw, "close-paren", "prev:open-paren", 2);
       (False_kw, "close-paren", "prev:open-paren", 0)];

    (* cli/tests/sandbox_tty.rs *)
    hkw "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Let_kw, "SpawnedProcess", "prev:start", 0); (Mut_kw, "stdout_rx", "prev:comma", 1);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "output", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "sent_input", "prev:word:let", 0); (False_kw, "semi", "prev:equals", 0);
       (Let_kw, "code", "prev:semi", 0); (Async_kw, "open-brace", "prev:comma", 0);
       (While_kw, "let", "prev:open-brace", 1); (Let_kw, "Some", "prev:word:while", 1);
       (Await_kw, "open-brace", "prev:dot", 1); (If_kw, "bang", "prev:semi", 2);
       (Await_kw, "try", "prev:dot", 3); (True_kw, "semi", "prev:equals", 3);
       (Underscore_kw, "comma", "prev:lt", 1); (Await_kw, "try", "prev:dot", 1);
       (Await_kw, "dot", "prev:dot", 0); (Let_kw, "output", "prev:semi", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hkw "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Let_kw, "probe", "prev:start", 0); (If_kw, "bang", "prev:semi", 0); (Return_kw, "Ok", "prev:semi", 1);
       (False_kw, "close-paren", "prev:open-paren", 1); (True_kw, "close-paren", "prev:open-paren", 0)];
    hkw "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Let_kw, "home", "prev:start", 0); (Let_kw, "probe", "prev:semi", 0);
       (Let_kw, "stderr", "prev:semi", 0); (If_kw, "bang", "prev:semi", 0); (Return_kw, "Ok", "prev:semi", 1);
       (False_kw, "close-paren", "prev:open-paren", 1); (True_kw, "close-paren", "prev:open-paren", 0)];
    hkw "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(True_kw, "close-paren", "prev:open-paren", 0)];
    hkw "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "child", "prev:word:let", 0);
       (Let_kw, "input", "prev:semi", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "output", "prev:word:let", 0); (Mut_kw, "output", "prev:amp", 0);
       (Await_kw, "try", "prev:dot", 0)];
    hkw "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Let_kw, "line", "prev:start", 0); (Await_kw, "try", "prev:dot", 0); (Let_kw, "event", "prev:semi", 0)];
    hkw "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Await_kw, "try", "prev:dot", 0)];

    (* cli/tests/update.rs *)
    hkw "cli/tests/update.rs" "codex_command" 6 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "cmd", "prev:word:let", 0)];

    (* cli/tests/worktree.rs *)
    hkw "cli/tests/worktree.rs" "git" 20 false
      [(Let_kw, "output", "prev:start", 0)];
    hkw "cli/tests/worktree.rs" "feed" 44 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "replies", "prev:word:let", 0);
       (For_kw, "amp", "prev:semi", 0); (In_kw, "bytes", "prev:word:byte", 0);
       (Self_kw, "dot", "prev:open-brace", 1); (If_kw, "self", "prev:semi", 1);
       (Self_kw, "dot", "prev:word:if", 1); (Self_kw, "dot", "prev:semi", 2);
       (Else_kw, "if", "prev:close-brace", 1); (If_kw, "self", "prev:word:else", 1);
       (Self_kw, "dot", "prev:word:if", 1); (Self_kw, "dot", "prev:semi", 2);
       (Else_kw, "open-brace", "prev:close-brace", 1); (While_kw, "bang", "prev:open-brace", 2);
       (Self_kw, "dot", "prev:amp", 2); (Self_kw, "dot", "prev:amp", 2); (Self_kw, "dot", "prev:open-brace", 3)];
    hkw "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Let_kw, "spawned", "prev:start", 0); (Await_kw, "try", "prev:dot", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "stdout", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "exit", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "output", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "queries", "prev:word:let", 0); (Let_kw, "result", "prev:semi", 0);
       (Async_kw, "open-brace", "prev:comma", 0); (Loop_kw, "open-brace", "prev:open-brace", 1);
       (Mut_kw, "exit", "prev:amp", 3); (If_kw, "output", "prev:comma", 3);
       (Return_kw, "Ok", "prev:fat-arrow", 3); (Underscore_kw, "comma", "prev:lt", 3);
       (Let_kw, "Some", "prev:open-brace", 4); (Else_kw, "open-brace", "prev:word:bytes", 4);
       (Return_kw, "Ok", "prev:semi", 5); (Await_kw, "try", "prev:dot", 5);
       (Let_kw, "replies", "prev:semi", 4); (If_kw, "bang", "prev:semi", 4); (Await_kw, "try", "prev:dot", 5);
       (Await_kw, "semi", "prev:dot", 0); (If_kw, "bang", "prev:semi", 0);
       (If_kw, "star", "prev:close-paren", 0); (Let_kw, "_", "prev:open-brace", 1);
       (Underscore_kw, "equals", "prev:word:let", 1); (If_kw, "result", "prev:close-brace", 0)];
    hkw "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Let_kw, "root", "prev:start", 0); (Let_kw, "root", "prev:semi", 0); (Let_kw, "root", "prev:semi", 0);
       (Let_kw, "home", "prev:semi", 0); (Let_kw, "source", "prev:semi", 0);
       (Let_kw, "launcher", "prev:semi", 0); (For_kw, "path", "prev:semi", 0);
       (In_kw, "open-bracket", "prev:word:path", 0); (Let_kw, "server", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "program", "prev:semi", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "env", "prev:word:let", 0); (For_kw, "key", "prev:semi", 0);
       (In_kw, "open-bracket", "prev:word:key", 0); (Struct_kw, "StopDaemon", "prev:close-brace", 0);
       (Impl_kw, "Drop", "prev:semi", 0); (For_kw, "StopDaemon", "prev:word:Drop", 0);
       (Fn_kw, "drop", "prev:open-brace", 1); (Let_kw, "_daemon", "prev:close-brace", 0);
       (If_kw, "backend", "prev:equals", 0); (Let_kw, "bin", "prev:open-brace", 1);
       (Let_kw, "managed", "prev:semi", 1); (If_kw, "cfg", "prev:open-paren", 1);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Underscore_kw, "pipe", "prev:pipe", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "daemon_stop", "prev:word:let", 1);
       (Else_kw, "open-brace", "prev:close-brace", 0); (Let_kw, "worktree_args", "prev:semi", 0);
       (Let_kw, "requested_search", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "owner", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "previous", "prev:word:let", 0); (Let_kw, "prompt", "prev:semi", 0);
       (For_kw, "open-paren", "prev:semi", 0); (In_kw, "open-bracket", "prev:close-paren", 0);
       (False_kw, "comma", "prev:open-paren", 0); (False_kw, "comma", "prev:comma", 0);
       (False_kw, "comma", "prev:comma", 0); (False_kw, "close-paren", "prev:comma", 0);
       (True_kw, "comma", "prev:open-paren", 0); (False_kw, "comma", "prev:comma", 0);
       (False_kw, "comma", "prev:comma", 0); (False_kw, "close-paren", "prev:comma", 0);
       (True_kw, "comma", "prev:open-paren", 0); (True_kw, "comma", "prev:comma", 0);
       (False_kw, "comma", "prev:comma", 0); (False_kw, "close-paren", "prev:comma", 0);
       (False_kw, "comma", "prev:open-paren", 0); (False_kw, "comma", "prev:comma", 0);
       (True_kw, "comma", "prev:comma", 0); (False_kw, "close-paren", "prev:comma", 0);
       (False_kw, "comma", "prev:open-paren", 0); (False_kw, "comma", "prev:comma", 0);
       (False_kw, "comma", "prev:comma", 0); (True_kw, "close-paren", "prev:comma", 0);
       (If_kw, "auth_failure", "prev:open-brace", 1); (Let_kw, "open-paren", "prev:close-brace", 1);
       (Mut_kw, "metric_rx", "prev:comma", 1); (Move_kw, "pipe", "prev:open-paren", 1);
       (Let_kw, "_", "prev:open-brace", 2); (Underscore_kw, "equals", "prev:word:let", 2);
       (Await_kw, "semi", "prev:dot", 1); (Await_kw, "semi", "prev:dot", 1);
       (Let_kw, "open-paren", "prev:semi", 1); (Mut_kw, "rx", "prev:comma", 1);
       (Let_kw, "response", "prev:semi", 1); (Let_kw, "observed_source", "prev:semi", 1);
       (Let_kw, "observed_pool", "prev:semi", 1); (Let_kw, "observed_previous", "prev:semi", 1);
       (Move_kw, "pipe", "prev:open-paren", 1); (Let_kw, "observed", "prev:open-brace", 2);
       (Let_kw, "checkouts", "prev:open-brace", 3); (Let_kw, "checkout", "prev:semi", 3);
       (Let_kw, "metadata", "prev:semi", 3); (Let_kw, "metadata", "prev:semi", 3);
       (Underscore_kw, "comma", "prev:lt", 3); (Let_kw, "_", "prev:semi", 2);
       (Underscore_kw, "equals", "prev:word:let", 2); (Await_kw, "semi", "prev:dot", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "args", "prev:word:let", 1);
       (Let_kw, "live_search", "prev:semi", 1); (If_kw, "live_search", "prev:semi", 1);
       (If_kw, "backend", "prev:close-brace", 1); (If_kw, "fork", "prev:close-brace", 1);
       (If_kw, "explicit_cd", "prev:comma", 2); (Else_kw, "open-brace", "prev:close-brace", 2);
       (Else_kw, "open-brace", "prev:close-brace", 1); (If_kw, "explicit_cd", "prev:close-brace", 1);
       (If_kw, "analytics", "prev:close-brace", 1); (If_kw, "previous", "prev:semi", 1);
       (If_kw, "backend", "prev:open-brace", 2); (Let_kw, "storage", "prev:open-brace", 3);
       (Let_kw, "sqlite", "prev:semi", 3); (Let_kw, "mut", "prev:semi", 3);
       (Mut_kw, "fork", "prev:word:let", 3); (Let_kw, "mut", "prev:semi", 3);
       (Mut_kw, "isolated", "prev:word:let", 3); (Let_kw, "output", "prev:semi", 3);
       (Await_kw, "try", "prev:dot", 3); (Let_kw, "mut", "prev:close-brace", 2);
       (Mut_kw, "untrusted_args", "prev:word:let", 2); (Await_kw, "try", "prev:dot", 2);
       (Let_kw, "mut", "prev:close-brace", 1); (Mut_kw, "client_env", "prev:word:let", 1);
       (Let_kw, "client_home", "prev:semi", 1); (Let_kw, "client_db", "prev:semi", 1);
       (If_kw, "backend", "prev:semi", 1); (Let_kw, "spawned", "prev:close-brace", 1);
       (Await_kw, "try", "prev:dot", 1); (Let_kw, "session", "prev:semi", 1); (Let_kw, "mut", "prev:semi", 1);
       (Mut_kw, "stdout", "prev:word:let", 1); (Let_kw, "mut", "prev:semi", 1);
       (Mut_kw, "output", "prev:word:let", 1); (Let_kw, "mut", "prev:semi", 1);
       (Mut_kw, "queries", "prev:word:let", 1); (Let_kw, "observed", "prev:semi", 1);
       (Async_kw, "open-brace", "prev:comma", 1); (Loop_kw, "open-brace", "prev:open-brace", 2);
       (Let_kw, "open-paren", "prev:open-brace", 5); (Let_kw, "body", "prev:semi", 5);
       (Let_kw, "is_user_turn", "prev:semi", 5); (If_kw, "bang", "prev:semi", 5);
       (Continue_kw, "semi", "prev:open-brace", 6); (Return_kw, "Ok", "prev:close-brace", 5);
       (Underscore_kw, "comma", "prev:lt", 5); (Let_kw, "bytes", "prev:open-brace", 5);
       (Let_kw, "text", "prev:semi", 5); (If_kw, "auth_failure", "prev:semi", 5);
       (Let_kw, "replies", "prev:close-brace", 5); (If_kw, "bang", "prev:semi", 5);
       (Await_kw, "try", "prev:dot", 6); (Await_kw, "semi", "prev:dot", 1);
       (If_kw, "auth_failure", "prev:semi", 1); (Let_kw, "exit", "prev:semi", 2);
       (Await_kw, "try", "prev:dot", 2); (Continue_kw, "semi", "prev:semi", 2);
       (Let_kw, "renamed", "prev:close-brace", 1); (If_kw, "bang", "prev:equals", 1);
       (Let_kw, "Ok", "prev:and-and", 1); (Underscore_kw, "comma", "prev:open-paren", 1);
       (Underscore_kw, "comma", "prev:comma", 1); (Async_kw, "open-brace", "prev:comma", 2);
       (Await_kw, "try", "prev:dot", 3); (Let_kw, "thread_id", "prev:semi", 3);
       (Loop_kw, "open-brace", "prev:semi", 3); (If_kw, "codex_rollout", "prev:open-brace", 4);
       (Await_kw, "try", "prev:dot", 4); (Return_kw, "Ok", "prev:open-brace", 5);
       (Underscore_kw, "comma", "prev:lt", 5); (Let_kw, "bytes", "prev:open-brace", 6);
       (Let_kw, "replies", "prev:semi", 6); (If_kw, "bang", "prev:semi", 6); (Await_kw, "try", "prev:dot", 7);
       (Underscore_kw, "equals", "prev:close-brace", 5); (Await_kw, "dot", "prev:dot", 2);
       (Else_kw, "open-brace", "prev:close-brace", 1); (If_kw, "backend", "prev:semi", 1);
       (Underscore_kw, "close-paren", "prev:open-paren", 1); (Await_kw, "try", "prev:dot", 2);
       (Async_kw, "open-brace", "prev:comma", 2); (While_kw, "bang", "prev:open-brace", 3);
       (Let_kw, "bytes", "prev:open-brace", 4); (Await_kw, "dot", "prev:dot", 4);
       (Let_kw, "replies", "prev:semi", 4); (If_kw, "bang", "prev:semi", 4); (Await_kw, "try", "prev:dot", 5);
       (Underscore_kw, "comma", "prev:lt", 3); (Await_kw, "dot", "prev:dot", 2);
       (If_kw, "fork", "prev:semi", 2); (Await_kw, "try", "prev:dot", 2);
       (If_kw, "analytics", "prev:close-brace", 1); (For_kw, "reason", "prev:open-brace", 2);
       (In_kw, "open-bracket", "prev:word:reason", 2); (Let_kw, "started", "prev:open-brace", 3);
       (Let_kw, "wait", "prev:semi", 3); (If_kw, "reason", "prev:equals", 3);
       (Else_kw, "open-brace", "prev:close-brace", 3); (Async_kw, "open-brace", "prev:comma", 3);
       (Loop_kw, "open-brace", "prev:open-brace", 4); (Let_kw, "payload", "prev:open-brace", 7);
       (Let_kw, "found", "prev:semi", 7); (If_kw, "found", "prev:semi", 7);
       (Return_kw, "Ok", "prev:open-brace", 8); (Underscore_kw, "comma", "prev:lt", 8);
       (Let_kw, "bytes", "prev:open-brace", 7); (Let_kw, "replies", "prev:semi", 7);
       (If_kw, "bang", "prev:semi", 7); (Await_kw, "try", "prev:dot", 8); (Await_kw, "dot", "prev:dot", 3);
       (If_kw, "reason", "prev:semi", 3); (Let_kw, "startup_result", "prev:close-brace", 1);
       (Underscore_kw, "pipe", "prev:pipe", 1); (If_kw, "bang", "prev:semi", 1);
       (Let_kw, "_", "prev:open-brace", 2); (Underscore_kw, "equals", "prev:word:let", 2);
       (If_kw, "matches", "prev:close-brace", 1); (If_kw, "bang", "prev:open-brace", 2);
       (For_kw, "open-paren", "prev:open-brace", 3); (In_kw, "open-bracket", "prev:close-paren", 3);
       (Await_kw, "try", "prev:dot", 4); (Async_kw, "open-brace", "prev:comma", 4);
       (While_kw, "bang", "prev:open-brace", 5); (Let_kw, "bytes", "prev:open-brace", 6);
       (Await_kw, "dot", "prev:dot", 6); (Underscore_kw, "comma", "prev:lt", 5);
       (Await_kw, "dot", "prev:dot", 4); (Else_kw, "open-brace", "prev:close-brace", 2);
       (Await_kw, "try", "prev:dot", 3); (Else_kw, "open-brace", "prev:close-brace", 1);
       (Let_kw, "exit", "prev:close-brace", 1); (Await_kw, "dot", "prev:dot", 1);
       (Let_kw, "_", "prev:semi", 1); (Underscore_kw, "equals", "prev:word:let", 1);
       (Async_kw, "open-brace", "prev:comma", 1); (While_kw, "let", "prev:open-brace", 2);
       (Let_kw, "Some", "prev:word:while", 2); (Await_kw, "open-brace", "prev:dot", 2);
       (Await_kw, "semi", "prev:dot", 1); (Let_kw, "elevated_handoff", "prev:semi", 1);
       (Let_kw, "metrics", "prev:semi", 1); (Await_kw, "dot", "prev:dot", 1);
       (Underscore_kw, "shr", "prev:lt", 1); (If_kw, "analytics", "prev:semi", 1);
       (Let_kw, "exported", "prev:open-brace", 2); (Underscore_kw, "shr", "prev:lt", 2);
       (If_kw, "backend", "prev:semi", 2); (Let_kw, "update", "prev:open-brace", 3);
       (Let_kw, "update_point", "prev:semi", 3); (Let_kw, "point", "prev:close-brace", 2);
       (Let_kw, "tags", "prev:semi", 2); (Underscore_kw, "comma", "prev:lt", 2);
       (Underscore_kw, "shr", "prev:comma", 2); (Let_kw, "mut", "prev:semi", 2);
       (Mut_kw, "expected_tags", "prev:word:let", 2); (If_kw, "backend", "prev:comma", 2);
       (Else_kw, "open-brace", "prev:close-brace", 2); (If_kw, "codex_app_server_daemon", "prev:semi", 2);
       (If_kw, "backend", "prev:close-brace", 2); (Let_kw, "observations", "prev:semi", 2);
       (Underscore_kw, "shr", "prev:lt", 2); (For_kw, "observation", "prev:semi", 2);
       (In_kw, "observations", "prev:word:observation", 2); (Let_kw, "observation_tags", "prev:semi", 3);
       (Underscore_kw, "comma", "prev:lt", 3); (Underscore_kw, "shr", "prev:comma", 3);
       (Let_kw, "reason", "prev:semi", 3); (Let_kw, "mut", "prev:semi", 3);
       (Mut_kw, "expected", "prev:word:let", 3); (Match_kw, "reason", "prev:semi", 3);
       (Else_kw, "open-brace", "prev:close-brace", 1); (Let_kw, "open-paren", "prev:close-brace", 1);
       (Let_kw, "next_owner", "prev:semi", 1); (Let_kw, "context", "prev:semi", 1);
       (Underscore_kw, "shr", "prev:lt", 1); (If_kw, "explicit_cd", "prev:semi", 1);
       (Let_kw, "expected", "prev:open-brace", 2); (If_kw, "fork", "prev:semi", 1);
       (Let_kw, "search", "prev:semi", 1); (Let_kw, "mode", "prev:semi", 1);
       (If_kw, "live_search", "prev:equals", 1); (Else_kw, "open-brace", "prev:close-brace", 1);
       (Let_kw, "expected", "prev:semi", 1); (Match_kw, "mode", "prev:equals", 1);
       (False_kw, "close-paren", "prev:open-paren", 2); (False_kw, "close-paren", "prev:comma", 2);
       (True_kw, "close-paren", "prev:open-paren", 2); (False_kw, "close-paren", "prev:comma", 2);
       (True_kw, "close-paren", "prev:open-paren", 2); (True_kw, "close-paren", "prev:comma", 2);
       (True_kw, "close-paren", "prev:eq-eq", 1); (If_kw, "previous", "prev:semi", 1);
       (Let_kw, "sqlite", "prev:open-brace", 2); (Let_kw, "db", "prev:semi", 2);
       (Await_kw, "try", "prev:dot", 2); (Await_kw, "try", "prev:dot", 2); (Await_kw, "semi", "prev:dot", 2);
       (Let_kw, "home_config", "prev:semi", 2); (Let_kw, "launcher_config", "prev:semi", 2);
       (Let_kw, "cache", "prev:semi", 2); (If_kw, "cache", "prev:semi", 2);
       (Let_kw, "request_count", "prev:close-brace", 2); (Await_kw, "dot", "prev:dot", 2);
       (Await_kw, "semi", "prev:dot", 2); (Let_kw, "before", "prev:semi", 2); (Await_kw, "try", "prev:dot", 2);
       (Await_kw, "dot", "prev:dot", 2); (Await_kw, "semi", "prev:dot", 2); (If_kw, "cache", "prev:semi", 2);
       (Let_kw, "count", "prev:close-brace", 2); (Await_kw, "dot", "prev:dot", 2);
       (Await_kw, "semi", "prev:dot", 2); (Let_kw, "output", "prev:semi", 2); (Await_kw, "try", "prev:dot", 2);
       (Let_kw, "requests", "prev:semi", 2); (Await_kw, "dot", "prev:dot", 2);
       (Let_kw, "paths", "prev:semi", 2); (Underscore_kw, "shr", "prev:lt", 2);
       (Let_kw, "after", "prev:semi", 2); (Let_kw, "retained", "prev:semi", 2);
       (Let_kw, "metadata", "prev:semi", 2); (If_kw, "cache", "prev:semi", 2);
       (Await_kw, "semi", "prev:dot", 1); (Let_kw, "before", "prev:semi", 0);
       (Let_kw, "output", "prev:semi", 0); (Await_kw, "try", "prev:dot", 0); (Let_kw, "after", "prev:semi", 0);
       (Let_kw, "retained", "prev:semi", 0)];
    hkw "cli/tests/worktree.rs" "drop" 279 false
      [(Let_kw, "_", "prev:start", 0); (Underscore_kw, "equals", "prev:word:let", 0);
       (Self_kw, "dot", "prev:equals", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hkw "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hkw "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "processor", "prev:word:let", 0);
       (Let_kw, "_", "prev:semi", 0); (Underscore_kw, "equals", "prev:word:let", 0);
       (Let_kw, "completed", "prev:semi", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hkw "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Let_kw, "test", "prev:start", 0); (Let_kw, "server", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "body", "prev:semi", 0); (Let_kw, "mock", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "cmd", "prev:word:let", 0);
       (Let_kw, "output", "prev:semi", 0)];
    hkw "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Let_kw, "open-paren", "prev:start", 0); (Underscore_kw, "close-paren", "prev:comma", 0);
       (Await_kw, "try", "prev:dot", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hkw "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hkw "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hkw "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Let_kw, "test", "prev:start", 0); (Let_kw, "server", "prev:semi", 0);
       (Await_kw, "semi", "prev:dot", 0); (Let_kw, "token", "prev:semi", 0);
       (Let_kw, "catalog", "prev:semi", 0); (True_kw, "comma", "prev:colon", 2);
       (False_kw, "comma", "prev:colon", 2); (Await_kw, "semi", "prev:dot", 0);
       (Await_kw, "semi", "prev:dot", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hkw "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hkw "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Let_kw, "sessions_dir", "prev:start", 0); (If_kw, "bang", "prev:semi", 0);
       (Return_kw, "number", "prev:open-brace", 1)];

    (* exec/tests/suite/resume.rs *)
    hkw "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(For_kw, "entry", "prev:start", 0); (In_kw, "WalkDir", "prev:word:entry", 0);
       (Let_kw, "entry", "prev:open-brace", 1); (Match_kw, "entry", "prev:equals", 1);
       (Underscore_kw, "close-paren", "prev:open-paren", 2); (Continue_kw, "comma", "prev:fat-arrow", 2);
       (If_kw, "bang", "prev:semi", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (If_kw, "bang", "prev:close-brace", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (Let_kw, "path", "prev:close-brace", 1); (Let_kw, "Ok", "prev:semi", 1);
       (Else_kw, "open-brace", "prev:close-paren", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "lines", "prev:word:let", 1);
       (If_kw, "lines", "prev:semi", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (For_kw, "line", "prev:close-brace", 1); (In_kw, "lines", "prev:word:line", 1);
       (If_kw, "line", "prev:open-brace", 2); (Continue_kw, "semi", "prev:open-brace", 3);
       (Let_kw, "Ok", "prev:close-brace", 2); (Underscore_kw, "gt", "prev:comma", 2);
       (Else_kw, "open-brace", "prev:close-paren", 2); (Continue_kw, "semi", "prev:open-brace", 3);
       (If_kw, "item", "prev:semi", 2); (Let_kw, "Some", "prev:and-and", 2);
       (Return_kw, "Some", "prev:open-brace", 3)];
    hkw "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Let_kw, "content", "prev:start", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "lines", "prev:word:let", 0); (Let_kw, "meta_line", "prev:semi", 0);
       (Let_kw, "meta", "prev:semi", 0)];
    hkw "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Let_kw, "content", "prev:start", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "last_count", "prev:word:let", 0); (For_kw, "line", "prev:semi", 0);
       (In_kw, "content", "prev:word:line", 0); (If_kw, "line", "prev:open-brace", 1);
       (Continue_kw, "semi", "prev:open-brace", 2); (Let_kw, "Ok", "prev:close-brace", 1);
       (Underscore_kw, "gt", "prev:comma", 1); (Else_kw, "open-brace", "prev:close-paren", 1);
       (Continue_kw, "semi", "prev:open-brace", 2); (If_kw, "item", "prev:semi", 1);
       (Continue_kw, "semi", "prev:open-brace", 2); (Let_kw, "Some", "prev:close-brace", 1);
       (Else_kw, "open-brace", "prev:close-paren", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (If_kw, "payload", "prev:semi", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (If_kw, "payload", "prev:close-brace", 1); (Continue_kw, "semi", "prev:open-brace", 2);
       (Let_kw, "Some", "prev:close-brace", 1); (Else_kw, "open-brace", "prev:close-paren", 1);
       (Continue_kw, "semi", "prev:open-brace", 2)];
    hkw "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Let_kw, "response_id", "prev:start", 0); (Let_kw, "message_id", "prev:semi", 0)];
    hkw "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Await_kw, "body-tail", "prev:dot", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hkw "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Use_kw, "codex_core", "prev:start", 0); (Use_kw, "codex_core", "prev:semi", 0);
       (Use_kw, "codex_core", "prev:semi", 0); (Use_kw, "codex_core", "prev:semi", 0);
       (Use_kw, "codex_protocol", "prev:semi", 0); (Use_kw, "std", "prev:semi", 0);
       (Let_kw, "codex_linux_sandbox_exe", "prev:semi", 0);
       (Let_kw, "codex_linux_sandbox_exe", "prev:semi", 0); (Let_kw, "exec_request", "prev:semi", 0);
       (False_kw, "comma", "prev:comma", 0); (Await_kw, "dot", "prev:dot", 0);
       (Let_kw, "command", "prev:semi", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "child", "prev:word:let", 0); (If_kw, "let", "prev:semi", 0);
       (Let_kw, "Some", "prev:word:if", 0); (Let_kw, "native_cwd", "prev:semi", 0);
       (Match_kw, "stdio_policy", "prev:semi", 0); (True_kw, "close-paren", "prev:open-paren", 0)];
    hkw "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Let_kw, "command_cwd", "prev:start", 0); (Let_kw, "sandbox_cwd", "prev:semi", 0);
       (Let_kw, "permission_profile", "prev:semi", 0);
       (If_kw, "can_apply_linux_sandbox_policy", "prev:semi", 0); (Await_kw, "open-brace", "prev:dot", 0);
       (Return_kw, "Some", "prev:open-brace", 1)];
    hkw "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Let_kw, "spawn_result", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "Ok", "prev:semi", 0); (Mut_kw, "child", "prev:open-paren", 0);
       (Else_kw, "open-brace", "prev:word:spawn_result", 0); (Return_kw, "false", "prev:open-brace", 1);
       (False_kw, "semi", "prev:word:return", 1); (Await_kw, "dot", "prev:dot", 0);
       (False_kw, "close-paren", "prev:open-paren", 0)];
    hkw "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Unsafe_kw, "open-brace", "prev:start", 0); (Let_kw, "mut", "prev:open-brace", 1);
       (Mut_kw, "fds", "prev:word:let", 1); (Let_kw, "r", "prev:semi", 1); (Let_kw, "msg", "prev:semi", 1);
       (Let_kw, "sent", "prev:semi", 1); (As_kw, "star", "prev:close-paren", 1);
       (Const_kw, "libc", "prev:star", 1); (Let_kw, "mut", "prev:semi", 1);
       (Mut_kw, "buf", "prev:word:let", 1); (Let_kw, "recvd", "prev:semi", 1);
       (As_kw, "star", "prev:close-paren", 1); (Mut_kw, "libc", "prev:star", 1);
       (Let_kw, "recvd_slice", "prev:semi", 1); (As_kw, "usize", "prev:word:recvd", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "sfds", "prev:word:let", 1); (Let_kw, "sr", "prev:semi", 1);
       (Let_kw, "snt2", "prev:semi", 1); (As_kw, "star", "prev:close-paren", 1);
       (Const_kw, "libc", "prev:star", 1); (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "b2", "prev:word:let", 1);
       (Let_kw, "rcv2", "prev:semi", 1); (As_kw, "star", "prev:close-paren", 1);
       (Mut_kw, "libc", "prev:star", 1); (Let_kw, "_", "prev:semi", 1);
       (Underscore_kw, "equals", "prev:word:let", 1); (Let_kw, "_", "prev:semi", 1);
       (Underscore_kw, "equals", "prev:word:let", 1); (Let_kw, "_", "prev:semi", 1);
       (Underscore_kw, "equals", "prev:word:let", 1); (Let_kw, "_", "prev:semi", 1);
       (Underscore_kw, "equals", "prev:word:let", 1)];
    hkw "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(If_kw, "std", "prev:start", 0); (Let_kw, "exe", "prev:open-brace", 1); (Let_kw, "mut", "prev:semi", 1);
       (Mut_kw, "cmds", "prev:word:let", 1); (Let_kw, "mut", "prev:semi", 1);
       (Mut_kw, "stdio_policy", "prev:word:let", 1); (If_kw, "std", "prev:semi", 1);
       (Let_kw, "command_cwd", "prev:semi", 1); (Let_kw, "sandbox_cwd", "prev:semi", 1);
       (Let_kw, "mut", "prev:semi", 1); (Mut_kw, "child", "prev:word:let", 1);
       (Await_kw, "try", "prev:dot", 1); (Let_kw, "status", "prev:semi", 1); (Await_kw, "try", "prev:dot", 1);
       (Else_kw, "open-brace", "prev:close-brace", 0); (Await_kw, "semi", "prev:dot", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hkw "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Let_kw, "temp_dir", "prev:start", 0); (Let_kw, "workspace", "prev:semi", 0);
       (Let_kw, "workspace", "prev:semi", 0)];
    hkw "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Let_kw, "mut", "prev:start", 0); (Mut_kw, "file_system_policy", "prev:word:let", 0)];
    hkw "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hkw "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Await_kw, "dot", "prev:dot", 0); (Await_kw, "dot", "prev:dot", 0)];
    hkw "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Await_kw, "body-tail", "prev:dot", 0)];
    hkw "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Let_kw, "output", "prev:start", 0); (Await_kw, "semi", "prev:dot", 0)];
    hkw "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hkw "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Await_kw, "body-tail", "prev:dot", 0)];
    hkw "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Let_kw, "label", "prev:start", 0); (Let_kw, "ready", "prev:semi", 0);
       (Let_kw, "proceed", "prev:semi", 0); (Let_kw, "script", "prev:semi", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "command", "prev:word:let", 0);
       (Let_kw, "child", "prev:semi", 0); (Await_kw, "dot", "prev:dot", 0);
       (Async_kw, "open-brace", "prev:comma", 0); (While_kw, "bang", "prev:open-brace", 1);
       (Await_kw, "semi", "prev:dot", 2); (Await_kw, "dot", "prev:dot", 0); (Await_kw, "dot", "prev:dot", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hkw "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Let_kw, "cmd", "prev:start", 0); (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "cli", "prev:word:let", 0);
       (True_kw, "close-paren", "prev:open-paren", 0); (Match_kw, "self", "prev:semi", 0);
       (Self_kw, "open-brace", "prev:word:match", 0); (Self_type_kw, "path-sep", "prev:open-brace", 1);
       (Self_type_kw, "path-sep", "prev:comma", 1)];
    hkw "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Use_kw, "std", "prev:start", 0); (Use_kw, "tokio", "prev:semi", 0); (Let_kw, "test", "prev:semi", 0);
       (Let_kw, "server", "prev:semi", 0); (Await_kw, "semi", "prev:dot", 0); (Let_kw, "fifo", "prev:semi", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "ready", "prev:word:let", 0);
       (Let_kw, "padding", "prev:semi", 0); (Let_kw, "args", "prev:semi", 0);
       (False_kw, "comma", "prev:colon", 1); (Await_kw, "semi", "prev:dot", 0);
       (Let_kw, "mut", "prev:semi", 0); (Mut_kw, "cli", "prev:word:let", 0); (Let_kw, "mut", "prev:semi", 0);
       (Mut_kw, "cli", "prev:word:let", 0); (Let_kw, "reader", "prev:semi", 0);
       (Mut_kw, "open-paren", "prev:amp", 0); (Dyn_kw, "tokio", "prev:open-paren", 0);
       (Match_kw, "pipe", "prev:equals", 0); (Mut_kw, "open-bracket", "prev:amp", 0);
       (Await_kw, "try", "prev:dot", 0); (Let_kw, "pid", "prev:semi", 0); (Let_kw, "deadline", "prev:semi", 0);
       (Await_kw, "try", "prev:dot", 0); (Mut_kw, "open-bracket", "prev:amp", 0);
       (Await_kw, "try", "prev:dot", 0)];

    (* exec/tests/suite/worktree.rs *)
    hkw "exec/tests/suite/worktree.rs" "git" 24 false
      [(Let_kw, "output", "prev:start", 0)];
    hkw "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Let_kw, "events", "prev:semi", 0); (Underscore_kw, "gt", "prev:lt", 0);
       (Underscore_kw, "shr", "prev:comma", 0)];
  ]

let live_helper_keyword_case_count =
  List.length live_helper_keyword_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hkw_file c.hkw_name c.hkw_line)
       live_helper_keyword_cases)

let all_entries =
  List.concat_map (fun c -> c.hkw_entries)
    live_helper_keyword_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hkw_entries)
       live_helper_keyword_cases)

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

let subject_count subject =
  List.length
    (List.filter (fun (_, s, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter (fun (_, _, d, _) -> d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hkw_file = domain then
          List.length c.hkw_entries
        else 0)
    0 live_helper_keyword_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hkw_file = domain)
       live_helper_keyword_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hkw_file = domain
         && c.hkw_entries <> [])
       live_helper_keyword_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hkw_entries))
         = n)
       live_helper_keyword_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hkw_async = async_ then
          List.length c.hkw_entries
        else 0)
    0 live_helper_keyword_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hkw_async = async_ && c.hkw_entries <> [])
       live_helper_keyword_cases)

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hkw_entries))
    0 live_helper_keyword_cases

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hkw_name = name then List.length c.hkw_entries
        else 0)
    0 live_helper_keyword_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n) all_entries)


let live_helper_keyword_goldens_check () =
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
  let round72_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_brace_surface
           in
           key c.hbrace_file c.hbrace_name c.hbrace_line)
         Codex_cli_live_test_helper_brace_surface
         .live_helper_brace_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-72 rows",
      live_helper_keyword_case_count = 141
      && row_keys = registry_keys
      && row_keys = round72_keys );
    ( "row order and async flags agree with round 72, \
       55 async",
      List.length
        (List.filter (fun c -> c.hkw_async)
           live_helper_keyword_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_brace_surface
             in
             c.hkw_file = d.hbrace_file
             && c.hkw_name = d.hbrace_name
             && c.hkw_line = d.hbrace_line
             && c.hkw_async = d.hbrace_async)
           live_helper_keyword_cases
           Codex_cli_live_test_helper_brace_surface
           .live_helper_brace_cases );
    ( "1589 entries in 124 helpers, 17 spelling none",
      List.length all_entries = 1589
      && List.length
           (List.filter (fun c -> c.hkw_entries <> [])
              live_helper_keyword_cases)
         = 124
      && cases_with_kind_count 0 = 17 );
    ( "async 1186 in 55 of 55, sync 403 in 69 of 86",
      entries_of_async true = 1186
      && cases_with_entries_of_async true = 55
      && entries_of_async false = 403
      && cases_with_entries_of_async false = 69 );
    ( "domains integration 1248/84 exec 236/26 doctor \
       34/5 support 71/9",
      domain_entries Integration_helper = 1248
      && domain_cases_with_entries Integration_helper = 84
      && domain_entries Exec_helper = 236
      && domain_cases_with_entries Exec_helper = 26
      && domain_entries Doctor_helper = 34
      && domain_cases_with_entries Doctor_helper = 5
      && domain_entries Support_helper = 71
      && domain_cases_with_entries Support_helper = 9
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 38 carry entries, max \
       313 then 303 scenario helpers",
      distinct (List.map (fun c -> c.hkw_file)
                  live_helper_keyword_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hkw_file)
              (List.filter (fun c -> c.hkw_entries <> [])
                 live_helper_keyword_cases))
         = 38
      && max_entries = 313
      && entries_of_helper "worktree_start_and_fork" = 313
      && entries_of_helper "daemon_startup" = 303 );
    ( "every keyword kind count, 28 of 39 strict \
       keywords appear",
      kind_count Let_kw = 588 && kind_count If_kw = 196 && kind_count
        Await_kw = 191 && kind_count Mut_kw = 123 && kind_count Else_kw
        = 88 && kind_count Underscore_kw = 79 && kind_count Self_kw = 57
        && kind_count False_kw = 39 && kind_count True_kw = 30 &&
        kind_count For_kw = 26 && kind_count In_kw = 25 && kind_count
        Continue_kw = 24 && kind_count Return_kw = 23 && kind_count
        Async_kw = 17 && kind_count Match_kw = 15 && kind_count Use_kw =
        12 && kind_count Self_type_kw = 10 && kind_count Loop_kw = 10 &&
        kind_count While_kw = 9 && kind_count As_kw = 8 && kind_count
        Move_kw = 6 && kind_count Break_kw = 4 && kind_count Const_kw =
        3 && kind_count Unsafe_kw = 2 && kind_count Struct_kw = 1 &&
        kind_count Impl_kw = 1 && kind_count Fn_kw = 1 && kind_count
        Dyn_kw = 1 );
    ( "every keyword carrier count",
      kind_cases Let_kw = 113 && kind_cases If_kw = 34 && kind_cases
        Await_kw = 55 && kind_cases Mut_kw = 59 && kind_cases Else_kw =
        17 && kind_cases Underscore_kw = 26 && kind_cases Self_kw = 21
        && kind_cases False_kw = 15 && kind_cases True_kw = 19 &&
        kind_cases For_kw = 14 && kind_cases In_kw = 14 && kind_cases
        Continue_kw = 5 && kind_cases Return_kw = 18 && kind_cases
        Async_kw = 11 && kind_cases Match_kw = 10 && kind_cases Use_kw =
        4 && kind_cases Self_type_kw = 9 && kind_cases Loop_kw = 7 &&
        kind_cases While_kw = 7 && kind_cases As_kw = 4 && kind_cases
        Move_kw = 5 && kind_cases Break_kw = 2 && kind_cases Const_kw =
        2 && kind_cases Unsafe_kw = 2 && kind_cases Struct_kw = 1 &&
        kind_cases Impl_kw = 1 && kind_cases Fn_kw = 1 && kind_cases
        Dyn_kw = 1 );
    ( "recheck rounds 39/49/65/66/67 totals let 588 \
       if 196 else 88 await 191 mut 123 self 57 Self \
       10 underscore 79",
      kind_count Let_kw = 588 && kind_count If_kw = 196
      && kind_count Else_kw = 88
      && kind_count Await_kw = 191
      && kind_count Mut_kw = 123
      && kind_count Self_kw = 57
      && kind_count Self_type_kw = 10
      && kind_count Underscore_kw = 79 );
    ( "else-if seats agree both sides, if-let 15 \
       while-let 3 let-chain 4",
      kind_subject_count Else_kw "if" = 33
      && kind_detail_count If_kw "prev:word:else" = 33
      && kind_subject_count Else_kw "open-brace" = 55
      && kind_detail_count Let_kw "prev:word:if" = 15
      && kind_detail_count Let_kw "prev:word:while" = 3
      && kind_detail_count Let_kw "prev:and-and" = 4
      && kind_subject_count Let_kw "mut" = 98 );
    ( "for 26 against in 25, the impl-for seat",
      kind_count For_kw = 26 && kind_count In_kw = 25
      && kind_detail_count For_kw "prev:word:Drop" = 1
      && kind_subject_count For_kw "StopDaemon" = 1
      && kind_subject_count In_kw "open-bracket" = 17 );
    ( "pointer and trait-object seats as-star 4 \
       const-libc 2 dyn-tokio 1",
      kind_subject_count As_kw "star" = 4
      && kind_subject_count As_kw "usize" = 2
      && kind_detail_count Const_kw "prev:star" = 2
      && kind_subject_count Const_kw "MODEL_LABEL" = 1
      && kind_subject_count Dyn_kw "tokio" = 1 );
    ( "singleton item seats struct impl fn",
      kind_subject_count Struct_kw "StopDaemon" = 1
      && kind_subject_count Impl_kw "Drop" = 1
      && kind_subject_count Fn_kw "drop" = 1
      && kind_subject_count Unsafe_kw "open-brace" = 2 );
    ( "async-move and closure seats",
      kind_subject_count Async_kw "open-brace" = 15
      && kind_subject_count Async_kw "move" = 2
      && kind_subject_count Move_kw "pipe" = 4
      && kind_subject_count Move_kw "open-brace" = 2
      && kind_subject_count Return_kw "Ok" = 18
      && kind_subject_count Await_kw "try" = 80 );
    ( "356 subjects, 44 details, top seats",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 356
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 44
      && subject_count "mut" = 98
      && subject_count "semi" = 97
      && subject_count "open-brace" = 96
      && detail_count "prev:semi" = 505
      && detail_count "prev:dot" = 191
      && detail_count "prev:start" = 111 );
    ( "kinds per helper distribution",
      cases_with_kind_count 1 = 26
      && cases_with_kind_count 2 = 28
      && cases_with_kind_count 3 = 17
      && cases_with_kind_count 4 = 11
      && cases_with_kind_count 5 = 17
      && cases_with_kind_count 6 = 6
      && cases_with_kind_count 7 = 4
      && cases_with_kind_count 8 = 7
      && cases_with_kind_count 9 = 4
      && cases_with_kind_count 18 = 1
      && cases_with_kind_count 20 = 1 );
    ( "keyword depths 810/373/172/79/51/58/17/18/11",
      depth_count 0 = 810 && depth_count 1 = 373
      && depth_count 2 = 172 && depth_count 3 = 79
      && depth_count 4 = 51 && depth_count 5 = 58
      && depth_count 6 = 17 && depth_count 7 = 18
      && depth_count 8 = 11 && depth_count 9 = 0 );
  ]
