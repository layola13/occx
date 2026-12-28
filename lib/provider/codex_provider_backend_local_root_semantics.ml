(* Completeness deepening round 7 (2026-12-24): backend-client,
   chatgpt, ollama and lmstudio root-supply semantics the generic
   naming-contract engine (codex_provider_surface_semantics) only
   pinned as computed plans.  Each function transcribes the
   upstream body at baseline 52baeae for the pure decision surface
   of:

   - backend-client/src/client.rs (PathStyle, base-url
     normalization, client construction / mutator plans, header
     assembly order, RequestError / DeleteRequestError wording and
     classification, exec / bootstrap-get retry ladders, decode
     wording, transcribe mime + multipart shape, local-thread
     delete events, voice settings query, share-feedback gate,
     endpoint URLs, and the rate-limit snapshot mapping incl.
     plan-type / reached-kind / window / credits / spend-control
     arms);
   - backend-client/src/client/{analytics,plan_history,profile,
     gateway_organization_messages,statsig,rate_limit_resets,
     chatgpt_turn_cost,task_usage,thread_usage,turn_usage}.rs
     (report routes and query-pair order, 404-as-absent plan
     history, profile invocation kinds, gateway base gate,
     statsig bootstrap plan, reset-credit request shape and
     luna-reserve header, turn-cost visible-total arithmetic,
     task/thread usage batch validation and response validation,
     TaskCredits decimal validation and ordering, api-key
     turn-cost host rewrite and provider-header filtering);
   - backend-client/src/types.rs (consume-code and workspace
     message serde names with unknown fallback, accounts/check
     inventory-completeness ladder and ordering projection,
     government-workspace predicate, malformed-SKU fallback,
     user-settings / windows-reset defaults);
   - chatgpt/src/chatgpt_client.rs (cached-client reuse key,
     get/post auth gates with their distinct wording, URL join,
     header order, timeout application, response classification,
     prepare_client_auth ladder);
   - ollama/src/{url,line_buffer,parser,pull,client,lib}.rs
     (host-root conversion, scanned-prefix line buffer, pull
     event decoding, CLI progress rendering decisions, probe /
     fetch-models / fetch-version / pull-stream / pull-with-
     reporter ladders, ensure_oss_ready and the responses-version
     gate);
   - lmstudio/src/{client,lib}.rs (check-server / load-model /
     fetch-models wording, lms discovery fallback, download
     command plan, ensure_oss_ready ladder).

   Typed functions carry the upstream decision; the *_json
   adapters at the end let the registered surface functions
   delegate here over the JSON boundary used across the provider
   line.  Copy complete first; literals and error wording
   verbatim.  Live effects (HTTP sends, process spawn, stderr
   rendering) stay with their owners; this module is the decision
   logic those owners call. *)

module J = Codex_json

(* ---------- small string helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains needle s =
  let ln = String.length needle and n = String.length s in
  if ln = 0 then true
  else
    let rec go i =
      i + ln <= n && (String.sub s i ln = needle || go (i + 1))
    in
    go 0

(* Rust trim_end_matches(char): strip every trailing occurrence. *)
let trim_end_char c s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

let trim_start_char c s =
  let n = String.length s and i = ref 0 in
  while !i < n && s.[!i] = c do
    incr i
  done;
  String.sub s !i (n - !i)

(* Rust trim_end_matches(&str): strip repeated suffix occurrences. *)
let trim_end_str suffix s =
  let rec go s =
    if ends_with suffix s && String.length s >= String.length suffix then
      go (String.sub s 0 (String.length s - String.length suffix))
    else s
  in
  go s

let trim_ascii s =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'
  in
  let n = String.length s and i = ref 0 and j = ref (String.length s) in
  while !i < n && is_space s.[!i] do
    incr i
  done;
  while !j > !i && is_space s.[!j - 1] do
    decr j
  done;
  String.sub s !i (!j - !i)

let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let is_success_status status = status >= 200 && status < 300

(* http::StatusCode Display: "404 Not Found" shape.  Only the
   codes this surface renders are named; others render bare,
   which is the http crate's shape for unknown codes. *)
let status_display status =
  let reason =
    match status with
    | 200 -> Some "OK"
    | 204 -> Some "No Content"
    | 400 -> Some "Bad Request"
    | 401 -> Some "Unauthorized"
    | 403 -> Some "Forbidden"
    | 404 -> Some "Not Found"
    | 409 -> Some "Conflict"
    | 429 -> Some "Too Many Requests"
    | 500 -> Some "Internal Server Error"
    | 502 -> Some "Bad Gateway"
    | 503 -> Some "Service Unavailable"
    | _ -> None
  in
  match reason with
  | Some reason -> Printf.sprintf "%d %s" status reason
  | None -> string_of_int status

(* HeaderValue::from_str accepts visible ASCII plus obs-text and
   spaces/tabs inside; control bytes and DEL are rejected. *)
let header_value_valid s =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if (code < 32 && c <> '\t') || code = 127 then ok := false)
    s;
  !ok

(* ---------- backend-client/src/client.rs: PathStyle ---------- *)

type path_style = Codex_api | Chatgpt_api

let path_style_from_base_url base_url =
  if contains "/backend-api" base_url then Chatgpt_api else Codex_api

let path_style_prefix = function
  | Codex_api -> "api/codex"
  | Chatgpt_api -> "wham"

let path_style_debug = function
  | Codex_api -> "CodexApi"
  | Chatgpt_api -> "ChatGptApi"

(* with_http: strip every trailing '/', then normalize the two
   ChatGPT hostnames to include /backend-api. *)
let normalize_backend_base_url base_url =
  let base_url = trim_end_char '/' base_url in
  if
    (starts_with "https://chatgpt.com" base_url
    || starts_with "https://chat.openai.com" base_url)
    && not (contains "/backend-api" base_url)
  then base_url ^ "/backend-api"
  else base_url

type backend_client_state = {
  client_base_url : string;
  client_path_style : path_style;
  client_user_agent : string option;
  client_chatgpt_account_id : string option;
  client_chatgpt_account_is_fedramp : bool;
  client_config_server_base_url : string option;
  client_pool : string;
  client_auth : string;
}

let backend_client_debug_fields state =
  [ ("base_url", state.client_base_url);
    ("auth", "<provider>");
    ( "user_agent",
      match state.client_user_agent with
      | Some ua -> "Some(\"" ^ ua ^ "\")"
      | None -> "None" );
    ( "chatgpt_account_id",
      match state.client_chatgpt_account_id with
      | Some id -> "Some(\"" ^ id ^ "\")"
      | None -> "None" );
    ( "chatgpt_account_is_fedramp",
      string_of_bool state.client_chatgpt_account_is_fedramp );
    ("path_style", path_style_debug state.client_path_style) ]
(* Debug is finish_non_exhaustive: config_server_base_url and the
   pool are not rendered. *)

let backend_client_with_http ~base_url ~pool =
  let base_url = normalize_backend_base_url base_url in
  { client_base_url = base_url;
    client_path_style = path_style_from_base_url base_url;
    client_user_agent = None;
    client_chatgpt_account_id = None;
    client_chatgpt_account_is_fedramp = false;
    client_config_server_base_url = None;
    client_pool = pool;
    client_auth = "unauthenticated_auth_provider" }

(* Client::new / new_without_redirects / for_config_endpoint pool
   constructors, all ClientRouteClass::Api. *)
let backend_client_new base_url =
  backend_client_with_http ~base_url
    ~pool:"with_chatgpt_cloudflare_cookies_without_request_logging"

let backend_client_new_without_redirects base_url =
  backend_client_with_http ~base_url
    ~pool:
      "with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging"

let backend_client_for_config_endpoint base_url =
  let client =
    backend_client_with_http ~base_url
      ~pool:"new_without_redirects_or_request_logging"
  in
  (* config_server_base_url keeps the un-normalized input. *)
  { client with client_config_server_base_url = Some base_url }

(* from_auth: new + codex user agent + auth_provider_from_auth. *)
let backend_client_from_auth base_url =
  { (backend_client_new base_url) with
    client_user_agent = Some "get_codex_user_agent";
    client_auth = "auth_provider_from_auth" }

(* from_auth_with_runtime(_without_redirects): runtime_auth_for_url
   first (its error aborts), then ClientAuth::for_auth, then the
   chosen constructor, auth replaced, user agent applied. *)
type from_auth_with_runtime_plan = {
  runtime_url_checked : bool;
  runtime_constructor : string;
  runtime_auth_source : string;
  runtime_user_agent : string;
}

let from_auth_with_runtime_plan ~without_redirects =
  { runtime_url_checked = true;
    runtime_constructor =
      (if without_redirects then "new_without_redirects" else "new");
    runtime_auth_source = "ClientAuth::for_auth";
    runtime_user_agent = "get_codex_user_agent" }

(* with_auth_provider errors for a runtime-bound client
   (set_provider); otherwise replaces the provider. *)
let with_auth_provider_decision ~runtime_bound =
  if runtime_bound then `Error_runtime_bound else `Replaced

(* with_bearer_token: FedRAMP claim OR-ing only when no custom
   config server and a token is present; a JSON data error in the
   claims bails, every other parse failure is an opaque token. *)
type bearer_claims_outcome =
  | Claims_ok of bool (* is_fedramp_account *)
  | Claims_json_data_error
  | Claims_other_error

type bearer_token_decision =
  | Bearer_fedramp_or of bool
  | Bearer_invalid_claims
  | Bearer_unchanged

let bearer_token_decision ~has_config_server ~has_token ~claims =
  if has_config_server || not has_token then Bearer_unchanged
  else
    match claims with
    | Claims_ok fedramp -> Bearer_fedramp_or fedramp
    | Claims_json_data_error -> Bearer_invalid_claims
    | Claims_other_error -> Bearer_unchanged

let invalid_chatgpt_access_token_claims_message =
  "Invalid ChatGPT access token claims"

(* with_user_agent keeps the old value when the new one is not a
   valid header value. *)
let with_user_agent state ua =
  if header_value_valid ua then { state with client_user_agent = Some ua }
  else state

let with_chatgpt_account_id state account_id =
  { state with client_chatgpt_account_id = Some account_id }

let with_fedramp_routing_header state =
  { state with client_chatgpt_account_is_fedramp = true }

let with_path_style state style = { state with client_path_style = style }

(* ---------- headers() / headers_with() order ---------- *)

(* Insert order: user-agent (configured or "codex-cli"), resolved
   auth headers, chatgpt-account-id (only if a valid header
   value), X-OpenAI-Fedramp: true, then validate_headers. *)
let backend_headers_plan state =
  let ua =
    match state.client_user_agent with
    | Some ua -> ua
    | None -> "codex-cli"
  in
  let account =
    match state.client_chatgpt_account_id with
    | Some id when header_value_valid id ->
        [ ("chatgpt-account-id", id) ]
    | _ -> []
  in
  let fedramp =
    if state.client_chatgpt_account_is_fedramp then
      [ ("X-OpenAI-Fedramp", "true") ]
    else []
  in
  ([ ("user-agent", ua) ] @ account @ fedramp, "validate_headers")

(* ---------- RequestError / DeleteRequestError ---------- *)

type request_error =
  | Request_policy of string
  | Request_unexpected_status of {
      error_method : string;
      error_url : string;
      error_status : int;
      error_content_type : string;
      error_body : string;
      error_identity_error_code : string option;
    }
  | Request_other of string

let request_error_status = function
  | Request_unexpected_status { error_status; _ } -> Some error_status
  | Request_policy _ | Request_other _ -> None

(* is_unauthorized excludes runtime-auth denials. *)
let request_error_is_unauthorized ~is_runtime_auth_denial = function
  | Request_unexpected_status { error_status; _ } ->
      error_status = 401 && not is_runtime_auth_denial
  | Request_policy _ | Request_other _ -> false

let request_error_display = function
  | Request_policy denied -> denied
  | Request_unexpected_status
      { error_method; error_url; error_status; error_content_type;
        error_body; _ } ->
      Printf.sprintf "%s %s failed: %s; content-type=%s; body=%s"
        error_method error_url (status_display error_status)
        error_content_type error_body
  | Request_other err -> err

(* source(): only Policy carries a source. *)
let request_error_has_source = function
  | Request_policy _ -> true
  | Request_unexpected_status _ | Request_other _ -> false

(* From<AuthError> / From<HttpError>: Policy stays Policy, every
   other arm (Request/Route/Build/UnsupportedRedirectScheme/
   TooManyRedirects/Timeout) becomes Other. *)
let request_error_from_kind ~is_policy ~display =
  if is_policy then Request_policy display else Request_other display

type delete_request_error =
  | Delete_auth
  | Delete_timeout
  | Delete_transport
  | Delete_unexpected_status of int

(* Receipt failures contain no request data or response body:
   destination and header failures are Auth, a send timeout is
   Timeout, other send failures Transport, 204 is the only
   success status. *)
let delete_request_decision ~destination_ok ~headers_ok ~send_outcome
    ~status =
  if not destination_ok || not headers_ok then Error Delete_auth
  else
    match send_outcome with
    | `Timeout -> Error Delete_timeout
    | `Transport -> Error Delete_transport
    | `Sent ->
        if status = 204 then Ok ()
        else Error (Delete_unexpected_status status)

let local_thread_delete_url base_url =
  base_url ^ "/codex/analytics-events/events"

let local_thread_delete_event_type = "codex_local_thread_delete_event"

(* ---------- exec ladders ---------- *)

(* exec_request: validate_destination, send, content-type header
   or "", body, bail on non-success with the verbatim wording. *)
let exec_request_decision ~method_ ~url ~status ~content_type ~body =
  if is_success_status status then Ok (body, content_type)
  else
    Error
      (Printf.sprintf "%s %s failed: %s; content-type=%s; body=%s" method_
         url (status_display status) content_type body)

(* exec_request_detailed: same, but the failure is the typed
   UnexpectedStatus carrying the identity error code extracted
   from the response debug context. *)
let exec_request_detailed_decision ~method_ ~url ~status ~content_type
    ~body ~identity_error_code =
  if is_success_status status then Ok (body, content_type)
  else
    Error
      (Request_unexpected_status
         { error_method = method_;
           error_url = url;
           error_status = status;
           error_content_type = content_type;
           error_body = body;
           error_identity_error_code = identity_error_code })

(* exec_bootstrap_get: without system-proxy fallback the detailed
   result stands.  With it, the first attempt is bounded to 5s;
   only a connect/timeout/request RouteAwareRequestError wrapped
   in Other, or the elapsed timeout, falls through to a retry
   under RespectSystemProxy.  Every other response returns. *)
type bootstrap_first_outcome =
  | Bootstrap_ok
  | Bootstrap_other_route_error of string (* connect|timeout|request|other *)
  | Bootstrap_unexpected_status
  | Bootstrap_policy
  | Bootstrap_elapsed

type bootstrap_decision =
  | Bootstrap_return_first
  | Bootstrap_retry_respect_system_proxy

let bootstrap_timeout_seconds = 5

let bootstrap_decision ~allows_system_proxy_fallback ~first =
  if not allows_system_proxy_fallback then Bootstrap_return_first
  else
    match first with
    | Bootstrap_elapsed -> Bootstrap_retry_respect_system_proxy
    | Bootstrap_other_route_error kind
      when kind = "connect" || kind = "timeout" || kind = "request" ->
        Bootstrap_retry_respect_system_proxy
    | Bootstrap_ok | Bootstrap_other_route_error _ | Bootstrap_unexpected_status
    | Bootstrap_policy ->
        Bootstrap_return_first

let decode_json_error ~url ~error ~content_type ~body =
  Printf.sprintf "Decode error for %s: %s; content-type=%s; body=%s" url
    error content_type body

(* ---------- transcribe_audio ---------- *)

let transcribe_extension = function
  | "audio/wav" -> Ok "wav"
  | "audio/mpeg" -> Ok "mp3"
  | "audio/mp4" -> Ok "m4a"
  | "audio/webm" -> Ok "webm"
  | "audio/ogg" -> Ok "ogg"
  | _ -> Error "unsupported audio format"

let transcribe_url base_url = base_url ^ "/transcribe"

let transcribe_max_response_bytes = 64 * 1024

let transcribe_multipart ~boundary ~extension ~mime ~bytes =
  Printf.sprintf
    "--%s\r\nContent-Disposition: form-data; name=\"file\"; \
     filename=\"audio.%s\"\r\nContent-Type: %s\r\n\r\n%s\r\n--%s--\r\n"
    boundary extension mime bytes boundary

let transcribe_content_type boundary =
  "multipart/form-data; boundary=" ^ boundary

let transcribe_status_decision status =
  if is_success_status status then Ok () else Error "transcription failed"

(* ---------- voice settings ---------- *)

let voice_settings_query spoken_language =
  ("voice_mode", "wingman")
  ::
  (match spoken_language with
   | Some language -> [ ("spoken_language", language) ]
   | None -> [])

let voice_settings_path = "settings/voices"
let set_voice_path = "settings/account_user_setting"

let set_voice_query voice = [ ("feature", "voice_name"); ("value", voice) ]

(* voice_settings_request: {base}/{path}, validate_destination
   after headers, send errors lose the URL, non-success is
   "HTTP {status}". *)
let voice_settings_url base_url path = base_url ^ "/" ^ path

let voice_settings_status_decision status =
  if is_success_status status then Ok ()
  else Error ("HTTP " ^ status_display status)

(* ---------- share_feedback gate ---------- *)

(* All four must hold: redirect Reject, OpenAI API URL, path ends
   /backend-api/codex, no query, no fragment.  The target joins
   wham/feedback/share onto the model base; only the account
   routing and residency headers are forwarded. *)
let share_feedback_gate ~redirect_reject ~is_openai_api_url ~path
    ~has_query ~has_fragment =
  redirect_reject && is_openai_api_url
  && ends_with "/backend-api/codex" path
  && not has_query && not has_fragment

let share_feedback_path = "wham/feedback/share"

let share_feedback_forwarded_headers =
  [ "x-openai-account-routing-override";
    "x-openai-internal-codex-residency" ]

(* ---------- endpoint URLs (path-style split) ---------- *)

let styled_url state suffix =
  state.client_base_url ^ "/" ^ path_style_prefix state.client_path_style
  ^ "/" ^ suffix

let accounts_check_url state = styled_url state "accounts/check"
let token_usage_profile_url state = styled_url state "profiles/me"

let send_add_credits_nudge_email_url state =
  styled_url state "accounts/send_add_credits_nudge_email"

let workspace_messages_url state = styled_url state "workspace-messages"
let user_settings_url state = styled_url state "settings/user"
let rate_limit_status_url state = styled_url state "usage"

let rate_limit_reset_credits_url state =
  styled_url state "rate-limit-reset-credits"

let consume_rate_limit_reset_credit_url state =
  styled_url state "rate-limit-reset-credits/consume"

let thread_usage_url state = styled_url state "usage/thread_usage/query"
let task_usage_url state = styled_url state "usage/thread_usage/query_v2"

let chatgpt_turn_costs_url state =
  styled_url state "usage/thread-estimates/query"

let statsig_bootstrap_url state = styled_url state "statsig/bootstrap"

(* config_bundle_url: a custom config server wins over path
   style, with exactly one trailing '/' stripped (strip_suffix,
   not trim_end_matches). *)
let config_bundle_url state =
  match state.client_config_server_base_url with
  | Some base_url ->
      let base_url =
        if ends_with "/" base_url then
          String.sub base_url 0 (String.length base_url - 1)
        else base_url
      in
      base_url ^ "/codex/config/bundle"
  | None -> styled_url state "config/bundle"

(* get_accounts_check / get_config_bundle decode failures and
   their verbatim replacements. *)
let invalid_accounts_response_message = "Invalid accounts response."
let invalid_analytics_response_message = "Invalid analytics response."
let invalid_plan_history_response_message = "Invalid plan history response."
let invalid_account_profile_response_message =
  "Invalid account profile response."

let invalid_task_usage_response_message = "Invalid task usage response."
let invalid_thread_usage_response_message = "Invalid thread usage response."

(* get_user_settings revalidates cached responses;
   list_workspace_messages only forbids storing. *)
let user_settings_cache_control = "no-cache, no-store"
let workspace_messages_cache_control = "no-store"
let gateway_messages_cache_control = "no-store"

(* AddCreditsNudgeCreditType serde snake_case names; the request
   body is {"credit_type": <name>} with a JSON content type. *)
type add_credits_nudge_credit_type = Nudge_credits | Nudge_usage_limit

let add_credits_nudge_credit_type_name = function
  | Nudge_credits -> "credits"
  | Nudge_usage_limit -> "usage_limit"

(* ---------- rate-limit snapshot mapping ---------- *)

(* map_plan_type: backend PlanType -> account PlanType.  Edu and
   Education collapse to Edu; Guest / FreeWorkspace / Quorum /
   K12 / Unknown collapse to Unknown; every other variant is
   identity by name. *)
let map_plan_type backend =
  match backend with
  | "free" -> "free"
  | "go" -> "go"
  | "plus" -> "plus"
  | "pro" -> "pro"
  | "prolite" -> "prolite"
  | "pro_max" -> "pro_max"
  | "team" -> "team"
  | "self_serve_business_prolite" -> "self_serve_business_prolite"
  | "self_serve_business_usage_based" -> "self_serve_business_usage_based"
  | "business" -> "business"
  | "ent26" -> "ent26"
  | "hc_consumption" -> "hc_consumption"
  | "law" -> "law"
  | "finserv" -> "finserv"
  | "enterprise_cbp_automation" -> "enterprise_cbp_automation"
  | "enterprise_cbp_usage_based" -> "enterprise_cbp_usage_based"
  | "enterprise" -> "enterprise"
  | "edu" | "education" -> "edu"
  | "edu_plus" -> "edu_plus"
  | "edu_pro" -> "edu_pro"
  | "sci" -> "sci"
  | "sci_plus" -> "sci_plus"
  | "guest" | "free_workspace" | "quorum" | "k12" | "unknown" -> "unknown"
  | other -> other

(* map_rate_limit_reached_type: Unknown kind maps to None. *)
let map_rate_limit_reached_type = function
  | "rate_limit_reached" -> Some "rate_limit_reached"
  | "workspace_owner_credits_depleted" ->
      Some "workspace_owner_credits_depleted"
  | "workspace_member_credits_depleted" ->
      Some "workspace_member_credits_depleted"
  | "workspace_owner_usage_limit_reached" ->
      Some "workspace_owner_usage_limit_reached"
  | "workspace_member_usage_limit_reached" ->
      Some "workspace_member_usage_limit_reached"
  | _ -> None

(* window_minutes_from_seconds: non-positive is None, otherwise
   ceiling division by 60. *)
let window_minutes_from_seconds seconds =
  if seconds <= 0 then None
  else Some (Int64.div (Int64.add (Int64.of_int seconds) 59L) 60L)

type rate_limit_window = {
  window_used_percent : float;
  window_minutes : int64 option;
  window_resets_at : int64 option;
}

(* map_rate_limit_window flattens Option<Option<Box<..>>>; a
   present window always carries resets_at. *)
let map_rate_limit_window = function
  | None -> None
  | Some (used_percent, limit_window_seconds, reset_at) ->
      Some
        { window_used_percent = float_of_int used_percent;
          window_minutes = window_minutes_from_seconds limit_window_seconds;
          window_resets_at = Some (Int64.of_int reset_at) }

type credits_snapshot = {
  credits_has_credits : bool;
  credits_unlimited : bool;
  credits_balance : string option;
}

let map_credits = function
  | None -> None
  | Some (has_credits, unlimited, balance) ->
      Some
        { credits_has_credits = has_credits;
          credits_unlimited = unlimited;
          credits_balance = balance }

type spend_control_unit = Spend_credit | Spend_usd

type individual_limit = {
  limit_unit : spend_control_unit;
  limit_limit : string;
  limit_used : string;
  limit_remaining_percent : int;
  limit_resets_at : int64;
}

(* map_individual_limit: absent unit and "credit" are Credit,
   "usd" is Usd, any other unit drops the whole limit rather
   than mislabeling it. *)
let map_individual_limit ~unit ~limit ~used ~remaining_percent ~reset_at =
  let unit =
    match unit with
    | None | Some "credit" -> Some Spend_credit
    | Some "usd" -> Some Spend_usd
    | Some _ -> None
  in
  match unit with
  | None -> None
  | Some unit ->
      Some
        { limit_unit = unit;
          limit_limit = limit;
          limit_used = used;
          limit_remaining_percent = remaining_percent;
          limit_resets_at = Int64.of_int reset_at }

type rate_limit_snapshot = {
  snapshot_limit_id : string option;
  snapshot_limit_name : string option;
  snapshot_normal_model_slug : string option;
  snapshot_primary : rate_limit_window option;
  snapshot_secondary : rate_limit_window option;
  snapshot_credits : credits_snapshot option;
  snapshot_individual_limit : individual_limit option;
  snapshot_spend_control_reached : bool option;
  snapshot_plan_type : string option;
  snapshot_reached_type : string option;
}

(* make_rate_limit_snapshot: windows only from a present details
   record; spend_control_reached mirrors presence of the
   spend-control record even without an individual limit. *)
let make_rate_limit_snapshot ~limit_id ~limit_name ~primary ~secondary
    ~credits ~individual_limit ~spend_control_reached ~plan_type
    ~reached_type =
  { snapshot_limit_id = limit_id;
    snapshot_limit_name = limit_name;
    snapshot_normal_model_slug = None;
    snapshot_primary = primary;
    snapshot_secondary = secondary;
    snapshot_credits = credits;
    snapshot_individual_limit = individual_limit;
    snapshot_spend_control_reached = spend_control_reached;
    snapshot_plan_type = plan_type;
    snapshot_reached_type = reached_type }

(* make_additional_rate_limit_snapshot: metered_feature is the
   limit id, limit_name the name; credits, spend control and
   reached type are always absent. *)
let make_additional_rate_limit_snapshot ~metered_feature ~limit_name
    ~primary ~secondary ~plan_type =
  make_rate_limit_snapshot ~limit_id:(Some metered_feature)
    ~limit_name:(Some limit_name) ~primary ~secondary ~credits:None
    ~individual_limit:None ~spend_control_reached:None ~plan_type
    ~reached_type:None

(* rate_limit_snapshots_from_payload: the primary "codex"
   snapshot always leads, additional snapshots follow in payload
   order, all sharing the mapped plan type. *)
let rate_limit_snapshots_from_payload ~primary ~additional =
  primary :: additional

(* get_rate_limits: prefer limit_id "codex", else the first
   snapshot (indexing panics on an empty vec upstream; the
   payload path always yields at least the primary). *)
let preferred_rate_limit_snapshot snapshots =
  match
    List.find_opt
      (fun s -> s.snapshot_limit_id = Some "codex")
      snapshots
  with
  | Some snapshot -> Some snapshot
  | None -> ( match snapshots with [] -> None | first :: _ -> Some first)

(* get_rate_limits_for_usage: ordinary_usage_allowed is read from
   the payload before mapping (absence is not permission);
   payload-level additional limits extend the mapped snapshots
   with normal_model_slug attached and the first snapshot's plan
   type. *)
let ordinary_usage_allowed = function
  | None -> None
  | Some allowed -> Some allowed

let attach_normal_model_slug snapshot slug =
  { snapshot with snapshot_normal_model_slug = slug }

(* ---------- rate_limit_resets.rs ---------- *)

let luna_reserve_header = ("x-openai-codex-luna-reserve", "1")

(* supports_luna_reserve is opt-in: only clients that can apply
   Reserve send the header. *)
let rate_limit_status_headers ~supports_luna_reserve =
  if supports_luna_reserve then [ luna_reserve_header ] else []

(* ConsumeRateLimitResetCreditRequest: credit_id is skipped when
   absent, never serialized as null. *)
let consume_reset_credit_body ~redeem_request_id ~credit_id =
  let fields = [ ("redeem_request_id", J.str redeem_request_id) ] in
  let fields =
    match credit_id with
    | Some credit_id -> fields @ [ ("credit_id", J.str credit_id) ]
    | None -> fields
  in
  J.obj fields

(* ---------- analytics.rs ---------- *)

type analytics_report =
  | Report_usage
  | Report_enterprise_tokens
  | Report_credits
  | Report_workspace_credits
  | Report_enterprise_credits of string (* breakdown *)
  | Report_messages
  | Report_plugins of int (* limit, u8 upstream *)
  | Report_skills of int

let analytics_route = function
  | Report_usage -> "usage/daily-token-usage-breakdown"
  | Report_credits -> "usage/credit-usage-events"
  | Report_workspace_credits | Report_enterprise_tokens ->
      "usage/daily-workspace-user-token-usage-breakdown"
  | Report_enterprise_credits _ -> "usage/daily-workspace-user-credit-usage"
  | Report_messages -> "analytics/daily-workspace-usage-counts"
  | Report_plugins _ -> "analytics/daily-plugin-usage-metrics"
  | Report_skills _ -> "analytics/daily-skill-usage-metrics"

(* Query-pair order: Credits gets no date range at all; others
   get start_date/end_date then breakdown (enterprise credits)
   or group_by=day; messages/plugins/skills add
   workspace_user=true; enterprise tokens add breakdown_by=model
   and both modes; plugins/skills add their top limit. *)
let analytics_query_pairs report ~start_date ~end_date =
  let dated =
    match report with
    | Report_credits -> []
    | Report_enterprise_credits breakdown ->
        [ ("start_date", start_date); ("end_date", end_date);
          ("breakdown", breakdown) ]
    | _ ->
        [ ("start_date", start_date); ("end_date", end_date);
          ("group_by", "day") ]
  in
  let workspace_user =
    match report with
    | Report_messages | Report_plugins _ | Report_skills _ ->
        [ ("workspace_user", "true") ]
    | _ -> []
  in
  let extra =
    match report with
    | Report_enterprise_tokens ->
        [ ("breakdown_by", "model"); ("modes", "codex"); ("modes", "work") ]
    | Report_plugins limit -> [ ("top_plugin_limit", string_of_int limit) ]
    | Report_skills limit -> [ ("top_skill_limit", string_of_int limit) ]
    | _ -> []
  in
  dated @ workspace_user @ extra

let analytics_url state report ~start_date ~end_date =
  let base =
    state.client_base_url ^ "/"
    ^ path_style_prefix state.client_path_style
    ^ "/" ^ analytics_route report
  in
  match analytics_query_pairs report ~start_date ~end_date with
  | [] -> base
  | pairs ->
      base ^ "?"
      ^ String.concat "&"
          (List.map (fun (k, v) -> k ^ "=" ^ v) pairs)

(* Response variant per report; usage-shaped reports share the
   Usage variant.  Decode failure is the fixed wording, never
   the untyped billing body. *)
let analytics_response_variant = function
  | Report_usage | Report_enterprise_tokens | Report_workspace_credits ->
      "Usage"
  | Report_credits -> "Credits"
  | Report_enterprise_credits _ -> "EnterpriseCredits"
  | Report_messages -> "Messages"
  | Report_plugins _ -> "Plugins"
  | Report_skills _ -> "Skills"

(* ---------- plan_history.rs ---------- *)

let plan_limit_history_url state =
  styled_url state "usage/plan_limit_history" ^ "?days=7"

(* An undeployed route (404) has no report; every other error
   propagates. *)
let plan_history_decision = function
  | `Ok -> `Report
  | `Status 404 -> `Absent
  | `Status _ | `Other -> `Propagate

(* approximate defaults true; dimension unknown values are
   absorbed so additive server dimensions keep the rest. *)
let plan_limit_approximate_default = true

let plan_limit_dimension = function
  | "thread_source" -> "thread_source"
  | "turn_trigger" -> "turn_trigger"
  | "model" -> "model"
  | "surface" -> "surface"
  | _ -> "unknown"

(* ---------- profile.rs ---------- *)

let profile_invocation_kind = function
  | "plugin" -> "plugin"
  | "skill" -> "skill"
  | _ -> "unknown"

(* ---------- gateway_organization_messages.rs ---------- *)

let gateway_not_configured_message =
  "A management gateway must be configured"

(* The gateway base is the config-server base with every
   trailing '/' trimmed (trim_end_matches, unlike
   config_bundle_url's single strip). *)
let gateway_organization_messages_url = function
  | None -> Error gateway_not_configured_message
  | Some base ->
      Ok (trim_end_char '/' base ^ "/v1/organization-messages")

(* ---------- statsig.rs ---------- *)

let statsig_bootstrap_timeout_seconds = 10

(* Non-success status is the error itself; a payload decode
   failure keeps the status as cause under the context wording.
   The response field is camelCase statsigPayload. *)
let statsig_bootstrap_decision ~status ~payload =
  if not (is_success_status status) then
    Error (status_display status)
  else
    match payload with
    | Some payload -> Ok payload
    | None ->
        Error
          ("Could not read the Statsig bootstrap response: "
          ^ status_display status)

let statsig_bootstrap_response_field = "statsigPayload"

(* StatsigBootstrapContext serializes field-for-field; locale is
   the only optional. *)
let statsig_bootstrap_context_fields =
  [ "target_app"; "stable_id"; "app_version"; "locale"; "system_name";
    "system_version"; "window_type"; "brand_name" ]

(* ---------- chatgpt_turn_cost.rs ---------- *)

(* Older backends omit native USD: the serde default is Some(0);
   an explicit null means unavailable. *)
let legacy_native_usd_micros = Some 0L

(* visible_total_usd_micros: a missing converted estimate hides
   dollar amounts entirely; negatives and overflow are None. *)
let visible_total_usd_micros ~estimated ~native =
  match (estimated, native) with
  | Some converted, Some native ->
      if converted < 0L || native < 0L then None
      else
        let total = Int64.add converted native in
        if total < converted then None else Some total
  | _ -> None

(* TurnCostsRequest always asks for settled response ids;
   threads keep BTreeMap (sorted key) order. *)
let turn_costs_request_body threads =
  J.obj
    [ ( "threads",
        J.arr
          (List.map
             (fun (thread_id, turn_ids) ->
               J.obj
                 [ ("thread_id", J.str thread_id);
                   ("turn_ids", J.arr (List.map J.str turn_ids)) ])
             (List.sort (fun (a, _) (b, _) -> String.compare a b) threads)) );
      ("include_settled_response_ids", J.bool true) ]

(* ---------- task_usage.rs ---------- *)

let task_usage_batch_error =
  "Expected at most 100 disjoint tasks and 1,000 thread IDs."

(* Batch gate: 1..=100 threads, every root/descendant id
   non-blank after trim, at most 512 bytes, globally disjoint,
   at most 1,000 ids total.  Insertion happens during the scan,
   so a duplicate anywhere fails the whole batch. *)
let task_usage_batch_valid threads =
  let count = List.length threads in
  if count = 0 || count > 100 then false
  else
    let seen = ref [] and total = ref 0 and ok = ref true in
    List.iter
      (fun (thread_id, descendant_thread_ids) ->
        List.iter
          (fun id ->
            incr total;
            if
              trim_ascii id = "" || String.length id > 512
              || List.mem id !seen
            then ok := false
            else seen := id :: !seen)
          (thread_id :: descendant_thread_ids))
      threads;
    !ok && !total <= 1000

(* Response gate: every returned thread is a requested root,
   roots do not repeat, and every percentage (thread and group)
   is finite. *)
let task_usage_response_valid ~requested_roots ~returned =
  let seen = ref [] and ok = ref true in
  List.iter
    (fun (thread_id, percentages) ->
      if
        (not (List.mem thread_id requested_roots))
        || List.mem thread_id !seen
        || List.exists
             (fun value ->
               match value with
               | None -> false
               | Some value -> value <> value || value = infinity
                               || value = neg_infinity)
             percentages
      then ok := false
      else seen := thread_id :: !seen)
    returned;
  !ok

(* percentage(): absent stays absent; a present number must be
   finite, else "Invalid task percentage." *)
let task_percentage = function
  | None -> Ok None
  | Some value ->
      if value = value && value <> infinity && value <> neg_infinity then
        Ok (Some value)
      else Error "Invalid task percentage."

let task_usage_status_name = function
  | "available" -> Some "available"
  | "partial" -> Some "partial"
  | "unavailable" -> Some "unavailable"
  | _ -> None

(* TaskCredits: decimal strings keep every backend digit.
   Validation: at most 128 bytes, mantissa (before e/E, sign
   stripped) non-empty with at least one digit and only digits
   or '.', the whole string parses as f64, and the exponent
   parses as i32. *)
let task_credits_valid value =
  let split_exponent s =
    let n = String.length s in
    let rec find i =
      if i >= n then None
      else if s.[i] = 'e' || s.[i] = 'E' then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> (s, "0")
    | Some i ->
        (String.sub s 0 i, String.sub s (i + 1) (n - i - 1))
  in
  let mantissa_raw, exponent = split_exponent value in
  let mantissa =
    let s = mantissa_raw in
    let i = ref 0 in
    while !i < String.length s && (s.[!i] = '-' || s.[!i] = '+') do
      incr i
    done;
    String.sub s !i (String.length s - !i)
  in
  let has_digit = ref false and chars_ok = ref true in
  String.iter
    (fun c ->
      if c >= '0' && c <= '9' then has_digit := true
      else if c <> '.' then chars_ok := false)
    mantissa;
  let exponent_ok =
    match int_of_string_opt exponent with
    | Some e -> e >= -2147483648 && e <= 2147483647
    | None -> false
  in
  String.length value <= 128 && mantissa <> "" && !has_digit && !chars_ok
  && float_of_string_opt value <> None && exponent_ok

let invalid_decimal_credits_message = "Invalid decimal credits."

(* parts(): (negative-and-nonzero, power, significant digits)
   where power = exponent - fraction_len + digits_len. *)
let task_credits_parts value =
  let mantissa, exponent =
    let n = String.length value in
    let rec find i =
      if i >= n then None
      else if value.[i] = 'e' || value.[i] = 'E' then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> (value, "0")
    | Some i -> (String.sub value 0 i, String.sub value (i + 1) (n - i - 1))
  in
  let negative = starts_with "-" mantissa in
  let unsigned =
    let i = ref 0 in
    while
      !i < String.length mantissa
      && (mantissa.[!i] = '-' || mantissa.[!i] = '+')
    do
      incr i
    done;
    String.sub mantissa !i (String.length mantissa - !i)
  in
  let fraction_len =
    match String.index_opt unsigned '.' with
    | None -> 0
    | Some i -> String.length unsigned - i - 1
  in
  let digits =
    let buf = Buffer.create (String.length unsigned) in
    String.iter (fun c -> if c <> '.' then Buffer.add_char buf c) unsigned;
    trim_start_char '0' (Buffer.contents buf)
  in
  let exponent_value =
    match int_of_string_opt exponent with Some e -> e | None -> 0
  in
  let power = exponent_value - fraction_len + String.length digits in
  (negative && digits <> "", power, digits)

(* Ord: sign first (other_negative vs negative), then magnitude
   by power and zero-padded digit comparison, reversed for
   negatives.  Equality is ordering equality, so "1.0" = "1". *)
let task_credits_compare a b =
  let negative, power, digits = task_credits_parts a in
  let other_negative, other_power, other_digits = task_credits_parts b in
  let magnitude =
    match (digits = "", other_digits = "") with
    | true, true -> 0
    | true, false -> -1
    | false, true -> 1
    | false, false ->
        if power <> other_power then compare power other_power
        else
          let width = max (String.length digits) (String.length other_digits) in
          let pad s =
            s ^ String.make (width - String.length s) '0'
          in
          String.compare (pad digits) (pad other_digits)
  in
  let sign_order = compare other_negative negative in
  if sign_order <> 0 then sign_order
  else if negative then -magnitude
  else magnitude

(* ---------- thread_usage.rs ---------- *)

let thread_usage_batch_error = "expected 1–100 distinct thread IDs"
let thread_usage_unexpected_error = "thread usage returned unexpected threads"

let thread_usage_omitted_error =
  "thread usage response omitted requested thread"

(* 1..=100 distinct ids. *)
let thread_usage_batch_valid thread_ids =
  let count = List.length thread_ids in
  count >= 1 && count <= 100
  && List.length (List.sort_uniq String.compare thread_ids) = count

(* Returned rows must all be requested and unrepeated; rows
   without an estimate are dropped (unavailable, not zero), and
   absent groups default to empty. *)
let thread_usage_filter ~requested ~rows =
  let seen = ref [] and ok = ref true in
  List.iter
    (fun (thread_id, _) ->
      if (not (List.mem thread_id requested)) || List.mem thread_id !seen
      then ok := false
      else seen := thread_id :: !seen)
    rows;
  if not !ok then Error thread_usage_unexpected_error
  else
    Ok
      (List.filter_map
         (fun (thread_id, estimate) ->
           match estimate with
           | None -> None
           | Some estimate -> Some (thread_id, estimate))
         rows)

(* get_thread_usage finds the one row or errors omitted. *)
let thread_usage_find ~thread_id rows =
  match List.find_opt (fun (id, _) -> id = thread_id) rows with
  | Some row -> Ok row
  | None -> Error thread_usage_omitted_error

(* ---------- turn_usage.rs (api-key turn costs) ---------- *)

let api_key_turn_cost_status = function
  | "pending" -> Some "pending"
  | "priced" -> Some "priced"
  | _ -> None

(* Host rewrite: chatgpt.com / chat.openai.com move to
   api.chatgpt.com, staging likewise; every other host keeps
   its own.  Path is replaced, query and fragment cleared. *)
let api_key_turn_cost_analytics_host = function
  | Some ("chatgpt.com" | "chat.openai.com") -> Some "api.chatgpt.com"
  | Some "chatgpt-staging.com" -> Some "api.chatgpt-staging.com"
  | _ -> None

let api_key_turn_cost_path = "/v1/analytics/codex/turn-costs"

(* Only organization/project provider headers are forwarded,
   matched case-insensitively. *)
let api_key_provider_scope_headers headers =
  List.filter
    (fun (name, _) ->
      eq_ignore_ascii_case name "openai-organization"
      || eq_ignore_ascii_case name "openai-project")
    headers

(* ---------- types.rs ---------- *)

let consume_reset_credit_code = function
  | "reset" -> Some "reset"
  | "nothing_to_reset" -> Some "nothing_to_reset"
  | "no_credit" -> Some "no_credit"
  | "already_redeemed" -> Some "already_redeemed"
  | _ -> None

(* windows_reset defaults 0 when absent. *)
let consume_windows_reset_default = 0L

let workspace_message_type = function
  | "headline" -> "headline"
  | "announcement" -> "announcement"
  | _ -> "unknown"

(* CodexWorkspaceMessagesResponse.messages defaults empty;
   CodexUserSettingsResponse.commit_attribution_enabled
   defaults false. *)
let workspace_messages_default_count = 0
let user_settings_commit_attribution_default = false

(* AccountEntry defaults: deactivated / fedramp-compliant false,
   structure "". *)
let account_entry_defaults = (false, false, "")

(* is_government_workspace: flag or the gov origin exactly. *)
let is_government_workspace ~is_fedramp_compliant ~workspace_backend_origin =
  is_fedramp_compliant
  || workspace_backend_origin = Some "https://gov.chatgpt.com"

(* deserialize_workspace_sku: malformed SKU metadata becomes
   None instead of invalidating the account. *)
let workspace_sku_of_parse = function
  | Ok plan -> Some plan
  | Error _ -> None

(* AccountsCheckResponse inventory completeness.  The list form
   is always complete.  The map form is complete only when the
   ordering has no duplicates, every entry has an id other than
   "default", each key is "default" or its own id, every id is
   itself a map key, every id is ordered, and every ordered id
   is a non-"default" map key. *)
type accounts_form =
  | Accounts_list
  | Accounts_map of (string * string option) list (* key, account_id *)

let accounts_inventory_complete ~form ~account_ordering =
  match form with
  | Accounts_list -> true
  | Accounts_map accounts ->
      let ordered = account_ordering in
      let no_dup_ordering =
        List.length (List.sort_uniq String.compare ordered)
        = List.length ordered
      in
      let keys = List.map fst accounts in
      let entries_ok =
        List.for_all
          (fun (key, account_id) ->
            match account_id with
            | None -> false
            | Some id ->
                (key = "default" || key = id)
                && id <> "default" && List.mem id keys
                && List.mem id ordered)
          accounts
      in
      let ordering_ok =
        List.for_all
          (fun id -> id <> "default" && List.mem id keys)
          ordered
      in
      no_dup_ordering && entries_ok && ordering_ok

(* Map-form projection: accounts follow account_ordering, each
   key consumed once, entries without an account_id dropped. *)
let accounts_map_projection ~accounts ~account_ordering =
  let remaining = ref accounts in
  List.filter_map
    (fun account_id ->
      match List.assoc_opt account_id !remaining with
      | None -> None
      | Some entry_id ->
          remaining :=
            List.filter (fun (key, _) -> key <> account_id) !remaining;
          entry_id)
    account_ordering

(* ---------- chatgpt/src/chatgpt_client.rs ---------- *)

let oai_product_sku_header = "OAI-Product-Sku"
let codex_product_sku = "codex"

(* Cached client reuse: same factory and same residency header
   bytes; a poisoned lock is recovered, never propagated. *)
let chatgpt_client_cache_reuse ~cached_factory ~factory ~cached_residency
    ~residency =
  cached_factory = factory && cached_residency = residency

(* Auth gates.  Note the wording split upstream: GET says
   "re-run `codex login`" with backticks, POST without. *)
let chatgpt_backend_auth_error =
  "ChatGPT backend requests require Codex backend auth"

let chatgpt_account_id_error_get =
  "ChatGPT account ID not available, please re-run `codex login`"

let chatgpt_account_id_error_post =
  "ChatGPT account ID not available, please re-run codex login"

let chatgpt_request_gate ~is_post ~uses_codex_backend ~has_account_id =
  if not uses_codex_backend then Error chatgpt_backend_auth_error
  else if not has_account_id then
    Error
      (if is_post then chatgpt_account_id_error_post
       else chatgpt_account_id_error_get)
  else Ok ()

let chatgpt_request_url ~chatgpt_base_url ~path =
  trim_end_char '/' chatgpt_base_url ^ "/" ^ trim_start_char '/' path

(* Header order: default headers, auth headers, product SKU
   (GET always "codex", POST the caller's), JSON content type.
   GET applies the timeout only when present; POST always. *)
let chatgpt_request_headers ~product_sku =
  [ (oai_product_sku_header, product_sku);
    ("Content-Type", "application/json") ]

let chatgpt_get_product_sku = codex_product_sku

(* Response classification: success parses JSON ("Failed to
   parse JSON response"), failure bails with status and body
   (body defaults empty when unreadable); send failure is
   "Failed to send request". *)
let chatgpt_response_decision ~status ~body =
  if is_success_status status then Ok body
  else
    Error
      (Printf.sprintf "Request failed with status %s: %s"
         (status_display status) body)

let chatgpt_send_error_context = "Failed to send request"
let chatgpt_parse_error_context = "Failed to parse JSON response"

(* prepare_client_auth: runtime presence validates the
   destination first, then auth_provider_for_request with empty
   headers, then bind_http_client_factory, then the cached
   chatgpt client. *)
let prepare_client_auth_steps ~has_runtime =
  (if has_runtime then [ "validate_runtime_destination" ] else [])
  @ [ "auth_provider_for_request"; "bind_http_client_factory";
      "chatgpt_client" ]

(* ---------- ollama/src/url.rs ---------- *)

let ollama_is_openai_compatible_base_url base_url =
  ends_with "/v1" (trim_end_char '/' base_url)

(* base_url_to_host_root: trim trailing '/', strip a trailing
   "/v1" (repeated, trim_end_matches) and any '/' that exposes. *)
let ollama_base_url_to_host_root base_url =
  let trimmed = trim_end_char '/' base_url in
  if ends_with "/v1" trimmed then
    trim_end_char '/' (trim_end_str "/v1" trimmed)
  else trimmed

(* ---------- ollama/src/line_buffer.rs ---------- *)

type line_buffer = { mutable buffer_bytes : string; mutable scanned_len : int }

let line_buffer_new () = { buffer_bytes = ""; scanned_len = 0 }

let line_buffer_extend buffer bytes =
  buffer.buffer_bytes <- buffer.buffer_bytes ^ bytes

(* take_line scans only past scanned_len; no newline records the
   whole buffer as scanned, a found line includes its '\n' and
   resets scanned_len to 0. *)
let line_buffer_take_line buffer =
  let bytes = buffer.buffer_bytes in
  let n = String.length bytes in
  let rec find i =
    if i >= n then None else if bytes.[i] = '\n' then Some i else find (i + 1)
  in
  match find buffer.scanned_len with
  | None ->
      buffer.scanned_len <- n;
      None
  | Some newline_index ->
      let line = String.sub bytes 0 (newline_index + 1) in
      buffer.buffer_bytes <-
        String.sub bytes (newline_index + 1) (n - newline_index - 1);
      buffer.scanned_len <- 0;
      Some line
(* ---------- ollama/src/parser.rs + pull.rs events ---------- *)
type pull_event =
  | Pull_status of string
  | Pull_chunk_progress of {
      progress_digest : string;
      progress_total : int64 option;
      progress_completed : int64 option;
    }
  | Pull_success
  | Pull_error of string
(* pull_events_from_value: status first (success also emits
   Success), then chunk progress when total or completed is
   present, digest defaulting "". *)
let pull_events_from_value ~status ~digest ~total ~completed =
  let status_events =
    match status with
    | None -> []
    | Some status ->
        Pull_status status
        :: (if status = "success" then [ Pull_success ] else [])
  in
  let progress_events =
    if total = None && completed = None then []
    else
      [ Pull_chunk_progress
          { progress_digest = (match digest with Some d -> d | None -> "");
            progress_total = total;
            progress_completed = completed } ]
  in
  status_events @ progress_events
(* CliProgressReporter decisions.  Status: "pulling manifest"
   (case-insensitive) is suppressed; other statuses render
   "\r{status}" padded to the previous line length.  Error is
   rendered by the caller, never here.  Success is one newline.
   TuiProgressReporter delegates to the CLI reporter verbatim. *)
type cli_reporter_state = {
  reporter_printed_header : bool;
  reporter_last_line_len : int;
  reporter_last_completed_sum : int64;
  reporter_totals_by_digest : (string * (int64 * int64)) list;
}
let cli_reporter_new =
  { reporter_printed_header = false;
    reporter_last_line_len = 0;
    reporter_last_completed_sum = 0L;
    reporter_totals_by_digest = [] }
let cli_status_render state status =
  if eq_ignore_ascii_case status "pulling manifest" then (state, None)
  else
    let pad = max 0 (state.reporter_last_line_len - String.length status) in
    ( { state with reporter_last_line_len = String.length status },
      Some ("\r" ^ status ^ String.make pad ' ') )
(* Chunk progress updates the per-digest (total, completed)
   pair field-wise, then sums; nothing renders until the summed
   total is positive.  The first positive render clears the
   line and prints the GB header once; speed uses dt clamped to
   at least 0.001s and saturating completed delta. *)
let cli_progress_update state ~digest ~total ~completed =
  let existing =
    match List.assoc_opt digest state.reporter_totals_by_digest with
    | Some pair -> pair
    | None -> (0L, 0L)
  in
  let updated =
    ( (match total with Some t -> t | None -> fst existing),
      match completed with Some c -> c | None -> snd existing )
  in
  let totals =
    (digest, updated)
    :: List.filter (fun (d, _) -> d <> digest) state.reporter_totals_by_digest
  in
  let sum_total, sum_completed =
    List.fold_left
      (fun (t, c) (_, (dt, dc)) -> (Int64.add t dt, Int64.add c dc))
      (0L, 0L) totals
  in
  ({ state with reporter_totals_by_digest = totals }, sum_total, sum_completed)
let gib = 1024.0 *. 1024.0 *. 1024.0
let cli_progress_header sum_total =
  Printf.sprintf "\r\x1b[2KDownloading model: total %.2f GB\n"
    (Int64.to_float sum_total /. gib)
let cli_progress_line ~sum_total ~sum_completed ~last_completed_sum ~dt =
  let dt = max dt 0.001 in
  let dbytes =
    Int64.to_float
      (if sum_completed >= last_completed_sum then
         Int64.sub sum_completed last_completed_sum
       else 0L)
  in
  let speed_mb_s = dbytes /. (1024.0 *. 1024.0) /. dt in
  let done_gb = Int64.to_float sum_completed /. gib in
  let total_gb = Int64.to_float sum_total /. gib in
  let pct = Int64.to_float sum_completed *. 100.0 /. Int64.to_float sum_total in
  Printf.sprintf "%.2f/%.2f GB (%.1f%%) %.1f MB/s" done_gb total_gb pct
    speed_mb_s
let cli_event_render_kind = function
  | Pull_status _ -> "status"
  | Pull_chunk_progress _ -> "chunk_progress"
  | Pull_error _ -> "caller_renders"
  | Pull_success -> "newline"
(* ---------- ollama/src/client.rs ---------- *)
let ollama_connection_error =
  "No running Ollama server detected. Start it with: `ollama serve` \
   (after installing). Install instructions: \
   https://github.com/ollama/ollama?tab=readme-ov-file#ollama"
let ollama_connection_timeout_seconds = 5
(* connect: OpenAI-compat detection and host root from the base
   url, pool with connect timeout + legacy custom-CA fallback,
   ClientRouteClass::Other, then probe. *)
let ollama_connect_plan base_url =
  ( ollama_is_openai_compatible_base_url base_url,
    ollama_base_url_to_host_root base_url,
    "with_connect_timeout+with_legacy_custom_ca_fallback" )
let ollama_probe_url ~uses_openai_compat ~host_root =
  trim_end_char '/' host_root
  ^ if uses_openai_compat then "/v1/models" else "/api/tags"
(* Probe failure split: a route error surfaces itself, every
   other send error and every non-success status is the
   connection error wording. *)
let ollama_probe_decision ~send_outcome ~status =
  match send_outcome with
  | `Route_error message -> Error message
  | `Other_error -> Error ollama_connection_error
  | `Sent ->
      if is_success_status status then Ok ()
      else Error ollama_connection_error
let ollama_tags_url host_root = trim_end_char '/' host_root ^ "/api/tags"
let ollama_version_url host_root = trim_end_char '/' host_root ^ "/api/version"
let ollama_pull_url host_root = trim_end_char '/' host_root ^ "/api/pull"
(* fetch_models: non-success is an empty list, not an error;
   names come from models[].name, non-strings skipped, a
   missing/non-array models field is empty. *)
let ollama_fetch_models_decision ~status ~names =
  if is_success_status status then names else []
(* fetch_version: non-success, missing version, and unparsable
   version are all None; the string is trimmed and leading 'v'
   characters stripped before semver parsing. *)
let ollama_version_normalize version =
  trim_start_char 'v' (trim_ascii version)
let ollama_parse_version version =
  let normalized = ollama_version_normalize version in
  match String.split_on_char '.' normalized with
  | [ major; minor; patch ] -> (
      let patch_core =
        match String.index_opt patch '-' with
        | Some i -> String.sub patch 0 i
        | None -> (
            match String.index_opt patch '+' with
            | Some i -> String.sub patch 0 i
            | None -> patch)
      in
      match
        ( int_of_string_opt major,
          int_of_string_opt minor,
          int_of_string_opt patch_core )
      with
      | Some major, Some minor, Some patch
        when major >= 0 && minor >= 0 && patch >= 0 ->
          Some (major, minor, patch)
      | _ -> None)
  | _ -> None
let ollama_fetch_version_decision ~status ~version =
  if not (is_success_status status) then None
  else match version with None -> None | Some v -> ollama_parse_version v
(* pull_model_stream: POST {"model": model, "stream": true};
   non-success is "failed to start pull: HTTP {status}". *)
let ollama_pull_body model =
  J.obj [ ("model", J.str model); ("stream", J.bool true) ]
let ollama_pull_start_decision status =
  if is_success_status status then Ok ()
  else Error ("failed to start pull: HTTP " ^ status_display status)
(* Stream line handling: invalid UTF-8, blank lines, and
   unparsable JSON are skipped; parsed events yield in order,
   then an error field yields Error and ends the stream, then
   status success yields Success (again) and ends it.  A chunk
   error ends the stream silently. *)
type pull_line_decision =
  | Pull_line_skip
  | Pull_line_events of pull_event list
  | Pull_line_error_end of string
  | Pull_line_success_end of pull_event list
let pull_line_decision ~text ~parsed =
  let text = trim_ascii text in
  if text = "" then Pull_line_skip
  else
    match parsed with
    | None -> Pull_line_skip
    | Some (status, digest, total, completed, error) -> (
        let events =
          pull_events_from_value ~status ~digest ~total ~completed
        in
        match error with
        | Some message -> Pull_line_error_end message
        | None ->
            if status = Some "success" then Pull_line_success_end events
            else Pull_line_events events)
(* pull_with_reporter: announce, then Success returns, Error is
   "Pull failed: {err}" (Ollama answers 200 with stream errors),
   stream exhaustion is the unexpected-end wording. *)
let ollama_pull_announce model = "Pulling model " ^ model ^ "..."
let ollama_pull_outcome = function
  | `Success -> Ok ()
  | `Error message -> Error ("Pull failed: " ^ message)
  | `Exhausted -> Error "Pull stream ended unexpectedly without success."
(* ---------- ollama/src/lib.rs ---------- *)
let ollama_default_oss_model = "gpt-oss:20b"
let ollama_min_responses_version = (0, 13, 4)
(* supports_responses: the dev 0.0.0 build always qualifies. *)
let ollama_supports_responses version =
  version = (0, 0, 0) || version >= ollama_min_responses_version
(* ensure_responses_supported: a missing version is Ok; too old
   renders both versions. *)
let ollama_ensure_responses_supported = function
  | None -> Ok ()
  | Some version ->
      if ollama_supports_responses version then Ok ()
      else
        let major, minor, patch = version in
        Error
          (Printf.sprintf
             "Ollama %d.%d.%d is too old. Codex requires Ollama 0.13.4 or \
              newer."
             major minor patch)
(* ensure_oss_ready: default model, pull only when absent from
   the fetched list, a fetch failure warns and still succeeds. *)
type oss_ready_decision = Oss_pull | Oss_present | Oss_warn_and_proceed
let ollama_ensure_oss_decision ~model ~fetch_outcome =
  let _model = match model with Some m -> m | None -> ollama_default_oss_model in
  match fetch_outcome with
  | `Fetch_error -> Oss_warn_and_proceed
  | `Models models ->
      if List.mem _model models then Oss_present else Oss_pull
let ollama_fetch_models_warn error =
  "Failed to query local models from Ollama: " ^ error ^ "."
(* ---------- lmstudio/src/client.rs + lib.rs ---------- *)
let lmstudio_connection_error =
  "LM Studio is not responding. Install from \
   https://lmstudio.ai/download and run 'lms server start'."
let lmstudio_connection_timeout_seconds = 5
let lmstudio_default_oss_model = "openai/gpt-oss-20b"
let lmstudio_models_url base_url = trim_end_char '/' base_url ^ "/models"
let lmstudio_responses_url base_url = trim_end_char '/' base_url ^ "/responses"
(* check_server: success Ok; non-success names the status before
   the connection wording; a send failure is the wording alone.
   Connect uses the connect timeout only, so a slow response
   after connecting still passes. *)
let lmstudio_check_server_decision ~send_outcome ~status =
  match send_outcome with
  | `Send_error -> Error lmstudio_connection_error
  | `Sent ->
      if is_success_status status then Ok ()
      else
        Error
          (Printf.sprintf "Server returned error: %s %s"
             (status_display status) lmstudio_connection_error)
(* load_model: an empty responses request capped at one output
   token; wording splits send failure from non-success. *)
let lmstudio_load_model_body model =
  J.obj
    [ ("model", J.str model); ("input", J.str "");
      ("max_output_tokens", J.int 1) ]
let lmstudio_load_model_decision ~send_outcome ~status =
  match send_outcome with
  | `Send_error message -> Error ("Request failed: " ^ message)
  | `Sent ->
      if is_success_status status then Ok ()
      else Error ("Failed to load model: " ^ status_display status)
let lmstudio_loaded_log model = "Successfully loaded model '" ^ model ^ "'"
(* fetch_models: ids from data[].id; a missing data array is
   InvalidData wording, JSON failure wraps the parse error,
   non-success names the status. *)
let lmstudio_fetch_models_decision ~send_outcome ~status ~data_ids =
  match send_outcome with
  | `Send_error message -> Error ("Request failed: " ^ message)
  | `Sent ->
      if not (is_success_status status) then
        Error ("Failed to fetch models: " ^ status_display status)
      else
        match data_ids with
        | None -> Error "No 'data' array in response"
        | Some ids -> Ok ids
let lmstudio_json_parse_error error = "JSON parse error: " ^ error
(* find_lms: PATH first ("lms"), then the home fallback
   (.exe on Windows), else NotFound wording. *)
let lmstudio_find_lms_decision ~in_path ~home ~is_windows ~fallback_exists =
  if in_path then Ok "lms"
  else
    let fallback =
      home ^ "/.lmstudio/bin/lms" ^ if is_windows then ".exe" else ""
    in
    if fallback_exists then Ok fallback
    else
      Error
        "LM Studio not found. Please install LM Studio from \
         https://lmstudio.ai/"
(* download_model: `lms get --yes {model}`, stdout inherited,
   stderr null; spawn failure and non-zero exit wordings, exit
   code -1 when the process died by signal. *)
let lmstudio_download_args model = [ "get"; "--yes"; model ]
let lmstudio_downloading_line model = "Downloading model: " ^ model
let lmstudio_download_decision ~lms ~model ~spawn_outcome ~exit_code =
  match spawn_outcome with
  | `Spawn_error message ->
      Error
        (Printf.sprintf "Failed to execute '%s get --yes %s': %s" lms model
           message)
  | `Ran ->
      let code = match exit_code with Some code -> code | None -> -1 in
      if code = 0 then Ok ()
      else
        Error
          (Printf.sprintf "Model download failed with exit code: %d" code)
(* ensure_oss_ready (LM Studio): connect failure propagates
   (unlike Ollama), a missing model downloads, a fetch failure
   warns, and the load always spawns in the background. *)
type lmstudio_oss_decision =
  | Lmstudio_oss_connect_error
  | Lmstudio_oss_download_then_load
  | Lmstudio_oss_load_only
  | Lmstudio_oss_warn_then_load
let lmstudio_ensure_oss_decision ~model ~connect_ok ~fetch_outcome =
  let model =
    match model with Some m -> m | None -> lmstudio_default_oss_model
  in
  if not connect_ok then Lmstudio_oss_connect_error
  else
    match fetch_outcome with
    | `Fetch_error -> Lmstudio_oss_warn_then_load
    | `Models models ->
        if List.mem model models then Lmstudio_oss_load_only
        else Lmstudio_oss_download_then_load
let lmstudio_fetch_models_warn error =
  "Failed to query local models from LM Studio: " ^ error ^ "."
let lmstudio_load_failure_warn ~model ~error =
  "Failed to load model " ^ model ^ ": " ^ error
(* ---------- JSON adapters for registered surface functions ---------- *)
let string_of_json = function J.Str s -> Some s | _ -> None
let strings_of_json = function
  | J.Arr xs -> List.filter_map string_of_json xs
  | _ -> []
let default_backend_state = backend_client_new "https://chatgpt.com"
let path_style_json style =
  J.obj
    [ ("path_style", J.str (path_style_debug style));
      ("prefix", J.str (path_style_prefix style)) ]
let from_base_url_json base_url =
  match string_of_json base_url with
  | Some base_url -> path_style_json (path_style_from_base_url base_url)
  | None -> path_style_json Codex_api
let endpoint_plan_json ~method_ ~url ~extra =
  J.obj
    ([ ("method", J.str method_); ("url", J.str url) ] @ extra)
let get_rate_limits_many_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(rate_limit_status_url default_backend_state)
    ~extra:[ ("supports_luna_reserve", J.bool false) ]

let get_voice_settings_json spoken_language =
  let language = string_of_json spoken_language in
  endpoint_plan_json ~method_:"GET"
    ~url:(voice_settings_url default_backend_state.client_base_url
            voice_settings_path)
    ~extra:
      [ ( "query",
          J.arr
            (List.map
               (fun (k, v) -> J.arr [ J.str k; J.str v ])
               (voice_settings_query language)) ) ]

let get_accounts_check_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(accounts_check_url default_backend_state)
    ~extra:[ ("bootstrap_get", J.bool true);
             ("invalid_response", J.str invalid_accounts_response_message) ]

let get_token_usage_profile_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(token_usage_profile_url default_backend_state) ~extra:[]

let get_config_bundle_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(config_bundle_url default_backend_state)
    ~extra:[ ("bootstrap_get", J.bool true) ]

let get_user_settings_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(user_settings_url default_backend_state)
    ~extra:[ ("cache_control", J.str user_settings_cache_control) ]

let list_workspace_messages_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(workspace_messages_url default_backend_state)
    ~extra:[ ("cache_control", J.str workspace_messages_cache_control) ]

let get_account_analytics_json ~report ~start_date ~end_date =
  let report_name =
    match string_of_json report with Some name -> name | None -> "usage"
  in
  let report =
    match report_name with
    | "credits" -> Report_credits
    | "enterprise_tokens" -> Report_enterprise_tokens
    | "workspace_credits" -> Report_workspace_credits
    | "messages" -> Report_messages
    | "plugins" -> Report_plugins 0
    | "skills" -> Report_skills 0
    | "enterprise_credits" -> Report_enterprise_credits ""
    | _ -> Report_usage
  in
  let start_date =
    match string_of_json start_date with Some d -> d | None -> ""
  in
  let end_date = match string_of_json end_date with Some d -> d | None -> "" in
  endpoint_plan_json ~method_:"GET"
    ~url:(analytics_url default_backend_state report ~start_date ~end_date)
    ~extra:
      [ ("response_variant", J.str (analytics_response_variant report));
        ("invalid_response", J.str invalid_analytics_response_message) ]

let query_chatgpt_turn_costs_json threads =
  endpoint_plan_json ~method_:"POST"
    ~url:(chatgpt_turn_costs_url default_backend_state)
    ~extra:[ ("threads", threads);
             ("include_settled_response_ids", J.bool true) ]

let get_gateway_organization_messages_json () =
  match
    gateway_organization_messages_url
      default_backend_state.client_config_server_base_url
  with
  | Error message -> J.obj [ ("error", J.str message) ]
  | Ok url ->
      endpoint_plan_json ~method_:"GET" ~url
        ~extra:[ ("cache_control", J.str gateway_messages_cache_control) ]

let get_plan_limit_history_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(plan_limit_history_url default_backend_state)
    ~extra:[ ("absent_on_status", J.int 404);
             ("invalid_response", J.str invalid_plan_history_response_message) ]

let get_account_profile_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(token_usage_profile_url default_backend_state)
    ~extra:
      [ ("invalid_response", J.str invalid_account_profile_response_message) ]

let get_rate_limits_with_reset_credits_json ~supports_luna_reserve =
  endpoint_plan_json ~method_:"GET"
    ~url:(rate_limit_status_url default_backend_state)
    ~extra:
      [ ("supports_luna_reserve", J.bool supports_luna_reserve);
        ( "headers",
          J.arr
            (List.map
               (fun (k, v) -> J.arr [ J.str k; J.str v ])
               (rate_limit_status_headers ~supports_luna_reserve)) ) ]

let list_rate_limit_reset_credits_json () =
  endpoint_plan_json ~method_:"GET"
    ~url:(rate_limit_reset_credits_url default_backend_state) ~extra:[]

let consume_rate_limit_reset_credit_json ~redeem_request_id ~credit_id =
  let redeem_request_id =
    match string_of_json redeem_request_id with Some id -> id | None -> ""
  in
  endpoint_plan_json ~method_:"POST"
    ~url:(consume_rate_limit_reset_credit_url default_backend_state)
    ~extra:
      [ ( "body",
          consume_reset_credit_body ~redeem_request_id
            ~credit_id:(string_of_json credit_id) );
        ("content_type", J.str "application/json") ]

let get_task_usage_json threads =
  endpoint_plan_json ~method_:"POST"
    ~url:(task_usage_url default_backend_state)
    ~extra:[ ("threads", threads);
             ("batch_error", J.str task_usage_batch_error);
             ("invalid_response", J.str invalid_task_usage_response_message) ]

let get_threads_usage_json thread_ids =
  let ids = strings_of_json thread_ids in
  J.obj
    [ ("method", J.str "POST");
      ("url", J.str (thread_usage_url default_backend_state));
      ("batch_valid", J.bool (thread_usage_batch_valid ids));
      ("batch_error", J.str thread_usage_batch_error) ]

let query_api_key_turn_costs_json ~turn_ids ~provider_headers =
  let _ = provider_headers in
  endpoint_plan_json ~method_:"POST" ~url:api_key_turn_cost_path
    ~extra:[ ("turn_ids", turn_ids);
             ( "forwarded_headers",
               J.arr [ J.str "openai-organization"; J.str "openai-project" ] )
           ]

let query_api_key_turn_costs_at_json ~url ~turn_ids ~provider_headers =
  let _ = provider_headers in
  let url = match string_of_json url with Some url -> url | None -> "" in
  endpoint_plan_json ~method_:"POST" ~url
    ~extra:[ ("turn_ids", turn_ids) ]

let chatgpt_request_json ~is_post ~path ~product_sku =
  let path = match string_of_json path with Some path -> path | None -> "" in
  let product_sku =
    if is_post then
      match string_of_json product_sku with
      | Some sku -> sku
      | None -> codex_product_sku
    else chatgpt_get_product_sku
  in
  J.obj
    [ ("method", J.str (if is_post then "POST" else "GET"));
      ( "url",
        J.str
          (chatgpt_request_url
             ~chatgpt_base_url:default_backend_state.client_base_url ~path) );
      ( "headers",
        J.arr
          (List.map
             (fun (k, v) -> J.arr [ J.str k; J.str v ])
             (chatgpt_request_headers ~product_sku)) );
      ( "account_id_error",
        J.str
          (if is_post then chatgpt_account_id_error_post
           else chatgpt_account_id_error_get) ) ]

let extend_from_slice_json bytes =
  let buffer = line_buffer_new () in
  (match string_of_json bytes with
   | Some bytes -> line_buffer_extend buffer bytes
   | None -> ());
  J.obj
    [ ("buffered", J.str buffer.buffer_bytes);
      ("scanned_len", J.int buffer.scanned_len) ]

let from_auth_with_runtime_without_redirects_json () =
  let plan = from_auth_with_runtime_plan ~without_redirects:true in
  J.obj
    [ ("constructor", J.str plan.runtime_constructor);
      ("auth_source", J.str plan.runtime_auth_source);
      ("user_agent", J.str plan.runtime_user_agent) ]

let codex_provider_backend_local_root_semantics_registry =
  [ "path_style_and_base_normalization"; "backend_client_construction";
    "backend_headers_order"; "request_error_wording";
    "delete_request_classification"; "exec_and_bootstrap_ladders";
    "transcribe_multipart"; "voice_settings_query";
    "share_feedback_gate"; "endpoint_urls"; "rate_limit_mapping";
    "plan_type_mapping"; "reset_credit_requests"; "analytics_reports";
    "plan_history_absent"; "profile_invocation_kinds";
    "gateway_messages_gate"; "statsig_bootstrap";
    "chatgpt_turn_cost_totals"; "task_usage_validation";
    "task_credits_decimal"; "thread_usage_validation";
    "api_key_turn_cost_rewrite"; "backend_types_defaults";
    "accounts_check_inventory"; "chatgpt_client_requests";
    "ollama_host_root"; "ollama_line_buffer"; "ollama_pull_events";
    "ollama_cli_reporter"; "ollama_client_ladders";
    "ollama_oss_and_version_gates"; "lmstudio_client_ladders";
    "lmstudio_oss_ready" ]

let codex_provider_backend_local_root_semantics_registry_count =
  List.length codex_provider_backend_local_root_semantics_registry
