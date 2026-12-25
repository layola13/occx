(* Cli completeness deepening round 45: live-test
   helper-body borrow / reference surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-44 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call and constructor/variant surfaces,
   but no round extracted the borrows the 141 helper
   fns themselves spell -- the &output / &source /
   &bytes argument spine every probe hands to its
   assertions, the &[..] argv slices the scenario
   builders pass, and the &mut line buffers the
   readers fill, each previously counted only outside
   another round's taxonomy (round 40 registered the
   388 single-& spellings outside its value-operator
   taxonomy, round 35 the as_ref borrow methods).
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row -- the nested StopDaemon drop
   signature's &mut self stays in the parent row, as
   round 40 counted it -- closure bodies included,
   attribute spans excluded; the fn census reconciles
   exactly 565 = 424 cases + 141 helpers, the (file,
   name, line) row set and order equal the round-20
   Helper_fn set and the round-44 rows exactly with
   async agreement): 388 entries in 76 helpers, the
   other 65 borrowing nothing in-body.  Async-led:
   40 of 55 async helpers carry entries (296) against
   36 of 86 sync (92).  Domains integration 312
   entries in 50 helpers, exec 36/15, support 21/7,
   doctor 19/4; 28 of the 39 helper files carry
   entries; max 129 in worktree_start_and_fork, then
   daemon_startup 57 -- the two scenario helpers hold
   186 of the 388.  The subject is the operand head
   (identifier, path, array/[] for a slice literal,
   literal for a string literal, whose contents are
   never copied), the detail is form:<operand shape>
   (ident, field:<name> with +call/index chain steps,
   path-call, call, macro, index, deref, array/
   elems:<n>, empty-slice, slice-type, dyn) and
   ctx:<syntactic position> (arg, assign, array-elem,
   field, iterable, closure-tail, receiver,
   for-pattern, type:<closure-param/generic-tuple/
   let-annotation/const>, from the neighbouring
   tokens and the enclosing delimiter), the int is
   the brace depth of the & inside the helper body
   (0 at body top level; struct and json! braces
   count, so it is syntactic nesting, not block
   nesting alone).

   - Shared_borrow 333 in 68 helpers, the argument
     spine: ctx:arg 315, assign 9, array-elem 8, the
     sole closure-tail 1 (|tool| &tool[..]).  Forms:
     plain ident 220 (output 21 of its 22, source 19,
     bytes 17, program 13, codex 11, managed 10, the
     5 borrowed &None placeholders), field chains 70
     (field:stderr 24, field:stdout 8, field:server
     6, field:body 4, 17 carrying a +call step such
     as &home.join(..) and &x.to_string()), path-call
     17 (String::from_utf8_lossy 8, fs::read 3,
     AbsolutePathBuf::from_absolute_path 2), free
     call 7 (every one &configured_local_marketplace
     (..) in plugin_cli), macro 6 (format 3, json 3)
     plus path-macro serde_json::json 2, index forms
     7, deref reborrow &* 2 (the to_string_lossy
     replaces), string literal 2 (contains probes).
     Assign splits let-bind 4, if-let scrutinee 5
     (&model twice, &existing_daemon, &result,
     &observed) and, with the mutable select arm
     below, 10 in all; array-elem is the argv-word
     arrays ([&home, &source, &launcher, ..] and the
     ps/kill &pid words).
   - Slice_borrow 27 in 10 helpers: array literal 21
     (elems:3 nine -- the git argv triples -- elems:6,
     elems:2 and elems:7 three each, elems:1 two,
     elems:5 one) and empty slice &[] 6, two of them
     the sparse_paths struct field, four ctx:arg
     (ChildFds::Inherited(&[]) and friends).  Every
     slice borrow is an argument or a field; none is
     bound, returned or matched on.
   - Mutable_borrow 15 in 12 helpers: ctx:arg 12,
     the &mut queries iterable 1, the tokio select
     status = &mut exit assign 1, and the nested
     drop signature's &mut self receiver 1.  Subjects
     line 2 (read_line buffers), self 2 (receiver and
     &mut self.transcript), array 2 (&mut [0] and
     &mut [0; 8192] read buffers), stdout, stderr,
     prefix, header, cli, output, exit, queries 1
     each.  With the one &mut dyn type below, 16
     &mut spellings in all; no &mut in doctor or
     support.
   - Reference_type 12 in 6 helpers, the only type
     position references spelled in a helper body:
     wiremock::Request 4 (every one a closure
     parameter), str 4 (closure-param 1, const
     MODEL_LABEL 1, generic-tuple 2), [u8] 3
     (generic-tuple 2 -- the VecDeque/Vec<(&str,
     &[u8])> step queues -- let-annotation 1), and
     the sole &mut (dyn AsyncRead + Unpin) reader
     let-annotation.  No lifetime is ever spelled:
     zero &'a forms in any helper body.
   - Reference_pattern 1, the sole pattern borrow:
     for &byte in bytes in feed.  No & in a match
     arm, let, closure parameter pattern or if-let
     pattern anywhere; the if-let forms borrow the
     scrutinee instead (assign above).  Subjects 124
     distinct, 69 singletons, the 9 subjects with
     >= 10 (array 23, output 22, source 19, bytes
     17, self and server 15, program 13, codex 11,
     managed 10) hold 145 of 388; 60 distinct
     details, form:ident/ctx:arg 220 the mode, then
     form:field:stderr/ctx:arg 24.  Ctx: arg 352,
     assign 10, array-elem 8, type 12, field 2,
     iterable/closure-tail/for-pattern/receiver 1
     each.  Depth 0 holds 188 entries, depth >= 4
     holds 47, max depth 9.  Kinds per helper: 61
     one, 11 two, 2 three, 2 four, none five.
     Doctor is shared-only (19 of 19, self/program/
     source led), support 20 shared + 1 slice, exec
     32 shared of 36 (its one reference type is the
     &mut dyn reader), integration holds 11 of the
     12 reference types, the sole pattern and 25 of
     the 27 slice borrows.

   Outside the taxonomy, counted here: && 54, every
   one logical and (no &&value double borrow), &= 0,
   &raw const/mut 0, lifetime &'a 0, and the 196 &
   spellings in the 141 helper signatures themselves
   (104 helpers, &Path/&str parameters and &self/
   &mut self receivers), which are the round-20
   definition surface, not body borrows.  Recheck of
   rounds 35/38/40/44 against this extractor
   (registered, earlier rounds not rewritten): round
   40's 388 single-& spellings reproduce exactly as
   the 388 entries here and its 54 && as the outside
   count, its Deref context:borrow 2 as the 2 &*
   deref forms; the literal round's operand:& 5
   borrowed Nones reproduce as subject None 5, a
   different five from round 44's 42 constructed
   None; round 35's as_ref 7 / as_mut 3 borrow
   methods spell no & and stay its own surface.  The
  漏登记 is the borrow layer itself: 388 borrows,
   slice literals, reference types and the one
   pattern no round registered as a surface, in
   particular the 315 shared argument borrows and
   27 argv slices.  No production deviation found
   this round (test-only surface, no production cli
   code touched).  Goldens cross-check the row set
   against the round-20 Helper_fn registry and the
   round-44 rows (exact set and order equality on
   file/name/line, async agreement), pin every
   aggregate and per-domain split, the subject/
   detail shapes and depths.  Nothing here runs a
   test; live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper borrow data is upstream semantics
   copied 1:1; operand heads, shapes and counts
   only, no string or fixture values). *)

type helper_borrow_kind =
  | Shared_borrow
  | Mutable_borrow
  | Slice_borrow
  | Reference_type
  | Reference_pattern

type helper_borrow_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_borrow_case = {
  hb_file : string;
  hb_name : string;
  hb_line : int;
  hb_async : bool;
  hb_entries :
    (helper_borrow_kind * string * string * int) list;
      (* kind, operand head, form/context detail,
         brace depth, in body order *)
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

let live_helper_borrow_cases =
  [


    (* cli/tests/app_server.rs *)
    hb "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hb "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [(Shared_borrow, "package", "form:field:join+call/ctx:arg", 1);
        (Shared_borrow, "serde_json::json", "form:path-macro/ctx:arg", 0);
        (Shared_borrow, "package", "form:ident/ctx:arg", 1);
        (Shared_borrow, "result", "form:field:stderr/ctx:arg", 0);
        (Shared_borrow, "result", "form:field:stderr/ctx:arg", 0);
        (Shared_borrow, "result", "form:field:stdout/ctx:arg", 0);
        (Shared_borrow, "dedicated", "form:ident/ctx:arg", 1);
        (Shared_borrow, "standalone", "form:ident/ctx:arg", 1);
        (Shared_borrow, "refused", "form:field:stderr/ctx:arg", 1);
        (Shared_borrow, "package", "form:field:join+call/ctx:arg", 1);
        (Shared_borrow, "replaced", "form:field:stderr/ctx:arg", 1);
        (Shared_borrow, "replaced", "form:field:stdout/ctx:arg", 1)];

    (* cli/tests/app_server_daemon/support.rs *)
    hb "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [(Shared_borrow, "codex", "form:ident/ctx:arg", 0);
        (Shared_borrow, "release_name", "form:ident/ctx:arg", 0);
        (Shared_borrow, "codex_source", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "codex_source", "form:ident/ctx:arg", 0);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 0);
        (Shared_borrow, "codex_source", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "release_name", "form:ident/ctx:arg", 0);
        (Shared_borrow, "state", "form:ident/ctx:arg", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [(Shared_borrow, "self", "form:field:codex/ctx:arg", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0);
        (Shared_borrow, "output", "form:field:stdout/ctx:arg", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [(Shared_borrow, "record", "form:ident/ctx:arg", 0)];
    hb "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hb "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hb "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [(Shared_borrow, "pid", "form:field:to_string+call/ctx:array-elem", 1);
        (Shared_borrow, "output", "form:field:stdout/ctx:arg", 1)];

    (* cli/tests/app_server_daemon_windows.rs *)
    hb "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hb "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Shared_borrow, "user_config", "form:ident/ctx:arg", 0);
        (Shared_borrow, "AbsolutePathBuf::from_absolute_path", "form:path-call/ctx:arg", 0)];
    hb "cli/tests/cloud_config.rs" "new" 105 true
      [(Shared_borrow, "fixture", "form:field:mcp_url/ctx:assign", 0);
        (Shared_borrow, "fixture", "form:field:server/ctx:arg", 0)];
    hb "cli/tests/cloud_config.rs" "command" 142 false [];
    hb "cli/tests/cloud_config.rs" "output" 160 true
      [(Shared_borrow, "output", "form:field:stdout/ctx:arg", 0);
        (Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hb "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Reference_type, "str", "form:ident/ctx:type:closure-param", 0)];
    hb "cli/tests/cloud_config.rs" "successful_json" 535 true
      [(Shared_borrow, "output", "form:field:stdout/ctx:arg", 0)];
    hb "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Shared_borrow, "fixture", "form:field:server/ctx:assign", 0);
        (Slice_borrow, "array", "form:array/elems:6/ctx:arg", 0);
        (Shared_borrow, "server", "form:field:uri+call/ctx:array-elem", 0);
        (Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hb "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Shared_borrow, "model", "form:ident/ctx:arg", 0);
        (Shared_borrow, "model", "form:field:uri+call/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 0)];
    hb "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [(Shared_borrow, "self", "form:field:codex/ctx:arg", 0)];

    (* cli/tests/daemon_startup.rs *)
    hb "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    hb "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Reference_type, "str", "form:ident/ctx:type:const", 0);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 0);
        (Shared_borrow, "model", "form:ident/ctx:assign", 0);
        (Shared_borrow, "workspace_path", "form:ident/ctx:arg", 0);
        (Reference_type, "str", "form:ident/ctx:type:generic-tuple", 0);
        (Reference_type, "[u8]", "form:slice-type/ctx:type:generic-tuple", 0);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "home", "form:field:path+call+field:join+call/ctx:arg", 2);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 2);
        (Shared_borrow, "env", "form:ident/ctx:arg", 2);
        (Shared_borrow, "workspace_path", "form:ident/ctx:arg", 2);
        (Shared_borrow, "started", "form:field:stderr/ctx:arg", 2);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 2);
        (Reference_type, "[u8]", "form:slice-type/ctx:type:let-annotation", 2);
        (Shared_borrow, "sessions", "form:ident/ctx:arg", 3);
        (Shared_borrow, "args", "form:ident/ctx:arg", 1);
        (Shared_borrow, "workspace_path", "form:ident/ctx:arg", 1);
        (Shared_borrow, "env", "form:ident/ctx:arg", 1);
        (Shared_borrow, "None", "form:ident/ctx:arg", 1);
        (Slice_borrow, "[]", "form:empty-slice/ctx:arg", 1);
        (Reference_type, "str", "form:ident/ctx:type:generic-tuple", 1);
        (Reference_type, "[u8]", "form:slice-type/ctx:type:generic-tuple", 1);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 3);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 3);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 3);
        (Mutable_borrow, "queries", "form:ident/ctx:iterable", 3);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 6);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 5);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 5);
        (Shared_borrow, "fs::read", "form:path-call/ctx:arg", 5);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 5);
        (Shared_borrow, "env", "form:ident/ctx:arg", 5);
        (Shared_borrow, "workspace_path", "form:ident/ctx:arg", 5);
        (Shared_borrow, "restarted", "form:field:stderr/ctx:arg", 5);
        (Shared_borrow, "workspace_path", "form:deref/ctx:arg", 5);
        (Shared_borrow, "home", "form:deref/ctx:arg", 5);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 5);
        (Shared_borrow, "fs::read", "form:path-call/ctx:arg", 7);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 9);
        (Shared_borrow, "workspace_path", "form:ident/ctx:arg", 9);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 7);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 7);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 7);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 5);
        (Shared_borrow, "existing_daemon", "form:ident/ctx:assign", 4);
        (Shared_borrow, "pid_file", "form:ident/ctx:arg", 5);
        (Shared_borrow, "result", "form:ident/ctx:assign", 0);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 0);
        (Shared_borrow, "env", "form:ident/ctx:arg", 0);
        (Shared_borrow, "model", "form:ident/ctx:assign", 0);
        (Shared_borrow, "tool", "form:index/ctx:closure-tail", 2);
        (Shared_borrow, "stopped", "form:field:stderr/ctx:arg", 0)];

    (* cli/tests/debug_clear_memories.rs *)
    hb "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hb "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hb "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Shared_borrow, "server", "form:ident/ctx:arg", 1)];
    hb "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hb "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [(Shared_borrow, "output", "form:field:stdout/ctx:arg", 0)];

    (* cli/tests/doctor_path_safety.rs *)
    hb "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Shared_borrow, "home", "form:ident/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 1);
        (Shared_borrow, "home", "form:ident/ctx:arg", 1);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Shared_borrow, "program", "form:ident/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 1);
        (Shared_borrow, "bin", "form:ident/ctx:arg", 0);
        (Shared_borrow, "executable", "form:ident/ctx:arg", 2);
        (Shared_borrow, "std::env::var_os", "form:path-call/ctx:arg", 0)];
    hb "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Shared_borrow, "self", "form:field:program/ctx:arg", 0);
        (Shared_borrow, "self", "form:field:workspace/ctx:arg", 0);
        (Shared_borrow, "self", "form:field:home/ctx:arg", 0);
        (Shared_borrow, "self", "form:field:path/ctx:arg", 0);
        (Shared_borrow, "self", "form:field:marker/ctx:arg", 0)];

    (* cli/tests/exec_server.rs *)
    hb "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hb "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Shared_borrow, "config_server", "form:ident/ctx:arg", 0);
        (Shared_borrow, "auth_path", "form:ident/ctx:arg", 0);
        (Shared_borrow, "serde_json::json", "form:path-macro/ctx:arg", 0);
        (Shared_borrow, "auth_server", "form:ident/ctx:arg", 0);
        (Shared_borrow, "auth_server", "form:ident/ctx:arg", 0);
        (Shared_borrow, "auth_server", "form:ident/ctx:arg", 2);
        (Shared_borrow, "auth_server", "form:ident/ctx:arg", 1);
        (Reference_type, "wiremock::Request", "form:path/ctx:type:closure-param", 0);
        (Shared_borrow, "auth_path", "form:ident/ctx:arg", 2);
        (Shared_borrow, "auth_path", "form:ident/ctx:arg", 2);
        (Shared_borrow, "registry", "form:ident/ctx:arg", 0);
        (Shared_borrow, "registry", "form:ident/ctx:arg", 0);
        (Shared_borrow, "registry", "form:field:uri+call/ctx:array-elem", 0);
        (Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hb "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Shared_borrow, "request", "form:field:body/ctx:arg", 0)];
    hb "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hb "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [(Shared_borrow, "encoded", "form:ident/ctx:arg", 0)];
    hb "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [(Mutable_borrow, "line", "form:ident/ctx:arg", 1);
        (Shared_borrow, "line", "form:ident/ctx:arg", 1)];
    hb "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hb "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hb "cli/tests/login.rs" "codex_command" 33 false [];
    hb "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hb "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hb "cli/tests/login.rs" "read_auth_json" 59 false
      [(Shared_borrow, "auth_json", "form:ident/ctx:arg", 0)];

    (* cli/tests/marketplace_add.rs *)
    hb "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hb "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hb "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hb "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Slice_borrow, "[]", "form:empty-slice/ctx:field", 1)];
    hb "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hb "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hb "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hb "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hb "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Shared_borrow, "format", "form:macro/ctx:arg", 0);
        (Shared_borrow, "servers", "form:ident/ctx:arg", 0)];

    (* cli/tests/mcp_login.rs *)
    hb "cli/tests/mcp_login.rs" "new" 41 true
      [(Slice_borrow, "array", "form:array/elems:1/ctx:arg", 0)];
    hb "cli/tests/mcp_login.rs" "with_scopes" 45 true [];
    hb "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Shared_borrow, "self", "form:field:server/ctx:arg", 0);
        (Reference_type, "wiremock::Request", "form:path/ctx:type:closure-param", 0);
        (Shared_borrow, "request", "form:field:body/ctx:arg", 1);
        (Shared_borrow, "self", "form:field:server/ctx:arg", 0)];
    hb "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Shared_borrow, "format", "form:macro/ctx:arg", 1);
        (Shared_borrow, "self", "form:field:server/ctx:arg", 0);
        (Shared_borrow, "self", "form:field:server/ctx:arg", 0)];
    hb "cli/tests/mcp_login.rs" "start" 136 true
      [(Mutable_borrow, "stdout", "form:ident/ctx:arg", 0);
        (Mutable_borrow, "transcript", "form:ident/ctx:arg", 0);
        (Mutable_borrow, "stderr", "form:ident/ctx:arg", 3)];
    hb "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Mutable_borrow, "line", "form:ident/ctx:arg", 2);
        (Shared_borrow, "line", "form:ident/ctx:arg", 2)];
    hb "cli/tests/mcp_login.rs" "callback" 201 false
      [(Shared_borrow, "params", "form:index/ctx:arg", 0);
        (Shared_borrow, "params", "form:index/ctx:arg", 0)];
    hb "cli/tests/mcp_login.rs" "finish" 212 true
      [(Mutable_borrow, "self", "form:field:transcript/ctx:arg", 1)];
    hb "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Shared_borrow, "fixture", "form:field:issuer/ctx:arg", 0);
        (Shared_borrow, "output", "form:field:stderr/ctx:arg", 0);
        (Shared_borrow, "authorization_url", "form:ident/ctx:arg", 1);
        (Shared_borrow, "tokens", "form:index+field:body/ctx:arg", 0);
        (Shared_borrow, "verifier", "form:field:len+call/ctx:arg", 0);
        (Shared_borrow, "std::fs::read", "form:path-call/ctx:arg", 0)];

    (* cli/tests/plugin_cli.rs *)
    hb "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hb "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hb "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hb "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [(Slice_borrow, "[]", "form:empty-slice/ctx:field", 1)];
    hb "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hb "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [(Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "source_path", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [(Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "source_path", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [(Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "source_path", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [(Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "source_path", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [(Shared_borrow, "bundled_root", "form:ident/ctx:arg", 0);
        (Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "bundled_source", "form:ident/ctx:arg", 0);
        (Shared_borrow, "runtime_root", "form:ident/ctx:arg", 0);
        (Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "runtime_source", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [(Shared_borrow, "custom_root", "form:ident/ctx:arg", 0);
        (Shared_borrow, "configured_local_marketplace", "form:call/ctx:arg", 0);
        (Shared_borrow, "custom_source", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Shared_borrow, "config_path", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hb "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hb "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hb "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hb "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [(Shared_borrow, "json", "form:macro/ctx:arg", 0);
        (Mutable_borrow, "prefix", "form:ident/ctx:arg", 0);
        (Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Mutable_borrow, "header", "form:ident/ctx:arg", 1)];
    hb "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Shared_borrow, "server", "form:ident/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [(Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Shared_borrow, "manifest", "form:field:to_string+call/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hb "cli/tests/plugin_cli.rs" "success" 1309 true
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hb "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hb "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hb "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hb "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hb "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [(Shared_borrow, "reduced", "form:field:stderr/ctx:arg", 0)];

    (* cli/tests/sandbox_cloud_config.rs *)
    hb "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [(Shared_borrow, "codex", "form:ident/ctx:arg", 0);
        (Shared_borrow, "codex", "form:ident/ctx:arg", 1)];
    hb "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Shared_borrow, "AbsolutePathBuf::from_absolute_path", "form:path-call/ctx:arg", 0);
        (Shared_borrow, "server", "form:ident/ctx:arg", 0);
        (Mutable_borrow, "cli", "form:ident/ctx:arg", 0);
        (Shared_borrow, "output", "form:field:stderr/ctx:arg", 0);
        (Shared_borrow, "output", "form:field:stdout/ctx:arg", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hb "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [(Shared_borrow, "control", "form:field:stderr/ctx:arg", 1)];

    (* cli/tests/sandbox_tty.rs *)
    hb "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [(Shared_borrow, "args", "form:ident/ctx:arg", 0);
        (Shared_borrow, "None", "form:ident/ctx:arg", 0);
        (Slice_borrow, "[]", "form:empty-slice/ctx:arg", 0);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 2);
        (Shared_borrow, "output", "form:ident/ctx:arg", 2);
        (Shared_borrow, "output", "form:ident/ctx:arg", 0)];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hb "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [(Shared_borrow, "probe", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Shared_borrow, "probe", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hb "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [(Mutable_borrow, "output", "form:ident/ctx:arg", 0)];
    hb "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [(Shared_borrow, "line", "form:ident/ctx:arg", 0)];
    hb "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hb "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hb "cli/tests/worktree.rs" "git" 20 false
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "cli/tests/worktree.rs" "feed" 44 false
      [(Reference_pattern, "byte", "form:ident/ctx:for-pattern", 0);
        (Shared_borrow, "self", "form:field:0/ctx:arg", 2);
        (Shared_borrow, "self", "form:field:0/ctx:arg", 2)];
    hb "cli/tests/worktree.rs" "rejected_start" 77 true
      [(Shared_borrow, "None", "form:ident/ctx:arg", 0);
        (Slice_borrow, "[]", "form:empty-slice/ctx:arg", 0);
        (Mutable_borrow, "exit", "form:ident/ctx:assign", 3);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 4);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 4);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 4);
        (Shared_borrow, "result", "form:ident/ctx:arg", 0)];
    hb "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Shared_borrow, "home", "form:ident/ctx:array-elem", 0);
        (Shared_borrow, "source", "form:ident/ctx:array-elem", 0);
        (Shared_borrow, "launcher", "form:ident/ctx:array-elem", 0);
        (Shared_borrow, "launcher", "form:field:join+call/ctx:array-elem", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:2/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:2/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:5/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Shared_borrow, "launcher", "form:ident/ctx:arg", 0);
        (Shared_borrow, "home", "form:ident/ctx:arg", 0);
        (Shared_borrow, "program", "form:ident/ctx:arg", 0);
        (Shared_borrow, "home", "form:ident/ctx:arg", 0);
        (Mutable_borrow, "self", "form:ident/ctx:receiver", 1);
        (Shared_borrow, "bin", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 1);
        (Shared_borrow, "managed", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 1);
        (Shared_borrow, "env", "form:ident/ctx:arg", 1);
        (Shared_borrow, "source", "form:ident/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:6/ctx:arg", 2);
        (Reference_type, "wiremock::Request", "form:path/ctx:type:closure-param", 1);
        (Shared_borrow, "server", "form:ident/ctx:arg", 1);
        (Shared_borrow, "server", "form:ident/ctx:arg", 1);
        (Reference_type, "wiremock::Request", "form:path/ctx:type:closure-param", 1);
        (Shared_borrow, "observed_source", "form:ident/ctx:arg", 3);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 3);
        (Shared_borrow, "observed_pool", "form:ident/ctx:arg", 4);
        (Shared_borrow, "path", "form:field:to_string+call/ctx:arg", 4);
        (Shared_borrow, "checkout", "form:ident/ctx:arg", 3);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 3);
        (Shared_borrow, "fs::read", "form:path-call/ctx:arg", 3);
        (Shared_borrow, "checkout", "form:ident/ctx:arg", 3);
        (Shared_borrow, "server", "form:ident/ctx:arg", 1);
        (Shared_borrow, "program", "form:ident/ctx:arg", 3);
        (Shared_borrow, "fork", "form:ident/ctx:arg", 3);
        (Shared_borrow, "source", "form:ident/ctx:arg", 3);
        (Shared_borrow, "isolated", "form:ident/ctx:arg", 3);
        (Shared_borrow, "source", "form:ident/ctx:arg", 2);
        (Shared_borrow, "program", "form:ident/ctx:arg", 2);
        (Shared_borrow, "untrusted_args", "form:ident/ctx:arg", 2);
        (Shared_borrow, "launcher", "form:ident/ctx:arg", 2);
        (Shared_borrow, "env", "form:ident/ctx:arg", 2);
        (Shared_borrow, "client_home", "form:ident/ctx:arg", 2);
        (Shared_borrow, "client_db", "form:ident/ctx:arg", 2);
        (Shared_borrow, "args", "form:ident/ctx:arg", 1);
        (Shared_borrow, "launcher", "form:ident/ctx:arg", 1);
        (Shared_borrow, "client_env", "form:ident/ctx:arg", 1);
        (Shared_borrow, "None", "form:ident/ctx:arg", 1);
        (Slice_borrow, "[]", "form:empty-slice/ctx:arg", 1);
        (Shared_borrow, "body", "form:ident/ctx:arg", 5);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 5);
        (Shared_borrow, "text", "form:ident/ctx:arg", 5);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 5);
        (Shared_borrow, "observed", "form:ident/ctx:assign", 1);
        (Shared_borrow, "home", "form:ident/ctx:arg", 4);
        (Shared_borrow, "thread_id", "form:ident/ctx:arg", 4);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 6);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 6);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 6);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 4);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 4);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 4);
        (Shared_borrow, "client_db", "form:ident/ctx:arg", 3);
        (Shared_borrow, "body", "form:field:context+call/ctx:arg", 7);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 7);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 7);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 7);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 6);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 6);
        (Shared_borrow, "String::from_utf8_lossy", "form:path-call/ctx:arg", 3);
        (Shared_borrow, "bytes", "form:ident/ctx:arg", 3);
        (Shared_borrow, "request", "form:field:body/ctx:arg", 1);
        (Shared_borrow, "update", "form:index+index+index/ctx:assign", 3);
        (Shared_borrow, "next_owner", "form:ident/ctx:arg", 1);
        (Shared_borrow, "checkout", "form:ident/ctx:arg", 1);
        (Slice_borrow, "array", "form:array/elems:2/ctx:arg", 1);
        (Shared_borrow, "expected", "form:ident/ctx:arg", 2);
        (Shared_borrow, "launcher", "form:field:join+call+field:display+call+field:to_string+call/ctx:arg", 2);
        (Shared_borrow, "home", "form:ident/ctx:arg", 2);
        (Shared_borrow, "sqlite", "form:field:state_db_path+call/ctx:arg", 2);
        (Shared_borrow, "next_owner", "form:ident/ctx:arg", 2);
        (Shared_borrow, "db", "form:ident/ctx:arg", 2);
        (Shared_borrow, "home_config", "form:ident/ctx:arg", 2);
        (Shared_borrow, "home_config", "form:ident/ctx:arg", 2);
        (Shared_borrow, "cache", "form:ident/ctx:arg", 3);
        (Shared_borrow, "codex_config::loader::project_trust_key", "form:path-call/ctx:arg", 5);
        (Shared_borrow, "checkout", "form:ident/ctx:arg", 5);
        (Shared_borrow, "server", "form:ident/ctx:arg", 2);
        (Shared_borrow, "source", "form:ident/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 2);
        (Shared_borrow, "program", "form:ident/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:7/ctx:arg", 2);
        (Shared_borrow, "launcher", "form:ident/ctx:arg", 2);
        (Shared_borrow, "env", "form:ident/ctx:arg", 2);
        (Shared_borrow, "source", "form:ident/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 2);
        (Shared_borrow, "cache", "form:ident/ctx:arg", 3);
        (Shared_borrow, "codex_config::loader::project_trust_key", "form:path-call/ctx:arg", 5);
        (Shared_borrow, "source", "form:field:join+call/ctx:arg", 5);
        (Shared_borrow, "server", "form:ident/ctx:arg", 2);
        (Shared_borrow, "program", "form:ident/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:7/ctx:arg", 2);
        (Shared_borrow, "launcher", "form:ident/ctx:arg", 2);
        (Shared_borrow, "env", "form:ident/ctx:arg", 2);
        (Shared_borrow, "literal", "form:string-literal/ctx:arg", 2);
        (Shared_borrow, "literal", "form:string-literal/ctx:arg", 2);
        (Shared_borrow, "source", "form:ident/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 2);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 2);
        (Shared_borrow, "home_config", "form:ident/ctx:arg", 2);
        (Shared_borrow, "cache", "form:ident/ctx:arg", 3);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:6/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 0);
        (Shared_borrow, "program", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:7/ctx:arg", 0);
        (Shared_borrow, "launcher", "form:ident/ctx:arg", 0);
        (Shared_borrow, "env", "form:ident/ctx:arg", 0);
        (Shared_borrow, "source", "form:ident/ctx:arg", 0);
        (Slice_borrow, "array", "form:array/elems:3/ctx:arg", 0);
        (Shared_borrow, "format", "form:macro/ctx:arg", 0);
        (Shared_borrow, "retained", "form:field:replace+call/ctx:arg", 0)];
    hb "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hb "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hb "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hb "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Shared_borrow, "server", "form:ident/ctx:arg", 0);
        (Shared_borrow, "server", "form:ident/ctx:arg", 0)];
    hb "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hb "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Shared_borrow, "request", "form:field:body/ctx:arg", 0)];

    (* exec/tests/suite/daybreak.rs *)
    hb "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Shared_borrow, "json", "form:macro/ctx:arg", 0);
        (Shared_borrow, "catalog", "form:ident/ctx:arg", 0);
        (Shared_borrow, "json", "form:macro/ctx:arg", 0);
        (Shared_borrow, "server", "form:ident/ctx:arg", 0);
        (Shared_borrow, "server", "form:ident/ctx:arg", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hb "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hb "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hb "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hb "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hb "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hb "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Shared_borrow, "response_id", "form:ident/ctx:arg", 0);
        (Shared_borrow, "message_id", "form:ident/ctx:arg", 0);
        (Shared_borrow, "response_id", "form:ident/ctx:arg", 0)];
    hb "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hb "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [(Slice_borrow, "array", "form:array/elems:1/ctx:arg", 0);
        (Shared_borrow, "codex_linux_sandbox_exe", "form:ident/ctx:arg", 0);
        (Shared_borrow, "None", "form:ident/ctx:arg", 0)];
    hb "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [(Shared_borrow, "permission_profile", "form:ident/ctx:arg", 0);
        (Shared_borrow, "command_cwd", "form:ident/ctx:arg", 0);
        (Shared_borrow, "sandbox_cwd", "form:ident/ctx:arg", 0)];
    hb "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hb "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [(Shared_borrow, "buf", "form:index/ctx:assign", 1);
        (Shared_borrow, "msg", "form:index/ctx:arg", 1)];
    hb "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [(Shared_borrow, "sandbox_cwd", "form:ident/ctx:arg", 1)];

    (* exec/tests/suite/seatbelt.rs *)
    hb "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [(Shared_borrow, "workspace", "form:ident/ctx:arg", 0)];
    hb "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [(Shared_borrow, "file_system_policy", "form:ident/ctx:arg", 0)];
    hb "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hb "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hb "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hb "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hb "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hb "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hb "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Shared_borrow, "proceed", "form:ident/ctx:arg", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hb "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hb "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Shared_borrow, "fifo", "form:ident/ctx:arg", 0);
        (Shared_borrow, "fifo", "form:ident/ctx:arg", 0);
        (Shared_borrow, "server", "form:ident/ctx:arg", 0);
        (Shared_borrow, "args", "form:field:to_string+call/ctx:arg", 0);
        (Shared_borrow, "test", "form:ident/ctx:arg", 0);
        (Shared_borrow, "server", "form:ident/ctx:arg", 0);
        (Reference_type, "dyn", "form:other:(/ctx:type:let-annotation", 0);
        (Mutable_borrow, "array", "form:array-repeat/ctx:arg", 0);
        (Shared_borrow, "pid", "form:ident/ctx:array-elem", 0);
        (Mutable_borrow, "array", "form:array/elems:1/ctx:arg", 0)];

    (* exec/tests/suite/worktree.rs *)
    hb "exec/tests/suite/worktree.rs" "git" 24 false
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
    hb "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [(Shared_borrow, "output", "form:field:stderr/ctx:arg", 0)];
  ]


let live_helper_borrow_case_count =
  List.length live_helper_borrow_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hb_file c.hb_name c.hb_line)
       live_helper_borrow_cases)

let all_entries =
  List.concat_map (fun c -> c.hb_entries)
    live_helper_borrow_cases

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
       live_helper_borrow_cases)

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

let subject_counts =
  List.map
    (fun s -> (s, subject_count s))
    (List.sort_uniq String.compare
       (List.map (fun (_, s, _, _) -> s) all_entries))

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hb_file = domain then
          List.length c.hb_entries
        else 0)
    0 live_helper_borrow_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hb_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hb_entries)
        else 0)
    0 live_helper_borrow_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hb_file = domain
         && c.hb_entries <> [])
       live_helper_borrow_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hb_file = domain)
       live_helper_borrow_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         c.hb_entries <> []
         && List.length
              (List.sort_uniq compare
                 (List.map (fun (k, _, _, _) -> k)
                    c.hb_entries))
            = n)
       live_helper_borrow_cases)

let live_helper_borrow_goldens_check () =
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
  let round44_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_constructor_surface
           in
           key c.hco_file c.hco_name c.hco_line)
         Codex_cli_live_test_helper_constructor_surface
         .live_helper_constructor_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-44 rows",
      live_helper_borrow_case_count = 141
      && row_keys = registry_keys
      && row_keys = round44_keys );
    ( "row order and async flags agree with round 44, \
       55 async",
      List.length
        (List.filter (fun c -> c.hb_async)
           live_helper_borrow_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_constructor_surface
             in
             c.hb_file = d.hco_file
             && c.hb_name = d.hco_name
             && c.hb_line = d.hco_line
             && c.hb_async = d.hco_async)
           live_helper_borrow_cases
           Codex_cli_live_test_helper_constructor_surface
           .live_helper_constructor_cases );
    ( "388 entries in 76 helpers, 65 without",
      List.length all_entries = 388
      && List.length
           (List.filter
              (fun c -> c.hb_entries <> [])
              live_helper_borrow_cases)
         = 76
      && List.length
           (List.filter
              (fun c -> c.hb_entries = [])
              live_helper_borrow_cases)
         = 65 );
    ( "async-led: 40 of 55 async (296), 36 of 86 sync \
       (92) carry entries",
      List.length
        (List.filter
           (fun c -> c.hb_async && c.hb_entries <> [])
           live_helper_borrow_cases)
      = 40
      && List.length
           (List.filter
              (fun c ->
                (not c.hb_async) && c.hb_entries <> [])
              live_helper_borrow_cases)
         = 36
      && List.fold_left
           (fun acc c ->
             acc
             + if c.hb_async then
                 List.length c.hb_entries
               else 0)
           0 live_helper_borrow_cases
         = 296 );
    ( "312 integration, 36 exec, 21 support, 19 doctor \
       entries",
      domain_entries Integration_helper = 312
      && domain_entries Exec_helper = 36
      && domain_entries Support_helper = 21
      && domain_entries Doctor_helper = 19 );
    ( "95/32/9/5 rows, 50/15/7/4 helpers with entries \
       by domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5
      && domain_cases Integration_helper = 50
      && domain_cases Exec_helper = 15
      && domain_cases Support_helper = 7
      && domain_cases Doctor_helper = 4 );
    ( "39 files define helpers, 28 carry entries",
      distinct
        (List.map (fun c -> c.hb_file)
           live_helper_borrow_cases)
      = 39
      && distinct
           (List.filter_map
              (fun c ->
                if c.hb_entries <> [] then
                  Some c.hb_file
                else None)
              live_helper_borrow_cases)
         = 28 );
    ( "max 129 entries in one helper, two scenario \
       helpers hold 186",
      List.fold_left
        (fun acc c ->
          max acc (List.length c.hb_entries))
        0 live_helper_borrow_cases
      = 129
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hb_name = "worktree_start_and_fork"
                 || c.hb_name = "daemon_startup"
               then List.length c.hb_entries
               else 0)
           0 live_helper_borrow_cases
         = 186 );
    ( "Shared_borrow 333 in 68, arg 315, ident-arg \
       detail 220, field:stderr 24",
      kind_count Shared_borrow = 333
      && kind_cases Shared_borrow = 68
      && kind_detail_contains_count Shared_borrow
           "/ctx:arg"
         = 315
      && detail_count "form:ident/ctx:arg" = 220
      && detail_count "form:field:stderr/ctx:arg" = 24 );
    ( "shared forms: path-call 17, call 7, macro 6, \
       deref 2, string 2, None 5",
      kind_detail_contains_count Shared_borrow
           "form:path-call/"
         = 17
      && kind_detail_contains_count Shared_borrow
           "form:call/"
         = 7
      && kind_detail_contains_count Shared_borrow
           "form:macro/"
         = 6
      && kind_detail_contains_count Shared_borrow
           "form:deref/"
         = 2
      && kind_detail_contains_count Shared_borrow
           "form:string-literal/"
         = 2
      && kind_subject_count Shared_borrow "None" = 5
      && kind_subject_count Shared_borrow
           "String::from_utf8_lossy"
         = 8 );
    ( "Slice_borrow 27 in 10, empty 6, elems:3 nine, \
       field 2",
      kind_count Slice_borrow = 27
      && kind_cases Slice_borrow = 10
      && kind_subject_count Slice_borrow "[]" = 6
      && kind_subject_count Slice_borrow "array" = 21
      && detail_count "form:array/elems:3/ctx:arg" = 9
      && kind_detail_contains_count Slice_borrow
           "/ctx:field"
         = 2 );
    ( "Mutable_borrow 15 in 12, arg 12, receiver, \
       iterable and assign 1 each",
      kind_count Mutable_borrow = 15
      && kind_cases Mutable_borrow = 12
      && kind_detail_contains_count Mutable_borrow
           "/ctx:arg"
         = 12
      && kind_detail_contains_count Mutable_borrow
           "/ctx:receiver"
         = 1
      && kind_detail_contains_count Mutable_borrow
           "/ctx:iterable"
         = 1
      && kind_subject_count Mutable_borrow "line" = 2
      && kind_subject_count Mutable_borrow "array" = 2 );
    ( "Reference_type 12 in 6, wiremock::Request 4, \
       str 4, [u8] 3, dyn 1",
      kind_count Reference_type = 12
      && kind_cases Reference_type = 6
      && kind_subject_count Reference_type
           "wiremock::Request"
         = 4
      && kind_subject_count Reference_type "str" = 4
      && kind_subject_count Reference_type "[u8]" = 3
      && kind_subject_count Reference_type "dyn" = 1
      && kind_detail_contains_count Reference_type
           "ctx:type:closure-param"
         = 5
      && kind_detail_contains_count Reference_type
           "ctx:type:generic-tuple"
         = 4 );
    ( "sole Reference_pattern is for &byte",
      kind_count Reference_pattern = 1
      && kind_cases Reference_pattern = 1
      && kind_subject_count Reference_pattern "byte"
         = 1
      && detail_count "form:ident/ctx:for-pattern" = 1 );
    ( "124 distinct subjects, 60 details, array 23, \
       output 22, source 19, bytes 17",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 124
      && distinct (List.map (fun (_, _, d, _) -> d)
                      all_entries)
         = 60
      && subject_count "array" = 23
      && subject_count "output" = 22
      && subject_count "source" = 19
      && subject_count "bytes" = 17 );
    ( "69 singleton subjects, 9 subjects >= 10 hold \
       145 entries",
      List.length
        (List.filter (fun (_, n) -> n = 1) subject_counts)
      = 69
      && List.length
           (List.filter (fun (_, n) -> n >= 10)
              subject_counts)
         = 9
      && List.fold_left
           (fun acc (_, n) -> if n >= 10 then acc + n else acc)
           0 subject_counts
         = 145 );
    ( "ctx arg 352, assign 10, array-elem 8, type 12",
      detail_contains_count "/ctx:arg" = 352
      && detail_contains_count "/ctx:assign" = 10
      && detail_contains_count "/ctx:array-elem" = 8
      && detail_contains_count "/ctx:type:" = 12
      && detail_contains_count "/ctx:closure-tail" = 1 );
    ( "depth 0 holds 188, depth >= 4 holds 47, max \
       depth 9",
      List.length
        (List.filter (fun (_, _, _, d) -> d = 0)
           all_entries)
      = 188
      && List.length
           (List.filter (fun (_, _, _, d) -> d >= 4)
              all_entries)
         = 47
      && List.fold_left
           (fun acc (_, _, _, d) -> max acc d)
           0 all_entries
         = 9 );
    ( "kinds per helper: 61 one, 11 two, 2 three, 2 \
       four",
      cases_with_kind_count 1 = 61
      && cases_with_kind_count 2 = 11
      && cases_with_kind_count 3 = 2
      && cases_with_kind_count 4 = 2
      && cases_with_kind_count 5 = 0 );
    ( "doctor shared-only 19, support 20+1, exec \
       shared 32, integration slice 25",
      domain_kind_count Doctor_helper Shared_borrow
      = 19
      && domain_kind_count Support_helper Shared_borrow
         = 20
      && domain_kind_count Support_helper Slice_borrow
         = 1
      && domain_kind_count Exec_helper Shared_borrow
         = 32
      && domain_kind_count Integration_helper
           Slice_borrow
         = 25
      && domain_kind_count Integration_helper
           Reference_type
         = 11
      && domain_kind_count Exec_helper Reference_type
         = 1
      && domain_kind_count Integration_helper
           Reference_pattern
         = 1 );
    ( "recheck round 40: 388 single-& entries, 16 \
       &mut spellings with the dyn type, 2 deref",
      List.length all_entries = 388
      && kind_count Mutable_borrow
         + kind_subject_count Reference_type "dyn"
         = 16
      && detail_contains_count "form:deref/" = 2
      && subject_count "None" = 5 );
  ]
