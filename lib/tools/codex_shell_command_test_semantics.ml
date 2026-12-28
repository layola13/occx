(* Completeness deepening round 15 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   shell-command (outside parse_command) (119 occurrences).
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
let bodied_occurrences = 119
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module ShellCommandSrcBash = struct
  let accepts_single_simple_command () : scenario =
    { name = "accepts_single_simple_command";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, vec![vec![\"ls\".to_string(), \"-1\".to_string()]]") ] }
  let accepts_multiple_commands_with_allowed_operators () : scenario =
    { name = "accepts_multiple_commands_with_allowed_operators";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, expected") ] }
  let extracts_double_and_single_quoted_strings () : scenario =
    { name = "extracts_double_and_single_quoted_strings";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, vec![vec![\"echo\".to_string(), \"hello world\".to_string()]]");
        (Assert_eq, "cmds2, vec![vec![\"echo\".to_string(), \"hi there\".to_string()]]") ] }
  let accepts_double_quoted_strings_with_newlines () : scenario =
    { name = "accepts_double_quoted_strings_with_newlines";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, vec![vec![ \"git\".to_string(), \"commit\".to_string(), \"-m\".to_string(), \"line1\\nline2\".to_string(), ]]") ] }
  let accepts_mixed_quote_concatenation () : scenario =
    { name = "accepts_mixed_quote_concatenation";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "parse_seq(r#\"echo \"/usr\"'/'\"local\"/bin\"#).unwrap(), vec![vec![\"echo\".to_string(), \"/usr/local/bin\".to_string()]]");
        (Assert_eq, "parse_seq(r#\"echo '/usr'\"/\"'local'/bin\"#).unwrap(), vec![vec![\"echo\".to_string(), \"/usr/local/bin\".to_string()]]") ] }
  let rejects_double_quoted_strings_with_expansions () : scenario =
    { name = "rejects_double_quoted_strings_with_expansions";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(r#\"echo \"hi ${USER}\"\"#).is_none()");
        (Assert, "parse_seq(r#\"echo \"$HOME\"\"#).is_none()") ] }
  let accepts_numbers_as_words () : scenario =
    { name = "accepts_numbers_as_words";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, vec![vec![ \"echo\".to_string(), \"123\".to_string(), \"456\".to_string() ]]") ] }
  let rejects_parentheses_and_subshells () : scenario =
    { name = "rejects_parentheses_and_subshells";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"(ls)\").is_none()");
        (Assert, "parse_seq(\"ls || (pwd && echo hi)\").is_none()") ] }
  let rejects_redirections_and_unsupported_operators () : scenario =
    { name = "rejects_redirections_and_unsupported_operators";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"ls > out.txt\").is_none()");
        (Assert, "parse_seq(\"echo hi & echo bye\").is_none()") ] }
  let rejects_command_and_process_substitutions_and_expansions () : scenario =
    { name = "rejects_command_and_process_substitutions_and_expansions";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"echo $(pwd)\").is_none()");
        (Assert, "parse_seq(\"echo `pwd`\").is_none()");
        (Assert, "parse_seq(\"echo $HOME\").is_none()");
        (Assert, "parse_seq(\"echo \\\"hi $USER\\\"\").is_none()") ] }
  let rejects_runtime_expansion_in_plain_words () : scenario =
    { name = "rejects_runtime_expansion_in_plain_words";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "map"; "parse_shell_lc_plain_commands" ];
      steps = [ (Assert_eq, "parse_shell_lc_plain_commands(&command), None, \"{command:?}\"") ] }
  let preserves_quoted_literals () : scenario =
    { name = "preserves_quoted_literals";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "into_iter"; "map"; "parse_shell_script_into_commands" ];
      steps = [ (Assert_eq, "parse_shell_script_into_commands(script), Some(expected), \"{script:?}\"") ] }
  let rejects_double_quoted_escapes () : scenario =
    { name = "rejects_double_quoted_escapes";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "map"; "parse_shell_lc_plain_commands" ];
      steps = [ (Assert_eq, "parse_seq(script), None, \"{script:?}\"");
        (Assert_eq, "parse_shell_lc_plain_commands(&command), None, \"{command:?}\"") ] }
  let rejects_variable_assignment_prefix () : scenario =
    { name = "rejects_variable_assignment_prefix";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"FOO=bar ls\").is_none()") ] }
  let rejects_trailing_operator_parse_error () : scenario =
    { name = "rejects_trailing_operator_parse_error";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"ls &&\").is_none()") ] }
  let rejects_empty_command_position_with_leading_operator () : scenario =
    { name = "rejects_empty_command_position_with_leading_operator";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"&& ls\").is_none()") ] }
  let rejects_empty_command_position_with_double_separator () : scenario =
    { name = "rejects_empty_command_position_with_double_separator";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"ls ;; pwd\").is_none()") ] }
  let rejects_empty_command_position_with_empty_pipeline_segment () : scenario =
    { name = "rejects_empty_command_position_with_empty_pipeline_segment";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"ls | | wc\").is_none()") ] }
  let parse_zsh_lc_plain_commands () : scenario =
    { name = "parse_zsh_lc_plain_commands";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "parse_shell_lc_plain_commands"; "unwrap" ];
      steps = [ (Assert_eq, "parsed, vec![vec![\"ls\".to_string()]]") ] }
  let accepts_concatenated_flag_and_value () : scenario =
    { name = "accepts_concatenated_flag_and_value";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, vec![vec![ \"rg\".to_string(), \"-n\".to_string(), \"foo\".to_string(), \"-g*.py\".to_string(), ]]") ] }
  let accepts_concatenated_flag_with_single_quotes () : scenario =
    { name = "accepts_concatenated_flag_with_single_quotes";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "cmds, vec![vec![ \"grep\".to_string(), \"-n\".to_string(), \"pattern\".to_string(), \"-g*.txt\".to_string(), ]]") ] }
  let rejects_concatenation_with_variable_substitution () : scenario =
    { name = "rejects_concatenation_with_variable_substitution";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"rg -g\\\"$VAR\\\" pattern\").is_none()");
        (Assert, "parse_seq(\"rg -g\\\"${VAR}\\\" pattern\").is_none()") ] }
  let rejects_concatenation_with_command_substitution () : scenario =
    { name = "rejects_concatenation_with_command_substitution";
      source = "shell-command/src/bash.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_seq"; "is_none" ];
      steps = [ (Assert, "parse_seq(\"rg -g\\\"$(pwd)\\\" pattern\").is_none()");
        (Assert, "parse_seq(\"rg -g\\\"$(echo '*.py')\\\" pattern\").is_none()") ] }
end
module ShellCommandSrcCommandSafetyIsDangerousCommand = struct
  let vec_str () : scenario =
    { name = "vec_str";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "iter"; "map"; "collect" ];
      steps = [] }
  let rm_rf_is_dangerous () : scenario =
    { name = "rm_rf_is_dangerous";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "dangerous_command_match"; "vec_str" ];
      steps = [ (Assert_eq, "dangerous_command_match(&vec_str(&[\"rm\", \"-rf\", \"/\"])), Some(DangerousCommandMatch::ForcedRm)") ] }
  let rm_f_is_dangerous () : scenario =
    { name = "rm_f_is_dangerous";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "dangerous_command_match"; "vec_str" ];
      steps = [ (Assert_eq, "dangerous_command_match(&vec_str(&[\"rm\", \"-f\", \"/\"])), Some(DangerousCommandMatch::ForcedRm)") ] }
  let forced_rm_variants_are_dangerous () : scenario =
    { name = "forced_rm_variants_are_dangerous";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "vec_str"; "dangerous_command_match" ];
      steps = [ (Assert_eq, "dangerous_command_match(&command), Some(DangerousCommandMatch::ForcedRm), \"{command:?}\"") ] }
  let deeply_nested_command_wrappers_fail_closed () : scenario =
    { name = "deeply_nested_command_wrappers_fail_closed";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat_n"; "chain"; "map"; "dangerous_command_match" ];
      steps = [ (Assert_eq, "dangerous_command_match(&command), Some(expected)") ] }
  let forced_rm_in_complex_shell_syntax_is_dangerous () : scenario =
    { name = "forced_rm_in_complex_shell_syntax_is_dangerous";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "vec_str"; "dangerous_command_match" ];
      steps = [ (Assert_eq, "dangerous_command_match(&command), Some(DangerousCommandMatch::ForcedRm), \"{script}\"") ] }
  let non_forced_or_non_literal_rm_is_not_dangerous () : scenario =
    { name = "non_forced_or_non_literal_rm_is_not_dangerous";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "vec_str"; "dangerous_command_match" ];
      steps = [ (Assert_eq, "dangerous_command_match(&command), None, \"{command:?}\"") ] }
  let direct_powershell_words_return_other_match_on_windows () : scenario =
    { name = "direct_powershell_words_return_other_match_on_windows";
      source = "shell-command/src/command_safety/is_dangerous_command.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "vec_str"; "dangerous_powershell_words_match"; "host" ];
      steps = [ (Assert_eq, "dangerous_powershell_words_match(&command, DangerousCommandPlatform::host()), Some(DangerousCommandMatch::Other)");
        (Assert_eq, "dangerous_powershell_words_match(&command, DangerousCommandPlatform::host()), None") ] }
end
module ShellCommandSrcCommandSafetyPowershellTreeSitterTests = struct
  let lowers_compact_literal_fixture () : scenario =
    { name = "lowers_compact_literal_fixture";
      source = "shell-command/src/command_safety/powershell_tree_sitter_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_str"; "expect"; "try_parse_powershell_commands" ];
      steps = [ (Expect, "valid PowerShell lowering fixture");
        (Assert_eq, "try_parse_powershell_commands(&case.script), case.expected, \"fixture case: {}\", case.name") ] }
  let rejects_requires_directives () : scenario =
    { name = "rejects_requires_directives";
      source = "shell-command/src/command_safety/powershell_tree_sitter_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "try_parse_powershell_commands" ];
      steps = [ (Assert_eq, "try_parse_powershell_commands(\"#requires -Modules Evil\\nGet-Location\"), None") ] }
end
module ShellCommandSrcCommandSafetyWindowsDangerousCommands = struct
  let vec_str () : scenario =
    { name = "vec_str";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "iter"; "map"; "collect" ];
      steps = [] }
  let powershell_start_process_url_is_dangerous () : scenario =
    { name = "powershell_start_process_url_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-NoLogo\", \"-Command\", \"Start-Process 'https://example.com'\" ]))") ] }
  let powershell_start_process_url_with_trailing_semicolon_is_dangerous () : scenario =
    { name = "powershell_start_process_url_with_trailing_semicolon_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Start-Process('https://example.com');\" ]))") ] }
  let powershell_start_process_mixed_case_urls_are_dangerous () : scenario =
    { name = "powershell_start_process_mixed_case_urls_are_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[\"powershell\", \"-Command\", script])), \"{script}\"") ] }
  let powershell_start_process_local_is_not_flagged () : scenario =
    { name = "powershell_start_process_local_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Start-Process notepad.exe\" ]))") ] }
  let cmd_start_with_url_is_dangerous () : scenario =
    { name = "cmd_start_with_url_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"start\", \"https://example.com\" ]))") ] }
  let msedge_with_url_is_dangerous () : scenario =
    { name = "msedge_with_url_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"msedge.exe\", \"https://example.com\" ]))") ] }
  let explorer_with_directory_is_not_flagged () : scenario =
    { name = "explorer_with_directory_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"explorer.exe\", \".\" ]))") ] }
  let powershell_remove_item_force_is_dangerous () : scenario =
    { name = "powershell_remove_item_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Remove-Item test -Force\" ]))") ] }
  let powershell_remove_item_recurse_force_is_dangerous () : scenario =
    { name = "powershell_remove_item_recurse_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Remove-Item test -Recurse -Force\" ]))") ] }
  let powershell_ri_alias_force_is_dangerous () : scenario =
    { name = "powershell_ri_alias_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"pwsh\", \"-Command\", \"ri test -Force\" ]))") ] }
  let powershell_remove_item_without_force_is_not_flagged () : scenario =
    { name = "powershell_remove_item_without_force_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Remove-Item test\" ]))") ] }
  let cmd_del_force_is_dangerous () : scenario =
    { name = "cmd_del_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"del\", \"/f\", \"test.txt\" ]))") ] }
  let cmd_erase_force_is_dangerous () : scenario =
    { name = "cmd_erase_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"erase\", \"/f\", \"test.txt\" ]))") ] }
  let cmd_del_without_force_is_not_flagged () : scenario =
    { name = "cmd_del_without_force_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"del\", \"test.txt\" ]))") ] }
  let cmd_rd_recursive_is_dangerous () : scenario =
    { name = "cmd_rd_recursive_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"rd\", \"/s\", \"/q\", \"test\" ]))") ] }
  let cmd_rd_without_quiet_is_not_flagged () : scenario =
    { name = "cmd_rd_without_quiet_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"rd\", \"/s\", \"test\" ]))") ] }
  let cmd_rmdir_recursive_is_dangerous () : scenario =
    { name = "cmd_rmdir_recursive_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"rmdir\", \"/s\", \"/q\", \"test\" ]))") ] }
  let powershell_remove_item_path_recurse_force_is_dangerous () : scenario =
    { name = "powershell_remove_item_path_recurse_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Remove-Item -Path 'test' -Recurse -Force\" ]))") ] }
  let powershell_remove_item_force_with_semicolon_is_dangerous () : scenario =
    { name = "powershell_remove_item_force_with_semicolon_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Remove-Item test -Force; Write-Host done\" ]))") ] }
  let powershell_remove_item_force_inside_block_is_dangerous () : scenario =
    { name = "powershell_remove_item_force_inside_block_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"if ($true) { Remove-Item test -Force}\" ]))") ] }
  let powershell_remove_item_force_inside_brackets_is_dangerous () : scenario =
    { name = "powershell_remove_item_force_inside_brackets_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"[void]( Remove-Item test -Force)]\" ]))") ] }
  let cmd_del_path_containing_f_is_not_flagged () : scenario =
    { name = "cmd_del_path_containing_f_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"del\", \"C:/foo/bar.txt\" ]))") ] }
  let cmd_rd_path_containing_s_is_not_flagged () : scenario =
    { name = "cmd_rd_path_containing_s_is_not_flagged";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"rd\", \"C:/source\" ]))") ] }
  let cmd_bypass_chained_del_is_dangerous () : scenario =
    { name = "cmd_bypass_chained_del_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo\", \"hello\", \"&\", \"del\", \"/f\", \"file.txt\" ]))") ] }
  let powershell_chained_no_space_is_dangerous () : scenario =
    { name = "powershell_chained_no_space_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Write-Host hi;Remove-Item -Force C:\\\\tmp\" ]))") ] }
  let powershell_comma_separated_is_dangerous () : scenario =
    { name = "powershell_comma_separated_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"del,-Force,C:\\\\foo\" ]))") ] }
  let cmd_echo_del_is_not_dangerous () : scenario =
    { name = "cmd_echo_del_is_not_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo\", \"del\", \"/f\" ]))") ] }
  let cmd_del_single_string_argument_is_dangerous () : scenario =
    { name = "cmd_del_single_string_argument_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"del /f file.txt\" ]))") ] }
  let cmd_del_chained_single_string_argument_is_dangerous () : scenario =
    { name = "cmd_del_chained_single_string_argument_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo hello & del /f file.txt\" ]))") ] }
  let cmd_chained_no_space_del_is_dangerous () : scenario =
    { name = "cmd_chained_no_space_del_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo hi&del /f file.txt\" ]))") ] }
  let cmd_chained_andand_no_space_del_is_dangerous () : scenario =
    { name = "cmd_chained_andand_no_space_del_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo hi&&del /f file.txt\" ]))") ] }
  let cmd_chained_oror_no_space_del_is_dangerous () : scenario =
    { name = "cmd_chained_oror_no_space_del_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo hi||del /f file.txt\" ]))") ] }
  let cmd_start_url_single_string_is_dangerous () : scenario =
    { name = "cmd_start_url_single_string_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"start https://example.com\" ]))") ] }
  let cmd_chained_no_space_rmdir_is_dangerous () : scenario =
    { name = "cmd_chained_no_space_rmdir_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"echo hi&rmdir /s /q testdir\" ]))") ] }
  let cmd_del_force_uppercase_flag_is_dangerous () : scenario =
    { name = "cmd_del_force_uppercase_flag_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", \"DEL\", \"/F\", \"file.txt\" ]))") ] }
  let cmdexe_r_del_force_is_dangerous () : scenario =
    { name = "cmdexe_r_del_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd.exe\", \"/r\", \"del\", \"/f\", \"file.txt\" ]))") ] }
  let cmd_start_quoted_url_single_string_is_dangerous () : scenario =
    { name = "cmd_start_quoted_url_single_string_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", r#\"start \"https://example.com\"\"# ]))") ] }
  let cmd_start_title_then_url_is_dangerous () : scenario =
    { name = "cmd_start_title_then_url_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"cmd\", \"/c\", r#\"start \"\" https://example.com\"# ]))") ] }
  let powershell_rm_alias_force_is_dangerous () : scenario =
    { name = "powershell_rm_alias_force_is_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"rm test -Force\" ]))") ] }
  let powershell_benign_force_separate_command_is_not_dangerous () : scenario =
    { name = "powershell_benign_force_separate_command_is_not_dangerous";
      source = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_dangerous_command_windows"; "vec_str" ];
      steps = [ (Assert, "!is_dangerous_command_windows(&vec_str(&[ \"powershell\", \"-Command\", \"Get-ChildItem -Force; Remove-Item test\" ]))") ] }
end
module ShellCommandSrcPowershell = struct
  let extracts_basic_powershell_command () : scenario =
    { name = "extracts_basic_powershell_command";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "extract_powershell_command"; "expect" ];
      steps = [ (Expect, "extract"); (Assert_eq, "script, \"Write-Host hi\"") ] }
  let extracts_lowercase_flags () : scenario =
    { name = "extracts_lowercase_flags";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "extract_powershell_command"; "expect" ];
      steps = [ (Expect, "extract"); (Assert_eq, "script, \"Write-Host hi\"") ] }
  let extracts_full_path_powershell_command () : scenario =
    { name = "extracts_full_path_powershell_command";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "extract_powershell_command"; "expect" ];
      steps = [ (Expect, "extract"); (Assert_eq, "script, \"Write-Host hi\"") ] }
  let extracts_with_noprofile_and_alias () : scenario =
    { name = "extracts_with_noprofile_and_alias";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "extract_powershell_command"; "expect" ];
      steps = [ (Expect, "extract");
        (Assert_eq, "script, \"Get-ChildItem | Select-String foo\"") ] }
  let parses_powershell_command_chains_and_preserves_windows_paths () : scenario =
    { name = "parses_powershell_command_chains_and_preserves_windows_paths";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_powershell_script_into_plain_commands"; "to_string" ];
      steps = [ (Assert_eq, "parse_powershell_script_into_plain_commands(r\"echo safe && Remove-Item C:\\important\"), Some(vec![ vec![\"echo\".to_string(), \"safe\".to_string()], vec![\"Remove-Item\".to_string(), r\"C:\\important\".to_string()], ]),") ] }
  let prefixes_powershell_command_with_best_effort_utf8 () : scenario =
    { name = "prefixes_powershell_command_with_best_effort_utf8";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "prefix_powershell_script_with_utf8" ];
      steps = [ (Assert_eq, "prefixed, vec![ \"powershell\".to_string(), \"-Command\".to_string(), format!(\"{UTF8_OUTPUT_PREFIX}Write-Host hi\"), ]") ] }
  let does_not_duplicate_utf8_prefix () : scenario =
    { name = "does_not_duplicate_utf8_prefix";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "prefix_powershell_script_with_utf8" ];
      steps = [ (Assert_eq, "prefix_powershell_script_with_utf8(&cmd), cmd") ] }
  let parses_plain_powershell_commands () : scenario =
    { name = "parses_plain_powershell_commands";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_powershell_command_into_plain_commands"; "to_string"; "expect" ];
      steps = [ (Expect, "parse");
        (Assert_eq, "commands, vec![vec![\"echo\".to_string(), \"hi\".to_string()]]") ] }
  let parses_multiple_plain_powershell_commands () : scenario =
    { name = "parses_multiple_plain_powershell_commands";
      source = "shell-command/src/powershell.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_powershell_command_into_plain_commands"; "to_string"; "expect" ];
      steps = [ (Expect, "parse");
        (Assert_eq, "commands, vec![ vec![\"Write-Output\".to_string(), \"foo\".to_string()], vec![\"Measure-Object\".to_string()], ]") ] }
end
module ShellCommandSrcShellDetect = struct
  let windows_shell_tracks_powershell_installation_and_removal () : scenario =
    { name = "windows_shell_tracks_powershell_installation_and_removal";
      source = "shell-command/src/shell_detect.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "is_desktop_powershell_path"; "new"; "path"; "join";
        "default_user_shell_from_path"; "clone"; "copy"; "current_exe";
        "detect_shell_type"; "remove_file" ];
      steps = [ (Assert, "!is_desktop_powershell_path(std::path::Path::new(path))");
        (Assert_eq, "default_user_shell_from_path(Some(path.clone())), fallback");
        (Assert_eq, "default_user_shell_from_path(Some(path.clone())), fallback");
        (Assert_eq, "detect_shell_type(&path), Some(ShellType::PowerShell)");
        (Assert_eq, "default_user_shell_from_path(Some(path.clone())), DetectedShell { shell_type: ShellType::PowerShell, shell_path: path.clone(), }");
        (Assert_eq, "default_user_shell_from_path(Some(path)), fallback") ] }
  let elevated_sandbox_filter_rejects_store_and_script_powershell_paths () : scenario =
    { name = "elevated_sandbox_filter_rejects_store_and_script_powershell_paths";
      source = "shell-command/src/shell_detect.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "is_windows_sandbox_compatible_powershell_path"; "new" ];
      steps = [ (Assert, "!is_windows_sandbox_compatible_powershell_path( std::path::Path::new(path) )");
        (Assert, "is_windows_sandbox_compatible_powershell_path( std::path::Path::new(path) )") ] }
  let elevated_sandbox_filter_preserves_ordered_fallback () : scenario =
    { name = "elevated_sandbox_filter_preserves_ordered_fallback";
      source = "shell-command/src/shell_detect.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "clone"; "into_iter"; "find";
        "is_windows_sandbox_compatible_powershell_path" ];
      steps = [ (Assert_eq, "found, Some(portable)") ] }
  let test_detect_shell_type () : scenario =
    { name = "test_detect_shell_type";
      source = "shell-command/src/shell_detect.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "detect_shell_type"; "from" ];
      steps = [ (Assert_eq, "detect_shell_type(PathBuf::from(\"zsh\")), Some(ShellType::Zsh)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"bash\")), Some(ShellType::Bash)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"pwsh\")), Some(ShellType::PowerShell)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"powershell\")), Some(ShellType::PowerShell)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"fish\")), None");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"other\")), None");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"/bin/zsh\")), Some(ShellType::Zsh)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"/bin/bash\")), Some(ShellType::Bash)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"/usr/bin/bash\")), Some(ShellType::Bash)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"powershell.exe\")), Some(ShellType::PowerShell)");
        (Assert_eq, "detect_shell_type(PathBuf::from(if cfg!(windows) { \"C:\\\\windows\\\\System32\\\\WindowsPowerShell\\\\v1.0\\\\powershell.exe\" } else { \"/usr/local/bin/pwsh\" })), Some(ShellType::PowerShell)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"pwsh.exe\")), Some(ShellType::PowerShell)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"/usr/local/bin/pwsh\")), Some(ShellType::PowerShell)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"/bin/sh\")), Some(ShellType::Sh)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"sh\")), Some(ShellType::Sh)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"cmd\")), Some(ShellType::Cmd)");
        (Assert_eq, "detect_shell_type(PathBuf::from(\"cmd.exe\")), Some(ShellType::Cmd)") ] }
end
module ShellCommandSrcShellSnapshotTests = struct
  let empty_snapshot_credentials () : scenario =
    { name = "empty_snapshot_credentials";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
  let snapshot_script () : scenario =
    { name = "snapshot_script";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "snapshot_capture_script" ];
      steps = [] }
  let snapshot_capture_requires_marker_and_complete_records () : scenario =
    { name = "snapshot_capture_requires_marker_and_complete_records";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse"; "as_bytes"; "is_none" ];
      steps = [ (Assert, "CapturedSnapshot::parse(ShellType::Bash, captured.as_bytes()).is_none()") ] }
  let snapshot_capture_selects_declarations_and_environment () : scenario =
    { name = "snapshot_capture_selects_declarations_and_environment";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "new"; "exists"; "snapshot_capture_script"; "unwrap";
        "args"; "env_clear"; "env"; "path"; "output"; "success"; "parse";
        "iter"; "any"; "split"; "from"; "to_string";
        "prepare_snapshot_credentials"; "empty_snapshot_credentials"; "expect" ];
      steps = [ (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert_eq, "( captured .exports .iter() .any(|export| export.key == \"APP_SETTING\"), captured .environment .split(|byte| *byte == 0) .any(|entry| entry == b\"APP_SETTING=value\"), ), (declarations, environment), \"{shell}\"");
        (Expect, "metadata is not a credential");
        (Assert, "!snapshot.contains(\"CODEX_THREAD_ID\"), \"{shell}: {snapshot}\"");
        (Assert, "!snapshot.contains(\"CODEX_TOOL_CALL_ID\"), \"{shell}: {snapshot}\"");
        (Assert, "replay.status.success(), \"{shell}: {replay:?}\"");
        (Assert_eq, "replay.stdout, b\"current-thread|current-call|value\", \"{shell}\"") ] }
  let bash_snapshot_filters_invalid_exports () : scenario =
    { name = "bash_snapshot_filters_invalid_exports";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "arg"; "snapshot_script"; "expect"; "env"; "output"; "success";
        "captured_script"; "from_utf8"; "contains" ];
      steps = [ (Expect, "bash supports snapshots");
        (Assert, "output.status.success()");
        (Assert, "stdout.contains(\"VALID_NAME\")");
        (Assert, "!stdout.contains(\"PWD=/tmp/stale\")");
        (Assert, "!stdout.contains(\"NEXTEST_BIN_EXE_codex-write-config-schema\")");
        (Assert, "!stdout.contains(\"BAD-NAME\")") ] }
  let bash_snapshot_preserves_multiline_exports () : scenario =
    { name = "bash_snapshot_preserves_multiline_exports";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "arg"; "snapshot_script"; "expect"; "env"; "output"; "success";
        "captured_script"; "from_utf8"; "contains"; "tempdir"; "path"; "join";
        "as_bytes"; "from_utf8_lossy" ];
      steps = [ (Expect, "bash supports snapshots");
        (Assert, "output.status.success()");
        (Assert, "stdout.contains(\"MULTILINE_CERT=\") || stdout.contains(\"MULTILINE_CERT\"), \"snapshot should include the multiline export name\"");
        (Assert, "validate.status.success(), \"snapshot validation failed: {}\", String::from_utf8_lossy(&validate.stderr)") ] }
  let snapshot_environment_preserves_native_path_exports_and_shell_level () : scenario =
    { name = "snapshot_environment_preserves_native_path_exports_and_shell_level";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "new"; "exists"; "args"; "env_clear"; "env"; "path";
        "output"; "run"; "snapshot_capture_script"; "unwrap"; "success";
        "parse"; "split"; "filter"; "starts_with"; "map"; "metadata" ];
      steps = [ (Assert, "native.status.success() && output.status.success()");
        (Assert_eq, "metadata(captured.environment), metadata(&native.stdout), \"{shell}\"") ] }
  let sh_declarations_preserve_path_export_state () : scenario =
    { name = "sh_declarations_preserve_path_export_state";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "snapshot_capture_script"; "expect"; "cfg";
        "new"; "exists"; "args"; "env_clear"; "output"; "success";
        "captured_script"; "from_utf8"; "arg"; "as_bytes" ];
      steps = [ (Expect, "sh supports snapshots");
        (Assert, "captured.status.success(), \"capture failed: {captured:?}\"");
        (Assert, "restored.status.success(), \"replay failed: {restored:?}\"");
        (Assert_eq, "restored.stdout, expected.as_bytes(), \"{setup}\"") ] }
  let posix_startup_path_expansion_preserves_supported_forms () : scenario =
    { name = "posix_startup_path_expansion_preserves_supported_forms";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "posix_env_path_expansion_function"; "new"; "arg"; "env"; "output";
        "success"; "tempdir"; "path"; "join"; "display"; "to_string"; "envs";
        "from_utf8"; "as_os_str"; "env_remove"; "exists" ];
      steps = [ (Assert, "output.status.success(), \"snapshot failed: {output:?}\"");
        (Assert_eq, "output.stdout, b\"$MISSING\"");
        (Assert, "output.status.success(), \"snapshot failed: {output:?}\"");
        (Assert_eq, "String::from_utf8(output.stdout)?, startup.display().to_string(), \"ENV={env_value}\"");
        (Assert, "output.status.success(), \"snapshot failed: {output:?}\"");
        (Assert_eq, "String::from_utf8(output.stdout)?, default_startup_dir.join(\"startup.sh\").display().to_string()");
        (Assert, "output.status.success(), \"snapshot failed: {output:?}\"");
        (Assert, "!injected_marker.exists(), \"snapshot interpreted ENV as shell source\"") ] }
  let brokered_snapshots_filter_complete_multiline_exports () : scenario =
    { name = "brokered_snapshots_filter_complete_multiline_exports";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "new"; "exists"; "from"; "to_string"; "clone"; "remove";
        "snapshot_capture_script"; "expect"; "args"; "env_clear"; "envs";
        "env"; "output"; "success"; "from_utf8"; "parse"; "as_bytes";
        "unwrap"; "iter" ];
      steps = [ (Expect, "shell supports snapshots");
        (Assert, "captured.status.success(), \"{shell}: {captured:?}\"");
        (Assert_eq, "records .exports .iter() .filter(|export| export.key == \"name\") .count(), 1, \"{shell}: duplicate export record\"");
        (Assert_eq, "replayed.stdout, b\"unset\\nproduction\\n\", \"{shell}: {snapshot}\"");
        (Assert_eq, "replayed.status.code(), Some(1)");
        (Assert, "replayed.status.success(), \"{shell}: {replayed:?}\"");
        (Assert_eq, "replayed.stdout, format!(\"{value}\\0unset\\0kept\\0original name\\0original value\\0original escaped{function_value}{exported_setting}\").as_bytes(), \"{shell}: replay stderr: {}\", String::from_utf8_lossy(&replayed.stderr)") ] }
  let brokered_zsh_snapshot_preserves_tied_credential_aliases () : scenario =
    { name = "brokered_zsh_snapshot_preserves_tied_credential_aliases";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "tempdir"; "to_string"; "snapshot_capture_script";
        "unwrap"; "try_quote"; "from"; "clone"; "join"; "args"; "env_clear";
        "env"; "output"; "success"; "from_utf8"; "iter"; "map"; "replace";
        "rewrite_snapshot_credentials" ];
      steps = [ (Assert, "captured.status.success(), \"{captured:?}\"");
        (Expect, "tied export can be brokered");
        (Assert_eq, "rewritten.aliases, HashMap::from([(\"SERVICE_URLS\".to_string(), allowed[\"SERVICE_URLS\"].clone())])");
        (Assert, "!snapshot.contains(real)");
        (Assert, "replayed.status.success(), \"{replayed:?}\"");
        (Assert_eq, "replayed.stdout, format!( \"{scalar}\\0{}\\0{}\\0\", array.join(\"\\0\"), if rcquotes { \"on\" } else { \"off\" } ) .into_bytes()");
        (Assert, "captured.status.success(), \"{captured:?}\"");
        (Assert, "!original.contains_key(\"VENDOR_PASSWORD\")");
        (Expect, "source-less tied alias can be brokered");
        (Assert_eq, "rewritten.aliases, HashMap::new()");
        (Assert, "!snapshot.contains(real)");
        (Assert, "!snapshot.contains(dummy)");
        (Assert, "output.status.success(), \"{script}: {output:?}\"");
        (Assert_eq, "outputs[0], outputs[1], \"{binding}, {live:?}, {source:?}\"") ] }
  let brokered_snapshot_rejects_credentials_crossing_array_elements () : scenario =
    { name = "brokered_snapshot_rejects_credentials_crossing_array_elements";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "from"; "clone"; "split_at"; "parse"; "as_bytes";
        "unwrap"; "prepare_snapshot_credentials"; "new"; "replace"; "is_none" ];
      steps = [ (Assert, "prepared.is_none(), \"{captured_value}, {allowed_value}\"") ] }
  let zsh_literal_bytes_match_native_modifiers () : scenario =
    { name = "zsh_literal_bytes_match_native_modifiers";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "args"; "env_clear"; "output"; "success";
        "try_parse_shell"; "unwrap"; "root_node"; "named_child"; "walk";
        "children_by_field_name"; "last"; "literal_word_bytes" ];
      steps = [ (Assert, "native.status.success(), \"{word}: {native:?}\"");
        (Assert_eq, "decoded, native.stdout, \"{word}\"") ] }
  let brokered_snapshots_check_complete_alias_literals () : scenario =
    { name = "brokered_snapshots_check_complete_alias_literals";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "map"; "chain"; "detect_shell_type"; "unwrap";
        "new"; "exists"; "args"; "env_clear"; "env"; "output"; "success";
        "from_utf8"; "clone"; "rewrite_snapshot_credentials"; "replace";
        "is_some"; "literal_words"; "contains" ];
      steps = [ (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert_eq, "rewritten.is_some(), accepted, \"{shell}: {before}\"");
        (Assert_eq, "snapshot, before");
        (Assert, "replay.status.success(), \"{replay:?}\"");
        (Assert, "super::literals::literal_words(&snapshot, shell_type) .unwrap() .contains(&format!(\"helper={expected}\")), \"{shell}: {value:?}; {snapshot}\"") ] }
  let brokered_snapshots_check_prefixed_alias_declarations () : scenario =
    { name = "brokered_snapshots_check_prefixed_alias_declarations";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "try_quote"; "exists"; "into_iter"; "chain"; "then_some";
        "flatten"; "flat_map"; "map"; "args"; "env_clear"; "output";
        "success"; "from_utf8"; "contains"; "clone";
        "rewrite_snapshot_credentials"; "empty_snapshot_credentials";
        "replace"; "is_some" ];
      steps = [ (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert, "!original.contains(real), \"{shell}: {original}\"");
        (Assert_eq, "result.is_some(), !contains_credential || !creates_alias, \"{shell}, {prefix}: {snapshot}\"");
        (Assert_eq, "snapshot, original");
        (Assert, "replay.status.success(), \"{shell}, {prefix}: {replay:?}\"");
        (Assert_eq, "String::from_utf8(replay.stdout)?, real") ] }
  let brokered_snapshots_check_array_initializers_and_binary_literals () : scenario =
    { name = "brokered_snapshots_check_array_initializers_and_binary_literals";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "into_iter"; "map"; "chain"; "to_string";
        "rewrite_snapshot_credentials"; "empty_snapshot_credentials";
        "replace"; "is_some" ];
      steps = [ (Assert_eq, "result.is_some(), !contains_credential || !has_credential, \"{original}\"");
        (Assert_eq, "snapshot, original") ] }
  let brokered_sh_snapshots_inspect_the_captured_shell_dialect () : scenario =
    { name = "brokered_sh_snapshots_inspect_the_captured_shell_dialect";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "snapshot_capture_script"; "unwrap"; "exists"; "arg0"; "args";
        "env_clear"; "env"; "output"; "success"; "from_utf8"; "starts_with";
        "clone"; "rewrite_snapshot_credentials"; "empty_snapshot_credentials";
        "replace"; "is_some"; "captured_script" ];
      steps = [ (Assert, "capture.status.success(), \"{shell}: {capture:?}\"");
        (Assert_eq, "original.starts_with(super::BASH_SH_SNAPSHOT_HEADER), bash_backed");
        (Assert_eq, "result.is_some(), !bash_backed || !contains_credential, \"{shell}: {setup}\"");
        (Assert_eq, "snapshot, if result.is_some() { captured_script(ShellType::Sh, &original)? } else { original }");
        (Assert, "replay.status.success(), \"{shell}: {replay:?}\"");
        (Assert, "control.status.success(), \"{shell}: {control:?}\"");
        (Assert_eq, "replay.stdout, control.stdout") ] }
  let brokered_snapshots_check_native_quoting () : scenario =
    { name = "brokered_snapshots_check_native_quoting";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "extend"; "try_quote"; "push"; "into_iter"; "map";
        "chain"; "args"; "env_clear"; "output"; "success"; "from_utf8"; "len";
        "snapshot_capture_script"; "expect"; "env"; "contains"; "parse";
        "as_bytes" ];
      steps = [ (Assert, "native.status.success(), \"{shell}, {expression}: {native:?}\"");
        (Assert, "real.len() >= 16, \"{shell}, {expression}: {real:?}\"");
        (Expect, "zsh supports snapshots");
        (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert_eq, "result.is_some(), !contains_credential, \"{shell}, {expression}: {snapshot}\"");
        (Assert_eq, "snapshot, original");
        (Assert, "replay.status.success(), \"{shell}, {expression}: {snapshot}\\n{replay:?}\"");
        (Assert_eq, "String::from_utf8(replay.stdout)?, real") ] }
  let zsh_snapshot_checks_functions_before_restoring_quote_options () : scenario =
    { name = "zsh_snapshot_checks_functions_before_restoring_quote_options";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "tempdir"; "from"; "to_string";
        "snapshot_capture_script"; "expect"; "split_at"; "len"; "path";
        "join"; "args"; "arg"; "env_clear"; "envs"; "env"; "output";
        "success"; "from_utf8"; "rewrite_snapshot_credentials" ];
      steps = [ (Expect, "zsh supports snapshots");
        (Assert, "output.status.success(), \"{output:?}\"");
        (Assert_eq, "rewritten.is_some(), accepted, \"{option}: {snapshot}\"");
        (Assert, "replay.status.success(), \"{replay:?}\"");
        (Assert_eq, "String::from_utf8(replay.stdout)?, value") ] }
  let zsh_snapshot_checks_deferred_quote_modes () : scenario =
    { name = "zsh_snapshot_checks_deferred_quote_modes";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "tempdir"; "snapshot_capture_script"; "expect";
        "path"; "join"; "args"; "arg"; "env_clear"; "env"; "output";
        "success"; "captured_script"; "from_utf8"; "literal_words";
        "contains"; "to_string" ];
      steps = [ (Expect, "zsh supports snapshots");
        (Assert, "output.status.success(), \"{output:?}\"");
        (Assert, "replay.status.success(), \"{replay:?}\"");
        (Assert_eq, "String::from_utf8(replay.stdout)?, real");
        (Assert, "super::literals::literal_words(&snapshot, ShellType::Zsh) .expect(\"valid snapshot\") .contains(&real.to_string()), \"runtime literal was not checked: {snapshot}\"");
        (Expect, "valid snapshot") ] }
  let zsh_snapshot_checks_rcquotes_without_changing_alias_behavior () : scenario =
    { name = "zsh_snapshot_checks_rcquotes_without_changing_alias_behavior";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "tempdir"; "from"; "to_string";
        "snapshot_capture_script"; "expect"; "args"; "env_clear"; "envs";
        "env"; "path"; "output"; "success"; "from_utf8";
        "rewrite_snapshot_credentials"; "replace"; "is_some"; "join"; "arg" ];
      steps = [ (Expect, "zsh supports snapshots");
        (Assert, "output.status.success(), \"{output:?}\"");
        (Assert_eq, "rewritten.is_some(), accepted, \"{option}, {alias}: {snapshot}\"");
        (Assert, "replay.status.success(), \"{replay:?}\"");
        (Assert_eq, "String::from_utf8(replay.stdout)?, format!(\"{value}\\n{option_value}\\n\")") ] }
  let brokered_snapshots_check_static_fragments_next_to_expansions () : scenario =
    { name = "brokered_snapshots_check_static_fragments_next_to_expansions";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "new"; "exists"; "into_iter"; "chain";
        "then_some"; "flatten"; "args"; "env_clear"; "env"; "output";
        "success"; "from_utf8"; "clone"; "rewrite_snapshot_credentials";
        "detect_shell_type"; "unwrap"; "empty_snapshot_credentials" ];
      steps = [ (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert_eq, "result.is_some(), accepted, \"{shell}: {original}\"");
        (Assert_eq, "snapshot, original");
        (Assert, "replay.status.success(), \"{shell}: {replay:?}\"");
        (Assert, "native.status.success(), \"{shell}: {native:?}\"");
        (Assert_eq, "replay.stdout, native.stdout, \"{shell}: {body}\"");
        (Assert_eq, "native.stdout, real.as_bytes(), \"{body}\"") ] }
  let brokered_bash_snapshot_does_not_rewrite_function_syntax () : scenario =
    { name = "brokered_bash_snapshot_does_not_rewrite_function_syntax";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "new"; "arg"; "snapshot_capture_script";
        "expect"; "env_clear"; "env"; "output"; "success"; "from_utf8";
        "from"; "to_string"; "rewrite_snapshot_credentials"; "contains";
        "replace"; "is_none" ];
      steps = [ (Expect, "bash supports snapshots");
        (Assert, "output.status.success()");
        (Assert, "snapshot_is_safe.is_none()");
        (Assert, "snapshot.contains(real)");
        (Assert, "snapshot.contains(credential_shaped_function)") ] }
  let brokered_zsh_tied_alias_respects_policy_override () : scenario =
    { name = "brokered_zsh_tied_alias_respects_policy_override";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "to_string"; "snapshot_capture_script"; "unwrap";
        "into_iter"; "flat_map"; "args"; "env_clear"; "env"; "output";
        "success"; "from_utf8"; "from"; "as_slice"; "remove"; "iter"; "map";
        "clone"; "replace" ];
      steps = [ (Assert, "output.status.success(), \"{output:?}\"");
        (Expect, "policy override keeps the tied alias usable");
        (Assert_eq, "prepared.aliases, if source_present { configured } else { HashMap::new() }");
        (Assert, "!snapshot.contains(real)");
        (Assert, "output.status.success(), \"{output:?}\"");
        (Assert_eq, "outputs[0], outputs[1]") ] }
  let brokered_snapshot_alias_values_follow_allowed_credential_overrides () : scenario =
    { name = "brokered_snapshot_alias_values_follow_allowed_credential_overrides";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "new"; "as_slice"; "remove";
        "rewrite_snapshot_credentials"; "replace"; "map" ];
      steps = [ (Assert_eq, "prepared.map(|rewrite| (rewrite.script, rewrite.aliases, rewrite.rejected_alias_keys)), Some(expected),") ] }
  let brokered_short_alias_respects_policy_override () : scenario =
    { name = "brokered_short_alias_respects_policy_override";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "from"; "clone"; "extend";
        "rewrite_snapshot_credentials"; "replace"; "expect"; "contains";
        "new"; "args"; "env_clear"; "output"; "success"; "as_bytes" ];
      steps = [ (Expect, "policy override keeps short aliases usable");
        (Assert_eq, "prepared.aliases, configured");
        (Assert, "!snapshot.contains(real)");
        (Assert, "!snapshot.contains(captured)");
        (Assert, "output.status.success(), \"{output:?}\"");
        (Assert_eq, "output.stdout, replacement.as_bytes()") ] }
  let brokered_snapshot_aliases_follow_captured_dummies () : scenario =
    { name = "brokered_snapshot_aliases_follow_captured_dummies";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "clone"; "insert";
        "rewrite_snapshot_credentials"; "new"; "replace"; "expect"; "args";
        "env_clear"; "env"; "output"; "success"; "as_bytes"; "exists";
        "snapshot_capture_script"; "unwrap"; "envs"; "from_utf8" ];
      steps = [ (Expect, "captured dummy aliases should be rewritten");
        (Assert_eq, "rewrite.aliases, HashMap::from([ (\"AUTH_HEADER\".to_string(), format!(\"Bearer {dummy}\")), (\"READONLY_HEADER\".to_string(), format!(\"Bearer {dummy}\")), ])");
        (Assert, "replay.status.success(), \"{replay:?}\"");
        (Assert_eq, "replay.stdout, format!(\"Bearer {real}\\nBearer {real}\").as_bytes()");
        (Assert, "capture_output.status.success(), \"{capture_output:?}\"");
        (Expect, "omitted readonly exports retain their alias metadata");
        (Assert_eq, "rewritten.aliases, rewrite.aliases");
        (Assert, "replay.status.success(), \"{replay:?}\"");
        (Assert_eq, "replay.stdout, format!(\"Bearer {real}\").as_bytes()") ] }
  let brokered_snapshot_rejects_shell_escaped_credentials () : scenario =
    { name = "brokered_snapshot_rejects_shell_escaped_credentials";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "replace"; "clone"; "rewrite_snapshot_credentials";
        "empty_snapshot_credentials"; "new"; "is_none" ];
      steps = [ (Assert, "snapshot_is_safe.is_none()");
        (Assert_eq, "snapshot, original") ] }
  let zsh_snapshot_restores_tied_path () : scenario =
    { name = "zsh_snapshot_restores_tied_path";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "display"; "new"; "arg"; "snapshot_script";
        "expect"; "env_clear"; "env"; "output"; "success"; "captured_script";
        "from_utf8"; "trim_end"; "lines"; "any"; "starts_with" ];
      steps = [ (Expect, "zsh supports snapshots");
        (Assert, "snapshot.status.success()");
        (Assert, "restored.status.success()");
        (Assert_eq, "String::from_utf8(restored.stdout)?.trim_end(), expected_path");
        (Assert, "snapshot .lines() .any(|line| line.starts_with(\"export -UT PATH path=\")), \"snapshot should capture the tied PATH export\"");
        (Expect, "zsh supports snapshots");
        (Assert, "readonly_snapshot.status.success()");
        (Assert, "readonly_restored.status.success()");
        (Assert_eq, "String::from_utf8(readonly_restored.stdout)?.trim_end(), \"/codex-path:/usr/bin:/bin\"");
        (Assert, "!readonly_snapshot .lines() .any(|line| line.starts_with(\"export -rT PATH path=\")), \"snapshot should not capture the readonly tied PATH export\"") ] }
  let rewrite_snapshot_credentials () : scenario =
    { name = "rewrite_snapshot_credentials";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "contains"; "clone"; "parse"; "as_bytes";
        "prepare_snapshot_credentials"; "strip_prefix"; "to_string" ];
      steps = [] }
  let captured_script () : scenario =
    { name = "captured_script";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "parse"; "as_bytes"; "context"; "render_script"; "default" ];
      steps = [] }
  let streamed_snapshot_preserves_alias_and_option_parse_order () : scenario =
    { name = "streamed_snapshot_preserves_alias_and_option_parse_order";
      source = "shell-command/src/shell_snapshot_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "exists"; "tempdir"; "snapshot_source_capture_script";
        "snapshot_capture_script"; "unwrap"; "args"; "output"; "success";
        "parse"; "path"; "join"; "render_state"; "arg"; "from_utf8_lossy";
        "contains"; "ends_with"; "push" ];
      steps = [ (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert, "output.status.success(), \"{shell}: {output:?}\"");
        (Assert, "String::from_utf8_lossy(&output.stdout).contains(\"snapshot_alias=\")");
        (Assert, "String::from_utf8_lossy(&output.stdout).ends_with(expected)");
        (Assert_eq, "results[0], results[1], \"{shell}\"");
        (Assert_eq, "results[0], results[2], \"{shell}\"") ] }
end
let all_scenarios : scenario list =
  [ ShellCommandSrcBash.accepts_single_simple_command ();
    ShellCommandSrcBash.accepts_multiple_commands_with_allowed_operators ();
    ShellCommandSrcBash.extracts_double_and_single_quoted_strings ();
    ShellCommandSrcBash.accepts_double_quoted_strings_with_newlines ();
    ShellCommandSrcBash.accepts_mixed_quote_concatenation ();
    ShellCommandSrcBash.rejects_double_quoted_strings_with_expansions ();
    ShellCommandSrcBash.accepts_numbers_as_words ();
    ShellCommandSrcBash.rejects_parentheses_and_subshells ();
    ShellCommandSrcBash.rejects_redirections_and_unsupported_operators ();
    ShellCommandSrcBash.rejects_command_and_process_substitutions_and_expansions ();
    ShellCommandSrcBash.rejects_runtime_expansion_in_plain_words ();
    ShellCommandSrcBash.preserves_quoted_literals ();
    ShellCommandSrcBash.rejects_double_quoted_escapes ();
    ShellCommandSrcBash.rejects_variable_assignment_prefix ();
    ShellCommandSrcBash.rejects_trailing_operator_parse_error ();
    ShellCommandSrcBash.rejects_empty_command_position_with_leading_operator ();
    ShellCommandSrcBash.rejects_empty_command_position_with_double_separator ();
    ShellCommandSrcBash.rejects_empty_command_position_with_empty_pipeline_segment ();
    ShellCommandSrcBash.parse_zsh_lc_plain_commands ();
    ShellCommandSrcBash.accepts_concatenated_flag_and_value ();
    ShellCommandSrcBash.accepts_concatenated_flag_with_single_quotes ();
    ShellCommandSrcBash.rejects_concatenation_with_variable_substitution ();
    ShellCommandSrcBash.rejects_concatenation_with_command_substitution ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.vec_str ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.rm_rf_is_dangerous ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.rm_f_is_dangerous ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.forced_rm_variants_are_dangerous ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.deeply_nested_command_wrappers_fail_closed ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.forced_rm_in_complex_shell_syntax_is_dangerous ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.non_forced_or_non_literal_rm_is_not_dangerous ();
    ShellCommandSrcCommandSafetyIsDangerousCommand.direct_powershell_words_return_other_match_on_windows ();
    ShellCommandSrcCommandSafetyPowershellTreeSitterTests.lowers_compact_literal_fixture ();
    ShellCommandSrcCommandSafetyPowershellTreeSitterTests.rejects_requires_directives ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.vec_str ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_start_process_url_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_start_process_url_with_trailing_semicolon_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_start_process_mixed_case_urls_are_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_start_process_local_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_start_with_url_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.msedge_with_url_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.explorer_with_directory_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_recurse_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_ri_alias_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_without_force_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_del_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_erase_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_del_without_force_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_rd_recursive_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_rd_without_quiet_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_rmdir_recursive_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_path_recurse_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_force_with_semicolon_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_force_inside_block_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_remove_item_force_inside_brackets_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_del_path_containing_f_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_rd_path_containing_s_is_not_flagged ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_bypass_chained_del_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_chained_no_space_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_comma_separated_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_echo_del_is_not_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_del_single_string_argument_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_del_chained_single_string_argument_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_chained_no_space_del_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_chained_andand_no_space_del_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_chained_oror_no_space_del_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_start_url_single_string_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_chained_no_space_rmdir_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_del_force_uppercase_flag_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmdexe_r_del_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_start_quoted_url_single_string_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.cmd_start_title_then_url_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_rm_alias_force_is_dangerous ();
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.powershell_benign_force_separate_command_is_not_dangerous ();
    ShellCommandSrcPowershell.extracts_basic_powershell_command ();
    ShellCommandSrcPowershell.extracts_lowercase_flags ();
    ShellCommandSrcPowershell.extracts_full_path_powershell_command ();
    ShellCommandSrcPowershell.extracts_with_noprofile_and_alias ();
    ShellCommandSrcPowershell.parses_powershell_command_chains_and_preserves_windows_paths ();
    ShellCommandSrcPowershell.prefixes_powershell_command_with_best_effort_utf8 ();
    ShellCommandSrcPowershell.does_not_duplicate_utf8_prefix ();
    ShellCommandSrcPowershell.parses_plain_powershell_commands ();
    ShellCommandSrcPowershell.parses_multiple_plain_powershell_commands ();
    ShellCommandSrcShellDetect.windows_shell_tracks_powershell_installation_and_removal ();
    ShellCommandSrcShellDetect.elevated_sandbox_filter_rejects_store_and_script_powershell_paths ();
    ShellCommandSrcShellDetect.elevated_sandbox_filter_preserves_ordered_fallback ();
    ShellCommandSrcShellDetect.test_detect_shell_type ();
    ShellCommandSrcShellSnapshotTests.empty_snapshot_credentials ();
    ShellCommandSrcShellSnapshotTests.snapshot_script ();
    ShellCommandSrcShellSnapshotTests.snapshot_capture_requires_marker_and_complete_records ();
    ShellCommandSrcShellSnapshotTests.snapshot_capture_selects_declarations_and_environment ();
    ShellCommandSrcShellSnapshotTests.bash_snapshot_filters_invalid_exports ();
    ShellCommandSrcShellSnapshotTests.bash_snapshot_preserves_multiline_exports ();
    ShellCommandSrcShellSnapshotTests.snapshot_environment_preserves_native_path_exports_and_shell_level ();
    ShellCommandSrcShellSnapshotTests.sh_declarations_preserve_path_export_state ();
    ShellCommandSrcShellSnapshotTests.posix_startup_path_expansion_preserves_supported_forms ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshots_filter_complete_multiline_exports ();
    ShellCommandSrcShellSnapshotTests.brokered_zsh_snapshot_preserves_tied_credential_aliases ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshot_rejects_credentials_crossing_array_elements ();
    ShellCommandSrcShellSnapshotTests.zsh_literal_bytes_match_native_modifiers ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshots_check_complete_alias_literals ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshots_check_prefixed_alias_declarations ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshots_check_array_initializers_and_binary_literals ();
    ShellCommandSrcShellSnapshotTests.brokered_sh_snapshots_inspect_the_captured_shell_dialect ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshots_check_native_quoting ();
    ShellCommandSrcShellSnapshotTests.zsh_snapshot_checks_functions_before_restoring_quote_options ();
    ShellCommandSrcShellSnapshotTests.zsh_snapshot_checks_deferred_quote_modes ();
    ShellCommandSrcShellSnapshotTests.zsh_snapshot_checks_rcquotes_without_changing_alias_behavior ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshots_check_static_fragments_next_to_expansions ();
    ShellCommandSrcShellSnapshotTests.brokered_bash_snapshot_does_not_rewrite_function_syntax ();
    ShellCommandSrcShellSnapshotTests.brokered_zsh_tied_alias_respects_policy_override ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshot_alias_values_follow_allowed_credential_overrides ();
    ShellCommandSrcShellSnapshotTests.brokered_short_alias_respects_policy_override ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshot_aliases_follow_captured_dummies ();
    ShellCommandSrcShellSnapshotTests.brokered_snapshot_rejects_shell_escaped_credentials ();
    ShellCommandSrcShellSnapshotTests.zsh_snapshot_restores_tied_path ();
    ShellCommandSrcShellSnapshotTests.rewrite_snapshot_credentials ();
    ShellCommandSrcShellSnapshotTests.captured_script ();
    ShellCommandSrcShellSnapshotTests.streamed_snapshot_preserves_alias_and_option_parse_order () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
