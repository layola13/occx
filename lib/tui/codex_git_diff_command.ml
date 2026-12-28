(* /diff live semantics, round 14: get_git_diff.rs.

   Command construction (argv splicing, env pinning,
   timeout, output cap), permission-profile resolution,
   worktree probe and root pinning, fsmonitor probe
   adapter, executable-filter override discovery,
   staged/unstaged/untracked collection order and warning
   wording, and format_diff.  Git execution itself is the
   workspace-command track; every decision the TUI layer
   makes around it is transcribed here as data/functions.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ has no /diff surface; tui_message is
   the diff-render kernel at wiring and Codex_diff /
   Codex_markdown_table_diff_render carry parsing.  Command
   shapes are codex surface, new-written.  0 lines moved. *)

let diff_args =
  [ "diff"; "--no-textconv"; "--no-ext-diff"; "--submodule=short";
    "--ignore-submodules=dirty"; "--color" ]

let diff_command_timeout_seconds = 30

let disable_hooks_config ~windows =
  if windows then "core.hooksPath=NUL" else "core.hooksPath=/dev/null"

let worktree_probe =
  [ "rev-parse"; "--is-inside-work-tree"; "--show-cdup";
    "--absolute-git-dir" ]

let untracked_list =
  [ "-c"; "core.quotePath=true"; "ls-files"; "--others";
    "--exclude-standard" ]

let executable_filter_config_pattern = "^filter\\..*\\.(clean|process)$"

(* Every git command: env GIT_NO_LAZY_FETCH=1 and
   GIT_ALLOW_PROTOCOL="" (keep git local regardless of
   session network permissions; deny transports for old
   git), root_args spliced at argv index 1 (after "git",
   before subcommand args), session cwd kept for
   permission resolution (only git -C changes directory),
   permission profile attached when present. *)
type workspace_command = {
  argv : string list;
  cwd : string;
  env : (string * string) list;
  permission_profile : string option;
  timeout_seconds : int option;
  output_cap_disabled : bool;
}

let splice_root_args argv root_args =
  match argv with
  | [] -> root_args
  | prog :: rest -> prog :: (root_args @ rest)

let make_command ~argv ~cwd ~root_args ~permission_profile =
  { argv = splice_root_args argv root_args;
    cwd;
    env = [ ("GIT_NO_LAZY_FETCH", "1"); ("GIT_ALLOW_PROTOCOL", "") ];
    permission_profile;
    timeout_seconds = None;
    output_cap_disabled = false }

(* run_git_command argv prefix: git -c <safe-bare> -c
   <fsmonitor> -c <disable-hooks> <args...>, 30s timeout,
   output cap disabled (a diff may be arbitrarily large).
   Filter overrides travel via GIT_CONFIG_COUNT /
   GIT_CONFIG_KEY_i / GIT_CONFIG_VALUE_i env, only when
   non-empty. *)
let git_argv ~safe_bare_config ~fsmonitor_config ~windows args =
  [ "git"; "-c"; safe_bare_config; "-c"; fsmonitor_config; "-c";
    disable_hooks_config ~windows ]
  @ args

let config_override_env overrides =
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

let run_git_command ~cwd ~root_args ~permission_profile ~safe_bare_config
    ~fsmonitor_config ~windows ~overrides args =
  let cmd =
    make_command
      ~argv:(git_argv ~safe_bare_config ~fsmonitor_config ~windows args)
      ~cwd ~root_args ~permission_profile
  in
  { cmd with
    env = cmd.env @ config_override_env overrides;
    timeout_seconds = Some diff_command_timeout_seconds;
    output_cap_disabled = true }

(* Fsmonitor probe adapter: argv git -c <safe-bare>
   <probe args> (no fsmonitor/hooks config of its own),
   success yields stdout bytes, any failure is None
   (probe policy itself is git-utils). *)
let fsmonitor_probe_argv ~safe_bare_config args =
  [ "git"; "-c"; safe_bare_config ] @ args

let fsmonitor_probe_result ~success ~stdout =
  if success then Some stdout else None

(* Permission profile resolution: a custom id (not
   starting with ':') is checked once against the runner
   so all git commands share the selection (a reattached
   client inherits the id but not its defining flags);
   unknown custom id drops to None, built-in ':' ids and
   None pass through unchecked.  Check failure errors. *)
type profile_input = No_profile | Builtin of string | Custom of string

let classify_profile = function
  | None -> No_profile
  | Some id when String.length id > 0 && id.[0] = ':' -> Builtin id
  | Some id -> Custom id

let resolve_profile profile ~has_profile =
  match classify_profile profile with
  | No_profile -> Ok None
  | Builtin id -> Ok (Some id)
  | Custom id -> (
      match has_profile id with
      | Error e -> Error e
      | Ok true -> Ok (Some id)
      | Ok false -> Ok None)

(* ---- worktree probe ---- *)

type probe_output = { exit_code : int; stdout : string; stderr : string }

let probe_success o = o.exit_code = 0

let trim_end s =
  let n = String.length s in
  let rec go i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t' || s.[i - 1] = '\n'
                 || s.[i - 1] = '\r')
    then go (i - 1)
    else i
  in
  String.sub s 0 (go n)

let not_a_repo_stderr =
  "fatal: not a git repository (or any of the parent directories): .git"

(* worktree_root_args: probe runs with fsmonitor disabled
   and no overrides, before any other git command.
   Under a permission profile, a failed probe errors
   unless it is exactly exit 128 with the ordinary
   not-a-repo diagnostic (localized/other diagnostics are
   preserved in the error).  Not success or first field
   not "true" is Ok None (not a repo).  Missing root
   field errors; empty root (cwd is the root) is
   Ok (Some []); otherwise the git dir field must exist,
   end the output with a newline that is stripped, and
   be non-empty, pinning root_args =
   [-C root, --git-dir=<dir>, --work-tree=.] so relative
   GIT_DIR/GIT_WORK_TREE are not reinterpreted after -C. *)
let worktree_root_args ~permission_profile output =
  let stderr = trim_end output.stderr in
  if
    permission_profile <> None && not (probe_success output)
    && not (output.exit_code = 128 && stderr = not_a_repo_stderr)
  then
    Error
      (Printf.sprintf
         "git rev-parse failed under the session permission profile \
          (exit %d).\n%s"
         output.exit_code stderr)
  else
    (* splitn(3, '\n') *)
    let fields =
      let s = output.stdout in
      match String.index_opt s '\n' with
      | None -> [ s ]
      | Some i -> (
          let first = String.sub s 0 i in
          let rest = String.sub s (i + 1) (String.length s - i - 1) in
          match String.index_opt rest '\n' with
          | None -> [ first; rest ]
          | Some j ->
              [ first; String.sub rest 0 j;
                String.sub rest (j + 1) (String.length rest - j - 1) ])
    in
    match fields with
    | first :: _ when not (probe_success output) || first <> "true" ->
        Ok None
    | [] -> Ok None
    | [ _ ] -> Error "git rev-parse did not return the worktree root"
    | _ :: root :: rest ->
        if root = "" then Ok (Some [])
        else
          let git_dir =
            match rest with
            | [ dir ] ->
                let n = String.length dir in
                if n > 0 && dir.[n - 1] = '\n' then
                  let stripped = String.sub dir 0 (n - 1) in
                  if stripped = "" then None else Some stripped
                else None
            | _ -> None
          in
          (match git_dir with
           | None -> Error "git rev-parse did not return the Git directory"
           | Some dir ->
               Ok
                 (Some
                    [ "-C"; root; "--git-dir=" ^ dir; "--work-tree=." ]))

(* ---- filter overrides ---- *)

(* diff_filter_config_overrides: config --null --name-only
   --get-regexp '^filter\..*\.(clean|process)$'; exit 0
   and 1 (no matches) both proceed, other exits error
   with the generic git-failed wording.  Keys split on
   NUL, driver = key minus .clean/.process suffix (other
   keys dropped), sorted, deduped; each driver yields
   clean="", process="", required="false" in that order,
   so configured filter drivers never execute for /diff. *)
let filter_overrides_args =
  [ "config"; "--null"; "--name-only"; "--get-regexp";
    executable_filter_config_pattern ]

let strip_suffix s suffix =
  let n = String.length s and m = String.length suffix in
  if n >= m && String.sub s (n - m) m = suffix then
    Some (String.sub s 0 (n - m))
  else None

let git_failed_error args exit_code =
  Printf.sprintf "git [%s] failed with status %d"
    (String.concat ", " (List.map (fun a -> Printf.sprintf "%S" a) args))
    exit_code

let filter_config_overrides output =
  if output.exit_code <> 0 && output.exit_code <> 1 then
    Error (git_failed_error filter_overrides_args output.exit_code)
  else
    let drivers =
      String.split_on_char '\x00' output.stdout
      |> List.filter_map (fun key ->
             match strip_suffix key ".clean" with
             | Some d -> Some d
             | None -> strip_suffix key ".process")
      |> List.sort compare
      |> List.fold_left
           (fun acc d -> match acc with last :: _ when last = d -> acc | _ -> d :: acc)
           []
      |> List.rev
    in
    Ok
      (List.concat_map
         (fun driver ->
           [ (driver ^ ".clean", ""); (driver ^ ".process", "");
             (driver ^ ".required", "false") ])
         drivers)

(* ---- capture helpers ---- *)

(* run_git_capture_stdout: any non-zero exit errors.
   run_git_capture_diff: DIFF_ARGS prepended to the extra
   args; exit 0 and 1 (differences) both succeed, other
   exits error with the full arg list in the wording. *)
let capture_stdout_result args output =
  if probe_success output then Ok output.stdout
  else Error (git_failed_error args output.exit_code)

let capture_diff_args extra = diff_args @ extra

let capture_diff_result extra output =
  if probe_success output || output.exit_code = 1 then Ok output
  else Error (git_failed_error (capture_diff_args extra) output.exit_code)

(* ---- collection ---- *)

(* get_git_diff order: resolve profile, probe worktree
   (None -> (false, "")), pin root_args, probe fsmonitor
   once, discover filter overrides, then unstaged /
   staged (--cached) / untracked listing concurrently.
   Unstaged and untracked failures propagate; staged
   failure only warns (partial clone may lack a HEAD
   blob) and contributes empty.  Untracked lines decode
   one by one (listing kept ASCII via quotePath);
   undecodable paths warn and skip, nested-repo
   directories (trailing /) skip silently; each file
   diffs --no-index -- /dev/null <file> sequentially,
   exit 1 with empty stdout and non-empty stderr warns
   could-not-compare (file vanished) while other patches
   stay visible; its stdout appends regardless.
   Warnings precede the formatted diff.  No aggregate
   deadline: each command is bounded individually. *)
let staged_warning =
  "Warning: incomplete diff. Staged changes are unavailable.\n"

let unsupported_path_warning line =
  Printf.sprintf "Warning: incomplete diff. Unsupported untracked path %s.\n"
    line

let could_not_compare_warning file =
  Printf.sprintf "Warning: incomplete diff. Could not compare %S.\n" file

type untracked_step =
  | Skip_directory
  | Warn_unsupported of string
  | Diff_untracked of string list (* extra args *)

let untracked_step ~decoded line =
  match decoded with
  | None -> Warn_unsupported (unsupported_path_warning line)
  | Some file ->
      let n = String.length file in
      if n > 0 && file.[n - 1] = '/' then Skip_directory
      else Diff_untracked [ "--no-index"; "--"; "/dev/null"; file ]

let untracked_vanished output =
  output.exit_code = 1 && output.stdout = "" && output.stderr <> ""

let collect_plan =
  [ "resolve permission profile"; "worktree_root_args (None -> (false, \"\"))";
    "pin root_args"; "detect_fsmonitor_override (once)";
    "diff_filter_config_overrides";
    "join(unstaged, staged --cached, untracked ls-files)";
    "staged error -> warning + empty";
    "per untracked file: decode, skip dirs, --no-index diff, append";
    "warnings ^ format_diff(staged, working_tree)" ]

(* format_diff: empty staged returns the working tree
   verbatim (no header); otherwise bold Staged header,
   and the Unstaged-and-untracked header only when the
   working tree is non-empty, separated by one newline.
   Headers are raw ANSI bold, not styled spans. *)
let format_diff ~staged ~working_tree =
  if staged = "" then working_tree
  else
    "\x1b[1mStaged\x1b[0m\n" ^ staged
    ^ if working_tree = "" then ""
      else "\n\x1b[1mUnstaged and untracked\x1b[0m\n" ^ working_tree

let assemble_diff ~warnings ~staged ~working_tree =
  warnings ^ format_diff ~staged ~working_tree

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "git-diff-not-a-repo";
      source = "upstream unit test";
      probe = "/diff outside a repository";
      pinned = "(false, empty), no further git commands";
      alternative = "error surfaced to the user" };
    { id = "git-diff-profile-probe-diagnostic";
      source = "upstream unit test";
      probe = "profile active, probe exit 128, other stderr";
      pinned = "error preserves exit and stderr";
      alternative = "treated as not-a-repo" };
    { id = "git-diff-staged-partial-clone";
      source = "upstream unit test";
      probe = "staged capture fails, unstaged succeeds";
      pinned = "warning line, unstaged diff still shown";
      alternative = "whole /diff errors" };
    { id = "git-diff-filter-driver-neutralised";
      source = "upstream unit test";
      probe = "filter.lfs.clean configured";
      pinned = "GIT_CONFIG overrides clean/process empty, required false";
      alternative = "filter executes during /diff" };
    { id = "git-diff-untracked-vanished";
      source = "upstream unit test";
      probe = "untracked file deleted between ls-files and diff";
      pinned = "could-not-compare warning, other patches visible";
      alternative = "whole /diff errors" };
    { id = "git-diff-format-headers";
      source = "upstream snapshot";
      probe = "staged only / unstaged only / both";
      pinned = "headers exactly as format_diff, none when staged empty";
      alternative = "both headers always" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)

let corner_format_diff =
  format_diff ~staged:"" ~working_tree:"x" = "x"
  && format_diff ~staged:"s" ~working_tree:"" = "\x1b[1mStaged\x1b[0m\ns"
  && format_diff ~staged:"" ~working_tree:"" = ""

let corner_root_splice =
  splice_root_args [ "git"; "diff" ] [ "-C"; "root" ]
  = [ "git"; "-C"; "root"; "diff" ]
  && splice_root_args [ "git"; "diff" ] [] = [ "git"; "diff" ]
