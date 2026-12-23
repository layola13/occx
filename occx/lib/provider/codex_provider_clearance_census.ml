(* Provider clearance census and residual boundary semantics.
   Twenty-sixth-round recheck at upstream 52baeae: the 231-file
   provider scope and its adjacent crates are re-censused, and
   the four named long-tail boundaries (sqrequest four
   capabilities, OTLP pairing, statsig evaluation, native
   media classification) get their remaining pure semantics
   transcribed as decision/state bodies. Copy-style reuse
   only: sqrequest stays the subprocess engine behind the
   frame codec, no ocaml_opencode_lib link, no credential
   values (the statsig SDK key and target-app values remain
   caller parameters). Transcription/census only: no network,
   login or dialogue verification, differential entries are
   registered not-run. *)

module Statsig = Codex_statsig_wire_payloads
module Otlp = Codex_otlp_wire_codec
module Frames = Codex_engine_capability_frames
module Acceptance = Codex_engine_acceptance
module Events = Codex_analytics_events_traces
module Voice = Codex_voice_host_install_context
module Naming = Codex_string_utilities_goldens_adoption
module Previous = Codex_boundary_goldens_adoption

(* ================================================================== *)
(* 1. Scope census, re-measured at 52baeae                            *)
(* ================================================================== *)

(* Non-test .rs files (excluding *_tests.rs and tests/ trees);
   test files are golden sources, not modules. Each entry:
   (crate, non-test files, non-test lines, test files). The
   file list itself is COVERAGE.md's 231 [x] entries, verified
   set-equal to the upstream non-test files this round. *)
let provider_scope_census =
  [ ("login", 52, 14969, 36);
    ("model-provider", 31, 6844, 24);
    ("model-provider-info", 4, 1383, 2);
    ("models-manager", 11, 2306, 8);
    ("codex-api", 46, 16467, 22);
    ("codex-client", 5, 311, 0);
    ("http-client", 31, 8451, 22);
    ("aws-auth", 5, 626, 2);
    ("keyring-store", 3, 381, 2);
    ("websocket-client", 2, 786, 4);
    ("websocket-auth", 1, 481, 1);
    ("backend-client", 13, 3232, 9);
    ("chatgpt", 3, 667, 1);
    ("ollama", 6, 1014, 1);
    ("lmstudio", 2, 463, 0);
    ("secrets", 4, 1245, 1);
    ("workload-identity", 5, 1111, 3);
    ("agent-identity", 1, 1022, 0);
    ("responses-api-proxy", 6, 1648, 2) ]

let census_totals census =
  List.fold_left
    (fun (files, lines, tests) (_, f, l, t) ->
      (files + f, lines + l, tests + t))
    (0, 0, 0) census

let provider_scope_totals = census_totals provider_scope_census
(* (231, 63407, 140): every non-test file transcribed, no
   stub-registered and no platform-out remainder. *)
let provider_scope_cleared = provider_scope_totals = (231, 63407, 140)

(* Adjacent crates swept by earlier provider rounds, same
   counting rule. Classification is by where the remaining
   execution lives once the pure semantics are transcribed:
   in-process (provider modules), an external SDK process or
   crate, the sqrequest/helper engine process, or the OS. *)
type clearance_class =
  | Clear_in_process
  | Clear_external_sdk
  | Clear_engine_process
  | Clear_os_primitive

let clearance_class_to_string = function
  | Clear_in_process -> "in-process"
  | Clear_external_sdk -> "external-sdk"
  | Clear_engine_process -> "engine-process"
  | Clear_os_primitive -> "os-primitive"

let adjacent_crate_census =
  [ ("analytics", 14, 9366, 22, Clear_in_process);
    ("otel", 34, 7627, 25, Clear_external_sdk);
    ("statsig", 3, 621, 2, Clear_external_sdk);
    ("feedback", 8, 2171, 8, Clear_in_process);
    ("cloud-client", 21, 5065, 7, Clear_in_process);
    ("cloud-config", 11, 2358, 5, Clear_in_process);
    ("connectors", 16, 3671, 6, Clear_in_process);
    ("realtime-webrtc", 8, 1267, 7, Clear_engine_process);
    ("voice-host", 17, 3093, 19, Clear_engine_process);
    ("runtime-agent-instance", 9, 1475, 3, Clear_in_process);
    ("plugin-materialization", 15, 5894, 9, Clear_in_process);
    ("codex-backend-openapi-models", 22, 1267, 0, Clear_in_process);
    ("http-headers-helper", 1, 171, 1, Clear_engine_process);
    ("install-context", 1, 376, 2, Clear_os_primitive) ]

let adjacent_crate_totals =
  census_totals
    (List.map (fun (c, f, l, t, _) -> (c, f, l, t)) adjacent_crate_census)
(* (180, 44422, 116). *)
let adjacent_census_cleared = adjacent_crate_totals = (180, 44422, 116)

let adjacent_by_class class_ =
  List.filter_map
    (fun (crate, _, _, _, c) -> if c = class_ then Some crate else None)
    adjacent_crate_census

(* ================================================================== *)
(* 2. Statsig evaluation runtime (statsig/src/evaluations.rs)         *)
(* ================================================================== *)

(* The SDK (oai-statsig-rust-client) owns server-side gate
   hashing and exposure flushing; everything codex-side around
   it is the state machine below. Reads are local and never
   block: Gate::is_enabled / DynamicConfig::value resolve the
   current evaluations, fall back to false / empty map with a
   reason, and always record the evaluation metric with kind
   "gate" / "config" (telemetry::evaluation, invalid-name
   retry in Statsig.evaluation_retry_name). *)
type evaluation_read =
  | Read_gate of bool * string (* value, metric reason *)
  | Read_config of (string * Codex_json.t) list * string

let evaluation_read_gate state name =
  let value, reason = Statsig.gate_read state name in
  (Read_gate (value, reason), Statsig.evaluation_tags ~name ~kind:"gate" ~reason)

let evaluation_read_config state name =
  let value, reason = Statsig.config_read state name in
  ( Read_config (value, reason),
    Statsig.evaluation_tags ~name ~kind:"config" ~reason )

(* current_evaluations precedence: no process runtime (which
   also covers intentionally disabled) -> pre_setup; the watch
   value itself when it is Err(reason); a ready value whose
   owner is no longer current -> identity_changed. Installation
   identity has no owner and is always current. *)
type runtime_presence =
  | Runtime_absent
  | Runtime_present of Statsig.read_state * bool (* owner current *)

let current_evaluations = function
  | Runtime_absent -> Error "pre_setup"
  | Runtime_present (Statsig.Read_ready _ as ready, owner_current) ->
      if owner_current then Ok ready else Error "identity_changed"
  | Runtime_present (state, _) ->
      Error (Option.value (Statsig.read_state_reason state) ~default:"pre_setup")

(* Process singleton: start_process returns the live runtime
   when the weak reference upgrades, ignoring the new identity,
   base URL, key, context and exposure flag; only a dead weak
   reference installs a new worker. The watch channel starts
   at Err("bootstrap_in_progress") before the worker spawns. *)
type process_start =
  | Start_reuse_existing
  | Start_install_worker of string (* initial watch reason *)

let process_start ~existing_alive =
  if existing_alive then Start_reuse_existing
  else Start_install_worker "bootstrap_in_progress"

(* finish: only the last strong owner (Arc::into_inner) closes
   the watch channel and awaits the worker, which publishes
   Err("shutdown") and shuts the SDK down (2s, result ignored)
   before exiting; a shared handle is a no-op, and None is a
   no-op. *)
type runtime_finish =
  | Finish_noop
  | Finish_close_and_await of string * int (* shutdown reason, timeout s *)

let runtime_finish ~handle_present ~sole_owner =
  if handle_present && sole_owner then
    Finish_close_and_await ("shutdown", Statsig.shutdown_timeout_s)
  else Finish_noop

(* Worker round, in upstream order. The select is biased:
   watch-channel closure wins over starting another round.
   Each round snapshots the auth generation (account identity
   only) before work, filters the published value by
   is_current, and refreshes when a current value exists;
   otherwise it publishes bootstrap_in_progress, shutting down
   any replaced ready value first, then starts fresh. *)
type worker_round_plan = {
  round_operation : string; (* "refresh" | "bootstrap" *)
  round_publish_in_progress : bool;
  round_shutdown_replaced : bool;
  round_snapshot_generation : bool;
}

let worker_round_plan ~account_identity ~has_current_values =
  { round_operation = Statsig.worker_operation ~refresh:has_current_values;
    round_publish_in_progress = not has_current_values;
    round_shutdown_replaced = not has_current_values;
    round_snapshot_generation = account_identity }

(* Round outcome publication: a bootstrap failure publishes
   its failure category (waiting_auth publishes nothing, the
   in-progress reason stands); a refresh failure keeps the
   previous ready values published. The update metric is
   recorded for every outcome except waiting_auth, with the
   snapshot counts only on success with an SDK present
   (Statsig.update_tags carries the tag shape). A failed round
   also logs at debug level, wording verbatim. *)
type worker_round_outcome = {
  outcome_publish : Statsig.read_state option; (* None = keep *)
  outcome_record_metric : bool;
  outcome_operation : string;
  outcome_debug_log : string option;
  outcome_sleep_s : int;
}

let worker_round_outcome ~refresh ~failure_category ~has_values_after =
  let publish =
    match (refresh, failure_category) with
    | true, _ -> None
    | false, None -> None (* success already published by start *)
    | false, Some category -> Statsig.worker_publish_on_bootstrap_failure category
  in
  { outcome_publish = publish;
    outcome_record_metric = Statsig.worker_records_update_metric failure_category;
    outcome_operation = Statsig.worker_operation ~refresh;
    outcome_debug_log =
      (match failure_category with
       | Some _ -> Some "Statsig evaluations update failed"
       | None -> None);
    outcome_sleep_s = Statsig.worker_sleep_interval_s ~has_values:has_values_after }

(* Sleep wake predicate (wait_for): owner generation movement
   always wakes; any generation movement wakes only during an
   initialize-retry wait, so a token refresh during a 600s
   refresh wait does not force an early round. Installation
   identity has no auth channel and sleeps the full interval. *)
let worker_wake ~account_identity ~interval_s ~owner_changed ~generation_changed =
  account_identity
  && Statsig.worker_wake_on_auth_change ~interval_s ~owner_changed
       ~generation_changed

(* Start order (StatsigEvaluations::start), step for step:
   SDK key shape first, before any auth work; account identity
   waits for auth with no refresh failure (waiting_auth
   context), then owner capture (missing owner is the
   setup-changed wording), then ChatGPT bootstrap vs API-key
   direct initialize vs unsupported bail; installation is
   anonymous direct initialize. Tier comes from the bootstrap
   environment, defaulting to production, and is set on the
   options before construction so refresh keeps it. Options
   order: initialize/log-event/sdk-exception URLs and
   disable-all-logging from the caller, then environment tier,
   runtime handle, HTTP adapter, disable-all-caching(true).
   Bootstrap initializes locally from the raw bytes (no
   initialize request); direct initialize and refresh both
   require fresh values within the 10s evaluation timeout.
   A post-init is_current check repeats the setup-changed
   wording. Refresh re-checks currency with the shorter
   wording and reuses the SDK's current user verbatim. *)
let statsig_start_steps =
  [ "validate sdk key shape (client- prefix, non-empty suffix)";
    "account: await auth without refresh failure (waiting_auth)";
    "account: capture auth owner";
    "chatgpt: backend statsig bootstrap (auth/http contexts)";
    "api-key: anonymous user, auth_method apikey";
    "other sign-in: unsupported bail";
    "installation: anonymous user, auth_method anonymous";
    "tier from bootstrap environment or production";
    "options: urls, disable-all-logging, tier, runtime handle, \
     http adapter, disable-all-caching";
    "construct SDK client";
    "bootstrap: initialize_local(Bootstrap(raw bytes))";
    "direct: initialize_with_opts(RequireFresh, 10s)";
    "post-init is_current check" ]

let statsig_refresh_steps =
  [ "ensure is_current (Codex authentication changed)";
    "clone current_state user";
    "update_user_with_opts(user, RequireFresh, 10s)" ]

let statsig_key_error = "Statsig requires a client SDK key"
let statsig_waiting_auth_context = "waiting_auth"
let statsig_auth_context = "auth"
let statsig_http_context = "http"

(* ================================================================== *)
(* 3. Native media classification (voice-host, realtime-webrtc)       *)
(* ================================================================== *)

(* Every non-test file of the two media crates, classified by
   where its execution lives. Pure decision/state bodies are
   transcribed in Codex_voice_host_install_context and
   Codex_webrtc_signaling; protocol codecs likewise; the
   native-engine and OS-primitive files execute only inside
   the helper process / on their OS, exactly as upstream, and
   the provider line owns their bounds, epochs, wording and
   ordering, never a media stack. *)
type media_class =
  | Media_pure_decision
  | Media_protocol_codec
  | Media_native_engine
  | Media_os_primitive

let media_class_to_string = function
  | Media_pure_decision -> "pure-decision"
  | Media_protocol_codec -> "protocol-codec"
  | Media_native_engine -> "native-engine"
  | Media_os_primitive -> "os-primitive"

let voice_host_media_files =
  [ ("voice-host/src/audio_sink.rs", Media_native_engine);
    ("voice-host/src/audio_track.rs", Media_pure_decision);
    ("voice-host/src/capture_worker.rs", Media_native_engine);
    ("voice-host/src/device_buffers.rs", Media_pure_decision);
    ("voice-host/src/devices.rs", Media_os_primitive);
    ("voice-host/src/devices_unavailable.rs", Media_os_primitive);
    ("voice-host/src/incoming.rs", Media_pure_decision);
    ("voice-host/src/input_channel.rs", Media_pure_decision);
    ("voice-host/src/main.rs", Media_protocol_codec);
    ("voice-host/src/playback.rs", Media_pure_decision);
    ("voice-host/src/playout.rs", Media_native_engine);
    ("voice-host/src/processing.rs", Media_native_engine);
    ("voice-host/src/runtime.rs", Media_native_engine);
    ("voice-host/src/service_failure.rs", Media_pure_decision);
    ("voice-host/src/transport.rs", Media_native_engine);
    ("voice-host/src/transport_runtime.rs", Media_native_engine);
    ("voice-host/src/windows_capture_clock.rs", Media_os_primitive) ]

let realtime_webrtc_media_files =
  [ ("realtime-webrtc/src/client.rs", Media_protocol_codec);
    ("realtime-webrtc/src/helper_exit.rs", Media_pure_decision);
    ("realtime-webrtc/src/lib.rs", Media_protocol_codec);
    ("realtime-webrtc/src/linux_alsa.rs", Media_os_primitive);
    ("realtime-webrtc/src/message_reader.rs", Media_protocol_codec);
    ("realtime-webrtc/src/protocol.rs", Media_protocol_codec);
    ("realtime-webrtc/src/session.rs", Media_protocol_codec);
    ("realtime-webrtc/src/voice_call.rs", Media_pure_decision) ]

let native_media_files = voice_host_media_files @ realtime_webrtc_media_files

let media_class_count class_ =
  List.length (List.filter (fun (_, c) -> c = class_) native_media_files)

(* Provider-side admission for a media file: pure and protocol
   files must have a transcribed body; native-engine and
   OS-primitive files are admitted only behind the helper
   boundary with their transcribed bounds/wording, and are
   refused as in-process implementations. *)
type media_admission =
  | Media_admit_transcribed
  | Media_admit_helper_boundary
  | Media_refuse_unknown_file

let media_admission path =
  match List.assoc_opt path native_media_files with
  | Some (Media_pure_decision | Media_protocol_codec) ->
      Media_admit_transcribed
  | Some (Media_native_engine | Media_os_primitive) ->
      Media_admit_helper_boundary
  | None -> Media_refuse_unknown_file

(* Target availability wording, executed from the voice module
   rather than re-derived: an unsupported helper target reports
   devices unavailable, and service failures keep their five
   upstream spellings. *)
let media_devices_unavailable = Voice.vh_devices_unavailable_error

let media_service_failure_wording =
  List.map Voice.vh_service_failure_display
    [ Voice.Vh_playout; Voice.Vh_render; Voice.Vh_capture; Voice.Vh_device;
      Voice.Vh_send ]

(* ================================================================== *)
(* 4. OTLP pairing (encode/decode asymmetry closed)                   *)
(* ================================================================== *)

(* The section-9 encoder in Codex_analytics_events_traces
   omits proto3-default scalars, which is correct for plain
   fields but loses explicit oneof members: Av_bool false and
   Av_int 0 encode to nothing, so the decoder cannot recover
   the member. The exact encoder below always emits the oneof
   member (tag + value, including empty string/bytes and
   0.0), matching opentelemetry-proto's oneof presence; plain
   non-oneof fields keep the default-omitting encoders. *)
let pb_exact_varint_field field n =
  Events.pb_bytes_of_ints (Events.pb_tag field 0 @ Events.pb_varint n)

let pb_exact_len_field field payload =
  Events.pb_bytes_of_ints
    (Events.pb_tag field 2
     @ Events.pb_varint (Int64.of_int (String.length payload)))
  ^ payload

let rec pb_any_value_exact = function
  | Events.Av_string s -> pb_exact_len_field 1 s
  | Events.Av_bool b -> pb_exact_varint_field 2 (if b then 1L else 0L)
  | Events.Av_int n -> pb_exact_varint_field 3 n
  | Events.Av_double f -> Events.pb_field_fixed64 4 (Int64.bits_of_float f)
  | Events.Av_array values ->
      Events.pb_field_msg 5
        (String.concat ""
           (List.map
              (fun v -> Events.pb_field_msg 1 (pb_any_value_exact v))
              values))
  | Events.Av_kvlist pairs ->
      Events.pb_field_msg 6
        (String.concat ""
           (List.map (fun p -> Events.pb_field_msg 1 (pb_key_value_exact p)) pairs))
  | Events.Av_bytes b -> pb_exact_len_field 7 b

and pb_key_value_exact (key, value) =
  pb_exact_len_field 1 key ^ Events.pb_field_msg 2 (pb_any_value_exact value)

(* Pairing verdicts for the differential registry: each OTLP
   surface names its encoder, its decoder and the known
   deviation that remains after the exact encoder. Byte-exact
   comparison against the external SDK stays not-run. *)
let otlp_pairing =
  [ ("anyvalue oneof", "pb_any_value_exact", "decode_attributes", "none known");
    ("keyvalue/resource/scope", "pb_key_value_exact", "decode_resource",
     "dropped count default omitted");
    ("log record", "pb_log_record", "decode_log_record",
     "severity text default omitted");
    ("span", "pb_span (events traces)", "decode_span",
     "flags default omitted");
    ("number data point", "pb_number_data_point", "decode_number_data_point",
     "exemplar filtered attributes");
    ("export envelope", "pb_export_*_request", "decode_export_envelope",
     "schema_url default omitted");
    ("proto3 json", "export_json", "attributes_of_json",
     "enum numeric spelling");
    ("grpc framing", "grpc_frame", "grpc_decode_frame",
     "gzip flag carried, not decoded") ]

(* ================================================================== *)
(* 5. sqrequest four capabilities, clearance composition              *)
(* ================================================================== *)

(* The four capabilities and their no-engine fallback, composed
   from the acceptance layer rather than re-derived: with no
   advertised features, timeout_ms is parent-enforced, and
   ws proxy/head, client identity and h2 fail closed or
   degrade exactly as acceptance_of_feature decides. The
   engine process speaking them is the remaining live surface;
   the frame codec and admission are transcribed. *)
let sqrequest_capability_clearance caps =
  List.map
    (fun feature ->
      ( Acceptance.engine_feature_to_string feature,
        Acceptance.acceptance_to_string
          (Acceptance.acceptance_of_feature caps feature),
        Acceptance.engine_supports caps feature ))
    Acceptance.all_engine_features

let sqrequest_no_engine_clearance =
  sqrequest_capability_clearance Acceptance.no_capabilities

(* Session composition executed from the frame module: probe
   once per engine generation, restart resets to unprobed with
   an empty deadline wheel, admission per frame. *)
let sqrequest_session_clearance session frame ~scheme =
  Frames.session_admit session frame ~scheme

(* ================================================================== *)
(* 6. Registry extension and precision checks (registered, not run)   *)
(* ================================================================== *)

let provider_module_registry_clearance =
  Previous.provider_module_registry_boundary
  @ [ "codex_provider_clearance_census" ]

let provider_filename_scan_clearance_violations =
  List.filter
    (fun name -> not (Naming.filename_is_semantic name))
    provider_module_registry_clearance

(* Differential scan additions, COVERAGE.md entries 145-152,
   verdict not-run for every entry. *)
let differential_scan_clearance =
  [ (145, "Provider scope census set equality",
     "19 scope crates at 52baeae", "codex_provider_clearance_census",
     "file-list diff (upstream tree)");
    (146, "Statsig evaluation runtime rounds",
     "statsig/src/evaluations.rs", "codex_provider_clearance_census",
     "state compare (scripted watch/auth generations)");
    (147, "Statsig gate/config read reasons",
     "statsig/src/evaluations.rs, telemetry.rs",
     "codex_provider_clearance_census",
     "state compare (fixed evaluation tables)");
    (148, "Native media file classification",
     "voice-host/src, realtime-webrtc/src",
     "codex_provider_clearance_census",
     "file-list diff (upstream tree)");
    (149, "OTLP anyvalue oneof exact encode",
     "otel/src/otlp.rs, opentelemetry-proto",
     "codex_provider_clearance_census",
     "golden diff (fixed payloads)");
    (150, "OTLP encode/decode pairing",
     "otel/src/otlp.rs, provider.rs",
     "codex_provider_clearance_census",
     "golden diff (fixed records)");
    (151, "sqrequest four-capability clearance",
     "sqrequest frame contract, engine acceptance",
     "codex_provider_clearance_census",
     "golden diff (frame lines)");
    (152, "Adjacent crate census totals",
     "14 adjacent crates at 52baeae", "codex_provider_clearance_census",
     "file-list diff (upstream tree)") ]

let differential_scan_clearance_verdict = "not-run"

let precision_clearance_checks =
  [ ("scope census 231", provider_scope_cleared);
    ("adjacent census 180", adjacent_census_cleared);
    ("scope crates 19", List.length provider_scope_census = 19);
    ("adjacent crates 14", List.length adjacent_crate_census = 14);
    ( "current evaluations pre-setup",
      current_evaluations Runtime_absent = Error "pre_setup" );
    ( "identity changed precedence",
      current_evaluations
        (Runtime_present (Statsig.Read_ready Statsig.empty_evaluations, false))
      = Error "identity_changed" );
    ( "process start reuse",
      process_start ~existing_alive:true = Start_reuse_existing
      && process_start ~existing_alive:false
         = Start_install_worker "bootstrap_in_progress" );
    ( "finish sole owner only",
      runtime_finish ~handle_present:true ~sole_owner:false = Finish_noop
      && runtime_finish ~handle_present:true ~sole_owner:true
         = Finish_close_and_await ("shutdown", 2) );
    ( "refresh failure keeps values",
      (worker_round_outcome ~refresh:true
         ~failure_category:(Some "network") ~has_values_after:true)
        .outcome_publish
      = None );
    ( "bootstrap failure publishes category",
      (worker_round_outcome ~refresh:false
         ~failure_category:(Some "network") ~has_values_after:false)
        .outcome_publish
      = Some (Statsig.Read_failed "network") );
    ( "waiting auth metric suppressed",
      not
        (worker_round_outcome ~refresh:false
           ~failure_category:(Some "waiting_auth") ~has_values_after:false)
          .outcome_record_metric );
    ( "wake predicate",
      worker_wake ~account_identity:true ~interval_s:600 ~owner_changed:false
        ~generation_changed:true
      = false
      && worker_wake ~account_identity:true ~interval_s:60
           ~owner_changed:false ~generation_changed:true );
    ( "media files 25",
      List.length native_media_files = 25
      && media_class_count Media_os_primitive = 4 );
    ( "media admission",
      media_admission "voice-host/src/devices.rs"
      = Media_admit_helper_boundary
      && media_admission "voice-host/src/incoming.rs"
         = Media_admit_transcribed
      && media_admission "voice-host/src/nope.rs"
         = Media_refuse_unknown_file );
    ( "anyvalue false exact",
      pb_any_value_exact (Events.Av_bool false) = "\x10\x00"
      && Events.pb_any_value (Events.Av_bool false) = "" );
    ( "anyvalue zero exact",
      pb_any_value_exact (Events.Av_int 0L) = "\x18\x00"
      && pb_any_value_exact (Events.Av_string "") = "\x0a\x00" );
    ( "four capabilities",
      List.map (fun (name, _, _) -> name) sqrequest_no_engine_clearance
      = [ "timeout_ms"; "ws_proxy_head"; "client_identity"; "h2_alpn" ] );
    ( "timeout parent-enforced without engine",
      List.assoc_opt "timeout_ms"
        (List.map
           (fun (name, verdict, _) -> (name, verdict))
           sqrequest_no_engine_clearance)
      = Some "parent-enforced" );
    ( "filename scan clean",
      provider_filename_scan_clearance_violations = [] );
    ( "scan entries contiguous",
      List.map (fun (entry, _, _, _, _) -> entry) differential_scan_clearance
      = [ 145; 146; 147; 148; 149; 150; 151; 152 ]
      && differential_scan_clearance_verdict = "not-run" ) ]

let precision_clearance_count = List.length precision_clearance_checks

let precision_clearance_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_clearance_checks

let clearance_stack () =
  ( provider_scope_totals,
    adjacent_crate_totals,
    List.length native_media_files,
    precision_clearance_count )
