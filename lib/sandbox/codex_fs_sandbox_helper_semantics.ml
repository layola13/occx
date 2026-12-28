(* Completeness deepening round 21 (sandbox): exec-server
   filesystem-sandbox helper bodies (2026-12-25).

   Census at 9101c75e vs upstream 52baeae: remaining plan-only 0
   (round 4); the same sweep found exec-server/src/fs_sandbox.rs
   (977 lines, the FileSystemSandboxRunner that runs each fs
   helper request inside the platform sandbox) with 10 bodies
   absent by name across all of occx.  This module transcribes
   all 17 bodies semantic 1:1 under upstream names: new, run,
   prepare_command, sandbox_command, can_drop_writable_binds,
   helper_env, helper_env_from_vars, helper_env_key_is_allowed,
   bazel_bwrap_env_key_is_allowed, run_command,
   read_helper_response, drain_helper_stderr,
   reap_helper_after_response, wait_for_helper_output,
   spawn_command, io_error, json_error.

   cfg arms (linux writable-bind drop + TMPDIR freeze, macOS
   CoreFoundation env key + descriptor policy, windows helper
   protocol, debug-assertions Bazel allowlist) execute via
   parameters; host effects (SandboxManager::transform,
   integrity checks, helper pool cache, request/response serde,
   temporary-directory discovery, canonicalize, child spawn /
   stdio / wait / kill, FIONREAD-free stderr drain) enter as
   injected inputs at the upstream call boundary; validation
   order, wording, env filtering, cwd rooting, TMPDIR
   freeze/restore, read-only downgrade and the helper
   request/response/reap sequencing execute for real.  macOS
   and Windows arms remain unverified on this Linux host
   (platform_verified = false).  Approximations registered:
   PermissionProfile / PathUri / SandboxExecRequest are
   projections (entries, cwd abs-path result, command/env);
   HashMap env is an assoc list with last-write-wins in place
   (upstream iteration order is unspecified); OsString lossy
   conversion is identity; the stderr drain task is a thunk
   forced by the reap join (upstream spawns it); ExitStatus
   Display is supplied as a string; serde error text is
   injected.  ococ overlap registered only: no ococ fs-helper
   sandbox runner; non-inheritable env table transcribed from
   protocol/src/shell_environment.rs. *)

let platform_verified = false
let deepened_count = 17

let codex_fs_helper_arg1 = "--codex-run-as-fs-helper"
let fs_helper_env_allowlist = [ "PATH"; "TMPDIR"; "TMP"; "TEMP" ]
let fs_helper_exit_timeout_ms = 2000
let max_fs_helper_stderr_bytes = 4096

let fs_helper_bazel_bwrap_env_allowlist =
  [ "CARGO_BIN_EXE_bwrap";
    "RUNFILES_DIR";
    "RUNFILES_MANIFEST_FILE";
    "RUNFILES_MANIFEST_ONLY";
    "TEST_SRCDIR";
    "TEST_WORKSPACE" ]

(* ---- RPC errors (exec-server rpc.rs) ---- *)

type jsonrpc_error = {
  error_code : int;
  error_data : string option;
  error_message : string;
}

let invalid_request message =
  { error_code = -32600; error_data = None; error_message = message }

let internal_error message =
  { error_code = -32603; error_data = None; error_message = message }

let io_error message = internal_error message

let json_error err =
  internal_error
    ("failed to encode or decode fs sandbox helper message: " ^ err)

(* ---- permission projections ---- *)

type file_system_access_mode = Access_read | Access_write | Access_deny

let access_can_read = function
  | Access_deny -> false
  | Access_read | Access_write -> true

let access_can_write = function
  | Access_write -> true
  | Access_read | Access_deny -> false

type file_system_special_path =
  | Special_inherited_metadata of string
  | Special_root
  | Special_minimal
  | Special_project_roots of string option
  | Special_tmpdir
  | Special_slash_tmp
  | Special_unknown of string

type file_system_path =
  | Path_concrete of string
  | Path_glob_pattern of string
  | Path_special of file_system_special_path

type file_system_sandbox_entry = {
  entry_path : file_system_path;
  entry_access : file_system_access_mode;
}

(* PermissionProfile projection: only the Managed/Restricted
   shape matters to the read-only downgrade; policy entries are
   the file_system_sandbox_policy() projection. *)
type permission_profile =
  | Profile_managed_restricted of file_system_sandbox_entry list
  | Profile_managed_other
  | Profile_disabled
  | Profile_external

type file_system_sandbox_context = {
  ctx_permissions : permission_profile;
  ctx_policy_entries : file_system_sandbox_entry list;
  ctx_cwd_uri : string;
  (* sandbox.cwd.to_abs_path() *)
  ctx_cwd_abs : (string, string) result;
  ctx_workspace_roots : string list;
  ctx_use_legacy_landlock : bool;
  ctx_temporary_directories : string list option;
  ctx_sandbox_override : string;
  ctx_selection : string;
  ctx_windows_sandbox_level : string;
}

(* FsHelperRequest projection (is_read_only, fs_helper.rs). *)
type fs_helper_request = { request_kind : string; request_read_only : bool }

let fs_helper_request_is_read_only request = request.request_read_only

let read_only_request_kinds =
  [ "ReadFile";
    "ReadDirectory";
    "GetMetadata";
    "GetMetadataBatch";
    "Canonicalize";
    "Walk";
    "LoadCapabilityDiscoveries";
    "DiscoverCapabilityRoots" ]

let request_of_kind kind =
  { request_kind = kind;
    request_read_only = List.mem kind read_only_request_kinds }

type fs_helper_response =
  | Response_ok of string
  | Response_error of jsonrpc_error

(* ---- exec request projection ---- *)

type sandbox_exec_request = {
  exec_command : string list;
  exec_cwd_uri : string;
  (* request.cwd.to_abs_path() *)
  exec_cwd_abs : (string, string) result;
  exec_env : (string * string) list;
  exec_attached_fds : int list;
  exec_arg0 : string option;
  exec_sandbox_override : string;
  exec_sandbox_policy_cwd : string;
  exec_permission_profile : permission_profile;
}

type sandbox_transform_error =
  | Transform_sandbox_unavailable
  | Transform_invalid_policy of string
  | Transform_other of string

type sandbox_command = {
  cmd_program : string;
  cmd_args : string list;
  cmd_cwd_uri : string;
  cmd_env : (string * string) list;
  cmd_managed_network : string option;
  cmd_additional_permissions : string option;
}

type sandbox_transform_request = {
  transform_command : sandbox_command;
  transform_permissions : permission_profile;
  transform_workspace_roots : string list option;
  transform_selection : string;
  transform_network_default : bool;
  transform_sandbox_policy_cwd : string;
  transform_executables_codex : string;
  transform_executables_linux_sandbox : string option;
  transform_executables_arg0 : string option;
  transform_use_legacy_landlock : bool;
  transform_windows_sandbox_level : string;
}

(* ---- runner ---- *)

type runtime_options = {
  codex_self_exe : string;
  codex_linux_sandbox_exe : string option;
  linux_sandbox_pid_namespace : bool;
  allowed_symlinked_codex_home : string option;
}

type sandbox_manager = {
  manager_for_file_system_helpers : bool;
  manager_linux_sandbox_pid_namespace : bool;
  manager_allowed_symlinked_codex_home : string option;
}

type file_system_sandbox_runner = {
  runner_helpers : string;
  runner_sandbox_manager : sandbox_manager;
  runner_runtime_paths : runtime_options;
  runner_helper_env : (string * string) list;
}

(* ---- helper env ---- *)

let bazel_bwrap_env_key_is_allowed ~debug_assertions ~bazel_package key =
  if debug_assertions then
    bazel_package && List.mem key fs_helper_bazel_bwrap_env_allowlist
  else false

let helper_env_key_is_allowed ~on_macos ~on_windows ~debug_assertions
    ~bazel_package key =
  List.mem key fs_helper_env_allowlist
  || (on_macos && key = "__CF_USER_TEXT_ENCODING")
  || bazel_bwrap_env_key_is_allowed ~debug_assertions ~bazel_package key
  || (on_windows
      && List.exists
           (fun allowed ->
             String.lowercase_ascii key = String.lowercase_ascii allowed)
           [ "PATH"; "SystemDrive"; "SystemRoot"; "LOCALAPPDATA" ])

let env_set env key value =
  if List.mem_assoc key env then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) env
  else env @ [ (key, value) ]

let helper_env_from_vars ~on_macos ~on_windows ~debug_assertions
    ~bazel_package vars =
  List.fold_left
    (fun env (key, value) ->
      if
        helper_env_key_is_allowed ~on_macos ~on_windows ~debug_assertions
          ~bazel_package key
      then env_set env key value
      else env)
    [] vars

let helper_env ~on_macos ~on_windows ~debug_assertions ~bazel_package
    vars_os =
  helper_env_from_vars ~on_macos ~on_windows ~debug_assertions
    ~bazel_package vars_os

let new_runner ~on_macos ~vars_os ~on_windows ~debug_assertions
    ~bazel_package runtime_paths =
  let manager =
    { manager_for_file_system_helpers = true;
      manager_linux_sandbox_pid_namespace =
        runtime_paths.linux_sandbox_pid_namespace;
      manager_allowed_symlinked_codex_home =
        (if on_macos then runtime_paths.allowed_symlinked_codex_home
         else None) }
  in
  { runner_helpers = "helper-pool";
    runner_sandbox_manager = manager;
    runner_runtime_paths = runtime_paths;
    runner_helper_env =
      helper_env ~on_macos ~on_windows ~debug_assertions ~bazel_package
        vars_os }

(* ---- host effects ---- *)

type child = {
  mutable child_stdin : string option;
  mutable child_stdout : string option;
  mutable child_stderr : string option;
}

type spawn_spec = {
  spawn_program : string;
  spawn_args : string list;
  spawn_inherit_fds : int list;
  spawn_arg0 : string option;
  spawn_cwd : string;
  spawn_env : (string * string) list;
  spawn_stdin : string;
  spawn_fallback : string;
  spawn_descriptor_policy : string option;
}

type process_output = {
  output_status : string;
  output_status_success : bool;
  output_stdout : string;
  output_stderr : string;
}

type reap_join =
  | Reap_completed of (string * bool * string, string) result
    (* (status display, success, stderr) or io error *)
  | Reap_timed_out

type host = {
  transform :
    sandbox_manager ->
    sandbox_transform_request ->
    (sandbox_exec_request, sandbox_transform_error) result;
  into_command_request :
    sandbox_exec_request -> (sandbox_exec_request, string) result;
  run_integrity_checks : sandbox_exec_request -> unit;
  serialize_request : fs_helper_request -> (string, string) result;
  deserialize_response : string -> (fs_helper_response, string) result;
  try_read :
    sandbox_exec_request ->
    fs_helper_request ->
    string ->
    fs_helper_response option;
  local_temporary_directories : unit -> string list;
  (* uri.to_abs_path() then to_str() *)
  temporary_directory_abs : string -> string option;
  (* policy.resolved_entries(&context) with temporary dirs set *)
  resolved_entries :
    file_system_sandbox_context ->
    string list ->
    (string * file_system_access_mode) list;
  (* uri.to_abs_path() for a resolved entry *)
  entry_abs_path : string -> (string, unit) result;
  canonicalize : string -> (string, string) result;
    (* Error kind: "NotFound" or other *)
  spawn : spawn_spec -> (child, string) result;
  write_all : string -> string -> (unit, string) result;
  flush_stdin : string -> (unit, string) result;
  shutdown_stdin : string -> (unit, string) result;
  read_until_newline : string -> (string, string) result;
  (* stderr pipe: read up to N retained bytes, then copy the
     rest to sink; Error is the io error Display. *)
  drain_stderr_pipe : string -> int -> (string, string) result;
  reap_join : child -> (unit -> (string, string) result) -> int -> reap_join;
  kill_child :
    child -> int -> (unit, [ `Kill_timed_out | `Kill_io of string ]) result;
  wait_with_output : child -> (process_output, string) result;
}

(* ---- path helpers ---- *)

(* Path::ancestors().last(): filesystem root, retaining drive
   or share. *)
let path_root path =
  let len = String.length path in
  if len >= 2 && path.[0] = '\\' && path.[1] = '\\' then
    (* UNC \\server\share\... *)
    let parts =
      String.split_on_char '\\' path |> List.filter (fun p -> p <> "")
    in
    (match parts with
     | server :: share :: _ -> Some ("\\\\" ^ server ^ "\\" ^ share ^ "\\")
     | _ -> None)
  else if
    len >= 3
    && ((path.[0] >= 'a' && path.[0] <= 'z')
        || (path.[0] >= 'A' && path.[0] <= 'Z'))
    && path.[1] = ':'
    && (path.[2] = '\\' || path.[2] = '/')
  then Some (String.sub path 0 3)
  else if len >= 1 && path.[0] = '/' then Some "/"
  else None

let path_ancestors path =
  (* posix ancestors, deepest first, ending at "/" *)
  let rec go current acc =
    if current = "/" then acc @ [ "/" ]
    else
      let parent =
        match String.rindex_opt current '/' with
        | Some 0 -> "/"
        | Some idx -> String.sub current 0 idx
        | None -> current
      in
      if parent = current then acc @ [ current ]
      else go parent (acc @ [ current ])
  in
  go path []

let path_starts_with path prefix =
  (* component-wise Path::starts_with *)
  path = prefix
  || (String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
      && path.[String.length prefix] = '/')

let path_is_relative path =
  not
    (String.length path > 0
     && (path.[0] = '/'
         || (String.length path >= 3
             && path.[1] = ':'
             && (path.[2] = '\\' || path.[2] = '/'))
         || (String.length path >= 2
             && path.[0] = '\\' && path.[1] = '\\')))

let trim_string value =
  let len = String.length value in
  let is_space ch =
    ch = ' ' || ch = '\t' || ch = '\n' || ch = '\r' || ch = '\012'
  in
  let first = ref 0 in
  while !first < len && is_space value.[!first] do
    incr first
  done;
  let last = ref (len - 1) in
  while !last >= !first && is_space value.[!last] do
    decr last
  done;
  if !last < !first then ""
  else String.sub value !first (!last - !first + 1)

(* ---- can_drop_writable_binds ---- *)

let can_drop_writable_binds host sandbox =
  let entries = sandbox.ctx_policy_entries in
  if
    (not
       (List.exists
          (fun entry -> access_can_write entry.entry_access)
          entries))
    || List.exists
         (fun entry ->
           entry.entry_access = Access_deny
           && not
                (match entry.entry_path with
                 | Path_glob_pattern _ -> true
                 | Path_special Special_root -> true
                 | _ -> false))
         entries
  then false
  else
    let temporary_dirs = host.local_temporary_directories () in
    let resolved = host.resolved_entries sandbox temporary_dirs in
    List.for_all
      (fun (uri, access) ->
        if not (access_can_write access) then true
        else
          match host.entry_abs_path uri with
          | Error () -> false
          | Ok path ->
              if
                path = "/" || path_starts_with path "/dev"
                || path_starts_with path "/proc"
              then false
              else
                let rec check_ancestors = function
                  | [] -> false
                  | ancestor :: rest -> (
                      match host.canonicalize ancestor with
                      | Ok target -> target = ancestor
                      | Error "NotFound" -> check_ancestors rest
                      | Error _ -> false)
                in
                check_ancestors (path_ancestors path))
      resolved

(* ---- sandbox_command / prepare_command ---- *)

let sandbox_command host ~on_linux runner sandbox =
  let helper = runner.runner_runtime_paths.codex_self_exe in
  match sandbox.ctx_cwd_abs with
  | Error err -> Error (invalid_request err)
  | Ok cwd_abs -> (
      match path_root cwd_abs with
      | None ->
          Error (invalid_request "filesystem sandbox cwd has no root")
      | Some helper_cwd ->
          let tmpdir_rule = Path_special Special_tmpdir in
          let policy_env = runner.runner_helper_env in
          let tmpdir_value = List.assoc_opt "TMPDIR" policy_env in
          let freeze =
            on_linux
            &&
            match tmpdir_value with
            | Some tmpdir ->
                tmpdir <> "" && path_is_relative tmpdir
                && List.exists
                     (fun entry -> entry.entry_path = tmpdir_rule)
                     sandbox.ctx_policy_entries
            | None -> false
          in
          let frozen =
            if not freeze then Ok (policy_env, None)
            else
              let directories = host.local_temporary_directories () in
              match sandbox.ctx_temporary_directories with
              | Some expected when expected <> directories ->
                  Error
                    (invalid_request
                       "temporary directories do not match the executor")
              | _ -> (
                  let resolved =
                    match directories with
                    | first :: _ -> host.temporary_directory_abs first
                    | [] -> None
                  in
                  match resolved with
                  | None ->
                      Error
                        (invalid_request
                           "cannot resolve relative TMPDIR on the \
                            executor")
                  | Some resolved ->
                      Ok
                        ( env_set policy_env "TMPDIR" resolved,
                          tmpdir_value ))
          in
          (match frozen with
           | Error _ as err -> err
           | Ok (policy_env, original_tmpdir) ->
               let command =
                 { cmd_program = helper;
                   cmd_args = [ codex_fs_helper_arg1 ];
                   cmd_cwd_uri = "file://" ^ helper_cwd;
                   cmd_env = policy_env;
                   cmd_managed_network = None;
                   cmd_additional_permissions = None }
               in
               let request =
                 { transform_command = command;
                   transform_permissions = sandbox.ctx_permissions;
                   transform_workspace_roots =
                     Some sandbox.ctx_workspace_roots;
                   transform_selection = sandbox.ctx_selection;
                   transform_network_default = true;
                   transform_sandbox_policy_cwd = sandbox.ctx_cwd_uri;
                   transform_executables_codex = helper;
                   transform_executables_linux_sandbox =
                     runner.runner_runtime_paths.codex_linux_sandbox_exe;
                   transform_executables_arg0 = None;
                   transform_use_legacy_landlock =
                     sandbox.ctx_use_legacy_landlock;
                   transform_windows_sandbox_level =
                     sandbox.ctx_windows_sandbox_level }
               in
               (match
                  host.transform runner.runner_sandbox_manager request
                with
                | Error Transform_sandbox_unavailable ->
                    Error
                      (invalid_request
                         "filesystem sandbox cannot be enforced on \
                          this executor")
                | Error (Transform_invalid_policy err) ->
                    Error (invalid_request err)
                | Error (Transform_other err) ->
                    Error
                      (invalid_request
                         ("failed to prepare fs sandbox: " ^ err))
                | Ok wrapped -> (
                    match host.into_command_request wrapped with
                    | Error err -> Error (io_error err)
                    | Ok request ->
                        let request =
                          match original_tmpdir with
                          | Some tmpdir ->
                              { request with
                                exec_env =
                                  env_set request.exec_env "TMPDIR"
                                    tmpdir }
                          | None -> request
                        in
                        Ok
                          { request with
                            exec_sandbox_override =
                              sandbox.ctx_sandbox_override }))))

let prepare_command host ~on_linux runner sandbox =
  match sandbox_command host ~on_linux runner sandbox with
  | Error _ as err -> err
  | Ok command ->
      host.run_integrity_checks command;
      Ok command

(* ---- spawn / run_command ---- *)

(* NON_INHERITABLE_ENV_VARS (protocol shell_environment.rs) *)
let non_inheritable_env_vars =
  [ "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN";
    "NODE_REPL_AUTH_TOKEN";
    "CODEX_GUARDIAN_DECISIONS_API_KEY";
    "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE";
    "OPENAI_SPIFFE_ID";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ]

let is_non_inheritable_env_var name =
  List.exists
    (fun restricted ->
      String.lowercase_ascii restricted = String.lowercase_ascii name)
    non_inheritable_env_vars

let spawn_command host ~on_unix ~on_macos request stdin =
  match request.exec_command with
  | [] -> Error (invalid_request "fs sandbox command was empty")
  | program :: args -> (
      match request.exec_cwd_abs with
      | Error err -> Error (io_error err)
      | Ok cwd ->
          let env =
            List.filter
              (fun (name, _) -> not (is_non_inheritable_env_var name))
              request.exec_env
          in
          let spec =
            { spawn_program = program;
              spawn_args = args;
              spawn_inherit_fds =
                (if on_unix then request.exec_attached_fds else []);
              spawn_arg0 = (if on_unix then request.exec_arg0 else None);
              spawn_cwd = cwd;
              spawn_env = env;
              spawn_stdin = stdin;
              spawn_fallback = "ReturnError";
              spawn_descriptor_policy =
                (if on_macos then Some "Explicit" else None) }
          in
          match host.spawn spec with
          | Ok child -> Ok child
          | Error err -> Error (io_error err))

let read_helper_response host stdout =
  match host.read_until_newline stdout with
  | Error err -> Error (io_error err)
  | Ok "" ->
      Error
        (internal_error
           "fs sandbox helper closed stdout without responding")
  | Ok response -> Ok response

let drain_helper_stderr host child =
  let stderr_pipe = child.child_stderr in
  child.child_stderr <- None;
  fun () ->
    match stderr_pipe with
    | None -> Ok ""
    | Some pipe -> host.drain_stderr_pipe pipe max_fs_helper_stderr_bytes

let reap_helper_after_response host child stderr =
  match host.reap_join child stderr fs_helper_exit_timeout_ms with
  | Reap_timed_out -> (
      match host.kill_child child fs_helper_exit_timeout_ms with
      | Ok () -> Ok ()
      | Error `Kill_timed_out ->
          Error
            (internal_error
               "fs sandbox helper did not stop after its response")
      | Error (`Kill_io err) -> Error (io_error err))
  | Reap_completed (Error err) -> Error (io_error err)
  | Reap_completed (Ok (_status, true, _stderr)) -> Ok ()
  | Reap_completed (Ok (status, false, stderr)) ->
      Error
        (internal_error
           (Printf.sprintf "fs sandbox helper failed with status %s: %s"
              status (trim_string stderr)))

let wait_for_helper_output host child =
  match host.wait_with_output child with
  | Error err -> Error (io_error err)
  | Ok output ->
      if output.output_status_success then Ok output
      else
        Error
          (internal_error
             (Printf.sprintf "fs sandbox helper failed with status %s: %s"
                output.output_status
                (trim_string output.output_stderr)))

let run_command host ~on_windows ~on_unix ~on_macos command request_json =
  match spawn_command host ~on_unix ~on_macos command "Piped" with
  | Error _ as err -> err
  | Ok child -> (
      match child.child_stdin with
      | None ->
          Error
            (internal_error "failed to open fs sandbox helper stdin")
      | Some stdin ->
          child.child_stdin <- None;
          let request_json =
            if on_windows then request_json ^ "\n" else request_json
          in
          (match host.write_all stdin request_json with
           | Error err -> Error (io_error err)
           | Ok () ->
               let response =
                 if on_windows then
                   match host.flush_stdin stdin with
                   | Error err -> Error (io_error err)
                   | Ok () -> (
                       match child.child_stdout with
                       | None ->
                           Error
                             (internal_error
                                "failed to open fs sandbox helper stdout")
                       | Some stdout ->
                           child.child_stdout <- None;
                           let stderr = drain_helper_stderr host child in
                           let response =
                             read_helper_response host stdout
                           in
                           (* drop(stdin), then reap before
                              propagating the response *)
                           (match
                              reap_helper_after_response host child stderr
                            with
                            | Error _ as err -> err
                            | Ok () -> response))
                 else
                   match host.shutdown_stdin stdin with
                   | Error err -> Error (io_error err)
                   | Ok () -> (
                       match wait_for_helper_output host child with
                       | Error _ as err -> err
                       | Ok output -> Ok output.output_stdout)
               in
               (match response with
                | Error _ as err -> err
                | Ok response -> (
                    match host.deserialize_response response with
                    | Error err -> Error (json_error err)
                    | Ok (Response_ok payload) -> Ok payload
                    | Ok (Response_error error) -> Error error))))

(* ---- run ---- *)

let run host ~on_linux ~on_windows ~on_unix ~on_macos runner sandbox
    request =
  let view =
    if
      on_linux
      && fs_helper_request_is_read_only request
      && not sandbox.ctx_use_legacy_landlock
      && can_drop_writable_binds host sandbox
    then
      match sandbox.ctx_permissions with
      | Profile_managed_restricted entries ->
          let entries =
            List.map
              (fun entry ->
                if access_can_write entry.entry_access then
                  { entry with entry_access = Access_read }
                else entry)
              entries
          in
          { sandbox with
            ctx_permissions = Profile_managed_restricted entries }
      | _ -> sandbox
    else sandbox
  in
  match prepare_command host ~on_linux runner view with
  | Error _ as err -> err
  | Ok command -> (
      match host.serialize_request request with
      | Error err -> Error (json_error err)
      | Ok request_json -> (
          match host.try_read command request request_json with
          | Some (Response_ok payload) -> Ok payload
          | Some (Response_error error) -> Error error
          | None ->
              run_command host ~on_windows ~on_unix ~on_macos command
                request_json))
