(* Cli completeness deepening round 54: live-test
   helper-body string-escape surface (2026-12-25;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-53 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
   control-flow, macro-invocation, scalar-literal,
   binding, value-operator, projection, method-call,
   free/path-call, constructor/variant, borrow/
   reference, closure, aggregate, explicit-type,
   postfix-operator, named-entry, pattern, brace-block
   and bracket-group surfaces, but no round extracted
   the escape sequences the 141 helper fns themselves
   spell inside their string and byte-string literals
   -- the backslash-quote and \n that build every config.toml
   fixture line, the \x1b terminal queries and replies
   the daemon scenario feeds and matches, the \r that
   submits each PTY prompt, and the line continuations
   that fold the long format! config templates, each
   previously counted only as part of a literal another
   round's taxonomy named (round 38 counted the string
   literals outside its scalar taxonomy, round 33 the
   format templates, round 53 the bracket groups).
   This module transcribes that surface 1:1 per
   helper, in body order, over all 67 live-test .rs
   files (string/comment/raw-string aware, nested fn
   bodies excluded from their parent and counted in
   their own row, closure bodies included, attribute
   spans excluded; the fn census reconciles exactly
   565 = 424 cases + 141 helpers, the (file, name,
   line) row set and order equal the round-20
   Helper_fn set and the round-53 rows exactly with
   async agreement): 324 entries in 24 helpers, the
   other 117 spelling no escape in-body, carried by
   113 escape-bearing literals (71 plain, 42 byte;
   64 literals carry one escape, the widest format!
   config template in cloud_config new carries 36).
   Async-led: 17 of 55 async helpers carry entries
   (272) against 7 of 86 sync (52).  Domains
   integration 284 entries in 19 helpers, exec 10/2,
   doctor 29/2, support 1/1; 39 files define helpers,
   16 carry entries; max 111 in daemon_startup, then
   worktree_start_and_fork 45 and cloud_config new
   36 -- the three scenario builders hold 192 of the
   324.  The subject is the escape spelling as
   written, the detail is the containing literal's
   syntactic container (ctx:<head>, +byte for a
   byte-string literal, +placeholder for a format/
   writeln template carrying a capture), the int is
   the brace depth of the literal inside the helper
   body (0 at statement level).

   - Quote_escape 126 in 16 helpers, every one in a
     plain literal building quoted config text:
     format-template 72, write argument 26,
     format-arg block tail 18, replace pair 4,
     write_executable/args-array/json-value 2 each;
     no quote escape in any byte literal, needle or
     terminal string.
   - Newline_escape 107 in 20: format-template 67,
     write 22, format-arg-block and array-tuple 5
     each (the skill-markdown tuple among the
     latter), join separator 3 (every one the sole
     escape of a '\n' literal), write_executable 3,
     with_root_config and writeln-template 1 each.
   - Hex_escape 37 in only 3 helpers (daemon_startup
     29, feed 6, worktree 2): \x1b 32, \x14 3,
     \x03 2; byte literals carry 25 (push_back step
     9, vec reply 8, condition/extend_from_slice/
     receiver 2 each, arm/send 1 each) against plain
     terminal needles 12 (vec query 5, contains 3,
     split_once 2, rfind/array-tuple 1 each).
   - Carriage_escape 28 in 3 helpers: push_back
     prompt 15, array-tuple input table 5, send 3,
     condition 2, the .cmd write pair 2, arm 1;
     byte 21 against plain 7.  Line_continuation 22
     in 3 helpers, every one folding a format!
     config template (template 19, format-arg-block
     3; cloud_config new alone 9).  Backslash_escape
     4 in 2 helpers: the two OSC reply terminators
     in the vec query table, the split_once frame
     needle, and the shell-script printf.  Zero
     census: no \t, \0, \u{..} or \' escape in any
     helper string literal.
     8 distinct subjects, backslash-quote 126 the mode, then \n
     107; 22 distinct details, ctx:format-template+
     placeholder 158 the mode (every one of the 26
     escape-bearing format templates and the sole
     writeln template carries a placeholder), then
     ctx:write 50, ctx:format-arg-block 26 and
     ctx:push_back-tuple+byte 24.  Byte-literal
     entries 48 against plain 276.  Brace depth 0
     holds 184 entries, 1 holds 54, 2 holds 46, 3
     holds 16, 4 holds 4, 5 holds 17, 7 the 3
     deepest (none at 6).  Kinds per helper: 11
     carry one kind, 8 two, 2 three, 2 four, 1 all
     six (daemon_startup), 117 none.  Exec helpers
     spell only quote/newline escapes and support
     a single newline; every hex, carriage and
     continuation escape is integration-side bar
     the doctor .cmd pair.

   Outside the taxonomy, counted here: the 2,011
   string literals of the 141 bodies (attribute
   spans excluded) reconcile as plain 1,927 (71
   escape-bearing), byte 63 (42 escape-bearing --
   two thirds of every byte literal a helper
   spells carries an escape), raw 20 and raw-byte
   1, the raw forms carrying one literal backslash
   between them (the C:\workspace path), never an
   escape; the 3 char-literal escapes (two '\\'
   replace arguments, one b'\n') sit with round
   38's char census.  Recheck of rounds 33/38/53
   against this extractor (registered, earlier
   rounds not rewritten): round 38's string census
   (plain 1,950, byte 63, raw 18 + 1 raw-byte)
   reproduces exactly once its two classification
   differences are named -- it counted the 21
   attribute cfg strings (macos 12, x86_64 6,
   linux 3, round 24's surface, excluded here)
   and filed the 2 hash-less r'..' literals as
   plain where this extractor files them raw
   (1,927 + 21 + 2 = 1,950; 20 - 2 = 18), its
   byte 63 and char 6 + byte-char 1 reproducing
   term for term; round 33's 70 format templates
   include these 26 escape-bearing ones, every
   one placeholder-carrying as its census said;
   round 53's bracket census (276 entries, 308 [
   tokens) and brace census (486) reproduce from
   the same masked bodies.  The漏登记 is the
   escape layer itself: 324 sequences no round
   registered as a surface, in particular the 22
   line continuations, the 37 hex terminal bytes
   and the 48 byte-literal escapes.  No production
   deviation found this round (test-only surface,
   no production cli code touched).  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-53 rows (exact
   set and order equality on file/name/line, async
   agreement), pin every kind, subject and
   container shape, per-domain splits and depths.
   Nothing here runs a test; live replay of the
   424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper escape data is upstream semantics
   copied 1:1; spellings, containers and counts
   only, no string or fixture values). *)


type helper_escape_kind =
  | Quote_escape
  | Newline_escape
  | Hex_escape
  | Carriage_escape
  | Line_continuation
  | Backslash_escape

type helper_escape_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_escape_case = {
  hesc_file : string;
  hesc_name : string;
  hesc_line : int;
  hesc_async : bool;
  hesc_entries :
    (helper_escape_kind * string * string * int) list;
      (* kind, escape spelling, container detail,
         brace depth, in body order *)
}

let hesc file name line async_ entries =
  {
    hesc_file = file;
    hesc_name = name;
    hesc_line = line;
    hesc_async = async_;
    hesc_entries = entries;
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

let live_helper_escape_cases =
  [


    (* cli/tests/app_server.rs *)
    hesc "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hesc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false [];

    (* cli/tests/app_server_daemon/support.rs *)
    hesc "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hesc "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hesc "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hesc "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hesc "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hesc "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hesc "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hesc "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hesc "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];
    hesc "cli/tests/cloud_config.rs" "new" 105 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];
    hesc "cli/tests/cloud_config.rs" "command" 142 false [];
    hesc "cli/tests/cloud_config.rs" "output" 160 true [];
    hesc "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hesc "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true [];
    hesc "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hesc "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];

    (* cli/tests/common/remote_exec.rs *)
    hesc "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Newline_escape, "\\n", "ctx:with_root_config", 0)];
    hesc "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hesc "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    hesc "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Newline_escape, "\\n", "ctx:write", 1);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Newline_escape, "\\n", "ctx:format-arg-block", 1);
       (Line_continuation, "continuation", "ctx:format-arg-block", 1);
       (Newline_escape, "\\n", "ctx:format-arg-block", 1);
       (Line_continuation, "continuation", "ctx:format-arg-block", 1);
       (Newline_escape, "\\n", "ctx:format-arg-block", 1);
       (Line_continuation, "continuation", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Newline_escape, "\\n", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Newline_escape, "\\n", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Quote_escape, "\\\"", "ctx:format-arg-block", 1);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x1b", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x1b", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x1b", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x1b", "ctx:push_back-tuple+byte", 2);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x1b", "ctx:push_back-tuple+byte", 3);
       (Hex_escape, "\\x14", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x14", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x03", "ctx:arm+byte", 3);
       (Carriage_escape, "\\r", "ctx:arm+byte", 3);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 3);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 2);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 3);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 3);
       (Carriage_escape, "\\r", "ctx:push_back-tuple+byte", 3);
       (Hex_escape, "\\x1b", "ctx:push_back-tuple+byte", 3);
       (Hex_escape, "\\x14", "ctx:push_back-tuple+byte", 2);
       (Hex_escape, "\\x1b", "ctx:vec-tuple", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Backslash_escape, "\\\\", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:vec-tuple+byte", 1);
       (Backslash_escape, "\\\\", "ctx:vec-tuple+byte", 1);
       (Hex_escape, "\\x1b", "ctx:contains", 4);
       (Hex_escape, "\\x1b", "ctx:rfind", 3);
       (Hex_escape, "\\x1b", "ctx:contains", 3);
       (Carriage_escape, "\\r", "ctx:condition+byte", 4);
       (Hex_escape, "\\x1b", "ctx:contains", 5);
       (Carriage_escape, "\\r", "ctx:condition+byte", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:join", 5);
       (Carriage_escape, "\\r", "ctx:array-tuple", 5);
       (Carriage_escape, "\\r", "ctx:array-tuple", 5);
       (Hex_escape, "\\x1b", "ctx:split_once", 7);
       (Hex_escape, "\\x1b", "ctx:split_once", 7);
       (Backslash_escape, "\\\\", "ctx:split_once", 7)];

    (* cli/tests/debug_clear_memories.rs *)
    hesc "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hesc "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hesc "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];
    hesc "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hesc "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hesc "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Newline_escape, "\\n", "ctx:write_executable", 2);
       (Backslash_escape, "\\\\", "ctx:write_executable", 2);
       (Quote_escape, "\\\"", "ctx:write_executable", 2);
       (Quote_escape, "\\\"", "ctx:write_executable", 2);
       (Newline_escape, "\\n", "ctx:write_executable", 2);
       (Newline_escape, "\\n", "ctx:write_executable", 2);
       (Quote_escape, "\\\"", "ctx:write", 1);
       (Quote_escape, "\\\"", "ctx:write", 1);
       (Carriage_escape, "\\r", "ctx:write", 1);
       (Newline_escape, "\\n", "ctx:write", 1);
       (Carriage_escape, "\\r", "ctx:write", 1);
       (Newline_escape, "\\n", "ctx:write", 1)];
    hesc "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hesc "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hesc "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];
    hesc "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true [];
    hesc "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true [];
    hesc "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hesc "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hesc "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hesc "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hesc "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hesc "cli/tests/login.rs" "codex_command" 33 false [];
    hesc "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hesc "cli/tests/login.rs" "write_file_auth_config" 51 false
      [(Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0)];
    hesc "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hesc "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hesc "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hesc "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hesc "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false [];
    hesc "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hesc "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hesc "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hesc "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hesc "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0)];

    (* cli/tests/mcp_login.rs *)
    hesc "cli/tests/mcp_login.rs" "new" 41 true [];
    hesc "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 1);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Line_continuation, "continuation", "ctx:format-template+placeholder", 0)];
    hesc "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];
    hesc "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 1);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 1)];
    hesc "cli/tests/mcp_login.rs" "start" 136 true [];
    hesc "cli/tests/mcp_login.rs" "read_authorization_url" 173 true [];
    hesc "cli/tests/mcp_login.rs" "callback" 201 false [];
    hesc "cli/tests/mcp_login.rs" "finish" 212 true [];
    hesc "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];

    (* cli/tests/plugin_cli.rs *)
    hesc "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hesc "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hesc "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hesc "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hesc "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hesc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hesc "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hesc "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hesc "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:join", 0)];
    hesc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hesc "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hesc "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hesc "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hesc "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true [];
    hesc "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [(Newline_escape, "\\n", "ctx:array-tuple", 0);
       (Newline_escape, "\\n", "ctx:array-tuple", 0);
       (Newline_escape, "\\n", "ctx:array-tuple", 0);
       (Newline_escape, "\\n", "ctx:array-tuple", 0);
       (Newline_escape, "\\n", "ctx:array-tuple", 0)];
    hesc "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];
    hesc "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hesc "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hesc "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hesc "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hesc "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hesc "cli/tests/queue.rs" "respond_to_queue_request" 40 true [];
    hesc "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0)];
    hesc "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hesc "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true [];

    (* cli/tests/rollout_trace.rs *)
    hesc "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hesc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hesc "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:args-array", 0);
       (Quote_escape, "\\\"", "ctx:args-array", 0)];

    (* cli/tests/sandbox_network_proxy.rs *)
    hesc "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hesc "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hesc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hesc "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [(Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0)];
    hesc "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [(Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0)];
    hesc "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hesc "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hesc "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hesc "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hesc "cli/tests/worktree.rs" "git" 20 false [];
    hesc "cli/tests/worktree.rs" "feed" 44 false
      [(Hex_escape, "\\x1b", "ctx:condition+byte", 1);
       (Hex_escape, "\\x1b", "ctx:extend_from_slice+byte", 2);
       (Hex_escape, "\\x1b", "ctx:condition+byte", 1);
       (Hex_escape, "\\x1b", "ctx:extend_from_slice+byte", 2);
       (Hex_escape, "\\x1b", "ctx:receiver+byte", 2);
       (Hex_escape, "\\x1b", "ctx:receiver+byte", 2)];
    hesc "cli/tests/worktree.rs" "rejected_start" 77 true [];
    hesc "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Newline_escape, "\\n", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Newline_escape, "\\n", "ctx:write", 0);
       (Quote_escape, "\\\"", "ctx:write", 2);
       (Quote_escape, "\\\"", "ctx:write", 2);
       (Newline_escape, "\\n", "ctx:write", 2);
       (Quote_escape, "\\\"", "ctx:json-value", 4);
       (Quote_escape, "\\\"", "ctx:json-value", 4);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 2);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 2);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 2);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 2);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 2);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 2);
       (Carriage_escape, "\\r", "ctx:send+byte", 3);
       (Carriage_escape, "\\r", "ctx:send+byte", 2);
       (Hex_escape, "\\x03", "ctx:send+byte", 2);
       (Newline_escape, "\\n", "ctx:writeln-template+placeholder", 2);
       (Carriage_escape, "\\r", "ctx:array-tuple", 3);
       (Carriage_escape, "\\r", "ctx:array-tuple", 3);
       (Hex_escape, "\\x1b", "ctx:array-tuple", 3);
       (Carriage_escape, "\\r", "ctx:array-tuple", 3);
       (Carriage_escape, "\\r", "ctx:send+byte", 3);
       (Newline_escape, "\\n", "ctx:join", 1);
       (Quote_escape, "\\\"", "ctx:replace", 2);
       (Quote_escape, "\\\"", "ctx:replace", 2);
       (Quote_escape, "\\\"", "ctx:replace", 2);
       (Quote_escape, "\\\"", "ctx:replace", 2);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 5);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 5);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 5);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 5)];
    hesc "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hesc "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hesc "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hesc "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true [];
    hesc "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hesc "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hesc "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hesc "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0);
       (Newline_escape, "\\n", "ctx:format-template+placeholder", 0)];

    (* exec/tests/suite/ephemeral.rs *)
    hesc "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false [];
    hesc "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hesc "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hesc "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hesc "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hesc "exec/tests/suite/resume.rs" "exec_sse_response" 113 false [];
    hesc "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hesc "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true [];
    hesc "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hesc "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hesc "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hesc "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hesc "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hesc "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hesc "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hesc "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hesc "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hesc "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hesc "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hesc "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hesc "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [(Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0);
       (Quote_escape, "\\\"", "ctx:format-template+placeholder", 0)];

    (* exec/tests/suite/server_error_exit.rs *)
    hesc "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hesc "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true [];

    (* exec/tests/suite/worktree.rs *)
    hesc "exec/tests/suite/worktree.rs" "git" 24 false [];
    hesc "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]


let live_helper_escape_case_count =
  List.length live_helper_escape_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hesc_file c.hesc_name c.hesc_line)
       live_helper_escape_cases)

let all_entries =
  List.concat_map (fun c -> c.hesc_entries)
    live_helper_escape_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _) -> k = kind)
           c.hesc_entries)
       live_helper_escape_cases)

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
      + if domain_of_file c.hesc_file = domain then
          List.length c.hesc_entries
        else 0)
    0 live_helper_escape_cases

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hesc_file = domain then
          List.length
            (List.filter
               (fun (k, _, _, _) -> k = kind)
               c.hesc_entries)
        else 0)
    0 live_helper_escape_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hesc_file = domain)
       live_helper_escape_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hesc_file = domain
         && c.hesc_entries <> [])
       live_helper_escape_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _) -> k)
                 c.hesc_entries))
         = n)
       live_helper_escape_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hesc_async = async_ then
          List.length c.hesc_entries
        else 0)
    0 live_helper_escape_cases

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
              c.hesc_entries)))
    0 live_helper_escape_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d) -> d = n)
       all_entries)

let live_helper_escape_goldens_check () =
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
  let round53_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_bracket_surface
           in
           key c.hbrk_file c.hbrk_name c.hbrk_line)
         Codex_cli_live_test_helper_bracket_surface
         .live_helper_bracket_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-53 rows",
      live_helper_escape_case_count = 141
      && row_keys = registry_keys
      && row_keys = round53_keys );
    ( "row order and async flags agree with round 53, \
       55 async",
      List.length
        (List.filter (fun c -> c.hesc_async)
           live_helper_escape_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_bracket_surface
             in
             c.hesc_file = d.hbrk_file
             && c.hesc_name = d.hbrk_name
             && c.hesc_line = d.hbrk_line
             && c.hesc_async = d.hbrk_async)
           live_helper_escape_cases
           Codex_cli_live_test_helper_bracket_surface
           .live_helper_bracket_cases );
    ( "324 entries in 24 helpers, 117 spelling none",
      List.length all_entries = 324
      && List.length
           (List.filter
              (fun c -> c.hesc_entries <> [])
              live_helper_escape_cases)
         = 24 );
    ( "async 272 against sync 52 entries, 17 async \
       and 7 sync helpers carrying",
      entries_of_async true = 272
      && entries_of_async false = 52
      && List.length
           (List.filter
              (fun c -> c.hesc_async && c.hesc_entries <> [])
              live_helper_escape_cases)
         = 17
      && List.length
           (List.filter
              (fun c ->
                (not c.hesc_async) && c.hesc_entries <> [])
              live_helper_escape_cases)
         = 7 );
    ( "284 integration, 10 exec, 1 support, 29 doctor \
       entries",
      domain_entries Integration_helper = 284
      && domain_entries Exec_helper = 10
      && domain_entries Support_helper = 1
      && domain_entries Doctor_helper = 29 );
    ( "95/32/5/9 rows, 19/2/2/1 carrying entries by \
       domain",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9
      && domain_cases_with_entries Integration_helper
         = 19
      && domain_cases_with_entries Exec_helper = 2
      && domain_cases_with_entries Doctor_helper = 2
      && domain_cases_with_entries Support_helper
         = 1 );
    ( "39 files define helpers, 16 carry entries",
      distinct
        (List.map (fun c -> c.hesc_file)
           live_helper_escape_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hesc_file)
              (List.filter
                 (fun c -> c.hesc_entries <> [])
                 live_helper_escape_cases))
         = 16 );
    ( "max 111 entries in one helper, top three hold \
       192",
      max_entries None = 111
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hesc_name = "daemon_startup"
                 || c.hesc_name
                    = "worktree_start_and_fork"
                 || (c.hesc_name = "new"
                     && c.hesc_file
                        = "cli/tests/cloud_config.rs")
               then List.length c.hesc_entries
               else 0)
           0 live_helper_escape_cases
         = 192 );
    ( "Quote_escape 126 in 16: format-template 72, \
       write 26, format-arg-block 18",
      kind_count Quote_escape = 126
      && kind_cases Quote_escape = 16
      && kind_detail_count Quote_escape
           "ctx:format-template+placeholder"
         = 72
      && kind_detail_count Quote_escape "ctx:write"
         = 26
      && kind_detail_count Quote_escape
           "ctx:format-arg-block"
         = 18 );
    ( "Newline_escape 107 in 20: format-template 67, \
       write 22, join 3",
      kind_count Newline_escape = 107
      && kind_cases Newline_escape = 20
      && kind_detail_count Newline_escape
           "ctx:format-template+placeholder"
         = 67
      && kind_detail_count Newline_escape "ctx:write"
         = 22
      && kind_detail_count Newline_escape "ctx:join"
         = 3 );
    ( "Hex_escape 37 in 3: x1b 32, x14 3, x03 2, \
       byte 25 against plain 12",
      kind_count Hex_escape = 37
      && kind_cases Hex_escape = 3
      && kind_subject_count Hex_escape "\\x1b" = 32
      && kind_subject_count Hex_escape "\\x14" = 3
      && kind_subject_count Hex_escape "\\x03" = 2
      && kind_detail_contains_count Hex_escape "+byte"
         = 25 );
    ( "Carriage_escape 28 in 3: push_back 15, \
       array-tuple 5, send 3, byte 21",
      kind_count Carriage_escape = 28
      && kind_cases Carriage_escape = 3
      && kind_detail_count Carriage_escape
           "ctx:push_back-tuple+byte"
         = 15
      && kind_detail_count Carriage_escape
           "ctx:array-tuple"
         = 5
      && kind_detail_count Carriage_escape
           "ctx:send+byte"
         = 3
      && kind_detail_contains_count Carriage_escape
           "+byte"
         = 21 );
    ( "Line_continuation 22 in 3, template 19 and \
       format-arg-block 3",
      kind_count Line_continuation = 22
      && kind_cases Line_continuation = 3
      && kind_detail_count Line_continuation
           "ctx:format-template+placeholder"
         = 19
      && kind_detail_count Line_continuation
           "ctx:format-arg-block"
         = 3 );
    ( "Backslash_escape 4 in 2: vec-tuple byte 2, \
       split_once 1, write_executable 1",
      kind_count Backslash_escape = 4
      && kind_cases Backslash_escape = 2
      && kind_detail_count Backslash_escape
           "ctx:vec-tuple+byte"
         = 2
      && kind_detail_count Backslash_escape
           "ctx:split_once"
         = 1
      && kind_detail_count Backslash_escape
           "ctx:write_executable"
         = 1 );
    ( "one kind 11 helpers, two 8, three 2, four 2, \
       six 1, empty 117",
      cases_with_kind_count 1 = 11
      && cases_with_kind_count 2 = 8
      && cases_with_kind_count 3 = 2
      && cases_with_kind_count 4 = 2
      && cases_with_kind_count 6 = 1
      && cases_with_kind_count 0 = 117 );
    ( "8 distinct subjects, quote 126 the mode, \
       newline 107, continuation 22",
      distinct (List.map (fun (_, s, _, _) -> s)
                  all_entries)
      = 8
      && subject_count "\\\"" = 126
      && subject_count "\\n" = 107
      && subject_count "continuation" = 22
      && List.length
           (List.filter (fun (_, n) -> n = 1)
              subject_counts)
         = 0 );
    ( "22 distinct details, format-template 158 the \
       mode, write 50, format-arg-block 26",
      distinct (List.map (fun (_, _, d, _) -> d)
                  all_entries)
      = 22
      && detail_count "ctx:format-template+placeholder"
         = 158
      && detail_count "ctx:write" = 50
      && detail_count "ctx:format-arg-block" = 26
      && detail_count "ctx:push_back-tuple+byte" = 24 );
    ( "byte-literal entries 48, template entries 159 \
       all placeholder-carrying",
      detail_contains_count "+byte" = 48
      && detail_contains_count "-template+placeholder"
         = 159 );
    ( "vec-tuple 15 (byte 10, plain 5), array-tuple \
       11, json-value 2, args-array 2",
      detail_count "ctx:vec-tuple+byte" = 10
      && detail_count "ctx:vec-tuple" = 5
      && detail_count "ctx:array-tuple" = 11
      && detail_count "ctx:json-value" = 2
      && detail_count "ctx:args-array" = 2 );
    ( "exec only quote/newline, support one newline, \
       doctor no hex or continuation",
      domain_kind_count Exec_helper Quote_escape = 4
      && domain_kind_count Exec_helper Newline_escape
         = 6
      && domain_kind_count Exec_helper Hex_escape = 0
      && domain_kind_count Support_helper
           Newline_escape
         = 1
      && domain_kind_count Doctor_helper Hex_escape
         = 0
      && domain_kind_count Doctor_helper
           Line_continuation
         = 0 );
    ( "brace depth 0/1/2/3/4/5/6/7 as \
       184/54/46/16/4/17/0/3",
      depth_count 0 = 184
      && depth_count 1 = 54
      && depth_count 2 = 46
      && depth_count 3 = 16
      && depth_count 4 = 4
      && depth_count 5 = 17
      && depth_count 6 = 0
      && depth_count 7 = 3 );
  ]

