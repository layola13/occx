(* Linux sandbox helper: arg0 entry point, CLI surface, outer bwrap
   stage, inner seccomp stage, signal forwarding, and the small
   satellite modules.

   Upstream: codex-rs/linux-sandbox/src/{lib,main,linux_run_main,
   launcher,exec_util,fd_mount,inner_exe,bazel_bwrap,wslg,
   credential_file,credential_file_env,daemon_mounts,helper_mounts,
   proxy_lifecycle,proxy_routing,managed_tcp,managed_tcp_dns,
   managed_tcp_pending,managed_tcp_stack,tcp_namespace,
   tcp_net_setup}.rs, codex-rs/arg0/src/lib.rs (arg0_dispatch),
   codex-rs/sandboxing/src/linux.rs (CODEX_LINUX_SANDBOX_ARG0).
   Baseline: openai/codex HEAD 52baeae.

   Execution model (linux_run_main.rs run_main), transcribed in
   order:
   1. Parse the helper CLI (clap surface; --sandbox-policy-cwd is
      required, --permission-profile carries the canonical profile
      JSON, trailing var arg is the command).
   2. Validate stage combinations with upstream panic wording.
   3. Inner stage (--apply-seccomp-then-exec, already inside the
      bubblewrap filesystem view): verify fd mounts, check no
      capabilities are retained, apply no_new_privs + seccomp, fork
      a supervisor that forwards HUP/INT/QUIT/TERM to the command
      and exits with the command's wait status (re-raising the
      terminating signal), execvp the command in the child.
   4. Full-disk-write without managed networking: apply seccomp
      in-process and execvp directly (no bubblewrap).
   5. Outer stage: build the inner helper command
      (build_inner_seccomp_command) and run it under bubblewrap
      (run_bwrap_with_proc_fallback: proc-mount preflight failure
      retries with mount_proc=false), forwarding signals to the
      bwrap child and exiting with its wait status.
   6. Legacy landlock mode (full filesystem write only): seccomp +
      execvp.

   The binary re-executes itself as the helper: bin/main wiring is
   one dispatch at process start (see [dispatch_arg0] and
   COVERAGE.md "Integrator wiring"); everything after that dispatch
   is [run_main] here, which never returns.

   Synthetic-mount registry + concurrent cleanup:
   Codex_synthetic_registry. Sealed bundled-bwrap exec,
   credential-file projection, daemon/helper socket mounts:
   Codex_linux_helper_mounts + Codex_mount_projection_policy.
   Managed-proxy bridges and the transparent-TCP TUN stack:
   Codex_managed_tcp_stack (OCCX-054/067 wiring).
   Domain allow/deny matching itself is transcribed in
   Codex_domain_matcher. ococ reuse: process spawn/signal shapes
   follow ococ spawn engine conventions; JSON value shape follows
   ococ lib/json.ml (read-only reference, as in the protocol
   track); no ococ sandbox code exists to reuse. *)

open Codex_sandbox_policy

external kill_on_parent_death_stub : int -> int
  = "caml_codex_kill_on_parent_death"

external setpgid_self : unit -> unit = "caml_codex_setpgid_self"

(* lib.rs *)
let bundled_bwrap_digest_verification_failure_exit_code = 8

(* sandboxing/src/linux.rs *)
let codex_linux_sandbox_arg0 = "codex-linux-sandbox"

(* linux_run_main.rs constants *)
let synthetic_mount_marker_synthetic = "synthetic\n"
let synthetic_directory_marker = "directory\n"
let synthetic_mount_marker_existing = "existing\n"
let first_non_stdio_fd = 3

(* FORWARDED_SIGNALS (linux_run_main.rs): HUP, INT, QUIT, TERM. *)
let forwarded_signals =
  [ Sys.sighup; Sys.sigint; Sys.sigquit; Sys.sigterm ]

let basename path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

(* arg0/src/lib.rs arg0_dispatch: invoked through the
   codex-linux-sandbox alias (hard link / symlink / argv0 override)
   the process is the sandbox helper. *)
let is_linux_sandbox_arg0 argv0 =
  basename argv0 = codex_linux_sandbox_arg0

(* arg0_dispatch inner-exe-fd variant: older system bwrap cannot
   override argv[0], so the pinned helper is exec'd as
   /proc/self/fd/<fd> with a matching --inner-exe-fd=<fd> marker
   before the -- separator. [argv] includes argv0. *)
let is_inner_exe_fd_invocation argv =
  match argv with
  | [] -> false
  | argv0 :: rest ->
      let dir =
        match String.rindex_opt argv0 '/' with
        | Some i -> String.sub argv0 0 i
        | None -> ""
      in
      if dir <> "/proc/self/fd" then false
      else
        let marker = "--inner-exe-fd=" ^ basename argv0 in
        let rec before_separator = function
          | [] -> false
          | "--" :: _ -> false
          | arg :: rest -> arg = marker || before_separator rest
        in
        before_separator rest

(* ---- minimal JSON (serde_json::Value shape; ococ lib/json.ml
   value-shape reference). Only what --permission-profile and
   --managed-network decoding consult. ---- *)

type json =
  | JNull
  | JBool of bool
  | JNumber of string
  | JString of string
  | JArray of json list
  | JObject of (string * json) list

exception Json_error of string

let json_parse s =
  let n = String.length s in
  let pos = ref 0 in
  let error msg =
    raise
      (Json_error
         (Printf.sprintf "%s at line 1 column %d" msg (!pos + 1)))
  in
  let peek () = if !pos < n then Some s.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (s.[!pos] = ' ' || s.[!pos] = '\t' || s.[!pos] = '\n'
         || s.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect_word word value =
    let lw = String.length word in
    if !pos + lw <= n && String.sub s !pos lw = word then begin
      pos := !pos + lw;
      value
    end
    else error "expected ident"
  in
  let rec parse_value () =
    skip_ws ();
    match peek () with
    | None -> error "EOF while parsing a value"
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then begin
          incr pos;
          JObject []
        end
        else
          let rec fields acc =
            skip_ws ();
            let key =
              match parse_value () with
              | JString k -> k
              | _ -> error "key must be a string"
            in
            skip_ws ();
            (match peek () with
             | Some ':' -> incr pos
             | _ -> error "expected `:`");
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                fields ((key, value) :: acc)
            | Some '}' ->
                incr pos;
                JObject (List.rev ((key, value) :: acc))
            | _ -> error "expected `,` or `}`"
          in
          fields []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then begin
          incr pos;
          JArray []
        end
        else
          let rec items acc =
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                items (value :: acc)
            | Some ']' ->
                incr pos;
                JArray (List.rev (value :: acc))
            | _ -> error "expected `,` or `]`"
          in
          items []
    | Some '"' -> JString (parse_string ())
    | Some 't' -> expect_word "true" (JBool true)
    | Some 'f' -> expect_word "false" (JBool false)
    | Some 'n' -> expect_word "null" JNull
    | Some c when c = '-' || (c >= '0' && c <= '9') -> parse_number ()
    | Some _ -> error "expected value"
  and parse_string () =
    incr pos (* opening quote *);
    let buf = Buffer.create 32 in
    let rec go () =
      if !pos >= n then error "EOF while parsing a string";
      match s.[!pos] with
      | '"' ->
          incr pos;
          Buffer.contents buf
      | '\\' ->
          incr pos;
          if !pos >= n then error "EOF while parsing a string";
          (match s.[!pos] with
           | '"' -> Buffer.add_char buf '"'
           | '\\' -> Buffer.add_char buf '\\'
           | '/' -> Buffer.add_char buf '/'
           | 'b' -> Buffer.add_char buf '\b'
           | 'f' -> Buffer.add_char buf '\012'
           | 'n' -> Buffer.add_char buf '\n'
           | 'r' -> Buffer.add_char buf '\r'
           | 't' -> Buffer.add_char buf '\t'
           | 'u' ->
               if !pos + 4 >= n then error "EOF while parsing a string";
               let hex = String.sub s (!pos + 1) 4 in
               pos := !pos + 4;
               let code =
                 try int_of_string ("0x" ^ hex)
                 with _ -> error "invalid escape"
               in
               if code < 0x80 then Buffer.add_char buf (Char.chr code)
               else if code < 0x800 then begin
                 Buffer.add_char buf
                   (Char.chr (0xC0 lor (code lsr 6)));
                 Buffer.add_char buf
                   (Char.chr (0x80 lor (code land 0x3F)))
               end
               else begin
                 Buffer.add_char buf
                   (Char.chr (0xE0 lor (code lsr 12)));
                 Buffer.add_char buf
                   (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
                 Buffer.add_char buf
                   (Char.chr (0x80 lor (code land 0x3F)))
               end
           | _ -> error "invalid escape");
          incr pos;
          go ()
      | c ->
          Buffer.add_char buf c;
          incr pos;
          go ()
    in
    go ()
  and parse_number () =
    let start = !pos in
    while
      !pos < n
      &&
      let c = s.[!pos] in
      (c >= '0' && c <= '9') || c = '-' || c = '+' || c = '.' || c = 'e'
      || c = 'E'
    do
      incr pos
    done;
    JNumber (String.sub s start (!pos - start))
  in
  let value = parse_value () in
  skip_ws ();
  if !pos <> n then error "trailing characters";
  value

let json_find key = function
  | JObject fields -> List.assoc_opt key fields
  | _ -> None

let json_string = function JString s -> Some s | _ -> None
let json_bool = function JBool b -> Some b | _ -> None
let json_array = function JArray xs -> Some xs | _ -> None

let json_string_field obj key =
  match json_find key obj with Some v -> json_string v | None -> None

let json_bool_field obj key default =
  match json_find key obj with
  | Some v -> ( match json_bool v with Some b -> b | None -> default)
  | None -> default

let json_int_list_field obj key =
  match json_find key obj with
  | Some (JArray xs) ->
      List.filter_map
        (function JNumber n -> int_of_string_opt n | _ -> None)
        xs
  | _ -> []

let json_string_list_field obj key =
  match json_find key obj with
  | Some (JArray xs) -> List.filter_map json_string xs
  | _ -> []

(* ---- LinuxSandboxCommand (linux_run_main.rs clap surface) ---- *)

type linux_sandbox_command = {
  sandbox_policy_cwd : string;
  command_cwd : string option;
  expected_cwd_identity : string option;
  permission_profile_json : string option;
  expected_helper_mounts : string option;
  use_legacy_landlock : bool;
  apply_seccomp_then_exec : bool;
  pin_inner_helper_with_fallback : string option;
  bundled_bwrap_fd : int option;
  allow_unsealed_bwrap : bool;
  inner_route_fd : int option;
  bundled_bwrap_rejected : bool;
  inner_exe_fd : int option;
  launcher_statm_fds : int list;
  managed_network_json : string option;
  proxy_route_spec : string option;
  transparent_tcp : bool;
  transparent_tcp_fds : int list;
  verify_fd_mounts : string list;
  credential_file_command_env_fd : int option;
  credential_file_source_fds : int list;
  credential_file_masked_fds : int list;
  credential_file_paths : string list;
  verify_credential_procfs : bool;
  no_proc : bool;
  inherit_pid_namespace : bool;
  command : string list;
}

let empty_command =
  { sandbox_policy_cwd = "";
    command_cwd = None;
    expected_cwd_identity = None;
    permission_profile_json = None;
    expected_helper_mounts = None;
    use_legacy_landlock = false;
    apply_seccomp_then_exec = false;
    pin_inner_helper_with_fallback = None;
    bundled_bwrap_fd = None;
    allow_unsealed_bwrap = false;
    inner_route_fd = None;
    bundled_bwrap_rejected = false;
    inner_exe_fd = None;
    launcher_statm_fds = [];
    managed_network_json = None;
    proxy_route_spec = None;
    transparent_tcp = false;
    transparent_tcp_fds = [];
    verify_fd_mounts = [];
    credential_file_command_env_fd = None;
    credential_file_source_fds = [];
    credential_file_masked_fds = [];
    credential_file_paths = [];
    verify_credential_procfs = false;
    no_proc = false;
    inherit_pid_namespace = false;
    command = [] }

(* clap help surfaces (LinuxSandboxCommand doc comments; hidden
   flags stay hidden). *)
let help_short =
  "CLI surface for the Linux sandbox helper\n\n\
   Usage: codex-linux-sandbox [OPTIONS] --sandbox-policy-cwd \
   <SANDBOX_POLICY_CWD> [COMMAND]...\n\n\
   Arguments:\n\
  \  [COMMAND]...  Full command args to run under the Linux sandbox \
   helper\n\n\
   Options:\n\
  \      --sandbox-policy-cwd <SANDBOX_POLICY_CWD>\n\
  \          It is possible that the cwd used in the context of the \
   sandbox policy is different from\n\
  \          the cwd of the process to spawn\n\
  \      --no-proc\n\
  \          When set, skip mounting a fresh `/proc` even though PID \
   isolation is still enabled. This\n\
  \          is primarily intended for restrictive container \
   environments that deny `--proc /proc`\n\
  \  -h, --help\n\
  \          Print help (see more with '--help')\n"

let help_long =
  "CLI surface for the Linux sandbox helper.\n\n\
   Uses bubblewrap for filesystem isolation and seccomp for syscall \
   filtering.\n\n\
   Usage: codex-linux-sandbox [OPTIONS] --sandbox-policy-cwd \
   <SANDBOX_POLICY_CWD> [COMMAND]...\n\n\
   Arguments:\n\
  \  [COMMAND]...\n\
  \          Full command args to run under the Linux sandbox helper\n\n\
   Options:\n\
  \      --sandbox-policy-cwd <SANDBOX_POLICY_CWD>\n\
  \          It is possible that the cwd used in the context of the \
   sandbox policy is different from\n\
  \          the cwd of the process to spawn\n\n\
  \      --no-proc\n\
  \          When set, skip mounting a fresh `/proc` even though PID \
   isolation is still enabled. This\n\
  \          is primarily intended for restrictive container \
   environments that deny `--proc /proc`\n\n\
  \  -h, --help\n\
  \          Print help (see a summary with '-h')\n"

let usage_line =
  "Usage: codex-linux-sandbox [OPTIONS] --sandbox-policy-cwd \
   <SANDBOX_POLICY_CWD> [COMMAND]..."

(* clap 4 error shape (CONTRACT section 3): message, blank line,
   usage, blank line, help hint; exit code 2 at the entry point. *)
let clap_error message =
  Printf.sprintf "error: %s\n\n%s\n\nFor more information, try '--help'."
    message usage_line

(* Parse the helper argv (after argv0). Value flags accept both
   --flag value and --flag=value; fd flags validate the clap
   value_parser range (FIRST_NON_STDIO_FD..); --transparent-tcp-fd
   is comma-delimited; the first positional (or everything after
   --) is the trailing command. Help is reported as a distinguished
   error string the entry point prints to stdout with exit 0. *)
let help_sentinel = "\000help"
let help_long_sentinel = "\000help-long"

let parse_linux_sandbox_command argv =
  let cmd = ref empty_command in
  let error = ref None in
  let set_error e = if !error = None then error := Some e in
  let int_flag flag v =
    match int_of_string_opt v with
    | Some n when n >= first_non_stdio_fd -> Some n
    | Some n ->
        set_error
          (clap_error
             (Printf.sprintf
                "invalid value '%d' for '%s <%s>': %d is not in %d.."
                n flag
                (String.uppercase_ascii
                   (String.map
                      (fun c -> if c = '-' then '_' else c)
                      (String.sub flag 2 (String.length flag - 2))))
                n first_non_stdio_fd));
        None
    | None ->
        set_error
          (clap_error
             (Printf.sprintf "invalid value '%s' for '%s'" v flag));
        None
  in
  let split_eq arg =
    match String.index_opt arg '=' with
    | Some i when i > 2 && String.sub arg 0 2 = "--" ->
        (String.sub arg 0 i,
         Some (String.sub arg (i + 1) (String.length arg - i - 1)))
    | _ -> (arg, None)
  in
  let rec go = function
    | [] -> ()
    | "--" :: rest -> cmd := { !cmd with command = rest }
    | arg :: rest -> (
        let flag, eq_value = split_eq arg in
        let with_value f rest =
          match eq_value with
          | Some v ->
              f v;
              go rest
          | None -> (
              match rest with
              | v :: rest' ->
                  f v;
                  go rest'
              | [] ->
                  set_error
                    (clap_error
                       (Printf.sprintf
                          "a value is required for '%s <%s>' but none \
                           was supplied"
                          flag
                          (String.uppercase_ascii
                             (String.map
                                (fun c -> if c = '-' then '_' else c)
                                (String.sub flag 2
                                   (String.length flag - 2)))))))
        in
        match flag with
        | "-h" ->
            set_error help_sentinel;
            go []
        | "--help" ->
            set_error help_long_sentinel;
            go []
        | "--sandbox-policy-cwd" ->
            with_value
              (fun v -> cmd := { !cmd with sandbox_policy_cwd = v })
              rest
        | "--command-cwd" ->
            with_value
              (fun v -> cmd := { !cmd with command_cwd = Some v })
              rest
        | "--expected-cwd-identity" ->
            with_value
              (fun v ->
                cmd := { !cmd with expected_cwd_identity = Some v })
              rest
        | "--permission-profile" ->
            with_value
              (fun v ->
                cmd := { !cmd with permission_profile_json = Some v })
              rest
        | "--expected-helper-mounts" ->
            with_value
              (fun v ->
                cmd := { !cmd with expected_helper_mounts = Some v })
              rest
        | "--pin-inner-helper-with-fallback" ->
            with_value
              (fun v ->
                cmd :=
                  { !cmd with pin_inner_helper_with_fallback = Some v })
              rest
        | "--managed-network" ->
            with_value
              (fun v ->
                cmd := { !cmd with managed_network_json = Some v })
              rest
        | "--proxy-route-spec" ->
            with_value
              (fun v -> cmd := { !cmd with proxy_route_spec = Some v })
              rest
        | "--verify-fd-mount" ->
            with_value
              (fun v ->
                cmd :=
                  { !cmd with verify_fd_mounts = !cmd.verify_fd_mounts @ [ v ] })
              rest
        | "--credential-file-path" ->
            with_value
              (fun v ->
                cmd :=
                  { !cmd with
                    credential_file_paths =
                      !cmd.credential_file_paths @ [ v ] })
              rest
        | "--bundled-bwrap-fd" ->
            with_value
              (fun v ->
                cmd :=
                  { !cmd with bundled_bwrap_fd = int_flag flag v })
              rest
        | "--inner-route-fd" ->
            with_value
              (fun v -> cmd := { !cmd with inner_route_fd = int_flag flag v })
              rest
        | "--inner-exe-fd" ->
            with_value
              (fun v -> cmd := { !cmd with inner_exe_fd = int_flag flag v })
              rest
        | "--credential-file-command-env-fd" ->
            with_value
              (fun v ->
                cmd :=
                  { !cmd with
                    credential_file_command_env_fd = int_flag flag v })
              rest
        | "--launcher-statm-fd" ->
            with_value
              (fun v ->
                match int_flag flag v with
                | Some n ->
                    cmd :=
                      { !cmd with
                        launcher_statm_fds = !cmd.launcher_statm_fds @ [ n ] }
                | None -> ())
              rest
        | "--credential-file-source-fd" ->
            with_value
              (fun v ->
                match int_flag flag v with
                | Some n ->
                    cmd :=
                      { !cmd with
                        credential_file_source_fds =
                          !cmd.credential_file_source_fds @ [ n ] }
                | None -> ())
              rest
        | "--credential-file-masked-fd" ->
            with_value
              (fun v ->
                match int_flag flag v with
                | Some n ->
                    cmd :=
                      { !cmd with
                        credential_file_masked_fds =
                          !cmd.credential_file_masked_fds @ [ n ] }
                | None -> ())
              rest
        | "--transparent-tcp-fd" ->
            with_value
              (fun v ->
                let fds =
                  List.filter_map
                    (fun part -> int_flag flag part)
                    (String.split_on_char ',' v)
                in
                cmd :=
                  { !cmd with
                    transparent_tcp_fds = !cmd.transparent_tcp_fds @ fds })
              rest
        | "--use-legacy-landlock" ->
            cmd := { !cmd with use_legacy_landlock = true };
            go rest
        | "--apply-seccomp-then-exec" ->
            cmd := { !cmd with apply_seccomp_then_exec = true };
            go rest
        | "--allow-unsealed-bwrap" ->
            cmd := { !cmd with allow_unsealed_bwrap = true };
            go rest
        | "--bundled-bwrap-rejected" ->
            cmd := { !cmd with bundled_bwrap_rejected = true };
            go rest
        | "--verify-credential-procfs" ->
            cmd := { !cmd with verify_credential_procfs = true };
            go rest
        | "--no-proc" ->
            cmd := { !cmd with no_proc = true };
            go rest
        | "--inherit-pid-namespace" ->
            cmd := { !cmd with inherit_pid_namespace = true };
            go rest
        | "--transparent-tcp" ->
            cmd := { !cmd with transparent_tcp = true };
            go rest
        | _ ->
            if String.length arg > 0 && arg.[0] = '-' && arg <> "-" then
              set_error
                (Printf.sprintf
                   "error: unexpected argument '%s' found\n\n  tip: to \
                    pass '%s' as a value, use '-- %s'\n\n%s\n\nFor \
                    more information, try '--help'."
                   arg arg arg usage_line)
            else cmd := { !cmd with command = arg :: rest })
  in
  go argv;
  match !error with
  | Some e -> Error e
  | None ->
      if !cmd.sandbox_policy_cwd = "" then
        Error
          "error: the following required arguments were not \
           provided:\n  --sandbox-policy-cwd <SANDBOX_POLICY_CWD>\n\n\
           Usage: codex-linux-sandbox --sandbox-policy-cwd \
           <SANDBOX_POLICY_CWD> [COMMAND]...\n\n\
           For more information, try '--help'."
      else Ok !cmd

(* run_main validation panics, verbatim, in upstream order. The
   entry point renders these as Rust panics (stderr + exit 101). *)
let validate_command cmd =
  if
    cmd.inner_route_fd <> None
    && cmd.inner_route_fd = cmd.bundled_bwrap_fd
  then
    Error
      "inner route socket and bundled bubblewrap require distinct \
       descriptors"
  else if
    cmd.transparent_tcp
    && (cmd.managed_network_json = None || cmd.use_legacy_landlock
       || cmd.no_proc)
  then
    Error
      "transparent TCP requires managed networking, bubblewrap, and \
       procfs"
  else if
    (cmd.transparent_tcp_fds = [])
    = (cmd.transparent_tcp && cmd.apply_seccomp_then_exec)
  then Error "invalid transparent TCP namespace handoff"
  else if cmd.command = [] then Error "No command specified to execute."
  else if (not cmd.apply_seccomp_then_exec) && cmd.verify_fd_mounts <> []
  then
    Error "--verify-fd-mount is only supported in the inner sandbox stage"
  else if cmd.apply_seccomp_then_exec && cmd.use_legacy_landlock then
    (* ensure_inner_stage_mode_is_valid *)
    Error "--apply-seccomp-then-exec is incompatible with --use-legacy-landlock"
  else if
    (cmd.credential_file_command_env_fd <> None)
    <> (cmd.credential_file_paths <> [] || cmd.verify_credential_procfs)
  then Error "credential projection requires a sealed command environment"
  else Ok ()

(* Panic site of each validate_command refusal in the 52baeae tree,
   so run_main renders the upstream location line. *)
let validate_panic_location message =
  let prefix = "linux-sandbox/src/linux_run_main.rs:" in
  prefix
  ^
  match message with
  | "inner route socket and bundled bubblewrap require distinct \
     descriptors" ->
      "280:9"
  | "transparent TCP requires managed networking, bubblewrap, and \
     procfs" ->
      "318:9"
  | "invalid transparent TCP namespace handoff" -> "321:9"
  | "No command specified to execute." -> "325:9"
  | "--verify-fd-mount is only supported in the inner sandbox stage" ->
      "328:9"
  | "--apply-seccomp-then-exec is incompatible with \
     --use-legacy-landlock" ->
      "705:9"
  | "credential projection requires a sealed command environment" ->
      "351:9"
  | _ -> "343:77"

(* ---- permission profile resolution (protocol models.rs
   PermissionProfile / ManagedFileSystemPermissions,
   permissions.rs FileSystemSandboxEntry; linux_run_main.rs
   parse_permission_profile + resolve_permission_profile) ---- *)

(* ManagedNetworkSandboxContext (network-proxy/src/proxy.rs). *)
type managed_network_context = {
  transparent_tcp : bool;
  loopback_ports : int list;
  allow_local_binding : bool;
  allow_unix_sockets : string list;
  dangerously_allow_all_unix_sockets : bool;
}

let parse_managed_network json_text =
  try
    let j = json_parse json_text in
    Ok
      { transparent_tcp = json_bool_field j "transparent_tcp" false;
        loopback_ports = json_int_list_field j "loopback_ports";
        allow_local_binding = json_bool_field j "allow_local_binding" false;
        allow_unix_sockets = json_string_list_field j "allow_unix_sockets";
        dangerously_allow_all_unix_sockets =
          json_bool_field j "dangerously_allow_all_unix_sockets" false }
  with Json_error e ->
    Error (Printf.sprintf "invalid managed network context JSON: %s" e)

(* EffectivePermissions: the legacy SandboxPolicy the seccomp mode
   selection consults, plus the exact resolved filesystem plan for
   the bwrap planner (None when filesystem access is unrestricted
   or external, where the legacy shape already says everything). *)
type effective_permissions = {
  policy : sandbox_policy;
  filesystem_plan : Codex_bwrap.filesystem_plan option;
  implicit_tmpdir_root : string option;
}

let network_enabled_of_json j =
  match json_string_field j "network" with
  | Some "enabled" -> true
  | _ -> false

(* One FileSystemSandboxEntry resolved against the sandbox policy
   cwd. Special paths: root / minimal / project_roots{subpath} /
   tmpdir / slash_tmp (permissions.rs FileSystemSpecialPath);
   glob_pattern entries are deny-only. *)
type resolved_entry = {
  entry_path : string option; (* None = glob pattern / unknown *)
  entry_glob : string option;
  entry_access : [ `Read | `Write | `Deny ];
  entry_special : string option;
}

let resolve_entry ~sandbox_policy_cwd entry =
  let access =
    match json_string_field entry "access" with
    | Some "write" -> `Write
    | Some "deny" | Some "none" -> `Deny
    | _ -> `Read
  in
  match json_find "path" entry with
  | None ->
      { entry_path = None; entry_glob = None; entry_access = access;
        entry_special = None }
  | Some path -> (
      match json_string_field path "type" with
      | Some "path" ->
          { entry_path = json_string_field path "path";
            entry_glob = None; entry_access = access; entry_special = None }
      | Some "glob_pattern" ->
          { entry_path = None;
            entry_glob = json_string_field path "pattern";
            entry_access = access; entry_special = None }
      | Some "special" -> (
          match json_find "value" path with
          | Some value -> (
              match json_string_field value "kind" with
              | Some "root" ->
                  { entry_path = Some "/"; entry_glob = None;
                    entry_access = access; entry_special = Some "root" }
              | Some "minimal" ->
                  { entry_path = None; entry_glob = None;
                    entry_access = access; entry_special = Some "minimal" }
              | Some "project_roots" ->
                  let subpath = json_string_field value "subpath" in
                  let root =
                    match subpath with
                    | Some sub -> join sandbox_policy_cwd sub
                    | None -> sandbox_policy_cwd
                  in
                  { entry_path = Some root; entry_glob = None;
                    entry_access = access;
                    entry_special = Some "project_roots" }
              | Some "tmpdir" ->
                  let tmpdir =
                    try Some (Sys.getenv "TMPDIR") with Not_found -> None
                  in
                  { entry_path =
                      (match tmpdir with
                       | Some t when is_absolute t -> Some t
                       | _ -> None);
                    entry_glob = None; entry_access = access;
                    entry_special = Some "tmpdir" }
              | Some "slash_tmp" ->
                  { entry_path = Some "/tmp"; entry_glob = None;
                    entry_access = access; entry_special = Some "slash_tmp" }
              | Some other ->
                  (* Unknown special-path tokens stay representable
                     and are ignored by enforcement (forward
                     compatibility, permissions.rs). *)
                  { entry_path = None; entry_glob = None;
                    entry_access = access; entry_special = Some other }
              | None ->
                  { entry_path = None; entry_glob = None;
                    entry_access = access; entry_special = None })
          | None ->
              { entry_path = None; entry_glob = None;
                entry_access = access; entry_special = None })
      | _ ->
          { entry_path = None; entry_glob = None; entry_access = access;
            entry_special = None })

(* resolve_permission_profile: missing profile is the upstream
   MissingConfiguration panic; a present profile lowers to runtime
   permissions. Legacy untagged SandboxPolicy JSON (serde tag
   spellings danger-full-access / read-only / external-sandbox /
   workspace-write) is also accepted, matching PermissionProfile's
   Legacy deserialization variant. *)
let resolve_permission_profile ~sandbox_policy_cwd profile_json =
  match profile_json with
  | None -> Error "missing permission profile configuration"
  | Some text -> (
      try
        let j = json_parse text in
        let implicit_tmpdir_root = json_string_field j "ambient_tmpdir" in
        match json_string_field j "type" with
        | Some "disabled" ->
            Ok
              { policy = Danger_full_access; filesystem_plan = None;
                implicit_tmpdir_root }
        | Some "external" ->
            let network_access =
              if network_enabled_of_json j then Enabled else Restricted
            in
            Ok
              { policy = External_sandbox { network_access };
                filesystem_plan = None; implicit_tmpdir_root }
        | Some "managed" -> (
            let network_access = network_enabled_of_json j in
            match json_find "file_system" j with
            | Some fs
              when json_string_field fs "type" = Some "unrestricted" ->
                (* Managed unrestricted filesystem: full disk write,
                   network per profile (external-sandbox shape). *)
                Ok
                  { policy =
                      (if network_access then Danger_full_access
                       else
                         External_sandbox
                           { network_access = Restricted });
                    filesystem_plan = None; implicit_tmpdir_root }
            | Some fs ->
                let entries =
                  match json_find "entries" fs with
                  | Some (JArray xs) -> xs
                  | _ -> []
                in
                let resolved =
                  List.map (resolve_entry ~sandbox_policy_cwd) entries
                in
                let full_read =
                  List.exists
                    (fun e ->
                      e.entry_special = Some "root"
                      && e.entry_access <> `Deny)
                    resolved
                in
                let minimal_read =
                  List.exists
                    (fun e ->
                      e.entry_special = Some "minimal"
                      && e.entry_access <> `Deny)
                    resolved
                in
                let read_roots =
                  if full_read then None
                  else
                    let roots =
                      List.filter_map
                        (fun e ->
                          if e.entry_access = `Read then e.entry_path
                          else None)
                        resolved
                    in
                    let roots =
                      if minimal_read then
                        Codex_bwrap.linux_platform_default_read_roots
                        @ roots
                      else roots
                    in
                    Some (dedup_paths roots)
                in
                let writable =
                  List.filter_map
                    (fun e ->
                      if e.entry_access = `Write then
                        match e.entry_path with
                        | Some root when root <> "/" ->
                            Some
                              { root;
                                read_only_subpaths =
                                  default_read_only_subpaths_for_writable_root
                                    ~writable_root:root
                                    ~protect_missing_dot_codex:
                                      (root = sandbox_policy_cwd);
                                protected_metadata_names = [];
                                protected_entries = [] }
                        | _ -> None
                      else None)
                    resolved
                in
                let root_write =
                  List.exists
                    (fun e ->
                      e.entry_access = `Write && e.entry_path = Some "/")
                    resolved
                in
                let unreadable =
                  List.filter_map
                    (fun e ->
                      if e.entry_access = `Deny then e.entry_path else None)
                    resolved
                in
                let unreadable_globs =
                  List.filter_map
                    (fun e ->
                      if e.entry_access = `Deny then e.entry_glob else None)
                    resolved
                in
                (* Glob expansion errors are Fatal upstream
                   (expand_globs); never fail open by dropping
                   the deny masks. *)
                let glob_masks =
                  List.fold_left
                    (fun acc pattern ->
                      match acc with
                      | Error _ as e -> e
                      | Ok paths -> (
                          match
                            Codex_bwrap.expand_unreadable_globs
                              ~patterns:[ pattern ]
                              ~cwd:sandbox_policy_cwd ~max_depth:None
                          with
                          | Ok expanded -> Ok (paths @ expanded)
                          | Error _ as e -> e))
                    (Ok []) unreadable_globs
                in
                (match glob_masks with
                | Error _ as e -> e
                | Ok glob_masks ->
                    let deny_paths = dedup_paths (unreadable @ glob_masks) in
                    if root_write && deny_paths = [] then
                      Ok
                        { policy =
                            (if network_access then Danger_full_access
                             else
                               External_sandbox
                                 { network_access = Restricted });
                          filesystem_plan = None; implicit_tmpdir_root }
                    else if root_write then
                      (* Full disk write with deny roots/globs
                         still needs bwrap masks: upstream
                         synthesizes the writable "/" root and
                         masks the denials under it
                         (create_bwrap_command_args /
                         create_filesystem_plan). *)
                      Ok
                        { policy =
                            (if network_access then Danger_full_access
                             else
                               External_sandbox
                                 { network_access = Restricted });
                          filesystem_plan =
                            Some
                              { Codex_bwrap.read_roots = None;
                                writable_roots =
                                  [ { root = "/";
                                      read_only_subpaths = [];
                                      protected_metadata_names = [];
                                      protected_entries = [] } ];
                                unreadable_paths = deny_paths };
                          implicit_tmpdir_root }
                    else
                      let policy =
                        if writable = [] then
                          Read_only { network_access }
                        else
                          Workspace_write
                            { writable_roots =
                                List.map (fun wr -> wr.root) writable;
                              network_access;
                              exclude_tmpdir_env_var = true;
                              exclude_slash_tmp = true }
                      in
                      Ok
                        { policy;
                          filesystem_plan =
                            Some
                              { Codex_bwrap.read_roots;
                                writable_roots = writable;
                                unreadable_paths = deny_paths };
                          implicit_tmpdir_root })
            | None ->
                Error
                  "invalid permission profile JSON: missing field \
                   `file_system`")
        | Some "danger-full-access" ->
            Ok
              { policy = Danger_full_access; filesystem_plan = None;
                implicit_tmpdir_root }
        | Some "read-only" ->
            Ok
              { policy =
                  Read_only
                    { network_access =
                        json_bool_field j "network_access" false };
                filesystem_plan = None; implicit_tmpdir_root }
        | Some "external-sandbox" ->
            let network_access =
              match json_string_field j "network_access" with
              | Some "enabled" -> Enabled
              | _ -> Restricted
            in
            Ok
              { policy = External_sandbox { network_access };
                filesystem_plan = None; implicit_tmpdir_root }
        | Some "workspace-write" ->
            Ok
              { policy =
                  Workspace_write
                    { writable_roots =
                        json_string_list_field j "writable_roots";
                      network_access =
                        json_bool_field j "network_access" false;
                      exclude_tmpdir_env_var =
                        json_bool_field j "exclude_tmpdir_env_var" false;
                      exclude_slash_tmp =
                        json_bool_field j "exclude_slash_tmp" false };
                filesystem_plan = None; implicit_tmpdir_root }
        | Some other ->
            Error
              (Printf.sprintf
                 "invalid permission profile JSON: unknown variant \
                  `%s`, expected one of `managed`, `disabled`, \
                  `external`"
                 other)
        | None ->
            Error
              "invalid permission profile JSON: missing field `type`"
      with Json_error e ->
        Error (Printf.sprintf "invalid permission profile JSON: %s" e))

(* ---- process plumbing (linux_run_main.rs) ---- *)

(* Rust panic rendering (std panic hook): blank line, thread name
   and tid, upstream source location, message, and the
   RUST_BACKTRACE note when backtraces are off; exit 101.
   Locations name the panic! site in the 52baeae tree
   (linux-sandbox/src/linux_run_main.rs unless noted); the oracle
   binary's line numbers drift with its newer tree, the shape and
   column do not. A set RUST_BACKTRACE=1/full upstream prints a
   stack backtrace instead of the note; that frame list is not
   reproduced (registered in VERDICT.md). *)
let panic ?(location = "linux-sandbox/src/linux_run_main.rs:343:77")
    message =
  let backtrace_note =
    match Sys.getenv_opt "RUST_BACKTRACE" with
    | Some ("1" | "full") -> ""
    | _ ->
        "note: run with `RUST_BACKTRACE=1` environment variable to \
         display a backtrace\n"
  in
  Printf.eprintf "\nthread 'main' (%d) panicked at %s:\n%s\n%s%!"
    (Unix.getpid ()) location message backtrace_note;
  exit 101

let exit_with_bwrap_build_error message =
  Printf.eprintf "%s\n%!" message;
  exit 1

(* linux_run_main.rs kill_on_parent_death: PR_SET_PDEATHSIG
   SIGKILL plus the getppid race check, so a supervised child
   dies with its supervisor even while TERM is blocked. *)
let kill_on_parent_death parent_pid =
  if kill_on_parent_death_stub parent_pid <> 0 then
    panic ~location:"linux-sandbox/src/linux_run_main.rs:1140:9"
      "failed to set sandbox parent-death signal: Operation not \
       permitted (os error 1)"

(* POSIX signal numbers for 128+signal exit codes (OCaml Sys.sig*
   values are abstract). Linux x86_64 numbering. *)
let os_signal_number signal =
  let table =
    [ (Sys.sighup, 1); (Sys.sigint, 2); (Sys.sigquit, 3);
      (Sys.sigill, 4); (Sys.sigtrap, 5); (Sys.sigabrt, 6);
      (Sys.sigbus, 7); (Sys.sigfpe, 8); (Sys.sigkill, 9);
      (Sys.sigusr1, 10); (Sys.sigsegv, 11); (Sys.sigusr2, 12);
      (Sys.sigpipe, 13); (Sys.sigalrm, 14); (Sys.sigterm, 15);
      (Sys.sigchld, 17); (Sys.sigcont, 18); (Sys.sigstop, 19);
      (Sys.sigtstp, 20); (Sys.sigttin, 21); (Sys.sigttou, 22);
      (Sys.sigurg, 23); (Sys.sigxcpu, 24); (Sys.sigxfsz, 25);
      (Sys.sigvtalrm, 26); (Sys.sigprof, 27); (Sys.sigsys, 31) ]
  in
  match List.assoc_opt signal table with
  | Some n -> n
  | None -> if signal > 0 then signal else 0

(* exit_with_wait_status: exit with the child's code, or re-raise
   the terminating signal so the parent observes the same death. *)
let exit_with_wait_status status =
  match status with
  | Unix.WEXITED n -> exit n
  | Unix.WSIGNALED signal ->
      Sys.set_signal signal Sys.Signal_default;
      Unix.kill (Unix.getpid ()) signal;
      exit (128 + os_signal_number signal)
  | Unix.WSTOPPED _ -> exit 1

let wait_for_child pid =
  let rec go () =
    try Unix.waitpid [] pid
    with Unix.Unix_error (Unix.EINTR, _, _) -> go ()
  in
  go ()

(* send_signal_to_bwrap_child: process group first, then the child
   itself (bubblewrap starts a new session). *)
let send_signal_to_child pid signal =
  (try Unix.kill (-pid) signal with _ -> ());
  try Unix.kill pid signal with _ -> ()

(* install_bwrap_signal_forwarders + ForwardedSignalMask: block the
   forwarded signals across fork, install handlers that forward to
   the child, replay any signal that arrived while blocked, then
   restore the mask minus the forwarded set. *)
let pending_forwarded_signal = ref None

let install_signal_forwarders pid =
  let previous =
    List.map
      (fun signal ->
        let handler =
          Sys.Signal_handle
            (fun signal ->
              pending_forwarded_signal := Some signal;
              send_signal_to_child pid signal)
        in
        (signal, Sys.signal signal handler))
      forwarded_signals
  in
  (match !pending_forwarded_signal with
   | Some signal ->
       pending_forwarded_signal := None;
       send_signal_to_child pid signal
   | None -> ());
  previous

let restore_signal_handlers previous =
  List.iter
    (fun (signal, handler) -> Sys.set_signal signal handler)
    previous

let block_forwarded_signals () =
  Unix.sigprocmask Unix.SIG_BLOCK forwarded_signals

let restore_signal_mask previous =
  let restored =
    List.filter (fun s -> not (List.mem s forwarded_signals)) previous
  in
  ignore (Unix.sigprocmask Unix.SIG_SETMASK restored)

let reset_forwarded_signal_handlers_to_default () =
  List.iter
    (fun signal -> Sys.set_signal signal Sys.Signal_default)
    forwarded_signals

(* exec_or_panic *)
let exec_or_panic command =
  match command with
  | [] -> panic ~location:"linux-sandbox/src/linux_run_main.rs:325:9" "No command specified to execute."
  | program :: _ -> (
      try Unix.execvp program (Array.of_list command)
      with Unix.Unix_error (error, _, _) ->
        panic ~location:"linux-sandbox/src/linux_run_main.rs:1826:5"
          (Printf.sprintf "Failed to execvp %s: %s (os error %d)"
             program (Unix.error_message error)
             (Codex_managed_proxy_bridge.errno_of_unix_error error)))

(* fd_mount.rs verify_fd_mounts: markers are "<fd>:<dest>". *)
let parse_verify_fd_mount marker =
  match String.index_opt marker ':' with
  | None -> Error "invalid --verify-fd-mount marker"
  | Some i ->
      let fd_s = String.sub marker 0 i in
      let dest =
        String.sub marker (i + 1) (String.length marker - i - 1)
      in
      (match Codex_linux_helper_mounts.parse_mount_descriptor fd_s with
       | Some fd when fd >= first_non_stdio_fd -> Ok (fd, dest)
       | _ -> Error "invalid --verify-fd-mount marker")

(* The full fd_mount.rs authentication (descriptor claim-once,
   stdio rejection, absolute destination, dev+ino identity match,
   close after verify), not merely an open-descriptor check. *)
let verify_fd_mounts markers =
  Codex_linux_helper_mounts.verify_fd_mounts markers

(* exec_util.rs make_files_inheritable *)
let make_files_inheritable = Codex_linux_helper_mounts.make_files_inheritable

let close_fd fd =
  try Unix.close (Obj.magic fd : Unix.file_descr) with _ -> ()

(* ---- inner stage (--apply-seccomp-then-exec) ---- *)

(* apply_seccomp_then_exec kept for first-pass callers: seccomp in
   this process, then exec (no supervisor fork). run_main's inner
   stage below is the full upstream sequence. *)
let apply_seccomp_then_exec policy ~managed_network ~proxy_routing command =
  Codex_seccomp.apply_to_current_thread policy ~managed_network
    ~proxy_routing ();
  exec_or_panic command

(* rustix::thread::capabilities(None) equivalent: the effective
   and permitted sets from /proc/self/status (CapEff/CapPrm, the
   same kernel values capget reports). [None] when the status
   cannot be read or parsed. *)
let retained_capabilities_of_status text =
  let field name =
    let prefix = name ^ ":\t" in
    let lp = String.length prefix in
    List.find_map
      (fun line ->
        if
          String.length line > lp
          && String.sub line 0 lp = prefix
        then
          let hex =
            String.trim
              (String.sub line lp (String.length line - lp))
          in
          Int64.of_string_opt ("0x" ^ hex)
        else None)
      (String.split_on_char '\n' text)
  in
  match (field "CapEff", field "CapPrm") with
  | Some effective, Some permitted -> Some (effective, permitted)
  | _ -> None

let verify_no_retained_capabilities () =
  let status =
    try
      let ic =
        Unix.in_channel_of_descr
          (Unix.openfile "/proc/self/status" [ Unix.O_RDONLY ] 0)
      in
      let buf = Buffer.create 4096 in
      (try
         while true do
           Buffer.add_channel buf ic 4096
         done
       with End_of_file -> ());
      close_in ic;
      Ok (Buffer.contents buf)
    with Unix.Unix_error (error, _, _) ->
      Error
        (Printf.sprintf "%s (os error %d)" (Unix.error_message error)
           (Codex_managed_proxy_bridge.errno_of_unix_error error))
  in
  let caps =
    match status with
    | Ok text -> (
        match retained_capabilities_of_status text with
        | Some caps -> Ok caps
        | None -> Error "Invalid argument (os error 22)")
    | Error _ as e -> e
  in
  match caps with
  | Error e ->
      panic ~location:"linux-sandbox/src/linux_run_main.rs:409:35"
        ("failed to verify Linux sandbox capabilities: " ^ e)
  | Ok (effective, permitted) ->
      if effective <> 0L || permitted <> 0L then
        panic ~location:"linux-sandbox/src/linux_run_main.rs:411:13"
          "Linux sandbox retained effective or permitted capabilities"

(* The inner stage of run_main: verify fd mounts, apply seccomp
   after bubblewrap established the filesystem view, then fork the
   supervisor/command pair so signals forward and the wait status
   propagates. Never returns. *)
let run_inner_stage cmd effective managed_network =
  (* Upstream inner order: launcher statm handoff, fd-mount
     verification, capability emptiness, then proxy/seccomp. *)
  (* Launcher statm handoff: a zero size means the launcher is gone. *)
  List.iter
    (fun fd ->
      let buf = Bytes.create 1 in
      let result =
        try
          let n =
            Unix.read (Obj.magic fd : Unix.file_descr) buf 0 1
          in
          if n = 1 then Ok (Bytes.get buf 0) else Error "short read"
        with Unix.Unix_error (error, _, _) ->
          Error (Unix.error_message error)
      in
      match result with
      | Ok ('1' .. '9') -> ()
      | Ok '0' -> exit (128 + os_signal_number Sys.sigkill)
      | Ok _ ->
          Printf.eprintf "failed to read launcher statm: invalid statm size\n%!";
          exit 1
      | Error e ->
          Printf.eprintf "failed to read launcher statm: %s\n%!" e;
          exit 1)
    cmd.launcher_statm_fds;
  (match verify_fd_mounts cmd.verify_fd_mounts with
   | Ok () -> ()
   | Error e ->
       panic ~location:"linux-sandbox/src/linux_run_main.rs:405:13"
         (Printf.sprintf
            "failed to verify descriptor-backed bubblewrap mount: %s" e));
  verify_no_retained_capabilities ();
  let allow_network_for_proxy = managed_network <> None in
  let routing =
    if cmd.transparent_tcp then Codex_seccomp.Transparent_tcp
    else Codex_seccomp.Explicit
  in
  (* Managed proxy activation (proxy_routing.rs
     activate_proxy_routes_in_netns) runs before seccomp: claim
     each bootstrap descriptor, hand the host bridge a loopback
     listener bound in this namespace, rewrite the proxy env
     values to its port. A managed context keeps seccomp
     fail-closed, with proxy routing only when local binding /
     loopback ports / unix sockets are granted. Without a route
     spec the upstream panic fires. The SOCKS bridge port feeds
     the transparent-TCP relay, which stays registered
     (managed_tcp_stack drive loop). *)
  let _socks_bridge, proxy_routing =
    match managed_network with
    | None -> (None, None)
    | Some context ->
        let spec =
          match cmd.proxy_route_spec with
          | Some spec -> spec
          | None ->
              panic ~location:"linux-sandbox/src/linux_run_main.rs:422:36"
                "managed proxy mode requires --proxy-route-spec"
        in
        let socks_bridge =
          match
            Codex_managed_proxy_bridge.activate_proxy_routes_in_netns
              ~spec ~loopback_ports:context.loopback_ports
          with
          | Ok socks_bridge -> socks_bridge
          | Error e ->
              panic ~location:"linux-sandbox/src/linux_run_main.rs:424:35"
                ("error activating Linux proxy routing bridge: " ^ e)
        in
        let use_proxy_seccomp =
          context.allow_local_binding || context.loopback_ports <> []
          || context.dangerously_allow_all_unix_sockets
        in
        (socks_bridge, if use_proxy_seccomp then Some routing else None)
  in
  (try
     Codex_seccomp.apply_to_current_thread effective.policy
       ~managed_network:allow_network_for_proxy ~proxy_routing
       ~dangerously_allow_all_unix_sockets:
         (match managed_network with
          | Some context -> context.dangerously_allow_all_unix_sockets
          | None -> false)
       ()
   with Unix.Unix_error (error, fn, _) ->
     panic ~location:"linux-sandbox/src/linux_run_main.rs:440:13"
       (Printf.sprintf "error applying Linux sandbox restrictions: %s: %s"
          fn (Unix.error_message error)));
  let previous_mask = block_forwarded_signals () in
  match Unix.fork () with
  | 0 ->
      reset_forwarded_signal_handlers_to_default ();
      restore_signal_mask previous_mask;
      exec_or_panic cmd.command
  | command_pid ->
      let previous_handlers = install_signal_forwarders command_pid in
      restore_signal_mask previous_mask;
      let rec reap () =
        let pid, status = wait_for_child (-1) in
        if pid = command_pid then status else reap ()
      in
      let status = reap () in
      let exit_mask = block_forwarded_signals () in
      restore_signal_handlers previous_handlers;
      restore_signal_mask exit_mask;
      exit_with_wait_status status

(* ---- outer stage (bubblewrap, then inner helper) ---- *)

(* build_inner_seccomp_command: argv order is program,
   --sandbox-policy-cwd, [--command-cwd], --permission-profile,
   --apply-seccomp-then-exec, [--managed-network,
   --proxy-route-spec], --, command. The profile JSON is carried
   verbatim from the outer invocation (upstream re-serializes the
   parsed profile; the bytes may differ, the semantics do not). *)
let build_inner_seccomp_command ~program ~sandbox_policy_cwd ~command_cwd
    ~permission_profile_json ~managed_network_json ~proxy_route_spec
    command =
  let inner =
    [ program; "--sandbox-policy-cwd"; sandbox_policy_cwd ]
    @ (match command_cwd with
       | Some cwd -> [ "--command-cwd"; cwd ]
       | None -> [])
    @ [ "--permission-profile"; permission_profile_json;
        "--apply-seccomp-then-exec" ]
  in
  let inner =
    match managed_network_json with
    | None -> inner
    | Some json ->
        let spec =
          match proxy_route_spec with
          | Some spec -> spec
          | None ->
              panic ~location:"linux-sandbox/src/linux_run_main.rs:1797:31"
                "managed proxy mode requires a proxy route spec"
        in
        inner @ [ "--managed-network"; json; "--proxy-route-spec"; spec ]
  in
  inner @ ("--" :: command)

let current_exe () =
  try Unix.readlink "/proc/self/exe"
  with _ -> Sys.executable_name

(* current_process_argv0 (linux_run_main.rs): the fallback inner
   command path when bubblewrap cannot override argv[0]; the
   arg0 PATH alias makes its basename codex-linux-sandbox. *)
let current_process_argv0 () =
  if Array.length Sys.argv > 0 then Sys.argv.(0)
  else
    panic ~location:"linux-sandbox/src/linux_run_main.rs:952:17"
      "failed to resolve current process argv[0]"

(* bwrap_command_separator + apply_inner_command_argv0_for_launcher
   (linux_run_main.rs): bubblewrap >= 0.9 takes --argv0, inserted
   immediately before the command separator so the inner helper
   re-enters through the codex-linux-sandbox alias dispatch;
   older bubblewrap gets the inner command path rewritten to the
   current argv[0] alias path instead. Without either, the inner
   stage execs the codex binary under its own name and falls into
   the main CLI. *)
let apply_inner_command_argv0_for_launcher argv ~supports_argv0
    ~argv0_fallback_command =
  let rec separator_index i = function
    | [] -> None
    | "--" :: _ -> Some i
    | _ :: rest -> separator_index (i + 1) rest
  in
  match separator_index 0 argv with
  | None ->
      panic ~location:"linux-sandbox/src/linux_run_main.rs:924:28"
        "bubblewrap argv is missing command separator '--'"
  | Some separator ->
      if supports_argv0 then
        List.filteri (fun i _ -> i < separator) argv
        @ [ "--argv0"; codex_linux_sandbox_arg0 ]
        @ List.filteri (fun i _ -> i >= separator) argv
      else if separator + 1 >= List.length argv then
        panic ~location:"linux-sandbox/src/linux_run_main.rs:944:9"
          "bubblewrap argv is missing inner command after '--'"
      else
        List.mapi
          (fun i arg ->
            if i = separator + 1 then argv0_fallback_command else arg)
          argv

(* launcher.rs preferred_bwrap_supports_argv0: bundled/sealed
   bubblewrap always supports --argv0; a system bubblewrap is
   probed through its --help text. *)
let bwrap_supports_argv0 ~bundled program =
  if bundled then true
  else
    match Codex_bwrap.probe_system_bwrap_capabilities program with
    | Some caps -> caps.Codex_bwrap.supports_argv0
    | None -> false

(* inner_exe.rs pin_if_visible, host side: pin the running
   executable on an inheritable descriptor above stdio and let
   Codex_linux_helper_mounts.inner_exe_pin_args decide/splice.
   Returns the possibly rewritten argv and whether it pinned;
   the descriptor stays open for bubblewrap to inherit. *)
let pin_inner_exe_if_visible argv ~proc_access =
  match proc_access with
  | Codex_linux_helper_mounts.Proc_hidden -> (argv, false)
  | Proc_fresh | Proc_inherited -> (
      let fd =
        Codex_bwrap.move_fd_above_stdio
          (Codex_linux_helper_mounts.open_path_nofollow "/proc/self/exe")
      in
      let identity path =
        try Some (Codex_linux_helper_mounts.identity_of_path path)
        with _ -> None
      in
      match
        Codex_linux_helper_mounts.inner_exe_pin_args ~proc_access ~fd
          ~fd_path_identity:
            (identity (Printf.sprintf "/proc/self/fd/%d" fd))
          ~exe_identity:(identity "/proc/self/exe") argv
      with
      | Ok (argv, true) ->
          Codex_bwrap.clear_cloexec fd;
          (argv, true)
      | Ok (argv, false) ->
          close_fd fd;
          (argv, false)
      | Error e -> exit_with_bwrap_build_error e)

(* run_bwrap_with_proc_fallback, transcribed sequence: select the
   bwrap launcher (system PATH candidate the policy cannot modify,
   else bundled next to the executable, else the unavailable
   error), preflight proc-mount support when mounting proc, run
   bubblewrap with the inner helper command forwarding signals,
   exit with bubblewrap's wait status. A proc-mount failure in the
   preflight retries the real run with mount_proc=false. *)
let run_outer_stage cmd effective managed_network =
  let command_cwd =
    match cmd.command_cwd with
    | Some cwd -> cwd
    | None -> cmd.sandbox_policy_cwd
  in
  let allow_network_for_proxy = managed_network <> None in
  let network_mode =
    if cmd.transparent_tcp then Codex_bwrap.Prepared_proxy
    else if allow_network_for_proxy then Codex_bwrap.Proxy_only
    else Codex_bwrap.network_mode_for_policy effective.policy
  in
  let options =
    { Codex_bwrap.default_bwrap_options with
      mount_proc = (not cmd.no_proc) && not cmd.inherit_pid_namespace;
      inherit_pid_namespace = cmd.inherit_pid_namespace;
      require_command_cwd = cmd.expected_cwd_identity <> None;
      network_mode;
      filesystem_plan = effective.filesystem_plan }
  in
  let program =
    match cmd.pin_inner_helper_with_fallback with
    | Some path -> path
    | None -> current_exe ()
  in
  let permission_profile_json =
    match cmd.permission_profile_json with
    | Some json -> json
    | None -> panic ~location:"linux-sandbox/src/linux_run_main.rs:343:77" "missing permission profile configuration"
  in
  (* Managed proxy bridges (proxy_routing.rs
     prepare_host_proxy_route_spec): the outer supervisor holds
     the upstream credential and host sockets; only the sandbox
     bootstrap descriptors cross into bubblewrap, and the route
     spec naming them rides the inner argv. *)
  let proxy_route_spec, proxy_bridges =
    match managed_network with
    | None -> (cmd.proxy_route_spec, [])
    | Some context -> (
        let routing =
          if cmd.transparent_tcp then Codex_seccomp.Transparent_tcp
          else Codex_seccomp.Explicit
        in
        match
          Codex_managed_proxy_bridge.prepare_host_proxy_route_spec
            ~loopback_ports:context.loopback_ports ~routing ()
        with
        | Ok (spec, bridges) -> (Some spec, bridges)
        | Error e ->
            panic ~location:"linux-sandbox/src/linux_run_main.rs:562:35"
              ("failed to prepare host proxy routing bridge: " ^ e))
  in
  let inner =
    build_inner_seccomp_command ~program
      ~sandbox_policy_cwd:cmd.sandbox_policy_cwd
      ~command_cwd:cmd.command_cwd ~permission_profile_json
      ~managed_network_json:cmd.managed_network_json
      ~proxy_route_spec cmd.command
  in
  let inner =
    match cmd.expected_cwd_identity with
    | Some identity ->
        (match inner with
         | prog :: rest ->
             prog :: (("--expected-cwd-identity=" ^ identity) :: rest)
         | [] -> inner)
    | None -> inner
  in
  let inner =
    if cmd.transparent_tcp && cmd.inherit_pid_namespace then
      match inner with
      | prog :: rest -> prog :: ("--inherit-pid-namespace" :: rest)
      | [] -> inner
    else inner
  in
  (* Launcher selection (launcher.rs initialize_bwrap_launcher). *)
  let writable_roots =
    match effective.filesystem_plan with
    | Some plan -> Some plan.Codex_bwrap.writable_roots
    | None ->
        Some
          (get_writable_roots_with_cwd effective.policy
             ~cwd:cmd.sandbox_policy_cwd)
  in
  let bwrap_program, bwrap_bundled =
    match
      Codex_bwrap.find_executable_in_path_for_policy
        ~program:Codex_bwrap.system_bwrap_program
        ~cwd:(try Sys.getcwd () with _ -> "/")
        ~writable_roots
        ~full_disk_write:(has_full_disk_write_access effective.policy)
        ()
    with
    | Some path -> (path, false)
    | None -> (
        match Codex_bwrap.find_bundled_bwrap_for_exe ~exe:(current_exe ()) with
        | Some path -> (path, true)
        | None ->
            exit_with_bwrap_build_error
              Codex_bwrap.bubblewrap_unavailable_message)
  in
  let supports_argv0 =
    bwrap_supports_argv0 ~bundled:bwrap_bundled bwrap_program
  in
  let run_once options =
    match
      Codex_bwrap.create_bwrap_command_args ~command:inner
        ~policy:effective.policy
        ~sandbox_policy_cwd:cmd.sandbox_policy_cwd ~command_cwd options
    with
    | Error e -> exit_with_bwrap_build_error e
    | Ok args ->
        (* Inner re-entry identity (linux_run_main.rs outer tail):
           a pinned inner executable dispatches through
           /proc/self/fd/<fd> + --inner-exe-fd; otherwise the
           inner command must carry the codex-linux-sandbox
           argv0 alias (--argv0, or the alias path rewrite on
           bubblewrap without --argv0). An unwrapped plan execs
           the helper directly under the alias argv0. *)
        let exec_program, argv =
          if args = inner then
            match inner with
            | prog :: rest -> (prog, codex_linux_sandbox_arg0 :: rest)
            | [] -> (bwrap_program, [])
          else
            let proc_access =
              if options.Codex_bwrap.mount_proc then
                Codex_linux_helper_mounts.Proc_fresh
              else if options.Codex_bwrap.inherit_pid_namespace then
                Codex_linux_helper_mounts.Proc_inherited
              else Codex_linux_helper_mounts.Proc_hidden
            in
            let args, pinned =
              if cmd.pin_inner_helper_with_fallback <> None then
                pin_inner_exe_if_visible args ~proc_access
              else (args, false)
            in
            let args =
              if pinned then args
              else
                apply_inner_command_argv0_for_launcher args
                  ~supports_argv0
                  ~argv0_fallback_command:(current_process_argv0 ())
            in
            ( bwrap_program,
              Codex_bwrap.insert_as_pid_1 (bwrap_program :: args) )
        in
        (* Proxy supervisor (linux_run_main.rs
           start_bwrap_supervisors): with bridges, track the
           launcher through /proc/self/statm so the inner stage
           can detect a missed Stop, fork once -- the parent
           starts the host bridge threads and supervises, the
           child keeps only the sandbox bootstrap descriptors
           (preserved across exec) in its own process group,
           dying with the supervisor. *)
        let argv =
          if
            proxy_bridges = [] || options.Codex_bwrap.inherit_pid_namespace
            || exec_program <> bwrap_program
          then argv
          else
            let statm_fd =
              try
                let fd =
                  Unix.openfile "/proc/self/statm" [ Unix.O_RDONLY ] 0
                in
                Codex_bwrap.move_fd_above_stdio (Obj.magic fd : int)
              with Unix.Unix_error (error, _, _) ->
                Printf.eprintf "failed to open launcher statm: %s\n%!"
                  (Unix.error_message error);
                exit 1
            in
            Codex_bwrap.clear_cloexec statm_fd;
            let rec insert_after_program index = function
              | [] -> []
              | "--" :: program :: rest when index = 0 ->
                  "--" :: program
                  :: Printf.sprintf "--launcher-statm-fd=%d" statm_fd
                  :: rest
              | arg :: rest -> arg :: insert_after_program index rest
            in
            insert_after_program 0 argv
        in
        let previous_mask = block_forwarded_signals () in
        let parent_pid = Unix.getpid () in
        (match Unix.fork () with
         | 0 ->
             reset_forwarded_signal_handlers_to_default ();
             if proxy_bridges <> [] then begin
               (try setpgid_self ()
                with Unix.Unix_error (error, _, _) ->
                  panic
                    ~location:"linux-sandbox/src/linux_run_main.rs:1068:13"
                    (Printf.sprintf
                       "failed to place bubblewrap child in its own \
                        process group: %s"
                       (Unix.error_message error)));
               kill_on_parent_death parent_pid;
               List.iter
                 (fun bridge ->
                   close_fd
                     bridge.Codex_managed_proxy_bridge.host_control;
                   Codex_bwrap.clear_cloexec
                     bridge.Codex_managed_proxy_bridge.sandbox_control)
                 proxy_bridges
             end;
             restore_signal_mask previous_mask;
             (try Unix.chdir command_cwd with _ -> ());
             (try
                Unix.execvp exec_program (Array.of_list argv)
              with Unix.Unix_error (error, _, _) ->
                panic ~location:"linux-sandbox/src/linux_run_main.rs:1826:5"
                  (Printf.sprintf
                     "Failed to execvp %s: %s (os error %d)" exec_program
                     (Unix.error_message error) (Codex_managed_proxy_bridge.errno_of_unix_error error)))
         | pid ->
             (* Bridge threads inherit the blocked signals; the
                supervising thread receives cancellation and
                forwards it to the child. *)
             if proxy_bridges <> [] then
               Codex_managed_proxy_bridge.start_host_proxy_bridges
                 proxy_bridges;
             let previous_handlers = install_signal_forwarders pid in
             restore_signal_mask previous_mask;
             let _, status = wait_for_child pid in
             let exit_mask = block_forwarded_signals () in
             restore_signal_handlers previous_handlers;
             restore_signal_mask exit_mask;
             status)
  in
  (* Proc preflight: /bin/true under a minimal restricted plan with
     --proc; a proc-mount failure diagnostic downgrades the real
     run to mount_proc=false (preflight_proc_mount_support). *)
  let options =
    if not options.Codex_bwrap.mount_proc then options
    else
      let preflight_options =
        { options with
          filesystem_plan =
            Some
              { Codex_bwrap.read_roots =
                  Some Codex_bwrap.linux_platform_default_read_roots;
                writable_roots = [];
                unreadable_paths = [] };
          network_mode = Codex_bwrap.Isolated }
      in
      match
        Codex_bwrap.create_bwrap_command_args ~command:[ "/bin/true" ]
          ~policy:(Read_only { network_access = false })
          ~sandbox_policy_cwd:"/" ~command_cwd:"/" preflight_options
      with
      | Error _ -> options
      | Ok args ->
          let argv =
            Codex_bwrap.insert_as_pid_1 (bwrap_program :: args)
          in
          let err_r, err_w = Unix.pipe () in
          let pid =
            match Unix.fork () with
            | 0 ->
                Unix.dup2 err_w Unix.stderr;
                Unix.close err_r;
                Unix.close err_w;
                (try
                   Unix.execvp bwrap_program (Array.of_list argv)
                 with _ -> exit 127)
            | pid -> pid
          in
          Unix.close err_w;
          let buf = Buffer.create 1024 in
          let chunk = Bytes.create 1024 in
          let rec drain () =
            match Unix.read err_r chunk 0 1024 with
            | 0 -> ()
            | n ->
                Buffer.add_subbytes buf chunk 0 n;
                drain ()
            | exception Unix.Unix_error (Unix.EINTR, _, _) -> drain ()
          in
          drain ();
          Unix.close err_r;
          ignore (wait_for_child pid);
          if Codex_bwrap.is_proc_mount_failure (Buffer.contents buf)
          then { options with mount_proc = false }
          else options
  in
  exit_with_wait_status (run_once options)

(* ---- run_main: the helper entry point (never returns) ---- *)

let run_main () =
  let argv = Array.to_list Sys.argv in
  let args = match argv with _ :: rest -> rest | [] -> [] in
  let cmd =
    match parse_linux_sandbox_command args with
    | Ok cmd -> cmd
    | Error e when e = help_sentinel ->
        print_string help_short;
        flush stdout;
        exit 0
    | Error e when e = help_long_sentinel ->
        print_string help_long;
        flush stdout;
        exit 0
    | Error e ->
        Printf.eprintf "%s\n%!" e;
        exit 2
  in
  (* Descriptor handoffs that must be claimed before anything else:
     inner-exe-fd is closed (its presence was the dispatch proof);
     route/bundled descriptors are claimed by their stages. *)
  (match cmd.inner_exe_fd with Some fd -> close_fd fd | None -> ());
  (* Expected cwd identity (relative TMPDIR binding). *)
  (match cmd.expected_cwd_identity with
   | Some expected -> (
       try
         let st = Unix.stat "." in
         let path = Sys.getcwd () in
         let actual =
           Printf.sprintf "%d:%d" st.Unix.st_dev st.Unix.st_ino
         in
         if
           Some path <> cmd.command_cwd || expected <> actual
         then begin
           Printf.eprintf
             "working directory changed after resolving relative \
              TMPDIR\n%!";
           exit 1
         end
       with Unix.Unix_error (error, fn, _) ->
         exit_with_bwrap_build_error
           (Printf.sprintf "%s: %s" fn (Unix.error_message error)))
   | None -> ());
  (match validate_command cmd with
   | Ok () -> ()
   | Error e -> panic ~location:(validate_panic_location e) e);
  let managed_network =
    match cmd.managed_network_json with
    | None -> None
    | Some json -> (
        match parse_managed_network json with
        | Ok context -> Some context
        | Error e ->
            Printf.eprintf
              "error: invalid value '%s' for '--managed-network \
               <MANAGED_NETWORK>': %s\n\nFor more information, try \
               '--help'.\n%!"
              json e;
            exit 2)
  in
  let effective =
    match
      resolve_permission_profile
        ~sandbox_policy_cwd:cmd.sandbox_policy_cwd
        cmd.permission_profile_json
    with
    | Ok effective -> effective
    | Error e -> panic ~location:"linux-sandbox/src/linux_run_main.rs:343:77" e
  in
  if
    cmd.use_legacy_landlock
    && not (has_full_disk_write_access effective.policy)
  then
    panic ~location:"linux-sandbox/src/linux_run_main.rs:345:9"
      "filesystem-restricted execution requires bubblewrap to isolate \
       app-server sockets";
  if cmd.apply_seccomp_then_exec then
    run_inner_stage cmd effective managed_network
  else if
    has_full_disk_write_access effective.policy
    && managed_network = None
  then begin
    (try
       Codex_seccomp.apply_to_current_thread effective.policy
         ~managed_network:false ~proxy_routing:None ()
     with Unix.Unix_error (error, fn, _) ->
       panic ~location:"linux-sandbox/src/linux_run_main.rs:552:13"
         (Printf.sprintf
            "error applying Linux sandbox restrictions: %s: %s" fn
            (Unix.error_message error)));
    exec_or_panic cmd.command
  end
  else if not cmd.use_legacy_landlock then
    run_outer_stage cmd effective managed_network
  else begin
    (* Legacy mode reaches here only with full filesystem write. *)
    (try
       Codex_seccomp.apply_to_current_thread effective.policy
         ~managed_network:(managed_network <> None) ~proxy_routing:None
         ()
     with Unix.Unix_error (error, fn, _) ->
       panic ~location:"linux-sandbox/src/linux_run_main.rs:647:9"
         (Printf.sprintf
            "error applying legacy Linux sandbox restrictions: %s: %s"
            fn (Unix.error_message error)));
    exec_or_panic cmd.command
  end

(* arg0_dispatch_or_else head: bin/main calls this before any other
   startup; when the process was invoked as the sandbox helper it
   never returns, otherwise it returns unit and the normal CLI
   proceeds. *)
let dispatch_arg0 () =
  let argv = Array.to_list Sys.argv in
  match argv with
  | argv0 :: _
    when is_linux_sandbox_arg0 argv0 || is_inner_exe_fd_invocation argv ->
      run_main ()
  | _ -> ()

(* ---- run_sandboxed: in-process launcher for callers that already
   hold a legacy SandboxPolicy (tools runtime). Same containment as
   the helper outer stage; the seccomp filter is applied by the
   inner helper stage when [helper_program] is given (the codex
   binary re-executing itself), otherwise via bwrap's --seccomp fd
   until bin/main wiring lands. ---- *)

type run_result = { exit_code : int; stdout : string; stderr : string }

let read_all fd =
  let buf = Buffer.create 4096 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    match Unix.read fd chunk 0 4096 with
    | 0 -> ()
    | n ->
        Buffer.add_subbytes buf chunk 0 n;
        go ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
  in
  go ();
  Buffer.contents buf

(* Serialize a legacy SandboxPolicy as the permission-profile JSON
   the helper consumes (legacy untagged variant). *)
let permission_profile_json_of_policy = function
  | Danger_full_access -> "{\"type\":\"danger-full-access\"}"
  | Read_only { network_access } ->
      Printf.sprintf "{\"type\":\"read-only\",\"network_access\":%b}"
        network_access
  | External_sandbox { network_access } ->
      Printf.sprintf
        "{\"type\":\"external-sandbox\",\"network_access\":\"%s\"}"
        (network_access_to_string network_access)
  | Workspace_write
      { writable_roots; network_access; exclude_tmpdir_env_var;
        exclude_slash_tmp } ->
      let roots =
        String.concat ","
          (List.map (fun r -> Printf.sprintf "%S" r) writable_roots)
      in
      Printf.sprintf
        "{\"type\":\"workspace-write\",\"writable_roots\":[%s],\
         \"network_access\":%b,\"exclude_tmpdir_env_var\":%b,\
         \"exclude_slash_tmp\":%b}"
        roots network_access exclude_tmpdir_env_var exclude_slash_tmp

let run_sandboxed ?bwrap_program ?helper_program ~policy
    ~sandbox_policy_cwd ~command_cwd ?(mount_proc = true)
    ?(inherit_pid_namespace = false) command =
  let program =
    match bwrap_program with
    | Some p -> p
    | None -> (
        match Codex_bwrap.find_system_bwrap_in_path () with
        | Some p -> p
        | None -> Codex_bwrap.system_bwrap_program)
  in
  let network_mode = Codex_bwrap.network_mode_for_policy policy in
  let options =
    { Codex_bwrap.default_bwrap_options with
      mount_proc; inherit_pid_namespace; network_mode }
  in
  (* With a helper program the command inside bubblewrap is the
     inner helper stage (upstream order: bwrap filesystem view
     first, seccomp inside); without one the identical filter rides
     bwrap's --seccomp fd. *)
  let inner_command =
    match helper_program with
    | Some helper ->
        build_inner_seccomp_command ~program:helper ~sandbox_policy_cwd
          ~command_cwd:(Some command_cwd)
          ~permission_profile_json:
            (permission_profile_json_of_policy policy)
          ~managed_network_json:None ~proxy_route_spec:None command
    | None -> command
  in
  let seccomp_mode =
    if helper_program <> None then None
    else
      Codex_seccomp.mode_for_policy policy ~managed_network:false
        ~proxy_routing:None
  in
  let attempt options =
    match
      Codex_bwrap.create_bwrap_command_args ~command:inner_command
        ~policy ~sandbox_policy_cwd ~command_cwd options
    with
    | Error e -> Error e
    | Ok args ->
        let unwrapped = args = inner_command in
        let seccomp_args, seccomp_fd =
          if unwrapped then ([], None)
          else
            match seccomp_mode with
            | None -> ([], None)
            | Some mode ->
                let prog =
                  Codex_seccomp.compile_bpf
                    (Codex_seccomp.filter_for_mode mode)
                in
                let fd =
                  Codex_bwrap.move_fd_above_stdio
                    (Codex_bwrap.memfd_overlay prog)
                in
                Codex_bwrap.clear_cloexec fd;
                ([ "--seccomp"; string_of_int fd ], Some fd)
        in
        (* Inner helper identity, as in run_outer_stage: --argv0
           alias inside bubblewrap (alias-path rewrite without
           --argv0 support), alias argv0 on direct exec. *)
        let args =
          if unwrapped || helper_program = None then args
          else
            apply_inner_command_argv0_for_launcher args
              ~supports_argv0:
                (bwrap_supports_argv0 ~bundled:false program)
              ~argv0_fallback_command:
                (match helper_program with
                 | Some helper
                   when basename helper = codex_linux_sandbox_arg0 ->
                     helper
                 | _ -> current_process_argv0 ())
        in
        let argv =
          if unwrapped then
            match helper_program with
            | Some _ -> (
                match inner_command with
                | _ :: rest -> codex_linux_sandbox_arg0 :: rest
                | [] -> command)
            | None -> command
          else
            Codex_bwrap.insert_as_pid_1
              (program :: (seccomp_args @ args))
        in
        let prog =
          if unwrapped then
            match helper_program with
            | Some helper -> helper
            | None -> List.hd command
          else program
        in
        let out_r, out_w = Unix.pipe () in
        let err_r, err_w = Unix.pipe () in
        let pid =
          match Unix.fork () with
          | 0 ->
              (try Unix.chdir command_cwd with _ -> ());
              Unix.dup2 out_w Unix.stdout;
              Unix.dup2 err_w Unix.stderr;
              Unix.close out_r;
              Unix.close err_r;
              (try Unix.execvp prog (Array.of_list argv)
               with _ -> exit 127)
          | pid -> pid
        in
        Unix.close out_w;
        Unix.close err_w;
        let stdout = read_all out_r in
        let stderr = read_all err_r in
        Unix.close out_r;
        Unix.close err_r;
        (match seccomp_fd with Some fd -> close_fd fd | None -> ());
        let _, status = wait_for_child pid in
        let exit_code =
          match status with
          | Unix.WEXITED n -> n
          | Unix.WSIGNALED n -> 128 + os_signal_number n
          | Unix.WSTOPPED n -> 128 + os_signal_number n
        in
        Ok { exit_code; stdout; stderr }
  in
  match attempt options with
  | Ok r
    when options.mount_proc && r.exit_code <> 0
         && Codex_bwrap.is_proc_mount_failure r.stderr ->
      attempt { options with mount_proc = false }
  | other -> other

(* ---- satellite module surfaces/constants ---- *)

(* bazel_bwrap.rs *)
let bazel_bwrap_env_var = "CARGO_BIN_EXE_bwrap"

(* credential_file.rs / credential_file_env.rs *)
let credential_file_max_entries = 512
let credential_file_env_max_bytes = 2 * 1024 * 1024

(* managed_tcp.rs / managed_tcp_dns.rs / managed_tcp_stack.rs *)
let managed_tcp_timeout_s = 10
let managed_tcp_dns_max_names = 8192
let managed_tcp_dns_v4_base = "198.18.0.0"
let managed_tcp_stack_mtu = 1500
let managed_tcp_stack_max_flows = 128
let managed_tcp_stack_window = 32 * 1024

(* proxy_lifecycle.rs *)
let proxy_listener_message = 1

(* proxy_routing.rs *)
let host_bridge_ready = 1
let loopback_interface_name = "lo"
let proxy_handoff_timeout_s = 30

let is_proxy_env_key key =
  let lower = String.lowercase_ascii key in
  List.mem lower
    [ "http_proxy"; "https_proxy"; "all_proxy"; "no_proxy"; "ftp_proxy" ]

let default_proxy_port = function
  | "http" -> 80
  | "https" -> 443
  | "socks5" | "socks5h" -> 1080
  | _ -> 80

let is_loopback_host host =
  List.mem (String.lowercase_ascii host)
    [ "localhost"; "127.0.0.1"; "::1"; "[::1]" ]

(* tcp_net_setup.rs *)
let transparent_tcp_setup_arg = "--setup-transparent-tcp"
let resolv_conf = "/etc/resolv.conf"
let resolver_denied_message =
  "transparent TCP requires readable /etc/resolv.conf"

(* wslg.rs: duplicate distro root must be hidden/rejected *)
(* wslg.rs ensure_supported_path verbatim, including the
   canonicalized-path arm (a symlink into the alias is rejected
   too); the helper-mounts body is the verified transcription. *)
let wslg_ensure_supported_path path =
  Codex_linux_helper_mounts.wslg_ensure_supported_path path
