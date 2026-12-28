(* Unit-test transcription round 19: agent-identity slice
   (agent-identity/src/lib.rs tests, 16 fns) plus code-derived
   arms for the untested bodies in the same slice (ABOM,
   register request shapes, key-material derivation, task-id
   selection, error taxonomy).  Independent caliber: not merged
   into the 640 registry or any prior series.

   Lion four-class: pure semantic (environment mapping, URL
   joining, retry classification, JWT claims serde, JWKS
   verification verdicts, signing payload formats, key
   derivation); mock IO (injected clock/timestamp/seed
   material/unseal boundary); blocked sub-arms only (live HTTP
   registration/JWKS fetch, OsRng draw, crypto_box
   XSalsa20Poly1305 unseal body -- selection and error taxonomy
   around it are pinned); implementation detail (error layout
   beyond upstream context wording).
   Negative probes resident, fail-open first: a custom or
   lookalike ChatGPT host, non-443 port, userinfo, query or
   custom path never maps to a production/staging environment;
   an untrusted kid, missing kid, alg confusion, tampered
   signature, wrong issuer/audience or expired-beyond-leeway
   JWT never verifies through the JWKS path; the payload-only
   path's non-verification is pinned as upstream contract, not
   widened; a short/duplicate/ill-typed claims payload errors
   instead of defaulting fedramp/plan; non-retryable statuses
   never retry; an omitted task id errors instead of inventing
   one. *)

module AI = Codex_config.Codex_config_agent_identity
module Live = Codex_config.Codex_config_auth_claims_proxy_routing
module C = Codex_config.Codex_config_cloud_bundle_delivery
module Pk = Codex_config.Codex_config_tls_public_key

let failures = ref 0
let total = ref 0

let check name ok =
  incr total;
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let b64url = AI.base64_url_no_pad_encode

let jwt_with_payload payload_json =
  b64url "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ b64url payload_json ^ "." ^ b64url "sig"

let claims_json ?(email = ",\"email\":\"user@example.com\"")
    ?(plan = "pro") ?(exp = "4000000000") () =
  Printf.sprintf
    "{\"iss\":\"%s\",\"aud\":\"%s\",\"iat\":1700000000,\"exp\":%s,\
     \"agent_runtime_id\":\"agent-runtime-id\",\"agent_private_key\":\"private-key\",\
     \"account_id\":\"account-id\",\"chatgpt_user_id\":\"user-id\"%s,\
     \"plan_type\":\"%s\",\"chatgpt_account_is_fedramp\":false}"
    AI.agent_identity_jwt_issuer AI.agent_identity_jwt_audience exp email plan

(* Upstream test RSA key (agent-identity tests): modulus and
   private exponent of the fixture key, for RS256 signing. *)
let test_rsa_n_hex = "d6a405d8ca93ac600c0e6ef05db8c93f9b16a8603cded00652cda4b32ee22572c97610a0e00b701a6e12165e1fea4c61092ce537541d5ee663bd14f6c196621948bdc54136f2b7f858bad3c529f0a8bb93cb992730fd3cc82d2dff4614fc518f64c7166f5e211b4e48bd9afc51b9916956a0c5247c1f8ad2232991a15c309854abab3d3af17ad619260d21f2c4012ca8e467406aa9a4d4900b20d1e0606409571331b7072f0f1a152a60bb7a5b5437298c341661b2fe04f2cc7d60d2e90681226f39df1290d4fc31b3acce5e642b10cdaa9b8413a519de36ee27ee77f36777d70fab380251cdb7fb415748f7e96e092c0970300260f43858d05ab82a55d28be9"
let test_rsa_d_hex = "56ef382f065da9837d5e9b305fc5683d8ae3326f483836a9590051a501683722b6d64b05ddb8c43ef03603393c53f97b93ebcb2b0db697a958dc4c9164f733e469c1f312e6de8804de6b4d3a9e320b256e471850f7569a37b994d7bfdae01768acb8b62d8542837cc1998a1c883d50d8096e346b029b03eef8aeed7d1d89d1283c363aa24db0c6d570e947f89cc200bdb7abe1f256690870e1178b5b41f2cb54b780fce75cbb35c3c8c0976e675521d050ae6e1a2059abd9ed7fd9cb536c283ce52e801854c7fa948b8ebc13cf2bdff85e8d5b9b8d8cb40040b163f84ce7043c635ddc7dd1cc92ae3b0a2ba3d55901784624ef9125bc7962fb47a0761596c6c1"

let bytes_of_hex = Pk.Bear_ec.bytes_of_hex

let test_rsa_key : Pk.Bear_ec.rsa_key =
  let n = bytes_of_hex test_rsa_n_hex in
  { Pk.Bear_ec.rsa_n_bytes = n;
    rsa_e_bytes = bytes_of_hex "010001";
    rsa_d_bytes = bytes_of_hex test_rsa_d_hex;
    rsa_k = String.length n;
    rsa_mont = Pk.Bear_ec.mont_of_bytes_be n;
    rsa_crt = None;
    rsa_pss_key = false }

let test_jwks kid =
  match
    C.json_parse
      (Printf.sprintf
         "{\"keys\":[{\"kty\":\"RSA\",\"kid\":\"%s\",\"use\":\"sig\",\
          \"alg\":\"RS256\",\"n\":\"%s\",\"e\":\"AQAB\"}]}"
         kid
         (b64url (bytes_of_hex test_rsa_n_hex)))
  with
  | Ok value -> (
      match AI.jwks_of_json value with Ok jwks -> jwks | Error _ -> [])
  | Error _ -> []

let signed_rs256_jwt ~kid payload_json =
  let header =
    Printf.sprintf "{\"alg\":\"RS256\",\"kid\":\"%s\",\"typ\":\"JWT\"}" kid
  in
  let signing_input = b64url header ^ "." ^ b64url payload_json in
  match Pk.Bear_ec.rsa_pkcs1_sign test_rsa_key 0 signing_input with
  | Some signature -> signing_input ^ "." ^ b64url signature
  | None -> ""

let () =
  (* ---- upstream: register_task_request_uses_single_run_task_shape ---- *)
  check "register_task_request_shape"
    (C.json_to_string
       (AI.register_task_request_json ~timestamp:"2026-04-23T00:00:00Z"
          ~signature:"signature")
     = "{\"timestamp\":\"2026-04-23T00:00:00Z\",\"signature\":\"signature\"}");

  (* ---- upstream: authorization header signed assertion ---- *)
  let seed = String.make 32 '\x07' in
  let key =
    { AI.key_agent_runtime_id = "agent-123";
      key_private_key_pkcs8_base64 =
        AI.private_key_pkcs8_base64_of_seed seed }
  in
  check "authorization_header_signed_assertion"
    (match
       AI.authorization_header_for_agent_task key ~task_id:"task-123"
         ~timestamp:"2026-04-23T00:00:00Z"
     with
    | Error _ -> false
    | Ok header -> (
        let prefix = "AgentAssertion " in
        String.length header > String.length prefix
        && String.sub header 0 (String.length prefix) = prefix
        &&
        let token =
          String.sub header (String.length prefix)
            (String.length header - String.length prefix)
        in
        match Live.base64_url_no_pad_decode token with
        | Error _ -> false
        | Ok payload -> (
            match C.json_parse payload with
            | Error _ -> false
            | Ok value ->
                let str name =
                  match Live.json_field value name with
                  | Some (C.Json_string s) -> s
                  | _ -> ""
                in
                str "agent_runtime_id" = "agent-123"
                && str "task_id" = "task-123"
                && str "timestamp" = "2026-04-23T00:00:00Z"
                &&
                match AI.base64_standard_decode (str "signature") with
                | Ok signature ->
                    Pk.Bear_ec.ed_verify (Pk.Bear_ec.ed_public_key seed)
                      "agent-123:task-123:2026-04-23T00:00:00Z" signature
                | Error _ -> false)));
  check "assertion_envelope_sorted_keys"
    (match
       Live.base64_url_no_pad_decode
         (AI.serialize_agent_assertion ~agent_runtime_id:"a" ~task_id:"t"
            ~timestamp:"ts" ~signature:"s")
     with
    | Ok json ->
        json
        = "{\"agent_runtime_id\":\"a\",\"signature\":\"s\",\"task_id\":\"t\",\
           \"timestamp\":\"ts\"}"
    | Error _ -> false);
  check "sign_task_registration_payload_verifies"
    (match
       AI.sign_task_registration_payload key ~timestamp:"2026-04-23T00:00:00Z"
     with
    | Ok signature_b64 -> (
        match AI.base64_standard_decode signature_b64 with
        | Ok signature ->
            Pk.Bear_ec.ed_verify (Pk.Bear_ec.ed_public_key seed)
              "agent-123:2026-04-23T00:00:00Z" signature
        | Error _ -> false)
    | Error _ -> false);
  check "sign_rejects_bad_key_material"
    (AI.sign_task_registration_payload
       { key with key_private_key_pkcs8_base64 = "!!!not-base64!!!" }
       ~timestamp:"t"
     = Error "stored agent identity private key is not valid base64"
    && AI.sign_task_registration_payload
         { key with
           key_private_key_pkcs8_base64 = AI.base64_standard_encode "short" }
         ~timestamp:"t"
       = Error "stored agent identity private key is not valid PKCS#8");

  (* ---- upstream: decode_agent_identity_jwt_reads_claims ---- *)
  check "jwt_reads_claims"
    (match
       AI.decode_agent_identity_jwt ~now:1700000000L
         (jwt_with_payload (claims_json ()))
         None
     with
    | Ok c ->
        c.AI.jwt_iss = AI.agent_identity_jwt_issuer
        && c.jwt_aud = AI.agent_identity_jwt_audience
        && c.jwt_iat = 1700000000L && c.jwt_exp = 4000000000L
        && c.jwt_agent_runtime_id = "agent-runtime-id"
        && c.jwt_agent_private_key = "private-key"
        && c.jwt_account_id = "account-id"
        && c.jwt_chatgpt_user_id = "user-id"
        && c.jwt_email = Some "user@example.com"
        && c.jwt_plan_type = Live.Plan_known Live.Plan_pro
        && not c.jwt_chatgpt_account_is_fedramp
    | Error _ -> false);
  (* ---- upstream: accepts_missing_email / maps_raw_plan_aliases ---- *)
  check "jwt_missing_email"
    (match
       AI.decode_agent_identity_jwt_payload
         (jwt_with_payload (claims_json ~email:"" ()))
     with
    | Ok c -> c.jwt_email = None
    | Error _ -> false);
  check "jwt_null_email"
    (match
       AI.decode_agent_identity_jwt_payload
         (jwt_with_payload (claims_json ~email:",\"email\":null" ()))
     with
    | Ok c -> c.jwt_email = None
    | Error _ -> false);
  check "jwt_hc_plan_alias_enterprise"
    (match
       AI.decode_agent_identity_jwt_payload
         (jwt_with_payload (claims_json ~plan:"hc" ()))
     with
    | Ok c -> c.jwt_plan_type = Live.Plan_known Live.Plan_enterprise
    | Error _ -> false);
  check "jwt_unknown_plan_stays_unknown"
    (match
       AI.decode_agent_identity_jwt_payload
         (jwt_with_payload (claims_json ~plan:"PRO" ()))
     with
    | Ok c -> c.jwt_plan_type = Live.Plan_unknown "PRO"
    | Error _ -> false);
  (* payload-only path does not verify iss/aud/exp/signature:
     upstream contract, pinned *)
  check "jwt_payload_only_no_verification"
    (match
       AI.decode_agent_identity_jwt_payload
         (jwt_with_payload
            "{\"iss\":\"evil\",\"aud\":\"x\",\"iat\":1,\"exp\":1,\
             \"agent_runtime_id\":\"r\",\"agent_private_key\":\"k\",\
             \"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\
             \"plan_type\":\"free\",\"chatgpt_account_is_fedramp\":true}")
     with
    | Ok c -> c.jwt_iss = "evil" && c.jwt_chatgpt_account_is_fedramp
    | Error _ -> false);
  check "jwt_format_strict_three_segments"
    (AI.decode_agent_identity_jwt_payload "a.b" |> Result.is_error
    && AI.decode_agent_identity_jwt_payload "a.b.c.d" |> Result.is_error
    && AI.decode_agent_identity_jwt_payload "a..c" |> Result.is_error
    && AI.decode_agent_identity_jwt_payload ".b.c" |> Result.is_error
    && AI.decode_agent_identity_jwt_payload "a.b." |> Result.is_error);
  check "jwt_payload_bad_base64_and_json"
    (AI.decode_agent_identity_jwt_payload "a.!!!.c"
     = Error "agent identity JWT payload is not valid base64url"
    && AI.decode_agent_identity_jwt_payload (jwt_with_payload "not json")
       = Error "agent identity JWT payload is not valid JSON");
  check "jwt_claims_missing_and_ill_typed_error"
    (Result.is_error
       (AI.decode_agent_identity_jwt_payload
          (jwt_with_payload "{\"iss\":\"x\"}"))
    && Result.is_error
         (AI.decode_agent_identity_jwt_payload
            (jwt_with_payload
               (claims_json ~exp:"\"4000000000\"" ())))
    && Result.is_error
         (AI.decode_agent_identity_jwt_payload
            (jwt_with_payload (claims_json ~exp:"-1" ())))
    && Result.is_error
         (AI.decode_agent_identity_jwt_payload
            (jwt_with_payload (claims_json ~exp:"1.5" ()))));
  check "jwt_claims_duplicate_known_field_errors"
    (Result.is_error
       (AI.decode_agent_identity_jwt_payload
          (jwt_with_payload
             (Printf.sprintf
                "{\"iss\":\"a\",\"iss\":\"b\",\"aud\":\"%s\",\"iat\":1,\
                 \"exp\":2,\"agent_runtime_id\":\"r\",\"agent_private_key\":\"k\",\
                 \"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\
                 \"plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":false}"
                AI.agent_identity_jwt_audience))));
  check "jwt_claims_unknown_field_ignored"
    (Result.is_ok
       (AI.decode_agent_identity_jwt_payload
          (jwt_with_payload
             (String.sub (claims_json ()) 0
                (String.length (claims_json ()) - 1)
             ^ ",\"future\":123}"))));

  (* ---- upstream: JWKS verification trio ---- *)
  let now = 1700000000L in
  let good_jwt = signed_rs256_jwt ~kid:"test-key" (claims_json ()) in
  check "jwks_verifies_valid_token"
    (match AI.decode_agent_identity_jwt ~now good_jwt (Some (test_jwks "test-key")) with
    | Ok c ->
        c.jwt_agent_runtime_id = "agent-runtime-id"
        && c.jwt_plan_type = Live.Plan_known Live.Plan_pro
    | Error _ -> false);
  check "jwks_rejects_untrusted_kid"
    (AI.decode_agent_identity_jwt ~now good_jwt (Some (test_jwks "other-key"))
     = Error "agent identity JWT kid test-key is not trusted");
  check "jwks_requires_issuer_and_audience"
    (let payload =
       "{\"iat\":1700000000,\"exp\":4000000000,\
        \"agent_runtime_id\":\"agent-runtime-id\",\"agent_private_key\":\"private-key\",\
        \"account_id\":\"account-id\",\"chatgpt_user_id\":\"user-id\",\
        \"email\":\"user@example.com\",\"plan_type\":\"pro\",\
        \"chatgpt_account_is_fedramp\":false}"
     in
     Result.is_error
       (AI.decode_agent_identity_jwt ~now
          (signed_rs256_jwt ~kid:"test-key" payload)
          (Some (test_jwks "test-key"))));
  check "jwks_rejects_wrong_issuer_audience"
    (let wrong_iss =
       Printf.sprintf
         "{\"iss\":\"https://evil.example\",\"aud\":\"%s\",\"iat\":1,\
          \"exp\":4000000000,\"agent_runtime_id\":\"r\",\"agent_private_key\":\"k\",\
          \"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\"plan_type\":\"pro\",\
          \"chatgpt_account_is_fedramp\":false}"
         AI.agent_identity_jwt_audience
     in
     Result.is_error
       (AI.decode_agent_identity_jwt ~now
          (signed_rs256_jwt ~kid:"test-key" wrong_iss)
          (Some (test_jwks "test-key"))));
  check "jwks_rejects_tampered_payload"
    (let tampered =
       match String.split_on_char '.' good_jwt with
       | [ h; _; s ] -> h ^ "." ^ b64url (claims_json ~plan:"free" ()) ^ "." ^ s
       | _ -> ""
     in
     Result.is_error
       (AI.decode_agent_identity_jwt ~now tampered (Some (test_jwks "test-key"))));
  check "jwks_rejects_alg_none_and_missing_kid"
    (let none_jwt =
       b64url "{\"alg\":\"none\",\"kid\":\"test-key\"}"
       ^ "." ^ b64url (claims_json ()) ^ "." ^ b64url "sig"
     in
     let no_kid =
       b64url "{\"alg\":\"RS256\",\"typ\":\"JWT\"}"
       ^ "." ^ b64url (claims_json ()) ^ "." ^ b64url "sig"
     in
     Result.is_error
       (AI.decode_agent_identity_jwt ~now none_jwt (Some (test_jwks "test-key")))
    && AI.decode_agent_identity_jwt ~now no_kid (Some (test_jwks "test-key"))
       = Error "agent identity JWT header does not include a kid");
  check "jwks_exp_leeway_boundary"
    (let at_boundary =
       signed_rs256_jwt ~kid:"test-key"
         (claims_json ~exp:(Int64.to_string (Int64.sub now 60L)) ())
     in
     let past_boundary =
       signed_rs256_jwt ~kid:"test-key"
         (claims_json ~exp:(Int64.to_string (Int64.sub now 61L)) ())
     in
     Result.is_ok
       (AI.decode_agent_identity_jwt ~now at_boundary
          (Some (test_jwks "test-key")))
    && Result.is_error
         (AI.decode_agent_identity_jwt ~now past_boundary
            (Some (test_jwks "test-key"))));

  (* ---- upstream: chatgpt environment mapping ---- *)
  check "environment_maps_known_urls"
    (AI.environment_of_chatgpt_base_url "https://chatgpt.com/backend-api/codex"
     = Ok AI.Production
    && AI.environment_authapi_base_url AI.Production
       = "https://auth.openai.com/api/accounts"
    && AI.environment_of_chatgpt_base_url
         "https://chatgpt-staging.com/backend-api"
       = Ok AI.Staging
    && AI.environment_authapi_base_url AI.Staging
       = "https://auth.api.openai.org/api/accounts"
    && AI.environment_of_chatgpt_base_url "https://us.chatgpt.com/backend-api"
       = Ok AI.Production
    && AI.environment_of_chatgpt_base_url
         "https://us.chatgpt-staging.com/backend-api"
       = Ok AI.Staging);
  check "environment_path_variants"
    (AI.environment_of_chatgpt_base_url "https://chatgpt.com" = Ok AI.Production
    && AI.environment_of_chatgpt_base_url "https://chatgpt.com/" = Ok AI.Production
    && AI.environment_of_chatgpt_base_url "https://chatgpt.com/codex/"
       = Ok AI.Production
    && AI.environment_of_chatgpt_base_url "https://chat.openai.com/backend-api"
       = Ok AI.Production
    && AI.environment_chatgpt_base_url AI.Production
       = "https://chatgpt.com/backend-api"
    && AI.environment_chatgpt_base_url AI.Staging
       = "https://chatgpt-staging.com/backend-api");
  check "environment_rejects_custom_urls"
    (List.for_all
       (fun base -> Result.is_error (AI.environment_of_chatgpt_base_url base))
       [ "http://localhost:8080"; "http://us.chatgpt.com";
         "https://chatgpt.com.evil.example"; "https://us.chatgpt.com:8443";
         "https://u@us.chatgpt.com"; "https://chatgpt.com/custom" ]);
  check "environment_rejects_query_fragment_password"
    (List.for_all
       (fun base -> Result.is_error (AI.environment_of_chatgpt_base_url base))
       [ "https://chatgpt.com/backend-api?x=1";
         "https://chatgpt.com/backend-api#frag";
         "https://u:p@chatgpt.com/backend-api";
         "https://chatgpt.com:443.evil.example/backend-api";
         "not a url"; "https://evilchatgpt.com/backend-api" ]);

  (* ---- upstream: registration / task / jwks URLs ---- *)
  check "agent_registration_url_appends"
    (AI.agent_registration_url "https://auth.openai.com/api/accounts"
     = "https://auth.openai.com/api/accounts/v1/agent/register"
    && AI.agent_registration_url "http://localhost:8080"
       = "http://localhost:8080/v1/agent/register"
    && AI.agent_registration_url "http://localhost:8080/backend-api"
       = "http://localhost:8080/backend-api/v1/agent/register"
    && AI.agent_registration_url "http://localhost:8080///"
       = "http://localhost:8080/v1/agent/register");
  check "agent_task_registration_url_appends"
    (AI.agent_task_registration_url "https://auth.openai.com/api/accounts"
       "agent-runtime-id"
     = "https://auth.openai.com/api/accounts/v1/agent/agent-runtime-id/task/register"
    && AI.agent_task_registration_url "https://auth.openai.com/api/accounts/"
         "agent-runtime-id"
       = "https://auth.openai.com/api/accounts/v1/agent/agent-runtime-id/task/register"
    && AI.agent_task_registration_url "http://localhost:8080" "agent-runtime-id"
       = "http://localhost:8080/v1/agent/agent-runtime-id/task/register");
  check "jwks_url_wham_route"
    (AI.agent_identity_jwks_url "https://chatgpt.com/backend-api"
     = "https://chatgpt.com/backend-api/wham/agent-identities/jwks"
    && AI.agent_identity_jwks_url "https://chatgpt.com/backend-api/"
       = "https://chatgpt.com/backend-api/wham/agent-identities/jwks");
  check "jwks_url_issuer_base_route"
    (AI.agent_identity_jwks_url "http://localhost:8080/api/codex"
     = "http://localhost:8080/api/codex/agent-identities/jwks"
    && AI.agent_identity_jwks_url "http://localhost:8080/api/codex/"
       = "http://localhost:8080/api/codex/agent-identities/jwks");

  (* ---- upstream: retryable registration errors ---- *)
  check "retryable_accepts_429_and_5xx"
    (AI.is_retryable_registration_error [ AI.Cause_registration_http 429 ]
    && AI.is_retryable_registration_error [ AI.Cause_registration_http 503 ]
    && AI.is_retryable_registration_error
         [ AI.Cause_other; AI.Cause_http_status 500 ]
    && AI.is_retryable_registration_error [ AI.Cause_http_timeout ]
    && AI.is_retryable_registration_error [ AI.Cause_http_connect ]
    && AI.is_retryable_registration_error [ AI.Cause_http_request ]);
  check "retryable_rejects_hard_failures"
    (not (AI.is_retryable_registration_error [ AI.Cause_registration_http 403 ])
    && not (AI.is_retryable_registration_error [ AI.Cause_other ])
    && not (AI.is_retryable_registration_error [])
    && not (AI.is_retryable_registration_error [ AI.Cause_http_status 400 ]));
  check "registration_http_error_display"
    (AI.registration_http_error_to_string
       { AI.reg_operation = "agent task registration"; reg_status = 503;
         reg_body = "" }
     = "agent task registration failed with status 503"
    && AI.registration_http_error_to_string
         { AI.reg_operation = "agent registration"; reg_status = 429;
           reg_body = "rate limited" }
       = "agent registration failed with status 429: rate limited");
  check "registration_error_body_truncation"
    (AI.truncate_registration_error_body (String.make 512 'a')
     = String.make 512 'a'
    && AI.truncate_registration_error_body (String.make 513 'a')
       = String.make 512 'a' ^ "...");

  (* ---- code-derived: ABOM / register request ---- *)
  check "abom_harness_and_location"
    (let vscode = AI.build_abom ~agent_version:"0.0.0" ~os:"linux" AI.Source_vscode in
     let cli = AI.build_abom ~agent_version:"0.0.0" ~os:"macos" AI.Source_cli in
     let sub =
       AI.build_abom ~agent_version:"0.0.0" ~os:"linux"
         (AI.Source_sub_agent "review")
     in
     vscode.abom_agent_harness_id = "codex-app"
     && vscode.abom_running_location = "vscode-linux"
     && cli.abom_agent_harness_id = "codex-cli"
     && cli.abom_running_location = "cli-macos"
     && sub.abom_agent_harness_id = "codex-cli"
     && sub.abom_running_location = "subagent_review-linux");
  check "register_agent_request_shape_and_fedramp_header"
    (let abom = AI.build_abom ~agent_version:"0.0.0" ~os:"linux" AI.Source_cli in
     C.json_to_string
       (AI.register_agent_request_json ~abom ~agent_public_key:"ssh-ed25519 AAA"
          ~capabilities:[ "a"; "b" ])
     = "{\"abom\":{\"agent_version\":\"0.0.0\",\"agent_harness_id\":\"codex-cli\",\
        \"running_location\":\"cli-linux\"},\"agent_public_key\":\"ssh-ed25519 AAA\",\
        \"capabilities\":[\"a\",\"b\"],\"ttl\":null}"
    && AI.register_agent_headers ~is_fedramp_account:true
       = [ ("X-OpenAI-Fedramp", "true") ]
    && AI.register_agent_headers ~is_fedramp_account:false = []);
  check "timeout_constants"
    (AI.agent_task_registration_timeout_secs = 30
    && AI.agent_identity_jwks_timeout_secs = 10
    && AI.agent_registration_timeout_secs = 15);

  (* ---- code-derived: key material derivation ---- *)
  check "key_material_derivation_deterministic"
    (match AI.key_material_of_seed_material (String.make 64 '\x2a') with
    | Error _ -> false
    | Ok material -> (
        match
          AI.seed_of_private_key_pkcs8_base64
            material.gen_private_key_pkcs8_base64
        with
        | Error _ -> false
        | Ok derived_seed ->
            AI.public_key_ssh_of_private_key_pkcs8_base64
              material.gen_private_key_pkcs8_base64
            = Ok material.gen_public_key_ssh
            && String.length derived_seed = 32
            &&
            (* derived seed signs and verifies *)
            let k =
              { AI.key_agent_runtime_id = "agent-1";
                key_private_key_pkcs8_base64 =
                  material.gen_private_key_pkcs8_base64 }
            in
            match AI.sign_task_registration_payload k ~timestamp:"t" with
            | Ok sig_b64 -> (
                match AI.base64_standard_decode sig_b64 with
                | Ok signature ->
                    Pk.Bear_ec.ed_verify (Pk.Bear_ec.ed_public_key derived_seed) "agent-1:t"
                      signature
                | Error _ -> false)
            | Error _ -> false));
  check "key_material_rejects_wrong_seed_length"
    (Result.is_error (AI.key_material_of_seed_material (String.make 63 '\x00')));
  check "ssh_public_key_blob_shape"
    (let ssh = AI.encode_ssh_ed25519_public_key (String.make 32 '\x01') in
     String.sub ssh 0 12 = "ssh-ed25519 "
     &&
     match
       AI.base64_standard_decode
         (String.sub ssh 12 (String.length ssh - 12))
     with
     | Ok blob ->
         String.length blob = 51
         && String.sub blob 4 11 = "ssh-ed25519"
         && String.sub blob 19 32 = String.make 32 '\x01'
     | Error _ -> false);
  check "curve25519_secret_clamped"
    (let secret = AI.curve25519_secret_of_seed seed in
     String.length secret = 32
     && Char.code secret.[0] land 7 = 0
     && Char.code secret.[31] land 0x80 = 0
     && Char.code secret.[31] land 0x40 <> 0);
  check "base64_standard_strictness"
    (AI.base64_standard_decode "aGVsbG8=" = Ok "hello"
    && Result.is_error (AI.base64_standard_decode "aGVsbG8")
    && Result.is_error (AI.base64_standard_decode "aGVs bG8=")
    && Result.is_error (AI.base64_standard_decode "aGVsbG8-"));

  (* ---- code-derived: task-id selection ---- *)
  let unseal_ok ~secret:_ ciphertext = Some ("decrypted:" ^ ciphertext) in
  let unseal_fail ~secret:_ _ = None in
  let resp ?task_id ?task_id_camel ?encrypted ?encrypted_camel () =
    { AI.resp_task_id = task_id; resp_task_id_camel = task_id_camel;
      resp_encrypted_task_id = encrypted;
      resp_encrypted_task_id_camel = encrypted_camel }
  in
  check "task_id_precedence"
    (AI.task_id_from_register_task_response_with ~unseal:unseal_ok key
       (resp ~task_id:"a" ~task_id_camel:"b" ())
     = Ok "a"
    && AI.task_id_from_register_task_response_with ~unseal:unseal_ok key
         (resp ~task_id_camel:"b" ())
       = Ok "b"
    && AI.task_id_from_register_task_response_with ~unseal:unseal_ok key
         (resp ~task_id:"" ~task_id_camel:"b" ())
       = Ok "");
  check "task_id_encrypted_arm"
    (AI.task_id_from_register_task_response_with ~unseal:unseal_ok key
       (resp ~encrypted:(AI.base64_standard_encode "cipher") ())
     = Ok "decrypted:cipher"
    && AI.task_id_from_register_task_response_with ~unseal:unseal_ok key
         (resp ~encrypted_camel:(AI.base64_standard_encode "cipher2") ())
       = Ok "decrypted:cipher2");
  check "task_id_omitted_and_decrypt_errors"
    (AI.task_id_from_register_task_response_with ~unseal:unseal_ok key (resp ())
     = Error "agent task registration response omitted task id"
    && AI.task_id_from_register_task_response_with ~unseal:unseal_ok key
         (resp ~encrypted:"!!!not-base64!!!" ())
       = Error "encrypted task id is not valid base64"
    && AI.task_id_from_register_task_response_with ~unseal:unseal_fail key
         (resp ~encrypted:(AI.base64_standard_encode "cipher") ())
       = Error "failed to decrypt encrypted task id");
  check "register_task_response_json_shape"
    (match
       C.json_parse "{\"taskId\":\"camel\",\"encrypted_task_id\":\"enc\"}"
     with
    | Ok value -> (
        match AI.register_task_response_of_json value with
        | Ok r ->
            r.resp_task_id = None && r.resp_task_id_camel = Some "camel"
            && r.resp_encrypted_task_id = Some "enc"
            && r.resp_encrypted_task_id_camel = None
        | Error _ -> false)
    | Error _ -> false);

  Printf.printf "agent-identity series: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
