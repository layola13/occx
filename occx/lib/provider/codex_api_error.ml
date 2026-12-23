(* OCCX-014 error mapping.
   Upstream: codex-api/src/error.rs (ApiError, display wording,
   parse_terminal_provider_error), codex-api/src/sse/
   responses_error.rs (parse_error_event, parse_failed_response,
   retry-delay parsing). *)

module J = Codex_json
module U = Codex_util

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
