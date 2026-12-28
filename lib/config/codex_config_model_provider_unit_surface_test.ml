(* Upstream unit-test assertion-semantics pins for
   model-provider-info (47 fns: gateway_oauth 8 +
   model_provider_info 39), registered in the 2026-12-24 registry
   recheck (config 534 + cloud-config 59 + model-provider-info 47
   = 640/640 across COVERAGE scope). *)

module T = Codex_config.Codex_toml
module P = Codex_config.Codex_config_model_provider

let results : (string, bool) Hashtbl.t = Hashtbl.create 64

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

(* ---------- model-provider-info gateway_oauth_tests (8) ---------- *)

let decode_provider src =
  match T.parse src with
  | Ok value -> P.decode_provider value
  | Error e -> Error e.message

let provider_ok src =
  match decode_provider src with Ok p -> p | Error e -> failwith e

let gateway_provider extra =
  provider_ok
    ("base_url = \"https://gateway.example.test/v1\"\n[gateway_oauth]\n\
      authorization_url = \"https://login.example.test/authorize\"\n\
      token_url = \"https://login.example.test/token\"\nclient_id = \
      \"codex\"\n" ^ extra)

let same_provider a b =
  { a with P.raw = T.Table [] } = { b with P.raw = T.Table [] }

let () =
  check "parses_header_and_cookie_delivery"
    (let header =
       gateway_provider
         "delivery = { kind = 'header', name = 'x-gateway-auth' }"
     in
     P.validate header = Ok ()
     &&
     (match header.P.gateway_oauth with
     | Some config ->
         P.gateway_delivery_of config
         = P.Header { name = "x-gateway-auth"; scheme = "Bearer" }
     | None -> false)
     &&
     let cookie =
       gateway_provider
         "delivery = { kind = 'cookie', name = 'gateway_session' }"
     in
     P.validate cookie = Ok ()
     &&
     match P.decode_provider (P.provider_to_toml_value cookie) with
     | Ok round_trip -> same_provider round_trip cookie
     | Error _ -> false);
  check "a_remote_device_authorization_url_requires_https"
    (List.for_all
       (fun (url, expected) ->
         let config =
           gateway_provider
             (Printf.sprintf
                "device_authorization_url = '%s'\ndelivery = { kind = \
                 'header', name = 'x-gateway-auth' }"
                url)
         in
         P.validate config = expected)
       [
         ("https://login.example.test/devicecode", Ok ());
         ( "http://login.example.test/devicecode",
           Error
             "gateway_oauth.device_authorization_url must use HTTPS (or \
              loopback HTTP), without userinfo or a fragment" );
         ("http://localhost:8080/devicecode", Ok ());
         ("http://127.0.0.1/devicecode", Ok ());
         ( "https://user@login.example.test/devicecode",
           Error
             "gateway_oauth.device_authorization_url must use HTTPS (or \
              loopback HTTP), without userinfo or a fragment" );
         ( "https://login.example.test/devicecode#frag",
           Error
             "gateway_oauth.device_authorization_url must use HTTPS (or \
              loopback HTTP), without userinfo or a fragment" );
         ( "not a url",
           Error "invalid gateway_oauth.device_authorization_url URL" );
       ]);
  check "rejects_unsafe_endpoints_and_delivery_collisions"
    (let valid =
       gateway_provider
         "delivery = { kind = 'header', name = 'x-gateway-auth' }"
     in
     List.for_all
       (fun url ->
         (* exact endpoint-policy errors; the unsafe URL (which may
            carry a secret) is never echoed *)
         P.validate { valid with base_url = Some url }
         = Error
             "base_url must use HTTPS (or loopback HTTP), without \
              userinfo or a fragment"
         &&
         match valid.P.gateway_oauth with
         | Some (P.Oauth settings) ->
             P.validate
               {
                 valid with
                 gateway_oauth =
                   Some (P.Oauth { settings with token_url = url });
               }
             = Error
                 "gateway_oauth.token_url must use HTTPS (or loopback \
                  HTTP), without userinfo or a fragment"
         | _ -> false)
       [
         "http://remote.example.test";
         "https://user:secret@gateway.example.test";
         "https://gateway.example.test/#secret";
         "file:///token";
       ]
     && List.for_all
          (fun name ->
            P.validate
              (gateway_provider
                 (Printf.sprintf
                    "delivery = { kind = 'header', name = '%s' }" name))
            = Error
                "gateway_oauth.delivery uses a reserved header. Choose \
                 a custom header accepted by your gateway")
          [
            "HOST";
            "x-openai-actor-authorization";
            "content-length";
            "sec-websocket-key";
          ]
     && P.validate
          (gateway_provider
             "delivery = { kind = 'header', name = 'bad name' }")
        = Error
            "gateway_oauth.delivery needs a valid HTTP header name, \
             such as X-Gateway-Auth"
     && P.validate
          {
            valid with
            http_headers = Some [ ("X-Gateway-Auth", "static") ];
          }
        = Error
            "The X-Gateway-Auth header is also set in http_headers or \
             env_http_headers. Remove the duplicate header or choose a \
             different gateway delivery."
     &&
     let cookie =
       gateway_provider "delivery = { kind = 'cookie', name = 'gateway' }"
     in
     P.validate
       {
         cookie with
         env_http_headers = Some [ ("COOKIE", "COOKIE_ENV") ];
       }
     = Error
         "The COOKIE header is also set in http_headers or \
          env_http_headers. Remove the duplicate header or choose a \
          different gateway delivery.");
  check "credential_export_rejects_oauth_settings"
    (List.for_all
       (fun oauth ->
         match
           decode_provider
             ("[gateway_oauth]\ncredential_export = { command = \
               'export-token' }\n" ^ oauth)
         with
         | Error e ->
             e
             = "choose one gateway credential source: \
                credential_export or OAuth settings \
                (authorization_url, token_url, and client_id)"
         | Ok _ -> false)
       [
         "client_id = 'codex'";
         "scopes = []";
         "credentials_store = 'keyring'";
         "authorization_url = 'https://example.test/authorize'\ntoken_url \
          = 'https://example.test/token'\nclient_id = 'codex'";
       ]);
  check "gateway_bearer_requires_the_model_catalog_to_share_its_origin"
    (let other = "https://gateway.example.test:8443/catalog" in
     let info = gateway_provider "" in
     (P.validate { info with model_catalog_url = Some other }
      = Error
          "Codex would send gateway credentials to another origin. \
           Set model_catalog_url to a URL with the same scheme, host, \
           and port as base_url, or remove model_catalog_url.")
     && P.validate
          {
            info with
            model_catalog_url =
              Some "https://gateway.example.test:443/custom/catalog";
          }
        = Ok ()
     &&
     let legacy =
       gateway_provider
         "delivery = { kind = 'header', name = 'x-gateway-auth' }"
     in
     P.validate { legacy with model_catalog_url = Some other } = Ok ());
  check "omitted_delivery_rejects_an_existing_provider_bearer"
    (let info = gateway_provider "" in
     P.validate info = Ok ()
     &&
     (let conflict =
           Error
             "Header conflict. Codex is configured to send both the \
              model provider credential and the gateway token in the \
              Authorization header. Set gateway_oauth.delivery to a \
              different header or cookie that your gateway accepts for \
              its token."
         in
         P.validate { info with requires_openai_auth = true } = conflict
         && P.validate { info with env_key = Some "PROVIDER_API_KEY" }
            = conflict)
     &&
     let explicit =
       gateway_provider
         "delivery = { kind = 'header', name = 'x-gateway-auth' }"
     in
     P.validate { explicit with env_key = Some "PROVIDER_API_KEY" }
     = Ok ());
  check "usage_url_follows_the_gateway_credential_origin_policy"
    (let info = gateway_provider "" in
     P.validate
       { info with usage_url = Some "https://gateway.example.test/v1/usage/me" }
     = Ok ()
     &&
     (match
        P.validate
          {
            info with
            usage_url = Some "https://usage.example.test/v1/usage/me";
          }
      with
     | Error e ->
         e
         = "Codex would send gateway credentials to another origin. Set \
            usage_url to a URL with the same scheme, host, and port as \
            base_url, or remove usage_url."
     | Ok () -> false)
     &&
     let custom =
       gateway_provider
         "delivery = { kind = 'header', name = 'x-gateway-auth' }"
     in
     let custom =
       {
         custom with
         usage_url = Some "https://usage.example.test/v1/usage/me";
       }
     in
     P.validate custom = Ok ()
     && P.validate { custom with requires_openai_auth = true } = Ok ()
     &&
     match
       P.validate
         {
           custom with
           requires_openai_auth = true;
           usage_url = Some "http://usage.example.test/insecure";
         }
     with
     | Error e ->
         e
         = "usage_url must use HTTPS (or loopback HTTP), without userinfo \
            or a fragment"
     | Ok () -> false);
  check "usage_url_rejects_builtin_providers"
    (List.for_all
       (fun info ->
         match
           P.validate
             {
               info with
               base_url = Some "https://gateway.example.test/v1";
               usage_url = Some "https://gateway.example.test/v1/usage/me";
             }
         with
         | Error e -> e = "usage_url requires a custom provider"
         | Ok () -> false)
       [
         P.create_openai_provider ~version:"0" None;
         P.create_gcp_provider;
         P.create_amazon_bedrock_provider None;
         P.create_amazon_bedrock_runtime_provider None;
       ])

(* ---------- model-provider-info model_provider_info_tests (39) ---------- *)

let builtins () = P.built_in_model_providers ~version:"0" None

let merge configured = P.merge_configured_model_providers (builtins ()) configured

let () =
  check "runtime_internal_metadata_opt_in_is_not_serialized_or_configurable"
    (let trusted =
       { P.default_provider with include_internal_metadata = true }
     in
     P.provider_to_toml_value trusted
     = P.provider_to_toml_value P.default_provider
     &&
     match decode_provider "include_internal_metadata = true" with
     | Ok p -> same_provider p P.default_provider
     | Error _ -> false);
  check "tool_search_fallback_is_only_configurable_by_the_host"
    (let caps =
       { P.default_capabilities with tool_search_fallback = true }
     in
     let p = { P.default_provider with capabilities = Some caps } in
     (match T.get "capabilities" (P.provider_to_toml_value p) with
     | Some (T.Table entries) ->
         not (List.mem_assoc "tool_search_fallback" entries)
     | _ -> false)
     &&
     match
       decode_provider "[capabilities]\ntool_search_fallback = true"
     with
     | Ok decoded -> (
         match decoded.P.capabilities with
         | Some caps -> caps = P.default_capabilities
         | None -> false)
     | Error _ -> false);
  check "test_api_provider_applies_current_managed_residency"
    (let info =
       {
         (P.create_openai_provider ~version:"0" None) with
         http_headers =
           Some
             [
               ("X-OpenAI-Internal-Codex-Residency", "eu");
               ("x-provider-header", "preserved");
             ];
       }
     in
     let previous = P.read_managed_residency_requirement () in
     P.set_managed_residency_requirement (Some P.Us);
     let managed = P.to_api_provider info None in
     P.set_managed_residency_requirement None;
     let unmanaged = P.to_api_provider info None in
     P.set_managed_residency_requirement previous;
     List.sort compare managed.P.api_headers
     = List.sort compare
         [
           (P.residency_header_name, "us");
           ("x-provider-header", "preserved");
         ]
     && List.sort compare unmanaged.P.api_headers
        = List.sort compare
            [
              (P.residency_header_name, "eu");
              ("x-provider-header", "preserved");
            ]
     && info.P.http_headers
        = Some
            [
              ("X-OpenAI-Internal-Codex-Residency", "eu");
              ("x-provider-header", "preserved");
            ]);

  check "test_deserialize_ollama_model_provider_toml"
    (let provider =
       provider_ok "name = \"Ollama\"\nbase_url = \"http://localhost:11434/v1\""
     in
     same_provider provider
       {
         P.default_provider with
         name = "Ollama";
         base_url = Some "http://localhost:11434/v1";
       }
     (* every other field takes its serde default *)
     && provider.P.model_catalog_url = None
     && provider.P.usage_url = None && provider.P.env_key = None
     && provider.P.env_key_instructions = None
     && provider.P.experimental_bearer_token = None
     && provider.P.auth = None && provider.P.gateway_oauth = None
     && provider.P.aws = None && provider.P.project_id = None
     && provider.P.location = None && provider.P.credential_file = None
     && provider.P.wire_api = P.Responses
     && provider.P.capabilities = None && provider.P.query_params = None
     && provider.P.http_headers = None
     && provider.P.env_http_headers = None
     && provider.P.request_max_retries = None
     && provider.P.stream_max_retries = None
     && provider.P.stream_idle_timeout_ms = None
     && provider.P.websocket_connect_timeout_ms = None
     && not provider.P.requires_openai_auth
     && not provider.P.supports_websockets
     && not provider.P.supports_standalone_web_search
     && not provider.P.include_internal_metadata);

  check "test_deserialize_azure_model_provider_toml"
    (let provider =
       provider_ok
         "name = \"Azure\"\nbase_url = \
          \"https://xxxxx.openai.azure.com/openai\"\nenv_key = \
          \"AZURE_OPENAI_API_KEY\"\nquery_params = { api-version = \
          \"2025-04-01-preview\" }"
     in
     same_provider provider
       {
         P.default_provider with
         name = "Azure";
         base_url = Some "https://xxxxx.openai.azure.com/openai";
         env_key = Some "AZURE_OPENAI_API_KEY";
         query_params = Some [ ("api-version", "2025-04-01-preview") ];
       }
     &&
     match P.decode_provider (P.provider_to_toml_value provider) with
     | Ok round_trip -> same_provider round_trip provider
     | Error _ -> false);
  check "test_deserialize_example_model_provider_toml"
    (let provider =
       provider_ok
         "name = \"Example\"\nbase_url = \"https://example.com\"\nenv_key \
          = \"API_KEY\"\nhttp_headers = { \"X-Example-Header\" = \
          \"example-value\" }\nenv_http_headers = { \"X-Example-Env-Header\" \
          = \"EXAMPLE_ENV_VAR\" }\nsupports_standalone_web_search = true"
     in
     same_provider provider
       {
         P.default_provider with
         name = "Example";
         base_url = Some "https://example.com";
         env_key = Some "API_KEY";
         http_headers = Some [ ("X-Example-Header", "example-value") ];
         env_http_headers =
           Some [ ("X-Example-Env-Header", "EXAMPLE_ENV_VAR") ];
         supports_standalone_web_search = true;
       }
     &&
     match P.decode_provider (P.provider_to_toml_value provider) with
     | Ok round_trip -> same_provider round_trip provider
     | Error _ -> false);
  check "test_deserialize_chat_wire_api_shows_helpful_error"
    (match
       decode_provider
         "name = \"OpenAI using Chat Completions\"\nbase_url = \
          \"https://api.openai.com/v1\"\nenv_key = \
          \"OPENAI_API_KEY\"\nwire_api = \"chat\""
     with
    | Error e ->
        e = P.chat_wire_api_removed_error
        && e
           = "`wire_api = \"chat\"` is no longer supported.\nHow to \
              fix: set `wire_api = \"responses\"` in your provider \
              config.\nMore info: \
              https://github.com/openai/codex/discussions/7782"
    | Ok _ -> false);
  check "test_deserialize_websocket_connect_timeout"
    ((provider_ok
        "name = \"OpenAI\"\nbase_url = \
         \"https://api.openai.com/v1\"\nwebsocket_connect_timeout_ms = \
         15000\nsupports_websockets = true")
       .P.websocket_connect_timeout_ms
     = Some 15_000L);
  check "test_personal_access_token_uses_chatgpt_codex_base_url"
    (let api_provider =
       P.to_api_provider
         (P.create_openai_provider ~version:"0" None)
         (Some P.Auth_personal_access_token)
     in
     api_provider.P.api_base_url = "https://chatgpt.com/backend-api/codex"
     && P.chatgpt_codex_base_url = "https://chatgpt.com/backend-api/codex");
  check "test_header_auth_uses_chatgpt_codex_base_url"
    (let api_provider =
       P.to_api_provider
         (P.create_openai_provider ~version:"0" None)
         (Some P.Auth_headers)
     in
     api_provider.P.api_base_url = "https://chatgpt.com/backend-api/codex"
     && P.chatgpt_codex_base_url = "https://chatgpt.com/backend-api/codex");
  check "codex_backend_routes_require_codex_base_url"
    (List.for_all
       (fun (base_url, expected) ->
         P.supports_codex_backend_routes
           (P.create_openai_provider ~version:"0" base_url)
         = expected)
       [
         (None, true);
         (Some P.chatgpt_codex_base_url, true);
         (Some "https://chatgpt-staging.com/backend-api/codex/", true);
         (Some "https://backend.example.com/api/codex", false);
         (Some "https://backend.example.com/api/codex/", false);
         (Some "https://proxy.example.com/v1", false);
       ]);
  check "test_uses_openai_actor_authorization"
    (let with_header value =
       {
         P.default_provider with
         http_headers =
           Some [ ("X-OpenAI-Actor-Authorization", value) ];
       }
     in
     P.uses_openai_actor_authorization (with_header "actor-token")
     && not
          (P.uses_openai_actor_authorization
             { P.default_provider with http_headers = None })
     && not (P.uses_openai_actor_authorization (with_header "  "))
     && not
          (P.uses_openai_actor_authorization
             {
               (with_header "actor-token") with
               requires_openai_auth = true;
             }));
  check "test_deserialize_provider_auth_config_defaults"
    (let p =
       provider_ok
         "name = \"Corp\"\n[auth]\ncommand = \
          \"./scripts/print-token\"\nargs = [\"--format=text\"]"
     in
     match p.P.auth with
     | Some auth ->
         auth.P.command = "./scripts/print-token"
         && auth.P.args = [ "--format=text" ]
         && auth.P.timeout_ms = 5_000L
         && auth.P.refresh_interval_ms = 300_000L
     | None -> false);
  check "test_deserialize_provider_aws_config"
    (let p =
       provider_ok
         "name = \"Amazon Bedrock\"\nbase_url = \
          \"https://bedrock.example.com/v1\"\n[aws]\nregion = \
          \"us-west-2\"\n[aws.credential_export]\ncommand = \
          \"aws-vault\"\nargs = [\"--profile\", \
          \"codex-bedrock\"]\n[aws.auth_refresh]\ncommand = \"aws\"\nargs = \
          [\"login\", \"--profile\", \"codex-bedrock\"]"
     in
     p.P.aws
     = Some
         {
           P.profile = None;
           region = Some "us-west-2";
           credential_export =
             Some
               {
                 P.command = "aws-vault";
                 args = [ "--profile"; "codex-bedrock" ];
                 timeout_ms = 30_000L;
               };
           auth_refresh =
             Some
               {
                 P.command = "aws";
                 args = [ "login"; "--profile"; "codex-bedrock" ];
                 timeout_ms = 300_000L;
               };
         });
  check "test_create_amazon_bedrock_provider"
    (same_provider (P.create_amazon_bedrock_provider None)
       {
         P.default_provider with
         name = "Amazon Bedrock";
         aws =
           Some
             {
               P.profile = None;
               region = None;
               credential_export = None;
               auth_refresh = None;
             };
         http_headers = Some [ ("x-amzn-mantle-client-agent", "codex") ];
       });
  check "test_create_amazon_bedrock_runtime_provider"
    (same_provider
       (P.create_amazon_bedrock_runtime_provider None)
       {
         (P.create_amazon_bedrock_provider None) with
         name = "Amazon Bedrock Runtime";
       });
  check "test_create_amazon_bedrock_runtime_provider_with_aws_configuration"
    (let aws : P.model_provider_aws_auth_info =
       {
         profile = Some "runtime-profile";
         region = Some "us-west-2";
         credential_export = None;
         auth_refresh = None;
       }
     in
     let p = P.create_amazon_bedrock_runtime_provider (Some aws) in
     p.P.name = "Amazon Bedrock Runtime" && p.P.aws = Some aws
     && p.P.http_headers
        = Some [ ("x-amzn-mantle-client-agent", "codex") ]
     && not p.P.supports_standalone_web_search);
  check "test_amazon_bedrock_providers_add_mantle_client_agent_header"
    (List.for_all
       (fun (p, expected_name) ->
         p.P.name = expected_name
         && List.assoc_opt "x-amzn-mantle-client-agent"
              (P.to_api_provider p None).P.api_headers
            = Some "codex"
         && p.P.http_headers
            = Some [ ("x-amzn-mantle-client-agent", "codex") ])
       [
         (P.create_amazon_bedrock_provider None, "Amazon Bedrock");
         ( P.create_amazon_bedrock_runtime_provider None,
           "Amazon Bedrock Runtime" );
       ]);
  check "test_built_in_model_providers_include_amazon_bedrock_endpoints"
    (let providers = builtins () in
     List.map
       (fun id ->
         Option.map P.is_amazon_bedrock (List.assoc_opt id providers))
       [ P.amazon_bedrock_provider_id; P.amazon_bedrock_runtime_provider_id ]
     = [ Some true; Some true ]);
  check "test_built_in_model_providers_include_amazon_bedrock_runtime"
    (let providers = builtins () in
     match
       ( List.assoc_opt P.amazon_bedrock_runtime_provider_id providers,
         List.assoc_opt P.amazon_bedrock_provider_id providers )
     with
     | Some runtime, Some bedrock ->
         P.is_amazon_bedrock runtime
         && P.is_amazon_bedrock_runtime runtime
         && P.is_amazon_bedrock bedrock
         && not (P.is_amazon_bedrock_runtime bedrock)
         && P.amazon_bedrock_runtime_provider_id = "amazon-bedrock-runtime"
         && P.amazon_bedrock_provider_id = "amazon-bedrock"
     | _ -> false);
  check "test_merge_configured_model_providers_adds_custom_provider"
    (let custom =
       {
         P.default_provider with
         name = "Custom";
         base_url = Some "https://example.com/v1";
       }
     in
     match merge [ ("custom", custom) ] with
     | Ok merged ->
         List.assoc_opt "custom" merged = Some custom
         && List.map fst merged
            = List.map fst (builtins ()) @ [ "custom" ]
         && List.for_all
              (fun (id, provider) -> List.assoc_opt id merged = Some provider)
              (builtins ())
     | Error _ -> false);
  check "test_merge_configured_model_providers_applies_amazon_bedrock_aws_override"
    (let aws : P.model_provider_aws_auth_info =
       {
         profile = None;
         region = Some "us-west-2";
         credential_export =
           Some
             {
               P.command = "aws-vault";
               args = [ "export"; "codex-bedrock" ];
               timeout_ms = 30_000L;
             };
         auth_refresh =
           Some
             {
               P.command = "aws";
               args = [ "login"; "--profile"; "codex-bedrock" ];
               timeout_ms = 10_000L;
             };
       }
     in
     match
       merge
         [
           ( P.amazon_bedrock_provider_id,
             { P.default_provider with aws = Some aws } );
         ]
     with
     | Ok providers ->
         (match List.assoc_opt P.amazon_bedrock_provider_id providers with
         | Some p -> p.P.aws = Some aws
         | None -> false)
         && List.assoc_opt P.amazon_bedrock_runtime_provider_id providers
            = List.assoc_opt P.amazon_bedrock_runtime_provider_id
                (builtins ())
     | Error _ -> false);
  check "test_merge_configured_model_providers_applies_runtime_overrides_independently"
    (let aws : P.model_provider_aws_auth_info =
       {
         profile = Some "runtime-profile";
         region = Some "eu-west-1";
         credential_export = None;
         auth_refresh = None;
       }
     in
     match
       merge
         [
           ( P.amazon_bedrock_runtime_provider_id,
             {
               P.default_provider with
               base_url = Some "https://runtime.example.com/openai/v1";
               aws = Some aws;
             } );
         ]
     with
     | Ok providers -> (
         match
           List.assoc_opt P.amazon_bedrock_runtime_provider_id providers
         with
         | Some p ->
             p.P.base_url = Some "https://runtime.example.com/openai/v1"
             && p.P.aws = Some aws
             && List.assoc_opt P.amazon_bedrock_provider_id providers
                = List.assoc_opt P.amazon_bedrock_provider_id (builtins ())
         | None -> false)
     | Error _ -> false);
  check "test_merge_configured_model_providers_applies_amazon_bedrock_transport_overrides"
    (let auth : P.model_provider_auth_info =
       {
         command = "token-fetcher";
         args = [ "fetch" ];
         timeout_ms = 5_000L;
         refresh_interval_ms = 300_000L;
         cwd = Some "/tmp";
       }
     in
     let aws : P.model_provider_aws_auth_info =
       {
         profile = Some "codex-bedrock";
         region = Some "us-west-2";
         credential_export = None;
         auth_refresh = None;
       }
     in
     match
       merge
         [
           ( P.amazon_bedrock_provider_id,
             {
               P.default_provider with
               base_url = Some "https://proxy.example.com/v1";
               auth = Some auth;
               aws = Some aws;
               http_headers = Some [ ("x-example-header", "value") ];
             } );
         ]
     with
     | Ok providers -> (
         match List.assoc_opt P.amazon_bedrock_provider_id providers with
         | Some p ->
             p.P.base_url = Some "https://proxy.example.com/v1"
             && p.P.auth = Some auth && p.P.aws = Some aws
             && p.P.http_headers
                = Some
                    [
                      ("x-amzn-mantle-client-agent", "codex");
                      ("x-example-header", "value");
                    ]
         | None -> false)
     | Error _ -> false);
  check "test_merge_configured_model_providers_applies_gcp_transport_overrides"
    (let auth : P.model_provider_auth_info =
       {
         command = "token-fetcher";
         args = [ "fetch" ];
         timeout_ms = 5_000L;
         refresh_interval_ms = 300_000L;
         cwd = Some "/tmp";
       }
     in
     match
       merge
         [
           ( P.gcp_provider_id,
             {
               P.default_provider with
               base_url = Some "https://vertex.example.com/v1";
               project_id = Some "configured-project";
               location = Some "us-east4";
               auth = Some auth;
               credential_file = Some "/tmp/adc.json";
               http_headers = Some [ ("x-example-header", "value") ];
             } );
         ]
     with
     | Ok providers -> (
         match List.assoc_opt P.gcp_provider_id providers with
         | Some p ->
             p.P.base_url = Some "https://vertex.example.com/v1"
             && p.P.project_id = Some "configured-project"
             && p.P.location = Some "us-east4" && p.P.auth = Some auth
             && p.P.credential_file = Some "/tmp/adc.json"
             && p.P.http_headers = Some [ ("x-example-header", "value") ]
         | None -> false)
     | Error _ -> false);
  check "test_merge_configured_model_providers_applies_gcp_endpoint_override"
    (let expected =
       List.map
         (fun (id, provider) ->
           if id = P.gcp_provider_id then
             (id, { provider with P.base_url = Some "https://vertex.example.com/v1" })
           else (id, provider))
         (builtins ())
     in
     merge
       [
         ( P.gcp_provider_id,
           {
             P.default_provider with
             base_url = Some "https://vertex.example.com/v1";
           } );
       ]
     = Ok expected
     && P.gcp_provider_id = "gcp");
  check "test_merge_configured_gcp_rejects_relative_credential_file"
    (List.for_all
       (fun credential_file ->
         P.validate
           {
             P.create_gcp_provider with
             credential_file = Some credential_file;
           }
         = Error "provider credential_file must be an absolute path"
         && merge
              [
                ( P.gcp_provider_id,
                  {
                    P.default_provider with
                    credential_file = Some credential_file;
                  } );
              ]
            = Error
                "model_providers.gcp provider credential_file must be an \
                 absolute path")
       [ ""; "adc.json"; "../adc.json" ]);
  check "test_merge_configured_model_providers_rejects_amazon_bedrock_non_default_fields"
    (merge
       [
         ( P.amazon_bedrock_provider_id,
           {
             P.default_provider with
             name = "Custom Bedrock";
             aws =
               Some
                 {
                   P.profile = Some "codex-bedrock";
                   region = None;
                   credential_export = None;
                   auth_refresh = None;
                 };
           } );
       ]
     = Error
         "model_providers.amazon-bedrock only supports changing \
          `base_url`, `auth`, `http_headers`, `aws.profile`, \
          `aws.region`, `aws.credential_export`, and `aws.auth_refresh`; \
          other non-default provider fields are not supported");
  check "test_merge_configured_model_providers_allows_amazon_bedrock_default_fields"
    (merge
       [
         ( P.amazon_bedrock_provider_id,
           {
             P.default_provider with
             aws =
               Some
                 {
                   P.profile = None;
                   region = None;
                   credential_export = None;
                   auth_refresh = None;
                 };
           } );
       ]
     = Ok (builtins ()));
  check "test_validate_provider_aws_rejects_conflicting_auth"
    (P.validate
       {
         (P.create_openai_provider ~version:"0" None) with
         aws =
           Some
             {
               P.profile = None;
               region = None;
               credential_export = None;
               auth_refresh = None;
             };
         env_key = Some "AWS_BEARER_TOKEN_BEDROCK";
         supports_websockets = false;
       }
     = Error
         "provider aws cannot be combined with env_key, \
          requires_openai_auth");
  check "test_validate_provider_aws_rejects_websockets"
    (P.validate
       {
         (P.create_openai_provider ~version:"0" None) with
         aws =
           Some
             {
               P.profile = None;
               region = None;
               credential_export = None;
               auth_refresh = None;
             };
         requires_openai_auth = false;
         supports_websockets = true;
       }
     = Error "provider aws cannot be combined with supports_websockets");
  check "test_validate_provider_aws_auth_refresh_command"
    (List.for_all
       (fun (command, expected) ->
         P.validate
           (P.create_amazon_bedrock_provider
              (Some
                 {
                   P.profile = None;
                   region = None;
                   credential_export = None;
                   auth_refresh =
                     Some
                       {
                         P.command;
                         args = [];
                         timeout_ms = 300_000L;
                       };
                 }))
         = expected)
       [
         ( "  ",
           Error "provider aws.auth_refresh.command must not be empty" );
         ("other-command", Error "provider aws.auth_refresh.command must be `aws`");
         ("aws", Ok ());
       ]);
  check "test_validate_provider_aws_credential_export_command"
    (List.for_all
       (fun (command, expected) ->
         let provider =
           P.create_amazon_bedrock_provider
             (Some
                {
                  P.profile = None;
                  region = Some "us-west-2";
                  credential_export =
                    Some
                      {
                        P.command;
                        args = [ "--secret-argument" ];
                        timeout_ms = 30_000L;
                      };
                  auth_refresh =
                    Some
                      { P.command = "aws"; args = []; timeout_ms = 300_000L };
                })
         in
         P.validate provider = expected
         && (match provider.P.aws with
            | Some { P.credential_export = Some export; _ } ->
                P.credential_export_debug export
                = Printf.sprintf
                    "CredentialExportConfig { command: %S, args: \
                     [<redacted>], timeout_ms: 30000 }"
                    command
            | _ -> false)
         &&
         if (match expected with Ok () -> true | Error _ -> false) then
           match provider.P.aws with
           | Some aws ->
               P.validate
                 {
                   provider with
                   aws = Some { aws with profile = Some "codex-bedrock" };
                 }
               = Error
                   "provider aws.credential_export cannot be combined \
                    with aws.profile"
           | None -> false
         else true)
       [
         ("", Error "provider aws.credential_export.command must not be empty");
         ( "  ",
           Error "provider aws.credential_export.command must not be empty" );
         ("aws-vault", Ok ());
         (Sys.executable_name, Ok ());
         ( "./scripts/export-credentials",
           Error
             "provider aws.credential_export.command must be an absolute \
              path or a bare executable name" );
         ( "scripts/export-credentials",
           Error
             "provider aws.credential_export.command must be an absolute \
              path or a bare executable name" );
         ( "scripts/.",
           Error
             "provider aws.credential_export.command must be an absolute \
              path or a bare executable name" );
       ]);
  check "test_deserialize_provider_auth_config_allows_zero_refresh_interval"
    (let p =
       provider_ok
         "name = \"Corp\"\n[auth]\ncommand = \
          \"./scripts/print-token\"\nrefresh_interval_ms = 0"
     in
     match p.P.auth with
     | Some auth ->
         auth.P.refresh_interval_ms = 0L
         && P.auth_refresh_interval auth = None
     | None -> false);
  check "model_catalog_url_deserializes_without_changing_inference_routing"
    (let p =
       provider_ok
         "name = \"Gateway\"\nbase_url = \
          \"https://gateway.example/v1\"\nmodel_catalog_url = \
          \"https://gateway.example/codex/catalog?token=catalog-secret\""
     in
     (* upstream: format!("{provider:?}") must not contain the secret *)
     P.provider_debug p
     = "ModelProviderInfo { name: \"Gateway\", base_url: \
        Some(\"https://gateway.example/v1\"), model_catalog_url: \
        Some(<redacted>), usage_url: None, env_key: None, \
        env_key_instructions: None, experimental_bearer_token: None, \
        auth: None, gateway_oauth: None, aws: None, project_id: None, \
        location: None, credential_file: None, wire_api: Responses, \
        capabilities: None, query_params: None, http_headers: None, \
        env_http_headers: None, request_max_retries: None, \
        stream_max_retries: None, stream_idle_timeout_ms: None, \
        websocket_connect_timeout_ms: None, requires_openai_auth: \
        false, supports_websockets: false, \
        supports_standalone_web_search: false, \
        include_internal_metadata: false }"
     && same_provider p
          {
            P.default_provider with
            name = "Gateway";
            base_url = Some "https://gateway.example/v1";
            model_catalog_url =
              Some "https://gateway.example/codex/catalog?token=catalog-secret";
          }
     && (P.to_api_provider p (Some P.Auth_api_key)).P.api_base_url
        = "https://gateway.example/v1");
  check "builtin_openai_catalog_override_preserves_inference_and_identity"
    (List.for_all
       (fun inference_url ->
         List.for_all
           (fun catalog_url ->
             let configured =
               provider_ok
                 ("name = \"Ignored name\"\nbase_url = \
                   \"https://ignored.example/v1\"\nrequires_openai_auth = \
                   false\n"
                 ^
                 match catalog_url with
                 | None -> ""
                 | Some url ->
                     Printf.sprintf "model_catalog_url = \"%s\"\n" url)
             in
             let providers =
               P.built_in_model_providers ~version:"0" inference_url
             in
             match
               P.merge_configured_model_providers providers
                 [ ("openai", configured) ]
             with
             | Ok merged ->
                 List.map
                   (fun (id, p) ->
                     if id = "openai" then
                       (id, { p with P.model_catalog_url = catalog_url })
                     else (id, p))
                   providers
                 = merged
             | Error _ -> false)
           [ None; Some "https://chatgpt.com/backend-api/codex/models" ])
       [ None; Some "https://us.api.openai.com/v1" ]);
  check "builtin_openai_catalog_rejects_untrusted_destinations"
    (List.for_all
       (fun url ->
         let provider =
           { P.default_provider with model_catalog_url = Some url }
         in
         merge [ ("openai", provider) ]
         = Error
             "model_providers.openai.model_catalog_url must use an \
              allowed ChatGPT host. If you need to use a 3rd party host, \
              configure a custom model_provider"
         && merge [ ("custom", provider) ]
            = Ok (builtins () @ [ ("custom", provider) ]))
       [
         "http://chatgpt.com/backend-api/codex/models";
         "https://chatgpt.com.evil.example/models";
         "https://evilchatgpt.com/models";
         "https://api.openai.com/v1/models";
         "https://example.com/models?secret=1";
         "https://user:secret@chatgpt.com/models";
         "/models";
         "not a URL";
       ]);
  check "builtin_openai_catalog_accepts_existing_chatgpt_hosts"
    (List.for_all
       (fun host ->
         let url =
           Printf.sprintf "https://%s/backend-api/codex/models" host
         in
         let provider =
           { P.default_provider with model_catalog_url = Some url }
         in
         match merge [ ("openai", provider) ] with
         | Ok providers -> (
             match List.assoc_opt "openai" providers with
             | Some p -> p.P.model_catalog_url = Some url
             | None -> false)
         | Error _ -> false)
       [
         "chatgpt.com";
         "gov.chatgpt.com";
         "chat.openai.com";
         "chatgpt-staging.com";
         "api.chatgpt-staging.com";
         "CHATGPT.COM";
       ]);
  check "cyber_access_program_capability_uses_provider_identity_and_explicit_overrides"
    (List.for_all
       (fun provider_id ->
         List.for_all
           (fun configured ->
             let config =
               match configured with
               | Some enabled ->
                   Printf.sprintf
                     "name = \"OpenAI\"\n[capabilities]\ncyber_access_programs \
                      = %b\n"
                     enabled
               | None -> "name = \"OpenAI\"\n"
             in
             let provider = provider_ok config in
             P.supports_cyber_access_programs provider ~provider_id
             = Option.value configured
                 ~default:(provider_id = P.openai_provider_id)
             &&
             match P.decode_provider (P.provider_to_toml_value provider) with
             | Ok round_trip -> same_provider round_trip provider
             | Error _ -> false)
           [ None; Some false; Some true ])
       [
         P.openai_provider_id;
         "proxy";
         P.amazon_bedrock_provider_id;
         P.gcp_provider_id;
       ])

let registry =
  [
    "parses_header_and_cookie_delivery";
    "a_remote_device_authorization_url_requires_https";
    "rejects_unsafe_endpoints_and_delivery_collisions";
    "credential_export_rejects_oauth_settings";
    "gateway_bearer_requires_the_model_catalog_to_share_its_origin";
    "omitted_delivery_rejects_an_existing_provider_bearer";
    "usage_url_follows_the_gateway_credential_origin_policy";
    "usage_url_rejects_builtin_providers";
    "runtime_internal_metadata_opt_in_is_not_serialized_or_configurable";
    "tool_search_fallback_is_only_configurable_by_the_host";
    "test_api_provider_applies_current_managed_residency";
    "test_deserialize_ollama_model_provider_toml";
    "test_deserialize_azure_model_provider_toml";
    "test_deserialize_example_model_provider_toml";
    "test_deserialize_chat_wire_api_shows_helpful_error";
    "test_deserialize_websocket_connect_timeout";
    "test_personal_access_token_uses_chatgpt_codex_base_url";
    "test_header_auth_uses_chatgpt_codex_base_url";
    "codex_backend_routes_require_codex_base_url";
    "test_uses_openai_actor_authorization";
    "test_deserialize_provider_auth_config_defaults";
    "test_deserialize_provider_aws_config";
    "test_create_amazon_bedrock_provider";
    "test_create_amazon_bedrock_runtime_provider";
    "test_create_amazon_bedrock_runtime_provider_with_aws_configuration";
    "test_amazon_bedrock_providers_add_mantle_client_agent_header";
    "test_built_in_model_providers_include_amazon_bedrock_endpoints";
    "test_built_in_model_providers_include_amazon_bedrock_runtime";
    "test_merge_configured_model_providers_adds_custom_provider";
    "test_merge_configured_model_providers_applies_amazon_bedrock_aws_override";
    "test_merge_configured_model_providers_applies_runtime_overrides_independently";
    "test_merge_configured_model_providers_applies_amazon_bedrock_transport_overrides";
    "test_merge_configured_model_providers_applies_gcp_transport_overrides";
    "test_merge_configured_model_providers_applies_gcp_endpoint_override";
    "test_merge_configured_gcp_rejects_relative_credential_file";
    "test_merge_configured_model_providers_rejects_amazon_bedrock_non_default_fields";
    "test_merge_configured_model_providers_allows_amazon_bedrock_default_fields";
    "test_validate_provider_aws_rejects_conflicting_auth";
    "test_validate_provider_aws_rejects_websockets";
    "test_validate_provider_aws_auth_refresh_command";
    "test_validate_provider_aws_credential_export_command";
    "test_deserialize_provider_auth_config_allows_zero_refresh_interval";
    "model_catalog_url_deserializes_without_changing_inference_routing";
    "builtin_openai_catalog_override_preserves_inference_and_identity";
    "builtin_openai_catalog_rejects_untrusted_destinations";
    "builtin_openai_catalog_accepts_existing_chatgpt_hosts";
    "cyber_access_program_capability_uses_provider_identity_and_explicit_overrides";
  ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d model-provider-info unit cases registered; %d checks executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
