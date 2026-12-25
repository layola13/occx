(* Exec-server local_process remaining semantics: process table
   state machine, child env, output streaming/retention, exit and
   close publication, termination.

   Upstream (openai/codex 52baeae):
   - codex-rs/exec-server/src/local_process.rs (LocalProcess,
     RunningProcess, start/read/write/signal/terminate, stream_output,
     watch_exit, finish_output_stream, maybe_emit_closed, child_env,
     apply_exec_metadata, shell_environment_policy, prewarm)
   - codex-rs/exec-server/src/protocol.rs (method names, write
     status, sandbox type names; constants in Codex_session_spawn)

   Pure state transitions: host spawn/PTY/RPC effects are decision
   values. Reuse: retention constants, write-id dedup, read rule,
   exit classification from Codex_session_spawn; sandbox type from
   Codex_sandbox_manager. ococ spawn/PTY stub shape follows
   lib/spawn_stubs.c / pty_stubs.c; no ococ exec-server code exists. *)

module M = Codex_sandbox_manager
module S = Codex_session_spawn

(* ---- process table ---- *)

type process_entry =
  | Entry_starting
  | Entry_running of running_process

and running_process = {
  tty : bool;
  pipe_stdin : bool;
  output : S.output_chunk list; (* oldest first *)
  retained_bytes : int;
  next_seq : int;
  exit_code : int option;
  open_streams : int;
  closed : bool;
  termination_requested : bool;
  sandbox : M.sandbox_type;
  sandbox_denied : bool;
  has_network_proxy_handle : bool;
  has_network_policy_shutdown : bool;
}

let running_process_new ~tty ~pipe_stdin ~sandbox ~has_network_proxy_handle
    ~has_network_policy_shutdown =
  { tty;
    pipe_stdin;
    output = [];
    retained_bytes = 0;
    next_seq = 1;
    exit_code = None;
    open_streams = 2;
    closed = false;
    termination_requested = false;
    sandbox;
    sandbox_denied = false;
    has_network_proxy_handle;
    has_network_policy_shutdown }

type process_table = (string * process_entry) list

let table_get table process_id = List.assoc_opt process_id table

let table_put table process_id entry =
  (process_id, entry) :: List.remove_assoc process_id table

let table_remove table process_id = List.remove_assoc process_id table

(* ---- start validation order + wording ---- *)

let policy_timeout_nonzero_error =
  "network policy decision callback timeout must be nonzero"

let callback_process_id_error =
  Printf.sprintf
    "callback-enabled process ID must be non-empty and at most %d bytes"
    S.max_network_policy_process_id_bytes

let shell_snapshot_unsupported_error =
  "shell snapshots are unsupported on this platform"

let transparent_tcp_error =
  "transparent TCP requires an executor-local managed proxy"

let prewarm_managed_network_error =
  "shell snapshot prewarming does not support managed networking"

type rpc_error_kind = Invalid_params | Invalid_request | Internal_error

let rpc_error_kind_name = function
  | Invalid_params -> "invalid_params"
  | Invalid_request -> "invalid_request"
  | Internal_error -> "internal_error"

(* start_process validation: timeout nonzero, callback id bound,
   shell-snapshot platform gate; transparent-TCP gate is in exec()
   before start. Telemetry filters never reject. *)
let validate_start ~policy_decision_timeout_ms ~process_id
    ~has_shell_snapshot ~on_unix =
  if policy_decision_timeout_ms = Some 0 then
    Error (Invalid_params, policy_timeout_nonzero_error)
  else if
    policy_decision_timeout_ms <> None
    && (process_id = ""
       || String.length process_id > S.max_network_policy_process_id_bytes)
  then Error (Invalid_params, callback_process_id_error)
  else if (not on_unix) && has_shell_snapshot then
    Error (Invalid_params, shell_snapshot_unsupported_error)
  else Ok ()

let validate_exec_transparent_tcp ~requests_transparent_tcp
    ~has_executor_local_proxy =
  if requests_transparent_tcp && not has_executor_local_proxy then
    Error (Invalid_params, transparent_tcp_error)
  else Ok ()

(* Telemetry tool-call-id filter: nonempty, <=256 bytes,
   [A-Za-z0-9_-. :] without the space. *)
let telemetry_tool_call_id_accepted id =
  id <> ""
  && String.length id <= 256
  && String.for_all
       (fun c ->
         (c >= 'A' && c <= 'Z')
         || (c >= 'a' && c <= 'z')
         || (c >= '0' && c <= '9')
         || List.mem c [ '_'; '-'; '.'; ':' ])
       id

(* Spawn failure classification from the io error kind in the
   anyhow chain; the Starting entry is removed only if it is still
   the same start token. *)
type process_start_error_data =
  | Spawn_not_found
  | Spawn_permission_denied
  | Spawn_failed

let process_start_error_data_of_io_kind = function
  | Some "NotFound" -> Spawn_not_found
  | Some "PermissionDenied" -> Spawn_permission_denied
  | _ -> Spawn_failed

(* Start race: entry replaced/removed while spawning terminates the
   spawned session, finishes metrics as terminated, and reports
   start-cancelled. *)
type start_commit =
  | Commit_running
  | Commit_cancelled of { terminate_spawned : bool; metrics : string }

let start_commit_decision ~entry_is_same_start =
  if entry_is_same_start then Commit_running
  else Commit_cancelled { terminate_spawned = true; metrics = "terminated" }

let already_exists_error process_id =
  (Invalid_request, Printf.sprintf "process %s already exists" process_id)

let start_cancelled_error process_id =
  ( Invalid_request,
    Printf.sprintf "process %s start was cancelled" process_id )

let unknown_process_error process_id =
  (Invalid_request, Printf.sprintf "unknown process id %s" process_id)

let process_starting_error process_id =
  (Invalid_request, Printf.sprintf "process id %s is starting" process_id)

(* ---- child env ---- *)

let exit_on_stdin_close_env_var = "CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE"
let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"

(* set_tool_call_id_env_var (protocol shell_environment.rs),
   non-Windows arm: remove the exact name, then insert only a
   NUL-free id (empty is allowed).  Mixed-case spellings stay:
   they are different variables on Unix. *)
let set_tool_call_id_env_var env tool_call_id =
  let env = List.remove_assoc codex_tool_call_id_env_var env in
  match tool_call_id with
  | Some id when not (String.contains id '\000') ->
      (codex_tool_call_id_env_var, id) :: env
  | _ -> env

(* apply_exec_metadata: thread id is touched only when metadata
   is present (Some thread sets, None removes the exact name);
   the tool-call id is always rewritten from metadata, so a
   stale CODEX_TOOL_CALL_ID never survives a spawn. *)
let apply_exec_metadata env metadata =
  let env =
    match metadata with
    | None -> env
    | Some (thread_id, _) -> (
        let env = List.remove_assoc codex_thread_id_env_var env in
        match thread_id with
        | Some id -> (codex_thread_id_env_var, id) :: env
        | None -> env)
  in
  set_tool_call_id_env_var env
    (match metadata with Some (_, tool_call_id) -> tool_call_id | None -> None)

(* child_env: env_policy creates the base env then params.env
   extends it; without a policy params.env is the base. The
   exit-on-stdin-close marker (exact name) and non-inheritable
   vars (case-insensitive) are always stripped, then exec
   metadata applies.  Round 64: the previous shape conflated
   absent metadata with a None thread id (deleting a preserved
   CODEX_THREAD_ID) and kept a stale CODEX_TOOL_CALL_ID when
   no tool-call env was supplied -- both against upstream
   child_env_without_metadata_preserves_thread_only_context. *)
let child_env ~policy_env ~params_env ~is_non_inheritable ~metadata =
  let base =
    match policy_env with
    | Some created ->
        List.fold_left
          (fun env (k, v) -> (k, v) :: List.remove_assoc k env)
          created params_env
    | None -> params_env
  in
  let env =
    List.filter
      (fun (name, _) ->
        name <> exit_on_stdin_close_env_var && not (is_non_inheritable name))
      base
  in
  apply_exec_metadata env metadata

(* shell_environment_policy: patterns are case-insensitive,
   use_profile is always false for exec-server. *)
type exec_env_policy = {
  inherit_ : string;
  ignore_default_excludes : bool;
  exclude : string list;
  set : (string * string) list;
  include_only : string list;
}

type shell_environment_policy = {
  policy_inherit : string;
  policy_ignore_default_excludes : bool;
  policy_exclude_case_insensitive : string list;
  policy_set : (string * string) list;
  policy_include_only_case_insensitive : string list;
  use_profile : bool;
}

let shell_environment_policy_of (policy : exec_env_policy) =
  { policy_inherit = policy.inherit_;
    policy_ignore_default_excludes = policy.ignore_default_excludes;
    policy_exclude_case_insensitive = policy.exclude;
    policy_set = policy.set;
    policy_include_only_case_insensitive = policy.include_only;
    use_profile = false }

(* ---- read / write / signal / terminate ---- *)

type read_response = {
  chunks : S.output_chunk list;
  next_seq : int;
  exited : bool;
  exit_code : int option;
  closed : bool;
  sandbox_denied : bool;
}

(* exec_read defaults: after_seq 0, max_bytes unbounded, wait 0.
   Return immediately when chunks exist, closed, a terminal event
   is newer than after_seq, or the deadline passed. *)
let read_should_return ~has_chunks ~closed ~exited ~after_seq ~next_seq
    ~deadline_passed =
  has_chunks || closed
  || (exited && after_seq < next_seq - 1)
  || deadline_passed

let read_response_of (process : running_process) ~after_seq ~max_bytes =
  let chunks, next_seq =
    S.read_retained_output ~chunks:process.output ~after_seq ~max_bytes
      ~next_seq:process.next_seq
  in
  { chunks;
    next_seq;
    exited = process.exit_code <> None;
    exit_code = process.exit_code;
    closed = process.closed;
    sandbox_denied = process.sandbox_denied }

type write_status = S.write_status

(* exec_write order: empty writeId rejects; unknown/starting/
   stdin-closed are statuses, not errors; duplicate accepted id is
   Accepted without writing; reserve failure is internal; the id
   is recorded synchronously after send. *)
type write_decision =
  | Write_reject_empty_id
  | Write_status of write_status
  | Write_duplicate_accepted
  | Write_send_then_remember

let write_decision ~write_id ~entry ~already_accepted =
  if write_id = "" then Write_reject_empty_id
  else
    match entry with
    | None -> Write_status S.Write_unknown_process
    | Some Entry_starting -> Write_status S.Write_starting
    | Some (Entry_running process) ->
        if (not process.tty) && not process.pipe_stdin then
          Write_status S.Write_stdin_closed
        else if already_accepted then Write_duplicate_accepted
        else Write_send_then_remember

let write_stdin_failure_error = "failed to write to process stdin"
let write_id_empty_error = "writeId must not be empty"

(* Local write ids: local-<n> from an AtomicU64 starting at 1. *)
let local_write_id n = Printf.sprintf "local-%d" n
let next_local_stdin_write_id_start = 1

(* signal: only Interrupt exists; exited/starting/unknown are
   silent Ok; running signal failure is internal. *)
type process_signal = Signal_interrupt

let signal_decision ~entry =
  match entry with
  | Some (Entry_running process) when process.exit_code = None ->
      `Signal process
  | _ -> `Noop_ok

let signal_failure_error err =
  Printf.sprintf "failed to signal process: %s" err

(* begin_termination: cancels network-policy shutdown first;
   exited = Complete(false); graceful = Graceful(session);
   running = terminate + Complete(true); starting entry removed +
   Complete(true); unknown = Complete(false). *)
type termination_decision =
  | Termination_complete of { running : bool }
  | Termination_graceful

let termination_decision ~entry ~graceful =
  match entry with
  | Some (Entry_running process) ->
      if process.exit_code <> None then
        Termination_complete { running = false }
      else if graceful then Termination_graceful
      else Termination_complete { running = true }
  | Some Entry_starting -> Termination_complete { running = true }
  | None -> Termination_complete { running = false }

let stop_failure_error err = Printf.sprintf "failed to stop process: %s" err

(* ---- output streaming / retention ---- *)

let output_delta_method = "process/outputDelta"
let exited_method = S.exec_exited_method
let closed_method = S.exec_closed_method
let network_policy_decision_method = S.network_policy_decision_method

(* stream_output: seq assigned under lock, retained bytes/chunks
   evict oldest first, wake + event + delta notification per chunk;
   a missing/starting entry ends the stream. *)
let append_output (process : running_process) ~stream ~bytes =
  let seq = process.next_seq in
  let chunk : S.output_chunk = { S.seq; S.stream; S.bytes } in
  let output = process.output @ [ chunk ] in
  let retained = process.retained_bytes + String.length bytes in
  let rec evict output retained =
    if
      retained > S.retained_output_bytes_per_process
      || List.length output > S.retained_output_chunks_per_process
    then
      match output with
      | [] -> (output, retained)
      | oldest :: rest ->
          evict rest (retained - String.length oldest.S.bytes)
    else (output, retained)
  in
  let output, retained_bytes = evict output retained in
  ( { process with
      output;
      retained_bytes;
      next_seq = seq + 1 },
    chunk )

let output_streams_of ~tty =
  if tty then (S.Stream_pty, S.Stream_pty)
  else (S.Stream_stdout, S.Stream_stderr)

(* ---- exit / close publication ---- *)

(* watch_exit: exit code defaults -1; metrics finish
   terminated/success/error; sandboxed processes wait up to 20ms
   for output drain, then graceful-termination wait, before the
   exit code publishes; denial classification only for nonzero
   sandboxed exits over retained output. *)
let exit_metrics_outcome ~termination_requested ~exit_code =
  if termination_requested then "terminated"
  else if exit_code = 0 then "success"
  else "error"

let exit_output_drain_timeout_ms = 20

let should_wait_for_output_drain (process : running_process) =
  process.sandbox <> M.None_type && process.open_streams > 0

let should_classify_sandbox_denial ~exit_code (process : running_process) =
  exit_code <> 0 && process.sandbox <> M.None_type

(* finish_output_stream: decrement, notify drain waiters when the
   last sandboxed stream closes. *)
let finish_output_stream (process : running_process) =
  if process.open_streams > 0 then
    let open_streams = process.open_streams - 1 in
    ( { process with open_streams },
      open_streams = 0 && process.sandbox <> M.None_type )
  else (process, false)

(* maybe_emit_closed: once only, when streams are closed and exit
   published; cancels policy shutdown, takes the proxy handle
   (shutdown failure is a warning), schedules retention cleanup. *)
let should_emit_closed (process : running_process) =
  (not process.closed)
  && process.open_streams = 0
  && process.exit_code <> None

let proxy_shutdown_warning err =
  Printf.sprintf "failed to shut down executor network proxy: %s" err

let recovery_retention_expired_reason = "closed_output_timer"

(* Retention cleanup removes the entry only if it is still the
   same closed process (output_notify identity upstream). *)
let retention_cleanup_removes ~entry_closed ~same_identity =
  entry_closed && same_identity

(* ---- shutdown / prewarm ---- *)

(* shutdown: terminate running sessions, finish metrics terminated,
   clear the table. *)
let shutdown_metrics_outcome = "terminated"

(* prewarm_shell_snapshot: managed networking refuses; empty argv
   without sandbox validates cwd/scope only. *)
type prewarm_decision =
  | Prewarm_refuse_managed_network
  | Prewarm_validate_only
  | Prewarm_prepare

let prewarm_decision ~enforce_managed_network ~has_managed_network
    ~has_network_proxy ~has_sandbox ~argv_empty =
  if enforce_managed_network || has_managed_network || has_network_proxy then
    Prewarm_refuse_managed_network
  else if (not has_sandbox) && argv_empty then Prewarm_validate_only
  else Prewarm_prepare

(* Network policy audit protocol mapping. *)
type network_protocol =
  | Proto_http
  | Proto_https_connect
  | Proto_socks5_tcp
  | Proto_socks5_udp

let network_protocol_name = function
  | Proto_http -> "http"
  | Proto_https_connect -> "httpsConnect"
  | Proto_socks5_tcp -> "socks5Tcp"
  | Proto_socks5_udp -> "socks5Udp"

(* map_handler_error preserves code + message. *)
let map_handler_error ~code ~message = (code, message)
