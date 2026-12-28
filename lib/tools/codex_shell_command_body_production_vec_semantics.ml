(* Completeness deepening round 85 (2026-12-26, tools
   line): body-level production-file [vec!] macro
   invocations -- the first [vec!] partition, 171
   occurrences in this module (shell-command share; see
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

let bodied_occurrences = 171

let all_occurrences : production_vec list =
  [
    { source = "shell-command/src/bash.rs"; line = 56;
      end_line = 56;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![root]" };
    { source = "shell-command/src/bash.rs"; line = 142;
      end_line = 142;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![root]" };
    { source = "shell-command/src/bash.rs"; line = 325;
      end_line = 325;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"ls\".to_string(), \"-1\".to_string()]]" };
    { source = "shell-command/src/bash.rs"; line = 325;
      end_line = 325;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"ls\".to_string(), \"-1\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 332;
      end_line = 337;
      element_count = 4;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ vec![\"ls\".to_string()], vec![\"pwd\".to_stri\
      ng()], vec![\"echo\".to_string(), \"hi there\".to_st\
      ring()], vec![\"wc\".to_string(), \"-l\".to_string()\
      ], ]" };
    { source = "shell-command/src/bash.rs"; line = 333;
      end_line = 333;
      element_count = 1;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"ls\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 334;
      end_line = 334;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"pwd\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 335;
      end_line = 335;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"echo\".to_string(), \"hi there\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 336;
      end_line = 336;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"wc\".to_string(), \"-l\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 346;
      end_line = 346;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"echo\".to_string(), \"hello world\".to_s\
      tring()]]" };
    { source = "shell-command/src/bash.rs"; line = 346;
      end_line = 346;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"echo\".to_string(), \"hello world\".to_string\
      ()]" };
    { source = "shell-command/src/bash.rs"; line = 352;
      end_line = 352;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"echo\".to_string(), \"hi there\".to_stri\
      ng()]]" };
    { source = "shell-command/src/bash.rs"; line = 352;
      end_line = 352;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"echo\".to_string(), \"hi there\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 361;
      end_line = 366;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![ \"git\".to_string(), \"commit\".to_string\
      (), \"-m\".to_string(), \"line1\\nline2\".to_string(\
      ), ]]" };
    { source = "shell-command/src/bash.rs"; line = 361;
      end_line = 366;
      element_count = 4;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![ \"git\".to_string(), \"commit\".to_string(), \
      \"-m\".to_string(), \"line1\\nline2\".to_string(), ]" };
    { source = "shell-command/src/bash.rs"; line = 374;
      end_line = 374;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"echo\".to_string(), \"/usr/local/bin\".t\
      o_string()]]" };
    { source = "shell-command/src/bash.rs"; line = 374;
      end_line = 374;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"echo\".to_string(), \"/usr/local/bin\".to_str\
      ing()]" };
    { source = "shell-command/src/bash.rs"; line = 378;
      end_line = 378;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"echo\".to_string(), \"/usr/local/bin\".t\
      o_string()]]" };
    { source = "shell-command/src/bash.rs"; line = 378;
      end_line = 378;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"echo\".to_string(), \"/usr/local/bin\".to_str\
      ing()]" };
    { source = "shell-command/src/bash.rs"; line = 393;
      end_line = 397;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![ \"echo\".to_string(), \"123\".to_string()\
      , \"456\".to_string() ]]" };
    { source = "shell-command/src/bash.rs"; line = 393;
      end_line = 397;
      element_count = 3;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![ \"echo\".to_string(), \"123\".to_string(), \"4\
      56\".to_string() ]" };
    { source = "shell-command/src/bash.rs"; line = 452;
      end_line = 452;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"rg\", \"-g*.py\", \"pattern\"]" };
    { source = "shell-command/src/bash.rs"; line = 453;
      end_line = 453;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"echo\", r\"\\n\"]" };
    { source = "shell-command/src/bash.rs"; line = 456;
      end_line = 458;
      element_count = 7;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"echo\", \"~HOME\", \"HEAD~1\", \"HEAD^\", \"\
      foo#bar\", \"=sh\", \"file~\", ]" };
    { source = "shell-command/src/bash.rs"; line = 462;
      end_line = 462;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"echo\", \"-{a,b}\", r\"*?[]~^#=\\\\\"]" };
    { source = "shell-command/src/bash.rs"; line = 465;
      end_line = 465;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![expected.into_iter().map(str::to_owned).collect\
      ::<Vec<_>>()]" };
    { source = "shell-command/src/bash.rs"; line = 516;
      end_line = 516;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![\"zsh\".to_string(), \"-lc\".to_string(), \"ls\
      \".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 518;
      end_line = 518;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"ls\".to_string()]]" };
    { source = "shell-command/src/bash.rs"; line = 518;
      end_line = 518;
      element_count = 1;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"ls\".to_string()]" };
    { source = "shell-command/src/bash.rs"; line = 527;
      end_line = 532;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![ \"rg\".to_string(), \"-n\".to_string(), \
      \"foo\".to_string(), \"-g*.py\".to_string(), ]]" };
    { source = "shell-command/src/bash.rs"; line = 527;
      end_line = 532;
      element_count = 4;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![ \"rg\".to_string(), \"-n\".to_string(), \"foo\
      \".to_string(), \"-g*.py\".to_string(), ]" };
    { source = "shell-command/src/bash.rs"; line = 541;
      end_line = 546;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![ \"grep\".to_string(), \"-n\".to_string(),\
       \"pattern\".to_string(), \"-g*.txt\".to_string(), ]\
      ]" };
    { source = "shell-command/src/bash.rs"; line = 541;
      end_line = 546;
      element_count = 4;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![ \"grep\".to_string(), \"-n\".to_string(), \"pa\
      ttern\".to_string(), \"-g*.txt\".to_string(), ]" };
    { source = "shell-command/src/parse_command.rs"; line = 68;
      end_line = 68;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![single_unknown_for_command(command)]" };
    { source = "shell-command/src/parse_command.rs"; line = 112;
      end_line = 114;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"git status\".to\
      _string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 122;
      end_line = 126;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"git grep TODO sr\
      c\".to_string(), query: Some(\"TODO\".to_string()), \
      path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 130;
      end_line = 134;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"git grep -l TODO\
       src\".to_string(), query: Some(\"TODO\".to_string()\
      ), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 138;
      end_line = 141;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"git ls-files\
      \".to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 145;
      end_line = 148;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"git ls-files \
      src\".to_string(), path: Some(\"src\".to_string()), \
      }]" };
    { source = "shell-command/src/parse_command.rs"; line = 152;
      end_line = 155;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"git ls-files \
      --exclude target src\".to_string(), path: Some(\"src\
      \".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 164;
      end_line = 166;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: inner.to_string()\
      , }]" };
    { source = "shell-command/src/parse_command.rs"; line = 175;
      end_line = 177;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"echo foo > bar\
      \".to_string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 187;
      end_line = 189;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: inner.to_string()\
      , }]" };
    { source = "shell-command/src/parse_command.rs"; line = 198;
      end_line = 202;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg -n navigate-t\
      o-route -S\".to_string(), query: Some(\"navigate-to-\
      route\".to_string()), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 212;
      end_line = 216;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg -n 'BUG|FIXME\
      |TODO|XXX|HACK' -S\".to_string(), query: Some(\"BUG|\
      FIXME|TODO|XXX|HACK\".to_string()), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 225;
      end_line = 228;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files we\
      bview/src\".to_string(), path: Some(\"webview\".to_s\
      tring()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 237;
      end_line = 240;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 249;
      end_line = 251;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: inner.to_string()\
      , }]" };
    { source = "shell-command/src/parse_command.rs"; line = 262;
      end_line = 264;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: shlex_join(&comma\
      nd), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 273;
      end_line = 275;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: shlex_join(&comma\
      nd), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 283;
      end_line = 287;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg -l TODO src\"\
      .to_string(), query: Some(\"TODO\".to_string()), pat\
      h: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 291;
      end_line = 295;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg --files-with-\
      matches TODO src\".to_string(), query: Some(\"TODO\"\
      .to_string()), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 299;
      end_line = 303;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg -L TODO src\"\
      .to_string(), query: Some(\"TODO\".to_string()), pat\
      h: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 307;
      end_line = 311;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg --files-witho\
      ut-match TODO src\".to_string(), query: Some(\"TODO\
      \".to_string()), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 315;
      end_line = 319;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rga -l TODO src\
      \".to_string(), query: Some(\"TODO\".to_string()), p\
      ath: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 328;
      end_line = 332;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"webview/README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 341;
      end_line = 345;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 354;
      end_line = 358;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 367;
      end_line = 371;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 380;
      end_line = 384;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 393;
      end_line = 397;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 405;
      end_line = 409;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_s\
      tring(), name: \"foo.txt\".to_string(), path: PathBu\
      f::from(\"foo/foo.txt\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 417;
      end_line = 421;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_s\
      tring(), name: \"foo.txt\".to_string(), path: PathBu\
      f::from(\"-weird/foo.txt\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 429;
      end_line = 433;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_s\
      tring(), name: \"foo.txt\".to_string(), path: PathBu\
      f::from(\"dir2/foo.txt\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 442;
      end_line = 444;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"cd foo && bar\"\
      .to_string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 452;
      end_line = 456;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_s\
      tring(), name: \"foo.txt\".to_string(), path: PathBu\
      f::from(\"foo/foo.txt\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 465;
      end_line = 468;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"ls -la\".to_s\
      tring(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 476;
      end_line = 479;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"eza '--color=\
      always' src\".to_string(), path: Some(\"src\".to_str\
      ing()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 483;
      end_line = 486;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"exa -I target\
       .\".to_string(), path: Some(\".\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 490;
      end_line = 493;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"tree -L 2 src\
      \".to_string(), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 497;
      end_line = 500;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"du -d 2 .\".t\
      o_string(), path: Some(\".\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 509;
      end_line = 513;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"Cargo.toml\".to_string(), path: PathBuf::from\
      (\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 522;
      end_line = 526;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"Cargo.toml\".to_string(), path: PathBuf::from\
      (\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 535;
      end_line = 539;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"Cargo.toml\".to_string(), path: PathBuf::from\
      (\"tui/Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 548;
      end_line = 552;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 562;
      end_line = 566;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 575;
      end_line = 579;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"README.md\".to_string(), path: PathBuf::from(\
      \"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 587;
      end_line = 589;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"npm run build\"\
      .to_string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 597;
      end_line = 601;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -R CODEX_SA\
      NDBOX_ENV_VAR -n .\".to_string(), query: Some(\"CODE\
      X_SANDBOX_ENV_VAR\".to_string()), path: Some(\".\".t\
      o_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 615;
      end_line = 619;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -R CODEX_SA\
      NDBOX_ENV_VAR -n core/src/spawn.rs\".to_string(), qu\
      ery: Some(\"CODEX_SANDBOX_ENV_VAR\".to_string()), pa\
      th: Some(\"spawn.rs\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 627;
      end_line = 631;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"egrep -R TODO sr\
      c\".to_string(), query: Some(\"TODO\".to_string()), \
      path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 635;
      end_line = 639;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"fgrep -l TODO sr\
      c\".to_string(), query: Some(\"TODO\".to_string()), \
      path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 647;
      end_line = 651;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -l TODO src\
      \".to_string(), query: Some(\"TODO\".to_string()), p\
      ath: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 655;
      end_line = 659;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep --files-wit\
      h-matches TODO src\".to_string(), query: Some(\"TODO\
      \".to_string()), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 663;
      end_line = 667;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -L TODO src\
      \".to_string(), query: Some(\"TODO\".to_string()), p\
      ath: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 671;
      end_line = 675;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep --files-wit\
      hout-match TODO src\".to_string(), query: Some(\"TOD\
      O\".to_string()), path: Some(\"src\".to_string()), }\
      ]" };
    { source = "shell-command/src/parse_command.rs"; line = 685;
      end_line = 689;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -R src/main\
      .rs -n .\".to_string(), query: Some(\"src/main.rs\".\
      to_string()), path: Some(\".\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 697;
      end_line = 701;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -R 'COD`EX_\
      SANDBOX' -n\".to_string(), query: Some(\"COD`EX_SAND\
      BOX\".to_string()), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 709;
      end_line = 712;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 721;
      end_line = 725;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg -n codex_api \
      codex-rs -S\".to_string(), query: Some(\"codex_api\"\
      .to_string()), path: Some(\"codex-rs\".to_string()),\
       }]" };
    { source = "shell-command/src/parse_command.rs"; line = 734;
      end_line = 737;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: shlex_join(&shl\
      ex_split_safe(inner)), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 746;
      end_line = 749;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: shlex_join(&shl\
      ex_split_safe(inner)), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 758;
      end_line = 760;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: shlex_join(&shlex\
      _split_safe(inner)), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 869;
      end_line = 869;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: inner }]" };
    { source = "shell-command/src/parse_command.rs"; line = 879;
      end_line = 883;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat README.md\".to\
      _string(), name: \"README.md\".to_string(), path: Pa\
      thBuf::from(\"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 898;
      end_line = 902;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"parse_command.rs\".to_string(), path: PathBuf\
      ::from(\"core/src/parse_command.rs\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 911;
      end_line = 915;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"history_cell.rs\".to_string(), path: PathBuf:\
      :from(\"tui/src/history_cell.rs\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 924;
      end_line = 928;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: inner.to_string(), n\
      ame: \"Cargo.toml\".to_string(), path: PathBuf::from\
      (\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 938;
      end_line = 942;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat -- ansi-escape\
      /Cargo.toml\".to_string(), name: \"Cargo.toml\".to_s\
      tring(), path: PathBuf::from(\"ansi-escape/Cargo.tom\
      l\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 952;
      end_line = 955;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 967;
      end_line = 971;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"sed -n '260,640p' \
      exec/src/event_processor_with_human_output.rs\".to_s\
      tring(), name: \"event_processor_with_human_output.r\
      s\".to_string(), path: PathBuf::from(\"exec/src/even\
      t_processor_with_human_output.rs\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 979;
      end_line = 983;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg -n 'foo bar' \
      -S\".to_string(), query: Some(\"foo bar\".to_string(\
      )), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 991;
      end_line = 994;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"ls -I '*.test\
      .js'\".to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1003;
      end_line = 1006;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1011;
      end_line = 1014;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1023;
      end_line = 1026;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1032;
      end_line = 1035;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1043;
      end_line = 1047;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: r#\"cat \"pkg\\\\src\
      \\\\main.rs\"\"#.to_string(), name: \"main.rs\".to_s\
      tring(), path: PathBuf::from(r#\"pkg\\src\\main.rs\"\
      #), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1055;
      end_line = 1059;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"head -n50 Cargo.to\
      ml\".to_string(), name: \"Cargo.toml\".to_string(), \
      path: PathBuf::from(\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1069;
      end_line = 1072;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1080;
      end_line = 1084;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"tail -n+10 README.\
      md\".to_string(), name: \"README.md\".to_string(), p\
      ath: PathBuf::from(\"README.md\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1092;
      end_line = 1096;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"grep -R TODO src\
      \".to_string(), query: Some(\"TODO\".to_string()), p\
      ath: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1104;
      end_line = 1108;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"ag TODO src\".to\
      _string(), query: Some(\"TODO\".to_string()), path: \
      Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1112;
      end_line = 1116;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"ack TODO src\".t\
      o_string(), query: Some(\"TODO\".to_string()), path:\
       Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1120;
      end_line = 1124;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"pt TODO src\".to\
      _string(), query: Some(\"TODO\".to_string()), path: \
      Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1128;
      end_line = 1132;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rga TODO src\".t\
      o_string(), query: Some(\"TODO\".to_string()), path:\
       Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1140;
      end_line = 1144;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"ag -l TODO src\"\
      .to_string(), query: Some(\"TODO\".to_string()), pat\
      h: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1148;
      end_line = 1152;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"ack -l TODO src\
      \".to_string(), query: Some(\"TODO\".to_string()), p\
      ath: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1156;
      end_line = 1160;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"pt -l TODO src\"\
      .to_string(), query: Some(\"TODO\".to_string()), pat\
      h: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1168;
      end_line = 1172;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"rg '--colors=nev\
      er' -n foo src\".to_string(), query: Some(\"foo\".to\
      _string()), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1181;
      end_line = 1185;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"cat -- ./-strange-\
      file-name\".to_string(), name: \"-strange-file-name\
      \".to_string(), path: PathBuf::from(\"./-strange-fil\
      e-name\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1191;
      end_line = 1195;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"sed -n '12,20p' Ca\
      rgo.toml\".to_string(), name: \"Cargo.toml\".to_stri\
      ng(), path: PathBuf::from(\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1204;
      end_line = 1207;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"rg --files\".\
      to_string(), path: None, }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1215;
      end_line = 1219;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"ls '--time-st\
      yle=long-iso' ./dist\".to_string(), path: Some(\".\"\
      .to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1227;
      end_line = 1230;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"fd -t f src/\
      \".to_string(), path: Some(\"src\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1253;
      end_line = 1257;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: cmd.to_string(), q\
      uery: Some(query.to_string()), path: Some(path.to_st\
      ring()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1266;
      end_line = 1270;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Search { cmd: \"find . -name '*.\
      rs'\".to_string(), query: Some(\"*.rs\".to_string())\
      , path: Some(\".\".to_string()), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1278;
      end_line = 1281;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::ListFiles { cmd: \"find src -typ\
      e f\".to_string(), path: Some(\"src\".to_string()), \
      }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1289;
      end_line = 1293;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"sed -n '1,10p' Car\
      go.toml\".to_string(), name: \"Cargo.toml\".to_strin\
      g(), path: PathBuf::from(\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1300;
      end_line = 1304;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: \"sed -n '1,10p' Car\
      go.toml\".to_string(), name: \"Cargo.toml\".to_strin\
      g(), path: PathBuf::from(\"Cargo.toml\"), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1312;
      end_line = 1314;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"Get-ChildItem\"\
      .to_string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1379;
      end_line = 1387;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: script.to_string(), \
      name: PathBuf::from(path) .file_name() .expect(\"fil\
      e path\") .to_string_lossy() .into_owned(), path: Pa\
      thBuf::from(path), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1407;
      end_line = 1409;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: script.to_string(\
      ), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1418;
      end_line = 1420;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"Write-Host hi\"\
      .to_string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1434;
      end_line = 1436;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: \"Write-Host hi\"\
      .to_string(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1463;
      end_line = 1467;
      element_count = 1;
      form = "list";
      context = "return";
      reference = false;
      text = "vec![ParsedCommand::Read { cmd: script.to_string(), \
      name: name.clone(), path: path.clone(), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1469;
      end_line = 1471;
      element_count = 1;
      form = "list";
      context = "return";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: script.to_string(\
      ), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 1479;
      end_line = 1479;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![normalized]" };
    { source = "shell-command/src/parse_command.rs"; line = 1667;
      end_line = 1667;
      element_count = 3;
      form = "list";
      context = "closure-body";
      reference = false;
      text = "vec![shell.clone(), flag.clone(), script.clone()]" };
    { source = "shell-command/src/parse_command.rs"; line = 2023;
      end_line = 2023;
      element_count = 1;
      form = "list";
      context = "closure-body";
      reference = false;
      text = "vec![script.to_string()]" };
    { source = "shell-command/src/parse_command.rs"; line = 2031;
      end_line = 2033;
      element_count = 1;
      form = "list";
      context = "return";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: script.to_string(\
      ), }]" };
    { source = "shell-command/src/parse_command.rs"; line = 2141;
      end_line = 2143;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![ParsedCommand::Unknown { cmd: script.to_string(\
      ), }]" };
    { source = "shell-command/src/powershell.rs"; line = 171;
      end_line = 175;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"powershell\".to_string(), \"-Command\".to_st\
      ring(), \"Write-Host hi\".to_string(), ]" };
    { source = "shell-command/src/powershell.rs"; line = 182;
      end_line = 187;
      element_count = 4;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"powershell\".to_string(), \"-nologo\".to_str\
      ing(), \"-command\".to_string(), \"Write-Host hi\".t\
      o_string(), ]" };
    { source = "shell-command/src/powershell.rs"; line = 199;
      end_line = 199;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![command, \"-Command\".to_string(), \"Write-Host\
       hi\".to_string()]" };
    { source = "shell-command/src/powershell.rs"; line = 206;
      end_line = 211;
      element_count = 4;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"pwsh\".to_string(), \"-NoProfile\".to_string\
      (), \"-c\".to_string(), \"Get-ChildItem | Select-Str\
      ing foo\".to_string(), ]" };
    { source = "shell-command/src/powershell.rs"; line = 220;
      end_line = 223;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ vec![\"echo\".to_string(), \"safe\".to_string(\
      )], vec![\"Remove-Item\".to_string(), r\"C:\\importa\
      nt\".to_string()], ]" };
    { source = "shell-command/src/powershell.rs"; line = 221;
      end_line = 221;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"echo\".to_string(), \"safe\".to_string()]" };
    { source = "shell-command/src/powershell.rs"; line = 222;
      end_line = 222;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"Remove-Item\".to_string(), r\"C:\\important\"\
      .to_string()]" };
    { source = "shell-command/src/powershell.rs"; line = 229;
      end_line = 233;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"powershell\".to_string(), \"-Command\".to_st\
      ring(), \"Write-Host hi\".to_string(), ]" };
    { source = "shell-command/src/powershell.rs"; line = 239;
      end_line = 243;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"powershell\".to_string(), \"-Command\".to_st\
      ring(), format!(\"{UTF8_OUTPUT_PREFIX}Write-Host hi\
      \"), ]" };
    { source = "shell-command/src/powershell.rs"; line = 249;
      end_line = 253;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"powershell\".to_string(), \"-Command\".to_st\
      ring(), format!(\"{UTF8_OUTPUT_PREFIX}Write-Host hi\
      \"), ]" };
    { source = "shell-command/src/powershell.rs"; line = 269;
      end_line = 269;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![\"echo\".to_string(), \"hi\".to_string()]]" };
    { source = "shell-command/src/powershell.rs"; line = 269;
      end_line = 269;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"echo\".to_string(), \"hi\".to_string()]" };
    { source = "shell-command/src/powershell.rs"; line = 285;
      end_line = 288;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ vec![\"Write-Output\".to_string(), \"foo\".to_\
      string()], vec![\"Measure-Object\".to_string()], ]" };
    { source = "shell-command/src/powershell.rs"; line = 286;
      end_line = 286;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"Write-Output\".to_string(), \"foo\".to_string\
      ()]" };
    { source = "shell-command/src/powershell.rs"; line = 287;
      end_line = 287;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"Measure-Object\".to_string()]" };
    { source = "shell-command/src/shell_detect.rs"; line = 103;
      end_line = 103;
      element_count = 1;
      form = "repeat";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![0; buffer_len]" };
    { source = "shell-command/src/shell_snapshot_capture.rs"; line = 437;
      end_line = 437;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![b':']" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 361;
      end_line = 361;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![node]" };
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 201;
      end_line = 201;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![\"sh\".to_string(), \"-c\".to_string(), action.\
      clone()]" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 290;
      end_line = 293;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![vec![ \"Get-Content\".to_string(), \"foo bar\".\
      to_string(), ]]" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 290;
      end_line = 293;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![ \"Get-Content\".to_string(), \"foo bar\".to_st\
      ring(), ]" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 299;
      end_line = 302;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ vec![\"Write-Output\".to_string(), \"foo\".to_\
      string()], vec![\"Measure-Object\".to_string()], ]" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 300;
      end_line = 300;
      element_count = 2;
      form = "list";
      context = "array-element";
      reference = false;
      text = "vec![\"Write-Output\".to_string(), \"foo\".to_string\
      ()]" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 301;
      end_line = 301;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"Measure-Object\".to_string()]" };
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 89;
      end_line = 89;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![root]" };
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 106;
      end_line = 106;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![root]" };
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 130;
      end_line = 130;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![root]" };
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 186;
      end_line = 186;
      element_count = 1;
      form = "list";
      context = "closure-body";
      reference = false;
      text = "vec![only.clone()]" };
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 301;
      end_line = 301;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![Vec::new()]" };
  ]
