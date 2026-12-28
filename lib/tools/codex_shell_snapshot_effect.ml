(* Live shell snapshot capture + replay effect (fix
   round 12 / pass 13, tools partition).

   Upstream: core/src/shell_snapshot.rs capture_snapshot
   + run_script_with_timeout (login shell -lc, stdin
   /dev/null, cwd, full env minus CODEX_TOOL_CALL_ID
   minus non-inheritable names, 10s timeout,
   "Snapshot command timed out for {shell}" /
   "Failed to execute {shell}" / "Snapshot command
   exited with status {status}: {stderr}" /
   "invalid shell snapshot capture"), shell-command
   snapshot_capture_script (declarations=true,
   environment=false without a credential broker,
   Interactive startup), CapturedSnapshot::parse,
   render_script over the shell-environment policy,
   write to <codex_home>/shell_snapshots/<file> with
   parent creation; exec-server restore flags
   (bash -pc + "set +o privileged", zsh -fc +
   "setopt RCS", sh -c) for replay.

   The decision bodies are Codex_shell_snapshot_body /
   Codex_shell_spawn_environment, reused unchanged.
   parse_shell is the tree-sitter host injection: with
   no vendored grammar it is None here, so zsh tied
   arrays degrade to UnparsedArray exactly as the body
   specifies for a missing tree (registered residual
   under the tree-sitter cluster); bash/sh captures do
   not consult it.  Spawn shape copy-style reused from
   Codex_git_process_effect (own process group via
   codex_setpgid_self, CLOEXEC error pipe, select drain,
   group kill on timeout); upstream core uses a new
   session (ProcessMode::NewSession) -- the group kill
   covers the same tree for the timeout path.
   Credential-broker capture (environment=true +
   virtualization) stays with the broker owner. *)

module Body = Codex_shell_snapshot_body
module Spawn_env = Codex_shell_spawn_environment
module Literals = Codex_shell_snapshot_literals

external setpgid_self : unit -> unit = "codex_setpgid_self"

let snapshot_timeout_secs = 10
let snapshot_dir_name = "shell_snapshots"

type shell = {
  shell_type : Spawn_env.shell_type;
  shell_path : string;
}

let shell_name shell = Spawn_env.shell_type_name shell.shell_type

(* ShellType Debug spelling for the bail wordings. *)
let shell_type_debug = function
  | Spawn_env.Shell_zsh -> "Zsh"
  | Spawn_env.Shell_bash -> "Bash"
  | Spawn_env.Shell_powershell -> "PowerShell"
  | Spawn_env.Shell_sh -> "Sh"
  | Spawn_env.Shell_cmd -> "Cmd"

(* derive_exec_args (core/src/shell.rs): login = -lc. *)
let derive_exec_args shell ~login script =
  match shell.shell_type with
  | Spawn_env.Shell_zsh | Spawn_env.Shell_bash | Spawn_env.Shell_sh
    ->
      [ shell.shell_path; (if login then "-lc" else "-c"); script ]
  | Spawn_env.Shell_powershell ->
      shell.shell_path
      :: ((if login then [] else [ "-NoProfile" ])
         @ [ "-Command"; script ])
  | Spawn_env.Shell_cmd -> [ shell.shell_path; "/c"; script ]

(* Full inherited env minus CODEX_TOOL_CALL_ID and the
   non-inheritable names, plus caller overrides applied
   before the scrub (scrub_non_inheritable_env_vars
   runs last upstream). *)
let capture_env overrides =
  let base =
    Unix.environment () |> Array.to_list
    |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with
           | Some eq ->
               Some
                 ( String.sub entry 0 eq,
                   String.sub entry (eq + 1)
                     (String.length entry - eq - 1) )
           | None -> None)
  in
  let merged =
    List.fold_left
      (fun acc (name, value) ->
        (name, value) :: List.filter (fun (n, _) -> n <> name) acc)
      base overrides
  in
  merged
  |> List.filter (fun (name, _) ->
         name <> Spawn_env.codex_tool_call_id_env_var
         && not (Spawn_env.is_non_inheritable_env_var name))
  |> List.map (fun (name, value) -> name ^ "=" ^ value)
  |> Array.of_list

type run_output = {
  status_code : int option;
  status_display : string;
  stdout : string;
  stderr : string;
}

let os_signal signal =
  let table =
    [ (Sys.sighup, 1, "SIGHUP"); (Sys.sigint, 2, "SIGINT");
      (Sys.sigquit, 3, "SIGQUIT"); (Sys.sigill, 4, "SIGILL");
      (Sys.sigabrt, 6, "SIGABRT"); (Sys.sigbus, 7, "SIGBUS");
      (Sys.sigfpe, 8, "SIGFPE"); (Sys.sigkill, 9, "SIGKILL");
      (Sys.sigsegv, 11, "SIGSEGV"); (Sys.sigpipe, 13, "SIGPIPE");
      (Sys.sigalrm, 14, "SIGALRM"); (Sys.sigterm, 15, "SIGTERM") ]
  in
  match
    List.find_opt (fun (ocaml_signal, _, _) -> ocaml_signal = signal)
      table
  with
  | Some (_, number, name) -> (number, name)
  | None -> (signal, Printf.sprintf "signal %d" signal)

(* Ok output / Error wording.  Spawn failure is
   "Failed to execute {shell}: {io error}" (anyhow
   context chain display), timeout is the upstream
   bail wording. *)
let run_argv_with_timeout shell ~cwd ~env_overrides ~timeout_secs
    args =
  let env = capture_env env_overrides in
  let stdout_r, stdout_w = Unix.pipe () in
  let stderr_r, stderr_w = Unix.pipe () in
  let error_r, error_w = Unix.pipe () in
  Unix.set_close_on_exec stdout_r;
  Unix.set_close_on_exec stderr_r;
  Unix.set_close_on_exec error_r;
  Unix.set_close_on_exec error_w;
  match Unix.fork () with
  | 0 ->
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
         Unix.execve shell.shell_path (Array.of_list args) env
       with Unix.Unix_error (err, _, _) ->
         let message = Unix.error_message err in
         (try
            ignore
              (Unix.write error_w (Bytes.of_string message) 0
                 (String.length message))
          with _ -> ()));
      Unix._exit 127
  | pid ->
      Unix.close stdout_w;
      Unix.close stderr_w;
      Unix.close error_w;
      let spawn_error =
        let buffer = Buffer.create 64 in
        let chunk = Bytes.create 256 in
        let rec drain () =
          match Unix.read error_r chunk 0 (Bytes.length chunk) with
          | 0 -> ()
          | read ->
              Buffer.add_subbytes buffer chunk 0 read;
              drain ()
          | exception Unix.Unix_error (Unix.EINTR, _, _) -> drain ()
        in
        (try drain () with _ -> ());
        Buffer.contents buffer
      in
      Unix.close error_r;
      if spawn_error <> "" then begin
        Unix.close stdout_r;
        Unix.close stderr_r;
        (try ignore (Unix.waitpid [] pid) with _ -> ());
        Error
          (Printf.sprintf "Failed to execute %s: %s"
             (shell_name shell) spawn_error)
      end
      else begin
        let deadline =
          Unix.gettimeofday () +. float_of_int timeout_secs
        in
        let out_buffer = Buffer.create 8192 in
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
          Error
            (Printf.sprintf "Snapshot command timed out for %s"
               (shell_name shell))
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
          Ok
            { status_code;
              status_display;
              stdout = Buffer.contents out_buffer;
              stderr = Buffer.contents err_buffer }
      end

let default_policy : Spawn_env.shell_env_policy =
  { inherit_policy = Spawn_env.Inherit_all;
    ignore_default_excludes = false;
    exclude = [];
    set = [];
    include_only = [] }

(* render_script allowed keys: create_env_from_vars over
   the export names under the policy (populate_env with
   the names as vars); set keys are never retained. *)
let allowed_export_keys policy captured =
  let vars =
    List.map
      (fun (export : Body.captured_export) -> (export.key, ""))
      captured.Body.exports
  in
  Spawn_env.populate_env ~windows:false vars policy None
  |> List.map fst

let parse_captured shell_type raw =
  Body.parse_captured_snapshot
    ~parse_shell:(fun _ -> None)
    ~literal_word_bytes:(fun node source ->
      Literals.literal_word_bytes node source shell_type
        Literals.Quoting_posix)
    shell_type raw

(* capture_snapshot without a credential broker:
   Interactive startup, declarations, no environment
   record; render under the policy. *)
let capture_snapshot shell ~cwd ~env_overrides ~policy =
  match shell.shell_type with
  | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd ->
      Error
        (Printf.sprintf "Shell snapshot not supported yet for %s"
           (shell_type_debug shell.shell_type))
  | _ -> (
      let options : Body.snapshot_capture_options =
        { startup = Body.Startup_interactive;
          declarations = true;
          environment = false }
      in
      match Body.snapshot_capture_script shell.shell_type options with
      | None ->
          Error
            (Printf.sprintf
               "Shell snapshotting is not yet supported for %s"
               (shell_type_debug shell.shell_type))
      | Some script -> (
          match
            run_argv_with_timeout shell ~cwd ~env_overrides
              ~timeout_secs:snapshot_timeout_secs
              (derive_exec_args shell ~login:true script)
          with
          | Error _ as error -> error
          | Ok output ->
              if output.status_code <> Some 0 then
                Error
                  (Printf.sprintf
                     "Snapshot command exited with status %s: %s"
                     output.status_display
                     (Body.utf8_lossy output.stderr))
              else
                match
                  parse_captured shell.shell_type
                    (Body.utf8_lossy output.stdout)
                with
                | None -> Error "invalid shell snapshot capture"
                | Some captured ->
                    Ok
                      (Body.render_script captured
                         ~allowed_keys:
                           (allowed_export_keys policy captured)
                         ~set_keys:(List.map fst policy.set))))

let rec mkdir_p path =
  if path = "" || path = "." || Sys.file_exists path then ()
  else begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

(* write_shell_snapshot: parent creation + write, with
   the upstream context wordings. *)
let write_snapshot ~output_path contents =
  let parent = Filename.dirname output_path in
  (try mkdir_p parent
   with Unix.Unix_error (err, _, _) ->
     raise
       (Failure
          (Printf.sprintf "Failed to create snapshot parent %s: %s"
             parent (Unix.error_message err))));
  try
    let channel = open_out_bin output_path in
    output_string channel contents;
    close_out channel;
    Ok ()
  with Sys_error message ->
    Error
      (Printf.sprintf "Failed to write snapshot to %s: %s"
         output_path message)

let snapshot_path ~codex_home ~file_name =
  Filename.concat
    (Filename.concat codex_home snapshot_dir_name)
    file_name

(* Replay (exec-server restore shape): privileged/rcs
   startup suppression, restore sourced with failure
   reported, then the user script.  Returns the run
   output so callers can verify restored state. *)
let replay_script shell ~snapshot_path:source ~script =
  let startup =
    match shell.shell_type with
    | Spawn_env.Shell_bash -> "set +o privileged\n"
    | Spawn_env.Shell_zsh -> "setopt RCS\n"
    | _ -> ""
  in
  Printf.sprintf
    "%sif ! . %s >/dev/null 2>&1; then printf 'failed to restore \
     shell snapshot\\n' >&2; exit 1; fi\n%s"
    startup
    (Body.shlex_try_quote source
     |> Option.value ~default:source)
    script

let replay shell ~cwd ~env_overrides ~snapshot_path:source ~script =
  let flag =
    match shell.shell_type with
    | Spawn_env.Shell_bash -> "-pc"
    | Spawn_env.Shell_zsh -> "-fc"
    | _ -> "-c"
  in
  let full = replay_script shell ~snapshot_path:source ~script in
  run_argv_with_timeout shell ~cwd ~env_overrides
    ~timeout_secs:snapshot_timeout_secs
    [ shell.shell_path; flag; full ]
