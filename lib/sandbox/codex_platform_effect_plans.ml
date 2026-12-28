(* Platform live-effect execution semantics, round 11 (sandbox
   side): the effect order, cleanup/rollback, and observable
   outcomes behind the round-8/9/10 arms -- macOS seatbelt spawn
   live effect (OCCX-057), Windows setup helper / ACL / token /
   desktop / WFP / MXC SDK live effect (OCCX-058), the bin/main
   section-1 wiring plan (this line lands the module; bin/main
   itself is integrator-owned and NOT edited here), tree-sitter
   C grammar binding + parser.c table-extraction semantics, and
   the host error wording goldens registry.

   Nothing here forks, execs, spawns, opens a token/ACL/desktop,
   installs a WFP filter, loads a grammar, or calls a platform/
   SDK API: 12h hard rule to 2026-12-24 07:36 CST, transcription
   only, no network/login/dialogue testing, no debugging, P2
   arms never execute on this Linux host. Live effects are
   modelled as ordered effect plans over named step outcomes:
   the first failing step's wording is the whole error, steps
   after it never run, and cleanup runs in the exact upstream
   drop/rollback order. Pure machines that upstream runs
   in-process (terminal-query responder, sandbox-denial
   heuristic, shell-snapshot index, MXC first-report bits,
   bash/PowerShell lowering gates) are transcribed as executable
   OCaml so the platform pass wires real syscalls behind exact
   semantics instead of re-deriving them.

   Upstream (openai/codex 52baeae):
   - codex-rs/sandboxing/src/{spawn,launch,violation,
     terminal_queries,seatbelt,windows,windows_mxc,manager}.rs
   - codex-rs/windows-sandbox-rs/src/{lib,setup,acl,token,
     desktop,wfp,wfp_setup,wrapper,spawn_prep}.rs,
     unified_exec/{mod,backends/{elevated,legacy,
     windows_common}}.rs, bin/{setup_main,command_runner,
     managed_deny_probe}/
   - codex-rs/mxc-sandbox/src/{lib,availability,native,
     transport,windows,policy}.rs
   - codex-rs/arg0/src/lib.rs (section-1 dispatch) +
     occx/bin/main.ml current state (read-only survey)
   - codex-rs/shell-command/src/{bash,powershell}.rs,
     command_safety/powershell_tree_sitter.rs;
     apply-patch/src/invocation.rs query consumption;
     workspace tree-sitter pins in codex-rs/Cargo.toml

   Reuse (iron rule): host_platform + first_failure from
   Codex_platform_host, helper_arm from
   Codex_platform_spawn_pipeline, arg0 precedence decision +
   seatbelt argv + MXC exit codes + wording catalog from
   Codex_platform_exec, allowed named kinds from
   Codex_shell_lowering. ococ check: ococ has no seatbelt/
   windows/MXC/WFP/tree-sitter code (pty.ml/tool_bash.ml/
   spawn_stubs.c carry opencode semantics, CONTRACT section
   6); no ococ body is carried over. *)

module H = Codex_platform_host
module L = Codex_platform_spawn_pipeline
module E = Codex_platform_exec
module S = Codex_shell_lowering

type host_platform = H.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

let first_failure = H.first_failure

(* ================================================================= *)
(* 0. Live-effect plan model                                         *)
(*    Upstream host code is `?`-chained with RAII drops: a step     *)
(*    failure short-circuits, already-acquired resources drop in     *)
(*    reverse acquisition order, and a committed transaction is     *)
(*    never rolled back. Every plan below is data in that shape.    *)
(* ================================================================= *)

type effect_step = {
  fx_name : string; (* upstream call / phase name *)
  fx_acquires : string option; (* resource held after success *)
  fx_cleanup : string option; (* drop/rollback action for it *)
  fx_wording : string; (* error template if this step fails *)
}

type effect_outcome =
  | Effect_committed of string list (* steps that ran, in order *)
  | Effect_failed of {
      failed_step : string;
      error : string;
      ran : string list; (* steps before the failure *)
      cleanup : string list; (* reverse-order cleanup actions *)
    }

let fx ?acquires ?cleanup ~wording name =
  { fx_name = name; fx_acquires = acquires; fx_cleanup = cleanup;
    fx_wording = wording }

(* Run a plan over named outcomes: [outcomes] pairs a step name
   with Ok () or Error wording; steps absent from the list
   succeed. First failure wins; cleanup is the reverse of the
   cleanups of steps that already succeeded (RAII drop order);
   the failing step itself acquires nothing. *)
let run_effect_plan plan outcomes =
  let rec go ran cleanups = function
    | [] -> Effect_committed (List.rev ran)
    | step :: rest -> (
        match List.assoc_opt step.fx_name outcomes with
        | Some (Error error) ->
            Effect_failed
              { failed_step = step.fx_name; error;
                ran = List.rev ran; cleanup = cleanups }
        | _ ->
            let cleanups =
              match step.fx_cleanup with
              | Some c -> c :: cleanups
              | None -> cleanups
            in
            go (step.fx_name :: ran) cleanups rest)
  in
  go [] [] plan

let effect_plan_names plan = List.map (fun s -> s.fx_name) plan

(* ================================================================= *)
(* 1. macOS seatbelt spawn live effect (OCCX-057)                    *)
(*    sandboxing/src/seatbelt.rs prepare + spawn.rs plain spawn +   *)
(*    launch.rs WrappedSandboxCommand exits. The seatbelt arm has   *)
(*    NO session object: transform rewrites argv to                 *)
(*    /usr/bin/sandbox-exec -p <policy> -D.. -- <command>, then     *)
(*    the ordinary pty/pipe spawn runs it. Enforcement is the       *)
(*    kernel profile installed by sandbox-exec before exec of the    *)
(*    workload; there is no parent-side handshake, no ready pipe,    *)
(*    and a policy-compile failure surfaces as the child's own       *)
(*    exit + stderr, not a spawn error.                             *)
(* ================================================================= *)

let seatbelt_live_effect_plan =
  [ fx ~wording:"seatbelt sandbox is only available on macOS"
      "check cfg(target_os = macos) else SeatbeltUnavailable";
    fx ~wording:"failed to prepare Seatbelt sandbox: {message}"
      "Seatbelt::prepare: profile kind by operation (mem::take command)";
    fx ~wording:"failed to prepare Seatbelt sandbox: {message}"
      "build policy sections + path parameters (round-10 builders)";
    fx ~wording:"missing program for process spawn"
      "WrappedSandboxCommand::spawn: program_and_args";
    fx ~wording:"invalid process cwd"
      "cwd PathUri -> absolute path";
    fx ~acquires:"SpawnedProcess (pty or pipe session)"
      ~cleanup:"drop session: close writer, reap child"
      ~wording:"{io error from pty/pipe spawn}"
      "spawn_process plain arm: /usr/bin/sandbox-exec argv";
    fx ~wording:"(none: tty only)"
      "tty: respond_to_terminal_queries wraps stdout_rx" ]

(* spawn.rs dispatch matrix, shared by every backend. The
   WindowsRestrictedToken arm is checked FIRST and never falls
   through to the plain arms; seatbelt/linux/none/MXC all take
   the plain arms because argv already carries enforcement. *)
type spawn_arm =
  | Spawn_windows_session (* restricted-token, windows only *)
  | Spawn_pty (* tty *)
  | Spawn_pipe_stdin_open
  | Spawn_pipe_no_stdin

let spawn_arm ~sandbox_is_windows_restricted_token ~tty ~stdin_open =
  if sandbox_is_windows_restricted_token then Spawn_windows_session
  else if tty then Spawn_pty
  else if stdin_open then Spawn_pipe_stdin_open
  else Spawn_pipe_no_stdin

let spawn_arm_name = function
  | Spawn_windows_session -> "spawn_windows_sandbox_session_for_level"
  | Spawn_pty -> "codex_utils_pty::pty::spawn_process (TerminalSize::default)"
  | Spawn_pipe_stdin_open -> "codex_utils_pty::pipe::spawn_process"
  | Spawn_pipe_no_stdin -> "codex_utils_pty::pipe::spawn_process_no_stdin"

(* spawn.rs Windows arm first-failure order (wording verbatim).
   timeout_ms is hard-coded None on this path; overrides default
   to empty slices / false, never to workspace roots. *)
let spawn_windows_arm_steps =
  [ ("windows_sandbox request present", "missing Windows sandbox spawn request");
    ("find_codex_home", "windows sandbox: failed to resolve codex_home");
    ("program to_str", "Windows sandbox program path is not UTF-8");
    ( "spawn_windows_sandbox_session_for_level",
      "{session error, finish_spawn maps tty responder}" ) ]

let spawn_off_windows_error =
  "Windows sandbox process spawn is unavailable on this platform"

(* Inherited-fd merge (launch.rs spawn): request attached_fds are
   APPENDED after caller inherited fds into a fresh vector; with
   no attachments the caller's ChildFds passes through untouched
   (borrowed, not copied). *)
let merge_inherited_fds ~caller ~attached =
  if attached = [] then caller else caller @ attached

(* ---- terminal_queries.rs: bounded query responder, exact ---- *)
(* Each pair: query bytes -> response written to child stdin.
   The responder is a byte machine over stdout chunks: pending
   holds a partial escape sequence across chunks; a fresh ESC
   flushes pending to output before starting a new sequence;
   matched queries are REMOVED from output and answered;
   DEC private-mode queries ESC[?{digits}$p (1..10 digits) are
   answered ESC[?{digits};0$y (mode unrecognized); anything else
   passes through verbatim. At EOF pending flushes to output.
   Channel capacity 128; writer is a Weak sender -- if the
   session writer is gone, responses drop silently. *)

let terminal_query_responses =
  [ ("\x1b[5n", "\x1b[0n"); (* device status: operating normally *)
    ("\x1b[18t", "\x1b[8;24;80t"); (* window size: 24x80 *)
    ("\x1b[6n", "\x1b[1;1R") (* cursor position: row 1 col 1 *) ]

let terminal_max_mode_digits = 10
let terminal_max_query_bytes = terminal_max_mode_digits + 5
let terminal_channel_capacity = 128

type terminal_responder = { mutable tq_pending : string }

let terminal_responder_new () = { tq_pending = "" }

let tq_is_final_byte c =
  let code = Char.code c in
  code >= 0x40 && code <= 0x7e

(* One chunk in, (output, responses) out; pending persists. *)
let terminal_responder_process state bytes =
  if state.tq_pending = "" && not (String.contains bytes '\x1b') then
    (bytes, "")
  else begin
    let output = Buffer.create (String.length bytes) in
    let responses = Buffer.create 16 in
    let pending = ref state.tq_pending in
    let flush_pending () =
      Buffer.add_string output !pending;
      pending := ""
    in
    String.iter
      (fun byte ->
        if !pending = "" && byte <> '\x1b' then Buffer.add_char output byte
        else begin
          if byte = '\x1b' then flush_pending ();
          pending := !pending ^ String.make 1 byte;
          let p = !pending in
          let keep_waiting =
            String.length p = 1 || p = "\x1b["
            || (String.length p >= 2 && p.[1] = '['
                && not (tq_is_final_byte byte)
                && String.length p < terminal_max_query_bytes)
          in
          if not keep_waiting then begin
            match List.assoc_opt p terminal_query_responses with
            | Some response ->
                Buffer.add_string responses response;
                pending := ""
            | None ->
                let n = String.length p in
                if
                  n >= 6 && p.[0] = '\x1b' && p.[1] = '[' && p.[2] = '?'
                  && p.[n - 2] = '$' && p.[n - 1] = 'p'
                  && n - 5 <= terminal_max_mode_digits
                  && (let ok = ref true in
                      for i = 3 to n - 3 do
                        if p.[i] < '0' || p.[i] > '9' then ok := false
                      done;
                      !ok)
                then begin
                  Buffer.add_string responses "\x1b[?";
                  Buffer.add_string responses (String.sub p 3 (n - 5));
                  Buffer.add_string responses ";0$y";
                  pending := ""
                end
                else flush_pending ()
          end
        end)
      bytes;
    state.tq_pending <- !pending;
    (Buffer.contents output, Buffer.contents responses)
  end

let terminal_responder_finish state =
  let rest = state.tq_pending in
  state.tq_pending <- "";
  rest

(* ---- violation.rs: sandbox-denial heuristic, exact ---- *)
(* Backend names are telemetry spellings, not SandboxType names.
   Detection order: None never denies; filesystem keyword scan
   over stderr, then stdout, then aggregated (first section with
   a hit wins; within a section, keyword table order wins, not
   position); only then the unix SIGSYS special case (128+31),
   linux backend only, with no output attached. Exit 0 never
   denies. record() logs only when the caller opts in. *)

type denial_backend =
  | Deny_none
  | Deny_seatbelt
  | Deny_linux
  | Deny_windows
  | Deny_windows_mxc

let denial_backend_name = function
  | Deny_none -> None
  | Deny_seatbelt -> Some "seatbelt"
  | Deny_linux -> Some "linux_sandbox"
  | Deny_windows -> Some "windows_sandbox"
  | Deny_windows_mxc -> Some "windows_mxc"

let sandbox_denied_keywords =
  [ ("operation not permitted", "operation_not_permitted");
    ("permission denied", "permission_denied");
    ("read-only file system", "read_only_file_system");
    ("seccomp", "policy_denied"); ("sandbox", "policy_denied");
    ("landlock", "policy_denied");
    ("failed to write file", "failed_to_write_file") ]

let exit_code_signal_base = 128
let sigsys_number = 31 (* libc::SIGSYS on Linux *)

let lowercase = String.lowercase_ascii

let contains_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else begin
    let found = ref false in
    let i = ref 0 in
    while (not !found) && !i + nn <= hn do
      if String.sub hay !i nn = needle then found := true else incr i
    done;
    !found
  end

let filesystem_reason ~exit_code ~stderr ~stdout ~aggregated =
  if exit_code = 0 then None
  else
    let sections = [ stderr; stdout; aggregated ] in
    let rec scan = function
      | [] -> None
      | section :: rest -> (
          let lower = lowercase section in
          match
            List.find_opt
              (fun (needle, _) -> contains_sub lower needle)
              sandbox_denied_keywords
          with
          | Some (_, reason) -> Some (reason, section)
          | None -> scan rest)
    in
    scan sections

type sandbox_denial = {
  denial_backend : string;
  denial_reason : string;
  denial_output : string option;
}

let detect_denial backend ~exit_code ~stderr ~stdout ~aggregated =
  match denial_backend_name backend with
  | None -> None
  | Some name -> (
      match filesystem_reason ~exit_code ~stderr ~stdout ~aggregated with
      | Some (reason, output) ->
          Some
            { denial_backend = name; denial_reason = reason;
              denial_output = Some output }
      | None ->
          if
            backend = Deny_linux
            && exit_code = exit_code_signal_base + sigsys_number
          then
            Some
              { denial_backend = name; denial_reason = "sigsys";
                denial_output = None }
          else None)

(* Executor-managed variant: text only, no backend, no SIGSYS. *)
let is_likely_executor_managed_denied ~exit_code ~stderr ~stdout ~aggregated =
  filesystem_reason ~exit_code ~stderr ~stdout ~aggregated <> None

let denial_path_markers =
  [ ": operation not permitted"; ": permission denied";
    ": read-only file system" ]

let trim_chars s chars =
  let n = String.length s in
  let lo = ref 0 and hi = ref (n - 1) in
  while !lo < n && String.contains chars s.[!lo] do
    incr lo
  done;
  while !hi >= !lo && String.contains chars s.[!hi] do
    decr hi
  done;
  if !hi < !lo then "" else String.sub s !lo (!hi - !lo + 1)

(* extract_denied_path_from_text: per line, per marker, the
   first ':' whose suffix case-insensitively equals the marker;
   candidate is text before it, after the last ": " if any,
   trimmed of whitespace then quotes; only /, ./, ../ prefixes
   count as paths. *)
let extract_denied_path text =
  let lines = String.split_on_char '\n' text in
  let find_in_line line =
    let rec try_markers = function
      | [] -> None
      | marker :: rest -> (
          let mlen = String.length marker in
          let llen = String.length line in
          let rec find_colon i =
            if i >= llen then None
            else if
              line.[i] = ':' && i + mlen <= llen
              && lowercase (String.sub line i mlen) = marker
            then Some i
            else find_colon (i + 1)
          in
          match find_colon 0 with
          | None -> try_markers rest
          | Some idx ->
              let prefix = String.sub line 0 idx in
              let candidate =
                match
                  let rec last_sep i =
                    if i + 1 >= String.length prefix then None
                    else if prefix.[i] = ':' && prefix.[i + 1] = ' ' then
                      match last_sep (i + 1) with
                      | Some j -> Some j
                      | None -> Some i
                    else last_sep (i + 1)
                  in
                  last_sep 0
                with
                | Some j ->
                    String.sub prefix (j + 2)
                      (String.length prefix - j - 2)
                | None -> prefix
              in
              let candidate =
                trim_chars (trim_chars candidate " \t\r") "\"'"
              in
              if
                String.length candidate > 0
                && (candidate.[0] = '/'
                    || (String.length candidate >= 2
                        && String.sub candidate 0 2 = "./")
                    || (String.length candidate >= 3
                        && String.sub candidate 0 3 = "../"))
              then Some candidate
              else try_markers rest)
    in
    try_markers denial_path_markers
  in
  let rec go = function
    | [] -> None
    | line :: rest -> (
        match find_in_line line with
        | Some _ as hit -> hit
        | None -> go rest)
  in
  go lines

let denial_record_line denial =
  let path =
    match denial.denial_output with
    | Some output -> (
        match extract_denied_path output with
        | Some p -> p
        | None -> "unknown")
    | None -> "unknown"
  in
  Printf.sprintf
    "recorded sandbox violation: resource=filesystem backend=%s \
     reason=%s path=%s"
    denial.denial_backend denial.denial_reason path

let network_denial_record_template =
  "recorded sandbox violation: resource=network \
   backend=managed_network_proxy protocol={protocol} host={host} \
   port={port:?} reason={reason} method={method:?} mode={mode:?} \
   client={client:?} decision={decision:?} source={source:?}"

(* ---- launch.rs WrappedSandboxCommand exits, exact ---- *)

let wrapped_native_empty_argv_error = "argv must not be empty"
let wrapped_native_empty_argv_kind = "InvalidInput"
let wrapped_windows_session_refusal =
  "a native Windows sandbox requires its session launcher"
let wrapped_windows_session_refusal_kind = "Unsupported"
let wrapped_empty_command_error = "sandbox command is empty"
let wrapped_spawn_cwd_error = "invalid process cwd"
let wrapped_spawn_program_error = "missing program for process spawn"

(* native(): inner_arg_count = argv.len(), sandbox None, level
   Disabled, profile Disabled, override NoOverride, cwd doubles
   as sandbox_policy_cwd, no network, no attached fds. *)
let wrapped_native_facts =
  [ "inner_arg_count = argv length (snapshot suffix bound)";
    "sandbox = None, windows level Disabled, profile Disabled";
    "sandbox_override = NoOverride; network = None";
    "sandbox_policy_cwd = cwd (same PathUri clone)";
    "windows_session = None; attached_fds = []" ]

(* shell_script_index: windows backends never snapshot (native
   session or env-encoded workload); expected must be 3..=
   inner_arg_count and an exact SUFFIX of the full command (a
   suffix reaching into the launcher prefix still matches only
   if it equals the submitted invocation -- prefix_len is
   whatever precedes it); cwd must convert to a native path;
   result is prefix_len + 2 (the script slot after shell+flag).
   Capture replaces ONLY that slot, env_clear + request env,
   arg0 on unix; replay borrows (flag, script, env) mutably. *)
type snapshot_backend =
  | Snap_none
  | Snap_seatbelt
  | Snap_linux
  | Snap_windows_token
  | Snap_windows_mxc

let shell_script_index ~backend ~command ~inner_arg_count ~expected
    ~cwd_convertible =
  match backend with
  | Snap_windows_token | Snap_windows_mxc -> None
  | Snap_none | Snap_seatbelt | Snap_linux ->
      let elen = List.length expected in
      let clen = List.length command in
      if elen < 3 || elen > inner_arg_count || elen > clen then None
      else begin
        let prefix = List.filteri (fun i _ -> i < clen - elen) command in
        let suffix = List.filteri (fun i _ -> i >= clen - elen) command in
        if suffix <> expected || not cwd_convertible then None
        else Some (List.length prefix + 2)
      end

let snapshot_capture_facts =
  [ "replace only command[index]; keep launcher prefix and tail";
    "current_dir = native cwd; env_clear then request env";
    "unix: attach_fds + arg0 when present";
    "replay: mutable (flag, script, env) triple, no copy" ]

(* into_command_request refuses iff a windows session is stored
   (any backend spelling); into_direct_command refuses iff
   sandbox is WindowsRestrictedToken, then empty-command check,
   then builds Command (attach_fds + arg0 unix, env_clear). *)
let into_command_request_decision ~has_windows_session =
  if has_windows_session then Error wrapped_windows_session_refusal
  else Ok "request as-is"

let into_direct_command_decision ~is_windows_restricted_token ~command =
  if is_windows_restricted_token then Error wrapped_windows_session_refusal
  else if command = [] then Error wrapped_empty_command_error
  else Ok "Command::new(program) env_clear + envs, cwd native"

(* PreparedLaunchPolicy::resolve decision order. Only the
   lexical expansion is cacheable (HelperPolicyKey); env
   binding, runtime grants, aliases, enforcement re-run per
   request. Empty workspace list stays empty even with
   :workspace_roots in policy. *)
let prepared_policy_resolve_steps =
  [ "is_file_system_helper from operation variant";
    "linux binding gate: explicit LinuxSeccomp, or platform+linux";
    "roots None: helper or runtime-readable paths -> InvalidInput \
     \"runtime read access requires explicit workspace roots\"";
    "roots None + managed restricted: bind linux env in place";
    "roots Some: native_path policy cwd, then each workspace root \
     (\"invalid sandbox policy cwd/workspace root: {err}\")";
    "expand: native_path every Path entry first \
     (\"invalid sandbox permission path: {err}\"), then \
     materialize_project_roots_with_workspace_roots";
    "helper: LRU cache try_get_or_insert_with_key (poison -> \
     into_inner), clone cached policy";
    "bind linux env AFTER materialization, before helper grants \
     (freeze rules before trusted-path test)";
    "helper: record permission_entries span; push :minimal Read \
     unless full-disk read or already present";
    "helper: push Read entry per runtime-readable path not \
     already can_read (windows helper-drive coverage)";
    "helper non-linux: normalize root aliases; windows: bind \
     cwd-relative deny-read globs; profile = restricted network";
    "command: with_additional_readable_roots(cwd, runtime paths), \
     enforcement + network preserved" ]

(* HelperPolicyKey equality is spelling-sensitive beyond PathUri
   equality: roots compare as OsStr, Path entries compare
   encoded_path; hash mirrors exactly those fields (source,
   encoded paths in entry order, roots len, root OsStrs). *)
let helper_policy_key_eq ~source_eq ~roots_a ~roots_b ~encoded_a ~encoded_b =
  source_eq && roots_a = roots_b && encoded_a = encoded_b

let helper_policy_key_hash_fields =
  [ "source policy"; "encoded_path of each Path entry, entry order";
    "roots length"; "each root as OsStr" ]

(* bind_windows_cwd_relative_deny_read_globs: only Deny glob
   entries that are neither home-relative (~/, ~\) nor parseable
   as a Windows path URI get joined onto policy cwd; join
   failure is InvalidInput. Golden table from the upstream
   test (cwd C:\policy\checkout). *)
let windows_deny_glob_binding_goldens =
  [ ("~", "~"); ("~/", "~/"); ("~\\", "~\\");
    ("~/private/*.env", "~/private/*.env");
    ("~\\private\\*.env", "~\\private\\*.env");
    ("hidden/*.env", "C:\\policy\\checkout\\hidden\\*.env");
    ("~someone/private", "C:\\policy\\checkout\\~someone\\private");
    ("D:/absolute/*.env", "D:/absolute/*.env") ]

let windows_deny_glob_bind_decision ~is_deny ~is_glob ~home_relative
    ~parses_as_windows_path =
  is_deny && is_glob && (not home_relative) && not parses_as_windows_path

(* normalize_helper_policy_root_aliases: Path entries that
   convert natively get rewritten; macOS normalize_system_aliases
   errors as "failed to normalize {path}: {err}" keeping kind;
   other non-linux: top-level ancestor canonicalize preserving
   symlinks, first existing ancestor whose canonical form
   differs wins, suffix re-joined; windows logs alias_ms. *)
let normalize_alias_error ~path ~err =
  Printf.sprintf "failed to normalize %s: %s" path err

let native_path_error ~field ~err =
  Printf.sprintf "invalid %s: %s" field err

let runtime_read_roots_error =
  "runtime read access requires explicit workspace roots"

(* ================================================================= *)
(* 2. Windows setup helper live effect (OCCX-058)                    *)
(*    windows-sandbox-rs/src/{setup,lib}.rs + bin/setup_main,       *)
(*    bin/command_runner, bin/managed_deny_probe. Off-Windows the   *)
(*    three helper binaries panic with fixed wording (compiled      *)
(*    everywhere, never a graceful error); on Windows setup_main    *)
(*    is a one-line forwarder to setup_helper_main.                 *)
(* ================================================================= *)

let setup_version = 5
let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"
let setup_exe_filename = "codex-windows-sandbox-setup.exe"
let error_cancelled = 1223 (* ERROR_CANCELLED: UAC decline *)
let security_builtin_domain_rid = 0x20
let domain_alias_rid_admins = 0x220

let helper_bin_off_windows_panics =
  [ ("codex-windows-sandbox-setup", "codex-windows-sandbox-setup is Windows-only");
    ("codex-command-runner", "codex-command-runner is Windows-only");
    ( "codex-windows-managed-deny-probe",
      "codex-windows-managed-deny-probe is Windows-only" ) ]

(* Setup directory layout under codex_home (setup.rs path fns). *)
let sandbox_dir_name = ".sandbox"
let sandbox_bin_dir_name = "bin"
let sandbox_secrets_dir_name = "secrets"

let setup_paths ~codex_home =
  [ ("sandbox_dir", codex_home ^ "\\.sandbox");
    ("sandbox_bin_dir", codex_home ^ "\\.sandbox\\bin");
    ("sandbox_secrets_dir", codex_home ^ "\\.sandbox\\secrets") ]

(* run_setup_singleflight: concurrent same-key callers share ONE
   execution; waiters receive a clone of the leader's result
   (error message re-wrapped as anyhow!(message)); a flight that
   completes with no result is its own error. The leader runs
   outside the registry lock; the entry is removed before
   waiters wake, so a later caller starts a fresh flight. *)
let setup_singleflight_no_result_error =
  "setup flight completed without a result"

let setup_singleflight_facts =
  [ "key = setup request identity string; one leader per key";
    "waiters block on the flight, never run setup themselves";
    "shared error: message cloned, original chain not shared";
    "registry entry removed before wake; next caller re-flights" ]

(* is_elevated: CheckTokenMembership against BUILTIN\\Administrators
   (S-1-5-32-544); API failure wording keeps GetLastError raw. *)
let check_token_membership_error code =
  Printf.sprintf "CheckTokenMembership failed: %d" code

let administrators_sid = "S-1-5-32-544"

(* Elevated setup live-effect plan: UAC cancel (1223) is a
   distinct outcome from setup failure; the marker/users files
   are verified AFTER the helper exits, never trusted from exit
   code alone; a stale error report is cleared before launch so
   verify cannot read a previous run's failure. *)
let windows_setup_effect_plan =
  [ fx ~acquires:"setup mutex (acquire_sandbox_setup_lock)"
      ~cleanup:"release setup mutex"
      ~wording:"timed out waiting for sandbox setup mutex after {ms} ms"
      "acquire setup mutex";
    fx ~wording:"setup flight completed without a result"
      "singleflight join-or-lead";
    fx ~wording:"CheckTokenMembership failed: {code}"
      "is_elevated probe";
    fx ~wording:"{setup error report cleared}"
      "clear stale setup error report";
    fx ~acquires:"elevated setup helper process"
      ~cleanup:"wait helper, close process/thread handles"
      ~wording:"{ShellExecuteEx/runas error; 1223 = user cancelled}"
      "launch codex-windows-sandbox-setup.exe elevated (payload b64)";
    fx ~wording:"{code}: {message} (SetupFailure from error report)"
      "verify_setup_completed: marker + users + version";
    fx ~wording:"open daily sandbox log"
      "open daily sandbox log writer" ]

let setup_uac_cancelled_is_distinct = true

(* Offline proxy settings env keys (setup.rs): ports parse from
   CODEX_WINDOWS_SANDBOX_PROXY_PORTS, local binding from
   CODEX_NETWORK_ALLOW_LOCAL_BINDING; loopback URL port extraction
   only accepts loopback hosts. *)
let allow_local_binding_env_key = "CODEX_NETWORK_ALLOW_LOCAL_BINDING"
let proxy_ports_env_key = "CODEX_WINDOWS_SANDBOX_PROXY_PORTS"

let parse_proxy_ports_env value =
  String.split_on_char ',' value
  |> List.filter_map (fun part ->
         let part = trim_chars part " \t" in
         match int_of_string_opt part with
         | Some p when p > 0 && p <= 65535 -> Some p
         | _ -> None)

(* command_runner (elevated runner child) main order: parse
   --pipe-in=/--pipe-out= (unknown args ignored, last wins),
   open BOTH pipes under OwnedWinHandle guards before taking
   ownership into File (second-open failure cannot leak the
   first handle), read spawn request, spawn child, send
   SpawnReady{process_id}, then output-reader threads. Errors
   before SpawnReady are reported as framed Error with stage;
   the process still returns Err (nonzero exit) after sending. *)
let runner_no_pipe_in_error = "runner: no pipe-in provided"
let runner_no_pipe_out_error = "runner: no pipe-out provided"
let runner_spawn_ready_lock_error =
  "runner spawn_ready write failed: pipe_write lock poisoned"

type runner_error_stage =
  | Runner_read_spawn_request
  | Runner_spawn_child
  | Runner_write_spawn_ready

let runner_error_stage_name = function
  | Runner_read_spawn_request -> "ReadSpawnRequest"
  | Runner_spawn_child -> "SpawnChild"
  | Runner_write_spawn_ready -> "WriteSpawnReady"

let runner_main_steps =
  [ "parse --pipe-in=/--pipe-out= (last wins, unknown ignored)";
    "missing pipe-in bails before pipe-out check";
    "open pipe-in FILE_GENERIC_READ under guard";
    "open pipe-out FILE_GENERIC_WRITE under guard";
    "transfer both handles into File (guard into_raw)";
    "read_spawn_request; error -> framed Error(ReadSpawnRequest)";
    "spawn_ipc_process; error -> framed Error(SpawnChild, win32 code)";
    "write SpawnReady{GetProcessId}; error -> Error(WriteSpawnReady)";
    "spawn stdout reader thread; stderr reader iff handle valid";
    "stdin/resize/exit forwarding loop until child exit" ]

let runner_parse_pipes args =
  let find prefix =
    List.fold_left
      (fun acc arg ->
        let plen = String.length prefix in
        if String.length arg >= plen && String.sub arg 0 plen = prefix
        then Some (String.sub arg plen (String.length arg - plen))
        else acc)
      None args
  in
  (find "--pipe-in=", find "--pipe-out=")

(* managed_deny_probe: test-only oracle binary. Env names four
   paths; allowed read must trim to ALLOW-CONTROL, allowed
   import must load, denied read/import must fail WITH access
   denied (other errors are probe failure 21, unexpected
   success prints UNEXPECTED_SUCCESS and exits 20 at the end).
   Missing env is exit 21 before any probe runs. *)
let deny_probe_env_keys =
  [ "CODEX_WINDOWS_ALLOWED_TEXT"; "CODEX_WINDOWS_DENIED_TEXT";
    "CODEX_WINDOWS_ALLOWED_MODULE"; "CODEX_WINDOWS_DENIED_MODULE" ]

let deny_probe_exit_probe_failure = 21
let deny_probe_exit_unexpected_success = 20
let deny_probe_allow_control = "ALLOW-CONTROL"

let deny_probe_output_lines =
  [ "allowed-read:OK"; "allowed-import:OK"; "denied-read:DENIED";
    "denied-import:DENIED"; "denied-read:UNEXPECTED_SUCCESS";
    "denied-import:UNEXPECTED_SUCCESS" ]

let deny_probe_missing_env_error key =
  Printf.sprintf "managed deny probe is missing %s" key

(* unified_exec session dispatch (mod.rs): Elevated level goes
   to the elevated backend with ALL fields; any other level
   refuses managed networking first, then restricting SID, then
   legacy with read/write overrides DROPPED (legacy signature
   has no such parameters -- the drop is silent by design).
   The public elevated entry forces proxy_settings_mode =
   Reconcile; legacy/elevated public entries pass desktop None. *)
type windows_level = Level_disabled | Level_restricted_token | Level_elevated

let unified_exec_dispatch ~level ~proxy_enforced ~has_restricting_sid =
  match level with
  | Level_elevated -> Ok "elevated backend (all fields, desktop threaded)"
  | Level_disabled | Level_restricted_token ->
      if proxy_enforced then
        Error "managed networking requires the elevated Windows sandbox backend"
      else if has_restricting_sid then
        Error
          "network proxy restricting SID requires the elevated Windows \
           sandbox backend"
      else Ok "legacy backend (read/write overrides dropped)"

let unified_exec_facts =
  [ "spawn_for_level = with_desktop None";
    "public elevated forces WindowsSandboxProxySettingsMode::Reconcile";
    "legacy refusal order: proxy_enforced, then restricting SID";
    "timeout_ms threaded to both backends on session path" ]

(* Capture wait loop (lib.rs windows_impl): no cancellation ->
   single WaitForSingleObject(timeout or INFINITE), 0x102 =
   WAIT_TIMEOUT; with cancellation -> 50ms poll slices, cancel
   checked BEFORE each wait, deadline checked before slicing,
   slice = min(remaining, 50ms). Any non-timeout wait result
   (including WAIT_FAILED) reads as Exited. *)
let wait_timeout_code = 0x102
let wait_poll_slice_ms = 50

type wait_outcome = Wait_exited | Wait_timed_out | Wait_cancelled

let wait_slice_ms ~remaining_ms =
  match remaining_ms with
  | None -> wait_poll_slice_ms
  | Some remaining -> min remaining wait_poll_slice_ms

let wait_loop_decision ~has_cancellation ~cancelled ~remaining_ms
    ~wait_result =
  if not has_cancellation then
    if wait_result = wait_timeout_code then Wait_timed_out else Wait_exited
  else if cancelled then Wait_cancelled
  else if remaining_ms = Some 0 then Wait_timed_out
  else if wait_result = wait_timeout_code then
    (* continue polling: represented as TimedOut only at deadline;
       caller re-enters. This decision fn reports the slice. *)
    Wait_timed_out
  else Wait_exited

(* setup_stdio_pipes: three CreatePipe pairs in stdin, stdout,
   stderr order, THEN inherit flags on in_r, out_w, err_w (the
   child ends) in that order; any failure returns raw OS error
   and already-created handles leak (upstream has no guard
   here -- registered as-is, do not "fix" silently). *)
let stdio_pipe_setup_steps =
  [ "CreatePipe stdin (in_r, in_w)"; "CreatePipe stdout (out_r, out_w)";
    "CreatePipe stderr (err_r, err_w)";
    "SetHandleInformation in_r INHERIT";
    "SetHandleInformation out_w INHERIT";
    "SetHandleInformation err_w INHERIT" ]

let stdio_pipe_failure_leaks_handles = true

(* Cancellation token: predicate Arc, Debug is non-exhaustive
   (no predicate leak); provisioning settings deny unknown
   fields on deserialize. *)
let cancellation_token_facts =
  [ "Arc<dyn Fn() -> bool + Send + Sync>; is_cancelled calls through";
    "Debug: finish_non_exhaustive, predicate never printed";
    "WindowsSandboxProvisioningSettings: deny_unknown_fields";
    "provisioning fields: proxy_ports Vec<u16>, allow_local_binding bool" ]

(* spawn_prep legacy refusals (wording verbatim). *)
let spawn_prep_wording =
  [ "workspace-write sandbox has no writable root capability SIDs";
    "readonly capability SID string missing" ]

let spawn_prep_create_deny_write_error path =
  Printf.sprintf "create deny-write path %s" path

(* ================================================================= *)
(* 3. Windows ACL / token / desktop / WFP live effect (OCCX-058)     *)
(* ================================================================= *)

(* acl.rs constants + error shape. acl_api_result is the single
   funnel: ERROR_SUCCESS ok, else "{operation} failed for
   {path}: {code}" with the raw Win32 code decimal. *)
let acl_object_inherit_ace_flag = 0x01
let acl_inherit_only_ace = 0x08
let acl_inherited_ace = 0x10
let acl_access_allowed_ace_type = 0
let acl_access_denied_ace_type = 1
let acl_generic_read_mask = 0x8000_0000
let acl_generic_write_mask = 0x4000_0000
let acl_generic_execute_mask = 0x2000_0000
let acl_generic_all_mask = 0x1000_0000
let acl_deny_access = 3 (* DENY_ACCESS for SetEntriesInAcl *)
let acl_container_inherit_ace = 0x2
let acl_object_inherit_ace = 0x1

let trusted_installer_sid =
  "S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464"

let acl_api_error ~operation ~path ~code =
  if code = 0 then Ok ()
  else Error (Printf.sprintf "%s failed for %s: %d" operation path code)

(* STANDARD_USER_MUTATION_MASK = FILE_WRITE_DATA | APPEND_DATA |
   WRITE_EA | WRITE_ATTRIBUTES | DELETE | FILE_DELETE_CHILD |
   WRITE_DAC | WRITE_OWNER. WRITE_ALLOW_MASK grants DELETE on
   inheriting descendants instead of FILE_DELETE_CHILD on the
   parent, so a deny-write ACE on .git/protected children is
   not bypassed by parent delete-child. *)
let standard_user_mutation_mask_names =
  [ "FILE_WRITE_DATA"; "FILE_APPEND_DATA"; "FILE_WRITE_EA";
    "FILE_WRITE_ATTRIBUTES"; "DELETE"; "FILE_DELETE_CHILD"; "WRITE_DAC";
    "WRITE_OWNER" ]

let write_allow_mask_names =
  [ "FILE_GENERIC_READ"; "FILE_GENERIC_WRITE"; "FILE_GENERIC_EXECUTE";
    "DELETE" ]

(* Refresh decision: refresh iff NOT all allow bits present for
   the SID, or ANY disallow bit present in an EXPLICIT (non-
   inherited) ACE. Inherited disallow does not force refresh. *)
let acl_needs_refresh ~allow_all_bits_present ~explicit_disallow_present =
  (not allow_all_bits_present) || explicit_disallow_present

(* ACL edit live-effect plan: handle-based throughout (path is
   opened once; DACL fetched by handle; caller LocalFrees the
   security descriptor); filesystem-root handles refused before
   any edit; edits are idempotent ensure-* operations. *)
let acl_edit_effect_plan =
  [ fx ~acquires:"file handle (no-reparse open)"
      ~cleanup:"close handle"
      ~wording:"{operation} failed for {path}: {code}"
      "open path handle";
    fx ~wording:"refusing to apply ACE to filesystem root {path}"
      "ensure_handle_is_not_filesystem_root";
    fx ~acquires:"security descriptor (fetch_dacl_handle)"
      ~cleanup:"LocalFree security descriptor"
      ~wording:"{operation} failed for {path}: {code}"
      "fetch DACL by handle";
    fx ~wording:"(decision only)"
      "mask_allows / needs_refresh decision";
    fx ~wording:"{operation} failed for {path}: {code}"
      "SetEntriesInAcl + SetSecurityInfo by handle";
    fx ~wording:"{operation} failed for {path}: {code}"
      "revoke_ace path: rebuild DACL without matching ACEs" ]

let acl_public_surface =
  [ "add_deny_read_ace"; "add_deny_write_ace"; "allow_null_device";
    "ensure_allow_mask_aces"; "ensure_allow_mask_aces_with_inheritance";
    "ensure_allow_write_aces"; "fetch_dacl_handle";
    "path_has_standard_user_mutation_allow";
    "path_has_trusted_system_owner"; "path_mask_allows";
    "path_or_child_file_has_standard_user_mutation_allow";
    "path_write_aces_need_refresh"; "revoke_ace" ]

(* token.rs live effect: restricted token creation flags and
   the four public constructors (readonly/workspace-write x
   caps / caps+user). DISABLE_MAX_PRIVILEGE | LUA_TOKEN |
   WRITE_RESTRICTED combinations per mode; restricting SIDs are
   capability SIDs + logon SID; default DACL keeps OWNER RIGHTS
   only under the round-9 rule. Token handles close on drop;
   LocalSid owns its buffer. *)
let token_disable_max_privilege = 0x01
let token_lua_token = 0x04
let token_write_restricted = 0x08
let token_generic_all = 0x1000_0000
let token_win_world_sid = 1
let token_se_group_logon_id = 0xC000_0000

let token_constructors =
  [ "create_readonly_token_with_cap_from";
    "create_readonly_token_with_caps_from";
    "create_readonly_token_with_caps_and_user_from";
    "create_workspace_write_token_with_caps_from";
    "create_workspace_write_token_with_caps_and_user_from";
    "get_current_token_for_restriction"; "token_groups";
    "convert_string_sid_to_sid"; "get_user_sid_bytes (token_user)" ]

let token_effect_plan =
  [ fx ~acquires:"current process token (duplicated)"
      ~cleanup:"CloseHandle token"
      ~wording:"{OpenProcessToken/DuplicateTokenEx error}"
      "get_current_token_for_restriction";
    fx ~wording:"{ConvertStringSidToSidW error}"
      "convert capability SID strings (LocalSid buffers)";
    fx ~wording:"{token_groups bounds error}"
      "read token groups; extract logon SID (SE_GROUP_LOGON_ID)";
    fx ~acquires:"restricted token"
      ~cleanup:"CloseHandle restricted token"
      ~wording:"{CreateRestrictedToken error}"
      "CreateRestrictedToken flags by mode + restricting SIDs";
    fx ~wording:"{SetTokenInformation error}"
      "set default DACL (OWNER RIGHTS rule) + integrity level" ]

(* desktop.rs live effect: private desktop per DesktopPolicy,
   shared cache keyed by (window station name, policy);
   participant access = ALL minus WRITE_DAC/WRITE_OWNER/DELETE;
   LaunchDesktop carries startup_name (station\\desktop) for
   STARTUPINFO.lpDesktop; PrivateDesktop drop closes desktop
   handle; shared desktops live for process lifetime in the
   OnceLock cache (never evicted). *)
let private_desktop_prefix = "CodexSandboxDesktop-"

let desktop_all_access_names =
  [ "DESKTOP_READOBJECTS"; "DESKTOP_CREATEWINDOW"; "DESKTOP_CREATEMENU";
    "DESKTOP_HOOKCONTROL"; "DESKTOP_JOURNALRECORD";
    "DESKTOP_JOURNALPLAYBACK"; "DESKTOP_ENUMERATE";
    "DESKTOP_WRITEOBJECTS"; "DESKTOP_SWITCHDESKTOP"; "DESKTOP_DELETE";
    "DESKTOP_READ_CONTROL"; "DESKTOP_WRITE_DAC"; "DESKTOP_WRITE_OWNER" ]

let desktop_participant_exclusions =
  [ "DESKTOP_WRITE_DAC"; "DESKTOP_WRITE_OWNER"; "DESKTOP_DELETE" ]

let desktop_policy_fields =
  [ "uses_write_capabilities"; "capability_sids BTreeSet<bytes>";
    "network_enabled"; "network_proxy_restricting_sid Option<bytes>";
    "read_roots Option<BTreeSet> (None = legacy unrestricted reads)";
    "write_roots BTreeSet"; "deny_read_paths BTreeSet (planned)";
    "deny_write_paths BTreeSet (canonicalized)" ]

let desktop_effect_plan =
  [ fx ~wording:"{GetProcessWindowStation/UOI_NAME error}"
      "current window station name";
    fx ~wording:"(cache hit: reuse, no host call)"
      "shared cache lookup (station, policy); poison -> into_inner";
    fx ~acquires:"private desktop handle"
      ~cleanup:"CloseDesktop on PrivateDesktop drop (cache: process life)"
      ~wording:"{CreateDesktopW error}"
      "CreateDesktopW CodexSandboxDesktop-<unique> + DACL";
    fx ~wording:"{OpenDesktopW error}"
      "validate by OpenDesktopW with participant access";
    fx ~wording:"(none)"
      "LaunchDesktop startup_name = station\\desktop" ]

(* DesktopPolicy::elevated construction order: read override
   filled from gather_read_roots only when absent (matching the
   ACL helper), payload roots, capability SID bytes (first bad
   SID fails), restricting SID bytes, deny-read PLANNED paths,
   deny-write canonicalized paths. *)
let desktop_policy_elevated_steps =
  [ "current_setup_runtime";
    "overrides.read_roots get_or_insert gather_read_roots";
    "build_payload_roots -> (read_roots, write_roots)";
    "uses_write_capabilities_for_cwd";
    "capability_sids -> bytes (collect, first error wins)";
    "network_enabled from permissions";
    "network_proxy_restricting_sid -> bytes";
    "deny_read = plan_deny_read_acl_paths(overrides or [])";
    "deny_write = build_payload_deny_write_paths, canonicalize each" ]

(* wfp.rs live effect: engine open (txn wait INFINITE for
   install, 1000ms for remove so other cleanup gets time),
   transaction begin, ensure provider, ensure sublayer, delete
   ALL known filters, build user-match condition, add base
   filters, loopback install, commit; ANY failure drops the
   transaction uncommitted -> FwpmTransactionAbort0, then
   engine close. Remove: delete filters, sublayer, provider
   (missing tolerated per-object), commit. Return = base +
   loopback filter count. *)
let wfp_install_effect_plan =
  [ fx ~acquires:"WFP engine handle (FwpmEngineOpen0, txn wait INFINITE)"
      ~cleanup:"FwpmEngineClose0"
      ~wording:"FwpmEngineOpen0 failed: 0x{result:08X}"
      "open engine";
    fx ~acquires:"WFP transaction"
      ~cleanup:"FwpmTransactionAbort0 unless committed"
      ~wording:"FwpmTransactionBegin0 failed: 0x{result:08X}"
      "begin transaction";
    fx ~wording:"FwpmProviderAdd0 failed: 0x{result:08X}"
      "ensure provider (persistent)";
    fx ~wording:"FwpmSubLayerAdd0 failed: 0x{result:08X}"
      "ensure sublayer (persistent)";
    fx ~wording:"FwpmFilterDeleteByKey0 failed: 0x{result:08X}"
      "delete all known filters (missing tolerated)";
    fx ~acquires:"security descriptor blob (BuildSecurityDescriptorW)"
      ~cleanup:"LocalFree security descriptor"
      ~wording:"BuildSecurityDescriptorW failed: 0x{result:08X}"
      "build ALE_USER_ID condition for account";
    fx ~wording:"FwpmFilterAdd0 failed: 0x{result:08X}"
      "add base filters (provider-keyed)";
    fx ~wording:"FwpmFilterAdd0 failed: 0x{result:08X}"
      "loopback::install blocked ranges";
    fx ~wording:"FwpmTransactionCommit0 failed: 0x{result:08X}"
      "commit transaction (committed = true after success)" ]

let wfp_remove_steps =
  [ "open engine txn wait 1000ms"; "begin transaction";
    "delete all known filters";
    "FwpmSubLayerDeleteByKey0 (SUBLAYER_NOT_FOUND/NOT_FOUND ok)";
    "FwpmProviderDeleteByKey0 (PROVIDER_NOT_FOUND/NOT_FOUND ok)";
    "commit; drop aborts on failure" ]

let wfp_error_wording ~operation ~result =
  Printf.sprintf "%s failed: 0x%08X" operation result

let wfp_install_count ~base_count ~loopback_count = base_count + loopback_count

(* wfp_setup.rs: service name + metric names; metric emission
   is panic-guarded (catch_unwind, payload stringified) so a
   metrics defect never fails setup; success/failure counters
   are separate names, not a tag. *)
let wfp_setup_service_name = "codex-windows-sandbox-setup"
let wfp_setup_success_metric = "codex.windows_sandbox.wfp_setup_success"
let wfp_setup_failure_metric = "codex.windows_sandbox.wfp_setup_failure"
let wfp_metric_emission_panic_guarded = true

(* ================================================================= *)
(* 4. MXC SDK live effect (OCCX-058)                                 *)
(*    mxc-sandbox/src/{lib,availability,native,transport,windows}.  *)
(*    Execution requires a usable process security environment     *)
(*    and NEVER enters MXC ACL/AppContainer fallbacks.               *)
(* ================================================================= *)

let mxc_arg1 = "--__codex-windows-mxc"

let mxc_client_only_loopback_unsupported =
  "MXC cannot enforce managed networking with \
   allow_local_binding=false: native host-loopback access is \
   bidirectional"

(* validate_managed_network order: ports present, ports nonzero,
   local binding allowed. Each ensure is its own wording. *)
let mxc_validate_managed_network ~ports ~allow_local_binding =
  if ports = [] then
    Error "MXC managed networking requires dedicated proxy ports"
  else if List.mem 0 ports then Error "MXC proxy ports must be nonzero"
  else if not allow_local_binding then
    Error mxc_client_only_loopback_unsupported
  else Ok ()

(* create_command_args order: policy cwd must be Unicode;
   managed network validated; transport encode (host env
   pinning + payload); CODEX_HOME resolved from HOST env (never
   workload env: canonicalized existing dir, else ~/.codex,
   else omitted); argv = [arg1] + [codex_home?]. default_child_env
   is true iff every workload env key is a transport key (the
   original env was empty). *)
let mxc_create_args_steps =
  [ "sandbox_policy_cwd to_str else \"MXC requires a Unicode policy \
     working directory\"";
    "validate_managed_network when route present";
    "default_child_env = all env keys are transport keys";
    "transport::encode payload into env";
    "host CODEX_HOME: canonical dir, else home/.codex, else None";
    "argv = [--__codex-windows-mxc, codex_home?]" ]

let mxc_default_child_env keys =
  List.for_all E.env_transport_is_key keys

(* transport encode: on Windows, SystemDrive + LOCALAPPDATA
   always pinned from HOST env (case-insensitive retain-remove
   then insert), SystemRoot pinned only when default_child_env
   (SDK profile defaults depend on launcher SystemRoot);
   missing/empty/non-Unicode host value fails BEFORE payload
   encode. Decode: scrub transport keys, parse JSON
   ("invalid MXC launcher request"), clear env entirely when
   default_child_env (original-empty marker). *)
let mxc_transport_pinned_keys ~default_child_env =
  [ "SystemDrive"; "LOCALAPPDATA" ]
  @ if default_child_env then [ "SystemRoot" ] else []

let mxc_transport_host_key_error key =
  Printf.sprintf "MXC requires nonempty Unicode host %s" key

let mxc_transport_decode_steps =
  [ "environment_transport::decode_and_scrub";
    "serde_json MxcCommand else \"invalid MXC launcher request\"";
    "default_child_env -> env.clear() (SDK user-profile defaults)" ]

let mxc_command_fields =
  [ "permissions PermissionProfile"; "sandbox_policy_cwd PathBuf";
    "managed_network Option<ManagedNetworkSandboxContext>";
    "command Vec<String>"; "default_child_env bool (serde default)" ]

(* availability: OnceLock-cached probe; usable iff probe Ok AND
   error None AND base_container_api_present. Symbol presence
   alone succeeds on transitional builds where MXC is not
   enabled, hence the create/close probe. Off-Windows: false,
   no probe. *)
let mxc_availability_decision ~probe_ok ~probe_error_none
    ~base_container_api_present =
  probe_ok && probe_error_none && base_container_api_present

let mxc_availability_cached_once = true

(* windows_mxc prepare metrics: helper_metadata outcome
   same/changed/unknown from install stamp vs exe; parents
   counter on first Used report; parents_changed only when
   changed AND first Changed report. first_report bits:
   Availability=1, Used=2, Changed=4 in one AtomicU8,
   fetch_or Relaxed, true iff bit was clear. Metrics only on
   Windows and only when a global metrics provider exists;
   counter failures ignored. Prepare itself: missing exe ->
   "missing Codex executable path"; create args error ->
   WindowsMxcPreparation(message); command mem::take then
   replaced by [exe_lossy] + args. *)
type mxc_report = Report_availability | Report_used | Report_changed

let mxc_report_bit = function
  | Report_availability -> 1
  | Report_used -> 2
  | Report_changed -> 4

(* Pure first-report machine over the recorded byte. *)
let mxc_first_report ~recorded report =
  let bit = mxc_report_bit report in
  (recorded land bit = 0, recorded lor bit)

let mxc_helper_metadata_outcome = function
  | Some true -> "same"
  | Some false -> "changed"
  | None -> "unknown"

let mxc_prepare_missing_exe_error = "missing Codex executable path"
let mxc_metrics_names =
  [ "codex.windows_mxc.helper_metadata{outcome}";
    "codex.windows_mxc.parents"; "codex.windows_mxc.parents_changed";
    "codex.windows_mxc.available{available}" ]

(* prepare_file_system_policy order (policy inspection only, no
   grants): materialize temp paths from env entries, resolve
   deny-read paths + expand deny globs, full-disk-write early
   return, volume roots, implicit read roots, materialize
   volume roots. *)
let mxc_prepare_fs_policy_steps =
  [ "env entries as KEY=value strings";
    "materialize_temporary_paths";
    "resolve_windows_deny_read_paths (error as message)";
    "with_expanded_deny_globs";
    "has_full_disk_write_access -> return as-is";
    "volume_roots(policy_cwd, command_cwd)";
    "implicit_read_roots(volumes, policy_cwd, command_cwd)";
    "volumes -> PathUri (io error propagates)";
    "materialize_volume_roots(policy, volumes, read_volumes)" ]

(* native launch live effect: SpawnExtendedOptions stdio =
   Inherit; spawn error exits via spawn_exit_code diagnostic
   (never returns); phase=wait log with spawn_ms; wait error
   context "waiting for the MXC command" -> run_main exit 1;
   phase=finished log outcome+wait_ms; Exited(code) is the
   process exit; TimedOut bails "MXC command timed out" ->
   exit 1. Prepare failure exits 1000001. advapi32 linked for
   tracelogging ETW exports. *)
let mxc_launch_effect_plan =
  [ fx ~wording:"MXC launcher: {error:#} (exit 1000001)"
      "windows::prepare request";
    fx ~acquires:"MXC child (PSEC, inherited stdio, job-owned)"
      ~cleanup:"wait; job closes with helper"
      ~wording:"MXC launcher: {error:#} (exit spawn_exit_code)"
      "v1::spawn_with_extended_options stdio=Inherit";
    fx ~wording:"(log) phase=wait spawn_ms={ms}" "log spawn phase";
    fx ~wording:"waiting for the MXC command (exit 1)" "child.wait";
    fx ~wording:"(log) phase=finished outcome={:?} wait_ms={ms}"
      "log finished phase";
    fx ~wording:"MXC command timed out (exit 1)"
      "WaitResult::TimedOut bail; Exited(code) passthrough" ]

let mxc_exit_prepare_failure = 1_000_001
let mxc_exit_wait_failure = 1
let mxc_off_windows_error = "MXC sandbox execution requires Windows"
let mxc_launcher_error_prefix = "MXC launcher: "

(* ================================================================= *)
(* 5. bin/main section-1 wiring plan (sandbox side lands module;    *)
(*    bin/main NOT edited by this line)                              *)
(*    Current occx/bin/main.ml (373 lines, surveyed read-only):     *)
(*    exactly ONE helper arm wired -- dispatch_arg0 for             *)
(*    argv0=codex-linux-sandbox via Codex_integration.              *)
(*    Sandbox_linux, before Cli.parse. No token scrub, no           *)
(*    inner-exe-fd, no argv1 arms, no dotenv, no PATH aliases.      *)
(*    The plan below is the integrator contract: each row names     *)
(*    the arm, its decision source in this library, the owner       *)
(*    module that must supply the body, and the invariant the       *)
(*    wiring must preserve. Order is upstream arg0_dispatch.        *)
(* ================================================================= *)

type wiring_row = {
  wire_step : int;
  wire_arm : string;
  wire_decision : string; (* sandbox-side decision fn/table *)
  wire_owner : string; (* body owner for integrator *)
  wire_status : string; (* wired today / missing *)
  wire_invariant : string;
}

let bin_main_current_state =
  [ "wired: argv0 codex-linux-sandbox -> Sandbox_linux.dispatch_arg0 \
     before Cli.parse";
    "missing: OSC7577_TOKEN/PROGRAM_RESUME_TOKEN scrub";
    "missing: linux init_spawn_helper + inner-exe-fd arm";
    "missing: argv0 apply_patch|applypatch arm";
    "missing: argv1 MXC / exec-helper / fs-helper / wrapper / \
     core-apply-patch arms";
    "missing: load_dotenv CODEX_-filtered";
    "missing: PATH package dir + aliases + Arg0PathEntryGuard";
    "CLI parse errors exit 2; help/version print and return" ]

let bin_main_wiring_plan =
  [ { wire_step = 1; wire_arm = "token scrub";
      wire_decision = "E.arg0_resume_token_env / legacy name";
      wire_owner = "integrator (env) + cli private-token copy";
      wire_status = "missing";
      wire_invariant =
        "before helpers/threads; linux scrub_value first" };
    { wire_step = 2; wire_arm = "linux init_spawn_helper";
      wire_decision = "L helper-stage table";
      wire_owner = "linux sandbox line";
      wire_status = "missing";
      wire_invariant = "linux only; before inner-exe-fd check" };
    { wire_step = 3; wire_arm = "inner-exe-fd";
      wire_decision = "E.arg0_dispatch_decision (proc-fd + marker)";
      wire_owner = "linux sandbox run_main";
      wire_status = "missing";
      wire_invariant = "never returns; argv0 arms beat argv1" };
    { wire_step = 4; wire_arm = "argv0 codex-linux-sandbox";
      wire_decision = "E.arg0_dispatch_decision";
      wire_owner = "Sandbox_linux.dispatch_arg0 (existing)";
      wire_status = "wired";
      wire_invariant = "keep before Cli.parse; never returns" };
    { wire_step = 5; wire_arm = "argv0 apply_patch|applypatch";
      wire_decision = "E.arg0_apply_patch_names";
      wire_owner = "apply-patch line";
      wire_status = "missing";
      wire_invariant = "basename match only, no PATH lookup" };
    { wire_step = 6; wire_arm = "argv1 --__codex-windows-mxc";
      wire_decision = "mxc_arg1 + mxc_launch_effect_plan";
      wire_owner = "MXC line (OCCX-058 body)";
      wire_status = "missing";
      wire_invariant =
        "compiled everywhere; off-windows eprintln + exit 1; \
         beats exec/fs/wrapper/apply-patch" };
    { wire_step = 7; wire_arm = "argv1 arg0-exec-helper";
      wire_decision = "E.arg0_dispatch_decision (non-windows)";
      wire_owner = "arg0 exec-helper line";
      wire_status = "missing";
      wire_invariant = "unix only; windows falls through" };
    { wire_step = 8; wire_arm = "argv1 fs-helper";
      wire_decision = "E.arg0_dispatch_decision";
      wire_owner = "fs-helper line";
      wire_status = "missing";
      wire_invariant = "all platforms; managed-network binding" };
    { wire_step = 9; wire_arm = "argv1 windows-sandbox wrapper";
      wire_decision = "E.arg0_dispatch_decision (windows)";
      wire_owner = "windows wrapper line (OCCX-058)";
      wire_status = "missing";
      wire_invariant = "windows only; off-windows falls through" };
    { wire_step = 10; wire_arm = "argv1 core apply-patch";
      wire_decision = "E.arg0_core_apply_patch_missing_error";
      wire_owner = "apply-patch line + current-thread runtime";
      wire_status = "missing";
      wire_invariant =
        "PATCH arg required UTF-8 else eprintln exit 1; LOCAL_FS, \
         no sandbox" };
    { wire_step = 11; wire_arm = "load_dotenv";
      wire_decision = "L helper-stage table";
      wire_owner = "config line";
      wire_status = "missing";
      wire_invariant = "CODEX_-prefixed keys filtered out" };
    { wire_step = 12; wire_arm = "PATH aliases + guard";
      wire_decision = "E.arg0_alias_failure_warning / guard facts";
      wire_owner = "arg0 alias line";
      wire_status = "missing";
      wire_invariant =
        "warn-and-proceed; set_var single-threaded; guard held \
         across async main; lock drops before temp dir" };
    { wire_step = 13; wire_arm = "regular CLI";
      wire_decision = "L.Arm_regular_cli";
      wire_owner = "existing Cli.parse dispatch";
      wire_status = "wired";
      wire_invariant = "parse error exit 2 unchanged" } ]

let bin_main_wiring_count = List.length bin_main_wiring_plan

(* Integrator sequence: land arms in step order, one arm per
   change, each behind the decision fn so precedence is tested
   by the sandbox selftest table rather than by spawning.
   Never-returning arms must be wired before fall-through arms
   that could shadow them; the guard row lands last because it
   changes main's lifetime shape. *)
let bin_main_integrator_sequence =
  [ "1. scrub + init_spawn_helper (no observable CLI change)";
    "2. inner-exe-fd + apply_patch argv0 (never-return arms)";
    "3. MXC argv1 with off-windows exit-1 body first";
    "4. exec-helper, fs-helper, wrapper argv1 arms";
    "5. core apply-patch argv1 + PATCH validation";
    "6. dotenv, then PATH aliases warn-and-proceed";
    "7. Arg0PathEntryGuard held across main (lifetime change)";
    "8. byte-verify help/version/parse-error exits unchanged" ]

let bin_main_wiring_invariants =
  [ "decision precedence: E.arg0_dispatch_decision is the single \
     source; bin/main must not re-encode arm order";
    "platform-gated arms fall through off-platform, never error";
    "MXC arm is the exception: matches everywhere, exits 1 \
     off-windows";
    "no arm may run after Cli.parse; section-1 is pre-CLI";
    "guard drop order: lock file before temp dir (NFS .nfs*)";
    "main_execve_wrapper_exe stays None (retired field)" ]

(* ================================================================= *)
(* 6. Tree-sitter C grammar binding + parser.c table extraction     *)
(*    Pins (workspace Cargo.toml): tree-sitter 0.25.10,             *)
(*    tree-sitter-bash 0.25, tree-sitter-powershell =0.26.4.        *)
(*    Consumers: shell-command bash.rs + powershell_tree_sitter.rs  *)
(*    + shell_snapshot_literals.rs, apply-patch invocation.rs.      *)
(*    No grammar is loaded here; this is the extraction contract    *)
(*    and the consumption semantics the tables must satisfy.        *)
(* ================================================================= *)

let ts_pins =
  [ ("tree-sitter", "0.25.10"); ("tree-sitter-bash", "0.25");
    ("tree-sitter-powershell", "=0.26.4") ]

(* Grammar crate layout the extractor reads (generated by
   tree-sitter CLI from grammar.js; parser.c is never hand-
   edited, regeneration is the only mutation path). *)
type ts_artifact = {
  ts_path : string;
  ts_role : string;
  ts_extract : string;
}

let ts_grammar_artifacts =
  [ { ts_path = "src/parser.c";
      ts_role = "parse table, lex modes, symbol/field tables, \
                 TSLanguage struct + tree_sitter_<lang>() entry";
      ts_extract =
        "compile as C TU; read tables via ts_language_* accessors, \
         never parse the C text" };
    { ts_path = "src/scanner.c";
      ts_role = "external scanner (heredocs bash; PS tokens)";
      ts_extract =
        "create/destroy/scan/serialize/deserialize symbols; state \
         round-trip invariant" };
    { ts_path = "src/grammar.json";
      ts_role = "grammar rules as generated";
      ts_extract = "audit only; not a runtime input" };
    { ts_path = "src/node-types.json";
      ts_role = "named node + field + children shapes";
      ts_extract =
        "validate lowering walk assumptions (command_name first \
         named child is word, etc.)" };
    { ts_path = "src/tree_sitter/parser.h";
      ts_role = "TSLanguage ABI struct layout";
      ts_extract =
        "ABI version field offset; mismatch = set_language error" };
    { ts_path = "bindings/rust/lib.rs";
      ts_role = "LANGUAGE constant wrapping extern entry point";
      ts_extract = "entry symbol name tree_sitter_bash/powershell" } ]

(* Extraction pipeline, in order. Each stage fails closed: a
   grammar that does not pass a stage is never handed to
   lowering (bash: expect panic = build defect; PowerShell:
   Err "load grammar: {error}" = opaque command). *)
let ts_extraction_pipeline =
  [ "1. pin check: crate versions equal workspace pins";
    "2. compile parser.c + scanner.c as C TUs (no edits)";
    "3. resolve entry symbol tree_sitter_<lang> -> TSLanguage*";
    "4. ABI gate: ts_language_abi_version within core range";
    "5. symbol table: count/name/type; classify named vs anon";
    "6. field table: count/name_for_id; required fields present";
    "7. node-types: children shapes vs lowering assumptions";
    "8. scanner: serialize/deserialize round-trip on empty state";
    "9. query compile: apply-patch query must compile (expect)";
    "10. allowlist resolution: every allowed kind is a named \
     symbol; every allowed punct is an anonymous symbol" ]

type ts_symbol_class = Ts_named | Ts_anonymous | Ts_hidden

let ts_classify_symbol ~is_named ~is_visible =
  if not is_visible then Ts_hidden
  else if is_named then Ts_named
  else Ts_anonymous

(* ABI decision: set_language fails on version mismatch;
   consumers map it differently (bash panic, PS error, apply-
   patch FailedToLoadBashGrammar) -- the mapping, not the
   failure, is per-consumer. *)
type ts_consumer = Ts_bash_lowering | Ts_ps_lowering | Ts_apply_patch

let ts_load_failure_wording = function
  | Ts_bash_lowering -> "panic: load bash grammar"
  | Ts_ps_lowering -> "load grammar: {error}"
  | Ts_apply_patch -> "FailedToLoadBashGrammar(LanguageError)"

let ts_query_compile_failure_wording = "panic: valid bash query"

(* bash.rs consumption, exact. try_parse_shell: fresh parser,
   set_language expect, parse(src, None). Word-only sequence:
   root has_error rejects; explicit-stack walk (LIFO, children
   pushed in order); named kinds allowlisted; word/number must
   be literal; anonymous tokens: any containing &;| must be in
   punct allowlist, and every anonymous token must be punct-
   allowlisted or whitespace-only; command nodes re-sorted by
   start_byte (stack reverses order) before word extraction. *)
(* Allowlist tables reused unchanged from Codex_shell_lowering
   (iron rule); this round adds the consumption gates over them. *)
let bash_allowed_named_kinds = S.bash_allowed_named_kinds
let bash_allowed_punct = S.bash_allowed_punct_tokens

let bash_anonymous_token_allowed kind =
  let has_operator_char =
    String.exists (fun c -> c = '&' || c = ';' || c = '|') kind
  in
  if has_operator_char && not (List.mem kind bash_allowed_punct) then false
  else
    List.mem kind bash_allowed_punct
    || trim_chars kind " \t\n\r" = ""

let bash_named_kind_allowed kind = List.mem kind bash_allowed_named_kinds

(* extract_bash_command: exactly [shell; -lc|-c; script] and
   shell type in {zsh, bash, sh}; anything else is not a shell
   invocation for lowering (opaque, not an error). *)
let bash_extract_decision ~argc ~flag ~shell_type =
  argc = 3
  && (flag = "-lc" || flag = "-c")
  && List.mem shell_type [ "zsh"; "bash"; "sh" ]

(* parse_plain_command_from_node child dispatch: command_name
   (first named child must be word), word/number literal text,
   string double-quoted parse, raw_string parse, concatenation
   of word/number/string/raw_string parts (empty concat
   rejects); any other named child rejects the whole command.
   Literal variant: complex syntax accepted, dynamic words and
   redirections omitted, command_name required -- suitable for
   dangerous-command identification, never safety proof. *)
let bash_plain_child_kinds =
  [ "command_name"; "word"; "number"; "string"; "raw_string";
    "concatenation" ]

let bash_literal_facts =
  [ "has_error rejects before walk";
    "named-children stack walk; command nodes in stack order";
    "words after command_name only; non-literal omitted";
    "no command_name -> command omitted entirely";
    "must not be used to prove a command is safe" ]

(* powershell.rs consumption, exact. Flags allowlist is
   lowercase-compared; first -Command/-c wins; unknown flag
   before it rejects; script is the NEXT arg even if more
   args follow. UTF-8 prefix is idempotent on trimmed start
   but prepends to the UNtrimmed script. *)
let powershell_flags = [ "-nologo"; "-noprofile"; "-command"; "-c" ]

let powershell_utf8_prefix =
  "try { [Console]::OutputEncoding=[System.Text.Encoding]::UTF8 } catch {}\n"

let powershell_extract ~is_powershell_shell args =
  if (not is_powershell_shell) || List.length args < 3 then None
  else begin
    let rest = List.tl args in
    let rec loop = function
      | flag :: (script :: _ as tail) ->
          let lower = lowercase flag in
          if not (List.mem lower powershell_flags) then None
          else if lower = "-command" || lower = "-c" then Some script
          else loop tail
      | _ -> None
    in
    loop rest
  end

let powershell_prefix_utf8 script =
  let trimmed = trim_chars script " \t\n\r" in
  let plen = String.length powershell_utf8_prefix in
  if
    String.length trimmed >= plen
    && String.sub trimmed 0 plen = powershell_utf8_prefix
  then script
  else powershell_utf8_prefix ^ script

(* apply-patch invocation query consumption: LazyLock compiled
   once (expect "valid bash query"); per call fresh parser,
   set_language mapped to FailedToLoadBashGrammar, parse None
   -> FailedToParsePatchIntoAst, first match required else
   CommandDidNotStartWithApplyPatch, THEN has_error ->
   UnsupportedInvocation (match check precedes error check).
   Capture rules: heredoc trimmed of trailing newlines;
   statement named_child_count must be 2; cd_name must have no
   prev named sibling; apply node must have no redirect and no
   argument field; cd_path literal rules per shell, non-empty,
   not starting with '-', no tab/newline/CR. *)
let apply_patch_query_captures =
  [ "apply_name"; "apply"; "cd_name"; "cd_path"; "heredoc"; "statement" ]

let apply_patch_query_predicates =
  [ "(#eq? @cd_name \"cd\")";
    "(#any-of? @apply_name \"apply_patch\" \"applypatch\")" ]

let apply_patch_heredoc_errors =
  [ "CommandDidNotStartWithApplyPatch"; "UnsupportedInvocation";
    "FailedToLoadBashGrammar(LanguageError)";
    "FailedToParsePatchIntoAst"; "FailedToFindHeredocBody" ]

let apply_patch_shell_classify ~stem ~flag =
  match stem with
  | "bash" | "zsh" | "sh" when flag = "-lc" || flag = "-c" -> Some "Unix"
  | "pwsh" | "powershell" when lowercase flag = "-command" ->
      Some "PowerShell"
  | "cmd" when lowercase flag = "/c" -> Some "Cmd"
  | _ -> None

let apply_patch_cd_path_ok path =
  path <> "" && path.[0] <> '-'
  && not (String.exists (fun c -> c = '\t' || c = '\n' || c = '\r') path)

let apply_patch_unsupported_wording = "Unsupported apply_patch invocation."

(* ================================================================= *)
(* 7. Host error wording goldens registry                            *)
(*    Each golden: id, upstream site, template, and a rendered     *)
(*    example with fixed sample values. The registry is the        *)
(*    byte-verify checklist for the post-hard-rule platform pass:  *)
(*    render(template, samples) must equal golden, and on          *)
(*    platform the real API error must equal the same bytes.       *)
(*    Templates use {name} placeholders; rendering is exact        *)
(*    substitution, no formatting language.                        *)
(* ================================================================= *)

type wording_golden = {
  golden_id : string;
  golden_site : string;
  golden_template : string;
  golden_samples : (string * string) list;
  golden_rendered : string;
}

let golden id site template samples rendered =
  { golden_id = id; golden_site = site; golden_template = template;
    golden_samples = samples; golden_rendered = rendered }

let host_wording_goldens =
  [ golden "seatbelt-unavailable" "manager.rs SeatbeltUnavailable"
      "seatbelt sandbox is only available on macOS" []
      "seatbelt sandbox is only available on macOS";
    golden "seatbelt-prepare" "manager.rs SeatbeltPreparation"
      "failed to prepare Seatbelt sandbox: {message}"
      [ ("message", "boom") ] "failed to prepare Seatbelt sandbox: boom";
    golden "spawn-windows-missing-request" "spawn.rs"
      "missing Windows sandbox spawn request" []
      "missing Windows sandbox spawn request";
    golden "spawn-windows-codex-home" "spawn.rs"
      "windows sandbox: failed to resolve codex_home" []
      "windows sandbox: failed to resolve codex_home";
    golden "spawn-windows-program-utf8" "spawn.rs"
      "Windows sandbox program path is not UTF-8" []
      "Windows sandbox program path is not UTF-8";
    golden "spawn-windows-off-platform" "spawn.rs"
      "Windows sandbox process spawn is unavailable on this platform" []
      "Windows sandbox process spawn is unavailable on this platform";
    golden "wrapped-empty-argv" "launch.rs native"
      "argv must not be empty" [] "argv must not be empty";
    golden "wrapped-windows-session" "launch.rs into_*"
      "a native Windows sandbox requires its session launcher" []
      "a native Windows sandbox requires its session launcher";
    golden "wrapped-empty-command" "launch.rs into_direct_command"
      "sandbox command is empty" [] "sandbox command is empty";
    golden "wrapped-invalid-cwd" "launch.rs spawn" "invalid process cwd"
      [] "invalid process cwd";
    golden "wrapped-missing-program" "launch.rs spawn"
      "missing program for process spawn" []
      "missing program for process spawn";
    golden "runtime-read-roots" "launch.rs PreparedLaunchPolicy"
      "runtime read access requires explicit workspace roots" []
      "runtime read access requires explicit workspace roots";
    golden "native-path-field" "launch.rs native_path"
      "invalid {field}: {err}"
      [ ("field", "sandbox policy cwd"); ("err", "not absolute") ]
      "invalid sandbox policy cwd: not absolute";
    golden "normalize-alias" "launch.rs normalize aliases"
      "failed to normalize {path}: {err}"
      [ ("path", "/tmp/x"); ("err", "denied") ]
      "failed to normalize /tmp/x: denied";
    golden "setup-singleflight" "setup.rs run_setup_singleflight"
      "setup flight completed without a result" []
      "setup flight completed without a result";
    golden "setup-elevated-probe" "setup.rs is_elevated"
      "CheckTokenMembership failed: {code}" [ ("code", "5") ]
      "CheckTokenMembership failed: 5";
    golden "setup-open-log" "setup.rs" "open daily sandbox log" []
      "open daily sandbox log";
    golden "setup-bin-panic" "bin/setup_main"
      "codex-windows-sandbox-setup is Windows-only" []
      "codex-windows-sandbox-setup is Windows-only";
    golden "runner-bin-panic" "bin/command_runner"
      "codex-command-runner is Windows-only" []
      "codex-command-runner is Windows-only";
    golden "probe-bin-panic" "bin/managed_deny_probe"
      "codex-windows-managed-deny-probe is Windows-only" []
      "codex-windows-managed-deny-probe is Windows-only";
    golden "runner-no-pipe-in" "command_runner/win.rs"
      "runner: no pipe-in provided" [] "runner: no pipe-in provided";
    golden "runner-no-pipe-out" "command_runner/win.rs"
      "runner: no pipe-out provided" [] "runner: no pipe-out provided";
    golden "runner-spawn-ready-lock" "command_runner/win.rs"
      "runner spawn_ready write failed: pipe_write lock poisoned" []
      "runner spawn_ready write failed: pipe_write lock poisoned";
    golden "probe-missing-env" "managed_deny_probe/win.rs"
      "managed deny probe is missing {key}"
      [ ("key", "CODEX_WINDOWS_ALLOWED_TEXT") ]
      "managed deny probe is missing CODEX_WINDOWS_ALLOWED_TEXT";
    golden "unified-managed-network" "unified_exec/mod.rs"
      "managed networking requires the elevated Windows sandbox backend"
      [] "managed networking requires the elevated Windows sandbox backend";
    golden "unified-restricting-sid" "unified_exec/mod.rs"
      "network proxy restricting SID requires the elevated Windows \
       sandbox backend" []
      "network proxy restricting SID requires the elevated Windows \
       sandbox backend";
    golden "spawn-prep-no-cap-sids" "spawn_prep.rs"
      "workspace-write sandbox has no writable root capability SIDs" []
      "workspace-write sandbox has no writable root capability SIDs";
    golden "spawn-prep-readonly-sid" "spawn_prep.rs"
      "readonly capability SID string missing" []
      "readonly capability SID string missing";
    golden "spawn-prep-deny-write" "spawn_prep.rs"
      "create deny-write path {path}" [ ("path", "C:\\ws\\.git") ]
      "create deny-write path C:\\ws\\.git";
    golden "acl-api" "acl.rs acl_api_result"
      "{operation} failed for {path}: {code}"
      [ ("operation", "SetSecurityInfo"); ("path", "C:\\ws");
        ("code", "5") ]
      "SetSecurityInfo failed for C:\\ws: 5";
    golden "wfp-ensure-success" "wfp.rs ensure_success"
      "{operation} failed: 0x{result}"
      [ ("operation", "FwpmEngineOpen0"); ("result", "00000005") ]
      "FwpmEngineOpen0 failed: 0x00000005";
    golden "mxc-missing-exe" "windows_mxc.rs prepare"
      "missing Codex executable path" [] "missing Codex executable path";
    golden "mxc-unicode-cwd" "mxc lib.rs create_command_args"
      "MXC requires a Unicode policy working directory" []
      "MXC requires a Unicode policy working directory";
    golden "mxc-host-key" "mxc transport.rs"
      "MXC requires nonempty Unicode host {key}"
      [ ("key", "SystemRoot") ] "MXC requires nonempty Unicode host SystemRoot";
    golden "mxc-invalid-request" "mxc transport.rs decode"
      "invalid MXC launcher request" [] "invalid MXC launcher request";
    golden "mxc-wait" "mxc native.rs launch"
      "waiting for the MXC command" [] "waiting for the MXC command";
    golden "mxc-timed-out" "mxc native.rs launch" "MXC command timed out"
      [] "MXC command timed out";
    golden "mxc-off-windows" "mxc lib.rs run_main"
      "MXC sandbox execution requires Windows" []
      "MXC sandbox execution requires Windows";
    golden "mxc-client-only-loopback" "mxc lib.rs validate"
      "MXC cannot enforce managed networking with \
       allow_local_binding=false: native host-loopback access is \
       bidirectional" []
      "MXC cannot enforce managed networking with \
       allow_local_binding=false: native host-loopback access is \
       bidirectional";
    golden "ts-bash-load" "bash.rs try_parse_shell" "load bash grammar" []
      "load bash grammar";
    golden "ts-query-compile" "invocation.rs APPLY_PATCH_QUERY"
      "valid bash query" [] "valid bash query";
    golden "apply-patch-unsupported" "invocation.rs"
      "Unsupported apply_patch invocation." []
      "Unsupported apply_patch invocation." ]

let host_wording_golden_count = List.length host_wording_goldens

(* Exact {name} substitution; unknown placeholders stay literal
   so a registry typo shows up as a render mismatch. *)
let render_golden_template template samples =
  let buf = Buffer.create (String.length template + 32) in
  let n = String.length template in
  let i = ref 0 in
  while !i < n do
    if template.[!i] = '{' then begin
      match String.index_from_opt template !i '}' with
      | Some j ->
          let name = String.sub template (!i + 1) (j - !i - 1) in
          (match List.assoc_opt name samples with
           | Some value -> Buffer.add_string buf value
           | None -> Buffer.add_string buf (String.sub template !i (j - !i + 1)));
          i := j + 1
      | None ->
          Buffer.add_char buf template.[!i];
          incr i
    end
    else begin
      Buffer.add_char buf template.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let golden_render_ok g =
  render_golden_template g.golden_template g.golden_samples
  = g.golden_rendered

let all_goldens_render_ok = List.for_all golden_render_ok host_wording_goldens

let golden_ids_unique =
  let ids = List.map (fun g -> g.golden_id) host_wording_goldens in
  List.length ids = List.length (List.sort_uniq String.compare ids)

let find_golden id =
  List.find_opt (fun g -> g.golden_id = id) host_wording_goldens

(* Cross-check against round-10 catalog: every round-10 site
   remains registered there; goldens here add rendered examples
   for the live-effect sites. Count is the registry size the
   platform pass must byte-verify. *)
let round10_wording_catalog_count = List.length E.host_error_wording_catalog

(* ================================================================= *)
(* 8. Round-11 ticks + remaining long tail                           *)
(* ================================================================= *)

type module_tick = {
  tick_upstream : string;
  tick_status : string;
  tick_where : string;
}

let round11_ticks =
  [ { tick_upstream = "sandboxing/src/{spawn,launch}.rs";
      tick_status = "live-effect semantics";
      tick_where = "section 1 spawn matrix, snapshot index, policy resolve" };
    { tick_upstream = "sandboxing/src/{terminal_queries,violation}.rs";
      tick_status = "executable transcription";
      tick_where = "section 1 byte machine + denial heuristic" };
    { tick_upstream = "sandboxing/src/seatbelt.rs spawn arm";
      tick_status = "semantics-only (OCCX-057)";
      tick_where = "section 1 effect plan (no session object)" };
    { tick_upstream = "windows-sandbox-rs/src/{setup,lib}.rs + bin/*";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 2 setup/runner/probe/unified-exec/wait" };
    { tick_upstream = "windows-sandbox-rs/src/{acl,token,desktop,wfp*}.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 3 effect plans + rollback order" };
    { tick_upstream = "mxc-sandbox/src/{lib,availability,native,transport}.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 4 metrics bits, pinning, launch plan" };
    { tick_upstream = "arg0 dispatch + occx/bin/main.ml survey";
      tick_status = "wiring plan (integrator)";
      tick_where = "section 5 rows, sequence, invariants" };
    { tick_upstream = "shell-command/{bash,powershell} + apply-patch query";
      tick_status = "binding + extraction semantics";
      tick_where = "section 6 artifacts, pipeline, consumption gates" };
    { tick_upstream = "host error wording sites (live-effect)";
      tick_status = "goldens registered";
      tick_where = "section 7 rendered registry" } ]

(* Remaining long tail after this round (registered, not live
   execution): real platform execution of every arm (sandbox-
   exec spawn on macOS OCCX-057; setup helper/ACL/token/
   desktop/WFP/MXC SDK calls on Windows OCCX-058), bin/main
   section-1 wiring execution by the integrator per section 5,
   tree-sitter C grammar compilation + parser.c table extraction
   execution per section 6, and byte-verify of section-7
   goldens against real platform APIs post-hard-rule. *)
let round11_longtail =
  [ "macOS seatbelt live spawn execution (OCCX-057)";
    "Windows setup/ACL/token/desktop/WFP/MXC live execution (OCCX-058)";
    "bin/main section-1 wiring execution (integrator, plan in section 5)";
    "tree-sitter C grammar compile + parser.c extraction execution";
    "host error wording goldens byte-verify on platform post-hard-rule" ]
