(* Live rmcp server process / socket / HTTP+OAuth lifecycle
   semantics (tools side, round 9).
   Upstream: rmcp-client/src/stdio_server_launcher.rs
   (StdioServerLauncher, StdioServerCommand, StdioProcessSlot /
   Registration, LocalStdioServerLauncher, process-group
   termination grace, restart/stderr drain graces),
   rmcp-client/src/local_stdio_transport.rs +
   bounded_stdio_transport.rs (framing, already in
   codex_mcp_rmcp.ml), rmcp-client/src/streamable_http_retry.rs
   (retry delays, internal-error classification),
   rmcp-client/src/session_expiry_transport.rs,
   rmcp-client/src/oauth.rs + oauth/{credential_store,
   refresh_lock,refresh_transaction,resolved_store,issuer_binding,
   transport}.rs (keyring service, refresh skew, fallback file,
   store modes), rmcp-client/src/oauth_discovery.rs,
   rmcp-client/src/perform_oauth_login.rs (login flow, callback
   server, default timeout), rmcp-client/src/auth_status.rs
   (discovery timeout), rmcp-client/src/parent_socket.rs,
   rmcp-client/src/executor_process_transport.rs,
   rmcp-client/src/in_process_transport.rs,
   codex-mcp/src/connection_pool.rs (connection lease),
   codex-mcp/src/connection_manager/{startup,status,required,
   resources,tool_catalog,network_policy}.rs,
   codex-mcp/src/rmcp_client/managed_client.rs.
   No process is spawned, no socket opened, no HTTP request made:
   the lifecycle objects and their transition/error semantics are
   transcribed over injected effects. Credential values are never
   represented here, only their storage/refresh state.
   ococ reuse: none applicable — ococ lib/mcp.ml, mcp_remote.ml
   and mcp_resilience.ml carry opencode MCP semantics; the codex
   launcher/lease/OAuth objects have no ococ counterpart. Process
   group termination reuses the same setsid/group discipline as
   codex_exec.ml (ococ forkpty engine) when wired. *)

module Json = Codex_json

(* ---------- stdio_server_launcher.rs ---------- *)

let process_group_term_grace_secs = 2
let restart_drain_grace_ms = 250
let stderr_reader_drain_grace_ms = 250

type stdio_server_command = {
  program : string;
  args : string list;
  env : (string * string) list option;
  env_var_names : string list;
  cwd : string option;
  protocol_mode : string;
  has_replacement_slot : bool;
}

let stdio_command ~program ~args ?env ?(env_var_names = []) ?cwd
    ?(protocol_mode = "2025-06-18") () =
  {
    program;
    args;
    env;
    env_var_names;
    cwd;
    protocol_mode;
    has_replacement_slot = false;
  }

(* for_restart: the replacement registers with its original
   client before the native spawn can finish; the slot is held
   from OS spawn through registration and closing seals it. *)
let stdio_command_for_restart command ~protocol_mode =
  { command with protocol_mode; has_replacement_slot = true }

type stdio_process_registration = {
  mutable process_id : int option;
  mutable closed : bool;
}

let create_registration () = { process_id = None; closed = false }

let register_process registration pid =
  if registration.closed then Error "stdio process registration is closed"
  else (
    registration.process_id <- Some pid;
    Ok ())

let close_registration registration =
  registration.closed <- true;
  registration.process_id

type stdio_termination = Terminate_shutdown | Terminate_restart

(* LocalProcessCleanup: cleanup is claimed once (OnceLock); the
   first reason wins, later terminate calls join the same result.
   A released process reports the fixed wording. *)
type process_cleanup = {
  mutable claimed_reason : stdio_termination option;
  mutable released : bool;
  mutable result : (unit, string) result option;
}

let create_cleanup () =
  { claimed_reason = None; released = false; result = None }

let start_cleanup cleanup reason =
  match cleanup.claimed_reason with
  | Some claimed -> `Join claimed
  | None ->
      cleanup.claimed_reason <- Some reason;
      if cleanup.released then
        cleanup.result <- Some (Error "MCP stdio process already released");
      `Started reason

let finish_cleanup cleanup result =
  if cleanup.result = None then cleanup.result <- Some result;
  cleanup.result

(* Termination order for a local stdio server: close stdin, drain
   stdout/stderr briefly (restart drains 250ms), SIGTERM the
   process group, wait the 2s grace, then SIGKILL the group and
   reap. Shutdown skips the restart drain. *)
type termination_step =
  | Close_stdin
  | Drain_stderr of int (* ms *)
  | Term_process_group
  | Wait_grace of int (* secs *)
  | Kill_process_group
  | Reap_child

let termination_plan = function
  | Terminate_restart ->
      [
        Close_stdin;
        Drain_stderr restart_drain_grace_ms;
        Term_process_group;
        Wait_grace process_group_term_grace_secs;
        Kill_process_group;
        Reap_child;
      ]
  | Terminate_shutdown ->
      [
        Close_stdin;
        Term_process_group;
        Wait_grace process_group_term_grace_secs;
        Kill_process_group;
        Reap_child;
      ]

(* LocalStdioServerLauncher: fallback cwd resolves relative
   programs when the config omits cwd; a dropped startup cancels
   queued launches, a started worker cleans up its child. *)
let effective_cwd command ~fallback_cwd =
  Option.value command.cwd ~default:fallback_cwd

type launch_outcome =
  | Launch_started of int (* pid *)
  | Launch_cancelled_queued
  | Launch_failed of string

let launch_decision ~startup_dropped ~already_started =
  if startup_dropped && not already_started then Launch_cancelled_queued
  else Launch_started 0

(* Transport placement variants behind the one rmcp Transport
   surface: local child pipes, executor process, parent socket,
   in-process. Only the placement differs; framing is shared. *)
type transport_placement =
  | Local_stdio
  | Executor_process
  | Parent_socket
  | In_process
  | Streamable_http of string (* url *)

let placement_tag = function
  | Local_stdio -> "local_stdio"
  | Executor_process -> "executor_process"
  | Parent_socket -> "parent_socket"
  | In_process -> "in_process"
  | Streamable_http _ -> "streamable_http"

let placement_is_process = function
  | Local_stdio | Executor_process -> true
  | Parent_socket | In_process | Streamable_http _ -> false

(* ---------- streamable_http_retry.rs / session expiry ---------- *)

let json_rpc_internal_error_code = -32603
let streamable_http_retry_delays_ms = [ 250; 1_000 ]

(* A streamable-HTTP request retries only on transport-level
   failure or a JSON-RPC internal error before any response body
   was consumed, at most twice with the fixed delays. *)
type http_attempt_outcome =
  | Http_ok
  | Http_transport_error
  | Http_json_rpc_error of int
  | Http_status of int

let http_retry_delay_ms ~attempt outcome =
  let retryable =
    match outcome with
    | Http_transport_error -> true
    | Http_json_rpc_error code -> code = json_rpc_internal_error_code
    | Http_ok | Http_status _ -> false
  in
  if not retryable then None
  else List.nth_opt streamable_http_retry_delays_ms attempt

(* Session expiry: a 404 with an expired/unknown session id marks
   the session expired; the next request re-initializes instead
   of retrying the dead session. *)
type session_expiry = Session_live | Session_expired | Session_unknown

let classify_session_response ~status ~had_session_id =
  if status = 404 && had_session_id then Session_expired
  else if status = 404 then Session_unknown
  else Session_live

let session_needs_reinitialize = function
  | Session_expired -> true
  | Session_live | Session_unknown -> false

(* ---------- oauth.rs: storage + refresh state ---------- *)

let keyring_service = "Codex MCP Credentials"
let oauth_secret_prefix = "MCP_OAUTH"
let refresh_skew_millis = 30_000
let fallback_credentials_filename = ".credentials.json"
let mcp_server_type_http = "http"
let default_oauth_timeout_secs = 300

type credential_store_mode = Store_auto | Store_keyring | Store_file
  | Store_ephemeral

(* ensure_oauth_storage_enabled / EnabledStoreMode: ephemeral
   storage cannot persist OAuth tokens and is rejected up front;
   auto prefers the keyring and falls back to the file. *)
type enabled_store_mode = Enabled_keyring | Enabled_file | Enabled_auto

let ensure_oauth_storage_enabled = function
  | Store_ephemeral ->
      Error "OAuth credentials cannot be stored with ephemeral storage"
  | Store_keyring -> Ok Enabled_keyring
  | Store_file -> Ok Enabled_file
  | Store_auto -> Ok Enabled_auto

type stored_token_status =
  | Token_missing
  | Token_valid
  | Token_expiring_soon
  | Token_expired
  | Token_no_expiry

(* oauth_token_status: expiry is compared with the refresh skew
   so a token inside the skew window refreshes before use. *)
let oauth_token_status ~now_millis ~expires_at_millis =
  match expires_at_millis with
  | None -> Token_no_expiry
  | Some expires_at ->
      if now_millis >= expires_at then Token_expired
      else if expires_at - now_millis <= refresh_skew_millis then
        Token_expiring_soon
      else Token_valid

let token_needs_refresh = function
  | Token_expiring_soon | Token_expired -> true
  | Token_missing | Token_valid | Token_no_expiry -> false

(* compute_expires_at_millis: expires_in seconds from receipt;
   absent or non-positive expires_in means no known expiry. *)
let compute_expires_at_millis ~now_millis ~expires_in_secs =
  match expires_in_secs with
  | Some secs when secs > 0 -> Some (now_millis + (secs * 1_000))
  | _ -> None

(* Refresh lock/transaction: one refresher at a time per server;
   waiters re-read the store after the lock and skip their own
   refresh when the token is fresh again. Issuer binding rejects
   a refresh whose stored issuer differs from discovery. *)
type refresh_lock = { mutable holder : string option }

let create_refresh_lock () = { holder = None }

let try_acquire_refresh_lock lock owner =
  match lock.holder with
  | None ->
      lock.holder <- Some owner;
      true
  | Some current -> current = owner

let release_refresh_lock lock owner =
  if lock.holder = Some owner then lock.holder <- None

type refresh_decision =
  | Refresh_now
  | Refresh_skip_fresh
  | Refresh_wait_for_holder
  | Refresh_rejected_issuer_mismatch

let refresh_decision ~status ~lock_holder ~self_id ~issuer_matches =
  if not issuer_matches then Refresh_rejected_issuer_mismatch
  else if not (token_needs_refresh status) then Refresh_skip_fresh
  else
    match lock_holder with
    | None -> Refresh_now
    | Some holder when holder = self_id -> Refresh_now
    | Some _ -> Refresh_wait_for_holder

let validate_refresh_token_issuer ~stored_issuer ~discovered_issuer =
  match (stored_issuer, discovered_issuer) with
  | Some stored, Some discovered -> stored = discovered
  | _ -> true

(* Fallback file entry shape (no secret values represented):
   keyed by server name + url, typed "http". *)
let fallback_entry_key ~server_name ~url = server_name ^ "|" ^ url

let fallback_entry_json ~server_name ~url ~expires_at_millis =
  Json.Object
    [
      ("server_name", Json.String server_name);
      ("server_url", Json.String url);
      ("type", Json.String mcp_server_type_http);
      ( "expires_at",
        match expires_at_millis with
        | Some ms -> Json.Int ms
        | None -> Json.Null );
    ]

(* ---------- oauth discovery + login flow ---------- *)

type discovery_timeout = Discovery_requested | Discovery_capped of int

(* auth_status.rs: a capped discovery timeout never exceeds the
   caller's remaining startup budget. *)
let effective_discovery_timeout_ms ~requested_ms = function
  | Discovery_requested -> requested_ms
  | Discovery_capped cap_ms -> min requested_ms cap_ms

type oauth_login_purpose = Login_interactive | Login_silent | Login_return_url

type oauth_login_phase =
  | Login_discovering
  | Login_registering_client
  | Login_waiting_callback
  | Login_exchanging_code
  | Login_persisting
  | Login_done
  | Login_failed of string
  | Login_timed_out

let login_phase_tag = function
  | Login_discovering -> "discovering"
  | Login_registering_client -> "registering_client"
  | Login_waiting_callback -> "waiting_callback"
  | Login_exchanging_code -> "exchanging_code"
  | Login_persisting -> "persisting"
  | Login_done -> "done"
  | Login_failed _ -> "failed"
  | Login_timed_out -> "timed_out"

(* perform_oauth_login order: discover authorization metadata,
   register (or reuse) the client, open the authorization URL /
   return it, wait on the loopback callback server (300s default
   timeout), exchange the code, persist tokens. Silent login
   never opens a browser; return-url hands the URL to the caller
   and completes through callback input. *)
let login_phase_order purpose =
  let browser_step =
    match purpose with
    | Login_interactive -> [ Login_waiting_callback ]
    | Login_silent -> []
    | Login_return_url -> [ Login_waiting_callback ]
  in
  [ Login_discovering; Login_registering_client ]
  @ browser_step
  @ [ Login_exchanging_code; Login_persisting; Login_done ]

type callback_outcome =
  | Callback_code of string
  | Callback_provider_error of { error : string; description : string option }
  | Callback_state_mismatch
  | Callback_timeout

let callback_outcome_to_phase = function
  | Callback_code _ -> Login_exchanging_code
  | Callback_provider_error { error; _ } -> Login_failed error
  | Callback_state_mismatch -> Login_failed "oauth state mismatch"
  | Callback_timeout -> Login_timed_out

(* The callback server guard drops (closes the loopback listener)
   on every exit path, including timeout and provider error. *)
let callback_server_closes_on = function
  | Login_done | Login_failed _ | Login_timed_out -> true
  | _ -> false

(* Discovery endpoints must share the issuer origin unless the
   metadata explicitly lists them (issuer_binding). *)
let validate_authorization_server_endpoints ~issuer ~authorization_endpoint
    ~token_endpoint =
  let origin url =
    match String.index_opt url '/' with
    | None -> url
    | Some _ -> (
        let scheme_end =
          try String.index_from url 0 ':' + 3 with Not_found -> 0
        in
        match String.index_from_opt url scheme_end '/' with
        | Some i -> String.sub url 0 i
        | None -> url)
  in
  origin authorization_endpoint = origin issuer
  && origin token_endpoint = origin issuer

(* ---------- connection_pool.rs: lease ---------- *)

let lease_capability = "codex/connection-lease"
let lease_meta_key = "codex/connectionLease"
let lease_request_timeout_secs = 5

(* A pooled connection is leased to one session at a time; the
   lease rides request metadata, expires on release/disconnect,
   and a second lease request waits up to the lease timeout
   before failing rather than sharing the connection. *)
type connection_lease = {
  mutable holder : string option;
  mutable generation : int;
}

let create_lease () = { holder = None; generation = 0 }

type lease_outcome =
  | Lease_granted of int (* generation *)
  | Lease_held_by_other
  | Lease_already_held

let acquire_lease lease session_id =
  match lease.holder with
  | None ->
      lease.holder <- Some session_id;
      lease.generation <- lease.generation + 1;
      Lease_granted lease.generation
  | Some holder when holder = session_id -> Lease_already_held
  | Some _ -> Lease_held_by_other

let release_lease lease session_id =
  if lease.holder = Some session_id then lease.holder <- None

let lease_is_current lease ~session_id ~generation =
  lease.holder = Some session_id && lease.generation = generation

let lease_meta_json generation =
  Json.Object [ (lease_meta_key, Json.Int generation) ]

(* ---------- connection_manager: startup/status/required ---------- *)

type server_startup_state =
  | Startup_pending
  | Startup_connecting
  | Startup_ready
  | Startup_failed of string
  | Startup_disabled

let startup_state_tag = function
  | Startup_pending -> "pending"
  | Startup_connecting -> "connecting"
  | Startup_ready -> "ready"
  | Startup_failed _ -> "failed"
  | Startup_disabled -> "disabled"

(* required.rs: a required server that fails startup fails the
   session start; optional servers degrade to a warning and the
   tool catalog simply omits them. *)
type required_outcome =
  | Required_ok
  | Required_failed_session of string
  | Optional_degraded of string

let required_outcome ~required ~server_name = function
  | Startup_ready | Startup_disabled -> Required_ok
  | Startup_failed message ->
      if required then
        Required_failed_session
          (Printf.sprintf "required MCP server %s failed to start: %s"
             server_name message)
      else Optional_degraded message
  | Startup_pending | Startup_connecting -> Required_ok

(* Startup waits join an in-flight attempt instead of starting a
   second connection (startup_wait semantics). *)
type startup_wait = Wait_join_in_flight | Wait_start_attempt | Wait_ready
  | Wait_failed of string

let startup_wait_decision = function
  | Startup_connecting -> Wait_join_in_flight
  | Startup_pending -> Wait_start_attempt
  | Startup_ready | Startup_disabled -> Wait_ready
  | Startup_failed message -> Wait_failed message

(* Managed client reconnect: a failed tool call on a reconnectable
   server triggers one reconnect+retry; authentication-required
   failures never auto-retry (they need user action). *)
type managed_call_outcome =
  | Call_ok
  | Call_transport_failed
  | Call_auth_required
  | Call_tool_error

let managed_call_retry ~reconnectable = function
  | Call_transport_failed when reconnectable -> `Reconnect_and_retry_once
  | Call_transport_failed | Call_auth_required | Call_tool_error | Call_ok ->
      `Surface_error
