(* Cli completeness deepening round 78: live-test
   helper-body punctuation vocabulary spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-77 transcribed the helper definitions,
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
   comma, paren-group, brace-group, keyword,
   arithmetic/residual-glyph, string-literal,
   format-placeholder and identifier-vocabulary
   surfaces, but no round registered the punctuation
   vocabulary itself: every earlier round entered only
   the glyphs its own taxonomy seated, so the distinct
   punctuation spellings a helper spells, their form
   classes and reuse counts were never one spine.
   This module transcribes that surface 1:1 per
   helper, distinct spellings in first-occurrence body
   order, over all 67 live-test .rs files
   (string/comment/raw-string/char aware, nested fn
   item excluded from its parent and counted in its
   own row, closure bodies included, attribute spans
   and signatures excluded; compound spellings are
   one token, so >> closing nested generics is one
   Angle entry and ..= one Range entry, and the
   earlier single-glyph rounds reconcile by splitting
   compounds: dot 2,548 = 2,533 + 2x5 .. + 3 ..=,
   pipe 317 = 251 + 2x33 ||, exclamation 464 = 450
   + 14 !=, angle 195 = 67 < + 44 > + 2x12 >> + 1 <=
   + 5 >= + 54 =>; fn census reconciles exactly
   565 = 424 cases + 141 helpers, row set and order
   equal the round-77 identifier rows with async
   agreement; extractor validated against known
   totals let 588, if 196, else 88, await 191, mut
   123, self 57, Self 10, ? 580, == 126, semicolons
   1,245, commas 1,631, :: 1,206 and the 79
   standalone underscores, all reproduced exactly):
   1,585 distinct-per-helper entries in all 141
   helpers (even the two empty Drop helpers spell
   grouping and separator punctuation), 32 distinct
   spellings overall, 18,763 punctuation occurrences.
   Async helpers carry 743 entries in 55 of 55
   against sync 842 in 86 of 86.  Domains
   integration 1,063/95, exec 355/32, doctor 59/5,
   support 108/9; all 39 helper files carry entries;
   max 27 distinct spellings in daemon_startup, then
   25 in worktree_start_and_fork.  The kind is the
   form class, the subject the spelling itself, the
   detail the previous significant token class at
   first occurrence, the first int the in-body
   occurrence count, the second int the brace depth
   of the first occurrence.

   - Grouping 530 entries in 141 helpers (9,098
     occurrences): ( and ) in 140 each at 3,787
     occurrences each, [ ] in 63 at 276 each, { }
     in 62 at 486 each; one helper spells no paren.
   - Separator 417 in 141 (5,711): . in 132 helpers
     (2,533), , in 127 (1,631), ; in 125 (1,245),
     single : in only 33 (302) against :: the
     Path_separator 125 entries in 125 helpers
     (1,206 occurrences).
   - Assignment = 114 in 114 (625), Try ? 100 in
     100 (580), Bang ! 78 in 78 (450), Ampersand &
     76 in 76 (387), Pipe | 27 in 27 (251): the
     single-glyph working set every scenario helper
     leans on.
   - Angle 38 in 17 (123: < 67 in 17 helpers, > 44
     in 16, >> 12 in 5 -- the nested-generic close
     spelled as one token), Comparison 26 in 21
     (146: == 126 in 18, != 14 in 5, >= 5 in 2,
     <= once, deep at brace depth 8 in
     daemon_startup), Logic 24 in 19 (87: && 54 in
     12, || 33 in 12), Fat_arrow => 12 in 12 (54),
     Arithmetic 12 in 11 (38: * 31 in 8, - 4 in 2,
     + 3 in 2), Range 5 in 5 (6: .. 5 in 4, ..=
     once after a literal in the mcp_login browser
     helper), At_sign @ once in that same helper.
   - Absent in every helper body: / % ^ ~ $ # -> and
     every compound assignment (+= -= *= /= %= &=
     |= ^=), shifts << <<= >>=, ... and the tick;
     division, remainder and bitwise work simply do
     not occur in the helper layer.  First-seat
     previous classes: name 682, punct:) 287,
     punct:( 170, literal 138, keyword 67, punct:?
     64.  Reuse: 440 entries occur once in their
     helper, 26 occur at least 100 times, widest )
     x776 in worktree_start_and_fork.  First-seat
     depths 0/1/2/3/4/8 as 1,328/189/51/12/4/1.
     Kinds per helper: 3 two, 10 three, 17 four, 30
     five, 19 six, 27 seven, 10 eight, 11 nine, 9
     ten, 1 eleven, 2 twelve, 1 thirteen, 1 fourteen
     (daemon_startup, every class but At_sign).
   Goldens cross-check the row set against the
   round-77 identifier rows (exact set and order
   equality on file/name/line, async agreement) and
   pin every kind, spelling and domain count,
   occurrence sums, depths and the absent spellings.
   Nothing here runs a test; live replay of the 424
   stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper punctuation data is upstream semantics
   copied 1:1; spellings, seats and counts only, no
   fixture values). *)

type helper_punctuation_kind =
  | Grouping
  | Separator
  | Path_separator
  | Assignment
  | Try
  | Bang
  | Ampersand
  | Pipe
  | Angle
  | Comparison
  | Logic
  | Fat_arrow
  | Arithmetic
  | Range
  | At_sign

type helper_punctuation_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_punctuation_case = {
  px_file : string;
  px_name : string;
  px_line : int;
  px_async : bool;
  px_entries :
    (helper_punctuation_kind * string * string * int
     * int)
    list;
      (* form class, spelling, previous token class at
         first occurrence, occurrence count, first-seat
         brace depth, in first-occurrence body order *)
}

let hpx file name line async_ entries =
  {
    px_file = file;
    px_name = name;
    px_line = line;
    px_async = async_;
    px_entries = entries;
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
  else if
    String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_punctuation_cases =
  [


    (* cli/tests/app_server.rs *)
    hpx "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",10,0);
        (Grouping,")","literal",10,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",7,0);(Separator,",","literal",1,0) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hpx "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Assignment,"=","name",25,0);(Path_separator,"::","name",53,0);(Grouping,"(","name",154,0);
        (Grouping,")","punct:(",154,0);(Try,"?","punct:)",45,0);(Separator,";","punct:?",66,0);
        (Separator,".","name",103,0);(Comparison,"==","name",12,0);(Logic,"&&","literal",2,0);
        (Grouping,"{","name",21,0);(Grouping,"}","punct:)",21,0);(Grouping,"[","keyword",13,0);
        (Separator,",","literal",63,0);(Grouping,"]","literal",13,0);(Ampersand,"&","punct:(",12,1);
        (Bang,"!","name",44,0);(Separator,":","literal",5,1);(Fat_arrow,"=>","name",4,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Assignment,"=","name",9,0);(Path_separator,"::","name",27,0);(Grouping,"(","name",39,0);
        (Grouping,")","punct:(",39,0);(Separator,".","punct:)",21,0);(Try,"?","punct:)",12,0);
        (Separator,";","punct:?",16,0);(Ampersand,"&","punct:(",11,0);(Bang,"!","name",5,0);
        (Grouping,"{","punct:)",5,0);(Separator,",","literal",14,1);(Grouping,"}","punct:)",5,0);
        (Separator,":","name",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",1,0);(Grouping,"(","name",3,0);
        (Ampersand,"&","punct:(",1,0);(Separator,".","name",4,0);(Grouping,")","name",3,0);
        (Separator,";","punct:)",2,0);(Separator,",","literal",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Assignment,"=","name",1,0);(Separator,".","name",7,0);(Grouping,"(","name",8,0);
        (Grouping,")","punct:(",8,0);(Grouping,"[","punct:(",1,0);(Separator,",","literal",4,0);
        (Grouping,"]","name",1,0);(Try,"?","punct:)",2,0);(Separator,";","punct:?",2,0);
        (Bang,"!","name",1,0);(Path_separator,"::","name",2,0);(Ampersand,"&","punct:(",2,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",4,0);(Grouping,"(","name",10,0);
        (Separator,".","name",7,0);(Grouping,")","punct:(",10,0);(Logic,"||","punct:(",1,0);
        (Bang,"!","name",1,0);(Try,"?","punct:)",3,0);(Separator,";","punct:?",1,0);
        (Angle,"<","punct:::",1,0);(Angle,">","name",1,0);(Ampersand,"&","punct:(",1,0);
        (Grouping,"[","punct:?",1,0);(Grouping,"]","literal",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "drop" 104 false
      [ (Grouping,"(","name",8,0);(Grouping,")","name",8,0);(Assignment,"=","punct:)",6,0);
        (Separator,".","name",6,0);(Grouping,"{","punct:)",2,0);(Separator,";","punct:)",4,1);
        (Grouping,"}","punct:;",2,0);(Separator,",","name",1,1);(Path_separator,"::","name",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",6,0);(Grouping,"(","name",7,0);
        (Grouping,")","name",7,0);(Separator,".","punct:)",1,0);(Try,"?","punct:)",1,0);
        (Separator,";","punct:?",2,0);(Bang,"!","name",1,0);(Grouping,"{","keyword",1,0);
        (Separator,",","name",3,1);(Grouping,"}","punct:)",1,0);(Comparison,"==","punct:}",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hpx "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",8,0);(Grouping,"(","name",17,0);
        (Grouping,")","punct:(",17,0);(Arithmetic,"+","punct:)",1,0);(Separator,";","punct:)",6,0);
        (Grouping,"{","keyword",2,0);(Separator,".","punct:)",9,1);(Grouping,"[","punct:(",1,1);
        (Separator,",","literal",4,1);(Ampersand,"&","punct:,",2,1);(Grouping,"]","literal",1,1);
        (Try,"?","punct:)",1,1);(Bang,"!","keyword",2,1);(Logic,"||","punct:)",1,1);
        (Grouping,"}","punct:;",2,1);(Angle,"<","punct:)",1,1) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hpx "cli/tests/app_server_daemon_windows.rs" "drop" 56 false
      [ (Assignment,"=","name",1,0);(Separator,".","name",1,0);(Grouping,"(","literal",1,0);
        (Grouping,")","punct:(",1,0);(Separator,";","punct:)",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Assignment,"=","name",6,0);(Path_separator,"::","name",10,0);(Grouping,"(","name",32,0);
        (Grouping,")","punct:(",32,0);(Separator,".","punct:)",19,0);(Separator,";","keyword",10,0);
        (Bang,"!","name",4,0);(Separator,",","literal",14,0);(Try,"?","punct:)",5,0);
        (Ampersand,"&","punct:,",2,0);(Comparison,"!=","name",2,0);(Logic,"||","punct:)",1,0);
        (Grouping,"{","punct:)",2,0);(Grouping,"}","punct:;",2,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "new" 105 true
      [ (Grouping,"(","name",20,0);(Grouping,")","name",20,0);(Assignment,"=","punct:)",3,0);
        (Path_separator,"::","name",3,0);(Separator,".","punct:)",11,0);(Try,"?","keyword",1,0);
        (Grouping,"{","keyword",4,0);(Separator,";","punct:)",5,1);(Grouping,"}","punct:;",4,0);
        (Ampersand,"&","punct:=",2,0);(Bang,"!","name",2,0);(Separator,",","literal",7,0);
        (Separator,":","literal",5,1);(Grouping,"[","punct::",1,2);(Grouping,"]","punct:}",1,2) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "command" 142 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",17,0);
        (Grouping,")","literal",17,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",16,0);(Separator,",","literal",3,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "output" 160 true
      [ (Assignment,"=","name",1,0);(Separator,".","name",9,0);(Grouping,"(","name",8,0);
        (Grouping,")","name",8,0);(Try,"?","punct:)",2,0);(Separator,";","punct:?",2,0);
        (Bang,"!","name",1,0);(Separator,",","punct:)",6,0);(Path_separator,"::","name",2,0);
        (Ampersand,"&","punct:(",2,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false
      [ (Bang,"!","name",1,0);(Grouping,"(","punct:!",6,0);(Path_separator,"::","name",2,0);
        (Separator,".","name",4,0);(Grouping,")","punct:(",6,0);(Try,"?","punct:)",1,0);
        (Separator,",","punct:?",1,0);(Separator,";","punct:)",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Separator,".","name",9,0);(Grouping,"(","name",16,0);(Grouping,")","punct:(",16,0);
        (Separator,";","keyword",3,0);(Assignment,"=","name",1,0);(Pipe,"|","punct:=",2,0);
        (Separator,":","name",7,0);(Ampersand,"&","punct::",1,0);(Grouping,"{","punct:|",4,0);
        (Bang,"!","name",2,1);(Grouping,"[","punct::",1,2);(Separator,",","literal",5,3);
        (Grouping,"}","name",4,2);(Grouping,"]","punct:}",1,2);(Path_separator,"::","name",2,0);
        (Range,"..","literal",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Assignment,"=","name",1,0);(Separator,".","name",5,0);(Grouping,"(","name",5,0);
        (Grouping,")","punct:(",5,0);(Try,"?","keyword",2,0);(Separator,";","punct:?",2,0);
        (Bang,"!","name",1,0);(Separator,",","punct:)",1,0);(Path_separator,"::","name",1,0);
        (Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hpx "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Assignment,"=","name",8,0);(Path_separator,"::","name",7,0);(Grouping,"(","name",38,0);
        (Grouping,")","punct:(",38,0);(Separator,".","punct:)",31,0);(Try,"?","keyword",7,0);
        (Separator,";","punct:?",13,0);(Ampersand,"&","punct:=",4,0);(Separator,",","name",17,0);
        (Grouping,"{","name",1,0);(Grouping,"}","punct:;",1,0);(Bang,"!","name",4,0);
        (Grouping,"[","punct:&",1,0);(Grouping,"]","punct:,",1,0);(Logic,"&&","punct:)",1,0);
        (Separator,":","name",1,0);(Angle,"<","name",1,0);(Angle,">","name",1,0);
        (Pipe,"|","punct:(",2,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hpx "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Assignment,"=","name",7,0);(Path_separator,"::","name",18,0);(Grouping,"(","name",46,0);
        (Grouping,")","punct:(",46,0);(Separator,".","punct:)",31,0);(Separator,";","keyword",10,0);
        (Try,"?","punct:)",10,0);(Separator,",","punct:?",25,0);(Ampersand,"&","punct:(",3,0);
        (Grouping,"[","punct:&",1,0);(Grouping,"]","literal",1,0);(Grouping,"{","keyword",6,0);
        (Bang,"!","keyword",2,1);(Grouping,"}","punct:;",6,1);(Separator,":","name",15,1) ];

    (* cli/tests/common/remote_exec.rs *)
    hpx "cli/tests/common/remote_exec.rs" "caller_command" 109 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",1,0);(Grouping,"(","name",6,0);
        (Ampersand,"&","punct:(",1,0);(Separator,".","name",8,0);(Grouping,")","name",6,0);
        (Separator,";","punct:)",2,0);(Separator,",","literal",1,0) ];

    (* cli/tests/daemon_startup.rs *)
    hpx "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",6,0);(Grouping,"(","name",28,0);
        (Bang,"!","name",5,0);(Grouping,")","literal",28,0);(Separator,";","punct:)",6,0);
        (Separator,".","name",13,0);(Try,"?","punct:)",5,0);(Separator,",","punct:?",11,0);
        (Grouping,"[","keyword",1,0);(Grouping,"]","punct:,",1,0);(Grouping,"{","punct:]",1,0);
        (Pipe,"|","punct:(",4,1);(Arithmetic,"*","punct:|",1,1);(Comparison,"==","name",2,1);
        (Grouping,"}","punct:;",1,0) ];

    (* cli/tests/daemon_startup.rs *)
    hpx "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Separator,":","name",27,0);(Ampersand,"&","punct::",57,0);(Assignment,"=","name",101,0);
        (Separator,";","literal",232,0);(Path_separator,"::","name",131,0);(Grouping,"(","name",601,0);
        (Grouping,")","punct:(",601,0);(Try,"?","punct:)",68,0);(Separator,".","name",391,0);
        (Bang,"!","name",92,0);(Separator,",","literal",245,0);(Pipe,"|","literal",57,0);
        (Grouping,"{","name",131,0);(Grouping,"}","punct:;",131,0);(Comparison,"==","name",64,0);
        (Grouping,"[","punct:!",37,1);(Grouping,"]","punct:,",37,1);(Logic,"||","punct:)",12,0);
        (Logic,"&&","name",24,0);(Comparison,"!=","name",6,0);(Angle,"<","punct:::",10,0);
        (Angle,">>","name",2,0);(Arithmetic,"*","punct:;",19,1);(Angle,">","punct:)",7,0);
        (Fat_arrow,"=>","literal",10,3);(Range,"..","name",1,3);(Comparison,"<=","punct:)",1,8) ];

    (* cli/tests/debug_clear_memories.rs *)
    hpx "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/debug_models.rs *)
    hpx "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hpx "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Assignment,"=","name",2,0);(Path_separator,"::","name",6,0);(Grouping,"(","name",20,0);
        (Grouping,")","punct:(",20,0);(Separator,".","punct:)",9,0);(Separator,";","keyword",4,0);
        (Separator,",","name",12,0);(Grouping,"[","keyword",1,0);(Grouping,"]","punct:)",1,0);
        (Grouping,"{","punct:]",1,0);(Ampersand,"&","punct:(",1,1);(Grouping,"}","punct:;",1,0);
        (Try,"?","punct:)",2,0);(Bang,"!","name",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hpx "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",12,0);
        (Grouping,")","literal",12,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",3,0);
        (Separator,".","name",8,0);(Separator,",","literal",17,0);(Grouping,"[","keyword",1,0);
        (Grouping,"]","punct:,",1,0);(Grouping,"{","punct:]",1,0);(Grouping,"}","punct:;",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hpx "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",4,0);(Grouping,"(","name",10,0);
        (Grouping,")","literal",10,0);(Try,"?","punct:)",2,0);(Separator,".","punct:)",7,0);
        (Grouping,"[","punct:(",1,0);(Separator,",","literal",2,0);(Grouping,"]","literal",1,0);
        (Separator,";","punct:?",1,0);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hpx "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Assignment,"=","name",9,0);(Path_separator,"::","name",32,0);(Grouping,"(","name",42,0);
        (Grouping,")","punct:(",42,0);(Try,"?","punct:)",13,0);(Separator,";","punct:?",19,0);
        (Separator,".","name",22,0);(Ampersand,"&","punct:(",12,0);(Bang,"!","name",3,0);
        (Separator,",","literal",29,0);(Grouping,"{","punct:;",5,0);(Grouping,"}","punct:;",5,0);
        (Grouping,"[","keyword",1,0);(Grouping,"]","punct:,",1,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hpx "cli/tests/doctor_path_safety.rs" "command" 118 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",30,0);
        (Ampersand,"&","punct:(",5,0);(Separator,".","name",35,0);(Grouping,")","name",30,0);
        (Separator,";","punct:)",2,0);(Separator,",","literal",19,0) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Assignment,"=","name",18,0);(Path_separator,"::","name",68,0);(Grouping,"(","name",157,0);
        (Grouping,")","punct:(",157,0);(Try,"?","punct:)",10,0);(Separator,";","punct:?",36,0);
        (Separator,".","punct:)",104,0);(Separator,",","literal",61,0);(Bang,"!","name",17,0);
        (Grouping,"{","punct:(",18,0);(Separator,":","literal",16,1);(Grouping,"[","punct::",3,2);
        (Grouping,"]","punct:[",3,2);(Grouping,"}","punct:]",18,1);(Ampersand,"&","punct:(",14,0);
        (Pipe,"|","name",15,0);(Fat_arrow,"=>","name",8,2);(Arithmetic,"-","name",1,0) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Grouping,"(","keyword",8,0);(Separator,",","name",3,0);(Grouping,")","name",8,0);
        (Assignment,"=","punct:)",1,0);(Path_separator,"::","name",5,0);(Separator,".","name",6,0);
        (Try,"?","punct:)",3,0);(Separator,";","punct:?",1,0) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Assignment,"=","name",3,0);(Separator,".","name",12,0);(Grouping,"(","name",11,0);
        (Grouping,")","punct:(",11,0);(Try,"?","punct:)",3,0);(Separator,";","punct:?",3,0);
        (Pipe,"|","punct:(",2,0);(Separator,":","name",1,0);(Path_separator,"::","name",4,0);
        (Ampersand,"&","punct:(",1,0);(Grouping,"[","name",1,0);(Grouping,"]","literal",1,0) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Grouping,"{","keyword",6,0);(Path_separator,"::","name",1,1);(Bang,"!","name",1,1);
        (Assignment,"=","name",4,2);(Separator,".","name",6,2);(Grouping,"(","name",8,2);
        (Grouping,")","punct:(",8,2);(Fat_arrow,"=>","punct:)",2,2);(Separator,";","keyword",6,4);
        (Grouping,"}","punct:;",6,3);(Try,"?","name",4,3) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",1,0);(Grouping,"(","name",6,0);
        (Grouping,")","name",6,0);(Try,"?","punct:)",3,0);(Separator,";","punct:?",4,0);
        (Separator,".","name",5,0);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Grouping,"{","keyword",3,0);(Assignment,"=","name",2,1);(Path_separator,"::","name",5,1);
        (Grouping,"(","name",10,1);(Grouping,")","punct:(",10,1);(Separator,";","punct:)",5,1);
        (Separator,".","name",5,1);(Ampersand,"&","punct:(",2,1);(Try,"?","keyword",2,1);
        (Comparison,"==","punct:?",2,1);(Bang,"!","name",2,2);(Grouping,"}","punct:;",3,1);
        (Separator,":","name",1,1);(Grouping,"[","name",1,1);(Grouping,"]","literal",1,1);
        (Separator,",","punct:)",1,2) ];

    (* cli/tests/exec_server.rs *)
    hpx "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Assignment,"=","name",4,0);(Separator,".","name",39,0);(Grouping,"(","name",45,0);
        (Grouping,")","punct:(",45,0);(Pipe,"|","punct:(",20,0);(Grouping,"[","name",13,0);
        (Grouping,"]","literal",13,0);(Comparison,"==","punct:)",5,0);(Grouping,"{","punct:|",4,0);
        (Separator,",","literal",4,1);(Grouping,"}","punct:)",4,0);(Path_separator,"::","name",1,1);
        (Separator,";","punct:)",5,1);(Logic,"&&","punct:)",3,1);(Arithmetic,"*","punct:(",2,3);
        (Logic,"||","punct:(",1,1);(Try,"?","punct:)",1,1);(Bang,"!","name",1,0) ];

    (* cli/tests/features.rs *)
    hpx "cli/tests/features.rs" "codex_command" 22 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/login.rs *)
    hpx "cli/tests/login.rs" "codex_command" 33 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/login.rs *)
    hpx "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Assignment,"=","name",1,0);(Grouping,"(","name",8,0);(Grouping,")","name",8,0);
        (Try,"?","punct:)",1,0);(Separator,";","punct:?",2,0);(Separator,".","name",6,0);
        (Separator,",","name",3,0) ];

    (* cli/tests/login.rs *)
    hpx "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Path_separator,"::","name",2,0);(Grouping,"(","name",4,0);(Separator,".","name",1,0);
        (Grouping,")","literal",4,0);(Separator,",","punct:)",2,0);(Try,"?","punct:)",1,0);
        (Separator,";","punct:?",1,0) ];

    (* cli/tests/login.rs *)
    hpx "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Separator,".","name",1,0);(Grouping,")","literal",4,0);(Try,"?","punct:)",2,0);
        (Separator,";","punct:?",1,0);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hpx "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hpx "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Path_separator,"::","name",10,0);(Grouping,"(","name",12,0);(Separator,".","name",5,0);
        (Grouping,")","literal",12,0);(Try,"?","punct:)",5,0);(Separator,";","punct:?",5,0);
        (Separator,",","punct:)",5,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hpx "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hpx "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Grouping,"{","name",1,0);(Separator,":","name",4,1);(Separator,",","literal",4,1);
        (Grouping,"(","name",1,1);(Grouping,")","literal",1,1);(Ampersand,"&","punct::",1,1);
        (Grouping,"[","punct:&",1,1);(Grouping,"]","punct:[",1,1);(Grouping,"}","punct:,",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hpx "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Assignment,"=","name",1,0);(Grouping,"(","name",10,0);(Grouping,")","name",10,0);
        (Separator,".","punct:)",4,0);(Separator,";","punct:)",4,0);(Path_separator,"::","name",6,0);
        (Try,"?","punct:)",3,0);(Separator,",","punct:)",2,0) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hpx "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/mcp_add_remove.rs *)
    hpx "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hpx "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hpx "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Assignment,"=","name",1,0);(Grouping,"(","name",10,0);(Grouping,")","name",10,0);
        (Separator,".","punct:)",5,0);(Try,"?","keyword",3,0);(Separator,";","punct:?",3,0);
        (Separator,",","punct:)",2,0);(Path_separator,"::","name",2,0);(Ampersand,"&","punct:(",2,0);
        (Bang,"!","name",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "new" 41 true
      [ (Path_separator,"::","name",1,0);(Grouping,"(","name",1,0);(Separator,",","name",1,0);
        (Ampersand,"&","punct:,",1,0);(Grouping,"[","punct:&",1,0);(Grouping,"]","literal",1,0);
        (Grouping,")","punct:]",1,0);(Separator,".","punct:)",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Assignment,"=","name",6,0);(Path_separator,"::","name",5,0);(Grouping,"(","name",16,0);
        (Grouping,")","punct:(",16,0);(Separator,".","punct:)",9,0);(Separator,";","keyword",8,0);
        (Try,"?","punct:)",2,0);(Bang,"!","name",4,0);(Separator,",","literal",6,0);
        (Pipe,"|","punct:(",2,0);(Grouping,"{","punct:)",3,0);(Grouping,"}","punct:)",3,0) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [ (Path_separator,"::","name",8,0);(Grouping,"(","name",29,0);(Grouping,")","literal",29,0);
        (Separator,".","punct:)",24,0);(Bang,"!","name",4,0);(Grouping,"{","punct:(",5,0);
        (Separator,":","literal",14,1);(Separator,",","name",15,1);(Grouping,"[","punct::",4,1);
        (Grouping,"]","literal",4,1);(Grouping,"}","literal",5,1);(Ampersand,"&","punct:(",4,0);
        (Separator,";","keyword",3,0);(Pipe,"|","keyword",2,0);(Angle,"<","name",1,1);
        (Angle,">","name",1,1);(Assignment,"=","punct:>",1,1);(Comparison,"==","punct:)",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [ (Assignment,"=","name",2,0);(Bang,"!","name",3,0);(Grouping,"(","punct:!",22,0);
        (Separator,",","literal",5,0);(Separator,".","name",17,0);(Grouping,")","punct:(",22,0);
        (Separator,";","punct:)",4,0);(Grouping,"{","name",2,0);(Ampersand,"&","punct:(",3,1);
        (Grouping,"}","punct:;",2,0);(Path_separator,"::","name",4,0);(Separator,":","literal",3,1);
        (Grouping,"[","punct::",1,1);(Grouping,"]","name",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "start" 136 true
      [ (Assignment,"=","name",7,0);(Path_separator,"::","name",9,0);(Grouping,"(","name",35,0);
        (Grouping,")","literal",35,0);(Try,"?","punct:)",3,0);(Separator,".","punct:)",24,0);
        (Separator,",","literal",14,0);(Grouping,"[","punct:(",1,0);(Grouping,"]","literal",1,0);
        (Separator,";","punct:?",7,0);(Ampersand,"&","punct:(",3,0);(Grouping,"{","keyword",4,0);
        (Fat_arrow,"=>","punct:)",2,1);(Grouping,"}","punct:;",4,2);(Bang,"!","name",1,2) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Grouping,"(","name",10,0);(Separator,",","name",1,0);(Grouping,"{","keyword",4,0);
        (Assignment,"=","name",1,2);(Path_separator,"::","name",2,2);(Grouping,")","punct:(",10,2);
        (Separator,";","punct:)",4,2);(Separator,".","name",7,2);(Ampersand,"&","punct:(",2,2);
        (Try,"?","keyword",3,2);(Comparison,"==","punct:?",1,2);(Bang,"!","name",1,3);
        (Grouping,"}","punct:;",4,2) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "callback" 201 false
      [ (Separator,":","name",1,0);(Angle,"<","name",1,0);(Separator,",","name",4,0);
        (Angle,">","name",1,0);(Assignment,"=","punct:>",2,0);(Separator,".","name",8,0);
        (Grouping,"(","name",9,0);(Grouping,")","punct:(",9,0);(Separator,";","punct:)",3,0);
        (Path_separator,"::","name",1,0);(Ampersand,"&","punct:(",2,0);(Grouping,"[","name",2,0);
        (Grouping,"]","literal",2,0);(Try,"?","punct:)",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "finish" 212 true
      [ (Grouping,"(","keyword",8,0);(Separator,",","name",4,0);(Grouping,")","name",8,0);
        (Assignment,"=","punct:)",2,0);(Grouping,"{","keyword",1,0);(Path_separator,"::","name",1,1);
        (Bang,"!","name",1,1);(Separator,".","name",10,1);(Ampersand,"&","punct:(",1,1);
        (Grouping,"}","punct:)",1,0);(Try,"?","punct:)",2,0);(Separator,";","punct:?",2,0) ];

    (* cli/tests/mcp_login.rs *)
    hpx "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Assignment,"=","name",15,0);(Separator,".","name",69,0);(Grouping,"(","name",81,0);
        (Grouping,")","punct:(",81,0);(Try,"?","keyword",11,0);(Separator,";","punct:?",27,0);
        (Separator,":","name",12,0);(Angle,"<","name",6,0);(Separator,",","name",32,0);
        (Angle,">","name",4,0);(Bang,"!","name",19,0);(Path_separator,"::","name",13,0);
        (Ampersand,"&","punct:(",6,0);(Grouping,"{","name",4,0);(Grouping,"}","punct:;",4,0);
        (At_sign,"@","punct:,",1,1);(Pipe,"|","punct:(",2,0);(Comparison,"==","punct:)",1,0);
        (Grouping,"[","name",7,0);(Grouping,"]","literal",7,0);(Range,"..=","literal",1,0);
        (Angle,">>","name",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Bang,"!","name",1,0);(Grouping,"(","punct:!",3,0);(Separator,",","literal",2,0);
        (Separator,".","name",2,0);(Grouping,")","punct:(",3,0);(Assignment,"=","name",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",5,0);
        (Grouping,")","literal",5,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",3,0);
        (Separator,".","name",2,0);(Separator,",","literal",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Assignment,"=","name",1,0);(Grouping,"(","name",3,0);(Grouping,")","name",3,0);
        (Try,"?","punct:)",1,0);(Separator,";","punct:?",2,0);(Separator,".","name",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Grouping,"{","name",1,0);(Separator,":","name",3,1);(Separator,",","literal",4,1);
        (Ampersand,"&","punct::",1,1);(Grouping,"[","punct:&",1,1);(Grouping,"]","punct:[",1,1);
        (Grouping,"}","punct:,",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Path_separator,"::","name",2,0);(Grouping,"(","name",4,0);(Separator,".","name",1,0);
        (Grouping,")","name",4,0);(Separator,",","punct:)",2,0);(Try,"?","punct:)",1,0);
        (Separator,";","punct:?",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Path_separator,"::","name",8,0);(Grouping,"(","name",18,0);(Separator,".","name",12,0);
        (Grouping,")","literal",18,0);(Try,"?","punct:)",4,0);(Separator,";","punct:?",4,0);
        (Separator,",","punct:)",4,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Grouping,"(","name",1,0);(Separator,",","name",2,0);(Grouping,")","punct:,",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Grouping,"(","name",1,0);(Separator,",","name",2,0);(Grouping,")","punct:,",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",14,0);
        (Grouping,")","punct:(",14,0);(Try,"?","punct:)",5,0);(Separator,";","punct:?",6,0);
        (Separator,".","name",6,0);(Separator,",","punct:)",4,0);(Ampersand,"&","punct:,",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Assignment,"=","name",2,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",8,0);
        (Grouping,")","punct:(",8,0);(Try,"?","punct:)",4,0);(Separator,";","punct:?",4,0);
        (Separator,".","name",2,0);(Separator,",","name",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",14,0);
        (Grouping,")","punct:(",14,0);(Try,"?","punct:)",5,0);(Separator,";","punct:?",6,0);
        (Separator,".","name",6,0);(Separator,",","punct:)",4,0);(Ampersand,"&","punct:,",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",12,0);
        (Grouping,")","punct:(",12,0);(Try,"?","punct:)",4,0);(Separator,";","punct:?",5,0);
        (Separator,".","name",5,0);(Separator,",","punct:)",4,0);(Ampersand,"&","punct:,",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",6,0);(Grouping,"(","name",21,0);
        (Grouping,")","punct:(",21,0);(Try,"?","punct:)",6,0);(Separator,";","punct:?",7,0);
        (Separator,".","name",12,0);(Separator,",","punct:)",6,0);(Ampersand,"&","punct:,",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Grouping,"(","keyword",27,0);(Separator,",","name",9,0);(Grouping,")","name",27,0);
        (Assignment,"=","punct:)",6,0);(Try,"?","punct:)",6,0);(Separator,";","punct:?",10,0);
        (Separator,".","name",16,0);(Path_separator,"::","name",5,0);(Ampersand,"&","punct:(",6,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",15,0);
        (Grouping,")","punct:(",15,0);(Try,"?","punct:)",4,0);(Separator,";","punct:?",6,0);
        (Separator,".","name",8,0);(Ampersand,"&","punct:(",3,0);(Separator,",","punct:)",4,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Assignment,"=","name",7,0);(Separator,".","name",5,0);(Grouping,"(","name",12,0);
        (Grouping,")","name",12,0);(Separator,";","punct:)",10,0);(Bang,"!","name",3,0);
        (Path_separator,"::","name",5,0);(Ampersand,"&","punct:(",1,0);(Try,"?","punct:)",2,0);
        (Grouping,"{","punct:)",4,0);(Comparison,"==","name",1,1);(Grouping,"}","punct:;",4,1);
        (Logic,"&&","name",1,1);(Separator,",","name",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",5,0);
        (Grouping,")","punct:(",5,0);(Try,"?","punct:)",2,0);(Separator,";","punct:?",2,0);
        (Separator,".","name",2,0);(Separator,",","punct:)",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",5,0);
        (Grouping,")","punct:(",5,0);(Try,"?","punct:)",2,0);(Separator,";","punct:?",2,0);
        (Separator,".","name",2,0);(Separator,",","punct:)",2,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Separator,".","name",7,0);(Grouping,"(","name",11,0);(Grouping,")","punct:(",11,0);
        (Separator,",","literal",1,0);(Separator,";","punct:)",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Separator,".","name",7,0);(Grouping,"(","name",12,0);(Grouping,")","punct:(",12,0);
        (Bang,"!","name",1,0);(Separator,";","punct:)",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Grouping,"(","keyword",48,0);(Separator,",","name",19,0);(Grouping,")","name",48,0);
        (Assignment,"=","punct:)",7,0);(Try,"?","punct:)",9,0);(Separator,";","punct:?",14,0);
        (Separator,".","punct:)",36,0);(Pipe,"|","punct:(",2,0);(Grouping,"{","punct:|",4,0);
        (Bang,"!","name",7,1);(Separator,":","literal",6,2);(Grouping,"}","literal",4,2);
        (Path_separator,"::","name",7,0);(Angle,"<","punct:::",2,0);(Angle,">>","name",1,0);
        (Ampersand,"&","punct:,",3,0);(Grouping,"[","punct:(",3,0);(Grouping,"]","literal",3,0);
        (Angle,">","punct:)",1,0);(Arithmetic,"*","literal",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Assignment,"=","name",2,0);(Path_separator,"::","name",7,0);(Grouping,"(","name",17,0);
        (Grouping,")","punct:(",17,0);(Separator,",","punct:)",10,0);(Separator,";","punct:)",6,0);
        (Grouping,"[","keyword",1,0);(Grouping,"]","punct:,",1,0);(Grouping,"{","punct:]",1,0);
        (Separator,".","name",8,1);(Ampersand,"&","punct:(",1,1);(Try,"?","punct:)",3,1);
        (Grouping,"}","punct:;",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",8,0);(Grouping,"(","name",32,0);
        (Grouping,")","punct:(",32,0);(Try,"?","punct:)",3,0);(Separator,";","punct:?",6,0);
        (Separator,".","punct:)",17,0);(Separator,",","punct:)",24,0);(Bang,"!","name",4,0);
        (Grouping,"{","punct:(",6,0);(Separator,":","literal",14,1);(Grouping,"}","punct:{",6,2);
        (Grouping,"[","punct::",1,1);(Grouping,"]","punct:)",1,1);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false
      [ (Assignment,"=","name",3,0);(Grouping,"(","name",21,0);(Separator,".","name",15,0);
        (Grouping,")","punct:(",21,0);(Try,"?","punct:)",4,0);(Separator,";","punct:)",6,0);
        (Bang,"!","name",3,0);(Grouping,"{","punct:(",5,0);(Separator,":","literal",17,1);
        (Separator,",","literal",17,1);(Grouping,"[","punct::",2,1);(Grouping,"}","literal",5,2);
        (Grouping,"]","punct:}",2,1);(Ampersand,"&","punct:(",2,0);(Path_separator,"::","name",4,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Grouping,"(","name",15,0);(Path_separator,"::","name",2,0);(Grouping,")","literal",15,0);
        (Try,"?","punct:)",2,0);(Separator,".","punct:)",16,0);(Separator,",","literal",3,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "success" 1309 true
      [ (Assignment,"=","name",1,0);(Separator,".","name",6,0);(Grouping,"(","name",6,0);
        (Grouping,")","name",6,0);(Try,"?","keyword",2,0);(Separator,";","punct:?",2,0);
        (Bang,"!","name",1,0);(Separator,",","punct:)",2,0);(Path_separator,"::","name",2,0);
        (Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hpx "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Bang,"!","name",1,0);(Grouping,"(","punct:!",1,0);(Grouping,"{","punct:(",3,0);
        (Separator,":","literal",13,1);(Grouping,"[","punct::",2,1);(Separator,",","name",10,2);
        (Grouping,"}","name",3,2);(Grouping,"]","punct:}",2,1);(Grouping,")","punct:}",1,0) ];

    (* cli/tests/queue.rs *)
    hpx "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Assignment,"=","name",2,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",3,0);
        (Grouping,")","literal",3,0);(Try,"?","punct:)",2,0);(Separator,";","punct:?",2,0) ];

    (* cli/tests/queue.rs *)
    hpx "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Assignment,"=","name",12,0);(Grouping,"(","name",48,0);(Grouping,")","name",48,0);
        (Separator,".","punct:)",30,0);(Try,"?","keyword",20,0);(Separator,";","punct:?",22,0);
        (Separator,":","name",30,0);(Path_separator,"::","name",12,0);(Bang,"!","name",14,0);
        (Grouping,"[","name",22,0);(Grouping,"]","literal",22,0);(Separator,",","punct:]",37,0);
        (Grouping,"{","punct:(",18,0);(Grouping,"}","punct:,",18,1);(Pipe,"|","name",1,1);
        (Fat_arrow,"=>","name",3,1);(Arithmetic,"-","punct::",3,3) ];

    (* cli/tests/queue.rs *)
    hpx "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Assignment,"=","name",11,0);(Path_separator,"::","name",17,0);(Grouping,"(","name",35,0);
        (Grouping,")","punct:(",35,0);(Try,"?","punct:)",10,0);(Separator,";","punct:?",12,0);
        (Separator,".","name",25,0);(Separator,",","punct:)",25,0);(Bang,"!","name",3,0);
        (Grouping,"{","keyword",3,0);(Grouping,"}","keyword",3,0);(Grouping,"[","punct:{",3,1);
        (Grouping,"]","punct:,",3,1);(Logic,"||","punct:(",1,0);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/queue.rs *)
    hpx "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Path_separator,"::","name",10,0);(Separator,";","name",3,0);(Grouping,"(","name",7,0);
        (Grouping,")","literal",7,0);(Separator,",","punct:)",2,0);(Grouping,"{","keyword",2,0);
        (Bang,"!","keyword",1,1);(Separator,".","name",3,1);(Try,"?","punct:)",2,1);
        (Grouping,"}","punct:;",2,1);(Angle,"<","punct:::",1,1);(Angle,">","name",1,1) ];

    (* cli/tests/queue.rs *)
    hpx "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Assignment,"=","name",8,0);(Grouping,"(","name",40,0);(Grouping,")","punct:(",40,0);
        (Try,"?","punct:)",9,0);(Separator,";","punct:?",14,0);(Path_separator,"::","name",16,0);
        (Separator,".","name",27,0);(Separator,",","punct:?",9,0);(Grouping,"{","keyword",3,0);
        (Grouping,"}","punct:;",3,1);(Grouping,"[","punct:(",2,0);(Grouping,"]","literal",2,0);
        (Bang,"!","name",5,0) ];

    (* cli/tests/rollout_trace.rs *)
    hpx "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",8,0);(Grouping,"(","name",12,0);
        (Grouping,")","name",12,0);(Separator,".","punct:)",9,0);(Separator,",","literal",5,0);
        (Grouping,"[","punct:(",1,0);(Grouping,"]","literal",1,0);(Try,"?","keyword",3,0);
        (Separator,";","punct:?",2,0);(Bang,"!","name",1,0);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hpx "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Assignment,"=","name",2,0);(Grouping,"(","name",13,0);(Grouping,")","literal",13,0);
        (Try,"?","punct:)",3,0);(Separator,";","punct:?",5,0);(Separator,",","name",6,0);
        (Ampersand,"&","punct:(",2,0);(Pipe,"|","punct:,",2,0);(Grouping,"{","punct:|",3,0);
        (Separator,".","name",7,1);(Grouping,"}","punct:;",3,0);(Bang,"!","name",1,1);
        (Path_separator,"::","name",1,1) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hpx "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Assignment,"=","name",12,0);(Path_separator,"::","name",18,0);(Grouping,"(","name",93,0);
        (Grouping,")","punct:(",93,0);(Separator,".","punct:)",69,0);(Separator,";","keyword",19,0);
        (Bang,"!","name",8,0);(Separator,",","literal",30,0);(Try,"?","punct:)",7,0);
        (Ampersand,"&","punct:(",5,0);(Grouping,"[","punct:!",3,0);(Grouping,"]","punct:,",3,0);
        (Comparison,"!=","name",2,0);(Logic,"||","punct:)",3,0);(Grouping,"{","punct:)",1,0);
        (Grouping,"}","punct:;",1,0);(Separator,":","name",1,0);(Angle,"<","name",1,0);
        (Angle,">","name",1,0);(Pipe,"|","punct:(",2,0);(Logic,"&&","punct:)",3,0);
        (Comparison,"==","punct:)",1,0) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hpx "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Separator,".","name",7,0);(Grouping,"(","name",13,0);(Grouping,")","literal",13,0);
        (Logic,"||","punct:)",1,0);(Grouping,"{","punct:)",3,0);(Bang,"!","name",2,1);
        (Separator,";","punct:)",5,1);(Grouping,"}","punct:;",3,0);(Assignment,"=","name",1,1);
        (Path_separator,"::","name",4,1);(Grouping,"[","punct:(",1,1);(Separator,",","literal",2,1);
        (Grouping,"]","literal",1,1);(Try,"?","punct:)",1,1);(Ampersand,"&","punct:(",1,1) ];

    (* cli/tests/sandbox_tty.rs *)
    hpx "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Grouping,"{","name",4,0);(Separator,",","name",15,1);(Range,"..","punct:,",1,1);
        (Grouping,"}","punct:..",4,0);(Assignment,"=","punct:}",7,0);(Grouping,"(","name",22,0);
        (Ampersand,"&","punct:,",6,0);(Path_separator,"::","name",11,0);(Grouping,")","punct:(",22,0);
        (Grouping,"[","punct:&",1,0);(Grouping,"]","punct:[",1,0);(Separator,".","punct:)",13,0);
        (Try,"?","keyword",5,0);(Separator,";","punct:?",10,0);(Bang,"!","keyword",3,2);
        (Logic,"&&","name",1,2);(Angle,"<","punct:::",1,1);(Angle,">","name",1,1) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpx "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",5,0);(Grouping,"(","name",11,0);
        (Grouping,")","literal",11,0);(Separator,".","punct:)",8,0);(Grouping,"[","punct:(",1,0);
        (Separator,",","literal",3,0);(Grouping,"]","literal",1,0);(Try,"?","punct:)",1,0);
        (Separator,";","punct:?",4,0);(Bang,"!","keyword",3,0);(Logic,"&&","punct:)",1,0);
        (Ampersand,"&","punct:(",1,0);(Grouping,"{","punct:)",1,0);(Grouping,"}","punct:;",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpx "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",9,0);(Grouping,"(","name",20,0);
        (Grouping,")","punct:(",20,0);(Try,"?","punct:)",4,0);(Separator,";","punct:?",7,0);
        (Separator,".","name",13,0);(Separator,",","punct:)",6,0);(Grouping,"[","punct:(",1,0);
        (Grouping,"]","literal",1,0);(Ampersand,"&","punct:(",1,0);(Bang,"!","keyword",3,0);
        (Logic,"&&","punct:)",1,0);(Logic,"||","punct:)",1,0);(Grouping,"{","punct:)",1,0);
        (Grouping,"}","punct:;",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpx "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Path_separator,"::","name",5,0);(Grouping,"(","name",15,0);(Separator,".","name",10,0);
        (Grouping,")","punct:(",15,0);(Separator,",","punct:)",3,0);(Try,"?","punct:)",3,0);
        (Separator,";","punct:?",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpx "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Assignment,"=","name",3,0);(Grouping,"(","name",13,0);(Separator,",","name",5,0);
        (Path_separator,"::","name",3,0);(Grouping,")","punct:(",13,0);(Try,"?","punct:)",4,0);
        (Separator,";","punct:?",4,0);(Separator,".","name",8,0);(Bang,"!","name",1,0);
        (Ampersand,"&","punct:(",1,0);(Grouping,"[","punct:?",1,0);(Grouping,"]","literal",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpx "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Assignment,"=","name",2,0);(Grouping,"(","name",7,0);(Path_separator,"::","name",2,0);
        (Grouping,")","literal",7,0);(Separator,",","punct:)",3,0);(Separator,".","name",3,0);
        (Try,"?","keyword",4,0);(Separator,";","punct:?",3,0);(Separator,":","name",1,0);
        (Ampersand,"&","punct:(",1,0);(Bang,"!","name",1,0);(Grouping,"[","name",1,0);
        (Grouping,"]","literal",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hpx "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Grouping,"(","name",8,0);(Grouping,")","name",8,0);(Separator,";","punct:)",2,0);
        (Bang,"!","name",1,0);(Path_separator,"::","name",1,0);(Separator,",","punct:)",1,0);
        (Separator,".","name",3,0);(Try,"?","keyword",2,0) ];

    (* cli/tests/update.rs *)
    hpx "cli/tests/update.rs" "codex_command" 6 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",4,0);
        (Grouping,")","literal",4,0);(Try,"?","punct:)",1,0);(Separator,";","punct:)",2,0);
        (Separator,".","name",1,0);(Separator,",","literal",1,0) ];

    (* cli/tests/worktree.rs *)
    hpx "cli/tests/worktree.rs" "git" 20 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",4,0);(Grouping,"(","name",12,0);
        (Grouping,")","literal",12,0);(Separator,".","punct:)",10,0);(Grouping,"[","punct:(",1,0);
        (Separator,",","literal",6,0);(Grouping,"]","punct:,",1,0);(Try,"?","punct:)",2,0);
        (Separator,";","punct:?",2,0);(Bang,"!","name",1,0);(Ampersand,"&","punct:(",1,0) ];

    (* cli/tests/worktree.rs *)
    hpx "cli/tests/worktree.rs" "feed" 44 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",1,0);(Grouping,"(","name",9,0);
        (Grouping,")","punct:(",9,0);(Separator,";","punct:)",7,0);(Ampersand,"&","keyword",3,0);
        (Grouping,"{","name",5,0);(Separator,".","name",12,1);(Comparison,"==","literal",2,1);
        (Grouping,"}","punct:;",5,1);(Bang,"!","keyword",2,2);(Logic,"&&","punct:)",1,2) ];

    (* cli/tests/worktree.rs *)
    hpx "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Assignment,"=","name",11,0);(Path_separator,"::","name",18,0);(Grouping,"(","name",38,0);
        (Separator,".","name",27,0);(Grouping,")","punct:(",38,0);(Separator,",","punct:)",21,0);
        (Ampersand,"&","punct:,",7,0);(Grouping,"{","name",9,0);(Separator,":","name",2,1);
        (Grouping,"}","punct:,",9,0);(Grouping,"[","punct:&",1,0);(Grouping,"]","punct:[",1,0);
        (Try,"?","keyword",6,0);(Separator,";","punct:?",15,0);(Bang,"!","name",8,2);
        (Fat_arrow,"=>","punct:)",2,3);(Angle,"<","punct:::",3,3);(Angle,">","name",3,3);
        (Arithmetic,"*","keyword",1,0);(Comparison,"!=","name",1,0);(Logic,"||","punct:(",1,0) ];

    (* cli/tests/worktree.rs *)
    hpx "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Assignment,"=","name",118,0);(Path_separator,"::","name",219,0);(Grouping,"(","name",776,0);
        (Grouping,")","punct:(",776,0);(Separator,".","punct:)",543,0);(Try,"?","punct:)",132,0);
        (Separator,";","punct:?",248,0);(Grouping,"[","keyword",87,0);(Ampersand,"&","punct:[",128,0);
        (Separator,",","name",358,0);(Grouping,"]","punct:)",87,0);(Grouping,"{","punct:]",111,0);
        (Grouping,"}","punct:;",111,0);(Bang,"!","name",89,0);(Comparison,"==","name",27,0);
        (Separator,":","name",27,0);(Angle,"<","name",31,0);(Angle,">","name",17,0);
        (Pipe,"|","punct:(",84,1);(Logic,"||","punct:(",9,2);(Logic,"&&","punct:)",13,4);
        (Fat_arrow,"=>","punct:)",13,4);(Comparison,">=","punct:)",1,4);(Angle,">>","name",7,1);
        (Arithmetic,"*","punct:(",2,3) ];

    (* cli/tests/worktree.rs *)
    hpx "cli/tests/worktree.rs" "drop" 279 false
      [ (Assignment,"=","name",1,0);(Separator,".","name",1,0);(Grouping,"(","literal",1,0);
        (Grouping,")","punct:(",1,0);(Separator,";","punct:)",1,0) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hpx "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Bang,"!","name",1,0);(Grouping,"[","punct:!",1,0);(Path_separator,"::","name",4,0);
        (Grouping,"(","name",6,0);(Grouping,"{","name",4,0);(Separator,":","name",6,1);
        (Separator,".","name",2,2);(Grouping,")","punct:(",6,2);(Separator,",","punct:)",8,2);
        (Grouping,"}","punct:,",4,2);(Grouping,"]","punct:,",1,0) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hpx "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",11,0);(Grouping,"(","name",18,0);
        (Grouping,")","name",18,0);(Separator,";","punct:)",5,0);(Separator,".","name",9,0);
        (Separator,",","punct:)",33,0);(Grouping,"{","name",5,0);(Separator,":","name",23,1);
        (Grouping,"}","punct:,",5,0);(Bang,"!","name",3,0);(Grouping,"[","punct:!",1,1);
        (Grouping,"]","punct:)",1,1) ];

    (* exec/tests/suite/approval_policy.rs *)
    hpx "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Assignment,"=","name",6,0);(Grouping,"(","name",20,0);(Grouping,")","punct:(",20,0);
        (Separator,";","punct:)",8,0);(Path_separator,"::","name",9,0);(Separator,".","name",12,0);
        (Separator,",","punct:)",8,0);(Try,"?","punct:)",3,0);(Bang,"!","name",2,0);
        (Grouping,"[","punct:!",1,0);(Grouping,"]","punct:,",1,0);(Ampersand,"&","punct:(",2,0) ];

    (* exec/tests/suite/approval_policy.rs *)
    hpx "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Grouping,"(","keyword",3,0);(Separator,",","name",3,0);(Grouping,")","name",3,0);
        (Assignment,"=","punct:)",1,0);(Separator,".","punct:)",1,0);(Try,"?","keyword",1,0);
        (Separator,";","punct:?",1,0) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hpx "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Path_separator,"::","name",2,0);(Grouping,"(","name",3,0);(Ampersand,"&","punct:(",1,0);
        (Separator,".","name",3,0);(Grouping,")","name",3,0);(Pipe,"|","punct:(",2,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hpx "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Bang,"!","name",1,0);(Grouping,"(","punct:!",13,0);(Separator,".","name",12,0);
        (Grouping,")","punct:(",13,0);(Separator,",","punct:)",2,0);(Path_separator,"::","name",6,0);
        (Ampersand,"&","punct:(",1,0);(Separator,";","punct:)",1,0);(Try,"?","punct:)",1,0);
        (Pipe,"|","punct:(",6,0);(Angle,"<","punct:::",1,0);(Angle,">","name",1,0);
        (Grouping,"[","name",2,0);(Grouping,"]","literal",2,0);(Comparison,"==","punct:]",1,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hpx "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Assignment,"=","name",4,0);(Grouping,"(","name",39,0);(Grouping,")","punct:(",39,0);
        (Separator,";","punct:)",9,0);(Path_separator,"::","name",25,0);(Separator,".","punct:)",19,0);
        (Bang,"!","name",6,0);(Separator,",","literal",33,0);(Ampersand,"&","punct:(",5,0);
        (Grouping,"{","punct:(",10,0);(Separator,":","literal",29,1);(Grouping,"}","literal",10,1);
        (Try,"?","punct:)",5,0);(Grouping,"[","punct::",6,1);(Grouping,"]","punct:[",6,2) ];

    (* exec/tests/suite/ephemeral.rs *)
    hpx "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Path_separator,"::","name",4,0);(Grouping,"(","name",4,0);(Bang,"!","name",1,0);
        (Grouping,"[","punct:!",1,0);(Grouping,")","literal",4,0);(Separator,",","punct:)",4,0);
        (Grouping,"]","punct:,",1,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hpx "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Assignment,"=","name",1,0);(Separator,".","name",12,0);(Grouping,"(","name",13,0);
        (Grouping,")","literal",13,0);(Separator,";","punct:)",2,0);(Bang,"!","keyword",1,0);
        (Grouping,"{","punct:)",1,0);(Grouping,"}","punct:;",1,0);(Path_separator,"::","name",2,0);
        (Pipe,"|","punct:(",4,0) ];

    (* exec/tests/suite/resume.rs *)
    hpx "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Path_separator,"::","name",5,0);(Grouping,"(","name",34,0);(Grouping,")","name",34,0);
        (Grouping,"{","punct:)",10,0);(Assignment,"=","name",6,1);(Fat_arrow,"=>","punct:)",2,2);
        (Separator,",","name",3,2);(Grouping,"}","punct:,",10,1);(Separator,";","punct:}",12,1);
        (Bang,"!","keyword",2,1);(Separator,".","name",23,1);(Separator,":","punct:)",1,2);
        (Angle,"<","name",1,2);(Angle,">","name",1,2);(Pipe,"|","punct:(",4,2);
        (Comparison,"==","punct:)",2,2);(Logic,"&&","punct:)",3,2) ];

    (* exec/tests/suite/resume.rs *)
    hpx "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Assignment,"=","name",4,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",14,0);
        (Grouping,")","name",14,0);(Separator,".","punct:)",12,0);(Separator,";","punct:)",4,0);
        (Separator,":","name",1,0);(Pipe,"|","punct:(",4,0) ];

    (* exec/tests/suite/resume.rs *)
    hpx "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Assignment,"=","name",6,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",32,0);
        (Grouping,")","name",32,0);(Separator,".","punct:)",23,0);(Separator,";","punct:)",13,0);
        (Grouping,"{","punct:)",8,0);(Grouping,"}","punct:;",8,1);(Separator,":","punct:)",1,1);
        (Angle,"<","name",1,1);(Separator,",","name",1,1);(Angle,">","name",1,1);
        (Pipe,"|","punct:(",12,1);(Comparison,"!=","punct:)",3,1);(Comparison,"==","punct:)",1,1) ];

    (* exec/tests/suite/resume.rs *)
    hpx "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Assignment,"=","name",2,0);(Bang,"!","name",3,0);(Grouping,"(","punct:!",6,0);
        (Grouping,")","literal",6,0);(Separator,";","punct:)",2,0);(Path_separator,"::","name",4,0);
        (Grouping,"[","punct:!",1,0);(Ampersand,"&","punct:(",3,0);(Separator,",","punct:)",4,0);
        (Grouping,"]","punct:,",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hpx "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Path_separator,"::","name",1,0);(Grouping,"(","name",4,0);(Separator,",","name",1,0);
        (Grouping,")","literal",4,0);(Separator,".","punct:)",3,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hpx "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Path_separator,"::","name",43,0);(Separator,";","name",20,0);(Assignment,"=","name",7,0);
        (Grouping,"(","name",38,0);(Grouping,")","punct:(",38,0);(Separator,".","punct:)",27,0);
        (Pipe,"|","punct:(",6,0);(Separator,",","name",22,0);(Try,"?","punct:)",4,0);
        (Grouping,"{","name",5,0);(Separator,":","name",9,1);(Grouping,"}","punct:,",5,0);
        (Ampersand,"&","punct:,",3,0);(Grouping,"[","punct:&",1,0);(Grouping,"]","punct:)",1,0);
        (Logic,"||","punct:(",1,0);(Fat_arrow,"=>","name",2,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hpx "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",4,0);(Grouping,"(","name",9,0);
        (Grouping,")","punct:(",9,0);(Separator,".","punct:)",3,0);(Try,"?","punct:)",1,0);
        (Separator,";","punct:?",5,0);(Ampersand,"&","punct:(",3,0);(Separator,",","name",4,0);
        (Grouping,"{","keyword",1,0);(Grouping,"}","punct:;",1,0);(Bang,"!","name",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hpx "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Assignment,"=","name",2,0);(Grouping,"(","name",8,0);(Bang,"!","name",1,0);
        (Grouping,"[","punct:!",1,0);(Separator,".","literal",8,0);(Grouping,")","punct:(",8,0);
        (Grouping,"]","punct:)",1,0);(Separator,",","punct:]",6,0);(Path_separator,"::","name",1,0);
        (Separator,";","keyword",3,0);(Grouping,"{","keyword",1,0);(Grouping,"}","punct:;",1,0);
        (Pipe,"|","punct:(",2,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hpx "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Grouping,"{","keyword",1,0);(Assignment,"=","name",16,1);(Grouping,"[","punct:=",14,1);
        (Separator,";","literal",27,1);(Grouping,"]","literal",14,1);(Path_separator,"::","name",34,1);
        (Grouping,"(","name",37,1);(Separator,",","name",37,1);(Separator,".","name",11,1);
        (Grouping,")","punct:(",37,1);(Bang,"!","name",7,1);(Arithmetic,"*","keyword",4,1);
        (Comparison,">=","name",4,1);(Ampersand,"&","punct:=",2,1);(Range,"..","punct:[",2,1);
        (Grouping,"}","punct:;",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hpx "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Path_separator,"::","name",10,0);(Grouping,"(","name",25,0);(Grouping,")","name",25,0);
        (Separator,".","punct:)",17,0);(Grouping,"{","punct:)",3,0);(Assignment,"=","name",8,1);
        (Try,"?","punct:)",3,1);(Separator,";","punct:?",11,1);(Bang,"!","name",1,1);
        (Grouping,"[","punct:!",2,1);(Separator,",","punct:)",8,1);(Grouping,"]","punct:)",2,1);
        (Pipe,"|","punct:(",2,1);(Comparison,"==","name",1,1);(Grouping,"}","punct:;",3,1);
        (Ampersand,"&","punct:,",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Assignment,"=","name",3,0);(Path_separator,"::","name",3,0);(Grouping,"(","name",11,0);
        (Grouping,")","punct:(",11,0);(Separator,".","punct:)",7,0);(Separator,";","punct:)",4,0);
        (Ampersand,"&","punct:(",1,0);(Separator,",","punct:)",2,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",6,0);(Grouping,"(","name",11,0);
        (Grouping,")","punct:(",11,0);(Separator,";","punct:)",3,0);(Separator,".","name",8,0);
        (Separator,",","punct:)",7,0);(Pipe,"|","punct:(",2,0);(Ampersand,"&","punct:(",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Grouping,"(","name",2,0);(Separator,",","name",4,0);(Bang,"!","name",1,0);
        (Grouping,"[","punct:!",1,0);(Path_separator,"::","name",2,0);(Grouping,"{","name",1,0);
        (Grouping,"}","name",1,0);(Grouping,")","punct:,",2,0);(Grouping,"]","punct:)",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Grouping,"(","name",6,0);(Separator,",","name",6,0);(Separator,".","name",6,0);
        (Grouping,")","punct:(",6,0);(Path_separator,"::","name",2,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Grouping,"(","name",4,0);(Bang,"!","name",1,0);(Grouping,"[","punct:!",1,0);
        (Separator,".","name",4,0);(Grouping,")","punct:(",4,0);(Separator,",","punct:)",4,0);
        (Grouping,"]","punct:)",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Assignment,"=","name",1,0);(Grouping,"(","name",6,0);(Separator,",","literal",6,0);
        (Grouping,")","name",6,0);(Separator,".","punct:)",6,0);(Separator,";","keyword",3,0);
        (Bang,"!","name",3,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Bang,"!","name",1,0);(Grouping,"(","punct:!",3,0);(Path_separator,"::","name",1,0);
        (Grouping,")","name",3,0);(Separator,".","punct:)",1,0);(Separator,",","punct:)",1,0);
        (Separator,";","punct:)",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Grouping,"(","name",7,0);(Bang,"!","name",1,0);(Grouping,"[","punct:!",1,0);
        (Separator,".","literal",7,0);(Grouping,")","punct:(",7,0);(Separator,",","punct:)",8,0);
        (Grouping,"]","punct:,",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hpx "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Assignment,"=","name",6,0);(Separator,".","name",28,0);(Grouping,"(","name",35,0);
        (Grouping,")","punct:(",35,0);(Separator,";","punct:)",11,0);(Bang,"!","name",5,0);
        (Grouping,"[","punct:!",1,0);(Separator,",","punct:)",15,0);(Grouping,"]","punct:,",1,0);
        (Path_separator,"::","name",9,0);(Grouping,"{","keyword",2,0);(Grouping,"}","punct:;",2,1);
        (Ampersand,"&","punct:(",1,0) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hpx "exec/tests/suite/server_error_exit.rs" "command" 33 false
      [ (Assignment,"=","name",2,0);(Separator,".","name",18,0);(Grouping,"(","name",23,0);
        (Grouping,")","name",23,0);(Separator,";","punct:)",4,0);(Path_separator,"::","name",7,0);
        (Pipe,"|","punct:(",4,0);(Separator,",","name",5,0);(Grouping,"{","name",1,0);
        (Fat_arrow,"=>","name",2,1);(Grouping,"}","punct:,",1,0) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hpx "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Path_separator,"::","name",32,0);(Separator,";","name",25,0);(Bang,"!","name",11,0);
        (Grouping,"(","punct:!",60,0);(Grouping,")","punct:(",60,0);(Assignment,"=","name",13,0);
        (Separator,".","punct:)",36,0);(Ampersand,"&","punct:(",10,0);(Try,"?","punct:)",10,0);
        (Arithmetic,"*","literal",1,0);(Grouping,"{","punct:(",3,0);(Separator,":","literal",5,1);
        (Separator,",","punct:)",22,1);(Grouping,"}","punct:,",3,0);(Grouping,"[","punct:!",5,0);
        (Grouping,"]","punct:,",5,0);(Fat_arrow,"=>","punct:)",4,1);(Arithmetic,"+","name",2,0) ];

    (* exec/tests/suite/worktree.rs *)
    hpx "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Assignment,"=","name",1,0);(Path_separator,"::","name",2,0);(Grouping,"(","name",10,0);
        (Grouping,")","literal",10,0);(Separator,".","punct:)",7,0);(Grouping,"[","punct:(",1,0);
        (Separator,",","literal",6,0);(Grouping,"]","punct:,",1,0);(Try,"?","punct:)",1,0);
        (Separator,";","punct:?",2,0);(Bang,"!","name",1,0);(Ampersand,"&","punct:(",1,0) ];

    (* exec/tests/suite/worktree.rs *)
    hpx "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Bang,"!","name",1,0);(Grouping,"(","punct:!",13,0);(Separator,".","name",13,0);
        (Grouping,")","punct:(",13,0);(Separator,",","punct:)",3,0);(Path_separator,"::","name",6,0);
        (Ampersand,"&","punct:(",1,0);(Separator,";","punct:)",2,0);(Assignment,"=","name",1,0);
        (Try,"?","punct:)",2,0);(Angle,"<","punct:::",4,0);(Angle,">","name",2,0);
        (Angle,">>","name",1,0);(Pipe,"|","punct:(",4,0);(Grouping,"[","name",2,0);
        (Grouping,"]","literal",2,0);(Comparison,"==","punct:]",1,0) ];
  ]


let all_entries =
  List.concat_map (fun c -> c.px_entries)
    live_helper_punctuation_cases

let distinct xs =
  List.length (List.sort_uniq compare xs)

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _, _) -> k = kind)
           c.px_entries)
       live_helper_punctuation_cases)

let kind_occurrences kind =
  List.fold_left
    (fun acc (k, _, _, n, _) ->
      if k = kind then acc + n else acc)
    0 all_entries

let depth_count depth =
  List.length
    (List.filter (fun (_, _, _, _, d) -> d = depth)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.px_async = async_ then
        acc + List.length c.px_entries
      else acc)
    0 live_helper_punctuation_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.px_async = async_ && c.px_entries <> [])
       live_helper_punctuation_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.px_file = domain)
       live_helper_punctuation_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.px_file = domain then
        acc + List.length c.px_entries
      else acc)
    0 live_helper_punctuation_cases

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.px_file = domain
         && c.px_entries <> [])
       live_helper_punctuation_cases)

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      if c.px_name = name then
        acc + List.length c.px_entries
      else acc)
    0 live_helper_punctuation_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.px_entries))
    0 live_helper_punctuation_cases

let cases_with_kind_count n =
  List.length
    (List.filter
       (fun c ->
         distinct
           (List.map (fun (k, _, _, _, _) -> k)
              c.px_entries)
         = n)
       live_helper_punctuation_cases)

let subject_cases subject =
  List.length
    (List.filter
       (fun c ->
         List.exists
           (fun (_, s, _, _, _) -> s = subject)
           c.px_entries)
       live_helper_punctuation_cases)

let subject_occurrences subject =
  List.fold_left
    (fun acc (_, s, _, n, _) ->
      if s = subject then acc + n else acc)
    0 all_entries

let live_helper_punctuation_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-77 identifier rows",
      List.length live_helper_punctuation_cases = 141
      && List.length
           (List.filter (fun c -> c.px_async)
              live_helper_punctuation_cases)
         = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_identifier_surface
             in
             c.px_file = d.hi_file
             && c.px_name = d.hi_name
             && c.px_line = d.hi_line
             && c.px_async = d.hi_async)
           live_helper_punctuation_cases
           Codex_cli_live_test_helper_identifier_surface
           .live_helper_identifier_cases );
    ( "1585 entries in all 141 helpers, 32 distinct \
       spellings, 18763 occurrences",
      List.length all_entries = 1585
      && List.length
           (List.filter (fun c -> c.px_entries <> [])
              live_helper_punctuation_cases)
         = 141
      && distinct
           (List.map (fun (_, s, _, _, _) -> s)
              all_entries)
         = 32
      && List.fold_left
           (fun acc (_, _, _, n, _) -> acc + n)
           0 all_entries
         = 18763 );
    ( "async 743 in 55 of 55, sync 842 in 86 of 86",
      entries_of_async true = 743
      && cases_with_entries_of_async true = 55
      && entries_of_async false = 842
      && cases_with_entries_of_async false = 86 );
    ( "domains integration 1063/95 exec 355/32 doctor \
       59/5 support 108/9",
      domain_entries Integration_helper = 1063
      && domain_cases_with_entries Integration_helper
         = 95
      && domain_entries Exec_helper = 355
      && domain_cases_with_entries Exec_helper = 32
      && domain_entries Doctor_helper = 59
      && domain_cases_with_entries Doctor_helper = 5
      && domain_entries Support_helper = 108
      && domain_cases_with_entries Support_helper = 9
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, all carry entries, max \
       27 then 25 scenario helpers",
      distinct
        (List.map (fun c -> c.px_file)
           live_helper_punctuation_cases)
      = 39
      && distinct
           (List.map (fun c -> c.px_file)
              (List.filter (fun c -> c.px_entries <> [])
                 live_helper_punctuation_cases))
         = 39
      && max_entries = 27
      && entries_of_helper "daemon_startup" = 27
      && entries_of_helper "worktree_start_and_fork"
         = 25 );
    ( "every form class and carrier count",
      kind_count Grouping = 530
      && kind_count Separator = 417
      && kind_count Path_separator = 125
      && kind_count Assignment = 114
      && kind_count Try = 100
      && kind_count Bang = 78
      && kind_count Ampersand = 76
      && kind_count Pipe = 27
      && kind_count Angle = 38
      && kind_count Comparison = 26
      && kind_count Logic = 24
      && kind_count Fat_arrow = 12
      && kind_count Arithmetic = 12
      && kind_count Range = 5
      && kind_count At_sign = 1
      && kind_cases Grouping = 141
      && kind_cases Separator = 141
      && kind_cases Path_separator = 125
      && kind_cases Assignment = 114
      && kind_cases Try = 100
      && kind_cases Bang = 78
      && kind_cases Ampersand = 76
      && kind_cases Pipe = 27
      && kind_cases Angle = 17
      && kind_cases Comparison = 21
      && kind_cases Logic = 19
      && kind_cases Fat_arrow = 12
      && kind_cases Arithmetic = 11
      && kind_cases Range = 5
      && kind_cases At_sign = 1 );
    ( "occurrence sums 18763 by class",
      kind_occurrences Grouping = 9098
      && kind_occurrences Separator = 5711
      && kind_occurrences Path_separator = 1206
      && kind_occurrences Assignment = 625
      && kind_occurrences Try = 580
      && kind_occurrences Bang = 450
      && kind_occurrences Ampersand = 387
      && kind_occurrences Pipe = 251
      && kind_occurrences Angle = 123
      && kind_occurrences Comparison = 146
      && kind_occurrences Logic = 87
      && kind_occurrences Fat_arrow = 54
      && kind_occurrences Arithmetic = 38
      && kind_occurrences Range = 6
      && kind_occurrences At_sign = 1 );
    ( "widest spellings paren in 140, dot 2533, colon \
       split single 33 against path 125",
      subject_cases "(" = 140
      && subject_cases ")" = 140
      && subject_cases "." = 132
      && subject_cases "," = 127
      && subject_cases ";" = 125
      && subject_cases ":" = 33
      && subject_cases "::" = 125
      && subject_occurrences "(" = 3787
      && subject_occurrences "." = 2533
      && subject_occurrences ":" = 302
      && subject_occurrences "::" = 1206
      && subject_occurrences ">>" = 12
      && subject_cases ">>" = 5 );
    ( "absent spellings slash percent caret tilde dollar \
       hash arrow compound-assign shifts",
      List.for_all
        (fun absent -> subject_cases absent = 0)
        [
          "/"; "%"; "^"; "~"; "$"; "#"; "->"; "+=";
          "-="; "*="; "/="; "%="; "&="; "|="; "^=";
          "<<"; "<<="; ">>="; "..."; "'";
        ] );
    ( "reuse hapax 440, at least 100 in 26 entries",
      List.length
        (List.filter
           (fun (_, _, _, n, _) -> n = 1)
           all_entries)
      = 440
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n >= 100)
              all_entries)
         = 26 );
    ( "kinds per helper distribution",
      cases_with_kind_count 2 = 3
      && cases_with_kind_count 3 = 10
      && cases_with_kind_count 4 = 17
      && cases_with_kind_count 5 = 30
      && cases_with_kind_count 6 = 19
      && cases_with_kind_count 7 = 27
      && cases_with_kind_count 8 = 10
      && cases_with_kind_count 9 = 11
      && cases_with_kind_count 10 = 9
      && cases_with_kind_count 11 = 1
      && cases_with_kind_count 12 = 2
      && cases_with_kind_count 13 = 1
      && cases_with_kind_count 14 = 1 );
    ( "first-seat depths 1328/189/51/12/4/1",
      depth_count 0 = 1328 && depth_count 1 = 189
      && depth_count 2 = 51 && depth_count 3 = 12
      && depth_count 4 = 4 && depth_count 8 = 1 );
  ]

