(* Unit-test transcription round 29 (appserver line,
   tui-support seventh round): process/spawn guard order
   + error codes and the writeStdin/resizePty pre-lookup
   guards, semantic 1:1 from upstream
   app-server/src/request_processors/
   process_exec_processor.rs (process_spawn:
   require_local_environment, then command.is_empty ->
   invalid_request "command must not be empty",
   process_handle.is_empty -> invalid_request
   "processHandle must not be empty", size without tty
   -> invalid_params "process/spawn size requires
   tty: true", negative timeoutMs -> invalid_params
   "process/spawn timeoutMs must be non-negative, got
   {n}", then terminal_size_from_protocol rows/cols
   zero -> invalid_params "process size rows and cols
   must be greater than 0"; only then does start()
   reject a duplicate active handle with
   invalid_request and release the handle on spawn
   failure with internal_error.  write_stdin: missing
   deltaBase64 and closeStdin false -> invalid_params
   before the base64 decode and the session lookup;
   resize_pty converts the size before the lookup;
   kill/write/resize on an unknown (including empty)
   handle -> invalid_request no-active wording) and
   app-server/src/error_code.rs (invalid_request
   -32600, invalid_params -32602, internal -32603).

   What the probes found: production validate_process_
   spawn collapsed every guard to a bare message the
   caller sent as invalid_request, so size-requires-tty
   and negative timeoutMs carried -32600 instead of
   -32602, and it never converted the terminal size at
   all, so a tty spawn with rows or cols zero was
   accepted and registered where upstream rejects
   -32602 before registration (fail-open).  This module
   is the shared decision surface the production spawn
   arm now calls; duplicate-handle registration, spawn
   failure handle release and the write/resize
   pre-lookup order already matched and are pinned.
   require_local_environment has no production state
   surface (the local environment is always configured
   in-process) and stays registered, not faked; the
   timeout/output-cap runtime arms likewise stay
   registered.

   Lion four-class: pure semantic = guard order +
   per-arm codes/wording below; mock IO = in-process
   dispatch probes in codex_selftest.ml (rejections
   register no handle, duplicate only after every
   guard, spawn failure releases the handle for
   retry); blocked = the 14 native census arms (13
   windows / 1 macOS, re-audited per arm this round,
   none fake-converted); implementation detail = none
   beyond the pinned wording.  ococ overlap: none (no
   app-server process surface); registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/process_exec_processor.rs";
    "app-server-protocol/src/protocol/v2/process.rs";
    "app-server/src/error_code.rs";
  ]

let invalid_request_code = -32600
let invalid_params_code = -32602
let internal_error_code = -32603

(* terminal_size_from_protocol: shared by spawn (after
   the timeout sign) and resizePty (before lookup). *)
let terminal_size ~rows ~cols =
  if rows = 0 || cols = 0 then
    Error
      ( invalid_params_code,
        "process size rows and cols must be greater than 0" )
  else Ok (rows, cols)

(* process_spawn guard order, after strict decode and
   the registered local-environment arm. *)
let spawn_guard ~command ~process_handle ~tty ~size ~timeout_ms =
  if command = [] then
    Error (invalid_request_code, "command must not be empty")
  else if process_handle = "" then
    Error (invalid_request_code, "processHandle must not be empty")
  else if size <> None && not tty then
    Error (invalid_params_code, "process/spawn size requires tty: true")
  else
    match timeout_ms with
    | Some (Some timeout) when timeout < 0 ->
        Error
          ( invalid_params_code,
            Printf.sprintf
              "process/spawn timeoutMs must be non-negative, got %d"
              timeout )
    | _ -> (
        match size with
        | None -> Ok ()
        | Some (rows, cols) -> (
            match terminal_size ~rows ~cols with
            | Ok _ -> Ok ()
            | Error _ as error -> error))

(* write_stdin presence guard, before base64 decode and
   the session lookup. *)
let write_stdin_guard ~has_delta ~close_stdin =
  if (not has_delta) && not close_stdin then
    Error
      ( invalid_params_code,
        "process/writeStdin requires deltaBase64 or closeStdin" )
  else Ok ()
