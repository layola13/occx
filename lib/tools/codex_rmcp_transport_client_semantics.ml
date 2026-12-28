(* Completeness deepening round 6 (2026-12-24, tools line):
   semantic 1:1 bodies for 58 registry-only rmcp-client
   occurrences: bounded_stdio_transport 1,
   event_notification_transport 2, executor_process_transport
   1, http_client_adapter 3, local_stdio_transport 2,
   recovery_handshake_cleanup 5, request_hook 2,
   rmcp_client 20, session_expiry_transport 2,
   stdio_handshake 1, stdio_server_launcher 5,
   user_verification 1, tests/streamable_http_test_support
   13 (upstream codex 52baeae).  Root-owned async/host
   effects (processes, sockets, HTTP, tokio tasks/channels,
   clocks) are parameters; decision sequence and error
   wording are upstream-verbatim.  Credential values are
   opaque labels.  Existing verified bodies are reused:
   Codex_tools_shallow_surface_semantics (request-hook meta
   edits, user-verification reason meta),
   Codex_rmcp_http_adapter_body (known legacy versions),
   Codex_rmcp_oauth_ema_semantics (OAuth runtime kinds,
   stored-credentials accessors). *)

module Json = Codex_json
module Oauth = Codex_rmcp_oauth_ema_semantics
module Store = Codex_rmcp_oauth_store_body
module Shallow = Codex_tools_shallow_surface_semantics
module Adapter = Codex_rmcp_http_adapter_body

let trim = String.trim

type protocol_mode = Legacy | V20260728 | Discover_local_stdio

let modern_protocol_version = Adapter.modern_protocol_version
let legacy_protocol_version = "2025-06-18"

(* protocol_mode stdio_mode: Legacy stays; discovery with
   no requested version stays; modern without a requested
   version falls back to Legacy for stdio; an explicit
   2026-07-28 request selects modern; anything else is an
   InvalidInput naming the requested value. *)
let stdio_mode mode requested_version =
  match (mode, requested_version) with
  | Legacy, _ -> Ok Legacy
  | Discover_local_stdio, None -> Ok Discover_local_stdio
  | V20260728, None -> Ok Legacy
  | _, Some version when version = modern_protocol_version ->
      Ok V20260728
  | _, Some version ->
      Error
        (Printf.sprintf
           "unsupported CODEX_MCP_PROTOCOL_VERSION `%s` for stdio MCP \
            server; expected `2026-07-28`"
           version)

(* ============ bounded_stdio_transport.rs ============ *)

let max_mcp_stdio_line_bytes = 8 * 1024 * 1024

type bounded_stdio_transport = {
  bounded_stdin : string option ref;
  bounded_stdin_locked : bool;
  bounded_pending_line : string;
  bounded_stdout : string;
  bounded_program_name : string;
}

(* into_legacy_pipes (bounded_stdio_transport.rs:45):
   try-lock stdin (contention is io::Error::other), take it
   (absent is BrokenPipe "MCP stdin closed"), and chain the
   pending partial line ahead of buffered stdout. *)
let into_legacy_pipes transport =
  if transport.bounded_stdin_locked then
    Error (`Other "stdin lock contended")
  else
    match !(transport.bounded_stdin) with
    | None -> Error (`Broken_pipe "MCP stdin closed")
    | Some stdin ->
        transport.bounded_stdin := None;
        Ok (transport.bounded_pending_line ^ transport.bounded_stdout, stdin)

(* ============ event_notification_transport.rs ============ *)

let max_queued_event_notification_bytes = 2 * 1024 * 1024

type event_notification_channel = {
  channel_queue : string list ref;
  channel_available_bytes : int ref;
}

type event_notification_sender = {
  sender_channel : event_notification_channel;
}

type event_notification_receiver = {
  receiver_channel : event_notification_channel;
}

(* event_notification_channel (event_notification_transport.rs:41):
   unbounded queue plus one shared byte semaphore seeded
   with the 2 MiB cap, cloned into both halves. *)
let event_notification_channel () =
  let channel =
    {
      channel_queue = ref [];
      channel_available_bytes =
        ref max_queued_event_notification_bytes;
    }
  in
  ({ sender_channel = channel }, { receiver_channel = channel })

type 'inner event_notification_transport = {
  capture_inner : 'inner;
  capture_routes : (string * string) list ref;
}

(* capture_event_notifications (event_notification_transport.rs:92):
   wrap the transport, routes start empty. *)
let capture_event_notifications inner =
  { capture_inner = inner; capture_routes = ref [] }

(* ============ executor_process_transport.rs ============ *)

(* PROCESS_COUNTER starts at 1; ids are logical handles
   scoped to the executor connection, not OS pids. *)
let process_counter = ref 1

(* next_process_id (executor_process_transport.rs:222):
   relaxed fetch-add, "mcp-stdio-{index}". *)
let next_process_id () =
  let index = !process_counter in
  process_counter := index + 1;
  Printf.sprintf "mcp-stdio-%d" index

(* ============ recovery_handshake_cleanup.rs ============ *)

type cleanup_allocation = {
  allocation_adapter : string;
  allocation_uri : string;
  allocation_session : string;
  mutable allocation_auth : string option;
  mutable allocation_headers : (string * string) list;
  mutable allocation_done : bool ref option;
}

type recovery_state = {
  mutable recovery_allocation : cleanup_allocation option;
  mutable recovery_oauth : Oauth.oauth_runtime_kind option;
  mutable recovery_refreshes : bool ref list;
  mutable recovery_rejected : string list;
  mutable recovery_completed : bool;
  mutable recovery_cancelled : bool;
}

type recovery_handshake_cleanup = {
  cleanup_state : recovery_state;
  cleanup_runtime_available : bool;
}

let make_recovery_cleanup ~runtime_available =
  {
    cleanup_state =
      {
        recovery_allocation = None;
        recovery_oauth = None;
        recovery_refreshes = [];
        recovery_rejected = [];
        recovery_completed = false;
        recovery_cancelled = false;
      };
    cleanup_runtime_available = runtime_available;
  }

let authorization_state cleanup =
  (cleanup.cleanup_state.recovery_oauth,
   cleanup.cleanup_state.recovery_refreshes)

(* current_cleanup_token: a rejected token never cleans up. *)
let current_cleanup_token cleanup token =
  match token with
  | Some token
    when List.mem token cleanup.cleanup_state.recovery_rejected ->
      None
  | other -> other

(* resolve_token (recovery_handshake_cleanup.rs:100): with
   no OAuth runtime the fallback is filtered directly;
   otherwise wait out every refresh registered so far,
   read the cleanup token, and repeat while new refreshes
   appeared during the read. *)
let resolve_token cleanup ~fallback ~wait_refresh
    ~cleanup_access_token =
  match (authorization_state cleanup) with
  | None, _ -> current_cleanup_token cleanup fallback
  | Some _oauth, _ ->
      let waited = ref 0 in
      let rec loop () =
        let _, refreshes = authorization_state cleanup in
        List.iteri
          (fun index refresh ->
            if index >= !waited then wait_refresh refresh)
          refreshes;
        waited := List.length refreshes;
        let token = cleanup_access_token () in
        let _, refreshes = authorization_state cleanup in
        if List.length refreshes > !waited then loop ()
        else current_cleanup_token cleanup token
      in
      loop ()

(* set_oauth (recovery_handshake_cleanup.rs:142). *)
let set_oauth cleanup oauth =
  cleanup.cleanup_state.recovery_oauth <- Some oauth

(* update_auth_and_headers (recovery_handshake_cleanup.rs:209):
   only the tracked session's allocation is updated; auth
   is replaced only when present, headers extend (later
   values win per name). *)
let update_auth_and_headers cleanup ~session ~auth ~headers =
  match cleanup.cleanup_state.recovery_allocation with
  | Some allocation when allocation.allocation_session = session ->
      if auth <> None then allocation.allocation_auth <- auth;
      allocation.allocation_headers <-
        List.fold_left
          (fun acc (name, value) ->
            (name, value) :: List.remove_assoc name acc)
          allocation.allocation_headers headers
  | _ -> ()

type sdk_delete_claim =
  | Untracked
  | Already_claimed of bool ref
  | Owned of string (* spawned cleanup task label *)

(* claim_sdk_delete (recovery_handshake_cleanup.rs:237):
   untracked session or no runtime -> Untracked; an
   existing done token -> AlreadyClaimed with that token;
   otherwise claim by installing the done token and spawn
   the shared cleanup task (completion is drop-guarded). *)
let claim_sdk_delete cleanup ~session ~spawn_cleanup =
  match cleanup.cleanup_state.recovery_allocation with
  | Some allocation when allocation.allocation_session = session -> (
      match allocation.allocation_done with
      | Some done_token -> Already_claimed done_token
      | None ->
          if not cleanup.cleanup_runtime_available then Untracked
          else
            let done_token = ref false in
            allocation.allocation_done <- Some done_token;
            Owned
              (spawn_cleanup ~adapter:allocation.allocation_adapter
                 ~uri:allocation.allocation_uri
                 ~session:allocation.allocation_session
                 ~auth:allocation.allocation_auth
                 ~headers:allocation.allocation_headers ~done_token))
  | _ -> Untracked

(* wait_after_failure (recovery_handshake_cleanup.rs:297):
   wait on the allocation's done token when claimed. *)
let wait_after_failure cleanup ~wait_done =
  match cleanup.cleanup_state.recovery_allocation with
  | Some allocation -> (
      match allocation.allocation_done with
      | Some done_token -> wait_done done_token
      | None -> ())
  | None -> ()

(* ============ http_client_adapter.rs ============ *)

type streamable_http_client_adapter = {
  mutable adapter_request_hook : string option;
  mutable adapter_handshake_rejection : string option ref option;
  mutable adapter_handshake_cleanup :
    recovery_handshake_cleanup option;
  mutable adapter_initialize_cancellation : bool ref option;
}

(* set_request_hook (http_client_adapter.rs:188): a hook
   installs a fresh handshake-rejection cell whose clone is
   returned; clearing the hook clears the cell. *)
let set_request_hook adapter hook =
  adapter.adapter_handshake_rejection <-
    (match hook with Some _ -> Some (ref None) | None -> None);
  adapter.adapter_request_hook <- hook;
  adapter.adapter_handshake_rejection

(* enable_recovery_cancellation (http_client_adapter.rs:197):
   install the cleanup handle and a fresh initialize
   cancellation token, returning its clone. *)
let enable_recovery_cancellation adapter cleanup =
  adapter.adapter_handshake_cleanup <- Some cleanup;
  let token = ref false in
  adapter.adapter_initialize_cancellation <- Some token;
  token

(* set_recovery_cleanup_oauth (http_client_adapter.rs:207):
   forward to the cleanup handle when present. *)
let set_recovery_cleanup_oauth adapter oauth =
  match adapter.adapter_handshake_cleanup with
  | Some cleanup -> set_oauth cleanup oauth
  | None -> ()

(* ============ local_stdio_transport.rs / stdio_server_launcher.rs ============ *)

type discovery_outcome =
  | Discovery_reply
  | Discovery_retry_legacy
  | Discovery_late of {
      late_reply : discovery_reply;
      after_reoffer : bool;
    }

and discovery_reply =
  | Reply_discover of string list (* supported versions *)
  | Reply_initialize of string (* protocol version *)
  | Reply_other_result of string
  | Reply_error of {
      error_code : int;
      error_data_supported : string list option;
      error_id_present : bool;
      error_message : string;
    }
  | Reply_unreachable

type discovery = {
  discovery_finished : bool;
  discovery_outcome : discovery_outcome option;
  discovery_retry_at_ms : int option;
  discovery_probe_id : string option;
  discovery_initialize_id : string option;
}

type local_stdio_transport = {
  mutable local_discovery : discovery option;
  mutable local_child : string option;
}

(* watch_discovery (local_stdio_transport.rs:192): aim for
   three seconds of discovery, reserving at least a
   quarter of short timeouts and half of longer ones for a
   fresh initialize: probe = clamp(3s, limit/2, limit -
   limit/4); no timeout means no retry deadline. *)
let local_watch_discovery transport ~timeout_ms ~now_ms =
  let retry_at =
    Option.map
      (fun limit ->
        let probe_timeout =
          max (limit / 2) (min 3000 (limit - (limit / 4)))
        in
        now_ms + probe_timeout)
      timeout_ms
  in
  transport.local_discovery <-
    Some
      {
        discovery_finished = false;
        discovery_outcome = None;
        discovery_retry_at_ms = retry_at;
        discovery_probe_id = None;
        discovery_initialize_id = None;
      };
  retry_at

(* take_child (local_stdio_transport.rs:213). *)
let take_child transport =
  let child = transport.local_child in
  transport.local_child <- None;
  child

type stdio_process_ref = {
  process_ref_id : string;
  process_ref_cleanup : string option;
}

type stdio_server_transport = {
  transport_inner : [ `Local of local_stdio_transport | `Executor ];
  transport_process : stdio_process_ref;
  transport_local_cleanup : string option;
}

(* start_local_cleanup (stdio_server_launcher.rs:168): no
   local cleanup -> None; otherwise start it under the
   current runtime handle and map its error to io::other. *)
let start_local_cleanup process_ref ~reason ~start =
  match process_ref.process_ref_cleanup with
  | None -> None
  | Some cleanup ->
      Some
        (fun () ->
          match start ~cleanup ~reason with
          | Ok () -> Ok ()
          | Error message -> Error (`Other message))

(* has_local_cleanup (stdio_server_launcher.rs:267). *)
let has_local_cleanup transport =
  transport.transport_local_cleanup <> None

(* watch_discovery (stdio_server_launcher.rs:272): only
   local transports watch discovery; executor -> None. *)
let stdio_watch_discovery transport ~timeout_ms ~now_ms =
  match transport.transport_inner with
  | `Local local ->
      Some (local_watch_discovery local ~timeout_ms ~now_ms)
  | `Executor -> None

(* process_ref (stdio_server_launcher.rs:282): weak process
   handle plus the cloned local cleanup. *)
let process_ref transport =
  {
    process_ref_id = transport.transport_process.process_ref_id;
    process_ref_cleanup = transport.transport_local_cleanup;
  }

type stdio_process_slot = {
  slot_process : stdio_process_ref;
  mutable slot_closed : bool;
}

(* process_slot (stdio_server_launcher.rs:289): fresh
   registration, not closed. *)
let process_slot transport =
  { slot_process = process_ref transport; slot_closed = false }

(* ============ session_expiry_transport.rs ============ *)

type session_expiry_transport = {
  expiry_inner : string;
  expiry_session_expired : bool ref;
  expiry_service_cancellation : bool ref;
}

(* serve_http_transport (session_expiry_transport.rs:96):
   fresh service cancellation, session-expiry wrapping
   inside tool-list-change tracking, lifecycle passed
   through to serve_client. *)
let serve_http_transport ~service ~transport ~revision ~lifecycle
    ~session_expired ~serve_client =
  let service_cancellation = ref false in
  serve_client ~service
    ~transport:
      {
        expiry_inner = transport;
        expiry_session_expired = session_expired;
        expiry_service_cancellation = service_cancellation;
      }
    ~revision ~lifecycle ~service_cancellation

(* spawn_http_transport (session_expiry_transport.rs:124):
   with a cancellation token spawn the worker under it,
   otherwise plain with_client. *)
let spawn_http_transport ~client ~config ~cancellation ~spawn_with_ct
    ~with_client =
  match cancellation with
  | Some cancellation -> spawn_with_ct ~client ~config ~cancellation
  | None -> with_client ~client ~config

(* ============ stdio_handshake.rs restart_mode ============ *)

type initialize_error =
  | Init_expected_result of discovery_reply option
  | Init_no_compatible of string list (* server supported *)
  | Init_legacy_fallback_failed of {
      discover : initialize_error;
      fallback : initialize_error;
    }
  | Init_connection_closed
  | Init_json_rpc of int (* error code *)
  | Init_transport_io of [ `Broken_pipe | `Connection_reset | `Other ]
  | Init_other

let unsupported_protocol_version_code = -32022
let method_not_found_code = -32601

(* restart_for_versions: modern wins, else any known legacy
   version restarts legacy, else no restart. *)
let restart_for_versions supported =
  if List.mem modern_protocol_version supported then
    Some Discover_local_stdio
  else if
    List.exists Adapter.is_known_legacy_protocol_version supported
  then Some Legacy
  else None

(* offered_restart_mode: only an unsupported-protocol-version
   error carrying a parseable supported list offers a mode. *)
let offered_restart_mode ~error_code ~supported =
  if error_code <> unsupported_protocol_version_code then None
  else
    match supported with
    | None -> None
    | Some versions -> restart_for_versions versions

(* should_restart_legacy: a legacy initialize result (not
   after a discovery reply), a no-compatible list that
   restarts legacy, or legacy-fallback failures where
   discover consumed the helper's first request. *)
let should_restart_legacy error discovery =
  match error with
  | Init_expected_result (Some (Reply_initialize version)) ->
      discovery <> Some Discovery_reply
      && Adapter.is_known_legacy_protocol_version version
  | Init_no_compatible server_supported ->
      restart_for_versions server_supported = Some Legacy
  | Init_legacy_fallback_failed { discover; fallback } -> (
      match fallback with
      | Init_connection_closed -> true
      | Init_json_rpc _ ->
          discover = Init_json_rpc method_not_found_code
      | Init_transport_io (`Broken_pipe | `Connection_reset) -> true
      | _ -> false)
  | _ -> discovery = Some Discovery_retry_legacy

(* restart_mode (stdio_handshake.rs:18): non-late outcomes
   restart legacy only per should_restart_legacy; a late
   discover result negotiates modern or legacy or fails
   NoCompatible; a late legacy initialize restarts legacy;
   a late error re-offers discovery once, or legacy only
   with a response id.  Errors wrap in HandshakeError with
   no status. *)
let restart_mode ~error ~discovery =
  match discovery with
  | Some (Discovery_late { late_reply; after_reoffer }) -> (
      let result =
        match late_reply with
        | Reply_discover supported -> (
            match restart_for_versions supported with
            | Some mode -> Ok (Some mode)
            | None ->
                Error
                  (Printf.sprintf
                     "NoCompatibleProtocolVersion client=[%s] \
                      server=[%s]"
                     modern_protocol_version
                     (String.concat "," supported)))
        | Reply_initialize version
          when Adapter.is_known_legacy_protocol_version version ->
            Ok (Some Legacy)
        | Reply_error
            { error_code; error_data_supported; error_id_present; _ } -> (
            match
              offered_restart_mode ~error_code
                ~supported:error_data_supported
            with
            | Some Discover_local_stdio when not after_reoffer ->
                Ok (Some Discover_local_stdio)
            | Some Legacy when error_id_present -> Ok (Some Legacy)
            | _ -> Error "JsonRpcError")
        | Reply_other_result _ | Reply_initialize _ ->
            Error "ExpectedInitResult"
        | Reply_unreachable ->
            Error "a late discovery reply is a response or error"
      in
      match result with
      | Ok _ as ok -> ok
      | Error message ->
          Error (Printf.sprintf "HandshakeError(status=None): %s" message))
  | _ ->
      Ok
        (if should_restart_legacy error discovery then Some Legacy
         else None)

(* ============ user_verification.rs ============ *)

(* into_meta (user_verification.rs:42):
   {"openai/userVerificationReason": <camelCase reason>};
   the reason rendering is the verified shallow body. *)
let user_verification_into_meta reason =
  Shallow.User_verification.into_meta reason

(* ============ request_hook.rs ============ *)

type request_edits = {
  edits_meta : Shallow.Mcp_request_edits.metadata_edit list;
  edits_headers : (string * string) list;
}

(* prepare_message (request_hook.rs:77): replies have no
   method and are untouched; params._meta is decoded
   (absent/null -> None, malformed propagates), the hook
   prepares with no tool name, and meta edits require
   params null-or-object before applying and writing back
   params._meta.  The edits are returned either way. *)
let prepare_message ~body ~prepare =
  match Json.member "method" body with
  | Some (Json.String method_) -> (
      let params =
        Option.value (Json.member "params" body) ~default:Json.Null
      in
      let meta_json =
        match params with
        | Json.Object fields -> List.assoc_opt "_meta" fields
        | _ -> None
      in
      let meta =
        match meta_json with
        | None | Some Json.Null -> Ok None
        | Some (Json.Object fields) -> Ok (Some fields)
        | Some _ -> Error "invalid type for _meta"
      in
      match meta with
      | Error _ as error -> error
      | Ok meta -> (
          match prepare ~method_ ~tool_name:None ~meta with
          | Error _ as error -> error
          | Ok edits ->
              if edits.edits_meta = [] then Ok (Some (body, edits))
              else if
                params <> Json.Null
                && (match params with Json.Object _ -> false | _ -> true)
              then Error "Invalid MCP parameters"
              else
                let shallow_edits =
                  { Shallow.Mcp_request_edits.meta = edits.edits_meta }
                in
                match
                  Shallow.Mcp_request_edits.apply_meta shallow_edits meta
                with
                | Error _ as error -> error
                | Ok next_meta ->
                    let params_fields =
                      match params with
                      | Json.Object fields -> fields
                      | _ -> []
                    in
                    let next_params =
                      Json.Object
                        (("_meta",
                          match next_meta with
                          | Some fields -> Json.Object fields
                          | None -> Json.Null)
                        :: List.remove_assoc "_meta" params_fields)
                    in
                    let body_fields =
                      match body with
                      | Json.Object fields -> fields
                      | _ -> []
                    in
                    Ok
                      (Some
                         ( Json.Object
                             (("params", next_params)
                             :: List.remove_assoc "params" body_fields),
                           edits ))))
  | _ -> Ok None

let runtime_auth_headers =
  [ "authorization"; "x-openai-agent-assertion";
    "chatgpt-account-id"; "x-openai-fedramp" ]

let reserved_header_names =
  [ "x-codex-agent-scope"; "x-openai-product-sku";
    "x-openai-internal-caller";
    "x-openai-connectors-authorization-schema"; "x-api-key";
    "x-real-ip"; "x-original-forwarded-for"; "x-original-url";
    "x-original-uri"; "x-rewrite-url"; "x-http-method";
    "x-http-method-override"; "x-method-override" ]

let reserved_header_prefixes =
  [ "x-openai-trusted-"; "x-forwarded-"; "x-envoy-" ]

let reserved_header_suffixes = [ "-authorization"; "-token" ]

let has_prefix prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let has_suffix suffix s =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* apply_headers (request_hook.rs:182): duplicate hook
   header names refuse first; every name must be new,
   x-prefixed, and outside the runtime-auth / reserved
   name, prefix and suffix sets; only then insert all. *)
let apply_headers edits ~headers =
  let names = List.map fst edits.edits_headers in
  let unique_names =
    List.fold_left
      (fun acc name -> if List.mem name acc then acc else name :: acc)
      [] names
  in
  if List.length names <> List.length unique_names then
    Error "MCP request hook supplied multiple values for an HTTP header"
  else if
    List.exists
      (fun name ->
        List.mem_assoc name headers
        || not (has_prefix "x-" name)
        || List.mem name runtime_auth_headers
        || List.mem name reserved_header_names
        || List.exists (fun prefix -> has_prefix prefix name)
             reserved_header_prefixes
        || List.exists (fun suffix -> has_suffix suffix name)
             reserved_header_suffixes)
      names
  then Error "MCP request hook supplied a protected HTTP header"
  else
    Ok
      (List.fold_left
         (fun acc (name, value) ->
           (name, value) :: List.remove_assoc name acc)
         headers edits.edits_headers)

(* ============ rmcp_client.rs ============ *)

(* remaining_operation_timeout (rmcp_client.rs:414): no
   deadline -> no timeout; an elapsed deadline is a Timeout
   carrying the original timeout (or zero); otherwise the
   remaining budget. *)
let remaining_operation_timeout ~label ~timeout_ms ~deadline_ms
    ~now_ms =
  match deadline_ms with
  | None -> Ok None
  | Some deadline ->
      let remaining = max 0 (deadline - now_ms) in
      if remaining = 0 then
        Error
          (`Timeout
            (label, Option.value timeout_ms ~default:remaining))
      else Ok (Some remaining)

type elicitation_meta =
  | Elicitation_mcp of (string * Json.t) list option
  | Elicitation_openai_form of Json.t option
  | Elicitation_openai_elicitation_form of Json.t option
  | Elicitation_user_verification of Json.t option

(* take_traceparent (rmcp_client.rs:466): tracestate is
   always removed; traceparent is removed and returned
   only when it is a string.  No meta object -> None. *)
let take_traceparent elicitation =
  let fields =
    match elicitation with
    | Elicitation_mcp meta -> meta
    | Elicitation_openai_form meta
    | Elicitation_openai_elicitation_form meta
    | Elicitation_user_verification meta -> (
        match meta with
        | Some (Json.Object fields) -> Some fields
        | _ -> None)
  in
  match fields with
  | None -> (elicitation, None)
  | Some fields ->
      let fields = List.remove_assoc "tracestate" fields in
      let traceparent = List.assoc_opt "traceparent" fields in
      let fields = List.remove_assoc "traceparent" fields in
      let elicitation =
        match elicitation with
        | Elicitation_mcp _ -> Elicitation_mcp (Some fields)
        | Elicitation_openai_form _ ->
            Elicitation_openai_form (Some (Json.Object fields))
        | Elicitation_openai_elicitation_form _ ->
            Elicitation_openai_elicitation_form
              (Some (Json.Object fields))
        | Elicitation_user_verification _ ->
            Elicitation_user_verification (Some (Json.Object fields))
      in
      ( elicitation,
        match traceparent with
        | Some (Json.String parent) -> Some parent
        | _ -> None )

type transport_recipe =
  | Recipe_in_process of string
  | Recipe_parent_socket of string
  | Recipe_stdio of {
      stdio_program : string;
      stdio_args : string list;
      stdio_env : (string * string) list option;
      stdio_env_vars : string list;
      stdio_cwd : string option;
      stdio_launcher : string;
      stdio_protocol_mode : protocol_mode;
    }
  | Recipe_streamable_http of {
      http_server_name : string;
      http_url : string;
      http_bearer_token : string option;
      http_headers : (string * string) list option;
      http_env_headers : (string * string) list option;
      http_oauth_config : string option;
      http_store_mode : Store.store_mode;
      http_keyring_backend : Store.keyring_backend_kind;
      http_pinned_credential_store_set : bool;
      http_auth_provider : bool;
      http_redirect_mode : string;
      http_oauth_refresh_mode : string;
      http_request_hook : string option;
    }

type rmcp_client = {
  client_recipe : transport_recipe;
  client_protocol_mode : protocol_mode;
  client_requires_read_only_tools : bool;
  client_stdio_process : stdio_process_slot option;
  client_pending_transport : string;
}

let fresh_client ~recipe ~protocol_mode ~pending_transport
    ~stdio_process =
  {
    client_recipe = recipe;
    client_protocol_mode = protocol_mode;
    client_requires_read_only_tools = false;
    client_stdio_process = stdio_process;
    client_pending_transport = pending_transport;
  }

(* with_read_only_tools (rmcp_client.rs:580). *)
let with_read_only_tools client requires =
  { client with client_requires_read_only_tools = requires }

let read_only_tools_meta_key = "openai/readOnly"

(* apply_read_only_tools_meta: insert openai/readOnly=true,
   creating the meta object when absent. *)
let apply_read_only_tools_meta client meta =
  if client.client_requires_read_only_tools then
    let fields = Option.value meta ~default:[] in
    Some
      ((read_only_tools_meta_key, Json.Bool true)
      :: List.remove_assoc read_only_tools_meta_key fields)
  else meta

(* matches_result_body_source (rmcp_client.rs:614): only a
   streamable-HTTP recipe can match; runtime auth when
   required, no pinned credential store, and url/headers/
   env-headers exactly equal. *)
let matches_result_body_source client ~require_runtime_auth
    ~expected_url ~expected_headers ~expected_env_headers =
  match client.client_recipe with
  | Recipe_streamable_http recipe ->
      ((not require_runtime_auth) || recipe.http_auth_provider)
      && not recipe.http_pinned_credential_store_set
      && recipe.http_url = expected_url
      && recipe.http_headers = expected_headers
      && recipe.http_env_headers = expected_env_headers
  | _ -> false

(* new_in_process_client (rmcp_client.rs:640): byte-stream
   client, Legacy mode. *)
let new_in_process_client ~factory ~new_byte_stream_client =
  new_byte_stream_client ~recipe:(Recipe_in_process factory)
    ~protocol_mode:Legacy

(* new_parent_socket_client (rmcp_client.rs:651). *)
let new_parent_socket_client ~socket ~protocol_mode
    ~new_byte_stream_client =
  new_byte_stream_client ~recipe:(Recipe_parent_socket socket)
    ~protocol_mode

(* new_stdio_client (rmcp_client.rs:683): Legacy wrapper. *)
let new_stdio_client ~program ~args ~env ~env_vars ~cwd ~launcher
    ~new_stdio_client_with_protocol_mode =
  new_stdio_client_with_protocol_mode ~program ~args ~env ~env_vars
    ~cwd ~launcher ~protocol_mode:Legacy

(* new_stdio_client_with_protocol_mode (rmcp_client.rs:705):
   a requested CODEX_MCP_PROTOCOL_VERSION is removed from
   env only for modern/discovery modes, stdio_mode decides
   (error propagates), the pending transport is created
   (error wrapped io::other) and only a stdio pending
   transport yields a process slot. *)
let new_stdio_client_with_protocol_mode ~program ~args ~env ~env_vars
    ~cwd ~launcher ~protocol_mode ~create_pending_transport
    ~process_slot_of_pending =
  let requested_version, env =
    match protocol_mode with
    | Legacy -> (None, env)
    | V20260728 | Discover_local_stdio -> (
        match env with
        | None -> (None, None)
        | Some entries ->
            ( List.assoc_opt "CODEX_MCP_PROTOCOL_VERSION" entries,
              Some
                (List.remove_assoc "CODEX_MCP_PROTOCOL_VERSION"
                   entries) ))
  in
  match stdio_mode protocol_mode requested_version with
  | Error message -> Error (`Other message)
  | Ok protocol_mode ->
      let recipe =
        Recipe_stdio
          {
            stdio_program = program;
            stdio_args = args;
            stdio_env = env;
            stdio_env_vars = env_vars;
            stdio_cwd = cwd;
            stdio_launcher = launcher;
            stdio_protocol_mode = protocol_mode;
          }
      in
      (match create_pending_transport recipe with
      | Error message -> Error (`Other message)
      | Ok pending_transport ->
          Ok
            (fresh_client ~recipe ~protocol_mode ~pending_transport
               ~stdio_process:(process_slot_of_pending pending_transport)))

(* new_streamable_http_client (rmcp_client.rs:761): Legacy
   wrapper over the protocol-mode constructor. *)
let new_streamable_http_client ~server_name ~url ~bearer_token
    ~http_headers ~env_http_headers ~store_mode ~keyring_backend
    ~auth_provider ~new_with_protocol_mode =
  new_with_protocol_mode ~server_name ~url ~bearer_token ~http_headers
    ~env_http_headers ~store_mode ~keyring_backend ~auth_provider
    ~protocol_mode:Legacy

(* new_streamable_http_client_with_protocol_mode
   (rmcp_client.rs:789): bearer becomes Resolved, no OAuth
   config, Legacy redirect + refresh modes, no request
   hook. *)
let new_streamable_http_client_with_protocol_mode ~server_name ~url
    ~bearer_token ~http_headers ~env_http_headers ~store_mode
    ~keyring_backend ~auth_provider ~protocol_mode
    ~new_with_redirect_mode =
  new_with_redirect_mode ~server_name ~url
    ~bearer_token:
      (Option.map (fun token -> `Resolved token) bearer_token)
    ~http_headers ~env_http_headers ~oauth_config:None ~store_mode
    ~keyring_backend ~auth_provider ~protocol_mode
    ~redirect_mode:"legacy" ~oauth_refresh_mode:"legacy"
    ~request_hook:None

(* new_streamable_http_client_with_protocol_mode_and_redirect_mode
   (rmcp_client.rs:821): build the recipe (pinned store
   empty, originator captured by host), create the pending
   transport, fresh client state. *)
let new_streamable_http_client_with_protocol_mode_and_redirect_mode
    ~server_name ~url ~bearer_token ~http_headers ~env_http_headers
    ~oauth_config ~store_mode ~keyring_backend ~auth_provider
    ~protocol_mode ~redirect_mode ~oauth_refresh_mode ~request_hook
    ~create_pending_transport =
  let recipe =
    Recipe_streamable_http
      {
        http_server_name = server_name;
        http_url = url;
        http_bearer_token =
          (match bearer_token with
          | Some (`Resolved token) -> Some token
          | Some (`Deferred token) -> Some token
          | None -> None);
        http_headers;
        http_env_headers = env_http_headers;
        http_oauth_config = oauth_config;
        http_store_mode = store_mode;
        http_keyring_backend = keyring_backend;
        http_pinned_credential_store_set = false;
        http_auth_provider = auth_provider;
        http_redirect_mode = redirect_mode;
        http_oauth_refresh_mode = oauth_refresh_mode;
        http_request_hook = request_hook;
      }
  in
  match create_pending_transport recipe with
  | Error _ as error -> error
  | Ok pending_transport ->
      Ok
        (fresh_client ~recipe ~protocol_mode ~pending_transport
           ~stdio_process:None)

(* meta_string: trimmed, non-empty string meta values only. *)
let meta_string meta key =
  match meta with
  | None -> None
  | Some fields -> (
      match List.assoc_opt key fields with
      | Some (Json.String value) ->
          let value = trim value in
          if value = "" then None else Some value
      | _ -> None)

type tool_with_connector_id = {
  tool_name : string;
  tool_meta : (string * Json.t) list option;
  connector_id : string option;
  connector_name : string option;
  connector_description : string option;
}

(* list_tools_with_connector_ids (rmcp_client.rs:1026):
   index result meta openai/apps by connectorId, backfill
   connector_name/description wire strings from the shared
   app entry when non-blank, then resolve display name /
   description with their fallback keys. *)
let list_tools_with_connector_ids ~list_tools ~params ~timeout_ms =
  match list_tools ~params ~timeout_ms with
  | Error _ as error -> error
  | Ok (result_meta, next_cursor, tools) ->
      let apps =
        match result_meta with
        | Some fields -> (
            match List.assoc_opt "openai/apps" fields with
            | Some (Json.Array entries) ->
                List.filter_map
                  (fun app ->
                    match Json.member "connectorId" app with
                    | Some (Json.String id) -> Some (id, app)
                    | _ -> None)
                  entries
            | _ -> [])
        | None -> []
      in
      let tools =
        List.map
          (fun (tool_name, tool_meta) ->
            let connector_id = meta_string tool_meta "connector_id" in
            let tool_meta =
              match (connector_id, tool_meta) with
              | Some id, Some fields -> (
                  match List.assoc_opt id apps with
                  | None -> Some fields
                  | Some app ->
                      Some
                        (List.fold_left
                           (fun fields (shared_key, tool_key) ->
                             match Json.member shared_key app with
                             | Some (Json.String value)
                               when trim value <> "" ->
                                 (tool_key, Json.String value)
                                 :: List.remove_assoc tool_key fields
                             | _ -> fields)
                           fields
                           [ ("connectorName", "connector_name");
                             ( "connectorDescription",
                               "connector_description" ) ]))
              | _ -> tool_meta
            in
            let connector_name =
              match meta_string tool_meta "connector_name" with
              | Some _ as name -> name
              | None -> meta_string tool_meta "connector_display_name"
            in
            let connector_description =
              match meta_string tool_meta "connector_description" with
              | Some _ as description -> description
              | None -> meta_string tool_meta "connectorDescription"
            in
            {
              tool_name;
              tool_meta;
              connector_id;
              connector_name;
              connector_description;
            })
          tools
      in
      Ok (result_meta, next_cursor, tools)

(* read_resource_with_elicitation (rmcp_client.rs:1223):
   trace meta first, OAuth refresh, then the paused service
   operation; request-scoped inputs require protocol
   2026-07-28 inside the operation; persist OAuth after. *)
let read_resource_with_elicitation ~params_meta ~timeout_ms
    ~with_current_trace ~refresh_oauth_if_needed
    ~run_service_operation ~peer_protocol_version ~read_resource
    ~persist_oauth_tokens =
  let params_meta = with_current_trace params_meta in
  match refresh_oauth_if_needed () with
  | Error _ as error -> error
  | Ok () -> (
      match
        run_service_operation ~label:"resources/read" ~timeout_ms
          ~operation:(fun () ->
            if peer_protocol_version () <> Some modern_protocol_version
            then
              Error
                (`Invalid_request
                  "request-scoped MCP inputs require protocol \
                   2026-07-28")
            else read_resource ~params_meta)
      with
      | Error _ as error -> error
      | Ok result ->
          persist_oauth_tokens ();
          Ok result)

type tool_call_timeout =
  | Overall_timeout of int option
  | Per_request_timeout of { initial_ms : int; follow_up_ms : int }

type tool_call_options = {
  options_timeout : tool_call_timeout;
  options_on_progress : (string -> unit) option;
}

let tool_call_options_of_timeout timeout =
  { options_timeout = timeout; options_on_progress = None }

type call_tool_result = {
  result_content_texts : string list;
  result_is_error : bool;
  result_meta : (string * Json.t) list option;
}

type tool_call_error = {
  call_error_message : string;
  call_error_auth_required : bool;
  call_error_transport_challenge : string option;
}

let plain_call_error message =
  {
    call_error_message = message;
    call_error_auth_required = false;
    call_error_transport_challenge = None;
  }

(* authentication_required_result: local expiry and server
   rejection share one reconnect signal without exposing
   token-endpoint or transport details. *)
let authentication_required_result error =
  if not error.call_error_auth_required then Error error
  else
    Ok
      {
        result_content_texts =
          [ "MCP authentication required. Reconnect to continue \
             using this server." ];
        result_is_error = true;
        result_meta =
          Some
            [ ( "mcp/www_authenticate",
                Json.String "Bearer error=\"invalid_token\"" ) ];
      }

type session_facts = {
  session_capabilities_present : bool;
  session_modern : bool;
}

type attempt_outcome =
  | Attempt_complete of call_tool_result
  | Attempt_pending of string (* task label *)
  | Attempt_local_error of tool_call_error
  | Attempt_service_error of tool_call_error

(* call_tool_with_admission (rmcp_client.rs:1317): refresh
   first (auth failure becomes the reconnect result),
   arguments must be an object, admission is checked on
   every attempt but consumed once a task is accepted,
   hook edits are prepared once and replayed, meta resolves
   per session with read-only + trace applied, modern
   sessions go through the task call, legacy through
   on-drop cancellation; a transport AuthRequired challenge
   becomes the Authentication-required result without
   replaying the call. *)
let call_tool_with_admission client ~name ~arguments ~meta_for_session
    ~options ~send_elicitation_present ~admit
    ~refresh_oauth_if_needed ~run_service_operation ~prepare_hook
    ~with_current_trace ~task_call ~legacy_send ~finish_task
    ~persist_oauth_tokens =
  match refresh_oauth_if_needed () with
  | Error error -> authentication_required_result error
  | Ok () -> (
      let arguments =
        match arguments with
        | None -> Ok None
        | Some (Json.Object fields) -> Ok (Some fields)
        | Some other ->
            Error
              (plain_call_error
                 (Printf.sprintf
                    "MCP tool arguments must be a JSON object, got %s"
                    (Json.to_string other)))
      in
      match arguments with
      | Error _ as error -> error
      | Ok _arguments ->
          let requested_modern =
            client.client_protocol_mode <> Legacy
          in
          let admission = ref (Some admit) in
          let prepared = ref None in
          let initial_timeout, follow_up_timeout =
            match options.options_timeout with
            | Overall_timeout duration -> (duration, None)
            | Per_request_timeout { initial_ms; follow_up_ms } ->
                (Some initial_ms, Some follow_up_ms)
          in
          let attempt session =
            if not session.session_capabilities_present then
              Attempt_local_error
                (plain_call_error
                   "MCP session has no negotiated server capabilities")
            else
              match meta_for_session () with
              | Error message ->
                  Attempt_local_error (plain_call_error message)
              | Ok meta_value -> (
                  let meta =
                    match meta_value with
                    | None -> Ok None
                    | Some (Json.Object fields) -> Ok (Some fields)
                    | Some other ->
                        Error
                          (Printf.sprintf
                             "MCP tool request _meta must be a JSON \
                              object, got %s"
                             (Json.to_string other))
                  in
                  match meta with
                  | Error message ->
                      Attempt_local_error (plain_call_error message)
                  | Ok meta ->
                      let meta =
                        with_current_trace
                          (apply_read_only_tools_meta client meta)
                      in
                      let modern_session =
                        requested_modern && session.session_modern
                      in
                      if (not modern_session) && send_elicitation_present
                      then
                        Attempt_service_error
                          (plain_call_error
                             "request-scoped MCP inputs require \
                              protocol 2026-07-28")
                      else
                        let task_meta =
                          if modern_session then meta else None
                        in
                        let hook_result =
                          match prepare_hook with
                          | None -> Ok (meta, None)
                          | Some prepare -> (
                              let edits_result =
                                match !prepared with
                                | Some edits -> Ok edits
                                | None -> (
                                    match
                                      prepare ~method_:"tools/call"
                                        ~tool_name:(Some name) ~meta
                                    with
                                    | Ok edits ->
                                        prepared := Some edits;
                                        Ok edits
                                    | Error _ as error -> error)
                              in
                              match edits_result with
                              | Error message -> Error message
                              | Ok edits -> (
                                  let shallow_edits =
                                    {
                                      Shallow.Mcp_request_edits.meta =
                                        edits.edits_meta;
                                    }
                                  in
                                  match
                                    Shallow.Mcp_request_edits
                                    .apply_meta shallow_edits meta
                                  with
                                  | Error message -> Error message
                                  | Ok meta -> Ok (meta, Some edits)))
                        in
                        match hook_result with
                        | Error message ->
                            Attempt_local_error
                              (plain_call_error message)
                        | Ok (meta, _edits) -> (
                            match !admission with
                            | None ->
                                Attempt_service_error
                                  (plain_call_error "UnexpectedResponse")
                            | Some check -> (
                                match check () with
                                | Error message ->
                                    Attempt_local_error
                                      (plain_call_error message)
                                | Ok () ->
                                    if modern_session then
                                      match
                                        task_call ~name ~meta
                                          ~task_meta
                                      with
                                      | Error error ->
                                          Attempt_service_error error
                                      | Ok (Attempt_pending _ as pending)
                                        ->
                                          admission := None;
                                          (match
                                             (follow_up_timeout, pending)
                                           with
                                          | None, Attempt_pending task ->
                                              finish_task ~task
                                                ~timeout_ms:None
                                                ~on_progress:
                                                  options
                                                    .options_on_progress
                                          | _ -> pending)
                                      | Ok outcome -> outcome
                                    else
                                      match legacy_send ~name ~meta with
                                      | Error error ->
                                          Attempt_service_error error
                                      | Ok result ->
                                          Attempt_complete result)))
          in
          let result =
            run_service_operation ~label:"tools/call"
              ~timeout_ms:initial_timeout ~attempt
          in
          let result =
            match result with
            | Ok (Attempt_complete result) ->
                persist_oauth_tokens ();
                Ok result
            | Ok (Attempt_pending task) ->
                let finished =
                  finish_task ~task ~timeout_ms:follow_up_timeout
                    ~on_progress:options.options_on_progress
                in
                persist_oauth_tokens ();
                (match finished with
                | Attempt_complete result -> Ok result
                | Attempt_local_error error
                | Attempt_service_error error ->
                    Error error
                | Attempt_pending _ ->
                    Error (plain_call_error "UnexpectedResponse"))
            | Ok (Attempt_local_error error)
            | Ok (Attempt_service_error error) ->
                Error error
            | Error error -> Error error
          in
          match result with
          | Ok _ as ok -> ok
          | Error error -> (
              match error.call_error_transport_challenge with
              | Some challenge ->
                  Ok
                    {
                      result_content_texts =
                        [ "Authentication required" ];
                      result_is_error = true;
                      result_meta =
                        Some
                          [ ( "mcp/www_authenticate",
                              Json.Array [ Json.String challenge ] )
                          ];
                    }
              | None -> authentication_required_result error))

(* call_tool_with_elicitation (rmcp_client.rs:1294):
   overall timeout, elicitation sender present, admission
   always Ok. *)
let call_tool_with_elicitation client ~name ~arguments
    ~meta_for_session ~timeout_ms ~call_with_admission =
  call_with_admission client ~name ~arguments ~meta_for_session
    ~options:
      (tool_call_options_of_timeout (Overall_timeout timeout_ms))
    ~send_elicitation_present:true ~admit:(fun () -> Ok ())

(* send_custom_notification (rmcp_client.rs:1537): refresh,
   notifications/custom with no timeout, persist. *)
let send_custom_notification ~method_ ~params
    ~refresh_oauth_if_needed ~run_service_operation
    ~persist_oauth_tokens =
  match refresh_oauth_if_needed () with
  | Error _ as error -> error
  | Ok () -> (
      match
        run_service_operation ~label:"notifications/custom"
          ~timeout_ms:None ~operation:(fun () ->
            Ok (`Custom_notification (method_, params)))
      with
      | Error _ as error -> error
      | Ok _sent ->
          persist_oauth_tokens ();
          Ok ())

(* send_custom_request_with_timeout (rmcp_client.rs:1576):
   refresh, traced custom request under requests/custom,
   persist. *)
let send_custom_request_with_timeout ~method_ ~params ~timeout_ms
    ~refresh_oauth_if_needed ~run_service_operation
    ~traced_custom_request ~persist_oauth_tokens =
  match refresh_oauth_if_needed () with
  | Error _ as error -> error
  | Ok () -> (
      match
        run_service_operation ~label:"requests/custom" ~timeout_ms
          ~operation:(fun () ->
            Ok (traced_custom_request ~method_ ~params))
      with
      | Error _ as error -> error
      | Ok response ->
          persist_oauth_tokens ();
          Ok response)

(* send_custom_request (rmcp_client.rs:1567): no timeout. *)
let send_custom_request ~method_ ~params ~send_with_timeout =
  send_with_timeout ~method_ ~params ~timeout_ms:None

(* send_event_stream_request (rmcp_client.rs:1605): service
   first, fresh notification channel, traced events/stream
   request carrying the sender, cancellable send. *)
let send_event_stream_request ~params ~service
    ~traced_custom_request ~send_cancellable_request =
  match service () with
  | Error _ as error -> error
  | Ok service ->
      let sender, receiver = event_notification_channel () in
      let request =
        traced_custom_request ~method_:"events/stream" ~params
      in
      (match
         send_cancellable_request ~service ~request ~sender
       with
      | Error _ as error -> error
      | Ok handle -> Ok (handle, receiver))

(* managed_oauth_credentials (rmcp_client.rs:1673): no
   runtime -> None; otherwise Some of the runtime owner's
   stored credentials (Legacy persistor / Coordinated
   store), each normalized by its accessor. *)
let managed_oauth_credentials ~oauth_runtime ~legacy_stored
    ~coordinated_stored =
  match oauth_runtime () with
  | None -> None
  | Some Oauth.Legacy_runtime ->
      Some (Oauth.persistor_stored_credentials (legacy_stored ()))
  | Some Oauth.Coordinated_runtime ->
      Some
        (Oauth.credential_store_stored_credentials
           (coordinated_stored ()))

(* ============ tests/streamable_http_test_support.rs ============ *)

let session_post_failure_control_path =
  "/test/control/session-post-failure"

let initialize_post_failure_control_path =
  "/test/control/initialize-post-failure"

let initialized_notification_post_failure_control_path =
  "/test/control/initialized-notification-post-failure"

let test_bearer_label = "test-bearer"
let test_timeout_secs = 5

(* init_params: elicitation form capability, codex-test
   0.0.0-test titled "Codex rmcp recovery test", protocol
   2025-06-18. *)
let init_params =
  Json.Object
    [ ("capabilities",
       Json.Object
         [ ("elicitation", Json.Object [ ("form", Json.Object []) ]) ]);
      ("clientInfo",
       Json.Object
         [ ("name", Json.String "codex-test");
           ("version", Json.String "0.0.0-test");
           ("title", Json.String "Codex rmcp recovery test") ]);
      ("protocolVersion", Json.String legacy_protocol_version) ]

(* expected_echo_result (streamable_http_test_support.rs:71):
   success, no result_type, structured echo + null env. *)
let expected_echo_result message =
  {
    result_content_texts = [];
    result_is_error = false;
    result_meta =
      Some
        [ ( "structuredContent",
            Json.Object
              [ ("echo", Json.String ("ECHOING: " ^ message));
                ("env", Json.Null) ] );
          ("resultType", Json.Null) ];
  }

(* initialize_client_with_timeout
   (streamable_http_test_support.rs:112): accept elicitation
   with empty content. *)
let initialize_client_with_timeout ~client ~timeout_secs ~initialize =
  initialize ~client ~params:init_params ~timeout_secs
    ~elicitation_action:"accept" ~elicitation_content:(Json.Object [])

(* initialize_client (streamable_http_test_support.rs:108):
   five seconds. *)
let initialize_client ~client ~initialize =
  initialize_client_with_timeout ~client
    ~timeout_secs:test_timeout_secs ~initialize

(* create_client_with_http_client
   (streamable_http_test_support.rs:86): test-streamable-http
   at {base}/mcp, test bearer, File store, then initialize. *)
let create_client_with_http_client ~base_url ~http_client
    ~new_streamable_http_client ~initialize =
  match
    new_streamable_http_client ~server_name:"test-streamable-http"
      ~url:(base_url ^ "/mcp") ~bearer_token:(Some test_bearer_label)
      ~http_headers:None ~env_http_headers:None
      ~store_mode:Store.Store_file ~http_client
      ~auth_provider:false
  with
  | Error _ as error -> error
  | Ok client -> (
      match initialize_client ~client ~initialize with
      | Error _ as error -> error
      | Ok () -> Ok client)

(* create_remote_client (streamable_http_test_support.rs:137):
   test-streamable-http-remote, same shape, initialize
   inline at five seconds. *)
let create_remote_client ~base_url ~http_client
    ~new_streamable_http_client ~initialize =
  match
    new_streamable_http_client
      ~server_name:"test-streamable-http-remote"
      ~url:(base_url ^ "/mcp") ~bearer_token:(Some test_bearer_label)
      ~http_headers:None ~env_http_headers:None
      ~store_mode:Store.Store_file ~http_client
      ~auth_provider:false
  with
  | Error _ as error -> error
  | Ok client -> (
      match
        initialize ~client ~params:init_params
          ~timeout_secs:test_timeout_secs
          ~elicitation_action:"accept"
          ~elicitation_content:(Json.Object [])
      with
      | Error _ as error -> error
      | Ok () -> Ok client)

(* call_echo_tool (streamable_http_test_support.rs:174):
   echo with {message}, no meta, five seconds. *)
let call_echo_tool ~client ~message ~call_tool =
  call_tool ~client ~name:"echo"
    ~arguments:
      (Some (Json.Object [ ("message", Json.String message) ]))
    ~meta:None ~timeout_secs:test_timeout_secs

(* Control-arm helpers: POST the failure spec to the
   control path and assert 204 No Content. *)
let arm_control ~base_url ~path ~body ~post_json =
  match post_json ~url:(base_url ^ path) ~body with
  | Error _ as error -> error
  | Ok status ->
      if status = 204 then Ok ()
      else
        Error
          (Printf.sprintf "assertion failed: status %d != 204" status)

let json_rpc_failure_body ~message =
  Json.to_string
    (Json.Object
       [ ("jsonrpc", Json.String "2.0");
         ("id", Json.Int 1);
         ( "error",
           Json.Object
             [ ("code", Json.Int (-32000));
               ("message", Json.String message) ] ) ])

(* arm_session_post_failure (streamable_http_test_support.rs:192). *)
let arm_session_post_failure ~base_url ~status ~remaining
    ~www_authenticate_headers ~post_json =
  arm_control ~base_url ~path:session_post_failure_control_path
    ~body:
      (Json.Object
         [ ("status", Json.Int status);
           ("remaining", Json.Int remaining);
           ( "www_authenticate_headers",
             Json.Array
               (List.map
                  (fun header -> Json.String header)
                  www_authenticate_headers) ) ])
    ~post_json

(* arm_session_post_json_rpc_failure
   (streamable_http_test_support.rs:212). *)
let arm_session_post_json_rpc_failure ~base_url ~status ~remaining
    ~post_json =
  arm_control ~base_url ~path:session_post_failure_control_path
    ~body:
      (Json.Object
         [ ("status", Json.Int status);
           ("remaining", Json.Int remaining);
           ("content_type", Json.String "application/json");
           ( "body",
             Json.String
               (json_rpc_failure_body
                  ~message:"transient session failure") ) ])
    ~post_json

(* arm_initialized_notification_post_json_rpc_failure
   (streamable_http_test_support.rs:239). *)
let arm_initialized_notification_post_json_rpc_failure ~base_url
    ~status ~remaining ~post_json =
  arm_control ~base_url
    ~path:initialized_notification_post_failure_control_path
    ~body:
      (Json.Object
         [ ("status", Json.Int status);
           ("remaining", Json.Int remaining);
           ("content_type", Json.String "application/json");
           ( "body",
             Json.String
               (json_rpc_failure_body
                  ~message:"transient session failure") ) ])
    ~post_json

(* arm_initialize_post_failure
   (streamable_http_test_support.rs:268). *)
let arm_initialize_post_failure ~base_url ~status ~remaining
    ~post_json =
  arm_control ~base_url ~path:initialize_post_failure_control_path
    ~body:
      (Json.Object
         [ ("status", Json.Int status);
           ("remaining", Json.Int remaining) ])
    ~post_json

(* arm_initialize_post_json_rpc_failure
   (streamable_http_test_support.rs:286). *)
let arm_initialize_post_json_rpc_failure ~base_url ~status ~remaining
    ~post_json =
  arm_control ~base_url ~path:initialize_post_failure_control_path
    ~body:
      (Json.Object
         [ ("status", Json.Int status);
           ("remaining", Json.Int remaining);
           ("content_type", Json.String "application/json");
           ( "body",
             Json.String
               (json_rpc_failure_body
                  ~message:"transient initialize failure") ) ])
    ~post_json

(* spawn_streamable_http_server
   (streamable_http_test_support.rs:313): the child reserves
   its own port (127.0.0.1:0) and reports it via the
   bound_addr file; readiness wait is twenty seconds. *)
let spawn_streamable_http_server ~tempdir ~server_bin ~spawn
    ~wait_for_server =
  let startup_dir = tempdir () in
  let bound_addr_path = startup_dir ^ "/bound_addr" in
  match
    spawn ~program:(server_bin ())
      ~env:[ ("MCP_STREAMABLE_HTTP_BIND_ADDR", "127.0.0.1:0");
             ("MCP_STREAMABLE_HTTP_BOUND_ADDR_FILE", bound_addr_path) ]
      ~kill_on_drop:true
  with
  | Error _ as error -> error
  | Ok child -> (
      match
        wait_for_server ~child ~bound_addr_path ~timeout_secs:20
      with
      | Error _ as error -> error
      | Ok address -> Ok (child, "http://" ^ address))

(* spawn_exec_server (streamable_http_test_support.rs:348):
   codex exec-server on ws://127.0.0.1:0 with a temp
   CODEX_HOME, stdin null, stdout piped, stderr inherited;
   connect with the remote-test client name and
   reqwest-default proxy policy. *)
let spawn_exec_server ~tempdir ~cargo_bin ~spawn ~read_listen_url
    ~connect_websocket =
  let codex_home = tempdir () in
  match
    spawn ~program:(cargo_bin "codex")
      ~args:[ "exec-server"; "--listen"; "ws://127.0.0.1:0" ]
      ~stdin:"null" ~stdout:"piped" ~stderr:"inherit"
      ~kill_on_drop:true ~env:[ ("CODEX_HOME", codex_home) ]
  with
  | Error _ as error -> error
  | Ok child -> (
      match read_listen_url ~child with
      | Error _ as error -> error
      | Ok websocket_url -> (
          match
            connect_websocket ~url:websocket_url
              ~client_name:"rmcp-client-remote-http-test"
              ~proxy_policy:"reqwest_default"
          with
          | Error _ as error -> error
          | Ok client -> Ok (codex_home, child, client)))
