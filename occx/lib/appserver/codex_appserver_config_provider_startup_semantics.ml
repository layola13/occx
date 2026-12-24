(* Completeness deepening round 13 (overall round 12, appserver
   line): behavioral 1:1 transcription of the config / model
   provider / startup / OTEL Partial modules that earlier rounds
   only noted generically (backend/long-tail notes): app-server
   config_layer, config_manager_service_credential_edits,
   config_manager_service_model_providers,
   config_manager_service_provider_setup,
   config_manager_service_provider_write, startup_config,
   startup_config/oauth, otel_config, otel_reloader,
   request_processors/config_errors and
   request_processors/diagnostics (openai/codex 52baeae).
   Layer-source identity mapping, credential-provider remapping
   retention/validation, provider summary/editability/write
   guard order, provider-write preview, startup policy/sign-out
   and config-server OAuth pipe decisions, OTEL requirement
   mapping/header redaction/reload loop and config-load error
   shaping; live config layers, credential stores, OAuth/HTTP
   and telemetry exporters stay in COVERAGE.md.  Overlap
   registered only: ococ lib/config*.ml and lib/json.ml overlap
   in config/JSON shape; no ococ code linked or copied. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server/src/config_layer.rs", 66);
    ( "app-server/src/config_manager_service_credential_edits.rs",
      296 );
    ( "app-server/src/config_manager_service_model_providers.rs",
      294 );
    ("app-server/src/config_manager_service_provider_setup.rs", 87);
    ( "app-server/src/config_manager_service_provider_write.rs",
      291 );
    ("app-server/src/startup_config.rs", 313);
    ("app-server/src/startup_config/oauth.rs", 261);
    ("app-server/src/otel_config.rs", 99);
    ("app-server/src/otel_reloader.rs", 132);
    ("app-server/src/request_processors/config_errors.rs", 53);
    ("app-server/src/request_processors/diagnostics.rs", 23);
  ]

(* ---------- shared helpers ---------- *)

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub needle s =
  let nn = String.length needle and ns = String.length s in
  let rec go i =
    i + nn <= ns && (String.sub s i nn = needle || go (i + 1))
  in
  nn = 0 || go 0

let contains_char c s =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let split_on c s =
  let rec go start i acc =
    if i = String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let invalid_request_code = -32600
let invalid_params_code = -32602

(* ---------- config_layer.rs ---------- *)

(* The conversion is field-for-field identity for every source
   variant; only the owning crate changes (orphan rules). *)
type config_layer_source =
  | Packaged_defaults of string
  | Mdm of string * string
  | System of string
  | Enterprise_managed of string * string
  | User of string * string option
  | Project of string
  | Session_flags
  | Legacy_managed_config_toml_from_file of string
  | Legacy_managed_config_toml_from_mdm

let config_layer_source_to_api source = source

let config_layer_metadata_to_api (name, version) =
  (config_layer_source_to_api name, version)

let config_layer_to_api (name, version, config, disabled_reason) =
  ( config_layer_source_to_api name,
    version,
    config,
    disabled_reason )

(* ---------- otel_config.rs ---------- *)

let redacted_placeholder = "[redacted]"

type otel_exporter =
  | Otel_none
  | Otel_gateway
  | Otel_statsig
  | Otel_otlp_http of {
      endpoint : string;
      header_names : string list;
      protocol : string;
      has_tls : bool;
    }
  | Otel_otlp_grpc of {
      endpoint : string;
      header_names : string list;
      has_tls : bool;
    }

(* Header values cross the API boundary only as the redacted
   placeholder; names, endpoint, protocol and TLS presence are
   preserved.  TLS certificate paths pass through unchanged. *)
let otel_exporter_header_values exporter =
  match exporter with
  | Otel_otlp_http { header_names; _ }
  | Otel_otlp_grpc { header_names; _ } ->
      List.map (fun name -> (name, redacted_placeholder)) header_names
  | Otel_none | Otel_gateway | Otel_statsig -> []

let otel_requirements_fields =
  [
    "headersHelper";
    "headersHelperRefreshIntervalMs";
    "toolResult";
    "logSseDeltas";
    "logUserPrompt";
    "logAgentResponses";
    "logGuardianAssessments";
    "environment";
    "exporter";
    "traceExporter";
    "metricsExporter";
    "spanAttributes";
    "resourceAttributes";
    "tracestate";
  ]

(* redact_otel_exporter_headers on the JSON shape: for each of
   exporter/trace_exporter/metrics_exporter objects, every nested
   config object's headers values become the placeholder; other
   shapes (missing, non-object, headerless) are left alone. *)
let redact_otel_exporter_headers (otel : J.t) : J.t =
  let redact_config = function
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) ->
               if k = "headers" then
                 match v with
                 | J.Object headers ->
                     ( k,
                       J.Object
                         (List.map
                            (fun (name, _) ->
                              (name, J.String redacted_placeholder))
                            headers) )
                 | other -> (k, other)
               else (k, v))
             fields)
    | other -> other
  in
  match otel with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (k, v) ->
             if
               List.mem k
                 [ "exporter"; "trace_exporter"; "metrics_exporter" ]
             then
               match v with
               | J.Object configs ->
                   ( k,
                     J.Object
                       (List.map
                          (fun (name, config) ->
                            (name, redact_config config))
                          configs) )
               | other -> (k, other)
             else (k, v))
           fields)
  | other -> other

(* ---------- diagnostics.rs ---------- *)

(* Snapshot projection only: process id/memory fields and gauge
   name/value pairs, order preserved. *)
let diagnostics_response ~process_id ~resident_memory_bytes
    ~physical_footprint_bytes ~gauges =
  ( (process_id, resident_memory_bytes, physical_footprint_bytes),
    gauges )

(* ---------- config_errors.rs ---------- *)

type cloud_bundle_error = {
  code : string;
  detail : string;
  status_code : int option;
}

type config_error_chain_entry =
  | Provider_error of string * string
    (* message, serialized provider error JSON text *)
  | Cloud_bundle_error of cloud_bundle_error
  | Other_error of string

(* config_load_error walks the whole source chain for a model
   provider error first (it wins over a cloud bundle error
   anywhere in the chain); only then does it look for the cloud
   bundle error.  Both are invalid_request (-32600). *)
let config_load_error ~message chain =
  let rec find_provider = function
    | [] -> None
    | Provider_error (msg, data) :: _ -> Some (msg, data)
    | _ :: rest -> find_provider rest
  in
  match find_provider chain with
  | Some (msg, data) -> (invalid_request_code, msg, Some data)
  | None ->
      let rec find_cloud = function
        | [] -> None
        | Cloud_bundle_error e :: _ -> Some e
        | _ :: rest -> find_cloud rest
      in
      let data =
        match find_cloud chain with
        | None -> None
        | Some e ->
            let fields =
              [
                ("reason", J.String "cloudConfigBundle");
                ("errorCode", J.String e.code);
                ("detail", J.String e.detail);
              ]
            in
            let fields =
              match e.status_code with
              | Some status ->
                  fields @ [ ("statusCode", J.int status) ]
              | None -> fields
            in
            let fields =
              if e.code = "Auth" then
                fields @ [ ("action", J.String "relogin") ]
              else fields
            in
            Some (J.to_string (J.Object fields))
      in
      ( invalid_request_code,
        "failed to load configuration: " ^ message,
        data )

(* ---------- model providers: constants ---------- *)

let openai_provider_id = "openai"
let amazon_bedrock_provider_id = "amazon-bedrock"
let amazon_bedrock_runtime_provider_id = "amazon-bedrock-runtime"
let gcp_provider_id = "gcp"
let ollama_oss_provider_id = "ollama"
let lmstudio_oss_provider_id = "lmstudio"
let legacy_ollama_chat_provider_id = "ollama-chat"
let bedrock_display_name = "Amazon Bedrock Mantle"

let uses_builtin_auth name =
  List.mem name
    [
      "OpenAI";
      "Amazon Bedrock";
      "Amazon Bedrock Runtime";
      "Google Cloud Vertex AI";
    ]

(* valid_endpoint: http/https URL with a host and no username,
   password, query or fragment. *)
let valid_endpoint value =
  let scheme_ok, rest =
    if starts_with "http://" value then
      (true, String.sub value 7 (String.length value - 7))
    else if starts_with "https://" value then
      (true, String.sub value 8 (String.length value - 8))
    else (false, value)
  in
  if not scheme_ok then false
  else if
    contains_char ' ' value || contains_char '?' value
    || contains_char '#' value
  then false
  else
    let authority =
      match String.index_opt rest '/' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    authority <> "" && not (contains_char '@' authority)
    &&
    let host =
      match String.index_opt authority ':' with
      | Some i -> String.sub authority 0 i
      | None -> authority
    in
    host <> ""

type provider_config_shape = {
  base_url : string option;
  has_auth : bool;
  has_gateway_oauth : bool;
  has_aws : bool;
  has_experimental_bearer_token : bool;
  requires_openai_auth : bool option;
  nonempty_header_tables : string list;
}

(* has_external_auth: credentials embedded in base_url
   (username/password/query), any auth/gateway_oauth/aws/
   experimental_bearer_token key, requires_openai_auth = true,
   or a non-empty http_headers/env_http_headers/query_params
   table.  An unparseable base_url contributes nothing. *)
let has_external_auth shape =
  let url_credentials =
    match shape.base_url with
    | None -> false
    | Some url ->
        (starts_with "http://" url || starts_with "https://" url)
        &&
        let rest =
          match String.index_opt url '/' with
          | _ -> (
              (* strip scheme:// *)
              let rec find i =
                if
                  i + 2 < String.length url
                  && String.sub url i 3 = "://"
                then i + 3
                else find (i + 1)
              in
              let start = find 0 in
              String.sub url start (String.length url - start))
        in
        let authority =
          match String.index_opt rest '/' with
          | Some i -> String.sub rest 0 i
          | None -> rest
        in
        contains_char '@' authority || contains_char '?' url
  in
  url_credentials || shape.has_auth || shape.has_gateway_oauth
  || shape.has_aws || shape.has_experimental_bearer_token
  || shape.requires_openai_auth = Some true
  || shape.nonempty_header_tables <> []

let writable_user_layer ~has_active_user ~disabled ~ignore_user_config
    =
  has_active_user && not disabled && not ignore_user_config

(* model_provider_default_set guard order: writable user layer
   first, then unknown provider (provider-selection requirements
   are checked before the not-configured error), then persist a
   single Replace edit of model_provider. *)
type default_set_decision =
  | Default_set_readonly
  | Default_set_selection_error
  | Default_set_not_configured of string
  | Default_set_persist of string

let default_set_decision ~writable ~is_builtin ~is_configured
    ~selection_ok ~provider_id =
  if not writable then Default_set_readonly
  else if (not is_builtin) && not is_configured then
    if not selection_ok then Default_set_selection_error
    else
      Default_set_not_configured
        ("Model provider `" ^ provider_id ^ "` is not configured.")
  else Default_set_persist provider_id

(* model_provider_list: configured ids minus the local OSS
   built-ins (ollama/lmstudio cannot have configured tables),
   plus openai, filtered by requirements allowlist, BTree
   (sorted, deduplicated) order. *)
let provider_list_ids ~configured_ids ~allowed =
  let ids =
    List.filter
      (fun id ->
        id <> ollama_oss_provider_id
        && id <> lmstudio_oss_provider_id)
      configured_ids
    @ [ openai_provider_id ]
  in
  let ids = List.filter allowed ids in
  List.sort_uniq String.compare ids

let provider_default_id ~required ~effective =
  match required with
  | Some id -> id
  | None -> (
      match effective with
      | Some id -> id
      | None -> openai_provider_id)

(* can_change_default: no required provider, a writable user
   layer, and no higher-precedence layer selecting the default. *)
let can_change_default ~required_present ~writable
    ~selection_precedence ~user_precedence =
  (not required_present) && writable
  &&
  match selection_precedence with
  | None -> true
  | Some precedence -> precedence <= user_precedence

let supported_fields ~id ~is_builtin ~has_auth
    ~has_aws_credential_export =
  if is_builtin then
    if
      id = amazon_bedrock_provider_id
      || id = amazon_bedrock_runtime_provider_id
    then
      if has_auth then []
      else if has_aws_credential_export then [ "aws.region" ]
      else [ "aws.profile"; "aws.region" ]
    else if id = gcp_provider_id then
      [ "project_id"; "location"; "credential_file" ]
    else []
  else [ "name"; "base_url"; "env_key" ]

(* field_is_writable: no writable user layer, a provider
   allowlist, an empty id, a requirements-defined provider, or
   any higher-precedence layer defining the field path all make
   it read-only. *)
let field_is_writable ~writable ~allowlist_present ~id
    ~requirements_defines ~higher_layer_defines =
  writable && not allowlist_present && id <> ""
  && not requirements_defines && not higher_layer_defines

type provider_settings_kind =
  | Settings_openai
  | Settings_bedrock of string option * string option
  | Settings_gcp of string option * string option * string option
  | Settings_custom_gateway of string
(* gateway auth: "externallyConfigured" | "environmentVariable"
   | "none", with env_key carried separately by the caller *)

(* summarize_provider core decisions.  Note the upstream quirk:
   the Bedrock display name "Amazon Bedrock Mantle" is not a
   built-in-auth name, so builtin_auth is false for it and
   external_auth depends on the configured table alone. *)
let summarize_provider ~id ~is_builtin ~builtin_name ~config_name
    ~external_auth_config ~openai_base_url ~config_base_url
    ~aws_profile ~aws_region ~project_id ~location ~credential_file
    ~env_key ~field_writable =
  let display_name =
    if is_builtin && id = amazon_bedrock_provider_id then
      bedrock_display_name
    else if is_builtin then
      match builtin_name with Some name -> name | None -> id
    else match config_name with Some name -> name | None -> id
  in
  let builtin_auth = uses_builtin_auth display_name in
  let requires_rename =
    (not is_builtin) && (trim display_name = "" || builtin_auth)
  in
  let external_auth = builtin_auth || external_auth_config in
  let base_url =
    let raw =
      if id = openai_provider_id then openai_base_url
      else config_base_url
    in
    match raw with
    | Some url when valid_endpoint url -> Some url
    | _ -> None
  in
  let settings =
    if id = openai_provider_id then Settings_openai
    else if
      id = amazon_bedrock_provider_id
      || id = amazon_bedrock_runtime_provider_id
    then Settings_bedrock (aws_profile, aws_region)
    else if id = gcp_provider_id then
      Settings_gcp (project_id, location, credential_file)
    else
      Settings_custom_gateway
        (if external_auth then "externallyConfigured"
         else if env_key <> None then "environmentVariable"
         else "none")
  in
  let can_edit =
    List.exists
      (fun field ->
        (field = "name" || not requires_rename)
        && (field <> "env_key" || not external_auth)
        && field_writable field)
      (supported_fields ~id ~is_builtin
         ~has_auth:false ~has_aws_credential_export:false)
  in
  (display_name, requires_rename, external_auth, base_url, settings,
   can_edit)

(* ---------- provider write ---------- *)

let valid_env_key key =
  let key = trim key in
  let n = String.length key in
  n > 0
  &&
  let first_ok =
    key.[0] = '_'
    || (key.[0] >= 'A' && key.[0] <= 'Z')
    || (key.[0] >= 'a' && key.[0] <= 'z')
  in
  first_ok
  &&
  let rec go i =
    i >= n
    || ((key.[i] = '_'
         || (key.[i] >= 'A' && key.[i] <= 'Z')
         || (key.[i] >= 'a' && key.[i] <= 'z')
         || (key.[i] >= '0' && key.[i] <= '9'))
        && go (i + 1))
  in
  go 0

(* allocate_custom_id: slug of ASCII-alphanumeric runs joined by
   '-', lowercased; empty slug falls back to "custom"; taken ids
   and the legacy ollama-chat id get -2, -3, ... suffixes. *)
let allocate_custom_id ~name ~is_taken =
  let parts =
    split_on '-' name
    |> List.concat_map (fun part ->
           (* split on every non-alphanumeric *)
           let buf = Buffer.create 8 in
           let acc = ref [] in
           String.iter
             (fun c ->
               if
                 (c >= 'A' && c <= 'Z')
                 || (c >= 'a' && c <= 'z')
                 || (c >= '0' && c <= '9')
               then Buffer.add_char buf c
               else if Buffer.length buf > 0 then (
                 acc := Buffer.contents buf :: !acc;
                 Buffer.clear buf))
             part;
           if Buffer.length buf > 0 then
             acc := Buffer.contents buf :: !acc;
           List.rev !acc)
  in
  let slug =
    String.lowercase_ascii (String.concat "-" parts)
  in
  let stem = if slug = "" then "custom" else slug in
  let rec go id suffix =
    if id = legacy_ollama_chat_provider_id || is_taken id then
      go (stem ^ "-" ^ string_of_int suffix) (suffix + 1)
    else id
  in
  go stem 2

(* validate_custom_patch guard order: base_url endpoint, env_key
   shape, external-auth env_key refusal, name presence, reserved
   built-in-auth name.  Returns the trimmed/effective name. *)
type custom_patch_error =
  | Patch_bad_base_url
  | Patch_bad_env_key
  | Patch_external_auth_env_key
  | Patch_missing_name
  | Patch_reserved_name

let validate_custom_patch ~base_url ~env_key ~existing_external_auth
    ~existing_name ~target_id ~patch_name =
  let base_url_bad =
    match base_url with
    | Some (Some url) -> not (valid_endpoint (trim url))
    | _ -> false
  in
  if base_url_bad then Error Patch_bad_base_url
  else
    let env_key_bad =
      match env_key with
      | Some (Some key) -> not (valid_env_key key)
      | _ -> false
    in
    if env_key_bad then Error Patch_bad_env_key
    else if
      env_key <> None
      && (existing_external_auth
         ||
         let name =
           match existing_name with
           | Some _ -> existing_name
           | None -> target_id
         in
         match name with
         | Some name -> uses_builtin_auth name
         | None -> false)
    then Error Patch_external_auth_env_key
    else
      let name =
        match patch_name with
        | Some name -> Some (trim name)
        | None -> existing_name
      in
      match name with
      | None -> Error Patch_missing_name
      | Some name when trim name = "" -> Error Patch_missing_name
      | Some name when uses_builtin_auth name ->
          Error Patch_reserved_name
      | Some name -> Ok name

let custom_patch_error_message = function
  | Patch_bad_base_url ->
      "Enter an HTTP(S) base URL without credentials, a query, or \
       a fragment."
  | Patch_bad_env_key ->
      "Invalid API key environment variable name."
  | Patch_external_auth_env_key ->
      "Authentication is configured externally. Omit envKey to \
       preserve it."
  | Patch_missing_name -> "Enter a provider name."
  | Patch_reserved_name ->
      "This name is reserved for a built-in provider. Enter a \
       different custom provider name."

(* provider_edits top-level guard order for a custom gateway
   patch: built-in/legacy target id, unknown target id, patch
   validation, then (creation only) base_url required. *)
type custom_target_decision =
  | Target_builtin_id
  | Target_unknown_id
  | Target_patch_invalid of custom_patch_error
  | Target_create_needs_base_url
  | Target_ok

let custom_target_decision ~target_id ~target_is_builtin
    ~target_exists ~patch_result ~creating ~has_base_url =
  match target_id with
  | Some id
    when target_is_builtin || id = legacy_ollama_chat_provider_id ->
      Target_builtin_id
  | Some _ when not target_exists -> Target_unknown_id
  | _ -> (
      match patch_result with
      | Error e -> Target_patch_invalid e
      | Ok _ ->
          if creating && not has_base_url then
            Target_create_needs_base_url
          else Target_ok)

(* patch_fields: missing (outer None) fields are excluded; a
   present null clears; present values are trimmed. *)
let patch_fields requested =
  List.filter_map
    (fun (field, value) ->
      match value with
      | None -> None
      | Some None -> Some (field, None)
      | Some (Some v) -> Some (field, Some (trim v)))
    requested

(* After fields are built: any empty-string value is a
   validation error (use null to clear); then each field must be
   supported, then writable, in field order. *)
type field_check =
  | Fields_empty_value
  | Fields_unsupported of string
  | Fields_readonly of string
  | Fields_ok

let check_patch_fields ~fields ~supported ~writable =
  if List.exists (fun (_, v) -> v = Some "") fields then
    Fields_empty_value
  else
    let rec go = function
      | [] -> Fields_ok
      | (field, _) :: rest ->
          if not (List.mem field supported) then
            Fields_unsupported field
          else if not (writable field) then Fields_readonly field
          else go rest
    in
    go fields

(* Name carry-over: a custom provider edit without a name field
   re-writes the existing name when a user table exists or any
   value is being set, and the user table lacks a name.  A brand
   new custom provider also gets wire_api = "responses". *)
let provider_write_extra_fields ~is_builtin ~fields
    ~user_provider_present ~user_provider_has_name ~existing_name
    ~existing_present =
  let extras = ref [] in
  if
    (not is_builtin) && fields <> []
    && not (List.exists (fun (f, _) -> f = "name") fields)
    && (user_provider_present
       || List.exists (fun (_, v) -> v <> None) fields)
    && not user_provider_has_name
  then (
    match existing_name with
    | Some name -> extras := ("name", Some name) :: !extras
    | None -> ());
  if (not is_builtin) && not existing_present then
    extras := !extras @ [ ("wire_api", Some "responses") ];
  !extras

let provider_edit_key_path ~provider_id ~field =
  let escaped =
    provider_id |> split_on '\\' |> String.concat "\\\\"
    |> split_on '"' |> String.concat "\\\""
  in
  "model_providers.\"" ^ escaped ^ "\"." ^ field

(* model_provider_config_write: batch write with
   reload_user_config=false; overridden metadata becomes a
   ConfigLayerReadonly error carrying its message; the response
   summary is re-read from the saved config. *)
let provider_write_outcome ~overridden_message =
  match overridden_message with
  | Some message -> Error ("configLayerReadonly", message)
  | None -> Ok `Reread_saved_summary

(* ---------- provider setup preview ---------- *)

(* preview: absent user layer previews against an empty table
   whose version is version_for_toml(empty); edits apply in
   order; any field whose effective value differs from the
   requested value is ConfigLayerReadonly naming the overriding
   layer; an unparseable effective provider table is a
   validation error; an absent provider defaults. *)
type preview_decision =
  | Preview_readonly of string
  | Preview_invalid_provider of string
  | Preview_ok of [ `Default_provider | `Configured_provider ]

let preview_decision ~mismatched_key ~override_source
    ~provider_present ~provider_parses ~provider_id =
  match mismatched_key with
  | Some key ->
      Preview_readonly
        ("Cannot configure `" ^ key ^ "`: "
        ^ match override_source with
          | Some source -> source
          | None -> "Overridden by another configuration layer")
  | None ->
      if provider_present && not provider_parses then
        Preview_invalid_provider
          ("Invalid `" ^ provider_id ^ "` provider configuration.")
      else if provider_present then Preview_ok `Configured_provider
      else Preview_ok `Default_provider

(* ---------- credential provider edits ---------- *)

let credential_providers_path =
  [ "features"; "network_proxy"; "credentials" ]

let path_has_providers_prefix segments =
  let rec go segs path =
    match (segs, path) with
    | _, [] -> true
    | [], _ -> true
    | s :: segs', p :: path' -> s = p && go segs' path'
  in
  go segments credential_providers_path

(* apply: an Upsert that switches the shell-environment-policy
   representation persists at ["shell_environment_policy"]
   instead of the requested segments; an edit that leaves the
   persisted value unchanged produces no config edit. *)
let credential_persist_segments ~strategy_upsert
    ~representation_switch ~segments =
  if strategy_upsert && representation_switch then
    [ "shell_environment_policy" ]
  else segments

let credential_edit_outcome ~changed ~value_present =
  if not changed then `No_edit
  else if value_present then `Set_path
  else `Clear_path

(* Restored (displaced-sibling) ids: Upsert updates carrying an
   env source for an id whose retained definition differs from
   the current config definition.  Restored definitions are
   merged back and the id joins the displaced set; previous ids
   that vanish after the merge also join it.  remapping_edits
   emits the displaced ids in sorted (BTreeSet) order with their
   final definitions. *)
let credential_restored_id ~strategy_upsert ~update_has_env
    ~definition_retained ~definition_differs_from_current =
  strategy_upsert && update_has_env && definition_retained
  && definition_differs_from_current

let credential_displaced_after ~previous_ids ~present_after =
  List.filter (fun id -> not (List.mem id present_after)) previous_ids

(* Retained-definitions update rules by segment depth. *)
type definitions_update =
  | Definitions_merge_deeper
  | Definitions_merge_upsert
  | Definitions_replace
  | Definitions_clear
  | Definitions_keep

let definitions_update ~deeper_than_providers ~update_present
    ~strategy_upsert ~value_present ~value_is_bool =
  if deeper_than_providers then Definitions_merge_deeper
  else if update_present then
    if strategy_upsert then Definitions_merge_upsert
    else Definitions_replace
  else if (not value_present) || not value_is_bool then
    (* delete, or Replace with a non-bool: clear.  A bool
       Replace (e.g. network_proxy = false) keeps definitions. *)
    Definitions_clear
  else Definitions_keep

let credential_sources env_array =
  List.filter_map (fun v -> v) env_array

let same_credential_source ~windows left right =
  left = right
  || (windows
     && String.lowercase_ascii left = String.lowercase_ascii right)

(* validate_remapping scope: only layers at/above the user layer
   are compared; deleting an override, continuing an incomplete
   draft, unchanged definitions and previously-invalid
   definitions are skipped; a changed previously-valid
   definition and any definition receiving a moved source are
   validated in final form. *)
let remapping_validation_needed ~user_reached ~still_in_user_config
    ~current_present ~changed ~old_parses ~old_valid
    ~receives_source =
  user_reached && still_in_user_config && current_present
  && ((changed && old_parses && old_valid) || receives_source)

(* ---------- startup_config.rs ---------- *)

(* Arg relations: startup_sign_out requires print_startup_config
   and conflicts with startup_oauth; startup_oauth and
   print_startup_config share the startup_mode group and conflict
   with listen/stdio/remote_control/managed_daemon;
   startup_client_info requires startup_mode. *)
let startup_args_valid ~sign_out ~oauth ~print ~client_info
    ~other_mode =
  (not sign_out || (print && not oauth))
  && (not (oauth && print))
  && (not ((oauth || print) && other_mode))
  && (not client_info || oauth || print)

(* print_startup_config flow: a CLI-override parse error still
   enters the OAuth pipe (with the error as the manager);
   otherwise OAuth serves the pipe, print emits one JSON line
   ({"error": ...} on failure) and then fails with
   "startup configuration unavailable". *)
type startup_mode_decision =
  | Startup_serve_oauth of [ `Manager_ok | `Manager_error ]
  | Startup_print_json
  | Startup_print_error_json

let startup_mode_decision ~oauth ~manager_ok ~read_ok =
  if oauth then
    Startup_serve_oauth
      (if manager_ok then `Manager_ok else `Manager_error)
  else if manager_ok && read_ok then Startup_print_json
  else Startup_print_error_json

let startup_print_failure_message =
  "startup configuration unavailable"

(* logout_cli_account: only a cached ChatGPT login resolves each
   saved login's policy through the startup manager; anything
   else is a single-account logout. *)
let logout_cli_route ~active_is_chatgpt =
  if active_is_chatgpt then `Configured_account
  else `Single_account

(* read_startup_config sign-out guard: workload identity or an
   env access token makes external auth host-owned. *)
let startup_sign_out_guard ~sign_out ~workload_identity
    ~env_token_present =
  if sign_out && (workload_identity || env_token_present) then
    Error
      "Configured external authentication is owned by the \
       app-server host and cannot be changed during startup \
       recovery."
  else Ok ()

(* Load failure handling: sign-out recovery falls back to the
   bootstrap config; a config-server OAuth resolution routes to
   config_server_error, otherwise startup_error; a "relogin"
   action is downgraded to savedAccountRecovery confirmation
   when auto-logout is unsafe, and an unreadable credential
   store is its own startup error. *)
type startup_load_failure =
  | Load_use_bootstrap
  | Load_config_server_error
  | Load_startup_error
  | Load_confirm_saved_account_recovery
  | Load_credentials_unreadable

let startup_load_failure ~sign_out ~server_has_oauth ~action_relogin
    ~safe_to_auto_logout =
  if sign_out then Load_use_bootstrap
  else if action_relogin then
    match safe_to_auto_logout with
    | None -> Load_credentials_unreadable
    | Some false -> Load_confirm_saved_account_recovery
    | Some true ->
        if server_has_oauth then Load_config_server_error
        else Load_startup_error
  else if server_has_oauth then Load_config_server_error
  else Load_startup_error

let saved_account_recovery_error =
  ( invalid_request_code,
    "Confirm sign-out of all saved accounts",
    "{\"reason\":\"savedAccountRecovery\"}" )

let credentials_unreadable_message =
  "Could not read saved credentials. Please try again."

(* Sign-out sequence: bootstrap auth config with the effective
   route/base URL, residency requirement applied, configured
   logout, clear account configuration, update managed loader,
   reload latest config.  Validation order afterwards:
   config-server applied, windows MXC requirement, auth config;
   empty requirements serialize as null and independent speed
   modes are always supported. *)
let startup_sign_out_steps =
  [
    "bootstrap-auth-with-effective-route";
    "set-residency-requirement";
    "logout-configured-account";
    "clear-account-configuration";
    "update-managed-config-loader";
    "load-latest-config";
  ]

let startup_validation_steps =
  [
    "ensure-config-server-applied";
    "validate-windows-mxc-requirement";
    "validate-auth-config";
  ]

let startup_requirements_present ~requirements_empty =
  not requirements_empty

let supports_independent_speed_modes = true

(* startup_manager client identity: an already-initialized
   originator is fine, an invalid header value is
   invalid_params "invalid client name"; the user-agent suffix
   becomes "<name>; <version>". *)
let startup_client_info_decision ~originator_result ~name ~version =
  match originator_result with
  | `Ok | `Already_initialized -> Ok (name ^ "; " ^ version)
  | `Invalid_header_value ->
      Error (invalid_params_code, "invalid client name")

(* config_server_error: only an Auth bundle error is special;
   requires_login yields the configServerLogin action, otherwise
   LoginFailed with the bundle message. *)
let config_server_error_decision ~is_auth_code ~requires_login
    ~detail =
  if not is_auth_code then `Startup_error
  else if requires_login then
    `Login_required
      ( invalid_request_code,
        "Configuration server sign-in required",
        "{\"reason\":\"configServer\",\"errorCode\":\"Auth\",\"action\":\"configServerLogin\"}"
      )
  else
    `Login_failed
      ( invalid_request_code,
        detail,
        "{\"reason\":\"configServer\",\"errorCode\":\"LoginFailed\"}"
      )

(* startup_error: config_load_error, plus configLoad data
   (filePath/line/column/detail) only when it carried no data. *)
let startup_error_data ~load_data ~path ~line ~column ~detail =
  match load_data with
  | Some data -> data
  | None ->
      let opt_int = function
        | Some n -> J.int n
        | None -> J.Null
      in
      J.to_string
        (J.Object
           [
             ("reason", J.String "configLoad");
             ( "filePath",
               match path with
               | Some p -> J.String p
               | None -> J.Null );
             ("line", opt_int line);
             ("column", opt_int column);
             ("detail", J.String detail);
           ])

(* ---------- startup_config/oauth.rs ---------- *)

let startup_oauth_methods =
  [
    "configRequirements/read";
    "account/gatewayOAuth/login";
    "account/gatewayOAuth/cancel";
  ]

(* Request routing order: unknown method first
   (method_not_found), then a failed manager replays its error,
   then parameter shape.  configRequirements/read while a login
   is active is refused; its probe resolution is kept even when
   the policy read fails, and appServerVersion is injected. *)
type startup_oauth_route =
  | Oauth_unknown_method
  | Oauth_manager_error
  | Oauth_read_blocked_active
  | Oauth_read_requirements
  | Oauth_login
  | Oauth_cancel
  | Oauth_invalid_params

let startup_oauth_route ~method_ ~manager_ok ~active
    ~params_parse_ok =
  if not (List.mem method_ startup_oauth_methods) then
    Oauth_unknown_method
  else if not manager_ok then Oauth_manager_error
  else if not params_parse_ok then Oauth_invalid_params
  else if method_ = "configRequirements/read" then
    if active then Oauth_read_blocked_active
    else Oauth_read_requirements
  else if method_ = "account/gatewayOAuth/login" then Oauth_login
  else Oauth_cancel

(* start_login guard order: configServer target without a model
   provider, browser-only (no device auth), one active attempt,
   configured session, browser URL handoff. *)
type startup_login_guard =
  | Login_bad_target
  | Login_device_auth
  | Login_already_active
  | Login_not_configured
  | Login_start_failed
  | Login_started

let startup_login_guard ~target_is_config_server
    ~model_provider_present ~device_auth ~active ~session_present
    ~url_handoff =
  if (not target_is_config_server) || model_provider_present then
    Login_bad_target
  else if device_auth then Login_device_auth
  else if active then Login_already_active
  else if not session_present then Login_not_configured
  else if not url_handoff then Login_start_failed
  else Login_started

let startup_login_guard_message = function
  | Login_bad_target ->
      Some
        ( invalid_params_code,
          "Startup login requires the configServer target" )
  | Login_device_auth ->
      Some
        ( invalid_params_code,
          "Startup supports browser authentication only" )
  | Login_already_active ->
      Some (invalid_request_code, "Sign-in already in progress")
  | Login_not_configured ->
      Some
        ( invalid_request_code,
          "Configuration server OAuth is not configured" )
  | Login_start_failed ->
      Some
        (invalid_request_code, "Could not start browser sign-in")
  | Login_started -> None

(* The handoff is a notification, not the login response:
   account/gatewayOAuth/changed with target configServer,
   status started and the auth URL.  The login request itself is
   answered when the attempt finishes. *)
let startup_login_handoff ~auth_url =
  ( "account/gatewayOAuth/changed",
    "configServer",
    "started",
    auth_url )

let startup_login_reply ~succeeded ~cancelled =
  if succeeded then Ok "prompt:null"
  else if cancelled then
    Error
      ( invalid_request_code,
        "Configuration server sign-in was cancelled" )
  else
    Error
      (invalid_request_code, "Configuration server sign-in failed")

(* Cancel: with an active attempt, cancel it, await it, reply to
   the original login request first, then answer the cancel;
   with none, the cancel still succeeds.  The serve loop is
   biased toward login completion over the next input line, and
   EOF ends it successfully. *)
let startup_cancel_steps ~active =
  if active then
    [ "cancel-attempt"; "await-login"; "reply-login"; "reply-cancel" ]
  else [ "reply-cancel" ]

let startup_serve_bias = `Login_completion_first

(* discover_session: bootstrap requirements without a config
   server mean no session; initialization failure is LoginFailed
   "Could not initialize configuration server sign-in"; the
   previous resolution is threaded through. *)
let startup_discover_decision ~has_config_server ~init_ok =
  if not has_config_server then `No_session
  else if not init_ok then
    `Login_failed
      "Could not initialize configuration server sign-in"
  else `Session

(* ---------- otel_reloader.rs ---------- *)

(* The subscriber graph is fixed: a reloadable logger layer with
   the log-export filter plus the global tracer bridge are
   always installed, even when tracing starts disabled. *)
let otel_layers ~provider_present ~logger_layer_present =
  ignore (provider_present, logger_layer_present);
  [ "reloadable-logger"; "reloadable-tracing-bridge" ]

(* Reload loop triggers: shutdown breaks; an auth-change channel
   error breaks; an auth change waits 50ms for the new cloud
   loader; a pending gateway policy becoming active also
   triggers.  Config-load, provider-build and logger-reload
   failures warn and continue without replacing the provider or
   clearing the pending gateway.  On success the pending gateway
   clears, the previous provider shuts down on a blocking task,
   and a vanished metrics provider disables global recording on
   the previous one first. *)
type otel_reload_trigger =
  | Otel_shutdown
  | Otel_auth_channel_closed
  | Otel_auth_changed
  | Otel_gateway_active

let otel_reload_action = function
  | Otel_shutdown | Otel_auth_channel_closed -> `Break
  | Otel_auth_changed -> `Reload_after_ms 50
  | Otel_gateway_active -> `Reload_now

type otel_reload_outcome =
  | Otel_reload_config_failed
  | Otel_reload_build_failed
  | Otel_reload_install_failed
  | Otel_reload_installed

let otel_reload_effects = function
  | Otel_reload_config_failed | Otel_reload_build_failed
  | Otel_reload_install_failed ->
      [ "warn"; "keep-provider"; "keep-pending-gateway" ]
  | Otel_reload_installed ->
      [
        "clear-pending-gateway";
        "replace-provider";
        "shutdown-previous-blocking";
        "log-otel-reloaded";
      ]

let otel_metrics_effect ~next_has_metrics ~previous_has_metrics =
  if (not next_has_metrics) && previous_has_metrics then
    Some "disable-global-recording"
  else None

let otel_final_shutdown = `Await_blocking_shutdown
