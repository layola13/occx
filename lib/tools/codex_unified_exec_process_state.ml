(* Unified-exec long tail: process state, command-session
   snapshots, shell-snapshot eligibility/requests, stdin
   approval review, one-shot outcome rules, async output
   watcher chunking.
   Upstream: core/src/unified_exec/{process_state,
   command_sessions,shell_snapshot,stdin_approval,oneshot,
   async_watcher}.rs, core/src/exec.rs
   MAX_EXEC_OUTPUT_DELTAS_PER_CALL.
   Session/process transports stay with the session line; the
   pure decisions and wording are transcribed here.
   ococ reuse: PTY engine is codex_exec.ml (ococ forkpty);
   nothing here needs it. *)

module Json = Codex_json

(* ---- process_state.rs ---- *)

type process_state = {
  mutable has_exited : bool;
  mutable cleanup_complete : bool;
  mutable exit_code : int option;
  mutable failure_message : string option;
  mutable sandbox_denied : bool;
}

let process_state_default () =
  {
    has_exited = false;
    cleanup_complete = false;
    exit_code = None;
    failure_message = None;
    sandbox_denied = false;
  }

let process_state_exited state exit_code =
  state.has_exited <- true;
  state.exit_code <- exit_code

let process_state_failed state message =
  state.has_exited <- true;
  state.failure_message <- Some message

(* ---- command_sessions.rs ---- *)

type command_session_status = Running | Exited

type command_session = {
  session_id : int;
  status : command_session_status;
  in_use : bool;
}

type command_session_entry_view = {
  process_id : int;
  initial_exec_command_active : bool;
  has_exited : bool;
  interaction_locked : bool;
}

(* Handles stay private until initial collection finishes. *)
let command_sessions_state entries =
  entries
  |> List.filter (fun e -> not e.initial_exec_command_active)
  |> List.map (fun e ->
         {
           session_id = e.process_id;
           status = (if e.has_exited then Exited else Running);
           in_use = e.interaction_locked;
         })

(* ---- shell_snapshot.rs ---- *)

type shell_type = Bash | Zsh | Sh | Power_shell | Cmd | Other_shell

let shell_snapshot_shell_supported = function
  | Bash | Zsh | Sh -> true
  | Power_shell | Cmd | Other_shell -> false

type shell_info = { name : string; path : string }

type shell_snapshot_request = { scope_id : string; shell : shell_info }

let shell_snapshot_scope_id ~thread_id ~environment_id =
  thread_id ^ ":" ^ environment_id

(* shell_snapshot_request gate. *)
let make_shell_snapshot_request ~feature_enabled ~snapshot_v2_supported
    ~selection_cwd ~cwd ~is_posix_login ~thread_id ~environment_id ~shell =
  if
    (not feature_enabled) || not snapshot_v2_supported
    || selection_cwd <> cwd || not is_posix_login
  then None
  else
    Some
      {
        scope_id = shell_snapshot_scope_id ~thread_id ~environment_id;
        shell;
      }

(* prewarm_shell_snapshots session-level gate. *)
let prewarm_shell_snapshots_allowed ~feature_enabled
    ~exec_command_registered ~project_untrusted ~approval_unless_trusted
    ~any_managed_network ~network_proxy_enabled =
  feature_enabled && exec_command_registered && not project_untrusted
  && not approval_unless_trusted && not any_managed_network
  && not network_proxy_enabled

(* Per-environment prewarm skip rule: remote, unsupported,
   no-login-shell and managed-network environments stay on the
   lazy capture path. *)
let prewarm_environment_allowed ~is_remote ~snapshot_v2_supported
    ~allow_login_shell ~has_network_policy ~shell_type =
  (not is_remote) && snapshot_v2_supported && allow_login_shell
  && not has_network_policy
  && shell_snapshot_shell_supported shell_type

let shell_snapshot_warmup_process_id uuid =
  "shell-snapshot-warmup-" ^ uuid

(* ---- stdin_approval.rs ---- *)

type terminal_sandbox_source = Native | Executor

type sandbox_permissions =
  | Use_default
  | With_additional_permissions
  | Require_escalated

let sandbox_permissions_requires_escalated = function
  | Require_escalated -> true
  | Use_default | With_additional_permissions -> false

(* Permission-profile comparison is by value; the sandbox line
   owns the profile type, so callers pass equality facts. *)
type terminal_permissions = {
  launch_permissions : sandbox_permissions;
  filesystem_escalated : bool;
  sandbox_disabled : bool;
  has_internal_permissions : bool;
  additional_permissions : Json.t option;
}

type stdin_review_inputs = {
  current_has_denied_reads : bool;
  file_system_context_matches : bool;
  policy_matches_current : bool;
  launch_profile_is_baseline_plus_internal : bool;
}

(* review_requirement: approval cannot retrofit denied reads
   onto a running process. *)
let stdin_review_requirement permissions inputs =
  let bypassed =
    sandbox_permissions_requires_escalated permissions.launch_permissions
  in
  if
    inputs.current_has_denied_reads
    && (bypassed || not inputs.file_system_context_matches)
  then
    Error
      "this terminal cannot enforce the current denied-read restrictions; \
       start a new terminal"
  else
    Ok
      (if
         bypassed || permissions.filesystem_escalated
         || not inputs.policy_matches_current
       then Require_escalated
       else if inputs.launch_profile_is_baseline_plus_internal then Use_default
       else With_additional_permissions)

(* approval_reason: stable text; internal paths never enter. *)
let stdin_approval_reason permissions sandbox_permissions =
  let authority =
    if
      sandbox_permissions_requires_escalated permissions.launch_permissions
    then
      "This terminal was launched outside the sandbox, bypassing any managed \
       network proxy."
    else if permissions.filesystem_escalated then
      "This terminal has approved broader filesystem access; denied reads \
       are still enforced."
    else if permissions.sandbox_disabled then
      "This terminal runs without a filesystem sandbox."
    else
      match sandbox_permissions with
      | Use_default -> "This terminal uses the current permissions."
      | With_additional_permissions ->
          "This terminal retains additional permissions."
      | Require_escalated ->
          "This terminal retains sandbox or network settings that differ \
           from the current permissions."
  in
  let reason = "Send input to an existing terminal. " ^ authority in
  let reason =
    if permissions.has_internal_permissions then
      reason ^ " It also has an internal filesystem grant."
    else reason
  in
  let reason =
    reason
    ^ " The cwd is its launch directory; the terminal's current directory \
       and state may have changed."
  in
  match permissions.additional_permissions with
  | Some grants ->
      Printf.sprintf "%s Retained grants: %s." reason (Json.to_string grants)
  | None -> reason

(* stdin_approval early gate: empty input, pipe interrupt byte
   and feature-off skip review entirely. *)
let stdin_approval_skipped ~input ~tty ~feature_enabled =
  input = "" || ((not tty) && input = "\x03") || not feature_enabled

let stdin_approval_environment_missing =
  "cannot access the terminal's original environment; select it before \
   retrying"

let stdin_approval_nul_input =
  "terminal input contains a NUL byte and cannot be reviewed safely"

(* additional_permissions_preapproved: granular policy without
   sandbox approval + retained grants still active verbatim. *)
let additional_permissions_preapproved ~granular_without_sandbox_approval
    ~sandbox_permissions ~retained_file_system ~current_file_system
    ~retained_network_enabled ~current_network_enabled =
  granular_without_sandbox_approval
  && sandbox_permissions = With_additional_permissions
  && retained_file_system = current_file_system
  && (retained_network_enabled <> Some true
      || current_network_enabled = Some true)

type write_stdin_approval_action = {
  id : string;
  approval_id : string;
  environment_id : string;
  process_id : int;
  original_command : string list;
  input : string;
  cwd : string;
  tty : bool;
  sandbox_permissions : sandbox_permissions;
  additional_permissions : Json.t option;
  additional_permissions_preapproved : bool;
}

(* ---- oneshot.rs ---- *)

type oneshot_outcome = Timed_out | Exited | Failed | Cancelled

let oneshot_outcome_as_str = function
  | Timed_out -> "timed_out"
  | Exited -> "exited"
  | Failed -> "failed"
  | Cancelled -> "cancelled"

let oneshot_outcome ~timed_out ~result_ok =
  if timed_out then Timed_out else if result_ok then Exited else Failed

let oneshot_timeout_too_large = "timeout_ms is too large"
let oneshot_command_cancelled = "command cancelled"

(* Timed-out one-shot output drops the resumable process id. *)
let oneshot_process_id ~timed_out process_id =
  if timed_out then None else process_id

(* ---- async_watcher.rs ---- *)

let trailing_output_grace_ms = 100
let unified_exec_output_delta_max_bytes = 8192
let max_exec_output_deltas_per_call = 10_000

(* Rust std::str::from_utf8 error shape: (valid_up_to,
   error_len) where error_len is None for an incomplete scalar
   at the end.  Second-byte ranges reject overlong forms,
   surrogates and values above U+10FFFF exactly as std does. *)
let utf8_error bytes start =
  let len = String.length bytes in
  let byte i = Char.code bytes.[i] in
  let cont i = i < len && byte i land 0xC0 = 0x80 in
  let rec scan i =
    if i >= len then None
    else
      let b = byte i in
      if b < 0x80 then scan (i + 1)
      else if b >= 0xC2 && b <= 0xDF then
        if i + 1 >= len then Some (i - start, None)
        else if cont (i + 1) then scan (i + 2)
        else Some (i - start, Some 1)
      else if b >= 0xE0 && b <= 0xEF then
        let lo, hi =
          if b = 0xE0 then (0xA0, 0xBF)
          else if b = 0xED then (0x80, 0x9F)
          else (0x80, 0xBF)
        in
        if i + 1 >= len then Some (i - start, None)
        else if byte (i + 1) < lo || byte (i + 1) > hi then
          Some (i - start, Some 1)
        else if i + 2 >= len then Some (i - start, None)
        else if cont (i + 2) then scan (i + 3)
        else Some (i - start, Some 2)
      else if b >= 0xF0 && b <= 0xF4 then
        let lo, hi =
          if b = 0xF0 then (0x90, 0xBF)
          else if b = 0xF4 then (0x80, 0x8F)
          else (0x80, 0xBF)
        in
        if i + 1 >= len then Some (i - start, None)
        else if byte (i + 1) < lo || byte (i + 1) > hi then
          Some (i - start, Some 1)
        else if i + 2 >= len then Some (i - start, None)
        else if not (cont (i + 2)) then Some (i - start, Some 2)
        else if i + 3 >= len then Some (i - start, None)
        else if cont (i + 3) then scan (i + 4)
        else Some (i - start, Some 3)
      else Some (i - start, Some 1)
  in
  scan start

(* utf8_boundary (async_watcher.rs): scan only the last three
   bytes; malformed sequences are batched through, only a
   potentially incomplete scalar suffix is held back. *)
let utf8_boundary bytes =
  let len = String.length bytes in
  let rec go boundary =
    if boundary >= len then len
    else
      match utf8_error bytes boundary with
      | None -> len
      | Some (valid_up_to, Some invalid_len) ->
          go (boundary + valid_up_to + invalid_len)
      | Some (valid_up_to, None) -> boundary + valid_up_to
  in
  go (max 0 (len - 3))

(* Buffer<MAX_BYTES> chunking state machine: push returns the
   frames to emit (quota applied by the emitter), finish
   flushes the pending incomplete suffix. *)
type output_delta_buffer = { mutable pending : string; max_bytes : int }

let make_output_delta_buffer ?(max_bytes = unified_exec_output_delta_max_bytes)
    () =
  { pending = ""; max_bytes }

let output_delta_push buffer bytes =
  let frames = ref [] in
  if buffer.pending = "" && String.length bytes <= buffer.max_bytes then begin
    let complete = utf8_boundary bytes in
    buffer.pending <-
      String.sub bytes complete (String.length bytes - complete);
    let frame = String.sub bytes 0 complete in
    if frame <> "" then frames := [ frame ]
  end
  else begin
    let rest = ref bytes in
    let continue = ref true in
    while !continue do
      let space = max 0 (buffer.max_bytes - String.length buffer.pending) in
      let take = min space (String.length !rest) in
      let chunk =
        buffer.pending ^ String.sub !rest 0 take
      in
      rest := String.sub !rest take (String.length !rest - take);
      let complete = utf8_boundary chunk in
      buffer.pending <-
        String.sub chunk complete (String.length chunk - complete);
      let frame = String.sub chunk 0 complete in
      if frame = "" then continue := false
      else frames := frame :: !frames
    done
  end;
  List.rev !frames

let output_delta_finish buffer =
  let pending = buffer.pending in
  buffer.pending <- "";
  if pending = "" then [] else [ pending ]

(* Emitter quota: a frame is built only while quota remains;
   empty frames do not consume quota. *)
type output_delta_emitter = { mutable remaining_deltas : int }

let make_output_delta_emitter () =
  { remaining_deltas = max_exec_output_deltas_per_call }

let output_delta_emit emitter frame =
  if emitter.remaining_deltas <= 0 then false
  else if frame = "" then false
  else begin
    emitter.remaining_deltas <- emitter.remaining_deltas - 1;
    true
  end

(* resolve_aggregated_output + failed-end aggregation. *)
let resolve_aggregated_output ~transcript_retained_bytes ~transcript
    ~fallback =
  if transcript_retained_bytes = 0 then fallback else transcript

let failed_exec_aggregated_output ~stdout ~message =
  if stdout = "" then message else stdout ^ "\n" ^ message

let failed_exec_exit_code = -1

(* ---- async_watcher.rs Buffer/Emitter, upstream shape ----
   The emitter checks quota before building a frame: with no
   quota left the chunk builder never runs, so pending and the
   producer bytes are untouched.  An empty frame does not
   consume quota.  The event sink is the mock-IO seam for
   Session::send_event. *)
type output_delta_event = {
  delta_call_id : string;
  delta_stream : string;
  delta_chunk : string;
}

type streaming_emitter = {
  mutable remaining : int;
  emit_call_id : string;
  sink : output_delta_event -> unit;
}

let streaming_emit emitter make_chunk =
  if emitter.remaining <= 0 then false
  else
    let chunk = make_chunk () in
    if chunk = "" then false
    else begin
      emitter.sink
        {
          delta_call_id = emitter.emit_call_id;
          delta_stream = "stdout";
          delta_chunk = chunk;
        };
      emitter.remaining <- emitter.remaining - 1;
      true
    end

type streaming_buffer = {
  mutable stream_pending : string;
  stream_max_bytes : int;
  stream_emitter : streaming_emitter;
}

let make_streaming_buffer ~max_bytes ~remaining_deltas ~call_id ~sink =
  {
    stream_pending = "";
    stream_max_bytes = max_bytes;
    stream_emitter =
      { remaining = remaining_deltas; emit_call_id = call_id; sink };
  }

let streaming_push buffer bytes =
  if buffer.stream_pending = "" && String.length bytes <= buffer.stream_max_bytes
  then
    ignore
      (streaming_emit buffer.stream_emitter (fun () ->
           let complete = utf8_boundary bytes in
           buffer.stream_pending <-
             String.sub bytes complete (String.length bytes - complete);
           String.sub bytes 0 complete))
  else begin
    let rest = ref bytes in
    let next_chunk () =
      let space =
        max 0 (buffer.stream_max_bytes - String.length buffer.stream_pending)
      in
      let take = min space (String.length !rest) in
      let chunk = buffer.stream_pending ^ String.sub !rest 0 take in
      rest := String.sub !rest take (String.length !rest - take);
      let complete = utf8_boundary chunk in
      buffer.stream_pending <-
        String.sub chunk complete (String.length chunk - complete);
      String.sub chunk 0 complete
    in
    while streaming_emit buffer.stream_emitter next_chunk do
      ()
    done
  end

let streaming_finish buffer =
  let pending = buffer.stream_pending in
  buffer.stream_pending <- "";
  ignore (streaming_emit buffer.stream_emitter (fun () -> pending))

(* ---- stdin_approval.rs, upstream shape ----
   Permission snapshots stay host-owned; neither an earlier
   approval nor a policy change alters the sandbox of an
   already-running process.  Native launches keep their
   configured Windows sandbox selection; executor launches use
   executor defaults.  Runtime-internal grants alone do not
   require review; agent grants and policy drift do.
   The environment/turn records below are the mock-IO seam for
   TurnEnvironment/TurnContext: capture reads exactly the
   fields upstream capture reads. *)

type network_sandbox_policy = Network_restricted | Network_enabled

type fs_access = Fs_read | Fs_write | Fs_deny

type fs_path =
  | Fs_special of string
  | Fs_path of string
  | Fs_glob of string

type fs_entry = { entry_path : fs_path; entry_access : fs_access }

type fs_policy_kind = Fs_restricted | Fs_unrestricted | Fs_external

type fs_policy = {
  fs_kind : fs_policy_kind;
  fs_entries : fs_entry list;
  fs_glob_scan_max_depth : int option;
}

let fs_policy_read_only =
  {
    fs_kind = Fs_restricted;
    fs_entries =
      [ { entry_path = Fs_special "root"; entry_access = Fs_read } ];
    fs_glob_scan_max_depth = None;
  }

let fs_policy_unrestricted =
  { fs_kind = Fs_unrestricted; fs_entries = []; fs_glob_scan_max_depth = None }

let fs_policy_external =
  { fs_kind = Fs_external; fs_entries = []; fs_glob_scan_max_depth = None }

let fs_policy_restricted entries =
  { fs_kind = Fs_restricted; fs_entries = entries; fs_glob_scan_max_depth = None }

(* has_denied_read_restrictions_for_convention: restricted
   kind with a deny entry; a slash-tmp special deny does not
   count on a Windows convention.  Inherited-metadata deny
   entries are not modelled (none in this surface). *)
let fs_has_denied_read_restrictions ~windows_convention policy =
  policy.fs_kind = Fs_restricted
  && List.exists
       (fun entry ->
         entry.entry_access = Fs_deny
         && not
              (windows_convention
              && entry.entry_path = Fs_special "slash_tmp"))
       policy.fs_entries

type managed_fs =
  | Managed_restricted of fs_entry list * int option
  | Managed_unrestricted

type permission_profile =
  | Profile_managed of managed_fs * network_sandbox_policy
  | Profile_disabled
  | Profile_external of network_sandbox_policy

let profile_read_only =
  Profile_managed
    (Managed_restricted (fs_policy_read_only.fs_entries, None), Network_restricted)

let profile_file_system_policy = function
  | Profile_managed (Managed_restricted (entries, depth), _) ->
      {
        fs_kind = Fs_restricted;
        fs_entries = entries;
        fs_glob_scan_max_depth = depth;
      }
  | Profile_managed (Managed_unrestricted, _) -> fs_policy_unrestricted
  | Profile_disabled -> fs_policy_unrestricted
  | Profile_external _ -> fs_policy_external

let profile_network_policy = function
  | Profile_managed (_, network) -> network
  | Profile_disabled -> Network_enabled
  | Profile_external network -> network

type sandbox_enforcement = Enforce_managed | Enforce_disabled | Enforce_external

let profile_enforcement = function
  | Profile_managed _ -> Enforce_managed
  | Profile_disabled -> Enforce_disabled
  | Profile_external _ -> Enforce_external

let managed_fs_of_policy policy =
  match policy.fs_kind with
  | Fs_unrestricted -> Managed_unrestricted
  | Fs_restricted | Fs_external ->
      Managed_restricted (policy.fs_entries, policy.fs_glob_scan_max_depth)

let profile_from_runtime_with_enforcement enforcement fs_policy network =
  match fs_policy.fs_kind with
  | Fs_external -> Profile_external network
  | Fs_unrestricted when enforcement = Enforce_disabled -> Profile_disabled
  | Fs_restricted | Fs_unrestricted ->
      Profile_managed (managed_fs_of_policy fs_policy, network)

let profile_from_runtime fs_policy network =
  let enforcement =
    match fs_policy.fs_kind with
    | Fs_restricted | Fs_unrestricted -> Enforce_managed
    | Fs_external -> Enforce_external
  in
  profile_from_runtime_with_enforcement enforcement fs_policy network

type additional_permissions = {
  add_network_enabled : bool option option;
  add_file_system : (fs_entry list * int option) option;
}

let additional_is_empty additional =
  additional.add_network_enabled = None && additional.add_file_system = None

let additional_from_read_write_roots ~read ~write =
  let entries =
    (match read with
    | None -> []
    | Some paths ->
        List.map
          (fun path -> { entry_path = Fs_path path; entry_access = Fs_read })
          paths)
    @
    match write with
    | None -> []
    | Some paths ->
        List.map
          (fun path -> { entry_path = Fs_path path; entry_access = Fs_write })
          paths
  in
  { add_network_enabled = None; add_file_system = Some (entries, None) }

(* policy_transforms.rs merge/effective, transcribed. *)
let merge_glob_scan_max_depth left_entries left_depth right_entries right_depth =
  let effective entries depth =
    if
      List.exists
        (fun entry ->
          entry.entry_access = Fs_deny
          && match entry.entry_path with Fs_glob _ -> true | _ -> false)
        entries
    then
      Some (match depth with Some d -> `Bounded d | None -> `Unbounded)
    else None
  in
  match (effective left_entries left_depth, effective right_entries right_depth) with
  | Some `Unbounded, _ | _, Some `Unbounded -> None
  | Some (`Bounded left), Some (`Bounded right) -> Some (max left right)
  | Some (`Bounded depth), None | None, Some (`Bounded depth) -> Some depth
  | None, None -> None

let merge_permission_entries base permissions =
  List.fold_left
    (fun merged entry ->
      if List.mem entry merged then merged else merged @ [ entry ])
    [] (base @ permissions)

let merge_permission_profiles base permissions =
  match permissions with
  | None -> base
  | Some permissions -> (
      match base with
      | None ->
          if additional_is_empty permissions then None else Some permissions
      | Some base ->
          let network =
            if
              base.add_network_enabled = Some (Some true)
              || permissions.add_network_enabled = Some (Some true)
            then Some (Some true)
            else None
          in
          let file_system =
            match (base.add_file_system, permissions.add_file_system) with
            | Some (base_entries, base_depth), Some (perm_entries, perm_depth) ->
                let merged =
                  ( merge_permission_entries base_entries perm_entries,
                    merge_glob_scan_max_depth base_entries base_depth perm_entries
                      perm_depth )
                in
                if fst merged = [] then None else Some merged
            | Some _ as kept, None -> kept
            | None, (Some _ as kept) -> kept
            | None, None -> None
          in
          let merged =
            { add_network_enabled = network; add_file_system = file_system }
          in
          if additional_is_empty merged then None else Some merged)

let effective_file_system_policy policy additional =
  match additional with
  | None -> policy
  | Some additional -> (
      match additional.add_file_system with
      | None -> policy
      | Some (entries, depth) ->
          if entries = [] then policy
          else
            match policy.fs_kind with
            | Fs_restricted ->
                {
                  policy with
                  fs_entries =
                    List.fold_left
                      (fun merged entry ->
                        if List.mem entry merged then merged
                        else merged @ [ entry ])
                      policy.fs_entries entries;
                  fs_glob_scan_max_depth =
                    merge_glob_scan_max_depth policy.fs_entries
                      policy.fs_glob_scan_max_depth entries depth;
                }
            | Fs_unrestricted | Fs_external -> policy)

let effective_network_policy network additional =
  match additional with
  | Some additional
    when network = Network_enabled
         || additional.add_network_enabled = Some (Some true) ->
      Network_enabled
  | Some _ -> Network_restricted
  | None -> network

let effective_permission_profile profile additional =
  profile_from_runtime_with_enforcement (profile_enforcement profile)
    (effective_file_system_policy (profile_file_system_policy profile) additional)
    (effective_network_policy (profile_network_policy profile) additional)

(* Windows selection (tools/sandboxing.rs + windows_sandbox.rs). *)
type windows_sandbox_level = Win_disabled | Win_restricted_token | Win_elevated

type windows_sandbox_type = Sandbox_none | Sandbox_windows_mxc | Sandbox_other

type windows_selection =
  | Sel_disabled
  | Sel_restricted_token
  | Sel_elevated
  | Sel_mxc

let selection_of_level = function
  | Win_disabled -> Sel_disabled
  | Win_restricted_token -> Sel_restricted_token
  | Win_elevated -> Sel_elevated

let cwd_is_windows_convention cwd =
  String.length cwd >= 3
  && cwd.[1] = ':'
  && (cwd.[2] = '/' || cwd.[2] = '\\')

let configured_windows_selection sandbox_type level cwd =
  if not (cwd_is_windows_convention cwd) then Sel_disabled
  else if sandbox_type = Sandbox_windows_mxc then Sel_mxc
  else selection_of_level level

let executor_windows_level sandbox_type level cwd =
  if
    sandbox_type <> Sandbox_windows_mxc && level = Win_disabled
    && cwd_is_windows_convention cwd
  then Win_restricted_token
  else level

let executor_windows_selection sandbox_type level cwd =
  configured_windows_selection sandbox_type
    (executor_windows_level sandbox_type level cwd)
    cwd

(* effective_windows_sandbox_type: MXC only when configured. *)
let windows_level_for_legacy_checks sandbox_type level =
  if sandbox_type = Sandbox_windows_mxc then Win_restricted_token else level

type fs_sandbox_context = {
  ctx_permissions : permission_profile;
  ctx_sandbox_override : string;
  ctx_cwd : string;
  ctx_workspace_roots : string list;
  ctx_user_home_dir : string option;
  ctx_temporary_directories : string list option;
  ctx_windows_selection : windows_selection;
  ctx_windows_proxy_settings_mode : string option;
  ctx_use_legacy_landlock : bool;
}

let context_from_permission_profile permissions cwd =
  {
    ctx_permissions = permissions;
    ctx_sandbox_override = "no_override";
    ctx_cwd = cwd;
    ctx_workspace_roots = [];
    ctx_user_home_dir = None;
    ctx_temporary_directories = None;
    ctx_windows_selection = Sel_disabled;
    ctx_windows_proxy_settings_mode = None;
    ctx_use_legacy_landlock = false;
  }

(* Network proxy config/spec and environment policy values;
   equality is the whole surface capture compares. *)
type network_proxy_config = {
  proxy_enabled : bool;
  proxy_mode : string;
  proxy_transparent_tcp : bool;
  proxy_domains : string list;
  proxy_review_domains : string list;
  proxy_unix_sockets : string list;
  proxy_allow_upstream_proxy : bool;
  proxy_dangerously_allow_all_unix_sockets : bool option;
  proxy_allow_local_binding : bool;
}

let default_network_proxy_config =
  {
    proxy_enabled = false;
    proxy_mode = "full";
    proxy_transparent_tcp = false;
    proxy_domains = [];
    proxy_review_domains = [];
    proxy_unix_sockets = [];
    proxy_allow_upstream_proxy = false;
    proxy_dangerously_allow_all_unix_sockets = None;
    proxy_allow_local_binding = false;
  }

type network_proxy_spec = {
  spec_base_config : network_proxy_config;
  spec_config : network_proxy_config;
}

let network_proxy_spec_from_config config =
  { spec_base_config = config; spec_config = config }

type environment_network_policy = {
  env_requires_proxy : bool;
  env_transparent_tcp : bool;
  env_domains : string list;
  env_review_domains : string list;
  env_unix_sockets : string list;
  env_allow_upstream_proxy : bool;
  env_dangerously_allow_all_unix_sockets : bool;
  env_allow_local_binding : bool;
  env_managed_allowed_domains_only : bool;
}

let environment_policy_from_config config ~managed_allowed_domains_only =
  {
    env_requires_proxy = config.proxy_enabled;
    env_transparent_tcp = config.proxy_transparent_tcp;
    env_domains = config.proxy_domains;
    env_review_domains = config.proxy_review_domains;
    env_unix_sockets = config.proxy_unix_sockets;
    env_allow_upstream_proxy = config.proxy_allow_upstream_proxy;
    env_dangerously_allow_all_unix_sockets =
      (match config.proxy_dangerously_allow_all_unix_sockets with
      | Some value -> value
      | None -> false);
    env_allow_local_binding = config.proxy_allow_local_binding;
    env_managed_allowed_domains_only = managed_allowed_domains_only;
  }

(* TurnEnvironment/TurnContext seam: exactly the fields
   TerminalPolicy::capture and sandbox_context read. *)
type turn_environment = {
  env_profile : permission_profile;
  env_cwd : string;
  env_workspace_roots : string list;
  env_user_home_dir : string option;
  env_temporary_directories : string list option;
  env_windows_type : windows_sandbox_type;
  env_windows_level : windows_sandbox_level;
  env_use_legacy_landlock : bool;
  env_network_policy : environment_network_policy option;
  env_is_remote : bool;
}

type turn_state = {
  turn_controller_network : network_proxy_spec option;
  turn_controller_proxy : bool;
}

let environment_sandbox_context environment additional =
  {
    ctx_permissions = effective_permission_profile environment.env_profile additional;
    ctx_sandbox_override = "no_override";
    ctx_cwd = environment.env_cwd;
    ctx_workspace_roots = environment.env_workspace_roots;
    ctx_user_home_dir = environment.env_user_home_dir;
    ctx_temporary_directories = environment.env_temporary_directories;
    ctx_windows_selection =
      executor_windows_selection environment.env_windows_type
        environment.env_windows_level environment.env_cwd;
    ctx_windows_proxy_settings_mode = None;
    ctx_use_legacy_landlock = environment.env_use_legacy_landlock;
  }

let environment_has_denied_reads environment =
  fs_has_denied_read_restrictions
    ~windows_convention:(cwd_is_windows_convention environment.env_cwd)
    (profile_file_system_policy environment.env_profile)

let environment_windows_selection_for_turn_metadata environment =
  if environment.env_is_remote then
    executor_windows_selection environment.env_windows_type
      environment.env_windows_level environment.env_cwd
  else
    configured_windows_selection environment.env_windows_type
      environment.env_windows_level environment.env_cwd

type terminal_policy = {
  policy_sandbox : fs_sandbox_context;
  policy_has_denied_reads : bool;
  policy_environment_network : environment_network_policy option;
  policy_controller_network : network_proxy_spec option;
  policy_controller_proxy : bool;
}

let terminal_policy_capture environment turn source additional =
  let sandbox = environment_sandbox_context environment additional in
  let sandbox =
    if
      source = Native
      && windows_level_for_legacy_checks environment.env_windows_type
           environment.env_windows_level
         = Win_disabled
    then { sandbox with ctx_windows_selection = Sel_disabled }
    else sandbox
  in
  {
    policy_sandbox = sandbox;
    policy_has_denied_reads = environment_has_denied_reads environment;
    policy_environment_network = environment.env_network_policy;
    policy_controller_network = turn.turn_controller_network;
    policy_controller_proxy = turn.turn_controller_proxy;
  }

(* Network changes require review, not rejection for
   denied-read drift. *)
let terminal_policy_file_system_context policy =
  match policy.policy_sandbox.ctx_permissions with
  | Profile_managed (managed, _) ->
      {
        policy.policy_sandbox with
        ctx_permissions = Profile_managed (managed, Network_restricted);
      }
  | Profile_disabled | Profile_external _ -> policy.policy_sandbox

type terminal_permissions_full = {
  tp_policy : terminal_policy;
  tp_sandbox_source : terminal_sandbox_source;
  tp_launch_permissions : sandbox_permissions;
  tp_filesystem_escalated : bool;
  tp_additional_permissions : additional_permissions option;
  tp_internal_permissions : additional_permissions option;
}

let terminal_permissions_for_launch environment turn source launch_permissions
    additional internal =
  {
    tp_policy =
      terminal_policy_capture environment turn source
        (merge_permission_profiles additional internal);
    tp_sandbox_source = source;
    tp_launch_permissions = launch_permissions;
    tp_filesystem_escalated = false;
    tp_additional_permissions = additional;
    tp_internal_permissions = internal;
  }

let terminal_permissions_with_filesystem_escalation permissions =
  { permissions with tp_filesystem_escalated = true }

let terminal_review_requirement permissions current baseline =
  let bypassed =
    sandbox_permissions_requires_escalated permissions.tp_launch_permissions
  in
  if
    current.policy_has_denied_reads
    && (bypassed
       || terminal_policy_file_system_context permissions.tp_policy
          <> terminal_policy_file_system_context current)
  then
    Error
      "this terminal cannot enforce the current denied-read restrictions; \
       start a new terminal"
  else
    Ok
      (if
         bypassed || permissions.tp_filesystem_escalated
         || permissions.tp_policy <> current
       then Require_escalated
       else if
         permissions.tp_policy.policy_sandbox.ctx_permissions
         = effective_permission_profile baseline
             permissions.tp_internal_permissions
       then Use_default
       else With_additional_permissions)

(* AdditionalPermissionProfile serde: legacy read/write roots
   when every entry is a plain read/write path, else canonical
   entries.  Internal paths never enter the reason text. *)
let additional_permissions_to_json additional =
  let network_json =
    match additional.add_network_enabled with
    | None -> Json.Null
    | Some enabled ->
        Json.Object
          [
            ( "enabled",
              match enabled with
              | None -> Json.Null
              | Some value -> Json.Bool value );
          ]
  in
  let file_system_json =
    match additional.add_file_system with
    | None -> Json.Null
    | Some (entries, depth) ->
        let legacy =
          if depth <> None then None
          else
            let rec collect read write = function
              | [] -> Some (List.rev read, List.rev write)
              | { entry_path = Fs_path path; entry_access = Fs_read } :: rest ->
                  collect (path :: read) write rest
              | { entry_path = Fs_path path; entry_access = Fs_write } :: rest ->
                  collect read (path :: write) rest
              | _ :: _ -> None
            in
            collect [] [] entries
        in
        (match legacy with
        | Some (read, write) ->
            Json.Object
              ((if read = [] then []
                else
                  [
                    ( "read",
                      Json.Array (List.map (fun path -> Json.String path) read) );
                  ])
              @
              if write = [] then []
              else
                [
                  ( "write",
                    Json.Array (List.map (fun path -> Json.String path) write) );
                ])
        | None ->
            Json.Object
              ((if entries = [] then []
                else
                  [
                    ( "entries",
                      Json.Array
                        (List.map
                           (fun entry ->
                             Json.Object
                               [
                                 ( "path",
                                   Json.String
                                     (match entry.entry_path with
                                     | Fs_special name -> ":" ^ name
                                     | Fs_path path -> path
                                     | Fs_glob pattern -> pattern) );
                                 ( "access",
                                   Json.String
                                     (match entry.entry_access with
                                     | Fs_read -> "read"
                                     | Fs_write -> "write"
                                     | Fs_deny -> "deny") );
                               ])
                           entries) );
                  ])
              @
              match depth with
              | None -> []
              | Some depth ->
                  [ ("glob_scan_max_depth", Json.Int depth) ]))
  in
  Json.Object [ ("network", network_json); ("file_system", file_system_json) ]

let terminal_approval_reason permissions sandbox_permissions =
  let authority =
    if sandbox_permissions_requires_escalated permissions.tp_launch_permissions
    then
      "This terminal was launched outside the sandbox, bypassing any managed \
       network proxy."
    else if permissions.tp_filesystem_escalated then
      "This terminal has approved broader filesystem access; denied reads are \
       still enforced."
    else if permissions.tp_policy.policy_sandbox.ctx_permissions = Profile_disabled
    then "This terminal runs without a filesystem sandbox."
    else
      match sandbox_permissions with
      | Use_default -> "This terminal uses the current permissions."
      | With_additional_permissions ->
          "This terminal retains additional permissions."
      | Require_escalated ->
          "This terminal retains sandbox or network settings that differ from \
           the current permissions."
  in
  let reason = "Send input to an existing terminal. " ^ authority in
  let reason =
    if permissions.tp_internal_permissions <> None then
      reason ^ " It also has an internal filesystem grant."
    else reason
  in
  let reason =
    reason
    ^ " The cwd is its launch directory; the terminal's current directory and \
       state may have changed."
  in
  match permissions.tp_additional_permissions with
  | Some grants ->
      Printf.sprintf "%s Retained grants: %s." reason
        (Json.to_string (additional_permissions_to_json grants))
  | None -> reason

(* shell_snapshot_sandbox.rs snapshot_read_permissions: no
   grant when the snapshot is already readable. *)
let fs_can_read_path policy path =
  match policy.fs_kind with
  | Fs_unrestricted -> true
  | Fs_external -> false
  | Fs_restricted ->
      let denied =
        List.exists
          (fun entry ->
            entry.entry_access = Fs_deny
            &&
            match entry.entry_path with
            | Fs_path denied_path ->
                path = denied_path
                || (String.length path > String.length denied_path
                   && String.sub path 0 (String.length denied_path) = denied_path)
            | Fs_glob _ | Fs_special _ -> false)
          policy.fs_entries
      in
      (not denied)
      && List.exists
           (fun entry ->
             entry.entry_access <> Fs_deny
             &&
             match entry.entry_path with
             | Fs_special "root" -> true
             | Fs_path root ->
                 path = root
                 || (String.length path > String.length root
                    && String.sub path 0 (String.length root) = root)
             | Fs_special _ | Fs_glob _ -> false)
           policy.fs_entries

let snapshot_read_permissions ~snapshot_path ~permissions ~sandbox_cwd:_ =
  if fs_can_read_path (profile_file_system_policy permissions) snapshot_path then
    None
  else
    Some
      (additional_from_read_write_roots ~read:(Some [ snapshot_path ]) ~write:None)
