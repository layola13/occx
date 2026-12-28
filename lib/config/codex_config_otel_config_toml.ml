(* Typed OTEL config TOML (config/src/types.rs OtelConfigToml /
   OtelExporterKind / OtelHttpProtocol / OtelTlsConfig /
   OtelConfig, plus protocol config_types.rs ToolResultLogConfig
   and utils/redacted-string RedactedString, round 70).

   The config.toml shape check lived in the generic field-check
   table in Codex_config_toml_types (FOtelExporter), but that arm
   accepted the struct variants as bare strings
   (exporter = "otlp-http" loaded silently -- fail-open on an
   exporter surface), rejected the map form of the unit variants
   as unknown variants, reported every other shape with the
   custom string-only "unit variant" wording, shape-checked the
   snake_case tls keys (ca_certificate and friends, which are
   unknown keys upstream: OtelTlsConfig is rename_all =
   "kebab-case") while the kebab spellings were the only real
   fields, shape-checked a `protocol` key inside otlp-grpc
   (unknown there), and used the unit-variant wording for the
   derive enum OtelHttpProtocol.  All fixed in the table this
   round; this module carries the typed serde surface that had
   no exact bodies: decode, encode and Debug for the cluster,
   OtelExporterKind::is_explicit_otlp, the OtelConfig default
   and its two content-logging gates.

   Serde shape:
   - Every struct carries only #[schemars(deny_unknown_fields)]:
     unknown keys are ignored by serde even repeated or
     ill-typed, and their values never decode.  In particular
     the Rust field names ca_certificate / client_certificate /
     client_private_key are not serde keys (renamed kebab), and
     `protocol` is unknown inside otlp-grpc.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes, and an
     ill-typed first sighting errors first.  No OtelConfigToml
     field is required (all Option, derived Default is all
     None).  Inside the exporter struct variants endpoint (and
     protocol for otlp-http) are required: present-field errors
     beat the missing-field error, which reports in declaration
     order.  headers defaults to the empty map, tls to None.
   - OtelExporterKind is an externally tagged derive enum
     (rename_all = "kebab-case"): a bare string decodes only
     the unit variants none / gateway / statsig; the struct
     variant names as a bare string are "invalid type: unit
     variant, expected struct variant"; any other string is the
     unknown-variant wording listing all five.  The map form
     takes a single key: a unit-variant key ignores its value
     entirely (IgnoredAny), a struct-variant key decodes its
     table (a non-table payload is "invalid type: ..., expected
     struct variant OtelExporterKind::OtlpHttp" / ::OtlpGrpc),
     an unknown key is the unknown-variant wording, and an
     empty or multi-key table is "expected map with a single
     key".  Any other shape is "invalid type: ..., expected
     enum OtelExporterKind".  A TOML datetime deserializes as
     its string spelling, here and in the String fields.
   - OtelHttpProtocol is a derive enum (binary / json): an
     unknown string is the unknown-variant wording, a
     non-string is "invalid type: ..., expected enum
     OtelHttpProtocol".
   - headers values are RedactedString (serde transparent over
     String): they decode as strings, encode as the real value,
     and Debug prints <redacted> with no quotes.
   - tls paths are AbsolutePathBuf: the string spelling is
     absolutize-normalized; without a deserialization base a
     relative spelling fails with "AbsolutePathBuf deserialized
     without a base path", with a base (the ConfigToml guard)
     relative spellings resolve against it and "~" / "~/..."
     expand against the guard home (round 66 semantics, reused).
   - headers_helper_refresh_interval_ms is NonZeroU64: zero or
     negative is "invalid value: integer `N`, expected a
     nonzero u64", any other type the invalid-type form.
     tool_result.max_bytes is usize (negative is the
     invalid-value form) inside ToolResultLogConfig, whose
     container #[serde(default)] makes an absent max_bytes
     2048.
   - span_attributes / resource_attributes are HashMaps and
     tracestate a nested BTreeMap: every sighting of a
     duplicate key decodes and the last wins; maps are carried
     in canonical sorted key order here (HashMap iteration
     order is unspecified upstream, BTreeMap is sorted).
   - Serialize: every OtelConfigToml Option field skips when
     None (the toml serializer drops None table values) and
     present fields encode in declaration order; empty maps
     materialize when Some.  A unit exporter encodes as its
     bare string, a struct variant as a single-key table whose
     headers map always materializes (empty included) and
     whose tls skips when None; tls keys encode kebab.
     Unknown keys drop on encode; encode does not re-validate.
     OtelConfig itself derives no Serialize upstream.
   - Debug is derived (tls field names are the Rust snake_case
     names, AbsolutePathBuf is a tuple struct over PathBuf,
     NonZeroU64 prints its inner number, header values print
     <redacted>).

   Reuse note: ococ has no OTEL-config surface (registration
   only, no linking).  The struct/map walk, derive-enum wording
   and AbsolutePathBuf decode reuse the round-66/67 bodies
   copy-style through their modules. *)

module T = Codex_toml
module Apps = Codex_config_apps_config_toml
module Skills = Codex_config_skills_config_toml

type http_protocol = Binary | Json

type tls_config = {
  ca_certificate : string option;
  client_certificate : string option;
  client_private_key : string option;
}

type http_exporter = {
  http_endpoint : string;
  http_headers : (string * string) list;
  http_protocol : http_protocol;
  http_tls : tls_config option;
}

type grpc_exporter = {
  grpc_endpoint : string;
  grpc_headers : (string * string) list;
  grpc_tls : tls_config option;
}

type exporter =
  | Exporter_none
  | Gateway
  | Statsig
  | Otlp_http of http_exporter
  | Otlp_grpc of grpc_exporter

type tool_result = { max_bytes : int64 }

type otel_config_toml = {
  headers_helper : string option;
  headers_helper_refresh_interval_ms : int64 option;
  tool_result : tool_result option;
  log_sse_deltas : bool option;
  log_user_prompt : bool option;
  log_agent_responses : bool option;
  log_guardian_assessments : bool option;
  environment : string option;
  exporter : exporter option;
  trace_exporter : exporter option;
  metrics_exporter : exporter option;
  span_attributes : (string * string) list option;
  resource_attributes : (string * string) list option;
  tracestate : (string * (string * string) list) list option;
}

(* Effective settings after defaults (types.rs OtelConfig). *)
type otel_config = {
  eff_headers_helper : string option;
  eff_headers_helper_refresh_interval_ms : int64 option;
  eff_tool_result : tool_result;
  eff_log_sse_deltas : bool;
  eff_log_user_prompt : bool;
  eff_log_agent_responses : bool;
  eff_log_guardian_assessments : bool;
  eff_environment : string;
  eff_exporter : exporter;
  eff_trace_exporter : exporter;
  eff_metrics_exporter : exporter;
  eff_span_attributes : (string * string) list;
  eff_resource_attributes : (string * string) list;
  eff_tracestate : (string * (string * string) list) list;
}

let default_otel_environment = "dev"
let default_tool_result = { max_bytes = 2048L }

let default_tls_config =
  {
    ca_certificate = None;
    client_certificate = None;
    client_private_key = None;
  }

(* OtelConfigToml derives Default upstream: every field None. *)
let default_otel_config_toml =
  {
    headers_helper = None;
    headers_helper_refresh_interval_ms = None;
    tool_result = None;
    log_sse_deltas = None;
    log_user_prompt = None;
    log_agent_responses = None;
    log_guardian_assessments = None;
    environment = None;
    exporter = None;
    trace_exporter = None;
    metrics_exporter = None;
    span_attributes = None;
    resource_attributes = None;
    tracestate = None;
  }

(* The manual Default impl for OtelConfig upstream. *)
let default_otel_config =
  {
    eff_headers_helper = None;
    eff_headers_helper_refresh_interval_ms = None;
    eff_tool_result = default_tool_result;
    eff_log_sse_deltas = true;
    eff_log_user_prompt = false;
    eff_log_agent_responses = false;
    eff_log_guardian_assessments = false;
    eff_environment = default_otel_environment;
    eff_exporter = Exporter_none;
    eff_trace_exporter = Exporter_none;
    eff_metrics_exporter = Statsig;
    eff_span_attributes = [];
    eff_resource_attributes = [];
    eff_tracestate = [];
  }

(* Defaults only; the attribute/tracestate sanitization with
   startup warnings is core's resolve_config, whose validators
   live with the otel provider track. *)
let effective_of_toml config =
  {
    eff_headers_helper = config.headers_helper;
    eff_headers_helper_refresh_interval_ms =
      config.headers_helper_refresh_interval_ms;
    eff_tool_result =
      Option.value config.tool_result ~default:default_tool_result;
    eff_log_sse_deltas = Option.value config.log_sse_deltas ~default:true;
    eff_log_user_prompt =
      Option.value config.log_user_prompt ~default:false;
    eff_log_agent_responses =
      Option.value config.log_agent_responses ~default:false;
    eff_log_guardian_assessments =
      Option.value config.log_guardian_assessments ~default:false;
    eff_environment =
      Option.value config.environment ~default:default_otel_environment;
    eff_exporter = Option.value config.exporter ~default:Exporter_none;
    eff_trace_exporter =
      Option.value config.trace_exporter ~default:Exporter_none;
    eff_metrics_exporter =
      Option.value config.metrics_exporter ~default:Statsig;
    eff_span_attributes = Option.value config.span_attributes ~default:[];
    eff_resource_attributes =
      Option.value config.resource_attributes ~default:[];
    eff_tracestate = Option.value config.tracestate ~default:[];
  }

(* OtelExporterKind::is_explicit_otlp. *)
let is_explicit_otlp = function
  | Gateway | Otlp_http _ | Otlp_grpc _ -> true
  | Exporter_none | Statsig -> false

let agent_response_logging_enabled config =
  config.eff_log_agent_responses && is_explicit_otlp config.eff_exporter

let guardian_assessment_logging_enabled config =
  config.eff_log_guardian_assessments
  && is_explicit_otlp config.eff_exporter

let http_protocol_to_string = function
  | Binary -> "binary"
  | Json -> "json"

let http_protocol_of_string = function
  | "binary" -> Some Binary
  | "json" -> Some Json
  | _ -> None

let exporter_variant_names =
  [ "none"; "gateway"; "statsig"; "otlp-http"; "otlp-grpc" ]

(* ---------- decode ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_nonzero_u64 value =
  match value with
  | T.Integer i ->
      if i <= 0L then
        Error
          (Printf.sprintf
             "invalid value: integer `%Ld`, expected a nonzero u64" i)
      else Ok i
  | _ -> Apps.invalid_type value "a nonzero u64"

let decode_usize value =
  match value with
  | T.Integer i ->
      if i < 0L then
        Error
          (Printf.sprintf "invalid value: integer `%Ld`, expected usize"
             i)
      else Ok i
  | _ -> Apps.invalid_type value "usize"

let decode_string_map value =
  match value with
  | T.Table entries -> Apps.decode_map entries decode_string
  | _ -> Apps.invalid_type value "a map"

let decode_nested_string_map value =
  match value with
  | T.Table entries -> Apps.decode_map entries decode_string_map
  | _ -> Apps.invalid_type value "a map"

let decode_http_protocol =
  Apps.decode_derive_enum "OtelHttpProtocol" [ "binary"; "json" ]
    http_protocol_of_string

let decode_tool_result value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_tool_result
        [
          ( "max_bytes",
            Apps.field decode_usize (fun _acc n -> { max_bytes = n }) );
        ]
  | _ -> Apps.invalid_type value "struct ToolResultLogConfig"

(* rename_all = "kebab-case": the snake_case Rust field names
   are unknown keys and are ignored. *)
let decode_tls_config ?base ?home value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_tls_config
        [
          ( "ca-certificate",
            Apps.opt_field
              (Skills.decode_absolute_path ?base ?home)
              (fun acc p -> { acc with ca_certificate = p }) );
          ( "client-certificate",
            Apps.opt_field
              (Skills.decode_absolute_path ?base ?home)
              (fun acc p -> { acc with client_certificate = p }) );
          ( "client-private-key",
            Apps.opt_field
              (Skills.decode_absolute_path ?base ?home)
              (fun acc p -> { acc with client_private_key = p }) );
        ]
  | _ -> Apps.invalid_type value "struct OtelTlsConfig"

type http_partial = {
  hp_endpoint : string option;
  hp_headers : (string * string) list;
  hp_protocol : http_protocol option;
  hp_tls : tls_config option;
}

let decode_http_exporter ?base ?home value =
  match value with
  | T.Table entries -> (
      match
        Apps.decode_struct entries
          {
            hp_endpoint = None;
            hp_headers = [];
            hp_protocol = None;
            hp_tls = None;
          }
          [
            ( "endpoint",
              Apps.opt_field decode_string (fun acc s ->
                  { acc with hp_endpoint = s }) );
            ( "headers",
              Apps.field decode_string_map (fun acc headers ->
                  { acc with hp_headers = headers }) );
            ( "protocol",
              Apps.opt_field decode_http_protocol (fun acc p ->
                  { acc with hp_protocol = p }) );
            ( "tls",
              Apps.opt_field (decode_tls_config ?base ?home)
                (fun acc tls -> { acc with hp_tls = tls }) );
          ]
      with
      | Error _ as e -> e
      | Ok partial -> (
          match (partial.hp_endpoint, partial.hp_protocol) with
          | None, _ -> Error "missing field `endpoint`"
          | _, None -> Error "missing field `protocol`"
          | Some endpoint, Some protocol ->
              Ok
                {
                  http_endpoint = endpoint;
                  http_headers = partial.hp_headers;
                  http_protocol = protocol;
                  http_tls = partial.hp_tls;
                }))
  | _ ->
      Apps.invalid_type value "struct variant OtelExporterKind::OtlpHttp"

type grpc_partial = {
  gp_endpoint : string option;
  gp_headers : (string * string) list;
  gp_tls : tls_config option;
}

(* No `protocol` field here: that key is unknown and ignored. *)
let decode_grpc_exporter ?base ?home value =
  match value with
  | T.Table entries -> (
      match
        Apps.decode_struct entries
          { gp_endpoint = None; gp_headers = []; gp_tls = None }
          [
            ( "endpoint",
              Apps.opt_field decode_string (fun acc s ->
                  { acc with gp_endpoint = s }) );
            ( "headers",
              Apps.field decode_string_map (fun acc headers ->
                  { acc with gp_headers = headers }) );
            ( "tls",
              Apps.opt_field (decode_tls_config ?base ?home)
                (fun acc tls -> { acc with gp_tls = tls }) );
          ]
      with
      | Error _ as e -> e
      | Ok partial -> (
          match partial.gp_endpoint with
          | None -> Error "missing field `endpoint`"
          | Some endpoint ->
              Ok
                {
                  grpc_endpoint = endpoint;
                  grpc_headers = partial.gp_headers;
                  grpc_tls = partial.gp_tls;
                }))
  | _ ->
      Apps.invalid_type value "struct variant OtelExporterKind::OtlpGrpc"

(* Externally tagged derive enum: bare string for the unit
   variants, single-key table for every variant (the unit
   variants ignore their payload), anything else is the
   enum-expectation wording. *)
let decode_exporter ?base ?home value =
  match Apps.string_of_value value with
  | Some "none" -> Ok Exporter_none
  | Some "gateway" -> Ok Gateway
  | Some "statsig" -> Ok Statsig
  | Some ("otlp-http" | "otlp-grpc") ->
      Error "invalid type: unit variant, expected struct variant"
  | Some other -> Apps.unknown_variant other exporter_variant_names
  | None -> (
      match value with
      | T.Table [ ("none", _) ] -> Ok Exporter_none
      | T.Table [ ("gateway", _) ] -> Ok Gateway
      | T.Table [ ("statsig", _) ] -> Ok Statsig
      | T.Table [ ("otlp-http", payload) ] -> (
          match decode_http_exporter ?base ?home payload with
          | Ok http -> Ok (Otlp_http http)
          | Error _ as e -> e)
      | T.Table [ ("otlp-grpc", payload) ] -> (
          match decode_grpc_exporter ?base ?home payload with
          | Ok grpc -> Ok (Otlp_grpc grpc)
          | Error _ as e -> e)
      | T.Table [ (other, _) ] ->
          Apps.unknown_variant other exporter_variant_names
      | T.Table _ -> Error "expected map with a single key"
      | _ -> Apps.invalid_type value "enum OtelExporterKind")

let decode ?base ?home value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_otel_config_toml
        [
          ( "headers_helper",
            Apps.opt_field decode_string (fun acc s ->
                { acc with headers_helper = s }) );
          ( "headers_helper_refresh_interval_ms",
            Apps.opt_field decode_nonzero_u64 (fun acc n ->
                { acc with headers_helper_refresh_interval_ms = n }) );
          ( "tool_result",
            Apps.opt_field decode_tool_result (fun acc t ->
                { acc with tool_result = t }) );
          ( "log_sse_deltas",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with log_sse_deltas = b }) );
          ( "log_user_prompt",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with log_user_prompt = b }) );
          ( "log_agent_responses",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with log_agent_responses = b }) );
          ( "log_guardian_assessments",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with log_guardian_assessments = b }) );
          ( "environment",
            Apps.opt_field decode_string (fun acc s ->
                { acc with environment = s }) );
          ( "exporter",
            Apps.opt_field (decode_exporter ?base ?home) (fun acc e ->
                { acc with exporter = e }) );
          ( "trace_exporter",
            Apps.opt_field (decode_exporter ?base ?home) (fun acc e ->
                { acc with trace_exporter = e }) );
          ( "metrics_exporter",
            Apps.opt_field (decode_exporter ?base ?home) (fun acc e ->
                { acc with metrics_exporter = e }) );
          ( "span_attributes",
            Apps.opt_field decode_string_map (fun acc m ->
                { acc with span_attributes = m }) );
          ( "resource_attributes",
            Apps.opt_field decode_string_map (fun acc m ->
                { acc with resource_attributes = m }) );
          ( "tracestate",
            Apps.opt_field decode_nested_string_map (fun acc m ->
                { acc with tracestate = m }) );
        ]
  | _ -> Apps.invalid_type value "struct OtelConfigToml"

(* ---------- encode (derived Serialize) ---------- *)

let encode_string_map entries =
  T.Table
    (List.map (fun (k, v) -> (k, T.String v)) (Apps.sorted entries))

let encode_nested_string_map entries =
  T.Table
    (List.map
       (fun (k, inner) -> (k, encode_string_map inner))
       (Apps.sorted entries))

let encode_tool_result tool_result =
  T.Table [ ("max_bytes", T.Integer tool_result.max_bytes) ]

let encode_tls_config tls =
  T.Table
    (Apps.opt_entry "ca-certificate" (fun p -> T.String p)
       tls.ca_certificate
    @ Apps.opt_entry "client-certificate" (fun p -> T.String p)
        tls.client_certificate
    @ Apps.opt_entry "client-private-key" (fun p -> T.String p)
        tls.client_private_key)

let encode_exporter = function
  | Exporter_none -> T.String "none"
  | Gateway -> T.String "gateway"
  | Statsig -> T.String "statsig"
  | Otlp_http http ->
      T.Table
        [
          ( "otlp-http",
            T.Table
              ([ ("endpoint", T.String http.http_endpoint);
                 ("headers", encode_string_map http.http_headers);
                 ( "protocol",
                   T.String (http_protocol_to_string http.http_protocol)
                 ) ]
              @ Apps.opt_entry "tls" encode_tls_config http.http_tls) );
        ]
  | Otlp_grpc grpc ->
      T.Table
        [
          ( "otlp-grpc",
            T.Table
              ([ ("endpoint", T.String grpc.grpc_endpoint);
                 ("headers", encode_string_map grpc.grpc_headers) ]
              @ Apps.opt_entry "tls" encode_tls_config grpc.grpc_tls) );
        ]

let encode config =
  T.Table
    (Apps.opt_entry "headers_helper" (fun s -> T.String s)
       config.headers_helper
    @ Apps.opt_entry "headers_helper_refresh_interval_ms"
        (fun n -> T.Integer n)
        config.headers_helper_refresh_interval_ms
    @ Apps.opt_entry "tool_result" encode_tool_result config.tool_result
    @ Apps.opt_entry "log_sse_deltas" (fun b -> T.Boolean b)
        config.log_sse_deltas
    @ Apps.opt_entry "log_user_prompt" (fun b -> T.Boolean b)
        config.log_user_prompt
    @ Apps.opt_entry "log_agent_responses" (fun b -> T.Boolean b)
        config.log_agent_responses
    @ Apps.opt_entry "log_guardian_assessments" (fun b -> T.Boolean b)
        config.log_guardian_assessments
    @ Apps.opt_entry "environment" (fun s -> T.String s)
        config.environment
    @ Apps.opt_entry "exporter" encode_exporter config.exporter
    @ Apps.opt_entry "trace_exporter" encode_exporter
        config.trace_exporter
    @ Apps.opt_entry "metrics_exporter" encode_exporter
        config.metrics_exporter
    @ Apps.opt_entry "span_attributes" encode_string_map
        config.span_attributes
    @ Apps.opt_entry "resource_attributes" encode_string_map
        config.resource_attributes
    @ Apps.opt_entry "tracestate" encode_nested_string_map
        config.tracestate)

(* ---------- Debug (derived) ---------- *)

let http_protocol_debug = function Binary -> "Binary" | Json -> "Json"

let debug_string_map entries = Apps.debug_map T.rust_debug_string entries

(* RedactedString Debug is the bare placeholder, no quotes. *)
let debug_headers entries = Apps.debug_map (fun _ -> "<redacted>") entries

let debug_nested_string_map entries =
  Apps.debug_map debug_string_map entries

let debug_tool_result tool_result =
  Printf.sprintf "ToolResultLogConfig { max_bytes: %Ld }"
    tool_result.max_bytes

let debug_tls_config tls =
  let debug_path path =
    "AbsolutePathBuf(" ^ T.rust_debug_string path ^ ")"
  in
  Printf.sprintf
    "OtelTlsConfig { ca_certificate: %s, client_certificate: %s, \
     client_private_key: %s }"
    (Apps.debug_opt debug_path tls.ca_certificate)
    (Apps.debug_opt debug_path tls.client_certificate)
    (Apps.debug_opt debug_path tls.client_private_key)

let debug_exporter = function
  | Exporter_none -> "None"
  | Gateway -> "Gateway"
  | Statsig -> "Statsig"
  | Otlp_http http ->
      Printf.sprintf
        "OtlpHttp { endpoint: %s, headers: %s, protocol: %s, tls: %s }"
        (T.rust_debug_string http.http_endpoint)
        (debug_headers http.http_headers)
        (http_protocol_debug http.http_protocol)
        (Apps.debug_opt debug_tls_config http.http_tls)
  | Otlp_grpc grpc ->
      Printf.sprintf "OtlpGrpc { endpoint: %s, headers: %s, tls: %s }"
        (T.rust_debug_string grpc.grpc_endpoint)
        (debug_headers grpc.grpc_headers)
        (Apps.debug_opt debug_tls_config grpc.grpc_tls)

let debug config =
  Printf.sprintf
    "OtelConfigToml { headers_helper: %s, \
     headers_helper_refresh_interval_ms: %s, tool_result: %s, \
     log_sse_deltas: %s, log_user_prompt: %s, \
     log_agent_responses: %s, log_guardian_assessments: %s, \
     environment: %s, exporter: %s, trace_exporter: %s, \
     metrics_exporter: %s, span_attributes: %s, \
     resource_attributes: %s, tracestate: %s }"
    (Apps.debug_opt T.rust_debug_string config.headers_helper)
    (Apps.debug_opt Int64.to_string
       config.headers_helper_refresh_interval_ms)
    (Apps.debug_opt debug_tool_result config.tool_result)
    (Apps.debug_opt string_of_bool config.log_sse_deltas)
    (Apps.debug_opt string_of_bool config.log_user_prompt)
    (Apps.debug_opt string_of_bool config.log_agent_responses)
    (Apps.debug_opt string_of_bool config.log_guardian_assessments)
    (Apps.debug_opt T.rust_debug_string config.environment)
    (Apps.debug_opt debug_exporter config.exporter)
    (Apps.debug_opt debug_exporter config.trace_exporter)
    (Apps.debug_opt debug_exporter config.metrics_exporter)
    (Apps.debug_opt debug_string_map config.span_attributes)
    (Apps.debug_opt debug_string_map config.resource_attributes)
    (Apps.debug_opt debug_nested_string_map config.tracestate)

let debug_effective config =
  Printf.sprintf
    "OtelConfig { headers_helper: %s, \
     headers_helper_refresh_interval_ms: %s, tool_result: %s, \
     log_sse_deltas: %b, log_user_prompt: %b, \
     log_agent_responses: %b, log_guardian_assessments: %b, \
     environment: %s, exporter: %s, trace_exporter: %s, \
     metrics_exporter: %s, span_attributes: %s, \
     resource_attributes: %s, tracestate: %s }"
    (Apps.debug_opt T.rust_debug_string config.eff_headers_helper)
    (Apps.debug_opt Int64.to_string
       config.eff_headers_helper_refresh_interval_ms)
    (debug_tool_result config.eff_tool_result)
    config.eff_log_sse_deltas config.eff_log_user_prompt
    config.eff_log_agent_responses config.eff_log_guardian_assessments
    (T.rust_debug_string config.eff_environment)
    (debug_exporter config.eff_exporter)
    (debug_exporter config.eff_trace_exporter)
    (debug_exporter config.eff_metrics_exporter)
    (debug_string_map config.eff_span_attributes)
    (debug_string_map config.eff_resource_attributes)
    (debug_nested_string_map config.eff_tracestate)
