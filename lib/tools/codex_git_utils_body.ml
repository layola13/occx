(* git-utils crate body, round 19 (tools side).
   Semantic transcription of upstream codex-rs
   git-utils/src/{lib,errors,platform,git_process,
   operations,branch,status,fsmonitor,worktree,trust,
   info,info/remotes}.rs
   (apply/baseline in Codex_git_apply_baseline_body) -- the
   "git-utils/file-system full bodies beyond decision
   layer" long tail registered after round 18.  Pure
   steps over injected process/filesystem results:
   argv/env construction, output parsing, validation
   order, error wording, sharing/deadline state
   machines.  No process is spawned, no repository is
   read, no network is touched (hard rule to
   2026-12-24 07:36 CST); the integrator owns spawn,
   gix object access and filesystem effects against
   these bodies.
   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_utils_path_body lexical helpers and
   Codex_shell_snapshot_body trim/split helpers reused
   unchanged; Codex_git_npm_powershell_body process-plan shape
   is the semantic reference for argv plans (plugin
   git policy itself stays there, not duplicated).
   Credential-bearing remote URLs are handled
   presence/shape/redaction only: SanitizedGitUrl is
   an injected oracle, raw userinfo never stored. *)
module Path_body = Codex_utils_path_body
module Body = Codex_shell_snapshot_body
let starts_with = Path_body.starts_with
let ends_with = Path_body.ends_with
let strip_prefix = Path_body.strip_prefix
let split_on = Path_body.split_on
let ascii_lower = Path_body.ascii_lower
let trim = Body.trim
let split_once = Body.split_once
let contains_sub = Body.contains_sub
let strip_suffix s suffix =
  if ends_with s suffix then
    Some (String.sub s 0 (String.length s - String.length suffix))
  else None
let trim_end_matches s c =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n
let trim_matches s c =
  trim_end_matches (Path_body.trim_start_matches s c) c
let trim_start_ws s =
  let i = ref 0 in
  while
    !i < String.length s
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
       || s.[!i] = '\r')
  do
    incr i
  done;
  String.sub s !i (String.length s - !i)
let trim_end_ws s =
  let n = ref (String.length s) in
  while
    !n > 0
    && (s.[!n - 1] = ' ' || s.[!n - 1] = '\t'
       || s.[!n - 1] = '\n' || s.[!n - 1] = '\r')
  do
    decr n
  done;
  String.sub s 0 !n
(* Rust str::lines: split on \n, strip a trailing \r
   per line, no final empty line. *)
let rust_lines s =
  if s = "" then []
  else
    let parts = split_on '\n' s in
    let parts =
      if ends_with s "\n" then
        match List.rev parts with
        | _ :: rest -> List.rev rest
        | [] -> []
      else parts
    in
    List.map
      (fun l ->
        if ends_with l "\r" then String.sub l 0 (String.length l - 1)
        else l)
      parts
let is_ascii_hexdigit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')
let all_chars p s =
  let rec go i = i >= String.length s || (p s.[i] && go (i + 1)) in
  go 0
let eq_ignore_ascii_case a b = ascii_lower a = ascii_lower b
let parent_path path =
  let p = trim_end_matches path '/' in
  if p = "" then None
  else
    match String.rindex_opt p '/' with
    | None -> None
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub p 0 i)
let basename_path path =
  let p = trim_end_matches path '/' in
  match String.rindex_opt p '/' with
  | None -> p
  | Some i -> String.sub p (i + 1) (String.length p - i - 1)
let join_path base comp =
  if base = "" then comp
  else if ends_with base "/" then base ^ comp
  else base ^ "/" ^ comp
let is_absolute_path p = starts_with p "/"
(* Path::join semantics for the lexical layer: an
   absolute component replaces the base. *)
let path_join base comp =
  if is_absolute_path comp then comp else join_path base comp
let strip_path_prefix ~prefix path =
  if path = prefix then Some ""
  else
    match strip_prefix path (prefix ^ "/") with
    | Some rest -> Some rest
    | None -> None

(* ============================================================ *)
(* lib.rs + errors.rs + platform.rs                             *)
(* ============================================================ *)
(* Rejects implicitly discovered bare repositories
   while preserving explicit GIT_DIR/--git-dir. *)
let safe_bare_repository_config = "safe.bareRepository=explicit"
let public_exports =
  [ "ApplyGitRequest"; "ApplyGitResult"; "apply_git_patch";
    "extract_paths_from_patch"; "parse_git_apply_output";
    "stage_paths"; "GitBaselineChange";
    "GitBaselineChangeStatus"; "GitBaselineDiff";
    "diff_since_latest_init";
    "ensure_git_baseline_repository";
    "reset_git_repository"; "merge_base_with_head";
    "SanitizedGitUrl"; "GitSha"; "GitToolingError";
    "FsmonitorOverride"; "FsmonitorProbeRunner";
    "detect_fsmonitor_override"; "CommitLogEntry";
    "GitDiffToRemote"; "GitHeadState"; "GitInfo";
    "canonicalize_git_remote_url"; "collect_git_info";
    "current_branch_name"; "default_branch_name";
    "get_git_origin_url"; "get_git_remote_urls";
    "get_git_remote_urls_assume_git_repo";
    "get_git_repo_root"; "get_head_commit_hash";
    "get_head_state"; "git_diff_to_remote";
    "local_git_branches"; "observe_git_remote_urls";
    "recent_commits"; "decode_git_path";
    "git_config_override_env"; "create_symlink";
    "GitWorktreeStatus"; "get_has_changes_in_repo";
    "get_worktree_status_in_repo";
    "probe_worktree_changes"; "GitCheckout";
    "discover_git_checkout";
    "resolve_root_git_project_for_trust";
    "resolve_root_git_project_uri_for_trust";
    "RepositoryIdentity"; "linked_worktree_cwds";
    "repository_identity" ]
(* GitToolingError (thiserror wording verbatim).
   status_display is ExitStatus Display injected;
   path_debug is PathBuf Debug ({path:?}). *)
type git_tooling_error =
  | Git_command of {
      command : string;
      status_display : string;
      status_code : int option;
      stderr : string;
    }
  | Git_output_utf8 of { command : string }
  | Not_a_git_repository of { path_debug : string }
  | Non_relative_path of { path_debug : string }
  | Path_escapes_repository of { path_debug : string }
  | Path_prefix of string
  | Walkdir of string
  | Io of string
let git_tooling_error_display = function
  | Git_command { command; status_display; stderr; _ } ->
      Printf.sprintf "git command `%s` failed with status %s: %s"
        command status_display stderr
  | Git_output_utf8 { command } ->
      Printf.sprintf
        "git command `%s` produced non-UTF-8 output" command
  | Not_a_git_repository { path_debug } ->
      Printf.sprintf "%s is not a git repository" path_debug
  | Non_relative_path { path_debug } ->
      Printf.sprintf
        "path %s must be relative to the repository root"
        path_debug
  | Path_escapes_repository { path_debug } ->
      Printf.sprintf "path %s escapes the repository root"
        path_debug
  | Path_prefix _ -> "failed to process path inside worktree"
  | Walkdir msg -> msg
  | Io msg -> msg
(* platform::create_symlink: unix ignores source and
   links link_target verbatim; windows stats the
   source (symlink_metadata) and picks dir vs file
   symlink by is_symlink_dir; other platforms are a
   compile_error. *)
type symlink_plan =
  | Symlink_unix of { target : string; destination : string }
  | Symlink_windows_dir of { target : string; destination : string }
  | Symlink_windows_file of { target : string; destination : string }
  | Symlink_unsupported_platform
let create_symlink_plan ~platform ~source_is_symlink_dir
    ~link_target ~destination =
  match platform with
  | `Unix ->
      Symlink_unix { target = link_target; destination }
  | `Windows ->
      if source_is_symlink_dir then
        Symlink_windows_dir { target = link_target; destination }
      else
        Symlink_windows_file { target = link_target; destination }
  | `Other -> Symlink_unsupported_platform
let symlink_unsupported_message =
  "codex-git symlink support is only implemented for Unix and Windows"

(* ============================================================ *)
(* git_process.rs                                               *)
(* ============================================================ *)
(* spawn_git_command order: scrub non-inheritable env
   first, unix process_group(0), kill_on_drop(true),
   stdin null / stdout+stderr piped; windows spawns
   through JobObject::spawn_running_background.
   Any spawn failure (or missing child id on unix)
   collapses to None -- callers never see the error. *)
type git_spawn_plan = {
  scrub_non_inheritable_env : bool;
  unix_process_group_zero : bool;
  kill_on_drop : bool;
  stdin_null : bool;
  stdout_piped : bool;
  stderr_piped : bool;
  windows_job_object_background : bool;
}
let git_spawn_plan ~windows =
  { scrub_non_inheritable_env = true;
    unix_process_group_zero = not windows;
    kill_on_drop = true;
    stdin_null = true;
    stdout_piped = true;
    stderr_piped = true;
    windows_job_object_background = windows }
(* KillGitProcessTreeOnDrop: unix armed flag starts
   true and is disarmed only on successful wait;
   drop while armed kills the whole process group
   (error ignored).  Windows holds the JobObject;
   on success preserve_descendants must succeed or
   the whole result is None. *)
type kill_tree_state = {
  armed : bool;
  has_job : bool;
  descendants_preserved : bool;
}
let kill_tree_on_spawn ~windows =
  { armed = not windows; has_job = windows;
    descendants_preserved = false }
type git_wait_outcome =
  | Wait_output of string (* stdout; stderr/status beside it *)
  | Wait_none
(* wait_for_git_command_with_timeout_output: timeout
   or wait error -> None (tree killed on drop);
   success -> disarm (unix) / preserve descendants
   (windows, failure -> None). *)
let git_wait_decision ~windows ~timed_out ~wait_ok
    ~preserve_descendants_ok =
  if timed_out || not wait_ok then `None_kill_tree
  else if windows && not preserve_descendants_ok then `None
  else `Some_output_disarmed

(* ============================================================ *)
(* operations.rs                                                *)
(* ============================================================ *)
let disabled_hooks_path ~windows =
  if windows then "NUL" else "/dev/null"
(* decode_git_path: gix ansi_c undo must consume the
   whole line and yield valid UTF-8, else None --
   never substitute a different filename.  The undo
   itself is the injected oracle; here the consumed
   length + utf8 gates are exact. *)
let decode_git_path_gate ~line_len ~consumed ~utf8_ok ~decoded =
  if consumed <> line_len then None
  else if not utf8_ok then None
  else Some decoded
(* git_config_override_env: empty -> no env at all;
   otherwise GIT_CONFIG_COUNT first, then KEY_i /
   VALUE_i pairs in order.  Equals signs inside keys
   are data, not separators. *)
let git_config_override_env overrides =
  match overrides with
  | [] -> []
  | _ ->
      ("GIT_CONFIG_COUNT", string_of_int (List.length overrides))
      :: List.concat
           (List.mapi
              (fun i (k, v) ->
                [ (Printf.sprintf "GIT_CONFIG_KEY_%d" i, k);
                  (Printf.sprintf "GIT_CONFIG_VALUE_%d" i, v) ])
              overrides)
(* run_git argv: -c safe.bareRepository=explicit,
   -c core.hooksPath=<disabled>, then caller args.
   Background command, cwd=dir, caller env applied
   before scrub_non_inheritable_env_vars. *)
let run_git_argv ~windows args =
  [ "-c"; safe_bare_repository_config; "-c";
    "core.hooksPath=" ^ disabled_hooks_path ~windows ]
  @ args
let build_command_string args =
  match args with
  | [] -> "git"
  | _ -> "git " ^ String.concat " " args
(* run_git result shaping: nonzero -> GitCommand with
   lossy-trimmed stderr; spawn io error propagates
   as Io.  run_git_for_stdout additionally trims and
   maps invalid UTF-8 to GitOutputUtf8 carrying the
   full command string (prefixes included). *)
let run_git_stdout_result ~command ~success ~stdout ~utf8_ok =
  if not success then `Git_command_error
  else if not utf8_ok then
    `Error (Git_output_utf8 { command })
  else `Ok (trim stdout)
(* ensure_git_repository: rev-parse
   --is-inside-work-tree; trimmed "true" ok, any
   other success or exit 128 -> NotAGitRepository,
   other errors propagate unchanged. *)
let ensure_git_repository_argv =
  [ "rev-parse"; "--is-inside-work-tree" ]
let ensure_git_repository_decision ~path_debug result =
  match result with
  | `Ok output when trim output = "true" -> `Ok
  | `Ok _ -> `Error (Not_a_git_repository { path_debug })
  | `Error (Git_command { status_code = Some 128; _ }) ->
      `Error (Not_a_git_repository { path_debug })
  | `Error e -> `Error e
(* resolve_head: rev-parse --verify HEAD; exit 128
   -> Ok None (unborn), other errors propagate. *)
let resolve_head_argv = [ "rev-parse"; "--verify"; "HEAD" ]
let resolve_head_decision = function
  | `Ok sha -> `Ok (Some sha)
  | `Error (Git_command { status_code = Some 128; _ }) ->
      `Ok None
  | `Error e -> `Error e
let resolve_repository_root_argv =
  [ "rev-parse"; "--show-toplevel" ]

(* ============================================================ *)
(* branch.rs merge_base_with_head                               *)
(* ============================================================ *)
(* Order: ensure repo, resolve root, resolve HEAD
   (None -> Ok None), resolve branch ref (any
   GitCommand error -> None, other errors
   propagate), upstream-if-remote-ahead, prefer
   upstream ref when it resolves, merge-base. *)
let resolve_branch_ref_argv branch =
  [ "rev-parse"; "--verify"; branch ]
let resolve_branch_ref_decision = function
  | `Ok rev -> `Ok (Some rev)
  | `Error (Git_command _) -> `Ok None
  | `Error e -> `Error e
let upstream_ref_argv branch =
  [ "rev-parse"; "--abbrev-ref"; "--symbolic-full-name";
    branch ^ "@{upstream}" ]
let left_right_count_argv branch upstream =
  [ "rev-list"; "--left-right"; "--count";
    branch ^ "..." ^ upstream ]
(* resolve_upstream_if_remote_ahead: empty upstream
   name -> None; GitCommand errors -> None; counts
   parse leniently (missing/unparseable -> 0); only
   right (upstream ahead) > 0 selects upstream. *)
let parse_left_right_counts counts =
  let parse s =
    match int_of_string_opt s with Some n -> n | None -> 0
  in
  match Body.split_whitespace counts with
  | [] -> (0, 0)
  | [ l ] -> (parse l, 0)
  | l :: r :: _ -> (parse l, parse r)
let upstream_ahead_decision ~upstream ~counts =
  let _left, right = parse_left_right_counts counts in
  if right > 0 then Some upstream else None
let merge_base_argv head preferred_ref =
  [ "merge-base"; head; preferred_ref ]
(* preferred_ref: upstream ref resolution failure
   (None) falls back to the local branch ref --
   unwrap_or(branch_ref), not an error. *)
let preferred_ref ~branch_ref ~upstream_ref =
  match upstream_ref with Some r -> r | None -> branch_ref

(* ============================================================ *)
(* status.rs                                                    *)
(* ============================================================ *)
type git_worktree_status = {
  head_commit_hash : string option; (* GitSha *)
  has_changes : bool;
}
let max_probe_directories = 4
(* Both status entry points share one argv; submodule
   contents are skipped (--ignore-submodules=dirty)
   because submodule scans can execute filters from
   task-writable config, gitlink changes still show. *)
let worktree_status_argv =
  [ "status"; "--porcelain=v2"; "--branch";
    "--no-ahead-behind"; "--ignore-submodules=dirty" ]
(* parse_worktree_status: output must end in \n
   (strip_suffix or None); per line strip \r;
   "# branch.oid " exactly once (duplicate -> None);
   other lines: "# " header ignored, [12u?] + space
   sets has_changes, anything else -> None.  oid
   "(initial)" -> None hash; else 40 or 64 ascii
   hex digits; missing oid -> None overall. *)
let parse_worktree_status output =
  if not (ends_with output "\n") then None
  else
    let body = String.sub output 0 (String.length output - 1) in
    let lines = if body = "" then [ "" ] else split_on '\n' body in
    let rec go oid has_changes = function
      | [] -> Some (oid, has_changes)
      | raw :: rest ->
          let line =
            if ends_with raw "\r" then
              String.sub raw 0 (String.length raw - 1)
            else raw
          in
          (match strip_prefix line "# branch.oid " with
           | Some value ->
               if oid <> None then None
               else go (Some value) has_changes rest
           | None ->
               if starts_with line "# " then
                 go oid has_changes rest
               else if
                 String.length line >= 2
                 && (line.[0] = '1' || line.[0] = '2'
                    || line.[0] = 'u' || line.[0] = '?')
                 && line.[1] = ' '
               then go oid true rest
               else None)
    in
    match go None false lines with
    | None -> None
    | Some (None, _) -> None
    | Some (Some "(initial)", has_changes) ->
        Some { head_commit_hash = None; has_changes }
    | Some (Some hash, has_changes) ->
        let n = String.length hash in
        if (n = 40 || n = 64) && all_chars is_ascii_hexdigit hash
        then
          Some { head_commit_hash = Some hash; has_changes }
        else None
(* get_worktree_status_in_repo: key is the
   canonicalized repo_root (fallback: raw root on
   canonicalize failure); fsmonitor probed inside
   the shared run from cwd (not root); nonzero exit
   or spawn/timeout None -> None. *)
let canonical_worktree_root ~canonicalize_ok ~canonical ~raw =
  if canonicalize_ok then canonical else raw
(* share_git_run: two separate registries (status vs
   change-probe) keyed by path.  A live unfinished
   WeakShared is reused; otherwise retain only
   entries still upgradeable AND unfinished, insert
   the new weak handle (downgrade may fail -> run
   unshared).  Poisoned mutex recovers via into_inner
   rather than failing. *)
type share_decision =
  | Reuse_in_flight
  | Start_new_retaining_unfinished
  | Start_new_unshared
let share_git_run_decision ~existing_upgradeable
    ~existing_finished ~downgrade_ok =
  if existing_upgradeable && not existing_finished then
    Reuse_in_flight
  else if downgrade_ok then Start_new_retaining_unfinished
  else Start_new_unshared
let share_retain_entry ~upgradeable ~finished =
  upgradeable && not finished
(* probe_worktree_changes key asymmetry: keyed by
   cwd (relative GIT_* env paths resolve differently
   in sibling cwds), returns (repo_root, status);
   a clean/failed/incomplete probe is None -- it can
   never establish the worktree is clean. *)
let probe_result_filter status =
  if status.has_changes then Some status else None
(* run_change_probe directory selection: top-level
   entries only, skip ".git", dirs only, metadata +
   modified must both read; keep the 4 most recent
   by (modified, file_name) via a min-heap of
   Reverse -- ties broken by name, eviction pops
   the smallest.  Empty -> None before any git run. *)
type probe_entry = {
  modified : int64;
  name : string;
  is_dir : bool;
}
let select_probe_directories entries =
  let eligible =
    List.filter
      (fun e -> e.name <> ".git" && e.is_dir)
      entries
  in
  let sorted =
    List.sort
      (fun a b ->
        let c = compare b.modified a.modified in
        if c <> 0 then c else compare b.name a.name)
      eligible
  in
  let rec take n = function
    | [] -> []
    | _ :: _ when n = 0 -> []
    | x :: xs -> x :: take (n - 1) xs
  in
  (* Heap drain order is ascending (modified,name);
     pathspec order follows into_iter of the heap,
     i.e. unspecified-but-deterministic; the set is
     the 4 newest. *)
  take max_probe_directories sorted
let change_probe_argv names =
  worktree_status_argv @ [ "--" ]
  @ List.map (fun n -> ":(top,literal)" ^ n) names

(* ============================================================ *)
(* fsmonitor.rs                                                 *)
(* ============================================================ *)
type fsmonitor_override = Fsmonitor_disabled | Fsmonitor_built_in
let fsmonitor_git_config_arg = function
  | Fsmonitor_disabled -> "core.fsmonitor=false"
  | Fsmonitor_built_in -> "core.fsmonitor=true"
(* detect_fsmonitor_override probes every time
   (layered/conditional config can change).  Step 1:
   raw effective value via config --null --get;
   missing probe / no trailing NUL / embedded NUL /
   non-UTF8 -> Disabled.  (Raw first so a shadowed
   helper path cannot fail typed conversion.) *)
let fsmonitor_raw_probe_argv =
  [ "config"; "--null"; "--get"; "core.fsmonitor" ]
let fsmonitor_parse_raw output =
  match strip_suffix output "\000" with
  | None -> None
  | Some v -> if contains_sub v "\000" then None else Some v
(* Step 2: true/yes/on and false/no/off
   case-insensitive decide directly; anything else
   (valueless, nonzero int, helper path) goes to a
   typed query filtered by the raw value, and only
   exactly "true\0" counts as configured. *)
type fsmonitor_configured =
  | Configured_true
  | Configured_false
  | Configured_needs_typed_probe of string list
let fsmonitor_classify_config config =
  if
    List.exists (eq_ignore_ascii_case config)
      [ "true"; "yes"; "on" ]
  then Configured_true
  else if
    List.exists (eq_ignore_ascii_case config)
      [ "false"; "no"; "off" ]
  then Configured_false
  else
    Configured_needs_typed_probe
      [ "config"; "--null"; "--type=bool";
        "--fixed-value"; "--get"; "core.fsmonitor"; config ]
let fsmonitor_typed_result = function
  | Some "true\000" -> true
  | _ -> false
(* Step 3: only preserve the daemon when git
   advertises it (<=2.35.1 reads "true" as a hook
   path): version --build-options must contain a
   line whose ascii-trim is exactly the feature. *)
let fsmonitor_version_probe_argv =
  [ "version"; "--build-options" ]
let fsmonitor_daemon_advertised build_options =
  List.exists
    (fun line -> trim line = "feature: fsmonitor--daemon")
    (split_on '\n' build_options)
let fsmonitor_final ~configured ~build_options =
  if not configured then Fsmonitor_disabled
  else
    match build_options with
    | None -> Fsmonitor_disabled
    | Some opts ->
        if fsmonitor_daemon_advertised opts then
          Fsmonitor_built_in
        else Fsmonitor_disabled

(* ============================================================ *)
(* worktree.rs repository_identity / linked_worktree_cwds       *)
(* ============================================================ *)
type repository_identity = {
  common_dir : string;
  relative_cwd : string;
  primary_root : string;
}
(* read_git_path: file must be a regular file (not
   symlink: symlink_metadata file_type is_file),
   contents trimmed, prefix stripped, trimmed again,
   nonempty, no \n or \r inside; resolved relative
   to relative_to then canonicalized. *)
let read_git_path_value ~is_regular_file ~contents ~prefix =
  if not is_regular_file then None
  else
    match strip_prefix (trim contents) prefix with
    | None -> None
    | Some rest ->
        let value = trim rest in
        if
          value = "" || contains_sub value "\n"
          || contains_sub value "\r"
        then None
        else Some value
(* repository_identity validation chain (no git
   executed, administrative links must agree):
   canonical cwd is a dir; repo root found by .git
   ancestor walk; relative_cwd = cwd under root;
   .git symlink -> None outright.  Dir .git:
   common_dir = canonical .git.  File .git:
   gitdir: pointer -> git_dir (must be dir),
   commondir file -> common_dir (must be dir),
   git_dir's parent must be canonical
   common_dir/worktrees, backlink git_dir/gitdir
   must equal canonical .git file.  Then primary
   root = common_dir parent; its .git must be a
   non-symlink dir canonicalizing to common_dir. *)
type git_entry_kind = Entry_dir | Entry_file | Entry_symlink
  | Entry_other
let identity_dot_git_gate = function
  | Entry_symlink | Entry_other -> `Reject
  | Entry_dir -> `Common_is_dot_git
  | Entry_file -> `Follow_gitdir_pointer
let identity_linked_checks ~git_dir_is_dir
    ~common_dir_is_dir ~git_dir_parent ~registered_root
    ~backlink ~canonical_dot_git =
  git_dir_is_dir && common_dir_is_dir
  && git_dir_parent = Some registered_root
  && backlink = Some canonical_dot_git
let identity_primary_checks ~primary_entry_kind
    ~canonical_primary_dot_git ~common_dir =
  primary_entry_kind = Entry_dir
  && canonical_primary_dot_git = Some common_dir
(* linked_worktree_cwds: result starts [cwd as
   given, canonical cwd if distinct]; primary root
   candidate next; then common_dir/worktrees entries
   sorted by file_name, dirs only, each canonical
   git_dir parent must be the worktrees dir, its
   gitdir file must name a ".git" file, checkout
   root is that file's parent.  Missing worktrees
   dir -> early Some(result); unreadable -> None. *)
let linked_cwds_seed ~cwd ~canonical_cwd =
  if cwd = canonical_cwd then [ cwd ]
  else [ cwd; canonical_cwd ]
(* append_linked_cwd: candidate = canonical
   (checkout_root/relative_cwd) must be a dir under
   canonical checkout_root, its own identity must
   match common_dir AND relative_cwd, and it must
   be unseen. *)
let append_linked_decision ~candidate_is_dir
    ~candidate_under_root ~identity_matches ~seen =
  candidate_is_dir && candidate_under_root
  && identity_matches && not seen
let linked_entry_gate ~entry_is_dir ~git_dir_parent
    ~worktrees_dir ~git_file_basename =
  entry_is_dir
  && git_dir_parent = Some worktrees_dir
  && git_file_basename = Some ".git"

(* ============================================================ *)
(* trust.rs                                                     *)
(* ============================================================ *)
let max_git_metadata_file_bytes = 64 * 1024
type git_checkout = {
  root : string;
  trust_root : string option;
}
(* TrustPath: Native ancestry stays native (opaque
   URI cannot supply parents/children); validation
   after discovery is shared.  Native result where a
   Uri is expected (and vice versa) collapses to
   None at the public boundary. *)
type trust_path = Trust_native of string | Trust_uri of string
let trust_path_is_native = function
  | Trust_native _ -> true
  | Trust_uri _ -> false
(* resolve_root base: cwd itself when metadata says
   directory, else its parent (any error counts as
   not-directory). *)
let trust_base ~cwd ~is_directory ~parent =
  if is_directory then Some cwd else parent
(* find_checkout loop: nearest ancestor with .git
   marker (FindUpErrorPolicy::Ignore); .git metadata
   error -> continue from candidate's parent; accept
   candidate when .git is NOT a directory (file
   pointer / other) OR .git/HEAD metadata reads ok;
   a .git dir without HEAD is skipped upward. *)
type checkout_candidate_decision =
  | Accept_candidate
  | Continue_from_parent
  | No_parent
let find_checkout_decision ~dot_git_metadata_ok
    ~dot_git_is_directory ~head_metadata_ok ~has_parent =
  if not dot_git_metadata_ok then
    if has_parent then Continue_from_parent else No_parent
  else if (not dot_git_is_directory) || head_metadata_ok then
    Accept_candidate
  else if has_parent then Continue_from_parent
  else No_parent
(* validate_checkout, directory .git: trust root is
   the checkout itself, no further checks.  File
   .git: must be file, not symlink, size <= 64KiB;
   gitdir: target dir, not symlink; canonical git
   dir's parent basename must be "worktrees";
   gitdir+commondir metadata files read in parallel
   (each regular, non-symlink, <=64KiB, nonempty
   after ascii trim); worktree gitdir basename must
   be ".git"; canonical registered checkout and
   canonical checkout URL strings must match exactly
   (not case-folded PathUri equality), and canonical
   linked common dir must equal the derived common
   dir URL. *)
let validate_dot_git_gate ~is_directory ~is_file ~is_symlink
    ~size =
  if is_directory then `Trust_self
  else if
    (not is_file) || is_symlink
    || size > max_git_metadata_file_bytes
  then `Reject
  else `Follow_pointer
let validate_git_dir_gate ~is_directory ~is_symlink =
  is_directory && not is_symlink
let validate_worktrees_parent ~parent_basename =
  parent_basename = Some "worktrees"
let metadata_file_gate ~is_file ~is_symlink ~size
    ~read_len =
  is_file && (not is_symlink)
  && size <= max_git_metadata_file_bytes
  && read_len <= max_git_metadata_file_bytes
let trim_ascii_bytes s =
  let is_ws c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r'
    || c = '\012'
  in
  let n = String.length s in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i =
    if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)
(* read_gitdir_file: ascii-trim, strip "gitdir:",
   ascii-trim again, nonempty; join native bytes
   onto the .git file's parent. *)
let read_gitdir_target contents =
  match strip_prefix (trim_ascii_bytes contents) "gitdir:" with
  | None -> None
  | Some rest ->
      let target = trim_ascii_bytes rest in
      if target = "" then None else Some target
(* Main-checkout ownership proof: main_root derived
   lexically (git_dir/../../..), its .git may be a
   dir or a --separate-git-dir pointer file; either
   way canonical main git dir URL must equal the
   common dir URL.  Trust key keeps path aliases. *)
let validate_main_owner ~canonical_main_git_dir_url
    ~common_dir_url =
  canonical_main_git_dir_url = Some common_dir_url
(* discover_git_checkout: broken pointer still marks
   a project boundary: root is returned with
   trust_root None when validation fails. *)
let discover_checkout_result ~root ~validated =
  { root; trust_root = validated }

(* ============================================================ *)
(* info.rs                                                      *)
(* ============================================================ *)
let git_command_timeout_secs = 5
let max_concurrent_untracked_diffs = 8
(* get_git_repo_root: base is dir itself or its
   parent; walk ancestors for .git that exists and
   (is not a dir OR contains HEAD).  No git binary.
   Note: does not detect outside worktrees. *)
let git_repo_root_base ~base ~is_dir ~parent =
  if is_dir then Some base else parent
let ancestor_git_entry_accept ~dot_git_exists ~dot_git_is_dir
    ~head_exists =
  dot_git_exists && ((not dot_git_is_dir) || head_exists)
let find_ancestor_git_entry ~ancestors ~probe =
  let rec go = function
    | [] -> None
    | dir :: rest ->
        let exists, is_dir, head = probe dir in
        if
          ancestor_git_entry_accept ~dot_git_exists:exists
            ~dot_git_is_dir:is_dir ~head_exists:head
        then Some (dir, join_path dir ".git")
        else go rest
  in
  go ancestors
(* local_git_command: GIT_OPTIONAL_LOCKS=0 env,
   -c safe.bareRepository, -c hooksPath disabled,
   -c fsmonitor override, caller args, cwd.
   run_git_command_with_timeout pins fsmonitor
   Disabled (metadata-only callers); worktree
   workflows probe once and pass theirs in. *)
let local_git_argv ~windows ~fsmonitor args =
  [ "-c"; safe_bare_repository_config; "-c";
    "core.hooksPath=" ^ disabled_hooks_path ~windows; "-c";
    fsmonitor_git_config_arg fsmonitor ]
  @ args
let local_git_env = [ ("GIT_OPTIONAL_LOCKS", "0") ]
(* FsmonitorProbeRunner local impl: only the safe
   bare config prefix (no hooks/fsmonitor pins --
   it is asking about fsmonitor), full 5s timeout,
   stdout only on success. *)
let fsmonitor_probe_argv args =
  [ "-c"; safe_bare_repository_config ] @ args
type git_info = {
  commit_hash : string option;
  branch : string option;
  repository_url : string option; (* SanitizedGitUrl *)
}
(* GitInfo serde: every field skip_serializing_if
   none. *)
let git_info_fields info =
  List.filter_map
    (fun x -> x)
    [ (match info.commit_hash with
       | Some h -> Some ("commit_hash", h)
       | None -> None);
      (match info.branch with
       | Some b -> Some ("branch", b)
       | None -> None);
      (match info.repository_url with
       | Some u -> Some ("repository_url", u)
       | None -> None) ]
let get_git_origin_url_argv =
  [ "remote"; "get-url"; "origin" ]
(* collect_git_info: one rev-parse supplies OID then
   branch (--abbrev-ref affects only subsequent
   revs; --revs-only makes unborn HEAD succeed with
   no revisions), joined concurrently with origin
   lookup; partial results kept. *)
let collect_git_info_argv =
  [ "rev-parse"; "--revs-only"; "HEAD"; "--abbrev-ref";
    "HEAD" ]
(* git_info_from_probes: head probe missing/failed
   -> GitInfo from repository_url alone, or None.
   Lines split on \n bytes; non-UTF8 line drops
   only that field; empty hash dropped; branch
   "HEAD" (detached) and empty dropped. *)
let git_info_from_probes ~head ~repository_url =
  match head with
  | None ->
      (match repository_url with
       | None -> None
       | Some url ->
           Some
             { commit_hash = None; branch = None;
               repository_url = Some url })
  | Some stdout ->
      let lines = split_on '\n' stdout in
      let nth i =
        match List.nth_opt lines i with
        | Some l -> Some (trim l)
        | None -> None
      in
      let commit_hash =
        match nth 0 with
        | Some h when h <> "" -> Some h
        | _ -> None
      in
      let branch =
        match nth 1 with
        | Some b when b <> "" && b <> "HEAD" -> Some b
        | _ -> None
      in
      Some { commit_hash; branch; repository_url }
type git_head_state =
  | Head_commit of string
  | Head_missing
  | Head_unavailable
let get_head_state_argv =
  [ "rev-parse"; "--verify"; "--quiet"; "HEAD" ]
(* Exit 1 -> Missing; success + nonempty trimmed
   UTF-8 stdout -> Commit; everything else
   (timeout, other codes, empty) -> Unavailable. *)
let git_head_state_decision ~output =
  match output with
  | None -> Head_unavailable
  | Some (Some 1, _) -> Head_missing
  | Some (Some 0, stdout) ->
      let t = trim stdout in
      if t = "" then Head_unavailable else Head_commit t
  | Some _ -> Head_unavailable
(* canonicalize_git_remote_url: trim, strip trailing
   slashes, strip one ".git" suffix (before scheme
   handling), empty -> None.  Scheme form only
   git/http/https/ssh with default ports
   9418/80/443/22; query/fragment cut at first ?/#.
   SCP-like only when colon precedes any slash.
   Bare host/path form last. *)
let trim_git_suffix v =
  match strip_suffix v ".git" with Some s -> s | None -> v
let normalize_remote_host ~host ~default_port =
  let host = ascii_lower host in
  match default_port with
  | None -> host
  | Some dp ->
      (match String.rindex_opt host ':' with
       | Some i ->
           let port =
             String.sub host (i + 1) (String.length host - i - 1)
           in
           if port = dp then String.sub host 0 i else host
       | None -> host)
(* Host/path core: userinfo dropped at LAST '@',
   host trimmed + trailing slashes stripped +
   lowercased (+ default port dropped); empty host
   -> None.  Path: trimmed, slashes trimmed both
   ends, ".git" stripped again, empty components
   dropped; need owner/repo at least; "."/".." as
   owner or repo -> None; extra components kept.
   github.com lowercases the whole path; other
   hosts keep case. *)
let canonicalize_host_path ~host_part ~path ~default_port =
  let host_raw =
    match String.rindex_opt host_part '@' with
    | Some i ->
        String.sub host_part (i + 1)
          (String.length host_part - i - 1)
    | None -> host_part
  in
  let host =
    normalize_remote_host
      ~host:(trim_end_matches (trim host_raw) '/')
      ~default_port
  in
  if host = "" then None
  else
    let path = trim_git_suffix (trim_matches (trim path) '/') in
    let components =
      List.filter (fun c -> c <> "") (split_on '/' path)
    in
    match components with
    | owner :: repo :: _ ->
        if
          owner = "." || owner = ".." || repo = "."
          || repo = ".."
        then None
        else
          let joined = String.concat "/" components in
          if host = "github.com" then
            Some (host ^ "/" ^ ascii_lower joined)
          else Some (host ^ "/" ^ joined)
    | _ -> None
let parse_scp_like_remote remote =
  let slash = String.index_opt remote '/' in
  let colon = String.index_opt remote ':' in
  let slash_first =
    match (slash, colon) with
    | Some s, Some c -> s < c
    | Some _, None -> true
    | _ -> false
  in
  if slash_first then None
  else
    match split_once remote ":" with
    | Some (host, path) when host <> "" && path <> "" ->
        Some (host, path)
    | _ -> None
let canonicalize_git_remote_url url =
  let url = trim_git_suffix (trim_end_matches (trim url) '/') in
  if url = "" then None
  else
    match split_once url "://" with
    | Some (scheme, rest) ->
        let default_port =
          match scheme with
          | "git" -> Some "9418"
          | "http" -> Some "80"
          | "https" -> Some "443"
          | "ssh" -> Some "22"
          | _ -> None
        in
        (match default_port with
         | None -> None
         | Some dp ->
             let cut =
               let q = String.index_opt rest '?' in
               let h = String.index_opt rest '#' in
               match (q, h) with
               | Some a, Some b -> Some (min a b)
               | Some a, None -> Some a
               | None, Some b -> Some b
               | None, None -> None
             in
             let rest =
               match cut with
               | Some i -> String.sub rest 0 i
               | None -> rest
             in
             (match split_once rest "/" with
              | Some (host_part, path) ->
                  canonicalize_host_path ~host_part ~path
                    ~default_port:(Some dp)
              | None -> None))
    | None ->
        (match parse_scp_like_remote url with
         | Some (host_part, path) ->
             canonicalize_host_path ~host_part ~path
               ~default_port:None
         | None ->
             (match split_once url "/" with
              | Some (host_part, path) ->
                  canonicalize_host_path ~host_part ~path
                    ~default_port:None
              | None -> None))
type commit_log_entry = {
  sha : string;
  timestamp : int64;
  subject : string;
}
(* recent_commits: rev-parse --git-dir gate first;
   log format %H%x1f%ct%x1f%s, -n only when
   limit > 0; lossy UTF-8; split on \x1f, fields
   trimmed, empty sha/ts skipped, unparseable ts
   -> 0, extra \x1f fields ignored (subject is
   field 3 only). *)
let recent_commits_argv limit =
  [ "log" ]
  @ (if limit > 0 then [ "-n"; string_of_int limit ] else [])
  @ [ "--pretty=format:%H%x1f%ct%x1f%s" ]
let parse_recent_commits text =
  List.filter_map
    (fun line ->
      match split_on '\031' line with
      | sha :: ts :: rest ->
          let sha = trim sha and ts = trim ts in
          if sha = "" || ts = "" then None
          else
            let subject =
              match rest with s :: _ -> trim s | [] -> ""
            in
            let timestamp =
              match Int64.of_string_opt ts with
              | Some n -> n
              | None -> 0L
            in
            Some { sha; timestamp; subject }
      | _ -> None)
    (rust_lines text)
(* get_git_remotes: `git remote` lines verbatim
   (no trim/filter), origin rotated to front. *)
let order_remotes remotes =
  if List.mem "origin" remotes then
    "origin" :: List.filter (fun r -> r <> "origin") remotes
  else remotes
(* default branch: per remote (origin first)
   symbolic-ref refs/remotes/<r>/HEAD stripped of
   that prefix, else `remote show` "HEAD branch:"
   line; then local main, then master, via
   rev-parse --verify --quiet refs/heads/<c>. *)
let symbolic_ref_argv remote =
  [ "symbolic-ref"; "--quiet";
    "refs/remotes/" ^ remote ^ "/HEAD" ]
let parse_symbolic_ref ~remote stdout =
  strip_prefix (trim stdout) ("refs/remotes/" ^ remote ^ "/")
let parse_remote_show_head text =
  let rec go = function
    | [] -> None
    | line :: rest ->
        (match strip_prefix (trim line) "HEAD branch:" with
         | Some suffix ->
             let name = trim suffix in
             if name = "" then go rest else Some name
         | None -> go rest)
  in
  go (rust_lines text)
let default_branch_local_candidates = [ "main"; "master" ]
let verify_local_branch_argv candidate =
  [ "rev-parse"; "--verify"; "--quiet";
    "refs/heads/" ^ candidate ]
(* branch_ancestry: current branch (detached "HEAD"
   dropped, note: empty string is NOT filtered
   here) then default, deduped; then per remote
   for-each-ref --contains=HEAD short names stripped
   of "<remote>/" prefix, nonempty, deduped.
   Always Some, even empty. *)
let current_branch_ancestry_value stdout =
  let s = trim stdout in
  if s = "HEAD" then None else Some s
let ancestry_add seen ancestry name =
  if List.mem name seen then (seen, ancestry)
  else (name :: seen, ancestry @ [ name ])
let parse_contains_refs ~remote text seen ancestry =
  List.fold_left
    (fun (seen, ancestry) line ->
      match strip_prefix (trim line) (remote ^ "/") with
      | Some stripped when stripped <> "" ->
          ancestry_add seen ancestry stripped
      | _ -> (seen, ancestry))
    (seen, ancestry) (rust_lines text)
(* branch_remote_and_distance: first remote (origin
   first) whose refs/remotes/<r>/<branch> verifies;
   verify spawn/timeout or non-UTF8 sha aborts the
   whole branch (None), nonzero just continues.
   Distance: rev-list --count <branch>..HEAD, on
   failure/none fall back to <remote_ref>..HEAD;
   no remote ref + local failure -> None; final
   count must succeed and parse as usize. *)
let remote_ref_of remote branch =
  "refs/remotes/" ^ remote ^ "/" ^ branch
let rev_list_count_argv range = [ "rev-list"; "--count"; range ]
type distance_source = Local_branch | Remote_ref | No_source
let distance_source ~local_ok ~has_remote_ref =
  if local_ok then Local_branch
  else if has_remote_ref then Remote_ref
  else No_source
(* find_closest_sha: branches in ancestry order,
   skip unusable / not-on-remote; distance 0 wins
   immediately; else strictly smaller distance
   replaces (ties keep earlier branch). *)
let closest_sha_step best (sha, distance) =
  if distance = 0 then `Immediate sha
  else
    match best with
    | None -> `Best (sha, distance)
    | Some (_, best_d) when distance < best_d ->
        `Best (sha, distance)
    | Some b -> `Best b
(* diff_against_sha: diff --no-textconv
   --no-ext-diff <sha>, exit 0 or 1 ok; then
   ls-files --others --exclude-standard (failure
   silently keeps tracked diff, but non-UTF8
   untracked list fails the whole diff via `?`);
   per untracked file diff --binary --no-index --
   <null> <file>, buffered 8 concurrent, results
   appended in input order, only exit 0/1 + UTF-8
   appended. *)
let diff_against_sha_argv sha =
  [ "diff"; "--no-textconv"; "--no-ext-diff"; sha ]
let untracked_list_argv =
  [ "ls-files"; "--others"; "--exclude-standard" ]
let untracked_diff_argv ~windows file =
  [ "diff"; "--no-textconv"; "--no-ext-diff"; "--binary";
    "--no-index"; "--"; disabled_hooks_path ~windows; file ]
let diff_exit_ok = function Some 0 | Some 1 -> true | _ -> false
let parse_untracked_list stdout =
  List.filter (fun s -> s <> "") (rust_lines stdout)
(* local_git_branches: for-each-ref refs/heads,
   lossy, trimmed, nonempty, sort_unstable, then
   local default (main/master) moved to front if
   present.  current_branch_name: branch
   --show-current, trimmed, empty -> None. *)
let local_branches_argv =
  [ "for-each-ref"; "--format=%(refname:short)"; "refs/heads" ]
let order_local_branches ~branches ~default_branch =
  let sorted = List.sort String.compare branches in
  match default_branch with
  | Some base when List.mem base sorted ->
      base :: List.filter (fun b -> b <> base) sorted
  | _ -> sorted
let parse_current_branch stdout =
  let name = trim stdout in
  if name = "" then None else Some name

(* ============================================================ *)
(* info/remotes.rs                                              *)
(* ============================================================ *)
let max_concurrent_remote_lookups = 8
(* Config query: local_git_command with fsmonitor
   Disabled, GIT_CONFIG env removed (git remote
   ignores it, git config treats it as a file);
   one 5s deadline covers collection + resolution. *)
let remote_config_argv =
  [ "config"; "--null"; "--get-regexp";
    "^(remote\\.|url\\.)" ]
let remote_config_env_remove = [ "GIT_CONFIG" ]
(* Parse NUL entries: key/value split at first \n;
   a value without the \n separator aborts the
   whole collection (strip_prefix ?).  remote.<name>
   .url grouped in config order (empty name becomes
   ".url"); url.*.insteadof values are rewrite
   prefixes; other keys ignored. *)
type remote_config_entry =
  | Remote_url of string * string
  | Rewrite_prefix of string
  | Ignored_entry
  | Malformed_entry
let parse_remote_config_entry entry =
  if entry = "" then Ignored_entry
  else
    let sep =
      match String.index_opt entry '\n' with
      | Some i -> i
      | None -> String.length entry
    in
    let key = String.sub entry 0 sep in
    let value_part =
      String.sub entry sep (String.length entry - sep)
    in
    let value = strip_prefix value_part "\n" in
    match strip_prefix key "remote." with
    | Some rest ->
        (match strip_suffix rest ".url" with
         | Some name ->
             (match value with
              | None -> Malformed_entry
              | Some v ->
                  Remote_url
                    ((if name = "" then ".url" else name), v))
         | None -> Ignored_entry)
    | None ->
        (match strip_prefix key "url." with
         | Some rest ->
             (match strip_suffix rest ".insteadof" with
              | Some _ ->
                  (match value with
                   | None -> Malformed_entry
                   | Some v -> Rewrite_prefix v)
              | None -> Ignored_entry)
         | None -> Ignored_entry)
(* Per remote: first configured value decides.
   Any empty value or first value matching a
   rewrite prefix -> pending (native resolution);
   pending records whether the LAST value is empty.
   Otherwise publish immediately when raw is UTF-8,
   no \n/\r, trim nonempty, and SanitizedGitUrl
   accepts trim_start(raw) -- note trim_start only,
   trailing space reaches the sanitizer. *)
type remote_disposition =
  | Publish_now of string
  | Pending_native of bool (* last value empty *)
  | Drop_remote
let remote_disposition ~values ~rewrite_prefixes
    ~sanitize_ok =
  match values with
  | [] -> Drop_remote
  | first :: _ ->
      let has_empty = List.exists (fun v -> v = "") values in
      let rewritten =
        List.exists
          (fun p -> starts_with first p)
          rewrite_prefixes
      in
      if has_empty || rewritten then
        let last =
          match List.rev values with
          | l :: _ -> l = ""
          | [] -> false
        in
        Pending_native last
      else if
        contains_sub first "\n" || contains_sub first "\r"
        || trim first = ""
      then Drop_remote
      else if sanitize_ok (trim_start_ws first) then
        Publish_now (trim_start_ws first)
      else Drop_remote
(* Pending resolution order: origin first, then
   known (last nonempty), then ambiguous (last
   empty); buffer_unordered 8 under the shared
   deadline; each success published + merged;
   final None when the map is empty.  observe_*
   merges into the watch value (extend, never
   removes previously resolved names). *)
let pending_resolution_order pending =
  let origin =
    List.filter (fun (n, _) -> n = "origin") pending
  in
  let rest =
    List.filter (fun (n, _) -> n <> "origin") pending
  in
  let known = List.filter (fun (_, e) -> not e) rest in
  let ambiguous = List.filter (fun (_, e) -> e) rest in
  origin @ known @ ambiguous
(* Native resolution: ls-remote --get-url -- <name>
   (local expansion, no contact); exactly one line,
   no \r, trim nonempty, sanitizer on trim_start. *)
let ls_remote_get_url_argv name =
  [ "ls-remote"; "--get-url"; "--"; name ]
let parse_ls_remote_url stdout =
  match rust_lines stdout with
  | [ url ]
    when (not (contains_sub url "\r")) && trim url <> "" ->
      Some (trim_start_ws url)
  | _ -> None
(* git_resets_empty_fetch_url probe: synthetic
   remote with url=before-reset then url= under
   --git-dir <null>, global config nulled, nosystem,
   GIT_CONFIG_COUNT=0, parameters/common/worktree
   env removed.  "before-reset" -> old git (false),
   probe name echoed -> resets (true), else None.
   Ambiguous pending + resets=true -> drop without
   resolving; resets=None also drops (await ?). *)
let reset_probe_argv ~windows =
  [ "--git-dir"; disabled_hooks_path ~windows; "-c";
    "remote.codex-reset-probe.url=before-reset"; "-c";
    "remote.codex-reset-probe.url="; "ls-remote";
    "--get-url"; "--"; "codex-reset-probe" ]
let reset_probe_env ~windows =
  ( [ ("GIT_CONFIG_GLOBAL", disabled_hooks_path ~windows);
      ("GIT_CONFIG_NOSYSTEM", "1");
      ("GIT_CONFIG_COUNT", "0") ],
    [ "GIT_CONFIG_PARAMETERS"; "GIT_COMMON_DIR";
      "GIT_WORK_TREE" ] )
let parse_reset_probe stdout =
  match trim_end_ws stdout with
  | "before-reset" -> Some false
  | "codex-reset-probe" -> Some true
  | _ -> None
let ambiguous_pending_decision ~last_empty ~resets =
  if not last_empty then `Resolve
  else
    match resets with
    | Some true -> `Drop
    | Some false -> `Resolve
    | None -> `Drop
