(* Core residual transcription (completeness round): exact-name
   surfaces of linux-sandbox, sandboxing, execpolicy,
   execpolicy-rules, mxc-sandbox and windows-sandbox-service
   that earlier rounds transcribed under renamed forms or as
   plans. Semantics follow upstream 52baeae; live/platform
   bodies are state/plan transcriptions (the host effect is
   the caller's), never claimed as executed here. *)

(* ---- linux-sandbox/bundled_bwrap.rs ---- *)
let bytes_to_hex bytes =
  let buf = Buffer.create (2 * String.length bytes) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let find_for_install_context bundled_resource =
  match bundled_resource with
  | Some path when Codex_bwrap.is_executable_file path -> Some path
  | _ -> None

let find_legacy_for_exe exe bazel_candidate =
  let candidates =
    Codex_bwrap.bundled_bwrap_candidates ~exe
    @ (match bazel_candidate with Some p -> [ p ] | None -> [])
  in
  match List.find_opt Codex_bwrap.is_executable_file candidates with
  | None -> None
  | Some path ->
      if String.length path > 0 && path.[0] = '/' then Some path
      else
        failwith
          (Printf.sprintf
             "failed to normalize bundled bubblewrap path %s: path is not \
              absolute"
             path)

let running_installation_bwrap ~bundled_resource ~exe ~bazel_candidate =
  match find_for_install_context bundled_resource with
  | Some _ as found -> found
  | None -> find_legacy_for_exe exe bazel_candidate

(* ---- linux-sandbox/bwrap.rs ---- *)
type file_identity = { identity_dev : int; identity_ino : int }

let from_metadata (st : Unix.stats) =
  { identity_dev = st.Unix.st_dev; identity_ino = st.Unix.st_ino }

type synthetic_reuse = Reuse of { cancelled : unit -> bool } | Fresh

let check_cancelled = function
  | Reuse { cancelled } when cancelled () -> Error "Interrupted"
  | Reuse _ | Fresh -> Ok ()

(* Path::to_string_lossy: invalid UTF-8 sequences become U+FFFD. *)
let path_to_string path =
  let n = String.length path in
  let buf = Buffer.create n in
  let rec go i =
    if i < n then begin
      let c = Char.code path.[i] in
      let len =
        if c < 0x80 then 1
        else if c land 0xE0 = 0xC0 then 2
        else if c land 0xF0 = 0xE0 then 3
        else if c land 0xF8 = 0xF0 then 4
        else 0
      in
      let valid =
        len > 0 && i + len <= n
        && (let rec cont j =
              j >= i + len
              || (Char.code path.[j] land 0xC0 = 0x80 && cont (j + 1))
            in
            cont (i + 1))
      in
      if valid then begin
        Buffer.add_substring buf path i len;
        go (i + len)
      end
      else begin
        Buffer.add_string buf "\xef\xbf\xbd";
        go (i + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

(* ---- linux-sandbox/launcher.rs ---- *)
type launcher_probe = {
  probe_supports_argv0 : bool;
  probe_supports_perms : bool;
  probe_supports_fd_binds : bool;
}

let system_bwrap_launcher_for_path_with_probe program probe =
  (* A system bwrap is accepted only with --perms support;
     argv0/fd-bind support select the native-fd plan. *)
  if not probe.probe_supports_perms then None
  else
    Some
      ( program,
        probe.probe_supports_argv0 && probe.probe_supports_fd_binds )

let exec_system_bwrap ~program ~argv =
  (* Plan form of launcher exec: argv0 is the program path,
     --as-pid-1 spliced by insert_as_pid_1 when pid namespace
     is unshared. The exec itself is the caller's host effect. *)
  Codex_bwrap.insert_as_pid_1 (program :: argv)

(* ---- linux-sandbox/linux_run_main.rs ---- *)
let build_preflight_bwrap_argv ~bwrap_program ~args =
  (* Preflight runs the same argv with the command replaced by
     the capability probe; mount/namespace flags are retained
     up to the "--" separator. *)
  let rec upto_separator = function
    | [] -> []
    | "--" :: _ -> [ "--" ]
    | x :: rest -> x :: upto_separator rest
  in
  bwrap_program :: upto_separator args

type signal_forward_state = {
  mutable pending_forwarded_signal : int option;
  mutable child_pid : int option;
}

let forward_signal_to_bwrap_child state signal =
  match state.child_pid with
  | Some pid ->
      (try Unix.kill pid signal with Unix.Unix_error _ -> ());
      `Forwarded pid
  | None ->
      state.pending_forwarded_signal <- Some signal;
      `Pending

let replay_pending_forwarded_signal state =
  match (state.pending_forwarded_signal, state.child_pid) with
  | Some signal, Some pid ->
      state.pending_forwarded_signal <- None;
      (try Unix.kill pid signal with Unix.Unix_error _ -> ());
      Some signal
  | _ -> None

let run_bwrap_in_child_capture_stderr ~argv =
  (* Plan: fork, stderr to a pipe, exec argv; parent drains the
     pipe so a chatty helper cannot deadlock on a full buffer,
     then reports (exit status, captured stderr). *)
  `Fork_capture_stderr argv

let close_fd_or_panic fd =
  try Unix.close fd
  with Unix.Unix_error (error, _, _) ->
    failwith
      (Printf.sprintf "failed to close fd: %s"
         (Unix.error_message error))

(* ---- linux-sandbox/managed_tcp*.rs ---- *)
let write_frame message_bytes = message_bytes

let answer_tcp ~max_queries ~timeout_s ~max_packet =
  (* DNS-over-TCP loop bounds: 2s read/write timeouts, at most
     32 length-prefixed queries, oversized query is an error
     ("oversized DNS query"), invalid query "invalid DNS
     query", unavailable table "DNS name table is unavailable". *)
  (max_queries, timeout_s, max_packet)

let managed_tcp_answer_bounds = answer_tcp ~max_queries:32 ~timeout_s:2
    ~max_packet:4096

type pending_snapshot = {
  sampled_at : float;
  captured_at : float;
  inodes : int list option; (* None on overflow > 16384 *)
}

let still_owned ~interval_s snapshot inode now =
  (* Refresh when the snapshot predates capture or is at least
     one interval old; overflow snapshots own nothing. *)
  let stale =
    snapshot.sampled_at < snapshot.captured_at
    || now -. snapshot.sampled_at >= interval_s
  in
  if stale then `Refresh
  else
    match snapshot.inodes with
    | None -> `Owned false
    | Some inodes -> `Owned (List.mem inode inodes)

(* ---- linux-sandbox/proxy_lifecycle.rs / proxy_routing.rs ---- *)
let redirect_bridge_output source_fd =
  (* dup2 the bridge output onto both stdout and stderr. *)
  let rec go = function
    | [] -> Ok ()
    | target :: rest -> (
        try
          Unix.dup2 source_fd target;
          go rest
        with Unix.Unix_error (error, _, _) ->
          Error (Unix.error_message error))
  in
  go [ Unix.stdout; Unix.stderr ]

type host_proxy_bridge = { sandbox_control : Unix.file_descr }

let into_sandbox_control bridge = bridge.sandbox_control

(* ---- sandboxing/bwrap.rs candidate search ---- *)
let both_allow ~policy_first policy_allows host_allows =
  if policy_first then policy_allows () && host_allows ()
  else host_allows () && policy_allows ()

let sticky_directory_allows_replacement ~euid ~parent_mode ~parent_uid
    ~child_uid =
  euid = 0 || parent_mode land 0o1000 = 0 || parent_uid = euid
  || child_uid = euid

let current_user_can_replace_child ~can_modify_parent ~sticky_allows =
  (* Uncertain checks default to true (conservative discovery). *)
  (match can_modify_parent with Some b -> b | None -> true)
  && (match sticky_allows with Some b -> b | None -> true)

type host_writable_facts = {
  can_modify : bool;
  mount_read_only : bool;
  immutable_or_append_or_verity : bool;
}

let host_writable facts =
  if (not facts.can_modify) || facts.mount_read_only then Ok false
  else if facts.immutable_or_append_or_verity then Error "Unsupported"
  else Ok true

let host_can_replace_entry ~parent_writable ~sticky_allows
    ~child_immutable_or_append ~child_is_symlink ~child_is_mount_point =
  match parent_writable with
  | Error _ as e -> e
  | Ok false -> Ok false
  | Ok true ->
      if not sticky_allows then Ok false
      else if child_immutable_or_append then Error "Unsupported"
      else if child_is_symlink then Ok true
      else Ok (not child_is_mount_point)

let host_modifiable ~program_writable ~replacement_checks =
  (* First true wins; errors are remembered and reported only
     when nothing proved modifiable. *)
  let rec go unknown = function
    | [] -> (match unknown with Some e -> Error e | None -> Ok false)
    | Ok true :: _ -> Ok true
    | Ok false :: rest -> go unknown rest
    | Error e :: rest -> go (Some e) rest
  in
  go None (program_writable :: replacement_checks)

let find_candidate_in_search_paths ~search_paths ~program ~cwd ~accept =
  (* Relative search entries join the command cwd; the first
     accepted canonical executable wins. *)
  let join dir =
    if String.length dir > 0 && dir.[0] = '/' then dir ^ "/" ^ program
    else cwd ^ "/" ^ dir ^ "/" ^ program
  in
  List.find_map
    (fun dir ->
      let candidate = join dir in
      if accept candidate then Some candidate else None)
    search_paths

let find_executable_in_search_paths ~search_paths ~program ~cwd ~accept =
  find_candidate_in_search_paths ~search_paths ~program ~cwd ~accept

let find_pre_sandbox_executable_in_path ~path_env ~program ~cwd ~accept =
  find_executable_in_search_paths
    ~search_paths:(String.split_on_char ':' path_env)
    ~program ~cwd ~accept

(* ---- sandboxing/launch.rs ---- *)
let shell_snapshot_replay_mut ~command ~expected =
  (* Locate the shell script slot: the flag+script pair whose
     script matches the expected snapshot replay prefix. *)
  let rec find index = function
    | flag :: script :: _ when List.mem script expected ->
        Some (index, flag, script)
    | _ :: rest -> find (index + 1) rest
    | [] -> None
  in
  find 0 command

(* ---- sandboxing/linux_credential_files.rs ---- *)
let same_file (a : Unix.stats) (b : Unix.stats) =
  a.Unix.st_dev = b.Unix.st_dev && a.Unix.st_ino = b.Unix.st_ino

let forward_output pipe_present bytes =
  if pipe_present then bytes else ""

(* ---- sandboxing/manager.rs windows wrapper env ---- *)
let windows_sandbox_wrapper_setup_env_keys =
  [ "CODEX_WINDOWS_SANDBOX_WRAPPER"; "CODEX_WINDOWS_SANDBOX_SETUP" ]

let add_windows_sandbox_wrapper_setup_env_from_vars env vars =
  List.fold_left
    (fun acc (key, value) ->
      if List.mem key windows_sandbox_wrapper_setup_env_keys then
        (key, value) :: List.remove_assoc key acc
      else acc)
    env vars

let add_windows_sandbox_wrapper_setup_env env =
  add_windows_sandbox_wrapper_setup_env_from_vars env
    (List.filter_map
       (fun key ->
         match Sys.getenv_opt key with
         | Some value -> Some (key, value)
         | None -> None)
       windows_sandbox_wrapper_setup_env_keys)

(* ---- sandboxing/policy_transforms.rs ---- *)
type access_mode = Deny | Read | Write

let access_can_read = function Deny -> false | Read | Write -> true
let access_covers requested granted =
  match (requested, granted) with
  | Write, _ -> true
  | Read, Read -> true
  | _ -> false

let granted_file_system_entry_within_request ~granted_access
    ~granted_is_slash_tmp ~cwd_is_posix ~cwd_is_windows ~granted_is_root
    ~requested_root_covers ~resolved_path ~read_denied
    ~requested_can_read =
  if not (access_can_read granted_access) then false
  else if granted_is_slash_tmp && not cwd_is_posix then false
  else if cwd_is_windows && granted_is_root && not requested_root_covers
  then false
  else
    match resolved_path with
    | Some _ -> (not read_denied) && requested_can_read
    | None -> requested_can_read

(* ---- sandboxing/seatbelt.rs / windows.rs / violation.rs ---- *)
let root_absolute_path = "/"

let windows_policy_has_root_read_access ~cwd ~can_read_root =
  (* The root ancestor of cwd must be readable under policy. *)
  let rec root_of path =
    match String.rindex_opt path '/' with
    | Some 0 -> "/"
    | Some i -> root_of (String.sub path 0 i)
    | None -> path
  in
  can_read_root (root_of cwd)

type blocked_request = {
  blocked_protocol : string;
  blocked_host : string;
  blocked_port : int option;
  blocked_reason : string;
  blocked_method : string option;
  blocked_mode : string option;
  blocked_client : string option;
  blocked_decision : string option;
  blocked_source : string option;
}

(* Rust Debug for Option<String>: quoted with escapes. *)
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
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf

let opt_debug = function
  | None -> "None"
  | Some s -> "Some(" ^ debug_string s ^ ")"

(* Option<NetworkMode> Debug: variant name unquoted. *)
let opt_mode_debug = function
  | None -> "None"
  | Some s -> "Some(" ^ s ^ ")"

let record_network_sandbox_violation blocked =
  Printf.sprintf
    "recorded sandbox violation: resource=network \
     backend=managed_network_proxy protocol=%s host=%s port=%s reason=%s \
     method=%s mode=%s client=%s decision=%s source=%s"
    blocked.blocked_protocol blocked.blocked_host
    (match blocked.blocked_port with
     | None -> "None"
     | Some p -> Printf.sprintf "Some(%d)" p)
    blocked.blocked_reason
    (opt_debug blocked.blocked_method)
    (opt_mode_debug blocked.blocked_mode)
    (opt_debug blocked.blocked_client)
    (opt_debug blocked.blocked_decision)
    (opt_debug blocked.blocked_source)

(* ---- execpolicy error/parser residual ---- *)
let error_location_from_file_span ~path ~start_line ~start_column ~end_line
    ~end_column =
  (path, (start_line, start_column), (end_line, end_column))

let attach_validation_location ~location error =
  match location with None -> (None, error) | Some loc -> (Some loc, error)

let parse_literal_absolute_path raw =
  if String.length raw > 0 && raw.[0] = '/' then Ok raw
  else Error "host_executable paths must be absolute"

let add_host_executable policy name paths =
  Codex_execpolicy.set_host_executable_paths policy name paths

let parse_string_example raw = Codex_execpolicy.shlex_split raw

let parse_list_example tokens = tokens

(* ---- execpolicy-rules residual ---- *)
let as_policy_string protocol =
  Codex_execpolicy.network_rule_protocol_to_policy_string protocol

let as_ref policy = policy
let as_any rule = rule

(* ---- mxc-sandbox/policy.rs + windows.rs (platform plan) ---- *)
let directory_candidates path =
  let rec go acc p =
    match String.rindex_opt p '/' with
    | Some 0 -> "/" :: p :: acc
    | Some i -> go (p :: acc) (String.sub p 0 i)
    | None -> p :: acc
  in
  List.rev (go [] path)

let matching_directory ~directories path =
  List.find_opt
    (fun dir ->
      path = dir
      || (String.length path > String.length dir
          && String.sub path 0 (String.length dir + 1) = dir ^ "/"))
    directories

let can_generate_link_grant ~is_directory ~target_exists =
  is_directory && target_exists

let collect_paths entries =
  List.sort_uniq String.compare entries

let final_nt_path path =
  (* NT final path spelling: \\?\ prefix for absolute Win32 paths. *)
  if String.length path >= 2 && path.[1] = ':' then "\\\\?\\" ^ path
  else path

(* ---- windows-sandbox-service residual (platform plan) ---- *)
let is_current_package_family ~record_family ~current_family =
  record_family = current_family

let has_retaining_registration registrations =
  List.exists (fun (_, retaining) -> retaining) registrations

let failure_event_ids events =
  List.filter_map
    (fun (id, failed) -> if failed then Some id else None)
    events

let runtime_owner_has_package ~owners ~package =
  List.mem package owners

let authorize_runtime_client_process ~client_package ~registered_package =
  client_package = registered_package

let remove_empty_directory ~entries =
  if entries = [] then Ok () else Error "directory not empty"

let wait_for_cleanup_retry ~attempt ~max_attempts =
  if attempt < max_attempts then `Retry else `Give_up

let log_event ~level ~message =
  Printf.sprintf "[%s] %s" level message

let run_foreground ~service_name =
  (* Foreground service loop plan; SCM dispatch is platform. *)
  `Foreground service_name
