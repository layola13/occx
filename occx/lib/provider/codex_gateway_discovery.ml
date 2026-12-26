(* Gateway discovery, provider side: enrollment expansion,
   OAuth metadata discovery, gateway model-catalog discovery,
   and the model_providers merge/validation rules that feed it.
   Upstream: config/src/{config_server,model_provider_defaults,
   model_provider_requirements}.rs,
   config/src/requirements_layers/gateway.rs,
   config/src/config_toml.rs (validate_model_providers),
   cloud-config/src/discovery.rs,
   rmcp-client/src/{oauth_discovery,www_authenticate}.rs
   (RMCP AuthorizationManager behaviour as pinned by
   oauth_discovery_tests.rs + discovery_tests.rs),
   model-provider/src/{models_endpoint,models_identity,
   catalog_factory,provider}.rs,
   models-manager/src/{manager,cache,catalog,lookup,
   model_info,collaboration_mode_presets}.rs,
   codex-api/src/endpoint/models.rs,
   otel/src/metrics/catalog_lookups.rs.
   Reuse: ococ sqrequest transport (Codex_transport) is the
   sending engine, exactly as ococ drives it; provider record,
   validation and merge primitives are Codex_provider_info;
   catalog cache/refresh state machine is
   Codex_models_refresh; URL policy is Codex_http_client.
   No opencode provider semantics cross this boundary: the
   discovery shapes, endpoint selection, cache/refresh rules
   and error wording below are codex's, transcribed 1:1.
   Discovery requests carry no credentials: empty body, no
   Authorization/Cookie/gateway headers (upstream
   assert_no_credentials). *)

module Info = Codex_provider_info
module Http = Codex_http_client
module J = Codex_json
module T = Codex_transport
module M = Codex_models
module MR = Codex_models_refresh

let discovery_timeout_seconds = 5
let models_refresh_timeout_seconds = 5
let gateway_provider_id = "gateway"
let implicit_gateway_body_limit_bytes = 1024 * 1024

(* ---------- small string helpers (url crate surface) ---------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let trim_end_matches c s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

let trim_matches c s =
  let i = ref 0 and n = ref (String.length s) in
  while !i < !n && s.[!i] = c do
    incr i
  done;
  while !n > !i && s.[!n - 1] = c do
    decr n
  done;
  String.sub s !i (!n - !i)

let replace_all ~pattern ~with_ s =
  let n = String.length s and m = String.length pattern in
  if m = 0 then s
  else begin
    let buf = Buffer.create n in
    let i = ref 0 in
    while !i < n do
      if !i + m <= n && String.sub s !i m = pattern then begin
        Buffer.add_string buf with_;
        i := !i + m
      end
      else begin
        Buffer.add_char buf s.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  end

let origin_of_url url =
  match Http.parse_url url with
  | Some u -> (
      match u.host with
      | Some host ->
          Some
            (Printf.sprintf "%s://%s%s" u.scheme
               (let host = String.lowercase_ascii host in
                if String.contains host ':' then "[" ^ host ^ "]" else host)
               (match u.port with
               | Some p
                 when not
                        ((u.scheme = "https" && p = 443)
                        || (u.scheme = "http" && p = 80)) ->
                   Printf.sprintf ":%d" p
               | _ -> ""))
      | None -> None)
  | None -> None

let path_of_url url =
  match Http.parse_url url with Some u -> u.path | None -> ""

(* application/x-www-form-urlencoded pair encoding, as the url
   crate's query_pairs_mut append_pair (space -> '+'). *)
let form_encode s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
          Buffer.add_char buf c
      | ' ' -> Buffer.add_char buf '+'
      | c -> Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents buf

let form_decode s =
  let buf = Buffer.create (String.length s) in
  let hex c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let i = ref 0 and n = String.length s in
  while !i < n do
    match s.[!i] with
    | '+' ->
        Buffer.add_char buf ' ';
        incr i
    | '%' when !i + 2 < n && hex s.[!i + 1] >= 0 && hex s.[!i + 2] >= 0 ->
        Buffer.add_char buf
          (Char.chr ((hex s.[!i + 1] * 16) + hex s.[!i + 2]));
        i := !i + 3
    | c ->
        Buffer.add_char buf c;
        incr i
  done;
  Buffer.contents buf

let query_pairs query =
  match query with
  | None | Some "" -> []
  | Some q ->
      String.split_on_char '&' q
      |> List.filter (fun p -> p <> "")
      |> List.map (fun pair ->
             match String.index_opt pair '=' with
             | Some i ->
                 ( form_decode (String.sub pair 0 i),
                   form_decode
                     (String.sub pair (i + 1)
                        (String.length pair - i - 1)) )
             | None -> (form_decode pair, ""))

(* ---------- config_server.rs ---------- *)

type oauth_discovery_overrides = {
  ov_client_id : string option;
  (* Omit to discover protected-resource scopes; [] opts out. *)
  ov_scopes : string list option;
  ov_resource : string option;
  ov_redirect_port : int option;
  ov_device_authorization_url : string option;
}

let default_overrides =
  {
    ov_client_id = None;
    ov_scopes = None;
    ov_resource = None;
    ov_redirect_port = None;
    ov_device_authorization_url = None;
  }

(* Untagged: explicit endpoints, or neither endpoint for
   discovery. Expecting string verbatim. *)
type config_server_oauth =
  | Explicit_oauth of Info.oauth_session_config
  | Discover_oauth of oauth_discovery_overrides

let config_server_oauth_expecting =
  "OAuth settings with both authorization_url and token_url (and \
   client_id), or neither endpoint for discovery"

type config_server = {
  cs_base_url : string;
  cs_oauth : config_server_oauth option;
}

let explicit_oauth server =
  match server.cs_oauth with
  | Some (Explicit_oauth oauth) -> Some oauth
  | Some (Discover_oauth _) | None -> None

(* validated_base_url: endpoint must validate, no query;
   explicit/device OAuth URLs must be HTTPS without userinfo
   or fragments; a specified client_id must be non-blank and
   a specified redirect port nonzero. Returns the normalized
   base URL (url crate serialization: scheme/host lowercased,
   default port dropped, empty path becomes "/"). *)
let normalize_url (u : Http.url_parts) =
  let host = Option.value u.host ~default:"" in
  let host = if String.contains host ':' then "[" ^ host ^ "]" else host in
  let port =
    match u.port with
    | Some p
      when not
             ((u.scheme = "https" && p = 443)
             || (u.scheme = "http" && p = 80)) ->
        Printf.sprintf ":%d" p
    | _ -> ""
  in
  let path = if u.path = "" then "/" else u.path in
  Printf.sprintf "%s://%s%s%s%s" u.scheme host port path
    (match u.query with Some q -> "?" ^ q | None -> "")

let validated_base_url server =
  let validate_https_url value =
    match Http.validate_endpoint_url value "config_server" with
    | Ok url when url.scheme = "https" -> Ok ()
    | _ ->
        Error "config_server URLs must use HTTPS without userinfo or fragments"
  in
  match Http.validate_endpoint_url server.cs_base_url "config_server" with
  | Error e -> Error e
  | Ok endpoint ->
      if endpoint.query <> None then
        Error "config_server.base_url must not contain a query"
      else
        let check =
          match server.cs_oauth with
          | None -> Ok ()
          | Some oauth ->
              let client_id, port, device_url, endpoints =
                match oauth with
                | Explicit_oauth o ->
                    ( Some o.client_id,
                      o.redirect_port,
                      o.device_authorization_url,
                      [ o.authorization_url; o.token_url ] )
                | Discover_oauth o ->
                    ( o.ov_client_id,
                      o.ov_redirect_port,
                      o.ov_device_authorization_url,
                      [] )
              in
              let rec go = function
                | [] -> Ok ()
                | url :: rest -> (
                    match validate_https_url url with
                    | Ok () -> go rest
                    | Error e -> Error e)
              in
              let ( let* ) = Result.bind in
              let* () = go endpoints in
              let* () =
                match device_url with
                | Some url -> validate_https_url url
                | None -> Ok ()
              in
              if
                (match client_id with
                | Some id -> String.trim id = ""
                | None -> false)
                || port = Some 0
              then
                Error
                  "config_server OAuth requires a client ID and a nonzero \
                   redirect port when specified"
              else Ok ()
        in
        (match check with
        | Ok () -> Ok (normalize_url endpoint)
        | Error e -> Error e)

(* ConfigServerResolution: successful runtime resolution, kept
   separate from administrator requirements. *)
type config_server_resolution = {
  res_outbound_proxy_policy : string;
  res_system_proxy_fallback : bool;
  res_configured : config_server;
  res_resolved : config_server;
}

(* ---------- requirements_layers/gateway.rs ---------- *)

type gateway_auth = {
  ga_delivery : Info.gateway_oauth_delivery;
  ga_oauth : config_server_oauth;
}

type gateway_requirements = {
  gw_name : string option;
  gw_base_url : string;
  gw_requires_openai_auth : bool;
  gw_auth : gateway_auth option;
}

let is_azure_provider_name name =
  String.lowercase_ascii name = "azure"

(* into_requirements: the highest-priority enrollment supplies
   both destinations and their shared OAuth settings. The
   enrolled server stays unchanged for policy matching;
   inference uses the same OAuth settings that fetched the
   policy, once discovery has run for this enrollment (the
   resolution is reused only when it was configured with the
   identical server). Provider shape: base {root}/v1, catalog
   {root}/v1/models, usage {root}/v1/usage/me, Responses wire,
   gateway_oauth from explicit/discovered OAuth with the
   enrollment delivery and no openai_delivery. *)
let gateway_into_requirements gateway resolution =
  let oauth, delivery =
    match gateway.gw_auth with
    | Some auth -> (Some auth.ga_oauth, auth.ga_delivery)
    | None -> (None, Info.default_gateway_delivery)
  in
  let server = { cs_base_url = gateway.gw_base_url; cs_oauth = oauth } in
  match validated_base_url server with
  | Error message ->
      Error (replace_all ~pattern:"config_server" ~with_:"gateway" message)
  | Ok validated ->
      let root = trim_end_matches '/' validated in
      let server = { server with cs_base_url = root } in
      let name =
        String.trim (Option.value gateway.gw_name ~default:"Gateway")
      in
      if name = "" || Info.uses_builtin_auth name || is_azure_provider_name name
      then
        Error "gateway.name must be a non-empty, non-reserved provider name"
      else
        let auth =
          match explicit_oauth server with
          | Some _ as a -> a
          | None -> (
              match resolution with
              | Some res when res.res_configured = server ->
                  explicit_oauth res.res_resolved
              | _ -> None)
        in
        let provider =
          {
            Info.default with
            name;
            base_url = Some (root ^ "/v1");
            model_catalog_url = Some (root ^ "/v1/models");
            usage_url = Some (root ^ "/v1/usage/me");
            wire_api = Info.Responses;
            requires_openai_auth = gateway.gw_requires_openai_auth;
            gateway_oauth =
              Option.map
                (fun (o : Info.oauth_session_config) ->
                  Info.Gateway_oauth
                    {
                      Info.gw_authorization_url = o.authorization_url;
                      gw_device_authorization_url =
                        o.device_authorization_url;
                      gw_token_url = o.token_url;
                      gw_client_id = o.client_id;
                      gw_resource = o.resource;
                      gw_scopes = o.scopes;
                      gw_redirect_port = o.redirect_port;
                      gw_credentials_store = o.credentials_store;
                      gw_delivery = delivery;
                      gw_openai_delivery = None;
                    })
                auth;
          }
        in
        (match Info.validate provider with
        | Error e -> Error e
        | Ok () -> Ok (server, provider))

(* Layer expansion, abstracted over the requirements TOML
   table: each layer carries its regular top-level fields and
   whether it already defines config_server /
   model_providers.gateway. *)
type requirements_layer = {
  layer_source : string;
  layer_enterprise_managed : bool;
  layer_gateway : gateway_requirements option;
  layer_fields : string list;
  layer_has_config_server : bool;
  layer_has_gateway_provider : bool;
}

type composition_error =
  | Composition_parse of { source : string; message : string }
  | Composition_conflict of {
      field : string;
      existing_source : string;
      incoming_source : string;
      message : string;
    }

let composition_error_message = function
  | Composition_parse { message; _ } -> message
  | Composition_conflict { message; _ } -> message

(* expand: every enrollment is validated in layer order; the
   last (highest-priority) one wins. When MDM enrolls a
   gateway, lower non-enterprise layers lose
   allowed_model_providers / model_provider / model_providers
   so a local file cannot extend the list or fill in the
   endpoint or credentials of an approved provider.Info. Any layer
   separately defining config_server or model_providers.gateway
   conflicts with the enrollment. The expansion merges into
   the winning layer. *)
let expand_gateway_layers layers resolution =
  let rec collect index enrollment = function
    | [] -> Ok enrollment
    | layer :: rest -> (
        match layer.layer_gateway with
        | None -> collect (index + 1) enrollment rest
        | Some gateway -> (
            match gateway_into_requirements gateway resolution with
            | Error message ->
                Error
                  (Composition_parse
                     { source = layer.layer_source; message })
            | Ok expanded ->
                collect (index + 1) (Some (index, expanded)) rest))
  in
  match collect 0 None layers with
  | Error e -> Error e
  | Ok None -> Ok (layers, None)
  | Ok (Some (index, (server, provider))) ->
      let source = (List.nth layers index).layer_source in
      let strip position layer =
        if position < index && not layer.layer_enterprise_managed then
          {
            layer with
            layer_fields =
              List.filter
                (fun f ->
                  f <> "allowed_model_providers" && f <> "model_provider"
                  && f <> "model_providers")
                layer.layer_fields;
            layer_has_gateway_provider = false;
          }
        else layer
      in
      let layers = List.mapi strip layers in
      let conflict =
        List.find_map
          (fun layer ->
            if layer.layer_has_config_server then
              Some ("config_server", layer)
            else if layer.layer_has_gateway_provider then
              Some ("model_providers.gateway", layer)
            else None)
          layers
      in
      (match conflict with
      | Some (field, layer) ->
          Error
            (Composition_conflict
               {
                 field;
                 existing_source = source;
                 incoming_source = layer.layer_source;
                 message =
                   Printf.sprintf
                     "[gateway] supplies %s; remove the separate requirement"
                     field;
               })
      | None ->
          let layers =
            List.mapi
              (fun position layer ->
                if position = index then
                  {
                    layer with
                    layer_gateway = None;
                    layer_fields =
                      layer.layer_fields
                      @ List.filter
                          (fun f -> not (List.mem f layer.layer_fields))
                          [ "config_server"; "model_providers" ];
                    layer_has_config_server = true;
                    layer_has_gateway_provider = true;
                  }
                else { layer with layer_gateway = None })
              layers
          in
          Ok (layers, Some (source, server, provider)))

(* extend_mdm_allowlist: only the effective (highest-priority)
   enterprise server list can extend MDM; unioning all server
   layers would restore providers a higher-priority server
   policy removed. Order: existing ids first (deduplicated),
   then newly added server ids in list order. *)
let extend_mdm_allowlist allowed layers =
  let dedup ids =
    List.fold_left
      (fun acc id -> if List.mem id acc then acc else acc @ [ id ])
      [] ids
  in
  let ids = dedup allowed in
  let rec find = function
    | [] -> None
    | (layer, server_allowed) :: rest ->
        if layer.layer_enterprise_managed && server_allowed <> None then
          Some (layer, Option.value server_allowed ~default:[])
        else find rest
  in
  match find (List.rev layers) with
  | None -> (ids, None)
  | Some (layer, server) ->
      let extended = dedup (ids @ server) in
      ( extended,
        if List.length extended > List.length ids then
          Some layer.layer_source
        else None )

(* include_gateway: the gateway is always allowed and comes
   first for an unset selection. Bootstrap (policy not yet
   fetched) truncates the allowlist to just the gateway and
   pins the selection, even over an MDM pin naming a
   server-side definition. Otherwise a pin outside the
   allowlist conflicts, and a gateway-only allowlist pins the
   selection over an old local choice. *)
type sourced_string = { sourced_value : string; sourced_source : string }

let include_gateway ~allowed ~pin ~source ~bootstrap =
  let allowed =
    gateway_provider_id
    :: List.filter (fun id -> id <> gateway_provider_id) allowed
  in
  if bootstrap then
    Ok
      ( [ gateway_provider_id ],
        Some { sourced_value = gateway_provider_id; sourced_source = source } )
  else
    match pin with
    | Some pin ->
        if List.mem pin.sourced_value allowed then Ok (allowed, Some pin)
        else
          Error
            (Composition_conflict
               {
                 field = "model_provider";
                 existing_source = source;
                 incoming_source = pin.sourced_source;
                 message =
                   "model_provider must be gateway or listed in \
                    allowed_model_providers";
               })
    | None ->
        if List.length allowed = 1 then
          Ok
            ( allowed,
              Some
                { sourced_value = gateway_provider_id; sourced_source = source }
            )
        else Ok (allowed, None)

(* ---------- model_provider_requirements.rs ---------- *)

type provider_requirements = {
  req_allowed : string list option;
  req_pin : string option;
  req_definitions : (string * Info.t) list option;
}

(* default_allowed_model_provider: the pin, else the first
   allowed id. *)
let default_allowed_model_provider req =
  match req.req_allowed with
  | None -> None
  | Some ids -> (
      match req.req_pin with
      | Some _ as pin -> pin
      | None -> ( match ids with id :: _ -> Some id | [] -> None))

(* manages_chatgpt_route: an allowed id is openai itself or a
   managed definition supporting Codex backend routes. *)
let manages_chatgpt_route req =
  match req.req_allowed with
  | None -> false
  | Some ids ->
      List.exists
        (fun id ->
          id = Info.openai_provider_id
          ||
          match req.req_definitions with
          | Some definitions -> (
              match List.assoc_opt id definitions with
              | Some provider -> Info.supports_codex_backend_routes provider
              | None -> false)
          | None -> false)
        ids

(* toml_edit Key display: bare when [A-Za-z0-9_-]+, else a
   quoted key. *)
let toml_key id =
  let bare =
    id <> ""
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '_' || c = '-')
         id
  in
  if bare then id
  else
    "\""
    ^ replace_all ~pattern:"\"" ~with_:"\\\""
        (replace_all ~pattern:"\\" ~with_:"\\\\" id)
    ^ "\""

type provider_check_error = {
  check_kind : [ `Permission_denied | `Invalid_data ];
  check_message : string;
}

(* check_model_provider: no allowlist permits everything; an
   empty allowlist permits nothing; a pin or allowlist miss is
   not permitted; a non-openai allowed id needs a managed
   definition. *)
let check_model_provider req id =
  match req.req_allowed with
  | None -> Ok ()
  | Some ids ->
      let denied message =
        Error { check_kind = `Permission_denied; check_message = message }
      in
      if ids = [] then
        denied
          "No inference provider is permitted because \
           allowed_model_providers is empty in requirements.toml."
      else if
        (match req.req_pin with Some pin -> pin <> id | None -> false)
        || not (List.mem id ids)
      then
        denied
          (Printf.sprintf
             "Model provider '%s' is not permitted by requirements.toml." id)
      else if
        id <> Info.openai_provider_id
        &&
        match req.req_definitions with
        | Some definitions -> not (List.mem_assoc id definitions)
        | None -> true
      then
        denied
          (Printf.sprintf
             "Model provider '%s' is allowed but missing a managed \
              definition. Add [model_providers.%s] to requirements.toml."
             id (toml_key id))
      else Ok ()

let allows_model_provider req id =
  match check_model_provider req id with Ok () -> true | Error _ -> false

(* apply: managed definitions and selection rules over merged
   config, abstracted as a top-level field table. With an
   allowlist, the default selection is inserted only when
   unset, local model_providers/openai_base_url are removed
   (local settings must not redirect a managed provider), and
   chatgpt_base_url is removed when the managed set owns the
   ChatGPT route. Required definitions then replace same-id
   entries wholesale (table extend), creating the table when
   absent or non-table. *)
type config_value =
  | Config_string of string
  | Config_providers of (string * Info.t) list
  | Config_other

let apply_provider_requirements config req =
  let config =
    match req.req_allowed with
    | None -> config
    | Some _ ->
        let config =
          match default_allowed_model_provider req with
          | Some id when not (List.mem_assoc "model_provider" config) ->
              config @ [ ("model_provider", Config_string id) ]
          | _ -> config
        in
        let config =
          List.filter
            (fun (key, _) ->
              key <> "model_providers" && key <> "openai_base_url"
              && not (key = "chatgpt_base_url" && manages_chatgpt_route req))
            config
        in
        config
  in
  match req.req_definitions with
  | None -> config
  | Some required ->
      let existing =
        match List.assoc_opt "model_providers" config with
        | Some (Config_providers providers) -> providers
        | _ -> []
      in
      let merged =
        List.fold_left
          (fun acc (id, provider) ->
            if List.mem_assoc id acc then
              List.map
                (fun (k, v) -> if k = id then (k, provider) else (k, v))
                acc
            else acc @ [ (id, provider) ])
          existing required
      in
      if List.mem_assoc "model_providers" config then
        List.map
          (fun (k, v) ->
            if k = "model_providers" then (k, Config_providers merged)
            else (k, v))
          config
      else config @ [ ("model_providers", Config_providers merged) ]

(* ---------- model_provider_defaults.rs ---------- *)

(* apply_default_gcp_auth: gcloud application-default token
   command, 30s timeout, 3_000_000ms refresh interval, cwd is
   the resolved session working directory (registry
   construction must not depend on the process cwd). Only
   fills an absent auth. *)
let default_gcp_auth ~windows ~cwd : Info.model_provider_auth_info =
  {
    Info.auth_command = (if windows then "gcloud.cmd" else "gcloud");
    auth_args = [ "auth"; "application-default"; "print-access-token" ];
    auth_timeout_ms = Some 30_000L;
    auth_refresh_interval_ms = Some 3_000_000L;
    auth_cwd = Some cwd;
  }

let apply_default_gcp_auth provider ~windows ~cwd =
  match provider.Info.auth with
  | Some _ -> provider
  | None -> { provider with Info.auth = Some (default_gcp_auth ~windows ~cwd) }

(* ---------- config_toml.rs validate_model_providers ---------- *)

let reserved_model_provider_ids =
  [
    Info.amazon_bedrock_provider_id;
    Info.amazon_bedrock_runtime_provider_id;
    Info.gcp_provider_id;
    Info.openai_provider_id;
    Info.ollama_oss_provider_id;
    Info.lmstudio_oss_provider_id;
  ]

let is_reserved_model_provider_id id =
  List.mem id reserved_model_provider_ids

(* Reserved ids cannot be overridden, except: openai carrying
   only a model_catalog_url, and the bedrock/gcp ids carrying
   their limited overrides. Conflicts are sorted, backticked. *)
let validate_reserved_model_provider_ids (providers : (string * Info.t) list) =
  let conflicts =
    providers
    |> List.filter (fun (key, provider) ->
           if key = "openai" then
             provider
             <> { Info.default with Info.model_catalog_url = provider.Info.model_catalog_url }
           else if
             key = Info.amazon_bedrock_provider_id
             || key = Info.amazon_bedrock_runtime_provider_id
             || key = Info.gcp_provider_id
           then false
           else is_reserved_model_provider_id key)
    |> List.map (fun (key, _) -> "`" ^ key ^ "`")
    |> List.sort String.compare
  in
  if conflicts = [] then Ok ()
  else
    Error
      (Printf.sprintf
         "model_providers contains reserved built-in provider IDs: %s. \
          Built-in providers cannot be overridden. Rename your custom \
          provider (for example, `openai-custom`)."
         (String.concat ", " conflicts))

(* validate_model_providers: reserved check first, then per
   provider in map order: bedrock override shape, aws only on
   bedrock ids, non-empty name for custom ids, gcp credential
   file, then provider validate. Wording verbatim, including
   the space (not colon) after the key for bedrock overrides. *)
let validate_model_providers (providers : (string * Info.t) list) =
  match validate_reserved_model_provider_ids providers with
  | Error e -> Error e
  | Ok () ->
      let rec go = function
        | [] -> Ok ()
        | (key, provider) :: rest ->
            let bedrock_id =
              key = Info.amazon_bedrock_provider_id
              || key = Info.amazon_bedrock_runtime_provider_id
            in
            let step =
              if bedrock_id then
                match Info.validate_bedrock_override provider with
                | Ok () -> Ok ()
                | Error msg ->
                    Error (Printf.sprintf "model_providers.%s %s" key msg)
              else if provider.Info.aws <> None then
                Error
                  (Printf.sprintf
                     "model_providers.%s: provider aws is only supported \
                      for `%s` or `%s`"
                     key Info.amazon_bedrock_provider_id
                     Info.amazon_bedrock_runtime_provider_id)
              else Ok ()
            in
            let step =
              match step with
              | Error _ as e -> e
              | Ok () ->
                  if
                    (not bedrock_id)
                    && key <> Info.gcp_provider_id && key <> "openai"
                    && String.trim provider.Info.name = ""
                  then
                    Error
                      (Printf.sprintf
                         "model_providers.%s: provider name must not be \
                          empty"
                         key)
                  else Ok ()
            in
            let step =
              match step with
              | Error _ as e -> e
              | Ok () ->
                  if key = Info.gcp_provider_id then
                    match Info.validate_gcp_credential_file provider with
                    | Ok () -> Ok ()
                    | Error msg ->
                        Error (Printf.sprintf "model_providers.%s: %s" key msg)
                  else Ok ()
            in
            (match step with
            | Error e -> Error e
            | Ok () -> (
                match Info.validate provider with
                | Ok () -> go rest
                | Error msg ->
                    Error (Printf.sprintf "model_providers.%s: %s" key msg)))
      in
      go providers

(* Header-map extend (HashMap::extend) used by the bedrock/gcp
   merge arms: a configured header replaces a same-name
   built-in header instead of duplicating it. Header names in
   the map are case-sensitive keys upstream. *)
let extend_headers base extra =
  List.fold_left
    (fun acc (name, value) ->
      if List.mem_assoc name acc then
        List.map (fun (k, v) -> if k = name then (k, value) else (k, v)) acc
      else acc @ [ (name, value) ])
    base extra

(* merge_configured_model_providers with the header-extend and
   openai catalog-host rules at full precision (the registry
   merge in Codex_provider_info is the same rule set; this is
   the discovery-facing entry that also runs
   validate_model_providers first, as config loading does).
   OpenAI: only model_catalog_url is configurable, https on an
   allowed ChatGPT host, no userinfo. Bedrock: base_url/auth
   replace (even with None), aws replaces when present,
   headers extend. GCP: project/location/credential_file
   replace (even with None), base_url/auth replace when
   present, headers extend. Any other configured id inserts
   only when absent, so ollama/lmstudio entries never replace
   the built-ins. *)
let merge_model_providers ~version ~openai_base_url configured =
  match validate_model_providers configured with
  | Error e -> Error e
  | Ok () ->
      let built_ins =
        Info.built_in_model_providers ~version openai_base_url
      in
      let providers = ref built_ins in
      let replace key f =
        providers :=
          List.map
            (fun (k, v) -> if k = key then (k, f v) else (k, v))
            !providers
      in
      let rec go = function
        | [] -> Ok !providers
        | (key, provider) :: rest ->
            if key = "openai" then
              match provider.Info.model_catalog_url with
              | None -> go rest
              | Some catalog_url ->
                  let allowed =
                    match Http.parse_url catalog_url with
                    | Some uri ->
                        uri.scheme = "https"
                        && uri.username = "" && uri.password = None
                        && (match uri.host with
                        | Some host ->
                            Http.is_allowed_chatgpt_host
                              (String.lowercase_ascii host)
                        | None -> false)
                    | None -> false
                  in
                  if not allowed then
                    Error
                      "model_providers.openai.model_catalog_url must use \
                       an allowed ChatGPT host. If you need to use a 3rd \
                       party host, configure a custom model_provider"
                  else begin
                    replace key (fun b ->
                        { b with Info.model_catalog_url = Some catalog_url });
                    go rest
                  end
            else if
              key = Info.amazon_bedrock_provider_id
              || key = Info.amazon_bedrock_runtime_provider_id
            then begin
              replace key (fun b ->
                  {
                    b with
                    Info.base_url = provider.Info.base_url;
                    auth = provider.Info.auth;
                    aws =
                      (match provider.Info.aws with
                      | Some _ as a -> a
                      | None -> b.aws);
                    http_headers =
                      (match provider.Info.http_headers with
                      | Some extra ->
                          Some
                            (extend_headers
                               (Option.value b.http_headers ~default:[])
                               extra)
                      | None -> b.http_headers);
                  });
              go rest
            end
            else if key = Info.gcp_provider_id then
              (* merge_gcp_provider_overrides validates again and
                 rejects non-default fields outside the allowlist;
                 validate_model_providers already ran the same
                 checks in config order. *)
              let rest_fields =
                {
                  provider with
                  Info.base_url = None;
                  auth = None;
                  credential_file = None;
                  http_headers = None;
                  project_id = None;
                  location = None;
                }
              in
              if rest_fields <> Info.default then
                Error
                  (Printf.sprintf
                     "model_providers.%s only supports changing \
                      `base_url`, `auth`, `http_headers`, `project_id`, \
                      `location`, and `credential_file`; other \
                      non-default provider fields are not supported"
                     Info.gcp_provider_id)
              else begin
                replace key (fun b ->
                    {
                      b with
                      Info.project_id = provider.Info.project_id;
                      location = provider.Info.location;
                      credential_file = provider.Info.credential_file;
                      base_url =
                        (match provider.Info.base_url with
                        | Some _ as u -> u
                        | None -> b.base_url);
                      auth =
                        (match provider.Info.auth with
                        | Some _ as a -> a
                        | None -> b.auth);
                      http_headers =
                        (match provider.Info.http_headers with
                        | Some extra ->
                            Some
                              (extend_headers
                                 (Option.value b.http_headers ~default:[])
                                 extra)
                        | None -> b.http_headers);
                    });
                go rest
              end
            else begin
              if not (List.mem_assoc key !providers) then
                providers := !providers @ [ (key, provider) ];
              go rest
            end
      in
      go configured

(* ---------- rmcp-client oauth_discovery.rs ---------- *)

(* valid_scope_token (www_authenticate.rs): RFC 6749 scope
   token bytes '!' / '#'..'[' / ']'..'~' (no space, quote,
   backslash, controls, or non-ASCII). *)
let valid_scope_token token =
  token <> ""
  && String.for_all
       (fun c ->
         let b = Char.code c in
         b = 0x21 || (b >= 0x23 && b <= 0x5b) || (b >= 0x5d && b <= 0x7e))
       token

(* AuthorizationMetadata shape (RMCP): issuer and endpoints
   plus additional_fields, which carry
   device_authorization_endpoint for the cloud-config layer.
   The issuer's scopes_supported is a catalog for the issuer,
   independent of this resource, and is never selected. *)
type authorization_metadata = {
  meta_issuer : string option;
  meta_authorization_endpoint : string;
  meta_token_endpoint : string;
  meta_additional_fields : (string * J.t) list;
}

type protected_resource_metadata = {
  prm_resource : string option;
  prm_authorization_servers : string list;
  prm_scopes_supported : string list;
}

type discovery_error =
  | Discovery_timed_out
  | Discovery_failed
  | Discovery_invalid_input of string
  | Discovery_other of string

let discovery_error_kind = function
  | Discovery_timed_out -> `Timed_out
  | Discovery_invalid_input _ -> `Invalid_input
  | Discovery_failed | Discovery_other _ -> `Other

let discovery_error_message = function
  | Discovery_timed_out -> "OAuth discovery timed out"
  | Discovery_failed -> "OAuth discovery failed"
  | Discovery_invalid_input message -> message
  | Discovery_other message -> message

(* Well-known candidate construction: the resource/issuer path
   is inserted after the well-known suffix (RFC 8414/9728),
   then the path-appended and root forms. Query and fragment
   never carry into a candidate. *)
let well_known_candidates url kind =
  match (origin_of_url url, Http.parse_url url) with
  | Some origin, Some parts ->
      let path = trim_matches '/' parts.path in
      let suffix = if path = "" then "" else "/" ^ path in
      let inserted = origin ^ "/.well-known/" ^ kind ^ suffix in
      if path = "" then [ inserted ]
      else
        [
          inserted;
          origin ^ "/" ^ path ^ "/.well-known/" ^ kind;
          origin ^ "/.well-known/" ^ kind;
        ]
  | _ -> []

let protected_resource_candidates url =
  well_known_candidates url "oauth-protected-resource"

(* Authorization-server candidates: RFC 8414 inserted form,
   OpenID inserted form, OpenID path-appended form, then the
   RFC 8414 root form for a pathed issuer. *)
let authorization_server_candidates url =
  match (origin_of_url url, Http.parse_url url) with
  | Some origin, Some parts ->
      let path = trim_matches '/' parts.path in
      let suffix = if path = "" then "" else "/" ^ path in
      let base =
        [
          origin ^ "/.well-known/oauth-authorization-server" ^ suffix;
          origin ^ "/.well-known/openid-configuration" ^ suffix;
        ]
      in
      if path = "" then base
      else
        base
        @ [
            origin ^ "/" ^ path ^ "/.well-known/openid-configuration";
            origin ^ "/.well-known/oauth-authorization-server";
          ]
  | _ -> []

(* www_authenticate.rs whole: discovery challenges keep each
   Bearer challenge separate, follow resource_metadata only on
   the resource's own origin, and re-quote fields so '=' in a
   value cannot start another parameter; insufficient-scope
   challenges parse auth-params with duplicate/invalid arms. *)
let is_http_token value =
  value <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       value

let split_unquoted_segments header =
  let segments = ref [] in
  let start = ref 0 in
  let in_quotes = ref false in
  let escaped = ref false in
  String.iteri
    (fun i c ->
      if !escaped then escaped := false
      else
        match c with
        | '\\' when !in_quotes -> escaped := true
        | '"' -> in_quotes := not !in_quotes
        | (',' | ';') when not !in_quotes ->
            segments := String.sub header !start (i - !start) :: !segments;
            start := i + 1
        | _ -> ())
    header;
  let segments = List.rev !segments in
  if not !in_quotes then
    ( segments
      @ [ String.sub header !start (String.length header - !start) ],
      true )
  else (segments, false)

let parse_auth_param_value value =
  let n = String.length value in
  if n >= 1 && value.[0] = '"' then
    if n < 2 || value.[n - 1] <> '"' then None
    else
      let buf = Buffer.create n in
      let rec go i =
        if i >= n - 1 then Some (Buffer.contents buf)
        else if value.[i] = '\\' then
          if i + 1 >= n - 1 then None
          else begin
            Buffer.add_char buf value.[i + 1];
            go (i + 2)
          end
        else begin
          Buffer.add_char buf value.[i];
          go (i + 1)
        end
      in
      go 1
  else if is_http_token value then Some value
  else None

let parse_auth_param segment =
  let segment = String.trim segment in
  match String.index_opt segment '=' with
  | None -> None
  | Some i ->
      let name = String.trim (String.sub segment 0 i) in
      if is_http_token name then
        Some
          ( name,
            parse_auth_param_value
              (String.trim
                 (String.sub segment (i + 1)
                    (String.length segment - i - 1))) )
      else None

(* Url::join for the relative forms a challenge can carry. *)
let join_url base value =
  match Http.parse_url value with
  | Some _ -> Some value
  | None -> (
      match Http.parse_url base with
      | None -> None
      | Some parts -> (
          match origin_of_url base with
          | None -> None
          | Some origin ->
              if starts_with "//" value then
                Some (parts.scheme ^ ":" ^ value)
              else if starts_with "/" value then Some (origin ^ value)
              else if starts_with "?" value || starts_with "#" value then
                Some (origin ^ parts.path ^ value)
              else
                let dir =
                  match String.rindex_opt parts.path '/' with
                  | Some i -> String.sub parts.path 0 (i + 1)
                  | None -> "/"
                in
                Some (origin ^ dir ^ value)))

let discovery_challenge ~resource segments =
  let first_word s =
    let s = String.trim s in
    match
      String.index_opt s ' '
      |> Option.map (fun i -> String.sub s 0 i)
    with
    | Some w -> Some w
    | None -> if s = "" then None else Some s
  in
  match segments with
  | [] -> None
  | first :: _ -> (
      match first_word first with
      | Some scheme when String.lowercase_ascii scheme = "bearer" ->
          let fields =
            List.filter_map
              (fun segment ->
                match String.index_opt segment '=' with
                | None -> None
                | Some i ->
                    let key = String.sub segment 0 i in
                    let name =
                      match
                        List.rev
                          (String.split_on_char ' ' (String.trim key)
                          |> List.filter (fun w -> w <> ""))
                      with
                      | name :: _ -> name
                      | [] -> ""
                    in
                    let raw =
                      String.trim
                        (String.sub segment (i + 1)
                           (String.length segment - i - 1))
                    in
                    let value =
                      if raw <> "" && raw.[0] = '"' then
                        parse_auth_param_value raw
                      else first_word raw
                    in
                    (match value with
                    | None -> None
                    | Some value ->
                        let lower_name = String.lowercase_ascii name in
                        let value =
                          if lower_name = "resource_metadata" then
                            let value = String.trim value in
                            match join_url resource value with
                            | Some url
                              when value <> ""
                                   && (match Http.parse_url url with
                                      | Some u ->
                                          u.scheme = "http"
                                          || u.scheme = "https"
                                      | None -> false)
                                   && origin_of_url url
                                      = origin_of_url resource ->
                                Some url
                            | _ -> None
                          else if lower_name = "scope" then Some value
                          else None
                        in
                        Option.map
                          (fun value ->
                            let value =
                              replace_all ~pattern:"\\" ~with_:"\\\\" value
                              |> replace_all ~pattern:"\"" ~with_:"\\\""
                              |> replace_all ~pattern:"=" ~with_:"\\="
                            in
                            Printf.sprintf "%s=\"%s\"" name value)
                          value))
              segments
          in
          if fields = [] then None
          else Some ("Bearer " ^ String.concat ", " fields)
      | _ -> None)

let discovery_challenges ~resource header =
  let segments, _complete = split_unquoted_segments header in
  (* chunk_by: a segment joins the current challenge when it
     is empty or parses as an auth-param. *)
  let chunks =
    List.fold_left
      (fun acc segment ->
        match acc with
        | [] -> [ [ segment ] ]
        | current :: rest ->
            if
              String.trim segment = ""
              || parse_auth_param segment <> None
            then (current @ [ segment ]) :: rest
            else [ segment ] :: current :: rest)
      [] segments
    |> List.rev
  in
  List.filter_map (discovery_challenge ~resource) chunks

type insufficient_scope_challenge = {
  www_authenticate_header : string;
  required_scope : string option;
}

let valid_scope scope =
  List.for_all valid_scope_token (String.split_on_char ' ' scope)

let parse_bearer_insufficient_scope header =
  let segments, complete = split_unquoted_segments header in
  if not complete then None
  else
    (* Parameter state per field: missing / value / invalid. *)
    let add state name value =
      let error, scope = state in
      let update current =
        match (current, value) with
        | `Missing, Some v -> `Value v
        | `Missing, None | `Value _, _ | `Invalid, _ -> `Invalid
      in
      if String.lowercase_ascii name = "error" then (update error, scope)
      else if String.lowercase_ascii name = "scope" then
        (error, update scope)
      else state
    in
    let finish = function
      | None -> None
      | Some (`Value "insufficient_scope", scope) ->
          Some
            (match scope with
            | `Value scope when valid_scope scope -> Some scope
            | _ -> None)
      | Some _ -> None
    in
    let parse_challenge_start segment =
      let segment = String.trim segment in
      let ws =
        let rec find i =
          if i >= String.length segment then None
          else if
            segment.[i] = ' ' || segment.[i] = '\t'
            || segment.[i] = '\n' || segment.[i] = '\r'
          then Some i
          else find (i + 1)
        in
        find 0
      in
      match ws with
      | Some i ->
          let scheme = String.sub segment 0 i in
          if is_http_token scheme then
            Some
              ( scheme,
                parse_auth_param
                  (String.sub segment i (String.length segment - i)) )
          else None
      | None ->
          if is_http_token segment then Some (segment, None) else None
    in
    let rec go challenge = function
      | [] -> finish challenge
      | segment :: rest -> (
          match parse_auth_param segment with
          | Some (name, value) ->
              go
                (Option.map (fun state -> add state name value) challenge)
                rest
          | None -> (
              match finish challenge with
              | Some _ as found -> found
              | None -> (
                  match parse_challenge_start segment with
                  | None -> None
                  | Some (scheme, parameter) ->
                      if String.lowercase_ascii scheme = "bearer" then
                        let state =
                          match parameter with
                          | Some (name, value) ->
                              add (`Missing, `Missing) name value
                          | None -> (`Missing, `Missing)
                        in
                        go (Some state) rest
                      else go None rest)))
    in
    go None segments

let insufficient_scope_challenge headers =
  List.find_map
    (fun (name, value) ->
      if String.lowercase_ascii name = "www-authenticate" then
        Option.map
          (fun required_scope ->
            { www_authenticate_header = value; required_scope })
          (parse_bearer_insufficient_scope value)
      else None)
    headers

(* The pointer RMCP follows: first same-origin
   resource_metadata across Bearer challenges. *)
let challenge_resource_metadata ~resource headers =
  List.find_map
    (fun (name, value) ->
      if String.lowercase_ascii name = "www-authenticate" then
        List.find_map
          (fun challenge ->
            match parse_auth_param (String.sub challenge 7 (String.length challenge - 7)) with
            | Some (param, Some url)
              when String.lowercase_ascii param = "resource_metadata" ->
                Some url
            | _ ->
                (* fields after the first are comma-separated *)
                let segments, _ = split_unquoted_segments challenge in
                List.find_map
                  (fun segment ->
                    match parse_auth_param segment with
                    | Some (param, Some url)
                      when String.lowercase_ascii param
                           = "resource_metadata" ->
                        Some url
                    | _ -> None)
                  segments)
          (discovery_challenges ~resource value)
      else None)
    headers

let json_string_list j key =
  match J.get key j with
  | Some (J.Arr items) ->
      List.filter_map (function J.Str s -> Some s | _ -> None) items
  | _ -> []

let parse_protected_resource body =
  match J.of_string body with
  | Error _ -> None
  | Ok j ->
      Some
        {
          prm_resource = J.get_string "resource" j;
          prm_authorization_servers = json_string_list j "authorization_servers";
          prm_scopes_supported = json_string_list j "scopes_supported";
        }

(* A document without both endpoints is not usable published
   metadata (a direct issuer publishing only device and token
   endpoints yields no discovery result; synthesized legacy
   endpoints are discarded, never returned). *)
let parse_authorization_metadata body =
  match J.of_string body with
  | Error _ -> `Invalid
  | Ok j -> (
      match
        ( J.get_string "authorization_endpoint" j,
          J.get_string "token_endpoint" j )
      with
      | Some authorization_endpoint, Some token_endpoint ->
          let additional =
            match j with
            | J.Obj fields ->
                List.filter
                  (fun (key, _) ->
                    key <> "issuer" && key <> "authorization_endpoint"
                    && key <> "token_endpoint")
                  fields
            | _ -> []
          in
          `Metadata
            {
              meta_issuer = J.get_string "issuer" j;
              meta_authorization_endpoint = authorization_endpoint;
              meta_token_endpoint = token_endpoint;
              meta_additional_fields = additional;
            }
      | _ -> `Unusable)

(* Discovery fetch sequence over an injected sender (sqrequest
   in production). One overall 5s deadline covers the probe,
   protected-resource and authorization-server fetches;
   classification between requests mirrors the upstream
   timeout wrapper. 404/405 candidates are absent documents;
   other non-success statuses and transport errors are
   discovery failures. An issuer mismatch in a published
   document is a failure, not a fallback. *)
type discovery_sender = T.http_request -> (T.http_response, string) result

let discover_authorization_metadata_with ~send ~url =
  let started = Unix.gettimeofday () in
  let expired () =
    Unix.gettimeofday () -. started
    > float_of_int discovery_timeout_seconds
  in
  let get target =
    if expired () then Error Discovery_timed_out
    else
      match send { T.meth = "GET"; url = target; headers = []; body = None } with
      | Error _ -> Error Discovery_failed
      | Ok resp -> Ok resp
  in
  let absent status = status = 404 || status = 405 in
  (* Probe the resource itself for a challenge pointer. Any
     probe outcome other than a same-origin pointer falls
     through to local well-known metadata. *)
  let pointer =
    match get url with
    | Ok resp when resp.T.status = 401 -> (
        challenge_resource_metadata ~resource:url resp.T.headers)
    | _ -> None
  in
  if expired () then Error Discovery_timed_out
  else
    let rec fetch_protected = function
      | [] -> Ok None
      | target :: rest -> (
          match get target with
          | Error e -> Error e
          | Ok resp ->
              if resp.T.status >= 200 && resp.T.status < 300 then
                match parse_protected_resource resp.T.body with
                | Some _ as found -> Ok found
                | None -> fetch_protected rest
              else if absent resp.T.status then fetch_protected rest
              else Error Discovery_failed)
    in
    let protected_targets =
      (match pointer with Some target -> [ target ] | None -> [])
      @ protected_resource_candidates url
    in
    match fetch_protected protected_targets with
    | Error e -> Error e
    | Ok protected ->
        let scopes =
          match protected with
          | None -> []
          | Some prm ->
              prm.prm_scopes_supported
              |> List.filter valid_scope_token
              |> List.fold_left
                   (fun acc scope ->
                     if List.mem scope acc then acc else acc @ [ scope ])
                   []
        in
        let issuers =
          match protected with
          | Some prm when prm.prm_authorization_servers <> [] ->
              prm.prm_authorization_servers
          | _ -> [ url ]
        in
        let rec fetch_issuer = function
          | [] -> Ok None
          | issuer :: rest_issuers -> (
              let rec fetch_candidate = function
                | [] -> fetch_issuer rest_issuers
                | target :: rest -> (
                    match get target with
                    | Error e -> Error e
                    | Ok resp ->
                        if resp.T.status >= 200 && resp.T.status < 300 then
                          match parse_authorization_metadata resp.T.body with
                          | `Metadata metadata ->
                              if
                                metadata.meta_issuer <> None
                                && metadata.meta_issuer <> Some issuer
                              then Error Discovery_failed
                              else Ok (Some (metadata, scopes))
                          | `Unusable -> Ok None
                          | `Invalid -> Error Discovery_failed
                        else if absent resp.T.status then
                          fetch_candidate rest
                        else Error Discovery_failed)
              in
              fetch_candidate (authorization_server_candidates issuer))
        in
        fetch_issuer issuers

let discover_authorization_metadata ~url =
  discover_authorization_metadata_with ~send:T.Sqrequest_transport.send ~url

(* ---------- cloud-config/src/discovery.rs ---------- *)

(* resolve_oauth: explicit settings win without any discovery
   traffic. Otherwise discovery runs under the 5s deadline;
   no published metadata means anonymous only when nothing was
   configured, and an error when overrides were supplied
   (configured OAuth never silently becomes anonymous). A
   client_id is required from the overrides. The device
   endpoint comes from the override, else the metadata
   additional field, whose non-string shape is an error.
   Scopes: override (including []) wins, else the protected
   resource's discovered scopes. Credentials store is the
   default (keyring) for managed config-server OAuth. *)
let resolve_oauth_with ~send ~issuer configured =
  match configured with
  | Some (Explicit_oauth session) -> Ok (Some session)
  | _ -> (
      let overrides =
        match configured with
        | Some (Discover_oauth o) -> Some o
        | _ -> None
      in
      match discover_authorization_metadata_with ~send ~url:issuer with
      | Error e -> Error e
      | Ok None ->
          if overrides <> None then
            Error
              (Discovery_other
                 "OAuth metadata unavailable; publish discovery metadata \
                  or set authorization_url and token_url")
          else Ok None
      | Ok (Some (metadata, resource_scopes)) -> (
          let overrides = Option.value overrides ~default:default_overrides in
          match overrides.ov_client_id with
          | None ->
              Error
                (Discovery_invalid_input
                   "OAuth discovery requires a client ID. Set \
                    gateway.auth.client_id or \
                    config_server.oauth.client_id in requirements.toml.")
          | Some client_id -> (
              let device =
                match overrides.ov_device_authorization_url with
                | Some _ as url -> Ok url
                | None -> (
                    match
                      List.assoc_opt "device_authorization_endpoint"
                        metadata.meta_additional_fields
                    with
                    | None | Some J.Null -> Ok None
                    | Some (J.Str url) -> Ok (Some url)
                    | Some _ ->
                        Error
                          (Discovery_other
                             "OAuth discovery device endpoint is invalid"))
              in
              match device with
              | Error e -> Error e
              | Ok device_authorization_url ->
                  Ok
                    (Some
                       {
                         Info.authorization_url =
                           metadata.meta_authorization_endpoint;
                         token_url = metadata.meta_token_endpoint;
                         device_authorization_url;
                         client_id;
                         resource = overrides.ov_resource;
                         scopes =
                           Option.value overrides.ov_scopes
                             ~default:resource_scopes;
                         redirect_port = overrides.ov_redirect_port;
                         credentials_store = Info.Keyring;
                       }))))

(* resolve_config_server: validate first; reuse the previous
   resolution only when the configured server, outbound proxy
   policy and system-proxy fallback all match (discovered
   settings stay in memory, keyed by that triple); the reused
   resolved server is revalidated. Fresh resolution keeps the
   configured base_url spelling and stores explicit OAuth. *)
let resolve_config_server_with ~send config ~outbound_proxy_policy
    ~system_proxy_fallback previous =
  match validated_base_url config with
  | Error message -> Error (Discovery_other message)
  | Ok _ -> (
      match previous with
      | Some prev
        when prev.res_configured = config
             && prev.res_outbound_proxy_policy = outbound_proxy_policy
             && prev.res_system_proxy_fallback = system_proxy_fallback -> (
          match validated_base_url prev.res_resolved with
          | Error message -> Error (Discovery_other message)
          | Ok _ -> Ok prev)
      | _ -> (
          match resolve_oauth_with ~send ~issuer:config.cs_base_url config.cs_oauth with
          | Error e -> Error e
          | Ok oauth ->
              let resolved =
                {
                  cs_base_url = config.cs_base_url;
                  cs_oauth = Option.map (fun o -> Explicit_oauth o) oauth;
                }
              in
              (match validated_base_url resolved with
              | Error message -> Error (Discovery_other message)
              | Ok _ ->
                  Ok
                    {
                      res_outbound_proxy_policy = outbound_proxy_policy;
                      res_system_proxy_fallback = system_proxy_fallback;
                      res_configured = config;
                      res_resolved = resolved;
                    })))

(* ---------- models_endpoint.rs endpoint selection ---------- *)

(* supports_gateway_catalog / is_provider_catalog: only probe
   routes owned by the configured gateway. An explicit catalog
   URL on another origin keeps its existing auth rules;
   automatic discovery must not widen token delivery. Without
   a catalog URL the base must be https with no query. *)
let supports_gateway_catalog info =
  MR.supports_gateway_catalog info

let is_provider_catalog info = MR.is_provider_catalog info

let has_provider_api_key info =
  info.Info.env_key <> None || info.Info.experimental_bearer_token <> None

let supports_api_key_models info =
  is_provider_catalog info
  || (Info.is_openai info && info.Info.base_url = None)

(* uses_api_key_auth: a provider key always counts; a login
   API key counts unless a gateway catalog would receive it
   without requires_openai_auth. *)
let uses_api_key_auth info login_is_api_key =
  has_provider_api_key info
  || (login_is_api_key
     && ((not (supports_gateway_catalog info)) || info.Info.requires_openai_auth))

let is_default_openai_route info =
  Info.is_openai info
  &&
  match info.Info.base_url with
  | None -> true
  | Some base_url -> (
      (* Url::parse normalization: default port elided, dot
         segments resolved, host lowercased; the trimmed
         serialization must equal the default route. *)
      match Http.parse_url base_url with
      | Some url ->
          let segments =
            List.fold_left
              (fun acc segment ->
                match segment with
                | "" | "." -> acc
                | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
                | segment -> segment :: acc)
              [] (String.split_on_char '/' url.Http.path)
            |> List.rev
          in
          url.Http.scheme = "https"
          && (match url.Http.host with
             | Some host -> String.lowercase_ascii host = "chatgpt.com"
             | None -> false)
          && (url.Http.port = None || url.Http.port = Some 443)
          && url.Http.username = "" && url.Http.password = None
          && url.Http.query = None && url.Http.fragment = None
          && segments = [ "backend-api"; "codex" ]
      | None -> false)

(* provider_uses_first_party_auth_path (provider.Info.rs). *)
let provider_uses_first_party_auth_path info =
  info.Info.requires_openai_auth && info.Info.env_key = None
  && info.Info.experimental_bearer_token = None && info.Info.auth = None
  && info.Info.auth = None && info.Info.aws = None

(* bundled_model_auth: only the default OpenAI route; a
   provider key means ApiKey, else the login auth mode on the
   first-party path. *)
let bundled_model_auth info ~login_api_auth_mode =
  if not (is_default_openai_route info) then None
  else if has_provider_api_key info then Some Codex_auth.Api_key
  else if not (provider_uses_first_party_auth_path info) then None
  else login_api_auth_mode

(* supports_tool_search_fallback: first-party path plus a
   Codex-backend login, then the capability flag, else the
   default OpenAI route. *)
let supports_tool_search_fallback info ~current_auth_uses_codex_backend =
  if
    (not (provider_uses_first_party_auth_path info))
    || not current_auth_uses_codex_backend
  then false
  else if
    match info.Info.capabilities with
    | Some caps -> caps.tool_search_fallback
    | None -> false
  then true
  else is_default_openai_route info

let auth_requires_resolution info ~needs_proactive_refresh =
  Info.has_command_auth info || needs_proactive_refresh

(* for_originator: replace any originator header (any case) in
   both static and env header maps with the catalog
   originator; the endpoint is otherwise identical. *)
let provider_for_originator info originator =
  let strip headers =
    List.filter
      (fun (name, _) -> String.lowercase_ascii name <> "originator")
      headers
  in
  {
    info with
    Info.http_headers =
      Some
        (strip (Option.value info.Info.http_headers ~default:[])
        @ [ ("originator", MR.originator_to_string originator) ]);
    env_http_headers = Option.map strip info.Info.env_http_headers;
  }

(* Redirect policy: provider catalogs reject redirects, as do
   gateway configs exporting credentials or forwarding the
   OpenAI credential in a custom header, so a custom auth
   header cannot travel beyond the configured gateway.
   Reject also disables request logging upstream. *)
type redirect_policy = Redirect_default | Redirect_reject

let catalog_redirect_policy info =
  if
    is_provider_catalog info
    ||
    match info.Info.gateway_oauth with
    | Some cfg -> Info.gateway_rejects_redirects cfg
    | None -> false
  then Redirect_reject
  else Redirect_default

(* A catalog refresh must not open a browser: when the gateway
   catalog is supported, the shared gateway auth manager is
   used without interactive login. *)
let catalog_interactive_login_allowed info = not (supports_gateway_catalog info)

(* catalog_request_url (codex-api endpoint/models.rs): full
   catalog URL, provider query params appended in order, then
   client_version; existing query preserved; relative URLs
   are an InvalidRequest. *)
let catalog_request_url ~query_params ~catalog_url ~client_version =
  match Http.parse_url catalog_url with
  | None -> Error "model_catalog_url must be an absolute URL"
  | Some parts when parts.host = None ->
      Error "model_catalog_url must be an absolute URL"
  | Some _ ->
      let pairs =
        Option.value query_params ~default:[]
        @ [ ("client_version", client_version) ]
      in
      let encoded =
        String.concat "&"
          (List.map
             (fun (k, v) -> form_encode k ^ "=" ^ form_encode v)
             pairs)
      in
      let separator = if String.contains catalog_url '?' then "&" else "?" in
      (* url crate: a trailing '?' or '&' joins without another
         separator; fragments stay after the query. *)
      let base, fragment =
        match String.index_opt catalog_url '#' with
        | Some i ->
            ( String.sub catalog_url 0 i,
              String.sub catalog_url i (String.length catalog_url - i) )
        | None -> (catalog_url, "")
      in
      let separator =
        if ends_with "?" base || ends_with "&" base then "" else separator
      in
      Ok (base ^ separator ^ encoded ^ fragment)

(* request_url: GET {base}/models with provider query params
   from build_request, then client_version appended with '?'
   or '&' depending on the built URL. *)
let models_request_url ~base_url ~query_params ~client_version =
  let base = trim_end_matches '/' base_url ^ "/models" in
  let with_params =
    match query_params with
    | Some ((_ :: _) as params) ->
        base ^ "?"
        ^ String.concat "&"
            (List.map (fun (k, v) -> k ^ "=" ^ v) params)
    | _ -> base
  in
  let separator = if String.contains with_params '?' then "&" else "?" in
  with_params ^ separator ^ "client_version=" ^ client_version

type catalog_endpoint_plan = {
  plan_request_url : string;
  plan_provider_catalog : bool;
  plan_supports_gateway : bool;
  plan_redirect_policy : redirect_policy;
  plan_interactive_login_allowed : bool;
  plan_response_body_limit_bytes : int option;
  plan_include_response_debug : bool;
  plan_timeout_seconds : int;
  plan_metric_auth_mode : string;
  plan_effective_base_url : string;
}

(* Endpoint selection (fetch_models): auth scope is the
   catalog URL when set, else the base URL. API-key auth with
   no configured base/catalog URL is served Codex metadata by
   the Codex backend (FedRAMP variant for FedRAMP keys), not
   the public /v1/models API. The implicit gateway catalog
   (provider catalog without an explicit URL) bounds the
   response body at 1MiB and suppresses response-debug
   telemetry; explicit catalogs are unbounded. Metric auth
   mode: api_key / chatgpt / none. *)
let catalog_endpoint_plan info ~api_base_url ~query_params ~client_version
    ~auth_is_api_key ~auth_present ~uses_fedramp_api_key =
  let provider_catalog = is_provider_catalog info in
  let effective_base_url =
    if
      (auth_is_api_key || has_provider_api_key info)
      && supports_api_key_models info && info.Info.base_url = None
      && info.Info.model_catalog_url = None
    then
      if uses_fedramp_api_key then MR.fedramp_codex_base_url
      else Info.chatgpt_codex_base_url
    else api_base_url
  in
  let request_url =
    match info.Info.model_catalog_url with
    | Some catalog_url ->
        catalog_request_url ~query_params ~catalog_url ~client_version
    | None ->
        Ok
          (models_request_url ~base_url:effective_base_url ~query_params
             ~client_version)
  in
  match request_url with
  | Error e -> Error e
  | Ok plan_request_url ->
      Ok
        {
          plan_request_url;
          plan_provider_catalog = provider_catalog;
          plan_supports_gateway = supports_gateway_catalog info;
          plan_redirect_policy = catalog_redirect_policy info;
          plan_interactive_login_allowed =
            catalog_interactive_login_allowed info;
          plan_response_body_limit_bytes =
            (if provider_catalog && info.Info.model_catalog_url = None then
               Some implicit_gateway_body_limit_bytes
             else None);
          plan_include_response_debug = not provider_catalog;
          plan_timeout_seconds = models_refresh_timeout_seconds;
          plan_metric_auth_mode =
            (if has_provider_api_key info || auth_is_api_key then "api_key"
             else if auth_present then "chatgpt"
             else "none");
          plan_effective_base_url = effective_base_url;
        }

let catalog_auth_scope info =
  match info.Info.model_catalog_url with
  | Some _ as url -> url
  | None -> info.Info.base_url

(* Provider catalog slug validation: unique, non-empty
   (after trim) slugs, exact wording. *)
let validate_provider_catalog_slugs models =
  let seen = ref [] in
  let bad =
    List.exists
      (fun (model : M.model_info) ->
        if String.trim model.slug = "" || List.mem model.slug !seen then true
        else begin
          seen := model.slug :: !seen;
          false
        end)
      models
  in
  if bad then
    Error "model catalog must contain unique, non-empty model slugs"
  else Ok ()

(* Error classification/redaction for a provider catalog:
   transport HTTP diagnostics (url, headers, body) are dropped
   because provider diagnostics may echo URL credentials or
   other secrets; the status survives for the 401/403
   invalidation rule. Credentials-rejected details
   (RefreshTokenFailed / GatewayLoginRequired) are carried
   separately by the caller. *)
type catalog_fetch_error = {
  fetch_status : int option;
  fetch_message : string;
  fetch_credentials_rejected : bool;
  fetch_url : string option;
  fetch_headers : (string * string) list option;
  fetch_body : string option;
}

let redact_catalog_error ~provider_catalog error =
  if provider_catalog && error.fetch_status <> None then
    { error with fetch_url = None; fetch_headers = None; fetch_body = None }
  else error

let catalog_access_denied error =
  match error.fetch_status with Some (401 | 403) -> true | _ -> false

(* Fetch execution over the injected sender: body limit is
   enforced before decoding, ETag is captured, decode failure
   wording matches ModelsClient::list_models, and provider
   catalogs pass slug validation. Timeout is the caller's
   5s wrapper (RequestTimeout upstream). *)
let fetch_catalog_with ~send plan ~headers ~identity =
  match
    send { T.meth = "GET"; url = plan.plan_request_url; headers; body = None }
  with
  | Error message ->
      Error
        {
          fetch_status = None;
          fetch_message = message;
          fetch_credentials_rejected = false;
          fetch_url = Some plan.plan_request_url;
          fetch_headers = None;
          fetch_body = None;
        }
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match plan.plan_response_body_limit_bytes with
        | Some limit when String.length resp.T.body > limit ->
            Error
              (redact_catalog_error ~provider_catalog:plan.plan_provider_catalog
                 {
                   fetch_status = None;
                   fetch_message =
                     Printf.sprintf
                       "response body exceeds the %d byte limit" limit;
                   fetch_credentials_rejected = false;
                   fetch_url = Some plan.plan_request_url;
                   fetch_headers = Some resp.T.headers;
                   fetch_body = None;
                 })
        | _ -> (
            match J.of_string resp.T.body with
            | Error e ->
                Error
                  {
                    fetch_status = Some resp.T.status;
                    fetch_message =
                      Printf.sprintf
                        "failed to decode models response: %s (body: %d \
                         bytes)"
                        e (String.length resp.T.body);
                    fetch_credentials_rejected = false;
                    fetch_url = None;
                    fetch_headers = None;
                    fetch_body = None;
                  }
            | Ok j -> (
                match M.models_response_of_json j with
                | Error e ->
                    Error
                      {
                        fetch_status = Some resp.T.status;
                        fetch_message = e;
                        fetch_credentials_rejected = false;
                        fetch_url = None;
                        fetch_headers = None;
                        fetch_body = None;
                      }
                | Ok models -> (
                    let slug_check =
                      if plan.plan_provider_catalog then
                        validate_provider_catalog_slugs models
                      else Ok ()
                    in
                    match slug_check with
                    | Error message ->
                        Error
                          {
                            fetch_status = Some resp.T.status;
                            fetch_message = message;
                            fetch_credentials_rejected = false;
                            fetch_url = None;
                            fetch_headers = None;
                            fetch_body = None;
                          }
                    | Ok () ->
                        Ok
                          {
                            MR.models;
                            etag =
                              List.find_map
                                (fun (k, v) ->
                                  if String.lowercase_ascii k = "etag" then
                                    Some v
                                  else None)
                                resp.T.headers;
                            identity;
                          })))
      else
        Error
          (redact_catalog_error ~provider_catalog:plan.plan_provider_catalog
             {
               fetch_status = Some resp.T.status;
               fetch_message =
                 Printf.sprintf
                   "models endpoint request failed with status %d"
                   resp.T.status;
               fetch_credentials_rejected = false;
               fetch_url = Some plan.plan_request_url;
               fetch_headers = Some resp.T.headers;
               fetch_body = Some resp.T.body;
             })

(* ---------- catalog_lookups.rs / lookup.rs ---------- *)

type catalog_lookup_purpose =
  | Purpose_foreground
  | Purpose_thread_start
  | Purpose_cold_resume
  | Purpose_warmup
  | Purpose_maintenance

let catalog_lookup_purpose_to_string = function
  | Purpose_foreground -> "foreground"
  | Purpose_thread_start -> "thread_start"
  | Purpose_cold_resume -> "cold_resume"
  | Purpose_warmup -> "warmup"
  | Purpose_maintenance -> "maintenance"

type catalog_lookup_result =
  | Lookup_hit
  | Lookup_miss
  | Lookup_bypass
  | Lookup_error
  | Lookup_fallback

let catalog_lookup_result_to_string = function
  | Lookup_hit -> "hit"
  | Lookup_miss -> "miss"
  | Lookup_bypass -> "bypass"
  | Lookup_error -> "error"
  | Lookup_fallback -> "fallback"

type catalog_lookup_source =
  | Source_core_memory
  | Source_startup_memory
  | Source_shared_cache
  | Source_disk
  | Source_other_cache
  | Source_endpoint
  | Source_fallback
  | Source_none

let catalog_lookup_source_to_string = function
  | Source_core_memory -> "core_memory"
  | Source_startup_memory -> "startup_memory"
  | Source_shared_cache -> "shared_cache"
  | Source_disk -> "disk"
  | Source_other_cache -> "other_cache"
  | Source_endpoint -> "endpoint"
  | Source_fallback -> "fallback"
  | Source_none -> "none"

let catalog_lookup_metric = "codex.remote_models.lookup.outcome"
let catalog_fetch_metric = "codex.remote_models.fetch_update.duration_ms"
let catalog_http_attempt_metric = "codex.remote_models.http_get_attempt"

type cache_layer = Layer_startup_memory | Layer_shared | Layer_disk | Layer_other

let cache_layer_source = function
  | Layer_startup_memory -> Source_startup_memory
  | Layer_shared -> Source_shared_cache
  | Layer_disk -> Source_disk
  | Layer_other -> Source_other_cache

type catalog_selection_kind =
  | Selection_current_snapshot
  | Selection_fallback
  | Selection_discovery_disabled

type catalog_resolution =
  | Resolution_snapshot
  | Resolution_cached of cache_layer * int64
  | Resolution_fetched of int64 option
  | Resolution_disabled
  | Resolution_failed

(* Resolution::selected: usable means the current snapshot was
   selected, initialized, and not invalidated. *)
let resolution_selected resolution ~selection ~initialized ~invalidated
    ~generation =
  let usable =
    selection = Selection_current_snapshot && initialized && not invalidated
  in
  let source = if usable then Source_core_memory else Source_fallback in
  match resolution with
  | Resolution_disabled -> (Lookup_bypass, source)
  | Resolution_snapshot when selection = Selection_discovery_disabled ->
      (Lookup_bypass, source)
  | Resolution_failed -> (Lookup_error, source)
  | Resolution_fetched fetched_generation ->
      if usable && fetched_generation = Some generation then
        (Lookup_miss, Source_endpoint)
      else (Lookup_miss, source)
  | Resolution_cached (layer, cached_generation)
    when usable && cached_generation = generation ->
      (Lookup_hit, cache_layer_source layer)
  | Resolution_snapshot | Resolution_cached _ ->
      if usable then (Lookup_hit, source) else (Lookup_fallback, source)

let lookup_busy = (Lookup_error, Source_none)

(* catalog_dispatch_target: attribute a catalog GET to the
   host's configured endpoint without emitting it. Same
   scheme/authority/path; configured query pairs must all be
   present with matching values, where a single configured
   value may repeat (the builder can append the same provider
   parameter or client_version again) and multiple configured
   values must match exactly in order. No configured endpoint
   in scope is "unclassified". *)
let catalog_dispatch_target ~expected request_url =
  match expected with
  | None -> "unclassified"
  | Some expected -> (
      match (Http.parse_url expected, Http.parse_url request_url) with
      | Some e, Some r -> (
          let prefix u =
            Printf.sprintf "%s://%s%s%s" u.Http.scheme
              (Option.value u.host ~default:"")
              (match u.port with
              | Some p -> Printf.sprintf ":%d" p
              | None -> "")
              (if u.path = "" then "/" else u.path)
          in
          if prefix e <> prefix r then "other"
          else
            match e.query with
            | None -> "configured"
            | Some _ ->
                let configured = query_pairs e.query in
                let sent = query_pairs r.query in
                let keys =
                  List.fold_left
                    (fun acc (k, _) ->
                      if List.mem k acc then acc else acc @ [ k ])
                    [] configured
                in
                let matches =
                  List.for_all
                    (fun key ->
                      let want =
                        List.filter_map
                          (fun (k, v) -> if k = key then Some v else None)
                          configured
                      in
                      let got =
                        List.filter_map
                          (fun (k, v) -> if k = key then Some v else None)
                          sent
                      in
                      match want with
                      | [ value ] ->
                          got <> [] && List.for_all (fun v -> v = value) got
                      | _ -> got = want)
                    keys
                in
                if matches then "configured" else "other")
      | _ -> "other")

(* ---------- cache.rs file partition ---------- *)

(* FileModelsCache::for_originator: models_cache.json becomes
   models_cache.<originator>.json (with_extension replaces
   only the final extension). A backend that cannot partition
   returns None and the originator catalog gets no cache, so
   it cannot overwrite the default catalog. *)
let originator_cache_path cache_path originator =
  let dir = Filename.dirname cache_path in
  let base = Filename.basename cache_path in
  let stem =
    match String.rindex_opt base '.' with
    | Some i when i > 0 -> String.sub base 0 i
    | _ -> base
  in
  Filename.concat dir
    (Printf.sprintf "%s.%s.json" stem (MR.originator_to_string originator))

(* ModelsCacheEntry::is_fresh: zero TTL is never fresh; age
   (negative for a future fetched_at) must not exceed TTL. *)
let cache_entry_is_fresh ~now ~fetched_at ~ttl_seconds =
  ttl_seconds > 0 && now -. fetched_at <= float_of_int ttl_seconds

(* refresh_ttl decision: renew only on version+identity+etag
   match once past half the TTL; a missing entry is the
   "cache not found" error, a mismatch is a silent no-op. *)
type ttl_refresh_decision = Ttl_renew | Ttl_noop | Ttl_not_found

let ttl_refresh_decision entry ~client_version ~identity ~etag ~now
    ~ttl_seconds =
  match entry with
  | None -> Ttl_not_found
  | Some (entry : M.models_cache_entry) ->
      if
        entry.client_version <> Some client_version
        || entry.identity <> Some identity || entry.etag <> Some etag
        || cache_entry_is_fresh ~now ~fetched_at:entry.fetched_at
             ~ttl_seconds:(ttl_seconds / 2)
      then Ttl_noop
      else Ttl_renew

let cache_not_found_message = "cache not found"

(* ---------- manager.rs remaining surface ---------- *)

(* build_available_models: sort by priority (stable), project
   presets, filter by auth (ChatGPT backend shows all,
   otherwise API-supported only), mark the default by picker
   visibility. *)
let build_available_models models ~uses_codex_backend =
  let sorted =
    List.stable_sort
      (fun (a : M.model_info) (b : M.model_info) ->
        compare a.priority b.priority)
      models
  in
  let presets = List.map MR.model_preset_of_model_info sorted in
  let presets =
    MR.filter_presets_by_auth presets ~chatgpt_mode:uses_codex_backend
  in
  MR.mark_default_by_picker_visibility presets;
  presets

let default_model_from_available presets =
  match
    List.find_opt (fun p -> p.MR.preset_is_default) presets
  with
  | Some preset -> preset.preset_model
  | None -> (
      match presets with
      | preset :: _ -> preset.preset_model
      | [] -> "")

let requested_model_is_available requested presets =
  match requested with
  | None -> false
  | Some requested ->
      List.exists (fun p -> p.MR.preset_model = requested) presets

(* get_default_model, trait default: a provided model is
   preserved; otherwise the available default. Static catalog
   variant: with provider fallback allowed, a provided model
   survives only when available. *)
let get_default_model ~model ~available =
  match model with
  | Some model -> model
  | None -> default_model_from_available available

let static_get_default_model ~model ~allow_provider_model_fallback ~available =
  if allow_provider_model_fallback then
    if requested_model_is_available model available then
      Option.value model ~default:""
    else default_model_from_available available
  else
    match model with
    | Some model -> model
    | None -> default_model_from_available available

(* matches_access_programs: exactly one catalog row with the
   slug, carrying known (non-unknown-cyber) access programs
   equal to the model's, with equal specialty. *)
let matches_access_programs catalog (model : M.model_info) =
  let matches =
    List.filter (fun (entry : M.model_info) -> entry.slug = model.slug) catalog
  in
  match matches with
  | [ entry ] ->
      (match entry.available_access_programs with
      | Some programs ->
          J.get_bool "has_unknown_cyber_programs" programs <> Some true
          && entry.available_access_programs = model.available_access_programs
          && entry.model_specialty = model.model_specialty
      | None -> false)
  | _ -> false

(* find_model_by_longest_prefix / namespaced suffix: longest
   slug that prefixes the requested model (first wins ties);
   on a miss, one simple namespace segment may be stripped
   (alphanumeric, '_' or '-', suffix without '/'). *)
let find_model_by_longest_prefix model candidates =
  List.fold_left
    (fun best (candidate : M.model_info) ->
      if not (starts_with candidate.slug model) then best
      else
        match best with
        | Some current
          when String.length candidate.slug <= String.length current.M.slug ->
            best
        | _ -> Some candidate)
    None candidates

let find_model_by_namespaced_suffix model candidates =
  match String.index_opt model '/' with
  | None -> None
  | Some i ->
      let namespace = String.sub model 0 i in
      let suffix =
        String.sub model (i + 1) (String.length model - i - 1)
      in
      if
        String.contains suffix '/'
        || namespace = ""
        || not
             (String.for_all
                (fun c ->
                  (c >= 'a' && c <= 'z')
                  || (c >= 'A' && c <= 'Z')
                  || (c >= '0' && c <= '9')
                  || c = '_' || c = '-')
                namespace)
      then None
      else find_model_by_longest_prefix suffix candidates

let find_model_from_candidates model candidates =
  match find_model_by_longest_prefix model candidates with
  | Some _ as found -> found
  | None -> find_model_by_namespaced_suffix model candidates

(* model_info.rs model_info_from_slug: minimal fallback
   descriptor for unknown slugs. model_messages carries the
   bundled base instructions template upstream
   (BASE_INSTRUCTIONS, models-manager/prompt.md, embedded in
   Codex_base_instructions_data); the parameter form remains
   for callers with an explicit template. *)
let model_info_from_slug ~base_instructions slug : M.model_info =
  {
    M.guardian = None;
    slug;
    display_name = slug;
    description = None;
    default_reasoning_level = None;
    supported_reasoning_levels = [];
    shell_type = M.Unified_exec;
    visibility = M.Visibility_none;
    supported_in_api = true;
    priority = 99;
    additional_speed_tiers = [];
    service_tiers = [];
    default_service_tier = None;
    available_access_programs = None;
    availability_nux = None;
    upgrade = None;
    model_messages =
      Some
        (J.obj
           [ ("instructions_template", J.str base_instructions) ]);
    skill_catalog_layout = None;
    defer_skill_tools = None;
    short_skill_tool_descriptions = None;
    include_skills_usage_instructions = false;
    include_plugin_usage_instructions = false;
    include_apps_usage_instructions = false;
    supports_reasoning_summary_parameter = true;
    default_reasoning_summary = M.Summary_auto;
    support_verbosity = false;
    default_verbosity = None;
    apply_patch_tool_type = None;
    web_search_tool_type = M.Web_search_text;
    truncation_policy = { M.mode = M.Bytes; limit = 10_000L };
    supports_image_detail_original = false;
    context_window = Some 272_000L;
    max_context_window = Some 272_000L;
    auto_compact_token_limit = None;
    comp_hash = None;
    effective_context_window_percent = 95L;
    experimental_supported_tools = [];
    input_modalities = M.default_input_modalities;
    supports_search_tool = false;
    deferred_message_user_tools = false;
    defer_environment_context = false;
    supports_experimental_context = false;
    use_responses_lite = false;
    supports_reasoning_effort_updates = false;
    node_repl_auto_review_required = false;
    node_repl_disabled = false;
    auto_review_model_override = None;
    model_specialty = None;
    tool_mode = None;
    multi_agent_version = None;
    multi_agent_reasoning_effort = None;
    multi_agent_tools_in_code_mode = None;
    code_mode_all_tools_schema = None;
    compress_skill_paths = None;
    model_etag = None;
    pathless_host_skills = None;
    injected_additional_context_keys = None;
    extra = [];
  }

(* approx_bytes_for_tokens (utils-output-truncation): 4 bytes
   per token. *)
let approx_bytes_for_tokens tokens = tokens * 4

(* strip_personality_section: remove the "# Personality" H1
   section up to the next H1 heading (or end). *)
let strip_personality_section instructions =
  let lines =
    let rec split acc start i =
      if i >= String.length instructions then
        if start < String.length instructions then
          List.rev ((start, String.sub instructions start (i - start)) :: acc)
        else List.rev acc
      else if instructions.[i] = '\n' then
        split
          ((start, String.sub instructions start (i + 1 - start)) :: acc)
          (i + 1) (i + 1)
      else split acc start (i + 1)
    in
    split [] 0 0
  in
  let strip_eol line =
    let line =
      if ends_with "\n" line then String.sub line 0 (String.length line - 1)
      else line
    in
    if ends_with "\r" line then String.sub line 0 (String.length line - 1)
    else line
  in
  let is_h1 line =
    starts_with "#" line
    &&
    let rest = String.sub line 1 (String.length line - 1) in
    rest = "" || starts_with " " rest || starts_with "\t" rest
  in
  let rec find_start = function
    | [] -> None
    | (offset, line) :: rest ->
        if strip_eol line = "# Personality" then Some (offset, rest)
        else find_start rest
  in
  match find_start lines with
  | None -> instructions
  | Some (section_start, rest) ->
      let section_end =
        match
          List.find_opt (fun (_, line) -> is_h1 (strip_eol line)) rest
        with
        | Some (offset, _) -> offset
        | None -> String.length instructions
      in
      String.sub instructions 0 section_start
      ^ String.sub instructions section_end
          (String.length instructions - section_end)

(* with_config_overrides: context window clamped by the model
   max, auto-compact limit replaced, tool output limit
   converted into the model's truncation mode, base
   instructions replace the template, personality None strips
   the personality section when no override is set. *)
let with_config_overrides (model : M.model_info)
    (config : MR.models_manager_config) =
  let model =
    match config.model_context_window with
    | Some context_window ->
        {
          model with
          M.context_window =
            Some
              (match model.max_context_window with
              | Some max_window -> min context_window max_window
              | None -> context_window);
        }
    | None -> model
  in
  let model =
    match config.model_auto_compact_token_limit with
    | Some limit -> { model with M.auto_compact_token_limit = Some limit }
    | None -> model
  in
  let model =
    match config.tool_output_token_limit with
    | Some token_limit ->
        let limit =
          match model.truncation_policy.mode with
          | M.Bytes -> Int64.of_int (approx_bytes_for_tokens token_limit)
          | M.Tokens -> Int64.of_int token_limit
        in
        {
          model with
          M.truncation_policy = { model.truncation_policy with limit };
        }
    | None -> model
  in
  match config.base_instructions with
  | Some base_instructions ->
      let messages =
        match model.model_messages with
        | Some (J.Obj fields) ->
            J.obj
              (("instructions_template", J.str base_instructions)
              :: List.remove_assoc "instructions_template" fields)
        | _ ->
            J.obj [ ("instructions_template", J.str base_instructions) ]
      in
      { model with M.model_messages = Some messages }
  | None ->
      if config.personality = Some "none" then
        match model.model_messages with
        | Some (J.Obj fields) -> (
            match List.assoc_opt "instructions_template" fields with
            | Some (J.Str template) ->
                {
                  model with
                  M.model_messages =
                    Some
                      (J.obj
                         (("instructions_template",
                           J.str (strip_personality_section template))
                         :: List.remove_assoc "instructions_template" fields));
                }
            | _ -> model)
        | _ -> model
      else model

type catalog_model = {
  catalog_model_info : M.model_info;
  catalog_model_origin : MR.model_origin;
}

(* construct_model_info: candidate metadata or the synthetic
   fallback, slug forced to the requested model, then config
   overrides; origin is preserved through adjustments. *)
let construct_model_info ~base_instructions model remote config =
  let resolved =
    match remote with
    | Some found -> found
    | None ->
        {
          catalog_model_info = model_info_from_slug ~base_instructions model;
          catalog_model_origin = MR.Unknown_origin;
        }
  in
  {
    resolved with
    catalog_model_info =
      with_config_overrides
        { resolved.catalog_model_info with M.slug = model }
        config;
  }

(* Bundled-base supply: unknown slugs get the upstream
   prompt.md template without the root integrator threading
   the asset through. *)
let bundled_base_instructions =
  Codex_base_instructions_data.base_instructions

let model_info_from_slug_bundled slug =
  model_info_from_slug ~base_instructions:bundled_base_instructions slug

let construct_model_info_bundled model remote config =
  construct_model_info ~base_instructions:bundled_base_instructions
    model remote config

let construct_model_info_from_candidates ~base_instructions model candidates
    origin config =
  let remote =
    Option.map
      (fun found ->
        { catalog_model_info = found; catalog_model_origin = origin })
      (find_model_from_candidates model candidates)
  in
  construct_model_info ~base_instructions model remote config

(* catalog.rs origins: provider origin only for exact
   provider rows in the current snapshot; everything else is
   bundled. *)
let model_origin ~selection ~provider_model_ids slug =
  if selection = Selection_current_snapshot && List.mem slug provider_model_ids
  then MR.Provider_origin
  else MR.Bundled_origin

let model_catalog_with_origins ~selection ~provider_model_ids models =
  List.map
    (fun (model : M.model_info) ->
      {
        catalog_model_info = model;
        catalog_model_origin =
          model_origin ~selection ~provider_model_ids model.slug;
      })
    models

(* StaticModelsManager: fixed catalog with its origin, never
   needs initialization, ignores discovery toggles and etag
   hints, confirms access programs against its own rows. *)
type static_manager = {
  static_models : M.model_info list;
  static_origin : MR.model_origin;
}

let static_needs_initialization _ = false
let static_set_api_key_discovery_enabled _ _ = ()
let static_refresh_if_new_etag _ _ = ()

let static_catalog manager =
  List.map
    (fun model ->
      {
        catalog_model_info = model;
        catalog_model_origin = manager.static_origin;
      })
    manager.static_models

let static_confirms_access_programs manager model =
  matches_access_programs manager.static_models model

let static_get_model_info manager slug config =
  construct_model_info_from_candidates
    ~base_instructions:bundled_base_instructions slug manager.static_models
    manager.static_origin config

let static_list_models manager ~uses_codex_backend =
  build_available_models manager.static_models ~uses_codex_backend

(* OpenAiModelsManager assembled entries (manager.rs):
   selection is discovery-disabled, else current snapshot only
   under its own identity, else the bundled/empty fallback. *)
let manager_selection (manager : MR.manager) =
  if MR.api_key_discovery_disabled manager then Selection_discovery_disabled
  else
    match (manager.MR.entry.M.identity, manager.MR.identity ()) with
    | Some id, Some current when id = current -> Selection_current_snapshot
    | _ -> Selection_fallback

let manager_catalog_with_origins (manager : MR.manager) =
  model_catalog_with_origins ~selection:(manager_selection manager)
    ~provider_model_ids:manager.MR.provider_model_ids
    (MR.snapshot_models manager)

let manager_list_models (manager : MR.manager) ~uses_codex_backend =
  build_available_models (MR.snapshot_models manager) ~uses_codex_backend

let manager_confirms_access_programs (manager : MR.manager) model =
  match MR.fresh_provider_catalog manager with
  | Some catalog -> matches_access_programs catalog.MR.refreshed_models model
  | None -> false

(* get_model_info: exact-only matching for an explicit provider
   catalog, longest-prefix/namespaced matching otherwise;
   bundled recovery only when the endpoint supplies bundled
   auth and no explicit model_catalog override is configured
   (an omitted bundled slug stays synthetic without it, an
   unknown ChatGPT slug inherits the bundled default's
   metadata as synthetic); synthetic metadata gains search
   tool support only under the tool-search fallback. *)
let manager_get_model_info (manager : MR.manager) slug
    (config : MR.models_manager_config) =
  let selection = manager_selection manager in
  let snapshot = MR.snapshot_models manager in
  let found =
    match manager.MR.source with
    | MR.Explicit_provider_catalog ->
        List.find_opt (fun (m : M.model_info) -> m.slug = slug) snapshot
    | MR.Default_catalog -> find_model_from_candidates slug snapshot
  in
  let remote =
    match found with
    | Some model ->
        Some
          {
            catalog_model_info = model;
            catalog_model_origin =
              model_origin ~selection
                ~provider_model_ids:manager.provider_model_ids model.slug;
          }
    | None ->
        if
          config.MR.model_catalog <> None || manager.MR.skip_bundled_seed
          || manager.MR.source <> MR.Default_catalog
        then None
        else
          match manager.MR.bundled_model_auth () with
          | None -> None
          | Some (uses_codex_backend, has_chatgpt_account) -> (
              let bundled = MR.fallback_models manager in
              match
                List.find_opt (fun (m : M.model_info) -> m.slug = slug) bundled
              with
              | Some entry ->
                  if uses_codex_backend || entry.M.supported_in_api then
                    Some
                      {
                        catalog_model_info = entry;
                        catalog_model_origin = MR.Bundled_origin;
                      }
                  else None
              | None ->
                  if not has_chatgpt_account then None
                  else
                    let visible =
                      List.filter
                        (fun (m : M.model_info) -> m.visibility = M.List)
                        bundled
                    in
                    match
                      List.fold_left
                        (fun best (m : M.model_info) ->
                          match best with
                          | Some current when current.M.priority <= m.priority
                            ->
                              best
                          | _ -> Some m)
                        None visible
                    with
                    | None -> None
                    | Some default ->
                        Some
                          {
                            catalog_model_info =
                              { default with M.display_name = slug };
                            catalog_model_origin = MR.Unknown_origin;
                          })
  in
  let resolved = construct_model_info_bundled slug remote config in
  if
    resolved.catalog_model_origin = MR.Unknown_origin
    && config.MR.model_catalog = None && manager.MR.supports_tool_search_fallback
  then
    {
      resolved with
      catalog_model_info =
        { resolved.catalog_model_info with M.supports_search_tool = true };
    }
  else resolved

(* collaboration_mode_presets.rs: Plan (medium reasoning) then
   Default (no reasoning override), developer instructions
   from the bundled model messages. *)
type collaboration_mode_mask = {
  mask_name : string;
  mask_mode : string option;
  mask_model : string option;
  mask_reasoning_effort : M.reasoning_effort option option;
  mask_developer_instructions : string option option;
}

let builtin_collaboration_mode_presets ~plan_instructions
    ~default_instructions =
  [
    {
      mask_name = "Plan";
      mask_mode = Some "plan";
      mask_model = None;
      mask_reasoning_effort = Some (Some M.Medium);
      mask_developer_instructions = Some (Some plan_instructions);
    };
    {
      mask_name = "Default";
      mask_mode = Some "default";
      mask_model = None;
      mask_reasoning_effort = None;
      mask_developer_instructions = Some (Some default_instructions);
    };
  ]

(* Bundled supply: ResolvedModelMessages::bundled()
   collaboration_modes() texts (collaboration-mode-templates
   PLAN / DEFAULT), not the catalog collaboration_modes rows
   (shorter default, null plan). *)
let bundled_collaboration_mode_presets () =
  builtin_collaboration_mode_presets
    ~plan_instructions:Codex_collaboration_mode_templates.plan_template
    ~default_instructions:
      Codex_collaboration_mode_templates.default_template

(* needs_initialization (OpenAiModelsManager): auth resolution
   first, discovery-disabled never, else not initialized
   under the current identity (lock contention counts as
   needing initialization upstream). *)
let needs_initialization ~auth_requires_resolution ~discovery_disabled
    ~initialized =
  if auth_requires_resolution then true
  else if discovery_disabled then false
  else not initialized

(* refresh_after_auth_change decision: resolve lazy
   credentials first; no refresh support or an unchanged
   identity is a no-op; otherwise OnlineIfUncached under a 5s
   best-effort deadline including auth resolution and cache
   access. *)
type auth_change_decision =
  | Auth_change_noop
  | Auth_change_refresh_online_if_uncached

let refresh_after_auth_change_decision ~should_refresh ~current_identity
    ~catalog_identity =
  if not should_refresh then Auth_change_noop
  else if current_identity <> None && catalog_identity = current_identity then
    Auth_change_noop
  else Auth_change_refresh_online_if_uncached

let refresh_after_auth_change_timeout_seconds = 5
let refresh_after_auth_change_warning =
  "model catalog refresh after auth change failed or timed out"

let ensure_initialized_error_log err =
  Printf.sprintf "failed to initialize model catalog: %s" err

let refresh_available_error_log err =
  Printf.sprintf "failed to refresh available models: %s" err

(* catalog_factory.rs: settings clone with the live discovery
   default replaced per build; publishing the live setting
   reaches existing and future catalogs through the shared
   settings cell. *)
type catalog_settings = {
  settings_cache_enabled : bool;
  settings_api_key_discovery_default : bool;
  settings_live_discovery : bool option ref;
}

let catalog_settings_disk () =
  {
    settings_cache_enabled = true;
    settings_api_key_discovery_default = false;
    settings_live_discovery = ref None;
  }

let catalog_settings_without_cache settings =
  { settings with settings_cache_enabled = false }

let set_live_api_key_discovery settings enabled =
  settings.settings_live_discovery := Some enabled

let api_key_discovery_enabled settings =
  Option.value !(settings.settings_live_discovery)
    ~default:settings.settings_api_key_discovery_default

let catalog_factory_build_settings settings ~api_key_model_discovery_default =
  { settings with settings_api_key_discovery_default = api_key_model_discovery_default }
