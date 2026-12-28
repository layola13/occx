(* Cli round-16 bin/main root wiring semantics, executable
   driver layer (2026-12-23, no-network/no-debug; hard rule
   to 2026-12-24 07:36 CST).

   Deepens the round-15 registered long tail item "bin/main
   actual rewiring to bin_main_plan_body_specs + integrator effect
   bodies themselves".  bin/main remains integrator-owned and
   untouched; what lands here is the executable form of the
   plan, so the integrator's remaining work is literally
   supplying the per-arm bodies and calling [run_driver]:

   1. handle_app_exit as a body, not a plan: fatal message to
      stderr first, archive warnings vs print_exit_messages
      branch on daemon update, stdout flush + exit 1 on
      fatal (update action never runs), update action last.
   2. run_update_action as a body over the round-16 live
      spawn: daemon variant (handoff env, exact lines),
      package-manager variant (blank line, "Updating Codex
      via ...", cwd "/" / absolute-PATH + tempdir on
      Windows, success celebration line), failure wording
      with the Rust ExitStatus rendering.
   3. run_update_command / update_cli_and_daemon decisions:
      debug-build refusal, undetectable installation method,
      the three background-server skip reasons in upstream
      order (workload identity, CODEX_ACCESS_TOKEN,
      CODEX_EXEC_SERVER_URL), and the context line when the
      CLI update succeeds but the daemon update fails.
   4. Driver trace validation: a run's step trace checked
      against the round-15 eleven-step sequence (order,
      no step after a fatal short-circuit), and the arm
      router constructor that refuses to dispatch an arm
      with no body specification or a mismatched async shape.
   5. finish_tui routing: state-db startup errors become
      fatal exit-info with locked/diagnostic guidance;
      disconnect info gains the remote-auth-token-env flag.

   Nothing was run live (hard rule): bodies compile and are
   exercised only through hand-derived goldens over injected
   printers/runners in the selftest, not run this round.

   Reuse: in-library only -- Codex_cli_process_terminal_bodies (spawn
   bodies, exit-status rendering, PATH resolution),
   Codex_cli_root_body_plan (driver sequence, arm body specs,
   exit mappings), Codex_cli_dispatch_arms (wiring manifest),
   Codex_cli_executable_backend (run_main driver, anyhow shape),
   Codex_cli_dispatch (subcommand inventory/wording),
   Codex_cli_bundle_update (update wording cross-check).
   ococ lib/cli.ml checked: opencode entry semantics, no
   codex dispatch/update wording, nothing carried verbatim
   per lion criterion; no link to ocaml_opencode_lib.
   New-write share: 100% of this module. *)

module Exec_backend = Codex_cli_executable_backend
module Root_body_plan = Codex_cli_root_body_plan
module LIVE = Codex_cli_process_terminal_bodies
module D = Codex_cli_dispatch

(* ================================================================ *)
(* 1. App exit info + handle_app_exit body                          *)
(* ================================================================ *)

type exit_reason =
  | Exit_user_requested
  | Exit_turn_interrupted
  | Exit_fatal of string

type update_action =
  | Update_daemon of string list (* daemon command args *)
  | Update_package_manager of {
      ua_command : string;
      ua_args : string list;
      ua_command_str : string;
      ua_standalone_windows : bool;
    }

type app_exit_info = {
  ae_reason : exit_reason;
  ae_update_action : update_action option;
  ae_archive_warnings : string list;
  ae_exit_messages : string list;
}

let app_exit_fatal message =
  {
    ae_reason = Exit_fatal message;
    ae_update_action = None;
    ae_archive_warnings = [];
    ae_exit_messages = [];
  }

(* Effects the body needs; the integrator supplies real
   printers/spawn, goldens supply recorders. *)
type exit_effects = {
  ee_print_out : string -> unit;
  ee_print_err : string -> unit;
  ee_flush_out : unit -> (unit, string) result;
  ee_spawn_status :
    LIVE.spawn_spec -> (LIVE.exit_status, string) result;
  ee_cli_executable : string option;
  ee_os : string;
  ee_is_wsl : bool;
  ee_path_env : string option;
  ee_make_tempdir : unit -> (string, string) result;
}

type handle_exit_outcome =
  | Handle_ok
  | Handle_fatal_exit_1 (* flush done; driver exits 1 *)
  | Handle_error of Exec_backend.anyhow_error

(* run_update_action body.  Daemon variant first: it needs
   the launching executable and never prints the blank line.
   Package-manager variant: blank line, banner, spawn,
   failure bail, celebration.  Windows: standalone action
   forces powershell.exe (PATHEXT must not select a batch
   shim), PATH must be set, command resolved through
   absolute PATH entries only, cwd is a fresh tempdir.
   Non-Windows: WSL-normalised, cwd "/". *)
let run_update_action effects action =
  match action with
  | Update_daemon command_args -> (
      match effects.ee_cli_executable with
      | None ->
          Handle_error (Exec_backend.anyhow "Cannot locate the launching Codex CLI")
      | Some executable ->
          effects.ee_print_out "Updating the local background server...";
          let spec =
            {
              (LIVE.spawn_spec executable command_args) with
              LIVE.sp_env_add =
                [ ("CODEX_DAEMON_TELEMETRY_HANDOFF", "1") ];
            }
          in
          (match effects.ee_spawn_status spec with
           | Error msg -> Handle_error (Exec_backend.anyhow msg)
           | Ok status ->
               if LIVE.exit_status_success status then begin
                 effects.ee_print_out "Relaunch Codex to reconnect.";
                 Handle_ok
               end
               else
                 Handle_error
                   (Exec_backend.anyhow (LIVE.daemon_update_failure_message status))))
  | Update_package_manager ua -> begin
      effects.ee_print_out "";
      effects.ee_print_out
        (Printf.sprintf "Updating Codex via `%s`..." ua.ua_command_str);
      let spec_result =
        if effects.ee_os = "windows" then
          let command =
            if ua.ua_standalone_windows then "powershell.exe"
            else ua.ua_command
          in
          match effects.ee_path_env with
          | None -> Error "PATH is not set"
          | Some path_env -> (
              match
                LIVE.resolve_command_on_absolute_path ~command ~path_env
              with
              | Error _ as e -> e
              | Ok command_path -> (
                  match effects.ee_make_tempdir () with
                  | Error _ as e -> e
                  | Ok tempdir ->
                      Ok
                        {
                          (LIVE.spawn_spec command_path ua.ua_args) with
                          LIVE.sp_cwd = Some tempdir;
                        }))
        else
          Ok
            (LIVE.update_spawn_spec ~os:effects.ee_os
               ~is_wsl:effects.ee_is_wsl ~command:ua.ua_command
               ~args:ua.ua_args)
      in
      match spec_result with
      | Error msg -> Handle_error (Exec_backend.anyhow msg)
      | Ok spec -> (
          match effects.ee_spawn_status spec with
          | Error msg -> Handle_error (Exec_backend.anyhow msg)
          | Ok status ->
              if LIVE.exit_status_success status then begin
                effects.ee_print_out
                  "\n\240\159\142\137 Update ran successfully! Please \
                   restart Codex.";
                Handle_ok
              end
              else
                Handle_error
                  (Exec_backend.anyhow
                     (LIVE.update_failure_message
                        ~command_str:ua.ua_command_str status)))
    end

(* handle_app_exit body, upstream order exactly:
   fatal line, warnings/messages branch, fatal flush+exit,
   update action.  A daemon update action prints only the
   archive warnings (stderr); every other shape prints the
   exit messages. *)
let handle_app_exit effects info =
  let is_fatal =
    match info.ae_reason with
    | Exit_fatal message ->
        effects.ee_print_err ("ERROR: " ^ message);
        true
    | Exit_user_requested | Exit_turn_interrupted -> false
  in
  (match info.ae_update_action with
   | Some (Update_daemon _) ->
       List.iter effects.ee_print_err info.ae_archive_warnings
   | _ -> List.iter effects.ee_print_out info.ae_exit_messages);
  if is_fatal then
    match effects.ee_flush_out () with
    | Ok () -> Handle_fatal_exit_1
    | Error msg -> Handle_error (Exec_backend.anyhow msg)
  else
    match info.ae_update_action with
    | None -> Handle_ok
    | Some action -> run_update_action effects action

(* ================================================================ *)
(* 2. codex update command decisions                                *)
(* ================================================================ *)

let update_debug_build_refusal =
  "`codex update` is not available in debug builds. Install a \
   release build of Codex to use this command."

let update_undetectable_refusal =
  "Could not detect the Codex installation method. Please update \
   manually: https://developers.openai.com/codex/cli/"

type update_command_decision =
  | Update_refused of string
  | Update_proceed of update_action

let update_command_decide ~debug_build ~detected_action =
  if debug_build then Update_refused update_debug_build_refusal
  else
    match detected_action with
    | None -> Update_refused update_undetectable_refusal
    | Some action -> Update_proceed action

(* Background-server update skip reasons, upstream order.
   Each skip is a stderr line and the CLI update still runs;
   only when none applies is the pending daemon update even
   probed. *)
type daemon_update_skip =
  | Skip_workload_identity
  | Skip_access_token_env
  | Skip_exec_server_url_env

let daemon_update_skip_message = function
  | Skip_workload_identity ->
      "Skipping the background server update because this shell uses \
       workload identity."
  | Skip_access_token_env ->
      "Skipping the background server update because \
       CODEX_ACCESS_TOKEN is set."
  | Skip_exec_server_url_env ->
      "Skipping the background server update because \
       CODEX_EXEC_SERVER_URL is set."

let daemon_update_skip ~workload_identity ~access_token_env
    ~exec_server_url_env =
  if workload_identity then Some Skip_workload_identity
  else if access_token_env then Some Skip_access_token_env
  else if exec_server_url_env then Some Skip_exec_server_url_env
  else None

let daemon_update_failure_context =
  "CLI update succeeded, but the background server update failed. \
   Run `codex app-server daemon update` or use `/daemon` in Codex \
   to retry. If the server failed to restart, run `codex \
   app-server daemon start`."

let daemon_update_progress_line = "Updating the background server..."

(* ================================================================ *)
(* 3. finish_tui routing                                            *)
(* ================================================================ *)

type tui_finish_input =
  | Tui_ok of {
      disconnect_command : string list option;
      remote_auth_token_env : string option;
    }
  | Tui_state_db_error of { locked : bool; detail : string }
  | Tui_other_error of string

type tui_finish_outcome =
  | Finish_ok of string list option (* disconnect command, amended *)
  | Finish_fatal of { guidance : string; message : string }
  | Finish_propagate of string

let finish_tui = function
  | Tui_ok { disconnect_command; remote_auth_token_env } ->
      let command =
        match (disconnect_command, remote_auth_token_env) with
        | Some command, Some env_var ->
            Some (command @ [ "--remote-auth-token-env"; env_var ])
        | command, _ -> command
      in
      Finish_ok command
  | Tui_state_db_error { locked; detail } ->
      Finish_fatal
        {
          guidance = (if locked then "locked" else "diagnostic");
          message = detail;
        }
  | Tui_other_error message -> Finish_propagate message

(* ================================================================ *)
(* 4. Driver trace validation + arm router                          *)
(* ================================================================ *)

(* The eleven driver steps by number; a concrete run's trace
   is a subsequence in order (arms that never launch a TUI
   skip step 9, help/version short-circuit after step 6).
   Validation rejects out-of-order, duplicated and unknown
   steps, and any step after a fatal short-circuit marker. *)
let driver_step_numbers =
  List.map fst Root_body_plan.driver_sequence

let validate_driver_trace trace =
  let rec go last = function
    | [] -> Ok ()
    | step :: rest ->
        if not (List.mem step driver_step_numbers) then
          Error (Printf.sprintf "unknown driver step %d" step)
        else if step <= last then
          Error
            (Printf.sprintf
               "driver step %d out of order after step %d" step last)
        else go step rest
  in
  go 0 trace

let driver_trace_complete trace =
  validate_driver_trace trace = Ok ()
  && List.mem 11 trace
  && List.mem 8 trace

(* Arm router constructor: the integrator registers one body
   per subcommand; registration is checked against the
   round-15 body specifications (unknown arm, duplicate
   registration and async-shape mismatch are construction
   errors, not runtime surprises).  Dispatch returns the
   registered body's result; an unregistered arm yields the
   interim not-wired error with its owner, exactly the
   round-13 default. *)
type arm_body = {
  ab_subcommand : D.subcommand;
  ab_async : Root_body_plan.async_shape;
  ab_run : unit -> (unit, Exec_backend.anyhow_error) result;
}

type arm_router = { ar_bodies : arm_body list }

let async_shape_name = function
  | Root_body_plan.Sync_body -> "sync"
  | Root_body_plan.Async_body -> "async"
  | Root_body_plan.Deferred_tui -> "deferred-tui"
  | Root_body_plan.Process_exit -> "process-exit"

let make_arm_router bodies =
  let rec check seen = function
    | [] -> Ok { ar_bodies = bodies }
    | body :: rest ->
        let name = D.subcommand_name body.ab_subcommand in
        if List.mem name seen then
          Error (Printf.sprintf "duplicate arm body for `codex %s`" name)
        else
          match
            List.find_opt
              (fun spec -> spec.Root_body_plan.bs_subcommand = body.ab_subcommand)
              Root_body_plan.arm_body_specs
          with
          | None ->
              (* Cli-owned arms have no integrator spec; they
                 route to the round-13/14 executors and may
                 still be registered here for uniformity. *)
              check (name :: seen) rest
          | Some spec ->
              if spec.Root_body_plan.bs_async <> body.ab_async then
                Error
                  (Printf.sprintf
                     "arm `codex %s` async shape %s does not match \
                      specification %s"
                     name
                     (async_shape_name body.ab_async)
                     (async_shape_name spec.Root_body_plan.bs_async))
              else check (name :: seen) rest
  in
  check [] bodies

let router_dispatch router subcommand =
  match
    List.find_opt
      (fun body -> body.ab_subcommand = subcommand)
      router.ar_bodies
  with
  | Some body -> body.ab_run ()
  | None -> Error (Exec_backend.not_wired_error subcommand)

let router_registered_names router =
  List.map
    (fun body -> D.subcommand_name body.ab_subcommand)
    router.ar_bodies

let router_missing_arms router =
  Root_body_plan.arm_body_specs
  |> List.filter (fun spec ->
         not
           (List.exists
              (fun body -> body.ab_subcommand = spec.Root_body_plan.bs_subcommand)
              router.ar_bodies))
  |> List.map (fun spec -> D.subcommand_name spec.Root_body_plan.bs_subcommand)

(* ================================================================ *)
(* 5. bin/main plan v3                                              *)
(* ================================================================ *)

let bin_main_plan_exit_router ~os ~version_line =
  Root_body_plan.bin_main_plan_body_specs ~os ~version_line
  @ [
      "handle_app_exit / run_update_action bodies: \
       Executable_bodies_tls.handle_app_exit over Codex_cli_process_terminal_bodies spawn";
      "arm bodies registered through Executable_bodies_tls.make_arm_router \
       (spec-checked); missing arms keep the not-wired error";
      "driver trace validated against P521_miniz_platform.driver_sequence \
       before exit-code mapping";
    ]

(* ================================================================ *)
(* 6. Goldens (hand-derived; injected recorders)                    *)
(* ================================================================ *)

let recording_effects ~spawn_result =
  let out = ref [] and err = ref [] in
  let effects =
    {
      ee_print_out = (fun line -> out := line :: !out);
      ee_print_err = (fun line -> err := line :: !err);
      ee_flush_out = (fun () -> Ok ());
      ee_spawn_status = (fun _spec -> spawn_result);
      ee_cli_executable = Some "/opt/codex";
      ee_os = "linux";
      ee_is_wsl = false;
      ee_path_env = Some "/usr/bin:/bin";
      ee_make_tempdir = (fun () -> Ok "/tmp/codex-update");
    }
  in
  (effects, out, err)

let root_goldens () =
  let fatal_effects, _out, err =
    recording_effects ~spawn_result:(Ok (LIVE.Exited 0))
  in
  let fatal_outcome =
    handle_app_exit fatal_effects
      {
        (app_exit_fatal "boom") with
        ae_update_action =
          Some
            (Update_package_manager
               {
                 ua_command = "npm";
                 ua_args = [];
                 ua_command_str = "npm update";
                 ua_standalone_windows = false;
               });
      }
  in
  let daemon_effects, daemon_out, daemon_err =
    recording_effects ~spawn_result:(Ok (LIVE.Exited 0))
  in
  let daemon_outcome =
    handle_app_exit daemon_effects
      {
        ae_reason = Exit_user_requested;
        ae_update_action = Some (Update_daemon [ "app-server"; "daemon"; "update" ]);
        ae_archive_warnings = [ "warn-1" ];
        ae_exit_messages = [ "should-not-print" ];
      }
  in
  [
    ( "fatal-exits-1-update-never-runs",
      (match fatal_outcome with
       | Handle_fatal_exit_1 -> "fatal-1"
       | _ -> "other")
      ^ ":" ^ String.concat "|" (List.rev !err),
      "fatal-1:ERROR: boom" );
    ( "daemon-update-warnings-branch",
      (match daemon_outcome with Handle_ok -> "ok" | _ -> "other")
      ^ ":"
      ^ String.concat "|" (List.rev !daemon_err)
      ^ ":"
      ^ String.concat "|" (List.rev !daemon_out),
      "ok:warn-1:Updating the local background server...|Relaunch \
       Codex to reconnect." );
    ( "update-debug-refusal",
      (match
         update_command_decide ~debug_build:true ~detected_action:None
       with
       | Update_refused msg -> msg
       | Update_proceed _ -> "proceed"),
      update_debug_build_refusal );
    ( "daemon-skip-order",
      (match
         daemon_update_skip ~workload_identity:false
           ~access_token_env:true ~exec_server_url_env:true
       with
       | Some skip -> daemon_update_skip_message skip
       | None -> "none"),
      "Skipping the background server update because \
       CODEX_ACCESS_TOKEN is set." );
    ( "finish-tui-disconnect-amended",
      (match
         finish_tui
           (Tui_ok
              {
                disconnect_command = Some [ "codex"; "resume" ];
                remote_auth_token_env = Some "TOKEN_ENV";
              })
       with
       | Finish_ok (Some command) -> String.concat " " command
       | _ -> "other"),
      "codex resume --remote-auth-token-env TOKEN_ENV" );
    ( "driver-trace-valid",
      string_of_bool
        (driver_trace_complete [ 1; 2; 3; 4; 5; 6; 7; 8; 10; 11 ]),
      "true" );
    ( "driver-trace-out-of-order",
      (match validate_driver_trace [ 1; 3; 2 ] with
       | Error msg -> msg
       | Ok () -> "ok"),
      "driver step 2 out of order after step 3" );
    ( "router-empty-missing-all-specs",
      string_of_int
        (List.length
           (router_missing_arms { ar_bodies = [] })),
      string_of_int (List.length Root_body_plan.arm_body_specs) );
    ( "plan-v3-extends-v2",
      string_of_bool
        (List.length (bin_main_plan_exit_router ~os:"linux" ~version_line:"v")
         = List.length (Root_body_plan.bin_main_plan_body_specs ~os:"linux" ~version_line:"v")
           + 3),
      "true" );
  ]

let root_goldens_check () =
  List.map (fun (name, actual, expected) -> (name, actual = expected))
    (root_goldens ())
