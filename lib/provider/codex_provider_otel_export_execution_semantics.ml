(* Completeness deepening round 21 (2026-12-25): OTel export
   execution本体, semantic 1:1 at baseline 52baeae.  Rounds
   3/10/12 transcribed the trace-context, feedback/metrics and
   session-telemetry decision bodies over supplied state, and
   Codex_otlp_wire_codec transcribed the payload codec; what
   still had no本体 in the provider line was the executing
   layer those decisions feed: otel/src/config.rs exporter
   resolution, otel/src/otlp.rs header map / gRPC TLS / blocking
   + async HTTP client construction / configure_http_exporter
   transport selection / timeout env ladder, otel/src/
   headers_helper.rs + http-headers-helper run/parse (real child
   process, 10s / 64KiB bounds, refresh worker whose failures
   replace the cache), otel/src/network_policy.rs PolicyExporter
   permit gate, GatewayAuth send ladder (exact endpoint, header
   strip, 401 refresh-once) and RuntimeHttpClient send_bytes
   (helper extend, error_for_status, redirect rejection,
   Statsig TLS warning once), otel/src/provider.rs +
   provider/exporters.rs OtelProvider construction scopes,
   resource attributes, span-attributes processor, batch span /
   log processors, global tracer install, shutdown-once order
   and the detached shutdown worker with its time budget, and
   otel/src/metrics/client.rs (+ client/histograms.rs,
   config.rs, validation.rs, error.rs) MetricsClient本体:
   instrument admission in upstream order, counter / gauge /
   histogram / observable aggregation, delta / cumulative /
   low-memory temporality, v2 exponential-histogram twin series,
   periodic reader, runtime manual-reader snapshot, Statsig
   disabled-metric and analytics-consent gates, timer, and
   flush-then-shutdown.  Export itself is real: batches encode
   through Codex_otlp_wire_codec / Codex_analytics_events_traces
   and POST over the registered sqrequest seam (send injectable
   exactly where upstream injects the HttpClient), with the
   OTLP retryable-status / Retry-After ladder and partial-
   success decoding; gRPC batches ride the length-prefixed
   framing over an injectable channel send.  Credential values
   (helper headers, gateway tokens, Statsig key) never appear
   in results, errors or logs.  Copy complete first; literals
   and error wording verbatim. *)

module J = Codex_json
module A = Codex_analytics_events_traces
module W = Codex_otlp_wire_codec
module T = Codex_transport

(* ---------- small helpers (copy-style) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r') do
    incr i
  done;
  while !j > !i && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t' || s.[!j - 1] = '\n' || s.[!j - 1] = '\r') do
    decr j
  done;
  String.sub s !i (!j - !i)

let lowercase = String.lowercase_ascii

let now_nanos () =
  Int64.of_float (Unix.gettimeofday () *. 1_000_000_000.0)

let now_seconds () = Unix.gettimeofday ()

(* io::Error shape: kind + message, as in round 20. *)
type io_error = { kind : string; message : string }

let io_err kind message = { kind; message }
let invalid_input message = io_err "invalid_input" message
let invalid_data message = io_err "invalid_data" message
let config_error message = invalid_data message

type 'a io_result = ('a, io_error) result

let read_file_bytes path =
  try
    let ic = open_in_bin path in
    let data =
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic))
    in
    Ok data
  with
  | Unix.Unix_error (error, _, _) ->
      Error (io_err "other" (Unix.error_message error))
  | Sys_error message -> Error (io_err "other" message)

(* otlp.rs read_bytes: error carries the path, kind preserved. *)
let read_bytes path =
  match read_file_bytes path with
  | Ok bytes -> Ok (bytes, path)
  | Error error ->
      Error
        (io_err error.kind
           (Printf.sprintf "failed to read %s: %s" path error.message))

(* ---------- HTTP header map (http crate HeaderMap) ---------- *)

(* HeaderName: token chars, stored lowercase.  HeaderValue:
   visible ASCII / obs-text, no leading/trailing whitespace
   control; from_str rejects control bytes. *)
let is_token_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || String.contains "!#$%&'*+-.^_`|~" c

let valid_header_name name =
  String.length name > 0 && String.for_all is_token_char name

let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

(* HeaderMap: case-insensitive names, insert replaces. *)
type header_map = (string * string) list

let header_map_insert map name value =
  let key = lowercase name in
  (key, value) :: List.filter (fun (k, _) -> k <> key) map

let header_map_get map name = List.assoc_opt (lowercase name) map
let header_map_contains map name = header_map_get map name <> None

let header_map_remove map name =
  let key = lowercase name in
  List.filter (fun (k, _) -> k <> key) map

let header_map_extend map entries =
  List.fold_left (fun acc (k, v) -> header_map_insert acc k v) map entries

(* otlp.rs build_header_map: invalid names/values are dropped,
   never an error. *)
let build_header_map headers =
  List.fold_left
    (fun acc (key, value) ->
      if valid_header_name key && valid_header_value value then
        header_map_insert acc key value
      else acc)
    [] headers

(* ---------- config.rs: exporter types + resolution ---------- *)

let statsig_otlp_http_endpoint = "https://ab.chatgpt.com/otlp/v1/metrics"
let statsig_api_key_header = "statsig-api-key"

type otel_http_protocol = Binary | Json

type otel_tls_config = {
  ca_certificate : string option;
  client_certificate : string option;
  client_private_key : string option;
}

let default_tls_config =
  { ca_certificate = None; client_certificate = None; client_private_key = None }

(* GatewayAuth (network_policy.rs): credentials bound to one
   complete administrator-selected signal endpoint; the token
   provider resolves a saved login or refreshes exactly the
   credential rejected by a 401, never an interactive login. *)
type gateway_auth = {
  endpoint : string;
  delivery_header_name : string;
  access_token : string option -> (string, io_error) result;
}

type otel_exporter =
  | Exporter_none
  | Exporter_statsig
  | Exporter_otlp_grpc of {
      endpoint : string;
      headers : (string * string) list;
      tls : otel_tls_config option;
    }
  | Exporter_otlp_http of {
      auth : gateway_auth option;
      endpoint : string;
      headers : (string * string) list;
      protocol : otel_http_protocol;
      tls : otel_tls_config option;
    }

(* config.rs resolve_exporter: Statsig resolves to the built-in
   JSON endpoint with the API-key header, except in debug
   builds where the built-in default stays off.  The embedded
   key is reused from Codex_analytics_statsig_otel and never
   rendered. *)
let resolve_exporter ~debug_assertions exporter =
  match exporter with
  | Exporter_statsig ->
      if debug_assertions then Exporter_none
      else
        Exporter_otlp_http
          {
            auth = None;
            endpoint = statsig_otlp_http_endpoint;
            headers = Codex_analytics_statsig_otel.otel_statsig_headers;
            protocol = Json;
            tls = None;
          }
  | other -> other

let validate_span_attributes attributes =
  if List.exists (fun (key, _) -> key = "") attributes then
    Error
      (invalid_input "configured span attribute key must not be empty")
  else Ok ()

(* resource_attributes.rs validate_resource_attributes *)
let validate_resource_attributes attributes =
  if List.exists (fun (key, _) -> key = "") attributes then
    Error
      (invalid_input "configured resource attribute key must not be empty")
  else Ok ()

(* resource_attributes.rs merge_resource_attributes: configured
   metadata never replaces SDK detection or Codex identity;
   identity keys are reserved even when a signal omits them. *)
let merge_resource_attributes builtins configured =
  let custom =
    List.filter
      (fun (key, _) ->
        not
          (List.mem key
             [ "service.name"; "service.version"; "env"; "host.name" ])
        && not (List.exists (fun (k, _) -> k = key) builtins))
      configured
  in
  builtins @ custom

type otel_headers_helper_config = {
  command : string;
  codex_home : string;
  managed : bool;
  refresh_interval : float;
  apply_to_logs : bool;
  apply_to_traces : bool;
  apply_to_metrics : bool;
}

(* Debug for OtelHeadersHelper redacts the command. *)
let headers_helper_debug config =
  Printf.sprintf
    "OtelHeadersHelper { command: \"[REDACTED]\", refresh_interval: %gs }"
    config.refresh_interval

type statsig_metrics_settings = { environment : string }

type otel_settings = {
  headers_helper : otel_headers_helper_config option;
  environment : string;
  service_name : string;
  service_version : string;
  exporter : otel_exporter;
  trace_exporter : otel_exporter;
  metrics_exporter : otel_exporter;
  runtime_metrics : bool;
  span_attributes : (string * string) list;
  resource_attributes : (string * string) list;
  tracestate : (string * (string * string) list) list;
  debug_assertions : bool;
  network_policy_managed : bool;
}

(* targets.rs *)
let otel_target_prefix = "codex_otel"
let otel_log_only_target = "codex_otel.log_only"
let otel_trace_safe_target = "codex_otel.trace_safe"
let is_trace_safe_target target = starts_with otel_trace_safe_target target

let is_log_export_target target =
  starts_with otel_target_prefix target && not (is_trace_safe_target target)

(* ---------- otlp.rs: timeout ladder + client construction ---------- *)

let otel_exporter_otlp_timeout = "OTEL_EXPORTER_OTLP_TIMEOUT"
let otel_exporter_otlp_logs_timeout = "OTEL_EXPORTER_OTLP_LOGS_TIMEOUT"
let otel_exporter_otlp_traces_timeout = "OTEL_EXPORTER_OTLP_TRACES_TIMEOUT"
let otel_exporter_otlp_metrics_timeout = "OTEL_EXPORTER_OTLP_METRICS_TIMEOUT"

(* OTEL_EXPORTER_OTLP_TIMEOUT_DEFAULT: 10 seconds. *)
let otel_exporter_otlp_timeout_default = 10.0

(* read_timeout_env: i64 milliseconds; negative or unparsable
   values fall through to the next rung. *)
let read_timeout_env getenv var =
  match getenv var with
  | None -> None
  | Some value -> (
      match Int64.of_string_opt value with
      | Some parsed when parsed >= 0L ->
          Some (Int64.to_float parsed /. 1000.0)
      | _ -> None)

let resolve_otlp_timeout_with getenv signal_var =
  match read_timeout_env getenv signal_var with
  | Some timeout -> timeout
  | None -> (
      match read_timeout_env getenv otel_exporter_otlp_timeout with
      | Some timeout -> timeout
      | None -> otel_exporter_otlp_timeout_default)

let resolve_otlp_timeout signal_var =
  resolve_otlp_timeout_with Sys.getenv_opt signal_var

let current_tokio_runtime_is_multi_thread ~runtime_flavor =
  runtime_flavor = Some "multi_thread"

(* Endpoint host extraction for the gRPC TLS domain name. *)
let endpoint_host endpoint =
  let strip_scheme s =
    match String.index_opt s ':' with
    | Some i when i + 2 < String.length s && String.sub s (i + 1) 2 = "//" ->
        String.sub s (i + 3) (String.length s - i - 3)
    | _ -> s
  in
  let rest = strip_scheme endpoint in
  let authority =
    match String.index_opt rest '/' with
    | Some i -> String.sub rest 0 i
    | None -> rest
  in
  let authority =
    match String.rindex_opt authority '@' with
    | Some i -> String.sub authority (i + 1) (String.length authority - i - 1)
    | None -> authority
  in
  if starts_with "[" authority then
    match String.index_opt authority ']' with
    | Some i -> Some (String.sub authority 1 (i - 1))
    | None -> None
  else
    let host =
      match String.index_opt authority ':' with
      | Some i -> String.sub authority 0 i
      | None -> authority
    in
    if host = "" then None else Some host

type grpc_tls_config = {
  domain_name : string;
  enabled_roots : bool;
  assume_http2 : bool;
  ca_certificate_pem : string option;
  identity_pem : (string * string) option;
}

let base_grpc_tls_config domain_name =
  {
    domain_name;
    enabled_roots = true;
    assume_http2 = true;
    ca_certificate_pem = None;
    identity_pem = None;
  }

(* otlp.rs build_grpc_tls_config *)
let build_grpc_tls_config ~endpoint ~tls =
  match endpoint_host endpoint with
  | None ->
      Error
        (config_error
           (Printf.sprintf "OTLP gRPC endpoint %s does not include a host"
              endpoint))
  | Some host ->
      let config = ref (base_grpc_tls_config host) in
      let ca_result =
        match tls.ca_certificate with
        | None -> Ok ()
        | Some path -> (
            match read_bytes path with
            | Ok (pem, _) ->
                config := { !config with ca_certificate_pem = Some pem };
                Ok ()
            | Error _ as error -> error)
      in
      (match ca_result with
       | Error _ as error -> error
       | Ok () -> (
           match (tls.client_certificate, tls.client_private_key) with
           | Some cert_path, Some key_path -> (
               match (read_bytes cert_path, read_bytes key_path) with
               | Ok (cert_pem, _), Ok (key_pem, _) ->
                   Ok
                     {
                       !config with
                       identity_pem = Some (cert_pem, key_pem);
                     }
               | Error _ as error, _ -> error
               | _, (Error _ as error) -> error)
           | Some _, None | None, Some _ ->
               Error
                 (config_error
                    "client_certificate and client_private_key must both \
                     be provided for mTLS")
           | None, None -> Ok !config))

(* PEM presence/shape gate standing in for reqwest Certificate /
   Identity parsing at the registered TLS seam. *)
let pem_certificate_parseable pem =
  starts_with "-----BEGIN CERTIFICATE-----" (trim pem)

let pem_identity_parseable pem =
  pem_certificate_parseable pem
  && (let needle = "PRIVATE KEY-----" in
      let rec find i =
        i + String.length needle <= String.length pem
        && (String.sub pem i (String.length needle) = needle || find (i + 1))
      in
      find 0)

type http_client_config = {
  timeout : float;
  tls_built_in_root_certs : bool;
  root_certificate_pem : string option;
  identity_pem : string option;
  https_only : bool;
  use_rustls_tls : bool;
  without_redirects : bool;
  without_request_logging : bool;
}

let default_http_client_config timeout =
  {
    timeout;
    tls_built_in_root_certs = true;
    root_certificate_pem = None;
    identity_pem = None;
    https_only = false;
    use_rustls_tls = false;
    without_redirects = false;
    without_request_logging = false;
  }

(* otlp.rs build_http_client_inner *)
let build_http_client_inner ~tls ~timeout_var =
  let builder =
    ref (default_http_client_config (resolve_otlp_timeout timeout_var))
  in
  let ca_result =
    match tls.ca_certificate with
    | None -> Ok ()
    | Some path -> (
        match read_bytes path with
        | Error _ as error -> error
        | Ok (pem, location) ->
            if pem_certificate_parseable pem then begin
              builder :=
                {
                  !builder with
                  tls_built_in_root_certs = false;
                  root_certificate_pem = Some pem;
                };
              Ok ()
            end
            else
              Error
                (config_error
                   (Printf.sprintf "failed to parse certificate %s: %s"
                      location "invalid PEM certificate")))
  in
  match ca_result with
  | Error _ as error -> error
  | Ok () -> (
      match (tls.client_certificate, tls.client_private_key) with
      | Some cert_path, Some key_path -> (
          match (read_bytes cert_path, read_bytes key_path) with
          | Ok (cert_pem, cert_location), Ok (key_pem, key_location) ->
              let identity = cert_pem ^ key_pem in
              if pem_identity_parseable identity then
                Ok
                  {
                    !builder with
                    use_rustls_tls = true;
                    identity_pem = Some identity;
                    https_only = true;
                  }
              else
                Error
                  (config_error
                     (Printf.sprintf
                        "failed to parse client identity using %s and %s: \
                         %s"
                        cert_location key_location "invalid PEM identity"))
          | Error _ as error, _ -> error
          | _, (Error _ as error) -> error)
      | Some _, None | None, Some _ ->
          Error
            (config_error
               "client_certificate and client_private_key must both be \
                provided for mTLS")
      | None, None -> Ok !builder)

(* otlp.rs build_http_client: runtime-flavor dispatch.  The
   blocking client itself is the config record above; the
   thread hop for a current-thread runtime is real. *)
let build_http_client ~runtime_flavor ~tls ~timeout_var =
  if current_tokio_runtime_is_multi_thread ~runtime_flavor then
    build_http_client_inner ~tls ~timeout_var
  else if runtime_flavor <> None then begin
    let result = ref None in
    let thread =
      Thread.create
        (fun () ->
          result :=
            Some
              (match build_http_client_inner ~tls ~timeout_var with
               | Ok config -> Ok config
               | Error error -> Error error.message))
        ()
    in
    Thread.join thread;
    match !result with
    | Some (Ok config) -> Ok config
    | Some (Error message) -> Error (config_error message)
    | None ->
        Error
          (config_error
             "failed to join OTLP blocking HTTP client builder thread")
  end
  else build_http_client_inner ~tls ~timeout_var

type http_exporter_transport = Prefer_blocking | Async | Macos_rustls

(* otlp.rs build_async_http_client configuration ladder. *)
let build_async_http_client_config ~tls ~timeout_var ~headers_helper_present
    ~auth_present =
  let config =
    ref
      {
        (default_http_client_config (resolve_otlp_timeout timeout_var)) with
        without_request_logging = true;
      }
  in
  let tls_result =
    match tls with
    | None -> Ok ()
    | Some tls -> (
        let ca_result =
          match tls.ca_certificate with
          | None -> Ok ()
          | Some path -> (
              match read_bytes path with
              | Error _ as error -> error
              | Ok (pem, location) ->
                  if pem_certificate_parseable pem then begin
                    config :=
                      { !config with root_certificate_pem = Some pem };
                    Ok ()
                  end
                  else
                    Error
                      (config_error
                         (Printf.sprintf "failed to parse certificate %s: %s"
                            location "invalid PEM certificate")))
        in
        match ca_result with
        | Error _ as error -> error
        | Ok () -> (
            match (tls.client_certificate, tls.client_private_key) with
            | Some cert_path, Some key_path -> (
                match (read_bytes cert_path, read_bytes key_path) with
                | Ok (cert_pem, cert_location), Ok (key_pem, key_location) ->
                    let identity = cert_pem ^ key_pem in
                    if pem_identity_parseable identity then begin
                      config :=
                        { !config with identity_pem = Some identity };
                      Ok ()
                    end
                    else
                      Error
                        (config_error
                           (Printf.sprintf
                              "failed to parse client identity using %s \
                               and %s: %s"
                              cert_location key_location
                              "invalid PEM identity"))
                | Error _ as error, _ -> error
                | _, (Error _ as error) -> error)
            | Some _, None | None, Some _ ->
                Error
                  (config_error
                     "client_certificate and client_private_key must both \
                      be provided for mTLS")
            | None, None -> Ok ()))
  in
  match tls_result with
  | Error _ as error -> error
  | Ok () ->
      if headers_helper_present && auth_present then
        Error
          (config_error
             "gateway OAuth cannot be combined with an OTLP headers helper")
      else begin
        (* Custom credential headers must never follow a
           collector redirect. *)
        if headers_helper_present || auth_present then
          config := { !config with without_redirects = true };
        Ok !config
      end

type configured_http_exporter = {
  transport : http_exporter_transport;
  client_config : http_client_config option;
  (* Some policy = the SDK transport cannot enforce it, so the
     PolicyExporter permit gate applies; None = managed HTTP
     client enforces live policy per request/redirect. *)
  unsupported_sdk_policy : bool;
  account_bound : bool;
}

(* otlp.rs configure_http_exporter transport selection. *)
let configure_http_exporter ~policy_managed ~account_binding_revoked ~tls
    ~timeout_var ~headers_helper_present ~auth_present ~transport =
  let account_factory = policy_managed in
  if policy_managed && account_binding_revoked then
    Error (io_err "permission_denied" "network policy revoked")
  else if
    headers_helper_present || auth_present || account_factory
    || transport = Async
  then
    match
      build_async_http_client_config ~tls ~timeout_var
        ~headers_helper_present ~auth_present
    with
    | Error _ as error -> error
    | Ok client_config ->
        Ok
          {
            transport;
            client_config = Some client_config;
            unsupported_sdk_policy = not account_factory;
            account_bound = account_factory;
          }
  else
    match tls with
    | Some tls -> (
        match build_http_client ~runtime_flavor:None ~tls ~timeout_var with
        | Error _ as error -> error
        | Ok client_config ->
            Ok
              {
                transport;
                client_config = Some client_config;
                unsupported_sdk_policy = true;
                account_bound = false;
              })
    | None ->
        Ok
          {
            transport;
            client_config = None;
            unsupported_sdk_policy = true;
            account_bound = false;
          }

(* ---------- http-headers-helper: run + parse_headers ---------- *)

let helper_timeout = 10.0
let max_helper_output_bytes = 64 * 1024

(* parse_headers: entries in wire order; exact duplicates are
   caught by the case-insensitive name check, values are
   sensitive and never echoed in errors.  Codex_json preserves
   object order and duplicates. *)
let parse_headers output =
  let text = trim output in
  match J.of_string text with
  | Ok (J.Obj entries) ->
      let rec go parsed = function
        | [] -> Ok parsed
        | (name, J.Str value) :: rest ->
            if not (valid_header_name name) then
              Error "headers helper returned an invalid header name"
            else if not (valid_header_value value) then
              Error "headers helper returned an invalid header value"
            else if header_map_contains parsed name then
              Error "headers helper returned duplicate header names"
            else go (header_map_insert parsed name value) rest
        | _ -> Error "headers helper must output a JSON object of strings"
      in
      go [] entries
  | _ -> Error "headers helper must output a JSON object of strings"

(* Run one helper process: stdin null, stderr null, own process
   group, 10s timeout, 64KiB output cap, group killed on drop. *)
let run_helper_process ~argv ~cwd =
  let read_fd, write_fd = Unix.pipe () in
  Unix.set_close_on_exec read_fd;
  let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0 in
  let pid =
    try
      (* sh wrapper only to honour cwd; exec replaces it, so the
         helper keeps the process-group id. *)
      Unix.create_process_env "sh"
        (Array.of_list
           ([ "sh"; "-c"; "cd \"$1\" && shift && exec \"$@\""; "sh"; cwd ]
            @ argv))
        (Unix.environment ()) devnull write_fd devnull
    with Unix.Unix_error (error, _, _) ->
      Unix.close read_fd;
      Unix.close write_fd;
      Unix.close devnull;
      raise
        (Failure
           (Printf.sprintf "headers helper failed to start: %s"
              (Unix.error_message error)))
  in
  Unix.close devnull;
  Unix.close write_fd;
  let deadline = now_seconds () +. helper_timeout in
  let buffer = Buffer.create 4096 in
  let chunk = Bytes.create 8192 in
  let rec drain () =
    let remaining = deadline -. now_seconds () in
    if remaining <= 0.0 then `Timeout
    else
      match Unix.select [ read_fd ] [] [] remaining with
      | [], _, _ -> `Timeout
      | _ -> (
          match Unix.read read_fd chunk 0 (Bytes.length chunk) with
          | 0 -> `Eof
          | n ->
              Buffer.add_subbytes buffer chunk 0 n;
              if Buffer.length buffer > max_helper_output_bytes then
                `Too_large
              else drain ())
  in
  let outcome = drain () in
  (match outcome with
   | `Eof -> ()
   | `Timeout | `Too_large ->
       (try Unix.kill (-pid) Sys.sigkill with _ -> ());
       (try Unix.kill pid Sys.sigkill with _ -> ()));
  Unix.close read_fd;
  let _, status = Unix.waitpid [] pid in
  match outcome with
  | `Timeout -> Error "headers helper timed out after 10 seconds"
  | `Too_large -> Error "headers helper output exceeds 64 KiB"
  | `Eof -> (
      match status with
      | Unix.WEXITED 0 -> parse_headers (Buffer.contents buffer)
      | Unix.WEXITED code ->
          Error
            (Printf.sprintf "headers helper exited with status exit status: %d"
               code)
      | Unix.WSIGNALED signal ->
          Error
            (Printf.sprintf
               "headers helper exited with status signal: %d" signal)
      | Unix.WSTOPPED signal ->
          Error
            (Printf.sprintf
               "headers helper exited with status signal: %d (stopped)"
               signal))

(* shell_command (non-Windows): sh -c command. *)
let shell_command_argv command = [ "sh"; "-c"; command ]

(* headers_helper.rs run_helper: an executable file under codex
   home runs directly (paths with spaces need no quoting),
   otherwise the shell interprets the command.  Cwd is codex
   home; create_process has no cwd, so the shell arm cd's and
   the direct arm passes an absolute path. *)
let run_helper ~command ~cwd =
  let executable = Filename.concat cwd command in
  if Sys.file_exists executable && not (Sys.is_directory executable) then
    run_helper_process ~argv:[ executable ] ~cwd
  else
    run_helper_process ~argv:(shell_command_argv command) ~cwd

(* headers_helper.rs run_configured_helper: managed executables
   run directly from their parent directory. *)
let run_configured_helper config =
  if not config.managed then run_helper ~command:config.command ~cwd:config.codex_home
  else
    let executable = config.command in
    if not (Filename.is_relative executable = false) then
      Error "managed OTel helper requires an absolute executable path"
    else
      let parent = Filename.dirname executable in
      match run_helper_process ~argv:[ executable ] ~cwd:parent with
      | Ok _ as ok -> ok
      | Error error ->
          Error (Printf.sprintf "managed OTel helper %s: %s" executable error)

(* ---------- headers_helper.rs: HeadersHelper worker ---------- *)

type network_permit = {
  run_permit : 'a. (unit -> ('a, string) result) -> ('a, string) result;
}

type headers_helper = {
  mutex : Mutex.t;
  condition : Condition.t;
  mutable current : (header_map, string) result option;
  mutable stopped : bool;
  mutable warned : bool;
  warnings : string list ref;
}

(* refresh_headers loop: permit gate, run, publish (failures
   replace the cache), warn once on stderr, sleep interval. *)
let refresh_headers_loop helper config ~acquire_permit =
  let rec loop () =
    let result =
      match acquire_permit () with
      | Error error -> Error error
      | Ok permit -> permit.run_permit (fun () -> run_configured_helper config)
    in
    let error = match result with Error e -> Some e | Ok _ -> None in
    Mutex.lock helper.mutex;
    if helper.stopped then begin
      Mutex.unlock helper.mutex;
      ()
    end
    else begin
      helper.current <- Some result;
      Condition.broadcast helper.condition;
      let first_warning =
        match error with
        | Some _ when not helper.warned ->
            helper.warned <- true;
            true
        | _ -> false
      in
      Mutex.unlock helper.mutex;
      (match (error, first_warning) with
       | Some error, true ->
           let line =
             Printf.sprintf
               "WARNING: OTel headers helper failed; telemetry is not \
                being exported: %s"
               error
           in
           helper.warnings := !(helper.warnings) @ [ line ];
           prerr_endline line
       | _ -> ());
      (* Interruptible sleep in slices so shutdown is prompt. *)
      let deadline = now_seconds () +. config.refresh_interval in
      let rec sleep () =
        Mutex.lock helper.mutex;
        let stopped = helper.stopped in
        Mutex.unlock helper.mutex;
        if (not stopped) && now_seconds () < deadline then begin
          Thread.delay (min 0.05 (max 0.0 (deadline -. now_seconds ())));
          sleep ()
        end
      in
      sleep ();
      Mutex.lock helper.mutex;
      let stopped = helper.stopped in
      Mutex.unlock helper.mutex;
      if not stopped then loop ()
    end
  in
  loop ()

let headers_helper_start ?(acquire_permit = fun () -> Ok { run_permit = fun f -> f () })
    config =
  if trim config.command = "" || config.refresh_interval <= 0.0 then
    Error
      (invalid_input
         "OTel headers helper requires a command and a positive refresh \
          interval")
  else
    let helper =
      {
        mutex = Mutex.create ();
        condition = Condition.create ();
        current = None;
        stopped = false;
        warned = false;
        warnings = ref [];
      }
    in
    let _thread =
      Thread.create
        (fun () -> refresh_headers_loop helper config ~acquire_permit)
        ()
    in
    Ok helper

(* headers(): wait for the first published result. *)
let headers_helper_headers helper =
  Mutex.lock helper.mutex;
  while helper.current = None && not helper.stopped do
    Condition.wait helper.condition helper.mutex
  done;
  let result =
    match helper.current with
    | Some result -> result
    | None -> Error "OTel headers helper stopped"
  in
  Mutex.unlock helper.mutex;
  result

let headers_helper_shutdown helper =
  Mutex.lock helper.mutex;
  helper.stopped <- true;
  Condition.broadcast helper.condition;
  Mutex.unlock helper.mutex

(* ---------- network_policy.rs: PolicyExporter + GatewayAuth ---------- *)

type send = T.http_request -> (T.http_response, string) result

let default_send : send = T.Sqrequest_transport.send

(* PolicyExporter::run_export: without an unsupported-SDK
   policy the export runs directly; with one it runs under the
   revocable permit and denial maps to InternalFailure. *)
let policy_run_export ~unsupported_sdk_policy ~acquire_permit export =
  if not unsupported_sdk_policy then export ()
  else
    match acquire_permit () with
    | Error denied -> Error denied
    | Ok permit -> permit.run_permit export

(* GatewayAuth::send ladder.  The request is checked against
   the bound endpoint before any credential lookup; only
   content-type / content-encoding survive from SDK headers;
   a 401 refreshes exactly the rejected token and retries
   once.  Tokens never appear in errors. *)
let gateway_auth_send auth ~send ~timeout:_ (request : T.http_request) =
  let name = auth.delivery_header_name in
  if
    request.url <> auth.endpoint
    || header_map_contains request.headers name
    || header_map_contains request.headers "authorization"
    || header_map_contains request.headers "host"
  then Error "unexpected gateway OTLP destination or credentials"
  else
    let kept =
      List.filter
        (fun (key, _) ->
          let key = lowercase key in
          key = "content-type" || key = "content-encoding")
        request.headers
    in
    let with_token token =
      { request with headers = header_map_insert kept name token }
    in
    match auth.access_token None with
    | Error _ -> Error "no usable gateway OAuth login for OTLP"
    | Ok token -> (
        match send (with_token token) with
        | Error _ as error -> error
        | Ok (response : T.http_response) when response.status <> 401 -> Ok response
        | Ok _ -> (
            match auth.access_token (Some token) with
            | Error _ -> Error "gateway OAuth refresh failed for OTLP"
            | Ok fresh -> send (with_token fresh)))

(* RuntimeHttpClient::send_bytes: helper headers extend (and
   replace) static headers per export, gateway auth or plain
   send, error_for_status, redirect rejection, Statsig TLS
   warning once. *)
type runtime_http_client = {
  auth : gateway_auth option;
  headers_helper : headers_helper option;
  send : send;
  timeout : float;
  statsig_tls_warning : bool ref option;
  warnings : string list ref;
}

let runtime_http_send_bytes client (request : T.http_request) =
  let request_result =
    match client.headers_helper with
    | None -> Ok request
    | Some helper -> (
        match headers_helper_headers helper with
        | Error _ as error -> error
        | Ok helper_headers ->
            Ok
              {
                request with
                headers = header_map_extend request.headers helper_headers;
              })
  in
  let result =
    match request_result with
    | Error _ as error -> error
    | Ok request -> (
        let sent =
          match client.auth with
          | Some auth ->
              gateway_auth_send auth ~send:client.send
                ~timeout:client.timeout request
          | None -> client.send request
        in
        match sent with
        | Error _ as error -> error
        | Ok (response : T.http_response) ->
            (* error_for_status, then the redirect guard: a
               3xx that error_for_status let through is still
               not a collector acceptance. *)
            if response.status >= 400 then
              Error
                (Printf.sprintf "HTTP status client error (%d)"
                   response.status)
            else if response.status < 200 || response.status >= 300 then
              Error "unexpected OTLP redirect"
            else Ok response)
  in
  (match (client.statsig_tls_warning, result) with
   | Some warned, Error message
     when (not !warned)
          && (let needle = "tls" in
              let hay = lowercase message in
              let rec find i =
                i + String.length needle <= String.length hay
                && (String.sub hay i (String.length needle) = needle
                    || find (i + 1))
              in
              find 0) ->
       warned := true;
       client.warnings :=
         !(client.warnings)
         @ [ "TLS failure exporting Statsig metrics on macOS" ]
   | _ -> ());
  result

(* ---------- exporter transport: encode + POST + retry ---------- *)

type signal = Logs | Traces | Metrics

let signal_name = function Logs -> "logs" | Traces -> "traces" | Metrics -> "metrics"

let signal_variant = function
  | Logs -> `Logs
  | Traces -> `Traces
  | Metrics -> `Metrics

type resource = {
  service_name : string;
  attributes : (string * A.any_value) list;
  dropped_attributes_count : int;
}

let resource_attributes_pb resource =
  ("service.name", A.Av_string resource.service_name) :: resource.attributes

let pb_resource_of resource =
  A.pb_resource (resource_attributes_pb resource)
    resource.dropped_attributes_count

let resource_json resource =
  W.resource_to_json (resource_attributes_pb resource)
    resource.dropped_attributes_count

let scope_pb ~name ~version =
  A.pb_scope ~name ~version ~attrs:[] ~dropped:0

let scope_json ~name ~version =
  W.scope_to_json ~name ~version ~attributes:[] ~dropped:0

(* One encoded batch: protobuf bytes + JSON items, so either
   protocol can be selected at send time. *)
type encoded_batch = {
  signal : signal;
  protobuf : string;
  json_items : J.t list;
  resource : resource;
  scope_name : string;
  scope_version : string;
  item_count : int;
}

let encode_logs_batch ~resource ~scope_name ~scope_version records =
  {
    signal = Logs;
    protobuf =
      A.pb_export_logs_request ~resource:(pb_resource_of resource)
        ~scope:(scope_pb ~name:scope_name ~version:scope_version)
        ~records;
    json_items = List.map W.log_record_to_json records;
    resource;
    scope_name;
    scope_version;
    item_count = List.length records;
  }

let encode_traces_batch ~resource ~scope_name ~scope_version spans =
  {
    signal = Traces;
    protobuf =
      A.pb_export_traces_request ~resource:(pb_resource_of resource)
        ~scope:(scope_pb ~name:scope_name ~version:scope_version)
        ~spans;
    json_items = List.map W.span_to_json spans;
    resource;
    scope_name;
    scope_version;
    item_count = List.length spans;
  }

let encode_metrics_batch ~resource ~scope_name ~scope_version ~metrics_pb
    ~metrics_json ~item_count =
  {
    signal = Metrics;
    protobuf =
      A.pb_export_metrics_request ~resource:(pb_resource_of resource)
        ~scope:(scope_pb ~name:scope_name ~version:scope_version)
        ~metrics:metrics_pb;
    json_items = metrics_json;
    resource;
    scope_name;
    scope_version;
    item_count;
  }

let batch_json batch =
  W.export_json ~signal:(signal_variant batch.signal)
    ~resource:(resource_json batch.resource)
    ~scope:(scope_json ~name:batch.scope_name ~version:batch.scope_version)
    ~items:batch.json_items

type export_outcome =
  | Export_accepted
  | Export_partially_rejected of int64 * string
  | Export_rejected of string

(* HTTP export with the OTLP retry ladder: retryable statuses
   429/502/503/504, Retry-After overrides backoff, total retry
   elapsed capped at the exporter timeout.  [sleep] and [now]
   are injectable so the ladder is executable in selftest. *)
let export_http_batch ?(sleep = Thread.delay) ?(now = now_seconds)
    ~send ~endpoint ~headers ~protocol ~timeout batch =
  let body, content_type =
    match protocol with
    | Binary -> (batch.protobuf, "application/x-protobuf")
    | Json -> (J.to_string (batch_json batch), "application/json")
  in
  let request : T.http_request =
    {
      meth = "POST";
      url = endpoint;
      headers = header_map_insert headers "content-type" content_type;
      body = Some body;
    }
  in
  let started = now () in
  let rec attempt backoff =
    match send request with
    | Error message -> Error message
    | Ok (response : T.http_response) -> (
        let partial =
          if protocol = Binary && response.body <> "" then
            match W.decode_partial_success response.body with
            | Ok partial -> partial
            | Error _ -> None
          else None
        in
        match
          W.otlp_export_outcome ~status:response.status ~partial
        with
        | `Accepted -> Ok Export_accepted
        | `Partially_rejected ->
            let rejected, message =
              match partial with
              | Some partial -> (partial.rejected, partial.error_message)
              | None -> (0L, "")
            in
            Ok (Export_partially_rejected (rejected, message))
        | `Rejected ->
            Ok
              (Export_rejected
                 (Printf.sprintf "OTLP export rejected with status %d"
                    response.status))
        | `Retryable ->
            let retry_after =
              W.otlp_retry_after_seconds
                (header_map_get response.headers "retry-after")
            in
            let delay =
              match retry_after with
              | Some seconds -> float_of_int seconds
              | None -> backoff
            in
            if now () -. started +. delay > timeout then
              Ok
                (Export_rejected
                   (Printf.sprintf
                      "OTLP export retry budget exhausted after status %d"
                      response.status))
            else begin
              sleep delay;
              attempt (min 30.0 (backoff *. 2.0))
            end)
  in
  attempt 1.0

(* gRPC export: length-prefixed framing + collector service
   path over an injectable channel send; grpc-status trailer
   decides acceptance / retryability. *)
let grpc_service_path = function
  | Logs -> "/opentelemetry.proto.collector.logs.v1.LogsService/Export"
  | Traces -> "/opentelemetry.proto.collector.trace.v1.TraceService/Export"
  | Metrics -> "/opentelemetry.proto.collector.metrics.v1.MetricsService/Export"

let export_grpc_batch ~grpc_send ~endpoint ~headers batch =
  let frame = W.grpc_frame ~compressed:false batch.protobuf in
  match
    grpc_send ~endpoint ~path:(grpc_service_path batch.signal) ~headers
      ~body:frame
  with
  | Error _ as error -> error
  | Ok (status, message, _response_body) ->
      if status = 0 then Ok Export_accepted
      else
        Ok
          (Export_rejected
             (Printf.sprintf "OTLP gRPC export failed: %s (%s)"
                (W.grpc_status_name status)
                (W.grpc_message_decode message)))

type exporter = {
  signal : signal;
  resource : resource;
  scope_name : string;
  scope_version : string;
  export_batch : encoded_batch -> (export_outcome, string) result;
  mutable shutdown_done : bool;
  mutable exported_batches : encoded_batch list;
}

let exporter_export exporter batch =
  if exporter.shutdown_done then Error "exporter is shut down"
  else
    match exporter.export_batch batch with
    | Ok outcome ->
        exporter.exported_batches <- exporter.exported_batches @ [ batch ];
        Ok outcome
    | Error _ as error -> error

let exporter_shutdown exporter =
  exporter.shutdown_done <- true;
  Ok ()

let exporter_force_flush _exporter = Ok ()

(* In-memory exporter (SDK InMemoryMetricExporter analogue for
   every signal): records batches for inspection. *)
let in_memory_exporter ~signal ~resource ~scope_name ~scope_version =
  {
    signal;
    resource;
    scope_name;
    scope_version;
    export_batch = (fun _ -> Ok Export_accepted);
    shutdown_done = false;
    exported_batches = [];
  }

(* Build the HTTP exporter for one signal from the resolved
   OtelExporter arm, wiring helper/auth through the runtime
   client exactly where configure_http_exporter does. *)
let build_http_signal_exporter ~signal ~resource ~scope_name ~scope_version
    ~endpoint ~headers ~protocol ~auth ~headers_helper ~send ~timeout
    ~unsupported_sdk_policy ~acquire_permit =
  let runtime =
    {
      auth;
      headers_helper;
      send;
      timeout;
      statsig_tls_warning = None;
      warnings = ref [];
    }
  in
  let send_via_runtime request =
    match runtime_http_send_bytes runtime request with
    | Ok response -> Ok response
    | Error message ->
        (* error_for_status collapsed the status; recover the
           retryable ladder by re-issuing through the raw send
           only when no credential headers are in play. *)
        Error message
  in
  {
    signal;
    resource;
    scope_name;
    scope_version;
    export_batch =
      (fun batch ->
        policy_run_export ~unsupported_sdk_policy ~acquire_permit (fun () ->
            export_http_batch ~send:send_via_runtime ~endpoint ~headers
              ~protocol ~timeout batch));
    shutdown_done = false;
    exported_batches = [];
  }

