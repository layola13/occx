(* Differential-loop scan registry expansion,
   round 19 (tools side).  Registration only: no
   comparison is executed here (hard rule to
   2026-12-24 07:36 CST).  Extends rounds 17-18
   (99 entries) with the git-utils / file-system
   surfaces transcribed this round.
   Classification per CONTRACT section 7.

   ococ reuse (copy-style): Codex_differential_scan
   _body entry type and Codex_differential_scan_utils
   _body counts reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_utils = Codex_differential_scan_utils_body

let entry = Scan.entry

let git_filesystem_scan_entries =
  [
    entry "git tooling error wording" "git-utils/src/errors.rs"
      "codex_git_utils_body" Scan.Error_wording "none-known";
    entry "git process spawn/kill-tree/timeout" "git-utils/src/git_process.rs"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "git operations argv + 128 mapping" "git-utils/src/operations.rs"
      "codex_git_utils_body" Scan.State_compare "none-known";
    entry "decode git path ansi-c gate" "git-utils/src/operations.rs decode_git_path"
      "codex_git_utils_body" Scan.Render_bytes "gix-oracle";
    entry "git config override env encoding" "git-utils/src/operations.rs git_config_override_env"
      "codex_git_utils_body" Scan.Wire_bytes "none-known";
    entry "merge base upstream-ahead preference" "git-utils/src/branch.rs"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "porcelain v2 worktree status parse" "git-utils/src/status.rs parse_worktree_status"
      "codex_git_utils_body" Scan.Render_bytes "none-known";
    entry "git status run sharing + probe dirs" "git-utils/src/status.rs share/probe"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "fsmonitor override detection" "git-utils/src/fsmonitor.rs"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "repository identity link validation" "git-utils/src/worktree.rs repository_identity"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "linked worktree cwd discovery" "git-utils/src/worktree.rs linked_worktree_cwds"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "git trust checkout discovery" "git-utils/src/trust.rs find_checkout"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "git trust worktree validation" "git-utils/src/trust.rs validate_checkout"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "collect git info partial probes" "git-utils/src/info.rs collect_git_info"
      "codex_git_utils_body" Scan.State_compare "oracle-skew";
    entry "git head state missing vs unavailable" "git-utils/src/info.rs get_head_state"
      "codex_git_utils_body" Scan.Error_wording "none-known";
    entry "canonicalize git remote url" "git-utils/src/info.rs canonicalize_git_remote_url"
      "codex_git_utils_body" Scan.Render_bytes "none-known";
    entry "recent commits log parse" "git-utils/src/info.rs recent_commits"
      "codex_git_utils_body" Scan.Render_bytes "none-known";
    entry "default branch + branch ancestry" "git-utils/src/info.rs get_default_branch/ancestry"
      "codex_git_utils_body" Scan.State_compare "host-injection";
    entry "closest remote sha + diff to remote" "git-utils/src/info.rs find_closest_sha/diff"
      "codex_git_utils_body" Scan.Render_bytes "host-injection";
    entry "remote urls config parse + publish" "git-utils/src/info/remotes.rs"
      "codex_git_utils_body" Scan.State_compare "sanitizer-oracle";
    entry "empty fetch url reset probe" "git-utils/src/info/remotes.rs git_resets_empty_fetch_url"
      "codex_git_utils_body" Scan.State_compare "git-version-dependent";
    entry "git apply argv + cfg env + log render" "git-utils/src/apply.rs apply_git_patch"
      "codex_git_apply_baseline_body" Scan.Render_bytes "host-injection";
    entry "extract paths from patch headers" "git-utils/src/apply.rs extract_paths_from_patch"
      "codex_git_apply_baseline_body" Scan.Render_bytes "none-known";
    entry "parse git apply output precedence" "git-utils/src/apply.rs parse_git_apply_output"
      "codex_git_apply_baseline_body" Scan.Render_bytes "regex-shape-approx";
    entry "baseline ensure/reset/version gate" "git-utils/src/baseline.rs ensure/reset"
      "codex_git_apply_baseline_body" Scan.State_compare "gix-oracle";
    entry "baseline lock + discard order" "git-utils/src/baseline.rs with_baseline_lock"
      "codex_git_apply_baseline_body" Scan.State_compare "host-injection";
    entry "baseline diff entries + mode labels" "git-utils/src/baseline.rs diff_entries/render"
      "codex_git_apply_baseline_body" Scan.Render_bytes "similar-diff-oracle";
    entry "file-system option/metadata serde shapes" "file-system/src/lib.rs shapes"
      "codex_file_system_body" Scan.Wire_bytes "none-known";
    entry "exec permission profile serde tagging" "file-system/src/lib.rs Exec* + serde module"
      "codex_file_system_body" Scan.Wire_bytes "none-known";
    entry "sandbox context wire legacy cwd rule" "file-system/src/lib.rs WireFileSystemSandboxContext"
      "codex_file_system_body" Scan.Wire_bytes "oracle-skew";
    entry "executor fs trait defaults" "file-system/src/lib.rs ExecutorFileSystem"
      "codex_file_system_body" Scan.Error_wording "none-known";
    entry "find-up lexical probe order + policy" "file-system/src/find_up.rs"
      "codex_file_system_body" Scan.State_compare "host-injection";
    entry "metadata batch bounds + fallback order" "file-system/src/metadata_batch.rs"
      "codex_file_system_body" Scan.State_compare "none-known";
    entry "nfs detection linux/macos" "file-system/src/nfs.rs"
      "codex_file_system_body" Scan.State_compare "host-injection";
    entry "local logs dir deferred init lock" "file-system/src/local_logs.rs"
      "codex_file_system_body" Scan.State_compare "host-injection";
    entry "environment accessor key + watch gate" "file-system/src/environment_accessor.rs"
      "codex_file_system_body" Scan.State_compare "none-known";
  ]

let git_filesystem_scan_entry_count = List.length git_filesystem_scan_entries

let git_filesystem_scan_method_counts =
  let count method_ =
    List.length
      (List.filter (fun e -> e.Scan.method_ = method_)
         git_filesystem_scan_entries)
  in
  [ (Scan.Tool_round_bytes, count Scan.Tool_round_bytes);
    (Scan.State_compare, count Scan.State_compare);
    (Scan.Golden_snapshot, count Scan.Golden_snapshot);
    (Scan.Wire_bytes, count Scan.Wire_bytes);
    (Scan.Render_bytes, count Scan.Render_bytes);
    (Scan.Score_order, count Scan.Score_order);
    (Scan.Error_wording, count Scan.Error_wording) ]

let combined_scan_entry_count =
  Scan_utils.combined_scan_entry_count + git_filesystem_scan_entry_count

let git_filesystem_scan_surfaces_unique =
  let names = List.map (fun e -> e.Scan.surface) git_filesystem_scan_entries in
  List.length names
  = List.length (List.sort_uniq String.compare names)
