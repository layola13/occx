(* Sandbox integrity checks, terminal-query responder, route-report
   markers, spawn backend selection, seatbelt/windows registration.

   Upstream: codex-rs/sandboxing/src/sandbox_integrity/{mod,contents,
   finding,policy,request}.rs, codex-rs/sandboxing/src/
   terminal_queries.rs, codex-rs/sandboxing/src/linux/
   route_reports.rs, codex-rs/sandboxing/src/spawn.rs,
   codex-rs/protocol/src/sandbox.rs (SandboxOverride),
   codex-rs/sandboxing/src/{seatbelt,seatbelt_credential_files,
   seatbelt_daemon,seatbelt_scratch,windows,windows_mxc}.rs
   (registration only, P2). Baseline: openai/codex HEAD 52baeae.

   The PermissionProfile / FileSystemSandboxPolicy typed forms belong
   to the protocol line (CONTRACT section 1); [fs_policy] below is
   the entry/root projection this track consumes (entries for glob
   denials, writable roots as resolve_for_enforcement produces).
   STUB(protocol permissions.rs ReadDenyMatcher): glob matching here
   is the local-path subset (double-star / star / question over path components);
   symbolic-root expansion and scan limits stay protocol-side.
   STUB(spawn.rs): the async PTY/pipe spawn itself is the tools line
   (ococ pty_stubs/spawn_stubs engine shape); backend selection,
   request types and error wording are transcribed here.
   ococ reuse: none applicable -- ococ has no sandbox integrity
   checker or terminal-query responder (permission.ml is the
   approval popup, CONTRACT section 9). *)

open Codex_sandbox_policy

(* ---- SandboxOverride (protocol/src/sandbox.rs) ---- *)

type sandbox_override =
  | No_override (* use normal sandbox selection (default) *)
  | Escalated_sandbox_with_restrictions
      (* broaden approved filesystem access while retaining
         denied-read enforcement *)
  | Bypass_sandbox_first_attempt (* bypass on the first attempt *)

let sandbox_override_is_no_override = function
  | No_override -> true
  | Escalated_sandbox_with_restrictions | Bypass_sandbox_first_attempt ->
      false

let sandbox_override_to_string = function
  | No_override -> "no_override"
  | Escalated_sandbox_with_restrictions -> "escalated_sandbox_with_restrictions"
  | Bypass_sandbox_first_attempt -> "bypass_sandbox_first_attempt"

(* ---- finding.rs ---- *)

(* Evidence specific to the kind of containment weakness detected. *)
type integrity_finding_details =
  | Contents of { resolved_target : string }
      (* the policy permits modifying an existing file's contents *)

(* A containment dependency and the effective write grants
   responsible for a finding. *)
type integrity_finding = {
  target : string;
  write_roots : string list;
  details : integrity_finding_details;
}

(* ---- policy.rs: entry projection + glob denials ---- *)

type file_system_access_mode = Deny | Read | Write

let access_can_read = function Deny -> false | Read | Write -> true
let access_can_write = function Write -> true | Deny | Read -> false

type file_system_path =
  | Path of string
  | Glob_pattern of string
  | Special of string (* symbolic root spelling, e.g. ":root" *)

type file_system_sandbox_entry = {
  path : file_system_path;
  access : file_system_access_mode;
}

(* Projection of FileSystemSandboxPolicy after
   resolve_for_enforcement(cwd, Native): [writable_roots] is that
   result; [entries] retains the raw entries for glob denials. *)
type fs_policy = {
  entries : file_system_sandbox_entry list;
  writable_roots : writable_root list;
}

(* Glob match over absolute paths: [double-star] crosses components, [star] and
   [?] stay within one component. Byte-wise, as upstream matchers. *)
let glob_match pattern path =
  let lp = String.length pattern and ls = String.length path in
  let memo = Hashtbl.create 64 in
  let rec go i j =
    match Hashtbl.find_opt memo (i, j) with
    | Some r -> r
    | None ->
        let r =
          if i = lp then j = ls
          else if pattern.[i] = '*' && i + 1 < lp && pattern.[i + 1] = '*'
          then
            (* double-star optionally absorbs the following slash *)
            let i' = if i + 2 < lp && pattern.[i + 2] = '/' then i + 3 else i + 2 in
            go i' j || (j < ls && go i (j + 1))
          else if pattern.[i] = '*' then
            go (i + 1) j || (j < ls && path.[j] <> '/' && go i (j + 1))
          else if j >= ls then false
          else if pattern.[i] = '?' then path.[j] <> '/' && go (i + 1) (j + 1)
          else pattern.[i] = path.[j] && go (i + 1) (j + 1)
        in
        Hashtbl.replace memo (i, j) r;
        r
  in
  go 0 0

(* ReadDenyMatcher::try_new_for_local_paths, local subset: deny glob
   entries only; relative patterns resolve against [cwd]. *)
type read_deny_matcher = { deny_globs : string list }

let read_deny_matcher_of_policy policy ~cwd =
  let globs =
    List.filter_map
      (fun entry ->
        match (entry.path, entry.access) with
        | Glob_pattern pattern, Deny ->
            Some (if is_absolute pattern then pattern else join cwd pattern)
        | _ -> None)
      policy.entries
  in
  match globs with [] -> None | _ -> Some { deny_globs = globs }

let is_local_path_read_denied matcher path =
  List.exists (fun pattern -> glob_match pattern path) matcher.deny_globs

type prepared_policy = {
  roots : writable_root list;
  glob_denials : read_deny_matcher option;
}

(* prepare_policy: writable roots already resolve precedence for
   exact-path rules; the glob policy keeps only glob entries. *)
let prepare_policy policy ~cwd =
  { roots = policy.writable_roots;
    glob_denials = read_deny_matcher_of_policy policy ~cwd }

(* ---- contents.rs: FileContentsChecker ---- *)

type file_contents_checker = { policy : prepared_policy }

let resolve_existing path =
  try Ok (Some (Unix.realpath path))
  with Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
     | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let ancestors path =
  let rec go p acc =
    let parent = Filename.dirname p in
    if parent = p then p :: acc else go parent (p :: acc)
  in
  go path []

(* Rebuild for each effective policy and executor filesystem
   snapshot. Takes the prepared executor policy: symbolic roots must
   be materialized, and backend snapshot expansion of globs
   (including scan limits) must already be reflected in its entries.
   Remaining globs use policy matching. Callers must handle
   full-disk write access separately. *)
let file_contents_checker_new policy ~cwd =
  let prepared = prepare_policy policy ~cwd in
  let rec build roots = function
    | [] -> Ok { policy = { prepared with roots = List.rev roots } }
    | (root : writable_root) :: rest -> (
        match resolve_existing root.root with
        | Error e -> Error e
        | Ok None -> build roots rest
        | Ok (Some resolved_root) -> (
            let is_dir =
              try (Unix.stat resolved_root).Unix.st_kind = Unix.S_DIR
              with Unix.Unix_error (e, _, _) ->
                (* fs::metadata error propagates upstream *)
                raise (Failure (Unix.error_message e))
            in
            let root =
              if is_dir then root
              else { root with protected_metadata_names = [] }
            in
            (* Resolve existing carveouts and protected metadata
               aliases while retaining missing paths unchanged. *)
            let exclusions_input =
              root.read_only_subpaths
              @ List.map (join root.root) root.protected_metadata_names
            in
            let rec resolve_all acc = function
              | [] -> Ok (List.rev acc)
              | path :: tl -> (
                  match resolve_existing path with
                  | Error e -> Error e
                  | Ok resolved ->
                      resolve_all
                        ((match resolved with Some p -> p | None -> path)
                         :: acc)
                        tl)
            in
            match resolve_all [] exclusions_input with
            | Error e -> Error e
            | Ok exclusions ->
                build
                  ({ root with
                     root = resolved_root;
                     read_only_subpaths = exclusions }
                   :: roots)
                  rest))
  in
  try build [] prepared.roots with Failure e -> Error e

(* check: Ok None = not a finding (missing, or glob-denied);
   Error wording verbatim for the non-file case. *)
let file_contents_checker_check checker target =
  match
    (try Ok (Unix.stat target)
     with Unix.Unix_error (Unix.ENOENT, _, _) -> Error `Not_found
        | Unix.Unix_error (e, _, _) -> Error (`Os (Unix.error_message e)))
  with
  | Error `Not_found -> Ok None
  | Error (`Os e) -> Error e
  | Ok st when st.Unix.st_kind <> Unix.S_REG ->
      Error "containment dependency is not a file"
  | Ok _ -> (
      match resolve_existing target with
      | Error e -> Error e
      | Ok None -> Ok None (* canonicalize raced a deletion *)
      | Ok (Some resolved_target) ->
          (* Denying an alias does not establish protection of the
             resolved contents. *)
          if
            match checker.policy.glob_denials with
            | Some matcher -> is_local_path_read_denied matcher resolved_target
            | None -> false
          then Ok None
          else
            let write_roots =
              checker.policy.roots
              |> List.filter (fun root ->
                     writable_root_is_path_writable root resolved_target)
              |> List.map (fun root -> root.root)
            in
            if write_roots = [] then Ok None
            else
              Ok
                (Some
                   { target;
                     write_roots;
                     details = Contents { resolved_target } }))

(* ---- request.rs: SandboxIntegrityRequest ---- *)

(* The actual launcher and authorization recorded for one execution.
   [permission_profile_json] is the protocol line's profile in its
   canonical JSON spelling (opaque here, as in linux.rs argv). *)
type sandbox_integrity_request = {
  sandbox : Codex_sandbox_manager.sandbox_type;
  sandbox_override : sandbox_override;
  permission_profile_json : string;
  sandbox_policy_cwd : string;
  cwd : string;
  launcher : string option;
  env : (string * string) list;
}

let sandbox_integrity_request_of_exec_request
    (req : Codex_sandbox_manager.sandbox_exec_request) ~sandbox_override
    ~permission_profile_json =
  { sandbox = req.sandbox;
    sandbox_override;
    permission_profile_json;
    sandbox_policy_cwd = req.sandbox_policy_cwd;
    cwd = req.cwd;
    launcher =
      (match Codex_sandbox_manager.program_and_args req with
       | Some (program, _args) -> Some program
       | None -> None);
    env = req.env }

(* ---- terminal_queries.rs ---- *)

(* Each pair contains the query bytes and the response to write to
   stdin. *)
let terminal_query_responses =
  [ (* Device status report: report that the terminal is operating
       normally. *)
    ("\x1b[5n", "\x1b[0n");
    (* Window-size query: report a 24-row, 80-column text area. *)
    ("\x1b[18t", "\x1b[8;24;80t");
    (* Cursor-position report: return row 1, column 1. *)
    ("\x1b[6n", "\x1b[1;1R") ]

let terminal_max_mode_digits = 10
let terminal_max_query_bytes = terminal_max_mode_digits + 5

type terminal_query_responder = { mutable pending : string }

let terminal_query_responder_new () = { pending = "" }

(* process: returns (output, responses); stateful across chunks,
   exactly the upstream byte machine. *)
let terminal_query_process responder bytes =
  if responder.pending = "" && not (String.contains bytes '\x1b') then
    (bytes, "")
  else begin
    let output = Buffer.create (String.length bytes) in
    let responses = Buffer.create 16 in
    String.iter
      (fun byte ->
        if responder.pending = "" && byte <> '\x1b' then
          Buffer.add_char output byte
        else begin
          if byte = '\x1b' then begin
            Buffer.add_string output responder.pending;
            responder.pending <- ""
          end;
          responder.pending <- responder.pending ^ String.make 1 byte;
          let pending = responder.pending in
          let plen = String.length pending in
          if
            plen = 1 || pending = "\x1b["
            || (plen >= 2 && pending.[1] = '['
                && not (Char.code byte >= 0x40 && Char.code byte <= 0x7e)
                && plen < terminal_max_query_bytes)
          then ()
          else begin
            (match
               List.find_opt
                 (fun (query, _) -> query = pending)
                 terminal_query_responses
             with
             | Some (_, response) -> Buffer.add_string responses response
             | None ->
                 (* DEC private-mode query: report the requested mode
                    as unrecognized. ESC [ ? <mode> $ p *)
                 let mode =
                   if
                     plen >= 6 && pending.[0] = '\x1b' && pending.[1] = '['
                     && pending.[2] = '?' && pending.[plen - 2] = '$'
                     && pending.[plen - 1] = 'p'
                   then Some (String.sub pending 3 (plen - 5))
                   else None
                 in
                 (match mode with
                  | Some mode
                    when mode <> ""
                         && String.length mode <= terminal_max_mode_digits
                         && String.for_all
                              (fun c -> c >= '0' && c <= '9')
                              mode ->
                      Buffer.add_string responses "\x1b[?";
                      Buffer.add_string responses mode;
                      Buffer.add_string responses ";0$y"
                  | _ -> Buffer.add_string output pending));
            responder.pending <- ""
          end
        end)
      bytes;
    (Buffer.contents output, Buffer.contents responses)
  end

(* respond_to_terminal_queries flushes any pending partial query to
   output when the stream ends. *)
let terminal_query_flush responder =
  let pending = responder.pending in
  responder.pending <- "";
  pending

(* ---- linux/route_reports.rs ---- *)

(* Forward inner-launch decisions from short-lived helpers to the
   executor's metrics client. Marker byte -> counter tags. *)
let route_report_inner_launch_markers =
  [ ('F', "fd", "not_observed");
    ('R', "fd", "observed");
    ('P', "pathname", "not_observed") ]

let route_report_system_bwrap_markers =
  [ ('W', "modifiable"); ('S', "protected"); ('U', "unknown") ]

let route_report_counter_inner_launch = "codex.linux_sandbox.inner_launch"
let route_report_counter_system_bwrap = "codex.linux_sandbox.system_bwrap_launch"
let route_report_thread_name = "sandbox-metrics"
let route_report_buffer_bytes = 256

(* Count markers in one received chunk; only positive counts emit. *)
let route_report_count_markers buffer =
  let count marker =
    let n = ref 0 in
    String.iter (fun c -> if c = marker then incr n) buffer;
    !n
  in
  ( List.filter_map
      (fun (marker, route, changed) ->
        let n = count marker in
        if n > 0 then Some (route, changed, n) else None)
      route_report_inner_launch_markers,
    List.filter_map
      (fun (marker, access) ->
        let n = count marker in
        if n > 0 then Some (access, n) else None)
      route_report_system_bwrap_markers )

(* open(): a metrics attachment must never occupy a standard stream,
   even if the executor closed one. Returns (sender, receiver);
   the receiver thread + otel counter emission is the caller's
   (metrics client is not this track). *)
let route_reports_open () =
  let sender, receiver = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let fd_of (d : Unix.file_descr) : int = Obj.magic d in
  if fd_of sender <= 2 || fd_of receiver <= 2 then begin
    Unix.close sender;
    Unix.close receiver;
    Error "standard descriptor unavailable"
  end
  else begin
    Unix.set_nonblock sender;
    Ok (sender, receiver)
  end

(* ---- spawn.rs: types + backend selection ---- *)

(* Terminal and standard I/O options for a prepared command.
   [inherited_fds] are raw descriptor numbers (ChildFds). *)
type spawn_options = {
  tty : bool;
  stdin_open : bool;
  inherited_fds : int list;
}

type windows_sandbox_level = Disabled | Restricted_token | Elevated

(* Windows-specific inputs for an executor-native process spawn.
   TODO(anp) upstream: reconcile the Windows backend copy with the
   supplied sandbox context, preserving this launch snapshot. *)
type windows_sandbox_spawn_request = {
  permission_profile_json : string;
  workspace_roots : string list;
  windows_sandbox_level : windows_sandbox_level;
  proxy_enforced : bool;
  network_proxy_restricting_sid : string option;
  proxy_settings_mode : string;
  filesystem_overrides :
    Codex_sandbox_manager.windows_sandbox_filesystem_overrides option;
}

(* Executor-native process launch request shared by local and
   exec-server execution. *)
type spawn_request = {
  program : string;
  args : string list;
  cwd : string;
  env : (string * string) list;
  arg0 : string option;
  sandbox : Codex_sandbox_manager.sandbox_type;
  windows_sandbox : windows_sandbox_spawn_request option;
  tty : bool;
  stdin_open : bool;
  inherited_fds : int list;
}

type spawn_backend =
  | Pty (* tty: pty::spawn_process, TerminalSize::default *)
  | Pipe_stdin_open (* pipe::spawn_process *)
  | Pipe_no_stdin (* pipe::spawn_process_no_stdin *)
  | Windows_restricted_token_session

(* spawn_process selection, Linux host: the Windows arm bails with
   upstream wording off-Windows; tty spawns get the terminal-query
   responder wrapped around their output. *)
let spawn_backend_of_request req =
  if req.sandbox = Codex_sandbox_manager.Windows_restricted_token then
    Error "Windows sandbox process spawn is unavailable on this platform"
  else if req.tty then Ok Pty
  else if req.stdin_open then Ok Pipe_stdin_open
  else Ok Pipe_no_stdin

let spawn_wraps_terminal_queries req = req.tty
let spawn_tracing_name = "codex.process.spawn"

(* ---- seatbelt.rs / windows.rs registration (P2, PLAN 8-7) ---- *)

(* macOS seatbelt: profile generation + sandbox-exec invocation is
   macOS-only; registered here so the surface is not lost.
   STUB(sandboxing/src/seatbelt.rs): create_seatbelt_command_args,
   seatbelt policy text (deny default, file-read/write roots,
   network), seatbelt_credential_files.rs projection,
   seatbelt_daemon.rs socket masking, seatbelt_scratch.rs scratch
   dir handling. *)
let seatbelt_executable = "/usr/bin/sandbox-exec"
let seatbelt_platform_deferred = "macOS P2 (OCCX-057)"

(* Windows: restricted-token + MXC backends are Windows-only.
   STUB(sandboxing/src/windows.rs, windows_mxc.rs): session spawn,
   filesystem overrides application, proxy settings mode.
   Error wording on non-Windows hosts is transcribed in
   [spawn_backend_of_request] above. *)
let windows_platform_deferred = "Windows P2 (OCCX-058)"

(* bwrap crate (codex-rs/bwrap): the bundled bubblewrap binary is
   vendored C (vendor/bubblewrap) wrapped by a 45-line main that
   forwards argv to bwrap_main; build.rs compiles it when libcap is
   present. Registered wording: *)
let bwrap_crate_unavailable_panic =
  "bubblewrap is not available in this build.\n\
   Notes:\n\
   - ensure the target OS is Linux\n\
   - libcap headers must be available via pkg-config\n\
   - bubblewrap sources expected at codex-rs/vendor/bubblewrap (default)"

let bwrap_crate_non_linux_panic = "bwrap is only supported on Linux"
let bwrap_crate_argv_panic_prefix = "failed to convert argv to CString: "
let bwrap_build_sources =
  [ "bubblewrap.c"; "bind-mount.c"; "network.c"; "utils.c" ]

let bwrap_build_package_string = "bubblewrap built for Codex"
