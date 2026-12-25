(* Completeness deepening round 54 (sandbox line): sandboxing
   violation / terminal-queries / spawn / pid-namespace / lib
   bodies, semantic 1:1 against upstream 52baeae.  Census:
   remaining plan-only 0 (round 4, re-verified), absent-by-name
   0 (round 53); this round re-embodies the shallow production
   projections of these files under upstream names with the
   exact control flow, and fixes the production deviations
   listed in COVERAGE.md round 54.  52 bodies:
   - violation.rs (18): sandbox_denied_keywords table,
     backend_name_of_sandbox_type, filesystem_reason_from_output,
     sandbox_denial_detect, sandbox_denial_record_message,
     sandbox_denial_denied_path, is_likely_executor_managed_
     sandbox_denied, record_network_sandbox_violation_message,
     extract_denied_path_from_text, rust_lines,
     marker_start_in_line, candidate_of_prefix,
     trim_matches_char, rsplit_once_colon_space,
     debug_option_string, debug_option_int,
     debug_option_network_mode, keyword_reason_in_section;
   - terminal_queries.rs (10): query_responses table,
     terminal_query_responder_default, responder_pending,
     is_csi_final_byte, lookup_query_response,
     dec_private_mode_query_response, terminal_query_process,
     respond_to_terminal_queries (factored pump),
     flush_responder_pending, terminal_query_channel_capacity;
   - spawn.rs (14): spawn_options_of_request,
     windows_sandbox_spawn_request fields projection,
     spawn_request_is_windows_restricted_token, finish_spawn_
     wraps_terminal_queries, spawn_dispatch, windows_session_
     command, windows_overrides_mapping, windows_session_
     params_of_request, spawn_windows_error_precedence,
     windows_spawn_unavailable_message, spawn_tracing_name,
     terminal_size_default, child_fds_for_pty,
     child_fds_slice_for_pipe;
   - linux_pid_namespace.rs (4): linux_sandbox_pid_namespace_
     default, linux_sandbox_pid_namespace_of_string,
     linux_sandbox_pid_namespace_to_string,
     linux_sandbox_pid_namespace_equal;
   - lib.rs + manager.rs error surface (6):
     system_bwrap_warning_non_linux, sandbox_transform_error_
     display, sandbox_transform_error_source_is_some,
     codex_err_of_sandbox_transform_error,
     sandbox_transform_error_is_cfg_gated,
     lib_reexport_census.
   Host effects enter as injected inputs: tracing warn! becomes
   the exact message string, tokio channels become the factored
   pump event list, process spawn becomes the dispatch plan.
   Upstream allowances kept exactly, never tightened: denial
   keywords match as bare substrings (a benign "sandbox" in
   stderr with a non-zero exit classifies as policy_denied),
   success exits never classify, unknown CSI sequences pass
   through to output untouched, and a DEC private-mode query
   with more than 10 digits is not answered.  Windows/macOS
   arms are transcribed, not run: platform_verified = false.
   ococ overlap registered only: no ococ violation/spawn
   semantics code. *)

let platform_verified = false
let deepened_count = 52

module M = Codex_sandbox_manager

(* ================= violation.rs ================= *)

let exit_code_signal_base = 128
let sigsys = 31

let sandbox_denied_keywords =
  [ ("operation not permitted", "operation_not_permitted");
    ("permission denied", "permission_denied");
    ("read-only file system", "read_only_file_system");
    ("seccomp", "policy_denied");
    ("sandbox", "policy_denied");
    ("landlock", "policy_denied");
    ("failed to write file", "failed_to_write_file") ]

type exec_output = M.exec_output = {
  exit_code : int;
  stdout : string;
  stderr : string;
  aggregated_output : string;
}

type sandbox_denial = M.sandbox_denial = {
  backend : string;
  reason : string;
  output : string option;
}

let backend_name_of_sandbox_type = function
  | M.None_type -> None
  | M.Macos_seatbelt -> Some "seatbelt"
  | M.Linux_seccomp -> Some "linux_sandbox"
  | M.Windows_restricted_token -> Some "windows_sandbox"
  | M.Windows_mxc -> Some "windows_mxc"

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

(* One stream section: first keyword (table order) whose needle
   appears in the lowercased section.  Upstream lowercases with
   Unicode to_lowercase; needles are ASCII, so ASCII lowering
   decides the same matches except where a non-ASCII codepoint
   lowercases onto an ASCII needle letter (e.g. U+212A KELVIN
   SIGN onto k, which no needle contains). *)
let keyword_reason_in_section section =
  let lower = String.lowercase_ascii section in
  List.find_map
    (fun (needle, reason) ->
      if contains_sub lower needle then Some reason else None)
    sandbox_denied_keywords

(* stderr first, then stdout, then aggregated; exit 0 never
   classifies. *)
let filesystem_reason_from_output out =
  if out.exit_code = 0 then None
  else
    List.find_map
      (fun section ->
        match keyword_reason_in_section section with
        | Some reason -> Some (reason, section)
        | None -> None)
      [ out.stderr; out.stdout; out.aggregated_output ]

let sandbox_denial_detect sandbox_type out =
  match backend_name_of_sandbox_type sandbox_type with
  | None -> None
  | Some backend -> (
      match filesystem_reason_from_output out with
      | Some (reason, output) ->
          Some { backend; reason; output = Some output }
      | None ->
          (* Only a seccomp SIGSYS is sufficient without a
             matching message, and only on LinuxSeccomp. *)
          if
            sandbox_type = M.Linux_seccomp
            && out.exit_code = exit_code_signal_base + sigsys
          then Some { backend; reason = "sigsys"; output = None }
          else None)

let is_likely_executor_managed_sandbox_denied out =
  filesystem_reason_from_output out <> None

(* Rust str::lines: splits on \n, strips a trailing \r from
   each line, and a final trailing newline yields no extra
   empty line. *)
let rust_lines text =
  if text = "" then []
  else
    let parts = String.split_on_char '\n' text in
    let parts =
      if text.[String.length text - 1] = '\n' then
        match List.rev parts with _ :: rest -> List.rev rest | [] -> []
      else parts
    in
    List.map
      (fun line ->
        let n = String.length line in
        if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
        else line)
      parts

let eq_ignore_case_at line start marker =
  let lm = String.length marker in
  start + lm <= String.length line
  && String.lowercase_ascii (String.sub line start lm)
     = String.lowercase_ascii marker

(* First ':' position in [line] whose suffix starts with
   [marker] case-insensitively (upstream match_indices(':')). *)
let marker_start_in_line line marker =
  let rec go i =
    if i >= String.length line then None
    else if line.[i] = ':' && eq_ignore_case_at line i marker then
      Some i
    else go (i + 1)
  in
  go 0

let rsplit_once_colon_space prefix =
  let rec go i =
    if i < 0 then None
    else if
      i + 1 < String.length prefix
      && prefix.[i] = ':' && prefix.[i + 1] = ' '
    then Some i
    else go (i - 1)
  in
  match go (String.length prefix - 2) with
  | Some i ->
      String.sub prefix (i + 2) (String.length prefix - i - 2)
  | None -> prefix

(* Rust trim_matches(char): removes every leading and trailing
   occurrence of the char, not one matched pair. *)
let trim_matches_char c s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && s.[!i] = c do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && s.[!j] = c do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let candidate_of_prefix prefix =
  rsplit_once_colon_space prefix
  |> String.trim |> trim_matches_char '"' |> trim_matches_char '\''

let path_markers =
  [ ": operation not permitted"; ": permission denied";
    ": read-only file system" ]

(* Per line, per marker in table order: a marker whose
   candidate is not path-like does not end the search -- the
   next marker on the same line is still tried, then the next
   line. *)
let extract_denied_path_from_text text =
  List.find_map
    (fun line ->
      List.find_map
        (fun marker ->
          match marker_start_in_line line marker with
          | None -> None
          | Some idx ->
              let candidate =
                candidate_of_prefix (String.sub line 0 idx)
              in
              if
                (String.length candidate > 0 && candidate.[0] = '/')
                || (String.length candidate >= 2
                   && String.sub candidate 0 2 = "./")
                || (String.length candidate >= 3
                   && String.sub candidate 0 3 = "../")
              then Some candidate
              else None)
        path_markers)
    (rust_lines text)

let sandbox_denial_denied_path denial =
  match denial.output with
  | None -> None
  | Some output -> extract_denied_path_from_text output

(* SandboxDenial::record warn! message, verbatim. *)
let sandbox_denial_record_message denial =
  Printf.sprintf
    "recorded sandbox violation: resource=filesystem backend=%s \
     reason=%s path=%s"
    denial.backend denial.reason
    (match sandbox_denial_denied_path denial with
     | Some path -> path
     | None -> "unknown")

(* Rust Debug for String: quoted, with escapes. *)
let debug_string text =
  let buf = Buffer.create (String.length text + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf

let debug_option_string = function
  | None -> "None"
  | Some s -> "Some(" ^ debug_string s ^ ")"

let debug_option_int = function
  | None -> "None"
  | Some n -> Printf.sprintf "Some(%d)" n

type network_mode = Limited | Full

(* Option<NetworkMode> Debug: the variant name is unquoted. *)
let debug_option_network_mode = function
  | None -> "None"
  | Some Limited -> "Some(Limited)"
  | Some Full -> "Some(Full)"

type blocked_request = {
  blocked_protocol : string;
  blocked_host : string;
  blocked_port : int option;
  blocked_reason : string;
  blocked_method : string option;
  blocked_mode : network_mode option;
  blocked_client : string option;
  blocked_decision : string option;
  blocked_source : string option;
}

(* record_network_sandbox_violation warn! message, verbatim;
   protocol/host/reason are Display, the rest Debug. *)
let record_network_sandbox_violation_message blocked =
  Printf.sprintf
    "recorded sandbox violation: resource=network \
     backend=managed_network_proxy protocol=%s host=%s port=%s \
     reason=%s method=%s mode=%s client=%s decision=%s source=%s"
    blocked.blocked_protocol blocked.blocked_host
    (debug_option_int blocked.blocked_port)
    blocked.blocked_reason
    (debug_option_string blocked.blocked_method)
    (debug_option_network_mode blocked.blocked_mode)
    (debug_option_string blocked.blocked_client)
    (debug_option_string blocked.blocked_decision)
    (debug_option_string blocked.blocked_source)

(* ================= terminal_queries.rs ================= *)

let query_responses =
  [ ("\x1b[5n", "\x1b[0n");
    ("\x1b[18t", "\x1b[8;24;80t");
    ("\x1b[6n", "\x1b[1;1R") ]

let max_mode_digits = 10
let max_query_bytes = max_mode_digits + 5
let terminal_query_channel_capacity = 128

type terminal_query_responder = { mutable pending : string }

let terminal_query_responder_default () = { pending = "" }
let responder_pending responder = responder.pending

let is_csi_final_byte byte =
  let code = Char.code byte in
  code >= 0x40 && code <= 0x7e

let lookup_query_response pending =
  List.find_map
    (fun (query, response) ->
      if query = pending then Some response else None)
    query_responses

(* DEC private-mode query ESC [ ? <digits> $ p: report the mode
   as unrecognized; empty or >10-digit modes are not answered. *)
let dec_private_mode_query_response pending =
  let plen = String.length pending in
  if
    plen >= 6 && pending.[0] = '\x1b' && pending.[1] = '['
    && pending.[2] = '?' && pending.[plen - 2] = '$'
    && pending.[plen - 1] = 'p'
  then
    let mode = String.sub pending 3 (plen - 5) in
    if
      mode <> "" && String.length mode <= max_mode_digits
      && String.for_all (fun c -> c >= '0' && c <= '9') mode
    then Some ("\x1b[?" ^ mode ^ ";0$y")
    else None
  else None

let terminal_query_process responder bytes =
  if responder.pending = "" && not (String.contains bytes '\x1b')
  then (bytes, "")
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
                && not (is_csi_final_byte byte)
                && plen < max_query_bytes)
          then ()
          else begin
            (match lookup_query_response pending with
             | Some response -> Buffer.add_string responses response
             | None -> (
                 match dec_private_mode_query_response pending with
                 | Some response ->
                     Buffer.add_string responses response
                 | None -> Buffer.add_string output pending));
            responder.pending <- ""
          end
        end)
      bytes;
    (Buffer.contents output, Buffer.contents responses)
  end

let flush_responder_pending responder =
  let pending = responder.pending in
  responder.pending <- "";
  pending

type pump_event = Send_response of string | Send_output of string

(* respond_to_terminal_queries factored pump: per chunk the
   response is sent first (only when the writer is still
   alive), then non-empty output; at stream end any pending
   partial query flushes to output.  Upstream channel capacity
   is 128 (terminal_query_channel_capacity); backpressure is
   the host layer's, ordering here is exact. *)
let respond_to_terminal_queries ~writer_alive chunks =
  let responder = terminal_query_responder_default () in
  let events = ref [] in
  List.iter
    (fun bytes ->
      let output, responses = terminal_query_process responder bytes in
      if responses <> "" && writer_alive () then
        events := Send_response responses :: !events;
      if output <> "" then events := Send_output output :: !events)
    chunks;
  let pending = flush_responder_pending responder in
  if pending <> "" then events := Send_output pending :: !events;
  List.rev !events

(* ================= spawn.rs ================= *)

type child_fds =
  | Fds_inherited of int list
  | Fds_attached of int list

let child_fds_for_pty fds = fds

let child_fds_slice_for_pipe = function
  | Fds_inherited fds | Fds_attached fds -> fds

type spawn_options = {
  tty : bool;
  stdin_open : bool;
  inherited_fds : child_fds;
}

type windows_sandbox_filesystem_overrides =
  M.windows_sandbox_filesystem_overrides = {
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  additional_deny_read_paths : string list;
  additional_deny_write_paths : string list;
}

type windows_sandbox_spawn_request = {
  permission_profile_json : string;
  workspace_roots : string list;
  windows_sandbox_level : string;
  proxy_enforced : bool;
  network_proxy_restricting_sid : string option;
  proxy_settings_mode : string;
  filesystem_overrides : windows_sandbox_filesystem_overrides option;
}

type spawn_request = {
  program : string;
  program_is_utf8 : bool;
  args : string list;
  cwd : string;
  env : (string * string) list;
  arg0 : string option;
  sandbox : M.sandbox_type;
  windows_sandbox : windows_sandbox_spawn_request option;
  tty : bool;
  stdin_open : bool;
  inherited_fds : child_fds;
}

let spawn_options_of_request req =
  { tty = req.tty;
    stdin_open = req.stdin_open;
    inherited_fds = req.inherited_fds }

let spawn_request_is_windows_restricted_token req =
  req.sandbox = M.Windows_restricted_token

let finish_spawn_wraps_terminal_queries ~tty = tty
let spawn_tracing_name = "codex.process.spawn"
let terminal_size_default = (24, 80)

let windows_spawn_unavailable_message =
  "Windows sandbox process spawn is unavailable on this platform"

let missing_windows_spawn_request_error =
  "missing Windows sandbox spawn request"

let windows_codex_home_error =
  "windows sandbox: failed to resolve codex_home"

let windows_program_not_utf8_error =
  "Windows sandbox program path is not UTF-8"

type host_platform = Host_linux | Host_macos | Host_windows

type spawn_dispatch =
  | Dispatch_windows_session
  | Dispatch_pty
  | Dispatch_pipe_stdin_open
  | Dispatch_pipe_no_stdin
  | Dispatch_unavailable of string

(* tty wins over stdin_open; the restricted-token backend is
   decided before either, and off Windows it bails regardless
   of tty. *)
let spawn_dispatch ~platform req =
  if spawn_request_is_windows_restricted_token req then
    match platform with
    | Host_windows -> Dispatch_windows_session
    | Host_linux | Host_macos ->
        Dispatch_unavailable windows_spawn_unavailable_message
  else if req.tty then Dispatch_pty
  else if req.stdin_open then Dispatch_pipe_stdin_open
  else Dispatch_pipe_no_stdin

let windows_session_command req = req.program :: req.args

(* Overrides mapping is field-for-field: Some [] stays Some [],
   platform-defaults and both deny lists are carried, never
   dropped or defaulted when overrides are present. *)
let windows_overrides_mapping overrides =
  match overrides with
  | None -> (None, false, None, [], [])
  | Some o ->
      ( o.read_roots_override,
        o.read_roots_include_platform_defaults,
        o.write_roots_override,
        o.additional_deny_read_paths,
        o.additional_deny_write_paths )

type windows_session_params = {
  command : string list;
  codex_home : string;
  timeout_ms : int option;
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  deny_read_paths_override : string list;
  deny_write_paths_override : string list;
  tty : bool;
  stdin_open : bool;
}

(* Error precedence on the Windows arm: missing spawn request,
   then codex_home resolution, then program UTF-8. *)
let spawn_windows_error_precedence req ~codex_home =
  match req.windows_sandbox with
  | None -> Error missing_windows_spawn_request_error
  | Some _windows -> (
      match codex_home with
      | None -> Error windows_codex_home_error
      | Some _ ->
          if req.program_is_utf8 then Ok ()
          else Error windows_program_not_utf8_error)

let windows_session_params_of_request req ~codex_home =
  match spawn_windows_error_precedence req ~codex_home with
  | Error _ as e -> e
  | Ok () -> (
      match (req.windows_sandbox, codex_home) with
      | Some windows, Some codex_home ->
          let read_roots, include_defaults, write_roots, deny_read,
              deny_write =
            windows_overrides_mapping windows.filesystem_overrides
          in
          Ok
            { command = windows_session_command req;
              codex_home;
              timeout_ms = None;
              read_roots_override = read_roots;
              read_roots_include_platform_defaults = include_defaults;
              write_roots_override = write_roots;
              deny_read_paths_override = deny_read;
              deny_write_paths_override = deny_write;
              tty = req.tty;
              stdin_open = req.stdin_open }
      | _ -> Error missing_windows_spawn_request_error)

(* ================= linux_pid_namespace.rs ================= *)

type linux_sandbox_pid_namespace = M.linux_sandbox_pid_namespace =
  | Isolate
  | Inherit

let linux_sandbox_pid_namespace_default = Isolate

let linux_sandbox_pid_namespace_of_string = function
  | "isolate" -> Ok Isolate
  | "inherit" -> Ok Inherit
  | _ -> Error "expected 'isolate' or 'inherit'"

let linux_sandbox_pid_namespace_to_string = function
  | Isolate -> "Isolate"
  | Inherit -> "Inherit"

let linux_sandbox_pid_namespace_equal a b = a = b

(* ================= lib.rs + transform error ================= *)

(* Non-Linux system_bwrap_warning is always None upstream. *)
let system_bwrap_warning_non_linux ~permission_profile_json:_ ~cwd:_ =
  None

type sandbox_transform_error =
  | Invalid_policy of string
  | Invalid_command_cwd of { cwd : string; source : string }
  | Invalid_sandbox_policy_cwd of { cwd : string; source : string }
  | Missing_linux_sandbox_executable
  | Sandbox_unavailable
  | Windows_mxc_preparation of string
  | Environment_network_proxy of string
  | Seatbelt_preparation of string
  | Wsl1_unsupported_for_bubblewrap
  | Seatbelt_unavailable
  | Windows_sandbox_preparation of string

let sandbox_transform_error_display ~wsl1_bwrap_warning = function
  | Invalid_policy e -> e
  | Invalid_command_cwd { cwd; source } ->
      Printf.sprintf "command cwd URI `%s` is not valid on this host: %s"
        cwd source
  | Invalid_sandbox_policy_cwd { cwd; source } ->
      Printf.sprintf
        "sandbox policy cwd URI `%s` is not valid on this host: %s" cwd
        source
  | Sandbox_unavailable ->
      "sandbox intent cannot be enforced on this executor"
  | Missing_linux_sandbox_executable ->
      "missing codex-linux-sandbox executable path"
  | Windows_mxc_preparation e ->
      Printf.sprintf "failed to prepare MXC sandbox: %s" e
  | Environment_network_proxy e ->
      Printf.sprintf "failed to prepare environment network proxy: %s" e
  | Seatbelt_preparation e ->
      Printf.sprintf "failed to prepare Seatbelt sandbox: %s" e
  | Wsl1_unsupported_for_bubblewrap -> wsl1_bwrap_warning
  | Seatbelt_unavailable -> "seatbelt sandbox is only available on macOS"
  | Windows_sandbox_preparation e ->
      Printf.sprintf "failed to prepare Windows sandbox: %s" e

let sandbox_transform_error_source_is_some = function
  | Invalid_policy _ | Invalid_command_cwd _ | Invalid_sandbox_policy_cwd _
    -> true
  | Missing_linux_sandbox_executable | Sandbox_unavailable
  | Windows_mxc_preparation _ | Environment_network_proxy _
  | Seatbelt_preparation _ | Wsl1_unsupported_for_bubblewrap
  | Seatbelt_unavailable | Windows_sandbox_preparation _ -> false

(* cfg gates: SeatbeltPreparation macOS only,
   Wsl1UnsupportedForBubblewrap Linux only, SeatbeltUnavailable
   non-macOS, WindowsSandboxPreparation Windows only. *)
let sandbox_transform_error_is_cfg_gated ~platform = function
  | Seatbelt_preparation _ -> platform <> Host_macos
  | Wsl1_unsupported_for_bubblewrap -> platform <> Host_linux
  | Seatbelt_unavailable -> platform = Host_macos
  | Windows_sandbox_preparation _ -> platform <> Host_windows
  | Invalid_policy _ | Invalid_command_cwd _
  | Invalid_sandbox_policy_cwd _ | Missing_linux_sandbox_executable
  | Sandbox_unavailable | Windows_mxc_preparation _
  | Environment_network_proxy _ -> false

type codex_err =
  | Codex_invalid_request of string
  | Codex_unsupported_operation of string
  | Codex_linux_sandbox_executable_not_provided

(* lib.rs From<SandboxTransformError> for CodexErr. *)
let codex_err_of_sandbox_transform_error ~wsl1_bwrap_warning error =
  let display = sandbox_transform_error_display ~wsl1_bwrap_warning in
  match error with
  | Invalid_policy _ | Invalid_command_cwd _
  | Invalid_sandbox_policy_cwd _ ->
      Codex_invalid_request (display error)
  | Sandbox_unavailable -> Codex_unsupported_operation (display error)
  | Missing_linux_sandbox_executable ->
      Codex_linux_sandbox_executable_not_provided
  | Environment_network_proxy message ->
      Codex_unsupported_operation message
  | Windows_mxc_preparation message ->
      Codex_unsupported_operation message
  | Seatbelt_preparation message -> Codex_unsupported_operation message
  | Wsl1_unsupported_for_bubblewrap ->
      Codex_unsupported_operation wsl1_bwrap_warning
  | Seatbelt_unavailable ->
      Codex_unsupported_operation
        "seatbelt sandbox is only available on macOS"
  | Windows_sandbox_preparation message ->
      Codex_unsupported_operation message

let lib_reexport_census =
  [ "ExecutableCandidate"; "find_executable_in_search_paths";
    "find_pre_sandbox_executable_in_path"; "find_system_bwrap_in_path";
    "system_bwrap_warning"; "CODEX_WINDOWS_MXC_ARG1";
    "windows_mxc_available"; "run_windows_mxc_main";
    "compatibility_sandbox_policy_for_permission_profile";
    "WindowsSandboxProxySettingsMode"; "LinuxSandboxPidNamespace";
    "SandboxCommand"; "SandboxExecRequest"; "SandboxExecutables";
    "SandboxManager"; "SandboxNetwork"; "SandboxSelection";
    "SandboxTransformError"; "SandboxTransformRequest"; "SandboxType";
    "SandboxablePreference"; "get_platform_sandbox";
    "WrappedSandboxCommand"; "with_managed_mitm_ca_readable_root";
    "FileContentsChecker"; "IntegrityFinding";
    "IntegrityFindingDetails"; "SandboxIntegrityRequest";
    "SpawnOptions"; "SpawnRequest"; "WindowsSandboxSpawnRequest";
    "spawn_process"; "SandboxDenial";
    "is_likely_executor_managed_sandbox_denied";
    "record_network_sandbox_violation";
    "WindowsSandboxFilesystemOverrides"; "executor_managed_proxy_routing";
    "managed_proxy_routing_for_windows_sandbox";
    "windows_sandbox_uses_elevated_backend" ]

(* ================= negative probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let out exit_code stdout stderr aggregated_output =
  { exit_code; stdout; stderr; aggregated_output }

let base_request =
  { program = "prog";
    program_is_utf8 = true;
    args = [ "a" ];
    cwd = "/ws";
    env = [];
    arg0 = None;
    sandbox = M.None_type;
    windows_sandbox = None;
    tty = false;
    stdin_open = false;
    inherited_fds = Fds_inherited [] }

let windows_request overrides =
  { base_request with
    sandbox = M.Windows_restricted_token;
    windows_sandbox =
      Some
        { permission_profile_json = "{}";
          workspace_roots = [ "/ws" ];
          windows_sandbox_level = "elevated";
          proxy_enforced = false;
          network_proxy_restricting_sid = None;
          proxy_settings_mode = "preserve";
          filesystem_overrides = overrides } }

let negative_probes =
  let detect = sandbox_denial_detect in
  let process chunks =
    let responder = terminal_query_responder_default () in
    List.fold_left
      (fun (output, responses) chunk ->
        let o, r = terminal_query_process responder chunk in
        (output ^ o, responses ^ r))
      ("", "") chunks
  in
  [ { probe_name = "violation-exit-zero-never-classifies";
      probe_passed =
        detect M.Linux_seccomp (out 0 "" "Operation not permitted" "")
        = None };
    { probe_name = "violation-none-backend-never-classifies";
      probe_passed =
        detect M.None_type (out 1 "" "Operation not permitted" "")
        = None };
    { probe_name = "violation-keyword-substring-allowance-kept";
      probe_passed =
        (* Upstream allowance: bare substring, not tightened. *)
        (match detect M.Linux_seccomp (out 1 "" "sandboxed ok" "") with
         | Some d -> d.reason = "policy_denied"
         | None -> false) };
    { probe_name = "violation-stderr-beats-stdout-and-aggregated";
      probe_passed =
        (match
           detect M.Macos_seatbelt
             (out 1 "bash: /a: Permission denied" "unrelated"
                "bash: /b: Operation not permitted")
         with
         | Some d ->
             d.reason = "permission_denied"
             && sandbox_denial_denied_path d = Some "/a"
         | None -> false) };
    { probe_name = "violation-keyword-table-order-within-section";
      probe_passed =
        (match
           detect M.Linux_seccomp
             (out 1 "" "sandbox: permission denied" "")
         with
         | Some d -> d.reason = "permission_denied"
         | None -> false) };
    { probe_name = "violation-sigsys-only-linux-seccomp";
      probe_passed =
        detect M.Macos_seatbelt (out (128 + 31) "" "" "") = None
        && (match detect M.Linux_seccomp (out (128 + 31) "" "" "") with
            | Some d -> d.reason = "sigsys" && d.output = None
            | None -> false)
        && not
             (is_likely_executor_managed_sandbox_denied
                (out (128 + 31) "" "" "")) };
    { probe_name = "violation-sigsys-with-message-prefers-message";
      probe_passed =
        (match
           detect M.Linux_seccomp (out (128 + 31) "" "seccomp" "")
         with
         | Some d -> d.reason = "policy_denied"
         | None -> false) };
    { probe_name = "violation-command-not-found-not-denial";
      probe_passed =
        detect M.Linux_seccomp (out 127 "" "command not found" "")
        = None };
    { probe_name = "violation-extract-second-marker-same-line";
      probe_passed =
        extract_denied_path_from_text
          "/a: permission denied; bar: operation not permitted"
        = Some "/a" };
    { probe_name = "violation-extract-relative-paths";
      probe_passed =
        extract_denied_path_from_text "x: ./rel: permission denied"
        = Some "./rel"
        && extract_denied_path_from_text "x: ../up: permission denied"
           = Some "../up"
        && extract_denied_path_from_text "x: rel: permission denied"
           = None };
    { probe_name = "violation-extract-quoted-path-strips-all-quotes";
      probe_passed =
        extract_denied_path_from_text
          "bash: \"'/a/b'\": operation not permitted"
        = Some "/a/b" };
    { probe_name = "violation-extract-crlf-lines";
      probe_passed =
        extract_denied_path_from_text
          "noise\r\nbash: /a: permission denied\r\n"
        = Some "/a"
        && rust_lines "a\r\nb\n" = [ "a"; "b" ]
        && rust_lines "" = [] };
    { probe_name = "violation-extract-non-ascii-path";
      probe_passed =
        extract_denied_path_from_text
          "bash: /private/tmp/\xc4\xb0-denied: Operation not permitted"
        = Some "/private/tmp/\xc4\xb0-denied" };
    { probe_name = "violation-record-message-unknown-path";
      probe_passed =
        sandbox_denial_record_message
          { backend = "linux_sandbox"; reason = "sigsys"; output = None }
        = "recorded sandbox violation: resource=filesystem \
           backend=linux_sandbox reason=sigsys path=unknown" };
    { probe_name = "violation-network-record-mode-unquoted-debug";
      probe_passed =
        record_network_sandbox_violation_message
          { blocked_protocol = "http";
            blocked_host = "example.com";
            blocked_port = Some 80;
            blocked_reason = "not_allowed";
            blocked_method = Some "GET";
            blocked_mode = Some Full;
            blocked_client = None;
            blocked_decision = Some "deny";
            blocked_source = None }
        = "recorded sandbox violation: resource=network \
           backend=managed_network_proxy protocol=http \
           host=example.com port=Some(80) reason=not_allowed \
           method=Some(\"GET\") mode=Some(Full) client=None \
           decision=Some(\"deny\") source=None" };
    { probe_name = "violation-network-record-string-debug-escapes";
      probe_passed =
        debug_option_string (Some "a\"b\\c") = "Some(\"a\\\"b\\\\c\")" };
    { probe_name = "terminal-plain-bytes-pass-through";
      probe_passed = process [ "hello" ] = ("hello", "") };
    { probe_name = "terminal-known-queries-answered-and-stripped";
      probe_passed =
        process [ "a\x1b[5nb\x1b[18tc\x1b[6nd" ]
        = ("abcd", "\x1b[0n\x1b[8;24;80t\x1b[1;1R") };
    { probe_name = "terminal-split-chunk-query";
      probe_passed =
        process [ "before\x1b["; "5n" ] = ("before", "\x1b[0n") };
    { probe_name = "terminal-dec-private-mode-unrecognized";
      probe_passed =
        process [ "\x1b[?1049$p" ] = ("", "\x1b[?1049;0$y") };
    { probe_name = "terminal-dec-mode-too-many-digits-not-answered";
      probe_passed =
        process [ "\x1b[?12345678901$p" ]
        = ("\x1b[?12345678901$p", "") };
    { probe_name = "terminal-dec-mode-empty-not-answered";
      probe_passed = process [ "\x1b[?$p" ] = ("\x1b[?$p", "") };
    { probe_name = "terminal-dec-mode-non-digit-not-answered";
      probe_passed = process [ "\x1b[?12a$p" ] = ("\x1b[?12a$p", "") };
    { probe_name = "terminal-unknown-csi-passes-through";
      probe_passed =
        process [ "\x1b[31mafter" ] = ("\x1b[31mafter", "") };
    { probe_name = "terminal-fresh-esc-flushes-pending";
      probe_passed =
        process [ "\x1b[5\x1b[6n" ] = ("\x1b[5", "\x1b[1;1R") };
    { probe_name = "terminal-non-csi-esc-passes-through";
      probe_passed = process [ "\x1bPz" ] = ("\x1bPz", "") };
    { probe_name = "terminal-overlong-csi-flushes-at-cap";
      probe_passed =
        let input = "\x1b[" ^ String.make 20 '1' in
        process [ input ] = (input, "") };
    { probe_name = "terminal-pump-response-before-output";
      probe_passed =
        respond_to_terminal_queries ~writer_alive:(fun () -> true)
          [ "x\x1b[6ny" ]
        = [ Send_response "\x1b[1;1R"; Send_output "xy" ] };
    { probe_name = "terminal-pump-dead-writer-drops-response";
      probe_passed =
        respond_to_terminal_queries ~writer_alive:(fun () -> false)
          [ "x\x1b[6ny" ]
        = [ Send_output "xy" ] };
    { probe_name = "terminal-pump-pending-flushes-at-end";
      probe_passed =
        respond_to_terminal_queries ~writer_alive:(fun () -> true)
          [ "x\x1b[5" ]
        = [ Send_output "x"; Send_output "\x1b[5" ] };
    { probe_name = "spawn-tty-wins-over-stdin-open";
      probe_passed =
        spawn_dispatch ~platform:Host_linux
          { base_request with tty = true; stdin_open = true }
        = Dispatch_pty };
    { probe_name = "spawn-pipe-arms";
      probe_passed =
        spawn_dispatch ~platform:Host_linux
          { base_request with stdin_open = true }
        = Dispatch_pipe_stdin_open
        && spawn_dispatch ~platform:Host_linux base_request
           = Dispatch_pipe_no_stdin };
    { probe_name = "spawn-windows-token-bails-off-windows-even-tty";
      probe_passed =
        spawn_dispatch ~platform:Host_linux
          { (windows_request None) with tty = true }
        = Dispatch_unavailable windows_spawn_unavailable_message
        && spawn_dispatch ~platform:Host_macos (windows_request None)
           = Dispatch_unavailable windows_spawn_unavailable_message
        && spawn_dispatch ~platform:Host_windows (windows_request None)
           = Dispatch_windows_session };
    { probe_name = "spawn-windows-error-precedence";
      probe_passed =
        spawn_windows_error_precedence
          { base_request with sandbox = M.Windows_restricted_token }
          ~codex_home:None
        = Error missing_windows_spawn_request_error
        && spawn_windows_error_precedence (windows_request None)
             ~codex_home:None
           = Error windows_codex_home_error
        && spawn_windows_error_precedence
             { (windows_request None) with program_is_utf8 = false }
             ~codex_home:(Some "/home")
           = Error windows_program_not_utf8_error };
    { probe_name = "spawn-windows-overrides-some-empty-preserved";
      probe_passed =
        (match
           windows_session_params_of_request
             (windows_request
                (Some
                   { read_roots_override = Some [];
                     read_roots_include_platform_defaults = true;
                     write_roots_override = Some [ "/w" ];
                     additional_deny_read_paths = [ "/dr" ];
                     additional_deny_write_paths = [ "/dw" ] }))
             ~codex_home:(Some "/home")
         with
         | Ok p ->
             p.read_roots_override = Some []
             && p.read_roots_include_platform_defaults
             && p.write_roots_override = Some [ "/w" ]
             && p.deny_read_paths_override = [ "/dr" ]
             && p.deny_write_paths_override = [ "/dw" ]
             && p.timeout_ms = None && p.command = [ "prog"; "a" ]
         | Error _ -> false) };
    { probe_name = "spawn-windows-overrides-none-defaults";
      probe_passed =
        (match
           windows_session_params_of_request (windows_request None)
             ~codex_home:(Some "/home")
         with
         | Ok p ->
             p.read_roots_override = None
             && not p.read_roots_include_platform_defaults
             && p.write_roots_override = None
             && p.deny_read_paths_override = []
             && p.deny_write_paths_override = []
         | Error _ -> false) };
    { probe_name = "spawn-options-projection";
      probe_passed =
        spawn_options_of_request
          { base_request with
            tty = true;
            inherited_fds = Fds_attached [ 3; 4 ] }
        = { tty = true;
            stdin_open = false;
            inherited_fds = Fds_attached [ 3; 4 ] }
        && child_fds_slice_for_pipe (Fds_attached [ 3; 4 ]) = [ 3; 4 ]
        && finish_spawn_wraps_terminal_queries ~tty:true
        && not (finish_spawn_wraps_terminal_queries ~tty:false) };
    { probe_name = "pid-namespace-parse-exact";
      probe_passed =
        linux_sandbox_pid_namespace_of_string "isolate" = Ok Isolate
        && linux_sandbox_pid_namespace_of_string "inherit" = Ok Inherit
        && linux_sandbox_pid_namespace_of_string "Isolate"
           = Error "expected 'isolate' or 'inherit'"
        && linux_sandbox_pid_namespace_of_string " isolate"
           = Error "expected 'isolate' or 'inherit'"
        && linux_sandbox_pid_namespace_of_string ""
           = Error "expected 'isolate' or 'inherit'"
        && linux_sandbox_pid_namespace_default = Isolate };
    { probe_name = "lib-non-linux-bwrap-warning-none";
      probe_passed =
        system_bwrap_warning_non_linux ~permission_profile_json:"{}"
          ~cwd:"/ws"
        = None };
    { probe_name = "lib-transform-error-codex-err-mapping";
      probe_passed =
        codex_err_of_sandbox_transform_error ~wsl1_bwrap_warning:"W"
          (Invalid_policy "bad")
        = Codex_invalid_request "bad"
        && codex_err_of_sandbox_transform_error ~wsl1_bwrap_warning:"W"
             Sandbox_unavailable
           = Codex_unsupported_operation
               "sandbox intent cannot be enforced on this executor"
        && codex_err_of_sandbox_transform_error ~wsl1_bwrap_warning:"W"
             Missing_linux_sandbox_executable
           = Codex_linux_sandbox_executable_not_provided
        && codex_err_of_sandbox_transform_error ~wsl1_bwrap_warning:"W"
             (Environment_network_proxy "proxy down")
           = Codex_unsupported_operation "proxy down"
        && codex_err_of_sandbox_transform_error ~wsl1_bwrap_warning:"W"
             Wsl1_unsupported_for_bubblewrap
           = Codex_unsupported_operation "W" };
    { probe_name = "lib-transform-error-display-and-source";
      probe_passed =
        sandbox_transform_error_display ~wsl1_bwrap_warning:"W"
          (Seatbelt_preparation "x")
        = "failed to prepare Seatbelt sandbox: x"
        && sandbox_transform_error_display ~wsl1_bwrap_warning:"W"
             (Windows_sandbox_preparation "y")
           = "failed to prepare Windows sandbox: y"
        && sandbox_transform_error_source_is_some (Invalid_policy "x")
        && not
             (sandbox_transform_error_source_is_some
                (Windows_mxc_preparation "x")) };
    { probe_name = "lib-transform-error-cfg-gates";
      probe_passed =
        sandbox_transform_error_is_cfg_gated ~platform:Host_linux
          (Seatbelt_preparation "x")
        && not
             (sandbox_transform_error_is_cfg_gated ~platform:Host_macos
                (Seatbelt_preparation "x"))
        && sandbox_transform_error_is_cfg_gated ~platform:Host_macos
             Seatbelt_unavailable
        && sandbox_transform_error_is_cfg_gated ~platform:Host_linux
             (Windows_sandbox_preparation "x")
        && List.length lib_reexport_census = 39
        && terminal_query_channel_capacity = 128
        && spawn_tracing_name = "codex.process.spawn"
        && terminal_size_default = (24, 80)
        && not platform_verified } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
  && not platform_verified
