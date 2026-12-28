(* Provider statsig native boundary semantics.
   Statsig SDK boundary, native media/platform boundary,
   telemetry root adoption, crate goldens and precision
   corners IV. See codex_analytics_events_traces.ml for scope and the
   copy-style reuse note (sqrequest subprocess engine, no
   ocaml_opencode_lib link, credential-shaped constants not
   transcribed, transcription only). *)
module Analytics_events = Codex_analytics_events_traces
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter
let starts_with = Analytics_events.starts_with
let lowercase = Analytics_events.lowercase
(* ================================================================== *)
(* 10. Statsig SDK boundary (external statsig_client crate)           *)
(* ================================================================== *)
(* The SDK is oai-statsig-rust-client 0.1.1 (default-features =
   false), imported as statsig_client; its internals are not in
   this repo, so only the used surface and its observable
   contract are transcribed. Client construction:
   StatsigClient::with_options(sdk_key, user, options) where
   options chain with_initialize_url / with_log_event_url /
   with_sdk_exception_url / with_disable_all_logging /
   with_environment_tier / with_runtime_handle /
   with_http_client / with_disable_all_caching(true). *)
let statsig_sdk_crate = ("oai-statsig-rust-client", "0.1.1", "statsig_client")
let statsig_initialize_url = "https://ab.chatgpt.com/v1/initialize"
let statsig_log_event_url = "https://ab.chatgpt.com/v1/rgstr"
let statsig_sdk_exception_url = "https://ab.chatgpt.com/v1/sdk_exception"
let statsig_evaluation_timeout_s = 10
let statsig_initialize_retry_interval_s = 60
let statsig_refresh_interval_s = 600
let statsig_shutdown_timeout_s = 2
(* sdk_key must start "client-" with a non-empty suffix; the key
   value itself is credential-shaped and never transcribed. *)
let statsig_sdk_key_shape_valid key =
  starts_with key "client-" && String.length key > String.length "client-"
let statsig_sdk_key_error = "Statsig requires a client SDK key"
(* Bootstrap (ChatGPT auth): backend statsig_bootstrap returns a
   JSON string parsed as { user: { ...StatsigUser flattened,
   statsigEnvironment?: StatsigEnvironment } }; the raw bytes go
   to initialize_local(UpdateStrategy::Bootstrap(bytes)) — no
   initialize request. API-key/installation: anonymous user +
   initialize_with_opts { timeout 10s, FreshValuePolicy::
   RequireFresh }. Refresh: update_user_with_opts(current_state
   ().user().clone(), same opts). Shutdown: shutdown_with_opts
   { timeout 2s }, result ignored. *)
let statsig_bootstrap_shape =
  [ "user"; "statsigEnvironment"; "tier (environment.get, default production)" ]
let statsig_init_strategy = function
  | `Bootstrap _ -> "initialize_local(UpdateStrategy::Bootstrap(bytes))"
  | `Direct -> "initialize_with_opts(RequireFresh, 10s)"
(* Tier: environment tier or "production"; sent on every direct
   request so refresh cannot drop production-only gates that
   matched at bootstrap. *)
let statsig_tier = function Some tier -> tier | None -> "production"
(* Reads are local: get_feature_gate(name).value() /
   get_dynamic_config(name).value() (cloned map), each with
   details().reason() mapped by sdk_reason; defaults false /
   empty map with reason pre_setup (no runtime, incl. disabled),
   bootstrap_in_progress, identity_changed, or the failure
   category published by a failed bootstrap. *)
let statsig_sdk_reason reason =
  let n = String.length reason and suffix = ":Unrecognized" in
  if n >= String.length suffix
     && String.sub reason (n - String.length suffix) (String.length suffix)
        = suffix
  then "unrecognized"
  else if reason = "NoValues" || reason = "Uninitialized" then "no_values"
  else "evaluated"
let statsig_read_reasons =
  [ "pre_setup"; "bootstrap_in_progress"; "identity_changed"; "unrecognized";
    "no_values"; "evaluated"; "shutdown" ]
(* Anonymous user: id "ua-{stable_id}", custom ids stableID and
   source_surface_stable_id, app_version, customs auth_method
   (apikey|anonymous), auth_status=logged_out, brand_name,
   codex_window_type, systemName, systemVersion, locale. *)
let anonymous_user_shape ~stable_id ~auth_method =
  [ ("user_id", "ua-" ^ stable_id); ("stableID", stable_id);
    ("source_surface_stable_id", stable_id); ("auth_method", auth_method);
    ("auth_status", "logged_out") ]
(* Unsupported sign-in methods bail before SDK construction;
   auth changing mid-setup fails both the owner lookup and the
   post-init is_current check with the same wording. *)
let statsig_unsupported_auth_error =
  "This Codex sign-in method is unsupported by Statsig"
let statsig_auth_changed_error =
  "Codex authentication changed during Statsig setup"
(* HttpClient trait boundary (lib.rs): the SDK calls the codex
   adapter with NetworkOptions; identity Accept-Encoding is
   forced and non-identity responses refused (analytics_otel). Exposure
   logging toggles with_disable_all_logging(!enabled). *)
let statsig_exposure_logging_option ~enabled = not enabled
(* ================================================================== *)
(* 11. Native media/platform boundary                                 *)
(* ================================================================== *)
(* voice-host (audio sink/track, capture worker, devices,
   playback/playout, processing, transport; windows_capture_
   clock) and realtime-webrtc (client/session/voice_call,
   linux_alsa, message_reader, protocol, helper_exit) execute
   media only in the helper process / on their OS. The provider
   line owns only the boundary semantics already transcribed
   (helper exit stages, budgets, session close) plus platform
   arms below; no media stack is reimplemented here. *)
let native_media_crates =
  [ ("voice-host", 36, 6692); ("realtime-webrtc", 15, 2377) ]
let native_platform_arms =
  [ ("macos", "HttpExporterTransport::MacosRustls + once TLS warning");
    ("linux", "realtime-webrtc linux_alsa audio backend");
    ("windows", "voice-host windows_capture_clock");
    ("all", "gethostname -> host.name (logs resource only)") ]
(* Telemetry root adoption (extends analytics_otel checklist): provider
   construction/shutdown order above is the root contract;
   bin/main remains integrator-owned and untouched. *)
let telemetry_root_adoption_analytics_events =
  [ "build provider via scope admission, never ad-hoc exporters";
    "validate attributes/tracestate before global installation";
    "install global tracer+propagator only on successful build";
    "disabled settings install noop tracer and clear tracestate";
    "shutdown at most once: tracer, metrics, logger, helper";
    "shutdown_with_timeout only via the prepared worker thread";
    "gateway auth only on the exact bound endpoint, one 401 retry";
    "statsig reads stay local; refresh keeps RequireFresh";
    "analytics facts enter only through the reducer dispatch";
    "OTLP binary bodies use the protobuf builders, JSON otherwise" ]
(* ================================================================== *)
(* 12. Crate goldens registry extension (measured at 52baeae)         *)
(* ================================================================== *)
let goldens_registry_analytics_events =
  [ ("analytics", 36, 20554, 0); ("otel", 59, 14409, 0);
    ("statsig", 5, 959, 0); ("voice-host", 36, 6692, 0);
    ("realtime-webrtc", 15, 2377, 0) ]
let goldens_totals_analytics_events =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, s) -> (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_analytics_events
(* Differing goldens in these crates are never auto-accepted
   (live_interpreter acceptance rule, executed not re-derived). *)
let golden_diff_decision_analytics_events = Live_interpreter.precision_report
(* ================================================================== *)
(* 13. Precision corners, fourth table                                 *)
(* ================================================================== *)
let precision_r15_checks =
  [ ("wire tables non-empty spellings",
     List.for_all
       (fun t -> List.for_all (fun (_, w) -> w <> "" && w = lowercase w) t)
       Analytics_events.all_wire_tables);
    ("fact variants", List.length Analytics_events.analytics_fact_variants = 15);
    ("custom fact variants", List.length Analytics_events.custom_analytics_fact_variants = 29);
    ("event schemas", List.length Analytics_events.event_schemas = 37);
    ("skill event_type", Analytics_events.event_type_of_variant "SkillInvocation"
                         = Some "skill_invocation");
    ("isolated only accepted-lines",
     Analytics_events.should_send_in_isolated_request "AcceptedLineFingerprints"
     && not (Analytics_events.should_send_in_isolated_request "TurnEvent"));
    ("api-key gate option vs empty",
     Analytics_events.can_send_with_api_key_auth ~variant:"PluginUsed" ~plugin_id:(Some "")
     && not
          (Analytics_events.can_send_with_api_key_auth ~variant:"ArtifactOperation"
             ~plugin_id:(Some "")));
    ("measurement identifier bounds",
     Analytics_events.valid_plugin_measurement_identifier "a"
     && not (Analytics_events.valid_plugin_measurement_identifier "1a")
     && not (Analytics_events.valid_plugin_measurement_identifier (String.make 65 'a')));
    ("voice window inclusive",
     Analytics_events.voice_session_id_at ~active:None
       ~recent:[ { session_id = Some "s"; started_at = 10; closed_at = Some 20 } ]
       20
     = Some "s");
    ("tool counts dedupe",
     (Analytics_events.record_tool_item
        (Analytics_events.record_tool_item Analytics_events.empty_tool_counts (`Collab_agent_tool_call "x"))
        (`Collab_agent_tool_call "x"))
       .total
     = 1);
    ("duration skew none",
     Analytics_events.observed_duration_ms ~started_at_ms:10 ~completed_at_ms:9 = None);
    ("sandbox managed split",
     Analytics_events.sandbox_policy_mode ~profile:`Managed ~full_disk_write:true
       ~network_enabled:false ~writable_roots_empty:false
     = "external_sandbox");
    ("provider scope rejects logs",
     Analytics_events.provider_admission (List.nth Analytics_events.exporter_scopes 1) ~log_configured:true
       ~trace_configured:true ~metrics_configured:false
       ~metrics_resolved_none:true
     = Analytics_events.Unsupported_signal);
    ("resource host logs only",
     List.mem "host.name"
       (Analytics_events.resource_attribute_keys ~kind:`Logs ~host_name:(Some " h ")
          ~exporter_is_otlp:true ~configured_keys:[])
     && not
          (List.mem "host.name"
             (Analytics_events.resource_attribute_keys ~kind:`Traces ~host_name:(Some "h")
                ~exporter_is_otlp:true ~configured_keys:[])));
    ("reserved resource keys protected",
     let keys =
       Analytics_events.resource_attribute_keys ~kind:`Traces ~host_name:None
         ~exporter_is_otlp:true ~configured_keys:[ "env"; "team" ]
     in
     List.length (List.filter (fun k -> k = "env") keys) = 1
     && List.mem "team" keys);
    ("log filter excludes trace-safe",
     Analytics_events.is_log_export_target "codex_otel.log_only"
     && not (Analytics_events.is_log_export_target "codex_otel.trace_safe.x"));
    ("trace span filter h2",
     not (Analytics_events.trace_export_filter ~is_span:true ~target:"h2::codec")
     && Analytics_events.trace_export_filter ~is_span:true ~target:"codex_core::turn");
    ("timeout env fallthrough",
     Analytics_events.resolve_otlp_timeout_ms ~signal:(Some "-5") ~generic:(Some "250") = 250
     && Analytics_events.resolve_otlp_timeout_ms ~signal:(Some "0") ~generic:None = 0);
    ("gateway admission order",
     Analytics_events.gateway_send_admission ~delivery_is_header:false ~uri_matches:false
       ~has_delivery_header:true ~has_authorization:true ~has_host:true
     = Error (List.nth Analytics_events.gateway_errors 0));
    ("traceparent wire widths",
     Analytics_events.traceparent_wire_valid
       "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"
     && not
          (Analytics_events.traceparent_wire_valid
             "00-4BF92F3577B34DA6A3CE929D0E0E4736-00f067aa0ba902b7-01")
     && not
          (Analytics_events.traceparent_wire_valid
             "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01-extra"));
    ("tracestate field grammar",
     Analytics_events.tracestate_field_key_valid "k1" && not (Analytics_events.tracestate_field_key_valid "k:1")
     && Analytics_events.tracestate_field_value_valid "a b"
     && not (Analytics_events.tracestate_field_value_valid "a;b"));
    ("tracestate merge replace-in-place",
     Analytics_events.merge_tracestate_member_fields ~existing:(Some "a:1;b:2;opaque")
       ~configured:[ ("b", "9"); ("c", "3") ]
     = "a:1;b:9;opaque;c:3");
    ("auth storage fallback",
     Analytics_events.auth_storage_fallback_reason ~mode:"auto" ~phase:"policy"
       ~actual_store:"file" ~secure_outcome:"not_found"
     = "secure_entry_missing");
    ("protobuf varint 300", Analytics_events.pb_varint 300L = [ 0xac; 0x02 ]);
    ("protobuf default omitted", Analytics_events.pb_field_varint 1 0L = "" && Analytics_events.pb_field_len 1 "" = "");
    ("protobuf tag field 16 varint", Analytics_events.pb_tag 16 0 = [ 0x80; 0x01 ]);
    ("anyvalue string", Analytics_events.pb_any_value (Analytics_events.Av_string "x") = "\x0a\x01x");
    ("log record severity", Analytics_events.severity_number_base "ERROR" = Some 17);
    ("span kind/status", Analytics_events.span_kind_number "client" = Some 3
                         && Analytics_events.status_code_number "error" = Some 2);
    ("statsig key shape", statsig_sdk_key_shape_valid "client-x"
                          && not (statsig_sdk_key_shape_valid "client-"));
    ("statsig reason mapping",
     statsig_sdk_reason "Network:Unrecognized" = "unrecognized"
     && statsig_sdk_reason "NoValues" = "no_values"
     && statsig_sdk_reason "Network" = "evaluated");
    ("goldens totals", goldens_totals_analytics_events = (151, 44991, 0)) ]
let precision_r15_report () =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_r15_checks
let analytics_events_stack () =
  (Live_interpreter.precision_report (), Cloud_oauth.precision_r13_report (),
   Analytics_otel.precision_r14_report, precision_r15_report ())
