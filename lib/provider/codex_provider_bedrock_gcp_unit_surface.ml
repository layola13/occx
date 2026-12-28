(* Provider unit-test surface, round eighteen bedrock/gcp
   registry (34 cases: amazon_bedrock/auth.rs tests 6,
   catalog.rs tests 7, mod.rs tests 9, runtime_catalog_tests
   2, gcp_tests remainder 4, provider_tests account-state 6).
   Lion four-class split: pure semantic 30 (auth-source
   precedence, region resolution, catalog shaping, account
   state, capabilities), mock IO 4 (command-auth managers over
   temp credential files), blocked 0, implementation detail 2
   arms (auth-manager identity is the shared manager value;
   unauthorized recovery refresh is the refresher refresh).
   Negative rows are permanent: a configured profile/export
   never yields to env or managed credentials, OpenAI ambient
   auth is never exposed to Bedrock, and snake_case headers
   never reach SigV4 signing.  Synthetic values only. *)

module B = Codex_bedrock
module Info = Codex_provider_info
module M = Codex_models
module Modes = Codex_auth_modes
module Runtime = Codex_provider_runtime
module Gateway = Codex_gateway_discovery
module Refresh = Codex_models_refresh

let registry_count = 34
let blocked_count = 0

let safe probe = try probe () with _ -> false

let aws ?profile ?region ?credential_export ?auth_refresh () :
    Info.model_provider_aws_auth_info =
  { profile; region; credential_export; auth_refresh }

let export_config : Info.credential_export_config =
  { command = "export-credentials"; args = []; timeout_ms = 30_000L }

let refresh_config : Info.aws_auth_refresh_config =
  { refresh_command = "aws"; refresh_args = [ "login" ];
    refresh_timeout_ms = 1_000L }

let command_auth ?(command = "token-fetcher") ?(args = [ "fetch" ])
    ?cwd () : Info.model_provider_auth_info =
  { auth_command = command; auth_args = args;
    auth_timeout_ms = Some 5_000L;
    auth_refresh_interval_ms = Some 300_000L; auth_cwd = cwd }

let managed_bearer_manager =
  Modes.auth_manager_create ~mode:Modes.Ephemeral
    (Some
       (Modes.Bedrock_api_key_auth
          { Codex_auth.api_key = "managed-bedrock-api-key";
            region = "us-east-1" }))

let managed_keys_manager =
  Modes.auth_manager_create ~mode:Modes.Ephemeral
    (Some
       (Modes.Bedrock_access_keys_auth
          { Codex_auth.access_key_id = "managed-access-key-id";
            secret_access_key = "managed-secret-access-key";
            session_token = None }))

let env_of names name =
  if List.mem name names then Some "configured" else None

let no_env _ = None

let bedrock_provider ?(getenv = no_env) info ~auth_manager =
  B.bedrock_provider_create ~getenv info ~auth_manager

let account_state_is state account requires =
  state
  = Ok
      { Runtime.typed_account = account;
        typed_requires_openai_auth = requires }

let bundled slug =
  match B.bundled_openai_model slug with
  | Some model -> model
  | None -> failwith ("bundled " ^ slug)

(* ---------- amazon_bedrock/auth.rs ---------- *)

let probe_auth_source_precedence () =
  let plain = Info.create_amazon_bedrock_provider None in
  let profile_provider =
    Info.create_amazon_bedrock_provider
      (Some (aws ~profile:"configured-profile" ~region:"us-west-2" ()))
  in
  let export_provider =
    Info.create_amazon_bedrock_provider
      (Some
         (aws ~region:"us-west-2" ~credential_export:export_config ()))
  in
  let bearer = Modes.auth_manager_cached managed_bearer_manager in
  let keys = Modes.auth_manager_cached managed_keys_manager in
  let cases =
    [
      ( export_provider, bearer,
        [ "AWS_BEARER_TOKEN_BEDROCK"; "AWS_ACCESS_KEY_ID";
          "AWS_SECRET_ACCESS_KEY" ],
        B.Credential_export );
      (export_provider, keys, [ "AWS_BEARER_TOKEN_BEDROCK" ],
       B.Credential_export);
      ( profile_provider, bearer,
        [ "AWS_BEARER_TOKEN_BEDROCK"; "AWS_ACCESS_KEY_ID";
          "AWS_SECRET_ACCESS_KEY" ],
        B.Configured_aws_profile );
      (plain, bearer, [ "AWS_BEARER_TOKEN_BEDROCK" ],
       B.Managed_bearer_token);
      (profile_provider, keys, [ "AWS_BEARER_TOKEN_BEDROCK" ],
       B.Configured_aws_profile);
      (plain, keys, [ "AWS_BEARER_TOKEN_BEDROCK" ], B.Managed_access_keys);
      ( plain, None,
        [ "AWS_BEARER_TOKEN_BEDROCK"; "AWS_ACCESS_KEY_ID";
          "AWS_SECRET_ACCESS_KEY" ],
        B.Env_bearer_token );
      (plain, None, [ "AWS_ACCESS_KEY_ID"; "AWS_SECRET_ACCESS_KEY" ],
       B.Env_aws_credentials);
      (plain, None, [ "AWS_ACCESS_KEY_ID" ], B.Aws_sdk);
      (plain, None, [ "AWS_PROFILE"; "AWS_REGION" ], B.Aws_sdk);
    ]
  in
  List.for_all
    (fun (info, managed_auth, vars, expected) ->
      B.bedrock_auth_source info ~managed_auth ~getenv:(env_of vars) ()
      = expected)
    cases

let probe_bearer_region_configured_and_header () =
  let getenv = function "AWS_REGION" -> Some "eu-west-1" | _ -> None in
  B.bedrock_bearer_token_region (aws ~region:" us-west-2 " ()) ~getenv ()
  = Ok "us-west-2"
  &&
  let headers =
    Runtime.bearer_auth_headers
      { Runtime.token = Some "bedrock-api-key-test"; account_id = None;
        is_fedramp_account = false }
  in
  List.assoc_opt "authorization" headers
  = Some "Bearer bedrock-api-key-test"

let probe_bearer_region_aws_region () =
  let getenv = function
    | "AWS_REGION" -> Some " eu-central-1 "
    | _ -> None
  in
  B.bedrock_bearer_token_region (aws ()) ~getenv () = Ok "eu-central-1"

let probe_bearer_region_default_region () =
  let getenv = function
    | "AWS_DEFAULT_REGION" -> Some "ap-northeast-1"
    | _ -> None
  in
  B.bedrock_bearer_token_region (aws ()) ~getenv () = Ok "ap-northeast-1"

let probe_bearer_region_missing () =
  B.bedrock_bearer_token_region (aws ()) ~getenv:no_env ()
  = Error
      "Fatal error: Amazon Bedrock bearer token auth requires \
       `model_providers.amazon-bedrock.aws.region`, `AWS_REGION`, or \
       `AWS_DEFAULT_REGION`"

let probe_mantle_strips_snake_case_headers () =
  let headers =
    B.remove_headers_not_preserved_by_bedrock_mantle
      [
        ("session_id", "019dae79-15c3-70c3-8736-3219b8602b37");
        ("thread_id", "019dae79-15c3-70c3-8736-3219b8602b37");
        ("future_identity_header", "019dae79-15c3-70c3-8736-3219b8602b37");
        ("x-client-request-id", "request-id");
      ]
  in
  headers = [ ("x-client-request-id", "request-id") ]

(* ---------- amazon_bedrock/catalog.rs ---------- *)

let catalog_slugs models =
  List.map (fun (model : M.model_info) -> model.slug) models

let probe_catalog_priority_order () =
  catalog_slugs (B.bedrock_static_model_catalog ())
  = [
      "openai.gpt-6.3-astra"; "openai.gpt-6.2-sol";
      "openai.gpt-6.2-astra"; "openai.gpt-6.1-terra";
      "openai.gpt-6.1-sol"; "openai.gpt-6-astra"; "openai.gpt-6-sol";
      "openai.gpt-6-luna"; "openai.gpt-5.6-sol"; "openai.gpt-5.6-terra";
      "openai.gpt-5.6-luna"; "openai.gpt-5.5";
    ]

let probe_catalog_context_windows () =
  let rows =
    List.map
      (fun (model : M.model_info) ->
        ( model.slug, model.context_window, model.max_context_window,
          model.web_search_tool_type ))
      (B.bedrock_static_model_catalog ())
  in
  let w slug context max_context =
    (slug, Some context, Some max_context, M.Web_search_text)
  in
  rows
  = [
      w "openai.gpt-6.3-astra" 272_000L 872_000L;
      w "openai.gpt-6.2-sol" 500_000L 872_000L;
      w "openai.gpt-6.2-astra" 272_000L 872_000L;
      w "openai.gpt-6.1-terra" 500_000L 872_000L;
      w "openai.gpt-6.1-sol" 500_000L 872_000L;
      w "openai.gpt-6-astra" 272_000L 872_000L;
      w "openai.gpt-6-sol" 272_000L 872_000L;
      w "openai.gpt-6-luna" 272_000L 872_000L;
      w "openai.gpt-5.6-sol" 272_000L 872_000L;
      w "openai.gpt-5.6-terra" 272_000L 872_000L;
      w "openai.gpt-5.6-luna" 272_000L 872_000L;
      w "openai.gpt-5.5" 272_000L 272_000L;
    ]

let probe_configured_catalog_normalize () =
  let models =
    List.map
      (fun version ->
        { (bundled "gpt-5.5") with
          M.multi_agent_version = version;
          default_reasoning_level = Some M.Persistent })
      [ Some "v2"; Some "v1"; Some "disabled"; None ]
  in
  let expected =
    List.map
      (fun (model : M.model_info) ->
        { model with
          M.web_search_tool_type = M.Web_search_text;
          default_reasoning_level = None })
      models
  in
  B.normalize_bedrock_catalog models = expected

let probe_catalog_no_nux_or_upgrade () =
  List.for_all
    (fun (model : M.model_info) ->
      model.availability_nux = None && model.upgrade = None)
    (B.bedrock_static_model_catalog ())

let probe_catalog_visible () =
  List.for_all
    (fun (model : M.model_info) -> model.visibility = M.List)
    (B.bedrock_static_model_catalog ())

let probe_catalog_preserves_source_metadata () =
  let catalog = B.bedrock_static_model_catalog () in
  let entries =
    [
      ("gpt-6.3-astra", "openai.gpt-6.3-astra", "GPT-6.3 Astra", 0);
      ("gpt-6.2-sol", "openai.gpt-6.2-sol", "GPT-6.2 Sol", 1);
      ("gpt-6.2-astra", "openai.gpt-6.2-astra", "GPT-6.2 Astra", 2);
      ("gpt-6.1-sol", "openai.gpt-6.1-sol", "GPT-6.1 Sol", 4);
      ("gpt-6.1-terra", "openai.gpt-6.1-terra", "GPT-6.1 Terra", 3);
      ("gpt-6-sol", "openai.gpt-6-sol", "GPT-6 Sol", 6);
      ("gpt-6-luna", "openai.gpt-6-luna", "GPT-6 Luna", 7);
      ("gpt-5.6-sol", "openai.gpt-5.6-sol", "GPT-5.6 Sol", 8);
      ("gpt-5.6-terra", "openai.gpt-5.6-terra", "GPT-5.6 Terra", 9);
      ("gpt-5.6-luna", "openai.gpt-5.6-luna", "GPT-5.6 Luna", 10);
      ("gpt-6-astra", "openai.gpt-6-astra", "GPT-6-Astra", 5);
      ("gpt-5.5", "openai.gpt-5.5", "GPT-5.5", 11);
    ]
  in
  List.for_all
    (fun (openai_slug, slug, display_name, priority) ->
      let expected = bundled openai_slug in
      let expected =
        if slug = "openai.gpt-5.5" then
          { expected with
            M.context_window = Some 272_000L;
            max_context_window = Some 272_000L }
        else expected
      in
      let expected =
        if slug = "openai.gpt-6.3-astra" then
          { expected with
            M.input_modalities = [ M.Text; M.Image ];
            supported_reasoning_levels =
              List.filter
                (fun (level : M.reasoning_effort_preset) ->
                  level.effort <> M.Persistent)
                expected.supported_reasoning_levels }
        else expected
      in
      let expected =
        { expected with
          M.slug;
          display_name;
          priority;
          visibility = M.List;
          availability_nux = None;
          upgrade = None;
          use_responses_lite = false;
          additional_speed_tiers = [];
          service_tiers =
            (if
               List.mem slug
                 [ "openai.gpt-6-astra"; "openai.gpt-6.1-sol";
                   "openai.gpt-6.2-astra" ]
             then [ B.bedrock_ultrafast_tier ]
             else []);
          default_service_tier = None;
          web_search_tool_type = M.Web_search_text }
      in
      M.find_model catalog slug = Some expected)
    entries

let probe_catalog_no_priority_or_default_tiers () =
  List.for_all
    (fun (model : M.model_info) ->
      model.additional_speed_tiers = []
      && model.default_service_tier = None
      && B.model_service_tier_for_request model (Some "priority") = None
      && B.model_service_tier_for_request model (Some "default") = None)
    (B.bedrock_static_model_catalog ())

(* ---------- amazon_bedrock/mod.rs ---------- *)

let probe_api_provider_configured_region_endpoint () =
  let info = Info.create_amazon_bedrock_provider None in
  let base_url =
    match B.bedrock_mantle_base_url "eu-central-1" with
    | Ok url -> url
    | Error _ -> ""
  in
  let provider = Runtime.resolve_api_provider
      { info with Info.base_url = Some base_url }
      ~auth_mode:None ~uses_fedramp_api_key:false
  in
  provider.Codex_retry.base_url
  = "https://bedrock-mantle.eu-central-1.api.aws/openai/v1"

let command_bedrock_info base_url =
  { (Info.create_amazon_bedrock_provider None) with
    Info.base_url; auth = Some (command_auth ()) }

let probe_command_auth_base_urls () =
  let info =
    { (command_bedrock_info (Some "https://proxy.example.com/v1")) with
      Info.aws =
        Some
          (aws ~profile:"aws-profile-that-should-not-be-loaded"
             ~region:"us-west-2" ~auth_refresh:refresh_config ()) }
  in
  let provider = bedrock_provider info ~auth_manager:None in
  B.bedrock_provider_runtime_base_url provider
  = Ok (Some "https://proxy.example.com/v1")
  && (match B.bedrock_provider_auth_manager provider with
      | Some manager -> Modes.auth_manager_has_external_auth manager
      | None -> false)
  && account_state_is (B.bedrock_provider_account_state provider)
       (Some
          (Runtime.Account_amazon_bedrock
             { uses_codex_managed_credentials = false }))
       false
  &&
  let regional =
    { (command_bedrock_info None) with
      Info.aws = Some (aws ~region:"us-west-2" ()) }
  in
  B.bedrock_provider_runtime_base_url
    (bedrock_provider regional ~auth_manager:None)
  = Ok (Some "https://bedrock-mantle.us-west-2.api.aws/openai/v1")

let probe_configured_profile_precedence () =
  let aws_config =
    aws ~region:"us-west-2" ~auth_refresh:refresh_config ()
  in
  let provider =
    bedrock_provider
      (Info.create_amazon_bedrock_provider (Some aws_config))
      ~auth_manager:(Some managed_bearer_manager)
  in
  (match B.bedrock_provider_auth_manager provider with
   | Some manager -> manager == managed_bearer_manager
   | None -> false)
  && B.bedrock_provider_auth provider
     = Modes.auth_manager_cached managed_bearer_manager
  && account_state_is (B.bedrock_provider_account_state provider)
       (Some
          (Runtime.Account_amazon_bedrock
             { uses_codex_managed_credentials = true }))
       false
  && B.bedrock_provider_runtime_base_url provider
     = Ok (Some "https://bedrock-mantle.us-east-1.api.aws/openai/v1")
  && B.bedrock_provider_api_auth_headers provider
     = Ok [ ("authorization", "Bearer managed-bedrock-api-key") ]
  && not (B.bedrock_provider_uses_aws_auth_recovery provider)
  && List.for_all
       (fun manager ->
         let configured =
           bedrock_provider
             (Info.create_amazon_bedrock_provider
                (Some
                   { aws_config with
                     Info.profile = Some "configured-aws-profile" }))
             ~auth_manager:(Some manager)
         in
         B.bedrock_provider_auth_manager configured = None
         && B.bedrock_provider_auth configured = None
         && account_state_is (B.bedrock_provider_account_state configured)
              (Some
                 (Runtime.Account_amazon_bedrock
                    { uses_codex_managed_credentials = false }))
              false
         && B.bedrock_provider_runtime_base_url configured
            = Ok (Some "https://bedrock-mantle.us-west-2.api.aws/openai/v1")
         && B.bedrock_provider_api_auth_headers configured = Ok []
         && B.bedrock_provider_uses_aws_auth_recovery configured)
       [ managed_bearer_manager; managed_keys_manager ]

let probe_openai_auth_not_exposed_to_bedrock () =
  let manager =
    Modes.auth_manager_create ~mode:Modes.Ephemeral
      (Some (Modes.api_key_auth_of_key "openai-api-key"))
  in
  let provider =
    bedrock_provider (Info.create_amazon_bedrock_provider None)
      ~auth_manager:(Some manager)
  in
  B.bedrock_provider_auth_manager provider = None
  && B.bedrock_provider_auth provider = None
  && account_state_is (B.bedrock_provider_account_state provider)
       (Some
          (Runtime.Account_amazon_bedrock
             { uses_codex_managed_credentials = false }))
       false

let probe_govcloud_catalog_modes () =
  let info =
    { (Info.create_amazon_bedrock_provider None) with
      Info.base_url =
        Some "https://bedrock-mantle.us-gov-west-1.api.aws/openai/v1" }
  in
  let catalog =
    B.bedrock_provider_default_catalog
      (bedrock_provider info ~auth_manager:None)
  in
  List.map
    (fun (model : M.model_info) ->
      (model.slug, model.tool_mode, model.use_responses_lite))
    catalog
  = [
      ("openai.gpt-5.6-terra", None, false);
      ("openai.gpt-5.6-luna", None, false);
    ]

let capabilities_is provider web_search =
  B.bedrock_provider_capabilities provider
  = { Runtime.reasoning_summaries = true; image_generation = false;
      web_search; external_web_access = false;
      remote_compaction = Info.V2 }

let probe_mantle_capabilities () =
  capabilities_is
    (bedrock_provider (Info.create_amazon_bedrock_provider None)
       ~auth_manager:None)
    true

let probe_runtime_capabilities () =
  capabilities_is
    (bedrock_provider (Info.create_amazon_bedrock_runtime_provider None)
       ~auth_manager:None)
    false

let probe_runtime_managed_auth_endpoint () =
  let manager =
    Modes.auth_manager_create ~mode:Modes.Ephemeral
      (Some
         (Modes.Bedrock_api_key_auth
            { Codex_auth.api_key = "managed-bedrock-api-key";
              region = "eu-west-1" }))
  in
  B.bedrock_provider_runtime_base_url
    (bedrock_provider (Info.create_amazon_bedrock_runtime_provider None)
       ~auth_manager:(Some manager))
  = Ok (Some "https://bedrock-runtime.eu-west-1.amazonaws.com/openai/v1")

let probe_preferred_background_models () =
  B.bedrock_provider_preferred_models
    (bedrock_provider (Info.create_amazon_bedrock_provider None)
       ~auth_manager:None)
  = ("openai.gpt-5.6-luna", "openai.gpt-5.6-luna",
     "openai.gpt-5.6-terra")
  && B.bedrock_provider_preferred_models
       (bedrock_provider (Info.create_amazon_bedrock_runtime_provider None)
          ~auth_manager:None)
     = ( "global.openai.gpt-5.6-luna", "global.openai.gpt-5.6-luna",
         "global.openai.gpt-5.6-terra" )

(* ---------- runtime_catalog_tests ---------- *)

let probe_runtime_catalog_priority_order () =
  List.map
    (fun (model : M.model_info) ->
      (model.slug, model.display_name, model.priority))
    (B.bedrock_static_runtime_model_catalog ())
  = [
      ("global.openai.gpt-6.3-astra", "GPT-6.3 Astra (Global)", 0);
      ("global.openai.gpt-6.2-sol", "GPT-6.2 Sol (Global)", 1);
      ("global.openai.gpt-6.2-astra", "GPT-6.2 Astra (Global)", 2);
      ("global.openai.gpt-6.1-terra", "GPT-6.1 Terra (Global)", 3);
      ("global.openai.gpt-6.1-sol", "GPT-6.1 Sol (Global)", 4);
      ("global.openai.gpt-6-astra", "GPT-6-Astra (Global)", 5);
      ("global.openai.gpt-6-sol", "GPT-6 Sol (Global)", 6);
      ("global.openai.gpt-6-luna", "GPT-6 Luna (Global)", 7);
      ("global.openai.gpt-5.6-sol", "GPT-5.6 Sol (Global)", 8);
      ("global.openai.gpt-5.6-terra", "GPT-5.6 Terra (Global)", 9);
      ("global.openai.gpt-5.6-luna", "GPT-5.6 Luna (Global)", 10);
      ("us.openai.gpt-6.3-astra", "GPT-6.3 Astra (US cross-region)", 11);
      ("us.openai.gpt-6.2-sol", "GPT-6.2 Sol (US cross-region)", 12);
      ("us.openai.gpt-6.2-astra", "GPT-6.2 Astra (US cross-region)", 13);
      ("us.openai.gpt-6.1-terra", "GPT-6.1 Terra (US cross-region)", 14);
      ("us.openai.gpt-6.1-sol", "GPT-6.1 Sol (US cross-region)", 15);
      ("us.openai.gpt-6-astra", "GPT-6-Astra (US cross-region)", 16);
      ("us.openai.gpt-6-sol", "GPT-6 Sol (US cross-region)", 17);
      ("us.openai.gpt-6-luna", "GPT-6 Luna (US cross-region)", 18);
      ("us.openai.gpt-5.6-sol", "GPT-5.6 Sol (US cross-region)", 19);
      ("us.openai.gpt-5.6-terra", "GPT-5.6 Terra (US cross-region)", 20);
      ("us.openai.gpt-5.6-luna", "GPT-5.6 Luna (US cross-region)", 21);
    ]

let probe_runtime_profiles_inherit_capabilities () =
  let base = B.bedrock_static_model_catalog () in
  List.for_all
    (fun (profile : M.model_info) ->
      let slug =
        match String.index_opt profile.slug '.' with
        | Some i ->
            String.sub profile.slug (i + 1)
              (String.length profile.slug - i - 1)
        | None -> profile.slug
      in
      match M.find_model base slug with
      | None -> false
      | Some model ->
          profile.supports_search_tool = model.supports_search_tool
          && profile.input_modalities = model.input_modalities
          && profile.supported_reasoning_levels
             = model.supported_reasoning_levels
          && profile.multi_agent_version = model.multi_agent_version
          && profile.auto_review_model_override = None
          && profile.tool_mode = model.tool_mode
          && profile.use_responses_lite)
    (B.bedrock_static_runtime_model_catalog ())

(* ---------- gcp_tests remainder ---------- *)

let write_file path contents =
  let channel = open_out_bin path in
  output_string channel contents;
  close_out channel

let probe_gcp_credential_files_scope_caches () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut18-gcp-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error _ -> ());
  let first_file = Filename.concat dir "first credentials.json" in
  let second_file = Filename.concat dir "second credentials.json" in
  write_file first_file "first-token";
  write_file second_file "second-token";
  let info credential_file =
    { (Info.create_gcp_provider ()) with
      Info.auth =
        Some
          (command_auth ~command:"sh"
             ~args:[ "-c"; "cat \"$GOOGLE_APPLICATION_CREDENTIALS\"" ]
             ~cwd:dir ());
      credential_file = Some credential_file }
  in
  let primary =
    Modes.auth_manager_create ~mode:Modes.Ephemeral
      (Some (Modes.api_key_auth_of_key "openai-key"))
  in
  let first =
    B.gcp_provider_create (info first_file) ~auth_manager:(Some primary)
  in
  let second =
    B.gcp_provider_create (info second_file) ~auth_manager:(Some primary)
  in
  let token_of provider =
    match B.gcp_provider_auth provider with
    | Some (Modes.Api_key_auth auth) -> Some auth.api_key
    | _ -> None
  in
  let initial = (token_of first, token_of second) in
  write_file first_file "refreshed-token";
  let cached = token_of first in
  let refreshed = B.gcp_provider_refresh_auth first in
  let after = (token_of first, token_of second) in
  initial = (Some "first-token", Some "second-token")
  && cached = Some "first-token"
  && (match refreshed with
      | Ok (Modes.Api_key_auth auth) -> auth.api_key = "refreshed-token"
      | _ -> false)
  && after = (Some "refreshed-token", Some "second-token")

let gcp_expected_model (model : M.model_info) =
  let model =
    { model with
      M.apply_patch_tool_type = None;
      additional_speed_tiers = [];
      service_tiers = [];
      default_service_tier = None }
  in
  if model.slug = "gpt-6.3-astra" then
    { model with
      M.input_modalities = [ M.Text; M.Image ];
      supported_reasoning_levels =
        List.filter
          (fun (level : M.reasoning_effort_preset) ->
            level.effort <> M.Persistent)
          model.supported_reasoning_levels }
  else model

let probe_gcp_bundled_catalog () =
  let provider =
    B.gcp_provider_create (Info.create_gcp_provider ()) ~auth_manager:None
  in
  let slugs =
    [ "gpt-6.3-astra"; "gpt-6.2-sol"; "gpt-6.2-astra"; "gpt-6-astra";
      "gpt-6.1-sol"; "gpt-6.1-terra"; "gpt-6-luna" ]
  in
  let bundled_models = List.map bundled slugs in
  let expected = List.map gcp_expected_model bundled_models in
  B.gcp_provider_catalog provider ~explicit_catalog:None = expected
  && B.gcp_provider_catalog provider
       ~explicit_catalog:(Some bundled_models)
     = expected
  && List.map
       (fun (model : M.model_info) -> (model.slug, model.visibility = M.List))
       (M.visible_models expected)
     = [
         ("gpt-6.3-astra", true); ("gpt-6.2-sol", true);
         ("gpt-6.2-astra", true); ("gpt-6.1-terra", true);
         ("gpt-6.1-sol", true); ("gpt-6-astra", true);
         ("gpt-6-luna", true);
       ]

let probe_gcp_custom_slugs_preserve () =
  List.for_all
    (fun (slug, lite, tool_mode) ->
      let provider =
        B.gcp_provider_create (Info.create_gcp_provider ())
          ~auth_manager:None
      in
      let custom_tier : M.model_service_tier =
        { id = "custom"; name = "Custom";
          description = "User-defined tier" }
      in
      let configured =
        { (bundled slug) with
          M.slug = "custom-" ^ slug;
          use_responses_lite = lite;
          tool_mode = Some tool_mode;
          apply_patch_tool_type = Some M.Freeform;
          multi_agent_version = Some "v2";
          service_tiers = (bundled slug).service_tiers @ [ custom_tier ];
          additional_speed_tiers =
            (bundled slug).additional_speed_tiers @ [ "custom" ];
          default_service_tier = Some "custom" }
      in
      let expected =
        { configured with
          M.apply_patch_tool_type = None;
          additional_speed_tiers = [ "custom" ];
          service_tiers = [ custom_tier ] }
      in
      B.gcp_provider_catalog provider
        ~explicit_catalog:(Some [ configured ])
      = [ expected ])
    [ ("gpt-6.1-sol", false, M.Direct);
      ("gpt-6.1-terra", true, M.Code_mode_only) ]

let probe_gcp_unknown_model_fallback () =
  let provider =
    B.gcp_provider_create (Info.create_gcp_provider ()) ~auth_manager:None
  in
  let catalog =
    B.gcp_provider_catalog provider ~explicit_catalog:(Some [])
  in
  let config : Refresh.models_manager_config =
    { model_context_window = None; model_auto_compact_token_limit = None;
      tool_output_token_limit = None; base_instructions = None;
      personality = None; model_catalog = None }
  in
  let resolved =
    Gateway.construct_model_info_from_candidates
      ~base_instructions:Gateway.bundled_base_instructions
      "vertex-test-model" catalog Refresh.Explicit_config_origin config
  in
  resolved.Gateway.catalog_model_info.slug = "vertex-test-model"
  && resolved.catalog_model_origin = Refresh.Unknown_origin

(* ---------- provider_tests account state ---------- *)

let openai_info = Info.create_openai_provider ~version:"0.0.0" None

let configured_state auth =
  Runtime.configured_account_state openai_info ~auth ~refresh_failed:false

let probe_openai_unauthenticated_account_state () =
  account_state_is (configured_state None) None true

let probe_openai_api_key_account_state () =
  account_state_is
    (configured_state (Some (Modes.api_key_auth_of_key "openai-api-key")))
    (Some Runtime.Account_api_key) true

let probe_openai_chatgpt_account_state () =
  let tokens : Codex_auth.token_data =
    { id_token = Codex_auth.empty_id_token_info "dummy";
      access_token = "access"; refresh_token = "refresh";
      oauth_provenance = None; login_owner_id = None;
      account_id = Some "account_id" }
  in
  account_state_is
    (configured_state (Some (Modes.Chatgpt_auth tokens)))
    (Some (Runtime.Account_chatgpt { email = None; plan_type = "unknown" }))
    true

let probe_openai_rejects_bedrock_account_state () =
  configured_state
    (Some
       (Modes.Bedrock_api_key_auth
          { Codex_auth.api_key = "bedrock-api-key"; region = "us-east-1" }))
  = Error Runtime.Unsupported_bedrock_api_key_auth

let probe_custom_provider_no_account_state () =
  let info =
    { Info.default with
      Info.name = "Custom";
      base_url = Some "http://localhost:1234/v1";
      requires_openai_auth = false }
  in
  account_state_is
    (Runtime.configured_account_state info ~auth:None ~refresh_failed:false)
    None false

let probe_bedrock_account_state () =
  account_state_is
    (B.bedrock_provider_account_state
       (bedrock_provider (Info.create_amazon_bedrock_provider None)
          ~auth_manager:None))
    (Some
       (Runtime.Account_amazon_bedrock
          { uses_codex_managed_credentials = false }))
    false

let probes =
  [
    ( "bedrock_auth_source_distinguishes_static_environment_credentials",
      safe probe_auth_source_precedence );
    ( "bedrock_bearer_auth_prefers_configured_region_and_uses_header",
      safe probe_bearer_region_configured_and_header );
    ("bedrock_bearer_auth_uses_aws_region_env",
     safe probe_bearer_region_aws_region);
    ( "bedrock_bearer_auth_uses_aws_default_region_env",
      safe probe_bearer_region_default_region );
    ( "bedrock_bearer_auth_rejects_missing_configured_region",
      safe probe_bearer_region_missing );
    ( "bedrock_mantle_sigv4_strips_headers_not_preserved_by_mantle",
      safe probe_mantle_strips_snake_case_headers );
    ( "catalog_uses_mantle_model_ids_in_priority_order",
      safe probe_catalog_priority_order );
    ( "gpt_5_bedrock_models_use_bedrock_context_window",
      safe probe_catalog_context_windows );
    ( "configured_bedrock_catalogs_normalize_unsupported_model_capabilities",
      safe probe_configured_catalog_normalize );
    ( "gpt_5_bedrock_models_do_not_include_availability_nux_or_upgrade",
      safe probe_catalog_no_nux_or_upgrade );
    ("gpt_5_bedrock_models_are_visible", safe probe_catalog_visible);
    ( "bedrock_models_preserve_source_metadata_with_supported_capabilities",
      safe probe_catalog_preserves_source_metadata );
    ( "bedrock_models_do_not_enable_priority_or_explicit_default_tiers",
      safe probe_catalog_no_priority_or_default_tiers );
    ( "api_provider_for_bedrock_bearer_token_uses_configured_region_endpoint",
      safe probe_api_provider_configured_region_endpoint );
    ( "command_auth_resolves_configured_and_regional_base_urls",
      safe probe_command_auth_base_urls );
    ( "configured_profile_takes_precedence_over_managed_auth",
      safe probe_configured_profile_precedence );
    ("openai_auth_is_not_exposed_to_bedrock",
     safe probe_openai_auth_not_exposed_to_bedrock);
    ( "govcloud_mantle_keeps_its_existing_tool_and_responses_modes",
      safe probe_govcloud_catalog_modes );
    ( "capabilities_enable_web_search_but_disable_image_generation",
      safe probe_mantle_capabilities );
    ( "runtime_capabilities_disable_web_search_and_support_v2_remote_compaction",
      safe probe_runtime_capabilities );
    ( "runtime_managed_auth_resolves_runtime_endpoint",
      safe probe_runtime_managed_auth_endpoint );
    ( "preferred_background_models_match_bedrock_endpoint",
      safe probe_preferred_background_models );
    ( "runtime_catalog_includes_supported_cross_region_models_in_priority_order",
      safe probe_runtime_catalog_priority_order );
    ( "runtime_profiles_inherit_model_capabilities_and_enable_lite",
      safe probe_runtime_profiles_inherit_capabilities );
    ( "credential_files_scope_token_caches_and_refreshes",
      safe probe_gcp_credential_files_scope_caches );
    ( "bundled_vertex_models_filter_catalog_and_normalize_capabilities",
      safe probe_gcp_bundled_catalog );
    ( "custom_vertex_slugs_preserve_tool_mode_response_format_and_custom_tiers",
      safe probe_gcp_custom_slugs_preserve );
    ( "unknown_vertex_models_use_static_catalog_fallback",
      safe probe_gcp_unknown_model_fallback );
    ( "openai_provider_returns_unauthenticated_openai_account_state",
      safe probe_openai_unauthenticated_account_state );
    ( "openai_provider_returns_api_key_account_state",
      safe probe_openai_api_key_account_state );
    ( "openai_provider_returns_chatgpt_account_state_without_email",
      safe probe_openai_chatgpt_account_state );
    ( "openai_provider_rejects_bedrock_api_key_account_state",
      safe probe_openai_rejects_bedrock_account_state );
    ( "custom_non_openai_provider_returns_no_account_state",
      safe probe_custom_provider_no_account_state );
    ( "amazon_bedrock_provider_returns_bedrock_account_state",
      safe probe_bedrock_account_state );
  ]

let extra_probes =
  [
    ( "extra_command_auth_never_yields_to_profile_or_env",
      safe (fun () ->
          let info =
            { (command_bedrock_info None) with
              Info.aws =
                Some
                  (aws ~profile:"configured-profile"
                     ~credential_export:export_config ()) }
          in
          B.bedrock_auth_source info
            ~managed_auth:(Modes.auth_manager_cached managed_bearer_manager)
            ~getenv:(env_of [ "AWS_BEARER_TOKEN_BEDROCK" ])
            ()
          = B.Command_bearer_token) );
    ( "extra_env_bearer_never_shadows_managed_keys",
      safe (fun () ->
          B.bedrock_auth_source
            (Info.create_amazon_bedrock_provider None)
            ~managed_auth:(Modes.auth_manager_cached managed_keys_manager)
            ~getenv:(env_of [ "AWS_BEARER_TOKEN_BEDROCK" ])
            ()
          = B.Managed_access_keys) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
