(* OCCX-014 error mapping.
   Upstream: codex-api/src/error.rs (ApiError, display wording,
   parse_terminal_provider_error), codex-api/src/sse/
   responses_error.rs (parse_error_event, parse_failed_response,
   retry-delay parsing). *)

module J = Codex_json
module U = Codex_encoding_utilities

(* Rust str::trim: Unicode Pattern_White_Space (round 39;
   the bridge message filters are .trim() upstream). *)
let unicode_trim s =
  let is_ws cp =
    List.mem cp
      [
        0x09; 0x0a; 0x0b; 0x0c; 0x0d; 0x20; 0x85; 0xa0; 0x1680; 0x2000;
        0x2001; 0x2002; 0x2003; 0x2004; 0x2005; 0x2006; 0x2007; 0x2008;
        0x2009; 0x200a; 0x2028; 0x2029; 0x202f; 0x205f; 0x3000;
      ]
  in
  let n = String.length s in
  let rec first i =
    if i >= n then n
    else
      let cp, len = U.utf8_decode_at s i in
      match cp with Some cp when is_ws cp -> first (i + len) | _ -> i
  in
  let start = first 0 in
  let rec last i acc =
    if i >= n then acc
    else
      let cp, len = U.utf8_decode_at s i in
      match cp with
      | Some cp when is_ws cp -> last (i + len) acc
      | _ -> last (i + len) (i + len)
  in
  let stop = last start start in
  if stop <= start then "" else String.sub s start (stop - start)


type spend_limit_scope = Api_key_scope | Project_scope | Organization_scope

type audio_input_error_kind =
  | Recording
  | Recording_too_long
  | Combined_too_large
  | Unknown_size_limit

(* ---------- protocol/src/error.rs: CodexErrorDetails ----------
   The bridge (codex-api/src/api_bridge.rs map_api_error) turns
   ApiError/TransportError into these; Display wording below is
   verbatim from the #[error(...)] attributes, because that is
   what exec/TUI surface (e.g. "unexpected status 401
   Unauthorized: ..., url: ..., request id: ...", "stream
   disconnected before completion: ...", the 500 high-demand
   line). ApiError's own Display ("api error {status}: ...",
   "stream error: ...") is internal and never user-facing. *)

(* UnexpectedResponseError: every field participates in Display. *)
type unexpected_response = {
  status : int;
  body : string;
  user_message : string option;
  url : string option;
  cf_ray : string option;
  request_id : string option;
  identity_authorization_error : string option;
  identity_error_code : string option;
}

(* ProviderRejection: Http carries the full unexpected-response
   record, Stream only the message. *)
type provider_rejection =
  | Rejection_http of unexpected_response
  | Rejection_stream of string

type subreason =
  | Unsupported_value
  | Route_rate_limit_exceeded
  | Request_authorization_denied
  | Model_not_in_accessible_catalog

(* CyberPolicyContext (protocol/src/error.rs): fallback and
   token_usage ride as JSON at this boundary. *)
type cyber_policy_context = {
  fallback : J.t option;
  response_id : string option;
  resolved_program : string option;
  token_usage : J.t option;
}

let empty_cyber_policy_context =
  {
    fallback = None;
    response_id = None;
    resolved_program = None;
    token_usage = None;
  }

(* MisalignmentErrorDetails (protocol/src/protocol.rs); steer
   carries its required message. *)
type misalignment_details = {
  error_type : string option;
  detailed_explanation : string option;
  steer_message : string option;
  review_target : string option;
}

type codex_err =
  | Err_context_window_exceeded
  | Err_spend_limit_exceeded of spend_limit_scope
  | Err_gateway_spend_limit_exceeded of {
      message : string;
      rate_limits : Codex_retry.rate_limit_snapshot option;
    }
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
  | Err_unexpected_status of unexpected_response
  | Err_workspace_access_denied of unexpected_response
  | Err_invalid_request of string
  | Err_invalid_image_request
  | Err_access_program_not_enabled of provider_rejection
  | Err_strong_session_required of provider_rejection
  | Err_invalid_audio_input of {
      message : string;
      kind : audio_input_error_kind;
    }
  | Err_model_not_found of {
      message : string;
      status : int option;
      subreason : subreason option;
    }
  | Err_invalid_prompt of string
  | Err_inference_hook_denied of string
  | Err_content_policy_violation of {
      message : string;
      status : int option;
    }
  | Err_cyber_policy of { message : string; context : cyber_policy_context }
  | Err_bio_policy of string
  | Err_misalignment_policy_violation of {
      message : string;
      misalignment : misalignment_details option;
    }
  | Err_internal_server_error
  | Err_usage_limit_reached of {
      plan_type : string option;
      resets_at : int64 option;
      limit_window_minutes : int option;
      limit_name : string option;
      promo_message : string option;
      rate_limit_reached_type : string option;
    }
  | Err_refresh_token_failed of string
  | Err_gateway_login_required of string
  | Err_retry_limit of { status : int; request_id : string option }
  | Err_request_timeout
  | Err_fatal of string
  | Err_connection_failed of string

let unexpected_response ?user_message ?url ?cf_ray ?request_id
    ?identity_authorization_error ?identity_error_code ~status ~body () =
  {
    status;
    body;
    user_message;
    url;
    cf_ray;
    request_id;
    identity_authorization_error;
    identity_error_code;
  }

(* extract_error_message: error.message trimmed, non-empty. *)
let extract_error_message body =
  match J.of_string body with
  | Error _ -> None
  | Ok json -> (
      match Option.bind (J.get "error" json) (J.get_string "message") with
      | Some message ->
          let message = U.trim message in
          if message = "" then None else Some message
      | None -> None)

let unexpected_response_body_max_bytes = 1000

(* truncate_with_ellipsis: byte cap, back off to a char
   boundary (UTF-8 continuation bytes are 0x80..0xBF). *)
let truncate_with_ellipsis text max_bytes =
  if String.length text <= max_bytes then text
  else
    let cut = ref max_bytes in
    while
      !cut > 0
      && Char.code text.[!cut] >= 0x80
      && Char.code text.[!cut] < 0xc0
    do
      decr cut
    done;
    String.sub text 0 !cut ^ "..."

let unexpected_response_display_body (r : unexpected_response) =
  match extract_error_message r.body with
  | Some message -> message
  | None ->
      let trimmed = U.trim r.body in
      if trimmed = "" then "Unknown error"
      else truncate_with_ellipsis trimmed unexpected_response_body_max_bytes

let unexpected_response_to_string (r : unexpected_response) =
  let message =
    match r.user_message with
    | Some user_message -> user_message
    | None ->
        Printf.sprintf "unexpected status %s: %s"
          (U.http_status_display r.status)
          (unexpected_response_display_body r)
  in
  let append label = function
    | Some value -> Printf.sprintf ", %s: %s" label value
    | None -> ""
  in
  message ^ append "url" r.url ^ append "cf-ray" r.cf_ray
  ^ append "request id" r.request_id
  ^ append "auth error" r.identity_authorization_error
  ^ append "auth error code" r.identity_error_code

let provider_rejection_to_string = function
  | Rejection_http r -> unexpected_response_to_string r
  | Rejection_stream message -> message

(* UsageLimitReachedError Display (protocol/src/error.rs),
   verbatim arm order: non-codex/non-gpt-reserve limit_name,
   workspace reached-type, promo_message, then plan branches.
   Plan spellings are the serde names (prolite/promax, not
   pro_lite/pro_max). *)
let format_retry_timestamp resets_at =
  let reset = Unix.localtime (Int64.to_float resets_at) in
  let now = Unix.localtime (Unix.gettimeofday ()) in
  let hour12 = match reset.Unix.tm_hour mod 12 with 0 -> 12 | h -> h in
  let am_pm = if reset.Unix.tm_hour < 12 then "AM" else "PM" in
  let time =
    Printf.sprintf "%d:%02d %s" hour12 reset.Unix.tm_min am_pm
  in
  if
    reset.Unix.tm_year = now.Unix.tm_year
    && reset.Unix.tm_yday = now.Unix.tm_yday
  then time
  else
    let months =
      [|
        "Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep";
        "Oct"; "Nov"; "Dec";
      |]
    in
    let day = reset.Unix.tm_mday in
    let suffix =
      if day >= 11 && day <= 13 then "th"
      else
        match day mod 10 with
        | 1 -> "st"
        | 2 -> "nd"
        | 3 -> "rd"
        | _ -> "th"
    in
    Printf.sprintf "%s %d%s, %d %s" months.(reset.Unix.tm_mon) day suffix
      (reset.Unix.tm_year + 1900) time


let usage_limit_to_string ~plan_type ~resets_at ~limit_name ~promo_message
    ~rate_limit_reached_type =
  let retry_suffix =
    match resets_at with
    | Some at -> Printf.sprintf " Try again at %s." (format_retry_timestamp at)
    | None -> " Try again later."
  in
  let retry_suffix_after_or =
    match resets_at with
    | Some at ->
        Printf.sprintf " or try again at %s." (format_retry_timestamp at)
    | None -> " or try again later."
  in
  let limit_name =
    match limit_name with
    | Some name ->
        let name = U.trim name in
        if
          name = ""
          || String.lowercase_ascii name = "codex"
          || String.lowercase_ascii name = "gpt-reserve"
        then None
        else Some name
    | None -> None
  in
  match limit_name with
  | Some name ->
      Printf.sprintf
        "You\u{2019}ve hit your usage limit for %s. Switch to another model now,%s"
        name retry_suffix_after_or
  | None -> (
      match rate_limit_reached_type with
      | Some "workspace_owner_credits_depleted" ->
          "Your workspace is out of credits. Add credits to continue."
      | Some "workspace_member_credits_depleted" ->
          "Your workspace is out of credits. Ask your workspace owner to refill in order to continue."
      | Some "workspace_owner_usage_limit_reached" ->
          "You hit your spend cap set in your workspace. Increase your spend cap to continue."
      | Some "workspace_member_usage_limit_reached" ->
          "You hit your spend cap set by the owner of your workspace. Ask an owner to increase your spend cap to continue."
      | _ -> (
          match promo_message with
          | Some promo ->
              Printf.sprintf "You\u{2019}ve hit your usage limit. %s,%s" promo
                retry_suffix_after_or
          | None -> (
              match plan_type with
              | Some "plus" ->
                  Printf.sprintf
                    "You\u{2019}ve hit your usage limit. Upgrade to Pro (https://chatgpt.com/explore/pro), visit https://chatgpt.com/settings/usage to purchase more credits%s"
                    retry_suffix_after_or
              | Some
                  ( "team" | "self_serve_business_prolite"
                  | "self_serve_business_usage_based" | "business" | "ent26"
                  | "hc_consumption" | "law" | "finserv"
                  | "enterprise_cbp_automation" | "enterprise_cbp_usage_based"
                  | "sci" | "sci_plus" ) ->
                  Printf.sprintf
                    "You\u{2019}ve hit your usage limit. To get more access now, send a request to your admin%s"
                    retry_suffix_after_or
              | Some ("free" | "go") ->
                  Printf.sprintf
                    "You\u{2019}ve hit your usage limit. Upgrade to Plus to continue using Codex (https://chatgpt.com/explore/plus),%s"
                    retry_suffix_after_or
              | Some ("pro" | "prolite" | "promax") ->
                  Printf.sprintf
                    "You\u{2019}ve hit your usage limit. Visit https://chatgpt.com/settings/usage to purchase more credits%s"
                    retry_suffix_after_or
              | _ ->
                  Printf.sprintf "You\u{2019}ve hit your usage limit.%s"
                    retry_suffix)))

let codex_err_to_string = function
  | Err_context_window_exceeded ->
      "Codex ran out of room in the model's context window. Start a new thread or clear earlier history before retrying."
  | Err_spend_limit_exceeded scope ->
      Printf.sprintf "Your API %s has reached its spend limit."
        (match scope with
        | Api_key_scope -> "key"
        | Project_scope -> "project"
        | Organization_scope -> "organization")
  | Err_gateway_spend_limit_exceeded { message; _ } -> message
  | Err_refresh_token_failed message -> message
  | Err_gateway_login_required message -> message
  | Err_quota_exceeded -> "Quota exceeded. Check your plan and billing details."
  | Err_usage_not_included ->
      "To use Codex with your ChatGPT plan, upgrade to Plus: https://chatgpt.com/explore/plus."
  | Err_session_budget_exceeded -> "budget reached"
  | Err_stream message -> "stream disconnected before completion: " ^ message
  | Err_websocket_message_too_large ->
      "websocket request exceeds the peer's message size limit"
  | Err_content_filter ->
      "stream disconnected before completion: Incomplete response returned, reason: content_filter"
  | Err_response_incomplete { reason } ->
      Printf.sprintf "Incomplete response returned, reason: %s" reason
  | Err_server_overloaded ->
      "Selected model is at capacity. Please try a different model."
  | Err_policy_capacity_unavailable ->
      "Policy-restricted capacity is unavailable. Please try again later."
  | Err_flex_unavailable -> "Flex capacity unavailable."
  | Err_rate_limit_exceeded message -> "rate limit exceeded: " ^ message
  | Err_unexpected_status r | Err_workspace_access_denied r ->
      unexpected_response_to_string r
  | Err_invalid_request message -> message
  | Err_invalid_image_request -> "Image poisoning"
  | Err_access_program_not_enabled rejection
  | Err_strong_session_required rejection ->
      provider_rejection_to_string rejection
  | Err_invalid_audio_input { message; _ } -> message
  | Err_model_not_found { message; _ } -> message
  | Err_invalid_prompt message -> message
  | Err_inference_hook_denied message -> message
  | Err_content_policy_violation { message; _ } -> message
  | Err_cyber_policy { message; _ } -> message
  | Err_bio_policy message -> message
  | Err_misalignment_policy_violation { message; _ } -> message
  | Err_internal_server_error ->
      "We\u{2019}re currently experiencing high demand, which may cause temporary errors."
  | Err_usage_limit_reached
      { plan_type; resets_at; limit_name; promo_message;
        rate_limit_reached_type; _ } ->
      usage_limit_to_string ~plan_type ~resets_at ~limit_name ~promo_message
        ~rate_limit_reached_type
  | Err_retry_limit { status; request_id } ->
      Printf.sprintf "exceeded retry limit, last status: %s%s"
        (U.http_status_display status)
        (match request_id with
        | Some id -> ", request id: " ^ id
        | None -> "")
  | Err_request_timeout -> "request timed out"
  | Err_fatal message -> "Fatal error: " ^ message
  | Err_connection_failed source -> "Connection failed: " ^ source

(* CodexErr::retry_policy (protocol/src/error.rs): which
   protocol errors the sampling loop reconnects on, and how the
   delay is chosen. ServerDirected without server advice does
   not retry; Backoff uses async-utils backoff (200ms doubling,
   jitter [0.9, 1.1)) unless the server advised a deadline. *)
type retry_policy_kind =
  | Retry_never
  | Retry_server_directed
  | Retry_backoff
  | Retry_fall_back_to_http

let is_runtime_auth_denial ~status ~body ~identity_error_code =
  if status <> 401 && status <> 403 then false
  else
    let is_terminal = function
      | Some
          ( "runtime_assertion_invalid" | "runtime_instance_paused"
          | "runtime_instance_revoked" | "invalid_agent_instance_assertion" ) ->
          true
      | _ -> false
    in
    is_terminal identity_error_code
    ||
    match J.of_string body with
    | Ok json ->
        is_terminal
          (Option.bind (J.get "error" json) (J.get_string "code"))
    | Error _ -> false

let retry_policy_of_codex_err = function
  | Err_unexpected_status r
    when is_runtime_auth_denial ~status:r.status ~body:r.body
           ~identity_error_code:r.identity_error_code ->
      Retry_never
  | Err_session_budget_exceeded | Err_usage_not_included | Err_quota_exceeded
  | Err_spend_limit_exceeded _ | Err_gateway_spend_limit_exceeded _
  | Err_invalid_image_request | Err_invalid_request _
  | Err_invalid_audio_input _ | Err_response_incomplete _
  | Err_model_not_found _ | Err_invalid_prompt _
  | Err_inference_hook_denied _ | Err_content_policy_violation _
  | Err_flex_unavailable | Err_cyber_policy _ | Err_bio_policy _
  | Err_workspace_access_denied _ | Err_access_program_not_enabled _
  | Err_strong_session_required _ | Err_misalignment_policy_violation _
  | Err_context_window_exceeded | Err_usage_limit_reached _
  | Err_refresh_token_failed _ | Err_gateway_login_required _
  | Err_fatal _ ->
      Retry_never
  | Err_server_overloaded | Err_policy_capacity_unavailable
  | Err_retry_limit _ ->
      Retry_server_directed
  | Err_websocket_message_too_large -> Retry_fall_back_to_http
  | Err_stream _ | Err_content_filter | Err_rate_limit_exceeded _
  | Err_request_timeout | Err_unexpected_status _
  | Err_internal_server_error | Err_connection_failed _ ->
      Retry_backoff

(* async-utils backoff(attempt): 200ms * 2^(attempt-1), jitter
   [0.9, 1.1); attempts 0 and 1 both use the initial delay. *)
let stream_backoff_ms ~retry_count =
  (* async-utils backoff: exponent is (attempt - 1) as i32 with
     wrapping cast, no invented cap (round 56); the result
     saturates at max_int in this int-shaped surface. *)
  let exponent =
    if retry_count <= 1 then 0
    else Int32.to_int (Int32.of_int (retry_count - 1))
  in
  let base = 200.0 *. (2.0 ** float_of_int exponent) in
  let jittered = base *. (0.9 +. Random.float 0.2) in
  if jittered >= float_of_int max_int then max_int
  else int_of_float jittered

(* CodexErr::retry_delay: None means do not reconnect.
   [server_retry_after_ms] is the remaining server-advised
   delay when present (expired advice stays zero). *)
let retry_delay_ms err ~retry_count ~server_retry_after_ms =
  match retry_policy_of_codex_err err with
  | Retry_never -> None
  | Retry_server_directed -> server_retry_after_ms
  | Retry_backoff | Retry_fall_back_to_http -> (
      match server_retry_after_ms with
      | Some _ as advised -> advised
      | None -> Some (stream_backoff_ms ~retry_count))


(* NetworkPolicyDenied (http-client): carried typed through
   TransportError::Policy so a revocation is never collapsed
   into a generic stream/transport string (unit-test round
   twenty-nine, fail-open fix). *)
type network_policy_denied =
  | Denied_unavailable
  | Denied_destination
  | Denied_revoked
  | Denied_unsupported_transport

let network_policy_denied_to_string = function
  | Denied_unavailable -> "application network policy is unavailable"
  | Denied_destination -> "destination denied by application network policy"
  | Denied_revoked -> "application network permission was revoked"
  | Denied_unsupported_transport ->
      "this SDK transport is disabled by application network restrictions"

type t =
  | Transport of string
  | Transport_policy of network_policy_denied
  (* TransportError::Http (wrapped websocket error frames):
     status, response headers and Retry-After advice ride
     through to the bridge ladder instead of being dropped
     (unit-test round 19). *)
  | Transport_http of {
      status : int;
      headers : (string * string) list option;
      body : string option;
      retry_after_seconds : float option;
    }
  | Api of { status : int; message : string }
  | Stream of string
  | Websocket_message_too_large
  | Content_filter
  | Response_incomplete of {
      reason : string;
      response_id : string option;
      (* ResponseIncompleteError.partial_output: output items
         explicitly marked incomplete, retained verbatim. *)
      partial_output : J.t list;
      (* Validated usage object when present and well-formed. *)
      token_usage : J.t option;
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
  | Model_not_found of {
      message : string;
      status : int option;
      subreason : subreason option;
    }
  | Invalid_prompt of { message : string }
  | Inference_hook_denied of { message : string }
  | Content_policy_violation of { message : string; status : int option }
  | Cyber_policy of { message : string; context : cyber_policy_context }
  | Bio_policy of { message : string }
  | Misalignment_policy_violation of {
      message : string;
      misalignment : misalignment_details option;
    }
  | Flex_unavailable
  | Policy_capacity_unavailable of { retry_after_seconds : float option }
  | Server_overloaded of { retry_after_seconds : float option }
  (* CodexErr::RefreshTokenFailed / Fatal (protocol/src/error.rs),
     surfaced by the 401 recovery path in core/src/client.rs
     handle_unauthorized. Display is the carried message. *)
  | Refresh_token_failed of string
  | Fatal of string
  (* Bridge result (api_bridge map_api_error): the protocol
     error the session loop and UI actually see. to_string is
     its Display, verbatim. *)
  | Protocol of codex_err

(* Display wording verbatim from the #[error(...)] attributes. *)
let to_string = function
  | Transport msg -> msg
  | Transport_policy denied -> network_policy_denied_to_string denied
  | Transport_http { status; body; _ } ->
      Printf.sprintf "api error %d: %s" status
        (Option.value body ~default:"")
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
  | Cyber_policy { message; _ } -> "cyber policy: " ^ message
  | Bio_policy { message } -> "bio policy: " ^ message
  | Misalignment_policy_violation { message; _ } ->
      "misalignment policy violation: " ^ message
  | Flex_unavailable -> "Flex capacity unavailable."
  | Policy_capacity_unavailable _ -> "policy-restricted capacity unavailable"
  | Server_overloaded _ -> "server overloaded"
  | Refresh_token_failed msg -> msg
  | Fatal msg -> msg
  | Protocol err -> codex_err_to_string err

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
        (* Round 35: upstream recognizes only complete formats
           with positive finite numbers, and duration > limit.
           Round 75: the number grammar is Rust f64 parsing
           (optional sign, digits with optional fraction or a
           leading-dot fraction, optional exponent); OCaml
           float_of_string_opt also accepted hex floats and
           underscore separators Rust rejects.  inf/NaN spellings
           parse upstream but the finite filter drops them. *)
        let positive text =
          let n = String.length text in
          let is_digit c = c >= '0' && c <= '9' in
          let i = ref 0 in
          if !i < n && (text.[!i] = '+' || text.[!i] = '-') then incr i;
          let int_digits = ref 0 in
          while !i < n && is_digit text.[!i] do
            incr i;
            incr int_digits
          done;
          let frac_digits = ref 0 in
          if !i < n && text.[!i] = '.' then begin
            incr i;
            while !i < n && is_digit text.[!i] do
              incr i;
              incr frac_digits
            done
          end;
          let mantissa_ok = !int_digits > 0 || !frac_digits > 0 in
          let exponent_ok =
            if !i < n && (text.[!i] = 'e' || text.[!i] = 'E') then begin
              incr i;
              if !i < n && (text.[!i] = '+' || text.[!i] = '-') then incr i;
              let exp_digits = ref 0 in
              while !i < n && is_digit text.[!i] do
                incr i;
                incr exp_digits
              done;
              !exp_digits > 0
            end
            else true
          in
          if not (mantissa_ok && exponent_ok && !i = n) then None
          else
            match float_of_string_opt text with
            | Some v when v > 0.0 && v < infinity -> Some v
            | _ -> None
        in
        let strip_affixes ~prefix ~suffix text =
          if
            U.starts_with ~prefix text && U.ends_with ~suffix text
            && String.length text
               >= String.length prefix + String.length suffix
          then
            Some
              (String.sub text (String.length prefix)
                 (String.length text - String.length prefix
                - String.length suffix))
          else None
        in
        let duration_arm =
          match
            strip_affixes ~prefix:"Audio duration " ~suffix:"." message
          with
          | Some inner -> (
              match
                String.split_on_char ' ' inner
              with
              | _ -> (
                  let needle = " exceeds maximum duration of " in
                  let rec find i =
                    if i + String.length needle > String.length inner
                    then None
                    else if
                      String.sub inner i (String.length needle) = needle
                    then
                      Some
                        ( String.sub inner 0 i,
                          String.sub inner
                            (i + String.length needle)
                            (String.length inner - i
                           - String.length needle) )
                    else find (i + 1)
                  in
                  match find 0 with
                  | Some (duration, limit) -> (
                      match (positive duration, positive limit) with
                      | Some d, Some l -> d > l
                      | _ -> false)
                  | None -> false))
          | None -> false
        in
        if duration_arm then Recording_too_long
        else if
          match
            strip_affixes ~prefix:"Audio must be less than "
              ~suffix:" MB in size." message
          with
          | Some limit -> positive limit <> None
          | None -> false
        then Recording
        else Unknown_size_limit

(* parse_terminal_provider_error (error.rs). [status] is None for
   stream events, Some for HTTP errors. *)
(* MisalignmentErrorDetails strict serde: Option<String> fields,
   steer Option<{message: String}>, unknown fields ignored; any
   failure is None (from_value.ok).  Round 75: upstream decodes
   from an already-parsed Value, whose Map collapsed duplicate
   keys last-wins, so duplicates read last-wins here too rather
   than failing as a from_slice decode would. *)
let misalignment_details_of_json = function
  | J.Obj fields ->
      let last fields name =
        List.fold_left
          (fun acc (k, v) -> if k = name then Some v else acc)
          None fields
      in
      let opt_string name =
        match last fields name with
        | None | Some J.Null -> Ok None
        | Some (J.Str v) -> Ok (Some v)
        | Some _ -> Error ()
      in
      let steer =
        match last fields "steer" with
        | None | Some J.Null -> Ok None
        | Some (J.Obj steer_fields) -> (
            match last steer_fields "message" with
            | Some (J.Str v) -> Ok (Some v)
            | _ -> Error ())
        | Some _ -> Error ()
      in
      (match
         ( opt_string "error_type",
           opt_string "detailed_explanation",
           steer,
           opt_string "review_target" )
       with
      | Ok error_type, Ok detailed_explanation, Ok steer_message, Ok review_target
        ->
          Some { error_type; detailed_explanation; steer_message; review_target }
      | _ -> None)
  | _ -> None

let parse_terminal_provider_error error status =
  match error with
  | None -> None
  | Some error -> (
      match J.get_string "code" error with
      | None -> None
      | Some code ->
          let message =
            match J.get_string "message" error with
            | Some m when unicode_trim m <> "" -> Some m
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
                     misalignment =
                       Option.bind (J.get "misalignment" error)
                         misalignment_details_of_json;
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
                     (* Round 43: fallback binds only the exact
                        daybreak_blue_v1 marker with no
                        daybreak_recovery on the error. *)
                     context =
                       {
                         empty_cyber_policy_context with
                         fallback =
                           (if
                              J.get_string "codex_cyber_fallback" error
                              = Some "daybreak_blue_v1"
                              && J.get "daybreak_recovery" error = None
                            then Some (J.str "daybreak_blue_v1")
                            else None);
                       };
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
                (Model_not_found
                   {
                     message = msg_or code;
                     status;
                     (* Round 43: subreason binds only on 400 with
                        the exact catalog marker. *)
                     subreason =
                       (match (status, J.get_string "subreason" error) with
                       | Some 400, Some "model_not_in_accessible_catalog" ->
                           Some Model_not_in_accessible_catalog
                       | _ -> None);
                   })
          | _ -> None)

(* bind_cyber_failure + parse_http_provider_error (error.rs,
   round 43): a non-blank string response_id binds; ambiguity
   (daybreak_recovery/response on the envelope) or a present
   but unbindable id clears the fallback. *)
let bind_cyber_failure error ~id ~ambiguous =
  match error with
  | Cyber_policy ({ context; _ } as cyber) ->
      let response_id =
        match id with
        | Some (J.Str v) when unicode_trim v <> "" -> Some v
        | _ -> None
      in
      let fallback =
        if ambiguous || (id <> None && response_id = None) then None
        else context.fallback
      in
      Cyber_policy
        { cyber with context = { context with response_id; fallback } }
  | other -> other

let parse_http_provider_error body status =
  match parse_terminal_provider_error (J.get "error" body) (Some status) with
  | None -> None
  | Some error ->
      Some
        (bind_cyber_failure error ~id:(J.get "response_id" body)
           ~ambiguous:
             (J.get "daybreak_recovery" body <> None
             || J.get "response" body <> None))

(* try_parse_retry_delay (responses_error.rs): regex
   (?i)try again in\s*(\d+(?:\.\d+)?)\s*(s|ms|seconds?) *)
let try_parse_retry_delay message =
  let lower = String.lowercase_ascii message in
  let needle = "try again in" in
  let n = String.length lower and m = String.length needle in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012' in
  let is_digit c = c >= '0' && c <= '9' in
  (* Regex search semantics: a malformed first occurrence does
     not stop the scan; the first full match wins. The number is
     \d+(?:\.\d+)? so a leading dot never matches. *)
  let rec attempt start =
    let i = ref start in
    while !i < n && is_ws lower.[!i] do
      incr i
    done;
    let num_start = !i in
    while !i < n && is_digit lower.[!i] do
      incr i
    done;
    if !i = num_start then None
    else begin
      if
        !i + 1 < n && lower.[!i] = '.' && is_digit lower.[!i + 1]
      then begin
        incr i;
        while !i < n && is_digit lower.[!i] do
          incr i
        done
      end;
      match
        float_of_string_opt (String.sub lower num_start (!i - num_start))
      with
      | None -> None
      | Some value ->
          while !i < n && is_ws lower.[!i] do
            incr i
          done;
          let rest = String.sub lower !i (n - !i) in
          (* Round 35: ms arm is Duration::from_millis(value as
             u64) (fraction truncated); seconds arm is
             try_from_secs_f64, so non-finite/overflowing values
             are None. *)
          if U.starts_with ~prefix:"ms" rest then
            if value < 0.0 || value >= 1.8446744073709552e19 then None
            else Some (Float.trunc value /. 1000.0)
          else if
            U.starts_with ~prefix:"second" rest
            || U.starts_with ~prefix:"s" rest
          then
            if value < 0.0 || value >= 1.8446744073709552e19 then None
            else Some value
          else None
    end
  and find i =
    if i + m > n then None
    else if String.sub lower i m = needle then
      match attempt (i + m) with
      | Some _ as hit -> hit
      | None -> find (i + 1)
    else find (i + 1)
  in
  find 0

(* Round 35: retry_after_header (responses_error.rs). The JSON
   headers object goes through json_headers_to_http_headers
   (valid token names / visible values, str/num/bool values,
   later duplicates replace earlier), then RetryAfter::from_
   headers. Returned as remaining seconds from receipt. *)
let retry_after_seconds_of_json_headers headers =
  match headers with
  | Some (J.Obj fields) ->
      let valid_name name =
        name <> ""
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z')
               || (c >= 'A' && c <= 'Z')
               || (c >= '0' && c <= '9')
               || String.contains "!#$%&'*+-.^_`|~" c)
             name
      in
      let valid_value value =
        String.for_all
          (fun c ->
            let code = Char.code c in
            code = 9 || (code >= 32 && code <> 127))
          value
      in
      (* Round 78: same BTreeMap source order as
         Codex_sse.json_headers_to_http_headers — exact
         duplicates collapse last-wins, iteration is sorted,
         numbers print via serde Number Display. *)
      let collapsed =
        List.fold_left
          (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
          [] fields
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
      in
      let http_headers =
        List.fold_left
          (fun acc (name, value) ->
            if not (valid_name name) then acc
            else
              let text =
                match value with
                | J.Str text -> Some text
                | J.Num _ as n -> Some (J.value_display n)
                | J.Bool b -> Some (if b then "true" else "false")
                | _ -> None
              in
              match text with
              | Some text when valid_value text ->
                  let name = String.lowercase_ascii name in
                  (name, text) :: List.remove_assoc name acc
              | _ -> acc)
          [] collapsed
        |> List.rev
      in
      let now_ms =
        Int64.of_float (Unix.gettimeofday () *. 1000.0)
      in
      (match
         Codex_retry.retry_after_from_headers ~now_epoch_ms:now_ms
           http_headers
       with
      | Some ra ->
          Some
            (Int64.to_float
               (Codex_retry.retry_after_remaining_delay_ms
                  ~now_epoch_ms:now_ms ra)
            /. 1000.0)
      | None -> None)
  | _ -> None

(* parse_error_event (responses_error.rs): recognized statusless
   error events; unknown notifications are not failures. Round
   35: capacity/overload retry advice comes from error.headers
   first, then the event-level headers (was dropped). *)
let parse_error_event_with_headers error headers =
  match parse_terminal_provider_error error None with
  | Some _ as e -> e
  | None -> (
      match error with
      | None -> None
      | Some error -> (
          match J.get_string "code" error with
          | Some ("policy_capacity_unavailable" | "server_is_overloaded"
                 as code) ->
              let retry_after_seconds =
                match
                  retry_after_seconds_of_json_headers
                    (J.get "headers" error)
                with
                | Some _ as hit -> hit
                | None -> retry_after_seconds_of_json_headers headers
              in
              Some
                (if code = "policy_capacity_unavailable" then
                   Policy_capacity_unavailable { retry_after_seconds }
                 else Server_overloaded { retry_after_seconds })
          | _ -> None))

let parse_error_event error = parse_error_event_with_headers error None

(* parse_failed_response (responses_error.rs). Round 35: the
   error.headers Retry-After is captured before classification
   and wins over the plaintext rate-limit delay; a malformed
   error with that header is Retryable, not Stream; the strict
   Error decode also covers type/plan_type/resets_at. *)
let parse_failed_response response =
  let error =
    match response with Some r -> J.get "error" r | None -> None
  in
  let retry_after_header =
    retry_after_seconds_of_json_headers
      (match error with Some e -> J.get "headers" e | None -> None)
  in
  match parse_terminal_provider_error error None with
  | Some e -> e
  | None -> (
      let malformed =
        match error with
        | None -> true
        | Some (J.Obj fields) ->
            (* Round 43: serde derive rejects duplicate known
               fields in the strict Error decode. *)
            let duplicate =
              List.exists
                (fun k ->
                  List.length (List.filter (fun (n, _) -> n = k) fields)
                  > 1)
                [
                  "type"; "code"; "message"; "plan_type"; "resets_at";
                  "misalignment";
                ]
            in
            let bad_string name =
              match J.get name (Option.get error) with
              | Some (J.Str _) | Some J.Null | None -> false
              | Some _ -> true
            in
            duplicate || bad_string "type" || bad_string "code"
            || bad_string "message" || bad_string "plan_type"
            ||
            (match J.get "resets_at" (Option.get error) with
            | Some (J.Num n) ->
                Int64.of_string_opt n = None
            | Some J.Null | None -> false
            | Some _ -> true)
        | Some _ -> true
      in
      if malformed then
        let message = "response.failed event received" in
        match retry_after_header with
        | Some _ ->
            Retryable
              { message; retry_after_seconds = retry_after_header }
        | None -> Stream message
      else
        let error = Option.get error in
        let code = J.get_string "code" error in
        let message = J.get_string "message" error in
        match code with
        | Some "policy_capacity_unavailable" ->
            Policy_capacity_unavailable
              { retry_after_seconds = retry_after_header }
        | Some "server_is_overloaded" ->
            Server_overloaded
              { retry_after_seconds = retry_after_header }
        | Some ("rate_limit_exceeded" | "slow_down") ->
            Rate_limit_exceeded
              {
                message = Option.value message ~default:"";
                retry_after_seconds =
                  (match retry_after_header with
                  | Some _ as hit -> hit
                  | None ->
                      Option.bind message try_parse_retry_delay);
              }
        | _ ->
            Retryable
              {
                message = Option.value message ~default:"";
                retry_after_seconds = retry_after_header;
              })

(* ---------- api_bridge.rs: map_api_error ---------- *)

(* CodexErr classification surface (protocol/src/error.rs
   CodexErrorDetails) the bridge produces. Retry-After advice is
   preserved across the mapping for Retryable/RateLimitExceeded/
   ServerOverloaded/PolicyCapacityUnavailable and HTTP
   transport errors, without making hard failures retryable. *)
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
  | Transport_http { retry_after_seconds; _ } -> retry_after_seconds
  | Retryable { retry_after_seconds; _ }
  | Rate_limit_exceeded { retry_after_seconds; _ }
  | Server_overloaded { retry_after_seconds }
  | Policy_capacity_unavailable { retry_after_seconds } ->
      retry_after_seconds
  | _ -> None

(* TransportError::Http arm: terminal provider errors win first,
   then 503 capacity codes, 400/403 misalignment, 400
   bio/invalid-prompt/image/invalid-request, 500, the 429
   usage/spend/quota ladder, and finally UnexpectedStatus with
   the 403 workspace/strong-session/access-program/
   request-authorization special cases. [headers] are the
   response headers (request-id/cf-ray/x-error-json lookups). *)

(* base64 general_purpose::STANDARD: canonical padding, no
   whitespace, no url-safe alphabet, zero trailing bits. *)
let b64_standard_decode_strict s =
  let n = String.length s in
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  if n = 0 then Ok ""
  else if n mod 4 <> 0 then Error "invalid base64 length"
  else
    let pad = if s.[n - 1] = '=' then if s.[n - 2] = '=' then 2 else 1 else 0 in
    let rec check i = i >= n - pad || (value s.[i] >= 0 && check (i + 1)) in
    let trailing_ok =
      if pad = 1 then value s.[n - 2] land 3 = 0
      else if pad = 2 then value s.[n - 3] land 15 = 0
      else true
    in
    if not (check 0 && trailing_ok) then Error "invalid base64"
    else
      let buf = Buffer.create (n / 4 * 3) in
      let rec quad i =
        if i < n then begin
          let v j = if j >= n - pad then 0 else value s.[j] in
          let bits =
            (v i lsl 18) lor (v (i + 1) lsl 12) lor (v (i + 2) lsl 6)
            lor v (i + 3)
          in
          Buffer.add_char buf (Char.chr ((bits lsr 16) land 0xff));
          if i + 2 < n - pad then
            Buffer.add_char buf (Char.chr ((bits lsr 8) land 0xff));
          if i + 3 < n - pad then
            Buffer.add_char buf (Char.chr (bits land 0xff));
          quad (i + 4)
        end
      in
      quad 0;
      Ok (Buffer.contents buf)

(* UsageLimitMetadata strict serde (api_bridge.rs): plan_type
   Option<PlanType> (untagged Known/Unknown(String): any string,
   non-string fails), resets_at Option<i64>, limit_window_minutes
   Option<Value>; duplicate known fields fail.  A failed decode
   falls through to the RetryLimit arm upstream. *)
type usage_limit_metadata = {
  usage_plan_type : string option;
  usage_resets_at : int64 option;
  usage_limit_window_minutes : int option;
}

let usage_limit_metadata_of_json = function
  | J.Obj fields ->
      let known = [ "plan_type"; "resets_at"; "limit_window_minutes" ] in
      let dup =
        List.exists
          (fun k ->
            List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
          known
      in
      let plan =
        match List.assoc_opt "plan_type" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str v) -> Ok (Some v)
        | Some _ -> Error ()
      in
      let resets =
        match List.assoc_opt "resets_at" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Num n) -> (
            match Int64.of_string_opt n with
            | Some v ->
                (* DateTime::<Utc>::from_timestamp range. *)
                if v >= -8334601228800L && v <= 8210266876799L then
                  Ok (Some v)
                else Ok None
            | None -> Error ())
        | Some _ -> Error ()
      in
      let window =
        match List.assoc_opt "limit_window_minutes" fields with
        | None | Some J.Null -> None
        | Some (J.Num n) -> (
            (* Value::as_u64 then u16::try_from. *)
            match Int64.of_string_opt n with
            | Some m when m >= 0L && m <= 65535L -> Some (Int64.to_int m)
            | _ -> None)
        | Some _ -> None
      in
      if dup then None
      else
        (match (plan, resets) with
        | Ok usage_plan_type, Ok usage_resets_at ->
            Some
              {
                usage_plan_type;
                usage_resets_at;
                usage_limit_window_minutes = window;
              }
        | _ -> None)
  | _ -> None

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
      match b64_standard_decode_strict encoded with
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

(* CodexHeaderMap::text: first value, empty preserved. *)
let header_text headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

(* CodexHeaderMap::preferred_request_id order, empty = absent. *)
let preferred_request_id headers =
  List.find_map
    (header_value headers)
    [ "x-request-id"; "x-oai-request-id"; "x-openai-request-id";
      "x-ms-request-id" ]

let rec map_transport_http ?url ~status ~headers ~body () =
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
    (* parse_http_provider_error, not the bare terminal parse:
       the envelope response_id binds and an ambiguous envelope
       (daybreak_recovery / response beside the error) clears
       the cyber fallback hint (round four, fail-open). *)
    Option.bind parsed_body (fun b -> parse_http_provider_error b status)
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
            (* unwrap_or_default: no trim filter on this arm. *)
            ( Err_rate_limit_exceeded
                (Option.value
                   (Option.bind provider_error (J.get_string "message"))
                   ~default:""),
              None )
        | _ ->
            map_transport_http_fallback ?url ~status ~headers ~body
              ~parsed_body ~provider_error ~error_code ~error_message ()
      else
        map_transport_http_fallback ?url ~status ~headers ~body ~parsed_body
          ~provider_error ~error_code ~error_message ()

and map_transport_http_fallback ?url ~status ~headers ~body ~parsed_body
    ~provider_error ~error_code ~error_message () =
  if
    (status = 400 || status = 403)
    && error_code = Some "misalignment_policy_violation"
  then
    ( Err_misalignment_policy_violation
        {
          message =
            Option.value error_message
              ~default:
                "This request was blocked due to a misalignment policy \
                 violation.";
          misalignment =
            Option.bind provider_error (fun e ->
                Option.bind (J.get "misalignment" e)
                  misalignment_details_of_json);
        },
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
      (* api_bridge: snapshot from the active-limit headers,
         reached-type stamped onto it; promo from its header. *)
      let limit_id =
        List.find_map
          (fun (k, v) ->
            if String.lowercase_ascii k = "x-codex-active-limit" then Some v
            else None)
          headers
      in
      let rate_limit_reached_type =
        Codex_retry.parse_rate_limit_reached_type headers
      in
      let rate_limits =
        Option.map
          (fun snapshot ->
            { snapshot with
              Codex_retry.rate_limit_reached_type = rate_limit_reached_type
            })
          (Codex_retry.parse_rate_limit_for_limit headers limit_id)
      in
      if error_code = Some "spend_limit_reached" then
        ( Err_gateway_spend_limit_exceeded
            {
              message =
                Option.value error_message
                  ~default:
                    "You've reached your spend limit. Contact your \
                     administrator for more access.";
              rate_limits =
                (match rate_limits with
                 | Some snapshot
                   when Codex_retry.has_rate_limit_data snapshot
                        || snapshot.Codex_retry.rate_limit_reached_type
                           <> None ->
                     Some snapshot
                 | _ -> None);
            },
          None )
      else
        (match Option.bind provider_error usage_limit_metadata_of_json with
        | Some usage ->
            ( Err_usage_limit_reached
                {
                  plan_type = usage.usage_plan_type;
                  resets_at = usage.usage_resets_at;
                  limit_window_minutes = usage.usage_limit_window_minutes;
                  limit_name =
                    Option.bind rate_limits (fun s ->
                        s.Codex_retry.limit_name);
                  promo_message = Codex_retry.parse_promo_message headers;
                  rate_limit_reached_type;
                },
              None )
        | None ->
            (* UsageLimitMetadata::deserialize failed: upstream
               falls through to the RetryLimit arm below. *)
            let subreason =
              if error_code = Some "route_rate_limit_exceeded" then
                Some Route_rate_limit_exceeded
              else None
            in
            let request_id =
              match preferred_request_id headers with
              | Some _ as id -> id
              | None -> header_value headers "cf-ray"
            in
            (Err_retry_limit { status; request_id }, subreason))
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
        match preferred_request_id headers with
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
    let response =
      unexpected_response ~status ~body ?url
        ?user_message:(api_error_user_message ~status ~body)
        ?cf_ray:(header_value headers "cf-ray")
        ?request_id:(preferred_request_id headers)
        ?identity_authorization_error:
          (header_text headers "x-openai-authorization-error")
        ?identity_error_code ()
    in
    match (status, code) with
    | 403, Some ("invalid_workspace_selected" | "codex_workspace_access_denied")
      ->
        (Err_workspace_access_denied response, None)
    | 403, Some code when code = strong_session_required_code ->
        ( Err_strong_session_required
            (Rejection_http
               {
                 response with
                 user_message =
                   Some
                     (Option.value (extract_error_message body)
                        ~default:strong_session_guidance);
               }),
          None )
    | 403, Some "access_program_not_enabled" ->
        (Err_access_program_not_enabled (Rejection_http response), None)
    | 403, Some "request_authorization_denied" when body_code <> None ->
        (Err_unexpected_status response, Some Request_authorization_denied)
    | _ -> (Err_unexpected_status response, None)

and map_api_error_details = function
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
        (unexpected_response ~status ~body:message
           ?user_message:(api_error_user_message ~status ~body:message)
           ())
  | Transport_http { status; headers; body; _ } ->
      fst
        (map_transport_http ~status
           ~headers:(Option.value headers ~default:[])
           ~body:(Option.value body ~default:"") ())
  | Invalid_request { message } -> Err_invalid_request message
  | Access_program_not_enabled { message } ->
      Err_access_program_not_enabled (Rejection_stream message)
  | Strong_session_required { message } ->
      Err_strong_session_required (Rejection_stream message)
  | Invalid_audio_input { message; kind } ->
      Err_invalid_audio_input { message; kind }
  | Model_not_found { message; status; subreason } ->
      Err_model_not_found { message; status; subreason }
  | Invalid_prompt { message } -> Err_invalid_prompt message
  | Inference_hook_denied { message } -> Err_inference_hook_denied message
  | Content_policy_violation { message; status } ->
      Err_content_policy_violation { message; status }
  | Cyber_policy { message; context } ->
      Err_cyber_policy { message; context }
  | Bio_policy { message } -> Err_bio_policy message
  | Misalignment_policy_violation { message; misalignment } ->
      Err_misalignment_policy_violation { message; misalignment }
  | Rate_limit msg -> Err_stream msg
  | Transport msg -> Err_stream msg
  | Transport_policy denied ->
      Err_fatal (network_policy_denied_to_string denied)
  | Refresh_token_failed msg -> Err_refresh_token_failed msg
  | Fatal msg -> Err_fatal msg
  | Protocol err -> err


let map_api_error err = (map_api_error_details err, retry_after_of err)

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
