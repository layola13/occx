(* Completeness deepening round 13 (2026-12-24, tools
   line): test-layer semantic 1:1 bodies for
   git-utils (70 occurrences).
   Non-test fn absent is 0 (round 12); this round opens
   the test layer.  Each upstream test/helper fn is a
   real binding returning its scenario: source, test/
   async/should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion steps
   with upstream argument text verbatim (whitespace
   outside string literals collapsed).  Host effects
   stay with the caller via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 70
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)
module GitUtilsSrcApply = struct
  let env_lock () : scenario =
    { name = "env_lock";
      source = "git-utils/src/apply.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new";
        "get_or_init" ];
      steps = [] }
  let read_file_normalized () : scenario =
    { name = "read_file_normalized";
      source = "git-utils/src/apply.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "read_to_string";
        "expect";
        "replace" ];
      steps = [ (Expect, "read file") ] }
  let extract_paths_handles_quoted_headers () : scenario =
    { name = "extract_paths_handles_quoted_headers";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "extract_paths_from_patch";
        "to_string" ];
      steps = [ (Assert_eq, "paths, vec![\"hello world.txt\".to_string()]") ] }
  let extract_paths_ignores_dev_null_header () : scenario =
    { name = "extract_paths_ignores_dev_null_header";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "extract_paths_from_patch";
        "to_string" ];
      steps = [ (Assert_eq, "paths, vec![\"ok.txt\".to_string()]") ] }
  let extract_paths_unescapes_c_style_in_quoted_headers () : scenario =
    { name = "extract_paths_unescapes_c_style_in_quoted_headers";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "extract_paths_from_patch";
        "to_string" ];
      steps = [ (Assert_eq, "paths, vec![\"hello\\tworld.txt\".to_string()]") ] }
  let parse_output_unescapes_quoted_paths () : scenario =
    { name = "parse_output_unescapes_quoted_paths";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let";
        "parse_git_apply_output";
        "new";
        "to_string" ];
      steps = [ (Assert_eq, "applied, Vec::<String>::new()");
        (Assert_eq, "conflicted, Vec::<String>::new()");
        (Assert_eq, "skipped, vec![\"hello\\tworld.txt\".to_string()]") ] }
  let apply_add_success () : scenario =
    { name = "apply_add_success";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "env_lock";
        "lock";
        "unwrap";
        "init_repo";
        "path";
        "to_path_buf";
        "to_string";
        "apply_git_patch";
        "expect";
        "join";
        "exists" ];
      steps = [ (Expect, "run apply");
        (Assert_eq, "r.exit_code, 0, \"exit code 0\"");
        (Assert, "root.join(\"hello.txt\").exists()") ] }
  let apply_modify_conflict () : scenario =
    { name = "apply_modify_conflict";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "env_lock";
        "lock";
        "unwrap";
        "init_repo";
        "path";
        "join";
        "run";
        "edit";
        "to_path_buf";
        "to_string";
        "apply_git_patch";
        "expect" ];
      steps = [ (Expect, "run apply");
        (Assert_ne, "r.exit_code, 0, \"non-zero exit on conflict\"") ] }
  let apply_modify_skipped_missing_index () : scenario =
    { name = "apply_modify_skipped_missing_index";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "env_lock";
        "lock";
        "unwrap";
        "init_repo";
        "path";
        "to_path_buf";
        "to_string";
        "apply_git_patch";
        "expect" ];
      steps = [ (Expect, "run apply");
        (Assert_ne, "r.exit_code, 0, \"non-zero exit on missing index\"") ] }
  let apply_then_revert_success () : scenario =
    { name = "apply_then_revert_success";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "env_lock";
        "lock";
        "unwrap";
        "init_repo";
        "path";
        "join";
        "run";
        "to_path_buf";
        "to_string";
        "apply_git_patch";
        "expect";
        "read_file_normalized";
        "orig" ];
      steps = [ (Expect, "apply ok");
        (Assert_eq, "res_apply.exit_code, 0, \"forward apply succeeded\"");
        (Assert_eq, "after_apply, \"ORIG\\n\"");
        (Expect, "revert ok");
        (Assert_eq, "res_revert.exit_code, 0, \"revert apply succeeded\"");
        (Assert_eq, "after_revert, \"orig\\n\"") ] }
  let revert_preflight_does_not_stage_index () : scenario =
    { name = "revert_preflight_does_not_stage_index";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "env_lock";
        "lock";
        "unwrap";
        "init_repo";
        "path";
        "join";
        "run";
        "to_path_buf";
        "to_string";
        "apply_git_patch";
        "expect";
        "let";
        "trim";
        "read_file_normalized" ];
      steps = [ (Expect, "apply ok");
        (Assert_eq, "res_apply.exit_code, 0, \"forward apply succeeded\"");
        (Assert_eq, "commit_code, 0, \"commit applied change: {commit_err}\"");
        (Expect, "preflight ok");
        (Assert_eq, "res_preflight.exit_code, 0, \"revert preflight succeeded\"");
        (Assert_eq, "staged_after.trim(), staged_before.trim(), \"preflight should not stage new paths\",");
        (Assert_eq, "after_preflight, \"ORIG\\n\"") ] }
  let preflight_blocks_partial_changes () : scenario =
    { name = "preflight_blocks_partial_changes";
      source = "git-utils/src/apply.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "env_lock";
        "lock";
        "unwrap";
        "init_repo";
        "path";
        "add";
        "modify";
        "changed";
        "to_path_buf";
        "to_string";
        "apply_git_patch";
        "expect";
        "join";
        "exists";
        "contains" ];
      steps = [ (Expect, "preflight apply");
        (Assert_ne, "r1.exit_code, 0, \"preflight reports failure\"");
        (Assert, "!root.join(\"ok.txt\").exists(), \"preflight must prevent adding ok.txt\"");
        (Assert, "r1.cmd_for_log.contains(\"--check\"), \"preflight path recorded --check\"");
        (Expect, "direct apply");
        (Assert_ne, "r2.exit_code, 0, \"apply is expected to fail overall\"");
        (Assert, "!r2.cmd_for_log.contains(\"--check\"), \"non-preflight path should not use --check\"") ] }
end
module GitUtilsSrcBaseline = struct
  let reset_creates_fresh_baseline () : scenario =
    { name = "reset_creates_fresh_baseline";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "create";
        "set_len";
        "reset_git_repository";
        "is_dir";
        "is_file";
        "diff_since_latest_init";
        "has_changes";
        "git_stdout";
        "remove_file";
        "ensure_git_baseline_repository";
        "to_string";
        "contains";
        "metadata";
        "len";
        "options" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create root");
        (Expect, "write memory");
        (Expect, "create large file");
        (Expect, "size large file");
        (Expect, "reset repo");
        (Assert, "root.join(\".git\").is_dir()");
        (Assert, "root.join(\".git/index\").is_file()");
        (Expect, "diff");
        (Assert, "!diff.has_changes()");
        (Assert_eq, "diff.unified_diff, \"\"");
        (Assert_eq, "git_stdout(&root, &[\"status\", \"--porcelain\"]), \"?? large-output\\n\"");
        (Assert_eq, "git_stdout(&root, &[\"ls-files\"]), \"MEMORY.md\\n\"");
        (Expect, "remove version");
        (Expect, "edit memory");
        (Expect, "migrate legacy baseline");
        (Assert_eq, "git_stdout(&root, &[\"ls-tree\", \"-r\", \"--name-only\", \"HEAD\"]), \"\"");
        (Assert_eq, "git_stdout(&root, &[\"ls-files\"]), \"\"");
        (Expect, "diff after migration");
        (Assert_eq, "diff.changes, vec![GitBaselineChange { status: GitBaselineChangeStatus::Added, path: \"MEMORY.md\".to_string(), }]");
        (Assert, "diff.unified_diff.contains(\"+pending edit\")");
        (Assert_eq, "fs::metadata(oversized).expect(\"worktree file\").len(), MAX_BASELINE_FILE_BYTES + 1");
        (Expect, "worktree file");
        (Expect, "write summary");
        (Expect, "reset bounded baseline");
        (Expect, "open tracked");
        (Expect, "grow tracked");
        (Expect, "diff after input synchronization");
        (Assert_eq, "diff.changes, vec![GitBaselineChange { status: GitBaselineChangeStatus::Added, path: \"memory_summary.md\".to_string(), }]");
        (Assert_eq, "git_stdout(&root, &[\"ls-files\"]), \"\"");
        (Assert_eq, "git_stdout(&root, &[\"diff\", \"HEAD\", \"--stat\"]), \"\"") ] }
  let ensure_recovers_from_unborn_repository () : scenario =
    { name = "ensure_recovers_from_unborn_repository";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "init";
        "ensure_git_baseline_repository";
        "diff_since_latest_init";
        "to_string";
        "git_stdout" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create root");
        (Expect, "write memory");
        (Expect, "init git repo without baseline commit");
        (Expect, "ensure repo");
        (Expect, "diff");
        (Assert_eq, "diff.changes, vec![GitBaselineChange { status: GitBaselineChangeStatus::Added, path: \"MEMORY.md\".to_string(), }]");
        (Assert_eq, "git_stdout(&root, &[\"status\", \"--porcelain\"]), \"?? MEMORY.md\\n\"");
        (Assert_eq, "git_stdout(&root, &[\"ls-files\"]), \"\"") ] }
  let write_index_ignores_configured_hooks_path () : scenario =
    { name = "write_index_ignores_configured_hooks_path";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "reset_git_repository";
        "write_executable";
        "to_string_lossy";
        "git_stdout";
        "as_ref";
        "write_index_from_head";
        "exists" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create root");
        (Expect, "write memory");
        (Expect, "reset repo");
        (Expect, "create hook dir");
        (Expect, "write post-index-change hook");
        (Expect, "rewrite baseline index");
        (Assert, "!marker_path.exists(), \"baseline index writes should not invoke configured hook directories\"") ] }
  let diff_reports_added_modified_and_deleted_files () : scenario =
    { name = "diff_reports_added_modified_and_deleted_files";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "reset_git_repository";
        "remove_file";
        "diff_since_latest_init";
        "to_string";
        "contains" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create rollout summaries");
        (Expect, "write memory");
        (Expect, "write rollout summary");
        (Expect, "reset repo");
        (Expect, "update memory");
        (Expect, "write summary");
        (Expect, "delete summary");
        (Expect, "diff");
        (Assert_eq, "diff.changes, vec![ GitBaselineChange { status: GitBaselineChangeStatus::Modified, path: \"MEMORY.md\".to_string(), }, GitBaselineChange { status: GitBaselineChangeStatus::Added, path: \"memory_summary.md\".to_string(), }, GitBaselineChange { status: GitBaselineChangeStatus::Deleted, path: \"rollout_summaries/deleted.md\".to_string(), }, ]");
        (Assert, "diff.unified_diff .contains(\"diff --git a/MEMORY.md b/MEMORY.md\")");
        (Assert, "diff.unified_diff.contains(\"-old\")");
        (Assert, "diff.unified_diff.contains(\"+new\")");
        (Assert, "diff.unified_diff .contains(\"diff --git a/memory_summary.md b/memory_summary.md\")");
        (Assert, "diff.unified_diff.contains(\"+summary\")");
        (Assert, "diff.unified_diff.contains( \"diff --git a/rollout_summaries/deleted.md b/rollout_summaries/deleted.md\" )");
        (Assert, "diff.unified_diff.contains(\"deleted file mode 100644\")");
        (Assert, "diff.unified_diff .contains(\"-thread_id: 00000000-0000-4000-8000-000000000001\")");
        (Assert, "diff.unified_diff.contains(\"-important stale evidence\")") ] }
  let reset_drops_previous_history () : scenario =
    { name = "reset_drops_previous_history";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "reset_git_repository";
        "open";
        "head_id";
        "detach";
        "find_commit";
        "parent_ids";
        "count";
        "diff_since_latest_init";
        "has_changes" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create root");
        (Expect, "write memory");
        (Expect, "reset repo");
        (Expect, "update memory");
        (Expect, "reset repo again");
        (Expect, "open repo");
        (Expect, "head");
        (Expect, "find head commit");
        (Assert_eq, "commit.parent_ids().count(), 0");
        (Expect, "diff");
        (Assert, "!diff.has_changes()") ] }
  let status_scan_does_not_write_added_file_blobs () : scenario =
    { name = "status_scan_does_not_write_added_file_blobs";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "reset_git_repository";
        "diff_since_latest_init";
        "has_changes";
        "open";
        "blob_oid";
        "find_blob";
        "is_err" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create root");
        (Expect, "reset repo");
        (Expect, "write memory");
        (Expect, "diff");
        (Assert, "diff.has_changes()");
        (Expect, "open repo");
        (Expect, "compute added oid");
        (Assert, "repo.find_blob(added_oid).is_err(), \"status scans should hash current files without writing loose git objects\"") ] }
  let reports_executable_bit_changes_as_modified () : scenario =
    { name = "reports_executable_bit_changes_as_modified";
      source = "git-utils/src/baseline.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "reset_git_repository";
        "metadata";
        "permissions";
        "set_mode";
        "mode";
        "set_permissions";
        "diff_since_latest_init";
        "to_string";
        "contains" ];
      steps = [ (Expect, "tempdir");
        (Expect, "create root");
        (Expect, "write memory");
        (Expect, "reset repo");
        (Expect, "stat memory");
        (Expect, "chmod memory");
        (Expect, "diff");
        (Assert_eq, "diff.changes, vec![GitBaselineChange { status: GitBaselineChangeStatus::Modified, path: \"MEMORY.md\".to_string(), }]");
        (Assert, "diff.unified_diff.contains(\"old mode 100644\")");
        (Assert, "diff.unified_diff.contains(\"new mode 100755\")") ] }
end
module GitUtilsSrcBaselineRecoveryTests = struct
  let concurrent_operations_share_the_workspace_lock () : scenario =
    { name = "concurrent_operations_share_the_workspace_lock";
      source = "git-utils/src/baseline_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "var_os";
        "with_baseline_lock";
        "new";
        "stdout";
        "flush";
        "stdin";
        "read_exact";
        "tempdir";
        "path";
        "join";
        "reset_git_repository";
        "background_command";
        "current_exe";
        "args";
        "env";
        "piped";
        "spawn";
        "as_mut";
        "expect";
        "lines" ];
      steps = [ (Expect, "piped stdout");
        (Assert, "stdout .lines() .any(|line| line.is_ok_and(|line| line.contains(READY))), \"child exited before acquiring the lock\"");
        (Expect, "piped stdin");
        (Assert, "child.wait()?.success(), \"lock holder failed\"");
        (Assert, "contended, \"another process must own the lock\"");
        (Assert_eq, "completed_while_locked, None");
        (Assert, "diff.unified_diff.contains(\"-original\\n+updated\")");
        (Assert_eq, "git_stdout(root, &[\"show\", \"HEAD:MEMORY.md\"]), \"updated\\n\"");
        (Assert_eq, "git_stdout(root, &[\"show\", \":MEMORY.md\"]), \"updated\\n\"") ] }
  let baseline_ignores_replacement_refs () : scenario =
    { name = "baseline_ignores_replacement_refs";
      source = "git-utils/src/baseline_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "path";
        "join";
        "reset_git_repository";
        "git_stdout";
        "diff_since_latest_init";
        "new" ];
      steps = [ (Assert_eq, "diff.changes, Vec::new()") ] }
  let interrupted_reset_replays_working_files () : scenario =
    { name = "interrupted_reset_replays_working_files";
      source = "git-utils/src/baseline_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "path";
        "join";
        "reset_git_repository";
        "remove_file";
        "ensure_git_baseline_repository";
        "git_stdout";
        "read_to_string";
        "diff_since_latest_init";
        "to_string";
        "contains" ];
      steps = [ (Assert_eq, "git_stdout(root, &[\"ls-tree\", \"-r\", \"--name-only\", \"HEAD\"]), \"\"");
        (Assert_eq, "git_stdout(root, &[\"ls-files\"]), \"\"");
        (Assert_eq, "fs::read_to_string(&memory)?, \"pending edit\\n\"");
        (Assert_eq, "diff.changes, vec![super::GitBaselineChange { status: super::GitBaselineChangeStatus::Added, path: \"MEMORY.md\".to_string(), }]");
        (Assert, "diff.unified_diff.contains(\"+pending edit\")") ] }
end
module GitUtilsSrcBranch = struct
  let run_git_in () : scenario =
    { name = "run_git_in";
      source = "git-utils/src/branch.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new";
        "current_dir";
        "args";
        "status";
        "expect";
        "success" ];
      steps = [ (Expect, "git command");
        (Assert, "status.success(), \"git command failed: {args:?}\"") ] }
  let run_git_stdout () : scenario =
    { name = "run_git_stdout";
      source = "git-utils/src/branch.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new";
        "current_dir";
        "args";
        "output";
        "expect";
        "success";
        "from_utf8_lossy";
        "trim";
        "to_string" ];
      steps = [ (Expect, "git command");
        (Assert, "output.status.success(), \"git command failed: {args:?}\"") ] }
  let init_test_repo () : scenario =
    { name = "init_test_repo";
      source = "git-utils/src/branch.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "run_git_in" ];
      steps = [] }
  let merge_base_returns_shared_commit () : scenario =
    { name = "merge_base_returns_shared_commit";
      source = "git-utils/src/branch.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "path";
        "init_test_repo";
        "join";
        "run_git_in";
        "commit";
        "run_git_stdout";
        "merge_base_with_head" ];
      steps = [ (Assert_eq, "merge_base, Some(expected)") ] }
  let merge_base_prefers_upstream_when_remote_ahead () : scenario =
    { name = "merge_base_prefers_upstream_when_remote_ahead";
      source = "git-utils/src/branch.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "path";
        "join";
        "create_dir_all";
        "run_git_in";
        "commit";
        "to_str";
        "unwrap";
        "run_git_stdout";
        "merge_base_with_head" ];
      steps = [ (Assert_eq, "merge_base, Some(expected)") ] }
  let merge_base_returns_none_when_branch_missing () : scenario =
    { name = "merge_base_returns_none_when_branch_missing";
      source = "git-utils/src/branch.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "path";
        "init_test_repo";
        "join";
        "run_git_in";
        "commit";
        "merge_base_with_head" ];
      steps = [ (Assert_eq, "merge_base, None") ] }
end
module GitUtilsSrcDiffTests = struct
  let remote_diff_preserves_slashes_in_the_default_branch_name () : scenario =
    { name = "remote_diff_preserves_slashes_in_the_default_branch_name";
      source = "git-utils/src/diff_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "git";
        "join";
        "get_head_commit_hash";
        "git_diff_to_remote";
        "contains" ];
      steps = [ (Expect, "create repository");
        (Expect, "write released file");
        (Expect, "release SHA");
        (Expect, "write feature file");
        (Expect, "remote diff");
        (Assert_eq, "diff.sha, release");
        (Assert, "diff.diff.contains(\"feature.txt\")");
        (Assert, "!diff.diff.contains(\"release.txt\")") ] }
  let tracked_and_untracked_patches_preserve_order_and_apply () : scenario =
    { name = "tracked_and_untracked_patches_preserve_order_and_apply";
      source = "git-utils/src/diff_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "git";
        "path";
        "join";
        "cfg";
        "to_path_buf";
        "spawn";
        "diff_against_sha";
        "new";
        "lines";
        "filter";
        "starts_with";
        "contains";
        "remove_file";
        "to_str";
        "map";
        "read";
        "to_vec" ];
      steps = [ (Expect, "create repository");
        (Expect, "write tracked file");
        (Expect, "write changed file");
        (Expect, "join collection");
        (Expect, "collect patch");
        (Assert_eq, "patch .lines() .filter(|line| line.starts_with(\"diff --git \")) .collect::<Vec<_>>(), vec![ \"diff --git a/tracked.txt b/tracked.txt\", \"diff --git a/-new.txt b/-new.txt\", \"diff --git a/a space.txt b/a space.txt\", \"diff --git a/z.bin b/z.bin\", ]");
        (Assert, "patch.contains(\"GIT binary patch\")");
        (Expect, "remove untracked file");
        (Expect, "create patch file");
        (Expect, "save patch");
        (Expect, "patch path");
        (Assert_eq, "files.map(|(name, _)| std::fs::read(repo.path().join(name)).expect(\"read applied file\")), files.map(|(_, contents)| contents.to_vec())");
        (Expect, "read applied file") ] }
  let untracked_collections_bound_children_independently_and_skip_failed_files () : scenario =
    { name = "untracked_collections_bound_children_independently_and_skip_failed_files";
      source = "git-utils/src/diff_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "len";
        "map";
        "path";
        "join";
        "spawn";
        "diff_against_sha";
        "collect";
        "ready";
        "children";
        "release";
        "into_iter";
        "zip";
        "to_string";
        "filter";
        "expect" ];
      steps = [ (Assert_eq, "collection.await.expect(\"join collection\"), Some(expected)");
        (Expect, "join collection");
        (Assert_eq, "children, 8 * counts.len()") ] }
end
module GitUtilsSrcFsmonitorTests = struct
  let detects_supported_builtin_fsmonitor_values () : scenario =
    { name = "detects_supported_builtin_fsmonitor_values";
      source = "git-utils/src/fsmonitor_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "response";
        "config_args";
        "typed_config_args";
        "capability_args";
        "fsmonitor_capability";
        "into";
        "detect_fsmonitor_override";
        "len" ];
      steps = [ (Assert_eq, "(actual, runner.responses.len()), (expected, 0), \"case: {name}\"") ] }
  let config_args () : scenario =
    { name = "config_args";
      source = "git-utils/src/fsmonitor_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
  let typed_config_args () : scenario =
    { name = "typed_config_args";
      source = "git-utils/src/fsmonitor_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
  let capability_args () : scenario =
    { name = "capability_args";
      source = "git-utils/src/fsmonitor_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
  let fsmonitor_capability () : scenario =
    { name = "fsmonitor_capability";
      source = "git-utils/src/fsmonitor_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
end
module GitUtilsSrcGitProcessTests = struct
  let assert_timed_out_git_wrapper_does_not_leave_child_process_running () : scenario =
    { name = "assert_timed_out_git_wrapper_does_not_leave_child_process_running";
      source = "git-utils/src/git_process_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "cfg";
        "new";
        "args";
        "wait_for";
        "exists";
        "sleep";
        "touch";
        "write_text";
        "str";
        "wait";
        "arg";
        "env";
        "let";
        "spawn_git_command";
        "timeout";
        "from_secs" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write Git wrapper fixture");
        (Expect, "spawn Git wrapper");
        (Expect, "wait for Git wrapper child readiness");
        (Expect, "release Git wrapper");
        (Expect, "check Git wrapper state");
        (Expect, "wait for Git wrapper exit");
        (Assert_eq, "output, None");
        (Expect, "release Git wrapper child");
        (Panic, "\"Git wrapper child process {child_pid} survived timeout cleanup\"") ] }
  let timed_out_git_wrapper_does_not_leave_child_process_running () : scenario =
    { name = "timed_out_git_wrapper_does_not_leave_child_process_running";
      source = "git-utils/src/git_process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [];
      steps = [] }
  let timed_out_exited_git_wrapper_does_not_leave_child_process_running () : scenario =
    { name = "timed_out_exited_git_wrapper_does_not_leave_child_process_running";
      source = "git-utils/src/git_process_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [];
      steps = [] }
end
module GitUtilsSrcInfo = struct
  let git_metadata_commands_do_not_inherit_stdin () : scenario =
    { name = "git_metadata_commands_do_not_inherit_stdin";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "var_os";
        "is_some";
        "tempdir";
        "expect";
        "new";
        "args";
        "current_dir";
        "path";
        "stdin";
        "null";
        "status";
        "success";
        "run_probe";
        "run_git_command_with_timeout_from";
        "current_exe";
        "env";
        "piped";
        "spawn";
        "take";
        "wait" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "initialize test repository");
        (Assert, "status.success(), \"initialize test repository\"");
        (Assert, "crate::FsmonitorProbeRunner::run_probe(&mut runner, &[\"cat-file\", \"--batch\"]) .await .is_some()");
        (Assert, "run_git_command_with_timeout_from( git, &[\"cat-file\", \"--batch\"], temp_dir.path(), crate::FsmonitorOverride::Disabled, ) .await .is_some()");
        (Expect, "find current test executable");
        (Expect, "spawn child test process");
        (Expect, "hold child stdin open");
        (Expect, "wait for child test process");
        (Assert, "status.success(), \"child test process failed: {status}\"") ] }
  let canonicalize_git_remote_url_normalizes_github_variants () : scenario =
    { name = "canonicalize_git_remote_url_normalizes_github_variants";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "canonicalize_git_remote_url";
        "to_string" ];
      steps = [ (Assert_eq, "canonicalize_git_remote_url(remote), Some(\"github.com/openai/codex\".to_string())") ] }
  let canonicalize_git_remote_url_handles_ghe_without_lowercasing_path () : scenario =
    { name = "canonicalize_git_remote_url_handles_ghe_without_lowercasing_path";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "canonicalize_git_remote_url";
        "to_string" ];
      steps = [ (Assert_eq, "canonicalize_git_remote_url(\"git@ghe.company.com:Org/Repo.git\"), Some(\"ghe.company.com/Org/Repo\".to_string())");
        (Assert_eq, "canonicalize_git_remote_url(\"ssh://git@ghe.company.com:2222/Org/Repo.git\"), Some(\"ghe.company.com:2222/Org/Repo\".to_string())") ] }
  let canonicalize_git_remote_url_rejects_non_repository_values () : scenario =
    { name = "canonicalize_git_remote_url_rejects_non_repository_values";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "canonicalize_git_remote_url" ];
      steps = [ (Assert_eq, "canonicalize_git_remote_url(remote), None") ] }
  let git_metadata_collection_sanitizes_rewritten_remote_credentials () : scenario =
    { name = "git_metadata_collection_sanitizes_rewritten_remote_credentials";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "new";
        "args";
        "current_dir";
        "status";
        "success";
        "collect_git_info";
        "get_git_remote_urls_assume_git_repo";
        "try_from";
        "run_git_command_with_timeout";
        "git_info_from_probes";
        "clone";
        "from";
        "to_string" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "initialize test repository");
        (Assert, "status.success(), \"initialize test repository\"");
        (Expect, "configure credential-bearing remote rewrite");
        (Assert, "status.success(), \"configure credential-bearing remote rewrite\"");
        (Expect, "configure rewritten remote");
        (Assert, "status.success(), \"configure rewritten remote\"");
        (Expect, "collect git info");
        (Expect, "parse expected remote URL");
        (Expect, "run rev-parse");
        (Assert, "!failed.status.success()");
        (Expect, "keep the sanitized origin when HEAD is unavailable");
        (Assert_eq, "(partial.commit_hash, partial.branch, partial.repository_url), (None, None, Some(expected.clone()))");
        (Assert_eq, "( git_info.commit_hash, git_info.branch, git_info.repository_url, remotes ), ( None, None, Some(expected.clone()), Some(BTreeMap::from([(\"origin\".to_string(), expected)])), )") ] }
  let local_git_branches_excludes_detached_head_entry () : scenario =
    { name = "local_git_branches_excludes_detached_head_entry";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "new";
        "envs";
        "clone";
        "args";
        "current_dir";
        "status";
        "code";
        "run_git";
        "local_git_branches";
        "to_string" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "run Git command");
        (Assert_eq, "status.code(), Some(0), \"Git command failed: {args:?}\"");
        (Assert_eq, "local_git_branches(repo).await, vec![\"main\".to_string(), \"feature/local\".to_string()]") ] }
  let fsmonitor_override_rejects_configured_helper () : scenario =
    { name = "fsmonitor_override_rejects_configured_helper";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "write_executable";
        "detect_local_fsmonitor_override";
        "run_git_command_with_timeout_from";
        "code";
        "to_vec";
        "read_to_string";
        "lines";
        "map";
        "to_string" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "write fake Git");
        (Expect, "run fake Git");
        (Assert_eq, "(output.status.code(), output.stdout), (Some(0), b\"worktree output\\n\".to_vec())");
        (Assert_eq, "std::fs::read_to_string(log) .expect(\"read fake Git log\") .lines() .map(str::to_string) .collect::<Vec<_>>(), vec![ \"config --null --get core.fsmonitor\".to_string(), \"config --null --type=bool --fixed-value --get core.fsmonitor /tmp/fsmonitor-helper\" .to_string(), format!(\"-c {disabled_hooks} -c core.fsmonitor=false status --porcelain\"), ]");
        (Expect, "read fake Git log") ] }
  let fsmonitor_override_uses_effective_layered_config_value () : scenario =
    { name = "fsmonitor_override_uses_effective_layered_config_value";
      source = "git-utils/src/info.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir";
        "new";
        "args";
        "current_dir";
        "status";
        "code";
        "write_executable";
        "to_str";
        "detect_local_fsmonitor_override";
        "as_path";
        "run_git_command_with_timeout_from";
        "to_vec";
        "read_to_string";
        "lines";
        "map";
        "to_string" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "create repository directory");
        (Expect, "initialize test repository");
        (Assert_eq, "init_status.code(), Some(0), \"initialize test repository\"");
        (Expect, "write layered-config Git");
        (Expect, "global config path");
        (Expect, "write global fsmonitor helper");
        (Assert_eq, "global_status.code(), Some(0), \"write global fsmonitor helper\"");
        (Expect, "write local built-in fsmonitor config");
        (Assert_eq, "local_status.code(), Some(0), \"write local built-in fsmonitor config\"");
        (Expect, "run Git with layered config");
        (Assert_eq, "(output.status.code(), output.stdout), (Some(0), b\"worktree output\\n\".to_vec())");
        (Expect, "read layered-config Git log");
        (Assert_eq, "actual.lines().map(str::to_string).collect::<Vec<_>>(), vec![ \"config --null --get core.fsmonitor\".to_string(), \"version --build-options\".to_string(), format!(\"-c {disabled_hooks} -c core.fsmonitor=true status --porcelain\"), ]") ] }
end
module GitUtilsSrcInfoRemotesTests = struct
  let git_remote_urls_keep_filtered_fetch_remotes () : scenario =
    { name = "git_remote_urls_keep_filtered_fetch_remotes";
      source = "git-utils/src/info/remotes_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "var_os";
        "is_none";
        "new";
        "current_exe";
        "args";
        "env";
        "join";
        "env_remove";
        "status";
        "success";
        "run_git_for_status";
        "git";
        "run_git_for_stdout";
        "try_from";
        "as_str";
        "config";
        "add_config" ];
      steps = [ (Expect, "create temp dir");
        (Expect, "find test executable");
        (Expect, "run test with isolated Git configuration");
        (Assert, "status.success()");
        (Expect, "configure test repository");
        (Expect, "read Git's effective fetch URL");
        (Expect, "parse native fetch URL");
        (Expect, "parse expected remote URL");
        (Expect, "parse expected remote path");
        (Expect, "parse expected local URL");
        (Expect, "parse expected rewritten URL");
        (Expect, "parse expected upstream URL");
        (Expect, "read installed Git's fetch remotes");
        (Expect, "parse reset URL");
        (Expect, "open repository config");
        (Expect, "append non-UTF-8 config");
        (Assert_eq, "complete.as_ref(), Some(&expected)");
        (Expect, "publish unambiguous fetch URLs");
        (Assert_eq, "verified.get(\"upstream\"), expected.get(\"upstream\")");
        (Assert, "!verified.contains_key(\"origin\")");
        (Assert, "!verified.contains_key(\"reset\")");
        (Assert, "!verified.contains_key(\"middle-reset\")");
        (Assert, "verified .iter() .all(|(name, url)| expected.get(name) == Some(url))");
        (Assert, "!verified.contains_key(name)");
        (Assert, "updates .iter() .any(|urls| urls.len() == 1 && urls.get(name) == expected.get(name))");
        (Assert_eq, "updates.into_iter().flatten().collect::<BTreeMap<_, _>>(), expected");
        (Assert_eq, "tokio::spawn(async move { get_git_remote_urls_assume_git_repo(&spawned_repo).await }) .await .expect(\"join remote lookup\"), Some(expected.clone())");
        (Expect, "join remote lookup");
        (Assert_eq, "get_git_remote_urls_assume_git_repo(&repo).await, Some(expected.clone())");
        (Assert_eq, "get_git_remote_urls_assume_git_repo(&repo).await, Some(expected)");
        (Expect, "read installed Git's fetch remotes");
        (Assert, "native.status.success()");
        (Expect, "collect rewritten remotes");
        (Assert_eq, "collected.contains_key(\"empty=fetch\"), native_has_empty") ] }
  let git_remote_urls_ignore_git_config_file_override () : scenario =
    { name = "git_remote_urls_ignore_git_config_file_override";
      source = "git-utils/src/info/remotes_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "var_os";
        "get_git_remote_urls_assume_git_repo";
        "new";
        "from";
        "to_string";
        "try_from";
        "expect";
        "tempdir";
        "path";
        "run_git_for_status";
        "join";
        "append";
        "open";
        "write_all";
        "current_exe";
        "args";
        "env";
        "env_remove";
        "status";
        "success" ];
      steps = [ (Assert_eq, "get_git_remote_urls_assume_git_repo(Path::new(&repo)).await, Some(BTreeMap::from([( \"origin\".to_string(), SanitizedGitUrl::try_from(\"https://repository.invalid/repo.git\") .expect(\"parse repository remote\"), )]))");
        (Expect, "parse repository remote");
        (Expect, "create temp dir");
        (Expect, "initialize test repository");
        (Expect, "open repository config");
        (Expect, "configure repository remote");
        (Expect, "write foreign config");
        (Expect, "find test executable");
        (Expect, "run test with foreign config override");
        (Assert, "status.success()") ] }
end
module GitUtilsSrcStatusTests = struct
  let head_probe_distinguishes_missing_commit_and_unavailable_repository () : scenario =
    { name = "head_probe_distinguishes_missing_commit_and_unavailable_repository";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "get_head_state";
        "path";
        "init";
        "join";
        "ensure_git_baseline_repository";
        "get_head_commit_hash" ];
      steps = [ (Expect, "create repository");
        (Assert_eq, "crate::get_head_state(repository.path()).await, crate::GitHeadState::Unavailable");
        (Expect, "initialize repository");
        (Expect, "write HEAD file");
        (Assert_eq, "crate::get_head_state(repository.path()).await, crate::GitHeadState::Missing");
        (Expect, "create commit");
        (Expect, "read commit");
        (Assert_eq, "crate::get_head_state(repository.path()).await, crate::GitHeadState::Commit(hash)") ] }
  let metadata_status_does_not_execute_submodule_clean_filter () : scenario =
    { name = "metadata_status_does_not_execute_submodule_clean_filter";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "git";
        "new";
        "args";
        "cfg";
        "current_dir";
        "output";
        "expect";
        "success";
        "from_utf8_lossy";
        "path";
        "join";
        "init";
        "to_str";
        "remove_file";
        "options";
        "open";
        "set_modified";
        "from_secs";
        "get_has_changes_in_repo";
        "exists" ];
      steps = [ (Expect, "run git");
        (Assert, "output.status.success(), \"git {args:?} failed: {}\", String::from_utf8_lossy(&output.stderr)");
        (Expect, "create fixture");
        (Expect, "initialize submodule source");
        (Expect, "write baseline");
        (Expect, "initialize parent repository");
        (Expect, "source path");
        (Expect, "remove git pointer");
        (Expect, "initialize task-controlled git directory");
        (Expect, "select task filter");
        (Expect, "modify tracked file");
        (Expect, "open tracked file");
        (Expect, "invalidate cached file metadata");
        (Assert_eq, "get_has_changes_in_repo(&repository, &repository).await, Some(true)");
        (Assert, "!marker.exists(), \"executed submodule clean filter\"");
        (Expect, "run status without the fix");
        (Assert, "output.status.success()");
        (Assert_eq, "std::fs::read_to_string(marker).unwrap(), \"ran\"") ] }
  let status_requests_from_sibling_directories_use_the_known_worktree_root () : scenario =
    { name = "status_requests_from_sibling_directories_use_the_known_worktree_root";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "init";
        "path";
        "join";
        "create_dir";
        "get_worktree_status_in_repo";
        "get_has_changes_in_repo" ];
      steps = [ (Expect, "create repository");
        (Expect, "initialize repository");
        (Expect, "create first directory");
        (Expect, "create second directory");
        (Assert_eq, "results, (CLEAN_STATUS, Some(false))") ] }
  let status_reports_the_commit_for_clean_and_dirty_worktrees () : scenario =
    { name = "status_reports_the_commit_for_clean_and_dirty_worktrees";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "ensure_git_baseline_repository";
        "get_head_commit_hash";
        "get_worktree_status_in_repo";
        "clone";
        "join";
        "args";
        "current_dir";
        "status";
        "success" ];
      steps = [ (Expect, "create repository");
        (Expect, "create initial commit");
        (Expect, "read HEAD");
        (Assert_eq, "get_worktree_status_in_repo(root, root).await, Some(expected.clone())");
        (Expect, "create untracked file");
        (Assert_eq, "get_worktree_status_in_repo(root, root).await, Some(expected)");
        (Assert, "std::process::Command::new(\"git\") .args([\"config\", \"status.renames\", \"invalid\"]) .current_dir(root) .status() .expect(\"configure invalid status setting\") .success()");
        (Expect, "configure invalid status setting");
        (Assert_eq, "get_worktree_status_in_repo(root, root).await, None") ] }
  let change_probe_only_returns_git_verified_positive_status () : scenario =
    { name = "change_probe_only_returns_git_verified_positive_status";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "ensure_git_baseline_repository";
        "join";
        "create_dir";
        "get_head_commit_hash";
        "probe_worktree_changes";
        "to_path_buf";
        "args";
        "current_dir";
        "status";
        "success" ];
      steps = [ (Expect, "create repository");
        (Expect, "create initial commit");
        (Expect, "create nested cwd");
        (Expect, "read HEAD");
        (Assert_eq, "probe_worktree_changes(&cwd, root).await, None");
        (Expect, "create candidate directory");
        (Expect, "create untracked leaf");
        (Assert_eq, "probe_worktree_changes(&cwd, root).await, Some(( root.to_path_buf(), GitWorktreeStatus { head_commit_hash: Some(head), has_changes: true, } ))");
        (Assert, "std::process::Command::new(\"git\") .args([\"config\", \"status.showUntrackedFiles\", \"no\"]) .current_dir(root) .status() .expect(\"configure hidden untracked files\") .success()");
        (Expect, "configure hidden untracked files");
        (Assert_eq, "probe_worktree_changes(&cwd, root).await, None") ] }
  let concurrent_change_probes_share_one_scan () : scenario =
    { name = "concurrent_change_probes_share_one_scan";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "let";
        "channel";
        "share_git_run";
        "change_probe_runs";
        "clone";
        "ok";
        "pin_mut";
        "poll";
        "is_pending";
        "fetch_add";
        "send";
        "join";
        "load" ];
      steps = [ (Expect, "create repository");
        (Assert, "futures::poll!(&mut first).is_pending()");
        (Assert, "futures::poll!(&mut second).is_pending()");
        (Expect, "release shared probe");
        (Assert_eq, "tokio::join!(first, second), (DIRTY_STATUS, DIRTY_STATUS)");
        (Assert_eq, "scans.load(Ordering::Relaxed), 0") ] }
  let change_probes_do_not_share_sibling_cwds_or_full_status () : scenario =
    { name = "change_probes_do_not_share_sibling_cwds_or_full_status";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "join";
        "let";
        "share_git_run";
        "change_probe_runs";
        "clone";
        "yield_now";
        "share_git_status_run" ];
      steps = [ (Expect, "create repository");
        (Assert_eq, "(first, second, full), (CLEAN_STATUS, DIRTY_STATUS, DIRTY_STATUS)") ] }
  let porcelain_status_accepts_sha256_and_non_utf8_path_bytes () : scenario =
    { name = "porcelain_status_accepts_sha256_and_non_utf8_path_bytes";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat";
        "head";
        "into_bytes";
        "extend_from_slice";
        "parse_worktree_status";
        "new" ];
      steps = [ (Assert_eq, "parse_worktree_status(&output), Some(GitWorktreeStatus { head_commit_hash: Some(GitSha::new(&hash)), has_changes: true })") ] }
  let porcelain_status_requires_one_valid_head_observation () : scenario =
    { name = "porcelain_status_requires_one_valid_head_observation";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "as_slice";
        "oid";
        "parse_worktree_status" ];
      steps = [ (Assert_eq, "parse_worktree_status(output), None") ] }
  let status_keys_coalesce_symlink_aliases_of_the_same_worktree () : scenario =
    { name = "status_keys_coalesce_symlink_aliases_of_the_same_worktree";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "join";
        "create_dir";
        "symlink";
        "canonical_worktree_root" ];
      steps = [ (Expect, "create temp directory");
        (Expect, "create repository");
        (Expect, "create repository alias");
        (Assert_eq, "key, alias_key") ] }
  let concurrent_status_requests_share_one_repository_scan () : scenario =
    { name = "concurrent_status_requests_share_one_repository_scan";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "join_all";
        "map";
        "clone";
        "share_git_status_run";
        "fetch_add";
        "sleep";
        "from_millis";
        "load" ];
      steps = [ (Expect, "create repository");
        (Assert_eq, "results, vec![DIRTY_STATUS; 32]");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 1") ] }
  let status_requests_do_not_share_different_repositories () : scenario =
    { name = "status_requests_do_not_share_different_repositories";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "canonical_worktree_root";
        "path";
        "clone";
        "join";
        "share_git_status_run";
        "fetch_add";
        "sleep";
        "from_millis";
        "load" ];
      steps = [ (Expect, "create first repository");
        (Expect, "create second repository");
        (Assert_eq, "results, (CLEAN_STATUS, DIRTY_STATUS)");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 2") ] }
  let completed_status_requests_start_fresh_scans_and_prune_expired_entries () : scenario =
    { name = "completed_status_requests_start_fresh_scans_and_prune_expired_entries";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "clone";
        "share_git_status_run";
        "fetch_add";
        "load";
        "git_status_runs";
        "lock";
        "unwrap_or_else";
        "contains_key" ];
      steps = [ (Expect, "create first repository");
        (Assert_eq, "share_git_status_run(first_key.clone(), move || async move { first_scan_count.fetch_add(1, Ordering::Relaxed); DIRTY_STATUS }) .await, DIRTY_STATUS");
        (Assert_eq, "share_git_status_run(first_key.clone(), move || async move { second_scan_count.fetch_add(1, Ordering::Relaxed); CLEAN_STATUS }) .await, CLEAN_STATUS");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 2");
        (Expect, "create second repository");
        (Assert_eq, "share_git_status_run(second_repository.path().to_path_buf(), move || async move { third_scan_count.fetch_add(1, Ordering::Relaxed); DIRTY_STATUS }) .await, DIRTY_STATUS");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 3");
        (Assert, "!git_status_runs() .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) .contains_key(&first_key)") ] }
  let completed_status_requests_are_not_reused_while_a_consumer_retains_them () : scenario =
    { name = "completed_status_requests_are_not_reused_while_a_consumer_retains_them";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "let";
        "channel";
        "clone";
        "spawn";
        "share_git_status_run";
        "fetch_add";
        "ok";
        "yield_now";
        "git_status_runs";
        "lock";
        "unwrap_or_else";
        "get";
        "and_then";
        "send";
        "peek";
        "load" ];
      steps = [ (Expect, "create repository");
        (Expect, "retain the pending shared status scan");
        (Expect, "release shared status scan");
        (Assert_eq, "first.await.expect(\"status task completed\"), DIRTY_STATUS");
        (Expect, "status task completed");
        (Assert_eq, "retained_result.peek(), Some(&DIRTY_STATUS)");
        (Assert_eq, "result, CLEAN_STATUS");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 2");
        (Assert_eq, "retained_result.peek(), Some(&DIRTY_STATUS)") ] }
  let canceling_one_consumer_preserves_the_shared_status_scan () : scenario =
    { name = "canceling_one_consumer_preserves_the_shared_status_scan";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "let";
        "channel";
        "clone";
        "spawn";
        "share_git_status_run";
        "fetch_add";
        "ok";
        "yield_now";
        "abort";
        "expect_err";
        "is_cancelled";
        "load";
        "send";
        "git_status_runs";
        "lock";
        "unwrap_or_else" ];
      steps = [ (Expect, "create repository");
        (Assert, "second .await .expect_err(\"consumer was canceled\") .is_cancelled()");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 1");
        (Expect, "release shared status scan");
        (Assert_eq, "first.await.expect(\"status task completed\"), DIRTY_STATUS");
        (Expect, "status task completed");
        (Assert, "git_status_runs() .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) .get(&key) .and_then(WeakShared::upgrade) .is_none()") ] }
  let canceling_the_last_consumer_allows_a_fresh_status_scan () : scenario =
    { name = "canceling_the_last_consumer_allows_a_fresh_status_scan";
      source = "git-utils/src/status_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "expect";
        "path";
        "to_path_buf";
        "clone";
        "spawn";
        "share_git_status_run";
        "fetch_add";
        "pending";
        "yield_now";
        "load";
        "abort";
        "expect_err";
        "is_cancelled";
        "git_status_runs";
        "lock";
        "unwrap_or_else";
        "get";
        "and_then";
        "is_none" ];
      steps = [ (Expect, "create repository");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 1");
        (Assert, "first .await .expect_err(\"consumer was canceled\") .is_cancelled()");
        (Assert_eq, "result, CLEAN_STATUS");
        (Assert_eq, "scan_count.load(Ordering::Relaxed), 2");
        (Assert, "git_status_runs() .lock() .unwrap_or_else(std::sync::PoisonError::into_inner) .get(&key) .and_then(WeakShared::upgrade) .is_none()") ] }
end
module GitUtilsSrcWorktreeTests = struct
  let repository_with_linked_checkout () : scenario =
    { name = "repository_with_linked_checkout";
      source = "git-utils/src/worktree_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "tempdir";
        "expect";
        "path";
        "join";
        "create_dir_all";
        "display" ];
      steps = [ (Expect, "temporary repository");
        (Expect, "primary nested directory");
        (Expect, "linked nested directory");
        (Expect, "worktree administrative directory");
        (Expect, "primary repository HEAD");
        (Expect, "common directory");
        (Expect, "linked checkout backlink");
        (Expect, "linked checkout git file") ] }
  let repository_identity_is_shared_by_primary_and_linked_checkouts () : scenario =
    { name = "repository_identity_is_shared_by_primary_and_linked_checkouts";
      source = "git-utils/src/worktree_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let";
        "repository_with_linked_checkout";
        "canonicalize_native";
        "join";
        "expect";
        "from_absolute_path_checked";
        "from";
        "repository_identity";
        "clone";
        "linked_worktree_cwds" ];
      steps = [ (Expect, "primary cwd");
        (Expect, "linked cwd");
        (Expect, "common git directory");
        (Expect, "absolute common directory");
        (Expect, "primary checkout");
        (Expect, "absolute primary checkout");
        (Assert_eq, "repository_identity(&primary_cwd), Some(expected.clone())");
        (Assert_eq, "repository_identity(&linked_cwd), Some(expected)");
        (Assert_eq, "linked_worktree_cwds(&linked_cwd), Some(vec![linked_cwd, primary_cwd])") ] }
  let linked_worktree_discovery_preserves_logical_working_directory_aliases () : scenario =
    { name = "linked_worktree_discovery_preserves_logical_working_directory_aliases";
      source = "git-utils/src/worktree_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let";
        "repository_with_linked_checkout";
        "path";
        "join";
        "symlink";
        "expect";
        "canonicalize";
        "linked_worktree_cwds" ];
      steps = [ (Expect, "checkout alias");
        (Expect, "primary cwd");
        (Expect, "linked cwd");
        (Assert_eq, "linked_worktree_cwds(&logical_cwd), Some(vec![logical_cwd, canonical_cwd, linked_cwd])") ] }
  let linked_worktree_discovery_rejects_mismatched_backlinks () : scenario =
    { name = "linked_worktree_discovery_rejects_mismatched_backlinks";
      source = "git-utils/src/worktree_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let";
        "repository_with_linked_checkout";
        "canonicalize_native";
        "join";
        "expect";
        "display";
        "to_string";
        "repository_identity";
        "linked_worktree_cwds" ];
      steps = [ (Expect, "primary cwd");
        (Expect, "invalid worktree backlink");
        (Assert_eq, "repository_identity(&linked.join(\"nested\")), None");
        (Assert_eq, "linked_worktree_cwds(&primary_cwd), Some(vec![primary_cwd])") ] }
  let linked_worktree_discovery_rejects_relative_directory_symlink_escapes () : scenario =
    { name = "linked_worktree_discovery_rejects_relative_directory_symlink_escapes";
      source = "git-utils/src/worktree_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let";
        "repository_with_linked_checkout";
        "canonicalize";
        "join";
        "expect";
        "path";
        "create_dir";
        "remove_dir";
        "symlink";
        "linked_worktree_cwds" ];
      steps = [ (Expect, "primary cwd");
        (Expect, "outside directory");
        (Expect, "remove linked nested directory");
        (Expect, "escaping symlink");
        (Assert_eq, "linked_worktree_cwds(&primary_cwd), Some(vec![primary_cwd])") ] }
end
let all_scenarios : scenario list =
  [ GitUtilsSrcApply.env_lock ();
    GitUtilsSrcApply.read_file_normalized ();
    GitUtilsSrcApply.extract_paths_handles_quoted_headers ();
    GitUtilsSrcApply.extract_paths_ignores_dev_null_header ();
    GitUtilsSrcApply.extract_paths_unescapes_c_style_in_quoted_headers ();
    GitUtilsSrcApply.parse_output_unescapes_quoted_paths ();
    GitUtilsSrcApply.apply_add_success ();
    GitUtilsSrcApply.apply_modify_conflict ();
    GitUtilsSrcApply.apply_modify_skipped_missing_index ();
    GitUtilsSrcApply.apply_then_revert_success ();
    GitUtilsSrcApply.revert_preflight_does_not_stage_index ();
    GitUtilsSrcApply.preflight_blocks_partial_changes ();
    GitUtilsSrcBaseline.reset_creates_fresh_baseline ();
    GitUtilsSrcBaseline.ensure_recovers_from_unborn_repository ();
    GitUtilsSrcBaseline.write_index_ignores_configured_hooks_path ();
    GitUtilsSrcBaseline.diff_reports_added_modified_and_deleted_files ();
    GitUtilsSrcBaseline.reset_drops_previous_history ();
    GitUtilsSrcBaseline.status_scan_does_not_write_added_file_blobs ();
    GitUtilsSrcBaseline.reports_executable_bit_changes_as_modified ();
    GitUtilsSrcBaselineRecoveryTests.concurrent_operations_share_the_workspace_lock ();
    GitUtilsSrcBaselineRecoveryTests.baseline_ignores_replacement_refs ();
    GitUtilsSrcBaselineRecoveryTests.interrupted_reset_replays_working_files ();
    GitUtilsSrcBranch.run_git_in ();
    GitUtilsSrcBranch.run_git_stdout ();
    GitUtilsSrcBranch.init_test_repo ();
    GitUtilsSrcBranch.merge_base_returns_shared_commit ();
    GitUtilsSrcBranch.merge_base_prefers_upstream_when_remote_ahead ();
    GitUtilsSrcBranch.merge_base_returns_none_when_branch_missing ();
    GitUtilsSrcDiffTests.remote_diff_preserves_slashes_in_the_default_branch_name ();
    GitUtilsSrcDiffTests.tracked_and_untracked_patches_preserve_order_and_apply ();
    GitUtilsSrcDiffTests.untracked_collections_bound_children_independently_and_skip_failed_files ();
    GitUtilsSrcFsmonitorTests.detects_supported_builtin_fsmonitor_values ();
    GitUtilsSrcFsmonitorTests.config_args ();
    GitUtilsSrcFsmonitorTests.typed_config_args ();
    GitUtilsSrcFsmonitorTests.capability_args ();
    GitUtilsSrcFsmonitorTests.fsmonitor_capability ();
    GitUtilsSrcGitProcessTests.assert_timed_out_git_wrapper_does_not_leave_child_process_running ();
    GitUtilsSrcGitProcessTests.timed_out_git_wrapper_does_not_leave_child_process_running ();
    GitUtilsSrcGitProcessTests.timed_out_exited_git_wrapper_does_not_leave_child_process_running ();
    GitUtilsSrcInfo.git_metadata_commands_do_not_inherit_stdin ();
    GitUtilsSrcInfo.canonicalize_git_remote_url_normalizes_github_variants ();
    GitUtilsSrcInfo.canonicalize_git_remote_url_handles_ghe_without_lowercasing_path ();
    GitUtilsSrcInfo.canonicalize_git_remote_url_rejects_non_repository_values ();
    GitUtilsSrcInfo.git_metadata_collection_sanitizes_rewritten_remote_credentials ();
    GitUtilsSrcInfo.local_git_branches_excludes_detached_head_entry ();
    GitUtilsSrcInfo.fsmonitor_override_rejects_configured_helper ();
    GitUtilsSrcInfo.fsmonitor_override_uses_effective_layered_config_value ();
    GitUtilsSrcInfoRemotesTests.git_remote_urls_keep_filtered_fetch_remotes ();
    GitUtilsSrcInfoRemotesTests.git_remote_urls_ignore_git_config_file_override ();
    GitUtilsSrcStatusTests.head_probe_distinguishes_missing_commit_and_unavailable_repository ();
    GitUtilsSrcStatusTests.metadata_status_does_not_execute_submodule_clean_filter ();
    GitUtilsSrcStatusTests.status_requests_from_sibling_directories_use_the_known_worktree_root ();
    GitUtilsSrcStatusTests.status_reports_the_commit_for_clean_and_dirty_worktrees ();
    GitUtilsSrcStatusTests.change_probe_only_returns_git_verified_positive_status ();
    GitUtilsSrcStatusTests.concurrent_change_probes_share_one_scan ();
    GitUtilsSrcStatusTests.change_probes_do_not_share_sibling_cwds_or_full_status ();
    GitUtilsSrcStatusTests.porcelain_status_accepts_sha256_and_non_utf8_path_bytes ();
    GitUtilsSrcStatusTests.porcelain_status_requires_one_valid_head_observation ();
    GitUtilsSrcStatusTests.status_keys_coalesce_symlink_aliases_of_the_same_worktree ();
    GitUtilsSrcStatusTests.concurrent_status_requests_share_one_repository_scan ();
    GitUtilsSrcStatusTests.status_requests_do_not_share_different_repositories ();
    GitUtilsSrcStatusTests.completed_status_requests_start_fresh_scans_and_prune_expired_entries ();
    GitUtilsSrcStatusTests.completed_status_requests_are_not_reused_while_a_consumer_retains_them ();
    GitUtilsSrcStatusTests.canceling_one_consumer_preserves_the_shared_status_scan ();
    GitUtilsSrcStatusTests.canceling_the_last_consumer_allows_a_fresh_status_scan ();
    GitUtilsSrcWorktreeTests.repository_with_linked_checkout ();
    GitUtilsSrcWorktreeTests.repository_identity_is_shared_by_primary_and_linked_checkouts ();
    GitUtilsSrcWorktreeTests.linked_worktree_discovery_preserves_logical_working_directory_aliases ();
    GitUtilsSrcWorktreeTests.linked_worktree_discovery_rejects_mismatched_backlinks ();
    GitUtilsSrcWorktreeTests.linked_worktree_discovery_rejects_relative_directory_symlink_escapes () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
