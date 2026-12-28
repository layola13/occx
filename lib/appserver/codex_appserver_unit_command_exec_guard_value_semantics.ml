(* Unit-test transcription round 30 (appserver line,
   tui-support eighth round): command/exec guard order
   + error codes and the write/resize pre-lookup
   guards, semantic 1:1 from upstream
   app-server/src/request_processors/
   command_exec_processor.rs (exec_one_off_command_inner:
   empty command -> invalid_request "command must not
   be empty", sandboxPolicy + permissionProfile ->
   invalid_request, size without tty -> invalid_params
   "command/exec size requires tty: true",
   disableOutputCap + outputBytesCap -> invalid_params,
   disableTimeout + timeoutMs -> invalid_params, then
   negative timeoutMs -> invalid_params; only after
   permission-profile / sandbox-policy admission does
   terminal_size_from_protocol reject zero rows/cols
   with invalid_params "command/exec size rows and
   cols must be greater than 0", before the manager
   start duplicate/streaming arms),
   app-server/src/command_exec.rs (write: missing
   deltaBase64 and closeStdin false -> invalid_params
   before base64 decode and session lookup; resize
   converts the size before the lookup; unknown
   processId -> invalid_request no-active wording)
   and app-server/src/error_code.rs (invalid_request
   -32600, invalid_params -32602).

   What the probes found: production validate_command_
   exec collapsed every guard to a bare message the
   caller sent as invalid_request, so size-requires-tty,
   both combination arms and negative timeoutMs carried
   -32600 instead of -32602, and it never converted the
   terminal size on the exec arm at all, so a tty exec
   with rows or cols zero executed where upstream
   rejects -32602 before start (fail-open).  This module
   is the shared decision surface the production exec
   arm now calls, with the zero-dims conversion kept
   after policy admission in upstream order; the
   write/resize pre-lookup order already matched and
   is pinned.  require_local_environment has no
   production state surface (the local environment is
   always configured in-process) and stays registered,
   not faked; managed-requirements / network-proxy /
   build-exec-request arms likewise stay registered.

   Lion four-class: pure semantic = guard order +
   per-arm codes/wording below; mock IO = in-process
   dispatch probes in codex_selftest.ml (rejections
   execute no marker command and register no session,
   zero dims only after policy admission); blocked =
   the 14 native census arms (13 windows / 1 macOS,
   re-audited per arm this round, none
   fake-converted); implementation detail = none
   beyond the pinned wording.  ococ overlap: none (no
   app-server command/exec surface); registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/command_exec_processor.rs";
    "app-server/src/command_exec.rs";
    "app-server/src/error_code.rs";
  ]

let invalid_request_code = -32600
let invalid_params_code = -32602

(* terminal_size_from_protocol: shared by exec (after
   policy admission) and resize (before lookup). *)
let terminal_size ~rows ~cols =
  if rows = 0 || cols = 0 then
    Error
      ( invalid_params_code,
        "command/exec size rows and cols must be greater than 0" )
  else Ok (rows, cols)

(* exec_one_off_command_inner guard order, after strict
   decode and the registered local-environment arm, and
   before policy admission / size conversion. *)
let exec_guard ~command ~has_sandbox_policy ~permission_profile
    ~tty ~size ~disable_output_cap ~output_bytes_cap
    ~disable_timeout ~timeout_ms =
  if command = [] then
    Error (invalid_request_code, "command must not be empty")
  else if has_sandbox_policy && permission_profile <> None then
    Error
      ( invalid_request_code,
        "`permissionProfile` cannot be combined with `sandboxPolicy`" )
  else if size <> None && not tty then
    Error (invalid_params_code, "command/exec size requires tty: true")
  else if disable_output_cap && output_bytes_cap <> None then
    Error
      ( invalid_params_code,
        "command/exec cannot set both outputBytesCap and \
         disableOutputCap" )
  else if disable_timeout && timeout_ms <> None then
    Error
      ( invalid_params_code,
        "command/exec cannot set both timeoutMs and disableTimeout" )
  else
    match timeout_ms with
    | Some timeout when timeout < 0 ->
        Error
          ( invalid_params_code,
            Printf.sprintf
              "command/exec timeoutMs must be non-negative, got %d"
              timeout )
    | _ -> Ok ()

(* write presence guard, before base64 decode and the
   session lookup. *)
let write_guard ~has_delta ~close_stdin =
  if (not has_delta) && not close_stdin then
    Error
      ( invalid_params_code,
        "command/exec/write requires deltaBase64 or closeStdin" )
  else Ok ()
