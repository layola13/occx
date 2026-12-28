(* Completeness deepening round 15 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   shell-command parse_command tests (86 occurrences).
   Round 14 left 1,978 absent; this round bodies the two smallest remaining crates (shell-command 205 + code-mode-runtime 158).
   Each upstream test/helper fn is a real binding
   returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps).
   Host effects stay with the caller via [run]'s check
   callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 86
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module ShellCommandSrcParseCommand = struct
  let shlex_split_safe () : scenario =
    { name = "shlex_split_safe";
      source = "shell-command/src/parse_command.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "shlex_split"; "unwrap_or_else"; "split_whitespace"; "map"; "collect" ];
      steps = [] }
  let vec_str () : scenario =
    { name = "vec_str";
      source = "shell-command/src/parse_command.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "iter"; "map"; "collect" ];
      steps = [] }
  let assert_parsed () : scenario =
    { name = "assert_parsed";
      source = "shell-command/src/parse_command.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "parse_command" ];
      steps = [ (Assert_eq, "out, expected") ] }
  let git_status_is_unknown () : scenario =
    { name = "git_status_is_unknown";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"git\", \"status\"]), vec![ParsedCommand::Unknown { cmd: \"git status\".to_string(), }], )") ] }
  let supports_git_grep_and_ls_files () : scenario =
    { name = "supports_git_grep_and_ls_files";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"git grep TODO src\"), vec![ParsedCommand::Search { cmd: \"git grep TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"git grep -l TODO src\"), vec![ParsedCommand::Search { cmd: \"git grep -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"git ls-files\"), vec![ParsedCommand::ListFiles { cmd: \"git ls-files\".to_string(), path: None, }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"git ls-files src\"), vec![ParsedCommand::ListFiles { cmd: \"git ls-files src\".to_string(), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"git ls-files --exclude target src\"), vec![ParsedCommand::ListFiles { cmd: \"git ls-files --exclude target src\".to_string(), path: Some(\"src\".to_string()), }], )") ] }
  let handles_git_pipe_wc () : scenario =
    { name = "handles_git_pipe_wc";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Unknown { cmd: inner.to_string(), }], )") ] }
  let bash_lc_redirect_not_quoted () : scenario =
    { name = "bash_lc_redirect_not_quoted";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Unknown { cmd: \"echo foo > bar\".to_string(), }], )") ] }
  let handles_complex_bash_command_head () : scenario =
    { name = "handles_complex_bash_command_head";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Unknown { cmd: inner.to_string(), }], )") ] }
  let supports_searching_for_navigate_to_route () : scenario =
    { name = "supports_searching_for_navigate_to_route";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Search { cmd: \"rg -n navigate-to-route -S\".to_string(), query: Some(\"navigate-to-route\".to_string()), path: None, }], )") ] }
  let handles_complex_bash_command () : scenario =
    { name = "handles_complex_bash_command";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Search { cmd: \"rg -n 'BUG|FIXME|TODO|XXX|HACK' -S\".to_string(), query: Some(\"BUG|FIXME|TODO|XXX|HACK\".to_string()), path: None, }], )") ] }
  let supports_rg_files_with_path_and_pipe () : scenario =
    { name = "supports_rg_files_with_path_and_pipe";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: \"rg --files webview/src\".to_string(), path: Some(\"webview\".to_string()), }], )") ] }
  let supports_rg_files_then_head () : scenario =
    { name = "supports_rg_files_then_head";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let keeps_mutating_xargs_pipeline () : scenario =
    { name = "keeps_mutating_xargs_pipeline";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Unknown { cmd: inner.to_string(), }], )") ] }
  let collapses_plain_pipeline_when_any_stage_is_unknown () : scenario =
    { name = "collapses_plain_pipeline_when_any_stage_is_unknown";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "shlex_split_safe"; "assert_parsed"; "shlex_join" ];
      steps = [ (Assert, "assert_parsed( &command, vec![ParsedCommand::Unknown { cmd: shlex_join(&command), }], )") ] }
  let collapses_pipeline_with_helper_when_later_stage_is_unknown () : scenario =
    { name = "collapses_pipeline_with_helper_when_later_stage_is_unknown";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "shlex_split_safe"; "assert_parsed"; "shlex_join" ];
      steps = [ (Assert, "assert_parsed( &command, vec![ParsedCommand::Unknown { cmd: shlex_join(&command), }], )") ] }
  let rg_files_with_matches_flags_are_search () : scenario =
    { name = "rg_files_with_matches_flags_are_search";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"rg -l TODO src\"), vec![ParsedCommand::Search { cmd: \"rg -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"rg --files-with-matches TODO src\"), vec![ParsedCommand::Search { cmd: \"rg --files-with-matches TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"rg -L TODO src\"), vec![ParsedCommand::Search { cmd: \"rg -L TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"rg --files-without-match TODO src\"), vec![ParsedCommand::Search { cmd: \"rg --files-without-match TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"rga -l TODO src\"), vec![ParsedCommand::Search { cmd: \"rga -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let supports_cat () : scenario =
    { name = "supports_cat";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"webview/README.md\"), }], )") ] }
  let zsh_lc_supports_cat () : scenario =
    { name = "zsh_lc_supports_cat";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"zsh\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let supports_bat () : scenario =
    { name = "supports_bat";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let supports_batcat () : scenario =
    { name = "supports_batcat";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let supports_less () : scenario =
    { name = "supports_less";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let supports_more () : scenario =
    { name = "supports_more";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let cd_then_cat_is_single_read () : scenario =
    { name = "cd_then_cat_is_single_read";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"cd foo && cat foo.txt\"), vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_string(), name: \"foo.txt\".to_string(), path: PathBuf::from(\"foo/foo.txt\"), }], )") ] }
  let cd_with_double_dash_then_cat_is_read () : scenario =
    { name = "cd_with_double_dash_then_cat_is_read";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"cd -- -weird && cat foo.txt\"), vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_string(), name: \"foo.txt\".to_string(), path: PathBuf::from(\"-weird/foo.txt\"), }], )") ] }
  let cd_with_multiple_operands_uses_last () : scenario =
    { name = "cd_with_multiple_operands_uses_last";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"cd dir1 dir2 && cat foo.txt\"), vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_string(), name: \"foo.txt\".to_string(), path: PathBuf::from(\"dir2/foo.txt\"), }], )") ] }
  let bash_cd_then_bar_is_same_as_bar () : scenario =
    { name = "bash_cd_then_bar_is_same_as_bar";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"bash -lc 'cd foo && bar'\"), vec![ParsedCommand::Unknown { cmd: \"cd foo && bar\".to_string(), }], )") ] }
  let bash_cd_then_cat_is_read () : scenario =
    { name = "bash_cd_then_cat_is_read";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"bash -lc 'cd foo && cat foo.txt'\"), vec![ParsedCommand::Read { cmd: \"cat foo.txt\".to_string(), name: \"foo.txt\".to_string(), path: PathBuf::from(\"foo/foo.txt\"), }], )") ] }
  let supports_ls_with_pipe () : scenario =
    { name = "supports_ls_with_pipe";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: \"ls -la\".to_string(), path: None, }], )") ] }
  let supports_eza_exa_tree_du () : scenario =
    { name = "supports_eza_exa_tree_du";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"eza --color=always src\"), vec![ParsedCommand::ListFiles { cmd: \"eza '--color=always' src\".to_string(), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"exa -I target .\"), vec![ParsedCommand::ListFiles { cmd: \"exa -I target .\".to_string(), path: Some(\".\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"tree -L 2 src\"), vec![ParsedCommand::ListFiles { cmd: \"tree -L 2 src\".to_string(), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"du -d 2 .\"), vec![ParsedCommand::ListFiles { cmd: \"du -d 2 .\".to_string(), path: Some(\".\".to_string()), }], )") ] }
  let supports_head_n () : scenario =
    { name = "supports_head_n";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let supports_head_file_only () : scenario =
    { name = "supports_head_file_only";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let supports_cat_sed_n () : scenario =
    { name = "supports_cat_sed_n";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"tui/Cargo.toml\"), }], )") ] }
  let supports_tail_n_plus () : scenario =
    { name = "supports_tail_n_plus";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let supports_tail_n_last_lines () : scenario =
    { name = "supports_tail_n_last_lines";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_command"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert_eq, "out, vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }]") ] }
  let supports_tail_file_only () : scenario =
    { name = "supports_tail_file_only";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let supports_npm_run_build_is_unknown () : scenario =
    { name = "supports_npm_run_build_is_unknown";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"npm\", \"run\", \"build\"]), vec![ParsedCommand::Unknown { cmd: \"npm run build\".to_string(), }], )") ] }
  let supports_grep_recursive_current_dir () : scenario =
    { name = "supports_grep_recursive_current_dir";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"grep\", \"-R\", \"CODEX_SANDBOX_ENV_VAR\", \"-n\", \".\"]), vec![ParsedCommand::Search { cmd: \"grep -R CODEX_SANDBOX_ENV_VAR -n .\".to_string(), query: Some(\"CODEX_SANDBOX_ENV_VAR\".to_string()), path: Some(\".\".to_string()), }], )") ] }
  let supports_grep_recursive_specific_file () : scenario =
    { name = "supports_grep_recursive_specific_file";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[ \"grep\", \"-R\", \"CODEX_SANDBOX_ENV_VAR\", \"-n\", \"core/src/spawn.rs\", ]), vec![ParsedCommand::Search { cmd: \"grep -R CODEX_SANDBOX_ENV_VAR -n core/src/spawn.rs\".to_string(), query: Some(\"CODEX_SANDBOX_ENV_VAR\".to_string()), path: Some(\"spawn.rs\".to_string()), }], )") ] }
  let supports_egrep_and_fgrep () : scenario =
    { name = "supports_egrep_and_fgrep";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"egrep -R TODO src\"), vec![ParsedCommand::Search { cmd: \"egrep -R TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"fgrep -l TODO src\"), vec![ParsedCommand::Search { cmd: \"fgrep -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let grep_files_with_matches_flags_are_search () : scenario =
    { name = "grep_files_with_matches_flags_are_search";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"grep -l TODO src\"), vec![ParsedCommand::Search { cmd: \"grep -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"grep --files-with-matches TODO src\"), vec![ParsedCommand::Search { cmd: \"grep --files-with-matches TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"grep -L TODO src\"), vec![ParsedCommand::Search { cmd: \"grep -L TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"grep --files-without-match TODO src\"), vec![ParsedCommand::Search { cmd: \"grep --files-without-match TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let supports_grep_query_with_slashes_not_shortened () : scenario =
    { name = "supports_grep_query_with_slashes_not_shortened";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"grep -R src/main.rs -n .\"), vec![ParsedCommand::Search { cmd: \"grep -R src/main.rs -n .\".to_string(), query: Some(\"src/main.rs\".to_string()), path: Some(\".\".to_string()), }], )") ] }
  let supports_grep_weird_backtick_in_query () : scenario =
    { name = "supports_grep_weird_backtick_in_query";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"grep -R COD`EX_SANDBOX -n\"), vec![ParsedCommand::Search { cmd: \"grep -R 'COD`EX_SANDBOX' -n\".to_string(), query: Some(\"COD`EX_SANDBOX\".to_string()), path: None, }], )") ] }
  let supports_cd_and_rg_files () : scenario =
    { name = "supports_cd_and_rg_files";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"cd codex-rs && rg --files\"), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let supports_single_string_script_with_cd_and_pipe () : scenario =
    { name = "supports_single_string_script_with_cd_and_pipe";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Search { cmd: \"rg -n codex_api codex-rs -S\".to_string(), query: Some(\"codex_api\".to_string()), path: Some(\"codex-rs\".to_string()), }], )") ] }
  let supports_python_walks_files () : scenario =
    { name = "supports_python_walks_files";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "shlex_join"; "shlex_split_safe" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: shlex_join(&shlex_split_safe(inner)), path: None, }], )") ] }
  let supports_python3_walks_files () : scenario =
    { name = "supports_python3_walks_files";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "shlex_join"; "shlex_split_safe" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: shlex_join(&shlex_split_safe(inner)), path: None, }], )") ] }
  let python_without_file_walk_is_unknown () : scenario =
    { name = "python_without_file_walk_is_unknown";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "shlex_join"; "shlex_split_safe" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Unknown { cmd: shlex_join(&shlex_split_safe(inner)), }], )") ] }
  let small_formatting_always_true_commands () : scenario =
    { name = "small_formatting_always_true_commands";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_small_formatting_command"; "shlex_split_safe" ];
      steps = [ (Assert, "is_small_formatting_command(&shlex_split_safe(cmd))");
        (Assert, "is_small_formatting_command(&shlex_split_safe(&format!( \"{cmd} -x\" )))") ] }
  let awk_behavior () : scenario =
    { name = "awk_behavior";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_small_formatting_command"; "shlex_split_safe" ];
      steps = [ (Assert, "is_small_formatting_command(&shlex_split_safe( \"awk '{print $1}'\" ))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"awk '{print $1}' Cargo.toml\" ))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"awk -f script.awk Cargo.toml\" ))") ] }
  let head_behavior () : scenario =
    { name = "head_behavior";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_small_formatting_command"; "vec_str"; "shlex_split_safe" ];
      steps = [ (Assert, "is_small_formatting_command(&vec_str(&[\"head\"]))");
        (Assert, "is_small_formatting_command(&shlex_split_safe(\"head -n 40\"))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"head -n 40 file.txt\" ))");
        (Assert, "!is_small_formatting_command(&vec_str(&[ \"head\", \"file.txt\" ]))") ] }
  let tail_behavior () : scenario =
    { name = "tail_behavior";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_small_formatting_command"; "vec_str"; "shlex_split_safe" ];
      steps = [ (Assert, "is_small_formatting_command(&vec_str(&[\"tail\"]))");
        (Assert, "is_small_formatting_command(&shlex_split_safe( \"tail -n +10\" ))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"tail -n +10 file.txt\" ))");
        (Assert, "is_small_formatting_command(&shlex_split_safe(\"tail -n 30\"))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"tail -n 30 file.txt\" ))");
        (Assert, "is_small_formatting_command(&shlex_split_safe(\"tail -c 30\"))");
        (Assert, "is_small_formatting_command(&shlex_split_safe( \"tail -c +10\" ))");
        (Assert, "!is_small_formatting_command(&vec_str(&[ \"tail\", \"file.txt\" ]))") ] }
  let sed_behavior () : scenario =
    { name = "sed_behavior";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_small_formatting_command"; "vec_str"; "shlex_split_safe" ];
      steps = [ (Assert, "is_small_formatting_command(&vec_str(&[\"sed\"]))");
        (Assert, "is_small_formatting_command(&vec_str(&[\"sed\", \"-n\", \"10p\"]))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"sed -n 10p file.txt\" ))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"sed -n -e 10p file.txt\" ))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"sed -n 10p -- file.txt\" ))");
        (Assert, "!is_small_formatting_command(&shlex_split_safe( \"sed -n 1,200p file.txt\" ))");
        (Assert, "is_small_formatting_command(&shlex_split_safe( \"sed -n p file.txt\" ))");
        (Assert, "is_small_formatting_command(&shlex_split_safe( \"sed -n +10p file.txt\" ))") ] }
  let keeps_mutating_sed_in_compound_command () : scenario =
    { name = "keeps_mutating_sed_in_compound_command";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", &inner]), vec![ParsedCommand::Unknown { cmd: inner }], )") ] }
  let ignores_sed_operands_after_double_dash_when_checking_mutation () : scenario =
    { name = "ignores_sed_operands_after_double_dash_when_checking_mutation";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: \"cat README.md\".to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let empty_tokens_is_not_small () : scenario =
    { name = "empty_tokens_is_not_small";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "is_small_formatting_command" ];
      steps = [ (Assert, "!is_small_formatting_command(&empty)") ] }
  let supports_nl_then_sed_reading () : scenario =
    { name = "supports_nl_then_sed_reading";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"parse_command.rs\".to_string(), path: PathBuf::from(\"core/src/parse_command.rs\"), }], )") ] }
  let supports_sed_n () : scenario =
    { name = "supports_sed_n";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"history_cell.rs\".to_string(), path: PathBuf::from(\"tui/src/history_cell.rs\"), }], )") ] }
  let supports_awk_with_file () : scenario =
    { name = "supports_awk_with_file";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: inner.to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let filters_out_printf () : scenario =
    { name = "filters_out_printf";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::Read { cmd: \"cat -- ansi-escape/Cargo.toml\".to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"ansi-escape/Cargo.toml\"), }], )") ] }
  let drops_yes_in_pipelines () : scenario =
    { name = "drops_yes_in_pipelines";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let supports_sed_n_then_nl_as_search () : scenario =
    { name = "supports_sed_n_then_nl_as_search";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "shlex_split_safe"; "assert_parsed"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &args, vec![ParsedCommand::Read { cmd: \"sed -n '260,640p' exec/src/event_processor_with_human_output.rs\".to_string(), name: \"event_processor_with_human_output.rs\".to_string(), path: PathBuf::from(\"exec/src/event_processor_with_human_output.rs\"), }], )") ] }
  let preserves_rg_with_spaces () : scenario =
    { name = "preserves_rg_with_spaces";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"yes | rg -n 'foo bar' -S\"), vec![ParsedCommand::Search { cmd: \"rg -n 'foo bar' -S\".to_string(), query: Some(\"foo bar\".to_string()), path: None, }], )") ] }
  let ls_with_glob () : scenario =
    { name = "ls_with_glob";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"ls -I '*.test.js'\"), vec![ParsedCommand::ListFiles { cmd: \"ls -I '*.test.js'\".to_string(), path: None, }], )") ] }
  let strips_true_in_sequence () : scenario =
    { name = "strips_true_in_sequence";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"true && rg --files\"), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"rg --files && true\"), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let strips_true_inside_bash_lc () : scenario =
    { name = "strips_true_inside_bash_lc";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner]), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )");
        (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-lc\", inner2]), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let shorten_path_on_windows () : scenario =
    { name = "shorten_path_on_windows";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(r#\"cat \"pkg\\src\\main.rs\"\"#), vec![ParsedCommand::Read { cmd: r#\"cat \"pkg\\\\src\\\\main.rs\"\"#.to_string(), name: \"main.rs\".to_string(), path: PathBuf::from(r#\"pkg\\src\\main.rs\"#), }], )") ] }
  let head_with_no_space () : scenario =
    { name = "head_with_no_space";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"bash -lc 'head -n50 Cargo.toml'\"), vec![ParsedCommand::Read { cmd: \"head -n50 Cargo.toml\".to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let bash_dash_c_pipeline_parsing () : scenario =
    { name = "bash_dash_c_pipeline_parsing";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"bash\", \"-c\", inner]), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let tail_with_no_space () : scenario =
    { name = "tail_with_no_space";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"bash -lc 'tail -n+10 README.md'\"), vec![ParsedCommand::Read { cmd: \"tail -n+10 README.md\".to_string(), name: \"README.md\".to_string(), path: PathBuf::from(\"README.md\"), }], )") ] }
  let grep_with_query_and_path () : scenario =
    { name = "grep_with_query_and_path";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"grep -R TODO src\"), vec![ParsedCommand::Search { cmd: \"grep -R TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let supports_ag_ack_pt_rga () : scenario =
    { name = "supports_ag_ack_pt_rga";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"ag TODO src\"), vec![ParsedCommand::Search { cmd: \"ag TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"ack TODO src\"), vec![ParsedCommand::Search { cmd: \"ack TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"pt TODO src\"), vec![ParsedCommand::Search { cmd: \"pt TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"rga TODO src\"), vec![ParsedCommand::Search { cmd: \"rga TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let ag_ack_pt_files_with_matches_flags_are_search () : scenario =
    { name = "ag_ack_pt_files_with_matches_flags_are_search";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"ag -l TODO src\"), vec![ParsedCommand::Search { cmd: \"ag -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"ack -l TODO src\"), vec![ParsedCommand::Search { cmd: \"ack -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"pt -l TODO src\"), vec![ParsedCommand::Search { cmd: \"pt -l TODO src\".to_string(), query: Some(\"TODO\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let rg_with_equals_style_flags () : scenario =
    { name = "rg_with_equals_style_flags";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"rg --colors=never -n foo src\"), vec![ParsedCommand::Search { cmd: \"rg '--colors=never' -n foo src\".to_string(), query: Some(\"foo\".to_string()), path: Some(\"src\".to_string()), }], )") ] }
  let cat_with_double_dash_and_sed_ranges () : scenario =
    { name = "cat_with_double_dash_and_sed_ranges";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"cat -- ./-strange-file-name\"), vec![ParsedCommand::Read { cmd: \"cat -- ./-strange-file-name\".to_string(), name: \"-strange-file-name\".to_string(), path: PathBuf::from(\"./-strange-file-name\"), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(\"sed -n '12,20p' Cargo.toml\"), vec![ParsedCommand::Read { cmd: \"sed -n '12,20p' Cargo.toml\".to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let drop_trailing_nl_in_pipeline () : scenario =
    { name = "drop_trailing_nl_in_pipeline";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"rg --files | nl -ba\"), vec![ParsedCommand::ListFiles { cmd: \"rg --files\".to_string(), path: None, }], )") ] }
  let ls_with_time_style_and_path () : scenario =
    { name = "ls_with_time_style_and_path";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"ls --time-style=long-iso ./dist\"), vec![ParsedCommand::ListFiles { cmd: \"ls '--time-style=long-iso' ./dist\".to_string(), // short_display_path drops \"dist\" and shows \".\" as the last useful segment path: Some(\".\".to_string()), }], )") ] }
  let fd_file_finder_variants () : scenario =
    { name = "fd_file_finder_variants";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"fd -t f src/\"), vec![ParsedCommand::ListFiles { cmd: \"fd -t f src/\".to_string(), path: Some(\"src\".to_string()), }], )");
        (Assert, "assert_parsed( &shlex_split_safe(cmd), vec![ParsedCommand::Search { cmd: cmd.to_string(), query: Some(query.to_string()), path: Some(path.to_string()), }], )") ] }
  let find_basic_name_filter () : scenario =
    { name = "find_basic_name_filter";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"find . -name '*.rs'\"), vec![ParsedCommand::Search { cmd: \"find . -name '*.rs'\".to_string(), query: Some(\"*.rs\".to_string()), path: Some(\".\".to_string()), }], )") ] }
  let find_type_only_path () : scenario =
    { name = "find_type_only_path";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"find src -type f\"), vec![ParsedCommand::ListFiles { cmd: \"find src -type f\".to_string(), path: Some(\"src\".to_string()), }], )") ] }
  let bin_bash_lc_sed () : scenario =
    { name = "bin_bash_lc_sed";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"/bin/bash -lc 'sed -n '1,10p' Cargo.toml'\"), vec![ParsedCommand::Read { cmd: \"sed -n '1,10p' Cargo.toml\".to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let bin_zsh_lc_sed () : scenario =
    { name = "bin_zsh_lc_sed";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "shlex_split_safe"; "to_string"; "from" ];
      steps = [ (Assert, "assert_parsed( &shlex_split_safe(\"/bin/zsh -lc 'sed -n '1,10p' Cargo.toml'\"), vec![ParsedCommand::Read { cmd: \"sed -n '1,10p' Cargo.toml\".to_string(), name: \"Cargo.toml\".to_string(), path: PathBuf::from(\"Cargo.toml\"), }], )") ] }
  let powershell_command_is_stripped () : scenario =
    { name = "powershell_command_is_stripped";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"powershell\", \"-Command\", \"Get-ChildItem\"]), vec![ParsedCommand::Unknown { cmd: \"Get-ChildItem\".to_string(), }], )") ] }
  let powershell_file_reads_are_classified () : scenario =
    { name = "powershell_file_reads_are_classified";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string"; "from"; "file_name";
        "expect"; "to_string_lossy"; "into_owned" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[shell, \"-NoProfile\", \"-Command\", script]), vec![ParsedCommand::Read { cmd: script.to_string(), name: PathBuf::from(path) .file_name() .expect(\"file path\") .to_string_lossy() .into_owned(), path: PathBuf::from(path), }], )");
        (Expect, "file path") ] }
  let complex_powershell_file_reads_are_intentionally_not_classified () : scenario =
    { name = "complex_powershell_file_reads_are_intentionally_not_classified";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"powershell\", \"-Command\", script]), vec![ParsedCommand::Unknown { cmd: script.to_string(), }], )") ] }
  let pwsh_with_noprofile_and_c_alias_is_stripped () : scenario =
    { name = "pwsh_with_noprofile_and_c_alias_is_stripped";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[\"pwsh\", \"-NoProfile\", \"-c\", \"Write-Host hi\"]), vec![ParsedCommand::Unknown { cmd: \"Write-Host hi\".to_string(), }], )") ] }
  let powershell_with_path_is_stripped () : scenario =
    { name = "powershell_with_path_is_stripped";
      source = "shell-command/src/parse_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_parsed"; "vec_str"; "to_string" ];
      steps = [ (Assert, "assert_parsed( &vec_str(&[command, \"-NoProfile\", \"-c\", \"Write-Host hi\"]), vec![ParsedCommand::Unknown { cmd: \"Write-Host hi\".to_string(), }], )") ] }
end
let all_scenarios : scenario list =
  [ ShellCommandSrcParseCommand.shlex_split_safe ();
    ShellCommandSrcParseCommand.vec_str ();
    ShellCommandSrcParseCommand.assert_parsed ();
    ShellCommandSrcParseCommand.git_status_is_unknown ();
    ShellCommandSrcParseCommand.supports_git_grep_and_ls_files ();
    ShellCommandSrcParseCommand.handles_git_pipe_wc ();
    ShellCommandSrcParseCommand.bash_lc_redirect_not_quoted ();
    ShellCommandSrcParseCommand.handles_complex_bash_command_head ();
    ShellCommandSrcParseCommand.supports_searching_for_navigate_to_route ();
    ShellCommandSrcParseCommand.handles_complex_bash_command ();
    ShellCommandSrcParseCommand.supports_rg_files_with_path_and_pipe ();
    ShellCommandSrcParseCommand.supports_rg_files_then_head ();
    ShellCommandSrcParseCommand.keeps_mutating_xargs_pipeline ();
    ShellCommandSrcParseCommand.collapses_plain_pipeline_when_any_stage_is_unknown ();
    ShellCommandSrcParseCommand.collapses_pipeline_with_helper_when_later_stage_is_unknown ();
    ShellCommandSrcParseCommand.rg_files_with_matches_flags_are_search ();
    ShellCommandSrcParseCommand.supports_cat ();
    ShellCommandSrcParseCommand.zsh_lc_supports_cat ();
    ShellCommandSrcParseCommand.supports_bat ();
    ShellCommandSrcParseCommand.supports_batcat ();
    ShellCommandSrcParseCommand.supports_less ();
    ShellCommandSrcParseCommand.supports_more ();
    ShellCommandSrcParseCommand.cd_then_cat_is_single_read ();
    ShellCommandSrcParseCommand.cd_with_double_dash_then_cat_is_read ();
    ShellCommandSrcParseCommand.cd_with_multiple_operands_uses_last ();
    ShellCommandSrcParseCommand.bash_cd_then_bar_is_same_as_bar ();
    ShellCommandSrcParseCommand.bash_cd_then_cat_is_read ();
    ShellCommandSrcParseCommand.supports_ls_with_pipe ();
    ShellCommandSrcParseCommand.supports_eza_exa_tree_du ();
    ShellCommandSrcParseCommand.supports_head_n ();
    ShellCommandSrcParseCommand.supports_head_file_only ();
    ShellCommandSrcParseCommand.supports_cat_sed_n ();
    ShellCommandSrcParseCommand.supports_tail_n_plus ();
    ShellCommandSrcParseCommand.supports_tail_n_last_lines ();
    ShellCommandSrcParseCommand.supports_tail_file_only ();
    ShellCommandSrcParseCommand.supports_npm_run_build_is_unknown ();
    ShellCommandSrcParseCommand.supports_grep_recursive_current_dir ();
    ShellCommandSrcParseCommand.supports_grep_recursive_specific_file ();
    ShellCommandSrcParseCommand.supports_egrep_and_fgrep ();
    ShellCommandSrcParseCommand.grep_files_with_matches_flags_are_search ();
    ShellCommandSrcParseCommand.supports_grep_query_with_slashes_not_shortened ();
    ShellCommandSrcParseCommand.supports_grep_weird_backtick_in_query ();
    ShellCommandSrcParseCommand.supports_cd_and_rg_files ();
    ShellCommandSrcParseCommand.supports_single_string_script_with_cd_and_pipe ();
    ShellCommandSrcParseCommand.supports_python_walks_files ();
    ShellCommandSrcParseCommand.supports_python3_walks_files ();
    ShellCommandSrcParseCommand.python_without_file_walk_is_unknown ();
    ShellCommandSrcParseCommand.small_formatting_always_true_commands ();
    ShellCommandSrcParseCommand.awk_behavior ();
    ShellCommandSrcParseCommand.head_behavior ();
    ShellCommandSrcParseCommand.tail_behavior ();
    ShellCommandSrcParseCommand.sed_behavior ();
    ShellCommandSrcParseCommand.keeps_mutating_sed_in_compound_command ();
    ShellCommandSrcParseCommand.ignores_sed_operands_after_double_dash_when_checking_mutation ();
    ShellCommandSrcParseCommand.empty_tokens_is_not_small ();
    ShellCommandSrcParseCommand.supports_nl_then_sed_reading ();
    ShellCommandSrcParseCommand.supports_sed_n ();
    ShellCommandSrcParseCommand.supports_awk_with_file ();
    ShellCommandSrcParseCommand.filters_out_printf ();
    ShellCommandSrcParseCommand.drops_yes_in_pipelines ();
    ShellCommandSrcParseCommand.supports_sed_n_then_nl_as_search ();
    ShellCommandSrcParseCommand.preserves_rg_with_spaces ();
    ShellCommandSrcParseCommand.ls_with_glob ();
    ShellCommandSrcParseCommand.strips_true_in_sequence ();
    ShellCommandSrcParseCommand.strips_true_inside_bash_lc ();
    ShellCommandSrcParseCommand.shorten_path_on_windows ();
    ShellCommandSrcParseCommand.head_with_no_space ();
    ShellCommandSrcParseCommand.bash_dash_c_pipeline_parsing ();
    ShellCommandSrcParseCommand.tail_with_no_space ();
    ShellCommandSrcParseCommand.grep_with_query_and_path ();
    ShellCommandSrcParseCommand.supports_ag_ack_pt_rga ();
    ShellCommandSrcParseCommand.ag_ack_pt_files_with_matches_flags_are_search ();
    ShellCommandSrcParseCommand.rg_with_equals_style_flags ();
    ShellCommandSrcParseCommand.cat_with_double_dash_and_sed_ranges ();
    ShellCommandSrcParseCommand.drop_trailing_nl_in_pipeline ();
    ShellCommandSrcParseCommand.ls_with_time_style_and_path ();
    ShellCommandSrcParseCommand.fd_file_finder_variants ();
    ShellCommandSrcParseCommand.find_basic_name_filter ();
    ShellCommandSrcParseCommand.find_type_only_path ();
    ShellCommandSrcParseCommand.bin_bash_lc_sed ();
    ShellCommandSrcParseCommand.bin_zsh_lc_sed ();
    ShellCommandSrcParseCommand.powershell_command_is_stripped ();
    ShellCommandSrcParseCommand.powershell_file_reads_are_classified ();
    ShellCommandSrcParseCommand.complex_powershell_file_reads_are_intentionally_not_classified ();
    ShellCommandSrcParseCommand.pwsh_with_noprofile_and_c_alias_is_stripped ();
    ShellCommandSrcParseCommand.powershell_with_path_is_stripped () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
