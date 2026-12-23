(* OCCX-014 error mapping.
   Upstream: codex-api/src/error.rs (ApiError, display wording,
   parse_terminal_provider_error), codex-api/src/sse/
   responses_error.rs (parse_error_event, parse_failed_response,
   retry-delay parsing). *)

module J = Codex_json
module U = Codex_encoding_utilities

type spend_limit_scope = Api_key_scope | Project_scope | Organization_scope

type audio_input_error_kind =
  | Recording
  | Recording_too_long
  | Combined_too_large
  | Unknown_size_limit

type t =
  | Transport of string
  | Api of { status : int; message : string }
  | Stream of string
  | Websocket_message_too_large
  | Content_filter
  | Response_incomplete of {
      reason : string;
      response_id : string option;
    }
  | Context_window_exceeded
  | Quota_exceeded
  | Spend_limit_exceeded of spend_limit_scope
  | Usage_not_included
  | Session_budget_exceeded
  | Retryable of { message : string; retry_after_seconds : float option }
  | Rate_limit_exceeded of {
      message : string;
      retry_after_seconds : float option;
    }
  | Rate_limit of string
  | Invalid_request of { message : string }
  | Access_program_not_enabled of { message : string }
  | Strong_session_required of { message : string }
  | Invalid_audio_input of { message : string; kind : audio_input_error_kind }
  | Model_not_found of { message : string; status : int option }
  | Invalid_prompt of { message : string }
  | Inference_hook_denied of { message : string }
  | Content_policy_violation of { message : string; status : int option }
  | Cyber_policy of { message : string }
  | Bio_policy of { message : string }
  | Misalignment_policy_violation of { message : string }
  | Flex_unavailable
  | Policy_capacity_unavailable of { retry_after_seconds : float option }
  | Server_overloaded of { retry_after_seconds : float option }
  (* CodexErr::RefreshTokenFailed / Fatal (protocol/src/error.rs),
     surfaced by the 401 recovery path in core/src/client.rs
     handle_unauthorized. Display is the carried message. *)
  | Refresh_token_failed of string
  | Fatal of string

(* Display wording verbatim from the #[error(...)] attributes. *)
let to_string = function
  | Transport msg -> msg
  | Api { status; message } -> Printf.sprintf "api error %d: %s" status message
  | Stream msg -> "stream error: " ^ msg
  | Websocket_message_too_large ->
      "websocket request exceeds the peer's message size limit"
  | Content_filter ->
      "stream error: Incomplete response returned, reason: content_filter"
  | Response_incomplete { reason; _ } ->
      Printf.sprintf "incomplete response returned, reason: %s" reason
  | Context_window_exceeded -> "context window exceeded"
  | Quota_exceeded -> "quota exceeded"
  | Spend_limit_exceeded _ -> "spend limit exceeded"
  | Usage_not_included -> "usage not included"
  | Session_budget_exceeded -> "session budget exceeded"
  | Retryable { message; _ } -> "retryable error: " ^ message
  | Rate_limit_exceeded { message; _ } -> "rate limit exceeded: " ^ message
  | Rate_limit msg -> "rate limit: " ^ msg
  | Invalid_request { message } -> "invalid request: " ^ message
  | Access_program_not_enabled { message } -> message
  | Strong_session_required { message } -> message
  | Invalid_audio_input { message; _ } -> message
  | Model_not_found { message; _ } -> message
  | Invalid_prompt { message } -> "invalid prompt: " ^ message
  | Inference_hook_denied { message } -> message
  | Content_policy_violation { message; _ } -> message
  | Cyber_policy { message } -> "cyber policy: " ^ message
  | Bio_policy { message } -> "bio policy: " ^ message
  | Misalignment_policy_violation { message } ->
      "misalignment policy violation: " ^ message
  | Flex_unavailable -> "Flex capacity unavailable."
  | Policy_capacity_unavailable _ -> "policy-restricted capacity unavailable"
  | Server_overloaded _ -> "server overloaded"
  | Refresh_token_failed msg -> msg
  | Fatal msg -> msg

let strong_session_required_code = "daybreak_red_strong_session_required"

let strong_session_guidance =
  "Sign in again with a passkey or SSO, then reconnect the app and retry."

let audio_input_error_kind code message =
  if code <> "audio_too_large" then Recording
  else
    let message = U.trim (Option.value message ~default:"") in
    match message with
    | "The combined audio input is too large." -> Combined_too_large
    | "The audio input is too long." -> Recording_too_long
    | "The audio input is too large." -> Recording
    | _ ->
        if
          U.starts_with ~prefix:"Audio duration " message
          && U.ends_with ~suffix:"." message
        then Recording_too_long
        else if
          U.starts_with ~prefix:"Audio must be less than " message
          && U.ends_with ~suffix:" MB in size." message
        then Recording
        else Unknown_size_limit

(* parse_terminal_provider_error (error.rs). [status] is None for
   stream events, Some for HTTP errors. *)
let parse_terminal_provider_error error status =
  match error with
  | None -> None
  | Some error -> (
      match J.get_string "code" error with
      | None -> None
      | Some code ->
          let message =
            match J.get_string "message" error with
            | Some m when U.trim m <> "" -> Some m
            | _ -> None
          in
          let msg_or default = Option.value message ~default in
          match (code, status) with
          | ("insufficient_quota" | "credit_balance_exhausted"), None ->
              Some Quota_exceeded
          | "usage_not_included", None -> Some Usage_not_included
          | "invalid_prompt", None ->
              Some
                (Invalid_prompt
                   {
                     message =
                       Option.value (J.get_string "message" error)
                         ~default:"Invalid request.";
                   })
          | "misalignment_policy_violation", None ->
              Some
                (Misalignment_policy_violation
                   {
                     message =
                       msg_or
                         "This request was blocked due to a misalignment \
                          policy violation.";
                   })
          | "api_key_spend_limit_exceeded", (None | Some 429) ->
              Some (Spend_limit_exceeded Api_key_scope)
          | "project_spend_limit_exceeded", (None | Some 429) ->
              Some (Spend_limit_exceeded Project_scope)
          | "organization_spend_limit_exceeded", (None | Some 429) ->
              Some (Spend_limit_exceeded Organization_scope)
          | "inference_hook_denied", (None | Some 403) ->
              Some
                (Inference_hook_denied
                   {
                     message =
                       msg_or
                         "Your workspace inference hook blocked this \
                          request.";
                   })
          | "context_length_exceeded", (None | Some 400) ->
              Some Context_window_exceeded
          | ("invalid_access_program" | "unsupported_access_program"), None ->
              Some
                (Invalid_request
                   {
                     message =
                       msg_or
                         "The requested access program cannot be used \
                          with this model.";
                   })
          | "content_policy_violation", (None | Some 400) ->
              Some
                (Content_policy_violation
                   {
                     message =
                       msg_or "The input was rejected by the content policy.";
                     status;
                   })
          | "cyber_policy", (None | Some 400) ->
              Some
                (Cyber_policy
                   {
                     message =
                       msg_or
                         "This request has been flagged for possible \
                          cybersecurity risk.";
                   })
          | "bio_policy", None ->
              Some
                (Bio_policy
                   {
                     message =
                       msg_or
                         "This content was flagged for possible biological \
                          risk.";
                   })
          | code', None when code' = strong_session_required_code ->
              Some
                (Strong_session_required
                   { message = msg_or strong_session_guidance })
          | "access_program_not_enabled", None ->
              Some
                (Access_program_not_enabled
                   {
                     message =
                       msg_or "The requested access program is not enabled.";
                   })
          | "budget_reached", (None | Some 400) ->
              Some Session_budget_exceeded
          | ( ( "audio_too_large" | "audio_too_short" | "invalid_audio"
              | "invalid_audio_data" | "invalid_audio_format"
              | "missing_audio_sample_rate" ),
              (None | Some 400) ) ->
              Some
                (Invalid_audio_input
                   {
                     kind = audio_input_error_kind code message;
                     message = msg_or "Invalid audio input.";
                   })
          | "flex_unavailable", (None | Some 429) -> Some Flex_unavailable
          | "model_not_found", (None | Some (400 | 403 | 404)) ->
              Some
                (Model_not_found { message = msg_or code; status })
          | _ -> None)

(* try_parse_retry_delay (responses_error.rs): regex
   (?i)try again in\s*(\d+(?:\.\d+)?)\s*(s|ms|seconds?) *)
let try_parse_retry_delay message =
  let lower = String.lowercase_ascii message in
  let needle = "try again in" in
  let n = String.length lower and m = String.length needle in
  let rec find i =
    if i + m > n then None
    else if String.sub lower i m = needle then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some start ->
      let i = ref start in
      while !i < n && (lower.[!i] = ' ' || lower.[!i] = '\t') do
        incr i
      done;
      let num_start = !i in
      while
        !i < n
        && ((lower.[!i] >= '0' && lower.[!i] <= '9') || lower.[!i] = '.')
      do
        incr i
      done;
      if !i = num_start then None
      else
        match float_of_string_opt (String.sub lower num_start (!i - num_start)) with
        | None -> None
        | Some value ->
            while !i < n && (lower.[!i] = ' ' || lower.[!i] = '\t') do
              incr i
            done;
            let rest = String.sub lower !i (n - !i) in
            if U.starts_with ~prefix:"ms" rest then Some (value /. 1000.0)
            else if
              U.starts_with ~prefix:"second" rest
              || U.starts_with ~prefix:"s" rest
            then Some value
            else None

(* parse_error_event (responses_error.rs): recognized statusless
   error events; unknown notifications are not failures. *)
let parse_error_event error =
  match parse_terminal_provider_error error None with
  | Some _ as e -> e
  | None -> (
      match error with
      | None -> None
      | Some error -> (
          match J.get_string "code" error with
          | Some "policy_capacity_unavailable" ->
              Some (Policy_capacity_unavailable { retry_after_seconds = None })
          | Some "server_is_overloaded" ->
              Some (Server_overloaded { retry_after_seconds = None })
          | _ -> None))

(* parse_failed_response (responses_error.rs) *)
let parse_failed_response response =
  let error =
    match response with
    | Some r -> J.get "error" r
    | None -> None
  in
  match parse_terminal_provider_error error None with
  | Some e -> e
  | None -> (
      match error with
      | None -> Stream "response.failed event received"
      | Some error -> (
          (* malformed error object (code/message not strings) also
             lands on the generic stream error upstream *)
          let code = J.get_string "code" error in
          let message = J.get_string "message" error in
          let malformed =
            (match J.get "code" error with
            | Some (J.Str _) | Some J.Null | None -> false
            | Some _ -> true)
            ||
            match J.get "message" error with
            | Some (J.Str _) | Some J.Null | None -> false
            | Some _ -> true
          in
          if malformed then Stream "response.failed event received"
          else
            match code with
            | Some "policy_capacity_unavailable" ->
                Policy_capacity_unavailable { retry_after_seconds = None }
            | Some "server_is_overloaded" ->
                Server_overloaded { retry_after_seconds = None }
            | Some ("rate_limit_exceeded" | "slow_down") ->
                Rate_limit_exceeded
                  {
                    message = Option.value message ~default:"";
                    retry_after_seconds =
                      Option.bind message try_parse_retry_delay;
                  }
            | _ ->
                Retryable
                  {
                    message = Option.value message ~default:"";
                    retry_after_seconds = None;
                  }))

(* ---------- api_bridge.rs: map_api_error ---------- *)

(* CodexErr classification surface (protocol/src/error.rs
   CodexErrorDetails) the bridge produces. Retry-After advice is
   preserved across the mapping for Retryable/RateLimitExceeded/
   ServerOverloaded/PolicyCapacityUnavailable and HTTP
   transport errors, without making hard failures retryable. *)
type codex_err =
  | Err_context_window_exceeded
  | Err_spend_limit_exceeded of spend_limit_scope
  | Err_gateway_spend_limit_exceeded of string
  | Err_quota_exceeded
  | Err_usage_not_included
  | Err_session_budget_exceeded
  | Err_stream of string
  | Err_websocket_message_too_large
  | Err_content_filter
  | Err_response_incomplete of { reason : string }
  | Err_server_overloaded
  | Err_policy_capacity_unavailable
  | Err_flex_unavailable
  | Err_rate_limit_exceeded of string
  | Err_unexpected_status of {
      status : int;
      body : string;
      user_message : string option;
    }
  | Err_workspace_access_denied of { status : int; body : string }
  | Err_invalid_request of string
  | Err_invalid_image_request
  | Err_access_program_not_enabled of string
  | Err_strong_session_required of string
  | Err_invalid_audio_input of {
      message : string;
      kind : audio_input_error_kind;
    }
  | Err_model_not_found of { message : string; status : int option }
  | Err_invalid_prompt of string
  | Err_inference_hook_denied of string
  | Err_content_policy_violation of {
      message : string;
      status : int option;
    }
  | Err_cyber_policy of string
  | Err_bio_policy of string
  | Err_misalignment_policy_violation of string
  | Err_internal_server_error
  | Err_usage_limit_reached of {
      plan_type : string option;
      resets_at : int64 option;
      limit_window_minutes : int option;
    }
  | Err_retry_limit of { status : int; request_id : string option }
  | Err_request_timeout
  | Err_fatal of string
  | Err_connection_failed of string

type subreason =
  | Unsupported_value
  | Route_rate_limit_exceeded
  | Request_authorization_denied
  | Model_not_in_accessible_catalog

let cloudflare_blocked_message =
  "Access blocked by Cloudflare. This usually happens when connecting \
   from a restricted region"

let api_error_user_message ~status ~body =
  if
    status = 403
    && U.contains_substring body "Cloudflare"
    && U.contains_substring body "blocked"
  then
    Some
      (Printf.sprintf "%s (status %s)" cloudflare_blocked_message
         (U.http_status_display status))
  else None

let retry_after_of = function
  | Retryable { retry_after_seconds; _ }
  | Rate_limit_exceeded { retry_after_seconds; _ }
  | Server_overloaded { retry_after_seconds }
  | Policy_capacity_unavailable { retry_after_seconds } ->
      retry_after_seconds
  | _ -> None

let map_api_error_details = function
  | Context_window_exceeded -> Err_context_window_exceeded
  | Spend_limit_exceeded scope -> Err_spend_limit_exceeded scope
  | Quota_exceeded -> Err_quota_exceeded
  | Usage_not_included -> Err_usage_not_included
  | Session_budget_exceeded -> Err_session_budget_exceeded
  | Retryable { message; _ } -> Err_stream message
  | Rate_limit_exceeded { message; _ } -> Err_rate_limit_exceeded message
  | Stream msg -> Err_stream msg
  | Websocket_message_too_large -> Err_websocket_message_too_large
  | Content_filter -> Err_content_filter
  | Response_incomplete { reason; _ } -> Err_response_incomplete { reason }
  | Server_overloaded _ -> Err_server_overloaded
  | Policy_capacity_unavailable _ -> Err_policy_capacity_unavailable
  | Flex_unavailable -> Err_flex_unavailable
  | Api { status; message } ->
      Err_unexpected_status
        {
          status;
          body = message;
          user_message = api_error_user_message ~status ~body:message;
        }
  | Invalid_request { message } -> Err_invalid_request message
  | Access_program_not_enabled { message } ->
      Err_access_program_not_enabled message
  | Strong_session_required { message } -> Err_strong_session_required message
  | Invalid_audio_input { message; kind } ->
      Err_invalid_audio_input { message; kind }
  | Model_not_found { message; status } ->
      Err_model_not_found { message; status }
  | Invalid_prompt { message } -> Err_invalid_prompt message
  | Inference_hook_denied { message } -> Err_inference_hook_denied message
  | Content_policy_violation { message; status } ->
      Err_content_policy_violation { message; status }
  | Cyber_policy { message } -> Err_cyber_policy message
  | Bio_policy { message } -> Err_bio_policy message
  | Misalignment_policy_violation { message } ->
      Err_misalignment_policy_violation message
  | Rate_limit msg -> Err_stream msg
  | Transport msg -> Err_stream msg
  | Refresh_token_failed msg -> Err_fatal msg
  | Fatal msg -> Err_fatal msg

let map_api_error err = (map_api_error_details err, retry_after_of err)

(* TransportError::Http arm: terminal provider errors win first,
   then 503 capacity codes, 400/403 misalignment, 400
   bio/invalid-prompt/image/invalid-request, 500, the 429
   usage/spend/quota ladder, and finally UnexpectedStatus with
   the 403 workspace/strong-session/access-program/
   request-authorization special cases. [headers] are the
   response headers (request-id/cf-ray/x-error-json lookups). *)
let extract_x_error_json_code headers =
  let encoded =
    List.find_map
      (fun (k, v) ->
        if String.lowercase_ascii k = "x-error-json" then Some v else None)
      headers
  in
  match encoded with
  | None -> None
  | Some encoded -> (
      match U.base64url_decode encoded with
      | Error _ -> None
      | Ok decoded -> (
          match J.of_string decoded with
          | Ok json ->
              Option.bind (J.get "error" json) (J.get_string "code")
          | Error _ -> None))

let header_value headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name && v <> "" then Some v else None)
    headers

let rec map_transport_http ~status ~headers ~body =
  let parsed_body =
    match J.of_string body with Ok json -> Some json | Error _ -> None
  in
  let provider_error =
    Option.bind parsed_body (fun b -> J.get "error" b)
  in
  let error_code =
    Option.bind provider_error (J.get_string "code")
  in
  let error_message =
    Option.bind provider_error (fun e ->
        match J.get_string "message" e with
        | Some m when U.trim m <> "" -> Some m
        | _ -> None)
  in
  let terminal =
    Option.bind parsed_body (fun b ->
        parse_terminal_provider_error (J.get "error" b) (Some status))
  in
  match terminal with
  | Some err -> (map_api_error_details err, None)
  | None ->
      if status = 503 then
        match error_code with
        | Some "policy_capacity_unavailable" ->
            (Err_policy_capacity_unavailable, None)
        | Some "server_is_overloaded" -> (Err_server_overloaded, None)
        | Some "slow_down" ->
            ( Err_rate_limit_exceeded
                (Option.value error_message ~default:""),
              None )
        | _ -> map_transport_http_fallback ~status ~headers ~body
          ~parsed_body ~provider_error ~error_code ~error_message
      else
        map_transport_http_fallback ~status ~headers ~body ~parsed_body
          ~provider_error ~error_code ~error_message

and map_transport_http_fallback ~status ~headers ~body ~parsed_body
    ~provider_error ~error_code ~error_message =
  if
    (status = 400 || status = 403)
    && error_code = Some "misalignment_policy_violation"
  then
    ( Err_misalignment_policy_violation
        (Option.value error_message
           ~default:
             "This request was blocked due to a misalignment policy \
              violation."),
      None )
  else if status = 400 then
    match error_code with
    | Some "bio_policy" ->
        ( Err_bio_policy
            (Option.value error_message
               ~default:
                 "This content was flagged for possible biological risk."),
          None )
    | Some "invalid_prompt" ->
        ( Err_invalid_prompt
            (Option.value error_message ~default:"Invalid request."),
          None )
    | _ ->
        if
          U.contains_substring body
            "The image data you provided does not represent a valid image"
        then (Err_invalid_image_request, None)
        else
          let subreason =
            match provider_error with
            | Some e
              when J.get_string "type" e = Some "invalid_request_error"
                   && J.get_string "code" e = Some "unsupported_value" ->
                Some Unsupported_value
            | _ -> None
          in
          (Err_invalid_request body, subreason)
  else if status = 500 then (Err_internal_server_error, None)
  else if status = 429 then
    let error_type =
      Option.bind provider_error (J.get_string "type")
    in
    if error_type = Some "usage_limit_reached" then
      if error_code = Some "spend_limit_reached" then
        ( Err_gateway_spend_limit_exceeded
            (Option.value error_message
               ~default:
                 "You've reached your spend limit. Contact your \
                  administrator for more access."),
          None )
      else
        let usage = Option.value provider_error ~default:J.null in
        ( Err_usage_limit_reached
            {
              plan_type = J.get_string "plan_type" usage;
              resets_at = J.get_int64 "resets_at" usage;
              limit_window_minutes =
                (match J.get_int "limit_window_minutes" usage with
                 | Some m when m >= 0 && m <= 65535 -> Some m
                 | _ -> None);
            },
          None )
    else if error_type = Some "usage_not_included" then
      (Err_usage_not_included, None)
    else if
      error_type = Some "insufficient_quota"
      || List.mem error_code
           [
             Some "insufficient_quota";
             Some "credit_balance_exhausted";
             Some "organization_usage_limit_exceeded";
           ]
    then (Err_quota_exceeded, None)
    else
      let subreason =
        if error_code = Some "route_rate_limit_exceeded" then
          Some Route_rate_limit_exceeded
        else None
      in
      let request_id =
        match header_value headers "x-request-id" with
        | Some _ as id -> id
        | None -> header_value headers "cf-ray"
      in
      (Err_retry_limit { status; request_id }, subreason)
  else
    let body_code =
      Option.bind parsed_body (fun b ->
          let pointer path =
            match String.split_on_char '/' path with
            | [ ""; a; c ] ->
                Option.bind (J.get a b) (J.get_string c)
            | _ -> None
          in
          match pointer "/detail/code" with
          | Some _ as code -> code
          | None -> pointer "/error/code")
    in
    let identity_error_code = extract_x_error_json_code headers in
    let code =
      match body_code with Some _ -> body_code | None -> identity_error_code
    in
    match (status, code) with
    | 403, Some ("invalid_workspace_selected" | "codex_workspace_access_denied")
      ->
        (Err_workspace_access_denied { status; body }, None)
    | 403, Some code when code = strong_session_required_code ->
        ( Err_strong_session_required
            (Option.value error_message ~default:strong_session_guidance),
          None )
    | 403, Some "access_program_not_enabled" ->
        ( Err_access_program_not_enabled
            (Option.value error_message
               ~default:"The requested access program is not enabled."),
          None )
    | 403, Some "request_authorization_denied" when body_code <> None ->
        ( Err_unexpected_status
            {
              status;
              body;
              user_message = api_error_user_message ~status ~body;
            },
          Some Request_authorization_denied )
    | _ ->
        ( Err_unexpected_status
            {
              status;
              body;
              user_message = api_error_user_message ~status ~body;
            },
          None )

(* Non-HTTP transport arms. *)
let map_transport_error = function
  | Codex_retry.Retry_limit ->
      Err_retry_limit { status = 500; request_id = None }
  | Codex_retry.Timeout -> Err_request_timeout
  | Codex_retry.Policy denied -> Err_fatal denied
  | Codex_retry.Connection source -> Err_connection_failed source
  | Codex_retry.Network msg | Codex_retry.Build msg -> Err_stream msg
  | Codex_retry.Response_too_large _ as err ->
      Err_invalid_request (Codex_retry.transport_error_to_string err)
  | Codex_retry.Http _ -> Err_stream "http transport error"
