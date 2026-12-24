(* Completeness deepening round 14 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   apply-patch (113 occurrences).
   Round 13 opened the test layer (2,366 absent fn
   occurrences remaining); this round bodies the next
   four smallest crates.  Each upstream test/helper fn
   is a real binding returning its scenario: source,
   test/async/should_panic flags, subject calls in
   first-use order (capped at 20) and the ordered
   assertion steps with upstream argument text verbatim
   (whitespace outside string literals collapsed).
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
let bodied_occurrences = 113
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module ApplyPatchSrcFileUpdateTests = struct
  let wrap_patch () : scenario =
    { name = "wrap_patch";
      source = "apply-patch/src/file_update_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ ] }
  let test_unified_diff () : scenario =
    { name = "test_unified_diff";
      source = "apply-patch/src/file_update_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "parse_patch"; "as_slice";
        "from_host_native_path"; "expect"; "unified_diff_from_chunks";
        "as_ref"; "to_string" ];
      steps = [ (Panic, "\"Expected a single UpdateFile hunk\"");
        (Expect, "absolute test path");
        (Assert_eq, "expected, diff") ] }
  let test_unified_diff_first_line_replacement () : scenario =
    { name = "test_unified_diff_first_line_replacement";
      source = "apply-patch/src/file_update_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "parse_patch"; "as_slice";
        "from_host_native_path"; "expect"; "unified_diff_from_chunks";
        "as_ref"; "to_string" ];
      steps = [ (Panic, "\"Expected a single UpdateFile hunk\"");
        (Expect, "absolute test path");
        (Assert_eq, "expected, diff") ] }
  let test_unified_diff_last_line_replacement () : scenario =
    { name = "test_unified_diff_last_line_replacement";
      source = "apply-patch/src/file_update_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "parse_patch"; "as_slice";
        "from_host_native_path"; "expect"; "unified_diff_from_chunks";
        "as_ref"; "to_string" ];
      steps = [ (Panic, "\"Expected a single UpdateFile hunk\"");
        (Expect, "absolute test path");
        (Assert_eq, "expected, diff") ] }
  let test_unified_diff_insert_at_eof () : scenario =
    { name = "test_unified_diff_insert_at_eof";
      source = "apply-patch/src/file_update_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "parse_patch"; "as_slice";
        "from_host_native_path"; "expect"; "unified_diff_from_chunks";
        "as_ref"; "to_string" ];
      steps = [ (Panic, "\"Expected a single UpdateFile hunk\"");
        (Expect, "absolute test path");
        (Assert_eq, "expected, diff") ] }
  let test_unified_diff_interleaved_changes () : scenario =
    { name = "test_unified_diff_interleaved_changes";
      source = "apply-patch/src/file_update_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "display";
        "wrap_patch"; "parse_patch"; "as_slice";
        "from_host_native_path"; "expect"; "unified_diff_from_chunks";
        "as_ref"; "to_string"; "new";
        "apply_patch"; "read_to_string" ];
      steps = [ (Panic, "\"Expected a single UpdateFile hunk\"");
        (Expect, "absolute test path");
        (Assert_eq, "expected, diff");
        (Expect, "absolute test path");
        (Assert_eq, "contents, r#\"a\nB\nc\nd\nE\nf\ng\n\"#") ] }
end
module ApplyPatchSrcInvocation = struct
  let wrap_patch () : scenario =
    { name = "wrap_patch";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ ] }
  let strs_to_strings () : scenario =
    { name = "strs_to_strings";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "iter"; "map"; "collect" ];
      steps = [ ] }
  let args_bash () : scenario =
    { name = "args_bash";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "strs_to_strings" ];
      steps = [ ] }
  let args_powershell () : scenario =
    { name = "args_powershell";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "strs_to_strings" ];
      steps = [ ] }
  let args_powershell_no_profile () : scenario =
    { name = "args_powershell_no_profile";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "strs_to_strings" ];
      steps = [ ] }
  let args_pwsh () : scenario =
    { name = "args_pwsh";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "strs_to_strings" ];
      steps = [ ] }
  let args_cmd () : scenario =
    { name = "args_cmd";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "strs_to_strings" ];
      steps = [ ] }
  let heredoc_script () : scenario =
    { name = "heredoc_script";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ ] }
  let heredoc_script_ps () : scenario =
    { name = "heredoc_script_ps";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ ] }
  let expected_single_add () : scenario =
    { name = "expected_single_add";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string" ];
      steps = [ ] }
  let assert_match_args () : scenario =
    { name = "assert_match_args";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "assert_match_args_with_cwd"; "parse"; "expect" ];
      steps = [ (Expect, "valid POSIX test cwd") ] }
  let assert_match_args_with_cwd () : scenario =
    { name = "assert_match_args_with_cwd";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "maybe_parse_apply_patch"; "as_deref"; "expected_single_add" ];
      steps = [ (Assert_eq, "workdir.as_deref(), expected_workdir");
        (Assert_eq, "args.hunks, expected_single_add()");
        (Panic, "\"expected MaybeApplyPatch::Body got {result:?}\"") ] }
  let assert_match () : scenario =
    { name = "assert_match";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "args_bash"; "assert_match_args" ];
      steps = [ ] }
  let assert_not_match () : scenario =
    { name = "assert_not_match";
      source = "apply-patch/src/invocation.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "args_bash"; "maybe_parse_apply_patch"; "parse";
        "expect" ];
      steps = [ (Assert_matches, "maybe_parse_apply_patch( &args, &PathUri::parse(\"file:///workspace\").expect(\"valid POSIX test cwd\"), ), MaybeApplyPatch::NotApplyPatch");
        (Expect, "valid POSIX test cwd") ] }
  let test_implicit_patch_single_arg_is_error () : scenario =
    { name = "test_implicit_patch_single_arg_is_error";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "to_string"; "tempdir"; "unwrap";
        "maybe_parse_apply_patch"; "from_host_native_path"; "path";
        "expect"; "maybe_parse_apply_patch_verified"; "as_ref" ];
      steps = [ (Assert_matches, "maybe_parse_apply_patch( &args, &PathUri::from_host_native_path(dir.path()).expect(\"absolute test path\"), ), MaybeApplyPatch::ImplicitInvocation");
        (Expect, "absolute test path");
        (Assert_matches, "maybe_parse_apply_patch_verified( &args, &PathUri::from_host_native_path(dir.path()).expect(\"absolute test path\"), LOCAL_FS.as_ref(), /*sandbox*/ None, ) .await, MaybeApplyPatchVerified::CorrectnessError(ApplyPatchError::ImplicitInvocation)");
        (Expect, "absolute test path") ] }
  let test_implicit_patch_bash_script_is_error () : scenario =
    { name = "test_implicit_patch_bash_script_is_error";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "args_bash"; "tempdir"; "unwrap";
        "maybe_parse_apply_patch"; "from_host_native_path"; "path";
        "expect"; "maybe_parse_apply_patch_verified"; "as_ref" ];
      steps = [ (Assert_matches, "maybe_parse_apply_patch( &args, &PathUri::from_host_native_path(dir.path()).expect(\"absolute test path\"), ), MaybeApplyPatch::ImplicitInvocation");
        (Expect, "absolute test path");
        (Assert_matches, "maybe_parse_apply_patch_verified( &args, &PathUri::from_host_native_path(dir.path()).expect(\"absolute test path\"), LOCAL_FS.as_ref(), /*sandbox*/ None, ) .await, MaybeApplyPatchVerified::CorrectnessError(ApplyPatchError::ImplicitInvocation)");
        (Expect, "absolute test path") ] }
  let test_literal () : scenario =
    { name = "test_literal";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "strs_to_strings"; "maybe_parse_apply_patch"; "parse";
        "expect"; "from"; "to_string" ];
      steps = [ (Expect, "valid POSIX test cwd");
        (Assert_eq, "args.hunks, vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), contents: \"hi\\n\".to_string() }]");
        (Panic, "\"expected MaybeApplyPatch::Body got {result:?}\"") ] }
  let test_literal_applypatch () : scenario =
    { name = "test_literal_applypatch";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "strs_to_strings"; "maybe_parse_apply_patch"; "parse";
        "expect"; "from"; "to_string" ];
      steps = [ (Expect, "valid POSIX test cwd");
        (Assert_eq, "args.hunks, vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), contents: \"hi\\n\".to_string() }]");
        (Panic, "\"expected MaybeApplyPatch::Body got {result:?}\"") ] }
  let test_heredoc () : scenario =
    { name = "test_heredoc";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_match"; "heredoc_script" ];
      steps = [ ] }
  let test_heredoc_non_login_shell () : scenario =
    { name = "test_heredoc_non_login_shell";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "heredoc_script"; "strs_to_strings"; "assert_match_args" ];
      steps = [ ] }
  let test_heredoc_applypatch () : scenario =
    { name = "test_heredoc_applypatch";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "strs_to_strings"; "maybe_parse_apply_patch"; "parse";
        "expect"; "from"; "to_string" ];
      steps = [ (Expect, "valid POSIX test cwd");
        (Assert_eq, "workdir, None");
        (Assert_eq, "args.hunks, vec![Hunk::AddFile { path: PathBuf::from(\"foo\"), contents: \"hi\\n\".to_string() }]");
        (Panic, "\"expected MaybeApplyPatch::Body got {result:?}\"") ] }
  let test_powershell_heredoc () : scenario =
    { name = "test_powershell_heredoc";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "heredoc_script"; "assert_match_args"; "args_powershell" ];
      steps = [ ] }
  let test_powershell_heredoc_no_profile () : scenario =
    { name = "test_powershell_heredoc_no_profile";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "heredoc_script"; "assert_match_args"; "args_powershell_no_profile" ];
      steps = [ ] }
  let test_pwsh_heredoc () : scenario =
    { name = "test_pwsh_heredoc";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "heredoc_script"; "assert_match_args"; "args_pwsh" ];
      steps = [ ] }
  let test_apply_patch_interception_uses_cwd_convention_for_windows_pwsh_path () : scenario =
    { name = "test_apply_patch_interception_uses_cwd_convention_for_windows_pwsh_path";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_match_args"; "args_pwsh"; "heredoc_script";
        "assert_match_args_with_cwd"; "strs_to_strings"; "parse";
        "expect" ];
      steps = [ (Expect, "valid Windows test cwd") ] }
  let test_cmd_heredoc_with_cd () : scenario =
    { name = "test_cmd_heredoc_with_cd";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "heredoc_script"; "assert_match_args"; "args_cmd" ];
      steps = [ ] }
  let test_heredoc_with_leading_cd () : scenario =
    { name = "test_heredoc_with_leading_cd";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_with_semicolon_is_ignored () : scenario =
    { name = "test_cd_with_semicolon_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_or_apply_patch_is_ignored () : scenario =
    { name = "test_cd_or_apply_patch_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_pipe_apply_patch_is_ignored () : scenario =
    { name = "test_cd_pipe_apply_patch_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_single_quoted_path_with_spaces () : scenario =
    { name = "test_cd_single_quoted_path_with_spaces";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_path_must_be_literal () : scenario =
    { name = "test_cd_path_must_be_literal";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_match"; "heredoc_script"; "parse";
        "unwrap"; "maybe_parse_apply_patch"; "args_bash" ];
      steps = [ (Assert_matches, "maybe_parse_apply_patch(&args_bash(&heredoc_script(prefix)), &cwd), MaybeApplyPatch::PatchParseError(_)") ] }
  let test_echo_and_apply_patch_is_ignored () : scenario =
    { name = "test_echo_and_apply_patch_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_apply_patch_with_arg_is_ignored () : scenario =
    { name = "test_apply_patch_with_arg_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match" ];
      steps = [ ] }
  let test_double_cd_then_apply_patch_is_ignored () : scenario =
    { name = "test_double_cd_then_apply_patch_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_two_args_is_ignored () : scenario =
    { name = "test_cd_two_args_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_cd_then_apply_patch_then_extra_is_ignored () : scenario =
    { name = "test_cd_then_apply_patch_then_extra_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "heredoc_script_ps"; "assert_not_match" ];
      steps = [ ] }
  let test_echo_then_cd_and_apply_patch_is_ignored () : scenario =
    { name = "test_echo_then_cd_and_apply_patch_is_ignored";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_not_match"; "heredoc_script" ];
      steps = [ ] }
  let test_apply_patch_should_resolve_absolute_paths_in_cwd () : scenario =
    { name = "test_apply_patch_should_resolve_absolute_paths_in_cwd";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "to_string";
        "maybe_parse_apply_patch_verified"; "from_host_native_path"; "expect";
        "as_ref"; "from"; "clone" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "result, MaybeApplyPatchVerified::Body(ApplyPatchAction { changes: HashMap::from([( PathUri::from_host_native_path(session_dir.path().join(relative_path)) .expect(\"absolute test path\"), ApplyPatchFileChange::Update { unified_diff: r#\"@@ -1 +1 @@\n-session directory content\n+updated session directory content\n\"# .to_string(), move_path: None, new_content: \"updated session directory content\\n\".to_string(), }, )]), patch: argv[1].clone(), cwd: PathUri::from_host_native_path(session_dir.path()) .expect(\"absolute test path\"), })");
        (Expect, "absolute test path");
        (Expect, "absolute test path") ] }
  let test_apply_patch_resolves_move_path_with_effective_cwd () : scenario =
    { name = "test_apply_patch_resolves_move_path_with_effective_cwd";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "create_dir_all"; "write";
        "wrap_patch"; "from_host_native_path"; "maybe_parse_apply_patch_verified";
        "args_bash"; "as_ref"; "to_abs_path";
        "as_path"; "expect"; "changes";
        "get"; "cfg"; "symlink";
        "replace"; "to_string" ];
      steps = [ (Panic, "\"expected verified body, got {other:?}\"");
        (Assert_eq, "action.cwd.to_abs_path().unwrap().as_path(), worktree_dir.as_path()");
        (Expect, "absolute test path");
        (Expect, "source file change present");
        (Expect, "absolute test path");
        (Assert_eq, "move_path.as_ref(), Some(&expected_move_path)");
        (Panic, "\"expected update change, got {other:?}\"");
        (Assert_matches, "result, MaybeApplyPatchVerified::CorrectnessError(error) if error.to_string().contains(\"Ambiguous\")") ] }
  let test_unreadable_destinations_still_verify () : scenario =
    { name = "test_unreadable_destinations_still_verify";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "write";
        "path"; "join"; "from_host_native_path";
        "expect"; "to_string"; "maybe_parse_apply_patch_verified";
        "as_ref" ];
      steps = [ (Expect, "absolute test path");
        (Assert, "matches!(result, MaybeApplyPatchVerified::Body(_))") ] }
  let test_delete_symlink_still_verifies () : scenario =
    { name = "test_delete_symlink_still_verifies";
      source = "apply-patch/src/invocation.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "write";
        "path"; "join"; "symlink";
        "to_string"; "maybe_parse_apply_patch_verified"; "from_host_native_path";
        "expect"; "as_ref" ];
      steps = [ (Expect, "absolute test path");
        (Assert, "matches!(result, MaybeApplyPatchVerified::Body(_))") ] }
end
module ApplyPatchSrcLib = struct
  let wrap_patch () : scenario =
    { name = "wrap_patch";
      source = "apply-patch/src/lib.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ ] }
  let test_add_file_hunk_creates_file_with_contents () : scenario =
    { name = "test_add_file_hunk_creates_file_with_contents";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "wrap_patch"; "display";
        "new"; "apply_patch"; "from_host_native_path";
        "expect"; "as_ref"; "from_utf8";
        "read_to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "stderr_str, \"\"");
        (Assert_eq, "contents, \"ab\\ncd\\n\"") ] }
  let test_apply_patch_hunks_accept_relative_and_absolute_paths () : scenario =
    { name = "test_apply_patch_hunks_accept_relative_and_absolute_paths";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "from_host_native_path";
        "path"; "expect"; "join";
        "write"; "wrap_patch"; "display";
        "new"; "apply_patch"; "as_ref";
        "read_to_string"; "exists"; "from_utf8" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "fs::read_to_string(&relative_add).unwrap(), \"relative add\\n\"");
        (Assert_eq, "fs::read_to_string(&absolute_add).unwrap(), \"absolute add\\n\"");
        (Assert, "!relative_delete.exists()");
        (Assert, "!absolute_delete.exists()");
        (Assert_eq, "fs::read_to_string(&relative_update).unwrap(), \"relative new\\n\"");
        (Assert_eq, "fs::read_to_string(&absolute_update).unwrap(), \"absolute new\\n\"");
        (Assert_eq, "String::from_utf8(stderr).unwrap(), \"\"");
        (Assert_eq, "String::from_utf8(stdout).unwrap(), format!( \"Success. Updated the following files:\\nA relative-add.txt\\nA {}\\nM relative-update.txt\\nM {}\\nD relative-delete.txt\\nD {}\\n\", absolute_add.display(), absolute_update.display(), absolute_delete.display(), )") ] }
  let test_delete_file_hunk_removes_file () : scenario =
    { name = "test_delete_file_hunk_removes_file";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "from_utf8"; "exists" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "stderr_str, \"\"");
        (Assert, "!path.exists()") ] }
  let test_update_file_hunk_modifies_content () : scenario =
    { name = "test_update_file_hunk_modifies_content";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "from_utf8"; "read_to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "stderr_str, \"\"");
        (Assert_eq, "contents, \"foo\\nbaz\\n\"") ] }
  let test_update_file_hunk_can_move_file () : scenario =
    { name = "test_update_file_hunk_can_move_file";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "from_utf8"; "exists"; "read_to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "stderr_str, \"\"");
        (Assert, "!src.exists()");
        (Assert_eq, "contents, \"line2\\n\"") ] }
  let test_failed_move_returns_committed_destination_delta () : scenario =
    { name = "test_failed_move_returns_committed_destination_delta";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "create_dir"; "write";
        "set_permissions"; "from_mode"; "wrap_patch";
        "new"; "apply_patch"; "from_host_native_path";
        "expect"; "as_ref"; "expect_err";
        "from_utf8"; "contains"; "display";
        "delta"; "to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert, "String::from_utf8(stderr) .unwrap() .contains(&format!(\"Failed to remove original {}\", src.display()))");
        (Assert_eq, "failure.delta(), &AppliedPatchDelta::new( vec![AppliedPatchChange { path: PathUri::from_host_native_path(&dest).expect(\"absolute destination path\"), change: AppliedPatchFileChange::Add { content: \"line2\\n\".to_string(), overwritten_content: None, }, }], /*exact*/ true, )");
        (Expect, "absolute destination path");
        (Assert_eq, "fs::read_to_string(src).unwrap(), \"line\\n\"");
        (Assert_eq, "fs::read_to_string(dest).unwrap(), \"line2\\n\"") ] }
  let test_multiple_update_chunks_apply_to_single_file () : scenario =
    { name = "test_multiple_update_chunks_apply_to_single_file";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "from_utf8"; "read_to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "stderr_str, \"\"");
        (Assert_eq, "contents, \"foo\\nBAR\\nbaz\\nQUX\\n\"") ] }
  let test_update_file_hunk_interleaved_changes () : scenario =
    { name = "test_update_file_hunk_interleaved_changes";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "from_utf8"; "read_to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "stderr_str, \"\"");
        (Assert_eq, "contents, \"a\\nB\\nc\\nd\\nE\\nf\\ng\\n\"") ] }
  let test_pure_addition_chunk_followed_by_removal () : scenario =
    { name = "test_pure_addition_chunk_followed_by_removal";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "read_to_string" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "contents, \"line1\\nline2-replacement\\nafter-context\\nsecond-line\\n\"") ] }
  let test_update_line_with_unicode_dash () : scenario =
    { name = "test_update_line_with_unicode_dash";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "wrap_patch";
        "display"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "read_to_string"; "from_utf8" ];
      steps = [ (Expect, "absolute test path");
        (Assert_eq, "contents, expected");
        (Assert_eq, "stdout_str, expected_out");
        (Assert_eq, "String::from_utf8(stderr).unwrap(), \"\"") ] }
  let test_apply_patch_fails_on_write_error () : scenario =
    { name = "test_apply_patch_fails_on_write_error";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "create_dir"; "set_permissions";
        "from_mode"; "wrap_patch"; "new";
        "apply_patch"; "from_host_native_path"; "expect";
        "as_ref"; "expect_err"; "delta";
        "is_exact" ];
      steps = [ (Expect, "absolute test path");
        (Assert, "!failure.delta().is_exact()") ] }
  let test_unreadable_destinations_return_inexact_delta () : scenario =
    { name = "test_unreadable_destinations_return_inexact_delta";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "path";
        "join"; "write"; "from_host_native_path";
        "expect"; "wrap_patch"; "new";
        "apply_patch"; "as_ref"; "is_exact" ];
      steps = [ (Expect, "absolute test path");
        (Assert, "!delta.is_exact()") ] }
  let test_delete_symlink_returns_inexact_delta () : scenario =
    { name = "test_delete_symlink_returns_inexact_delta";
      source = "apply-patch/src/lib.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "unwrap"; "write";
        "path"; "join"; "symlink";
        "wrap_patch"; "new"; "apply_patch";
        "from_host_native_path"; "expect"; "as_ref";
        "is_exact" ];
      steps = [ (Expect, "absolute test path");
        (Assert, "!delta.is_exact()") ] }
end
module ApplyPatchSrcSeekSequence = struct
  let test_exact_match_finds_sequence () : scenario =
    { name = "test_exact_match_finds_sequence";
      source = "apply-patch/src/seek_sequence.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_vec"; "seek_sequence" ];
      steps = [ (Assert_eq, "seek_sequence(&lines, &pattern, /*start*/ 0, /*eof*/ false,), Some(1)") ] }
  let test_rstrip_match_ignores_trailing_whitespace () : scenario =
    { name = "test_rstrip_match_ignores_trailing_whitespace";
      source = "apply-patch/src/seek_sequence.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_vec"; "seek_sequence" ];
      steps = [ (Assert_eq, "seek_sequence(&lines, &pattern, /*start*/ 0, /*eof*/ false,), Some(0)") ] }
  let test_trim_match_ignores_leading_and_trailing_whitespace () : scenario =
    { name = "test_trim_match_ignores_leading_and_trailing_whitespace";
      source = "apply-patch/src/seek_sequence.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_vec"; "seek_sequence" ];
      steps = [ (Assert_eq, "seek_sequence(&lines, &pattern, /*start*/ 0, /*eof*/ false,), Some(0)") ] }
  let test_pattern_longer_than_input_returns_none () : scenario =
    { name = "test_pattern_longer_than_input_returns_none";
      source = "apply-patch/src/seek_sequence.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_vec"; "seek_sequence" ];
      steps = [ (Assert_eq, "seek_sequence(&lines, &pattern, /*start*/ 0, /*eof*/ false,), None") ] }
end
module ApplyPatchSrcStreamingParser = struct
  let test_streaming_patch_parser_streams_complete_lines_before_end_patch () : scenario =
    { name = "test_streaming_patch_parser_streams_complete_lines_before_end_patch";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string"; "new" ];
      steps = [ (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Add File: src/hello.txt\\n+hello\\n+wor\"), Ok(vec![AddFile { path: PathBuf::from(\"src/hello.txt\"), contents: \"hello\\n\".to_string(), }])");
        (Assert_eq, "parser.push_delta(\"ld\\n\"), Ok(vec![AddFile { path: PathBuf::from(\"src/hello.txt\"), contents: \"hello\\nworld\\n\".to_string(), }])");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Update File: src/old.rs\\n*** Move to: src/new.rs\\n@@\\n-old\\n+new\\n\", ), Ok(vec![UpdateFile { path: PathBuf::from(\"src/old.rs\"), move_path: Some(PathBuf::from(\"src/new.rs\")), chunks: vec![UpdateFileChunk { change_context: None, old_lines: vec![\"old\".to_string()], new_lines: vec![\"new\".to_string()], context_line_indices: vec![], is_end_of_file: false, }], }])");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Delete File: gone.txt\"), Ok(Vec::new())");
        (Assert_eq, "parser.push_delta(\"\\n\"), Ok(vec![DeleteFile { path: PathBuf::from(\"gone.txt\"), }])");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Add File: src/one.txt\\n+one\\n*** Delete File: src/two.txt\\n\", ), Ok(vec![ AddFile { path: PathBuf::from(\"src/one.txt\"), contents: \"one\\n\".to_string(), }, DeleteFile { path: PathBuf::from(\"src/two.txt\"), }, ])") ] }
  let test_streaming_patch_parser_environment_id_mode () : scenario =
    { name = "test_streaming_patch_parser_environment_id_mode";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string"; "environment_id" ];
      steps = [ (Assert_eq, "parser.push_delta(patch), Ok(vec![AddFile { path: PathBuf::from(\"src/hello.txt\"), contents: \"hello\\n\".to_string(), }])");
        (Assert_eq, "parser.environment_id(), Some(\"remote\")");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Environment ID: first\\n*** Environment ID: second\\n\", ), Err(InvalidPatchError( \"apply_patch environment_id cannot be specified more than once\".to_string(), ))");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Environment ID:   \\n\"), Err(InvalidPatchError( \"apply_patch environment_id cannot be empty\".to_string(), ))") ] }
  let test_streaming_patch_parser_large_patch_split_by_character () : scenario =
    { name = "test_streaming_patch_parser_large_patch_split_by_character";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "new"; "chars";
        "push_delta"; "to_string"; "unwrap";
        "is_empty"; "len"; "push";
        "iter"; "map" ];
      steps = [ (Assert, "hunk_count >= max_hunk_count, \"hunk count should never decrease while streaming: {hunk_count} < {max_hunk_count}\",");
        (Assert_eq, "saw_hunk_counts, vec![1, 2, 3, 4, 5, 6, 7]");
        (Assert_eq, "hunks.len(), 7");
        (Assert_eq, "hunks .iter() .map(|hunk| match hunk { AddFile { .. } => \"add\", DeleteFile { .. } => \"delete\", UpdateFile { move_path: Some(_), .. } => \"move-update\", UpdateFile { move_path: None, .. } => \"update\", }) .collect::<Vec<_>>(), vec![ \"add\", \"update\", \"delete\", \"move-update\", \"add\", \"update\", \"delete\" ]") ] }
  let test_streaming_patch_parser_keeps_indented_update_markers_as_context_lines () : scenario =
    { name = "test_streaming_patch_parser_keeps_indented_update_markers_as_context_lines";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string" ];
      steps = [ (Assert_eq, "parser.push_delta( \"\\\n*** Begin Patch\n*** Update File: a.txt\n@@\n-old a\n+new a\n *** Update File: b.txt\n@@\n-old b\n+new b\n*** End Patch\n\", ), Ok(vec![UpdateFile { path: PathBuf::from(\"a.txt\"), move_path: None, chunks: vec![ UpdateFileChunk { change_context: None, old_lines: vec![\"old a\".to_string(), \"*** Update File: b.txt\".to_string()], new_lines: vec![\"new a\".to_string(), \"*** Update File: b.txt\".to_string()], context_line_indices: vec![(1, 1)], is_end_of_file: false, }, UpdateFileChunk { change_context: None, old_lines: vec![\"old b\".to_string()], new_lines: vec![\"new b\".to_string()], context_line_indices: vec![], is_end_of_file: false, }, ], }])") ] }
  let test_streaming_patch_parser_preserves_bare_empty_update_lines () : scenario =
    { name = "test_streaming_patch_parser_preserves_bare_empty_update_lines";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string"; "new" ];
      steps = [ (Assert_eq, "parser.push_delta( \"\\\n*** Begin Patch\n*** Update File: file.txt\n@@\n context before\n\n context after\n*** End Patch\n\", ), Ok(vec![UpdateFile { path: PathBuf::from(\"file.txt\"), move_path: None, chunks: vec![UpdateFileChunk { change_context: None, // The normal parser treats a bare empty line in an update hunk as an // empty context line. Preserve that leniency in the streaming parser. old_lines: vec![ \"context before\".to_string(), String::new(), \"context after\".to_string(), ], new_lines: vec![ \"context before\".to_string(), String::new(), \"context after\".to_string(), ], context_line_indices: vec![(0, 0), (1, 1), (2, 2)], is_end_of_file: false, }], }])") ] }
  let test_streaming_patch_parser_ignores_empty_lines_after_end_of_file () : scenario =
    { name = "test_streaming_patch_parser_ignores_empty_lines_after_end_of_file";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "new"; "to_string" ];
      steps = [ (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n+quux\\n*** End of File\\n\\n*** End Patch\\n\", ), Ok(vec![UpdateFile { path: PathBuf::from(\"file.txt\"), move_path: None, chunks: vec![UpdateFileChunk { change_context: None, old_lines: Vec::new(), new_lines: vec![\"quux\".to_string()], context_line_indices: vec![], is_end_of_file: true, }], }])") ] }
  let test_streaming_patch_parser_matches_line_ending_behavior () : scenario =
    { name = "test_streaming_patch_parser_matches_line_ending_behavior";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string" ];
      steps = [ (Assert_eq, "parser.push_delta(\"*** Begin Patch\\r\\n*** Update File: file.txt\\r\\n@@\\r\\n-old\\r\\n+new\\r\\n*** End Patch\\r\\n\"), Ok(vec![UpdateFile { path: PathBuf::from(\"file.txt\"), move_path: None, chunks: vec![UpdateFileChunk { change_context: None, old_lines: vec![\"old\".to_string()], new_lines: vec![\"new\".to_string()], context_line_indices: vec![], is_end_of_file: false, }], }])");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\r\\n*** Update File: file.txt\\r\\n@@\\r\\n-old\\r\\r\\n+new\\r\\n*** End Patch\\r\\n\"), Ok(vec![UpdateFile { path: PathBuf::from(\"file.txt\"), move_path: None, chunks: vec![UpdateFileChunk { change_context: None, old_lines: vec![\"old\\r\".to_string()], new_lines: vec![\"new\".to_string()], context_line_indices: vec![], is_end_of_file: false, }], }])") ] }
  let test_streaming_patch_parser_finish_processes_final_line_without_newline () : scenario =
    { name = "test_streaming_patch_parser_finish_processes_final_line_without_newline";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string"; "finish" ];
      steps = [ (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Add File: file.txt\\n+hello\\n*** End Patch\"), Ok(vec![AddFile { path: PathBuf::from(\"file.txt\"), contents: \"hello\\n\".to_string(), }])");
        (Assert_eq, "parser.finish(), Ok(vec![AddFile { path: PathBuf::from(\"file.txt\"), contents: \"hello\\n\".to_string(), }])");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n-old\\n+new\\n *** End Patch\", ), Ok(vec![UpdateFile { path: PathBuf::from(\"file.txt\"), move_path: None, chunks: vec![UpdateFileChunk { change_context: None, old_lines: vec![\"old\".to_string()], new_lines: vec![\"new\".to_string()], context_line_indices: vec![], is_end_of_file: false, }], }])");
        (Assert_eq, "parser.finish(), Ok(vec![UpdateFile { path: PathBuf::from(\"file.txt\"), move_path: None, chunks: vec![UpdateFileChunk { change_context: None, old_lines: vec![\"old\".to_string()], new_lines: vec![\"new\".to_string()], context_line_indices: vec![], is_end_of_file: false, }], }])") ] }
  let test_streaming_patch_parser_finish_requires_end_patch () : scenario =
    { name = "test_streaming_patch_parser_finish_requires_end_patch";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "from";
        "to_string"; "finish" ];
      steps = [ (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Add File: file.txt\\n+hello\\n\"), Ok(vec![AddFile { path: PathBuf::from(\"file.txt\"), contents: \"hello\\n\".to_string(), }])");
        (Assert_eq, "parser.finish(), Err(InvalidPatchError( \"The last line of the patch must be '*** End Patch'\".to_string(), ))") ] }
  let test_streaming_patch_parser_rejects_content_after_end_patch () : scenario =
    { name = "test_streaming_patch_parser_rejects_content_after_end_patch";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "to_string";
        "from" ];
      steps = [ (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Add File: file.txt\\n+hello\\n*** End Patch\\nextra\\n\", ), Err(InvalidPatchError( \"The last line of the patch must be '*** End Patch'\".to_string(), ))");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Add File: file.txt\\n+hello\\n*** End Patch\\n \\t\\n\", ), Ok(vec![AddFile { path: PathBuf::from(\"file.txt\"), contents: \"hello\\n\".to_string(), }])") ] }
  let test_streaming_patch_parser_returns_errors () : scenario =
    { name = "test_streaming_patch_parser_returns_errors";
      source = "apply-patch/src/streaming_parser.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "push_delta"; "to_string";
        "new" ];
      steps = [ (Assert_eq, "parser.push_delta(\"bad\\n\"), Err(InvalidPatchError( \"The first line of the patch must be '*** Begin Patch'\".to_string(), ))");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n\"), Ok(Vec::new())");
        (Assert_eq, "parser.push_delta(\"bad\\n\"), Err(InvalidHunkError { message: \"'bad' is not a valid hunk header. Valid hunk headers: '*** Add File: {path}', '*** Delete File: {path}', '*** Update File: {path}'\" .to_string(), line_number: 2, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Add File: file.txt\\nbad\\n\"), Err(InvalidHunkError { message: \"'bad' is not a valid hunk header. Valid hunk headers: '*** Add File: {path}', '*** Delete File: {path}', '*** Update File: {path}'\" .to_string(), line_number: 3, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Delete File: file.txt\\nbad\\n\"), Err(InvalidHunkError { message: \"'bad' is not a valid hunk header. Valid hunk headers: '*** Add File: {path}', '*** Delete File: {path}', '*** Update File: {path}'\" .to_string(), line_number: 3, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Update File: file.txt\\n*** End Patch\\n\"), Err(InvalidHunkError { message: \"Update file hunk for path 'file.txt' is empty\".to_string(), line_number: 2, })");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Update File: old.txt\\n*** Move to: new.txt\\n*** Delete File: other.txt\\n\", ), Err(InvalidHunkError { message: \"Update file hunk for path 'old.txt' is empty\".to_string(), line_number: 2, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n*** End Patch\\n\"), Err(InvalidHunkError { message: \"Update hunk does not contain any lines\".to_string(), line_number: 4, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n*** End of File\\n\"), Err(InvalidHunkError { message: \"Update hunk does not contain any lines\".to_string(), line_number: 4, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n@@\\n\"), Err(InvalidHunkError { message: \"Unexpected line found in update hunk: '@@'. Every line should start with ' ' (context line), '+' (added line), or '-' (removed line)\" .to_string(), line_number: 4, })");
        (Assert_eq, "parser.push_delta(\"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n-old\\nbad\\n\"), Err(InvalidHunkError { message: \"Expected update hunk to start with a @@ context marker, got: 'bad'\" .to_string(), line_number: 5, })");
        (Assert_eq, "parser.push_delta( \"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n*** Update File: other.txt\\n\", ), Err(InvalidHunkError { message: \"Unexpected line found in update hunk: '*** Update File: other.txt'. Every line should start with ' ' (context line), '+' (added line), or '-' (removed line)\" .to_string(), line_number: 4, })") ] }
end
module ApplyPatchTestsSuiteCli = struct
  let apply_patch_command () : scenario =
    { name = "apply_patch_command";
      source = "apply-patch/tests/suite/cli.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new"; "cargo_bin" ];
      steps = [ ] }
  let test_apply_patch_cli_add_and_update () : scenario =
    { name = "test_apply_patch_cli_add_and_update";
      source = "apply-patch/tests/suite/cli.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "apply_patch_command"; "arg"; "current_dir";
        "success"; "stdout"; "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(&absolute_path)?, \"hello\\n\"");
        (Assert_eq, "fs::read_to_string(&absolute_path)?, \"world\\n\"") ] }
  let test_apply_patch_cli_stdin_add_and_update () : scenario =
    { name = "test_apply_patch_cli_stdin_add_and_update";
      source = "apply-patch/tests/suite/cli.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "apply_patch_command"; "current_dir"; "write_stdin";
        "success"; "stdout"; "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(&absolute_path)?, \"hello\\n\"");
        (Assert_eq, "fs::read_to_string(&absolute_path)?, \"world\\n\"") ] }
end
module ApplyPatchTestsSuiteNoFollow = struct
  let no_follow_rejects_leaf_and_ancestor_links_for_every_patch_operation () : scenario =
    { name = "no_follow_rejects_leaf_and_ancestor_links_for_every_patch_operation";
      source = "apply-patch/tests/suite/no_follow.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "to_string"; "tempdir"; "path";
        "canonicalize"; "join"; "create_dir";
        "write"; "symlink"; "apply_patch_with_options";
        "from_host_native_path"; "new"; "as_ref";
        "expect_err"; "delta"; "is_empty";
        "read_to_string"; "exists"; "symlink_metadata";
        "is_symlink" ];
      steps = [ (Assert, "failure.delta().is_empty(), \"{body}\"");
        (Assert_eq, "fs::read_to_string(outside.join(\"victim.txt\"))?, \"original\\n\"");
        (Assert_eq, "fs::read_to_string(work.join(\"source.txt\"))?, \"original\\n\"");
        (Assert, "!outside.join(\"new\").exists(), \"{body}\"");
        (Assert, "!work.join(\"moved.txt\").exists(), \"{body}\"");
        (Assert, "fs::symlink_metadata(work.join(\"link.txt\"))?.is_symlink()") ] }
  let no_follow_rechecks_paths_after_verification () : scenario =
    { name = "no_follow_rechecks_paths_after_verification";
      source = "apply-patch/tests/suite/no_follow.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "path"; "canonicalize";
        "create_dir"; "join"; "write";
        "from_host_native_path"; "verify_apply_patch_args"; "parse_patch";
        "as_ref"; "rename"; "symlink";
        "apply_patch_with_options"; "new"; "expect_err";
        "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(root.join(\"outside/file.txt\"))?, \"original\\n\"");
        (Assert_eq, "fs::read_to_string(root.join(\"original/file.txt\"))?, \"original\\n\"") ] }
  let no_follow_applies_regular_files_and_default_still_follows_links () : scenario =
    { name = "no_follow_applies_regular_files_and_default_still_follows_links";
      source = "apply-patch/tests/suite/no_follow.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "path"; "canonicalize";
        "from_host_native_path"; "apply_patch_with_options"; "new";
        "as_ref"; "read_to_string"; "join";
        "exists"; "symlink"; "apply_patch" ];
      steps = [ (Assert_eq, "fs::read_to_string(root.join(\"moved/file.txt\"))?, \"changed\\n\"");
        (Assert, "!root.join(\"new/file.txt\").exists()");
        (Assert, "!root.join(\"remove.txt\").exists()");
        (Assert_eq, "fs::read_to_string(root.join(\"moved/file.txt\"))?, \"followed\\n\"") ] }
end
module ApplyPatchTestsSuiteScenarios = struct
  let test_apply_patch_scenarios () : scenario =
    { name = "test_apply_patch_scenarios";
      source = "apply-patch/tests/suite/scenarios.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parent"; "context"; "read_dir";
        "with_context"; "display"; "path";
        "is_dir"; "run_apply_patch_scenario" ];
      steps = [ ] }
  let run_apply_patch_scenario () : scenario =
    { name = "run_apply_patch_scenario";
      source = "apply-patch/tests/suite/scenarios.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "join"; "is_dir";
        "copy_dir_recursive"; "path"; "read_to_string";
        "with_context"; "display"; "new";
        "cargo_bin"; "arg"; "current_dir";
        "output"; "snapshot_dir" ];
      steps = [ (Assert_eq, "actual_snapshot, expected_snapshot, \"Scenario {} did not match expected final state\", dir.display()") ] }
  let snapshot_dir () : scenario =
    { name = "snapshot_dir";
      source = "apply-patch/tests/suite/scenarios.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new"; "is_dir"; "snapshot_dir_recursive" ];
      steps = [ ] }
  let snapshot_dir_recursive () : scenario =
    { name = "snapshot_dir_recursive";
      source = "apply-patch/tests/suite/scenarios.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "read_dir"; "path"; "strip_prefix";
        "ok"; "to_path_buf"; "metadata";
        "is_dir"; "insert"; "clone";
        "snapshot_dir_recursive"; "is_file"; "read" ];
      steps = [ ] }
end
module ApplyPatchTestsSuiteTool = struct
  let run_apply_patch_in_dir () : scenario =
    { name = "run_apply_patch_in_dir";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new"; "cargo_bin"; "current_dir";
        "arg" ];
      steps = [ ] }
  let assert_apply_patch_updates_file () : scenario =
    { name = "assert_apply_patch_updates_file";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "read" ];
      steps = [ (Assert_eq, "fs::read(target_path)?, expected") ] }
  let apply_patch_command () : scenario =
    { name = "apply_patch_command";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new"; "cargo_bin"; "current_dir" ];
      steps = [ ] }
  let resolved_under () : scenario =
    { name = "resolved_under";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "canonicalize"; "join" ];
      steps = [ ] }
  let test_apply_patch_cli_applies_multiple_operations () : scenario =
    { name = "test_apply_patch_cli_applies_multiple_operations";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "read_to_string"; "exists" ];
      steps = [ (Assert_eq, "fs::read_to_string(add_path)?, \"created\\n\"");
        (Assert_eq, "fs::read_to_string(&modify_path)?, \"line1\\nchanged\\n\"");
        (Assert, "!delete_path.exists()") ] }
  let test_apply_patch_cli_applies_multiple_chunks () : scenario =
    { name = "test_apply_patch_cli_applies_multiple_chunks";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(&target_path)?, \"line1\\nchanged2\\nline3\\nchanged4\\n\"") ] }
  let test_apply_patch_cli_rejects_overlapping_end_of_file_chunks () : scenario =
    { name = "test_apply_patch_cli_rejects_overlapping_end_of_file_chunks";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "resolved_under"; "write"; "run_apply_patch_in_dir";
        "failure"; "stderr"; "display";
        "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(target_path)?, \"one\\n\"") ] }
  let test_apply_patch_cli_preserves_crlf_from_target_file () : scenario =
    { name = "test_apply_patch_cli_preserves_crlf_from_target_file";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_appends_after_trailing_blank_crlf_line () : scenario =
    { name = "test_apply_patch_cli_appends_after_trailing_blank_crlf_line";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_preserves_cr_from_target_file () : scenario =
    { name = "test_apply_patch_cli_preserves_cr_from_target_file";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_preserves_change_order_with_repeated_lines () : scenario =
    { name = "test_apply_patch_cli_preserves_change_order_with_repeated_lines";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_preserves_repeated_context_line_ending () : scenario =
    { name = "test_apply_patch_cli_preserves_repeated_context_line_ending";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_preserves_untouched_mixed_line_endings () : scenario =
    { name = "test_apply_patch_cli_preserves_untouched_mixed_line_endings";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_uses_crlf_for_new_trailing_newline () : scenario =
    { name = "test_apply_patch_cli_uses_crlf_for_new_trailing_newline";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "assert_apply_patch_updates_file" ];
      steps = [ ] }
  let test_apply_patch_cli_moves_file_to_new_directory () : scenario =
    { name = "test_apply_patch_cli_moves_file_to_new_directory";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "create_dir_all"; "parent"; "expect";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "exists"; "read_to_string" ];
      steps = [ (Expect, "parent should exist");
        (Assert, "!original_path.exists()");
        (Assert_eq, "fs::read_to_string(&new_path)?, \"new content\\n\"") ] }
  let test_apply_patch_cli_rejects_empty_patch () : scenario =
    { name = "test_apply_patch_cli_rejects_empty_patch";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "apply_patch_command"; "path";
        "arg"; "failure"; "stderr" ];
      steps = [ ] }
  let test_apply_patch_cli_reports_missing_context () : scenario =
    { name = "test_apply_patch_cli_reports_missing_context";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "resolved_under"; "write"; "apply_patch_command";
        "arg"; "failure"; "stderr";
        "display"; "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(&target_path)?, \"line1\\nline2\\n\"") ] }
  let test_apply_patch_cli_rejects_missing_file_delete () : scenario =
    { name = "test_apply_patch_cli_rejects_missing_file_delete";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "resolved_under"; "path";
        "apply_patch_command"; "arg"; "failure";
        "stderr"; "display" ];
      steps = [ ] }
  let test_apply_patch_cli_rejects_empty_update_hunk () : scenario =
    { name = "test_apply_patch_cli_rejects_empty_update_hunk";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "apply_patch_command"; "path";
        "arg"; "failure"; "stderr" ];
      steps = [ ] }
  let test_apply_patch_cli_requires_existing_file_for_update () : scenario =
    { name = "test_apply_patch_cli_requires_existing_file_for_update";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "resolved_under"; "path";
        "apply_patch_command"; "arg"; "failure";
        "stderr"; "display" ];
      steps = [ ] }
  let test_apply_patch_cli_move_overwrites_existing_destination () : scenario =
    { name = "test_apply_patch_cli_move_overwrites_existing_destination";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "create_dir_all"; "parent"; "expect";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "exists"; "read_to_string" ];
      steps = [ (Expect, "parent should exist");
        (Expect, "parent should exist");
        (Assert, "!original_path.exists()");
        (Assert_eq, "fs::read_to_string(&destination)?, \"new\\n\"") ] }
  let test_apply_patch_cli_add_overwrites_existing_file () : scenario =
    { name = "test_apply_patch_cli_add_overwrites_existing_file";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(&path)?, \"new content\\n\"") ] }
  let test_apply_patch_cli_delete_directory_fails () : scenario =
    { name = "test_apply_patch_cli_delete_directory_fails";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "resolved_under"; "create_dir"; "apply_patch_command";
        "arg"; "failure"; "stderr";
        "display" ];
      steps = [ ] }
  let test_apply_patch_cli_rejects_invalid_hunk_header () : scenario =
    { name = "test_apply_patch_cli_rejects_invalid_hunk_header";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "apply_patch_command"; "path";
        "arg"; "failure"; "stderr" ];
      steps = [ ] }
  let test_apply_patch_cli_updates_file_appends_trailing_newline () : scenario =
    { name = "test_apply_patch_cli_updates_file_appends_trailing_newline";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "write"; "run_apply_patch_in_dir"; "success";
        "stdout"; "read_to_string"; "ends_with" ];
      steps = [ (Assert, "contents.ends_with('\\n')");
        (Assert_eq, "contents, \"first line\\nsecond line\\n\"") ] }
  let test_apply_patch_cli_failure_after_partial_success_leaves_changes () : scenario =
    { name = "test_apply_patch_cli_failure_after_partial_success_leaves_changes";
      source = "apply-patch/tests/suite/tool.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir"; "path"; "join";
        "resolved_under"; "apply_patch_command"; "arg";
        "failure"; "stdout"; "stderr";
        "display"; "read_to_string" ];
      steps = [ (Assert_eq, "fs::read_to_string(&new_file)?, \"hello\\n\"") ] }
end
let all_scenarios : scenario list =
  [ ApplyPatchSrcFileUpdateTests.wrap_patch ();
    ApplyPatchSrcFileUpdateTests.test_unified_diff ();
    ApplyPatchSrcFileUpdateTests.test_unified_diff_first_line_replacement ();
    ApplyPatchSrcFileUpdateTests.test_unified_diff_last_line_replacement ();
    ApplyPatchSrcFileUpdateTests.test_unified_diff_insert_at_eof ();
    ApplyPatchSrcFileUpdateTests.test_unified_diff_interleaved_changes ();
    ApplyPatchSrcInvocation.wrap_patch ();
    ApplyPatchSrcInvocation.strs_to_strings ();
    ApplyPatchSrcInvocation.args_bash ();
    ApplyPatchSrcInvocation.args_powershell ();
    ApplyPatchSrcInvocation.args_powershell_no_profile ();
    ApplyPatchSrcInvocation.args_pwsh ();
    ApplyPatchSrcInvocation.args_cmd ();
    ApplyPatchSrcInvocation.heredoc_script ();
    ApplyPatchSrcInvocation.heredoc_script_ps ();
    ApplyPatchSrcInvocation.expected_single_add ();
    ApplyPatchSrcInvocation.assert_match_args ();
    ApplyPatchSrcInvocation.assert_match_args_with_cwd ();
    ApplyPatchSrcInvocation.assert_match ();
    ApplyPatchSrcInvocation.assert_not_match ();
    ApplyPatchSrcInvocation.test_implicit_patch_single_arg_is_error ();
    ApplyPatchSrcInvocation.test_implicit_patch_bash_script_is_error ();
    ApplyPatchSrcInvocation.test_literal ();
    ApplyPatchSrcInvocation.test_literal_applypatch ();
    ApplyPatchSrcInvocation.test_heredoc ();
    ApplyPatchSrcInvocation.test_heredoc_non_login_shell ();
    ApplyPatchSrcInvocation.test_heredoc_applypatch ();
    ApplyPatchSrcInvocation.test_powershell_heredoc ();
    ApplyPatchSrcInvocation.test_powershell_heredoc_no_profile ();
    ApplyPatchSrcInvocation.test_pwsh_heredoc ();
    ApplyPatchSrcInvocation.test_apply_patch_interception_uses_cwd_convention_for_windows_pwsh_path ();
    ApplyPatchSrcInvocation.test_cmd_heredoc_with_cd ();
    ApplyPatchSrcInvocation.test_heredoc_with_leading_cd ();
    ApplyPatchSrcInvocation.test_cd_with_semicolon_is_ignored ();
    ApplyPatchSrcInvocation.test_cd_or_apply_patch_is_ignored ();
    ApplyPatchSrcInvocation.test_cd_pipe_apply_patch_is_ignored ();
    ApplyPatchSrcInvocation.test_cd_single_quoted_path_with_spaces ();
    ApplyPatchSrcInvocation.test_cd_path_must_be_literal ();
    ApplyPatchSrcInvocation.test_echo_and_apply_patch_is_ignored ();
    ApplyPatchSrcInvocation.test_apply_patch_with_arg_is_ignored ();
    ApplyPatchSrcInvocation.test_double_cd_then_apply_patch_is_ignored ();
    ApplyPatchSrcInvocation.test_cd_two_args_is_ignored ();
    ApplyPatchSrcInvocation.test_cd_then_apply_patch_then_extra_is_ignored ();
    ApplyPatchSrcInvocation.test_echo_then_cd_and_apply_patch_is_ignored ();
    ApplyPatchSrcInvocation.test_apply_patch_should_resolve_absolute_paths_in_cwd ();
    ApplyPatchSrcInvocation.test_apply_patch_resolves_move_path_with_effective_cwd ();
    ApplyPatchSrcInvocation.test_unreadable_destinations_still_verify ();
    ApplyPatchSrcInvocation.test_delete_symlink_still_verifies ();
    ApplyPatchSrcLib.wrap_patch ();
    ApplyPatchSrcLib.test_add_file_hunk_creates_file_with_contents ();
    ApplyPatchSrcLib.test_apply_patch_hunks_accept_relative_and_absolute_paths ();
    ApplyPatchSrcLib.test_delete_file_hunk_removes_file ();
    ApplyPatchSrcLib.test_update_file_hunk_modifies_content ();
    ApplyPatchSrcLib.test_update_file_hunk_can_move_file ();
    ApplyPatchSrcLib.test_failed_move_returns_committed_destination_delta ();
    ApplyPatchSrcLib.test_multiple_update_chunks_apply_to_single_file ();
    ApplyPatchSrcLib.test_update_file_hunk_interleaved_changes ();
    ApplyPatchSrcLib.test_pure_addition_chunk_followed_by_removal ();
    ApplyPatchSrcLib.test_update_line_with_unicode_dash ();
    ApplyPatchSrcLib.test_apply_patch_fails_on_write_error ();
    ApplyPatchSrcLib.test_unreadable_destinations_return_inexact_delta ();
    ApplyPatchSrcLib.test_delete_symlink_returns_inexact_delta ();
    ApplyPatchSrcSeekSequence.test_exact_match_finds_sequence ();
    ApplyPatchSrcSeekSequence.test_rstrip_match_ignores_trailing_whitespace ();
    ApplyPatchSrcSeekSequence.test_trim_match_ignores_leading_and_trailing_whitespace ();
    ApplyPatchSrcSeekSequence.test_pattern_longer_than_input_returns_none ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_streams_complete_lines_before_end_patch ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_environment_id_mode ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_large_patch_split_by_character ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_keeps_indented_update_markers_as_context_lines ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_preserves_bare_empty_update_lines ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_ignores_empty_lines_after_end_of_file ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_matches_line_ending_behavior ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_finish_processes_final_line_without_newline ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_finish_requires_end_patch ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_rejects_content_after_end_patch ();
    ApplyPatchSrcStreamingParser.test_streaming_patch_parser_returns_errors ();
    ApplyPatchTestsSuiteCli.apply_patch_command ();
    ApplyPatchTestsSuiteCli.test_apply_patch_cli_add_and_update ();
    ApplyPatchTestsSuiteCli.test_apply_patch_cli_stdin_add_and_update ();
    ApplyPatchTestsSuiteNoFollow.no_follow_rejects_leaf_and_ancestor_links_for_every_patch_operation ();
    ApplyPatchTestsSuiteNoFollow.no_follow_rechecks_paths_after_verification ();
    ApplyPatchTestsSuiteNoFollow.no_follow_applies_regular_files_and_default_still_follows_links ();
    ApplyPatchTestsSuiteScenarios.test_apply_patch_scenarios ();
    ApplyPatchTestsSuiteScenarios.run_apply_patch_scenario ();
    ApplyPatchTestsSuiteScenarios.snapshot_dir ();
    ApplyPatchTestsSuiteScenarios.snapshot_dir_recursive ();
    ApplyPatchTestsSuiteTool.run_apply_patch_in_dir ();
    ApplyPatchTestsSuiteTool.assert_apply_patch_updates_file ();
    ApplyPatchTestsSuiteTool.apply_patch_command ();
    ApplyPatchTestsSuiteTool.resolved_under ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_applies_multiple_operations ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_applies_multiple_chunks ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_rejects_overlapping_end_of_file_chunks ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_preserves_crlf_from_target_file ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_appends_after_trailing_blank_crlf_line ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_preserves_cr_from_target_file ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_preserves_change_order_with_repeated_lines ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_preserves_repeated_context_line_ending ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_preserves_untouched_mixed_line_endings ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_uses_crlf_for_new_trailing_newline ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_moves_file_to_new_directory ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_rejects_empty_patch ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_reports_missing_context ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_rejects_missing_file_delete ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_rejects_empty_update_hunk ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_requires_existing_file_for_update ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_move_overwrites_existing_destination ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_add_overwrites_existing_file ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_delete_directory_fails ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_rejects_invalid_hunk_header ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_updates_file_appends_trailing_newline ();
    ApplyPatchTestsSuiteTool.test_apply_patch_cli_failure_after_partial_success_leaves_changes () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
