(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   rmcp-client auth/transport/oauth-store files (72
   occurrences).  Host effects are callbacks; literals
   and decision order upstream-verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 72
let opt_map f = function None -> None | Some v -> Some (f v)

(* auth_status.rs *)
let determine_auth_status_from_discovery ~debug server_name url =
  function
  | Ok (Some _) -> Ok (`Logged_out `Login)
  | Ok None -> Ok `Unsupported
  | Error error ->
      debug
        (Printf.sprintf
           "failed to detect OAuth support for MCP server `%s` at %s: %s"
           server_name url error);
      Error error
let discover_streamable_http_oauth_with_manager ~resolve_metadata
    ~callback_mode ~set_metadata ~select_initial_scopes
    ~normalize_scopes ~login_discovery_error =
  match resolve_metadata () with
  | Ok (false, _) -> Ok None
  | Ok (true, metadata) ->
      let mode =
        match callback_mode metadata with
        | Some mode -> mode
        | None -> `Callback_specific
      in
      set_metadata metadata;
      Ok (Some (mode, normalize_scopes (select_initial_scopes [])))
  | Error `No_authorization_support -> Ok None
  | Error err -> Error (login_discovery_error err)
let discover_streamable_http_oauth_with_headers_and_http_client
    ~make_adapter ~make_manager ~set_allow_missing_issuer ~discover
    timeout =
  match make_adapter timeout with
  | Error err -> Error err
  | Ok adapter -> (
      match make_manager adapter with
      | Error err -> Error err
      | Ok manager ->
          set_allow_missing_issuer manager true;
          discover manager)
(* bounded_stdio_transport.rs *)
let decode_pending_message ~parse ~debug ~program_name pending =
  let line =
    if pending <> "" && pending.[String.length pending - 1] = '\r' then
      String.sub pending 0 (String.length pending - 1)
    else pending
  in
  match parse line with
  | Ok message -> Some message
  | Error error ->
      debug
        (Printf.sprintf "Failed to parse local MCP server message (%s): %s"
           program_name error);
      None
let receive_message ~fill_buf ~warn ~program_name ~max_line_bytes
    ~pending ~set_pending ~consume ~decode =
  let rec loop () =
    match fill_buf () with
    | Error error ->
        warn
          (Printf.sprintf "Failed to read MCP server stdout (%s): %s"
             program_name error);
        None
    | Ok "" ->
        if !pending = "" then None else decode ()
    | Ok bytes ->
        let newline = String.index_opt bytes '\n' in
        let content_len =
          match newline with Some index -> index | None -> String.length bytes
        in
        if content_len > max_line_bytes - String.length !pending then begin
          warn
            (Printf.sprintf
               "MCP stdio line exceeds %d bytes (%s); closing transport"
               max_line_bytes program_name);
          set_pending "";
          None
        end
        else begin
          set_pending (!pending ^ String.sub bytes 0 content_len);
          consume (content_len + if newline <> None then 1 else 0);
          if newline <> None then
            match decode () with
            | Some message -> Some message
            | None -> loop ()
          else loop ()
        end
  in
  loop ()
(* elicitation_client_service.rs *)
let clone_send_elicitation send_elicitation request_id request =
  send_elicitation request_id request
module Elicitation_service = struct
  (* Early cancellations bounded: full set or >1024-byte
     string id saturates and clears retained ids. *)
  let handle_notification ~pending ~early ~saturated ~max_early
      ~delegate notification request_id =
    (match (notification, request_id) with
     | `Cancelled, Some request_id -> (
         match List.assoc_opt request_id !pending with
         | Some cancel ->
             pending :=
               List.filter (fun (id, _) -> id <> request_id) !pending;
             cancel ()
         | None ->
             if (not !saturated) && not (List.mem request_id !early) then
               if
                 List.length !early = max_early
                 || (match request_id with
                     | `String id -> String.length id > 1024
                     | `Number _ -> false)
               then begin
                 saturated := true;
                 early := []
               end
               else early := request_id :: !early)
     | _ -> ());
    delegate notification
  let get_info ~handler_info = handler_info ()
end
(* ema_auth.rs discovery: expected issuer makes parse/
   validation/auth errors fatal, otherwise skip issuer;
   well-known URL order oauth, oidc, path-oidc, root
   oauth; issuer mismatch and origin change are fatal. *)
let discover_ema_authorization_metadata ~discover_resource
    ~expected_issuer ~try_issuer ~no_server_message =
  match discover_resource () with
  | Error err -> Error err
  | Ok (resource, issuers) ->
      let rec go = function
        | [] -> Error no_server_message
        | issuer :: rest -> (
            match try_issuer issuer with
            | Ok found -> Ok (found, resource)
            | Error (`Fatal err) -> Error err
            | Error `Skip -> go rest)
      in
      ignore expected_issuer;
      go issuers
module Ema_error_detail = struct
  let fmt ~stage ~status ~message =
    (match stage with Some stage -> stage ^ ": " | None -> "")
    ^ (match status with
       | Some status -> Printf.sprintf "HTTP %d: " status
       | None -> "")
    ^ message
end
module Ema_token_source_error = struct
  let fmt ~credential ~failure ~unexpected_detail =
    match unexpected_detail with
    | Some detail -> detail
    | None -> (
        match (credential, failure) with
        | _, Some `Insufficient_resource ->
            "The MCP authorization server requires additional user authentication; contact your administrator"
        | `Keyring, Some `Identity_client_rejected ->
            "The enterprise IdP rejected the configured MCP OAuth client; contact your administrator"
        | `Account, Some (`Invalid_grant_enterprise
                        | `Insufficient_enterprise
                        | `Identity_client_rejected) ->
            "Complete enterprise sign-in for this MCP server"
        | `Account, Some `Reauthentication_required ->
            "Sign in to your Codex account to restore enterprise MCP access"
        | `Keyring, Some (`Invalid_grant_enterprise
                        | `Insufficient_enterprise
                        | `Reauthentication_required) ->
            "Complete enterprise sign-in to restore MCP access"
        | _, Some `Invalid_grant_resource ->
            "The MCP authorization server rejected the enterprise grant: invalid_grant"
        | _, None -> "enterprise MCP token exchange failed"
        | _ -> "enterprise MCP token exchange failed")
end
module Ema_access_token_debug = struct
  let fmt ~expires_in =
    Printf.sprintf
      "EmaAccessToken { access_token: \"[REDACTED]\", expires_in: %s }"
      expires_in
end
let clear_rejected_token token rejected =
  match !token with
  | Some value when value = rejected -> token := None
  | _ -> ()
let resolve_ema_idp_identity_in ~issuer ~client_id ~credentials_match
    ~stored_subject ~resolve_endpoint ~acquire_lock ~reread =
  if String.trim issuer = "" || String.trim client_id = "" then
    Error "ema_auth requires a non-empty enterprise IdP issuer and client ID"
  else if not credentials_match then
    Error
      "stored enterprise IdP credentials do not match the configured issuer and client"
  else
    match stored_subject () with
    | Error err -> Error err
    | Ok () -> (
        match resolve_endpoint () with
        | Error _ ->
            Error "enterprise IdP discovery or validation failed"
        | Ok endpoint -> (
            match acquire_lock () with
            | Error _ -> Error "failed to lock enterprise credentials"
            | Ok lock -> (
                match reread lock endpoint with
                | Ok identity -> Ok identity
                | Error _ ->
                    Error "enterprise IdP credential reread task failed")))

(* executor_process_transport.rs line buffer *)
type line_buffer = {
  mutable lb_bytes : string;
  mutable lb_scanned_len : int;
  mutable lb_pending_line_bytes : int;
  lb_max_line_bytes : int;
}
let discard_pending_line buffer =
  let complete =
    max 0 (String.length buffer.lb_bytes - buffer.lb_pending_line_bytes)
  in
  buffer.lb_bytes <- String.sub buffer.lb_bytes 0 complete;
  buffer.lb_scanned_len <- min buffer.lb_scanned_len complete;
  buffer.lb_pending_line_bytes <- 0
let extend_from_slice buffer bytes =
  let rec go remaining =
    match String.index_opt remaining '\n' with
    | Some newline_index ->
        if
          newline_index
          > buffer.lb_max_line_bytes - buffer.lb_pending_line_bytes
        then begin
          discard_pending_line buffer;
          Error buffer.lb_max_line_bytes
        end
        else begin
          buffer.lb_bytes <-
            buffer.lb_bytes ^ String.sub remaining 0 (newline_index + 1);
          buffer.lb_pending_line_bytes <- 0;
          go
            (String.sub remaining (newline_index + 1)
               (String.length remaining - newline_index - 1))
        end
    | None ->
        if
          String.length remaining
          > buffer.lb_max_line_bytes - buffer.lb_pending_line_bytes
        then begin
          discard_pending_line buffer;
          Error buffer.lb_max_line_bytes
        end
        else begin
          buffer.lb_bytes <- buffer.lb_bytes ^ remaining;
          buffer.lb_pending_line_bytes <-
            buffer.lb_pending_line_bytes + String.length remaining;
          Ok ()
        end
  in
  go bytes
let take_line buffer =
  let rest =
    String.sub buffer.lb_bytes buffer.lb_scanned_len
      (String.length buffer.lb_bytes - buffer.lb_scanned_len)
  in
  match String.index_opt rest '\n' with
  | None ->
      buffer.lb_scanned_len <- String.length buffer.lb_bytes;
      None
  | Some relative ->
      let newline_index = buffer.lb_scanned_len + relative in
      let line = String.sub buffer.lb_bytes 0 newline_index in
      buffer.lb_bytes <-
        String.sub buffer.lb_bytes (newline_index + 1)
          (String.length buffer.lb_bytes - newline_index - 1);
      buffer.lb_scanned_len <- 0;
      Some line
let take_remaining buffer =
  if buffer.lb_bytes = "" then None
  else begin
    let remaining = buffer.lb_bytes in
    buffer.lb_bytes <- "";
    buffer.lb_scanned_len <- 0;
    buffer.lb_pending_line_bytes <- 0;
    Some remaining
  end
let trim_trailing_carriage_return line =
  if line <> "" && line.[String.length line - 1] = '\r' then
    String.sub line 0 (String.length line - 1)
  else line
type executor_transport = {
  et_stdout : line_buffer;
  et_stderr : line_buffer;
  mutable et_closed : bool;
  mutable et_last_seq : int;
  et_program_name : string;
}
let note_seq transport seq =
  transport.et_last_seq <- max transport.et_last_seq seq
let should_accept_seq transport seq =
  if seq <= transport.et_last_seq then false
  else begin
    transport.et_last_seq <- seq;
    true
  end
let close_for_lost_output transport expected_seq received_seq =
  transport.et_stdout.lb_bytes <- "";
  transport.et_stderr.lb_bytes <- "";
  transport.et_closed <- true;
  Printf.sprintf
    "remote MCP server output stream lost process events: expected sequence %d, received %d"
    expected_seq received_seq
let close_for_oversized_line ~warn transport stream_name max_line_bytes =
  warn
    (Printf.sprintf
       "Remote MCP server %s line exceeds %d bytes (%s); closing transport"
       stream_name max_line_bytes transport.et_program_name);
  transport.et_stderr.lb_bytes <- "";
  transport.et_closed <- true
let push_stderr ~info transport bytes =
  match extend_from_slice transport.et_stderr bytes with
  | Error max -> Error max
  | Ok () ->
      let rec drain () =
        match take_line transport.et_stderr with
        | None -> ()
        | Some line ->
            info
              (Printf.sprintf "MCP server stderr (%s): %s"
                 transport.et_program_name
                 (trim_trailing_carriage_return line));
            drain ()
      in
      drain ();
      Ok ()
let flush_stderr ~info transport =
  match take_remaining transport.et_stderr with
  | None -> ()
  | Some line ->
      info
        (Printf.sprintf "MCP server stderr (%s): %s"
           transport.et_program_name line)
let push_process_output ~warn ~info transport stream bytes =
  match stream with
  | `Stdout | `Pty -> (
      match extend_from_slice transport.et_stdout bytes with
      | Ok () -> ()
      | Error max -> close_for_oversized_line ~warn transport "stdout" max)
  | `Stderr -> (
      match push_stderr ~info transport bytes with
      | Ok () -> ()
      | Error max ->
          transport.et_stdout.lb_bytes <- "";
          close_for_oversized_line ~warn transport "stderr" max)
let push_process_output_if_new ~warn ~info transport seq stream bytes =
  if should_accept_seq transport seq then
    push_process_output ~warn ~info transport stream bytes
let take_stdout_message ~parse ~debug transport allow_partial =
  let rec loop () =
    let line =
      match take_line transport.et_stdout with
      | Some line -> Some line
      | None -> if allow_partial then take_remaining transport.et_stdout else None
    in
    match line with
    | None -> None
    | Some line -> (
        match parse (trim_trailing_carriage_return line) with
        | Ok message -> Some message
        | Error error ->
            debug
              (Printf.sprintf
                 "Failed to parse remote MCP server message (%s): %s"
                 transport.et_program_name error);
            loop ())
  in
  loop ()
module Executor_transport = struct
  let receive_message ~take_message ~flush_stderr ~recv ~warn
      ~program_name ~closed ~set_closed ~handle_event ~recover =
    let rec loop () =
      match take_message (closed ()) with
      | Some message -> Some message
      | None ->
          if closed () then begin
            flush_stderr ();
            None
          end
          else begin
            (match recv () with
             | `Output chunk -> handle_event (`Output chunk)
             | `Exited seq -> handle_event (`Exited seq)
             | `Closed seq -> handle_event (`Closed seq); set_closed ()
             | `Failed message ->
                 warn
                   (Printf.sprintf
                      "Remote MCP server process failed (%s): %s"
                      program_name message);
                 set_closed ()
             | `Lagged skipped ->
                 warn
                   (Printf.sprintf
                      "Remote MCP server output stream lagged (%s): skipped %d events"
                      program_name skipped);
                 (match recover () with
                  | Ok () -> ()
                  | Error error ->
                      warn
                        (Printf.sprintf
                           "Failed to recover remote MCP server output stream (%s): %s"
                           program_name error);
                      set_closed ())
             | `Channel_closed -> set_closed ());
            loop ()
          end
    in
    loop ()
end
let recover_lagged_events ~read ~warn ~push_if_new transport =
  match read transport.et_last_seq with
  | Error err -> Error err
  | Ok (chunks, exited, closed, next_seq, failure) ->
      let rec go = function
        | [] -> Ok ()
        | (seq, stream, bytes) :: rest ->
            let expected = transport.et_last_seq + 1 in
            if seq > expected then
              Error (close_for_lost_output transport expected seq)
            else begin
              push_if_new seq stream bytes;
              if transport.et_closed then Ok () else go rest
            end
      in
      (match go chunks with
       | Error err -> Error err
       | Ok () ->
           if transport.et_closed then Ok ()
           else
             let terminal = (if exited then 1 else 0) + if closed then 1 else 0 in
             let next_output = next_seq - terminal in
             let expected = transport.et_last_seq + 1 in
             if next_output > expected then
               Error (close_for_lost_output transport expected next_output)
             else begin
               transport.et_last_seq <-
                 max transport.et_last_seq (next_seq - 1);
               (match failure with
                | Some message ->
                    warn
                      (Printf.sprintf
                         "Remote MCP server process failed (%s): %s"
                         transport.et_program_name message);
                    transport.et_closed <- true
                | None -> if closed then transport.et_closed <- true);
               Ok ()
             end)
(* http_client_adapter.rs *)
let cleanup_session ~resolve_token ~delete_session ~warn =
  match resolve_token () with
  | Error `Timeout ->
      warn "timed out waiting for MCP cleanup credentials";
      Error (`Message "timed out waiting for MCP cleanup credentials")
  | Ok auth -> (
      match delete_session auth with
      | Error `Timeout ->
          warn "failed to clean up cancelled MCP initialization session";
          Error
            (`Message
               "timed out deleting cancelled MCP initialization session")
      | Error err ->
          warn "failed to clean up cancelled MCP initialization session";
          Error (`Other err)
      | Ok () -> Ok ())
let sse_stream_from_body ~recv ~observe =
  match recv () with
  | Ok (Some bytes) -> (
      match observe bytes with
      | Error error -> Some (Error error)
      | Ok () -> Some (Ok bytes))
  | Ok None -> None
  | Error error -> Some (Error error)
let check_limit ~retained_bytes ~line_bytes ~set_failed maximum_bytes =
  if retained_bytes + line_bytes > maximum_bytes then begin
    set_failed ();
    Error (Printf.sprintf "MCP response body exceeds %d bytes" maximum_bytes)
  end
  else Ok ()

let helper_attempt ~run_helper =
  match run_helper () with
  | Some (Ok headers) -> Ok headers
  | Some (Error error) -> Error error
  | None -> Error "MCP HTTP headers helper task was unavailable"
(* retry only 401/403 without insufficient-scope; refreshed
   values must differ (excluding overridden Authorization). *)
let retry_request ~status ~insufficient_scope ~refresh ~explicit_authorization
    ~rejected ~apply =
  if
    not (status = 401 || status = 403)
    || (status = 403 && insufficient_scope)
  then None
  else
    match refresh () with
    | None -> None
    | Some refreshed ->
        let differs left right =
          List.exists
            (fun (name, value) ->
              (not explicit_authorization
               || String.lowercase_ascii name <> "authorization")
              && List.assoc_opt name right <> Some value)
            left
        in
        if (not (differs rejected refreshed))
           && not (differs refreshed rejected)
        then None
        else apply refreshed
(* local_stdio_transport discovery reply classification. *)
let handle_reply ~message ~outcome ~set_outcome ~probe_id ~set_probe_id
    ~initialize_id ~matches_id ~set_retry_at ~replace_message =
  match message with
  | None ->
      if !outcome = None then set_outcome `Retry_legacy;
      false
  | Some (`Other) -> false
  | Some ((`Response (id, modern, result_kind) | `Error (id, modern, result_kind)) as reply) ->
      let matches_probe =
        match !probe_id with
        | Some sent -> (match id with Some id -> matches_id sent id | None -> false)
        | None -> false
      in
      let legacy = initialize_id <> None in
      let idless = !probe_id <> None && id = None in
      if
        legacy && (matches_probe || idless)
        && result_kind = `Method_not_found
        && !outcome = None
      then set_outcome `Retry_legacy;
      if matches_probe || (idless && ((not legacy) || modern)) then begin
        set_probe_id None;
        if
          !outcome <> Some `Reply
          && (result_kind = `Empty_result || result_kind = `Call_tool_error)
        then begin
          replace_message ();
          set_outcome `Retry_legacy;
          legacy
        end
        else if legacy then
          if (not modern) && (match reply with `Error _ -> true | _ -> false)
          then true
          else begin
            set_outcome (`Late (!outcome = Some `Reply));
            false
          end
        else begin
          if modern then begin
            set_retry_at None;
            set_outcome `Reply
          end;
          false
        end
      end
      else if
        !probe_id <> None && id <> None
        && not
             (match (initialize_id, id) with
              | Some sent, Some id -> matches_id sent id
              | _ -> false)
      then true
      else if legacy && (match reply with `Response _ -> true | _ -> false)
      then begin
        set_probe_id None;
        set_retry_at None;
        set_outcome `Reply;
        false
      end
      else false
(* logging_client_handler.rs *)
module Logging_handler = struct
  let on_cancelled ~info request_id reason =
    info
      (Printf.sprintf "MCP server cancelled request (request_id: %s, reason: %s)"
         request_id reason)
  let on_resource_updated ~info uri =
    info (Printf.sprintf "MCP server resource updated (uri: %s)" uri)
  let on_resource_list_changed ~info () =
    info "MCP server resource list changed"
  let on_tool_list_changed ~info () = info "MCP server tool list changed"
  let on_prompt_list_changed ~info () =
    info "MCP server prompt list changed"
  let get_info client_info = client_info
  let on_logging_message ~log level logger data =
    let severity =
      match level with
      | `Emergency | `Alert | `Critical | `Error -> `Error
      | `Warning -> `Warn
      | `Notice | `Info -> `Info
      | `Debug -> `Debug
    in
    log severity
      (Printf.sprintf "MCP server log message (level: %s, logger: %s, data: %s)"
         (match level with
          | `Emergency -> "Emergency"
          | `Alert -> "Alert"
          | `Critical -> "Critical"
          | `Error -> "Error"
          | `Warning -> "Warning"
          | `Notice -> "Notice"
          | `Info -> "Info"
          | `Debug -> "Debug")
         (match logger with Some logger -> "Some \"" ^ logger ^ "\"" | None -> "None")
         data)
end
(* oauth.rs keyring load/save dispatch *)
let load_oauth_tokens_from_direct_keyring ~compute_key ~load
    ~deserialize ~refresh_expires ~service server_name url =
  match compute_key server_name url with
  | Error err -> Error err
  | Ok key -> (
      match load service key with
      | Ok (Some serialized) -> (
          match deserialize serialized with
          | Ok tokens -> Ok (Some (refresh_expires tokens))
          | Error _ ->
              Error "failed to deserialize OAuth tokens from keyring")
      | Ok None -> Ok None
      | Error err -> Error err)
let load_oauth_tokens_from_secrets_keyring ~read_snapshot
    ~compute_secret_name ~get_secret ~deserialize ~refresh_expires
    server_name url =
  match read_snapshot () with
  | Error _ ->
      Error "failed to load MCP OAuth tokens from encrypted storage"
  | Ok None -> Ok None
  | Ok (Some snapshot) -> (
      match compute_secret_name server_name url with
      | Error err -> Error err
      | Ok secret_name -> (
          match get_secret snapshot secret_name with
          | Error _ ->
              Error "failed to load MCP OAuth tokens from encrypted storage"
          | Ok None -> Ok None
          | Ok (Some serialized) -> (
              match deserialize serialized with
              | Ok tokens -> Ok (Some (refresh_expires tokens))
              | Error _ ->
                  Error
                    "failed to deserialize OAuth tokens from encrypted storage")))
let load_oauth_tokens_from_keyring ~backend ~direct ~acquire_read_lock
    ~secrets =
  match backend with
  | `Direct -> (
      match direct () with
      | Ok tokens -> Ok tokens
      | Error err -> Error (`Backend err))
  | `Secrets -> (
      match acquire_read_lock () with
      | Error err -> Error err
      | Ok guard -> secrets guard)
let save_oauth_tokens_to_direct_keyring ~serialize ~compute_key ~save
    ~service ~url server_name tokens =
  match serialize tokens with
  | Error _ -> Error "failed to serialize OAuth tokens"
  | Ok serialized -> (
      match compute_key server_name url with
      | Error err -> Error err
      | Ok key -> (
          match save service key serialized with
          | Ok () -> Ok ()
          | Error _ -> Error "failed to write OAuth tokens to keyring"))
let save_oauth_tokens_to_secrets_keyring_with_lock_held
    ~compute_secret_name ~set_secret ~url server_name serialized =
  match compute_secret_name server_name url with
  | Error err -> Error err
  | Ok secret_name -> (
      match set_secret secret_name serialized with
      | Ok () -> Ok ()
      | Error _ -> Error "failed to write OAuth tokens to encrypted storage")
let save_oauth_tokens_to_secrets_keyring ~serialize ~acquire_write_lock
    ~save_with_lock server_name tokens =
  match serialize tokens with
  | Error _ -> Error "failed to serialize OAuth tokens"
  | Ok serialized -> (
      match acquire_write_lock `Save with
      | Error err -> Error err
      | Ok _lock -> save_with_lock server_name tokens serialized)
let save_oauth_tokens_with_keyring ~backend ~direct ~secrets =
  match backend with `Direct -> direct () | `Secrets -> secrets ()

let save_oauth_tokens_with_keyring_and_cleanup_file ~save_keyring
    ~compute_key ~delete_file ~record ~warn server_name url =
  match save_keyring () with
  | Error err -> Error err
  | Ok () -> (
      match compute_key server_name url with
      | Error err -> Error err
      | Ok key ->
          let result = delete_file server_name url key in
          record result;
          if result = Error () || (match result with Error _ -> true | Ok _ -> false)
          then warn "failed to remove OAuth tokens from fallback storage";
          Ok ())
(* Store-lock failure never falls back to file. *)
let save_oauth_tokens_with_keyring_with_fallback_to_file
    ~save_and_cleanup ~record_save ~record_secure_error ~save_file =
  let result = save_and_cleanup () in
  record_save result;
  match result with
  | Ok () -> Ok ()
  | Error (`Store_lock_failure err) ->
      record_secure_error err;
      Error err
  | Error (`Other message) ->
      record_secure_error message;
      (match save_file () with
       | Ok () -> Ok ()
       | Error err ->
           Error
             (Printf.sprintf "failed to write OAuth tokens to keyring: %s (%s)"
                message err))
let delete_oauth_tokens_from_direct_keyring ~compute_key ~delete
    ~service server_name url =
  match compute_key server_name url with
  | Error err -> Error err
  | Ok key -> delete service key
let delete_oauth_tokens_from_secrets_keyring ~acquire_write_lock
    ~compute_secret_name ~delete_secret server_name url =
  match acquire_write_lock `Delete with
  | Error err -> Error err
  | Ok _lock -> (
      match compute_secret_name server_name url with
      | Error err -> Error err
      | Ok secret_name -> (
          match delete_secret secret_name with
          | Ok removed -> Ok removed
          | Error _ ->
              Error "failed to delete OAuth tokens from encrypted storage"))
let delete_oauth_tokens_from_keyring ~backend ~direct ~secrets =
  match backend with
  | `Direct -> direct ()
  | `Secrets -> (
      match direct () with
      | Error err -> Error err
      | Ok direct_removed -> (
          match secrets () with
          | Error err -> Error err
          | Ok secrets_removed -> Ok (direct_removed || secrets_removed)))
let delete_oauth_tokens_from_keyring_and_file ~store_mode ~compute_key
    ~delete_keyring ~delete_file ~warn server_name url =
  match compute_key server_name url with
  | Error err -> Error err
  | Ok key -> (
      let keyring_removed =
        match delete_keyring () with
        | Ok removed -> Ok removed
        | Error err ->
            warn "failed to delete OAuth tokens from keyring";
            (match store_mode with
             | `Auto | `Keyring ->
                 Error "failed to delete OAuth tokens from keyring"
             | `File -> Ok false)
            |> (fun result ->
                 match result with
                 | Ok removed -> Ok removed
                 | Error _ -> Error err)
      in
      match keyring_removed with
      | Error err -> Error err
      | Ok keyring_removed -> (
          match delete_file server_name url key with
          | Error err -> Error err
          | Ok file_removed -> Ok (keyring_removed || file_removed)))
let matches_legacy_key ~executor_owned ~entry_server_name
    ~entry_server_url server_name url =
  let starts prefix =
    String.length server_name >= String.length prefix
    && String.sub server_name 0 (String.length prefix) = prefix
  in
  (not (starts "executor:"))
  && (not (starts "local:"))
  && not executor_owned && entry_server_name = server_name
  && entry_server_url = url
let load_oauth_tokens_from_file_with_lock_held ~read_store ~compute_key
    ~matches_entry ~build_tokens server_name url =
  match read_store () with
  | Error err -> Error err
  | Ok None -> Ok None
  | Ok (Some store) -> (
      match compute_key server_name url with
      | Error err -> Error err
      | Ok key ->
          let rec go = function
            | [] -> Ok None
            | (stored_key, entry) :: rest ->
                if matches_entry stored_key key entry server_name url then
                  Ok (Some (stored_key, build_tokens entry))
                else go rest
          in
          go store)
let load_oauth_tokens_from_file ~acquire_read_lock ~load_with_lock =
  match acquire_read_lock () with
  | Error err -> Error err
  | Ok _lock -> (
      match load_with_lock () with
      | Ok (Some (_, tokens)) -> Ok (Some tokens)
      | Ok None -> Ok None
      | Error err -> Error err)
let save_oauth_tokens_to_file_with_lock_held ~compute_key ~read_store
    ~remove_credential ~write_store ~server_name ~url tokens =
  match compute_key server_name url with
  | Error err -> Error err
  | Ok key -> (
      match read_store () with
      | Error err -> Error err
      | Ok store ->
          let store = match store with Some store -> store | None -> [] in
          let executor_owned =
            String.length server_name >= 9
            && String.sub server_name 0 9 = "executor:"
          in
          if
            executor_owned
            && (match List.assoc_opt key store with
                | Some entry -> not entry
                | None -> false)
          then
            Error
              "executor OAuth credential key conflicts with a host-owned credential"
          else
            let store = remove_credential store server_name url key in
            write_store ((key, tokens) :: store))
let save_oauth_tokens_to_file ~acquire_write_lock ~save_with_lock =
  match acquire_write_lock `Save with
  | Error err -> Error err
  | Ok _lock -> save_with_lock ()
let delete_oauth_tokens_from_file ~acquire_write_lock ~read_store
    ~remove_credential ~write_store server_name url key =
  match acquire_write_lock `Delete with
  | Error err -> Error err
  | Ok _lock -> (
      match read_store () with
      | Error err -> Error err
      | Ok None -> Ok false
      | Ok (Some store) ->
          let executor_key =
            String.length key >= 9 && String.sub key 0 9 = "executor:"
            && not (String.contains key '|')
          in
          if
            executor_key
            && (match List.assoc_opt key store with
                | Some entry -> not entry
                | None -> false)
          then
            Error
              "executor OAuth credential key conflicts with a host-owned credential"
          else
            let store, removed =
              remove_credential store server_name url key
            in
            if removed then
              match write_store store with
              | Error err -> Error err
              | Ok () -> Ok removed
            else Ok removed)
let fallback_file_path ~find_codex_home ~fallback_filename =
  match find_codex_home () with
  | Error err -> Error err
  | Ok home -> Ok (home ^ "/" ^ fallback_filename)
let sha_256_prefix ~serialize ~sha256_hex value =
  match serialize value with
  | Error _ -> Error "failed to serialize MCP OAuth key payload"
  | Ok serialized ->
      let hex = sha256_hex serialized in
      Ok (String.sub hex 0 (min 16 (String.length hex)))
let oauth_http_client_error error = `Boxed error
(* Metadata fallback only for GET Stop-policy well-known
   oauth-authorization-server; 503 tries OIDC candidates
   in order; 200 must parse; 404/405/503 continue;
   408/425/429 and other 5xx return candidate; anything
   else returns original. *)
let execute_with_metadata_fallback ~is_get ~stop_policy ~issuer_path
    ~execute ~status_of ~parses_metadata =
  match (is_get, stop_policy, issuer_path) with
  | true, true, Some issuer_path -> (
      match execute `Original with
      | Error err -> Error err
      | Ok original ->
          if status_of original <> 503 then Ok original
          else
            let candidates =
              ("/.well-known/openid-configuration" ^ issuer_path)
              ::
              (if issuer_path = "" then []
               else [ issuer_path ^ "/.well-known/openid-configuration" ])
            in
            let rec go = function
              | [] -> Ok original
              | path :: rest -> (
                  match execute (`Candidate path) with
                  | Error err -> Error err
                  | Ok response -> (
                      match status_of response with
                      | 200 ->
                          if parses_metadata response then Ok response
                          else go rest
                      | 404 | 405 | 503 -> go rest
                      | 408 | 425 | 429 -> Ok response
                      | status when status >= 500 && status < 600 ->
                          Ok response
                      | _ -> Ok original))
            in
            go candidates)
  | _ -> execute `Original
let logon_id ~open_process_token ~get_token_information =
  match open_process_token () with
  | Error err -> Error err
  | Ok token -> get_token_information token
module OAuth_callback_error = struct
  let fmt error error_description =
    match (error, error_description) with
    | Some error, Some description ->
        Printf.sprintf "OAuth provider returned `%s`: %s" error description
    | Some error, None ->
        Printf.sprintf "OAuth provider returned `%s`" error
    | None, Some description -> "OAuth error: " ^ description
    | None, None -> "OAuth provider returned an error"
end
let perform_oauth_login_with_browser_output ~make_flow ~finish
    ~emit_browser_url =
  match make_flow true None with
  | Error err -> Error err
  | Ok flow -> finish flow emit_browser_url
let send_oauth_callback ~send result =
  match send result with
  | Ok () -> Ok ()
  | Error _ -> Error "OAuth callback receiver closed"
let explicit_callback_port ~url_port ~raw_port =
  match url_port with Some port -> Some port | None -> raw_port
module Mcp_request_hook_provider = struct
  let fmt () = "McpRequestHookProvider"
end
