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

(* utf8_boundary: keep only a potentially incomplete UTF-8
   suffix; malformed bytes remain raw. Returns the complete
   prefix length. *)
let utf8_boundary bytes =
  let len = String.length bytes in
  let valid_up_to i =
    (* length of the longest valid UTF-8 prefix of bytes[i..],
       and whether the remainder is an incomplete scalar *)
    let rec scan j =
      if j >= len then (j - i, false)
      else
        let b = Char.code bytes.[j] in
        let width =
          if b < 0x80 then 1
          else if b >= 0xC2 && b <= 0xDF then 2
          else if b >= 0xE0 && b <= 0xEF then 3
          else if b >= 0xF0 && b <= 0xF4 then 4
          else 0
        in
        if width = 0 then (j - i, false)
        else if j + width > len then
          (* incomplete only if present continuation bytes fit *)
          let rec cont k =
            k >= len
            || (Char.code bytes.[k] land 0xC0 = 0x80 && cont (k + 1))
          in
          if cont (j + 1) then (j - i, true) else (j - i, false)
        else
          let rec cont k =
            k >= j + width || (Char.code bytes.[k] land 0xC0 = 0x80 && cont (k + 1))
          in
          if cont (j + 1) then scan (j + width) else (j - i, false)
    in
    scan i
  in
  let rec go boundary =
    if boundary >= len then len
    else
      let valid, incomplete = valid_up_to boundary in
      if incomplete then boundary + valid
      else if boundary + valid >= len then len
      else go (boundary + valid + 1)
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
