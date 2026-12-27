(* Protocol unit-test surface round 20 (2026-12-27, protocol
   line): client-request account params wire strictness
   cluster, the residual registered in round 19 -- the two
   Nullable_object account arms (account/rateLimits/read,
   account/usage/read), the tagged account/login/start
   variants, and the untagged getConversationSummary arms.
   The depth tail is 0 named cases, so this continues the
   neighbouring fail-open surface: normalize_specs /
   normalize_tagged / normalize_untagged check
   presence/defaults/duplicates but not the type of a
   present field, so a numeric threadId, a numeric apiKey /
   accessToken / region, a near-miss appBrand or
   providerId, a numeric rolloutPath and a non-UUID
   conversationId all decoded as typed wire.  No upstream
   cases are transcribed (these envelope arms have no
   upstream unit cases of their own beyond the
   already-pinned common.rs surface), so the 399
   denominator is unchanged; every pin is the upstream
   production serde semantics (v2/account.rs
   LoginAccountParams / LoginAppBrand lowercase /
   BedrockProviderId kebab-case / Nullable*Params,
   v1.rs GetConversationSummaryParams untagged with
   PathBuf before ThreadId), semantic 1:1, no assertion
   weakened to pass.  Unknown fields stay ignored; Option
   fields absent-or-null read None; duplicate known fields
   error (never first-wins); bool defaults skip when
   false; the untagged summary tries RolloutPath first, so
   a string rolloutPath wins over a malformed
   conversationId and a malformed rolloutPath falls
   through to a valid conversationId.
   Lion four-way: pure semantics 26 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case
   stays the round-2 macOS intersection case); impl
   detail 0.  Deviations are fixed in production bodies,
   never here. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let request method_ params =
  C.client_request_of_json
    (J.Object
       [ ("method", J.String method_); ("id", J.int 1);
         ("params", parse params) ])

let request_no_params method_ =
  C.client_request_of_json
    (J.Object [ ("method", J.String method_); ("id", J.int 1) ])

let params_of method_ params =
  match request method_ params with
  | Ok req -> (
      match J.find "params" (C.client_request_to_json req) with
      | Some params -> params
      | None -> J.Null)
  | Error _ -> J.Null

let uuid = "67e55044-10b1-426f-9247-bb680e5fe0c8"

(* ---------- Nullable_object account arms ---------- *)

let checks_nullable =
  [
    ( "rate_limits_absent_null_empty_and_full_roundtrip",
      is_ok (request_no_params "account/rateLimits/read")
      && is_ok (request "account/rateLimits/read" {|null|})
      && is_ok (request "account/rateLimits/read" {|{}|})
      && is_ok
           (request "account/rateLimits/read"
              {|{"threadId":"t1","supportsLunaReserve":true,"excludeResetCreditDetails":true}|})
      && J.find "supportsLunaReserve"
           (params_of "account/rateLimits/read"
              {|{"supportsLunaReserve":false}|})
         = None
      && J.find "threadId" (params_of "account/rateLimits/read" {|{}|})
         = Some J.Null );
    ( "rate_limits_present_fields_typed",
      (* a numeric threadId must never scope the read to a
         fabricated thread, and a string flag must never
         read as Luna-reserve support *)
      is_error (request "account/rateLimits/read" {|{"threadId":1}|})
      && is_error
           (request "account/rateLimits/read"
              {|{"supportsLunaReserve":"yes"}|})
      && is_error
           (request "account/rateLimits/read"
              {|{"supportsLunaReserve":null}|})
      && is_error
           (request "account/rateLimits/read"
              {|{"excludeResetCreditDetails":1}|})
      && is_error
           (request "account/rateLimits/read"
              {|{"threadId":"a","threadId":"b"}|}) );
    ( "token_usage_absent_null_empty_and_full_roundtrip",
      is_ok (request_no_params "account/usage/read")
      && is_ok (request "account/usage/read" {|null|})
      && is_ok (request "account/usage/read" {|{}|})
      && is_ok (request "account/usage/read" {|{"threadId":null}|})
      && J.find "threadId"
           (params_of "account/usage/read" {|{"threadId":"t1"}|})
         = Some (J.String "t1") );
    ( "token_usage_present_fields_typed",
      is_error (request "account/usage/read" {|{"threadId":1}|})
      && is_error (request "account/usage/read" {|{"threadId":true}|})
      && is_error
           (request "account/usage/read"
              {|{"threadId":"a","threadId":"b"}|}) );
    ( "nullable_account_params_must_be_object_or_null",
      is_error (request "account/rateLimits/read" {|[]|})
      && is_error (request "account/rateLimits/read" {|"t1"|})
      && is_error (request "account/usage/read" {|[]|})
      && is_error (request "account/usage/read" {|42|})
      && J.find "future"
           (params_of "account/usage/read" {|{"future":1}|})
         = None );
  ]

(* ---------- tagged account/login/start ---------- *)

let login = "account/login/start"

let checks_login =
  [
    ( "login_api_key_typed",
      (* a numeric apiKey must never decode as a credential *)
      is_ok (request login {|{"type":"apiKey","apiKey":"secret"}|})
      && is_error (request login {|{"type":"apiKey"}|})
      && is_error (request login {|{"type":"apiKey","apiKey":1}|})
      && is_error (request login {|{"type":"apiKey","apiKey":null}|})
      && is_error
           (request login
              {|{"type":"apiKey","apiKey":"a","apiKey":"b"}|}) );
    ( "login_tag_closed_and_single",
      is_error (request login {|{"apiKey":"secret"}|})
      && is_error (request login {|{"type":1,"apiKey":"secret"}|})
      && is_error (request login {|{"type":"api_key","apiKey":"s"}|})
      && is_error (request login {|{"type":"chatGPT"}|})
      && is_error
           (request login
              {|{"type":"apiKey","type":"chatgpt","apiKey":"s"}|})
      && is_error (request login {|null|})
      && is_error (request login {|[]|}) );
    ( "login_chatgpt_app_brand_lowercase_closed",
      is_ok (request login {|{"type":"chatgpt"}|})
      && is_ok (request login {|{"type":"chatgpt","appBrand":null}|})
      && is_ok (request login {|{"type":"chatgpt","appBrand":"codex"}|})
      && is_ok
           (request login {|{"type":"chatgpt","appBrand":"chatgpt"}|})
      && is_error
           (request login {|{"type":"chatgpt","appBrand":"Codex"}|})
      && is_error
           (request login {|{"type":"chatgpt","appBrand":"chatGPT"}|})
      && is_error (request login {|{"type":"chatgpt","appBrand":1}|}) );
    ( "login_chatgpt_flags_bool_only",
      is_ok
           (request login
              {|{"type":"chatgpt","codexStreamlinedLogin":true,"useHostedLoginSuccessPage":true}|})
      && J.find "codexStreamlinedLogin"
           (params_of login
              {|{"type":"chatgpt","codexStreamlinedLogin":false}|})
         = None
      && is_error
           (request login
              {|{"type":"chatgpt","codexStreamlinedLogin":"yes"}|})
      && is_error
           (request login
              {|{"type":"chatgpt","useHostedLoginSuccessPage":null}|}) );
    ( "login_device_code_unit_variant",
      is_ok (request login {|{"type":"chatgptDeviceCode"}|})
      && J.find "future"
           (params_of login {|{"type":"chatgptDeviceCode","future":1}|})
         = None );
    ( "login_chatgpt_auth_tokens_typed",
      is_ok
           (request login
              {|{"type":"chatgptAuthTokens","accessToken":"tok","chatgptAccountId":"org-1","chatgptPlanType":"business"}|})
      && is_ok
           (request login
              {|{"type":"chatgptAuthTokens","accessToken":"tok","chatgptAccountId":"org-1","chatgptPlanType":null}|})
      && is_error
           (request login
              {|{"type":"chatgptAuthTokens","chatgptAccountId":"org-1"}|})
      && is_error
           (request login
              {|{"type":"chatgptAuthTokens","accessToken":1,"chatgptAccountId":"org-1"}|})
      && is_error
           (request login
              {|{"type":"chatgptAuthTokens","accessToken":"tok","chatgptAccountId":1}|})
      && is_error
           (request login
              {|{"type":"chatgptAuthTokens","accessToken":"tok","chatgptAccountId":"org-1","chatgptPlanType":1}|}) );
    ( "login_amazon_bedrock_typed_and_provider_kebab",
      is_ok
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2"}|})
      && is_ok
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":"amazon-bedrock"}|})
      && is_ok
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":"amazon-bedrock-runtime"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrock","apiKey":1,"region":"us-west-2"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":1}|})
      && is_error
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":"amazonBedrockRuntime"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":1}|}) );
    ( "login_amazon_bedrock_access_keys_typed",
      is_ok
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":"sk","sessionToken":"st","region":"us-west-2","providerId":"amazon-bedrock-runtime"}|})
      && is_ok
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":"sk","region":"us-west-2"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrockAccessKeys","secretAccessKey":"sk","region":"us-west-2"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":1,"secretAccessKey":"sk","region":"us-west-2"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":null,"region":"us-west-2"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":"sk","sessionToken":1,"region":"us-west-2"}|})
      && is_error
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":"sk","region":1}|})
      && is_error
           (request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":"sk","region":"us-west-2","providerId":"amazon_bedrock"}|}) );
    ( "login_scope_and_experimental_reasons_survive",
      (match request login {|{"type":"apiKey","apiKey":"secret"}|} with
       | Ok req ->
           C.client_request_serialization_scope req
           = Some (C.Global "account-auth")
           && C.client_request_experimental_reason req = None
       | Error _ -> false)
      && (match
            request login
              {|{"type":"chatgptAuthTokens","accessToken":"tok","chatgptAccountId":"org-1"}|}
          with
          | Ok req ->
              C.client_request_experimental_reason req
              = Some "account/login/start.chatgptAuthTokens"
          | Error _ -> false)
      && (match
            request login
              {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2"}|}
          with
          | Ok req ->
              C.client_request_experimental_reason req
              = Some "account/login/start.amazonBedrock"
          | Error _ -> false)
      && (match
            request login
              {|{"type":"amazonBedrockAccessKeys","accessKeyId":"ak","secretAccessKey":"sk","region":"us-west-2"}|}
          with
          | Ok req ->
              C.client_request_experimental_reason req
              = Some "account/login/start.amazonBedrockAccessKeys"
          | Error _ -> false) );
  ]

(* ---------- untagged getConversationSummary ---------- *)

let summary = "getConversationSummary"

let checks_summary =
  [
    ( "summary_rollout_path_string_roundtrip",
      is_ok
        (request summary {|{"rolloutPath":"relative/rollout.jsonl"}|})
      && is_ok (request summary {|{"rolloutPath":"/abs/rollout.jsonl"}|})
      && J.find "rolloutPath"
           (params_of summary {|{"rolloutPath":"/abs/rollout.jsonl"}|})
         = Some (J.String "/abs/rollout.jsonl") );
    ( "summary_rollout_path_must_be_string",
      is_error (request summary {|{"rolloutPath":1}|})
      && is_error (request summary {|{"rolloutPath":null}|})
      && is_error (request summary {|{"rolloutPath":true}|})
      && is_error (request summary {|{"rolloutPath":["/abs/x"]}|}) );
    ( "summary_conversation_id_must_be_uuid",
      (* a non-UUID conversationId is not a routable thread *)
      is_ok
        (request summary
           ("{\"conversationId\":\"" ^ uuid ^ "\"}"))
      && is_error (request summary {|{"conversationId":"conv-1"}|})
      && is_error (request summary {|{"conversationId":1}|})
      && is_error (request summary {|{"conversationId":null}|})
      && is_error
           (request summary
              {|{"conversationId":"67e5504410b1426f9247bb680e5fe0c8"}|}) );
    ( "summary_untagged_rollout_path_wins_first",
      let both =
        params_of summary
          ("{\"rolloutPath\":\"/abs/x.jsonl\",\"conversationId\":\""
           ^ uuid ^ "\"}")
      in
      J.find "rolloutPath" both = Some (J.String "/abs/x.jsonl")
      && J.find "conversationId" both = None
      && is_ok
           (request summary
              {|{"rolloutPath":"/abs/x.jsonl","conversationId":"conv-1"}|}) );
    ( "summary_untagged_malformed_path_falls_through_to_id",
      let fallen =
        params_of summary
          ("{\"rolloutPath\":1,\"conversationId\":\"" ^ uuid ^ "\"}")
      in
      J.find "conversationId" fallen = Some (J.String uuid)
      && J.find "rolloutPath" fallen = None );
    ( "summary_neither_variant_rejected",
      is_error (request summary {|{}|})
      && is_error (request summary {|null|})
      && is_error (request summary {|[]|})
      && is_error (request_no_params summary)
      && is_error
           (request summary
              {|{"rolloutPath":"/a","rolloutPath":"/b"}|})
      && is_error
           (request summary
              ("{\"conversationId\":\"" ^ uuid
               ^ "\",\"conversationId\":\"" ^ uuid ^ "\"}")) );
    ( "summary_unknown_fields_dropped_on_render",
      let params =
        params_of summary
          ("{\"conversationId\":\"" ^ uuid ^ "\",\"future\":1}")
      in
      J.find "future" params = None
      && J.find "conversationId" params = Some (J.String uuid) );
  ]

(* ---------- envelope level ---------- *)

let checks_envelope =
  [
    ( "client_request_account_methods_all_known",
      List.for_all
        (fun (method_, params) -> is_ok (request method_ params))
        [
          ("account/rateLimits/read", {|{}|});
          ("account/usage/read", {|{}|});
          (login, {|{"type":"apiKey","apiKey":"secret"}|});
          (summary, {|{"rolloutPath":"/abs/x.jsonl"}|});
        ]
      && is_ok (request_no_params "account/rateLimits/read")
      && is_ok (request_no_params "account/usage/read") );
    ( "client_request_account_absent_or_malformed_params_rejected",
      is_error (request_no_params login)
      && is_error
           (C.client_request_of_json
              (parse
                 {|{"method":"account/login/start","id":1,"params":{"type":"apiKey","apiKey":"s"},"params":{"type":"chatgpt"}}|}))
      && is_error
           (C.client_request_of_json
              (parse
                 {|{"method":"getConversationSummary","id":1,"params":{},"params":{"rolloutPath":"/a"}}|})) );
    ( "client_request_account_unknown_fields_dropped_on_render",
      let params =
        params_of login {|{"type":"apiKey","apiKey":"secret","future":1}|}
      in
      J.find "future" params = None
      && J.find "apiKey" params = Some (J.String "secret")
      && J.find "type" params = Some (J.String "apiKey") );
    ( "client_request_account_scopes_survive",
      (match request "account/rateLimits/read" {|{}|} with
       | Ok req -> C.client_request_serialization_scope req = None
       | Error _ -> false)
      && (match request summary {|{"rolloutPath":"/abs/x.jsonl"}|} with
          | Ok req -> C.client_request_serialization_scope req = None
          | Error _ -> false) );
    ( "client_request_account_make_path_agrees",
      (* make_client_request (typed construction) and the wire
         decode path must reject the same forged params *)
      is_error
        (C.make_client_request "LoginAccount" (C.Integer_id 1)
           (Some (parse {|{"type":"apiKey","apiKey":1}|})))
      && is_error
           (C.make_client_request "GetAccountRateLimits"
              (C.Integer_id 1) (Some (parse {|{"threadId":1}|})))
      && is_error
           (C.make_client_request "GetConversationSummary"
              (C.Integer_id 1)
              (Some (parse {|{"conversationId":"conv-1"}|})))
      && is_ok
           (C.make_client_request "GetAccountTokenUsage"
              (C.Integer_id 1) None) );
  ]

let checks =
  checks_nullable @ checks_login @ checks_summary @ checks_envelope

(* Zero upstream cases for these envelope arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict client-request
   envelope decoder so the cluster is reachable on the sub
   path, not only from the selfcheck. *)
let client_request_account_wire_strict_depth_gate wire =
  C.client_request_of_json wire

let wiring_registry =
  [
    ("client_request_of_json", "main");
    ("make_client_request", "main");
    ("client_request_account_wire_strict_depth_gate", "sub");
  ]
