(* Provider statsig cloud config webrtc semantics.
   Statsig crate bodies, cloud-config bundle lifecycle,
   realtime-webrtc helper protocol/session, http-headers
   helper, response-debug-context, environment-id, crate
   goldens, root adoption trace and precision corners VI.
   See codex_connector_runtime.ml for the copy-style reuse note
   (sqrequest subprocess engine, no ocaml_opencode_lib link,
   embedded constants copied 1:1 with credential values only
   in code, transcription only: no network/login/dialogue). *)
module J = Codex_json
module U = Codex_encoding_utilities
module Connector_runtime = Codex_connector_runtime
module Cloud_wire = Codex_cloud_wire_tcp_tunnel
module Attachment_timing = Codex_attachment_diagnostics_timing
module Analytics_events = Codex_analytics_events_traces
module Statsig_boundary = Codex_statsig_native_boundary
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter

let trim = String.trim
let starts_with = Analytics_events.starts_with
let lowercase = Analytics_events.lowercase

(* Standard base64 (general_purpose::STANDARD), padded. *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode s =
  let buf = Buffer.create ((String.length s + 2) / 3 * 4) in
  let n = String.length s in
  let rec go i =
    if i < n then (
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[c land 63] else '=');
      go (i + 3))
  in
  go 0;
  Buffer.contents buf

let base64_decode s =
  let value c =
    match String.index_opt base64_alphabet c with
    | Some v -> v
    | None -> -1
  in
  let n = String.length s in
  if n mod 4 <> 0 then None
  else
    let buf = Buffer.create (n / 4 * 3) in
    let ok = ref true in
    let i = ref 0 in
    while !ok && !i < n do
      let last = !i + 4 = n in
      let pad =
        if last && s.[!i + 3] = '=' then if s.[!i + 2] = '=' then 2 else 1
        else 0
      in
      let vs =
        Array.init 4 (fun k ->
            if k >= 4 - pad then 0 else value s.[!i + k])
      in
      if Array.exists (fun v -> v < 0) vs then ok := false
      else (
        Buffer.add_char buf
          (Char.chr ((vs.(0) lsl 2) lor (vs.(1) lsr 4)));
        if pad < 2 then
          Buffer.add_char buf
            (Char.chr (((vs.(1) land 15) lsl 4) lor (vs.(2) lsr 2)));
        if pad < 1 then
          Buffer.add_char buf
            (Char.chr (((vs.(2) land 3) lsl 6) lor vs.(3))));
      i := !i + 4
    done;
    if !ok then Some (Buffer.contents buf) else None

(* HMAC-SHA256 over Codex_encoding_utilities.sha256 (ococ mechanism). *)
let hmac_sha256 ~key message =
  let key =
    if String.length key > 64 then U.sha256 key else key
  in
  let padded = Bytes.make 64 '\000' in
  Bytes.blit_string key 0 padded 0 (String.length key);
  let xor_with byte =
    Bytes.to_string
      (Bytes.map (fun c -> Char.chr (Char.code c lxor byte)) padded)
  in
  U.sha256 (xor_with 0x5c ^ U.sha256 (xor_with 0x36 ^ message))

(* ================================================================== *)
(* 1. Statsig crate (statsig/src/{lib,evaluations,telemetry}.rs)       *)
(* ================================================================== *)

let statsig_evaluation_timeout_seconds = 10
let statsig_initialize_retry_interval_seconds = 60
let statsig_refresh_interval_seconds = 10 * 60
let statsig_shutdown_timeout_seconds = 2
let statsig_initialize_url = "https://ab.chatgpt.com/v1/initialize"
let statsig_log_event_url = "https://ab.chatgpt.com/v1/rgstr"
let statsig_sdk_exception_url = "https://ab.chatgpt.com/v1/sdk_exception"
let statsig_policy_denied_message = "Statsig request denied by network policy"

(* lib.rs HttpClient adapter: Accept-Encoding identity is
   inserted (replacing), any non-identity Content-Encoding
   value (case-insensitive) rejects, body accumulates with a
   saturating limit check per chunk, final URL rides in
   response extensions. *)
let statsig_request_headers headers =
  ("accept-encoding", "identity")
  :: List.filter
       (fun (name, _) -> lowercase name <> "accept-encoding")
       headers

let statsig_response_encoding_ok headers =
  List.for_all
    (fun (name, value) ->
      lowercase name <> "content-encoding"
      || lowercase value = "identity")
    headers

type statsig_body_result =
  | Statsig_body of string
  | Statsig_body_too_large of { limit : int; actual : int }
  | Statsig_bad_encoding

let statsig_collect_body ~limit ~headers chunks =
  if not (statsig_response_encoding_ok headers) then Statsig_bad_encoding
  else
    let buf = Buffer.create 256 in
    let rec go = function
      | [] -> Statsig_body (Buffer.contents buf)
      | chunk :: rest ->
          let actual = Buffer.length buf + String.length chunk in
          (match limit with
           | Some limit when actual > limit ->
               Statsig_body_too_large { limit; actual }
           | _ ->
               Buffer.add_string buf chunk;
               go rest)
    in
    go chunks

(* map_error: timeout keeps the budget, policy collapses to
   the fixed message, other errors lose their URL. *)
type statsig_http_error =
  | Statsig_err_timeout
  | Statsig_err_policy
  | Statsig_err_other of string (* already URL-stripped *)

type statsig_error =
  | Sdk_network of string
  | Sdk_network_timeout of int
  | Sdk_operation_timeout
  | Sdk_http of int
  | Sdk_no_values
  | Sdk_json
  | Sdk_invalid_bootstrap
  | Sdk_utf8
  | Sdk_other

let statsig_map_error error timeout_seconds =
  match error with
  | Statsig_err_timeout -> Sdk_network_timeout timeout_seconds
  | Statsig_err_policy -> Sdk_network statsig_policy_denied_message
  | Statsig_err_other message -> Sdk_network message

(* telemetry classify_failure order: policy anywhere in the
   chain first, then HttpError, then StatsigError, then JSON,
   then the fixed context labels auth/http/waiting_auth. *)
type statsig_failure_input =
  | Failure_policy_chain
  | Failure_http of { timeout : bool; policy : bool; status : int option }
  | Failure_sdk of statsig_error
  | Failure_json
  | Failure_context of string * int option (* label, status *)

let statsig_classify_failure = function
  | Failure_policy_chain -> ("policy", None)
  | Failure_http { timeout; policy; status } ->
      let category =
        if timeout then "timeout" else if policy then "policy" else "network"
      in
      (category, status)
  | Failure_sdk error -> (
      match error with
      | Sdk_network_timeout _ | Sdk_operation_timeout -> ("timeout", None)
      | Sdk_network message when message = statsig_policy_denied_message ->
          ("policy", None)
      | Sdk_network _ -> ("network", None)
      | Sdk_http status -> ("http", Some status)
      | Sdk_no_values -> ("no_values", None)
      | Sdk_json | Sdk_invalid_bootstrap | Sdk_utf8 ->
          ("invalid_response", None)
      | Sdk_other -> ("other", None))
  | Failure_json -> ("invalid_response", None)
  | Failure_context (label, status) -> (
      match label with
      | "auth" -> ("auth", status)
      | "http" -> ("http", status)
      | "waiting_auth" -> ("waiting_auth", None)
      | _ -> ("other", None))

(* telemetry evaluation/update metric shapes. *)
let statsig_evaluation_metric ~name ~kind ~reason ~name_valid =
  ( "codex.statsig.evaluation.count",
    [ ("name", if name_valid then name else "invalid_name");
      ("kind", kind);
      ("reason", reason) ] )

let statsig_update_metrics ~operation ~failure ~status ~snapshot_counts =
  let result =
    match failure with
    | None -> "success"
    | Some "timeout" -> "timeout"
    | Some _ -> "error"
  in
  let tags =
    [ ("operation", operation);
      ("result", result);
      ("failure_category", Option.value failure ~default:"none") ]
    @ (match failure with
       | Some _ ->
           [ ( "http_status",
               Option.fold ~none:"none" ~some:string_of_int status ) ]
       | None -> [])
  in
  let base =
    [ ("codex.statsig.update.count", tags);
      ("codex.statsig.update.duration", tags) ]
  in
  match (failure, snapshot_counts) with
  | None, Some (gates, configs) ->
      base
      @ [ ("codex.statsig.snapshot.gates", tags @ [ ("count", string_of_int gates) ]);
          ( "codex.statsig.snapshot.configs",
            tags @ [ ("count", string_of_int configs) ] ) ]
  | _ -> base

(* evaluations.rs sdk_reason mapping. *)
let statsig_sdk_reason reason =
  let suffix = ":Unrecognized" in
  if
    String.length reason >= String.length suffix
    && String.sub reason
         (String.length reason - String.length suffix)
         (String.length suffix)
       = suffix
  then "unrecognized"
  else if reason = "NoValues" || reason = "Uninitialized" then "no_values"
  else "evaluated"

(* current_evaluations verdicts: no runtime (incl. disabled)
   pre_setup; published Err passes its reason through; stale
   owner identity_changed. Gate defaults false, config {}. *)
type statsig_current =
  | Current_ok
  | Current_pre_setup
  | Current_published_error of string
  | Current_identity_changed

let statsig_current_reason = function
  | Current_ok -> None
  | Current_pre_setup -> Some "pre_setup"
  | Current_published_error reason -> Some reason
  | Current_identity_changed -> Some "identity_changed"

let statsig_gate_read ~current ~sdk_value ~sdk_reason_text =
  match statsig_current_reason current with
  | Some reason -> (false, reason)
  | None -> (sdk_value, statsig_sdk_reason sdk_reason_text)

let statsig_config_read ~current ~sdk_value ~sdk_reason_text =
  match statsig_current_reason current with
  | Some reason -> (J.obj [], reason)
  | None -> (sdk_value, statsig_sdk_reason sdk_reason_text)

(* Worker loop decisions: refresh when current values exist
   and are current, else bootstrap (publishing
   bootstrap_in_progress and shutting the previous down);
   failure publishes Err only on bootstrap; waiting_auth
   suppresses the update metric; interval is refresh when
   published Ok else initialize-retry; auth wait wakes on
   owner-generation change always, or any generation change
   during initialize-retry. *)
type statsig_worker_step = {
  step_operation : string;
  step_publish_error : bool;
  step_emit_metric : bool;
  step_interval_seconds : int;
}

let statsig_worker_step ~has_current ~failure ~published_ok =
  { step_operation = (if has_current then "refresh" else "bootstrap");
    step_publish_error = (not has_current) && failure <> None;
    step_emit_metric = failure <> Some "waiting_auth";
    step_interval_seconds =
      (if published_ok then statsig_refresh_interval_seconds
       else statsig_initialize_retry_interval_seconds) }

let statsig_auth_wait_wakes ~interval_seconds ~owner_generation_changed
    ~generation_changed =
  owner_generation_changed
  || (interval_seconds = statsig_initialize_retry_interval_seconds
      && generation_changed)

(* start(): client SDK key gate; ChatGPT auth bootstraps via
   backend, API key and installation initialize directly with
   anonymous users (apikey / anonymous), other sign-in
   methods bail; tier from bootstrap environment else
   production; caching disabled; RequireFresh + 10s. *)
type statsig_identity_kind =
  | Identity_chatgpt
  | Identity_chatgpt_tokens
  | Identity_api_key
  | Identity_other_sign_in
  | Identity_installation

type statsig_start_plan =
  | Start_bootstrap of { tier : string }
  | Start_anonymous of { auth_method : string; tier : string }
  | Start_rejected of string

let statsig_start_plan ~sdk_key ~identity ~bootstrap_tier =
  if
    not
      (starts_with sdk_key "client-"
       && String.length sdk_key > String.length "client-")
  then Start_rejected "Statsig requires a client SDK key"
  else
    let tier = Option.value bootstrap_tier ~default:"production" in
    match identity with
    | Identity_chatgpt | Identity_chatgpt_tokens -> Start_bootstrap { tier }
    | Identity_api_key ->
        Start_anonymous { auth_method = "apikey"; tier = "production" }
    | Identity_installation ->
        Start_anonymous { auth_method = "anonymous"; tier = "production" }
    | Identity_other_sign_in ->
        Start_rejected "This Codex sign-in method is unsupported by Statsig"

let statsig_auth_changed_message =
  "Codex authentication changed during Statsig setup"

(* anonymous_user shape: ua-{stable_id}, custom ids, customs. *)
let statsig_anonymous_user ~stable_id ~app_version ~auth_method ~brand_name
    ~window_type ~system_name ~system_version ~locale =
  J.obj
    [ ("userID", J.str ("ua-" ^ stable_id));
      ( "customIDs",
        J.obj
          [ ("stableID", J.str stable_id);
            ("source_surface_stable_id", J.str stable_id) ] );
      ("appVersion", J.str app_version);
      ( "custom",
        J.obj
          [ ("auth_method", J.str auth_method);
            ("auth_status", J.str "logged_out");
            ("brand_name", J.str brand_name);
            ("codex_window_type", J.str window_type);
            ("systemName", J.str system_name);
            ("systemVersion", J.str system_version) ] );
      ( "locale",
        Option.fold ~none:J.null ~some:J.str locale ) ]

(* Bootstrap parse: { user: { ...identity, statsigEnvironment } }. *)
let statsig_bootstrap_parse text =
  match J.of_string text with
  | Error _ -> None
  | Ok json -> (
      match J.get "user" json with
      | Some (J.Obj fields) ->
          let environment = List.assoc_opt "statsigEnvironment" fields in
          let tier =
            Option.bind environment (fun env -> J.get_string "tier" env)
          in
          Some (J.obj fields, environment, tier)
      | _ -> None)

(* finish(): only the last owner flushes; closing the watch
   channel stops the worker and triggers the SDK flush. *)
let statsig_finish ~is_last_owner = is_last_owner

(* ================================================================== *)
(* 2. Cloud config (cloud-config/src/*.rs)                             *)
(* ================================================================== *)

type cloud_fragment = {
  fragment_id : string;
  fragment_name : string;
  fragment_contents : string;
}

type cloud_config_bundle = {
  bundle_config : cloud_fragment list;
  bundle_requirements : cloud_fragment list;
}

let bundle_empty bundle =
  bundle.bundle_config = [] && bundle.bundle_requirements = []

(* optional_bundle: empty bundle is None. *)
let optional_bundle bundle =
  if bundle_empty bundle then None else Some bundle

(* backend bundle_from_response: double flatten of
   config_toml/requirements_toml enterprise_managed, default
   empty, fragment fields carried verbatim. *)
let bundle_from_response ~config_toml ~requirements_toml =
  let fragments = function
    | Some (Some list) -> list
    | _ -> []
  in
  { bundle_config = fragments config_toml;
    bundle_requirements = fragments requirements_toml }

(* policy_base_url defaults, fedramp gov host. *)
let cloud_policy_base_url configured fedramp =
  Option.value configured
    ~default:
      (if fedramp then "https://gov.chatgpt.com/backend-api/"
       else "https://chatgpt.com/backend-api/")

(* configured_discovery_url: requirements chatgpt_base_url
   wins; managed route disables device override; otherwise
   first high-to-low layer outside packaged/enterprise with
   a string chatgpt_base_url. *)
type config_layer_kind =
  | Layer_packaged_defaults
  | Layer_enterprise_managed
  | Layer_other

let configured_discovery_url ~required_url ~manages_route ~layers =
  match required_url with
  | Some url -> Some url
  | None ->
      if manages_route then None
      else
        List.find_map
          (fun (kind, url) ->
            match kind with
            | Layer_packaged_defaults | Layer_enterprise_managed -> None
            | Layer_other -> url)
          layers

(* BundleRequestError classification from backend errors. *)
type bundle_request_error =
  | Bundle_policy of string
  | Bundle_fatal of {
      fatal_code : string;
      fatal_status : int option;
      fatal_message : string;
      fatal_metric_reason : string option;
    }
  | Bundle_retryable_request of int option
  | Bundle_retryable_auth_recovery of int option
  | Bundle_unauthorized of { status : int option; message : string }

let bundle_auth_failure status message metric_reason =
  Bundle_fatal
    { fatal_code = "auth";
      fatal_status = status;
      fatal_message = message;
      fatal_metric_reason = metric_reason }

let bundle_request_error_of_backend ~policy ~unauthorized ~status =
  match policy with
  | Some denied -> Bundle_policy denied
  | None ->
      if unauthorized then
        Bundle_unauthorized
          { status;
            message = "Managed configuration sign-in is required" }
      else Bundle_retryable_request status

let bundle_retryable_status = function
  | Bundle_retryable_request status
  | Bundle_retryable_auth_recovery status ->
      status
  | _ -> None

(* metrics.rs shapes. *)
let cloud_bundle_shape_tag bundle =
  match bundle with
  | None -> "none"
  | Some bundle ->
      let sources =
        (if bundle.bundle_config <> [] then [ "enterprise_config" ] else [])
        @ if bundle.bundle_requirements <> [] then
            [ "enterprise_requirements" ]
          else []
      in
      if sources = [] then "empty"
      else String.concat "," (List.sort String.compare sources)

let cloud_status_code_tag = function
  | Some status -> string_of_int status
  | None -> "none"

let cloud_fetch_attempt_metric ~trigger ~attempt ~outcome ~status =
  ( "codex.cloud_config_bundle.fetch_attempt",
    [ ("trigger", trigger);
      ("attempt", string_of_int attempt);
      ("outcome", outcome);
      ("status_code", cloud_status_code_tag status) ] )

let cloud_fetch_final_metric ~trigger ~outcome ~reason ~attempt_count
    ~status ~bundle =
  ( "codex.cloud_config_bundle.fetch_final",
    [ ("trigger", trigger);
      ("outcome", outcome);
      ("reason", reason);
      ("attempt_count", string_of_int attempt_count);
      ("status_code", cloud_status_code_tag status);
      ("bundle_shape", cloud_bundle_shape_tag bundle) ] )

let cloud_load_metric ~trigger ~outcome ~bundle =
  ( "codex.cloud_config_bundle.load",
    [ ("trigger", trigger);
      ("outcome", outcome);
      ("bundle_shape", cloud_bundle_shape_tag bundle) ] )

(* validation.rs verdict order: TOML layers, compose
   requirements, validate model providers. *)
type bundle_validation =
  | Bundle_valid
  | Bundle_invalid_toml
  | Bundle_invalid_requirements of string
  | Bundle_invalid_providers

let validate_bundle_verdict ~toml_ok ~compose ~providers_ok =
  if not toml_ok then
    Error ("invalid_bundle", "invalid cloud config bundle: invalid TOML")
  else
    match compose with
    | Error message -> Error ("invalid_bundle", message)
    | Ok () ->
        if providers_ok then Ok ()
        else
          Error
            ( "invalid_bundle",
              "invalid cloud config bundle: invalid model provider \
               configuration" )

(* cache.rs signed cache. Embedded key copied 1:1; the value
   lives only here in code. *)
let cloud_cache_version = 1
let cloud_cache_filename = "cloud-config-bundle-cache.json"
let cloud_cache_ttl_seconds = 60 * 60
let cloud_cache_write_hmac_key =
  "codex-cloud-config-bundle-cache-v1-6160ae70-bcfd-4ca8-a99b-40f73b3b072e"

let cloud_cache_read_hmac_keys = [ cloud_cache_write_hmac_key ]

let cloud_cache_path codex_home = Connector_runtime.join_path codex_home cloud_cache_filename

let cloud_cache_path_for_source codex_home namespace =
  Connector_runtime.join_path codex_home ("managed-config-" ^ namespace ^ ".json")

let cloud_sign_cache_payload payload_bytes =
  base64_encode (hmac_sha256 ~key:cloud_cache_write_hmac_key payload_bytes)

let cloud_verify_cache_signature payload_bytes signature =
  match base64_decode signature with
  | None -> false
  | Some signature_bytes ->
      List.exists
        (fun key ->
          hmac_sha256 ~key payload_bytes = signature_bytes)
        cloud_cache_read_hmac_keys

type cache_load_status =
  | Cache_auth_identity_incomplete
  | Cache_file_not_found
  | Cache_read_failed of string
  | Cache_parse_failed of string
  | Cache_signature_invalid
  | Cache_identity_incomplete
  | Cache_identity_mismatch
  | Cache_version_unsupported of int
  | Cache_expired
  | Cache_invalid_bundle

let cache_load_status_message = function
  | Cache_auth_identity_incomplete ->
      "Skipping cloud config bundle cache read because auth identity is \
       incomplete."
  | Cache_file_not_found -> "Cloud config bundle cache file not found."
  | Cache_read_failed err ->
      "Failed to read cloud config bundle cache: " ^ err ^ "."
  | Cache_parse_failed err ->
      "Failed to parse cloud config bundle cache: " ^ err ^ "."
  | Cache_signature_invalid ->
      "Cloud config bundle cache failed signature verification."
  | Cache_identity_incomplete ->
      "Ignoring cloud config bundle cache because cached identity is \
       incomplete."
  | Cache_identity_mismatch ->
      "Ignoring cloud config bundle cache for different auth identity."
  | Cache_version_unsupported version ->
      Printf.sprintf
        "Ignoring cloud config bundle cache with unsupported version %d."
        version
  | Cache_expired -> "Cloud config bundle cache expired."
  | Cache_invalid_bundle ->
      "Ignoring cloud config bundle cache because the cached bundle is \
       invalid."

(* log_load_status: not-found silent; read/parse/signature
   warn; everything else info. *)
type cache_log_level = Cache_log_silent | Cache_log_warn | Cache_log_info

let cache_log_level = function
  | Cache_file_not_found -> Cache_log_silent
  | Cache_read_failed _ | Cache_parse_failed _ | Cache_signature_invalid ->
      Cache_log_warn
  | _ -> Cache_log_info

(* Cache load gate order: caller identity, read, parse,
   payload serialize, signature, version, cached identity
   present, identity match, expiry (expires_at <= now). *)
type cache_payload_view = {
  payload_version : int;
  payload_user_id : string option;
  payload_account_id : string option;
  payload_expires_at : float;
}

let cloud_cache_load_verdict ~user_id ~account_id ~file ~now =
  match (user_id, account_id) with
  | None, _ | _, None -> Error Cache_auth_identity_incomplete
  | Some user_id, Some account_id -> (
      match file with
      | Error status -> Error status
      | Ok (payload, signature_ok) ->
          if not signature_ok then Error Cache_signature_invalid
          else if payload.payload_version <> cloud_cache_version then
            Error (Cache_version_unsupported payload.payload_version)
          else
            match (payload.payload_user_id, payload.payload_account_id) with
            | None, _ | _, None -> Error Cache_identity_incomplete
            | Some cached_user, Some cached_account ->
                if cached_user <> user_id || cached_account <> account_id
                then Error Cache_identity_mismatch
                else if payload.payload_expires_at <= now then
                  Error Cache_expired
                else Ok payload)

(* Signed payload JSON shape + expiry = cached_at + TTL. *)
let cloud_cache_payload_json ~cached_at_rfc3339 ~expires_at_rfc3339 ~user_id
    ~account_id ~bundle_json =
  J.obj
    [ ("version", J.int cloud_cache_version);
      ("cached_at", J.str cached_at_rfc3339);
      ("expires_at", J.str expires_at_rfc3339);
      ("chatgpt_user_id", Option.fold ~none:J.null ~some:J.str user_id);
      ("account_id", Option.fold ~none:J.null ~some:J.str account_id);
      ("bundle", bundle_json) ]

let cloud_cache_file_json payload_json =
  let payload_bytes = J.to_string payload_json in
  J.obj
    [ ("signed_payload", payload_json);
      ("signature", J.str (cloud_sign_cache_payload payload_bytes)) ]

(* chatgpt.rs eligibility: backend auth + business/education
   like or Enterprise/Sci/SciPlus. *)
let plan_is_business_like plan =
  List.mem plan
    [ "business"; "ent26"; "hc_consumption"; "law"; "finserv";
      "enterprise_cbp_automation"; "enterprise_cbp_usage_based" ]

let plan_is_education_like plan = List.mem plan [ "edu"; "edu_plus"; "edu_pro" ]

let plan_requires_managed_config plan =
  plan_is_business_like plan || plan_is_education_like plan
  || List.mem plan [ "enterprise"; "sci"; "sci_plus" ]

let managed_config_eligible ~uses_codex_backend ~plan =
  uses_codex_backend
  && Option.fold ~none:false ~some:plan_requires_managed_config plan

let cloud_auth_recovery_failed_message =
  "Your authentication session could not be refreshed automatically. \
   Please log out and sign in again."

(* ChatGptSource recover_auth verdicts. *)
type chatgpt_recovery =
  | Recovery_unavailable
  | Recovery_refreshed of bool (* auth still present *)
  | Recovery_transient
  | Recovery_permanent of string
  | Recovery_policy of string

let chatgpt_recover_verdict ~status = function
  | Recovery_unavailable ->
      Error
        (bundle_auth_failure status cloud_auth_recovery_failed_message
           (Some "auth_recovery_unavailable"))
  | Recovery_refreshed true -> Ok true
  | Recovery_refreshed false ->
      Error
        (bundle_auth_failure status cloud_auth_recovery_failed_message
           (Some "auth_recovery_missing_auth"))
  | Recovery_transient -> Error (Bundle_retryable_auth_recovery status)
  | Recovery_permanent message ->
      Error
        (bundle_auth_failure status message
           (Some "auth_recovery_unrecoverable"))
  | Recovery_policy message ->
      Error (bundle_auth_failure status message None)

(* service.rs constants and retry orchestration. *)
let cloud_bundle_timeout_seconds = 20
let cloud_bundle_max_attempts = 5
let cloud_bundle_cache_refresh_interval_seconds = 15 * 60
let cloud_bundle_timeout_retry_interval_seconds = 5

let cloud_bundle_load_failed_message =
  "Failed to load cloud config bundle (workspace-managed policies)."

(* fetch_with_auth_recovery: unauthorized loops through
   recover_auth with an incrementing recovery_attempt until
   recovery returns false (original result) or errors. *)
let cloud_fetch_with_auth_recovery ~fetch ~recover ~on_unauthorized =
  let rec loop recovery_attempt =
    match fetch () with
    | Error (Bundle_unauthorized { status; _ }) as result ->
        on_unauthorized status;
        (match recover status recovery_attempt with
         | Error _ as e -> e
         | Ok false -> result
         | Ok true -> loop (recovery_attempt + 1))
    | other -> other
  in
  loop 0

(* fetch_remote_bundle_and_update_cache_with_retries step
   machine over injected fetch/validate/cache/sleep. Metric
   events are returned in emission order. Backoff is the
   async-utils backoff(attempt) shape: recorded, not slept,
   when [sleep] is a recorder. *)
type cloud_fetch_outcome =
  | Cloud_fetched of cloud_config_bundle option
  | Cloud_fetch_failed of {
      code : string;
      status : int option;
      message : string;
    }

let cloud_fetch_with_retries ~trigger ~fetch ~validate ~cache ~sleep
    ~backoff_seconds =
  let metrics = ref [] in
  let emit metric = metrics := metric :: !metrics in
  let rec attempt_loop attempt last_status =
    if attempt > cloud_bundle_max_attempts then (
      emit
        (cloud_fetch_final_metric ~trigger ~outcome:"error"
           ~reason:"request_retry_exhausted"
           ~attempt_count:cloud_bundle_max_attempts ~status:last_status
           ~bundle:None);
      ( Cloud_fetch_failed
          { code = "request_failed";
            status = last_status;
            message = cloud_bundle_load_failed_message },
        List.rev !metrics ))
    else
      match fetch attempt with
      | Ok bundle ->
          emit
            (cloud_fetch_attempt_metric ~trigger ~attempt
               ~outcome:"success" ~status:None);
          (match validate bundle with
           | Error (code, message) ->
               emit
                 (cloud_fetch_final_metric ~trigger ~outcome:"error"
                    ~reason:"invalid_bundle" ~attempt_count:attempt
                    ~status:None ~bundle:None);
               ( Cloud_fetch_failed { code; status = None; message },
                 List.rev !metrics )
           | Ok () ->
               cache bundle;
               emit
                 (cloud_fetch_final_metric ~trigger ~outcome:"success"
                    ~reason:"none" ~attempt_count:attempt ~status:None
                    ~bundle:(Some bundle));
               (Cloud_fetched (optional_bundle bundle), List.rev !metrics))
      | Error (Bundle_policy denied) ->
          ( Cloud_fetch_failed
              { code = "request_failed"; status = None; message = denied },
            List.rev !metrics )
      | Error
          ((Bundle_retryable_request _ | Bundle_retryable_auth_recovery _)
           as error) ->
          let status = bundle_retryable_status error in
          (match error with
           | Bundle_retryable_request _ ->
               emit
                 (cloud_fetch_attempt_metric ~trigger ~attempt
                    ~outcome:"error" ~status)
           | _ -> ());
          if attempt < cloud_bundle_max_attempts then (
            sleep (backoff_seconds attempt);
            attempt_loop (attempt + 1) status)
          else attempt_loop (attempt + 1) status
      | Error (Bundle_fatal { fatal_code; fatal_status; fatal_message;
                              fatal_metric_reason }) ->
          (match fatal_metric_reason with
           | Some reason ->
               emit
                 (cloud_fetch_final_metric ~trigger ~outcome:"error" ~reason
                    ~attempt_count:attempt ~status:fatal_status ~bundle:None)
           | None -> ());
          ( Cloud_fetch_failed
              { code = fatal_code;
                status = fatal_status;
                message = fatal_message },
            List.rev !metrics )
      | Error (Bundle_unauthorized { status; message }) ->
          emit
            (cloud_fetch_final_metric ~trigger ~outcome:"error"
               ~reason:"auth" ~attempt_count:attempt ~status ~bundle:None);
          ( Cloud_fetch_failed { code = "auth"; status; message },
            List.rev !metrics )
  in
  attempt_loop 1 None

(* Startup timeout wording (log vs error differ in case). *)
let cloud_startup_timeout_log timeout_seconds =
  Printf.sprintf "Timed out waiting for cloud config bundle after %ds"
    timeout_seconds

let cloud_startup_timeout_error timeout_seconds =
  Printf.sprintf "timed out waiting for cloud config bundle after %ds"
    timeout_seconds

(* load_startup_bundle: no auth -> Ok None; cache hit (valid)
   returns without fetching; invalid cached bundle is a miss. *)
type cloud_startup_decision =
  | Startup_no_auth
  | Startup_cache_hit of cloud_config_bundle option
  | Startup_fetch_remote

let cloud_startup_decision ~has_auth ~cache_enabled ~cached =
  if not has_auth then Startup_no_auth
  else if not cache_enabled then Startup_fetch_remote
  else
    match cached with
    | Some bundle -> Startup_cache_hit (optional_bundle bundle)
    | None -> Startup_fetch_remote

(* Background refresh: interval shrinks to 5s while the
   latest bundle is a startup Timeout error; refresh_once
   stops (false) only when auth is absent. *)
let cloud_refresh_interval ~latest_is_timeout =
  if latest_is_timeout then cloud_bundle_timeout_retry_interval_seconds
  else cloud_bundle_cache_refresh_interval_seconds

let cloud_refresh_timeout_message = "timed out refreshing cloud config bundle"

(* publish_refresh_result: Ok replaces snapshot+binding;
   Err only replaces an already-Err bundle (binding cleared),
   never a good one. *)
type cloud_snapshot_state =
  | Snapshot_ok of cloud_config_bundle option
  | Snapshot_err of string

let cloud_publish_refresh_result current result =
  match result with
  | Ok bundle -> Snapshot_ok bundle
  | Error message -> (
      match current with
      | Snapshot_ok _ -> current
      | Snapshot_err _ -> Snapshot_err message)

(* load_for_login: cache reads/writes disabled for the fetch;
   publish_cache runs only when cache was enabled, auth
   exists, and the policy observes a revision. *)
let cloud_login_publish_cache ~cache_enabled ~has_auth ~has_revision =
  cache_enabled && has_auth && has_revision

(* discovery.rs resolve_oauth verdicts. *)
let oauth_discovery_timeout_seconds = 5

type oauth_configured =
  | Oauth_explicit
  | Oauth_discover of {
      client_id : string option;
      device_authorization_url : string option;
      scopes : string list option;
    }
  | Oauth_unconfigured

type oauth_discovery_metadata = {
  authorization_endpoint : string;
  token_endpoint : string;
  device_authorization_endpoint : (string option, string) result;
  resource_scopes : string list;
}

type oauth_resolved = {
  resolved_authorization_url : string;
  resolved_token_url : string;
  resolved_device_authorization_url : string option;
  resolved_client_id : string;
  resolved_scopes : string list;
}

let resolve_oauth_verdict ~configured ~metadata =
  match configured with
  | Oauth_explicit -> Ok `Explicit
  | Oauth_discover _ | Oauth_unconfigured -> (
      match metadata with
      | None ->
          if configured <> Oauth_unconfigured then
            Error
              "OAuth metadata unavailable; publish discovery metadata or \
               set authorization_url and token_url"
          else Ok `None
      | Some metadata ->
          let client_id, device_override, scopes_override =
            match configured with
            | Oauth_discover { client_id; device_authorization_url; scopes } ->
                (client_id, device_authorization_url, scopes)
            | _ -> (None, None, None)
          in
          (match client_id with
           | None ->
               Error
                 "OAuth discovery requires a client ID. Set \
                  gateway.auth.client_id or \
                  config_server.oauth.client_id in requirements.toml."
           | Some client_id -> (
               let device =
                 match device_override with
                 | Some url -> Ok (Some url)
                 | None -> metadata.device_authorization_endpoint
               in
               match device with
               | Error _ ->
                   Error "OAuth discovery device endpoint is invalid"
               | Ok device_authorization_url ->
                   Ok
                     (`Resolved
                        { resolved_authorization_url =
                            metadata.authorization_endpoint;
                          resolved_token_url = metadata.token_endpoint;
                          resolved_device_authorization_url =
                            device_authorization_url;
                          resolved_client_id = client_id;
                          resolved_scopes =
                            Option.value scopes_override
                              ~default:metadata.resource_scopes }))))

(* resolve_config_server previous-resolution reuse gate. *)
let config_server_resolution_reusable ~configured_equal ~policy_equal
    ~fallback_equal =
  configured_equal && policy_equal && fallback_equal

(* config_server.rs namespace: sha256 hex of JSON
   [config_bundle_url, credential_id|null]. *)
let config_server_cache_namespace ~config_bundle_url ~credential_id =
  let namespace_json =
    J.to_string
      (J.arr
         [ J.str config_bundle_url;
           Option.fold ~none:J.null ~some:J.str credential_id ])
  in
  Connector_runtime.sha256_hex namespace_json

(* ConfigServerSource identity: authorization id or
   "anonymous", paired with the namespace. *)
let config_server_identity ~authorization_id ~namespace =
  ( Some (Option.value authorization_id ~default:"anonymous"),
    Some namespace )

(* recover_auth gate: only 401, only first attempt, then the
   session's reject_credentials verdict. *)
let config_server_recover ~has_session ~status ~recovery_attempt
    ~reject_credentials =
  if not has_session then false
  else if status <> Some 401 || recovery_attempt <> 0 then false
  else reject_credentials

(* auth_request_error classification. *)
let config_server_auth_request_error ~is_oauth_session_error ~io_kind
    ~recovering =
  if
    is_oauth_session_error
    || List.mem io_kind [ "permission_denied"; "invalid_input"; "invalid_data" ]
  then
    Bundle_fatal
      { fatal_code = "auth";
        fatal_status = None;
        fatal_message = "Could not authenticate with the configuration server";
        fatal_metric_reason = Some "auth" }
  else if recovering then Bundle_retryable_auth_recovery (Some 401)
  else Bundle_retryable_request None

let config_server_login_required_message =
  "Sign in to the configuration server to load your organization's settings"

let config_server_auth_failure_message =
  "Could not authenticate with the configuration server"

(* Anonymous (Git) loader rejects protected logins. *)
let anonymous_config_server_verdict ~has_oauth =
  if has_oauth then
    Error "Git cannot verify Codex workspace policy using a protected login"
  else Ok ()

(* Loader-after-failure: first read surfaces the startup
   error, later reads retry discovery until a loader installs. *)
type config_server_loader_state = {
  mutable initial_error : string option;
  mutable installed : bool;
}

let config_server_loader_read state ~retry =
  match state.initial_error with
  | Some error ->
      state.initial_error <- None;
      Error error
  | None ->
      if state.installed then Ok `Installed
      else
        match retry () with
        | Ok () ->
            state.installed <- true;
            Ok `Installed
        | Error error -> Error error

(* bundle_loader.rs messages and gates. *)
let config_server_login_failure_message =
  "Config server sign-in failed. Check config_server.oauth and the \
   credential store."

let config_server_sign_in_message url =
  "To sign in to the config server, open " ^ url

let config_server_device_code_message ~verification_uri ~user_code =
  config_server_sign_in_message verification_uri
  ^ " and enter code " ^ user_code ^ "."

let config_server_device_sign_in_gate ~has_device_authorization_url =
  if has_device_authorization_url then Ok ()
  else
    Error "Device sign-in requires config_server.oauth.device_authorization_url"

(* saved_account_config_bundle_loader verdicts. *)
let saved_account_bundle_verdict ~eligible ~fetch =
  if not eligible then Ok None
  else
    match fetch with
    | `Timeout ->
        Error ("timeout", "Saved account policy request timed out")
    | `Failed ->
        Error ("request_failed", "Could not read the saved account's policy")
    | `Bundle bundle -> Ok (Some bundle)

(* managed_config_bundle_loader_for_auth skip rule: only a
   known non-Unknown plan that does not require managed
   config skips the lookup. *)
let managed_loader_for_auth_skips ~plan =
  match plan with
  | Some plan -> plan <> "unknown" && not (plan_requires_managed_config plan)
  | None -> false

let managed_loader_missing_account_message = "missing ChatGPT account ID"
let managed_loader_timeout_message = "timed out loading ChatGPT account policy"
let managed_loader_failed_message = "could not load ChatGPT account policy"

(* ================================================================== *)
(* 3. Realtime WebRTC helper (realtime-webrtc/src/*.rs)                *)
(* ================================================================== *)

let voice_max_frame_bytes = 128 * 1024
let voice_sdp_max_bytes = 64 * 1024
let voice_protocol_version = 1

(* SessionDescription bound + redacted Debug. *)
let session_description_create sdp =
  if sdp = "" || String.length sdp > voice_sdp_max_bytes then
    Error "invalid voice session description length"
  else Ok sdp

let session_description_debug = "SessionDescription([REDACTED])"
let started_session_debug = "StartedRealtimeWebrtcSession { offer_sdp: [REDACTED] }"

(* CallBootstrap event JSON, exact shape/order. *)
let call_bootstrap_event ~thread_id ~model =
  J.to_string
    (J.obj
       [ ("type", J.str "application.event");
         ( "event",
           J.obj
             [ ("type", J.str "application.call.bootstrap");
               ( "app",
                 J.obj
                   [ ("product", J.str "codex"); ("model", J.str model) ] );
               ("app_prewarm", J.obj [ ("thread_id", J.str thread_id) ]) ] )
       ])

let call_bootstrap_debug = "CallBootstrap { .. }"

(* RUNTIME_ENVIRONMENT (Linux arm: /dev/null). *)
let voice_runtime_environment =
  [ ("GST_PLUGIN_PATH", "");
    ("GST_PLUGIN_PATH_1_0", "");
    ("GST_PLUGIN_SYSTEM_PATH", "");
    ("GST_PLUGIN_SYSTEM_PATH_1_0", "");
    ("GST_REGISTRY", "/dev/null");
    ("GST_REGISTRY_UPDATE", "no");
    ("GST_REGISTRY_FORK", "no") ]

type audio_controls = { microphone_muted : bool; speaker_suppressed : bool }

type audio_state = { microphone_peak : int; speaker_peak : int }

type audio_device = {
  device_name : string;
  device_channels : int;
  device_is_default : bool;
}

type voice_message =
  | Msg_hello of { protocol : int; build_commit : string }
  | Msg_ready
  | Msg_initialize_runtime
  | Msg_runtime_ready
  | Msg_claim_voice of string
  | Msg_voice_claimed
  | Msg_start_transport
  | Msg_offer of string
  | Msg_apply_answer of string * (string * string) option
  | Msg_transport_ready
  | Msg_transport_timed_out
  | Msg_list_devices of string (* "input" | "output" *)
  | Msg_device_list of audio_device list
  | Msg_open_devices of {
      microphone : string option;
      speaker : string option;
      channel : int list option;
    }
  | Msg_devices_opened
  | Msg_set_audio_controls of audio_controls
  | Msg_audio_controls_applied
  | Msg_inspect_audio
  | Msg_audio_state of audio_state
  | Msg_close
  | Msg_closed

(* Message serde: tag "type", camelCase variants/fields,
   deny_unknown_fields. *)
let voice_message_to_json = function
  | Msg_hello { protocol; build_commit } ->
      J.obj
        [ ("type", J.str "hello");
          ("protocol", J.int protocol);
          ("buildCommit", J.str build_commit) ]
  | Msg_ready -> J.obj [ ("type", J.str "ready") ]
  | Msg_initialize_runtime -> J.obj [ ("type", J.str "initializeRuntime") ]
  | Msg_runtime_ready -> J.obj [ ("type", J.str "runtimeReady") ]
  | Msg_claim_voice lock_path ->
      J.obj [ ("type", J.str "claimVoice"); ("lockPath", J.str lock_path) ]
  | Msg_voice_claimed -> J.obj [ ("type", J.str "voiceClaimed") ]
  | Msg_start_transport -> J.obj [ ("type", J.str "startTransport") ]
  | Msg_offer sdp ->
      J.obj [ ("type", J.str "offer"); ("sdp", J.str sdp) ]
  | Msg_apply_answer (sdp, bootstrap) ->
      J.obj
        ([ ("type", J.str "applyAnswer"); ("sdp", J.str sdp) ]
         @ (match bootstrap with
            | None -> []
            | Some (thread_id, model) ->
                [ ( "bootstrap",
                    J.obj
                      [ ("thread_id", J.str thread_id);
                        ("model", J.str model) ] ) ]))
  | Msg_transport_ready -> J.obj [ ("type", J.str "transportReady") ]
  | Msg_transport_timed_out ->
      J.obj [ ("type", J.str "transportTimedOut") ]
  | Msg_list_devices kind ->
      J.obj [ ("type", J.str "listDevices"); ("kind", J.str kind) ]
  | Msg_device_list devices ->
      J.obj
        [ ("type", J.str "deviceList");
          ( "devices",
            J.arr
              (List.map
                 (fun device ->
                   J.obj
                     [ ("name", J.str device.device_name);
                       ("channels", J.int device.device_channels);
                       ("isDefault", J.bool device.device_is_default) ])
                 devices) ) ]
  | Msg_open_devices { microphone; speaker; channel } ->
      J.obj
        [ ("type", J.str "openDevices");
          ( "selection",
            J.obj
              [ ( "microphone",
                  Option.fold ~none:J.null ~some:J.str microphone );
                ("speaker", Option.fold ~none:J.null ~some:J.str speaker);
                ( "channel",
                  Option.fold ~none:J.null
                    ~some:(fun channels ->
                      J.arr (List.map J.int channels))
                    channel ) ] ) ]
  | Msg_devices_opened -> J.obj [ ("type", J.str "devicesOpened") ]
  | Msg_set_audio_controls controls ->
      J.obj
        [ ("type", J.str "setAudioControls");
          ( "controls",
            J.obj
              [ ("microphoneMuted", J.bool controls.microphone_muted);
                ("speakerSuppressed", J.bool controls.speaker_suppressed) ] )
        ]
  | Msg_audio_controls_applied ->
      J.obj [ ("type", J.str "audioControlsApplied") ]
  | Msg_inspect_audio -> J.obj [ ("type", J.str "inspectAudio") ]
  | Msg_audio_state state ->
      J.obj
        [ ("type", J.str "audioState");
          ( "state",
            J.obj
              [ ("microphonePeak", J.int state.microphone_peak);
                ("speakerPeak", J.int state.speaker_peak) ] ) ]
  | Msg_close -> J.obj [ ("type", J.str "close") ]
  | Msg_closed -> J.obj [ ("type", J.str "closed") ]

let voice_message_of_json json =
  let fields =
    match json with J.Obj fields -> fields | _ -> []
  in
  let keys = List.map fst fields in
  let only allowed = List.for_all (fun k -> List.mem k allowed) keys in
  match J.get_string "type" json with
  | Some "hello" when only [ "type"; "protocol"; "buildCommit" ] -> (
      match (J.get_int "protocol" json, J.get_string "buildCommit" json) with
      | Some protocol, Some build_commit ->
          Some (Msg_hello { protocol; build_commit })
      | _ -> None)
  | Some "ready" when only [ "type" ] -> Some Msg_ready
  | Some "initializeRuntime" when only [ "type" ] ->
      Some Msg_initialize_runtime
  | Some "runtimeReady" when only [ "type" ] -> Some Msg_runtime_ready
  | Some "claimVoice" when only [ "type"; "lockPath" ] ->
      Option.map
        (fun lock_path -> Msg_claim_voice lock_path)
        (J.get_string "lockPath" json)
  | Some "voiceClaimed" when only [ "type" ] -> Some Msg_voice_claimed
  | Some "startTransport" when only [ "type" ] -> Some Msg_start_transport
  | Some "offer" when only [ "type"; "sdp" ] ->
      Option.bind (J.get_string "sdp" json) (fun sdp ->
          match session_description_create sdp with
          | Ok sdp -> Some (Msg_offer sdp)
          | Error _ -> None)
  | Some "applyAnswer" when only [ "type"; "sdp"; "bootstrap" ] ->
      Option.bind (J.get_string "sdp" json) (fun sdp ->
          match session_description_create sdp with
          | Error _ -> None
          | Ok sdp ->
              let bootstrap =
                Option.bind (J.get "bootstrap" json) (fun bootstrap ->
                    match
                      ( J.get_string "thread_id" bootstrap,
                        J.get_string "model" bootstrap )
                    with
                    | Some thread_id, Some model -> Some (thread_id, model)
                    | _ -> None)
              in
              if J.get "bootstrap" json <> None && bootstrap = None then None
              else Some (Msg_apply_answer (sdp, bootstrap)))
  | Some "transportReady" when only [ "type" ] -> Some Msg_transport_ready
  | Some "transportTimedOut" when only [ "type" ] ->
      Some Msg_transport_timed_out
  | Some "listDevices" when only [ "type"; "kind" ] -> (
      match J.get_string "kind" json with
      | Some ("input" as kind) | Some ("output" as kind) ->
          Some (Msg_list_devices kind)
      | _ -> None)
  | Some "deviceList" when only [ "type"; "devices" ] -> (
      match J.get_list "devices" json with
      | Some devices ->
          let parsed =
            List.filter_map
              (fun device ->
                match
                  ( J.get_string "name" device,
                    J.get_int "channels" device,
                    J.get_bool "isDefault" device )
                with
                | Some name, Some channels, Some is_default ->
                    Some
                      { device_name = name;
                        device_channels = channels;
                        device_is_default = is_default }
                | _ -> None)
              devices
          in
          if List.length parsed = List.length devices then
            Some (Msg_device_list parsed)
          else None
      | None -> None)
  | Some "openDevices" when only [ "type"; "selection" ] -> (
      match J.get "selection" json with
      | Some selection ->
          Some
            (Msg_open_devices
               { microphone = J.get_string "microphone" selection;
                 speaker = J.get_string "speaker" selection;
                 channel =
                   Option.map
                     (List.filter_map (function
                       | J.Num n -> int_of_string_opt n
                       | _ -> None))
                     (J.get_list "channel" selection) })
      | None -> None)
  | Some "devicesOpened" when only [ "type" ] -> Some Msg_devices_opened
  | Some "setAudioControls" when only [ "type"; "controls" ] -> (
      match J.get "controls" json with
      | Some controls -> (
          match
            ( J.get_bool "microphoneMuted" controls,
              J.get_bool "speakerSuppressed" controls )
          with
          | Some microphone_muted, Some speaker_suppressed ->
              Some
                (Msg_set_audio_controls
                   { microphone_muted; speaker_suppressed })
          | _ -> None)
      | None -> None)
  | Some "audioControlsApplied" when only [ "type" ] ->
      Some Msg_audio_controls_applied
  | Some "inspectAudio" when only [ "type" ] -> Some Msg_inspect_audio
  | Some "audioState" when only [ "type"; "state" ] -> (
      match J.get "state" json with
      | Some state -> (
          match
            ( J.get_int "microphonePeak" state,
              J.get_int "speakerPeak" state )
          with
          | Some microphone_peak, Some speaker_peak ->
              Some (Msg_audio_state { microphone_peak; speaker_peak })
          | _ -> None)
      | None -> None)
  | Some "close" when only [ "type" ] -> Some Msg_close
  | Some "closed" when only [ "type" ] -> Some Msg_closed
  | _ -> None

(* encode_frame: u32 BE length + JSON, payload bound. *)
let voice_encode_frame message =
  let payload = J.to_string (voice_message_to_json message) in
  if String.length payload > voice_max_frame_bytes then
    Error "voice frame exceeds limit"
  else
    let len = String.length payload in
    let header =
      String.init 4 (fun i ->
          Char.chr ((len lsr (24 - (8 * i))) land 0xff))
    in
    Ok (header ^ payload)

(* decode_frame: short header -> None (need more); length
   over bound or trailing bytes -> invalid length; payload
   parse failure -> invalid frame. *)
let voice_decode_frame frame =
  if String.length frame < 4 then Ok None
  else
    let length =
      (Char.code frame.[0] lsl 24)
      lor (Char.code frame.[1] lsl 16)
      lor (Char.code frame.[2] lsl 8)
      lor Char.code frame.[3]
    in
    if length > voice_max_frame_bytes || String.length frame > length + 4
    then Error "invalid voice frame length"
    else if String.length frame < length + 4 then Ok None
    else
      let payload = String.sub frame 4 length in
      match J.of_string payload with
      | Error _ -> Error "invalid voice frame"
      | Ok json -> (
          match voice_message_of_json json with
          | Some message -> Ok (Some message)
          | None -> Error "invalid voice frame")

(* helper_exit.rs stage codes (34 and 38 unassigned). *)
let helper_exit_stages =
  [ (20, "control_read"); (21, "control_queue"); (22, "parent_gone");
    (23, "runtime"); (24, "transport"); (25, "open_devices");
    (26, "audio_ingress"); (27, "audio_service"); (28, "inspect_audio");
    (29, "audio_controls"); (30, "reply"); (31, "shutdown");
    (32, "control_sequence"); (33, "playout"); (35, "render");
    (36, "capture"); (37, "device"); (39, "send") ]

let helper_exit_stage_of_code code = List.assoc_opt code helper_exit_stages

(* message_reader.rs: chunks bounded 8192, non-empty; header
   validated before payload consumed; partial input retained
   across cancellation. State machine over fed chunks. *)
let voice_max_chunk_bytes = 8192

type voice_message_reader = {
  mutable reader_pending : string;
  mutable reader_frame : string;
}

let voice_reader_create () = { reader_pending = ""; reader_frame = "" }

let voice_reader_feed reader chunk =
  if chunk = "" || String.length chunk > voice_max_chunk_bytes then
    Error "invalid voice helper output chunk"
  else (
    reader.reader_pending <- reader.reader_pending ^ chunk;
    Ok ())

let voice_reader_next reader =
  let target =
    if String.length reader.reader_frame >= 4 then
      match voice_decode_frame reader.reader_frame with
      | Error _ as e -> e
      | Ok _ ->
          let length =
            (Char.code reader.reader_frame.[0] lsl 24)
            lor (Char.code reader.reader_frame.[1] lsl 16)
            lor (Char.code reader.reader_frame.[2] lsl 8)
            lor Char.code reader.reader_frame.[3]
          in
          Ok (length + 4)
    else Ok 4
  in
  match target with
  | Error _ as e -> e
  | Ok target ->
      let take =
        min (target - String.length reader.reader_frame)
          (String.length reader.reader_pending)
      in
      if take > 0 then (
        reader.reader_frame <-
          reader.reader_frame ^ String.sub reader.reader_pending 0 take;
        reader.reader_pending <-
          String.sub reader.reader_pending take
            (String.length reader.reader_pending - take));
      if String.length reader.reader_frame < target then Ok None
      else
        match voice_decode_frame reader.reader_frame with
        | Ok (Some message) ->
            reader.reader_frame <- "";
            Ok (Some message)
        | Ok None -> Ok None
        | Error _ as e -> e

let voice_reader_closed_error = "voice helper output closed"

(* linux_alsa.rs fixed plugin directories (x86_64 Linux). *)
let alsa_plugin_directories =
  [ "/usr/lib/x86_64-linux-gnu/alsa-lib"; "/usr/lib64/alsa-lib";
    "/usr/lib/alsa-lib" ]

let alsa_plugin_directory ~is_dir candidates =
  List.find_opt is_dir candidates

(* client.rs ConnectionError display + exchange deadlines. *)
type connection_error =
  | Voice_in_use
  | Negotiation_timed_out
  | Voice_failed
  | Helper_startup
  | Runtime_initialization
  | Voice_transport
  | Audio_devices
  | Audio_controls_error
  | Audio_session
  | Voice_shutdown

let connection_error_display = function
  | Voice_in_use ->
      "timed out waiting for voice in another terminal to stop. Try again."
  | Negotiation_timed_out -> "voice negotiation timed out"
  | Voice_failed -> "voice connection failed"
  | Helper_startup -> "voice helper could not start"
  | Runtime_initialization -> "voice audio runtime could not initialize"
  | Voice_transport -> "voice transport could not connect"
  | Audio_devices ->
      "voice audio devices could not open; check microphone and speaker setup"
  | Audio_controls_error -> "voice audio controls failed"
  | Audio_session -> "voice audio session stopped unexpectedly"
  | Voice_shutdown -> "voice helper could not shut down cleanly"

let voice_deadline_seconds = 5
let voice_runtime_initialization_deadline_seconds = 30
let voice_transport_deadline_seconds = 20
let voice_exit_grace_millis = 250

(* Exchange table: (request, expected reply, deadline secs). *)
let voice_exchange_plan = function
  | `Hello -> (Msg_ready, voice_runtime_initialization_deadline_seconds)
  | `Initialize_runtime ->
      (Msg_runtime_ready, voice_runtime_initialization_deadline_seconds)
  | `Open_devices -> (Msg_devices_opened, voice_deadline_seconds)
  | `Set_audio_controls ->
      (Msg_audio_controls_applied, voice_deadline_seconds)
  | `Close -> (Msg_closed, voice_deadline_seconds)

let voice_unexpected_response = "unexpected voice helper response"

(* apply_answer: TransportTimedOut terminates the helper,
   waits for exit, and is NegotiationTimedOut (not retryable);
   TransportReady is the only success. *)
let voice_apply_answer_verdict response =
  match response with
  | Msg_transport_ready -> Ok ()
  | Msg_transport_timed_out -> Error Negotiation_timed_out
  | _ -> Error Voice_failed

(* start_transport claim: elapsed claim is VoiceInUse. *)
let voice_claim_verdict = function
  | `Claimed -> Ok ()
  | `Elapsed -> Error Voice_in_use
  | `Other -> Error Voice_failed
  | `Failed message -> Error message

(* close(): exchange failure terminates; exit code must be 0;
   unavailable status is its own error. *)
let voice_close_verdict ~exchange_ok ~exit_code =
  match exit_code with
  | None -> Error "voice helper exit status unavailable"
  | Some code ->
      if not exchange_ok then Error voice_unexpected_response
      else if code <> 0 then Error "voice helper failed during shutdown"
      else Ok ()

(* child_environment allowlist (case-insensitive key match,
   original key kept) chained with RUNTIME_ENVIRONMENT. *)
let voice_child_env_allowlist =
  [ "SYSTEMROOT"; "WINDIR"; "HOME"; "USERPROFILE"; "LOCALAPPDATA";
    "APPDATA"; "TEMP"; "TMP"; "TMPDIR"; "XDG_RUNTIME_DIR"; "PULSE_SERVER";
    "PULSE_COOKIE"; "PIPEWIRE_REMOTE"; "DBUS_SESSION_BUS_ADDRESS";
    "HTTP_PROXY"; "HTTPS_PROXY"; "ALL_PROXY"; "NO_PROXY"; "SSL_CERT_FILE";
    "SSL_CERT_DIR"; "REQUESTS_CA_BUNDLE"; "CURL_CA_BUNDLE" ]

let voice_child_environment vars =
  List.filter
    (fun (key, _) ->
      List.mem (String.uppercase_ascii key) voice_child_env_allowlist)
    vars
  @ voice_runtime_environment

let voice_helper_relative_path = "codex-resources/voice/bin/codex-voice-host"
let voice_helper_inside_package_error =
  "voice helper must be inside the physical package"

(* session.rs waits and queue discipline. *)
let voice_startup_wait_seconds = 95
let voice_answer_wait_seconds = 40
let voice_command_channel_capacity = 8
let voice_poll_millis = 50
let voice_session_thread_name = "voice-session"
let voice_package_unavailable_error = "voice package unavailable"
let voice_startup_failed_error = "voice startup failed"
let voice_startup_cancelled_error = "voice startup cancelled"

(* package_has_runtime paths per OS (Linux arm last). *)
let voice_package_runtime_files os =
  match os with
  | "macos" -> ("bin/codex-voice-host", "lib/libgstreamer-1.0.0.dylib")
  | "windows" -> ("bin/codex-voice-host.exe", "bin/gstreamer-1.0-0.dll")
  | _ -> ("bin/codex-voice-host", "lib/libgstreamer-1.0.so.0")

let voice_is_supported ~os ~package_has_runtime =
  (os = "macos" || os = "linux" || os = "windows-msvc")
  && package_has_runtime

(* send(): saturation records Failed once, closes, bails;
   a privacy transition is never dropped silently. *)
let voice_send_verdict ~queued ~error_already_recorded =
  if queued then Ok ()
  else
    Error
      ( "voice control channel unavailable",
        if error_already_recorded then None
        else Some (Voice_failed, "Voice control channel unavailable.") )

(* run() command verdicts: answer only before connected,
   controls applied only once connected (queued snapshot is
   restored at startup), channel close shuts the host down. *)
type voice_run_command =
  | Run_answer
  | Run_controls
  | Run_channel_closed

let voice_run_verdict ~connected = function
  | Run_answer ->
      if connected then Error "voice answer already applied" else Ok `Startup
  | Run_controls -> Ok (if connected then `Apply else `Defer)
  | Run_channel_closed -> Ok `Close_host

(* startup_controls drain: at most capacity queued controls
   are discarded in favour of the locked snapshot; an Answer
   or disconnect in the queue is invalid; overflow errors. *)
let voice_startup_controls_verdict queued =
  let rec go count = function
    | [] -> Ok count
    | `Controls :: rest ->
        if count >= voice_command_channel_capacity then
          Error "voice startup controls overloaded"
        else go (count + 1) rest
    | (`Answer | `Disconnected) :: _ ->
        Error "voice startup control sequence invalid"
  in
  go 0 queued

(* report_failure kind classification; the original error is
   replaced by the stage error (no sensitive chain kept). *)
let voice_failure_kind = function
  | `Elapsed -> "timeout"
  | `Io "unexpected_eof" | `Io "broken_pipe" | `Io "connection_reset" ->
      "closed"
  | `Io "invalid_data" -> "protocol"
  | `Io _ -> "io"
  | `Other -> "other"

(* Peaks: fetch_max accumulation, take swaps to zero. *)
let voice_peak_accumulate current observed = max current observed

(* voice_call.rs claim order: open .call then .request, lock
   request first then call (poll 200ms, 5s budget ->
   VoiceInUse), unlock request, keep both descriptors open.
   takeover_requested: request lock contended = takeover. *)
let voice_lock_poll_millis = 200
let voice_claim_timeout_seconds = 5
let voice_lock_mode = 0o600

let voice_lock_paths media_path =
  let with_extension ext =
    match String.rindex_opt media_path '.' with
    | Some i
      when (match String.rindex_opt media_path '/' with
            | Some slash -> i > slash
            | None -> true) ->
        String.sub media_path 0 i ^ "." ^ ext
    | _ -> media_path ^ "." ^ ext
  in
  (with_extension "call", with_extension "request")

let open_voice_lock_verdict path =
  if path = "" || path.[0] <> '/' then
    Error "voice lock path must be absolute"
  else Ok voice_lock_mode

(* ================================================================== *)
(* 4. Headers helper / response debug / environment id                 *)
(* ================================================================== *)

let headers_helper_timeout_seconds = 10
let headers_helper_max_output_bytes = 64 * 1024

(* shell_command: sh -c on Unix; COMSPEC /Q /D /C quoted on
   Windows. *)
let headers_shell_command ~windows ~comspec command =
  if windows then
    ( Option.value comspec ~default:"cmd.exe",
      [ "/Q"; "/D"; "/C"; "\"" ^ command ^ "\"" ] )
  else ("sh", [ "-c"; command ])

(* run() verdicts in order: spawn, stdout present, bounded
   read (max+1), exit success, then parse. *)
type headers_run_input =
  | Headers_spawn_failed of string
  | Headers_no_stdout
  | Headers_output of { bytes : string; exit_success : bool; status : string }
  | Headers_timed_out

let headers_run_verdict = function
  | Headers_spawn_failed err ->
      Error ("headers helper failed to start: " ^ err)
  | Headers_no_stdout -> Error "headers helper stdout was unavailable"
  | Headers_timed_out -> Error "headers helper timed out after 10 seconds"
  | Headers_output { bytes; exit_success; status } ->
      if String.length bytes > headers_helper_max_output_bytes then
        Error "headers helper output exceeds 64 KiB"
      else if not exit_success then
        Error ("headers helper exited with status " ^ status)
      else Ok bytes

let header_name_valid name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let header_value_valid value =
  String.for_all
    (fun c -> c = '\t' || (c >= ' ' && c <> '\127'))
    value

(* parse_headers: trimmed JSON object of strings in wire
   order; duplicate names (case-insensitive) rejected;
   values marked sensitive. *)
let parse_headers_helper_output output =
  match J.of_string (trim output) with
  | Ok (J.Obj entries) ->
      let rec go seen acc = function
        | [] -> Ok (List.rev acc)
        | (name, J.Str value) :: rest ->
            if not (header_name_valid name) then
              Error "headers helper returned an invalid header name"
            else if not (header_value_valid value) then
              Error "headers helper returned an invalid header value"
            else if List.mem (lowercase name) seen then
              Error "headers helper returned duplicate header names"
            else
              go (lowercase name :: seen)
                ((lowercase name, value, true) :: acc)
                rest
        | _ -> Error "headers helper must output a JSON object of strings"
      in
      go [] [] entries
  | _ -> Error "headers helper must output a JSON object of strings"

(* response-debug-context: preferred request id order
   x-request-id > x-oai-request-id > x-openai-request-id >
   x-ms-request-id; empty/unreadable ids absent; cf-ray;
   x-openai-authorization-error; x-error-json base64 ->
   error.code. *)
type response_debug_context = {
  debug_request_id : string option;
  debug_cf_ray : string option;
  debug_auth_error : string option;
  debug_auth_error_code : string option;
}

let response_debug_empty =
  { debug_request_id = None;
    debug_cf_ray = None;
    debug_auth_error = None;
    debug_auth_error_code = None }

let header_first headers name =
  List.find_map
    (fun (key, value) ->
      if lowercase key = name then Some value else None)
    headers

let header_text_value value =
  (* HeaderValue::to_str: visible ASCII (and tab) only. *)
  if
    String.for_all
      (fun c ->
        let code = Char.code c in
        code = 9 || (code >= 32 && code <= 126))
      value
  then Some value
  else None

let request_id_value headers name =
  Option.bind (header_first headers name) (fun value ->
      match header_text_value value with
      | Some value when value <> "" -> Some value
      | _ -> None)

let extract_response_debug_context headers =
  let auth_error_code =
    Option.bind (header_first headers "x-error-json") (fun encoded ->
        Option.bind (base64_decode encoded) (fun decoded ->
            match J.of_string decoded with
            | Ok json ->
                Option.bind (J.get "error" json) (fun error ->
                    J.get_string "code" error)
            | Error _ -> None))
  in
  let request_id =
    let or_else a b = match a with Some _ -> a | None -> b in
    or_else
      (or_else
         (or_else (request_id_value headers "x-request-id")
            (request_id_value headers "x-oai-request-id"))
         (request_id_value headers "x-openai-request-id"))
      (request_id_value headers "x-ms-request-id")
  in
  { debug_request_id = request_id;
    debug_cf_ray = request_id_value headers "cf-ray";
    debug_auth_error =
      Option.bind
        (header_first headers "x-openai-authorization-error")
        header_text_value;
    debug_auth_error_code = auth_error_code }

(* telemetry messages: bodies never surface. *)
let telemetry_transport_error_message = function
  | `Http status -> Printf.sprintf "http %d" status
  | `Retry_limit -> "retry limit reached"
  | `Response_too_large -> "response body too large"
  | `Timeout -> "timeout"
  | `Connection message | `Network message | `Build message
  | `Policy message ->
      message

let telemetry_api_error_message = function
  | `Transport transport -> telemetry_transport_error_message transport
  | `Api status -> Printf.sprintf "api error %d" status
  | `Stream message -> message
  | `Websocket_message_too_large ->
      "websocket request exceeds the peer's message size limit"
  | `Content_filter ->
      "Incomplete response returned, reason: content_filter"
  | `Response_incomplete -> "incomplete response"
  | `Context_window_exceeded -> "context window exceeded"
  | `Spend_limit_exceeded | `Quota_exceeded -> "quota exceeded"
  | `Usage_not_included -> "usage not included"
  | `Session_budget_exceeded -> "session budget exceeded"
  | `Retryable -> "retryable error"
  | `Rate_limit_exceeded -> "rate limit exceeded"
  | `Rate_limit -> "rate limit"
  | `Model_not_found -> "model not found"
  | `Access_program_not_enabled -> "access program not enabled"
  | `Strong_session_required -> "stronger sign-in required"
  | `Content_policy_violation -> "content policy violation"
  | `Invalid_request | `Invalid_audio_input | `Invalid_prompt ->
      "invalid request"
  | `Cyber_policy -> "cyber policy"
  | `Inference_hook_denied -> "inference hook denied"
  | `Bio_policy -> "bio policy"
  | `Misalignment_policy_violation -> "misalignment policy violation"
  | `Server_overloaded -> "server overloaded"
  | `Policy_capacity_unavailable -> "policy-restricted capacity unavailable"
  | `Flex_unavailable -> "flex capacity unavailable"

(* environment-id: registered/model pair, prefix delegated
   to ModelEnvironmentId. *)
type environment_id_pair = { registered_id : string; model_id : string }

let environment_id_pair registered_id model_id = { registered_id; model_id }
