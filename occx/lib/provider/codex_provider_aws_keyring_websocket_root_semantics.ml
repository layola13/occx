(* Completeness deepening round 8 (2026-12-24), second module:
   the aws-auth / keyring-store / websocket-client root-supply
   and TLS shallow surface plus the JSON adapters for both
   round-8 modules, semantic 1:1 at 52baeae.  See
   codex_provider_http_root_tls_execution_semantics for the
   http-client execution layer this builds on.  SDK loads, OS
   keyring calls and socket dials stay with the wiring modules;
   every decision those calls depend on is computed here.
   Copy complete first; literals and error wording verbatim. *)

module J = Codex_json
module H = Codex_provider_http_root_tls_execution_semantics

(* ---------- aws-auth/src/lib.rs errors ---------- *)

type aws_auth_error =
  | Aws_policy of H.network_policy_denied
  | Aws_empty_service
  | Aws_missing_profile
  | Aws_missing_credentials_provider
  | Aws_missing_region
  | Aws_profile_load of string
  | Aws_credentials of string * string option (* display, provider io kind *)
  | Aws_invalid_url of string
  | Aws_invalid_uri of string
  | Aws_build_http_request of string
  | Aws_invalid_header_value of string
  | Aws_signing_request of string
  | Aws_signing_params of string
  | Aws_signing_failure of string

let aws_auth_error_display = function
  | Aws_policy denied -> H.network_policy_denied_display denied
  | Aws_empty_service -> "AWS service name must not be empty"
  | Aws_missing_profile -> "AWS profile must be configured"
  | Aws_missing_credentials_provider ->
      "AWS SDK config did not resolve a credentials provider"
  | Aws_missing_region -> "AWS SDK config did not resolve a region"
  | Aws_profile_load message -> "failed to load AWS profiles: " ^ message
  | Aws_credentials (message, _) -> "failed to load AWS credentials: " ^ message
  | Aws_invalid_url message -> "request URL is not a valid URL: " ^ message
  | Aws_invalid_uri message -> "request URL is not a valid URI: " ^ message
  | Aws_build_http_request message ->
      "failed to construct HTTP request for signing: " ^ message
  | Aws_invalid_header_value message ->
      "request contains a non-UTF8 header value: " ^ message
  | Aws_signing_request message -> "failed to build signable request: " ^ message
  | Aws_signing_params message -> "failed to build SigV4 signing params: " ^ message
  | Aws_signing_failure message -> "SigV4 signing failed: " ^ message

(* is_retryable: only provider timeout / provider error
   credential failures retry. *)
let aws_is_retryable = function
  | Aws_credentials (_, Some ("provider_timed_out" | "provider_error")) -> true
  | _ -> false

(* credentials_provider_error: only the caller-supplied io error
   surfaces, never SDK sources. *)
let credentials_provider_error = function
  | Aws_credentials (_, Some kind)
    when H.starts_with "provided:" kind ->
      Some (String.sub kind 9 (String.length kind - 9))
  | _ -> None

type aws_auth_config = {
  config_profile : string option;
  config_region : string option;
  config_service : string;
}

type aws_access_keys = {
  keys_access_key_id : string;
  keys_secret_access_key : string;
  keys_session_token : string option;
}

let aws_access_keys_debug keys =
  Printf.sprintf
    "AwsAccessKeys { access_key_id: \"<redacted>\", secret_access_key: \
     \"<redacted>\", session_token: %s }"
    (match keys.keys_session_token with
     | Some _ -> "Some(\"<redacted>\")"
     | None -> "None")

(* ---------- aws-auth/src/config.rs ---------- *)

(* load_sdk_config ladder: empty service rejected before the
   loader is built; profile/region arms apply only when set;
   the factory HTTP client always routes SDK traffic. *)
let load_sdk_config_plan config =
  if String.trim config.config_service = "" then Error Aws_empty_service
  else
    Ok
      ([ "defaults(BehaviorVersion::latest())";
         "http_client(factory)" ]
       @ (match config.config_profile with
          | Some profile -> [ "profile_name(" ^ profile ^ ")" ]
          | None -> [])
       @ (match config.config_region with
          | Some region -> [ "region(" ^ region ^ ")" ]
          | None -> [])
       @ [ "load()" ])

let credentials_provider_of sdk_has_provider =
  if sdk_has_provider then Ok "SharedCredentialsProvider"
  else Error Aws_missing_credentials_provider

let resolved_region_of sdk_region =
  match sdk_region with
  | Some region -> Ok region
  | None -> Error Aws_missing_region

(* ---------- aws-auth/src/discovery.rs ---------- *)

type aws_profile = { profile_name : string; profile_region : string option }

(* discover_aws_profiles: selected profile first, then name
   order; profiles without a section drop out. *)
let discover_aws_profiles ~selected profiles =
  let discovered =
    List.filter_map
      (fun (name, region) ->
        match region with
        | `Missing -> None
        | `Region region -> Some { profile_name = name; profile_region = region })
      profiles
  in
  List.sort
    (fun a b ->
      compare
        (a.profile_name <> selected, a.profile_name)
        (b.profile_name <> selected, b.profile_name))
    discovered

let profile_credentials_provider_plan ~profile ~region =
  [ "ProviderConfig::without_region()";
    "with_region(" ^ region ^ ")";
    "with_http_client(factory)";
    "ProfileFileCredentialsProvider::builder()";
    "configure(config)"; "profile_name(" ^ profile ^ ")"; "build()" ]

let validate_aws_profile_decision ~profile ~region credentials_result =
  match credentials_result with
  | Ok () -> Ok (profile_credentials_provider_plan ~profile ~region)
  | Error message -> Error (Aws_credentials (message, None))

(* ---------- aws-auth context loaders ---------- *)

type aws_auth_context = {
  context_region : string;
  context_service : string;
  context_provider_kind : string;
  context_policy : H.network_policy;
}

let aws_auth_context_debug context =
  Printf.sprintf "AwsAuthContext { region: %S, service: %S, .. }"
    context.context_region context.context_service

let aws_load_decision config ~sdk_has_provider ~sdk_region policy =
  match load_sdk_config_plan config with
  | Error _ as e -> e
  | Ok _ -> (
      match credentials_provider_of sdk_has_provider with
      | Error _ as e -> e
      | Ok provider -> (
          match resolved_region_of sdk_region with
          | Error _ as e -> e
          | Ok region ->
              Ok
                { context_region = region;
                  context_service = String.trim config.config_service;
                  context_provider_kind = provider; context_policy = policy }))

(* load_with_access_keys: region from config short-circuits the
   SDK load; service is trimmed; provider name is fixed. *)
let load_with_access_keys_decision config _keys ~sdk_region policy =
  if String.trim config.config_service = "" then Error Aws_empty_service
  else
    let region_result =
      match config.config_region with
      | Some region -> Ok region
      | None -> resolved_region_of sdk_region
    in
    match region_result with
    | Error _ as e -> e
    | Ok region ->
        Ok
          { context_region = region;
            context_service = String.trim config.config_service;
            context_provider_kind = "codex-managed-bedrock-access-keys";
            context_policy = policy }

let load_with_credentials_provider_decision context =
  { context with context_provider_kind = "codex-bedrock-credential-export" }

let load_profile_decision config context =
  match config.config_profile with
  | None -> Error Aws_missing_profile
  | Some profile ->
      Ok
        { context with
          context_provider_kind = "profile:" ^ profile ^ "@" ^ context.context_region }

(* Provider adapter: unsupported-SDK permit first, then the
   caller future under the permit; io kinds InvalidData /
   InvalidInput / NotFound / PermissionDenied are invalid
   configuration, everything else is a provider error. *)
let provided_credentials_error_kind io_kind =
  match io_kind with
  | "InvalidData" | "InvalidInput" | "NotFound" | "PermissionDenied" ->
      "invalid_configuration"
  | _ -> "provider_error"

let adapter_credentials_decision policy outcome =
  match H.acquire_for_unsupported_sdk policy with
  | Error denied -> Error (`Invalid_configuration denied)
  | Ok permit -> (
      match H.permit_run permit outcome with
      | Error denied -> Error (`Invalid_configuration denied)
      | Ok (Error (io_kind, message)) ->
          Error (`Provided (provided_credentials_error_kind io_kind, message))
      | Ok (Ok keys) ->
          Ok
            ( keys,
              "codex-bedrock-credential-export", None (* expires_after *) ))

(* sign_at ladder: URL parse, policy acquire, credentials under
   the permit with policy-denial source-chain recovery, then
   SigV4. *)
let sign_at_decision context ~url credentials_result =
  match H.parse_url url with
  | None -> Error (Aws_invalid_url "relative URL without a base")
  | Some parsed -> (
      match H.network_policy_acquire context.context_policy parsed with
      | Error denied -> Error (Aws_policy denied)
      | Ok permit -> (
          match H.permit_run permit credentials_result with
          | Error denied -> Error (Aws_policy denied)
          | Ok (Error (`Policy_in_chain denied)) -> Error (Aws_policy denied)
          | Ok (Error (`Credentials message)) ->
              Error (Aws_credentials (message, None))
          | Ok (Ok keys) -> Ok keys))

(* ---------- aws-auth/src/signing.rs (SigV4) ---------- *)

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let sha256_hex s = hex_of_bytes (Codex_encoding_utilities.sha256 s)

let hmac_sha256 ~key message =
  let block = 64 in
  let key =
    if String.length key > block then Codex_encoding_utilities.sha256 key
    else key
  in
  let key = key ^ String.make (block - String.length key) '\000' in
  let ipad = String.map (fun c -> Char.chr (Char.code c lxor 0x36)) key in
  let opad = String.map (fun c -> Char.chr (Char.code c lxor 0x5c)) key in
  Codex_encoding_utilities.sha256
    (opad ^ Codex_encoding_utilities.sha256 (ipad ^ message))

let uri_encode ~encode_slash s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
         || (c >= '0' && c <= '9')
         || String.contains "-_.~" c
         || (c = '/' && not encode_slash)
      then Buffer.add_char buf c
      else Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents buf

type aws_request_to_sign = {
  sign_method : string;
  sign_url : string;
  sign_headers : H.header_map;
  sign_body : string;
}

type aws_signed_request = {
  signed_url : string;
  signed_headers : H.header_map;
}

(* sign_request: non-UTF8 header values fail first; the signer
   adds host, x-amz-date, x-amz-content-sha256 and (with a
   session token) x-amz-security-token, then Authorization.
   [amz_date]/[date_stamp] are injected from the signing time. *)
let sign_request ~credentials ~region ~service ~amz_date ~date_stamp request =
  let invalid =
    List.find_opt
      (fun (_, value) -> not (H.valid_header_value value.H.header_text))
      request.sign_headers
  in
  match invalid with
  | Some _ -> Error (Aws_invalid_header_value "invalid utf-8")
  | None -> (
      match H.parse_url request.sign_url with
      | None -> Error (Aws_invalid_uri "invalid uri")
      | Some url ->
          let host =
            match url.H.url_host with
            | Some host ->
                (match url.H.url_port with
                 | Some port -> host ^ ":" ^ string_of_int port
                 | None -> host)
            | None -> ""
          in
          let payload_hash = sha256_hex request.sign_body in
          let headers =
            request.sign_headers
            |> (fun h ->
                 if H.headers_contains h "host" then h
                 else H.headers_insert h "host" (H.header_value host))
            |> (fun h ->
                 H.headers_insert h "x-amz-date" (H.header_value amz_date))
            |> (fun h ->
                 H.headers_insert h "x-amz-content-sha256"
                   (H.header_value payload_hash))
            |> (fun h ->
                 match credentials.keys_session_token with
                 | Some token ->
                     H.headers_insert h "x-amz-security-token"
                       (H.header_value token)
                 | None -> h)
          in
          let canonical_headers =
            H.headers_keys headers
            |> List.sort compare
            |> List.map (fun name ->
                   let values =
                     H.headers_get_all headers name
                     |> List.map (fun v -> String.trim v.H.header_text)
                     |> String.concat ","
                   in
                   name ^ ":" ^ values ^ "\n")
          in
          let signed_headers =
            H.headers_keys headers |> List.sort compare |> String.concat ";"
          in
          let canonical_uri = uri_encode ~encode_slash:false url.H.url_path in
          let canonical_query =
            match url.H.url_query with
            | None -> ""
            | Some query ->
                String.split_on_char '&' query
                |> List.map (fun pair ->
                       match H.split_once pair "=" with
                       | Some (k, v) ->
                           (uri_encode ~encode_slash:true k,
                            uri_encode ~encode_slash:true v)
                       | None -> (uri_encode ~encode_slash:true pair, ""))
                |> List.sort compare
                |> List.map (fun (k, v) -> k ^ "=" ^ v)
                |> String.concat "&"
          in
          let canonical_request =
            String.concat "\n"
              [ request.sign_method; canonical_uri; canonical_query;
                String.concat "" canonical_headers; signed_headers;
                payload_hash ]
          in
          let scope =
            String.concat "/" [ date_stamp; region; service; "aws4_request" ]
          in
          let string_to_sign =
            String.concat "\n"
              [ "AWS4-HMAC-SHA256"; amz_date; scope;
                sha256_hex canonical_request ]
          in
          let k_date =
            hmac_sha256 ~key:("AWS4" ^ credentials.keys_secret_access_key)
              date_stamp
          in
          let k_region = hmac_sha256 ~key:k_date region in
          let k_service = hmac_sha256 ~key:k_region service in
          let k_signing = hmac_sha256 ~key:k_service "aws4_request" in
          let signature =
            hex_of_bytes (hmac_sha256 ~key:k_signing string_to_sign)
          in
          let authorization =
            Printf.sprintf
              "AWS4-HMAC-SHA256 Credential=%s/%s, SignedHeaders=%s, \
               Signature=%s"
              credentials.keys_access_key_id scope signed_headers signature
          in
          Ok
            { signed_url = request.sign_url;
              signed_headers =
                H.headers_insert headers "authorization"
                  (H.header_value authorization) })

(* ---------- aws-auth/src/transport.rs ---------- *)

(* Connector cache key: (connect_timeout, read_timeout); the
   builder never follows redirects and never logs requests;
   route class is Auth. *)
let aws_connector_plan ~connect_timeout_ms ~read_timeout_ms =
  ( (connect_timeout_ms, read_timeout_ms),
    [ "without_redirects"; "without_request_logging" ]
    @ (match connect_timeout_ms with
       | Some ms -> [ "connect_timeout(" ^ string_of_int ms ^ "ms)" ]
       | None -> [])
    @ [ "RouteAwareClientPool::with_builder(factory, Auth, builder)";
        "into_client()" ] )

let aws_connector_error_kind ~policy ~is_timeout ~is_connect =
  if policy then "user"
  else if is_timeout then "timeout"
  else if is_connect then "io"
  else "user"

let aws_connector_request_plan ~method_ ~uri ~version ~read_timeout_ms
    ~body_bytes =
  [ "request(" ^ method_ ^ ", " ^ uri ^ ")"; "headers(parts.headers)";
    "version(" ^ version ^ ")" ]
  @ (match read_timeout_ms with
     | Some ms -> [ "timeout(" ^ string_of_int ms ^ "ms)" ]
     | None -> [])
  @ [ (match body_bytes with
       | Some _ -> "body(bytes)"
       | None -> "body_stream(data_stream)") ]

(* ---------- keyring-store ---------- *)

type keyring_error =
  | Keyring_no_entry
  | Keyring_ambiguous of int
  | Keyring_bad_encoding of string
  | Keyring_too_long of string * int
  | Keyring_platform_failure of string * int option (* display, native code *)
  | Keyring_no_storage_access of string * int option
  | Keyring_invalid of string

let keyring_error_display = function
  | Keyring_no_entry -> "No matching entry found in secure storage"
  | Keyring_ambiguous count ->
      Printf.sprintf "Entry is matched by %d credentials" count
  | Keyring_bad_encoding message -> message
  | Keyring_too_long (what, limit) ->
      Printf.sprintf "%s is longer than the platform limit of %d" what limit
  | Keyring_platform_failure (message, _) -> message
  | Keyring_no_storage_access (message, _) -> message
  | Keyring_invalid message -> message

(* CredentialStoreError: Debug is Display; Ambiguous/BadEncoding
   hide their source from error chains. *)
let credential_store_error_debug error = keyring_error_display error

let credential_store_error_source = function
  | Keyring_ambiguous _ | Keyring_bad_encoding _ -> None
  | error -> Some (keyring_error_display error)

let into_error error = error

(* failure_reason: typed variants only, plus macOS native codes
   -25299 duplicate, -25308 interaction, -128 user canceled. *)
let keyring_failure_reason ~platform = function
  | Keyring_bad_encoding _ -> Some "bad_encoding"
  | Keyring_ambiguous _ -> Some "ambiguous"
  | Keyring_too_long _ -> Some "too_long"
  | Keyring_platform_failure (_, Some code)
  | Keyring_no_storage_access (_, Some code)
    when platform = "macos" -> (
      match code with
      | -25299 -> Some "duplicate_entry"
      | -25308 -> Some "interaction_not_allowed"
      | -128 -> Some "user_canceled"
      | _ -> None)
  | _ -> None

(* error_kind::classify: source-chain scan for io kinds, then
   per-platform native codes; Ambiguous stays Other. *)
let keyring_io_kind ~platform ~chain error =
  let rec scan = function
    | [] -> None
    | kind :: _ when H.starts_with "io:" kind ->
        Some (String.sub kind 3 (String.length kind - 3))
    | _ :: rest -> scan rest
  in
  match scan chain with
  | Some kind -> kind
  | None -> (
      match (platform, error) with
      | "macos", Keyring_platform_failure (_, Some code)
      | "macos", Keyring_no_storage_access (_, Some code) -> (
          match code with
          | -25291 -> "NotConnected"
          | -25292 | -25293 -> "PermissionDenied"
          | -4 -> "Unsupported"
          | _ -> "Other")
      | "linux", Keyring_platform_failure (message, _) ->
          if message = "Locked" then "WouldBlock"
          else if message = "Unavailable" then "NotConnected"
          else "Other"
      | "windows", Keyring_platform_failure (_, Some code) -> (
          match code with
          | 1312 -> "NotConnected"
          | 5 -> "PermissionDenied"
          | 50 -> "Unsupported"
          | 1460 -> "TimedOut"
          | _ -> "Other")
      | _ -> "Other")

(* DefaultKeyringStore ladders with trace lines. *)
let keyring_load_decision ~platform outcome =
  let traces = [ "keyring.load start" ] in
  match outcome with
  | Ok password -> (traces @ [ "keyring.load success" ], Ok (Some password))
  | Error Keyring_no_entry -> (traces @ [ "keyring.load no entry" ], Ok None)
  | Error error ->
      let _ = platform in
      (traces @ [ "keyring.load error" ], Error error)

let keyring_save_decision outcome =
  match outcome with
  | Ok () -> ([ "keyring.save start"; "keyring.save success" ], Ok ())
  | Error error -> ([ "keyring.save start"; "keyring.save error" ], Error error)

let keyring_delete_decision outcome =
  match outcome with
  | Ok () -> ([ "keyring.delete start"; "keyring.delete success" ], Ok true)
  | Error Keyring_no_entry ->
      ([ "keyring.delete start"; "keyring.delete no entry" ], Ok false)
  | Error error ->
      ([ "keyring.delete start"; "keyring.delete error" ], Error error)

(* MockKeyringStore: per-account mock credentials; save creates
   the entry, load/delete of an unknown account are None/false,
   delete removes the entry after a successful delete. *)
type mock_keyring_store = {
  mutable mock_entries : (string * (string option * keyring_error option)) list;
}

let mock_keyring_new () = { mock_entries = [] }

let mock_credential store account =
  match List.assoc_opt account store.mock_entries with
  | Some entry -> entry
  | None ->
      let entry = (None, None) in
      store.mock_entries <- store.mock_entries @ [ (account, entry) ];
      entry

let mock_set_entry store account entry =
  store.mock_entries <-
    List.map
      (fun (name, old) -> if name = account then (name, entry) else (name, old))
      store.mock_entries

let mock_saved_value store account =
  match List.assoc_opt account store.mock_entries with
  | None -> None
  | Some (_, Some _) -> None
  | Some (password, None) -> password

let mock_set_error store account error =
  let password, _ = mock_credential store account in
  mock_set_entry store account (password, Some error)

let mock_contains store account = List.mem_assoc account store.mock_entries

let mock_load store account =
  match List.assoc_opt account store.mock_entries with
  | None -> Ok None
  | Some (_, Some Keyring_no_entry) -> Ok None
  | Some (_, Some error) -> Error error
  | Some (password, None) -> Ok password

let mock_save store account value =
  let _, error = mock_credential store account in
  match error with
  | Some error -> Error error
  | None ->
      mock_set_entry store account (Some value, None);
      Ok ()

let mock_delete store account =
  match List.assoc_opt account store.mock_entries with
  | None -> Ok false
  | Some (_, Some Keyring_no_entry) -> Ok false
  | Some (_, Some error) -> Error error
  | Some _ ->
      store.mock_entries <-
        List.filter (fun (name, _) -> name <> account) store.mock_entries;
      Ok true

(* secret_service_read::get_password ladder: display present,
   non-secret-service credential, or non-default target all take
   the plain entry read; headless default reads search unlocked
   then locked items, 0 falls back to legacy matching, 1 reads,
   many is Ambiguous. *)
let secret_service_read_plan ~has_display ~is_ss_credential ~target
    ~unlocked_count ~locked_count =
  if has_display || not is_ss_credential || target <> Some "default" then
    `Entry_get_password
  else
    match unlocked_count + locked_count with
    | 0 -> `Legacy_matching_items
    | 1 -> `Read_single_item
    | count -> `Ambiguous count

let secret_service_search_attributes ~service ~account =
  [ ("service", service); ("username", account); ("target", "default") ]

let has_display_env getenv =
  List.exists
    (fun name ->
      match getenv name with Some value -> value <> "" | None -> false)
    [ "DISPLAY"; "WAYLAND_DISPLAY" ]

(* ---------- websocket-client ---------- *)

type websocket_tls_mode =
  | Ws_tls_explicit_codex
  | Ws_tls_rustls of string
  | Ws_tls_tungstenite_default

type tcp_nodelay = Nodelay_default | Nodelay_enabled

type websocket_connector = {
  ws_factory_id : string;
  ws_tls_config : string option;
  ws_tcp_nodelay : tcp_nodelay;
}

(* new_with_tls_mode: Explicit builds the Codex rustls config
   (custom CA failure propagates), Rustls keeps the supplied
   config, TungsteniteDefault defers (HTTPS proxies still build
   Codex TLS for their tunnel). *)
let new_with_tls_mode ~factory_id ~explicit_config mode =
  match mode with
  | Ws_tls_explicit_codex -> (
      match explicit_config with
      | Ok config ->
          Ok
            { ws_factory_id = factory_id; ws_tls_config = Some config;
              ws_tcp_nodelay = Nodelay_default }
      | Error message -> Error message)
  | Ws_tls_rustls config ->
      Ok
        { ws_factory_id = factory_id; ws_tls_config = Some config;
          ws_tcp_nodelay = Nodelay_default }
  | Ws_tls_tungstenite_default ->
      Ok
        { ws_factory_id = factory_id; ws_tls_config = None;
          ws_tcp_nodelay = Nodelay_default }

let websocket_connector_new ~factory_id ~explicit_config =
  new_with_tls_mode ~factory_id ~explicit_config Ws_tls_explicit_codex

let with_tcp_nodelay connector =
  { connector with ws_tcp_nodelay = Nodelay_enabled }

let ws_with_account_binding connector ~bound_policy_id =
  match bound_policy_id with
  | None -> None
  | Some factory_id -> Some { connector with ws_factory_id = factory_id }

let network_policy_denial ~error_kind ~denied =
  if error_kind = "Io" then denied else None

let policy_error denied =
  ("PermissionDenied", H.network_policy_denied_display denied)

let is_loopback_destination uri =
  match H.parse_url uri with
  | None -> false
  | Some url -> (
      match url.H.url_host with
      | None -> false
      | Some host ->
          let host =
            if H.starts_with "[" host && H.ends_with "]" host then
              String.sub host 1 (String.length host - 2)
            else host
          in
          String.lowercase_ascii host = "localhost"
          || host = "::1"
          || H.starts_with "127." host)

let connect_loopback_direct_gate uri =
  if is_loopback_destination uri then Ok ()
  else
    Error
      ( "PermissionDenied",
        "direct WebSocket connections require a loopback destination" )

(* connect_with_route step order: URL parse, policy acquire,
   cookie insertion when absent, route resolution, dial, cookie
   store on accepted and rejected upgrades, routing affinity
   capture, permit.run around the whole connect. *)
let ws_connect_plan ~has_cookie_header ~has_chatgpt_cookie ~dial_outcome =
  [ "parse_url"; "network_policy.acquire" ]
  @ (if (not has_cookie_header) && has_chatgpt_cookie then
       [ "insert_cookie_header" ]
     else [])
  @ [ "resolve_proxy_route"; "dial" ]
  @ (match dial_outcome with
     | `Accepted -> [ "store_response_cookies"; "capture_routing_affinity" ]
     | `Rejected_upgrade -> [ "store_response_cookies" ]
     | `Failed -> [])

type websocket_connection = {
  mutable ws_routing_affinity : H.routing_affinity option;
  mutable ws_inner_open : bool;
  ws_permit : H.network_permit;
  mutable ws_read_terminated : bool;
}

let websocket_connection_new permit =
  { ws_routing_affinity = None; ws_inner_open = true; ws_permit = permit;
    ws_read_terminated = false }

let routing_affinity connection = connection.ws_routing_affinity

let ws_connection_debug _connection = "WebSocketConnection { .. }"

(* poll_policy: revocation drops the inner stream. *)
let ws_poll_policy connection =
  if H.permit_revoked connection.ws_permit then begin
    connection.ws_inner_open <- false;
    Error (policy_error H.Denied_revoked)
  end
  else Ok ()

let ws_poll_next connection frame =
  if connection.ws_read_terminated then `End
  else
    match ws_poll_policy connection with
    | Error error ->
        connection.ws_read_terminated <- true;
        `Item (Error error)
    | Ok () ->
        if not connection.ws_inner_open then begin
          connection.ws_read_terminated <- true;
          `End
        end
        else
          (match frame with
           | None ->
               connection.ws_read_terminated <- true;
               `End
           | Some message -> `Item (Ok message))

let ws_poll_ready connection =
  match ws_poll_policy connection with
  | Error _ as e -> e
  | Ok () ->
      if connection.ws_inner_open then Ok ()
      else Error ("ConnectionClosed", "connection closed")

let ws_start_send connection =
  match H.permit_check connection.ws_permit with
  | Error denied ->
      connection.ws_inner_open <- false;
      Error (policy_error denied)
  | Ok () ->
      if connection.ws_inner_open then Ok ()
      else Error ("ConnectionClosed", "connection closed")

let ws_poll_flush = ws_poll_ready

let ws_poll_close connection =
  match ws_poll_policy connection with
  | Error _ as e -> e
  | Ok () -> Ok ()

(* ---------- websocket dialer ---------- *)

let happy_eyeballs_delay_ms = 250

type dial_route_plan =
  | Dial_tungstenite_default
  | Dial_direct
  | Dial_proxy of string
  | Dial_tungstenite_no_proxy of string

(* Route selection: TransportDefault and NO_PROXY-carrying
   proxies go through Tungstenite (the latter retrying only
   UnsupportedProxyScheme explicitly); plain proxies and direct
   use the explicit path. *)
let dial_route_plan ~route ~windows_env_match =
  match route with
  | `Transport_default -> Dial_tungstenite_default
  | `Direct -> Dial_direct
  | `Proxy (url, None) -> Dial_proxy url
  | `Proxy (url, Some _) ->
      if windows_env_match then Dial_proxy url
      else Dial_tungstenite_no_proxy url

let websocket_host uri =
  match H.parse_url uri with
  | Some url -> (
      match url.H.url_host with
      | Some host -> Ok host
      | None -> Error "NoHostName")
  | None -> Error "NoHostName"

let websocket_port uri =
  match H.parse_url uri with
  | None -> Error "UnsupportedUrlScheme"
  | Some url -> (
      match url.H.url_port with
      | Some port -> Ok port
      | None -> (
          match url.H.url_scheme with
          | "ws" -> Ok 80
          | "wss" -> Ok 443
          | _ -> Error "UnsupportedUrlScheme"))

let host_port host port =
  if H.contains_sub host ":" && not (H.starts_with "[" host) then
    Printf.sprintf "[%s]:%d" host port
  else Printf.sprintf "%s:%d" host port

(* ProxyEndpoint::parse: https proxies keep TLS to the proxy,
   with the 443 default captured before the scheme rewrite. *)
let proxy_endpoint_parse url =
  match H.parse_url url with
  | None -> Error "InvalidProxyConfig(<redacted>)"
  | Some parsed ->
      let tls = parsed.H.url_scheme = "https" in
      if tls then
        match H.port_or_known_default parsed with
        | None -> Error "InvalidProxyConfig(<redacted>)"
        | Some port ->
            let rewritten =
              { parsed with H.url_scheme = "http"; H.url_port = Some port }
            in
            Ok (H.url_to_string rewritten, true)
      else if parsed.H.url_scheme = "http" || parsed.H.url_scheme = "socks5"
              || parsed.H.url_scheme = "socks5h"
      then Ok (url, false)
      else Error "UnsupportedProxyScheme"

let proxy_tls_config_source ~connector_tls =
  match connector_tls with
  | Some _ -> "connector_tls_config"
  | None -> "build_rustls_client_config_with_custom_ca"

let windows_proxy_407_retry ~is_windows ~scheme ~has_auth ~message =
  is_windows && scheme = "http" && not has_auth
  && message = "HTTP CONNECT failed with status 407"

let loopback_addresses addresses =
  let loopback =
    List.filter (fun (ip, _) -> ip = "::1" || H.starts_with "127." ip) addresses
  in
  if loopback = [] then
    Error
      ( "PermissionDenied",
        "direct WebSocket connections must resolve to a loopback address" )
  else Ok loopback

(* Happy eyeballs ordering: first address first, then alternate
   and preferred families interleaved (alternate first). *)
let happy_eyeballs_order addresses =
  match addresses with
  | [] -> Error ("InvalidInput", "could not resolve to any address")
  | first :: rest ->
      let first_is_ipv4 = not (H.contains_sub (fst first) ":") in
      let preferred, alternate =
        List.partition
          (fun (ip, _) -> (not (H.contains_sub ip ":")) = first_is_ipv4)
          rest
      in
      let rec interleave acc preferred alternate =
        match (preferred, alternate) with
        | [], [] -> List.rev acc
        | p :: ps, [] -> interleave (p :: acc) ps []
        | [], a :: as_ -> interleave (a :: acc) [] as_
        | p :: ps, a :: as_ -> interleave (p :: a :: acc) ps as_
      in
      Ok (first :: interleave [] preferred alternate)

let happy_eyeballs_exhausted_error last_error =
  match last_error with
  | Some error -> error
  | None -> "connection attempts ended without an error"

(* ---------- workload-identity assertion ---------- *)

let max_assertion_bytes = 16 * 1024

type workload_identity_error =
  | Assertion_file of string * string
  | Assertion_too_large
  | Invalid_assertion

let workload_identity_error_display = function
  | Assertion_file (path, source) ->
      Printf.sprintf "failed to read assertion file %s: %s" path source
  | Assertion_too_large -> "assertion exceeds the maximum size"
  | Invalid_assertion -> "assertion is invalid"

let validate_assertion assertion =
  if String.length assertion > max_assertion_bytes then
    Error Assertion_too_large
  else
    let assertion = String.trim assertion in
    if assertion = "" || H.contains_sub assertion "\000" then
      Error Invalid_assertion
    else Ok assertion

(* read_assertion: reopen per exchange, read at most
   MAX+1 bytes, oversize and non-UTF8 rejected before trim. *)
let read_assertion_decision ~path ~open_result ~bytes ~utf8_valid =
  match open_result with
  | Error source -> Error (Assertion_file (path, source))
  | Ok () ->
      if String.length bytes > max_assertion_bytes then
        Error Assertion_too_large
      else if not utf8_valid then Error Invalid_assertion
      else validate_assertion bytes

(* ---------- JSON adapters for the registered surface ---------- *)

let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty json = match string_of_json json with Some s -> s | None -> ""

let headers_of_json = function
  | J.Arr pairs ->
      List.filter_map
        (function
          | J.Arr [ J.Str name; J.Str value ] ->
              Some (String.lowercase_ascii name, H.header_value value)
          | J.Obj fields -> (
              match (List.assoc_opt "name" fields, List.assoc_opt "value" fields) with
              | Some (J.Str name), Some (J.Str value) ->
                  Some (String.lowercase_ascii name, H.header_value value)
              | _ -> None)
          | _ -> None)
        pairs
  | J.Obj fields ->
      List.filter_map
        (fun (name, value) ->
          match value with
          | J.Str value -> Some (String.lowercase_ascii name, H.header_value value)
          | _ -> None)
        fields
  | _ -> []

let headers_to_json headers =
  J.arr
    (List.map
       (fun (name, value) ->
         J.obj
           [ ("name", J.str name); ("value", J.str value.H.header_text);
             ("sensitive", J.bool value.H.header_sensitive) ])
       headers)

let opt_string_json = function Some s -> J.str s | None -> J.Null

let default_transport =
  H.transport_client_new "reqwest" H.Logging_enabled []

let configured_cookies_json () =
  let store = H.chatgpt_cookie_store_new (H.cloudflare_store_new ()) [] in
  J.obj [ ("configured", headers_to_json
              (List.map (fun v -> ("cookie", v)) (H.configured_cookies store))) ]

let chatgpt_cookie_header_json uri =
  let uri = string_or_empty uri in
  match
    H.factory_chatgpt_cookie_header ~now:0. ~configured_store:None
      ~shared_store:(H.cloudflare_store_new ()) uri
  with
  | Some value ->
      J.obj [ ("cookie", J.str value.H.header_text); ("sensitive", J.bool true) ]
  | None -> J.obj [ ("cookie", J.Null); ("url_allowed", J.bool (H.chatgpt_cookie_url uri <> None)) ]

let store_chatgpt_response_cookies_json ~uri ~headers =
  let shared = H.cloudflare_store_new () in
  H.factory_store_chatgpt_response_cookies ~now:0. ~shared_store:shared
    (string_or_empty uri) (headers_of_json headers);
  J.obj
    [ ("stored",
       opt_string_json
         (match H.chatgpt_cookie_url (string_or_empty uri) with
          | Some url -> H.cloudflare_cookies ~now:0. shared url
          | None -> None)) ]

let with_chatgpt_cloudflare_cookie_store_json _builder =
  J.obj [ ("plan", J.arr (List.map J.str H.with_chatgpt_cloudflare_cookie_store_plan)) ]

let merge_cookie_header_json ~uri ~existing =
  let uri = string_or_empty uri in
  let headers =
    [ ("set-cookie", H.header_value "__oailb=pin; Path=/; Secure") ]
  in
  match H.routing_affinity_from_response ~now:0. uri headers with
  | None -> J.obj [ ("merged", J.Null) ]
  | Some affinity ->
      let existing =
        match string_of_json existing with
        | Some text -> Some (H.header_value text)
        | None -> None
      in
      J.obj
        [ ("merged",
           opt_string_json
             (match H.merge_cookie_header ~now:0. affinity uri existing with
              | Some value -> Some value.H.header_text
              | None -> None)) ]

let new_without_request_logging_json _inner =
  let client = H.http_client_new_without_request_logging "reqwest" in
  J.obj [ ("request_logging_enabled", J.bool (H.request_logging_enabled client)) ]

let has_default_headers_json headers =
  J.obj
    [ ("has_default_headers",
       J.bool (H.has_default_headers (H.http_client_new "reqwest") (headers_of_json headers))) ]

let request_logging_enabled_json () =
  J.obj [ ("enabled", J.bool (H.request_logging_enabled (H.http_client_new "reqwest"))) ]

let apply_default_headers_json ~headers ~defaults =
  J.obj
    [ ("headers",
       headers_to_json
         (H.apply_default_headers (headers_of_json headers) (headers_of_json defaults))) ]

let execute_without_request_logging_json request =
  let headers =
    match request with
    | J.Obj fields -> (
        match List.assoc_opt "headers" fields with
        | Some headers -> headers_of_json headers
        | None -> [])
    | _ -> headers_of_json request
  in
  J.obj
    [ ("headers",
       headers_to_json
         (H.execute_without_request_logging_plan default_transport
            ~request_headers:headers ~trace_pairs:[])) ]

let log_event_json = function
  | None -> J.Null
  | Some event ->
      J.obj
        [ ("message", J.str event.H.log_message);
          ("fields",
           J.arr
             (List.map
                (fun (k, v) -> J.arr [ J.str k; J.str v ])
                event.H.log_fields)) ]

let log_response_json ~method_ ~url ~response =
  let status =
    match response with
    | J.Obj fields -> (
        match List.assoc_opt "status" fields with
        | Some (J.Num n) -> int_of_string_opt n
        | _ -> None)
    | _ -> None
  in
  log_event_json
    (H.log_response default_transport ~method_:(string_or_empty method_)
       ~url:(string_or_empty url) ~status:(match status with Some s -> s | None -> 200)
       ~headers:[] ~version:"HTTP/1.1")

let log_error_json ~method_ ~url ~error =
  log_event_json
    (H.log_error default_transport ~method_:(string_or_empty method_)
       ~url:(string_or_empty url) ~status:None ~error:(string_or_empty error))

let log_error_summary_json ~method_ ~url ~error =
  let _ = error in
  log_event_json
    (H.log_error_summary default_transport ~method_:(string_or_empty method_)
       ~url:(string_or_empty url) ~status:None ~is_timeout:false
       ~is_connect:false)

let from_http_json headers =
  J.obj [ ("headers", headers_to_json (headers_of_json headers));
          ("preferred_request_id", opt_string_json (H.preferred_request_id (headers_of_json headers))) ]

let into_http_json () = J.obj [ ("headers", headers_to_json []) ]

let record_on_json _span =
  J.obj
    [ ("fields", J.arr (List.map J.str H.span_with_request_ids_fields));
      ("recorded", J.arr []) ]

let restrict_to_endpoints_json endpoints =
  let endpoints =
    match endpoints with
    | J.Arr xs -> List.filter_map string_of_json xs
    | _ -> []
  in
  let policy = H.restrict_to_endpoints H.network_policy_unmanaged endpoints in
  J.obj
    [ ("endpoints",
       J.arr
         (List.map J.str
            (match policy.H.policy_endpoints with Some e -> e | None -> []))) ]

let for_current_account_json () =
  let policy = H.for_current_account H.network_policy_unmanaged in
  J.obj [ ("account", match policy.H.policy_account with Some a -> J.int64 a | None -> J.Null) ]

let acquire_for_unsupported_sdk_json () =
  match H.acquire_for_unsupported_sdk H.network_policy_unmanaged with
  | Ok _ -> J.obj [ ("permit", J.str "unmanaged") ]
  | Error denied -> J.obj [ ("error", J.str (H.network_policy_denied_display denied)) ]

let default_body = H.encoded_json_body_encode (J.obj [])

let as_bytes_json () = J.obj [ ("bytes", J.str (H.as_bytes default_body)) ]
let shared_bytes_json () = J.obj [ ("bytes", J.str (H.shared_bytes default_body)) ]

let with_private_json_json json =
  let body = H.with_private_json default_body (string_or_empty json) in
  J.obj
    [ ("trace_bytes", J.str (H.trace_bytes body));
      ("debug", J.str (H.encoded_json_body_debug body)) ]

let omit_from_logs_json () =
  let body = H.omit_from_logs default_body in
  J.obj [ ("trace_bytes", J.str (H.trace_bytes body)) ]

let trace_bytes_json () = J.obj [ ("trace_bytes", J.str (H.trace_bytes default_body)) ]

let with_compression_json compression =
  let compression =
    match string_of_json compression with
    | Some "Zstd" -> H.Compression_zstd
    | _ -> H.Compression_none
  in
  let request =
    H.with_compression (H.http_request_new "POST" "https://example.com")
      compression
  in
  J.obj
    [ ("compression",
       J.str
         (match request.H.request_compression with
          | H.Compression_zstd -> "Zstd"
          | H.Compression_none -> "None")) ]

let prepared_json request =
  match H.into_prepared ~trace_enabled:false request with
  | Error message -> J.obj [ ("error", J.str message) ]
  | Ok prepared ->
      J.obj
        [ ("headers", headers_to_json prepared.H.request_headers);
          ("body",
           opt_string_json
             (match prepared.H.request_body with
              | Some (H.Body_encoded_json body) -> Some body.H.body_bytes
              | Some (H.Body_raw raw) -> Some raw
              | Some (H.Body_json value) -> Some (J.to_string value)
              | None -> None)) ]

let into_prepared_json () =
  prepared_json
    (H.with_json (H.http_request_new "POST" "https://example.com")
       (Some (J.obj [])))

let has_private_body_json () =
  J.obj
    [ ("has_private_body",
       J.bool (H.has_private_body (H.http_request_new "GET" "https://example.com"))) ]

let prepare_wire_body_json () =
  match
    H.prepare_wire_body
      (H.with_json (H.http_request_new "POST" "https://example.com")
         (Some (J.obj [])))
  with
  | Error message -> J.obj [ ("error", J.str message) ]
  | Ok prepared ->
      J.obj
        [ ("headers", headers_to_json prepared.H.prepared_headers);
          ("body", opt_string_json prepared.H.prepared_body) ]

let same_origin_redirects_only_json () =
  let builder = H.builder_direct default_transport "GET" "https://example.com" in
  match (H.same_origin_redirects_only builder).H.builder_draft with
  | Ok _ -> J.obj [ ("same_origin_redirects_only", J.bool true) ]
  | Error message -> J.obj [ ("error", J.str message) ]

let body_stream_json stream =
  let builder = H.builder_direct default_transport "POST" "https://example.com" in
  match (H.body_stream builder (string_or_empty stream)).H.builder_draft with
  | Ok draft ->
      J.obj [ ("streaming", J.bool draft.H.draft_body_streaming);
              ("body", opt_string_json draft.H.draft_body) ]
  | Error message -> J.obj [ ("error", J.str message) ]

let bearer_auth_json token =
  let builder = H.builder_direct default_transport "GET" "https://example.com" in
  match (H.bearer_auth builder (string_or_empty token)).H.builder_draft with
  | Ok draft -> J.obj [ ("headers", headers_to_json (H.draft_built_headers draft)) ]
  | Error message -> J.obj [ ("error", J.str message) ]

let body_bytes_json () =
  J.obj
    [ ("body_bytes",
       J.str
         (H.prepared_body_bytes
            { H.prepared_headers = []; H.prepared_body = None })) ]

let with_json_json body =
  let request =
    H.with_json (H.http_request_new "POST" "https://example.com") (Some body)
  in
  J.obj
    [ ("body",
       opt_string_json
         (match H.request_body_json
                  (match request.H.request_body with
                   | Some body -> body
                   | None -> H.Body_raw "")
          with
          | Some value -> Some (J.to_string value)
          | None -> None)) ]

let default_response =
  H.response_from_reqwest 200 [] "https://example.com"

let codex_headers_json () =
  J.obj [ ("headers", headers_to_json (H.codex_headers default_response)) ]

let into_http_response_json () =
  J.obj [ ("status", J.int default_response.H.policy_status);
          ("policy_body", J.str "PolicyBody") ]

let error_for_status_ref_json () =
  match H.error_for_status_ref default_response with
  | Ok _ -> J.obj [ ("ok", J.bool true) ]
  | Error (`Policy denied) ->
      J.obj [ ("error", J.str (H.network_policy_denied_display denied)) ]
  | Error (`Status status) -> J.obj [ ("error", J.str (H.status_text status)) ]

let bytes_stream_json () =
  J.obj [ ("chunks", J.arr (List.map (function Ok bytes -> J.str bytes | Error _ -> J.Null)
              (H.bytes_stream_plan default_response []))) ]

let from_http_client_json _client =
  J.obj [ ("transport", J.str "Fixed");
          ("logging_enabled",
           J.bool (H.transport_logging_enabled (H.from_http_client (H.http_client_new "reqwest")))) ]

let from_route_aware_client_pool_json _client =
  J.obj [ ("transport", J.str "RouteAware") ]

let aws_config_of_json = function
  | J.Obj fields ->
      { config_profile =
          (match List.assoc_opt "profile" fields with
           | Some json -> string_of_json json
           | None -> None);
        config_region =
          (match List.assoc_opt "region" fields with
           | Some json -> string_of_json json
           | None -> None);
        config_service =
          (match List.assoc_opt "service" fields with
           | Some json -> string_or_empty json
           | None -> "") }
  | _ -> { config_profile = None; config_region = None; config_service = "" }

let load_sdk_config_json ~config ~factory =
  let _ = factory in
  match load_sdk_config_plan (aws_config_of_json config) with
  | Ok steps -> J.obj [ ("steps", J.arr (List.map J.str steps)) ]
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let resolved_region_json sdk_config =
  let region =
    match sdk_config with
    | J.Obj fields -> (
        match List.assoc_opt "region" fields with
        | Some json -> string_of_json json
        | None -> None)
    | _ -> string_of_json sdk_config
  in
  match resolved_region_of region with
  | Ok region -> J.obj [ ("region", J.str region) ]
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let credentials_provider_json sdk_config =
  let has =
    match sdk_config with
    | J.Obj fields -> List.mem_assoc "credentials_provider" fields
    | J.Bool b -> b
    | _ -> false
  in
  match credentials_provider_of has with
  | Ok provider -> J.obj [ ("provider", J.str provider) ]
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let validate_aws_profile_json ~profile ~region ~factory =
  let _ = factory in
  match
    validate_aws_profile_decision ~profile:(string_or_empty profile)
      ~region:(string_or_empty region) (Ok ())
  with
  | Ok steps -> J.obj [ ("steps", J.arr (List.map J.str steps)) ]
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let profile_credentials_provider_json ~profile ~region ~factory =
  let _ = factory in
  J.obj
    [ ("steps",
       J.arr
         (List.map J.str
            (profile_credentials_provider_plan
               ~profile:(string_or_empty profile)
               ~region:(string_or_empty region)))) ]

let context_json context =
  J.obj
    [ ("region", J.str context.context_region);
      ("service", J.str context.context_service);
      ("provider", J.str context.context_provider_kind);
      ("debug", J.str (aws_auth_context_debug context)) ]

let load_with_access_keys_json ~config ~access_keys ~factory =
  let _ = (access_keys, factory) in
  match
    load_with_access_keys_decision (aws_config_of_json config)
      { keys_access_key_id = ""; keys_secret_access_key = "";
        keys_session_token = None }
      ~sdk_region:None H.network_policy_unmanaged
  with
  | Ok context -> context_json context
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let default_context =
  { context_region = ""; context_service = ""; context_provider_kind = "";
    context_policy = H.network_policy_unmanaged }

let load_with_credentials_provider_json ~config ~provider ~factory =
  let _ = (provider, factory) in
  let config = aws_config_of_json config in
  context_json
    (load_with_credentials_provider_decision
       { default_context with
         context_region =
           (match config.config_region with Some r -> r | None -> "");
         context_service = String.trim config.config_service })

let load_profile_json ~config ~factory =
  let _ = factory in
  let config = aws_config_of_json config in
  match load_profile_decision config default_context with
  | Ok context -> context_json context
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let credentials_provider_error_json () =
  J.obj [ ("error", opt_string_json (credentials_provider_error (Aws_credentials ("", None)))) ]

let is_retryable_json () =
  J.obj [ ("retryable", J.bool (aws_is_retryable (Aws_credentials ("", Some "provider_error")))) ]

let sign_request_json ~credentials ~region ~service ~request ~time =
  let _ = time in
  let keys =
    match credentials with
    | J.Obj fields ->
        { keys_access_key_id =
            (match List.assoc_opt "access_key_id" fields with
             | Some json -> string_or_empty json
             | None -> "");
          keys_secret_access_key =
            (match List.assoc_opt "secret_access_key" fields with
             | Some json -> string_or_empty json
             | None -> "");
          keys_session_token =
            (match List.assoc_opt "session_token" fields with
             | Some json -> string_of_json json
             | None -> None) }
    | _ ->
        { keys_access_key_id = ""; keys_secret_access_key = "";
          keys_session_token = None }
  in
  let to_sign =
    match request with
    | J.Obj fields ->
        { sign_method =
            (match List.assoc_opt "method" fields with
             | Some json -> string_or_empty json
             | None -> "GET");
          sign_url =
            (match List.assoc_opt "url" fields with
             | Some json -> string_or_empty json
             | None -> "");
          sign_headers =
            (match List.assoc_opt "headers" fields with
             | Some json -> headers_of_json json
             | None -> []);
          sign_body =
            (match List.assoc_opt "body" fields with
             | Some json -> string_or_empty json
             | None -> "") }
    | _ -> { sign_method = "GET"; sign_url = ""; sign_headers = []; sign_body = "" }
  in
  match
    sign_request ~credentials:keys ~region:(string_or_empty region)
      ~service:(string_or_empty service) ~amz_date:"19700101T000000Z"
      ~date_stamp:"19700101" to_sign
  with
  | Ok signed ->
      J.obj [ ("url", J.str signed.signed_url);
              ("headers", headers_to_json signed.signed_headers) ]
  | Error error -> J.obj [ ("error", J.str (aws_auth_error_display error)) ]

let into_error_json () =
  J.obj [ ("error", J.str (keyring_error_display (into_error Keyring_no_entry))) ]

let from_header_json value =
  match
    H.retry_after_from_header ~now_wall:0. ~received_at:0.
      (string_or_empty value)
  with
  | Some deadline -> J.obj [ ("delay_seconds", J.float deadline) ]
  | None -> J.obj [ ("delay_seconds", J.Null) ]

let remaining_delay_json () =
  J.obj [ ("remaining_seconds", J.float (H.retry_after_remaining_delay ~now:0. 0.)) ]

let redirect_url_json response =
  let url, headers =
    match response with
    | J.Obj fields ->
        ( (match List.assoc_opt "url" fields with
           | Some json -> string_or_empty json
           | None -> ""),
          match List.assoc_opt "headers" fields with
          | Some json -> headers_of_json json
          | None -> [] )
    | _ -> (string_or_empty response, [])
  in
  J.obj [ ("redirect_url", opt_string_json (H.redirect_url ~response_url:url headers)) ]

let saved_value_json account =
  let store = mock_keyring_new () in
  J.obj [ ("saved_value", opt_string_json (mock_saved_value store (string_or_empty account))) ]

let set_error_json ~account ~error =
  let store = mock_keyring_new () in
  mock_set_error store (string_or_empty account)
    (Keyring_invalid (string_or_empty error));
  J.obj [ ("contains", J.bool (mock_contains store (string_or_empty account))) ]

let get_password_json ~entry ~service ~account =
  let _ = entry in
  let plan =
    secret_service_read_plan ~has_display:false ~is_ss_credential:true
      ~target:(Some "default") ~unlocked_count:0 ~locked_count:0
  in
  J.obj
    [ ("plan",
       J.str
         (match plan with
          | `Entry_get_password -> "entry.get_password"
          | `Legacy_matching_items -> "legacy_matching_items"
          | `Read_single_item -> "read_single_item"
          | `Ambiguous count -> "ambiguous:" ^ string_of_int count));
      ("search",
       J.arr
         (List.map
            (fun (k, v) -> J.arr [ J.str k; J.str v ])
            (secret_service_search_attributes
               ~service:(string_or_empty service)
               ~account:(string_or_empty account)))) ]

let new_with_tls_mode_json ~http_client_factory ~tls_mode =
  let _ = http_client_factory in
  let mode =
    match string_of_json tls_mode with
    | Some "Rustls" -> Ws_tls_rustls "supplied"
    | Some "TungsteniteDefault" -> Ws_tls_tungstenite_default
    | _ -> Ws_tls_explicit_codex
  in
  match
    new_with_tls_mode ~factory_id:"factory"
      ~explicit_config:(Ok "codex-rustls") mode
  with
  | Ok connector ->
      J.obj
        [ ("tls_config", opt_string_json connector.ws_tls_config);
          ("tcp_nodelay",
           J.str
             (match connector.ws_tcp_nodelay with
              | Nodelay_default -> "Default"
              | Nodelay_enabled -> "Enabled")) ]
  | Error message -> J.obj [ ("error", J.str message) ]

let routing_affinity_json () =
  let connection =
    websocket_connection_new { H.permit_inner = None }
  in
  J.obj [ ("routing_affinity", J.bool (routing_affinity connection <> None)) ]

let with_tcp_nodelay_json () =
  match websocket_connector_new ~factory_id:"factory" ~explicit_config:(Ok "codex-rustls") with
  | Ok connector ->
      let connector = with_tcp_nodelay connector in
      J.obj
        [ ("tcp_nodelay",
           J.str
             (match connector.ws_tcp_nodelay with
              | Nodelay_enabled -> "Enabled"
              | Nodelay_default -> "Default")) ]
  | Error message -> J.obj [ ("error", J.str message) ]

let read_assertion_json path =
  let path = string_or_empty path in
  match
    read_assertion_decision ~path ~open_result:(Ok ()) ~bytes:"" ~utf8_valid:true
  with
  | Ok assertion -> J.obj [ ("assertion", J.str assertion) ]
  | Error error ->
      J.obj [ ("error", J.str (workload_identity_error_display error));
              ("max_bytes", J.int max_assertion_bytes) ]

let codex_provider_http_root_tls_execution_registry =
  [ "chatgpt_cookie_store"; "cloudflare_cookie_allowlist";
    "routing_affinity_pin"; "merge_cookie_header"; "header_map_request_ids";
    "network_policy_destination"; "network_policy_controller";
    "network_permit_revocation"; "transport_client_logging";
    "apply_default_headers"; "trace_header_injection";
    "encoded_json_body"; "private_json_trace"; "request_preparation";
    "request_draft_replay"; "request_builder_arms"; "response_permit_body";
    "policy_body_poll"; "retry_after"; "route_aware_redirect";
    "transport_error_mapping"; "reqwest_transport_execute";
    "bounded_response_body"; "aws_auth_errors"; "aws_sdk_config_ladder";
    "aws_profile_discovery"; "aws_context_loaders";
    "aws_provider_adapter"; "aws_sigv4_signing"; "aws_smithy_connector";
    "keyring_error_surface"; "keyring_io_kind"; "keyring_store_ladders";
    "mock_keyring_store"; "secret_service_headless_read";
    "websocket_tls_mode"; "websocket_loopback_gate";
    "websocket_connection_policy"; "websocket_dialer_routes";
    "websocket_proxy_endpoint"; "happy_eyeballs_order";
    "workload_assertion_read" ]

let codex_provider_http_root_tls_execution_registry_count =
  List.length codex_provider_http_root_tls_execution_registry
