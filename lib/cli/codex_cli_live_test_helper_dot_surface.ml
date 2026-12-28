(* Cli completeness deepening round 69: live-test
   helper-body dot surface (2026-12-26; upstream
   52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-68 transcribed the helper definitions,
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
   underscore, self/Self, mut and path-separator
   surfaces, but no round registered the dot tokens
   the 141 helper fns themselves spell in-body --
   round 41 counted 2,541 dot tokens outside its
   projection taxonomy and round 42 entered the
   method calls, round 49 the .await points and
   round 41 the fields, none entering every dot per
   helper as one layer.  This module transcribes
   that surface 1:1 per helper, in body order, over
   all 67 live-test .rs files (string/comment/
   raw-string aware, nested fn bodies excluded from
   their parent and counted in their own row,
   closure bodies included, signature dots outside
   the body never counted; fn census reconciles
   exactly 565 = 424 cases + 141 helpers, row set
   and order equal the round-20 Helper_fn set and
   the round-68 rows with async agreement; extractor
   validated against known totals :: 1,206, ? 580,
   ! 464, & 496, | 317, < 68, > 127, # 32, @ 1, 79
   standalone underscores, 57 self, 10 Self and 123
   mut before use): 2,548 entries in 132 helpers,
   the other 9 spelling no dot in-body (all sync --
   the marketplace/plugin fixture builders, the
   queue socket home, the two exec SSE builders and
   the seatbelt glob profile, which drive path calls
   and struct literals only).  Async-led: all 55
   async helpers carry 1,845 entries against 77 of
   86 sync carrying 703.  Domains integration 2,031
   entries in 89 helpers, exec 342/29, support
   94/9, doctor 81/5 -- every support and doctor
   helper carries at least one; all 39 files define
   helpers and all 39 carry entries; max 543 in
   worktree_start_and_fork, then 392 in
   daemon_startup and 104 in assert_pat_registry_
   reload -- the two scenario helpers hold 935 of
   the 2,548.  The subject is the token form left of
   the dot (receiver ident name, or close-paren,
   string, close-bracket, try, number, open-bracket,
   comma), the detail the member right of it plus
   <the token form that follows that member>
   (open-paren, dot, question, semi, close-paren,
   turbofish, comma, open-brace, body-end, equals,
   eq-eq, not-eq, close-bracket, close-brace), the
   int is the brace depth of the dot inside the
   helper body (0 at body top level; struct and
   json! braces count, so it is syntactic nesting,
   not block nesting alone).  Head names and counts
   only, no fixture values (numeric range bounds
   fold to number).

   - Method 2,141 in 130 helpers, the call
     spine: a member directly called, 2,121 plain
     open-paren against 20 turbofish.  Subjects
     close-paren 872 (the builder chains), string
     149 (literal-to-owned), home 67, close-bracket
     51, codex_home 46, try 41, output 40; members join 192, path 129, into 113,
     context 79, to_string 76, env 72.  No helper
     spells a method dot on a char, array-bracket
     subject beyond close-bracket 52, or a deref
     subject.
   - Field 198 in 53 and Tuple 10 in 3, the
     projection dots: members status 39, stderr 30,
     stdout 22, home 16, server 10, url/body/issuer
     7 each; subjects output 54, self 41; every tuple
     dot is self.0 (feed 8, the two drop impls 1
     each), next form dot 7, eq-eq 2, close-paren 1.
     No .1 or higher tuple index and no float-
     literal dot occurs in-body.
   - Await 191 in 55, every async helper and no
     sync helper: subject close-paren 188, ident
     receivers exit/exit_rx 1 each and one close-
     brace block receiver; await itself the subject
     of 36 following dots (the .await.method failure
     channels).  Next forms dot 149 across all kinds
     is the chain layer, question 80 the try layer.
   - Double dots 8: Range 4 (one open 1.. in an
     expect argument, one inclusive 43..=128, two
     counted 0.. ranges driving map loops),
     Slice 3 (output[end..], buf[..recvd],
     msg[..]) and Rest 1 (the sandbox_tty
     destructuring ..), no struct-update ..base and
     no ellipsis anywhere.  Outside the taxonomy,
     counted here: the 141 bodies spell 2,556 dot
     characters outside strings and comments --
     2,540 single dots plus the 8 double dots --
     and every one is entered.  Recheck of rounds
     40/41/42/49/68 against this extractor
     (registered, earlier rounds not rewritten):
     method 2,141, field 198, tuple 10 and await
     191 reproduce rounds 42, 41 and 49 exactly and
     sum to the 2,540 single dots; the 3 slice dots
     reproduce round 41's 3 range indexes; the 149
     string subjects reproduce round 42's 149
     String_receiver calls; the 36 await subjects
     reproduce its 36 Await_receiver calls; row
     set, order and async flags reproduce round 68
     exactly.  The dot layer is the unregistered
     surface: 2,548 dots no round registered as a
     surface, in particular the close-paren chain
     spine and the eight double dots.  Goldens
     cross-check the row set against the round-20
     Helper_fn registry and the round-68 rows (exact
     set and order equality on file/name/line,
     async agreement) and pin every kind, subject
     and shape, per-domain splits and depths.
     Nothing here runs a test; live replay of the
     424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper dot data is upstream semantics
   copied 1:1; head names and counts only, no
   fixture values). *)

type helper_dot_kind =
  | Method
  | Field
  | Await
  | Tuple
  | Range
  | Slice
  | Rest

type helper_dot_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_dot_case = {
  hdot_file : string;
  hdot_name : string;
  hdot_line : int;
  hdot_async : bool;
  hdot_entries :
    (helper_dot_kind * string * string * int) list;
      (* kind, left token form, member plus
         following-token form, brace depth, in body
         order *)
}

let hdot file name line async_ entries =
  {
    hdot_file = file;
    hdot_name = name;
    hdot_line = line;
    hdot_async = async_;
    hdot_entries = entries;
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

let live_helper_dot_cases =
  [


    (* cli/tests/app_server.rs *)
    hdot "cli/tests/app_server.rs" "codex_command" 14 false
      [(Method, "cmd", "env+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0)];

    (* cli/tests/app_server_daemon/package.rs *)
    hdot "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Field, "daemon", "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "standalone", "join+open-paren", 1); (Field, "daemon", "home+dot", 1); (Method,
       "home", "path+open-paren", 1); (Method, "close-paren", "join+open-paren", 1); (Method, "package",
       "join+open-paren", 1); (Method, "standalone", "join+open-paren", 0); (Method, "package", "join+open-paren", 0);
       (Field, "daemon", "codex+equals", 0); (Method, "package", "join+open-paren", 0); (Method, "package",
       "join+open-paren", 1); (Method, "package", "join+open-paren", 0); (Method, "standalone", "join+open-paren", 1);
       (Method, "standalone", "join+open-paren", 1); (Method, "standalone", "join+open-paren", 0); (Method,
       "close-paren", "canonicalize+open-paren", 0); (Field, "daemon", "home+dot", 0); (Method, "home",
       "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "state", "join+open-paren", 1);
       (Method, "state", "join+open-paren", 3); (Method, "state", "join+open-paren", 0); (Field, "daemon", "codex+dot",
       0); (Method, "codex", "canonicalize+open-paren", 0); (Method, "daemon", "command+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0); (Field, "result", "status+dot", 0); (Method, "status", "success+open-paren", 0);
       (Field, "result", "stderr+close-paren", 0); (Field, "result", "stderr+close-paren", 0); (Method, "close-paren",
       "contains+open-paren", 0); (Field, "result", "stdout+close-paren", 0); (Field, "daemon", "home+dot", 0);
       (Method, "home", "path+open-paren", 0); (Method, "close-paren", "canonicalize+open-paren", 0); (Method, "try",
       "join+open-paren", 0); (Method, "initial_root", "canonicalize+open-paren", 0); (Method, "try",
       "join+open-paren", 0); (Method, "close-paren", "to_str+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0); (Field, "daemon", "codex+dot", 0); (Method, "codex", "canonicalize+open-paren", 0);
       (Method, "standalone", "join+open-paren", 0); (Method, "close-paren", "canonicalize+open-paren", 0); (Method,
       "state", "join+open-paren", 0); (Method, "close-paren", "exists+open-paren", 0); (Method, "state",
       "join+open-paren", 2); (Method, "close-paren", "exists+open-paren", 2); (Method, "daemon", "pid+open-paren", 1);
       (Method, "initial_root", "join+open-paren", 1); (Method, "dedicated", "join+open-paren", 1); (Method,
       "initial_current", "canonicalize+open-paren", 1); (Method, "daemon", "pid+open-paren", 1); (Method, "state",
       "join+open-paren", 1); (Method, "daemon", "command+open-paren", 1); (Method, "close-paren", "args+open-paren",
       1); (Method, "close-paren", "output+open-paren", 1); (Field, "refused", "status+dot", 1); (Method, "status",
       "success+open-paren", 1); (Field, "refused", "stderr+close-paren", 1); (Method, "close-paren",
       "contains+open-paren", 1); (Method, "daemon", "pid+open-paren", 1); (Method, "initial_current",
       "canonicalize+open-paren", 1); (Method, "current", "exists+open-paren", 2); (Method, "package",
       "join+open-paren", 1); (Method, "daemon", "command+open-paren", 1); (Method, "close-paren", "args+open-paren",
       1); (Method, "close-paren", "output+open-paren", 1); (Field, "invalid", "status+dot", 1); (Method, "status",
       "success+open-paren", 1); (Method, "daemon", "pid+open-paren", 1); (Method, "initial_current",
       "canonicalize+open-paren", 1); (Method, "current", "exists+open-paren", 2); (Method, "package",
       "join+open-paren", 1); (Method, "daemon", "command+open-paren", 1); (Method, "close-paren", "args+open-paren",
       1); (Method, "close-paren", "output+open-paren", 1); (Field, "replaced", "status+dot", 1); (Method, "status",
       "success+open-paren", 1); (Field, "replaced", "stderr+close-paren", 1); (Field, "replaced",
       "stdout+close-paren", 1); (Method, "daemon", "pid+open-paren", 1); (Method, "state", "join+open-paren", 1);
       (Method, "close-paren", "exists+open-paren", 1); (Method, "state", "join+open-paren", 1); (Method,
       "close-paren", "exists+open-paren", 1); (Method, "current", "join+open-paren", 1); (Method, "close-paren",
       "to_str+open-paren", 1); (Method, "close-paren", "context+open-paren", 1); (Method, "current",
       "canonicalize+open-paren", 1); (Method, "dedicated", "join+open-paren", 1); (Method, "close-paren",
       "exists+open-paren", 1); (Method, "state", "join+open-paren", 1); (Method, "current", "join+open-paren", 1);
       (Method, "original", "join+open-paren", 2); (Method, "daemon", "lifecycle+open-paren", 1); (Method, "daemon",
       "lifecycle+open-paren", 1); (Method, "standalone", "join+open-paren", 1); (Method, "close-paren",
       "canonicalize+open-paren", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hdot "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Method, "close-paren", "tempdir_in+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "standalone", "join+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "managed", "parent+open-paren",
       0); (Method, "close-paren", "context+open-paren", 0); (Method, "close-paren", "env+open-paren", 1); (Method,
       "home", "path+open-paren", 1); (Method, "close-paren", "arg+open-paren", 1); (Method, "close-paren",
       "output+open-paren", 1); (Field, "try", "status+dot", 1); (Method, "status", "success+open-paren", 1); (Method,
       "close-paren", "is_err+open-paren", 0); (Method, "standalone", "join+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "standalone", "join+open-paren", 0); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "join+open-paren", 0); (Method, "state", "join+open-paren", 0)];
    hdot "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Field, "self", "codex+close-paren", 0); (Method, "command", "env+open-paren", 0); (Field, "self", "home+dot",
       0); (Method, "home", "path+open-paren", 0)];
    hdot "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Method, "self", "command+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method,
       "close-paren", "output+open-paren", 0); (Field, "output", "status+dot", 0); (Method, "status",
       "success+open-paren", 0); (Field, "output", "stderr+close-paren", 0); (Field, "output", "stdout+close-paren", 0)];
    hdot "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Field, "self", "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren",
       "with_context+open-paren", 0); (Method, "close-bracket", "as_u64+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0)];
    hdot "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [(Field, "self", "unmanaged+dot", 0); (Method, "unmanaged", "take+open-paren", 0); (Method, "child",
       "kill+open-paren", 1); (Method, "child", "wait+open-paren", 1); (Method, "self", "lifecycle+open-paren", 0);
       (Method, "self", "pid+open-paren", 0)];
    hdot "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [(Method, "close-paren", "context+open-paren", 0)];
    hdot "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Method, "close-paren", "args+open-paren", 1); (Method, "pid", "to_string+open-paren", 1); (Method,
       "close-paren", "output+open-paren", 1); (Method, "close-paren", "context+open-paren", 1); (Field, "output",
       "stdout+close-paren", 1); (Field, "output", "status+dot", 1); (Method, "status", "success+open-paren", 1);
       (Method, "state", "trim+open-paren", 1); (Method, "close-paren", "starts_with+open-paren", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hdot "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [(Tuple, "self", "0+dot", 0); (Method, "number", "output+open-paren", 0)];

    (* cli/tests/cloud_config.rs *)
    hdot "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Await, "close-paren", "await+semi", 0); (Method, "server", "uri+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "codex_home", "path+open-paren",
       0); (Method, "codex_home", "path+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field,
       "bootstrap_config", "config_toml+dot", 0); (Field, "config_toml", "cli_auth_credentials_store+not-eq", 0);
       (Field, "bootstrap_config", "config_toml+dot", 0); (Field, "config_toml", "chatgpt_base_url+dot", 0); (Method,
       "chatgpt_base_url", "as_deref+open-paren", 0); (Method, "chatgpt_base_url", "as_str+open-paren", 0); (Method,
       "codex_home", "path+open-paren", 0); (Method, "close-paren", "account_id+open-paren", 0); (Method,
       "close-paren", "chatgpt_account_id+open-paren", 0); (Method, "close-paren", "chatgpt_user_id+open-paren", 0);
       (Method, "close-paren", "plan_type+open-paren", 0); (Method, "server", "uri+open-paren", 0)];
    hdot "cli/tests/cloud_config.rs" "new" 105 true
      [(Await, "close-paren", "await+question", 0); (Field, "fixture", "mcp_url+semi", 0); (Method, "close-paren",
       "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren",
       0); (Method, "close-paren", "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren",
       0); (Method, "close-paren", "expect+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Field,
       "fixture", "server+close-paren", 0); (Await, "close-paren", "await+semi", 0)];
    hdot "cli/tests/cloud_config.rs" "command" 142 false
      [(Method, "command", "kill_on_drop+open-paren", 0); (Method, "close-paren", "current_dir+open-paren", 0); (Field,
       "self", "codex_home+dot", 0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Field, "self", "codex_home+dot", 0); (Method, "codex_home", "path+open-paren", 0);
       (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0)];
    hdot "cli/tests/cloud_config.rs" "output" 160 true
      [(Method, "self", "command+open-paren", 0); (Method, "try", "output+open-paren", 0); (Await, "close-paren",
       "await+question", 0); (Field, "output", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Method,
       "args", "join+open-paren", 0); (Field, "output", "status+comma", 0); (Field, "output", "stdout+close-paren", 0);
       (Field, "output", "stderr+close-paren", 0)];
    hdot "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [(Field, "self", "codex_home+dot", 0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Field, "self", "user_config+close-paren", 0)];
    hdot "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Method, "server", "reset+open-paren", 0); (Await, "close-paren", "await+semi", 0); (Method, "close-paren",
       "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren", 0); (Method, "close-paren",
       "expect+open-paren", 0); (Range, "number", "right:close-paren", 0); (Method, "close-paren", "mount+open-paren",
       0); (Await, "close-paren", "await+semi", 0)];
    hdot "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Method, "command", "output+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field, "output",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output", "stdout+close-paren", 0)];
    hdot "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Await, "close-paren", "await+question", 0); (Method, "try", "context+open-paren", 0); (Field, "fixture",
       "server+semi", 0); (Await, "close-paren", "await+semi", 1); (Method, "close-paren", "and+open-paren", 0);
       (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "respond_with+open-paren", 0); (Method,
       "close-paren", "set_body_string+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Await,
       "close-paren", "await+semi", 0); (Field, "fixture", "codex_home+dot", 0); (Method, "codex_home",
       "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Field, "fixture",
       "user_config+close-paren", 0); (Method, "fixture", "command+open-paren", 0); (Method, "server",
       "uri+open-paren", 0); (Method, "command", "env+open-paren", 0); (Method, "command", "output+open-paren", 0);
       (Await, "close-paren", "await+question", 0); (Field, "output", "stderr+close-paren", 0); (Field, "output",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Method, "stderr", "contains+open-paren", 0);
       (Method, "server", "received_requests+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await",
       "context+open-paren", 0); (Method, "requests", "iter+open-paren", 0); (Method, "close-paren", "map+open-paren",
       0); (Field, "request", "url+dot", 0); (Method, "url", "path+open-paren", 0); (Method, "close-paren",
       "collect+open-paren", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hdot "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Await, "close-paren", "await+semi", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "close-paren", "expect+open-paren", 0); (Method, "close-paren",
       "mount_as_scoped+open-paren", 0); (Await, "close-paren", "await+semi", 0); (Method, "model", "uri+open-paren",
       0); (Method, "close-paren", "with_root_config+open-paren", 0); (Method, "close-paren", "write+open-paren", 0);
       (Method, "close-paren", "with_program+open-paren", 0); (Method, "close-paren", "with_codex_home+open-paren", 0);
       (Method, "close-paren", "with_plugin_startup_tasks+open-paren", 0); (Method, "close-paren",
       "without_managed_config+open-paren", 0); (Method, "close-paren", "with_args+open-paren", 0); (Method,
       "close-paren", "with_env_overrides+open-paren", 0); (Method, "close-paren", "build+open-paren", 0); (Await,
       "close-paren", "await+question", 0); (Method, "socket_path", "as_path+open-paren", 1); (Method, "close-paren",
       "try_exists+open-paren", 1); (Await, "close-paren", "await+semi", 2); (Await, "close-paren", "await+question",
       0); (Method, "socket_path", "as_path+open-paren", 0); (Method, "close-paren", "display+open-paren", 0); (Method,
       "string", "to_string+open-paren", 1); (Method, "string", "to_string+open-paren", 1); (Await, "close-paren",
       "await+question", 0); (Method, "app", "request_typed+open-paren", 0); (Await, "close-paren", "await+question",
       0); (Method, "codex", "to_path_buf+open-paren", 1); (Field, "started", "thread+dot", 0); (Field, "thread",
       "id+comma", 0)];
    hdot "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Field, "self", "codex+close-paren", 0); (Method, "command", "env+open-paren", 0); (Field, "self",
       "caller_home+dot", 0); (Method, "caller_home", "path+open-paren", 0); (Method, "close-paren",
       "current_dir+open-paren", 0); (Field, "self", "caller_home+dot", 0); (Method, "caller_home", "path+open-paren",
       0); (Method, "close-paren", "kill_on_drop+open-paren", 0)];

    (* cli/tests/daemon_startup.rs *)
    hdot "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [(Method, "proc", "join+open-paren", 0); (Method, "executable", "canonicalize+open-paren", 0); (Method, "proc",
       "join+open-paren", 0); (Method, "cwd", "canonicalize+open-paren", 0); (Method, "proc", "join+open-paren", 0);
       (Method, "string", "repeat+open-paren", 0); (Method, "token", "len+open-paren", 0); (Method, "string",
       "repeat+open-paren", 0); (Method, "LEGACY_RESUME_TOKEN", "len+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "environment", "split+open-paren", 1); (Method, "close-paren",
       "any+open-paren", 1); (Method, "expected", "as_bytes+open-paren", 1)];
    hdot "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Method, "command", "starts_with+open-paren", 0); (Method, "command", "starts_with+open-paren", 0); (Method,
       "try", "canonicalize+open-paren", 0); (Method, "workspace", "path+open-paren", 0); (Method, "close-paren",
       "canonicalize+open-paren", 0); (Method, "close-paren", "tempdir_in+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren", "arg+open-paren", 0);
       (Method, "close-paren", "output+open-paren", 0); (Field, "try", "status+dot", 0); (Method, "status",
       "success+open-paren", 0); (Method, "command", "starts_with+open-paren", 0); (Method, "workspace_path",
       "join+open-paren", 1); (Method, "workspace_path", "join+open-paren", 1); (Await, "close-paren", "await+comma",
       1); (Method, "home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "string",
       "to_string+open-paren", 1); (Method, "model", "uri+open-paren", 1); (Method, "string", "to_string+open-paren",
       1); (Method, "string", "to_string+open-paren", 1); (Method, "string", "to_string+open-paren", 1); (Method,
       "home", "path+open-paren", 1); (Method, "close-paren", "join+open-paren", 1); (Method, "close-paren",
       "collect+turbofish", 0); (Method, "env", "remove+open-paren", 1); (Method, "home", "path+open-paren", 1);
       (Method, "user_home", "path+open-paren", 1); (Method, "close-paren", "join+open-paren", 1); (Method, "env",
       "insert+open-paren", 1); (Method, "string", "into+open-paren", 1); (Method, "user_home", "path+open-paren", 1);
       (Method, "close-paren", "display+open-paren", 1); (Method, "close-paren", "to_string+open-paren", 1); (Method,
       "env", "entry+open-paren", 1); (Method, "string", "into+open-paren", 1); (Method, "close-paren",
       "or_default+open-paren", 1); (Method, "workspace_path", "display+open-paren", 1); (Method, "env",
       "insert+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method,
       "env", "insert+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "home", "path+open-paren",
       0); (Method, "close-paren", "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0);
       (Method, "env", "insert+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string",
       "into+open-paren", 0); (Method, "env", "remove+open-paren", 0); (Method, "env", "remove+open-paren", 0);
       (Method, "env", "retain+open-paren", 1); (Method, "key", "starts_with+open-paren", 2); (Method, "key",
       "starts_with+open-paren", 2); (Method, "key", "as_str+open-paren", 2); (Method, "env", "insert+open-paren", 1);
       (Method, "string", "into+open-paren", 1); (Method, "token", "into+open-paren", 1); (Method, "env",
       "insert+open-paren", 1); (Method, "string", "into+open-paren", 1); (Method, "LEGACY_RESUME_TOKEN",
       "into+open-paren", 1); (Method, "env", "insert+open-paren", 1); (Method, "string", "into+open-paren", 1);
       (Method, "string", "into+open-paren", 1); (Method, "string", "to_string+open-paren", 0); (Method, "home",
       "path+open-paren", 1); (Method, "close-paren", "join+open-paren", 1); (Method, "close-paren", "join+open-paren",
       1); (Method, "home", "path+open-paren", 1); (Method, "close-paren", "join+open-paren", 1); (Method,
       "close-paren", "or_else+open-paren", 1); (Method, "home", "path+open-paren", 2); (Method, "close-paren",
       "join+open-paren", 2); (Await, "close-paren", "await+question", 2); (Method, "home", "path+open-paren", 2);
       (Method, "close-paren", "join+open-paren", 2); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "env", "insert+open-paren", 3); (Method, "string", "into+open-paren", 3);
       (Method, "string", "into+open-paren", 3); (Method, "env", "insert+open-paren", 3); (Method, "string",
       "into+open-paren", 3); (Method, "string", "into+open-paren", 3); (Method, "env", "remove+open-paren", 3);
       (Method, "env", "remove+open-paren", 3); (Method, "env", "insert+open-paren", 3); (Method, "string",
       "into+open-paren", 3); (Method, "string", "into+open-paren", 3); (Method, "env", "insert+open-paren", 3);
       (Method, "string", "into+open-paren", 3); (Method, "string", "into+open-paren", 3); (Method, "close-paren",
       "env_clear+open-paren", 2); (Method, "close-paren", "envs+open-paren", 2); (Method, "close-paren",
       "current_dir+open-paren", 2); (Method, "close-paren", "args+open-paren", 2); (Method, "close-paren",
       "output+open-paren", 2); (Field, "started", "status+dot", 2); (Method, "status", "success+open-paren", 2);
       (Field, "started", "stderr+close-paren", 2); (Method, "home", "path+open-paren", 3); (Method, "close-paren",
       "to_path_buf+open-paren", 3); (Method, "close-paren", "try_into+open-paren", 3); (Method, "sqlite",
       "state_db_path+open-paren", 3); (Method, "args", "extend+open-paren", 2); (Method, "close-bracket",
       "map+open-paren", 2); (Method, "args", "extend+open-paren", 2); (Method, "close-bracket", "map+open-paren", 2);
       (Method, "args", "extend+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "args", "extend+open-paren", 2);
       (Method, "close-bracket", "map+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps",
       "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "args", "extend+open-paren",
       2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "args", "extend+open-paren", 3); (Method, "string", "into+open-paren", 3);
       (Method, "string", "into+open-paren", 3); (Method, "steps", "push_back+open-paren", 2); (Method, "args",
       "extend+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2);
       (Method, "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "args",
       "push+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "steps", "push_back+open-paren", 2);
       (Method, "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps",
       "push_back+open-paren", 2); (Method, "args", "push+open-paren", 3); (Method, "string", "into+open-paren", 3);
       (Method, "steps", "push_front+open-paren", 3); (Method, "args", "push+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "args", "extend+open-paren", 2);
       (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren",
       2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method,
       "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps",
       "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps",
       "push_back+open-paren", 2); (Method, "command", "strip_prefix+open-paren", 2); (Method, "args",
       "push+open-paren", 3); (Method, "action", "into+open-paren", 3); (Method, "steps", "push_back+open-paren", 3);
       (Method, "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method, "args",
       "extend+open-paren", 2); (Method, "string", "into+open-paren", 3); (Method, "string", "into+open-paren", 3);
       (Method, "string", "into+open-paren", 3); (Method, "string", "into+open-paren", 3); (Method, "steps",
       "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 3); (Method, "env", "remove+open-paren",
       2); (Method, "steps", "push_back+open-paren", 2); (Method, "steps", "push_back+open-paren", 2); (Method,
       "steps", "push_back+open-paren", 2); (Method, "args", "extend+open-paren", 2); (Method, "command",
       "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "home", "path+open-paren", 3);
       (Method, "close-paren", "join+open-paren", 3); (Method, "sessions", "join+open-paren", 3); (Method, "steps",
       "push_back+open-paren", 3); (Method, "steps", "push_back+open-paren", 3); (Method, "steps",
       "push_back+open-paren", 2); (Method, "env", "insert+open-paren", 2); (Method, "string", "into+open-paren", 2);
       (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "codex", "clone+open-paren", 2);
       (Method, "program", "as_os_str+open-paren", 1); (Await, "close-paren", "await+question", 1); (Field, "spawned",
       "exit_rx+semi", 1); (Field, "spawned", "session+semi", 1); (Method, "session", "writer_sender+open-paren", 1);
       (Field, "spawned", "stdout_rx+semi", 1); (Method, "stdout", "recv+open-paren", 4); (Method, "steps",
       "front+open-paren", 4); (Method, "close-paren", "is_some_and+open-paren", 4); (Method, "writer",
       "send+open-paren", 5); (Method, "string", "to_vec+open-paren", 5); (Await, "close-paren", "await+question", 5);
       (Method, "output", "push_str+open-paren", 3); (Method, "screen", "process+open-paren", 3); (Method, "output",
       "contains+open-paren", 4); (Method, "query", "is_empty+open-paren", 4); (Method, "output",
       "contains+open-paren", 4); (Method, "writer", "send+open-paren", 5); (Method, "reply", "to_vec+open-paren", 5);
       (Await, "close-paren", "await+question", 5); (Method, "output", "rfind+open-paren", 3); (Method, "close-paren",
       "is_none_or+open-paren", 3); (Slice, "end", "right:close-bracket", 3); (Method, "close-bracket",
       "contains+open-paren", 3); (Method, "screen", "screen+open-paren", 3); (Method, "close-paren",
       "contents+open-paren", 3); (Method, "close-paren", "chars+open-paren", 3); (Method, "close-paren",
       "filter+open-paren", 3); (Method, "c", "is_whitespace+open-paren", 3); (Method, "close-paren",
       "collect+open-paren", 3); (Method, "steps", "front+open-paren", 3); (Method, "text", "contains+open-paren", 3);
       (Method, "screen", "screen+open-paren", 5); (Method, "close-paren", "contents+open-paren", 5); (Method,
       "initial_agents_screen", "contains+open-paren", 5); (Method, "screen", "screen+open-paren", 4); (Method,
       "close-paren", "contents+open-paren", 4); (Method, "close-paren", "split_whitespace+open-paren", 4); (Method,
       "close-paren", "any+open-paren", 4); (Method, "close-paren", "is_ok+open-paren", 5); (Method, "output",
       "contains+open-paren", 5); (Method, "close-paren", "is_ok_and+open-paren", 5); (Method, "text",
       "contains+open-paren", 5); (Method, "home", "path+open-paren", 5); (Method, "close-paren", "join+open-paren",
       5); (Method, "close-bracket", "is_null+open-paren", 6); (Method, "close-paren", "env_clear+open-paren", 5);
       (Method, "close-paren", "envs+open-paren", 5); (Method, "close-paren", "current_dir+open-paren", 5); (Method,
       "close-paren", "args+open-paren", 5); (Method, "close-paren", "kill_on_drop+open-paren", 5); (Method,
       "close-paren", "output+open-paren", 5); (Await, "close-paren", "await+question", 5); (Field, "restarted",
       "status+dot", 5); (Method, "status", "success+open-paren", 5); (Field, "restarted", "stderr+close-paren", 5);
       (Method, "writer", "send+open-paren", 5); (Method, "input", "to_vec+open-paren", 5); (Await, "close-paren",
       "await+question", 5); (Method, "steps", "pop_front+open-paren", 4); (Method, "output", "clear+open-paren", 4);
       (Method, "steps", "is_empty+open-paren", 3); (Method, "text", "contains+open-paren", 3); (Method, "home",
       "path+open-paren", 5); (Method, "close-paren", "join+open-paren", 5); (Method, "close-paren",
       "is_dir+open-paren", 5); (Method, "text", "matches+open-paren", 5); (Method, "close-paren", "count+open-paren",
       5); (Method, "text", "split_once+open-paren", 5); (Method, "close-paren", "is_some_and+open-paren", 5); (Method,
       "before", "contains+open-paren", 5); (Method, "screen", "screen+open-paren", 5); (Method, "close-paren",
       "contents+open-paren", 5); (Method, "home", "path+open-paren", 5); (Method, "close-paren", "join+open-paren",
       5); (Method, "config", "contains+open-paren", 5); (Method, "screen", "screen+open-paren", 5); (Method,
       "close-paren", "contents+open-paren", 5); (Method, "close-paren", "replace+open-paren", 5); (Method,
       "workspace_path", "to_string_lossy+open-paren", 5); (Method, "close-paren", "replace+open-paren", 5); (Method,
       "home", "path+open-paren", 5); (Method, "close-paren", "to_string_lossy+open-paren", 5); (Method, "close-paren",
       "replace+open-paren", 5); (Method, "close-paren", "replace+open-paren", 5); (Method, "close-paren",
       "replace+open-paren", 5); (Method, "transition", "lines+open-paren", 5); (Method, "close-paren",
       "map+open-paren", 5); (Method, "close-paren", "collect+turbofish", 5); (Method, "close-paren",
       "join+open-paren", 5); (Method, "snapshot", "parent+open-paren", 6); (Method, "close-paren",
       "context+open-paren", 6); (Method, "existing_daemon", "as_ref+open-paren", 5); (Method, "close-paren",
       "context+open-paren", 5); (Method, "text", "contains+open-paren", 6); (Method, "text", "contains+open-paren",
       6); (Method, "home", "path+open-paren", 7); (Method, "close-paren", "join+open-paren", 7); (Method, "text",
       "contains+open-paren", 5); (Method, "home", "path+open-paren", 5); (Method, "close-paren", "join+open-paren",
       5); (Method, "close-paren", "exists+open-paren", 5); (Method, "screen", "screen+open-paren", 5); (Method,
       "close-paren", "contents+open-paren", 5); (Method, "status", "split_whitespace+open-paren", 5); (Method,
       "close-paren", "find+open-paren", 5); (Method, "close-paren", "is_ok+open-paren", 5); (Method, "pid_file",
       "exists+open-paren", 5); (Method, "codex", "to_str+open-paren", 5); (Method, "close-paren",
       "context+open-paren", 5); (Method, "close-bracket", "map+open-paren", 5); (Method, "STANDARD",
       "encode+open-paren", 5); (Method, "close-paren", "join+open-paren", 5); (Method, "STANDARD",
       "encode+open-paren", 5); (Method, "workspace_path", "to_str+open-paren", 5); (Method, "close-paren",
       "context+open-paren", 5); (Method, "restore", "as_str+open-paren", 5); (Method, "writer", "send+open-paren", 6);
       (Method, "input", "as_bytes+open-paren", 6); (Method, "close-paren", "to_vec+open-paren", 6); (Await,
       "close-paren", "await+question", 6); (Method, "output", "split_once+open-paren", 7); (Method, "tail",
       "split_once+open-paren", 7); (Method, "frame", "rsplit_once+open-paren", 8); (Method, "close-paren",
       "context+open-paren", 8); (Method, "body", "split_once+open-paren", 8); (Method, "close-paren",
       "context+open-paren", 8); (Method, "owner", "strip_prefix+open-paren", 8); (Method, "close-paren",
       "context+open-paren", 8); (Method, "try", "parse+turbofish", 8); (Method, "time", "split_once+open-paren", 8);
       (Method, "close-paren", "context+open-paren", 8); (Method, "close-paren", "timestamp+open-paren", 8); (Method,
       "close-paren", "abs_diff+open-paren", 8); (Method, "time", "parse+turbofish", 8); (Method, "output",
       "clear+open-paren", 8); (Method, "stdout", "recv+open-paren", 7); (Await, "close-paren", "await+dot", 7);
       (Method, "await", "context+open-paren", 7); (Method, "screen", "process+open-paren", 7); (Method, "output",
       "push_str+open-paren", 7); (Method, "pid_file", "exists+open-paren", 5); (Method, "existing_daemon",
       "as_ref+open-paren", 5); (Method, "close-paren", "context+open-paren", 5); (Method, "home", "path+open-paren",
       5); (Method, "close-paren", "join+open-paren", 5); (Method, "close-paren", "exists+open-paren", 5); (Method,
       "home", "path+open-paren", 5); (Method, "close-paren", "join+open-paren", 5); (Method, "close-paren",
       "exists+open-paren", 5); (Method, "pid_file", "exists+open-paren", 5); (Method, "pid_file", "exists+open-paren",
       5); (Method, "screen", "screen+open-paren", 6); (Method, "close-paren", "contents+open-paren", 6); (Method,
       "contents", "lines+open-paren", 6); (Method, "close-paren", "find+open-paren", 6); (Method, "line",
       "contains+open-paren", 6); (Method, "close-paren", "context+open-paren", 6); (Method, "warning",
       "trim+open-paren", 6); (Method, "screen", "screen+open-paren", 2); (Method, "close-paren",
       "contents+open-paren", 2); (Await, "close-paren", "await+semi", 1); (Await, "close-paren", "await+question", 2);
       (Method, "result", "with_context+open-paren", 1); (Method, "steps", "front+open-paren", 1); (Method,
       "close-paren", "map_or+open-paren", 1); (Method, "screen", "screen+open-paren", 1); (Method, "close-paren",
       "contents+open-paren", 1); (Await, "close-brace", "await+semi", 0); (Method, "session", "terminate+open-paren",
       1); (Method, "close-paren", "env_clear+open-paren", 0); (Method, "close-paren", "envs+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Method, "session",
       "terminate+open-paren", 0); (Await, "close-paren", "await+semi", 1); (Method, "requests", "as_slice+open-paren",
       1); (Method, "requests", "len+open-paren", 2); (Method, "after", "message_input_texts+open-paren", 1); (Method,
       "close-paren", "iter+open-paren", 1); (Method, "close-paren", "any+open-paren", 1); (Method, "close-paren",
       "codex_home+open-paren", 1); (Method, "home", "path+open-paren", 1); (Method, "close-paren",
       "to_path_buf+open-paren", 1); (Method, "close-paren", "cli_overrides+open-paren", 1); (Method, "string",
       "into+open-paren", 1); (Method, "string", "into+open-paren", 1); (Method, "close-paren", "build+open-paren", 1);
       (Await, "close-paren", "await+question", 1); (Field, "try", "web_search_mode+dot", 1); (Method,
       "web_search_mode", "value+open-paren", 1); (Method, "request", "body_json+open-paren", 2); (Method,
       "close-bracket", "as_array+open-paren", 2); (Method, "close-paren", "context+open-paren", 2); (Method, "try",
       "iter+open-paren", 2); (Method, "close-paren", "find+open-paren", 2); (Method, "search", "map+open-paren", 2);
       (Method, "expected", "as_ref+open-paren", 2); (Field, "stopped", "status+dot", 0); (Method, "status",
       "success+open-paren", 0); (Field, "stopped", "stderr+close-paren", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hdot "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [(Method, "cmd", "env+open-paren", 0)];

    (* cli/tests/debug_models.rs *)
    hdot "cli/tests/debug_models.rs" "codex_command" 6 false
      [(Method, "cmd", "env+open-paren", 0)];

    (* cli/tests/doctor_enterprise_network.rs *)
    hdot "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Await, "close-paren", "await+semi", 0); (Method, "close-paren", "and+open-paren", 1); (Method, "close-paren",
       "respond_with+open-paren", 1); (Method, "close-paren", "insert_header+open-paren", 1); (Method, "close-paren",
       "mount+open-paren", 1); (Await, "close-paren", "await+semi", 1); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "join+open-paren", 0); (Method, "server", "uri+open-paren", 0)];
    hdot "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [(Method, "command", "current_dir+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren", "stdin+open-paren",
       0); (Method, "command", "env_remove+open-paren", 1)];
    hdot "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Method, "close-paren", "args+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "stdin+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0); (Field, "output", "stdout+close-paren", 0); (Method, "close-paren",
       "context+open-paren", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hdot "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Method, "root", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "root",
       "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren", "env+open-paren",
       1); (Method, "close-paren", "arg+open-paren", 1); (Method, "close-paren", "output+open-paren", 1); (Field,
       "try", "status+dot", 1); (Method, "status", "success+open-paren", 1); (Method, "close-paren",
       "is_err+open-paren", 0); (Method, "root", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0);
       (Method, "workspace", "join+open-paren", 0); (Method, "root", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "workspace", "join+open-paren", 0); (Method, "home", "join+open-paren", 0);
       (Method, "bin", "join+open-paren", 2); (Method, "bin", "join+open-paren", 1); (Method, "bin", "join+open-paren",
       0); (Method, "close-paren", "chain+open-paren", 0); (Method, "close-paren", "unwrap_or_default+open-paren", 0)];
    hdot "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Field, "self", "program+close-paren", 0); (Method, "command", "current_dir+open-paren", 0); (Field, "self",
       "workspace+close-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Field, "self", "home+close-paren",
       0); (Method, "close-paren", "env+open-paren", 0); (Field, "self", "root+dot", 0); (Method, "root",
       "path+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Field, "self", "path+close-paren", 0);
       (Method, "close-paren", "env+open-paren", 0); (Field, "self", "marker+close-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Field, "self", "workspace+dot", 0);
       (Method, "workspace", "join+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Field, "self",
       "home+dot", 0); (Method, "home", "join+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren", "env+open-paren",
       0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "close-paren", "timeout+open-paren", 0)];

    (* cli/tests/exec_server.rs *)
    hdot "cli/tests/exec_server.rs" "codex_command" 64 false
      [(Method, "cmd", "env+open-paren", 0)];
    hdot "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Await, "close-paren", "await+semi", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "and+open-paren", 0); (Method, "close-paren", "respond_with+open-paren", 0); (Method, "close-paren",
       "set_body_json+open-paren", 0); (Method, "close-paren", "expect+open-paren", 0); (Method, "close-paren",
       "mount+open-paren", 0); (Await, "close-paren", "await+semi", 0); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "join+open-paren", 0); (Method, "config_server", "uri+open-paren", 0); (Method, "home",
       "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Await, "close-paren", "await+semi", 0);
       (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method,
       "close-paren", "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren", 0); (Method,
       "close-paren", "with_priority+open-paren", 0); (Method, "close-paren", "up_to_n_times+open-paren", 0); (Method,
       "close-paren", "expect+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Await, "close-paren",
       "await+semi", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "close-paren", "with_priority+open-paren", 0); (Method, "close-paren",
       "expect+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Await, "close-paren", "await+semi",
       0); (Method, "close-paren", "and+open-paren", 2); (Method, "close-paren", "and+open-paren", 2); (Method,
       "close-paren", "respond_with+open-paren", 2); (Method, "close-paren", "with_priority+open-paren", 2); (Method,
       "close-paren", "up_to_n_times+open-paren", 2); (Method, "close-paren", "expect+open-paren", 2); (Method,
       "close-paren", "mount+open-paren", 2); (Await, "close-paren", "await+semi", 2); (Method, "close-paren",
       "set_body_json+open-paren", 1); (Method, "response", "set_delay+open-paren", 2); (Method, "close-paren",
       "and+open-paren", 1); (Method, "close-paren", "and+open-paren", 1); (Method, "close-paren",
       "respond_with+open-paren", 1); (Method, "close-paren", "with_priority+open-paren", 1); (Method, "close-paren",
       "expect+open-paren", 1); (Method, "close-paren", "mount+open-paren", 1); (Await, "close-paren", "await+semi",
       1); (Await, "close-paren", "await+semi", 0); (Method, "close-paren", "and+open-paren", 0); (Method,
       "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "credential_change_tx", "send+open-paren", 1); (Method, "close-paren",
       "set_body_json+open-paren", 1); (Method, "close-paren", "with_priority+open-paren", 0); (Method, "close-paren",
       "up_to_n_times+open-paren", 0); (Method, "close-paren", "expect+open-paren", 0); (Method, "close-paren",
       "mount+open-paren", 0); (Await, "close-paren", "await+semi", 0); (Method, "close-paren", "and+open-paren", 0);
       (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method,
       "close-paren", "respond_with+open-paren", 0); (Method, "close-paren", "with_priority+open-paren", 0); (Method,
       "close-paren", "expect+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Await, "close-paren",
       "await+semi", 0); (Method, "command", "current_dir+open-paren", 0); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "env+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "env_remove+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "auth_server",
       "uri+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method, "close-paren",
       "env_remove+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "registry", "uri+open-paren", 0);
       (Method, "close-paren", "kill_on_drop+open-paren", 0); (Method, "command", "output+open-paren", 0); (Await,
       "close-paren", "await+semi", 0); (Method, "result", "is_ok+open-paren", 0); (Method, "auth_server",
       "received_requests+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await", "map+open-paren",
       0); (Method, "requests", "len+open-paren", 0); (Method, "credential_change_rx", "try_recv+open-paren", 0);
       (Method, "credential_update", "is_ok+open-paren", 0); (Field, "output", "status+comma", 0); (Field, "output",
       "stderr+close-paren", 0); (Method, "try", "context+open-paren", 0); (Field, "output", "status+dot", 0); (Method,
       "status", "success+open-paren", 0); (Method, "registry", "verify+open-paren", 0); (Await, "close-paren",
       "await+semi", 0); (Method, "auth_server", "verify+open-paren", 0); (Await, "close-paren", "await+semi", 0);
       (Method, "config_server", "verify+open-paren", 0); (Await, "close-paren", "await+semi", 0); (Method, "registry",
       "received_requests+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await",
       "context+open-paren", 0); (Method, "try", "len+open-paren", 0)];
    hdot "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Method, "listener", "accept+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await",
       "context+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await", "context+open-paren", 0);
       (Method, "try", "map_err+open-paren", 0)];
    hdot "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Method, "registry", "received_requests+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method,
       "await", "context+open-paren", 0); (Method, "requests", "iter+open-paren", 0); (Method, "close-paren",
       "find+open-paren", 0); (Field, "request", "url+dot", 0); (Method, "url", "path+open-paren", 0); (Method,
       "close-paren", "ends_with+open-paren", 0); (Method, "close-paren", "context+open-paren", 0); (Field, "request",
       "body+close-paren", 0); (Method, "close-bracket", "clone+open-paren", 0); (Method, "close-paren",
       "map_err+open-paren", 0)];
    hdot "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [(Method, "environment", "next+open-paren", 2); (Method, "harness", "send+open-paren", 3); (Await, "close-paren",
       "await+question", 3); (Method, "harness", "next+open-paren", 2); (Method, "environment", "send+open-paren", 3);
       (Await, "close-paren", "await+question", 3)];
    hdot "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Method, "encoded", "push+open-paren", 0); (Method, "stdin", "write_all+open-paren", 0); (Await, "close-paren",
       "await+question", 0); (Method, "stdin", "flush+open-paren", 0); (Await, "close-paren", "await+question", 0)];
    hdot "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Method, "stdout", "read_line+open-paren", 1); (Await, "close-paren", "await+question", 1); (Method,
       "close-bracket", "as_i64+open-paren", 1); (Method, "message", "get+open-paren", 2); (Method, "close-paren",
       "is_none+open-paren", 2)];
    hdot "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [(Method, "payloads", "iter+open-paren", 0); (Method, "close-paren", "flat_map+open-paren", 0); (Method,
       "close-bracket", "as_array+open-paren", 0); (Method, "close-paren", "into_iter+open-paren", 0); (Method,
       "close-paren", "flatten+open-paren", 0); (Method, "close-paren", "flat_map+open-paren", 0); (Method,
       "close-bracket", "as_array+open-paren", 0); (Method, "close-paren", "into_iter+open-paren", 0); (Method,
       "close-paren", "flatten+open-paren", 0); (Method, "close-paren", "flat_map+open-paren", 0); (Method,
       "close-bracket", "as_array+open-paren", 0); (Method, "close-paren", "into_iter+open-paren", 0); (Method,
       "close-paren", "flatten+open-paren", 0); (Method, "close-paren", "filter+open-paren", 0); (Method,
       "close-bracket", "as_str+open-paren", 0); (Method, "close-paren", "flat_map+open-paren", 0); (Method,
       "close-bracket", "into_iter+open-paren", 1); (Method, "close-paren", "find_map+open-paren", 1); (Method,
       "close-bracket", "as_array+open-paren", 1); (Method, "close-paren", "into_iter+open-paren", 1); (Method,
       "close-paren", "flatten+open-paren", 1); (Method, "close-paren", "any+open-paren", 0); (Method, "close-bracket",
       "as_array+open-paren", 1); (Method, "close-paren", "map+open-paren", 1); (Method, "close-paren",
       "unwrap_or_default+open-paren", 1); (Method, "actual_attributes", "len+open-paren", 1); (Method, "attributes",
       "len+open-paren", 1); (Method, "attributes", "iter+open-paren", 1); (Method, "close-paren", "all+open-paren",
       1); (Method, "actual_attributes", "iter+open-paren", 2); (Method, "close-paren", "any+open-paren", 2); (Method,
       "close-bracket", "as_str+open-paren", 3); (Method, "close-bracket", "as_str+open-paren", 3); (Method,
       "close-bracket", "as_i64+open-paren", 1); (Method, "close-paren", "or_else+open-paren", 1); (Method,
       "close-bracket", "as_str+open-paren", 1); (Method, "try", "parse+open-paren", 1); (Method, "close-paren",
       "ok+open-paren", 1); (Method, "value", "is_none_or+open-paren", 1)];

    (* cli/tests/features.rs *)
    hdot "cli/tests/features.rs" "codex_command" 22 false
      [(Method, "cmd", "env+open-paren", 0)];

    (* cli/tests/login.rs *)
    hdot "cli/tests/login.rs" "codex_command" 33 false
      [(Method, "cmd", "env+open-paren", 0)];
    hdot "cli/tests/login.rs" "workload_identity_command" 39 false
      [(Method, "command", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0)];
    hdot "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Method, "codex_home", "join+open-paren", 0)];
    hdot "cli/tests/login.rs" "read_auth_json" 59 false
      [(Method, "codex_home", "join+open-paren", 0)];

    (* cli/tests/marketplace_add.rs *)
    hdot "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [(Method, "cmd", "env+open-paren", 0)];
    hdot "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [(Method, "source", "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Method, "source",
       "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Method, "source", "join+open-paren", 0)];

    (* cli/tests/marketplace_remove.rs *)
    hdot "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [(Method, "cmd", "env+open-paren", 0)];
    hdot "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [];
    hdot "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [(Method, "close-paren", "join+open-paren", 0); (Method, "root", "join+open-paren", 0); (Method, "root",
       "join+open-paren", 0); (Method, "root", "join+open-paren", 0)];

    (* cli/tests/marketplace_upgrade.rs *)
    hdot "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [(Method, "cmd", "env+open-paren", 0)];

    (* cli/tests/mcp_add_remove.rs *)
    hdot "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [(Method, "cmd", "env+open-paren", 0)];

    (* cli/tests/mcp_list.rs *)
    hdot "cli/tests/mcp_list.rs" "codex_command" 32 false
      [(Method, "cmd", "env+open-paren", 0)];
    hdot "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Await, "close-paren", "await+question", 0); (Method, "servers", "insert+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "close-paren", "replace_mcp_servers+open-paren", 0); (Method,
       "close-paren", "apply_blocking+open-paren", 0)];

    (* cli/tests/mcp_login.rs *)
    hdot "cli/tests/mcp_login.rs" "new" 41 true
      [(Await, "close-paren", "await+body-end", 0)];
    hdot "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Await, "close-paren", "await+semi", 0); (Method, "server", "uri+open-paren", 0); (Method, "client_secret",
       "map+open-paren", 0); (Method, "close-paren", "unwrap_or_default+open-paren", 0); (Method, "scopes",
       "is_empty+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren",
       0); (Method, "fixture", "mount_oauth+open-paren", 0); (Await, "close-paren", "await+semi", 0)];
    hdot "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "respond_with+open-paren", 0); (Method,
       "close-paren", "set_body_json+open-paren", 0); (Field, "self", "issuer+comma", 1); (Field, "self", "server+dot",
       1); (Method, "server", "uri+open-paren", 1); (Field, "self", "server+dot", 1); (Method, "server",
       "uri+open-paren", 1); (Method, "client_secret", "is_some+open-paren", 1); (Method, "close-paren",
       "mount+open-paren", 0); (Field, "self", "server+close-paren", 0); (Await, "close-paren", "await+semi", 0);
       (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Field, "request",
       "body+close-paren", 1); (Method, "close-paren", "into_owned+open-paren", 1); (Method, "close-paren",
       "collect+open-paren", 1); (Method, "body", "get+open-paren", 1); (Method, "close-paren", "map+open-paren", 1);
       (Method, "close-paren", "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren", 0);
       (Method, "close-paren", "mount+open-paren", 0); (Field, "self", "server+close-paren", 0); (Await, "close-paren",
       "await+semi", 0)];
    hdot "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Field, "self", "server+dot", 0); (Method, "server", "uri+open-paren", 0); (Method, "challenge",
       "push_str+open-paren", 1); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "close-paren", "insert_header+open-paren", 0); (Method, "close-paren",
       "mount+open-paren", 0); (Field, "self", "server+close-paren", 0); (Await, "close-paren", "await+semi", 0);
       (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "respond_with+open-paren", 0); (Method,
       "close-paren", "set_body_json+open-paren", 0); (Field, "self", "issuer+comma", 1); (Field, "self",
       "issuer+close-bracket", 1); (Method, "close-paren", "mount+open-paren", 0); (Field, "self",
       "server+close-paren", 0); (Await, "close-paren", "await+semi", 0)];
    hdot "cli/tests/mcp_login.rs" "start" 136 true
      [(Method, "close-paren", "kill_on_drop+open-paren", 0); (Method, "close-paren", "current_dir+open-paren", 0);
       (Field, "self", "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Field, "self", "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "close-paren", "stdin+open-paren", 0); (Method, "close-paren",
       "stdout+open-paren", 0); (Method, "close-paren", "stderr+open-paren", 0); (Method, "close-paren",
       "spawn+open-paren", 0); (Field, "child", "stdout+dot", 0); (Method, "stdout", "take+open-paren", 0); (Method,
       "close-paren", "context+open-paren", 0); (Await, "close-paren", "await+open-brace", 0); (Field, "child",
       "stderr+dot", 2); (Method, "stderr", "take+open-paren", 2); (Method, "stderr_pipe", "take+open-paren", 3);
       (Method, "close-paren", "read_to_string+open-paren", 3); (Await, "close-paren", "await+semi", 3); (Method,
       "error", "context+open-paren", 2)];
    hdot "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Method, "stdout", "read_line+open-paren", 2); (Await, "close-paren", "await+question", 2); (Method,
       "transcript", "push_str+open-paren", 2); (Method, "line", "starts_with+open-paren", 2); (Method, "line",
       "trim+open-paren", 3); (Await, "close-paren", "await+dot", 0); (Method, "await", "context+open-paren", 0)];
    hdot "cli/tests/mcp_login.rs" "callback" 201 false
      [(Field, "self", "authorization_url+dot", 0); (Method, "authorization_url", "query_pairs+open-paren", 0);
       (Method, "close-paren", "into_owned+open-paren", 0); (Method, "close-paren", "collect+open-paren", 0); (Method,
       "callback", "query_pairs_mut+open-paren", 0); (Method, "close-paren", "append_pair+open-paren", 0); (Method,
       "close-paren", "append_pair+open-paren", 0); (Method, "close-paren", "append_pair+open-paren", 0)];
    hdot "cli/tests/mcp_login.rs" "finish" 212 true
      [(Field, "self", "child+dot", 1); (Method, "child", "wait_with_output+open-paren", 1); (Field, "self",
       "stdout+dot", 1); (Method, "stdout", "read_to_string+open-paren", 1); (Field, "self", "transcript+close-paren",
       1); (Await, "close-paren", "await+dot", 0); (Method, "await", "context+open-paren", 0); (Field, "output",
       "stdout+equals", 0); (Field, "self", "transcript+dot", 0); (Method, "transcript", "into_bytes+open-paren", 0)];
    hdot "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Method, "fixture", "start+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field, "login",
       "authorization_url+dot", 0); (Method, "authorization_url", "to_string+open-paren", 0); (Field, "login",
       "authorization_url+dot", 0); (Method, "authorization_url", "query_pairs+open-paren", 0); (Method, "close-paren",
       "into_owned+open-paren", 0); (Method, "close-paren", "collect+open-paren", 0); (Method, "params",
       "get+open-paren", 0); (Method, "close-paren", "map+open-paren", 0); (Method, "login", "callback+open-paren", 0);
       (Field, "fixture", "issuer+close-paren", 0); (Field, "login", "child+dot", 0); (Field, "child", "stdin+dot", 0);
       (Method, "stdin", "as_mut+open-paren", 0); (Method, "close-paren", "context+open-paren", 0); (Method, "try",
       "write_all+open-paren", 0); (Method, "close-paren", "as_bytes+open-paren", 0); (Await, "close-paren",
       "await+question", 0); (Method, "login", "finish+open-paren", 0); (Await, "close-paren", "await+question", 0);
       (Field, "output", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output",
       "stderr+close-paren", 0); (Field, "output", "stdout+close-paren", 0); (Field, "output", "stderr+close-paren",
       0); (Method, "stdout", "contains+open-paren", 1); (Method, "stderr", "contains+open-paren", 1); (Method,
       "stdout", "replace+open-paren", 1); (Method, "stderr", "contains+open-paren", 0); (Field, "fixture",
       "server+dot", 0); (Method, "server", "received_requests+open-paren", 0); (Await, "close-paren", "await+dot", 0);
       (Method, "await", "context+open-paren", 0); (Method, "requests", "iter+open-paren", 0); (Method, "close-paren",
       "filter+open-paren", 0); (Field, "r", "url+dot", 0); (Method, "url", "path+open-paren", 0); (Method,
       "close-paren", "collect+open-paren", 0); (Method, "tokens", "len+open-paren", 0); (Field, "close-bracket",
       "body+close-paren", 0); (Method, "close-paren", "into_owned+open-paren", 0); (Method, "close-paren",
       "collect+open-paren", 0); (Method, "exchange", "remove+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0); (Range, "number", "inclusive+right:number", 0); (Method, "close-paren",
       "contains+open-paren", 0); (Method, "verifier", "len+open-paren", 0); (Method, "close-bracket",
       "is_empty+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "close-bracket",
       "clone+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Field, "fixture", "issuer+dot", 0);
       (Method, "issuer", "clone+open-paren", 0); (Method, "expected_exchange", "insert+open-paren", 1); (Method,
       "string", "to_string+open-paren", 1); (Method, "client_secret", "to_string+open-paren", 1); (Field, "fixture",
       "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "credentials", "into_values+open-paren", 0); (Method, "close-paren", "collect+turbofish", 0); (Field, "fixture",
       "issuer+comma", 1); (Field, "fixture", "issuer+comma", 1)];

    (* cli/tests/plugin_cli.rs *)
    hdot "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [(Method, "root", "display+open-paren", 0); (Method, "MARKETPLACE_HEADER", "len+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [(Method, "cmd", "env+open-paren", 0); (Method, "cmd", "env+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [(Method, "cmd", "current_dir+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [];
    hdot "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [(Method, "codex_home", "join+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [(Method, "source", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "source",
       "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren",
       0); (Method, "source", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren",
       0)];
    hdot "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [];
    hdot "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [];
    hdot "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "source", "path+open-paren", 0); (Method, "source",
       "path+open-paren", 0); (Method, "close-paren", "to_string_lossy+open-paren", 0); (Method, "close-paren",
       "into_owned+open-paren", 0); (Method, "codex_home", "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "source", "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "source", "path+open-paren", 0); (Method, "source",
       "path+open-paren", 0); (Method, "close-paren", "to_string_lossy+open-paren", 0); (Method, "close-paren",
       "into_owned+open-paren", 0); (Method, "codex_home", "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "source", "path+open-paren", 0); (Method, "close-paren",
       "to_string_lossy+open-paren", 0); (Method, "close-paren", "into_owned+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "source", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "source", "path+open-paren", 0);
       (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "source", "path+open-paren", 0); (Method, "close-paren",
       "to_string_lossy+open-paren", 0); (Method, "close-paren", "into_owned+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "bundled_root",
       "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0); (Method, "cache_home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren",
       0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "runtime_root",
       "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "codex_home", "path+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "custom_root", "display+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Method, "codex_home", "path+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Method, "codex_home", "join+open-paren", 0); (Method, "config", "lines+open-paren", 0); (Method, "line",
       "starts_with+open-paren", 1); (Method, "rewritten", "push+open-paren", 2); (Method, "rewritten",
       "join+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [(Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [(Method, "assert", "failure+open-paren", 0); (Method, "close-paren", "stderr+open-paren", 0); (Method,
       "close-paren", "stderr+open-paren", 0); (Method, "close-paren", "stderr+open-paren", 0); (Method, "source",
       "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method, "close-paren",
       "stderr+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [(Method, "assert", "failure+open-paren", 0); (Method, "close-paren", "stderr+open-paren", 0); (Method,
       "close-paren", "stderr+open-paren", 0); (Method, "close-paren", "stderr+open-paren", 0); (Method, "source",
       "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method, "close-paren",
       "stderr+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Range, "number", "right:number", 0); (Method, "close-paren", "map+open-paren", 0); (Method, "close-paren",
       "collect+turbofish", 0); (Method, "source", "path+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Method, "codex_home", "path+open-paren", 0); (Method, "try", "args+open-paren", 0);
       (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren", "assert+open-paren", 0); (Method,
       "close-paren", "success+open-paren", 0); (Method, "complete", "get_output+open-paren", 0); (Field,
       "close-paren", "stdout+dot", 0); (Method, "stdout", "len+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "env+open-paren",
       0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "current_dir+open-paren", 0); (Method,
       "codex_home", "path+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "close-paren", "stdout+open-paren", 0); (Method, "close-paren",
       "stderr+open-paren", 0); (Method, "close-paren", "spawn+open-paren", 0); (Field, "child", "stdout+dot", 0);
       (Method, "stdout", "take+open-paren", 0); (Method, "close-paren", "context+open-paren", 0); (Method, "stdout",
       "read_exact+open-paren", 0); (Await, "close-paren", "await+question", 0); (Method, "child",
       "wait_with_output+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field, "output", "status+dot",
       0); (Method, "status", "success+open-paren", 0); (Field, "output", "status+comma", 0); (Field, "output",
       "stderr+close-paren", 0); (Field, "output", "stderr+close-paren", 0); (Method, "try", "contains+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Method, "header", "set_size+open-paren", 1); (Method, "contents", "len+open-paren", 1); (Method, "header",
       "set_mode+open-paren", 1); (Method, "header", "set_cksum+open-paren", 1); (Method, "archive",
       "append_data+open-paren", 1); (Method, "contents", "as_bytes+open-paren", 1); (Method, "archive",
       "into_inner+open-paren", 0); (Method, "try", "finish+open-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Await, "close-paren", "await+semi", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "server", "uri+open-paren", 0); (Method, "home", "path+open-paren", 0); (Method,
       "close-paren", "account_id+open-paren", 0); (Method, "close-paren", "chatgpt_account_id+open-paren", 0);
       (Method, "server", "uri+open-paren", 2); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren",
       0); (Method, "close-paren", "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren",
       0); (Method, "plugin", "clone+open-paren", 1); (Method, "close-paren", "mount+open-paren", 0); (Await,
       "close-paren", "await+semi", 0)];
    hdot "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Field, "self", "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method, "try", "join+open-paren", 0);
       (Method, "close-paren", "join+open-paren", 0); (Method, "manifest", "to_string+open-paren", 0); (Field, "self",
       "home+dot", 0); (Method, "home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "manifest",
       "to_string+open-paren", 0); (Method, "source", "join+open-paren", 2); (Method, "close-paren", "join+open-paren",
       2)];
    hdot "cli/tests/plugin_cli.rs" "run" 1295 true
      [(Method, "close-paren", "current_dir+open-paren", 0); (Field, "self", "home+dot", 0); (Method, "home",
       "path+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Field, "self", "home+dot", 0); (Method,
       "home", "path+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Field, "self", "home+dot", 0);
       (Method, "home", "path+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren",
       "output+open-paren", 0); (Await, "close-paren", "await+question", 0)];
    hdot "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Method, "self", "run+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field, "output",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output", "stderr+close-paren", 0);
       (Field, "output", "stdout+close-paren", 0)];
    hdot "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [];

    (* cli/tests/queue.rs *)
    hdot "cli/tests/queue.rs" "socket_test_home" 31 false
      [];
    hdot "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Await, "close-paren", "await+question", 0); (Method, "websocket", "next+open-paren", 0); (Await, "close-paren",
       "await+dot", 0); (Method, "await", "context+open-paren", 0); (Method, "initialize", "to_text+open-paren", 0);
       (Method, "websocket", "send+open-paren", 0); (Method, "initialized_response", "to_string+open-paren", 0);
       (Method, "close-paren", "into+open-paren", 0); (Await, "close-paren", "await+question", 0); (Method,
       "websocket", "next+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await",
       "context+open-paren", 0); (Method, "initialized", "to_text+open-paren", 0); (Method, "websocket",
       "next+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await", "context+open-paren", 0);
       (Method, "request", "to_text+open-paren", 0); (Method, "websocket", "send+open-paren", 0); (Method, "result",
       "to_string+open-paren", 0); (Method, "close-paren", "into+open-paren", 0); (Await, "close-paren",
       "await+question", 0); (Method, "websocket", "next+open-paren", 2); (Await, "close-paren", "await+dot", 2);
       (Method, "await", "context+open-paren", 2); (Method, "rpc", "to_text+open-paren", 2); (Method, "close-bracket",
       "clone+open-paren", 2); (Method, "websocket", "send+open-paren", 2); (Method, "reply", "to_string+open-paren",
       2); (Method, "close-paren", "into+open-paren", 2); (Await, "close-paren", "await+question", 2)];
    hdot "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Await,
       "close-paren", "await+question", 0); (Method, "listener", "local_addr+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0); (Method, "close-paren", "to_path_buf+open-paren", 0); (Method, "listener",
       "accept+open-paren", 1); (Await, "close-paren", "await+question", 1); (Method, "server_home",
       "as_path+open-paren", 1); (Await, "close-paren", "await+close-brace", 1); (Method, "endpoint",
       "as_str+open-paren", 1); (Method, "endpoint", "as_str+open-paren", 1); (Method, "close-paren", "env+open-paren",
       0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "resume",
       "then_some+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren",
       "output+open-paren", 0); (Await, "close-paren", "await+question", 0); (Await, "close-paren", "await+dot", 0);
       (Method, "await", "with_context+open-paren", 0); (Field, "output", "stderr+close-paren", 0); (Method,
       "close-paren", "into_owned+open-paren", 0)];
    hdot "cli/tests/queue.rs" "wait_for_socket" 273 true
      [(Method, "socket_path", "try_exists+open-paren", 1); (Await, "close-paren", "await+semi", 2); (Await,
       "close-paren", "await+question", 0)];
    hdot "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "try_into+open-paren", 0); (Method,
       "codex_home", "path+open-paren", 0); (Method, "socket_path", "as_path+open-paren", 0); (Method, "close-paren",
       "parent+open-paren", 0); (Method, "close-paren", "context+open-paren", 0); (Method, "socket_path",
       "as_path+open-paren", 0); (Method, "listener", "accept+open-paren", 1); (Await, "close-paren",
       "await+open-brace", 1); (Method, "command", "env_remove+open-paren", 1); (Method, "command", "env+open-paren",
       0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method,
       "codex_home", "path+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Await, "close-paren", "await+question",
       0); (Method, "server", "abort+open-paren", 0); (Field, "output", "status+dot", 0); (Method, "status",
       "success+open-paren", 0); (Field, "output", "stderr+close-paren", 0); (Method, "try", "contains+open-paren", 0);
       (Method, "sqlite", "state_db_path+open-paren", 0); (Method, "close-paren", "exists+open-paren", 0)];

    (* cli/tests/rollout_trace.rs *)
    hdot "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Method, "close-paren", "env+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method,
       "close-paren", "arg+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Await, "close-paren",
       "await+question", 0); (Field, "reduced", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field,
       "reduced", "stderr+close-paren", 0); (Method, "bundle", "join+open-paren", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hdot "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Method, "cmd", "arg+open-paren", 1); (Method, "close-paren", "arg+open-paren", 1); (Await, "close-paren",
       "await+question", 0); (Field, "output", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field,
       "output", "stdout+close-paren", 1); (Method, "try", "starts_with+open-paren", 1)];
    hdot "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Await, "close-paren", "await+semi", 0); (Method, "server", "uri+open-paren", 0); (Method, "codex_home",
       "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "codex_home", "path+open-paren",
       0); (Method, "codex_home", "path+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method,
       "string", "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method,
       "chatgpt_base_url", "clone+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field,
       "bootstrap_config", "config_toml+dot", 0); (Field, "config_toml", "cli_auth_credentials_store+not-eq", 0);
       (Field, "bootstrap_config", "config_toml+dot", 0); (Field, "config_toml", "chatgpt_base_url+dot", 0); (Method,
       "chatgpt_base_url", "as_deref+open-paren", 0); (Method, "chatgpt_base_url", "as_str+open-paren", 0); (Method,
       "codex_home", "path+open-paren", 0); (Method, "close-paren", "account_id+open-paren", 0); (Method,
       "close-paren", "chatgpt_account_id+open-paren", 0); (Method, "close-paren", "chatgpt_user_id+open-paren", 0);
       (Method, "close-paren", "plan_type+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method,
       "close-paren", "and+open-paren", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren", 0); (Method, "close-paren",
       "expect+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Await, "close-paren", "await+semi",
       0); (Method, "cli", "current_dir+open-paren", 0); (Method, "codex_home", "path+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "codex_home", "path+open-paren", 0); (Method, "close-paren",
       "env+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren",
       "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method, "close-paren",
       "env_remove+open-paren", 0); (Method, "close-paren", "env_remove+open-paren", 0); (Method, "close-paren",
       "env_remove+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "chatgpt_base_url_override", "as_str+open-paren", 0); (Method, "close-paren",
       "arg+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method, "close-paren", "arg+open-paren",
       0); (Method, "cli", "output+open-paren", 0); (Method, "server", "received_requests+open-paren", 0); (Await,
       "close-paren", "await+dot", 0); (Method, "await", "context+open-paren", 0); (Method, "try",
       "into_iter+open-paren", 0); (Method, "close-paren", "map+open-paren", 0); (Field, "request", "url+dot", 0);
       (Method, "url", "path+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method,
       "close-paren", "collect+open-paren", 0); (Field, "output", "stderr+close-paren", 0); (Field, "output",
       "status+dot", 0); (Method, "status", "code+open-paren", 0); (Method, "stderr", "contains+open-paren", 0);
       (Method, "stderr", "contains+open-paren", 0); (Field, "output", "status+dot", 0); (Method, "status",
       "success+open-paren", 0); (Field, "output", "status+dot", 0); (Method, "status", "code+open-paren", 0); (Field,
       "output", "stdout+close-paren", 0); (Method, "server", "verify+open-paren", 0); (Await, "close-paren",
       "await+semi", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hdot "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Method, "stderr", "contains+open-paren", 0); (Method, "stderr", "contains+open-paren", 0); (Method, "stderr",
       "contains+open-paren", 0); (Method, "close-paren", "args+open-paren", 1); (Method, "close-paren",
       "output+open-paren", 1); (Field, "control", "stderr+close-paren", 1); (Method, "close-paren",
       "contains+open-paren", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hdot "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Rest, "comma", "right:close-brace", 1); (Await, "close-paren", "await+question", 0); (Method, "stdout_rx",
       "recv+open-paren", 1); (Await, "close-paren", "await+open-brace", 1); (Method, "output",
       "extend_from_slice+open-paren", 2); (Method, "close-paren", "contains+open-paren", 2); (Method, "session",
       "writer_sender+open-paren", 3); (Method, "close-paren", "send+open-paren", 3); (Method, "string",
       "to_vec+open-paren", 3); (Await, "close-paren", "await+question", 3); (Await, "exit_rx", "await+question", 1);
       (Await, "close-paren", "await+dot", 0); (Method, "await", "context+open-paren", 0); (Method, "output",
       "contains+open-paren", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hdot "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Method, "close-paren", "args+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Field, "probe",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "probe", "stderr+close-paren", 0);
       (Method, "close-paren", "contains+open-paren", 0); (Field, "probe", "status+dot", 0); (Method, "status",
       "success+open-paren", 0)];
    hdot "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Method, "home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "output+open-paren", 0); (Field, "probe", "stderr+close-paren", 0); (Field, "probe",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Method, "stderr", "contains+open-paren", 0);
       (Method, "stderr", "contains+open-paren", 0); (Field, "probe", "status+dot", 0); (Method, "status",
       "success+open-paren", 0)];
    hdot "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Method, "home", "path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method, "close-paren",
       "arg+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "home", "path+open-paren", 0);
       (Method, "close-paren", "stdin+open-paren", 0); (Method, "close-paren", "stdout+open-paren", 0); (Method,
       "close-paren", "stderr+open-paren", 0); (Method, "close-paren", "kill_on_drop+open-paren", 0); (Method,
       "close-paren", "spawn+open-paren", 0)];
    hdot "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Field, "child", "stdin+dot", 0); (Method, "stdin", "take+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0); (Field, "child", "stdout+dot", 0); (Method, "stdout", "take+open-paren", 0); (Method,
       "close-paren", "context+open-paren", 0); (Method, "close-paren", "lines+open-paren", 0); (Await, "close-paren",
       "await+question", 0)];
    hdot "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Method, "output", "next_line+open-paren", 0); (Await, "close-paren", "await+question", 0); (Method, "try",
       "context+open-paren", 0)];
    hdot "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [(Method, "child", "wait+open-paren", 0); (Await, "close-paren", "await+question", 0); (Method, "try",
       "success+open-paren", 0)];

    (* cli/tests/update.rs *)
    hdot "cli/tests/update.rs" "codex_command" 6 false
      [(Method, "cmd", "env+open-paren", 0)];

    (* cli/tests/worktree.rs *)
    hdot "cli/tests/worktree.rs" "git" 20 false
      [(Method, "close-paren", "current_dir+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Field, "output",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output", "stderr+close-paren", 0);
       (Field, "output", "stdout+close-paren", 0); (Method, "try", "trim+open-paren", 0); (Method, "close-paren",
       "to_owned+open-paren", 0)];
    hdot "cli/tests/worktree.rs" "feed" 44 false
      [(Tuple, "self", "0+dot", 1); (Method, "number", "push+open-paren", 1); (Tuple, "self", "0+eq-eq", 1); (Method,
       "replies", "extend_from_slice+open-paren", 2); (Tuple, "self", "0+dot", 2); (Method, "number",
       "clear+open-paren", 2); (Tuple, "self", "0+eq-eq", 1); (Method, "replies", "extend_from_slice+open-paren", 2);
       (Tuple, "self", "0+dot", 2); (Method, "number", "clear+open-paren", 2); (Method, "string",
       "starts_with+open-paren", 2); (Tuple, "self", "0+close-paren", 2); (Method, "string", "starts_with+open-paren",
       2); (Tuple, "self", "0+close-paren", 2); (Tuple, "self", "0+dot", 3); (Method, "number", "remove+open-paren", 3)];
    hdot "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Method, "program", "as_os_str+open-paren", 0); (Await, "close-paren", "await+question", 0); (Field, "spawned",
       "stdout_rx+semi", 0); (Field, "spawned", "exit_rx+semi", 0); (Method, "output", "contains+open-paren", 3);
       (Method, "stdout", "recv+open-paren", 3); (Method, "output", "contains+open-paren", 5); (Await, "exit",
       "await+question", 5); (Method, "output", "push_str+open-paren", 4); (Method, "queries", "feed+open-paren", 4);
       (Method, "replies", "is_empty+open-paren", 4); (Field, "spawned", "session+dot", 5); (Method, "session",
       "writer_sender+open-paren", 5); (Method, "close-paren", "send+open-paren", 5); (Await, "close-paren",
       "await+question", 5); (Await, "close-paren", "await+semi", 0); (Method, "result", "is_err+open-paren", 1);
       (Method, "expected", "chars+open-paren", 1); (Method, "close-paren", "take+open-paren", 1); (Method,
       "close-paren", "collect+turbofish", 1); (Method, "output", "chars+open-paren", 1); (Method, "close-paren",
       "take+open-paren", 1); (Method, "close-paren", "collect+turbofish", 1); (Method, "result", "is_err+open-paren",
       0); (Field, "spawned", "session+dot", 1); (Method, "session", "terminate+open-paren", 1); (Method, "result",
       "with_context+open-paren", 0)];
    hdot "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Method, "close-paren", "tempdir_in+open-paren", 0); (Method, "root", "path+open-paren", 0); (Method, "try",
       "canonicalize+open-paren", 0); (Method, "try", "into_path_buf+open-paren", 0); (Method, "root",
       "join+open-paren", 0); (Method, "root", "join+open-paren", 0); (Method, "root", "join+open-paren", 0); (Method,
       "launcher", "join+open-paren", 0); (Method, "launcher", "join+open-paren", 0); (Method, "launcher",
       "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Await, "close-paren", "await+semi", 0);
       (Method, "source", "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Method, "home",
       "join+open-paren", 0); (Method, "server", "uri+open-paren", 0); (Method, "server", "uri+open-paren", 0);
       (Method, "source", "join+open-paren", 0); (Method, "source", "join+open-paren", 0); (Method, "close-paren",
       "account_id+open-paren", 0); (Method, "close-paren", "chatgpt_account_id+open-paren", 0); (Method,
       "close-paren", "chatgpt_user_id+open-paren", 0); (Method, "close-paren", "plan_type+open-paren", 0); (Method,
       "close-paren", "env+open-paren", 0); (Method, "close-paren", "arg+open-paren", 0); (Method, "close-paren",
       "output+open-paren", 0); (Field, "try", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Method,
       "close-paren", "collect+open-paren", 0); (Method, "env", "insert+open-paren", 0); (Method, "string",
       "into+open-paren", 0); (Method, "home", "display+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Method, "env", "insert+open-paren", 0); (Method, "string", "into+open-paren", 0);
       (Method, "home", "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method, "env",
       "insert+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string", "into+open-paren", 0);
       (Method, "env", "insert+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string",
       "into+open-paren", 0); (Method, "env", "insert+open-paren", 0); (Method, "string", "into+open-paren", 0);
       (Method, "string", "into+open-paren", 0); (Method, "env", "insert+open-paren", 0); (Method, "string",
       "into+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "env", "insert+open-paren", 0);
       (Method, "string", "into+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "env",
       "insert+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string", "into+open-paren", 0);
       (Method, "env", "remove+open-paren", 1); (Method, "home", "join+open-paren", 1); (Method, "bin",
       "join+open-paren", 1); (Method, "program", "canonicalize+open-paren", 1); (Method, "close-paren",
       "or_else+open-paren", 1); (Method, "home", "join+open-paren", 1); (Method, "home", "join+open-paren", 1);
       (Method, "daemon_stop", "envs+open-paren", 1); (Method, "close-paren", "args+open-paren", 1); (Method, "string",
       "into+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string", "into+open-paren", 0);
       (Method, "string", "into+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string",
       "into+open-paren", 0); (Method, "close-paren", "codex_home+open-paren", 0); (Method, "home", "clone+open-paren",
       0); (Method, "close-paren", "cli_overrides+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method,
       "string", "into+open-paren", 0); (Method, "close-paren", "build+open-paren", 0); (Await, "close-paren",
       "await+question", 0); (Field, "try", "web_search_mode+dot", 0); (Method, "web_search_mode", "value+open-paren",
       0); (Method, "source", "join+open-paren", 2); (Method, "source", "join+open-paren", 2); (Method, "close-paren",
       "respond_with+open-paren", 1); (Method, "metric_tx", "send+open-paren", 2); (Field, "request", "body+dot", 2);
       (Method, "body", "clone+open-paren", 2); (Method, "close-paren", "set_body_json+open-paren", 2); (Method,
       "close-paren", "mount+open-paren", 1); (Await, "close-paren", "await+semi", 1); (Method, "close-paren",
       "and+open-paren", 1); (Method, "close-paren", "respond_with+open-paren", 1); (Method, "close-paren",
       "set_body_json+open-paren", 1); (Method, "close-paren", "mount+open-paren", 1); (Await, "close-paren",
       "await+semi", 1); (Method, "source", "clone+open-paren", 1); (Method, "home", "join+open-paren", 1); (Method,
       "previous", "clone+open-paren", 1); (Method, "close-paren", "and+open-paren", 1); (Method, "close-paren",
       "respond_with+open-paren", 1); (Method, "checkouts", "lines+open-paren", 3); (Method, "close-paren",
       "filter_map+open-paren", 3); (Method, "line", "strip_prefix+open-paren", 3); (Method, "close-paren",
       "find+open-paren", 3); (Method, "close-paren", "starts_with+open-paren", 4); (Method, "observed_previous",
       "contains+open-paren", 4); (Method, "path", "to_string+open-paren", 4); (Method, "close-paren",
       "context+open-paren", 3); (Method, "try", "to_owned+open-paren", 3); (Method, "close-paren", "join+open-paren",
       3); (Field, "request", "body+dot", 3); (Method, "body", "clone+open-paren", 3); (Method, "tx",
       "send+open-paren", 2); (Method, "close-paren", "insert_header+open-paren", 2); (Method, "close-paren",
       "set_body_string+open-paren", 2); (Method, "response", "clone+open-paren", 2); (Method, "close-paren",
       "mount+open-paren", 1); (Await, "close-paren", "await+semi", 1); (Method, "worktree_args", "clone+open-paren",
       1); (Method, "previous", "is_empty+open-paren", 1); (Method, "args", "push+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "previous", "is_empty+open-paren", 1); (Method, "args", "extend+open-paren", 2);
       (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "args",
       "extend+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2);
       (Method, "string", "into+open-paren", 2); (Method, "owner", "clone+open-paren", 3); (Method, "close-paren",
       "context+open-paren", 3); (Method, "string", "to_owned+open-paren", 3); (Method, "args", "extend+open-paren",
       2); (Method, "string", "into+open-paren", 2); (Method, "source", "display+open-paren", 2); (Method,
       "close-paren", "to_string+open-paren", 2); (Method, "args", "extend+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "source", "join+open-paren", 2); (Method, "close-paren", "display+open-paren",
       2); (Method, "close-paren", "to_string+open-paren", 2); (Method, "args", "extend+open-paren", 2); (Method,
       "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren",
       2); (Method, "server", "uri+open-paren", 2); (Method, "args", "push+open-paren", 1); (Method, "prompt",
       "into+open-paren", 1); (Method, "previous", "is_empty+open-paren", 1); (Method, "storage", "path+open-paren",
       3); (Method, "close-paren", "try_into+open-paren", 3); (Method, "sqlite", "state_db_path+open-paren", 3);
       (Method, "sqlite", "goals_db_path+open-paren", 3); (Method, "worktree_args", "clone+open-paren", 3); (Method,
       "fork", "extend+open-paren", 3); (Method, "string", "into+open-paren", 3); (Method, "string", "into+open-paren",
       3); (Method, "env", "clone+open-paren", 3); (Method, "isolated", "insert+open-paren", 3); (Method, "string",
       "into+open-paren", 3); (Method, "storage", "path+open-paren", 3); (Method, "close-paren", "display+open-paren",
       3); (Method, "close-paren", "to_string+open-paren", 3); (Await, "close-paren", "await+question", 3); (Method,
       "output", "contains+open-paren", 3); (Method, "args", "clone+open-paren", 2); (Method, "untrusted_args",
       "extend+open-paren", 2); (Method, "string", "into+open-paren", 2); (Await, "close-paren", "await+question", 2);
       (Method, "home", "join+open-paren", 2); (Method, "close-paren", "exists+open-paren", 2); (Method, "env",
       "clone+open-paren", 1); (Method, "root", "join+open-paren", 1); (Method, "client_home", "as_path+open-paren",
       1); (Method, "close-paren", "try_into+open-paren", 1); (Method, "close-paren", "state_db_path+open-paren", 1);
       (Method, "client_env", "insert+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method,
       "client_home", "display+open-paren", 2); (Method, "close-paren", "to_string+open-paren", 2); (Method, "program",
       "as_os_str+open-paren", 1); (Await, "close-paren", "await+question", 1); (Field, "spawned", "session+semi", 1);
       (Field, "spawned", "stdout_rx+semi", 1); (Method, "rx", "recv+open-paren", 4); (Method, "body",
       "context+open-paren", 5); (Method, "close-bracket", "as_array+open-paren", 5); (Method, "close-paren",
       "is_some_and+open-paren", 5); (Method, "input", "iter+open-paren", 6); (Method, "close-paren", "any+open-paren",
       6); (Method, "close-bracket", "as_array+open-paren", 7); (Method, "close-paren", "is_some_and+open-paren", 7);
       (Method, "content", "iter+open-paren", 8); (Method, "close-paren", "any+open-paren", 8); (Method, "stdout",
       "recv+open-paren", 4); (Method, "bytes", "context+open-paren", 5); (Method, "output", "push_str+open-paren", 5);
       (Method, "output", "contains+open-paren", 5); (Method, "output", "contains+open-paren", 5); (Method, "queries",
       "feed+open-paren", 5); (Method, "replies", "is_empty+open-paren", 5); (Method, "session",
       "writer_sender+open-paren", 6); (Method, "close-paren", "send+open-paren", 6); (Await, "close-paren",
       "await+question", 6); (Await, "close-paren", "await+semi", 1); (Method, "observed", "is_ok_and+open-paren", 2);
       (Method, "result", "is_err+open-paren", 2); (Field, "spawned", "exit_rx+close-paren", 2); (Await, "close-paren",
       "await+question", 2); (Method, "output", "contains+open-paren", 2); (Method, "home", "join+open-paren", 2);
       (Method, "close-paren", "exists+open-paren", 2); (Method, "output", "contains+open-paren", 2); (Method,
       "session", "writer_sender+open-paren", 3); (Method, "close-paren", "send+open-paren", 3); (Method, "string",
       "to_vec+open-paren", 3); (Await, "close-paren", "await+question", 3); (Method, "close-bracket",
       "as_str+open-paren", 3); (Method, "close-paren", "context+open-paren", 3); (Await, "close-paren",
       "await+question", 4); (Method, "try", "as_deref+open-paren", 4); (Method, "stdout", "recv+open-paren", 5);
       (Method, "bytes", "context+open-paren", 6); (Method, "output", "push_str+open-paren", 6); (Method, "queries",
       "feed+open-paren", 6); (Method, "replies", "is_empty+open-paren", 6); (Method, "session",
       "writer_sender+open-paren", 7); (Method, "close-paren", "send+open-paren", 7); (Await, "close-paren",
       "await+question", 7); (Await, "close-paren", "await+dot", 2); (Method, "await", "context+open-paren", 2);
       (Method, "close-paren", "and_then+open-paren", 2); (Method, "session", "writer_sender+open-paren", 2); (Method,
       "close-paren", "send+open-paren", 2); (Method, "string", "to_vec+open-paren", 2); (Await, "close-paren",
       "await+question", 2); (Method, "output", "contains+open-paren", 3); (Method, "stdout", "recv+open-paren", 4);
       (Await, "close-paren", "await+dot", 4); (Method, "await", "context+open-paren", 4); (Method, "output",
       "push_str+open-paren", 4); (Method, "queries", "feed+open-paren", 4); (Method, "replies", "is_empty+open-paren",
       4); (Method, "session", "writer_sender+open-paren", 5); (Method, "close-paren", "send+open-paren", 5); (Await,
       "close-paren", "await+question", 5); (Await, "close-paren", "await+dot", 2); (Method, "await",
       "with_context+open-paren", 2); (Method, "session", "writer_sender+open-paren", 2); (Method, "close-paren",
       "send+open-paren", 2); (Method, "string", "to_vec+open-paren", 2); (Await, "close-paren", "await+question", 2);
       (Method, "session", "resize+open-paren", 4); (Method, "metric_rx", "recv+open-paren", 6); (Method, "body",
       "context+open-paren", 7); (Method, "close-bracket", "as_array+open-paren", 7); (Method, "close-paren",
       "into_iter+open-paren", 7); (Method, "close-paren", "flatten+open-paren", 7); (Method, "close-paren",
       "flat_map+open-paren", 7); (Method, "close-bracket", "as_array+open-paren", 7); (Method, "close-paren",
       "into_iter+open-paren", 7); (Method, "close-paren", "flatten+open-paren", 7); (Method, "close-paren",
       "flat_map+open-paren", 7); (Method, "close-bracket", "as_array+open-paren", 7); (Method, "close-paren",
       "into_iter+open-paren", 7); (Method, "close-paren", "flatten+open-paren", 7); (Method, "close-paren",
       "filter+open-paren", 7); (Method, "close-paren", "flat_map+open-paren", 7); (Method, "close-bracket",
       "as_array+open-paren", 7); (Method, "close-paren", "into_iter+open-paren", 7); (Method, "close-paren",
       "flatten+open-paren", 7); (Method, "close-paren", "any+open-paren", 7); (Method, "close-bracket",
       "as_array+open-paren", 7); (Method, "close-paren", "into_iter+open-paren", 7); (Method, "close-paren",
       "flatten+open-paren", 7); (Method, "close-paren", "any+open-paren", 7); (Method, "stdout", "recv+open-paren",
       6); (Method, "bytes", "context+open-paren", 7); (Method, "output", "push_str+open-paren", 7); (Method,
       "queries", "feed+open-paren", 7); (Method, "replies", "is_empty+open-paren", 7); (Method, "session",
       "writer_sender+open-paren", 8); (Method, "close-paren", "send+open-paren", 8); (Await, "close-paren",
       "await+question", 8); (Await, "close-paren", "await+dot", 3); (Method, "await", "with_context+open-paren", 3);
       (Method, "started", "elapsed+open-paren", 4); (Method, "observed", "as_ref+open-paren", 1); (Method,
       "close-paren", "map+open-paren", 1); (Method, "result", "as_ref+open-paren", 1); (Method, "close-paren",
       "map+open-paren", 1); (Method, "output", "contains+open-paren", 1); (Method, "renamed", "is_err+open-paren", 1);
       (Method, "output", "chars+open-paren", 2); (Method, "close-paren", "take+open-paren", 2); (Method,
       "close-paren", "collect+turbofish", 2); (Method, "renamed", "is_ok+open-paren", 1); (Method, "session",
       "writer_sender+open-paren", 4); (Method, "close-paren", "send+open-paren", 4); (Method, "input",
       "as_bytes+open-paren", 4); (Method, "close-paren", "to_vec+open-paren", 4); (Await, "close-paren",
       "await+question", 4); (Method, "output", "contains+open-paren", 5); (Method, "stdout", "recv+open-paren", 6);
       (Await, "close-paren", "await+dot", 6); (Method, "await", "context+open-paren", 6); (Method, "output",
       "push_str+open-paren", 6); (Await, "close-paren", "await+dot", 4); (Method, "await", "with_context+open-paren",
       4); (Method, "session", "writer_sender+open-paren", 3); (Method, "close-paren", "send+open-paren", 3); (Method,
       "string", "to_vec+open-paren", 3); (Await, "close-paren", "await+question", 3); (Method, "session",
       "terminate+open-paren", 2); (Field, "spawned", "exit_rx+close-paren", 1); (Await, "close-paren", "await+dot",
       1); (Method, "await", "context+open-paren", 1); (Method, "stdout", "recv+open-paren", 2); (Await, "close-paren",
       "await+open-brace", 2); (Method, "output", "push_str+open-paren", 3); (Await, "close-paren", "await+semi", 1);
       (Method, "output", "contains+open-paren", 1); (Method, "output", "contains+open-paren", 1); (Method, "server",
       "received_requests+open-paren", 1); (Await, "close-paren", "await+dot", 1); (Method, "await",
       "context+open-paren", 1); (Method, "try", "into_iter+open-paren", 1); (Method, "close-paren",
       "filter+open-paren", 1); (Field, "request", "url+dot", 1); (Method, "url", "path+open-paren", 1); (Method,
       "close-paren", "map+open-paren", 1); (Field, "request", "body+close-paren", 1); (Method, "close-paren",
       "collect+turbofish", 1); (Method, "metrics", "iter+open-paren", 2); (Method, "close-paren",
       "flat_map+open-paren", 2); (Method, "close-bracket", "as_array+open-paren", 2); (Method, "close-paren",
       "into_iter+open-paren", 2); (Method, "close-paren", "flatten+open-paren", 2); (Method, "close-paren",
       "flat_map+open-paren", 2); (Method, "close-bracket", "as_array+open-paren", 2); (Method, "close-paren",
       "into_iter+open-paren", 2); (Method, "close-paren", "flatten+open-paren", 2); (Method, "close-paren",
       "flat_map+open-paren", 2); (Method, "close-bracket", "as_array+open-paren", 2); (Method, "close-paren",
       "into_iter+open-paren", 2); (Method, "close-paren", "flatten+open-paren", 2); (Method, "close-paren",
       "collect+turbofish", 2); (Method, "exported", "iter+open-paren", 3); (Method, "close-paren", "find+open-paren",
       3); (Method, "close-paren", "context+open-paren", 3); (Method, "exported", "iter+open-paren", 2); (Method,
       "close-paren", "filter+open-paren", 2); (Method, "close-paren", "flat_map+open-paren", 2); (Method,
       "close-bracket", "as_array+open-paren", 2); (Method, "close-paren", "into_iter+open-paren", 2); (Method,
       "close-paren", "flatten+open-paren", 2); (Method, "close-paren", "next+open-paren", 2); (Method, "close-paren",
       "context+open-paren", 2); (Method, "close-bracket", "as_array+open-paren", 2); (Method, "close-paren",
       "context+open-paren", 2); (Method, "try", "iter+open-paren", 2); (Method, "close-paren", "map+open-paren", 2);
       (Method, "close-bracket", "as_str+open-paren", 3); (Method, "close-paren", "context+open-paren", 3); (Method,
       "close-bracket", "as_str+open-paren", 3); (Method, "close-paren", "context+open-paren", 3); (Method,
       "close-paren", "collect+turbofish", 2); (Method, "expected_tags", "insert+open-paren", 3); (Method,
       "expected_tags", "extend+open-paren", 3); (Method, "exported", "iter+open-paren", 2); (Method, "close-paren",
       "filter+open-paren", 2); (Method, "close-paren", "flat_map+open-paren", 2); (Method, "close-bracket",
       "as_array+open-paren", 2); (Method, "close-paren", "into_iter+open-paren", 2); (Method, "close-paren",
       "flatten+open-paren", 2); (Method, "close-paren", "collect+turbofish", 2); (Method, "observations",
       "len+open-paren", 2); (Method, "close-bracket", "as_array+open-paren", 3); (Method, "close-paren",
       "context+open-paren", 3); (Method, "try", "iter+open-paren", 3); (Method, "close-paren", "map+open-paren", 3);
       (Method, "close-bracket", "as_str+open-paren", 4); (Method, "close-paren", "context+open-paren", 4); (Method,
       "close-bracket", "as_str+open-paren", 4); (Method, "close-paren", "context+open-paren", 4); (Method,
       "close-paren", "collect+turbofish", 3); (Method, "expected_tags", "clone+open-paren", 3); (Method, "expected",
       "insert+open-paren", 3); (Method, "expected", "insert+open-paren", 5); (Method, "expected", "insert+open-paren",
       5); (Method, "metrics", "is_empty+open-paren", 2); (Method, "observed", "with_context+open-paren", 1); (Method,
       "output", "chars+open-paren", 2); (Method, "close-paren", "take+open-paren", 2); (Method, "close-paren",
       "collect+turbofish", 2); (Method, "try", "with_context+open-paren", 1); (Method, "output", "chars+open-paren",
       2); (Method, "close-paren", "take+open-paren", 2); (Method, "close-paren", "collect+turbofish", 2); (Method,
       "renamed", "with_context+open-paren", 1); (Method, "output", "chars+open-paren", 2); (Method, "close-paren",
       "take+open-paren", 2); (Method, "close-paren", "collect+turbofish", 2); (Method, "close-bracket",
       "as_str+open-paren", 1); (Method, "close-paren", "context+open-paren", 1); (Method, "try",
       "to_owned+open-paren", 1); (Method, "owner", "as_ref+open-paren", 1); (Method, "close-bracket",
       "as_array+open-paren", 1); (Method, "close-paren", "context+open-paren", 1); (Method, "try", "iter+open-paren",
       1); (Method, "close-paren", "filter_map+open-paren", 1); (Method, "close-bracket", "as_array+open-paren", 1);
       (Method, "close-paren", "flatten+open-paren", 1); (Method, "close-paren", "filter_map+open-paren", 1); (Method,
       "close-bracket", "as_str+open-paren", 1); (Method, "close-paren", "collect+turbofish", 1); (Method,
       "close-paren", "join+open-paren", 1); (Method, "close-paren", "replace+open-paren", 2); (Method, "context",
       "replace+open-paren", 2); (Method, "close-paren", "contains+open-paren", 2); (Method, "context",
       "contains+open-paren", 1); (Method, "context", "contains+open-paren", 1); (Method, "context",
       "contains+open-paren", 2); (Method, "launcher", "join+open-paren", 2); (Method, "close-paren",
       "display+open-paren", 2); (Method, "close-paren", "to_string+open-paren", 2); (Method, "close-bracket",
       "as_array+open-paren", 1); (Method, "close-paren", "context+open-paren", 1); (Method, "try", "iter+open-paren",
       1); (Method, "close-paren", "find+open-paren", 1); (Method, "search", "map+open-paren", 1); (Method,
       "close-bracket", "clone+open-paren", 1); (Method, "context", "contains+open-paren", 1); (Method, "previous",
       "is_empty+open-paren", 1); (Method, "sqlite", "open_read_write_pool+open-paren", 2); (Method, "sqlite",
       "state_db_path+open-paren", 2); (Await, "close-paren", "await+question", 2); (Method, "close-paren",
       "bind+open-paren", 2); (Method, "launcher", "to_string_lossy+open-paren", 2); (Method, "close-paren",
       "as_ref+open-paren", 2); (Method, "close-paren", "bind+open-paren", 2); (Method, "close-paren",
       "execute+open-paren", 2); (Await, "close-paren", "await+question", 2); (Method, "db", "close+open-paren", 2);
       (Await, "close-paren", "await+semi", 2); (Method, "home", "join+open-paren", 2); (Method, "launcher_config",
       "replace+open-paren", 2); (Method, "home", "join+open-paren", 2); (Method, "cache", "exists+open-paren", 2);
       (Method, "server", "received_requests+open-paren", 2); (Await, "close-paren", "await+dot", 2); (Method, "await",
       "context+open-paren", 2); (Method, "try", "len+open-paren", 2); (Method, "close-paren",
       "respond_with+open-paren", 2); (Method, "close-paren", "set_body_json+open-paren", 2); (Method, "close-paren",
       "with_priority+open-paren", 2); (Method, "close-paren", "mount+open-paren", 2); (Await, "close-paren",
       "await+semi", 2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method,
       "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren",
       2); (Method, "next_owner", "clone+open-paren", 2); (Await, "close-paren", "await+question", 2); (Method,
       "server", "received_requests+open-paren", 2); (Await, "close-paren", "await+dot", 2); (Method, "await",
       "context+open-paren", 2); (Method, "try", "iter+open-paren", 2); (Method, "close-paren", "skip+open-paren", 2);
       (Method, "close-paren", "any+open-paren", 2); (Field, "request", "url+dot", 2); (Method, "url",
       "path+open-paren", 2); (Method, "server", "reset+open-paren", 2); (Await, "close-paren", "await+semi", 2);
       (Method, "cache", "exists+open-paren", 2); (Method, "server", "received_requests+open-paren", 2); (Await,
       "close-paren", "await+dot", 2); (Method, "await", "context+open-paren", 2); (Method, "try", "len+open-paren",
       2); (Method, "close-paren", "respond_with+open-paren", 2); (Method, "close-paren", "set_body_json+open-paren",
       2); (Method, "source", "join+open-paren", 5); (Method, "close-paren", "mount+open-paren", 2); (Await,
       "close-paren", "await+semi", 2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren",
       2); (Method, "string", "into+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method, "string",
       "into+open-paren", 2); (Method, "source", "join+open-paren", 2); (Method, "close-paren", "display+open-paren",
       2); (Method, "close-paren", "to_string+open-paren", 2); (Await, "close-paren", "await+question", 2); (Method,
       "server", "received_requests+open-paren", 2); (Await, "close-paren", "await+dot", 2); (Method, "await",
       "context+open-paren", 2); (Method, "requests", "iter+open-paren", 2); (Method, "close-paren", "skip+open-paren",
       2); (Method, "close-paren", "map+open-paren", 2); (Field, "r", "url+dot", 2); (Method, "url", "path+open-paren",
       2); (Method, "close-paren", "collect+turbofish", 2); (Method, "paths", "contains+open-paren", 2); (Method,
       "paths", "contains+open-paren", 2); (Method, "after", "lines+open-paren", 2); (Method, "close-paren",
       "filter_map+open-paren", 2); (Method, "line", "strip_prefix+open-paren", 2); (Method, "close-paren",
       "find+open-paren", 2); (Method, "before", "lines+open-paren", 3); (Method, "close-paren", "any+open-paren", 3);
       (Method, "line", "strip_prefix+open-paren", 3); (Method, "close-paren", "context+open-paren", 2); (Method,
       "output", "contains+open-paren", 2); (Method, "close-paren", "join+open-paren", 2); (Method, "close-paren",
       "exists+open-paren", 2); (Method, "previous", "push+open-paren", 2); (Method, "retained", "to_owned+open-paren",
       2); (Method, "cache", "exists+open-paren", 2); (Method, "previous", "push+open-paren", 1); (Method, "server",
       "reset+open-paren", 1); (Await, "close-paren", "await+semi", 1); (Method, "source", "join+open-paren", 0);
       (Method, "source", "join+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string",
       "into+open-paren", 0); (Method, "string", "into+open-paren", 0); (Method, "string", "into+open-paren", 0);
       (Method, "string", "into+open-paren", 0); (Method, "source", "display+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Await, "close-paren", "await+question", 0); (Method, "after", "lines+open-paren",
       0); (Method, "close-paren", "filter_map+open-paren", 0); (Method, "line", "strip_prefix+open-paren", 0);
       (Method, "close-paren", "find+open-paren", 0); (Method, "before", "lines+open-paren", 1); (Method,
       "close-paren", "any+open-paren", 1); (Method, "line", "strip_prefix+open-paren", 1); (Method, "close-paren",
       "context+open-paren", 0); (Method, "output", "contains+open-paren", 0); (Method, "retained",
       "replace+open-paren", 0); (Method, "output", "contains+open-paren", 0); (Method, "output",
       "contains+open-paren", 0)];
    hdot "cli/tests/worktree.rs" "drop" 279 false
      [(Tuple, "self", "0+dot", 0); (Method, "number", "output+open-paren", 0)];

    (* exec/tests/event_processor_with_json_output.rs *)
    hdot "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [(Method, "id", "to_string+open-paren", 2); (Method, "string", "to_string+open-paren", 3)];
    hdot "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [(Method, "processor", "collect_thread_events+open-paren", 0); (Method, "string", "to_string+open-paren", 0);
       (Method, "string", "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 1); (Method, "string",
       "to_string+open-paren", 1); (Method, "processor", "collect_thread_events+open-paren", 0); (Method, "string",
       "to_string+open-paren", 1); (Method, "string", "to_string+open-paren", 2); (Method, "processor",
       "final_message+open-paren", 0)];

    (* exec/tests/suite/approval_policy.rs *)
    hdot "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Method, "test", "home_path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Await,
       "close-paren", "await+semi", 0); (Await, "close-paren", "await+semi", 0); (Method, "test",
       "cmd_with_server+open-paren", 0); (Method, "cmd", "arg+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "close-paren", "arg+open-paren", 0); (Method, "close-paren",
       "output+open-paren", 0); (Field, "output", "status+dot", 0); (Method, "status", "success+open-paren", 0);
       (Field, "output", "stderr+close-paren", 0)];
    hdot "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [(Await, "close-paren", "await+question", 0)];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hdot "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Field, "request", "body+close-paren", 0); (Method, "close-paren", "is_ok_and+open-paren", 0); (Method, "body",
       "contains+open-paren", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hdot "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Field, "output", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output",
       "stderr+close-paren", 0); (Field, "output", "stdout+close-paren", 0); (Method, "try", "lines+open-paren", 0);
       (Method, "close-paren", "filter_map+open-paren", 0); (Method, "close-paren", "ok+open-paren", 0); (Method,
       "close-paren", "find+open-paren", 0); (Method, "close-paren", "and_then+open-paren", 0); (Method,
       "close-bracket", "as_str+open-paren", 0); (Method, "close-paren", "map+open-paren", 0); (Method, "close-paren",
       "context+open-paren", 0)];
    hdot "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Await, "close-paren", "await+semi", 0); (Method, "test", "home_path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "test", "home_path+open-paren", 0); (Method, "close-paren", "join+open-paren",
       0); (Method, "test", "home_path+open-paren", 0); (Method, "close-paren", "join+open-paren", 0); (Method,
       "server", "uri+open-paren", 0); (Method, "catalog", "display+open-paren", 0); (Method, "close-paren",
       "and+open-paren", 0); (Method, "close-paren", "respond_with+open-paren", 0); (Method, "close-paren",
       "set_body_json+open-paren", 0); (Method, "close-paren", "mount+open-paren", 0); (Await, "close-paren",
       "await+semi", 0); (Method, "close-paren", "and+open-paren", 0); (Method, "close-paren",
       "respond_with+open-paren", 0); (Method, "close-paren", "set_body_json+open-paren", 0); (Method, "close-paren",
       "mount+open-paren", 0); (Await, "close-paren", "await+semi", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hdot "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [];
    hdot "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [(Method, "home_path", "join+open-paren", 0); (Method, "sessions_dir", "exists+open-paren", 0); (Method,
       "close-paren", "into_iter+open-paren", 0); (Method, "close-paren", "filter_map+open-paren", 0); (Method,
       "close-paren", "filter+open-paren", 0); (Method, "entry", "file_type+open-paren", 0); (Method, "close-paren",
       "is_file+open-paren", 0); (Method, "close-paren", "filter+open-paren", 0); (Method, "entry",
       "file_name+open-paren", 0); (Method, "close-paren", "to_string_lossy+open-paren", 0); (Method, "close-paren",
       "ends_with+open-paren", 0); (Method, "close-paren", "count+open-paren", 0)];

    (* exec/tests/suite/resume.rs *)
    hdot "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [(Method, "entry", "file_type+open-paren", 1); (Method, "close-paren", "is_file+open-paren", 1); (Method,
       "entry", "file_name+open-paren", 1); (Method, "close-paren", "to_string_lossy+open-paren", 1); (Method,
       "close-paren", "ends_with+open-paren", 1); (Method, "entry", "path+open-paren", 1); (Method, "content",
       "lines+open-paren", 1); (Method, "lines", "next+open-paren", 1); (Method, "close-paren", "is_none+open-paren",
       1); (Method, "line", "trim+open-paren", 2); (Method, "close-paren", "is_empty+open-paren", 2); (Method, "item",
       "get+open-paren", 2); (Method, "close-paren", "and_then+open-paren", 2); (Method, "t", "as_str+open-paren", 2);
       (Method, "item", "get+open-paren", 2); (Method, "payload", "get+open-paren", 2); (Method, "close-paren",
       "and_then+open-paren", 2); (Method, "t", "as_str+open-paren", 2); (Method, "payload", "get+open-paren", 2);
       (Method, "close-paren", "map+open-paren", 2); (Method, "close-paren", "unwrap_or_default+open-paren", 2);
       (Method, "close-paren", "contains+open-paren", 2); (Method, "path", "to_path_buf+open-paren", 3)];
    hdot "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [(Method, "close-paren", "unwrap+open-paren", 0); (Method, "content", "lines+open-paren", 0); (Method, "lines",
       "next+open-paren", 0); (Method, "close-paren", "expect+open-paren", 0); (Method, "close-paren",
       "expect+open-paren", 0); (Method, "meta", "get+open-paren", 0); (Method, "close-paren", "and_then+open-paren",
       0); (Method, "p", "get+open-paren", 0); (Method, "close-paren", "and_then+open-paren", 0); (Method, "v",
       "as_str+open-paren", 0); (Method, "close-paren", "unwrap_or_default+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0)];
    hdot "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [(Method, "close-paren", "unwrap_or_default+open-paren", 0); (Method, "content", "lines+open-paren", 0); (Method,
       "line", "trim+open-paren", 1); (Method, "close-paren", "is_empty+open-paren", 1); (Method, "item",
       "get+open-paren", 1); (Method, "close-paren", "and_then+open-paren", 1); (Method, "t", "as_str+open-paren", 1);
       (Method, "item", "get+open-paren", 1); (Method, "payload", "get+open-paren", 1); (Method, "close-paren",
       "and_then+open-paren", 1); (Method, "t", "as_str+open-paren", 1); (Method, "payload", "get+open-paren", 1);
       (Method, "close-paren", "and_then+open-paren", 1); (Method, "r", "as_str+open-paren", 1); (Method, "payload",
       "get+open-paren", 1); (Method, "close-paren", "and_then+open-paren", 1); (Method, "v", "as_array+open-paren",
       1); (Method, "content_items", "iter+open-paren", 1); (Method, "close-paren", "filter+open-paren", 1); (Method,
       "entry", "get+open-paren", 1); (Method, "close-paren", "and_then+open-paren", 1); (Method, "t",
       "as_str+open-paren", 1); (Method, "close-paren", "count+open-paren", 1)];
    hdot "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [];
    hdot "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Range, "number", "right:word:count", 0); (Method, "close-paren", "map+open-paren", 0); (Method, "close-paren",
       "collect+open-paren", 0); (Await, "close-paren", "await+body-end", 0)];

    (* exec/tests/suite/sandbox.rs *)
    hdot "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Method, "close-paren", "map_err+open-paren", 0); (Method, "number", "into+open-paren", 1); (Await,
       "close-paren", "await+dot", 0); (Method, "await", "map_err+open-paren", 0); (Method, "err",
       "to_string+open-paren", 0); (Method, "exec_request", "direct_command+open-paren", 0); (Method, "close-paren",
       "ok_or_else+open-paren", 0); (Field, "command", "program+close-paren", 0); (Field, "command", "arg0+open-brace",
       0); (Method, "child", "arg0+open-paren", 1); (Method, "child", "args+open-paren", 0); (Field, "command",
       "args+close-paren", 0); (Field, "command", "cwd+dot", 0); (Method, "cwd", "to_abs_path+open-paren", 0); (Method,
       "close-paren", "map_err+open-paren", 0); (Method, "err", "to_string+open-paren", 0); (Method, "child",
       "current_dir+open-paren", 0); (Method, "child", "env_clear+open-paren", 0); (Method, "child", "envs+open-paren",
       0); (Field, "command", "env+close-paren", 0); (Method, "child", "stdin+open-paren", 2); (Method, "child",
       "stdout+open-paren", 2); (Method, "close-paren", "stderr+open-paren", 2); (Method, "child", "stdin+open-paren",
       2); (Method, "close-paren", "stdout+open-paren", 2); (Method, "close-paren", "stderr+open-paren", 2); (Method,
       "child", "kill_on_drop+open-paren", 0); (Method, "close-paren", "spawn+open-paren", 0)];
    hdot "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Method, "close-paren", "ok+open-paren", 0); (Method, "command_cwd", "clone+open-paren", 0); (Await,
       "close-paren", "await+open-brace", 0)];
    hdot "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [(Method, "string", "to_string+open-paren", 0); (Method, "command_cwd", "clone+open-paren", 0); (Await,
       "close-paren", "await+semi", 0); (Method, "child", "wait+open-paren", 0); (Await, "close-paren", "await+dot",
       0); (Method, "await", "map+open-paren", 0); (Method, "status", "success+open-paren", 0); (Method, "close-paren",
       "unwrap_or+open-paren", 0)];
    hdot "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Method, "fds", "as_mut_ptr+open-paren", 1); (Method, "msg", "as_ptr+open-paren", 1); (Method, "msg",
       "len+open-paren", 1); (Method, "buf", "as_mut_ptr+open-paren", 1); (Method, "buf", "len+open-paren", 1); (Slice,
       "open-bracket", "right:open-paren", 1); (Slice, "open-bracket", "right:close-bracket", 1); (Method, "msg",
       "len+open-paren", 1); (Method, "sfds", "as_mut_ptr+open-paren", 1); (Method, "msg", "as_ptr+open-paren", 1);
       (Method, "msg", "len+open-paren", 1); (Method, "b2", "as_mut_ptr+open-paren", 1); (Method, "b2",
       "len+open-paren", 1)];
    hdot "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Method, "close-paren", "is_err+open-paren", 0); (Method, "exe", "to_string_lossy+open-paren", 1); (Method,
       "close-paren", "into_owned+open-paren", 1); (Method, "string", "into+open-paren", 1); (Method, "close-paren",
       "any+open-paren", 1); (Method, "cmds", "push+open-paren", 2); (Method, "string", "into+open-paren", 2); (Method,
       "cmds", "push+open-paren", 1); (Method, "test_selector", "into+open-paren", 1); (Method, "close-paren",
       "expect+open-paren", 1); (Method, "command_cwd", "clone+open-paren", 1); (Method, "string", "into+open-paren",
       1); (Method, "string", "into+open-paren", 1); (Await, "close-paren", "await+question", 1); (Method, "child",
       "wait+open-paren", 1); (Await, "close-paren", "await+question", 1); (Await, "close-paren", "await+semi", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hdot "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Method, "close-paren", "expect+open-paren", 0); (Method, "temp_dir", "path+open-paren", 0); (Method,
       "close-paren", "join+open-paren", 0); (Method, "close-paren", "expect+open-paren", 0); (Method, "workspace",
       "canonicalize+open-paren", 0); (Method, "close-paren", "expect+open-paren", 0); (Method, "close-paren",
       "expect+open-paren", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Field, "file_system_policy", "entries+dot", 0); (Method, "entries", "push+open-paren", 0); (Method,
       "workspace", "clone+open-paren", 0); (Method, "close-paren", "into+open-paren", 0); (Field,
       "file_system_policy", "entries+dot", 0); (Method, "entries", "extend+open-paren", 0); (Method,
       "restricted_paths", "into_iter+open-paren", 0); (Method, "close-paren", "map+open-paren", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [];
    hdot "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [(Method, "workspace", "clone+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await",
       "expect+open-paren", 0); (Method, "close-paren", "wait_with_output+open-paren", 0); (Await, "close-paren",
       "await+dot", 0); (Method, "await", "expect+open-paren", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [(Method, "executable", "to_string+open-paren", 0); (Method, "path", "display+open-paren", 0); (Method,
       "close-paren", "to_string+open-paren", 0); (Await, "close-paren", "await+body-end", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [(Await, "close-paren", "await+semi", 0); (Field, "output", "status+dot", 0); (Method, "status",
       "success+open-paren", 0); (Method, "path", "display+open-paren", 0); (Field, "output", "stdout+dot", 0);
       (Method, "stdout", "is_empty+open-paren", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [(Method, "close-paren", "expect+open-paren", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [(Method, "string", "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "script",
       "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "path",
       "display+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Await, "close-paren",
       "await+body-end", 0)];
    hdot "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Method, "target", "as_path+open-paren", 0); (Method, "close-paren", "file_name+open-paren", 0); (Method,
       "close-paren", "expect+open-paren", 0); (Method, "close-paren", "to_string_lossy+open-paren", 0); (Method,
       "workspace", "join+open-paren", 0); (Method, "workspace", "join+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "string", "to_string+open-paren", 0); (Method, "string",
       "to_string+open-paren", 0); (Method, "target", "display+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Method, "ready", "display+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Method, "proceed", "display+open-paren", 0); (Method, "close-paren",
       "to_string+open-paren", 0); (Method, "command", "extend+open-paren", 0); (Method, "workspace",
       "clone+open-paren", 0); (Await, "close-paren", "await+dot", 0); (Method, "await", "expect+open-paren", 0);
       (Method, "ready", "as_path+open-paren", 1); (Method, "close-paren", "exists+open-paren", 1); (Await,
       "close-paren", "await+semi", 2); (Await, "close-paren", "await+dot", 0); (Method, "await", "expect+open-paren",
       0); (Method, "close-paren", "expect+open-paren", 0); (Method, "child", "wait_with_output+open-paren", 0);
       (Await, "close-paren", "await+dot", 0); (Method, "await", "expect+open-paren", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hdot "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [(Method, "test", "cmd_with_server+open-paren", 0); (Method, "cmd", "get_program+open-paren", 0); (Method, "cli",
       "args+open-paren", 0); (Method, "cmd", "get_args+open-paren", 0); (Method, "close-paren", "envs+open-paren", 0);
       (Method, "cmd", "get_envs+open-paren", 0); (Method, "close-paren", "filter_map+open-paren", 0); (Method, "v",
       "map+open-paren", 0); (Method, "close-paren", "env+open-paren", 0); (Method, "close-paren",
       "current_dir+open-paren", 0); (Method, "test", "cwd_path+open-paren", 0); (Method, "close-paren",
       "arg+open-paren", 0); (Method, "close-paren", "stdin+open-paren", 0); (Method, "close-paren",
       "kill_on_drop+open-paren", 0); (Method, "cli", "arg+open-paren", 1); (Method, "close-paren",
       "stdout+open-paren", 1); (Method, "cli", "stderr+open-paren", 1); (Method, "close-paren", "stdout+open-paren",
       1)];
    hdot "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Await, "close-paren", "await+semi", 0); (Method, "test", "cwd_path+open-paren", 0); (Method, "close-paren",
       "join+open-paren", 0); (Method, "close-paren", "arg+open-paren", 0); (Method, "close-paren",
       "status+open-paren", 0); (Method, "try", "success+open-paren", 0); (Method, "close-paren",
       "open_receiver+open-paren", 0); (Method, "string", "repeat+open-paren", 0); (Method, "args",
       "to_string+open-paren", 0); (Await, "close-paren", "await+semi", 0); (Method, "pipe", "command+open-paren", 0);
       (Method, "cli", "args+open-paren", 0); (Method, "cli", "arg+open-paren", 0); (Method, "cli", "arg+open-paren",
       0); (Method, "close-paren", "spawn+open-paren", 0); (Method, "ready", "read_u8+open-paren", 1); (Method, "cli",
       "wait+open-paren", 1); (Field, "cli", "stdout+dot", 1); (Method, "stdout", "as_mut+open-paren", 1); (Method,
       "close-paren", "expect+open-paren", 1); (Field, "cli", "stderr+dot", 1); (Method, "stderr", "as_mut+open-paren",
       1); (Method, "close-paren", "expect+open-paren", 1); (Method, "reader", "read_exact+open-paren", 0); (Await,
       "close-paren", "await+question", 0); (Method, "cli", "id+open-paren", 0); (Method, "close-paren",
       "expect+open-paren", 0); (Method, "close-paren", "to_string+open-paren", 0); (Method, "close-paren",
       "args+open-paren", 0); (Method, "close-paren", "status+open-paren", 0); (Method, "try", "success+open-paren",
       0); (Method, "cli", "wait+open-paren", 0); (Await, "close-paren", "await+question", 0); (Method, "try",
       "code+open-paren", 0); (Method, "ready", "read+open-paren", 0); (Await, "close-paren", "await+question", 0)];

    (* exec/tests/suite/worktree.rs *)
    hdot "exec/tests/suite/worktree.rs" "git" 24 false
      [(Method, "close-paren", "current_dir+open-paren", 0); (Method, "close-paren", "args+open-paren", 0); (Method,
       "close-paren", "args+open-paren", 0); (Method, "close-paren", "output+open-paren", 0); (Field, "output",
       "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output", "stderr+close-paren", 0)];
    hdot "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Field, "output", "status+dot", 0); (Method, "status", "success+open-paren", 0); (Field, "output",
       "stderr+close-paren", 0); (Field, "output", "stdout+close-paren", 0); (Method, "try", "lines+open-paren", 0);
       (Method, "close-paren", "map+open-paren", 0); (Method, "close-paren", "collect+turbofish", 0); (Method,
       "events", "iter+open-paren", 0); (Method, "close-paren", "find+open-paren", 0); (Method, "close-paren",
       "and_then+open-paren", 0); (Method, "close-bracket", "as_str+open-paren", 0); (Method, "close-paren",
       "map+open-paren", 0); (Method, "close-paren", "context+open-paren", 0)];
  ]
let live_helper_dot_case_count =
  List.length live_helper_dot_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hdot_file c.hdot_name c.hdot_line)
       live_helper_dot_cases)

let all_entries =
  List.concat_map (fun c -> c.hdot_entries)
    live_helper_dot_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hdot_entries)
       live_helper_dot_cases)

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

let member_count member =
  List.length
    (List.filter
       (fun (_, _, d, _) ->
         match String.index_opt d '+' with
         | Some i -> String.sub d 0 i = member
         | None -> d = member)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hdot_file = domain then
          List.length c.hdot_entries
        else 0)
    0 live_helper_dot_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hdot_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hdot_entries)
        else 0)
    0 live_helper_dot_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hdot_file = domain)
       live_helper_dot_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hdot_file = domain
         && c.hdot_entries <> [])
       live_helper_dot_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hdot_entries))
         = n)
       live_helper_dot_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hdot_async = async_ then
          List.length c.hdot_entries
        else 0)
    0 live_helper_dot_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hdot_entries))
    0 live_helper_dot_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n) all_entries)

let live_helper_dot_goldens_check () =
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
  let round68_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_path_separator_surface
           in
           key c.hsep_file c.hsep_name c.hsep_line)
         Codex_cli_live_test_helper_path_separator_surface
         .live_helper_path_separator_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-68 rows",
      live_helper_dot_case_count = 141
      && row_keys = registry_keys
      && row_keys = round68_keys );
    ( "row order and async flags agree with round 68, \
       55 async",
      List.length
        (List.filter (fun c -> c.hdot_async)
           live_helper_dot_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_path_separator_surface
             in
             c.hdot_file = d.hsep_file
             && c.hdot_name = d.hsep_name
             && c.hdot_line = d.hsep_line
             && c.hdot_async = d.hsep_async)
           live_helper_dot_cases
           Codex_cli_live_test_helper_path_separator_surface
           .live_helper_path_separator_cases );
    ( "2548 entries in 132 helpers, 9 spelling none",
      List.length all_entries = 2548
      && List.length
           (List.filter
              (fun c -> c.hdot_entries <> [])
              live_helper_dot_cases)
         = 132 );
    ( "async 1845 against sync 703 entries, 55 async \
       and 77 sync helpers carrying",
      entries_of_async true = 1845
      && entries_of_async false = 703
      && List.length
           (List.filter
              (fun c -> c.hdot_async && c.hdot_entries <> [])
              live_helper_dot_cases)
         = 55
      && List.length
           (List.filter
              (fun c ->
                (not c.hdot_async) && c.hdot_entries <> [])
              live_helper_dot_cases)
         = 77 );
    ( "2031 integration, 342 exec, 94 support, 81 \
       doctor entries",
      domain_entries Integration_helper = 2031
      && domain_entries Exec_helper = 342
      && domain_entries Support_helper = 94
      && domain_entries Doctor_helper = 81 );
    ( "95/32/5/9 rows, 89/29/5/9 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 89
      && domain_cases_with_entries Exec_helper = 29
      && domain_cases_with_entries Doctor_helper = 5
      && domain_cases_with_entries Support_helper = 9 );
    ( "39 files define helpers, all 39 carry entries",
      distinct
        (List.map (fun c -> c.hdot_file)
           live_helper_dot_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hdot_file)
              (List.filter
                 (fun c -> c.hdot_entries <> [])
                 live_helper_dot_cases))
         = 39 );
    ( "max 543 entries, worktree fork and daemon \
       startup hold 935 of 2548",
      max_entries = 543
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hdot_name = "worktree_start_and_fork"
                 || c.hdot_name = "daemon_startup"
               then List.length c.hdot_entries
               else 0)
           0 live_helper_dot_cases
         = 935 );
    ( "Method 2141 in 130, Field 198 in 53",
      kind_count Method = 2141
      && kind_cases Method = 130
      && kind_count Field = 198
      && kind_cases Field = 53 );
    ( "Await 191 in 55, Tuple 10 in 3",
      kind_count Await = 191
      && kind_cases Await = 55
      && kind_count Tuple = 10
      && kind_cases Tuple = 3 );
    ( "Range 4, Slice 3, Rest 1 double dots",
      kind_count Range = 4
      && kind_cases Range = 4
      && kind_count Slice = 3
      && kind_cases Slice = 2
      && kind_count Rest = 1
      && kind_cases Rest = 1 );
    ( "subjects close-paren 1061, string 149, output \
       94, home 67, self 56",
      subject_count "close-paren" = 1061
      && subject_count "string" = 149
      && subject_count "output" = 94
      && subject_count "home" = 67
      && subject_count "self" = 56
      && subject_count "await" = 36 );
    ( "members join 192, await 191, path 129, into \
       113, context 79",
      member_count "join" = 192
      && member_count "await" = 191
      && member_count "path" = 129
      && member_count "into" = 113
      && member_count "context" = 79 );
    ( "238 distinct subjects, 302 distinct details",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 238
      && distinct (List.map (fun (_, _, d, _) -> d)
                     all_entries)
         = 302 );
    ( "following forms open-paren 2121, dot 149, \
       question 80, turbofish 20",
      detail_contains_count "+open-paren" = 2121
      && detail_contains_count "+dot" = 149
      && detail_contains_count "+question" = 80
      && detail_contains_count "+turbofish" = 20
      && detail_contains_count "+semi" = 73 );
    ( "one kind in 51 helpers, two in 49, three in \
       29, four in 3, none in 9",
      cases_with_kind_count 1 = 51
      && cases_with_kind_count 2 = 49
      && cases_with_kind_count 3 = 29
      && cases_with_kind_count 4 = 3
      && cases_with_kind_count 0 = 9 );
    ( "doctor method led, no tuple or double dot; \
       tuple integration only",
      domain_kind_count Doctor_helper Method = 69
      && domain_kind_count Doctor_helper Tuple = 0
      && domain_kind_count Doctor_helper Range = 0
      && domain_kind_count Integration_helper Tuple
         = 10
      && domain_kind_count Exec_helper Slice = 2
      && domain_kind_count Support_helper Await = 7 );
    ( "single dots 2540, dot characters 2556 with \
       double dots",
      kind_count Method + kind_count Field
      + kind_count Await + kind_count Tuple
      = 2540
      && List.length all_entries
         + kind_count Range + kind_count Slice
         + kind_count Rest
         = 2556 );
    ( "brace depth 0/1/2/3 as 1364/435/374/135, \
       deepest 8 holds 18",
      depth_count 0 = 1364
      && depth_count 1 = 435
      && depth_count 2 = 374
      && depth_count 3 = 135
      && depth_count 5 = 110
      && depth_count 8 = 18
      && depth_count 9 = 0 );
  ]
