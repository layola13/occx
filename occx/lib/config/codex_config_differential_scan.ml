(* Round 17 T1 config: crate goldens r17 + differential
   scan registry.  The scan registry is the code-side
   mirror of the differential-loop checklist in
   COVERAGE.md ("Differential scan registry (round 17)"):
   every config difference surface, its upstream source
   files at baseline 52baeae, the occx module carrying
   it, the comparison method for the post-hard-rule
   differential loop, and the known version deviation
   (oracle binary codex-cli 0.164.0-alpha.9 predates the
   source baseline; CONTRACT.md section 7 skew policy).
   Registration only: nothing here executes a comparison
   against the oracle, a crate, or the network (hard
   instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): precomputed
   registry/gate from Codex_config_pac_javascript_interpreter, live and
   precision bodies from the round-17 modules.  ococ has
   no differential scan registry; the shape follows the
   round-10/11 diff-entry registry. *)

module Interp = Codex_config_pac_javascript_interpreter
module SocketDecisions = Codex_config_socket_decisions
module NumericPrecision = Codex_config_numeric_precision

let goldens17_coverage =
  [ ("differential scan registry",
     "surface/upstream/module/method/skew per entry");
    ("registry validation",
     "unique ids, method taxonomy, skew wording present");
    ("registry serialization",
     "TSV round-trip with header, later-wins merge");
    ("crate goldens r17",
     "computed over r17 bodies; pending never passes") ]

(* ---------- differential scan registry ---------- *)

type diff_method =
  | Method_oracle_bytes
      (* run oracle + occx, byte-diff stdout/stderr/exit *)
  | Method_pty
      (* pty screen capture, normalized frame diff *)
  | Method_mock_sse
      (* local mock Responses backend, request/response
         shape diff *)
  | Method_state_compare
      (* filesystem/state tree compare after the run *)
  | Method_crate_golden
      (* capture real crate output, byte-diff *)
  | Method_platform_capture
      (* capture on macOS/Windows, decision diff *)

let diff_method_to_string = function
  | Method_oracle_bytes -> "oracle-bytes"
  | Method_pty -> "pty"
  | Method_mock_sse -> "mock-sse"
  | Method_state_compare -> "state-compare"
  | Method_crate_golden -> "crate-golden"
  | Method_platform_capture -> "platform-capture"

let diff_method_of_string = function
  | "oracle-bytes" -> Some Method_oracle_bytes
  | "pty" -> Some Method_pty
  | "mock-sse" -> Some Method_mock_sse
  | "state-compare" -> Some Method_state_compare
  | "crate-golden" -> Some Method_crate_golden
  | "platform-capture" -> Some Method_platform_capture
  | _ -> None

type diff_surface = {
  ds_id : string;
  ds_name : string;
  ds_upstream : string;  (* source files at 52baeae *)
  ds_occx_module : string;
  ds_method : diff_method;
  ds_version_skew : string;
      (* known deviation vs oracle 0.164.0-alpha.9, or
         "none known" / "version-independent" *)
}

let skew_none = "none known"
let skew_oracle_older =
  "oracle 0.164.0-alpha.9 predates source 52baeae; \
   classify per CONTRACT.md s7, never roll spec back"
let skew_crate =
  "crate pin at 52baeae Cargo.lock; capture from that pin"
let skew_platform =
  "platform behaviour; Linux oracle cannot settle it"

let entry id name upstream occx_module method_ skew =
  { ds_id = id; ds_name = name; ds_upstream = upstream;
    ds_occx_module = occx_module; ds_method = method_;
    ds_version_skew = skew }

let differential_scan_registry =
  [ entry "cfg-01" "config discovery order + layer precedence"
      "config/src/loader/mod.rs, config_layer_source.rs"
      "Codex_config_layer_stack_state/Codex_config_loader"
      Method_state_compare skew_oracle_older;
    entry "cfg-02" "config.toml decode (all fields, defaults)"
      "config/src/config_toml.rs, types.rs, lib.rs"
      "Codex_config_toml_types/Codex_config_toml_field_tables"
      Method_oracle_bytes skew_oracle_older;
    entry "cfg-03" "strict config unknown-field diagnostics"
      "config/src/strict_config.rs, diagnostics.rs"
      "Codex_config_diagnostics"
      Method_oracle_bytes skew_oracle_older;
    entry "cfg-04" "TOML parse errors (span, wording)"
      "config/src/diagnostics.rs (toml crate)"
      "Codex_toml/Codex_config_diagnostics"
      Method_oracle_bytes skew_crate;
    entry "cfg-05" "config write-back edits (comment preserving)"
      "core/src/config/edit.rs, config/src/marketplace_edit.rs, \
       plugin_edit.rs, mcp_edit.rs"
      "Codex_toml_edit" Method_state_compare skew_oracle_older;
    entry "cfg-06" "requirements composition + constraints"
      "config/src/config_requirements.rs, constraint.rs, \
       requirements_layers/*"
      "Codex_config_requirements"
      Method_state_compare skew_oracle_older;
    entry "cfg-07" "gateway enrollment + discovery resolution"
      "config/src/requirements_layers/gateway.rs, \
       config_server.rs, cloud-config/src/discovery.rs"
      "Codex_config_requirements/Codex_config_cloud_bundle_delivery"
      Method_mock_sse skew_oracle_older;
    entry "cfg-08" "cloud config bundle fetch/cache/refresh"
      "cloud-config/src/{service,cache,backend,bundle_loader}.rs"
      "Codex_config_cloud_bundle_delivery/Codex_config_cloud_backend"
      Method_mock_sse skew_oracle_older;
    entry "cfg-09" "cloud bundle signature + key cache"
      "plugin-archive-verification/src/*.rs"
      "Codex_config_plugin_archive_download" Method_crate_golden skew_crate;
    entry "cfg-10" "model provider info + gateway OAuth"
      "model-provider-info/src/{lib,gateway_oauth,capabilities}.rs"
      "Codex_config_model_provider"
      Method_mock_sse skew_oracle_older;
    entry "cfg-11" "endpoint URL validation (WHATWG/IDNA)"
      "codex-http-client validate_endpoint_url (url/idna crates)"
      "Codex_config_model_provider/Codex_config_idna"
      Method_crate_golden skew_crate;
    entry "cfg-12" "ICU Unicode version vs 15.1 tables"
      "idna_adapter 1.2.1 / icu_*_data 2.2.0 (Cargo.lock)"
      "Codex_config_unicode/Codex_config_numeric_precision"
      Method_crate_golden skew_crate;
    entry "cfg-13" "MCP server config + requirements regex"
      "config/src/{mcp_types,mcp_requirements,mcp_ema}.rs"
      "Codex_config_mcp" Method_oracle_bytes skew_oracle_older;
    entry "cfg-14" "regex_lite error Display spans"
      "regex-lite 0.1.8 (Cargo.lock)"
      "Codex_config_mcp/Codex_config_numeric_precision"
      Method_crate_golden skew_crate;
    entry "cfg-15" "permissions TOML + approval wording"
      "config/src/{permissions_toml,permission_config}.rs"
      "Codex_config_permissions"
      Method_pty skew_oracle_older;
    entry "cfg-16" "project trust discovery + denylist strip"
      "config/src/{project_trust,loader/project_discovery}.rs"
      "Codex_config_layer_stack_state/Codex_config_path_and_shell_env"
      Method_state_compare skew_oracle_older;
    entry "cfg-17" "profile-v2 migration + selector"
      "config/src/profile_toml.rs, loader/mod.rs"
      "Codex_config_path_and_shell_env/Codex_config_toml_types"
      Method_state_compare skew_oracle_older;
    entry "cfg-18" "shell environment policy expansion"
      "config/src/shell_environment_policy.rs"
      "Codex_config_toml_types/Codex_config_path_and_shell_env"
      Method_state_compare skew_none;
    entry "cfg-19" "thread config proto + remote (gRPC framing)"
      "config/src/thread_config/{remote.rs,proto/*}"
      "Codex_config_thread_scoped_config" Method_mock_sse skew_oracle_older;
    entry "cfg-20" "config JSON schema generation"
      "config/src/schema.rs, config-schema/src/main.rs, \
       core/config.schema.json"
      "Codex_config_schema/Codex_config_schemars_generator"
      Method_oracle_bytes skew_oracle_older;
    entry "cfg-21" "JSON Schema validation (pattern/format)"
      "core/config.schema.json (draft-07 subset)"
      "Codex_config_http_transport_decisions/Codex_config_ecma_regexp_json_rendering"
      Method_crate_golden skew_crate;
    entry "cfg-22" "serde_json decode errors + float digits"
      "serde_json 1.0.157 / zmij 1.0.19 (Cargo.lock)"
      "Codex_config_auth_claims_proxy_routing/Codex_config_ecma_regexp_json_rendering/\
       Codex_config_numeric_precision"
      Method_crate_golden skew_crate;
    entry "cfg-23" "IndexMap preserve_order object order"
      "serde_json preserve_order + indexmap 2.14.0"
      "Codex_config_ecma_regexp_json_rendering" Method_crate_golden skew_crate;
    entry "cfg-24" "TUI config: keymap/theme/pet/status line"
      "config/src/{tui_keymap,tui_effects,tui_rendering,\
       workspace_announcements}.rs"
      "Codex_config_tui" Method_pty skew_oracle_older;
    entry "cfg-25" "extensions config (hooks/skills/guardian)"
      "config/src/{hook_config,skills_config,guardian*,\
       browser_use,computer_use,feature_policy}.rs"
      "Codex_config_extensions"
      Method_oracle_bytes skew_oracle_older;
    entry "cfg-26" "auth policy + login method constraints"
      "config/src/auth_policy.rs"
      "Codex_config_extensions/Codex_config_requirements"
      Method_mock_sse skew_oracle_older;
    entry "cfg-27" "JWT claims parsing (ChatGPT token)"
      "login/src/token_data.rs, protocol/src/auth.rs"
      "Codex_config_auth_claims_proxy_routing" Method_crate_golden skew_none;
    entry "cfg-28" "proxy routing env/NO_PROXY/PAC list"
      "http-client/src/outbound_proxy.rs"
      "Codex_config_auth_claims_proxy_routing/Codex_config_http_transport_decisions"
      Method_state_compare skew_none;
    entry "cfg-29" "PAC interpreter + helpers"
      "http-client/src/outbound_proxy/{macos,windows}.rs"
      "Codex_config_pac_javascript_interpreter/Codex_config_pac_host_objects"
      Method_platform_capture skew_platform;
    entry "cfg-30" "CFNetwork / WinHTTP resolver behaviour"
      "http-client/src/outbound_proxy/{macos,windows}.rs"
      "Codex_config_http_transport_decisions/Codex_config_platform_proxy_execution"
      Method_platform_capture skew_platform;
    entry "cfg-31" "HTTP transport errors/redirects/Retry-After"
      "http-client/src/{transport,route_aware_redirect,\
       retry_after,error}.rs"
      "Codex_config_http_transport_decisions/Codex_config_socket_decisions"
      Method_mock_sse skew_oracle_older;
    entry "cfg-32" "route-aware pool + network policy permits"
      "http-client/src/{route_aware_client_pool,\
       network_policy,request_draft}.rs"
      "Codex_config_route_aware_client_pool" Method_mock_sse skew_oracle_older;
    entry "cfg-33" "TLS handshake/record/alerts + fallback"
      "http-client/src/{client_tls,tls_backend_fallback,\
       custom_ca,native_roots}.rs (rustls 0.23.46)"
      "Codex_config_tls_crypto/Codex_config_tls_public_key/\
       Codex_config_socket_decisions"
      Method_mock_sse skew_crate;
    entry "cfg-34" "zstd frame encode bytes (level 3/dict/COVER)"
      "zstd 0.13.3 / zstd-sys 2.2.0+zstd.1.6.0 (Cargo.lock)"
      "Codex_config_zstd_encoder/Codex_config_zstd_cover_trainer"
      Method_crate_golden skew_crate;
    entry "cfg-35" "zstd decode (dictionary/LDM/checksum)"
      "zstd 0.13.3 (Cargo.lock)"
      "Codex_config_zstd_frame_codec/Codex_config_zstd_dictionary"
      Method_crate_golden skew_crate;
    entry "cfg-36" "Ed448/X448/P-521 verify + RFC 8032 vectors"
      "ring 0.17.14 / aws-lc-rs 1.18.1 (Cargo.lock)"
      "Codex_config_secp521_x448_ed448/Codex_config_ed448_variants"
      Method_crate_golden skew_crate;
    entry "cfg-37" "Statsig bootstrap request/outcome"
      "backend-client/src/client/statsig.rs"
      "Codex_config_execution_fold" Method_mock_sse skew_oracle_older;
    entry "cfg-38" "backend config bundle/accounts/settings"
      "backend-client/src/{client,types}.rs, \
       codex-backend-openapi-models"
      "Codex_config_cloud_backend"
      Method_mock_sse skew_oracle_older;
    entry "cfg-39" "cloud-client environments/prewarm"
      "cloud-client/src/{environments,prewarm,types}.rs"
      "Codex_config_cloud_backend"
      Method_mock_sse skew_oracle_older;
    entry "cfg-40" "config path resolution (native boundary)"
      "config/src/path_context.rs, utils/absolute-path"
      "Codex_config_path_and_shell_env"
      Method_state_compare skew_none;
    entry "cfg-41" "macOS managed preferences (MDM layer)"
      "config/src/loader/macos.rs"
      "Codex_config_layer_stack_state/Codex_config_platform_proxy_execution"
      Method_platform_capture skew_platform;
    entry "cfg-42" "Windows registry/ACL/owner probes"
      "config/src/loader/windows.rs"
      "Codex_config_layer_stack_state/Codex_config_callback_boundaries"
      Method_platform_capture skew_platform;
    entry "cfg-43" "keyring/credential store error mapping"
      "config/src/mcp_header_helper.rs + credential store"
      "Codex_config_callback_boundaries/Codex_config_mcp"
      Method_platform_capture skew_platform;
    entry "cfg-44" "ECMA-262 pattern (schema pattern keyword)"
      "draft-07 pattern via ECMA-262 RegExp"
      "Codex_config_ecma_regexp_json_rendering/Codex_config_pac_javascript_interpreter"
      Method_crate_golden skew_crate;
    entry "cfg-45" "RGI_Emoji membership (v-flag classes)"
      "UTS #51 Unicode 15.1 sequence list"
      "Codex_config_emoji_rgi" Method_crate_golden skew_crate;
    entry "cfg-46" "live syscall layer (errno/connect/DNS)"
      "http-client transport over std::net (Linux)"
      "Codex_config_socket_decisions"
      Method_state_compare skew_none;
    entry "cfg-47" "entropy consumers + getrandom failure"
      "getrandom 0.2.17/0.3.4/0.4.2, ring 0.17.14"
      "Codex_config_execution_fold/Codex_config_socket_decisions"
      Method_state_compare skew_crate;
    entry "cfg-48" "machine constant-time structure"
      "ring 0.17.14 / aws-lc-rs 1.18.1 bodies"
      "Codex_config_constant_time/Codex_config_complete_formula_ct"
      Method_crate_golden skew_crate ]

let scan_registry_count = List.length differential_scan_registry

(* Validation: ids unique and cfg-NN shaped, every field
   non-empty, skew wording present (an entry without a
   skew classification cannot be triaged in the loop). *)
let scan_registry_validate registry =
  let ids = List.map (fun e -> e.ds_id) registry in
  let rec unique = function
    | [] -> true
    | x :: rest -> not (List.mem x rest) && unique rest
  in
  let fields_ok =
    List.for_all
      (fun e ->
        e.ds_id <> "" && e.ds_name <> ""
        && e.ds_upstream <> "" && e.ds_occx_module <> ""
        && e.ds_version_skew <> "")
      registry
  in
  if not (unique ids) then Error "duplicate scan id"
  else if not fields_ok then Error "empty scan field"
  else Ok ()

let scan_registry_by_method method_ =
  List.filter
    (fun e -> e.ds_method = method_)
    differential_scan_registry

let scan_method_census =
  List.map
    (fun method_ ->
      ( diff_method_to_string method_,
        List.length (scan_registry_by_method method_) ))
    [ Method_oracle_bytes; Method_pty; Method_mock_sse;
      Method_state_compare; Method_crate_golden;
      Method_platform_capture ]

(* TSV serialization (same escaping discipline as the
   round-12 precomputed registry): header line, one
   entry per line, fields id/name/upstream/module/
   method/skew. *)
let scan_escape text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      match c with
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | c -> Buffer.add_char buf c)
    text;
  Buffer.contents buf

let scan_unescape text =
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i >= String.length text then Ok (Buffer.contents buf)
    else if text.[i] = '\\' then
      if i + 1 >= String.length text then
        Error "trailing backslash in scan field"
      else begin
        (match text.[i + 1] with
         | '\\' -> Buffer.add_char buf '\\'
         | 't' -> Buffer.add_char buf '\t'
         | 'n' -> Buffer.add_char buf '\n'
         | 'r' -> Buffer.add_char buf '\r'
         | _ -> Buffer.add_char buf text.[i + 1]);
        go (i + 2)
      end
    else begin
      Buffer.add_char buf text.[i];
      go (i + 1)
    end
  in
  go 0

let scan_registry_header = "# occx-config-diff-scan v1"

let scan_registry_serialize registry =
  let lines =
    List.map
      (fun e ->
        String.concat "\t"
          (List.map scan_escape
             [ e.ds_id; e.ds_name; e.ds_upstream;
               e.ds_occx_module;
               diff_method_to_string e.ds_method;
               e.ds_version_skew ]))
      registry
  in
  String.concat "\n" (scan_registry_header :: lines) ^ "\n"

let scan_registry_parse text =
  let lines =
    List.filter
      (fun line -> line <> "")
      (String.split_on_char '\n' text)
  in
  match lines with
  | [] -> Error "empty scan registry"
  | header :: rest ->
      if header <> scan_registry_header then
        Error "bad scan registry header"
      else
        let parse_line line =
          match String.split_on_char '\t' line with
          | [ id; name; upstream; occx_module; method_; skew ] ->
              (match
                 ( scan_unescape id, scan_unescape name,
                   scan_unescape upstream,
                   scan_unescape occx_module,
                   scan_unescape method_, scan_unescape skew )
               with
               | Ok id, Ok name, Ok upstream, Ok occx_module,
                 Ok method_text, Ok skew ->
                   (match diff_method_of_string method_text with
                    | Some method_ ->
                        Ok
                          { ds_id = id; ds_name = name;
                            ds_upstream = upstream;
                            ds_occx_module = occx_module;
                            ds_method = method_;
                            ds_version_skew = skew }
                    | None ->
                        Error ("unknown diff method: " ^ method_text))
               | _ -> Error "bad escape in scan line")
          | _ -> Error "scan line must have 6 fields"
        in
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | line :: rest ->
              (match parse_line line with
               | Ok e -> go (e :: acc) rest
               | Error _ as error -> error)
        in
        go [] rest

(* Merge: later registry wins per id (a rescanned
   surface updates its skew classification in place,
   order preserved, new ids append). *)
let scan_registry_merge base updates =
  let replaced =
    List.map
      (fun e ->
        match
          List.find_opt (fun u -> u.ds_id = e.ds_id) updates
        with
        | Some update -> update
        | None -> e)
      base
  in
  let appended =
    List.filter
      (fun u ->
        not (List.exists (fun e -> e.ds_id = u.ds_id) base))
      updates
  in
  replaced @ appended

(* ---------- crate goldens r17 ---------- *)

type pending17 = {
  p17_id : string;
  p17_crate : string;
  p17_capture : string;
  p17_closes_when : string;
  p17_scan_id : string;
}

let pending_differentials_r17 =
  [ { p17_id = "r17-ryu-zmij-bytes"; p17_crate = "zmij 1.0.19";
      p17_capture = "serde_json::to_string f64 boundary corpus";
      p17_closes_when =
        "digit choice matches or divergence tabled";
      p17_scan_id = "cfg-22" };
    { p17_id = "r17-regex-lite-span";
      p17_crate = "regex-lite 0.1.8";
      p17_capture = "Regex::new error Display malformed corpus";
      p17_closes_when = "span widths byte-equal per error kind";
      p17_scan_id = "cfg-14" };
    { p17_id = "r17-icu-unicode-version";
      p17_crate = "icu_properties_data 2.2.0";
      p17_capture =
        "crate source Unicode version + Cn-boundary probes";
      p17_closes_when = "version read, tables re-pinned if not 15.1";
      p17_scan_id = "cfg-12" };
    { p17_id = "r17-libzstd-bytes"; p17_crate = "zstd 0.13.3";
      p17_capture =
        "encode_all level 3 / with_dictionary / COVER corpus";
      p17_closes_when = "encoder bytes equal or divergence tabled";
      p17_scan_id = "cfg-34" };
    { p17_id = "r17-ed448-vectors"; p17_crate = "RFC 8032";
      p17_capture = "Ed448/Ed448ph/Ed448ctx test vectors";
      p17_closes_when = "sign+verify byte-equal per variant";
      p17_scan_id = "cfg-36" };
    { p17_id = "r17-cfnetwork-platform";
      p17_crate = "CFNetwork";
      p17_capture = "macOS FindProxyForURL over PAC corpus";
      p17_closes_when = "platform behaviour captured on macOS";
      p17_scan_id = "cfg-30" };
    { p17_id = "r17-winhttp-platform"; p17_crate = "WinHTTP";
      p17_capture = "Windows WinHttpGetProxyForUrl over PAC corpus";
      p17_closes_when = "platform behaviour captured on Windows";
      p17_scan_id = "cfg-30" };
    { p17_id = "r17-machine-ct"; p17_crate = "ring 0.17.14";
      p17_capture = "timing structure audit of r15/r16 bodies";
      p17_closes_when = "structure checked; no OCaml timing claim";
      p17_scan_id = "cfg-48" } ]

let precomputed_goldens_r17 =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r17-errno-disposition"
      "EINTR/EAGAIN/EPIPE disposition per syscall site"
      "errno-shape" "Linux errno + std io kind mapping";
    entry "r17-getrandom-fill"
      "partial+EINTR fill loop, EAGAIN fails closed"
      "fill-shape" "getrandom(2)";
    entry "r17-connect-completion"
      "EINPROGRESS -> poll -> SO_ERROR verdicts"
      "connect-shape" "connect(2)/poll(2)";
    entry "r17-redirect-executor"
      "303/301 rewrite, cross-origin strip, hop cap"
      "redirect-shape" "route_aware_redirect.rs";
    entry "r17-retry-executor"
      "idempotent transport retry, 429 Retry-After cap"
      "retry-shape" "retry_after.rs + bootstrap semantics";
    entry "r17-body-fold"
      "content-length complete/truncated/overrun/limit"
      "body-shape" "transport.rs bounded body";
    entry "r17-tls-epoch"
      "key-update generation, fatal alert abort, close"
      "epoch-shape" "RFC 8446 alerts/epochs";
    entry "r17-exact-decimal"
      "0.1 exact expansion + half-even fixed formatting"
      "decimal-shape" "IEEE-754 binary64 exact value";
    entry "r17-number-grammar"
      "TOML based/underscore + JSON i64/u64/f64 classes"
      "grammar-shape" "TOML v1.0 + serde_json scanner";
    entry "r17-scan-registry"
      "48 surfaces validate + TSV round-trip + census"
      "scan-shape" "COVERAGE.md differential scan registry";
    entry "r17-ryu-zmij-bytes" "zmij float digit choice"
      "<pending:zmij 1.0.19 crate byte output>"
      "real crate, differential loop";
    entry "r17-regex-lite-span" "regex_lite error span widths"
      "<pending:regex-lite 0.1.8 crate source>"
      "real crate, differential loop";
    entry "r17-icu-unicode-version"
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, differential loop";
    entry "r17-libzstd-bytes" "encode_all/dict/COVER bytes"
      "<pending:zstd 0.13.3/libzstd bytes>"
      "real crate, differential loop";
    entry "r17-ed448-vectors" "RFC 8032 variant test vectors"
      "<pending:RFC 8032 vector bytes>"
      "spec vectors, differential loop";
    entry "r17-cfnetwork-platform" "CFNetwork FindProxyForURL"
      "<pending:CFNetwork platform behaviour>"
      "macOS platform, differential loop";
    entry "r17-winhttp-platform" "WinHTTP GetProxyForUrl"
      "<pending:WinHTTP platform behaviour>"
      "Windows platform, differential loop";
    entry "r17-machine-ct" "machine constant-time structure"
      "<pending:ring 0.17.14 timing structure audit>"
      "structure audit, differential loop" ]

let precomputed_actual_r17 entry =
  match entry.Interp.pe_id with
  | "r17-errno-disposition" ->
      if SocketDecisions.errno_disposition SocketDecisions.Site_recv
           SocketDecisions.Eintr ~nonblocking:true
         = SocketDecisions.Retry_immediately
         && SocketDecisions.errno_disposition SocketDecisions.Site_recv
              SocketDecisions.Eagain ~nonblocking:true
            = SocketDecisions.Wait_readable
         && SocketDecisions.errno_disposition SocketDecisions.Site_send
              SocketDecisions.Epipe ~nonblocking:true
            = SocketDecisions.Peer_closed
         && SocketDecisions.connect_errno_falls_through
              SocketDecisions.Econnrefused
         && not
              (SocketDecisions.connect_errno_falls_through SocketDecisions.Eacces)
      then "errno-shape" else "errno-mismatch"
  | "r17-getrandom-fill" ->
      let calls = ref 0 in
      let call ~offset:_ ~remaining:_ =
        incr calls;
        match !calls with
        | 1 -> SocketDecisions.Gr_bytes "ab"
        | 2 -> SocketDecisions.Gr_errno SocketDecisions.Eintr
        | _ -> SocketDecisions.Gr_bytes "cd"
      in
      (match
         SocketDecisions.getrandom_fill ~call
           { SocketDecisions.er_length = 4; er_flags = 0;
             er_require_initialized = true }
       with
       | Ok "abcd" -> "fill-shape"
       | _ -> "fill-mismatch")
  | "r17-connect-completion" ->
      if SocketDecisions.connect_after_syscall
           (Error SocketDecisions.Einprogress)
         = SocketDecisions.Connect_pending
         && SocketDecisions.connect_after_so_error 0
            = SocketDecisions.Connect_established
         && SocketDecisions.connect_after_so_error 111
            = SocketDecisions.Connect_failed SocketDecisions.Econnrefused
         && SocketDecisions.poll_connect_verdict
              (SocketDecisions.pollout lor SocketDecisions.pollerr)
            = `Check_so_error
      then "connect-shape" else "connect-mismatch"
  | "r17-redirect-executor" ->
      let request =
        { SocketDecisions.hr_method = "POST";
          hr_url = "https://example.com/a";
          hr_headers =
            [ ("Authorization", "Bearer x");
              ("Content-Type", "text/plain") ];
          hr_body = Some "payload";
          hr_body_replayable = true }
      in
      let hop req =
        if req.SocketDecisions.hr_url = "https://example.com/a" then
          Ok
            { SocketDecisions.hp_status = 303;
              hp_location = Some "https://other.example/b";
              hp_headers = []; hp_body = "" }
        else
          Ok
            { SocketDecisions.hp_status = 200; hp_location = None;
              hp_headers = []; hp_body = "done" }
      in
      (match
         SocketDecisions.execute_with_redirects ~hop
           ~resolve_location:(fun _ location -> location)
           request
       with
       | SocketDecisions.Redirect_final (response, final_request) ->
           if response.SocketDecisions.hp_status = 200
              && final_request.SocketDecisions.hr_method = "GET"
              && final_request.SocketDecisions.hr_body = None
              && SocketDecisions.header_value "authorization"
                   final_request.SocketDecisions.hr_headers = None
           then "redirect-shape" else "redirect-mismatch"
       | _ -> "redirect-mismatch")
  | "r17-retry-executor" ->
      let attempts = ref 0 in
      let sleeps = ref [] in
      let hop _ =
        incr attempts;
        if !attempts = 1 then
          Ok
            { SocketDecisions.hp_status = 429; hp_location = None;
              hp_headers = [ ("retry-after-ms", "999999") ];
              hp_body = "" }
        else
          Ok
            { SocketDecisions.hp_status = 200; hp_location = None;
              hp_headers = []; hp_body = "ok" }
      in
      (match
         SocketDecisions.execute_with_retry ~hop
           ~sleep_ms:(fun ms -> sleeps := ms :: !sleeps)
           ~jitter:(fun () -> 0.0)
           SocketDecisions.default_retry_policy
           { SocketDecisions.hr_method = "GET";
             hr_url = "https://example.com/";
             hr_headers = []; hr_body = None;
             hr_body_replayable = true }
       with
       | SocketDecisions.Retry_final (response, used) ->
           if response.SocketDecisions.hp_status = 200 && used = 2
              && !sleeps
                 = [ SocketDecisions.default_retry_policy
                       .SocketDecisions.rp_max_delay_ms ]
           then "retry-shape" else "retry-mismatch"
       | _ -> "retry-mismatch")
  | "r17-body-fold" ->
      let state =
        { SocketDecisions.bf_received = 0; bf_limit = 10;
          bf_complete = false }
      in
      (match
         SocketDecisions.body_feed (SocketDecisions.Framing_content_length 5)
           state 5
       with
       | SocketDecisions.Body_complete 5 ->
           (match
              SocketDecisions.body_eof (SocketDecisions.Framing_content_length 5)
                { state with SocketDecisions.bf_received = 3 }
            with
            | SocketDecisions.Body_truncated (3, 5) -> "body-shape"
            | _ -> "body-mismatch")
       | _ -> "body-mismatch")
  | "r17-tls-epoch" ->
      let state, _ =
        SocketDecisions.tls_session_step SocketDecisions.tls_session_new
          SocketDecisions.Tls_application_keys_ready
      in
      let state, action =
        SocketDecisions.tls_session_step state
          (SocketDecisions.Tls_key_update_received true)
      in
      if state.SocketDecisions.ts_epoch = SocketDecisions.Epoch_application 1
         && action = SocketDecisions.Action_send_key_update
         && SocketDecisions.tls_alert_code SocketDecisions.Alert_decrypt_error
            = 51
      then "epoch-shape" else "epoch-mismatch"
  | "r17-exact-decimal" ->
      if NumericPrecision.exact_decimal_string 0.1
         = "0.1000000000000000055511151231257827021181583404541015625"
         && NumericPrecision.format_fixed_half_even 0.125 ~digits:2
            = "0.12"
         && NumericPrecision.format_fixed_half_even 0.375 ~digits:2
            = "0.38"
         && NumericPrecision.shortest_spelling_roundtrips 0.1
      then "decimal-shape" else "decimal-mismatch"
  | "r17-number-grammar" ->
      (match
         ( NumericPrecision.classify_toml_number "0x_dead",
           NumericPrecision.classify_toml_number "1_000",
           NumericPrecision.classify_json_number
             "18446744073709551615",
           NumericPrecision.classify_json_number "01" )
       with
       | NumericPrecision.Num_invalid _, NumericPrecision.Num_integer 1000L,
         NumericPrecision.Json_u64 _, NumericPrecision.Json_number_invalid _ ->
           "grammar-shape"
       | _ -> "grammar-mismatch")
  | "r17-scan-registry" ->
      (match
         ( scan_registry_validate differential_scan_registry,
           scan_registry_parse
             (scan_registry_serialize
                differential_scan_registry) )
       with
       | Ok (), Ok parsed ->
           if List.length parsed = scan_registry_count
              && scan_registry_count = 48
              && List.length pending_differentials_r17 = 8
           then "scan-shape" else "scan-mismatch"
       | _ -> "scan-mismatch")
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r17 () =
  Interp.precomputed_run precomputed_goldens_r17
    precomputed_actual_r17

let goldens17_remaining_long_tail =
  [ "pending goldens r17-* close only in the differential \
     loop (crate/platform capture); pending never passes";
    "scan registry execution (oracle/PTY/mock-SSE/state \
     comparisons) is post-hard-rule work, registered not run" ]
