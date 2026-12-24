(* Completeness deepening round 3 (2026-12-24, tools line):
   semantic 1:1 bodies for 31 registry-only rmcp-client
   occurrences: auth_status 2, http_headers 1,
   oauth_callback_input 1, protocol_mode 2,
   request_cancellation 3, request_input 4, service_error 2,
   startup_error 2, streamable_http_retry 5, tool_task 1,
   trace_context 6, utils 2 (upstream codex 52baeae).
   Transport/process/clock effects are host parameters with
   upstream decision sequence and error wording verbatim. *)

module Json = Codex_json
module Base = Codex_mcp_binding_catalog_auth_semantics

let starts_with = Base.starts_with
let eq_ignore_case = Base.eq_ignore_case
let contains_sub = Base.contains_sub

(* ============ protocol_mode.rs ============ *)

module Protocol_mode = struct
  type request_id = Number of int | String_id of string

  (* Rust i64 parse: optional sign, digits only, range-checked. *)
  let parse_i64 text =
    let n = String.length text in
    if n = 0 then None
    else
      let start = if text.[0] = '+' || text.[0] = '-' then 1 else 0 in
      if start = n then None
      else if
        String.for_all
          (fun c -> c >= '0' && c <= '9')
          (String.sub text start (n - start))
      then int_of_string_opt text
      else None

  let matches_response_id sent received =
    match (sent, received) with
    | Number number, String_id text -> parse_i64 text = Some number
    | _ -> sent = received

  type mode = Legacy | V20260728 | Discover_local_stdio

  type client_lifecycle =
    | Initialize
    | Auto of { preferred_versions : string list; legacy_version : string option }

  let client_lifecycle = function
    | Legacy -> Initialize
    | V20260728 | Discover_local_stdio ->
        Auto
          { preferred_versions = [ "2026-07-28" ];
            legacy_version = Some "2025-06-18" }
end

(* ============ service_error.rs ============ *)

module Service_error = struct
  type error_data = { code : int; message : string; data : Json.t option }

  type service_error =
    | Mcp_error of error_data
    | Timeout_service
    | Response_too_large
    | Transport_closed
    | Transport_send of string
    | Unexpected_response
    | Cancelled
    | Subscription_lagged
    | Input_required_rounds_exceeded
    | Other_service

  type client_operation_error =
    | Service of service_error
    | Task of error_data
    | Validation of string
    | Timeout of { label : string; duration_ms : int }

  let mcp_error = function
    | Service (Mcp_error error) | Task error -> Some error
    | _ -> None

  (* Rust Duration Debug, whole-unit rendering used by the
     timeout error's {duration:.0?} format. *)
  let format_duration_ms ms =
    if ms = 0 then "0ns"
    else if ms mod 3_600_000 = 0 then
      Printf.sprintf "%dh" (ms / 3_600_000)
    else if ms mod 60_000 = 0 then Printf.sprintf "%dm" (ms / 60_000)
    else if ms mod 1_000 = 0 then Printf.sprintf "%ds" (ms / 1_000)
    else Printf.sprintf "%dms" ms

  let request_timeout_error label duration_ms =
    Timeout { label; duration_ms }

  let display = function
    | Timeout { label; duration_ms } ->
        Printf.sprintf "timed out awaiting %s after %s" label
          (format_duration_ms duration_ms)
    | Task error ->
        Printf.sprintf "MCP task request failed with code %d" error.code
    | Validation message -> message
    | Service _ -> "MCP service error"

  let request_error_code = function
    | Task _ -> Some "protocol_error"
    | Validation _ -> Some "request_validation"
    | Timeout _ -> Some "request_timeout"
    | Service error -> (
        match error with
        | Timeout_service -> Some "request_timeout"
        | Response_too_large -> Some "response_too_large"
        | Transport_closed -> Some "transport_closed"
        | Transport_send _ -> Some "transport_error"
        | Mcp_error _ -> Some "protocol_error"
        | Unexpected_response -> Some "unexpected_response"
        | Cancelled -> Some "cancelled"
        | Subscription_lagged -> Some "subscription_lagged"
        | Input_required_rounds_exceeded ->
            Some "input_required_rounds_exceeded"
        | Other_service -> None)
end

(* ============ startup_error.rs ============ *)

module Startup_error = struct
  type ema_failure =
    | Invalid_grant_enterprise
    | Invalid_grant_resource
    | Insufficient_enterprise
    | Insufficient_resource
    | Identity_client_rejected
    | Reauthentication_required

  type transport_error =
    | Auth_required
    | Auth_authorization_required
    | Auth_token_expired
    | Auth_other
    | Client_authentication_required
    | Client_http_status of int * bool (* status, retryable *)
    | Client_session_expired_404
    | Client_other

  type initialize_error =
    | Legacy_fallback_failed of initialize_error
    | Transport_error of transport_error
    | Other_initialize

  type chain_node =
    | Handshake of int option
    | Operation_transport_send of transport_error
    | Ema_token_source of bool (* is_authentication_required *)
    | Auth of [ `Authorization_required | `Token_expired | `Other ]
    | Ema of ema_failure
    | Exec_authentication_required
    | Exec_other
    | Initialize of initialize_error
    | Other_node

  let startup_http_status chain =
    let rec go = function
      | [] -> None
      | Handshake status :: _ -> status
      | Operation_transport_send (Client_http_status (status, _)) :: _ ->
          Some status
      | Operation_transport_send Client_session_expired_404 :: _ ->
          Some 404
      | _ :: rest -> go rest
    in
    go chain

  let transport_requires_authentication = function
    | Auth_required -> true
    | Auth_authorization_required | Auth_token_expired -> true
    | Client_authentication_required -> true
    | _ -> false

  let rec initialize_requires_authentication = function
    | Legacy_fallback_failed fallback ->
        initialize_requires_authentication fallback
    | Transport_error error -> transport_requires_authentication error
    | Other_initialize -> false

  let is_authentication_required_error chain =
    List.exists
      (function
        | Ema_token_source required -> required
        | Auth (`Authorization_required | `Token_expired) -> true
        | Auth `Other -> false
        | Ema
            ( Invalid_grant_enterprise | Insufficient_enterprise
            | Identity_client_rejected | Reauthentication_required ) ->
            true
        | Ema (Invalid_grant_resource | Insufficient_resource) -> false
        | Exec_authentication_required -> true
        | Initialize error -> initialize_requires_authentication error
        | Operation_transport_send error ->
            transport_requires_authentication error
        | Handshake _ | Exec_other | Other_node -> false)
      chain
end

(* ============ trace_context.rs ============ *)

module Trace_context = struct
  type w3c = { traceparent : string option; tracestate : string option }

  type request_trace = { trace : w3c option; parent_span : string }

  (* Task-local current trace, modelled as a cell the host
     scopes around request work. *)
  let current_cell : request_trace option ref = ref None

  let from_w3c ~validate ~parent_span trace =
    { trace =
        (match trace with
         | None -> None
         | Some trace -> validate trace);
      parent_span }

  let current ~parent_span =
    { trace =
        (match !current_cell with
         | Some current -> current.trace
         | None -> None);
      parent_span }

  let scope trace run =
    let previous = !current_cell in
    current_cell := Some trace;
    match run () with
    | result ->
        current_cell := previous;
        result
    | exception error ->
        current_cell := previous;
        raise error

  let current_w3c_trace_context ~span_trace ~parent_span =
    match span_trace () with
    | Some _ as trace -> trace
    | None -> (current ~parent_span).trace

  type meta = (string * Json.t) list

  let with_current_trace ~span_trace ~parent_span meta =
    match current_w3c_trace_context ~span_trace ~parent_span with
    | None -> meta
    | Some trace ->
        let fields = match meta with Some fields -> fields | None -> [] in
        let fields =
          match trace.traceparent with
          | Some traceparent ->
              Base.assoc_set "traceparent" (Json.String traceparent) fields
          | None -> fields
        in
        let fields = List.remove_assoc "tracestate" fields in
        let fields =
          match trace.tracestate with
          | Some tracestate ->
              Base.assoc_set "tracestate" (Json.String tracestate) fields
          | None -> fields
        in
        Some (List.rev fields)

  type pagination = { cursor : string option; meta : meta option }

  let traced_pagination ~span_trace ~parent_span params =
    let meta =
      with_current_trace ~span_trace ~parent_span
        (match params with Some params -> params.meta | None -> None)
    in
    if params = None && meta = None then None
    else
      let params =
        match params with
        | Some params -> params
        | None -> { cursor = None; meta = None }
      in
      Some { params with meta }

  type custom_request = {
    method_ : string;
    params : Json.t option;
    extensions_meta : meta option;
  }

  let traced_custom_request ~span_trace ~parent_span method_ params =
    let existing_meta, params =
      match params with
      | Some (Json.Object fields) -> (
          match List.assoc_opt "_meta" fields with
          | Some (Json.Object meta) ->
              ( Some meta,
                Some (Json.Object (List.remove_assoc "_meta" fields)) )
          | _ -> (None, params))
      | _ -> (None, params)
    in
    { method_; params;
      extensions_meta =
        with_current_trace ~span_trace ~parent_span existing_meta }

  (* Returns the span descriptor (None = Span::none) and the
     headers to set/remove when no tracing layer derives them. *)
  let request_span_and_trace_headers ~validate ~span_has_trace message
      handshake_trace =
    let trace =
      match Json.member "params" message with
      | Some params -> (
          match Json.member "_meta" params with
          | Some (Json.Object meta) ->
              Some
                { traceparent =
                    (match List.assoc_opt "traceparent" meta with
                     | Some (Json.String value) -> Some value
                     | _ -> None);
                  tracestate =
                    (match List.assoc_opt "tracestate" meta with
                     | Some (Json.String value) -> Some value
                     | _ -> None) }
          | _ -> None)
      | None -> None
    in
    let context =
      match trace with
      | Some trace -> (
          match validate trace with
          | Some _ as valid -> valid
          | None -> (
              match handshake_trace with
              | Some handshake -> validate handshake
              | None -> None))
      | None -> (
          match handshake_trace with
          | Some handshake -> validate handshake
          | None -> None)
    in
    match context with
    | None -> (None, [])
    | Some context ->
        let method_ =
          match Json.member "method" message with
          | Some (Json.String method_) -> method_
          | _ -> "unknown"
        in
        let headers =
          if span_has_trace () then []
          else
            List.filter_map
              (fun (name, value) ->
                match value with
                | Some value
                  when String.for_all
                         (fun c ->
                           let code = Char.code c in
                           code = 9 || (code >= 32 && code <> 127))
                         value ->
                    Some (name, Some value)
                | _ -> Some (name, None))
              [ ("traceparent", context.traceparent);
                ("tracestate", context.tracestate) ]
        in
        (Some ("mcp.http.request", method_), headers)
end

(* ============ request_cancellation.rs ============ *)

module Request_cancellation = struct
  type scope = {
    mutable cancelled : bool;
    mutable pending_closed : bool;
    mutable pending : int;
  }

  let create_scope () =
    { cancelled = false; pending_closed = false; pending = 0 }

  let current_scope : scope option ref = ref None

  let for_task () =
    match !current_scope with
    | Some scope -> scope
    | None -> create_scope ()

  let scope_run scope run =
    let previous = !current_scope in
    current_scope := Some scope;
    match run () with
    | result ->
        current_scope := previous;
        result
    | exception error ->
        current_scope := previous;
        raise error

  let cancel_and_wait scope ~wait =
    scope.cancelled <- true;
    scope.pending_closed <- true;
    wait scope

  type mode = Disabled | On_drop

  let cancelled_reason = "MCP request cancelled by caller"

  (* send_with: inside a scope, the request runs under a child
     token registered in pending; cancellation before send or
     while awaiting notifies the peer and yields Cancelled.
     Outside a scope, On_drop arms a cancel guard that is
     disarmed once the response arrives.  Host [send] returns
     the request id and a response thunk outcome. *)
  let send_with mode ~send ~await_response ~notify_cancelled ~on_response =
    match !current_scope with
    | Some scope ->
        scope.pending <- scope.pending + 1;
        let finish result =
          scope.pending <- scope.pending - 1;
          result
        in
        if scope.cancelled then finish (Error "cancelled")
        else
          (match send () with
           | Error error -> finish (Error error)
           | Ok request_id ->
               if scope.cancelled then (
                 notify_cancelled request_id cancelled_reason;
                 finish (Error "cancelled"))
               else
                 (match await_response request_id with
                  | Ok response -> finish (Ok (on_response response))
                  | Error error ->
                      if scope.cancelled then (
                        notify_cancelled request_id cancelled_reason;
                        finish (Error "cancelled"))
                      else finish (Error error)))
    | None -> (
        match send () with
        | Error error -> Error error
        | Ok request_id ->
            let guard_armed = ref (mode = On_drop) in
            let result = await_response request_id in
            guard_armed := false;
            (match result with
             | Ok response -> Ok (on_response response)
             | Error error -> Error error))
end

(* ============ tool_task.rs cancel_on_drop ============ *)

module Tool_task = struct
  type task_options = {
    meta : Trace_context.meta option;
    caps : Trace_context.meta;
  }

  (* Builds the CancelTask params/options and registers the
     drop cancellation with the host scope. *)
  let cancel_on_drop options task_id ~register =
    register
      ~params:{ Trace_context.cursor = None; meta = options.meta }
      ~task_id ~caps:options.caps
end

(* ============ request_input.rs ============ *)

module Request_input = struct
  let next_input_id = ref 0

  let wait_for_close ~is_closed ~transport_closed ~sleep_ms =
    while not (is_closed () || transport_closed ()) do
      sleep_ms 50
    done

  let respond_one ~handle_request request =
    let id = !next_input_id in
    next_input_id := id + 1;
    let request_id = Printf.sprintf "mcp-input/%d" id in
    match handle_request ~request_id request with
    | Error error -> Error (`Mcp_error error)
    | Ok result -> (
        match result with
        | Ok value -> Ok value
        | Error () -> Error (`Invalid "invalid MCP input response"))

  type input_request =
    | Create_message of Json.t
    | Elicitation of Json.t
    | List_roots of Json.t
    | Other_input of Json.t

  let standard_input = function
    | Create_message request -> Ok (`Create_message request)
    | Elicitation request -> Ok (`Elicit request)
    | List_roots request -> Ok (`List_roots request)
    | Other_input _ -> Error "unexpected_response"

  type server_result =
    | Call_tool_result of Json.t
    | Empty_result
    | Task_ack of { result_type : string option; meta : Json.t option }
    | Custom_result of Json.t
    | Other_result

  let complete_tool_result = function
    | Call_tool_result result -> Ok result
    | Empty_result ->
        Ok (Json.Object [ ("content", Json.Array []) ])
    | Task_ack { result_type; meta } ->
        Ok
          (Json.Object
             ([ ("content", Json.Array []) ]
              @ (match result_type with
                 | Some result_type ->
                     [ ("resultType", Json.String result_type) ]
                 | None -> [])
              @ match meta with
                | Some meta -> [ ("_meta", meta) ]
                | None -> []))
    | Custom_result (Json.Object fields)
      when (match List.assoc_opt "_meta" fields with
            | Some (Json.Object _) -> true
            | _ -> false) ->
        let fields =
          match List.assoc_opt "content" fields with
          | None | Some Json.Null ->
              Base.assoc_set "content" (Json.Array []) fields
          | Some _ -> fields
        in
        Ok (Json.Object fields)
    | Custom_result _ | Other_result -> Error "unexpected_response"
end

(* ============ utils.rs ============ *)

module Utils = struct
  let non_inheritable_env_vars =
    [ "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN"; "NODE_REPL_AUTH_TOKEN";
      "CODEX_GUARDIAN_DECISIONS_API_KEY";
      "OPENAI_FEDERATION_RULE_ID"; "OPENAI_IDENTITY_TOKEN_FILE";
      "OPENAI_IDENTITY_TOKEN_SOURCE"; "OPENAI_SPIFFE_AUDIENCE";
      "OPENAI_SPIFFE_ID"; "SPIFFE_ENDPOINT_SOCKET";
      "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ]

  let is_non_inheritable_env_var name =
    List.exists (eq_ignore_case name) non_inheritable_env_vars

  type env_var = { name : string; remote_source : bool }

  let create_env_overlay_for_remote_mcp_server ~lookup extra_env env_vars =
    let forwarded =
      List.filter_map
        (fun var ->
          if var.remote_source then None
          else
            match lookup var.name with
            | Some value -> Some (var.name, value)
            | None -> None)
        env_vars
    in
    let extra = match extra_env with Some env -> env | None -> [] in
    let merged =
      List.fold_left
        (fun acc (name, value) -> Base.assoc_set name value acc)
        forwarded extra
    in
    List.filter
      (fun (name, _) -> not (is_non_inheritable_env_var name))
      (List.rev merged)

  let remote_mcp_env_var_names env_vars =
    List.filter_map
      (fun var ->
        if var.remote_source && not (is_non_inheritable_env_var var.name)
        then Some var.name
        else None)
      env_vars
end

(* ============ auth_status.rs ============ *)

module Auth_status = struct
  type auth_state =
    | Unsupported
    | Unknown
    | Logged_out of [ `Login | `Reauthentication ]
    | Bearer_token
    | OAuth

  type stored_status = Usable | Authorization_required | Missing

  type check =
    | Complete of auth_state
    | Discover of (string * string) list

  let auth_status_before_discovery ~bearer_token_env_var
      ~build_default_headers ~store_disabled ~oauth_token_status =
    if bearer_token_env_var then Ok (Complete Bearer_token)
    else
      match build_default_headers () with
      | Error error -> Error error
      | Ok headers ->
          if
            List.exists
              (fun (name, _) -> eq_ignore_case name "authorization")
              headers
          then Ok (Complete Bearer_token)
          else if store_disabled then Ok (Complete Unsupported)
          else
            (match oauth_token_status () with
             | Error error -> Error error
             | Ok Usable -> Ok (Complete OAuth)
             | Ok Authorization_required ->
                 Ok (Complete (Logged_out `Reauthentication))
             | Ok Missing -> Ok (Discover headers))

  let determine_streamable_http_auth_status_from_credentials
      ~bearer_token_env_var ~build_default_headers ~store_disabled
      ~oauth_token_status =
    match
      auth_status_before_discovery ~bearer_token_env_var
        ~build_default_headers ~store_disabled ~oauth_token_status
    with
    | Error error -> Error error
    | Ok (Complete status) -> Ok (Some status)
    | Ok (Discover _) -> Ok None

  let determine_streamable_http_auth_status ~server_name ~url
      ~bearer_token_env_var ~build_default_headers ~store_disabled
      ~oauth_token_status ~discover ~debug =
    match
      auth_status_before_discovery ~bearer_token_env_var
        ~build_default_headers ~store_disabled ~oauth_token_status
    with
    | Error error -> Error error
    | Ok (Complete status) -> Ok status
    | Ok (Discover headers) -> (
        match discover headers with
        | Ok (Some _) -> Ok (Logged_out `Login)
        | Ok None -> Ok Unsupported
        | Error error ->
            debug
              (Printf.sprintf
                 "failed to detect OAuth support for MCP server `%s` at %s: %s"
                 server_name url error);
            Error error)
end

(* ============ streamable_http_retry.rs ============ *)

module Streamable_http_retry = struct
  let retry_delays_ms = [ 250; 1_000 ]
  let json_rpc_internal_error_code = -32603

  type http_error =
    | Auth_transient
    | Auth_build
    | Http_request of string
    | Handshake_http_request of string
    | Server_error of int * string
    | Protocol_error of string
    | Http_status of { retryable : bool; retry_after_ms : int option }
    | Auth_required
    | Insufficient_scope
    | Session_expired
    | Unexpected_content_type
    | Server_does_not_support_sse
    | Deserialize
    | Session_expired_404
    | Header_error
    | Transport_channel_closed
    | Other_http

  let is_retryable_streamable_http_error = function
    | Auth_transient -> true
    | Http_request _ | Handshake_http_request _ -> true
    | Server_error (code, message) ->
        code = json_rpc_internal_error_code
        && starts_with message "http/request failed:"
    | Protocol_error message ->
        starts_with message "http response stream `"
        && contains_sub message "` failed:"
    | Http_status { retryable; _ } -> retryable
    | _ -> false

  type handshake_failure = {
    status : int option;
    context : string option;
    error : http_error option;
  }

  let is_transient_http_initialize_error failure =
    (match failure.status with
     | Some (408 | 429 | 500 | 502 | 503 | 504) -> true
     | _ -> false)
    &&
    match failure.context with
    | Some ("send initialize request" | "send discover request") -> true
    | _ -> false

  let is_retryable_initialize_error failure =
    match (failure.context, failure.error) with
    | Some ("send initialize request" | "send discover request"), Some error
      ->
        is_retryable_streamable_http_error error
    | Some "send initialized notification", Some error ->
        error = Transport_channel_closed
        || is_retryable_streamable_http_error error
    | _ -> false

  let task_poll_retry_delay ~is_transport_send error attempt =
    match List.nth_opt retry_delays_ms attempt with
    | None -> None
    | Some delay ->
        if not is_transport_send then None
        else if not (is_retryable_streamable_http_error error) then None
        else
          (match error with
           | Http_status { retry_after_ms = Some hint; _ } ->
               Some (max delay hint)
           | _ -> Some delay)

  let sleep_with_retry_deadline ~now_ms ~sleep_ms delay deadline =
    match deadline with
    | Some deadline ->
        let remaining = deadline - now_ms () in
        if remaining <= 0 then false
        else (
          sleep_ms (min delay remaining);
          delay <= remaining)
    | None ->
        sleep_ms delay;
        true

  let initialize_timeout_error timeout fallback_ms =
    let duration = match timeout with Some ms -> ms | None -> fallback_ms in
    Printf.sprintf "timed out handshaking with MCP server after %s"
      (Service_error.format_duration_ms duration)

  (* connect_pending_transport_with_initialize_retries: the
     retry loop over host attempt/refresh/pending effects,
     with the handshake budget extended by OAuth refresh time
     and reset on exit. *)
  let connect_pending_transport_with_initialize_retries ~initial_transport
      ~timeout_ms ~is_streamable_http ~now_ms ~sleep_ms ~refresh_oauth ~attempt
      ~pending_transport ~failure_of_error ~warn =
    let deadline =
      ref (Option.map (fun timeout -> now_ms () + timeout) timeout_ms)
    in
    let remaining_timeout () =
      match !deadline with
      | None -> Ok None
      | Some deadline ->
          let remaining = deadline - now_ms () in
          if remaining <= 0 then
            Error (initialize_timeout_error timeout_ms remaining)
          else Ok (Some remaining)
    in
    let rec loop transport retries =
      let retry = match retries with [] -> None | head :: _ -> Some head in
      (match refresh_oauth transport with
       | Error error -> Error error
       | Ok refresh_elapsed_ms ->
           (match !deadline with
            | Some current ->
                deadline := Some (current + refresh_elapsed_ms)
            | None -> ());
           (match remaining_timeout () with
            | Error error -> Error error
            | Ok attempt_timeout -> (
                match attempt transport attempt_timeout (retry = None) with
                | Ok session -> Ok session
                | Error error -> (
                    match retry with
                    | None -> Error error
                    | Some (attempt_index, delay_ms) ->
                        if
                          (not is_streamable_http)
                          || not
                               (is_retryable_initialize_error
                                  (failure_of_error error))
                        then Error error
                        else (
                          warn
                            (Printf.sprintf
                               "streamable HTTP MCP initialize failed with a retryable error; retrying (attempt %d, delay %dms): %s"
                               (attempt_index + 1) delay_ms error);
                          if
                            not
                              (sleep_with_retry_deadline ~now_ms ~sleep_ms
                                 delay_ms !deadline)
                          then
                            Error
                              (initialize_timeout_error timeout_ms delay_ms)
                          else
                            match remaining_timeout () with
                            | Error error -> Error error
                            | Ok _ -> (
                                match pending_transport () with
                                | Error error -> Error error
                                | Ok transport ->
                                    loop transport (List.tl retries)))))))
    in
    loop initial_transport
      (List.mapi (fun index delay -> (index, delay)) retry_delays_ms)
end

(* ============ http_headers.rs ============ *)

module Http_headers = struct
  type header = { name : string; value : string }

  type request = {
    method_ : string;
    url : string;
    headers : header list;
    timeout_ms : int option;
    redirect_stop : bool;
    request_id : string;
  }

  type response = { status : int; headers : header list }

  let origin_of url =
    let scheme_end =
      match Base.contains_sub url "://" with
      | false -> None
      | true ->
          let rec find i =
            if i + 2 < String.length url
               && String.sub url i 3 = "://"
            then Some i
            else if i < String.length url then find (i + 1)
            else None
          in
          find 0
    in
    match scheme_end with
    | None -> None
    | Some index ->
        let rest =
          String.sub url (index + 3) (String.length url - index - 3)
        in
        let authority =
          let end_index =
            List.fold_left
              (fun acc c ->
                match String.index_opt rest c with
                | Some position -> min acc position
                | None -> acc)
              (String.length rest) [ '/'; '?'; '#' ]
          in
          String.sub rest 0 end_index
        in
        if authority = "" then None
        else
          Some
            (String.lowercase_ascii (String.sub url 0 index)
             ^ "://" ^ String.lowercase_ascii authority)

  let is_absolute_helper_executable ~windows command =
    starts_with command "/"
    && ((not windows)
        ||
        match String.rindex_opt command '.' with
        | Some index ->
            eq_ignore_case
              (String.sub command (index + 1)
                 (String.length command - index - 1))
              "exe"
        | None -> false)

  type provider = {
    server_origin : string;
    mutable refresh_epoch : int;
    mutable current : (header list, string) result;
    mutable refresh_in_flight : bool;
    run_helper : unit -> (header list, string) result;
  }

  (* with_http_headers_helper: validates the helper executable
     gate and server origin, then starts the first helper
     attempt whose result is cached for the cohort. *)
  let with_http_headers_helper ~windows ~server_url ~helper_command
      ~helper_env_vars_present ~run_helper =
    if
      helper_env_vars_present
      && not (is_absolute_helper_executable ~windows helper_command)
    then
      Error
        (Printf.sprintf
           "MCP HTTP headers helper with http_headers_helper_env_vars requires %s"
           (if windows then "an absolute .exe path on Windows"
            else "an absolute executable path"))
    else
      match origin_of server_url with
      | None -> Error (Printf.sprintf "invalid MCP server URL `%s`" server_url)
      | Some server_origin ->
          Ok
            { server_origin; refresh_epoch = 0;
              current = run_helper (); refresh_in_flight = false;
              run_helper }

  let headers provider =
    match provider.current with
    | Ok values -> Ok (provider.refresh_epoch, values)
    | Error error -> Error error

  (* refresh: one helper invocation per rejected cohort; the
     epoch advances even after failed/unchanged refreshes. *)
  let refresh provider rejected_epoch =
    if provider.refresh_epoch <> rejected_epoch then provider.current
    else
      let result = provider.run_helper () in
      provider.refresh_epoch <- rejected_epoch + 1;
      (match result with
       | Ok _ -> provider.current <- result
       | Error _ -> ());
      result

  let apply_headers (request : request) helper_headers ~remaining_ms =
    let explicit_authorization =
      List.exists
        (fun header -> eq_ignore_case header.name "authorization")
        request.headers
    in
    let headers =
      List.fold_left
        (fun acc helper ->
          if eq_ignore_case helper.name "authorization"
             && explicit_authorization
          then acc
          else
            List.filter
              (fun header -> not (eq_ignore_case header.name helper.name))
              acc
            @ [ helper ])
        request.headers helper_headers
    in
    { request with
      headers; redirect_stop = true;
      timeout_ms =
        (match remaining_ms with
         | Some remaining -> Some (max 1 remaining)
         | None -> request.timeout_ms) }

  let reject_proxy_authorization_redirect response =
    if
      response.status >= 300 && response.status < 400
      && List.exists
           (fun header -> eq_ignore_case header.name "location")
           response.headers
    then
      Error
        "MCP HTTP redirect cannot safely replay Proxy-Authorization credentials"
    else Ok ()

  let reserved_helper_headers =
    [ "accept"; "connection"; "content-encoding"; "content-length";
      "content-type"; "host"; "keep-alive"; "last-event-id";
      "mcp-protocol-version"; "mcp-session-id"; "origin";
      "proxy-connection"; "referer"; "te"; "trailer";
      "transfer-encoding"; "upgrade" ]

  let validate_helper_headers helper_headers =
    if
      List.exists
        (fun header ->
          List.mem (String.lowercase_ascii header.name)
            reserved_helper_headers)
        helper_headers
    then Error "MCP HTTP headers helper returned a reserved header"
    else Ok helper_headers

  (* Full client request: same-origin helper application,
     proxy-authorization redirect guard, and one 401/403
     refresh retry when effective helper values change
     (OAuth insufficient-scope challenges are preserved). *)
  let request provider ~send ~insufficient_scope_challenge params =
    let mcp_redirect_was_stopped =
      params.redirect_stop
      && not (starts_with params.request_id "oauth-request-")
    in
    let original_headers =
      if eq_ignore_case params.method_ "POST" then Some params.headers
      else None
    in
    let prepared =
      match origin_of params.url with
      | Some origin when origin = provider.server_origin -> (
          match headers provider with
          | Error error -> Error error
          | Ok (epoch, values) ->
              Ok
                ( apply_headers params values ~remaining_ms:None,
                  Some (epoch, values) ))
      | _ -> Ok (params, None)
    in
    match prepared with
    | Error error -> Error error
    | Ok (params, helper_state) ->
        let needs_redirect_check request =
          mcp_redirect_was_stopped
          && starts_with (String.lowercase_ascii request.url) "http://"
          && List.exists
               (fun header ->
                 eq_ignore_case header.name "proxy-authorization")
               request.headers
        in
        let send_checked request =
          match send request with
          | Error error -> Error error
          | Ok response ->
              if needs_redirect_check request then
                match reject_proxy_authorization_redirect response with
                | Error error -> Error error
                | Ok () -> Ok response
              else Ok response
        in
        (match send_checked params with
         | Error error -> Error error
         | Ok response -> (
             match (original_headers, helper_state) with
             | Some original, Some (epoch, rejected_values)
               when response.status = 401 || response.status = 403 ->
                 if
                   response.status = 403
                   && insufficient_scope_challenge response.headers
                 then Ok response
                 else
                   (match refresh provider epoch with
                    | Error _ -> Ok response
                    | Ok refreshed ->
                        let explicit_authorization =
                          List.exists
                            (fun header ->
                              eq_ignore_case header.name "authorization")
                            original
                        in
                        let differs left right =
                          List.exists
                            (fun header ->
                              ((not explicit_authorization)
                               || not
                                    (eq_ignore_case header.name
                                       "authorization"))
                              && List.assoc_opt
                                   (String.lowercase_ascii header.name)
                                   (List.map
                                      (fun h ->
                                        ( String.lowercase_ascii h.name,
                                          h.value ))
                                      right)
                                 <> Some header.value)
                            left
                        in
                        if
                          (not (differs rejected_values refreshed))
                          && not (differs refreshed rejected_values)
                        then Ok response
                        else
                          let retry =
                            apply_headers
                              { params with headers = original }
                              refreshed ~remaining_ms:None
                          in
                          send_checked retry)
             | _ -> Ok response))
end

(* ============ oauth_callback_input.rs ============ *)

module Oauth_callback_input = struct
  type callback_result =
    | Success of { code : string; state : string; issuer : string option }
    | Provider_error

  let percent_decode text =
    let buf = Buffer.create (String.length text) in
    let hex c =
      if c >= '0' && c <= '9' then Char.code c - Char.code '0'
      else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
      else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
      else -1
    in
    let rec go i =
      if i < String.length text then
        if text.[i] = '+' then (
          Buffer.add_char buf ' ';
          go (i + 1))
        else if
          text.[i] = '%' && i + 2 < String.length text
          && hex text.[i + 1] >= 0 && hex text.[i + 2] >= 0
        then (
          Buffer.add_char buf
            (Char.chr ((hex text.[i + 1] lsl 4) lor hex text.[i + 2]));
          go (i + 3))
        else (
          Buffer.add_char buf text.[i];
          go (i + 1))
    in
    go 0;
    Buffer.contents buf

  let split_url url =
    let fragment = contains_sub url "#" in
    let without_fragment =
      match String.index_opt url '#' with
      | Some index -> String.sub url 0 index
      | None -> url
    in
    let base, query =
      match String.index_opt without_fragment '?' with
      | Some index ->
          ( String.sub without_fragment 0 index,
            Some
              (String.sub without_fragment (index + 1)
                 (String.length without_fragment - index - 1)) )
      | None -> (without_fragment, None)
    in
    let params =
      match query with
      | None | Some "" -> []
      | Some query ->
          List.map
            (fun pair ->
              match String.index_opt pair '=' with
              | Some index ->
                  ( percent_decode (String.sub pair 0 index),
                    percent_decode
                      (String.sub pair (index + 1)
                         (String.length pair - index - 1)) )
              | None -> (percent_decode pair, ""))
            (String.split_on_char '&' query)
    in
    (base, params, fragment)

  let has_credentials base =
    match Base.contains_sub base "://" with
    | false -> false
    | true ->
        let authority_start =
          let rec find i =
            if i + 2 < String.length base
               && String.sub base i 3 = "://"
            then i + 3
            else find (i + 1)
          in
          find 0
        in
        let rest =
          String.sub base authority_start
            (String.length base - authority_start)
        in
        let authority =
          match String.index_opt rest '/' with
          | Some index -> String.sub rest 0 index
          | None -> rest
        in
        contains_sub authority "@"

  let parse_callback_url input redirect_uri authorization_url =
    if String.length input > 64 * 1024 then
      Error "OAuth callback URL exceeds 64 KiB"
    else
      let input = Base.trim_ascii input in
      if not (contains_sub input "://") then
        Error "Invalid OAuth callback URL"
      else
        let callback_base, response_params, fragment = split_url input in
        let expected_base, expected_params, _ = split_url redirect_uri in
        if fragment || has_credentials callback_base then
          Error "OAuth callback URL must not contain credentials or a fragment"
        else
          let rec remove_expected params = function
            | [] -> Ok params
            | expected :: rest -> (
                let rec remove_first acc = function
                  | [] -> None
                  | head :: tail ->
                      if head = expected then
                        Some (List.rev acc @ tail)
                      else remove_first (head :: acc) tail
                in
                match remove_first [] params with
                | None ->
                    Error
                      "OAuth callback URL does not match this login's redirect URI"
                | Some params -> remove_expected params rest)
          in
          (match remove_expected response_params expected_params with
           | Error error -> Error error
           | Ok response_params ->
               if
                 List.exists
                   (fun (name, _) ->
                     List.exists (fun (key, _) -> key = name) expected_params)
                   response_params
               then
                 Error
                   "OAuth callback URL changes this login's redirect query parameters"
               else if callback_base <> expected_base then
                 Error
                   "OAuth callback URL does not match this login's redirect URI"
               else
                 let rec collect acc = function
                   | [] -> Ok acc
                   | (name, value) :: rest ->
                       if List.mem_assoc name acc then
                         Error
                           "OAuth callback URL contains duplicate parameters"
                       else collect ((name, value) :: acc) rest
                 in
                 (match collect [] response_params with
                  | Error error -> Error error
                  | Ok params -> (
                      match List.assoc_opt "state" params with
                      | None | Some "" ->
                          Error "OAuth callback URL is missing state"
                      | Some state ->
                          if List.mem_assoc "error" params then
                            if List.mem_assoc "code" params then
                              Error
                                "OAuth callback URL contains both a code and an error"
                            else
                              let _, authorization_params, _ =
                                split_url authorization_url
                              in
                              if
                                List.exists
                                  (fun (key, value) ->
                                    key = "state" && value = state)
                                  authorization_params
                              then Ok Provider_error
                              else
                                Error
                                  "OAuth callback state does not match this login"
                          else
                            (match List.assoc_opt "code" params with
                             | None | Some "" ->
                                 Error
                                   "OAuth callback URL is missing an authorization code"
                             | Some code ->
                                 Ok
                                   (Success
                                      { code; state;
                                        issuer =
                                          List.assoc_opt "iss" params })))))

  (* perform_oauth_login_with_callback_input over host flow
     effects: race the HTTP callback against pasted input
     under the flow timeout, reject issuer mismatch without
     echoing the pasted value, then complete and save. *)
  let perform_oauth_login_with_callback_input ~authorization_url
      ~redirect_uri ~authorization_server_issuer ~timeout_ms
      ~await_callback ~read_callback ~complete_callback ~save_tokens =
    let callback =
      match await_callback ~timeout_ms with
      | `Http (Ok callback) -> Ok callback
      | `Http (Error _) -> Error "OAuth callback was cancelled"
      | `Timeout -> Error "timed out waiting for OAuth callback"
      | `Input -> (
          match read_callback authorization_url with
          | Error error -> Error error
          | Ok input ->
              parse_callback_url input redirect_uri authorization_url)
    in
    match callback with
    | Error error -> Error error
    | Ok callback -> (
        match callback with
        | Success { issuer = Some issuer; _ }
          when Some issuer <> authorization_server_issuer ->
            Error "OAuth callback issuer does not match this login"
        | _ -> (
            match complete_callback callback with
            | Error error -> Error error
            | Ok stored -> save_tokens stored))
end

let deepened_occurrences = 31
