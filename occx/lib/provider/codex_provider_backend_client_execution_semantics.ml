(* Completeness deepening round 45 (2026-12-25): backend-client
   client.rs + lib.rs execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as URL
   shaping over supplied state — RequestError/DeleteRequestError
   ladders, Client construction normalization and auth builders,
   headers_with ordering, exec/bootstrap/decode wording,
   transcribe/delete/voice/share-feedback endpoints, accounts/
   profile/nudge/config/user-settings/workspace-messages calls,
   and the rate-limit snapshot mapping.  Overlap registered
   only: URL shaping from Codex_backend; nothing replaced.
   ococ overlap unchanged. *)

module J = Codex_json
module B = Codex_backend

let registry =
  [
    "delete request error arms";
    "request error status arms";
    "request error unauthorized runtime denial";
    "request error display unexpected";
    "request error source arms";
    "request error from anyhow other";
    "request error from auth policy split";
    "request error from http policy split";
    "add credits nudge type snake case";
    "path style from base url contains";
    "client debug redacts auth nonexhaustive";
    "client new cloudflare cookies api route";
    "client new without redirects pool";
    "client for config endpoint server base";
    "client with http normalize chatgpt host";
    "client from auth user agent provider";
    "client from auth runtime url select";
    "client runtime without redirects variant";
    "client selected runtime headers factory";
    "client with auth provider runtime error";
    "client with bearer jwt fedramp or";
    "client with bearer config server skip";
    "client with user agent invalid ignored";
    "client with account id fedramp path style";
    "client headers default user agent";
    "client headers auth account fedramp order";
    "client headers validate after insert";
    "client exec validate destination first";
    "client exec content type default empty";
    "client exec failure wording body";
    "client exec detailed identity code";
    "client bootstrap proxy fallback ladder";
    "client bootstrap timeout five seconds";
    "client decode error wording";
    "transcribe extension mime ladder";
    "transcribe multipart file field";
    "transcribe success ensure bounded text";
    "delete events body order";
    "delete verdict auth timeout transport";
    "delete verdict only 204 ok";
    "rate limits preferred codex first";
    "rate limits many from reset credits";
    "voice settings query wingman language";
    "set voice patch query feature value";
    "voice request validate success http";
    "share feedback gate join headers";
    "accounts check bootstrap invalid wording";
    "token usage profile url decode";
    "nudge email post json detailed";
    "config bundle custom server url";
    "user settings cache control detailed";
    "workspace messages cache no store";
    "rate limit snapshots payload primary";
    "rate limit additional snapshot arms";
    "rate limit window minutes ceil";
    "rate limit credits balance flatten";
    "rate limit individual unit unknown none";
    "rate limit plan type mapping arms";
    "rate limit reached kind unknown none";
    "backend lib reexports surface";
    "production agrees backend client execution";
  ]

let registry_count = List.length registry

(* ---------- errors ---------- *)

type delete_request_error =
  | Delete_auth
  | Delete_timeout
  | Delete_transport
  | Delete_unexpected_status of int

type request_error =
  | Request_policy of string
  | Request_unexpected_status of {
      meth : string;
      url : string;
      status : int;
      content_type : string;
      body : string;
      identity_error_code : string option;
    }
  | Request_other of string

let request_error_status = function
  | Request_unexpected_status { status; _ } -> Some status
  | Request_policy _ | Request_other _ -> None

(* 401 only, and a runtime-auth denial is not unauthorized *)
let request_error_is_unauthorized ~is_runtime_denial = function
  | Request_unexpected_status { status = 401; _ } -> not is_runtime_denial
  | _ -> false

let request_error_display = function
  | Request_policy denied -> denied
  | Request_unexpected_status { meth; url; status; content_type; body; _ } ->
      B.exec_failure_message ~meth ~url ~status ~content_type ~body
  | Request_other err -> err

let request_error_has_source = function
  | Request_policy _ | Request_other _ -> true
  | Request_unexpected_status _ -> false

let request_error_of_anyhow err = Request_other err

let request_error_of_auth_error = function
  | `Policy denied -> Request_policy denied
  | `Other msg -> Request_other msg

let request_error_of_http_error = function
  | `Policy denied -> Request_policy denied
  | `Request msg | `Route msg | `Build msg
  | `Unsupported_redirect_scheme msg ->
      Request_other msg
  | `Too_many_redirects -> Request_other "too many redirects"
  | `Timeout -> Request_other "timeout"

let add_credits_nudge_credit_type = function
  | `Credits -> "credits"
  | `Usage_limit -> "usage_limit"

let path_style_of_base_url = B.path_style_of_base_url

(* Debug: auth is "<provider>", config_server_base_url omitted
   by finish_non_exhaustive *)
let client_debug_fields =
  [
    "base_url";
    "auth=<provider>";
    "user_agent";
    "chatgpt_account_id";
    "chatgpt_account_is_fedramp";
    "path_style";
    "..";
  ]

(* ---------- construction ---------- *)

type client = {
  base_url : string;
  pool_kind : string;
  user_agent : string option;
  chatgpt_account_id : string option;
  chatgpt_account_is_fedramp : bool;
  path_style : B.path_style;
  config_server_base_url : string option;
}

let client_with_http ~base_url ~pool_kind =
  let base_url = B.normalize_backend_base_url base_url in
  {
    base_url;
    pool_kind;
    user_agent = None;
    chatgpt_account_id = None;
    chatgpt_account_is_fedramp = false;
    path_style = B.path_style_of_base_url base_url;
    config_server_base_url = None;
  }

let client_new base_url =
  client_with_http ~base_url
    ~pool_kind:"cloudflare_cookies_without_request_logging:api"

let client_new_without_redirects base_url =
  client_with_http ~base_url
    ~pool_kind:"cloudflare_cookies_without_redirects_or_logging:api"

(* config endpoint: plain no-redirect pool, and the ORIGINAL
   base_url is kept as config_server_base_url *)
let client_for_config_endpoint base_url =
  let client =
    client_with_http ~base_url
      ~pool_kind:"without_redirects_or_request_logging:api"
  in
  { client with config_server_base_url = Some base_url }

(* from_auth: codex user agent + auth_provider_from_auth *)
let client_from_auth base_url ~user_agent =
  { (client_new base_url) with user_agent = Some user_agent }

(* runtime variants select runtime auth for the URL first, then
   ClientAuth::for_auth with captured headers, then construct *)
let from_auth_with_runtime_order =
  [ "runtime_auth_for_url"; "client_auth_for_auth"; "new_client";
    "with_user_agent" ]

let with_auth_provider_decision ~runtime_bound =
  if runtime_bound then Error "runtime-bound client" else Ok ()

let with_bearer_token_decision = B.bearer_fedramp_decision
let with_user_agent_decision = B.with_user_agent_decision

let client_with_chatgpt_account_id client account_id =
  { client with chatgpt_account_id = Some account_id }

let client_with_fedramp_routing_header client =
  { client with chatgpt_account_is_fedramp = true }

let client_with_path_style client style = { client with path_style = style }

(* ---------- headers / exec ---------- *)

let headers_with = B.backend_headers

let headers_order =
  [
    "user_agent_or_codex_cli";
    "auth_resolve";
    "apply_auth_headers";
    "chatgpt_account_id";
    "fedramp_header";
    "validate_headers";
  ]

(* exec: validate destination before send; content-type from
   to_str or empty; non-success bails with the full wording *)
let exec_verdict ~meth ~url ~status ~content_type ~body =
  if status >= 200 && status < 300 then Ok (body, content_type)
  else
    Error
      (B.exec_failure_message ~meth ~url ~status ~content_type ~body)

let exec_detailed_verdict ~meth ~url ~status ~content_type ~body
    ~identity_error_code =
  if status >= 200 && status < 300 then Ok (body, content_type)
  else
    Error
      (Request_unexpected_status
         { meth; url; status; content_type; body; identity_error_code })

let bootstrap_retry_decision = B.bootstrap_retry_decision
let bootstrap_timeout_seconds = B.bootstrap_timeout_seconds

(* retry rebuilds headers and swaps in RespectSystemProxy *)
let bootstrap_retry_order =
  [ "clone_pool_respect_system_proxy"; "headers_again"; "exec_detailed" ]

let decode_verdict ~url ~content_type ~body = function
  | Ok value -> Ok value
  | Error e ->
      Error
        (B.decode_failure_message ~url ~error:e ~content_type ~body)

(* ---------- transcribe / delete / voice / share ---------- *)

let transcribe_extension = B.transcribe_extension
let transcribe_multipart_body = B.transcribe_multipart_body
let transcribe_max_response_bytes = B.transcribe_max_response_bytes

let transcribe_url base_url = base_url ^ "/transcribe"

let transcribe_verdict ~status ~body_text =
  if status >= 200 && status < 300 then Ok body_text
  else Error B.transcribe_failure_message

let delete_events_body = B.delete_events_body
let delete_verdict = B.delete_verdict

let delete_url base_url = base_url ^ "/codex/analytics-events/events"

let preferred_rate_limit_snapshot = B.preferred_rate_limit_snapshot

let voice_settings_query = B.voice_settings_query
let set_voice_query = B.set_voice_query
let voice_settings_verdict = B.voice_settings_verdict

let voice_settings_request_spec ~base_url ~meth ~path ~query =
  (meth, base_url ^ "/" ^ path, query)

let share_feedback_url = B.share_feedback_url

(* only routing + residency headers are forwarded, in that
   order, before headers_with adds auth *)
let share_feedback_forwarded_headers ~headers =
  List.filter_map
    (fun name ->
      List.find_opt
        (fun (k, _) -> String.lowercase_ascii k = name)
        headers)
    [ "x-openai-account-routing-override"; "x-openai-internal-codex-residency" ]

let share_feedback_body ~report_id ~session_id ~thread_id ~turn_ids =
  J.obj
    [
      ("report_id", J.str report_id);
      ("session_id", J.str session_id);
      ("thread_id", J.str thread_id);
      ("turn_ids", J.arr (List.map J.str turn_ids));
    ]

(* ---------- endpoint calls ---------- *)

let accounts_check_url client =
  B.accounts_check_url client.base_url client.path_style

let accounts_check_verdict body_parse =
  match body_parse with
  | Ok value -> Ok value
  | Error _ -> Error (Request_other B.accounts_check_invalid_message)

let token_usage_profile_url client =
  B.profiles_me_url client.base_url client.path_style

let send_add_credits_nudge_email_url client =
  B.send_add_credits_nudge_email_url client.base_url client.path_style

let nudge_request_spec client credit_type =
  ( "POST",
    send_add_credits_nudge_email_url client,
    [ ("Content-Type", "application/json") ],
    B.add_credits_nudge_body (add_credits_nudge_credit_type credit_type) )

let config_bundle_url client =
  B.config_bundle_url_for
    ~config_server_base_url:client.config_server_base_url
    ~base_url:client.base_url ~style:client.path_style

let user_settings_url client =
  B.settings_user_url client.base_url client.path_style

let user_settings_headers =
  [ ("Cache-Control", B.user_settings_cache_control) ]

let workspace_messages_url client =
  B.workspace_messages_url client.base_url client.path_style

let workspace_messages_headers =
  [ ("Cache-Control", B.workspace_messages_cache_control) ]

(* ---------- rate-limit mapping ---------- *)

type rate_limit_window = {
  used_percent : float;
  window_minutes : int option;
  resets_at : int64 option;
}

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : (bool * bool * string option) option;
  individual_limit : (string * string * string * int * int64) option;
  spend_control_reached : bool option;
  plan_type : string option;
  rate_limit_reached_type : string option;
}

let map_rate_limit_window = function
  | None -> None
  | Some (used_percent, limit_window_seconds, reset_at) ->
      Some
        {
          used_percent = float_of_int used_percent;
          window_minutes =
            B.window_minutes_from_seconds limit_window_seconds;
          resets_at = Some (Int64.of_int reset_at);
        }

let map_credits = function
  | None -> None
  | Some (has_credits, unlimited, balance) ->
      Some (has_credits, unlimited, balance)

let map_individual_limit ~unit ~limit ~used ~remaining_percent ~reset_at =
  match B.map_individual_limit_unit unit with
  | None -> None
  | Some unit ->
      Some (unit, limit, used, remaining_percent, Int64.of_int reset_at)

let map_plan_type = B.map_backend_plan_type
let map_rate_limit_reached_kind = B.map_rate_limit_reached_kind
let window_minutes_from_seconds = B.window_minutes_from_seconds

(* primary snapshot always present with limit_id codex and no
   limit_name; additional snapshots carry metered_feature as id
   and limit_name, no credits/spend/reached, same plan *)
let make_snapshot ~limit_id ~limit_name ~primary ~secondary ~credits
    ~individual_limit ~spend_control_reached ~plan_type
    ~rate_limit_reached_type =
  {
    limit_id;
    limit_name;
    normal_model_slug = None;
    primary;
    secondary;
    credits;
    individual_limit;
    spend_control_reached;
    plan_type;
    rate_limit_reached_type;
  }

let additional_snapshot ~metered_feature ~limit_name ~primary ~secondary
    ~plan_type =
  make_snapshot ~limit_id:(Some metered_feature)
    ~limit_name:(Some limit_name) ~primary ~secondary ~credits:None
    ~individual_limit:None ~spend_control_reached:None ~plan_type
    ~rate_limit_reached_type:None

let snapshots_from_payload ~plan_type ~primary ~secondary ~credits
    ~individual_limit ~spend_control_reached ~reached_kind ~additional =
  let plan = Some (map_plan_type plan_type) in
  let head =
    make_snapshot ~limit_id:(Some "codex") ~limit_name:None ~primary
      ~secondary ~credits ~individual_limit ~spend_control_reached
      ~plan_type:plan
      ~rate_limit_reached_type:
        (match reached_kind with
        | None -> None
        | Some kind -> map_rate_limit_reached_kind kind)
  in
  head
  :: List.map
       (fun (metered_feature, limit_name, p, s) ->
         additional_snapshot ~metered_feature ~limit_name ~primary:p
           ~secondary:s ~plan_type:plan)
       additional

(* lib.rs re-export surface (names only; types live in types.rs
   and client submodules transcribed in round 44) *)
let lib_reexports =
  [
    "AddCreditsNudgeCreditType";
    "ChatgptThreadTurnCosts";
    "ChatgptTurnCost";
    "Client";
    "DeleteRequestError";
    "RequestError";
    "ThreadUsage";
    "ThreadUsageBreakdownGroup";
    "AnalyticsReport";
    "AnalyticsResponse";
    "AccountProfile";
    "StatsigBootstrapContext";
    "ApiKeyTurnCost";
    "AccountsCheckResponse";
    "ConfigBundleResponse";
    "RateLimitsWithResetCredits";
    "TokenUsageProfile";
    "VoiceSettings";
    "PlanLimitHistory";
    "TaskUsageResponse";
    "GatewayOrganizationMessages";
  ]

let production_agrees () =
  B.normalize_backend_base_url "https://chatgpt.com/"
  = "https://chatgpt.com/backend-api"
  && B.normalize_backend_base_url "https://chat.openai.com"
     = "https://chat.openai.com/backend-api"
  && B.normalize_backend_base_url "https://chatgpt.com/backend-api///"
     = "https://chatgpt.com/backend-api"
  && B.normalize_backend_base_url "https://example.com/backend-api"
     = "https://example.com/backend-api"
  && config_bundle_url (client_for_config_endpoint "https://cfg.example/")
     = "https://cfg.example/codex/config/bundle"
  && config_bundle_url (client_new "https://chatgpt.com")
     = "https://chatgpt.com/backend-api/wham/config/bundle"
  && window_minutes_from_seconds 61 = Some 2
  && window_minutes_from_seconds 0 = None
  && map_plan_type "education" = "edu"
  && map_plan_type "quorum" = "unknown"
  && map_rate_limit_reached_kind "unknown" = None
  && (match
        preferred_rate_limit_snapshot
          [ (Some "other", 1); (Some "codex", 2) ]
      with
     | Some (Some "codex", 2) -> true
     | _ -> false)
  && delete_verdict (`Status 204) = Ok ()
  && delete_verdict (`Status 200) = Error "unexpected_status:200"
