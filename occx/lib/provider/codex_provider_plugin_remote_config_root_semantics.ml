(* Completeness deepening round 14 (2026-12-25): remote plugin
   service config / scope root supply, semantic 1:1 at 52baeae.
   Transcribes the本体 the generic engine only pinned in
   codex_provider_surface_plugin / codex_provider_census_media_
   plugin for plugin-materialization/src/remote.rs
   (RemotePluginServiceConfig::for_current_account /
   with_cached_clients / authenticated_request,
   RemotePluginClientCache::for_test, RemotePluginScope::
   api_value / marketplace_display_name / telemetry_label,
   prepare_signing_key_request with its catalog request
   options) and remote_bundle.rs ValidatedRemotePluginBundle::
   plugin_version.

   The destination-origin gate runs before credentials are
   resolved, exactly as upstream; ensure_chatgpt_auth, the
   same-origin check and the scope spellings are reused from
   Codex_plugin_fetch / Codex_provider_plugin_root_semantics.
   Live HTTP sends stay with the wiring modules; every decision
   the request depends on is computed here over supplied state.
   Credential header values never cross the JSON boundary by
   value: sensitive headers are presence-only ("<redacted>").

   JSON boundary convention (as registered): [self] (service
   config, scope, validated bundle) is real module state unless
   a parameter object carries ["self"] / ["config"] / ["scope"]
   / ["bundle"], settable via the [set_*_json] helpers.
   Results are [{ok:true, value|...}] /
   [{ok:false, error:{variant,message}}]; scope spellings and
   plugin_version return the bare string. *)

module J = Codex_json
module R = Codex_provider_plugin_root_semantics
module F = Codex_plugin_fetch

let registry_count = 9
let codex_provider_plugin_remote_config_root_registry_count = registry_count

let remote_plugin_catalog_timeout_secs = 30

(* ---------- JSON helpers ---------- *)

let field name j = J.get name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let opt_string_json = function Some s -> J.str s | None -> J.Null
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]

let typed_error variant message =
  J.obj
    [ ("ok", J.bool false);
      ( "error",
        J.obj [ ("variant", J.str variant); ("message", J.str message) ] ) ]

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> field name j | _ -> None)
    params

let set_field name value = function
  | J.Obj fields -> J.obj ((name, value) :: List.remove_assoc name fields)
  | _ -> J.obj [ (name, value) ]

let string_param names j =
  match j with
  | J.Str s -> s
  | J.Obj _ ->
      let rec go = function
        | [] -> string_or_empty (Option.value (field "value" j) ~default:J.Null)
        | name :: rest -> (
            match field name j with
            | Some (J.Str s) -> s
            | _ -> go rest)
      in
      go names
  | _ -> ""

(* ---------- module state (self) ---------- *)

let default_config =
  J.obj
    [ ("chatgpt_base_url", J.str "");
      ("product_sku", J.str R.codex_product_sku);
      ("http_clients", J.obj [ ("identity", J.str "route-aware-client-pool") ]);
      ("runtime_auth", J.Null);
      ("signing_key_cache", J.obj [ ("identity", J.str "signing-key-cache") ]) ]

let current_config = ref default_config
let current_scope = ref R.Global
let current_bundle = ref (J.obj [ ("plugin_version", J.str "") ])
let client_cache_registry : (string * J.t) list ref = ref []
let fresh_counter = ref 0

let fresh_identity prefix =
  incr fresh_counter;
  Printf.sprintf "%s-%d" prefix !fresh_counter

let set_config_json config =
  current_config := config;
  ok_value config

let scope_of_json j =
  match j with
  | J.Str "Global" | J.Str "GLOBAL" -> Some R.Global
  | J.Str "User" | J.Str "USER" -> Some R.User
  | J.Str "Workspace" | J.Str "WORKSPACE" -> Some R.Workspace
  | J.Obj _ -> (
      match J.get_string "variant" j with
      | Some variant -> (
          match variant with
          | "Global" -> Some R.Global
          | "User" -> Some R.User
          | "Workspace" -> Some R.Workspace
          | _ -> None)
      | None -> (
          match J.get_string "scope" j with
          | Some scope -> (
              match scope with
              | "Global" | "GLOBAL" -> Some R.Global
              | "User" | "USER" -> Some R.User
              | "Workspace" | "WORKSPACE" -> Some R.Workspace
              | _ -> None)
          | None -> None))
  | _ -> None

let scope_name = function
  | R.Global -> "Global"
  | R.User -> "User"
  | R.Workspace -> "Workspace"

let set_scope_json scope =
  (match scope_of_json scope with
   | Some scope -> current_scope := scope
   | None -> ());
  ok_value (J.str (scope_name !current_scope))

let set_bundle_json bundle =
  current_bundle := bundle;
  ok_value bundle

let config_of_params params =
  match injected "config" params with
  | Some config -> config
  | None -> (
      match injected "self" params with
      | Some config -> config
      | None -> !current_config)

(* ---------- RemotePluginServiceConfig ---------- *)

let for_current_account config =
  let http_clients =
    Option.value (field "http_clients" config) ~default:(J.obj [])
  in
  let bound =
    match field "for_current_account" http_clients with
    | Some (J.Obj _ as bound) -> bound
    | _ ->
        let identity =
          Option.value (J.get_string "identity" http_clients)
            ~default:"route-aware-client-pool"
        in
        http_clients
        |> set_field "identity" (J.str (identity ^ "/current-account"))
        |> set_field "account_bound" (J.bool true)
  in
  set_field "http_clients" bound config

let with_cached_clients ~chatgpt_base_url ~product_sku ~runtime_auth ~cache =
  let factory =
    Option.value (field "factory" cache) ~default:(J.obj [])
  in
  let factory_identity =
    Option.value (J.get_string "identity" factory) ~default:"http-client-factory"
  in
  let supplied_clients =
    match field "clients" cache with
    | Some (J.Obj _ as clients) -> Some clients
    | _ -> None
  in
  let http_clients, cache_hit =
    match supplied_clients with
    | Some clients -> (clients, true)
    | None -> (
        match List.assoc_opt factory_identity !client_cache_registry with
        | Some clients -> (clients, true)
        | None ->
            (* RouteAwareClientPool::
               with_chatgpt_cloudflare_cookies_without_request_logging(
                 factory.with_sensitive_header_protection(),
                 ClientRouteClass::Api) *)
            let clients =
              J.obj
                [ ("identity", J.str (fresh_identity "route-aware-client-pool"));
                  ("kind", J.str "RouteAwareClientPool");
                  ("route_class", J.str "Api");
                  ("chatgpt_cloudflare_cookies", J.bool true);
                  ("request_logging", J.bool false);
                  ("sensitive_header_protection", J.bool true);
                  ("factory", factory) ]
            in
            client_cache_registry :=
              (factory_identity, clients) :: !client_cache_registry;
            (clients, false))
  in
  let config =
    J.obj
      [ ("chatgpt_base_url", J.str chatgpt_base_url);
        ( "product_sku",
          J.str (Option.value product_sku ~default:R.codex_product_sku) );
        ("http_clients", http_clients);
        ("runtime_auth", runtime_auth);
        ( "signing_key_cache",
          J.obj [ ("identity", J.str (fresh_identity "signing-key-cache")) ] );
        ("clients_cache_hit", J.bool cache_hit) ]
  in
  current_config := config;
  config

let for_test ~factory ~clients =
  (* OnceLock::from(clients): the fixture selector is installed
     already-initialized. *)
  J.obj
    [ ("factory", factory); ("clients", clients);
      ("clients_initialized", J.bool true) ]

(* ---------- authenticated request ladder ---------- *)

let sensitive_header name =
  let lower = String.lowercase_ascii name in
  lower = "authorization" || lower = "cookie" || lower = "x-api-key"
  || lower = "api-key" || String.length lower >= 6
     && String.sub lower (String.length lower - 6) 6 = "-token"

let redact_headers headers =
  match headers with
  | J.Obj fields ->
      J.obj
        (List.map
           (fun (name, value) ->
             if sensitive_header name then (name, J.str "<redacted>")
             else (name, value))
           fields)
  | other -> other

let headers_of_json j =
  match j with
  | J.Obj fields ->
      List.filter_map
        (fun (name, value) ->
          match value with J.Str v -> Some (name, v) | _ -> None)
        fields
  | _ -> []

let merge_headers base overlay =
  let merged =
    List.fold_left
      (fun acc (name, value) -> (name, value) :: List.remove_assoc name acc)
      base overlay
  in
  J.obj (List.map (fun (name, value) -> (name, J.str value)) (List.rev merged))

let auth_present auth =
  match auth with
  | J.Null -> false
  | J.Obj _ ->
      bool_of_json true
        (Option.value (field "present" auth) ~default:(J.bool true))
  | _ -> true

let auth_uses_codex_backend auth =
  match auth with
  | J.Obj _ ->
      bool_of_json true
        (Option.value (field "uses_codex_backend" auth) ~default:(J.bool true))
  | _ -> true

let ensure_chatgpt_auth auth =
  match
    F.ensure_chatgpt_auth ~has_auth:(auth_present auth)
      ~uses_codex_backend:(auth_uses_codex_backend auth)
  with
  | Ok () -> Ok ()
  | Error F.Auth_required ->
      Error "chatgpt authentication required for remote plugin catalog"
  | Error F.Unsupported_auth_mode ->
      Error
        "chatgpt authentication required for remote plugin catalog; api key \
         auth is not supported"
  | Error _ -> Error "chatgpt authentication required for remote plugin catalog"

(* prepare_authenticated_request: destination check before
   credential resolution, runtime destination validation,
   runtime slot gate, auth-provider resolution, account-bound
   transport selection, same-origin redirects, default headers
   on the request and auth headers returned separately. *)
let prepare_authenticated_request config method_ url auth =
  let base_url =
    Option.value (J.get_string "chatgpt_base_url" config) ~default:""
  in
  let service_config =
    F.service_config_create ~chatgpt_base_url:base_url
      ~product_sku:(J.get_string "product_sku" config)
      ~default_headers:[]
      ~runtime_auth_configured:(field "runtime_auth" config <> Some J.Null
                                && field "runtime_auth" config <> None)
  in
  match F.check_same_origin service_config url with
  | Error _ ->
      Error "authenticated plugin request must use the configured service origin"
  | Ok () -> (
      let runtime_auth = field "runtime_auth" config in
      let runtime_present =
        match runtime_auth with Some (J.Obj _) -> true | _ -> false
      in
      let runtime_destination_error =
        match runtime_auth with
        | Some runtime -> J.get_string "destination_error" runtime
        | None -> None
      in
      match runtime_destination_error with
      | Some message when runtime_present -> Error message
      | _ -> (
          let runtime_initialized =
            match runtime_auth with
            | Some runtime ->
                bool_of_json true
                  (Option.value (field "initialized" runtime)
                     ~default:(J.bool true))
            | None -> true
          in
          match
            R.authenticated_request_origin_decision ~same_origin:true
              ~runtime_present ~runtime_initialized
          with
          | Error message -> Error message
          | Ok () -> (
              let resolved_error =
                match auth with
                | J.Obj _ -> J.get_string "resolve_error" auth
                | _ -> None
              in
              match resolved_error with
              | Some message -> Error message
              | None ->
                  let runtime_resolved =
                    runtime_present
                    && bool_of_json true
                         (match runtime_auth with
                          | Some runtime ->
                              Option.value (field "resolved" runtime)
                                ~default:(J.bool true)
                          | None -> J.bool false)
                  in
                  let network_policy_match =
                    match runtime_auth with
                    | Some runtime ->
                        bool_of_json true
                          (Option.value (field "network_policy_match" runtime)
                             ~default:(J.bool true))
                    | None -> true
                  in
                  if runtime_resolved && not network_policy_match then
                    Error
                      "plugin credentials and transport must share the \
                       application network policy"
                  else
                    let default_headers =
                      headers_of_json
                        (Option.value (field "default_headers" config)
                           ~default:(J.obj []))
                    in
                    let auth_headers =
                      headers_of_json
                        (match auth with
                         | J.Obj _ ->
                             Option.value
                               (match field "auth_headers" auth with
                                | Some _ as h -> h
                                | None -> field "headers" auth)
                               ~default:(J.obj [])
                         | _ -> J.obj [])
                    in
                    let request =
                      J.obj
                        [ ("method", J.str method_);
                          ("url", J.str url);
                          ( "headers",
                            redact_headers
                              (merge_headers default_headers []) );
                          ("same_origin_redirects_only", J.bool true);
                          ( "transport",
                            J.str
                              (if runtime_resolved then
                                 "request_for_account"
                               else "request") );
                          ( "http_clients",
                            Option.value (field "http_clients" config)
                              ~default:J.Null ) ]
                    in
                    Ok (request, redact_headers (merge_headers [] auth_headers)))))

let with_catalog_request_options config request =
  let product_sku =
    Option.value (J.get_string "product_sku" config)
      ~default:R.codex_product_sku
  in
  let headers =
    headers_of_json (Option.value (field "headers" request) ~default:(J.obj []))
  in
  request
  |> set_field "timeout_secs" (J.int remote_plugin_catalog_timeout_secs)
  |> set_field "headers"
       (merge_headers headers [ (R.oai_product_sku_header, product_sku) ])

let authenticated_request config method_ url auth =
  match ensure_chatgpt_auth auth with
  | Error message -> Error message
  | Ok () -> (
      match prepare_authenticated_request config method_ url auth with
      | Error _ as e -> e
      | Ok (request, headers) ->
          let request_headers =
            headers_of_json
              (Option.value (field "headers" request) ~default:(J.obj []))
          in
          let auth_headers = headers_of_json headers in
          Ok
            (set_field "headers"
               (redact_headers (merge_headers request_headers auth_headers))
               request))

let prepare_signing_key_request config url auth =
  match ensure_chatgpt_auth auth with
  | Error _ -> Error "AuthenticationRequired"
  | Ok () -> (
      match prepare_authenticated_request config "GET" url auth with
      | Error _ -> Error "AuthenticationRequired"
      | Ok (request, headers) ->
          Ok (with_catalog_request_options config request, headers))

(* ---------- JSON adapters (registry entries) ---------- *)

let for_current_account_json () =
  let config = for_current_account !current_config in
  current_config := config;
  config

let with_cached_clients_json ~chatgpt_base_url ~product_sku ~runtime_auth
    ~cache =
  let product_sku =
    match product_sku with
    | J.Str sku -> Some sku
    | J.Obj _ -> J.get_string "value" product_sku
    | _ -> None
  in
  with_cached_clients
    ~chatgpt_base_url:(string_param [ "chatgpt_base_url" ] chatgpt_base_url)
    ~product_sku ~runtime_auth ~cache

let prepare_signing_key_request_json ~config ~url ~auth =
  match
    prepare_signing_key_request config (string_param [ "url" ] url) auth
  with
  | Ok (request, headers) ->
      J.obj
        [ ("ok", J.bool true); ("request", request); ("headers", headers) ]
  | Error variant ->
      typed_error variant "archive verification authentication required"

let plugin_version_json () =
  J.str
    (Option.value (J.get_string "plugin_version" !current_bundle)
       ~default:"")

let api_value_json () =
  J.str (R.remote_plugin_scope_api_value !current_scope)

let authenticated_request_json ~method_ ~url ~auth =
  let config = config_of_params [ method_; url; auth ] in
  let method_name =
    let raw = string_param [ "method" ] method_ in
    if raw = "" then "GET" else String.uppercase_ascii raw
  in
  match
    authenticated_request config method_name (string_param [ "url" ] url) auth
  with
  | Ok request -> ok_value request
  | Error message -> typed_error "Build" message

let for_test_json ~factory ~clients = for_test ~factory ~clients

let marketplace_display_name_json () =
  J.str (R.remote_plugin_scope_marketplace_display_name !current_scope)

let telemetry_label_json () =
  J.str (R.remote_plugin_scope_telemetry_label !current_scope)
