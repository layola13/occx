(* Provider goldens registry, root adoption trace, precision
   checks and the standing filename-naming scan for the
   string-truncation / unicode-case-folding transcription.
   Register only: no differential execution, no
   network/login/dialogue verification. Differing goldens
   are never auto-accepted. *)

module String_truncation = Codex_string_truncation
module Case_folding = Codex_unicode_case_folding
module Json_cache = Codex_json_cache_utilities

(* Crate goldens registry extension measured at 52baeae:
   (crate, .rs files, lines, .snap files, test files). *)
let goldens_registry_string_utilities =
  [
    ("utils/string", 4, 677, 0, 1);
    ("utils/fuzzy-match", 1, 177, 0, 0);
  ]

let goldens_totals_string_utilities =
  List.fold_left
    (fun (files, lines, snaps, tests) (_, f, l, s, t) ->
      (files + f, lines + l, snaps + s, tests + t))
    (0, 0, 0, 0) goldens_registry_string_utilities

let goldens_registry_string_utilities_valid =
  goldens_totals_string_utilities = (5, 854, 0, 1)

(* bin/main root adoption trace, provider side (bin/main
   itself stays integrator-owned and untouched): the phases
   by which the root adopts the renamed provider modules and
   the string/unicode bodies, in order. *)
let root_adoption_string_utilities_phases =
  [
    "register renamed provider modules in dune";
    "bind Codex_string_truncation at truncation call sites";
    "bind Codex_unicode_case_folding under fuzzy-match fold";
    "run filename naming scan over provider directory";
    "run differential scan registry entries for string surfaces";
  ]

let root_adoption_string_utilities_forbidden =
  [
    "serial-number module names";
    "index-suffixed module names";
    "auto-accepted goldens";
    "network verification before hard instruction expiry";
  ]

let root_trace_string_utilities_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], _ :: _ -> Error "extra phase"
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_string_utilities_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_string_utilities_phases phases

(* Standing filename-naming scan (permanent registry item):
   every provider module filename must be a semantic class /
   module name. Forbidden shapes: serial or round markers
   (round, _r<digits>, precision<digits>, live<digits>),
   index suffixes (_<digits>, part<digits>, v<digits> as a
   trailing component), and non-semantic filler components
   (tail, longtail, deep, misc, extra, stuff, tmp, new, old,
   final, copy). Algorithm names carrying digits as part of
   the algorithm (crypto25519, zstd) and protocol names
   (sse, age, json) are semantic and allowed. This scan is
   re-run every round over the provider directory; the
   registry below is the current directory listing. *)
let filename_forbidden_components =
  [
    "round"; "tail"; "longtail"; "deep"; "misc"; "extra";
    "stuff"; "tmp"; "temp"; "new"; "old"; "final"; "copy";
    "part"; "idx"; "index"; "num"; "seq";
  ]

let filename_components name =
  String.split_on_char '_' name

let component_is_digits s =
  s <> ""
  &&
  let ok = ref true in
  String.iter (fun c -> if c < '0' || c > '9' then ok := false) s;
  !ok

let component_has_serial_shape comp =
  let n = String.length comp in
  let starts prefix =
    n >= String.length prefix
    && String.sub comp 0 (String.length prefix) = prefix
  in
  let rest_digits prefix =
    starts prefix
    && component_is_digits
         (String.sub comp (String.length prefix)
            (n - String.length prefix))
  in
  List.mem comp filename_forbidden_components
  || component_is_digits comp
  || rest_digits "r" || rest_digits "v" || rest_digits "part"
  || rest_digits "round" || rest_digits "precision"
  || rest_digits "live" || rest_digits "phase" || rest_digits "step"

let filename_is_semantic name =
  let base =
    if Filename.check_suffix name ".ml" then Filename.chop_suffix name ".ml"
    else if Filename.check_suffix name ".mli" then
      Filename.chop_suffix name ".mli"
    else name
  in
  base <> ""
  && List.for_all
       (fun comp -> not (component_has_serial_shape comp))
       (filename_components base)

let provider_module_registry =
  [
    "codex_age"; "codex_agent_graph_goldens_adoption"; "codex_agent_graph_model_ids"; "codex_agent_identity";
    "codex_agent_registration_verification"; "codex_analytics_events_traces"; "codex_analytics_statsig_otel"; "codex_api_endpoints";
    "codex_api_error"; "codex_attachment_diagnostics_timing"; "codex_auth"; "codex_auth_modes";
    "codex_aws_chain"; "codex_backend"; "codex_backend_openapi_models"; "codex_bedrock";
    "codex_cloud_oauth_feedback"; "codex_cloud_wire_tcp_tunnel"; "codex_compress"; "codex_connector_goldens_adoption";
    "codex_connector_runtime"; "codex_connectors"; "codex_constant_time"; "codex_crypto25519";
    "codex_encoding_utilities"; "codex_engine_acceptance"; "codex_files_upload"; "codex_gateway_discovery";
    "codex_guardian_call"; "codex_guardian_reviewer"; "codex_http_client"; "codex_http_engine";
    "codex_instructions"; "codex_json"; "codex_json_cache_utilities"; "codex_keyring";
    "codex_live_interpreter"; "codex_local_providers_websocket"; "codex_login_flow"; "codex_login_pages";
    "codex_message_board"; "codex_message_board_goldens_adoption"; "codex_message_board_mcp_remote"; "codex_models";
    "codex_models_data"; "codex_models_refresh"; "codex_oauth_session_store"; "codex_platform_proxy";
    "codex_plugin_fetch"; "codex_provider_info"; "codex_provider_runtime"; "codex_provider_selftest";
    "codex_realtime"; "codex_remote_client_home"; "codex_remote_control"; "codex_remote_mcp_goldens_adoption";
    "codex_request_execution_pipelines"; "codex_responses"; "codex_responses_proxy"; "codex_responses_websocket";
    "codex_retry"; "codex_root_contract_bodies"; "codex_root_wiring"; "codex_runtime_auth";
    "codex_saved_accounts"; "codex_secrets_local"; "codex_sentry_feedback"; "codex_sse";
    "codex_statsig_cloud_config_webrtc"; "codex_statsig_native_boundary"; "codex_string_truncation"; "codex_string_utilities_goldens_adoption"; "codex_transport";
    "codex_turn_assembly"; "codex_unauthorized_recovery"; "codex_unicode_case_folding"; "codex_voice_host_install_context";
    "codex_webrtc_signaling"; "codex_wire_plan"; "codex_workload_identity"; "codex_zstd_fse";
  ]

let provider_filename_scan_violations =
  List.filter
    (fun name -> not (filename_is_semantic name))
    provider_module_registry

let provider_filename_scan_clean =
  provider_filename_scan_violations = []

(* Precision checks over the new bodies and the naming scan;
   registered, not executed this round. *)
let precision_string_utilities_checks =
  [
    ("string truncation checks", String_truncation.string_truncation_checks_pass);
    ("unicode case folding checks", Case_folding.unicode_case_folding_checks_pass);
    ("goldens registry valid", goldens_registry_string_utilities_valid);
    ("filename scan clean", provider_filename_scan_clean);
    ( "adoption trace identity",
      root_trace_string_utilities_validate
        root_adoption_string_utilities_phases
      = Ok () );
    ( "serial name rejected",
      not (filename_is_semantic "codex_provider_r99") );
    ("round name rejected", not (filename_is_semantic "codex_round99_body"));
    ("tail name rejected", not (filename_is_semantic "codex_longtail"));
    ("index name rejected", not (filename_is_semantic "codex_body_2"));
    ("semantic name accepted", filename_is_semantic "codex_message_board");
    ( "algorithm name accepted",
      filename_is_semantic "codex_crypto25519" );
    ( "fold agrees on exercised ranges",
      Case_folding.fold_codepoint 0x3c2 = Json_cache.fm_fold_char 0x3c2
      && Case_folding.fold_codepoint 0x130 = Json_cache.fm_fold_char 0x130
      && Case_folding.fold_codepoint 0x17f = Json_cache.fm_fold_char 0x17f );
    ( "sanitize agrees with otel arm",
      String_truncation.sanitize_metric_tag_value "bad value!"
      = "bad_value" );
  ]

let precision_string_utilities_count =
  List.length precision_string_utilities_checks

let precision_string_utilities_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_string_utilities_checks

let string_utilities_stack () =
  ( goldens_totals_string_utilities,
    provider_filename_scan_clean,
    precision_string_utilities_count )
