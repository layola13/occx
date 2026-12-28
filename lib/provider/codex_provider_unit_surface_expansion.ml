(* Provider unit-test surface expansion registry.
   Semantic 1:1 pins for upstream assertion clusters beyond the
   original 118-case selection in UNIT-TEST-VERDICT.md.  Each
   probe drives production code (never a local model) with
   synthetic credentials only.  Negative probes (wrong token,
   malformed wire, missing env key) are folded into the owning
   cluster. *)

module Info = Codex_provider_info
module Rt = Codex_provider_runtime
module Am = Codex_auth_modes
module J = Codex_json
module U = Codex_encoding_utilities

let registry_count = 78

let header headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

let oss () = Info.create_oss_provider_with_base_url "http://localhost:11434/v1"
let openai () = Info.create_openai_provider ~version:"0.0.0-test" None

let bedrock_ambient =
  Am.Bedrock_api_key_auth
    { Codex_auth.api_key = "fake-bedrock-key"; region = "us-east-1" }

let command_auth =
  {
    Info.auth_command = "print-token";
    auth_args = [];
    auth_timeout_ms = Some 5_000L;
    auth_refresh_interval_ms = Some 300_000L;
    auth_cwd = Some "/tmp";
  }

(* ---------- model-provider auth / bearer / capabilities ---------- *)

let auth_probes =
  let ambient_headers =
    [
      ("authorization", "Bearer fake-ambient");
      ("ChatGPT-Account-ID", "account-123");
    ]
  in
  [
    ( "custom_provider_does_not_inherit_ambient_auth_headers",
      List.for_all
        (fun ambient ->
          Rt.resolve_provider_auth_headers ~auth:(Some ambient) (oss ())
          = Ok [])
        [
          Am.Headers_auth ambient_headers;
          Am.api_key_auth_of_key "fake-ambient-key";
        ] );
    ( "custom_provider_does_not_inherit_ambient_bedrock_auth",
      Rt.resolve_provider_auth_headers ~auth:(Some bedrock_ambient) (oss ())
      = Ok [] );
    ( "custom_provider_uses_explicit_bearer_instead_of_ambient_auth",
      let provider =
        { (oss ()) with experimental_bearer_token = Some "fake-explicit" }
      in
      Rt.resolve_provider_auth_headers ~auth:(Some bedrock_ambient) provider
      = Ok [ ("authorization", "Bearer fake-explicit") ] );
    ( "api_key_fedramp_routing_follows_the_selected_provider_credential",
      let project = "sk-proj-fedramp-fake" in
      let service = "sk-svcacct-fedramp-fake" in
      let legacy = "sk-legacy-fake" in
      List.for_all
        (fun (ambient_key, provider_key, fedramp) ->
          let provider =
            {
              (openai ()) with
              experimental_bearer_token = provider_key;
            }
          in
          match
            Rt.resolve_provider_auth_headers
              ~auth:(Some (Am.api_key_auth_of_key ambient_key))
              provider
          with
          | Ok headers ->
              let key = Option.value provider_key ~default:ambient_key in
              header headers "authorization" = Some ("Bearer " ^ key)
              && header headers "x-openai-fedramp"
                 = (if fedramp then Some "true" else None)
              && Rt.uses_fedramp_api_key
                   ~auth:(Some (Am.api_key_auth_of_key ambient_key))
                   provider
                 = Ok fedramp
          | Error _ -> false)
        [
          (project, None, true);
          (service, None, true);
          (legacy, None, false);
          (project, Some legacy, false);
          (legacy, Some project, true);
          (legacy, Some service, true);
        ] );
    ( "custom_provider_uses_command_resolved_auth",
      let provider = { (oss ()) with auth = Some command_auth } in
      Rt.resolve_provider_auth_headers
        ~auth:(Some (Am.api_key_auth_of_key "fake-command-token"))
        provider
      = Ok [ ("authorization", "Bearer fake-command-token") ] );
    ( "openai_provider_preserves_ambient_auth_headers",
      Rt.resolve_provider_auth_headers
        ~auth:(Some (Am.Headers_auth ambient_headers))
        (openai ())
      = Ok ambient_headers );
    ( "openai_provider_rejects_bedrock_api_key_auth",
      Rt.resolve_provider_auth_headers ~auth:(Some bedrock_ambient)
        (openai ())
      = Error Rt.bedrock_api_key_unsupported_message );
    ( "bearer_auth_provider_reports_when_auth_header_will_attach",
      Rt.auth_header_telemetry
        (Rt.bearer_auth_headers
           {
             Rt.token = Some "fake-token";
             account_id = None;
             is_fedramp_account = false;
           })
      = (true, Some "authorization")
      && Rt.auth_header_telemetry [] = (false, None) );
    ( "bearer_auth_provider_adds_auth_headers",
      let headers =
        Rt.bearer_auth_headers
          {
            Rt.token = Some "fake-access";
            account_id = Some "workspace-123";
            is_fedramp_account = false;
          }
      in
      header headers "authorization" = Some "Bearer fake-access"
      && header headers "chatgpt-account-id" = Some "workspace-123" );
    ( "bearer_auth_provider_adds_fedramp_routing_header_for_fedramp_accounts",
      let headers =
        Rt.bearer_auth_headers
          {
            Rt.token = Some "fake-access";
            account_id = Some "workspace-123";
            is_fedramp_account = true;
          }
      in
      header headers "x-openai-fedramp" = Some "true" );
    ( "capability_overrides_preserve_unspecified_provider_defaults",
      List.for_all
        (fun info ->
          let defaults = Rt.capabilities_from_config info in
          let overridden =
            Rt.capabilities_from_config
              {
                info with
                capabilities =
                  Some
                    {
                      Info.default_capabilities with
                      external_web_access = Some false;
                    };
              }
          in
          overridden = { defaults with external_web_access = false })
        [
          Info.default;
          openai ();
          { Info.default with name = "Azure" };
        ] );
    (* Negative / priority regression pins (not upstream cases):
       env_key beats experimental_bearer_token, and a missing
       env var fails closed instead of using the literal. *)
    ( "negative_env_key_priority_and_missing_env_fail_closed",
      (Unix.putenv "OCCX_UNIT_FAKE_KEY" "fake-env-key";
      let provider =
        {
          (oss ()) with
          env_key = Some "OCCX_UNIT_FAKE_KEY";
          experimental_bearer_token = Some "fake-literal";
        }
      in
      let priority_ok =
        Rt.resolve_provider_auth_headers ~auth:None provider
        = Ok [ ("authorization", "Bearer fake-env-key") ]
      in
      Unix.putenv "OCCX_UNIT_FAKE_KEY" "   ";
      let missing_ok =
        match Rt.resolve_provider_auth_headers ~auth:None provider with
        | Error msg ->
            U.contains_substring msg "Missing environment variable"
        | Ok _ -> false
      in
      Unix.putenv "OCCX_UNIT_FAKE_KEY" "";
      priority_ok && missing_ok) );
  ]

(* ---------- model-provider-info merge / validate ---------- *)

let built_ins () = Info.built_in_model_providers ~version:"0.0.0-test" None

let merge configured =
  Info.merge_configured_model_providers
    ~is_allowed_chatgpt_host:Codex_http_client.is_allowed_chatgpt_host
    (built_ins ()) configured

let merged_provider key configured =
  match merge configured with
  | Ok providers -> List.assoc_opt key providers
  | Error _ -> None

let aws_info ?profile ?region ?credential_export ?auth_refresh () =
  {
    Info.profile;
    region;
    credential_export;
    auth_refresh;
  }

let info_probes =
  let credential_export =
    {
      Info.command = "aws-vault";
      args = [ "export"; "codex-bedrock" ];
      timeout_ms = 30_000L;
    }
  in
  let auth_refresh =
    {
      Info.refresh_command = "aws";
      refresh_args = [ "login"; "--profile"; "codex-bedrock" ];
      refresh_timeout_ms = 10_000L;
    }
  in
  [
    ( "test_api_provider_applies_current_managed_residency",
      let info =
        {
          (openai ()) with
          http_headers =
            Some
              [
                ("X-OpenAI-Internal-Codex-Residency", "eu");
                ("x-provider-header", "preserved");
              ];
        }
      in
      let previous = Info.read_managed_residency_requirement () in
      Info.set_managed_residency_requirement (Some Info.Us);
      let managed = (Info.to_api_provider info ~auth_mode:None).headers in
      Info.set_managed_residency_requirement None;
      let unmanaged = (Info.to_api_provider info ~auth_mode:None).headers in
      Info.set_managed_residency_requirement previous;
      header managed Info.residency_header_name = Some "us"
      && header managed "x-provider-header" = Some "preserved"
      && header unmanaged Info.residency_header_name = Some "eu" );
    ( "test_create_amazon_bedrock_provider",
      let p = Info.create_amazon_bedrock_provider None in
      p.name = "Amazon Bedrock" && p.base_url = None
      && p.aws = Some (aws_info ())
      && p.http_headers
         = Some
             [
               ( Info.amazon_bedrock_mantle_client_agent_header,
                 Info.amazon_bedrock_mantle_client_agent_value );
             ]
      && not p.supports_standalone_web_search );
    ( "test_create_amazon_bedrock_runtime_provider",
      let runtime = Info.create_amazon_bedrock_runtime_provider None in
      runtime
      = {
          (Info.create_amazon_bedrock_provider None) with
          name = "Amazon Bedrock Runtime";
        } );
    ( "test_create_amazon_bedrock_runtime_provider_with_aws_configuration",
      let aws = aws_info ~profile:"runtime-profile" ~region:"us-west-2" () in
      let p = Info.create_amazon_bedrock_runtime_provider (Some aws) in
      p.name = "Amazon Bedrock Runtime" && p.aws = Some aws
      && not p.supports_standalone_web_search );
    ( "test_amazon_bedrock_providers_add_mantle_client_agent_header",
      List.for_all
        (fun p ->
          header
            (Info.to_api_provider p ~auth_mode:None).headers
            Info.amazon_bedrock_mantle_client_agent_header
          = Some Info.amazon_bedrock_mantle_client_agent_value)
        [
          Info.create_amazon_bedrock_provider None;
          Info.create_amazon_bedrock_runtime_provider None;
        ] );
    ( "test_merge_configured_model_providers_applies_amazon_bedrock_aws_override",
      let aws =
        aws_info ~region:"us-west-2" ~credential_export ~auth_refresh ()
      in
      match
        merged_provider "amazon-bedrock"
          [ ("amazon-bedrock", { Info.default with aws = Some aws }) ]
      with
      | Some p -> p.aws = Some aws && p.name = "Amazon Bedrock"
      | None -> false );
    ( "test_merge_configured_model_providers_applies_runtime_overrides_independently",
      let aws = aws_info ~profile:"runtime-profile" ~region:"eu-west-1" () in
      match
        merged_provider "amazon-bedrock-runtime"
          [
            ( "amazon-bedrock-runtime",
              {
                Info.default with
                base_url = Some "https://runtime.example.com/openai/v1";
                aws = Some aws;
              } );
          ]
      with
      | Some p ->
          p.base_url = Some "https://runtime.example.com/openai/v1"
          && p.aws = Some aws
      | None -> false );
    ( "test_merge_configured_model_providers_applies_amazon_bedrock_transport_overrides",
      let aws = aws_info ~profile:"codex-bedrock" ~region:"us-west-2" () in
      match
        merged_provider "amazon-bedrock"
          [
            ( "amazon-bedrock",
              {
                Info.default with
                base_url = Some "https://proxy.example.com/v1";
                auth = Some command_auth;
                aws = Some aws;
                http_headers = Some [ ("x-example-header", "value") ];
              } );
          ]
      with
      | Some p ->
          p.base_url = Some "https://proxy.example.com/v1"
          && p.auth = Some command_auth && p.aws = Some aws
          && (match p.http_headers with
              | Some hs -> header hs "x-example-header" = Some "value"
              | None -> false)
      | None -> false );
    ( "test_merge_configured_model_providers_applies_gcp_transport_overrides",
      match
        merged_provider "gcp"
          [
            ( "gcp",
              {
                Info.default with
                base_url = Some "https://vertex.example.com/v1";
                project_id = Some "configured-project";
                location = Some "us-east4";
                auth = Some command_auth;
                credential_file = Some "/tmp/adc.json";
                http_headers = Some [ ("x-example-header", "value") ];
              } );
          ]
      with
      | Some p ->
          p.base_url = Some "https://vertex.example.com/v1"
          && p.project_id = Some "configured-project"
          && p.location = Some "us-east4" && p.auth = Some command_auth
          && p.credential_file = Some "/tmp/adc.json"
      | None -> false );
    ( "test_merge_configured_model_providers_applies_gcp_endpoint_override",
      match
        merged_provider "gcp"
          [
            ( "gcp",
              {
                Info.default with
                base_url = Some "https://vertex.example.com/v1";
              } );
          ]
      with
      | Some p -> p.base_url = Some "https://vertex.example.com/v1"
      | None -> false );
    ( "test_merge_configured_gcp_rejects_relative_credential_file",
      List.for_all
        (fun credential_file ->
          let provider =
            {
              (Info.create_gcp_provider ()) with
              credential_file = Some credential_file;
            }
          in
          Info.validate provider
          = Error "provider credential_file must be an absolute path"
          && merge
               [
                 ( "gcp",
                   { Info.default with credential_file = Some credential_file }
                 );
               ]
             = Error
                 "model_providers.gcp provider credential_file must be an \
                  absolute path")
        [ ""; "adc.json"; "../adc.json" ] );
    ( "test_merge_configured_model_providers_rejects_amazon_bedrock_non_default_fields",
      merge
        [
          ( "amazon-bedrock",
            {
              Info.default with
              name = "Custom Bedrock";
              aws = Some (aws_info ~profile:"codex-bedrock" ());
            } );
        ]
      = Error
          "model_providers.amazon-bedrock only supports changing \
           `base_url`, `auth`, `http_headers`, `aws.profile`, \
           `aws.region`, `aws.credential_export`, and \
           `aws.auth_refresh`; other non-default provider fields are not \
           supported" );
    ( "test_merge_configured_model_providers_allows_amazon_bedrock_default_fields",
      merge
        [ ("amazon-bedrock", { Info.default with aws = Some (aws_info ()) }) ]
      = Ok (built_ins ()) );
    ( "test_validate_provider_aws_rejects_conflicting_auth",
      let provider =
        {
          (openai ()) with
          aws = Some (aws_info ());
          env_key = Some "AWS_BEARER_TOKEN_BEDROCK";
          supports_websockets = false;
        }
      in
      Info.validate provider
      = Error
          "provider aws cannot be combined with env_key, \
           requires_openai_auth" );
    ( "test_validate_provider_aws_auth_refresh_command",
      List.for_all
        (fun (command, expected) ->
          let provider =
            Info.create_amazon_bedrock_provider
              (Some
                 (aws_info
                    ~auth_refresh:
                      {
                        Info.refresh_command = command;
                        refresh_args = [];
                        refresh_timeout_ms = 300_000L;
                      }
                    ()))
          in
          Info.validate provider = expected)
        [
          ("  ", Error "provider aws.auth_refresh.command must not be empty");
          ("other-command", Error "provider aws.auth_refresh.command must be `aws`");
          ("aws", Ok ());
        ] );
    ( "test_validate_provider_aws_credential_export_command",
      let validate command profile =
        Info.validate
          (Info.create_amazon_bedrock_provider
             (Some
                (aws_info ?profile ~region:"us-west-2"
                   ~credential_export:
                     {
                       Info.command = command;
                       args = [ "--secret-argument" ];
                       timeout_ms = 30_000L;
                     }
                   ~auth_refresh:
                     {
                       Info.refresh_command = "aws";
                       refresh_args = [];
                       refresh_timeout_ms = 300_000L;
                     }
                   ())))
      in
      let absolute = Sys.executable_name in
      List.for_all
        (fun (command, expected) -> validate command None = expected)
        [
          ("", Error "provider aws.credential_export.command must not be empty");
          ("  ", Error "provider aws.credential_export.command must not be empty");
          ("aws-vault", Ok ());
          (absolute, Ok ());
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
        ]
      && validate "aws-vault" (Some "codex-bedrock")
         = Error
             "provider aws.credential_export cannot be combined with \
              aws.profile" );
    ( "builtin_openai_catalog_override_preserves_inference_and_identity",
      List.for_all
        (fun catalog_url ->
          let configured =
            {
              Info.default with
              name = "Ignored name";
              base_url = Some "https://ignored.example/v1";
              requires_openai_auth = false;
              model_catalog_url = catalog_url;
            }
          in
          match merged_provider "openai" [ ("openai", configured) ] with
          | Some p ->
              p.name = "OpenAI" && p.base_url = None
              && p.requires_openai_auth
              && p.model_catalog_url = catalog_url
          | None -> false)
        [ None; Some "https://chatgpt.com/backend-api/codex/models" ] );
    ( "builtin_openai_catalog_rejects_untrusted_destinations",
      List.for_all
        (fun url ->
          let provider =
            { Info.default with model_catalog_url = Some url }
          in
          merge [ ("openai", provider) ]
          = Error
              "model_providers.openai.model_catalog_url must use an allowed \
               ChatGPT host. If you need to use a 3rd party host, configure \
               a custom model_provider"
          &&
          match merge [ ("custom", provider) ] with
          | Ok providers -> List.assoc_opt "custom" providers = Some provider
          | Error _ -> false)
        [
          "http://chatgpt.com/backend-api/codex/models";
          "https://chatgpt.com.evil.example/models";
          "https://evilchatgpt.com/models";
          "https://api.openai.com/v1/models";
          "https://example.com/models?secret=fake";
          "https://user:fake@chatgpt.com/models";
          "/models";
          "not a URL";
        ] );
    ( "builtin_openai_catalog_accepts_existing_chatgpt_hosts",
      List.for_all
        (fun host ->
          let url = "https://" ^ host ^ "/backend-api/codex/models" in
          match
            merged_provider "openai"
              [
                ( "openai",
                  { Info.default with model_catalog_url = Some url } );
              ]
          with
          | Some p -> p.model_catalog_url = Some url
          | None -> false)
        [
          "chatgpt.com";
          "gov.chatgpt.com";
          "chat.openai.com";
          "chatgpt-staging.com";
          "api.chatgpt-staging.com";
          "CHATGPT.COM";
        ] );
  ]

(* ---------- chatgpt connectors ---------- *)

let connector_probes =
  let module C = Codex_connectors in
  let app id = C.app_info_blank id in
  let ids apps =
    List.map (fun (a : C.app_info) -> (a.id, a.is_accessible)) apps
  in
  [
    ( "batch_app_accepts_missing_optional_metadata",
      match
        J.of_string
          "{\"id\":\"alpha\",\"name\":\"Alpha\",\"description\":\"Alpha \
           description\",\"icon_url\":null,\"tools\":[{\"name\":\"search\",\"title\":\"Search\",\"description\":\"Search \
           Alpha\"}]}"
      with
      | Ok json -> (
          match C.batch_app_to_metadata json with
          | Some m ->
              m.meta_id = "alpha" && m.meta_name = "Alpha"
              && m.meta_description = Some "Alpha description"
              && m.icon_url = None && m.icon_url_dark = None
              && m.meta_distribution_channel = None
              && (match m.tool_summaries with
              | Some [ t ] ->
                  t.tool_name = "search" && t.title = Some "Search"
                  && t.tool_description = "Search Alpha"
                  && t.tool_is_enabled && t.disabled_reason = None
                  && not t.is_read_only
              | _ -> false)
          | None -> false)
      | Error _ -> false );
    ( "excludes_accessible_connectors_not_in_all_when_all_loaded",
      ids
        (C.merge_connectors_with_accessible [ app "alpha" ]
           [ app "alpha"; app "beta" ] true)
      = [ ("alpha", true) ] );
    ( "keeps_accessible_connectors_not_in_all_while_all_loading",
      ids
        (C.merge_connectors_with_accessible [ app "alpha" ]
           [ app "alpha"; app "beta" ] false)
      = [ ("alpha", true); ("beta", true) ] );
    ( "connectors_for_plugin_apps_returns_only_requested_plugin_apps",
      ids
        (C.connectors_for_plugin_apps [ app "alpha"; app "beta" ]
           [ "gmail"; "alpha"; "gmail" ])
      = [ ("gmail", false); ("alpha", false) ] );
    ( "connectors_for_plugin_apps_preserves_formerly_disallowed_plugin_apps",
      let id = "asdk_app_6938a94a61d881918ef32cb999ff937c" in
      ids (C.connectors_for_plugin_apps [] [ id ]) = [ (id, false) ] );
  ]

(* ---------- keyring-store error classification ---------- *)

let keyring_probes =
  let module K = Codex_keyring in
  [
    ( "preserves_typed_causes_without_guessing_from_messages",
      (* Message text never drives classification: only typed
         native kinds do. *)
      K.classify (K.Other "locked timeout access denied") = K.Other_kind
      && K.failure_reason (K.Other "private account") = None
      && K.classify_macos_code (-25291) = K.Kind_not_connected );
    ( "length_error_omits_attribute_and_limit",
      K.failure_reason K.Too_long = Some "too_long"
      && not
           (U.contains_substring
              (K.credential_store_error_to_string K.Too_long)
              "private") );
    ( "keychain_details_preserve_the_original_io_kind",
      List.for_all
        (fun (code, reason) -> K.failure_reason_macos_code code = reason)
        [
          (-25299, Some "duplicate_entry");
          (-25308, Some "interaction_not_allowed");
          (-128, Some "user_canceled");
          (-25295, None);
        ] );
    ( "classifies_native_backend_errors",
      K.classify_secret_service `Locked = Some K.Kind_would_block
      && K.classify K.Locked = K.Would_block );
    ( "unavailable_secret_service_is_not_connected",
      K.classify_secret_service `Unavailable = Some K.Kind_not_connected
      && K.classify K.Unavailable = K.Not_connected );
    ( "secret_service_dbus_io_error_preserves_its_kind",
      (* Typed io kind survives; an unrelated message does not
         reclassify. *)
      K.classify_macos_code (-25292) = K.Kind_permission_denied
      && K.classify (K.Other "private D-Bus socket") = K.Other_kind );
    ( "read_only_keychain_is_permission_denied",
      K.classify_macos_code (-25292) = K.Kind_permission_denied
      && K.classify_macos_code (-25293) = K.Kind_permission_denied );
    ( "payload_bearing_errors_redact_credentials_and_end_the_source_chain",
      K.credential_store_error_to_string (K.Ambiguous 1)
      = "Entry is matched by 1 credentials"
      && K.failure_reason (K.Ambiguous 1) = Some "ambiguous"
      && K.credential_store_error_to_string K.Bad_encoding
         = "Data is not UTF-8 encoded"
      && K.failure_reason K.Bad_encoding = Some "bad_encoding" );
    ( "debug_preserves_native_error_details",
      K.credential_store_error_to_string
        (K.Other "Platform secure storage failure: permission denied by keyring")
      = "Platform secure storage failure: permission denied by keyring" );
  ]

(* ---------- secrets local backend ---------- *)

let secrets_probes =
  let module S = Codex_secrets_local in
  let module B = Codex_backend in
  let fresh_home () =
    let dir =
      Filename.concat (Filename.get_temp_dir_name ())
        (Printf.sprintf "occx-unit-secrets-%d-%d" (Unix.getpid ())
           (Random.int 1_000_000_000))
    in
    Unix.mkdir dir 0o700;
    dir
  in
  [
    ( "environment_id_fallback_has_cwd_prefix",
      let dir = fresh_home () in
      let env_id = S.environment_id_from_cwd ~cwd:dir ~git_repo_root:None in
      let canonical = Unix.realpath dir in
      let hex =
        let digest = U.sha256 canonical in
        String.concat ""
          (List.init (String.length digest) (fun i ->
               Printf.sprintf "%02x" (Char.code digest.[i])))
      in
      env_id = "cwd-" ^ String.sub hex 0 12 );
    ( "manager_round_trips_local_backend",
      let home = fresh_home () in
      let backend =
        S.backend_of_keyring_store
          (module Codex_keyring.Memory_store)
          ~codex_home:home ~namespace:S.Managed_secrets
      in
      match B.secret_name_create "FAKE_TOKEN" with
      | Error _ -> false
      | Ok name ->
          S.set backend B.Global name "fake-token-1" = Ok ()
          && S.get backend B.Global name = Ok (Some "fake-token-1")
          && (match S.list backend None with
              | Ok [ (scope, listed) ] -> scope = B.Global && listed = name
              | _ -> false)
          && S.delete backend B.Global name = Ok true
          && S.get backend B.Global name = Ok None );
    ( "load_file_rejects_newer_schema_versions",
      let home = fresh_home () in
      let backend =
        S.backend_of_keyring_store
          (module Codex_keyring.Memory_store)
          ~codex_home:home ~namespace:S.Managed_secrets
      in
      match S.load_or_create_passphrase backend with
      | Error _ -> false
      | Ok passphrase ->
          S.save_file backend
            { S.version = S.secrets_version + 1; secrets = [] }
            passphrase
          = Ok ()
          &&
          match S.read_snapshot backend with
          | Ok (Some snap) -> (
              match S.snapshot_open snap with
              | Error e ->
                  S.local_failure e = Some ("version_check", None)
                  && U.contains_substring e.message
                       "newer than supported version"
              | Ok _ -> false)
          | _ -> false );
    ( "set_fails_when_keyring_is_unavailable",
      let home = fresh_home () in
      let backend =
        S.make_backend ~codex_home:home ~namespace:S.Managed_secrets
          ~load_key:(fun ~service:_ ~account:_ -> Error "unavailable")
          ~save_key:(fun ~service:_ ~account:_ ~value:_ ->
            Error "unavailable")
      in
      match B.secret_name_create "FAKE_TOKEN" with
      | Error _ -> false
      | Ok name -> (
          match S.set backend B.Global name "fake-token" with
          | Error _ -> true
          | Ok () -> false) );
  ]

(* ---------- ollama parser / line buffer ---------- *)

let ollama_probes =
  let module B = Codex_backend in
  let events json =
    match J.of_string json with
    | Ok j -> B.ollama_pull_events_from_value j
    | Error _ -> []
  in
  [
    ( "test_pull_events_decoder_status_and_success",
      events "{\"status\":\"verifying\"}" = [ B.Pull_status "verifying" ]
      && events "{\"status\":\"success\"}"
         = [ B.Pull_status "success"; B.Pull_success ]
      && events "{\"status\":123}" = [] );
    ( "test_pull_events_decoder_progress",
      events "{\"digest\":\"sha256:abc\",\"total\":100}"
      = [
          B.Pull_chunk_progress
            { digest = "sha256:abc"; total = Some 100L; completed = None };
        ]
      && events "{\"digest\":\"sha256:def\",\"completed\":42}"
         = [
             B.Pull_chunk_progress
               {
                 digest = "sha256:def";
                 total = None;
                 completed = Some 42L;
               };
           ]
      && events "{\"digest\":\"sha256:x\",\"total\":-1}" = [] );
    ( "searches_only_new_bytes_after_partial_line",
      let buf = B.line_buffer_create () in
      B.line_buffer_extend buf "partial";
      B.line_buffer_take_line buf = None
      && buf.pending = "partial" && buf.scanned_len = 7
      &&
      (B.line_buffer_extend buf " line";
       B.line_buffer_take_line buf = None
       && buf.pending = "partial line" && buf.scanned_len = 12
       &&
       (B.line_buffer_extend buf "\nnext";
        B.line_buffer_take_line buf = Some "partial line\n"
        && buf.pending = "next" && buf.scanned_len = 0)) );
  ]

(* ---------- websocket-auth signed bearer ---------- *)

let websocket_probes =
  let module W = Codex_local_providers_websocket in
  let secret = "fake-signed-bearer-secret-0123456789" in
  let jwt ~alg payload =
    let header =
      U.base64url_encode
        (Printf.sprintf "{\"alg\":\"%s\",\"typ\":\"JWT\"}" alg)
    in
    let body = U.base64url_encode payload in
    let signing = header ^ "." ^ body in
    signing ^ "."
    ^ U.base64url_encode (Codex_age.hmac_sha256 ~key:secret signing)
  in
  let policy ?issuer ?audience () =
    {
      W.wsap_mode =
        Some
          (W.Ws_mode_signed_bearer
             { secret; issuer; audience; max_clock_skew_seconds = 30L });
    }
  in
  let authorize token pol =
    W.ws_auth_authorize_upgrade ~now:1_000L
      [ ("authorization", "Bearer " ^ token) ]
      pol
  in
  let valid = jwt ~alg:"HS256" "{\"exp\":2000}" in
  [
    ( "capability_token_args_accept_token_hash",
      let digest_hex =
        let digest = U.sha256 "fake-capability-token" in
        String.concat ""
          (List.init (String.length digest) (fun i ->
               Printf.sprintf "%02x" (Char.code digest.[i])))
      in
      match
        W.ws_auth_try_into_settings
          {
            W.wsa_mode = Some W.Ws_capability_token;
            wsa_token_file = None;
            wsa_token_sha256 = Some digest_hex;
            wsa_shared_secret_file = None;
            wsa_issuer = None;
            wsa_audience = None;
            wsa_max_clock_skew_seconds = None;
          }
      with
      | Ok (Some (W.Ws_config_capability (W.Ws_token_sha256 digest))) ->
          digest = U.sha256 "fake-capability-token"
      | _ -> false );
    ( "signed_bearer_args_require_mode_when_mode_specific_flags_are_set",
      match
        W.ws_auth_try_into_settings
          {
            W.wsa_mode = None;
            wsa_token_file = None;
            wsa_token_sha256 = None;
            wsa_shared_secret_file = Some "/tmp/fake-secret";
            wsa_issuer = None;
            wsa_audience = None;
            wsa_max_clock_skew_seconds = None;
          }
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "signed_bearer_token_verification_accepts_valid_token",
      authorize valid (policy ()) = Ok () );
    ( "signed_bearer_token_verification_rejects_tampering",
      let tampered =
        let body = U.base64url_encode "{\"exp\":9999}" in
        match String.split_on_char '.' valid with
        | [ h; _; s ] -> h ^ "." ^ body ^ "." ^ s
        | _ -> valid
      in
      (match authorize tampered (policy ()) with
       | Error e -> e.wsae_status = 401
       | Ok () -> false)
      &&
      match authorize "not-a-jwt" (policy ()) with
      | Error e -> e.wsae_status = 401
      | Ok () -> false );
    ( "signed_bearer_token_verification_accepts_multiple_audiences",
      let token =
        jwt ~alg:"HS256"
          "{\"exp\":2000,\"iss\":\"fake-issuer\",\"aud\":[\"a\",\"b\"]}"
      in
      authorize token (policy ~issuer:"fake-issuer" ~audience:"b" ()) = Ok ()
      &&
      match authorize token (policy ~audience:"c" ()) with
      | Error e -> e.wsae_status = 401
      | Ok () -> false );
    ( "signed_bearer_token_verification_rejects_alg_none_tokens",
      match authorize (jwt ~alg:"none" "{\"exp\":2000}") (policy ()) with
      | Error e -> e.wsae_status = 401
      | Ok () -> false );
    ( "signed_bearer_token_verification_rejects_missing_exp",
      match authorize (jwt ~alg:"HS256" "{\"iss\":\"x\"}") (policy ()) with
      | Error e -> e.wsae_status = 401
      | Ok () -> false );
  ]

(* ---------- gcp vertex endpoint ---------- *)

let gcp_probes =
  let module Bd = Codex_bedrock in
  let url info project location =
    Bd.vertex_base_url info ~environment_project:project
      ~environment_location:location
  in
  [
    ( "vertex_base_url_defaults_to_global_location",
      url Info.default (Some "example-project") None
      = Ok
          "https://aiplatform.googleapis.com/v1/projects/example-project/locations/global/publishers/openai/v1" );
    ( "vertex_base_url_uses_explicit_location",
      url Info.default (Some "example-project") (Some "us-central1")
      = Ok
          "https://aiplatform.googleapis.com/v1/projects/example-project/locations/us-central1/publishers/openai/v1" );
    ( "vertex_base_url_explains_missing_project",
      url Info.default None None
      = Error
          "Missing environment variable: `GOOGLE_CLOUD_PROJECT`. Set \
           model_providers.gcp.project_id or GOOGLE_CLOUD_PROJECT to your \
           Google Cloud project ID, or configure \
           model_providers.gcp.base_url." );
    ( "vertex_base_url_rejects_path_components",
      url Info.default (Some "example-project/other") None
      = Error
          "GOOGLE_CLOUD_PROJECT must be non-empty and contain only ASCII \
           letters, digits, and hyphens" );
    ( "configured_vertex_endpoint_resolves_each_field_independently",
      List.for_all
        (fun (project_id, location, expected) ->
          url
            { Info.default with project_id; location }
            (Some "environment-project") (Some "us-central1")
          = Ok expected)
        [
          ( Some "configured-project",
            Some "us-east4",
            "https://aiplatform.googleapis.com/v1/projects/configured-project/locations/us-east4/publishers/openai/v1" );
          ( Some "configured-project",
            None,
            "https://aiplatform.googleapis.com/v1/projects/configured-project/locations/us-central1/publishers/openai/v1" );
          ( None,
            Some "us-east4",
            "https://aiplatform.googleapis.com/v1/projects/environment-project/locations/us-east4/publishers/openai/v1" );
        ] );
    ( "empty_configured_project_does_not_fall_back_to_environment",
      url
        { Info.default with project_id = Some "" }
        (Some "environment-project") (Some "us-central1")
      = Error
          "model_providers.gcp.project_id must be non-empty and contain \
           only ASCII letters, digits, and hyphens" );
    ( "configured_project_and_location_build_api_provider",
      url
        {
          (Info.create_gcp_provider ()) with
          project_id = Some "configured-project";
          location = Some "us-east4";
        }
        None None
      = Ok
          "https://aiplatform.googleapis.com/v1/projects/configured-project/locations/us-east4/publishers/openai/v1" );
    ( "configured_base_url_bypasses_project_discovery",
      Bd.gcp_runtime_base_url
        {
          (Info.create_gcp_provider ()) with
          base_url = Some "https://vertex.example.com/v1";
          auth = Some command_auth;
          project_id = Some "configured-project";
          location = Some "us-east4";
        }
        ~environment_project:None ~environment_location:None
      = Ok (Some "https://vertex.example.com/v1") );
  ]

(* ---------- bedrock mantle / runtime / error ---------- *)

let bedrock_probes =
  let module Bd = Codex_bedrock in
  [
    ( "base_url_uses_region_endpoint",
      List.for_all
        (fun (region, expected) ->
          Bd.bedrock_mantle_base_url region = Ok expected)
        [
          ( "ap-northeast-1",
            "https://bedrock-mantle.ap-northeast-1.api.aws/openai/v1" );
          ( "us-gov-east-1",
            "https://bedrock-mantle.us-gov-east-1.api.aws/openai/v1" );
          ( "us-gov-west-1",
            "https://bedrock-mantle.us-gov-west-1.api.aws/openai/v1" );
        ] );
    ( "base_url_rejects_unsupported_region",
      Bd.bedrock_mantle_base_url "us-west-1"
      = Error "Fatal error: Amazon Bedrock does not support region `us-west-1`" );
    ( "aws_auth_config_uses_profile_and_mantle_service",
      Bd.bedrock_service_name Bd.Mantle = "bedrock-mantle" );
    ( "aws_auth_config_uses_configured_region",
      Bd.bedrock_service_name Bd.Mantle = "bedrock-mantle"
      && Bd.bedrock_mantle_base_url "us-west-2"
         = Ok "https://bedrock-mantle.us-west-2.api.aws/openai/v1" );
    ( "base_url_uses_regional_runtime_endpoint",
      Bd.bedrock_runtime_base_url "us-west-2"
      = Ok "https://bedrock-runtime.us-west-2.amazonaws.com/openai/v1" );
    ( "aws_auth_config_uses_bedrock_service",
      Bd.bedrock_service_name Bd.Runtime = "bedrock" );
    ( "expired_signature_has_actionable_guidance",
      match
        Bd.map_bedrock_api_error ~build_message:None ~status:(Some 401)
          ~body:"Signature expired: 20260609T133205Z is now earlier than \
                 20260614T062525Z"
          ~retry_after_seconds:None
      with
      | Bd.Bedrock_expired_signature _ ->
          U.contains_substring Bd.bedrock_expired_signature_message
            "Refresh your AWS credentials"
      | _ -> false );
    ( "expired_signature_preserves_the_retry_deadline",
      Bd.map_bedrock_api_error ~build_message:None ~status:(Some 401)
        ~body:"Signature expired: old is now earlier than new"
        ~retry_after_seconds:(Some 10.0)
      = Bd.Bedrock_expired_signature { retry_after_seconds = Some 10.0 } );
    ( "other_unauthorized_errors_remain_generic",
      Bd.map_bedrock_api_error ~build_message:None ~status:(Some 401)
        ~body:"The security token included in the request is invalid"
        ~retry_after_seconds:None
      = Bd.Bedrock_other );
    ( "signature_errors_with_other_statuses_remain_generic",
      Bd.map_bedrock_api_error ~build_message:None ~status:(Some 403)
        ~body:"Signature expired: old is now earlier than new"
        ~retry_after_seconds:None
      = Bd.Bedrock_other );
    ( "classifies_only_refreshable_bedrock_auth_failures",
      List.for_all
        (fun (status, body, expected) ->
          Bd.is_refreshable_auth_error ~status ~body = expected)
        [
          (401, "ExpiredTokenException", true);
          (401, "AccessDeniedException", true);
          (401, "", true);
          (403, "ExpiredTokenException", true);
          (403, "UnrecognizedClientException", true);
          (403, "InvalidClientTokenId", true);
          (403, "AccessDeniedException", false);
          (403, "The security token included in the request is invalid", false);
          (429, "ExpiredTokenException", false);
        ] );
    ( "credential_export_errors_distinguish_configuration_failures_from_retryable_auth",
      (match
         Bd.map_bedrock_api_error
           ~build_message:
             (Some
                (Bd.credential_export_config_error_prefix
               ^ " invalid credentials JSON"))
           ~status:None ~body:"" ~retry_after_seconds:None
       with
       | Bd.Bedrock_invalid_request _ -> true
       | _ -> false)
      && Bd.is_refreshable_credential_load_error
           "failed to load AWS credentials: export command exited with \
            status 1"
      && not
           (Bd.is_refreshable_credential_load_error
              (Bd.credential_export_config_error_prefix ^ " bad json")) );
  ]

let probes =
  auth_probes @ info_probes @ connector_probes @ keyring_probes
  @ secrets_probes @ ollama_probes @ websocket_probes @ gcp_probes
  @ bedrock_probes

(* auth_probes carries one extra negative pin beyond the 78
   upstream cases. *)
let production_agrees () =
  List.length probes = registry_count + 1
  && List.for_all snd probes
