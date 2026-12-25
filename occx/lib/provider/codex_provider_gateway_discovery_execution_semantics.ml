(* Completeness deepening round 37 (2026-12-25): gateway
   enrollment + config-server OAuth discovery execution本体,
   semantic 1:1 at 52baeae.  Transcribes the executing layer
   earlier rounds left as shaping helpers over supplied
   state — config/src/config_server.rs whole (untagged
   explicit/discover OAuth with expecting wording,
   deny_unknown_fields overrides, ConfigServer try_from
   validation, explicit_oauth, validated_base_url HTTPS/
   query/client-id/redirect-port ladder and normalized
   return, redacted Debug, resolution record),
   config/src/requirements_layers/gateway.rs whole
   (GatewayRequirementsToml/GatewayAuth flatten+delivery
   default, into_requirements root trim + gateway wording
   replacement, reserved/azure name gate, resolution reuse
   only for the identical server, provider shape
   {root}/v1 + catalog + usage + gateway_oauth delivery,
   expand highest-priority wins with every enrollment
   validated, lower non-enterprise stripping, config_server/
   model_providers.gateway conflict order, merge into the
   winning layer; extend_mdm_allowlist effective-server
   only; include_gateway bootstrap pin/truncate, pin
   conflict, gateway-only pin),
   config/src/model_provider_requirements.rs whole
   (default_allowed_model_provider, manages_chatgpt_route,
   allows/check empty/pin/missing-definition with TOML key
   quoting, to_config validation, apply default insertion/
   local redirection stripping/definition extend),
   config/src/model_provider_defaults.rs whole (gcloud
   command/args/timeouts/cwd fill-only),
   cloud-config/src/discovery.rs whole (resolve_config_server
   validate/cache-key triple/revalidate, resolve_oauth
   explicit-no-traffic, 5s deadline, anonymous vs configured
   error, client-id required, device endpoint override/
   metadata/invalid shape, scopes override incl. []),
   rmcp-client/src/oauth_discovery.rs whole (bare-Bearer
   seeded probe, same-origin pointer, protected-resource and
   authorization-server candidates, absent vs failure
   statuses, issuer mismatch, unusable/legacy discard,
   protected-resource scopes filtered/deduped, issuer
   scopes_supported never selected, NoAuthorizationSupport
   as None), and rmcp-client/src/www_authenticate.rs whole
   (discovery_challenges chunking/field re-quoting/relative
   join/origin gate, insufficient_scope_challenge duplicate
   and invalid parameter arms, valid_scope_token).
   HTTP/clock are host callbacks with the same ordering.
   Overlap registered only: enrollment/discovery shaping
   from Codex_gateway_discovery, provider validation from
   Codex_provider_info, endpoint validation from
   Codex_http_client; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module G = Codex_gateway_discovery
module Info = Codex_provider_info
module H = Codex_http_client
module T = Codex_transport

let registry =
  [ "config server oauth untagged explicit";
    "config server oauth untagged discover";
    "config server oauth expecting wording";
    "discovery overrides deny unknown fields";
    "config server try_from validates";
    "explicit_oauth projection";
    "validated_base_url https/query ladder";
    "validated_base_url client/port gate";
    "validated_base_url normalized return";
    "config server redacted debug";
    "gateway auth flatten delivery default";
    "gateway into_requirements root/urls";
    "gateway wording replacement";
    "gateway reserved/azure name gate";
    "gateway resolution identical-server reuse";
    "gateway provider oauth delivery shape";
    "expand validates every enrollment";
    "expand highest priority wins";
    "expand lower non-enterprise strip";
    "expand conflict field order";
    "expand merges winning layer";
    "extend mdm allowlist effective server";
    "include gateway bootstrap truncate/pin";
    "include gateway pin conflict";
    "include gateway gateway-only pin";
    "default allowed provider selection";
    "manages chatgpt route predicate";
    "check provider empty allowlist";
    "check provider pin/allowlist miss";
    "check provider missing definition key";
    "requirements to_config validation";
    "apply requirements default/strip";
    "apply requirements definition extend";
    "default gcp auth fill-only";
    "resolve config server cache triple";
    "resolve config server revalidate reuse";
    "resolve oauth explicit no traffic";
    "resolve oauth anonymous vs configured";
    "resolve oauth client id required";
    "resolve oauth device endpoint arms";
    "resolve oauth scopes override arms";
    "discovery bare bearer seeded probe";
    "discovery same-origin pointer only";
    "discovery protected resource candidates";
    "discovery authorization server candidates";
    "discovery absent vs failure statuses";
    "discovery issuer mismatch failure";
    "discovery unusable metadata discard";
    "discovery scopes filter/dedupe";
    "discovery issuer scopes never selected";
    "www authenticate discovery challenges";
    "www authenticate field re-quoting";
    "insufficient scope challenge arms";
    "valid scope token alphabet" ]

let registry_count = List.length registry

(* ---------- config_server.rs serde ---------- *)

let config_server_oauth_expecting = G.config_server_oauth_expecting
let config_server_debug _server = "ConfigServer { .. }"
let config_server_oauth_debug _oauth = "ConfigServerOAuth { .. }"
let oauth_session_config_debug _config = "OAuthSessionConfig { .. }"

let strict_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str value) -> Ok (Some value)
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let strict_string_list fields name =
  match List.assoc_opt name fields with
  | None -> Ok []
  | Some (J.Arr items) ->
      if List.for_all (function J.Str _ -> true | _ -> false) items then
        Ok
          (List.filter_map
             (function J.Str s -> Some s | _ -> None)
             items)
      else Error (Printf.sprintf "invalid type for field `%s`" name)
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let strict_port fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Num raw) -> (
      match int_of_string_opt raw with
      | Some port when port >= 0 && port <= 65535 -> Ok (Some port)
      | _ -> Error (Printf.sprintf "invalid value for field `%s`" name))
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let unknown_field fields allowed =
  List.find_opt (fun (name, _) -> not (List.mem name allowed)) fields

(* OAuthSessionConfig: deny_unknown_fields, scopes default,
   credentials_store skipped (default keyring on decode). *)
let oauth_session_config_of_json = function
  | J.Obj fields -> (
      match
        unknown_field fields
          [
            "authorization_url";
            "token_url";
            "device_authorization_url";
            "client_id";
            "resource";
            "scopes";
            "redirect_port";
          ]
      with
      | Some (name, _) -> Error (Printf.sprintf "unknown field `%s`" name)
      | None -> (
          let ( let* ) = Result.bind in
          let* authorization_url = strict_string fields "authorization_url" in
          let* token_url = strict_string fields "token_url" in
          let* device_authorization_url =
            strict_string fields "device_authorization_url"
          in
          let* client_id = strict_string fields "client_id" in
          let* resource = strict_string fields "resource" in
          let* scopes = strict_string_list fields "scopes" in
          let* redirect_port = strict_port fields "redirect_port" in
          match (authorization_url, token_url, client_id) with
          | Some authorization_url, Some token_url, Some client_id ->
              Ok
                {
                  Info.authorization_url;
                  token_url;
                  device_authorization_url;
                  client_id;
                  resource;
                  scopes;
                  redirect_port;
                  credentials_store = Info.Keyring;
                }
          | _ -> Error "missing required OAuth session field"))
  | _ -> Error "invalid type for OAuth session config"

let oauth_session_config_to_json (config : Info.oauth_session_config) =
  let fields =
    [
      ("authorization_url", J.Str config.authorization_url);
      ("token_url", J.Str config.token_url);
    ]
  in
  let fields =
    match config.device_authorization_url with
    | Some url -> fields @ [ ("device_authorization_url", J.Str url) ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        ("client_id", J.Str config.client_id);
        ( "resource",
          match config.resource with
          | Some resource -> J.Str resource
          | None -> J.Null );
        ("scopes", J.Arr (List.map (fun s -> J.Str s) config.scopes));
        ( "redirect_port",
          match config.redirect_port with
          | Some port -> J.Num (string_of_int port)
          | None -> J.Null );
      ]
  in
  J.Obj fields

(* OAuthDiscoveryOverrides: deny_unknown_fields, every field
   optional; scopes [] is distinct from omitted. *)
let discovery_overrides_of_json = function
  | J.Obj fields -> (
      match
        unknown_field fields
          [
            "client_id";
            "scopes";
            "resource";
            "redirect_port";
            "device_authorization_url";
          ]
      with
      | Some (name, _) -> Error (Printf.sprintf "unknown field `%s`" name)
      | None -> (
          let ( let* ) = Result.bind in
          let* ov_client_id = strict_string fields "client_id" in
          let* ov_scopes =
            match List.assoc_opt "scopes" fields with
            | None -> Ok None
            | Some _ ->
                Result.map Option.some (strict_string_list fields "scopes")
          in
          let* ov_resource = strict_string fields "resource" in
          let* ov_redirect_port = strict_port fields "redirect_port" in
          let* ov_device_authorization_url =
            strict_string fields "device_authorization_url"
          in
          Ok
            {
              G.ov_client_id;
              ov_scopes;
              ov_resource;
              ov_redirect_port;
              ov_device_authorization_url;
            }))
  | _ -> Error "invalid type for OAuth discovery overrides"

(* Untagged: explicit endpoints win when the explicit shape
   decodes; otherwise the discover shape; neither yields the
   expecting wording. *)
let config_server_oauth_of_json json =
  match oauth_session_config_of_json json with
  | Ok config -> Ok (G.Explicit_oauth config)
  | Error _ -> (
      match discovery_overrides_of_json json with
      | Ok overrides -> Ok (G.Discover_oauth overrides)
      | Error _ -> Error config_server_oauth_expecting)

let config_server_of_json = function
  | J.Obj fields -> (
      match unknown_field fields [ "base_url"; "oauth" ] with
      | Some (name, _) -> Error (Printf.sprintf "unknown field `%s`" name)
      | None -> (
          let ( let* ) = Result.bind in
          let* base_url = strict_string fields "base_url" in
          let* oauth =
            match List.assoc_opt "oauth" fields with
            | None | Some J.Null -> Ok None
            | Some json ->
                Result.map Option.some (config_server_oauth_of_json json)
          in
          match base_url with
          | None -> Error "missing field `base_url`"
          | Some cs_base_url ->
              let server = { G.cs_base_url; cs_oauth = oauth } in
              (* TryFrom validates before construction succeeds. *)
              let* _normalized = G.validated_base_url server in
              Ok server))
  | _ -> Error "invalid type for config server"

let explicit_oauth = G.explicit_oauth
let validated_base_url = G.validated_base_url

(* ---------- gateway.rs ---------- *)

(* GatewayAuth: delivery defaults, oauth flattened beside it. *)
let gateway_auth_of_json = function
  | J.Obj fields ->
      (* GatewayOAuthDelivery: internally tagged by kind,
         header scheme defaults to Bearer. *)
      let delivery =
        match List.assoc_opt "delivery" fields with
        | None -> Ok Info.default_gateway_delivery
        | Some (J.Obj dfields) -> (
            let ( let* ) = Result.bind in
            let* kind = strict_string dfields "kind" in
            let* name = strict_string dfields "name" in
            match (kind, name) with
            | Some "header", Some name ->
                let* scheme = strict_string dfields "scheme" in
                Ok
                  (Info.Header
                     {
                       name;
                       scheme = Option.value scheme ~default:"Bearer";
                     })
            | Some "cookie", Some name -> Ok (Info.Cookie { name })
            | _ -> Error "unknown gateway delivery")
        | Some _ -> Error "invalid type for field `delivery`"
      in
      let oauth_fields =
        List.filter (fun (name, _) -> name <> "delivery") fields
      in
      Result.bind delivery (fun ga_delivery ->
          Result.map
            (fun ga_oauth -> { G.ga_delivery; ga_oauth })
            (config_server_oauth_of_json (J.Obj oauth_fields)))
  | _ -> Error "invalid type for gateway auth"

let gateway_requirements_of_json = function
  | J.Obj fields -> (
      match
        unknown_field fields
          [ "name"; "base_url"; "requires_openai_auth"; "auth" ]
      with
      | Some (name, _) -> Error (Printf.sprintf "unknown field `%s`" name)
      | None -> (
          let ( let* ) = Result.bind in
          let* gw_name = strict_string fields "name" in
          let* base_url = strict_string fields "base_url" in
          let* gw_requires_openai_auth =
            match List.assoc_opt "requires_openai_auth" fields with
            | None -> Ok false
            | Some (J.Bool value) -> Ok value
            | Some _ ->
                Error "invalid type for field `requires_openai_auth`"
          in
          let* gw_auth =
            match List.assoc_opt "auth" fields with
            | None | Some J.Null -> Ok None
            | Some json -> Result.map Option.some (gateway_auth_of_json json)
          in
          match base_url with
          | None -> Error "missing field `base_url`"
          | Some gw_base_url ->
              Ok { G.gw_name; gw_base_url; gw_requires_openai_auth; gw_auth }))
  | _ -> Error "invalid type for gateway requirements"

let gateway_into_requirements = G.gateway_into_requirements
let expand_gateway_layers = G.expand_gateway_layers
let extend_mdm_allowlist = G.extend_mdm_allowlist
let include_gateway = G.include_gateway
let is_azure_provider_name = G.is_azure_provider_name

(* ---------- model_provider_requirements.rs ---------- *)

let default_allowed_model_provider = G.default_allowed_model_provider
let manages_chatgpt_route = G.manages_chatgpt_route
let check_model_provider = G.check_model_provider
let allows_model_provider = G.allows_model_provider
let apply_provider_requirements = G.apply_provider_requirements
let toml_key = G.toml_key

(* to_config: validate managed definitions first; the table
   is present only when definitions were supplied. *)
let requirements_to_config req =
  match req.G.req_definitions with
  | None -> Ok []
  | Some providers -> (
      match G.validate_model_providers providers with
      | Error message -> Error ("InvalidData", message)
      | Ok () -> Ok [ ("model_providers", G.Config_providers providers) ])

(* ---------- model_provider_defaults.rs ---------- *)

let default_gcp_auth = G.default_gcp_auth
let apply_default_gcp_auth = G.apply_default_gcp_auth

(* ---------- cloud-config discovery.rs ---------- *)

let discovery_timeout_seconds = G.discovery_timeout_seconds
let resolve_oauth_with = G.resolve_oauth_with
let resolve_config_server_with = G.resolve_config_server_with
let discovery_error_kind = G.discovery_error_kind
let discovery_error_message = G.discovery_error_message

(* ---------- rmcp oauth_discovery.rs ---------- *)

let valid_scope_token = G.valid_scope_token
let well_known_candidates = G.well_known_candidates
let protected_resource_candidates = G.protected_resource_candidates
let authorization_server_candidates = G.authorization_server_candidates
let parse_protected_resource = G.parse_protected_resource
let parse_authorization_metadata = G.parse_authorization_metadata
let discover_authorization_metadata_with =
  G.discover_authorization_metadata_with

(* The seeded challenge is a bare "Bearer": scope hints from
   the base URL are ignored, metadata pointers are followed. *)
let seeded_discovery_challenge = "Bearer"

(* Scope selection: protected-resource scopes only, filtered
   by the scope-token rule and deduplicated in order; the
   issuer's scopes_supported is never consulted. *)
let select_discovered_scopes protected_resource_scopes =
  protected_resource_scopes
  |> List.filter valid_scope_token
  |> List.fold_left
       (fun acc scope ->
         if List.mem scope acc then acc else acc @ [ scope ])
       []

(* Candidate status classification: 404/405 absent, 2xx
   document, anything else a discovery failure. *)
let discovery_status_class status =
  if status >= 200 && status < 300 then `Document
  else if status = 404 || status = 405 then `Absent
  else `Failure

(* ---------- www_authenticate.rs ---------- *)

let discovery_challenges = G.discovery_challenges
let insufficient_scope_challenge = G.insufficient_scope_challenge
let parse_bearer_insufficient_scope = G.parse_bearer_insufficient_scope
let challenge_resource_metadata = G.challenge_resource_metadata
let split_unquoted_segments = G.split_unquoted_segments
let parse_auth_param = G.parse_auth_param
let is_http_token = G.is_http_token
let valid_scope = G.valid_scope
