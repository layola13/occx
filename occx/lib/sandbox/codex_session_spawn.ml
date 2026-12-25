(* Platform session spawn semantics.

   Upstream (openai/codex 52baeae):
   - codex-rs/sandboxing/src/spawn.rs (spawn_process backend
     selection; request types in Codex_sandbox_integrity)
   - codex-rs/linux-sandbox/src/linux_run_main.rs helper session
     (outer bwrap stage -> inner helper seccomp stage ->
     supervisor fork; sequence transcribed in
     Codex_linux_sandbox.run_main / dispatch_arg0, session
     contract recorded here)
   - codex-rs/exec-server/src/local_process.rs (process table,
     start/read/write/signal/terminate semantics, retained output,
     sandbox-denial classification on exit)
   - codex-rs/windows-sandbox-rs/src/unified_exec/mod.rs
     (WindowsSandboxSessionRequest, elevated vs legacy backend
     selection) and sandboxing/src/windows_mxc.rs +
     seatbelt.rs session surface. Platform execution for
     seatbelt/windows/MXC stays P2 (OCCX-057/058); the spawn
     decision surface and wording are transcribed here.

   Reuse: spawn backend selection reuses
   Codex_sandbox_integrity.spawn_backend_of_request; C stub shape
   for pipe/PTY spawn follows ococ lib/spawn_stubs.c /
   pty_stubs.c (see sandbox_stubs.c). ococ has no sandbox session
   code to reuse. *)

module M = Codex_sandbox_manager
module I = Codex_sandbox_integrity

(* ---- spawn.rs backend selection, completed ---- *)

(* On Windows the restricted-token arm builds the session request
   below; off Windows it bails. Every other backend is a plain
   PTY/pipe spawn of the already-wrapped command (seatbelt and
   linux-seccomp wrapping happened in prepare, so their session
   spawn is this same path). tty spawns wrap the terminal-query
   responder around output. *)
type session_spawn_plan =
  | Plan_pty
  | Plan_pipe_stdin_open
  | Plan_pipe_no_stdin
  | Plan_windows_session of windows_session_request

and windows_session_request = {
  (* Permission profile rides as its JSON projection; the typed
     form is protocol-line. *)
  permission_profile_json : string;
  workspace_roots : string list;
  codex_home : string;
  command : string list;
  cwd : string;
  env : (string * string) list;
  windows_sandbox_level : I.windows_sandbox_level;
  proxy_enforced : bool;
  network_proxy_restricting_sid : string option;
  proxy_settings_mode : string;
  timeout_ms : int option;
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  deny_read_paths_override : string list;
  deny_write_paths_override : string list;
  tty : bool;
  stdin_open : bool;
}

let missing_windows_spawn_request_error =
  "missing Windows sandbox spawn request"

let windows_codex_home_error = "windows sandbox: failed to resolve codex_home"
let windows_program_not_utf8_error = "Windows sandbox program path is not UTF-8"

(* spawn_process on a Windows host: command is program :: args,
   timeout is always None from this entry, overrides default to
   empty deny lists / no read-root platform defaults. *)
let windows_session_request_of_spawn (req : I.spawn_request)
    ~permission_profile_json ~workspace_roots ~codex_home =
  match req.windows_sandbox with
  | None -> Error missing_windows_spawn_request_error
  | Some windows ->
      let overrides = windows.filesystem_overrides in
      Ok
        {
          permission_profile_json;
          workspace_roots;
          codex_home;
          command = req.program :: req.args;
          cwd = req.cwd;
          env = req.env;
          windows_sandbox_level = windows.windows_sandbox_level;
          proxy_enforced = windows.proxy_enforced;
          network_proxy_restricting_sid =
            windows.network_proxy_restricting_sid;
          proxy_settings_mode = windows.proxy_settings_mode;
          timeout_ms = None;
          (* Overrides map field-for-field (spawn.rs): Some []
             stays Some [], deny lists and platform-defaults
             are carried, never dropped. *)
          read_roots_override =
            Option.bind overrides (fun o -> o.M.read_roots_override);
          read_roots_include_platform_defaults =
            (match overrides with
             | Some o -> o.M.read_roots_include_platform_defaults
             | None -> false);
          write_roots_override =
            Option.bind overrides (fun o -> o.M.write_roots_override);
          deny_read_paths_override =
            (match overrides with
             | Some o -> o.M.additional_deny_read_paths
             | None -> []);
          deny_write_paths_override =
            (match overrides with
             | Some o -> o.M.additional_deny_write_paths
             | None -> []);
          tty = req.tty;
          stdin_open = req.stdin_open;
        }

(* unified_exec backend selection: Elevated level takes the
   elevated backend; legacy (restricted token) refuses managed
   networking and proxy restricting SIDs, wording verbatim. *)
type windows_session_backend = Windows_elevated | Windows_legacy

let windows_session_backend (req : windows_session_request) =
  match req.windows_sandbox_level with
  | I.Elevated -> Ok Windows_elevated
  | I.Restricted_token | I.Disabled ->
      if req.proxy_enforced then
        Error "managed networking requires the elevated Windows sandbox backend"
      else if req.network_proxy_restricting_sid <> None then
        Error
          "network proxy restricting SID requires the elevated Windows \
           sandbox backend"
      else Ok Windows_legacy

(* ---- seatbelt session surface (P2 OCCX-057) ---- *)

(* macOS session spawn is the plain PTY/pipe path over the
   prepared command: /usr/bin/sandbox-exec (never a PATH lookup)
   with -p profile and -D parameters from
   Codex_seatbelt_windows.create_seatbelt_command_args_with_profile,
   then "--" and the command. Registered platform execution. *)
let seatbelt_executable = "/usr/bin/sandbox-exec"

let seatbelt_session_command ~profile_args ~command =
  seatbelt_executable :: (profile_args @ ("--" :: command))

(* ---- MXC session surface (P2 OCCX-058) ---- *)

(* MXC prepare replaces the command with <codex exe> :: mxc args;
   helper-metadata reporting bits (availability=1, used=2,
   changed=4) are first-report only. Availability probes actual
   PSEC create/close support, not symbol presence. *)
type mxc_report = Mxc_availability | Mxc_used | Mxc_changed

let mxc_report_bit = function
  | Mxc_availability -> 1
  | Mxc_used -> 2
  | Mxc_changed -> 4

let mxc_first_report ~recorded report =
  let bit = mxc_report_bit report in
  (recorded land bit = 0, recorded lor bit)

let mxc_helper_metadata_metric = "codex.windows_mxc.helper_metadata"
let mxc_parents_metric = "codex.windows_mxc.parents"
let mxc_parents_changed_metric = "codex.windows_mxc.parents_changed"
let mxc_available_metric = "codex.windows_mxc.available"

let mxc_helper_metadata_outcome = function
  | Some true -> "same"
  | Some false -> "changed"
  | None -> "unknown"

(* ---- linux-sandbox helper session contract ---- *)

(* One sandboxed session is two helper invocations of the codex
   binary under argv0 codex-linux-sandbox (or the pinned
   /proc/self/fd/<fd> inner-exe form):
   1. outer stage builds the bwrap filesystem view and execs
      bwrap with the inner helper as its command;
   2. inner stage verifies fd mounts, applies seccomp in-process
      (never bwrap --seccomp in the helper order), forks a
      supervisor that forwards HUP/INT/QUIT/TERM to the command
      and re-raises the wait status, then execs the command.
   Full-write profiles skip bwrap: seccomp + direct exec, no
   supervisor. dispatch_arg0 must run before CLI parsing, dotenv
   or threads. The helper binary must be readable/executable
   inside the bwrap view. *)
type linux_helper_stage = Helper_outer | Helper_inner | Helper_full_write

let linux_helper_argv0 = "codex-linux-sandbox"
let linux_supervisor_forwarded_signals = [ "HUP"; "INT"; "QUIT"; "TERM" ]

let linux_helper_stage_of ~full_write ~inner =
  if full_write then Helper_full_write
  else if inner then Helper_inner
  else Helper_outer

let linux_stage_has_supervisor = function
  | Helper_inner -> true
  | Helper_outer | Helper_full_write -> false

let linux_stage_applies_seccomp_in_process = function
  | Helper_inner | Helper_full_write -> true
  | Helper_outer -> false

(* ---- exec-server local_process.rs ---- *)

let retained_output_bytes_per_process = 1024 * 1024
let retained_output_chunks_per_process = 50_000
let notification_channel_capacity = 256
let process_event_channel_capacity = 256
let retained_stdin_write_ids_per_process = 4096
let exited_process_retention_secs = 30.0
let max_network_policy_process_id_bytes = 256

(* SandboxType -> protocol ProcessSandboxType (total mapping). *)
let process_sandbox_type_name = function
  | M.None_type -> "none"
  | M.Macos_seatbelt -> "macos_seatbelt"
  | M.Linux_seccomp -> "linux_seccomp"
  | M.Windows_restricted_token -> "windows_restricted_token"
  | M.Windows_mxc -> "windows_mxc"

(* start_process validation, in upstream order. *)
let validate_start_process ~policy_decision_timeout_ms ~process_id
    ~shell_snapshot ~on_unix =
  if policy_decision_timeout_ms = Some 0 then
    Error
      ( "invalid_params",
        "network policy decision callback timeout must be nonzero" )
  else if
    policy_decision_timeout_ms <> None
    && (process_id = ""
       || String.length process_id > max_network_policy_process_id_bytes)
  then
    Error
      ( "invalid_params",
        Printf.sprintf
          "callback-enabled process ID must be non-empty and at most %d \
           bytes"
          max_network_policy_process_id_bytes )
  else if shell_snapshot && not on_unix then
    Error
      ("invalid_params", "shell snapshots are unsupported on this platform")
  else Ok ()

(* Telemetry tool_call_id filter: correlation only, 1..=256 bytes
   of [A-Za-z0-9_-. :]-free alphabet (underscore, hyphen, dot,
   colon). *)
let telemetry_tool_call_id_accepted id =
  id <> "" && String.length id <= 256
  &&
  let ok = ref true in
  String.iter
    (fun c ->
      let accepted =
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '_' || c = '-' || c = '.' || c = ':'
      in
      if not accepted then ok := false)
    id;
  !ok

(* Spawn failure classification (ProcessStartErrorData). *)
type process_start_error_kind =
  | Spawn_not_found
  | Spawn_permission_denied
  | Spawn_failed

let process_start_error_kind_of_io_kind = function
  | Some "not_found" -> Spawn_not_found
  | Some "permission_denied" -> Spawn_permission_denied
  | _ -> Spawn_failed

let process_already_exists_error process_id =
  Printf.sprintf "process %s already exists" process_id

let process_start_cancelled_error process_id =
  Printf.sprintf "process %s start was cancelled" process_id

let unknown_process_id_error process_id =
  Printf.sprintf "unknown process id %s" process_id

let process_starting_error process_id =
  Printf.sprintf "process id %s is starting" process_id

(* stdin_open for the spawn: tty implies stdin open. *)
let exec_stdin_open ~tty ~pipe_stdin = tty || pipe_stdin

(* Output stream naming: tty collapses stdout/stderr to Pty. *)
type exec_output_stream = Stream_stdout | Stream_stderr | Stream_pty

let exec_output_stream_name = function
  | Stream_stdout -> "stdout"
  | Stream_stderr -> "stderr"
  | Stream_pty -> "pty"

let output_streams_of ~tty =
  if tty then (Stream_pty, Stream_pty) else (Stream_stdout, Stream_stderr)

(* AcceptedStdinWriteIds: bounded FIFO dedup so a reconnect retry
   of process/write is acknowledged without writing twice. *)
type accepted_stdin_write_ids = {
  ids : (string, unit) Hashtbl.t;
  mutable order : string list; (* oldest first *)
}

let accepted_write_ids_create () =
  { ids = Hashtbl.create 16; order = [] }

let accepted_write_ids_contains accepted write_id =
  Hashtbl.mem accepted.ids write_id

let accepted_write_ids_remember accepted write_id =
  if Hashtbl.mem accepted.ids write_id then ()
  else (
    Hashtbl.replace accepted.ids write_id ();
    accepted.order <- accepted.order @ [ write_id ];
    while List.length accepted.order > retained_stdin_write_ids_per_process do
      match accepted.order with
      | evicted :: rest ->
          accepted.order <- rest;
          Hashtbl.remove accepted.ids evicted
      | [] -> ()
    done)

(* process/write status matrix. *)
type write_status =
  | Write_accepted
  | Write_unknown_process
  | Write_starting
  | Write_stdin_closed

let write_status_name = function
  | Write_accepted -> "accepted"
  | Write_unknown_process -> "unknown_process"
  | Write_starting -> "starting"
  | Write_stdin_closed -> "stdin_closed"

let write_id_empty_error = "writeId must not be empty"
let write_stdin_failure_error = "failed to write to process stdin"

let signal_failure_error err =
  Printf.sprintf "failed to signal process: %s" err

let stop_failure_error err = Printf.sprintf "failed to stop process: %s" err

(* Retained-output read (exec_read): chunks with seq > after_seq,
   byte-capped but always at least one chunk; without max_bytes
   next_seq jumps to the process head. *)
type output_chunk = {
  seq : int;
  stream : exec_output_stream;
  bytes : string;
}

let read_retained_output ~chunks ~after_seq ~max_bytes ~next_seq =
  let rec go acc total next = function
    | [] -> (List.rev acc, next)
    | chunk :: rest ->
        if chunk.seq <= after_seq then go acc total next rest
        else
          let len = String.length chunk.bytes in
          (match max_bytes with
           | Some cap when acc <> [] && total + len > cap ->
               (List.rev acc, next)
           | _ ->
               let total = total + len in
               let next = chunk.seq + 1 in
               (match max_bytes with
                | Some cap when total >= cap ->
                    (List.rev (chunk :: acc), next)
                | _ -> go (chunk :: acc) total next rest))
  in
  let selected, seq = go [] 0 next_seq chunks in
  let seq = if max_bytes = None then next_seq else seq in
  (selected, seq)

(* watch_exit: exit code defaults to -1 when the exit channel
   drops; metrics outcome terminated/success/error; a sandboxed
   process waits up to 20ms for output streams to drain before
   publishing exit so denial detection sees the full output;
   sandbox_denied is classified only for nonzero exit under a
   sandbox, from retained stdout/stderr/aggregated output. *)
let exit_code_or_default = function Some code -> code | None -> -1
let exit_output_drain_timeout_ms = 20

let exit_metrics_outcome ~termination_requested ~exit_code =
  if termination_requested then "terminated"
  else if exit_code = 0 then "success"
  else "error"

let should_classify_sandbox_denial ~exit_code ~sandbox =
  exit_code <> 0 && sandbox <> M.None_type

let should_wait_for_output_drain ~sandbox ~open_streams =
  sandbox <> M.None_type && open_streams > 0

(* maybe_emit_closed: closed fires once, only after exit is
   published and both output streams finished. Descendants may
   keep using the network proxy while they hold output open, so
   the proxy handle outlives the leader until close. *)
let should_emit_closed ~closed ~open_streams ~exit_code =
  (not closed) && open_streams = 0 && exit_code <> None

(* Termination: Complete answers immediately; Graceful still needs
   the graceful stop to run (must_use upstream). *)
type termination = Termination_complete | Termination_graceful

(* Process entry states. *)
type process_entry_state = Entry_starting | Entry_running

let exec_exited_method = "process/exited"
let exec_closed_method = "process/closed"
let network_policy_decision_method = "network/policyDecision"
