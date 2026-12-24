(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   rmcp-client client/launcher/oauth-aux files (57
   occurrences).  Host effects are callbacks; literals
   and decision order upstream-verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 57
let opt_map f = function None -> None | Some v -> Some (f v)

let parse_input ~standard ~parse_server_request ~form ~user_verification
    ~user_verification_mode ~mode_of value =
  match standard value with
  | Ok request -> Ok request
  | Error _ -> (
      match parse_server_request value with
      | Error _ -> Error "invalid MCP input request"
      | Ok (`Custom (method_, params) as request)
        when method_ = "openai/elicitation/create" -> (
          match mode_of params with
          | Some "form" -> (
              match form request with
              | Ok () -> Ok request
              | Error err -> Error err)
          | Some mode when mode = user_verification_mode ->
              (match user_verification request with
               | Ok () -> Ok request
               | Error err -> Error err)
          | _ -> Error "unsupported OpenAI elicitation mode")
      | Ok _ -> Error "unsupported MCP input request")
let is_expired ~is_cancelled = is_cancelled
(* active_time_timeout: paused time does not consume the
   budget; pause channel closing falls back to plain
   timeout on remaining. *)
let active_time_timeout ~duration ~is_paused ~await_event ~elapsed_active =
  let rec loop remaining =
    if is_paused () then
      match await_event remaining with
      | `Completed result -> Ok result
      | `Pause_changed -> loop remaining
      | `Pause_channel_closed -> await_event remaining |> (function
          | `Completed result -> Ok result
          | _ -> Error ())
      | `Timed_out -> loop remaining
    else
      match await_event remaining with
      | `Completed result -> Ok result
      | `Timed_out -> Error ()
      | `Pause_channel_closed -> (
          match await_event remaining with
          | `Completed result -> Ok result
          | _ -> Error ())
      | `Pause_changed ->
          if is_paused () then
            let remaining = max 0 (remaining - elapsed_active ()) in
            if remaining = 0 then Error () else loop remaining
          else loop remaining
  in
  loop duration
let listing_result ~optional ~default = function
  | Error `Response_decode -> Error `Unexpected_response
  | Error (`Mcp_error code) when optional && code = `Method_not_found ->
      Ok default
  | other -> other
let install_ready_session state session oauth_runtime =
  match !state with
  | `Closed -> Error "MCP client is shut down"
  | _ -> state := `Ready session; Ok oauth_runtime
let current_session state =
  match state with
  | `Ready session -> Ok session
  | `Connecting -> Error "MCP client not initialized"
  | `Closed -> Error "MCP client is shut down"
let shutdown_for ~cancel_tasks ~replace_closed ~close_process
    ~start_cleanup ~cancel_session ~terminate =
  cancel_tasks ();
  let previous = replace_closed () in
  match close_process () with
  | None -> Ok ()
  | Some process -> (
      match start_cleanup process with
      | Some cleanup ->
          (match previous with
           | `Ready session -> cancel_session session
           | _ -> ());
          cleanup ()
      | None -> terminate process)
let pending_transport_for ~create_inner recipe mode =
  create_inner recipe mode
(* create_pending_transport_inner: recipe dispatch; HTTP
   auth provider dropped when bearer/Authorization set;
   OAuth tokens resolved only when store enabled and no
   bearer/provider/Authorization, pinned to first source;
   NoAuthorizationSupport falls back to stored bearer. *)
let create_pending_transport_inner ~recipe ~open_in_process
    ~connect_parent_socket ~launch_stdio ~http =
  match recipe with
  | `In_process -> opt_map (fun t -> `Byte_stream t) (open_in_process ())
      |> (function Some t -> Ok t | None -> Error "open failed")
  | `Parent_socket -> (
      match connect_parent_socket () with
      | Ok t -> Ok (`Byte_stream t)
      | Error err -> Error err)
  | `Stdio -> (
      match launch_stdio () with
      | Ok t -> Ok (`Stdio t)
      | Error err -> Error err)
  | `Streamable_http -> http ()
(* connect_pending_transport: handshake rejection check,
   discovery restart modes, failure persists legacy OAuth
   and runs cleanup within remaining budget, response
   cache disabled on success. *)
let connect_pending_transport ~handshake ~rejection ~discovery_mode
    ~restart ~persist_if_needed ~cleanup ~disable_cache ~build_session =
  match rejection with
  | Some reason ->
      Error ("MCP request hook rejected the message: " ^ reason)
  | None -> (
      let result =
        match discovery_mode with
        | Some mode -> restart mode
        | None -> handshake ()
      in
      match result with
      | Error err ->
          persist_if_needed ();
          cleanup ();
          Error err
      | Ok service ->
          disable_cache service;
          Ok (build_session service))
let launch_stdio_replacement ~is_stdio_recipe ~has_slot ~launch =
  if not is_stdio_recipe then
    failwith "stdio discovery uses a stdio launch recipe"
  else if not has_slot then Error "missing stdio process"
  else
    match launch () with
    | Ok transport -> Ok transport
    | Error _ -> Error "restart stdio server"
let run_service_operation_once ~timeout ~active_timeout ~label
    operation =
  match timeout with
  | Some duration -> (
      match active_timeout duration operation with
      | Ok result -> result
      | Error () -> Error (`Timeout (label, duration)))
  | None -> operation ()
let run_service_operation_with_transient_retries ~label ~timeout
    ~delays_ms ~remaining_timeout ~run_once ~is_retryable ~warn
    ~sleep_with_deadline operation =
  let rec go attempt = function
    | [] -> failwith "service operation retry loop should return on success or final error"
    | delay :: rest -> (
        match remaining_timeout label timeout with
        | Error err -> Error err
        | Ok attempt_timeout -> (
            match run_once label attempt_timeout operation with
            | Ok result -> Ok result
            | Error error when is_retryable label error -> (
                match delay with
                | None -> Error error
                | Some delay_ms ->
                    warn
                      (Printf.sprintf
                         "streamable HTTP MCP tools/list failed with a retryable error; retrying attempt=%d delay_ms=%d"
                         (attempt + 1) delay_ms);
                    if sleep_with_deadline delay_ms then
                      go (attempt + 1) rest
                    else
                      Error
                        (`Timeout
                           ( label,
                             match timeout with
                             | Some duration -> duration
                             | None -> delay_ms )))
            | Error error -> Error error))
  in
  go 0 (List.map (fun delay -> Some delay) delays_ms @ [ None ])
let run_service_operation_with_pause_state ~current_session ~is_expired
    ~recover ~run_retries ~is_session_expired_404 ~expire ~log_recovery_error
    operation =
  match current_session () with
  | Error err -> Error err
  | Ok session ->
      let reply_expired = is_expired session in
      let session_result =
        if reply_expired then
          match recover session with
          | Error err -> Error err
          | Ok recovered ->
              if is_expired recovered then Error `Transport_closed
              else Ok recovered
        else Ok session
      in
      (match session_result with
       | Error err -> Error err
       | Ok session -> (
           match run_retries session operation with
           | Ok result -> Ok result
           | Error error when is_session_expired_404 error ->
               if reply_expired then begin
                 expire session;
                 Error error
               end
               else
                 (match recover session with
                  | Error err -> log_recovery_error (); Error err
                  | Ok recovered -> run_retries recovered operation)
           | Error error -> Error error))
let is_retryable_tools_list_error ~label ~is_transport_send
    ~is_retryable_streamable =
  label = "tools/list" && is_transport_send && is_retryable_streamable
let is_session_expired_404 ~is_transport_send ~is_session_expired =
  is_transport_send && is_session_expired
let reinitialize_after_session_expiry_inner ~acquire_recovery
    ~state ~failed_session ~same_session ~is_expired
    ~initialize_context ~pending_transport ~connect ~peer_info
    ~install ~persist ~warn ~current_session =
  match acquire_recovery () with
  | Error _ -> Error "MCP client recovery semaphore closed"
  | Ok guard -> (
      let mode =
        match state with
        | `Ready session when not (same_session session failed_session) ->
            Ok None
        | `Ready session when is_expired session ->
            Ok (Some `Expired_reply_recovery)
        | `Ready _ -> Ok (Some `Normal)
        | `Connecting -> Error "MCP client not initialized"
        | `Closed -> Error "MCP client is shut down"
      in
      match mode with
      | Error err -> Error err
      | Ok None -> ignore guard; current_session ()
      | Ok (Some mode) -> (
          match initialize_context with
          | None ->
              Error "MCP client cannot recover before initialize succeeds"
          | Some context -> (
              match pending_transport mode with
              | Error err -> Error err
              | Ok pending -> (
                  match connect pending context mode with
                  | Error err -> Error err
                  | Ok session -> (
                      match peer_info session with
                      | None ->
                          Error
                            "recovered handshake succeeded but server info was missing"
                      | Some _ -> (
                          match install session with
                          | Error err -> Error err
                          | Ok oauth_runtime ->
                              (match persist oauth_runtime with
                               | Error error ->
                                   warn
                                     ("failed to persist OAuth tokens after session recovery: "
                                      ^ error)
                               | Ok () -> ());
                              ignore guard;
                              current_session ()))))))
let reinitialize_after_session_expiry ~inner failed_session =
  inner failed_session None
(* create_oauth_transport_and_runtime: issuer-unbound
   refresh falls back to access-token-only when usable;
   coordinated store only when not access-only. *)
let create_oauth_transport_and_runtime ~validate_client_id
    ~resolve_manager ~validate_refresh_issuer ~access_usable
    ~install_tokens ~refresh_mode ~warn ~server_name ~build =
  match validate_client_id () with
  | Error err -> Error err
  | Ok () -> (
      match resolve_manager () with
      | Error _ ->
          Error
            "failed to resolve OAuth metadata before using stored credentials"
      | Ok manager ->
          let access_only =
            match validate_refresh_issuer () with
            | Ok () -> Ok false
            | Error _ when access_usable -> Ok true
            | Error err -> Error err
          in
          (match access_only with
           | Error err -> Error err
           | Ok access_only -> (
               match install_tokens manager access_only with
               | Error err -> Error err
               | Ok () ->
                   if access_only then
                     warn
                       (Printf.sprintf
                          "stored OAuth refresh credentials could not be bound to their issuer for MCP server `%s`; using the stored access token without refresh"
                          server_name);
                   Ok
                     (build
                        (if access_only then `Access_token_only
                         else
                           match refresh_mode with
                           | `Coordinated -> `Coordinated
                           | `Legacy -> `Legacy)))))
module Service_error_code = struct
  let fmt code = string_of_int code
end
let exec_server_error_requires_authentication = function
  | `Authentication_required -> true
  | _ -> false
let auth_error_requires_authentication = function
  | `Authorization_required | `Token_expired -> true
  | _ -> false
let transport_error_requires_authentication = function
  | `Auth_required -> true
  | `Auth error -> auth_error_requires_authentication error
  | `Http_request error | `Handshake_http_request error ->
      exec_server_error_requires_authentication error
  | `Other -> false
(* stdio launcher local: env/cwd/program resolution,
   new process group, explicit descriptors on Unix, job
   containment on Windows (discovery downgrades to legacy
   without job), stderr drain grace. *)
module Local_stdio_launcher = struct
  let launch_server ~create_env ~resolve_program ~slot_closed ~spawn
      ~build_transport =
    match create_env () with
    | Error err -> Error err
    | Ok envs -> (
        match resolve_program envs with
        | Error err -> Error err
        | Ok program ->
            if slot_closed then
              Error (`Interrupted "MCP client is shut down")
            else
              (match spawn program envs with
               | Error err -> Error err
               | Ok stdio -> Ok (build_transport stdio)))
end
let take_leader leader =
  let taken = !leader in
  leader := None;
  taken
module Unix_terminator = struct
  let terminate_and_wait ~take_leader ~sleep_restart ~restart_grace
      ~shutdown_grace ~pidfd_terminate ~leader_pid
      ~terminate_group ~wait_group_exit ~kill_cleanup reason =
    match take_leader () with
    | None -> Error "Unix MCP group leader already released"
    | Some child ->
        let grace =
          match reason with
          | `Restart -> sleep_restart (); restart_grace
          | `Shutdown -> shutdown_grace
        in
        if pidfd_terminate child grace then Ok ()
        else
          (match leader_pid child with
           | None -> Error "missing Unix MCP group leader PID"
           | Some pid ->
               if terminate_group pid then wait_group_exit pid grace;
               (match kill_cleanup child with
                | Error err -> Error err
                | Ok () -> wait_group_exit pid 1; Ok ()))
end
module Windows_terminator = struct
  let terminate_and_wait ~job_terminate = function
    | `Job_with_root root -> job_terminate root 1
    | _ -> Error "cannot restart an uncontained Windows MCP server"
end
module Unsupported_terminator = struct
  let terminate_and_wait _reason =
    Error "MCP stdio restart is unsupported"
end
module Process_handle = struct
  let terminate_and_wait ~begin_termination ~terminator ~terminate
      reason =
    if not (begin_termination ()) then
      Error (`Interrupted "MCP stdio server is already shutting down")
    else
      match terminator with
      | None -> Error (`Interrupted "missing local MCP stdio process")
      | Some terminator -> (
          match terminator reason with
          | Ok () -> Ok ()
          | Error err -> terminate (); Error err)
end
module Executor_stdio_launcher = struct
  let os_string_to_process_api_string ~is_valid_unicode value label =
    if is_valid_unicode value then Ok value
    else
      Error
        (Printf.sprintf "%s must be valid Unicode for remote MCP stdio"
           label)
  let process_api_argv ~is_valid_unicode program args =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | (value, label) :: rest -> (
          match os_string_to_process_api_string ~is_valid_unicode value label with
          | Ok value -> go (value :: acc) rest
          | Error err -> Error err)
    in
    go [] ((program, "command") :: List.map (fun arg -> (arg, "argument")) args)
  let process_api_env ~is_valid_unicode env =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | (key, value) :: rest -> (
          match
            ( os_string_to_process_api_string ~is_valid_unicode key
                "environment variable name",
              os_string_to_process_api_string ~is_valid_unicode value
                "environment variable value" )
          with
          | Ok key, Ok value -> go ((key, value) :: acc) rest
          | Error err, _ | _, Error err -> Error err)
    in
    go [] env
  let remote_env_policy ~default_env_vars remote_env_vars env =
    if remote_env_vars = [] then (`Core, true, [], env, [])
    else
      ( `All, true, [], env,
        default_env_vars
        @ [ "SYSTEMROOT"; "TEMP"; "TMP"; "SYSTEMDRIVE"; "LOCALAPPDATA" ]
        @ remote_env_vars )
  let launch_server ~cwd ~convert_cwd ~argv ~env ~start ~build =
    match cwd with
    | None -> Error "executor stdio server requires an explicit cwd"
    | Some cwd -> (
        match convert_cwd cwd with
        | Error err -> Error err
        | Ok cwd -> (
            match (argv (), env ()) with
            | Error err, _ | _, Error err -> Error err
            | Ok argv, Ok env -> (
                match start argv cwd env false true with
                | Error err -> Error err
                | Ok started -> Ok (build started))))
end
let remaining_initialize_timeout ~timeout ~deadline_remaining
    ~timeout_error =
  match deadline_remaining with
  | None -> Ok None
  | Some remaining ->
      if remaining <= 0 then Error (timeout_error timeout remaining)
      else Ok (Some remaining)
let handshake_http_error ~unwrap_fallback ~transport_error error =
  transport_error (unwrap_fallback error)
let is_retryable_client_initialize_error ~handshake_error
    ~is_retryable_streamable error =
  match handshake_error error with
  | Some (("send initialize request" | "send discover request"), error) ->
      is_retryable_streamable error
  | Some ("send initialized notification", error) ->
      error = `Transport_channel_closed || is_retryable_streamable error
  | _ -> false
(* connect_with_retries: OAuth refresh excluded from
   handshake budget; only HTTP handshake retryable errors
   retry; transport rebuilt within remaining budget. *)
let connect_with_retries ~delays_ms:_delays_ms ~refresh_oauth ~connect
    ~is_retryable ~has_handshake ~warn ~sleep ~rebuild =
  let rec go attempt transport = function
    | delays ->
        refresh_oauth transport;
        (match connect transport with
         | Ok session -> Ok session
         | Error error -> (
             match delays with
             | [] -> Error error
             | delay_ms :: rest ->
                 if (not has_handshake) || not (is_retryable error) then
                   Error error
                 else begin
                   warn
                     (Printf.sprintf
                        "streamable HTTP MCP initialize failed with a retryable error; retrying attempt=%d delay_ms=%d"
                        (attempt + 1) delay_ms);
                   if not (sleep delay_ms) then Error error
                   else
                     match rebuild () with
                     | Error err -> Error err
                     | Ok transport -> go (attempt + 1) transport rest
                 end))
  in
  go 0
let next_delay state ~poll_interval_ms ~ttl_ms ~elapsed_ms =
  (match poll_interval_ms with
   | Some ms -> state := (Some ms, snd !state)
   | None -> ());
  match fst !state with
  | Some ms -> if ms = 0 then 100 else ms
  | None ->
      let fallback = max 1000 (min 30000 (snd !state * 2)) in
      state := (None, fallback);
      (match ttl_ms with
       | Some ttl ->
           let remaining = max 0 (ttl - elapsed_ms) in
           if remaining > 0 && remaining <= fallback then remaining / 2
           else fallback
       | None -> fallback)
let merged_request_meta message =
  match message with
  | Json.Object fields -> (
      match List.assoc_opt "params" fields with
      | Some (Json.Object params) -> (
          match List.assoc_opt "_meta" params with
          | Some (Json.Object meta) -> Some meta
          | _ -> None)
      | _ -> None)
  | _ -> None
let local_stdio_env_var_names ~is_non_inheritable env_vars =
  match List.find_opt (fun (_, is_remote) -> is_remote) env_vars with
  | Some (name, _) ->
      Error
        (Printf.sprintf
           "env_vars entry `%s` uses source `remote`, which requires remote MCP stdio"
           name)
  | None ->
      Ok
        (List.filter_map
           (fun (name, _) ->
             if is_non_inheritable name then None else Some name)
           env_vars)
type www_parameter = Missing | Value of string | Invalid
type www_authenticate = { error : www_parameter; scope : www_parameter }
let add_parameter state name value =
  let update parameter =
    match (parameter, value) with
    | Missing, Some value -> Value value
    | Missing, None | Value _, _ | Invalid, _ -> Invalid
  in
  if String.lowercase_ascii name = "error" then
    { state with error = update state.error }
  else if String.lowercase_ascii name = "scope" then
    { state with scope = update state.scope }
  else state
let into_insufficient_scope ~valid_scope state =
  match state.error with
  | Value "insufficient_scope" ->
      Some
        (match state.scope with
         | Value scope when valid_scope scope -> Some scope
         | Missing | Value _ | Invalid -> None)
  | Missing | Value _ | Invalid -> None
let connected_pipe ~uuid ~create_named_pipe ~open_child ~register
    direction =
  let name = Printf.sprintf "\\\\.\\pipe\\codex-mcp-%s" uuid in
  let server_access, client_access =
    match direction with
    | `Child_reads -> (`Pipe_access_outbound, `Read)
    | `Child_writes -> (`Pipe_access_inbound, `Generic_write_read_attributes)
  in
  match create_named_pipe name server_access 65536 65536 with
  | Error err -> Error err
  | Ok server -> (
      match open_child name client_access with
      | Error err -> Error err
      | Ok child -> (
          match register server with
          | Error err -> Error err
          | Ok server -> Ok (server, child)))
let lock_credentials ~acquire_lock ~load ~cached_access_token
    ~token_access ~is_rejected ~validate ~store_last ~store_guard =
  match acquire_lock () with
  | Error err -> Error (`Message err)
  | Ok guard -> (
      match load () with
      | Error _ -> Error (`Message "OAuth credential load task failed")
      | Ok None -> Error `Authorization_required
      | Ok (Some tokens) ->
          if
            (match cached_access_token with
             | Some cached -> token_access tokens <> cached
             | None -> false)
            || is_rejected tokens
          then Error `Authorization_required
          else
            (match validate tokens with
             | Error err -> Error (`Message err)
             | Ok () ->
                 store_last tokens;
                 store_guard guard;
                 Ok (guard, tokens)))
let acquire_refresh_guard ~held ~acquire_transaction =
  match held with
  | Some guard -> Ok (Some guard)
  | None -> (
      match acquire_transaction () with
      | Ok guard -> Ok (Some guard)
      | Error err -> Error err)
let credential_store_error error = `Credential_store_error error
let rmcp_credentials ~refresh_expires ~expires_at ~expires_in_ms
    ~client_id ~granted_scopes ~issuer tokens =
  let tokens = refresh_expires tokens in
  let token_received_at =
    opt_map
      (fun expires_at -> max 0 (expires_at - expires_in_ms) / 1000)
      expires_at
  in
  ( client_id, tokens,
    (if token_received_at = None then None else Some expires_in_ms),
    granted_scopes, token_received_at, issuer )
module Ema_credential_lease_debug = struct
  let fmt () = "EmaCredentialLease { .. }"
end
let pin_ema_credentials_in ~server_name ~acquire_lock ~load
    ~current_version ~replace_version ~sanitize =
  let starts =
    String.length server_name >= 8
    && String.sub server_name 0 8 = "ema-idp:"
  in
  if not starts then
    Error "enterprise credentials require the enterprise namespace"
  else
    match acquire_lock () with
    | Error _ -> Error "failed to lock enterprise credentials"
    | Ok lock -> (
        match load lock with
        | Error err -> Error (sanitize err)
        | Ok () -> (
            match current_version lock with
            | Error err -> Error (sanitize err)
            | Ok (Some version) -> Ok version
            | Ok None -> (
                match replace_version lock with
                | Ok version -> Ok version
                | Error err -> Error (sanitize err))))
let invalidate_ema_credentials_if_current_in ~acquire_lock ~is_current
    ~current_version ~pinned_version ~load_latest ~previous
    ~is_cancelled ~invalidate_version ~delete ~sanitize =
  match acquire_lock () with
  | Error _ -> Error "failed to lock enterprise credentials"
  | Ok lock ->
      if not (is_current ()) then Ok ()
      else
        (match current_version lock with
         | Error err -> Error (sanitize err)
         | Ok version ->
             if version <> Some pinned_version then Ok ()
             else
               (match load_latest () with
                | Error err -> Error (sanitize err)
                | Ok None -> Ok ()
                | Ok (Some latest) ->
                    if latest = previous && not (is_cancelled ()) then
                      match invalidate_version lock with
                      | Error err -> Error (sanitize err)
                      | Ok () -> (
                          match delete () with
                          | Ok () -> Ok ()
                          | Error err -> Error (sanitize err))
                    else Ok ()))
let refreshed_tokens ~refresh_token ~scopes ~previous_refresh
    ~previous_scopes ~server_name ~url ~issuer ~client_id
    ~compute_expires_at response =
  ( (match refresh_token with
     | Some _ as token -> token
     | None -> previous_refresh),
    (match scopes with Some _ as scopes -> scopes | None -> previous_scopes),
    server_name, url, issuer, client_id, compute_expires_at response )
let lock_filename = function
  | `File -> "file-store.lock"
  | `Secrets -> "secrets-store.lock"
module OAuth_store_display = struct
  let fmt = function
    | `File -> "fallback file"
    | `Secrets -> "encrypted secrets"
end
let oauth_store_lock_path ~oauth_lock_dir codex_home store =
  codex_home ^ "/" ^ oauth_lock_dir ^ "/" ^ lock_filename store
let acquire_in_with_mode ~create_dir ~open_file ~try_lock ~elapsed
    ~sleep ~record ~store ~mode ~timeout path =
  match create_dir path with
  | Error source -> Error (`Create_dir (store, path, source))
  | Ok () -> (
      match open_file path with
      | Error source -> Error (`Open (store, path, source))
      | Ok file ->
          let rec loop reported =
            match try_lock file mode with
            | Ok () -> Ok (file, reported)
            | Error `Would_block ->
                if elapsed () >= timeout then
                  Error (`Timeout (store, path, timeout, true))
                else begin
                  sleep ();
                  loop true
                end
            | Error (`Other source) ->
                Error (`Lock (store, path, source))
          in
          let result = loop false in
          if timeout > 0 then
            record
              (match result with
               | Ok _ -> "acquired"
               | Error (`Timeout _) -> "timeout"
               | Error _ -> "error");
          result)
let acquire_with_timeout ~find_codex_home ~acquire_in store timeout mode =
  match find_codex_home () with
  | Error source -> Error (`Codex_home (store, source))
  | Ok codex_home -> acquire_in codex_home store timeout mode
