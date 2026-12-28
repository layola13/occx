(* Cloud-delivered config: bundle model, fragments, config server,
   cache/service constants (OCCX-023 requirements/cloud layer).

   Upstream correspondence (baseline 52baeae):
   - CloudConfigBundle / CloudConfigTomlBundle /
     CloudRequirementsTomlBundle / CloudRequirementsFragment /
     CloudConfigBundleLayers::from_bundle, rbac-fast-mode fragment
     rewrite, CloudConfigBundleLoadError(+Code), loader/snapshot/policy
     shapes: config/src/cloud_config_bundle.rs
   - CloudConfigFragment / CloudConfigFragmentSource /
     CloudConfigLayerError / cloud_config_layers_from_fragments
     (highest-priority-first in, stack order out):
     config/src/cloud_config_layers.rs
   - ConfigServer / ConfigServerOAuth / OAuthDiscoveryOverrides /
     ConfigServerResolution / validated_base_url:
     config/src/config_server.rs (wording verbatim)
   - cloud-config crate: backend.rs (configured_discovery_url,
     account_check_base_url, fedramp base), bundle_loader.rs (sign-in
     messages, login failure wording), cache.rs (filename/version/TTL),
     chatgpt.rs (plan eligibility, auth recovery wording),
     config_source.rs (BundleSource trait shape), discovery.rs
     (timeout), metrics.rs (metric names), service.rs
     (timeout/attempts/refresh constants, load-failed wording),
     validation.rs (validate_bundle error wording).

   Depth pass: the whole cloud-config crate is transcribed as
   decision logic over injected transport/auth callbacks --
   HMAC-signed disk cache (cache.rs: sign/verify, load check order,
   staged prepare + publish-if-current), bundle policy revisions
   (cloud_config_bundle.rs), service retry/cache/refresh state
   machine (service.rs), backend response/error mapping
   (backend.rs), ChatGPT eligibility + auth-recovery mapping
   (chatgpt.rs), OAuth discovery resolution (discovery.rs),
   config-server source identity/namespace/recovery and
   loader-after-failure (config_server.rs), bundle-loader choices
   and login sequencing (bundle_loader.rs), metrics tags
   (metrics.rs).  Reuse: HMAC/base64 engines from
   Codex_config_layer_stack_state (ococ provider_bedrock shape), JSON value
   shape from ococ lib/json.ml; the HTTP socket, OAuth session
   manager and keyring stay with provider/auth tracks behind the
   callbacks, as upstream separates them into other crates. *)

module T = Codex_toml
module R = Codex_config_requirements

(* ---------- fragments & bundle ---------- *)

type cloud_config_fragment = { id : string; name : string; contents : string }

type cloud_requirements_fragment = {
  id : string;
  name : string;
  contents : string;
}

type cloud_config_bundle = {
  config_enterprise_managed : cloud_config_fragment list;
  requirements_enterprise_managed : cloud_requirements_fragment list;
}

let empty_bundle =
  { config_enterprise_managed = []; requirements_enterprise_managed = [] }

let bundle_is_empty b =
  b.config_enterprise_managed = [] && b.requirements_enterprise_managed = []

(* config/src/test_support.rs CloudConfigBundleFixture: test-only
   builder; fragment ids/names are index-derived (req_1/Base
   requirements, then req_N/Requirements N; cfg likewise). *)
type cloud_config_bundle_fixture = { fixture_bundle : cloud_config_bundle }

let bundle_fixture_default = { fixture_bundle = empty_bundle }

let fixture_add_enterprise_requirement fixture contents =
  let index =
    List.length fixture.fixture_bundle.requirements_enterprise_managed + 1
  in
  {
    fixture_bundle =
      {
        fixture.fixture_bundle with
        requirements_enterprise_managed =
          fixture.fixture_bundle.requirements_enterprise_managed
          @ [
              {
                id = Printf.sprintf "req_%d" index;
                name =
                  (if index = 1 then "Base requirements"
                   else Printf.sprintf "Requirements %d" index);
                contents;
              };
            ];
      };
  }

let fixture_add_enterprise_config fixture contents =
  let index =
    List.length fixture.fixture_bundle.config_enterprise_managed + 1
  in
  {
    fixture_bundle =
      {
        fixture.fixture_bundle with
        config_enterprise_managed =
          fixture.fixture_bundle.config_enterprise_managed
          @ [
              {
                id = Printf.sprintf "cfg_%d" index;
                name =
                  (if index = 1 then "Base config"
                   else Printf.sprintf "Config %d" index);
                contents;
              };
            ];
      };
  }

let fixture_enterprise_requirement contents =
  fixture_add_enterprise_requirement bundle_fixture_default contents

let fixture_enterprise_config contents =
  fixture_add_enterprise_config bundle_fixture_default contents

let fixture_into_bundle fixture = fixture.fixture_bundle

let fragment_source_to_string (f : cloud_config_fragment) =
  Printf.sprintf "%s (%s)" f.name f.id

type cloud_config_layer_error =
  | Fragment_parse of { fragment : string; message : string }
  | Fragment_invalid of { fragment : string; message : string }

let cloud_config_layer_error_to_string = function
  | Fragment_parse { fragment; message } ->
      Printf.sprintf "failed to parse cloud config fragment %s: %s" fragment
        message
  | Fragment_invalid { fragment; message } ->
      Printf.sprintf "invalid cloud config fragment %s: %s" fragment message

(* Fragments arrive highest-priority first; layers fold lowest first. *)
let cloud_config_layers_from_fragments fragments =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (fragment : cloud_config_fragment) :: rest -> (
        match T.parse fragment.contents with
        | Error e ->
            Error
              (Fragment_parse
                 {
                   fragment = fragment_source_to_string fragment;
                   message = e.message;
                 })
        | Ok value ->
            go
              ( ( Codex_config_layer_source.Enterprise_managed
                    { id = fragment.id; name = fragment.name },
                  value )
              :: acc )
              rest)
  in
  match go [] fragments with
  | Ok layers -> Ok (List.rev layers)
  | Error e -> Error e

(* requirements fragments -> requirements layer entries, merge order;
   rbac-fast-mode legacy rewrite preserved verbatim. *)
let requirements_fragments_to_layers fragments =
  List.rev fragments
  |> List.map (fun (fragment : cloud_requirements_fragment) ->
         let contents =
           if fragment.id = "rbac-fast-mode" then
             match T.parse fragment.contents with
             | Ok (T.Table entries as doc) -> (
                 match T.get "features" doc with
                 | Some (T.Table features)
                   when List.assoc_opt "fast_mode" features
                        = Some (T.Boolean false) ->
                     let features =
                       ("ultrafast_mode", T.Boolean false)
                       :: List.filter
                            (fun (k, _) -> k <> "ultrafast_mode")
                            features
                     in
                     T.to_string
                       (T.Table
                          (("features", T.Table features)
                          :: List.filter (fun (k, _) -> k <> "features")
                               entries))
                 | _ -> fragment.contents)
             | _ -> fragment.contents
           else fragment.contents
         in
         {
           R.source =
             R.Enterprise_managed { id = fragment.id; name = fragment.name };
           contents;
           base_dir = None;
         })

type cloud_config_bundle_layers = {
  enterprise_managed_config :
    (Codex_config_layer_source.config_layer_source * T.value) list;
  enterprise_managed_requirements : R.requirements_layer_entry list;
}

let bundle_layers_from_bundle bundle =
  match cloud_config_layers_from_fragments bundle.config_enterprise_managed with
  | Error e -> Error e
  | Ok config ->
      Ok
        {
          enterprise_managed_config = config;
          enterprise_managed_requirements =
            requirements_fragments_to_layers
              bundle.requirements_enterprise_managed;
        }

(* cloud_config_layers_from_fragments_with_options: parse each
   fragment, optionally strict-check unknown fields (message is
   the bare unknown-field wording, fragment identity carried
   separately), resolve AbsolutePathBuf fields against the cloud
   base directory (~/ against the supplied home), retain the raw
   TOML for diagnostics, and return stack order (lowest first)
   from highest-priority-first input. *)
let resolve_cloud_layer_paths ~base_dir ~home value =
  let normalize path =
    let absolute = String.length path > 0 && path.[0] = '/' in
    let rec go acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with _ :: acc' -> go acc' rest | [] -> go acc rest)
      | part :: rest -> go (part :: acc) rest
    in
    (if absolute then "/" else "")
    ^ String.concat "/" (go [] (String.split_on_char '/' path))
  in
  let resolve path =
    if String.length path > 0 && path.[0] = '/' then normalize path
    else if String.length path >= 2 && String.sub path 0 2 = "~/" then
      normalize
        (home ^ "/" ^ String.sub path 2 (String.length path - 2))
    else normalize (base_dir ^ "/" ^ path)
  in
  let path_fields =
    [
      "model_instructions_file";
      "model_catalog_json";
      "js_repl_node_path";
      "experimental_compact_prompt_file";
      "sqlite_home";
      "log_dir";
    ]
  in
  match value with
  | T.Table entries ->
      T.Table
        (List.map
           (fun (k, v) ->
             if List.mem k path_fields then
               match v with
               | T.String path -> (k, T.String (resolve path))
               | _ -> (k, v)
             else if k = "js_repl_node_module_dirs" then
               match v with
               | T.Array xs ->
                   ( k,
                     T.Array
                       (List.map
                          (function
                            | T.String path -> T.String (resolve path)
                            | other -> other)
                          xs) )
               | _ -> (k, v)
             else (k, v))
           entries)
  | _ -> value

let cloud_config_layers_from_fragments_with_base ?(strict = false) ~base_dir
    ~home fragments =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (fragment : cloud_config_fragment) :: rest -> (
        match T.parse fragment.contents with
        | Error e ->
            Error
              (Fragment_parse
                 {
                   fragment = fragment_source_to_string fragment;
                   message = e.message;
                 })
        | Ok value ->
            let unknown =
              if strict then
                Codex_config_diagnostics.unknown_field_paths value
              else []
            in
            (match unknown with
            | first :: _ ->
                Error
                  (Fragment_invalid
                     {
                       fragment = fragment_source_to_string fragment;
                       message =
                         Printf.sprintf "unknown configuration field `%s`"
                           (String.concat "." first);
                     })
            | [] ->
                go
                  ( ( Codex_config_layer_source.Enterprise_managed
                        { id = fragment.id; name = fragment.name },
                      resolve_cloud_layer_paths ~base_dir ~home value,
                      fragment.contents )
                  :: acc )
                  rest))
  in
  match go [] fragments with
  | Ok layers -> Ok (List.rev layers)
  | Error e -> Error e

let bundle_layers_from_bundle_strict ~base_dir ~home bundle =
  match
    cloud_config_layers_from_fragments_with_base ~strict:true ~base_dir ~home
      bundle.config_enterprise_managed
  with
  | Error e -> Error e
  | Ok layers ->
      Ok
        ( List.map (fun (source, value, _raw) -> (source, value)) layers,
          requirements_fragments_to_layers
            bundle.requirements_enterprise_managed )

(* ---------- load error ---------- *)

type cloud_config_bundle_load_error_code =
  | Auth
  | Timeout
  | Request_failed
  | Invalid_bundle
  | Internal

type cloud_config_bundle_load_error = {
  code : cloud_config_bundle_load_error_code;
  message : string;
  status_code : int option;
  login_required : bool;
}

let load_error code status_code message =
  { code; message; status_code; login_required = false }

let login_required_error message =
  { code = Auth; message; status_code = None; login_required = true }

let requires_login e =
  e.login_required || (e.code = Auth && e.status_code = Some 401)

(* validation.rs *)
let validate_bundle ?base_dir bundle =
  match bundle_layers_from_bundle bundle with
  | Error _ ->
      Error
        (load_error Invalid_bundle None
           "invalid cloud config bundle: invalid TOML")
  | Ok layers -> (
      match
        R.compose_requirements ~hostname:None
          (List.map
             (fun layer ->
               {
                 layer with
                 R.base_dir =
                   (match base_dir with
                   | Some _ as dir -> dir
                   | None -> Some (Sys.getcwd ()));
               })
             layers.enterprise_managed_requirements)
      with
      | Error e ->
          (* composition errors surface as InvalidBundle upstream *)
          Error
            (load_error Invalid_bundle None
               (Printf.sprintf "invalid cloud config bundle: %s"
                  (match e with
                  | R.Parse_error { layer_source; _ } ->
                      Printf.sprintf "invalid requirements in %s"
                        (R.requirement_source_to_string layer_source)
                  | R.Conflict_error
                      { existing_source; incoming_source; _ } ->
                      Printf.sprintf
                        "conflicting requirements from %s and %s"
                        (R.requirement_source_to_string existing_source)
                        (R.requirement_source_to_string incoming_source)
                  | R.Composed_parse_error _ -> "invalid requirements")))
      | Ok None -> Ok ()
      | Ok (Some req) -> (
          match T.get "model_providers" req.raw with
          | Some (T.Table providers) -> (
              match
                Codex_config_model_provider.validate_model_providers providers
              with
              | Ok () -> Ok ()
              | Error _ ->
                  Error
                    (load_error Invalid_bundle None
                       "invalid cloud config bundle: invalid model \
                        provider configuration"))
          | _ -> Ok ()))

(* ---------- config server (config_server.rs) ---------- *)

type oauth_discovery_overrides = {
  client_id : string option;
  scopes : string list option; (* None discover, Some [] opt out *)
  resource : string option;
  redirect_port : int option;
  device_authorization_url : string option;
}

type config_server_oauth =
  | Explicit of Codex_config_model_provider.oauth_session_config
  | Discover of oauth_discovery_overrides

let config_server_oauth_expecting =
  "OAuth settings with both authorization_url and token_url (and \
   client_id), or neither endpoint for discovery"

type config_server = {
  base_url : string;
  oauth : config_server_oauth option;
}

type config_server_resolution = {
  configured : config_server;
  resolved : config_server;
  outbound_proxy_policy : string;
  system_proxy_fallback : bool;
}

let explicit_oauth server =
  match server.oauth with Some (Explicit oauth) -> Some oauth | _ -> None

(* BundleConfigServer (cloud_config_bundle.rs): runtime discovery
   kept with the policy it authenticated, even in frozen
   snapshots.  [Configured] has not run discovery; [Resolved]
   carries the completed resolution. *)
type bundle_config_server =
  | Bundle_configured of config_server
  | Bundle_resolved of config_server_resolution

let bundle_config_server_configured = function
  | Bundle_configured server -> server
  | Bundle_resolved resolution -> resolution.configured

let bundle_config_server_resolution = function
  | Bundle_configured _ -> None
  | Bundle_resolved resolution -> Some resolution

(* Conversion into the requirements-side shapes gateway
   expansion consumes (requirements_layers/gateway.rs takes the
   resolution; stack.rs compose_requirements_with_config_server
   derives bootstrap from the applied bundle server). *)
let gateway_configured_server_of server : R.gateway_configured_server =
  {
    R.base_url = server.base_url;
    oauth =
      (match server.oauth with
      | None -> None
      | Some (Explicit oauth) -> Some (R.Gateway_explicit_oauth oauth)
      | Some (Discover overrides) ->
          Some
            (R.Gateway_discover_oauth
               {
                 R.client_id = overrides.client_id;
                 scopes = overrides.scopes;
                 resource = overrides.resource;
                 redirect_port = overrides.redirect_port;
                 device_authorization_url =
                   overrides.device_authorization_url;
               }));
  }

let gateway_discovery_resolution_of resolution :
    R.gateway_discovery_resolution =
  {
    R.configured = gateway_configured_server_of resolution.configured;
    resolved_oauth = explicit_oauth resolution.resolved;
  }

let bundle_config_server_to_requirements = function
  | Bundle_configured server ->
      R.Bundle_configured (gateway_configured_server_of server)
  | Bundle_resolved resolution ->
      R.Bundle_resolved (gateway_discovery_resolution_of resolution)

let compose_requirements_with_config_server ~hostname ~applied layers =
  R.compose_requirements_with_config_server ~hostname
    ~applied:(Option.map bundle_config_server_to_requirements applied)
    layers

(* validated_base_url (config/src/config_server.rs): base_url goes
   through validate_endpoint_url (loopback HTTP allowed there, query
   rejected, normalized URL returned); OAuth endpoints must be HTTPS. *)
let validated_base_url server =
  let module P = Codex_config_model_provider in
  let validate_https_url value =
    match P.validate_endpoint_url value "config_server" with
    | Ok url when url.P.scheme = "https" -> Ok url
    | _ ->
        Error "config_server URLs must use HTTPS without userinfo or fragments"
  in
  match P.validate_endpoint_url server.base_url "config_server" with
  | Error e -> Error e
  | Ok endpoint ->
      if endpoint.P.query <> None then
        Error "config_server.base_url must not contain a query"
      else
        let oauth_check =
          match server.oauth with
          | None -> Ok ()
          | Some (Explicit oauth) -> (
              match
                ( validate_https_url oauth.authorization_url,
                  validate_https_url oauth.token_url )
              with
              | Error e, _ | _, Error e -> Error e
              | Ok _, Ok _ ->
                  let device_check =
                    match oauth.device_authorization_url with
                    | None -> Ok ()
                    | Some url ->
                        Result.map ignore (validate_https_url url)
                  in
                  (match device_check with
                  | Error e -> Error e
                  | Ok () ->
                      if
                        String.trim oauth.client_id = ""
                        || oauth.redirect_port = Some 0
                      then
                        Error
                          "config_server OAuth requires a client ID and \
                           a nonzero redirect port when specified"
                      else Ok ()))
          | Some (Discover overrides) -> (
              let device_check =
                match overrides.device_authorization_url with
                | None -> Ok ()
                | Some url -> Result.map ignore (validate_https_url url)
              in
              match device_check with
              | Error e -> Error e
              | Ok () ->
                  if
                    (match overrides.client_id with
                    | Some id -> String.trim id = ""
                    | None -> false)
                    || overrides.redirect_port = Some 0
                  then
                    Error
                      "config_server OAuth requires a client ID and a \
                       nonzero redirect port when specified"
                  else Ok ())
        in
        (match oauth_check with
        | Ok () -> Ok (P.endpoint_url_to_string endpoint)
        | Error e -> Error e)

(* ---------- cloud-config crate constants & wording ---------- *)

let cloud_config_bundle_cache_version = 1
let cloud_config_bundle_cache_filename = "cloud-config-bundle-cache.json"
let cloud_config_bundle_cache_ttl_secs = 60 * 60
let cloud_config_bundle_timeout_secs = 20
let cloud_config_bundle_max_attempts = 5
let cloud_config_bundle_cache_refresh_interval_secs = 15 * 60
let cloud_config_bundle_timeout_retry_interval_secs = 5
let discovery_timeout_secs = 5

let cloud_config_bundle_load_failed_message =
  "Failed to load cloud config bundle (workspace-managed policies)."

let cloud_config_bundle_auth_recovery_failed_message =
  "Your authentication session could not be refreshed automatically. \
   Please log out and sign in again."

let config_server_login_failure =
  "Config server sign-in failed. Check config_server.oauth and the \
   credential store."

let config_server_sign_in_message url =
  Printf.sprintf "To sign in to the config server, open %s" url

let config_server_device_code_message ~verification_uri ~user_code =
  Printf.sprintf "%s and enter code %s."
    (config_server_sign_in_message verification_uri)
    user_code

let metric_fetch_attempt = "codex.cloud_config_bundle.fetch_attempt"
let metric_fetch_final = "codex.cloud_config_bundle.fetch_final"
let metric_load = "codex.cloud_config_bundle.load"

(* backend.rs *)
let policy_base_url configured ~fedramp =
  match configured with
  | Some url -> url
  | None ->
      if fedramp then "https://gov.chatgpt.com/backend-api/"
      else "https://chatgpt.com/backend-api/"

(* chatgpt.rs plan eligibility (PlanType classes) *)
let plan_requires_managed_config plan =
  List.mem plan
    [
      (* is_business_like *) "business"; "ent26"; "hc_consumption"; "law";
      "finserv"; "enterprise_cbp_automation"; "enterprise_cbp_usage_based";
      (* is_education_like, incl. serde aliases education/hc *)
      "edu"; "education"; "edu_plus"; "edu_pro";
      "enterprise"; "hc"; "sci"; "sci_plus";
    ]

type config_server_login_method = Browser | Device_code

(* ---------- JSON codec for cache/bundle payloads ----------
   Value shape follows ococ lib/json.ml (numbers keep source text);
   Bun/JSONC wording and trailing-comma acceptance are opencode
   semantics and are dropped -- serde_json is strict. *)

type json_value =
  | Json_null
  | Json_bool of bool
  | Json_number of string
  | Json_string of string
  | Json_array of json_value list
  | Json_object of (string * json_value) list

(* serde::de::Unexpected Display as serde_json reports it in
   "invalid type: <unexpected>, expected ...": null is the unit
   value, a float is spelled by its f64 value (not the raw token),
   a string is Rust-Debug quoted, arrays/objects are sequence/map.
   Round 35: the JSON-side config decoders share this spelling,
   mirroring Codex_toml.unexpected on the TOML side. *)
let json_unexpected = function
  | Json_null -> "unit value"
  | Json_bool b -> Printf.sprintf "boolean `%b`" b
  | Json_number raw ->
      if
        String.contains raw '.' || String.contains raw 'e'
        || String.contains raw 'E'
      then
        Printf.sprintf "floating point `%s`"
          (match float_of_string_opt raw with
           | Some f -> T.rust_float_display f
           | None -> raw)
      else Printf.sprintf "integer `%s`" raw
  | Json_string s -> "string " ^ T.rust_debug_string s
  | Json_array _ -> "sequence"
  | Json_object _ -> "map"

let json_escape buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\x0c' -> Buffer.add_string buf "\\f"
      | c when c < '\x20' ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"'

let json_to_string value =
  let buf = Buffer.create 1024 in
  let rec emit = function
    | Json_null -> Buffer.add_string buf "null"
    | Json_bool b -> Buffer.add_string buf (if b then "true" else "false")
    | Json_number n -> Buffer.add_string buf n
    | Json_string s -> json_escape buf s
    | Json_array items ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i item ->
            if i > 0 then Buffer.add_char buf ',';
            emit item)
          items;
        Buffer.add_char buf ']'
    | Json_object entries ->
        Buffer.add_char buf '{';
        List.iteri
          (fun i (key, item) ->
            if i > 0 then Buffer.add_char buf ',';
            json_escape buf key;
            Buffer.add_char buf ':';
            emit item)
          entries;
        Buffer.add_char buf '}'
  in
  emit value;
  Buffer.contents buf

(* serde_json::to_vec_pretty: 2-space indent *)
let json_to_string_pretty value =
  let buf = Buffer.create 1024 in
  let rec emit indent = function
    | Json_array [] -> Buffer.add_string buf "[]"
    | Json_object [] -> Buffer.add_string buf "{}"
    | Json_array items ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i item ->
            if i > 0 then Buffer.add_string buf ",\n";
            Buffer.add_string buf (String.make (indent + 2) ' ');
            emit (indent + 2) item)
          items;
        Buffer.add_char buf '\n';
        Buffer.add_string buf (String.make indent ' ');
        Buffer.add_char buf ']'
    | Json_object entries ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (key, item) ->
            if i > 0 then Buffer.add_string buf ",\n";
            Buffer.add_string buf (String.make (indent + 2) ' ');
            json_escape buf key;
            Buffer.add_string buf ": ";
            emit (indent + 2) item)
          entries;
        Buffer.add_char buf '\n';
        Buffer.add_string buf (String.make indent ' ');
        Buffer.add_char buf '}'
    | scalar -> Buffer.add_string buf (json_to_string scalar)
  in
  emit 0 value;
  Buffer.contents buf

let json_parse text =
  let n = String.length text in
  let pos = ref 0 in
  let fail message = raise (Failure message) in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t' || text.[!pos] = '\n'
         || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect literal =
    let m = String.length literal in
    if !pos + m > n || String.sub text !pos m <> literal then
      fail (Printf.sprintf "expected %s at line 1 column %d" literal !pos)
    else pos := !pos + m
  in
  let parse_string () =
    (* pos at opening quote *)
    incr pos;
    let buf = Buffer.create 32 in
    let rec go () =
      if !pos >= n then fail "EOF while parsing a string"
      else
        match text.[!pos] with
        | '"' -> incr pos
        | '\\' -> (
            incr pos;
            if !pos >= n then fail "EOF while parsing a string";
            let escaped = text.[!pos] in
            incr pos;
            (match escaped with
            | '"' -> Buffer.add_char buf '"'
            | '\\' -> Buffer.add_char buf '\\'
            | '/' -> Buffer.add_char buf '/'
            | 'b' -> Buffer.add_char buf '\b'
            | 'f' -> Buffer.add_char buf '\x0c'
            | 'n' -> Buffer.add_char buf '\n'
            | 'r' -> Buffer.add_char buf '\r'
            | 't' -> Buffer.add_char buf '\t'
            | 'u' ->
                if !pos + 4 > n then fail "EOF while parsing a string";
                let hex = String.sub text !pos 4 in
                pos := !pos + 4;
                let code =
                  try int_of_string ("0x" ^ hex)
                  with _ -> fail "invalid unicode escape"
                in
                let code =
                  if code >= 0xD800 && code <= 0xDBFF then
                    (* surrogate pair *)
                    if
                      !pos + 6 <= n
                      && String.sub text !pos 2 = "\\u"
                    then begin
                      let low_hex = String.sub text (!pos + 2) 4 in
                      pos := !pos + 6;
                      let low =
                        try int_of_string ("0x" ^ low_hex)
                        with _ -> fail "invalid unicode escape"
                      in
                      0x10000 + ((code - 0xD800) lsl 10) + (low - 0xDC00)
                    end
                    else fail "lone leading surrogate in hex escape"
                  else code
                in
                if code < 0x80 then Buffer.add_char buf (Char.chr code)
                else if code < 0x800 then begin
                  Buffer.add_char buf (Char.chr (0xC0 lor (code lsr 6)));
                  Buffer.add_char buf
                    (Char.chr (0x80 lor (code land 0x3F)))
                end
                else if code < 0x10000 then begin
                  Buffer.add_char buf (Char.chr (0xE0 lor (code lsr 12)));
                  Buffer.add_char buf
                    (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
                  Buffer.add_char buf
                    (Char.chr (0x80 lor (code land 0x3F)))
                end
                else begin
                  Buffer.add_char buf (Char.chr (0xF0 lor (code lsr 18)));
                  Buffer.add_char buf
                    (Char.chr (0x80 lor ((code lsr 12) land 0x3F)));
                  Buffer.add_char buf
                    (Char.chr (0x80 lor ((code lsr 6) land 0x3F)));
                  Buffer.add_char buf
                    (Char.chr (0x80 lor (code land 0x3F)))
                end
            | _ -> fail "invalid escape");
            go ())
        | c ->
            Buffer.add_char buf c;
            incr pos;
            go ()
    in
    go ();
    Buffer.contents buf
  in
  let rec parse_value () =
    skip_ws ();
    if !pos >= n then fail "EOF while parsing a value";
    match text.[!pos] with
    | '{' ->
        incr pos;
        skip_ws ();
        if !pos < n && text.[!pos] = '}' then begin
          incr pos;
          Json_object []
        end
        else
          let rec entries acc =
            skip_ws ();
            if !pos >= n || text.[!pos] <> '"' then
              fail "key must be a string";
            let key = parse_string () in
            skip_ws ();
            if !pos >= n || text.[!pos] <> ':' then fail "expected `:`";
            incr pos;
            let value = parse_value () in
            skip_ws ();
            match if !pos < n then Some text.[!pos] else None with
            | Some ',' ->
                incr pos;
                entries ((key, value) :: acc)
            | Some '}' ->
                incr pos;
                Json_object (List.rev ((key, value) :: acc))
            | _ -> fail "expected `,` or `}`"
          in
          entries []
    | '[' ->
        incr pos;
        skip_ws ();
        if !pos < n && text.[!pos] = ']' then begin
          incr pos;
          Json_array []
        end
        else
          let rec items acc =
            let value = parse_value () in
            skip_ws ();
            match if !pos < n then Some text.[!pos] else None with
            | Some ',' ->
                incr pos;
                items (value :: acc)
            | Some ']' ->
                incr pos;
                Json_array (List.rev (value :: acc))
            | _ -> fail "expected `,` or `]`"
          in
          items []
    | '"' -> Json_string (parse_string ())
    | 't' ->
        expect "true";
        Json_bool true
    | 'f' ->
        expect "false";
        Json_bool false
    | 'n' ->
        expect "null";
        Json_null
    | c when c = '-' || (c >= '0' && c <= '9') ->
        let start = !pos in
        while
          !pos < n
          && (let c = text.[!pos] in
              (c >= '0' && c <= '9')
              || c = '-' || c = '+' || c = '.' || c = 'e' || c = 'E')
        do
          incr pos
        done;
        Json_number (String.sub text start (!pos - start))
    | _ -> fail "expected value"
  in
  try
    let value = parse_value () in
    skip_ws ();
    if !pos <> n then fail "trailing characters";
    Ok value
  with Failure message -> Error message

let json_get key = function
  | Json_object entries -> List.assoc_opt key entries
  | _ -> None

let json_as_string = function Json_string s -> Some s | _ -> None

(* ---------- bundle serde shape (cloud_config_bundle.rs) ---------- *)

let fragment_to_json id name contents =
  Json_object
    [
      ("id", Json_string id);
      ("name", Json_string name);
      ("contents", Json_string contents);
    ]

let bundle_to_json bundle =
  Json_object
    [
      ( "config_toml",
        Json_object
          [
            ( "enterprise_managed",
              Json_array
                (List.map
                   (fun (f : cloud_config_fragment) ->
                     fragment_to_json f.id f.name f.contents)
                   bundle.config_enterprise_managed) );
          ] );
      ( "requirements_toml",
        Json_object
          [
            ( "enterprise_managed",
              Json_array
                (List.map
                   (fun (f : cloud_requirements_fragment) ->
                     fragment_to_json f.id f.name f.contents)
                   bundle.requirements_enterprise_managed) );
          ] );
    ]

let fragments_of_json value =
  match value with
  | Some (Json_array items) ->
      List.filter_map
        (fun item ->
          match
            ( Option.bind (json_get "id" item) json_as_string,
              Option.bind (json_get "name" item) json_as_string,
              Option.bind (json_get "contents" item) json_as_string )
          with
          | Some id, Some name, Some contents -> Some (id, name, contents)
          | _ -> None)
        items
  | _ -> []

let bundle_of_json value =
  let config =
    fragments_of_json
      (Option.bind (json_get "config_toml" value) (json_get "enterprise_managed"))
  in
  let requirements =
    fragments_of_json
      (Option.bind (json_get "requirements_toml" value)
         (json_get "enterprise_managed"))
  in
  {
    config_enterprise_managed =
      List.map
        (fun (id, name, contents) -> ({ id; name; contents } : cloud_config_fragment))
        config;
    requirements_enterprise_managed =
      List.map
        (fun (id, name, contents) -> ({ id; name; contents } : cloud_requirements_fragment))
        requirements;
  }

(* backend.rs bundle_from_response: nested Option flattening *)
type delivered_toml_fragment = {
  delivered_id : string;
  delivered_name : string;
  delivered_contents : string;
}

type config_bundle_response = {
  response_config_toml : delivered_toml_fragment list option option;
  response_requirements_toml : delivered_toml_fragment list option option;
}

let bundle_from_response response =
  let flatten = function Some (Some fragments) -> fragments | _ -> [] in
  {
    config_enterprise_managed =
      List.map
        (fun f ->
          ({
             id = f.delivered_id;
             name = f.delivered_name;
             contents = f.delivered_contents;
           }
            : cloud_config_fragment))
        (flatten response.response_config_toml);
    requirements_enterprise_managed =
      List.map
        (fun f ->
          ({
             id = f.delivered_id;
             name = f.delivered_name;
             contents = f.delivered_contents;
           }
            : cloud_requirements_fragment))
        (flatten response.response_requirements_toml);
  }

(* config bundle endpoint (backend-client client.rs config_bundle_url) *)
let config_server_bundle_url base_url =
  let base =
    if
      String.length base_url > 0
      && base_url.[String.length base_url - 1] = '/'
    then String.sub base_url 0 (String.length base_url - 1)
    else base_url
  in
  base ^ "/codex/config/bundle"

let chatgpt_bundle_url ~base_url ~codex_api_style =
  if codex_api_style then base_url ^ "/api/codex/config/bundle"
  else base_url ^ "/wham/config/bundle"


(* ---------- signed disk cache (cloud-config/src/cache.rs) ---------- *)

let cloud_config_bundle_cache_write_hmac_key =
  "codex-cloud-config-bundle-cache-v1-6160ae70-bcfd-4ca8-a99b-40f73b3b072e"

let cloud_config_bundle_cache_read_hmac_keys =
  [ cloud_config_bundle_cache_write_hmac_key ]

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

let cache_load_status_to_string = function
  | Cache_auth_identity_incomplete ->
      "Skipping cloud config bundle cache read because auth identity \
       is incomplete."
  | Cache_file_not_found -> "Cloud config bundle cache file not found."
  | Cache_read_failed message ->
      Printf.sprintf "Failed to read cloud config bundle cache: %s."
        message
  | Cache_parse_failed message ->
      Printf.sprintf "Failed to parse cloud config bundle cache: %s."
        message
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
      "Ignoring cloud config bundle cache because the cached bundle \
       is invalid."

(* log_load_status severity: warn vs info; not-found is silent *)
let cache_load_status_log_level = function
  | Cache_file_not_found -> `Silent
  | Cache_read_failed _ | Cache_parse_failed _ | Cache_signature_invalid ->
      `Warn
  | _ -> `Info

let cloud_config_bundle_cache_error = "failed to write cloud config bundle cache"

type cloud_config_bundle_cache = { cache_path : string }

let cache_new codex_home =
  { cache_path = codex_home ^ "/" ^ cloud_config_bundle_cache_filename }

let cache_for_source codex_home namespace =
  {
    cache_path =
      codex_home ^ "/managed-config-" ^ namespace ^ ".json";
  }

type cache_signed_payload = {
  version : int;
  cached_at : string; (* RFC3339, chrono DateTime<Utc> serde *)
  expires_at : string;
  chatgpt_user_id : string option;
  account_id : string option;
  bundle : cloud_config_bundle;
}

let cache_payload_to_json payload =
  let opt_string = function
    | None -> Json_null
    | Some s -> Json_string s
  in
  Json_object
    [
      ("version", Json_number (string_of_int payload.version));
      ("cached_at", Json_string payload.cached_at);
      ("expires_at", Json_string payload.expires_at);
      ("chatgpt_user_id", opt_string payload.chatgpt_user_id);
      ("account_id", opt_string payload.account_id);
      ("bundle", bundle_to_json payload.bundle);
    ]

(* cache_payload_bytes: compact serde_json of the signed payload *)
let cache_payload_bytes payload =
  json_to_string (cache_payload_to_json payload)

let sign_cache_payload payload_bytes =
  Codex_config_layer_stack_state.base64_encode
    (Codex_config_layer_stack_state.hmac_sha256
       ~key:cloud_config_bundle_cache_write_hmac_key payload_bytes)

let verify_cache_signature payload_bytes signature =
  match Codex_config_layer_stack_state.base64_decode signature with
  | Error _ -> false
  | Ok signature_bytes ->
      List.exists
        (fun key ->
          let expected =
            Codex_config_layer_stack_state.hmac_sha256 ~key payload_bytes
          in
          (* constant-time compare, as Mac::verify_slice *)
          String.length expected = String.length signature_bytes
          &&
          let diff = ref 0 in
          String.iteri
            (fun i c ->
              diff := !diff lor (Char.code c lxor Char.code signature_bytes.[i]))
            expected;
          !diff = 0)
        cloud_config_bundle_cache_read_hmac_keys

(* RFC3339 formatting/parsing for cache timestamps, chrono
   DateTime<Utc> serde semantics: serialization is
   to_rfc3339_opts(SecondsFormat::AutoSi, use_z=true) -- fractional
   seconds emitted in groups of three digits (0/3/6/9) only as far
   as the nanosecond value requires; deserialization accepts any
   RFC3339 offset/fraction and the value reserializes normalized to
   UTC, so cache_payload_bytes (the signed bytes) are computed over
   the normalized text exactly as upstream cache_payload_bytes
   reserializes the parsed struct.  Expiry compares instants, not
   text (lexicographic order breaks on fractional seconds). *)

(* days from civil date (Howard Hinnant's algorithm), proleptic
   Gregorian, as chrono's NaiveDate arithmetic *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = (if y >= 0 then y else y - 399) / 400 in
  let yoe = y - (era * 400) in
  let mp = (m + 9) mod 12 in
  let doy = ((153 * mp) + 2) / 5 + d - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  (era * 146097) + doe - 719468

let civil_from_days z =
  let z = z + 719468 in
  let era = (if z >= 0 then z else z - 146096) / 146097 in
  let doe = z - (era * 146097) in
  let yoe =
    (doe - (doe / 1460) + (doe / 36524) - (doe / 146096)) / 365
  in
  let y = yoe + (era * 400) in
  let doy = doe - ((365 * yoe) + (yoe / 4) - (yoe / 100)) in
  let mp = ((5 * doy) + 2) / 153 in
  let d = doy - (((153 * mp) + 2) / 5) + 1 in
  let m = if mp < 10 then mp + 3 else mp - 9 in
  ((if m <= 2 then y + 1 else y), m, d)

(* instant as (unix seconds, nanoseconds 0..999_999_999) *)
type rfc3339_instant = int64 * int

let rfc3339_format (seconds, nanos) =
  let days = Int64.div seconds 86400L in
  let secs_of_day = Int64.to_int (Int64.rem seconds 86400L) in
  let days, secs_of_day =
    if secs_of_day < 0 then (Int64.pred days, secs_of_day + 86400)
    else (days, secs_of_day)
  in
  let year, month, day = civil_from_days (Int64.to_int days) in
  let fraction =
    if nanos = 0 then ""
    else if nanos mod 1_000_000 = 0 then
      Printf.sprintf ".%03d" (nanos / 1_000_000)
    else if nanos mod 1_000 = 0 then
      Printf.sprintf ".%06d" (nanos / 1_000)
    else Printf.sprintf ".%09d" nanos
  in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d%sZ" year month day
    (secs_of_day / 3600)
    (secs_of_day mod 3600 / 60)
    (secs_of_day mod 60) fraction

let rfc3339_parse text : rfc3339_instant option =
  let n = String.length text in
  let digit i = text.[i] >= '0' && text.[i] <= '9' in
  let num i len =
    if i + len > n then None
    else
      let rec go j acc =
        if j = i + len then Some acc
        else if digit j then
          go (j + 1) ((acc * 10) + Char.code text.[j] - Char.code '0')
        else None
      in
      go i 0
  in
  (* YYYY-MM-DD[Tt ]HH:MM:SS[.frac](Z|z|+HH:MM|-HH:MM|+HHMM|+HH) *)
  if n < 20 then None
  else
    match
      ( num 0 4, num 5 2, num 8 2, num 11 2, num 14 2, num 17 2 )
    with
    | Some year, Some month, Some day, Some hour, Some minute, Some second
      when text.[4] = '-' && text.[7] = '-'
           && (text.[10] = 'T' || text.[10] = 't' || text.[10] = ' ')
           && text.[13] = ':' && text.[16] = ':'
           && month >= 1 && month <= 12 && day >= 1 && day <= 31
           && hour <= 23 && minute <= 59 && second <= 60 ->
        let pos = ref 19 in
        let nanos = ref 0 in
        let fraction_ok =
          if !pos < n && text.[!pos] = '.' then begin
            incr pos;
            let start = !pos in
            while !pos < n && digit !pos do
              incr pos
            done;
            let digits = !pos - start in
            if digits = 0 then false
            else begin
              (* chrono keeps nanosecond precision; extra digits
                 beyond 9 are truncated on parse *)
              let kept = min digits 9 in
              let value =
                int_of_string (String.sub text start kept)
              in
              let scale = ref 1 in
              for _ = kept + 1 to 9 do
                scale := !scale * 10
              done;
              nanos := value * !scale;
              true
            end
          end
          else true
        in
        if not fraction_ok then None
        else
          let offset_seconds =
            if !pos >= n then None
            else
              match text.[!pos] with
              | 'Z' | 'z' ->
                  incr pos;
                  Some 0
              | ('+' | '-') as sign -> (
                  let sign = if sign = '-' then -1 else 1 in
                  incr pos;
                  match num !pos 2 with
                  | None -> None
                  | Some offset_hour ->
                      pos := !pos + 2;
                      let offset_minute =
                        if !pos < n && text.[!pos] = ':' then begin
                          incr pos;
                          match num !pos 2 with
                          | Some m ->
                              pos := !pos + 2;
                              Some m
                          | None -> None
                        end
                        else if !pos + 1 < n && digit !pos then
                          match num !pos 2 with
                          | Some m ->
                              pos := !pos + 2;
                              Some m
                          | None -> None
                        else Some 0
                      in
                      (match offset_minute with
                      | Some m when offset_hour <= 23 && m <= 59 ->
                          Some (sign * ((offset_hour * 3600) + (m * 60)))
                      | _ -> None))
              | _ -> None
          in
          (match offset_seconds with
          | Some offset when !pos = n ->
              let days = days_from_civil year month day in
              (* leap second 60 folds into the following second,
                 as chrono's timestamp arithmetic *)
              let seconds =
                Int64.of_int
                  ((days * 86400) + (hour * 3600) + (minute * 60)
                  + second - offset)
              in
              Some (seconds, !nanos)
          | _ -> None)
    | _ -> None

let rfc3339_normalize text =
  match rfc3339_parse text with
  | Some instant -> rfc3339_format instant
  | None -> text

let rfc3339_compare a b =
  match (rfc3339_parse a, rfc3339_parse b) with
  | Some (sa, na), Some (sb, nb) ->
      let by_seconds = Int64.compare sa sb in
      if by_seconds <> 0 then by_seconds else Int.compare na nb
  | _ -> String.compare a b

let rfc3339_of_unix_time time =
  let seconds = floor time in
  let nanos =
    int_of_float (Float.round ((time -. seconds) *. 1_000_000_000.0))
  in
  let seconds, nanos =
    if nanos >= 1_000_000_000 then
      (seconds +. 1.0, nanos - 1_000_000_000)
    else (seconds, nanos)
  in
  rfc3339_format (Int64.of_float seconds, nanos)

let cache_payload_of_json value =
  let int_field key =
    match json_get key value with
    | Some (Json_number n) -> int_of_string_opt n
    | _ -> None
  in
  let string_field key =
    Option.bind (json_get key value) json_as_string
  in
  let opt_string_field key =
    match json_get key value with
    | Some Json_null | None -> None
    | Some (Json_string s) -> Some s
    | Some _ -> None
  in
  match
    ( int_field "version",
      string_field "cached_at",
      string_field "expires_at",
      json_get "bundle" value )
  with
  | Some version, Some cached_at, Some expires_at, Some bundle ->
      Some
        {
          version;
          (* DateTime<Utc> fields: parsed, then reserialized
             normalized for the signature check *)
          cached_at = rfc3339_normalize cached_at;
          expires_at = rfc3339_normalize expires_at;
          chatgpt_user_id = opt_string_field "chatgpt_user_id";
          account_id = opt_string_field "account_id";
          bundle = bundle_of_json bundle;
        }
  | _ -> None

let read_file_bytes path =
  try
    let ic = open_in_bin path in
    let length = in_channel_length ic in
    let bytes = Bytes.create length in
    really_input ic bytes 0 length;
    close_in ic;
    Ok (Bytes.to_string bytes)
  with
  | Sys_error message -> Error message
  | End_of_file -> Error "unexpected end of file"

(* CloudConfigBundleCache::load, check order verbatim.  [now] is an
   RFC3339 UTC string for the expiry comparison. *)
let cache_load cache ~chatgpt_user_id ~account_id ~now =
  match (chatgpt_user_id, account_id) with
  | None, _ | _, None -> Error Cache_auth_identity_incomplete
  | Some chatgpt_user_id, Some account_id -> (
      if not (Sys.file_exists cache.cache_path) then
        Error Cache_file_not_found
      else
        match read_file_bytes cache.cache_path with
        | Error message -> Error (Cache_read_failed message)
        | Ok bytes -> (
            match json_parse bytes with
            | Error message -> Error (Cache_parse_failed message)
            | Ok file -> (
                let signed_payload = json_get "signed_payload" file in
                let signature =
                  Option.bind (json_get "signature" file) json_as_string
                in
                match
                  ( Option.bind signed_payload cache_payload_of_json,
                    signature )
                with
                | None, _ ->
                    Error
                      (Cache_parse_failed
                         "missing field `signed_payload` or `signature`")
                | Some _, None ->
                    Error (Cache_parse_failed "missing field `signature`")
                | Some payload, Some signature ->
                    let payload_bytes = cache_payload_bytes payload in
                    if not (verify_cache_signature payload_bytes signature)
                    then Error Cache_signature_invalid
                    else if
                      payload.version <> cloud_config_bundle_cache_version
                    then
                      Error (Cache_version_unsupported payload.version)
                    else
                      match
                        (payload.chatgpt_user_id, payload.account_id)
                      with
                      | None, _ | _, None ->
                          Error Cache_identity_incomplete
                      | Some cached_user, Some cached_account ->
                          if
                            cached_user <> chatgpt_user_id
                            || cached_account <> account_id
                          then Error Cache_identity_mismatch
                          else if rfc3339_compare payload.expires_at now <= 0 then
                            Error Cache_expired
                          else Ok payload)))

type staged_cache = { temporary_path : string; destination_path : string }

let rec ensure_parent_dir path =
  match String.rindex_opt path '/' with
  | None | Some 0 -> ()
  | Some i ->
      let parent = String.sub path 0 i in
      ensure_parent_dir parent;
      if not (Sys.file_exists parent) then
        try Unix.mkdir parent 0o755 with _ -> ()

(* CloudConfigBundleCache::prepare: stage the signed file in the
   destination directory; publish is a separate atomic rename. *)
let cache_prepare cache ~chatgpt_user_id ~account_id ~bundle ~now_unix =
  let payload =
    {
      version = cloud_config_bundle_cache_version;
      cached_at = rfc3339_of_unix_time now_unix;
      expires_at =
        rfc3339_of_unix_time
          (now_unix +. float_of_int cloud_config_bundle_cache_ttl_secs);
      chatgpt_user_id;
      account_id;
      bundle;
    }
  in
  let signature = sign_cache_payload (cache_payload_bytes payload) in
  let serialized =
    json_to_string_pretty
      (Json_object
         [
           ("signed_payload", cache_payload_to_json payload);
           ("signature", Json_string signature);
         ])
  in
  try
    ensure_parent_dir cache.cache_path;
    let temporary_path =
      Filename.temp_file
        ~temp_dir:(Filename.dirname cache.cache_path)
        ".cloud-config-bundle-cache" ".tmp"
    in
    let oc = open_out_bin temporary_path in
    output_string oc serialized;
    close_out oc;
    Ok
      {
        temporary_path;
        destination_path = cache.cache_path;
      }
  with _ -> Error cloud_config_bundle_cache_error

(* ---------- bundle policy (cloud_config_bundle.rs) ---------- *)

type bundle_policy_phase =
  | Policy_uninitialized
  | Policy_suspended
  | Policy_active
  | Policy_retired

type cloud_config_bundle_policy = {
  mutable policy_revision : int;
  mutable policy_bundle : cloud_config_bundle option;
  mutable policy_phase : bundle_policy_phase;
}

let bundle_policy_default () =
  {
    policy_revision = 0;
    policy_bundle = None;
    policy_phase = Policy_uninitialized;
  }

type bundle_policy_revision = {
  revision : int;
  policy : cloud_config_bundle_policy;
}

let optional_bundle bundle =
  if bundle_is_empty bundle then None else Some bundle

(* observe_remote_bundle *)
let policy_observe_remote_bundle policy bundle =
  let bundle = optional_bundle bundle in
  if policy.policy_phase = Policy_retired then None
  else if
    policy.policy_phase <> Policy_uninitialized
    && policy.policy_bundle = bundle
  then Some { revision = policy.policy_revision; policy }
  else begin
    if policy.policy_phase <> Policy_uninitialized then
      policy.policy_revision <- policy.policy_revision + 1;
    policy.policy_bundle <- bundle;
    policy.policy_phase <- Policy_suspended;
    Some { revision = policy.policy_revision; policy }
  end

type bundle_binding = {
  binding_revision : int option;
  binding_policy : cloud_config_bundle_policy;
}

type cloud_config_bundle_snapshot = {
  snapshot_bundle :
    (cloud_config_bundle option, cloud_config_bundle_load_error) result;
  mutable snapshot_binding : bundle_binding option;
  snapshot_config_server : config_server option;
}

(* publish_snapshot *)
let policy_publish_snapshot policy snapshot =
  match snapshot.snapshot_bundle with
  | Error _ -> ()
  | Ok bundle ->
      let current =
        policy.policy_phase <> Policy_retired
        && (policy.policy_phase = Policy_uninitialized
           || policy.policy_bundle = bundle)
      in
      snapshot.snapshot_binding <-
        Some
          {
            binding_revision =
              (if current then Some policy.policy_revision else None);
            binding_policy = policy;
          };
      if current && policy.policy_phase <> Policy_active then begin
        policy.policy_bundle <- bundle;
        policy.policy_phase <- Policy_active
      end

let policy_retire policy = policy.policy_phase <- Policy_retired

(* commit_if_current *)
let policy_revision_commit_if_current revision commit =
  let policy = revision.policy in
  if
    policy.policy_revision = revision.revision
    && (policy.policy_phase = Policy_suspended
       || policy.policy_phase = Policy_active)
  then commit ()
  else Ok ()

type bundle_binding_status = Binding_current | Binding_stale | Binding_suspended

let bundle_binding_status binding =
  (* cloud_config_bundle.rs Binding::read verbatim *)
  let policy = binding.binding_policy in
  match (policy.policy_phase, binding.binding_revision) with
  | Policy_active, Some revision when policy.policy_revision = revision ->
      Binding_current
  | Policy_active, Some _ -> Binding_stale
  | _ -> Binding_suspended

(* StagedCloudConfigBundleCache::publish_if_current *)
let staged_cache_publish_if_current staged revision =
  let policy = revision.policy in
  let current =
    policy.policy_revision = revision.revision
    && (policy.policy_phase = Policy_suspended
       || policy.policy_phase = Policy_active)
  in
  if current then
    try
      Unix.rename staged.temporary_path staged.destination_path;
      Ok ()
    with _ -> Error cloud_config_bundle_cache_error
  else begin
    (* superseded/retired staged writes are discarded, temp removed *)
    (try Sys.remove staged.temporary_path with _ -> ());
    Ok ()
  end


(* ---------- backend / chatgpt / metrics ---------- *)

type retryable_failure_kind =
  | Retryable_request of int option
  | Retryable_auth_recovery of int option

let retryable_status_code = function
  | Retryable_request status | Retryable_auth_recovery status -> status

type bundle_request_error =
  | Bundle_policy_denied of string
  | Bundle_fatal of {
      error : cloud_config_bundle_load_error;
      metric_reason : string option;
    }
  | Bundle_retryable of retryable_failure_kind
  | Bundle_unauthorized of { status_code : int option; message : string }

let bundle_auth_failure status_code message metric_reason =
  Bundle_fatal
    { error = load_error Auth status_code message; metric_reason }

(* backend.rs bundle_request_error *)
let bundle_request_error_of_response ~policy_denied ~status_code
    ~unauthorized =
  match policy_denied with
  | Some denied -> Bundle_policy_denied denied
  | None ->
      if unauthorized then
        Bundle_unauthorized
          {
            status_code;
            message = "Managed configuration sign-in is required";
          }
      else Bundle_retryable (Retryable_request status_code)

(* configured_discovery_url: requirements chatgpt_base_url wins; a
   managed ChatGPT route disables device overrides; packaged-defaults
   and enterprise-managed layers are skipped, highest first. *)
let configured_discovery_url ~requirements_chatgpt_base_url
    ~manages_chatgpt_route layers_high_to_low =
  match requirements_chatgpt_base_url with
  | Some url -> Some url
  | None ->
      if manages_chatgpt_route then None
      else
        List.find_map
          (fun (source, config) ->
            match source with
            | Codex_config_layer_source.Packaged_defaults _
            | Codex_config_layer_source.Enterprise_managed _ ->
                None
            | _ -> (
                match T.get "chatgpt_base_url" config with
                | Some (T.String url) -> Some url
                | _ -> None))
          layers_high_to_low

let account_check_base_url ~requirements_chatgpt_base_url
    ~manages_chatgpt_route ~layers_high_to_low ~fedramp =
  policy_base_url
    (configured_discovery_url ~requirements_chatgpt_base_url
       ~manages_chatgpt_route layers_high_to_low)
    ~fedramp

(* chatgpt.rs *)
let managed_config_eligible ~uses_codex_backend ~plan =
  uses_codex_backend
  &&
  match plan with
  | Some plan -> plan_requires_managed_config plan
  | None -> false

type auth_recovery_outcome =
  | Recovery_unavailable
  | Recovery_refreshed of bool (* refreshed auth present *)
  | Recovery_transient
  | Recovery_permanent of string
  | Recovery_policy of string

(* ChatGptSource::recover_auth outcome mapping *)
let chatgpt_recover_auth outcome status_code =
  match outcome with
  | Recovery_unavailable ->
      Error
        (bundle_auth_failure status_code
           cloud_config_bundle_auth_recovery_failed_message
           (Some "auth_recovery_unavailable"))
  | Recovery_refreshed true -> Ok true
  | Recovery_refreshed false ->
      Error
        (bundle_auth_failure status_code
           cloud_config_bundle_auth_recovery_failed_message
           (Some "auth_recovery_missing_auth"))
  | Recovery_transient ->
      Error (Bundle_retryable (Retryable_auth_recovery status_code))
  | Recovery_permanent message ->
      Error
        (bundle_auth_failure status_code message
           (Some "auth_recovery_unrecoverable"))
  | Recovery_policy message ->
      Error (bundle_auth_failure status_code message None)

(* metrics.rs tags *)
let bundle_shape_tag bundle =
  match bundle with
  | None -> "none"
  | Some bundle ->
      let sources =
        (if bundle.config_enterprise_managed <> [] then
           [ "enterprise_config" ]
         else [])
        @
        if bundle.requirements_enterprise_managed <> [] then
          [ "enterprise_requirements" ]
        else []
      in
      if sources = [] then "empty"
      else String.concat "," (List.sort String.compare sources)

let metric_status_code_tag = function
  | Some status -> string_of_int status
  | None -> "none"

type metric_event = { metric_name : string; metric_tags : (string * string) list }

let fetch_attempt_metric ~trigger ~attempt ~outcome ~status_code =
  {
    metric_name = metric_fetch_attempt;
    metric_tags =
      [
        ("trigger", trigger);
        ("attempt", string_of_int attempt);
        ("outcome", outcome);
        ("status_code", metric_status_code_tag status_code);
      ];
  }

let fetch_final_metric ~trigger ~outcome ~reason ~attempt_count
    ~status_code ~bundle =
  {
    metric_name = metric_fetch_final;
    metric_tags =
      [
        ("trigger", trigger);
        ("outcome", outcome);
        ("reason", reason);
        ("attempt_count", string_of_int attempt_count);
        ("status_code", metric_status_code_tag status_code);
        ("bundle_shape", bundle_shape_tag bundle);
      ];
  }

let load_metric ~trigger ~outcome ~bundle =
  {
    metric_name = metric_load;
    metric_tags =
      [
        ("trigger", trigger);
        ("outcome", outcome);
        ("bundle_shape", bundle_shape_tag bundle);
      ];
  }

(* async-utils backoff: 200ms doubling, +/-10% jitter injected *)
let bundle_retry_backoff_ms attempt jitter =
  let exponent = max 0 (attempt - 1) in
  let base = 200. *. (2. ** float_of_int exponent) in
  int_of_float (base *. jitter)

(* ---------- discovery.rs ---------- *)

type oauth_discovery_metadata = {
  authorization_endpoint : string;
  token_endpoint : string;
  device_authorization_endpoint : (string option, string) result option;
  resource_scopes : string list;
}

(* io::Error kinds of the discovery path (discovery.rs): the 5s
   bound is TimedOut, a missing client ID is InvalidInput, every
   other failure (validated_base_url, metadata unavailable,
   invalid device endpoint, transport failure) is Other. *)
type discovery_error_kind =
  | Discovery_timed_out
  | Discovery_invalid_input
  | Discovery_other

type discovery_error = { kind : discovery_error_kind; message : string }

let discovery_timeout_error = "OAuth discovery timed out"
let discovery_failed_error = "OAuth discovery failed"

let discovery_timed_out =
  { kind = Discovery_timed_out; message = discovery_timeout_error }

let discovery_failed =
  { kind = Discovery_other; message = discovery_failed_error }

(* resolve_oauth decision given the discovery outcome; the RMCP
   HTTP discovery itself is the caller's callback.  Priority:
   explicit OAuth never reaches here; discovery overrides win
   field by field over discovered metadata (device endpoint,
   scopes -- [Some []] opts out of resource scopes -- resource,
   redirect port), and the client ID must come from the
   overrides.  No metadata is anonymous configuration only when
   no overrides were configured. *)
let resolve_discovered_oauth_typed ~overrides ~metadata =
  match metadata with
  | None -> (
      match overrides with
      | Some _ ->
          Error
            {
              kind = Discovery_other;
              message =
                "OAuth metadata unavailable; publish discovery metadata \
                 or set authorization_url and token_url";
            }
      | None -> Ok None)
  | Some metadata -> (
      let overrides =
        Option.value overrides
          ~default:
            {
              client_id = None;
              scopes = None;
              resource = None;
              redirect_port = None;
              device_authorization_url = None;
            }
      in
      match overrides.client_id with
      | None ->
          Error
            {
              kind = Discovery_invalid_input;
              message =
                "OAuth discovery requires a client ID. Set \
                 gateway.auth.client_id or config_server.oauth.client_id \
                 in requirements.toml.";
            }
      | Some client_id -> (
          let device_result =
            match overrides.device_authorization_url with
            | Some url -> Ok (Some url)
            | None -> (
                match metadata.device_authorization_endpoint with
                | None -> Ok None
                | Some (Ok url) -> Ok url
                | Some (Error _) ->
                    Error
                      {
                        kind = Discovery_other;
                        message =
                          "OAuth discovery device endpoint is invalid";
                      })
          in
          match device_result with
          | Error e -> Error e
          | Ok device_authorization_url ->
              Ok
                (Some
                   {
                     Codex_config_model_provider.authorization_url =
                       metadata.authorization_endpoint;
                     token_url = metadata.token_endpoint;
                     device_authorization_url;
                     client_id;
                     resource = overrides.resource;
                     scopes =
                       Option.value overrides.scopes
                         ~default:metadata.resource_scopes;
                     redirect_port = overrides.redirect_port;
                     credentials_store =
                       Codex_config_model_provider.Keyring;
                   })))

let resolve_discovered_oauth ~overrides ~metadata =
  match resolve_discovered_oauth_typed ~overrides ~metadata with
  | Ok oauth -> Ok oauth
  | Error e -> Error e.message

(* resolve_config_server (discovery.rs), in upstream order:
   validate the configured server; reuse a previous resolution
   only when the configured server and the proxy policy are
   unchanged (revalidating the resolved server); explicit OAuth
   wins without any discovery call; otherwise run discovery
   against the base_url issuer under the 5s bound, which the
   [discover] callback reports as [discovery_timed_out] /
   [discovery_failed]; validate the resolved server.  The
   resolution keeps configured and resolved apart so gateway
   expansion can match on the configured enrollment. *)
let resolve_config_server_with_discovery ~config ~outbound_proxy_policy
    ~system_proxy_fallback ~previous ~discover =
  let other message = { kind = Discovery_other; message } in
  match validated_base_url config with
  | Error e -> Error (other e)
  | Ok _ -> (
      match previous with
      | Some previous
        when previous.configured = config
             && previous.outbound_proxy_policy = outbound_proxy_policy
             && previous.system_proxy_fallback = system_proxy_fallback -> (
          match validated_base_url previous.resolved with
          | Error e -> Error (other e)
          | Ok _ -> Ok previous)
      | _ -> (
          let oauth_result =
            match config.oauth with
            | Some (Explicit session) -> Ok (Some session)
            | Some (Discover overrides) -> (
                match discover config.base_url with
                | Error e -> Error e
                | Ok metadata ->
                    resolve_discovered_oauth_typed
                      ~overrides:(Some overrides) ~metadata)
            | None -> (
                match discover config.base_url with
                | Error e -> Error e
                | Ok metadata ->
                    resolve_discovered_oauth_typed ~overrides:None
                      ~metadata)
          in
          match oauth_result with
          | Error e -> Error e
          | Ok oauth ->
              let resolved =
                {
                  base_url = config.base_url;
                  oauth =
                    Option.map (fun session -> Explicit session) oauth;
                }
              in
              (match validated_base_url resolved with
              | Error e -> Error (other e)
              | Ok _ ->
                  Ok
                    {
                      configured = config;
                      resolved;
                      outbound_proxy_policy;
                      system_proxy_fallback;
                    })))

let resolve_config_server ~config ~outbound_proxy_policy
    ~system_proxy_fallback ~previous ~discover =
  match
    resolve_config_server_with_discovery ~config ~outbound_proxy_policy
      ~system_proxy_fallback ~previous
      ~discover:(fun issuer -> Ok (discover issuer))
  with
  | Ok resolution -> Ok resolution
  | Error e -> Error e.message

(* ---------- config-server source (cloud-config config_server.rs) ---------- *)

let config_server_auth_failure =
  load_error Auth None "Could not authenticate with the configuration server"

let config_server_login_required_error =
  login_required_error
    "Sign in to the configuration server to load your organization's \
     settings"

let anonymous_config_server_error =
  "Git cannot verify Codex workspace policy using a protected login"

(* cache namespace: sha256 hex of JSON [bundle_url, credential_id] *)
let config_server_cache_namespace ~bundle_url ~credential_id =
  let payload =
    json_to_string
      (Json_array
         [
           Json_string bundle_url;
           (match credential_id with
           | None -> Json_null
           | Some id -> Json_string id);
         ])
  in
  Codex_config_layer_stack_state.sha256_hex payload

let config_server_identity ~authorization_id ~cache_namespace =
  ( Some (Option.value authorization_id ~default:"anonymous"),
    Some cache_namespace )

(* ConfigServerSource::recover_auth decision *)
let config_server_recover_auth ~has_auth ~status_code ~recovery_attempt
    ~reject_credentials =
  if not has_auth then false
  else if status_code <> Some 401 || recovery_attempt <> 0 then false
  else reject_credentials ()

type oauth_session_error_kind =
  | Session_login_required
  | Session_permission_denied
  | Session_invalid_input
  | Session_invalid_data
  | Session_other of string

(* auth_io_error / auth_request_error mapping *)
let config_server_auth_io_error = function
  | Session_login_required -> config_server_login_required_error
  | _ -> config_server_auth_failure

let config_server_auth_request_error kind ~recovering =
  match kind with
  | Session_login_required | Session_permission_denied
  | Session_invalid_input | Session_invalid_data ->
      Bundle_fatal
        {
          error = config_server_auth_io_error kind;
          metric_reason = Some "auth";
        }
  | Session_other _ ->
      Bundle_retryable
        (if recovering then Retryable_auth_recovery (Some 401)
         else Retryable_request None)

(* endpoints restricted for the config-server HTTP client factory *)
let config_server_factory_endpoints config =
  let bundle_endpoint =
    match validated_base_url config with
    | Ok base_url -> [ config_server_bundle_url base_url ]
    | Error _ -> []
  in
  let oauth_endpoints =
    match explicit_oauth config with
    | None -> []
    | Some oauth ->
        [ oauth.token_url ]
        @ (match oauth.device_authorization_url with
          | Some url -> [ url ]
          | None -> [])
  in
  bundle_endpoint @ oauth_endpoints

(* loader-after-failure: first read surfaces the startup error, later
   reads retry discovery (config_server_loader_after_failure). *)
type config_server_loader_state = {
  mutable initial_error : cloud_config_bundle_load_error option;
  mutable installed : bool;
}

let config_server_loader_after_failure error =
  { initial_error = Some error; installed = false }

let config_server_loader_read state ~install =
  match state.initial_error with
  | Some error ->
      state.initial_error <- None;
      Error error
  | None ->
      if state.installed then Ok `Installed
      else
        match install () with
        | Ok () ->
            state.installed <- true;
            Ok `Installed
        | Error error -> Error error

(* bundle_loader.rs sign_in decision *)
let config_server_sign_in_decision ~method_ ~device_authorization_url =
  match method_ with
  | Browser -> Ok `Browser
  | Device_code ->
      if device_authorization_url = None then
        Error
          "Device sign-in requires \
           config_server.oauth.device_authorization_url"
      else Ok `Device_code


(* ---------- bundle service (cloud-config/src/service.rs) ----------
   Synchronous transcription: the source's auth/fetch/recover
   operations, sleep, clock and metric sink are injected callbacks
   (provider/auth tracks own the async transport); retry, cache,
   validation, snapshot and refresh decisions are upstream's. *)

type ('auth, 'context) bundle_source = {
  begin_fetch : unit -> 'context;
  source_auth :
    unit -> ('auth option, cloud_config_bundle_load_error) result;
  source_identity : 'auth -> string option * string option;
  source_get_bundle :
    'auth -> 'context -> (cloud_config_bundle, bundle_request_error) result;
  source_recover_auth :
    'auth ->
    'context ->
    int option ->
    int ->
    (bool * 'auth, bundle_request_error) result;
  source_cache_namespace : string option;
}

type ('auth, 'context) bundle_service = {
  service_source : ('auth, 'context) bundle_source;
  service_cache : cloud_config_bundle_cache;
  mutable service_cache_enabled : bool;
  service_codex_home : string;
  service_timeout_secs : int;
  mutable service_latest : cloud_config_bundle_snapshot option;
  service_policy : cloud_config_bundle_policy;
  service_sleep_ms : int -> unit;
  service_now_unix : unit -> float;
  service_emit_metric : metric_event -> unit;
  service_jitter : unit -> float;
}

let bundle_service_from_source source ~codex_home ~timeout_secs ~sleep_ms
    ~now_unix ~emit_metric ~jitter =
  let cache =
    match source.source_cache_namespace with
    | Some namespace -> cache_for_source codex_home namespace
    | None -> cache_new codex_home
  in
  {
    service_source = source;
    service_cache = cache;
    service_cache_enabled = true;
    service_codex_home = codex_home;
    service_timeout_secs = timeout_secs;
    service_latest = None;
    service_policy = bundle_policy_default ();
    service_sleep_ms = sleep_ms;
    service_now_unix = now_unix;
    service_emit_metric = emit_metric;
    service_jitter = jitter;
  }

let bundle_service_without_cache service =
  service.service_cache_enabled <- false;
  service

let service_cache_bundle service auth bundle revision =
  let chatgpt_user_id, account_id =
    service.service_source.source_identity auth
  in
  let result =
    match
      cache_prepare service.service_cache ~chatgpt_user_id ~account_id
        ~bundle ~now_unix:(service.service_now_unix ())
    with
    | Ok staged -> staged_cache_publish_if_current staged revision
    | Error e -> Error e
  in
  match result with
  | Ok () -> ()
  | Error _ -> () (* tracing::warn "Failed to write cloud config bundle cache" *)

let service_validate_and_cache service auth ~trigger ~attempt bundle =
  service.service_emit_metric
    (fetch_attempt_metric ~trigger ~attempt ~outcome:"success"
       ~status_code:None);
  let revision = policy_observe_remote_bundle service.service_policy bundle in
  match validate_bundle ~base_dir:service.service_codex_home bundle with
  | Error error ->
      service.service_emit_metric
        (fetch_final_metric ~trigger ~outcome:"error"
           ~reason:"invalid_bundle" ~attempt_count:attempt
           ~status_code:None ~bundle:None);
      Error error
  | Ok () ->
      (match (service.service_cache_enabled, revision) with
      | true, Some revision ->
          service_cache_bundle service auth bundle revision
      | _ -> ());
      service.service_emit_metric
        (fetch_final_metric ~trigger ~outcome:"success" ~reason:"none"
           ~attempt_count:attempt ~status_code:None ~bundle:(Some bundle));
      Ok (optional_bundle bundle)

let service_fetch_with_auth_recovery service auth context ~trigger ~attempt =
  let rec loop auth recovery_attempt =
    match service.service_source.source_get_bundle auth context with
    | Error (Bundle_unauthorized { status_code; _ }) as result ->
        service.service_emit_metric
          (fetch_attempt_metric ~trigger ~attempt
             ~outcome:"unauthorized" ~status_code);
        (match
           service.service_source.source_recover_auth auth context
             status_code recovery_attempt
         with
        | Error e -> Error e
        | Ok (false, _) -> result
        | Ok (true, auth) -> loop auth (recovery_attempt + 1))
    | Ok bundle -> Ok (bundle, auth)
    | Error _ as result -> result
  in
  loop auth 0

let service_retry_after_failure service ~trigger ~attempt status =
  let status_code = retryable_status_code status in
  (match status with
  | Retryable_request _ ->
      service.service_emit_metric
        (fetch_attempt_metric ~trigger ~attempt ~outcome:"error"
           ~status_code)
  | Retryable_auth_recovery _ -> ());
  if attempt < cloud_config_bundle_max_attempts then begin
    service.service_sleep_ms
      (bundle_retry_backoff_ms attempt (service.service_jitter ()));
    true
  end
  else false

let service_fetch_remote_with_retries service auth ~trigger =
  let context = service.service_source.begin_fetch () in
  let rec loop auth attempt last_status_code =
    if attempt > cloud_config_bundle_max_attempts then
      exhausted last_status_code
    else
      match
        service_fetch_with_auth_recovery service auth context ~trigger
          ~attempt
      with
      | Ok (bundle, auth) ->
          (* cache identity follows the recovered auth *)
          service_validate_and_cache service auth ~trigger ~attempt bundle
      | Error (Bundle_policy_denied denied) ->
          Error (load_error Request_failed None denied)
      | Error (Bundle_retryable status) ->
          let last_status_code = retryable_status_code status in
          if
            service_retry_after_failure service ~trigger ~attempt status
          then loop auth (attempt + 1) last_status_code
          else exhausted last_status_code
      | Error (Bundle_fatal { error; metric_reason }) ->
          (match metric_reason with
          | Some reason ->
              service.service_emit_metric
                (fetch_final_metric ~trigger ~outcome:"error" ~reason
                   ~attempt_count:attempt
                   ~status_code:error.status_code ~bundle:None)
          | None -> ());
          Error error
      | Error (Bundle_unauthorized { status_code; message }) ->
          service.service_emit_metric
            (fetch_final_metric ~trigger ~outcome:"error" ~reason:"auth"
               ~attempt_count:attempt ~status_code ~bundle:None);
          Error (load_error Auth status_code message)
  and exhausted last_status_code =
    service.service_emit_metric
      (fetch_final_metric ~trigger ~outcome:"error"
         ~reason:"request_retry_exhausted"
         ~attempt_count:cloud_config_bundle_max_attempts
         ~status_code:last_status_code ~bundle:None);
    Error
      (load_error Request_failed last_status_code
         cloud_config_bundle_load_failed_message)
  in
  loop auth 1 None

type cached_bundle_lookup =
  | Cached_hit of cloud_config_bundle option
  | Cached_miss

let service_load_valid_cached service ~chatgpt_user_id ~account_id =
  match
    cache_load service.service_cache ~chatgpt_user_id ~account_id
      ~now:(rfc3339_of_unix_time (service.service_now_unix ()))
  with
  | Ok payload -> (
      match validate_bundle ~base_dir:service.service_codex_home payload.bundle with
      | Error _ -> Cached_miss
      | Ok () -> Cached_hit (optional_bundle payload.bundle))
  | Error _status -> Cached_miss

let service_load_startup service =
  match service.service_source.source_auth () with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some auth) -> (
      let cache_lookup =
        if service.service_cache_enabled then
          let chatgpt_user_id, account_id =
            service.service_source.source_identity auth
          in
          service_load_valid_cached service ~chatgpt_user_id ~account_id
        else Cached_miss
      in
      match cache_lookup with
      | Cached_hit bundle -> Ok bundle
      | Cached_miss ->
          service_fetch_remote_with_retries service auth ~trigger:"startup")

let service_load_startup_with_timeout service =
  let started = service.service_now_unix () in
  let result = service_load_startup service in
  let elapsed = service.service_now_unix () -. started in
  if elapsed > float_of_int service.service_timeout_secs then begin
    service.service_emit_metric
      (load_metric ~trigger:"startup" ~outcome:"error" ~bundle:None);
    Error
      (load_error Timeout None
         (Printf.sprintf
            "timed out waiting for cloud config bundle after %ds"
            service.service_timeout_secs))
  end
  else
    match result with
    | Error e ->
        service.service_emit_metric
          (load_metric ~trigger:"startup" ~outcome:"error" ~bundle:None);
        Error e
    | Ok bundle ->
        service.service_emit_metric
          (load_metric ~trigger:"startup" ~outcome:"success" ~bundle);
        Ok bundle

let service_latest_snapshot service =
  match service.service_latest with
  | Some snapshot -> snapshot
  | None ->
      let snapshot =
        {
          snapshot_bundle = service_load_startup_with_timeout service;
          snapshot_binding = None;
          snapshot_config_server = None;
        }
      in
      policy_publish_snapshot service.service_policy snapshot;
      service.service_latest <- Some snapshot;
      snapshot

let service_get_latest service =
  (service_latest_snapshot service).snapshot_bundle

(* load_for_login: fetch without the previous grant's cache, publish
   the cache only after the caller applies policy. *)
let service_load_for_login service =
  let cache_enabled = service.service_cache_enabled in
  service.service_cache_enabled <- false;
  let snapshot = service_latest_snapshot service in
  match snapshot.snapshot_bundle with
  | Error error -> Error error.message
  | Ok bundle_option -> (
      let bundle = Option.value bundle_option ~default:empty_bundle in
      match service.service_source.source_auth () with
      | Error error -> Error error.message
      | Ok auth ->
          let publish_cache () =
            match auth with
            | Some auth when cache_enabled -> (
                match
                  policy_observe_remote_bundle service.service_policy
                    bundle
                with
                | Some revision ->
                    service_cache_bundle service auth bundle revision
                | None -> ())
            | _ -> ()
          in
          Ok (snapshot, publish_cache))

let service_publish_refresh_result service result =
  match service.service_latest with
  | None -> ()
  | Some latest -> (
      match result with
      | Ok _ ->
          let snapshot =
            {
              snapshot_bundle = result;
              snapshot_binding = None;
              snapshot_config_server = None;
            }
          in
          policy_publish_snapshot service.service_policy snapshot;
          service.service_latest <- Some snapshot
      | Error _ -> (
          match latest.snapshot_bundle with
          | Error _ ->
              service.service_latest <-
                Some
                  {
                    latest with
                    snapshot_bundle = result;
                    snapshot_binding = None;
                  }
          | Ok _ -> ()))

(* refresh_cache_once: false stops the background worker *)
let service_refresh_once service =
  match service.service_source.source_auth () with
  | Ok None -> false
  | Error error ->
      service_publish_refresh_result service (Error error);
      true
  | Ok (Some auth) -> (
      match
        service_fetch_remote_with_retries service auth ~trigger:"refresh"
      with
      | Ok bundle ->
          service.service_emit_metric
            (load_metric ~trigger:"refresh" ~outcome:"success" ~bundle);
          service_publish_refresh_result service (Ok bundle)
      | Error error ->
          service.service_emit_metric
            (load_metric ~trigger:"refresh" ~outcome:"error"
               ~bundle:None);
          service_publish_refresh_result service (Error error));
      true

(* refresh interval decision: startup timeouts retry sooner *)
let service_refresh_interval_secs service =
  match service.service_latest with
  | Some { snapshot_bundle = Error error; _ }
    when error.code = Timeout ->
      cloud_config_bundle_timeout_retry_interval_secs
  | _ -> cloud_config_bundle_cache_refresh_interval_secs

let service_refresh_timeout_error =
  load_error Timeout None "timed out refreshing cloud config bundle"

(* ---------- bundle_loader.rs decisions ---------- *)

type managed_loader_choice = Loader_config_server | Loader_chatgpt

let managed_loader_choice ~has_config_server =
  if has_config_server then Loader_config_server else Loader_chatgpt

(* saved_account_config_bundle_loader outcome mapping *)
let saved_account_bundle_result ~eligible ~fetch_result =
  if not eligible then Ok None
  else
    match fetch_result with
    | `Timeout ->
        Error
          (load_error Timeout None "Saved account policy request timed out")
    | `Failed _ ->
        Error
          (load_error Request_failed None
             "Could not read the saved account's policy")
    | `Bundle bundle -> Ok (Some bundle)

(* managed_config_bundle_loader_for_auth pre-checks *)
let managed_bundle_for_auth_precheck ~has_config_server ~plan ~base_url
    ~fedramp ~account_id =
  if has_config_server then Ok `Use_config_server
  else if
    match plan with
    | Some plan ->
        plan <> "unknown" && not (plan_requires_managed_config plan)
    | None -> false
  then Ok `Skip_policy_lookup
  else
    let url = policy_base_url base_url ~fedramp in
    match
      Codex_config_model_provider.validate_https_endpoint_url url
        "ChatGPT policy endpoint"
    with
    | Error e -> Error e
    | Ok _ -> (
        match account_id with
        | None -> Error "missing ChatGPT account ID"
        | Some _ -> Ok (`Fetch_chatgpt url))

let managed_bundle_for_auth_fetch_result = function
  | `Timeout -> Error "timed out loading ChatGPT account policy"
  | `Failed -> Error "could not load ChatGPT account policy"
  | `Bundle bundle -> Ok bundle

(* login_to_config_server_if_missing sequencing *)
let login_if_missing ~has_manager ~start_login_if_missing ~login =
  if not has_manager then Ok ()
  else
    match start_login_if_missing () with
    | None -> Ok ()
    | Some attempt -> login attempt config_server_login_failure
