(* Provider goldens registry, root adoption trace, precision
   checks and the standing filename-naming scan for the
   otlp-wire-codec / statsig-wire-payloads /
   engine-capability-frames transcription. Register only:
   no differential execution, no network/login/dialogue
   verification. Differing goldens are never auto-accepted. *)

module Otlp = Codex_otlp_wire_codec
module Statsig = Codex_statsig_wire_payloads
module Frames = Codex_engine_capability_frames
module Naming = Codex_string_utilities_goldens_adoption
module Previous = Codex_message_history_goldens_adoption

(* Crate goldens registry extension measured at 52baeae:
   (crate, .rs files, lines, .snap files, test files). *)
let goldens_registry_boundary =
  [ ("otel", 59, 14409, 0, 12);
    ("statsig", 5, 959, 0, 2);
    ("realtime-webrtc", 15, 2377, 0, 5);
    ("voice-host", 36, 6692, 0, 15);
    ("cloud-client", 28, 8635, 0, 7);
    ("cloud-config", 16, 5403, 0, 5) ]

let goldens_totals_boundary =
  List.fold_left
    (fun (files, lines, snaps, tests) (_, f, l, s, t) ->
      (files + f, lines + l, snaps + s, tests + t))
    (0, 0, 0, 0) goldens_registry_boundary

let goldens_registry_boundary_valid =
  goldens_totals_boundary = (159, 38475, 0, 46)

(* bin/main root adoption trace, provider side (bin/main
   itself stays integrator-owned and untouched). *)
let root_adoption_boundary_phases =
  [ "register boundary provider modules in dune";
    "bind Codex_otlp_wire_codec at exporter payload sites";
    "bind Codex_statsig_wire_payloads at statsig runtime sites";
    "bind Codex_engine_capability_frames at transport host sites";
    "run filename naming scan over provider directory";
    "run differential scan registry entries for boundary surfaces" ]

let root_adoption_boundary_forbidden =
  [ "serial-number module names";
    "index-suffixed module names";
    "auto-accepted goldens";
    "network verification before hard instruction expiry" ]

let root_trace_boundary_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], _ :: _ -> Error "extra phase"
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_boundary_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_boundary_phases phases

(* Standing filename-naming scan, extended registry. *)
let provider_module_registry_boundary =
  Previous.provider_module_registry_message_history
  @ [ "codex_otlp_wire_codec";
      "codex_statsig_wire_payloads";
      "codex_engine_capability_frames";
      "codex_boundary_goldens_adoption" ]

let provider_filename_scan_boundary_violations =
  List.filter
    (fun name -> not (Naming.filename_is_semantic name))
    provider_module_registry_boundary

let provider_filename_scan_boundary_clean =
  provider_filename_scan_boundary_violations = []

(* Differential scan registry additions for this round,
   registered in COVERAGE.md as entries 133-144 with verdict
   not-run. *)
let differential_scan_boundary =
  [ (133, "OTLP protobuf decode round trip",
     "otel/src/otlp.rs, opentelemetry-proto",
     "codex_otlp_wire_codec", "golden diff (fixed payloads)");
    (134, "OTLP proto3 JSON mapping",
     "otel/src/provider.rs, metrics/client.rs",
     "codex_otlp_wire_codec", "golden diff (fixed records)");
    (135, "OTLP gRPC framing and partial success",
     "otel/src/otlp.rs, collector protos",
     "codex_otlp_wire_codec", "state compare (scripted frames)");
    (136, "Statsig initialize request shape",
     "statsig/src/evaluations.rs, http_client_tests.rs",
     "codex_statsig_wire_payloads", "request bytes (mock endpoint)");
    (137, "Statsig bootstrap unwrap and tier",
     "backend-client/src/client/statsig.rs",
     "codex_statsig_wire_payloads", "request bytes (mock endpoint)");
    (138, "Statsig exposure batching",
     "statsig/src/evaluations.rs",
     "codex_statsig_wire_payloads", "request bytes (mock endpoint)");
    (139, "Statsig HTTP adapter limits",
     "statsig/src/lib.rs",
     "codex_statsig_wire_payloads", "state compare (scripted chunks)");
    (140, "Engine capability frame admission",
     "sqrequest frame contract, engine acceptance",
     "codex_engine_capability_frames", "golden diff (frame lines)");
    (141, "Timeout deadline wheel expiry",
     "timeout knob contract",
     "codex_engine_capability_frames", "state compare (fixed clock)");
    (142, "WebSocket accept-head validation",
     "websocket-client dialer head handling",
     "codex_engine_capability_frames", "golden diff (fixed heads)");
    (143, "Client identity presentation",
     "client identity contract",
     "codex_engine_capability_frames", "state compare (scripted handshake)");
    (144, "HTTP/2 settings ping goaway codec",
     "http2 frame surface",
     "codex_engine_capability_frames", "golden diff (frame bytes)") ]

let differential_scan_boundary_verdict = "not-run"

let precision_boundary_checks =
  [ ("otlp wire codec checks", Otlp.otlp_wire_codec_checks_pass);
    ( "statsig wire payloads checks",
      Statsig.statsig_wire_payloads_checks_pass );
    ( "engine capability frames checks",
      Frames.engine_capability_frames_checks_pass );
    ("goldens registry valid", goldens_registry_boundary_valid);
    ("filename scan clean", provider_filename_scan_boundary_clean);
    ( "adoption trace identity",
      root_trace_boundary_validate root_adoption_boundary_phases
      = Ok () );
    ( "serial name rejected",
      not (Naming.filename_is_semantic "codex_boundary_r99") );
    ( "semantic names accepted",
      Naming.filename_is_semantic "codex_otlp_wire_codec"
      && Naming.filename_is_semantic "codex_statsig_wire_payloads"
      && Naming.filename_is_semantic
           "codex_engine_capability_frames"
      && Naming.filename_is_semantic
           "codex_boundary_goldens_adoption" );
    ( "scan registry entries contiguous",
      List.map (fun (entry, _, _, _, _) -> entry)
        differential_scan_boundary
      = [ 133; 134; 135; 136; 137; 138; 139; 140; 141; 142; 143; 144 ]
      && differential_scan_boundary_verdict = "not-run" );
    ( "statsig intervals",
      Statsig.refresh_interval_s = 600
      && Statsig.initialize_retry_interval_s = 60
      && Statsig.evaluation_timeout_s = 10
      && Statsig.shutdown_timeout_s = 2 );
    ( "otlp signal paths",
      Otlp.otlp_http_signal_path `Logs = "/v1/logs"
      && Otlp.otlp_http_signal_path `Metrics = "/v1/metrics" ) ]

let precision_boundary_count =
  List.length precision_boundary_checks

let precision_boundary_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_boundary_checks

let boundary_stack () =
  ( goldens_totals_boundary,
    provider_filename_scan_boundary_clean,
    precision_boundary_count )
