(* Completeness deepening round 31 (2026-12-25): Amazon Bedrock
   + GCP provider bodies execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as shaping
   helpers over supplied state: amazon_bedrock/mod.rs whole
   (provider construction with endpoint/aws defaults, shared
   credential-export/auth-recovery creation gated on the auth
   source at construction, auth_source/managed_auth/
   uses_aws_auth_recovery, auth/api_provider/runtime_base_url/
   api_auth, govcloud default catalog selection, capabilities,
   preferred models, auth_manager gating, recoverable-error and
   recovery-message gates, recover_from_unauthorized holding the
   export guard across the unsupported-SDK permit with the io-kind
   error mapping, account_state, map_api_error, static
   models_manager with origin), auth.rs whole (8-arm auth_source
   ladder, resolve_auth_method/resolve_provider_auth/
   resolve_region incl. the command-auth region arm, bearer-token
   region ladder, aws error -> Codex/Auth error mapping,
   Mantle underscore-header stripping, BedrockSigV4AuthProvider
   apply_auth over prepare_body_for_send + context sign),
   mantle.rs/runtime.rs/region.rs (service names, supported and
   gov regions, base URLs, resolve_amazon_bedrock_region),
   catalog.rs + runtime_catalog.rs whole (static/gov/runtime
   catalogs built from the bundled models, normalize arms with
   ultrafast tiers and audio drop), credential_export.rs whole
   (cached credentials with refresh window, begin_refresh guard
   coalescing recovery, strict untagged STS/process output
   decode, credentials() cache ladder), auth_refresh.rs over the
   Codex_bedrock runner, error.rs classification, and gcp/mod.rs
   whole (provider construction, auth/api_provider/
   runtime_base_url, capabilities, preferred models,
   account_state, api_auth credentials gate, static
   models_manager with bundled slug filter + Vertex shaping,
   vertex_base_url).  Host seams are records exactly where
   upstream holds Arcs (auth manager, network policy, credential
   export runner, AWS chain send); HTTP sends ride the registered
   sqrequest seam through the AWS chain send, injectable.
   Overlap registered only: SigV4/context loaders from the
   round-25 aws module, catalog shaping helpers from
   Codex_bedrock, auth-provider/manager records from the round-30
   auth-request module, capabilities record from the round-30
   configured-provider module; nothing replaced.  ococ overlap
   unchanged.  Credential values stay in-process. *)

module Info = Codex_provider_info
module M = Codex_auth_modes
module B = Codex_bedrock
module E = Codex_provider_auth_request_execution_semantics
module C = Codex_provider_configured_provider_execution_semantics
module W = Codex_provider_aws_keyring_websocket_execution_semantics
module H = Codex_provider_http_root_tls_execution_semantics
module Models = Codex_models
module J = Codex_json

let registry_count = 62
let codex_provider_bedrock_gcp_execution_registry_count = registry_count

(* ---------- small helpers ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains_sub hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  m = 0 || go 0

(* Rust str::trim is Unicode White_Space; the round-25 module
   carries the exact table. *)
let unicode_trim = W.unicode_trim

type io_error = { io_kind : string; io_message : string }

let io_error kind message = { io_kind = kind; io_message = message }

(* CodexErr arms these providers produce, by Display wording. *)
type codex_error =
  | Fatal_error of string
  | Invalid_request_error of string
  | Io_error of io_error
  | Env_var_error of string

let codex_error_to_string = function
  | Fatal_error message -> "Fatal error: " ^ message
  | Invalid_request_error message -> message
  | Io_error error -> error.io_message
  | Env_var_error message -> message

(* ---------- amazon_bedrock/mod.rs: endpoint ---------- *)

type bedrock_endpoint = Mantle | Runtime

let bedrock_endpoint_of_info (info : Info.t) =
  if Info.is_amazon_bedrock_runtime info then Runtime else Mantle

let bedrock_endpoint_name = function Mantle -> "Mantle" | Runtime -> "Runtime"

(* ---------- mantle.rs / runtime.rs ---------- *)

let bedrock_mantle_service_name = "bedrock-mantle"
let bedrock_runtime_service_name = "bedrock"

let region_from_config (aws : Info.model_provider_aws_auth_info) =
  match aws.region with
  | None -> None
  | Some region ->
      let region = unicode_trim region in
      if region = "" then None else Some region

let mantle_aws_auth_config (aws : Info.model_provider_aws_auth_info) :
    W.aws_auth_config =
  { W.config_profile = aws.profile;
    config_region = region_from_config aws;
    config_service = bedrock_mantle_service_name }

let runtime_aws_auth_config (aws : Info.model_provider_aws_auth_info) :
    W.aws_auth_config =
  { W.config_profile = aws.profile;
    config_region = region_from_config aws;
    config_service = bedrock_runtime_service_name }

let aws_auth_config_for endpoint aws =
  match endpoint with
  | Mantle -> mantle_aws_auth_config aws
  | Runtime -> runtime_aws_auth_config aws

let is_amazon_bedrock_gov_cloud_region =
  B.is_amazon_bedrock_gov_cloud_region

let is_supported_amazon_bedrock_region =
  B.is_supported_amazon_bedrock_region

(* mantle::base_url: unsupported region is Fatal. *)
let mantle_base_url region =
  if is_supported_amazon_bedrock_region region then
    Ok (Printf.sprintf "https://bedrock-mantle.%s.api.aws/openai/v1" region)
  else
    Error
      (Fatal_error
         (Printf.sprintf "Fatal error: Amazon Bedrock does not support region `%s`" region))

(* runtime::base_url: no region validation. *)
let runtime_base_url region =
  Printf.sprintf "https://bedrock-runtime.%s.amazonaws.com/openai/v1" region

(* ---------- auth.rs: sources ---------- *)

let aws_bearer_token_bedrock_env_var = "AWS_BEARER_TOKEN_BEDROCK"
let aws_access_key_id_env_var = "AWS_ACCESS_KEY_ID"
let aws_secret_access_key_env_var = "AWS_SECRET_ACCESS_KEY"
let aws_region_env_var = "AWS_REGION"
let aws_default_region_env_var = "AWS_DEFAULT_REGION"

type bedrock_auth_source =
  | Command_bearer_token
  | Credential_export
  | Configured_aws_profile
  | Managed_bearer_token
  | Managed_access_keys
  | Env_bearer_token
  | Env_aws_credentials
  | Aws_sdk

let bedrock_auth_source_name = function
  | Command_bearer_token -> "CommandBearerToken"
  | Credential_export -> "CredentialExport"
  | Configured_aws_profile -> "ConfiguredAwsProfile"
  | Managed_bearer_token -> "ManagedBearerToken"
  | Managed_access_keys -> "ManagedAccessKeys"
  | Env_bearer_token -> "EnvBearerToken"
  | Env_aws_credentials -> "EnvAwsCredentials"
  | Aws_sdk -> "AwsSdk"

(* non_empty_env_var_from: trim (Unicode), then non-empty. *)
let non_empty_env_var_from getenv name =
  match getenv name with
  | None -> None
  | Some value ->
      let value = unicode_trim value in
      if value = "" then None else Some value

(* auth_source ladder, upstream order: command auth, credential
   export, configured profile, managed bearer, managed access
   keys, env bearer, env key pair, SDK chain. *)
let auth_source ?(getenv = Sys.getenv_opt) (info : Info.t)
    (manager : E.auth_manager option) =
  let cached =
    match manager with Some manager -> manager.E.auth_cached () | None -> None
  in
  if Info.has_command_auth info then Command_bearer_token
  else if
    match info.aws with
    | Some aws -> aws.credential_export <> None
    | None -> false
  then Credential_export
  else if
    match info.aws with Some aws -> aws.profile <> None | None -> false
  then Configured_aws_profile
  else if
    match cached with Some (M.Bedrock_api_key_auth _) -> true | _ -> false
  then Managed_bearer_token
  else if
    match cached with
    | Some (M.Bedrock_access_keys_auth _) -> true
    | _ -> false
  then Managed_access_keys
  else if non_empty_env_var_from getenv aws_bearer_token_bedrock_env_var <> None
  then Env_bearer_token
  else if
    non_empty_env_var_from getenv aws_access_key_id_env_var <> None
    && non_empty_env_var_from getenv aws_secret_access_key_env_var <> None
  then Env_aws_credentials
  else Aws_sdk

(* bearer_token_region: config, AWS_REGION, AWS_DEFAULT_REGION. *)
let bearer_token_region ?(getenv = Sys.getenv_opt)
    (aws : Info.model_provider_aws_auth_info) =
  match region_from_config aws with
  | Some region -> Ok region
  | None -> (
      match non_empty_env_var_from getenv aws_region_env_var with
      | Some region -> Ok region
      | None -> (
          match non_empty_env_var_from getenv aws_default_region_env_var with
          | Some region -> Ok region
          | None ->
              Error
                (Fatal_error
                   "Amazon Bedrock bearer token auth requires \
                    `model_providers.amazon-bedrock.aws.region`, \
                    `AWS_REGION`, or `AWS_DEFAULT_REGION`")))

(* aws_auth_error_to_codex_error / _to_auth_error. *)
let aws_auth_error_to_codex_error error =
  Fatal_error
    ("failed to resolve Amazon Bedrock auth: "
    ^ W.aws_auth_error_display error)

let aws_auth_error_to_auth_error error =
  match W.aws_credentials_provider_error error with
  | Some source ->
      (* Command failures need provider recovery, not repeated
         HTTP transport attempts. *)
      E.Auth_build
        (if W.aws_auth_error_is_retryable error then
           "failed to load AWS credentials: " ^ source.W.io_message
         else
           B.credential_export_config_error_prefix ^ " " ^ source.W.io_message)
  | None ->
      if W.aws_auth_error_is_retryable error then
        E.Auth_transient (W.aws_auth_error_display error)
      else E.Auth_build (W.aws_auth_error_display error)

(* ---------- credential_export.rs ---------- *)

let default_credential_lifetime_seconds = 3600.0
let credential_refresh_window_seconds = 300.0

type cached_credentials = {
  cached_keys : W.aws_access_keys;
  cached_refresh_at : float;
}

type aws_credential_export = {
  export_config : Info.credential_export_config;
  export_cached : cached_credentials option ref;
  export_mutex : Mutex.t;
  export_recovery_generation : int ref;
  export_run : Info.credential_export_config -> (string, io_error) result;
  export_now : unit -> float;
}

(* RFC 3339 timestamp -> epoch seconds (chrono
   DateTime::parse_from_rfc3339 acceptance: T/t/space separator,
   optional fractional seconds, Z/z or +/-HH:MM[:SS] offset). *)
let parse_rfc3339_epoch value =
  let n = String.length value in
  let digit i = i < n && value.[i] >= '0' && value.[i] <= '9' in
  let num i len =
    if i + len > n then None
    else
      let rec go j acc =
        if j = i + len then Some acc
        else if digit j then
          go (j + 1) ((acc * 10) + (Char.code value.[j] - Char.code '0'))
        else None
      in
      go i 0
  in
  let days_from_civil y m d =
    let y = if m <= 2 then y - 1 else y in
    let era = if y >= 0 then y else y - 399 in
    let era = era / 400 in
    let yoe = y - (era * 400) in
    let mp = if m > 2 then m - 3 else m + 9 in
    let doy = ((153 * mp + 2) / 5) + d - 1 in
    let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
    (era * 146097) + doe - 719468
  in
  let leap y = y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0) in
  let month_days y m =
    match m with
    | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
    | 4 | 6 | 9 | 11 -> 30
    | 2 -> if leap y then 29 else 28
    | _ -> 0
  in
  match
    ( num 0 4,
      num 5 2,
      num 8 2,
      num 11 2,
      num 14 2,
      num 17 2 )
  with
  | Some year, Some month, Some day, Some hour, Some minute, Some second
    when n >= 20
         && value.[4] = '-' && value.[7] = '-'
         && (value.[10] = 'T' || value.[10] = 't' || value.[10] = ' ')
         && value.[13] = ':' && value.[16] = ':'
         && month >= 1 && month <= 12 && day >= 1
         && day <= month_days year month && hour <= 23 && minute <= 59
         && second <= 60 ->
      let idx = ref 19 in
      let fraction = ref 0.0 in
      if !idx < n && (value.[!idx] = '.' || value.[!idx] = ',') then begin
        incr idx;
        let scale = ref 0.1 in
        let any = ref false in
        while !idx < n && digit !idx do
          any := true;
          fraction :=
            !fraction +. (float_of_int (Char.code value.[!idx] - 48) *. !scale);
          scale := !scale /. 10.0;
          incr idx
        done;
        if not !any then idx := -1
      end;
      if !idx < 0 || !idx >= n then None
      else
        let offset_seconds =
          match value.[!idx] with
          | 'Z' | 'z' -> if !idx + 1 = n then Some 0 else None
          | '+' | '-' as sign -> (
              let rest = String.sub value (!idx + 1) (n - !idx - 1) in
              let parts = String.split_on_char ':' rest in
              let parse_part part =
                if String.length part = 2 then
                  match int_of_string_opt part with
                  | Some v when v >= 0 -> Some v
                  | _ -> None
                else None
              in
              match parts with
              | [ hh; mm ] -> (
                  match (parse_part hh, parse_part mm) with
                  | Some hh, Some mm when hh <= 23 && mm <= 59 ->
                      Some
                        ((if sign = '-' then -1 else 1)
                        * ((hh * 3600) + (mm * 60)))
                  | _ -> None)
              | [ hh; mm; ss ] -> (
                  match (parse_part hh, parse_part mm, parse_part ss) with
                  | Some hh, Some mm, Some ss
                    when hh <= 23 && mm <= 59 && ss <= 59 ->
                      Some
                        ((if sign = '-' then -1 else 1)
                        * ((hh * 3600) + (mm * 60) + ss))
                  | _ -> None)
              | _ -> None)
          | _ -> None
        in
        Option.map
          (fun offset ->
            float_of_int
              ((days_from_civil year month day * 86400)
              + (hour * 3600) + (minute * 60) + second - offset)
            +. !fraction)
          offset_seconds
  | _ -> None

(* ExportedCredentials strict serde shape (PascalCase): required
   AccessKeyId/SecretAccessKey strings, optional SessionToken /
   Expiration (missing or null), unknown fields ignored,
   duplicate known fields rejected.  CredentialOutput is untagged:
   the STS {Credentials: {...}} arm is tried first. *)
let exported_credentials_of_json json =
  let field json name =
    match json with
    | J.Obj pairs ->
        let matches =
          List.filter_map
            (fun (k, v) -> if k = name then Some v else None)
            pairs
        in
        (match matches with [] -> `Missing | [ v ] -> `Value v | _ -> `Dup)
    | _ -> `Missing
  in
  let required_string json name =
    match field json name with
    | `Value (J.Str value) -> Some value
    | _ -> None
  in
  let optional_string json name =
    match field json name with
    | `Missing | `Value J.Null -> Some None
    | `Value (J.Str value) -> Some (Some value)
    | _ -> None
  in
  let parse_exported json =
    match
      ( required_string json "AccessKeyId",
        required_string json "SecretAccessKey",
        optional_string json "SessionToken",
        optional_string json "Expiration" )
    with
    | Some access_key_id, Some secret_access_key, Some session_token, Some expiration ->
        Some
          ( { W.keys_access_key_id = access_key_id;
              keys_secret_access_key = secret_access_key;
              keys_session_token = session_token },
            expiration )
    | _ -> None
  in
  match field json "Credentials" with
  | `Value credentials -> (
      match parse_exported credentials with
      | Some _ as parsed -> parsed
      | None -> parse_exported json)
  | _ -> parse_exported json

(* CachedCredentials::from_output. *)
let cached_credentials_from_output ~now output =
  let invalid message = Error (io_error "InvalidData" message) in
  match J.of_string output with
  | Error _ ->
      invalid "AWS credential export returned invalid credentials JSON"
  | Ok json -> (
      match exported_credentials_of_json json with
      | None ->
          invalid "AWS credential export returned invalid credentials JSON"
      | Some (keys, expiration) ->
          if
            unicode_trim keys.W.keys_access_key_id = ""
            || unicode_trim keys.W.keys_secret_access_key = ""
          then invalid "AWS credential export returned empty access keys"
          else
            let refresh_at =
              match expiration with
              | None -> Ok (now +. default_credential_lifetime_seconds)
              | Some expiration -> (
                  match parse_rfc3339_epoch expiration with
                  | None ->
                      invalid
                        "AWS credential export Expiration must be an RFC \
                         3339 timestamp"
                  | Some expires_at ->
                      let lifetime = expires_at -. now in
                      if lifetime <= 0.0 then
                        Error
                          (io_error "Other"
                             "AWS credential export returned expired \
                              credentials")
                      else
                        let refresh_at =
                          now
                          +. max 0.0
                               (lifetime -. credential_refresh_window_seconds)
                        in
                        (* SystemTime checked_add overflow arm. *)
                        if refresh_at > 253402300799.0 then
                          invalid
                            "AWS credential export Expiration is out of range"
                        else Ok refresh_at)
            in
            Result.map
              (fun refresh_at ->
                { cached_keys = keys; cached_refresh_at = refresh_at })
              refresh_at)

let aws_credential_export_new ?run ?(now = Unix.gettimeofday) config =
  { export_config = config;
    export_cached = ref None;
    export_mutex = Mutex.create ();
    export_recovery_generation = ref 0;
    export_run =
      (match run with
      | Some run -> run
      | None ->
          fun config ->
            (* Preserve the runner io kind: validation is
               InvalidInput, a missing command NotFound, timeout
               TimedOut, oversized output InvalidData; only a
               nonzero exit is Other.  Messages never quote the
               exported secret. *)
            Result.map_error
              (fun message ->
                let contains needle =
                  let n = String.length message and m = String.length needle in
                  let rec go i =
                    i + m <= n && (String.sub message i m = needle || go (i + 1))
                  in
                  m = 0 || go 0
                in
                let kind =
                  if contains "must be an absolute path" || contains "must not be empty"
                  then "InvalidInput"
                  else if contains "timed out" then "TimedOut"
                  else if contains "exceeds 64 KiB" then "InvalidData"
                  else if contains "failed to run" && contains "No such file"
                  then "NotFound"
                  else "Other"
                in
                io_error kind message)
              (M.run_credential_export ~provider:"AWS" config));
    export_now = now }

let export_credentials exporter =
  match exporter.export_run exporter.export_config with
  | Error _ as e -> e
  | Ok output ->
      cached_credentials_from_output ~now:(exporter.export_now ()) output

(* AwsCredentialsProvider::credentials: cache hit only while
   now < refresh_at; misses serialize on the mutex. *)
let credential_export_credentials exporter =
  Mutex.lock exporter.export_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock exporter.export_mutex)
    (fun () ->
      match !(exporter.export_cached) with
      | Some cached when exporter.export_now () < cached.cached_refresh_at ->
          Ok cached.cached_keys
      | _ -> (
          match export_credentials exporter with
          | Error _ as e -> e
          | Ok credentials ->
              exporter.export_cached := Some credentials;
              Ok credentials.cached_keys))

(* begin_refresh: None when another overlapping recovery already
   completed; the guard clears the cache and holds the mutex
   until refresh (or drop, which leaves the cache empty). *)
type credential_export_refresh = {
  refresh_exporter : aws_credential_export;
  mutable refresh_done : bool;
}

let credential_export_begin_refresh exporter =
  let generation = !(exporter.export_recovery_generation) in
  Mutex.lock exporter.export_mutex;
  if !(exporter.export_recovery_generation) <> generation then begin
    Mutex.unlock exporter.export_mutex;
    None
  end
  else begin
    exporter.export_cached := None;
    Some { refresh_exporter = exporter; refresh_done = false }
  end

let credential_export_refresh_drop guard =
  if not guard.refresh_done then begin
    guard.refresh_done <- true;
    Mutex.unlock guard.refresh_exporter.export_mutex
  end

let credential_export_refresh guard =
  let exporter = guard.refresh_exporter in
  let result =
    match export_credentials exporter with
    | Error _ as e -> e
    | Ok credentials ->
        exporter.export_cached := Some credentials;
        incr exporter.export_recovery_generation;
        Ok ()
  in
  credential_export_refresh_drop guard;
  result

(* ---------- auth_refresh.rs (runner in Codex_bedrock) ---------- *)

type aws_auth_recovery = { recovery_inner : B.aws_auth_recovery }

let aws_auth_recovery_new config =
  { recovery_inner = B.aws_auth_recovery_create config }

(* refresh: only `aws` may run (checked before the lock in the
   runner); generation dedupe lets waiters skip completed work.
   The io kind is Other for every runner failure upstream. *)
let aws_auth_recovery_refresh recovery =
  match B.aws_auth_refresh_run recovery.recovery_inner with
  | Ok () -> Ok ()
  | Error message ->
      let kind =
        if message = "AWS auth refresh command must be `aws`" then
          "InvalidInput"
        else "Other"
      in
      Error (io_error kind message)

(* ---------- shared_state.rs weak caches (aws arms) ---------- *)

let aws_info_key (aws : Info.model_provider_aws_auth_info) =
  let opt = function None -> "" | Some value -> value in
  String.concat "\x00"
    [ opt aws.profile;
      opt aws.region;
      (match aws.credential_export with
      | None -> ""
      | Some config ->
          String.concat "\x01"
            (config.command :: config.args
            @ [ Int64.to_string config.timeout_ms ]));
      (match aws.auth_refresh with
      | None -> ""
      | Some config ->
          String.concat "\x01"
            (config.refresh_command :: config.refresh_args
            @ [ Int64.to_string config.refresh_timeout_ms ])) ]

let shared_credential_exports :
    (string * aws_credential_export Weak.t) list ref =
  ref []

let shared_auth_recoveries : (string * aws_auth_recovery Weak.t) list ref =
  ref []

let shared_lookup cache key create =
  cache := List.filter (fun (_, weak) -> Weak.check weak 0) !cache;
  match List.assoc_opt key !cache with
  | Some weak -> (
      match Weak.get weak 0 with
      | Some value -> value
      | None ->
          let value = create () in
          let weak = Weak.create 1 in
          Weak.set weak 0 (Some value);
          cache := (key, weak) :: List.remove_assoc key !cache;
          value)
  | None ->
      let value = create () in
      let weak = Weak.create 1 in
      Weak.set weak 0 (Some value);
      cache := (key, weak) :: !cache;
      value

(* process_shared_state().aws_credential_export: keyed by the
   whole aws info, None without an export config. *)
let shared_aws_credential_export ?run ?now
    (aws : Info.model_provider_aws_auth_info) =
  match aws.credential_export with
  | None -> None
  | Some config ->
      Some
        (shared_lookup shared_credential_exports (aws_info_key aws) (fun () ->
             aws_credential_export_new ?run ?now config))

let shared_aws_auth_recovery (aws : Info.model_provider_aws_auth_info) =
  match aws.auth_refresh with
  | None -> None
  | Some config ->
      Some
        (shared_lookup shared_auth_recoveries (aws_info_key aws) (fun () ->
             aws_auth_recovery_new config))

(* ---------- catalog.rs / runtime_catalog.rs ---------- *)

let gpt_5_bedrock_context_window = 272_000L

let bundled_openai_model slug =
  match Models.bundled_models () with
  | Error err ->
      failwith (Printf.sprintf "bundled models.json should parse: %s" err)
  | Ok models -> (
      match Models.find_model models slug with
      | Some model -> model
      | None ->
          failwith
            (Printf.sprintf "bundled models.json should include %s" slug))

let bedrock_model model bedrock_slug display_name priority =
  { model with
    Models.slug = bedrock_slug;
    display_name;
    priority;
    visibility = Models.List;
    availability_nux = None;
    upgrade = None;
    (* Codex omits hosted tools in Lite, including Mantle's
       cached web search. *)
    use_responses_lite = false }

let gpt_5_bedrock_model openai_slug bedrock_slug display_name priority =
  let model = bundled_openai_model openai_slug in
  { model with
    Models.slug = bedrock_slug;
    display_name;
    priority;
    context_window = Some gpt_5_bedrock_context_window;
    max_context_window = Some gpt_5_bedrock_context_window;
    visibility = Models.List;
    availability_nux = None;
    upgrade = None }

(* normalize_bedrock_catalog: custom catalogs own their tier
   definitions; only wire compatibility is normalized. *)
let normalize_bedrock_catalog models =
  List.map
    (fun model ->
      let model = B.remove_persistent_effort model in
      let model =
        if
          List.mem model.Models.slug
            [ "gpt-6.3-astra";
              "openai.gpt-6.3-astra";
              "global.openai.gpt-6.3-astra";
              "us.openai.gpt-6.3-astra" ]
        then
          { model with
            Models.input_modalities =
              List.filter
                (fun modality -> modality <> Models.Audio)
                model.input_modalities }
        else model
      in
      (* Bedrock rejects search_content_types (multimodal search). *)
      { model with Models.web_search_tool_type = Models.Web_search_text })
    models

let ultrafast_service_tier : Models.model_service_tier =
  { id = "ultrafast";
    name = "Ultrafast";
    description =
      "The fastest available responses for latency-sensitive work." }

(* normalize_bundled_bedrock_catalog. *)
let normalize_bundled_bedrock_catalog endpoint models =
  let models =
    List.map
      (fun model ->
        let model =
          { model with
            Models.additional_speed_tiers = [];
            service_tiers = [];
            default_service_tier = None }
        in
        let ultrafast =
          match endpoint with
          | Mantle ->
              List.mem model.Models.slug
                [ "openai.gpt-6-astra";
                  "openai.gpt-6.1-sol";
                  "openai.gpt-6.2-astra" ]
          | Runtime ->
              List.mem model.Models.slug
                [ "global.openai.gpt-6-astra";
                  "us.openai.gpt-6-astra";
                  "global.openai.gpt-6.1-sol";
                  "us.openai.gpt-6.1-sol";
                  "global.openai.gpt-6.2-astra";
                  "us.openai.gpt-6.2-astra" ]
        in
        if ultrafast then
          { model with Models.service_tiers = [ ultrafast_service_tier ] }
        else model)
      models
  in
  normalize_bedrock_catalog models

(* static_model_catalog, priority order verbatim. *)
let static_model_catalog () =
  let entry openai_slug bedrock_slug display_name priority =
    bedrock_model (bundled_openai_model openai_slug) bedrock_slug display_name
      priority
  in
  normalize_bundled_bedrock_catalog Mantle
    [ entry "gpt-6.3-astra" "openai.gpt-6.3-astra" "GPT-6.3 Astra" 0;
      entry "gpt-6.2-sol" "openai.gpt-6.2-sol" "GPT-6.2 Sol" 1;
      entry "gpt-6.2-astra" "openai.gpt-6.2-astra" "GPT-6.2 Astra" 2;
      entry "gpt-6.1-terra" "openai.gpt-6.1-terra" "GPT-6.1 Terra" 3;
      entry "gpt-6.1-sol" "openai.gpt-6.1-sol" "GPT-6.1 Sol" 4;
      entry "gpt-6-astra" "openai.gpt-6-astra" "GPT-6-Astra" 5;
      entry "gpt-6-sol" "openai.gpt-6-sol" "GPT-6 Sol" 6;
      entry "gpt-6-luna" "openai.gpt-6-luna" "GPT-6 Luna" 7;
      entry "gpt-5.6-sol" "openai.gpt-5.6-sol" "GPT-5.6 Sol" 8;
      entry "gpt-5.6-terra" "openai.gpt-5.6-terra" "GPT-5.6 Terra" 9;
      entry "gpt-5.6-luna" "openai.gpt-5.6-luna" "GPT-5.6 Luna" 10;
      (* GPT-5.5 has no bundled tool mode; inherit the unset
         value so user Code Mode settings decide. *)
      gpt_5_bedrock_model "gpt-5.5" "openai.gpt-5.5" "GPT-5.5" 11 ]

let static_gov_model_catalog () =
  static_model_catalog ()
  |> List.filter (fun model ->
         List.mem model.Models.slug
           [ "openai.gpt-5.6-terra"; "openai.gpt-5.6-luna" ])
  |> List.map (fun model -> { model with Models.tool_mode = None })

(* static_runtime_model_catalog: global./us. routing variants
   over the runtime base slugs, lite on. *)
let static_runtime_model_catalog () =
  let base_models =
    List.filter
      (fun model ->
        List.mem model.Models.slug
          [ "openai.gpt-5.6-sol";
            "openai.gpt-5.6-terra";
            "openai.gpt-5.6-luna";
            "openai.gpt-6.1-sol";
            "openai.gpt-6.1-terra";
            "openai.gpt-6.2-astra";
            "openai.gpt-6.2-sol";
            "openai.gpt-6.3-astra";
            "openai.gpt-6-astra";
            "openai.gpt-6-sol";
            "openai.gpt-6-luna" ])
      (static_model_catalog ())
  in
  let variants =
    List.concat_map
      (fun (prefix, routing_label, routing_priority) ->
        List.map
          (fun model ->
            { model with
              Models.slug = prefix ^ model.Models.slug;
              display_name =
                Printf.sprintf "%s (%s)" model.display_name routing_label;
              priority =
                (routing_priority * List.length base_models) + model.priority;
              use_responses_lite = true })
          base_models)
      [ ("global.", "Global", 0); ("us.", "US cross-region", 1) ]
  in
  normalize_bundled_bedrock_catalog Runtime variants

(* ---------- auth.rs: resolve method / provider / region ---------- *)

type bedrock_auth_method =
  | Managed_bearer_method of { token : string; region : string }
  | Env_bearer_method of { token : string; region : string }
  | Aws_sdk_method of W.aws_auth_context

(* The loader seam: upstream AwsAuthContext loaders over the
   HttpClientFactory network policy. *)
type aws_loader = {
  loader_policy : H.network_policy;
  loader_getenv : string -> string option;
  loader_send :
    (Codex_transport.http_request ->
    (Codex_transport.http_response, string) result)
    option;
  loader_exporter : aws_credential_export option;
}

let default_aws_loader ?(getenv = Sys.getenv_opt) ?send ?exporter
    ?(policy = H.network_policy_unmanaged) () =
  { loader_policy = policy;
    loader_getenv = getenv;
    loader_send = send;
    loader_exporter = exporter }

let resolve_auth_method loader source managed_auth
    (aws : Info.model_provider_aws_auth_info) endpoint =
  let config = aws_auth_config_for endpoint aws in
  let load_context result =
    Result.map
      (fun context -> Aws_sdk_method context)
      (Result.map_error aws_auth_error_to_codex_error result)
  in
  match source with
  | Command_bearer_token ->
      Error
        (Fatal_error
           "Amazon Bedrock command authentication must be resolved by the \
            model provider")
  | Credential_export -> (
      match loader.loader_exporter with
      | None ->
          Error
            (Fatal_error
               "selected Amazon Bedrock credential exporter is no longer \
                configured")
      | Some exporter ->
          load_context
            (W.aws_load_with_credentials_provider
               ~getenv:loader.loader_getenv ?send:loader.loader_send
               ~policy:loader.loader_policy config (fun () ->
                 Result.map_error
                   (fun error ->
                     { W.io_kind = error.io_kind;
                       io_message = error.io_message })
                   (credential_export_credentials exporter))))
  | Managed_bearer_token -> (
      match managed_auth with
      | Some (M.Bedrock_api_key_auth auth) ->
          Ok
            (Managed_bearer_method
               { token = auth.Codex_auth.api_key; region = auth.region })
      | _ ->
          Error
            (Fatal_error
               "selected Codex-managed Amazon Bedrock API key is no longer \
                available"))
  | Env_bearer_token -> (
      match
        non_empty_env_var_from loader.loader_getenv
          aws_bearer_token_bedrock_env_var
      with
      | None ->
          Error
            (Fatal_error
               "selected `AWS_BEARER_TOKEN_BEDROCK` credential is no longer \
                available")
      | Some token ->
          Result.map
            (fun region -> Env_bearer_method { token; region })
            (bearer_token_region ~getenv:loader.loader_getenv aws))
  | Configured_aws_profile ->
      load_context
        (W.aws_load_profile ~getenv:loader.loader_getenv
           ?send:loader.loader_send ~policy:loader.loader_policy config)
  | Managed_access_keys -> (
      match managed_auth with
      | Some (M.Bedrock_access_keys_auth auth) ->
          let keys : W.aws_access_keys =
            { keys_access_key_id = auth.Codex_auth.access_key_id;
              keys_secret_access_key = auth.secret_access_key;
              keys_session_token = auth.session_token }
          in
          load_context
            (W.aws_load_with_access_keys ~getenv:loader.loader_getenv
               ?send:loader.loader_send ~policy:loader.loader_policy config
               keys)
      | _ ->
          Error
            (Fatal_error
               "selected Codex-managed Amazon Bedrock access keys are no \
                longer available"))
  | Env_aws_credentials | Aws_sdk ->
      load_context
        (W.aws_load ~getenv:loader.loader_getenv ?send:loader.loader_send
           ~policy:loader.loader_policy config)

(* BedrockSigV4AuthProvider: add_auth_headers is a no-op; the
   signing happens in apply_auth over the whole request. *)
type signable_request = {
  mutable request_method : string;
  mutable request_url : string;
  mutable request_headers : E.headers;
  mutable request_body : string option;
  mutable request_compression : string;
  mutable request_private_body : bool;
}

let remove_headers_not_preserved_by_bedrock_mantle headers =
  (* The Mantle front door does not preserve snake_case legacy
     OpenAI compatibility headers before SigV4 verification. *)
  List.filter (fun (name, _) -> not (String.contains name '_')) headers

(* prepare_body_for_send arms this provider can hit: private
   JSON requires into_prepared; raw bodies reject compression;
   the prepared body is raw bytes with compression consumed. *)
let prepare_body_for_send request =
  if request.request_private_body then
    Error "private JSON requires Request::into_prepared"
  else if
    request.request_body <> None && request.request_compression <> "none"
    && request.request_compression <> "zstd"
  then Error "request compression cannot be used with raw bodies"
  else Ok (request.request_headers, request.request_body)

(* apply_auth over a signable request (the upstream
   AuthProvider::apply_auth arm). *)
let bedrock_sigv4_apply_auth context endpoint request =
  if endpoint = Mantle then
    request.request_headers <-
      remove_headers_not_preserved_by_bedrock_mantle request.request_headers;
  match prepare_body_for_send request with
  | Error message -> Error (E.Auth_build message)
  | Ok (prepared_headers, prepared_body) -> (
      let sign_headers =
        List.map
          (fun (name, value) -> (name, H.header_value value))
          prepared_headers
      in
      match
        W.aws_sign context
          { W.sign_method = request.request_method;
            sign_url = request.request_url;
            sign_headers;
            sign_body = Option.value prepared_body ~default:"" }
      with
      | Error error -> Error (aws_auth_error_to_auth_error error)
      | Ok signed ->
          request.request_url <- signed.W.signed_url;
          request.request_headers <-
            List.map
              (fun (name, value) -> (name, value.H.header_text))
              signed.signed_headers;
          request.request_body <- prepared_body;
          request.request_compression <- "none";
          Ok request)

(* The shared auth provider value: bearer arms carry no account
   and no fedramp flag; the SigV4 arm is header-no-op plus the
   request arm above. *)
type bedrock_auth_provider =
  | Bearer_provider of E.bearer_auth_provider
  | Sigv4_provider of {
      sigv4_context : W.aws_auth_context;
      sigv4_endpoint : bedrock_endpoint;
    }

let bedrock_auth_provider_add_headers provider headers =
  match provider with
  | Bearer_provider bearer ->
      (E.bearer_auth_provider bearer).E.add_auth_headers headers
  | Sigv4_provider _ -> Ok headers

let bedrock_auth_provider_apply provider request =
  match provider with
  | Bearer_provider bearer -> (
      match
        (E.bearer_auth_provider bearer).E.apply_auth_headers
          request.request_headers
      with
      | Ok headers ->
          request.request_headers <- headers;
          Ok request
      | Error _ as e -> e)
  | Sigv4_provider { sigv4_context; sigv4_endpoint } ->
      bedrock_sigv4_apply_auth sigv4_context sigv4_endpoint request

let resolve_provider_auth loader source managed_auth aws endpoint =
  match resolve_auth_method loader source managed_auth aws endpoint with
  | Error _ as e -> e
  | Ok (Managed_bearer_method { token; _ } | Env_bearer_method { token; _ }) ->
      Ok
        (Bearer_provider
           { E.bearer_token = Some token;
             bearer_account_id = None;
             bearer_is_fedramp = false })
  | Ok (Aws_sdk_method context) ->
      Ok (Sigv4_provider { sigv4_context = context; sigv4_endpoint = endpoint })

(* resolve_region: command auth loads the SDK context directly;
   every other source resolves the auth method. *)
let resolve_region loader source managed_auth aws endpoint =
  if source = Command_bearer_token then
    let config = aws_auth_config_for endpoint aws in
    match
      W.aws_load ~getenv:loader.loader_getenv ?send:loader.loader_send
        ~policy:loader.loader_policy config
    with
    | Error error -> Error (aws_auth_error_to_codex_error error)
    | Ok context -> Ok (W.aws_context_region context)
  else
    match resolve_auth_method loader source managed_auth aws endpoint with
    | Error _ as e -> e
    | Ok (Managed_bearer_method { region; _ } | Env_bearer_method { region; _ })
      ->
        Ok region
    | Ok (Aws_sdk_method context) -> Ok (W.aws_context_region context)

let bedrock_mantle_runtime_base_url loader source managed_auth aws =
  match resolve_region loader source managed_auth aws Mantle with
  | Error _ as e -> e
  | Ok region -> mantle_base_url region

let bedrock_runtime_runtime_base_url loader source managed_auth aws =
  Result.map runtime_base_url
    (resolve_region loader source managed_auth aws Runtime)

(* ---------- error.rs ---------- *)

let credential_export_config_error_prefix =
  B.credential_export_config_error_prefix

let bedrock_expired_signature_message = B.bedrock_expired_signature_message

(* is_refreshable_auth_error over TransportError arms. *)
type transport_error =
  | Transport_build of string
  | Transport_network of string
  | Transport_http of { status : int; body : string option }
  | Transport_other of string

let is_refreshable_auth_error = function
  | Transport_build message | Transport_network message ->
      starts_with "failed to load AWS credentials:" message
  | Transport_http { status = 401; _ } -> true
  | Transport_http { status = 403; body = Some body } ->
      let lower = String.lowercase_ascii body in
      List.exists (contains_sub lower)
        [ "expiredtoken"; "unrecognizedclientexception"; "invalidclienttokenid" ]
  | _ -> false

(* map_api_error: credential-export Build prefix becomes
   InvalidRequest; 401 + "Signature expired:" gains the
   expired-signature user message, retry_after preserved. *)
type mapped_api_error =
  | Mapped_invalid_request of string
  | Mapped_unexpected_status of {
      mapped_status : int;
      mapped_body : string;
      mapped_user_message : string option;
      mapped_retry_after_seconds : float option;
    }
  | Mapped_passthrough of string

let map_api_error = function
  | Transport_build message
    when starts_with credential_export_config_error_prefix message ->
      Mapped_invalid_request message
  | Transport_http { status = 401; body = Some body }
    when contains_sub body "Signature expired:" ->
      Mapped_unexpected_status
        { mapped_status = 401;
          mapped_body = body;
          mapped_user_message = Some bedrock_expired_signature_message;
          mapped_retry_after_seconds = None }
  | Transport_http { status; body } ->
      Mapped_unexpected_status
        { mapped_status = status;
          mapped_body = Option.value body ~default:"";
          mapped_user_message = None;
          mapped_retry_after_seconds = None }
  | Transport_build message | Transport_network message
  | Transport_other message ->
      Mapped_passthrough message

let map_api_error_with_retry_after error retry_after_seconds =
  match map_api_error error with
  | Mapped_unexpected_status mapped ->
      Mapped_unexpected_status
        { mapped with mapped_retry_after_seconds = retry_after_seconds }
  | other -> other

(* ---------- static models manager (models-manager) ---------- *)

type model_origin = Explicit_config_origin | Provider_origin

let model_origin_name = function
  | Explicit_config_origin -> "ExplicitConfig"
  | Provider_origin -> "Provider"

type static_models_manager = {
  static_auth_manager : E.auth_manager option;
  static_catalog : Models.model_info list;
  static_origin : model_origin;
}

(* ---------- amazon_bedrock/mod.rs provider ---------- *)

type amazon_bedrock_provider = {
  bedrock_info : Info.t;
  bedrock_aws : Info.model_provider_aws_auth_info;
  bedrock_endpoint : bedrock_endpoint;
  bedrock_auth_manager : E.auth_manager option;
  bedrock_credential_export : aws_credential_export option;
  bedrock_auth_recovery : aws_auth_recovery option;
  bedrock_policy : H.network_policy;
  bedrock_getenv : string -> string option;
  bedrock_send :
    (Codex_transport.http_request ->
    (Codex_transport.http_response, string) result)
    option;
  bedrock_export_run :
    (Info.credential_export_config -> (string, io_error) result) option;
}

let default_aws_info : Info.model_provider_aws_auth_info =
  { profile = None; region = None; credential_export = None; auth_refresh = None }

(* AmazonBedrockModelProvider::new.  The export/recovery shared
   objects are created from the construction-time auth source;
   the auth manager is then narrowed by auth_manager_for_provider
   (command auth gets its own manager). *)
let amazon_bedrock_provider_new ?(getenv = Sys.getenv_opt) ?send ?export_run
    ?(policy = H.network_policy_unmanaged)
    ?(create_command =
      fun _info _manager -> E.make_auth_manager ~has_external_auth:true ())
    ?(create_gcp = fun _info -> E.make_auth_manager ()) (info : Info.t)
    (manager : E.auth_manager option) =
  let endpoint = bedrock_endpoint_of_info info in
  let aws = Option.value info.aws ~default:default_aws_info in
  let source = auth_source ~getenv info manager in
  let credential_export =
    if source = Credential_export then
      shared_aws_credential_export ?run:export_run aws
    else None
  in
  let uses_aws_sdk_auth =
    List.mem source [ Credential_export; Configured_aws_profile; Aws_sdk ]
  in
  let auth_recovery =
    if uses_aws_sdk_auth && aws.auth_refresh <> None then
      shared_aws_auth_recovery aws
    else None
  in
  let auth_manager =
    E.auth_manager_for_provider manager info ~shared:E.process_shared_state
      ~create_command ~create_gcp
  in
  { bedrock_info = info;
    bedrock_aws = aws;
    bedrock_endpoint = endpoint;
    bedrock_auth_manager = auth_manager;
    bedrock_credential_export = credential_export;
    bedrock_auth_recovery = auth_recovery;
    bedrock_policy = policy;
    bedrock_getenv = getenv;
    bedrock_send = send;
    bedrock_export_run = export_run }

let bedrock_provider_info provider = provider.bedrock_info

let bedrock_provider_auth_source provider =
  auth_source ~getenv:provider.bedrock_getenv provider.bedrock_info
    provider.bedrock_auth_manager

(* managed_auth: cached auth filtered to the managed arm the
   current source selected. *)
let bedrock_managed_auth provider =
  let source = bedrock_provider_auth_source provider in
  match provider.bedrock_auth_manager with
  | None -> None
  | Some manager -> (
      match manager.E.auth_cached () with
      | Some (M.Bedrock_api_key_auth _ as auth)
        when source = Managed_bearer_token ->
          Some auth
      | Some (M.Bedrock_access_keys_auth _ as auth)
        when source = Managed_access_keys ->
          Some auth
      | _ -> None)

let bedrock_uses_aws_auth_recovery provider =
  let source = bedrock_provider_auth_source provider in
  source = Credential_export
  || (provider.bedrock_auth_recovery <> None
     && List.mem source [ Configured_aws_profile; Aws_sdk ])

let bedrock_loader provider =
  { loader_policy = H.for_current_account provider.bedrock_policy;
    loader_getenv = provider.bedrock_getenv;
    loader_send = provider.bedrock_send;
    loader_exporter =
      (match provider.bedrock_credential_export with
      | Some _ as exporter -> exporter
      | None -> shared_aws_credential_export ?run:provider.bedrock_export_run
                  provider.bedrock_aws) }

(* auth(): command auth resolves through the manager, managed
   arms expose the managed auth, everything else is None. *)
let bedrock_provider_auth provider =
  match bedrock_provider_auth_source provider with
  | Command_bearer_token -> (
      match provider.bedrock_auth_manager with
      | Some manager -> manager.E.auth ()
      | None -> None)
  | Managed_bearer_token | Managed_access_keys -> bedrock_managed_auth provider
  | Credential_export | Configured_aws_profile | Env_bearer_token
  | Env_aws_credentials | Aws_sdk ->
      None

let bedrock_runtime_base_url provider =
  match provider.bedrock_info.base_url with
  | Some base_url -> Ok (Some base_url)
  | None ->
      let loader = bedrock_loader provider in
      let source = bedrock_provider_auth_source provider in
      let managed = bedrock_managed_auth provider in
      let result =
        match provider.bedrock_endpoint with
        | Mantle ->
            bedrock_mantle_runtime_base_url loader source managed
              provider.bedrock_aws
        | Runtime ->
            bedrock_runtime_runtime_base_url loader source managed
              provider.bedrock_aws
      in
      Result.map Option.some result

(* api_provider: runtime base URL replaces info.base_url, auth
   mode None. *)
let bedrock_api_provider provider =
  match bedrock_runtime_base_url provider with
  | Error _ as e -> e
  | Ok base_url ->
      Ok
        (Info.to_api_provider
           { provider.bedrock_info with Info.base_url }
           ~auth_mode:None)

(* api_auth: command auth resolves as a configured provider;
   every other source goes through the Bedrock resolver. *)
let bedrock_api_auth provider =
  let source = bedrock_provider_auth_source provider in
  if source = Command_bearer_token then
    let auth = bedrock_provider_auth provider in
    match E.resolve_provider_auth auth provider.bedrock_info with
    | Error message -> Error (Fatal_error message)
    | Ok auth_provider -> Ok (`Configured auth_provider)
  else
    let managed = bedrock_managed_auth provider in
    Result.map
      (fun auth_provider -> `Bedrock auth_provider)
      (resolve_provider_auth (bedrock_loader provider) source managed
         provider.bedrock_aws provider.bedrock_endpoint)

(* default_model_catalog: Mantle govcloud hosts get the gov
   catalog; Runtime gets the runtime catalog. *)
let bedrock_default_model_catalog provider =
  match provider.bedrock_endpoint with
  | Runtime -> static_runtime_model_catalog ()
  | Mantle ->
      let is_govcloud =
        match provider.bedrock_info.base_url with
        | None -> false
        | Some base_url -> (
            match Codex_http_client.parse_url base_url with
            | Some parsed -> (
                match parsed.Codex_http_client.host with
                | Some host ->
                    starts_with "bedrock-mantle.us-gov-" host
                    && ends_with ".api.aws" host
                | None -> false)
            | None -> false)
      in
      if is_govcloud then static_gov_model_catalog ()
      else static_model_catalog ()

let bedrock_capabilities provider : C.provider_capabilities =
  { reasoning_summaries = true;
    image_generation = false;
    web_search = provider.bedrock_endpoint = Mantle;
    external_web_access = false;
    remote_compaction = Info.V2 }

let bedrock_approval_review_preferred_model provider =
  match provider.bedrock_endpoint with
  | Mantle -> "openai.gpt-5.6-luna"
  | Runtime -> "global.openai.gpt-5.6-luna"

let bedrock_memory_extraction_preferred_model =
  bedrock_approval_review_preferred_model

let bedrock_memory_consolidation_preferred_model provider =
  match provider.bedrock_endpoint with
  | Mantle -> "openai.gpt-5.6-terra"
  | Runtime -> "global.openai.gpt-5.6-terra"

(* auth_manager(): only command/managed sources expose it. *)
let bedrock_provider_auth_manager provider =
  match bedrock_provider_auth_source provider with
  | Command_bearer_token | Managed_bearer_token | Managed_access_keys ->
      provider.bedrock_auth_manager
  | Credential_export | Configured_aws_profile | Env_bearer_token
  | Env_aws_credentials | Aws_sdk ->
      None

let bedrock_is_recoverable_auth_error provider error =
  (match error with Transport_http { status = 401; _ } -> true | _ -> false)
  || (bedrock_uses_aws_auth_recovery provider
     && is_refreshable_auth_error error)

let bedrock_auth_recovery_messages provider =
  if bedrock_uses_aws_auth_recovery provider then
    Some
      { C.started = "AWS session has expired. Reauthenticating...";
        succeeded = "Signed in with AWS." }
  else None

type provider_unauthorized_recovery = Not_configured | Recovered

(* recover_from_unauthorized: hold the export guard across both
   steps so concurrent callers share recovery; the permit is
   acquired before either refresh runs. *)
let bedrock_recover_from_unauthorized provider =
  if not (bedrock_uses_aws_auth_recovery provider) then Ok Not_configured
  else
    let export_refresh =
      match provider.bedrock_credential_export with
      | Some exporter -> (
          match credential_export_begin_refresh exporter with
          | None -> `Already_recovered
          | Some guard -> `Guard guard)
      | None -> `No_export
    in
    match export_refresh with
    | `Already_recovered -> Ok Recovered
    | (`Guard _ | `No_export) as export_refresh -> (
        let policy = H.for_current_account provider.bedrock_policy in
        match H.acquire_for_unsupported_sdk policy with
        | Error denied ->
            (match export_refresh with
            | `Guard guard -> credential_export_refresh_drop guard
            | _ -> ());
            Error (Fatal_error (H.network_policy_denied_display denied))
        | Ok permit ->
            let run () =
              let recovery_result =
                match provider.bedrock_auth_recovery with
                | Some recovery -> aws_auth_recovery_refresh recovery
                | None -> Ok ()
              in
              match recovery_result with
              | Error _ as e ->
                  (match export_refresh with
                  | `Guard guard -> credential_export_refresh_drop guard
                  | _ -> ());
                  e
              | Ok () -> (
                  match export_refresh with
                  | `Guard guard -> credential_export_refresh guard
                  | _ -> Ok ())
            in
            (match H.permit_run permit (run ()) with
            | Error denied ->
                Error (Fatal_error (H.network_policy_denied_display denied))
            | Ok (Ok ()) -> Ok Recovered
            | Ok (Error error) ->
                if
                  List.mem error.io_kind
                    [ "InvalidData";
                      "InvalidInput";
                      "NotFound";
                      "PermissionDenied" ]
                then Error (Invalid_request_error error.io_message)
                else Error (Io_error error)))

(* account_state: AmazonBedrock account, managed-credentials
   flag from the source, no OpenAI auth required. *)
type bedrock_account_state = {
  bedrock_uses_managed_credentials : bool;
  bedrock_requires_openai_auth : bool;
}

let bedrock_account_state provider =
  { bedrock_uses_managed_credentials =
      List.mem (bedrock_provider_auth_source provider)
        [ Managed_bearer_token; Managed_access_keys ];
    bedrock_requires_openai_auth = false }

let bedrock_map_api_error provider error =
  ignore provider;
  map_api_error error

(* models_manager: static, origin from the config catalog. *)
let bedrock_models_manager provider _codex_home config_catalog =
  let origin =
    if config_catalog <> None then Explicit_config_origin else Provider_origin
  in
  { static_auth_manager = None;
    static_catalog =
      (match config_catalog with
      | Some catalog -> normalize_bedrock_catalog catalog
      | None -> bedrock_default_model_catalog provider);
    static_origin = origin }

let bedrock_models_manager_without_cache provider config_catalog =
  bedrock_models_manager provider "" config_catalog

(* region.rs resolve_amazon_bedrock_region: independent of
   endpoint availability. *)
let resolve_amazon_bedrock_region ?getenv ?send ?export_run ?policy info
    manager =
  let provider =
    amazon_bedrock_provider_new ?getenv ?send ?export_run ?policy info manager
  in
  resolve_region (bedrock_loader provider)
    (bedrock_provider_auth_source provider)
    (bedrock_managed_auth provider) provider.bedrock_aws
    provider.bedrock_endpoint

(* ---------- gcp/mod.rs ---------- *)

let google_cloud_project_env_var = "GOOGLE_CLOUD_PROJECT"
let google_cloud_location_env_var = "GOOGLE_CLOUD_LOCATION"
let default_google_cloud_location = "global"

let gcp_credentials_unavailable_message =
  "Google Cloud credentials are unavailable or expired. Run `gcloud auth \
   application-default login` to reauthenticate."

(* vertex_base_url (shaping in Codex_bedrock; error arms mapped
   to the CodexErr variants upstream raises). *)
let vertex_base_url (info : Info.t) ~environment_project
    ~environment_location =
  match
    B.vertex_base_url info ~environment_project ~environment_location
  with
  | Ok _ as ok -> ok
  | Error message ->
      if starts_with "Missing environment variable:" message then
        Error (Env_var_error message)
      else Error (Invalid_request_error message)

type gcp_provider = {
  gcp_info : Info.t;
  gcp_auth_manager : E.auth_manager option;
  gcp_getenv : string -> string option;
}

let gcp_provider_new ?(getenv = Sys.getenv_opt)
    ?(create_command =
      fun _info _manager -> E.make_auth_manager ~has_external_auth:true ())
    ?(create_gcp = fun _info -> E.make_auth_manager ()) (info : Info.t)
    (manager : E.auth_manager option) =
  { gcp_info = info;
    gcp_auth_manager =
      E.auth_manager_for_provider manager info ~shared:E.process_shared_state
        ~create_command ~create_gcp;
    gcp_getenv = getenv }

let gcp_provider_info provider = provider.gcp_info

let gcp_provider_auth provider =
  match provider.gcp_auth_manager with
  | Some manager -> manager.E.auth ()
  | None -> None

let gcp_runtime_base_url provider =
  match provider.gcp_info.base_url with
  | Some base_url -> Ok (Some base_url)
  | None ->
      Result.map Option.some
        (vertex_base_url provider.gcp_info
           ~environment_project:
             (provider.gcp_getenv google_cloud_project_env_var)
           ~environment_location:
             (provider.gcp_getenv google_cloud_location_env_var))

let gcp_api_provider provider =
  match gcp_runtime_base_url provider with
  | Error _ as e -> e
  | Ok base_url ->
      Ok
        (Info.to_api_provider { provider.gcp_info with Info.base_url }
           ~auth_mode:None)

let gcp_capabilities : C.provider_capabilities =
  { reasoning_summaries = false;
    image_generation = false;
    web_search = false;
    external_web_access = false;
    remote_compaction = Info.V2 }

(* TODO upstream: switch Guardian to gpt-5.6-luna once it is
   available on GCP. *)
let gcp_approval_review_preferred_model = "gpt-6-luna"
let gcp_memory_extraction_preferred_model = "gpt-6-luna"
let gcp_memory_consolidation_preferred_model = "gpt-6.1-terra"

let gcp_provider_auth_manager provider = provider.gcp_auth_manager

type gcp_account_state = {
  gcp_account : string;
  gcp_requires_openai_auth : bool;
}

let gcp_account_state =
  { gcp_account = "gcp"; gcp_requires_openai_auth = false }

(* api_auth: missing auth is the credentials-unavailable
   InvalidRequest; otherwise the configured resolver. *)
let gcp_api_auth provider =
  match gcp_provider_auth provider with
  | None -> Error (Invalid_request_error gcp_credentials_unavailable_message)
  | Some auth -> (
      match E.resolve_provider_auth (Some auth) provider.gcp_info with
      | Error message -> Error (Fatal_error message)
      | Ok auth_provider -> Ok auth_provider)

let gcp_catalog_slugs = B.gcp_catalog_slugs

(* models_manager_without_cache: bundled catalog filtered to the
   Vertex slugs (explicit catalogs keep their models), then
   every model shaped (persistent effort, Fast tiers, apply_patch,
   gpt-6.3-astra audio). *)
let gcp_models_manager_without_cache provider config_catalog =
  let origin =
    if config_catalog <> None then Explicit_config_origin else Provider_origin
  in
  let catalog =
    match config_catalog with
    | Some catalog -> catalog
    | None -> (
        match Models.bundled_models () with
        | Ok models ->
            List.filter
              (fun model -> List.mem model.Models.slug gcp_catalog_slugs)
              models
        | Error _ -> [])
  in
  { static_auth_manager = provider.gcp_auth_manager;
    static_catalog = List.map B.gcp_shape_model catalog;
    static_origin = origin }

let gcp_models_manager provider _codex_home config_catalog =
  gcp_models_manager_without_cache provider config_catalog
