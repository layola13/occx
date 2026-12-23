(* Provider long-tail, seventeenth continuation round, part C.
   Crate goldens registry, bin/main root adoption trace
   (provider side) and precision corners VI. See
   codex_provider_r17.ml for the copy-style reuse note. *)
module J = Codex_json
module C = Codex_connectors
module R17 = Codex_provider_r17
module R17b = Codex_provider_r17b
module R16b = Codex_provider_r16b
module R15b = Codex_provider_r15b
module R14 = Codex_provider_r14
module R13 = Codex_provider_r13
module R12 = Codex_provider_r12

open R17b

let starts_with = Codex_provider_r15.starts_with

(* Measured at 52baeae: (crate, .rs files, lines, test
   files, .snap files). Differing goldens never auto-accepted. *)
let goldens_registry_r17 =
  [ ("connectors", 22, 6324, 6, 0);
    ("statsig", 5, 959, 2, 0);
    ("cloud-config", 16, 5403, 5, 0);
    ("realtime-webrtc", 15, 2377, 7, 0);
    ("environment-id", 2, 68, 1, 0);
    ("http-headers-helper", 2, 193, 1, 0);
    ("response-debug-context", 1, 206, 0, 0) ]

let goldens_totals_r17 =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, _, s) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_r17

let goldens_registry_r17_valid =
  List.for_all
    (fun (_, files, lines, tests, snaps) ->
      files > 0 && lines > 0 && tests >= 0 && snaps = 0)
    goldens_registry_r17

(* bin/main root adoption trace, provider side (bin/main
   untouched): ordered phases binding r17 surfaces into the
   r12-r16 plans, forbidden shortcuts named. *)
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
     R17.sha1_hex "abc" = "a9993e364706816aba3e25717850c26c9cd0d89d");
    ("context key workspace gate",
     (R17.connector_runtime_context_key ~auth_present:false
        ~account_id:(Some "a") ~chatgpt_user_id:None
        ~is_workspace_account:true)
       .is_workspace_account
     = false);
    ("cache path hash shape",
     let path =
       R17.tools_cache_path
         { R17.codex_home = "/home/x";
           key = R17.context_key_personal (Some "a") None }
     in
     starts_with path "/home/x/cache/codex_apps_tools/"
     && String.length path
        = String.length "/home/x/cache/codex_apps_tools/" + 40 + 5);
    ("tools cache schema split",
     let snap scoped =
       { R17.tools = [];
         tool_list_meta = None;
         discovery_scope = [];
         model_scoped = scoped;
         refreshed_at = 0.0;
         generation = 0;
         tools_version = 0 }
     in
     J.get_int "schema_version" (R17.tools_disk_cache_to_json (snap false))
     = Some 4
     && J.get_int "schema_version" (R17.tools_disk_cache_to_json (snap true))
        = Some 5);
    ("tools cache rejects other schema",
     R17.tools_disk_cache_of_json ~modified_at:0.0
       (J.obj [ ("schema_version", J.int 3); ("tools", J.arr []) ])
     = None);
    ("noop persistence",
     R17.noop_persistence.load
       { R17.codex_home = "/x"; key = R17.context_key_personal None None }
       None R17.discovery_revision_default
     = None);
    ("publish stale returns live",
     let manager = R17.manager_without_cache () in
     let identity =
       { R17.codex_home = "/x"; key = R17.context_key_personal None None }
     in
     match R17.manager_context manager identity None with
     | None -> false
     | Some context ->
         let t1 = R17.context_begin_fetch context R17.Startup in
         let t2 = R17.context_begin_fetch context R17.Hard_refresh in
         let live, _ =
           R17.context_publish_runtime context t2 J.null [ J.str "a" ] None
             ~now:10.0
         in
         let stale, metric =
           R17.context_publish_runtime context t1 J.null [ J.str "b" ] None
             ~now:11.0
         in
         stale = live && List.assoc "result" (snd metric) = "stale");
    ("equal tools retain version",
     let manager = R17.manager_without_cache () in
     let identity =
       { R17.codex_home = "/x"; key = R17.context_key_personal None None }
     in
     match R17.manager_context manager identity None with
     | None -> false
     | Some context ->
         let context = R17.context_with_live_scope context "scope" in
         let t1 = R17.context_begin_fetch context R17.Startup in
         let first, _ =
           R17.context_publish_runtime context t1 J.null [ J.str "a" ] None
             ~now:1.0
         in
         let t2 = R17.context_begin_fetch context R17.Hard_refresh in
         let second, _ =
           R17.context_publish_runtime context t2 J.null [ J.str "a" ] None
             ~now:2.0
         in
         second.R17.tools_version = first.R17.tools_version
         && second.R17.generation > first.R17.generation);
    ("model scope filter",
     let manager = R17.manager_without_cache () in
     let identity =
       { R17.codex_home = "/x"; key = R17.context_key_personal None None }
     in
     match R17.manager_context manager identity None with
     | None -> false
     | Some context ->
         let context = R17.context_with_live_scope context "s" in
         let ticket = R17.context_begin_fetch context R17.Startup in
         ignore
           (R17.context_publish_runtime context ticket J.null [] None ~now:1.0);
         R17.context_load_snapshot context ~changed_during_load:false
         <> None);
    ("accessible collect merge",
     let apps =
       R17.collect_accessible_connectors
         [ { R17.tool_connector_id = "c1";
             tool_connector_name = None;
             tool_connector_description = None;
             tool_plugin_display_names = [ "B" ] };
           { R17.tool_connector_id = "c1";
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
       R17.parse_plugin_app_config
         {|{"apps":{"x":{"id":"c1","category":"  tools "},"y":{"id":"c2","category":" "}}}|}
     with
     | Ok [ a; b ] ->
         a.R17.declaration_category = Some "tools"
         && b.R17.declaration_category = None
     | _ -> false);
    ("snapshot disabled retain",
     let snap =
       R17.connector_snapshot_from_plugin_sources
         [ R17.plugin_source_from_connector_ids "p1" "One" [ "a"; "b" ];
           R17.plugin_source_from_connector_ids "p2" "Two" [ "b"; "c" ] ]
         [ "p2" ] []
     in
     snap.R17.snapshot_connector_ids = [ "a"; "b" ]
     && snap.R17.snapshot_disabled_ids = [ "c" ]);
    ("filter lazy directory",
     R17.filter_tool_suggest_discoverable_connectors
       ~directory:(fun () -> failwith "must not load")
       [ { (C.app_info_blank "a") with C.is_accessible = true } ]
       [ "a" ]
     = []);
    ("policy approval precedence",
     let config =
       { R17.apps_default = None;
         apps =
           [ ( "app",
               { R17.app_config_default with
                 app_default_tools_approval_mode = Some R17.Approval_prompt;
                 app_tools =
                   Some
                     [ ( "t",
                         { R17.tool_enabled = None;
                           tool_approval_mode = Some R17.Approval_approve;
                           tool_approvals_reviewer = None } ) ] } ) ] }
     in
     let evaluator = R17.evaluator_from_parts (Some config) None in
     (R17.evaluator_policy evaluator
        { R17.input_connector_id = Some "app";
          input_link_id = None;
          input_tool_name = "t";
          input_tool_title = None;
          input_destructive_hint = None;
          input_open_world_hint = None })
       .R17.policy_approval
     = R17.Approval_approve);
    ("policy destructive gate",
     let config =
       { R17.apps_default =
           Some
             { R17.default_enabled = true;
               default_destructive_enabled = false;
               default_open_world_enabled = true;
               default_tools_approval_mode = None;
               default_approvals_reviewer = None };
         apps = [] }
     in
     let evaluator = R17.evaluator_from_parts (Some config) None in
     not
       (R17.evaluator_policy evaluator
          { R17.input_connector_id = Some "app";
            input_link_id = None;
            input_tool_name = "t";
            input_tool_title = None;
            input_destructive_hint = None;
            input_open_world_hint = Some false })
         .R17.policy_enabled);
    ("requirements force disable",
     let evaluator =
       R17.evaluator_from_parts None
         (Some { R17.requirements_apps = [ ("app", (Some false, [])) ] })
     in
     not (R17.evaluator_app_enabled evaluator "app"));
    ("overlay order",
     R17.apps_config_overlay_prefixes
       [ ("beta", None, true, true, true);
         ("alpha", Some true, true, true, true);
         ("off", Some false, true, true, true) ]
       true
     = [ "plugins.beta.apps"; "plugins.alpha.apps"; "apps" ]);
    ("runtime projection",
     let evaluator = R17.evaluator_from_parts None None in
     match
       R17.installed_connector_runtime evaluator
         [ { R17.rt_connector_id = Some " b ";
             rt_connector_name = Some " Bee ";
             rt_tool_name = "t";
             rt_tool_title = None;
             rt_destructive_hint = Some false;
             rt_open_world_hint = Some false;
             rt_synthetic = false;
             rt_model_visible = true };
           { R17.rt_connector_id = Some "a";
             rt_connector_name = None;
             rt_tool_name = "t";
             rt_tool_title = None;
             rt_destructive_hint = None;
             rt_open_world_hint = None;
             rt_synthetic = true;
             rt_model_visible = true } ]
     with
     | [ row ] ->
         row.R17.installed_id = "b" && row.R17.installed_callable
         && row.R17.installed_runtime_name = Some "Bee"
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
    ("goldens totals", goldens_totals_r17 = (63, 15530, 0));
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

let r17_stack () =
  ( R12.precision_report (),
    R13.precision_r13_report (),
    R14.precision_r14_report,
    R15b.precision_r15_report (),
    R16b.precision_r16_report (),
    precision_r17_report () )
