(* Cli round-16 live execution bodies (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Deepens the round-15 registered long tail: the integrator
   effect bodies themselves, for the arms whose bodies are
   cli-owned and executable on Linux x64 without network,
   login or dialogue.  Previous rounds pinned these bodies as
   step plans behind effect records; this module is the
   bodies:

   1. Subprocess execution with the exact shapes the cli arms
      need: spawn-and-wait returning the Rust ExitStatus
      rendering ("exit status: N" / "signal: N (SIGTERM)"),
      spawn-and-capture with stdin feeding, output caps,
      timeout with SIGTERM-then-SIGKILL escalation, env
      scrub/add (resume-token and handoff-env discipline),
      cwd selection (update action runs in "/" on Unix so
      package managers cannot see project config).
   2. Filesystem bodies: atomic write with 0600 (auth.json
      shape), mkdir -p, tempdir creation, try-lock via
      lockf, PATH resolution restricted to absolute entries
      (the Windows update-command rule, executable here as
      pure path logic), current-exe fallback wording.
   3. Terminal bodies: is_terminal gates, confirm() (prompt
      to stderr, y/yes case-insensitive), read_stdin_secret
      (terminal refusal, reading notice, trim, empty refusal)
      returning the exit-1 outcome as a value instead of
      calling process::exit, so the driver owns the exit.
   4. Prompt normalisation (CRLF/CR -> LF) and the
      agents-overview / remote-auth terminal gates from
      run_interactive_tui, as pure decisions.

   Nothing here was run live this round (hard rule): the
   bodies compile and are wired for the integrator; goldens
   are hand-derived from the upstream wording and the pure
   decisions only.

   Reuse: in-library only -- Codex_cli_codec_hash_primitives
   (write_all, unix_error_message, trim), Codex_cli_executable_backend
   (anyhow shape, broken-pipe classification),
   Codex_cli_bundle_update (update-action wording),
   Codex_cli_platform_arms (WSL path normalisation for
   the non-Windows update spawn).  ococ lib/cli.ml,
   lib/platform.ml, lib/http_server.ml and sqrequest/
   checked: opencode/Bun process semantics, no codex
   exit-status/update/login wording, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100% of this
   module. *)

module P = Codex_cli_codec_hash_primitives
module Exec_backend = Codex_cli_executable_backend
module Platform_arms = Codex_cli_platform_arms

(* ================================================================ *)
(* 1. Exit status rendering (std::process::ExitStatus Display)      *)
(* ================================================================ *)

type exit_status =
  | Exited of int
  | Signalled of int (* signal number *)
  | Stopped of int

let signal_name = function
  | 1 -> "SIGHUP"
  | 2 -> "SIGINT"
  | 3 -> "SIGQUIT"
  | 6 -> "SIGABRT"
  | 8 -> "SIGFPE"
  | 9 -> "SIGKILL"
  | 11 -> "SIGSEGV"
  | 13 -> "SIGPIPE"
  | 15 -> "SIGTERM"
  | n -> Printf.sprintf "signal %d" n

(* Rust renders "exit status: 0", "signal: 15 (SIGTERM)" on
   Unix; the update arms interpolate it verbatim into
   "`{cmd}` failed with status {status}" and "Daemon update
   failed with status {status}". *)
let exit_status_to_string = function
  | Exited code -> Printf.sprintf "exit status: %d" code
  | Signalled sig_ ->
      Printf.sprintf "signal: %d (%s)" sig_ (signal_name sig_)
  | Stopped sig_ ->
      Printf.sprintf "stopped (not terminated) by signal: %d (%s)" sig_
        (signal_name sig_)

let exit_status_success = function Exited 0 -> true | _ -> false

(* Shell-shaped code for arms that propagate a child status:
   128 + signal for signal deaths. *)
let exit_status_shell_code = function
  | Exited code -> code
  | Signalled sig_ -> 128 + sig_
  | Stopped sig_ -> 128 + sig_

let exit_status_of_unix = function
  | Unix.WEXITED code -> Exited code
  | Unix.WSIGNALED sig_ -> Signalled sig_
  | Unix.WSTOPPED sig_ -> Stopped sig_

(* ================================================================ *)
(* 2. Subprocess bodies                                             *)
(* ================================================================ *)

type spawn_spec = {
  sp_program : string;
  sp_args : string list;
  sp_cwd : string option;
  sp_env_add : (string * string) list;
  sp_env_remove : string list;
  sp_stdin : string option;
}

let spawn_spec program args =
  {
    sp_program = program;
    sp_args = args;
    sp_cwd = None;
    sp_env_add = [];
    sp_env_remove = [];
    sp_stdin = None;
  }

(* Environment for the child: parent env minus removals, with
   additions overriding.  Order is parent order then new
   additions, matching Command::env mutation semantics closely
   enough for the arms that scrub resume/handoff keys. *)
let child_env spec =
  let removed = spec.sp_env_remove in
  let base =
    Unix.environment () |> Array.to_list
    |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with
           | None -> None
           | Some idx ->
               let key = String.sub entry 0 idx in
               if List.mem key removed
                  || List.mem_assoc key spec.sp_env_add
               then None
               else Some entry)
  in
  let additions =
    List.map (fun (k, v) -> k ^ "=" ^ v) spec.sp_env_add
  in
  Array.of_list (base @ additions)

let exec_child spec ~stdin_fd ~stdout_fd ~stderr_fd =
  (match spec.sp_cwd with
   | Some dir -> Unix.chdir dir
   | None -> ());
  Unix.dup2 stdin_fd Unix.stdin;
  Unix.dup2 stdout_fd Unix.stdout;
  Unix.dup2 stderr_fd Unix.stderr;
  Unix.execve spec.sp_program
    (Array.of_list (spec.sp_program :: spec.sp_args))
    (child_env spec)

(* Command::status(): inherit stdio, wait, return the status.
   Spawn failure is the io::Error the arms propagate with `?`
   (anyhow exit 1, no extra wording). *)
let spawn_status spec =
  match Unix.fork () with
  | 0 -> (
      try exec_child spec ~stdin_fd:Unix.stdin ~stdout_fd:Unix.stdout
            ~stderr_fd:Unix.stderr
      with _ -> Unix._exit 127)
  | pid -> (
      match Unix.waitpid [] pid with
      | _, status -> Ok (exit_status_of_unix status)
      | exception Unix.Unix_error (err, fn, arg) ->
          Error (P.unix_error_message err fn arg))

type capture_result = {
  cap_status : exit_status;
  cap_stdout : string;
  cap_stderr : string;
  cap_stdout_truncated : bool;
  cap_stderr_truncated : bool;
  cap_timed_out : bool;
}

(* Read a pipe to EOF with a cap, draining past the cap so the
   child never blocks on a full pipe (the capture-cap shape
   the feedback/doctor arms need). *)
let read_capped fd cap =
  let buf = Buffer.create 8192 in
  let chunk = Bytes.create 8192 in
  let truncated = ref false in
  let rec loop () =
    match Unix.read fd chunk 0 (Bytes.length chunk) with
    | 0 -> ()
    | n ->
        let room = cap - Buffer.length buf in
        if room >= n then Buffer.add_subbytes buf chunk 0 n
        else begin
          if room > 0 then Buffer.add_subbytes buf chunk 0 room;
          truncated := true
        end;
        loop ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ();
  (Buffer.contents buf, !truncated)

(* Spawn with piped stdio, feed stdin, capture both streams.
   Timeout escalation: SIGTERM at the deadline, SIGKILL after
   [kill_grace_seconds]; the result records that the timeout
   fired even if the child then exits 0 in the grace window.
   A cap of [max_int] means unbounded. *)
let spawn_capture ?(timeout_seconds = 0.0) ?(kill_grace_seconds = 2.0)
    ?(stdout_cap = max_int) ?(stderr_cap = max_int) spec =
  let stdin_r, stdin_w = Unix.pipe () in
  let stdout_r, stdout_w = Unix.pipe () in
  let stderr_r, stderr_w = Unix.pipe () in
  match Unix.fork () with
  | 0 -> (
      Unix.close stdin_w;
      Unix.close stdout_r;
      Unix.close stderr_r;
      try
        exec_child spec ~stdin_fd:stdin_r ~stdout_fd:stdout_w
          ~stderr_fd:stderr_w
      with _ -> Unix._exit 127)
  | pid ->
      Unix.close stdin_r;
      Unix.close stdout_w;
      Unix.close stderr_w;
      (match spec.sp_stdin with
       | Some data -> (
           try P.write_all stdin_w data with _ -> ())
       | None -> ());
      Unix.close stdin_w;
      let timed_out = ref false in
      let deadline =
        if timeout_seconds > 0.0 then Unix.gettimeofday () +. timeout_seconds
        else infinity
      in
      (* Poll the child while draining is delegated to the
         capped readers after exit; for the arm shapes here
         (short-lived helpers) draining after wait with pipe
         buffers is the registered simplification, and the
         timeout path kills before draining. *)
      let rec wait_loop term_sent kill_at =
        match Unix.waitpid [ Unix.WNOHANG ] pid with
        | 0, _ ->
            let now = Unix.gettimeofday () in
            if (not term_sent) && now >= deadline then begin
              timed_out := true;
              (try Unix.kill pid Sys.sigterm with _ -> ());
              wait_loop true (now +. kill_grace_seconds)
            end
            else if term_sent && now >= kill_at then begin
              (try Unix.kill pid Sys.sigkill with _ -> ());
              match Unix.waitpid [] pid with
              | _, status -> status
            end
            else begin
              ignore (Unix.select [] [] [] 0.01);
              wait_loop term_sent kill_at
            end
        | _, status -> status
        | exception Unix.Unix_error (Unix.EINTR, _, _) ->
            wait_loop term_sent kill_at
      in
      let status = wait_loop false infinity in
      let stdout, stdout_truncated = read_capped stdout_r stdout_cap in
      let stderr, stderr_truncated = read_capped stderr_r stderr_cap in
      Unix.close stdout_r;
      Unix.close stderr_r;
      Ok
        {
          cap_status = exit_status_of_unix status;
          cap_stdout = stdout;
          cap_stderr = stderr;
          cap_stdout_truncated = stdout_truncated;
          cap_stderr_truncated = stderr_truncated;
          cap_timed_out = !timed_out;
        }

(* ================================================================ *)
(* 3. Filesystem bodies                                             *)
(* ================================================================ *)

let io_error err fn arg = P.unix_error_message err fn arg

(* Atomic write, auth.json shape: write to a sibling temp
   file with the final permissions, fsync, rename over the
   target.  A crash leaves either the old or the new file,
   never a torn one; the temp name carries the pid so
   concurrent writers do not collide. *)
let atomic_write ?(perm = 0o600) path contents =
  let tmp = Printf.sprintf "%s.tmp.%d" path (Unix.getpid ()) in
  try
    let fd =
      Unix.openfile tmp [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] perm
    in
    (try
       P.write_all fd contents;
       Unix.fsync fd;
       Unix.close fd
     with exn ->
       (try Unix.close fd with _ -> ());
       raise exn);
    Unix.chmod tmp perm;
    Unix.rename tmp path;
    Ok ()
  with Unix.Unix_error (err, fn, arg) ->
    (try Unix.unlink tmp with _ -> ());
    Error (io_error err fn arg)

let rec mkdir_p ?(perm = 0o755) path =
  if path = "" || path = "." || path = "/" then Ok ()
  else if Sys.file_exists path then
    if Sys.is_directory path then Ok ()
    else Error (Printf.sprintf "not a directory: %s" path)
  else
    match mkdir_p ~perm (Filename.dirname path) with
    | Error _ as e -> e
    | Ok () -> (
        try
          Unix.mkdir path perm;
          Ok ()
        with
        | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
        | Unix.Unix_error (err, fn, arg) -> Error (io_error err fn arg))

(* tempfile::tempdir shape: a fresh 0700 directory under
   $TMPDIR (or /tmp), removed by the caller's cleanup.  The
   update action uses it as cwd on Windows so no project
   config is consulted. *)
let make_tempdir ?(prefix = "codex-") () =
  let base =
    match Sys.getenv_opt "TMPDIR" with Some dir -> dir | None -> "/tmp"
  in
  let rec attempt n =
    if n > 100 then Error "could not create temporary directory"
    else
      let path =
        Printf.sprintf "%s/%s%d-%d" base prefix (Unix.getpid ())
          (Random.int 1_000_000)
      in
      try
        Unix.mkdir path 0o700;
        Ok path
      with
      | Unix.Unix_error (Unix.EEXIST, _, _) -> attempt (n + 1)
      | Unix.Unix_error (err, fn, arg) -> Error (io_error err fn arg)
  in
  attempt 0

let remove_tempdir path =
  try
    Array.iter
      (fun entry ->
        let full = Filename.concat path entry in
        try if Sys.is_directory full then Unix.rmdir full else Unix.unlink full
        with _ -> ())
      (Sys.readdir path);
    Unix.rmdir path;
    Ok ()
  with Unix.Unix_error (err, fn, arg) -> Error (io_error err fn arg)

(* Try-lock (install/daemon lock shape): non-blocking lockf;
   [Ok None] means another holder owns it, which the arms
   report as already-running rather than queueing. *)
let try_lock_file path =
  try
    let fd = Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o644 in
    try
      Unix.lockf fd Unix.F_TLOCK 0;
      Ok (Some fd)
    with Unix.Unix_error ((Unix.EACCES | Unix.EAGAIN), _, _) ->
      Unix.close fd;
      Ok None
  with Unix.Unix_error (err, fn, arg) -> Error (io_error err fn arg)

let unlock_file fd =
  try
    Unix.lockf fd Unix.F_ULOCK 0;
    Unix.close fd;
    Ok ()
  with Unix.Unix_error (err, fn, arg) -> Error (io_error err fn arg)

(* PATH resolution for the update command: only absolute PATH
   entries are consulted, so a project-local shim can never
   be selected (resolve_windows_update_command_from_path;
   the rule is platform-independent path logic).  Empty
   filtered PATH and not-found carry the exact bail wording. *)
let resolve_command_on_absolute_path ~command ~path_env =
  let entries =
    String.split_on_char ':' path_env
    |> List.filter (fun entry -> entry <> "" && entry.[0] = '/')
  in
  if entries = [] then
    Error
      (Printf.sprintf
         "Could not find an absolute update command `%s` on PATH. \
          Please update manually: https://developers.openai.com/codex/cli/"
         command)
  else
    let rec search = function
      | [] ->
          Error
            (Printf.sprintf "could not find update command `%s` on PATH"
               command)
      | dir :: rest ->
          let candidate = Filename.concat dir command in
          if Sys.file_exists candidate
             && (try Unix.access candidate [ Unix.X_OK ]; true
                 with _ -> false)
          then Ok candidate
          else search rest
    in
    search entries

(* current_exe with the daemon-update fallback wording. *)
let current_exe_or_error () =
  try Ok (Unix.readlink "/proc/self/exe")
  with Unix.Unix_error _ ->
    Error "Cannot locate the launching Codex CLI"

(* ================================================================ *)
(* 4. Terminal bodies                                               *)
(* ================================================================ *)

let stdin_is_terminal () = Unix.isatty Unix.stdin
let stdout_is_terminal () = Unix.isatty Unix.stdout
let stderr_is_terminal () = Unix.isatty Unix.stderr

(* confirm(): prompt on stderr, one line from stdin, only
   y/yes (case-insensitive, trimmed) confirms; EOF declines. *)
let confirm_answer line =
  let answer = String.lowercase_ascii (String.trim line) in
  answer = "y" || answer = "yes"

let confirm ~prompt =
  prerr_endline prompt;
  match input_line stdin with
  | line -> Ok (confirm_answer line)
  | exception End_of_file -> Ok false

(* read_stdin_secret: the three refusal/notice wordings per
   credential kind, trim, empty refusal.  Upstream exits 1
   directly; here the outcome is a value and the driver maps
   it to the same exit, keeping stdout untouched. *)
type stdin_secret_kind = Secret_api_key | Secret_access_token

let stdin_secret_wording = function
  | Secret_api_key ->
      ( "--with-api-key expects the API key on stdin. Try piping it, \
         e.g. `printenv OPENAI_API_KEY | codex login --with-api-key`.",
        "Reading API key from stdin...",
        "No API key provided via stdin." )
  | Secret_access_token ->
      ( "--with-access-token expects the access token on stdin. Try \
         piping it, e.g. `printenv CODEX_ACCESS_TOKEN | codex login \
         --with-access-token`.",
        "Reading access token from stdin...",
        "No access token provided via stdin." )

type stdin_secret_outcome =
  | Secret_read of string
  | Secret_refused of string (* stderr line, exit 1 *)

let classify_stdin_secret kind ~is_terminal ~contents =
  let terminal_message, _reading, empty_message =
    stdin_secret_wording kind
  in
  if is_terminal then Secret_refused terminal_message
  else
    let secret = String.trim contents in
    if secret = "" then Secret_refused empty_message
    else Secret_read secret

let read_stdin_secret kind =
  let _terminal, reading_message, _empty = stdin_secret_wording kind in
  if stdin_is_terminal () then
    classify_stdin_secret kind ~is_terminal:true ~contents:""
  else begin
    prerr_endline reading_message;
    let buf = Buffer.create 256 in
    (try
       while true do
         Buffer.add_channel buf stdin 4096
       done
     with End_of_file -> ());
    classify_stdin_secret kind ~is_terminal:false
      ~contents:(Buffer.contents buf)
  end

(* ================================================================ *)
(* 5. Interactive-entry pure gates (run_interactive_tui)            *)
(* ================================================================ *)

(* CRLF/CR -> LF so CLI-provided text cannot leak '\r' into
   the TUI state.  Order matters: CRLF first. *)
let normalize_prompt_newlines prompt =
  let buf = Buffer.create (String.length prompt) in
  let n = String.length prompt in
  let i = ref 0 in
  while !i < n do
    match prompt.[!i] with
    | '\r' ->
        Buffer.add_char buf '\n';
        if !i + 1 < n && prompt.[!i + 1] = '\n' then i := !i + 2
        else incr i
    | c ->
        Buffer.add_char buf c;
        incr i
  done;
  Buffer.contents buf

let is_remote_auth_usage_error message =
  P.starts_with message "`--remote-auth-token-env` requires"

(* Agents-overview terminal gates, in upstream order: stdin
   first, then stdout; both are fatal exit-info, not anyhow. *)
let agents_overview_gate ~stdin_terminal ~stdout_terminal =
  if not stdin_terminal then Some "stdin is not a terminal"
  else if not stdout_terminal then Some "stdout is not a terminal"
  else None

let no_daemon_remote_fatal = "--no-daemon cannot be used with --remote."

(* Interactive-terminal warning flow decisions: without both
   stdin and stderr TTYs the TUI refuses outright; with them
   it warns and asks; declining refuses with the second
   wording. *)
type terminal_warning_decision =
  | Warn_and_ask of string (* WARNING line *)
  | Refuse_no_terminal of string
  | Refuse_declined of string

let terminal_warning_decide ~reason ~stdin_terminal ~stderr_terminal
    ~confirmed =
  if not (stdin_terminal && stderr_terminal) then
    Refuse_no_terminal
      (Printf.sprintf
         "%s. Refusing to start the interactive TUI because no \
          terminal is available for a confirmation prompt \
          (stdin/stderr is not a TTY). Run in a supported terminal \
          or unset TERM."
         reason)
  else if confirmed then
    Warn_and_ask (Printf.sprintf "WARNING: %s." reason)
  else
    Refuse_declined
      (Printf.sprintf
         "Refusing to start the interactive TUI because %s. Run in \
          a supported terminal or unset TERM."
         reason)

(* ================================================================ *)
(* 6. Update-action spawn shape (run_update_action, non-Windows)    *)
(* ================================================================ *)

(* Non-Windows: normalise cmd/args for WSL, run in "/" so
   package managers cannot search parent directories for
   project config/hooks.  Windows resolution is the absolute-
   PATH rule above with a tempdir cwd. *)
let update_spawn_spec ~os ~is_wsl ~command ~args =
  if os = "windows" then
    {
      (spawn_spec command args) with
      sp_cwd = None (* tempdir supplied by caller *);
    }
  else
    {
      (spawn_spec (Platform_arms.normalize_for_wsl ~is_wsl command)
         (List.map (Platform_arms.normalize_for_wsl ~is_wsl) args))
      with
      sp_cwd = Some "/";
    }

let update_failure_message ~command_str status =
  Printf.sprintf "`%s` failed with status %s" command_str
    (exit_status_to_string status)

let daemon_update_failure_message status =
  Printf.sprintf "Daemon update failed with status %s"
    (exit_status_to_string status)

(* ================================================================ *)
(* 7. Goldens (hand-derived wording / pure decisions)               *)
(* ================================================================ *)

let live_goldens () =
  [
    ("status-exited", exit_status_to_string (Exited 3), "exit status: 3");
    ( "status-signalled",
      exit_status_to_string (Signalled 15),
      "signal: 15 (SIGTERM)" );
    ("status-shell-code", string_of_int (exit_status_shell_code (Signalled 9)), "137");
    ("confirm-y", string_of_bool (confirm_answer " Y \n"), "true");
    ("confirm-yes", string_of_bool (confirm_answer "yes"), "true");
    ("confirm-no", string_of_bool (confirm_answer "n"), "false");
    ("confirm-empty", string_of_bool (confirm_answer ""), "false");
    ( "prompt-crlf",
      normalize_prompt_newlines "a\r\nb\rc\n",
      "a\nb\nc\n" );
    ( "secret-terminal-refused",
      (match
         classify_stdin_secret Secret_api_key ~is_terminal:true
           ~contents:"sk-x"
       with
       | Secret_refused msg -> msg
       | Secret_read _ -> "read"),
      "--with-api-key expects the API key on stdin. Try piping it, \
       e.g. `printenv OPENAI_API_KEY | codex login --with-api-key`." );
    ( "secret-trimmed",
      (match
         classify_stdin_secret Secret_access_token ~is_terminal:false
           ~contents:"  tok\n"
       with
       | Secret_read secret -> secret
       | Secret_refused msg -> msg),
      "tok" );
    ( "secret-empty-refused",
      (match
         classify_stdin_secret Secret_access_token ~is_terminal:false
           ~contents:" \n"
       with
       | Secret_refused msg -> msg
       | Secret_read _ -> "read"),
      "No access token provided via stdin." );
    ( "agents-gate-stdin-first",
      Option.value
        (agents_overview_gate ~stdin_terminal:false ~stdout_terminal:false)
        ~default:"none",
      "stdin is not a terminal" );
    ( "remote-auth-usage-error",
      string_of_bool
        (is_remote_auth_usage_error
           "`--remote-auth-token-env` requires --remote"),
      "true" );
    ( "update-failure-wording",
      update_failure_message ~command_str:"npm i -g @openai/codex"
        (Exited 1),
      "`npm i -g @openai/codex` failed with status exit status: 1" );
    ( "absolute-path-empty-refused",
      (match
         resolve_command_on_absolute_path ~command:"npm"
           ~path_env:"relative/bin:."
       with
       | Error msg -> msg
       | Ok path -> path),
      "Could not find an absolute update command `npm` on PATH. \
       Please update manually: https://developers.openai.com/codex/cli/" );
    ( "anyhow-exit-code",
      string_of_int Exec_backend.main_error_exit_code,
      "1" );
  ]

let live_goldens_check () =
  List.map (fun (name, actual, expected) -> (name, actual = expected))
    (live_goldens ())
