(* Live git process effect (differential fix round 3):
   executes the transcribed git-utils plans
   (Codex_git_utils_body argv/decision/parser shapes reused
   unchanged) against the real git binary.

   Upstream: git-utils/src/git_process.rs (spawn in its own
   process group, stdin null, stdout/stderr piped,
   kill-tree-on-drop, timeout -> None),
   operations.rs (run_git with safe.bareRepository +
   hooksPath=/dev/null prefixes, GitCommand error shaping,
   ensure_git_repository / resolve_head 128 mapping),
   branch.rs (merge_base_with_head order), info.rs
   (collect_git_info partial probes, get_head_state,
   recent_commits, default branch), status.rs
   (worktree_status argv + parser).

   Env scrub: protocol shell_environment
   NON_INHERITABLE_ENV_VARS removed case-insensitively
   before spawn, including caller-supplied overrides
   (scrub_non_inheritable_env_vars).  Fix round 10:
   the round-3 list was an invented API-key set; the
   upstream nine names are reused from
   Codex_shell_spawn_environment. *)

module Body = Codex_git_utils_body
module Spawn_env = Codex_shell_spawn_environment

external setpgid_self : unit -> unit = "codex_setpgid_self"

let non_inheritable_env = Spawn_env.non_inheritable_env_vars

let scrubbed_env extra =
  let base =
    Unix.environment () |> Array.to_list
    |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with
           | Some eq ->
               let name = String.sub entry 0 eq in
               if Spawn_env.is_non_inheritable_env_var name then None
               else
                 Some
                   ( name,
                     String.sub entry (eq + 1)
                       (String.length entry - eq - 1) )
           | None -> None)
  in
  let merged =
    List.fold_left
      (fun acc (name, value) ->
        (name, value) :: List.filter (fun (n, _) -> n <> name) acc)
      base extra
  in
  let merged =
    List.filter
      (fun (name, _) ->
        not (Spawn_env.is_non_inheritable_env_var name))
      merged
  in
  Array.of_list (List.map (fun (n, v) -> n ^ "=" ^ v) merged)

type git_output = {
  status_code : int option;
  status_display : string;
  stdout : string;
  stderr : string;
}

(* Rust ExitStatus Display on unix: "exit status: N" or
   "signal: N (SIGNAME)"; code() is None on signal. *)
let os_signal signal =
  let table =
    [
      (Sys.sighup, 1, "SIGHUP");
      (Sys.sigint, 2, "SIGINT");
      (Sys.sigquit, 3, "SIGQUIT");
      (Sys.sigill, 4, "SIGILL");
      (Sys.sigabrt, 6, "SIGABRT");
      (Sys.sigbus, 7, "SIGBUS");
      (Sys.sigfpe, 8, "SIGFPE");
      (Sys.sigkill, 9, "SIGKILL");
      (Sys.sigsegv, 11, "SIGSEGV");
      (Sys.sigpipe, 13, "SIGPIPE");
      (Sys.sigalrm, 14, "SIGALRM");
      (Sys.sigterm, 15, "SIGTERM");
    ]
  in
  match
    List.find_opt (fun (ocaml_signal, _, _) -> ocaml_signal = signal)
      table
  with
  | Some (_, number, name) -> (number, name)
  | None -> (signal, Printf.sprintf "signal %d" signal)

(* Spawn git in its own process group (process_group(0):
   setpgid, same session -- not setsid); on timeout kill
   the whole group (kill-tree-on-drop + kill_on_drop).
   Spawn failure (bad cwd, missing git) collapses to
   None via a CLOEXEC error pipe, per git_process.rs
   spawn().ok()? -- not an exit-127 output. *)
let spawn_git ~cwd ~env args ~timeout_secs =
  let stdout_r, stdout_w = Unix.pipe () in
  let stderr_r, stderr_w = Unix.pipe () in
  let error_r, error_w = Unix.pipe () in
  Unix.set_close_on_exec stdout_r;
  Unix.set_close_on_exec stderr_r;
  Unix.set_close_on_exec error_r;
  Unix.set_close_on_exec error_w;
  match Unix.fork () with
  | 0 ->
      (* child *)
      (try
         setpgid_self ();
         Unix.chdir cwd;
         let devnull = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
         Unix.dup2 devnull Unix.stdin;
         Unix.dup2 stdout_w Unix.stdout;
         Unix.dup2 stderr_w Unix.stderr;
         Unix.close stdout_r;
         Unix.close stdout_w;
         Unix.close stderr_r;
         Unix.close stderr_w;
         Unix.close error_r;
         Unix.execvpe "git" (Array.of_list ("git" :: args)) env
       with Unix.Unix_error (err, _, _) ->
         let byte = Bytes.make 1 (Char.chr (Obj.magic err land 0xff)) in
         (try ignore (Unix.write error_w byte 0 1) with _ -> ()));
      Unix._exit 127
  | pid ->
      Unix.close stdout_w;
      Unix.close stderr_w;
      Unix.close error_w;
      let spawn_failed =
        let byte = Bytes.create 1 in
        try Unix.read error_r byte 0 1 > 0 with _ -> false
      in
      Unix.close error_r;
      if spawn_failed then begin
        Unix.close stdout_r;
        Unix.close stderr_r;
        (try ignore (Unix.waitpid [] pid) with _ -> ());
        None
      end
      else begin
        let deadline =
          Unix.gettimeofday () +. float_of_int timeout_secs
        in
        let out_buffer = Buffer.create 4096 in
        let err_buffer = Buffer.create 1024 in
        let chunk = Bytes.create 8192 in
        let open_fds =
          ref [ (stdout_r, out_buffer); (stderr_r, err_buffer) ]
        in
        let timed_out = ref false in
        while !open_fds <> [] do
          let remaining = deadline -. Unix.gettimeofday () in
          if remaining <= 0.0 then begin
            timed_out := true;
            open_fds := []
          end
          else
            match
              Unix.select (List.map fst !open_fds) [] [] remaining
            with
            | [], _, _ ->
                timed_out := true;
                open_fds := []
            | ready, _, _ ->
                open_fds :=
                  List.filter
                    (fun (fd, buffer) ->
                      if not (List.mem fd ready) then true
                      else
                        try
                          let read =
                            Unix.read fd chunk 0 (Bytes.length chunk)
                          in
                          if read = 0 then false
                          else begin
                            Buffer.add_subbytes buffer chunk 0 read;
                            true
                          end
                        with Unix.Unix_error (Unix.EINTR, _, _) ->
                          true)
                    !open_fds
        done;
        Unix.close stdout_r;
        Unix.close stderr_r;
        if !timed_out then begin
          (try Unix.kill (-pid) Sys.sigkill with _ -> ());
          (try ignore (Unix.waitpid [] pid) with _ -> ());
          None
        end
        else
          let _, status = Unix.waitpid [] pid in
          let status_code, status_display =
            match status with
            | Unix.WEXITED code ->
                (Some code, Printf.sprintf "exit status: %d" code)
            | Unix.WSIGNALED signal ->
                let os_number, name = os_signal signal in
                ( None,
                  Printf.sprintf "signal: %d (%s)" os_number name )
            | Unix.WSTOPPED _ -> (None, "stopped")
          in
          Some
            {
              status_code;
              status_display;
              stdout = Buffer.contents out_buffer;
              stderr = Buffer.contents err_buffer;
            }
      end

let utf8_valid text =
  let len = String.length text in
  let rec go i =
    if i >= len then true
    else
      let c = Char.code text.[i] in
      if c < 0x80 then go (i + 1)
      else
        let extra, min_code =
          if c land 0xE0 = 0xC0 then (1, 0x80)
          else if c land 0xF0 = 0xE0 then (2, 0x800)
          else if c land 0xF8 = 0xF0 then (3, 0x10000)
          else (-1, 0)
        in
        if extra < 0 || i + extra >= len then false
        else
          let rec cont j code =
            if j > extra then code >= min_code && code <= 0x10FFFF
            else
              let cc = Char.code text.[i + j] in
              cc land 0xC0 = 0x80
              && cont (j + 1) ((code lsl 6) lor (cc land 0x3F))
          in
          cont 1 (c land (0x7F lsr (extra + 1))) && go (i + extra + 1)
  in
  go 0

(* run_git (operations.rs): prefixes, caller env before
   scrub, nonzero -> GitCommand with trimmed stderr. *)
let run_git ~cwd ?(env = []) ?(config_overrides = [])
    ?(timeout_secs = Body.git_command_timeout_secs) args =
  let argv = Body.run_git_argv ~windows:false args in
  let env = scrubbed_env (env @ Body.git_config_override_env config_overrides) in
  match spawn_git ~cwd ~env argv ~timeout_secs with
  | None ->
      Error
        (Body.Io
           (Printf.sprintf "git command `%s` timed out or failed to spawn"
              (Body.build_command_string argv)))
  | Some output ->
      if output.status_code = Some 0 then Ok output.stdout
      else
        Error
          (Body.Git_command
             {
               command = Body.build_command_string argv;
               status_display = output.status_display;
               status_code = output.status_code;
               stderr = Body.trim output.stderr;
             })

let run_git_for_stdout ~cwd ?env ?config_overrides ?timeout_secs args =
  let argv = Body.run_git_argv ~windows:false args in
  match run_git ~cwd ?env ?config_overrides ?timeout_secs args with
  | Error e -> Error e
  | Ok stdout -> (
      match
        Body.run_git_stdout_result
          ~command:(Body.build_command_string argv) ~success:true ~stdout
          ~utf8_ok:(utf8_valid stdout)
      with
      | `Ok trimmed -> Ok trimmed
      | `Error e -> Error e
      | `Git_command_error -> Error (Body.Io "unreachable"))

let path_debug path = Printf.sprintf "%S" path

let ensure_git_repository ~cwd =
  let result =
    match run_git_for_stdout ~cwd Body.ensure_git_repository_argv with
    | Ok output -> `Ok output
    | Error e -> `Error e
  in
  match
    Body.ensure_git_repository_decision ~path_debug:(path_debug cwd) result
  with
  | `Ok -> Ok ()
  | `Error e -> Error e

let resolve_head ~cwd =
  let result =
    match run_git_for_stdout ~cwd Body.resolve_head_argv with
    | Ok sha -> `Ok sha
    | Error e -> `Error e
  in
  match Body.resolve_head_decision result with
  | `Ok head -> Ok head
  | `Error e -> Error e

let resolve_repository_root ~cwd =
  run_git_for_stdout ~cwd Body.resolve_repository_root_argv

(* merge_base_with_head (branch.rs order) *)
let merge_base_with_head ~cwd ~branch =
  match ensure_git_repository ~cwd with
  | Error e -> Error e
  | Ok () -> (
      match resolve_repository_root ~cwd with
      | Error e -> Error e
      | Ok root -> (
          match resolve_head ~cwd:root with
          | Error e -> Error e
          | Ok None -> Ok None
          | Ok (Some head) -> (
              let branch_ref_result =
                match
                  run_git_for_stdout ~cwd:root
                    (Body.resolve_branch_ref_argv branch)
                with
                | Ok rev -> `Ok rev
                | Error e -> `Error e
              in
              match Body.resolve_branch_ref_decision branch_ref_result with
              | `Error e -> Error e
              | `Ok None -> Ok None
              | `Ok (Some branch_ref) ->
                  let upstream_ref =
                    match
                      run_git_for_stdout ~cwd:root
                        (Body.upstream_ref_argv branch)
                    with
                    | Error _ -> None
                    | Ok upstream ->
                        if upstream = "" then None
                        else
                          (match
                             run_git_for_stdout ~cwd:root
                               (Body.left_right_count_argv branch upstream)
                           with
                           | Error _ -> None
                           | Ok counts ->
                               Body.upstream_ahead_decision ~upstream ~counts)
                  in
                  let preferred =
                    Body.preferred_ref ~branch_ref ~upstream_ref
                  in
                  (match
                     run_git_for_stdout ~cwd:root
                       (Body.merge_base_argv head preferred)
                   with
                   | Ok base -> Ok (Some base)
                   | Error e -> Error e))))

(* local git command for info probes: GIT_OPTIONAL_LOCKS=0,
   fsmonitor pinned disabled, 5s timeout, None on any
   failure (info.rs run_git_command_with_timeout). *)
let local_git_stdout ~cwd args =
  let argv =
    Body.local_git_argv ~windows:false
      ~fsmonitor:Body.Fsmonitor_disabled args
  in
  let env = scrubbed_env Body.local_git_env in
  match
    spawn_git ~cwd ~env argv ~timeout_secs:Body.git_command_timeout_secs
  with
  | Some { status_code = Some 0; stdout; _ } -> Some stdout
  | _ -> None

let collect_git_info ~cwd =
  let head = local_git_stdout ~cwd Body.collect_git_info_argv in
  let repository_url =
    match local_git_stdout ~cwd Body.get_git_origin_url_argv with
    | Some url ->
        let url = Body.trim url in
        if url = "" then None else Body.canonicalize_git_remote_url url
    | None -> None
  in
  Body.git_info_from_probes ~head ~repository_url

let get_head_state ~cwd =
  let argv =
    Body.local_git_argv ~windows:false ~fsmonitor:Body.Fsmonitor_disabled
      Body.get_head_state_argv
  in
  let env = scrubbed_env Body.local_git_env in
  let output =
    match
      spawn_git ~cwd ~env argv ~timeout_secs:Body.git_command_timeout_secs
    with
    | Some output -> Some (output.status_code, output.stdout)
    | None -> None
  in
  Body.git_head_state_decision ~output

let recent_commits ~cwd ~limit =
  match local_git_stdout ~cwd [ "rev-parse"; "--git-dir" ] with
  | None -> []
  | Some _ -> (
      match local_git_stdout ~cwd (Body.recent_commits_argv limit) with
      | None -> []
      | Some text -> Body.parse_recent_commits text)

let git_remotes ~cwd =
  match local_git_stdout ~cwd [ "remote" ] with
  | None -> []
  | Some text ->
      Body.order_remotes
        (List.filter (fun line -> line <> "") (Body.rust_lines text))

let default_branch ~cwd =
  let from_remote remote =
    match local_git_stdout ~cwd (Body.symbolic_ref_argv remote) with
    | Some stdout -> Body.parse_symbolic_ref ~remote stdout
    | None -> (
        match local_git_stdout ~cwd [ "remote"; "show"; remote ] with
        | Some text -> Body.parse_remote_show_head text
        | None -> None)
  in
  let rec go = function
    | [] -> None
    | remote :: rest -> (
        match from_remote remote with
        | Some branch -> Some branch
        | None -> go rest)
  in
  match go (git_remotes ~cwd) with
  | Some branch -> Some branch
  | None ->
      List.find_opt
        (fun candidate ->
          local_git_stdout ~cwd (Body.verify_local_branch_argv candidate)
          <> None)
        Body.default_branch_local_candidates

let worktree_status ~cwd =
  match local_git_stdout ~cwd Body.worktree_status_argv with
  | None -> None
  | Some output -> Body.parse_worktree_status output

(* get_git_repo_root: ancestor .git probe, no git binary *)
let git_repo_root ~cwd =
  let is_dir path =
    try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false
  in
  let base =
    Body.git_repo_root_base ~base:cwd ~is_dir:(is_dir cwd)
      ~parent:(Some (Filename.dirname cwd))
  in
  match base with
  | None -> None
  | Some base ->
      let rec ancestors dir =
        dir
        :: (let parent = Filename.dirname dir in
            if parent = dir then [] else ancestors parent)
      in
      let probe dir =
        let dot_git = Filename.concat dir ".git" in
        let exists = Sys.file_exists dot_git in
        ( exists,
          exists && is_dir dot_git,
          Sys.file_exists (Filename.concat dot_git "HEAD") )
      in
      Option.map fst
        (Body.find_ancestor_git_entry ~ancestors:(ancestors base) ~probe)
