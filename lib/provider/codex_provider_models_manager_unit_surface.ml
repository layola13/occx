(* Provider unit-test surface, models-manager catalog cluster
   registry.  Semantic 1:1 pins beyond the 423 cases registered
   in UNIT-TEST-VERDICT.md (denominator 1,254): manager_tests.rs
   remainder (42 of 48; namespaced-suffix 3, priority sort,
   build_available_models and bundled round-trip were registered
   in round one) plus api_key_discovery_tests (3),
   cache_identity_tests (2) and catalog_origin_tests (3).
   Lion four-class split: pure semantic 14 (static default/info,
   origin selection, access-program matching), mock IO 36
   (tempdir file cache + typed mock endpoint queue driving the
   production manager load/refresh/etag/invalidate entries),
   blocked arms: catalog lookup metric tuples and the try-lock
   busy row (process-wide metrics/lock surface; the catalog
   behavior and outcome sources pin here), implementation
   detail 0.  Negative rows are permanent: another identity's
   catalog is never served, access rejection invalidates until
   a successful refresh, discovery opt-out hides fetched and
   cached catalogs, explicit catalogs match exact ids only. *)

module M = Codex_models
module MR = Codex_models_refresh
module G = Codex_gateway_discovery
module J = Codex_json
module T = Codex_transport

let registry_count = 50

let client_version = "1.2.3"
let base_url = "https://example.invalid/backend-api/codex"

let remote_model_json slug display priority visibility =
  J.obj
    [
      ("slug", J.str slug);
      ("display_name", J.str display);
      ("description", J.str (display ^ " desc"));
      ("default_reasoning_level", J.str "medium");
      ( "supported_reasoning_levels",
        J.arr
          [
            J.obj [ ("effort", J.str "low"); ("description", J.str "low") ];
            J.obj
              [ ("effort", J.str "medium"); ("description", J.str "medium") ];
          ] );
      ("shell_type", J.str "shell_command");
      ("visibility", J.str visibility);
      ("minimal_client_version", J.arr [ J.int 0; J.int 1; J.int 0 ]);
      ("supported_in_api", J.bool true);
      ("priority", J.int priority);
      ("upgrade", J.Null);
      ( "model_messages",
        J.obj
          [
            ("instructions_template", J.str "base instructions");
            ("approvals", J.Null);
            ("auto_review", J.Null);
            ("permissions", J.Null);
          ] );
      ("support_verbosity", J.bool false);
      ("default_verbosity", J.Null);
      ("apply_patch_tool_type", J.Null);
      ( "truncation_policy",
        J.obj [ ("mode", J.str "bytes"); ("limit", J.int 10000) ] );
      ("supports_image_detail_original", J.bool false);
      ("context_window", J.int 272000);
      ("max_context_window", J.int 272000);
      ("experimental_supported_tools", J.arr []);
    ]

let model_of_json json =
  match M.models_response_of_json (J.obj [ ("models", J.arr [ json ]) ]) with
  | Ok [ model ] -> model
  | _ -> failwith "remote model fixture"

let remote_model slug display priority =
  model_of_json (remote_model_json slug display priority "list")

let remote_model_vis slug display priority visibility =
  model_of_json (remote_model_json slug display priority visibility)

let access_programs cyber daybreak =
  J.obj
    [
      ("daybreak_availability", J.str daybreak);
      ("has_unknown_cyber_programs", J.bool false);
      ("cyber", J.arr (List.map J.str cyber));
    ]

let slugs models = List.map (fun (m : M.model_info) -> m.slug) models

let bundled_models () =
  match M.bundled_models () with Ok models -> models | Error _ -> []

let bundled_slugs () = slugs (bundled_models ())

let home_counter = ref 0

let temp_home () =
  incr home_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut7-models-%d-%d" (Unix.getpid ()) !home_counter)
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

type endpoint_response =
  | Models of M.model_info list * string option
  | Http_error of int
  | Typed_error of MR.fetch_error

let make_endpoint responses =
  let queue = ref responses in
  let fetch_count = ref 0 in
  let send (_request : T.http_request) =
    incr fetch_count;
    let response =
      match !queue with
      | [] -> Models ([], None)
      | head :: rest ->
          queue := rest;
          head
    in
    match response with
    | Models (models, etag) ->
        Ok
          {
            T.status = 200;
            headers =
              (match etag with Some etag -> [ ("etag", etag) ] | None -> []);
            body = J.to_string (M.models_response_to_json models);
          }
    | Http_error status -> Ok { T.status; headers = []; body = "" }
    | Typed_error error -> Error error
  in
  (send, fetch_count)

let typed_error ?status ?(credentials_rejected = false) message : MR.fetch_error
    =
  { MR.status; message; credentials_rejected }

let make_manager ~home ?(source = MR.Default_catalog) ?(gateway = false)
    ?(identity = ref (Some "test-provider")) ?(chatgpt = ref true)
    ?(api_auth = ref false) ?(backend = ref true) ?(command = false)
    ?(supports_api = true) ?(discovery = true) ?(cache = true)
    ?bundled_auth ?(tool_search = false) ?(skip_seed = false) () =
  MR.create_manager ~codex_home:home ~source ~supports_gateway:gateway
    ~remote_only_auth:!chatgpt ~identity:(fun () -> !identity)
    ~supports_api_key_models:supports_api ~has_command_auth:command
    ~uses_api_key_auth:(fun () -> !api_auth)
    ~uses_codex_backend:(fun () -> !backend)
    ~has_chatgpt_account:(fun () -> !chatgpt) ~cache_enabled:cache
    ~api_key_discovery_enabled:discovery ~skip_bundled_seed:skip_seed
    ?bundled_model_auth:bundled_auth
    ~supports_tool_search_fallback:tool_search ()

let refresh manager send strategy =
  MR.refresh_available_models_with_typed manager ~send ~strategy ~base_url
    ~client_version ~headers:[]

let initialize manager send =
  MR.initialize_catalog_with_typed manager ~send ~base_url ~client_version
    ~headers:[]

let hint manager send hint =
  MR.refresh_if_new_etag manager
    ~send:(fun request ->
      match send request with
      | Ok response -> Ok response
      | Error (error : MR.fetch_error) -> Error error.message)
    ~hint ~base_url ~client_version ~headers:[]

let outcome_source = function
  | Ok (outcome : MR.refresh_outcome) ->
      Some
        (match outcome.source with
        | `Cache -> "cache"
        | `Remote -> "remote"
        | `Bundled -> "bundled"
        | `In_memory -> "in_memory"
        | `Disabled -> "disabled")
  | Error _ -> None

let outcome_slugs = function
  | Ok (outcome : MR.refresh_outcome) -> slugs outcome.models
  | Error _ -> [ "<error>" ]

let snapshot_slugs manager = slugs (MR.snapshot_models manager)

let default_config : MR.models_manager_config =
  {
    model_context_window = None;
    model_auto_compact_token_limit = None;
    tool_output_token_limit = None;
    base_instructions = None;
    personality = None;
    model_catalog = None;
  }

let cache_entry ?(identity = Some "test-provider") ?etag
    ?(version = Some client_version) ?(fetched_at = Unix.gettimeofday ())
    models : M.models_cache_entry =
  { M.fetched_at; etag; client_version = version; identity; models }

let stored_entry home =
  match MR.load_cache home with Ok entry -> entry | Error _ -> None

let mutate_cache home f =
  match stored_entry home with
  | Some entry -> ignore (MR.store_cache home (f entry))
  | None -> ()

let safe probe = try probe () with _ -> false

let cache_probes =
  [
    ( "file_cache_implements_models_cache_contract",
      safe (fun () ->
          let home = temp_home () in
          let model =
            {
              (remote_model "file-cached" "File Cached" 0) with
              M.available_access_programs =
                Some (access_programs [ "standard" ] "enrollment_required");
            }
          in
          let entry =
            cache_entry ~etag:"file-etag" [ model ]
          in
          MR.store_cache home entry = Ok ()
          &&
          match stored_entry home with
          | Some loaded ->
              slugs loaded.M.models = [ "file-cached" ]
              && loaded.M.etag = Some "file-etag"
              && loaded.M.identity = Some "test-provider"
              && loaded.M.client_version = Some client_version
              && (List.hd loaded.M.models).M.available_access_programs
                 = model.M.available_access_programs
              && abs_float (loaded.M.fetched_at -. entry.M.fetched_at) < 2.0
          | None -> false) );
    ( "file_cache_refresh_ttl_renews_expired_entry_without_serving_it_stale",
      safe (fun () ->
          let home = temp_home () in
          let expired_at = Unix.gettimeofday () -. 3600.0 in
          let model = remote_model "expired-file-cache" "Expired" 0 in
          ignore
            (MR.store_cache home
               (cache_entry ~etag:"expired-etag" ~fetched_at:expired_at
                  [ model ]));
          let send, fetch_count = make_endpoint [ Models ([ model ], None) ] in
          let manager = make_manager ~home () in
          (* Expired entry is not served: OnlineIfUncached fetches. *)
          let fetched = refresh manager send M.Online_if_uncached in
          let not_stale =
            outcome_source fetched = Some "remote" && !fetch_count = 1
          in
          (* TTL renewal on the expired entry itself. *)
          ignore
            (MR.store_cache home
               (cache_entry ~etag:"expired-etag" ~fetched_at:expired_at
                  [ model ]));
          MR.refresh_cache_ttl ~codex_home:home ~client_version
            ~identity:"test-provider" ~etag:"expired-etag";
          not_stale
          &&
          match stored_entry home with
          | Some loaded ->
              loaded.M.fetched_at > expired_at
              && slugs loaded.M.models = [ "expired-file-cache" ]
              && loaded.M.etag = Some "expired-etag"
          | None -> false) );
    ( "manager_without_cache_fetches_on_every_refresh",
      safe (fun () ->
          let home = temp_home () in
          let remote = remote_model "remote" "Remote" 0 in
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote ], None); Models ([ remote ], None) ]
          in
          let manager = make_manager ~home ~cache:false () in
          let first = refresh manager send M.Online_if_uncached in
          let second = refresh manager send M.Online_if_uncached in
          outcome_slugs first = [ "remote" ]
          && outcome_slugs second = [ "remote" ]
          && snapshot_slugs manager = [ "remote" ]
          && !fetch_count = 2) );
    ( "injected_cache_hit_avoids_remote_fetch",
      safe (fun () ->
          let home = temp_home () in
          let cached = remote_model "cached" "Cached" 0 in
          ignore
            (MR.store_cache home (cache_entry ~etag:"cached-etag" [ cached ]));
          let send, fetch_count =
            make_endpoint [ Models ([ remote_model "remote" "Remote" 0 ], None) ]
          in
          let manager = make_manager ~home () in
          let catalog = refresh manager send M.Online_if_uncached in
          outcome_slugs catalog = [ "cached" ]
          && outcome_source catalog = Some "cache"
          && !fetch_count = 0) );
    ( "injected_cache_read_error_falls_back_and_persists_remote_models",
      safe (fun () ->
          let home = temp_home () in
          let oc = open_out_bin (M.cache_path home) in
          output_string oc "{not json";
          close_out oc;
          let remote = remote_model "remote" "Remote" 0 in
          let send, fetch_count = make_endpoint [ Models ([ remote ], None) ] in
          let manager = make_manager ~home () in
          let catalog = refresh manager send M.Online_if_uncached in
          outcome_slugs catalog = [ "remote" ]
          && !fetch_count = 1
          &&
          match stored_entry home with
          | Some stored ->
              slugs stored.M.models = [ "remote" ]
              && stored.M.identity = Some "test-provider"
              && stored.M.etag = None
              && stored.M.client_version = Some client_version
          | None -> false) );
    ( "injected_cache_write_error_does_not_fail_remote_refresh",
      safe (fun () ->
          (* codex_home is a regular file: cache store fails. *)
          let home = Filename.concat (temp_home ()) "not-a-dir" in
          let oc = open_out_bin home in
          close_out oc;
          let remote = remote_model "remote" "Remote" 0 in
          let send, fetch_count = make_endpoint [ Models ([ remote ], None) ] in
          let manager = make_manager ~home () in
          let catalog = refresh manager send M.Online in
          let initialized = initialize manager send in
          let origins = G.manager_catalog_with_origins manager in
          outcome_slugs catalog = [ "remote" ]
          && outcome_source initialized = Some "in_memory"
          && List.map
               (fun (entry : G.catalog_model) ->
                 (entry.catalog_model_info.slug, entry.catalog_model_origin))
               origins
             = [ ("remote", MR.Provider_origin) ]
          && !fetch_count = 1) );
    ( "initialization_retains_loaded_catalogs_including_empty_responses",
      safe (fun () ->
          List.for_all
            (fun models ->
              let home = temp_home () in
              let send, fetch_count =
                make_endpoint [ Models (models, None) ]
              in
              let manager =
                make_manager ~home ~source:MR.Explicit_provider_catalog
                  ~skip_seed:true ()
              in
              let empty_before = snapshot_slugs manager = [] in
              ignore (initialize manager send);
              ignore (initialize manager send);
              empty_before
              && snapshot_slugs manager = slugs models
              && !fetch_count = 1)
            [ []; [ remote_model "remote" "Remote" 0 ] ]) );
    ( "etag_hint_counts_one_outcome_per_comparison",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint
              [
                Models ([], Some "current");
                Typed_error (typed_error "request timeout");
              ]
          in
          let manager = make_manager ~home ~cache:false ~chatgpt:(ref false) () in
          let results = ref [] in
          let apply hint_value =
            results :=
              hint manager send (M.Catalog_etag hint_value) :: !results
          in
          apply "current";
          apply "current";
          let after_match = !fetch_count = 1 in
          apply "different";
          let after_mismatch = !fetch_count = 2 in
          let disabled_send, disabled_count = make_endpoint [] in
          let disabled =
            make_manager ~home:(temp_home ()) ~cache:false
              ~chatgpt:(ref false) ~backend:(ref false) ()
          in
          disabled.MR.entry <- { disabled.MR.entry with M.etag = Some "old" };
          results :=
            hint disabled disabled_send (M.Catalog_etag "new") :: !results;
          disabled.MR.entry <-
            { disabled.MR.entry with M.identity = Some "other-provider" };
          results :=
            hint disabled disabled_send (M.Catalog_etag "old") :: !results;
          let count value =
            List.length (List.filter (fun r -> r = Some value) !results)
          in
          after_match && after_mismatch && !disabled_count = 0
          && count "match" = 1 && count "mismatch" = 2
          && count "no_baseline" = 2) );
    ( "model_etag_refreshes_changed_and_untagged_provider_rows",
      safe (fun () ->
          let home = temp_home () in
          let selected =
            { (remote_model "selected" "Selected" 0) with M.model_etag = Some "old" }
          in
          let legacy = remote_model "legacy" "Legacy" 1 in
          let updated = { selected with M.model_etag = Some "new" } in
          let tagged = { legacy with M.model_etag = Some "first" } in
          ignore
            (MR.store_cache home
               (cache_entry ~etag:"catalog" [ selected; legacy ]));
          let send, fetch_count =
            make_endpoint
              [
                Models ([ selected; tagged ], None);
                Models ([ updated ], None);
              ]
          in
          let manager = make_manager ~home ~chatgpt:(ref false) () in
          ignore (refresh manager send M.Online_if_uncached);
          let bundled_slug = List.hd (bundled_slugs ()) in
          List.iter
            (fun (slug, etag) ->
              ignore
                (hint manager send (M.Model_etag { slug; etag })))
            [
              ("selected", "old");
              (bundled_slug, "new");
              ("absent", "new");
              ("selected-test", "different-slug");
              ("custom/selected", "different-slug");
            ];
          let no_fetch = !fetch_count = 0 in
          manager.MR.entry <-
            { manager.MR.entry with M.identity = Some "other" };
          ignore
            (hint manager send
               (M.Model_etag { slug = "selected"; etag = "new" }));
          ignore
            (hint manager send
               (M.Model_etag { slug = "legacy"; etag = "first" }));
          let identity_no_fetch = !fetch_count = 0 in
          manager.MR.entry <-
            { manager.MR.entry with M.identity = Some "test-provider" };
          ignore
            (hint manager send
               (M.Model_etag { slug = "legacy"; etag = "first" }));
          ignore
            (hint manager send
               (M.Model_etag { slug = "legacy"; etag = "first" }));
          let first_refresh_stored =
            match stored_entry home with
            | Some stored -> slugs stored.M.models = [ "selected"; "legacy" ]
            | None -> false
          in
          let one_fetch = !fetch_count = 1 in
          ignore
            (hint manager send
               (M.Model_etag { slug = "selected"; etag = "new" }));
          ignore
            (hint manager send
               (M.Model_etag { slug = "selected"; etag = "new" }));
          no_fetch && identity_no_fetch && one_fetch && first_refresh_stored
          && !fetch_count = 2
          &&
          match stored_entry home with
          | Some stored ->
              slugs stored.M.models = [ "selected" ]
              && (List.hd stored.M.models).M.model_etag = Some "new"
          | None -> false) );
    ( "injected_cache_ttl_refresh_preserves_cached_payload",
      safe (fun () ->
          let home = temp_home () in
          let cached = remote_model "cached" "Cached" 0 in
          (* Past half the TTL so the file cache renews, still
             fresh enough to load (upstream injected cache renews
             unconditionally; file semantics pin here). *)
          let cached_at = Unix.gettimeofday () -. 200.0 in
          ignore
            (MR.store_cache home
               (cache_entry ~etag:"cached-etag" ~fetched_at:cached_at
                  [ cached ]));
          let send, _ = make_endpoint [] in
          let manager =
            make_manager ~home ~chatgpt:(ref false) ~api_auth:(ref true)
              ~backend:(ref false) ()
          in
          MR.set_api_key_model_discovery_enabled manager true;
          ignore (refresh manager send M.Online_if_uncached);
          ignore (hint manager send (M.Catalog_etag "cached-etag"));
          match stored_entry home with
          | Some stored ->
              stored.M.fetched_at > cached_at
              && stored.M.etag = Some "cached-etag"
              && stored.M.client_version = Some client_version
              && slugs stored.M.models = [ "cached" ]
          | None -> false) );
  ]

let static_manager models =
  {
    G.static_models = models;
    static_origin = MR.Explicit_config_origin;
  }

let static_default models requested allow =
  G.static_get_default_model ~model:requested
    ~allow_provider_model_fallback:allow
    ~available:(G.static_list_models (static_manager models)
                  ~uses_codex_backend:false)

let info_probes =
  [
    ( "static_manager_preserves_supported_requested_model_when_fallback_is_allowed",
      safe (fun () ->
          static_default
            [
              remote_model "provider-default" "Default" 0;
              remote_model "provider-supported" "Supported" 1;
            ]
            (Some "provider-supported") true
          = "provider-supported") );
    ( "static_manager_falls_back_from_unsupported_requested_model_when_allowed",
      safe (fun () ->
          static_default
            [
              remote_model "provider-default" "Default" 0;
              remote_model "provider-supported" "Supported" 1;
            ]
            (Some "unsupported") true
          = "provider-default") );
    ( "static_manager_preserves_unsupported_requested_model_when_fallback_is_disabled",
      safe (fun () ->
          static_default
            [ remote_model "provider-default" "Default" 0 ]
            (Some "unsupported") false
          = "unsupported") );
    ( "static_manager_uses_empty_default_when_fallback_is_allowed_and_catalog_is_empty",
      safe (fun () -> static_default [] (Some "unsupported") true = "") );
    ( "dynamic_manager_preserves_requested_model_when_fallback_is_allowed",
      safe (fun () ->
          let send, fetch_count = make_endpoint [] in
          let manager = make_manager ~home:(temp_home ()) () in
          ignore send;
          G.get_default_model ~model:(Some "unsupported") ~available:[]
          = "unsupported"
          && snapshot_slugs manager = bundled_slugs ()
          && !fetch_count = 0) );
    ( "get_model_info_tracks_metadata_origin",
      safe (fun () ->
          let manager = make_manager ~home:(temp_home ()) () in
          let known_slug = List.hd (snapshot_slugs manager) in
          let config =
            { default_config with base_instructions = Some "Custom instructions" }
          in
          let known = G.manager_get_model_info manager known_slug config in
          let unknown =
            G.manager_get_model_info manager "model-that-does-not-exist" config
          in
          known.catalog_model_origin = MR.Bundled_origin
          && known.catalog_model_info.slug = known_slug
          && unknown.catalog_model_origin = MR.Unknown_origin
          && unknown.catalog_model_info.slug = "model-that-does-not-exist"
          && M.instructions_template unknown.catalog_model_info
             = Some "Custom instructions") );
    ( "get_model_info_applies_long_context_override_to_bundled_gpt_5_6_models",
      safe (fun () ->
          let manager = make_manager ~home:(temp_home ()) () in
          let config =
            { default_config with model_context_window = Some 1000000L }
          in
          List.for_all
            (fun slug ->
              let info = G.manager_get_model_info manager slug config in
              let expected =
                G.manager_get_model_info manager slug default_config
              in
              info.catalog_model_info
              = {
                  expected.catalog_model_info with
                  M.context_window = Some 872000L;
                })
            [ "gpt-5.6-sol"; "gpt-5.6-terra"; "gpt-5.6-luna" ]) );
    ( "get_model_info_uses_custom_catalog",
      safe (fun () ->
          let overlay =
            {
              (remote_model "gpt-overlay" "Overlay" 0) with
              M.supports_image_detail_original = true;
            }
          in
          let manager = static_manager [ overlay ] in
          let info =
            G.static_get_model_info manager "gpt-overlay-experiment"
              default_config
          in
          let config =
            { default_config with model_context_window = Some 128000L }
          in
          let overridden =
            G.static_get_model_info manager "gpt-overlay-experiment" config
          in
          info.catalog_model_info.slug = "gpt-overlay-experiment"
          && info.catalog_model_info.display_name = "Overlay"
          && info.catalog_model_info.context_window = Some 272000L
          && info.catalog_model_info.supports_image_detail_original
          && info.catalog_model_origin = MR.Explicit_config_origin
          && overridden.catalog_model_info
             = { info.catalog_model_info with M.context_window = Some 128000L })
    );
    ( "fresh_provider_models_requires_a_current_unexpired_provider_snapshot",
      safe (fun () ->
          let home = temp_home () in
          let model =
            {
              (remote_model_vis "provider-only" "Provider only" 1 "hide") with
              M.available_access_programs =
                Some (access_programs [ "standard" ] "unavailable_for_model");
            }
          in
          let send, fetch_count =
            make_endpoint [ Models ([ model ], None) ]
          in
          let manager = make_manager ~home () in
          let before = MR.fresh_provider_models manager = None in
          ignore (refresh manager send M.Online);
          let fresh =
            Option.map slugs (MR.fresh_provider_models manager)
            = Some [ "provider-only" ]
            && G.manager_confirms_access_programs manager model
          in
          (match manager.MR.catalog_updates with
          | Some catalog ->
              manager.MR.catalog_updates <-
                Some { catalog with MR.refreshed_identity = "another-account" }
          | None -> ());
          let wrong_identity =
            MR.fresh_provider_models manager = None
            && not (G.manager_confirms_access_programs manager model)
          in
          (match manager.MR.catalog_updates with
          | Some catalog ->
              manager.MR.catalog_updates <-
                Some
                  {
                    catalog with
                    MR.refreshed_identity = "test-provider";
                    refreshed_fetched_at = Unix.gettimeofday () -. 3600.0;
                  }
          | None -> ());
          before && fresh && wrong_identity
          && MR.fresh_provider_models manager = None
          && not (G.manager_confirms_access_programs manager model)
          && !fetch_count = 1) );
    ( "refresh_available_models_uses_remote_only_catalog_for_chatgpt_auth",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "chatgpt-visible" "Visible" 0 ], None) ]
          in
          let manager = make_manager ~home:(temp_home ()) () in
          let result = refresh manager send M.Online_if_uncached in
          Result.is_ok result
          && snapshot_slugs manager = [ "chatgpt-visible" ]
          && !fetch_count = 1) );
    ( "refresh_available_models_uses_cached_remote_only_catalog_for_chatgpt_auth",
      safe (fun () ->
          let home = temp_home () in
          let send, _ =
            make_endpoint
              [ Models ([ remote_model "chatgpt-cached" "Cached" 0 ], None) ]
          in
          let fetch_manager = make_manager ~home () in
          ignore (refresh fetch_manager send M.Online_if_uncached);
          let cache_send, cache_count = make_endpoint [] in
          let cache_manager = make_manager ~home () in
          ignore (refresh cache_manager cache_send M.Online_if_uncached);
          snapshot_slugs cache_manager = [ "chatgpt-cached" ]
          && !cache_count = 0) );
    ( "custom_endpoint_omitting_a_bundled_model_keeps_synthetic_metadata",
      safe (fun () ->
          let send, _ =
            make_endpoint
              [ Models ([ remote_model "chatgpt-authoritative" "Info" 0 ], None) ]
          in
          let manager = make_manager ~home:(temp_home ()) () in
          let bundled_slug = List.hd (bundled_slugs ()) in
          ignore (refresh manager send M.Online_if_uncached);
          let info =
            G.manager_get_model_info manager bundled_slug default_config
          in
          info.catalog_model_info.slug = bundled_slug
          && info.catalog_model_origin = MR.Unknown_origin) );
    ( "refresh_available_models_preserves_bundled_catalog_for_empty_chatgpt_remote",
      safe (fun () ->
          let send, _ = make_endpoint [ Models ([], None) ] in
          let manager = make_manager ~home:(temp_home ()) () in
          ignore (refresh manager send M.Online_if_uncached);
          snapshot_slugs manager = bundled_slugs ()) );
    ( "refresh_available_models_merges_hidden_only_chatgpt_remote_with_bundled_catalog",
      safe (fun () ->
          let hidden =
            remote_model_vis "chatgpt-hidden-only" "Hidden" 0 "hide"
          in
          let send, _ = make_endpoint [ Models ([ hidden ], None) ] in
          let manager = make_manager ~home:(temp_home ()) () in
          ignore (refresh manager send M.Online_if_uncached);
          snapshot_slugs manager = bundled_slugs () @ [ "chatgpt-hidden-only" ])
    );
    ( "refresh_available_models_keeps_merging_for_custom_api_auth",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "api-auth-visible" "Visible" 0 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ()) ~command:true
              ~chatgpt:(ref false) ~api_auth:(ref true) ~backend:(ref false) ()
          in
          ignore (refresh manager send M.Online_if_uncached);
          snapshot_slugs manager = bundled_slugs () @ [ "api-auth-visible" ]
          && !fetch_count = 1) );
  ]

let authoritative_manager home =
  make_manager ~home ~source:MR.Explicit_provider_catalog ~command:true
    ~chatgpt:(ref false) ~backend:(ref false) ()

let refresh_probes =
  [
    ( "authoritative_catalog_preserves_hidden_models_and_matches_exact_ids",
      safe (fun () ->
          let model = remote_model_vis "gpt-6-sol" "Provider" 0 "hide" in
          let send, _ = make_endpoint [ Models ([ model ], None) ] in
          let manager = authoritative_manager (temp_home ()) in
          let catalog = refresh manager send M.Online in
          outcome_slugs catalog = [ "gpt-6-sol" ]
          && List.for_all
               (fun unknown ->
                 let info =
                   G.manager_get_model_info manager unknown default_config
                 in
                 info.catalog_model_origin = MR.Unknown_origin
                 && info.catalog_model_info
                    = (G.construct_model_info_bundled unknown None
                         default_config)
                        .catalog_model_info)
               [ "gpt-6-sol-other"; "namespace/gpt-6-sol" ]) );
    ( "authoritative_catalog_access_rejection_invalidates_cache_until_refresh_succeeds",
      safe (fun () ->
          let errors =
            [
              Http_error 401;
              Http_error 403;
              Typed_error
                (typed_error ~credentials_rejected:true "credentials revoked");
              Typed_error
                (typed_error ~credentials_rejected:true "login required");
            ]
          in
          List.for_all
            (fun error ->
              let home = temp_home () in
              let model = remote_model "provider-model" "Provider" 0 in
              let send, _ =
                make_endpoint
                  [ Models ([ model ], None); error; Models ([ model ], None) ]
              in
              let manager = authoritative_manager home in
              let initial = refresh manager send M.Online in
              let rejected = refresh manager send M.Online in
              let offline = refresh manager send M.Offline in
              let invalidated =
                outcome_slugs initial = [ "provider-model" ]
                && Result.is_error rejected
                && outcome_slugs offline = []
                && MR.refreshed_model_catalog manager = None
                && snapshot_slugs manager = []
              in
              let restarted = authoritative_manager home in
              let restarted_offline = refresh restarted send M.Offline in
              let recovered =
                refresh restarted send M.Online_if_uncached
              in
              invalidated
              && outcome_slugs restarted_offline = []
              && outcome_slugs recovered = [ "provider-model" ])
            errors) );
    ( "authoritative_catalog_refresh_failure_preserves_snapshot_and_freshness",
      safe (fun () ->
          let errors =
            [
              Typed_error (typed_error "request timeout");
              Typed_error (typed_error "network unavailable");
              Http_error 429;
              Http_error 503;
              Http_error 404;
              Typed_error (typed_error "malformed catalog");
              Typed_error (typed_error "login in progress");
            ]
          in
          List.for_all
            (fun error ->
              let home = temp_home () in
              let model =
                {
                  (remote_model "provider-model" "Provider" 0) with
                  M.supports_search_tool = true;
                  context_window = Some 1000000L;
                }
              in
              let send, fetch_count =
                make_endpoint
                  [
                    Models ([ model ], Some "last-successful-etag");
                    error;
                    Models ([], None);
                  ]
              in
              let manager = authoritative_manager home in
              let initial = refresh manager send M.Online in
              let refreshed_before = MR.refreshed_model_catalog manager in
              let info_before =
                G.manager_get_model_info manager "provider-model"
                  default_config
              in
              let stored_before = stored_entry home in
              ignore (hint manager send (M.Catalog_etag "new-etag"));
              let preserved =
                outcome_slugs initial = [ "provider-model" ]
                && snapshot_slugs manager = [ "provider-model" ]
                && G.manager_get_model_info manager "provider-model"
                     default_config
                   = info_before
                && manager.MR.entry.M.etag = Some "last-successful-etag"
                && stored_entry home = stored_before
                && MR.refreshed_model_catalog manager = refreshed_before
              in
              let restarted = authoritative_manager home in
              let restarted_catalog =
                refresh restarted send M.Online_if_uncached
              in
              let empty = refresh manager send M.Online in
              preserved
              && outcome_slugs restarted_catalog = [ "provider-model" ]
              && !fetch_count = 3
              && outcome_slugs empty = []
              &&
              match stored_entry home with
              | Some stored -> stored.M.models = []
              | None -> false)
            errors) );
    ( "failed_discovery_does_not_reuse_a_catalog_from_another_identity",
      safe (fun () ->
          let home = temp_home () in
          let stored =
            cache_entry ~identity:(Some "previous-provider-or-account")
              ~etag:"previous-etag"
              [ remote_model "private-model" "Private" 0 ]
          in
          ignore (MR.store_cache home stored);
          let send, _ =
            make_endpoint [ Typed_error (typed_error "request timeout") ]
          in
          let manager = authoritative_manager home in
          let result = refresh manager send M.Online_if_uncached in
          Result.is_error result
          && snapshot_slugs manager = []
          &&
          match stored_entry home with
          | Some loaded ->
              slugs loaded.M.models = [ "private-model" ]
              && loaded.M.identity = Some "previous-provider-or-account"
          | None -> false) );
    ( "refresh_available_models_uses_cache_when_fresh",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "cached" "Cached" 5 ], None) ]
          in
          let manager = make_manager ~home:(temp_home ()) () in
          ignore (refresh manager send M.Online_if_uncached);
          ignore (refresh manager send M.Online_if_uncached);
          snapshot_slugs manager = [ "cached" ] && !fetch_count = 1) );
    ( "online_refresh_updates_access_programs_with_unchanged_etag",
      safe (fun () ->
          let home = temp_home () in
          let granted =
            {
              (remote_model "access-programs" "Access" 0) with
              M.available_access_programs =
                Some
                  (access_programs [ "standard"; "daybreak_blue" ] "available");
            }
          in
          let revoked =
            {
              granted with
              M.available_access_programs =
                Some (access_programs [] "available");
            }
          in
          let send, fetch_count =
            make_endpoint
              [
                Models ([ granted ], Some "stable-catalog-etag");
                Models ([ revoked ], Some "stable-catalog-etag");
              ]
          in
          let manager = make_manager ~home () in
          List.for_all
            (fun model ->
              let presets =
                match refresh manager send M.Online with
                | Ok _ ->
                    G.manager_list_models manager ~uses_codex_backend:true
                | Error _ -> []
              in
              let listed =
                match presets with
                | [ preset ] ->
                    preset.MR.preset_model = "access-programs"
                    && preset.MR.preset_is_default
                    && preset.MR.preset_available_access_programs
                       = model.M.available_access_programs
                | _ -> false
              in
              let fresh =
                Option.map slugs (MR.fresh_provider_models manager)
                = Some [ "access-programs" ]
                && G.manager_confirms_access_programs manager granted
                   = (model = granted)
                && snapshot_slugs manager = [ "access-programs" ]
                && manager.MR.entry.M.etag = Some "stable-catalog-etag"
              in
              mutate_cache home (fun entry ->
                  { entry with M.fetched_at = Unix.gettimeofday () -. 3600.0 });
              ignore (hint manager send (M.Catalog_etag "stable-catalog-etag"));
              let cache_send, cache_count = make_endpoint [] in
              let cache_manager = make_manager ~home () in
              let cached_presets =
                match refresh cache_manager cache_send M.Online_if_uncached with
                | Ok _ ->
                    G.manager_list_models cache_manager
                      ~uses_codex_backend:true
                | Error _ -> []
              in
              listed && fresh
              && (match cached_presets with
                 | [ preset ] ->
                     preset.MR.preset_available_access_programs
                     = model.M.available_access_programs
                 | _ -> false)
              && !cache_count = 0
              && MR.fresh_provider_models cache_manager = None
              && not (G.manager_confirms_access_programs cache_manager granted)
              && cache_manager.MR.entry.M.etag = Some "stable-catalog-etag")
            [ granted; revoked ]
          && !fetch_count = 2) );
    ( "refresh_available_models_refetches_when_cache_stale",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint
              [
                Models ([ remote_model "stale" "Stale" 1 ], None);
                Models ([ remote_model "fresh" "Fresh" 9 ], None);
              ]
          in
          let manager = make_manager ~home () in
          ignore (refresh manager send M.Online_if_uncached);
          mutate_cache home (fun entry ->
              { entry with M.fetched_at = Unix.gettimeofday () -. 3600.0 });
          ignore (refresh manager send M.Online_if_uncached);
          snapshot_slugs manager = [ "fresh" ] && !fetch_count = 2) );
    ( "refresh_available_models_refetches_when_version_mismatch",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint
              [
                Models ([ remote_model "old" "Old" 1 ], None);
                Models ([ remote_model "new" "New" 2 ], None);
              ]
          in
          let manager = make_manager ~home () in
          ignore (refresh manager send M.Online_if_uncached);
          mutate_cache home (fun entry ->
              {
                entry with
                M.client_version = Some (client_version ^ "-mismatch");
              });
          ignore (refresh manager send M.Online_if_uncached);
          snapshot_slugs manager = [ "new" ] && !fetch_count = 2) );
    ( "refresh_available_models_drops_removed_remote_models",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint
              [
                Models ([ remote_model "remote-old" "Old" 1 ], None);
                Models ([ remote_model "remote-new" "New" 1 ], None);
              ]
          in
          let manager = make_manager ~home () in
          ignore (refresh manager send M.Online_if_uncached);
          (* Zero-TTL cache upstream; expire the entry here. *)
          mutate_cache home (fun entry ->
              { entry with M.fetched_at = Unix.gettimeofday () -. 3600.0 });
          ignore (refresh manager send M.Online_if_uncached);
          let available =
            G.manager_list_models manager ~uses_codex_backend:true
          in
          List.exists
            (fun (p : MR.model_preset) -> p.preset_model = "remote-new")
            available
          && not
               (List.exists
                  (fun (p : MR.model_preset) -> p.preset_model = "remote-old")
                  available)
          && !fetch_count = 2) );
    ( "refresh_available_models_skips_network_without_auth",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "dynamic-noauth" "NoAuth" 1 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ()) ~chatgpt:(ref false)
              ~backend:(ref false) ()
          in
          let result = refresh manager send M.Online in
          Result.is_ok result
          && not (List.mem "dynamic-noauth" (snapshot_slugs manager))
          && !fetch_count = 0) );
    ( "refresh_available_models_fetches_when_external_api_key_overrides_chatgpt_auth",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "dynamic-external" "External" 1 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ())
              ~identity:(ref (Some "ApiKey")) ~chatgpt:(ref false)
              ~api_auth:(ref true) ~backend:(ref false) ()
          in
          let result = refresh manager send M.Online in
          Result.is_ok result
          && snapshot_slugs manager = [ "dynamic-external" ]
          && !fetch_count = 1) );
    ( "refresh_available_models_uses_cached_chatgpt_when_external_api_key_is_unresolved",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "dynamic-unresolved" "Unres" 1 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ())
              ~identity:(ref (Some "Chatgpt")) ()
          in
          let result = refresh manager send M.Online in
          Result.is_ok result
          && List.mem "dynamic-unresolved" (snapshot_slugs manager)
          && !fetch_count = 1) );
    ( "refresh_available_models_fetches_with_chatgpt_auth_tokens",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "dynamic-tokens" "Tokens" 1 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ())
              ~identity:(ref (Some "ChatgptAuthTokens")) ()
          in
          let result = refresh manager send M.Online in
          Result.is_ok result
          && List.mem "dynamic-tokens" (snapshot_slugs manager)
          && !fetch_count = 1) );
    ( "static_manager_reads_latest_auth_mode",
      safe (fun () ->
          let chatgpt_only =
            {
              (remote_model "chatgpt-only" "ChatGPT" 0) with
              M.supported_in_api = false;
            }
          in
          let manager =
            static_manager [ chatgpt_only; remote_model "api-model" "API" 1 ]
          in
          let preset_slugs presets =
            List.map (fun (p : MR.model_preset) -> p.preset_model) presets
          in
          preset_slugs
            (G.static_list_models manager ~uses_codex_backend:true)
          = [ "chatgpt-only"; "api-model" ]
          && preset_slugs
               (G.static_list_models manager ~uses_codex_backend:false)
             = [ "api-model" ]) );
    ( "catalog_lookup_records_one_final_outcome_per_caller",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint
              [ Models ([], None); Typed_error (typed_error "timeout") ]
          in
          let manager = authoritative_manager home in
          let sources = ref [] in
          let record result =
            sources := outcome_source result :: !sources;
            result
          in
          let offline = record (refresh manager send M.Offline) in
          let cold = record (refresh manager send M.Online_if_uncached) in
          let initialized = record (initialize manager send) in
          let warm = record (refresh manager send M.Online_if_uncached) in
          let online = refresh manager send M.Online in
          outcome_slugs offline = []
          && outcome_slugs cold = []
          && outcome_slugs initialized = []
          && outcome_slugs warm = []
          && Result.is_error online
          && snapshot_slugs manager = []
          && G.manager_list_models manager ~uses_codex_backend:false = []
          && List.rev !sources
             = [
                 Some "in_memory";
                 Some "remote";
                 Some "in_memory";
                 Some "cache";
               ]
          && !fetch_count = 2) );
    ( "unavailable_gateway_catalog_records_error_with_bundled_fallback",
      safe (fun () ->
          let send, _ =
            make_endpoint [ Typed_error (typed_error "request timeout") ]
          in
          let manager =
            make_manager ~home:(temp_home ()) ~gateway:true ~cache:false
              ~chatgpt:(ref false) ~backend:(ref false) ()
          in
          let result = refresh manager send M.Online_if_uncached in
          outcome_source result = Some "bundled"
          && outcome_slugs result = bundled_slugs ()) );
    ( "catalog_lookup_attributes_a_replaced_snapshot_to_core_memory",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint [ Models ([], None); Models ([], None) ]
          in
          let manager = make_manager ~home ~chatgpt:(ref false) () in
          let fetched = refresh manager send M.Online_if_uncached in
          let cached = refresh manager send M.Online_if_uncached in
          let offline = refresh manager send M.Offline in
          outcome_source fetched = Some "remote"
          && outcome_source cached = Some "cache"
          && outcome_source offline = Some "cache"
          && outcome_slugs offline = bundled_slugs ()
          && !fetch_count = 1) );
  ]

let submodule_probes =
  [
    ( "api_key_discovery_disabled_preserves_command_auth_discovery_and_merging",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "command-auth" "Command" 0 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ()) ~cache:false ~command:true
              ~chatgpt:(ref false) ~api_auth:(ref true) ~backend:(ref false)
              ~discovery:false ()
          in
          let catalog = refresh manager send M.Online in
          outcome_slugs catalog = bundled_slugs () @ [ "command-auth" ]
          && !fetch_count = 1) );
    ( "disabled_discovery_records_bypass_for_cold_and_initialized_catalogs",
      safe (fun () ->
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "dynamic" "Dynamic" 0 ], None) ]
          in
          let manager =
            make_manager ~home:(temp_home ()) ~cache:false
              ~chatgpt:(ref false) ~api_auth:(ref true) ~backend:(ref false)
              ~discovery:false ()
          in
          List.for_all
            (fun initialized ->
              if initialized then begin
                MR.set_api_key_model_discovery_enabled manager true;
                ignore (initialize manager send);
                MR.set_api_key_model_discovery_enabled manager false
              end;
              let init_result = initialize manager send in
              let in_memory = refresh manager send M.In_memory in
              let online = refresh manager send M.Online_if_uncached in
              outcome_source init_result = Some "disabled"
              && outcome_source in_memory = Some "disabled"
              && outcome_source online = Some "disabled"
              && outcome_slugs online = bundled_slugs ()
              && snapshot_slugs manager = bundled_slugs ()
              && !fetch_count = if initialized then 1 else 0)
            [ false; true ]) );
    ( "api_key_discovery_flag_controls_fetches_and_cached_catalogs",
      safe (fun () ->
          let home = temp_home () in
          let send, fetch_count =
            make_endpoint
              [ Models ([ remote_model "dynamic" "Dynamic" 0 ], None) ]
          in
          let make discovery =
            make_manager ~home ~chatgpt:(ref false) ~api_auth:(ref true)
              ~backend:(ref false) ~discovery ()
          in
          let manager = make false in
          let bundled_slug = List.hd (bundled_slugs ()) in
          let overrides =
            {
              default_config with
              base_instructions = Some "Instructions for this request only";
            }
          in
          let overridden =
            G.manager_get_model_info manager bundled_slug overrides
          in
          let plain =
            G.manager_get_model_info manager bundled_slug default_config
          in
          let override_isolated =
            M.instructions_template overridden.catalog_model_info
            = Some "Instructions for this request only"
            && overridden.catalog_model_origin = MR.Bundled_origin
            && plain.catalog_model_info.slug = bundled_slug
            && M.instructions_template plain.catalog_model_info
               <> Some "Instructions for this request only"
          in
          let disabled_strategies =
            List.for_all
              (fun strategy ->
                outcome_slugs (refresh manager send strategy)
                = bundled_slugs ())
              [ M.Online; M.Online_if_uncached; M.Offline ]
            && !fetch_count = 0
          in
          let manager = make true in
          let fetched = refresh manager send M.Online in
          let dynamic_info =
            G.manager_get_model_info manager "dynamic" default_config
          in
          let enabled =
            outcome_slugs fetched = [ "dynamic" ]
            && !fetch_count = 1
            && dynamic_info.catalog_model_origin = MR.Provider_origin
            && dynamic_info.catalog_model_info.slug = "dynamic"
          in
          MR.set_api_key_model_discovery_enabled manager false;
          let rolled_back =
            outcome_slugs (refresh manager send M.Online) = bundled_slugs ()
            && snapshot_slugs manager = bundled_slugs ()
            && (G.manager_get_model_info manager "dynamic" default_config)
                 .catalog_model_origin
               = MR.Unknown_origin
            && !fetch_count = 1
          in
          let restarted =
            List.for_all
              (fun enabled_flag ->
                let restarted = make enabled_flag in
                let expected =
                  if enabled_flag then [ "dynamic" ] else bundled_slugs ()
                in
                List.for_all
                  (fun strategy ->
                    outcome_slugs (refresh restarted send strategy) = expected)
                  [ M.Offline; M.Online_if_uncached ]
                && snapshot_slugs restarted = expected)
              [ false; true ]
          in
          override_isolated && disabled_strategies && enabled && rolled_back
          && restarted && !fetch_count = 1) );
    ( "mismatched_and_legacy_cache_entries_fetch_the_current_catalog",
      safe (fun () ->
          List.for_all
            (fun identity ->
              let home = temp_home () in
              ignore
                (MR.store_cache home
                   (cache_entry ~identity ~etag:"old-etag"
                      [ remote_model "stale" "Stale" 0 ]));
              let send, fetch_count =
                make_endpoint
                  [ Models ([ remote_model "current" "Current" 0 ], None) ]
              in
              let manager = make_manager ~home () in
              let initialized = initialize manager send in
              let in_memory = refresh manager send M.In_memory in
              outcome_source initialized = Some "remote"
              && outcome_slugs in_memory = [ "current" ]
              && !fetch_count = 1)
            [ None; Some "other-provider-or-account" ]) );
    ( "matching_etag_cannot_renew_a_different_identity_or_catalog",
      safe (fun () ->
          let home = temp_home () in
          let expired_at = Unix.gettimeofday () -. 3600.0 in
          List.for_all
            (fun (identity, etag, version) ->
              let stored =
                cache_entry ~identity:(Some identity) ~etag
                  ~version:(Some version) ~fetched_at:expired_at
                  [ remote_model "model" "Model" 0 ]
              in
              ignore (MR.store_cache home stored);
              MR.refresh_cache_ttl ~codex_home:home ~client_version
                ~identity:"first-account" ~etag:"etag";
              match stored_entry home with
              | Some loaded ->
                  abs_float (loaded.M.fetched_at -. expired_at) < 2.0
                  && loaded.M.identity = Some identity
                  && loaded.M.etag = Some etag
                  && loaded.M.client_version = Some version
                  && slugs loaded.M.models = [ "model" ]
              | None -> false)
            [
              ("other-account", "etag", client_version);
              ("first-account", "new-etag", client_version);
              ("first-account", "etag", "other-version");
            ]) );
    ( "catalog_origins_survive_reload_and_auth_change",
      safe (fun () ->
          List.for_all
            (fun (slug, reviewer_origin) ->
              let home = temp_home () in
              let identity = ref (Some "Chatgpt") in
              let model = remote_model_vis slug "Gateway" 0 "hide" in
              let send, fetch_count =
                make_endpoint [ Models ([ model ], None); Models ([], None) ]
              in
              let manager =
                make_manager ~home ~identity ~discovery:true ()
              in
              let bundled_catalog = G.manager_catalog_with_origins manager in
              let before =
                MR.refreshed_model_catalog manager = None
                && List.for_all
                     (fun (e : G.catalog_model) ->
                       e.catalog_model_origin = MR.Bundled_origin)
                     bundled_catalog
              in
              ignore (refresh manager send M.Online);
              let catalog = G.manager_catalog_with_origins manager in
              let origin_of catalog slug =
                Option.map
                  (fun (e : G.catalog_model) -> e.catalog_model_origin)
                  (List.find_opt
                     (fun (e : G.catalog_model) ->
                       e.catalog_model_info.slug = slug)
                     catalog)
              in
              let fetched =
                Option.map slugs (MR.refreshed_model_catalog manager)
                = Some [ slug ]
                && origin_of catalog slug = Some MR.Provider_origin
                && origin_of catalog "codex-auto-review"
                   = Some reviewer_origin
              in
              let restarted = make_manager ~home ~identity () in
              ignore (refresh restarted send M.Offline);
              let restarted_catalog =
                G.manager_catalog_with_origins restarted
              in
              let catalog_pairs catalog =
                List.map
                  (fun (e : G.catalog_model) ->
                    (e.catalog_model_info.slug, e.catalog_model_origin))
                  catalog
              in
              let reloaded =
                catalog_pairs restarted_catalog = catalog_pairs catalog
                && !fetch_count = 1
                && MR.refreshed_model_catalog restarted = None
                && (G.manager_get_model_info restarted
                      ("gateway/" ^ slug ^ "-variant") default_config)
                     .catalog_model_origin
                   = MR.Provider_origin
              in
              ignore (refresh restarted send M.Online);
              let emptied =
                catalog_pairs (G.manager_catalog_with_origins restarted)
                = catalog_pairs bundled_catalog
              in
              identity := Some "ApiKey";
              let auth_changed =
                MR.refreshed_model_catalog manager = None
                && catalog_pairs (G.manager_catalog_with_origins manager)
                   = catalog_pairs bundled_catalog
                && !fetch_count = 2
                && (G.manager_get_model_info manager "codex-auto-review"
                      default_config)
                     .catalog_model_origin
                   = MR.Bundled_origin
              in
              before && fetched && reloaded && emptied && auth_changed)
            [
              ("codex-auto-review", MR.Provider_origin);
              ("gateway-model", MR.Bundled_origin);
            ]) );
    ( "static_catalog_records_its_supplied_origin",
      safe (fun () ->
          let model = remote_model "reviewer" "Reviewer" 0 in
          List.for_all
            (fun origin ->
              let manager =
                { G.static_models = [ model ]; static_origin = origin }
              in
              let info =
                G.static_get_model_info manager "namespace/reviewer-variant"
                  default_config
              in
              info.catalog_model_info
              = { model with M.slug = "namespace/reviewer-variant" }
              && info.catalog_model_origin = origin
              && G.static_catalog manager
                 = [
                     {
                       G.catalog_model_info = model;
                       catalog_model_origin = origin;
                     };
                   ])
            [
              MR.Bundled_origin;
              MR.Provider_origin;
              MR.Explicit_config_origin;
            ]) );
    ( "refreshing_retained_originators_keeps_catalog_notifications_isolated",
      safe (fun () ->
          let root_send, root_count =
            make_endpoint
              [ Models ([ remote_model "root-model" "Root" 0 ], None) ]
          in
          let work_send, work_count =
            make_endpoint
              [ Models ([ remote_model "work-model" "Work" 0 ], None) ]
          in
          let root =
            make_manager ~home:(temp_home ()) ~cache:false
              ~chatgpt:(ref false) ()
          in
          let work =
            make_manager ~home:(temp_home ()) ~cache:false
              ~chatgpt:(ref false) ()
          in
          ignore (refresh root root_send M.Online);
          let root_generation = root.MR.generation in
          ignore (refresh work work_send M.Online);
          Option.map slugs (MR.refreshed_model_catalog root)
          = Some [ "root-model" ]
          && Option.map slugs (MR.refreshed_model_catalog work)
             = Some [ "work-model" ]
          && root.MR.generation = root_generation
          && !root_count = 1 && !work_count = 1) );
  ]

let probes = cache_probes @ info_probes @ refresh_probes @ submodule_probes

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
