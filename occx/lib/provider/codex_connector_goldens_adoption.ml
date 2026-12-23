(* Provider connector goldens adoption semantics.
   Crate goldens registry, bin/main root adoption trace
   (provider side) and precision corners VI. See
   codex_connector_runtime.ml for the copy-style reuse note. *)
module J = Codex_json
module C = Codex_connectors
module Connector_runtime = Codex_connector_runtime
module Statsig_cloud = Codex_statsig_cloud_config_webrtc
module Attachment_timing = Codex_attachment_diagnostics_timing
module Statsig_boundary = Codex_statsig_native_boundary
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter

open Statsig_cloud

let starts_with = Codex_analytics_events_traces.starts_with

(* Measured at 52baeae: (crate, .rs files, lines, test
   files, .snap files). Differing goldens never auto-accepted. *)
let goldens_registry_connector_runtime =
  [ ("connectors", 22, 6324, 6, 0);
    ("statsig", 5, 959, 2, 0);
    ("cloud-config", 16, 5403, 5, 0);
    ("realtime-webrtc", 15, 2377, 7, 0);
    ("environment-id", 2, 68, 1, 0);
    ("http-headers-helper", 2, 193, 1, 0);
    ("response-debug-context", 1, 206, 0, 0) ]

let goldens_totals_connector_runtime =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, _, s) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_connector_runtime

let goldens_registry_r17_valid =
  List.for_all
    (fun (_, files, lines, tests, snaps) ->
      files > 0 && lines > 0 && tests >= 0 && snaps = 0)
    goldens_registry_connector_runtime

(* bin/main root adoption trace, provider side (bin/main
   untouched): ordered phases binding connector_runtime surfaces into the
   live_interpreter-cloud_wire plans, forbidden shortcuts named. *)
let root_adoption_r17_phases =
  [ "connector_runtime_manager";
    "connector_disk_persistence";
    "connector_policy_evaluator";
    "statsig_runtime_start";
    "cloud_config_service";
    "config_server_resolution";
    "voice_helper_connect";
    "voice_session_start";
    "headers_helper_bind";
    "response_debug_bind" ]

let root_adoption_r17_forbidden =
  [ "link_ocaml_opencode_lib";
    "skip_discovery_revision";
    "publish_stale_generation";
    "accept_goldens_without_diff";
    "log_sdp_or_headers_helper_output";
    "reuse_cache_across_identity" ]

let root_trace_r17_validate trace =
  let rec go expected = function
    | [] -> if expected = [] then Ok () else Error "missing phase"
    | phase :: rest -> (
        match expected with
        | [] -> Error "unknown phase"
        | next :: expected_rest ->
            if phase = next then go expected_rest rest
            else if List.mem phase root_adoption_r17_phases then
              Error "out-of-order or duplicate phase"
            else Error "unknown phase")
  in
  go root_adoption_r17_phases trace

let precision_r17_checks =
  [ ("sha1 known vector",
     Connector_runtime.sha1_hex "abc" = "a9993e364706816aba3e25717850c26c9cd0d89d");
    ("context key workspace gate",
     (Connector_runtime.connector_runtime_context_key ~auth_present:false
        ~account_id:(Some "a") ~chatgpt_user_id:None
        ~is_workspace_account:true)
       .is_workspace_account
     = false);
    ("cache path hash shape",
     let path =
       Connector_runtime.tools_cache_path
         { Connector_runtime.codex_home = "/home/x";
           key = Connector_runtime.context_key_personal (Some "a") None }
     in
     starts_with path "/home/x/cache/codex_apps_tools/"
     && String.length path
        = String.length "/home/x/cache/codex_apps_tools/" + 40 + 5);
    ("tools cache schema split",
     let snap scoped =
       { Connector_runtime.tools = [];
         tool_list_meta = None;
         discovery_scope = [];
         model_scoped = scoped;
         refreshed_at = 0.0;
         generation = 0;
         tools_version = 0 }
     in
     J.get_int "schema_version" (Connector_runtime.tools_disk_cache_to_json (snap false))
     = Some 4
     && J.get_int "schema_version" (Connector_runtime.tools_disk_cache_to_json (snap true))
        = Some 5);
    ("tools cache rejects other schema",
     Connector_runtime.tools_disk_cache_of_json ~modified_at:0.0
       (J.obj [ ("schema_version", J.int 3); ("tools", J.arr []) ])
     = None);
    ("noop persistence",
     Connector_runtime.noop_persistence.load
       { Connector_runtime.codex_home = "/x"; key = Connector_runtime.context_key_personal None None }
       None Connector_runtime.discovery_revision_default
     = None);
    ("publish stale returns live",
     let manager = Connector_runtime.manager_without_cache () in
     let identity =
       { Connector_runtime.codex_home = "/x"; key = Connector_runtime.context_key_personal None None }
     in
     match Connector_runtime.manager_context manager identity None with
     | None -> false
     | Some context ->
         let t1 = Connector_runtime.context_begin_fetch context Connector_runtime.Startup in
         let t2 = Connector_runtime.context_begin_fetch context Connector_runtime.Hard_refresh in
         let live, _ =
           Connector_runtime.context_publish_runtime context t2 J.null [ J.str "a" ] None
             ~now:10.0
         in
         let stale, metric =
           Connector_runtime.context_publish_runtime context t1 J.null [ J.str "b" ] None
             ~now:11.0
         in
         stale = live && List.assoc "result" (snd metric) = "stale");
    ("equal tools retain version",
     let manager = Connector_runtime.manager_without_cache () in
     let identity =
       { Connector_runtime.codex_home = "/x"; key = Connector_runtime.context_key_personal None None }
     in
     match Connector_runtime.manager_context manager identity None with
     | None -> false
     | Some context ->
         let context = Connector_runtime.context_with_live_scope context "scope" in
         let t1 = Connector_runtime.context_begin_fetch context Connector_runtime.Startup in
         let first, _ =
           Connector_runtime.context_publish_runtime context t1 J.null [ J.str "a" ] None
             ~now:1.0
         in
         let t2 = Connector_runtime.context_begin_fetch context Connector_runtime.Hard_refresh in
         let second, _ =
           Connector_runtime.context_publish_runtime context t2 J.null [ J.str "a" ] None
             ~now:2.0
         in
         second.Connector_runtime.tools_version = first.Connector_runtime.tools_version
         && second.Connector_runtime.generation > first.Connector_runtime.generation);
    ("model scope filter",
     let manager = Connector_runtime.manager_without_cache () in
     let identity =
       { Connector_runtime.codex_home = "/x"; key = Connector_runtime.context_key_personal None None }
     in
     match Connector_runtime.manager_context manager identity None with
     | None -> false
     | Some context ->
         let context = Connector_runtime.context_with_live_scope context "s" in
         let ticket = Connector_runtime.context_begin_fetch context Connector_runtime.Startup in
         ignore
           (Connector_runtime.context_publish_runtime context ticket J.null [] None ~now:1.0);
         Connector_runtime.context_load_snapshot context ~changed_during_load:false
         <> None);
    ("accessible collect merge",
     let apps =
       Connector_runtime.collect_accessible_connectors
         [ { Connector_runtime.tool_connector_id = "c1";
             tool_connector_name = None;
             tool_connector_description = None;
             tool_plugin_display_names = [ "B" ] };
           { Connector_runtime.tool_connector_id = "c1";
             tool_connector_name = Some " Calendar ";
             tool_connector_description = Some " desc ";
             tool_plugin_display_names = [ "A"; "B" ] } ]
     in
     match apps with
     | [ app ] ->
         app.C.name = "Calendar" && app.C.plugin_display_names = [ "A"; "B" ]
         && app.C.is_accessible
     | _ -> false);
    ("plugin config category clean",
     match
       Connector_runtime.parse_plugin_app_config
         {|{"apps":{"x":{"id":"c1","category":"  tools "},"y":{"id":"c2","category":" "}}}|}
     with
     | Ok [ a; b ] ->
         a.Connector_runtime.declaration_category = Some "tools"
         && b.Connector_runtime.declaration_category = None
     | _ -> false);
    ("snapshot disabled retain",
     let snap =
       Connector_runtime.connector_snapshot_from_plugin_sources
         [ Connector_runtime.plugin_source_from_connector_ids "p1" "One" [ "a"; "b" ];
           Connector_runtime.plugin_source_from_connector_ids "p2" "Two" [ "b"; "c" ] ]
         [ "p2" ] []
     in
     snap.Connector_runtime.snapshot_connector_ids = [ "a"; "b" ]
     && snap.Connector_runtime.snapshot_disabled_ids = [ "c" ]);
    ("filter lazy directory",
     Connector_runtime.filter_tool_suggest_discoverable_connectors
       ~directory:(fun () -> failwith "must not load")
       [ { (C.app_info_blank "a") with C.is_accessible = true } ]
       [ "a" ]
     = []);
    ("policy approval precedence",
     let config =
       { Connector_runtime.apps_default = None;
         apps =
           [ ( "app",
               { Connector_runtime.app_config_default with
                 app_default_tools_approval_mode = Some Connector_runtime.Approval_prompt;
                 app_tools =
                   Some
                     [ ( "t",
                         { Connector_runtime.tool_enabled = None;
                           tool_approval_mode = Some Connector_runtime.Approval_approve;
                           tool_approvals_reviewer = None } ) ] } ) ] }
     in
     let evaluator = Connector_runtime.evaluator_from_parts (Some config) None in
     (Connector_runtime.evaluator_policy evaluator
        { Connector_runtime.input_connector_id = Some "app";
          input_link_id = None;
          input_tool_name = "t";
          input_tool_title = None;
          input_destructive_hint = None;
          input_open_world_hint = None })
       .Connector_runtime.policy_approval
     = Connector_runtime.Approval_approve);
    ("policy destructive gate",
     let config =
       { Connector_runtime.apps_default =
           Some
             { Connector_runtime.default_enabled = true;
               default_destructive_enabled = false;
               default_open_world_enabled = true;
               default_tools_approval_mode = None;
               default_approvals_reviewer = None };
         apps = [] }
     in
     let evaluator = Connector_runtime.evaluator_from_parts (Some config) None in
     not
       (Connector_runtime.evaluator_policy evaluator
          { Connector_runtime.input_connector_id = Some "app";
            input_link_id = None;
            input_tool_name = "t";
            input_tool_title = None;
            input_destructive_hint = None;
            input_open_world_hint = Some false })
         .Connector_runtime.policy_enabled);
    ("requirements force disable",
     let evaluator =
       Connector_runtime.evaluator_from_parts None
         (Some { Connector_runtime.requirements_apps = [ ("app", (Some false, [])) ] })
     in
     not (Connector_runtime.evaluator_app_enabled evaluator "app"));
    ("overlay order",
     Connector_runtime.apps_config_overlay_prefixes
       [ ("beta", None, true, true, true);
         ("alpha", Some true, true, true, true);
         ("off", Some false, true, true, true) ]
       true
     = [ "plugins.beta.apps"; "plugins.alpha.apps"; "apps" ]);
    ("runtime projection",
     let evaluator = Connector_runtime.evaluator_from_parts None None in
     match
       Connector_runtime.installed_connector_runtime evaluator
         [ { Connector_runtime.rt_connector_id = Some " b ";
             rt_connector_name = Some " Bee ";
             rt_tool_name = "t";
             rt_tool_title = None;
             rt_destructive_hint = Some false;
             rt_open_world_hint = Some false;
             rt_synthetic = false;
             rt_model_visible = true };
           { Connector_runtime.rt_connector_id = Some "a";
             rt_connector_name = None;
             rt_tool_name = "t";
             rt_tool_title = None;
             rt_destructive_hint = None;
             rt_open_world_hint = None;
             rt_synthetic = true;
             rt_model_visible = true } ]
     with
     | [ row ] ->
         row.Connector_runtime.installed_id = "b" && row.Connector_runtime.installed_callable
         && row.Connector_runtime.installed_runtime_name = Some "Bee"
     | _ -> false);
    ("statsig encoding gate",
     statsig_response_encoding_ok [ ("Content-Encoding", "Identity") ]
     && not (statsig_response_encoding_ok [ ("content-encoding", "gzip") ]));
    ("statsig body limit",
     statsig_collect_body ~limit:(Some 3) ~headers:[] [ "ab"; "cd" ]
     = Statsig_body_too_large { limit = 3; actual = 4 });
    ("statsig classify policy first",
     statsig_classify_failure Failure_policy_chain = ("policy", None)
     && statsig_classify_failure (Failure_sdk (Sdk_http 503))
        = ("http", Some 503));
    ("statsig sdk reason",
     statsig_sdk_reason "Network:Unrecognized" = "unrecognized"
     && statsig_sdk_reason "NoValues" = "no_values"
     && statsig_sdk_reason "Network" = "evaluated");
    ("statsig worker interval",
     (statsig_worker_step ~has_current:false ~failure:(Some "waiting_auth")
        ~published_ok:false)
       .step_emit_metric
     = false);
    ("statsig key gate",
     match
       statsig_start_plan ~sdk_key:"server-x"
         ~identity:Identity_installation ~bootstrap_tier:None
     with
     | Start_rejected _ -> true
     | _ -> false);
    ("cloud bundle shape",
     cloud_bundle_shape_tag
       (Some
          { bundle_config =
              [ { fragment_id = "1"; fragment_name = "n";
                  fragment_contents = "" } ];
            bundle_requirements = [] })
     = "enterprise_config");
    ("cloud cache sign verify",
     let payload =
       cloud_cache_payload_json ~cached_at_rfc3339:"t0"
         ~expires_at_rfc3339:"t1" ~user_id:(Some "u")
         ~account_id:(Some "a") ~bundle_json:(J.obj [])
     in
     let bytes = J.to_string payload in
     cloud_verify_cache_signature bytes (cloud_sign_cache_payload bytes)
     && not
          (cloud_verify_cache_signature (bytes ^ " ")
             (cloud_sign_cache_payload bytes)));
    ("cloud cache expiry gate",
     cloud_cache_load_verdict ~user_id:(Some "u") ~account_id:(Some "a")
       ~file:
         (Ok
            ( { payload_version = 1;
                payload_user_id = Some "u";
                payload_account_id = Some "a";
                payload_expires_at = 10.0 },
              true ))
       ~now:10.0
     = Error Cache_expired);
    ("plan eligibility",
     plan_requires_managed_config "enterprise"
     && plan_requires_managed_config "edu_plus"
     && not (plan_requires_managed_config "plus"));
    ("cloud retry exhausted",
     let outcome, metrics =
       cloud_fetch_with_retries ~trigger:"startup"
         ~fetch:(fun _ -> Error (Bundle_retryable_request (Some 500)))
         ~validate:(fun _ -> Ok ()) ~cache:(fun _ -> ())
         ~sleep:(fun _ -> ()) ~backoff_seconds:(fun _ -> 1)
     in
     (match outcome with Cloud_fetch_failed _ -> true | _ -> false)
     && List.length metrics = cloud_bundle_max_attempts + 1);
    ("cloud auth recovery loop",
     let calls = ref 0 in
     match
       cloud_fetch_with_auth_recovery
         ~fetch:(fun () ->
           incr calls;
           if !calls = 1 then
             Error (Bundle_unauthorized { status = Some 401; message = "m" })
           else Ok { bundle_config = []; bundle_requirements = [] })
         ~recover:(fun _ _ -> Ok true)
         ~on_unauthorized:(fun _ -> ())
     with
     | Ok _ -> !calls = 2
     | Error _ -> false);
    ("discovery client id gate",
     match
       resolve_oauth_verdict
         ~configured:
           (Oauth_discover
              { client_id = None;
                device_authorization_url = None;
                scopes = None })
         ~metadata:
           (Some
              { authorization_endpoint = "https://a";
                token_endpoint = "https://t";
                device_authorization_endpoint = Ok None;
                resource_scopes = [] })
     with
     | Error _ -> true
     | Ok _ -> false);
    ("config server namespace stable",
     config_server_cache_namespace ~config_bundle_url:"https://x/bundle"
       ~credential_id:None
     = config_server_cache_namespace ~config_bundle_url:"https://x/bundle"
         ~credential_id:None
     && String.length
          (config_server_cache_namespace ~config_bundle_url:"https://x"
             ~credential_id:(Some "c"))
        = 64);
    ("voice frame round trip",
     match voice_encode_frame Msg_ready with
     | Ok frame -> voice_decode_frame frame = Ok (Some Msg_ready)
     | Error _ -> false);
    ("voice frame trailing rejected",
     match voice_encode_frame Msg_ready with
     | Ok frame ->
         voice_decode_frame (frame ^ "x")
         = Error "invalid voice frame length"
     | Error _ -> false);
    ("voice deny unknown fields",
     voice_message_of_json
       (J.obj [ ("type", J.str "ready"); ("extra", J.int 1) ])
     = None);
    ("voice bootstrap event",
     call_bootstrap_event ~thread_id:"t" ~model:"m"
     = {|{"type":"application.event","event":{"type":"application.call.bootstrap","app":{"product":"codex","model":"m"},"app_prewarm":{"thread_id":"t"}}}|});
    ("helper exit gaps",
     helper_exit_stage_of_code 34 = None
     && helper_exit_stage_of_code 39 = Some "send");
    ("voice reader chunk bound",
     let reader = voice_reader_create () in
     voice_reader_feed reader "" = Error "invalid voice helper output chunk");
    ("voice child env allowlist",
     let env = voice_child_environment [ ("home", "/h"); ("SECRET_X", "s") ] in
     List.mem ("home", "/h") env
     && not (List.mem_assoc "SECRET_X" env)
     && List.mem ("GST_REGISTRY", "/dev/null") env);
    ("startup controls drain",
     voice_startup_controls_verdict [ `Controls; `Controls ] = Ok 2
     && voice_startup_controls_verdict [ `Answer ]
        = Error "voice startup control sequence invalid");
    ("voice lock paths",
     voice_lock_paths "/tmp/voice.lock"
     = ("/tmp/voice.call", "/tmp/voice.request"));
    ("headers helper duplicates",
     parse_headers_helper_output {|{"X-A":"1","x-a":"2"}|}
     = Error "headers helper returned duplicate header names");
    ("headers helper sensitive",
     match parse_headers_helper_output {|{"X-A":"1"}|} with
     | Ok [ ("x-a", "1", true) ] -> true
     | _ -> false);
    ("response debug preferred id",
     let context =
       extract_response_debug_context
         [ ("x-request-id", "");
           ("x-oai-request-id", "req-1");
           ("cf-ray", "ray-1") ]
     in
     context.debug_request_id = Some "req-1"
     && context.debug_cf_ray = Some "ray-1");
    ("telemetry body omitted",
     telemetry_api_error_message `Rate_limit_exceeded
     = "rate limit exceeded");
    ("goldens totals", goldens_totals_connector_runtime = (63, 15530, 0));
    ("goldens registry valid", goldens_registry_r17_valid);
    ("root trace validator",
     root_trace_r17_validate root_adoption_r17_phases = Ok ()
     && (match root_trace_r17_validate [ "cloud_config_service" ] with
         | Error _ -> true
         | Ok () -> false)) ]

let precision_r17_report () =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_r17_checks

let connector_runtime_stack () =
  ( Live_interpreter.precision_report (),
    Cloud_oauth.precision_r13_report (),
    Analytics_otel.precision_r14_report,
    Statsig_boundary.precision_r15_report (),
    Attachment_timing.precision_r16_report (),
    precision_r17_report () )
