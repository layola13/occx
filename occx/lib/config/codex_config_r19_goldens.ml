(* Round 19 T1 config: crate goldens r19 + differential
   scan registry expansion.  Registration only: nothing
   here executes a comparison against the oracle, a
   crate, or the network (hard instruction to
   2026-12-24 07:36 CST).  Computed goldens run over
   the round-19 bodies (toml Datetime exact body,
   custom-CA/native-roots live body); pending entries
   name the exact capture that closes them and never
   pass (round-12 gate).  The scan expansion adds the
   config/http-client surfaces the round-18 registry
   (72 entries) had folded into broader rows or not yet
   registered, each with upstream source at 52baeae,
   occx module, comparison method and known version
   deviation (CONTRACT.md section 7 skew policy).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): registry types
   and validation from Codex_config_r17_goldens, merged
   registry from Codex_config_r18_goldens, precomputed
   registry/gate from Codex_config_interp, bodies from
   the round-19 modules.  ococ has no differential scan
   registry; shape follows rounds 10/11/17/18. *)

module Interp = Codex_config_interp
module Gold17 = Codex_config_r17_goldens
module Gold18 = Codex_config_r18_goldens
module Dt19 = Codex_config_r19_datetime
module Live19 = Codex_config_r19_live
module Effects = Codex_config_effects
module T = Codex_toml

let goldens19_coverage =
  [ ("scan registry expansion",
     "cfg-73..cfg-96 surfaces, methods, skew");
    ("registry merge validation",
     "96 entries, unique ids, census by method");
    ("crate goldens r19",
     "computed over r19 bodies; pending never passes") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = Gold17.entry
let skew_none = Gold17.skew_none
let skew_oracle_older = Gold17.skew_oracle_older
let skew_crate = Gold17.skew_crate
let skew_platform = Gold17.skew_platform

let differential_scan_expansion_r19 =
  [ entry "cfg-73"
      "toml Datetime fractional Display grouping"
      "config/src/fingerprint.rs (toml crate Datetime)"
      "Codex_config_r19_datetime" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-74" "toml Datetime Offset Ord + equality"
      "config/src/fingerprint.rs (toml crate Datetime)"
      "Codex_config_r19_datetime" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-75" "rustls-pki-types pem::Error Display"
      "http-client/src/custom_ca.rs (rustls-pki-types pem)"
      "Codex_config_r19_live" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-76"
      "custom CA certificate registration verdicts"
      "http-client/src/custom_ca.rs"
      "Codex_config_r19_live" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-77"
      "native roots store + macOS PlatformTrust bytes"
      "http-client/src/native_roots.rs"
      "Codex_config_r19_live" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-78" "config diagnostics rendering + spans"
      "config/src/diagnostics.rs, loader/diagnostics_tests.rs"
      "Codex_config_diagnostics" Gold17.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-79" "strict config unknown-field errors"
      "config/src/strict_config.rs"
      "Codex_config_loader" Gold17.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-80" "config constraint checking + messages"
      "config/src/constraint.rs"
      "Codex_config_requirements" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-81" "config overrides application order"
      "config/src/overrides.rs"
      "Codex_config_merge" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-82"
      "loader local/managed layer selection"
      "config/src/loader/local.rs, loader/managed_requirements.rs, \
       loader/layer_io.rs"
      "Codex_config_loader" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-83" "loader macOS/Windows platform layers"
      "config/src/loader/macos.rs, loader/windows.rs"
      "Codex_config_loader" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-84" "requirements gateway layer composition"
      "config/src/requirements_layers/gateway.rs"
      "Codex_config_requirements" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-85" "requirements layer stack merge order"
      "config/src/requirements_layers/stack.rs, layer.rs, models.rs"
      "Codex_config_requirements" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-86" "cloud config discovery + source choice"
      "cloud-config/src/discovery.rs, config_source.rs"
      "Codex_config_cloud" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-87" "cloud config cache read/write shape"
      "cloud-config/src/cache.rs"
      "Codex_config_cloud" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-88" "cloud bundle loader fetch + fallback"
      "cloud-config/src/bundle_loader.rs, backend.rs, service.rs"
      "Codex_config_cloud_backend" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-89" "config-schema generator output"
      "config-schema/src/main.rs, config/src/schema.rs"
      "Codex_config_schema" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-90" "chatgpt hosts + routing affinity"
      "http-client/src/chatgpt_hosts.rs, \
       chatgpt_routing_affinity.rs, chatgpt_cloudflare_cookies.rs"
      "Codex_config_live" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-91" "openai endpoints + default headers"
      "http-client/src/openai_endpoints.rs, openai_headers.rs"
      "Codex_config_live" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-92" "header map construction + casing"
      "http-client/src/header_map.rs"
      "Codex_config_body" Gold17.Method_crate_golden skew_crate;
    entry "cfg-93" "transport error taxonomy + Display"
      "http-client/src/error.rs, transport.rs"
      "Codex_config_body" Gold17.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-94" "client builder defaults + TLS config"
      "http-client/src/client_builder.rs, client.rs, client_tls.rs"
      "Codex_config_effects" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-95" "TLS backend fallback decision"
      "http-client/src/tls_backend_fallback.rs, windows_tls.rs"
      "Codex_config_effects" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-96" "route-aware client pool reuse keys"
      "http-client/src/route_aware_client_pool.rs, \
       route_aware_client_pool/ (macOS trust compare)"
      "Codex_config_exec_pool" Gold17.Method_platform_capture
      skew_platform ]

let scan_expansion_r19_count =
  List.length differential_scan_expansion_r19

let differential_scan_registry_r19 =
  Gold18.differential_scan_registry_r18
  @ differential_scan_expansion_r19

let scan_registry_r19_count =
  List.length differential_scan_registry_r19

let scan_registry_r19_validate () =
  Gold17.scan_registry_validate differential_scan_registry_r19

let scan_registry_r19_census () =
  List.map
    (fun method_ ->
      ( Gold17.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.Gold17.ds_method = method_)
             differential_scan_registry_r19) ))
    [ Gold17.Method_oracle_bytes; Gold17.Method_pty;
      Gold17.Method_mock_sse; Gold17.Method_state_compare;
      Gold17.Method_crate_golden;
      Gold17.Method_platform_capture ]

(* Every pending differential below must name a scan id
   that exists in the merged registry; checked in the
   computed golden so a typo cannot orphan a capture. *)
let scan_id_registered id =
  List.exists
    (fun e -> e.Gold17.ds_id = id)
    differential_scan_registry_r19

(* ---------- pending differentials r19 ---------- *)

type pending19 = {
  p19_id : string;
  p19_surface : string;
  p19_scan_id : string;
  p19_capture : string;
}

let pending_differentials_r19 =
  [ { p19_id = "r19-datetime-fraction-groups";
      p19_surface =
        "toml Datetime fractional Display: trim-all vs \
         ms/us grouping";
      p19_scan_id = "cfg-73";
      p19_capture =
        "pinned toml crate: Display of .120/.123400/.000001 \
         nanosecond values" };
    { p19_id = "r19-datetime-offset-ord";
      p19_surface = "Offset Ord: variant order vs minutes";
      p19_scan_id = "cfg-74";
      p19_capture =
        "pinned toml crate: compare Z vs +00:00 vs -00:30 \
         datetimes" };
    { p19_id = "r19-pem-error-display";
      p19_surface = "pem::Error Display per variant";
      p19_scan_id = "cfg-75";
      p19_capture =
        "pinned rustls-pki-types: malformed PEM corpus \
         error strings" };
    { p19_id = "r19-ca-registration-verdicts";
      p19_surface =
        "reqwest/rustls refusal of malformed DER certs";
      p19_scan_id = "cfg-76";
      p19_capture =
        "host with pinned reqwest/rustls: truncated and \
         non-certificate DER in CA bundle" };
    { p19_id = "r19-native-roots-platform";
      p19_surface =
        "native root contents + SecTrustSettings bytes";
      p19_scan_id = "cfg-77";
      p19_capture =
        "macOS/Windows host: root count, trust domain \
         snapshots, pool reuse verdict" };
    { p19_id = "r19-fingerprint-datetime-bytes";
      p19_surface =
        "version_for_toml with normalized datetime layers";
      p19_scan_id = "cfg-52";
      p19_capture =
        "oracle state compare: layers spelled with \
         lowercase t/z, space separator, fraction zeros" };
    { p19_id = "r19-trusted-comment-trigger";
      p19_surface =
        "TRUSTED CERTIFICATE substring in comment flips \
         branch";
      p19_scan_id = "cfg-76";
      p19_capture =
        "pinned custom_ca: standard bundle plus comment \
         mentioning the trusted label, DER with trailing \
         bytes" };
    { p19_id = "r19-loader-platform-layers";
      p19_surface = "macOS managed preferences / Windows layers";
      p19_scan_id = "cfg-83";
      p19_capture =
        "macOS/Windows host: managed layer discovery + \
         precedence vs user config" } ]

(* ---------- computed goldens r19 ---------- *)

let precomputed_goldens_r19 =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r19-datetime-parse"
      "offset/local/date/time forms + invalid fields"
      "datetime-parse-shape" "toml crate Datetime grammar";
    entry "r19-datetime-display"
      "T/Z canonical, fraction trim, numeric zero offset"
      "datetime-display-shape" "toml crate Datetime Display";
    entry "r19-datetime-calendar"
      "leap rule, month lengths, days-from-civil round trip"
      "datetime-calendar-shape" "Gregorian calendar";
    entry "r19-fingerprint-v19"
      "spelling-invariant fingerprint, r18 divergence class"
      "fingerprint19-shape" "config/src/fingerprint.rs";
    entry "r19-pem-sections"
      "kind classification, base64, END mismatch, headers"
      "pem-sections-shape" "http-client/src/custom_ca.rs";
    entry "r19-trusted-normalization"
      "substring trigger, label rewrite, DER trim branch"
      "trusted-shape" "http-client/src/custom_ca.rs";
    entry "r19-der-length"
      "short/long/indefinite/overflow DER lengths"
      "der-length-shape" "http-client/src/custom_ca.rs";
    entry "r19-ca-fold"
      "CRL once-log, NoItemsFound, malformed CRL bail"
      "ca-fold-shape" "http-client/src/custom_ca.rs";
    entry "r19-registration-folds"
      "reqwest/rustls folds, maybe vs always, index errors"
      "registration-shape" "http-client/src/custom_ca.rs";
    entry "r19-native-roots-loader"
      "fresh gate, coalescing, poison, parsable-only"
      "native-roots-shape" "http-client/src/native_roots.rs";
    entry "r19-scan-expansion"
      "cfg-73..cfg-96 merged registry 96, pending mapped"
      "scan19-shape" "COVERAGE.md round 19" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.p19_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.p19_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.p19_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.p19_scan_id })
      pending_differentials_r19

let bundle19 =
  { Effects.cab_source_env = Effects.codex_ca_cert_env;
    Effects.cab_path = "/tmp/ca.pem" }

let cert_pem der_b64 =
  "-----BEGIN CERTIFICATE-----\n" ^ der_b64
  ^ "\n-----END CERTIFICATE-----\n"

let precomputed_actual_r19 entry =
  match entry.Interp.pe_id with
  | "r19-datetime-parse" ->
      if
        Dt19.parse_datetime_opt "1979-05-27T07:32:00Z" <> None
        && Dt19.parse_datetime_opt "1979-05-27 07:32:00.999999-07:00"
           <> None
        && Dt19.parse_datetime_opt "1979-05-27" <> None
        && Dt19.parse_datetime_opt "07:32:00.5" <> None
        && Dt19.parse_datetime_opt "2023-02-29" = None
        && Dt19.parse_datetime_opt "2024-02-29" <> None
        && Dt19.parse_datetime_opt "24:00:00" = None
        && Dt19.parse_datetime_opt "07:32:60" = None
        && Dt19.parse_datetime_opt "07:32" = None
        && Dt19.parse_datetime_opt "1979-05-27T07:32:00+24:00" = None
      then "datetime-parse-shape"
      else "datetime-parse-mismatch"
  | "r19-datetime-display" ->
      if
        Dt19.normalize_token "1979-05-27t07:32:00z"
        = Dt19.Normalized_to "1979-05-27T07:32:00Z"
        && Dt19.normalize_token "1979-05-27 07:32:00.120"
           = Dt19.Normalized_to "1979-05-27T07:32:00.12"
        && Dt19.normalize_token "1979-05-27T07:32:00+00:00"
           = Dt19.Already_canonical "1979-05-27T07:32:00+00:00"
        && Dt19.normalize_token "07:32:00.000"
           = Dt19.Normalized_to "07:32:00"
        && Dt19.tokens_semantically_equal "07:32:00.120"
             "07:32:00.12"
        && not
             (Dt19.tokens_semantically_equal
                "1979-05-27T07:32:00Z" "1979-05-27T07:32:00+00:00")
      then "datetime-display-shape"
      else "datetime-display-mismatch"
  | "r19-datetime-calendar" ->
      let date =
        { Dt19.td_year = 2024; Dt19.td_month = 2; Dt19.td_day = 29 }
      in
      if
        Dt19.is_leap_year 2000
        && not (Dt19.is_leap_year 1900)
        && Dt19.days_in_month ~year:2023 ~month:2 = 28
        && Dt19.civil_from_days (Dt19.days_from_civil date) = date
        && Dt19.days_from_civil
             { Dt19.td_year = 1970; Dt19.td_month = 1;
               Dt19.td_day = 1 }
           = 0
        && Dt19.weekday_of_date
             { Dt19.td_year = 1970; Dt19.td_month = 1;
               Dt19.td_day = 1 }
           = 4
      then "datetime-calendar-shape"
      else "datetime-calendar-mismatch"
  | "r19-fingerprint-v19" ->
      let layer token =
        T.Table [ ("at", T.Datetime (token, T.Offset_datetime)) ]
      in
      if
        Dt19.spelling_invariant
          (layer "1979-05-27t07:32:00.120z")
          (layer "1979-05-27T07:32:00.12Z")
        && not
             (Dt19.fingerprint_matches_r18
                (layer "1979-05-27t07:32:00z"))
        && Dt19.fingerprint_matches_r18
             (layer "1979-05-27T07:32:00Z")
        && Dt19.divergences19 (layer "1979-05-27T07:32:00Z")
           = [ Dt19.Div19_none ]
      then "fingerprint19-shape"
      else "fingerprint19-mismatch"
  | "r19-pem-sections" ->
      let text =
        "comment\n" ^ cert_pem "AAEC"
        ^ "-----BEGIN X509 CRL-----\nAAEC\n-----END X509 CRL-----\n"
      in
      if
        (match Live19.pem_sections text with
         | Ok [ cert; crl ] ->
             cert.Live19.ps_kind = Live19.Section_certificate
             && cert.Live19.ps_der = "\x00\x01\x02"
             && crl.Live19.ps_kind = Live19.Section_crl
         | _ -> false)
        && (match
              Live19.pem_sections
                "-----BEGIN CERTIFICATE-----\nAAEC\n\
                 -----END X509 CRL-----\n"
            with
            | Error (Live19.Pem_illegal_section_end _) -> true
            | _ -> false)
        && (match
              Live19.pem_sections (cert_pem "!!!!")
            with
            | Error (Live19.Pem_base64 _) -> true
            | _ -> false)
      then "pem-sections-shape"
      else "pem-sections-mismatch"
  | "r19-trusted-normalization" ->
      let trusted, logs =
        Live19.normalized_pem_of_data ~source_env:"X" ~path:"/tmp/ca.pem"
          ("# mentions TRUSTED CERTIFICATE\n" ^ cert_pem "AAEC")
      in
      let standard, _ =
        Live19.normalized_pem_of_data ~source_env:"X" ~path:"/tmp/ca.pem"
          (cert_pem "AAEC")
      in
      if
        Live19.normalized_pem_is_trusted trusted
        && List.length logs = 1
        && not (Live19.normalized_pem_is_trusted standard)
        && Live19.certificate_der trusted "\x30\x03\x02\x01\x05\xff"
           = Some "\x30\x03\x02\x01\x05"
        && Live19.certificate_der standard "\x30\x03\x02\x01\x05\xff"
           = Some "\x30\x03\x02\x01\x05\xff"
      then "trusted-shape"
      else "trusted-mismatch"
  | "r19-der-length" ->
      if
        Live19.der_item_length "\x30\x03\x02\x01\x05" = Some 5
        && Live19.der_item_length "\x30\x82\x01\x00"
             = None (* declared past input *)
        && Live19.der_item_length "\x30\x80\x02\x01\x05" = None
        && Live19.der_item_length "\x30" = None
        && Live19.first_der_item "\x30\x81\x03\x02\x01\x05\xff"
           = Some "\x30\x81\x03\x02\x01\x05"
      then "der-length-shape"
      else "der-length-mismatch"
  | "r19-ca-fold" ->
      let crl =
        "-----BEGIN X509 CRL-----\nAAEC\n-----END X509 CRL-----\n"
      in
      let with_crls = cert_pem "AAEC" ^ crl ^ crl in
      let malformed_crl =
        cert_pem "AAEC"
        ^ "-----BEGIN X509 CRL-----\n!!!!\n-----END X509 CRL-----\n"
      in
      if
        (match Live19.parse_certificates bundle19 (Ok with_crls) with
         | Ok outcome ->
             List.length outcome.Live19.po_certificates = 1
             && List.length outcome.Live19.po_logs = 1
         | Error _ -> false)
        && (match
              Live19.parse_certificates bundle19 (Ok malformed_crl)
            with
            | Error _ -> true
            | Ok _ -> false)
        && (match Live19.parse_certificates bundle19 (Ok crl) with
            | Error (Effects.Ca_invalid_file (_, detail), _) ->
                detail = "no certificates found in PEM file"
            | _ -> false)
        && (match
              Live19.parse_certificates bundle19
                (Error "No such file or directory")
            with
            | Error (Effects.Ca_read_file _, _) -> true
            | _ -> false)
      then "ca-fold-shape"
      else "ca-fold-mismatch"
  | "r19-registration-folds" ->
      let env = [ (Effects.codex_ca_cert_env, "/tmp/ca.pem") ] in
      let facts =
        { Live19.bf_register =
            (fun index _ ->
              if index = 2 then Error "bad cert" else Ok ());
          Live19.bf_build = Ok (); Live19.bf_no_proxy = true }
      in
      let two = cert_pem "AAEC" ^ cert_pem "AAEC" in
      if
        (match
           Live19.build_reqwest_client ~env ~file:(Ok two) facts
         with
         | Error (Effects.Ca_register_certificate (_, 2, _), _) ->
             true
         | _ -> false)
        && (match
              Live19.build_reqwest_client ~env:[] ~file:(Ok "")
                { facts with Live19.bf_no_proxy = false }
            with
            | Ok outcome ->
                not outcome.Live19.co_force_rustls
                && outcome.Live19.co_registered = 0
            | Error _ -> false)
        && (match
              Live19.maybe_build_rustls_config ~env:[] ~native_count:3
                ~file:(Ok "") ~add:(fun _ _ -> Ok ())
            with
            | Ok (None, []) -> true
            | _ -> false)
        && (match
              Live19.build_rustls_config_always ~env:[] ~native_count:3
                ~file:(Ok "") ~add:(fun _ _ -> Ok ())
            with
            | Ok (config, _) ->
                config.Live19.rc_store.Live19.rs_native = 3
                && config.Live19.rc_enable_sni
            | Error _ -> false)
      then "registration-shape"
      else "registration-mismatch"
  | "r19-native-roots-loader" ->
      let decision, _ =
        Live19.loader_decide ~env:[]
          ~state:(Live19.Loader_in_flight 7) ~in_flight_empty:true
          ~next_generation:8
      in
      let fresh, _ =
        Live19.loader_decide
          ~env:[ (Effects.ssl_cert_file_env, "") ]
          ~state:Live19.Loader_idle ~in_flight_empty:false
          ~next_generation:8
      in
      let store, logs =
        Live19.load_roots
          { Live19.nlf_certs = [ "a"; "b"; "c" ];
            Live19.nlf_errors = [ "e1" ];
            Live19.nlf_parsable = (fun c -> c <> "b") }
      in
      if
        decision = Live19.Join_in_flight 7
        && fresh = Live19.Fresh_load
        && store.Live19.rs_native = 2
        && List.length logs = 1
        && Live19.trust_settings
             { Live19.tdf_status = -25263; Live19.tdf_data = None }
           = Some ""
        && Live19.platform_trust
             ~user:{ Live19.tdf_status = 0;
                     Live19.tdf_data = Some "u" }
             ~admin:{ Live19.tdf_status = -25263;
                      Live19.tdf_data = None }
             ~system:{ Live19.tdf_status = 0;
                       Live19.tdf_data = Some "s" }
           <> None
      then "native-roots-shape"
      else "native-roots-mismatch"
  | "r19-scan-expansion" ->
      if
        scan_expansion_r19_count = 24
        && scan_registry_r19_count = 96
        && scan_registry_r19_validate () = Ok ()
        && List.for_all
             (fun p -> scan_id_registered p.p19_scan_id)
             pending_differentials_r19
      then "scan19-shape"
      else "scan19-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r19 () =
  Interp.precomputed_run precomputed_goldens_r19
    precomputed_actual_r19

let goldens19_remaining_long_tail =
  [ "pending goldens r19-* close only in the differential \
     loop (crate/platform/mock capture); pending never passes";
    "differential scan execution itself (96 surfaces: \
     cfg-01..cfg-96 in COVERAGE.md)" ]
