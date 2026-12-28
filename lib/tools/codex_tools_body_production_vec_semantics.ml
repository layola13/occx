(* Completeness deepening round 85 (2026-12-26, tools
   line): body-level production-file [vec!] macro
   invocations -- the first [vec!] partition, 164
   occurrences in this module (remaining crates share; see
   codex_body_production_vec_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  Each occurrence is a record
   of source, line, end_line, element_count, form
   ([empty] / [list] / [repeat]), context, reference
   and invocation text verbatim with whitespace
   outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in
   source order.  Elements evaluate left to right
   exactly as written and the vector holds exactly
   those values in that order: a fallible element
   propagates before any later element runs, the
   repeat form clones its value the written number
   of times, and the empty form is an empty vector,
   never a defaulted command, scope, approval key or
   patch hunk.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat / move semantics to
   reuse; registered only, no replacement.  *)

open Codex_body_production_vec_semantics

let bodied_occurrences = 164

let all_occurrences : production_vec list =
  [
    { source = "code-mode-runtime/src/runtime/mod.rs"; line = 591;
      end_line = 593;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![OutputItem::InputText { text: \"done\".to_strin\
      g() }]" };
    { source = "code-mode-runtime/src/ui/engine.rs"; line = 97;
      end_line = 97;
      element_count = 1;
      form = "list";
      context = "closure-body";
      reference = false;
      text = "vec![RuntimeMessage::Initialized]" };
    { source = "code-mode-runtime/src/ui/failures.rs"; line = 82;
      end_line = 82;
      element_count = 1;
      form = "repeat";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![0; full_len.min(MAX_SCRIPT_ERROR_BYTES)]" };
    { source = "code-mode-runtime/src/ui/workers.rs"; line = 103;
      end_line = 103;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![close_packet(packet.instance)]" };
    { source = "apply-patch/src/invocation.rs"; line = 537;
      end_line = 540;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), c\
      ontents: \"hi\\n\".to_string(), }]" };
    { source = "apply-patch/src/invocation.rs"; line = 587;
      end_line = 587;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![patch]" };
    { source = "apply-patch/src/invocation.rs"; line = 650;
      end_line = 653;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), c\
      ontents: \"hi\\n\".to_string() }]" };
    { source = "apply-patch/src/invocation.rs"; line = 678;
      end_line = 681;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), c\
      ontents: \"hi\\n\".to_string() }]" };
    { source = "apply-patch/src/invocation.rs"; line = 721;
      end_line = 724;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), c\
      ontents: \"hi\\n\".to_string() }]" };
    { source = "apply-patch/src/invocation.rs"; line = 858;
      end_line = 867;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"apply_patch\".to_string(), r#\"*** Begin Pat\
      ch\n*** Update File: source.txt\n@@\n-session direct\
      ory content\n+updated session directory content\n***\
       End Patch\"# .to_string(), ]" };
    { source = "apply-patch/src/invocation.rs"; line = 982;
      end_line = 985;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"apply_patch\".to_string(), \"*** Begin Patch\
      \\n*** Add File: binary.dat\\n+text\\n*** End Patch\
      \".to_string(), ]" };
    { source = "apply-patch/src/invocation.rs"; line = 987;
      end_line = 990;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"apply_patch\".to_string(), \"*** Begin Patch\
      \\n*** Update File: source.txt\\n*** Move to: binary\
      .dat\\n@@\\n-before\\n+after\\n*** End Patch\".to_st\
      ring(), ]" };
    { source = "apply-patch/src/invocation.rs"; line = 1017;
      end_line = 1020;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"apply_patch\".to_string(), \"*** Begin Patch\
      \\n*** Delete File: link.txt\\n*** End Patch\".to_st\
      ring(), ]" };
    { source = "apply-patch/src/lib.rs"; line = 1112;
      end_line = 1118;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AppliedPatchChange { path: PathUri::from_host_n\
      ative_path(&dest).expect(\"absolute destination path\
      \"), change: AppliedPatchFileChange::Add { content: \
      \"line2\\n\".to_string(), overwritten_content: None,\
       }, }]" };
    { source = "apply-patch/src/parser.rs"; line = 299;
      end_line = 302;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"foo\"), content\
      s: \"hi\\n\".to_string() }]" };
    { source = "apply-patch/src/parser.rs"; line = 343;
      end_line = 362;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ AddFile { path: PathBuf::from(\"path/add.py\")\
      , contents: \"abc\\ndef\\n\".to_string() }, DeleteFi\
      le { path: PathBuf::from(\"path/delete.py\") }, Upda\
      teFile { path: PathBuf::from(\"path/update.py\"), mo\
      ve_path: Some(PathBuf::from(\"path/update2.py\")), c\
      hunks: vec![UpdateFileChunk { change_context: Some(\
      \"def f():\".to_string()), old_lines: vec![\"    pas\
      s\".to_string()], new_lines: vec![\"    return 123\"\
      .to_string()], context_line_indices: vec![], is_end_\
      of_file: false }] } ]" };
    { source = "apply-patch/src/parser.rs"; line = 354;
      end_line = 360;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: Some(\"def f(\
      ):\".to_string()), old_lines: vec![\"    pass\".to_s\
      tring()], new_lines: vec![\"    return 123\".to_stri\
      ng()], context_line_indices: vec![], is_end_of_file:\
       false }]" };
    { source = "apply-patch/src/parser.rs"; line = 356;
      end_line = 356;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"    pass\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 357;
      end_line = 357;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"    return 123\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 358;
      end_line = 358;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/parser.rs"; line = 378;
      end_line = 394;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ UpdateFile { path: PathBuf::from(\"file.py\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![], new_lines: vec\
      ![\"line\".to_string()], context_line_indices: vec![\
      ], is_end_of_file: false }], }, AddFile { path: Path\
      Buf::from(\"other.py\"), contents: \"content\\n\".to\
      _string() } ]" };
    { source = "apply-patch/src/parser.rs"; line = 382;
      end_line = 388;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![], new_lines: vec![\"line\".to_string()], c\
      ontext_line_indices: vec![], is_end_of_file: false }\
      ]" };
    { source = "apply-patch/src/parser.rs"; line = 384;
      end_line = 384;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/parser.rs"; line = 385;
      end_line = 385;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"line\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 386;
      end_line = 386;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/parser.rs"; line = 410;
      end_line = 420;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file2.py\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"import foo\".to\
      _string()], new_lines: vec![\"import foo\".to_string\
      (), \"bar\".to_string()], context_line_indices: vec!\
      [(0, 0)], is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/parser.rs"; line = 413;
      end_line = 419;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"import foo\".to_string()], new_lines: vec\
      ![\"import foo\".to_string(), \"bar\".to_string()], \
      context_line_indices: vec![(0, 0)], is_end_of_file: \
      false, }]" };
    { source = "apply-patch/src/parser.rs"; line = 415;
      end_line = 415;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"import foo\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 416;
      end_line = 416;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"import foo\".to_string(), \"bar\".to_string()\
      ]" };
    { source = "apply-patch/src/parser.rs"; line = 417;
      end_line = 417;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![(0, 0)]" };
    { source = "apply-patch/src/parser.rs"; line = 431;
      end_line = 441;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: Vec::new(), new_lines:\
       vec![\"quux\".to_string()], context_line_indices: v\
      ec![], is_end_of_file: true, }], }]" };
    { source = "apply-patch/src/parser.rs"; line = 434;
      end_line = 440;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: Vec::new(), new_lines: vec![\"quux\".to_string()\
      ], context_line_indices: vec![], is_end_of_file: tru\
      e, }]" };
    { source = "apply-patch/src/parser.rs"; line = 437;
      end_line = 437;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"quux\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 438;
      end_line = 438;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/parser.rs"; line = 471;
      end_line = 490;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ AddFile { path: PathBuf::from(\"relative-add.p\
      y\"), contents: \"content\\n\".to_string() }, Delete\
      File { path: absolute_delete.to_path_buf() }, Update\
      File { path: absolute_update.to_path_buf(), move_pat\
      h: None, chunks: vec![UpdateFileChunk { change_conte\
      xt: None, old_lines: vec![\"old\".to_string()], new_\
      lines: vec![\"new\".to_string()], context_line_indic\
      es: vec![], is_end_of_file: false }] }, ]" };
    { source = "apply-patch/src/parser.rs"; line = 482;
      end_line = 488;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"old\".to_string()], new_lines: vec![\"new\
      \".to_string()], context_line_indices: vec![], is_en\
      d_of_file: false }]" };
    { source = "apply-patch/src/parser.rs"; line = 484;
      end_line = 484;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 485;
      end_line = 485;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 486;
      end_line = 486;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/parser.rs"; line = 558;
      end_line = 568;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file2.py\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"import foo\".to\
      _string()], new_lines: vec![\"import foo\".to_string\
      (), \"bar\".to_string()], context_line_indices: vec!\
      [(0, 0)], is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/parser.rs"; line = 561;
      end_line = 567;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"import foo\".to_string()], new_lines: vec\
      ![\"import foo\".to_string(), \"bar\".to_string()], \
      context_line_indices: vec![(0, 0)], is_end_of_file: \
      false, }]" };
    { source = "apply-patch/src/parser.rs"; line = 563;
      end_line = 563;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"import foo\".to_string()]" };
    { source = "apply-patch/src/parser.rs"; line = 564;
      end_line = 564;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"import foo\".to_string(), \"bar\".to_string()\
      ]" };
    { source = "apply-patch/src/parser.rs"; line = 565;
      end_line = 565;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![(0, 0)]" };
    { source = "apply-patch/src/parser.rs"; line = 650;
      end_line = 653;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"hello.txt\"), c\
      ontents: \"hello\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 394;
      end_line = 397;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"src/hello.txt\"\
      ), contents: \"hello\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 401;
      end_line = 404;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"src/hello.txt\"\
      ), contents: \"hello\\nworld\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 412;
      end_line = 422;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"src/old.rs\"\
      ), move_path: Some(PathBuf::from(\"src/new.rs\")), c\
      hunks: vec![UpdateFileChunk { change_context: None, \
      old_lines: vec![\"old\".to_string()], new_lines: vec\
      ![\"new\".to_string()], context_line_indices: vec![]\
      , is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 415;
      end_line = 421;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"old\".to_string()], new_lines: vec![\"new\
      \".to_string()], context_line_indices: vec![], is_en\
      d_of_file: false, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 417;
      end_line = 417;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 418;
      end_line = 418;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 419;
      end_line = 419;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 432;
      end_line = 434;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![DeleteFile { path: PathBuf::from(\"gone.txt\"),\
       }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 442;
      end_line = 450;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ AddFile { path: PathBuf::from(\"src/one.txt\")\
      , contents: \"one\\n\".to_string(), }, DeleteFile { \
      path: PathBuf::from(\"src/two.txt\"), }, ]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 467;
      end_line = 470;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"src/hello.txt\"\
      ), contents: \"hello\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 556;
      end_line = 556;
      element_count = 7;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![1, 2, 3, 4, 5, 6, 7]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 572;
      end_line = 580;
      element_count = 7;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"add\", \"update\", \"delete\", \"move-update\
      \", \"add\", \"update\", \"delete\" ]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 602;
      end_line = 621;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"a.txt\"), mo\
      ve_path: None, chunks: vec![ UpdateFileChunk { chang\
      e_context: None, old_lines: vec![\"old a\".to_string\
      (), \"*** Update File: b.txt\".to_string()], new_lin\
      es: vec![\"new a\".to_string(), \"*** Update File: b\
      .txt\".to_string()], context_line_indices: vec![(1, \
      1)], is_end_of_file: false, }, UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"old b\".to_stri\
      ng()], new_lines: vec![\"new b\".to_string()], conte\
      xt_line_indices: vec![], is_end_of_file: false, }, ]\
      , }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 605;
      end_line = 620;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ UpdateFileChunk { change_context: None, old_li\
      nes: vec![\"old a\".to_string(), \"*** Update File: \
      b.txt\".to_string()], new_lines: vec![\"new a\".to_s\
      tring(), \"*** Update File: b.txt\".to_string()], co\
      ntext_line_indices: vec![(1, 1)], is_end_of_file: fa\
      lse, }, UpdateFileChunk { change_context: None, old_\
      lines: vec![\"old b\".to_string()], new_lines: vec![\
      \"new b\".to_string()], context_line_indices: vec![]\
      , is_end_of_file: false, }, ]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 608;
      end_line = 608;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old a\".to_string(), \"*** Update File: b.txt\
      \".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 609;
      end_line = 609;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new a\".to_string(), \"*** Update File: b.txt\
      \".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 610;
      end_line = 610;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![(1, 1)]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 615;
      end_line = 615;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old b\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 616;
      end_line = 616;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new b\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 617;
      end_line = 617;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 640;
      end_line = 660;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![ \"context before\
      \".to_string(), String::new(), \"context after\".to_\
      string(), ], new_lines: vec![ \"context before\".to_\
      string(), String::new(), \"context after\".to_string\
      (), ], context_line_indices: vec![(0, 0), (1, 1), (2\
      , 2)], is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 643;
      end_line = 659;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![ \"context before\".to_string(), String::ne\
      w(), \"context after\".to_string(), ], new_lines: ve\
      c![ \"context before\".to_string(), String::new(), \
      \"context after\".to_string(), ], context_line_indic\
      es: vec![(0, 0), (1, 1), (2, 2)], is_end_of_file: fa\
      lse, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 647;
      end_line = 651;
      element_count = 3;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ \"context before\".to_string(), String::new(),\
       \"context after\".to_string(), ]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 652;
      end_line = 656;
      element_count = 3;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ \"context before\".to_string(), String::new(),\
       \"context after\".to_string(), ]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 657;
      end_line = 657;
      element_count = 3;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![(0, 0), (1, 1), (2, 2)]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 671;
      end_line = 681;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: Vec::new(), new_lines:\
       vec![\"quux\".to_string()], context_line_indices: v\
      ec![], is_end_of_file: true, }], }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 674;
      end_line = 680;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: Vec::new(), new_lines: vec![\"quux\".to_string()\
      ], context_line_indices: vec![], is_end_of_file: tru\
      e, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 677;
      end_line = 677;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"quux\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 678;
      end_line = 678;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 690;
      end_line = 700;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"old\".to_string\
      ()], new_lines: vec![\"new\".to_string()], context_l\
      ine_indices: vec![], is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 693;
      end_line = 699;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"old\".to_string()], new_lines: vec![\"new\
      \".to_string()], context_line_indices: vec![], is_en\
      d_of_file: false, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 695;
      end_line = 695;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 696;
      end_line = 696;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 697;
      end_line = 697;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 706;
      end_line = 716;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"old\\r\".to_str\
      ing()], new_lines: vec![\"new\".to_string()], contex\
      t_line_indices: vec![], is_end_of_file: false, }], }\
      ]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 709;
      end_line = 715;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"old\\r\".to_string()], new_lines: vec![\"\
      new\".to_string()], context_line_indices: vec![], is\
      _end_of_file: false, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 711;
      end_line = 711;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old\\r\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 712;
      end_line = 712;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 713;
      end_line = 713;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 725;
      end_line = 728;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"file.txt\"), co\
      ntents: \"hello\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 732;
      end_line = 735;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"file.txt\"), co\
      ntents: \"hello\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 743;
      end_line = 753;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"old\".to_string\
      ()], new_lines: vec![\"new\".to_string()], context_l\
      ine_indices: vec![], is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 746;
      end_line = 752;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"old\".to_string()], new_lines: vec![\"new\
      \".to_string()], context_line_indices: vec![], is_en\
      d_of_file: false, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 748;
      end_line = 748;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 749;
      end_line = 749;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 750;
      end_line = 750;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 757;
      end_line = 767;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UpdateFile { path: PathBuf::from(\"file.txt\"),\
       move_path: None, chunks: vec![UpdateFileChunk { cha\
      nge_context: None, old_lines: vec![\"old\".to_string\
      ()], new_lines: vec![\"new\".to_string()], context_l\
      ine_indices: vec![], is_end_of_file: false, }], }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 760;
      end_line = 766;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![UpdateFileChunk { change_context: None, old_lin\
      es: vec![\"old\".to_string()], new_lines: vec![\"new\
      \".to_string()], context_line_indices: vec![], is_en\
      d_of_file: false, }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 762;
      end_line = 762;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"old\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 763;
      end_line = 763;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"new\".to_string()]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 764;
      end_line = 764;
      element_count = 0;
      form = "empty";
      context = "field";
      reference = false;
      text = "vec![]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 776;
      end_line = 779;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"file.txt\"), co\
      ntents: \"hello\\n\".to_string(), }]" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 806;
      end_line = 809;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![AddFile { path: PathBuf::from(\"file.txt\"), co\
      ntents: \"hello\\n\".to_string(), }]" };
    { source = "execpolicy/src/amend.rs"; line = 118;
      end_line = 122;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ format!(\"host={host}\"), format!(\"protocol={\
      protocol}\"), format!(\"decision={decision}\"), ]" };
    { source = "tools/src/code_mode.rs"; line = 206;
      end_line = 218;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![CodeModeToolDefinition { tool_name: ToolName::p\
      lain(name.clone()), name, description: tool.descript\
      ion.clone(), kind: CodeModeToolKind::Function, signa\
      ture: None, input_schema: schema_options.input_schem\
      a(&tool.parameters), input_schema_max_bytes: Some(ef\
      fective_input_schema_max_bytes( tool.parameters.mcp_\
      input_schema_max_bytes, schema_options.input_schema_\
      max_bytes, )), output_schema: tool.output_schema.as_\
      ref().map(ToolOutputSchema::to_value), }]" };
    { source = "tools/src/code_mode.rs"; line = 222;
      end_line = 231;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![CodeModeToolDefinition { tool_name: ToolName::p\
      lain(name.clone()), name, description: tool.descript\
      ion.clone(), kind: CodeModeToolKind::Freeform, input\
      _schema: None, signature: None, input_schema_max_byt\
      es: None, output_schema: None, }]" };
    { source = "tools/src/code_mode.rs"; line = 270;
      end_line = 298;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![CodeModeToolDefinition { tool_name: ToolName::p\
      lain(name.clone()), name, description: codex_code_mo\
      de::TOOL_SEARCH_GUIDANCE.to_string(), kind: CodeMode\
      ToolKind::Function, signature: None, input_schema: s\
      chema_options.input_schema(parameters), input_schema\
      _max_bytes: Some(effective_input_schema_max_bytes( p\
      arameters.mcp_input_schema_max_bytes, schema_options\
      .input_schema_max_bytes, )), output_schema: Some(ser\
      de_json::json!({ \"type\": \"object\", \"properties\
      \": { \"tools\": { \"type\": \"array\", \"items\": {\
       \"type\": \"object\", \"properties\": { \"name\": {\
       \"type\": \"string\" }, \"description\": { \"type\"\
      : \"string\" } }, \"required\": [\"name\", \"descrip\
      tion\"] } } }, \"required\": [\"tools\"] })), }]" };
    { source = "tools/src/goal_spec.rs"; line = 21;
      end_line = 21;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "tools/src/goal_spec.rs"; line = 65;
      end_line = 65;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"objective\".to_string()]" };
    { source = "tools/src/goal_spec.rs"; line = 76;
      end_line = 76;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![json!(\"complete\"), json!(\"blocked\"), json!(\
      \"paused\")]" };
    { source = "tools/src/goal_spec.rs"; line = 101;
      end_line = 101;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"status\".to_string()]" };
    { source = "tools/src/json_schema.rs"; line = 209;
      end_line = 209;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![const_value]" };
    { source = "tools/src/response_history.rs"; line = 90;
      end_line = 100;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![if role == \"assistant\" { ContentItem::OutputT\
      ext { annotations: None, logprobs: None, text: text.\
      to_string(), } } else { ContentItem::InputText { tex\
      t: text.to_string(), } }]" };
    { source = "tools/src/response_history.rs"; line = 108;
      end_line = 116;
      element_count = 7;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ message(\"system\", \"system\"), message(\"use\
      r\", \"old user\"), message(\"assistant\", \"old ass\
      istant\"), message(\"user\", \"previous user\"), mes\
      sage(\"assistant\", \"previous assistant\"), message\
      (\"user\", \"current user\"), message(\"assistant\",\
       \"later assistant\"), ]" };
    { source = "tools/src/response_history.rs"; line = 122;
      end_line = 126;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ message(\"user\", \"previous user\"), message(\
      \"assistant\", \"previous assistant\"), message(\"us\
      er\", \"current user\"), ]" };
    { source = "tools/src/response_history.rs"; line = 133;
      end_line = 138;
      element_count = 4;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ message(\"user\", \"previous user\"), message(\
      \"assistant\", &long_assistant), message(\"assistant\
      \", \"after budget\"), message(\"user\", \"current u\
      ser\"), ]" };
    { source = "tools/src/response_history.rs"; line = 144;
      end_line = 151;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ message(\"user\", \"previous user\"), message(\
       \"assistant\", &truncate_text(&long_assistant, Trun\
      cationPolicy::Tokens(2)), ), message(\"user\", \"cur\
      rent user\"), ]" };
    { source = "tools/src/tool_search.rs"; line = 103;
      end_line = 103;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "tools/src/tool_search.rs"; line = 108;
      end_line = 108;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Custom(tool)]" };
    { source = "code-mode-protocol/src/description.rs"; line = 1060;
      end_line = 1064;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"Namespace instructions: mcp__sample\", \"Too\
      l: tools.mcp__sample__alpha_tool\", \"Tool: tools.mc\
      p__sample__beta\", ]" };
    { source = "code-mode-protocol/src/description.rs"; line = 1105;
      end_line = 1105;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![&definitions.entries[0]]" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 374;
      end_line = 374;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![referenced_type, sibling_type]" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 577;
      end_line = 583;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ TypeExpression::atom(\"{ [key: string]: unknow\
      n }\"), TypeExpression::intersection(vec![ TypeExpre\
      ssion::atom(\"object\"), TypeExpression::atom(\"{ [S\
      ymbol.iterator]?: never }\"), ]), ]" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 579;
      end_line = 582;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ TypeExpression::atom(\"object\"), TypeExpressi\
      on::atom(\"{ [Symbol.iterator]?: never }\"), ]" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 589;
      end_line = 589;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![properties, open_object]" };
    { source = "git-utils/src/apply.rs"; line = 56;
      end_line = 56;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![\"apply\".into(), \"--3way\".into()]" };
    { source = "git-utils/src/apply.rs"; line = 78;
      end_line = 78;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![\"apply\".to_string(), \"--check\".to_string()]" };
    { source = "git-utils/src/apply.rs"; line = 644;
      end_line = 644;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"hello world.txt\".to_string()]" };
    { source = "git-utils/src/apply.rs"; line = 651;
      end_line = 651;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"ok.txt\".to_string()]" };
    { source = "git-utils/src/apply.rs"; line = 658;
      end_line = 658;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"hello\\tworld.txt\".to_string()]" };
    { source = "git-utils/src/apply.rs"; line = 667;
      end_line = 667;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"hello\\tworld.txt\".to_string()]" };
    { source = "git-utils/src/baseline.rs"; line = 729;
      end_line = 732;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![GitBaselineChange { status: GitBaselineChangeSt\
      atus::Added, path: \"MEMORY.md\".to_string(), }]" };
    { source = "git-utils/src/baseline.rs"; line = 756;
      end_line = 759;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![GitBaselineChange { status: GitBaselineChangeSt\
      atus::Added, path: \"memory_summary.md\".to_string()\
      , }]" };
    { source = "git-utils/src/baseline.rs"; line = 780;
      end_line = 783;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![GitBaselineChange { status: GitBaselineChangeSt\
      atus::Added, path: \"MEMORY.md\".to_string(), }]" };
    { source = "git-utils/src/baseline.rs"; line = 850;
      end_line = 863;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ GitBaselineChange { status: GitBaselineChangeS\
      tatus::Modified, path: \"MEMORY.md\".to_string(), },\
       GitBaselineChange { status: GitBaselineChangeStatus\
      ::Added, path: \"memory_summary.md\".to_string(), },\
       GitBaselineChange { status: GitBaselineChangeStatus\
      ::Deleted, path: \"rollout_summaries/deleted.md\".to\
      _string(), }, ]" };
    { source = "git-utils/src/baseline.rs"; line = 946;
      end_line = 949;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![GitBaselineChange { status: GitBaselineChangeSt\
      atus::Modified, path: \"MEMORY.md\".to_string(), }]" };
    { source = "git-utils/src/branch.rs"; line = 39;
      end_line = 43;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"merge-base\"), OsString::from\
      (head), OsString::from(preferred_ref), ]" };
    { source = "git-utils/src/branch.rs"; line = 53;
      end_line = 57;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"rev-parse\"), OsString::from(\
      \"--verify\"), OsString::from(branch), ]" };
    { source = "git-utils/src/branch.rs"; line = 74;
      end_line = 79;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"rev-parse\"), OsString::from(\
      \"--abbrev-ref\"), OsString::from(\"--symbolic-full-\
      name\"), OsString::from(format!(\"{branch}@{{upstrea\
      m}}\")), ]" };
    { source = "git-utils/src/branch.rs"; line = 95;
      end_line = 100;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"rev-list\"), OsString::from(\
      \"--left-right\"), OsString::from(\"--count\"), OsSt\
      ring::from(format!(\"{branch}...{upstream}\")), ]" };
    { source = "git-utils/src/info.rs"; line = 291;
      end_line = 291;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![\"log\".to_string()]" };
    { source = "git-utils/src/info.rs"; line = 729;
      end_line = 739;
      element_count = 8;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"diff\", \"--no-textconv\", \"--no-ext-diff\"\
      , \"--binary\", \"--no-index\", \"--\", null_device,\
       &file_owned, ]" };
    { source = "git-utils/src/info.rs"; line = 999;
      end_line = 1002;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ (\"GIT_CONFIG_GLOBAL\", \"/dev/null\"), (\"GIT\
      _CONFIG_NOSYSTEM\", \"1\"), ]" };
    { source = "git-utils/src/info.rs"; line = 1030;
      end_line = 1030;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"main\".to_string(), \"feature/local\".to_stri\
      ng()]" };
    { source = "git-utils/src/info.rs"; line = 1076;
      end_line = 1081;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"config --null --get core.fsmonitor\".to_stri\
      ng(), \"config --null --type=bool --fixed-value --ge\
      t core.fsmonitor /tmp/fsmonitor-helper\" .to_string(\
      ), format!(\"-c {disabled_hooks} -c core.fsmonitor=f\
      alse status --porcelain\"), ]" };
    { source = "git-utils/src/info.rs"; line = 1160;
      end_line = 1164;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"config --null --get core.fsmonitor\".to_stri\
      ng(), \"version --build-options\".to_string(), forma\
      t!(\"-c {disabled_hooks} -c core.fsmonitor=true stat\
      us --porcelain\"), ]" };
    { source = "git-utils/src/operations.rs"; line = 30;
      end_line = 30;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![(\"GIT_CONFIG_COUNT\".to_owned(), overrides.len\
      ().to_string())]" };
    { source = "git-utils/src/operations.rs"; line = 41;
      end_line = 44;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"rev-parse\"), OsString::from(\
      \"--is-inside-work-tree\"), ]" };
    { source = "git-utils/src/operations.rs"; line = 63;
      end_line = 67;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"rev-parse\"), OsString::from(\
      \"--verify\"), OsString::from(\"HEAD\"), ]" };
    { source = "git-utils/src/operations.rs"; line = 79;
      end_line = 82;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ OsString::from(\"rev-parse\"), OsString::from(\
      \"--show-toplevel\"), ]" };
    { source = "git-utils/src/trust.rs"; line = 111;
      end_line = 111;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\".git\".to_string()]" };
    { source = "git-utils/src/trust.rs"; line = 122;
      end_line = 122;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\".git\".to_string()]" };
    { source = "git-utils/src/worktree.rs"; line = 96;
      end_line = 96;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![cwd.to_path_buf()]" };
    { source = "ext/goal/src/runtime.rs"; line = 547;
      end_line = 547;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![item]" };
    { source = "file-search/src/lib.rs"; line = 288;
      end_line = 288;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![search_directory.to_path_buf()]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1436;
      end_line = 1436;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![0, 255, 10]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1448;
      end_line = 1448;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![1, 255, 10]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1448;
      end_line = 1448;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![0, 255, 10]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1463;
      end_line = 1463;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"true\".to_string()]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1475;
      end_line = 1475;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![43123, 48081]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1477;
      end_line = 1477;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"/tmp/allowed.sock\".to_string()]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1596;
      end_line = 1596;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"true\".to_string()]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1608;
      end_line = 1608;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![43123]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1880;
      end_line = 1880;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![expected.clone()]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 1919;
      end_line = 1940;
      element_count = 3;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ FileSystemSandboxEntry { path: FileSystemPath:\
      :Path { path: cwd.clone() }, access: FileSystemAcces\
      sMode::Read, missing_path_behavior: None, }, FileSys\
      temSandboxEntry::skip_missing_path( FileSystemPath::\
      Path { path: PathUri::from_host_native_path(native_c\
      wd.join(\".git\")) .expect(\"absolute path\"), }, Fi\
      leSystemAccessMode::Read, ), FileSystemSandboxEntry:\
      :skip_missing_path( FileSystemPath::Special { value:\
       FileSystemSpecialPath::ProjectRoots { subpath: Some\
      (\".codex\".into()), }, }, FileSystemAccessMode::Rea\
      d, ), ]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 2061;
      end_line = 2061;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![workspace]" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 2171;
      end_line = 2175;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FileSystemSandboxEntry { path: FileSystemPath::\
      Path { path: cwd.clone() }, access: FileSystemAccess\
      Mode::Read, missing_path_behavior: None, }]" };
    { source = "file-system/src/lib.rs"; line = 390;
      end_line = 390;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![cwd.clone()]" };
    { source = "file-watcher/src/lib.rs"; line = 359;
      end_line = 359;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![WatchPath { path, recursive }]" };
  ]
