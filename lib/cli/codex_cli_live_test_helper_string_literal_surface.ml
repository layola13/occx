(* Cli completeness deepening round 75: live-test
   helper-body string-literal spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-74 transcribed the helper definitions,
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
   comma, paren-group, brace-group, keyword and
   arithmetic/residual-glyph surfaces, but no round
   registered every string literal the 141 helper fns
   themselves spell in-body as one spine: round 38
   counted them outside its scalar taxonomy and round
   54 entered only the 113 escape-bearing ones by their
   escapes, while the plain/raw/byte form, seat and
   spelled length of each of the 2,011 literals were
   never entered per helper.  This module transcribes
   that surface 1:1 per helper, in body order, over
   all 67 live-test .rs files (string/comment/
   raw-string aware, nested fn interior excluded from
   its parent and counted in its own row, closure
   bodies included, attribute spans and signatures
   excluded; fn census reconciles exactly 565 = 424
   cases + 141 helpers, row set and order equal the
   round-20 Helper_fn set and the round-74 rows with
   async agreement; extractor validated against known
   totals let 588, if 196, else 88, await 191, mut
   123, self 57, Self 10, ? 580, == 126 and the
   round-54 literal census plain 1,927 + byte 63 +
   raw 20 + raw-byte 1 = 2,011, all reproduced
   exactly): 2,011 entries in 128 helpers, the other
   13 spelling no string literal in-body.  Async-led:
   49 of 55 async helpers carry 1,457 entries against
   79 of 86 sync carrying 554.  Domains integration
   1,679/87, exec 189/27, doctor 96/5, support 47/9;
   39 files define helpers, 37 carry entries; max 438
   in daemon_startup, then 416 in
   worktree_start_and_fork -- the two scenario helpers
   hold 854 of the 2,011.  The kind is the literal
   form, the subject the next significant token class,
   the detail prev:<previous significant token class>,
   the first int the brace depth of the literal inside
   the helper body (0 at body top level), the second
   int the spelled inner length in characters (escape
   pairs counted as spelled, contents never copied).

   - Plain_string 1,927 in 121 helpers: prev
     open-paren 820 (call/macro argument seats), comma
     566; subject close-paren 747, comma 530.
   - Byte_string 63 in 7, 46 of them in
     daemon_startup (the PTY byte tables): prev comma
     43, open-paren only 8; subject close-paren 47.
     Two are empty, the widest spells 32.
   - Raw_string 20 in 15: prev comma 13, subject
     comma 16 -- config/marketplace templates seated
     in argument lists; the widest literal in any
     helper body is the 581-char raw format template
     in worktree_start_and_fork (round 33's longest
     template), then a 464 plain template in
     cloud_config new.
   - Raw_byte_string exactly 1, in
     packaged_daemon_launch, prev comma subject comma,
     spelled length 26.  No C string (c"..") and no
     raw C string anywhere in a helper body.
   - Seats: 12 distinct subjects, every one
     punctuation (close-paren 795, comma 550, colon
     193 -- the json! key seats -- close-bracket 155,
     dot 149 method chains, close-brace 60, open-brace
     52 json! values, pipe 26, and-and 12, semi 10,
     fat-arrow 5, or-or 4; never a word, number or
     try), 15 distinct details (prev:open-paren 831,
     prev:comma 623, prev:open-bracket 196,
     prev:open-brace 111, prev:colon 97, prev:eq-eq 86
     comparison needles, prev:pipe 26, prev:eq 15,
     prev:semi 13, prev:fat-arrow 5, prev:not-eq 2,
     prev:bang 2, prev:amp 2, prev:at 1 -- the one
     @-pattern literal -- prev:close-brace 1).
   - Spelled lengths: 6 empty (4 plain, 2 byte), 861
     of 1-9 chars, 1,059 of 10-49, 63 of 50-99, 22 of
     100 or more; 97 distinct lengths.  Depth
     0/1/2/3/4/5/6/7/8 as 862/388/397/160/61/93/14/
     22/14.  Kinds per helper: 13 none, 115 one form
     only, 10 two forms, 3 three forms, none spelling
     all four.  Goldens cross-check the row set
     against the round-20 Helper_fn registry and the
     round-74 rows (exact set and order equality on
     file/name/line, async agreement) and pin every
     kind, subject and detail count, per-domain splits,
     depths and length buckets.  Nothing here runs a
     test; live replay of the 424 stays with the
     differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper string-literal data is upstream
   semantics copied 1:1; forms, seats and lengths
   only, no string or fixture contents). *)

type helper_string_literal_kind =
  | Plain_string
  | Byte_string
  | Raw_string
  | Raw_byte_string

type helper_string_literal_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_string_literal_case = {
  hs_file : string;
  hs_name : string;
  hs_line : int;
  hs_async : bool;
  hs_entries :
    (helper_string_literal_kind * string * string * int
     * int)
    list;
      (* kind, next-token subject, prev:<class> detail,
         brace depth, spelled inner length, in body
         order *)
}

let hs file name line async_ entries =
  {
    hs_file = file;
    hs_name = name;
    hs_line = line;
    hs_async = async_;
    hs_entries = entries;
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

let live_helper_string_literal_cases =
  [


    (* cli/tests/app_server.rs *)
    hs "cli/tests/app_server.rs" "codex_command" 14 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 25);
       (Plain_string, "close-paren", "prev:open-paren", 0, 26); (Plain_string, "close-paren", "prev:open-paren", 0, 32) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hs "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 19); (Plain_string, "and-and", "prev:eq-eq", 0, 5);
       (Plain_string, "close-paren", "prev:open-paren", 1, 15); (Plain_string, "close-paren", "prev:open-paren", 1, 11);
       (Plain_string, "comma", "prev:open-bracket", 0, 3); (Plain_string, "comma", "prev:comma", 0, 10);
       (Plain_string, "close-bracket", "prev:comma", 0, 15); (Plain_string, "close-paren", "prev:open-paren", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "comma", "prev:open-bracket", 0, 24); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:comma", 0, 21); (Plain_string, "close-paren", "prev:comma", 1, 15);
       (Plain_string, "comma", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:eq", 0, 5);
       (Plain_string, "close-brace", "prev:open-brace", 1, 12); (Plain_string, "close-paren", "prev:eq", 0, 3);
       (Plain_string, "close-brace", "prev:open-brace", 1, 17); (Plain_string, "close-brace", "prev:open-brace", 1, 18);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "colon", "prev:open-brace", 1, 7);
       (Plain_string, "close-paren", "prev:open-paren", 1, 17); (Plain_string, "colon", "prev:comma", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 10); (Plain_string, "close-brace", "prev:colon", 1, 9);
       (Plain_string, "and-and", "prev:eq-eq", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 1, 7);
       (Plain_string, "close-paren", "prev:open-paren", 1, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 17); (Plain_string, "close-paren", "prev:open-paren", 1, 21);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 5); (Plain_string, "comma", "prev:open-bracket", 2, 17);
       (Plain_string, "close-bracket", "prev:comma", 2, 25); (Byte_string, "close-paren", "prev:comma", 3, 15);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Raw_byte_string, "comma", "prev:comma", 0, 26);
       (Plain_string, "comma", "prev:open-bracket", 0, 10); (Plain_string, "comma", "prev:comma", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 0, 40); (Plain_string, "comma", "prev:comma", 0, 2);
       (Plain_string, "close-paren", "prev:open-paren", 0, 34); (Plain_string, "close-paren", "prev:open-paren", 0, 26);
       (Plain_string, "close-paren", "prev:comma", 1, 10); (Plain_string, "close-paren", "prev:comma", 1, 14);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 16); (Plain_string, "close-paren", "prev:open-paren", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 25); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 2, 22); (Plain_string, "close-paren", "prev:open-paren", 1, 22);
       (Plain_string, "open-brace", "prev:eq-eq", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 1, 7);
       (Plain_string, "close-paren", "prev:open-paren", 1, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 13);
       (Plain_string, "comma", "prev:open-bracket", 1, 10); (Plain_string, "comma", "prev:comma", 1, 6);
       (Plain_string, "comma", "prev:comma", 1, 6); (Plain_string, "close-bracket", "prev:comma", 1, 10);
       (Plain_string, "close-paren", "prev:open-paren", 1, 16); (Plain_string, "close-paren", "prev:open-paren", 1, 24);
       (Plain_string, "comma", "prev:open-bracket", 1, 10); (Plain_string, "comma", "prev:comma", 1, 6);
       (Plain_string, "comma", "prev:comma", 1, 6); (Plain_string, "comma", "prev:comma", 1, 10);
       (Plain_string, "close-bracket", "prev:comma", 1, 5); (Plain_string, "close-paren", "prev:open-paren", 1, 24);
       (Plain_string, "comma", "prev:comma", 1, 18); (Plain_string, "comma", "prev:open-bracket", 1, 10);
       (Plain_string, "comma", "prev:comma", 1, 6); (Plain_string, "comma", "prev:comma", 1, 6);
       (Plain_string, "comma", "prev:comma", 1, 10); (Plain_string, "close-bracket", "prev:comma", 1, 5);
       (Plain_string, "comma", "prev:comma", 1, 2); (Plain_string, "close-bracket", "prev:open-bracket", 1, 6);
       (Plain_string, "close-paren", "prev:comma", 1, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 10);
       (Plain_string, "close-paren", "prev:open-paren", 1, 14); (Plain_string, "close-paren", "prev:open-paren", 1, 22);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 16); (Plain_string, "close-paren", "prev:open-paren", 1, 9);
       (Plain_string, "close-paren", "prev:open-paren", 1, 25); (Plain_string, "close-paren", "prev:open-paren", 1, 19);
       (Plain_string, "close-paren", "prev:open-paren", 1, 13); (Plain_string, "close-paren", "prev:open-paren", 1, 24);
       (Byte_string, "close-paren", "prev:comma", 1, 18); (Plain_string, "close-paren", "prev:open-paren", 2, 24);
       (Byte_string, "close-paren", "prev:comma", 2, 15); (Plain_string, "close-paren", "prev:open-paren", 1, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 6); (Plain_string, "close-paren", "prev:comma", 1, 14);
       (Plain_string, "close-paren", "prev:open-paren", 1, 4); (Plain_string, "close-bracket", "prev:open-bracket", 1, 6);
       (Plain_string, "close-paren", "prev:comma", 1, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 7);
       (Plain_string, "open-brace", "prev:eq-eq", 0, 9); (Plain_string, "close-bracket", "prev:open-bracket", 1, 17) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hs "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 5);
       (Plain_string, "close-paren", "prev:eq", 0, 5); (Plain_string, "comma", "prev:open-paren", 1, 15);
       (Plain_string, "comma", "prev:open-paren", 1, 21); (Plain_string, "close-paren", "prev:open-paren", 0, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:open-paren", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 1, 10); (Plain_string, "close-paren", "prev:open-paren", 1, 9);
       (Plain_string, "close-paren", "prev:comma", 1, 41); (Plain_string, "close-paren", "prev:open-paren", 0, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 17); (Plain_string, "close-paren", "prev:open-paren", 0, 21);
       (Byte_string, "close-paren", "prev:comma", 0, 0) ];
    hs "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [
       (Plain_string, "comma", "prev:open-bracket", 0, 10); (Plain_string, "comma", "prev:comma", 0, 6);
       (Plain_string, "comma", "prev:comma", 0, 26) ];
    hs "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 17); (Plain_string, "close-paren", "prev:open-paren", 0, 21);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 11) ];
    hs "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 22) ];
    hs "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 16); (Plain_string, "comma", "prev:comma", 0, 30) ];
    hs "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 1, 7); (Plain_string, "comma", "prev:open-bracket", 1, 2);
       (Plain_string, "comma", "prev:comma", 1, 2); (Plain_string, "close-bracket", "prev:comma", 1, 5);
       (Plain_string, "close-paren", "prev:open-paren", 1, 19); (Plain_string, "close-paren", "prev:comma", 1, 31) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hs "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hs "cli/tests/cloud_config.rs" "for_backend" 59 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 82);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "close-paren", "prev:open-paren", 1, 116);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 10); (Plain_string, "comma", "prev:open-paren", 0, 6) ];
    hs "cli/tests/cloud_config.rs" "new" 105 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 464); (Plain_string, "close-paren", "prev:open-paren", 0, 3);
       (Plain_string, "close-paren", "prev:open-paren", 0, 31); (Plain_string, "comma", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:comma", 0, 20); (Plain_string, "comma", "prev:open-paren", 0, 18);
       (Plain_string, "close-paren", "prev:comma", 0, 13); (Plain_string, "colon", "prev:open-brace", 1, 11);
       (Plain_string, "colon", "prev:open-brace", 2, 18); (Plain_string, "colon", "prev:open-brace", 3, 2);
       (Plain_string, "comma", "prev:colon", 3, 14); (Plain_string, "colon", "prev:comma", 3, 4);
       (Plain_string, "comma", "prev:colon", 3, 17); (Plain_string, "colon", "prev:comma", 3, 8) ];
    hs "cli/tests/cloud_config.rs" "command" 142 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 25);
       (Plain_string, "close-paren", "prev:open-paren", 0, 26); (Plain_string, "close-paren", "prev:open-paren", 0, 32) ];
    hs "cli/tests/cloud_config.rs" "output" 160 true
      [
       (Plain_string, "comma", "prev:comma", 0, 52); (Plain_string, "close-paren", "prev:open-paren", 0, 1) ];
    hs "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11) ];
    hs "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [
       (Plain_string, "colon", "prev:open-brace", 2, 18); (Plain_string, "colon", "prev:open-brace", 3, 2);
       (Plain_string, "comma", "prev:colon", 3, 7); (Plain_string, "colon", "prev:comma", 3, 4);
       (Plain_string, "comma", "prev:colon", 3, 14); (Plain_string, "colon", "prev:comma", 3, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 31);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:comma", 0, 20);
       (Plain_string, "colon", "prev:open-brace", 1, 11); (Plain_string, "colon", "prev:comma", 1, 17) ];
    hs "cli/tests/cloud_config.rs" "successful_json" 535 true
      [
       (Plain_string, "close-paren", "prev:comma", 0, 10) ];
    hs "cli/tests/cloud_config.rs" "check_registration" 764 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 59); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Plain_string, "comma", "prev:open-paren", 0, 12); (Plain_string, "comma", "prev:open-bracket", 0, 11);
       (Plain_string, "comma", "prev:comma", 0, 8); (Plain_string, "comma", "prev:comma", 0, 16);
       (Plain_string, "comma", "prev:comma", 0, 4); (Plain_string, "comma", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:comma", 0, 12); (Plain_string, "close-paren", "prev:comma", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 16) ];

    (* cli/tests/common/remote_exec.rs *)
    hs "cli/tests/common/remote_exec.rs" "start" 38 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 51); (Plain_string, "comma", "prev:open-bracket", 0, 10);
       (Plain_string, "comma", "prev:comma", 0, 8); (Plain_string, "close-bracket", "prev:comma", 0, 7);
       (Plain_string, "comma", "prev:open-paren", 0, 9); (Plain_string, "dot", "prev:colon", 1, 19);
       (Plain_string, "dot", "prev:colon", 1, 5) ];
    hs "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/daemon_startup.rs *)
    hs "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "close-paren", "prev:open-paren", 0, 3);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "dot", "prev:comma", 0, 1);
       (Plain_string, "comma", "prev:open-paren", 0, 20); (Plain_string, "dot", "prev:comma", 0, 1);
       (Plain_string, "comma", "prev:open-paren", 0, 21); (Plain_string, "dot", "prev:comma", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 1, 13); (Plain_string, "close-paren", "prev:comma", 1, 33) ];
    hs "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [
       (Plain_string, "semi", "prev:eq", 0, 12); (Plain_string, "close-paren", "prev:open-paren", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "close-paren", "prev:open-paren", 0, 5);
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:comma", 0, 37);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "pipe", "prev:comma", 0, 7);
       (Plain_string, "close-paren", "prev:pipe", 0, 15); (Plain_string, "pipe", "prev:comma", 0, 20);
       (Plain_string, "close-paren", "prev:pipe", 0, 21); (Plain_string, "close-paren", "prev:open-paren", 1, 6);
       (Plain_string, "close-paren", "prev:open-paren", 1, 18); (Plain_string, "comma", "prev:comma", 1, 20);
       (Plain_string, "open-brace", "prev:eq-eq", 0, 10); (Plain_string, "comma", "prev:open-paren", 1, 20);
       (Plain_string, "comma", "prev:open-paren", 1, 19); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Plain_string, "comma", "prev:open-paren", 0, 338); (Plain_string, "open-brace", "prev:eq-eq", 0, 17);
       (Plain_string, "close-brace", "prev:open-brace", 1, 22); (Plain_string, "open-brace", "prev:eq-eq", 0, 15);
       (Plain_string, "close-brace", "prev:open-brace", 1, 30); (Plain_string, "open-brace", "prev:eq-eq", 0, 10);
       (Plain_string, "close-brace", "prev:open-brace", 1, 22); (Plain_string, "close-brace", "prev:open-brace", 1, 25);
       (Plain_string, "dot", "prev:open-brace", 1, 233); (Raw_string, "comma", "prev:open-paren", 1, 295);
       (Plain_string, "open-brace", "prev:eq-eq", 0, 7); (Plain_string, "dot", "prev:open-brace", 1, 93);
       (Plain_string, "pipe", "prev:comma", 0, 5); (Plain_string, "close-paren", "prev:pipe", 0, 12);
       (Plain_string, "close-paren", "prev:not-eq", 0, 15); (Plain_string, "dot", "prev:open-brace", 1, 40);
       (Plain_string, "dot", "prev:open-brace", 1, 68); (Plain_string, "close-brace", "prev:open-brace", 1, 0);
       (Plain_string, "open-brace", "prev:eq-eq", 0, 16); (Plain_string, "close-brace", "prev:open-brace", 1, 27);
       (Plain_string, "close-brace", "prev:open-brace", 1, 25); (Plain_string, "semi", "prev:eq-eq", 0, 26);
       (Plain_string, "pipe", "prev:comma", 0, 16); (Plain_string, "close-paren", "prev:pipe", 0, 26);
       (Plain_string, "or-or", "prev:eq-eq", 0, 16); (Plain_string, "close-paren", "prev:open-paren", 1, 9);
       (Raw_string, "comma", "prev:comma", 1, 74); (Plain_string, "comma", "prev:open-bracket", 0, 21);
       (Plain_string, "comma", "prev:comma", 0, 18); (Plain_string, "comma", "prev:comma", 0, 14);
       (Plain_string, "comma", "prev:comma", 0, 18); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:comma", 0, 14); (Plain_string, "comma", "prev:comma", 0, 25);
       (Plain_string, "comma", "prev:comma", 0, 26); (Plain_string, "comma", "prev:comma", 0, 32);
       (Plain_string, "open-brace", "prev:eq-eq", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 6);
       (Plain_string, "dot", "prev:open-paren", 1, 4); (Plain_string, "dot", "prev:open-paren", 1, 4);
       (Plain_string, "comma", "prev:open-paren", 1, 9); (Plain_string, "dot", "prev:open-paren", 0, 10);
       (Plain_string, "dot", "prev:open-paren", 0, 17); (Plain_string, "dot", "prev:open-paren", 0, 4);
       (Plain_string, "dot", "prev:comma", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 20); (Plain_string, "semi", "prev:eq", 0, 26);
       (Plain_string, "pipe", "prev:comma", 0, 7); (Plain_string, "close-paren", "prev:pipe", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 2, 4); (Plain_string, "close-paren", "prev:open-paren", 2, 6);
       (Plain_string, "pipe", "prev:comma", 2, 3); (Plain_string, "pipe", "prev:pipe", 2, 7);
       (Plain_string, "close-paren", "prev:pipe", 2, 14); (Plain_string, "dot", "prev:open-paren", 1, 13);
       (Plain_string, "dot", "prev:open-paren", 1, 20); (Plain_string, "dot", "prev:open-paren", 1, 21);
       (Plain_string, "dot", "prev:comma", 1, 9); (Plain_string, "dot", "prev:open-bracket", 0, 15);
       (Plain_string, "pipe", "prev:comma", 0, 5); (Plain_string, "pipe", "prev:pipe", 0, 7);
       (Plain_string, "pipe", "prev:pipe", 0, 6); (Plain_string, "pipe", "prev:pipe", 0, 16);
       (Plain_string, "pipe", "prev:pipe", 0, 16); (Plain_string, "pipe", "prev:pipe", 0, 10);
       (Plain_string, "pipe", "prev:pipe", 0, 7); (Plain_string, "pipe", "prev:pipe", 0, 15);
       (Plain_string, "close-paren", "prev:pipe", 0, 15); (Plain_string, "close-paren", "prev:open-paren", 1, 38);
       (Plain_string, "close-brace", "prev:open-brace", 2, 9); (Plain_string, "close-brace", "prev:open-brace", 2, 5);
       (Plain_string, "close-paren", "prev:open-paren", 1, 38); (Plain_string, "open-brace", "prev:not-eq", 1, 15);
       (Plain_string, "close-paren", "prev:open-paren", 2, 17); (Plain_string, "close-paren", "prev:open-paren", 2, 31);
       (Raw_string, "close-brace", "prev:open-brace", 3, 116); (Raw_string, "close-brace", "prev:open-brace", 3, 64);
       (Plain_string, "close-paren", "prev:open-paren", 0, 28); (Plain_string, "pipe", "prev:comma", 1, 15);
       (Plain_string, "pipe", "prev:pipe", 1, 10); (Plain_string, "close-paren", "prev:pipe", 1, 16);
       (Plain_string, "or-or", "prev:eq-eq", 1, 14); (Plain_string, "open-brace", "prev:eq-eq", 2, 15);
       (Plain_string, "dot", "prev:open-paren", 3, 15); (Plain_string, "dot", "prev:comma", 3, 9);
       (Plain_string, "dot", "prev:open-paren", 3, 27); (Plain_string, "dot", "prev:comma", 3, 9);
       (Plain_string, "close-paren", "prev:open-paren", 3, 17); (Plain_string, "close-paren", "prev:open-paren", 3, 21);
       (Plain_string, "dot", "prev:open-paren", 3, 10); (Plain_string, "dot", "prev:comma", 3, 9);
       (Plain_string, "dot", "prev:open-paren", 3, 24); (Plain_string, "dot", "prev:comma", 3, 22);
       (Plain_string, "comma", "prev:open-bracket", 2, 10); (Plain_string, "comma", "prev:comma", 2, 6);
       (Plain_string, "close-bracket", "prev:comma", 2, 5); (Plain_string, "comma", "prev:comma", 2, 2);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 7); (Plain_string, "pipe", "prev:comma", 1, 14);
       (Plain_string, "close-paren", "prev:pipe", 1, 11); (Plain_string, "open-brace", "prev:eq-eq", 2, 11);
       (Byte_string, "close-paren", "prev:comma", 3, 21); (Plain_string, "semi", "prev:eq", 2, 36);
       (Plain_string, "comma", "prev:open-bracket", 2, 2); (Plain_string, "comma", "prev:comma", 2, 12);
       (Plain_string, "comma", "prev:comma", 2, 6); (Plain_string, "close-brace", "prev:semi", 2, 25);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 15); (Plain_string, "comma", "prev:open-bracket", 2, 8);
       (Plain_string, "comma", "prev:comma", 2, 12); (Plain_string, "comma", "prev:comma", 2, 9);
       (Plain_string, "comma", "prev:comma", 2, 9); (Plain_string, "comma", "prev:comma", 2, 9);
       (Plain_string, "close-bracket", "prev:comma", 2, 1); (Plain_string, "close-brace", "prev:semi", 2, 23);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 5); (Plain_string, "dot", "prev:open-bracket", 2, 8);
       (Plain_string, "dot", "prev:comma", 2, 16); (Byte_string, "close-paren", "prev:comma", 2, 9);
       (Plain_string, "close-brace", "prev:semi", 2, 28); (Plain_string, "open-brace", "prev:eq-eq", 1, 12);
       (Plain_string, "comma", "prev:open-bracket", 2, 9); (Plain_string, "comma", "prev:comma", 2, 9);
       (Plain_string, "comma", "prev:comma", 2, 6); (Plain_string, "comma", "prev:comma", 2, 16);
       (Plain_string, "comma", "prev:comma", 2, 9); (Plain_string, "comma", "prev:comma", 2, 1);
       (Plain_string, "close-bracket", "prev:comma", 2, 15); (Plain_string, "comma", "prev:open-paren", 2, 13);
       (Byte_string, "close-paren", "prev:comma", 2, 4); (Byte_string, "close-paren", "prev:comma", 2, 9);
       (Plain_string, "comma", "prev:open-paren", 2, 13); (Byte_string, "close-paren", "prev:comma", 2, 6);
       (Plain_string, "close-brace", "prev:semi", 2, 12); (Plain_string, "dot", "prev:open-bracket", 2, 5);
       (Plain_string, "dot", "prev:comma", 2, 2); (Plain_string, "dot", "prev:comma", 2, 13);
       (Plain_string, "open-brace", "prev:eq-eq", 2, 14); (Plain_string, "dot", "prev:open-bracket", 3, 16);
       (Plain_string, "dot", "prev:comma", 3, 5); (Plain_string, "comma", "prev:open-paren", 2, 14);
       (Byte_string, "close-paren", "prev:comma", 2, 9); (Plain_string, "close-brace", "prev:semi", 2, 38);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 16); (Plain_string, "dot", "prev:open-bracket", 2, 6);
       (Plain_string, "dot", "prev:comma", 2, 11); (Plain_string, "comma", "prev:open-paren", 2, 10);
       (Byte_string, "close-paren", "prev:comma", 2, 1); (Byte_string, "close-paren", "prev:comma", 2, 9);
       (Plain_string, "close-brace", "prev:semi", 2, 38); (Plain_string, "open-brace", "prev:eq-eq", 1, 6);
       (Plain_string, "dot", "prev:open-paren", 2, 6); (Plain_string, "comma", "prev:open-paren", 2, 10);
       (Byte_string, "close-paren", "prev:comma", 2, 1); (Byte_string, "close-paren", "prev:comma", 2, 9);
       (Plain_string, "comma", "prev:open-paren", 2, 23); (Byte_string, "close-paren", "prev:comma", 2, 8);
       (Plain_string, "close-brace", "prev:semi", 2, 24); (Plain_string, "comma", "prev:open-paren", 2, 16);
       (Byte_string, "close-paren", "prev:comma", 2, 0); (Plain_string, "open-brace", "prev:eq-eq", 2, 20);
       (Plain_string, "dot", "prev:open-paren", 3, 6); (Plain_string, "comma", "prev:open-paren", 3, 10);
       (Byte_string, "close-paren", "prev:comma", 3, 1); (Plain_string, "close-brace", "prev:semi", 3, 10);
       (Plain_string, "close-brace", "prev:open-brace", 3, 23); (Plain_string, "open-brace", "prev:eq-eq", 1, 16);
       (Plain_string, "dot", "prev:open-paren", 2, 6); (Plain_string, "comma", "prev:open-paren", 2, 10);
       (Byte_string, "close-paren", "prev:comma", 2, 1); (Plain_string, "close-brace", "prev:semi", 2, 21);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 10); (Plain_string, "dot", "prev:open-bracket", 2, 8);
       (Plain_string, "dot", "prev:comma", 2, 9); (Plain_string, "dot", "prev:comma", 2, 17);
       (Plain_string, "comma", "prev:open-paren", 2, 10); (Byte_string, "close-paren", "prev:comma", 2, 29);
       (Plain_string, "comma", "prev:open-paren", 2, 20); (Byte_string, "close-paren", "prev:comma", 2, 14);
       (Plain_string, "comma", "prev:open-paren", 2, 18); (Byte_string, "close-paren", "prev:comma", 2, 9);
       (Plain_string, "comma", "prev:open-paren", 2, 23); (Byte_string, "close-paren", "prev:comma", 2, 1);
       (Plain_string, "comma", "prev:open-paren", 2, 24); (Byte_string, "close-paren", "prev:comma", 2, 3);
       (Plain_string, "comma", "prev:open-paren", 2, 10); (Byte_string, "close-paren", "prev:comma", 2, 7);
       (Plain_string, "comma", "prev:open-paren", 2, 51); (Byte_string, "close-paren", "prev:comma", 2, 2);
       (Plain_string, "comma", "prev:open-paren", 2, 28); (Byte_string, "close-paren", "prev:comma", 2, 4);
       (Plain_string, "comma", "prev:open-paren", 2, 20); (Byte_string, "close-paren", "prev:comma", 2, 15);
       (Plain_string, "close-brace", "prev:semi", 2, 17); (Plain_string, "and-and", "prev:eq-eq", 1, 15);
       (Plain_string, "close-paren", "prev:open-paren", 2, 9); (Plain_string, "comma", "prev:open-paren", 3, 13);
       (Byte_string, "close-paren", "prev:comma", 3, 4); (Byte_string, "close-paren", "prev:comma", 2, 4);
       (Plain_string, "close-brace", "prev:semi", 2, 54); (Plain_string, "open-brace", "prev:eq-eq", 1, 15);
       (Byte_string, "close-paren", "prev:comma", 2, 4); (Plain_string, "close-brace", "prev:semi", 2, 59);
       (Plain_string, "dot", "prev:open-bracket", 3, 9); (Plain_string, "dot", "prev:comma", 3, 16);
       (Plain_string, "dot", "prev:open-bracket", 3, 9); (Plain_string, "dot", "prev:comma", 3, 23);
       (Plain_string, "fat-arrow", "prev:open-brace", 3, 15); (Byte_string, "comma", "prev:fat-arrow", 3, 4);
       (Plain_string, "fat-arrow", "prev:comma", 3, 17); (Byte_string, "comma", "prev:fat-arrow", 3, 1);
       (Plain_string, "pipe", "prev:comma", 3, 16); (Plain_string, "pipe", "prev:pipe", 3, 16);
       (Plain_string, "fat-arrow", "prev:pipe", 3, 26); (Byte_string, "comma", "prev:fat-arrow", 3, 3);
       (Plain_string, "comma", "prev:open-paren", 2, 46); (Plain_string, "open-brace", "prev:eq-eq", 2, 15);
       (Plain_string, "close-brace", "prev:open-brace", 3, 11); (Byte_string, "close-paren", "prev:comma", 3, 9);
       (Plain_string, "close-brace", "prev:open-brace", 4, 28); (Plain_string, "close-brace", "prev:open-brace", 4, 6);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 15); (Plain_string, "close-paren", "prev:open-paren", 2, 24);
       (Plain_string, "comma", "prev:open-paren", 2, 28); (Byte_string, "close-paren", "prev:comma", 2, 1);
       (Plain_string, "comma", "prev:open-paren", 2, 16); (Byte_string, "close-paren", "prev:comma", 2, 1);
       (Plain_string, "comma", "prev:open-paren", 2, 31); (Byte_string, "close-paren", "prev:comma", 2, 2);
       (Plain_string, "close-brace", "prev:semi", 2, 31); (Plain_string, "close-brace", "prev:open-brace", 2, 28);
       (Plain_string, "dot", "prev:comma", 2, 15); (Plain_string, "open-brace", "prev:eq-eq", 2, 6);
       (Plain_string, "semi", "prev:eq", 3, 36); (Plain_string, "close-paren", "prev:open-paren", 3, 19);
       (Plain_string, "colon", "prev:open-brace", 4, 9); (Plain_string, "comma", "prev:colon", 4, 20);
       (Plain_string, "colon", "prev:comma", 4, 4); (Plain_string, "comma", "prev:colon", 4, 12);
       (Plain_string, "colon", "prev:comma", 4, 7); (Plain_string, "colon", "prev:open-brace", 5, 10);
       (Plain_string, "colon", "prev:comma", 5, 2); (Plain_string, "colon", "prev:comma", 5, 9);
       (Plain_string, "comma", "prev:colon", 5, 20); (Plain_string, "colon", "prev:comma", 5, 3);
       (Plain_string, "colon", "prev:comma", 5, 10); (Plain_string, "comma", "prev:colon", 5, 5);
       (Plain_string, "colon", "prev:comma", 5, 11); (Plain_string, "comma", "prev:colon", 5, 5);
       (Plain_string, "colon", "prev:comma", 5, 6); (Plain_string, "comma", "prev:colon", 5, 3);
       (Plain_string, "colon", "prev:comma", 5, 14); (Plain_string, "close-brace", "prev:colon", 5, 6);
       (Plain_string, "colon", "prev:open-brace", 4, 9); (Plain_string, "comma", "prev:colon", 4, 20);
       (Plain_string, "colon", "prev:comma", 4, 4); (Plain_string, "comma", "prev:colon", 4, 9);
       (Plain_string, "colon", "prev:comma", 4, 7); (Plain_string, "colon", "prev:open-brace", 5, 4);
       (Plain_string, "comma", "prev:colon", 5, 12); (Plain_string, "colon", "prev:comma", 5, 7);
       (Plain_string, "comma", "prev:colon", 5, 20); (Plain_string, "colon", "prev:comma", 5, 4);
       (Plain_string, "close-brace", "prev:colon", 5, 5); (Plain_string, "close-paren", "prev:open-paren", 3, 45);
       (Plain_string, "close-paren", "prev:open-paren", 3, 23); (Plain_string, "comma", "prev:open-paren", 3, 18);
       (Byte_string, "close-paren", "prev:comma", 3, 2); (Plain_string, "comma", "prev:open-paren", 3, 13);
       (Byte_string, "close-paren", "prev:comma", 3, 4); (Byte_string, "close-paren", "prev:comma", 2, 4);
       (Plain_string, "close-brace", "prev:open-brace", 3, 54); (Plain_string, "close-brace", "prev:open-brace", 3, 55);
       (Plain_string, "open-brace", "prev:eq-eq", 1, 15); (Plain_string, "dot", "prev:open-paren", 2, 35);
       (Plain_string, "dot", "prev:comma", 2, 1); (Plain_string, "dot", "prev:open-bracket", 2, 7);
       (Plain_string, "dot", "prev:comma", 2, 57); (Plain_string, "dot", "prev:comma", 2, 11);
       (Plain_string, "comma", "prev:open-paren", 1, 7); (Byte_string, "close-paren", "prev:comma", 1, 9);
       (Plain_string, "comma", "prev:open-paren", 1, 7); (Byte_string, "close-paren", "prev:comma", 1, 18);
       (Plain_string, "comma", "prev:open-paren", 1, 6); (Byte_string, "close-paren", "prev:comma", 1, 10);
       (Plain_string, "comma", "prev:open-paren", 1, 9); (Byte_string, "close-paren", "prev:comma", 1, 32);
       (Plain_string, "comma", "prev:open-paren", 1, 9); (Byte_string, "close-paren", "prev:comma", 1, 32);
       (Plain_string, "close-paren", "prev:eq-eq", 4, 16); (Byte_string, "dot", "prev:open-paren", 5, 1);
       (Plain_string, "open-brace", "prev:eq-eq", 3, 6); (Plain_string, "close-paren", "prev:open-paren", 4, 10);
       (Plain_string, "semi", "prev:eq", 5, 0); (Plain_string, "and-and", "prev:eq-eq", 3, 10);
       (Plain_string, "close-paren", "prev:open-paren", 3, 11); (Plain_string, "close-paren", "prev:open-paren", 3, 11);
       (Plain_string, "and-and", "prev:eq-eq", 4, 16); (Plain_string, "open-brace", "prev:eq-eq", 4, 10);
       (Plain_string, "close-paren", "prev:open-paren", 5, 5); (Plain_string, "or-or", "prev:eq-eq", 4, 10);
       (Byte_string, "close-paren", "prev:eq-eq", 4, 9); (Plain_string, "open-brace", "prev:eq-eq", 4, 10);
       (Plain_string, "open-brace", "prev:eq-eq", 5, 24); (Byte_string, "and-and", "prev:eq-eq", 5, 7);
       (Plain_string, "close-paren", "prev:open-paren", 5, 7); (Byte_string, "or-or", "prev:eq-eq", 5, 7);
       (Byte_string, "close-paren", "prev:eq-eq", 5, 2); (Plain_string, "close-paren", "prev:open-paren", 5, 12);
       (Plain_string, "open-brace", "prev:eq-eq", 4, 46); (Plain_string, "close-paren", "prev:open-paren", 5, 31);
       (Plain_string, "close-bracket", "prev:open-bracket", 6, 16); (Plain_string, "close-bracket", "prev:open-bracket", 6, 23);
       (Plain_string, "close-bracket", "prev:open-bracket", 6, 16); (Plain_string, "close-bracket", "prev:open-bracket", 6, 16);
       (Plain_string, "open-brace", "prev:eq-eq", 4, 16); (Plain_string, "comma", "prev:open-bracket", 5, 10);
       (Plain_string, "comma", "prev:comma", 5, 6); (Plain_string, "close-bracket", "prev:comma", 5, 7);
       (Plain_string, "comma", "prev:comma", 5, 2); (Plain_string, "open-brace", "prev:eq-eq", 4, 11);
       (Plain_string, "close-paren", "prev:open-paren", 5, 10); (Plain_string, "close-paren", "prev:comma", 5, 26);
       (Plain_string, "pipe", "prev:comma", 4, 14); (Plain_string, "pipe", "prev:pipe", 4, 11);
       (Plain_string, "close-paren", "prev:pipe", 4, 15); (Plain_string, "semi", "prev:eq", 5, 34);
       (Plain_string, "comma", "prev:comma", 5, 58); (Plain_string, "close-paren", "prev:open-paren", 5, 11);
       (Plain_string, "close-paren", "prev:open-paren", 5, 11); (Plain_string, "close-paren", "prev:comma", 5, 28);
       (Plain_string, "open-brace", "prev:eq-eq", 4, 16); (Plain_string, "comma", "prev:open-paren", 5, 53);
       (Plain_string, "close-paren", "prev:comma", 5, 11); (Plain_string, "close-paren", "prev:comma", 5, 12);
       (Plain_string, "comma", "prev:open-paren", 5, 2); (Plain_string, "close-paren", "prev:comma", 5, 2);
       (Plain_string, "comma", "prev:open-paren", 5, 6); (Plain_string, "close-paren", "prev:comma", 5, 2);
       (Plain_string, "comma", "prev:open-paren", 5, 20); (Plain_string, "close-paren", "prev:comma", 5, 20);
       (Plain_string, "close-paren", "prev:open-paren", 5, 2); (Plain_string, "close-paren", "prev:open-paren", 5, 74);
       (Plain_string, "close-paren", "prev:open-paren", 6, 22); (Plain_string, "comma", "prev:open-paren", 6, 37);
       (Plain_string, "close-paren", "prev:open-paren", 5, 27); (Plain_string, "open-brace", "prev:eq-eq", 5, 15);
       (Plain_string, "close-paren", "prev:open-paren", 6, 90); (Plain_string, "close-paren", "prev:open-paren", 6, 28);
       (Plain_string, "close-paren", "prev:open-paren", 7, 31); (Plain_string, "close-brace", "prev:open-brace", 8, 16);
       (Plain_string, "close-brace", "prev:open-brace", 8, 23); (Plain_string, "close-bracket", "prev:open-bracket", 7, 16);
       (Plain_string, "open-brace", "prev:eq-eq", 4, 5); (Plain_string, "close-paren", "prev:open-paren", 5, 28);
       (Plain_string, "close-paren", "prev:open-paren", 5, 28); (Plain_string, "open-brace", "prev:eq-eq", 4, 7);
       (Plain_string, "close-paren", "prev:open-paren", 5, 23); (Plain_string, "comma", "prev:comma", 5, 6);
       (Plain_string, "close-paren", "prev:open-paren", 5, 1); (Plain_string, "close-paren", "prev:open-paren", 5, 27);
       (Plain_string, "close-paren", "prev:open-paren", 5, 21); (Plain_string, "comma", "prev:open-paren", 5, 20);
       (Plain_string, "comma", "prev:open-paren", 5, 7); (Plain_string, "close-paren", "prev:comma", 5, 7);
       (Plain_string, "close-paren", "prev:open-paren", 7, 10); (Plain_string, "close-paren", "prev:open-paren", 7, 6);
       (Plain_string, "close-paren", "prev:open-paren", 8, 5); (Plain_string, "close-paren", "prev:open-paren", 8, 11);
       (Plain_string, "close-paren", "prev:open-paren", 8, 14); (Plain_string, "close-paren", "prev:open-paren", 8, 10);
       (Plain_string, "close-paren", "prev:comma", 8, 17); (Plain_string, "close-paren", "prev:open-paren", 8, 6);
       (Plain_string, "close-paren", "prev:open-paren", 8, 12); (Plain_string, "close-paren", "prev:open-paren", 8, 4);
       (Plain_string, "close-paren", "prev:open-paren", 8, 11); (Plain_string, "close-paren", "prev:open-paren", 8, 14);
       (Plain_string, "close-paren", "prev:comma", 8, 31); (Plain_string, "close-paren", "prev:open-paren", 7, 22);
       (Plain_string, "open-brace", "prev:eq-eq", 4, 17); (Plain_string, "close-paren", "prev:comma", 5, 32);
       (Plain_string, "open-brace", "prev:eq-eq", 4, 10); (Plain_string, "close-paren", "prev:open-paren", 5, 27);
       (Plain_string, "close-paren", "prev:comma", 5, 25); (Plain_string, "close-paren", "prev:open-paren", 5, 17);
       (Plain_string, "close-paren", "prev:open-paren", 5, 26); (Plain_string, "open-brace", "prev:eq-eq", 4, 15);
       (Plain_string, "close-paren", "prev:open-paren", 6, 45); (Plain_string, "close-paren", "prev:open-paren", 6, 33);
       (Plain_string, "comma", "prev:open-paren", 6, 28); (Plain_string, "comma", "prev:open-paren", 2, 32);
       (Plain_string, "pipe", "prev:comma", 1, 7); (Plain_string, "pipe", "prev:pipe", 1, 15);
       (Plain_string, "pipe", "prev:pipe", 1, 14); (Plain_string, "pipe", "prev:pipe", 1, 11);
       (Plain_string, "close-paren", "prev:pipe", 1, 15); (Plain_string, "close-paren", "prev:eq-eq", 2, 7);
       (Plain_string, "close-paren", "prev:comma", 2, 30); (Plain_string, "comma", "prev:open-paren", 1, 38);
       (Plain_string, "and-and", "prev:eq-eq", 0, 7); (Plain_string, "comma", "prev:open-bracket", 0, 10);
       (Plain_string, "comma", "prev:comma", 0, 6); (Plain_string, "close-bracket", "prev:comma", 0, 4);
       (Plain_string, "comma", "prev:open-paren", 2, 59); (Plain_string, "close-paren", "prev:open-paren", 1, 4);
       (Plain_string, "close-paren", "prev:eq-eq", 1, 12); (Plain_string, "dot", "prev:open-paren", 1, 10);
       (Plain_string, "dot", "prev:comma", 1, 4); (Plain_string, "comma", "prev:open-paren", 1, 14);
       (Plain_string, "comma", "prev:open-paren", 1, 13); (Plain_string, "close-bracket", "prev:open-bracket", 2, 5);
       (Plain_string, "close-paren", "prev:open-paren", 2, 13); (Plain_string, "close-bracket", "prev:open-bracket", 2, 4);
       (Plain_string, "close-paren", "prev:eq-eq", 2, 10); (Plain_string, "close-bracket", "prev:open-bracket", 2, 19);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:comma", 0, 2) ];

    (* cli/tests/debug_clear_memories.rs *)
    hs "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/debug_models.rs *)
    hs "cli/tests/debug_models.rs" "codex_command" 6 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hs "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:open-paren", 0, 3); (Plain_string, "comma", "prev:comma", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 1, 12); (Plain_string, "close-paren", "prev:comma", 1, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:open-paren", 0, 200) ];
    hs "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-bracket", 0, 10); (Plain_string, "comma", "prev:comma", 0, 11);
       (Plain_string, "comma", "prev:comma", 0, 9); (Plain_string, "comma", "prev:comma", 0, 10);
       (Plain_string, "comma", "prev:comma", 0, 11); (Plain_string, "comma", "prev:comma", 0, 9);
       (Plain_string, "comma", "prev:comma", 0, 18); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:comma", 0, 14); (Plain_string, "comma", "prev:comma", 0, 20);
       (Plain_string, "comma", "prev:comma", 0, 13); (Plain_string, "comma", "prev:comma", 0, 32);
       (Plain_string, "comma", "prev:comma", 0, 26); (Plain_string, "comma", "prev:comma", 0, 25) ];
    hs "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-bracket", 0, 6);
       (Plain_string, "close-bracket", "prev:comma", 0, 6); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 24); (Plain_string, "close-paren", "prev:open-paren", 0, 39) ];

    (* cli/tests/doctor_path_safety.rs *)
    hs "cli/tests/doctor_path_safety.rs" "new" 36 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 1, 10);
       (Plain_string, "close-paren", "prev:open-paren", 1, 9); (Plain_string, "close-paren", "prev:comma", 1, 44);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:open-paren", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Raw_string, "comma", "prev:comma", 0, 228);
       (Plain_string, "comma", "prev:open-bracket", 0, 6); (Plain_string, "comma", "prev:comma", 0, 4);
       (Plain_string, "comma", "prev:comma", 0, 5); (Plain_string, "comma", "prev:comma", 0, 5);
       (Plain_string, "comma", "prev:comma", 0, 3); (Plain_string, "comma", "prev:comma", 0, 2);
       (Plain_string, "comma", "prev:comma", 0, 3); (Plain_string, "comma", "prev:comma", 0, 4);
       (Plain_string, "comma", "prev:comma", 0, 7); (Plain_string, "comma", "prev:comma", 2, 76);
       (Plain_string, "close-paren", "prev:open-paren", 1, 10); (Plain_string, "comma", "prev:comma", 1, 66);
       (Plain_string, "close-paren", "prev:open-paren", 0, 6); (Plain_string, "close-paren", "prev:comma", 0, 23);
       (Plain_string, "close-paren", "prev:open-paren", 0, 4) ];
    hs "cli/tests/doctor_path_safety.rs" "command" 118 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "comma", "prev:open-paren", 0, 4);
       (Plain_string, "comma", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:open-paren", 0, 24);
       (Plain_string, "comma", "prev:open-paren", 0, 20); (Plain_string, "close-paren", "prev:comma", 0, 1);
       (Plain_string, "comma", "prev:open-paren", 0, 26); (Plain_string, "close-paren", "prev:open-paren", 0, 26);
       (Plain_string, "comma", "prev:open-paren", 0, 36); (Plain_string, "close-paren", "prev:open-paren", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 11); (Plain_string, "close-paren", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 11); (Plain_string, "close-paren", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 12); (Plain_string, "comma", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:comma", 0, 4); (Plain_string, "comma", "prev:open-paren", 0, 6);
       (Plain_string, "close-paren", "prev:comma", 0, 1) ];

    (* cli/tests/exec_server.rs *)
    hs "cli/tests/exec_server.rs" "codex_command" 64 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 31);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:comma", 0, 32);
       (Plain_string, "colon", "prev:open-brace", 1, 11); (Plain_string, "colon", "prev:open-brace", 2, 18);
       (Plain_string, "colon", "prev:comma", 1, 17); (Plain_string, "colon", "prev:open-brace", 2, 18);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:open-paren", 0, 74);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "colon", "prev:open-brace", 1, 21);
       (Plain_string, "comma", "prev:colon", 1, 25); (Plain_string, "close-paren", "prev:open-paren", 0, 3);
       (Plain_string, "close-paren", "prev:open-paren", 0, 31); (Plain_string, "comma", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:comma", 0, 32); (Plain_string, "colon", "prev:open-brace", 1, 15);
       (Plain_string, "comma", "prev:colon", 1, 13); (Plain_string, "colon", "prev:comma", 1, 18);
       (Plain_string, "comma", "prev:colon", 1, 16); (Plain_string, "colon", "prev:comma", 1, 17);
       (Plain_string, "comma", "prev:colon", 1, 10); (Plain_string, "colon", "prev:comma", 1, 26);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 31);
       (Plain_string, "comma", "prev:fat-arrow", 2, 16); (Plain_string, "comma", "prev:fat-arrow", 2, 15);
       (Plain_string, "close-paren", "prev:open-paren", 2, 3); (Plain_string, "close-paren", "prev:open-paren", 2, 31);
       (Plain_string, "comma", "prev:open-paren", 2, 13); (Plain_string, "comma", "prev:comma", 2, 35);
       (Plain_string, "colon", "prev:open-brace", 2, 15); (Plain_string, "comma", "prev:colon", 2, 13);
       (Plain_string, "colon", "prev:comma", 2, 18); (Plain_string, "colon", "prev:comma", 2, 17);
       (Plain_string, "comma", "prev:colon", 2, 10); (Plain_string, "colon", "prev:comma", 2, 26);
       (Plain_string, "close-paren", "prev:open-paren", 1, 3); (Plain_string, "close-paren", "prev:open-paren", 1, 31);
       (Plain_string, "comma", "prev:open-paren", 1, 13); (Plain_string, "comma", "prev:comma", 1, 35);
       (Plain_string, "close-brace", "prev:open-brace", 1, 32); (Plain_string, "close-brace", "prev:open-brace", 1, 35);
       (Plain_string, "semi", "prev:eq", 0, 48); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:comma", 0, 32);
       (Plain_string, "comma", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:comma", 0, 16);
       (Raw_string, "comma", "prev:comma", 2, 56); (Plain_string, "colon", "prev:open-brace", 2, 6);
       (Plain_string, "colon", "prev:open-brace", 3, 4); (Plain_string, "close-brace", "prev:colon", 3, 34);
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:open-paren", 0, 13);
       (Plain_string, "comma", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:comma", 0, 16);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "comma", "prev:open-paren", 0, 22);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 14);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-bracket", 0, 11); (Plain_string, "comma", "prev:comma", 0, 8);
       (Plain_string, "comma", "prev:comma", 0, 16); (Plain_string, "comma", "prev:comma", 0, 20);
       (Plain_string, "comma", "prev:comma", 0, 48); (Plain_string, "comma", "prev:comma", 0, 59);
       (Plain_string, "close-paren", "prev:open-paren", 0, 29); (Plain_string, "close-paren", "prev:open-paren", 0, 38) ];
    hs "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 51); (Plain_string, "close-paren", "prev:open-paren", 0, 52) ];
    hs "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 39); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 0, 50); (Plain_string, "close-bracket", "prev:open-bracket", 0, 19) ];
    hs "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hs "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hs "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 2, 55); (Plain_string, "close-bracket", "prev:open-bracket", 1, 2);
       (Plain_string, "close-paren", "prev:open-paren", 2, 5); (Plain_string, "close-paren", "prev:comma", 2, 51) ];
    hs "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 15); (Plain_string, "close-bracket", "prev:open-bracket", 0, 12);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 7); (Plain_string, "close-bracket", "prev:open-bracket", 0, 4);
       (Plain_string, "comma", "prev:open-bracket", 1, 5); (Plain_string, "comma", "prev:comma", 1, 3);
       (Plain_string, "close-bracket", "prev:comma", 1, 9); (Plain_string, "close-bracket", "prev:open-bracket", 1, 10);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 10); (Plain_string, "close-bracket", "prev:open-bracket", 3, 3);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 5); (Plain_string, "close-bracket", "prev:open-bracket", 3, 11);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 5); (Plain_string, "close-bracket", "prev:open-bracket", 1, 5);
       (Plain_string, "close-paren", "prev:comma", 0, 72) ];

    (* cli/tests/features.rs *)
    hs "cli/tests/features.rs" "codex_command" 22 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/login.rs *)
    hs "cli/tests/login.rs" "codex_command" 33 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/login.rs" "workload_identity_command" 39 false
      [
       (Plain_string, "close-paren", "prev:comma", 0, 4); (Plain_string, "close-paren", "prev:comma", 0, 9) ];
    hs "cli/tests/login.rs" "write_file_auth_config" 51 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:comma", 0, 39) ];
    hs "cli/tests/login.rs" "read_auth_json" 59 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 9) ];

    (* cli/tests/marketplace_add.rs *)
    hs "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 15); (Plain_string, "close-paren", "prev:open-paren", 0, 28);
       (Plain_string, "close-paren", "prev:open-paren", 0, 32); (Raw_string, "comma", "prev:comma", 0, 165);
       (Plain_string, "close-paren", "prev:open-paren", 0, 40); (Raw_string, "comma", "prev:comma", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 25) ];

    (* cli/tests/marketplace_remove.rs *)
    hs "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [
       (Plain_string, "comma", "prev:colon", 1, 3); (Plain_string, "comma", "prev:colon", 1, 33);
       (Plain_string, "close-paren", "prev:open-paren", 1, 4) ];
    hs "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 15); (Plain_string, "close-paren", "prev:open-paren", 0, 32);
       (Plain_string, "close-paren", "prev:comma", 0, 2); (Plain_string, "close-paren", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:comma", 0, 9) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hs "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/mcp_add_remove.rs *)
    hs "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/mcp_list.rs *)
    hs "cli/tests/mcp_list.rs" "codex_command" 32 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [
       (Plain_string, "dot", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 0, 15) ];

    (* cli/tests/mcp_login.rs *)
    hs "cli/tests/mcp_login.rs" "new" 41 true
      [
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 8) ];
    hs "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 6); (Plain_string, "close-paren", "prev:open-paren", 0, 30);
       (Plain_string, "close-paren", "prev:open-paren", 1, 21); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Plain_string, "close-paren", "prev:open-paren", 0, 225) ];
    hs "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 43);
       (Plain_string, "colon", "prev:open-brace", 1, 6); (Plain_string, "colon", "prev:comma", 1, 22);
       (Plain_string, "comma", "prev:open-paren", 1, 12); (Plain_string, "colon", "prev:comma", 1, 14);
       (Plain_string, "comma", "prev:open-paren", 1, 8); (Plain_string, "colon", "prev:comma", 1, 24);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 4); (Plain_string, "colon", "prev:comma", 1, 32);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 4); (Plain_string, "colon", "prev:comma", 1, 16);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 8); (Plain_string, "colon", "prev:comma", 1, 46);
       (Plain_string, "colon", "prev:comma", 1, 37); (Plain_string, "close-brace", "prev:open-brace", 2, 18);
       (Plain_string, "close-brace", "prev:open-brace", 2, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 0, 6); (Plain_string, "close-paren", "prev:open-paren", 1, 13);
       (Plain_string, "colon", "prev:open-brace", 1, 12); (Plain_string, "comma", "prev:colon", 1, 17);
       (Plain_string, "colon", "prev:comma", 1, 10); (Plain_string, "comma", "prev:colon", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 13); (Plain_string, "comma", "prev:colon", 1, 18);
       (Plain_string, "colon", "prev:comma", 1, 5); (Plain_string, "comma", "prev:colon", 1, 8) ];
    hs "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 49); (Plain_string, "close-paren", "prev:open-paren", 1, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "comma", "prev:open-paren", 0, 16); (Plain_string, "close-paren", "prev:open-paren", 0, 3);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "colon", "prev:open-brace", 1, 8);
       (Plain_string, "colon", "prev:comma", 1, 21); (Plain_string, "colon", "prev:comma", 1, 16) ];
    hs "cli/tests/mcp_login.rs" "start" 136 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-bracket", 0, 3); (Plain_string, "comma", "prev:comma", 0, 5);
       (Plain_string, "comma", "prev:comma", 0, 6); (Plain_string, "close-bracket", "prev:comma", 0, 12);
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 2, 26) ];
    hs "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 3, 64); (Plain_string, "close-paren", "prev:open-paren", 2, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 25) ];
    hs "cli/tests/mcp_login.rs" "callback" 201 false
      [
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 12); (Plain_string, "comma", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:comma", 0, 9); (Plain_string, "comma", "prev:open-paren", 0, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 3) ];
    hs "cli/tests/mcp_login.rs" "finish" 212 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 24) ];
    hs "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 12);
       (Plain_string, "comma", "prev:comma", 0, 2); (Plain_string, "close-paren", "prev:comma", 1, 19);
       (Raw_string, "close-paren", "prev:at", 1, 310); (Plain_string, "close-paren", "prev:open-paren", 0, 29);
       (Plain_string, "close-paren", "prev:open-paren", 0, 16); (Plain_string, "close-paren", "prev:eq-eq", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 21);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 21); (Plain_string, "close-paren", "prev:comma", 0, 4);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 14); (Plain_string, "dot", "prev:open-paren", 0, 9);
       (Plain_string, "dot", "prev:comma", 0, 17); (Plain_string, "dot", "prev:open-paren", 0, 4);
       (Plain_string, "dot", "prev:comma", 0, 9); (Plain_string, "dot", "prev:open-paren", 0, 10);
       (Plain_string, "dot", "prev:comma", 0, 18); (Plain_string, "dot", "prev:open-paren", 0, 12);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 12); (Plain_string, "dot", "prev:open-paren", 0, 8);
       (Plain_string, "dot", "prev:open-paren", 1, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 17);
       (Plain_string, "colon", "prev:open-brace", 1, 11); (Plain_string, "comma", "prev:colon", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 10); (Plain_string, "colon", "prev:comma", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 9); (Plain_string, "comma", "prev:colon", 1, 17);
       (Plain_string, "colon", "prev:comma", 1, 12); (Plain_string, "comma", "prev:colon", 1, 17);
       (Plain_string, "colon", "prev:comma", 1, 13); (Plain_string, "comma", "prev:colon", 1, 18);
       (Plain_string, "colon", "prev:comma", 1, 10); (Plain_string, "colon", "prev:comma", 1, 6);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 8) ];

    (* cli/tests/plugin_cli.rs *)
    hs "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 30) ];
    hs "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 4) ];
    hs "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hs "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [
       (Plain_string, "comma", "prev:colon", 1, 5) ];
    hs "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [
       (Raw_string, "comma", "prev:comma", 0, 26) ];
    hs "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 16);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Raw_string, "comma", "prev:comma", 0, 65) ];
    hs "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [
       (Raw_string, "comma", "prev:comma", 0, 165) ];
    hs "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [
       (Raw_string, "comma", "prev:comma", 0, 215) ];
    hs "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [
       (Plain_string, "comma", "prev:comma", 0, 5) ];
    hs "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hs "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [
       (Plain_string, "comma", "prev:comma", 0, 5) ];
    hs "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [
       (Plain_string, "comma", "prev:comma", 0, 5) ];
    hs "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 16); (Plain_string, "comma", "prev:comma", 0, 15);
       (Plain_string, "comma", "prev:comma", 0, 5) ];
    hs "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 20);
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "comma", "prev:comma", 0, 14);
       (Plain_string, "close-paren", "prev:open-paren", 0, 6); (Plain_string, "close-paren", "prev:open-paren", 0, 14);
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 22); (Plain_string, "comma", "prev:comma", 0, 22) ];
    hs "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 20);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "comma", "prev:comma", 0, 18) ];
    hs "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 26); (Plain_string, "comma", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 0, 2) ];
    hs "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [
       (Raw_string, "comma", "prev:comma", 0, 70) ];
    hs "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [
       (Raw_string, "comma", "prev:comma", 0, 97) ];
    hs "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 50); (Plain_string, "close-paren", "prev:open-paren", 0, 7) ];
    hs "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 30); (Plain_string, "close-paren", "prev:open-paren", 0, 20) ];
    hs "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [
       (Plain_string, "colon", "prev:open-brace", 2, 4); (Plain_string, "close-paren", "prev:open-paren", 2, 17);
       (Plain_string, "colon", "prev:comma", 2, 6); (Plain_string, "colon", "prev:open-brace", 3, 6);
       (Plain_string, "comma", "prev:colon", 3, 3); (Plain_string, "colon", "prev:comma", 3, 7);
       (Plain_string, "close-brace", "prev:colon", 3, 6); (Plain_string, "colon", "prev:open-brace", 1, 4);
       (Plain_string, "comma", "prev:colon", 1, 5); (Plain_string, "colon", "prev:comma", 1, 7);
       (Plain_string, "comma", "prev:open-bracket", 0, 6); (Plain_string, "comma", "prev:comma", 0, 4);
       (Plain_string, "comma", "prev:comma", 0, 13); (Plain_string, "close-bracket", "prev:comma", 0, 5);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:open-bracket", 0, 6);
       (Plain_string, "comma", "prev:comma", 0, 4); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "close-bracket", "prev:comma", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 0, 12);
       (Plain_string, "comma", "prev:comma", 0, 39); (Plain_string, "close-paren", "prev:open-paren", 0, 8) ];
    hs "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 25); (Raw_string, "comma", "prev:comma", 0, 35);
       (Plain_string, "comma", "prev:open-paren", 0, 22); (Plain_string, "comma", "prev:comma", 0, 80) ];
    hs "cli/tests/plugin_cli.rs" "new" 1222 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:open-paren", 0, 124);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "colon", "prev:open-brace", 1, 2);
       (Plain_string, "colon", "prev:comma", 1, 4); (Plain_string, "comma", "prev:colon", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 5); (Plain_string, "comma", "prev:colon", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 19); (Plain_string, "comma", "prev:colon", 1, 9);
       (Plain_string, "colon", "prev:comma", 1, 21); (Plain_string, "comma", "prev:colon", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 7); (Plain_string, "colon", "prev:open-brace", 2, 7);
       (Plain_string, "comma", "prev:colon", 2, 5); (Plain_string, "colon", "prev:comma", 2, 12);
       (Plain_string, "comma", "prev:colon", 2, 6); (Plain_string, "colon", "prev:comma", 2, 11);
       (Plain_string, "comma", "prev:colon", 2, 13); (Plain_string, "colon", "prev:comma", 2, 9);
       (Plain_string, "colon", "prev:comma", 2, 19); (Plain_string, "comma", "prev:open-paren", 2, 16);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 28);
       (Plain_string, "comma", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:comma", 0, 6);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:comma", 0, 20);
       (Plain_string, "comma", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:comma", 0, 11);
       (Plain_string, "colon", "prev:open-brace", 1, 7); (Plain_string, "colon", "prev:comma", 1, 10);
       (Plain_string, "colon", "prev:open-brace", 2, 15) ];
    hs "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "colon", "prev:open-brace", 1, 4); (Plain_string, "comma", "prev:colon", 1, 14);
       (Plain_string, "colon", "prev:comma", 1, 7); (Plain_string, "colon", "prev:open-brace", 2, 4);
       (Plain_string, "comma", "prev:colon", 2, 6); (Plain_string, "colon", "prev:comma", 2, 6);
       (Plain_string, "colon", "prev:open-brace", 3, 6); (Plain_string, "comma", "prev:colon", 3, 5);
       (Plain_string, "colon", "prev:comma", 3, 4); (Plain_string, "close-brace", "prev:colon", 3, 16);
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Plain_string, "comma", "prev:comma", 0, 13); (Plain_string, "close-bracket", "prev:open-bracket", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:open-paren", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 20);
       (Plain_string, "colon", "prev:open-brace", 1, 8); (Plain_string, "comma", "prev:colon", 1, 21);
       (Plain_string, "colon", "prev:comma", 1, 4); (Plain_string, "comma", "prev:colon", 1, 6);
       (Plain_string, "colon", "prev:comma", 1, 15); (Plain_string, "comma", "prev:colon", 1, 14);
       (Plain_string, "colon", "prev:comma", 1, 7); (Plain_string, "comma", "prev:colon", 1, 5);
       (Plain_string, "colon", "prev:comma", 1, 9); (Plain_string, "colon", "prev:comma", 1, 7);
       (Plain_string, "colon", "prev:comma", 1, 6); (Plain_string, "colon", "prev:open-brace", 2, 6);
       (Plain_string, "comma", "prev:colon", 2, 5); (Plain_string, "colon", "prev:comma", 2, 4);
       (Plain_string, "close-paren", "prev:open-paren", 2, 7); (Plain_string, "close-paren", "prev:open-paren", 2, 6);
       (Plain_string, "colon", "prev:comma", 1, 13); (Plain_string, "comma", "prev:colon", 1, 9);
       (Plain_string, "colon", "prev:comma", 1, 10); (Plain_string, "close-brace", "prev:colon", 1, 10) ];
    hs "cli/tests/plugin_cli.rs" "run" 1295 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 14);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 18);
       (Plain_string, "comma", "prev:open-paren", 0, 52); (Plain_string, "close-paren", "prev:comma", 0, 1) ];
    hs "cli/tests/plugin_cli.rs" "success" 1309 true
      [
       (Plain_string, "comma", "prev:comma", 0, 2) ];
    hs "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [
       (Plain_string, "colon", "prev:open-brace", 1, 9); (Plain_string, "colon", "prev:open-brace", 2, 8);
       (Plain_string, "colon", "prev:comma", 2, 4); (Plain_string, "comma", "prev:colon", 2, 6);
       (Plain_string, "colon", "prev:comma", 2, 15); (Plain_string, "colon", "prev:comma", 2, 7);
       (Plain_string, "comma", "prev:colon", 2, 5); (Plain_string, "colon", "prev:comma", 2, 9);
       (Plain_string, "colon", "prev:comma", 2, 7); (Plain_string, "colon", "prev:comma", 2, 6);
       (Plain_string, "colon", "prev:open-brace", 3, 6); (Plain_string, "comma", "prev:colon", 3, 6);
       (Plain_string, "colon", "prev:comma", 3, 2); (Plain_string, "colon", "prev:comma", 2, 13);
       (Plain_string, "comma", "prev:colon", 2, 9); (Plain_string, "colon", "prev:comma", 2, 10);
       (Plain_string, "close-brace", "prev:colon", 2, 6); (Plain_string, "colon", "prev:comma", 1, 9) ];

    (* cli/tests/queue.rs *)
    hs "cli/tests/queue.rs" "socket_test_home" 31 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4) ];
    hs "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 26); (Plain_string, "close-bracket", "prev:open-bracket", 0, 6);
       (Plain_string, "close-paren", "prev:comma", 0, 10); (Plain_string, "close-bracket", "prev:open-bracket", 0, 6);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 12); (Plain_string, "close-bracket", "prev:open-bracket", 0, 15);
       (Plain_string, "colon", "prev:open-brace", 1, 2); (Plain_string, "close-bracket", "prev:open-bracket", 1, 2);
       (Plain_string, "colon", "prev:comma", 1, 6); (Plain_string, "colon", "prev:open-brace", 2, 9);
       (Plain_string, "comma", "prev:colon", 2, 23); (Plain_string, "colon", "prev:comma", 2, 9);
       (Plain_string, "close-paren", "prev:open-paren", 0, 32); (Plain_string, "close-bracket", "prev:open-bracket", 0, 6);
       (Plain_string, "close-paren", "prev:comma", 0, 11); (Plain_string, "close-paren", "prev:open-paren", 0, 21);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 6); (Plain_string, "close-paren", "prev:comma", 0, 16);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 6); (Plain_string, "close-bracket", "prev:open-bracket", 0, 8);
       (Plain_string, "colon", "prev:open-brace", 2, 2); (Plain_string, "close-bracket", "prev:open-bracket", 2, 2);
       (Plain_string, "colon", "prev:comma", 2, 6); (Plain_string, "colon", "prev:open-brace", 3, 16);
       (Plain_string, "colon", "prev:open-brace", 4, 2); (Plain_string, "comma", "prev:colon", 4, 20);
       (Plain_string, "colon", "prev:comma", 4, 5); (Plain_string, "close-bracket", "prev:open-bracket", 4, 6);
       (Plain_string, "close-bracket", "prev:open-bracket", 4, 5); (Plain_string, "colon", "prev:comma", 4, 19);
       (Plain_string, "close-bracket", "prev:open-bracket", 4, 6); (Plain_string, "close-bracket", "prev:open-bracket", 4, 19);
       (Plain_string, "colon", "prev:open-brace", 2, 2); (Plain_string, "close-bracket", "prev:open-bracket", 2, 2);
       (Plain_string, "colon", "prev:comma", 2, 5); (Plain_string, "colon", "prev:open-brace", 3, 4);
       (Plain_string, "colon", "prev:comma", 3, 7); (Plain_string, "close-brace", "prev:colon", 3, 16);
       (Plain_string, "colon", "prev:open-brace", 2, 2); (Plain_string, "close-bracket", "prev:open-bracket", 2, 2);
       (Plain_string, "colon", "prev:comma", 2, 5); (Plain_string, "colon", "prev:open-brace", 3, 4);
       (Plain_string, "colon", "prev:comma", 3, 7); (Plain_string, "comma", "prev:colon", 3, 75);
       (Plain_string, "comma", "prev:open-paren", 1, 11); (Plain_string, "colon", "prev:open-brace", 2, 6);
       (Plain_string, "colon", "prev:open-brace", 3, 6); (Plain_string, "colon", "prev:open-brace", 4, 6);
       (Plain_string, "colon", "prev:open-brace", 5, 4); (Plain_string, "close-brace", "prev:colon", 5, 9);
       (Plain_string, "colon", "prev:comma", 4, 3); (Raw_string, "close-brace", "prev:colon", 4, 12);
       (Plain_string, "comma", "prev:open-paren", 1, 13); (Plain_string, "colon", "prev:open-brace", 2, 5);
       (Plain_string, "colon", "prev:open-brace", 3, 4); (Plain_string, "colon", "prev:comma", 3, 7);
       (Plain_string, "close-brace", "prev:colon", 3, 35); (Plain_string, "close-paren", "prev:open-paren", 2, 22);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 6); (Plain_string, "close-bracket", "prev:open-bracket", 2, 6);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 8); (Plain_string, "close-bracket", "prev:open-bracket", 2, 2);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 2) ];
    hs "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:comma", 0, 34);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:open-paren", 0, 7);
       (Plain_string, "comma", "prev:open-bracket", 1, 8); (Plain_string, "comma", "prev:comma", 1, 23);
       (Plain_string, "comma", "prev:comma", 1, 18); (Plain_string, "comma", "prev:comma", 1, 5);
       (Plain_string, "comma", "prev:open-bracket", 1, 5); (Plain_string, "comma", "prev:comma", 1, 8);
       (Plain_string, "comma", "prev:comma", 1, 23); (Plain_string, "comma", "prev:comma", 1, 18);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:comma", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 8); (Plain_string, "comma", "prev:open-bracket", 0, 8);
       (Plain_string, "comma", "prev:comma", 0, 9); (Plain_string, "close-bracket", "prev:comma", 0, 12) ];
    hs "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hs "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "close-paren", "prev:open-paren", 0, 5);
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "comma", "prev:open-paren", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "comma", "prev:open-bracket", 0, 5);
       (Plain_string, "comma", "prev:comma", 0, 2); (Plain_string, "close-bracket", "prev:comma", 0, 1);
       (Plain_string, "comma", "prev:open-bracket", 0, 8); (Plain_string, "comma", "prev:comma", 0, 9);
       (Plain_string, "close-bracket", "prev:comma", 0, 12); (Plain_string, "close-paren", "prev:open-paren", 0, 62) ];

    (* cli/tests/rollout_trace.rs *)
    hs "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "comma", "prev:open-bracket", 0, 5);
       (Plain_string, "close-bracket", "prev:comma", 0, 12); (Plain_string, "comma", "prev:comma", 0, 2);
       (Plain_string, "close-paren", "prev:open-paren", 0, 10) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hs "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 1, 9);
       (Plain_string, "close-paren", "prev:open-paren", 1, 5); (Plain_string, "comma", "prev:comma", 1, 51) ];
    hs "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 11);
       (Plain_string, "comma", "prev:open-paren", 0, 82); (Plain_string, "dot", "prev:open-paren", 0, 26);
       (Plain_string, "dot", "prev:open-paren", 0, 4); (Plain_string, "dot", "prev:open-paren", 0, 16);
       (Plain_string, "close-paren", "prev:open-paren", 1, 124); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 31);
       (Plain_string, "comma", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:comma", 0, 20);
       (Plain_string, "comma", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:comma", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 39); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 19);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:open-paren", 0, 14);
       (Plain_string, "close-paren", "prev:open-paren", 0, 25); (Plain_string, "close-paren", "prev:open-paren", 0, 26);
       (Plain_string, "close-paren", "prev:open-paren", 0, 32); (Plain_string, "comma", "prev:open-bracket", 0, 2);
       (Plain_string, "close-bracket", "prev:comma", 0, 35); (Plain_string, "comma", "prev:open-bracket", 0, 2);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 2);
       (Plain_string, "close-paren", "prev:open-paren", 0, 48); (Plain_string, "close-paren", "prev:eq", 0, 5);
       (Plain_string, "close-paren", "prev:open-paren", 0, 52); (Plain_string, "close-paren", "prev:eq", 0, 5);
       (Plain_string, "close-paren", "prev:open-paren", 0, 48); (Plain_string, "comma", "prev:comma", 0, 135) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hs "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 25); (Plain_string, "close-paren", "prev:open-paren", 0, 48);
       (Plain_string, "close-paren", "prev:open-paren", 1, 45); (Plain_string, "close-paren", "prev:open-paren", 0, 52);
       (Plain_string, "close-paren", "prev:open-paren", 1, 21); (Plain_string, "comma", "prev:open-bracket", 1, 2);
       (Plain_string, "comma", "prev:comma", 1, 26); (Plain_string, "close-bracket", "prev:comma", 1, 13);
       (Plain_string, "close-paren", "prev:open-paren", 1, 38); (Plain_string, "close-paren", "prev:open-paren", 2, 67) ];

    (* cli/tests/sandbox_tty.rs *)
    hs "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 2, 9); (Byte_string, "dot", "prev:open-paren", 3, 1);
       (Plain_string, "close-paren", "prev:open-paren", 0, 24); (Plain_string, "close-paren", "prev:comma", 0, 31);
       (Plain_string, "close-paren", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:comma", 0, 8) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hs "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "comma", "prev:open-bracket", 0, 2);
       (Plain_string, "comma", "prev:comma", 0, 26); (Plain_string, "close-bracket", "prev:comma", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 52); (Plain_string, "close-paren", "prev:open-paren", 1, 52);
       (Plain_string, "close-paren", "prev:comma", 0, 32) ];
    hs "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:comma", 0, 117);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-bracket", 0, 7);
       (Plain_string, "comma", "prev:comma", 0, 2); (Plain_string, "close-bracket", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:open-paren", 0, 23);
       (Plain_string, "close-paren", "prev:open-paren", 0, 48); (Plain_string, "close-paren", "prev:open-paren", 1, 60);
       (Plain_string, "close-paren", "prev:comma", 0, 37) ];
    hs "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:comma", 0, 117);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 0, 31);
       (Plain_string, "comma", "prev:open-paren", 0, 10) ];
    hs "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "close-paren", "prev:open-paren", 0, 15);
       (Plain_string, "close-bracket", "prev:open-bracket", 0, 6); (Plain_string, "close-paren", "prev:comma", 0, 5) ];
    hs "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "close-bracket", "prev:open-bracket", 0, 6);
       (Plain_string, "comma", "prev:comma", 0, 5); (Plain_string, "close-paren", "prev:comma", 0, 7) ];
    hs "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hs "cli/tests/update.rs" "codex_command" 6 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10) ];

    (* cli/tests/worktree.rs *)
    hs "cli/tests/worktree.rs" "git" 20 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "comma", "prev:open-bracket", 0, 2);
       (Plain_string, "comma", "prev:comma", 0, 23); (Plain_string, "comma", "prev:comma", 0, 2);
       (Plain_string, "comma", "prev:comma", 0, 31); (Plain_string, "comma", "prev:comma", 0, 2) ];
    hs "cli/tests/worktree.rs" "feed" 44 false
      [
       (Byte_string, "open-brace", "prev:eq-eq", 1, 7); (Byte_string, "close-paren", "prev:open-paren", 2, 9);
       (Byte_string, "open-brace", "prev:eq-eq", 1, 6); (Byte_string, "close-paren", "prev:open-paren", 2, 10);
       (Byte_string, "dot", "prev:bang", 2, 7); (Byte_string, "dot", "prev:bang", 2, 6) ];
    hs "cli/tests/worktree.rs" "rejected_start" 77 true
      [
       (Plain_string, "close-paren", "prev:comma", 5, 37); (Plain_string, "comma", "prev:comma", 1, 74);
       (Plain_string, "close-paren", "prev:open-paren", 0, 29); (Plain_string, "close-paren", "prev:comma", 0, 8) ];
    hs "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 0, 6); (Plain_string, "close-paren", "prev:open-paren", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "comma", "prev:comma", 0, 35);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "comma", "prev:comma", 0, 34);
       (Plain_string, "close-paren", "prev:open-paren", 0, 6); (Plain_string, "close-paren", "prev:open-paren", 0, 18);
       (Plain_string, "comma", "prev:comma", 0, 97); (Plain_string, "comma", "prev:open-bracket", 0, 4);
       (Plain_string, "close-bracket", "prev:comma", 0, 7); (Plain_string, "comma", "prev:open-bracket", 0, 3);
       (Plain_string, "close-bracket", "prev:comma", 0, 1); (Plain_string, "comma", "prev:open-bracket", 0, 6);
       (Plain_string, "comma", "prev:comma", 0, 7); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:comma", 0, 2); (Plain_string, "close-bracket", "prev:comma", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Raw_string, "comma", "prev:open-paren", 0, 581);
       (Plain_string, "comma", "prev:eq-eq", 0, 6); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "comma", "prev:comma", 0, 33); (Plain_string, "close-paren", "prev:open-paren", 0, 18);
       (Plain_string, "comma", "prev:comma", 0, 52); (Plain_string, "close-paren", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 13); (Plain_string, "close-paren", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "comma", "prev:open-paren", 0, 10);
       (Plain_string, "close-paren", "prev:open-paren", 0, 9); (Plain_string, "close-paren", "prev:comma", 0, 37);
       (Plain_string, "dot", "prev:open-paren", 0, 10); (Plain_string, "dot", "prev:open-paren", 0, 17);
       (Plain_string, "dot", "prev:open-paren", 0, 8); (Plain_string, "dot", "prev:comma", 0, 19);
       (Plain_string, "dot", "prev:open-paren", 0, 8); (Plain_string, "dot", "prev:comma", 0, 19);
       (Plain_string, "dot", "prev:open-paren", 0, 4); (Plain_string, "dot", "prev:comma", 0, 14);
       (Plain_string, "dot", "prev:open-paren", 0, 12); (Plain_string, "dot", "prev:comma", 0, 21);
       (Plain_string, "dot", "prev:open-paren", 0, 27); (Plain_string, "dot", "prev:comma", 0, 3);
       (Plain_string, "dot", "prev:open-paren", 0, 49); (Plain_string, "dot", "prev:comma", 0, 5);
       (Plain_string, "comma", "prev:open-bracket", 0, 21); (Plain_string, "comma", "prev:comma", 0, 18);
       (Plain_string, "comma", "prev:comma", 0, 14); (Plain_string, "comma", "prev:comma", 0, 13);
       (Plain_string, "comma", "prev:comma", 0, 4); (Plain_string, "comma", "prev:comma", 0, 9);
       (Plain_string, "comma", "prev:comma", 0, 6); (Plain_string, "comma", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:comma", 0, 14); (Plain_string, "open-brace", "prev:eq-eq", 0, 6);
       (Plain_string, "close-paren", "prev:open-paren", 1, 38); (Plain_string, "close-brace", "prev:open-brace", 2, 9);
       (Plain_string, "close-brace", "prev:open-brace", 2, 5); (Plain_string, "close-paren", "prev:open-paren", 1, 17);
       (Plain_string, "close-paren", "prev:open-paren", 1, 31); (Raw_string, "comma", "prev:comma", 1, 64);
       (Plain_string, "comma", "prev:open-bracket", 1, 10); (Plain_string, "comma", "prev:comma", 1, 6);
       (Plain_string, "close-bracket", "prev:comma", 1, 4); (Plain_string, "dot", "prev:open-bracket", 0, 10);
       (Plain_string, "dot", "prev:comma", 0, 8); (Plain_string, "dot", "prev:comma", 0, 9);
       (Plain_string, "dot", "prev:comma", 0, 15); (Plain_string, "dot", "prev:comma", 0, 2);
       (Plain_string, "dot", "prev:comma", 0, 39); (Plain_string, "dot", "prev:open-paren", 0, 10);
       (Plain_string, "dot", "prev:comma", 0, 4); (Plain_string, "semi", "prev:eq", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 2, 18); (Plain_string, "comma", "prev:comma", 2, 31);
       (Plain_string, "comma", "prev:open-bracket", 2, 6); (Plain_string, "comma", "prev:comma", 2, 7);
       (Plain_string, "comma", "prev:comma", 2, 13); (Plain_string, "comma", "prev:comma", 2, 3);
       (Plain_string, "comma", "prev:comma", 2, 17); (Plain_string, "close-paren", "prev:open-paren", 2, 18);
       (Plain_string, "close-paren", "prev:comma", 2, 0); (Plain_string, "close-paren", "prev:open-paren", 1, 8);
       (Plain_string, "close-paren", "prev:open-paren", 1, 3); (Plain_string, "comma", "prev:open-paren", 1, 38);
       (Plain_string, "colon", "prev:open-brace", 2, 11); (Plain_string, "colon", "prev:open-brace", 3, 18);
       (Plain_string, "colon", "prev:open-brace", 4, 2); (Plain_string, "comma", "prev:colon", 4, 4);
       (Plain_string, "colon", "prev:comma", 4, 4); (Plain_string, "comma", "prev:colon", 4, 4);
       (Plain_string, "colon", "prev:comma", 4, 8); (Plain_string, "close-brace", "prev:colon", 4, 55);
       (Plain_string, "close-paren", "prev:open-paren", 1, 4); (Plain_string, "close-paren", "prev:open-paren", 1, 9);
       (Plain_string, "close-paren", "prev:open-paren", 1, 4); (Plain_string, "close-paren", "prev:open-paren", 1, 13);
       (Plain_string, "comma", "prev:open-bracket", 3, 8); (Plain_string, "comma", "prev:comma", 3, 4);
       (Plain_string, "close-bracket", "prev:comma", 3, 11); (Plain_string, "close-paren", "prev:open-paren", 3, 9);
       (Plain_string, "close-paren", "prev:open-paren", 3, 20); (Plain_string, "comma", "prev:open-bracket", 3, 9);
       (Plain_string, "comma", "prev:comma", 3, 10); (Plain_string, "close-bracket", "prev:comma", 3, 17);
       (Plain_string, "comma", "prev:open-paren", 2, 12); (Plain_string, "close-paren", "prev:comma", 2, 17);
       (Plain_string, "dot", "prev:open-paren", 2, 8); (Plain_string, "and-and", "prev:eq-eq", 1, 6);
       (Plain_string, "dot", "prev:open-bracket", 2, 2); (Plain_string, "dot", "prev:comma", 2, 30);
       (Plain_string, "dot", "prev:open-bracket", 2, 9); (Plain_string, "dot", "prev:comma", 2, 5);
       (Plain_string, "dot", "prev:comma", 2, 4); (Plain_string, "close-paren", "prev:open-paren", 3, 19);
       (Plain_string, "dot", "prev:open-brace", 3, 14); (Plain_string, "dot", "prev:open-bracket", 2, 4);
       (Plain_string, "dot", "prev:open-bracket", 2, 4); (Plain_string, "close-paren", "prev:open-paren", 2, 6);
       (Plain_string, "dot", "prev:open-bracket", 2, 2); (Plain_string, "dot", "prev:comma", 2, 23);
       (Plain_string, "dot", "prev:comma", 2, 2); (Plain_string, "comma", "prev:open-paren", 2, 81);
       (Plain_string, "open-brace", "prev:eq-eq", 2, 8); (Plain_string, "close-paren", "prev:comma", 3, 19);
       (Plain_string, "dot", "prev:open-bracket", 3, 4); (Plain_string, "dot", "prev:comma", 3, 15);
       (Plain_string, "dot", "prev:open-paren", 3, 17); (Plain_string, "comma", "prev:comma", 3, 36);
       (Plain_string, "close-paren", "prev:open-paren", 3, 10); (Plain_string, "close-paren", "prev:comma", 3, 8);
       (Plain_string, "dot", "prev:open-bracket", 2, 2); (Plain_string, "comma", "prev:open-paren", 2, 45);
       (Plain_string, "comma", "prev:comma", 2, 60); (Plain_string, "close-paren", "prev:open-paren", 2, 9);
       (Plain_string, "close-paren", "prev:open-paren", 1, 11); (Plain_string, "and-and", "prev:eq-eq", 1, 6);
       (Plain_string, "close-paren", "prev:comma", 2, 19); (Plain_string, "dot", "prev:open-paren", 2, 17);
       (Plain_string, "close-paren", "prev:open-paren", 5, 13); (Plain_string, "close-bracket", "prev:open-bracket", 5, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 4); (Plain_string, "and-and", "prev:eq-eq", 7, 4);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 7); (Plain_string, "close-bracket", "prev:open-bracket", 8, 4);
       (Plain_string, "close-paren", "prev:open-paren", 5, 31); (Plain_string, "close-paren", "prev:open-paren", 5, 25);
       (Plain_string, "close-paren", "prev:open-paren", 5, 19); (Plain_string, "close-paren", "prev:open-paren", 6, 37);
       (Plain_string, "close-paren", "prev:comma", 2, 8); (Plain_string, "close-paren", "prev:open-paren", 2, 25);
       (Plain_string, "close-paren", "prev:comma", 2, 8); (Plain_string, "close-paren", "prev:open-paren", 2, 9);
       (Plain_string, "close-paren", "prev:open-paren", 2, 21); (Plain_string, "close-paren", "prev:comma", 2, 8);
       (Byte_string, "dot", "prev:open-paren", 3, 24); (Plain_string, "close-bracket", "prev:open-bracket", 3, 13);
       (Plain_string, "close-paren", "prev:open-paren", 3, 8); (Plain_string, "close-paren", "prev:open-paren", 4, 14);
       (Plain_string, "close-paren", "prev:open-paren", 6, 37); (Plain_string, "close-paren", "prev:open-paren", 2, 16);
       (Plain_string, "and-and", "prev:eq-eq", 1, 6); (Byte_string, "dot", "prev:open-paren", 2, 9);
       (Plain_string, "close-paren", "prev:open-paren", 3, 23); (Plain_string, "close-paren", "prev:open-paren", 4, 31);
       (Plain_string, "close-paren", "prev:open-paren", 2, 33); (Byte_string, "close-paren", "prev:comma", 3, 19);
       (Byte_string, "dot", "prev:open-paren", 2, 4); (Plain_string, "comma", "prev:open-bracket", 2, 10);
       (Plain_string, "close-bracket", "prev:comma", 2, 6); (Plain_string, "open-brace", "prev:eq-eq", 3, 6);
       (Plain_string, "close-paren", "prev:open-paren", 7, 11); (Plain_string, "close-bracket", "prev:open-bracket", 7, 15);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 12); (Plain_string, "close-bracket", "prev:open-bracket", 7, 7);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 4); (Plain_string, "close-paren", "prev:eq-eq", 7, 23);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 3); (Plain_string, "close-bracket", "prev:open-bracket", 7, 10);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 10); (Plain_string, "close-bracket", "prev:open-bracket", 7, 3);
       (Plain_string, "and-and", "prev:eq-eq", 7, 18); (Plain_string, "close-bracket", "prev:open-bracket", 7, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 7, 11); (Plain_string, "close-paren", "prev:open-paren", 7, 34);
       (Plain_string, "close-paren", "prev:open-paren", 3, 32); (Plain_string, "open-brace", "prev:eq-eq", 3, 6);
       (Plain_string, "close-paren", "prev:open-paren", 1, 35); (Plain_string, "close-paren", "prev:comma", 1, 8);
       (Plain_string, "comma", "prev:comma", 2, 123); (Plain_string, "open-brace", "prev:eq-eq", 2, 8);
       (Plain_string, "comma", "prev:open-paren", 3, 9); (Plain_string, "close-paren", "prev:comma", 3, 28);
       (Plain_string, "comma", "prev:open-paren", 3, 2); (Plain_string, "close-paren", "prev:comma", 3, 15);
       (Plain_string, "comma", "prev:open-paren", 3, 8); (Plain_string, "close-paren", "prev:comma", 3, 39);
       (Plain_string, "close-paren", "prev:open-paren", 6, 25); (Plain_string, "close-paren", "prev:open-paren", 4, 32);
       (Byte_string, "dot", "prev:open-paren", 3, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 46);
       (Plain_string, "close-paren", "prev:open-paren", 1, 53); (Plain_string, "close-paren", "prev:comma", 1, 8);
       (Plain_string, "close-paren", "prev:open-paren", 1, 21); (Plain_string, "close-paren", "prev:comma", 1, 8);
       (Plain_string, "close-paren", "prev:open-paren", 1, 8); (Plain_string, "close-paren", "prev:eq-eq", 1, 8);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 15); (Plain_string, "close-bracket", "prev:open-bracket", 2, 12);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 7); (Plain_string, "open-brace", "prev:eq-eq", 2, 8);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 4); (Plain_string, "close-paren", "prev:eq-eq", 3, 19);
       (Plain_string, "close-paren", "prev:open-paren", 3, 14); (Plain_string, "close-bracket", "prev:open-bracket", 3, 3);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 10); (Plain_string, "close-bracket", "prev:open-bracket", 3, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 4); (Plain_string, "close-paren", "prev:eq-eq", 2, 15);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 3); (Plain_string, "close-bracket", "prev:open-bracket", 2, 10);
       (Plain_string, "close-paren", "prev:open-paren", 2, 26); (Plain_string, "close-bracket", "prev:open-bracket", 2, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 10); (Plain_string, "close-paren", "prev:open-paren", 2, 26);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 3); (Plain_string, "close-paren", "prev:open-paren", 3, 14);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 5); (Plain_string, "close-bracket", "prev:open-bracket", 3, 11);
       (Plain_string, "close-paren", "prev:open-paren", 3, 16); (Plain_string, "comma", "prev:open-paren", 2, 15);
       (Plain_string, "close-paren", "prev:comma", 2, 10); (Plain_string, "comma", "prev:open-paren", 2, 13);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:open-paren", 2, 16);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:open-paren", 2, 13);
       (Plain_string, "close-paren", "prev:comma", 2, 5); (Plain_string, "comma", "prev:open-paren", 2, 11);
       (Plain_string, "close-paren", "prev:comma", 2, 4); (Plain_string, "comma", "prev:open-paren", 2, 23);
       (Plain_string, "close-paren", "prev:comma", 2, 19); (Plain_string, "comma", "prev:open-paren", 2, 17);
       (Plain_string, "open-brace", "prev:eq-eq", 2, 6); (Plain_string, "close-brace", "prev:open-brace", 3, 7);
       (Plain_string, "close-brace", "prev:open-brace", 3, 8); (Plain_string, "comma", "prev:open-paren", 2, 11);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:open-paren", 2, 19);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:open-paren", 2, 23);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:open-paren", 2, 22);
       (Plain_string, "close-paren", "prev:comma", 2, 7); (Plain_string, "comma", "prev:open-paren", 3, 23);
       (Plain_string, "close-paren", "prev:comma", 3, 16); (Plain_string, "open-brace", "prev:eq-eq", 2, 6);
       (Plain_string, "comma", "prev:open-paren", 3, 11); (Plain_string, "close-paren", "prev:comma", 3, 8);
       (Plain_string, "comma", "prev:open-paren", 3, 19); (Plain_string, "close-paren", "prev:comma", 3, 10);
       (Plain_string, "comma", "prev:open-paren", 3, 22); (Plain_string, "close-paren", "prev:comma", 3, 10);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 4); (Plain_string, "close-paren", "prev:eq-eq", 2, 23);
       (Plain_string, "close-bracket", "prev:open-bracket", 2, 3); (Plain_string, "close-bracket", "prev:open-bracket", 2, 10);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 5); (Plain_string, "close-bracket", "prev:open-bracket", 3, 10);
       (Plain_string, "close-paren", "prev:open-paren", 3, 22); (Plain_string, "close-bracket", "prev:open-bracket", 4, 3);
       (Plain_string, "close-paren", "prev:open-paren", 4, 15); (Plain_string, "close-bracket", "prev:open-bracket", 4, 5);
       (Plain_string, "close-bracket", "prev:open-bracket", 4, 11); (Plain_string, "close-paren", "prev:open-paren", 4, 17);
       (Plain_string, "close-bracket", "prev:open-bracket", 3, 18); (Plain_string, "comma", "prev:open-paren", 3, 18);
       (Plain_string, "fat-arrow", "prev:open-brace", 4, 10); (Plain_string, "fat-arrow", "prev:close-brace", 4, 6);
       (Plain_string, "comma", "prev:open-paren", 5, 16); (Plain_string, "close-paren", "prev:comma", 5, 7);
       (Plain_string, "comma", "prev:open-paren", 5, 13); (Plain_string, "close-paren", "prev:comma", 5, 6);
       (Plain_string, "close-paren", "prev:open-paren", 4, 31); (Plain_string, "close-paren", "prev:comma", 2, 25);
       (Plain_string, "comma", "prev:open-paren", 2, 21); (Plain_string, "comma", "prev:open-paren", 2, 18);
       (Plain_string, "comma", "prev:open-paren", 2, 17); (Plain_string, "close-bracket", "prev:open-bracket", 1, 13);
       (Plain_string, "close-paren", "prev:open-paren", 1, 26); (Plain_string, "comma", "prev:open-bracket", 1, 4);
       (Plain_string, "close-bracket", "prev:comma", 1, 14); (Plain_string, "close-paren", "prev:comma", 1, 34);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 5); (Plain_string, "close-paren", "prev:open-paren", 1, 13);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 7); (Plain_string, "close-bracket", "prev:open-bracket", 1, 4);
       (Plain_string, "close-paren", "prev:open-paren", 1, 2); (Plain_string, "close-paren", "prev:open-paren", 2, 17);
       (Plain_string, "close-paren", "prev:comma", 2, 1); (Plain_string, "close-paren", "prev:comma", 2, 1);
       (Plain_string, "close-paren", "prev:comma", 2, 9); (Plain_string, "close-paren", "prev:open-paren", 1, 34);
       (Plain_string, "close-paren", "prev:comma", 1, 9); (Plain_string, "close-paren", "prev:open-paren", 1, 33);
       (Plain_string, "close-paren", "prev:comma", 1, 9); (Plain_string, "close-paren", "prev:open-paren", 2, 5);
       (Plain_string, "close-paren", "prev:comma", 2, 9); (Plain_string, "close-bracket", "prev:open-bracket", 1, 5);
       (Plain_string, "close-paren", "prev:comma", 1, 17); (Plain_string, "close-bracket", "prev:open-bracket", 1, 5);
       (Plain_string, "close-paren", "prev:open-paren", 1, 13); (Plain_string, "close-bracket", "prev:open-bracket", 1, 4);
       (Plain_string, "close-paren", "prev:eq-eq", 1, 10); (Plain_string, "close-bracket", "prev:open-bracket", 1, 19);
       (Plain_string, "close-bracket", "prev:open-bracket", 1, 18); (Plain_string, "close-paren", "prev:open-paren", 1, 26);
       (Plain_string, "close-paren", "prev:comma", 1, 9); (Plain_string, "close-paren", "prev:open-paren", 2, 39);
       (Plain_string, "close-paren", "prev:open-paren", 2, 11); (Plain_string, "comma", "prev:open-paren", 2, 37);
       (Plain_string, "comma", "prev:comma", 2, 42); (Plain_string, "close-paren", "prev:open-paren", 2, 30);
       (Plain_string, "close-paren", "prev:open-paren", 2, 8); (Plain_string, "close-paren", "prev:open-paren", 2, 38);
       (Plain_string, "colon", "prev:open-brace", 3, 11); (Plain_string, "colon", "prev:open-brace", 4, 18);
       (Plain_string, "colon", "prev:open-brace", 5, 2); (Plain_string, "comma", "prev:colon", 5, 8);
       (Plain_string, "colon", "prev:comma", 5, 4); (Plain_string, "comma", "prev:colon", 5, 8);
       (Plain_string, "colon", "prev:comma", 5, 8); (Plain_string, "comma", "prev:open-paren", 5, 44);
       (Plain_string, "comma", "prev:open-bracket", 2, 8); (Plain_string, "comma", "prev:comma", 2, 4);
       (Plain_string, "close-bracket", "prev:comma", 2, 11); (Plain_string, "dot", "prev:open-bracket", 2, 10);
       (Plain_string, "dot", "prev:comma", 2, 8); (Plain_string, "dot", "prev:comma", 2, 9);
       (Plain_string, "dot", "prev:comma", 2, 15); (Plain_string, "dot", "prev:comma", 2, 4);
       (Plain_string, "comma", "prev:comma", 2, 60); (Plain_string, "close-paren", "prev:open-paren", 2, 8);
       (Plain_string, "close-paren", "prev:eq-eq", 2, 38); (Plain_string, "comma", "prev:open-bracket", 2, 8);
       (Plain_string, "comma", "prev:comma", 2, 4); (Plain_string, "close-bracket", "prev:comma", 2, 11);
       (Plain_string, "close-paren", "prev:open-paren", 2, 8); (Plain_string, "close-paren", "prev:open-paren", 2, 38);
       (Plain_string, "colon", "prev:open-brace", 3, 11); (Plain_string, "colon", "prev:open-brace", 4, 18);
       (Plain_string, "colon", "prev:open-brace", 5, 2); (Plain_string, "comma", "prev:colon", 5, 15);
       (Plain_string, "colon", "prev:comma", 5, 4); (Plain_string, "comma", "prev:colon", 5, 15);
       (Plain_string, "colon", "prev:comma", 5, 8); (Plain_string, "comma", "prev:open-paren", 5, 44);
       (Plain_string, "close-paren", "prev:open-paren", 5, 6); (Plain_string, "dot", "prev:open-bracket", 2, 10);
       (Plain_string, "dot", "prev:comma", 2, 8); (Plain_string, "dot", "prev:comma", 2, 9);
       (Plain_string, "dot", "prev:comma", 2, 15); (Plain_string, "dot", "prev:comma", 2, 4);
       (Plain_string, "close-paren", "prev:open-paren", 2, 6); (Plain_string, "comma", "prev:comma", 2, 60);
       (Plain_string, "close-paren", "prev:open-paren", 2, 8); (Plain_string, "close-paren", "prev:amp", 2, 38);
       (Plain_string, "close-paren", "prev:amp", 2, 13); (Plain_string, "comma", "prev:open-bracket", 2, 8);
       (Plain_string, "comma", "prev:comma", 2, 4); (Plain_string, "close-bracket", "prev:comma", 2, 11);
       (Plain_string, "close-paren", "prev:open-paren", 2, 9); (Plain_string, "close-paren", "prev:open-paren", 3, 9);
       (Plain_string, "close-paren", "prev:open-paren", 2, 27); (Plain_string, "close-paren", "prev:open-paren", 2, 21);
       (Plain_string, "close-paren", "prev:comma", 2, 8); (Plain_string, "comma", "prev:open-bracket", 2, 9);
       (Plain_string, "comma", "prev:comma", 2, 10); (Plain_string, "close-bracket", "prev:comma", 2, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 18); (Plain_string, "close-paren", "prev:comma", 0, 17);
       (Plain_string, "comma", "prev:open-bracket", 0, 6); (Plain_string, "comma", "prev:comma", 0, 7);
       (Plain_string, "comma", "prev:comma", 0, 13); (Plain_string, "comma", "prev:comma", 0, 3);
       (Plain_string, "comma", "prev:comma", 0, 19); (Plain_string, "close-paren", "prev:open-paren", 0, 18);
       (Plain_string, "close-paren", "prev:comma", 0, 0); (Plain_string, "comma", "prev:open-bracket", 0, 8);
       (Plain_string, "comma", "prev:comma", 0, 4); (Plain_string, "close-bracket", "prev:comma", 0, 11);
       (Plain_string, "dot", "prev:open-bracket", 0, 10); (Plain_string, "dot", "prev:comma", 0, 8);
       (Plain_string, "dot", "prev:comma", 0, 9); (Plain_string, "dot", "prev:comma", 0, 15);
       (Plain_string, "dot", "prev:comma", 0, 4); (Plain_string, "comma", "prev:comma", 0, 19);
       (Plain_string, "comma", "prev:open-bracket", 0, 8); (Plain_string, "comma", "prev:comma", 0, 4);
       (Plain_string, "close-bracket", "prev:comma", 0, 11); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 1, 9); (Plain_string, "close-paren", "prev:open-paren", 0, 24);
       (Plain_string, "comma", "prev:open-paren", 0, 4); (Plain_string, "close-paren", "prev:comma", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "close-paren", "prev:comma", 0, 8);
       (Plain_string, "close-paren", "prev:open-paren", 0, 31); (Plain_string, "close-paren", "prev:comma", 0, 8) ];
    hs "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hs "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [
       (Plain_string, "dot", "prev:colon", 3, 12) ];
    hs "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [
       (Plain_string, "dot", "prev:open-paren", 0, 8); (Plain_string, "dot", "prev:comma", 0, 6);
       (Plain_string, "dot", "prev:colon", 1, 12); (Plain_string, "dot", "prev:colon", 1, 15);
       (Plain_string, "dot", "prev:colon", 1, 8); (Plain_string, "dot", "prev:colon", 2, 6);
       (Plain_string, "close-paren", "prev:open-paren", 0, 15) ];

    (* exec/tests/suite/approval_policy.rs *)
    hs "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "close-paren", "prev:open-paren", 0, 10);
       (Plain_string, "comma", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:comma", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 0, 10); (Plain_string, "close-paren", "prev:open-paren", 0, 21);
       (Plain_string, "close-paren", "prev:open-paren", 0, 19); (Plain_string, "close-paren", "prev:comma", 0, 27) ];
    hs "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [
       (Raw_string, "comma", "prev:open-paren", 0, 67) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hs "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false [];

    (* exec/tests/suite/daybreak.rs *)
    hs "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [
       (Plain_string, "comma", "prev:comma", 0, 2); (Plain_string, "close-bracket", "prev:open-bracket", 0, 4);
       (Plain_string, "close-paren", "prev:eq-eq", 0, 14); (Plain_string, "close-bracket", "prev:open-bracket", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 0, 32) ];
    hs "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 36); (Plain_string, "comma", "prev:comma", 0, 133);
       (Plain_string, "comma", "prev:comma", 0, 12); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "colon", "prev:open-brace", 1, 9); (Plain_string, "comma", "prev:colon", 1, 7);
       (Plain_string, "colon", "prev:comma", 1, 6); (Plain_string, "colon", "prev:open-brace", 2, 8);
       (Plain_string, "colon", "prev:comma", 2, 12); (Plain_string, "comma", "prev:colon", 2, 10);
       (Plain_string, "colon", "prev:comma", 2, 13); (Plain_string, "comma", "prev:colon", 2, 13);
       (Plain_string, "colon", "prev:comma", 2, 10); (Plain_string, "close-brace", "prev:colon", 2, 9);
       (Plain_string, "colon", "prev:comma", 1, 12); (Plain_string, "close-brace", "prev:colon", 1, 20);
       (Plain_string, "close-paren", "prev:open-paren", 0, 12); (Plain_string, "colon", "prev:open-brace", 1, 6);
       (Plain_string, "colon", "prev:open-brace", 2, 4); (Plain_string, "comma", "prev:colon", 2, 8);
       (Plain_string, "colon", "prev:comma", 2, 12); (Plain_string, "comma", "prev:colon", 2, 4);
       (Plain_string, "colon", "prev:comma", 2, 17); (Plain_string, "comma", "prev:colon", 2, 17);
       (Plain_string, "colon", "prev:comma", 2, 26); (Plain_string, "colon", "prev:comma", 2, 10);
       (Plain_string, "comma", "prev:colon", 2, 8); (Plain_string, "colon", "prev:comma", 2, 10);
       (Plain_string, "comma", "prev:colon", 2, 4); (Plain_string, "colon", "prev:comma", 2, 16);
       (Plain_string, "colon", "prev:comma", 2, 8); (Plain_string, "colon", "prev:comma", 2, 17);
       (Plain_string, "colon", "prev:comma", 2, 17); (Plain_string, "colon", "prev:open-brace", 3, 4);
       (Plain_string, "comma", "prev:colon", 3, 6); (Plain_string, "colon", "prev:comma", 3, 5);
       (Plain_string, "colon", "prev:comma", 2, 28); (Plain_string, "colon", "prev:comma", 2, 25);
       (Plain_string, "colon", "prev:open-brace", 3, 5); (Plain_string, "comma", "prev:open-bracket", 3, 8);
       (Plain_string, "comma", "prev:comma", 3, 12); (Plain_string, "close-bracket", "prev:comma", 3, 13);
       (Plain_string, "close-paren", "prev:open-paren", 0, 11); (Plain_string, "comma", "prev:open-paren", 0, 168);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 31);
       (Plain_string, "colon", "prev:open-brace", 1, 11); (Plain_string, "colon", "prev:open-brace", 2, 18);
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "close-paren", "prev:open-paren", 0, 32);
       (Plain_string, "colon", "prev:open-brace", 1, 8); (Plain_string, "colon", "prev:open-brace", 2, 2);
       (Plain_string, "comma", "prev:colon", 2, 9); (Plain_string, "colon", "prev:comma", 2, 24);
       (Plain_string, "comma", "prev:colon", 2, 19); (Plain_string, "colon", "prev:comma", 2, 24);
       (Plain_string, "close-brace", "prev:colon", 2, 13) ];

    (* exec/tests/suite/ephemeral.rs *)
    hs "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 14); (Plain_string, "comma", "prev:open-paren", 0, 13);
       (Plain_string, "close-paren", "prev:comma", 0, 18); (Plain_string, "close-paren", "prev:open-paren", 0, 14) ];
    hs "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:open-paren", 0, 6) ];

    (* exec/tests/suite/resume.rs *)
    hs "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 1, 6); (Plain_string, "close-paren", "prev:open-paren", 2, 4);
       (Plain_string, "close-paren", "prev:open-paren", 2, 13); (Plain_string, "close-paren", "prev:open-paren", 2, 7);
       (Plain_string, "close-paren", "prev:open-paren", 2, 4); (Plain_string, "close-paren", "prev:open-paren", 2, 7);
       (Plain_string, "close-paren", "prev:open-paren", 2, 7) ];
    hs "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 17); (Plain_string, "close-paren", "prev:open-paren", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 7); (Plain_string, "close-paren", "prev:open-paren", 0, 2) ];
    hs "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 1, 4); (Plain_string, "close-paren", "prev:open-paren", 1, 13);
       (Plain_string, "close-paren", "prev:open-paren", 1, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 4);
       (Plain_string, "close-paren", "prev:open-paren", 1, 7); (Plain_string, "close-paren", "prev:open-paren", 1, 4);
       (Plain_string, "close-paren", "prev:open-paren", 1, 4); (Plain_string, "close-paren", "prev:open-paren", 1, 7);
       (Plain_string, "close-paren", "prev:open-paren", 1, 4); (Plain_string, "close-paren", "prev:open-paren", 1, 11) ];
    hs "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 17); (Plain_string, "close-paren", "prev:open-paren", 0, 16);
       (Plain_string, "close-paren", "prev:comma", 0, 13) ];
    hs "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true [];

    (* exec/tests/suite/sandbox.rs *)
    hs "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [
       (Plain_string, "close-paren", "prev:comma", 0, 22) ];
    hs "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 67) ];
    hs "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [
       (Plain_string, "dot", "prev:open-bracket", 0, 13) ];
    hs "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [
       (Plain_string, "comma", "prev:comma", 1, 42); (Byte_string, "semi", "prev:eq", 1, 10);
       (Plain_string, "comma", "prev:comma", 1, 18); (Plain_string, "comma", "prev:comma", 1, 21);
       (Plain_string, "comma", "prev:comma", 1, 45); (Plain_string, "comma", "prev:comma", 1, 43);
       (Plain_string, "comma", "prev:comma", 1, 24); (Plain_string, "comma", "prev:comma", 1, 23) ];
    hs "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [
       (Plain_string, "dot", "prev:comma", 1, 7); (Plain_string, "close-paren", "prev:eq-eq", 1, 11);
       (Plain_string, "dot", "prev:open-paren", 2, 11); (Plain_string, "close-paren", "prev:open-paren", 1, 33);
       (Plain_string, "dot", "prev:open-paren", 1, 10); (Plain_string, "dot", "prev:comma", 1, 1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hs "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 26); (Plain_string, "close-paren", "prev:open-paren", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 0, 16); (Plain_string, "close-paren", "prev:open-paren", 0, 22);
       (Plain_string, "close-paren", "prev:open-paren", 0, 21) ];
    hs "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hs "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hs "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 46); (Plain_string, "close-paren", "prev:open-paren", 0, 26) ];
    hs "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hs "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "comma", "prev:comma", 0, 39);
       (Plain_string, "close-paren", "prev:comma", 0, 25) ];
    hs "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 12) ];
    hs "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [
       (Plain_string, "dot", "prev:open-bracket", 0, 7); (Plain_string, "dot", "prev:comma", 0, 2);
       (Plain_string, "dot", "prev:comma", 0, 2) ];
    hs "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:open-paren", 0, 17);
       (Plain_string, "close-paren", "prev:open-paren", 0, 19); (Plain_string, "close-paren", "prev:open-paren", 0, 83);
       (Plain_string, "dot", "prev:open-bracket", 0, 7); (Plain_string, "dot", "prev:comma", 0, 2);
       (Plain_string, "dot", "prev:comma", 0, 2); (Plain_string, "close-paren", "prev:open-paren", 0, 47);
       (Plain_string, "close-paren", "prev:open-paren", 0, 51); (Plain_string, "close-paren", "prev:comma", 0, 7);
       (Plain_string, "close-paren", "prev:open-paren", 0, 25); (Plain_string, "close-paren", "prev:open-paren", 0, 26) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hs "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [
       (Plain_string, "comma", "prev:open-paren", 0, 8); (Plain_string, "close-paren", "prev:comma", 0, 3);
       (Plain_string, "close-paren", "prev:open-paren", 0, 21); (Plain_string, "close-paren", "prev:open-paren", 1, 6) ];
    hs "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 5); (Plain_string, "close-paren", "prev:open-paren", 0, 6);
       (Plain_string, "dot", "prev:eq", 0, 1); (Plain_string, "colon", "prev:open-brace", 1, 3);
       (Plain_string, "close-paren", "prev:open-paren", 1, 51); (Plain_string, "colon", "prev:comma", 1, 5);
       (Plain_string, "comma", "prev:colon", 1, 7); (Plain_string, "colon", "prev:comma", 1, 5);
       (Plain_string, "colon", "prev:comma", 1, 13); (Plain_string, "comma", "prev:open-paren", 0, 4);
       (Plain_string, "comma", "prev:comma", 0, 12); (Plain_string, "close-paren", "prev:open-paren", 0, 2);
       (Plain_string, "comma", "prev:open-bracket", 0, 9); (Plain_string, "close-bracket", "prev:comma", 0, 15);
       (Plain_string, "close-paren", "prev:open-paren", 0, 42); (Plain_string, "close-paren", "prev:open-paren", 0, 4);
       (Plain_string, "close-paren", "prev:open-paren", 1, 50); (Plain_string, "close-paren", "prev:open-paren", 1, 15);
       (Plain_string, "close-paren", "prev:open-paren", 1, 15); (Plain_string, "close-paren", "prev:open-paren", 0, 15);
       (Plain_string, "close-paren", "prev:open-paren", 0, 4); (Plain_string, "comma", "prev:open-bracket", 0, 5) ];

    (* exec/tests/suite/worktree.rs *)
    hs "exec/tests/suite/worktree.rs" "git" 24 false
      [
       (Plain_string, "close-paren", "prev:open-paren", 0, 3); (Plain_string, "comma", "prev:open-bracket", 0, 2);
       (Plain_string, "comma", "prev:comma", 0, 23); (Plain_string, "comma", "prev:comma", 0, 2);
       (Plain_string, "comma", "prev:comma", 0, 31); (Plain_string, "comma", "prev:comma", 0, 2) ];
    hs "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [
       (Plain_string, "comma", "prev:comma", 0, 2); (Plain_string, "close-bracket", "prev:open-bracket", 0, 4);
       (Plain_string, "close-paren", "prev:eq-eq", 0, 14); (Plain_string, "close-bracket", "prev:open-bracket", 0, 9);
       (Plain_string, "close-paren", "prev:open-paren", 0, 32) ];
  ]


let live_helper_string_literal_case_count =
  List.length live_helper_string_literal_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hs_file c.hs_name c.hs_line)
       live_helper_string_literal_cases)

let all_entries =
  List.concat_map (fun c -> c.hs_entries)
    live_helper_string_literal_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _, _) -> k = kind)
           c.hs_entries)
       live_helper_string_literal_cases)

let kind_subject_count kind subject =
  List.length
    (List.filter
       (fun (k, s, _, _, _) -> k = kind && s = subject)
       all_entries)

let kind_detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d, _, _) -> k = kind && d = detail)
       all_entries)

let subject_count subject =
  List.length
    (List.filter (fun (_, s, _, _, _) -> s = subject)
       all_entries)

let detail_count detail =
  List.length
    (List.filter (fun (_, _, d, _, _) -> d = detail)
       all_entries)

let distinct strings =
  List.length (List.sort_uniq String.compare strings)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hs_file = domain then
          List.length c.hs_entries
        else 0)
    0 live_helper_string_literal_cases

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hs_file = domain)
       live_helper_string_literal_cases)

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hs_file = domain
         && c.hs_entries <> [])
       live_helper_string_literal_cases)

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         List.length
           (List.sort_uniq compare
              (List.map (fun (k, _, _, _, _) -> k)
                 c.hs_entries))
         = n)
       live_helper_string_literal_cases)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hs_async = async_ then
          List.length c.hs_entries
        else 0)
    0 live_helper_string_literal_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hs_async = async_ && c.hs_entries <> [])
       live_helper_string_literal_cases)

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hs_entries))
    0 live_helper_string_literal_cases

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      acc
      + if c.hs_name = name then List.length c.hs_entries
        else 0)
    0 live_helper_string_literal_cases

let depth_count n =
  List.length
    (List.filter (fun (_, _, _, d, _) -> d = n)
       all_entries)

let length_bucket lo hi =
  List.length
    (List.filter
       (fun (_, _, _, _, len) -> len >= lo && len < hi)
       all_entries)

let kind_empty_count kind =
  List.length
    (List.filter
       (fun (k, _, _, _, len) -> k = kind && len = 0)
       all_entries)

let kind_max_length kind =
  List.fold_left
    (fun acc (k, _, _, _, len) ->
      if k = kind then max acc len else acc)
    0 all_entries

let live_helper_string_literal_goldens_check () =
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
  let round74_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open
             Codex_cli_live_test_helper_glyph_surface
           in
           key c.hg_file c.hg_name c.hg_line)
         Codex_cli_live_test_helper_glyph_surface
         .live_helper_glyph_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-74 rows",
      live_helper_string_literal_case_count = 141
      && row_keys = registry_keys
      && row_keys = round74_keys );
    ( "row order and async flags agree with round 74, \
       55 async",
      List.length
        (List.filter (fun c -> c.hs_async)
           live_helper_string_literal_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_glyph_surface
             in
             c.hs_file = d.hg_file
             && c.hs_name = d.hg_name
             && c.hs_line = d.hg_line
             && c.hs_async = d.hg_async)
           live_helper_string_literal_cases
           Codex_cli_live_test_helper_glyph_surface
           .live_helper_glyph_cases );
    ( "2011 entries in 128 helpers, 13 spelling none",
      List.length all_entries = 2011
      && List.length
           (List.filter (fun c -> c.hs_entries <> [])
              live_helper_string_literal_cases)
         = 128
      && cases_with_kind_count 0 = 13 );
    ( "async 1457 in 49 of 55, sync 554 in 79 of 86",
      entries_of_async true = 1457
      && cases_with_entries_of_async true = 49
      && entries_of_async false = 554
      && cases_with_entries_of_async false = 79 );
    ( "domains integration 1679/87 exec 189/27 doctor \
       96/5 support 47/9",
      domain_entries Integration_helper = 1679
      && domain_cases_with_entries Integration_helper = 87
      && domain_entries Exec_helper = 189
      && domain_cases_with_entries Exec_helper = 27
      && domain_entries Doctor_helper = 96
      && domain_cases_with_entries Doctor_helper = 5
      && domain_entries Support_helper = 47
      && domain_cases_with_entries Support_helper = 9
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 37 carry entries, max \
       438 then 416 scenario helpers",
      distinct (List.map (fun c -> c.hs_file)
                  live_helper_string_literal_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hs_file)
              (List.filter (fun c -> c.hs_entries <> [])
                 live_helper_string_literal_cases))
         = 37
      && max_entries = 438
      && entries_of_helper "daemon_startup" = 438
      && entries_of_helper "worktree_start_and_fork"
         = 416 );
    ( "every literal form and carrier count",
      kind_count Plain_string = 1927
      && kind_count Byte_string = 63
      && kind_count Raw_string = 20
      && kind_count Raw_byte_string = 1
      && kind_cases Plain_string = 121
      && kind_cases Byte_string = 7
      && kind_cases Raw_string = 15
      && kind_cases Raw_byte_string = 1 );
    ( "plain argument seats, byte tables, raw templates",
      kind_detail_count Plain_string "prev:open-paren"
      = 820
      && kind_detail_count Plain_string "prev:comma" = 566
      && kind_subject_count Plain_string "close-paren"
         = 747
      && kind_subject_count Plain_string "comma" = 530
      && kind_detail_count Byte_string "prev:comma" = 43
      && kind_subject_count Byte_string "close-paren" = 47
      && kind_detail_count Raw_string "prev:comma" = 13
      && kind_subject_count Raw_string "comma" = 16
      && kind_detail_count Raw_byte_string "prev:comma"
         = 1
      && kind_subject_count Raw_byte_string "comma" = 1 );
    ( "12 subjects, 15 details, top seats",
      distinct (List.map (fun (_, s, _, _, _) -> s)
                  all_entries)
      = 12
      && distinct (List.map (fun (_, _, d, _, _) -> d)
                     all_entries)
         = 15
      && subject_count "close-paren" = 795
      && subject_count "comma" = 550
      && subject_count "colon" = 193
      && subject_count "close-bracket" = 155
      && subject_count "dot" = 149
      && detail_count "prev:open-paren" = 831
      && detail_count "prev:comma" = 623
      && detail_count "prev:open-bracket" = 196
      && detail_count "prev:eq-eq" = 86 );
    ( "spelled length buckets and widest per form",
      length_bucket 0 1 = 6
      && length_bucket 1 10 = 861
      && length_bucket 10 50 = 1059
      && length_bucket 50 100 = 63
      && length_bucket 100 100000 = 22
      && kind_empty_count Plain_string = 4
      && kind_empty_count Byte_string = 2
      && kind_empty_count Raw_string = 0
      && kind_max_length Raw_string = 581
      && kind_max_length Plain_string = 464
      && kind_max_length Byte_string = 32
      && kind_max_length Raw_byte_string = 26 );
    ( "kinds per helper distribution",
      cases_with_kind_count 1 = 115
      && cases_with_kind_count 2 = 10
      && cases_with_kind_count 3 = 3
      && cases_with_kind_count 4 = 0 );
    ( "literal depths 862/388/397/160/61/93/14/22/14",
      depth_count 0 = 862 && depth_count 1 = 388
      && depth_count 2 = 397 && depth_count 3 = 160
      && depth_count 4 = 61 && depth_count 5 = 93
      && depth_count 6 = 14 && depth_count 7 = 22
      && depth_count 8 = 14 && depth_count 9 = 0 );
  ]
