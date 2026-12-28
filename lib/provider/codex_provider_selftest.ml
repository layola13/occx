(* Self-check for the provider line (OCCX-012/013/014):
   builds a Responses request body and asserts key fields,
   replays a recorded SSE stream and asserts the event sequence,
   round-trips auth.json and the bundled model catalog. *)

module P = Codex_provider
module J = P.Codex_json

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s\n" name
  end

let () =
  (* --- Responses request body --- *)
  let req =
    {
      (P.Codex_responses.default_request ~model:"gpt-5.5"
         ~input:
           [
             P.Codex_responses.base_instructions_item "You are Codex.";
             P.Codex_responses.user_message "hi";
           ])
      with
      tools =
        Some
          (J.arr
             [
               P.Codex_responses.function_tool ~name:"exec_command"
                 ~description:"Run a command"
                 ~parameters:
                   (J.obj
                      [
                        ("type", J.str "object");
                        ("properties", J.obj []);
                      ])
                 ~strict:false;
               P.Codex_responses.web_search_tool ~external_web_access:true;
             ]);
      reasoning =
        Some
          {
            P.Codex_responses.effort = Some P.Codex_models.Medium;
            summary = Some P.Codex_models.Summary_auto;
            context = None;
          };
      text =
        P.Codex_responses.create_text_param_for_request
          ~verbosity:(Some P.Codex_models.Verbosity_low) ~output_schema:None
          ~output_schema_strict:false;
      prompt_cache_key = Some "thread-123";
    }
  in
  let body = P.Codex_responses.request_to_json req in
  Printf.printf "request body: %s\n" (J.to_string body);
  check "model field" (J.get_string "model" body = Some "gpt-5.5");
  check "stream true" (J.get_bool "stream" body = Some true);
  check "store false" (J.get_bool "store" body = Some false);
  check "tool_choice auto" (J.get_string "tool_choice" body = Some "auto");
  check "parallel_tool_calls true"
    (J.get_bool "parallel_tool_calls" body = Some true);
  check "include reasoning.encrypted_content"
    (J.get "include" body
    = Some (J.arr [ J.str "reasoning.encrypted_content" ]));
  check "no top-level instructions field" (J.get "instructions" body = None);
  check "reasoning effort/summary"
    (match J.get "reasoning" body with
    | Some r ->
        J.get_string "effort" r = Some "medium"
        && J.get_string "summary" r = Some "auto"
    | None -> false);
  check "text verbosity low"
    (match J.get "text" body with
    | Some t -> J.get_string "verbosity" t = Some "low"
    | None -> false);
  check "field order starts model,stream"
    (match body with
    | J.Obj (("model", _) :: ("stream", _) :: _) -> true
    | _ -> false);
  let ws = P.Codex_responses.ws_request_to_json req in
  check "ws frame type response.create"
    (J.get_string "type" ws = Some "response.create");

  (* --- recorded SSE replay --- *)
  let sse =
    String.concat ""
      [
        "event: response.created\n";
        "data: {\"type\":\"response.created\",\"response\":{\"id\":\"resp_1\"}}\n\n";
        "data: {\"type\":\"response.output_item.added\",\"item\":{\"type\":\"message\",\"id\":\"msg_1\",\"role\":\"assistant\",\"content\":[]}}\n\n";
        "data: {\"type\":\"response.output_text.delta\",\"delta\":\"Hel\"}\n\n";
        "data: {\"type\":\"response.output_text.delta\",\"delta\":\"lo\"}\n\n";
        "data: {\"type\":\"response.function_call_arguments.delta\",\"delta\":\"{}\"}\n\n";
        "data: {\"type\":\"response.output_item.done\",\"item\":{\"type\":\"function_call\",\"name\":\"exec_command\",\"call_id\":\"call_1\",\"arguments\":\"{}\"}}\n\n";
        "data: {\"type\":\"response.completed\",\"response\":{\"id\":\"resp_1\",\"usage\":{\"input_tokens\":10,\"input_tokens_details\":{\"cached_tokens\":4},\"output_tokens\":5,\"output_tokens_details\":{\"reasoning_tokens\":2},\"total_tokens\":15},\"end_turn\":true}}\n\n";
        "data: [DONE]\n\n";
      ]
  in
  let events = P.Codex_sse.parse_sse_text sse in
  let names =
    List.map
      (function
        | Ok e -> P.Codex_sse.event_name e
        | Error e -> "error:" ^ P.Codex_api_error.to_string e)
      events
  in
  Printf.printf "sse events: %s\n" (String.concat "," names);
  check "sse event sequence"
    (names
    = [
        "created";
        "output_item_added";
        "output_text_delta";
        "output_text_delta";
        "output_item_done";
        "completed";
      ]);
  check "completed usage"
    (match List.rev events with
    | Ok (P.Codex_sse.Completed { token_usage = Some u; _ }) :: _ ->
        u.input_tokens = 10L && u.cached_input_tokens = 4L
        && u.reasoning_output_tokens = 2L && u.total_tokens = 15L
    | _ -> false);
  (* chunked feeding across block boundaries *)
  let decoder = P.Codex_sse.create_decoder () in
  let half = String.length sse / 2 in
  let first = P.Codex_sse.feed decoder (String.sub sse 0 half) in
  let second =
    P.Codex_sse.feed decoder
      (String.sub sse half (String.length sse - half))
  in
  let evs = first @ second
  in
  check "sse chunked feed same count" (List.length evs = List.length events);
  (* failed response error mapping *)
  let failed =
    P.Codex_sse.parse_sse_text
      "data: {\"type\":\"response.failed\",\"response\":{\"error\":{\"code\":\"context_length_exceeded\",\"message\":\"too long\"}}}\n\n"
  in
  check "response.failed context window"
    (failed = [ Error P.Codex_api_error.Context_window_exceeded ]);

  (* --- auth --- *)
  check "auth mode strings"
    (P.Codex_auth.auth_mode_to_string P.Codex_auth.Api_key = "apikey"
    && P.Codex_auth.auth_mode_to_string P.Codex_auth.Chatgpt = "chatgpt");
  let tmpdir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-provider-selftest-%d" (Unix.getpid ()))
  in
  Unix.mkdir tmpdir 0o700;
  (match P.Codex_auth.login_with_api_key tmpdir "sk-test-1234567890abcd" with
  | Ok () -> check "login_with_api_key writes" true
  | Error e -> check ("login_with_api_key writes: " ^ e) false);
  let perms = (Unix.stat (P.Codex_auth.auth_json_path tmpdir)).Unix.st_perm in
  check "auth.json mode 0600" (perms land 0o777 = 0o600);
  (match P.Codex_auth.load_auth_file tmpdir with
  | Ok (Some auth) ->
      check "auth.json round-trip mode"
        (P.Codex_auth.effective_auth_mode auth = Some P.Codex_auth.Api_key);
      let status = P.Codex_auth.login_status_of_auth (Some auth) in
      Printf.printf "login status: %s\n" (String.concat " / " status.lines);
      check "login status wording"
        (status.exit_code = 0
        && List.hd status.lines = "API key configured - sk-test-***0abcd")
  | _ -> check "auth.json round-trip" false);
  (match P.Codex_auth.logout_file tmpdir with
  | Ok true -> check "logout removes" true
  | _ -> check "logout removes" false);
  check "not logged in status"
    ((P.Codex_auth.login_status_of_auth None).lines = [ "Not logged in" ]);
  (* PKCE S256 known vector: RFC 7636 appendix B *)
  let pkce =
    P.Codex_auth.pkce_of_verifier
      "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
  in
  check "pkce S256 RFC7636 vector"
    (pkce.code_challenge = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM");
  let url =
    P.Codex_auth.build_authorize_url ~issuer:P.Codex_auth.default_issuer
      ~client_id:P.Codex_auth.client_id
      ~redirect_uri:(P.Codex_auth.redirect_uri_for_port 1455) ~pkce
      ~state:"state123" ()
  in
  Printf.printf "authorize url: %s\n" url;
  check "authorize url params"
    (P.Codex_encoding_utilities.starts_with
       ~prefix:"https://auth.openai.com/oauth/authorize?response_type=code&"
       url);

  (* --- models --- *)
  (match P.Codex_models.bundled_models () with
  | Error e -> check ("bundled models parse: " ^ e) false
  | Ok models ->
      Printf.printf "bundled models: %d\n" (List.length models);
      check "bundled models non-empty" (List.length models > 0);
      check "visible models sorted by priority"
        (match P.Codex_models.visible_models models with
        | first :: _ -> first.priority = 1
        | [] -> false);
      (match models with
      | m :: _ ->
          check "model round-trip slug"
            (match
               P.Codex_models.model_info_of_json
                 (P.Codex_models.model_info_to_json m)
             with
            | Ok m2 -> m2.slug = m.slug && m2.display_name = m.display_name
            | Error _ -> false);
          check "instructions template present"
            (P.Codex_models.instructions_template m <> None)
      | [] -> check "bundled models head" false));


  (* --- second pass: retry / rate limits --- *)
  let policy =
    {
      P.Codex_retry.max_attempts = 4L;
      base_delay_ms = 200L;
      retry_on =
        { retry_429 = false; retry_5xx = true; retry_transport = true };
    }
  in
  check "retry 5xx yes"
    (P.Codex_retry.should_retry policy
       (P.Codex_retry.Http { status = 503; retry_after_ms = None })
       ~attempt:0L);
  check "retry 429 no when disabled"
    (not
       (P.Codex_retry.should_retry policy
          (P.Codex_retry.Http { status = 429; retry_after_ms = None })
          ~attempt:0L));
  check "retry exhausted"
    (not
       (P.Codex_retry.should_retry policy P.Codex_retry.Timeout ~attempt:4L));
  check "backoff attempt0 = base"
    (P.Codex_retry.backoff_with_jitter ~base_delay_ms:200L ~attempt:0L
       ~jitter:1.0
    = 200L);
  check "backoff attempt3 = 4x base at jitter 1"
    (P.Codex_retry.backoff_with_jitter ~base_delay_ms:200L ~attempt:3L
       ~jitter:1.0
    = 800L);
  let attempts = ref 0 in
  (match
     P.Codex_retry.run_with_retry policy ~sleep_ms:(fun _ -> ())
       ~on_retry:(fun ~attempt:_ ~delay_ms:_ -> ())
       (fun _ ->
         incr attempts;
         if !attempts < 3 then Error P.Codex_retry.Timeout else Ok 42)
   with
  | Ok 42 -> check "run_with_retry eventually ok" (!attempts = 3)
  | _ -> check "run_with_retry eventually ok" false);
  let rl =
    P.Codex_retry.parse_all_rate_limits
      [
        ("x-codex-primary-used-percent", "12.5");
        ("x-codex-primary-window-minutes", "60");
        ("x-codex-secondary-primary-used-percent", "80");
      ]
  in
  check "rate limit families" (List.length rl = 2);
  check "rate limit primary percent"
    (match rl with
    | first :: _ -> (
        match first.primary with
        | Some w -> w.used_percent = 12.5 && w.window_minutes = Some 60L
        | None -> false)
    | [] -> false);
  check "rate limit event"
    (match
       P.Codex_retry.parse_rate_limit_event
         "{\"type\":\"codex.rate_limits\",\"rate_limits\":{\"primary\":{\"used_percent\":50,\"window_minutes\":300,\"reset_at\":123}}}"
     with
    | Some snap -> (
        match snap.primary with
        | Some w -> w.used_percent = 50.0 && w.resets_at = Some 123L
        | None -> false)
    | None -> false);

  (* --- http client policy --- *)
  check "chatgpt host exact" (P.Codex_http_client.is_allowed_chatgpt_host "chatgpt.com");
  check "chatgpt host suffix trick rejected"
    (not (P.Codex_http_client.is_allowed_chatgpt_host "evilchatgpt.com"));
  check "openai api url supported"
    (P.Codex_http_client.is_openai_api_url "https://api.openai.com/v1");
  check "openai api url bad port unsupported"
    (P.Codex_http_client.classify_openai_api_url
       "https://api.openai.com:8443/v1"
    = P.Codex_http_client.Unsupported);
  check "validate endpoint loopback http"
    (match
       P.Codex_http_client.validate_endpoint_url "http://127.0.0.1:8080/v1"
         "base_url"
     with
    | Ok _ -> true
    | Error _ -> false);
  check "validate endpoint rejects userinfo"
    (match
       P.Codex_http_client.validate_endpoint_url "https://user@example.com/v1"
         "base_url"
     with
    | Error _ -> true
    | Ok _ -> false);
  check "proxy env https order"
    (match
       P.Codex_http_client.resolve_proxy_route
         ~getenv:(function
           | "HTTPS_PROXY" -> Some "http://proxy:3128"
           | _ -> None)
         P.Codex_http_client.Respect_system_proxy "https://api.openai.com/v1"
     with
    | P.Codex_http_client.Proxy { url; _ } -> url = "http://proxy:3128"
    | _ -> false);
  check "request id summary"
    (P.Codex_http_client.request_id_summary [ ("x-request-id", "req_1") ]
    = "x-request-id: req_1");

  (* --- provider info --- *)
  let built_ins =
    P.Codex_provider_info.built_in_model_providers ~version:"0.0.0-test" None
  in
  check "built-in providers count" (List.length built_ins = 6);
  check "wire api chat removed"
    (match P.Codex_provider_info.wire_api_of_string "chat" with
    | Error msg -> msg = P.Codex_provider_info.chat_wire_api_removed_error
    | Ok _ -> false);
  let openai = List.assoc "openai" built_ins in
  check "openai provider defaults"
    (openai.requires_openai_auth && openai.supports_websockets);
  check "request retries capped"
    (P.Codex_provider_info.request_max_retries
       { openai with request_max_retries = Some 1000L }
    = 100L);
  check "aws+websockets conflict wording"
    (match
       P.Codex_provider_info.validate
         {
           P.Codex_provider_info.default with
           supports_websockets = true;
           aws =
             Some
               {
                 profile = None;
                 region = None;
                 credential_export = None;
                 auth_refresh = None;
               };
         }
     with
    | Error msg ->
        msg = "provider aws cannot be combined with supports_websockets"
    | Ok () -> false);
  check "merge bedrock override rejects name change"
    (match
       P.Codex_provider_info.merge_configured_model_providers
         ~is_allowed_chatgpt_host:P.Codex_http_client.is_allowed_chatgpt_host
         built_ins
         [
           ( "amazon-bedrock",
             { P.Codex_provider_info.default with name = "Custom" } );
         ]
     with
    | Error _ -> true
    | Ok _ -> false);
  check "oss provider env port"
    ((P.Codex_provider_info.create_oss_provider 11434).name = "gpt-oss");

  (* --- keyring / auth modes --- *)
  check "store key shape"
    (let k = P.Codex_keyring.compute_store_key "/tmp" in
     String.length k = 20 && String.sub k 0 4 = "cli|");
  check "memory keyring round-trip"
    (match
       P.Codex_keyring.Memory_store.save ~service:"Codex Auth"
         ~account:"cli|test" ~value:"secret-value"
     with
    | Ok () -> (
        match
          P.Codex_keyring.Memory_store.load ~service:"Codex Auth"
            ~account:"cli|test"
        with
        | Ok (Some v) -> v = "secret-value"
        | _ -> false)
    | Error _ -> false);
  check "classify PAT"
    (match P.Codex_auth_modes.classify_codex_access_token "at-xyz" with
    | P.Codex_auth_modes.Personal_access_token _ -> true
    | _ -> false);
  check "fedramp api key marker"
    (P.Codex_auth_modes.is_fedramp_api_key "sk-proj-fedramp-abc");
  check "prefer device login headless"
    (P.Codex_auth_modes.prefer_device_login ~getenv:(fun _ -> None) ());
  check "credential export runs command"
    (match
       P.Codex_auth_modes.run_credential_export ~provider:"test"
         {
           P.Codex_provider_info.command = "printf";
           args = [ "hello" ];
           timeout_ms = 5000L;
         }
     with
    | Ok out -> out = "hello"
    | Error _ -> false);
  check "ephemeral auth store round-trip"
    (let auth =
       {
         P.Codex_auth.empty_auth with
         auth_mode = Some P.Codex_auth.Api_key;
         openai_api_key = Some "sk-test";
       }
     in
     match
       P.Codex_auth_modes.save_auth ~codex_home:"/tmp/occx-selftest"
         ~mode:P.Codex_auth_modes.Ephemeral auth
     with
     | Ok () -> (
         match
           P.Codex_auth_modes.load_auth ~codex_home:"/tmp/occx-selftest"
             ~mode:P.Codex_auth_modes.Ephemeral
         with
         | Ok (Some loaded) -> loaded.openai_api_key = Some "sk-test"
         | _ -> false)
     | Error _ -> false);

  (* --- bedrock / gcp --- *)
  check "bedrock region supported"
    (P.Codex_bedrock.is_supported_amazon_bedrock_region "us-east-1");
  check "bedrock region unsupported wording"
    (match P.Codex_bedrock.bedrock_mantle_base_url "us-west-1" with
    | Error msg ->
        msg = "Fatal error: Amazon Bedrock does not support region `us-west-1`"
    | Ok _ -> false);
  (* AWS SigV4 documentation example vector *)
  (match
     P.Codex_bedrock.sigv4_sign
       ~keys:
         {
           P.Codex_bedrock.access_key_id = "SYNTHETICKEYID";
           secret_access_key =
             "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY";
           session_token = None;
         }
       ~region:"us-east-1" ~service:"service" ~meth:"GET"
       ~url:"https://example.amazonaws.com/" ~headers:[] ~body:""
       ~amz_date:"20150830T123600Z" ~date_stamp:"20150830"
   with
  | Ok headers ->
      check "sigv4 known vector"
        (match List.assoc_opt "authorization" headers with
        | Some auth ->
            P.Codex_encoding_utilities.ends_with
              ~suffix:
                "Signature=726c5c4879a6b4ccbbd3b24edbd6b8826d34f87450fbbf4e85546fc7ba9c1642"
              auth
        | None -> false)
  | Error _ -> check "sigv4 known vector" false);
  check "gcp vertex url"
    (match
       P.Codex_bedrock.vertex_base_url
         {
           P.Codex_provider_info.default with
           name = P.Codex_provider_info.gcp_provider_name;
           project_id = Some "my-project";
         }
         ~environment_project:None ~environment_location:None
     with
    | Ok url ->
        url
        = "https://aiplatform.googleapis.com/v1/projects/my-project/locations/global/publishers/openai/v1"
    | Error _ -> false);
  check "gcp vertex missing project"
    (match
       P.Codex_bedrock.vertex_base_url P.Codex_provider_info.default
         ~environment_project:None ~environment_location:None
     with
    | Error _ -> true
    | Ok _ -> false);

  (* --- backend / secrets / endpoints --- *)
  check "backend wham url"
    (P.Codex_backend.accounts_check_url "https://chatgpt.com/backend-api"
       P.Codex_backend.Chatgpt_api
    = "https://chatgpt.com/backend-api/wham/accounts/check");
  check "redact bearer"
    (P.Codex_backend.redact_secrets
       "Authorization: Bearer abcdefghijklmnopqrstuvwxyz012345"
    = "Authorization: Bearer [REDACTED_SECRET]");
  check "secret name validation"
    (match P.Codex_backend.secret_name_create "CODEX_AUTH" with
    | Ok _ -> true
    | Error _ -> false);
  check "usage nanos parse/format"
    (match P.Codex_api_endpoints.parse_usd_nanos "12.50" with
    | Some n -> P.Codex_api_endpoints.format_usd_nanos n = "12.5"
    | None -> false);
  check "realtime path v1"
    (P.Codex_api_endpoints.realtime_websocket_path
       P.Codex_api_endpoints.Realtime_v1 "/v1"
    = "/v1/realtime");
  check "ws url swap"
    (P.Codex_responses_websocket.to_websocket_url "https://api.openai.com/v1/responses"
    = Some "wss://api.openai.com/v1/responses");
  check "models refresh strategy gate"
    (not
       (P.Codex_models.should_fetch ~strategy:P.Codex_models.Offline
          ~cache_fresh:false));


  (* --- platform proxy / retry / auth / models precision --- *)
  (let module PP = P.Codex_platform_proxy in
   let origin =
     match PP.request_origin_parse "https://Example.COM/path" with
     | Some o -> o
     | None -> { PP.scheme = ""; host = ""; port = 0 }
   in
   check "origin default port + lowercase host"
     (origin.PP.port = 443 && origin.PP.host = "example.com");
   check "parse_proxy_list directive"
     (PP.parse_proxy_list "PROXY proxy.example:8080; DIRECT" "https"
      = PP.Pl_proxy "http://proxy.example:8080");
   check "parse_proxy_list socks unsupported then direct"
     (PP.parse_proxy_list "SOCKS5 proxy.example:1080; DIRECT" "https"
      = PP.Pl_direct);
   check "parse_proxy_list key token scheme match"
     (PP.parse_proxy_list "https=proxy.example:8080" "https"
      = PP.Pl_proxy "http://proxy.example:8080");
   check "proxy bypass <local>"
     (PP.proxy_bypass_matches_origin "<local>;example.com"
        { PP.scheme = "https"; host = "intranet"; port = 443 });
   check "no_proxy suffix + port"
     (PP.no_proxy_matches_origin ".example.com:8443"
        { PP.scheme = "https"; host = "api.example.com"; port = 8443 }
      && not
           (PP.no_proxy_matches_origin ".example.com:8443"
              { PP.scheme = "https"; host = "api.example.com"; port = 443 }));
   check "macos https entry is http tunnel url"
     (PP.proxy_array_decision
        ~execute_pac:(fun _ -> Error P.Codex_http_client.Proxy_resolution_unavailable)
        [
          {
            PP.cf_type = Some PP.cf_proxy_type_https;
            cf_host = Some "proxy.example";
            cf_port = Some 8080;
            cf_pac_url = None;
            cf_pac_script = None;
          };
        ]
      = PP.Sp_proxy "http://proxy.example:8080");
   check "windows static proxy with bypass"
     (PP.windows_resolve
        ~ie_config:
          (Ok
             {
               PP.auto_detect = false;
               auto_config_url = None;
               static_proxy = Some "proxy.example:8080";
               proxy_bypass = Some "example.com";
             })
        ~winhttp_resolve:(fun _ _ _ -> PP.Sp_direct)
        "https://example.com/" origin
      = PP.Sp_direct);
   check "winhttp timeout classification"
     (PP.classify_winhttp_error 12002
      = P.Codex_http_client.Connect_timeout);
   check "windows replacement hardlink refused"
     (match
        PP.windows_replacement_plan ~destination_exists:true
          ~number_of_links:2 ~has_parent:true
      with
     | Error PP.Hard_linked_destination -> true
     | _ -> false);
   check "proxy env empty upper blocks lowercase"
     (P.Codex_http_client.proxy_env_value
        (function "HTTPS_PROXY" -> Some "" | "https_proxy" -> Some "x" | _ -> None)
        "HTTPS_PROXY"
      = None));
  (let module R = P.Codex_retry in
   check "backoff saturates"
     (R.backoff_with_jitter ~base_delay_ms:1000L ~attempt:100L ~jitter:1.0
      = Int64.max_int);
   check "rate limit header no trim"
     (R.parse_rate_limit_for_limit
        [ ("x-codex-primary-used-percent", " 12.5") ] None
      |> Option.map (fun s -> s.R.primary)
      = Some None);
   check "reached type enum only"
     (R.parse_rate_limit_reached_type
        [ ("x-codex-rate-limit-reached-type", "bogus") ]
      = None
      && R.parse_rate_limit_reached_type
           [ ("x-codex-rate-limit-reached-type", " rate_limit_reached ") ]
         = Some "rate_limit_reached");
   check "rate limit event strict window"
     (R.parse_rate_limit_event
        {|{"type":"codex.rate_limits","rate_limits":{"primary":{"window_minutes":60}}}|}
      = None);
   check "rate limit event unknown plan"
     (match
        R.parse_rate_limit_event
          {|{"type":"codex.rate_limits","plan_type":"future_plan"}|}
      with
     | Some s -> s.R.plan_type = Some "unknown"
     | None -> false));
  (let module AM = P.Codex_auth_modes in
   check "telemetry configured bucket"
     ((AM.collect_auth_env_telemetry ~getenv:(fun _ -> None)
         ~provider_env_key:(Some "MY_KEY") ())
        .AM.provider_env_key_name
      = Some "configured");
   check "try_parse_error_message"
     (AM.try_parse_error_message {|{"error":{"message":"boom"}}|} = "boom"
      && AM.try_parse_error_message "" = "Unknown error");
   check "external bearer program resolution"
     (AM.resolve_provider_auth_program ~command:"bin/token" ~cwd:"/work"
      = "/work/bin/token"
      && AM.resolve_provider_auth_program ~command:"token" ~cwd:"/work"
         = "token");
   check "same_source identical api key"
     (AM.same_source
        (Some (AM.api_key_auth_of_key "k"))
        (Some (AM.api_key_auth_of_key "k"))
      && not
           (AM.same_source
              (Some (AM.api_key_auth_of_key "k"))
              (Some (AM.api_key_auth_of_key "other")))));
  (let module MR = P.Codex_models_refresh in
   let manager =
     MR.create_manager ~codex_home:"/tmp/occx-selftest-models"
       ~source:MR.Default_catalog ~supports_gateway:false
       ~remote_only_auth:false ~identity:(fun () -> Some "id-1")
       ~supports_api_key_models:true ~uses_api_key_auth:(fun () -> true)
       ~api_key_discovery_enabled:false ()
   in
   (* upstream: supports_api_key_discovery ignores the enabled
      flag; api_key_discovery_disabled carries the opt-out *)
   check "api key discovery disabled gate"
     (MR.api_key_discovery_disabled manager
      && MR.supports_api_key_discovery manager));

  (* --- login callback server loopback --- *)
  (let options =
     {
       (P.Codex_login_flow.default_server_options
          ~codex_home:"/tmp/occx-selftest-login")
       with
       port = 14559;
       open_browser = false;
       force_state = Some "selftest-state";
     }
   in
   match P.Codex_login_flow.run_login_server options with
   | Error e -> check ("login server bind: " ^ e) false
   | Ok server ->
       check "login server auth url"
         (P.Codex_encoding_utilities.starts_with
            ~prefix:"https://auth.openai.com/oauth/authorize?"
            server.auth_url);
       (match Unix.fork () with
       | 0 ->
           (* child: serve until cancel *)
           (match P.Codex_login_flow.block_until_done server with
           | Error "Login cancelled" -> Unix._exit 42
           | _ -> Unix._exit 1)
       | pid ->
           let http_get path =
             let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
             Unix.connect fd
               (Unix.ADDR_INET (Unix.inet_addr_loopback, 14559));
             let req =
               Printf.sprintf "GET %s HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n" path
             in
             ignore (Unix.write_substring fd req 0 (String.length req));
             let buf = Buffer.create 256 in
             let chunk = Bytes.create 1024 in
             (try
                let rec go () =
                  let n = Unix.read fd chunk 0 (Bytes.length chunk) in
                  if n > 0 then begin
                    Buffer.add_subbytes buf chunk 0 n;
                    go ()
                  end
                in
                go ()
              with Unix.Unix_error _ -> ());
             Unix.close fd;
             Buffer.contents buf
           in
           let not_found = http_get "/nope" in
           check "login server 404"
             (P.Codex_encoding_utilities.starts_with ~prefix:"HTTP/1.1 404" not_found);
           let mismatch =
             http_get "/auth/callback?code=x&state=wrong"
           in
           check "login server state mismatch 400"
             (P.Codex_encoding_utilities.starts_with ~prefix:"HTTP/1.1 400" mismatch);
           let cancelled = http_get "/cancel" in
           check "login server cancel body"
             (P.Codex_encoding_utilities.ends_with ~suffix:"Login cancelled" cancelled);
           let _, status = Unix.waitpid [] pid in
           check "login server exits cancelled"
             (status = Unix.WEXITED 42)));

  (* --- turn assembly / compaction / metadata events --- *)
  let module TA = P.Codex_turn_assembly in
  check "personality spellings"
    (TA.personality_of_string "friendly" = Some TA.Friendly
     && TA.personality_to_string TA.Pragmatic = "pragmatic");
  check "without update plan strips section"
    (TA.without_update_plan_instructions
       "# A\n\n## `update_plan`\n\nuse it\n\n## B\n\nkeep\n"
     = "# A\n\n## B\n\nkeep\n");
  check "configuration update dedup keeps latest"
    (let item n =
       J.obj
         [ ("type", J.str "configuration_update"); ("n", J.int n) ]
     in
     TA.dedup_configuration_updates [ item 1; item 2 ]
     = [ item 2 ]);
  check "comp hash changed needs both"
    (TA.comp_hash_changed (Some "a") (Some "b")
     && not (TA.comp_hash_changed None (Some "b")));
  check "summary message detection"
    (TA.is_summary_message (TA.summary_prefix ^ "\nbody"));
  check "approx tokens ceil bytes/4"
    (TA.approx_token_count "12345" = 2L);
  check "pat status display"
    (P.Codex_auth_modes.pat_metadata_status_error 401
     = "personal access token metadata request failed with status 401 \
        Unauthorized");
  check "bootstrap classify wording"
    ((P.Codex_auth_modes.classify_bootstrap_error
        ~operation:"agent identity registration"
        (P.Codex_auth_modes.retryable_registration_error "boom"))
       .P.Codex_auth_modes.bootstrap_message
     = "agent identity bootstrap unavailable after 3 attempts during \
        agent identity registration: retryable agent identity \
        registration failure: boom");
  check "ws wrapped previous response retryable"
    (match
       P.Codex_responses_websocket.map_wrapped_websocket_error_event ~now_epoch_ms:0L
         "{\"type\":\"error\",\"error\":{\"code\":\
          \"previous_response_not_found\"}}"
     with
    | Some (P.Codex_api_error.Retryable { message; _ }) ->
        message = P.Codex_responses_websocket.previous_response_not_found_message
    | _ -> false);
  check "sse metadata events order"
    (let ev =
       P.Codex_sse.stream_event_of_json
         (match
            J.of_string
              "{\"type\":\"response.metadata\",\"response_id\":\"r1\",\
               \"metadata\":{\"openai_verification_recommendation\":\
               [\"trusted_access_for_cyber\"],\
               \"guardian\":{\"item_id\":\"i1\",\"requires_review\":true}}}"
          with
         | Ok j -> j
         | Error _ -> J.null)
     in
     match ev with
     | Some ev ->
         List.map P.Codex_sse.event_name
           (P.Codex_sse.metadata_events ev None)
         = [ "model_verifications"; "guardian_assessment" ]
     | None -> false);
  check "rate limit snapshot json skips normal slug"
    (let snap =
       P.Codex_retry.parse_default_rate_limit
         [ ("x-codex-primary-used-percent", "12.5") ]
     in
     match snap with
     | Some snap ->
         J.get "normal_model_slug"
           (P.Codex_retry.rate_limit_snapshot_to_json snap)
         = None
     | None -> false);

  check "oauth rejection display redacts secret"
    (let detail =
       P.Codex_login_flow.parse_token_error_detail ~secrets:[ "s3cr3t" ]
         "{\"error\":\"invalid_grant\",\"error_description\":\"bad s3cr3t\"}"
     in
     detail.P.Codex_login_flow.detail_display_message = "bad [REDACTED]"
     && detail.P.Codex_login_flow.detail_error_code = Some "invalid_grant");
  check "oauth error body limit omits oversized"
    (P.Codex_login_flow.apply_error_body_limit
       (P.Codex_login_flow.Bytes 4) [ "abc"; "de" ]
     = Ok "");
  check "oauth refresh json sorted with reason"
    (J.to_string
       (P.Codex_auth.refresh_request_json_with ~client_id:"c"
          ~refresh_token:"r" ~resource:None
          ~refresh_reason:(Some P.Codex_auth.Refresh_forced))
     = "{\"client_id\":\"c\",\"grant_type\":\"refresh_token\",\"refresh_reason\":\"forced\",\"refresh_token\":\"r\"}");
  check "sanitize url redacts code"
    (P.Codex_encoding_utilities.sanitize_url_for_logging
       "https://user:pw@example.com/cb?code=abc&x=1#frag"
     = "https://example.com/cb?code=%3Credacted%3E&x=1");
  check "guardian replay retains called function only"
    (let declaration =
       match
         J.of_string
           "{\"type\":\"namespace\",\"name\":\"mcp\",\"description\":\"\",\"tools\":[{\"type\":\"function\",\"name\":\"a\",\"description\":\"d\",\"strict\":false,\"parameters\":{}},{\"type\":\"function\",\"name\":\"b\",\"description\":\"d\",\"strict\":false,\"parameters\":{}},{\"type\":\"custom\",\"name\":\"a\",\"description\":\"d\",\"format\":{\"type\":\"grammar\",\"syntax\":\"lark\",\"definition\":\"x\"}}]}"
       with
       | Ok j -> j
       | Error _ -> J.null
     in
     let input =
       match
         J.of_string
           "[{\"type\":\"function_call\",\"namespace\":\"mcp\",\"name\":\"a\"}]"
       with
       | Ok (J.Arr items) -> items
       | _ -> []
     in
     let tools = P.Codex_guardian_reviewer.guardian_replay_tools declaration input in
     J.to_string tools
     = "[{\"type\":\"namespace\",\"name\":\"mcp\",\"description\":\"Tools in the mcp namespace.\",\"tools\":[{\"type\":\"function\",\"name\":\"a\",\"description\":\"d\",\"strict\":false,\"defer_loading\":true,\"parameters\":{}}]}]");
  check "turn metadata guardian trigger"
    (let tm =
       {
         (P.Codex_guardian_reviewer.turn_metadata_create
            ~installation_id:"i" ~session_id:"s" ~thread_id:"t"
            ~window_id:"w")
         with
         P.Codex_guardian_reviewer.tm_request_kind =
           Some P.Codex_guardian_reviewer.Request_turn;
         tm_turn_trigger = Some "guardian_review";
       }
     in
     match P.Codex_guardian_reviewer.turn_metadata_json tm with
     | Some json ->
         P.Codex_encoding_utilities.contains_substring json
           "\"turn_trigger\":\"guardian_review\""
     | None -> false);
  check "rate limit snapshot strict rejects missing field"
    (P.Codex_retry.rate_limit_snapshot_of_json
       (J.obj [ ("limit_id", J.str "codex") ])
     = None);
  check "realtime response queue defers"
    (let queue = P.Codex_realtime.response_create_queue_create () in
     P.Codex_realtime.response_create_mark_started queue;
     P.Codex_realtime.response_create_request queue
     = P.Codex_realtime.Defer_create
     && P.Codex_realtime.response_create_mark_finished queue
        = P.Codex_realtime.Send_create_now);
  check "bedrock map expired signature"
    (match
       P.Codex_bedrock.map_bedrock_api_error_full
         (P.Codex_bedrock.Bedrock_http_error
            {
              bedrock_status = 401;
              bedrock_body = "Signature expired: x";
              bedrock_retry_after_seconds = Some 3.0;
            })
     with
     | P.Codex_bedrock.Bedrock_unexpected_status
         { bedrock_user_message = Some _; bedrock_retry_after_seconds = Some 3.0; _ } ->
         true
     | _ -> false);

  check "sentry dsn envelope url"
    (match P.Codex_sentry_feedback.parse_dsn P.Codex_sentry_feedback.sentry_dsn with
     | Ok dsn ->
         P.Codex_sentry_feedback.envelope_api_url dsn
         = "https://o33249.ingest.us.sentry.io/api/4510195390611458/envelope/"
     | Error _ -> false);
  check "sentry rate limit quota"
    (P.Codex_sentry_feedback.sentry_rate_limit_delay [ "30:error;transaction" ]
     = Some 30.0
     && P.Codex_sentry_feedback.sentry_rate_limit_delay [ "30:transaction" ]
        = None);
  check "guardian assessment scored"
    (match
       P.Codex_guardian_call.parse_guardian_assessment
         "{\"p_deny\": 80}" (Some 5000)
     with
     | Ok a -> a.outcome = P.Codex_guardian_call.Deny
     | Error _ -> false);
  check "guardian circuit breaker cyber"
    (let breaker = P.Codex_guardian_call.circuit_create () in
     match
       P.Codex_guardian_call.circuit_record_denial breaker ~turn_id:"t"
         ~policy:P.Codex_guardian_call.Cyber_model_policy
     with
     | P.Codex_guardian_call.Interrupt_turn _ -> true
     | Continue -> false);
  check "webrtc frame roundtrip"
    (match
       P.Codex_webrtc_signaling.encode_frame
         (P.Codex_webrtc_signaling.Hello
            { protocol = 1; build_commit = "abc" })
     with
     | Ok frame -> (
         match P.Codex_webrtc_signaling.decode_frame frame with
         | Ok (Some (P.Codex_webrtc_signaling.Hello { protocol = 1; _ })) ->
             true
         | _ -> false)
     | Error _ -> false);
  check "remote control target normalize"
    (match
       P.Codex_remote_control.normalize_remote_control_url
         "https://chatgpt.com/backend-api"
     with
     | Ok target ->
         target.websocket_url
         = "wss://chatgpt.com/backend-api/wham/remote/control/server"
         && target.enroll_url
            = "https://chatgpt.com/backend-api/wham/remote/control/server/enroll"
     | Error _ -> false);
  check "remote control rejects evil host"
    (match
       P.Codex_remote_control.normalize_remote_control_url
         "https://chatgpt.com.evil.com/backend-api"
     with
     | Error _ -> true
     | Ok _ -> false);
  check "plugin fetch scope + id validation"
    (P.Codex_plugin_fetch.scope_api_value P.Codex_plugin_fetch.Global_scope
     = "GLOBAL"
     && P.Codex_plugin_fetch.is_valid_remote_plugin_id "abc-1_~"
     && not (P.Codex_plugin_fetch.is_valid_remote_plugin_id "a/b"));
  check "api bridge 429 quota ladder"
    (match
       P.Codex_api_error.map_transport_http ~status:429 ~headers:[]
         ~body:"{\"error\":{\"type\":\"insufficient_quota\"}}" ()
     with
     | P.Codex_api_error.Err_quota_exceeded, None -> true
     | _ -> false);
  check "oauth error page renders"
    (let page =
       P.Codex_login_flow.render_login_error_page ~message:"<bad>"
         ~error_code:(Some "code&value")
         ~error_description:(Some "\"quoted\"")
     in
     P.Codex_encoding_utilities.contains_substring page "&lt;bad&gt;"
     && P.Codex_encoding_utilities.contains_substring page "code&amp;value");

  (* --- differential fix round: protocol error wording --- *)
  check "401 unexpected status wording"
    (P.Codex_api_error.to_string
       (P.Codex_transport.http_error_of_body
          ~url:"http://127.0.0.1:18404/v1/responses"
          ~headers:[ ("x-request-id", "req_mock_1") ] ~status:401
          "{\"error\": {\"message\": \"mock error 401\", \"type\": \"mock_error\", \"code\": \"mock_code\"}}")
     = "unexpected status 401 Unauthorized: mock error 401, url: \
        http://127.0.0.1:18404/v1/responses, request id: req_mock_1");
  check "500 high demand wording"
    (P.Codex_api_error.to_string
       (P.Codex_transport.http_error_of_body ~status:500
          "{\"error\": {\"message\": \"mock error 500\"}}")
     = "We\u{2019}re currently experiencing high demand, which may \
        cause temporary errors.");
  check "stream closed protocol wording"
    (P.Codex_api_error.to_string
       (P.Codex_transport.protocol_error_of_api_error
          P.Codex_sse.stream_closed_error)
     = "stream disconnected before completion: stream closed before \
        response.completed");
  check "retry policy classification"
    (P.Codex_api_error.retry_policy_of_codex_err
       P.Codex_api_error.Err_internal_server_error
     = P.Codex_api_error.Retry_backoff
     && P.Codex_api_error.retry_policy_of_codex_err
          P.Codex_api_error.Err_quota_exceeded
        = P.Codex_api_error.Retry_never
     && P.Codex_api_error.retry_delay_ms
          P.Codex_api_error.Err_server_overloaded ~retry_count:1
          ~server_retry_after_ms:None
        = None);
  check "default request reasoning summary auto"
    (let req =
       P.Codex_responses.default_request ~model:"gpt-mock"
         ~input:[ P.Codex_responses.user_message "hi" ]
     in
     let body = P.Codex_responses.request_to_json req in
     match J.get "reasoning" body with
     | Some reasoning -> J.get_string "summary" reasoning = Some "auto"
     | None -> false);
  check "exec assembly metadata and headers"
    (let identity =
       {
         P.Codex_responses.installation_id =
           "ceed8cc4-60aa-4a42-b6de-3de041dab09e";
         session_id = "thread-1";
         thread_id = "thread-1";
         turn_id = "turn-1";
         window_number = 0;
         context_window_id = "ctx-1";
         agent_name = "/root";
         metadata =
           {
             P.Codex_responses.default_turn_metadata_fields with
             thread_source = Some "user";
             turn_trigger = Some "exec";
             sandbox = Some "seccomp";
             sandbox_mode = Some "read-only";
             auto_review_enabled = Some false;
             analytics_enabled = Some true;
             extra = [ ("model", "gpt-mock") ];
           };
       }
     in
     let request, headers =
       P.Codex_responses.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ P.Codex_responses.user_message "hi" ] ~tools:None
     in
     request.P.Codex_responses.prompt_cache_key = Some "thread-1"
     && List.assoc_opt "x-codex-window-id" headers = Some "thread-1:0"
     && List.assoc_opt "x-codex-beta-features" headers
        = Some "remote_compaction_v2"
     && List.mem_assoc "originator" headers
     && List.mem_assoc "user-agent" headers
     && (match request.P.Codex_responses.client_metadata with
        | Some metadata ->
            List.assoc_opt "x-codex-installation-id" metadata
            = Some "ceed8cc4-60aa-4a42-b6de-3de041dab09e"
        | None -> false));
  check "user agent shape"
    (let ua = P.Codex_auth.get_codex_user_agent () in
     P.Codex_encoding_utilities.contains_substring ua
       ("/" ^ P.Codex_auth.build_version ^ " ("));
  check "installation id persists"
    (let dir =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-install-id-%d" (Unix.getpid ()))
     in
     match P.Codex_auth.resolve_installation_id dir with
     | Ok first -> (
         match P.Codex_auth.resolve_installation_id dir with
         | Ok second -> first = second && P.Codex_auth.uuid_parseable first
         | Error _ -> false)
     | Error _ -> false);
  check "oauth session refresh effect persists"
    (let saved = ref None in
     let storage = P.Codex_oauth_session_store.In_memory saved in
     let config =
       {
         P.Codex_provider_info.authorization_url =
           "https://example.com/oauth/authorize";
         token_url = "https://example.com/oauth/token";
         device_authorization_url = None;
         client_id = "client-1";
         scopes = [];
         resource = None;
         redirect_port = None;
         credentials_store = P.Codex_provider_info.File;
       }
     in
     let previous =
       {
         P.Codex_oauth_session_store.access_token = "old-access";
         authorization_id = Some "auth-1";
         refresh_token = Some "old-refresh";
         expires_at = Some 0L;
       }
     in
     let send _req =
       Ok
         {
           P.Codex_transport.status = 200;
           headers = [];
           body =
             "{\"access_token\":\"new-access\",\"token_type\":\"Bearer\",\"expires_in\":3600}";
         }
     in
     match
       P.Codex_oauth_session_store.refresh_stored_token_with ~send ~storage
         ~credential_id:"provider-oauth|abc" ~config (Some previous)
     with
     | P.Codex_oauth_session_store.Refreshed stored ->
         stored.P.Codex_oauth_session_store.access_token = "new-access"
         && stored.P.Codex_oauth_session_store.refresh_token
            = Some "old-refresh"
         && !saved <> None
     | _ -> false);
  check "oauth session refresh invalid_grant needs login"
    (let saved = ref None in
     let storage = P.Codex_oauth_session_store.In_memory saved in
     let config =
       {
         P.Codex_provider_info.authorization_url =
           "https://example.com/oauth/authorize";
         token_url = "https://example.com/oauth/token";
         device_authorization_url = None;
         client_id = "client-1";
         scopes = [];
         resource = None;
         redirect_port = None;
         credentials_store = P.Codex_provider_info.File;
       }
     in
     let previous =
       {
         P.Codex_oauth_session_store.access_token = "old-access";
         authorization_id = None;
         refresh_token = Some "old-refresh";
         expires_at = None;
       }
     in
     let send _req =
       Ok
         {
           P.Codex_transport.status = 400;
           headers = [];
           body = "{\"error\":\"invalid_grant\"}";
         }
     in
     match
       P.Codex_oauth_session_store.refresh_stored_token_with ~send ~storage
         ~credential_id:"provider-oauth|abc" ~config (Some previous)
     with
     | P.Codex_oauth_session_store.Login_required_outcome -> true
     | _ -> false);

  (* --- fix round 2 --- *)
  check "usage limit snapshot arms"
    (let body =
       "{\"error\":{\"type\":\"usage_limit_reached\",\"plan_type\":\"prolite\"}}"
     in
     let err headers =
       P.Codex_transport.http_error_of_body ~status:429 ~headers body
       |> P.Codex_api_error.to_string
     in
     P.Codex_encoding_utilities.contains_substring
       (err [ ("x-codex-limit-name", "codex_other") ])
       "usage limit for codex_other. Switch to another model now"
     && P.Codex_encoding_utilities.contains_substring
          (err
             [ ("x-codex-rate-limit-reached-type",
                "workspace_member_credits_depleted") ])
          "Ask your workspace owner to refill"
     && P.Codex_encoding_utilities.contains_substring
          (err [ ("x-codex-promo-message", "Promo text") ])
          "usage limit. Promo text, or try again later."
     && P.Codex_encoding_utilities.contains_substring (err [])
          "purchase more credits or try again later.");
  check "json float shortest and ascii"
    (J.float_to_string 1.0 = "1.0" && J.float_to_string 0.1 = "0.1"
     && J.float_to_string 100.0 = "100.0"
     && J.float_to_string 12.5 = "12.5"
     && J.to_ascii_string (J.obj [ ("k", J.str "\u{4e2d}\u{1f600}") ])
        = "{\"k\":\"\\u4e2d\\ud83d\\ude00\"}"
     && J.to_string_pretty (J.obj [ ("a", J.Num "1e2") ])
        = "{\n  \"a\": 100.0\n}");
  check "login status and logout effects"
    (let dir =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-login-status-%d" (Unix.getpid ()))
     in
     (try Unix.mkdir dir 0o755 with _ -> ());
     let status =
       P.Codex_auth_modes.run_login_status ~codex_home:dir
         ~mode:P.Codex_auth_modes.File
     in
     let logout =
       P.Codex_auth_modes.run_logout ~codex_home:dir
         ~mode:P.Codex_auth_modes.File
     in
     status.P.Codex_auth.lines = [ "Not logged in" ]
     && status.exit_code = 1 && logout.lines = [ "Not logged in" ]
     && logout.exit_code = 0);
  check "history flock excludes flock holder"
    (let dir =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-history-flock-%d" (Unix.getpid ()))
     in
     (try Unix.mkdir dir 0o755 with _ -> ());
     let path = Filename.concat dir "history.jsonl" in
     let oc = open_out path in
     close_out oc;
     match
       P.Codex_message_history_store.acquire_flock ~path ~shared:false
     with
     | P.Codex_message_history_store.Flock_acquired holder ->
         let contended =
           P.Codex_message_history_store.acquire_flock ~path ~shared:false
           = P.Codex_message_history_store.Flock_contended
         in
         P.Codex_message_history_store.release_flock holder;
         let reacquired =
           match
             P.Codex_message_history_store.acquire_flock ~path
               ~shared:true
           with
           | P.Codex_message_history_store.Flock_acquired holder2 ->
               P.Codex_message_history_store.release_flock holder2;
               true
           | _ -> false
         in
         contended && reacquired
     | _ -> false);
  check "transport header order and stream-fields exclusion"
    (let captured = ref [] in
     let send_streaming_idle ~idle_timeout_ms:_ ~activity:_ (req : P.Codex_transport.http_request) ~on_head
         _on_chunk =
       captured := req.P.Codex_transport.headers;
       on_head 500 [];
       Ok (500, [])
     in
     let identity =
       P.Codex_responses.exec_identity ~installation_id:"inst-1"
         ~session_id:"thread-1" ~thread_id:"thread-1" ~turn_id:"turn-1"
         ~window_number:0 ~context_window_id:"ctx-1" ~agent_name:"/root"
     in
     let request, headers =
       P.Codex_responses.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ P.Codex_responses.user_message "hi" ] ~tools:None
     in
     let _outcome =
       P.Codex_transport.stream_responses_attempt ~send_streaming_idle
         ~base_url:"http://127.0.0.1:1/v1" ~headers ~request
         ~on_event:(fun _ -> ()) ()
     in
     let names = List.map fst !captured in
     let rec index_of name i = function
       | [] -> -1
       | x :: rest -> if x = name then i else index_of name (i + 1) rest
     in
     index_of "x-codex-beta-features" 0 names
     < index_of "x-codex-window-id" 0 names
     && index_of "x-codex-window-id" 0 names
        < index_of "x-codex-turn-metadata" 0 names
     && index_of "accept" 0 names < index_of "content-type" 0 names
     && List.assoc_opt "x-codex-exclude-stream-fields" !captured
        = Some "delta.sequence_number,reasoning.added.encrypted_content");

  check "fuzzy fold full unicode tables"
    (P.Codex_json_cache_utilities.fuzzy_match "\u{10400}abc" "\u{10428}"
     = Some ([ 0 ], -100l)
     && P.Codex_json_cache_utilities.fm_fold_char 0xb5 = [ 0x3bc ]
     && P.Codex_json_cache_utilities.fuzzy_match "ΟΣ" "ος"
        = Some ([ 0; 1 ], -100l));
  check "otlp proto3 json enum spellings"
    (let module O = P.Codex_otlp_wire_codec in
     let module J = P.Codex_json in
     O.enum_of_json O.span_kind_names (Some (J.Str "SPAN_KIND_SERVER"))
     = Some 2
     && O.enum_of_json O.span_kind_names (Some (J.Num "2")) = Some 2
     && O.enum_of_json O.severity_number_names
          (Some (J.Str "SEVERITY_NUMBER_ERROR"))
        = Some 17
     && O.enum_of_json O.status_code_names
          (Some (J.Str "STATUS_CODE_NOPE"))
        = None
     && O.enum_name_of_value O.aggregation_temporality_names 2
        = Some "AGGREGATION_TEMPORALITY_CUMULATIVE");
  check "sleep inhibitor pdeathsig shim plan"
    (let module S = P.Codex_sleep_inhibitor_backends in
     S.program_on_path "python3"
     && not (S.program_on_path "codex-no-such-backend-xyz")
     && S.parent_death_signal_action (S.parent_death_signal_plan 42) 42
        = None
     && S.parent_death_signal_action (S.parent_death_signal_plan 42) 7
        = Some "SIGTERM");


  check "zstd full frame compresses and stream flushes"
    (let module Z = P.Codex_zstd_fse in
     let json =
       String.concat ""
         (List.init 200 (fun i ->
              Printf.sprintf
                "{\"model\":\"gpt-mock\",\"input\":\"hello %d\",\"stream\":true},"
                i))
     in
     let frame = Z.zstd_compress_full json in
     let encoder = Z.zstd_stream_encoder_create () in
     let first = Z.zstd_stream_encode encoder json in
     let second = Z.zstd_stream_encode encoder json in
     String.length frame < String.length json / 2
     && String.sub frame 0 4 = "\x28\xb5\x2f\xfd"
     && String.sub first 0 4 = "\x28\xb5\x2f\xfd"
     && String.sub second 0 4 <> "\x28\xb5\x2f\xfd"
     && String.length (Z.zstd_compress_full "") > 0);
  check "rollout archive packing and retry"
    (let module S = P.Codex_sentry_feedback in
     let att filename content_type buffer =
       { S.filename; content_type = Some content_type; buffer }
     in
     let jsonl = "{\"message\":\"old\"}\n{\"message\":\"more\"}\n" in
     let rollouts =
       {
         S.selected_rollouts =
           [
             att "rollout-a.jsonl" "text/plain" jsonl;
             att "run:notes.jsonl" S.rollout_content_type jsonl;
           ];
         rollout_images =
           Some (att "images.db" "application/vnd.sqlite3" "image database");
         rollout_omissions = None;
       }
     in
     match
       S.upload_rollouts ~event_id:"evt-1" ~paths:[] rollouts
         ~max_bytes:(200 * 1024 * 1024)
     with
     | [ Ok archive ] ->
         archive.S.filename = "rollouts.tar.gz"
         && archive.S.content_type = Some "application/gzip"
         && String.sub archive.S.buffer 0 2 = "\x1f\x8b"
     | _ -> false);
  check "feedback zip export budgets and names"
    (let module S = P.Codex_sentry_feedback in
     let dir = Filename.temp_file "occx-feedback-" "" in
     Unix.unlink dir;
     Unix.mkdir dir 0o755;
     let path = Filename.concat dir "feedback.zip" in
     let att filename buffer =
       { S.filename; content_type = None; buffer }
     in
     let result =
       S.save_feedback_archive ~path ~report:"{}"
         ~attachments:
           [
             S.Archive_owned (att "../../same.log" "first");
             S.Archive_owned (att "../../same.log" "second");
           ]
         ~rollouts:S.empty_feedback_rollouts
         ~limits:S.default_archive_limits
     in
     let again =
       S.save_feedback_archive ~path ~report:"{}" ~attachments:[]
         ~rollouts:S.empty_feedback_rollouts
         ~limits:S.default_archive_limits
     in
     result = Ok ()
     && again = Error "feedback save path already exists"
     && Sys.file_exists path);
  check "exec identity defaults and execution metadata"
    (let identity =
       P.Codex_responses.exec_identity ~installation_id:"inst"
         ~session_id:"thread-1" ~thread_id:"thread-1" ~turn_id:"turn-1"
         ~window_number:0 ~context_window_id:"thread-1" ~agent_name:""
     in
     let _request, headers =
       P.Codex_responses.assemble_exec_request ~identity
         ~model:"gpt-mock"
         ~input:[ P.Codex_responses.user_message "hi" ] ~tools:None
     in
     let tm = List.assoc "x-codex-turn-metadata" headers in
     let contains sub =
       let n = String.length tm and m = String.length sub in
       let rec go i = i + m <= n && (String.sub tm i m = sub || go (i + 1)) in
       go 0
     in
     identity.P.Codex_responses.agent_name = "/root"
     && identity.P.Codex_responses.context_window_id <> "thread-1"
     && contains "\"agent_name\":\"/root\""
     && contains "\"auto_review_enabled\":false"
     && contains "\"analytics_enabled\":true"
     && contains "\"model\":\"gpt-mock\""
     && contains "\"turn_started_at_unix_ms\":");
  check "exec identity thread source and trigger defaults"
    (let identity =
       P.Codex_responses.exec_identity ~installation_id:"inst"
         ~session_id:"thread-1" ~thread_id:"thread-1" ~turn_id:"turn-1"
         ~window_number:0 ~context_window_id:"ctx" ~agent_name:"/root"
     in
     identity.P.Codex_responses.metadata.thread_source = Some "user"
     && identity.P.Codex_responses.metadata.turn_trigger = Some "exec");
  check "sandbox tags mapping"
    (let module R = P.Codex_responses in
     R.sandbox_tags ~profile:R.Sandbox_disabled ()
     = ("none", "danger-full-access")
     && R.sandbox_tags ~profile:R.Sandbox_external ()
        = ("external", "external-sandbox")
     && R.sandbox_tags
          ~profile:
            (R.Sandbox_managed
               {
                 network_enabled = false;
                 fs_kind = `Restricted;
                 full_disk_write = false;
                 has_writable_roots = false;
               })
          ()
        = ("seccomp", "read-only")
     && R.sandbox_tags
          ~profile:
            (R.Sandbox_managed
               {
                 network_enabled = true;
                 fs_kind = `Restricted;
                 full_disk_write = false;
                 has_writable_roots = true;
               })
          ()
        = ("seccomp", "workspace-write")
     && R.sandbox_tags
          ~profile:
            (R.Sandbox_managed
               {
                 network_enabled = true;
                 fs_kind = `Unrestricted;
                 full_disk_write = true;
                 has_writable_roots = true;
               })
          ()
        = ("none", "danger-full-access"));
  check "terminal user agent token table"
    (let token env =
       P.Codex_auth.terminal_user_agent_token_of_env (fun name ->
           List.assoc_opt name env)
     in
     token [ ("TERM", "xterm-256color") ] = "xterm-256color"
     && token
          [
            ("TERM_PROGRAM", "tmux");
            ("TERM_PROGRAM_VERSION", "3.4");
            ("TERM", "screen-256color");
          ]
        = "screen-256color"
     && token [ ("TERM_PROGRAM", "iTerm.app"); ("TERM_PROGRAM_VERSION", "3.5") ]
        = "iTerm.app/3.5"
     && token [ ("TERM_PROGRAM", "  "); ("TERM", "dumb") ] = "dumb"
     && token [ ("KITTY_WINDOW_ID", "1"); ("TERM", "xterm-kitty") ]
        = "kitty"
     && token [ ("WEZTERM_VERSION", "20240203"); ("TERM", "xterm") ]
        = "WezTerm/20240203"
     && token [ ("GHOSTTY_RESOURCES_DIR", "/x"); ("TERM", "xterm") ]
        = "Ghostty"
     && token [ ("VTE_VERSION", "7600") ] = "VTE/7600"
     && token [ ("TERM", "rxvt-unicode-256color+extra") ]
        = "rxvt-unicode-256color_extra"
     && token [] = "unknown");
  check "header value validity http crate semantics"
    (P.Codex_auth.header_value_valid ""
     && P.Codex_auth.header_value_valid "codex_exec"
     && not (P.Codex_auth.header_value_valid "bad\nvalue")
     && not (P.Codex_auth.header_value_valid "bad\x7fvalue")
     && P.Codex_auth.is_first_party_chat_originator "codex_atlas"
     && not (P.Codex_auth.is_first_party_chat_originator "codex_cli_rs"));
  check "native http head shape and applicability"
    (let module N = P.Codex_native_http in
     let req =
       {
         N.meth = "POST";
         url = "http://127.0.0.1:18931/v1/responses";
         headers =
           [
             ("x-codex-beta-features", "remote_compaction_v2");
             ("accept", "text/event-stream");
             ("content-type", "application/json");
             ("originator", "codex_exec");
             ("user-agent", "codex_exec/0.164.0-alpha.9");
           ];
         body = Some "{}";
         client_identity = None;
       }
     in
     match P.Codex_http_client.parse_url req.N.url with
     | Some u ->
         N.build_request_head req u
         = "POST /v1/responses HTTP/1.1\r\n\
            x-codex-beta-features: remote_compaction_v2\r\n\
            accept: text/event-stream\r\n\
            content-type: application/json\r\n\
            originator: codex_exec\r\n\
            user-agent: codex_exec/0.164.0-alpha.9\r\n\
            host: 127.0.0.1:18931\r\n\
            content-length: 2\r\n\r\n"
         && N.applicable "http://127.0.0.1:18931/v1/responses"
         && N.applicable "https://127.0.0.1:8443/v1/responses"
         && not (N.applicable "http://user@example.com/v1")
     | None -> false);
  check "proxy connect head shape and credential decoding"
    (let module N = P.Codex_native_http in
     let proxy_of url =
       match P.Codex_http_client.parse_url url with
       | Some proxy -> proxy
       | None -> assert false
     in
     N.connect_head ~host:"api.example.com" ~port:443
       (proxy_of "http://127.0.0.1:8080")
     = "CONNECT api.example.com:443 HTTP/1.1\r\n\
        Host: api.example.com:443\r\n\r\n"
     && N.connect_head ~host:"127.0.0.1" ~port:8443
          (proxy_of "http://user%40corp:p%3Ass@127.0.0.1:8080")
        = "CONNECT 127.0.0.1:8443 HTTP/1.1\r\n\
           Host: 127.0.0.1:8443\r\n\
           Proxy-Authorization: Basic dXNlckBjb3JwOnA6c3M=\r\n\r\n"
     && N.percent_decode "a%2fb%zz%" = "a/b%zz%");
  check "bundled fallback base instructions supply"
    (let module I = P.Codex_instructions in
     let module G = P.Codex_gateway_discovery in
     String.length I.fallback_base_instructions = 20903
     && String.sub I.fallback_base_instructions 0 44
        = "You are a coding agent running in the Codex "
     && I.render_model_instructions
          (G.model_info_from_slug_bundled "gpt-mock")
        = I.fallback_base_instructions
     && (match
           I.instruction_prefix_items ~config_override:None
             ~inherited:None
             ~model:(G.model_info_from_slug_bundled "gpt-mock")
             ~developer_instructions:(Some "dev note") ~agents:None
         with
         | [ base; developer ] ->
             P.Codex_json.get_string "role" base = Some "developer"
             && P.Codex_json.get_string "role" developer
                = Some "developer"
         | _ -> false));
  check "sandbox mode supply mapping"
    (let module R = P.Codex_responses in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"ctx" ~agent_name:"/root"
     in
     let tags mode =
       match R.with_sandbox_mode identity ~mode () with
       | Some stamped ->
           ( stamped.R.metadata.R.sandbox,
             stamped.R.metadata.R.sandbox_mode )
       | None -> (None, None)
     in
     tags "read-only" = (Some "seccomp", Some "read-only")
     && tags "workspace-write"
        = (Some "seccomp", Some "workspace-write")
     && tags "danger-full-access"
        = (Some "none", Some "danger-full-access")
     && tags "external-sandbox"
        = (Some "external", Some "external-sandbox")
     && tags "bogus" = (None, None)
     && identity.R.metadata.R.sandbox = Some "seccomp"
     && identity.R.metadata.R.sandbox_mode = Some "read-only");
  check "assemble exec developer prefix supply"
    (let module R = P.Codex_responses in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"ctx" ~agent_name:"/root"
     in
     let roles input =
       List.map
         (fun item -> P.Codex_json.get_string "role" item)
         input
     in
     let request, _headers =
       R.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ R.user_message "hi" ] ~tools:None
     in
     let again, _ =
       R.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:request.R.input ~tools:None
     in
     let supplied, _ =
       R.assemble_exec_request_supplied ~identity ~model:"gpt-mock"
         ~prefix_items:[] ~input:[ R.user_message "hi" ] ~tools:None
     in
     roles request.R.input
     = [ Some "developer"; Some "developer"; Some "user"; Some "user" ]
     && roles again.R.input = roles request.R.input
     && roles supplied.R.input = [ Some "user" ]
     && String.length (R.base_instructions_for_slug "gpt-mock")
        = 20903);
  check "default prefix permissions and environment supply"
    (let module R = P.Codex_responses in
     let saved_sandbox = Sys.getenv_opt "OCCX_RESOLVED_SANDBOX_MODE" in
     let saved_approval =
       Sys.getenv_opt "OCCX_RESOLVED_APPROVAL_POLICY"
     in
     Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE" "read-only";
     Unix.putenv "OCCX_RESOLVED_APPROVAL_POLICY" "never";
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"ctx" ~agent_name:"/root"
     in
     let text_of item =
       match P.Codex_json.get "content" item with
       | Some (P.Codex_json.Arr parts) ->
           Some
             (String.concat "\n"
                (List.filter_map
                   (P.Codex_json.get_string "text")
                   parts))
       | _ -> None
     in
     let contains text sub =
       match text with
       | Some text ->
           P.Codex_encoding_utilities.contains_substring text sub
       | None -> false
     in
     let request, _ =
       R.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ R.user_message "hi" ] ~tools:None
     in
     let workspace =
       match R.with_sandbox_mode identity ~mode:"workspace-write" () with
       | Some stamped -> stamped
       | None -> identity
     in
     let ws_request, _ =
       R.assemble_exec_request ~identity:workspace ~model:"gpt-mock"
         ~input:[ R.user_message "hi" ] ~tools:None
     in
     (match request.R.input with
      | [ _base; permissions; environment; _user ] ->
          contains (text_of permissions)
            "`sandbox_mode` is `read-only`"
          && contains (text_of permissions)
               "Approval policy is currently never. Do not provide"
          && contains (text_of environment) "<environment_context>"
          && contains (text_of environment)
               "<entry access=\"read\"><special>:root</special></entry>"
      | _ -> false)
     && (match ws_request.R.input with
         | [ _base; permissions; environment; _user ] ->
             contains (text_of permissions)
               "`sandbox_mode` is `workspace-write`"
             && contains (text_of permissions) "The writable roots are"
             && contains (text_of environment) ":slash_tmp"
             && contains (text_of environment) "/.git</path>"
         | _ -> false)
     && R.permissions_instructions_text ~mode:"danger-full-access"
          ~cwd:"/work" ~approval:"never" ()
        = "<permissions instructions>\nFilesystem sandboxing defines \
           which files can be read or written. `sandbox_mode` is \
           `danger-full-access`: No filesystem sandboxing - all \
           commands are permitted. Network access is enabled.\n\
           Approval policy is currently never.\n\
           </permissions instructions>"
     &&
     (Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE"
        (Option.value saved_sandbox ~default:"");
      Unix.putenv "OCCX_RESOLVED_APPROVAL_POLICY"
        (Option.value saved_approval ~default:"");
      true));

  (* Sandbox provider-surface probes: permissions prompt
     matrix (3 sandbox modes x approval arms), the -s
     differential (changing the bridged sandbox mode must
     change the prompt), approval never must not promise a
     popup, web_search supply is sandbox-independent, and
     every supplied tool reaches the model face. *)
  check "sandbox permissions prompt matrix and negative probes"
    (let module R = P.Codex_responses in
     let contains text sub =
       P.Codex_encoding_utilities.contains_substring text sub
     in
     let text mode approval =
       R.permissions_instructions_text ~mode ~cwd:"/work"
         ?approval ()
     in
     let modes =
       [ "read-only"; "workspace-write"; "danger-full-access" ]
     in
     (* every mode renders its own sandbox sentence *)
     List.for_all
       (fun mode ->
         contains (text mode (Some "never"))
           ("`sandbox_mode` is `" ^ mode ^ "`"))
       modes
     (* approval arms are pairwise distinct per mode *)
     && List.for_all
          (fun mode ->
            let never = text mode (Some "never") in
            let on_request = text mode (Some "on-request") in
            let untrusted = text mode (Some "untrusted") in
            never <> on_request && never <> untrusted
            && on_request <> untrusted
            && contains on_request "# Escalation Requests"
            && contains on_request "## prefix_rule guidance"
            && contains untrusted "`unless-trusted`")
          modes
     (* default approval is on-request, not never *)
     && text "read-only" None = text "read-only" (Some "on-request")
     (* negative probe: never must not promise a popup /
        escalation path in any mode *)
     && List.for_all
          (fun mode ->
            let never = text mode (Some "never") in
            contains never "Approval policy is currently never."
            && (not (contains never "require_escalated"))
            && (not (contains never "# Escalation Requests"))
            && not (contains never "approved by the user"))
          modes
     (* danger + never + network restricted keeps the long
        never text; network enabled uses the short arm *)
     && contains
          (R.permissions_instructions_text
             ~mode:"danger-full-access" ~cwd:"/work"
             ~network_enabled:false ~approval:"never" ())
          "Do not provide the `sandbox_permissions`"
     && (not
           (contains
              (R.permissions_instructions_text
                 ~mode:"danger-full-access" ~cwd:"/work"
                 ~network_enabled:true ~approval:"never" ())
              "Do not provide"))
     (* granular renders prompted vs rejected categories,
        not the on-request escalation text *)
     && (let granular =
           R.permissions_instructions_text ~mode:"workspace-write"
             ~cwd:"/work" ~approval:"granular"
             ~granular:(true, false, false, false, true) ()
         in
         contains granular "Approval policy is `granular`."
         && contains granular
              "may still prompt the user when needed:\n\
               - `sandbox_approval`\n- `mcp_elicitations`"
         && contains granular
              "automatically rejected instead of prompting the \
               user:\n- `rules`\n- `skill_approval`"
         && not (contains granular "# Escalation Requests"))
     (* feature gates swap in the permission-request rule
        and request_permissions tool section *)
     && (let gated =
           R.permissions_instructions_text ~mode:"workspace-write"
             ~cwd:"/work" ~approval:"on-request"
             ~exec_permission_approvals:true
             ~request_permissions_tool:true ()
         in
         contains gated "# Permission Requests"
         && contains gated "with_additional_permissions"
         && contains gated "# request_permissions Tool")
     (* auto_review suffix on prompting arms, never on never *)
     && contains
          (R.permissions_instructions_text ~mode:"workspace-write"
             ~cwd:"/work" ~approval:"on-request"
             ~reviewer:"auto_review" ())
          "`approvals_reviewer` is `auto_review`"
     && (not
           (contains
              (R.permissions_instructions_text
                 ~mode:"workspace-write" ~cwd:"/work"
                 ~approval:"never" ~reviewer:"auto_review" ())
              "auto_review"))
     (* writable-root singular/plural *)
     && contains
          (R.permissions_instructions_text ~mode:"workspace-write"
             ~cwd:"/work" ~writable_roots:[ "/only" ]
             ~approval:"never" ())
          "The writable root is `/only`."
     && contains
          (R.permissions_instructions_text ~mode:"workspace-write"
             ~cwd:"/work" ~writable_roots:[ "/b"; "/a" ]
             ~approval:"never" ())
          "The writable roots are `/a`, `/b`.");
  check "sandbox -s bridge differential changes prompt"
    (let module R = P.Codex_responses in
     let saved =
       List.map
         (fun key -> (key, Sys.getenv_opt key))
         [ "OCCX_RESOLVED_SANDBOX_MODE";
           "OCCX_RESOLVED_APPROVAL_POLICY"; "CODEX_HOME" ]
     in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-provider-sandbox-probe-"
         ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     Unix.putenv "CODEX_HOME" home;
     Unix.putenv "OCCX_RESOLVED_APPROVAL_POLICY" "never";
     let prompt_for mode =
       Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE" mode;
       let identity =
         R.exec_identity ~installation_id:"inst" ~session_id:"s"
           ~thread_id:"t" ~turn_id:"turn" ~window_number:0
           ~context_window_id:"ctx" ~agent_name:"/root"
       in
       let request, _ =
         R.assemble_exec_request ~identity ~model:"gpt-mock"
           ~input:[ R.user_message "hi" ] ~tools:None
       in
       String.concat "\n"
         (List.filter_map
            (fun item ->
              match P.Codex_json.get "content" item with
              | Some (P.Codex_json.Arr parts) ->
                  Some
                    (String.concat "\n"
                       (List.filter_map
                          (P.Codex_json.get_string "text")
                          parts))
              | _ -> None)
            request.R.input)
     in
     let read_only = prompt_for "read-only" in
     let workspace = prompt_for "workspace-write" in
     let danger = prompt_for "danger-full-access" in
     List.iter
       (fun (key, value) ->
         Unix.putenv key (Option.value value ~default:""))
       saved;
     let contains text sub =
       P.Codex_encoding_utilities.contains_substring text sub
     in
     read_only <> workspace && workspace <> danger
     && read_only <> danger
     && contains read_only "`sandbox_mode` is `read-only`"
     && contains workspace "`sandbox_mode` is `workspace-write`"
     && contains danger "`sandbox_mode` is `danger-full-access`"
     && contains danger "Approval policy is currently never.\n");
  check "web_search supply sandbox-independent, tools complete"
    (let module D = P.Codex_default_tool_supply in
     let saved =
       List.map
         (fun key -> (key, Sys.getenv_opt key))
         [ "OCCX_RESOLVED_SANDBOX_MODE"; "OCCX_RESOLVED_WEB_SEARCH";
           "CODEX_HOME" ]
     in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-provider-websearch-probe-"
         ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     Unix.putenv "CODEX_HOME" home;
     let fn name =
       J.obj
         [ ("type", J.str "function"); ("name", J.str name);
           ("description", J.str "x"); ("strict", J.bool false);
           ("parameters", J.obj [ ("type", J.str "object") ]) ]
     in
     let supplied =
       J.arr
         [ fn "exec_command"; fn "write_stdin"; fn "view_image";
           fn "update_plan"; fn "custom_tool";
           J.obj [ ("type", J.str "web_search") ] ]
     in
     let complete () =
       match D.complete_default_tools ~model:"gpt-mock" (Some supplied) with
       | Some (J.Arr items) -> items
       | _ -> []
     in
     let names items =
       List.filter_map (J.get_string "name") items
     in
     let web_search items =
       List.find_opt
         (fun tool -> J.get_string "type" tool = Some "web_search")
         items
     in
     (* live web search is external in every sandbox mode,
        including read-only: the hosted tool is not gated
        by the filesystem sandbox *)
     Unix.putenv "OCCX_RESOLVED_WEB_SEARCH" "live";
     let live_by_mode =
       List.map
         (fun mode ->
           Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE" mode;
           web_search (complete ()))
         [ "read-only"; "workspace-write"; "danger-full-access" ]
     in
     (* disabled drops it in every mode *)
     Unix.putenv "OCCX_RESOLVED_WEB_SEARCH" "disabled";
     let disabled_by_mode =
       List.map
         (fun mode ->
           Unix.putenv "OCCX_RESOLVED_SANDBOX_MODE" mode;
           web_search (complete ()))
         [ "read-only"; "workspace-write"; "danger-full-access" ]
     in
     Unix.putenv "OCCX_RESOLVED_WEB_SEARCH" "cached";
     let items = complete () in
     List.iter
       (fun (key, value) ->
         Unix.putenv key (Option.value value ~default:""))
       saved;
     List.for_all
       (function
         | Some tool ->
             J.get "external_web_access" tool = Some (J.Bool true)
         | None -> false)
       live_by_mode
     && List.for_all (fun tool -> tool = None) disabled_by_mode
     (* every supplied registered tool reaches the model
        face (request_user_input is added, none dropped) *)
     && List.for_all
          (fun name -> List.mem name (names items))
          [ "exec_command"; "write_stdin"; "view_image";
            "update_plan"; "custom_tool" ]
     && web_search items <> None);

  check "skills catalog discovery and rendering"
    (let module S = P.Codex_skills_catalog in
     let base =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-skills-%d" (Unix.getpid ()))
     in
     let mkdir_p path =
       let rec go dir =
         if dir <> "/" && dir <> "." && not (Sys.file_exists dir)
         then begin
           go (Filename.dirname dir);
           Unix.mkdir dir 0o755
         end
       in
       go path
     in
     let write_skill dir name description =
       mkdir_p dir;
       let oc = open_out (Filename.concat dir "SKILL.md") in
       Printf.fprintf oc "---\nname: %s\ndescription: %s\n---\nBody\n"
         name description;
       close_out oc
     in
     let work = Filename.concat base "work" in
     let home = Filename.concat base "home" in
     let userhome = Filename.concat base "userhome" in
     write_skill
       (Filename.concat work ".codex/skills/proj-skill")
       "proj-skill" "Proj thing.";
     write_skill
       (Filename.concat home "skills/my-skill")
       "\"my-skill\"" "\"Does my thing.\"";
     write_skill
       (Filename.concat home "skills/.system/sys-skill")
       "sys-skill" "System thing.";
     write_skill
       (Filename.concat userhome ".agents/skills/agent-skill")
       "agent-skill" "Agent thing.";
     write_skill
       (Filename.concat work ".agents/skills/repo-skill")
       "repo-skill" "Repo thing.";
     let saved_home = Sys.getenv_opt "HOME" in
     let saved_codex_home = Sys.getenv_opt "CODEX_HOME" in
     Unix.putenv "HOME" userhome;
     Unix.putenv "CODEX_HOME" home;
     let rendered = S.skills_instructions_text ~include_usage:false ~cwd:work in
     (match saved_home with
      | Some value -> Unix.putenv "HOME" value
      | None -> Unix.putenv "HOME" "");
     (match saved_codex_home with
      | Some value -> Unix.putenv "CODEX_HOME" value
      | None -> Unix.putenv "CODEX_HOME" "");
     match rendered with
     | Some text ->
         let contains sub =
           P.Codex_encoding_utilities.contains_substring text sub
         in
         let index_of sub =
           let rec go i =
             if i + String.length sub > String.length text then -1
             else if String.sub text i (String.length sub) = sub
             then i
             else go (i + 1)
           in
           go 0
         in
         contains
           (Printf.sprintf "- `r0` = `%s/.codex/skills`" work)
         && contains
              (Printf.sprintf "- `r3` = `%s/skills/.system`" home)
         (* discovery installs the embedded system skills
            (wiping the planted .system cache, as upstream)
            and explicit-only system skills stay unlisted *)
         && not (contains "sys-skill")
         && contains "- imagegen: Generate or edit raster images"
         && contains "(file: r3/imagegen/SKILL.md)"
         && contains "- openai-docs:"
         && contains "- skill-creator:"
         && contains "- skill-installer:"
         && not (contains "- review-agent:")
         && not (contains "- create-statusline:")
         && not (contains "- match-settings-to-the-task:")
         && contains "- my-skill: Does my thing. (file: r1/my-skill/SKILL.md)"
         && index_of "- imagegen" < index_of "- proj-skill"
         && index_of "- proj-skill" < index_of "- repo-skill"
         && index_of "- repo-skill" < index_of "- agent-skill"
         && index_of "- agent-skill" < index_of "- my-skill"
     | None -> false);
  check "bundled skills disabled and config sandbox default"
    (let base =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-config-%d" (Unix.getpid ()))
     in
     let home = Filename.concat base "home" in
     let work = Filename.concat base "work" in
     let rec mkdir_p path =
       if path <> "/" && path <> "." && not (Sys.file_exists path)
       then begin
         mkdir_p (Filename.dirname path);
         Unix.mkdir path 0o755
       end
     in
     mkdir_p home;
     mkdir_p work;
     let write_config text =
       let oc =
         open_out (Filename.concat home "config.toml")
       in
       output_string oc text;
       close_out oc
     in
     let saved_codex_home = Sys.getenv_opt "CODEX_HOME" in
     Unix.putenv "CODEX_HOME" home;
     write_config "[skills.bundled]\nenabled = false\n";
     let disabled_text =
       P.Codex_skills_catalog.skills_instructions_text ~include_usage:false ~cwd:work
     in
     let not_installed =
       not
         (Sys.file_exists
            (Filename.concat home "skills/.system"))
     in
     write_config
       "sandbox_mode = \"workspace-write\"\n\
        [sandbox_workspace_write]\n\
        network_access = true\n\
        writable_roots = [\"/extra-root\"]\n";
     let module R = P.Codex_responses in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"t" ~agent_name:""
     in
     let request, headers =
       R.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ R.user_message "hi" ] ~tools:None
     in
     let header_text =
       String.concat "\n" (List.map snd headers)
     in
     let input_text =
       match request.R.input with
       | _base :: permissions :: _ ->
           (match P.Codex_json.get "content" permissions with
            | Some (P.Codex_json.Arr parts) ->
                String.concat "\n"
                  (List.filter_map
                     (P.Codex_json.get_string "text")
                     parts)
            | _ -> "")
       | _ -> ""
     in
     let contains text sub =
       P.Codex_encoding_utilities.contains_substring text sub
     in
     (* explicit non-default root mode wins over config *)
     let danger =
       match
         R.with_sandbox_mode identity
           ~mode:"danger-full-access" ()
       with
       | Some stamped -> stamped
       | None -> identity
     in
     let _danger_request, danger_headers =
       R.assemble_exec_request ~identity:danger
         ~model:"gpt-mock" ~input:[ R.user_message "hi" ]
         ~tools:None
     in
     let danger_header_text =
       String.concat "\n" (List.map snd danger_headers)
     in
     (match saved_codex_home with
      | Some value -> Unix.putenv "CODEX_HOME" value
      | None -> Unix.putenv "CODEX_HOME" "");
     disabled_text = None && not_installed
     && contains header_text
          "\"sandbox_mode\":\"workspace-write\""
     && contains header_text "\"sandbox\":\"seccomp\""
     && contains input_text
          "`sandbox_mode` is `workspace-write`"
     && contains input_text "Network access is enabled."
     && contains input_text "`/extra-root`"
     && contains danger_header_text
          "\"sandbox_mode\":\"danger-full-access\""
     (* context window id fallback is uuid v7 shaped *)
     && String.length identity.R.context_window_id = 36
     && identity.R.context_window_id.[14] = '7'
     && List.mem identity.R.context_window_id.[19]
          [ '8'; '9'; 'a'; 'b' ]);
  check "default tool supply completes exec tool set"
    (let module R = P.Codex_responses in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-provider-tools-" ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     Unix.putenv "CODEX_HOME" home;
     let fn name =
       J.obj
         [ ("type", J.str "function"); ("name", J.str name);
           ("description", J.str "x"); ("strict", J.bool false);
           ("parameters", J.obj [ ("type", J.str "object") ]) ]
     in
     let ns name subs =
       J.obj
         [ ("type", J.str "namespace"); ("name", J.str name);
           ("description", J.str "d");
           ("tools", J.arr (List.map fn subs)) ]
     in
     let tools =
       Some
         (J.arr
            [ fn "exec_command"; fn "write_stdin"; fn "view_image";
              ns "multi_agent_v1"
                [ "close_agent"; "resume_agent"; "send_input";
                  "spawn_agent"; "wait_agent" ];
              ns "goals"
                [ "create_goal"; "get_goal"; "update_goal" ] ])
     in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"t" ~agent_name:""
     in
     let request, _ =
       R.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ R.user_message "hi" ] ~tools
     in
     let names =
       match request.R.tools with
       | Some (J.Arr items) ->
           List.filter_map (J.get_string "name") items
       | _ -> []
     in
     let body_text = J.to_string (R.request_to_json request) in
     let contains sub =
       P.Codex_encoding_utilities.contains_substring body_text sub
     in
     (* config opt-out drops the insertion *)
     let oc = open_out (Filename.concat home "config.toml") in
     output_string oc
       "[tools.experimental_request_user_input]\nenabled = false\n";
     close_out oc;
     let request2, _ =
       R.assemble_exec_request ~identity ~model:"gpt-mock"
         ~input:[ R.user_message "hi" ] ~tools
     in
     let body2 = J.to_string (R.request_to_json request2) in
     names
     = [ "exec_command"; "write_stdin"; "message_user";
         "view_image"; "multi_agent_v1"; "goals" ]
     && contains "\"request_user_input\""
     && contains "only available in Plan mode"
     && contains "Available model overrides"
     && contains "gpt-6.3-astra"
     && contains "Agent ids to wait on"
     && contains "\"required\":[\"targets\"]"
     && not
          (P.Codex_encoding_utilities.contains_substring body2
             "request_user_input"));
  check "config gates and model defaults supply"
    (let module R = P.Codex_responses in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-provider-gates-" ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     Unix.putenv "CODEX_HOME" home;
     let write_config text =
       let oc = open_out (Filename.concat home "config.toml") in
       output_string oc text;
       close_out oc
     in
     let fn name =
       J.obj
         [ ("type", J.str "function"); ("name", J.str name);
           ("description", J.str "x"); ("strict", J.bool false);
           ("parameters", J.obj [ ("type", J.str "object") ]) ]
     in
     let ns name subs =
       J.obj
         [ ("type", J.str "namespace"); ("name", J.str name);
           ("description", J.str "d");
           ("tools", J.arr (List.map fn subs)) ]
     in
     let tools =
       Some
         (J.arr
            [ fn "exec_command"; fn "write_stdin"; fn "view_image";
              ns "multi_agent_v1" [ "spawn_agent" ];
              ns "goals" [ "get_goal" ];
              J.obj
                [ ("type", J.str "web_search");
                  ("external_web_access", J.bool false) ] ])
     in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"t" ~agent_name:""
     in
     let body model =
       let request, _ =
         R.assemble_exec_request ~identity ~model
           ~input:[ R.user_message "hi" ] ~tools
       in
       J.to_string (R.request_to_json request)
     in
     let contains text sub =
       P.Codex_encoding_utilities.contains_substring text sub
     in
     write_config
       "web_search = \"live\"\n\
        model_reasoning_effort = \"high\"\n\
        developer_instructions = \"Be terse.\"\n\
        [features]\n\
        multi_agent = false\n\
        goals = false\n\
        view_image = false\n";
     let gated = body "gpt-mock" in
     write_config "";
     let known = body "gpt-5.5" in
     let plain = body "gpt-mock" in
     (not (contains gated "\"multi_agent_v1\""))
     && (not (contains gated "\"goals\""))
     && (not (contains gated "\"view_image\""))
     && contains gated "\"external_web_access\":true"
     && contains gated "\"effort\":\"high\""
     && contains gated "Be terse."
     && contains known "\"apply_patch\""
     && contains known "\"tool_search\""
     && contains known "\"search_content_types\":[\"text\",\"image\"]"
     && contains known "\"effort\":\"medium\""
     && contains known "\"verbosity\":\"low\""
     && (not (contains known "\"summary\""))
     && contains plain "\"summary\":\"auto\""
     && (not (contains plain "\"apply_patch\"")));
  check "agent role listing and exec root supply"
    (let module R = P.Codex_responses in
     let module S = P.Codex_exec_root_supply in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-provider-roles-" ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     Unix.putenv "CODEX_HOME" home;
     let write name text =
       let oc = open_out (Filename.concat home name) in
       output_string oc text;
       close_out oc
     in
     write "researcher.toml"
       "model = \"gpt-5.5\"\nmodel_reasoning_effort = \"high\"\n";
     write "config.toml"
       "[agents.researcher]\n\
        description = \"Research role\"\n\
        config_file = \"researcher.toml\"\n\
        [agents.explorer]\n\
        description = \"Custom explorer\"\n\
        [sandbox_workspace_write]\n\
        network_access = true\n";
     let listing = P.Codex_default_tool_supply.agent_type_description () in
     let contains text sub =
       P.Codex_encoding_utilities.contains_substring text sub
     in
     let openai =
       { P.Codex_provider_info.default with
         name = P.Codex_provider_info.openai_provider_name }
     in
     let bedrock =
       { P.Codex_provider_info.default with
         name = P.Codex_provider_info.amazon_bedrock_provider_name }
     in
     let supply =
       S.supply ~model:"gpt-mock" ~item_id:"item_0"
         ~auth:(Some P.Codex_auth.Chatgpt) ~provider:openai
         ~internal_session:false ~post_turn_compaction:false ()
     in
     let known =
       S.supply ~model:"gpt-5.5" ~item_id:"item_0" ~auth:None
         ~provider:bedrock ~internal_session:false
         ~post_turn_compaction:false ()
     in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"t" ~agent_name:""
     in
     let read_only =
       S.resolve_sandbox_identity identity ~cli_mode:"read-only" ()
     in
     contains listing "Available roles:\nexplorer: {\nCustom explorer\n}"
     && contains listing
          "researcher: {\nResearch role\n\
           - This role's model is set to `gpt-5.5` and its reasoning \
           effort is set to `high`. These settings cannot be \
           changed.\n}"
     && contains listing "default: {\nDefault agent.\n}"
     && contains listing "worker: {\nUse for execution"
     && (not (contains listing "specific codebase questions"))
     && (match supply.S.warning_item with
         | Some item ->
             J.to_string item
             = "{\"type\":\"item.completed\",\"item\":{\"id\":\"item_0\",\"type\":\"error\",\"message\":\"Model metadata for `gpt-mock` not found. Defaulting to fallback metadata; this can degrade performance and cause issues.\"}}"
         | None -> false)
     && supply.S.compression
     && supply.S.unbounded_connection_retries
     && supply.S.retry_options
          .P.Codex_transport.unbounded_connection_retries
     && known.S.warning_item = None
     && (not known.S.compression)
     && (not known.S.unbounded_connection_retries)
     && S.final_error_lines ~message:"boom"
        = [ "{\"type\":\"error\",\"message\":\"boom\"}";
            "{\"type\":\"turn.failed\",\"error\":{\"message\":\"boom\"}}" ]
     && read_only.R.metadata.R.sandbox_mode = Some "read-only"
     && (write "config.toml"
           "instructions = \"Be brief.\"\nservice_tier = \"flex\"\n";
         let request, _ =
           R.assemble_exec_request ~identity ~model:"gpt-mock"
             ~input:[ R.user_message "hi" ] ~tools:None
         in
         let body = J.to_string (R.request_to_json request) in
         contains body "Be brief."
         && contains body "\"service_tier\":\"flex\""
         && (write "config.toml" "service_tier = \"fast\"\n";
             R.resolved_service_tier "gpt-mock" = None
             && R.resolved_service_tier "gpt-5.5" = Some "priority"
             && List.map J.to_string
                  (S.warning_items ~item_id:"item_0" ~model:"gpt-mock")
                = [ "{\"type\":\"item.completed\",\"item\":{\"id\":\"item_0\",\"type\":\"error\",\"message\":\"Configured service tier `priority` is not advertised as supported for model `gpt-mock` and will be omitted from requests.\"}}";
                    "{\"type\":\"item.completed\",\"item\":{\"id\":\"item_1\",\"type\":\"error\",\"message\":\"Model metadata for `gpt-mock` not found. Defaulting to fallback metadata; this can degrade performance and cause issues.\"}}" ])));
  check "include gates personality and instructions file supply"
    (let module R = P.Codex_responses in
     let module S = P.Codex_exec_root_supply in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-provider-include-" ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     Unix.putenv "CODEX_HOME" home;
     let write name text =
       let oc = open_out (Filename.concat home name) in
       output_string oc text;
       close_out oc
     in
     let contains text sub =
       P.Codex_encoding_utilities.contains_substring text sub
     in
     let identity =
       R.exec_identity ~installation_id:"inst" ~session_id:"s"
         ~thread_id:"t" ~turn_id:"turn" ~window_number:0
         ~context_window_id:"t" ~agent_name:""
     in
     let body model =
       let request, _ =
         R.assemble_exec_request ~identity ~model
           ~input:[ R.user_message "hi" ] ~tools:None
       in
       J.to_string (R.request_to_json request)
     in
     write "config.toml" "";
     let plain = body "gpt-mock" in
     write "config.toml"
       "include_permissions_instructions = false\n\
        include_environment_context = false\n\
        [skills]\n\
        include_instructions = false\n";
     let all_off = body "gpt-mock" in
     write "config.toml" "include_environment_context_time = false\n";
     let no_time = body "gpt-mock" in
     write "config.toml" "personality = \"none\"\n";
     let pers_none_known = body "gpt-5.5" in
     let pers_none_unknown = body "gpt-mock" in
     write "instr.md" "  File instructions here.\nSecond line.  \n";
     write "config.toml"
       ("instructions = \"Inline.\"\nmodel_instructions_file = \""
       ^ Filename.concat home "instr.md\"\n");
     let from_file = body "gpt-mock" in
     write "config.toml"
       "model_instructions_file = \"/nonexistent/instr.md\"\n";
     let missing_error =
       match R.model_instructions_file_result () with
       | Error message -> message
       | Ok _ -> ""
     in
     let supply =
       S.supply ~model:"gpt-mock" ~item_id:"item_0" ~auth:None
         ~provider:P.Codex_provider_info.default
         ~internal_session:false ~post_turn_compaction:false ()
     in
     contains plain "<permissions instructions>"
     && contains plain "<environment_context>"
     && contains plain "<current_date>"
     && (not (contains all_off "<permissions instructions>"))
     && (not (contains all_off "<environment_context>"))
     && (not (contains all_off "skills_instructions"))
     && contains no_time "<environment_context>"
     && (not (contains no_time "<current_date>"))
     && (not (contains no_time "<timezone>"))
     && (not (contains pers_none_known "# Personality"))
     && contains pers_none_unknown "# Personality"
     && contains from_file "File instructions here.\\nSecond line."
     && (not (contains from_file "Inline."))
     && missing_error
        = "failed to read model instructions file \
           /nonexistent/instr.md: No such file or directory (os \
           error 2)"
     && supply.S.instructions_file_error = Some missing_error);
  check "socks proxy unsupported route applicability"
    (let module N = P.Codex_native_http in
     Unix.putenv "ALL_PROXY" "socks5h://user:pass@127.0.0.1:1080";
     Unix.putenv "all_proxy" "socks5h://user:pass@127.0.0.1:1080";
     let http_ok = N.applicable "http://127.0.0.1:18931/v1/responses" in
     let https_ok =
       N.applicable "https://127.0.0.1:8443/v1/responses"
     in
     let ws_ok =
       P.Codex_websocket_client.applicable
         "ws://127.0.0.1:18931/v1/responses"
     in
     Unix.putenv "ALL_PROXY" "";
     Unix.putenv "all_proxy" "";
     http_ok && https_ok && ws_ok);
  check "unbounded connection retry ladder"
    (let module T = P.Codex_transport in
     let module E = P.Codex_api_error in
     let options = T.default_stream_retry_options in
     let err = E.Protocol (E.Err_connection_failed "error sending request") in
     let codex_err = E.Err_connection_failed "error sending request" in
     match
       T.outer_retry_step options T.initial_outer_retry_state ~codex_err
         ~error:err ~advised:None
     with
     | Some (message, delay, state) ->
         message
         = "Reconnecting... waiting for network (Connection failed: \
            error sending request)"
         && delay = 5_000 && state.T.retries = 0
         && state.T.connection_delay_ms = 10_000
         && (match
               T.outer_retry_step
                 { options with T.unbounded_connection_retries = false }
                 { T.retries = 5; connection_delay_ms = 5_000 }
                 ~codex_err ~error:err ~advised:None
             with
            | None -> true
            | Some _ -> false)
     | None -> false);
  check "cached str packed inline and debug"
    (let module C = P.Codex_json_cache_utilities in
     let short = C.cached_str_of_string "\xc3\xa9" in
     let long1 = C.cached_str_of_string "local message override" in
     let long2 = C.cached_str_of_string "local message override" in
     C.cached_str_is_inline short
     && not (C.cached_str_is_inline long1)
     && C.cached_str_shares_storage long1 long2
     && C.cached_str_equal short (C.cached_str_of_string "\xc3\xa9")
     && C.cached_str_debug (C.cached_str_of_string "a\x01b")
        = "\"a\\u{1}b\"");
  check "blocking lru guard and once init"
    (let module C = P.Codex_json_cache_utilities in
     let cache = C.blocking_lru_cache_new ~in_runtime:true 2 in
     let calls = ref 0 in
     let v1 =
       C.blc_get_or_init cache "k" (fun () ->
           incr calls;
           41)
     in
     let v2 =
       C.blc_get_or_init cache "k" (fun () ->
           incr calls;
           42)
     in
     let guard_ok =
       match C.blc_blocking_lock cache with
       | Some guard ->
           C.blc_guard_release guard;
           true
       | None -> false
     in
     v1 = 41 && v2 = 41 && !calls = 1 && guard_ok
     && C.blc_get cache "k" <> None);
  check "prost unknown field retention asymmetry"
    (let module W = P.Codex_cloud_wire_tcp_tunnel in
     (* field 1 varint 150 (non-canonical spelling), unknown
        field 100 varint 7, field 2 bytes "hi" *)
     let wire = "\x08\x96\x81\x80\x80\x00\xa0\x06\x07\x12\x02hi" in
     match W.pb_decode_fields wire with
     | Ok fields ->
         W.pb_reencode_raw fields = wire
         && W.pb_reencode_typed ~known_tags:[ 1; 2 ] fields
            = "\x08\x96\x01\x12\x02hi"
         && List.length (W.pb_unknown_fields ~known_tags:[ 1; 2 ] fields)
            = 1
     | Error _ -> false);
  check "model metadata warning supply"
    (P.Codex_models.model_metadata_warning_message "gpt-mock"
     = "Model metadata for `gpt-mock` not found. Defaulting to fallback \
        metadata; this can degrade performance and cause issues."
     && P.Codex_models.model_origin_is_synthetic
          ~catalog_slugs:[ "gpt-5.5" ] "gpt-mock"
     && not
          (P.Codex_models.model_origin_is_synthetic
             ~catalog_slugs:[ "gpt-5.5" ] "gpt-5.5"));

  check "turn metadata workspace url fitting"
    (let identity =
       P.Codex_responses.exec_identity ~installation_id:"inst"
         ~session_id:"s" ~thread_id:"t" ~turn_id:"turn"
         ~window_number:0 ~context_window_id:"ctx" ~agent_name:"/root"
     in
     let long_url =
       "https://example.invalid/" ^ String.make 9000 'a'
     in
     let workspaces =
       J.obj
         [
           ( "/repo",
             J.obj
               [
                 ( "associated_remote_urls",
                   J.obj
                     [
                       ("origin", J.str "https://example.invalid/r.git");
                       ("mirror", J.str long_url);
                     ] );
                 ("has_changes", J.bool true);
               ] );
         ]
     in
     let identity =
       {
         identity with
         P.Codex_responses.metadata =
           {
             identity.P.Codex_responses.metadata with
             P.Codex_responses.workspaces = Some workspaces;
             predecessor_response_ids = Some [ "resp-1" ];
           };
       }
     in
     let json = P.Codex_responses.turn_metadata_json identity in
     let contains sub =
       let n = String.length json and m = String.length sub in
       let rec go i = i + m <= n && (String.sub json i m = sub || go (i + 1)) in
       go 0
     in
     String.length json <= 8096
     && contains "\"origin\":\"https://example.invalid/r.git\""
     && not (contains "mirror")
     && not (contains "predecessor_response_ids"));
  check "request compression gate"
    (let provider =
       P.Codex_provider_info.create_openai_provider ~version:"0" None
     in
     P.Codex_transport.responses_request_compression
       ~enable_request_compression:true
       ~auth:(Some P.Codex_auth.Chatgpt) ~provider
     && not
          (P.Codex_transport.responses_request_compression
             ~enable_request_compression:true
             ~auth:(Some P.Codex_auth.Api_key) ~provider)
     && not
          (P.Codex_transport.responses_request_compression
             ~enable_request_compression:false
             ~auth:(Some P.Codex_auth.Chatgpt) ~provider)
     && not
          (P.Codex_transport.responses_request_compression
             ~enable_request_compression:true ~auth:None ~provider));

  check "hpack huffman rfc7541 vector and block roundtrip"
    (let module C = P.Codex_http2_codec in
     let hex bytes =
       String.concat ""
         (List.init (String.length bytes) (fun i ->
              Printf.sprintf "%02x" (Char.code bytes.[i])))
     in
     hex (C.hpack_huffman_encode "www.example.com")
     = "f1e3c2e5f23a6ba0ab90f4ff"
     && C.hpack_huffman_decode
          (C.hpack_huffman_encode "www.example.com")
        = Ok "www.example.com"
     &&
     let encoder = C.hpack_dynamic_create () in
     let decoder = C.hpack_dynamic_create () in
     let fields =
       [
         (":method", "POST");
         (":scheme", "https");
         (":authority", "127.0.0.1:8443");
         (":path", "/v1/responses");
         ("authorization", "Bearer mock");
         ("x-codex-window-id", "thread:0");
       ]
     in
     match
       C.hpack_decode_block decoder ~settings_max_table_size:4096
         (C.hpack_encode_block encoder fields)
     with
     | Ok decoded -> decoded = fields
     | Error _ -> false);
  check "http2 engine session over socketpair"
    (let module C = P.Codex_http2_codec in
     let client_fd, server_fd =
       Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
     in
     let server_error = ref "" in
     let server =
       Thread.create
         (fun () ->
           try
             let buf = ref "" in
             let fill () =
               let chunk = Bytes.create 16384 in
               let n =
                 Unix.read server_fd chunk 0 (Bytes.length chunk)
               in
               if n = 0 then raise End_of_file;
               buf := !buf ^ Bytes.sub_string chunk 0 n
             in
             let rec read_exact n =
               if String.length !buf >= n then begin
                 let data = String.sub !buf 0 n in
                 buf :=
                   String.sub !buf n (String.length !buf - n);
                 data
               end
               else begin
                 fill ();
                 read_exact n
               end
             in
             let preface = read_exact 24 in
             if preface <> C.h2_client_preface then
               server_error := "bad preface";
             let decoder = C.hpack_dynamic_create () in
             let encoder = C.hpack_dynamic_create () in
             let saw_headers = ref false in
             let saw_data = ref "" in
             let rec frames () =
               match
                 C.h2_decode_frame
                   ~max_frame_size:C.h2_default_max_frame_size !buf
               with
               | Ok (Some (frame, consumed)) ->
                   buf :=
                     String.sub !buf consumed
                       (String.length !buf - consumed);
                   handle frame;
                   if not !saw_headers || !saw_data = "" then
                     frames ()
               | _ ->
                   fill ();
                   frames ()
             and handle frame =
               match frame.C.frame_type with
               | C.H2_settings
                 when frame.C.frame_flags land C.h2_flag_ack = 0 ->
                   let reply =
                     C.h2_encode_frame
                       (C.h2_settings_frame
                          [ C.Setting_initial_window_size 65535 ])
                     ^ C.h2_encode_frame C.h2_settings_ack_frame
                   in
                   ignore
                     (Unix.write_substring server_fd reply 0
                        (String.length reply))
               | C.H2_headers -> (
                   match
                     C.hpack_decode_block decoder
                       ~settings_max_table_size:4096
                       frame.C.frame_payload
                   with
                   | Ok fields ->
                       if
                         List.assoc_opt ":path" fields
                         <> Some "/v1/responses"
                       then server_error := "bad path";
                       saw_headers := true
                   | Error e -> server_error := e)
               | C.H2_data ->
                   saw_data := frame.C.frame_payload;
                   let head_block =
                     C.hpack_encode_block encoder
                       [
                         (":status", "200");
                         ("content-type", "text/event-stream");
                       ]
                   in
                   let reply =
                     C.h2_encode_frame
                       {
                         C.frame_type = C.H2_headers;
                         frame_flags = C.h2_flag_end_headers;
                         frame_stream_id = 1;
                         frame_payload = head_block;
                       }
                     ^ C.h2_encode_frame
                         {
                           C.frame_type = C.H2_data;
                           frame_flags = C.h2_flag_end_stream;
                           frame_stream_id = 1;
                           frame_payload = "data: hi\n\n";
                         }
                   in
                   ignore
                     (Unix.write_substring server_fd reply 0
                        (String.length reply))
               | _ -> ()
             in
             frames ();
             if !saw_data <> "{}" then
               server_error := "bad data: " ^ !saw_data
           with e -> server_error := Printexc.to_string e)
         ()
     in
     let body = Buffer.create 64 in
     let head = ref None in
     let result =
       P.Codex_http2_engine.send_request ~read_fd:client_fd
         ~write_fd:client_fd ~initial_buf:"" ~idle_timeout_s:None
         ~activity:Unix.gettimeofday ~meth:"POST" ~scheme:"https"
         ~authority:"127.0.0.1:8443" ~path:"/v1/responses"
         ~headers:[ ("content-type", "application/json") ]
         ~body:(Some "{}")
         ~on_head:(fun status headers ->
           head := Some (status, headers))
         (Buffer.add_string body)
     in
     Thread.join server;
     Unix.close client_fd;
     Unix.close server_fd;
     !server_error = ""
     && result
        = Ok (200, [ ("content-type", "text/event-stream") ])
     && Buffer.contents body = "data: hi\n\n"
     && !head = Some (200, [ ("content-type", "text/event-stream") ]));
  check "websocket native dial handshake and echo"
    (let listen_fd =
       Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0
     in
     Unix.setsockopt listen_fd Unix.SO_REUSEADDR true;
     Unix.bind listen_fd
       (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
     Unix.listen listen_fd 1;
     let port =
       match Unix.getsockname listen_fd with
       | Unix.ADDR_INET (_, port) -> port
       | _ -> 0
     in
     let server =
       Thread.create
         (fun () ->
           let fd, _ = Unix.accept listen_fd in
           let buf = Buffer.create 1024 in
           let chunk = Bytes.create 4096 in
           while
             not
               (let text = Buffer.contents buf in
                String.length text >= 4
                && String.sub text (String.length text - 4) 4
                   = "\r\n\r\n")
           do
             let n = Unix.read fd chunk 0 (Bytes.length chunk) in
             Buffer.add_subbytes buf chunk 0 n
           done;
           let head = Buffer.contents buf in
           let key =
             String.split_on_char '\n' head
             |> List.find_map (fun line ->
                    let line = String.trim line in
                    let prefix = "sec-websocket-key: " in
                    if
                      String.length line > String.length prefix
                      && String.sub line 0 (String.length prefix)
                         = prefix
                    then
                      Some
                        (String.sub line (String.length prefix)
                           (String.length line
                           - String.length prefix))
                    else None)
           in
           let accept =
             P.Codex_engine_capability_frames.websocket_accept_key
               (Option.value key ~default:"")
           in
           let reply =
             "HTTP/1.1 101 Switching Protocols\r\nupgrade: \
              websocket\r\nconnection: Upgrade\r\n\
              sec-websocket-accept: "
             ^ accept ^ "\r\n\r\n"
           in
           ignore
             (Unix.write_substring fd reply 0 (String.length reply));
           (* read one masked text frame, echo it unmasked *)
           let read_exact n =
             let data = Bytes.create n in
             let rec go off =
               if off < n then
                 go (off + Unix.read fd data off (n - off))
             in
             go 0;
             Bytes.to_string data
           in
           let head2 = read_exact 2 in
           let len = Char.code head2.[1] land 0x7f in
           let mask = read_exact 4 in
           let payload = read_exact len in
           let payload =
             String.mapi
               (fun i c ->
                 Char.chr
                   (Char.code c lxor Char.code mask.[i mod 4]))
               payload
           in
           let frame =
             String.make 1 '\x81'
             ^ String.make 1 (Char.chr (String.length payload))
             ^ payload
           in
           ignore
             (Unix.write_substring fd frame 0 (String.length frame));
           (* consume the close frame *)
           (try ignore (read_exact 2) with _ -> ());
           Unix.close fd)
         ()
     in
     let url =
       Printf.sprintf "ws://127.0.0.1:%d/v1/responses" port
     in
     let outcome =
       match
         P.Codex_websocket_client.connect ~url
           ~headers:[ ("openai-beta", "responses_websockets=test") ]
       with
       | Some (Ok conn) ->
           P.Codex_websocket_client.send_text conn "hello-ws";
           let message =
             P.Codex_websocket_client.recv_message conn
           in
           P.Codex_websocket_client.close conn;
           message = P.Codex_websocket_client.Text "hello-ws"
       | _ -> false
     in
     Thread.join server;
     Unix.close listen_fd;
     outcome);
  check "deadline wheel executor expiry and disarm"
    (let module S = P.Codex_engine_session in
     let fired = ref [] in
     let executor =
       S.wheel_executor_create ~on_expire:(fun entry ->
           fired := entry.P.Codex_engine_capability_frames.deadline_id
                    :: !fired)
     in
     S.wheel_arm_in executor ~id:2 ~delay_ms:120
       ~shape:P.Codex_root_wiring.Timeout_request_head;
     S.wheel_arm_in executor ~id:1 ~delay_ms:40
       ~shape:P.Codex_root_wiring.Timeout_request_head;
     S.wheel_arm_in executor ~id:3 ~delay_ms:40
       ~shape:P.Codex_root_wiring.Timeout_request_head;
     S.wheel_disarm executor 3;
     Thread.delay 0.35;
     S.wheel_executor_stop executor;
     List.rev !fired = [ 1; 2 ] && S.wheel_pending executor = 0);
  check "engine frame execution and identity refusal"
    (let module S = P.Codex_engine_session in
     let module F = P.Codex_engine_capability_frames in
     let listen_fd =
       Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0
     in
     Unix.setsockopt listen_fd Unix.SO_REUSEADDR true;
     Unix.bind listen_fd
       (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
     Unix.listen listen_fd 1;
     let port =
       match Unix.getsockname listen_fd with
       | Unix.ADDR_INET (_, port) -> port
       | _ -> 0
     in
     let server =
       Thread.create
         (fun () ->
           let fd, _ = Unix.accept listen_fd in
           let chunk = Bytes.create 8192 in
           let rec drain acc =
             let n = Unix.read fd chunk 0 (Bytes.length chunk) in
             let acc = acc ^ Bytes.sub_string chunk 0 n in
             if
               String.length acc >= 4
               && String.sub acc (String.length acc - 4) 4
                  = "\r\n\r\n"
             then acc
             else drain acc
           in
           ignore (drain "");
           let reply =
             "HTTP/1.1 200 OK\r\ncontent-type: text/plain\r\n\
              content-length: 2\r\n\r\nok"
           in
           ignore
             (Unix.write_substring fd reply 0 (String.length reply));
           Unix.close fd)
         ()
     in
     let frame =
       {
         (F.plain_frame ~id:7 ~method_:"GET"
            ~url:(Printf.sprintf "http://127.0.0.1:%d/v1" port)
            ~headers:[])
         with
         F.frame_timeout_ms = Some 5000;
       }
     in
     let outcome = S.execute_frame frame ~body:None in
     Thread.join server;
     Unix.close listen_fd;
     let identity_frame =
       {
         (F.plain_frame ~id:8 ~method_:"GET"
            ~url:"http://127.0.0.1:9/v1" ~headers:[])
         with
         F.frame_client_identity =
           Some
             {
               F.identity_certificate_path = "/nonexistent/cert.pem";
               identity_private_key_path = "/nonexistent/key.pem";
               identity_https_only = true;
             };
       }
     in
     (match outcome with
      | S.Frame_response { status = 200; body = "ok"; _ } -> true
      | _ -> false)
     &&
     match S.execute_frame identity_frame ~body:None with
     | S.Frame_refused _ -> true
     | _ -> false);

  (* Differential dump hook: OCCX_PROVIDER_DUMP_DIR=<dir>
     writes zstd one-shot/stream samples and a rollout
     archive for reference-decoder verification (libzstd /
     tarfile) outside the process. *)
  (match Sys.getenv_opt "OCCX_PROVIDER_DUMP_DIR" with
   | None -> ()
   | Some dir ->
       let write name contents =
         let channel = open_out_bin (Filename.concat dir name) in
         output_string channel contents;
         close_out channel
       in
       let json =
         String.concat ""
           (List.init 500 (fun i ->
                Printf.sprintf
                  "{\"model\":\"gpt-mock\",\"input\":\"hello %d\",\"stream\":true},"
                  i))
       in
       let random =
         let state = ref 123456789 in
         String.init 70000 (fun _ ->
             state := (!state * 1103515245 + 12345) land 0x7fffffff;
             Char.chr ((!state lsr 16) land 0xff))
       in
       let big = json ^ random ^ json ^ String.make 200000 'a' ^ json in
       write "zstd-json.bin" json;
       write "zstd-json.zst" (P.Codex_zstd_fse.zstd_compress_full json);
       write "zstd-big.bin" big;
       write "zstd-big.zst" (P.Codex_zstd_fse.zstd_compress_full big);
       write "zstd-empty.zst" (P.Codex_zstd_fse.zstd_compress_full "");
       write "zstd-random.bin" random;
       write "zstd-random.zst"
         (P.Codex_zstd_fse.zstd_compress_full random);
       let encoder = P.Codex_zstd_fse.zstd_stream_encoder_create () in
       let messages = [ json; "{\"second\":true}"; ""; json ] in
       write "zstd-stream-msgs.json"
         (J.to_string (J.arr (List.map J.str messages)));
       write "zstd-stream.zst"
         (String.concat ""
            (List.map
               (P.Codex_zstd_fse.zstd_stream_encode encoder)
               messages));
       let module S = P.Codex_sentry_feedback in
       let att filename content_type buffer =
         { S.filename; content_type = Some content_type; buffer }
       in
       (match
          S.upload_rollouts ~event_id:"evt-dump" ~paths:[]
            {
              S.selected_rollouts =
                [
                  att "rollout-a.jsonl" "text/plain" "{\"a\":1}\n";
                  att "run:notes.jsonl" S.rollout_content_type
                    "{\"b\":2}\n";
                ];
              rollout_images =
                Some
                  (att "images.db" "application/vnd.sqlite3"
                     "image database");
              rollout_omissions = None;
            }
            ~max_bytes:(200 * 1024 * 1024)
        with
        | [ Ok archive ] -> write "rollouts.tar.gz" archive.S.buffer
        | _ -> ());
       let zip_path = Filename.concat dir "feedback.zip" in
       (try Unix.unlink zip_path with _ -> ());
       ignore
         (S.save_feedback_archive ~path:zip_path ~report:"{}"
            ~attachments:
              [
                S.Archive_owned
                  {
                    S.filename = "../../same.log";
                    content_type = None;
                    buffer = "first";
                  };
                S.Archive_owned
                  {
                    S.filename = "../../same.log";
                    content_type = None;
                    buffer = "second";
                  };
              ]
            ~rollouts:S.empty_feedback_rollouts
            ~limits:S.default_archive_limits));

  (* --- unit-test surface scan: upstream assertion semantics
     pinned in occx form (provider line). Synthetic tokens only. --- *)
  let contains = P.Codex_encoding_utilities.contains_substring in
  let b64 = P.Codex_encoding_utilities.base64url_encode in
  let fake_jwt payload =
    b64 {|{"alg":"none","typ":"JWT"}|} ^ "." ^ b64 payload ^ "." ^ b64 "sig"
  in
  let plan_case raw =
    let jwt =
      fake_jwt
        (Printf.sprintf
           {|{"email":"user@example.com","https://api.openai.com/auth":{"chatgpt_plan_type":"%s"}}|}
           raw)
    in
    match P.Codex_auth.parse_chatgpt_jwt_claims jwt with
    | Ok info ->
        ( P.Codex_auth.id_token_plan_display info,
          P.Codex_auth.id_token_plan_raw info,
          P.Codex_auth.id_token_is_workspace_account info,
          info.email )
    | Error _ -> (None, None, false, None)
  in
  check "unit token plan display/raw/workspace table"
    (plan_case "pro" = (Some "Pro (More)", Some "pro", false, Some "user@example.com")
     && plan_case "go" = (Some "Go", Some "go", false, Some "user@example.com")
     && (match plan_case "hc" with
         | Some "Enterprise", _, true, _ -> true
         | _ -> false)
     && plan_case "ent26" = (Some "Enterprise", Some "ent26", true, Some "user@example.com")
     && plan_case "self_serve_business_usage_based"
        = (Some "Self Serve Business Usage Based",
           Some "self_serve_business_usage_based", true, Some "user@example.com")
     && plan_case "enterprise_cbp_usage_based"
        = (Some "Enterprise CBP Usage Based", Some "enterprise_cbp_usage_based",
           true, Some "user@example.com")
     && plan_case "enterprise_cbp_automation"
        = (Some "Enterprise (Automation)", Some "enterprise_cbp_automation",
           true, Some "user@example.com")
     && plan_case "self_serve_business_prolite"
        = (Some "Self Serve Business ProLite", Some "self_serve_business_prolite",
           true, Some "user@example.com")
     && (match plan_case "business" with _, _, true, _ -> true | _ -> false)
     && (match plan_case "prolite" with _, _, false, _ -> true | _ -> false));
  check "unit token missing fields fedramp exp malformed"
    ((match P.Codex_auth.parse_chatgpt_jwt_claims (fake_jwt {|{"sub":"123"}|}) with
      | Ok info ->
          info.email = None
          && P.Codex_auth.id_token_plan_display info = None
          && not info.chatgpt_account_is_fedramp
      | Error _ -> false)
     && (match
           P.Codex_auth.parse_chatgpt_jwt_claims
             (fake_jwt
                {|{"https://api.openai.com/auth":{"chatgpt_account_id":"account-fed","chatgpt_account_is_fedramp":true}}|})
         with
         | Ok info ->
             info.chatgpt_account_id = Some "account-fed"
             && info.chatgpt_account_is_fedramp
         | Error _ -> false)
     && P.Codex_auth.parse_jwt_expiration (fake_jwt {|{"exp":1700000000}|})
        = Ok (Some 1700000000L)
     && P.Codex_auth.parse_jwt_expiration (fake_jwt {|{"sub":"123"}|}) = Ok None
     && P.Codex_auth.parse_jwt_expiration "not-a-jwt"
        = Error "invalid ID token format");
  check "unit legacy token record no inferred provenance roundtrip"
    (let legacy =
       J.obj
         [
           ("id_token", J.str (fake_jwt {|{"iss":"https://untrusted.example"}|}));
           ("access_token", J.str "account-access");
           ("refresh_token", J.str "account-refresh");
           ("account_id", J.str "workspace");
         ]
     in
     match P.Codex_auth.token_data_of_json legacy with
     | Ok tokens ->
         tokens.oauth_provenance = None
         && P.Codex_auth.token_data_to_json tokens = legacy
         && (match
               P.Codex_auth.token_data_of_json
                 (P.Codex_auth.token_data_to_json
                    {
                      tokens with
                      oauth_provenance =
                        Some
                          {
                            P.Codex_auth.issuer = "https://idp.example";
                            client_id = "codex-client";
                          };
                      login_owner_id = Some "completed-login";
                    })
             with
             | Ok rt ->
                 rt.login_owner_id = Some "completed-login"
                 && rt.oauth_provenance <> None
             | Error _ -> false)
     | Error _ -> false);
  check "unit access token prefix classification"
    (P.Codex_auth_modes.classify_codex_access_token "at-example"
     = P.Codex_auth_modes.Personal_access_token "at-example"
     && P.Codex_auth_modes.classify_codex_access_token "header.payload.signature"
        = P.Codex_auth_modes.Agent_identity_jwt "header.payload.signature");
  check "unit retry delay parser forms"
    (let d = P.Codex_api_error.try_parse_retry_delay in
     d "Please try again in 28ms. Visit x" = Some 0.028
     && d "Please try again in 1.898s. Visit x" = Some 1.898
     && d "Rate limit exceeded. Try again in 35 seconds." = Some 35.0
     && d "try again in .5s" = None
     && d "try again in soon; try again in 5s" = Some 5.0
     && d "try again in\n5s" = Some 5.0
     && d "no delay here" = None);
  check "unit ollama responses version cutoff and host root"
    (let module L = P.Codex_local_providers_websocket in
     let v a b c = { L.sv_major = a; sv_minor = b; sv_patch = c; sv_pre = []; sv_build = [] } in
     L.ollama_supports_responses (v 0 0 0)
     && not (L.ollama_supports_responses (v 0 13 3))
     && L.ollama_supports_responses (v 0 13 4)
     && L.ollama_supports_responses (v 0 14 0)
     && L.ollama_base_url_to_host_root "http://localhost:11434/v1"
        = "http://localhost:11434"
     && L.ollama_base_url_to_host_root "http://localhost:11434/"
        = "http://localhost:11434");
  check "unit secrets bearer redaction and false positives"
    (let r = P.Codex_backend.redact_secrets in
     r "Bearer abcdefghijklmnop" = "Bearer [REDACTED_SECRET]"
     && r "Bearer abcdefghijklmnop; echo done"
        = "Bearer [REDACTED_SECRET]; echo done"
     && r "authorization: bEaReR\tabcdefghijklmnop"
        = "authorization: Bearer [REDACTED_SECRET]"
     && r "Bearer   abcdefghijklmnop" = "Bearer [REDACTED_SECRET]"
     && r "Bearer short good news" = "Bearer short good news"
     && r "NotABearer abcdefghijklmnop" = "NotABearer abcdefghijklmnop"
     && r "Bearerabcdefghijklmnop" = "Bearerabcdefghijklmnop"
     && r "Bearer\nabcdefghijklmnop" = "Bearer\nabcdefghijklmnop"
     && r "api_key=abcdefgh12345678" = "api_key=[REDACTED_SECRET]"
     && r "token: 'abcdefgh1234'" = "token: '[REDACTED_SECRET]'"
     && r "password=short" = "password=short");
  check "unit websocket auth args and capability policy"
    (let module L = P.Codex_local_providers_websocket in
     let args mode =
       {
         L.wsa_mode = mode;
         wsa_token_file = None;
         wsa_token_sha256 = None;
         wsa_shared_secret_file = None;
         wsa_issuer = None;
         wsa_audience = None;
         wsa_max_clock_skew_seconds = None;
       }
     in
     (match L.ws_auth_try_into_settings (args (Some L.Ws_capability_token)) with
      | Error e -> contains e "--ws-token-file" && contains e "--ws-token-sha256"
      | Ok _ -> false)
     && (match
           L.ws_auth_try_into_settings
             {
               (args (Some L.Ws_capability_token)) with
               wsa_token_file = Some "/tmp/token";
               wsa_token_sha256 = Some (String.make 64 'a' |> fun s ->
                 String.sub (s ^ s) 0 64);
             }
         with
         | Error e -> contains e "mutually exclusive"
         | Ok _ -> false)
     && (match
           L.ws_auth_try_into_settings
             {
               (args (Some L.Ws_capability_token)) with
               wsa_token_sha256 = Some "not-a-sha256";
             }
         with
         | Error e -> contains e "64-character hex"
         | Ok _ -> false)
     && (match
           L.ws_auth_try_into_settings
             {
               (args (Some L.Ws_signed_bearer_token)) with
               wsa_shared_secret_file = Some "/tmp/secret";
               wsa_issuer = Some " issuer ";
               wsa_audience = Some "   ";
             }
         with
         | Ok (Some (L.Ws_config_signed_bearer { issuer; audience; max_clock_skew_seconds; _ })) ->
             issuer = Some "issuer" && audience = None
             && max_clock_skew_seconds = 30L
         | _ -> false)
     && (match L.ws_auth_validate_signed_bearer_secret ~path:"/tmp/secret" "too-short" with
         | Error ("InvalidInput", e) -> contains e "must be at least 32 bytes"
         | _ -> false)
     && (let policy =
           { L.wsap_mode = Some (L.Ws_mode_capability (P.Codex_encoding_utilities.sha256 "synthetic-token")) }
         in
         L.ws_auth_authorize_upgrade ~now:0L
           [ ("authorization", "Bearer synthetic-token") ] policy = Ok ()
         && (match
               L.ws_auth_authorize_upgrade ~now:0L
                 [ ("authorization", "Bearer wrong-token") ] policy
             with
             | Error e -> e.wsae_status = 401
             | Ok () -> false)
         && L.ws_auth_is_unauthenticated_non_loopback ~bind_ip:"0.0.0.0"
              { L.wsap_mode = None }
         && not
              (L.ws_auth_is_unauthenticated_non_loopback ~bind_ip:"127.0.0.1"
                 { L.wsap_mode = None })
         && not (L.ws_auth_is_unauthenticated_non_loopback ~bind_ip:"0.0.0.0" policy)));
  check "unit provider info builtins base urls backend routes actor"
    (let module I = P.Codex_provider_info in
     let builtins = I.built_in_model_providers ~version:"0.0.0-test" None in
     List.mem_assoc I.amazon_bedrock_provider_id builtins
     && List.mem_assoc I.amazon_bedrock_runtime_provider_id builtins
     && List.mem_assoc I.openai_provider_id builtins
     && (I.to_api_provider I.default
           ~auth_mode:(Some P.Codex_auth.Personal_access_token)).base_url
        = I.chatgpt_codex_base_url
     && (I.to_api_provider I.default ~auth_mode:(Some P.Codex_auth.Headers)).base_url
        = I.chatgpt_codex_base_url
     && I.supports_codex_backend_routes
          { I.default with name = I.openai_provider_name }
     && not
          (I.supports_codex_backend_routes
             {
               I.default with
               name = I.openai_provider_name;
               base_url = Some "https://api.openai.com/v1";
             })
     && I.uses_openai_actor_authorization
          {
            I.default with
            http_headers = Some [ (I.openai_actor_authorization_header, "actor") ];
          }
     && not
          (I.uses_openai_actor_authorization
             {
               I.default with
               requires_openai_auth = true;
               http_headers = Some [ (I.openai_actor_authorization_header, "actor") ];
             })
     && I.supports_cyber_access_programs I.default ~provider_id:"openai"
     && not (I.supports_cyber_access_programs I.default ~provider_id:"custom")
     && I.provider_auth_refresh_interval_ms
          {
            I.auth_command = "cmd";
            auth_args = [];
            auth_timeout_ms = None;
            auth_refresh_interval_ms = Some 0L;
            auth_cwd = None;
          }
        = None);
  check "unit gateway oauth validate origin delivery usage"
    (let module I = P.Codex_provider_info in
     let settings delivery =
       I.Gateway_oauth
         {
           I.gw_authorization_url = "https://gateway.example.test/authorize";
           gw_device_authorization_url = None;
           gw_token_url = "https://gateway.example.test/token";
           gw_client_id = "codex";
           gw_resource = None;
           gw_scopes = [];
           gw_redirect_port = None;
           gw_credentials_store = I.File;
           gw_delivery = delivery;
           gw_openai_delivery = None;
         }
     in
     let provider delivery =
       {
         I.default with
         name = "Gateway";
         base_url = Some "https://gateway.example.test/v1";
         gateway_oauth = Some (settings delivery);
       }
     in
     let header = I.Header { name = "x-gateway-auth"; scheme = "Bearer" } in
     I.validate (provider header) = Ok ()
     && I.validate (provider (I.Cookie { name = "gateway_session" })) = Ok ()
     && (match
           I.validate
             {
               (provider header) with
               gateway_oauth =
                 Some
                   (match settings header with
                    | I.Gateway_oauth s ->
                        I.Gateway_oauth
                          {
                            s with
                            gw_device_authorization_url =
                              Some "http://login.example.test/devicecode";
                          }
                    | c -> c);
             }
         with
         | Error _ -> true
         | Ok () -> false)
     && (match
           I.validate
             {
               (provider header) with
               http_headers = Some [ ("X-Gateway-Auth", "static") ];
             }
         with
         | Error _ -> true
         | Ok () -> false)
     && (match I.validate (provider (I.Header { name = "HOST"; scheme = "Bearer" })) with
         | Error _ -> true
         | Ok () -> false)
     && contains I.gateway_oauth_expecting "choose one gateway credential source"
     && (let bearer = provider I.default_gateway_delivery in
         (match
            I.validate
              {
                bearer with
                model_catalog_url =
                  Some "https://gateway.example.test:8443/catalog";
              }
          with
          | Error e -> contains e "same scheme, host, and port as base_url"
          | Ok () -> false)
         && I.validate
              {
                bearer with
                model_catalog_url =
                  Some "https://gateway.example.test:443/custom/catalog";
              }
            = Ok ()
         && I.validate
              {
                (provider header) with
                model_catalog_url =
                  Some "https://gateway.example.test:8443/catalog";
              }
            = Ok ()
         && (match I.validate { bearer with requires_openai_auth = true } with
             | Error e -> contains e "gateway_oauth.delivery"
             | Ok () -> false)
         && I.validate { (provider header) with env_key = Some "PROVIDER_API_KEY" }
            = Ok ()
         && I.validate
              { bearer with usage_url = Some "https://gateway.example.test/v1/usage/me" }
            = Ok ()
         && (match
               I.validate
                 { bearer with usage_url = Some "https://usage.example.test/v1/usage/me" }
             with
             | Error e -> contains e "Set usage_url"
             | Ok () -> false)
         && (match
               I.validate
                 {
                   (provider header) with
                   usage_url = Some "http://usage.example.test/insecure";
                 }
             with
             | Error e -> contains e "usage_url must use HTTPS"
             | Ok () -> false))
     && (match
           I.validate
             {
               (I.create_openai_provider ~version:"0.0.0-test" None) with
               base_url = Some "https://gateway.example.test/v1";
               usage_url = Some "https://gateway.example.test/v1/usage/me";
             }
         with
         | Error e -> contains e "requires a custom provider"
         | Ok () -> false));
  check "unit models namespaced suffix and bundled roundtrip"
    (let module G = P.Codex_gateway_discovery in
     let module M = P.Codex_models in
     match M.bundled_models () with
     | Error _ -> false
     | Ok models ->
         let slug_of = function Some (m : M.model_info) -> Some m.slug | None -> None in
         let custom =
           {
             (G.model_info_from_slug_bundled "gpt-image") with
             supports_image_detail_original = true;
           }
         in
         slug_of (G.find_model_from_candidates "custom/gpt-image" [ custom ])
         = Some "gpt-image"
         && slug_of
              (G.find_model_from_candidates "openai-codex/gpt-image" [ custom ])
            = Some "gpt-image"
         && G.find_model_from_candidates "ns1/ns2/gpt-image" [ custom ] = None
         && List.for_all
              (fun (m : M.model_info) ->
                match M.model_info_of_json (M.model_info_to_json m) with
                | Ok m2 -> m2.slug = m.slug
                | Error _ -> false)
              models
         && (let visible = M.visible_models models in
             List.for_all (fun (m : M.model_info) -> m.visibility = M.List) visible));
  check "unit sse failed classification table"
    (let parse body =
       P.Codex_sse.parse_sse_text ("data: " ^ body ^ "\n\n")
     in
     let failed code message =
       Printf.sprintf
         {|{"type":"response.failed","response":{"error":{"code":"%s","message":"%s"}}}|}
         code message
     in
     parse (failed "insufficient_quota" "no quota")
     = [ Error P.Codex_api_error.Quota_exceeded ]
     && parse (failed "context_length_exceeded" "too long\\nmore")
        = [ Error P.Codex_api_error.Context_window_exceeded ]
     && (match parse (failed "cyber_policy" "") with
         | [ Error (P.Codex_api_error.Cyber_policy { message; _ }) ] -> message <> ""
         | _ -> false)
     && (match parse {|{"type":"response.failed","response":{}}|} with
         | [ Error _ ] -> true
         | _ -> false)
     && (match
           parse
             {|{"type":"response.reasoning_summary_text.done","item_id":"rs_1","text":"summary","summary_index":0}|}
         with
         | [ Ok (P.Codex_sse.Reasoning_summary_done { text = "summary"; _ }) ] -> true
         | _ -> false)
     && (match
           parse
             {|{"type":"response.custom_tool_call_input.delta","item_id":"ctc_1","call_id":"call_1","delta":"{}"}|}
         with
         | [ Ok (P.Codex_sse.Tool_call_input_delta { delta = "{}"; _ }) ] -> true
         | _ -> false));
  check "unit api bridge quota rate workspace cloudflare"
    (let module E = P.Codex_api_error in
     let map status headers body =
       E.map_transport_http ~status ~headers ~body ()
     in
     (match map 429 [] {|{"error":{"type":"insufficient_quota","code":"api_key_spend_limit_exceeded"}}|} with
      | E.Err_spend_limit_exceeded E.Api_key_scope, _ -> true
      | _ -> false)
     && (match map 429 [] {|{"error":{"type":"rate_limit_error","code":"slow_down"}}|} with
         | E.Err_retry_limit { status = 429; _ }, _ -> true
         | _ -> false)
     && (match
           map 403 [ ("x-request-id", "req-403") ]
             {|{"detail":{"code":"invalid_workspace_selected"}}|}
         with
         | E.Err_workspace_access_denied r, _ ->
             contains (E.unexpected_response_to_string r) "req-403"
         | _ -> false)
     && (match map 403 [] "" with
         | E.Err_workspace_access_denied _, _ -> false
         | _ -> true)
     && (match
           E.map_transport_http ~url:"http://example.com/blocked" ~status:403
             ~headers:[ ("cf-ray", "ray-id") ]
             ~body:"<html><body>Cloudflare error: Sorry, you have been blocked</body></html>"
             ()
         with
         | E.Err_unexpected_status r, _ ->
             r.user_message
             = Some
                 "Access blocked by Cloudflare. This usually happens when \
                  connecting from a restricted region (status 403 Forbidden)"
         | _ -> false)
     && (match E.map_api_error (E.Server_overloaded { retry_after_seconds = None }) with
         | E.Err_server_overloaded, None -> true
         | _ -> false));

  check "unit proxy no_proxy pac direct unsupported table"
    (let module PP = P.Codex_platform_proxy in
     let origin = { PP.scheme = "https"; host = "auth.openai.com"; port = 443 } in
     PP.no_proxy_matches_origin "auth.openai.com" origin
     && not (PP.no_proxy_matches_origin "openai.com" origin)
     && PP.no_proxy_matches_origin ".openai.com" origin
     && PP.no_proxy_matches_origin "*.openai.com" origin
     && PP.no_proxy_matches_origin "auth.openai.com:443" origin
     && not (PP.no_proxy_matches_origin "auth.openai.com:8443" origin)
     && PP.parse_proxy_list "HTTPS proxy.internal:8443" "https"
        = PP.Pl_proxy "https://proxy.internal:8443"
     && PP.parse_proxy_list "DIRECT; PROXY proxy.internal:8080" "https"
        = PP.Pl_direct
     && PP.parse_proxy_list "SOCKS proxy.internal:1080" "https"
        = PP.Pl_unsupported_scheme);
  check "unit aws retryable classification and sigv4 session token"
    (let module B = P.Codex_bedrock in
     B.aws_auth_error_is_retryable (B.Credentials_error "boom")
     && not (B.aws_auth_error_is_retryable (B.Invalid_url "x"))
     && (match
           B.sigv4_sign
             ~keys:
               {
                 B.access_key_id = "SYNTHETICKEYID";
                 secret_access_key = "synthetic-secret";
                 session_token = Some "synthetic-session";
               }
             ~region:"us-east-1" ~service:"bedrock" ~meth:"POST"
             ~url:"https://bedrock-runtime.us-east-1.amazonaws.com/model/x/invoke"
             ~headers:[ ("content-type", "application/json") ] ~body:"{}"
             ~amz_date:"20260101T000000Z" ~date_stamp:"20260101"
         with
         | Ok headers ->
             List.exists
               (fun (k, v) ->
                 String.lowercase_ascii k = "x-amz-security-token"
                 && v = "synthetic-session")
               headers
             && List.exists
                  (fun (k, _) -> String.lowercase_ascii k = "authorization")
                  headers
         | Error _ -> false));
  check "unit agent identity registration urls and retryable status"
    (let module A = P.Codex_agent_identity in
     A.agent_registration_url "https://auth.openai.com/api/accounts"
     = "https://auth.openai.com/api/accounts/v1/agent/register"
     && A.is_retryable_registration_status 429
     && A.is_retryable_registration_status 503
     && not (A.is_retryable_registration_status 400)
     && not (A.is_retryable_registration_status 401));
  check "unit provider merge custom and retry caps"
    (let module I = P.Codex_provider_info in
     let builtins = I.built_in_model_providers ~version:"0.0.0-test" None in
     (match
        I.merge_configured_model_providers
          ~is_allowed_chatgpt_host:(fun _ -> false) builtins
          [ ("custom", { I.default with name = "Custom" }) ]
      with
      | Ok providers -> List.mem_assoc "custom" providers
      | Error _ -> false)
     && I.request_max_retries { I.default with request_max_retries = Some 1000L }
        = 100L
     && I.stream_max_retries { I.default with stream_max_retries = Some 1000L }
        = 100L
     && I.request_max_retries I.default = 4L
     && I.stream_max_retries I.default = 5L
     && I.websocket_connect_timeout_ms I.default = 15000L);
  check "unit unauthenticated and bearer auth headers"
    (P.Codex_provider_runtime.unauthenticated_auth_headers = []
     && P.Codex_provider_runtime.bearer_auth_headers
          (P.Codex_provider_runtime.bearer_auth_provider_new "synthetic")
        = [ ("authorization", "Bearer synthetic") ]);

  check "census completeness registry counts sum to 606"
    (P.Codex_provider_census_login.codex_provider_census_login_registry_count
     + P.Codex_provider_census_cloud.codex_provider_census_cloud_registry_count
     + P.Codex_provider_census_analytics
         .codex_provider_census_analytics_registry_count
     + P.Codex_provider_census_api.codex_provider_census_api_registry_count
     + P.Codex_provider_census_transport
         .codex_provider_census_transport_registry_count
     + P.Codex_provider_census_media_plugin
         .codex_provider_census_media_plugin_registry_count
     = 606);
  check "surface semantics builder merges and predicate evaluates"
    (let module S = P.Codex_provider_surface_semantics in
     let built =
       S.apply ~crate:"login" ~file:"login/src/lib.rs" ~name:"with_originator"
         ~params:
           [
             ("self", J.obj [ ("originator", J.str "old"); ("keep", J.int 1) ]);
             ("originator", J.str "codex_cli_rs");
           ]
         ~literals:[] ~numbers:[] ~calls:[]
     in
     J.get_string "originator" built = Some "codex_cli_rs"
     && (match J.get "keep" built with Some (J.Num "1") -> true | _ -> false)
     && (let pred =
           S.apply ~crate:"login" ~file:"login/src/lib.rs"
             ~name:"is_logged_in"
             ~params:[ ("self", J.obj [ ("logged_in", J.bool true) ]) ]
             ~literals:[] ~numbers:[] ~calls:[]
         in
         J.get "result" pred = Some (J.Bool true)));
  check "surface semantics parser and request plan"
    (let module S = P.Codex_provider_surface_semantics in
     let parsed =
       S.apply ~crate:"codex-api" ~file:"codex-api/src/sse/responses.rs"
         ~name:"parse_realtime_event_v2"
         ~params:[ ("payload", J.str "{\"type\":\"response.created\"}") ]
         ~literals:[] ~numbers:[] ~calls:[]
     in
     J.get_string "type" parsed = Some "response.created"
     && (let plan =
           S.apply ~crate:"codex-api" ~file:"codex-api/src/endpoint/models.rs"
             ~name:"list_models_raw"
             ~params:[ ("request_url", J.str "https://example.invalid/models") ]
             ~literals:[ "/models"; "authorization" ] ~numbers:[]
             ~calls:[ "get" ]
         in
         J.get_string "method" plan = Some "GET"
         && J.get_string "kind" plan = Some "request"));

  check "shallow semantics analytics helpers and fingerprint"
    (let module S = P.Codex_provider_shallow_semantics in
     S.codex_provider_shallow_semantics_registry_count = 37
     && S.now_unix_seconds () > 0L
     && S.serialize_enum_as_string (J.str "cli") = Some "cli"
     && S.serialize_enum_as_string (J.int 3) = None
     && S.usize_to_u64 7 = 7L
     && S.option_i64_to_u64 (Some (-1L)) = None
     && S.option_i64_to_u64 (Some 5L) = Some 5L
     && S.fingerprint_hash ~domain:"repo"
          ~value:"https://github.com/openai/codex"
        = "03c7fbeec3ac00b366007ab418a05595c59f871a"
     && (let counts =
           S.accepted_line_counts_from_unified_diff
             "diff --git a/x b/x\n--- a/x\n+++ b/x\n@@ -1,2 +1,2 @@\n--- old\n+++ new\n context\n"
         in
         counts.accepted_added_lines = 1
         && counts.accepted_deleted_lines = 1));
  check "shallow semantics otel validation tags resources"
    (let module S = P.Codex_provider_shallow_semantics in
     S.validate_metric_name "codex.turn-count" = Ok ()
     && S.validate_metric_name "" = Error S.Empty_metric_name
     && S.validate_metric_name "bad name"
        = Error (S.Invalid_metric_name "bad name")
     && S.validate_tag_value "a:b/c+d" = Ok ()
     && S.validate_tags [ ("b", "ok"); ("a", "") ]
        = Error (S.Empty_tag_component "tag value")
     && S.bounded_originator_tag_value "codex_cli_rs" = "codex_cli_rs"
     && S.bounded_originator_tag_value "my custom app!" = "other"
     && S.sanitize_metric_tag_value "///" = "unspecified"
     && S.merge_resource_attributes
          ~builtins:[ ("service.name", "codex"); ("custom", "builtin") ]
          ~configured:
            [ ("service.name", "evil"); ("custom", "evil"); ("team", "x") ]
        = [ ("service.name", "codex"); ("custom", "builtin"); ("team", "x") ]
     && S.dispatch_target ~expected_endpoint:None
          ~matches_endpoint:(fun _ -> true)
        = "unclassified");
  check "shallow semantics cookie scope and merge"
    (let module S = P.Codex_provider_shallow_semantics in
     S.chatgpt_cookie_url "wss://chatgpt.com/backend-api/codex"
     = Some "https://chatgpt.com/backend-api/codex"
     && S.chatgpt_cookie_url "https://evilchatgpt.com/" = None
     && S.chatgpt_cookie_url "http://chatgpt.com/" = None
     && S.chatgpt_cookie_url "https://foo.chat.openai.com/" = None
     && S.only_cloudflare_cookies "__cf_bm=abc; session=secret; cf_chl_x=1"
        = Some "__cf_bm=abc; cf_chl_x=1"
     && S.merge_cookie_header ~pin:(Some "__oailb=new")
          ~existing:(Some "__oailb=old; theme=dark; __cflb=old2")
        = Some "theme=dark; __oailb=new"
     && S.merge_cookie_header ~pin:None ~existing:(Some "theme=dark") = None
     && S.retry_after_delay_seconds " 120 " = Some 120L
     && S.retry_after_delay_seconds "-5" = None);
  check "shallow semantics codex-api helpers"
    (let module S = P.Codex_provider_shallow_semantics in
     S.search_mcp_resource_action "/connector_openai_search_service/t/search/"
     = Some "search"
     && S.search_mcp_resource_action "connector_openai_search_service/t" = None
     && S.treatment_from_headers
          [ ("x-codex-safety-buffering-enabled", "false");
            ("x-codex-safety-buffering-faster-model", "fast") ]
        = Some (Some "fast")
     && S.treatment_from_headers [] = None
     && S.insert_header [] ~name:"X-Test" ~value:"v" = [ ("x-test", "v") ]
     && S.insert_header [] ~name:"bad name" ~value:"v" = []
     && S.response_create_client_metadata ~client_metadata:None
          ~traceparent:None ~tracestate:None
        = None
     && S.response_create_client_metadata
          ~client_metadata:(Some [ ("ws_request_header_traceparent", "old") ])
          ~traceparent:(Some "new") ~tracestate:None
        = Some [ ("ws_request_header_traceparent", "new") ]);
  check "shallow semantics secrets redaction"
    (let module S = P.Codex_provider_shallow_semantics in
     S.redact_secrets "Bearer abcdefghijklmnop rest"
     = "Bearer [REDACTED_SECRET] rest"
     && S.redact_secrets "Bearer short good" = "Bearer short good"
     && S.redact_command_history "curl --user bob https://example.invalid"
        = "[REDACTED_SECRET]"
     && S.redact_command_history "ls -la /tmp" = "ls -la /tmp"
     && S.redact_command_history "API_KEY=supersecretvalue echo hi"
        = "API_KEY=[REDACTED_SECRET]"
     && S.redact_command_history "git clone https://user:pass@example.invalid/r.git"
        = "git clone [REDACTED_SECRET]");
  check "shallow semantics bedrock login connectors aws"
    (let module S = P.Codex_provider_shallow_semantics in
     S.region_from_config (Some " us-east-1 ") = Some "us-east-1"
     && S.bearer_token_region ~config_region:None ~aws_region:(Some "eu-west-1")
          ~aws_default_region:None
        = Ok "eu-west-1"
     && (match
           S.bearer_token_region ~config_region:None ~aws_region:None
             ~aws_default_region:None
         with
         | Error _ -> true
         | Ok _ -> false)
     && S.bedrock_mantle_base_url "us-gov-east-1"
        = Ok "https://bedrock-mantle.us-gov-east-1.api.aws/openai/v1"
     && (match S.bedrock_mantle_base_url "us-west-1" with
         | Error _ -> true
         | Ok _ -> false)
     && (let identity owner =
           {
             S.api_auth_mode = "chatgpt";
             api_workload_identity = None;
             chatgpt_user_id = Some "user";
             account_id = Some "ws";
             login_owner_id = owner;
           }
         in
         S.same_owner (Some (identity (Some "a"))) (Some (identity None))
         && not (S.same_login (Some (identity (Some "a"))) (Some (identity None)))
         && S.same_login (Some (identity (Some "a"))) (Some (identity (Some "a"))))
     && (let source id name ids =
           S.plugin_connector_source_from_ids ~plugin_id:id
             ~plugin_display_name:name ~connector_ids:ids
         in
         let snapshot =
           S.connector_snapshot_from_plugin_sources
             ~sources:
               [
                 source "p1" "Beta" [ "c1"; "c1"; " " ];
                 source "p2" "Alpha" [ "c1"; "c2" ];
                 source "off" "Off" [ "c3" ];
               ]
             ~disabled_plugin_ids:[ "off" ]
             ~canonical_disabled_connector_ids:[ "c2" ]
         in
         snapshot.snapshot_connector_ids = [ "c1" ]
         && S.plugin_display_names_for_connector_id snapshot "c1"
            = [ "Alpha"; "Beta" ]
         && List.mem "c3" (S.disabled_connector_ids snapshot)
         && List.mem "c2" (S.disabled_connector_ids snapshot))
     && S.aws_auth_error_is_retryable ~variant:"credentials"
          ~credentials_error:(Some "provider_timed_out")
     && not
          (S.aws_auth_error_is_retryable ~variant:"missing_region"
             ~credentials_error:None));
  check "shallow semantics surface delegation"
    (P.Codex_provider_surface_api.search_mcp_resource_action
       ~uri:(J.str "connector_openai_search_service/t/open") ()
     = J.str "open"
     && P.Codex_provider_surface_otel.bounded_originator_tag_value
          ~originator:(J.str "codex-tui") ()
        = J.str "codex-tui"
     && P.Codex_provider_census_login.same_login
          ~previous:
            (J.obj
               [
                 ("api_auth_mode", J.str "chatgpt");
                 ("chatgpt_user_id", J.str "u");
                 ("account_id", J.str "w");
                 ("login_owner_id", J.str "a");
               ])
          ~current:
            (J.obj
               [
                 ("api_auth_mode", J.str "chatgpt");
                 ("chatgpt_user_id", J.str "u");
                 ("account_id", J.str "w");
                 ("login_owner_id", J.str "a");
               ])
          ()
        = J.bool true);

  check "root tls semantics service tier supply"
    (let module S = P.Codex_provider_root_tls_semantics in
     S.codex_provider_root_tls_semantics_registry_count = 31
     && S.normalize_configured_service_tier ~fast_mode:true
          ~ultrafast_mode:true ~configured:(Some "fast")
          S.Inherit_configured_tier
        = Some "priority"
     && S.normalize_configured_service_tier ~fast_mode:false
          ~ultrafast_mode:true ~configured:(Some "priority")
          S.Inherit_configured_tier
        = None
     && S.normalize_configured_service_tier ~fast_mode:false
          ~ultrafast_mode:false ~configured:(Some "flex")
          S.Clear_to_default_tier
        = Some "default"
     && S.normalize_configured_service_tier ~fast_mode:true
          ~ultrafast_mode:false ~configured:None
          (S.Set_service_tier "ultrafast")
        = None
     && S.service_tier_enabled ~fast_mode:false ~ultrafast_mode:false "flex"
     && S.service_tier_for_request ~advertised_tier_ids:[]
          (Some "default")
        = None
     && S.service_tier_for_request ~advertised_tier_ids:[] (Some "flex")
        = Some "flex"
     && S.unsupported_service_tier_warning ~fast_mode:true
          ~ultrafast_mode:true ~configured:(Some "priority") ~model:"m"
          ~advertised_tier_ids:[]
        = Some
            "Configured service tier `priority` is not advertised as \
             supported for model `m` and will be omitted from requests."
     && S.unsupported_service_tier_warning ~fast_mode:false
          ~ultrafast_mode:true ~configured:(Some "priority") ~model:"m"
          ~advertised_tier_ids:[]
        = None
     && S.bedrock_advertised_tier_ids S.Bedrock_mantle "openai.gpt-6-astra"
        = [ "ultrafast" ]
     && S.bedrock_advertised_tier_ids S.Bedrock_mantle
          "global.openai.gpt-6-astra"
        = []
     && S.bedrock_advertised_tier_ids S.Bedrock_runtime
          "us.openai.gpt-6.2-astra"
        = [ "ultrafast" ]
     && (let normalized =
           S.normalize_bundled_bedrock_model_tiers S.Bedrock_mantle
             {
               S.slug = "openai.gpt-6.1-sol";
               additional_speed_tiers = [ "fast" ];
               service_tiers = [ ("priority", "Priority", "x") ];
               default_service_tier = Some "priority";
             }
         in
         normalized.additional_speed_tiers = []
         && normalized.default_service_tier = None
         && List.map (fun (id, _, _) -> id) normalized.service_tiers
            = [ "ultrafast" ]));
  check "root tls semantics code mode warnings"
    (let module S = P.Codex_provider_root_tls_semantics in
     S.requested_tool_mode ~model_tool_mode:(Some S.Direct)
       ~code_mode_only:true ~code_mode:true
     = S.Direct
     && S.requested_tool_mode ~model_tool_mode:None ~code_mode_only:false
          ~code_mode:true
        = S.Code_mode
     && S.effective_tool_mode ~code_mode_available:false
          ~disable_in_process_fallback:false ~model_tool_mode:None
          ~code_mode_only:false ~code_mode:true
        = S.Direct
     && S.effective_tool_mode ~code_mode_available:false
          ~disable_in_process_fallback:true ~model_tool_mode:None
          ~code_mode_only:false ~code_mode:true
        = S.Code_mode
     && S.unsupported_code_mode_warning ~model:"m" ~model_tool_mode:None
          ~synthetic_origin:false ~code_mode:true ~code_mode_only:false
        = Some
            "Code Mode is enabled in configuration, but model `m` does not \
             advertise Code Mode support. This may degrade model \
             performance. Disable `features.code_mode` and \
             `features.code_mode_only`, or select a model whose metadata \
             enables Code Mode."
     && S.unsupported_code_mode_warning ~model:"m" ~model_tool_mode:None
          ~synthetic_origin:true ~code_mode:true ~code_mode_only:false
        = None
     && (let service = S.code_mode_service_create (Error "host missing") in
         let first =
           S.root_warning_messages ~fast_mode:true ~ultrafast_mode:true
             ~configured_tier:(Some "priority") ~model:"m"
             ~advertised_tier_ids:[] ~synthetic_origin:false
             ~model_tool_mode:None ~code_mode:true ~code_mode_only:false
             ~code_mode_available:false ~disable_in_process_fallback:false
             ~service
         in
         let second =
           S.model_warnings_for_turn ~model:"m" ~synthetic_origin:false
             ~model_tool_mode:None ~code_mode:true ~code_mode_only:false
             ~code_mode_available:false ~disable_in_process_fallback:false
             ~service
         in
         List.length first = 3
         && P.Codex_encoding_utilities.contains_substring (List.nth first 0)
              "Configured service tier"
         && P.Codex_encoding_utilities.contains_substring (List.nth first 1)
              "Code Mode is unavailable because host missing. Falling back \
               to direct tools"
         && P.Codex_encoding_utilities.contains_substring (List.nth first 2)
              "does not advertise Code Mode support"
         && S.model_warnings_for_turn ~model:"m" ~synthetic_origin:true
              ~model_tool_mode:None ~code_mode:false ~code_mode_only:false
              ~code_mode_available:true ~disable_in_process_fallback:false
              ~service
            = [ "Model metadata for `m` not found. Defaulting to fallback \
                 metadata; this can degrade performance and cause issues." ]
         && List.length second = 1
         && P.Codex_encoding_utilities.contains_substring (List.hd second)
              "does not advertise Code Mode support"));
  check "root tls semantics custom ca pem"
    (let module S = P.Codex_provider_root_tls_semantics in
     let getenv pairs key = List.assoc_opt key pairs in
     S.configured_ca_bundle
       (getenv
          [ ("CODEX_CA_CERTIFICATE", ""); ("SSL_CERT_FILE", "/tmp/ssl.pem") ])
     = Some { S.source_env = "SSL_CERT_FILE"; path = "/tmp/ssl.pem" }
     && S.has_custom_trust (getenv [ ("SSL_CERT_DIR", "") ])
     && not (S.has_custom_trust (getenv [ ("CODEX_CA_CERTIFICATE", "") ]))
     && S.der_item_length "\x30\x03\x02\x01\x05\x05\x00" = Some 5
     && S.der_item_length "\x30\x80\x02\x01\x05" = None
     && S.der_item_length "\x30\x82\x01\x00\x02" = None
     && (let bundle = { S.source_env = "CODEX_CA_CERTIFICATE"; path = "ca.pem" } in
         let pem =
           "comment\n-----BEGIN TRUSTED CERTIFICATE-----\nMAMCAQUFAA==\n\
            -----END TRUSTED CERTIFICATE-----\n-----BEGIN X509 \
            CRL-----\nMAA=\n-----END X509 CRL-----\n"
         in
         (match S.parse_ca_certificates bundle pem with
          | Ok loaded ->
              loaded.certificates = [ "\x30\x03\x02\x01\x05" ]
              && loaded.ignored_crl_count = 1
          | Error _ -> false)
         && (match S.parse_ca_certificates bundle "" with
             | Error error ->
                 S.build_custom_ca_transport_error_io_kind error = "InvalidData"
                 && P.Codex_encoding_utilities.contains_substring
                      (S.build_custom_ca_transport_error_to_string error)
                      "no certificates found in PEM file"
             | Ok _ -> false)
         && (match
               S.parse_ca_certificates bundle
                 "-----BEGIN CERTIFICATE-----\n!!!\n-----END \
                  CERTIFICATE-----\n"
             with
             | Error error ->
                 P.Codex_encoding_utilities.contains_substring
                   (S.build_custom_ca_transport_error_to_string error)
                   "failed to parse PEM file"
             | Ok _ -> false))
     && S.build_custom_ca_transport_error_io_kind
          (S.Build_client_with_system_roots { source = "x" })
        = "Other");
  check "root tls semantics builder and client tls"
    (let module S = P.Codex_provider_root_tls_semantics in
     let identity_builder =
       {
         S.tls_backend = S.Tls_transport_default;
         tls =
           {
             S.root_certificate_pem = Some "root";
             client_identity_pem = Some "identity";
           };
         http2_prior_knowledge = false;
       }
     in
     let decision = S.reqwest_tls_decision identity_builder in
     decision.use_rustls_tls && decision.https_only
     && (not decision.tls_built_in_root_certs)
     && decision.add_root_certificate && decision.install_identity
     && S.resolved_route_tls_path identity_builder = S.Explicit_tls_route
     && (S.reqwest_tls_decision S.http_client_builder_tls_default)
          .use_rustls_tls
        = false
     && (S.build_with_macos_rustls_plan ()).alpn_protocols
        = [ "h2"; "http/1.1" ]
     && not (S.build_with_macos_rustls_plan ()).tls_backend_fallback
     && (S.build_with_tls_plan S.http_client_tls_config_default)
          .tls_backend_fallback
     && S.http_client_tls_config_debug identity_builder.tls
        = "HttpClientTlsConfig { explicit_root: true, client_identity: true }"
     && (match
           S.windows_proxy_tls_plan
             {
               S.root_certificate_pem = None;
               client_identity_pem =
                 Some
                   "-----BEGIN CERTIFICATE-----\nMAMCAQU=\n-----END \
                    CERTIFICATE-----\n-----BEGIN PRIVATE \
                    KEY-----\na2V5Ynl0ZXM=\n-----END PRIVATE KEY-----\n";
             }
         with
         | Ok
             (S.Windows_proxy_tls_custom
                {
                  explicit_root_certificates = None;
                  client_certificates = [ _ ];
                  client_private_key = Some "keybytes";
                }) ->
             true
         | _ -> false)
     && (match
           S.windows_proxy_tls_plan
             {
               S.root_certificate_pem = None;
               client_identity_pem =
                 Some
                   "-----BEGIN CERTIFICATE-----\nMAMCAQU=\n-----END \
                    CERTIFICATE-----\n";
             }
         with
         | Error "missing private key" -> true
         | _ -> false)
     && S.windows_proxy_tls_plan S.http_client_tls_config_default
        = Ok S.Windows_proxy_tls_default
     && S.build_with_custom_ca_fallback_outcome
          ~build_custom_ca:(fun () -> Error "bad ca")
          ~build_fallback:(fun () -> Error "bad fallback")
        = (S.Plain_client_fallback, true));
  check "root tls semantics fallback cache native roots"
    (let module S = P.Codex_provider_root_tls_semantics in
     let cache = S.rustls_client_cache_create () in
     S.rustls_cache_remember cache ~url:"https://Example.COM/path"
       ~route:"direct" ~client:"c1";
     S.rustls_cache_remember cache ~url:"http://example.com/" ~route:"direct"
       ~client:"c2";
     S.rustls_cache_requires_rustls cache ~url:"https://example.com:443/"
       ~route:"direct"
     && S.rustls_cache_client_for_route cache ~route:"direct" = Some "c1"
     && S.should_retry_with_rustls ~is_connect:true ~is_timeout:false
          ~sources:
            [ { S.message = "tlsv1 alert protocol version"; raw_os_error = None } ]
     && not
          (S.should_retry_with_rustls ~is_connect:true ~is_timeout:false
             ~sources:
               [
                 { S.message = "bad protocol version"; raw_os_error = None };
                 { S.message = "certificate expired"; raw_os_error = None };
               ])
     && S.has_retryable_tls_error
          [ { S.message = "schannel"; raw_os_error = Some (-2146893054) } ]
     && not
          (S.should_retry_with_rustls ~is_connect:true ~is_timeout:true
             ~sources:
               [ { S.message = "bad protocol version"; raw_os_error = None } ])
     && S.trust_settings_of_status ~status:(-25263) ~data:None = Some ""
     && S.trust_settings_of_status ~status:0 ~data:None = None
     && (let loader = S.native_roots_loader_create () in
         let no_env _ = None in
         S.native_roots_begin_load loader ~getenv:no_env
         = S.Start_native_roots_load 0
         && S.native_roots_begin_load loader ~getenv:no_env
            = S.Coalesce_in_flight_load 0
         && (S.native_roots_complete_load loader ~id:0 ~roots:[ "r" ];
             S.native_roots_begin_load loader ~getenv:no_env
             = S.Start_native_roots_load 1)
         && S.native_roots_begin_load loader
              ~getenv:(fun key ->
                if key = "SSL_CERT_FILE" then Some "" else None)
            = S.Fresh_native_roots_read)
     && S.windows_tls_path (fun _ -> None) = S.Windows_platform_verifier
     && S.windows_tls_path (fun key ->
          if key = "SSL_CERT_DIR" then Some "/tmp" else None)
        = S.Windows_custom_ca_path);
  check "root tls semantics surface delegation"
    (P.Codex_provider_surface_http.with_rustls_tls ()
     = J.obj
         [
           ("use_preconfigured_tls", J.bool false);
           ("use_rustls_tls", J.bool true);
           ("tls_built_in_root_certs", J.bool true);
           ("add_root_certificate", J.bool false);
           ("install_identity", J.bool false);
           ("https_only", J.bool false);
         ]
     && P.Codex_provider_surface_http.requires_rustls
          ~url:(J.str "https://unknown.example/") ~route:(J.str "direct") ()
        = J.bool false
     && P.Codex_provider_surface_http.client_for_route
          ~route:(J.str "no-such-route") ()
        = J.Null);

  check "otel trace semantics traceparent and callback parent"
    (let module T = P.Codex_provider_otel_trace_semantics in
     let valid = "00-00000000000000000000000000000001-0000000000000002-01" in
     match
       T.context_from_trace_headers ~traceparent:(Some valid)
         ~tracestate:(Some "vendor=value")
     with
     | None -> false
     | Some parent ->
         parent.is_remote && T.sampled parent
         && T.format_traceparent parent = valid
         && (match T.span_link_capture parent with
             | None -> false
             | Some link ->
                 T.verified_callback_parent link valid <> None
                 && T.verified_callback_parent link
                      "00-00000000000000000000000000000001-2-01"
                    = None
                 && T.verified_callback_parent link
                      "00-1-0000000000000002-01"
                    = None
                 && T.verified_callback_parent link
                      "00-00000000000000000000000000000001-+000000000000002-01"
                    = None
                 && T.verified_callback_parent link (valid ^ "-") = None
                 && T.verified_callback_parent link
                      "00-00000000000000000000000000000009-0000000000000002-01"
                    = None)
         && T.parse_traceparent
              "ff-00000000000000000000000000000001-0000000000000002-01"
            = None
         && T.parse_traceparent
              "00-00000000000000000000000000000000-0000000000000002-01"
            = None
         && T.context_from_w3c_trace_context
              { T.traceparent = None; tracestate = Some "vendor=value" }
            = None
         && T.current_span_trace_id (Some parent)
            = Some "00000000000000000000000000000001");
  check "otel trace semantics tracestate validate and merge"
    (let module T = P.Codex_provider_otel_trace_semantics in
     T.validate_tracestate_entries
       [ ("vendor", [ ("k", "v"); ("a", "1") ]) ]
     = Ok ()
     && (match
           T.validate_tracestate_entries [ ("vendor", [ ("k:k", "v") ]) ]
         with
         | Error "invalid configured tracestate field key vendor.k:k" ->
             true
         | _ -> false)
     && (match T.validate_tracestate_entries [ ("Vendor", [ ("k", "v") ]) ] with
         | Error msg ->
             String.length msg > 31
             && String.sub msg 0 31 = "invalid configured tracestate: "
         | Ok () -> false)
     && T.validate_tracestate_entries [ ("vendor", []) ] <> Ok ()
     && T.merge_tracestate_entries (Some "vendor=a:1;k:old,other=x")
          [ ("vendor", [ ("k", "new"); ("z", "9") ]) ]
        = Some "vendor=a:1;k:new;z:9,other=x"
     && T.merge_tracestate_entries (Some "not a tracestate") []
        = None
     && T.parse_tracestate "a=1,a=2" = None
     && T.tracestate_key_valid "tenant@system"
     && not (T.tracestate_key_valid "9vendor")
     && (T.reset_trace_context_state_for_test ();
         T.set_tracestate_entries [ ("vendor", [ ("k", "v") ]) ] = Ok ()
        && T.set_tracestate_entries [ ("vendor", [ ("bad:key", "v") ]) ]
           <> Ok ()
         && T.get_tracestate_entries () = [ ("vendor", [ ("k", "v") ]) ]));
  check "otel trace semantics serialize inject and env parent"
    (let module T = P.Codex_provider_otel_trace_semantics in
     T.reset_trace_context_state_for_test ();
     let ctx =
       {
         T.trace_id = "00000000000000000000000000000001";
         span_id = "0000000000000002";
         trace_flags = 1;
         is_remote = false;
         trace_state = [ ("vendor", "value") ];
       }
     in
     let trace = T.span_w3c_trace_context ctx in
     trace
     = Some
         {
           T.traceparent =
             Some "00-00000000000000000000000000000001-0000000000000002-01";
           tracestate = Some "vendor=value";
         }
     && T.span_w3c_trace_context T.invalid_span_context = None
     && (let headers, installed =
           T.inject_span_w3c_trace_headers ctx
             [ ("traceparent", "old"); ("x-keep", "1") ]
         in
         installed
         && List.assoc_opt "x-keep" headers = Some "1"
         && List.assoc_opt "tracestate" headers = Some "vendor=value")
     && (let headers, installed =
           T.inject_w3c_trace_headers
             (Some { T.traceparent = None; tracestate = None })
             [ ("traceparent", "old"); ("tracestate", "old") ]
         in
         installed && headers = [])
     && (let headers, installed =
           T.inject_span_w3c_trace_headers T.invalid_span_context
             [ ("traceparent", "old") ]
         in
         (not installed) && headers = [ ("traceparent", "old") ])
     && (let getenv = function
           | "TRACEPARENT" ->
               Some "00-00000000000000000000000000000001-0000000000000002-01"
           | _ -> None
         in
         let first, log = T.traceparent_context_from_env_with getenv in
         let second, _ =
           T.traceparent_context_from_env_with (fun _ -> None)
         in
         first <> None && first = second
         && log = T.Env_parent_detected
         && T.env_parent_log_message T.Env_parent_invalid
            = Some
                "TRACEPARENT is set but invalid; ignoring trace context"));
  check "otel trace semantics tool result preview and fields"
    (let module T = P.Codex_provider_otel_trace_semantics in
     T.reset_tool_result_seq_for_test ();
     let preview = T.telemetry_preview "éé" { T.max_bytes = 3 } in
     preview.truncated
     && preview.text = "é\n" ^ T.truncation_notice
     && (T.telemetry_preview T.truncation_notice
           T.tool_result_log_config_default)
          .truncated
        = false
     && (T.telemetry_preview "\nsecret" { T.max_bytes = 0 }).text
        = T.truncation_notice
     && (T.telemetry_preview "first\r\nsecond" { T.max_bytes = 7 }).text
        = "first\r\n" ^ T.truncation_notice
     && T.rust_lines_count "a\r\nb\n" = 2
     && T.rust_lines_count "" = 0
     && (let common, log_fields, trace_fields =
           T.emit_tool_result_fields
             { T.product_sku = Some "sku"; agent_name = None }
             T.tool_result_log_config_default
             {
               T.tool_name = "shell";
               tool_name_namespace = None;
               call_id = "c1";
               arguments = "{}";
               mcp_server = "";
               mcp_server_origin = "";
               duration_ms = 12;
               success = true;
               output = "one\ntwo";
             }
         in
         List.assoc_opt "tool_result_seq" common = Some (J.int 1)
         && List.assoc_opt "tool_namespace" common
            = Some (J.str "functions")
         && List.assoc_opt "output" log_fields = Some (J.str "one\ntwo")
         && List.assoc_opt "tool_origin" trace_fields
            = Some (J.str "builtin")
         && List.assoc_opt "output_line_count" trace_fields
            = Some (J.int 2))
     && T.next_tool_result_seq () = 2);
  check "otel trace semantics additional context span attrs originator"
    (let module T = P.Codex_provider_otel_trace_semantics in
     let fields =
       T.additional_context_key_fields
         {
           T.turn_id = "t1";
           slug = "s";
           getter_enabled = true;
           key = "k";
           listed = None;
           can_defer = false;
           submitted_value_bytes = None;
         }
     in
     List.assoc_opt "selection" fields = Some (J.str "missing_list")
     && List.assoc_opt "key_source" fields = Some (J.str "world_state")
     && List.assoc_opt "value_bytes" fields = Some J.Null
     && T.validate_span_attributes [ ("", "v") ]
        = Error "configured span attribute key must not be empty"
     && T.validate_span_attributes [ ("k", "v") ] = Ok ()
     && T.auth_storage_originator_from_client_name "Codex Desktop"
        = "codex_desktop"
     && T.auth_storage_originator_from_client_name "something-else"
        = "other"
     && T.auth_storage_originator_current () = "none"
     && T.auth_storage_originator_sync_scope "codex_exec" (fun () ->
            T.auth_storage_originator_current ())
        = "codex_exec"
     && T.auth_storage_originator_current () = "none");
  check "otel trace semantics surface delegation"
    (let module T = P.Codex_provider_otel_trace_semantics in
     T.reset_trace_context_state_for_test ();
     P.Codex_provider_surface_otel.telemetry_preview
       ~content:(J.str "hello") ~limits:(J.obj [ ("max_bytes", J.int 2) ])
       ()
     = J.obj
         [
           ("text", J.str ("he\n" ^ T.truncation_notice));
           ("truncated", J.bool true);
         ]
     && P.Codex_provider_surface_otel.validate_tracestate_entries
          ~entries:
            (J.obj [ ("vendor", J.obj [ ("k", J.str "v") ]) ])
          ()
        = J.obj [ ("ok", J.bool true) ]
     && P.Codex_provider_census_analytics.validate_span_attributes
          ~attributes:(J.obj [ ("", J.str "v") ]) ()
        = J.obj
            [
              ("ok", J.bool false);
              ( "error",
                J.str "configured span attribute key must not be empty" );
            ]
     && P.Codex_provider_surface_otel.from_client_name
          ~name:(J.str "Codex Desktop") ()
        = J.str "codex_desktop"
     && T.codex_provider_otel_trace_semantics_registry_count = 25);

  check "plugin root semantics id and segment validation"
    (let module T = P.Codex_provider_plugin_root_semantics in
     (match T.plugin_id_parse "my.plugin@openai-curated-remote" with
      | Ok id -> T.plugin_id_as_key id = "my.plugin@openai-curated-remote"
      | Error _ -> false)
     && T.plugin_id_parse "no-at-sign"
        = Error
            "invalid plugin key `no-at-sign`; expected \
             <plugin>@<marketplace>"
     && T.plugin_id_parse "a@b@c"
        = Error "invalid plugin name: only ASCII letters, digits, `.`, \
                 `_`, and `-` are allowed in `a@b@c`"
     && T.validate_plugin_segment ".hidden" "plugin name"
        = Error
            "invalid plugin name: dots must separate non-empty name \
             segments"
     && T.validate_plugin_segment "has.dot" "marketplace name"
        = Error
            "invalid marketplace name: only ASCII letters, digits, `_`, \
             and `-` are allowed"
     && T.validate_plugin_version_segment ".."
        = Error "invalid plugin version: path traversal is not allowed"
     && T.is_valid_remote_plugin_id "abc-DEF_123~"
     && not (T.is_valid_remote_plugin_id "has.dot")
     && not (T.is_valid_remote_plugin_id ""));
  check "plugin root semantics version ordering and active selection"
    (let module T = P.Codex_provider_plugin_root_semantics in
     T.compare_plugin_versions "1.10.0" "1.9.0" > 0
     && T.compare_plugin_versions "1.0.0-alpha" "1.0.0" < 0
     && T.compare_plugin_versions "1.0.0-alpha.1" "1.0.0-alpha.beta" < 0
     && T.compare_plugin_versions "1.0.0+build" "1.0.0" = 0
     && T.compare_plugin_versions "local" "9.9.9" > 0
     && T.active_plugin_version_of_entries
          [ ("1.2.0", true); ("1.10.0", true); ("2.0.0", false) ]
        = Some "1.10.0"
     && T.active_plugin_version_of_entries
          [ ("9.9.9", true); ("local", true) ]
        = Some "local"
     && T.active_plugin_version_of_entries [ ("bad/version", true) ]
        = None
     && T.old_plugin_version_would_stay_active ~old_version:"local"
          ~new_version:"9.9.9"
     && T.removable_old_versions
          ~entries:[ ("1.0.0", true); ("2.0.0", true); ("x", false) ]
          ~new_version:"2.0.0"
        = [ "1.0.0" ]);
  check "plugin root semantics store root supply"
    (let module T = P.Codex_provider_plugin_root_semantics in
     match T.plugin_store_try_new "/home/u/.codex" with
     | Error _ -> false
     | Ok roots ->
         let id =
           { T.plugin_name = "demo"; marketplace_name = "openai-curated" }
         in
         roots.T.store_root = "/home/u/.codex/plugins/cache"
         && roots.T.store_data_root = "/home/u/.codex/plugins/data"
         && T.plugin_base_root roots id
            = "/home/u/.codex/plugins/cache/openai-curated/demo"
         && T.plugin_root roots id "1.2.3"
            = "/home/u/.codex/plugins/cache/openai-curated/demo/1.2.3"
         && T.plugin_data_root roots id
            = "/home/u/.codex/plugins/data/demo-openai-curated"
         && T.starts_with "/home/u/.codex/plugins/data/agent-plugins/"
              (T.plugin_data_root_for_format roots id T.Agent_plugin)
         && String.length (T.agent_plugin_data_root roots id)
            = String.length "/home/u/.codex/plugins/data/agent-plugins/"
              + 64
         && T.remote_plugin_install_metadata_path roots id
            = "/home/u/.codex/plugins/cache/openai-curated/demo/\
               .codex-remote-plugin-install.json"
         && T.plugin_store_try_new "relative/home"
            = Error
                "failed to resolve plugin cache root: path is not \
                 absolute"
         && T.staging_dir_for "/c/market/demo"
            = Ok "/c/market/.remote-plugin-install-staging");
  check "plugin root semantics receipt and manifest version"
    (let module T = P.Codex_provider_plugin_root_semantics in
     T.parse_remote_plugin_id
       "{\"schema_version\":1,\"remote_plugin_id\":\"  abc-1 \"}"
     = Ok "abc-1"
     && T.parse_remote_plugin_id
          "{\"schema_version\":2,\"remote_plugin_id\":\"abc\"}"
        = Error
            "unsupported remote plugin install metadata schema version: 2"
     && (match T.stage_remote_plugin_install_metadata_contents " abc " with
         | Ok contents ->
             T.parse_remote_plugin_id contents = Ok "abc"
             && T.ends_with "}\n" contents
         | Error _ -> false)
     && T.plugin_version_for_manifest_contents "{\"name\":\"demo\"}"
        = Ok "local"
     && T.plugin_version_for_manifest_contents
          "{\"version\":\" 1.2.3 \"}"
        = Ok "1.2.3"
     && T.plugin_version_for_manifest_contents "{\"version\":\"  \"}"
        = Error "invalid plugin version in plugin.json: must not be blank"
     && T.plugin_version_for_manifest_contents "{\"version\":3}"
        = Error "invalid plugin version in plugin.json: expected string"
     && (let agent =
           "{\"$schema\":\"" ^ T.agent_plugin_schema_uri ^ "\"}"
         in
         T.plugin_version_for_manifest_contents agent = Ok "1.0.0")
     && (let agent_bad =
           "{\"$schema\":\"" ^ T.agent_plugin_schema_uri
           ^ "\",\"version\":\"not a segment!\"}"
         in
         match T.plugin_version_for_manifest_contents agent_bad with
         | Ok v -> T.starts_with "agent-plugins-" v && String.length v = 38
         | Error _ -> false)
     && T.error_context_sub_error_type "Failed To Read Plugin"
        = "failed_to_read_plugin");
  check "plugin root semantics scope canonicalization and entry state"
    (let module T = P.Codex_provider_plugin_root_semantics in
     T.remote_plugin_scope_from_marketplace_name "workspace-shared-with-me"
     = Some T.Workspace
     && T.remote_plugin_scope_from_marketplace_name "other" = None
     && T.remote_plugin_canonical_marketplace_name ~plugin_id:"p1"
          ~scope:T.Workspace ~discoverability:(Some T.Private)
        = Ok "workspace-shared-with-me"
     && T.remote_plugin_canonical_marketplace_name ~plugin_id:"p1"
          ~scope:T.Workspace ~discoverability:None
        = Error "workspace plugin `p1` did not include discoverability"
     && (match
           T.local_plugin_id ~plugin_id:"p1" ~name:"demo" ~scope:T.Global
             ~discoverability:None
         with
         | Ok id -> T.plugin_id_as_key id = "demo@openai-curated-remote"
         | Error _ -> false)
     && T.entry_state_classify ~receipt:(Ok (Some "abc-1"))
          ~receipt_is_symlink:false ~active_version:(Some "1.0.0")
        = Ok (T.Remote ("abc-1", Some "1.0.0"))
     && T.entry_state_classify ~receipt:(Ok None)
          ~receipt_is_symlink:false ~active_version:(Some "1.0.0")
        = Ok (T.Missing_receipt "1.0.0")
     && T.entry_state_classify
          ~receipt:(Error ("failed to read", "permission_denied"))
          ~receipt_is_symlink:false ~active_version:None
        = Ok (T.Replaceable None)
     && T.entry_state_matches_remote_release
          (T.Remote ("abc-1", Some "1.0.0"))
          ~remote_id:"abc-1" ~version:"1.0.0");
  check "plugin root semantics bundle validation and delegation"
    (let module T = P.Codex_provider_plugin_root_semantics in
     let validate ~release_version ~url =
       T.validate_remote_plugin_bundle ~remote_plugin_id:"abc-1"
         ~remote_marketplace_name:"openai-curated-remote" ~scope:T.Global
         ~plugin_name:"demo" ~release_version ~bundle_download_url:url
         ~bundle_download_error:None ~plugin_release_id:None
         ~app_manifest:None ~allow_loopback_http:false
     in
     (match validate ~release_version:(Some " 1.2.3 ")
              ~url:(Some "https://example.com/b.tgz") with
      | Ok bundle ->
          bundle.T.bundle_plugin_version = "1.2.3"
          && T.plugin_id_as_key bundle.T.bundle_plugin_id
             = "demo@openai-curated-remote"
      | Error _ -> false)
     && (match validate ~release_version:None
                 ~url:(Some "https://example.com/b.tgz") with
         | Error err ->
             T.bundle_install_error_display err
             = "backend did not return a release version for remote \
                plugin `abc-1`"
             && T.download_failure_reason err = None
         | Ok _ -> false)
     && (match validate ~release_version:(Some "1.0.0")
                 ~url:(Some "http://example.com/b.tgz") with
         | Error err ->
             T.download_failure_reason err = Some "download_error"
         | Ok _ -> false)
     && T.download_failure_reason
          (T.Missing_bundle_download_url ("abc", None, None))
        = Some "unknown"
     && T.bundle_install_error_sub_error_type
          (T.Download_status ("h", 429, ""))
        = Some "http_429"
     && P.Codex_provider_surface_plugin.from_marketplace_name
          ~name:(J.str "created-by-me-remote") ()
        = J.str "USER"
     && P.Codex_provider_surface_plugin.validate_plugin_version_segment
          ~plugin_version:(J.str "1.0.0") ()
        = J.obj [ ("ok", J.bool true) ]
     && P.Codex_provider_surface_plugin.error_context_sub_error_type
          ~context:(J.str "Failed To Read") ()
        = J.str "failed_to_read"
     && T.codex_provider_plugin_root_semantics_registry_count = 32);


  check "root tls supply rustls provider and factory reuse key"
    (let module T = P.Codex_provider_root_tls_supply_semantics in
     let once = T.rustls_provider_once_create () in
     T.ensure_rustls_crypto_provider once ~install_result:(Ok ())
       ~installed_schemes:(Some [ T.required_signature_scheme ])
     = T.Ensure_installed_aws_lc_rs
     && T.ensure_rustls_crypto_provider once ~install_result:(Ok ())
          ~installed_schemes:None
        = T.Ensure_already_ran
     && T.ensure_rustls_crypto_provider_once ~install_result:(Error ())
          ~installed_schemes:None
        = T.Ensure_preserved_preinstalled
     && T.ensure_rustls_crypto_provider_once ~install_result:(Ok ())
          ~installed_schemes:(Some [])
        = T.Ensure_panic
            "installed rustls crypto provider must support \
             ECDSA_NISTP521_SHA512"
     && T.reusable_default_proxy
          [ ("HTTP_PROXY", "http://p:1"); ("HTTPS_PROXY", "http://p:2") ]
          ~manual_proxies_disabled:None
        = Some T.Proxy_transport_default
     && T.reusable_default_proxy
          [ ("ALL_PROXY", "http://p:1") ]
          ~manual_proxies_disabled:(Some true)
        = None
     && T.factory_reuse_key
          (T.http_client_factory_new T.Respect_system_proxy)
          ~has_custom_trust:false ~env:[]
          ~platform:T.Reuse_platform_other
        = None
     && T.factory_allows_system_proxy_fallback
          (T.factory_with_system_proxy_fallback
             (T.http_client_factory_new T.Reqwest_default))
     && not
          (T.factory_allows_system_proxy_fallback
             (T.factory_with_system_proxy_fallback
                (T.http_client_factory_new T.Respect_system_proxy))));
  check "root tls supply route resolution and env precedence"
    (let module T = P.Codex_provider_root_tls_supply_semantics in
     T.proxy_resolution_url "wss://example.com/x"
     = "https://example.com/x"
     && T.env_proxy_kind_of_request_url "wss://example.com"
        = T.Env_secure_websocket
     && (match T.request_origin_parse "https://Example.COM:8443/x" with
         | Some o ->
             o.T.origin_host = "example.com" && o.T.origin_port = 8443
         | None -> false)
     && (match
           T.resolve_env_proxy_route
             [ ("http_proxy", "http://lower:1") ]
             T.Env_secure_websocket
         with
         | T.Route_proxy { url; no_proxy } ->
             url = "http://lower:1" && no_proxy = None
         | _ -> false)
     && T.resolve_proxy_route_with []
          ~request_url:"https://example.com" ~policy:T.Reqwest_default
          ~resolve_system:(fun _ _ -> T.System_direct)
        = T.Route_transport_default
     && T.resolve_proxy_route_with []
          ~request_url:"not a url" ~policy:T.Respect_system_proxy
          ~resolve_system:(fun _ _ -> T.System_proxy "http://p:1")
        = T.Route_direct
     && T.outbound_proxy_route_debug
          (T.Route_proxy { url = "http://u:p@h"; no_proxy = None })
        = "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }");
  check "root tls supply proxy cache and no_proxy grammar"
    (let module T = P.Codex_provider_root_tls_supply_semantics in
     let key = T.system_proxy_cache_key "https://example.com" in
     String.length key = 64
     && T.system_proxy_cache_key "https://example.com" = key
     && (let cache =
           T.insert_system_proxy_cache_entry [] ~key
             ~decision:(T.System_unavailable T.Proxy_resolution_unavailable)
             ~now:100.
         in
         snd
           (T.cached_system_proxy_decision_from_cache cache ~key
              ~now:104.)
         <> None
         && snd
              (T.cached_system_proxy_decision_from_cache cache ~key
                 ~now:106.)
            = None)
     && (match T.request_origin_parse "https://api.example.com" with
         | Some origin ->
             T.no_proxy_matches_origin ".example.com" origin
             && T.no_proxy_matches_origin "*.example.com:443" origin
             && not (T.no_proxy_matches_origin "example.com:8443" origin)
             && T.no_proxy_matches_origin "*" origin
         | None -> false)
     && T.parse_proxy_list "SOCKS5 h:1080; DIRECT" ~target_scheme:"https"
        = T.Parsed_direct
     && T.parse_proxy_list "https=proxy.example:8080"
          ~target_scheme:"https"
        = T.Parsed_proxy "http://proxy.example:8080"
     && T.parse_proxy_list "SOCKS h:1080" ~target_scheme:"https"
        = T.Parsed_unsupported_scheme);
  check "root tls supply builder arms and terminals"
    (let module T = P.Codex_provider_root_tls_supply_semantics in
     let b =
       T.http_client_builder_new |> T.builder_http2_prior_knowledge
       |> T.builder_without_pool_idle_timeout
       |> fun b ->
       T.builder_build_with_tls b ~root_certificate:true
         ~client_identity:true
     in
     T.base_reqwest_builder_plan b
     = [
         "pool_idle_timeout:none";
         "http2_prior_knowledge";
         "ensure_rustls_crypto_provider";
         "use_rustls_tls";
         "tls_built_in_root_certs:false";
         "add_root_certificate";
         "identity";
         "https_only:true";
       ]
     && T.base_reqwest_builder_plan
          (T.builder_build_with_tls T.http_client_builder_new
             ~root_certificate:false ~client_identity:true)
        = [
            "ensure_rustls_crypto_provider";
            "use_rustls_tls";
            "identity";
            "https_only:true";
          ]
     && T.base_reqwest_builder_plan T.http_client_builder_new = []
     && T.build_for_resolved_route_plan b = T.Resolved_explicit_tls
     && T.build_for_resolved_route_plan T.http_client_builder_new
        = T.Resolved_custom_ca_route
     && (let key =
           {
             T.reuse_proxy = T.Proxy_direct;
             T.reuse_trust = None;
             T.reuse_fallback_set = false;
           }
         in
         let b = T.builder_with_reuse_key T.http_client_builder_new key in
         T.build_with_custom_ca_fallback_outcome b ~custom_ca_ok:false
           ~system_roots_ok:false
         = T.Fallback_plain_reqwest_new { reuse_key_marked = true }
         && key.T.reuse_fallback_set));
  check "root tls supply pool selection and build matrix"
    (let module T = P.Codex_provider_root_tls_supply_semantics in
     let pool =
       T.pool_new
         (T.http_client_factory_new T.Respect_system_proxy)
         T.Api
       |> T.pool_with_tls_backend_fallback
     in
     T.pool_follows_redirects_manually pool ~network_policy_managed:false
     && T.pool_build_kind pool = T.Pool_build_resolved_route
     && T.pool_build_kind
          (T.pool_with_legacy_direct_proxy_and_custom_ca_fallback pool)
        = T.Pool_build_legacy_direct_fallback
     && T.pool_route_pin
          (T.pool_with_legacy_direct_proxy_and_custom_ca_fallback pool)
        = Some T.Route_direct
     && T.pool_client_selection pool ~route:T.Route_direct
          ~requires_rustls:true ~rustls_client_cached:true
        = T.Select_rustls_cached
     && (let pool =
           List.fold_left T.pool_insert_client pool
             (List.init 20 (fun i ->
                  T.Route_proxy
                    {
                      url = "http://p" ^ string_of_int i;
                      no_proxy = None;
                    }))
         in
         List.length pool.T.pool_clients <= T.max_cached_routes)
     && T.pool_socket_identity_decision ~stored:(Some (1, 2, 3, 4))
          ~current:None
        = `Clear_cache);
  check "root tls supply execution gates and delegation"
    (let module T = P.Codex_provider_root_tls_supply_semantics in
     T.retry_with_rustls_decision ~has_rustls_cache:true
       ~has_replay:true ~scheme:"https"
       ~selected:T.Selected_rustls_fallback ~should_retry:true
       ~replay_clone_ok:true ~candidate_cached:false
     = T.Retry_rustls_return_original
     && T.retry_with_rustls_decision ~has_rustls_cache:true
          ~has_replay:true ~scheme:"https"
          ~selected:T.Selected_transport_default ~should_retry:true
          ~replay_clone_ok:true ~candidate_cached:true
        = T.Retry_rustls_proceed { candidate_cached = true }
     && not (T.retry_with_rustls_remember ~windows_proxy_pipe:true)
     && T.set_remaining_timeout ~deadline:(Some 10.) ~now:10.
        = Error T.Request_error_timeout
     && T.redirect_loop_decision ~next_scheme:"ftp" ~redirects:0
          ~same_origin_redirects_only:false ~same_origin:true
        = T.Redirect_unsupported_scheme "ftp"
     && T.redirect_loop_decision ~next_scheme:"https"
          ~redirects:T.max_redirects ~same_origin_redirects_only:false
          ~same_origin:true
        = T.Redirect_too_many
     && T.request_error_failure_class T.Request_error_timeout
          ~source_chain:[]
        = Some T.Connect_timeout
     && T.build_route_aware_error_display
          (T.Build_error_invalid_proxy_config T.Auth)
        = "Failed to configure outbound proxy selected for auth"
     && P.Codex_provider_surface_http.follows_redirects ()
        = J.bool true
     && P.Codex_provider_census_transport.failure_class ()
        = J.obj [ ("failure_class", J.str "connect_timeout") ]
     && T.codex_provider_root_tls_supply_semantics_registry_count = 40);


  check "login root supply originator and user agent"
    (let module T = P.Codex_provider_login_root_supply_semantics in
     (T.get_originator_value ~env_override:(Some "env_orig")
        ~provided:(Some "provided"))
       .T.resolved_originator.T.originator_value
     = "env_orig"
     && (T.get_originator_value ~env_override:(Some "bad\nvalue")
           ~provided:(Some "provided"))
          .T.resolved_originator.T.originator_value
        = T.default_originator
     && T.is_first_party_originator "Codex Desktop"
     && not (T.is_first_party_originator "codex_atlas")
     && T.is_first_party_chat_originator "codex_atlas"
     && (T.compose_user_agent ~originator_value:"codex_cli_rs"
           ~build_version:"1.0" ~os_type:"Linux" ~os_version:"6"
           ~architecture:None ~terminal_user_agent:"term"
           ~suffix:(Some "  mcp  "))
          .T.user_agent
        = "codex_cli_rs/1.0 (Linux 6; unknown) term (mcp)"
     && T.add_originator_header ~process_originator:"codex_cli_rs"
          ~thread_originator:"codex_cli_rs"
        = T.Originator_header_unchanged
     && T.default_headers ~originator_value:"codex_cli_rs"
          ~user_agent:"ua" ~residency:(Some T.Residency_us)
        = [ ("originator", "codex_cli_rs"); ("user-agent", "ua");
            (T.residency_header_name, "us") ]);
  check "login root supply client route ladders"
    (let module T = P.Codex_provider_login_root_supply_semantics in
     T.route_legacy_fallback ~redirect_policy:T.Redirect_reject
       ~protects_sensitive_headers:true
     = false
     && (match
           T.create_client_for_route_decision ~network_policy_managed:false
             ~protects_sensitive_headers:false ~legacy_fallback:false
             ~sandboxed:true ~outbound_proxy_policy:T.Respect_system_proxy
             ~route_class:"api" ~builder_arms:[]
         with
         | T.Routed_pool { pool_fallback = T.Pool_direct_proxy; _ } -> true
         | _ -> false)
     && T.create_client_for_route_decision ~network_policy_managed:false
          ~protects_sensitive_headers:false ~legacy_fallback:true
          ~sandboxed:false ~outbound_proxy_policy:T.Respect_system_proxy
          ~route_class:"api" ~builder_arms:[]
        = T.Routed_respecting_outbound_proxy_policy
     && T.create_transport_for_routes_decision
          ~redirect_policy:T.Redirect_default
          ~network_policy_managed:false ~protects_sensitive_headers:false
          ~sandboxed:true ~outbound_proxy_policy:T.Respect_system_proxy
          ~route_class:"api"
        = T.Transport_from_default_client
     && (let config =
           T.auth_route_config_with_local_bootstrap_factory
             (T.auth_route_config_from_factory ~factory:"main"
                ~factory_network_policy:"app")
             "bootstrap"
         in
         (T.authentication_factory config ~endpoint:"not a url"
            ~endpoint_parses:false)
           .T.bootstrap_restricted_endpoints
         = []
         && (T.authentication_factory config
               ~endpoint:"https://auth.example" ~endpoint_parses:true)
              .T.bootstrap_factory
            = "bootstrap"));
  check "login root supply grant revision and preference key"
    (let module T = P.Codex_provider_login_root_supply_semantics in
     let tokens =
       { T.login_owner_id = Some "owner"; account_id = Some "acct";
         chatgpt_user_id = Some "user"; oauth_issuer = Some "iss";
         oauth_client_id = Some "client"; refresh_token = "refresh" }
     in
     T.same_credential ~generation_a:3L ~tokens_a:tokens ~generation_b:3L
       ~tokens_b:tokens
     && not
          (T.same_credential ~generation_a:3L ~tokens_a:tokens
             ~generation_b:4L ~tokens_b:tokens)
     && not
          (T.same_account_grant tokens
             { tokens with T.oauth_client_id = Some "other" })
     && T.current_tokens_decision ~owner_current_before:true
          ~storage_ok:false ~stored_tokens:None
          ~owner_current_after:true ~grant_tokens:tokens
        = T.Current_tokens_storage_error
     && (match
           T.chatgpt_preference_key ~is_chatgpt_auth:true
             ~api_auth_mode:T.Auth_chatgpt ~user_id:(Some "user")
             ~workspace_id:(Some "acct")
             ~owner_generation_for_auth:(Some 7L) ~owner_generation:7L
             ~is_current:true
         with
         | Some key -> String.length key = 64
         | None -> false)
     && T.chatgpt_preference_key ~is_chatgpt_auth:true
          ~api_auth_mode:T.Auth_chatgpt ~user_id:(Some "  ")
          ~workspace_id:(Some "acct") ~owner_generation_for_auth:(Some 7L)
          ~owner_generation:7L ~is_current:true
        = None
     && T.compare_for_request
          { T.auth_change_state_default with
            T.change_owner_generation = 2L }
          ~expected_owner:1L ~prepared:T.auth_change_state_default
        = T.Request_owner_changed);
  check "login root supply saved accounts and oauth callback"
    (let module T = P.Codex_provider_login_root_supply_semantics in
     T.supports_saved_accounts ~has_external_auth:false ~is_chatgpt:true
       ~storage_saved_accounts_enabled:true
     && T.selected_login_decision ~is_chatgpt:true
          ~has_external_auth:true ~has_current_token_data:true
        = T.Selected_login_unsupported
     && (match
           T.saved_accounts_listing
             [ (Some "a", true, Some "u1", None, Some "w1");
               (Some "b", true, Some "u2", None, Some "w2") ]
         with
         | Ok [ first; second ] ->
             first.T.listing_active && not second.T.listing_active
         | _ -> false)
     && T.authorization_query_pairs ~client_id:"cid"
          ~redirect_uri:"http://localhost/cb" ~code_challenge:"chal"
          ~state:"st" ~scope:(Some "openid") ~resource:None
          ~extra_parameters:[ ("prompt", "login") ]
        = [ ("response_type", "code"); ("client_id", "cid");
            ("redirect_uri", "http://localhost/cb");
            ("code_challenge", "chal");
            ("code_challenge_method", "S256"); ("state", "st");
            ("scope", "openid"); ("prompt", "login") ]
     && T.callback_validate
          (T.callback_parameters_from_pairs
             [ ("code", "abc"); ("state", "wrong");
               ("error", "access_denied") ])
          ~expected_state:"st"
        = T.Callback_state_mismatch
     && T.callback_validate
          (T.callback_parameters_from_pairs
             [ ("code", "abc"); ("state", "st");
               ("error", "access_denied") ])
          ~expected_state:"st"
        = T.Callback_provider_error ("access_denied", None)
     && T.needs_login_decision ~resolve_ok:true
          ~snapshot_status:T.Status_not_ready
          ~error_login_required:false
        = T.Needs_login_yes
     && (T.publish_status_decision
           ~previous_status:(Some T.Status_started)
           ~previous_credential_equal:false ~status:T.Status_started)
          .T.publish_notified
        = false);
  check "login root supply provider auth selection"
    (let module T = P.Codex_provider_login_root_supply_semantics in
     T.resolve_provider_auth_decision ~has_bearer:false
       ~requires_openai_auth:true ~has_command_auth:false
       ~auth_is_bedrock:true ~has_auth:true
     = T.Resolve_bedrock_unsupported
     && T.resolve_provider_auth_decision ~has_bearer:true
          ~requires_openai_auth:true ~has_command_auth:false
          ~auth_is_bedrock:true ~has_auth:true
        = T.Resolve_bearer
     && T.resolve_provider_auth_for_scope_decision
          ~auth_is_agent_identity:false ~should_bootstrap:true
          ~fallback_engaged:false ~has_auth_manager:true
          ~bootstrap_outcome:`Bootstrap_unavailable
        = T.Scope_bootstrap_fallback_engaged
     && T.bearer_auth_source ~has_api_key:true
          ~has_experimental_token:true
        = T.Bearer_from_api_key
     && T.uses_fedramp_api_key ~is_openai:true ~has_command_auth:false
          ~bearer_fedramp:(Some true) ~requires_openai_auth:false
          ~auth_is_api_key:false ~auth_is_fedramp:false
     && T.auth_selection_mode_label (Some T.Runtime_dual_header)
        = "dual_header"
     && T.refresh_after_unauthorized_first ~has_current_auth:true
          ~headers_ok:true ~headers_empty:false
          ~headers_differ_from_rejected:true ~has_refresh_failure:false
          ~recovery_has_next:false
        = T.Refresh_retry_with_current_headers
     && (match
           T.auth_manager_for_provider_decision ~has_command_auth:true
             ~is_gcp:true ~credential_file:(Some "/tmp/creds.json")
             ~has_base_manager:true
         with
         | T.Manager_external_bearer_with_env
             [ ("GOOGLE_APPLICATION_CREDENTIALS", "/tmp/creds.json") ] ->
             true
         | _ -> false));
  check "login root supply gateway shared state and delegation"
    (let module T = P.Codex_provider_login_root_supply_semantics in
     T.gateway_check_sessions [ true; false ]
     = Error T.gateway_sign_in_changed_message
     && T.gateway_prepare_retry T.Gateway_export = `Recovered
     && (T.gateway_resolve_headers_plan T.Gateway_oauth
           ~deliveries_per_sign_in:[ 2; 1 ])
          .T.gateway_header_count
        = 3
     && T.shared_state_lookup [ ("a", false); ("b", true) ] ~key:"b"
        = T.Shared_reuse 1
     && T.shared_state_lookup [ ("a", false) ] ~key:"a" = T.Shared_create
     && T.provider_uses_first_party_auth_path ~requires_openai_auth:true
          ~has_env_key:false ~has_experimental_bearer:false
          ~has_command_auth:false ~has_aws:false
     && T.create_model_provider_kind ~is_amazon_bedrock:true ~is_gcp:true
        = T.Provider_amazon_bedrock
     && T.http_redirect_policy ~has_account_routing_header:true
          ~stored:T.Redirect_default
        = T.Redirect_reject
     && T.resolve_request_auth_revision ~runtime_generation:(Some 9L)
          ~state_generation:(Some 3L)
        = Some 9L
     && P.Codex_provider_surface_login.supports_saved_accounts ()
        = J.bool false
     && P.Codex_provider_surface_login.check_sessions ()
        = J.str "ok"
     && T.codex_provider_login_root_supply_semantics_registry_count = 42);


  check "backend local root path style and urls"
    (let module T = P.Codex_provider_backend_local_root_semantics in
     T.path_style_from_base_url "https://chatgpt.com/backend-api"
     = T.Chatgpt_api
     && T.path_style_from_base_url "https://example.test" = T.Codex_api
     && (T.backend_client_new "https://chatgpt.com///").T.client_base_url
        = "https://chatgpt.com/backend-api"
     && (T.backend_client_new "https://example.test/").T.client_base_url
        = "https://example.test"
     && T.token_usage_profile_url (T.backend_client_new "https://example.test")
        = "https://example.test/api/codex/profiles/me"
     && T.token_usage_profile_url
          (T.backend_client_new "https://chatgpt.com/backend-api")
        = "https://chatgpt.com/backend-api/wham/profiles/me"
     && T.config_bundle_url
          (T.backend_client_for_config_endpoint "https://cfg.test//")
        = "https://cfg.test//codex/config/bundle"
     && T.gateway_organization_messages_url (Some "https://gw.test///")
        = Ok "https://gw.test/v1/organization-messages"
     && T.gateway_organization_messages_url None
        = Error "A management gateway must be configured"
     && T.analytics_url (T.backend_client_new "https://example.test")
          T.Report_credits ~start_date:"2026-01-01" ~end_date:"2026-01-02"
        = "https://example.test/api/codex/usage/credit-usage-events"
     && T.analytics_query_pairs T.Report_messages ~start_date:"a"
          ~end_date:"b"
        = [ ("start_date", "a"); ("end_date", "b"); ("group_by", "day");
            ("workspace_user", "true") ]);
  check "backend local root errors and exec ladders"
    (let module T = P.Codex_provider_backend_local_root_semantics in
     T.request_error_display
       (T.Request_unexpected_status
          { error_method = "GET"; error_url = "https://x.test";
            error_status = 404; error_content_type = "text/plain";
            error_body = "nope"; error_identity_error_code = None })
     = "GET https://x.test failed: 404 Not Found; content-type=text/plain; \
        body=nope"
     && T.bootstrap_decision ~allows_system_proxy_fallback:true
          ~first:T.Bootstrap_elapsed
        = T.Bootstrap_retry_respect_system_proxy
     && T.bootstrap_decision ~allows_system_proxy_fallback:true
          ~first:T.Bootstrap_unexpected_status
        = T.Bootstrap_return_first
     && T.bootstrap_decision ~allows_system_proxy_fallback:false
          ~first:T.Bootstrap_elapsed
        = T.Bootstrap_return_first
     && T.delete_request_decision ~destination_ok:true ~headers_ok:true
          ~send_outcome:`Sent ~status:204
        = Ok ()
     && T.delete_request_decision ~destination_ok:true ~headers_ok:true
          ~send_outcome:`Timeout ~status:204
        = Error T.Delete_timeout
     && T.transcribe_extension "audio/mpeg" = Ok "mp3"
     && T.transcribe_extension "audio/flac"
        = Error "unsupported audio format"
     && T.voice_settings_query None = [ ("voice_mode", "wingman") ]
     && T.share_feedback_gate ~redirect_reject:true
          ~is_openai_api_url:true ~path:"/backend-api/codex"
          ~has_query:false ~has_fragment:false
     && not
          (T.share_feedback_gate ~redirect_reject:true
             ~is_openai_api_url:true ~path:"/backend-api/codex"
             ~has_query:true ~has_fragment:false));
  check "backend local root rate limit mapping"
    (let module T = P.Codex_provider_backend_local_root_semantics in
     T.map_plan_type "education" = "edu"
     && T.map_plan_type "k12" = "unknown"
     && T.map_plan_type "ent26" = "ent26"
     && T.map_rate_limit_reached_type "unknown" = None
     && T.window_minutes_from_seconds 0 = None
     && T.window_minutes_from_seconds 61 = Some 2L
     && T.window_minutes_from_seconds 300 = Some 5L
     && (match
           T.map_individual_limit ~unit:(Some "eur") ~limit:"1" ~used:"0"
             ~remaining_percent:100 ~reset_at:1
         with
         | None -> true
         | Some _ -> false)
     && (match
           T.map_individual_limit ~unit:None ~limit:"1" ~used:"0"
             ~remaining_percent:100 ~reset_at:1
         with
         | Some limit -> limit.T.limit_unit = T.Spend_credit
         | None -> false)
     && T.visible_total_usd_micros ~estimated:(Some 10L) ~native:(Some 5L)
        = Some 15L
     && T.visible_total_usd_micros ~estimated:None ~native:(Some 5L) = None
     && T.visible_total_usd_micros ~estimated:(Some (-1L)) ~native:(Some 5L)
        = None
     && T.plan_history_decision (`Status 404) = `Absent
     && T.plan_limit_dimension "future_dim" = "unknown");
  check "backend local root usage validation and credits"
    (let module T = P.Codex_provider_backend_local_root_semantics in
     T.task_usage_batch_valid [ ("a", [ "b" ]); ("c", []) ]
     && not (T.task_usage_batch_valid [ ("a", [ "a" ]) ])
     && not (T.task_usage_batch_valid [ ("  ", []) ])
     && not (T.task_usage_batch_valid [])
     && T.thread_usage_batch_valid [ "a"; "b" ]
     && not (T.thread_usage_batch_valid [ "a"; "a" ])
     && T.task_credits_valid "12.3400"
     && T.task_credits_valid "-1e3"
     && not (T.task_credits_valid "1.2.3")
     && not (T.task_credits_valid "")
     && T.task_credits_compare "1.0" "1" = 0
     && T.task_credits_compare "2" "10" < 0
     && T.task_credits_compare "-2" "-10" > 0
     && T.task_credits_compare "0.001" "0" > 0
     && T.task_credits_compare "1e3" "999" > 0
     && T.accounts_inventory_complete ~form:T.Accounts_list
          ~account_ordering:[]
     && T.accounts_inventory_complete
          ~form:
            (T.Accounts_map
               [ ("default", Some "a"); ("a", Some "a"); ("b", Some "b") ])
          ~account_ordering:[ "a"; "b" ]
     && not
          (T.accounts_inventory_complete
             ~form:(T.Accounts_map [ ("a", Some "a") ])
             ~account_ordering:[ "a"; "a" ])
     && T.is_government_workspace ~is_fedramp_compliant:false
          ~workspace_backend_origin:(Some "https://gov.chatgpt.com"));
  check "backend local root chatgpt and local providers"
    (let module T = P.Codex_provider_backend_local_root_semantics in
     T.chatgpt_request_gate ~is_post:false ~uses_codex_backend:true
       ~has_account_id:false
     = Error "ChatGPT account ID not available, please re-run `codex login`"
     && T.chatgpt_request_gate ~is_post:true ~uses_codex_backend:true
          ~has_account_id:false
        = Error "ChatGPT account ID not available, please re-run codex login"
     && T.chatgpt_request_url ~chatgpt_base_url:"https://chatgpt.com///"
          ~path:"///wham/x"
        = "https://chatgpt.com/wham/x"
     && T.ollama_base_url_to_host_root "http://localhost:11434/v1/"
        = "http://localhost:11434"
     && T.ollama_is_openai_compatible_base_url "http://localhost:11434/v1/"
     && T.ollama_probe_url ~uses_openai_compat:true
          ~host_root:"http://localhost:11434/"
        = "http://localhost:11434/v1/models"
     && T.ollama_parse_version " v0.14.1 " = Some (0, 14, 1)
     && T.ollama_supports_responses (0, 0, 0)
     && not (T.ollama_supports_responses (0, 13, 3))
     && T.ollama_ensure_oss_decision ~model:None
          ~fetch_outcome:(`Models [ "gpt-oss:20b" ])
        = T.Oss_present
     && T.lmstudio_check_server_decision ~send_outcome:`Sent ~status:404
        = Error
            ("Server returned error: 404 Not Found "
            ^ T.lmstudio_connection_error)
     && T.lmstudio_find_lms_decision ~in_path:false ~home:"/home/x"
          ~is_windows:false ~fallback_exists:true
        = Ok "/home/x/.lmstudio/bin/lms"
     && T.lmstudio_ensure_oss_decision ~model:None ~connect_ok:false
          ~fetch_outcome:(`Models [])
        = T.Lmstudio_oss_connect_error);
  check "backend local root pull stream and delegation"
    (let module T = P.Codex_provider_backend_local_root_semantics in
     let buffer = T.line_buffer_new () in
     T.line_buffer_extend buffer "{\"status\":\"ver";
     T.line_buffer_take_line buffer = None
     && buffer.T.scanned_len = 14
     && (T.line_buffer_extend buffer "ifying\"}\n{\"status\":\"success\"}\n";
         T.line_buffer_take_line buffer
         = Some "{\"status\":\"verifying\"}\n")
     && T.pull_events_from_value ~status:(Some "success") ~digest:None
          ~total:None ~completed:None
        = [ T.Pull_status "success"; T.Pull_success ]
     && T.pull_events_from_value ~status:None ~digest:(Some "sha256:abc")
          ~total:(Some 100L) ~completed:None
        = [ T.Pull_chunk_progress
              { progress_digest = "sha256:abc";
                progress_total = Some 100L; progress_completed = None } ]
     && (let state, rendered =
           T.cli_status_render T.cli_reporter_new "pulling manifest"
         in
         rendered = None && state = T.cli_reporter_new)
     && T.ollama_pull_outcome (`Error "boom") = Error "Pull failed: boom"
     && P.Codex_provider_surface_backend.from_base_url
          ~base_url:(J.str "https://chatgpt.com/backend-api") ()
        = J.obj
            [ ("path_style", J.str "ChatGptApi"); ("prefix", J.str "wham") ]
     && P.Codex_provider_surface_backend.get_gateway_organization_messages ()
        = J.obj
            [ ("error", J.str "A management gateway must be configured") ]
     && T.codex_provider_backend_local_root_semantics_registry_count = 34);


  check "http root tls cookies routing and header ids"
    (let module T = P.Codex_provider_http_root_tls_execution_semantics in
     T.is_allowed_chatgpt_host "foo.chatgpt.com"
     && not (T.is_allowed_chatgpt_host "evilchatgpt.com")
     && not (T.is_allowed_chatgpt_host "foo.chat.openai.com")
     && (match T.chatgpt_cookie_url "wss://chatgpt.com/backend-api" with
         | Some url -> T.url_to_string url = "https://chatgpt.com/backend-api"
         | None -> false)
     && T.chatgpt_cookie_url "ws://chatgpt.com/backend-api" = None
     && T.is_allowed_cloudflare_cookie_name "cf_chl_rc_i"
     && not (T.is_allowed_cloudflare_cookie_name "chatgpt_session")
     && (let store = T.cloudflare_store_new () in
         let url =
           match T.parse_url "https://chatgpt.com/backend-api" with
           | Some url -> url
           | None -> assert false
         in
         T.cloudflare_set_cookies ~now:0. store url
           [ "__cflb=west; Path=/; Secure"; "session=secret; Path=/" ];
         T.cloudflare_cookies ~now:0. store url = Some "__cflb=west"
         && T.cloudflare_cookies ~now:0. store
              { url with T.url_scheme = "http" }
            = None)
     && (let headers =
           [ ("set-cookie", T.header_value "__oailb=pin; Path=/api; Secure");
             ("set-cookie", T.header_value "__cflb=edge; Path=/api; Secure") ]
         in
         match
           T.routing_affinity_from_response ~now:0.
             "https://chatgpt.com/api" headers
         with
         | None -> false
         | Some affinity ->
             (match
                T.merge_cookie_header ~now:0. affinity
                  "https://chatgpt.com/api"
                  (Some (T.header_value "__oailb=old; theme=dark"))
              with
              | Some merged ->
                  merged.T.header_sensitive
                  && T.contains_sub merged.T.header_text "theme=dark"
                  && not (T.contains_sub merged.T.header_text "__oailb=old")
              | None -> false)
             && T.routing_affinity_cookie_header ~now:0. affinity
                  "https://chatgpt.com/other"
                = None)
     && (let headers =
           [ ("x-request-id", T.header_value "");
             ("x-oai-request-id", T.header_value "oai-1");
             ("cf-ray", T.header_value ~sensitive:true "ray-1") ]
         in
         T.preferred_request_id headers = Some "oai-1"
         && T.request_id_summary_display headers = "x-oai-request-id: oai-1"
         && T.copy_request_id_headers headers
            = [ ("x-request-id", T.header_value "");
                ("x-oai-request-id", T.header_value "oai-1");
                ("cf-ray", T.header_value ~sensitive:true "ray-1") ]));
  check "http root tls network policy lifecycle"
    (let module T = P.Codex_provider_http_root_tls_execution_semantics in
     let controller = T.network_policy_controller_new () in
     let policy = T.controller_policy controller in
     let url =
       match T.parse_url "https://api.example.com/v1" with
       | Some url -> url
       | None -> assert false
     in
     T.network_policy_acquire policy url = Error T.Denied_unavailable
     && not (T.controller_publish controller 9L T.Destination_unrestricted)
     && T.controller_publish controller 0L
          (T.Destination_restricted [ "api.example.com" ])
     && (match T.network_policy_acquire policy url with
         | Error _ -> false
         | Ok permit ->
             T.permit_check permit = Ok ()
             && T.controller_publish controller 0L
                  (T.Destination_restricted [ "other.example.com" ])
             && T.permit_check permit = Error T.Denied_revoked)
     && T.acquire_for_unsupported_sdk policy
        = Error T.Denied_unsupported_transport
     && (let narrowed =
           T.restrict_to_endpoints T.network_policy_unmanaged
             [ "https://a.example.com/"; "https://b.example.com/" ]
         in
         let narrowed =
           T.restrict_to_endpoints narrowed [ "https://b.example.com/" ]
         in
         narrowed.T.policy_endpoints = Some [ "https://b.example.com/" ])
     && T.network_policy_denied_display T.Denied_revoked
        = "application network permission was revoked");
  check "http root tls client request and builder"
    (let module T = P.Codex_provider_http_root_tls_execution_semantics in
     let client =
       T.transport_client_new "reqwest" T.Logging_enabled
         [ ("x-default", T.header_value "d"); ("x-keep", T.header_value "k") ]
     in
     T.apply_default_headers
       [ ("x-keep", T.header_value "mine") ]
       client.T.transport_default_headers
     = [ ("x-keep", T.header_value "mine");
         ("x-default", T.header_value "d") ]
     && T.log_response
          { client with T.transport_logging = T.Logging_disabled }
          ~method_:"GET" ~url:"https://x.test" ~status:200 ~headers:[]
          ~version:"HTTP/1.1"
        = None
     && (let body =
           T.with_private_json
             (T.encoded_json_body_encode (J.obj [ ("a", J.int 1) ]))
             "{\"a\":1,\"secret\":2}"
         in
         T.trace_bytes body = "{\"a\":1}"
         && T.contains_sub (T.encoded_json_body_debug body) "byte_len"
         && T.trace_bytes (T.omit_from_logs body) = "<redacted>")
     && (let request =
           T.with_compression
             (T.with_json
                (T.http_request_new "POST" "https://example.com")
                (Some (J.obj [ ("model", J.str "test") ])))
             T.Compression_zstd
         in
         match T.into_prepared ~trace_enabled:true request with
         | Error _ -> false
         | Ok prepared ->
             prepared.T.request_compression = T.Compression_none
             && T.headers_contains prepared.T.request_headers
                  "content-encoding"
             && T.headers_contains prepared.T.request_headers "content-type")
     && T.prepare_wire_body
          (T.with_compression
             { (T.http_request_new "POST" "https://example.com") with
               T.request_body = Some (T.Body_raw "raw") }
             T.Compression_zstd)
        = Error "request compression cannot be used with raw bodies"
     && (let builder =
           T.builder_direct client "GET" "https://example.com"
         in
         (match (T.same_origin_redirects_only builder).T.builder_draft with
          | Error message ->
              message
              = "same-origin redirects require sensitive header protection"
          | Ok _ -> false)
         && (match (T.bearer_auth builder "tok").T.builder_draft with
             | Ok draft ->
                 (match T.headers_get (T.draft_built_headers draft)
                          "authorization" with
                  | Some value ->
                      value.T.header_text = "Bearer tok"
                      && value.T.header_sensitive
                  | None -> false)
             | Error _ -> false)));
  check "http root tls transport redirect and retry"
    (let module T = P.Codex_provider_http_root_tls_execution_semantics in
     T.retry_after_from_header ~now_wall:0. ~received_at:100. " 30 "
     = Some 130.
     && T.retry_after_from_header ~now_wall:0. ~received_at:0.
          "Thu, 01 Jan 1970 00:01:00 GMT"
        = Some 60.
     && T.retry_after_from_header ~now_wall:120. ~received_at:5.
          "Thu, 01 Jan 1970 00:01:00 GMT"
        = Some 5.
     && T.redirect_url ~response_url:"https://a.example.com/x/y"
          [ ("location", T.header_value "../z?q=1") ]
        = Some "https://a.example.com/z?q=1"
     && (match
           T.redirect_request ~status:303 ~method_:"POST"
             ~headers:
               [ ("content-type", T.header_value "application/json");
                 ("x-keep", T.header_value "1") ]
             ~version:"HTTP/1.1" ~timeout_ms:None ~replay:None
             ~next_url:"https://a.example.com/next"
         with
         | Some draft ->
             draft.T.draft_method = "GET"
             && draft.T.draft_body = None
             && not
                  (T.headers_contains (T.draft_built_headers draft)
                     "content-type")
         | None -> false)
     && T.remove_sensitive_headers
          [ ("authorization", T.header_value "Bearer x");
            ("x-secret", T.header_value ~sensitive:true "s");
            ("x-open", T.header_value "o") ]
          ~previous:"https://a.example.com/" ~next:"https://b.example.com/"
          ~protect:true
        = [ ("x-open", T.header_value "o") ]
     && (match
           T.insert_referer [] ~previous:"https://a.example.com/p?q=1"
             ~next:"https://b.example.com/"
         with
         | [ ("referer", value) ] -> value.T.header_text = "https://a.example.com/"
         | _ -> false)
     && T.bounded_response_bytes ~max_bytes:3 ~content_length:(Some 4) []
        = Error (T.Transport_too_large 3)
     && T.bounded_response_bytes ~max_bytes:5 ~content_length:None
          [ Ok "ab"; Ok "cde" ]
        = Ok "abcde"
     && (match
           T.transport_execute_decision ~status:401 ~url:"https://x.test"
             ~headers:[] ~retry_after:(Some 9.) ~limit:(Some 10)
             (Error (T.Transport_network "boom"))
         with
         | Error
             (T.Transport_http
                { http_status; http_body; http_retry_after; _ }) ->
             http_status = 401 && http_body = None
             && http_retry_after = Some 9.
         | _ -> false)
     && T.transport_error_display (T.Transport_too_large 7)
        = "response body exceeds the 7 byte limit");
  check "aws keyring root supply semantics"
    (let module T = P.Codex_provider_aws_keyring_websocket_root_semantics in
     let module H = P.Codex_provider_http_root_tls_execution_semantics in
     T.aws_auth_error_display T.Aws_empty_service
     = "AWS service name must not be empty"
     && T.aws_is_retryable (T.Aws_credentials ("x", Some "provider_error"))
     && not (T.aws_is_retryable T.Aws_missing_region)
     && T.discover_aws_profiles ~selected:"work"
          [ ("default", `Region (Some "us-east-1"));
            ("work", `Region None); ("gone", `Missing) ]
        = [ { T.profile_name = "work"; T.profile_region = None };
            { T.profile_name = "default";
              T.profile_region = Some "us-east-1" } ]
     && (let keys =
           { T.keys_access_key_id = "AKIDEXAMPLE";
             T.keys_secret_access_key =
               "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY";
             T.keys_session_token = None }
         in
         let request =
           { T.sign_method = "GET";
             T.sign_url = "https://example.amazonaws.com/?b=2&a=1";
             T.sign_headers = []; T.sign_body = "" }
         in
         match
           ( T.sign_request ~credentials:keys ~region:"us-east-1"
               ~service:"service" ~amz_date:"20150830T123600Z"
               ~date_stamp:"20150830" request,
             T.sign_request ~credentials:keys ~region:"us-east-1"
               ~service:"service" ~amz_date:"20150830T123600Z"
               ~date_stamp:"20150830" request )
         with
         | Ok signed, Ok again ->
             signed = again
             && (match H.headers_get signed.T.signed_headers "authorization" with
                 | Some value ->
                     H.starts_with
                       "AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20150830/us-east-1/service/aws4_request, SignedHeaders=host;x-amz-content-sha256;x-amz-date, Signature="
                       value.H.header_text
                 | None -> false)
         | _ -> false)
     && T.keyring_error_display (T.Keyring_ambiguous 3)
        = "Entry is matched by 3 credentials"
     && T.credential_store_error_source (T.Keyring_bad_encoding "x") = None
     && T.keyring_failure_reason ~platform:"macos"
          (T.Keyring_platform_failure ("x", Some (-128)))
        = Some "user_canceled"
     && T.keyring_io_kind ~platform:"windows" ~chain:[]
          (T.Keyring_platform_failure ("x", Some 1460))
        = "TimedOut"
     && (let store = T.mock_keyring_new () in
         T.mock_load store "acct" = Ok None
         && T.mock_save store "acct" "secret" = Ok ()
         && T.mock_saved_value store "acct" = Some "secret"
         && T.mock_delete store "acct" = Ok true
         && T.mock_delete store "acct" = Ok false)
     && T.secret_service_read_plan ~has_display:true ~is_ss_credential:true
          ~target:(Some "default") ~unlocked_count:0 ~locked_count:0
        = `Entry_get_password);
  check "websocket tls root supply and delegation"
    (let module T = P.Codex_provider_aws_keyring_websocket_root_semantics in
     let module H = P.Codex_provider_http_root_tls_execution_semantics in
     (match
        T.new_with_tls_mode ~factory_id:"f" ~explicit_config:(Error "ca")
          T.Ws_tls_explicit_codex
      with
      | Error "ca" -> true
      | _ -> false)
     && (match
           T.new_with_tls_mode ~factory_id:"f" ~explicit_config:(Error "ca")
             T.Ws_tls_tungstenite_default
         with
         | Ok connector -> connector.T.ws_tls_config = None
         | Error _ -> false)
     && T.is_loopback_destination "ws://localhost:8080/ws"
     && T.is_loopback_destination "ws://127.0.0.1/ws"
     && not (T.is_loopback_destination "wss://example.com/ws")
     && T.websocket_port "wss://example.com/ws" = Ok 443
     && T.host_port "::1" 443 = "[::1]:443"
     && T.proxy_endpoint_parse "https://proxy.example.com"
        = Ok ("http://proxy.example.com:443/", true)
     && (match
           T.happy_eyeballs_order
             [ ("10.0.0.1", 443); ("10.0.0.2", 443); ("::1", 443);
               ("10.0.0.3", 443) ]
         with
         | Ok ordered ->
             List.map fst ordered
             = [ "10.0.0.1"; "::1"; "10.0.0.2"; "10.0.0.3" ]
         | Error _ -> false)
     && T.validate_assertion "  token  " = Ok "token"
     && T.validate_assertion "   " = Error T.Invalid_assertion
     && P.Codex_provider_surface_http.has_default_headers
          ~headers:(J.arr []) ()
        = J.obj [ ("has_default_headers", J.bool true) ]
     && P.Codex_provider_census_transport.is_retryable ()
        = J.obj [ ("retryable", J.bool true) ]
     && P.Codex_provider_surface_http.chatgpt_cookie_header
          ~uri:(J.str "ws://chatgpt.com/api") ()
        = J.obj [ ("cookie", J.Null); ("url_allowed", J.bool false) ]
     && T.codex_provider_http_root_tls_execution_registry_count = 42
     && H.max_redirects = 10);

  check "auth manager root policy and accessors"
    (let module T = P.Codex_provider_auth_manager_root_semantics in
     let policy =
       { T.policy_allowed_login_methods = Some [ T.Forced_chatgpt ];
         T.policy_allowed_chatgpt_workspaces = Some [ "ws-1"; "ws-2" ] }
     in
     T.effective_chatgpt_workspaces policy (Some [ "ws-2"; "ws-3" ])
     = Some [ "ws-2" ]
     && T.allowed_login_methods policy None (Some [ "ws-9" ]) = []
     && T.allowed_login_methods T.managed_auth_policy_default None None
        = [ T.Forced_api; T.Forced_chatgpt ]
     && T.account_plan_type
          { T.auth_default with T.auth_variant = T.Variant_headers }
        = None
     && T.is_chatgpt_auth
          { T.auth_default with
            T.auth_variant = T.Variant_personal_access_token }
     && (match T.run_task_id None with
         | Error e ->
             J.get_string "message" e
             = Some
                 "AgentIdentityAuth should only be constructed with a \
                  task_id"
         | Ok _ -> false)
     && T.codex_provider_auth_manager_root_registry_count = 55);
  check "auth manager root constructors and ladders"
    (let module T = P.Codex_provider_auth_manager_root_semantics in
     let mgr =
       T.from_auth_for_testing_with_agent_identity_authapi_base_url
         T.auth_default "https://example.com///"
     in
     mgr.T.mgr_codex_home = "non-existent"
     && mgr.T.mgr_agent_identity_authapi_base_url
        = Some "https://example.com"
     && (let mgr2, changed =
           T.set_forced_chatgpt_workspace_id T.manager_default
             (Some [ "ws-1" ])
         in
         changed && mgr2.T.mgr_auth_change_generation = 1L
         && snd (T.set_forced_chatgpt_workspace_id mgr2 (Some [ "ws-1" ]))
            = false)
     && (match
           T.restrict_auth_modes
             { T.manager_default with
               T.mgr_allowed_auth_modes = Some [ "chatgpt"; "apikey" ] }
             [ "apikey"; "headers" ]
         with
         | Ok mgr3 -> mgr3.T.mgr_allowed_auth_modes = Some [ "apikey" ]
         | Error _ -> false)
     && (match
           T.set_external_auth
             { T.manager_default with
               T.mgr_workload_identity_selected = true }
             ~install_result:(Ok ())
         with
         | Error (T.Refresh_permanent ("other", _)) -> true
         | _ -> false)
     && T.failed_reason (T.Refresh_transient "x") = None);
  check "auth manager root enforce and workspace login"
    (let module T = P.Codex_provider_auth_manager_root_semantics in
     let config =
       { T.manager_default with
         T.mgr_forced_login_method = Some T.Forced_api }
     in
     (match
        T.enforce_login_restrictions config
          ~loaded_auth:(Ok (Some T.auth_default))
      with
      | T.Enforce_logout message ->
          message
          = "API key login is required, but ChatGPT is currently being \
             used. Logging out."
      | _ -> false)
     && T.enforce_login_restrictions T.manager_default
          ~loaded_auth:(Ok None)
        = T.Enforce_ok
     && (match
           T.workspace_login T.manager_default ~session_id:"s"
             ~workspace_id:"ws" ~connection:None
         with
         | Error e ->
             J.get_string "message" e
             = Some "Workspace sign-in requires a managed login"
         | Ok _ -> false)
     && (match
           T.load_auth_with_cached_auth T.manager_default
             ~cached_auth_present:true
             ~loaded:
               (Error
                  (J.obj
                     [ ("source_type", J.str "WorkspaceDenied");
                       ("message", J.str "denied") ]))
         with
         | Ok None -> true
         | _ -> false));
  check "auth storage root grant and commit ladders"
    (let module T =
       P.Codex_provider_auth_storage_provider_root_semantics
     in
     let grant =
       J.obj
         [ ("auth_mode", J.str "chatgpt");
           ("tokens",
            J.obj
              [ ("refresh_token", J.str "r1");
                ("access_token", J.str "a1") ]) ]
     in
     let grants, appended = T.collect_logout_grant [] grant in
     appended
     && snd (T.collect_logout_grant grants grant) = false
     && T.get_auth_file "/home/x" = "/home/x/auth.json"
     && (match T.can_add ~other_sessions_empty:false with
         | Error e ->
             J.get_string "message" e
             = Some "Log out of one of your two accounts to add another"
         | Ok () -> false)
     && T.login_mut_index ~active_id:(Some "a")
          ~other_ids:[ Some "b" ] ~id:"b"
        = Ok 1
     && (match
           T.rotate_grant_decision ~write_lock:(Ok ())
             ~commit_lock:(Ok ()) ~loaded:(Ok (Some ()))
             ~active_matches:false ~other_matches:[ false; true ]
             ~rotate_result:(Ok ()) ~save_result:(Ok ())
         with
         | T.Rotate_other 1 -> true
         | _ -> false)
     && T.codex_provider_auth_storage_provider_root_registry_count = 39);
  check "auth storage root error file and oauth arms"
    (let module T =
       P.Codex_provider_auth_storage_provider_root_semantics
     in
     T.save_failure
       (J.obj [ ("source_type", J.str "InvalidCredentialJson") ])
       "write"
     = ("deserialize", Some "invalid_json")
     && T.save_failure (J.obj [ ("kind", J.str "storage_full") ]) "write"
        = ("write", Some "disk_full")
     && (match
           T.check_replaceable_decision ~metadata:(Ok ()) ~readonly:false
             ~nlink:2 ~is_file:true ~open_result:(Ok ())
         with
         | Error e -> J.get_string "kind" e = Some "unsupported"
         | Ok () -> false)
     && T.resolve_auth_file_steps "/a/auth.json"
          [ `Symlink "b/auth.json"; `Not_symlink ]
        = Ok "/a/b/auth.json"
     && (let changed, replaced, credential =
           T.publish_status_decision ~previous_status:(Some T.Started)
             ~previous_credential:None ~status:T.Started
             ~credential:(Some (J.obj []))
         in
         (not changed) && not replaced && credential = None)
     && (match
           T.into_stored_decision ~access_token_present:true
             ~access_token_trimmed_empty:false
             ~token_type:(Some "Basic") ~expires_in:None
             ~now_timestamp:0L ~previous_authorization_id:None
             ~previous_refresh_present:false ~refresh_present:false
             ~generated_state:"g"
         with
         | Error e ->
             J.get_string "message" e
             = Some
                 "provider OAuth token response returned an unsupported \
                  token type"
         | Ok _ -> false));
  check "provider root bedrock gateway and delegation"
    (let module T =
       P.Codex_provider_auth_storage_provider_root_semantics
     in
     (match
        T.resolve_auth_method_decision
          ~source:T.Source_command_bearer_token ~endpoint:"mantle"
          ~managed_variant:None ~credential_export_present:false
          ~env_token_present:false ~env_region:None
          ~sdk_load_result:(Ok J.Null)
      with
      | Error e ->
          J.get_string "message" e
          = Some
              "Amazon Bedrock command authentication must be resolved \
               by the model provider"
      | Ok _ -> false)
     && (let catalog =
           J.obj
             [ ("models",
                J.arr
                  [ J.obj
                      [ ("slug", J.str "openai.gpt-5.6-terra");
                        ("display_name", J.str "Terra");
                        ("priority", J.int 3);
                        ("tool_mode", J.str "code") ];
                    J.obj
                      [ ("slug", J.str "openai.gpt-5.5");
                        ("display_name", J.str "Other");
                        ("priority", J.int 1) ] ]) ]
         in
         let gov = T.static_gov_model_catalog catalog in
         let runtime = T.static_runtime_model_catalog catalog in
         (match J.get "models" gov with
          | Some (J.Arr [ model ]) ->
              J.get "tool_mode" model = Some J.Null
          | _ -> false)
         && (match J.get "models" runtime with
             | Some (J.Arr models) -> List.length models = 2
             | _ -> false))
     && T.begin_refresh_decision ~generation_before:1L
          ~generation_after:2L
        = None
     && T.requires_gateway_origin T.gateway_config_default
     && not (T.rejects_redirects T.gateway_config_default)
     && T.websocket_connect_timeout_ms None = 15000L
     && P.Codex_provider_census_login.get_auth_file
          ~codex_home:(J.str "/home/x") ()
        = J.obj [ ("path", J.str "/home/x/auth.json") ]
     && P.Codex_provider_census_login.allowed_login_methods ()
        = J.obj
            [ ("allowed_login_methods",
               J.arr [ J.str "api"; J.str "chatgpt" ]) ]);

  check "analytics client destination and constructors"
    (let module T = P.Codex_provider_analytics_client_root_semantics in
     T.destination_url_for_auth
       (fst
          (T.destination_from_base_url T.Base_default []
             ~debug_assertions:false ~capture_file:None
             ~capture_initialize_error:None))
       ~is_api_key_auth:true ~is_fedramp_account:true
     = Some "https://gov.chatgpt.com/backend-api/codex/analytics-events/events"
     && (let dest, _ =
           T.destination_from_base_url
             (T.Base_configured "https://example.com/")
             [ ("OpenAI-Organization", "org-1");
               ("authorization", "Bearer x");
               ("openai-project", "proj-1") ]
             ~debug_assertions:false ~capture_file:None
             ~capture_initialize_error:None
         in
         match dest with
         | T.Destination_http { api_key_headers; _ } ->
             api_key_headers
             = [ ("openai-organization", "org-1");
                 ("openai-project", "proj-1") ]
         | T.Destination_capture_file _ -> false)
     && not
          (T.runtime_auth_kept
             (T.Base_configured "https://example.com") true)
     && T.runtime_auth_kept
          (T.Base_configured "https://api.openai.com") true
     && T.codex_provider_analytics_client_root_registry_count = 67);
  check "analytics client dedupe measurements and queue drop"
    (let module T = P.Codex_provider_analytics_client_root_semantics in
     let tracking =
       J.obj [ ("turn_id", J.str "turn-1") ]
     in
     let app = J.obj [ ("connector_id", J.str "conn-1") ] in
     let client, first =
       T.should_enqueue_app_used T.client_default ~tracking ~app
     in
     let _, second = T.should_enqueue_app_used client ~tracking ~app in
     let _, no_connector =
       T.should_enqueue_app_used client ~tracking ~app:(J.obj [])
     in
     first && not second && no_connector
     && T.valid_plugin_measurement_identifier "abc_123"
     && not (T.valid_plugin_measurement_identifier "Abc")
     && not (T.valid_plugin_measurement_identifier "1abc")
     && (let dropped =
           T.update_thread_product_sku_decision T.client_default
             ~thread_id:"thread-1" ~update:(J.str "sku")
             ~send_error:(Some "full")
         in
         J.get_string "reason" dropped = Some "queue_drop"
         && (match J.get "client" dropped with
             | Some client ->
                 J.get_int64 "product_generation" client = Some 1L
             | None -> false)));
  check "analytics events metadata guardian and delegation"
    (let module T = P.Codex_provider_analytics_client_root_semantics in
     T.canonicalize_git_remote_url "git@github.com:OpenAI/Codex.git"
     = Some "github.com/openai/codex"
     && T.canonicalize_git_remote_url "https://token@example.com/Owner/Repo/"
        = Some "example.com/Owner/Repo"
     && T.subagent_source_name (J.obj [ ("variant", J.str "ThreadSpawn") ])
        = "thread_spawn"
     && J.get_string "decision" T.guardian_result_without_session
        = Some "Denied"
     && T.tracked_tool_item_id
          (J.obj
             [ ("variant", J.str "CommandExecution");
               ("id", J.str "item-1") ])
        = Some "item-1"
     && T.tracked_tool_item_id
          (J.obj [ ("variant", J.str "AgentMessage"); ("id", J.str "m") ])
        = None
     && (let meta =
           T.codex_plugin_metadata
             (J.obj
                [ ( "plugin_id",
                    J.obj
                      [ ("plugin_name", J.str "plug");
                        ("marketplace_name", J.str "market") ] );
                  ("remote_plugin_id", J.Null);
                  ("capability_summary", J.Null) ])
         in
         J.get_string "plugin_id" meta = Some "plug@market"
         && J.get "has_skills" meta = Some J.Null)
     && (let delegated =
           P.Codex_provider_surface_telemetry.track_compaction
             ~event:(J.obj [ ("x", J.int 1) ]) ()
         in
         J.get_bool "enqueued" delegated = Some true));
  check "feedback daemon diagnostics and guardian retention"
    (let module T = P.Codex_provider_feedback_metrics_root_semantics in
     let diagnostics =
       T.collect_diagnostics_from_pairs
         [ ("HTTPS_PROXY", "https://proxy.example:443");
           ("http_proxy", "proxy.example:8080") ]
     in
     T.attachment_text_of_diagnostics diagnostics
     = Some
         "Connectivity diagnostics\n\n- Proxy environment variables are \
          set and may affect connectivity.\n  - http_proxy = \
          proxy.example:8080\n  - HTTPS_PROXY = \
          https://proxy.example:443"
     && T.attachment_text_of_diagnostics [] = None
     && (let state =
           List.fold_left T.review_records_push T.review_records_empty
             (List.init 9 (fun i ->
                  { T.record_id = string_of_int i;
                    thread_id = "thread-1";
                    record = "{}" }))
         in
         List.length state.records = 8 && state.discarded_records = 1)
     && (let result =
           T.daemon_log_attachments_of_states ~codex_home:"/home/x"
             ~states:
               [ ( "daemon-updater.stderr.log",
                   { T.symlink_is_file = true; is_file = true; len = 3;
                     buffer = "log"; error_kind = None } );
                 ( "app-server-updater.stderr.log",
                   { T.symlink_is_file = true; is_file = true; len = 5;
                     buffer = "other"; error_kind = None } ) ]
         in
         match J.get "attachments" result with
         | Some (J.Arr [ one ]) ->
             J.get_string "filename" one
             = Some "daemon-updater.stderr.log"
         | _ -> false));
  check "metrics admission consent and validation order"
    (let module T = P.Codex_provider_feedback_metrics_root_semantics in
     let statsig_client =
       { T.metrics_client_default with
         statsig_settings_present = true;
         disabled_metrics = T.statsig_disabled_metrics }
     in
     (let skipped =
        T.counter_with_analytics_consent_decision statsig_client
          ~name:"codex.tool.call" ~inc:1L ~tags:[] ~analytics_enabled:false
      in
      J.get_string "reason" skipped = Some "analytics_consent_disabled")
     && (let disabled =
           T.counter_decision statsig_client ~name:"codex.tool.call"
             ~description:None ~inc:1L ~tags:[]
         in
         J.get_string "reason" disabled = Some "statsig_disabled_metric")
     && (let negative =
           T.counter_decision T.metrics_client_default ~name:"codex.x"
             ~description:None ~inc:(-1L) ~tags:[ ("bad key", "v") ]
         in
         match J.get "error" negative with
         | Some e ->
             J.get_string "variant" e = Some "NegativeCounterIncrement"
         | None -> false)
     && (let recorded =
           T.gauge_decision
             { T.metrics_client_default with
               default_tags = [ ("env", "prod") ] }
             ~name:"codex.gauge" ~description:None ~value:3L
             ~tags:[ ("env", "dev") ]
         in
         match J.get "recorded" recorded with
         | Some r -> (
             match J.get "attributes" r with
             | Some attrs -> J.get_string "env" attrs = Some "dev"
             | None -> false)
         | None -> false));
  check "metrics construction snapshot and delegation"
    (let module T = P.Codex_provider_feedback_metrics_root_semantics in
     T.v2_histogram_name "codex.tool.call.duration_ms"
     = "codex.tool.call.v2.duration_ms"
     && T.v2_histogram_name "goal_duration_seconds"
        = "goal_v2_duration_seconds"
     && T.otlp_metrics_temporality "OtlpHttp" (Some "Cumulative")
        = "Cumulative"
     && T.otlp_metrics_temporality "Statsig" (Some "cumulative") = "Delta"
     && (let summary =
           T.from_snapshot_decision
             (J.obj
                [ ( "metrics",
                    J.arr
                      [ J.obj
                          [ ("name", J.str "codex.tool.call");
                            ("kind", J.str "sum_u64");
                            ( "data_points",
                              J.arr
                                [ J.obj [ ("value", J.int 2) ];
                                  J.obj [ ("value", J.int 3) ] ] ) ];
                        J.obj
                          [ ( "name",
                              J.str "codex.tool.call.duration_ms" );
                            ("kind", J.str "histogram_f64");
                            ( "data_points",
                              J.arr
                                [ J.obj [ ("sum", J.float 10.4) ] ] ) ]
                      ] ) ])
         in
         match J.get "tool_calls" summary with
         | Some totals ->
             J.get_int64 "count" totals = Some 5L
             && J.get_int64 "duration_ms" totals = Some 10L
         | None -> false)
     && T.codex_provider_feedback_metrics_root_registry_count = 26
     && (let delegated =
           P.Codex_provider_census_analytics.validate_tag_value
             ~value:(J.str "a:b/c+d") ()
         in
         J.get_bool "ok" delegated = Some true));


  check "cloud thread activation discovery fork ladders"
    (let module T = P.Codex_provider_cloud_thread_client_root_semantics in
     let err_variant j =
       match J.get "error" j with
       | Some e -> J.get_string "variant" e
       | None -> None
     in
     err_variant (T.activate_json ~thread_id:(J.str "  "))
     = Some "InvalidRequest"
     && J.get_bool "ok" (T.activate_json ~thread_id:(J.str "t1")) = Some true
     && err_variant
          (T.activate_json
             ~thread_id:
               (J.obj
                  [
                    ("thread_id", J.str "t1");
                    ( "mutate_error",
                      J.obj
                        [
                          ("variant", J.str "OutcomeUnknown");
                          ( "error",
                            J.obj
                              [
                                ("variant", J.str "Rpc");
                                ( "details",
                                  J.obj
                                    [
                                      ("errorType", J.str "thread_archived");
                                      ("threadId", J.str "t1");
                                    ] );
                              ] );
                        ] );
                  ]))
        = Some "ThreadArchived"
     && (let gone =
           T.discover_thread_json
             ~thread_id:
               (J.obj
                  [
                    ("thread_id", J.str "t1");
                    ( "read_error",
                      J.obj
                        [ ("variant", J.str "Rpc"); ("code", J.int 5) ] );
                  ])
         in
         J.get_bool "ok" gone = Some true
         && J.get "value" gone = Some J.Null)
     && err_variant
          (T.discover_thread_json
             ~thread_id:
               (J.obj
                  [
                    ("thread_id", J.str "t1");
                    ("metadata", J.obj [ ("archived", J.bool false) ]);
                  ]))
        = Some "InvalidResponse"
     && err_variant
          (T.fork_thread_json ~thread_id:(J.str "t1")
             ~last_turn_id:(J.str " "))
        = Some "InvalidRequest"
     && J.get_string "value"
          (T.fork_thread_json ~thread_id:(J.str "t1") ~last_turn_id:J.Null)
        = Some "t1-fork"
     && T.codex_provider_cloud_thread_client_root_registry_count = 24);
  check "cloud environments prewarm realtime transcript"
    (let module T = P.Codex_provider_cloud_thread_client_root_semantics in
     let entry id name scope_status =
       J.obj
         [
           ( "environment",
             J.obj [ ("id", J.str id); ("name", J.str name) ] );
           ("version_revision", J.int 2);
           ("latest_ready_version_id", J.str "v1");
           ("status", J.str scope_status);
         ]
     in
     let listed =
       T.list_saved_environments_with
         ~state:
           (J.obj
              [
                ( "user_pages",
                  J.arr
                    [
                      J.obj
                        [
                          ( "data",
                            J.arr
                              [
                                entry "e1" "Mine" "ready";
                                entry "asenvcfg_base" "Base" "ready";
                              ] );
                        ];
                    ] );
                ( "workspace_pages",
                  J.arr
                    [
                      J.obj
                        [
                          ( "data",
                            J.arr
                              [
                                entry "e1" "Shared dup" "ready";
                                entry "e2" "Team" "pending";
                              ] );
                        ];
                    ] );
              ])
     in
     (match J.get "value" listed with
     | Some (J.Arr [ first; second ]) ->
         J.get_string "id" first = Some "e1"
         && J.get_bool "workspace_shared" first = Some false
         && J.get_string "id" second = Some "e2"
         && J.get_bool "workspace_shared" second = Some true
     | _ -> false)
     && (match
           J.get "error"
             (T.read_environment_file_json ~environment_id:(J.str "..")
                ~root:(J.str "r") ~path:(J.str "p") ~max_bytes:(J.int 10))
         with
        | Some e ->
            J.get_string "variant" e = Some "FilePreviewUnavailable"
        | None -> false)
     && (let warm =
           T.prewarm_thread_json ~model:J.Null ~model_provider:J.Null
             ~environment:
               (J.obj
                  [ ("variant", J.str "Saved"); ("id", J.str "env-1") ])
         in
         J.get_bool "ok" warm = Some true
         && (match J.get "request" warm with
            | Some request ->
                J.get "deferred_environment" request = Some (J.bool true)
            | None -> false))
     && (match
           J.get "error"
             (T.attach_realtime_json
                ~refreshed:
                  (J.obj
                     [
                       ("account_id", J.str "other");
                       ( "client",
                         J.obj [ ("bound_account_id", J.str "mine") ] );
                     ]))
         with
        | Some e -> J.get_string "variant" e = Some "InvalidCredentials"
        | None -> false)
     && (let change =
           T.inventory_change_with
             ~event:
               (J.obj
                  [
                    ("variant", J.str "Notification");
                    ("tag", J.int 4);
                    ("params", J.obj [ ("thread_id", J.str "t9") ]);
                  ])
         in
         J.get_string "variant" change = Some "Archived"
         && J.get_string "thread_id" change = Some "t9"));
  check "cloud turn admission and feedback id validation"
    (let module T = P.Codex_provider_cloud_thread_client_root_semantics in
     let request mode input =
       J.obj
         [
           ("thread_id", J.str "t1");
           ("client_user_message_id", J.str "m1");
           ("mode", J.str mode);
           ("input", J.arr input);
         ]
     in
     let text =
       J.obj [ ("variant", J.str "Text"); ("text", J.str "hello") ]
     in
     J.get_bool "ok" (T.add_user_message_json ~request:(request "Steer" [ text ]))
     = Some true
     && (match
           J.get "error"
             (T.add_user_message_json
                ~request:
                  (J.obj
                     [
                       ("thread_id", J.str "t1");
                       ("client_user_message_id", J.str "m1");
                       ("mode", J.str "Queue");
                       ("model", J.str "gpt-5");
                       ("input", J.arr [ text ]);
                     ]))
         with
        | Some e -> J.get_string "variant" e = Some "InvalidRequest"
        | None -> false)
     && (match
           J.get "error"
             (T.add_user_message_json
                ~request:
                  (request "Steer"
                     [
                       J.obj
                         [
                           ("variant", J.str "Image");
                           ( "image",
                             J.obj
                               [
                                 ("variant", J.str "Url");
                                 ("value", J.str "https://x/y.png");
                               ] );
                         ];
                     ]))
         with
        | Some e -> J.get_string "variant" e = Some "InvalidRequest"
        | None -> false)
     && (match
           J.get "error"
             (T.upload_feedback_with_history_json ~thread_id:(J.str "t1")
                ~classification:(J.str "bug") ~reason:J.Null)
         with
        | None -> true
        | Some _ -> false)
     && (match
           J.get "error"
             (T.upload_feedback_with_history_json
                ~thread_id:
                  (J.obj
                     [
                       ("thread_id", J.str "t1");
                       ("sentry_event_id", J.str "not-hex");
                     ])
                ~classification:(J.str "bug") ~reason:J.Null)
         with
        | Some e -> J.get_string "variant" e = Some "OutcomeUnknown"
        | None -> false));
  check "cloud config discovery loader selection and sign-in"
    (let module T = P.Codex_provider_cloud_config_bundle_root_semantics in
     T.account_check_base_url_json
       ~layers:
         (J.obj
            [
              ( "requirements",
                J.obj
                  [
                    ( "chatgpt_base_url",
                      J.obj [ ("value", J.str "https://req.example/") ] );
                  ] );
            ])
       ~fedramp:(J.bool true)
     = J.str "https://req.example/"
     && T.account_check_base_url_json ~layers:(J.obj [])
          ~fedramp:(J.bool true)
        = J.str "https://gov.chatgpt.com/backend-api/"
     && (let loader =
           T.managed_config_bundle_loader_json ~auth_manager:J.Null
             ~chatgpt_base_url:J.Null ~codex_home:(J.str "/home/x")
             ~factory:J.Null
             ~requirements:
               (J.obj [ ("config_server", J.obj [ ("url", J.str "u") ]) ])
             ~previous:J.Null
         in
         J.get_string "source" loader = Some "config_server")
     && (match
           J.get "error"
             (T.sign_in_json ~manager:(J.obj []) ~attempt:J.Null
                ~method_:(J.obj [ ("variant", J.str "DeviceCode") ]))
         with
        | Some e ->
            J.get_string "message" e
            = Some
                "Device sign-in requires \
                 config_server.oauth.device_authorization_url"
        | None -> false)
     && (match
           J.get "error"
             (T.anonymous_config_server_bundle_loader_json
                ~config:
                  (J.obj [ ("oauth", J.obj [ ("client_id", J.str "c") ]) ])
                ~codex_home:(J.str "/home/x") ~routes:J.Null)
         with
        | Some e ->
            J.get_string "message" e
            = Some
                "Git cannot verify Codex workspace policy using a \
                 protected login"
        | None -> false)
     && T.codex_provider_cloud_config_bundle_root_registry_count = 31);
  check "cloud config cache hmac metrics startup refresh"
    (let module T = P.Codex_provider_cloud_config_bundle_root_semantics in
     let signature =
       T.sign_cache_payload_json ~payload_bytes:(J.str "payload")
     in
     T.verify_cache_signature_json ~payload_bytes:(J.str "payload")
       ~signature
     = J.bool true
     && T.verify_cache_signature_json ~payload_bytes:(J.str "tampered")
          ~signature
        = J.bool false
     && T.verify_cache_signature_json ~payload_bytes:(J.str "payload")
          ~signature:(J.str "!!!not-base64!!!")
        = J.bool false
     && (let metric =
           T.emit_fetch_final_metric_json ~trigger:(J.str "startup")
             ~outcome:(J.str "success") ~reason:(J.str "ok")
             ~attempt_count:(J.int 2) ~status_code:J.Null
             ~bundle:
               (J.obj
                  [
                    ( "config_toml",
                      J.obj
                        [ ("enterprise_managed", J.arr [ J.obj [] ]) ] );
                    ( "requirements_toml",
                      J.obj [ ("enterprise_managed", J.arr []) ] );
                  ])
         in
         J.get_string "metric" metric
         = Some "codex.cloud_config_bundle.fetch_final"
         && (match J.get "tags" metric with
            | Some tags ->
                J.get_string "bundle_shape" tags
                = Some "enterprise_config"
                && J.get_string "status_code" tags = Some "none"
            | None -> false))
     && (let timed_out =
           T.load_startup_bundle_with_timeout_with
             ~state:(J.obj [ ("timeout", J.bool true) ])
         in
         match J.get "error" timed_out with
         | Some e ->
             J.get_string "code" e = Some "Timeout"
             && J.get_string "message" e
                = Some
                    "timed out waiting for cloud config bundle after 20s"
         | None -> false)
     && (let trace =
           T.refresh_cache_in_background_with
             ~state:
               (J.obj
                  [
                    ( "rounds",
                      J.arr
                        [
                          J.obj
                            [
                              ("latest_error_code", J.str "Timeout");
                              ("refresh", J.str "timeout");
                            ];
                          J.obj [ ("refresh", J.str "stop") ];
                        ] );
                  ])
         in
         match J.get "rounds" trace with
         | Some (J.Arr [ first; second ]) ->
             J.get_int "sleep_secs" first = Some 5
             && J.get_int "sleep_secs" second = Some 900
         | _ -> false));
  check "connector voice runtime install semantics and delegation"
    (let module T = P.Codex_provider_connector_voice_runtime_root_semantics in
     let source =
       T.from_connector_ids_json ~plugin_id:(J.str "p1")
         ~plugin_display_name:(J.str "Plugin One")
         ~connector_ids:
           (J.arr [ J.str " c1 "; J.str ""; J.str " c1 "; J.str "c2" ])
     in
     (match J.get "connector_ids" source with
     | Some (J.Arr ids) -> List.length ids = 2
     | _ -> false)
     && (let snapshot =
           T.from_plugin_capability_summaries_json
             ~summaries:
               (J.arr
                  [
                    J.obj
                      [
                        ("config_name", J.str "p1");
                        ("display_name", J.str "Zeta");
                        ("app_connector_ids", J.arr [ J.str "c1" ]);
                      ];
                    J.obj
                      [
                        ("config_name", J.str "p2");
                        ("display_name", J.str "Alpha");
                        ("app_connector_ids", J.arr [ J.str "c1" ]);
                      ];
                  ])
         in
         match J.get "plugin_display_names_by_connector_id" snapshot with
         | Some by_id -> (
             match J.get "c1" by_id with
             | Some (J.Arr [ J.Str "Alpha"; J.Str "Zeta" ]) -> true
             | _ -> false)
         | None -> false)
     && (match
           J.get "error"
             (T.begin_audio_controls_json
                ~controls:
                  (J.obj
                     [
                       ("microphone_muted", J.bool true);
                       ("send_error", J.bool true);
                     ]))
         with
        | Some e ->
            J.get_string "message" e
            = Some "voice helper input unavailable"
        | None -> false)
     && (match
           J.get "error"
             (T.apply_answer_sdp_with_bootstrap_json ~answer:(J.str "")
                ~bootstrap:J.Null)
         with
        | Some e -> J.get_string "variant" e = Some "Failed"
        | None -> false)
     && T.matches_executable_stamp_json ~path:(J.obj []) = J.Null
     && T.codex_provider_connector_voice_runtime_root_registry_count = 33
     && (let delegated =
           P.Codex_provider_surface_cloud.discover_thread
             ~thread_id:(J.str "t1") ()
         in
         J.get_bool "ok" delegated = Some true)
     && (let delegated =
           P.Codex_provider_census_cloud.verify_cache_signature
             ~payload_bytes:(J.str "payload")
             ~signature:
               (P.Codex_provider_cloud_config_bundle_root_semantics
                .sign_cache_payload_json ~payload_bytes:(J.str "payload"))
             ()
         in
         delegated = J.bool true));

  check "otel auth storage and session builders semantics"
    (let module T = P.Codex_provider_otel_session_metrics_root_semantics in
     let attempt =
       T.record_load_attempt_json ~store:(J.str "direct_keyring")
         ~result:
           (J.obj
              [ ("ok", J.bool false);
                ( "self",
                  J.obj
                    [ ("secure_error", J.str "none");
                      ("selected_store", J.str "direct_keyring") ] ) ])
     in
     J.get_string "secure_outcome" attempt = Some "error"
     && J.get_string "secure_error" attempt = Some "other"
     && J.get_string "outcome" attempt = Some "error"
     && (let secure =
           P.Codex_provider_surface_otel.record_secure_error
             ~error:(J.obj [ ("kind", J.str "WouldBlock") ]) ()
         in
         J.get_string "secure_error" secure = Some "locked")
     && (let sku = T.with_product_sku_json ~product_sku:(J.str "unknown-sku") in
         match J.get "metadata" sku with
         | Some metadata -> J.get_string "product_sku" metadata = Some "other"
         | None -> false)
     && (let named =
           T.with_metrics_service_name_json ~service_name:(J.str "bad value!")
         in
         match J.get "metadata" named with
         | Some metadata -> J.get_string "service_name" metadata = Some "bad_value"
         | None -> false)
     && (let attached =
           T.with_metrics_without_metadata_tags_json ~metrics:(J.obj [])
         in
         J.get_bool "metrics_use_metadata_tags" attached = Some false)
     && T.codex_provider_otel_session_metrics_root_registry_count = 46);
  check "otel global buffered catalog process semantics"
    (let module T = P.Codex_provider_otel_session_metrics_root_semantics in
     let buffered =
       T.record_global_operation_json ~count_name:(J.str "codex.op")
         ~duration_name:(J.str "codex.op.duration") ~duration:(J.int 5)
         ~tags:
           (J.obj
              [ ("buffered_state", J.obj [ ("variant", J.str "Startup") ]) ])
     in
     J.get_string "disposition" buffered = Some "buffered"
     && (let invalid =
           T.record_global_duration_json ~duration_name:(J.str "1bad")
             ~duration:(J.int 5) ~tags:(J.arr [])
         in
         match J.get "error" invalid with
         | Some e -> J.get_string "variant" e = Some "InvalidMetricName"
         | None -> false)
     && (let timer =
           T.start_global_timer_json
             ~name:(J.obj [ ("name", J.str "x"); ("global", J.Null) ])
             ~tags:(J.arr [])
         in
         match J.get "error" timer with
         | Some e -> J.get_string "variant" e = Some "ExporterDisabled"
         | None -> false)
     && (let scoped =
           T.scope_with_endpoint_json
             ~endpoint:
               (J.obj
                  [ ("endpoint", J.str "https://models.example");
                    ("purpose", J.str "thread_start") ])
             ~future:(J.str "done")
         in
         J.get_string "dispatch_target" scoped = Some "configured"
         && J.get_string "value" scoped = Some "done")
     && (let started =
           T.record_process_start_once_json
             ~metrics:(J.obj [ ("already_recorded", J.bool true) ])
             ~originator:(J.str "mystery")
         in
         J.get_bool "value" started = Some false)
     && (let summary =
           T.responses_api_summary_with
             ~state:
               (J.obj
                  [ ("responses_api_overhead_ms", J.int 7);
                    ( "tool_calls",
                      J.obj [ ("count", J.int 3); ("duration_ms", J.int 9) ] ) ])
         in
         J.get_int "responses_api_overhead_ms" summary = Some 7
         && (match J.get "tool_calls" summary with
            | Some totals -> J.get_int "count" totals = Some 0
            | None -> false))
     && (let suppressed =
           T.with_resource_attributes_json
             ~attributes:
               (J.obj
                  [ ( "self",
                      J.obj
                        [ ("exporter", J.str "statsig");
                          ( "resource_attributes",
                            J.obj [ ("a", J.str "b") ] ) ] ) ])
         in
         match J.get "resource_attributes" suppressed with
         | Some attrs -> J.get_string "a" attrs = Some "b"
         | None -> false));
  check "otel provider subagent tool-result semantics"
    (let module T = P.Codex_provider_otel_session_metrics_root_semantics in
     let rejected =
       T.try_new_http_traces_json
         ~settings:
           (J.obj
              [ ("exporter", J.str "otlp_http");
                ("trace_exporter", J.str "none");
                ("metrics_exporter", J.str "none") ])
     in
     (match J.get "error" rejected with
     | Some e ->
         J.get_string "message" e
         = Some "configured exporter is not supported by this provider"
     | None -> false)
     && (let metrics =
           T.try_new_http_metrics_json
             ~settings:
               (J.obj
                  [ ("exporter", J.str "none");
                    ("trace_exporter", J.str "none");
                    ("metrics_exporter", J.str "statsig");
                    ("environment", J.str "prod");
                    ("service_name", J.str "codex");
                    ("service_version", J.str "1") ])
         in
         match J.get "value" metrics with
         | Some value -> (
             match J.get "metrics" value with
             | Some config ->
                 J.get_string "resolved_exporter" config = Some "otlp_http"
                 && J.get_bool "statsig_api_key_header_present" config
                    = Some true
             | None -> false)
         | None -> false)
     && T.log_export_filter_json ~meta:(J.str "codex_otel.log_only")
        = J.bool true
     && T.log_export_filter_json ~meta:(J.str "codex_otel.trace_safe")
        = J.bool false
     && (let lifecycle =
           T.record_multi_agent_turn_lifecycle_json ~turn_id:(J.str "t1")
             ~turn_kind:(J.str "regular")
             ~status:
               (J.obj
                  [ ("variant", J.str "Failed");
                    ("error", J.str "ContextWindowExceeded");
                    ( "self",
                      J.obj
                        [ ("metrics", J.obj []);
                          ( "metadata",
                            J.obj
                              [ ("conversation_id", J.str "c1");
                                ("product_sku", J.str "codex");
                                ("originator", J.str "codex_cli_rs") ] ) ] ) ])
         in
         match J.get "counter" lifecycle with
         | Some counter -> (
             match J.get "tags" counter with
             | Some (J.Arr tags) ->
                 List.mem
                   (J.arr [ J.str "error_kind"; J.str "context_window_exceeded" ])
                   tags
             | _ -> false)
         | None -> false)
     && (let logged =
           T.log_tool_result_with_tags_json
             ~tool_name:(J.obj [ ("name", J.str "exec_command") ])
             ~call_id:(J.str "call1") ~arguments:(J.str "{}")
             ~extra_tags:(J.arr []) ~extra_trace_fields:(J.arr [])
             ~f:
               (J.obj
                  [ ( "result",
                      J.obj [ ("ok", J.bool true); ("value", J.int 1) ] );
                    ("duration_ms", J.int 42);
                    ( "self",
                      J.obj
                        [ ( "metadata",
                            J.obj [ ("product_sku", J.str "codex") ] ) ] ) ])
             ~log_output:
               (J.obj [ ("output", J.str "done"); ("success", J.bool true) ])
         in
         match J.get "exec_counters" logged with
         | Some (J.Arr [ first; _ ]) -> J.get_int "inc" first = Some 42
         | _ -> false)
     && (let tls =
           T.build_grpc_tls_config_json
             ~endpoint:(J.str "https://example.com:4317")
             ~tls_config:(J.obj [])
             ~tls:(J.obj [ ("client_certificate", J.str "/tmp/cert.pem") ])
         in
         match J.get "error" tls with
         | Some e ->
             J.get_string "message" e
             = Some
                 "client_certificate and client_private_key must both be \
                  provided for mTLS"
         | None -> false));
  check "api endpoint and realtime call semantics"
    (let module T = P.Codex_provider_api_endpoint_realtime_root_semantics in
     let models =
       T.list_models_raw_json
         ~request_url:
           (J.obj
              [ ("request_url", J.str "https://x/models");
                ( "response",
                  J.obj
                    [ ("body", J.str "[]");
                      ("headers", J.arr [ J.arr [ J.str "etag"; J.str "abc" ] ]) ]
                ) ])
         ~extra_headers:(J.arr []) ~response_body_limit_bytes:J.Null
     in
     (match J.get "value" models with
     | Some (J.Arr [ J.Str "[]"; J.Str "abc" ]) -> true
     | _ -> false)
     && (let call =
           T.create_with_session_and_headers_json ~sdp:(J.str "offer")
             ~session_config:
               (J.obj
                  [ ("event_parser", J.str "v1");
                    ("instructions", J.str "hi");
                    ("session_id", J.str "sess_1");
                    ( "provider",
                      J.obj [ ("base_url", J.str "https://api.openai.com/v1") ] )
                  ])
             ~extra_headers:(J.arr [])
         in
         match J.get "value" call with
         | Some value -> (
             match J.get "request" value with
             | Some request ->
                 let url =
                   Option.value (J.get_string "url" request) ~default:""
                 in
                 let body =
                   Option.value (J.get_string "body" request) ~default:""
                 in
                 String.length url > 0
                 && (let rec contains i =
                       i + 18 <= String.length url
                       && (String.sub url i 18 = "intent=quicksilver"
                          || contains (i + 1))
                     in
                     contains 0)
                 && (let rec contains i =
                       i + 8 <= String.length body
                       && (String.sub body i 8 = "sess_1\"" || contains (i + 1))
                     in
                     not (contains 0))
             | None -> false)
         | None -> false)
     && (let rejected =
           T.create_with_session_json ~sdp:(J.str "offer")
             ~session_config:
               (J.obj
                  [ ("event_parser", J.str "realtime_v2");
                    ("instructions", J.str "hi") ])
         in
         match J.get "error" rejected with
         | Some e ->
             J.get_string "message" e
             = Some "AVAS realtime calls require realtime v1 or v3"
         | None -> false)
     && (let summarized =
           T.summarize_input_json
             ~input:(J.obj [ ("encode_error", J.str "boom") ])
             ~extra_headers:(J.arr [])
         in
         match J.get "error" summarized with
         | Some e ->
             J.get_string "message" e
             = Some "failed to encode memory summarize input: boom"
         | None -> false)
     && T.codex_provider_api_endpoint_realtime_root_registry_count = 42);
  check "api realtime writer events transcript semantics"
    (let module T = P.Codex_provider_api_endpoint_realtime_root_semantics in
     let audio =
       T.send_audio_frame_json
         ~frame:
           (J.obj
              [ ("data", J.str "AAA=");
                ("event_parser", J.str "frameless_bidi") ])
     in
     (match J.get "frames" audio with
     | Some (J.Arr [ J.Str frame ]) ->
         String.length frame > 0
         && (let needle = "input_audio.append" in
             let rec contains i =
               i + String.length needle <= String.length frame
               && (String.sub frame i (String.length needle) = needle
                  || contains (i + 1))
             in
             contains 0)
     | _ -> false)
     && (let handoff =
           T.send_conversation_handoff_append_json
             ~handoff_id:
               (J.obj
                  [ ("handoff_id", J.str "h1");
                    ("event_parser", J.str "realtime_v2") ])
             ~output_text:(J.str "done")
         in
         match J.get "error" handoff with
         | Some e ->
             J.get_string "message" e
             = Some "realtime v2 does not send conversation handoff output"
         | None -> false)
     && (let chunked =
           T.send_conversation_item_create_json
             ~text:
               (J.obj
                  [ ("text", J.str (String.make 501 'x'));
                    ("event_parser", J.str "frameless_bidi") ])
             ~role:(J.str "user")
         in
         match J.get "frames" chunked with
         | Some (J.Arr frames) -> List.length frames = 2
         | _ -> false)
     && (let next =
           T.next_event_with
             ~state:
               (J.obj
                  [ ("event_parser", J.str "v1");
                    ( "messages",
                      J.arr
                        [ J.obj [ ("kind", J.str "ping") ];
                          J.obj
                            [ ("kind", J.str "text");
                              ( "text",
                                J.str
                                  "{\"type\":\"session.updated\",\"session\":{\"id\":\"sess_1\"}}" )
                            ] ] ) ])
         in
         match J.get "value" next with
         | Some value -> J.get_string "variant" value = Some "SessionUpdated"
         | None -> false)
     && (let completed =
           T.take_completed_transcript_json
             ~event:
               (J.obj
                  [ ("variant", J.str "OutputTranscriptDone");
                    ("event_parser", J.str "frameless_bidi");
                    ( "transcript_state",
                      J.obj
                        [ ( "entries",
                            J.arr
                              [ J.obj
                                  [ ("role", J.str "user");
                                    ("text", J.str "hello") ];
                                J.obj
                                  [ ("role", J.str "assistant");
                                    ("text", J.str "hi") ] ] );
                          ("new_input_entry", J.bool true) ] ) ])
             ~threshold:(J.int 1)
         in
         match J.get "entries" completed with
         | Some (J.Arr entries) -> List.length entries = 2
         | _ -> false)
     && (let sideband =
           T.from_sideband_json
             ~transport:
               (J.obj
                  [ ( "commands",
                      J.arr
                        [ J.obj
                            [ ("kind", J.str "send_binary") ] ] ) ])
             ~event_parser:(J.str "v1")
         in
         match J.get "write_trace" sideband with
         | Some (J.Arr [ first ]) ->
             J.get_string "error" first = Some "sideband requires JSON text"
         | _ -> false));
  check "api responses probe usage error telemetry semantics"
    (let module T = P.Codex_provider_api_endpoint_realtime_root_semantics in
     let streamed =
       T.stream_request_with_observer_json
         ~request:
           (J.str
              "{\"input\":[{\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"f\",\"arguments\":\"{}\"}]}}]}")
         ~options:
           (J.obj
              [ ("session_id", J.str "s1");
                ("thread_id", J.str "t1");
                ("session_source", J.obj [ ("sub_agent", J.str "review") ]);
                ( "tool_results",
                  J.arr
                    [ J.obj
                        [ ("item", J.int 0);
                          ("call", J.int 0);
                          ("body", J.obj [ ("x", J.int 1) ]) ] ] ) ])
         ~on_encoded:J.Null
     in
     (match J.get "value" streamed with
     | Some value ->
         let final_body =
           Option.value (J.get_string "final_body" value) ~default:""
         in
         let needle = "\"tool_result\":{\"x\":1}" in
         let rec contains i =
           i + String.length needle <= String.length final_body
           && (String.sub final_body i (String.length needle) = needle
              || contains (i + 1))
         in
         contains 0
     | None -> false)
     && (let probe =
           T.probe_handshake_json
             ~http_client_factory:
               (J.obj
                  [ ( "provider",
                      J.obj
                        [ ("base_url", J.str "https://api.openai.com/v1");
                          ("headers", J.arr []) ] );
                    ( "connect",
                      J.obj
                        [ ("status", J.int 101);
                          ( "headers",
                            J.arr
                              [ J.arr [ J.str "x-request-id"; J.str "req1" ];
                                J.arr [ J.str "x-reasoning-included"; J.str "1" ];
                                J.arr [ J.str "openai-model"; J.str "gpt-x" ] ]
                          );
                          ( "immediate_close",
                            J.obj
                              [ ("kind", J.str "close");
                                ( "frame",
                                  J.obj
                                    [ ("code", J.int 1000);
                                      ("reason", J.str "bye") ] ) ] ) ] ) ])
             ~extra_headers:(J.arr []) ~default_headers:(J.arr [])
             ~immediate_close_timeout:(J.int 100)
         in
         match J.get "value" probe with
         | Some value ->
             J.get_bool "reasoning_included" value = Some true
             && J.get_bool "server_model_present" value = Some true
             && (match J.get "immediate_close" value with
                | Some close -> J.get_string "code" close = Some "1000"
                | None -> false)
         | None -> false)
     && (let usage =
           T.get_current_user_usage_json
             ~transport:
               (J.obj
                  [ ( "response",
                      J.obj
                        [ ( "body",
                            J.str
                              "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.00\",\"unit\":\"usd\"},\"effective_usage_limit\":{\"amount\":\"8.00\",\"unit\":\"usd\"}}]}" )
                        ] ) ])
             ~provider:(J.obj []) ~auth:J.Null
             ~request_url:(J.str "https://x/usage/me")
         in
         match J.get "value" usage with
         | Some value ->
             J.get_int "used_percent" value = Some 12
             && J.get_int "resets_at" value = Some 200
         | None -> false)
     && (let parsed =
           T.parse_http_provider_error_json
             ~body:
               (J.obj
                  [ ( "error",
                      J.obj
                        [ ("code", J.str "cyber_policy");
                          ("message", J.str "blocked");
                          ( "codex_cyber_fallback",
                            J.str "daybreak_blue_v1" ) ] );
                    ("response_id", J.str "resp_1") ])
             ~status:(J.int 400)
         in
         J.get_string "variant" parsed = Some "CyberPolicy"
         && (match J.get "context" parsed with
            | Some context ->
                J.get_string "fallback" context = Some "daybreak_blue_v1"
                && J.get_string "response_id" context = Some "resp_1"
            | None -> false))
     && (let retried =
           T.run_with_request_telemetry_json
             ~policy:
               (J.obj
                  [ ("max_attempts", J.int 1);
                    ("base_delay_ms", J.int 10);
                    ("retry_429", J.bool true);
                    ( "attempts",
                      J.arr
                        [ J.obj
                            [ ( "error",
                                J.obj
                                  [ ("kind", J.str "Http");
                                    ("status", J.int 429) ] ) ];
                          J.obj [ ("status", J.int 200) ] ] ) ])
             ~telemetry:(J.obj []) ~make_request:J.Null
         in
         J.get_int "attempts_used" retried = Some 2)
     && (let sse =
           P.Codex_provider_surface_api.sse_stream
             ~stream:
               (J.arr
                  [ J.obj [ ("kind", J.str "data"); ("data", J.str "hello") ];
                    J.obj [ ("kind", J.str "close") ] ])
             ~idle_timeout:(J.int 1000) ~tx:(J.obj []) ()
         in
         J.get_string "disposition" sse = Some "closed"));

  check "login workspace switch and rollback semantics"
    (let module T = P.Codex_provider_login_workspace_oauth_root_semantics in
     let snapshot =
       J.obj
         [ ( "tokens",
             J.obj
               [ ("access_token", J.str "old-access");
                 ("refresh_token", J.str "refresh");
                 ("login_owner_id", J.str "session-1");
                 ("account_id", J.str "ws-old");
                 ( "id_token",
                   J.obj
                     [ ("chatgpt_user_id", J.str "user-1");
                       ("email", J.str "u@example.com") ] ) ] );
           ("last_refresh", J.str "2026-12-24T00:00:00Z") ]
     in
     let state =
       J.obj
         [ ("self", J.obj [ ("snapshot", snapshot) ]);
           ("value", J.str "session-1") ]
     in
     let switched =
       T.switch_workspace_json ~session_id:state
         ~workspace_id:(J.str "ws-new")
     in
     J.get_bool "ok" switched = Some true
     && (match J.get "selected" switched with
         | Some selected -> (
             match J.get "tokens" selected with
             | Some tokens ->
                 J.get_string "account_id" tokens = Some "ws-new"
                 && J.get_bool "access_token_present" tokens = Some true
                 && J.get "access_token" tokens = None
             | None -> false)
         | None -> false)
     && (match J.get "accounts" switched with
         | Some (J.Arr [ account ]) ->
             J.get_string "id" account = Some "session-1"
             && J.get_string "workspace_id" account = Some "ws-new"
         | _ -> false)
     && (let same =
           T.switch_workspace_json ~session_id:state
             ~workspace_id:(J.str "ws-old")
         in
         J.get_bool "exchanged" same = Some false)
     && (let denied =
           T.switch_workspace_json ~session_id:state
             ~workspace_id:(J.str "  ")
         in
         match J.get "error" denied with
         | Some e ->
             J.get_string "kind" e = Some "InvalidInput"
             && J.get_string "message" e
                = Some "accountId must not be empty"
         | None -> false)
     && (let rolled =
           T.rollback_workspace_switch_json
             ~switched:
               (J.obj
                  [ ( "selected",
                      J.obj
                        [ ( "tokens",
                            J.obj
                              [ ("account_id", J.str "ws-new");
                                ( "id_token",
                                  J.obj
                                    [ ("chatgpt_user_id", J.str "user-1") ]
                                ) ] ) ] );
                    ( "previous",
                      J.obj
                        [ ( "tokens",
                            J.obj [ ("account_id", J.str "ws-old") ] ) ] ) ])
         in
         J.get_bool "ok" rolled = Some true
         && J.get_string "restored_workspace" rolled = Some "ws-old")
     && T.codex_provider_login_workspace_oauth_root_registry_count = 35);
  check "device oauth session replace and persist semantics"
    (let module T = P.Codex_provider_login_workspace_oauth_root_semantics in
     let device =
       T.authorize_device_json ~factory:(J.obj [])
         ~options:
           (J.obj
              [ ("device_url", J.str "https://auth.example/device");
                ("token_url", J.str "https://auth.example/token");
                ("client_id", J.str "client");
                ("scopes", J.arr [ J.str "openid" ]);
                ("resource", J.str "https://api.example");
                ( "authorization",
                  J.obj
                    [ ("user_code", J.str "ABCD-1234");
                      ( "verification_uri",
                        J.str "https://auth.example/activate" ) ] );
                ("poll", J.obj [ ("server_error", J.str "expired_token") ]) ])
         ~present:(J.obj [])
     in
     (match J.get "error" device with
      | Some e -> (
          J.get_string "kind" e = Some "TimedOut"
          &&
          match J.get "device_error" e with
          | Some d -> J.get_string "variant" d = Some "Expired"
          | None -> false)
      | None -> false)
     && (let redacted =
           T.redact_error_url_json
             ~err:
               (J.obj
                  [ ( "url",
                      J.str
                        "https://user:pass@auth.example/cb?code=secret&next=/home#frag" )
                  ])
         in
         J.get_string "url" redacted
         = Some "https://auth.example/cb?code=%3Credacted%3E&next=%2Fhome")
     && (let replaced =
           T.replace_login_json
             ~validate:
               (J.obj
                  [ ( "previous",
                      J.obj [ ("authorization_id", J.str "auth-1") ] );
                    ( "current",
                      J.obj [ ("authorization_id", J.str "auth-1") ] );
                    ("result", J.str "done") ])
         in
         J.get_bool "ok" replaced = Some true
         && J.get_string "published_status" replaced = Some "Succeeded")
     && (let changed =
           T.replace_login_json
             ~validate:
               (J.obj
                  [ ( "previous",
                      J.obj [ ("authorization_id", J.str "auth-1") ] );
                    ( "current",
                      J.obj [ ("authorization_id", J.str "auth-2") ] ) ])
         in
         match J.get "error" changed with
         | Some e ->
             J.get_string "message" e
             = Some "Saved OAuth grant changed during sign-in"
         | None -> false));
  check "bedrock catalog runtime auth and models manager semantics"
    (let module T = P.Codex_provider_login_workspace_oauth_root_semantics in
     let catalog = T.static_model_catalog_json () in
     (match J.get "models" catalog with
      | Some (J.Arr models) ->
          List.length models = 12
          && J.get_string "slug" (List.hd models)
             = Some "openai.gpt-6.3-astra"
          && J.get_bool "use_responses_lite" (List.hd models) = Some false
          && (let last = List.nth models 11 in
              J.get_string "slug" last = Some "openai.gpt-5.5"
              && J.get_int "context_window" last = Some 272000)
          && (let astra = List.nth models 5 in
              match J.get "service_tiers" astra with
              | Some (J.Arr [ tier ]) ->
                  J.get_string "id" tier = Some "ultrafast"
              | _ -> false)
      | _ -> false)
     && (let selected =
           T.select_runtime_auth_json ~manager:(J.obj [])
             ~headers:
               (J.obj
                  [ ("headers", J.obj [ ("openai-organization", J.str "org-1") ]) ])
         in
         J.get_bool "ok" selected = Some true
         &&
         match J.get "selection" selected with
         | Some s -> J.get_string "organization_id" s = Some "org-1"
         | None -> false)
     && (let invalid =
           T.select_runtime_auth_for_source_json ~manager:(J.obj [])
             ~source_generation:(J.int 7)
             ~headers:
               (J.obj
                  [ ("headers", J.obj [ ("openai-project", J.int 3) ]) ])
         in
         match J.get "error" invalid with
         | Some e ->
             J.get_string "variant" e = Some "InvalidResourceSelection"
             && J.get_string "field" e = Some "openai-project"
         | None -> false)
     && (let manager =
           T.new_with_cache_json ~cache:(J.obj [])
             ~endpoint_client:
               (J.obj [ ("identity", J.str "endpoint-1") ])
             ~auth_manager:J.Null
         in
         match J.get "remote_models" manager with
         | Some remote -> (
             match J.get "entry" remote with
             | Some entry ->
                 J.get_string "identity" entry = Some "endpoint-1"
                 && (match J.get "models" entry with
                     | Some (J.Arr models) -> List.length models > 0
                     | _ -> false)
             | None -> false)
         | None -> false)
     && (let originator =
           T.from_originator_json ~originator:(J.str "orbit_cca_mobile")
         in
         J.get_string "variant" originator = Some "OrbitMobile")
     && T.from_originator_json ~originator:(J.str "unknown") = J.Null);
  check "secrets spiffe agent identity and stdin semantics"
    (let module T =
       P.Codex_provider_backend_identity_realtime_protocol_root_semantics
     in
     let manager =
       T.new_with_keyring_store_and_namespace_json
         ~codex_home:(J.str "/tmp/codex-home") ~backend_kind:(J.str "local")
         ~keyring_store:(J.obj []) ~namespace:(J.str "GatewayOAuth")
     in
     (match J.get "backend" manager with
      | Some backend ->
          J.get_string "namespace_file" backend = Some "gateway_oauth.age"
          && (match J.get_string "keyring_account" backend with
              | Some account ->
                  String.length account > 8
                  && String.sub account (String.length account - 14) 14
                     = "|gateway-oauth"
              | None -> false)
      | None -> false)
     && (let env =
           T.from_chatgpt_base_url_json
             ~chatgpt_base_url:(J.str "https://chatgpt-staging.com/backend-api")
         in
         match J.get "value" env with
         | Some v -> J.get_string "variant" v = Some "Staging"
         | None -> false)
     && (let jwks =
           T.fetch_agent_identity_jwks_json ~client:(J.obj [])
             ~agent_identity_jwt_base_url:
               (J.obj
                  [ ("value", J.str "https://chatgpt.com/backend-api");
                    ( "response",
                      J.obj
                        [ ("status", J.int 503);
                          ("body", J.str "{}") ] ) ])
         in
         J.get_string "error" jwks
         = Some "agent identity JWKS endpoint returned an error")
     && T.codex_provider_backend_identity_realtime_protocol_root_registry_count
        = 37);
  check "backend builders thread usage and frameless session semantics"
    (let module T =
       P.Codex_provider_backend_identity_realtime_protocol_root_semantics
     in
     let client =
       T.with_user_agent_json
         ~ua:
           (J.obj
              [ ("value", J.str "codex/1.0");
                ( "self",
                  J.obj [ ("base_url", J.str "https://chatgpt.com") ] ) ])
     in
     J.get_string "user_agent" client = Some "codex/1.0"
     && (let bad =
           T.with_user_agent_json ~ua:(J.str "bad\x01agent")
         in
         J.get "user_agent" bad = Some J.Null)
     && (let usage =
           T.get_thread_usage_json
             ~thread_id:
               (J.obj
                  [ ("value", J.str "thread-2");
                    ( "threads",
                      J.arr
                        [ J.obj [ ("thread_id", J.str "thread-1") ];
                          J.obj
                            [ ("thread_id", J.str "thread-2");
                              ("tokens", J.int 42) ] ] ) ])
         in
         match J.get "value" usage with
         | Some row -> J.get_int "tokens" row = Some 42
         | None -> false)
     && (let missing =
           T.get_thread_usage_json ~thread_id:(J.str "thread-9")
         in
         J.get_string "error" missing
         = Some "thread usage response omitted requested thread")
     && (let telemetry =
           T.codex_api_auth_header_telemetry_json
             ~auth:
               (J.obj
                  [ ( "headers",
                      J.arr
                        [ J.arr [ J.str "Authorization"; J.str "Bearer x" ] ]
                    ) ])
         in
         match J.get "value" telemetry with
         | Some v ->
             J.get_bool "attached" v = Some true
             && J.get_string "name" v = Some "authorization"
         | None -> false)
     && (let message =
           T.delegation_context_append_message_json
             ~delegation_item_id:(J.str "item-1") ~text:(J.str "hello")
             ~channel:(J.str "commentary")
         in
         J.get_string "type" message = Some "delegation.context.append"
         && J.get_string "channel" message = Some "commentary")
     && (let session =
           T.session_json_json ~model:(J.str "gpt-realtime")
             ~instructions:(J.str "be brief")
             ~initial_items:
               (J.arr
                  [ J.obj
                      [ ("role", J.str "assistant");
                        ("text", J.str "hi") ] ])
             ~delegation_ack_filler:(J.bool true)
         in
         J.get_string "model" session = Some "gpt-realtime"
         &&
         match J.get "initial_items" session with
         | Some (J.Arr [ item ]) -> (
             match J.get "content" item with
             | Some (J.Arr [ content ]) ->
                 J.get_string "type" content = Some "output_text"
             | _ -> false)
         | _ -> false)
     && (let update =
           T.session_update_session_json ~instructions:(J.str "go")
         in
         J.get_string "type" update = Some "quicksilver"
         && J.get "id" update = None));
  check "realtime parsers engine timing cyber and github oidc semantics"
    (let module T =
       P.Codex_provider_backend_identity_realtime_protocol_root_semantics
     in
     let v1 =
       T.parse_realtime_event_v1_json
         ~payload:
           (J.str
              "{\"type\":\"conversation.output_audio.delta\",\"delta\":\"AA==\",\"sample_rate\":24000,\"channels\":\"bad\",\"num_channels\":1}")
     in
     v1 = J.Null
     && (let v2 =
           T.parse_realtime_event_v2_json
             ~payload:
               (J.str
                  "{\"type\":\"response.output_audio.delta\",\"delta\":\"AA==\"}")
         in
         J.get_string "variant" v2 = Some "AudioOut"
         && J.get_int "sample_rate" v2 = Some 24000
         && J.get_int "num_channels" v2 = Some 1)
     && (let frameless =
           T.parse_frameless_bidi_event_json
             ~payload:
               (J.str
                  "{\"type\":\"turn.done\",\"turn\":{\"role\":\"assistant\",\"transcript\":\"done\"}}")
         in
         J.get_string "variant" frameless = Some "OutputTranscriptDone"
         && J.get_string "text" frameless = Some "done")
     && (let payload =
           T.parse_realtime_payload_json ~payload:(J.str "not json")
             ~parser_name:(J.str "realtime v2")
         in
         J.get_string "debug" payload
         = Some "failed to parse realtime v2 event")
     && (let tracker =
           J.obj
             [ ( "tracker",
                 J.obj
                   [ ("response_count", J.int 1);
                     ("completed_count", J.int 1);
                     ( "completed",
                       J.obj
                         [ ("response_id", J.str "resp-1");
                           ("timing", J.obj [ ("ttft_ms", J.int 5) ]) ] );
                     ("pre_visible_count", J.int 2);
                     ( "pre_visible",
                       J.obj
                         [ ("response_id", J.str "resp-1");
                           ("timing", J.obj []) ] ) ] );
               ("value", J.str "resp-1") ]
         in
         let taken = T.take_for_response_json ~response_id:tracker in
         J.get_string "response_id" taken = Some "resp-1"
         && J.get "pre_visible" taken = Some J.Null)
     && (let poll =
           T.poll_timeout_json
             ~idle_timeout:
               (J.obj
                  [ ("duration_ms", J.int 300000);
                    ( "pending",
                      J.obj
                        [ ("deadline_ms", J.int 1000);
                          ("now_ms", J.int 400) ] ) ])
         in
         J.get_int "duration_ms" poll = Some 600)
     && (let oidc =
           T.from_stdin_json
             ~request_url:
               (J.obj
                  [ ( "value",
                      J.str
                        "https://token.actions.githubusercontent.com/x?audience=old&foo=bar" );
                    ("reads", J.arr [ J.str "abc.def\n" ]) ])
             ~audience:(J.str "codex")
         in
         J.get_bool "ok" oidc = Some true
         && J.get_string "request_url" oidc
            = Some
                "https://token.actions.githubusercontent.com/x?foo=bar&audience=codex")
     && (let bad =
           T.from_stdin_json
             ~request_url:(J.str "http://example.com/x?audience=old")
             ~audience:(J.str "codex")
         in
         J.get_string "error" bad
         = Some
             "GitHub OIDC request URL must be HTTPS without user info or fragment"));

  check "plugin command migration and render semantics"
    (let module T =
       P.Codex_provider_plugin_command_manifest_root_semantics
     in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-cmdmig-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let read path =
       let ic = open_in_bin path in
       let buf = Buffer.create 256 in
       (try
          while true do
            Buffer.add_channel buf ic 256
          done
        with End_of_file -> ());
       close_in ic;
       Buffer.contents buf
     in
     let source = Filename.concat root "commands" in
     let target = Filename.concat root "skills" in
     write (Filename.concat source "alpha.md")
       "---\ndescription: Run alpha with Claude\n---\nDo the alpha thing.\n";
     write (Filename.concat source "sub/beta.md")
       "---\ndescription: \"Beta command\"\n---\nBeta body $ARGUMENTS\n";
     write (Filename.concat source "README.md")
       "---\ndescription: readme\n---\nReadme body\n";
     write (Filename.concat source "gamma.md") "No frontmatter here.\n";
     let profile =
       J.obj
         [ ("doc_file_name", J.str "CLAUDE.md");
           ("term_variants", J.arr [ J.str "Claude" ]);
           ("description_mode", J.str "RequireFrontmatter") ]
     in
     T.slugify_name_json ~value:(J.str "Hello, World! Foo--Bar")
     = J.str "hello-world-foo-bar"
     && T.slugify_name_json ~value:(J.str "!!!") = J.str "migrated"
     && T.yaml_string_json ~value:(J.str "a\"b\\c") = J.str "\"a\\\"b\\\\c\""
     && T.rewrite_terms_json
          ~content:(J.str "See CLAUDE.md and Claude and claudeX")
          ~profile
        = J.str "See AGENTS.md and Codex and claudeX"
     && (let updated =
           T.with_case_sensitive_term_variants_json
             ~term_variants:
               (J.obj
                  [ ("self", profile);
                    ("term_variants", J.arr [ J.str "GPT" ]) ])
         in
         J.get "case_sensitive_term_variants" updated
         = Some (J.arr [ J.str "GPT" ]))
     && (let missing =
           T.missing_command_names_with_profile_json
             ~source_commands:(J.str source) ~target_skills:(J.str target)
             ~profile
         in
         J.get "value" missing
         = Some (J.arr [ J.str "source-command-alpha" ]))
     && (let count =
           T.count_missing_commands_with_profile_json
             ~source_commands:(J.str source) ~target_skills:(J.str target)
             ~profile
         in
         J.get_int "value" count = Some 1)
     && (let imported =
           T.import_commands_with_profile_json ~source_commands:(J.str source)
             ~target_skills:(J.str target) ~profile
         in
         J.get "value" imported
         = Some (J.arr [ J.str "source-command-alpha" ])
         && (let skill =
               read
                 (Filename.concat target "source-command-alpha/SKILL.md")
             in
             String.length skill > 0
             && (let rec contains i =
                   i + 13 <= String.length skill
                   && (String.sub skill i 13 = "Run alpha wit"
                       || contains (i + 1))
                 in
                 contains 0)))
     && (let again =
           T.import_commands_with_profile_json ~source_commands:(J.str source)
             ~target_skills:(J.str target) ~profile
         in
         J.get "value" again = Some (J.arr []))
     && (let plugin_root = Filename.concat root "plugin" in
         write
           (Filename.concat plugin_root ".codex-plugin/plugin.json")
           "{\"name\":\"demo\",\"commands\":\"./commands\"}";
         write
           (Filename.concat plugin_root "commands/hello.md")
           "---\ndescription: Hello command\n---\nSay hello.\n";
         let migrated =
           T.migrate_plugin_commands_json ~plugin_root:(J.str plugin_root)
         in
         J.get_bool "ok" migrated = Some true
         && Sys.file_exists
              (Filename.concat plugin_root
                 ".codex-plugin/migrated-command-skills/source-command-hello/SKILL.md"))
     && T.codex_provider_plugin_command_manifest_root_registry_count = 16);
  check "plugin manifest legacy agent and cache semantics"
    (let module T =
       P.Codex_provider_plugin_command_manifest_root_semantics
     in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-manifest-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let legacy =
       T.parse_plugin_manifest_uri_json
         ~plugin_root:(J.str "/plugins/demo-plugin")
         ~manifest_path:(J.str "/plugins/demo-plugin/.codex-plugin/plugin.json")
         ~contents:
           (J.str
              "{\"name\":\"\",\"version\":\" 1.2.3 \",\"keywords\":[\"api\"],\
               \"skills\":\"./skills\",\"mcpServers\":{\"srv\":{}},\
               \"hooks\":\"./hooks.json\",\"apps\":\"../escape\",\
               \"interface\":{\"displayName\":\"Demo\",\
               \"defaultPrompt\":[\"  Summarize   inbox \",\"Two\",\"Three\",\
               \"Four\"],\"logoDark\":\"./assets/logo-dark.svg\"}}")
     in
     let legacy_manifest =
       Option.value (J.get "value" legacy) ~default:J.Null
     in
     J.get_string "name" legacy_manifest = Some "demo-plugin"
     && J.get_string "version" legacy_manifest = Some "1.2.3"
     && (match J.get "paths" legacy_manifest with
         | Some paths ->
             J.get "skills" paths
             = Some (J.arr [ J.str "/plugins/demo-plugin/skills" ])
             && J.get "apps" paths = Some J.Null
         | None -> false)
     && (match J.get "interface" legacy_manifest with
         | Some interface ->
             J.get "default_prompt" interface
             = Some
                 (J.arr
                    [ J.str "Summarize inbox"; J.str "Two"; J.str "Three" ])
             && J.get_string "logo_dark" interface
                = Some "/plugins/demo-plugin/assets/logo-dark.svg"
         | None -> false)
     && (let agent =
           T.parse_agent_plugin_manifest_uri_json
             ~plugin_root:(J.str "/plugins/portable")
             ~manifest_path:(J.str "/plugins/portable/plugin.json")
             ~contents:
               (J.str
                  "{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/plugin.schema.json\",\
                   \"name\":\"portable\",\"version\":\" 2.0.0 \",\
                   \"description\":\"Portable plugin\",\
                   \"author\":{\"name\":\"Ada\"},\"unknownField\":true,\
                   \"extensions\":{\"com.openai\":{\"onboardingSkill\":\"onboard\",\
                   \"interface\":{\"displayName\":\"Portable UI\"}}}}")
             ~overlay:J.Null
         in
         let manifest = Option.value (J.get "value" agent) ~default:J.Null in
         J.get_bool "ok" agent = Some true
         && J.get_string "version" manifest = Some "2.0.0"
         && (match J.get "paths" manifest with
             | Some paths ->
                 J.get_string "onboarding_skill" paths
                 = Some "/plugins/portable/onboard"
                 && J.get "skills" paths
                    = Some (J.arr [ J.str "/plugins/portable/skills" ])
             | None -> false)
         && (match J.get "interface" manifest with
             | Some interface ->
                 J.get_string "display_name" interface = Some "Portable UI"
             | None -> false))
     && (let bad_schema =
           T.parse_agent_plugin_manifest_uri_json
             ~plugin_root:(J.str "/plugins/portable")
             ~manifest_path:(J.str "/plugins/portable/plugin.json")
             ~contents:
               (J.str
                  "{\"$schema\":\"https://agent-plugins.org/schemas/9.9.9/plugin.schema.json\",\"name\":\"portable\"}")
             ~overlay:J.Null
         in
         match J.get "error" bad_schema with
         | Some e ->
             (match J.get_string "message" e with
              | Some message ->
                  String.length message > 20
                  && String.sub message 0 20 = "unsupported Agent Pl"
              | None -> false)
         | None -> false)
     && (let plugin_root = Filename.concat root "loaded" in
         write
           (Filename.concat plugin_root ".codex-plugin/plugin.json")
           "{\"name\":\"loaded\",\"version\":\"0.1.0\",\"commands\":[\"./commands\",\"./more-commands\"]}";
         let loaded =
           T.load_plugin_manifest_with_format_json
             ~plugin_root:(J.str plugin_root)
         in
         J.get_string "format" loaded = Some "Legacy"
         && T.is_agent_plugin_manifest_json ~plugin_root:(J.str plugin_root)
            = J.bool false
         && (let paths =
               T.load_plugin_command_paths_json
                 ~plugin_root:(J.str plugin_root)
             in
             J.get "value" paths
             = Some
                 (J.arr
                    [ J.str (Filename.concat plugin_root "commands");
                      J.str (Filename.concat plugin_root "more-commands") ]))
         && (let from_path =
               T.load_from_path_json ~plugin_root:(J.str plugin_root)
                 ~manifest_path:
                   (J.str
                      (Filename.concat plugin_root ".codex-plugin/plugin.json"))
             in
             J.get_string "format" from_path = Some "Legacy"))
     && (let agent_root = Filename.concat root "agent-loaded" in
         write (Filename.concat agent_root "plugin.json")
           "{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/plugin.schema.json\",\"name\":\"agent-loaded\"}";
         write
           (Filename.concat agent_root ".codex-plugin/plugin.json")
           "{\"name\":\"agent-loaded\",\"hooks\":\"./hooks.json\",\"interface\":{\"displayName\":\"Overlay UI\"}}";
         let loaded =
           T.load_plugin_manifest_with_format_json
             ~plugin_root:(J.str agent_root)
         in
         J.get_string "format" loaded = Some "AgentPlugin"
         && T.is_agent_plugin_manifest_json ~plugin_root:(J.str agent_root)
            = J.bool true
         && (match J.get "manifest" loaded with
             | Some manifest -> (
                 match J.get "paths" manifest with
                 | Some paths -> J.get "hooks" paths = Some J.Null
                 | None -> false)
             | None -> false)));
  check "plugin bundle archive and reconcile semantics"
    (let module T =
       P.Codex_provider_plugin_archive_reconcile_root_semantics
     in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-archive-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let read path =
       let ic = open_in_bin path in
       let buf = Buffer.create 256 in
       (try
          while true do
            Buffer.add_channel buf ic 256
          done
        with End_of_file -> ());
       close_in ic;
       Buffer.contents buf
     in
     let plugin = Filename.concat root "demo" in
     write (Filename.concat plugin ".codex-plugin/plugin.json")
       "{\"name\":\"demo\",\"version\":\"1.0.0\"}";
     write (Filename.concat plugin "skills/demo/SKILL.md") "# Demo skill\n";
     write (Filename.concat plugin "package/plugin.json")
       "{\"name\":\"demo\"}";
     let packed =
       T.pack_plugin_bundle_tar_gz_json ~plugin_path:(J.str plugin)
         ~max_bytes:(J.int (1024 * 1024))
     in
     let packed_value = Option.value (J.get "value" packed) ~default:J.Null in
     J.get_bool "ok" packed = Some true
     && (let destination = Filename.concat root "extracted" in
         let unpacked =
           T.unpack_plugin_bundle_tar_gz_json ~bytes:packed_value
             ~destination:(J.str destination)
             ~max_total_bytes:(J.int (1024 * 1024))
         in
         J.get_bool "ok" unpacked = Some true
         && read (Filename.concat destination "skills/demo/SKILL.md")
            = "# Demo skill\n")
     && (let too_large =
           T.pack_plugin_bundle_tar_gz_json ~plugin_path:(J.str plugin)
             ~max_bytes:(J.int 10)
         in
         match J.get "error" too_large with
         | Some e -> J.get_string "variant" e = Some "ArchiveTooLarge"
         | None -> false)
     && (let missing = Filename.concat root "no-manifest" in
         mkdirs missing;
         let result =
           T.pack_plugin_bundle_tar_gz_json ~plugin_path:(J.str missing)
             ~max_bytes:(J.int 1024)
         in
         match J.get "error" result with
         | Some e -> J.get_string "variant" e = Some "InvalidPluginPath"
         | None -> false)
     && (let staging = Filename.concat root "npm-staging" in
         mkdirs staging;
         let result =
           T.unpack_npm_plugin_package_json ~bytes:packed_value
             ~staging:(J.str staging)
         in
         J.get_string "value" result
         = Some (Filename.concat staging "extracted/package"))
     && (let evil_tar =
           T.tar_header "../evil.txt" 4 '0' 0o644 ^ "evil"
           ^ T.tar_padding 4 ^ String.make 1024 '\x00'
         in
         let evil_gz = P.Codex_compress.gzip_compress evil_tar in
         let result =
           T.unpack_plugin_bundle_tar_gz_json
             ~bytes:(J.obj [ ("bytes_base64", J.str (T.base64_encode evil_gz)) ])
             ~destination:(J.str (Filename.concat root "evil-out"))
             ~max_total_bytes:(J.int 1024)
         in
         match J.get "error" result with
         | Some e ->
             J.get_string "variant" e = Some "InvalidBundle"
             && not (Sys.file_exists (Filename.concat root "evil.txt"))
         | None -> false)
     && (let link_tar =
           T.tar_header "link" 0 '2' 0o777 ^ String.make 1024 '\x00'
         in
         let link_gz = P.Codex_compress.gzip_compress link_tar in
         let result =
           T.unpack_plugin_bundle_tar_gz_json
             ~bytes:(J.obj [ ("bytes_base64", J.str (T.base64_encode link_gz)) ])
             ~destination:(J.str (Filename.concat root "link-out"))
             ~max_total_bytes:(J.int 1024)
         in
         match J.get "error" result with
         | Some e -> J.get_string "variant" e = Some "InvalidBundle"
         | None -> false)
     && (ignore
           (T.set_reconcile_state_json
              (J.obj
                 [ ( "rows",
                     J.arr
                       [ J.arr
                           [ J.str "demo@workspace-directory";
                             J.obj [ ("id", J.str "remote-1") ] ] ] );
                   ( "pending_updates",
                     J.arr
                       [ J.arr
                           [ J.str "demo@workspace-directory";
                             J.obj
                               [ ("kind", J.str "Install");
                                 ( "bundle",
                                   J.obj
                                     [ ("hook_root", J.str "/hooks/demo") ] )
                               ] ];
                         J.arr
                           [ J.str "other@workspace-directory";
                             J.obj
                               [ ("kind", J.str "BackfillReceipt");
                                 ("remote_id", J.str "remote-2");
                                 ("version", J.str "1.0.0") ] ] ] );
                   ( "pending_removals",
                     J.arr [ J.arr [ J.str "gone@workspace-directory" ] ] );
                   ( "changes",
                     J.obj
                       [ ("failed_ids", J.arr [ J.str "b"; J.str "a" ]);
                         ("failed_backfill_ids", J.arr [ J.str "a"; J.str "c" ]);
                         ("receipts_changed", J.bool true) ] ) ]));
         T.failed_remote_plugin_ids_json ()
         = J.arr [ J.str "a"; J.str "b"; J.str "c" ]
         && T.changes_if_no_writes_json () = J.Null
         && (match T.staged_hook_bundles_json () with
             | J.Arr [ bundle ] ->
                 J.get_string "hook_root" bundle = Some "/hooks/demo"
             | _ -> false)
         && (match T.pending_changes_json () with
             | J.Arr changes -> List.length changes = 2
             | _ -> false)
         && (match T.installed_plugins_json () with
             | J.Arr [ row ] -> J.get "item" row <> None
             | _ -> false))
     && (ignore
           (T.set_reconcile_state_json
              (J.obj
                 [ ("pending_updates", J.arr []);
                   ("pending_removals", J.arr []);
                   ("changes", J.obj [ ("receipts_changed", J.bool false) ]) ]));
         match T.changes_if_no_writes_json () with
         | J.Obj _ as changes ->
             J.get_bool "receipts_changed" changes = Some false
         | _ -> false)
     && (let home = Filename.concat root "home" in
         let base =
           Filename.concat home "plugins/cache/workspace-directory/demo"
         in
         mkdirs (Filename.concat base "1.0.0");
         write
           (Filename.concat base ".codex-remote-plugin-install.json")
           "{\"schema_version\":1,\"remote_plugin_id\":\"remote-1\"}\n";
         write
           (Filename.concat base (T.pending_hook_trust_file "remote-1" "1.0.0"))
           "";
         T.pending_hook_trust_root_json
           ~store:(J.obj [ ("codex_home", J.str home) ])
           ~plugin:(J.str "demo@workspace-directory")
         = J.str (Filename.concat base "1.0.0")
         && T.pending_hook_trust_root_json
              ~store:(J.obj [ ("codex_home", J.str home) ])
              ~plugin:(J.str "demo@openai-curated-remote")
            = J.Null)
     && T.codex_provider_plugin_archive_reconcile_root_registry_count = 9);
  check "remote plugin config scope and signing request semantics"
    (let module T = P.Codex_provider_plugin_remote_config_root_semantics in
     let cache =
       T.for_test_json
         ~factory:(J.obj [ ("identity", J.str "factory-14") ])
         ~clients:J.Null
     in
     let config =
       T.with_cached_clients_json
         ~chatgpt_base_url:(J.str "https://chatgpt.example/backend")
         ~product_sku:J.Null ~runtime_auth:J.Null ~cache
     in
     J.get_string "product_sku" config = Some "codex"
     && J.get_bool "clients_cache_hit" config = Some false
     && (let again =
           T.with_cached_clients_json
             ~chatgpt_base_url:(J.str "https://chatgpt.example/backend")
             ~product_sku:(J.str "codex") ~runtime_auth:J.Null ~cache
         in
         J.get_bool "clients_cache_hit" again = Some true)
     && (let bound = T.for_current_account_json () in
         match J.get "http_clients" bound with
         | Some clients -> J.get_bool "account_bound" clients = Some true
         | None -> false)
     && (ignore (T.set_scope_json (J.str "Workspace"));
         T.api_value_json () = J.str "WORKSPACE"
         && T.telemetry_label_json () = J.str "workspace"
         && T.marketplace_display_name_json () = J.str "Workspace Directory")
     && (ignore
           (T.set_bundle_json
              (J.obj [ ("plugin_version", J.str "3.2.1") ]));
         T.plugin_version_json () = J.str "3.2.1")
     && (let auth =
           J.obj
             [ ("uses_codex_backend", J.bool true);
               ( "auth_headers",
                 J.obj [ ("Authorization", J.str "Bearer secret-token") ] ) ]
         in
         let request =
           T.authenticated_request_json ~method_:(J.str "GET")
             ~url:(J.str "https://chatgpt.example/backend/plugins")
             ~auth
         in
         J.get_bool "ok" request = Some true
         && (match J.get "value" request with
             | Some value -> (
                 match J.get "headers" value with
                 | Some headers ->
                     J.get_string "Authorization" headers
                     = Some "<redacted>"
                 | None -> false)
             | None -> false)
         && (let cross =
               T.authenticated_request_json ~method_:(J.str "GET")
                 ~url:(J.str "https://evil.example/plugins") ~auth
             in
             match J.get "error" cross with
             | Some e ->
                 J.get_string "message" e
                 = Some
                     "authenticated plugin request must use the configured \
                      service origin"
             | None -> false)
         && (let signing =
               T.prepare_signing_key_request_json ~config
                 ~url:(J.str "https://chatgpt.example/backend/keys") ~auth
             in
             J.get_bool "ok" signing = Some true
             && (match J.get "request" signing with
                 | Some request ->
                     J.get_int "timeout_secs" request = Some 30
                     && (match J.get "headers" request with
                         | Some headers ->
                             J.get_string "OAI-Product-Sku" headers
                             = Some "codex"
                         | None -> false)
                 | None -> false))
         && (let denied =
               T.prepare_signing_key_request_json ~config
                 ~url:(J.str "https://chatgpt.example/backend/keys")
                 ~auth:J.Null
             in
             match J.get "error" denied with
             | Some e ->
                 J.get_string "variant" e = Some "AuthenticationRequired"
             | None -> false))
     && T.codex_provider_plugin_remote_config_root_registry_count = 9);
  check "plugin store install receipt and writer gate semantics"
    (let module T = P.Codex_provider_plugin_store_bundle_root_semantics in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-store-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let read path =
       let ic = open_in_bin path in
       let buf = Buffer.create 256 in
       (try
          while true do
            Buffer.add_channel buf ic 256
          done
        with End_of_file -> ());
       close_in ic;
       Buffer.contents buf
     in
     let home = Filename.concat root "home" in
     mkdirs home;
     ignore (T.set_store_json (J.obj [ ("codex_home", J.str home) ]));
     let source = Filename.concat root "demo-src" in
     write (Filename.concat source ".codex-plugin/plugin.json")
       "{\"name\":\"demo\",\"version\":\"1.2.3\"}";
     write (Filename.concat source "skills/demo/SKILL.md") "# Demo\n";
     let installed =
       T.install_with_version_json ~source_path:(J.str source)
         ~plugin_id:(J.str "demo@workspace-directory")
         ~plugin_version:(J.str "2.0.0")
     in
     let installed_value =
       Option.value (J.get "value" installed) ~default:J.Null
     in
     let installed_path =
       Option.value (J.get_string "installed_path" installed_value)
         ~default:""
     in
     J.get_bool "ok" installed = Some true
     && Sys.file_exists (Filename.concat installed_path "skills/demo/SKILL.md")
     && (let active =
           T.store_active_plugin_installation_json
             ~plugin_id:(J.str "demo@workspace-directory")
         in
         J.get_string "root" active = Some installed_path)
     && (let version =
           T.plugin_version_for_source_json ~source_path:(J.str source)
         in
         J.get_string "value" version = Some "1.2.3")
     && (let validated =
           T.validated_install_manifest_json ~source:(J.str source)
             ~manifest:(J.str "OnDisk")
             ~plugin_id:(J.str "other@workspace-directory")
         in
         J.get_bool "ok" validated = Some false)
     && (let written =
           T.write_remote_plugin_id_json
             ~plugin_id:(J.str "demo@workspace-directory")
             ~remote_plugin_id:(J.str "remote-demo")
         in
         J.get_bool "ok" written = Some true
         && (let receipt =
               read
                 (Filename.concat (Filename.dirname installed_path)
                    ".codex-remote-plugin-install.json")
             in
             String.length receipt > 0
             && (match J.of_string receipt with
                 | Ok json ->
                     J.get_string "remote_plugin_id" json
                     = Some "remote-demo"
                 | Error _ -> false)))
     && (let uninstalled =
           T.write_remote_plugin_id_json
             ~plugin_id:(J.str "ghost@workspace-directory")
             ~remote_plugin_id:(J.str "remote-ghost")
         in
         J.get_bool "ok" uninstalled = Some false)
     && (let fallback_source = Filename.concat root "fallback-src" in
         write (Filename.concat fallback_source "README.md") "fallback\n";
         let result =
           T.install_with_fallback_manifest_json
             ~source_path:(J.str fallback_source)
             ~plugin_id:(J.str "fallback@workspace-directory")
             ~manifest_contents:
               (J.str "{\"name\":\"fallback\",\"version\":\"0.9.0\"}")
         in
         J.get_bool "ok" result = Some true
         && (match J.get "value" result with
             | Some value ->
                 J.get_string "plugin_version" value = Some "0.9.0"
             | None -> false))
     && (let backfill_source = Filename.concat root "backfill-src" in
         write (Filename.concat backfill_source ".codex-plugin/plugin.json")
           "{\"name\":\"backfill\",\"version\":\"1.0.0\"}";
         let result =
           T.install_with_version_and_fallback_manifest_json
             ~source_path:(J.str backfill_source)
             ~plugin_id:(J.str "backfill@workspace-directory")
             ~plugin_version:(J.str "1.0.0")
             ~manifest_contents:(J.str "{\"name\":\"backfill\"}")
         in
         J.get_bool "ok" result = Some true
         && (let backfilled =
               T.backfill_remote_plugin_id_json
                 ~id:(J.str "backfill@workspace-directory")
                 ~version:(J.str "1.0.0") ~remote_id:(J.str "remote-backfill")
             in
             J.get_bool "ok" backfilled = Some true)
         && (let again =
               T.backfill_remote_plugin_id_json
                 ~id:(J.str "backfill@workspace-directory")
                 ~version:(J.str "1.0.0") ~remote_id:(J.str "remote-backfill")
             in
             J.get_bool "ok" again = Some true)
         && (let changed =
               T.backfill_remote_plugin_id_json
                 ~id:(J.str "backfill@workspace-directory")
                 ~version:(J.str "9.9.9") ~remote_id:(J.str "remote-backfill")
             in
             J.get_bool "ok" changed = Some false))
     && (let staged_root = Filename.concat root "staged-agent" in
         write (Filename.concat staged_root "plugin.json")
           "{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/plugin.schema.json\",\"name\":\"staged-agent\"}";
         let migrated =
           T.migrate_staged_commands_json
             ~staged_version_root:(J.str staged_root)
         in
         J.get_bool "skipped_agent_plugin" migrated = Some true)
     && (let live =
           Filename.concat root "replace-live/demo"
         in
         let refused =
           T.replace_remote_plugin_root_json ~live:(J.str live)
             ~staged:J.Null ~before:(J.obj [ ("kind", J.str "Absent") ])
         in
         J.get_bool "ok" refused = Some false
         && (let directory = Filename.concat root "staged-bundle" in
             write (Filename.concat directory "entry/1.0.0/plugin.json")
               "{\"name\":\"demo\"}";
             let replaced =
               T.replace_remote_plugin_root_json ~live:(J.str live)
                 ~staged:
                   (J.obj
                      [ ("directory", J.str directory);
                        ("id", J.str "demo@workspace-directory");
                        ("remote_id", J.str "remote-demo");
                        ("version", J.str "1.0.0") ])
                 ~before:(J.obj [ ("kind", J.str "Absent") ])
             in
             J.get_string "variant" replaced = Some "Applied"
             && Sys.file_exists (Filename.concat live "1.0.0/plugin.json")))
     && (let backup = Filename.concat root "backup-dir" in
         write (Filename.concat backup "entry/file.txt") "old";
         let cleaned = T.cleanup_backup_json ~backup:(J.str backup) in
         J.get_bool "cleaned" cleaned = Some true
         && not (Sys.file_exists backup))
     && (ignore
           (T.set_gate_json
              (J.obj
                 [ ("home", J.str home); ("permit_available", J.bool true);
                   ("closed", J.bool false) ]));
         (match T.try_acquire_json () with
          | J.Obj _ as writer ->
              J.get_string "codex_home" writer = Some home
          | _ -> false)
         && T.try_acquire_json () = J.Null
         && (ignore
               (T.set_gate_json
                  (J.obj
                     [ ("home", J.str home);
                       ("permit_available", J.bool true);
                       ("closed", J.bool true) ]));
             J.get_bool "ok" (T.try_acquire_json ()) = Some false))
     && (let removed =
           T.uninstall_remote_json
             ~plugin_id:(J.str "fallback@workspace-directory")
         in
         J.get_bool "ok" removed = Some true
         && T.store_active_plugin_installation_json
              ~plugin_id:(J.str "fallback@workspace-directory")
            = J.Null)
     && T.codex_provider_plugin_store_bundle_root_registry_count = 17);
  check "remote bundle download install and extract semantics"
    (let module T = P.Codex_provider_plugin_store_bundle_root_semantics in
     let module A =
       P.Codex_provider_plugin_archive_reconcile_root_semantics
     in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-bundle-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let read path =
       let ic = open_in_bin path in
       let buf = Buffer.create 256 in
       (try
          while true do
            Buffer.add_channel buf ic 256
          done
        with End_of_file -> ());
       close_in ic;
       Buffer.contents buf
     in
     let source = Filename.concat root "demo-src" in
     write (Filename.concat source ".codex-plugin/plugin.json")
       "{\"name\":\"demo\",\"version\":\"1.0.0\"}";
     write (Filename.concat source "skills/demo/SKILL.md") "# Demo\n";
     let packed =
       A.pack_plugin_bundle_tar_gz_json ~plugin_path:(J.str source)
         ~max_bytes:(J.int (1024 * 1024))
     in
     let packed_value = Option.value (J.get "value" packed) ~default:J.Null in
     let bundle =
       J.obj
         [ ("plugin_id", J.str "demo@openai-curated-remote");
           ("plugin_version", J.str "3.0.0");
           ("scope", J.str "Global");
           ("remote_plugin_id", J.str "remote-demo");
           ("bundle_download_url", J.str "https://cdn.example/demo.tgz");
           ("bytes", packed_value) ]
     in
     let home = Filename.concat root "home" in
     mkdirs home;
     let downloaded =
       T.download_remote_plugin_bundle_json ~config:(J.obj []) ~auth:J.Null
         ~bundle
     in
     J.get_bool "ok" downloaded = Some true
     && (let installed =
           T.download_and_install_remote_plugin_bundle_json
             ~config:(J.obj []) ~auth:J.Null
             ~writer:(J.obj [ ("codex_home", J.str home) ])
             ~bundle
         in
         J.get_bool "ok" installed = Some true
         && (match J.get "result" installed with
             | Some result -> (
                 match J.get_string "installed_path" result with
                 | Some installed_path ->
                     (match
                        J.of_string
                          (read
                             (Filename.concat installed_path
                                ".codex-plugin/plugin.json"))
                      with
                      | Ok manifest ->
                          J.get_string "version" manifest = Some "3.0.0"
                      | Error _ -> false)
                     && Sys.file_exists
                          (Filename.concat (Filename.dirname installed_path)
                             ".codex-remote-plugin-install.json")
                 | None -> false)
             | None -> false))
     && (let destination = Filename.concat root "checkout" in
         let extracted =
           T.download_and_extract_remote_plugin_bundle_to_path_json
             ~config:(J.obj []) ~auth:J.Null ~bundle
             ~destination:(J.str destination)
         in
         J.get_string "value" extracted = Some destination
         && Sys.file_exists
              (Filename.concat destination "skills/demo/SKILL.md")
         && (let again =
               T.download_and_extract_remote_plugin_bundle_to_path_json
                 ~config:(J.obj []) ~auth:J.Null ~bundle
                 ~destination:(J.str destination)
             in
             J.get_bool "ok" again = Some false))
     && (let failed_bundle =
           J.obj
             [ ("plugin_id", J.str "demo@openai-curated-remote");
               ("plugin_version", J.str "3.0.0");
               ("remote_plugin_id", J.str "remote-demo");
               ( "download",
                 J.obj
                   [ ("variant", J.str "DownloadStatus");
                     ("error", J.str "status 404") ] ) ]
         in
         let result =
           T.download_remote_plugin_bundle_json ~config:(J.obj [])
             ~auth:J.Null ~bundle:failed_bundle
         in
         match J.get "error" result with
         | Some e -> J.get_string "variant" e = Some "DownloadStatus"
         | None -> false));
  check "voice media client protocol and epoch semantics"
    (let module T = P.Codex_provider_voice_media_root_semantics in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-voice-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     (match T.from_code_json ~code:(J.int 33) with
      | J.Obj _ as stage -> J.get_string "variant" stage = Some "Playout"
      | _ -> false)
     && T.from_code_json ~code:(J.int 34) = J.Null
     && (match T.from_code_json ~code:(J.int 39) with
         | J.Obj _ as stage -> J.get_string "variant" stage = Some "Send"
         | _ -> false)
     && T.plugin_directory_json
          ~candidates:
            (J.arr [ J.str "/nonexistent-alsa-dir"; J.str "/tmp" ])
        = J.str "/tmp"
     && (let frame =
           match
             P.Codex_webrtc_signaling.encode_frame
               P.Codex_webrtc_signaling.Ready
           with
           | Ok frame -> frame
           | Error _ -> ""
         in
         let result =
           T.read_message_json
             ~reader:
               (J.obj
                  [ ( "bytes_base64",
                      J.str
                        (P.Codex_provider_plugin_archive_reconcile_root_semantics
                         .base64_encode frame) ) ])
         in
         (match J.get "message" result with
          | Some message -> J.get_string "type" message = Some "ready"
          | None -> false)
         && T.read_message_json ~reader:(J.str "") = J.Null
         && (let truncated =
               T.read_message_json
                 ~reader:(J.str (String.sub frame 0 6))
             in
             match J.get "error" truncated with
             | Some e -> J.get_string "kind" e = Some "UnexpectedEof"
             | None -> false))
     && (let package = Filename.concat root "package" in
         write
           (Filename.concat package "codex-resources/voice/bin/codex-voice-host")
           "helper";
         write
           (Filename.concat package
              "codex-resources/voice/lib/libgstreamer-1.0.so.0")
           "runtime";
         ignore
           (T.set_session_state_json
              (J.obj
                 [ ("target_os", J.str "linux");
                   ("package_dir", J.str package);
                   ("speaker_peak", J.int 1234) ]));
         T.is_supported_json () = J.bool true
         && T.take_speaker_peak_json () = J.int 1234
         && T.take_speaker_peak_json () = J.int 0
         && (ignore
               (T.set_session_state_json
                  (J.obj
                     [ ("target_os", J.str "windows");
                       ("target_env", J.str "gnu");
                       ("package_dir", J.str package) ]));
             T.is_supported_json () = J.bool false))
     && (let relative =
           T.open_voice_lock_json ~path:(J.str "relative/lock")
         in
         J.get_bool "ok" relative = Some false
         && (let lock = Filename.concat root "locks/voice.call" in
             let opened = T.open_voice_lock_json ~path:(J.str lock) in
             J.get_bool "ok" opened = Some true
             && (Unix.stat lock).Unix.st_perm land 0o777 = 0o600))
     && (ignore
           (T.set_host_state_json
              (J.obj
                 [ ( "response",
                     J.obj [ ("type", J.str "runtimeReady") ] ) ]));
         J.get_bool "ok" (T.initialize_runtime_json ()) = Some true
         && (ignore
               (T.set_host_state_json
                  (J.obj
                     [ ( "response",
                         J.obj
                           [ ("type", J.str "deviceList");
                             ( "devices",
                               J.arr
                                 [ J.obj
                                     [ ("name", J.str "Mic");
                                       ("channels", J.int 1);
                                       ("isDefault", J.bool true) ] ] )
                           ] ) ]));
             let devices = T.list_devices_json ~kind:(J.str "input") in
             match J.get "value" devices with
             | Some value -> (
                 match J.get "devices" value with
                 | Some (J.Arr [ device ]) ->
                     J.get_string "name" device = Some "Mic"
                 | _ -> false)
             | None -> false)
         && (ignore
               (T.set_host_state_json
                  (J.obj
                     [ ( "response",
                         J.obj [ ("type", J.str "audioControlsApplied") ] )
                     ]));
             J.get_bool "ok"
               (T.set_audio_controls_json
                  ~controls:
                    (J.obj
                       [ ("microphoneMuted", J.bool true);
                         ("speakerSuppressed", J.bool false) ]))
             = Some true)
         && (ignore
               (T.set_host_state_json
                  (J.obj
                     [ ("response", J.obj [ ("type", J.str "ready") ]) ]));
             J.get_bool "ok" (T.initialize_runtime_json ()) = Some false))
     && (ignore
           (T.set_capture_state_json
              (J.obj
                 [ ("speaker_epoch", J.int 0);
                   ("microphone_epoch", J.int 0);
                   ("pending_len", J.int 3) ]));
         let result =
           T.set_controls_json
             ~controls:
               (J.obj
                  [ ("microphoneMuted", J.bool true);
                    ("speakerSuppressed", J.bool true) ])
         in
         match J.get "value" result with
         | Some state ->
             J.get_int "speaker_epoch" state = Some 1
             && J.get_int "microphone_epoch" state = Some 1
             && J.get_bool "pending_cleared" state = Some true
             && J.get_int "pending_len" state = Some 0
         | None -> false)
     && (ignore
           (T.set_buffers_state_json
              (J.obj [ ("speaker_epoch", J.int 1) ]));
         let result =
           T.set_speaker_disabled_json ~disabled:(J.bool true)
         in
         match J.get "value" result with
         | Some state -> J.get_int "speaker_epoch" state = Some 1
         | None -> false)
     && (ignore
           (T.set_incoming_state_json (J.obj [ ("epoch", J.int 1) ]));
         let suppressed =
           T.set_suppressed_json ~suppressed:(J.bool true)
         in
         (match J.get "value" suppressed with
          | Some state -> J.get_int "epoch" state = Some 1
          | None -> false)
         && (let unsuppressed =
               T.set_suppressed_json ~suppressed:(J.bool false)
             in
             match J.get "value" unsuppressed with
             | Some state -> J.get_int "epoch" state = Some 2
             | None -> false)
         && (ignore
               (T.set_incoming_state_json
                  (J.obj [ ("epoch", J.int64 Int64.max_int) ]));
             J.get_bool "ok"
               (T.set_suppressed_json ~suppressed:(J.bool false))
             = Some false))
     && (ignore
           (T.set_host_state_json
              (J.obj
                 [ ("target_os", J.str "linux");
                   ("default_id", J.str "mic-1");
                   ( "input_devices",
                     J.arr
                       [ J.obj
                           [ ("id", J.str "mic-1"); ("name", J.str "Mic");
                             ("channels", J.int 2);
                             ("sample_rate", J.int 48000);
                             ("buffer_min", J.int 128);
                             ("buffer_max", J.int 8192) ];
                         J.obj
                           [ ("id", J.str "bad"); ("name", J.str "Bad");
                             ("channels", J.int 0);
                             ("sample_rate", J.int 48000);
                             ("buffer_min", J.int 128);
                             ("buffer_max", J.int 8192) ];
                         J.obj
                           [ ("id", J.str "mic-2");
                             ("name", J.str "Other Mic");
                             ("channels", J.int 1);
                             ("sample_rate", J.int 44100);
                             ("buffer_min", J.int 128);
                             ("buffer_max", J.int 8192) ] ] ) ]));
         let devices = T.voice_host_list_devices_json ~kind:(J.str "input") in
         match J.get "value" devices with
         | Some (J.Arr [ first; second ]) ->
             J.get_bool "is_default" first = Some true
             && J.get_bool "is_default" second = Some false
         | _ -> false)
     && (ignore
           (T.set_processor_state_json
              (J.obj
                 [ ("render_rate", J.int 48000);
                   ("render_input_len", J.int 10);
                   ("render_output_len", J.int 20);
                   ("render_delay", J.int 7) ]));
         let reset = T.reset_render_json () in
         J.get_int "render_input_len" reset = Some 0
         && J.get_int "render_delay" reset = Some 0
         && (let same = T.set_render_rate_json ~rate:(J.int 48000) in
             match J.get "value" same with
             | Some state ->
                 J.get_bool "render_converter_rebuilt" state = Some false
             | None -> false)
         && (let changed = T.set_render_rate_json ~rate:(J.int 44100) in
             match J.get "value" changed with
             | Some state ->
                 J.get_bool "render_converter_rebuilt" state = Some true
                 && J.get_int "render_rate" state = Some 44100
             | None -> false))
     && T.codex_provider_voice_media_root_registry_count = 15);



  check "bundle download over loopback http semantics"
    (let module D =
       P.Codex_provider_plugin_bundle_download_verification_root_semantics
     in
     let module T = P.Codex_provider_plugin_store_bundle_root_semantics in
     let requests = ref [] in
     let respond path =
       match path with
       | "/bundle.tgz" ->
           "HTTP/1.1 200 OK\r\ncontent-length: 12\r\nconnection: \
            close\r\n\r\nBUNDLE-BYTES"
       | "/redirect" ->
           "HTTP/1.1 302 Found\r\nlocation: /bundle.tgz\r\ncontent-length: \
            0\r\nconnection: close\r\n\r\n"
       | "/redirect-ftp" ->
           "HTTP/1.1 302 Found\r\nlocation: \
            ftp://127.0.0.1/bundle.tgz\r\ncontent-length: 0\r\nconnection: \
            close\r\n\r\n"
       | "/missing" ->
           "HTTP/1.1 404 Not Found\r\ncontent-length: 4\r\nconnection: \
            close\r\n\r\nnope"
       | "/big-error" ->
           let body = String.make 9000 'e' in
           Printf.sprintf
             "HTTP/1.1 500 Internal Server Error\r\ncontent-length: \
              %d\r\nconnection: close\r\n\r\n%s"
             (String.length body) body
       | "/large" ->
           let body = String.make 64 'x' in
           Printf.sprintf
             "HTTP/1.1 200 OK\r\ncontent-length: 64\r\nconnection: \
              close\r\n\r\n%s"
             body
       | "/chunked-large" ->
           "HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\nconnection: \
            close\r\n\r\n40\r\n"
           ^ String.make 64 'y' ^ "\r\n0\r\n\r\n"
       | _ ->
           "HTTP/1.1 404 Not Found\r\ncontent-length: 0\r\nconnection: \
            close\r\n\r\n"
     in
     let server = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.setsockopt server Unix.SO_REUSEADDR true;
     Unix.bind server (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
     Unix.listen server 16;
     let port =
       match Unix.getsockname server with
       | Unix.ADDR_INET (_, port) -> port
       | _ -> 0
     in
     let _thread =
       Thread.create
         (fun () ->
           while true do
             let client, _ = Unix.accept server in
             (try
                let buf = Bytes.create 4096 in
                let rec read_head acc =
                  if
                    let rec contains i =
                      i + 4 <= String.length acc
                      && (String.sub acc i 4 = "\r\n\r\n" || contains (i + 1))
                    in
                    contains 0
                  then acc
                  else
                    let n = Unix.read client buf 0 (Bytes.length buf) in
                    if n = 0 then acc
                    else read_head (acc ^ Bytes.sub_string buf 0 n)
                in
                let head = read_head "" in
                let path =
                  match String.split_on_char ' ' head with
                  | _ :: path :: _ -> path
                  | _ -> "/"
                in
                requests := path :: !requests;
                let response = respond path in
                let rec write_all offset =
                  if offset < String.length response then
                    write_all
                      (offset
                       + Unix.write client
                           (Bytes.of_string response) offset
                           (String.length response - offset))
                in
                write_all 0
              with _ -> ());
             (try Unix.close client with _ -> ())
           done)
         ()
     in
     let base = Printf.sprintf "http://127.0.0.1:%d" port in
     let variant_of result =
       match J.get "error" result with
       | Some error -> J.get_string "variant" error
       | None -> None
     in
     let message_of result =
       match J.get "error" result with
       | Some error -> Option.value (J.get_string "message" error) ~default:""
       | None -> ""
     in
     let contains haystack needle =
       let rec go i =
         i + String.length needle <= String.length haystack
         && (String.sub haystack i (String.length needle) = needle
             || go (i + 1))
       in
       go 0
     in
     (* without the debug test env var the loopback http final
        URL is rejected after the download *)
     Unix.putenv "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS" "";
     let rejected =
       D.download_bundle_json ~url:(J.str (base ^ "/bundle.tgz"))
         ~max_bytes:(J.int (1024 * 1024))
     in
     variant_of rejected = Some "UnsupportedBundleDownloadFinalUrl"
     && contains (message_of rejected) "127.0.0.1"
     && (Unix.putenv "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS"
           "1";
         let downloaded =
           D.download_bundle_json ~url:(J.str (base ^ "/bundle.tgz"))
             ~max_bytes:(J.int (1024 * 1024))
         in
         J.get_bool "ok" downloaded = Some true
         && (match J.get "bytes" downloaded with
             | Some bytes ->
                 P.Codex_provider_plugin_archive_reconcile_root_semantics
                 .bytes_of_json bytes
                 = "BUNDLE-BYTES"
             | None -> false)
         && J.get_bool "ok"
              (D.download_bundle_json ~url:(J.str (base ^ "/redirect"))
                 ~max_bytes:(J.int (1024 * 1024)))
            = Some true
         && variant_of
              (D.download_bundle_json
                 ~url:(J.str (base ^ "/redirect-ftp"))
                 ~max_bytes:(J.int (1024 * 1024)))
            = Some "DownloadRequest"
         && (let missing =
               D.download_bundle_json ~url:(J.str (base ^ "/missing"))
                 ~max_bytes:(J.int (1024 * 1024))
             in
             variant_of missing = Some "DownloadStatus"
             && contains (message_of missing) "404 Not Found: nope")
         && (let big_error =
               D.download_bundle_json ~url:(J.str (base ^ "/big-error"))
                 ~max_bytes:(J.int (1024 * 1024))
             in
             variant_of big_error = Some "DownloadStatus"
             && contains (message_of big_error)
                  "[response body truncated after 8192 bytes]")
         && variant_of
              (D.download_bundle_json ~url:(J.str (base ^ "/large"))
                 ~max_bytes:(J.int 16))
            = Some "DownloadTooLarge"
         && variant_of
              (D.download_bundle_json
                 ~url:(J.str (base ^ "/chunked-large"))
                 ~max_bytes:(J.int 16))
            = Some "DownloadTooLarge"
         && (let bundle =
               J.obj
                 [ ("plugin_id", J.str "demo@openai-curated-remote");
                   ("plugin_version", J.str "3.0.0");
                   ("scope", J.str "Global");
                   ("remote_plugin_id", J.str "remote-demo");
                   ( "bundle_download_url",
                     J.str (base ^ "/bundle.tgz") ) ]
             in
             let result =
               T.download_remote_plugin_bundle_json ~config:(J.obj [])
                 ~auth:J.Null ~bundle
             in
             J.get_bool "ok" result = Some true
             && (match J.get "verification" result with
                 | Some verification ->
                     J.get_string "verification" verification
                     = Some "not_required"
                 | None -> false))
         && D.codex_provider_plugin_bundle_download_verification_root_registry_count
            = 16));
  check "archive verification rsa and signing key cache semantics"
    (let module D =
       P.Codex_provider_plugin_bundle_download_verification_root_semantics
     in
     let spki =
       "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAzp88gqX1pX5B6QB9oj4aSiQ+2Jqic694IYxsiXxiqll4JUeM4IirKJqPlwqzLr8Kx7VPB9ha8H5GLb7DmzLyXO8LOgSewCku9m6nVC7NRVnfdLHAbkoYbgr+8xW8yA/H6lRqDlkd+hMKWIbMW/drmp/BIj/gUg9rlsBwIG6Go739dzLmxRyReCO9MHbekiIppk3u+uF6NFfCh4EDjUFT6JgTGFwL1Oh16XrYLm0OtJjJNj/rQ7mDoO8AWlC424aMp9fhsakc2AHQ/JxJJ7hhAy/HXtSdXAQnTnmhr8uGKJfirrAe5D7pkSiK9LdZXZZcQVDCDtGjNLyAqZ/cQrYyoQIDAQAB"
     in
     let signature =
       "dak3P/QadjVJZX1cWJNAGJytyY2n5R7HKC0OpNcHozCfYqg44XOXV6m/4EWz4k9tRVZhvbwaXQuJuMQ4u9xWdhUzNTeRX+Br7xTFY9s5blc2jBG5e2En1LeZZt7DFv5VxAysOoMPwEtrjNqubklPWM/k2QNHKJifoUm8ASYXb+qIMb+WTWtV/jtlAAwi2FTgyc33y2nWQfj4R/nRgjlD5SOttHpIzDgTVxZuVLQThqSfSyKodOJwC9HjEzBbHrQ9+DcM3fX9jrkAOR3nLU7rX7JRNzAWcc0PPpcp0htRHT5qI/TGjvZiWDVxiUminjcYKHGKHVjEaPftozLPvykqYw=="
     in
     let archive_bytes = "occx round15 archive bytes for rsa verification" in
     let sha256 =
       "be6cd0d48cdc409fb6ec88f98dfdeac9a5157e6b4aa548708f9e695da4cfcd3d"
     in
     let key_hits = ref 0 in
     let server = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.setsockopt server Unix.SO_REUSEADDR true;
     Unix.bind server (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
     Unix.listen server 16;
     let port =
       match Unix.getsockname server with
       | Unix.ADDR_INET (_, port) -> port
       | _ -> 0
     in
     let _thread =
       Thread.create
         (fun () ->
           while true do
             let client, _ = Unix.accept server in
             (try
                let buf = Bytes.create 8192 in
                let rec read_head acc =
                  if
                    let rec contains i =
                      i + 4 <= String.length acc
                      && (String.sub acc i 4 = "\r\n\r\n" || contains (i + 1))
                    in
                    contains 0
                  then acc
                  else
                    let n = Unix.read client buf 0 (Bytes.length buf) in
                    if n = 0 then acc
                    else read_head (acc ^ Bytes.sub_string buf 0 n)
                in
                let head = read_head "" in
                incr key_hits;
                let eval_scope =
                  let rec contains i =
                    i + 11 <= String.length head
                    && (String.sub head i 11 = "Bearer eval"
                        || contains (i + 1))
                  in
                  contains 0
                in
                let key_json purpose =
                  Printf.sprintf
                    "{\"key_id\":\"k1\",\"purpose\":\"%s\",\"algorithm\":\"RSA_PKCS1_SHA256\",\"public_key_spki_der_base64\":\"%s\"}"
                    purpose spki
                in
                let body =
                  if eval_scope then
                    Printf.sprintf
                      "{\"keys\":[],\"eval_keys\":[%s],\"cache_ttl_seconds\":3600}"
                      (key_json "PLUGIN_RELEASE_ARCHIVE_SIGNING")
                  else
                    Printf.sprintf
                      "{\"keys\":[%s],\"cache_ttl_seconds\":3600}"
                      (key_json "PLUGIN_RELEASE_ARCHIVE_SIGNING")
                in
                let response =
                  Printf.sprintf
                    "HTTP/1.1 200 OK\r\ncontent-type: \
                     application/json\r\ncontent-length: \
                     %d\r\nconnection: close\r\n\r\n%s"
                    (String.length body) body
                in
                let rec write_all offset =
                  if offset < String.length response then
                    write_all
                      (offset
                       + Unix.write client
                           (Bytes.of_string response) offset
                           (String.length response - offset))
                in
                write_all 0
              with _ -> ());
             (try Unix.close client with _ -> ())
           done)
         ()
     in
     let base = Printf.sprintf "http://127.0.0.1:%d" port in
     let config = J.obj [ ("chatgpt_base_url", J.str base) ] in
     let auth token =
       J.obj
         [ ("present", J.bool true);
           ("uses_codex_backend", J.bool true);
           ( "auth_headers",
             J.obj [ ("authorization", J.str ("Bearer " ^ token)) ] ) ]
     in
     let bundle_with_signing signing =
       J.obj
         [ ("plugin_id", J.str "demo@openai-curated-remote");
           ("plugin_version", J.str "3.0.0");
           ("scope", J.str "Global");
           ("id", J.str "release-1");
           ("signing", signing) ]
     in
     let signing ?(sha = sha256) ?(sig_ = signature) ?(key_id = "k1")
         ?(algorithm = "RSA_PKCS1_SHA256") () =
       J.obj
         [ ("sha256", J.str sha);
           ("signature", J.str sig_);
           ("key_id", J.str key_id);
           ("algorithm", J.str algorithm) ]
     in
     let verify ~auth ~bundle ~bytes =
       D.verify_archive_json ~config ~auth ~bundle ~bytes:(J.str bytes)
     in
     let variant_of result =
       match J.get "error" result with
       | Some error -> J.get_string "variant" error
       | None -> None
     in
     let verified =
       verify ~auth:(auth "main") ~bundle:(bundle_with_signing (signing ()))
         ~bytes:archive_bytes
     in
     J.get_bool "ok" verified = Some true
     && (match J.get "verification" verified with
         | Some verification ->
             J.get_string "verification" verification = Some "verified"
             && J.get_string "scope" verification = Some "marketplace"
         | None -> false)
     && !key_hits = 1
     && (let again =
           verify ~auth:(auth "main")
             ~bundle:(bundle_with_signing (signing ()))
             ~bytes:archive_bytes
         in
         J.get_bool "ok" again = Some true && !key_hits = 1)
     && variant_of
          (verify ~auth:(auth "main")
             ~bundle:(bundle_with_signing (signing ()))
             ~bytes:"tampered")
        = Some "DigestMismatch"
     && variant_of
          (verify ~auth:(auth "main")
             ~bundle:
               (bundle_with_signing
                  (signing ~sig_:("e" ^ String.sub signature 1
                                        (String.length signature - 1))
                     ()))
             ~bytes:archive_bytes)
        = Some "SignatureMismatch"
     && variant_of
          (verify ~auth:(auth "main")
             ~bundle:(bundle_with_signing (signing ~key_id:"unknown" ()))
             ~bytes:archive_bytes)
        = Some "UnknownSigningKey"
     && variant_of
          (verify ~auth:(auth "eval")
             ~bundle:(bundle_with_signing (signing ()))
             ~bytes:archive_bytes)
        = Some "UnsupportedKeyPurpose"
     && variant_of
          (verify ~auth:J.Null
             ~bundle:(bundle_with_signing (signing ()))
             ~bytes:archive_bytes)
        = Some "AuthenticationRequired"
     && (let absent =
           verify ~auth:J.Null
             ~bundle:(J.obj [ ("scope", J.str "Workspace") ])
             ~bytes:archive_bytes
         in
         match J.get "verification" absent with
         | Some verification ->
             J.get_string "verification" verification = Some "not_required"
             && J.get_string "scope" verification = Some "workspace"
         | None -> false)
     && variant_of
          (verify ~auth:(auth "main")
             ~bundle:
               (bundle_with_signing
                  (J.obj [ ("sha256", J.int 1) ]))
             ~bytes:archive_bytes)
        = Some "MalformedMetadata"
     && variant_of
          (verify ~auth:(auth "main")
             ~bundle:
               (bundle_with_signing (signing ~algorithm:"ED25519" ()))
             ~bytes:archive_bytes)
        = Some "UnsupportedArchiveAlgorithm"
     && variant_of
          (verify ~auth:(auth "main")
             ~bundle:
               (bundle_with_signing
                  (signing ~sha:(String.uppercase_ascii sha256) ()))
             ~bytes:archive_bytes)
        = Some "MalformedMetadata");
  check "archive download metadata telemetry and bignum semantics"
    (let module D =
       P.Codex_provider_plugin_bundle_download_verification_root_semantics
     in
     let parsed =
       D.archive_download_parse_json
         ~download:
           (J.obj
              [ ("bundle_download_url", J.str "https://cdn.example/x.tgz");
                ("bundle_size_bytes", J.int 0);
                ("bundle_download_error", J.str "unsigned_blocked");
                ("id", J.str "");
                ( "signing",
                  J.obj
                    [ ("sha256", J.str "aa");
                      ("signature", J.str "c2ln");
                      ("key_id", J.str "k1");
                      ("algorithm", J.str "RSA_PKCS1_SHA256") ] ) ])
     in
     (match J.get "serialized" parsed with
      | Some (J.Obj fields) ->
          List.map fst fields = [ "bundle_download_url" ]
      | _ -> false)
     && J.get "bundle_size_bytes" parsed = Some J.Null
     && J.get_string "bundle_download_error" parsed
        = Some "unsigned_blocked"
     && J.get "release_id" parsed = Some J.Null
     && (match J.get "debug" parsed with
         | Some debug ->
             J.get_string "signing" debug = Some "SigningMetadata { .. }"
         | None -> false)
     && (let installed =
           D.telemetry_json ~kind:(J.str "installed")
             ~value:(J.str "verified") ~plugin_release_id:J.Null
         in
         J.get_string "archive_verification" installed = Some "verified")
     && (let missing =
           D.telemetry_json ~kind:(J.str "missing_download_url")
             ~value:(J.str "url_unavailable")
             ~plugin_release_id:(J.str "release-9")
         in
         J.get_string "failure_reason" missing = Some "url_unavailable"
         && J.get_string "plugin_release_id" missing = Some "release-9")
     && (let failed =
           D.telemetry_json ~kind:(J.str "archive_failed")
             ~value:(J.str "signature_mismatch")
             ~plugin_release_id:(J.str "release-9")
         in
         J.get_string "error_type" failed
         = Some "remote_bundle_archive_verification"
         && J.get_string "sub_error_type" failed
            = Some "signature_mismatch")
     && (let a = D.bigint_of_bytes "\x01\x00\x00\x00\x00\x00\x00\x00\x00" in
         let b = D.bigint_of_bytes "\x0f\xff\xff\xff" in
         let q, r = D.bigint_divmod a b in
         D.bigint_to_bytes q 8 = "\x00\x00\x00\x10\x00\x00\x01\x00"
         && D.bigint_to_bytes r 4 = "\x00\x00\x01\x00")
     && (let modexp =
           D.bigint_modexp (D.bigint_of_bytes "\x04")
             (D.bigint_of_bytes "\x0d") (D.bigint_of_bytes "\x01\xf1")
         in
         D.bigint_to_bytes modexp 2 = "\x01\xbd"));

  check "voice helper real process exchange semantics"
    (let module H = P.Codex_provider_voice_helper_process_root_semantics in
     let module V = P.Codex_provider_voice_media_root_semantics in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-voice-helper-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     let write path contents =
       mkdirs (Filename.dirname path);
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let read path =
       let ic = open_in_bin path in
       let contents = really_input_string ic (in_channel_length ic) in
       close_in ic;
       contents
     in
     let contains haystack needle =
       let rec go i =
         i + String.length needle <= String.length haystack
         && (String.sub haystack i (String.length needle) = needle
             || go (i + 1))
       in
       go 0
     in
     (* Real helper: an OCaml program speaking the framed
        protocol; modes ride the Hello build_commit.  It dumps
        env keys + cwd (never values) and request type names. *)
     let helper_source =
       {|
let contains s n =
  let rec go i =
    i + String.length n <= String.length s
    && (String.sub s i (String.length n) = n || go (i + 1))
  in go 0
let mode = ref "normal"
let send payload =
  let len = String.length payload in
  let header = Bytes.create 4 in
  Bytes.set header 0 (Char.chr ((len lsr 24) land 0xff));
  Bytes.set header 1 (Char.chr ((len lsr 16) land 0xff));
  Bytes.set header 2 (Char.chr ((len lsr 8) land 0xff));
  Bytes.set header 3 (Char.chr (len land 0xff));
  ignore (Unix.write Unix.stdout header 0 4);
  ignore (Unix.write Unix.stdout (Bytes.of_string payload) 0 len)
let read_exact n =
  let buf = Bytes.create n in
  let rec go off =
    if off < n then
      let count = Unix.read Unix.stdin buf off (n - off) in
      if count = 0 then raise End_of_file;
      go (off + count)
  in
  go 0; Bytes.to_string buf
let dump () =
  let oc = open_out "env-dump.txt" in
  output_string oc (Sys.getcwd () ^ "\n");
  Array.iter
    (fun entry ->
      match String.index_opt entry '=' with
      | Some i -> output_string oc (String.sub entry 0 i ^ "\n")
      | None -> ())
    (Unix.environment ());
  close_out oc
let log_type payload =
  let oc = open_out_gen [ Open_append; Open_creat ] 0o644 "requests.txt" in
  List.iter
    (fun name ->
      if contains payload ("\"" ^ name ^ "\"") then
        output_string oc (name ^ "\n"))
    [ "hello"; "initializeRuntime"; "listDevices"; "setAudioControls";
      "inspectAudio"; "claimVoice"; "startTransport"; "applyAnswer";
      "openDevices"; "close" ];
  close_out oc
let () =
  dump ();
  prerr_string "helper stderr diagnostic must be discarded\n";
  flush stderr;
  try
    while true do
      let header = read_exact 4 in
      let len =
        (Char.code header.[0] lsl 24) lor (Char.code header.[1] lsl 16)
        lor (Char.code header.[2] lsl 8) lor Char.code header.[3]
      in
      let payload = read_exact len in
      log_type payload;
      if contains payload "\"hello\"" then begin
        List.iter
          (fun m -> if contains payload m then mode := m)
          [ "exit-audio-service"; "unexpected"; "slow-claim";
            "close-nonzero"; "timeout-answer" ];
        send "{\"type\":\"ready\"}"
      end
      else if !mode = "exit-audio-service" then exit 27
      else if !mode = "unexpected" then send "{\"type\":\"ready\"}"
      else if contains payload "\"initializeRuntime\"" then
        send "{\"type\":\"runtimeReady\"}"
      else if contains payload "\"listDevices\"" then
        if contains payload "\"output\"" then
          send "{\"type\":\"deviceList\",\"devices\":[{\"name\":\"Speakers\",\"channels\":2,\"isDefault\":true}]}"
        else
          send "{\"type\":\"deviceList\",\"devices\":[{\"name\":\"Mic\",\"channels\":1,\"isDefault\":true},{\"name\":\"Line\",\"channels\":2,\"isDefault\":false}]}"
      else if contains payload "\"setAudioControls\"" then
        send "{\"type\":\"audioControlsApplied\"}"
      else if contains payload "\"inspectAudio\"" then
        send "{\"type\":\"audioState\",\"state\":{\"microphonePeak\":111,\"speakerPeak\":222}}"
      else if contains payload "\"claimVoice\"" then begin
        if !mode = "slow-claim" then Unix.sleepf 2.0;
        send "{\"type\":\"voiceClaimed\"}"
      end
      else if contains payload "\"startTransport\"" then
        send "{\"type\":\"offer\",\"sdp\":\"v=0 synthetic-offer\"}"
      else if contains payload "\"applyAnswer\"" then
        if !mode = "timeout-answer" then begin
          send "{\"type\":\"transportTimedOut\"}";
          Unix.sleepf 30.0
        end
        else send "{\"type\":\"transportReady\"}"
      else if contains payload "\"openDevices\"" then
        send "{\"type\":\"devicesOpened\"}"
      else if contains payload "\"close\"" then begin
        send "{\"type\":\"closed\"}";
        exit (if !mode = "close-nonzero" then 3 else 0)
      end
    done
  with End_of_file -> ()
|}
     in
     let package = Filename.concat root "package" in
     let helper_path =
       Filename.concat package "codex-resources/voice/bin/codex-voice-host"
     in
     mkdirs (Filename.dirname helper_path);
     let source_path = Filename.concat root "helper.ml" in
     write source_path helper_source;
     let compile_status =
       Sys.command
         (Printf.sprintf "ocamlc -o %s unix.cma %s 2>/dev/null"
            (Filename.quote helper_path) (Filename.quote source_path))
     in
     compile_status = 0
     && H.child_environment
          [ ("SystemRoot", "C:\\Windows");
            ("https_proxy", "http://proxy"); ("HOME", "/home/user");
            ("LD_PRELOAD", "loader"); ("PATH", "project");
            ("GST_PLUGIN_PATH", "plugins");
            ("ALSA_PLUGIN_DIR", "untrusted");
            ("OPENAI_API_KEY", "secret") ]
        = [ ("SystemRoot", "C:\\Windows");
            ("https_proxy", "http://proxy"); ("HOME", "/home/user");
            ("GST_PLUGIN_PATH", ""); ("GST_PLUGIN_PATH_1_0", "");
            ("GST_PLUGIN_SYSTEM_PATH", "");
            ("GST_PLUGIN_SYSTEM_PATH_1_0", "");
            ("GST_REGISTRY", "/dev/null"); ("GST_REGISTRY_UPDATE", "no");
            ("GST_REGISTRY_FORK", "no") ]
     && (match
           H.connect ~package_dir:package ~build_commit:"normal"
             ~vars:
               [ ("HOME", "/home/user"); ("OPENAI_API_KEY", "secret");
                 ("LD_PRELOAD", "loader") ]
             ()
         with
         | Error _ -> false
         | Ok host ->
             let ok =
               H.initialize_runtime host = Ok ()
               && (match H.list_devices host P.Codex_webrtc_signaling.Input_device with
                   | Ok [ mic; line ] ->
                       mic.P.Codex_webrtc_signaling.device_name = "Mic"
                       && line.P.Codex_webrtc_signaling.channels = 2
                   | _ -> false)
               && H.set_audio_controls host
                    { P.Codex_webrtc_signaling.microphone_muted = true;
                      speaker_suppressed = false }
                  = Ok ()
               && (match
                     H.begin_audio_controls host
                       { P.Codex_webrtc_signaling.microphone_muted = false;
                         speaker_suppressed = true }
                   with
                   | Ok await_ack -> await_ack () = Ok ()
                   | Error _ -> false)
               && (match H.inspect_audio host with
                   | Ok state ->
                       state.P.Codex_webrtc_signaling.microphone_peak = 111
                       && state.P.Codex_webrtc_signaling.speaker_peak = 222
                   | Error _ -> false)
               && H.open_devices host
                    { P.Codex_webrtc_signaling.microphone = None;
                      speaker = None; channel = None }
                  = Ok ()
               && (match H.start_transport host "/tmp/voice.lock" with
                   | Ok sdp -> sdp = "v=0 synthetic-offer"
                   | Error _ -> false)
               && H.apply_answer host "v=0 synthetic-answer" = Ok ()
               && H.close host = Ok ()
             in
             let env_dump = read (Filename.concat package "env-dump.txt") in
             let requests = read (Filename.concat package "requests.txt") in
             ok
             && contains env_dump (Unix.realpath package)
             && contains env_dump "HOME\n"
             && contains env_dump "GST_REGISTRY\n"
             && not (contains env_dump "OPENAI_API_KEY")
             && not (contains env_dump "LD_PRELOAD")
             && contains requests "hello\n"
             && contains requests "applyAnswer\n"
             && contains requests "close\n")
     && (let link_package = Filename.concat root "link-package" in
         mkdirs (Filename.concat link_package "codex-resources/voice/bin");
         Unix.symlink helper_path
           (Filename.concat link_package
              "codex-resources/voice/bin/codex-voice-host");
         match
           H.connect ~package_dir:link_package ~build_commit:"normal" ()
         with
         | Error error ->
             error.H.message
             = "voice helper must be inside the physical package"
         | Ok host ->
             H.terminate host;
             false)
     && (match
           H.connect ~package_dir:(Filename.concat root "missing")
             ~build_commit:"normal" ()
         with
         | Error error -> error.H.kind = Some "NotFound"
         | Ok host ->
             H.terminate host;
             false)
     && H.codex_provider_voice_helper_process_root_registry_count = 16);
  check "voice helper failure ladders over real processes"
    (let module H = P.Codex_provider_voice_helper_process_root_semantics in
     let module V = P.Codex_provider_voice_media_root_semantics in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-voice-helper-%d" (Unix.getpid ()))
     in
     let package = Filename.concat root "package" in
     let connect_mode mode =
       H.connect ~package_dir:package ~build_commit:mode ()
     in
     (match connect_mode "unexpected" with
      | Error _ -> false
      | Ok host ->
          let result = H.initialize_runtime host in
          H.terminate host;
          (match result with
           | Error error ->
               error.H.message = "unexpected voice helper response"
           | Ok () -> false))
     && (match connect_mode "exit-audio-service" with
         | Error _ -> false
         | Ok host -> (
             match H.initialize_runtime host with
             | Error error ->
                 error.H.kind = Some "UnexpectedEof"
                 && error.H.message = "voice helper output closed"
                 && error.H.exit_code = Some 27
                 && error.H.exit_phase = Some "AudioService"
                 && (match H.close host with Error _ -> true | Ok () -> false)
             | Ok () -> false))
     && (match connect_mode "slow-claim" with
         | Error _ -> false
         | Ok host ->
             let result =
               H.start_transport ~timeout_secs:0.2 host "/tmp/voice.lock"
             in
             H.terminate host;
             (match result with
              | Error error ->
                  error.H.connection = Some H.Voice_in_use
                  && error.H.message
                     = "timed out waiting for voice in another terminal to stop. Try again."
              | Ok _ -> false))
     && (match connect_mode "timeout-answer" with
         | Error _ -> false
         | Ok host -> (
             match H.apply_answer host "v=0 synthetic-answer" with
             | Error error ->
                 error.H.connection = Some H.Negotiation_timed_out
                 && H.has_exited host
             | Ok () -> false))
     && (match connect_mode "close-nonzero" with
         | Error _ -> false
         | Ok host -> (
             match H.close host with
             | Error error ->
                 error.H.message = "voice helper failed during shutdown"
             | Ok () -> false))
     && (ignore
           (V.set_host_state_json
              (J.obj
                 [ ("package_dir", J.str package);
                   ("build_commit", J.str "normal") ]));
         J.get_bool "ok" (V.initialize_runtime_json ()) = Some true
         && (let devices = V.list_devices_json ~kind:(J.str "output") in
             match J.get "value" devices with
             | Some value -> (
                 match J.get "devices" value with
                 | Some (J.Arr [ device ]) ->
                     J.get_string "name" device = Some "Speakers"
                 | _ -> false)
             | None -> false)
         && J.get_bool "ok"
              (V.set_audio_controls_json
                 ~controls:
                   (J.obj
                      [ ("microphoneMuted", J.bool true);
                        ("speakerSuppressed", J.bool false) ]))
            = Some true
         && J.get_bool "ok"
              (H.close_json
                 ~state:
                   (J.obj
                      [ ("package_dir", J.str package);
                        ("build_commit", J.str "normal") ]))
            = Some true)
     && (let env_keys =
           H.child_environment_json
             ~vars:
               (J.obj
                  [ ("HOME", J.str "/home/user");
                    ("OPENAI_API_KEY", J.str "secret") ])
         in
         match J.get "value" env_keys with
         | Some value -> (
             match J.get "keys" value with
             | Some (J.Arr keys) ->
                 List.mem (J.str "HOME") keys
                 && not (List.mem (J.str "OPENAI_API_KEY") keys)
             | _ -> false)
         | None -> false));

  check "analytics queue delivery real http semantics"
    (let module Q =
       P.Codex_provider_analytics_queue_delivery_root_semantics
     in
     let module A = P.Codex_provider_analytics_client_root_semantics in
     (* Loopback server: records requests, status by marker in body. *)
     let requests = ref [] in
     let requests_mutex = Mutex.create () in
     let server = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.setsockopt server Unix.SO_REUSEADDR true;
     Unix.bind server (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
     Unix.listen server 16;
     let port =
       match Unix.getsockname server with
       | Unix.ADDR_INET (_, port) -> port
       | _ -> 0
     in
     let contains haystack needle =
       let rec go i =
         i + String.length needle <= String.length haystack
         && (String.sub haystack i (String.length needle) = needle
             || go (i + 1))
       in
       go 0
     in
     let serve () =
       let rec loop () =
         let client_fd, _ = Unix.accept server in
         let buffer = Buffer.create 4096 in
         let chunk = Bytes.create 4096 in
         let rec read_more () =
           let text = Buffer.contents buffer in
           let header_end =
             let rec find i =
               if i + 4 <= String.length text then
                 if String.sub text i 4 = "\r\n\r\n" then Some i
                 else find (i + 1)
               else None
             in
             find 0
           in
           match header_end with
           | Some index ->
               let head = String.sub text 0 index in
               let content_length =
                 String.split_on_char '\n' head
                 |> List.find_map (fun line ->
                        let line = String.lowercase_ascii line in
                        if
                          String.length line > 15
                          && String.sub line 0 15 = "content-length:"
                        then
                          int_of_string_opt
                            (String.trim
                               (String.sub line 15
                                  (String.length line - 15)))
                        else None)
                 |> Option.value ~default:0
               in
               if String.length text - (index + 4) >= content_length then
                 text
               else begin
                 let count = Unix.read client_fd chunk 0 4096 in
                 if count = 0 then text
                 else begin
                   Buffer.add_subbytes buffer chunk 0 count;
                   read_more ()
                 end
               end
           | None ->
               let count = Unix.read client_fd chunk 0 4096 in
               if count = 0 then Buffer.contents buffer
               else begin
                 Buffer.add_subbytes buffer chunk 0 count;
                 read_more ()
               end
         in
         let request = read_more () in
         Mutex.lock requests_mutex;
         requests := request :: !requests;
         Mutex.unlock requests_mutex;
         let status =
           if contains request "marker-500" then "500 Internal Server Error"
           else if contains request "marker-404" then "404 Not Found"
           else "200 OK"
         in
         let response =
           Printf.sprintf
             "HTTP/1.1 %s\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}"
             status
         in
         ignore
           (Unix.write client_fd (Bytes.of_string response) 0
              (String.length response));
         Unix.close client_fd;
         loop ()
       in
       try loop () with _ -> ()
     in
     ignore (Thread.create serve ());
     let snapshot () =
       Mutex.lock requests_mutex;
       let current = List.rev !requests in
       Mutex.unlock requests_mutex;
       current
     in
     let event event_type params =
       J.obj
         [ ("event_type", J.str event_type); ("event_params", params) ]
     in
     let backend_auth =
       { Q.is_api_key_auth = false;
         uses_codex_backend = true;
         is_fedramp_account = false;
         apply_auth_headers =
           (fun headers -> Ok (("authorization", "Bearer test") :: headers)) }
     in
     let sink = Q.make_log_sink () in
     let base_url =
       A.Base_configured
         (Printf.sprintf "http://127.0.0.1:%d/backend-api/" port)
     in
     (* Product attribution + isolated split + flush barrier. *)
     let client =
       Q.new_client sink ~auth_manager:(fun () -> Some backend_auth)
         ~base_url ~analytics_enabled:None
     in
     Q.update_thread_product_sku client ~thread_id:"thread-1"
       ~product_sku:(Some "sku-one");
     let turn =
       event "codex_turn_event"
         (J.obj [ ("thread_id", J.str "thread-1") ])
     in
     let isolated =
       event "codex_accepted_line_fingerprints"
         (J.obj [ ("thread_id", J.str "thread-1") ])
     in
     let other =
       event "codex_turn_event"
         (J.obj [ ("thread_id", J.str "thread-2") ])
     in
     ignore
       (Q.record_fact client
          (J.obj [ ("events", J.arr [ turn; isolated; other ]) ]));
     let flushed = Q.flush client in
     Q.close_client client;
     let first = snapshot () in
     (* api-key retain + org/project allowlist + failure reasons. *)
     let api_key_auth =
       { backend_auth with is_api_key_auth = true; uses_codex_backend = false }
     in
     let sink2 = Q.make_log_sink () in
     let client2 =
       Q.new_with_runtime sink2
         ~auth_manager:(fun () -> Some api_key_auth) ~base_url
         ~analytics_enabled:None ~runtime_auth:None
         ~api_key_headers:
           [ ("OpenAI-Organization", "org-1");
             ("openai-project", "proj-1");
             ("x-gateway-secret", "must-not-cross") ]
     in
     let plugin_used =
       event "codex_plugin_used"
         (J.obj
            [ ("thread_id", J.str "thread-1");
              ( "plugin",
                J.obj [ ("plugin_id", J.str "plugin@market") ] ) ])
     in
     let plugin_no_id =
       event "codex_plugin_used"
         (J.obj
            [ ("thread_id", J.str "thread-1");
              ("plugin", J.obj [ ("plugin_id", J.Null) ]) ])
     in
     ignore
       (Q.record_fact client2
          (J.obj [ ("events", J.arr [ plugin_used; plugin_no_id; turn ]) ]));
     ignore (Q.flush client2);
     ignore
       (Q.record_fact client2
          (J.obj
             [ ( "events",
                 J.arr
                   [ event "codex_plugin_used"
                       (J.obj
                          [ ("marker", J.str "marker-500");
                            ( "plugin",
                              J.obj
                                [ ("plugin_id", J.str "plugin@market") ] )
                          ]) ] ) ]));
     ignore (Q.flush client2);
     Q.close_client client2;
     let all = snapshot () in
     let logs2 = String.concat "\n" (Q.log_lines sink2) in
     (* Host transport: Handled suppresses HTTP, Http retains. *)
     let published = ref [] in
     let transport =
       { Q.selects = (fun event_type -> event_type = "codex_turn_event");
         publish =
           (fun transport_event ->
             published := transport_event :: !published;
             if
               contains
                 (J.to_string transport_event.Q.transport_payload)
                 "handled-marker"
             then Q.Delivery_handled
             else Q.Delivery_http) }
     in
     let sink3 = Q.make_log_sink () in
     let client3 =
       Q.new_with_event_transport sink3
         ~auth_manager:(fun () -> Some backend_auth) ~base_url
         ~analytics_enabled:None ~event_transport:transport
     in
     ignore
       (Q.record_fact client3
          (J.obj
             [ ( "events",
                 J.arr
                   [ event "codex_turn_event"
                       (J.obj
                          [ ("thread_id", J.str "thread-9");
                            ("marker", J.str "handled-marker") ]);
                     event "codex_turn_event"
                       (J.obj [ ("thread_id", J.str "thread-9") ]) ] )
             ]));
     ignore (Q.flush client3);
     Q.close_client client3;
     let after_transport = snapshot () in
     (* Runtime-auth gates: slot missing and resolution error. *)
     let sink4 = Q.make_log_sink () in
     let client4 =
       Q.new_with_runtime sink4
         ~auth_manager:(fun () -> Some backend_auth)
         ~base_url:A.Base_default ~analytics_enabled:None
         ~runtime_auth:
           (Some
              { Q.slot_initialized = (fun () -> false);
                apply_runtime_headers = (fun headers -> Ok headers) })
         ~api_key_headers:[]
     in
     ignore (Q.record_fact client4 (J.obj [ ("events", J.arr [ turn ]) ]));
     ignore (Q.flush client4);
     Q.close_client client4;
     flushed
     && List.length first = 3
     && List.exists
          (fun request ->
            contains request
              "POST /backend-api/codex/analytics-events/events"
            && contains request "X-OpenAI-Product-Sku: sku-one"
            && contains request "authorization: Bearer test"
            && contains request "application/json")
          first
     && List.exists
          (fun request ->
            contains request "codex_accepted_line_fingerprints"
            && not (contains request "codex_turn_event"))
          first
     && List.length all = 5
     && List.exists
          (fun request ->
            contains request "openai-organization: org-1"
            && contains request "openai-project: proj-1"
            && not (contains request "must-not-cross")
            && contains request "plugin@market")
          all
     && contains logs2 "\"reason\":\"5xx\""
     && List.length !published = 2
     && List.length after_transport = 6
     && List.exists
          (fun line ->
            line
            = "runtime authentication has not been initialized for events")
          (Q.log_lines sink4)
     && Q.codex_provider_analytics_queue_delivery_root_registry_count = 34);
  check "analytics queue capture dedupe git probe semantics"
    (let module Q =
       P.Codex_provider_analytics_queue_delivery_root_semantics
     in
     let module A = P.Codex_provider_analytics_client_root_semantics in
     let root =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-provider-analytics-r17-%d" (Unix.getpid ()))
     in
     let mkdirs path =
       let rec go p =
         if p <> "/" && p <> "." && not (Sys.file_exists p) then begin
           go (Filename.dirname p);
           Unix.mkdir p 0o755
         end
       in
       go path
     in
     ignore (Sys.command (Printf.sprintf "rm -rf %s" (Filename.quote root)));
     mkdirs root;
     let read path =
       let channel = open_in_bin path in
       let contents = really_input_string channel (in_channel_length channel) in
       close_in channel;
       contents
     in
     let contains haystack needle =
       let rec go i =
         i + String.length needle <= String.length haystack
         && (String.sub haystack i (String.length needle) = needle
             || go (i + 1))
       in
       go 0
     in
     let event =
       J.obj
         [ ("event_type", J.str "codex_turn_event");
           ("event_params", J.obj [ ("thread_id", J.str "thread-1") ]) ]
     in
     let auth =
       { Q.is_api_key_auth = false;
         uses_codex_backend = true;
         is_fedramp_account = false;
         apply_auth_headers = (fun headers -> Ok headers) }
     in
     (* Capture file: debug arm appends 0o600 lines, network off;
        initialize failure still captures (destination kept). *)
     let capture_path = Filename.concat root "capture.jsonl" in
     Unix.putenv Q.capture_file_env_var capture_path;
     let sink = Q.make_log_sink () in
     let client =
       Q.new_client ~debug_assertions:true sink
         ~auth_manager:(fun () -> Some auth)
         ~base_url:(A.Base_configured "http://127.0.0.1:1/backend-api/")
         ~analytics_enabled:None
     in
     ignore (Q.record_fact client (J.obj [ ("events", J.arr [ event ]) ]));
     ignore (Q.record_fact client (J.obj [ ("events", J.arr [ event ]) ]));
     let flushed = Q.flush client in
     Q.close_client client;
     let capture_contents = read capture_path in
     let capture_mode = (Unix.stat capture_path).Unix.st_perm land 0o777 in
     Unix.putenv Q.capture_file_env_var
       (Filename.concat root "missing-dir/capture.jsonl");
     let sink_bad = Q.make_log_sink () in
     let client_bad =
       Q.new_client ~debug_assertions:true sink_bad
         ~auth_manager:(fun () -> Some auth)
         ~base_url:(A.Base_configured "http://127.0.0.1:1/backend-api/")
         ~analytics_enabled:None
     in
     ignore (Q.record_fact client_bad (J.obj [ ("events", J.arr [ event ]) ]));
     ignore (Q.flush client_bad);
     Q.close_client client_bad;
     Unix.putenv Q.capture_file_env_var "";
     (* Release arm ignores the capture env var. *)
     Unix.putenv Q.capture_file_env_var capture_path;
     let release_destination =
       Q.destination_from_base_url (Q.make_log_sink ()) A.Base_default []
         ~debug_assertions:false
     in
     Unix.putenv Q.capture_file_env_var "";
     (* Dedupe + queue-full drop + generation bump. *)
     let sink2 = Q.make_log_sink () in
     let blocked = ref true in
     let reducer =
       { Q.default_reducer with
         ingest =
           (fun _fact ->
             while !blocked do
               Thread.delay 0.005
             done;
             []) }
     in
     let client2 =
       Q.new_client ~reducer sink2 ~auth_manager:(fun () -> Some auth)
         ~base_url:(A.Base_configured "http://127.0.0.1:1/backend-api/")
         ~analytics_enabled:None
     in
     let queue = Option.get client2.Q.queue in
     let dedupe_ok =
       Q.should_enqueue_app_used queue ~turn_id:"turn-1"
         ~connector_id:(Some "app-1")
       && not
            (Q.should_enqueue_app_used queue ~turn_id:"turn-1"
               ~connector_id:(Some "app-1"))
       && Q.should_enqueue_app_used queue ~turn_id:"turn-1"
            ~connector_id:None
       && Q.should_enqueue_plugin_used queue ~turn_id:"turn-1"
            ~plugin_id:(Some "plugin@market") ~remote_plugin_id:None
       && not
            (Q.should_enqueue_plugin_used queue ~turn_id:"turn-1"
               ~plugin_id:None ~remote_plugin_id:(Some "plugin@market"))
       && Q.should_enqueue_plugin_used queue ~turn_id:"turn-1"
            ~plugin_id:None ~remote_plugin_id:None
     in
     ignore (Q.record_fact client2 (J.obj [ ("events", J.arr [ event ]) ]));
     Thread.delay 0.05;
     let accepted = ref 0 in
     for _ = 1 to 300 do
       if Q.record_fact client2 (J.obj [ ("events", J.arr [ event ]) ]) then
         incr accepted
     done;
     let generation_before = Q.queue_generation queue in
     Q.update_thread_product_sku client2 ~thread_id:"thread-1"
       ~product_sku:(Some "sku-late");
     let generation_after = Q.queue_generation queue in
     blocked := false;
     let flushed2 = Q.flush client2 in
     Q.close_client client2;
     let logs2 = String.concat "\n" (Q.log_lines sink2) in
     (* Disabled client: no queue, flush no-op. *)
     let disabled = Q.disabled (Q.make_log_sink ()) in
     (* Product batches: >16 products drops attribution only. *)
     let tp = Q.make_thread_products () in
     for i = 1 to 17 do
       Q.thread_products_register tp
         (Printf.sprintf "thread-%d" i)
         (Some (Printf.sprintf "sku-%d" i))
     done;
     let many_events =
       List.init 17 (fun i ->
           J.obj
             [ ("event_type", J.str "codex_turn_event");
               ( "event_params",
                 J.obj
                   [ ( "thread_id",
                       J.str (Printf.sprintf "thread-%d" (i + 1)) ) ] )
             ])
     in
     let batches = Q.product_event_batches many_events tp in
     (* Git probe over a real repo, incl. insteadOf rewrite and
        credential stripping; non-repo is None. *)
     let repo = Filename.concat root "repo" in
     mkdirs repo;
     let git args =
       Sys.command
         (Printf.sprintf "git -C %s %s >/dev/null 2>&1"
            (Filename.quote repo) args)
     in
     ignore (git "init -q");
     ignore
       (git
          "remote add origin https://user:secret@example.invalid/org/repo.git");
     ignore (git "remote add upstream git@example.invalid:org/other.git");
     let hash = Q.accepted_line_repo_hash_for_cwd repo in
     let expected =
       A.accepted_line_repo_hash_of_remotes
         [ ("origin", "https://example.invalid/org/repo.git");
           ("upstream", "git@example.invalid:org/other.git") ]
     in
     ignore
       (git "remote set-url origin https://mirror.invalid/org/repo.git");
     (* insteadOf rides GIT_CONFIG_GLOBAL: the local config
        writer in this environment strips url.* keys. *)
     let global_config = Filename.concat root "global-gitconfig" in
     let channel = open_out global_config in
     output_string channel
       "[url \"https://example.invalid/\"]\n\tinsteadOf = https://mirror.invalid/\n";
     close_out channel;
     Unix.putenv "GIT_CONFIG_GLOBAL" global_config;
     let rewritten_hash = Q.accepted_line_repo_hash_for_cwd repo in
     Unix.putenv "GIT_CONFIG_GLOBAL" "";
     let metadata = Q.current_runtime_metadata () in
     flushed
     && capture_mode = 0o600
     && contains capture_contents "\"events\""
     && List.length (String.split_on_char '\n' capture_contents) = 3
     && List.exists
          (fun line ->
            contains line
              "failed to initialize analytics event capture; network \
               delivery remains disabled")
          (Q.log_lines sink_bad)
     && (match release_destination with
         | A.Destination_http _ -> true
         | A.Destination_capture_file _ -> false)
     && dedupe_ok
     && !accepted = 256
     && generation_after = Int64.succ generation_before
     && flushed2
     && contains logs2 "\"kind\":\"fact\""
     && contains logs2 "\"kind\":\"thread_product\""
     && contains logs2 "\"reason\":\"full\""
     && not (Q.is_enabled disabled)
     && Q.flush disabled
     && (match batches with
         | [ (None, events) ] -> List.length events = 17
         | _ -> false)
     && hash = expected
     && rewritten_hash = expected
     && Q.accepted_line_repo_hash_for_cwd root = None
     && J.get_string "runtime_os_version" metadata <> Some ""
     && J.get_string "runtime_os_version" metadata <> None);


  (* --- round 18: analytics reducer root supply --- *)
  check "provider round18 reducer context voice direct arms"
    (let module R = P.Codex_provider_analytics_reducer_root_semantics in
     let r = R.create ~originator:"codex_cli_rs" () in
     let fact fields = J.obj fields in
     let custom name input =
       R.ingest r
         (fact [ ("fact", J.str "Custom"); ("custom", J.str name);
                 ("input", input) ])
     in
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "Initialize"); ("connection_id", J.int 7);
               ( "params",
                 J.obj
                   [ ( "clientInfo",
                       J.obj [ ("name", J.str "cli"); ("version", J.str "1") ] );
                     ( "capabilities",
                       J.obj [ ("experimentalApi", J.bool true) ] ) ] );
               ("product_client_id", J.str "codex_cli_rs");
               ( "runtime",
                 J.obj [ ("codex_rs_version", J.str "0") ] );
               ("rpc_transport", J.str "stdio") ]));
     (* MCP refresh before thread context: queued, then flushed
        by the subagent registration that supplies metadata. *)
     let queued =
       custom "McpRuntimeRefresh"
         (J.obj
            [ ("thread_id", J.str "child"); ("reasons", J.arr []);
              ("occurred_at_ms", J.int 5) ])
     in
     (* Parent lineage first (no client info: event withheld),
        then child inherits the parent connection lazily. *)
     let parent_events =
       custom "SubAgentThreadStarted"
         (J.obj
            [ ("thread_id", J.str "parent"); ("session_id", J.str "s0");
              ("product_client_id", J.str "parent_originator");
              ("thread_source", J.str "user");
              ("initialization_mode", J.str "new");
              ("subagent_source", J.str "review");
              ("parent_thread_id", J.null); ("model", J.str "m");
              ("ephemeral", J.bool false);
              ("forked_from_thread_id", J.null); ("created_at", J.int 1) ])
     in
     (* Give parent a connection via a second registration is not
        upstream; instead child carries parent link and the
        refresh stays queued until context exists.  Register the
        child with client info: initialized event emitted. *)
     let child_events =
       custom "SubAgentThreadStarted"
         (J.obj
            [ ("thread_id", J.str "child"); ("session_id", J.str "s1");
              ("product_client_id", J.str "child_originator");
              ("client_name", J.str "cli"); ("client_version", J.str "1");
              ("thread_source", J.str "subagent");
              ("initialization_mode", J.str "new");
              ("subagent_source", J.str "review");
              ("parent_thread_id", J.str "parent"); ("model", J.str "m");
              ("ephemeral", J.bool false);
              ("forked_from_thread_id", J.null); ("created_at", J.int 2) ])
     in
     (* Voice window: start, handoff queue, close, compaction
        attribution by started_at inside the closed window.
        Child has no connection yet, so compaction drops with
        the verbatim missing-context warning. *)
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "RealtimeSessionStarted");
               ("thread_id", J.str "child");
               ("realtime_session_id", J.str "voice-1");
               ("started_at", J.int 100) ]));
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "RealtimeHandoffRequested");
               ("thread_id", J.str "child") ]));
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "RealtimeSessionClosed");
               ("thread_id", J.str "child"); ("closed_at", J.int 200) ]));
     let dropped =
       custom "Compaction"
         (J.obj
            [ ("thread_id", J.str "child"); ("turn_id", J.str "t1");
              ("started_at", J.int 150) ])
     in
     let logs = String.concat "\n" (R.log_lines r) in
     (* Direct arms: measurements validation, skill dedupe,
        dictation ladder, first plugin inventory. *)
     let measurements =
       custom "PluginMeasurements"
         (J.obj
            [ ("operation", J.str "install");
              ( "rows",
                J.arr
                  [ J.obj
                      [ ("measurement_name", J.str "bytes");
                        ("number_value", J.int 3); ("dimensions", J.arr []) ];
                    J.obj
                      [ ("measurement_name", J.str "Bad");
                        ("number_value", J.int 3); ("dimensions", J.arr []) ];
                    J.obj
                      [ ("measurement_name", J.str "ratio");
                        ("number_value", J.str "nan");
                        ("dimensions", J.arr []) ] ] ) ])
     in
     let tracking =
       J.obj
         [ ("model_slug", J.str "m"); ("thread_id", J.str "child");
           ("turn_id", J.str "t1"); ("product_client_id", J.str "pc") ]
     in
     let skill_input =
       J.obj
         [ ("tracking", tracking);
           ( "invocations",
             J.arr
               [ J.obj
                   [ ("skill_name", J.str "s");
                     ("invocation_type", J.str "implicit");
                     ( "location",
                       J.obj
                         [ ("kind", J.str "resource"); ("id", J.str "res-1");
                           ("scope", J.str "User") ] ) ] ] ) ]
     in
     let skill_first = custom "SkillInvoked" skill_input in
     let skill_second = custom "SkillInvoked" skill_input in
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "Custom"); ("custom", J.str "AcceptedUserInput");
               ("turn_id", J.str "t1"); ("used_dictation", J.bool false) ]));
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "Custom"); ("custom", J.str "AcceptedUserInput");
               ("turn_id", J.str "t1") ]));
     ignore
       (custom "TurnResolvedConfig"
          (J.obj
             [ ("turn_id", J.str "t1"); ("thread_id", J.str "child");
               ("num_input_images", J.int 2);
               ("active_plugin_ids_at_turn_start", J.arr [ J.str "a" ]) ]));
     ignore
       (custom "TurnResolvedConfig"
          (J.obj
             [ ("turn_id", J.str "t1"); ("thread_id", J.str "child");
               ("num_input_images", J.int 2);
               ("active_plugin_ids_at_turn_start", J.arr [ J.str "b" ]) ]));
     let snapshot = R.turn_snapshot r "t1" in
     let resolved = match J.get "resolved_config" snapshot with
       | Some c -> c | None -> J.null in
     queued = [] && parent_events = []
     && List.length child_events = 1
     && J.get_string "event_type" (List.hd child_events)
        = Some "codex_thread_initialized"
     && dropped = []
     && contains logs "dropping compaction analytics event"
     && contains logs "\"missing_context\":\"thread_connection\""
     && List.length measurements = 1
     && List.length skill_first = 1 && skill_second = []
     && J.get_string "dictation" snapshot = Some "unknown"
     && J.get "active_plugin_ids_at_turn_start" resolved
        = Some (J.arr [ J.str "a" ])
     && J.get_string "active_voice_session_id"
          (R.thread_snapshot r "child") = None
     && J.get_int "recent_voice_sessions" (R.thread_snapshot r "child")
        = Some 1);
  check "provider round18 reducer review steer flush eviction"
    (let module R = P.Codex_provider_analytics_reducer_root_semantics in
     let r = R.create ~originator:"codex_cli_rs" () in
     let fact fields = J.obj fields in
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "Initialize"); ("connection_id", J.int 3);
               ( "params",
                 J.obj
                   [ ( "clientInfo",
                       J.obj [ ("name", J.str "cli"); ("version", J.str "1") ] ) ] );
               ("product_client_id", J.str "pc");
               ("runtime", J.obj []); ("rpc_transport", J.str "stdio") ]));
     (* Thread with metadata + connection via subagent arm and a
        parent that owns the connection is not directly
        constructible; use queue adapter + review drop path and
        the steer ladder over a metadata-only thread instead. *)
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "Custom");
               ("custom", J.str "SubAgentThreadStarted");
               ( "input",
                 J.obj
                   [ ("thread_id", J.str "th"); ("session_id", J.str "s");
                     ("product_client_id", J.str "pc");
                     ("thread_source", J.str "user");
                     ("initialization_mode", J.str "new");
                     ("subagent_source", J.str "review");
                     ("parent_thread_id", J.null); ("model", J.str "m");
                     ("ephemeral", J.bool false);
                     ("forked_from_thread_id", J.null);
                     ("created_at", J.int 1) ] ) ]));
     (* Approval request: sandbox-retry prefix -> SandboxDenial;
        negative startedAtMs is rejected outright. *)
     let request started approval =
       fact
         [ ("fact", J.str "ServerRequest"); ("connection_id", J.int 3);
           ( "request",
             J.obj
               [ ("method", J.str "item/commandExecution/requestApproval");
                 ("requestId", J.str "req-1");
                 ( "params",
                   J.obj
                     [ ("threadId", J.str "th"); ("turnId", J.str "tu");
                       ("itemId", J.str "it"); ("kind", J.str "command");
                       ("approvalId", J.str approval);
                       ("startedAtMs", J.int started) ] ) ] ) ]
     in
     ignore (R.ingest r (request (-1) "sandbox-retry:x"));
     let counts_after_bad = R.pending_counts r in
     ignore (R.ingest r (request 1000 "sandbox-retry:x"));
     let counts_after_good = R.pending_counts r in
     (* Response resolves the review; summary records even though
        the event drops for missing thread connection. *)
     let review_events =
       R.ingest r
         (fact
            [ ("fact", J.str "ServerResponse"); ("completed_at_ms", J.int 1600);
              ( "response",
                J.obj
                  [ ("method", J.str "item/commandExecution/requestApproval");
                    ("requestId", J.str "req-1");
                    ( "response",
                      J.obj [ ("decision", J.str "acceptForSession") ] ) ] ) ])
     in
     let summary =
       R.item_review_summary r ~thread_id:"th" ~turn_id:"tu" ~item_id:"it"
     in
     (* Steer request then error response: rejection event drops
        (metadata present, connection present -> actually emits
        because emit_turn_steer_event only needs both). *)
     ignore
       (R.ingest r
          (fact
             [ ("fact", J.str "ClientRequest"); ("connection_id", J.int 3);
               ("request_id", J.str "steer-1");
               ( "request",
                 J.obj
                   [ ("method", J.str "turn/steer");
                     ( "params",
                       J.obj
                         [ ("threadId", J.str "th");
                           ("expectedTurnId", J.str "tu");
                           ( "input",
                             J.arr
                               [ J.obj [ ("type", J.str "image") ];
                                 J.obj [ ("type", J.str "text") ];
                                 J.obj [ ("type", J.str "localImage") ] ] ) ] )
                   ] );
               ("created_at", J.int 42) ]));
     let steer_events =
       R.ingest r
         (fact
            [ ("fact", J.str "ErrorResponse"); ("connection_id", J.int 3);
              ("request_id", J.str "steer-1");
              ( "error_type",
                J.obj
                  [ ("kind", J.str "TurnSteer");
                    ("error", J.str "NoActiveTurn") ] ) ])
     in
     let steer_params =
       match steer_events with
       | [ e ] -> (match J.get "event_params" e with Some p -> p | None -> J.null)
       | _ -> J.null
     in
     (* Tool-event pending queue: correlated waits, flush_thread
        drains only its thread, flush drains the rest. *)
     let tool_event cell =
       J.obj
         [ ("event_type", J.str "codex_tool_item_event");
           ( "event_params",
             J.obj
               [ ("tool_event_type", J.str "model_tool_call");
                 ("cell_id", J.str cell) ] ) ]
     in
     let immediate =
       R.record_tool_event r ~thread_id:"th" ~turn_id:"tu" ~turn_metadata:None
         (J.obj
            [ ("event_type", J.str "codex_tool_item_event");
              ( "event_params",
                J.obj [ ("tool_event_type", J.str "model_tool_call") ] ) ])
         R.Immediate_unless_correlated
     in
     let held =
       R.record_tool_event r ~thread_id:"th" ~turn_id:"tu" ~turn_metadata:None
         (tool_event "c1") R.Immediate_unless_correlated
     in
     ignore
       (R.record_tool_event r ~thread_id:"other" ~turn_id:"tu"
          ~turn_metadata:None (tool_event "c2") R.Await_response);
     let flushed_thread = R.flush_thread r "th" in
     let flushed_rest = R.flush r in
     (* Elicitation dedupe + turn eviction bound. *)
     let elicitation item =
       R.ingest r
         (fact
            [ ("fact", J.str "Custom");
              ("custom", J.str "McpToolCallElicitation");
              ( "input",
                J.obj
                  [ ("thread_id", J.str "th"); ("turn_id", J.str "tu");
                    ("item_id", J.str item);
                    ("elicitation_type", J.str "auth_or_link") ] ) ])
     in
     ignore (elicitation "i1");
     ignore (elicitation "i1");
     let elicitations_before_eviction =
       List.length (R.pending_elicitations r)
     in
     for i = 0 to 257 do
       ignore
         (R.ingest r
            (fact
               [ ("fact", J.str "Custom");
                 ("custom", J.str "AcceptedUserInput");
                 ("turn_id", J.str (Printf.sprintf "evict-%d" i));
                 ("used_dictation", J.bool true) ]))
     done;
     J.get_int "pending_reviews" counts_after_bad = Some 0
     && J.get_int "pending_reviews" counts_after_good = Some 1
     && review_events = []
     && J.get_int "review_count" summary = Some 1
     && J.get_string "final_approval_outcome" summary
        = Some "user_approved_for_session"
     && J.get_string "result" steer_params = Some "rejected"
     && J.get_int "num_input_images" steer_params = Some 2
     && J.get_int "created_at" steer_params = Some 42
     && List.length immediate = 1 && held = []
     && List.length flushed_thread = 1 && List.length flushed_rest = 1
     && elicitations_before_eviction = 1
     && R.turn_snapshot r "evict-0" = J.null
     && R.turn_snapshot r "evict-257" <> J.null);

  (* --- round 19: reducer response/notification supply --- *)
  check "provider round19 reducer response notification tool lifecycle"
    (let module R = P.Codex_provider_analytics_reducer_root_semantics in
     let module N =
       P.Codex_provider_analytics_reducer_notification_root_semantics
     in
     let r = R.create ~originator:"codex_cli_rs" () in
     let fact fields = J.obj fields in
     let ingest fields = N.ingest_full r (fact fields) in
     let notify fields =
       ingest
         [ ("fact", J.str "Notification");
           ("notification", J.obj fields) ]
     in
     let params_of events =
       match events with
       | [ event ] -> (
           match J.get "event_params" event with
           | Some params -> params
           | None -> J.null)
       | _ -> J.null
     in
     ignore
       (ingest
          [ ("fact", J.str "Initialize"); ("connection_id", J.int 7);
            ( "params",
              J.obj
                [ ( "clientInfo",
                    J.obj [ ("name", J.str "cli"); ("version", J.str "1") ] );
                  ("capabilities", J.obj [ ("experimentalApi", J.bool true) ])
                ] );
            ("product_client_id", J.str "codex_cli_rs");
            ("runtime", J.obj [ ("codex_rs_version", J.str "0") ]);
            ("rpc_transport", J.str "stdio") ]);
     let initialized =
       ingest
         [ ("fact", J.str "ClientResponse"); ("connection_id", J.int 7);
           ("request_id", J.str "req-thread");
           ( "response",
             J.obj
               [ ("kind", J.str "ThreadStart");
                 ( "thread",
                   J.obj
                     [ ("id", J.str "th"); ("sessionId", J.str "sess");
                       ("cwd", J.str "/nonexistent-occx-r19");
                       ("ephemeral", J.bool false);
                       ("threadSource", J.str "user");
                       ("parentThreadId", J.null); ("forkedFromId", J.null);
                       ("createdAt", J.int 10) ] );
                 ("model", J.str "m") ] ) ]
     in
     ignore
       (notify
          [ ("kind", J.str "TurnStarted"); ("threadId", J.str "th");
            ( "turn",
              J.obj [ ("id", J.str "tu"); ("startedAt", J.int 100) ] ) ]);
     let command_item =
       J.obj
         [ ("type", J.str "commandExecution"); ("id", J.str "cmd1");
           ("source", J.str "agent"); ("status", J.str "completed");
           ( "commandActions",
             J.arr
               [ J.obj [ ("type", J.str "read") ];
                 J.obj [ ("type", J.str "search") ] ] );
           ("exitCode", J.int 0); ("durationMs", J.int 40);
           ("pluginId", J.str "plug@mk");
           ("scriptPath", J.str "scripts/run.sh") ]
     in
     ignore
       (notify
          [ ("kind", J.str "ItemStarted"); ("threadId", J.str "th");
            ("turnId", J.str "tu"); ("item", command_item);
            ("startedAtMs", J.int 1000) ]);
     let command_events =
       notify
         [ ("kind", J.str "ItemCompleted"); ("threadId", J.str "th");
           ("turnId", J.str "tu"); ("item", command_item);
           ("completedAtMs", J.int 1050) ]
     in
     let command_params = params_of command_events in
     (* CUA: started event, completion, duplicate completion held. *)
     let cua_item =
       J.obj
         [ ("type", J.str "mcpToolCall"); ("id", J.str "cua1");
           ("server", J.str "node_repl"); ("tool", J.str "js");
           ("status", J.str "completed"); ("durationMs", J.int 5) ]
     in
     let cua_started =
       notify
         [ ("kind", J.str "ItemStarted"); ("threadId", J.str "th");
           ("turnId", J.str "tu"); ("item", cua_item);
           ("startedAtMs", J.int 1100) ]
     in
     ignore
       (ingest
          [ ("fact", J.str "Custom");
            ("custom", J.str "McpToolCallElicitation");
            ( "input",
              J.obj
                [ ("thread_id", J.str "th"); ("turn_id", J.str "tu");
                  ("item_id", J.str "cua1");
                  ("elicitation_type", J.str "auth_or_link") ] ) ]);
     let cua_completed =
       notify
         [ ("kind", J.str "ItemCompleted"); ("threadId", J.str "th");
           ("turnId", J.str "tu"); ("item", cua_item);
           ("completedAtMs", J.int 1120) ]
     in
     let cua_duplicate =
       notify
         [ ("kind", J.str "ItemCompleted"); ("threadId", J.str "th");
           ("turnId", J.str "tu"); ("item", cua_item);
           ("completedAtMs", J.int 1130) ]
     in
     let guardian =
       notify
         [ ("kind", J.str "ItemGuardianApprovalReviewCompleted");
           ("threadId", J.str "th"); ("turnId", J.str "tu");
           ("startedAtMs", J.int 900); ("completedAtMs", J.int 950);
           ("reviewId", J.str "rev1"); ("targetItemId", J.str "cmd1");
           ("review", J.obj [ ("status", J.str "approved") ]);
           ("action", J.obj [ ("type", J.str "command") ]) ]
     in
     let archived =
       notify
         [ ("kind", J.str "ThreadArchived"); ("threadId", J.str "th") ]
     in
     N.codex_provider_analytics_reducer_notification_root_registry_count = 52
     && List.length initialized = 1
     && J.get_string "initialization_mode" (params_of initialized)
        = Some "new"
     && J.get "is_worktree" (params_of initialized) = Some J.null
     && J.get_string "tool_name" command_params = Some "shell"
     && J.get_string "terminal_status" command_params = Some "completed"
     && J.get_int "duration_ms" command_params = Some 50
     && J.get_int "command_read_action_count" command_params = Some 1
     && J.get_string "script_path" command_params = Some "scripts/run.sh"
     && List.length cua_started = 1
     && J.get_string "event_type" (List.hd cua_started)
        = Some "codex_cua_tool_call_started"
     && J.get_string "elicitation_type" (params_of cua_completed)
        = Some "auth_or_link"
     && cua_duplicate = []
     && J.get_string "subject_kind" (params_of guardian)
        = Some "command_execution"
     && J.get_string "action" (params_of archived) = Some "archived"
     && J.get_int "tool_counts_total" (R.turn_snapshot r "tu") = Some 2);
  check "provider round19 reducer turn event code mode control artifact"
    (let module R = P.Codex_provider_analytics_reducer_root_semantics in
     let module N =
       P.Codex_provider_analytics_reducer_notification_root_semantics
     in
     let r = R.create ~originator:"codex_cli_rs" () in
     let fact fields = J.obj fields in
     let ingest fields = N.ingest_full r (fact fields) in
     let custom name input =
       ingest
         [ ("fact", J.str "Custom"); ("custom", J.str name);
           ("input", input) ]
     in
     let notify fields =
       ingest
         [ ("fact", J.str "Notification");
           ("notification", J.obj fields) ]
     in
     ignore
       (ingest
          [ ("fact", J.str "Initialize"); ("connection_id", J.int 3);
            ( "params",
              J.obj
                [ ( "clientInfo",
                    J.obj [ ("name", J.str "cli"); ("version", J.str "1") ] ) ]
            );
            ("product_client_id", J.str "codex_cli_rs");
            ("runtime", J.obj []); ("rpc_transport", J.str "stdio") ]);
     ignore
       (ingest
          [ ("fact", J.str "ClientResponse"); ("connection_id", J.int 3);
            ("request_id", J.str "r0");
            ( "response",
              J.obj
                [ ("kind", J.str "ThreadStart");
                  ( "thread",
                    J.obj
                      [ ("id", J.str "th"); ("sessionId", J.str "sess");
                        ("cwd", J.str ""); ("ephemeral", J.bool true);
                        ("threadSource", J.str "user");
                        ("createdAt", J.int 1) ] );
                  ("model", J.str "m") ] ) ]);
     ignore
       (ingest
          [ ("fact", J.str "ClientRequest"); ("connection_id", J.int 3);
            ("request_id", J.str "r1");
            ( "request",
              J.obj
                [ ("method", J.str "turn/start");
                  ( "params",
                    J.obj
                      [ ("threadId", J.str "th");
                        ( "input",
                          J.arr
                            [ J.obj [ ("type", J.str "image") ];
                              J.obj [ ("type", J.str "text") ] ] ) ] ) ] ) ]);
     ignore
       (ingest
          [ ("fact", J.str "ClientResponse"); ("connection_id", J.int 3);
            ("request_id", J.str "r1");
            ( "response",
              J.obj
                [ ("kind", J.str "TurnStart");
                  ("turn", J.obj [ ("id", J.str "tu") ]) ] ) ]);
     ignore
       (notify
          [ ("kind", J.str "TurnStarted"); ("threadId", J.str "th");
            ( "turn",
              J.obj [ ("id", J.str "tu"); ("startedAt", J.int 100) ] ) ]);
     ignore
       (custom "TurnResolvedConfig"
          (J.obj
             [ ("turn_id", J.str "tu"); ("thread_id", J.str "th");
               ("num_input_images", J.int 1);
               ("active_plugin_ids_at_turn_start", J.arr []);
               ( "turn_metadata",
                 J.obj
                   [ ("root_turn_id", J.str "tu");
                     ("turn_trigger", J.str "user");
                     ("codex_turn_source", J.null) ] );
               ("submission_type", J.str "default");
               ("ephemeral", J.bool true); ("model", J.str "m");
               ("model_provider", J.str "openai");
               ( "permission_profile",
                 J.obj
                   [ ("kind", J.str "Managed");
                     ("has_full_disk_write_access", J.bool false);
                     ("network_enabled", J.bool false);
                     ("writable_roots_empty", J.bool false) ] );
               ("permission_profile_cwd", J.str "");
               ("reasoning_effort", J.str "high");
               ("reasoning_summary", J.str "None");
               ("service_tier", J.null); ("approval_policy", J.str "on-request");
               ("approvals_reviewer", J.str "user");
               ("guardian_v2_enabled", J.bool false);
               ("multi_agent_version", J.str "v1");
               ("sandbox_network_access", J.bool false);
               ("windows_mxc_opt_out", J.bool false);
               ("collaboration_mode", J.str "Default");
               ("personality", J.str "None"); ("workspace_kind", J.null);
               ("is_first_turn", J.bool true) ]));
     ignore
       (custom "TurnProfile"
          (J.obj
             [ ("turn_id", J.str "tu");
               ( "profile",
                 J.obj
                   [ ( "critical_path",
                       J.obj [ ("kind", J.str "Disabled") ] );
                     ("before_first_sampling_ms", J.int 1);
                     ("sampling_ms", J.int 2); ("compaction_ms", J.int 0);
                     ("between_sampling_overhead_ms", J.int 0);
                     ("tool_blocking_ms", J.int 0);
                     ("after_last_sampling_ms", J.int 0);
                     ("sampling_request_count", J.int 1);
                     ("sampling_retry_count", J.int 0);
                     ("tools_change_count", J.int 0) ] ) ]));
     ignore
       (notify
          [ ("kind", J.str "TurnDiffUpdated"); ("threadId", J.str "th");
            ("turnId", J.str "tu");
            ( "diff",
              J.str
                "diff --git a/f b/f\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-old\n+new\n"
            ) ]);
     (* Code-mode cell attribution + subsequent response emission. *)
     ignore
       (custom "CodeModeToolCall"
          (J.obj
             [ ("variant", J.str "CellStarted"); ("thread_id", J.str "th");
               ("turn_id", J.str "tu"); ("call_id", J.str "parent");
               ("cell_id", J.str "cell1") ]));
     ignore
       (custom "CodeModeToolCall"
          (J.obj
             [ ("variant", J.str "ChildStarted"); ("thread_id", J.str "th");
               ("turn_id", J.str "tu"); ("call_id", J.str "child");
               ("cell_id", J.str "cell1") ]));
     ignore
       (custom "CodeModeToolCall"
          (J.obj
             [ ("variant", J.str "SamplingResponseCompleted");
               ("thread_id", J.str "th"); ("turn_id", J.str "tu");
               ("response_id", J.str "resp1");
               ("tool_call_ids", J.arr [ J.str "parent" ]) ]));
     let child_held =
       custom "CodeModeToolCall"
         (J.obj
            [ ("variant", J.str "Completed"); ("thread_id", J.str "th");
              ("turn_id", J.str "tu"); ("call_id", J.str "child");
              ("cell_id", J.str "cell1"); ("tool_name", J.str "exec");
              ("started_at_ms", J.int 1000); ("completed_at_ms", J.int 1010);
              ("status", J.str "Completed") ])
     in
     let subsequent =
       custom "CodeModeToolCall"
         (J.obj
            [ ("variant", J.str "SamplingResponseCompleted");
              ("thread_id", J.str "th"); ("turn_id", J.str "tu");
              ("response_id", J.str "resp2"); ("tool_call_ids", J.arr []) ])
     in
     let subsequent_params =
       match subsequent with
       | [ event ] -> (
           match J.get "event_params" event with
           | Some params -> params
           | None -> J.null)
       | _ -> J.null
     in
     let control_held =
       custom "ControlToolCall"
         (J.obj
            [ ("thread_id", J.str "th"); ("turn_id", J.str "tu");
              ("call_id", J.str "ctl1"); ("cell_id", J.null);
              ("tool_name", J.str "wait"); ("started_at_ms", J.int 1020);
              ("completed_at_ms", J.int 1030);
              ("status", J.str "Rejected") ])
     in
     let artifact =
       custom "ArtifactOperation"
         (J.obj
            [ ( "tracking",
                J.obj
                  [ ("thread_id", J.str "th"); ("turn_id", J.str "tu");
                    ("product_client_id", J.str "pc");
                    ("model_slug", J.str "m") ] );
              ( "operation",
                J.obj
                  [ ("item_id", J.str "art1");
                    ("lifecycle", J.str "started");
                    ("occurred_at_ms", J.int 5);
                    ("plugin_id", J.str "plug@mk");
                    ("script_path", J.str "s.py"); ("skill", J.str "sk");
                    ("artifact_type", J.str "slides");
                    ("operation_kind", J.str "create");
                    ("expected_output_count", J.int 1);
                    ("output_format", J.str "pptx");
                    ("execution_backend", J.str "local") ] ) ])
     in
     let completed_events =
       notify
         [ ("kind", J.str "TurnCompleted"); ("threadId", J.str "th");
           ( "turn",
             J.obj
               [ ("id", J.str "tu"); ("status", J.str "completed");
                 ("completedAt", J.int 200); ("durationMs", J.int 5000) ] ) ]
     in
     let turn_params =
       match
         List.find_opt
           (fun event ->
             J.get_string "event_type" event = Some "codex_turn_event")
           completed_events
       with
       | Some event -> (
           match J.get "event_params" event with
           | Some params -> params
           | None -> J.null)
       | None -> J.null
     in
     let accepted_params =
       match
         List.find_opt
           (fun event ->
             J.get_string "event_type" event
             = Some "codex_accepted_line_fingerprints")
           completed_events
       with
       | Some event -> (
           match J.get "event_params" event with
           | Some params -> params
           | None -> J.null)
       | None -> J.null
     in
     child_held = [] && List.length subsequent = 1
     && J.get_string "tool_event_type" subsequent_params
        = Some "inner_tool_call"
     && J.get_string "parent_call_id" subsequent_params = Some "parent"
     && J.get_string "originating_response_id" subsequent_params
        = Some "resp1"
     && J.get_string "subsequent_response_id" subsequent_params
        = Some "resp2"
     && control_held = [] && List.length artifact = 1
     && J.get_string "event_type" (List.hd artifact)
        = Some "codex_artifact_operation"
     && J.get_string "critical_path_status" turn_params = Some "disabled"
     && J.get_string "sandbox_policy" turn_params = Some "workspace_write"
     && J.get_string "service_tier" turn_params = Some "default"
     && J.get_int "num_input_images" turn_params = Some 1
     && J.get_int "total_tool_call_count" turn_params = Some 2
     && J.get_int "accepted_added_lines" accepted_params = Some 1
     && J.get_int "accepted_deleted_lines" accepted_params = Some 1
     && List.exists
          (fun event ->
            J.get_string "event_type" event
            = Some "codex_control_tool_call_event")
          completed_events
     && R.flush_thread r "th" = []);

  (* --- round 20: root/TLS/login execution本体 --- *)
  check "provider round20 tls probe bounded route revoke device storage"
    (let module E = P.Codex_provider_root_tls_login_execution_semantics in
     let module T = P.Codex_transport in
     let getenv = function
       | "CODEX_CA_CERTIFICATE" -> Some "/nonexistent/ca.pem"
       | _ -> None
     in
     let maybe_error =
       match E.maybe_build_rustls_client_config_with_env ~getenv () with
       | Error error ->
           P.Codex_provider_root_tls_semantics
           .build_custom_ca_transport_error_to_string error
       | Ok _ -> ""
     in
     let no_bundle =
       E.maybe_build_rustls_client_config_with_env
         ~getenv:(fun _ -> None) ()
       = Ok None
     in
     let probe_ok =
       E.run_probe
         ~getenv:(function
           | "CODEX_CUSTOM_CA_PROBE_URL" -> Some "https://example.test/probe"
           | _ -> None)
         ~send:(fun req ->
           if req.T.body = Some "grant_type=authorization_code&code=test"
           then Ok { T.status = 200; headers = []; body = "ok" }
           else Ok { T.status = 500; headers = []; body = "bad" })
         ()
       = Ok ()
     in
     let probe_mismatch =
       match
         E.post_probe_request
           ~send:(fun _ -> Ok { T.status = 200; headers = []; body = "no" })
           { E.proxy_url = None; min_tls13 = false;
             timeout_seconds = Some 5.0; no_proxy = true; tls_config = None }
           "https://example.test/probe"
       with
       | Error message -> message = "probe response body mismatch: no"
       | Ok () -> false
     in
     let chunks = ref [ Ok (Some "abcd"); Ok (Some "ef"); Ok None ] in
     let bounded =
       E.bounded_response_bytes ~content_length:(Some 6) ~max_bytes:6
         (fun () ->
           match !chunks with
           | [] -> Ok None
           | head :: rest -> chunks := rest; head)
     in
     let too_large =
       E.bounded_response_stream ~content_length:(Some 7) ~max_bytes:6
         (fun () -> Ok None)
     in
     let hops = ref [] in
     let authorized =
       E.send_authorized
         ~resolve_route:(fun url -> Ok ("route:" ^ url))
         ~acquire_permit:(fun _ -> Ok ())
         ~send:(fun req ->
           hops := req :: !hops;
           if List.length !hops = 1 then
             Ok
               { T.status = 302;
                 headers = [ ("location", "https://example.test/next") ];
                 body = "" }
           else Ok { T.status = 200; headers = []; body = "done" })
         ~now:(fun () -> 100.0)
         { E.meth = "POST"; url = "https://example.test/start";
           headers = [ ("proxy-authorization", "Basic x") ]; body = Some "b";
           private_body = false; timeout_seconds = Some 30.0 }
     in
     let second_hop_headers =
       match !hops with
       | second :: _ -> second.T.headers
       | [] -> [ ("proxy-authorization", "still") ]
     in
     let revoke_endpoint =
       E.derive_revoke_token_endpoint
         "http://127.0.0.1:1234/oauth/token?unified=true"
       = Some "http://127.0.0.1:1234/oauth/revoke"
     in
     let interval =
       E.deserialize_interval (J.str " 5 ") = Ok 5
       && (match E.deserialize_interval (J.str "soon") with
           | Error _ -> true
           | Ok _ -> false)
     in
     let user_code =
       E.request_user_code
         ~send:(fun _ -> Ok { T.status = 404; headers = []; body = "" })
         ~auth_base_url:"https://auth.example.test/api/accounts"
         ~client_id:"client"
     in
     let serde =
       E.deserialize_optional_non_empty_string (Some (J.str "")) = Ok None
       && E.serialize_optional_string_as_empty None = J.str ""
       && E.deserialize_optional_non_empty_string (Some (J.str "x"))
          = Ok (Some "x")
     in
     P.Codex_provider_root_tls_login_execution_semantics.registry_count = 53
     && String.length maybe_error > 0 && no_bundle && probe_ok
     && probe_mismatch && bounded = Ok "abcdef"
     && (match too_large with Error _ -> true | Ok _ -> false)
     && (match authorized with Ok resp -> resp.T.body = "done" | Error _ -> false)
     && second_hop_headers = [] && revoke_endpoint && interval && serde
     && (match user_code with
         | Error error -> error.E.kind = "not_found"
         | Ok _ -> false));
  check "provider round20 oauth manager login server execution"
    (let module E = P.Codex_provider_root_tls_login_execution_semantics in
     let module O = P.Codex_oauth_session_store in
     let module T = P.Codex_transport in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-r20-" ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o700 with Unix.Unix_error _ -> ());
     let config =
       { P.Codex_provider_info.authorization_url =
           "https://gateway.example.test/oauth/authorize";
         token_url = "https://gateway.example.test/oauth/token";
         device_authorization_url = None; client_id = "gateway-client";
         resource = None; scopes = [ "openid" ]; redirect_port = None;
         credentials_store = P.Codex_provider_info.File }
     in
     let stored =
       { O.access_token = "old-access"; authorization_id = Some "grant-1";
         refresh_token = Some "old-refresh"; expires_at = Some 1000L }
     in
     let storage = O.In_memory (ref (Some stored)) in
     let send req =
       if String.length req.T.url > 0 then
         Ok
           { T.status = 200; headers = [];
             body =
               "{\"access_token\":\"new-access\",\"token_type\":\"Bearer\",\
                \"refresh_token\":\"new-refresh\",\"expires_in\":3600}" }
       else Error "unreachable"
     in
     let manager =
       E.manager_new ~config ~codex_home:home ~storage ~send
         ~now:(fun () -> 2000L) ()
     in
     let refreshed = E.resolve_access_token manager in
     let persisted =
       match O.storage_load storage (E.credential_id manager) with
       | Ok (Some token) -> token.O.access_token = "new-access"
       | _ -> false
     in
     let usable_fast_path = E.resolve_access_token manager in
     let logged_out = E.logout manager in
     let after_logout =
       match O.storage_load storage (E.credential_id manager) with
       | Ok None -> true
       | _ -> false
     in
     (* authorize_with_browser over the real loopback listener:
        the browser callback is a forked loopback GET. *)
     let browser_storage = O.In_memory (ref None) in
     let open_browser url =
       let query =
         match String.index_opt url '?' with
         | Some i -> String.sub url (i + 1) (String.length url - i - 1)
         | None -> ""
       in
       let params = P.Codex_encoding_utilities.decode_query query in
       let redirect = List.assoc_opt "redirect_uri" params in
       let state = List.assoc_opt "state" params in
       match (redirect, state) with
       | Some redirect, Some state -> (
           match Unix.fork () with
           | 0 ->
               Unix.sleepf 0.05;
               let port =
                 match P.Codex_http_client.parse_url redirect with
                 | Some parts ->
                     Option.value parts.P.Codex_http_client.port ~default:0
                 | None -> 0
               in
               let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
               Unix.connect fd
                 (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
               let target =
                 Printf.sprintf "/callback?code=auth-code&state=%s" state
               in
               ignore
                 (Unix.write_substring fd
                    ("GET " ^ target
                   ^ " HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")
                    0
                    (String.length
                       ("GET " ^ target
                      ^ " HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")));
               Unix.close fd;
               exit 0
           | _pid -> ())
       | _ -> ()
     in
     let browser_manager =
       E.manager_new ~config ~codex_home:home ~storage:browser_storage ~send
         ~open_browser ~now:(fun () -> 2000L) ()
     in
     let browser_token = E.resolve_access_token browser_manager in
     ignore (Unix.waitpid [] (-1));
     (* login server process_request route ladder *)
     let opts =
       { (P.Codex_login_flow.default_server_options ~codex_home:home) with
         open_browser = false; add_account_login = true }
     in
     let server_options =
       { E.options = opts; workspace_login = None;
         allows_system_proxy_fallback = false; redirect_observed = false }
     in
     let pkce = P.Codex_auth.generate_pkce () in
     let not_found =
       E.process_request ~send ~send_system_proxy:send
         ~obtain_api_key:(fun ~issuer:_ ~client_id:_ ~id_token:_ -> Error "no")
         ~persist:(fun ~codex_home:_ ~mode:_ ~api_key:_ ~tokens:_ -> Ok ())
         server_options ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
         ~pkce ~actual_port:1455 ~state:"state-1" ~callback_completed:false
         (Some "/nope")
     in
     let success_early =
       E.process_request ~send ~send_system_proxy:send
         ~obtain_api_key:(fun ~issuer:_ ~client_id:_ ~id_token:_ -> Error "no")
         ~persist:(fun ~codex_home:_ ~mode:_ ~api_key:_ ~tokens:_ -> Ok ())
         server_options ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
         ~pkce ~actual_port:1455 ~state:"state-1" ~callback_completed:false
         (Some "/success")
     in
     let state_mismatch =
       E.process_request ~send ~send_system_proxy:send
         ~obtain_api_key:(fun ~issuer:_ ~client_id:_ ~id_token:_ -> Error "no")
         ~persist:(fun ~codex_home:_ ~mode:_ ~api_key:_ ~tokens:_ -> Ok ())
         server_options ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
         ~pkce ~actual_port:1455 ~state:"state-1" ~callback_completed:false
         (Some "/auth/callback?code=x&state=other")
     in
     let disconnect =
       let left, right = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
       let sent =
         E.send_response_with_disconnect left 200
           [ ("Connection", "keep-alive"); ("X-Test", "1") ] "hello"
       in
       Unix.close left;
       let buf = Bytes.create 4096 in
       let rec read_all acc =
         match Unix.read right buf 0 (Bytes.length buf) with
         | 0 -> acc
         | n -> read_all (acc ^ Bytes.sub_string buf 0 n)
         | exception Unix.Unix_error _ -> acc
       in
       let wire = read_all "" in
       Unix.close right;
       sent = Ok ()
       && String.length wire > 0
       && (let needle = "Connection: close" in
           let rec find i =
             i + String.length needle <= String.length wire
             && (String.sub wire i (String.length needle) = needle
                || find (i + 1))
           in
           find 0)
     in
     refreshed = Ok "new-access" && persisted
     && usable_fast_path = Ok "new-access" && logged_out = Ok true
     && after_logout && browser_token = Ok "new-access"
     && (match not_found with
         | E.Handled_response { status = 404; _ } -> true
         | _ -> false)
     && (match success_early with
         | E.Handled_response { status = 409; _ } -> true
         | _ -> false)
     && (match state_mismatch with
         | E.Handled_response { status = 400; body = "State mismatch"; _ } ->
             true
         | _ -> false)
     && disconnect);

  (* --- round 21: OTel export/metrics/provider execution本体 --- *)
  check "provider round21 otlp config headers gateway retry execution"
    (let module E = P.Codex_provider_otel_export_execution_semantics in
     let module T = P.Codex_transport in
     let resolved_debug =
       E.resolve_exporter ~debug_assertions:true E.Exporter_statsig
       = E.Exporter_none
     in
     let resolved_release =
       match E.resolve_exporter ~debug_assertions:false E.Exporter_statsig with
       | E.Exporter_otlp_http { endpoint; protocol; headers; _ } ->
           endpoint = E.statsig_otlp_http_endpoint && protocol = E.Json
           && List.exists (fun (k, _) -> k = "statsig-api-key") headers
       | _ -> false
     in
     let header_map =
       E.build_header_map
         [ ("X-Test", "1"); ("bad name", "x"); ("x-test", "2"); ("X-Bad", "a\nb") ]
     in
     let timeout_ladder =
       E.resolve_otlp_timeout_with
         (function
           | "OTEL_EXPORTER_OTLP_LOGS_TIMEOUT" -> Some "-5"
           | "OTEL_EXPORTER_OTLP_TIMEOUT" -> Some "2500"
           | _ -> None)
         E.otel_exporter_otlp_logs_timeout
       = 2.5
       && E.resolve_otlp_timeout_with (fun _ -> None)
            E.otel_exporter_otlp_traces_timeout
          = 10.0
     in
     let grpc_tls =
       (match
          E.build_grpc_tls_config ~endpoint:"https://collector.test:4317"
            ~tls:E.default_tls_config
        with
        | Ok config -> config.E.domain_name = "collector.test" && config.assume_http2
        | Error _ -> false)
       && (match
             E.build_grpc_tls_config ~endpoint:"https://collector.test"
               ~tls:{ E.default_tls_config with client_certificate = Some "/tmp/c.pem" }
           with
           | Error error ->
               error.E.message
               = "client_certificate and client_private_key must both be provided for mTLS"
           | Ok _ -> false)
     in
     let parse_ladder =
       (match E.parse_headers "{\"X-A\":\"1\",\"x-a\":\"2\"}" with
        | Error message -> message = "headers helper returned duplicate header names"
        | Ok _ -> false)
       && (match E.parse_headers "{\"X-A\":1}" with
           | Error message ->
               message = "headers helper must output a JSON object of strings"
           | Ok _ -> false)
       && (match E.parse_headers " {\"X-A\":\"1\"} " with
           | Ok headers -> E.header_map_get headers "x-a" = Some "1"
           | Error _ -> false)
     in
     let tokens = ref [] in
     let auth : E.gateway_auth =
       {
         endpoint = "https://collector.test/v1/traces";
         delivery_header_name = "x-gateway-auth";
         access_token =
           (fun rejected ->
             tokens := rejected :: !tokens;
             Ok (match rejected with None -> "token-1" | Some _ -> "token-2"));
       }
     in
     let sent = ref [] in
     let gateway =
       E.gateway_auth_send auth
         ~send:(fun req ->
           sent := req :: !sent;
           if List.length !sent = 1 then
             Ok { T.status = 401; headers = []; body = "" }
           else Ok { T.status = 200; headers = []; body = "ok" })
         ~timeout:10.0
         {
           T.meth = "POST";
           url = "https://collector.test/v1/traces";
           headers =
             [ ("content-type", "application/json"); ("x-sdk-secret", "drop") ];
           body = Some "{}";
         }
     in
     let gateway_headers_ok =
       match !sent with
       | second :: _ ->
           E.header_map_get second.T.headers "x-gateway-auth" = Some "token-2"
           && E.header_map_get second.T.headers "x-sdk-secret" = None
           && E.header_map_get second.T.headers "content-type"
              = Some "application/json"
       | [] -> false
     in
     let gateway_gate =
       E.gateway_auth_send auth
         ~send:(fun _ -> Ok { T.status = 200; headers = []; body = "" })
         ~timeout:10.0
         { T.meth = "POST"; url = "https://evil.test/v1/traces"; headers = []; body = None }
       = Error "unexpected gateway OTLP destination or credentials"
     in
     let attempts = ref 0 in
     let sleeps = ref [] in
     let resource =
       { E.service_name = "svc"; attributes = []; dropped_attributes_count = 0 }
     in
     let batch =
       E.encode_logs_batch ~resource ~scope_name:"codex" ~scope_version:"" []
     in
     let retry =
       E.export_http_batch
         ~sleep:(fun delay -> sleeps := delay :: !sleeps)
         ~now:(fun () -> 100.0)
         ~send:(fun _ ->
           incr attempts;
           if !attempts = 1 then
             Ok { T.status = 503; headers = [ ("retry-after", "3") ]; body = "" }
           else Ok { T.status = 200; headers = []; body = "" })
         ~endpoint:"https://collector.test/v1/logs" ~headers:[]
         ~protocol:E.Json ~timeout:10.0 batch
     in
     resolved_debug && resolved_release
     && E.header_map_get header_map "x-test" = Some "2"
     && List.length header_map = 1 && timeout_ladder && grpc_tls
     && parse_ladder
     && (match gateway with Ok resp -> resp.T.body = "ok" | Error _ -> false)
     && gateway_headers_ok && gateway_gate && !tokens = [ Some "token-1"; None ]
     && retry = Ok E.Export_accepted && !attempts = 2 && !sleeps = [ 3.0 ]);
  check "provider round21 metrics provider headers-helper execution"
    (let module E = P.Codex_provider_otel_export_execution_semantics in
     let module M =
       P.Codex_provider_otel_metrics_provider_execution_semantics
     in
     let module T = P.Codex_transport in
     let config =
       {
         (M.metrics_config_otlp ~environment:"test" ~service_name:"svc"
            ~service_version:"0.0.0" E.Exporter_none) with
         exporter = None;
         runtime_reader = true;
         statsig_settings = Some { E.environment = "test" };
       }
     in
     let client =
       match M.metrics_client_new ~scope_all:true config with
       | Ok client -> client
       | Error error -> failwith (M.metrics_error_to_string error)
     in
     let recorded =
       M.metrics_counter client ~name:"codex.turns" ~inc:3L ~tags:[]
       = Ok ()
       && M.metrics_counter client ~name:"codex.api_request" ~inc:5L ~tags:[]
          = Ok ()
       && M.metrics_counter_with_analytics_consent client ~name:"codex.turns"
            ~inc:100L ~tags:[] ~analytics_enabled:false
          = Ok ()
       && M.metrics_record_duration client ~name:"codex.turn.duration_ms"
            ~duration_ms:42.0 ~tags:[]
          = Ok ()
       && M.metrics_gauge client ~name:"codex.queue" ~value:7L ~tags:[]
          = Ok ()
       && (match
             M.metrics_counter client ~name:"bad name" ~inc:1L ~tags:[]
           with
           | Error (M.Invalid_metric_name _) -> true
           | _ -> false)
       && (match M.metrics_counter client ~name:"codex.turns" ~inc:(-1L) ~tags:[] with
           | Error (M.Negative_counter_increment _) -> true
           | _ -> false)
     in
     let snapshot_names =
       match M.metrics_snapshot client with
       | Ok collected ->
           List.map (fun metric -> metric.M.instrument.M.name) collected
       | Error _ -> []
     in
     let flushed = M.metrics_force_flush client = Ok () in
     let exported_names =
       match client.M.exporter with
       | Some exporter ->
           List.concat_map
             (fun batch ->
               List.filter_map
                 (fun item -> J.get_string "name" item)
                 batch.E.json_items)
             exporter.E.exported_batches
       | None -> []
     in
     let shutdown = M.metrics_shutdown client = Ok () in
     (* headers helper: real shell command, then failure replaces cache *)
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-r21-" ^ string_of_int (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with _ -> ());
     let helper_config : E.otel_headers_helper_config =
       {
         command = "printf '%s' '{\"X-Helper\":\"yes\"}'";
         codex_home = home;
         managed = false;
         refresh_interval = 60.0;
         apply_to_logs = true;
         apply_to_traces = true;
         apply_to_metrics = true;
       }
     in
     let helper_ok =
       match E.headers_helper_start helper_config with
       | Error _ -> false
       | Ok helper ->
           let first =
             match E.headers_helper_headers helper with
             | Ok headers -> E.header_map_get headers "x-helper" = Some "yes"
             | Error _ -> false
           in
           E.headers_helper_shutdown helper;
           first
     in
     let helper_invalid =
       match
         E.headers_helper_start { helper_config with command = "  " }
       with
       | Error error ->
           error.E.message
           = "OTel headers helper requires a command and a positive refresh interval"
       | Ok _ -> false
     in
     (* provider: disabled installs noop global; restricted scope rejects *)
     let settings : E.otel_settings =
       {
         headers_helper = None;
         environment = "test";
         service_name = "svc";
         service_version = "0.0.0";
         exporter = E.Exporter_none;
         trace_exporter = E.Exporter_none;
         metrics_exporter = E.Exporter_none;
         runtime_metrics = false;
         span_attributes = [];
         resource_attributes = [];
         tracestate = [];
         debug_assertions = false;
         network_policy_managed = false;
       }
     in
     let disabled =
       M.otel_provider_try_new settings = Ok None
       && not (M.global_tracer_recording ())
     in
     let restricted =
       match
         M.otel_provider_try_new_http_traces
           { settings with metrics_exporter = E.Exporter_statsig }
       with
       | Error message ->
           message = "configured exporter is not supported by this provider"
       | Ok _ -> false
     in
     let sent = ref [] in
     let provider =
       match
         M.blocking_http_service_traces
           ~send:(fun req ->
             sent := req :: !sent;
             Ok { T.status = 200; headers = []; body = "" })
           { M.environment = "test"; name = "svc"; version = "0.0.0" }
           "http://127.0.0.1:4318/v1/traces"
       with
       | Ok provider -> Some provider
       | Error _ -> None
     in
     let traced =
       match provider with
       | None -> false
       | Some provider -> (
           match provider.M.tracer_provider with
           | None -> false
           | Some tracer ->
               let span : P.Codex_analytics_events_traces.span =
                 {
                   trace_id = String.make 16 '\x01';
                   span_id = String.make 8 '\x02';
                   trace_state = "";
                   parent_span_id = "";
                   name = "turn";
                   kind = 1;
                   start_time_unix_nano = 1L;
                   end_time_unix_nano = 2L;
                   attributes = [];
                   dropped_attributes_count = 0;
                   events = [];
                   dropped_events_count = 0;
                   links = [];
                   dropped_links_count = 0;
                   status = None;
                   flags = 0;
                 }
               in
               ignore (M.tracer_start_span tracer span);
               (match tracer.M.span_processor with
                | Some processor ->
                    ignore (M.batch_processor_force_flush processor)
                | None -> ());
               let exported = List.length !sent = 1 in
               M.otel_provider_shutdown provider;
               M.otel_provider_shutdown provider;
               exported
               && !(provider.M.shutdown_order) = [ "tracer" ]
               && not (M.global_tracer_recording ()))
     in
     M.registry_count = 65 && recorded
     && List.mem "codex.turns" snapshot_names
     && not (List.mem "codex.api_request" snapshot_names)
     && List.mem "codex.turn.v2.duration_ms" exported_names
     && flushed && shutdown && helper_ok && helper_invalid && disabled
     && restricted && traced
     && M.v2_histogram_name "codex.tool.call.duration_ms"
        = "codex.tool.call.v2.duration_ms");

  check "provider backend execution本体"
    (let module E =
       P.Codex_provider_backend_local_execution_semantics
     in
     let module B = P.Codex_provider_backend_local_root_semantics in
     let module T = P.Codex_transport in
     let sent = ref [] in
     let contains needle s =
       let ln = String.length needle and n = String.length s in
       let rec go i =
         i + ln <= n && (String.sub s i ln = needle || go (i + 1))
       in
       go 0
     in
     let respond status body =
       Ok { T.status; headers = [ ("content-type", "application/json") ]; body }
     in
     let send (request : T.http_request) =
       sent := request :: !sent;
       let url = request.T.url in
       if contains "accounts/check" url then
         respond 200 {|{"accounts":[]}|}
       else if contains "usage/plan_limit_history" url then
         respond 404 "{}"
       else if contains "/wham/usage" url && not (contains "thread" url) then
         respond 200
           {|{"rate_limits":{"plan_type":"pro","rate_limit":{"allowed":true,"primary_window":{"used_percent":42,"limit_window_seconds":300,"reset_at":123}},"credits":{"has_credits":true,"unlimited":false,"balance":"9.99"}},"additional_rate_limits":[{"details":{"metered_feature":"other","limit_name":"other","rate_limit":null},"normal_model_slug":"gpt-x"}],"rate_limit_reset_credits":null,"account_id":"a","user_id":"u","rate_limit_upsell":null}|}
       else if contains "thread_usage/query_v2" url then
         respond 200
           {|{"data_as_of":null,"threads":[{"thread_id":"t1","data_status":"available","usage_source":"x","five_hour_limit_percent":1.5,"weekly_limit_percent":null,"balance_usage_credits":"1.0","groups":[]}]}|}
       else if contains "thread_usage/query" url then
         respond 200
           {|{"threads":[{"thread_id":"t1","estimated_usage_credits_micros":5,"estimated_usage_usd_micros":null,"native_usage_usd_micros":null},{"thread_id":"t2","estimated_usage_credits_micros":null,"estimated_usage_usd_micros":null,"native_usage_usd_micros":null}]}|}
       else if contains "thread-estimates/query" url then
         respond 200
           {|{"threads":[{"thread_id":"t1","turns":[{"turn_id":"u1","model":null,"estimated_usage_usd_micros":10,"settled_response_ids":["r1"]}]}]}|}
       else if contains "turn-costs" url then
         respond 200 {|{"turns":[{"turn_id":"u1","status":"priced"}]}|}
       else if contains "statsig/bootstrap" url then
         respond 200 {|{"statsigPayload":"payload"}|}
       else if contains "settings/voices" url then
         respond 200 {|{"voices":[]}|}
       else if contains "/transcribe" url then
         respond 200 {|{"text":"hello"}|}
       else if contains "analytics-events/events" url then
         respond 204 ""
       else if contains "feedback/share" url then respond 200 "{}"
       else if contains "daily-plugin-usage-metrics" url then
         respond 200 {|{"plugins":[]}|}
       else respond 200 "{}"
     in
     let client =
       E.client_new ~send ~allows_system_proxy_fallback:true
         ~system_proxy_send:send ~new_boundary:(fun () -> "BOUNDARY")
         "https://chatgpt.com"
     in
     let normalized =
       client.E.base_url = "https://chatgpt.com/backend-api"
       && client.E.path_style = B.Chatgpt_api
     in
     ignore (E.with_user_agent client "ua/1");
     ignore (E.with_chatgpt_account_id client "acct-1");
     ignore (E.with_fedramp_routing_header client);
     client.E.auth <- E.bearer_auth "tok";
     let header_order =
       match E.headers client with
       | Ok headers ->
           List.map fst headers
           = [
               "user-agent"; "authorization"; "chatgpt-account-id";
               "X-OpenAI-Fedramp";
             ]
       | Error _ -> false
     in
     let accounts =
       match E.get_accounts_check client with
       | Ok value -> J.get_list "accounts" value = Some []
       | Error _ -> false
     in
     let plan_absent =
       E.get_plan_limit_history client = Ok None
     in
     let rate_limits =
       match E.get_rate_limits_with_luna_reserve client with
       | Ok result ->
           result.E.ordinary_usage_allowed = Some true
           && List.length result.E.rate_limits = 2
           && (match result.E.rate_limits with
               | first :: second :: _ ->
                   first.B.snapshot_limit_id = Some "codex"
                   && first.B.snapshot_plan_type = Some "pro"
                   && second.B.snapshot_normal_model_slug = Some "gpt-x"
               | _ -> false)
           && List.exists
                (fun (request : T.http_request) ->
                  E.header_get request.T.headers
                    "x-openai-codex-luna-reserve"
                  = Some "1")
                !sent
       | Error _ -> false
     in
     let thread_usage =
       match E.get_threads_usage client [ "t1"; "t2" ] with
       | Ok [ row ] -> row.E.estimated_usage_credits_micros = 5L
       | _ -> false
     in
     let thread_batch_rejected =
       match E.get_threads_usage client [ "t1"; "t1" ] with
       | Error error ->
           B.request_error_display error
           = "expected 1\226\128\147100 distinct thread IDs"
       | Ok _ -> false
     in
     let task_usage =
       match
         E.get_task_usage client
           [
             {
               E.task_thread_id = "t1";
               created_at = None;
               descendant_thread_ids = [ "t2" ];
             };
           ]
       with
       | Ok _ -> true
       | Error _ -> false
     in
     let turn_costs =
       match E.query_chatgpt_turn_costs client [ ("t1", [ "u1" ]) ] with
       | Ok [ ("t1", [ cost ]) ] ->
           E.visible_total_usd_micros cost = Some 10L
           && cost.E.settled_response_ids = Some [ "r1" ]
       | _ -> false
     in
     let api_key_costs =
       match
         E.query_api_key_turn_costs client ~turn_ids:[ "u1" ]
           ~provider_headers:
             [
               ("openai-organization", "org");
               ("x-other", "drop");
             ]
       with
       | Ok [ _ ] ->
           List.exists
             (fun (request : T.http_request) ->
               contains "api.chatgpt.com/v1/analytics/codex/turn-costs"
                 request.T.url
               && E.header_get request.T.headers "openai-organization"
                  = Some "org"
               && E.header_get request.T.headers "x-other" = None)
             !sent
       | _ -> false
     in
     let statsig =
       E.statsig_bootstrap client
         {
           E.target_app = "codex";
           stable_id = "s";
           app_version = "1";
           locale = None;
           system_name = "linux";
           system_version = "6";
           window_type = "cli";
           brand_name = "codex";
         }
       = Ok "payload"
     in
     let analytics =
       match
         E.get_account_analytics client (B.Report_plugins 5)
           ~start_date:"2026-12-01" ~end_date:"2026-12-02"
       with
       | Ok ("Plugins", _) ->
           List.exists
             (fun (request : T.http_request) ->
               contains
                 "start_date=2026-12-01&end_date=2026-12-02&group_by=day&workspace_user=true&top_plugin_limit=5"
                 request.T.url)
             !sent
       | _ -> false
     in
     let voice =
       match E.get_voice_settings client (Some "en") with
       | Ok _ -> E.set_voice client "alloy" = Ok ()
       | Error _ -> false
     in
     let transcribe =
       E.transcribe_audio client ~mime:"audio/wav" ~bytes:"RIFF"
       = Ok "hello"
       && List.exists
            (fun (request : T.http_request) ->
              match request.T.body with
              | Some body ->
                  contains "filename=\"audio.wav\"" body
                  && contains "--BOUNDARY--" body
              | None -> false)
            !sent
       && E.transcribe_audio client ~mime:"audio/flac" ~bytes:"x"
          = Error "unsupported audio format"
     in
     let delete_receipt =
       E.record_local_thread_delete_requests client
         ~thread_ids:[ "t1" ] ~user_id:"u" ~account_id:"a"
       = Ok ()
     in
     let share =
       E.share_feedback ~send ~redirect_reject:true
         ~provider_base_url:"https://chatgpt.com/backend-api/codex"
         ~provider_headers:
           [
             ("x-openai-account-routing-override", "route");
             ("authorization", "drop-me");
           ]
         ~auth:(E.bearer_auth "tok") ~report_id:"r" ~session_id:"s"
         ~thread_id:"t" ~turn_ids:[ "u1" ]
       = Ok ()
       && List.exists
            (fun (request : T.http_request) ->
              contains "/backend-api/wham/feedback/share" request.T.url
              && E.header_get request.T.headers
                   "x-openai-account-routing-override"
                 = Some "route")
            !sent
     in
     (* bootstrap fallback: connect error retries under system proxy *)
     let attempts = ref 0 in
     let flaky (request : T.http_request) =
       incr attempts;
       if !attempts = 1 then
         Error (E.send_error E.Send_connect "connection refused")
       else send request
     in
     let fallback_client =
       E.client_new ~send:flaky ~allows_system_proxy_fallback:true
         ~system_proxy_send:send "https://example.test"
     in
     let fallback =
       match E.get_accounts_check fallback_client with
       | Ok _ -> !attempts = 1
       | Error _ -> false
     in
     E.registry_count = 50 && normalized && header_order && accounts
     && plan_absent && rate_limits && thread_usage
     && thread_batch_rejected && task_usage && turn_costs
     && api_key_costs && statsig && analytics && voice && transcribe
     && delete_receipt && share && fallback);

  check "provider chatgpt/local execution本体"
    (let module L =
       P.Codex_provider_chatgpt_local_execution_semantics
     in
     let module E =
       P.Codex_provider_backend_local_execution_semantics
     in
     let module B = P.Codex_provider_backend_local_root_semantics in
     let module T = P.Codex_transport in
     let contains needle s =
       let ln = String.length needle and n = String.length s in
       let rec go i =
         i + ln <= n && (String.sub s i ln = needle || go (i + 1))
       in
       go 0
     in
     let sent = ref [] in
     let send (request : T.http_request) =
       sent := request :: !sent;
       let url = request.T.url in
       let respond body =
         Ok
           {
             T.status = 200;
             headers = [ ("content-type", "application/json") ];
             body;
           }
       in
       if contains "/ps/apps/batch" url then
         respond {|{"apps":[{"id":"app-2"},{"id":"app-x"}]}|}
       else if contains "/api/tags" url then
         respond {|{"models":[{"name":"llama3.2:3b"}]}|}
       else if contains "/api/version" url then
         respond {|{"version":"v0.13.3"}|}
       else if contains "/models" url then
         respond {|{"data":[{"id":"openai/gpt-oss-20b"}]}|}
       else if contains "/responses" url then respond "{}"
       else respond {|{"ok":true}|}
     in
     let auth : L.chatgpt_auth_snapshot =
       {
         uses_codex_backend = true;
         account_id = Some "acct";
         user_id = Some "user";
         is_workspace_account = false;
         apply_auth_headers =
           (fun headers ->
             Ok
               (E.header_insert headers
                  ("authorization", "Bearer tok")));
       }
     in
     let config : L.chatgpt_config =
       {
         chatgpt_base_url = "https://chatgpt.com/backend-api/";
         default_headers = [ ("x-openai-internal-codex-residency", "us") ];
         factory_id = "factory-1";
         residency = Some "us";
         apps_enabled = true;
         apps_mcp_product_sku = None;
         send;
         validate_runtime_destination = (fun _ -> Ok ());
         resolve_request_auth =
           (fun snapshot ~has_runtime:_ -> Ok (snapshot, "factory-1"));
       }
     in
     L.reset_chatgpt_client_cache ();
     let get_ok =
       match
         L.chatgpt_get_request_with_timeout config auth
           ~has_runtime:false ~path:"/wham/test" ~timeout:None
       with
       | Ok _ ->
           List.exists
             (fun (request : T.http_request) ->
               request.T.url
               = "https://chatgpt.com/backend-api/wham/test"
               && E.header_get request.T.headers "OAI-Product-Sku"
                  = Some "codex")
             !sent
       | Error _ -> false
     in
     let gate_wording =
       let no_account = { auth with L.account_id = None } in
       L.chatgpt_get_request_with_timeout config no_account
         ~has_runtime:false ~path:"x" ~timeout:None
       = Error
           "ChatGPT account ID not available, please re-run `codex \
            login`"
       && L.chatgpt_post_request_with_timeout config no_account
            ~has_runtime:false ~path:"x" ~body:(J.obj [])
            ~timeout:1.0 ~product_sku:"codex"
          = Error
              "ChatGPT account ID not available, please re-run codex \
               login"
     in
     let cache = L.new_connector_directory_cache () in
     let metadata =
       match
         L.read_connector_metadata config cache auth
           ~has_runtime:false ~app_ids:[ "app-1"; "app-2" ]
           ~include_tools:false
       with
       | Ok result ->
           List.length result.L.apps = 1
           && result.L.missing_app_ids = [ "app-1" ]
       | Error _ -> false
     in
     (* ollama *)
     let pull_chunks =
       ref
         [
           "{\"status\":\"pulling manifest\"}\n{\"digest\":\"sha256:a\",\"total\":100,\"completed\":50}\n";
           "{\"status\":\"success\"}\n";
         ]
     in
     let streaming _request on_chunk =
       List.iter on_chunk !pull_chunks;
       Ok 200
     in
     let ollama =
       match
         L.ollama_connect ~send ~send_streaming:streaming
           "http://localhost:11434/v1"
       with
       | Ok client -> Some client
       | Error _ -> None
     in
     let ollama_ok =
       match ollama with
       | None -> false
       | Some client ->
           client.L.host_root = "http://localhost:11434"
           && client.L.uses_openai_compat
           && L.ollama_fetch_models client = Ok [ "llama3.2:3b" ]
           && L.ollama_fetch_version client = Ok (Some (0, 13, 3))
           && (match L.ollama_ensure_responses_supported client with
               | Error error ->
                   contains "too old" error.L.message
               | Ok () -> false)
     in
     let rendered = ref [] in
     let reporter =
       L.cli_reporter_new
         ~sink:(fun text ->
           rendered := text :: !rendered;
           Ok ())
         ()
     in
     let pull_ok =
       match ollama with
       | None -> false
       | Some client ->
           L.ollama_pull_with_reporter client "llama3.2:3b" reporter
           = Ok ()
           && List.exists
                (fun text -> contains "Pulling model" text)
                !rendered
           && not
                (List.exists
                   (fun text -> contains "pulling manifest" text)
                   !rendered)
     in
     let ollama_ensure =
       match ollama with
       | None -> false
       | Some client ->
           L.ollama_ensure_oss_ready client (Some "llama3.2:3b")
           = Ok ()
     in
     (* lmstudio *)
     let downloads = ref [] in
     let lmstudio =
       L.lmstudio_ensure_oss_ready ~send
         ~run_download:(fun lms model ->
           downloads := (lms, model) :: !downloads;
           Ok (Some 0))
         ~find_lms_override:(fun () -> Ok "lms")
         ~model:(Some "missing-model")
         ~base_url:"http://localhost:1234/v1" ()
     in
     let lmstudio_ok =
       match lmstudio with
       | Ok client ->
           L.lmstudio_fetch_models client
           = Ok [ "openai/gpt-oss-20b" ]
           && !downloads = [ ("lms", "missing-model") ]
       | Error _ -> false
     in
     let find_lms_missing =
       match
         L.lmstudio_find_lms_with_home_dir
           (Some "/nonexistent-home-r22")
       with
       | Ok _ -> true (* lms may genuinely be on PATH *)
       | Error error -> error.L.kind = "not_found"
     in
     L.registry_count = 25 && get_ok && gate_wording && metadata
     && ollama_ok && pull_ok && ollama_ensure && lmstudio_ok
     && find_lms_missing && B.ollama_default_oss_model = "gpt-oss:20b");

  check "provider cloud thread execution本体"
    (let module C =
       P.Codex_provider_cloud_thread_execution_semantics
     in
     let credentials =
       match
         C.credentials_new ~bearer_token:"tok" ~account_id:"acct"
       with
       | Ok credentials -> credentials
       | Error _ -> { C.headers = [] }
     in
     let thread_payload id =
       C.pb_string_field 14 id
       ^ C.pb_string_field 27 "session-1"
       ^ C.pb_string_field 16 "openai"
       ^ C.pb_string_field 17 "name"
     in
     let calls = ref [] in
     let respond ?(headers = []) ?(trailers = [ ("grpc-status", "0") ])
         payload =
       Ok
         {
           C.response_headers = headers;
           response_body = C.grpc_frame payload;
           response_trailers = trailers;
           source = 0;
         }
     in
     let channel ~path ~headers:_ ~body =
       calls := (path, body) :: !calls;
       let contains needle =
         let ln = String.length needle and n = String.length path in
         let rec go i =
           i + ln <= n && (String.sub path i ln = needle || go (i + 1))
         in
         go 0
       in
       if contains "ReadThread" then
         respond
           (C.pb_len_field 1 (thread_payload "t1")
           ^ C.pb_opt_bool_field 3 (Some false)
           ^ C.pb_opt_bool_field 4 (Some true))
       else if contains "UpdateConfig" then
         respond
           (C.pb_len_field 2 (C.pb_varint_field 1 1L)
           ^ C.pb_opt_varint_field 3 (Some 1L)
           ^ C.pb_string_field 5 "/work"
           ^ C.pb_string_field 10 "gpt-x"
           ^ C.pb_string_field 11 "openai"
           ^ C.pb_len_field 15 (C.pb_len_field 1 "")
           ^ C.pb_len_field 17 (thread_payload "t1"))
       else if contains "Fork" then
         respond
           (C.pb_len_field 2
              (thread_payload "t2"
              ^ C.pb_string_field 11 "t1"
              ^ C.pb_opt_bool_field 9 (Some false)))
       else if contains "Prewarm" then
         respond
           (C.pb_len_field 2 (C.pb_varint_field 1 1L)
           ^ C.pb_opt_varint_field 3 (Some 1L)
           ^ C.pb_string_field 5 "/work"
           ^ C.pb_string_field 10 "gpt-x"
           ^ C.pb_string_field 11 "openai"
           ^ C.pb_len_field 15 (C.pb_len_field 1 "")
           ^ C.pb_len_field 17 (thread_payload "t9"))
       else if contains "AddUserMessage" then
         respond
           (C.pb_opt_varint_field 1 (Some 1L)
           ^ C.pb_string_field 2 "msg-1"
           ^ C.pb_len_field 3 (C.pb_string_field 1 "turn-1"))
       else if contains "Attach" then
         let notification =
           C.pb_len_field 2 (C.pb_string_field 1 "t1")
         in
         Ok
           {
             C.response_headers = [];
             response_body =
               C.grpc_frame (C.pb_len_field 1 notification)
               ^ C.grpc_frame (C.pb_len_field 2 "server-req");
             response_trailers = [ ("grpc-status", "0") ];
             source = 0;
           }
       else if contains "ListThreads" then
         respond
           (C.pb_len_field 1
              (C.pb_len_field 1 (thread_payload "t1"))
           ^ C.pb_string_field 2 "next")
       else respond ""
     in
     let rest_send (request : P.Codex_transport.http_request) =
       let contains needle =
         let url = request.P.Codex_transport.url in
         let ln = String.length needle and n = String.length url in
         let rec go i =
           i + ln <= n && (String.sub url i ln = needle || go (i + 1))
         in
         go 0
       in
       let body =
         if contains "environment-configs" then
           if contains "scope=user" then
             {|{"data":[{"id":"env-1","name":"Env","status":"ready","latestReadyVersionId":"v1","versionRevision":2},{"id":"asenvcfg_base","name":"Base","status":"ready","latestReadyVersionId":"v1","versionRevision":2}],"nextCursor":null}|}
           else {|{"data":[],"nextCursor":null}|}
         else if contains "/file" then "file-bytes"
         else {|{"data":[]}|}
       in
       Ok
         {
           P.Codex_transport.status = 200;
           headers = [];
           body;
         }
     in
     let ws_frames =
       ref
         [
           C.Ws_text
             {|{"id":"cloud-voice-initialize","result":{}}|};
           C.Ws_ping;
           C.Ws_text {|{"method":"note"}|};
           C.Ws_text {|{"id":"req-1","result":{"ok":true}}|};
         ]
     in
     let ws_sent = ref [] in
     let client =
       C.client_new ~channel ~rest_send
         ~endpoint:"https://cloud.example.test" ~credentials
         ~ws_connect:(fun ~url:_ ~headers:_ ->
           Ok
             {
               C.ws_send =
                 (fun text ->
                   ws_sent := text :: !ws_sent;
                   Ok ());
               ws_recv =
                 (fun () ->
                   match !ws_frames with
                   | frame :: rest ->
                       ws_frames := rest;
                       Ok frame
                   | [] -> Error C.Realtime_disconnected);
               ws_date = Some "Sun, 06 Nov 1994 08:49:37 GMT";
             })
         ()
     in
     let endpoint_gates =
       C.client_new ~channel ~endpoint:"http://cloud.example.test"
         ~credentials ()
       = Error C.Invalid_endpoint
       && C.credentials_new ~bearer_token:"" ~account_id:"a"
          = Error C.Invalid_credentials
     in
     match client with
     | Error _ -> false
     | Ok client ->
         let account = C.matches_account client "acct" in
         let read =
           match C.read_thread client "t1" with
           | Ok snapshot -> snapshot.C.snapshot_name = Some "name"
           | Error _ -> false
         in
         let discover =
           match C.discover_thread client "t1" with
           | Ok (Some (_, unread)) -> not unread
           | _ -> false
         in
         let activate =
           match C.activate client "t1" with
           | Ok activation ->
               activation.C.activation_model = "gpt-x"
               && activation.C.activation_cwd = "/work"
           | Error _ -> false
         in
         let list =
           match
             C.list_threads client
               {
                 C.list_cursor = None;
                 list_limit = Some 10;
                 sort_key = C.Sort_recency_at;
                 sort_ascending = false;
                 list_archived = false;
                 originators = [];
               }
           with
           | Ok page ->
               List.length page.C.page_data = 1
               && page.C.next_cursor = Some "next"
           | Error _ -> false
         in
         let fork = C.fork_thread client ~thread_id:"t1"
             ~last_turn_id:None = Ok "t2" in
         let prewarm =
           match
             C.prewarm_default_thread client ~model:None
               ~model_provider:None
           with
           | Ok activation ->
               activation.C.activation_thread.C.snapshot_id = "t9"
           | Error _ -> false
         in
         let add =
           match
             C.add_user_message client
               {
                 C.add_thread_id = "t1";
                 client_user_message_id = "msg-1";
                 input =
                   [
                     C.Input_text
                       { text = "hi"; text_elements = [] };
                   ];
                 add_model = None;
                 add_effort = None;
                 add_service_tier = None;
                 turn_trigger = None;
                 add_shared_access = false;
                 mode = C.Start_if_idle;
                 skill_files = [];
               }
           with
           | Ok admission ->
               admission.C.admission_outcome
               = C.Admission_started "turn-1"
           | Error _ -> false
         in
         let add_invalid =
           C.add_user_message client
             {
               C.add_thread_id = "t1";
               client_user_message_id = "msg-1";
               input =
                 [
                   C.Input_mention
                     { mention_name = "x"; mention_path = "y" };
                 ];
               add_model = None;
               add_effort = None;
               add_service_tier = None;
               turn_trigger = None;
               add_shared_access = false;
               mode = C.Queue;
               skill_files = [];
             }
           = Error C.Invalid_request
         in
         let events = ref [] in
         let attach =
           C.attach client ~thread_id:"t1" (fun event ->
               events := C.event_debug event :: !events)
           = Ok ()
           && List.rev !events
              = [ "Transcript([redacted])"; "ServerRequest([redacted])" ]
         in
         let environments =
           match C.list_saved_environments client with
           | Ok [ environment ] ->
               environment.C.environment_id = "env-1"
               && not environment.C.workspace_shared
           | _ -> false
         in
         let file_preview =
           C.read_environment_file client ~environment_id:"env-1"
             ~root:"file:///work" ~path:"file:///work/a.txt"
             ~max_bytes:100
           = Ok "file-bytes"
           && C.read_environment_file client ~environment_id:".."
                ~root:"r" ~path:"p" ~max_bytes:100
              = Error C.File_preview_unavailable
         in
         let catalog =
           match
             C.list_models client ~cursor:None ~limit:(Some 5)
               ~include_hidden:None
           with
           | Ok _ -> C.model_catalog_is_current client
           | Error _ -> false
         in
         let realtime =
           match
             C.attach_realtime client ~refreshed:None
               ~client_version:"0.0.0"
           with
           | Ok connection ->
               C.estimated_server_time connection > 700000000.0
               && (match
                     C.realtime_exchange connection
                       (J.obj [ ("id", J.str "req-1") ])
                   with
                   | Ok _ -> true
                   | Error _ -> false)
           | Error _ -> false
         in
         let correlation =
           C.correlation_ids
             [
               ("x-request-id", "req_0123456789abcdef0123456789abcdef");
               ("cf-ray", "0123456789abcdef-SJC");
               ("x-oai-request-id", "bare-uuid-not-valid");
             ]
           |> List.length = 2
         in
         let malformed =
           let pool = C.http_pool_new ~loopback:false in
           let headers, reason =
             C.check_status pool ~source:0 ~initial:None
               [ ("grpc-status", "bogus") ]
           in
           reason = Some "invalid_status"
           && P.Codex_provider_backend_local_execution_semantics
                .header_get headers "grpc-status"
              = Some "2"
           && pool.C.generation = 1
         in
         C.registry_count = 35 && endpoint_gates && account && read
         && discover && activate && list && fork && prewarm && add
         && add_invalid && attach && environments && file_preview
         && catalog && realtime && correlation && malformed);

  (* --- round 23: cloud-config bundle execution本体 --- *)
  let module C = P.Codex_provider_cloud_config_execution_semantics in
  let module E = P.Codex_provider_backend_local_execution_semantics in
  let module T = P.Codex_transport in
  let bundle_body =
    {|{"config_toml":{"enterprise_managed":[{"id":"c1","name":"cfg","contents":"model = \"x\"\n"}]},"requirements_toml":{"enterprise_managed":[{"id":"r1","name":"req","contents":"[features]\nfast_mode = true\n"}]}}|}
  in
  let home =
    let dir =
      Filename.temp_file "occx-r23" "" |> fun f ->
      Sys.remove f;
      f
    in
    Unix.mkdir dir 0o700;
    dir
  in
  let auth =
    {
      C.chatgpt_uses_codex_backend = true;
      chatgpt_plan = Some C.Plan_business;
      chatgpt_user_id = Some "user-1";
      chatgpt_account_id = Some "acct-1";
      chatgpt_is_fedramp = false;
      chatgpt_auth_provider = E.unauthenticated_auth;
    }
  in
  let manager_of auth_ref recovery =
    {
      C.manager_auth = (fun () -> !auth_ref);
      manager_begin_recovery = (fun () -> recovery);
    }
  in
  check "r23 cloud-config cache/policy/startup"
    (let sends = ref 0 in
     let urls = ref [] in
     let send (request : T.http_request) =
       incr sends;
       urls := request.url :: !urls;
       Ok
         {
           T.status = 200;
           headers = [ ("content-type", "application/json") ];
           body = bundle_body;
         }
     in
     let auth_ref = ref (Some auth) in
     let manager =
       manager_of auth_ref ((fun () -> false), fun () -> Ok ())
     in
     let client =
       C.backend_bundle_client_new ~send (Some "https://chatgpt.com/backend-api/")
     in
     ignore (C.take_recorded_metrics ());
     let service =
       C.service_new_chatgpt ~sleep:(fun _ -> ()) manager client home
     in
     let first = C.service_get_latest service in
     let fetched =
       match first with
       | Ok (Some bundle) ->
           List.length bundle.C.bundle_config = 1
           && List.length bundle.C.bundle_requirements = 1
           && !sends = 1
           && List.exists
                (fun url ->
                  let n = String.length url in
                  n >= 19
                  && String.sub url (n - 19) 19 = "/wham/config/bundle")
                !urls
       | _ -> false
     in
     let cache_file = Filename.concat home C.cache_filename in
     let cached = Sys.file_exists cache_file in
     (* second service: cache hit, send must not run *)
     let sends2 = ref 0 in
     let send2 _ =
       incr sends2;
       Error (E.send_error E.Send_connect "down")
     in
     let service2 =
       C.service_new_chatgpt ~sleep:(fun _ -> ()) manager
         (C.backend_bundle_client_new ~send:send2
            (Some "https://chatgpt.com/backend-api/"))
         home
     in
     let hit =
       match C.service_get_latest service2 with
       | Ok (Some _) -> !sends2 = 0
       | _ -> false
     in
     (* identity mismatch and tamper both miss *)
     let cache = C.cache_new home in
     let mismatch =
       C.cache_load cache ~chatgpt_user_id:(Some "other")
         ~account_id:(Some "acct-1")
       = Error C.Cache_identity_mismatch
     in
     let oc = open_out_gen [ Open_append ] 0o600 cache_file in
     output_string oc "x";
     close_out oc;
     let tampered =
       match
         C.cache_load cache ~chatgpt_user_id:(Some "user-1")
           ~account_id:(Some "acct-1")
       with
       | Error (C.Cache_parse_failed _) -> true
       | _ -> false
     in
     (* policy cell: observe/publish/binding/commit *)
     let policy = C.policy_new () in
     let bundle =
       {
         C.bundle_config =
           [
             {
               C.fragment_id = "c1";
               fragment_name = "cfg";
               fragment_contents = "model = \"x\"\n";
             };
           ];
         bundle_requirements = [];
       }
     in
     let revision = C.policy_observe_remote_bundle policy bundle in
     let snapshot =
       C.policy_publish_snapshot policy
         {
           C.snapshot_config_server = None;
           snapshot_bundle = Ok (Some bundle);
           snapshot_binding = None;
         }
     in
     let current =
       match snapshot.C.snapshot_binding with
       | Some binding -> C.binding_read binding = C.Binding_current
       | None -> false
     in
     let changed =
       { bundle with C.bundle_config = [] }
     in
     ignore (C.policy_observe_remote_bundle policy changed);
     let stale =
       match snapshot.C.snapshot_binding with
       | Some binding -> C.binding_read binding = C.Binding_suspended
       | None -> false
     in
     let commit_dropped =
       match revision with
       | Some revision ->
           let ran = ref false in
           C.revision_commit_if_current revision (fun () ->
               ran := true;
               Ok ())
           = Ok ()
           && not !ran
       | None -> false
     in
     let metrics = C.take_recorded_metrics () in
     let metric_names = List.map (fun m -> m.C.metric_name) metrics in
     C.registry_count = 76 && fetched && cached && hit && mismatch
     && tampered && current && stale && commit_dropped
     && List.mem C.fetch_attempt_metric metric_names
     && List.mem C.fetch_final_metric metric_names
     && List.mem C.load_metric metric_names);
  check "r23 cloud-config retry/recovery/refresh"
    (let attempts = ref 0 in
     let send _ =
       incr attempts;
       if !attempts < 3 then
         Ok
           {
             T.status = 500;
             headers = [ ("content-type", "application/json") ];
             body = "{}";
           }
       else
         Ok
           {
             T.status = 200;
             headers = [ ("content-type", "application/json") ];
             body = bundle_body;
           }
     in
     let auth_ref = ref (Some auth) in
     let manager =
       manager_of auth_ref ((fun () -> false), fun () -> Ok ())
     in
     let home2 = Filename.concat home "retry" in
     let service =
       C.service_new_chatgpt ~sleep:(fun _ -> ()) manager
         (C.backend_bundle_client_new ~send
            (Some "https://chatgpt.com/backend-api/"))
         home2
     in
     let retried =
       match C.service_get_latest service with
       | Ok (Some _) -> !attempts = 3
       | _ -> false
     in
     (* unauthorized recovery inside the attempt *)
     let attempts2 = ref 0 in
     let send2 _ =
       incr attempts2;
       if !attempts2 = 1 then
         Ok
           {
             T.status = 401;
             headers = [ ("content-type", "application/json") ];
             body = "{}";
           }
       else
         Ok
           {
             T.status = 200;
             headers = [ ("content-type", "application/json") ];
             body = bundle_body;
           }
     in
     let recovered = ref false in
     let manager2 =
       manager_of auth_ref
         ( (fun () -> true),
           fun () ->
             recovered := true;
             Ok () )
     in
     let service2 =
       C.service_new_chatgpt ~sleep:(fun _ -> ()) manager2
         (C.backend_bundle_client_new ~send:send2
            (Some "https://chatgpt.com/backend-api/"))
         (Filename.concat home "recover")
     in
     let recovery =
       match C.service_get_latest service2 with
       | Ok (Some _) -> !recovered && !attempts2 = 2
       | _ -> false
     in
     (* ineligible plan: no fetch, Ok None *)
     let ineligible =
       {
         auth with
         C.chatgpt_plan = Some C.Plan_plus;
       }
     in
     let auth_ref3 = ref (Some ineligible) in
     let service3 =
       C.service_new_chatgpt ~sleep:(fun _ -> ())
         (manager_of auth_ref3 ((fun () -> false), fun () -> Ok ()))
         (C.backend_bundle_client_new ~send:send2
            (Some "https://chatgpt.com/backend-api/"))
         (Filename.concat home "ineligible")
     in
     let skipped = C.service_get_latest service3 = Ok None in
     (* invalid bundle validation wording *)
     let invalid =
       C.validate_bundle
         {
           C.bundle_config =
             [
               {
                 C.fragment_id = "x";
                 fragment_name = "x";
                 fragment_contents = "[unclosed\n";
               };
             ];
           bundle_requirements = [];
         }
         ~base_dir:home
       |> function
       | Error error ->
           error.C.error_code = C.Load_invalid_bundle
           && error.C.error_message
              = "invalid cloud config bundle: invalid TOML"
       | Ok () -> false
     in
     retried && recovery && skipped && invalid
     && C.backoff_seconds ~jitter:(fun () -> 1.0) 1 = 0.2
     && C.backoff_seconds ~jitter:(fun () -> 1.0) 3 = 0.8);
  check "r23 cloud-config config-server/loader/login"
    (let module G = P.Codex_gateway_discovery in
     let urls = ref [] in
     let send (request : T.http_request) =
       urls := request.url :: !urls;
       Ok
         {
           T.status = 200;
           headers = [ ("content-type", "application/json") ];
           body = bundle_body;
         }
     in
     let resolved =
       { G.cs_base_url = "https://config.example.com"; cs_oauth = None }
     in
     let anonymous =
       match
         C.anonymous_config_server_bundle_loader ~resolved
           ~codex_home:(Filename.concat home "anon") ~oauth:None ~send ()
       with
       | Ok loader -> (
           match loader.C.loader_get () with
           | Ok (Some _) ->
               List.exists
                 (fun url ->
                   url = "https://config.example.com/codex/config/bundle")
                 !urls
           | _ -> false)
       | Error _ -> false
     in
     (* failure loader: first read error, later read installs *)
     let config = resolved in
     let installs = ref 0 in
     let loader =
       C.config_server_loader_after_failure ~config
         ~create_service:(fun () ->
           incr installs;
           match
             C.config_server_service ~send resolved
               ~codex_home:(Filename.concat home "retry-loader")
               ~oauth:None ()
           with
           | Ok service ->
               Ok
                 ( service,
                   {
                     G.res_outbound_proxy_policy = "default";
                     res_system_proxy_fallback = false;
                     res_configured = config;
                     res_resolved = resolved;
                   } )
           | Error error -> Error error)
         (C.load_error_new C.Load_internal None "discovery failed")
     in
     let first_error =
       match loader.C.loader_get () with
       | Error error -> error.C.error_message = "discovery failed"
       | Ok _ -> false
     in
     let second_ok =
       match loader.C.loader_get () with
       | Ok (Some _) -> !installs = 1
       | _ -> false
     in
     loader.C.loader_stop_refresh ();
     let messages =
       C.config_server_sign_in_message "https://example.com/login"
       = "To sign in to the config server, open https://example.com/login"
       && C.config_server_device_code_message
            ~verification_uri:"https://example.com/device"
            ~user_code:"ABCD"
          = "To sign in to the config server, open \
             https://example.com/device and enter code ABCD."
     in
     let device_gate =
       match
         C.sign_in ~has_device_authorization_url:false
           ~attempt_login:(fun _ -> Ok ())
           ~attempt_login_with_device_code:(fun ~present:_ ~browser_fallback:_
                                              _ -> Ok ())
           (C.Login_device_code
              { present = (fun _ -> ()); browser_fallback = None })
       with
       | Error error ->
           error.C.io_message
           = "Device sign-in requires \
              config_server.oauth.device_authorization_url"
       | Ok () -> false
     in
     let saved_ineligible =
       let loader =
         C.saved_account_config_bundle_loader ~send
           { auth with C.chatgpt_plan = Some C.Plan_free }
           ~base_url:(Some "https://chatgpt.com/backend-api/") ()
       in
       loader.C.loader_get () = Ok None
     in
     anonymous && first_error && second_ok && messages && device_gate
     && saved_ineligible);


  (* --- round 24: feedback execution本体 --- *)
  let module FB = P.Codex_provider_feedback_execution_semantics in
  let module SF = P.Codex_sentry_feedback in
  let r24_home =
    let dir =
      Filename.temp_file "occx-r24" "" |> fun f ->
      Sys.remove f;
      f
    in
    Unix.mkdir dir 0o700;
    dir
  in
  let r24_write path contents =
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  in
  check "r24 feedback本体/tags/diagnostics/daemon/guardian"
    (let fb = FB.feedback_with_capacity 10 in
     let writer =
       FB.make_writer_writer (FB.feedback_make_writer fb)
     in
     ignore (FB.writer_write writer "0123456789ABC");
     FB.feedback_report_failure fb "XY";
     let snap =
       FB.snapshot_of_feedback fb ~session_id:(Some "thread-r24")
         ~env_pairs:[ ("HTTPS_PROXY", "proxy.invalid:8080") ] ()
     in
     let ring_ok = snap.FB.snapshot_bytes = "56789ABCXY" in
     ignore (FB.writer_write writer "zz");
     FB.snapshot_refresh_logs snap fb;
     let refresh_ok =
       snap.FB.snapshot_bytes = "789ABCXYzz"
       && snap.FB.snapshot_thread_id = "thread-r24"
     in
     let diagnostics_ok =
       FB.snapshot_diagnostics_attachment_text snap ~include_logs:true
       = Some
           "Connectivity diagnostics\n\n- Proxy environment variables are \
            set and may affect connectivity.\n  - HTTPS_PROXY = \
            proxy.invalid:8080"
       && FB.snapshot_diagnostics_attachment_text snap ~include_logs:false
          = None
     in
     let layer = FB.feedback_metadata_layer fb in
     FB.metadata_layer_on_event layer ~target:"other"
       [ ("ignored", FB.Tag_str "1") ];
     FB.metadata_layer_on_event layer ~target:FB.feedback_tags_target
       [
         ("plain", FB.Tag_str "a");
         ("count", FB.Tag_i64 42L);
         ("ratio", FB.Tag_f64 1.5);
         ("tags_json", FB.Tag_str {|{"plain":"b","extra":"c"}|});
       ];
     (* Non-string tags_json fails the whole expansion upstream. *)
     FB.metadata_layer_on_event layer ~target:FB.feedback_tags_target
       [
         ("kept", FB.Tag_str "yes");
         ("tags_json", FB.Tag_str {|{"bad":1,"extra":"overwritten"}|});
       ];
     let emitted =
       FB.emit_feedback_request_tags_with_auth_env
         {
           SF.endpoint = "https://example.invalid/v1";
           auth_header_attached = true;
           auth_header_name = Some "authorization";
           auth_mode = None;
           auth_retry_after_unauthorized = Some false;
           auth_recovery_mode = None;
           auth_recovery_phase = None;
           auth_connection_reused = None;
           auth_request_id = None;
           auth_cf_ray = None;
           auth_error = None;
           auth_error_code = None;
           auth_recovery_followup_success = None;
           auth_recovery_followup_status = Some 200;
         }
         {
           FB.openai_api_key_env_present = true;
           codex_api_key_env_present = false;
           codex_api_key_env_enabled = false;
           provider_env_key_name = Some "custom";
           provider_env_key_present = Some true;
           refresh_token_url_override_present = false;
         }
     in
     FB.deliver_emitted layer emitted;
     let snap2 =
       FB.snapshot_of_feedback fb ~session_id:(Some "thread-r24")
         ~env_pairs:[] ()
     in
     let tag name = List.assoc_opt name snap2.FB.snapshot_tags in
     let tags_ok =
       tag "ignored" = None && tag "plain" = Some "b"
       && tag "extra" = Some "c" && tag "kept" = Some "yes"
       && tag "count" = Some "42" && tag "ratio" = Some "1.5"
       && tag "endpoint" = Some "\"https://example.invalid/v1\""
       && tag "auth_env_provider_key_name" = Some "\"custom\""
     in
     let logger = FB.feedback_logger_layer fb in
     let filter_ok =
       FB.targets_enabled logger.FB.logger_filter ~target:"tungstenite"
         ~level:FB.Level_debug
       && not
            (FB.targets_enabled logger.FB.logger_filter
               ~target:"tungstenite" ~level:FB.Level_trace)
       && not
            (FB.targets_enabled logger.FB.logger_filter
               ~target:FB.hook_timing_target ~level:FB.Level_error)
       && FB.targets_enabled logger.FB.logger_filter ~target:"anything"
            ~level:FB.Level_trace
       && not
            (FB.targets_enabled layer.FB.metadata_filter ~target:"other"
               ~level:FB.Level_error)
     in
     (* Daemon tails: legacy fallback break, previous suffix,
        symlink rejection, 256KiB tail cap. *)
     let daemon_dir = Filename.concat r24_home "app-server-daemon" in
     Unix.mkdir daemon_dir 0o700;
     r24_write
       (Filename.concat daemon_dir "daemon-updater.stderr.log")
       (String.make 300000 'a' ^ "tail-end");
     r24_write
       (Filename.concat daemon_dir "app-server-updater.stderr.log")
       "legacy-must-not-appear";
     Unix.symlink
       (Filename.concat daemon_dir "daemon-updater.stderr.log")
       (Filename.concat daemon_dir
          "daemon-updater.stderr.log.previous");
     r24_write
       (Filename.concat daemon_dir
          "app-server-updater.stderr.log.previous")
       "previous-legacy";
     let daemon, daemon_warnings = FB.daemon_log_attachments r24_home in
     let daemon_ok =
       daemon_warnings = []
       && List.length daemon = 2
       && (List.nth daemon 0).SF.filename = "daemon-updater.stderr.log"
       && String.length (List.nth daemon 0).SF.buffer = 256 * 1024
       && String.sub (List.nth daemon 0).SF.buffer (256 * 1024 - 8) 8
          = "tail-end"
       && (List.nth daemon 1).SF.buffer = "previous-legacy"
     in
     (* Guardian: persist timeout warning, merge dedupe. *)
     let record id thread text =
       { FB.record_id = id; thread_id = thread; record = text }
     in
     let warnings =
       FB.record_guardian_review_failure
         ~persist:(fun _ ->
           Unix.sleepf 0.3;
           Ok ())
         ~persist_timeout:0.05
         (record "r24-g1" "thread-r24-g" "{\"n\":1}")
     in
     ignore
       (FB.record_guardian_review_failure
          (record "r24-g2" "thread-r24-g" "{\"n\":2}"));
     let failures, load_warnings =
       FB.guardian_review_failures
         ~list_persisted:(fun () ->
           Ok [ record "r24-g1" "thread-r24-g" "{\"n\":1}" ])
         [ "thread-r24-g" ]
     in
     let guardian_ok =
       warnings
       = [
           "failed to persist Guardian feedback; retaining an in-memory \
            fallback";
         ]
       && load_warnings = []
       && failures.FB.failures_thread_ids = [ "thread-r24-g" ]
       &&
       match failures.FB.failures_attachment with
       | Some att -> att.SF.buffer = "{\"n\":1}\n{\"n\":2}\n"
       | None -> false
     in
     ring_ok && refresh_ok && diagnostics_ok && tags_ok && filter_ok
     && daemon_ok && guardian_ok);
  check "r24 rollout reading/zstd/attachment ladder"
    (let uuid = "01900000-0000-7000-8000-000000000001" in
     let name = "rollout-2026-12-25T01-02-03-" ^ uuid ^ ".jsonl" in
     let grammar_ok =
       FB.rollout_id_from_path ("/x/" ^ name) = Some uuid
       && FB.rollout_id_from_path
            ("/x/rollout-2026-02-30T01-02-03-" ^ uuid ^ ".jsonl")
          = None
       && FB.rollout_id_from_path
            ("/x/rollout-2026-12-25T01-02-03-" ^ uuid
           ^ "_01900000-0000-7000-8000-000000000002.jsonl.zst")
          = Some "01900000-0000-7000-8000-000000000002"
       && FB.plain_rollout_path "/x/a.jsonl.zst" = "/x/a.jsonl"
     in
     (* Minimal zstd frame: single-segment, raw last block. *)
     let zstd_raw payload =
       let size = String.length payload in
       let header = 1 lor (size lsl 3) in
       "\x28\xb5\x2f\xfd\x20"
       ^ String.make 1 (Char.chr size)
       ^ String.make 1 (Char.chr (header land 0xff))
       ^ String.make 1 (Char.chr ((header lsr 8) land 0xff))
       ^ String.make 1 (Char.chr ((header lsr 16) land 0xff))
       ^ payload
     in
     let plain_path = Filename.concat r24_home name in
     r24_write (plain_path ^ ".zst") (zstd_raw "{\"line\":1}\n");
     let decoded =
       FB.attachment_path_read_rollout
         { SF.attachment_path = plain_path; attachment_filename_override = None }
         ~max_bytes:1024
     in
     let decoded_ok =
       match decoded with
       | Ok { FB.read_attachment = Some att; _ } ->
           att.SF.buffer = "{\"line\":1}\n" && att.SF.filename = name
           && att.SF.content_type = Some "application/jsonl"
       | _ -> false
     in
     (* Corrupt compressed sibling, no plain: raw fallback. *)
     let corrupt_name =
       "rollout-2026-12-25T01-02-03-01900000-0000-7000-8000-000000000003.jsonl"
     in
     let corrupt_plain = Filename.concat r24_home corrupt_name in
     r24_write (corrupt_plain ^ ".zst") "not-a-zstd-frame";
     let raw =
       FB.attachment_path_read
         {
           SF.attachment_path = corrupt_plain;
           attachment_filename_override = None;
         }
         ~max_bytes:1024
     in
     let raw_ok =
       match raw with
       | Ok { FB.read_attachment = Some att; _ } ->
           att.SF.buffer = "not-a-zstd-frame"
           && att.SF.filename = corrupt_name ^ ".zst"
       | _ -> false
     in
     (* Custom .zst: valid decodes, corrupt keeps exact bytes. *)
     let custom = Filename.concat r24_home "custom.zst" in
     r24_write custom (zstd_raw "custom-bytes");
     let custom_ok =
       match
         FB.attachment_path_read_rollout
           { SF.attachment_path = custom; attachment_filename_override = None }
           ~max_bytes:1024
       with
       | Ok { FB.read_attachment = Some att; _ } ->
           att.SF.buffer = "custom-bytes" && att.SF.filename = "custom"
       | _ -> false
     in
     r24_write custom "corrupt-custom";
     let custom_raw_ok =
       match
         FB.attachment_path_read_rollout
           { SF.attachment_path = custom; attachment_filename_override = None }
           ~max_bytes:1024
       with
       | Ok { FB.read_attachment = Some att; _ } ->
           att.SF.buffer = "corrupt-custom"
           && att.SF.content_type = Some "application/zstd"
       | _ -> false
     in
     (* RLE block + skippable frame + checksum verification. *)
     let rle_frame =
       let payload = String.make 50 'r' in
       let checksum =
         Int64.to_int
           (Int64.logand (FB.xxhash64 payload) 0xffffffffL)
       in
       let block_header = 1 lor (2 lsl 1) lor (50 lsl 3) in
       let skippable =
         "\x50\x2a\x4d\x18\x03\x00\x00\x00abc"
       in
       skippable ^ "\x28\xb5\x2f\xfd\x24\x32"
       ^ String.make 1 (Char.chr (block_header land 0xff))
       ^ String.make 1 (Char.chr ((block_header lsr 8) land 0xff))
       ^ String.make 1 (Char.chr ((block_header lsr 16) land 0xff))
       ^ "r"
       ^ String.init 4 (fun i ->
             Char.chr ((checksum lsr (8 * i)) land 0xff))
     in
     let zstd_ok =
       FB.zstd_decode_prefix ~limit:1024 rle_frame
       = Ok (String.make 50 'r')
       && FB.zstd_decode_prefix ~limit:10 rle_frame
          = Ok (String.make 10 'r')
       &&
       match FB.zstd_decode_prefix ~limit:1024 "" with
       | Error e -> e.FB.io_kind = "UnexpectedEof"
       | Ok _ -> false
     in
     (* Oversized plain file skips; directory skips; missing errors. *)
     let big = Filename.concat r24_home "big.log" in
     r24_write big (String.make 100 'x');
     let ladder_ok =
       (match
          FB.attachment_path_read
            { SF.attachment_path = big; attachment_filename_override = None }
            ~max_bytes:10
        with
        | Ok { FB.read_attachment = None; _ } -> true
        | _ -> false)
       && (match
             FB.attachment_path_read
               {
                 SF.attachment_path = r24_home;
                 attachment_filename_override = None;
               }
               ~max_bytes:10
           with
           | Ok { FB.read_attachment = None; _ } -> true
           | _ -> false)
       && (match
             FB.attachment_path_read
               {
                 SF.attachment_path = Filename.concat r24_home "missing.log";
                 attachment_filename_override = None;
               }
               ~max_bytes:10
           with
           | Error e -> e.FB.io_kind = "NotFound" && e.FB.io_raw_os_error
           | Ok _ -> false)
     in
     (* Production fixes: u64 Retry-After, quota inf, UUID forms. *)
     let fixes_ok =
       FB.parse_retry_after ~now_epoch:0.0 "+5" = Some 5.0
       && FB.parse_retry_after ~now_epoch:0.0 "18446744073709551616"
          = None
       && FB.sentry_rate_limit_delay [ "inf:error" ] = Some 60.0
       && FB.sentry_rate_limit_delay [ "-3:error" ] = Some 60.0
       && SF.uuid_normalize "{01900000-0000-7000-8000-0000000000AB}"
          = Some "01900000-0000-7000-8000-0000000000ab"
       && SF.uuid_normalize "urn:uuid:01900000-0000-7000-8000-000000000001"
          = Some uuid
       && SF.uuid_normalize "01900000000070008000000000000001" = Some uuid
       && SF.uuid_normalize "not-a-uuid" = None
     in
     grammar_ok && decoded_ok && raw_ok && custom_ok && custom_raw_ok
     && zstd_ok && ladder_ok && fixes_ok);
  check "r24 upload/save/report execution"
    (let fb = FB.feedback_new () in
     FB.feedback_report_failure fb "log-bytes";
     let snap =
       FB.snapshot_of_feedback fb ~session_id:(Some "thread-r24-up")
         ~env_pairs:[ ("HTTP_PROXY", "proxy.invalid:3128") ] ()
     in
     let diag_path = Filename.concat r24_home "diag.txt" in
     r24_write diag_path "diagnostic-file";
     let options : FB.upload_options =
       {
         classification = "bug";
         reason = Some "synthetic";
         client_tags = None;
         include_logs = true;
         rollouts =
           {
             SF.selected_rollouts =
               [
                 {
                   SF.filename = "selected.jsonl";
                   content_type = Some "application/jsonl";
                   buffer = "{\"selected\":true}\n";
                 };
               ];
             rollout_images = None;
             rollout_omissions = None;
           };
         extra_attachments =
           [
             {
               SF.filename = "extra.json";
               content_type = Some "application/json";
               buffer = "{}";
             };
           ];
         extra_attachment_paths =
           [
             {
               SF.attachment_path = diag_path;
               attachment_filename_override = None;
             };
           ];
         session_source = None;
         logs_override = None;
       }
     in
     let now = ref 1000.0 in
     let requests = ref [] in
     let accepted_at = ref (-1) in
     let send ~timeout:_ (request : P.Codex_transport.http_request) =
       requests := request :: !requests;
       SF.Responded { status = 200; headers = [] }
     in
     let result =
       FB.upload_feedback ~send ~now:(fun () -> !now)
         ~sleep_fn:(fun d -> now := !now +. d)
         ~cli_version:"0.0.0-test" snap options
         ~on_accepted:(fun _ -> accepted_at := List.length !requests)
     in
     let decode_body body =
       if
         String.length body >= 2 && body.[0] = '\x1f' && body.[1] = '\x8b'
       then
         match
           P.Codex_provider_plugin_archive_reconcile_root_semantics.gunzip
             body
         with
         | Ok decoded -> decoded
         | Error _ -> body
       else body
     in
     let bodies =
       List.rev_map
         (fun (r : P.Codex_transport.http_request) ->
           decode_body (Option.value r.body ~default:""))
         !requests
     in
     let contains needle haystack =
       let ln = String.length needle and lh = String.length haystack in
       let rec go i =
         i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
       in
       ln = 0 || go 0
     in
     let upload_ok =
       result.FB.upload_outcome = Ok ()
       && result.FB.uploaded_attachments = 5
       && !accepted_at = 1
       && List.length bodies = 6
       && contains "\"type\":\"event\"" (List.nth bodies 0)
       && contains "codex-logs.log" (List.nth bodies 1)
       && contains "extra.json" (List.nth bodies 2)
       && contains "codex-connectivity-diagnostics.txt"
            (List.nth bodies 3)
       && contains "rollouts.tar.gz" (List.nth bodies 4)
       && contains "diag.txt" (List.nth bodies 5)
     in
     (* Attachment 500 retries without replaying the event. *)
     let attempts = ref 0 in
     let send_retry ~timeout:_ _request =
       incr attempts;
       if !attempts = 2 then SF.Responded { status = 500; headers = [] }
       else SF.Responded { status = 200; headers = [] }
     in
     let retry_options =
       {
         options with
         FB.rollouts = SF.empty_feedback_rollouts;
         extra_attachments = [];
         extra_attachment_paths = [];
       }
     in
     let retry_result =
       FB.upload_feedback ~send:send_retry ~now:(fun () -> !now)
         ~sleep_fn:(fun d -> now := !now +. d)
         ~cli_version:"0.0.0-test" snap retry_options
         ~on_accepted:(fun _ -> ())
     in
     let retry_ok =
       retry_result.FB.upload_outcome = Ok ()
       && retry_result.FB.uploaded_attachments = 2 && !attempts = 4
     in
     (* Quota on the accepted event stops attachments. *)
     let send_quota ~timeout:_ _request =
       SF.Responded
         { status = 200; headers = [ ("X-Sentry-Rate-Limits", "60:error") ] }
     in
     let quota_result =
       FB.upload_feedback ~send:send_quota ~now:(fun () -> !now)
         ~sleep_fn:(fun _ -> ()) ~cli_version:"0.0.0-test" snap
         retry_options ~on_accepted:(fun _ -> ())
     in
     let quota_ok =
       quota_result.FB.upload_outcome
       = Error
           "feedback report was accepted, but some attachments failed to \
            upload"
       && quota_result.FB.uploaded_attachments = 0
     in
     (* Rejected event: status Display wording, no acceptance. *)
     let accepted = ref false in
     let rejected =
       FB.upload_feedback
         ~send:(fun ~timeout:_ _ ->
           SF.Responded { status = 403; headers = [] })
         ~now:(fun () -> !now) ~sleep_fn:(fun _ -> ())
         ~cli_version:"0.0.0-test" snap retry_options
         ~on_accepted:(fun _ -> accepted := true)
     in
     let rejected_ok =
       (not !accepted)
       && rejected.FB.upload_outcome
          = Error
              "Sentry rejected feedback upload with HTTP status 403 \
               Forbidden"
     in
     (* save_feedback: zip entries, consent, no-clobber. *)
     let zip_path = Filename.concat r24_home "feedback.zip" in
     let save_ok =
       FB.save_feedback ~now:(fun () -> !now) ~cli_version:"0.0.0-test"
         snap options ~path:zip_path
       = Ok ()
       &&
       let contents =
         let ic = open_in_bin zip_path in
         let data = really_input_string ic (in_channel_length ic) in
         close_in ic;
         data
       in
       contains "report.json" contents
       && contains "attachments/0000/codex-logs.log" contents
       && contains "manifest.json" contents
       && FB.save_feedback ~now:(fun () -> !now)
            ~cli_version:"0.0.0-test" snap options ~path:zip_path
          = Error "feedback save path already exists"
     in
     (* Report transport: 429 cooldown, unconfirmed, prepare. *)
     let transport_ok =
       match FB.feedback_transport_new () with
       | Error _ -> false
       | Ok transport ->
           FB.feedback_transport_send
             ~send:(fun ~timeout:_ _ ->
               SF.Responded { status = 429; headers = [] })
             ~now:(fun () -> !now) transport "envelope"
           = FB.Rejected { status = 429; retry_after = Some 60.0 }
           && FB.feedback_transport_send
                ~send:(fun ~timeout:_ _ ->
                  SF.Transport_failed
                    {
                      SF.message = "boom";
                      is_timeout = false;
                      is_connect = true;
                      is_request = false;
                      is_body = false;
                      has_failure_class = false;
                    })
                ~now:(fun () -> !now) transport "envelope"
              = FB.Unconfirmed
           &&
           (match
              FB.prepare_report_attachment
                ~report_id:"{01900000-0000-7000-8000-000000000001}"
                ~timestamp:!now
                {
                  SF.filename = "a.txt";
                  content_type = Some "text/plain";
                  buffer = "hi";
                }
            with
            | Ok body ->
                contains "01900000-0000-7000-8000-000000000001"
                  (decode_body body)
            | Error _ -> false)
     in
     upload_ok && retry_ok && quota_ok && rejected_ok && save_ok
     && transport_ok && FB.registry_count = 78);



  (* --- round 25: aws/keyring/websocket/workload execution本体 --- *)
  let module E = P.Codex_provider_aws_keyring_websocket_execution_semantics in
  let module AW = P.Codex_provider_websocket_auth_workload_execution_semantics in
  let module HH = P.Codex_provider_http_root_tls_execution_semantics in
  let r25_home =
    let dir =
      Filename.temp_file "occx-r25" "" |> fun f ->
      Sys.remove f;
      f
    in
    Unix.mkdir dir 0o700;
    Unix.mkdir (Filename.concat dir ".aws") 0o700;
    dir
  in
  let r25_write path contents =
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  in
  check "r25 aws discovery/loaders/sign/connector + keyring本体"
    (r25_write
       (Filename.concat r25_home ".aws/config")
       "[profile work]\nregion = eu-west-1\n[default]\nregion = \
        us-east-1\n[sso-session corp]\nsso_start_url = \
        https://example.invalid\n[services x]\n";
     r25_write
       (Filename.concat r25_home ".aws/credentials")
       "[work]\naws_access_key_id = AKIDWORK\naws_secret_access_key = \
        secret-work\n[other]\nregion = ap-south-1\n";
     let getenv = function
       | "HOME" -> Some r25_home
       | "AWS_PROFILE" -> Some "work"
       | _ -> None
     in
     let discovery_ok =
       match E.discover_aws_profiles ~getenv () with
       | Ok profiles ->
           List.map (fun p -> p.E.profile_name) profiles
           = [ "work"; "default"; "other" ]
           && (List.hd profiles).E.profile_region = Some "eu-west-1"
       | Error _ -> false
     in
     let keys =
       { E.keys_access_key_id = "AKIDEXAMPLE";
         E.keys_secret_access_key =
           "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY";
         E.keys_session_token = Some "session-token" }
     in
     let config =
       { E.config_profile = None;
         E.config_region = Some " us-east-1 ";
         E.config_service = " bedrock " }
     in
     let loader_ok =
       match
         E.aws_load_with_access_keys ~getenv
           ~policy:HH.network_policy_unmanaged config keys
       with
       | Ok context ->
           E.aws_context_region context = " us-east-1 "
           && E.aws_context_service context = "bedrock"
           && E.aws_access_keys_debug keys
              = "AwsAccessKeys { access_key_id: \"<redacted>\", \
                 secret_access_key: \"<redacted>\", session_token: \
                 Some(\"<redacted>\") }"
       | Error _ -> false
     in
     let empty_service_ok =
       E.aws_load ~getenv ~policy:HH.network_policy_unmanaged
         { config with E.config_service = "  " }
       = Error E.Aws_empty_service
       && E.aws_load_profile ~getenv ~policy:HH.network_policy_unmanaged
            config
          = Error E.Aws_missing_profile
     in
     let adapter_ok =
       let provider =
         E.aws_credentials_provider_adapter
           ~policy:HH.network_policy_unmanaged
           (fun () ->
             Error (E.io_error "InvalidData" "credential export failed"))
       in
       match provider () with
       | Error error ->
           (not (E.aws_auth_error_is_retryable error))
           && E.aws_credentials_provider_error error
              = Some (E.io_error "InvalidData" "credential export failed")
       | Ok _ -> false
     in
     let sign_ok =
       match
         E.aws_load_with_access_keys ~getenv
           ~policy:HH.network_policy_unmanaged
           { config with E.config_region = Some "us-east-1" }
           keys
       with
       | Error _ -> false
       | Ok context -> (
           match
             E.aws_sign_at context
               { E.sign_method = "POST";
                 E.sign_url =
                   "https://bedrock-runtime.us-east-1.amazonaws.com/v1/responses?b=2&a=x%20y";
                 E.sign_headers =
                   [ ("content-type", HH.header_value "application/json");
                     ("x-test", HH.header_value "a  b");
                     ("x-test", HH.header_value "c") ];
                 E.sign_body = "{}" }
               ~epoch:1700000000.0
           with
           | Ok signed ->
               HH.headers_get signed.E.signed_headers "authorization"
               <> None
               && HH.headers_get signed.E.signed_headers
                    "x-amz-security-token"
                  <> None
               && signed.E.signed_url
                  = "https://bedrock-runtime.us-east-1.amazonaws.com/v1/responses?b=2&a=x%20y"
           | Error _ -> false)
     in
     let connector_ok =
       let client =
         E.aws_http_client_create ~send:(fun _ _ ->
             Error (E.Connector_timeout "slow"))
       in
       let first =
         E.aws_connector_for client ~connect_timeout:(Some 1.0)
           ~read_timeout:None
       in
       let again =
         E.aws_connector_for client ~connect_timeout:(Some 1.0)
           ~read_timeout:None
       in
       let other =
         E.aws_connector_for client ~connect_timeout:None
           ~read_timeout:None
       in
       first.E.connector_id = again.E.connector_id
       && first.E.connector_id <> other.E.connector_id
       && first.E.connector_without_redirects
       && E.aws_connector_call client first
            { E.connector_method = "POST";
              E.connector_url = "https://example.invalid/";
              E.connector_headers = [];
              E.connector_version = "HTTP/1.1";
              E.connector_body = `Bytes "{}" }
          = E.Connector_error ("timeout", "slow")
     in
     let keyring_ok =
       let store = E.mock_keyring_store_create () in
       let traces = ref [] in
       let backend =
         { E.entry_new = (fun ~service:_ ~account:_ -> Ok ());
           E.entry_get_password =
             (fun ~service:_ ~account:_ -> Error E.Keyring_no_entry);
           E.entry_set_password =
             (fun ~service:_ ~account:_ ~value:_ -> Ok ());
           E.entry_delete_credential =
             (fun ~service:_ ~account:_ -> Error E.Keyring_no_entry) }
       in
       E.keyring_load ~backend ~traces ~service:"Codex Auth"
         ~account:"cli|x"
       = Ok None
       && !traces = [ "keyring.load start"; "keyring.load no entry" ]
       && E.mock_save store ~account:"a" ~value:"v" = Ok ()
       && E.mock_load store ~account:"a" = Ok (Some "v")
       && E.mock_saved_value store "a" = Some "v"
       && E.mock_delete store ~account:"a" = Ok true
       && E.mock_load store ~account:"a" = Ok None
       && E.credential_store_failure_reason
            (E.credential_store_error_new (E.Keyring_ambiguous 2))
          = Some "ambiguous"
       && E.credential_store_error_source
            (E.credential_store_error_new (E.Keyring_ambiguous 2))
          = None
       && E.keyring_classify
            ~chain:[ E.Chain_secret_service "Locked" ]
            (E.credential_store_error_new
               (E.Keyring_platform_failure ("locked", None)))
          = "WouldBlock"
     in
     let headless_ok =
       let item password =
         { E.item_locked = false; E.item_read = (fun () -> Ok password) }
       in
       E.secret_service_get_password
         ~getenv:(fun _ -> None)
         ~target:(Some "default")
         ~entry_get_password:(fun () -> Ok "plain")
         ~connect:(fun () -> Ok ())
         ~search:(fun () -> Ok ([ item "one" ], [ item "two" ]))
         ~legacy:(fun () -> Ok [])
         ()
       = Error (E.Keyring_ambiguous 2)
       && E.secret_service_get_password
            ~getenv:(fun _ -> None)
            ~target:(Some "default")
            ~entry_get_password:(fun () -> Ok "plain")
            ~connect:(fun () -> Ok ())
            ~search:(fun () -> Ok ([], []))
            ~legacy:(fun () -> Ok [ "legacy" ])
            ()
          = Ok "legacy"
       && E.secret_service_get_password
            ~getenv:(fun name ->
              if name = "DISPLAY" then Some ":0" else None)
            ~target:(Some "default")
            ~entry_get_password:(fun () -> Ok "plain")
            ~connect:(fun () -> Error "must not connect")
            ~search:(fun () -> Ok ([], []))
            ~legacy:(fun () -> Ok [])
            ()
          = Ok "plain"
     in
     discovery_ok && loader_ok && empty_service_ok && adapter_ok
     && sign_ok && connector_ok && keyring_ok && headless_ok);
  check "r25 websocket connector/dialer/happy-eyeballs本体"
    (let stored = ref [] in
     let factory =
       { E.factory_policy = HH.network_policy_unmanaged;
         E.factory_resolve_route =
           (fun _ -> Ok P.Codex_http_client.Direct);
         E.factory_cookie_header =
           (fun _ -> Some (HH.header_value "cf=1"));
         E.factory_store_cookies =
           (fun _ headers -> stored := headers :: !stored) }
     in
     let connector =
       match
         E.websocket_connector_new
           ~build_tls:(fun () -> Ok "tls-config")
           factory
       with
       | Ok connector -> E.websocket_connector_with_tcp_nodelay connector
       | Error _ -> assert false
     in
     let seen_cookie = ref None in
     let dial request _route =
       seen_cookie :=
         Option.map
           (fun v -> v.HH.header_text)
           (HH.headers_get request.E.ws_request_headers "cookie");
       Error
         (E.Ws_http
            ( 403,
              [ ("set-cookie", HH.header_value "__cflb=pin; Path=/") ] ))
     in
     let rejected_ok =
       match
         E.websocket_connect connector
           { E.ws_request_uri = "wss://chatgpt.com/v1/responses";
             E.ws_request_headers = [] }
           ~dial
       with
       | Error (E.Ws_http (403, _)) ->
           !seen_cookie = Some "cf=1" && List.length !stored = 1
       | _ -> false
     in
     let loopback_ok =
       E.is_loopback_destination "ws://127.0.0.1:8080/"
       && E.is_loopback_destination "ws://[::1]/"
       && E.is_loopback_destination "ws://localhost/"
       && not (E.is_loopback_destination "ws://127.999.0.1/")
       && not (E.is_loopback_destination "ws://example.com/")
       &&
       match
         E.websocket_connect_loopback_direct connector
           { E.ws_request_uri = "ws://example.com/";
             E.ws_request_headers = [] }
           ~dial:(fun _ -> assert false)
       with
       | Error (E.Ws_io error) ->
           error.E.io_kind = "PermissionDenied"
           && error.E.io_message
              = "direct WebSocket connections require a loopback \
                 destination"
       | _ -> false
     in
     let proxy_ok =
       match E.proxy_endpoint_parse "https://user:pass@proxy.example" with
       | Ok endpoint ->
           endpoint.E.proxy_tls && endpoint.E.proxy_port = 443
           && E.proxy_endpoint_authority endpoint = "proxy.example:443"
           && E.websocket_error_display E.Ws_url_invalid_proxy_config
              = "Invalid proxy configuration: <redacted>"
       | Error _ -> false
     in
     let controller = HH.network_policy_controller_new () in
     ignore
       (HH.controller_publish controller 0L HH.Destination_unrestricted);
     let policy = HH.controller_policy controller in
     let permit =
       match
         HH.network_policy_acquire policy
           (Option.get (HH.parse_url "wss://example.com/"))
       with
       | Ok permit -> permit
       | Error _ -> assert false
     in
     let inner =
       { E.inner_read = (fun () -> Ok (Some (E.Ws_text "hi")));
         E.inner_write = (fun _ -> Ok ());
         E.inner_flush = (fun () -> Ok ());
         E.inner_close = (fun () -> Ok ()) }
     in
     let connection = E.websocket_connection_new inner permit in
     let poll_ok =
       E.websocket_poll_next connection = Ok (Some (E.Ws_text "hi"))
       && E.websocket_start_send connection (E.Ws_text "yo") = Ok ()
     in
     HH.controller_unavailable controller 0L;
     let revoked_ok =
       (match E.websocket_poll_next connection with
        | Error (E.Ws_io_policy_denied HH.Denied_revoked) -> true
        | _ -> false)
       && E.websocket_poll_next connection = Ok None
       && E.network_policy_denial
            (E.Ws_io_policy_denied HH.Denied_revoked)
          = Some HH.Denied_revoked
     in
     let happy_ok =
       let listen = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
       Unix.setsockopt listen Unix.SO_REUSEADDR true;
       Unix.bind listen
         (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
       Unix.listen listen 4;
       let port =
         match Unix.getsockname listen with
         | Unix.ADDR_INET (_, port) -> port
         | _ -> assert false
       in
       let result =
         E.connect_loopback_tcp ~host:"127.0.0.1" ~port
           E.Tcp_nodelay_enabled
       in
       let ok =
         match result with
         | Ok fd ->
             Unix.close fd;
             true
         | Error _ -> false
       in
       Unix.close listen;
       ok
       && E.loopback_addresses
            [ Unix.ADDR_INET (Unix.inet_addr_of_string "8.8.8.8", 443) ]
          = Error
              (E.io_error "PermissionDenied"
                 "direct WebSocket connections must resolve to a \
                  loopback address")
     in
     rejected_ok && loopback_ok && proxy_ok && poll_ok && revoked_ok
     && happy_ok && E.registry_count = 73);
  check "r25 websocket-auth + workload exchange/grant本体"
    (let secret = String.make 40 's' in
     let secret_path = Filename.concat r25_home "ws-secret" in
     r25_write secret_path ("  " ^ secret ^ "\n");
     let args =
       { AW.args_mode = Some AW.Signed_bearer_token;
         AW.args_token_file = None;
         AW.args_token_sha256 = None;
         AW.args_shared_secret_file = Some secret_path;
         AW.args_issuer = Some " issuer ";
         AW.args_audience = Some " audience ";
         AW.args_max_clock_skew_seconds = None }
     in
     let policy =
       match AW.websocket_auth_try_into_settings args with
       | Ok settings -> (
           match AW.policy_from_settings settings with
           | Ok policy -> policy
           | Error _ -> assert false)
       | Error _ -> assert false
     in
     let b64 = P.Codex_encoding_utilities.base64url_encode in
     let jwt =
       let header = b64 "{\"alg\":\"HS256\",\"typ\":\"JWT\"}" in
       let payload =
         b64
           "{\"exp\":2000,\"nbf\":900,\"iss\":\"issuer\",\"aud\":[\"other\",\"audience\"]}"
       in
       let signature =
         b64
           (P.Codex_bedrock.hmac_sha256 ~key:secret
              (header ^ "." ^ payload))
       in
       header ^ "." ^ payload ^ "." ^ signature
     in
     let auth_ok =
       AW.authorize_upgrade ~now:1000L
         [ ("authorization", HH.header_value ("Bearer " ^ jwt)) ]
         policy
       = Ok ()
       && AW.authorize_upgrade ~now:3000L
            [ ("authorization", HH.header_value ("Bearer " ^ jwt)) ]
            policy
          = Error (AW.unauthorized "expired websocket jwt")
       && AW.is_unauthenticated_non_loopback_listener
            ~bind_ip:"0.0.0.0" { AW.policy_mode = None }
       && not
            (AW.is_unauthenticated_non_loopback_listener
               ~bind_ip:"127.0.0.1" { AW.policy_mode = None })
     in
     let assertion_path = Filename.concat r25_home "assertion" in
     r25_write assertion_path "\xc2\xa0assertion-token\xc2\xa0";
     let assertion_ok =
       AW.read_assertion assertion_path = Ok "assertion-token"
       && AW.validate_assertion "\xff\xfe"
          = Error P.Codex_workload_identity.Invalid_assertion
     in
     let config =
       match
         AW.workload_config_create ~federation_rule_id:" rule "
           ~assertion_source:(AW.Assertion_file assertion_path)
           ~workload_identity_context:None
       with
       | Ok config -> config
       | Error _ -> assert false
     in
     let responses =
       ref
         [ { P.Codex_transport.status = 200;
             P.Codex_transport.headers = [];
             P.Codex_transport.body =
               "{\"access_token\":\"tok\",\"expires_in\":600,\"issued_token_type\":\"urn:ietf:params:oauth:token-type:access_token\",\"token_type\":\"Bearer\",\"scope\":\"s\",\"chatgpt_account_id\":\"acct\",\"chatgpt_account_user_id\":\"au\",\"user_id\":\"u\"}" };
           { P.Codex_transport.status = 503;
             P.Codex_transport.headers = [];
             P.Codex_transport.body = "" } ]
     in
     let send _request =
       match !responses with
       | response :: rest ->
           responses := rest;
           Ok response
       | [] ->
           Error
             { AW.request_failure_class = None }
     in
     let now = ref 1000.0 in
     let exchange =
       match
         AW.workload_exchange_create ~config
           ~token_url:"http://127.0.0.1:9/token"
           ~policy:HH.network_policy_unmanaged ~send
           ~now:(fun () -> !now) ()
       with
       | Ok exchange -> exchange
       | Error _ -> assert false
     in
     let exchange_ok =
       match AW.exchange_resolve exchange with
       | Ok token ->
           token.P.Codex_workload_identity.version = 1
           && AW.exchange_resolve exchange = Ok token
           &&
           (now := 1000.0 +. 500.0;
            match AW.exchange_resolve exchange with
            | Ok retained ->
                retained.P.Codex_workload_identity.version = 1
            | Error _ -> false)
       | Error _ -> false
     in
     let duplicate_ok =
       AW.decode_object ~known_fields:[ "typ" ]
         "{\"typ\":\"a\",\"typ\":\"b\"}"
       = Error P.Codex_workload_identity.Invalid_exchange_response
       && AW.urls_equal "https://EXAMPLE.com:443" "https://example.com/"
     in
     auth_ok && assertion_ok && exchange_ok && duplicate_ok
     && AW.registry_count = 48);


  (* --- round 26: auth storage/manager/state execution本体 --- *)
  let module AS = P.Codex_provider_auth_storage_execution_semantics in
  let module AM = P.Codex_provider_auth_manager_execution_semantics in
  let module AMS = P.Codex_provider_auth_manager_state_execution_semantics in
  let r26_home =
    let dir =
      Filename.temp_file "occx-r26" "" |> fun f ->
      Sys.remove f;
      f
    in
    Unix.mkdir dir 0o700;
    dir
  in
  let r26_jwt user account =
    let b64 = P.Codex_encoding_utilities.base64url_encode in
    b64 "{\"alg\":\"none\"}"
    ^ "."
    ^ b64
        (Printf.sprintf
           "{\"email\":\"u@example.com\",\"exp\":4102444800,\"https://api.openai.com/auth\":{\"chatgpt_plan_type\":\"plus\",\"chatgpt_user_id\":\"%s\",\"chatgpt_account_id\":\"%s\",\"chatgpt_account_is_fedramp\":false}}"
           user account)
    ^ ".sig"
  in
  let r26_auth user account refresh =
    {
      P.Codex_auth.empty_auth with
      auth_mode = Some P.Codex_auth.Chatgpt;
      tokens =
        Some
          {
            P.Codex_auth.id_token =
              (match
                 P.Codex_auth.parse_chatgpt_jwt_claims (r26_jwt user account)
               with
              | Ok info -> info
              | Error _ -> assert false);
            access_token = r26_jwt user account;
            refresh_token = refresh;
            oauth_provenance = None;
            login_owner_id = Some ("owner-" ^ user);
            account_id = Some account;
          };
      last_refresh = Some (Unix.gettimeofday ());
    }
  in
  check "r26 storage file/keyring/auto/ephemeral + document本体"
    (let store = AS.memory_keyring_store () in
     let file_storage =
       AS.create_auth_storage ~codex_home:r26_home ~mode:P.Codex_auth_modes.File
         ~kind:P.Codex_auth_modes.Direct
     in
     let auth = r26_auth "user-1" "acct-1" "refresh-1" in
     let file_ok =
       AS.committed_save file_storage auth = Ok ()
       && (match AS.committed_load file_storage with
          | Ok (Some loaded) -> AS.auth_equal loaded auth
          | _ -> false)
       && (let ic = open_in_bin (Filename.concat r26_home "auth.json") in
           let body = really_input_string ic (in_channel_length ic) in
           close_in ic;
           body <> "" && body.[String.length body - 1] <> '\n')
     in
     let strict_ok =
       match
         AS.deserialize_auth "failed to deserialize CLI auth from file"
           "{\"auth_mode\":\"bogus\",\"OPENAI_API_KEY\":null}"
       with
       | Error e -> AS.is_invalid_json e
       | Ok _ -> false
     in
     let keyring_storage =
       AS.create_auth_storage_with_store ~codex_home:r26_home
         ~mode:P.Codex_auth_modes.Keyring ~store
         ~kind:P.Codex_auth_modes.Direct
     in
     let keyring_ok =
       AS.committed_save keyring_storage auth = Ok ()
       && not (Sys.file_exists (Filename.concat r26_home "auth.json"))
       && (match AS.committed_load keyring_storage with
          | Ok (Some loaded) -> AS.auth_equal loaded auth
          | _ -> false)
     in
     let document_ok =
       let doc = AS.document_single auth in
       let other = r26_auth "user-2" "acct-2" "refresh-2" in
       match AS.document_add doc other [] with
       | Ok doc ->
           List.length doc.AS.other_sessions = 1
           && (match AS.document_install doc other with
              | Ok installed ->
                  AS.credential_id installed.AS.active.AS.login_auth
                  = Some "owner-user-2"
                  && List.length installed.AS.other_sessions = 1
              | Error _ -> false)
           && (match
                 AS.document_add doc (r26_auth "user-3" "acct-3" "r3") []
               with
              | Error _ -> true
              | Ok _ -> false)
       | Error _ -> false
     in
     let ephemeral_ok =
       let home2 = Filename.concat r26_home "other" in
       AM.save_auth ~codex_home:r26_home ~auth
         ~store_mode:P.Codex_auth_modes.Ephemeral
         ~keyring_kind:P.Codex_auth_modes.Direct
       = Ok ()
       && AM.load_auth_dot_json ~codex_home:home2
            ~store_mode:P.Codex_auth_modes.Ephemeral
            ~keyring_kind:P.Codex_auth_modes.Direct
          = Ok None
     in
     file_ok && strict_ok && keyring_ok && document_ok && ephemeral_ok
     && AS.registry_count = 50);
  check "r26 manager load ladder/restrictions/refresh persist本体"
    (let hydration = AM.default_hydration () in
     let auth = r26_auth "user-1" "acct-1" "refresh-1" in
     let save_ok =
       AM.save_auth ~codex_home:r26_home ~auth
         ~store_mode:P.Codex_auth_modes.File
         ~keyring_kind:P.Codex_auth_modes.Direct
       = Ok ()
     in
     let config = AM.auth_config_default r26_home in
     let load_ok =
       match
         AM.config_load_auth ~hydration
           ~getenv:(fun _ -> None)
           config ~enable_codex_api_key_env:true
       with
       | Ok (Some loaded) ->
           AM.get_account_id loaded = Some "acct-1"
           && AM.get_chatgpt_user_id loaded = Some "user-1"
       | _ -> false
     in
     let env_key_ok =
       match
         AM.config_load_auth ~hydration
           ~getenv:(function
             | "CODEX_API_KEY" -> Some "  sk-test  " | _ -> None)
           config ~enable_codex_api_key_env:true
       with
       | Ok (Some loaded) -> AM.api_key_of loaded = Some "sk-test"
       | _ -> false
     in
     let restriction_ok =
       let restricted =
         {
           config with
           AM.cfg_forced_login_method = Some AM.Forced_api;
         }
       in
       match
         AM.enforce_login_restrictions ~hydration
           ~getenv:(fun _ -> None)
           restricted
       with
       | Error e ->
           e.AS.message
           = "API key login is required, but ChatGPT is currently being \
              used. Logging out."
           && not (Sys.file_exists (Filename.concat r26_home "auth.json"))
       | Ok () -> false
     in
     let refresh_ok =
       let storage =
         AS.create_auth_storage ~codex_home:r26_home
           ~mode:P.Codex_auth_modes.File ~kind:P.Codex_auth_modes.Direct
       in
       ignore (AS.committed_save storage auth);
       let tokens =
         match auth.P.Codex_auth.tokens with
         | Some tokens -> tokens
         | None -> assert false
       in
       match
         AM.persist_tokens storage tokens None
           {
             AM.rr_id_token = None;
             rr_access_token = Some (r26_jwt "user-1" "acct-1");
             rr_refresh_token = Some "refresh-2";
           }
       with
       | Ok updated -> (
           match updated.P.Codex_auth.tokens with
           | Some tokens -> tokens.refresh_token = "refresh-2"
           | None -> false)
       | Error _ -> false
     in
     let revoke_endpoint_ok =
       AM.derive_revoke_token_endpoint
         "http://127.0.0.1:1234/oauth/token?unified=true"
       = Some "http://127.0.0.1:1234/oauth/revoke"
     in
     save_ok && load_ok && env_key_ok && restriction_ok && refresh_ok
     && revoke_endpoint_ok && AM.registry_count = 40);
  check "r26 manager state reload/external/recovery本体"
    (let hydration = AM.default_hydration () in
     let send _ = Error "no network in selftest" in
     let config = AM.auth_config_default r26_home in
     let manager =
       AMS.manager_new ~hydration ~send ~getenv:(fun _ -> None) config
         ~enable_codex_api_key_env:false
     in
     let cached_ok =
       match AMS.auth_cached manager with
       | Some auth -> AM.get_account_id auth = Some "acct-1"
       | None -> false
     in
     let generation_before =
       !(manager.AMS.mgr_change_state).AS.generation
     in
     let reload_ok =
       AMS.reload manager = false
       && !(manager.AMS.mgr_change_state).AS.generation = generation_before
     in
     let recovery = AMS.unauthorized_recovery_new manager in
     let recovery_ok =
       AMS.recovery_has_next recovery
       && AMS.recovery_mode_name recovery = "managed"
       && AMS.recovery_step_name recovery = "reload"
       && (match AMS.recovery_next recovery with
          | Ok (Some false) ->
              AMS.recovery_step_name recovery = "refresh_token"
          | _ -> false)
     in
     let external_ok =
       let provider =
         AMS.fixed_api_key_external_auth (AM.from_api_key "sk-external")
       in
       AMS.set_external_auth manager provider = Ok ()
       && (match AMS.auth_cached manager with
          | Some auth -> AM.api_key_of auth = Some "sk-external"
          | None -> false)
       && (AMS.clear_external_auth manager;
           AMS.auth_cached manager = None)
     in
     let logout_ok =
       match AMS.manager_logout manager with
       | Ok removed ->
           removed
           && not (Sys.file_exists (Filename.concat r26_home "auth.json"))
       | Error _ -> false
     in
     cached_ok && reload_ok && recovery_ok && external_ok && logout_ok
     && AMS.registry_count = 28);


  check "r27 plugin catalog cache/marketplaces/search本体"
    (let module C =
       P.Codex_provider_plugin_remote_catalog_execution_semantics
     in
     let module F = P.Codex_plugin_fetch in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-r27-%d" (Unix.getpid ()))
     in
     C.mkdir_p home;
     let config =
       F.service_config_create ~chatgpt_base_url:"https://example.test/"
         ~product_sku:None ~default_headers:[] ~runtime_auth_configured:false
     in
     let auth =
       { C.auth_context_default with account_id = Some "acct-1" }
     in
     let item id name scope extra =
       J.obj
         ([
            ("id", J.str id);
            ("name", J.str name);
            ("scope", J.str scope);
            ("installation_policy", J.str "AVAILABLE");
            ("authentication_policy", J.str "ON_INSTALL");
            ( "release",
              J.obj
                [
                  ("version", J.str "1.0.0");
                  ("display_name", J.str ("  " ^ name ^ "  "));
                  ("description", J.str "desc");
                  ("interface", J.obj []);
                  ("skills", J.arr []);
                  ("app_ids", J.arr []);
                  ("keywords", J.arr []);
                ] );
          ]
         @ extra)
     in
     let global_item = item "p1" "alpha" "GLOBAL" [] in
     let now_epoch = 1_700_000_000 in
     C.write_cached_directory_plugins ~now_epoch home config auth
       F.Global_scope None [ global_item ];
     let cache_ok =
       match
         C.load_cached_directory_plugins ~now_epoch:(now_epoch + 60) home
           config auth F.Global_scope None C.Prefer_fresh_cache
       with
       | Some cached ->
           cached.C.freshness = `Fresh && List.length cached.C.plugins = 1
       | None -> false
     in
     let stale_ok =
       C.load_cached_directory_plugins
         ~now_epoch:(now_epoch + C.remote_plugin_catalog_disk_cache_ttl_secs + 1)
         home config auth F.Global_scope None C.Prefer_fresh_cache
       = None
       && (match
             C.load_cached_directory_plugins
               ~now_epoch:
                 (now_epoch + C.remote_plugin_catalog_disk_cache_ttl_secs + 1)
               home config auth F.Global_scope None C.Prefer_cache
           with
           | Some cached -> cached.C.freshness = `Stale
           | None -> false)
     in
     let owner_gate_ok =
       C.cache_key_new config C.auth_context_default F.Workspace_scope None
       = None
       && C.cache_key_new config C.auth_context_default F.Global_scope None
          <> None
     in
     let send (req : P.Codex_transport.http_request) =
       if String.length req.url >= 19
          && String.sub req.url (String.length req.url - 19) 19
             = "/ps/plugins/search"
          || (let rec contains i =
                i + 18 <= String.length req.url
                && (String.sub req.url i 18 = "/ps/plugins/search"
                    || contains (i + 1))
              in
              contains 0)
       then
         F.Responded
           {
             status = 500;
             body = "boom";
           }
       else
         F.Responded
           {
             status = 200;
             body =
               J.to_string
                 (J.obj
                    [
                      ("plugins", J.arr [ global_item ]);
                      ("pagination", J.obj [ ("next_page_token", J.null) ]);
                    ]);
           }
     in
     let search_err_ok =
       match
         C.search_remote_plugins ~send ~config ~auth ~auth_headers:[]
           { C.query = "secret query"; scope = None; limit = 5; page_token = Some "tok" }
       with
       | Error (F.Unexpected_status { url; status = 500; _ }) ->
           url = "https://example.test/ps/plugins/search"
       | _ -> false
     in
     let recommended_ok =
       match
         C.recommended_plugins_mode ~enabled:true
           [
             ("id2", "zeta", "  Zeta  ");
             ("id1", "alpha", "");
             ("id3", "alpha", "dup");
             ("bad id!", "beta", "Beta");
           ]
       with
       | `Endpoint [ first; second ] ->
           J.get_string "config_id" first
           = Some "alpha@openai-curated-remote"
           && J.get_string "display_name" first = Some "alpha"
           && J.get_string "display_name" second = Some "Zeta"
       | _ -> false
     in
     let summary_ok =
       match C.build_remote_plugin_summary global_item None with
       | Ok summary ->
           J.get_string "id" summary
           = Some "alpha@openai-curated-remote"
           && J.get_bool "installed" summary = Some false
       | Error _ -> false
     in
     cache_ok && stale_ok && owner_gate_ok && search_err_ok
     && recommended_ok && summary_ok && C.registry_count = 46);
  check "r27 plugin detail/mutation/npm本体"
    (let module D =
       P.Codex_provider_plugin_remote_detail_mutation_execution_semantics
     in
     let module C =
       P.Codex_provider_plugin_remote_catalog_execution_semantics
     in
     let module F = P.Codex_plugin_fetch in
     let config =
       F.service_config_create ~chatgpt_base_url:"https://example.test"
         ~product_sku:None ~default_headers:[] ~runtime_auth_configured:false
     in
     let auth = C.auth_context_default in
     let release =
       J.obj
         [
           ("version", J.str "2.0.0");
           ("display_name", J.str "Alpha");
           ("description", J.str "  hello   world  ");
           ("interface", J.obj []);
           ("skills", J.arr []);
           ("app_ids", J.arr [ J.str "app1"; J.str "app1" ]);
           ( "mcp_servers",
             J.arr [ J.obj [ ("key", J.str "app1") ]; J.obj [ ("key", J.str "srv") ] ] );
           ("keywords", J.arr []);
         ]
     in
     let routing_ok =
       D.effective_remote_plugin_apps_and_mcp_servers release
         ~api_auth_mode:(Some "Chatgpt")
       = ([ "app1" ], [ "srv" ])
       && D.effective_remote_plugin_apps_and_mcp_servers release
            ~api_auth_mode:(Some "ApiKey")
          = ([], [ "app1"; "srv" ])
     in
     let prompt_ok =
       D.prompt_safe_plugin_description (Some "  a\n b\t c ") = Some "a b c"
       && F.non_empty_string (Some "  x  ") = Some "x"
       && F.normalize_remote_default_prompt (String.make 129 'a') = None
     in
     let skill_gate_ok =
       match
         D.fetch_remote_plugin_skill_detail
           ~send:(fun _ -> F.Responded { status = 200; body = "{}" })
           ~config ~auth ~auth_headers:[] "nope-marketplace" "p1" "s1"
       with
       | Error (F.Unknown_marketplace "nope-marketplace") -> true
       | _ -> false
     in
     let home =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-r27-home-%d" (Unix.getpid ()))
     in
     let cache_root =
       Filename.concat home "plugins/cache/openai-curated-remote/alpha"
     in
     C.mkdir_p cache_root;
     let legacy_root =
       Filename.concat home "plugins/cache/openai-curated-remote/p1"
     in
     C.mkdir_p legacy_root;
     let remove_ok =
       D.remove_remote_plugin_cache home "openai-curated-remote" "alpha"
         "p1"
       = Ok ()
       && not (Sys.file_exists cache_root)
       && not (Sys.file_exists legacy_root)
     in
     let npm_ok =
       D.find_npm_package_archive home
       = Error
           "npm pack completed with 0 package archives; expected exactly one"
       && D.npm_command = "npm"
     in
     routing_ok && prompt_ok && skill_gate_ok && remove_ok && npm_ok
     && D.registry_count = 42);

  (* --- round 28: login workspace + oauth session execution本体 --- *)
  let module WS = P.Codex_provider_login_workspace_execution_semantics in
  let module OSE = P.Codex_provider_login_oauth_session_execution_semantics in
  let r28_home suffix =
    let dir =
      Filename.temp_file ("occx-r28-" ^ suffix) "" |> fun f ->
      Sys.remove f;
      f
    in
    Unix.mkdir dir 0o700;
    dir
  in
  check "r28 workspace switch/rollback/routing本体"
    (let home = r28_home "ws" in
     let storage =
       AS.create_auth_storage ~codex_home:home
         ~mode:P.Codex_auth_modes.File ~kind:P.Codex_auth_modes.Direct
     in
     AS.policy_set_enabled storage.AS.cs_saved_accounts true;
     let auth = r26_auth "user-1" "acct-1" "refresh-1" in
     let last_request = ref None in
     let send (req : P.Codex_transport.http_request) =
       last_request := Some req;
       let target =
         match req.body with
         | Some body when body = "{\"workspace_id\":\"acct-2\"}" -> "acct-2"
         | _ -> "acct-1"
       in
       Ok
         {
           P.Codex_transport.status = 200;
           headers = [];
           body =
             Printf.sprintf "{\"access_token\":%S}" (r26_jwt "user-1" target);
         }
     in
     let manager =
       WS.manager_create ~send ~chatgpt_base_url:"https://example.test/" ()
     in
     let managed =
       { WS.storage; current = ref (Some auth) }
     in
     manager.WS.cached_auth := Some (WS.Chatgpt managed);
     let saved = AS.committed_save storage auth = Ok () in
     let validate_ok =
       (match WS.validate_workspace_switch manager "owner-user-1" "  " with
        | Error e -> e.AS.message = "accountId must not be empty"
        | Ok () -> false)
       &&
       (manager.WS.allowed_workspaces := Some [ "acct-9" ];
        let denied =
          match WS.validate_workspace_switch manager "owner-user-1" "acct-2" with
          | Error e ->
              e.AS.kind = "PermissionDenied"
              && e.AS.message = "Login is restricted to workspace id(s) acct-9."
          | Ok () -> false
        in
        manager.WS.allowed_workspaces := None;
        denied)
     in
     let switch_ok =
       match WS.switch_workspace manager "owner-user-1" "acct-2" with
       | Error _ -> false
       | Ok switched ->
           switched.WS.accounts <> []
           && (List.hd switched.WS.accounts).WS.workspace_id = Some "acct-2"
           &&
           (match AS.committed_load_account_grant storage with
            | Ok (Some grant) ->
                (match grant.P.Codex_auth.tokens with
                 | Some tokens -> tokens.P.Codex_auth.account_id = Some "acct-2"
                 | None -> false)
            | _ -> false)
           &&
           (match !last_request with
            | Some req ->
                req.P.Codex_transport.url
                = "https://example.test/accounts/switch-workspace-token"
                && List.mem_assoc "originator" req.P.Codex_transport.headers
                && List.mem_assoc "authorization" req.P.Codex_transport.headers
            | None -> false)
           && WS.rollback_workspace_switch manager switched = Ok ()
           &&
           (match AS.committed_load_account_grant storage with
            | Ok (Some grant) ->
                (match grant.P.Codex_auth.tokens with
                 | Some tokens -> tokens.P.Codex_auth.account_id = Some "acct-1"
                 | None -> false)
            | _ -> false)
     in
     let rejection_ok =
       match
         P.Codex_saved_accounts.exchange_workspace_token
           ~send:(fun _ ->
             Ok { P.Codex_transport.status = 403; headers = []; body = "" })
           ~chatgpt_base_url:"https://example.test" ~access_token:"t"
           ~workspace_id:"acct-2" ~user_id:"user-1"
       with
       | Error e ->
           e.P.Codex_saved_accounts.message
           = "Workspace switch was rejected (HTTP 403 Forbidden)"
       | Ok _ -> false
     in
     let routing_ok =
       let provider =
         {
           WS.base_url = "https://chatgpt.com/backend-api/codex?x=1";
           headers = [ (WS.account_routing_header, "us_cr") ];
         }
       in
       WS.apply_workspace_routing provider
         {
           WS.chatgpt_account_id = "acct-2";
           backend_origin = "https://eu.example.test:8443";
           account_routing_override = "us";
         }
       = Ok ()
       && provider.WS.base_url
          = "https://eu.example.test:8443/backend-api/codex?x=1"
       && provider.WS.headers = [ (WS.account_routing_header, "us") ]
       && WS.apply_workspace_routing provider
            {
              WS.chatgpt_account_id = "acct-2";
              backend_origin = "https://eu.example.test";
              account_routing_override = "NO_CONSTRAINT";
            }
          = Ok ()
       && provider.WS.headers = []
       &&
       (match
          WS.apply_workspace_routing provider
            {
              WS.chatgpt_account_id = "acct-2";
              backend_origin = "http://eu.example.test";
              account_routing_override = "us";
            }
        with
        | Error e -> e.AS.message = "invalid workspace backend origin"
        | Ok () -> false)
     in
     saved && validate_ok && switch_ok && rejection_ok && routing_ok
     && WS.registry_count = 39);
  check "r28 oauth session resolve/refresh/logout/strict本体"
    (let home = r28_home "oauth" in
     let config : P.Codex_provider_info.oauth_session_config =
       {
         authorization_url = "https://example.test/authorize";
         token_url = "https://example.test/token";
         device_authorization_url = None;
         client_id = "client-1";
         resource = None;
         scopes = [ "openid" ];
         redirect_port = None;
         credentials_store = P.Codex_provider_info.File;
       }
     in
     let counter = ref 0 in
     let send (_req : P.Codex_transport.http_request) =
       incr counter;
       Ok
         {
           P.Codex_transport.status = 200;
           headers = [];
           body =
             Printf.sprintf
               "{\"access_token\":\"access-%d\",\"token_type\":\"Bearer\",\"refresh_token\":\"refresh-%d\",\"expires_in\":3600}"
               !counter !counter;
         }
     in
     match
       OSE.manager_create ~config ~codex_home:home ~factory_id:"r28-a" ~send
         ~load_key:(fun ~service:_ ~account:_ -> Ok None)
         ~save_key:(fun ~service:_ ~account:_ ~value:_ -> Ok ())
         ()
     with
     | Error _ -> false
     | Ok manager ->
         let passive = OSE.without_interactive_login manager in
         let missing_ok =
           (match OSE.resolve_access_token passive with
            | Error e -> OSE.is_login_required e
            | Ok _ -> false)
           && OSE.snapshot_status manager = OSE.Not_ready
           && OSE.needs_login manager = Ok true
         in
         let expired : P.Codex_oauth_session_store.stored_token =
           {
             access_token = "access-0";
             authorization_id = Some "grant-1";
             refresh_token = Some "refresh-0";
             expires_at = Some 1L;
           }
         in
         let seeded =
           P.Codex_oauth_session_store.storage_save manager.OSE.storage
             (OSE.credential_id manager) expired
           = Ok ()
         in
         let resolve_ok =
           OSE.resolve_access_token passive = Ok "access-1"
           && OSE.snapshot_status manager = OSE.Succeeded
           && OSE.authorization_id manager = Ok "grant-1"
           && OSE.refresh_access_token passive "access-1" = Ok "access-2"
         in
         let request = OSE.begin_request passive in
         let request_ok =
           (match OSE.request_credentials request with
            | Ok credentials ->
                credentials.OSE.credentials_access_token = "access-2"
                && credentials.OSE.credentials_authorization_id
                   = Some "grant-1"
            | Error _ -> false)
           && OSE.request_reject_credentials request
           && OSE.request_is_recovering request
           && not (OSE.request_reject_credentials request)
         in
         let strict_ok =
           P.Codex_oauth_session_store.stored_token_of_json
             (J.obj
                [
                  ("access_token", J.str "a");
                  ("expires_at", J.str "soon");
                ])
           = None
           && P.Codex_oauth_session_store.stored_token_of_json
                (J.obj
                   [ ("access_token", J.str "a"); ("access_token", J.str "b") ])
              = None
           && P.Codex_oauth_session_store.token_response_of_json
                (J.obj
                   [
                     ("access_token", J.str "a");
                     ("expires_in", J.int (-1));
                   ])
              = None
           &&
           (match
              P.Codex_oauth_session_store.token_response_into_stored
                ~now:Int64.max_int
                {
                  P.Codex_oauth_session_store.tr_access_token = "a";
                  tr_token_type = None;
                  tr_refresh_token = None;
                  tr_expires_in = Some 10L;
                }
                None
            with
            | Error message ->
                message = "provider OAuth token expiry overflows"
            | Ok _ -> false)
         in
         let logout_ok =
           OSE.logout manager = Ok true
           && OSE.snapshot_status manager = OSE.Not_ready
           &&
           (match OSE.authorization_id manager with
            | Error e -> OSE.is_login_required e
            | Ok _ -> false)
         in
         missing_ok && seeded && resolve_ok && request_ok && strict_ok
         && logout_ok && OSE.registry_count = 66);
  check "r28 oauth browser callback/replace-login本体"
    (let home = r28_home "browser" in
     let config : P.Codex_provider_info.oauth_session_config =
       {
         authorization_url = "https://example.test/authorize?tenant=acme";
         token_url = "https://example.test/token";
         device_authorization_url = None;
         client_id = "client-2";
         resource = None;
         scopes = [];
         redirect_port = None;
         credentials_store = P.Codex_provider_info.File;
       }
     in
     let counter = ref 0 in
     let send (_req : P.Codex_transport.http_request) =
       incr counter;
       Ok
         {
           P.Codex_transport.status = 200;
           headers = [];
           body =
             Printf.sprintf
               "{\"access_token\":\"browser-%d\",\"expires_in\":3600}" !counter;
         }
     in
     match
       OSE.manager_create ~config ~codex_home:home ~factory_id:"r28-b" ~send
         ~load_key:(fun ~service:_ ~account:_ -> Ok None)
         ~save_key:(fun ~service:_ ~account:_ ~value:_ -> Ok ())
         ()
     with
     | Error _ -> false
     | Ok manager ->
         let seen_url = ref "" in
         manager.OSE.open_browser_hook :=
           (fun url ->
             seen_url := url;
             let query =
               match String.index_opt url '?' with
               | Some i ->
                   String.sub url (i + 1) (String.length url - i - 1)
               | None -> ""
             in
             let params =
               P.Codex_encoding_utilities.decode_query query
             in
             let redirect =
               Option.value (List.assoc_opt "redirect_uri" params) ~default:""
             in
             let state =
               Option.value (List.assoc_opt "state" params) ~default:""
             in
             (* http://127.0.0.1:PORT/callback *)
             let port =
               let authority =
                 String.sub redirect 7 (String.length redirect - 7)
               in
               match String.split_on_char '/' authority with
               | host_port :: _ -> (
                   match String.split_on_char ':' host_port with
                   | [ _; port ] -> int_of_string port
                   | _ -> 0)
               | [] -> 0
             in
             let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
             Unix.connect fd
               (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
             let request =
               Printf.sprintf
                 "GET /callback?code=code-1&state=%s HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n"
                 state
             in
             ignore
               (Unix.write fd (Bytes.of_string request) 0
                  (String.length request));
             let buffer = Bytes.create 4096 in
             ignore (Unix.read fd buffer 0 (Bytes.length buffer));
             Unix.close fd);
         let login_ok =
           OSE.login_with_browser manager ~cancelled:(fun () -> false)
             !(manager.OSE.open_browser_hook)
           = Ok ()
           && String.contains !seen_url '&'
           && OSE.snapshot_status manager = OSE.Succeeded
           && OSE.resolve_access_token (OSE.without_interactive_login manager)
              = Ok "browser-1"
         in
         let first_grant = OSE.authorization_id manager in
         let replace_ok =
           match OSE.try_start_login manager with
           | Error _ -> false
           | Ok attempt -> (
               match
                 OSE.replace_login attempt (fun _candidate candidate_attempt ->
                     OSE.attempt_login candidate_attempt
                       OSE.gateway_login_failure)
               with
               | Error _ -> false
               | Ok () ->
                   OSE.release_attempt attempt;
                   OSE.resolve_access_token
                     (OSE.without_interactive_login manager)
                   = Ok "browser-2"
                   &&
                   (match (first_grant, OSE.authorization_id manager) with
                    | Ok first, Ok second -> first <> second
                    | _ -> false))
         in
         login_ok && replace_ok);

  (* --- round 29: api endpoint + realtime websocket/call execution本体 --- *)
  let module B29 = P.Codex_provider_api_endpoint_execution_semantics in
  let module RT29 = P.Codex_provider_realtime_websocket_execution_semantics in
  let module R29 = P.Codex_retry in
  let r29_provider base_url =
    {
      R29.name = "test";
      base_url;
      query_params = None;
      headers = [];
      retry =
        {
          R29.cfg_max_attempts = 2L;
          cfg_base_delay_ms = 1L;
          cfg_retry_429 = false;
          cfg_retry_5xx = true;
          cfg_retry_transport = true;
        };
      stream_idle_timeout_ms = 5000L;
    }
  in
  check "r29 endpoint session/models/usage/images/search/memories本体"
    (let requests = ref [] in
     let transport : B29.transport =
       {
         B29.execute =
           (fun req ->
             requests := req :: !requests;
             let body, headers =
               if String.contains req.B29.url 'm' && Filename.basename req.B29.url = "models?client_version=0.99.0" then
                 ("{\"models\":[]}", [ ("etag", "\"abc\"") ])
               else if Filename.basename req.B29.url = "me" then
                 ( "{\"reached\":false,\"usage_periods\":[{\"period\":\"month\",\"period_start\":100,\"period_end\":200,\"current_usage_amount\":{\"amount\":\"1.005\",\"unit\":\"usd\"},\"effective_usage_limit\":{\"amount\":\"2.00\",\"unit\":\"usd\"}}]}",
                   [] )
               else if Filename.basename req.B29.url = "generations" then
                 ( "{\"created\":1,\"data\":[{\"b64_json\":\"AA==\"}]}",
                   [ ("x-codex-imagegen-request-id", "img-1") ] )
               else if Filename.basename req.B29.url = "trace_summarize" then
                 ("{\"output\":[{\"trace_summary\":\"s\",\"memory_summary\":\"m\"}]}", [])
               else ("{\"output\":\"search result\",\"results\":[]}", [])
             in
             Ok { B29.status = 200; headers; body });
         stream =
           (fun _ ~deadline_ms:_ ->
             Error (B29.Build_error "stream should not run"));
         without_request_logging = false;
       }
     in
     let auth_attempts = ref 0 in
     let auth =
       B29.auth_provider_of_add (fun headers ->
           incr auth_attempts;
           if !auth_attempts = 1 then
             Error (B29.Auth_transient "retry authentication")
           else Ok (B29.headers_insert headers "authorization" "Bearer t"))
     in
     let provider = r29_provider "https://example.com/api/codex" in
     let models =
       B29.models_client_new ~sleep_ms:(fun _ -> ()) transport provider auth
     in
     let request_url = B29.models_request_url provider "0.99.0" in
     let models_ok =
       request_url
       = "https://example.com/api/codex/models?client_version=0.99.0"
       &&
       match
         B29.models_list_models models request_url [] (Some 64)
       with
       | Ok ([], Some "\"abc\"") ->
           (* auth retry re-applied; body limit survived *)
           !auth_attempts = 2
           && (List.hd !requests).B29.response_body_limit_bytes = Some 64
       | _ -> false
     in
     let catalog_ok =
       let provider =
         {
           provider with
           R29.query_params = Some [ ("api-version", "2026 09") ];
         }
       in
       B29.models_catalog_request_url provider
         "https://catalog.example/codex/models?deployment=one" "1.2.3"
       = Ok
           "https://catalog.example/codex/models?deployment=one&api-version=2026+09&client_version=1.2.3"
       && Result.is_error
            (B29.models_catalog_request_url provider "/codex/models" "1.2.3")
     in
     let usage_ok =
       match
         B29.get_current_user_usage ~sleep_ms:(fun _ -> ()) transport
           provider B29.dummy_auth "https://example.com/usage/me"
       with
       | Ok spend ->
           (* 1.005/2.00 = 50.25% -> 50; ties-to-even checked below *)
           spend.B29.used_percent = Some 50 && spend.B29.resets_at = 200L
           &&
           (match
              B29.decode_usage
                "{\"reached\":true,\"usage_periods\":[{\"period\":\"month\",\"period_start\":0,\"period_end\":10,\"current_usage_amount\":{\"amount\":\"0.01\",\"unit\":\"usd\"},\"effective_usage_limit\":{\"amount\":\"2.00\",\"unit\":\"usd\"}}]}"
            with
            | Some spend -> spend.B29.used_percent = Some 0
            | None -> false)
           && B29.decode_usage "{\"reached\":true,\"usage_periods\":[]}"
              = None
       | Error _ -> false
     in
     let images =
       B29.images_client_new ~sleep_ms:(fun _ -> ()) transport provider
         B29.dummy_auth
     in
     let image_request =
       {
         P.Codex_api_endpoints.prompt = "cat";
         output_gif = None;
         background = None;
         model = "gpt-image-1";
         n = Some 1L;
         quality = None;
         size = None;
       }
     in
     let images_ok =
       match B29.images_generate images image_request [] with
       | Ok (_resp, Some "img-1") -> true
       | _ -> false
     in
     let search_ok =
       let client =
         B29.search_client_new ~sleep_ms:(fun _ -> ()) transport provider
           B29.dummy_auth
       in
       Result.is_ok (B29.search_search client (J.obj []) [])
       && Filename.basename (List.hd !requests).B29.url = "search"
     in
     let memories_ok =
       let client =
         B29.memories_client_new ~sleep_ms:(fun _ -> ()) transport provider
           B29.dummy_auth
       in
       match B29.memories_summarize client (J.obj []) [] with
       | Ok [ _ ] -> true
       | _ -> false
     in
     models_ok && catalog_ok && usage_ok && images_ok && search_ok
     && memories_ok && B29.registry_count = 58);
  check "r29 responses stream observer/tool-splice/redirect本体"
    (let stream_requests = ref [] in
     let attempt = ref 0 in
     let transport : B29.transport =
       {
         B29.execute =
           (fun _ -> Error (B29.Build_error "execute should not run"));
         stream =
           (fun req ~deadline_ms:_ ->
             incr attempt;
             stream_requests := req :: !stream_requests;
             if !attempt = 1 then
               Error
                 (B29.Http_error
                    {
                      status = 307;
                      url = Some req.B29.url;
                      headers = Some [ ("location", "https://x/responses") ];
                      body = None;
                      retry_after_ms = None;
                    })
             else
               let chunks =
                 ref
                   [
                     "data: {\"type\":\"response.created\",\"response\":{\"id\":\"r1\"}}\n\n";
                     "data: {\"type\":\"response.completed\",\"response\":{\"id\":\"r1\"}}\n\n";
                   ]
               in
               Ok
                 {
                   B29.stream_status = 200;
                   stream_headers = [ ("x-codex-turn-state", "ts-1") ];
                   next_chunk =
                     (fun () ->
                       match !chunks with
                       | [] -> Ok None
                       | chunk :: rest ->
                           chunks := rest;
                           Ok (Some chunk));
                 });
         without_request_logging = false;
       }
     in
     let client =
       B29.responses_client_new ~sleep_ms:(fun _ -> ()) transport
         (r29_provider "https://example.com/v1") B29.dummy_auth
     in
     let request =
       J.obj
         [
           ( "input",
             J.arr
               [
                 J.obj
                   [
                     ( "internal_chat_message_metadata_passthrough",
                       J.obj
                         [
                           ( "executed_tool_calls",
                             J.arr
                               [
                                 J.obj
                                   [
                                     ("name", J.str "exec");
                                     ("arguments", J.str "{}");
                                   ];
                               ] );
                         ] );
                   ];
               ] );
         ]
     in
     let observed = ref "" in
     let turn_state = ref None in
     let options =
       {
         B29.default_responses_options with
         session_id = Some "sess-1";
         thread_id = Some "thread-1";
         tool_results =
           [
             ( 0,
               0,
               {
                 B29.tool_result_json = "\"done\"";
                 tool_result_compact_bytes = 6;
                 nested_call_id_json = None;
               } );
           ];
         turn_state = Some turn_state;
       }
     in
     match
       B29.responses_stream_request_with_observer client request options
         (fun bytes -> observed := bytes)
     with
     | Error _ -> false
     | Ok stream ->
         let first_body =
           B29.request_body_bytes (List.nth !stream_requests 1).B29.body
         in
         let second_body =
           B29.request_body_bytes (List.hd !stream_requests).B29.body
         in
         let contains haystack needle =
           let rec go i =
             i + String.length needle <= String.length haystack
             && (String.sub haystack i (String.length needle) = needle
                 || go (i + 1))
           in
           go 0
         in
         (* observer saw the un-spliced body; attempt 1 carried the
            private splice; the redirect restart dropped it *)
         (not (contains !observed "tool_result"))
         && Option.value first_body ~default:"" |> fun b ->
            contains b "\"tool_result\":\"done\""
            && not (contains (Option.value second_body ~default:"") "tool_result")
            && B29.headers_get (List.hd !stream_requests).B29.headers
                 "x-client-request-id"
               = Some "thread-1"
            &&
            (match stream.B29.next_event () with
             | Ok (Some (P.Codex_sse.Created _)) ->
                 !turn_state = Some "ts-1"
                 &&
                 (match stream.B29.next_event () with
                  | Ok (Some (P.Codex_sse.Completed _)) -> true
                  | _ -> false)
             | _ -> false));
  check "r29 realtime call/sideband/transcript本体"
    (let requests = ref [] in
     let transport : B29.transport =
       {
         B29.execute =
           (fun req ->
             requests := req :: !requests;
             if Filename.basename req.B29.url = "connections" then
               Ok
                 {
                   B29.status = 200;
                   headers = [];
                   body =
                     "{\"call_id\":\"live_abc\",\"transport\":{\"type\":\"webrtc\",\"sdp\":\"answer\"}}";
                 }
             else
               Ok
                 {
                   B29.status = 201;
                   headers =
                     [ ("location", "/v1/realtime/calls/rtc_123?x=1") ];
                   body = "v=0 answer";
                 });
         stream =
           (fun _ ~deadline_ms:_ ->
             Error (B29.Build_error "stream should not run"));
         without_request_logging = false;
       }
     in
     let config parser : P.Codex_realtime.session_config =
       {
         instructions = "hi";
         initial_items = [];
         delegation_ack_filler = None;
         model = Some "gpt-realtime-1.5";
         session_id = Some "sess-9";
         event_parser = parser;
         session_mode = P.Codex_realtime.Conversational;
         output_modality = P.Codex_realtime.Audio_modality;
       }
     in
     let api_client =
       RT29.realtime_call_client_new ~sleep_ms:(fun _ -> ()) transport
         (r29_provider "https://api.openai.com/v1") B29.dummy_auth
     in
     let call_ok =
       match
         RT29.realtime_call_create_with_session api_client "offer"
           (config P.Codex_realtime.V1)
       with
       | Ok answer ->
           answer.P.Codex_realtime.call_id = "rtc_123"
           && answer.P.Codex_realtime.sdp = "v=0 answer"
           &&
           let req = List.hd !requests in
           String.contains req.B29.url '?'
           && B29.headers_get req.B29.headers "content-type"
              = Some "multipart/form-data; boundary=codex-realtime-call-boundary"
       | Error _ -> false
     in
     let v2_rejected =
       Result.is_error
         (RT29.realtime_call_create_with_session api_client "offer"
            (config P.Codex_realtime.Realtime_v2))
     in
     let local_ok =
       match
         RT29.realtime_call_create_local_voice api_client "offer" "thread-1"
           "gpt-live" []
       with
       | Ok answer ->
           answer.P.Codex_realtime.call_id = "live_abc"
           && (List.hd !requests).B29.timeout_ms = Some 20_000L
       | Error _ -> false
     in
     let url_ok =
       RT29.websocket_url_from_api_url_for_call "https://api.openai.com/v1"
         None P.Codex_realtime.V1 P.Codex_realtime.Conversational "rtc_1"
       = Ok "wss://api.openai.com/v1/realtime?intent=quicksilver&call_id=rtc_1"
       && RT29.websocket_url_from_api_url_for_call "https://api.openai.com/v1"
            None P.Codex_realtime.Frameless_bidi
            P.Codex_realtime.Conversational "live_1"
          = Ok "wss://api.openai.com/v1/live/live_1"
       && Result.is_error
            (RT29.websocket_url_from_api_url_for_call
               "https://api.openai.com/v1" None
               P.Codex_realtime.Frameless_bidi
               P.Codex_realtime.Conversational "..")
       && P.Codex_realtime.webrtc_sideband_url
            ~base_url:"https://api.openai.com/v1" ~call_id:"rtc_1"
          = "wss://api.openai.com/v1/realtime?call_id=rtc_1"
     in
     (* sideband: caller channels drive writer/events *)
     let sideband = RT29.sideband_transport_create () in
     let connection =
       RT29.connection_from_sideband sideband P.Codex_realtime.Frameless_bidi
     in
     ignore
       (RT29.channel_send sideband.RT29.incoming
          "{\"type\":\"session.started\",\"session\":{\"id\":\"s1\"}}");
     ignore
       (RT29.channel_send sideband.RT29.incoming
          "{\"type\":\"input_transcript.added\",\"item\":{\"text\":\"hel\"}}");
     ignore
       (RT29.channel_send sideband.RT29.incoming
          "{\"type\":\"turn.done\",\"turn\":{\"role\":\"user\",\"transcript\":\"hello\"}}");
     let events = RT29.connection_events connection in
     let _started = RT29.events_next_event events in
     let _delta = RT29.events_next_event events in
     let done_event = RT29.events_next_event events in
     let transcript_ok =
       match done_event with
       | Ok (Some (P.Codex_realtime.Input_transcript_done "hello")) ->
           RT29.events_take_transcript_tail events
           = [ { P.Codex_realtime.role = "user"; text = "hello" } ]
       | _ -> false
     in
     let writer = RT29.connection_writer connection in
     let send_ok =
       Result.is_ok
         (RT29.writer_send_conversation_item_create writer
            (String.make 1200 'x') P.Codex_realtime.User_role)
       &&
       (* 1200 bytes chunk into 500+500+200 frames *)
       (match
          ( RT29.channel_recv sideband.RT29.outgoing,
            RT29.channel_recv sideband.RT29.outgoing,
            RT29.channel_recv sideband.RT29.outgoing )
        with
        | Some _, Some _, Some _ -> true
        | _ -> false)
     in
     RT29.writer_close_sideband_input writer;
     call_ok && v2_rejected && local_ok && url_ok && transcript_ok && send_ok
     && RT29.registry_count = 64);
  check "r29 realtime websocket loopback + probe本体"
    (let listen = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     Unix.setsockopt listen Unix.SO_REUSEADDR true;
     Unix.bind listen (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
     Unix.listen listen 4;
     let port =
       match Unix.getsockname listen with
       | Unix.ADDR_INET (_, port) -> port
       | _ -> assert false
     in
     let server_frames = ref [] in
     let server =
       Thread.create
         (fun () ->
           for _round = 1 to 2 do
             let fd, _ = Unix.accept listen in
             let buf = Bytes.create 8192 in
             let head = ref "" in
             while
               not
                 (let s = !head in
                  String.length s >= 4
                  && String.sub s (String.length s - 4) 4 = "\r\n\r\n")
             do
               let n = Unix.read fd buf 0 (Bytes.length buf) in
               head := !head ^ Bytes.sub_string buf 0 n
             done;
             let key =
               String.split_on_char '\n' !head
               |> List.find_map (fun line ->
                      let lower = String.lowercase_ascii line in
                      if
                        String.length lower > 18
                        && String.sub lower 0 18 = "sec-websocket-key:"
                      then
                        Some
                          (String.trim
                             (String.sub line 18 (String.length line - 18)))
                      else None)
               |> Option.get
             in
             let accept =
               P.Codex_age.b64_encode_padded
                 (P.Codex_encoding_utilities.sha1
                    (key ^ "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"))
             in
             let response =
               Printf.sprintf
                 "HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: Upgrade\r\nsec-websocket-accept: %s\r\nx-request-id: req-9\r\nx-reasoning-included: true\r\nopenai-model: gpt-x\r\n\r\n"
                 accept
             in
             ignore (Unix.write fd (Bytes.of_string response) 0 (String.length response));
             if
               let first_line =
                 List.hd (String.split_on_char '\n' !head)
               in
               String.length first_line > 17
               && String.sub first_line 0 17 = "GET /v1/responses"
             then begin
               Unix.sleepf 0.05;
               let close = "\x88\x02\x03\xe8" in
               ignore (Unix.write fd (Bytes.of_string close) 0 4);
               Unix.sleepf 0.05;
               (try Unix.close fd with Unix.Unix_error _ -> ())
             end
             else begin
             (* read one client frame (masked text) *)
             let frame_head = Bytes.create 2 in
             let rec read_exact offset len =
               if offset < len then
                 let n = Unix.read fd frame_head offset (len - offset) in
                 read_exact (offset + n) len
             in
             (try
                read_exact 0 2;
                let len0 = Char.code (Bytes.get frame_head 1) land 0x7f in
                let len =
                  if len0 = 126 then begin
                    let ext = Bytes.create 2 in
                    let rec read_ext offset =
                      if offset < 2 then
                        let n = Unix.read fd ext offset (2 - offset) in
                        read_ext (offset + n)
                    in
                    read_ext 0;
                    (Char.code (Bytes.get ext 0) lsl 8)
                    lor Char.code (Bytes.get ext 1)
                  end
                  else len0
                in
                let mask = Bytes.create 4 in
                let rec read_mask offset =
                  if offset < 4 then
                    let n = Unix.read fd mask offset (4 - offset) in
                    read_mask (offset + n)
                in
                read_mask 0;
                let payload = Bytes.create len in
                let rec read_payload offset =
                  if offset < len then
                    let n = Unix.read fd payload offset (len - offset) in
                    read_payload (offset + n)
                in
                read_payload 0;
                let text =
                  String.mapi
                    (fun i c ->
                      Char.chr
                        (Char.code c
                         lxor Char.code (Bytes.get mask (i mod 4))))
                    (Bytes.to_string payload)
                in
                server_frames := text :: !server_frames;
                (* reply session.updated then close normal *)
                let reply =
                  "{\"type\":\"session.updated\",\"session\":{\"id\":\"sess-1\",\"instructions\":\"hi\"}}"
                in
                let frame =
                  String.make 1 '\x81'
                  ^ String.make 1 (Char.chr (String.length reply))
                  ^ reply
                in
                ignore (Unix.write fd (Bytes.of_string frame) 0 (String.length frame));
                Unix.sleepf 0.05;
                let close = "\x88\x02\x03\xe8" in
                ignore (Unix.write fd (Bytes.of_string close) 0 4)
              with Unix.Unix_error _ -> ());
             Unix.sleepf 0.05;
             (try Unix.close fd with Unix.Unix_error _ -> ())
             end
           done)
         ()
     in
     let base = Printf.sprintf "http://127.0.0.1:%d/v1" port in
     let client =
       RT29.realtime_client_new ~sleep_ms:(fun _ -> ()) (r29_provider base)
     in
     let config : P.Codex_realtime.session_config =
       {
         instructions = "hi";
         initial_items = [];
         delegation_ack_filler = None;
         model = Some "gpt-realtime-1.5";
         session_id = Some "sess-1";
         event_parser = P.Codex_realtime.V1;
         session_mode = P.Codex_realtime.Conversational;
         output_modality = P.Codex_realtime.Audio_modality;
       }
     in
     let connect_ok =
       match RT29.realtime_client_connect client config [] [] with
       | Error _ -> false
       | Ok connection -> (
           match RT29.connection_next_event connection with
           | Ok
               (Some
                  (P.Codex_realtime.Session_updated
                     { realtime_session_id = "sess-1"; _ })) ->
               (* server got the session.update initialize frame *)
               List.exists
                 (fun frame ->
                   String.length frame > 20
                   && String.sub frame 0 20 = "{\"type\":\"session.upd")
                 !server_frames
               &&
               (match RT29.connection_next_event connection with
                | Ok None -> true
                | _ -> false)
           | _ -> false)
     in
     let probe_client =
       B29.responses_websocket_client_new (r29_provider base) B29.dummy_auth
     in
     let probe_ok =
       match
         B29.probe_handshake probe_client [] []
           ~immediate_close_timeout_ms:2000L
       with
       | Ok probe ->
           probe.B29.probe_status = 101 && probe.B29.reasoning_included
           && probe.B29.server_model_present
           && B29.headers_get probe.B29.probe_headers "x-request-id"
              = Some "req-9"
           &&
           (match probe.B29.immediate_close with
            | Some close -> close.B29.close_code = "1000"
            | None -> false)
       | Error _ -> false
     in
     Thread.join server;
     Unix.close listen;
     connect_ok && probe_ok);

  (* --- round 30: provider auth/request execution --- *)
  check "r30 auth provider/combined/gateway/shared/client"
    (let module E = P.Codex_provider_auth_request_execution_semantics in
     let module Info = P.Codex_provider_info in
     let bearer =
       E.bearer_auth_provider
         {
           E.bearer_token = Some "tok\nbad";
           bearer_account_id = Some "acct-1";
           bearer_is_fedramp = true;
         }
     in
     let bearer_ok =
       match E.to_auth_headers bearer with
       | Ok hdrs ->
           E.headers_get hdrs "authorization" = None
           && E.headers_get hdrs "chatgpt-account-id" = Some "acct-1"
           && E.headers_get hdrs "x-openai-fedramp" = Some "true"
       | Error _ -> false
     in
     let info =
       {
         Info.default with
         Info.name = "OpenAI";
         requires_openai_auth = true;
         auth =
           Some
             {
               Info.auth_command = "true";
               auth_args = [];
               auth_timeout_ms = None;
               auth_refresh_interval_ms = None;
               auth_cwd = None;
             };
       }
     in
     let first_party_ok =
       not (P.Codex_provider_runtime.provider_uses_first_party_auth_path info)
     in
     let gateway =
       {
         E.gateway_header_list = [ ("x-gateway", "g") ];
         gateway_bindings = [ (fun () -> true) ];
         gateway_binding_ids = [ "binding" ];
       }
     in
     let combined =
       E.combined_auth_provider
         (E.bearer_auth_provider (E.bearer_new "primary"))
         (Some "x-openai-auth") gateway
     in
     let combined_ok =
       (match combined.E.add_auth_headers [] with
       | Ok hdrs ->
           E.headers_get hdrs "authorization" = None
           && E.headers_get hdrs "x-openai-auth" = Some "Bearer primary"
           && E.headers_get hdrs "x-gateway" = Some "g"
       | Error _ -> false)
       &&
       match combined.E.add_auth_headers [ ("authorization", "caller") ] with
       | Error (E.Auth_build _) -> true
       | _ -> false
     in
     let export =
       E.gateway_export_new
         ~run:(fun _ -> Ok "  exported-token\n")
         { Info.command = "true"; args = []; timeout_ms = 1000L }
     in
     let export_ok =
       E.gateway_export_token export = Ok "exported-token"
       && E.gateway_export_token export = Ok "exported-token"
     in
     E.gateway_export_invalidate export;
     let cache = E.weak_cache_new () in
     let first = E.weak_cache_get_or_create cache "k" (fun () -> ref 1) in
     let shared_ok =
       E.weak_cache_get_or_create cache "k" (fun () -> ref 2) == first
     in
     let routing_ok =
       match
         E.apply_workspace_routing ~base_url:"https://chatgpt.com/backend-api/codex?x=1"
           ~headers:[]
           { E.chatgpt_account_id = "acct-1"; backend_origin = "https://us.chatgpt.com"; account_routing_override = "us" }
       with
       | Ok (url, hdrs) ->
           url = "https://us.chatgpt.com/backend-api/codex?x=1"
           && E.headers_get hdrs E.account_routing_header = Some "us"
       | Error _ -> false
     in
     bearer_ok && first_party_ok && combined_ok && export_ok && shared_ok
     && routing_ok && E.registry_count = 56);

  check "r30 configured provider/request/usage/local"
    (let module E = P.Codex_provider_auth_request_execution_semantics in
     let module C = P.Codex_provider_configured_provider_execution_semantics in
     let module Info = P.Codex_provider_info in
     let module M = P.Codex_auth_modes in
     let auth = ref (Some (M.api_key_auth_of_key "sk-test")) in
     let manager =
       E.make_auth_manager ~auth_cached:(fun () -> !auth) ()
     in
     let info =
       {
         Info.default with
         Info.name = "gateway-custom";
         requires_openai_auth = true;
         usage_url = Some "https://gateway.example/usage?plan=pro";
         query_params = Some [ ("team", "a") ];
       }
     in
     let provider =
       C.create_configured_provider info (Some manager) None
         ~gateway_session_for:(fun _ _ -> Error "unused")
         ~workspace_routing:(fun _ ~provider_base_url:_ ~chatgpt_base_url:_
                              ~previously_routed:_ ~session:_ -> Ok None)
         ~select_runtime:(fun _ _ _ -> Error "unused")
     in
     let account_ok =
       match provider.C.account_state () with
       | Ok state -> state.C.account = Some C.Account_api_key
       | Error _ -> false
     in
     let approval_ok =
       provider.C.approval_review_preferred_model ()
       = C.api_key_approval_review_preferred_model
     in
     let request_ok =
       match
         C.resolve_request provider None None "factory" ~version:"9.9"
       with
       | Ok request ->
           E.headers_get
             request.C.request_api_provider.P.Codex_retry.headers "version"
           = Some "9.9"
           && request.C.request_redirect_policy = E.Default_redirect
       | Error _ -> false
     in
     let usage_ok =
       match
         C.read_provider_usage info manager
           ~send:(fun ~url ~headers:_ ~redirect_policy ->
             if
               url = "https://gateway.example/usage?plan=pro&team=a"
               && redirect_policy = E.Reject_redirect
             then C.Usage_http 404
             else C.Usage_other_error)
           ~decode:(fun _ -> Ok "spend")
           ~gateway_session_for:(fun _ _ -> Error "unused")
           ~workspace_routing:(fun _ ~provider_base_url:_ ~chatgpt_base_url:_
                                ~previously_routed:_ ~session:_ -> Ok None)
           ~select_runtime:(fun _ _ _ -> Error "unused")
           ~bedrock_provider:(fun _ _ -> provider)
           ~gcp_provider:(fun _ _ -> provider)
       with
       | Ok None -> true
       | _ -> false
     in
     let manager_kind_ok =
       match provider.C.models_manager_with_settings None "default" with
       | C.Endpoint_manager { provider_catalog = false; _ } -> true
       | _ -> false
     in
     account_ok && approval_ok && request_ok && usage_ok && manager_kind_ok
     && C.registry_count = 52);



  check "r31 bedrock auth source/catalog/export"
    (let module BG = P.Codex_provider_bedrock_gcp_execution_semantics in
     let module Info = P.Codex_provider_info in
     let module E = P.Codex_provider_auth_request_execution_semantics in
     let module M = P.Codex_auth_modes in
     let env pairs name = List.assoc_opt name pairs in
     let info = Info.create_amazon_bedrock_provider None in
     let source_ok =
       BG.auth_source ~getenv:(env [ ("AWS_BEARER_TOKEN_BEDROCK", " tok ") ])
         info None
       = BG.Env_bearer_token
       && BG.auth_source
            ~getenv:
              (env
                 [ ("AWS_ACCESS_KEY_ID", "id");
                   ("AWS_SECRET_ACCESS_KEY", "secret") ])
            info None
          = BG.Env_aws_credentials
       && BG.auth_source ~getenv:(env [ ("AWS_ACCESS_KEY_ID", "id") ]) info
            None
          = BG.Aws_sdk
     in
     let catalog = BG.static_model_catalog () in
     let catalog_ok =
       List.length catalog = 12
       && (List.hd catalog).P.Codex_models.slug = "openai.gpt-6.3-astra"
       && List.length (BG.static_gov_model_catalog ()) = 2
       && List.length (BG.static_runtime_model_catalog ()) = 22
       && List.exists
            (fun m ->
              m.P.Codex_models.slug = "openai.gpt-6-astra"
              && List.exists
                   (fun t -> t.P.Codex_models.id = "ultrafast")
                   m.service_tiers)
            catalog
     in
     let runs = ref 0 in
     let exporter =
       BG.aws_credential_export_new
         ~run:(fun _ ->
           incr runs;
           Ok
             "{\"Credentials\":{\"AccessKeyId\":\"AKID\",\"SecretAccessKey\":\"secret\",\"SessionToken\":\"tok\"}}")
         ~now:(fun () -> 1000.0)
         { Info.command = "export"; args = []; timeout_ms = 1000L }
     in
     let export_ok =
       (match BG.credential_export_credentials exporter with
       | Ok keys -> keys.P.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id = "AKID"
       | Error _ -> false)
       && (match BG.credential_export_credentials exporter with
          | Ok _ -> !runs = 1
          | Error _ -> false)
       && (match
             BG.cached_credentials_from_output ~now:1000.0
               "{\"AccessKeyId\":\" \",\"SecretAccessKey\":\"x\"}"
           with
          | Error e -> e.BG.io_message = "AWS credential export returned empty access keys"
          | Ok _ -> false)
       && (match
             P.Codex_bedrock.parse_exported_credentials
               "{\"access_key_id\":\"a\",\"secret_access_key\":\"b\"}"
           with
          | Error _ -> true
          | Ok _ -> false)
     in
     let manager =
       E.make_auth_manager
         ~auth_cached:(fun () ->
           Some
             (M.Bedrock_api_key_auth
                { P.Codex_auth.api_key = "bedrock-key"; region = "us-west-2" }))
         ()
     in
     let provider =
       BG.amazon_bedrock_provider_new ~getenv:(env []) info (Some manager)
     in
     let provider_ok =
       BG.bedrock_provider_auth_source provider = BG.Managed_bearer_token
       && BG.bedrock_runtime_base_url provider
          = Ok (Some "https://bedrock-mantle.us-west-2.api.aws/openai/v1")
       && (BG.bedrock_capabilities provider).web_search
       && BG.bedrock_approval_review_preferred_model provider
          = "openai.gpt-5.6-luna"
       && (BG.bedrock_account_state provider).bedrock_uses_managed_credentials
     in
     source_ok && catalog_ok && export_ok && provider_ok
     && BG.registry_count = 62);

  check "r31 gcp provider + bedrock recovery/map"
    (let module BG = P.Codex_provider_bedrock_gcp_execution_semantics in
     let module Info = P.Codex_provider_info in
     let module E = P.Codex_provider_auth_request_execution_semantics in
     let module M = P.Codex_auth_modes in
     let env pairs name = List.assoc_opt name pairs in
     let gcp_info = Info.create_gcp_provider () in
     let gcp =
       BG.gcp_provider_new
         ~getenv:(env [ ("GOOGLE_CLOUD_PROJECT", "proj-1") ])
         gcp_info None
     in
     let gcp_ok =
       BG.gcp_runtime_base_url gcp
       = Ok
           (Some
              "https://aiplatform.googleapis.com/v1/projects/proj-1/locations/global/publishers/openai/v1")
       && (match BG.gcp_api_auth gcp with
          | Error (BG.Invalid_request_error message) ->
              message = BG.gcp_credentials_unavailable_message
          | _ -> false)
       && List.length
            (BG.gcp_models_manager_without_cache gcp None).static_catalog
          = 7
     in
     let manager =
       E.make_auth_manager
         ~auth_cached:(fun () -> Some (M.api_key_auth_of_key "sk-test"))
         ()
     in
     let gcp_authed =
       BG.gcp_provider_new ~getenv:(env []) gcp_info (Some manager)
     in
     let map_ok =
       (match
          BG.map_api_error
            (BG.Transport_build
               "AWS credential export configuration error: bad")
        with
       | BG.Mapped_invalid_request _ -> true
       | _ -> false)
       && BG.is_refreshable_auth_error
            (BG.Transport_http
               { status = 403; body = Some "ExpiredTokenException" })
       && not
            (BG.is_refreshable_auth_error
               (BG.Transport_http { status = 403; body = Some "denied" }))
     in
     let sigv4_ok =
       BG.remove_headers_not_preserved_by_bedrock_mantle
         [ ("session_id", "x"); ("x-client-request-id", "y") ]
       = [ ("x-client-request-id", "y") ]
     in
     gcp_ok && BG.gcp_api_auth gcp_authed <> Error (BG.Invalid_request_error "")
     && map_ok && sigv4_ok);

  check "r31 models endpoint fetch/gates"
    (let module ME = P.Codex_provider_models_endpoint_execution_semantics in
     let module Info = P.Codex_provider_info in
     let module AEP = P.Codex_provider_api_endpoint_execution_semantics in
     let seen_url = ref "" in
     let transport : AEP.transport =
       { execute =
           (fun req ->
             seen_url := req.AEP.url;
             Ok
               { AEP.status = 200;
                 headers = [ ("etag", "\"v1\"") ];
                 body =
                   "{\"models\":[{\"slug\":\"gpt-5.5\"},{\"slug\":\"gpt-6-luna\"}]}" });
         stream =
           (fun _ ~deadline_ms:_ -> Error (AEP.Network_error "unused"));
         without_request_logging = false }
     in
     let info =
       { Info.default with
         Info.name = "gateway-custom";
         base_url = Some "https://gateway.example/v1" }
     in
     let endpoint =
       ME.openai_models_endpoint_new ~send:transport info None None
     in
     let fetch_ok =
       ME.supports_gateway_catalog info
       && ME.is_provider_catalog info
       && (match ME.list_models endpoint "1.2.3" "factory" with
          | Ok response ->
              List.length response.ME.response_models = 2
              && response.response_etag = Some "\"v1\""
              && !seen_url
                 = "https://gateway.example/v1/models?client_version=1.2.3"
          | Error _ -> false)
     in
     let dup_transport : AEP.transport =
       { transport with
         execute =
           (fun _ ->
             Ok
               { AEP.status = 200;
                 headers = [];
                 body = "{\"models\":[{\"slug\":\"a\"},{\"slug\":\"a\"}]}" }) }
     in
     let dup_endpoint =
       ME.openai_models_endpoint_new ~send:dup_transport info None None
     in
     let dup_ok =
       match ME.list_models dup_endpoint "1.2.3" "factory" with
       | Error (ME.Invalid_request message) ->
           message = "model catalog must contain unique, non-empty model slugs"
       | _ -> false
     in
     let openai_info = { Info.default with Info.name = "OpenAI" } in
     let openai_endpoint =
       ME.openai_models_endpoint_new openai_info None None
     in
     let gates_ok =
       ME.is_default_openai_route openai_endpoint
       && ME.supports_api_key_models openai_endpoint
       && not (ME.has_provider_api_key openai_endpoint)
       && ME.endpoint_identity openai_endpoint <> None
       && (match ME.for_originator openai_endpoint "codex_cli_rs" with
          | Some endpoint ->
              endpoint.ME.endpoint_info.Info.http_headers
              = Some [ ("originator", "codex_cli_rs") ]
          | None -> false)
     in
     fetch_ok && dup_ok && gates_ok && ME.registry_count = 44);


  check "r32 http pool policy/redirect/cache"
    (let module HP = P.Codex_provider_http_pool_execution_semantics in
     let controller = HP.network_policy_controller_default () in
     let policy = HP.controller_policy controller in
     let unavailable_ok =
       HP.network_policy_acquire policy "https://api.openai.com/v1"
       = Error HP.Unavailable
     in
     let published =
       HP.controller_publish controller 0
         (HP.Restricted { allowed_hosts = [ "api.openai.com" ] })
     in
     let permit =
       match HP.network_policy_acquire policy "https://api.openai.com/v1" with
       | Ok permit -> permit
       | Error _ -> { HP.inner = None }
     in
     let denied_ok =
       HP.network_policy_acquire policy "https://evil.example/v1"
       = Error HP.Destination_denied
       && HP.network_policy_acquire policy "http://api.openai.com/v1"
          = Error HP.Destination_denied
       && HP.network_policy_acquire_for_unsupported_sdk policy
          = Error HP.Unsupported_transport
     in
     HP.network_policy_invalidate policy;
     let revoked_ok =
       HP.network_permit_check permit = Error HP.Revoked
       && HP.network_policy_revision policy = 1
     in
     (* Pool redirect: cross-origin hop strips sensitive headers,
        route cache reuses one client, default-port origin equal. *)
     let factory =
       HP.factory_with_sensitive_header_protection
         (HP.http_client_factory_new HP.Respect_system_proxy)
     in
     let seen = ref [] in
     let host _plan _route request_logging default_headers =
       Ok
         (HP.transport_client_new ~plan:_plan ~route:_route ~request_logging
            ~default_headers (fun request ->
              seen := request :: !seen;
              if List.length !seen = 1 then
                Ok
                  (HP.http_response_new ~status:302
                     ~headers:
                       [ HP.header "location" "https://other.example:443/next" ]
                     ~body:"" ~url:request.HP.url)
              else
                Ok
                  (HP.http_response_new ~status:200 ~headers:[] ~body:"ok"
                     ~url:request.HP.url)))
     in
     let pool =
       HP.pool_new ~host ~resolve_route:(fun _ -> Ok HP.Direct) factory HP.Api
     in
     let request =
       {
         (HP.http_request_new "GET" "https://api.openai.com:443/start") with
         HP.headers =
           [
             HP.header ~sensitive:true "x-secret" "s";
             HP.header "authorization" "Bearer t";
           ];
       }
     in
     let redirect_ok =
       match HP.pool_execute pool request with
       | Ok (response, _) ->
           response.HP.status = 200 && response.HP.body = "ok"
           && List.length !seen = 2
           && (match !seen with
              | second :: _ ->
                  not (HP.headers_contain second.HP.headers "x-secret")
                  && not (HP.headers_contain second.HP.headers "authorization")
                  && HP.headers_get second.HP.headers "referer"
                     = Some "https://api.openai.com/"
              | [] -> false)
       | Error _ -> false
     in
     let origin_ok =
       P.Codex_http_engine.same_origin "https://a.example"
         "https://a.example:443/x"
       && not
            (P.Codex_http_engine.same_origin "https://a.example"
               "https://a.example:8443/x")
     in
     unavailable_ok && published && denied_ok && revoked_ok && redirect_ok
     && origin_ok && HP.registry_count = 58);

  check "r32 http transport request/cookies/retry-after"
    (let module HP = P.Codex_provider_http_pool_execution_semantics in
     let module HT = P.Codex_provider_http_transport_execution_semantics in
     let module J = P.Codex_json in
     let private_body =
       HT.encoded_json_with_private_json
         (HT.encoded_json_encode (J.obj [ ("a", J.int 1) ]))
         "{\"a\":1,\"private\":true}"
     in
     let request =
       {
         (HT.transport_request_new "POST" "https://api.openai.com/v1") with
         HT.req_body = Some (HT.Body_encoded_json private_body);
       }
     in
     let private_ok =
       HT.request_prepare_body_for_send request
       = Error "private JSON requires Request::into_prepared"
       && HT.encoded_json_trace_bytes private_body = "{\"a\":1}"
       && (match HT.request_into_prepared request with
          | Ok prepared -> (
              match prepared.HT.req_body with
              | Some (HT.Body_encoded_json body) ->
                  body.HT.prepared && body.HT.private_body
                  && HT.encoded_json_trace_bytes body = "{\"a\":1}"
              | _ -> false)
          | Error _ -> false)
     in
     let jar = HT.cookie_jar_create () in
     HT.jar_set_cookies ~now_ms:1000.0 jar
       [
         "__cflb=west; Path=/backend-api; Secure";
         "session=nope; Path=/; Secure";
       ]
       "https://chatgpt.com/backend-api/codex";
     let cookie_ok =
       HT.jar_cookies ~now_ms:1000.0 jar
         "https://chatgpt.com/backend-api/ps"
       = Some "__cflb=west"
       && HT.jar_cookies ~now_ms:1000.0 jar "https://chatgpt.com/other"
          = None
       && HT.jar_cookies ~now_ms:1000.0 jar "https://api.openai.com/backend-api/ps"
          = None
     in
     let retry_ok =
       (match
          HT.retry_after_from_header ~wall_now_ms:0.0 ~now_ms:1000.0 " 5 "
        with
       | Some retry -> HT.retry_after_deadline retry = 6000.0
       | None -> false)
       && (match
             HT.retry_after_from_header ~wall_now_ms:0.0 ~now_ms:0.0
               "Sun, 06 Nov 1994 08:49:37 GMT"
           with
          | Some retry -> HT.retry_after_deadline retry = 784111777000.0
          | None -> false)
       && HT.retry_after_from_header ~wall_now_ms:0.0 ~now_ms:0.0 "-3" = None
     in
     private_ok && cookie_ok && retry_ok && HT.registry_count = 52);

  check "r32 http transport execute limits/errors"
    (let module HP = P.Codex_provider_http_pool_execution_semantics in
     let module HT = P.Codex_provider_http_transport_execution_semantics in
     let make_transport status body =
       let client =
         HP.transport_client_new
           ~plan:(HP.builder_base_plan (HP.http_client_builder_new ()))
           ~route:HP.Direct ~request_logging:HP.Logging_disabled
           ~default_headers:[] (fun request ->
             Ok
               (HP.http_response_new ~status
                  ~headers:[ HP.header "retry-after" "2" ] ~body
                  ~url:request.HP.url))
       in
       HT.reqwest_transport_new client
     in
     let request =
       {
         (HT.transport_request_new "GET" "https://api.openai.com/v1") with
         HT.response_body_limit_bytes = Some 4;
       }
     in
     let too_large_ok =
       match
         HT.transport_execute ~wall_now_ms:0.0 ~now_ms:(fun () -> 0.0)
           (make_transport 200 "12345") request
       with
       | Error (HT.Transport_response_too_large { max_bytes = 4 }) -> true
       | _ -> false
     in
     let http_error_ok =
       match
         HT.transport_execute ~wall_now_ms:0.0 ~now_ms:(fun () -> 0.0)
           (make_transport 429 "slow") request
       with
       | Error (HT.Transport_http { status = 429; body = Some "slow"; retry_after = Some retry; _ }) ->
           HT.retry_after_deadline retry = 2000.0
       | _ -> false
     in
     let bounded_diag_ok =
       (* Oversized error body still surfaces ResponseTooLarge,
          not the HTTP status. *)
       match
         HT.transport_execute ~wall_now_ms:0.0 ~now_ms:(fun () -> 0.0)
           (make_transport 500 "12345") request
       with
       | Error (HT.Transport_response_too_large _) -> true
       | _ -> false
     in
     too_large_ok && http_error_ok && bounded_diag_ok);

  check "r33 models manager initialize/etag/origins/file-cache"
    (let module MM = P.Codex_provider_models_manager_execution_semantics in
     let module M = P.Codex_models in
     let now = ref 1000.0 in
     let fetches = ref 0 in
     let base =
       match M.bundled_models () with Ok (m :: _) -> m | _ -> assert false
     in
     let prov =
       {
         base with
         M.slug = "prov-model";
         display_name = "Prov";
         visibility = M.List;
         priority = 1;
         model_etag = Some "m-etag";
       }
     in
     let endpoint =
       MM.make_endpoint_client ~identity:(fun () -> Some "id-1")
         ~has_command_auth:false ~uses_codex_backend:(fun () -> true)
         ~list_models:(fun _version ->
           incr fetches;
           Ok
             {
               MM.response_models = [ prov ];
               response_etag = Some "cat-etag";
               response_identity = "id-1";
             })
         ()
     in
     let manager =
       MM.manager_new_without_cache ~now:(fun () -> !now)
         ~client_version:"1.2.3-alpha.4" endpoint ()
     in
     MM.ensure_initialized manager;
     let catalog = MM.model_catalog_with_origins manager MM.In_memory in
     let origin_ok =
       List.exists
         (fun entry ->
           entry.MM.model.M.slug = "prov-model"
           && entry.MM.origin = MM.Provider_origin)
         catalog
       && !fetches = 1
       && MM.refreshed_model_catalog manager = Some [ prov ]
     in
     MM.refresh_if_new_etag manager (MM.Catalog_etag "cat-etag");
     let etag_match_ok =
       !fetches = 1 && !(manager.MM.etag_hint_metrics) = [ "match" ]
     in
     MM.refresh_if_new_etag manager
       (MM.Model_etag { slug = "prov-model"; etag = "other" });
     let etag_mismatch_ok = !fetches = 2 in
     let info =
       MM.get_model_info manager "custom/prov-model-extra"
         MM.default_models_manager_config
     in
     let info_ok =
       info.MM.model.M.slug = "custom/prov-model-extra"
       && info.MM.origin = MM.Provider_origin
     in
     now := 500.0;
     let future_not_fresh = MM.fresh_provider_models manager = None in
     now := 1000.0;
     let dir = Printf.sprintf "/tmp/occx-r33-models-%d" (Unix.getpid ()) in
     let cache =
       MM.file_models_cache ~now:(fun () -> !now)
         ~cache_path:(Filename.concat dir "models_cache.json")
         ~cache_ttl_seconds:300.0
     in
     let entry =
       {
         M.fetched_at = 800.0;
         etag = Some "e1";
         client_version = Some "1.2.3";
         identity = Some "id-1";
         models = [ prov ];
       }
     in
     let cache_ok =
       cache.MM.cache_store entry = Ok ()
       && (match cache.MM.cache_load "1.2.3" with
          | Ok (Some loaded) -> loaded.M.etag = Some "e1"
          | _ -> false)
       && cache.MM.cache_refresh_ttl ~client_version:"1.2.3"
            ~identity:"id-1" ~etag:"e1"
          = Ok ()
       && (match MM.load_cache_file (Filename.concat dir "models_cache.json") with
          | Ok (Some loaded) -> loaded.M.fetched_at = 1000.0
          | _ -> false)
       && (match cache.MM.cache_for_originator P.Codex_models_refresh.Work with
          | Some partitioned ->
              partitioned.MM.cache_store entry = Ok ()
              && Sys.file_exists
                   (Filename.concat dir "models_cache.codex_work_cca.json")
          | None -> false)
     in
     let static =
       MM.static_new [ prov ] MM.Explicit_config_origin
     in
     let static_ok =
       MM.static_get_default_model static (Some "missing") true = "prov-model"
       && MM.static_get_default_model static (Some "missing") false = "missing"
       && not (MM.static_needs_initialization static)
     in
     origin_ok && etag_match_ok && etag_mismatch_ok && info_ok
     && future_not_fresh && cache_ok && static_ok && MM.registry_count = 56);

  check "r33 proxy federated strict/bearer/forward/dump"
    (let module PS = P.Codex_provider_proxy_secrets_execution_semantics in
     let module T = P.Codex_transport in
     let now = ref 10000.0 in
     let send_ok _request =
       Ok
         {
           T.status = 200;
           headers = [];
           body =
             "{\"access_token\":\"tok.en-1\",\"token_type\":\"Bearer\",\"issued_token_type\":\"urn:ietf:params:oauth:token-type:access_token\",\"expires_in\":600,\"expires_at\":10600}";
         }
     in
     let auth =
       PS.federated_new ~provider:"prov" ~service_account:"svc"
     in
     let header_ok =
       match
         PS.auth_header_of ~now:(fun () -> !now) ~send:send_ok
           ~subject_token:(fun () -> Ok "subject.jwt") auth
       with
       | Ok header -> header.PS.header_value = "Bearer tok.en-1"
       | Error _ -> false
     in
     let bearer_ok =
       PS.bearer_header "tok\n" |> Result.is_error
       && P.Codex_responses_proxy.bearer_header "tok\n" |> Result.is_error
       && PS.bearer_header "tok.en" = Ok "Bearer tok.en"
     in
     let strict_ok =
       let send_float _request =
         Ok
           {
             T.status = 200;
             headers = [];
             body =
               "{\"access_token\":\"tok\",\"token_type\":\"bearer\",\"issued_token_type\":\"urn:ietf:params:oauth:token-type:access_token\",\"expires_in\":600.0,\"expires_at\":10600}";
           }
       in
       let auth2 = PS.federated_new ~provider:"p" ~service_account:"s" in
       PS.auth_header_of ~now:(fun () -> !now) ~send:send_float
         ~subject_token:(fun () -> Ok "subject") auth2
       |> Result.is_error
     in
     let forward_ok =
       let send_401 _request =
         Ok { T.status = 401; headers = [ ("x-keep", "1"); ("connection", "close") ]; body = "no" }
       in
       match
         PS.forward_request ~now:(fun () -> !now) ~send:send_401
           ~subject_token:(fun () -> Ok "subject") ~auth
           ~upstream_url:PS.openai_responses_url
           ~host_header:"api.openai.com" ~dumper:None ~meth:"POST"
           ~path:"/v1/responses"
           ~headers:[ ("authorization", "Bearer old"); ("x-a", "b") ]
           ~body:"{}"
       with
       | PS.Forward_respond { status = 401; headers; _ } ->
           headers = [ ("x-keep", "1") ]
       | _ -> false
     in
     let gate_ok =
       match
         PS.forward_request ~now:(fun () -> !now) ~send:send_ok
           ~subject_token:(fun () -> Ok "s") ~auth
           ~upstream_url:PS.openai_responses_url ~host_header:"h"
           ~dumper:None ~meth:"GET" ~path:"/v1/responses" ~headers:[]
           ~body:""
       with
       | PS.Forward_respond { status = 403; _ } -> true
       | _ -> false
     in
     let audience_ok =
       match
         PS.github_oidc_request_url_with_audience
           "https://example.invalid/token?audience=old&x=1" "aud"
       with
       | Ok url -> url = "https://example.invalid/token?x=1&audience=aud"
       | Error _ -> false
     in
     header_ok && bearer_ok && strict_ok && forward_ok && gate_ok
     && audience_ok && PS.registry_count = 54);

  check "r33 secrets manager roundtrip/strict/env/redact"
    (let module PS = P.Codex_provider_proxy_secrets_execution_semantics in
     let store = Hashtbl.create 4 in
     let keyring =
       {
         PS.keyring_load =
           (fun ~service ~account ->
             Ok (Hashtbl.find_opt store (service, account)));
         keyring_save =
           (fun ~service ~account ~value ->
             Hashtbl.replace store (service, account) value;
             Ok ());
       }
     in
     let home = Printf.sprintf "/tmp/occx-r33-secrets-%d" (Unix.getpid ()) in
     let manager =
       PS.secrets_manager_new ~codex_home:home
         ~backend_kind:PS.Local_backend_kind ~keyring
     in
     let name =
       match PS.secret_name_new " GITHUB_TOKEN " with
       | Ok name -> name
       | Error _ -> assert false
     in
     let roundtrip_ok =
       PS.manager_set manager PS.Global name "value-1" = Ok ()
       && PS.manager_get manager PS.Global name = Ok (Some "value-1")
       && (match PS.manager_list manager None with
          | Ok [ entry ] -> entry.PS.entry_name = "GITHUB_TOKEN"
          | _ -> false)
       && PS.manager_delete manager PS.Global name = Ok true
       && PS.manager_get manager PS.Global name = Ok None
     in
     let strict_ok =
       PS.secrets_file_of_json
         (J.obj [ ("version", J.int 1); ("secrets", J.obj [ ("A", J.int 1) ]) ])
       = None
       && PS.secrets_file_of_json
            (J.obj [ ("version", J.int 256); ("secrets", J.obj []) ])
          = None
       && P.Codex_secrets_local.secrets_file_of_json
            (J.obj
               [ ("version", J.int 1); ("secrets", J.obj [ ("A", J.int 1) ]) ])
          = None
     in
     let env_ok =
       let from_root =
         PS.environment_id_from_cwd ~cwd:"/tmp" ~git_repo_root:(Some "/")
       in
       String.length from_root > 4
       && String.sub from_root 0 4 = "cwd-"
       && PS.environment_id_from_cwd ~cwd:"/tmp"
            ~git_repo_root:(Some "/home/user/myrepo/")
          = "myrepo"
     in
     let redact_ok =
       PS.redact_secrets "Bearer abcdefghijklmnop" = "Bearer [REDACTED_SECRET]"
       && PS.redact_command_history "ls -la" = "ls -la"
     in
     roundtrip_ok && strict_ok && env_ok && redact_ok);


  check "r34 analytics client admission/dedupe/worker-reset"
    (let module AC = P.Codex_provider_analytics_client_execution_semantics in
     let module S = P.Codex_analytics_statsig_otel in
     let captured = ref [] in
     let reducer =
       { AC.ingest =
           (fun fact -> captured := fact :: !captured; []);
         flush = (fun () -> []);
         flush_thread = (fun _ -> []) }
     in
     let sink = AC.make_log_sink () in
     let client =
       AC.client_new ~reducer sink ~auth_manager:(fun () -> None)
         ~base_url:AC.Base_default ~analytics_enabled:None
     in
     let tracking =
       J.obj
         [ ("model_slug", J.str "m"); ("thread_id", J.str "t1");
           ("turn_id", J.str "turn1");
           ("product_client_id", J.str "codex_cli_rs") ]
     in
     let measurements_ok =
       (not
          (AC.track_plugin_measurements client
             (J.obj
                [ ("operation", J.str "Bad Op");
                  ( "rows",
                    J.arr
                      [ J.obj
                          [ ("measurement_name", J.str "count");
                            ("number_value", J.int 1);
                            ("dimensions", J.obj []) ] ] ) ])))
       && AC.track_plugin_measurements client
            (J.obj
               [ ("operation", J.str "render");
                 ( "rows",
                   J.arr
                     [ J.obj
                         [ ("measurement_name", J.str "count");
                           ("number_value", J.int 1);
                           ("dimensions", J.obj []) ];
                       J.obj
                         [ ("measurement_name", J.str "Bad");
                           ("number_value", J.int 1);
                           ("dimensions", J.obj []) ] ] ) ])
     in
     let request_ok =
       (not
          (AC.track_request client ~connection_id:1
             ~request_id:(J.int 7)
             ~request:
               (J.obj
                  [ ("kind", J.str "TurnInterrupt");
                    ("params", J.obj [ ("turn_id", J.str "") ]) ])
             ~now_ms:1000))
       && AC.track_request client ~connection_id:1
            ~request_id:(J.int 8)
            ~request:(J.obj [ ("kind", J.str "TurnSteer") ])
            ~now_ms:1000
       && not
            (AC.track_request client ~connection_id:1
               ~request_id:(J.int 9)
               ~request:(J.obj [ ("kind", J.str "ThreadStart") ])
               ~now_ms:1000)
     in
     let app = J.obj [ ("connector_id", J.str "conn1") ] in
     let dedupe_ok =
       AC.track_app_used client tracking app None
       && not (AC.track_app_used client tracking app None)
       && AC.track_app_used client tracking (J.obj []) None
     in
     let notif_ok =
       (not
          (AC.track_notification client
             (J.obj
                [ ("kind", J.str "ThreadRealtimeItemAdded");
                  ("thread_id", J.str "t1");
                  ("item", J.obj [ ("type", J.str "other") ]) ])
             ~now_seconds:10))
       && AC.track_notification client
            (J.obj
               [ ("kind", J.str "ThreadRealtimeItemAdded");
                 ("thread_id", J.str "t1");
                 ( "item",
                   J.obj [ ("type", J.str "handoff_request") ] ) ])
            ~now_seconds:10
       && not
            (AC.track_notification client
               (J.obj [ ("kind", J.str "ThreadStarted") ])
               ~now_seconds:10)
     in
     let flushed = AC.client_flush client in
     AC.client_close client;
     let header_order_ok =
       match
         S.analytics_destination ~debug_assertions:false
           ~capture_file:None ~base_url:"https://chatgpt.com"
           ~headers:
             [ ("OpenAI-Project", "p"); ("Authorization", "secret");
               ("openai-organization", "o") ]
       with
       | S.Analytics_http { api_key_headers; _ } ->
           api_key_headers
           = [ ("openai-organization", "o");
               ("openai-project", "p") ]
       | S.Analytics_capture_file _ -> false
     in
     let worker_reset_ok =
       match
         S.analytics_worker_step ~generation:1
           ~registered_generation:0 ~message_kind:"thread_product"
           ~message_generation:0 ~thread_id:"t1"
           ~new_product:(Some "sku") ~current_product:(Some "old")
           ~products_full:true ~oldest_registered:(Some "t0")
       with
       | S.Analytics_step_reset_then
           S.Analytics_step_drop_stale_product ->
           true
       | _ -> false
     in
     measurements_ok && request_ok && dedupe_ok && notif_ok
     && flushed && List.length !captured >= 5 && header_order_ok
     && worker_reset_ok && AC.registry_count = 56);

  check "r34 analytics events constructors/guardian/critical-path"
    (let module AE = P.Codex_provider_analytics_events_execution_semantics in
     let tracking =
       J.obj
         [ ("model_slug", J.str "m"); ("thread_id", J.str "t1");
           ("turn_id", J.str "turn1");
           ("product_client_id", J.str "codex_cli_rs") ]
     in
     let artifact =
       AE.artifact_operation_event_request tracking
         (J.obj
            [ ("item_id", J.str "i1"); ("lifecycle", J.str "started");
              ("occurred_at_ms", J.int 5);
              ("plugin_id", J.str "plug@market");
              ("script_path", J.str "scripts/run.py");
              ("skill", J.str "s"); ("artifact_type", J.str "doc");
              ("operation_kind", J.str "create");
              ("expected_output_count", J.int 1);
              ("output_format", J.str "pdf");
              ("execution_backend", J.str "local") ])
     in
     let artifact_params =
       match J.get "event_params" artifact with
       | Some params -> params
       | None -> J.Null
     in
     let artifact_ok =
       J.get_string "event_type" artifact
       = Some "codex_artifact_operation"
       && J.get "turn_trigger" artifact_params = None
       && J.get_string "plugin_id" artifact_params
          = Some "plug@market"
     in
     let hook =
       AE.hook_run_metadata tracking
         (J.obj
            [ ("event_name", J.str "PreToolUse");
              ("hook_source", J.str "SessionFlags");
              ("handler_type", J.str "command");
              ("execution_mode", J.str "sync");
              ("status", J.str "running") ])
     in
     let hook_ok =
       J.get_string "hook_name" hook = Some "PreToolUse"
       && J.get_string "hook_source" hook = Some "session_flags"
       && J.get_string "status" hook = Some "failed"
     in
     let context =
       AE.guardian_track_context_new ~thread_id:"t1" ~turn_id:"turn1"
         ~root_turn_id:None ~review_id:"r1" ~target_item_id:None
         ~approval_request_source:"guardian"
         ~reviewed_action:
           (J.obj [ ("type", J.str "request_permissions") ])
         ~review_timeout_ms:5000 ~now_ms:123456
     in
     let params_no_outcome =
       AE.guardian_event_params context
         (J.obj
            [ ("decision", J.str "denied");
              ("guardian_response_id", J.str "resp1");
              ("outcome", J.Null) ])
         ~completed_at_ms:124999 ~elapsed_ms:42
     in
     let params_outcome =
       AE.guardian_event_params context
         (J.obj
            [ ("decision", J.str "approved");
              ("guardian_response_id", J.str "resp1");
              ("outcome", J.str "allow") ])
         ~completed_at_ms:124999 ~elapsed_ms:42
     in
     let guardian_ok =
       J.get "guardian_response_id" params_no_outcome = Some J.Null
       && J.get_string "guardian_response_id" params_outcome
          = Some "resp1"
       && J.get_int "started_at" params_outcome = Some 123
       && J.get_int "completed_at" params_outcome = Some 124
       && List.mem
            ("RequestPermissions", "request_permissions", [])
            AE.guardian_reviewed_action_wire
     in
     let incomplete =
       AE.critical_path_event_params
         (AE.Incomplete [ "missing_turn_start" ])
     in
     let disabled = AE.critical_path_event_params AE.Disabled in
     let critical_ok =
       J.get_string "critical_path_status" incomplete
       = Some "incomplete"
       && J.get "critical_path_duration_ms" incomplete = Some J.Null
       && J.get "critical_path_incomplete_reasons" disabled = None
     in
     let counts =
       AE.accepted_line_counts_from_unified_diff
         "diff --git a/x b/x\n--- a/x\n+++ b/x\n@@ -1,2 +1,2 @@\n\
          --- old\n+++ new\n context\n"
     in
     let hash = AE.fingerprint_hash ~domain:"repo" ~value:"url" in
     artifact_ok && hook_ok && guardian_ok && critical_ok
     && counts = (1, 1) && String.length hash = 40
     && AE.registry_count = 54);

  check "r34 analytics delivery retain/batches/session-event"
    (let module AC = P.Codex_provider_analytics_client_execution_semantics in
     let event event_type plugin_id =
       J.obj
         [ ("event_type", J.str event_type);
           ( "event_params",
             J.obj
               [ ("thread_id", J.str "t1");
                 ( "plugin",
                   J.obj [ ("plugin_id", plugin_id) ] );
                 ("plugin_id", plugin_id) ] ) ]
     in
     let isolated = event "codex_accepted_line_fingerprints" J.Null in
     let batches =
       AC.track_event_request_batches
         [ event "codex_app_used" J.Null; isolated;
           event "codex_hook_run" J.Null ]
     in
     let batches_ok = List.map List.length batches = [ 1; 1; 1 ] in
     let api_key_ok =
       AC.can_send_with_api_key_auth
         (event "codex_plugin_used" (J.str "p@m"))
       && not
            (AC.can_send_with_api_key_auth
               (event "codex_plugin_used" J.Null))
       && not
            (AC.can_send_with_api_key_auth
               (event "codex_artifact_operation" (J.str "")))
       && AC.can_send_with_api_key_auth
            (event "codex_artifact_operation" (J.str "p@m"))
     in
     let transport =
       { AC.selects = (fun t -> t = "codex_app_used");
         publish = (fun _ -> AC.Delivery_handled) }
     in
     let retained =
       AC.retain_http_events_with_prepare
         [ event "codex_app_used" J.Null;
           event "codex_hook_run" J.Null ]
         None transport ~prepare:(fun _ -> None)
     in
     let retained_handled =
       AC.retain_http_events_with_prepare
         [ event "codex_app_used" J.Null;
           event "codex_hook_run" J.Null ]
         (Some "sku") transport ~prepare:(fun e -> Some e)
     in
     let retain_ok =
       List.length retained = 2 && List.length retained_handled = 1
     in
     let session_ok =
       match
         AC.session_event_to_analytics_notification ~thread_id:"t1"
           ~event:
             (J.obj
                [ ("id", J.str "e1");
                  ( "msg",
                    J.obj
                      [ ("kind", J.str "TurnComplete");
                        ("turn_id", J.str "turn1");
                        ( "error",
                          J.obj
                            [ ("message", J.str "secret detail");
                              ("codex_error_info", J.str "other") ] );
                        ("started_at", J.int 1);
                        ("completed_at", J.int 2);
                        ("duration_ms", J.int 1000) ] ) ])
           ~tracked_tool_item_id:(fun _ -> None)
       with
       | Some notif -> (
           match J.get "turn" notif with
           | Some turn ->
               J.get_string "status" turn = Some "failed"
               && (match J.get "error" turn with
                   | Some error ->
                       J.get_string "message" error = Some ""
                   | None -> false)
           | None -> false)
       | None -> false
     in
     let untracked_item_ok =
       AC.session_event_to_analytics_notification ~thread_id:"t1"
         ~event:
           (J.obj
              [ ("id", J.str "e2");
                ( "msg",
                  J.obj
                    [ ("kind", J.str "ItemCompleted");
                      ("thread_id", J.str "t1");
                      ("turn_id", J.str "turn1");
                      ("item", J.obj [ ("type", J.str "agentMessage") ]) ] ) ])
         ~tracked_tool_item_id:(fun _ -> None)
       = None
     in
     batches_ok && api_key_ok && retain_ok && session_ok
     && untracked_item_ok);

  check "r35 responses stream spawn/cyber-refusal/process-loop"
    (let module RS =
       P.Codex_provider_responses_stream_execution_semantics
     in
     let plan =
       RS.spawn_plan_of_headers
         [ ("openai-model", "m1");
           ("x-codex-primary-used-percent", "12.5");
           ("x-models-etag", "etag1");
           ("x-reasoning-included", "1");
           ("transfer-encoding", "Chunked");
           ("x-codex-turn-state", "ts1");
           ("x-oai-request-id", "req2");
           ("x-codex-safety-buffering-faster-model", "fast") ]
     in
     let spawn_ok =
       List.length plan.RS.header_events = 4 && plan.RS.chunked
       && plan.RS.upstream_request_id = Some "req2"
       && plan.RS.turn_state_to_set = Some "ts1"
       && plan.RS.safety_treatment.P.Codex_sse.treatment_faster_model
          = Some "fast"
       && RS.registry_count = 56
     in
     (* advisory cyber error held, then matching failed terminal *)
     let frames =
       [ RS.Frame_data
           {|{"type":"response.created","response":{"id":"r1","access_programs":null,"output":[]}}|};
         RS.Frame_data
           {|{"type":"error","response_id":"r1","error":{"code":"cyber_policy","message":"no","codex_cyber_fallback":"daybreak_blue_v1"}}|};
         RS.Frame_data
           {|{"type":"responsesapi.websocket_timing"}|};
         RS.Frame_data
           {|{"type":"response.failed","response_id":"r1","response":{"id":"r1","status":"failed","output":[],"access_programs":null,"error":{"code":"cyber_policy","message":"no","codex_cyber_fallback":"daybreak_blue_v1"}}}|} ]
     in
     let result =
       RS.process_sse_loop ~idle_timeout_ms:1000
         ~treatment:{ P.Codex_sse.treatment_faster_model = None }
         ~now_ms_of_poll:(fun i -> i * 100)
         ~on_poll:(fun _ -> ()) ~send:(fun _ -> true) frames
     in
     let held_ok =
       (not result.RS.completed)
       && List.exists
            (function
              | Error (P.Codex_api_error.Cyber_policy _) -> true
              | _ -> false)
            result.RS.sent
       && List.length result.RS.sent = 2
     in
     (* intervening non-timing frame flushes the pending advisory *)
     let flushed =
       RS.process_sse_loop ~idle_timeout_ms:1000
         ~treatment:{ P.Codex_sse.treatment_faster_model = None }
         ~now_ms_of_poll:(fun i -> i * 100)
         ~on_poll:(fun _ -> ()) ~send:(fun _ -> true)
         [ RS.Frame_data
             {|{"type":"response.created","response":{"id":"r1","access_programs":null,"output":[]}}|};
           RS.Frame_data
             {|{"type":"error","response_id":"r1","error":{"code":"cyber_policy","message":"no","codex_cyber_fallback":"daybreak_blue_v1"}}|};
           RS.Frame_data {|{"type":"response.output_text.delta","delta":"hi"}|} ]
     in
     let flush_ok =
       List.length flushed.RS.sent = 2
       && (match List.rev flushed.RS.sent with
          | Error (P.Codex_api_error.Cyber_policy _) :: _ -> true
          | _ -> false)
     in
     let drain_ok =
       RS.final_chunk_drain ~chunked:true [ "data: [DONE]"; "\r\n\r\n"; "x" ]
       = 2
       && RS.final_chunk_drain ~chunked:false [ "x" ] = 0
     in
     spawn_ok && held_ok && flush_ok && drain_ok);

  check "r35 client retry/provider/sse-forward execution"
    (let module CR =
       P.Codex_provider_client_retry_rate_limit_execution_semantics
     in
     let module R = P.Codex_retry in
     let policy =
       { R.max_attempts = 2L; base_delay_ms = 100L;
         retry_on =
           { R.retry_429 = true; retry_5xx = true;
             retry_transport = true } }
     in
     let attempts = ref [] in
     let sleeps = ref [] in
     let traces = ref [] in
     let outcome =
       CR.run_with_retry policy ~make_req:(fun () -> ())
         ~now_ms:(fun () -> 1000L) ~jitter:(fun () -> 1.0)
         ~sleep:(fun k -> sleeps := k :: !sleeps)
         ~on_trace:(fun t -> traces := t :: !traces)
         (fun () attempt ->
           attempts := attempt :: !attempts;
           if attempt = 0L then
             Error (R.Http { status = 429; retry_after_ms = Some 3500L })
           else if attempt = 1L then Error R.Timeout
           else Ok "done")
     in
     let retry_ok =
       outcome = Ok "done"
       && List.rev !attempts = [ 0L; 1L; 2L ]
       && List.rev !sleeps
          = [ CR.Sleep_until_deadline 3500L; CR.Sleep_delay_ms 200L ]
       && List.length !traces = 2 && CR.registry_count = 54
     in
     let provider =
       { R.name = "azure"; base_url = "HTTPS://example.test/v1/";
         query_params = Some [ ("a", "1") ]; headers = [];
         retry =
           { R.cfg_max_attempts = 1L; cfg_base_delay_ms = 1L;
             cfg_retry_429 = true; cfg_retry_5xx = false;
             cfg_retry_transport = false };
         stream_idle_timeout_ms = 1000L }
     in
     let provider_ok =
       R.is_azure_provider_name provider.R.name
       && CR.websocket_url_result provider "/responses"
          = Ok "wss://example.test/v1/responses?a=1"
       && (match
             CR.websocket_url_result
               { provider with base_url = "example.test" } "x"
           with
          | Error _ -> true
          | Ok _ -> false)
       && (CR.build_request provider ~method_:"POST" "responses")
            .CR.req_compression
          = "none"
     in
     let forwarded = ref [] in
     CR.sse_forward
       ~send:(fun r -> forwarded := r :: !forwarded; true)
       [ CR.Bytes_data "one"; CR.Bytes_idle_timeout; CR.Bytes_data "two" ];
     let forward_ok =
       List.rev !forwarded
       = [ Ok "one"; Error CR.Stream_timeout ]
     in
     retry_ok && provider_ok && forward_ok);

  check "r35 rate-limit/terminal/failed classification execution"
    (let module CR =
       P.Codex_provider_client_retry_rate_limit_execution_semantics
     in
     let module E = P.Codex_api_error in
     let event_ok =
       match
         CR.rate_limit_event_strict
           {|{"type":"codex.rate_limits","plan_type":"plus","rate_limits":{"primary":{"used_percent":50,"window_minutes":60,"reset_at":123}},"credits":{"has_credits":true,"unlimited":false}}|}
       with
       | Some s -> s.P.Codex_retry.limit_id = Some "codex"
       | None -> false
     in
     let bad_event_ok =
       CR.rate_limit_event_strict
         {|{"type":"codex.rate_limits","credits":{"has_credits":"yes","unlimited":false}}|}
       = None
     in
     let header_advice_ok =
       match
         CR.error_event
           (Some
              (J.obj
                 [ ("code", J.str "server_is_overloaded");
                   ( "headers",
                     J.obj [ ("Retry-After", J.str "5") ] ) ]))
           (Some (J.obj [ ("retry-after", J.str "9") ]))
       with
       | Some (E.Server_overloaded { retry_after_seconds = Some s }) ->
           s > 4.0 && s <= 5.0
       | _ -> false
     in
     let failed_ok =
       match
         CR.failed_response
           (Some
              (J.obj
                 [ ( "error",
                     J.obj
                       [ ("code", J.str "rate_limit_exceeded");
                         ( "message",
                           J.str "try again in 1500.9ms" );
                         ( "headers",
                           J.obj [ ("retry-after", J.str "7") ] ) ] )
                 ]))
       with
       | E.Rate_limit_exceeded { retry_after_seconds = Some s; _ } ->
           s > 6.0 && s <= 7.0
       | _ -> false
     in
     let malformed_ok =
       match
         CR.failed_response
           (Some
              (J.obj
                 [ ( "error",
                     J.obj
                       [ ("code", J.int 3);
                         ( "headers",
                           J.obj [ ("retry-after", J.str "7") ] ) ] )
                 ]))
       with
       | E.Retryable { message; _ } ->
           message = "response.failed event received"
       | _ -> false
     in
     let audio_ok =
       E.audio_input_error_kind "audio_too_large"
         (Some "Audio duration 10 exceeds maximum duration of 20.")
       = E.Unknown_size_limit
       && E.audio_input_error_kind "audio_too_large"
            (Some "Audio duration 30 exceeds maximum duration of 20.")
          = E.Recording_too_long
       && E.audio_input_error_kind "audio_too_large"
            (Some "Audio must be less than 0 MB in size.")
          = E.Unknown_size_limit
     in
     let matrix =
       CR.terminal_matrix
         [ "context_length_exceeded"; "insufficient_quota" ]
         [ None; Some 400; Some 429 ]
     in
     let matrix_ok = List.length matrix = 3 in
     event_ok && bad_event_ok && header_advice_ok && failed_ok
     && malformed_ok && audio_ok && matrix_ok);



  check "r36 provider-info serde/merge/oss/gateway execution"
    (let module PI =
       P.Codex_provider_model_provider_info_execution_semantics
     in
     let module I = P.Codex_provider_info in
     let decoded =
       PI.provider_of_json
         (J.obj
            [ ("name", J.str "Custom");
              ("base_url", J.str "https://gw.example.com/v1");
              ("wire_api", J.str "responses");
              ("unknown_field", J.int 1);
              ("include_internal_metadata", J.bool true);
              ( "capabilities",
                J.obj
                  [ ("cyber_access_programs", J.bool true);
                    ("tool_search_fallback", J.bool true) ] );
              ("request_max_retries", J.int 500) ])
     in
     let decode_ok =
       match decoded with
       | Ok p ->
           (not p.I.include_internal_metadata)
           && I.request_max_retries p = 100L
           && (match p.I.capabilities with
              | Some c ->
                  c.I.cyber_access_programs = Some true
                  && not c.I.tool_search_fallback
              | None -> false)
           && I.supports_cyber_access_programs p ~provider_id:"custom"
       | Error _ -> false
     in
     let chat_err =
       match PI.wire_api_of_json (J.str "chat") with
       | Error e -> e = I.chat_wire_api_removed_error
       | Ok _ -> false
     in
     let header_ok =
       let p =
         {
           I.default with
           I.http_headers =
             Some [ ("X-Ok", "v"); ("X-Bad", "a\n b"); ("bad name", "v") ];
           env_http_headers = Some [ ("X-Env", "R36_ENV") ];
         }
       in
       PI.build_header_map_with_env
         ~getenv:(fun _ -> Some " env-v ") p
       = [ ("x-ok", "v"); ("x-env", " env-v ") ]
       && I.build_header_map p = [ ("x-ok", "v") ]
     in
     let oss_ok =
       let env name =
         match name with
         | "CODEX_OSS_PORT" -> Some " 9999 "
         | _ -> None
       in
       (PI.create_oss_provider_with_env ~getenv:env 11434).I.base_url
       = Some "http://localhost:11434/v1"
       && (PI.create_oss_provider_with_env
             ~getenv:(fun name ->
               if name = "CODEX_OSS_PORT" then Some "70000" else None)
             11434)
            .I.base_url
          = Some "http://localhost:11434/v1"
     in
     let merge_ok =
       let built_ins = I.built_in_model_providers ~version:"0" None in
       let catalog =
         {
           I.default with
           I.model_catalog_url =
             Some "https://chatgpt.com:443/backend-api/codex"
         }
       in
       (match PI.merge_configured built_ins [ ("openai", catalog) ] with
       | Ok merged ->
           (List.assoc "openai" merged).I.model_catalog_url
           = catalog.I.model_catalog_url
       | Error _ -> false)
       &&
       let bedrock =
         {
           I.default with
           I.http_headers =
             Some [ ("X-Amzn-Mantle-Client-Agent", "custom") ]
         }
       in
       match
         PI.merge_configured built_ins [ ("amazon-bedrock", bedrock) ]
       with
       | Ok merged ->
           (List.assoc "amazon-bedrock" merged).I.http_headers
           = Some [ ("X-Amzn-Mantle-Client-Agent", "custom") ]
       | Error _ -> false
     in
     let gateway_ok =
       match
         I.gateway_delivery_header I.default_gateway_delivery "tok\n en"
       with
       | Error e -> e = "invalid gateway OAuth token header"
       | Ok _ -> false
     in
     decode_ok && chat_err && header_ok && oss_ok && merge_ok && gateway_ok
     && PI.registry_count = 56);

  check "r36 login client originator/ua/route-plan execution"
    (let module LC =
       P.Codex_provider_login_client_token_execution_semantics
     in
     let state = LC.client_state_create () in
     let no_env _ = None in
     let set_ok =
       LC.set_default_originator state ~getenv:no_env "codex-tui" = Ok ()
       && LC.set_default_originator state ~getenv:no_env "other"
          = Error LC.Already_initialized
       && LC.originator state ~getenv:no_env = "codex-tui"
     in
     let env_state = LC.client_state_create () in
     let env name =
       if name = "CODEX_INTERNAL_ORIGINATOR_OVERRIDE" then Some "env-orig"
       else None
     in
     let env_ok =
       LC.originator env_state ~getenv:env = "env-orig"
       && env_state.LC.originator_cell = Some "env-orig"
     in
     let ua_ok =
       let st = LC.client_state_create () in
       st.LC.suffix_cell <- Some "  mcp; 1.0  ";
       let ua =
         LC.get_codex_user_agent st ~getenv:no_env ~os_type:"Ubuntu"
           ~os_version:"24.4.0" ~arch:"x86_64" ~terminal_token:"unknown"
       in
       P.Codex_encoding_utilities.contains_substring ua
         "(Ubuntu 24.4.0; x86_64) unknown (mcp; 1.0)"
       && LC.sanitize_user_agent st ~getenv:no_env "a\xc3\xa9\x01b" "fb"
          = "a__b"
     in
     let plan_ok =
       (match
          LC.create_client_for_route_plan ~managed:false
            ~protects_sensitive_headers:false ~sandboxed:false
            ~reqwest_default:false ~route_class:"api"
            ~redirect_policy:LC.Default_redirect
        with
       | LC.Respecting_proxy _ -> true
       | _ -> false)
       &&
       match
         LC.create_transport_plan ~managed:false
           ~protects_sensitive_headers:false ~sandboxed:true
           ~reqwest_default:false ~route_class:"api"
           ~redirect_policy:LC.Reject_redirect
       with
       | LC.Pool { sandboxed_arm; _ } -> sandboxed_arm = "direct_proxy"
       | _ -> false
     in
     let telemetry_ok =
       let provider =
         {
           P.Codex_provider_info.default with
           P.Codex_provider_info.env_key = Some "MY_KEY"
         }
       in
       let t =
         LC.collect_auth_env_telemetry
           ~probe:(fun name ->
             if name = "MY_KEY" then LC.Not_unicode else LC.Not_present)
           provider ~codex_api_key_env_enabled:false
       in
       t.LC.provider_env_key_name = Some "configured"
       && t.LC.provider_env_key_present = Some true
     in
     set_ok && env_ok && ua_ok && plan_ok && telemetry_ok
     && LC.registry_count = 54);

  check "r36 token-data strict/revoke execution"
    (let module LC =
       P.Codex_provider_login_client_token_execution_semantics
     in
     let module A = P.Codex_auth in
     let b64 s =
       (* url-safe no-pad via production encoder if present *)
       s
     in
     ignore b64;
     let jwt_of payload =
       let enc =
         P.Codex_encoding_utilities.base64url_encode payload
       in
       "h." ^ enc ^ ".s"
     in
     let claims_ok =
       match
         A.parse_chatgpt_jwt_claims
           (jwt_of
              {|{"email":123,"https://api.openai.com/auth":{"chatgpt_user_id":"u1"}}|})
       with
       | Error _ -> true
       | Ok _ -> false
     in
     let extra_segment_ok =
       match
         A.parse_chatgpt_jwt_claims
           (jwt_of
              {|{"https://api.openai.com/auth":{"chatgpt_user_id":"u1","chatgpt_account_id":"a1"}}|}
           ^ ".extra")
       with
       | Ok info -> info.A.chatgpt_user_id = Some "u1"
       | Error _ -> false
     in
     let account_user_ok =
       let jwt =
         jwt_of
           {|{"https://api.openai.com/auth":{"chatgpt_account_user_id":"au1","chatgpt_account_id":"a1"}}|}
       in
       LC.parse_chatgpt_account_user_id jwt "a1" = Ok (Some "au1")
       && LC.parse_chatgpt_account_user_id jwt " a1" = Ok None
       && LC.parse_chatgpt_account_user_id (jwt ^ ".x") "a1"
          = Error "invalid ID token format"
     in
     let exp_ok =
       LC.parse_jwt_expiration (jwt_of {|{"exp":99999999999999}|})
       = Ok None
       && (match LC.parse_jwt_expiration (jwt_of {|{"exp":1.5}|}) with
          | Error _ -> true
          | Ok _ -> false)
     in
     let revoke_ok =
       LC.derive_revoke_token_endpoint
         "HTTPS://Auth.Example.com:443/oauth/token?x=1#frag"
       = Some "https://auth.example.com/oauth/revoke#frag"
       &&
       let sent = ref None in
       let result =
         LC.revoke_oauth_token
           ~send:(fun ~endpoint ~headers ~body ~timeout_seconds ->
             sent := Some (endpoint, headers, body, timeout_seconds);
             Ok
               {
                 LC.status = 403;
                 status_text = "Forbidden";
                 body = {|{"error":{"message":"nope"}}|}
               })
           ~headers:[ ("originator", "codex_cli_rs") ]
           ~endpoint:"https://auth.openai.com/oauth/revoke"
           ~token:"tok" ~kind:P.Codex_auth_modes.Refresh_token
       in
       result
       = Error "failed to revoke refresh_token: 403 Forbidden: nope"
       &&
       match !sent with
       | Some (_, headers, body, timeout) ->
           timeout = 10
           && List.mem_assoc "originator" headers
           && P.Codex_encoding_utilities.contains_substring body
                "client_id"
       | None -> false
     in
     claims_ok && extra_segment_ok && account_user_ok && exp_ok
     && revoke_ok);

  check "r37 login oauth flow execution"
    (let module F = P.Codex_provider_login_oauth_flow_execution_semantics in
     let module A = P.Codex_auth in
     let pkce = A.pkce_of_verifier "verifier" in
     let url_ok =
       match
         F.build_authorization_url
           {
             F.endpoint = "https://auth.example.com/oauth/authorize?x=1#frag";
             client_id = "cid";
             redirect_uri = "http://127.0.0.1:1455/auth/callback";
             scope = Some "openid profile";
             resource = None;
             pkce;
             state = "st";
             extra_parameters = [ ("originator", "codex_cli_rs") ];
           }
       with
       | Ok url ->
           P.Codex_encoding_utilities.starts_with
             ~prefix:
               "https://auth.example.com/oauth/authorize?x=1&response_type=code&"
             url
           && P.Codex_encoding_utilities.ends_with ~suffix:"#frag" url
       | Error _ -> false
     in
     let callback_ok =
       let params =
         F.callback_parameters_of_query
           "state=wrong&state=st&code=first&code=second"
       in
       F.validate_callback_parameters params ~expected_state:"st"
       = Ok "second"
       && F.strip_life_sciences_suffix ~expected_state:"st"
            "st.onboarding_entrypoint=life_sciences"
          = ("st", Some P.Codex_auth_modes.Life_sciences)
     in
     let workspace_ok =
       let info =
         { (A.empty_id_token_info "h.e30.s") with chatgpt_account_id = Some "ws1" }
       in
       F.ensure_workspace_allowed (Some []) info
       = Error "Login is restricted to workspace id(s) ."
       && F.ensure_workspace_allowed (Some [ "ws2" ]) info
          = Error "Login is restricted to workspace id(s) ws2."
       && F.ensure_workspace_allowed None info = Ok ()
     in
     let device_ok =
       F.parse_user_code_response
         {|{"device_auth_id":"d1","usercode":"ABCD","interval":" 7 "}|}
       = Ok ("d1", "ABCD", 7)
       && (match
             F.parse_user_code_response
               {|{"device_auth_id":"d1","user_code":"A","interval":7}|}
           with
          | Error _ -> true
          | Ok _ -> false)
       && F.parse_user_code_response
            {|{"device_auth_id":"d1","user_code":"A"}|}
          = Ok ("d1", "A", 0)
     in
     url_ok && callback_ok && workspace_ok && device_ok
     && F.registry_count = 56);

  check "r37 login server/device execution"
    (let module F = P.Codex_provider_login_oauth_flow_execution_semantics in
     let module L = P.Codex_login_flow in
     let options =
       F.server_options_defaults ~codex_home:"/tmp/home" ~client_id:"cid"
         ~forced_chatgpt_workspace_id:None
     in
     let tokens : L.exchanged_tokens =
       {
         L.id_token = "h.e30.s";
         access_token = "h.e30.s";
         refresh_token = "r";
       }
     in
     let process_ok =
       (match
          F.process_request ~options
            ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
            ~actual_port:1455 ~state:"st" ~callback_completed:false
            ~exchange:(fun ~redirect_uri:_ ~code:_ -> Ok tokens)
            ~obtain_api_key:(fun _ -> Error "no")
            ~persist:(fun ~api_key:_ ~tokens:_ -> Ok ())
            ~target:"/auth/callback?state=wrong&code=x"
        with
       | F.Respond { status = 400; body = "State mismatch"; _ } -> true
       | _ -> false)
       &&
       match
         F.process_request ~options
           ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
           ~actual_port:1455 ~state:"st" ~callback_completed:false
           ~exchange:(fun ~redirect_uri:_ ~code:_ -> Ok tokens)
           ~obtain_api_key:(fun _ -> Error "no")
           ~persist:(fun ~api_key:_ ~tokens:_ -> Ok ())
           ~target:"/success?codex_streamlined_login=false&codex_streamlined_login=true"
       with
       | F.Respond_and_exit { body; result = Ok (); _ } ->
           body = P.Codex_login_pages.success_html
       | _ -> false
     in
     let poll_ok =
       let calls = ref 0 in
       let slept = ref 0.0 in
       let result =
         F.poll_for_token_with
           ~send:(fun ~url:_ ~body:_ ->
             incr calls;
             if !calls < 3 then Ok (403, "")
             else
               Ok
                 ( 200,
                   {|{"authorization_code":"c","code_challenge":"ch","code_verifier":"v"}|}
                 ))
           ~now:(fun () -> 1000.0)
           ~sleep:(fun seconds -> slept := !slept +. seconds)
           ~issuer:"https://auth.openai.com" ~device_auth_id:"d"
           ~user_code:"ABCD" ~interval:5
       in
       (match result with
       | Ok success -> success.L.authorization_code = "c"
       | Error _ -> false)
       && !slept = 10.0
     in
     let bind_ok =
       let state =
         {
           F.bind_port = 1455;
           bind_attempts = 9;
           bind_cancel_attempted = true;
           bind_using_fallback = false;
         }
       in
       match F.bind_step ~preferred_port:1455 state `Addr_in_use with
       | F.Bind_fallback next -> next.F.bind_port = 1457
       | _ -> false
     in
     let success_url_ok =
       match
         L.compose_success_url ~port:1455
           ~issuer:"https://auth.openai.com" ~id_token:"h.e30.s"
           ~access_token:"h.e30.s" ~codex_streamlined_login:false
           ~login_success_page:
             (L.Hosted_page
                {
                  url = "https://example.com/done?old=1#keep";
                  app_brand = L.Codex_brand;
                })
       with
       | L.Hosted_redirect url ->
           url = "https://example.com/done?source=login&app_brand=codex#keep"
       | L.Local_redirect _ -> false
     in
     process_ok && poll_ok && bind_ok && success_url_ok);

  check "r37 gateway discovery execution"
    (let module G = P.Codex_provider_gateway_discovery_execution_semantics in
     let module D = P.Codex_gateway_discovery in
     let serde_ok =
       (match
          G.config_server_oauth_of_json
            (P.Codex_json.Obj
               [
                 ("client_id", P.Codex_json.Str "cid");
                 ("scopes", P.Codex_json.Arr []);
               ])
        with
       | Ok (D.Discover_oauth overrides) ->
           overrides.D.ov_scopes = Some []
       | _ -> false)
       &&
       match
         G.config_server_oauth_of_json
           (P.Codex_json.Obj [ ("bogus", P.Codex_json.Str "x") ])
       with
       | Error message -> message = G.config_server_oauth_expecting
       | Ok _ -> false
     in
     let challenge_ok =
       G.discovery_challenges
         ~resource:"https://mcp.example.com:443/api"
         "Basic realm=\"x\", Bearer resource_metadata=\"https://mcp.example.com/.well-known/oauth-protected-resource\", scope=\"read write\", Bearer resource_metadata=\"https://evil.example.com/meta\""
       = [
           "Bearer resource_metadata=\"https://mcp.example.com/.well-known/oauth-protected-resource\", scope=\"read write\"";
         ]
       &&
       match
         G.insufficient_scope_challenge
           [
             ( "WWW-Authenticate",
               "Bearer error=\"insufficient_scope\", scope=\"read write\"" );
           ]
       with
       | Some challenge -> challenge.D.required_scope = Some "read write"
       | None -> false
     in
     let scopes_ok =
       G.select_discovered_scopes [ "read"; "bad scope"; "read"; "write" ]
       = [ "read"; "write" ]
       && G.discovery_status_class 405 = `Absent
       && G.discovery_status_class 500 = `Failure
     in
     serde_ok && challenge_ok && scopes_ok && G.registry_count = 54);


  check "r38 agent identity execution"
    (let module X = P.Codex_provider_agent_identity_execution_semantics in
     let module AI = P.Codex_agent_identity in
     let env_ok =
       X.environment_of_chatgpt_base_url "http://chatgpt.com/backend-api"
       |> Result.is_error
       && X.environment_of_chatgpt_base_url
            "https://chatgpt-staging.com/backend-api/"
          = Ok X.Staging
       && X.environment_of_chatgpt_base_url
            "https://chatgpt.com/backend-api?x=1"
          |> Result.is_error
     in
     let material =
       match X.generate_key_material_from_seed_material (String.make 64 '\x01') with
       | Ok m -> m
       | Error _ -> failwith "material"
     in
     let key : X.key =
       {
         agent_runtime_id = "agent-1";
         private_key_pkcs8_base64 = material.private_key_pkcs8_base64;
       }
     in
     let header_ok =
       match
         X.authorization_header_for_agent_task_at ~now:1700000000.0 key
           ~task_id:"task-1"
       with
       | Ok header -> (
           match X.verifying_key_from_private_key material.private_key_pkcs8_base64 with
           | Ok public_key -> (
               match X.verify_authorization_header ~public_key header with
               | Ok envelope -> envelope.AI.task_id = "task-1"
               | Error _ -> false)
           | Error _ -> false)
       | Error _ -> false
     in
     let strict_ok =
       (* unpadded / interior-padding STANDARD base64 rejected *)
       AI.seed_of_pkcs8_base64
         (String.sub material.private_key_pkcs8_base64 0
            (String.length material.private_key_pkcs8_base64 - 1))
       |> Result.is_error
       && (match
             X.task_id_from_response key
               (P.Codex_json.Obj [ ("task_id", P.Codex_json.int 7) ])
           with
          | Error message ->
              message = "failed to decode agent task registration response"
          | Ok _ -> false)
       && X.is_retryable_registration_status 503
       && not (X.is_retryable_registration_status 600)
       && X.decode_ssh_ed25519_public_key material.public_key_ssh
          |> Result.is_ok
     in
     let retry_ok =
       let calls = ref 0 in
       let result =
         X.retry_registration (fun () ->
             incr calls;
             if !calls < 3 then
               Error (X.retryable_registration_error "boom")
             else Ok "task")
       in
       result = Ok "task" && !calls = 3
     in
     env_ok && header_ok && strict_ok && retry_ok && X.registry_count = 56);

  check "r38 login auth modes execution"
    (let module Y = P.Codex_provider_login_auth_modes_execution_semantics in
     let module M = P.Codex_auth_modes in
     let program_ok =
       Y.resolve_provider_auth_program ~command:"foo/" ~cwd:"/work" = "foo/"
       && Y.resolve_provider_auth_program ~command:"./foo" ~cwd:"/work"
          = "/work/./foo"
       && Y.resolve_provider_auth_program ~command:"a/b" ~cwd:"/work"
          = "/work/a/b"
       && Y.resolve_provider_auth_program ~command:"/bin/foo" ~cwd:"/work"
          = "/bin/foo"
     in
     let source_ok =
       let descriptor token : Y.source_descriptor =
         {
           mode = "chatgpt";
           account_id = Some "acct";
           chatgpt_user_id = Some "user";
           workload_subject = None;
           agent_record = None;
           token = Ok token;
           is_chatgpt = true;
         }
       in
       Y.same_source_descriptors (Some (descriptor "tok"))
         (Some (descriptor "tok"))
       && not
            (Y.same_source_descriptors (Some (descriptor "tok"))
               (Some
                  {
                    (descriptor "tok") with
                    workload_subject = Some "subject";
                  }))
       && M.unicode_trim "\xc2\xa0hi\xe3\x80\x80" = "hi"
     in
     let bedrock_ok =
       (match
          Y.bedrock_access_keys_of_json
            (P.Codex_json.Obj
               [
                 ("access_key_id", P.Codex_json.Str "id");
                 ("secret_access_key", P.Codex_json.Str "secret");
                 ("session_token", P.Codex_json.int 3);
               ])
        with
       | Error _ -> true
       | Ok _ -> false)
       && Y.bedrock_access_keys_to_json
            {
              access_key_id = "id";
              secret_access_key = "secret";
              session_token = None;
            }
          = P.Codex_json.Obj
              [
                ("access_key_id", P.Codex_json.Str "id");
                ("secret_access_key", P.Codex_json.Str "secret");
              ]
     in
     program_ok && source_ok && bedrock_ok && Y.registry_count = 54);

  check "r38 grant owner bearer execution"
    (let module Y = P.Codex_provider_login_auth_modes_execution_semantics in
     let module M = P.Codex_auth_modes in
     let owner_ok =
       let descriptor login : Y.owner_descriptor =
         {
           owner_mode = "chatgpt";
           owner_workload_subject = None;
           owner_user_id = Some "user";
           owner_workspace_id = Some "ws";
           owner_login_owner_id = login;
         }
       in
       (* losing login metadata preserves the owner, not the login *)
       Y.same_owner_descriptors (Some (descriptor (Some "owner-1")))
         (Some (descriptor None))
       && not
            (Y.same_login_descriptors (Some (descriptor (Some "owner-1")))
               (Some (descriptor None)))
       && Y.compare_for_request
            { Y.default_change_state with owner_generation = 2L }
            ~expected_owner:1L ~prepared:Y.default_change_state
          = Y.Stale_owner
     in
     let bearer_ok =
       let calls = ref 0 in
       let clock = ref 100.0 in
       let refresher =
         Y.bearer_refresher_create
           ~run_command:(fun () ->
             incr calls;
             if !calls = 1 then Ok "token-1" else Error "down")
           ~now:(fun () -> !clock)
           ~refresh_interval_seconds:(Some 60.0)
       in
       Y.bearer_refresher_resolve refresher = Ok "token-1"
       && Y.bearer_refresher_resolve refresher = Ok "token-1"
       && !calls = 1
       && Y.bearer_refresher_refresh refresher = Error "down"
       (* failed refresh keeps the cached token *)
       && Y.bearer_refresher_resolve refresher = Ok "token-1"
       && Y.provider_auth_token_of_stdout ~command:"cmd"
            "\xc2\xa0tok\xe3\x80\x80\n"
          = Ok "tok"
     in
     let grant_ok =
       M.account_oauth_grant_revision_debug
       = "AccountOAuthGrantRevision { .. }"
       && Y.grant_current_tokens ~owner_is_current:(fun () -> false)
            ~read_stored:(fun () -> Error "must not read")
            {
              Y.grant_tokens =
                {
                  P.Codex_auth.id_token = P.Codex_auth.empty_id_token_info "";
                  access_token = "a";
                  refresh_token = "r";
                  oauth_provenance = None;
                  login_owner_id = None;
                  account_id = None;
                };
              grant_login_generation = 1L;
            }
          = Ok None
     in
     owner_ok && bearer_ok && grant_ok);


  check "r39 api bridge common execution"
    (let module X = P.Codex_provider_api_bridge_common_execution_semantics in
     let module E = P.Codex_api_error in
     let bridge_ok =
       (* slow_down keeps the raw whitespace message *)
       (match
          E.map_transport_http ~status:503 ~headers:[]
            ~body:
              "{\"error\":{\"code\":\"slow_down\",\"message\":\"  \"}}"
            ()
        with
       | E.Err_rate_limit_exceeded "  ", None -> true
       | _ -> false)
       (* strict UsageLimitMetadata: non-string plan falls
          through to RetryLimit *)
       && (match
             E.map_transport_http ~status:429 ~headers:[]
               ~body:
                 "{\"error\":{\"type\":\"usage_limit_reached\",\"plan_type\":7}}"
               ()
           with
          | E.Err_retry_limit { status = 429; _ }, None -> true
          | _ -> false)
       && (match
             E.map_transport_http ~status:429 ~headers:[]
               ~body:
                 "{\"error\":{\"type\":\"usage_limit_reached\",\"plan_type\":\"plus\",\"resets_at\":1700000000,\"limit_window_minutes\":300}}"
               ()
           with
          | E.Err_usage_limit_reached { plan_type = Some "plus"; _ }, None ->
              true
          | _ -> false)
       (* x-error-json is STANDARD base64, url-safe rejected *)
       && E.extract_x_error_json_code
            [ ("x-error-json", "eyJlcnJvciI6eyJjb2RlIjoieCJ9fQ==") ]
          = Some "x"
       && E.extract_x_error_json_code
            [ ("x-error-json", "eyJlcnJvciI6eyJjb2RlIjoieCJ9fQ") ]
          = None
       && X.is_azure_responses_provider "Azure" None
       && X.is_azure_responses_provider "test"
            (Some "https://foo.openai.azure.com/openai")
       && not
            (X.is_azure_responses_provider "test"
               (Some "https://myproxy.azurewebsites.net/openai"))
     in
     let splice_ok =
       let json =
         "{\"model\":\"m\",\"input\":[{\"type\":\"message\",\"internal_chat_message_metadata_passthrough\":{\"executed_tool_calls\":[{\"name\":\"t\",\"arguments\":{}}]}}]}"
       in
       let body : X.tool_result_body =
         {
           compact_bytes = 2;
           as_json = "{}";
           nested_call_id_json = Some "\"c1\"";
         }
       in
       match X.with_tool_results json [ (0, 0, body) ] with
       | Some out ->
           P.Codex_encoding_utilities.contains_substring out
             "\"tool_result\":{},\"tool_result_call_id\":\"c1\"}"
       | None -> false
     in
     let common_ok =
       X.reasoning_effort_to_json (X.Effort_custom "42")
       = P.Codex_json.int64 42L
       && X.reasoning_effort_to_json (X.Effort_custom "4x")
          = P.Codex_json.str "4x"
       && (match
             X.memory_summarize_output_of_json
               (P.Codex_json.Obj
                  [
                    ("raw_memory", P.Codex_json.Str "r");
                    ("memory_summary", P.Codex_json.Str "s");
                  ])
           with
          | Ok out -> out.output_raw_memory = "r"
          | Error () -> false)
       && X.model_refresh_hint
            [ ("x-model-etag", "a"); ("x-models-etag", "b") ]
          = Some (X.Models_etag "b")
       && X.treatment_from_headers
            [ ("x-codex-safety-buffering-enabled", "false");
              ("x-codex-safety-buffering-faster-model", "fast") ]
          = Some { X.treatment_faster_model = Some "fast" }
     in
     bridge_ok && splice_ok && common_ok && X.registry_count = 56);

  check "r39 api files media execution"
    (let module Y = P.Codex_provider_api_files_media_execution_semantics in
     let module F = P.Codex_files_upload in
     let module AE = P.Codex_api_endpoints in
     let strict_ok =
       (match
          F.create_file_response_of_json
            (P.Codex_json.Obj
               [
                 ("file_id", P.Codex_json.Str "f");
                 ("upload_url", P.Codex_json.Str "https://h/u");
                 ("upload_headers", P.Codex_json.Obj [ ("x", P.Codex_json.int 1) ]);
               ])
        with
       | Error () -> true
       | Ok _ -> false)
       && (match
             F.download_link_response_of_json
               (P.Codex_json.Obj
                  [
                    ("status", P.Codex_json.Str "success");
                    ("file_size_bytes", P.Codex_json.Num "-1");
                  ])
           with
          | Error () -> true
          | Ok _ -> false)
       && F.blob_retry_after_ms_at ~now_epoch_ms:0L
            [ ("x-ms-retry-after-ms", " 250") ]
          = None
       && F.blob_retry_after_ms_at ~now_epoch_ms:0L
            [ ("retry-after", "Wed, 21 Oct 2015 07:28:00 GMT") ]
          = Some 1445412480000L
       && AE.external_web_access_mode_to_string AE.Indexed = "indexed"
       && (match
             AE.image_response_of_json
               (P.Codex_json.Obj
                  [
                    ("created", P.Codex_json.int64 1L);
                    ( "data",
                      P.Codex_json.Arr
                        [ P.Codex_json.Obj [ ("generation_id", P.Codex_json.Str "g") ] ] );
                  ])
           with
          | Error _ -> true
          | Ok _ -> false)
     in
     let search_ok =
       Y.search_mcp_resource_action
         "/connector_openai_search_service/target/open/"
       = Some "open"
       && Y.search_mcp_resource_action
            "connector_openai_search_service//open"
          = None
       && (match
             Y.search_settings_of_json
               (P.Codex_json.Obj
                  [ ("external_web_access", P.Codex_json.Str "indexed") ])
           with
          | Ok settings ->
              settings.external_web_access
              = Some (Y.Access_mode Y.Access_indexed)
          | Error () -> false)
       && (match
             Y.search_commands_of_json
               (P.Codex_json.Obj
                  [
                    ( "sports",
                      P.Codex_json.Arr
                        [
                          P.Codex_json.Obj
                            [
                              ("fn", P.Codex_json.Str "schedule");
                              ("league", P.Codex_json.Str "nba");
                            ];
                        ] );
                  ])
           with
          | Ok commands -> commands.sports_ops <> None
          | Error () -> false)
     in
     let upload_ok =
       let clock = ref 1000.0 in
       let attempts = ref 0 in
       let events = ref [] in
       let host : Y.upload_host =
         {
           send_authorized =
             (fun ~meth:_ ~url ~body:_ ->
               if
                 P.Codex_encoding_utilities.contains_substring url "/uploaded"
               then
                 Ok
                   ( 200,
                     [],
                     "{\"status\":\"success\",\"download_url\":\"https://h/d\",\"file_name\":\"a.txt\",\"mime_type\":\"text/plain\",\"file_size_bytes\":5}" )
               else
                 Ok
                   ( 200,
                     [],
                     "{\"file_id\":\"file_1\",\"upload_url\":\"https://blob.example/u?sig=x\"}" ));
           put_blob =
             (fun ~url:_ ~headers:_ ~contents:_ ~timeout_seconds:_ ->
               incr attempts;
               if !attempts = 1 then
                 Y.Blob_status
                   { status = 503; headers = [ ("x-ms-request-id", "az") ] }
               else Y.Blob_success { status = 201 });
           open_contents = (fun () -> Ok "hello");
           now_seconds = (fun () -> !clock);
           sleep_seconds = (fun d -> clock := !clock +. d);
           new_uuid = (fun () -> "00000000-0000-4000-8000-000000000001");
           record_event = (fun e -> events := e :: !events);
         }
       in
       match
         Y.upload_openai_file host ~base_url:"https://api.example/backend-api/"
           ~file_name:"a.txt" ~file_size_bytes:5L ~hosted_upload:None
       with
       | Ok uploaded ->
           uploaded.uri = "sediment://file_1" && !attempts = 2
           && List.exists
                (fun (e : Y.upload_event) ->
                  e.event_name = "codex.openai_file_blob_upload_recovered")
                !events
       | Error _ -> false
     in
     strict_ok && search_ok && upload_ok && Y.registry_count = 54);


  check "r40 http host endpoint execution"
    (let module X =
       P.Codex_provider_http_host_endpoint_execution_semantics
     in
     let module H = P.Codex_http_client in
     let validate_ok =
       (match X.validate_endpoint_url "http://127.1:8080/v1" "base_url" with
        | Ok _ -> true
        | Error _ -> false)
       && (match
             X.validate_endpoint_url "http://127.999.0.1/v1" "base_url"
           with
           | Error _ -> true
           | Ok _ -> false)
       && (match X.validate_https_endpoint_url "http://localhost/v1" "u" with
           | Error "u URLs must use HTTPS without userinfo or fragments" ->
               true
           | _ -> false)
       && H.is_loopback_host "0x7f.1"
       && not (H.is_loopback_host "127.evil.example")
       && not (H.is_loopback_host "127.0.0.1.evil.example")
     in
     let classify_ok =
       X.classify_openai_api_url "https://api.openai.com.../v1"
       = X.Unsupported
       && H.classify_openai_api_url "https://api.openai.com.../v1"
          = H.Unsupported
       && X.is_openai_api_url "https://api.openai.com.:443/v1"
       && X.classify_openai_api_url "https://foo.chat.openai.com/v1"
          = X.Unsupported
       && X.production_agrees "https://us.chatgpt.com/backend-api"
     in
     let routing_ok =
       let headers =
         [
           ("set-cookie", "__oailb=route; Path=/backend-api; Secure");
           ("set-cookie", "__cflb=edge; Path=/backend-api; Secure");
           ("set-cookie", "session=secret; Path=/; Secure");
         ]
       in
       match
         X.routing_affinity_from_response ~now:1000.0
           "wss://chatgpt.com/backend-api/codex" headers
       with
       | None -> false
       | Some affinity ->
           (match
              X.routing_affinity_merge_cookie_header ~now:1000.0 affinity
                "https://chatgpt.com/backend-api/codex"
                (Some
                   {
                     X.header_text = "__oailb=stale; theme=dark";
                     header_sensitive = false;
                   })
            with
            | Some merged ->
                merged.header_sensitive
                && merged.header_text
                   = "theme=dark; __oailb=route; __cflb=edge"
            | None -> false)
           && X.routing_affinity_cookie_header ~now:1000.0 affinity
                "https://chatgpt.com/other"
              = None
           && X.routing_affinity_from_response ~now:1000.0
                "https://chatgpt.com/backend-api/codex"
                (headers @ [ ("set-cookie", "__oailb=again; Path=/; Secure") ])
              = None
           && H.capture_routing_cookies
                (headers @ [ ("set-cookie", "__oailb=again; Path=/; Secure") ])
              = []
     in
     validate_ok && classify_ok && routing_ok && X.registry_count = 52);

  check "r40 http request draft execution"
    (let module X =
       P.Codex_provider_http_host_endpoint_execution_semantics
     in
     match X.request_draft_new "POST" "https://user:pass@example.com/v1" with
     | Error _ -> false
     | Ok draft ->
         let draft =
           X.request_draft_extend_headers draft
             [ ("X-Test", "one"); ("x-test", "two") ]
         in
         let draft =
           {
             draft with
             X.draft_headers =
               draft.X.draft_headers @ [ X.Append_header ("x-test", "three") ];
             draft_request =
               X.prevent_body_redirects
                 {
                   draft.X.draft_request with
                   X.draft_body = X.Draft_replayable "body";
                   draft_timeout_ms = Some 5000L;
                 };
           }
         in
         let built = X.request_draft_build draft in
         built.built_headers
         = [
             ("x-test", "two");
             ("x-test", "three");
             ("authorization", "Basic dXNlcjpwYXNz");
           ]
         && built.built_timeout_ms = Some 5000L
         && X.draft_body_len built.built_body = Some 4
         && not (X.draft_body_replayable built.built_body));

  check "r40 http tls root execution"
    (let module Y = P.Codex_provider_http_tls_root_execution_semantics in
     let logs = ref [] in
     let log message = logs := message :: !logs in
     let dir = Filename.temp_file "occx-r40-ca" "" in
     Sys.remove dir;
     Unix.mkdir dir 0o700;
     let cert_der = "\x30\x03\x02\x01\x05" in
     let encode der =
       (* tiny standard-base64 for the fixture *)
       let alphabet =
         "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
       in
       let buf = Buffer.create 16 in
       let n = String.length der in
       let rec go i =
         if i < n then begin
           let a = Char.code der.[i] in
           let b = if i + 1 < n then Char.code der.[i + 1] else 0 in
           let c = if i + 2 < n then Char.code der.[i + 2] else 0 in
           Buffer.add_char buf alphabet.[a lsr 2];
           Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
           Buffer.add_char buf
             (if i + 1 < n then alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
              else '=');
           Buffer.add_char buf
             (if i + 2 < n then alphabet.[c land 63] else '=');
           go (i + 3)
         end
       in
       go 0;
       Buffer.contents buf
     in
     let write name contents =
       let path = Filename.concat dir name in
       let channel = open_out_bin path in
       output_string channel contents;
       close_out channel;
       path
     in
     let trusted_path =
       write "trusted.pem"
         ("-----BEGIN TRUSTED CERTIFICATE-----\n"
         ^ encode (cert_der ^ "\x05\x00")
         ^ "\n-----END TRUSTED CERTIFICATE-----\n"
         ^ "-----BEGIN X509 CRL-----\n"
         ^ encode "\x30\x00"
         ^ "\n-----END X509 CRL-----\n")
     in
     let env : Y.env_source =
       {
         var =
           (fun name ->
             if name = "CODEX_CA_CERTIFICATE" then Some trusted_path
             else if name = "SSL_CERT_FILE" then Some "/nonexistent"
             else None);
       }
     in
     let bundle_ok =
       Y.production_selection_agrees env
       &&
       match Y.configured_ca_bundle env with
       | Some bundle -> (
           match Y.load_certificates ~log bundle with
           | Ok [ der ] -> der = cert_der
           | _ -> false)
       | None -> false
     in
     let empty_path = write "empty.pem" "no certificates here\n" in
     let empty_ok =
       match
         Y.parse_certificates ~log
           {
             Y.bundle_source_env = "SSL_CERT_FILE";
             bundle_path = empty_path;
           }
       with
       | Error error ->
           Y.build_custom_ca_error_io_kind error = Y.Io_invalid_data
           && P.Codex_encoding_utilities.contains_substring
                (Y.build_custom_ca_error_to_string error)
                "no certificates found in PEM file"
       | Ok _ -> false
     in
     let loader = Y.native_roots_loader_create () in
     let loads = ref 0 in
     let load () =
       incr loads;
       { Y.root_certificates = [ string_of_int !loads ] }
     in
     let coalesce_ok =
       let first = Y.native_roots_loader_load loader load in
       let second = Y.native_roots_loader_load loader load in
       first.root_certificates = [ "1" ]
       && second.root_certificates = [ "2" ]
       && Y.native_roots_load
            ~var_os:(fun name ->
              if name = "SSL_CERT_DIR" then Some "" else None)
            ~loader ~load
          = { Y.root_certificates = [ "3" ] }
     in
     let probe_ok =
       let host : Y.probe_host =
         {
           probe_var =
             (fun name ->
               if name = Y.probe_url_env then Some "https://example.com/"
               else None);
           probe_var_os = (fun _ -> Some "");
           probe_build_client =
             (fun builder ->
               if builder.probe_timeout_seconds = Some 5
                  && builder.probe_min_tls13 && builder.probe_no_proxy
               then Ok "client"
               else Error "builder shape");
           probe_post = (fun _ -> Ok (200, "ok"));
         }
       in
       Y.probe_main ~runtime_ok:true host = (0, "ok", "")
     in
     bundle_ok && empty_ok && coalesce_ok && probe_ok
     && Y.registry_count = 52);

  check "r41 http client builder execution"
    (let module X =
       P.Codex_provider_http_client_builder_execution_semantics
     in
     let module H = P.Codex_http_client in
     let headers =
       [
         ("cf-ray", X.header_value "ray");
         ("x-request-id", X.header_value "\xff");
         ("x-oai-request-id", X.sensitive_header_value "secret");
         ("x-ms-request-id", X.header_value "ms");
         ("X-Request-Id", X.header_value "second");
       ]
     in
     let header_ok =
       X.preferred_request_id headers = Some "secret"
       && X.request_id_summary_to_string headers
          = "x-ms-request-id: ms, cf-ray: ray"
       && X.copy_request_id_headers headers
          = [
              ("x-request-id", X.header_value "\xff");
              ("x-request-id", X.header_value "second");
              ("x-oai-request-id", X.sensitive_header_value "secret");
              ("x-ms-request-id", X.header_value "ms");
              ("cf-ray", X.header_value "ray");
            ]
       && H.header_text [ ("x-request-id", "\xff") ] "x-request-id" = None
       && H.copy_request_id_headers
            [ ("cf-ray", "ray"); ("X-Request-Id", "id") ]
          = [ ("x-request-id", "id"); ("cf-ray", "ray") ]
     in
     let builder_ok =
       let pool : X.routed_pool =
         {
           X.pool_id = "pool";
           pool_logging = X.Logging_enabled;
           pool_default_headers = [];
           pool_protects_sensitive = false;
         }
       in
       let request =
         X.request_builder_routed pool "GET" "https://example.com"
         |> X.request_builder_same_origin_redirects_only
       in
       (match request.X.builder_request with
       | Error
           (X.Http_build_error
              "same-origin redirects require sensitive header protection") ->
           true
       | _ -> false)
       && X.production_builder_agrees
     in
     let json_ok =
       let client = X.http_client_new "inner" in
       let request =
         X.http_client_post client "https://example.com/v1?x=1"
         |> (fun r -> X.request_builder_query r [ ("q", "a b") ])
         |> (fun r ->
              X.request_builder_json r
                (P.Codex_json.obj [ ("a", P.Codex_json.int 1) ]))
         |> (fun r -> X.request_builder_bearer_auth r "tok")
       in
       match request.X.builder_request with
       | Ok draft ->
           let built = X.request_draft_build draft in
           built.X.wire_url = "https://example.com/v1?x=1&q=a+b"
           && X.header_map_get built.X.wire_headers "content-type"
              = Some (X.header_value "application/json")
           && (match
                 X.header_map_get built.X.wire_headers "authorization"
               with
              | Some value -> value.X.value_sensitive
              | None -> false)
       | Error _ -> false
     in
     let fallback_ok =
       let fallback = ref false in
       let state =
         X.builder_with_reuse_key (X.builder_new ())
           ("direct", fallback)
       in
       let host : X.builder_host =
         {
           X.host_build_with_custom_ca = (fun _ -> Error "bad ca");
           host_build_plain = (fun _ -> Ok "plain");
           host_new_client = (fun () -> "new");
           host_warn = (fun _ -> ());
         }
       in
       let client = X.builder_build_direct_with_fallback state host in
       !fallback && not (X.http_client_request_logging_enabled client = false)
     in
     header_ok && builder_ok && json_ok && fallback_ok
     && X.registry_count = 80);

  check "r41 http proxy policy execution"
    (let module Y =
       P.Codex_provider_http_proxy_policy_execution_semantics
     in
     let getenv = function
       | "HTTPS_PROXY" -> Some "http://proxy.example:8080"
       | "NO_PROXY" -> Some ".example.com"
       | _ -> None
     in
     let proxy_ok =
       Y.production_agrees getenv Y.Policy_respect_system_proxy
         "wss://example.com/socket"
       && Y.parse_proxy_list "SOCKS5 proxy.example:1080; DIRECT" "https"
          = Y.Parsed_direct
       && Y.parse_proxy_list "https=proxy.example:8443" "https"
          = Y.Parsed_proxy "http://proxy.example:8443"
       && (match Y.request_origin_parse "https://EXAMPLE.com/path" with
          | Some origin ->
              Y.no_proxy_matches_origin ".example.com" origin
              && not (Y.no_proxy_matches_origin "other.example" origin)
          | None -> false)
     in
     let policy_ok =
       let controller = Y.network_policy_controller_default () in
       let policy = Y.controller_policy controller in
       let published =
         Y.controller_publish controller (Y.network_policy_revision policy)
           Y.Destination_unrestricted
       in
       let account = Y.network_policy_for_current_account policy in
       let permit =
         match Y.network_policy_acquire account "https://example.com/a" with
         | Ok permit -> Some permit
         | Error _ -> None
       in
       Y.network_policy_invalidate policy;
       published
       && (match permit with
          | Some permit ->
              Y.network_permit_check permit = Error Y.Denied_revoked
          | None -> false)
       && Y.network_policy_acquire account "https://example.com/a"
          = Error Y.Denied_revoked
     in
     let redirect_ok =
       let headers =
         [
           Y.redirect_header "authorization" "Bearer x";
           Y.redirect_header "content-type" "application/json";
           {
             (Y.redirect_header "x-secret" "s") with
             Y.redirect_sensitive = true;
           };
         ]
       in
       let next =
         Y.redirect_request_next ~status:302 ~meth:"POST" ~headers
           ~version:"HTTP/1.1" ~timeout_ms:None ~replay:None
           ~next_url:"https://other.example/next"
       in
       (match next with
       | Some request ->
           request.Y.redirect_method = "GET"
           && Y.remove_sensitive_headers request.Y.redirect_headers
                "https://example.com/a" "https://other.example/next" true
              = []
       | None -> false)
       && Y.redirect_url "https://example.com/a/b?x=1"
            [ Y.redirect_header "location" "../c" ]
          = Some "https://example.com/c"
       && Y.insert_referer [] "https://user@example.com/a?x=1#frag"
            "https://other.example/"
          = [ Y.redirect_header "referer" "https://example.com/" ]
     in
     let tls_ok =
       Y.should_retry_with_rustls ~is_connect:true ~is_timeout:false
         [ { Y.source_message = "tlsv1 alert protocol version";
             source_os_error = None } ]
       && not
            (Y.should_retry_with_rustls ~is_connect:true ~is_timeout:false
               [
                 { Y.source_message = "bad protocol version";
                   source_os_error = None };
                 { Y.source_message = "certificate expired";
                   source_os_error = None };
               ])
     in
     proxy_ok && policy_ok && redirect_ok && tls_ok
     && Y.registry_count = 74);

  check "r42 http platform proxy execution"
    (let module X =
       P.Codex_provider_http_platform_proxy_execution_semantics
     in
     let module PP = P.Codex_platform_proxy in
     let entry ty host port =
       [
         (X.cf_type_key, X.Cf_string ty);
         (X.cf_host_key, X.Cf_string host);
         (X.cf_port_key, X.Cf_number port);
       ]
     in
     let macos_ok =
       X.proxy_array_decision ~cf_url_ok:(fun _ -> true)
         ~execute_pac:(fun _ -> Error P.Codex_http_client.Connect_timeout)
         [
           entry X.cf_type_socks "socks.example" 1080;
           entry X.cf_type_https "proxy.example" 8080;
         ]
       = X.Proxy "http://proxy.example:8080"
       && X.proxy_array_decision ~cf_url_ok:(fun _ -> true)
            ~execute_pac:(fun _ -> Ok [])
            [ entry X.cf_type_socks "socks.example" 1080 ]
          = X.Unavailable P.Codex_http_client.Unsupported_proxy_scheme
       && X.macos_configuration_of_entries
            [
              entry X.cf_type_socks "socks.example" 1080;
              entry X.cf_type_none "" 0;
            ]
          = X.Configuration_direct
       && (let pac =
             X.execute_pac ~create_source:(fun () -> true)
               ~run_slice:(fun () -> X.Pac_pending)
           in
           pac.X.pac_result = Error P.Codex_http_client.Connect_timeout
           && pac.X.pac_slices_run = 100 && pac.X.pac_source_invalidated)
       && X.production_agrees ()
     in
     let windows_ok =
       let origin =
         { X.origin_scheme = "https"; X.origin_host = "example.com" }
       in
       (* ERROR_FILE_NOT_FOUND is WPAD auto-detect, in both the
          execution module and production windows_resolve. *)
       X.windows_resolve ~ie_config:(Error 2)
         ~winhttp_resolve:(fun _ options _ ->
           if options.X.options_auto_detect_flags = 3 then X.Direct
           else X.Unavailable P.Codex_http_client.Resolver_error)
         "https://example.com/" origin
       = X.Direct
       && PP.windows_resolve ~ie_config:(Error 2)
            ~winhttp_resolve:(fun _ options _ ->
              if options.PP.auto_detect_flags = 3 then PP.Sp_direct
              else PP.Sp_unavailable P.Codex_http_client.Resolver_error)
            "https://example.com/"
            { PP.scheme = "https"; host = "example.com"; port = 443 }
          = PP.Sp_direct
       && X.proxy_bypass_matches_origin "<local>\011example.com"
            { X.origin_scheme = "https"; X.origin_host = "intranet" }
       && PP.proxy_bypass_matches_origin "<local>\012example.com"
            { PP.scheme = "https"; host = "intranet"; port = 443 }
       && PP.pipe_proxy_tls "not a url" = Error "relative URL without a base"
       && PP.pipe_proxy_tls "https://proxy.example"
          = Ok PP.Proxy_tls_custom
       && X.wide_units_to_string (X.wide_null "a\xc3\xa9") = "a\xc3\xa9"
     in
     let auth_ok =
       X.can_authenticate_route "https://example.com/"
         (Some "http://proxy.example:8080")
       && not
            (X.can_authenticate_route "http://example.com/"
               (Some "http://proxy.example:8080"))
       && X.select_authenticated ~curl_local_port:5000 [ 4000; 5000 ]
          = Ok 5000
       && X.drain_prefix ~readiness_present:true
            [ X.Prefix_again; X.Prefix_bytes "ab"; X.Prefix_eof ]
          = Ok ("ab", 1)
       && X.pipe_listener_steps ~accepts:2 ~next_create_ok:(fun _ -> true)
          = [ X.Pipe_serve_first_reuse; X.Pipe_serve_reauthenticate ]
     in
     macos_ok && windows_ok && auth_ok && X.registry_count = 56);

  check "r42 api guardian timing headers execution"
    (let module X =
       P.Codex_provider_api_guardian_timing_headers_execution_semantics
     in
     let module J = P.Codex_json in
     let guardian_ok =
       match
         X.parse_guardian_assessment ~response_id:(Some "resp")
           ~metadata:
             (Some
                (J.obj
                   [
                     ( "guardian",
                       J.obj
                         [
                           ("item_id", J.str "item");
                           ("requires_review", J.bool false);
                         ] );
                   ]))
       with
       | Some assessment ->
           not assessment.X.guardian_requires_review
           && X.parse_guardian_assessment ~response_id:(Some "")
                ~metadata:None
              = None
       | None -> false
     in
     let timing_ok =
       let pre_visible =
         J.obj
           [
             ("version", J.int 1);
             ("complete", J.bool true);
             ("boundary", J.str "response_end");
             ("numEngineCalls", J.int 2);
             ("engineServiceTtftMs", J.Num "12.5");
             ("engine_service_sampling_ms", J.Num "30");
           ]
       in
       X.parse_pre_visible pre_visible <> None
       && P.Codex_sse.parse_engine_pre_visible pre_visible <> None
       && P.Codex_sse.parse_engine_pre_visible
            (J.obj [ ("version", J.int 1) ])
          = None
       && X.parse_pre_visible
            (J.obj
               [
                 ("version", J.int 1);
                 ("complete", J.bool false);
                 ("boundary", J.str "response_end");
                 ("numEngineCalls", J.int 1);
                 ("num_engine_calls", J.int 1);
               ])
          = None
       && (match
             X.parse_completed
               (J.obj
                  [
                    ("scope", J.str "response");
                    ("num_engine_calls", J.int 1);
                    ("engine_iapi_total_ms", J.Num "100");
                    ("sampling_and_stream_total_ms", J.Num "40");
                  ])
           with
          | Some durations -> durations.X.ttft_ms = 60.0
          | None -> false)
     in
     let headers_ok =
       X.model_refresh_hint
         [ ("x-models-etag", ""); ("x-models-etag", "late") ]
       = None
       && X.model_refresh_hint
            [ ("x-models-etag", ""); ("x-model-etag", "m") ]
          = Some (X.Model_etag "m")
       && X.json_headers_to_http_headers
            [
              ("X-Count", J.Num "1e2");
              ("x-count", J.int 3);
              ("bad name", J.str "v");
              ("x-flag", J.bool true);
              ("x-obj", J.obj []);
            ]
          = [ ("x-count", "3"); ("x-flag", "true") ]
       && X.production_agrees ()
     in
     let images_ok =
       let edit =
         X.image_edit_request_to_json
           {
             X.edit_images = [ X.Image_file "file_1" ];
             edit_prompt = "p";
             edit_output =
               Some
                 {
                   X.gif_frame_count = Some 9;
                   gif_frame_duration_ms = None;
                 };
             edit_background = Some X.Background_auto;
             edit_model = "m";
             edit_n = None;
             edit_quality = None;
             edit_size = None;
           }
       in
       J.to_string edit
       = "{\"images\":[{\"file_id\":\"file_1\"}],\"prompt\":\"p\",\
          \"output_format\":\"gif\",\"frame_count\":9,\
          \"background\":\"auto\",\"model\":\"m\"}"
       && J.to_string
            (P.Codex_api_endpoints.image_edit_request_to_json
               {
                 P.Codex_api_endpoints.edit_images =
                   [ P.Codex_api_endpoints.Image_inline "data:x" ];
                 edit_prompt = "p";
                 edit_output_gif = None;
                 edit_background = None;
                 edit_model = "m";
                 edit_n = None;
                 edit_quality = None;
                 edit_size = None;
               })
          = "{\"images\":[{\"image_url\":\"data:x\"}],\"prompt\":\"p\",\
             \"model\":\"m\"}"
       && X.is_azure_responses_provider "test"
            (Some "https://foo.OPENAI.AZURE.com/openai")
       && not
            (X.is_azure_responses_provider "test"
               (Some "https://myproxy.azurewebsites.net/openai"))
     in
     guardian_ok && timing_ok && headers_ok && images_ok
     && X.registry_count = 54);

  check "r43 api memories search safety execution"
    (let module X =
       P.Codex_provider_api_memories_search_safety_execution_semantics
     in
     let module J = P.Codex_json in
     let captured = ref [] in
     let session =
       {
         X.execute =
           (fun ~meth ~path ~extra_headers:_ ~body ->
             captured := (meth, path, body) :: !captured;
             if path = X.memories_path then
               Ok
                 "{\"output\":[{\"trace_summary\":\"raw\",\"memory_summary\":\"mem\"},{\"raw_memory\":\"raw2\",\"memory_summary\":\"mem2\"}]}"
             else
               Ok
                 "{\"encrypted_output\":\"cipher\",\"output\":\"result\",\"results\":[{\"type\":\"text_result\",\"future_field\":{\"preserved\":true}}]}");
         request_telemetry = None;
       }
     in
     let memories_ok =
       let client =
         X.memories_with_telemetry (X.memories_client_new session)
           (Some "telemetry")
       in
       let input =
         {
           X.input_model = "gpt-test";
           input_raw_memories =
             [
               {
                 X.raw_id = "trace-1";
                 raw_metadata = { X.source_path = "/tmp/trace.json" };
                 raw_items = [ J.obj [ ("type", J.str "message") ] ];
               };
             ];
           input_reasoning = None;
         }
       in
       (match X.memories_summarize_input client input ~extra_headers:[] with
       | Ok [ o1; o2 ] ->
           o1.X.output_raw_memory = "raw"
           && o2.X.output_raw_memory = "raw2"
           && o2.X.output_memory_summary = "mem2"
       | _ -> false)
       && (match !captured with
          | ("POST", "memories/trace_summarize", Some body) :: _ ->
              J.to_string body
              = "{\"model\":\"gpt-test\",\"traces\":[{\"id\":\"trace-1\",\"metadata\":{\"source_path\":\"/tmp/trace.json\"},\"items\":[{\"type\":\"message\"}]}]}"
          | _ -> false)
       && (match
             X.memory_summarize_output_of_json
               (J.obj
                  [
                    ("trace_summary", J.str "a");
                    ("raw_memory", J.str "b");
                    ("memory_summary", J.str "c");
                  ])
           with
          | Error _ -> true
          | Ok _ -> false)
       && (match
             X.memories_summarize_input_with_encoder client
               ~encode:(fun () -> Error "boom") ~extra_headers:[]
           with
          | Error (P.Codex_api_error.Stream msg) ->
              msg = "failed to encode memory summarize input: boom"
          | _ -> false)
     in
     let search_ok =
       let client = X.search_client_new session in
       let request =
         {
           X.request_id = "search-session";
           request_model = "gpt-test";
           request_reasoning = None;
           request_input = Some (X.Search_text "find this");
           request_commands =
             Some
               {
                 X.default_search_commands with
                 cmd_search_query =
                   Some
                     [
                       {
                         X.query_q = "OpenAI news";
                         query_recency = Some "7";
                         query_domains = Some [ "openai.com" ];
                       };
                     ];
                 cmd_open =
                   Some
                     [ { X.open_ref_id = "https://openai.com"; open_lineno = Some "12" } ];
                 cmd_sports =
                   Some
                     [
                       {
                         X.sports_tool = None;
                         sports_fn = X.Schedule;
                         sports_league = X.Nba;
                         sports_team = None;
                         sports_opponent = None;
                         sports_date_from = None;
                         sports_date_to = None;
                         sports_num_games = None;
                         sports_locale = None;
                       };
                     ];
                 cmd_response_length = Some X.Short;
               };
           request_settings =
             Some
               {
                 X.default_search_settings with
                 settings_search_context_size = Some X.Low_context;
                 settings_external_web_access =
                   Some (X.Access_mode X.Live);
                 settings_allowed_callers = Some [ X.Direct; X.Code_interpreter ];
               };
           request_max_output_tokens = None;
         }
       in
       J.to_string (X.search_request_to_json request)
       = "{\"id\":\"search-session\",\"model\":\"gpt-test\",\"input\":\"find this\",\"commands\":{\"search_query\":[{\"q\":\"OpenAI news\",\"recency\":7,\"domains\":[\"openai.com\"]}],\"open\":[{\"ref_id\":\"https://openai.com\",\"lineno\":12}],\"sports\":[{\"fn\":\"schedule\",\"league\":\"nba\"}],\"response_length\":\"short\"},\"settings\":{\"search_context_size\":\"low\",\"allowed_callers\":[\"direct\",\"code_interpreter\"],\"external_web_access\":\"live\"}}"
       && (match X.search client request ~extra_headers:[] with
          | Ok resp ->
              resp.X.response_encrypted_output = Some "cipher"
              && resp.X.response_output = "result"
              && (match resp.X.response_results with
                 | Some [ item ] ->
                     J.to_string item
                     = "{\"type\":\"text_result\",\"future_field\":{\"preserved\":true}}"
                 | _ -> false)
          | Error _ -> false)
       && (match !captured with
          | ("POST", "alpha/search", Some _) :: _ -> true
          | _ -> false)
       && X.search_mcp_resource_action
            "/connector_openai_search_service/target/read/"
          = Some "read"
       && X.search_mcp_resource_action "connector_openai_search_service//read"
          = None
       && X.search_mcp_resource_action
            "connector_openai_search_service/target/read/extra"
          = None
       && X.search_mcp_resource_action "other/target/read" = None
       && (match
             X.search_commands_of_json
               (J.obj
                  [
                    ( "finance",
                      J.arr
                        [
                          J.obj
                            [
                              ("ticker", J.str "AAPL");
                              ("type", J.str "equity");
                            ];
                        ] );
                  ])
           with
          | Ok c -> (
              match c.X.cmd_finance with
              | Some [ f ] ->
                  f.X.finance_type = X.Equity && f.X.finance_market = None
              | _ -> false)
          | Error _ -> false)
       && (match
             X.search_response_of_json (J.obj [ ("output", J.str "only") ])
           with
          | Ok resp ->
              resp.X.response_encrypted_output = None
              && resp.X.response_results = None
          | Error _ -> false)
     in
     let safety_ok =
       X.treatment_from_headers [] = None
       && (match
             X.treatment_from_headers
               [ ("x-codex-safety-buffering-enabled", "false") ]
           with
          | Some t -> t.X.faster_model = None
          | None -> false)
       && (match
             X.treatment_from_headers
               [
                 ("X-Codex-Safety-Buffering-Enabled", "false");
                 ("x-codex-safety-buffering-faster-model", "fast model");
                 ("x-codex-safety-buffering-faster-model", "second");
               ]
           with
          | Some t -> t.X.faster_model = Some "fast model"
          | None -> false)
       && (match
             X.treatment_from_headers
               [ ("x-codex-safety-buffering-faster-model", "bad\127model") ]
           with
          | Some t -> t.X.faster_model = None
          | None -> false)
     in
     memories_ok && search_ok && safety_ok && X.production_agrees ()
     && X.registry_count = 54);

  check "r43 api error telemetry client execution"
    (let module X =
       P.Codex_provider_api_error_telemetry_client_execution_semantics
     in
     let module J = P.Codex_json in
     let module Err = P.Codex_api_error in
     let error_ok =
       X.api_error_display (Err.Api { status = 500; message = "boom" })
       = "api error 500: boom"
       && X.api_error_display Err.Flex_unavailable
          = "Flex capacity unavailable."
       && X.audio_input_error_kind "audio_too_large"
            (Some "The combined audio input is too large.")
          = Err.Combined_too_large
       && X.audio_input_error_kind "audio_too_large"
            (Some "Audio duration 12.5 exceeds maximum duration of 10.")
          = Err.Recording_too_long
       && X.audio_input_error_kind "audio_too_large"
            (Some "Audio duration 5 exceeds maximum duration of 10.")
          = Err.Unknown_size_limit
       && X.audio_input_error_kind "invalid_audio" None = Err.Recording
       && (match
             X.parse_terminal_provider_error
               (Some (J.obj [ ("code", J.str "insufficient_quota") ]))
               (Some 429)
           with
          | None -> true
          | Some _ -> false)
       && (match
             X.parse_terminal_provider_error
               (Some
                  (J.obj
                     [
                       ("code", J.str "invalid_prompt");
                       ("message", J.str "   ");
                     ]))
               None
           with
          | Some (Err.Invalid_prompt { message }) -> message = "   "
          | _ -> false)
       && (match
             X.parse_http_provider_error
               (J.obj
                  [
                    ( "error",
                      J.obj
                        [
                          ("code", J.str "cyber_policy");
                          ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                        ] );
                    ("response_id", J.str "resp_1");
                    ("response", J.obj []);
                  ])
               400
           with
          | Some (Err.Cyber_policy { context; _ }) ->
              context.response_id = Some "resp_1"
              && context.fallback = None
          | _ -> false)
       && (match
             X.parse_failed_response
               (Some
                  (J.obj
                     [
                       ( "error",
                         J.obj
                           [
                             ("code", J.str "rate_limit_exceeded");
                             ("code", J.str "slow_down");
                             ("message", J.str "try again in 2s");
                           ] );
                     ]))
           with
          | Err.Stream msg -> msg = "response.failed event received"
          | _ -> false)
       && X.try_parse_retry_delay "Please try again in 250ms." = Some 0.25
       && X.try_parse_retry_delay "try again in later, try again in 3 seconds"
          = Some 3.0
     in
     let telemetry_ok =
       let events = ref [] in
       let telemetry =
         {
           X.on_dispatch = X.default_on_dispatch;
           on_request =
             (fun ~attempt ~status ~error ~duration_ms ->
               events :=
                 (attempt, status, error <> None, duration_ms) :: !events);
         }
       in
       let result =
         X.run_with_request_telemetry ~telemetry:(Some telemetry)
           ~run_with_retry:(fun attempt_fn ->
             let _ = attempt_fn 1L in
             attempt_fn 2L)
           ~send:(fun attempt ->
             if attempt = 1L then
               Error
                 (X.Transport_http { status = 429; message = "slow down" })
             else Ok { X.status = 200 })
           ~elapsed_ms:(fun () -> 42L)
       in
       result = Ok { X.status = 200 }
       && List.rev !events
          = [ (1L, Some 429, true, 42L); (2L, Some 200, false, 42L) ]
       && X.http_status (X.Transport_other "dns") = None
     in
     let client_ok =
       let provider =
         {
           X.provider_name = "Azure";
           base_url = "https://example.com/v1///";
           query_params = Some [ ("api-version", "2025-01-01") ];
           provider_headers = [ ("x-test", "1") ];
           provider_retry =
             {
               X.max_attempts = 3L;
               base_delay_ms = 200L;
               retry_429 = true;
               retry_5xx = true;
               retry_transport = false;
             };
           stream_idle_timeout_ms = 1000L;
         }
       in
       X.is_azure_provider_name provider.X.provider_name
       && X.url_for_path provider "/responses"
          = "https://example.com/v1/responses?api-version=2025-01-01"
       && X.url_for_path { provider with query_params = Some [] } ""
          = "https://example.com/v1"
       && (let policy = X.retry_config_to_policy provider.X.provider_retry in
           policy.X.policy_max_attempts = 3L
           && policy.X.policy_retry_on.X.on_retry_429
           && not policy.X.policy_retry_on.X.on_retry_transport)
       && (let req = X.build_request provider ~meth:"POST" ~path:"responses" in
           req.X.request_body = None
           && req.X.request_timeout_ms = None
           && req.X.request_headers = [ ("x-test", "1") ])
       && X.websocket_url_for_path
            { provider with query_params = None }
            "responses" ~parse_url:(fun u -> Ok u)
          = Ok "wss://example.com/v1/responses"
       && X.websocket_url_for_path
            { provider with base_url = "ftp://example.com"; query_params = None }
            "responses" ~parse_url:(fun u -> Ok u)
          = Ok "ftp://example.com/responses"
       && (let sent = ref [] in
           X.sse_stream
             ~send:(fun item ->
               sent := item :: !sent;
               true)
             [ X.Frame_data "one"; X.Frame_closed; X.Frame_data "two" ];
           List.rev !sent
           = [
               Ok "one";
               Error (X.Stream_error "stream closed before completion");
             ])
       && (let sent = ref [] in
           X.sse_stream
             ~send:(fun item ->
               sent := item :: !sent;
               false)
             [ X.Frame_data "one"; X.Frame_data "two" ];
           List.rev !sent = [ Ok "one" ])
     in
     error_ok && telemetry_ok && client_ok && X.production_agrees ()
     && X.registry_count = 60);


  check "r44 backend types usage wire"
    (let module X = P.Codex_provider_backend_types_usage_wire_semantics in
     let module J = P.Codex_json in
     let parse str =
       match J.of_string str with Ok j -> j | Error _ -> J.null
     in
     let types_ok =
       (match
          X.workspace_messages_response_of_json (parse "{}")
        with
       | Ok [] -> true
       | _ -> false)
       && (match
             X.consume_response_of_json (parse "{\"code\":\"no_credit\"}")
           with
          | Ok (X.No_credit, 0L) -> true
          | _ -> false)
       && (match
             X.account_entry_of_json
               (parse
                  "{\"id\":\"a1\",\"can_access_with_session\":true,\
                   \"sso_connection_name\":null,\
                   \"workspace_backend_origin\":\"https://gov.chatgpt.com\",\
                   \"account_routing_override\":null,\"plan_type\":\"bogus\",\
                   \"enableAccountSwitching\":true}")
           with
          | Ok e ->
              e.X.enable_account_switching = Some true
              && e.X.plan_type = Some "bogus" && e.X.structure = ""
              && X.is_government_workspace e
          | Error _ -> false)
       && (match
             X.accounts_check_of_json
               (parse
                  "{\"accounts\":{\"default\":{\"account\":{\"account_id\":\"a1\"},\
                   \"can_access_with_session\":true,\"sso_connection_name\":null,\
                   \"workspace_backend_origin\":null,\
                   \"account_routing_override\":null},\
                   \"a1\":{\"account\":{\"account_id\":\"a1\",\
                   \"workspace_backend_origin\":null,\
                   \"account_routing_override\":null},\
                   \"can_access_with_session\":true,\"sso_connection_name\":null}},\
                   \"account_ordering\":[\"a1\"]}")
           with
          | Ok check ->
              check.X.inventory_complete
              && List.length check.X.accounts = 1
          | Error _ -> false)
       && (match
             X.accounts_check_of_json
               (parse
                  "{\"accounts\":{\"a1\":{\"account\":{\"account_id\":\"a1\",\
                   \"workspace_backend_origin\":null,\
                   \"account_routing_override\":null},\
                   \"can_access_with_session\":true,\"sso_connection_name\":null},\
                   \"a2\":{\"account\":{\"account_id\":\"a2\",\
                   \"workspace_backend_origin\":null,\
                   \"account_routing_override\":null},\
                   \"can_access_with_session\":true,\"sso_connection_name\":null}},\
                   \"account_ordering\":[\"a1\"]}")
           with
          | Ok check -> not check.X.inventory_complete
          | Error _ -> false)
     in
     let usage_ok =
       (match
             X.chatgpt_turn_cost_of_json
               (parse
                  "{\"turn_id\":\"t1\",\"model\":null,\
                   \"estimated_usage_usd_micros\":5,\"settled_response_ids\":null}")
           with
          | Ok cost ->
              cost.X.native_usage_usd_micros = Some 0L
              && X.visible_total_usd_micros cost = Some 5L
          | Error _ -> false)
       && (match
             X.chatgpt_turn_cost_of_json
               (parse
                  "{\"turn_id\":\"t1\",\"model\":null,\
                   \"estimated_usage_usd_micros\":5,\
                   \"native_usage_usd_micros\":null,\"settled_response_ids\":null}")
           with
          | Ok cost -> X.visible_total_usd_micros cost = None
          | Error _ -> false)
       && J.to_string
            (X.turn_costs_request_body [ ("b", [ "t2" ]); ("a", [ "t1" ]) ])
          = "{\"threads\":[{\"thread_id\":\"a\",\"turn_ids\":[\"t1\"]},\
             {\"thread_id\":\"b\",\"turn_ids\":[\"t2\"]}],\
             \"include_settled_response_ids\":true}"
       && X.task_credits_valid "1.25e3"
       && not (X.task_credits_valid "1.2.3")
       && X.task_credits_compare "10.0" "9.99" > 0
       && X.task_credits_compare "-2" "-10" > 0
       && X.task_credits_compare "0.00" "-0" = 0
       && (match
             X.thread_usage_response_of_json ~requested:[ "a"; "b" ]
               (parse
                  "{\"threads\":[{\"thread_id\":\"a\",\
                   \"estimated_usage_credits_micros\":null,\
                   \"estimated_usage_usd_micros\":null,\
                   \"native_usage_usd_micros\":null,\"groups\":null},\
                   {\"thread_id\":\"b\",\"estimated_usage_credits_micros\":7,\
                   \"estimated_usage_usd_micros\":null,\
                   \"native_usage_usd_micros\":null,\"groups\":null}]}")
           with
          | Ok [ u ] ->
              u.X.thread_usage_id = "b" && u.X.usage_groups = []
          | _ -> false)
       && X.analytics_url "https://chatgpt.com/backend-api"
            P.Codex_backend.Chatgpt_api X.Credits_report
            ~start_date:"2026-01-01" ~end_date:"2026-01-07"
          = "https://chatgpt.com/backend-api/wham/usage/credit-usage-events"
       && X.analytics_url "https://api.openai.com" P.Codex_backend.Codex_api
            (X.Enterprise_credits "model")
            ~start_date:"2026-01-01" ~end_date:"2026-01-07"
          = "https://api.openai.com/api/codex/usage/\
             daily-workspace-user-credit-usage?start_date=2026-01-01&\
             end_date=2026-01-07&breakdown=model"
       && X.api_key_turn_costs_url "https://chatgpt.com/backend-api?x=1#f"
          = Ok "https://api.chatgpt.com/v1/analytics/codex/turn-costs"
       && X.provider_scope_headers
            [ ("OpenAI-Organization", "org"); ("authorization", "x") ]
          = [ ("OpenAI-Organization", "org") ]
       && (match X.plan_limit_history_verdict (Error (404, "nope")) with
          | Ok None -> true
          | _ -> false)
     in
     types_ok && usage_ok && X.production_agrees ()
     && X.registry_count = 57);

  check "r44 chatgpt local wire"
    (let module X = P.Codex_provider_chatgpt_local_wire_semantics in
     let module J = P.Codex_json in
     let module B = P.Codex_backend in
     let chatgpt_ok =
       X.chatgpt_gate ~meth:"GET" ~uses_codex_backend:true ~account_id:None
       = Error
           "ChatGPT account ID not available, please re-run `codex login`"
       && X.chatgpt_gate ~meth:"POST" ~uses_codex_backend:true
            ~account_id:None
          = Error
              "ChatGPT account ID not available, please re-run codex login"
       && X.chatgpt_url "https://chatgpt.com/backend-api///" "///ps/apps"
          = "https://chatgpt.com/backend-api/ps/apps"
       && X.chatgpt_headers
            ~default_headers:[ ("Content-Type", "text/plain") ]
            ~auth_headers:[ ("authorization", "Bearer x") ]
            ~product_sku:"codex"
          = [
              ("Content-Type", "application/json");
              ("authorization", "Bearer x");
              ("OAI-Product-Sku", "codex");
            ]
       && X.list_cached_verdict ~apps_enabled:false ~has_auth:false
            ~has_cache:false
          = `Empty
       && X.list_cached_verdict ~apps_enabled:true ~has_auth:false
            ~has_cache:true
          = `None
     in
     let connectors_ok =
       let app id name accessible =
         {
           X.app_id = id;
           app_name = name;
           app_description = None;
           logo_url = None;
           logo_url_dark = None;
           app_distribution_channel = None;
           install_url = None;
           is_accessible = accessible;
           is_enabled = true;
           plugin_display_names = [];
         }
       in
       (match
          X.merge_connectors_with_accessible
            [ app "alpha" "alpha" false ]
            [ app "alpha" "Alpha" true; app "beta" "beta" true ]
            ~all_loaded:true
        with
       | [ merged ] ->
           merged.X.is_accessible && merged.X.app_name = "Alpha"
           && merged.X.install_url
              = Some "https://chatgpt.com/apps/alpha/alpha"
       | _ -> false)
       && (match
             X.connectors_for_plugin_apps
               [ app "alpha" "alpha" false ]
               [ "gmail"; "alpha"; "gmail" ]
           with
          | [ gmail; alpha ] ->
              gmail.X.app_id = "gmail" && alpha.X.app_id = "alpha"
          | _ -> false)
       && (match
             X.batch_app_of_json
               (match
                  J.of_string
                    "{\"id\":\"a\",\"name\":\"A\",\"description\":null,\
                     \"icon_url\":null,\"icon_url_dark\":\"dark\",\
                     \"tools\":[{\"name\":\"search\",\"title\":null,\
                     \"description\":\"Search\"}]}"
                with
               | Ok j -> j
               | Error _ -> J.null)
           with
          | Ok m ->
              m.X.icon_url_dark = Some "dark"
              && m.X.tool_summaries
                 = Some [ ("search", None, "Search", true, None, false) ]
          | Error _ -> false)
     in
     let local_ok =
       B.ollama_base_url_to_host_root "http://localhost:11434/v1/v1/"
       = "http://localhost:11434"
       && X.ollama_pull_stream_events
            [
              `Bytes "{\"status\":\"success\"}\n";
              `Bytes "{\"status\":\"later\"}\n";
            ]
          = [ B.Pull_status "success"; B.Pull_success; B.Pull_success ]
       && X.ollama_pull_stream_events
            [ `Bytes "not json\n{\"error\":\"boom\"}\n{\"status\":\"x\"}\n" ]
          = [ B.Pull_error "boom" ]
       && (match
             X.ollama_fetch_version_verdict ~status:200
               ~body:"{\"version\":\" vv0.13.3 \"}"
           with
          | Ok (Some v) -> not (X.ollama_supports_responses v)
          | _ -> false)
       && (let reporter = X.cli_reporter_new 0.0 in
           let reporter, out =
             X.cli_reporter_on_event reporter ~now:0.0
               (B.Pull_status "Pulling Manifest")
           in
           out = "" && reporter.X.last_line_len = 0)
       && X.lmstudio_fetch_verdict ~status:200 ~body:"{}"
          = Error "No 'data' array in response"
       && X.lmstudio_find_lms_decision ~in_path:false ~home:"/home/x"
            ~windows:true ~fallback_exists:true
          = Ok "/home/x/.lmstudio/bin/lms.exe"
       && B.find_lms ~home_dir:"/nonexistent-home-r44" = None
          || B.find_lms ~home_dir:"/nonexistent-home-r44" = Some "lms"
     in
     chatgpt_ok && connectors_ok && local_ok && X.production_agrees ()
     && X.registry_count = 49);


  check "r45 model provider execution"
    (let module X = P.Codex_provider_model_provider_execution_semantics in
     let module Info = P.Codex_provider_info in
     let info =
       { Info.default with name = "OpenAI"; requires_openai_auth = true }
     in
     X.provider_uses_first_party_auth_path info
     && X.api_auth_for_scope_branch info = `Scoped
     && X.api_auth_for_scope_branch { info with env_key = Some "K" }
        = `Plain_wrapped
     && X.configured_approval_review_preferred_model
          ~cached_is_api_key:true
        = "gpt-5.6-luna"
     && X.configured_approval_review_preferred_model
          ~cached_is_api_key:false
        = "codex-auto-review"
     && (match
           X.account_state_decision ~requires_openai_auth:true
             ~has_cached_auth:true ~refresh_failed:false
             ~kind:P.Codex_provider_runtime.Acct_bedrock ~email:None
             ~plan_type:None
         with
        | Error P.Codex_provider_runtime.Unsupported_bedrock_api_key_auth ->
            true
        | _ -> false)
     && (match
           X.account_state_decision ~requires_openai_auth:true
             ~has_cached_auth:true ~refresh_failed:true
             ~kind:P.Codex_provider_runtime.Acct_chatgpt_like
             ~email:(Some "a@b.c") ~plan_type:(Some "plus")
         with
        | Ok state -> state.P.Codex_provider_runtime.account = None
        | Error _ -> false)
     && X.remove_persistent_effort
          ~levels:[ "low"; "persistent"; "high" ]
          ~default_level:(Some "persistent")
        = ([ "low"; "high" ], None)
     && X.local_auth_cache_decision ~cached_config:(Some "a") ~config:"b"
        = `Evict_and_create
     && X.models_identity_digest [ "models-cache-v1"; "OpenAI" ]
        = X.models_identity_digest [ "models-cache-v1"; "OpenAI" ]
     && String.length (X.models_identity_digest [ "x" ]) = 64
     && (match
           X.combined_insert_gateway_headers
             ~headers:[ ("authorization", "Bearer <redacted>") ]
             ~openai_header:(Some "x-openai-credential")
             ~gateway_headers:[ ("x-gateway", "g") ]
         with
        | Ok headers ->
            headers
            = [ ("x-openai-credential", "Bearer <redacted>");
                ("x-gateway", "g") ]
        | Error _ -> false)
     && (match
           X.combined_insert_gateway_headers ~headers:[]
             ~openai_header:(Some "x-openai-credential")
             ~gateway_headers:[]
         with
        | Error msg ->
            msg
            = "No OpenAI credential is available for \
               gateway_oauth.openai_delivery."
        | Ok _ -> false)
     && X.production_agrees () && X.registry_count = 62);

  check "r45 backend client execution"
    (let module X = P.Codex_provider_backend_client_execution_semantics in
     let module B = P.Codex_backend in
     let client = X.client_new "https://chatgpt.com/" in
     client.X.base_url = "https://chatgpt.com/backend-api"
     && client.X.path_style = B.Chatgpt_api
     && X.accounts_check_url client
        = "https://chatgpt.com/backend-api/wham/accounts/check"
     && X.config_bundle_url
          (X.client_for_config_endpoint "https://cfg.example//")
        = "https://cfg.example//codex/config/bundle"
     && X.request_error_is_unauthorized ~is_runtime_denial:false
          (X.Request_unexpected_status
             { meth = "GET"; url = "u"; status = 401;
               content_type = ""; body = ""; identity_error_code = None })
     && not
          (X.request_error_is_unauthorized ~is_runtime_denial:true
             (X.Request_unexpected_status
                { meth = "GET"; url = "u"; status = 401;
                  content_type = ""; body = "";
                  identity_error_code = None }))
     && X.bootstrap_retry_decision ~allows_system_proxy_fallback:true
          ~outcome:`Timeout
        = `Retry_system_proxy
     && X.bootstrap_retry_decision ~allows_system_proxy_fallback:true
          ~outcome:(`Other_route_error "dns")
        = `Return
     && X.transcribe_extension "audio/mpeg" = Ok "mp3"
     && X.transcribe_extension "audio/flac"
        = Error "unsupported audio format"
     && X.voice_settings_query (Some "en")
        = [ ("voice_mode", "wingman"); ("spoken_language", "en") ]
     && (match
           X.share_feedback_url ~redirect_reject:true
             ~base_url:"https://chatgpt.com/backend-api/codex"
         with
        | Ok url -> url = "https://chatgpt.com/backend-api/wham/feedback/share"
        | Error _ -> false)
     && (match
           X.snapshots_from_payload ~plan_type:"education" ~primary:None
             ~secondary:None ~credits:None ~individual_limit:None
             ~spend_control_reached:(Some true)
             ~reached_kind:(Some "unknown")
             ~additional:[ ("other", "Other", None, None) ]
         with
        | [ head; extra ] ->
            head.X.limit_id = Some "codex"
            && head.X.plan_type = Some "edu"
            && head.X.rate_limit_reached_type = None
            && extra.X.limit_name = Some "Other"
            && extra.X.spend_control_reached = None
        | _ -> false)
     && X.production_agrees () && X.registry_count = 61);

  check "r46 login auth commit change execution"
    (let module X =
       P.Codex_provider_login_auth_commit_change_execution_semantics
     in
     let module U = P.Codex_encoding_utilities in
     let jwt payload =
       U.base64url_encode "{\"alg\":\"none\"}"
       ^ "." ^ U.base64url_encode payload ^ ".sig"
     in
     let with_null =
       jwt
         "{\"iss\":\"i\",\"session_id\":\"s\",\"https://api.openai.com/auth\":{\"user_id\":null}}"
     in
     let without =
       jwt "{\"iss\":\"i\",\"session_id\":\"s\"}"
     in
     X.sidecar_of_auth_file "/h/auth.json" = "/h/auth.json.lock"
     && X.commit_save_decision ~is_chatgpt:true ~enabled:true
          ~document:(Ok (Some 1))
        = X.Save_install_linked
     && X.commit_save_decision ~is_chatgpt:false ~enabled:true
          ~document:(Ok (Some 1))
        = X.Save_plain
     && X.rotate_decision ~has_active:true ~active_matches:false
          ~inactive_matches:true
        = X.Rotate_inactive
     && X.safe_to_auto_logout ~first:(Ok None)
          ~second:(Ok (Some 0))
        = Ok false
     && X.parse_oauth_source with_null = X.parse_oauth_source without
     && X.has_session_claim without
     && X.edit_stage ~edit_ran:false ~document_present:None
        = "document_load"
     && X.delete_telemetry_store ~mode:X.Keyring ~kind:X.Direct
        = X.Store_multiple
     && X.production_agrees () && X.registry_count = 91);

  check "r46 websocket client auth keyring execution"
    (let module X =
       P.Codex_provider_websocket_client_auth_keyring_execution_semantics
     in
     X.is_loopback_destination (Some "[::1]")
     && X.is_loopback_destination (Some "127.1.2.3")
     && not (X.is_loopback_destination (Some "127.0x1.0.1"))
     && not (X.is_loopback_destination (Some "127.01.0.1"))
     && (match
           X.bearer_token [ ("authorization", "Bearer caf\xc3\xa9") ]
         with
         | Error _ -> true
         | Ok _ -> false)
     && X.classify_macos_code (-25292)
        = P.Codex_keyring.Kind_permission_denied
     && X.classify_windows_code 5
        = P.Codex_keyring.Kind_permission_denied
     && X.secret_service_items_verdict 2 = `Ambiguous
     && X.production_agrees () && X.registry_count = 31);


  check "r47 connectors directory execution"
    (let module X =
       P.Codex_provider_connectors_directory_execution_semantics
     in
     let module C = P.Codex_connectors in
     X.connector_name_slug "A\xc3\xa9 B" = "a--b"
     && X.connector_install_url
          ~getenv:(fun _ ->
            Some "https://x.example/backend-api/backend-api/")
          "Google Calendar" "cal"
        = "https://x.example/apps/google-calendar/cal"
     && not (X.plugin_connector_to_app_info "p").C.is_accessible
     && (match
           X.parse_plugin_app_config
             "{\"apps\":{\"a\":{\"id\":\"1\",\"category\":3}}}"
         with
         | Error _ -> true
         | Ok _ -> false)
     && X.production_agrees () && X.registry_count = 60);

  check "r47 analytics auxiliary event execution"
    (let module X =
       P.Codex_provider_analytics_auxiliary_event_execution_semantics
     in
     let module J = P.Codex_json in
     J.get "critical_path_incomplete_reasons"
       (X.critical_path_params_json X.Disabled)
     = None
     && J.get "critical_path_duration_ms"
          (X.critical_path_params_json X.Disabled)
        = Some J.null
     && X.accepted_line_counts_from_unified_diff
          "@@ -1 +1 @@\n--- old\n+++ new\n"
        = (1, 1)
     && X.production_agrees () && X.registry_count = 48);

  check "r48 message board execution"
    (let module X =
       P.Codex_provider_message_board_execution_semantics
     in
     let module B = P.Codex_message_board in
     B.mb_case_fold "Stra\xc3\x9fe" = "strasse"
     && B.mb_cursor_decode (Some "AAAAA=") = Error "invalid cursor"
     && B.mb_page_limit (Some 0) = 1
     && X.recipients ~behavior:B.Mb_discussion ~caller:"a"
          ~explicit:[ "b"; "a" ] ~subscribers:[ "c"; "b" ]
        = [ "b"; "c" ]
     && X.production_agrees () && X.registry_count = 66);

  check "r48 skills selection execution"
    (let module X =
       P.Codex_provider_skills_selection_execution_semantics
     in
     let module C = P.Codex_skills_catalog in
     C.parse_frontmatter ~folder:"demo"
       "---\nname: my  skill\ndescription: does  things\n---\n"
     = Some ("my skill", "does things")
     && C.implicit_invocation_allowed_of_yaml
          "allow_implicit_invocation: false\n"
     && not
          (C.implicit_invocation_allowed_of_yaml
             "policy:\n  allow_implicit_invocation: false\n")
     && X.script_run_token [ "python3"; "-u"; "run.py" ]
        = Some "run.py"
     && X.production_agrees () && X.registry_count = 56);

  check "r49 plugin load execution"
    (let module X = P.Codex_provider_plugin_load_execution_semantics in
     let module D =
       P.Codex_provider_plugin_remote_detail_mutation_execution_semantics
     in
     D.prompt_safe_plugin_description
       (Some "a\xc2\xa0b\xe3\x80\x80c\x0bd")
     = Some "a b c d"
     && X.prompt_safe_plugin_description (Some "\xe2\x80\xa8 x \xe2\x80\xa9")
        = Some "x"
     && X.bundled_hook_app_connector_id
          ~plugin_id:"codex-dream-memory@openai-bundled"
          ~event:"SessionStart" ~matcher:(Some "^(startup|compact)$")
          (X.Mcp_tool
             { server = "codex_apps";
               tool = "codex_dream_memory.get_mec"; input_empty = true })
        = Some "connector_openai_codex_dream_memory"
     && X.plugin_priority_for_local_id "demo@openai-bundled" = "Bundled"
     && X.plugin_priority_for_local_id "demo@other@openai-bundled"
        = "Bundled"
     && X.production_agrees () && X.registry_count = 72);

  check "r49 plugin host execution"
    (let module X = P.Codex_provider_plugin_host_execution_semantics in
     X.frame_decode (X.frame_encode X.ready) = X.Frame (X.ready, "")
     && X.handshake ~canceled:false (Some X.ready) = X.Ready_ok
     && X.handshake ~canceled:true (Some X.ready)
        = X.Handshake_failed "plugin startup canceled"
     && X.error_code_wire X.Execution_timed_out = "execution_timed_out"
     && X.production_agrees () && X.registry_count = 67);

  check "r50 statsig evaluations execution"
    (let module X =
       P.Codex_provider_statsig_evaluations_execution_semantics
     in
     let module W = P.Codex_statsig_wire_payloads in
     W.worker_publish_on_bootstrap_failure "waiting_auth"
     = Some (W.Read_failed "waiting_auth")
     && not (W.worker_records_update_metric (Some "waiting_auth"))
     && W.classify_failure (W.Failure_sdk_http 1000) = ("http", None)
     && W.adapter_request_headers
          [ ("x-a", "1"); ("Accept-Encoding", "gzip"); ("x-b", "2") ]
        = [ ("x-a", "1"); ("accept-encoding", "identity");
            ("x-b", "2") ]
     && W.bootstrap_payload_parse
          "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":3}}}"
        = None
     && (X.worker_round
           { X.published = Error "bootstrap_in_progress";
             update = Error "waiting_auth"; status = None })
          .X.publish
        = Error "waiting_auth"
     && X.production_agrees () && X.registry_count = 86);

  check "r50 tcp tunnel execution"
    (let module X = P.Codex_provider_tcp_tunnel_execution_semantics in
     let module T = P.Codex_cloud_wire_tcp_tunnel in
     T.tunnel_ws_relay_step T.tunnel_ws_relay_init T.Tunnel_ws_pong
     = Ok (T.tunnel_ws_relay_init, [ "serviced_no_reply" ])
     && T.tunnel_h2_capacity_split ~data_len:10
          ~capacities:[ 0; 4; 0; 10 ]
        = [ 4; 6 ]
     && X.ws_relay_download
          [ X.Binary "ab"; X.Ping; X.Binary "";
            X.Close (Some 1000) ]
        = Ok [ "ab" ]
     && X.parse_authority "EXAMPLE.com:22"
        = Some ("example.com", Some 22)
     && X.production_agrees () && X.registry_count = 106);


  check "r51 realtime webrtc execution"
    (let module X =
       P.Codex_provider_realtime_webrtc_execution_semantics
     in
     let module W = P.Codex_webrtc_signaling in
     W.message_of_json
       (match
          P.Codex_json.of_string
            "{\"type\":\"audioState\",\"state\":{\"microphonePeak\":70000,\"speakerPeak\":0}}"
        with Ok j -> j | Error _ -> P.Codex_json.null)
     = None
     && W.child_environment [ ("HOME", "/a"); ("HOME", "/b") ]
        = [ ("HOME", "/b") ] @ W.runtime_environment
     && W.voice_lock_paths "/tmp/.voice"
        = ("/tmp/.voice.call", "/tmp/.voice.request")
     && X.production_agrees () && X.registry_count = 105);

  check "r51 agent message board client execution"
    (let module X =
       P.Codex_provider_agent_message_board_client_execution_semantics
     in
     let module B = P.Codex_agent_registration_verification in
     (match
        B.board_decode_error_verdict ~status:403
          ~body:"{\"code\":\"permission_denied\",\"message\":\"no\"}"
      with B.Board_transport _ -> true | _ -> false)
     && X.endpoint_board_path ~parse_ok:true ~scheme:"https"
          ~has_host:true ~has_query:false ~has_fragment:false
          ~path:"/prefix/" ~board:"board-1"
        = Ok "/prefix/v1/boards/board-1"
     && X.production_agrees () && X.registry_count = 82);

  check "r52 message board mcp execution"
    (let module X =
       P.Codex_provider_message_board_mcp_execution_semantics
     in
     let module M = P.Codex_message_board_mcp_remote in
     (match
        M.mbmcp_parse_caller
          (P.Codex_json.obj
             [ ("threadId", P.Codex_json.str "th");
               ("sessionId", P.Codex_json.str "se") ])
      with
      | Error e -> e.M.mbmcp_message = M.mbmcp_caller_metadata_message
      | Ok _ -> false)
     && M.mbmcp_serve_admission "a\nb"
        = Error "failed to parse header value"
     && M.mbmcp_app_server_url_ok "ws://127.1/rpc"
     && M.mbmcp_app_server_url_ok "ws://[0:0:0:0:0:0:0:01]/rpc"
     && not (M.mbmcp_app_server_url_ok "ws://[::ffff:127.0.0.1]/rpc")
     && X.production_agrees () && X.registry_count = 74);

  check "r52 board host trace websocket execution"
    (let module X =
       P.Codex_provider_board_host_trace_websocket_execution_semantics
     in
     let module B = P.Codex_message_board in
     let module W = P.Codex_cloud_wire_tcp_tunnel in
     (match B.mb_connected_resolve_id "/root/not-a-uuid" with
      | Error "invalid connected board agent path" -> true
      | _ -> false)
     && (match
           W.trace_ws_parse_listen_url
             "ws://127.0.0.1:99999999999999999999"
         with
         | Error _ -> true
         | Ok _ -> false)
     && (match W.trace_ws_parse_listen_url "ws://[zzz:zzz]:4318" with
         | Error _ -> true
         | Ok _ -> false)
     && W.trace_ws_parse_listen_url "ws://[::ffff:127.0.0.1]:4318"
        = Ok ("::ffff:127.0.0.1", 4318)
     && X.production_agrees () && X.registry_count = 58);

  check "r53 message history execution"
    (let module X =
       P.Codex_provider_message_history_execution_semantics
     in
     let module S = P.Codex_message_history_store in
     S.history_entry_of_string
       "{\"session_id\":\"s\",\"ts\":18446744073709551615,\"text\":\"x\"}"
     = Some { S.session_id = "s"; ts = -1L; text = "x" }
     && S.history_settings_of_json
          (P.Codex_json.obj [ ("bogus", P.Codex_json.int 1) ])
        = Some S.history_settings_default
     && S.lookup_in_contents
          ("\xff\n{\"session_id\":\"b\",\"ts\":2,\"text\":\"two\"}\n")
          1
        = None
     && S.enforce_history_limit_contents "\xff\xfe\n0123456789\n"
          (Some 5)
        = Error "stream did not contain valid UTF-8"
     && X.production_agrees () && X.registry_count = 74);

  check "r53 graph attachment headers execution"
    (let module X =
       P.Codex_provider_graph_attachment_headers_execution_semantics
     in
     let module A = P.Codex_attachment_diagnostics_timing in
     let module O = P.Codex_analytics_statsig_otel in
     A.attachment_metadata_of_json
       (P.Codex_json.obj
          [ ("file_name", P.Codex_json.str "a");
            ("file_name", P.Codex_json.str "b") ])
     = None
     && A.upload_result_of_json
          (P.Codex_json.obj
             [ ( "Inline",
                 P.Codex_json.obj
                   [ ( "bytes",
                       P.Codex_json.arr [ P.Codex_json.int 256 ] ) ] )
             ])
        = None
     && O.headers_helper_run_decision ~spawn_error:None
          ~output_bytes:(64 * 1024 + 1) ~exit_success:false
          ~exit_status:"exit status: 1" ~elapsed_ms:20_000
        = O.Headers_helper_error
            "headers helper output exceeds 64 KiB"
     && O.headers_helper_parse
          "\xc2\xa0{\"Authorization\":\"secret\"}\xe3\x80\x80"
        = O.Headers_helper_ok [ ("Authorization", "secret") ]
     && X.production_agrees () && X.registry_count = 69);

  check "r54 connector runtime policy execution"
    (let module X =
       P.Codex_provider_connector_runtime_policy_execution_semantics
     in
     let module R = P.Codex_connector_runtime in
     R.app_tool_approval_restrict_to R.Approval_auto R.Approval_writes
     = R.Approval_prompt
     && R.tools_disk_cache_of_json ~modified_at:0.0
          (P.Codex_json.obj
             [ ("schema_version", P.Codex_json.int 5);
               ("tools", P.Codex_json.arr []);
               ("tool_list_meta", P.Codex_json.null) ])
        <> None
     && R.write_codex_apps_cache_file "x.json" "runtime" "{}"
        = Error
            "failed to create temporary Codex Apps runtime cache in ``"
     && X.production_agrees () && X.registry_count = 75);

  check "r54 otel session telemetry execution"
    (let module X =
       P.Codex_provider_otel_session_telemetry_execution_semantics
     in
     let module A = P.Codex_analytics_events_traces in
     A.bounded_product_sku (Some "partner") = Some "other"
     && A.turn_cost_microusd "1.2345678" = Some 1234568L
     && A.websocket_connect_success None false
     && X.production_agrees () && X.registry_count = 61);

  check "r55 install home build execution"
    (let module X =
       P.Codex_provider_install_home_build_execution_semantics
     in
     let module L = P.Codex_local_providers_websocket in
     let module V = P.Codex_voice_host_install_context in
     (match L.semver_parse "1.0.0-rc.1+build.01" with
      | Some version -> L.semver_to_string version = "1.0.0-rc.1+build.01"
      | None -> false)
     && L.semver_parse "1.0.0-01" = None
     && V.ic_parent "/" = None
     && V.ic_starts_with ~prefix:"/" "/usr/local/bin/codex"
     && X.model_environment_parse "ENV007" = Ok 7L
     && X.production_agrees () && X.registry_count = 69);

  check "r55 direct timing debug execution"
    (let module X =
       P.Codex_provider_direct_timing_debug_execution_semantics
     in
     let module A = P.Codex_attachment_diagnostics_timing in
     A.path_join (A.path_work [] 0 5 A.Work_tools) 5 9
       (A.path_work [] 0 7 A.Work_sampling)
     = [ { A.seg_start = 0; seg_end = 7; seg_kind = A.Work_sampling;
           seg_reviews = [] };
         { A.seg_start = 7; seg_end = 9; seg_kind = A.Work_tools;
           seg_reviews = [] } ]
     && X.telemetry_api_message X.Api_websocket_message_too_large
        = "websocket request exceeds the peer's message size limit"
     && X.production_agrees () && X.registry_count = 56);

  check "r56 user verification execution"
    (let module X =
       P.Codex_provider_user_verification_execution_semantics
     in
     let module V = P.Codex_agent_registration_verification in
     (match
        ( X.key_info_from_sec1 X.generator_uncompressed,
          X.key_info_from_sec1 X.generator_compressed )
      with
      | Ok uncompressed, Ok compressed -> uncompressed = compressed
      | _ -> false)
     && V.uv_enrollment_diagnostic_domain "CryptoTokenKit"
        = "CryptoTokenKit"
     && (let guard = V.uv_guard_create () in
         V.uv_guard_cancel (V.uv_guard_clone guard);
         not (V.uv_guard_is_active guard))
     && X.production_agrees () && X.registry_count = 80);

  check "r56 diagnostics async context execution"
    (let module X =
       P.Codex_provider_diagnostics_async_context_execution_semantics
     in
     let module A = P.Codex_attachment_diagnostics_timing in
     let module C = P.Codex_call_identity_cancellation_backoff in
     A.diagnostics_parse_statm "100 18446744073709551615 3" = Some (-1L)
     && A.diagnostics_parse_statm "100 0x19 3" = None
     && C.backoff_base_ms 2_147_483_649 = 0
     && C.backoff_base_ms_u64 100 = -1L
     && X.window_id_parse "00000000-0000-4000-8000-00000000000a" = None
     && X.production_agrees () && X.registry_count = 60);

  check "r57 ollama execution"
    (let module X = P.Codex_provider_ollama_execution_semantics in
     let module L = P.Codex_local_providers_websocket in
     L.json_as_u64 (J.Num "18446744073709551615") = Some (-1L)
     && L.json_as_u64 (J.Num "-0") = Some 0L
     && P.Codex_backend.json_u64 (Some (J.Num "9223372036854775808"))
        = Some Int64.min_int
     && X.production_agrees () && X.registry_count = 64);

  check "r57 lmstudio execution"
    (let module X = P.Codex_provider_lmstudio_execution_semantics in
     P.Codex_backend.http_status_display 418 = "418 I'm a teapot"
     && P.Codex_backend.http_status_display 599
        = "599 <unknown status code>"
     && P.Codex_encoding_utilities.http_status_display 599
        = "599 <unknown status code>"
     && X.production_agrees () && X.registry_count = 43);

  check "r58 string utilities execution"
    (let module X =
       P.Codex_provider_string_utilities_execution_semantics
     in
     let module S = P.Codex_string_truncation in
     S.serialized_json_bytes (J.Num "1e2") = 5
     && S.to_ascii_json_string (J.Num "1.50") = "1.5"
     && S.to_json_string_bounded (J.Num "-0") 1 = Ok "0"
     && X.production_agrees () && X.registry_count = 55);

  check "r58 json cache utilities execution"
    (let module X =
       P.Codex_provider_json_cache_utilities_execution_semantics
     in
     let module C = P.Codex_json_cache_utilities in
     C.cached_str_debug (C.cached_str_of_string "a\xc2\x85b")
     = "\"a\\u{85}b\""
     && X.production_agrees () && X.registry_count = 56);

  check "r59 stream parser execution"
    (let module X =
       P.Codex_provider_stream_parser_execution_semantics
     in
     X.production_agrees () && X.registry_count = 58);

  check "r59 output truncation execution"
    (let module X =
       P.Codex_provider_output_truncation_execution_semantics
     in
     let module B = P.Codex_output_truncation_budget in
     B.approx_tokens_from_byte_count_i64 Int64.max_int
     = 2305843009213693952L
     && X.production_agrees () && X.registry_count = 56);

  check "r60 http2 codec execution"
    (let module X =
       P.Codex_provider_http2_codec_execution_semantics
     in
     let module H = P.Codex_http2_codec in
     H.h2_headers_block_fragment
       {
         H.frame_type = H.H2_push_promise;
         H.frame_flags = H.h2_flag_end_headers;
         H.frame_stream_id = 1;
         H.frame_payload = "\x00\x00\x00\x02\x82\x86";
       }
     = Ok "\x82\x86"
     && X.production_agrees () && X.registry_count = 62);

  check "r60 compress encoding execution"
    (let module X =
       P.Codex_provider_compress_encoding_execution_semantics
     in
     let module U = P.Codex_encoding_utilities in
     U.epoch_of_rfc3339 "1970-01-01T00:00:00.500Z" = Some 0.5
     && X.production_agrees () && X.registry_count = 51);

  check "r61 json execution"
    (let module X = P.Codex_provider_json_execution_semantics in
     let module J = P.Codex_json in
     J.of_string "01" |> Result.is_error
     && J.of_string "1." |> Result.is_error
     && X.production_agrees () && X.registry_count = 51);

  check "r61 sse execution"
    (let module X = P.Codex_provider_sse_execution_semantics in
     let module S = P.Codex_sse in
     S.feed_counted (S.create_decoder ()) ": keepalive\n\n" = ([], 0)
     && X.production_agrees () && X.registry_count = 35);

  check "r62 string truncation execution"
    (let module X =
       P.Codex_provider_string_truncation_execution_semantics
     in
     let module T = P.Codex_string_truncation in
     let module J = P.Codex_json in
     T.to_json_string_bounded
       (J.obj [ ("b", J.int 1); ("a", J.int 2); ("b", J.int 3) ]) 64
     = Ok "{\"b\":1,\"a\":2,\"b\":3}"
     && T.approx_bytes_for_tokens (-3) = 0
     && X.production_agrees () && X.registry_count = 67);

  check "r62 unicode case folding execution"
    (let module X =
       P.Codex_provider_unicode_case_folding_execution_semantics
     in
     let module F = P.Codex_unicode_case_folding in
     F.fold_codepoint 0xab70 = [ 0xab70 ]
     && F.text_of_codepoints [ 0xd800 ] = "\xef\xbf\xbd"
     && X.production_agrees () && X.registry_count = 56);

  check "r63 constant time execution"
    (let module X =
       P.Codex_provider_constant_time_execution_semantics
     in
     let module T = P.Codex_constant_time in
     T.is_zero_bit 0x8000_0000 = 0
     && T.eq_bit 0x8000_0000 0 = 0
     && X.production_agrees () && X.registry_count = 58);

  check "r63 crypto25519 execution"
    (let module X =
       P.Codex_provider_crypto25519_execution_semantics
     in
     let module A = P.Codex_age in
     A.poly1305_mac
       ~key:
         (X.hex
            "85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b")
       "Cryptographic Forum Research Group"
     = X.hex "a8061dc1305136c6c22b8baf0c0127a9"
     && X.production_agrees () && X.registry_count = 73);

  check "r64 otlp wire strictness execution"
    (let module X =
       P.Codex_provider_otlp_wire_strictness_execution_semantics
     in
     let module O = P.Codex_otlp_wire_codec in
     O.decode_fields "\x12\x83\x80\x80\x80\x80\x80\x80\x80\x80\x01abc"
     = Error O.Decode_length_overflow
     && X.production_agrees () && X.registry_count = 32);

  check "r64 websocket frame strictness execution"
    (let module X =
       P.Codex_provider_websocket_frame_strictness_execution_semantics
     in
     let module F = P.Codex_engine_capability_frames in
     F.validate_accept_head ~client_key:"dGhlIHNhbXBsZSBub25jZQ=="
       ~status:(Some 101)
       ~headers:
         [ ("sec-websocket-accept", "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=") ]
     <> F.Head_accepted
     && X.production_agrees () && X.registry_count = 32);

  check "r65 encoding strictness execution"
    (let module X =
       P.Codex_provider_encoding_strictness_execution_semantics
     in
     let module U = P.Codex_encoding_utilities in
     U.base64url_decode "Zg==" |> Result.is_error
     && U.percent_decode "%1_" = "%1_"
     && U.sanitize_url_for_logging "https://127.1/"
        = "https://127.0.0.1/"
     && X.production_agrees () && X.registry_count = 131);

  check "r66 retry rate-limit strictness execution"
    (let module X =
       P.Codex_provider_retry_rate_limit_strictness_execution_semantics
     in
     let module R = P.Codex_retry in
     R.parse_http_date "Mon, 06 Nov 1994 08:49:37 GMT" = None
     && R.parse_retry_after_header ~now_epoch_ms:1704067200000L
          "9223372036854775"
        = None
     && R.parse_header_i64 [ ("x-test", "0x10") ] "x-test" = None
     && X.production_agrees () && X.registry_count = 179);

  check "r67 age kdf execution"
    (let module X = P.Codex_provider_age_kdf_execution_semantics in
     let module A = P.Codex_age in
     Result.is_error (A.b64_decode_nopad "Zh")
     && A.decrypt_with_passphrase ~passphrase:"pw"
          ("age-encryption.org/v1\n-> scrypt AAAAAAAAAAAAAAAAAAAAAA 0x4\n"
          ^ String.make 43 'A' ^ "\n--- " ^ String.make 43 'A' ^ "\n")
        = Error A.Invalid_header
     && X.production_agrees () && X.registry_count = 139);

  check "r68 model catalog strictness execution"
    (let module X =
       P.Codex_provider_model_catalog_strictness_execution_semantics
     in
     let module M = P.Codex_models in
     let module J = P.Codex_json in
     Result.is_error
       (M.models_response_of_json
          (J.obj
             [
               ( "models",
                 J.arr
                   [
                     J.obj
                       [
                         ("slug", J.str "probe");
                         ("display_name", J.str "Probe");
                       ];
                   ] );
             ]))
     && X.production_agrees () && X.registry_count = 140);

  check "r69 connector directory strictness execution"
    (let module X =
       P.Codex_provider_connector_directory_strictness_execution_semantics
     in
     let module C = P.Codex_connectors in
     let module J = P.Codex_json in
     C.app_info_of_json
       (J.obj
          [ ("id", J.str "alpha"); ("name", J.str "Alpha");
            ("logo_url", J.str "logo.png") ])
     |> Option.map (fun app -> app.C.logo_url)
     = Some None
     && C.directory_page_apps
          (J.obj
             [ ( "apps",
                 J.arr
                   [ J.obj
                       [ ("id", J.str "beta");
                         ("visibility", J.str "HIDDEN") ] ] ) ])
        = None
     && X.production_agrees () && X.registry_count = 137);

  check "r70 auth document strictness execution"
    (let module X =
       P.Codex_provider_auth_document_strictness_execution_semantics
     in
     let module A = P.Codex_auth in
     let module J = P.Codex_json in
     Result.is_error (A.auth_dot_json_of_json (J.obj []))
     && Result.is_error
          (A.auth_dot_json_of_json
             (J.obj
                [ ("OPENAI_API_KEY", J.null);
                  ("auth_mode", J.str "oauth") ]))
     && X.production_agrees () && X.registry_count = 141);

  check "r71 plugin directory strictness execution"
    (let module X =
       P.Codex_provider_plugin_directory_strictness_execution_semantics
     in
     let module F = P.Codex_plugin_fetch in
     let module J = P.Codex_json in
     F.directory_item_of_json
       (J.obj
          [ ("id", J.str "p1"); ("name", J.str "alpha");
            ("scope", J.str "GLOBAL");
            ("installation_policy", J.str "SOMETIMES");
            ("installation_policy_source", J.null);
            ("authentication_policy", J.str "ON_INSTALL");
            ("release", J.obj []) ])
     = None
     && X.production_agrees () && X.registry_count = 140);

  check "r72 backend openapi strictness execution"
    (let module X =
       P.Codex_provider_backend_openapi_strictness_execution_semantics
     in
     let module B = P.Codex_backend_openapi_models in
     let module J = P.Codex_json in
     B.openapi_rate_limit_payload_arms
       (J.obj
          [ ("plan_type", J.str "plus"); ("credits", J.int 1) ])
     = None
     && X.production_agrees () && X.registry_count = 138);

  check "r73 backend types strictness execution"
    (let module X =
       P.Codex_provider_backend_types_strictness_execution_semantics
     in
     let module B = P.Codex_provider_backend_types_usage_wire_semantics in
     let module J = P.Codex_json in
     Result.is_error
       (B.rate_limit_status_with_reset_credits_of_json
          (J.obj
             [ ("plan_type", J.str "plus"); ("credits", J.int 1) ]))
     && Result.is_ok
          (B.account_entry_of_json (J.obj [ ("id", J.str "a1") ]))
     && X.production_agrees () && X.registry_count = 148);

  check "r74 api files media strictness execution"
    (let module X =
       P.Codex_provider_api_files_media_strictness_execution_semantics
     in
     let module B = P.Codex_provider_api_files_media_execution_semantics in
     let module J = P.Codex_json in
     Result.is_ok
       (B.search_response_of_json (J.obj [ ("output", J.str "only") ]))
     && Result.is_error
          (B.gif_options_of_json
             (J.obj [ ("frame_count", J.Num "4294967296") ]))
     && X.production_agrees () && X.registry_count = 146);

  check "r75 api usage common strictness execution"
    (let module X =
       P.Codex_provider_api_usage_common_strictness_execution_semantics
     in
     let module AE = P.Codex_api_endpoints in
     AE.parse_usd_nanos "12.5" = None
     && AE.parse_usd_nanos "12.50" = Some 12_500_000_000L
     && X.production_agrees () && X.registry_count = 168);

  check "r76 sse responses strictness execution"
    (let module X =
       P.Codex_provider_sse_responses_strictness_execution_semantics
     in
     let module S = P.Codex_sse in
     let module J = P.Codex_json in
     S.stream_event_of_json
       (J.obj
          [ ("type", J.str "x"); ("delta", J.str "a");
            ("delta", J.str "b") ])
     = None
     && S.usage_of_json
          (J.obj
             [ ("input_tokens", J.Num "1"); ("output_tokens", J.Num "1");
               ("total_tokens", J.Num "2");
               ("input_tokens_details", J.obj []) ])
        = None
     && X.production_agrees () && X.registry_count = 193);

  check "r77 realtime protocol strictness execution"
    (let module X =
       P.Codex_provider_realtime_protocol_strictness_execution_semantics
     in
     let module R = P.Codex_realtime in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     R.parse_event_v1
       "{\"type\":\"conversation.output_audio.delta\",\"delta\":\"AA==\",\"sample_rate\":-1,\"channels\":1}"
     = None
     && R.parse_event_v1
          "{\"type\":\"error\",\"error\":{\"z\":1,\"a\":2}}"
        = Some (R.Error_event "{\"a\":2,\"z\":1}")
     && X.production_agrees () && X.registry_count = 160);

  check "r78 responses websocket strictness execution"
    (let module X =
       P.Codex_provider_responses_websocket_strictness_execution_semantics
     in
     let module W = P.Codex_responses_websocket in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     W.map_wrapped_websocket_error_event ~now_epoch_ms:0L
       "{\"type\":\"error\",\"status\":429,\"status_code\":503}"
     = None
     && W.parse_interrupt_acknowledgement "{\"response_id\":\"r1\"}"
        = Some "r1"
     && X.production_agrees () && X.registry_count = 150);

  check "r79 login token wire strictness execution"
    (let module X =
       P.Codex_provider_login_token_wire_strictness_execution_semantics
     in
     let module L = P.Codex_login_flow in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     L.parse_refresh_response "{\"access_token\":true}" = Error L.Invalid_response
     && L.parse_exchanged_tokens
          "{\"id_token\":\"i\",\"id_token\":\"j\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
        = Error L.Invalid_response
     && X.production_agrees () && X.registry_count = 159);

  check "r80 jwt claims wire strictness execution"
    (let module X =
       P.Codex_provider_jwt_claims_wire_strictness_execution_semantics
     in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 150);

  check "r81 guardian assessment wire strictness execution"
    (let module X =
       P.Codex_provider_guardian_assessment_wire_strictness_execution_semantics
     in
     let module G = P.Codex_guardian_call in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     (match
        G.parse_guardian_assessment
          "{\"outcome\":\"deny\",\"outcome\":\"allow\"}" None
      with
      | Error _ -> true
      | Ok _ -> false)
     && X.production_agrees () && X.registry_count = 155);

  check "r82 remote control wire strictness execution"
    (let module X =
       P.Codex_provider_remote_control_wire_strictness_execution_semantics
     in
     let module R = P.Codex_remote_control in
     let module J = P.Codex_json in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     (match
        J.of_string
          "{\"type\":\"ping\",\"client_id\":\"a\",\"client_id\":\"b\"}"
      with
      | Ok json -> R.client_envelope_of_json json = None
      | Error _ -> false)
     && X.production_agrees () && X.registry_count = 160);

  check "r83 workload identity wire strictness execution"
    (let module X =
       P.Codex_provider_workload_identity_wire_strictness_execution_semantics
     in
     let module W = P.Codex_workload_identity in
     let module J = P.Codex_json in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     (match
        J.of_string
          "{\"access_token\":\"tok\",\"access_token\":\"other\",\
           \"expires_in\":600,\"issued_token_type\":\
           \"urn:ietf:params:oauth:token-type:access_token\",\
           \"token_type\":\"bearer\",\"chatgpt_account_id\":\"acct\",\
           \"chatgpt_account_user_id\":\"au\",\"scope\":\"openid\",\
           \"user_id\":\"u1\"}"
      with
      | Ok json -> (
          match W.token_of_response json with Error _ -> true | Ok _ -> false)
      | Error _ -> false)
     && X.production_agrees () && X.registry_count = 186);

  check "r84 responses proxy token wire strictness execution"
    (let module X =
       P.Codex_provider_responses_proxy_token_wire_strictness_execution_semantics
     in
     let module RP = P.Codex_responses_proxy in
     let module T = P.Codex_transport in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     (match
        RP.github_subject_token
          ~send:(fun _ ->
            Ok
              { T.status = 200; headers = [];
                body = "{\"value\":\"a\",\"value\":\"b\"}" })
          { RP.request_url = "https://token.actions.example/oidc";
            request_auth = "Bearer request-token" }
      with
      | Error _ -> true
      | Ok _ -> false)
     && X.production_agrees () && X.registry_count = 145);

  check "r85 secrets file wire strictness execution"
    (let module X =
       P.Codex_provider_secrets_file_wire_strictness_execution_semantics
     in
     let module SL = P.Codex_secrets_local in
     let module J = P.Codex_json in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     (match
        J.of_string "{\"version\":1,\"version\":2,\"secrets\":{}}"
      with
      | Ok json -> SL.secrets_file_of_json json = None
      | Error _ -> false)
     && X.production_agrees () && X.registry_count = 124);

  check "r86 statsig wire strictness execution"
    (let module X =
       P.Codex_provider_statsig_wire_strictness_execution_semantics
     in
     let module W = P.Codex_statsig_wire_payloads in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     W.bootstrap_unwrap
       "{\"statsigPayload\":\"a\",\"statsigPayload\":\"b\"}"
     = None
     && W.evaluations_parse
          "{\"feature_gates\":{\"probe\":{\"value\":\"true\" }}}"
        = None
     && X.production_agrees () && X.registry_count = 144);

  P.Codex_provider_utest_api_bridge.run check;

  check "unit surface expansion registry"
    (let module X = P.Codex_provider_unit_surface_expansion in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 78);

  check "unit surface round two registry"
    (let module X = P.Codex_provider_unit_surface_round_two in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 35);

  check "unit surface round three registry"
    (let module X = P.Codex_provider_unit_surface_round_three in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 47);

  check "unit surface round four registry"
    (let module X = P.Codex_provider_unit_surface_round_four in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 40);

  check "unit surface round five registry"
    (let module X = P.Codex_provider_login_auth_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 40);

  check "unit surface round six registry"
    (let module X = P.Codex_provider_http_proxy_cookie_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 39);

  check "unit surface round seven registry"
    (let module X = P.Codex_provider_models_manager_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 50);

  check "unit surface round eight registry"
    (let module X = P.Codex_provider_model_provider_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 36);

  check "unit surface round nine registry"
    (let module X = P.Codex_provider_backend_client_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 38);

  check "unit surface round ten registry"
    (let module X = P.Codex_provider_backend_request_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 26);

  check "unit surface round eleven registry"
    (let module X = P.Codex_provider_responses_proxy_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 24);

  check "unit surface round twelve registry"
    (let module X = P.Codex_provider_models_endpoint_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 13);

  check "unit surface round thirteen registry"
    (let module X = P.Codex_provider_workload_identity_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 23);

  check "unit surface round fourteen registry"
    (let module X = P.Codex_provider_agent_secrets_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 19);

  check "unit surface round fifteen storage registry"
    (let module X = P.Codex_provider_storage_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       X.probes;
     X.production_agrees () && X.registry_count = 30);

  check "unit surface round fifteen websocket registry"
    (let module X = P.Codex_provider_websocket_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 16);

  check "unit surface round sixteen oauth session registry"
    (let module X = P.Codex_provider_oauth_session_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 34);

  check "unit surface round sixteen oauth device registry"
    (let module X = P.Codex_provider_oauth_device_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 18);

  check "unit surface round seventeen http transport registry"
    (let module X = P.Codex_provider_http_transport_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 24);

  check "unit surface round seventeen http policy registry"
    (let module X = P.Codex_provider_http_policy_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 24);

  check "unit surface round eighteen bedrock gcp registry"
    (let module X = P.Codex_provider_bedrock_gcp_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 34);

  check "unit surface round nineteen api endpoint registry"
    (let module X = P.Codex_provider_api_endpoint_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 47
     && X.blocked_count = 1);

  check "unit surface round twenty auth login registry"
    (let module X = P.Codex_provider_auth_login_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 49
     && X.blocked_count = 0);

  check "unit surface round twenty-one external auth registry"
    (let module X = P.Codex_provider_external_auth_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 20
     && X.blocked_count = 0);

  check "unit surface round twenty-two workload login registry"
    (let module X = P.Codex_provider_workload_login_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 16
     && X.blocked_count = 1);

  check "unit surface round twenty-three login misc registry"
    (let module X = P.Codex_provider_login_misc_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 40
     && X.blocked_count = 2);

  check "unit surface round twenty-four login refresh workspace registry"
    (let module X =
       P.Codex_provider_login_refresh_workspace_unit_surface
     in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 36
     && X.blocked_count = 0);

  check "unit surface round twenty-five api client registry"
    (let module X = P.Codex_provider_api_client_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 30
     && X.blocked_count = 0);

  check "unit surface round twenty-five api file upload registry"
    (let module X = P.Codex_provider_api_file_upload_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 10
     && X.blocked_count = 0);

  check "unit surface round twenty-six model provider runtime registry"
    (let module X =
       P.Codex_provider_model_provider_runtime_unit_surface
     in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 18
     && X.blocked_count = 0);

  check "unit surface round twenty-six model provider shared registry"
    (let module X =
       P.Codex_provider_model_provider_shared_unit_surface
     in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 18
     && X.blocked_count = 0);

  check "unit surface round twenty-seven login local registry"
    (let module X = P.Codex_provider_login_local_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 37
     && X.blocked_count = 0);

  check "unit surface round twenty-eight route pool registry"
    (let module X = P.Codex_provider_route_pool_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 35
     && X.blocked_count = 0);

  check "unit surface round twenty-nine ws upload registry"
    (let module X = P.Codex_provider_ws_upload_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 18
     && X.blocked_count = 0);

  check "unit surface round thirty realtime remainder registry"
    (let module X = P.Codex_provider_realtime_remainder_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 19
     && X.blocked_count = 0);

  check "unit surface round thirty-one integration remainder registry"
    (let module X = P.Codex_provider_integration_remainder_unit_surface in
     List.iter
       (fun (name, ok) -> if not ok then Printf.printf "FAILPROBE %s\n%!" name)
       (X.probes @ X.extra_probes);
     X.production_agrees () && X.registry_count = 27
     && X.blocked_count = 2);

  if !failures > 0 then begin
    Printf.printf "%d FAILURES\n" !failures;
    exit 1
  end
  else Printf.printf "all self-checks passed\n"
