(* Completeness deepening round 12 (2026-12-24): otel
   session-telemetry / metrics / provider root supply shallow
   surface, semantic 1:1 at 52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_otel (46 entries) was the本体 of:
   auth-storage observation mutation (phase, secure-error cause
   walk, save failure, load/save/delete attempt outcomes over
   record_attempt), SessionTelemetry builders (SSE-delta
   suppression, tool-result log config, auth-env / app-server
   client / model / inference-request / metrics-service-name /
   product-SKU metadata, metrics attachment with and without
   metadata tags, metrics-config construction, provider metrics
   adoption, skill-invocation user id), log_tool_result_with_tags
   (result/log-output split, exec_command paired counters, then
   tool_result_with_tags), global metrics installation / timer /
   Statsig settings, buffered global operation/duration admission
   (256 pending, 16 tags, 1024 metadata bytes, instrument and tag
   validation in upstream order), catalog-lookup endpoint scoping
   and recording, MetricsConfig builders (http client factory,
   resource attributes suppressed for Statsig/None, export
   interval, runtime reader), process-start once counter,
   responses-api runtime summary projection, OTLP gRPC TLS config
   construction, Tokio runtime flavor probe, OtelProvider
   http-traces/http-metrics construction scope ladder and layer
   construction with log/trace export filters, and multi-agent
   spawned / turn-lifecycle / stop-accepted trace events plus
   bounded counters.  Live effects (exporter SDK construction,
   socket/TLS setup, channel sends, disk reads) stay with the
   wiring modules; every decision those calls depend on is
   computed here over supplied state, with outcomes injected so
   the ladders are executable.  Process-global state (installed
   metrics, buffered operations, catalog pending counts,
   process-start flag, catalog task-locals) is real module state
   unless a supplied state object overrides it.  Copy complete
   first; literals verbatim.  Credential values never cross the
   JSON boundary: headers helpers, factories and auth metadata
   are presence/shape only, and the embedded Statsig API key is
   represented by header presence, never by value.

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over the default
   session/observation/config unless a parameter object carries
   supplied state (["self"] / ["state"] / ["session"] /
   ["metadata"]) or an outcome field (["response"], ["error"],
   ["result"], ...).  Results are [{ok:true, value|...}] /
   [{ok:false, error}] with upstream variant names and messages
   verbatim where upstream returns a Result; builder methods
   return the updated self object directly. *)

module J = Codex_json
module U = Codex_encoding_utilities

(* ---------- JSON boundary helpers ---------- *)

let field name j = J.get name j
let field_string name j = J.get_string name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default

let int_of_json default = function
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | _ -> default
let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default
let float_of_json default = function
  | J.Num n -> Option.value (float_of_string_opt n) ~default
  | _ -> default
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let is_present = function J.Null -> false | _ -> true
let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> J.get name j | _ -> None)
    params
let injected_bool name params =
  match injected name params with Some (J.Bool b) -> b | _ -> false
let state_of params =
  match injected "self" params with
  | Some _ as s -> s
  | None -> (
      match injected "state" params with
      | Some _ as s -> s
      | None -> injected "session" params)
let set_field name value = function
  | J.Obj fields -> J.obj ((name, value) :: List.remove_assoc name fields)
  | _ -> J.obj [ (name, value) ]
let remove_field name = function
  | J.Obj fields -> J.obj (List.remove_assoc name fields)
  | other -> other
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]
let err_json e = J.obj [ ("ok", J.bool false); ("error", e) ]
let variant name = J.obj [ ("variant", J.str name) ]
let variant_with name fields = J.obj (("variant", J.str name) :: fields)
let error_variant_message name message =
  variant_with name [ ("message", J.str message) ]
(* A parameter that is an Option<String> upstream: Null is None, a
   string is Some, an object may carry ["value"]. *)
let opt_string_param = function
  | J.Null -> None
  | J.Str s -> Some s
  | J.Obj _ as j -> field_string "value" j
  | _ -> None
let string_param name j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match field_string name j with
      | Some s -> s
      | None -> string_or_empty (Option.value (field "value" j) ~default:J.Null))
  | _ -> ""
(* Tags cross as [["key","value"],...] or as an object. *)
let tags_of_json j =
  match j with
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v)
          | J.Obj _ as o -> (
              match (field_string "key" o, field_string "value" o) with
              | Some k, Some v -> Some (k, v)
              | _ -> None)
          | _ -> None)
        xs
  | J.Obj fields ->
      List.filter_map
        (fun (k, v) -> match v with J.Str s -> Some (k, s) | _ -> None)
        fields
  | _ -> []
let tags_json tags =
  J.arr (List.map (fun (k, v) -> J.arr [ J.str k; J.str v ]) tags)
let starts_with prefix s = U.starts_with ~prefix s
let camel_to_snake s =
  let buf = Buffer.create (String.length s + 4) in
  String.iteri
    (fun i c ->
      if c >= 'A' && c <= 'Z' then begin
        if i > 0 then Buffer.add_char buf '_';
        Buffer.add_char buf (Char.lowercase_ascii c)
      end
      else Buffer.add_char buf c)
    s;
  Buffer.contents buf
(* Enum values cross as "VariantName", "snake_case", or
   {variant:"VariantName", ...}; normalize to snake_case. *)
let enum_snake j =
  let raw =
    match j with
    | J.Str s -> s
    | J.Obj _ -> Option.value (field_string "variant" j) ~default:""
    | _ -> ""
  in
  if String.contains raw '_' || raw = String.lowercase_ascii raw then raw
  else camel_to_snake raw

(* ---------- upstream constants (verbatim) ---------- *)
let tool_call_count_metric = "codex.tool.call"
let tool_call_duration_metric = "codex.tool.call.duration_ms"
let exec_command_duration_total_metric = "codex.exec_command.duration_total_ms"
let exec_command_count_metric = "codex.exec_command.calls"
let multi_agent_turn_lifecycle_metric = "codex.multi_agent.turn.lifecycle"
let multi_agent_spawned_metric = "codex.multi_agent.spawned"
let multi_agent_stop_accepted_metric = "codex.multi_agent.stop_accepted"
let process_start_metric = "codex.process.start"
let catalog_lookup_metric = "codex.remote_models.lookup.outcome"
let catalog_lookup_collect_metric = "codex.remote_models.lookup.collect"
let originator_tag = "originator"
let otel_target_prefix = "codex_otel"
let otel_log_only_target = "codex_otel.log_only"
let otel_trace_safe_target = "codex_otel.trace_safe"
let statsig_otlp_http_endpoint = "https://ab.chatgpt.com/otlp/v1/metrics"
let statsig_api_key_header = "statsig-api-key"
let max_pending_operations = 256
let max_metadata_bytes = 1024
let max_buffered_tags = 16
let default_function_namespace = "functions"

(* ---------- metrics validation (metrics/validation.rs, error.rs) ---------- *)
type metrics_error =
  | Operation_metadata_too_large
  | Empty_metric_name
  | Invalid_metric_name of string
  | Empty_tag_component of string
  | Invalid_tag_component of string * string
  | Exporter_disabled
  | Negative_counter_increment of string * int64
  | Exporter_build of string
  | Invalid_config of string
  | Provider_shutdown of string
  | Runtime_snapshot_unavailable
  | Runtime_snapshot_collect of string
let metrics_error_variant = function
  | Operation_metadata_too_large -> "OperationMetadataTooLarge"
  | Empty_metric_name -> "EmptyMetricName"
  | Invalid_metric_name _ -> "InvalidMetricName"
  | Empty_tag_component _ -> "EmptyTagComponent"
  | Invalid_tag_component _ -> "InvalidTagComponent"
  | Exporter_disabled -> "ExporterDisabled"
  | Negative_counter_increment _ -> "NegativeCounterIncrement"
  | Exporter_build _ -> "ExporterBuild"
  | Invalid_config _ -> "InvalidConfig"
  | Provider_shutdown _ -> "ProviderShutdown"
  | Runtime_snapshot_unavailable -> "RuntimeSnapshotUnavailable"
  | Runtime_snapshot_collect _ -> "RuntimeSnapshotCollect"
let metrics_error_message = function
  | Operation_metadata_too_large ->
      "operation metrics exceed the metadata size or tag count limit"
  | Empty_metric_name -> "metric name cannot be empty"
  | Invalid_metric_name name ->
      "metric name contains invalid characters: " ^ name
  | Empty_tag_component label -> label ^ " cannot be empty"
  | Invalid_tag_component (label, value) ->
      label ^ " contains invalid characters: " ^ value
  | Exporter_disabled -> "metrics exporter is disabled"
  | Negative_counter_increment (name, inc) ->
      Printf.sprintf "counter increment must be non-negative for %s: %Ld" name
        inc
  | Exporter_build _ -> "failed to build OTLP metrics exporter"
  | Invalid_config message -> "invalid OTLP metrics configuration: " ^ message
  | Provider_shutdown _ -> "failed to flush or shutdown metrics provider"
  | Runtime_snapshot_unavailable ->
      "runtime metrics snapshot reader is not enabled"
  | Runtime_snapshot_collect _ ->
      "failed to collect runtime metrics snapshot from metrics reader"
let metrics_error_json e =
  error_variant_message (metrics_error_variant e) (metrics_error_message e)
let is_ascii_alphanumeric c =
  (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
let is_metric_char c =
  is_ascii_alphanumeric c || c = '.' || c = '_' || c = '-'
let is_tag_key_char c =
  is_ascii_alphanumeric c || c = '.' || c = '_' || c = '-' || c = '/'
  || c = '+'
let all_chars pred s =
  let rec go i = i >= String.length s || (pred s.[i] && go (i + 1)) in
  go 0
let validate_metric_name name =
  if name = "" then Error Empty_metric_name
  else if not (all_chars is_metric_char name) then
    Error (Invalid_metric_name name)
  else Ok ()
let validate_tag_component value label is_valid =
  if value = "" then Error (Empty_tag_component label)
  else if not (all_chars is_valid value) then
    Error (Invalid_tag_component (label, value))
  else Ok ()
let validate_tag_key key = validate_tag_component key "tag key" is_tag_key_char
let validate_tag_value value =
  validate_tag_component value "tag value" (fun c ->
      c = ':' || is_tag_key_char c)
(* validate_tags over a BTreeMap: sorted keys, key before value. *)
let validate_tags tags =
  let sorted = List.sort (fun (a, _) (b, _) -> String.compare a b) tags in
  let rec go = function
    | [] -> Ok ()
    | (key, value) :: rest -> (
        match validate_tag_key key with
        | Error _ as e -> e
        | Ok () -> (
            match validate_tag_value value with
            | Error _ as e -> e
            | Ok () -> go rest))
  in
  go sorted
(* sanitize_metric_tag_value is reused from Codex_string_truncation
   (utils/string本体); bounded_originator_tag_value and
   bounded_product_sku are transcribed here because the shallow
   module carrying them sits after this one in dune order, and the
   analytics copy of bounded_product_sku drops unknown SKUs where
   upstream maps them to "other" (overlap registered in
   COVERAGE.md, nothing replaced). *)
let sanitize_metric_tag_value = Codex_string_truncation.sanitize_metric_tag_value
let known_originator_tag_values =
  [ "codex_desktop"; "codex-app-server"; "codex_mcp_server"; "codex_cli_rs";
    "codex-tui"; "codex_vscode"; "none"; "codex_exec"; "codex-cli";
    "codex_sdk_ts"; "codex-app-server-sdk" ]
let bounded_originator_tag_value originator =
  let sanitized = sanitize_metric_tag_value originator in
  if List.mem sanitized known_originator_tag_values then sanitized else "other"
let known_product_skus = [ "codex" ]
let bounded_product_sku = function
  | None | Some "" -> None
  | Some sku ->
      Some
        (match List.find_opt (fun known -> known = sku) known_product_skus with
        | Some known -> known
        | None -> "other")
(* secure_error_kind is reused from Codex_analytics_events_traces
   (auth_storage.rs本体, same arm table). *)
let secure_error_kind = Codex_analytics_events_traces.secure_error_kind

(* ---------- auth_storage.rs: StorageTelemetry observation ---------- *)
type outcome = Not_attempted | Success | Not_found | Error_outcome
let outcome_to_string = function
  | Not_attempted -> "not_attempted"
  | Success -> "success"
  | Not_found -> "not_found"
  | Error_outcome -> "error"
let outcome_of_string = function
  | "success" -> Success
  | "not_found" -> Not_found
  | "error" -> Error_outcome
  | _ -> Not_attempted
type save_failure = { stage : string; reason : string option }
type observation = {
  credential_kind : string;
  mode : string;
  selected_store : string;
  actual_store : string;
  operation : string;
  secure_outcome : outcome;
  outcome : outcome;
  duration_ms : int64;
  phase : string;
  secure_error : string;
  save_failure : save_failure option;
  originator : string;
}
let default_observation =
  { credential_kind = "codex";
    mode = "file";
    selected_store = "file";
    actual_store = "file";
    operation = "load";
    secure_outcome = Not_attempted;
    outcome = Not_attempted;
    duration_ms = 0L;
    phase = "policy";
    secure_error = "none";
    save_failure = None;
    originator = "none" }
let observation_of_json j =
  let str name default =
    Option.value (field_string name j) ~default
  in
  { credential_kind = enum_snake (Option.value (field "credential_kind" j) ~default:(J.str "codex"));
    mode = enum_snake (Option.value (field "mode" j) ~default:(J.str "file"));
    selected_store =
      enum_snake (Option.value (field "selected_store" j) ~default:(J.str "file"));
    actual_store =
      enum_snake
        (Option.value (field "actual_store" j)
           ~default:
             (Option.value (field "selected_store" j) ~default:(J.str "file")));
    operation = enum_snake (Option.value (field "operation" j) ~default:(J.str "load"));
    secure_outcome =
      outcome_of_string (str "secure_outcome" "not_attempted");
    outcome = outcome_of_string (str "outcome" "not_attempted");
    duration_ms =
      int64_of_json 0L (Option.value (field "duration_ms" j) ~default:J.Null);
    phase = enum_snake (Option.value (field "phase" j) ~default:(J.str "policy"));
    secure_error = str "secure_error" "none";
    save_failure =
      (match field "save_failure" j with
      | Some (J.Obj _ as f) ->
          Some
            { stage = Option.value (field_string "stage" f) ~default:"";
              reason = field_string "reason" f }
      | _ -> None);
    originator = str "originator" "none" }
let observation_json o =
  J.obj
    [ ("credential_kind", J.str o.credential_kind);
      ("mode", J.str o.mode);
      ("selected_store", J.str o.selected_store);
      ("actual_store", J.str o.actual_store);
      ("operation", J.str o.operation);
      ("secure_outcome", J.str (outcome_to_string o.secure_outcome));
      ("outcome", J.str (outcome_to_string o.outcome));
      ("duration_ms", J.int64 o.duration_ms);
      ("phase", J.str o.phase);
      ("secure_error", J.str o.secure_error);
      ( "save_failure",
        match o.save_failure with
        | Some f ->
            J.obj
              [ ("stage", J.str f.stage);
                ("reason", opt_string_json f.reason) ]
        | None -> J.Null );
      ("originator", J.str o.originator) ]
let observation_of_params params =
  match state_of params with
  | Some (J.Obj _ as s) -> (
      match field "observation" s with
      | Some (J.Obj _ as o) -> observation_of_json o
      | _ -> observation_of_json s)
  | _ -> default_observation
(* with_phase: pinned operations retain their configured mode but
   never re-evaluate fallback policy. *)
let with_phase observation phase = { observation with phase }
let with_phase_json ~phase =
  let observation = observation_of_params [ phase ] in
  observation_json (with_phase observation (enum_snake phase))
(* record_secure_error: walk the cause chain; an io::Error whose
   kind classifies wins immediately, an io::Error that does not
   classify continues through its inner error (get_ref), any other
   error continues through source(); exhaustion is "other".
   Messages are never read. *)
type error_cause =
  | Io_cause of string * error_cause option
  | Other_cause of error_cause option
let rec record_secure_error observation = function
  | None -> { observation with secure_error = "other" }
  | Some (Io_cause (kind, inner)) -> (
      match secure_error_kind kind with
      | Some category -> { observation with secure_error = category }
      | None -> record_secure_error observation inner)
  | Some (Other_cause source) -> record_secure_error observation source
let rec error_cause_of_json j =
  match j with
  | J.Obj _ ->
      let inner =
        match field "get_ref" j with
        | Some ((J.Obj _) as inner) -> Some (error_cause_of_json inner)
        | _ -> (
            match field "inner" j with
            | Some ((J.Obj _) as inner) -> Some (error_cause_of_json inner)
            | _ -> None)
      in
      let source =
        match field "source" j with
        | Some ((J.Obj _) as source) -> Some (error_cause_of_json source)
        | _ -> None
      in
      (match field_string "kind" j with
      | Some kind -> Io_cause (kind, inner)
      | None -> (
          match field_string "io_kind" j with
          | Some kind -> Io_cause (kind, inner)
          | None -> Other_cause source))
  | J.Str kind -> Io_cause (kind, None)
  | _ -> Other_cause None
let record_secure_error_json ~error =
  let observation = observation_of_params [ error ] in
  let cause =
    match error with
    | J.Arr (first :: _) -> Some (error_cause_of_json first)
    | J.Null -> None
    | other -> Some (error_cause_of_json other)
  in
  observation_json (record_secure_error observation cause)
let record_save_failure observation stage reason =
  { observation with save_failure = Some { stage; reason } }
let record_save_failure_json ~stage ~reason =
  let observation = observation_of_params [ stage; reason ] in
  observation_json
    (record_save_failure observation (string_param "stage" stage)
       (opt_string_param reason))
(* record_attempt: actual store and outcome always move; secure
   stores also move secure_outcome, clearing secure_error and the
   save failure on non-error and defaulting secure_error to
   "other" on error when still "none". *)
let record_attempt observation store outcome =
  let observation = { observation with actual_store = store; outcome } in
  if store = "direct_keyring" || store = "secrets" then
    let observation = { observation with secure_outcome = outcome } in
    if outcome <> Error_outcome then
      { observation with secure_error = "none"; save_failure = None }
    else if observation.secure_error = "none" then
      { observation with secure_error = "other" }
    else observation
  else observation
let result_outcome_load = function
  | `Ok_some -> Success
  | `Ok_none -> Not_found
  | `Err -> Error_outcome
let result_outcome_save = function `Ok -> Success | `Err -> Error_outcome
let result_outcome_delete = function
  | `Ok_true -> Success
  | `Ok_false -> Not_found
  | `Err -> Error_outcome
(* Result shapes cross as {ok:true,value:...} / {ok:false,...},
   {variant:"Ok"/"Err", value:...}, or a bare value (Ok). *)
let result_tag j =
  match j with
  | J.Obj _ -> (
      match field "ok" j with
      | Some (J.Bool b) -> if b then `Ok else `Err
      | _ -> (
          match field_string "variant" j with
          | Some ("Err" | "Error") -> `Err
          | _ -> `Ok))
  | _ -> `Ok

let result_value j =
  match j with
  | J.Obj _ -> Option.value (field "value" j) ~default:J.Null
  | other -> other

let record_load_attempt observation store result =
  let outcome =
    match result_tag result with
    | `Err -> result_outcome_load `Err
    | `Ok ->
        if is_present (result_value result) then result_outcome_load `Ok_some
        else result_outcome_load `Ok_none
  in
  record_attempt observation store outcome

let record_save_attempt observation store result =
  let outcome =
    match result_tag result with
    | `Err -> result_outcome_save `Err
    | `Ok -> result_outcome_save `Ok
  in
  record_attempt observation store outcome

let record_delete_attempt observation store result =
  let outcome =
    match result_tag result with
    | `Err -> result_outcome_delete `Err
    | `Ok ->
        if bool_of_json false (result_value result) then
          result_outcome_delete `Ok_true
        else result_outcome_delete `Ok_false
  in
  record_attempt observation store outcome

let record_load_attempt_json ~store ~result =
  observation_json
    (record_load_attempt (observation_of_params [ store; result ])
       (enum_snake store) result)

let record_save_attempt_json ~store ~result =
  observation_json
    (record_save_attempt (observation_of_params [ store; result ])
       (enum_snake store) result)

let record_delete_attempt_json ~store ~result =
  observation_json
    (record_delete_attempt (observation_of_params [ store; result ])
       (enum_snake store) result)

(* ---------- events/session_telemetry.rs + skill_invocation.rs ---------- *)

(* Session state crosses as the SessionTelemetry object; metadata
   fields live under ["metadata"] when present, else at top level.
   Unknown fields are preserved verbatim. *)
let session_of_params params =
  match state_of params with
  | Some (J.Obj _ as s) -> s
  | _ -> J.obj [ ("metadata", J.obj []) ]

let metadata_of session =
  match field "metadata" session with
  | Some (J.Obj _ as m) -> m
  | _ -> session

let set_metadata_field session name value =
  match field "metadata" session with
  | Some (J.Obj _ as m) -> set_field "metadata" (set_field name value m) session
  | _ -> set_field name value session

let metadata_string session name =
  field_string name (metadata_of session)

let without_sse_delta_logs session = set_field "log_sse_deltas" (J.bool false) session

let without_sse_delta_logs_json () = without_sse_delta_logs (session_of_params [])

let without_sse_delta_logs_with ~state =
  without_sse_delta_logs (session_of_params [ state ])

let with_tool_result_log_config session config =
  set_field "tool_result_log_config" config session

let with_tool_result_log_config_json ~config =
  with_tool_result_log_config (session_of_params [ config ]) config

let with_auth_env session auth_env =
  set_metadata_field session "auth_env" auth_env

let with_auth_env_json ~auth_env =
  with_auth_env (session_of_params [ auth_env ]) auth_env

let with_app_server_client session name version =
  let session = set_metadata_field session "client_name" (opt_string_json name) in
  set_metadata_field session "client_version" (opt_string_json version)

let with_app_server_client_json ~name ~version =
  with_app_server_client (session_of_params [ name; version ])
    (opt_string_param name) (opt_string_param version)

let with_model session model slug =
  let session = set_metadata_field session "model" (J.str model) in
  set_metadata_field session "slug" (J.str slug)

let with_model_json ~model ~slug =
  with_model (session_of_params [ model; slug ]) (string_param "model" model)
    (string_param "slug" slug)

(* ReasoningEffort crosses as its Display string or {variant}. *)
let with_inference_request session service_tier model_reasoning_effort =
  let session =
    set_metadata_field session "service_tier" (opt_string_json service_tier)
  in
  set_metadata_field session "model_reasoning_effort"
    (opt_string_json model_reasoning_effort)

let with_inference_request_json ~service_tier ~model_reasoning_effort =
  let effort =
    match model_reasoning_effort with
    | J.Null -> None
    | J.Str s -> Some s
    | J.Obj _ -> (
        match field_string "variant" model_reasoning_effort with
        | Some v -> Some (String.lowercase_ascii v)
        | None -> field_string "value" model_reasoning_effort)
    | _ -> None
  in
  with_inference_request
    (session_of_params [ service_tier; model_reasoning_effort ])
    (opt_string_param service_tier) effort

let with_metrics_service_name session service_name =
  set_metadata_field session "service_name"
    (J.str (sanitize_metric_tag_value service_name))

let with_metrics_service_name_json ~service_name =
  with_metrics_service_name (session_of_params [ service_name ])
    (string_param "service_name" service_name)

let with_product_sku session product_sku =
  set_metadata_field session "product_sku"
    (opt_string_json (bounded_product_sku product_sku))

let with_product_sku_json ~product_sku =
  with_product_sku (session_of_params [ product_sku ])
    (opt_string_param product_sku)

let with_metrics session metrics =
  let session = set_field "metrics" metrics session in
  set_field "metrics_use_metadata_tags" (J.bool true) session

let with_metrics_json ~metrics =
  with_metrics (session_of_params [ metrics ]) metrics

let with_metrics_without_metadata_tags session metrics =
  let session = set_field "metrics" metrics session in
  set_field "metrics_use_metadata_tags" (J.bool false) session

let with_metrics_without_metadata_tags_json ~metrics =
  with_metrics_without_metadata_tags (session_of_params [ metrics ]) metrics

(* MetricsClient::new validation ladder: default tags first
   (BTreeMap order), then resource attributes (empty key is
   InvalidConfig carrying the io message), then exporter build.
   The exporter itself is presence/shape only. *)
let metrics_client_new config =
  let default_tags =
    tags_of_json (Option.value (field "default_tags" config) ~default:J.Null)
  in
  match validate_tags default_tags with
  | Error _ as e -> e
  | Ok () -> (
      let resource_attributes =
        tags_of_json
          (Option.value (field "resource_attributes" config) ~default:J.Null)
      in
      if List.exists (fun (k, _) -> k = "") resource_attributes then
        Error
          (Invalid_config "configured resource attribute key must not be empty")
      else
        match field "error" config with
        | Some (J.Str message) -> Error (Exporter_build message)
        | Some (J.Obj _ as e) ->
            Error
              (Invalid_config
                 (Option.value (field_string "message" e) ~default:""))
        | _ -> Ok config)

let with_metrics_config session config =
  match metrics_client_new config with
  | Error e -> err_json (metrics_error_json e)
  | Ok metrics -> ok_value (with_metrics session metrics)

let with_metrics_config_json ~config =
  with_metrics_config (session_of_params [ config ]) config

let with_provider_metrics session provider =
  match field "metrics" provider with
  | Some metrics when is_present metrics -> with_metrics session metrics
  | _ -> session

let with_provider_metrics_json ~provider =
  with_provider_metrics (session_of_params [ provider ]) provider

let with_user_id session user_id =
  set_metadata_field session "user_id" (opt_string_json user_id)

let with_user_id_json ~user_id =
  with_user_id (session_of_params [ user_id ]) (opt_string_param user_id)

(* log_tool_result_with_tags: run f, split (output, success) from
   the result (log_output on Ok, error Display + false on Err),
   emit the exec_command paired counters only for the default
   namespace exec_command tool, then tool_result_with_tags, and
   return the original result.  Duration, the f outcome and the
   log_output outcome are injected; counters are computed plans
   in emission order. *)
let is_default_namespace namespace =
  match namespace with
  | None | Some "" | Some "functions" -> true
  | Some _ -> false

let tool_name_parts tool_name =
  match tool_name with
  | J.Str name -> (name, None)
  | J.Obj _ ->
      ( Option.value (field_string "name" tool_name) ~default:"",
        field_string "namespace" tool_name )
  | _ -> ("", None)

let flat_tool_name name namespace =
  match namespace with
  | Some ns when not (is_default_namespace namespace) -> ns ^ name
  | _ -> name

let log_tool_result_with_tags_json ~tool_name ~call_id ~arguments ~extra_tags
    ~extra_trace_fields ~f ~log_output =
  let params =
    [ tool_name; call_id; arguments; extra_tags; extra_trace_fields; f;
      log_output ]
  in
  let session = session_of_params params in
  let product_sku = metadata_string session "product_sku" in
  let name, namespace = tool_name_parts tool_name in
  let duration_ms =
    let raw =
      match injected "duration_ms" params with
      | Some j -> int64_of_json 0L j
      | None -> 0L
    in
    if raw < 0L then 0L else raw
  in
  let result =
    match injected "result" params with
    | Some r -> r
    | None -> ok_value J.Null
  in
  let output, success =
    match result_tag result with
    | `Ok ->
        let output =
          match log_output with
          | J.Obj _ ->
              Option.value (field_string "output" log_output) ~default:""
          | J.Str s -> s
          | _ -> ""
        in
        let success =
          match log_output with
          | J.Obj _ -> bool_of_json true (Option.value (field "success" log_output) ~default:(J.bool true))
          | _ -> true
        in
        (output, success)
    | `Err ->
        let message =
          match field "error" result with
          | Some (J.Str s) -> s
          | Some (J.Obj _ as e) ->
              Option.value (field_string "message" e) ~default:""
          | _ -> Option.value (field_string "message" result) ~default:""
        in
        (message, false)
  in
  let extra = tags_of_json extra_tags in
  let exec_counters =
    if is_default_namespace namespace && name = "exec_command" then
      let tags =
        extra
        @ [ ("success", if success then "true" else "false") ]
        @ (match product_sku with
          | Some sku -> [ ("product_sku", sku) ]
          | None -> [])
      in
      [ J.obj
          [ ("name", J.str exec_command_duration_total_metric);
            ("inc", J.int64 duration_ms);
            ("tags", tags_json tags) ];
        J.obj
          [ ("name", J.str exec_command_count_metric);
            ("inc", J.int 1);
            ("tags", tags_json tags) ] ]
    else []
  in
  let tool_tags =
    [ ("tool", flat_tool_name name namespace);
      ("success", if success then "true" else "false") ]
    @ extra
    @ (match product_sku with
      | Some sku -> [ ("product_sku", sku) ]
      | None -> [])
  in
  let tool_result =
    J.obj
      [ ("tool_name", J.str (flat_tool_name name namespace));
        ("call_id", J.str (string_param "call_id" call_id));
        ("arguments", J.str (string_param "arguments" arguments));
        ("duration_ms", J.int64 duration_ms);
        ("success", J.bool success);
        ("output", J.str output);
        ("extra_tags", tags_json extra);
        ("extra_trace_fields", tags_json (tags_of_json extra_trace_fields));
        ( "counters",
          J.arr
            [ J.obj
                [ ("name", J.str tool_call_count_metric);
                  ("inc", J.int 1);
                  ("tags", tags_json tool_tags) ];
              J.obj
                [ ("name", J.str tool_call_duration_metric);
                  ("duration_ms", J.int64 duration_ms);
                  ("tags", tags_json tool_tags) ] ] ) ]
  in
  J.obj
    [ ("result", result);
      ("output", J.str output);
      ("success", J.bool success);
      ("duration_ms", J.int64 duration_ms);
      ("exec_counters", J.arr exec_counters);
      ("tool_result", tool_result) ]

(* ---------- global metrics (lib.rs, metrics/mod.rs, buffered.rs) ---------- *)

(* Process-global installation: the active inner plus its Statsig
   settings and network-policy managed flag. *)
type global_metrics = {
  inner : J.t;
  statsig_settings : J.t option;
  network_policy_managed : bool;
}

let global_metrics_state : global_metrics option ref = ref None

type pending_operation = {
  count_name : string option;
  duration_name : string;
  duration_ms : int64;
  tags : (string * string) list;
}

type buffered_state =
  | Startup of pending_operation list
  | Ready of J.t
  | Disabled

let buffered_global : buffered_state ref = ref (Startup [])

let pending_operation_json op =
  J.obj
    [ ("count_name", opt_string_json op.count_name);
      ("duration_name", J.str op.duration_name);
      ("duration_ms", J.int64 op.duration_ms);
      ("tags", tags_json op.tags) ]

let buffered_state_json = function
  | Startup pending ->
      J.obj
        [ ("variant", J.str "Startup");
          ("pending", J.arr (List.map pending_operation_json pending)) ]
  | Ready destination ->
      J.obj [ ("variant", J.str "Ready"); ("destination", destination) ]
  | Disabled -> variant "Disabled"

let buffered_state_of_json j =
  match field_string "variant" j with
  | Some "Disabled" -> Disabled
  | Some "Ready" ->
      Ready (Option.value (field "destination" j) ~default:J.Null)
  | _ ->
      let pending =
        List.map
          (fun op ->
            { count_name = field_string "count_name" op;
              duration_name =
                Option.value (field_string "duration_name" op) ~default:"";
              duration_ms =
                int64_of_json 0L
                  (Option.value (field "duration_ms" op) ~default:J.Null);
              tags =
                tags_of_json
                  (Option.value (field "tags" op) ~default:J.Null) })
          (list_of_json (Option.value (field "pending" j) ~default:J.Null))
      in
      Startup pending

(* install_global: bind the client to the shared active cell and
   enable buffered metrics (draining pending operations into the
   new destination, failures ignored), returning the bound
   client. *)
let install_global metrics =
  let drained =
    match !buffered_global with
    | Startup pending -> pending
    | Ready _ | Disabled -> []
  in
  buffered_global := Ready metrics;
  global_metrics_state :=
    Some
      { inner = metrics;
        statsig_settings =
          (match field "statsig_settings" metrics with
          | Some s when is_present s -> Some s
          | _ -> None);
        network_policy_managed =
          bool_of_json false
            (Option.value (field "network_policy_managed" metrics)
               ~default:(J.bool false)) };
  (metrics, drained)

let install_global_metrics_json ~metrics =
  let bound, drained = install_global metrics in
  J.obj
    [ ("metrics", bound);
      ("active", J.bool true);
      ("drained", J.arr (List.map pending_operation_json drained));
      ("buffered", buffered_state_json !buffered_global) ]

let global_metrics () =
  match !global_metrics_state with
  | Some g -> Some g.inner
  | None -> None

(* start_global_timer: no global client is ExporterDisabled;
   otherwise Timer::new(name, tags, client) always succeeds. *)
let start_global_timer name tags =
  match global_metrics () with
  | None -> Error Exporter_disabled
  | Some _ -> Ok (name, tags)

let start_global_timer_json ~name ~tags =
  (* A supplied global overrides the process global for this call. *)
  let supplied = injected "global" [ name; tags ] in
  let has_global =
    match supplied with
    | Some g -> is_present g
    | None -> Option.is_some (global_metrics ())
  in
  if not has_global then err_json (metrics_error_json Exporter_disabled)
  else
    ok_value
      (J.obj
         [ ("name", J.str (string_param "name" name));
           ("tags", tags_json (tags_of_json tags)) ])

(* global_statsig_settings: absent global, absent inner, or a
   managed network policy all yield None. *)
let global_statsig_metrics_settings () =
  match !global_metrics_state with
  | None -> None
  | Some g ->
      if g.network_policy_managed then None else g.statsig_settings

let global_statsig_metrics_settings_json () =
  match global_statsig_metrics_settings () with
  | Some settings -> settings
  | None -> J.Null

let global_statsig_metrics_settings_with ~state =
  let managed =
    bool_of_json false
      (Option.value (field "network_policy_managed" state) ~default:(J.bool false))
  in
  if managed then J.Null
  else
    match field "statsig_settings" state with
    | Some s when is_present s -> s
    | _ -> J.Null

(* BufferedMetrics::record admission: tag count / metadata bytes
   first, then both instrument names (validate_metric_name plus
   the SDK no-op guard: >255 bytes or non-alphabetic first byte),
   then every tag key/value, then the state arm.  Startup retains
   at most 256 pairs (overflow drops the pair, still Ok), Ready
   records counter-then-duration, Disabled drops silently. *)
let buffered_record state count_name duration_name duration_ms tags =
  let metadata_bytes =
    List.fold_left
      (fun acc (k, v) -> acc + String.length k + String.length v)
      (Option.value (Option.map String.length count_name) ~default:0
      + String.length duration_name)
      tags
  in
  if List.length tags > max_buffered_tags || metadata_bytes > max_metadata_bytes
  then (state, Error Operation_metadata_too_large)
  else
    let names =
      (match count_name with Some n -> [ n ] | None -> []) @ [ duration_name ]
    in
    let rec check_names = function
      | [] -> Ok ()
      | name :: rest -> (
          match validate_metric_name name with
          | Error _ as e -> e
          | Ok () ->
              if
                String.length name > 255
                || not
                     (name <> ""
                     && ((name.[0] >= 'A' && name.[0] <= 'Z')
                        || (name.[0] >= 'a' && name.[0] <= 'z')))
              then Error (Invalid_metric_name name)
              else check_names rest)
    in
    match check_names names with
    | Error _ as e -> (state, e)
    | Ok () -> (
        let rec check_tags = function
          | [] -> Ok ()
          | (k, v) :: rest -> (
              match validate_tag_key k with
              | Error _ as e -> e
              | Ok () -> (
                  match validate_tag_value v with
                  | Error _ as e -> e
                  | Ok () -> check_tags rest))
        in
        match check_tags tags with
        | Error _ as e -> (state, e)
        | Ok () -> (
            match state with
            | Startup pending ->
                if List.length pending < max_pending_operations then
                  ( Startup
                      (pending
                      @ [ { count_name; duration_name; duration_ms; tags } ]),
                    Ok `Buffered )
                else (state, Ok `Dropped_overflow)
            | Ready _ -> (state, Ok `Recorded)
            | Disabled -> (state, Ok `Dropped_disabled)))

let duration_ms_of_json j =
  match j with
  | J.Num _ -> int64_of_json 0L j
  | J.Obj _ ->
      (match field "duration_ms" j with
      | Some d -> int64_of_json 0L d
      | None -> (
          match field "secs" j with
          | Some s -> Int64.mul (int64_of_json 0L s) 1000L
          | None -> 0L))
  | _ -> 0L

let record_global_json count_name duration_name duration tags =
  let supplied_state = injected "buffered_state" [ duration; tags ] in
  let state =
    match supplied_state with
    | Some s -> buffered_state_of_json s
    | None -> !buffered_global
  in
  let next, result =
    buffered_record state count_name (string_param "duration_name" duration_name)
      (duration_ms_of_json duration) (tags_of_json tags)
  in
  if Option.is_none supplied_state then buffered_global := next;
  match result with
  | Error e -> err_json (metrics_error_json e)
  | Ok disposition ->
      J.obj
        [ ("ok", J.bool true);
          ( "disposition",
            J.str
              (match disposition with
              | `Buffered -> "buffered"
              | `Dropped_overflow -> "dropped_overflow"
              | `Recorded -> "recorded"
              | `Dropped_disabled -> "dropped_disabled") );
          ("buffered", buffered_state_json next) ]

let record_global_operation_json ~count_name ~duration_name ~duration ~tags =
  record_global_json
    (Some (string_param "count_name" count_name))
    duration_name duration tags

let record_global_duration_json ~duration_name ~duration ~tags =
  record_global_json None duration_name duration tags

(* ---------- catalog lookups (metrics/catalog_lookups.rs) ---------- *)

let catalog_purposes =
  [ "foreground"; "thread_start"; "cold_resume"; "warmup"; "maintenance" ]

let catalog_results = [ "hit"; "miss"; "bypass"; "error"; "fallback" ]

let catalog_sources =
  [ "core_memory"; "startup_memory"; "shared_cache"; "disk"; "other_cache";
    "endpoint"; "fallback"; "none" ]

let catalog_purpose_local : string ref = ref "foreground"
let catalog_endpoint_local : string option ref = ref None

(* scope_with_endpoint: EXPECTED_ENDPOINT.scope(endpoint,
   purpose.scope(future)); both task-locals restore afterwards. *)
let scope_with_endpoint purpose endpoint future =
  let previous_purpose = !catalog_purpose_local in
  let previous_endpoint = !catalog_endpoint_local in
  catalog_purpose_local := purpose;
  catalog_endpoint_local := Some endpoint;
  let result = future () in
  catalog_purpose_local := previous_purpose;
  catalog_endpoint_local := previous_endpoint;
  result

let scope_with_endpoint_json ~endpoint ~future =
  let purpose =
    match injected "purpose" [ endpoint; future ] with
    | Some p -> enum_snake p
    | None -> !catalog_purpose_local
  in
  let endpoint_value = string_param "endpoint" endpoint in
  let value =
    scope_with_endpoint purpose endpoint_value (fun () ->
        match future with
        | J.Obj _ -> (
            match field "value" future with
            | Some v -> v
            | None -> future)
        | other -> other)
  in
  J.obj
    [ ("value", value);
      ("purpose", J.str purpose);
      ("expected_endpoint", J.str endpoint_value);
      ("dispatch_target", J.str "configured") ]

(* record_model_catalog_lookup: only when a global installation
   exists and its inner carries catalog lookups; the pending slot
   is [purpose][outcome][source]. *)
let catalog_pending : (string * string * string, int) Hashtbl.t =
  Hashtbl.create 64

let record_model_catalog_lookup purpose outcome source =
  match !global_metrics_state with
  | None -> `No_global
  | Some g -> (
      match field "catalog_lookups" g.inner with
      | Some lookups when is_present lookups ->
          let key = (purpose, outcome, source) in
          let count =
            Option.value (Hashtbl.find_opt catalog_pending key) ~default:0
          in
          Hashtbl.replace catalog_pending key (count + 1);
          `Recorded (count + 1)
      | _ -> `No_lookups)

let record_model_catalog_lookup_json ~purpose ~outcome ~source =
  let purpose = enum_snake purpose in
  let outcome = enum_snake outcome in
  let source = enum_snake source in
  let supplied_active = injected "active" [ purpose |> J.str; outcome |> J.str ] in
  let disposition =
    match supplied_active with
    | Some active ->
        if is_present active then
          match field "catalog_lookups" active with
          | Some lookups when is_present lookups -> `Recorded 1
          | _ -> `No_lookups
        else `No_global
    | None -> record_model_catalog_lookup purpose outcome source
  in
  J.obj
    [ ("metric", J.str catalog_lookup_metric);
      ("purpose", J.str purpose);
      ("outcome", J.str outcome);
      ("source", J.str source);
      ( "disposition",
        J.str
          (match disposition with
          | `Recorded _ -> "recorded"
          | `No_global -> "no_global"
          | `No_lookups -> "no_lookups") ) ]

(* ---------- metrics/config.rs builders ---------- *)

let with_http_client_factory config factory =
  set_field "http_client_factory" factory config

let with_http_client_factory_json ~factory =
  let config =
    match state_of [ factory ] with
    | Some (J.Obj _ as c) -> c
    | _ -> J.obj []
  in
  with_http_client_factory config factory

(* with_resource_attributes: suppressed only for
   Otlp(Statsig | None); explicit OTLP and in-memory keep them. *)
let exporter_kind config =
  match field "exporter" config with
  | Some (J.Str s) -> s
  | Some (J.Obj _ as e) -> (
      match field_string "variant" e with
      | Some "Otlp" -> (
          match field "value" e with
          | Some inner -> enum_snake inner
          | None -> "otlp")
      | Some "InMemory" -> "in_memory"
      | Some v -> enum_snake (J.str v)
      | None -> "")
  | _ -> ""

let with_resource_attributes config attributes =
  let kind = exporter_kind config in
  if kind = "statsig" || kind = "none" then config
  else set_field "resource_attributes" attributes config

let with_resource_attributes_json ~attributes =
  let config =
    match state_of [ attributes ] with
    | Some (J.Obj _ as c) -> c
    | _ -> J.obj []
  in
  with_resource_attributes config attributes

let with_export_interval config interval =
  set_field "export_interval" interval config

let with_export_interval_json ~interval =
  let config =
    match state_of [ interval ] with
    | Some (J.Obj _ as c) -> c
    | _ -> J.obj []
  in
  with_export_interval config interval

let with_runtime_reader config = set_field "runtime_reader" (J.bool true) config

let with_runtime_reader_json () = with_runtime_reader (J.obj [])

let with_runtime_reader_with ~state =
  let config =
    match state_of [ state ] with
    | Some (J.Obj _ as c) -> c
    | _ -> J.obj []
  in
  with_runtime_reader config

(* ---------- metrics/process.rs ---------- *)

let process_start_recorded : bool ref = ref false

(* record_process_start_once: compare-exchange false->true first;
   already recorded is Ok(false) without touching the counter;
   counter failure propagates after the flag is set. *)
let record_process_start_once ~already_recorded ~counter_error originator =
  if already_recorded then Ok false
  else
    match counter_error with
    | Some e -> Error e
    | None ->
        let _tags = [ (originator_tag, bounded_originator_tag_value originator) ] in
        Ok true

let record_process_start_once_json ~metrics ~originator =
  let supplied = injected "already_recorded" [ metrics; originator ] in
  let already =
    match supplied with
    | Some (J.Bool b) -> b
    | _ -> !process_start_recorded
  in
  let counter_error =
    match injected "counter_error" [ metrics ] with
    | Some (J.Str message) -> Some (Invalid_config message)
    | Some (J.Obj _ as e) ->
        Some
          (Invalid_config
             (Option.value (field_string "message" e) ~default:""))
    | _ -> None
  in
  if not already && Option.is_none supplied then
    process_start_recorded := true;
  match
    record_process_start_once ~already_recorded:already ~counter_error
      (string_param "originator" originator)
  with
  | Error e -> err_json (metrics_error_json e)
  | Ok recorded ->
      J.obj
        [ ("ok", J.bool true);
          ("value", J.bool recorded);
          ("metric", J.str process_start_metric);
          ( "tags",
            tags_json
              [ ( originator_tag,
                  bounded_originator_tag_value
                    (string_param "originator" originator) ) ] ) ]

(* ---------- metrics/runtime_metrics.rs ---------- *)

type runtime_metrics_summary = {
  tool_calls_count : int64;
  tool_calls_duration_ms : int64;
  api_calls_count : int64;
  api_calls_duration_ms : int64;
  streaming_events_count : int64;
  streaming_events_duration_ms : int64;
  websocket_calls_count : int64;
  websocket_calls_duration_ms : int64;
  websocket_events_count : int64;
  websocket_events_duration_ms : int64;
  responses_api_overhead_ms : int64;
  responses_api_inference_time_ms : int64;
  responses_api_engine_iapi_ttft_ms : int64;
  responses_api_engine_service_ttft_ms : int64;
  responses_api_engine_iapi_tbt_ms : float;
  responses_api_engine_service_tbt_ms : float;
  turn_ttft_ms : int64;
  turn_ttfm_ms : int64;
}

let default_runtime_metrics_summary =
  { tool_calls_count = 0L;
    tool_calls_duration_ms = 0L;
    api_calls_count = 0L;
    api_calls_duration_ms = 0L;
    streaming_events_count = 0L;
    streaming_events_duration_ms = 0L;
    websocket_calls_count = 0L;
    websocket_calls_duration_ms = 0L;
    websocket_events_count = 0L;
    websocket_events_duration_ms = 0L;
    responses_api_overhead_ms = 0L;
    responses_api_inference_time_ms = 0L;
    responses_api_engine_iapi_ttft_ms = 0L;
    responses_api_engine_service_ttft_ms = 0L;
    responses_api_engine_iapi_tbt_ms = 0.0;
    responses_api_engine_service_tbt_ms = 0.0;
    turn_ttft_ms = 0L;
    turn_ttfm_ms = 0L }

(* responses_api_summary: only the six responses-api fields carry
   over; everything else is Default. *)
let responses_api_summary s =
  { default_runtime_metrics_summary with
    responses_api_overhead_ms = s.responses_api_overhead_ms;
    responses_api_inference_time_ms = s.responses_api_inference_time_ms;
    responses_api_engine_iapi_ttft_ms = s.responses_api_engine_iapi_ttft_ms;
    responses_api_engine_service_ttft_ms =
      s.responses_api_engine_service_ttft_ms;
    responses_api_engine_iapi_tbt_ms = s.responses_api_engine_iapi_tbt_ms;
    responses_api_engine_service_tbt_ms =
      s.responses_api_engine_service_tbt_ms }

let totals_json count duration_ms =
  J.obj [ ("count", J.int64 count); ("duration_ms", J.int64 duration_ms) ]

let runtime_metrics_summary_json s =
  J.obj
    [ ("tool_calls", totals_json s.tool_calls_count s.tool_calls_duration_ms);
      ("api_calls", totals_json s.api_calls_count s.api_calls_duration_ms);
      ( "streaming_events",
        totals_json s.streaming_events_count s.streaming_events_duration_ms );
      ( "websocket_calls",
        totals_json s.websocket_calls_count s.websocket_calls_duration_ms );
      ( "websocket_events",
        totals_json s.websocket_events_count s.websocket_events_duration_ms );
      ("responses_api_overhead_ms", J.int64 s.responses_api_overhead_ms);
      ( "responses_api_inference_time_ms",
        J.int64 s.responses_api_inference_time_ms );
      ( "responses_api_engine_iapi_ttft_ms",
        J.int64 s.responses_api_engine_iapi_ttft_ms );
      ( "responses_api_engine_service_ttft_ms",
        J.int64 s.responses_api_engine_service_ttft_ms );
      ("responses_api_engine_iapi_tbt_ms", J.float s.responses_api_engine_iapi_tbt_ms);
      ( "responses_api_engine_service_tbt_ms",
        J.float s.responses_api_engine_service_tbt_ms );
      ("turn_ttft_ms", J.int64 s.turn_ttft_ms);
      ("turn_ttfm_ms", J.int64 s.turn_ttfm_ms) ]

let runtime_metrics_summary_of_json j =
  let i64 name =
    int64_of_json 0L (Option.value (field name j) ~default:J.Null)
  in
  let totals name =
    match field name j with
    | Some t ->
        ( int64_of_json 0L (Option.value (field "count" t) ~default:J.Null),
          int64_of_json 0L
            (Option.value (field "duration_ms" t) ~default:J.Null) )
    | None -> (0L, 0L)
  in
  let tool_calls_count, tool_calls_duration_ms = totals "tool_calls" in
  let api_calls_count, api_calls_duration_ms = totals "api_calls" in
  let streaming_events_count, streaming_events_duration_ms =
    totals "streaming_events"
  in
  let websocket_calls_count, websocket_calls_duration_ms =
    totals "websocket_calls"
  in
  let websocket_events_count, websocket_events_duration_ms =
    totals "websocket_events"
  in
  { tool_calls_count;
    tool_calls_duration_ms;
    api_calls_count;
    api_calls_duration_ms;
    streaming_events_count;
    streaming_events_duration_ms;
    websocket_calls_count;
    websocket_calls_duration_ms;
    websocket_events_count;
    websocket_events_duration_ms;
    responses_api_overhead_ms = i64 "responses_api_overhead_ms";
    responses_api_inference_time_ms = i64 "responses_api_inference_time_ms";
    responses_api_engine_iapi_ttft_ms = i64 "responses_api_engine_iapi_ttft_ms";
    responses_api_engine_service_ttft_ms =
      i64 "responses_api_engine_service_ttft_ms";
    responses_api_engine_iapi_tbt_ms =
      float_of_json 0.0
        (Option.value (field "responses_api_engine_iapi_tbt_ms" j)
           ~default:J.Null);
    responses_api_engine_service_tbt_ms =
      float_of_json 0.0
        (Option.value (field "responses_api_engine_service_tbt_ms" j)
           ~default:J.Null);
    turn_ttft_ms = i64 "turn_ttft_ms";
    turn_ttfm_ms = i64 "turn_ttfm_ms" }

let responses_api_summary_json () =
  runtime_metrics_summary_json
    (responses_api_summary default_runtime_metrics_summary)

let responses_api_summary_with ~state =
  runtime_metrics_summary_json
    (responses_api_summary (runtime_metrics_summary_of_json state))

(* ---------- otlp.rs ---------- *)

let config_error_json message =
  variant_with "InvalidData" [ ("message", J.str message) ]

(* Uri host extraction: scheme://[user@]host[:port][/...]; a
   missing host is the verbatim config error, an unparseable
   endpoint propagates the parse failure. *)
let uri_host endpoint =
  let find_scheme_end s =
    let n = String.length s in
    let rec go i =
      if i + 2 < n && s.[i] = ':' && s.[i + 1] = '/' && s.[i + 2] = '/' then
        Some i
      else if i < n then go (i + 1)
      else None
    in
    go 0
  in
  match find_scheme_end endpoint with
  | None -> None
  | Some i ->
      let rest = String.sub endpoint (i + 3) (String.length endpoint - i - 3) in
      let authority =
        let stop =
          List.fold_left
            (fun acc c ->
              match String.index_opt rest c with
              | Some idx -> min acc idx
              | None -> acc)
            (String.length rest) [ '/'; '?'; '#' ]
        in
        String.sub rest 0 stop
      in
      let authority =
        match String.rindex_opt authority '@' with
        | Some at ->
            String.sub authority (at + 1) (String.length authority - at - 1)
        | None -> authority
      in
      let host =
        if authority <> "" && authority.[0] = '[' then
          match String.index_opt authority ']' with
          | Some close -> String.sub authority 1 (close - 1)
          | None -> authority
        else
          match String.index_opt authority ':' with
          | Some colon -> String.sub authority 0 colon
          | None -> authority
      in
      if host = "" then None else Some host

(* build_grpc_tls_config: domain_name(host) first, then CA
   certificate read, then the mTLS identity pair ladder (both,
   exactly-one verbatim error, neither).  Reads are injected:
   a path object may carry ["error"] / ["pem_present"]. *)
let tls_path_value j =
  match j with
  | J.Null -> None
  | J.Str path -> Some (path, None)
  | J.Obj _ ->
      Some
        ( Option.value (field_string "path" j) ~default:"",
          field_string "error" j )
  | _ -> None

let build_grpc_tls_config_json ~endpoint ~tls_config ~tls =
  let endpoint_value = string_param "endpoint" endpoint in
  match injected "parse_error" [ endpoint ] with
  | Some (J.Str message) -> err_json (error_variant_message "UriParse" message)
  | _ -> (
      match uri_host endpoint_value with
      | None ->
          err_json
            (config_error_json
               (Printf.sprintf "OTLP gRPC endpoint %s does not include a host"
                  endpoint_value))
      | Some host ->
          let ca = tls_path_value (Option.value (field "ca_certificate" tls) ~default:J.Null) in
          let cert =
            tls_path_value
              (Option.value (field "client_certificate" tls) ~default:J.Null)
          in
          let key =
            tls_path_value
              (Option.value (field "client_private_key" tls) ~default:J.Null)
          in
          let read_error (path, error) =
            Option.map
              (fun e -> Printf.sprintf "failed to read %s: %s" path e)
              error
          in
          match Option.bind ca read_error with
          | Some message -> err_json (error_variant_message "Io" message)
          | None -> (
              match (cert, key) with
              | Some cert_path, Some key_path -> (
                  match
                    ( read_error cert_path,
                      read_error key_path )
                  with
                  | Some message, _ | _, Some message ->
                      err_json (error_variant_message "Io" message)
                  | None, None ->
                      ok_value
                        (J.obj
                           [ ("domain_name", J.str host);
                             ("base", tls_config);
                             ( "ca_certificate",
                               match ca with
                               | Some (path, _) -> J.str path
                               | None -> J.Null );
                             ( "identity",
                               J.obj
                                 [ ("cert_path", J.str (fst cert_path));
                                   ("key_path", J.str (fst key_path)) ] ) ]))
              | Some _, None | None, Some _ ->
                  err_json
                    (config_error_json
                       "client_certificate and client_private_key must both \
                        be provided for mTLS")
              | None, None ->
                  ok_value
                    (J.obj
                       [ ("domain_name", J.str host);
                         ("base", tls_config);
                         ( "ca_certificate",
                           match ca with
                           | Some (path, _) -> J.str path
                           | None -> J.Null );
                         ("identity", J.Null) ])))

(* current_tokio_runtime_is_multi_thread: no runtime is false;
   only the MultiThread flavor is true.  occx has no Tokio
   runtime, so the adapter is false. *)
let current_tokio_runtime_is_multi_thread_of flavor =
  flavor = Some "multi_thread"

let current_tokio_runtime_is_multi_thread_json () = J.bool false

let current_tokio_runtime_is_multi_thread_with ~state =
  J.bool
    (current_tokio_runtime_is_multi_thread_of (field_string "runtime_flavor" state))

(* ---------- provider.rs ---------- *)

let is_trace_safe_target target = starts_with otel_trace_safe_target target

let is_log_export_target target =
  starts_with otel_target_prefix target && not (is_trace_safe_target target)

let log_export_filter target = is_log_export_target target

let codex_export_filter target = log_export_filter target

(* trace_export_filter: spans exclude h2/tokio/runtime roots
   (first :: segment), events must be trace-safe. *)
let trace_export_filter ~is_span target =
  if is_span then
    let first =
      match String.index_opt target ':' with
      | Some i when i + 1 < String.length target && target.[i + 1] = ':' ->
          String.sub target 0 i
      | _ -> target
    in
    not (List.mem first [ "h2"; "tokio"; "runtime" ])
  else is_trace_safe_target target

let meta_target meta =
  match meta with
  | J.Str s -> s
  | J.Obj _ -> Option.value (field_string "target" meta) ~default:""
  | _ -> ""

let log_export_filter_json ~meta = J.bool (log_export_filter (meta_target meta))

let codex_export_filter_json ~meta =
  J.bool (codex_export_filter (meta_target meta))

let provider_of_params params =
  match state_of params with
  | Some (J.Obj _ as p) -> p
  | _ -> J.obj []

let logger_export_layer provider =
  match field "logger" provider with
  | Some logger when is_present logger ->
      Some
        (J.obj
           [ ("kind", J.str "OpenTelemetryTracingBridge");
             ("logger", logger) ])
  | _ -> None

let logger_export_layer_json () =
  match logger_export_layer (J.obj []) with
  | Some layer -> layer
  | None -> J.Null

let logger_export_layer_with ~state =
  match logger_export_layer (provider_of_params [ state ]) with
  | Some layer -> layer
  | None -> J.Null

let logger_layer provider =
  Option.map
    (fun layer -> set_field "filter" (J.str "log_export_filter") layer)
    (logger_export_layer provider)

let logger_layer_json () =
  match logger_layer (J.obj []) with Some layer -> layer | None -> J.Null

let logger_layer_with ~state =
  match logger_layer (provider_of_params [ state ]) with
  | Some layer -> layer
  | None -> J.Null

let tracing_layer provider =
  match field "tracer" provider with
  | Some tracer when is_present tracer ->
      Some
        (J.obj
           [ ("kind", J.str "tracing_opentelemetry");
             ("tracer", tracer);
             ("filter", J.str "trace_export_filter") ])
  | _ -> None

let tracing_layer_json () =
  match tracing_layer (J.obj []) with Some layer -> layer | None -> J.Null

let tracing_layer_with ~state =
  match tracing_layer (provider_of_params [ state ]) with
  | Some layer -> layer
  | None -> J.Null

let reloadable_tracing_layer_json ~service_name =
  J.obj
    [ ("kind", J.str "tracing_opentelemetry");
      ( "tracer",
        J.obj
          [ ("kind", J.str "GlobalTracer");
            ("service_name", J.str (string_param "service_name" service_name)) ]
      );
      ("filter", J.str "trace_export_filter") ]

(* resolve_exporter: Statsig resolves to the built-in OTLP/HTTP
   JSON endpoint (header presence only) except in debug builds,
   where it resolves to None; anything else is itself. *)
let resolve_exporter_kind ~debug_assertions kind =
  if kind = "statsig" then
    if debug_assertions then "none" else "otlp_http"
  else kind

(* try_new_with_exporters scope ladder for HttpTraces
   (TRACES only) and HttpMetrics (METRICS only): an out-of-scope
   configured exporter is the verbatim error; no enabled signal
   clears tracestate, installs the noop tracer and returns None;
   otherwise span/resource/tracestate validation runs before any
   global mutation, headers-helper applicability is per-signal
   OtlpHttp, and the metrics config is built from settings. *)
let try_new_with_exporters ~traces ~metrics settings =
  let debug_assertions =
    bool_of_json false
      (Option.value (field "debug_assertions" settings) ~default:(J.bool false))
  in
  let exporter_of name =
    exporter_kind (J.obj [ ("exporter", Option.value (field name settings) ~default:J.Null) ])
  in
  let log_exporter = exporter_of "exporter" in
  let trace_exporter = exporter_of "trace_exporter" in
  let metrics_exporter = exporter_of "metrics_exporter" in
  let log_configured = log_exporter <> "none" && log_exporter <> "" in
  let trace_configured = trace_exporter <> "none" && trace_exporter <> "" in
  let metrics_configured = metrics_exporter <> "none" && metrics_exporter <> "" in
  if trace_configured && not traces || metrics_configured && not metrics
     || log_configured
  then
    err_json
      (error_variant_message "BoxDynError"
         "configured exporter is not supported by this provider")
  else
    let trace_enabled = traces && trace_configured in
    let metrics_enabled =
      metrics
      && resolve_exporter_kind ~debug_assertions metrics_exporter <> "none"
      && metrics_exporter <> ""
    in
    if not trace_enabled && not metrics_enabled then
      ok_value J.Null
      |> set_field "cleared_tracestate" (J.bool true)
      |> set_field "global_tracer_provider" (J.str "noop")
      |> set_field "debug_log" (J.str "No OTEL exporter enabled in settings.")
    else
      let span_attributes =
        tags_of_json
          (Option.value (field "span_attributes" settings) ~default:J.Null)
      in
      let resource_attributes =
        tags_of_json
          (Option.value (field "resource_attributes" settings) ~default:J.Null)
      in
      if trace_enabled && List.exists (fun (k, _) -> k = "") span_attributes
      then
        err_json
          (variant_with "InvalidInput"
             [ ( "message",
                 J.str "configured span attribute key must not be empty" ) ])
      else if List.exists (fun (k, _) -> k = "") resource_attributes then
        err_json
          (variant_with "InvalidInput"
             [ ( "message",
                 J.str "configured resource attribute key must not be empty" )
             ])
      else
        let helper = field "headers_helper" settings in
        let helper_for signal exporter =
          match helper with
          | Some (J.Obj _ as h) ->
              bool_of_json false
                (Option.value (field ("apply_to_" ^ signal) h)
                   ~default:(J.bool false))
              && exporter = "otlp_http"
          | _ -> false
        in
        let helper_for_traces = helper_for "traces" trace_exporter in
        let helper_for_metrics = helper_for "metrics" metrics_exporter in
        let metrics_config =
          if metrics_enabled then
            let config =
              J.obj
                [ ("environment", Option.value (field "environment" settings) ~default:J.Null);
                  ("service_name", Option.value (field "service_name" settings) ~default:J.Null);
                  ( "service_version",
                    Option.value (field "service_version" settings) ~default:J.Null );
                  ("exporter", J.str metrics_exporter);
                  ( "resolved_exporter",
                    J.str
                      (resolve_exporter_kind ~debug_assertions metrics_exporter) );
                  ( "statsig_endpoint",
                    if metrics_exporter = "statsig" then
                      J.str statsig_otlp_http_endpoint
                    else J.Null );
                  ( "statsig_api_key_header_present",
                    J.bool (metrics_exporter = "statsig") );
                  ("headers_helper", J.bool helper_for_metrics);
                  ( "runtime_reader",
                    J.bool
                      (bool_of_json false
                         (Option.value (field "runtime_metrics" settings)
                            ~default:(J.bool false))) ) ]
            in
            let config =
              with_resource_attributes config
                (Option.value (field "resource_attributes" settings)
                   ~default:J.Null)
            in
            config
          else J.Null
        in
        ok_value
          (J.obj
             [ ("logger", J.Null);
               ("tracer", if trace_enabled then J.str "configured" else J.Null);
               ("metrics", metrics_config);
               ("trace_enabled", J.bool trace_enabled);
               ("metrics_enabled", J.bool metrics_enabled);
               ("headers_helper_for_traces", J.bool helper_for_traces);
               ("headers_helper_for_metrics", J.bool helper_for_metrics);
               ("installs_global_metrics", J.bool metrics_enabled);
               ("installs_global_tracer_provider", J.bool true) ])

let try_new_http_traces_json ~settings =
  try_new_with_exporters ~traces:true ~metrics:false settings

let try_new_http_metrics_json ~settings =
  try_new_with_exporters ~traces:false ~metrics:true settings

(* ---------- subagent.rs ---------- *)

let subagent_counter session name labels =
  match field "metrics" session with
  | Some metrics when is_present metrics ->
      let tags =
        List.filter_map
          (fun (k, v) -> Option.map (fun v -> (k, v)) v)
          labels
        @ [ ( "product_sku",
              Option.value (metadata_string session "product_sku")
                ~default:"unknown" );
            ( "originator",
              bounded_originator_tag_value
                (Option.value (metadata_string session "originator")
                   ~default:"") ) ]
      in
      J.obj
        [ ("name", J.str name); ("inc", J.int 1); ("tags", tags_json tags) ]
  | _ -> J.Null

let trace_event_json session name fields =
  J.obj
    [ ("target", J.str otel_trace_safe_target);
      ("level", J.str "INFO");
      ("event.name", J.str name);
      ("fields", J.obj fields);
      ( "conversation.id",
        opt_string_json (metadata_string session "conversation_id") );
      ("app.version", opt_string_json (metadata_string session "app_version"));
      ("auth_mode", opt_string_json (metadata_string session "auth_mode"));
      ("originator", opt_string_json (metadata_string session "originator"));
      ("terminal.type", opt_string_json (metadata_string session "terminal_type"));
      ("model", opt_string_json (metadata_string session "model"));
      ("slug", opt_string_json (metadata_string session "slug")) ]

let record_multi_agent_spawned_json ~root_thread_id ~parent_turn_id
    ~child_thread_id =
  let session =
    session_of_params [ root_thread_id; parent_turn_id; child_thread_id ]
  in
  J.obj
    [ ( "trace_event",
        trace_event_json session multi_agent_spawned_metric
          [ ("root_thread_id", J.str (string_param "root_thread_id" root_thread_id));
            ("child_thread_id", J.str (string_param "child_thread_id" child_thread_id));
            ("parent_turn_id", J.str (string_param "parent_turn_id" parent_turn_id));
            ( "product_sku",
              J.str
                (Option.value (metadata_string session "product_sku")
                   ~default:"unknown") ) ] );
      ("counter", subagent_counter session multi_agent_spawned_metric []) ]

let record_multi_agent_turn_lifecycle_json ~turn_id ~turn_kind ~status =
  let session = session_of_params [ turn_id; turn_kind; status ] in
  let status_name = enum_snake status in
  let error_kind, abort_reason =
    match status_name with
    | "failed" ->
        let error =
          match status with
          | J.Obj _ -> field "error" status
          | _ -> None
        in
        (Option.bind error (fun e ->
             let s = enum_snake e in
             if s = "" then None else Some s),
         None)
    | "interrupted" ->
        let error =
          match status with J.Obj _ -> field "error" status | _ -> None
        in
        let reason =
          match status with
          | J.Obj _ -> (
              match field "reason" status with
              | Some r ->
                  let s = enum_snake r in
                  if s = "" then None else Some s
              | None -> None)
          | _ -> None
        in
        ( Option.bind error (fun e ->
              let s = enum_snake e in
              if s = "" then None else Some s),
          reason )
    | _ -> (None, None)
  in
  let turn_kind_value = string_param "turn_kind" turn_kind in
  J.obj
    [ ( "trace_event",
        trace_event_json session multi_agent_turn_lifecycle_metric
          [ ( "child_thread_id",
              opt_string_json (metadata_string session "conversation_id") );
            ("turn_id", J.str (string_param "turn_id" turn_id));
            ("turn_kind", J.str turn_kind_value);
            ("status", J.str status_name);
            ("abort_reason", opt_string_json abort_reason);
            ("error_kind", opt_string_json error_kind);
            ( "product_sku",
              J.str
                (Option.value (metadata_string session "product_sku")
                   ~default:"unknown") ) ] );
      ( "counter",
        subagent_counter session multi_agent_turn_lifecycle_metric
          [ ("turn_kind", Some turn_kind_value);
            ("status", Some status_name);
            ("error_kind", error_kind);
            ("abort_reason", abort_reason) ] ) ]

let record_multi_agent_stop_accepted_json ~root_thread_id ~child_thread_id
    ~call_id ~action ~previous_status =
  let session =
    session_of_params
      [ root_thread_id; child_thread_id; call_id; action; previous_status ]
  in
  let caller_thread_id = metadata_string session "conversation_id" in
  let root = string_param "root_thread_id" root_thread_id in
  let caller =
    if Some root = caller_thread_id then "root" else "subagent"
  in
  let action_value = enum_snake action in
  let previous =
    match previous_status with
    | J.Null -> "unknown"
    | other ->
        let s = enum_snake other in
        if s = "" then "unknown" else s
  in
  J.obj
    [ ( "trace_event",
        trace_event_json session multi_agent_stop_accepted_metric
          [ ("root_thread_id", J.str root);
            ("child_thread_id", J.str (string_param "child_thread_id" child_thread_id));
            ("caller_thread_id", opt_string_json caller_thread_id);
            ("call_id", J.str (string_param "call_id" call_id));
            ("caller", J.str caller);
            ("action", J.str action_value);
            ("previous_status", J.str previous);
            ( "product_sku",
              J.str
                (Option.value (metadata_string session "product_sku")
                   ~default:"unknown") ) ] );
      ( "counter",
        subagent_counter session multi_agent_stop_accepted_metric
          [ ("caller", Some caller);
            ("action", Some action_value);
            ("previous_status", Some previous) ] ) ]

(* ---------- registry ---------- *)

let codex_provider_otel_session_metrics_root_registry =
  [ ("otel", "otel/src/auth_storage.rs", "fn", "with_phase");
    ("otel", "otel/src/auth_storage.rs", "fn", "record_secure_error"); ("otel", "otel/src/auth_storage.rs", "fn", "record_save_failure");
    ("otel", "otel/src/auth_storage.rs", "fn", "record_load_attempt"); ("otel", "otel/src/auth_storage.rs", "fn", "record_save_attempt");
    ("otel", "otel/src/auth_storage.rs", "fn", "record_delete_attempt"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "without_sse_delta_logs");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_tool_result_log_config"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_auth_env");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_app_server_client"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_model");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_inference_request"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics_service_name");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_product_sku"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics_without_metadata_tags"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics_config");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_provider_metrics"); ("otel", "otel/src/events/session_telemetry.rs", "fn", "log_tool_result_with_tags");
    ("otel", "otel/src/lib.rs", "fn", "install_global_metrics"); ("otel", "otel/src/lib.rs", "fn", "start_global_timer");
    ("otel", "otel/src/lib.rs", "fn", "global_statsig_metrics_settings"); ("otel", "otel/src/metrics/buffered.rs", "fn", "record_global_operation");
    ("otel", "otel/src/metrics/buffered.rs", "fn", "record_global_duration"); ("otel", "otel/src/metrics/catalog_lookups.rs", "fn", "scope_with_endpoint");
    ("otel", "otel/src/metrics/config.rs", "fn", "with_http_client_factory"); ("otel", "otel/src/metrics/config.rs", "fn", "with_resource_attributes");
    ("otel", "otel/src/metrics/config.rs", "fn", "with_export_interval"); ("otel", "otel/src/metrics/config.rs", "fn", "with_runtime_reader");
    ("otel", "otel/src/metrics/mod.rs", "fn", "record_model_catalog_lookup"); ("otel", "otel/src/metrics/process.rs", "fn", "record_process_start_once");
    ("otel", "otel/src/metrics/runtime_metrics.rs", "fn", "responses_api_summary"); ("otel", "otel/src/otlp.rs", "fn", "build_grpc_tls_config");
    ("otel", "otel/src/otlp.rs", "fn", "current_tokio_runtime_is_multi_thread"); ("otel", "otel/src/provider.rs", "fn", "try_new_http_traces");
    ("otel", "otel/src/provider.rs", "fn", "try_new_http_metrics"); ("otel", "otel/src/provider.rs", "fn", "logger_layer");
    ("otel", "otel/src/provider.rs", "fn", "logger_export_layer"); ("otel", "otel/src/provider.rs", "fn", "tracing_layer");
    ("otel", "otel/src/provider.rs", "fn", "reloadable_tracing_layer"); ("otel", "otel/src/provider.rs", "fn", "codex_export_filter");
    ("otel", "otel/src/provider.rs", "fn", "log_export_filter"); ("otel", "otel/src/skill_invocation.rs", "fn", "with_user_id");
    ("otel", "otel/src/subagent.rs", "fn", "record_multi_agent_spawned"); ("otel", "otel/src/subagent.rs", "fn", "record_multi_agent_turn_lifecycle");
    ("otel", "otel/src/subagent.rs", "fn", "record_multi_agent_stop_accepted") ]

let codex_provider_otel_session_metrics_root_registry_count =
  List.length codex_provider_otel_session_metrics_root_registry
