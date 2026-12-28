(* Provider unit-test surface, model-provider auth/provider
   cluster registry.  Semantic 1:1 pins beyond the 473 cases
   registered in UNIT-TEST-VERDICT.md (denominator 1,254):
   provider_tests.rs remainder (16 of 23; remote-compaction
   enablement and the six account-state cases were registered
   in round one), auth_tests.rs async remainder (8 of 17; the
   nine synchronous cases were registered in rounds one and
   the expansion), models_identity_tests.rs (5),
   workspace_routing_tests.rs (3), request_preparation_tests.rs
   (1), and models_endpoint_tests.rs tool-search/command-auth
   cases (3).  Lion four-class split: pure semantic 15
   (capabilities, approval model, identity digest, endpoint
   predicates), mock IO 21 (manager snapshots/owner binding,
   bootstrap registration counter, workspace-routing resolver,
   AWS refresh/export commands, catalog fetch), blocked arms
   only: Arc strong-count and weak-release timing in the
   shared-bedrock case (sharing and configuration keying pin
   here), implementation detail 0.  Negative rows are
   permanent: a switched account never revives a bound
   provider, another workspace's routing fails closed,
   credentials never follow a non-OpenAI destination with a
   build version, and a bootstrap cooldown is shared across
   sessions but not across accounts.  Synthetic values only. *)

module Info = Codex_provider_info
module M = Codex_auth_modes
module A = Codex_auth
module E = Codex_provider_auth_request_execution_semantics
module C = Codex_provider_configured_provider_execution_semantics
module B = Codex_provider_bedrock_gcp_execution_semantics
module EP = Codex_provider_models_endpoint_execution_semantics
module G = Codex_gateway_discovery
module MR = Codex_models_refresh
module Models = Codex_models
module J = Codex_json

let registry_count = 36

let safe probe = try probe () with _ -> false

let header headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    headers

let chatgpt_auth ~account ~user ~email ~plan ~access =
  M.Chatgpt_auth
    {
      A.id_token =
        {
          A.email;
          chatgpt_plan_type =
            Option.map A.plan_type_of_raw plan;
          chatgpt_user_id = user;
          chatgpt_account_id = Some account;
          chatgpt_account_is_fedramp = false;
          raw_jwt = "header.payload.signature";
        };
      access_token = access;
      refresh_token = "refresh-token";
      oauth_provenance = None;
      login_owner_id = None;
      account_id = Some account;
    }

let dummy_chatgpt () =
  chatgpt_auth ~account:"account_id" ~user:None ~email:None ~plan:None
    ~access:"dummy-access-token"

let manager_of cached =
  E.make_auth_manager ~auth_cached:(fun () -> !cached) ()

let no_gateway _ _ = Error "gateway session unavailable"
let no_routing _ ~provider_base_url:_ ~chatgpt_base_url:_ ~previously_routed:_
    ~session:_ =
  Ok None

let no_runtime _ _ _ = Error "runtime auth unavailable"

let configured ?(workspace_routing = no_routing) info manager =
  C.create_configured_provider info manager None
    ~gateway_session_for:no_gateway ~workspace_routing
    ~select_runtime:no_runtime

let openai_info base_url =
  Info.create_openai_provider ~version:"1.2.3" base_url

let provider_for base_url =
  {
    Info.default with
    Info.name = "mock";
    base_url = Some base_url;
    request_max_retries = Some 0L;
    stream_max_retries = Some 0L;
    stream_idle_timeout_ms = Some 5000L;
  }

let command_auth_info () =
  {
    (openai_info None) with
    Info.auth =
      Some
        {
          Info.auth_command = "print-token";
          auth_args = [];
          auth_timeout_ms = Some 5000L;
          auth_refresh_interval_ms = Some 300000L;
          auth_cwd = None;
        };
    requires_openai_auth = false;
  }

let bedrock_api_key_auth () =
  M.Bedrock_api_key_auth { A.api_key = "bedrock-key"; region = "us-east-1" }

let scope policy fallback =
  {
    E.agent_identity_policy = policy;
    session_source = "cli";
    agent_identity_session_fallback = fallback;
  }

let resolved_headers resolved =
  match E.to_auth_headers resolved.E.auth with
  | Ok headers -> Some headers
  | Error _ -> None

let default_config : MR.models_manager_config =
  {
    model_context_window = None;
    model_auto_compact_token_limit = None;
    tool_output_token_limit = None;
    base_instructions = None;
    personality = None;
    model_catalog = None;
  }

let temp_counter = ref 0

let temp_dir () =
  incr temp_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut8-provider-%d-%d" (Unix.getpid ())
         !temp_counter)
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

(* ---------- provider_tests.rs remainder ---------- *)

let provider_probes =
  [
    ( "scoped_auth_ignores_scope_for_non_openai_provider",
      safe (fun () ->
          let provider =
            configured
              (Info.create_oss_provider_with_base_url
                 "http://localhost:11434/v1")
              None
          in
          match
            C.provider_api_auth_for_scope provider
              (scope M.Jwt_only (E.fallback_new ()))
          with
          | Ok resolved -> resolved_headers resolved = Some []
          | Error _ -> false) );
    ( "host_can_opt_in_a_codex_endpoint_without_enabling_api_keys",
      safe (fun () ->
          let supports info auth catalog =
            let endpoint =
              EP.openai_models_endpoint_new info
                (Some (manager_of (ref (Some auth))))
                None
            in
            match catalog with
            | Some models ->
                let manager =
                  {
                    G.static_models = models;
                    static_origin = MR.Explicit_config_origin;
                  }
                in
                (G.static_get_model_info manager "future-model"
                   default_config)
                  .G.catalog_model_info.Models.supports_search_tool
            | None ->
                let manager =
                  MR.create_manager ~codex_home:(temp_dir ())
                    ~source:MR.Default_catalog ~supports_gateway:false
                    ~remote_only_auth:false
                    ~identity:(fun () -> Some "host-endpoint")
                    ~supports_tool_search_fallback:
                      (EP.supports_tool_search_fallback endpoint)
                    ~bundled_model_auth:(fun () ->
                      Some (E.auth_uses_codex_backend auth, false))
                    ()
                in
                (G.manager_get_model_info manager "future-model"
                   default_config)
                  .G.catalog_model_info.Models.supports_search_tool
          in
          let info =
            {
              (openai_info (Some "https://host.test/api/codex")) with
              Info.name = "Company Codex";
            }
          in
          let headers_auth = M.Headers_auth [] in
          let opted_in =
            {
              info with
              Info.capabilities =
                Some
                  {
                    Info.default_capabilities with
                    tool_search_fallback = true;
                  };
            }
          in
          (not (supports info headers_auth None))
          && supports opted_in headers_auth None
          && (not (supports opted_in headers_auth (Some [])))
          && not
               (supports opted_in (M.api_key_auth_of_key "test-key") None))
    );
    ( "configured_provider_remote_compaction_matches_provider_support",
      safe (fun () ->
          List.for_all
            (fun (info, expected) ->
              (configured info None).C.capabilities.C.remote_compaction
              = expected)
            [
              (openai_info None, Info.V2);
              ( {
                  Info.default with
                  Info.name = "Azure";
                  base_url = Some "https://example.com/openai";
                },
                Info.V2 );
              ( {
                  Info.default with
                  Info.name = "Custom";
                  base_url =
                    Some "https://example.openai.azure.com/openai/v1";
                },
                Info.V2 );
              (provider_for "https://example.test/v1", Info.Unsupported);
            ]) );
    ( "configured_provider_uses_default_approval_review_preferred_model",
      safe (fun () ->
          (configured (openai_info None) None)
            .C.approval_review_preferred_model ()
          = C.default_approval_review_preferred_model) );
    ( "configured_provider_uses_luna_for_approval_review_with_api_key_auth",
      safe (fun () ->
          let manager =
            manager_of (ref (Some (M.api_key_auth_of_key "openai-api-key")))
          in
          (configured (openai_info None) (Some manager))
            .C.approval_review_preferred_model ()
          = "gpt-5.6-luna") );
    ( "configured_provider_uses_default_approval_review_model_with_chatgpt_auth",
      safe (fun () ->
          let manager = manager_of (ref (Some (dummy_chatgpt ()))) in
          (configured (openai_info None) (Some manager))
            .C.approval_review_preferred_model ()
          = C.default_approval_review_preferred_model) );
    ( "custom_provider_uses_build_version_only_for_openai_destinations",
      safe (fun () ->
          List.for_all
            (fun (url, configured_version, expected) ->
              let info = provider_for url in
              let info =
                match configured_version with
                | Some value ->
                    {
                      info with
                      Info.http_headers = Some [ ("Version", value) ];
                    }
                | None -> info
              in
              let provider = configured info None in
              match
                C.provider_request_provider_and_auth provider None
                  ~version:"1.2.3"
              with
              | Ok (api_provider, _) ->
                  header api_provider.Codex_retry.headers "version"
                  = expected
              | Error _ -> false)
            [
              ("https://api.openai.com/v1", None, Some "1.2.3");
              ("https://chatgpt.com/backend-api/codex", None, Some "1.2.3");
              ("https://api.openai.com/v1", Some "stale", Some "1.2.3");
              ("https://api.openai.com.example.test/v1", None, None);
              ("https://proxy.example.test/openai/v1", None, None);
              ( "https://proxy.example.test/openai/v1",
                Some "custom",
                Some "custom" );
            ]) );
    ( "bedrock_requests_do_not_default_to_the_cli_version",
      safe (fun () ->
          List.for_all
            (fun info ->
              let manager =
                manager_of (ref (Some (bedrock_api_key_auth ())))
              in
              let provider =
                B.amazon_bedrock_provider_new
                  ~getenv:(fun _ -> None)
                  info (Some manager)
              in
              match B.bedrock_api_provider provider with
              | Ok api_provider ->
                  header api_provider.Codex_retry.headers "version" = None
              | Error _ -> false)
            [
              Info.create_amazon_bedrock_provider None;
              Info.create_amazon_bedrock_runtime_provider None;
            ]) );
    ( "configured_provider_resolves_default_and_explicit_endpoints",
      safe (fun () ->
          let provider =
            configured (provider_for "https://example.test/v1") None
          in
          let explicit_ok =
            C.provider_runtime_base_url provider
            = Ok (Some "https://example.test/v1")
            &&
            match
              C.provider_request_provider_and_auth provider None
                ~version:"1.2.3"
            with
            | Ok (api_provider, _) ->
                api_provider.Codex_retry.base_url
                = "https://example.test/v1"
            | Error _ -> false
          in
          let cached = ref (Some (M.api_key_auth_of_key "initial-key")) in
          let reads = ref 0 in
          let rotating = ref false in
          let rotating_reads = ref 0 in
          let manager =
            E.make_auth_manager
              ~auth_cached:(fun () -> !cached)
              ~auth:(fun () ->
                incr reads;
                if !rotating then begin
                  incr rotating_reads;
                  let key =
                    if !rotating_reads mod 2 = 1 then "commercial-key"
                    else "sk-proj-fedramp-fake"
                  in
                  Some (M.api_key_auth_of_key key)
                end
                else !cached)
              ()
          in
          let provider = configured (openai_info None) (Some manager) in
          let login_ok =
            List.for_all
              (fun (key, expected_base) ->
                cached := Some (M.api_key_auth_of_key key);
                match
                  C.provider_request_provider_and_auth provider None
                    ~version:"1.2.3"
                with
                | Ok (api_provider, resolved) -> (
                    api_provider.Codex_retry.base_url = expected_base
                    &&
                    match resolved_headers resolved with
                    | Some headers ->
                        header headers "authorization"
                        = Some ("Bearer " ^ key)
                    | None -> false)
                | Error _ -> false)
              [
                ("legacy-key", "https://api.openai.com/v1");
                ("sk-proj-fedramp-fake", "https://gov.api.openai.com/v1");
                ("commercial-key", "https://api.openai.com/v1");
              ]
          in
          rotating := true;
          let rotating_ok =
            List.for_all
              (fun (key, expected_base, expected_fedramp) ->
                let before = !rotating_reads in
                match
                  C.provider_request_provider_and_auth provider None
                    ~version:"1.2.3"
                with
                | Ok (api_provider, resolved) -> (
                    !rotating_reads = before + 1
                    && api_provider.Codex_retry.base_url = expected_base
                    &&
                    match resolved_headers resolved with
                    | Some headers ->
                        header headers "authorization"
                        = Some ("Bearer " ^ key)
                        && header headers "x-openai-fedramp"
                           = expected_fedramp
                    | None -> false)
                | Error _ -> false)
              [
                ("commercial-key", "https://api.openai.com/v1", None);
                ( "sk-proj-fedramp-fake",
                  "https://gov.api.openai.com/v1",
                  Some "true" );
                ("commercial-key", "https://api.openai.com/v1", None);
              ]
          in
          explicit_ok && login_ok && rotating_ok
          && provider.C.info.Info.base_url = None) );
    ( "create_model_provider_builds_command_auth_manager_without_base_manager",
      safe (fun () ->
          let provider = configured (command_auth_info ()) None in
          match provider.C.auth_manager with
          | Some manager -> manager.E.has_external_auth
          | None -> false) );
    ( "create_model_provider_does_not_use_openai_auth_manager_for_amazon_bedrock_provider",
      safe (fun () ->
          let aws =
            {
              Info.profile = Some "codex-bedrock";
              region = None;
              credential_export = None;
              auth_refresh = None;
            }
          in
          let manager =
            manager_of (ref (Some (M.api_key_auth_of_key "openai-api-key")))
          in
          let provider =
            B.amazon_bedrock_provider_new
              ~getenv:(fun _ -> None)
              (Info.create_amazon_bedrock_provider (Some aws))
              (Some manager)
          in
          B.bedrock_provider_auth_manager provider = None) );
    ( "create_model_provider_uses_managed_auth_for_amazon_bedrock_provider",
      safe (fun () ->
          let auth = bedrock_api_key_auth () in
          let manager = manager_of (ref (Some auth)) in
          let provider =
            B.amazon_bedrock_provider_new
              ~getenv:(fun _ -> None)
              (Info.create_amazon_bedrock_provider None)
              (Some manager)
          in
          B.bedrock_provider_auth provider = Some auth) );
  ]

let bedrock_probes =
  [
    ( "shared_bedrock_auth_refresh_is_reused_only_for_matching_configuration",
      safe (fun () ->
          let dir = temp_dir () in
          let counter = Filename.concat dir "counter" in
          let aws_script = Filename.concat dir "aws" in
          write_file aws_script
            "#!/bin/sh\nsleep 0.05\nprintf '1' >> \"$1\"\n";
          Unix.chmod aws_script 0o755;
          let old_path = Sys.getenv_opt "PATH" in
          Unix.putenv "PATH"
            (dir ^ ":" ^ Option.value old_path ~default:"");
          Fun.protect
            ~finally:(fun () ->
              match old_path with
              | Some path -> Unix.putenv "PATH" path
              | None -> Unix.putenv "PATH" "")
            (fun () ->
              let aws =
                {
                  Info.profile = Some "codex-bedrock";
                  region = Some "us-west-2";
                  credential_export = None;
                  auth_refresh =
                    Some
                      {
                        Info.refresh_command = "aws";
                        refresh_args = [ counter ];
                        refresh_timeout_ms = 10000L;
                      };
                }
              in
              let info = Info.create_amazon_bedrock_provider (Some aws) in
              let openai_manager =
                manager_of
                  (ref (Some (M.api_key_auth_of_key "openai-api-key")))
              in
              let first =
                B.amazon_bedrock_provider_new
                  ~getenv:(fun _ -> None)
                  info (Some openai_manager)
              in
              let second =
                B.amazon_bedrock_provider_new
                  ~getenv:(fun _ -> None)
                  info None
              in
              let shared = B.shared_aws_auth_recovery aws in
              let sharing_ok =
                match shared with
                | Some recovery ->
                    (match B.shared_aws_auth_recovery aws with
                    | Some again -> again == recovery
                    | None -> false)
                    && B.bedrock_provider_auth_manager first = None
                    && B.bedrock_provider_auth_manager second = None
                | None -> false
              in
              let recoverable_ok =
                List.for_all
                  (fun provider ->
                    List.for_all
                      (fun (status, body, expected) ->
                        B.bedrock_is_recoverable_auth_error provider
                          (B.Transport_http
                             { status; body = Some body })
                        = expected)
                      [
                        (401, "ExpiredToken", true);
                        (403, "InvalidClientTokenId", true);
                        (403, "AccessDeniedException", false);
                      ])
                  [ first; second ]
              in
              let invalid_aws =
                {
                  aws with
                  Info.auth_refresh =
                    Some
                      {
                        Info.refresh_command = "not-aws";
                        refresh_args = [];
                        refresh_timeout_ms = 10000L;
                      };
                }
              in
              let invalid_provider =
                B.amazon_bedrock_provider_new
                  ~getenv:(fun _ -> None)
                  (Info.create_amazon_bedrock_provider (Some invalid_aws))
                  None
              in
              let invalid_ok =
                match B.bedrock_recover_from_unauthorized invalid_provider with
                | Error error ->
                    B.codex_error_to_string error
                    = "AWS auth refresh command must be `aws`"
                | Ok _ -> false
              in
              let results = Array.make 2 None in
              let threads =
                List.mapi
                  (fun i provider ->
                    Thread.create
                      (fun () ->
                        results.(i) <-
                          Some (B.bedrock_recover_from_unauthorized provider))
                      ())
                  [ first; second ]
              in
              List.iter Thread.join threads;
              let concurrent_ok =
                Array.for_all
                  (fun result -> result = Some (Ok B.Recovered))
                  results
                && read_file counter = "1"
              in
              let later_ok =
                B.bedrock_recover_from_unauthorized first = Ok B.Recovered
                && read_file counter = "11"
              in
              (* Credential export holds its guard across the AWS
                 refresh: a queued recovery shares both. *)
              let export_counter = Filename.concat dir "exports" in
              let export_gate = Filename.concat dir "release" in
              let export_info =
                Info.create_amazon_bedrock_provider
                  (Some
                     {
                       aws with
                       Info.profile = None;
                       credential_export =
                         Some
                           {
                             Info.command = "sh";
                             args =
                               [
                                 "-c";
                                 "printf '1\\n' >> \"$1\"\n\
                                  while [ ! -e \"$2\" ]; do sleep 0.01; done\n\
                                  printf '%s\\n' \
                                  '{\"AccessKeyId\":\"exported\",\"SecretAccessKey\":\"secret\"}'\n";
                                 "export-credentials";
                                 export_counter;
                                 export_gate;
                               ];
                             timeout_ms = 5000L;
                           };
                     })
              in
              let first_export =
                B.amazon_bedrock_provider_new
                  ~getenv:(fun _ -> None)
                  export_info None
              in
              let second_export =
                B.amazon_bedrock_provider_new
                  ~getenv:(fun _ -> None)
                  export_info None
              in
              let export_results = Array.make 2 None in
              let first_thread =
                Thread.create
                  (fun () ->
                    export_results.(0) <-
                      Some
                        (B.bedrock_recover_from_unauthorized first_export))
                  ()
              in
              let rec wait_export () =
                if Sys.file_exists export_counter then ()
                else begin
                  Unix.sleepf 0.01;
                  wait_export ()
                end
              in
              wait_export ();
              let aws_after_export_start = read_file counter in
              let second_thread =
                Thread.create
                  (fun () ->
                    export_results.(1) <-
                      Some
                        (B.bedrock_recover_from_unauthorized second_export))
                  ()
              in
              Unix.sleepf 0.05;
              write_file export_gate "";
              Thread.join first_thread;
              Thread.join second_thread;
              let export_ok =
                aws_after_export_start = "111"
                && Array.for_all
                     (fun result -> result = Some (Ok B.Recovered))
                     export_results
                && read_file counter = "111"
                && String.split_on_char '\n' (read_file export_counter)
                   = [ "1"; "" ]
              in
              let different_profile =
                { aws with Info.profile = Some "another-bedrock-profile" }
              in
              let different_ok =
                match
                  ( B.shared_aws_auth_recovery aws,
                    B.shared_aws_auth_recovery different_profile )
                with
                | Some a, Some b -> a != b
                | _ -> false
              in
              sharing_ok && recoverable_ok && invalid_ok && concurrent_ok
              && later_ok && export_ok && different_ok)) );
    ( "amazon_bedrock_provider_creates_static_models_manager",
      safe (fun () ->
          let provider =
            B.amazon_bedrock_provider_new
              ~getenv:(fun _ -> None)
              (Info.create_amazon_bedrock_provider None)
              None
          in
          let manager =
            B.bedrock_models_manager provider (temp_dir ()) None
          in
          let uncached =
            B.bedrock_models_manager_without_cache provider None
          in
          let catalog = manager.B.static_catalog in
          let static_manager =
            {
              G.static_models = catalog;
              static_origin = MR.Provider_origin;
            }
          in
          let context_ok =
            List.for_all
              (fun slug ->
                let info =
                  (G.static_get_model_info static_manager slug
                     {
                       default_config with
                       MR.model_context_window = Some 1000000L;
                     })
                    .G.catalog_model_info
                in
                let expected =
                  (G.static_get_model_info static_manager slug
                     default_config)
                    .G.catalog_model_info
                in
                info = { expected with Models.context_window = Some 872000L })
              [
                "openai.gpt-6.1-sol";
                "openai.gpt-6.3-astra";
                "openai.gpt-6.2-astra";
                "openai.gpt-6.2-sol";
                "openai.gpt-6.1-terra";
                "openai.gpt-6-sol";
                "openai.gpt-6-luna";
                "openai.gpt-5.6-sol";
                "openai.gpt-6-astra";
              ]
          in
          let expected =
            [
              ("openai.gpt-6.3-astra", "GPT-6.3 Astra");
              ("openai.gpt-6.2-sol", "GPT-6.2 Sol");
              ("openai.gpt-6.2-astra", "GPT-6.2 Astra");
              ("openai.gpt-6.1-terra", "GPT-6.1 Terra");
              ("openai.gpt-6.1-sol", "GPT-6.1 Sol");
              ("openai.gpt-6-astra", "GPT-6-Astra");
              ("openai.gpt-6-sol", "GPT-6 Sol");
              ("openai.gpt-6-luna", "GPT-6 Luna");
              ("openai.gpt-5.6-sol", "GPT-5.6 Sol");
              ("openai.gpt-5.6-terra", "GPT-5.6 Terra");
              ("openai.gpt-5.6-luna", "GPT-5.6 Luna");
              ("openai.gpt-5.5", "GPT-5.5");
            ]
          in
          uncached.B.static_catalog = catalog
          && List.map
               (fun (m : Models.model_info) -> (m.slug, m.display_name))
               catalog
             = expected
          && context_ok
          &&
          let presets =
            G.static_list_models static_manager ~uses_codex_backend:true
          in
          List.map (fun p -> p.MR.preset_model) presets
          = List.map fst expected
          &&
          match
            List.find_opt (fun p -> p.MR.preset_is_default) presets
          with
          | Some preset -> preset.MR.preset_model = "openai.gpt-6.3-astra"
          | None -> false) );
    ( "configured_bedrock_catalog_preserves_service_tiers",
      safe (fun () ->
          match Models.bundled_models () with
          | Error _ -> false
          | Ok bundled -> (
              match Models.find_model bundled "gpt-5.5" with
              | None -> false
              | Some model ->
                  let configured_model =
                    {
                      model with
                      Models.service_tiers =
                        [
                          {
                            Models.id = "custom-tier";
                            name = "Custom tier";
                            description = "User-defined tier description.";
                          };
                        ];
                      default_service_tier = Some "custom-tier";
                    }
                  in
                  let expected =
                    {
                      configured_model with
                      Models.web_search_tool_type = Models.Web_search_text;
                    }
                  in
                  let gov_info =
                    {
                      (Info.create_amazon_bedrock_provider None) with
                      Info.base_url =
                        Some
                          "https://bedrock-mantle.us-gov-west-1.api.aws/openai/v1";
                    }
                  in
                  List.for_all
                    (fun info ->
                      let provider =
                        B.amazon_bedrock_provider_new
                          ~getenv:(fun _ -> None)
                          info None
                      in
                      List.for_all
                        (fun manager ->
                          manager.B.static_catalog = [ expected ])
                        [
                          B.bedrock_models_manager provider (temp_dir ())
                            (Some [ configured_model ]);
                          B.bedrock_models_manager_without_cache provider
                            (Some [ configured_model ]);
                        ])
                    [
                      Info.create_amazon_bedrock_provider None;
                      Info.create_amazon_bedrock_runtime_provider None;
                      gov_info;
                    ])) );
    ( "configured_provider_models_manager_uses_provider_bearer_token",
      safe (fun () ->
          let remote_model =
            match Models.bundled_models () with
            | Ok (model :: _) ->
                { model with Models.slug = "provider-model" }
            | _ -> failwith "bundled model fixture"
          in
          let home = temp_dir () in
          let fetch_count = ref 0 in
          let seen_authorization = ref [] in
          List.for_all
            (fun auth ->
              List.for_all
                (fun enabled ->
                  let info =
                    {
                      (provider_for "https://provider.test") with
                      Info.experimental_bearer_token =
                        Some "provider-token";
                      model_catalog_url =
                        Some "https://provider.test/models";
                      http_headers =
                        Some [ (Info.residency_header_name, "us") ];
                    }
                  in
                  let manager_auth =
                    Option.map (fun a -> manager_of (ref (Some a))) auth
                  in
                  let endpoint =
                    EP.openai_models_endpoint_new info manager_auth None
                  in
                  let identity = EP.endpoint_identity endpoint in
                  let manager =
                    MR.create_manager ~codex_home:home
                      ~source:MR.Explicit_provider_catalog
                      ~supports_gateway:false ~remote_only_auth:false
                      ~identity:(fun () -> identity)
                      ~supports_api_key_models:true
                      ~uses_api_key_auth:(fun () -> true)
                      ~uses_codex_backend:(fun () -> false)
                      ~has_chatgpt_account:(fun () -> false)
                      ()
                  in
                  MR.set_api_key_model_discovery_enabled manager enabled;
                  let send (request : Codex_transport.http_request) =
                    incr fetch_count;
                    seen_authorization :=
                      header request.headers "authorization"
                      :: !seen_authorization;
                    Ok
                      {
                        Codex_transport.status = 200;
                        headers = [];
                        body =
                          J.to_string
                            (Models.models_response_to_json
                               [ remote_model ]);
                      }
                  in
                  let headers =
                    match E.resolve_provider_auth auth info with
                    | Ok provider -> (
                        match E.to_auth_headers provider with
                        | Ok headers -> headers
                        | Error _ -> [])
                    | Error _ -> []
                  in
                  let strategy =
                    if enabled then Models.Online else Models.Offline
                  in
                  let outcome =
                    MR.refresh_available_models_with_typed manager
                      ~send:
                        (fun request ->
                          match send request with
                          | Ok response -> Ok response
                          | Error message ->
                              Error
                                {
                                  MR.status = None;
                                  message;
                                  credentials_rejected = false;
                                })
                      ~strategy
                      ~base_url:"https://provider.test/models"
                      ~client_version:"1.2.3" ~headers
                  in
                  let models =
                    match outcome with
                    | Ok outcome -> outcome.MR.models
                    | Error _ -> []
                  in
                  List.exists
                    (fun (m : Models.model_info) ->
                      m.slug = "provider-model")
                    models
                  = enabled)
                [ true; false ])
            [ None; Some (dummy_chatgpt ()) ]
          && !fetch_count = 2
          && List.for_all
               (fun value -> value = Some "Bearer provider-token")
               !seen_authorization) );
  ]

(* ---------- auth_tests.rs async remainder ---------- *)

let agent_record ~fedramp =
  let key_material = Codex_agent_identity.generate_agent_key_material () in
  {
    M.agent_runtime_id = "agent-runtime-1";
    agent_private_key =
      key_material.Codex_agent_identity.private_key_pkcs8_base64;
    account_id = "account-1";
    chatgpt_user_id = "user-1";
    email = Some "agent@example.com";
    plan_type = "plus";
    chatgpt_account_is_fedramp = fedramp;
    task_id = Some "task-run-1";
  }

let auth_probes =
  [
    ( "auth_manager_provider_follows_refreshes_but_not_account_switches",
      safe (fun () ->
          let stored =
            ref
              (chatgpt_auth ~account:"test-account" ~user:None ~email:None
                 ~plan:None ~access:"header.e30.first")
          in
          let cached = ref (Some !stored) in
          let manager =
            E.make_auth_manager
              ~auth_cached:(fun () -> !cached)
              ~unauthorized_has_next:(fun () -> true)
              ~refresh_token_if_unchanged:(fun _ ->
                cached := Some !stored;
                E.Refresh_ok)
              ()
          in
          let expected =
            match !cached with Some auth -> auth | None -> assert false
          in
          let provider = E.auth_provider_from_auth_manager manager expected in
          let initial_headers = E.to_auth_headers provider in
          let initial_ok =
            match initial_headers with
            | Ok headers ->
                header headers "authorization"
                = Some "Bearer header.e30.first"
            | Error _ -> false
          in
          stored :=
            chatgpt_auth ~account:"test-account" ~user:None ~email:None
              ~plan:None ~access:"header.e30.reloaded";
          (* Ordinary requests retain the manager cache until
             refresh or recovery runs. *)
          let cached_ok =
            provider.E.apply_auth_headers [] = initial_headers
          in
          let rejected =
            match initial_headers with Ok headers -> headers | Error _ -> []
          in
          let refresh_ok =
            provider.E.refresh_after_unauthorized rejected
            && provider.E.refresh_after_unauthorized rejected
          in
          let resolved_headers = provider.E.apply_auth_headers [] in
          let resolved_ok =
            match resolved_headers with
            | Ok headers ->
                header headers "authorization"
                = Some "Bearer header.e30.reloaded"
            | Error _ -> false
          in
          stored :=
            chatgpt_auth ~account:"other-account" ~user:None ~email:None
              ~plan:None ~access:"header.e30.other-account";
          let rejected =
            match resolved_headers with
            | Ok headers -> headers
            | Error _ -> []
          in
          let switch_refresh =
            provider.E.refresh_after_unauthorized rejected
          in
          cached := Some !stored;
          initial_ok && cached_ok && refresh_ok && resolved_ok
          && (not switch_refresh)
          &&
          (match E.to_auth_headers provider with
          | Error (E.Auth_transient _) -> true
          | _ -> false)
          &&
          match provider.E.apply_auth_headers [] with
          | Error (E.Auth_transient _) -> true
          | _ -> false) );
    ( "auth_manager_api_provider_stays_bound_to_its_initial_owner",
      safe (fun () ->
          let generation = ref 0 in
          let current =
            ref (Some (M.api_key_auth_of_key "initial-token"))
          in
          let owners = ref [ (Option.get !current, 0) ] in
          let manager =
            E.make_auth_manager
              ~auth_cached:(fun () -> !current)
              ~auth_owner_for:(fun auth ->
                List.find_map
                  (fun (registered, owner) ->
                    if registered == auth then
                      Some
                        {
                          E.owner_id = string_of_int owner;
                          owner_oauth = [];
                        }
                    else None)
                  !owners)
              ()
          in
          let initial = Option.get !current in
          let provider = E.auth_provider_from_auth_manager manager initial in
          let headers = [ ("authorization", "Bearer initial-token") ] in
          let initial_ok =
            E.to_auth_headers provider = Ok headers
            && provider.E.apply_auth_headers [] = Ok headers
          in
          (* A new login retires the original owner, even if its
             token is selected again. *)
          let retired_ok =
            List.for_all
              (fun token ->
                incr generation;
                let auth = M.api_key_auth_of_key token in
                owners := (auth, !generation) :: !owners;
                current := Some auth;
                (match !current with
                | Some (M.Api_key_auth a) -> a.M.api_key = token
                | _ -> false)
                &&
                (match E.to_auth_headers provider with
                | Error (E.Auth_transient _) -> true
                | _ -> false)
                &&
                (match provider.E.apply_auth_headers [] with
                | Error (E.Auth_transient _) -> true
                | _ -> false)
                && not (provider.E.refresh_after_unauthorized headers))
              [ "another-token"; "initial-token" ]
          in
          initial_ok && retired_ok) );
    ( "failed_refresh_retries_only_with_newer_credentials",
      safe (fun () ->
          let headers_auth token account =
            M.Headers_auth
              [
                ("authorization", token);
                ("chatgpt-account-id", account);
              ]
          in
          List.for_all
            (fun failure ->
              List.for_all
                (fun (token, account, changed) ->
                  let initial =
                    headers_auth "Bearer initial-token" "account"
                  in
                  let cached = ref (Some initial) in
                  let permanent_failure = ref false in
                  let manager =
                    E.make_auth_manager
                      ~auth_cached:(fun () -> !cached)
                      ~refresh_failure_for_auth:(fun auth ->
                        !permanent_failure && auth = initial)
                      ~unauthorized_has_next:(fun () -> true)
                      ~refresh_token_if_unchanged:(fun _ ->
                        (* Concurrent update lands while the
                           refresh is in flight, then it fails. *)
                        cached := Some (headers_auth token account);
                        (match failure with
                        | `Permanent -> permanent_failure := true
                        | _ -> ());
                        match failure with
                        | `Policy -> E.Refresh_policy_error
                        | _ -> E.Refresh_other_error)
                      ()
                  in
                  let provider =
                    E.auth_provider_from_auth_manager manager initial
                  in
                  let rejected =
                    match E.to_auth_headers provider with
                    | Ok headers -> headers
                    | Error _ -> []
                  in
                  let retry =
                    provider.E.refresh_after_unauthorized rejected
                  in
                  retry = (changed && failure <> `Policy)
                  &&
                  if failure = `Permanent && token = "Bearer initial-token"
                  then
                    (* Even a late rejection must not reuse a
                       credential known to have failed. *)
                    not (provider.E.refresh_after_unauthorized [])
                  else true)
                [
                  ("Bearer initial-token", "account", false);
                  ("Bearer newer-token", "account", true);
                  ("Bearer newer-token", "other-account", false);
                ])
            [ `Transient; `Permanent; `Policy ]) );
    ( "first_party_run_scope_uses_agent_assertion_and_exposes_telemetry",
      safe (fun () ->
          let auth = M.Agent_identity_auth (agent_record ~fedramp:false) in
          match
            E.resolve_provider_auth_for_scope None (Some auth)
              (openai_info None)
              (scope M.Jwt_only (E.fallback_new ()))
          with
          | Error _ -> false
          | Ok resolved -> (
              resolved.E.agent_identity_telemetry
              = Some
                  {
                    E.agent_id = "agent-runtime-1";
                    task_id = "task-run-1";
                  }
              &&
              match resolved_headers resolved with
              | Some headers -> (
                  match header headers "authorization" with
                  | Some value ->
                      String.length value > 15
                      && String.sub value 0 15 = "AgentAssertion "
                  | None -> false)
              | None -> false)) );
    ( "agent_identity_auth_provider_preserves_account_routing_headers",
      safe (fun () ->
          let auth = M.Agent_identity_auth (agent_record ~fedramp:true) in
          let provider = E.auth_provider_from_auth auth in
          match E.to_auth_headers provider with
          | Error _ -> false
          | Ok headers ->
              (match header headers "authorization" with
              | Some value ->
                  String.length value > 15
                  && String.sub value 0 15 = "AgentAssertion "
              | None -> false)
              && header headers "chatgpt-account-id" = Some "account-1"
              && header headers "x-openai-fedramp" = Some "true") );
  ]

let bootstrap_probe ~sessions =
  safe (fun () ->
      let registration_count = ref 0 in
      let auth =
        chatgpt_auth ~account:"account-123" ~user:None ~email:None
          ~plan:None ~access:"test-access-token"
      in
      let manager =
        E.make_auth_manager
          ~auth_cached:(fun () -> Some auth)
          ~agent_identity_auth:(fun _ _ ->
            (* Three transient registration attempts, then the
               bootstrap-unavailable classification. *)
            registration_count := !registration_count + 3;
            Error
              (E.Bootstrap_unavailable
                 {
                   operation = "agent registration";
                   attempts = 3;
                   message = "registration unavailable";
                 }))
          ()
      in
      let fallbacks =
        List.init sessions (fun _ -> E.fallback_new ())
      in
      let results =
        List.map
          (fun fallback ->
            E.resolve_provider_auth_for_scope (Some manager) (Some auth)
              (openai_info None)
              (scope M.Chatgpt_auth_policy fallback))
          fallbacks
      in
      List.for_all
        (fun result ->
          match result with
          | Ok resolved -> (
              match resolved_headers resolved with
              | Some headers ->
                  header headers "authorization"
                  = Some "Bearer test-access-token"
                  && header headers "chatgpt-account-id"
                     = Some "account-123"
              | None -> false)
          | Error _ -> false)
        results
      && List.for_all E.fallback_is_engaged fallbacks
      && !registration_count = 3)

let bootstrap_probes =
  [
    ( "chatgpt_bootstrap_unavailable_uses_session_bearer_fallback",
      bootstrap_probe ~sessions:1 );
    ( "chatgpt_session_fallback_skips_later_agent_identity_bootstrap",
      (* Same fallback object reused: the second resolve in the
         upstream case shares the session fallback. *)
      safe (fun () ->
          let registration_count = ref 0 in
          let auth =
            chatgpt_auth ~account:"account-123" ~user:None ~email:None
              ~plan:None ~access:"test-access-token"
          in
          let manager =
            E.make_auth_manager
              ~auth_cached:(fun () -> Some auth)
              ~agent_identity_auth:(fun _ _ ->
                registration_count := !registration_count + 3;
                Error
                  (E.Bootstrap_unavailable
                     {
                       operation = "agent registration";
                       attempts = 3;
                       message = "registration unavailable";
                     }))
              ()
          in
          let fallback = E.fallback_new () in
          let resolve () =
            E.resolve_provider_auth_for_scope (Some manager) (Some auth)
              (openai_info None)
              (scope M.Chatgpt_auth_policy fallback)
          in
          Result.is_ok (resolve ()) && Result.is_ok (resolve ())
          && !registration_count = 3) );
    ( "chatgpt_sessions_share_bootstrap_failure_cooldown",
      bootstrap_probe ~sessions:2 );
  ]

(* ---------- models_identity_tests.rs ---------- *)

let identity_chatgpt_auth ~email ~user ~account ~plan ~signature =
  let claims =
    J.obj
      [
        ("email", J.str email);
        ( "https://api.openai.com/auth",
          J.obj [ ("chatgpt_user_id", J.str user) ] );
      ]
  in
  let payload =
    Codex_encoding_utilities.base64url_encode (J.to_string claims)
  in
  match
    M.from_external_chatgpt_tokens
      ~access_token:(Printf.sprintf "e30.%s.%s" payload signature)
      ~chatgpt_account_id:account ~chatgpt_plan_type:(Some plan)
  with
  | Ok auth -> auth
  | Error message -> failwith message

let identity_of info auth =
  match EP.models_identity info auth with
  | Ok identity -> identity
  | Error message -> failwith message

let residency_headers =
  Some [ (Info.residency_header_name, "us") ]

let identity_probes =
  [
    ( "cache_identity_tracks_account_email_user_plan_and_auth_mode_but_not_token_refresh",
      safe (fun () ->
          let provider =
            { (openai_info None) with Info.http_headers = residency_headers }
          in
          let initial =
            identity_chatgpt_auth ~email:"one@example.com" ~user:"user"
              ~account:"account" ~plan:"team" ~signature:"first"
          in
          let key = identity_of provider (Some initial) in
          let refreshed =
            identity_chatgpt_auth ~email:"one@example.com" ~user:"user"
              ~account:"account" ~plan:"team" ~signature:"second"
          in
          identity_of provider (Some refreshed) = key
          && List.for_all
               (fun auth -> identity_of provider (Some auth) <> key)
               [
                 identity_chatgpt_auth ~email:"two@example.com"
                   ~user:"user" ~account:"account" ~plan:"team"
                   ~signature:"first";
                 identity_chatgpt_auth ~email:"one@example.com"
                   ~user:"other" ~account:"account" ~plan:"team"
                   ~signature:"first";
                 identity_chatgpt_auth ~email:"one@example.com"
                   ~user:"user" ~account:"other" ~plan:"team"
                   ~signature:"first";
                 identity_chatgpt_auth ~email:"one@example.com"
                   ~user:"user" ~account:"account" ~plan:"plus"
                   ~signature:"first";
                 M.api_key_auth_of_key "api-key";
               ]
          && identity_of provider None <> key) );
    ( "cache_identity_tracks_provider_routing_and_effective_api_credentials",
      safe (fun () ->
          let auth = M.api_key_auth_of_key "provider-key-one" in
          let provider = openai_info (Some "https://one.example/v1") in
          let key = identity_of provider (Some auth) in
          let other_key = M.api_key_auth_of_key "provider-key-two" in
          identity_of provider (Some other_key) <> key
          && identity_of
               { provider with Info.base_url = Some "https://two.example/v1" }
               (Some auth)
             <> key
          && identity_of
               {
                 provider with
                 Info.experimental_bearer_token = Some "provider-token";
               }
               (Some auth)
             <> key
          && identity_of
               {
                 provider with
                 Info.http_headers =
                   Some [ ("openai-project", "another-project") ];
               }
               (Some auth)
             <> key
          &&
          let auth = M.api_key_auth_of_key "sk-proj-fedramp-fake" in
          let provider =
            { (openai_info None) with Info.http_headers = residency_headers }
          in
          let key = identity_of provider (Some auth) in
          identity_of
            {
              provider with
              Info.base_url = Some "https://gov.api.openai.com/v1";
            }
            (Some auth)
          = key
          && identity_of
               {
                 provider with
                 Info.base_url = Some "https://api.openai.com/v1";
               }
               (Some auth)
             <> key) );
    ( "cache_identity_distinguishes_auth_requirements_and_unknown_plans",
      safe (fun () ->
          let provider = openai_info (Some "https://example.com/v1") in
          let first =
            identity_chatgpt_auth ~email:"one@example.com" ~user:"user"
              ~account:"account" ~plan:"future-plan-one"
              ~signature:"first"
          in
          let second =
            identity_chatgpt_auth ~email:"one@example.com" ~user:"user"
              ~account:"account" ~plan:"future-plan-two"
              ~signature:"first"
          in
          let key = identity_of provider (Some first) in
          key <> identity_of provider (Some second)
          && key
             <> identity_of
                  { provider with Info.requires_openai_auth = false }
                  (Some first)) );
    ( "cache_identity_tracks_catalog_url",
      safe (fun () ->
          let auth = M.api_key_auth_of_key "test-key" in
          let provider =
            openai_info (Some "https://gateway.example/v1")
          in
          let bundled = identity_of provider (Some auth) in
          let first =
            identity_of
              {
                provider with
                Info.model_catalog_url =
                  Some "https://gateway.example/catalog-one";
              }
              (Some auth)
          in
          let second =
            identity_of
              {
                provider with
                Info.model_catalog_url =
                  Some "https://gateway.example/catalog-two";
              }
              (Some auth)
          in
          bundled <> first && first <> second) );
    ( "provider_key_catalog_identity_does_not_depend_on_unused_login",
      safe (fun () ->
          let provider =
            {
              (openai_info (Some "https://api.openai.com/v1")) with
              Info.http_headers = residency_headers;
              requires_openai_auth = false;
              experimental_bearer_token = Some "provider-key";
            }
          in
          let identity_without_login = identity_of provider None in
          let selected_key = M.api_key_auth_of_key "provider-key" in
          let unused_login =
            identity_chatgpt_auth ~email:"user@example.com" ~user:"user"
              ~account:"workspace" ~plan:"team" ~signature:"token"
          in
          List.for_all
            (fun auth ->
              identity_of provider (Some auth) = identity_without_login)
            [ selected_key; unused_login ]
          && identity_of
               {
                 provider with
                 Info.experimental_bearer_token = Some "rotated-key";
               }
               None
             <> identity_without_login) );
  ]

(* ---------- workspace_routing_tests.rs ---------- *)

let origin_of url =
  match Codex_http_client.parse_url url with
  | Some parsed ->
      Some
        ( parsed.Codex_http_client.scheme,
          parsed.Codex_http_client.host,
          parsed.Codex_http_client.port )
  | None -> None

let routing_resolver routing _auth ~provider_base_url ~chatgpt_base_url
    ~previously_routed:_ ~session:_ =
  Ok
    (if origin_of provider_base_url = origin_of chatgpt_base_url then
       Some routing
     else None)

let workspace_probes =
  [
    ( "concurrent_discovery_cannot_forget_established_routing",
      safe (fun () ->
          let context =
            E.workspace_routing_context_new "https://chatgpt.com/backend-api"
          in
          let manager = manager_of (ref (Some (dummy_chatgpt ()))) in
          let first_lookup = ref true in
          let release_first = ref false in
          let resolver _auth ~provider_base_url:_ ~chatgpt_base_url:_
              ~previously_routed ~session:_ =
            if !first_lookup then begin
              first_lookup := false;
              while not !release_first do
                Unix.sleepf 0.005
              done;
              Ok
                (Some
                   {
                     E.chatgpt_account_id = "account_id";
                     backend_origin = "https://gov.chatgpt.com";
                     account_routing_override = "us_cr";
                   })
            end
            else if previously_routed then
              Error "bootstrap changed"
            else Ok None
          in
          let provider =
            configured ~workspace_routing:resolver (openai_info None)
              (Some manager)
          in
          let first_result = ref None in
          let second_result = ref None in
          let first_thread =
            Thread.create
              (fun () ->
                first_result :=
                  Some (C.provider_responses_api_provider provider context))
              ()
          in
          Unix.sleepf 0.05;
          let second_thread =
            Thread.create
              (fun () ->
                second_result :=
                  Some (C.provider_responses_api_provider provider context))
              ()
          in
          Unix.sleepf 0.05;
          release_first := true;
          Thread.join first_thread;
          Thread.join second_thread;
          (match !first_result with
          | Some (Ok routed) ->
              routed.E.responses_base_url
              = "https://gov.chatgpt.com/backend-api/codex"
          | _ -> false)
          &&
          match !second_result with
          | Some (Error _) -> true
          | _ -> false) );
    ( "workspace_routing_preserves_paths_and_excludes_other_providers",
      safe (fun () ->
          let context =
            E.workspace_routing_context_new "https://chatgpt.com/backend-api"
          in
          let manager = manager_of (ref (Some (dummy_chatgpt ()))) in
          let resolver =
            routing_resolver
              {
                E.chatgpt_account_id = "account_id";
                backend_origin = "https://gov.chatgpt.com:8443";
                account_routing_override = "us_cr";
              }
          in
          let info = openai_info None in
          let provider =
            configured ~workspace_routing:resolver info (Some manager)
          in
          let routed_ok =
            match C.provider_responses_api_provider provider context with
            | Ok routed ->
                routed.E.responses_base_url
                = "https://gov.chatgpt.com:8443/backend-api/codex"
                && header routed.E.responses_headers
                     E.account_routing_header
                   = Some "us_cr"
                && routed.E.responses_redirect_policy = E.Reject_redirect
            | Error _ -> false
          in
          let excluded_ok =
            List.for_all
              (fun info ->
                let provider =
                  configured ~workspace_routing:resolver info
                    (Some manager)
                in
                match
                  ( C.provider_api_provider provider,
                    C.provider_responses_api_provider provider context )
                with
                | Ok ordinary, Ok responses ->
                    responses.E.responses_base_url
                    = ordinary.Codex_retry.base_url
                    && responses.E.responses_headers
                       = ordinary.Codex_retry.headers
                    && responses.E.responses_redirect_policy
                       = E.Default_redirect
                | _ -> false)
              [
                {
                  info with
                  Info.experimental_bearer_token = Some "custom-token";
                };
                { info with Info.base_url = Some "https://chatgpt.com/v1" };
              ]
          in
          let api_manager =
            manager_of (ref (Some (M.api_key_auth_of_key "api-key")))
          in
          let api_ok =
            let provider =
              configured ~workspace_routing:resolver info
                (Some api_manager)
            in
            match C.provider_responses_api_provider provider context with
            | Ok routed ->
                routed.E.responses_base_url = "https://api.openai.com/v1"
                && header routed.E.responses_headers
                     E.account_routing_header
                   = None
            | Error _ -> false
          in
          routed_ok && excluded_ok && api_ok) );
    ( "missing_routing_owner_and_wrong_workspace_fail_closed",
      safe (fun () ->
          let context =
            E.workspace_routing_context_new "https://chatgpt.com/backend-api"
          in
          let manager = manager_of (ref (Some (dummy_chatgpt ()))) in
          let owner_alive = ref true in
          let resolver auth ~provider_base_url ~chatgpt_base_url
              ~previously_routed ~session =
            if not !owner_alive then
              Error "workspace routing owner is unavailable"
            else
              routing_resolver
                {
                  E.chatgpt_account_id = "other-account";
                  backend_origin = "https://chatgpt.com";
                  account_routing_override = "NO_CONSTRAINT";
                }
                auth ~provider_base_url ~chatgpt_base_url
                ~previously_routed ~session
          in
          let provider =
            configured ~workspace_routing:resolver (openai_info None)
              (Some manager)
          in
          let wrong_workspace =
            Result.is_error
              (C.provider_responses_api_provider provider context)
          in
          owner_alive := false;
          wrong_workspace
          && Result.is_error
               (C.provider_responses_api_provider provider context)) );
  ]

(* ---------- request_preparation_tests.rs ---------- *)

let preparation_probes =
  [
    ( "explicit_provider_token_survives_a_workspace_switch_during_setup",
      safe (fun () ->
          let initial =
            identity_chatgpt_auth ~email:"user@example.com" ~user:"user-a"
              ~account:"workspace-a" ~plan:"team" ~signature:"signature"
          in
          let cached = ref (Some initial) in
          let manager = manager_of cached in
          let info =
            {
              (openai_info None) with
              Info.experimental_bearer_token = Some "provider-token";
            }
          in
          let provider = configured info (Some manager) in
          let attempts = ref 0 in
          let change_state =
            ref
              (Some
                 { E.owner_generation = 1L; generation = 1L })
          in
          let result =
            E.prepare_provider_request
              ~check_auth:(C.provider_uses_first_party_auth_path info)
              ~auth_state:(fun () -> !change_state)
              ~prepare:(fun _before ->
                incr attempts;
                match
                  C.provider_request_provider_and_auth provider None
                    ~version:"1.2.3"
                with
                | Error message -> Error message
                | Ok (_api_provider, resolved) ->
                    cached :=
                      Some
                        (identity_chatgpt_auth ~email:"user@example.com"
                           ~user:"user-a" ~account:"workspace-b"
                           ~plan:"team" ~signature:"signature");
                    change_state :=
                      Some
                        { E.owner_generation = 2L; generation = 2L };
                    Ok resolved)
          in
          (match !cached with
          | Some auth -> M.codex_auth_account_id auth = Some "workspace-b"
          | None -> false)
          && !attempts = 1
          &&
          match result with
          | Ok resolved -> (
              (match resolved.E.credential with
              | Some (M.Api_key_auth auth) ->
                  auth.M.api_key = "provider-token"
              | _ -> false)
              &&
              match resolved_headers resolved with
              | Some headers ->
                  header headers "authorization"
                  = Some "Bearer provider-token"
              | None -> false)
          | Error _ -> false) );
  ]

(* ---------- models_endpoint_tests.rs (tool-search/command) ---------- *)

let endpoint_probes =
  [
    ( "tool_search_fallback_requires_the_default_codex_inference_route",
      safe (fun () ->
          let manager = manager_of (ref (Some (dummy_chatgpt ()))) in
          let supports configure =
            let info = configure (openai_info None) in
            EP.supports_tool_search_fallback
              (EP.openai_models_endpoint_new info (Some manager) None)
          in
          supports (fun info -> info)
          && supports (fun info ->
                 {
                   info with
                   Info.model_catalog_url =
                     Some "https://catalog.test/models";
                 })
          && supports (fun info ->
                 {
                   info with
                   Info.base_url =
                     Some (Info.chatgpt_codex_base_url ^ "/");
                 })
          && supports (fun info ->
                 {
                   info with
                   Info.base_url =
                     Some (Info.chatgpt_codex_base_url ^ "/.");
                 })
          && supports (fun info ->
                 {
                   info with
                   Info.base_url =
                     Some "https://chatgpt.com:443/backend-api/codex";
                 })
          && (not
                (supports (fun info ->
                     {
                       info with
                       Info.base_url =
                         Some "https://chatgpt.com:8443/backend-api/codex";
                     })))
          && (not
                (supports (fun info ->
                     {
                       info with
                       Info.base_url =
                         Some "https://proxy.test/backend-api/codex";
                     })))
          && not
               (supports (fun info ->
                    { info with Info.env_key = Some "CUSTOM_API_KEY" }))) );
    ( "command_auth_provider_reports_command_auth_without_cached_auth",
      safe (fun () ->
          let endpoint =
            EP.openai_models_endpoint_new (command_auth_info ()) None None
          in
          EP.has_command_auth endpoint
          &&
          let auth = M.api_key_auth_of_key "command-token" in
          match C.resolve_api_provider (command_auth_info ()) (Some auth) with
          | Ok api_provider ->
              api_provider.Codex_retry.base_url = "https://api.openai.com/v1"
          | Error _ -> false) );
    ( "provider_without_command_auth_reports_no_command_auth",
      safe (fun () ->
          let endpoint =
            EP.openai_models_endpoint_new (openai_info None) None None
          in
          not (EP.has_command_auth endpoint)) );
  ]

let probes =
  provider_probes @ bedrock_probes @ auth_probes @ bootstrap_probes
  @ identity_probes @ workspace_probes @ preparation_probes
  @ endpoint_probes

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
