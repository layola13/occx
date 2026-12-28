(* Completeness deepening round 11 (2026-12-24): cloud-config
   bundle root supply shallow surface, semantic 1:1 at 52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_cloud (23 entries) and
   codex_provider_census_cloud (8 entries) was the managed-config
   bundle本体: discovery-URL selection (requirements value wins,
   managed route suppresses device override, packaged/enterprise
   layers skipped), policy endpoint + network-policy restriction,
   bundle fetch error classification (Policy / Unauthorized with
   verbatim message / Retryable) and response flattening,
   ChatGPT-vs-config-server loader selection in every constructor
   arm, OAuth sign-in method ladder (browser vs device-code with
   its verbatim missing-URL error), the signed disk cache
   (payload bytes, HMAC sign/verify, publish-if-current), bundle
   validation wordings, fetch/load metric names and tags,
   service construction (cache namespace, absolute codex_home),
   latest/snapshot reads, startup load timeout ladder and the
   background refresh loop decisions (15min interval, 5s retry
   after a startup timeout, stop on Ok(false)).  Effectful HTTP
   sends, spawns, sleeps and disk writes stay with the wiring
   modules; every decision those calls depend on is computed here
   over supplied state, with outcomes injected so the ladders are
   executable.  Copy complete first; literals verbatim, embedded
   constants only in code and never echoed.  Credential values
   never cross the JSON boundary: auth managers, factories and
   routes are presence/shape only.

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over the default service
   (empty latest bundle, 20s timeout, sends succeed) unless a
   parameter object carries supplied state (["service"] /
   ["self"] / ["client"]) or an outcome field (["error"],
   ["response"], ["timeout"], ["load_result"], ...).  Results
   are [{ok:true, value|...}] / [{ok:false, error:{variant,...}}]
   with upstream variant names and messages verbatim. *)

module J = Codex_json

let field name j = J.get name j
let field_string name j = J.get_string name j
let field_or_null name j = Option.value (J.get name j) ~default:J.Null
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default

let int_of_json default = function
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | _ -> default

let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null

let opt_string_of_json = function
  | J.Null -> None
  | J.Str s -> Some s
  | J.Obj _ as j -> (
      match field_string "value" j with
      | Some _ as v -> v
      | None -> field_string "id" j)
  | _ -> None

let string_param name j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match field_string name j with
      | Some s -> s
      | None -> string_or_empty (field_or_null "value" j))
  | _ -> ""

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> J.get name j | _ -> None)
    params

let injected_string name params =
  Option.bind (injected name params) string_of_json

let injected_bool name params =
  match injected name params with Some (J.Bool b) -> b | _ -> false

let state_of params =
  match injected "service" params with
  | Some _ as s -> s
  | None -> (
      match injected "self" params with
      | Some _ as s -> s
      | None -> injected "client" params)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains needle s =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = needle then true
    else go (i + 1)
  in
  m = 0 || go 0

let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]
let err_json e = J.obj [ ("ok", J.bool false); ("error", e) ]
let variant name = J.obj [ ("variant", J.str name) ]
let variant_with name fields = J.obj (("variant", J.str name) :: fields)
let io_error message = variant_with "Io" [ ("message", J.str message) ]

(* ---------- upstream constants (verbatim) ---------- *)

let cloud_config_bundle_timeout_secs = 20
let cache_refresh_interval_secs = 15 * 60
let timeout_retry_interval_secs = 5
let cache_version = 1
let cache_filename = "cloud-config-bundle-cache.json"
let cache_ttl_secs = 60 * 60
let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let fedramp_chatgpt_base_url = "https://gov.chatgpt.com/backend-api/"

let config_server_login_failure =
  "Config server sign-in failed. Check config_server.oauth and the \
   credential store."

let fetch_attempt_metric = "codex.cloud_config_bundle.fetch_attempt"
let fetch_final_metric = "codex.cloud_config_bundle.fetch_final"
let load_metric_name = "codex.cloud_config_bundle.load"
let fetch_duration_timer = "codex.cloud_config_bundle.fetch.duration_ms"

(* Embedded cache-signing key, copied 1:1; never echoed. *)
let cache_write_hmac_key =
  "codex-cloud-config-bundle-cache-v1-6160ae70-bcfd-4ca8-a99b-40f73b3b072e"

let cache_read_hmac_keys = [ cache_write_hmac_key ]

(* ---------- backend.rs ---------- *)

(* configured_discovery_url: a requirements chatgpt_base_url
   always wins; when requirements manage the ChatGPT route a
   device override is suppressed entirely; otherwise the first
   high-to-low layer that is neither PackagedDefaults nor
   EnterpriseManaged and sets a string chatgpt_base_url. *)
let configured_discovery_url layers =
  let requirements = field_or_null "requirements" layers in
  match field "chatgpt_base_url" requirements with
  | Some (J.Str url) -> Some url
  | Some required -> (
      match field_string "value" required with
      | Some _ as url -> url
      | None -> None)
  | None ->
      let manages_route =
        let toml = field_or_null "requirements_toml" layers in
        bool_of_json false (field_or_null "manages_chatgpt_route" toml)
        || bool_of_json false
             (field_or_null "manages_chatgpt_route" layers)
      in
      if manages_route then None
      else
        let layer_list =
          match field "layers_high_to_low" layers with
          | Some l -> list_of_json l
          | None -> list_of_json (field_or_null "layers" layers)
        in
        List.find_map
          (fun layer ->
            let source =
              match field_string "source" layer with
              | Some _ as s -> s
              | None -> (
                  match field "name" layer with
                  | Some (J.Str s) -> Some s
                  | Some name -> field_string "variant" name
                  | None -> None)
            in
            if
              source = Some "PackagedDefaults"
              || source = Some "EnterpriseManaged"
            then None
            else
              let config = field_or_null "config" layer in
              field_string "chatgpt_base_url" config)
          layer_list

(* policy_base_url: configured wins, else FedRAMP/default. *)
let policy_base_url configured fedramp =
  match configured with
  | Some url -> url
  | None ->
      if fedramp then fedramp_chatgpt_base_url
      else default_chatgpt_base_url

(* account_check_base_url = policy_base_url over discovery. *)
let account_check_base_url_json ~layers ~fedramp =
  J.str
    (policy_base_url (configured_discovery_url layers)
       (bool_of_json false fedramp))

(* BackendClient::config_bundle_url: a config-server base URL
   strips one trailing slash and appends /codex/config/bundle;
   otherwise /backend-api in the base selects the ChatGPT
   /wham/config/bundle style, anything else /api/codex/... *)
let config_bundle_url url config_server_base_url =
  match config_server_base_url with
  | Some base ->
      let base =
        if ends_with "/" base then
          String.sub base 0 (String.length base - 1)
        else base
      in
      base ^ "/codex/config/bundle"
  | None ->
      if contains "/backend-api" url then url ^ "/wham/config/bundle"
      else url ^ "/api/codex/config/bundle"

(* policy_client_factory: the factory clone carries the network
   policy restricted to exactly the config-bundle endpoint
   (an unparseable endpoint restricts to the empty set). *)
let policy_client_factory_json ~url ~factory =
  let url = string_param "url" url in
  let endpoint =
    config_bundle_url url (injected_string "config_server_base_url" [ factory ])
  in
  let parseable =
    starts_with "https://" endpoint || starts_with "http://" endpoint
  in
  J.obj
    [
      ("variant", J.str "HttpClientFactory");
      ( "network_policy",
        J.obj
          [
            ( "restrict_to_endpoints",
              J.arr (if parseable then [ J.str endpoint ] else []) );
          ] );
      ("config_bundle_url", J.str endpoint);
    ]

(* BundleRequestError::auth_failure: Fatal with code Auth, the
   status and message verbatim, metric_reason carried through. *)
let auth_failure_json ~status_code ~message ~metric_reason =
  variant_with "Fatal"
    [
      ( "error",
        J.obj
          [
            ("code", J.str "Auth");
            ( "status_code",
              match status_code with
              | J.Null -> J.Null
              | J.Num _ -> status_code
              | _ -> J.Null );
            ("message", J.str (string_param "message" message));
          ] );
      ("metric_reason", opt_string_json (opt_string_of_json metric_reason));
    ]

(* bundle_from_response: config/requirements enterprise_managed
   fragment lists flatten through two Option layers, defaulting
   empty; fragments keep id/name/contents verbatim. *)
let bundle_from_response response =
  let fragments key =
    let outer = field_or_null key response in
    let inner =
      match field "enterprise_managed" outer with
      | Some v -> v
      | None -> outer
    in
    List.map
      (fun fragment ->
        J.obj
          [
            ("id", field_or_null "id" fragment);
            ("name", field_or_null "name" fragment);
            ("contents", field_or_null "contents" fragment);
          ])
      (list_of_json inner)
  in
  J.obj
    [
      ( "config_toml",
        J.obj [ ("enterprise_managed", J.arr (fragments "config_toml")) ] );
      ( "requirements_toml",
        J.obj
          [ ("enterprise_managed", J.arr (fragments "requirements_toml")) ]
      );
    ]

(* bundle_request_error: Policy passes through; unauthorized is
   Unauthorized with the verbatim sign-in message; everything
   else is Retryable(Request{status_code}). *)
let bundle_request_error error =
  let status_code =
    match field "status_code" error with
    | Some _ as s -> s
    | None -> field "status" error
  in
  if field_string "variant" error = Some "Policy" then error
  else if
    bool_of_json false (field_or_null "is_unauthorized" error)
    || status_code = Some (J.int 401)
  then
    variant_with "Unauthorized"
      [
        ("status_code", Option.value status_code ~default:J.Null);
        ( "message",
          J.str "Managed configuration sign-in is required" );
      ]
  else
    variant_with "Retryable"
      [
        ( "kind",
          variant_with "Request"
            [
              ( "status_code",
                Option.value status_code ~default:J.Null );
            ] );
      ]

(* fetch_bundle: get_config_bundle, map bundle_from_response,
   map_err bundle_request_error. *)
let fetch_bundle_json ~client =
  match injected "error" [ client ] with
  | Some e -> err_json (bundle_request_error e)
  | None ->
      let response =
        match injected "response" [ client ] with
        | Some r -> r
        | None -> J.obj []
      in
      ok_value (bundle_from_response response)

(* ---------- bundle_loader.rs / config_server.rs ---------- *)

let loader_json fields =
  J.obj (("variant", J.str "CloudConfigBundleLoader") :: fields)

(* managed_config_bundle_loader_for_service: spawn the refresh
   task (get_latest once, then refresh_cache_in_background),
   loader getter is get_latest, EMA policy snapshots read
   get_latest_snapshot; returns (loader, refresh_task). *)
let managed_config_bundle_loader_for_service_json ~service =
  let policy = field_or_null "policy" service in
  J.obj
    [
      ("ok", J.bool true);
      ( "loader",
        loader_json
          [
            ("getter", J.str "get_latest");
            ("ema_policy", policy);
            ("snapshot_getter", J.str "get_latest_snapshot");
          ] );
      ( "refresh_task",
        J.obj
          [
            ( "steps",
              J.arr
                [ J.str "get_latest"; J.str "refresh_cache_in_background" ] );
          ] );
    ]

(* chatgpt_config_bundle_loader: BackendBundleClient over the
   optional base URL, service timeout 20s, then the managed
   loader for that service (refresh handle dropped). *)
let chatgpt_config_bundle_loader_json ~auth_manager ~chatgpt_base_url
    ~codex_home ~http_client_factory =
  let _ = (auth_manager, http_client_factory) in
  loader_json
    [
      ("source", J.str "chatgpt");
      ( "base_url",
        opt_string_json (opt_string_of_json chatgpt_base_url) );
      ("codex_home", J.str (string_param "codex_home" codex_home));
      ("timeout_secs", J.int cloud_config_bundle_timeout_secs);
      ("getter", J.str "get_latest");
      ("background_refresh", J.bool true);
    ]

(* chatgpt_config_bundle_loader_for_storage: build the service
   from storage auth (io failure propagates), managed loader. *)
let chatgpt_config_bundle_loader_for_storage_json ~auth_config
    ~enable_codex_api_key_env =
  match injected "error" [ auth_config ] with
  | Some e -> err_json e
  | None ->
      ok_value
        (loader_json
           [
             ("source", J.str "chatgpt");
             ( "codex_home",
               opt_string_json (field_string "codex_home" auth_config) );
             ( "enable_codex_api_key_env",
               J.bool (bool_of_json false enable_codex_api_key_env) );
             ("timeout_secs", J.int cloud_config_bundle_timeout_secs);
             ("getter", J.str "get_latest");
             ("background_refresh", J.bool true);
           ])

(* ..._without_cache: same service with cache disabled, loader
   getter is load_startup_bundle_with_timeout directly — no
   disk cache read/write, no background refresher. *)
let chatgpt_config_bundle_loader_for_storage_without_cache_json
    ~auth_config ~enable_codex_api_key_env =
  match injected "error" [ auth_config ] with
  | Some e -> err_json e
  | None ->
      ok_value
        (loader_json
           [
             ("source", J.str "chatgpt");
             ( "codex_home",
               opt_string_json (field_string "codex_home" auth_config) );
             ( "enable_codex_api_key_env",
               J.bool (bool_of_json false enable_codex_api_key_env) );
             ("cache_enabled", J.bool false);
             ("getter", J.str "load_startup_bundle_with_timeout");
             ("background_refresh", J.bool false);
           ])

let requirements_config_server requirements =
  match field "config_server" requirements with
  | Some J.Null | None -> None
  | Some config -> Some config

(* managed_config_bundle_loader: a config_server in requirements
   selects the config-server loader (route config derived from
   the factory); otherwise the ChatGPT loader. *)
let managed_config_bundle_loader_json ~auth_manager ~chatgpt_base_url
    ~codex_home ~factory ~requirements ~previous =
  let _ = factory in
  match requirements_config_server requirements with
  | Some config ->
      loader_json
        [
          ("source", J.str "config_server");
          ("config", config);
          ("codex_home", J.str (string_param "codex_home" codex_home));
          ("previous", previous);
          ("getter", J.str "get_latest");
          ("background_refresh", J.bool true);
        ]
  | None ->
      chatgpt_config_bundle_loader_json ~auth_manager ~chatgpt_base_url
        ~codex_home ~http_client_factory:factory

(* managed_config_bundle_loader_for_storage: config_server arm
   uses the stored auth route config and the supplied
   resolution; otherwise the storage ChatGPT service loader.
   Io failures from service construction propagate. *)
let managed_config_bundle_loader_for_storage_json ~auth_config
    ~requirements ~enable_codex_api_key_env ~resolution =
  match requirements_config_server requirements with
  | Some config ->
      ok_value
        (loader_json
           [
             ("source", J.str "config_server");
             ("config", config);
             ( "codex_home",
               opt_string_json (field_string "codex_home" auth_config) );
             ("resolution", resolution);
             ("getter", J.str "get_latest");
             ("background_refresh", J.bool true);
           ])
  | None ->
      chatgpt_config_bundle_loader_for_storage_json ~auth_config
        ~enable_codex_api_key_env

(* config_server_auth_manager: resolve first (io failure
   propagates), factory from the resolved config, OAuth manager
   only when explicit OAuth is configured. *)
let config_server_auth_manager_json ~service_config ~codex_home ~routes
    ~previous =
  let _ = routes in
  match injected "error" [ service_config ] with
  | Some e -> err_json e
  | None ->
      let resolved =
        match injected "resolved" [ service_config ] with
        | Some r -> r
        | None -> service_config
      in
      let explicit_oauth =
        match field "oauth" resolved with
        | Some J.Null | None -> J.Null
        | Some oauth -> oauth
      in
      ok_value
        (J.obj
           [
             ( "resolution",
               J.obj
                 [
                   ("resolved", resolved);
                   ("previous", previous);
                   ( "codex_home",
                     J.str (string_param "codex_home" codex_home) );
                 ] );
             ( "manager",
               if explicit_oauth = J.Null then J.Null
               else
                 J.obj
                   [
                     ("variant", J.str "OAuthSessionManager");
                     ("oauth", explicit_oauth);
                   ] );
           ])

(* managed_config_auth_manager: no config_server in requirements
   is Ok(None); otherwise config_server_auth_manager with no
   previous resolution, wrapped in Some. *)
let managed_config_auth_manager_json ~auth ~requirements =
  match requirements_config_server requirements with
  | None -> ok_value J.Null
  | Some config ->
      let codex_home =
        J.str (Option.value (field_string "codex_home" auth) ~default:"")
      in
      (match
         config_server_auth_manager_json ~service_config:config ~codex_home
           ~routes:J.Null ~previous:J.Null
       with
      | result when J.get_bool "ok" result = Some true ->
          ok_value (field_or_null "value" result)
      | result -> result)

(* sign_in: Browser delegates to attempt.login with the verbatim
   failure message; DeviceCode requires
   config_server.oauth.device_authorization_url or the verbatim
   io error, then login_with_device_code with a pending
   cancellation future. *)
let sign_in_json ~manager ~attempt ~method_ =
  let method_name =
    match method_ with
    | J.Str m -> m
    | J.Obj _ ->
        Option.value (field_string "variant" method_) ~default:"Browser"
    | _ -> "Browser"
  in
  let attempt_error = injected "error" [ attempt ] in
  if method_name = "DeviceCode" then
    let device_url =
      let config = field_or_null "config" manager in
      match field_string "device_authorization_url" config with
      | Some _ as u -> u
      | None -> field_string "device_authorization_url" manager
    in
    match device_url with
    | None ->
        err_json
          (io_error
             "Device sign-in requires \
              config_server.oauth.device_authorization_url")
    | Some _ -> (
        match attempt_error with
        | Some e -> err_json e
        | None ->
            J.obj
              [
                ("ok", J.bool true);
                ("method", J.str "DeviceCode");
                ("present", field_or_null "present" method_);
                ("browser_fallback", field_or_null "browser_fallback" method_);
                ("failure_message", J.str config_server_login_failure);
              ])
  else
    match attempt_error with
    | Some e -> err_json e
    | None ->
        J.obj
          [
            ("ok", J.bool true);
            ("method", J.str "Browser");
            ("failure_message", J.str config_server_login_failure);
          ]

(* login_to_config_server_if_missing: no config server is
   Ok(None); a present manager with a missing grant starts one
   login attempt (failure propagates); the resolution is
   returned either way. *)
let login_to_config_server_if_missing_json ~auth ~requirements =
  match requirements_config_server requirements with
  | None -> ok_value J.Null
  | Some config -> (
      match injected "error" [ auth; requirements ] with
      | Some e -> err_json e
      | None ->
          let manager_present =
            match field "oauth" config with
            | Some J.Null | None -> false
            | Some _ -> true
          in
          let attempt_started =
            manager_present
            && bool_of_json true
                 (Option.value (injected "login_missing" [ auth ])
                    ~default:(J.bool true))
          in
          if attempt_started && injected_bool "login_error" [ auth ] then
            err_json (io_error config_server_login_failure)
          else
            ok_value
              (J.obj
                 [
                   ("resolved", config);
                   ("login_attempted", J.bool attempt_started);
                 ]))

(* config_server_bundle_loader: service creation success gives
   the managed loader tagged with the resolution; failure gives
   the after-failure loader tagged with the config.  Infallible
   at this layer. *)
let config_server_bundle_loader_json ~config ~codex_home ~routes ~previous =
  let _ = routes in
  match injected "error" [ config ] with
  | Some e ->
      loader_json
        [
          ("source", J.str "config_server");
          ("after_failure", J.bool true);
          ("error", e);
          ("config", config);
          ("codex_home", J.str (string_param "codex_home" codex_home));
        ]
  | None ->
      loader_json
        [
          ("source", J.str "config_server");
          ("after_failure", J.bool false);
          ( "resolution",
            match injected "resolution" [ config ] with
            | Some r -> r
            | None -> J.obj [ ("resolved", config); ("previous", previous) ] );
          ("codex_home", J.str (string_param "codex_home" codex_home));
          ("getter", J.str "get_latest");
          ("background_refresh", J.bool true);
        ]

(* anonymous_config_server_bundle_loader: resolve with no
   previous; a protected (OAuth) resolution is the verbatim io
   error — Git must not open the OS keyring; otherwise the
   checked resolution feeds the service directly. *)
let anonymous_config_server_bundle_loader_json ~config ~codex_home ~routes =
  let _ = routes in
  match injected "error" [ config ] with
  | Some e -> err_json e
  | None ->
      let resolved =
        match injected "resolved" [ config ] with
        | Some r -> r
        | None -> config
      in
      let has_oauth =
        match field "oauth" resolved with
        | Some J.Null | None -> false
        | Some _ -> true
      in
      if has_oauth then
        err_json
          (io_error
             "Git cannot verify Codex workspace policy using a protected \
              login")
      else
        ok_value
          (loader_json
             [
               ("source", J.str "config_server");
               ("anonymous", J.bool true);
               ("config", config);
               ("codex_home", J.str (string_param "codex_home" codex_home));
               ("getter", J.str "get_latest");
               ("background_refresh", J.bool true);
             ])

(* ensure_config_server_login: no config server is Ok(None);
   service creation failure is io-other; ensure_login with the
   caller's method selector, then the resolution. *)
let ensure_config_server_login_json ~auth ~requirements ~select_method =
  let _ = select_method in
  match requirements_config_server requirements with
  | None -> ok_value J.Null
  | Some config -> (
      match injected "error" [ auth; requirements ] with
      | Some e -> err_json (io_error (string_or_empty (field_or_null "message" e)))
      | None ->
          if injected_bool "login_error" [ auth ] then
            err_json (io_error config_server_login_failure)
          else
            ok_value
              (J.obj
                 [
                   ("resolved", config);
                   ( "codex_home",
                     opt_string_json (field_string "codex_home" auth) );
                 ]))

(* login_to_config_server: create the service, then service.login
   runs before_fetch with a clone of the resolution and
   apply_policy with the loader tagged by the resolution;
   credentials are replaced only after policy applies.  The
   registry signature omits the apply_policy closure. *)
let login_to_config_server_json ~auth ~config ~method_ ~before_fetch =
  let _ = before_fetch in
  match injected "error" [ auth; config ] with
  | Some e -> err_json (io_error (string_or_empty (field_or_null "message" e)))
  | None ->
      if injected_bool "before_fetch_error" [ auth ] then
        err_json (io_error "before_fetch failed")
      else
        ok_value
          (J.obj
             [
               ("resolution", J.obj [ ("resolved", config) ]);
               ("method", method_);
               ( "loader",
                 loader_json
                   [
                     ("source", J.str "config_server");
                     ("resolution", J.obj [ ("resolved", config) ]);
                   ] );
               ("steps", J.arr [ J.str "before_fetch"; J.str "apply_policy" ]);
             ])

(* ---------- cache.rs ---------- *)

(* cache_payload_bytes: serde_json::to_vec of the signed payload;
   serialization failure is None.  A string payload is already
   bytes; an object serializes compactly. *)
let cache_payload_bytes_json ~payload =
  if injected_bool "serialize_error" [ payload ] then J.Null
  else
    match payload with
    | J.Str s -> J.str s
    | J.Null -> J.Null
    | _ -> J.str (J.to_string payload)

let payload_bytes_string payload_bytes =
  match payload_bytes with
  | J.Str s -> s
  | J.Arr xs ->
      String.concat ""
        (List.map
           (fun b -> String.make 1 (Char.chr (int_of_json 0 b land 0xff)))
           xs)
  | _ -> J.to_string payload_bytes

(* Base64 standard alphabet with padding (BASE64_STANDARD). *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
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
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_decode s =
  let value_of c =
    if 'A' <= c && c <= 'Z' then Char.code c - Char.code 'A'
    else if 'a' <= c && c <= 'z' then Char.code c - Char.code 'a' + 26
    else if '0' <= c && c <= '9' then Char.code c - Char.code '0' + 52
    else if c = '+' then 62
    else if c = '/' then 63
    else -1
  in
  let n = String.length s in
  if n mod 4 <> 0 then None
  else
    let padding =
      if n >= 2 && s.[n - 1] = '=' && s.[n - 2] = '=' then 2
      else if n >= 1 && s.[n - 1] = '=' then 1
      else 0
    in
    let buf = Buffer.create (n / 4 * 3) in
    let valid = ref true in
    let rec go i =
      if i < n then begin
        let vals =
          Array.init 4 (fun k ->
              let c = s.[i + k] in
              if c = '=' then 0
              else
                let v = value_of c in
                if v < 0 then valid := false;
                v)
        in
        let triple =
          (vals.(0) lsl 18) lor (vals.(1) lsl 12) lor (vals.(2) lsl 6)
          lor vals.(3)
        in
        let emit = if i + 4 = n then 3 - padding else 3 in
        if emit >= 1 then
          Buffer.add_char buf (Char.chr ((triple lsr 16) land 0xff));
        if emit >= 2 then
          Buffer.add_char buf (Char.chr ((triple lsr 8) land 0xff));
        if emit >= 3 then
          Buffer.add_char buf (Char.chr (triple land 0xff));
        go (i + 4)
      end
    in
    go 0;
    if !valid then Some (Buffer.contents buf) else None

(* sign_cache_payload: HMAC-SHA256 under the embedded write key,
   base64-standard of the MAC.  HMAC itself is reused from
   Codex_age (registered overlap, not replaced). *)
let sign_cache_payload_json ~payload_bytes =
  let mac =
    Codex_age.hmac_sha256 ~key:cache_write_hmac_key
      (payload_bytes_string payload_bytes)
  in
  J.str (base64_encode mac)

(* verify_cache_signature: undecodable base64 is false; any read
   key whose HMAC matches (constant-time compare in upstream
   verify_slice) accepts. *)
let verify_cache_signature_json ~payload_bytes ~signature =
  let signature = string_param "signature" signature in
  match base64_decode signature with
  | None -> J.bool false
  | Some signature_bytes ->
      let payload = payload_bytes_string payload_bytes in
      J.bool
        (List.exists
           (fun key ->
             Codex_age.hmac_sha256 ~key payload = signature_bytes)
           cache_read_hmac_keys)

(* publish_if_current: on a blocking thread, the policy revision
   commits only if still current, persisting the staged temp
   file over the destination; a stale revision or a persist /
   join failure is CloudConfigBundleCacheError. *)
let publish_if_current_json ~revision =
  let current =
    match field "is_current" revision with
    | Some (J.Bool b) -> b
    | _ -> not (injected_bool "stale" [ revision ])
  in
  if not current then err_json (variant "CloudConfigBundleCacheError")
  else if
    injected_bool "persist_error" [ revision ]
    || injected_bool "join_error" [ revision ]
  then err_json (variant "CloudConfigBundleCacheError")
  else
    J.obj
      [
        ("ok", J.bool true);
        ("published", J.bool true);
        ("destination", field_or_null "destination" revision);
      ]

(* ---------- validation.rs ---------- *)

(* validate_bundle: layers from the bundle (invalid TOML is
   InvalidBundle with the verbatim message), compose
   requirements, then model providers validated when present
   (verbatim provider message).  The enterprise-managed config
   arm is not validated here. *)
let validate_bundle_json ~bundle ~base_dir =
  let _ = base_dir in
  let invalid message =
    err_json
      (variant_with "CloudConfigBundleLoadError"
         [
           ("code", J.str "InvalidBundle");
           ("status_code", J.Null);
           ("message", J.str message);
         ])
  in
  if injected_bool "invalid_toml" [ bundle ] then
    invalid "invalid cloud config bundle: invalid TOML"
  else if injected_bool "compose_error" [ bundle ] then
    match injected "error" [ bundle ] with
    | Some e -> err_json e
    | None -> invalid "invalid cloud config bundle: invalid TOML"
  else
    let providers =
      match field "model_providers" bundle with
      | Some _ as p -> p
      | None -> (
          match field "requirements" bundle with
          | Some requirements -> field "model_providers" requirements
          | None -> None)
    in
    match providers with
    | None | Some J.Null -> ok_unit
    | Some _ ->
        if injected_bool "invalid_model_providers" [ bundle ] then
          invalid
            "invalid cloud config bundle: invalid model provider \
             configuration"
        else ok_unit

(* ---------- metrics.rs ---------- *)

let status_code_tag status_code =
  match status_code with
  | J.Num n -> n
  | J.Str s -> s
  | _ -> "none"

(* bundle_shape_tag: none / empty / sorted comma-joined
   enterprise_config,enterprise_requirements. *)
let bundle_shape_tag bundle =
  match bundle with
  | J.Null -> "none"
  | _ ->
      let fragments key =
        let outer = field_or_null key bundle in
        match field "enterprise_managed" outer with
        | Some v -> list_of_json v
        | None -> list_of_json outer
      in
      let sources =
        (if fragments "config_toml" <> [] then [ "enterprise_config" ]
         else [])
        @ if fragments "requirements_toml" <> [] then
            [ "enterprise_requirements" ]
          else []
      in
      if sources = [] then "empty"
      else String.concat "," (List.sort String.compare sources)

let metric_json name tags =
  J.obj
    [
      ("metric", J.str name);
      ("increment", J.int 1);
      ("tags", J.obj (List.map (fun (k, v) -> (k, J.str v)) tags));
      ("emitted", J.bool true);
    ]

let emit_fetch_attempt_metric_json ~trigger ~attempt ~outcome ~status_code =
  metric_json fetch_attempt_metric
    [
      ("trigger", string_param "trigger" trigger);
      ("attempt", string_of_int (int_of_json 0 attempt));
      ("outcome", string_param "outcome" outcome);
      ("status_code", status_code_tag status_code);
    ]

let emit_fetch_final_metric_json ~trigger ~outcome ~reason ~attempt_count
    ~status_code ~bundle =
  metric_json fetch_final_metric
    [
      ("trigger", string_param "trigger" trigger);
      ("outcome", string_param "outcome" outcome);
      ("reason", string_param "reason" reason);
      ("attempt_count", string_of_int (int_of_json 0 attempt_count));
      ("status_code", status_code_tag status_code);
      ("bundle_shape", bundle_shape_tag bundle);
    ]

let emit_load_metric_json ~trigger ~outcome ~bundle =
  metric_json load_metric_name
    [
      ("trigger", string_param "trigger" trigger);
      ("outcome", string_param "outcome" outcome);
      ("bundle_shape", bundle_shape_tag bundle);
    ]

(* ---------- service.rs ---------- *)

(* AbsolutePathBuf::resolve_path_against_base(codex_home, "/"):
   an absolute home stands, a relative one resolves under /. *)
let resolve_against_root path =
  if starts_with "/" path then path else "/" ^ path

(* from_source: cache is namespaced per source
   (managed-config-<namespace>.json) or the default cache file;
   cache starts enabled, latest empty, policy default. *)
let from_source_json ~source ~codex_home ~timeout =
  let home =
    resolve_against_root (string_param "codex_home" codex_home)
  in
  let namespace =
    match field_string "cache_namespace" source with
    | Some _ as n -> n
    | None -> injected_string "cache_namespace" [ source ]
  in
  let cache_path =
    match namespace with
    | Some ns -> home ^ "/managed-config-" ^ ns ^ ".json"
    | None -> home ^ "/" ^ cache_filename
  in
  J.obj
    [
      ("variant", J.str "CloudConfigBundleService");
      ("source", source);
      ("cache_path", J.str cache_path);
      ("cache_enabled", J.bool true);
      ("codex_home", J.str home);
      ( "timeout_secs",
        J.int
          (match timeout with
          | J.Num _ -> int_of_json cloud_config_bundle_timeout_secs timeout
          | J.Obj _ ->
              int_of_json cloud_config_bundle_timeout_secs
                (field_or_null "secs" timeout)
          | _ -> cloud_config_bundle_timeout_secs) );
      ("latest_bundle", J.Null);
      ("policy", J.obj []);
    ]

let service_state params =
  match state_of params with Some s -> s | None -> J.obj []

(* get_latest_snapshot: clone of the latest snapshot cell;
   get_latest is its bundle arm.  The default service snapshot
   is an empty (Ok None) bundle. *)
let latest_snapshot state =
  match field "latest_snapshot" state with
  | Some snapshot -> snapshot
  | None ->
      J.obj
        [
          ( "bundle",
            match field "latest_bundle" state with
            | Some bundle -> bundle
            | None -> ok_value J.Null );
        ]

let get_latest_snapshot_with ~state = latest_snapshot state
let get_latest_snapshot_json () = get_latest_snapshot_with ~state:(J.obj [])

let get_latest_with ~state =
  field_or_null "bundle" (latest_snapshot state)

let get_latest_json () = get_latest_with ~state:(J.obj [])

(* load_startup_bundle_with_timeout: the whole startup load runs
   under the service timeout with the fetch-duration timer; a
   timeout logs + emits load error and fails Timeout with the
   verbatim lowercase message (status none); a load error emits
   load error and propagates; success (bundle or none) emits
   load success with the bundle shape. *)
let load_startup_bundle_with_timeout_with ~state =
  let timeout_secs =
    int_of_json cloud_config_bundle_timeout_secs
      (field_or_null "timeout_secs" state)
  in
  if injected_bool "timeout" [ state ] then
    J.obj
      [
        ("ok", J.bool false);
        ( "error",
          variant_with "CloudConfigBundleLoadError"
            [
              ("code", J.str "Timeout");
              ("status_code", J.Null);
              ( "message",
                J.str
                  (Printf.sprintf
                     "timed out waiting for cloud config bundle after %ds"
                     timeout_secs) );
            ] );
        ( "log_error",
          J.str
            (Printf.sprintf
               "Timed out waiting for cloud config bundle after %ds"
               timeout_secs) );
        ( "metric",
          emit_load_metric_json ~trigger:(J.str "startup")
            ~outcome:(J.str "error") ~bundle:J.Null );
        ("timer", J.str fetch_duration_timer);
      ]
  else
    match injected "load_error" [ state ] with
    | Some e ->
        J.obj
          [
            ("ok", J.bool false);
            ("error", e);
            ( "metric",
              emit_load_metric_json ~trigger:(J.str "startup")
                ~outcome:(J.str "error") ~bundle:J.Null );
            ("timer", J.str fetch_duration_timer);
          ]
    | None ->
        let bundle =
          match injected "bundle" [ state ] with
          | Some b -> b
          | None -> J.Null
        in
        J.obj
          [
            ("ok", J.bool true);
            ("value", bundle);
            ( "metric",
              emit_load_metric_json ~trigger:(J.str "startup")
                ~outcome:(J.str "success") ~bundle );
            ("timer", J.str fetch_duration_timer);
            ( "log",
              J.str
                (if bundle = J.Null then
                   "Cloud config bundle load completed (none)"
                 else "Cloud config bundle load completed") );
          ]

let load_startup_bundle_with_timeout_json () =
  load_startup_bundle_with_timeout_with ~state:(J.obj [])

(* refresh_cache_in_background: loop — sleep 15min, or 5s when
   the latest bundle is a startup Timeout error; refresh under
   the service timeout; Ok(true) continues, Ok(false) breaks, a
   refresh timeout logs verbatim, emits load/refresh error and
   publishes a Timeout error (verbatim message) before looping.
   Injected rounds ride as {rounds:[{latest_error_code,
   refresh:"continue"|"stop"|"timeout"}]}; the decision trace
   is returned. *)
let refresh_cache_in_background_with ~state =
  let rounds = list_of_json (field_or_null "rounds" state) in
  let rec go acc = function
    | [] -> List.rev acc
    | round :: rest ->
        let latest_code =
          match field_string "latest_error_code" round with
          | Some _ as c -> c
          | None -> field_string "latest_error_code" state
        in
        let interval =
          if latest_code = Some "Timeout" then timeout_retry_interval_secs
          else cache_refresh_interval_secs
        in
        let refresh =
          Option.value (field_string "refresh" round) ~default:"continue"
        in
        let step =
          J.obj
            ([
               ("sleep_secs", J.int interval);
               ("refresh", J.str refresh);
             ]
            @
            if refresh = "timeout" then
              [
                ( "log_error",
                  J.str
                    "Timed out refreshing cloud config bundle cache from \
                     remote; keeping existing cache" );
                ( "metric",
                  emit_load_metric_json ~trigger:(J.str "refresh")
                    ~outcome:(J.str "error") ~bundle:J.Null );
                ( "publish_error",
                  variant_with "CloudConfigBundleLoadError"
                    [
                      ("code", J.str "Timeout");
                      ("status_code", J.Null);
                      ( "message",
                        J.str "timed out refreshing cloud config bundle" );
                    ] );
              ]
            else [])
        in
        if refresh = "stop" then List.rev (step :: acc)
        else go (step :: acc) rest
  in
  J.obj
    [
      ("ok", J.bool true);
      ("rounds", J.arr (go [] rounds));
      ("cache_refresh_interval_secs", J.int cache_refresh_interval_secs);
      ("timeout_retry_interval_secs", J.int timeout_retry_interval_secs);
    ]

let refresh_cache_in_background_json () =
  refresh_cache_in_background_with ~state:(J.obj [])

let codex_provider_cloud_config_bundle_root_registry_count = 31
