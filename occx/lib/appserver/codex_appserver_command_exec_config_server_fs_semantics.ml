(* Completeness deepening round 47 (appserver line, dispatch
   round 46): executable decision core for the command-exec /
   config-server / fs census entries: command_exec.rs (permission
   profile and managed deny-read gates, selected network proxy,
   workspace-write home limits, cwd project roots, output cap and
   streaming/tty/pipe sessions, connection-scoped process ids),
   config_server_tests.rs (bundle fetch/apply at startup under
   provider policy, workspace-message sign-in routing, discovery
   failure recovery, login/logout and restart/resume cache,
   saved cloud provider under strict gateway, stdin-token
   startup matrix) and fs.rs (copy recursive/descendant/symlink/
   special-file gates, watch directory/file notifications)
   (openai/codex 52baeae).  Pure decisions, gates, counts and
   wire shapes are transcribed; live process/pty/sandbox/network
   proxy execution, HTTPS config bundle endpoints, auth and
   kernel file watching stay behind these decisions.  Overlap
   registered only: ococ has command execution and filesystem
   tools but no app-server command/exec, config-server bundle or
   fs/copy-watch dispatch; no ococ code linked.  Production
   deviations fixed this round: fs/copy ignored [recursive] and
   copied every source as a regular file (directory, descendant,
   symlink and fifo sources now follow upstream gates), and
   fs/watch omitted the [path] field of FsWatchResponse. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/command_exec.rs", 1644);
    ("app-server/tests/suite/v2/config_server_tests.rs", 544);
    ("app-server/tests/suite/v2/fs.rs", 884);
  ]

(* ---------- command/exec: buffered, terminate, cap ---------- *)

(* No processId and no streaming keeps the buffered compatibility
   shape: one response carrying exit code and both streams. *)
let buffered_compatibility_response = (0, "legacy-out", "legacy-err")

(* A processId without any stream is still terminable: terminate
   answers the empty object and the exec response then completes
   non-zero with empty buffered streams. *)
let terminate_response_empty = true
let terminated_exit_nonzero = true
let terminated_streams = ("", "")

(* Streaming (or tty) without a client-supplied processId is
   rejected before anything spawns. *)
let streaming_requires_process_id_error =
  "command/exec tty or streaming requires a client-supplied processId"

let streaming_admitted ~process_id ~tty ~stream_stdin
    ~stream_stdout_stderr =
  match process_id with
  | Some _ -> true
  | None -> not (tty || stream_stdin || stream_stdout_stderr)

(* outputBytesCap truncates each stream independently, buffered
   and streamed alike; a streamed cap hit sets capReached on the
   delta and the final response buffers nothing. *)
let cap_stream ~cap data =
  match cap with
  | None -> (data, false)
  | Some cap ->
      if String.length data <= cap then (data, false)
      else (String.sub data 0 cap, true)

let non_streaming_cap_response =
  let stdout, _ = cap_stream ~cap:(Some 5) "abcdef" in
  let stderr, _ = cap_stream ~cap:(Some 5) "uvwxyz" in
  (0, stdout, stderr)

let streaming_cap_delta = ("stream-cap-1", "stdout", "abcde", true)
let streaming_final_response = ("", "")
let streaming_terminated_exit_nonzero = true

(* ---------- command/exec: pipe and tty sessions ---------- *)

(* Pipe session: start markers stream on their own streams, a
   write (deltaBase64 + closeStdin) answers {}, the echoed line
   streams back split by stream, final response buffers empty. *)
let pipe_process_id = "pipe-1"
let pipe_start_deltas = [ ("stdout", "out-start\n"); ("stderr", "err-start\n") ]
let pipe_write_delta = "hello\n"
let pipe_write_close_stdin = true
let pipe_echo_deltas = [ ("stdout", "out:hello\n"); ("stderr", "err:hello\n") ]
let pipe_final_response = (0, "", "")

(* tty implies streaming stdin+stdout even when both flags are
   false: the pty reports [tty], input echoes through the pty,
   and the final response buffers empty. *)
let tty_implies_streaming ~tty ~stream_stdin ~stream_stdout_stderr =
  (tty || stream_stdin, tty || stream_stdout_stderr)

let tty_process_id = "tty-1"
let tty_probe_output = "tty\n"
let tty_write_delta = "world\n"
let tty_echo_output = "echo:world\n"
let tty_final_response = (0, "", "")

(* Initial terminal size is live at spawn and resize replaces it
   before the next read: start:31 101, after:45 132. *)
let tty_initial_size = (31, 101)
let tty_resized_size = (45, 132)

let tty_size_line ~label (rows, cols) =
  Printf.sprintf "%s:%d %d\n" label rows cols

let tty_resize_response_empty = true

(* Process ids are connection-scoped: a second connection cannot
   terminate (or observe) the first connection's process, the
   process keeps running, and disconnecting the owning
   connection terminates it. *)
let shared_process_id = "shared-process"
let shared_ready_output = "ready\n"

let cross_connection_terminate_error =
  "no active command/exec for process id \"shared-process\""

let cross_connection_terminate_kills = false
let disconnect_terminates_owned_process = true
let other_connection_observes_nothing = true

(* ---------- command/exec: apply_patch line endings ---------- *)

(* apply_patch through command/exec preserves CRLF by default:
   the server-side preserve flag wins over a request env attempt
   to clear it, stdout is the success summary, file is after. *)
let apply_patch_preserve_env_var = "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS"

let apply_patch_preserves ~server_env ~request_env =
  match server_env with
  | Some value -> value = "1"
  | None -> ( match request_env with Some value -> value = "1" | None -> true)

let apply_patch_response =
  (0, "Success. Updated the following files:\nM crlf.txt\n", "")

let apply_patch_file_after = "after\r\n"

(* ---------- command/exec: permission profile gates ---------- *)

let built_in_read_only_profile = "read-only"
let permission_profile_response = (0, "profile", "")

type managed_deny_request =
  | Read_only_sandbox_managed_path
  | Read_only_sandbox_user_path
  | Danger_full_access_managed_path
  | Workspace_write_nested_managed_path
  | Nested_profile_managed_path

type managed_deny_outcome =
  | Denied_nonzero_no_secret
  | Allowed_user_secret
  | Invalid_sandbox_policy
  | Invalid_permission_profile

(* Managed deny_read requirements bind every request shape: a
   read-only sandbox cannot read the managed path (non-zero, no
   secret) while the user-only denied path stays readable under
   the explicit sandbox policy; danger-full-access and a
   workspace-write root inside the denied tree are rejected as
   an invalid sandbox policy, and a profile granting write
   inside the denied tree as an invalid permission profile. *)
let managed_deny_outcome = function
  | Read_only_sandbox_managed_path -> Denied_nonzero_no_secret
  | Read_only_sandbox_user_path -> Allowed_user_secret
  | Danger_full_access_managed_path
  | Workspace_write_nested_managed_path ->
      Invalid_sandbox_policy
  | Nested_profile_managed_path -> Invalid_permission_profile

let managed_deny_error_contains = function
  | Invalid_sandbox_policy -> Some "invalid sandbox policy"
  | Invalid_permission_profile -> Some "invalid permission profile"
  | Denied_nonzero_no_secret | Allowed_user_secret -> None

let managed_secret = "managed secret"
let user_secret_response = (0, "user secret", "")

(* The selected permission profile starts its own network proxy
   (CODEX_NETWORK_PROXY_ACTIVE=1); selecting read-only while the
   default profile is networked does not reuse the default
   proxy (variable unset). *)
let network_proxy_env_var = "CODEX_NETWORK_PROXY_ACTIVE"

let network_proxy_active ~selected_profile ~default_profile:_ =
  if selected_profile = "networked" then "1" else "unset"

(* ---------- command/exec: workspace-write home limits ---------- *)

type project_workspace =
  | Explicit_roots
  | Symlinked_codex_home
  | Symlinked_home
  | Configured_root

let project_workspace_cases =
  [ Explicit_roots; Symlinked_codex_home; Symlinked_home; Configured_root ]

(* Workspace-write from project/src limits home to the selected
   project in every layout: the project file is edited, home
   private stays original and no config.toml appears under the
   (possibly symlinked) codex home.  The extra root is writable
   only when named explicitly; a configured root alone does not
   grant it. *)
let workspace_write_exit_code _case = 0
let workspace_write_project_file _case = "edited"
let workspace_write_private_file _case = "original"
let workspace_write_config_created _case = false

let workspace_write_extra_file = function
  | Configured_root -> None
  | Explicit_roots | Symlinked_codex_home | Symlinked_home ->
      Some "allowed"

let workspace_write_exclude_tmpdir = true
let workspace_write_exclude_slash_tmp = true

(* ---------- command/exec: cwd project roots ---------- *)

type project_root_route = Local_core | Exec_server

(* :workspace_roots grants resolve against the command cwd, not
   the server cwd, on both the local-core and exec-server
   routes: granted/child.txt is written, the sibling and the
   parent granted/parent.txt stay original. *)
let project_roots_outcome _route =
  (0, "child", "original", "original")

let project_roots_profile = "command-cwd"
let project_roots_grant = (":workspace_roots", "granted", "write")

(* ---------- config server: startup bundle application ---------- *)

type enrollment = Config_server | Gateway

type provider_policy = Required | Default | Local_pin | Selectable

type startup_case = {
  enrollment : enrollment;
  policy : provider_policy;
  thread_override : string option;
}

let startup_cases =
  [
    { enrollment = Config_server; policy = Required;
      thread_override = Some "openai" };
    { enrollment = Gateway; policy = Required;
      thread_override = Some "openai" };
    { enrollment = Gateway; policy = Default; thread_override = None };
    { enrollment = Gateway; policy = Local_pin;
      thread_override = Some "openai" };
  ]

(* The bundle is fetched exactly once at startup and applied
   before thread/start: a required policy beats a thread
   override, a cloud default beats the gateway default, and a
   local pin may name a cloud definition; every case starts on
   the company provider with managed instructions. *)
let startup_bundle_requests _case = 1
let startup_model_provider _case = "company"
let managed_instructions = [ "Company defaults"; "Company requirements" ]
let managed_turn_status = "completed"
let managed_turn_reply = "Policy applied"
let bundle_path = "/team/codex/config/bundle"
let company_provider_name = "Company"
let company_provider_env_key = "CONFIG_SERVER_TEST_KEY"
let company_provider_wire_api = "responses"

(* Gateway enrollment adds the allowed-provider requirement to
   the bundle; a standalone config server does not. *)
let bundle_allows_company = function Gateway -> true | Config_server -> false

let bundle_provider_requirement = function
  | Required -> Some "model_provider = 'company'"
  | Default -> Some "model_provider = 'company'"
  | Local_pin | Selectable -> None

let local_pin_lines =
  [ "allowed_model_providers = ['company']"; "model_provider = 'company'" ]

(* ---------- config server: workspace messages sign-in ---------- *)

(* Workspace messages follow the enrolled service even after an
   API-key login: a standalone policy server leaves them on
   ChatGPT (no reason data), gateway enrollment demands gateway
   sign-in with reason organizationMessageLoadFailed, even when
   policy selects another inference provider. *)
let workspace_messages_error = function
  | Config_server ->
      ("chatgpt authentication required to read workspace messages", None)
  | Gateway ->
      ( "Sign in to the management gateway to read announcements",
        Some "organizationMessageLoadFailed" )

let workspace_messages_method = "account/workspaceMessages/read"
let workspace_messages_timeout_secs = 30

(* ---------- config server: discovery failure recovery ---------- *)

(* A 503 on OAuth discovery fails thread/start with the
   cloudConfigBundle/Internal/OAuth-discovery data, fetches no
   bundle and exports no telemetry; once discovery metadata is
   merely missing, anonymous retrieval recovers, the company
   provider applies, otel reloads and further threads start. *)
let discovery_path = "/.well-known/oauth-authorization-server/team"
let discovery_failure_status = 503

let discovery_failure_data =
  ("cloudConfigBundle", "Internal", "OAuth discovery failed")

let discovery_failure_bundle_requests = 0
let discovery_failure_telemetry_requests = 0
let discovery_recovery_provider = "company"
let discovery_recovery_anonymous = true
let otel_reloaded_event = "codex.app_server.otel_reloaded"
let otel_exporter_path = "/logs"

(* ---------- config server: login/logout, restart cache ---------- *)

(* API-key login then logout does not drop the fetched bundle:
   the next thread still runs with managed instructions. *)
let bundle_survives_login_logout = true

(* Across restart+resume the bundle is fetched once on the new
   startup (strict config) before resolving the saved company
   selection, and the resumed thread keeps managed
   instructions. *)
let restart_bundle_requests = 1
let restart_saved_selection = "model_provider = 'company'"
let restart_resumed_provider = "company"
let strict_config_arg = "--strict-config"

(* ---------- config server: saved cloud provider ---------- *)

(* Under a selectable gateway policy the provider list defaults
   to gateway, allows changing the default, and lists company
   before gateway whether the allowlist came from the cloud or
   a local requirements file naming the cloud definition;
   saving company as default survives a strict restart. *)
let provider_list_default = "gateway"
let provider_list_can_change_default = true
let provider_list_ids _local_list = [ "company"; "gateway" ]
let provider_default_set_method = "modelProvider/default/set"
let provider_saved_default = "company"
let provider_after_restart = "company"

(* ---------- config server: stdin-token startup ---------- *)

type stdin_token_case =
  | Personal_skips_policy
  | Enterprise_loads_policy
  | Unbound_account_loads_policy
  | Unknown_plan_loads_policy
  | Mismatched_account_never_registers
  | Stdin_close_cancels_pending_policy

let stdin_token_cases =
  [
    Personal_skips_policy;
    Enterprise_loads_policy;
    Unbound_account_loads_policy;
    Unknown_plan_loads_policy;
    Mismatched_account_never_registers;
    Stdin_close_cancels_pending_policy;
  ]

let stdin_token_plan = function
  | Personal_skips_policy | Unbound_account_loads_policy
  | Mismatched_account_never_registers ->
      "pro"
  | Enterprise_loads_policy | Stdin_close_cancels_pending_policy ->
      "enterprise"
  | Unknown_plan_loads_policy -> "unknown"

let stdin_token_claimed_account = function
  | Unbound_account_loads_policy -> None
  | Mismatched_account_never_registers -> Some "alderaan"
  | Personal_skips_policy | Enterprise_loads_policy
  | Unknown_plan_loads_policy | Stdin_close_cancels_pending_policy ->
      Some "endor"

(* Only a bound personal (pro) account skips policy; enterprise,
   unbound and unknown-plan tokens load it.  A mismatched
   account is rejected before any request; closing stdin
   cancels a pending policy load and exits promptly.  Policy
   and registration requests carry the bearer token and the
   endor account header; no auth.json is ever written. *)
let stdin_token_loads_policy = function
  | Personal_skips_policy | Mismatched_account_never_registers -> false
  | Enterprise_loads_policy | Unbound_account_loads_policy
  | Unknown_plan_loads_policy | Stdin_close_cancels_pending_policy ->
      true

let stdin_token_registers = function
  | Mismatched_account_never_registers
  | Stdin_close_cancels_pending_policy ->
      false
  | Personal_skips_policy | Enterprise_loads_policy
  | Unbound_account_loads_policy | Unknown_plan_loads_policy ->
      true

let stdin_token_policy_path = "/api/codex/config/bundle"
let stdin_token_register_path = "/cloud/environment/env/register"
let stdin_token_account_header = ("chatgpt-account-id", "endor")
let stdin_token_mismatch_error = "--chatgpt-account-id does not match the token"
let stdin_token_mismatch_requests = 0
let stdin_token_close_exit_secs = 5
let stdin_token_writes_auth_json = false
let stdin_token_allowed_workspaces = [ "endor" ]

(* ---------- fs: copy gates ---------- *)

type fs_copy_source = Regular_file | Directory | Symlink | Special_file

type fs_copy_decision =
  | Copy_file
  | Copy_tree
  | Copy_symlink
  | Reject_requires_recursive
  | Reject_descendant
  | Reject_special_file
  | Ignore_special_file

let fs_copy_requires_recursive_error =
  "fs/copy requires recursive: true when sourcePath is a directory"

let fs_copy_descendant_error =
  "fs/copy cannot copy a directory to itself or one of its descendants"

let fs_copy_special_error =
  "fs/copy only supports regular files, directories, and symlinks"

(* Standalone copy: directories need recursive:true, a
   directory may not be copied into itself or a descendant,
   symlinks copy as symlinks, and a standalone special file
   (fifo) is rejected. *)
let fs_copy_decision ~source ~recursive ~destination_in_source =
  match source with
  | Regular_file -> Copy_file
  | Symlink -> Copy_symlink
  | Special_file -> Reject_special_file
  | Directory ->
      if not recursive then Reject_requires_recursive
      else if destination_in_source then Reject_descendant
      else Copy_tree

(* Inside a recursive tree copy, unknown special files are
   ignored (the rest of the tree still copies) and symlinks are
   preserved with their literal target. *)
let fs_copy_tree_entry_decision = function
  | Special_file -> Ignore_special_file
  | Regular_file -> Copy_file
  | Directory -> Copy_tree
  | Symlink -> Copy_symlink

let fs_copy_preserved_link = ("nested-link", "nested")
let fs_copy_ignored_fifo = "named-pipe"
let fs_copy_note_after = "hello"

(* ---------- fs: watch notifications ---------- *)

(* fs/watch answers {watchId, path}; a directory watch reports
   changed child paths, unwatch stops further notifications,
   and a file watch reports atomic-replace events with the
   watched path itself.  Notification shape is asserted when
   the kernel backend emits; silence is tolerated upstream. *)
let fs_watch_response_fields = [ "watchId"; "path" ]
let fs_changed_method = "fs/changed"
let fs_watch_directory_id = "watch-git-dir"
let fs_watch_directory_child = "FETCH_HEAD"
let fs_watch_file_id = "watch-head"
let fs_watch_file_changed = [ "HEAD" ]
let fs_unwatch_stops_notifications = true
let fs_watch_notification_optional = true
let fs_watch_drain_ms = 200
let fs_unwatch_silence_ms = 1500
