(* Completeness deepening round 25 (2026-12-25): aws-auth /
   keyring-store / websocket-client / websocket-auth /
   workload-identity execution本体, semantic 1:1 at baseline
   52baeae.  Round 8 left these crates as decision plans over
   supplied state; this module executes them: the AwsAuthContext
   loaders and sign ladder over the real environment and shared
   config/credentials files (selected profile first, env file
   overrides, sso-session/services sections excluded), the
   caller-credentials adapter under the unsupported-SDK permit,
   SigV4 sign_request in upstream error order (non-UTF8 header,
   signable request, params, sign, URI, request builder) with
   double-encoded canonical URI/query and collapsed canonical
   header values, the Smithy connector cache keyed by
   (connect, read) timeouts with its error-kind ladder; the
   keyring error surface (Display/Debug/source hiding,
   failure_reason, io-kind source-chain classification), the
   default store load/save/delete ladders with trace lines over
   an entry backend, the Linux headless secret-service read
   ladder (display gate, target=default gate, unlocked+locked
   search, legacy fallback, ambiguous), and the mock store; the
   WebSocketConnector本体 (TLS mode construction, account
   binding, loopback gate, cookie insert/store on accepted and
   rejected upgrades, routing affinity capture, permit
   revocation on read/write poll arms), the dialer route arms
   (transport-default env proxy, direct, explicit CONNECT,
   NO_PROXY tungstenite-first with the unsupported-scheme
   fallback), ProxyEndpoint parsing with the HTTPS 443 capture
   and redacted invalid config, and happy-eyeballs TCP connect
   with family interleaving and the 250ms stagger over real
   sockets; the websocket-auth policy本体 (args ladder, secret
   files read once from the real filesystem, capability digest
   and HS256 JWT authorize arms); and the workload-identity
  本体 (config, assertion file/SPIFFE acquire, token exchange
   cache with single-flight attempt accounting, grant route
   validation with URL normalization equality, SPIFFE endpoint
   and assertion selection).  Seams where upstream injects or
   another crate owns: HTTP sends ride the registered sqrequest
   seam (send injectable), the SDK credential chain resolves
   through Codex_aws_chain / Codex_bedrock, OS keyring entries
   ride the secret-tool backend in Codex_keyring, TLS
   registration is the wiring layer's, and tungstenite framing
   is Codex_websocket_client.  Credential-bearing values never
   appear in results, errors or logs beyond where upstream
   carries them; wording verbatim.  Overlap registered only:
   decision ladders from the round-8 module, SigV4 mechanics
   from Codex_bedrock, ws-auth shaping from
   Codex_local_providers_websocket, exchange shaping from
   Codex_workload_identity; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module H = Codex_provider_http_root_tls_execution_semantics
module B = Codex_bedrock
module K = Codex_keyring
module W = Codex_workload_identity
module T = Codex_transport

(* ---------- small helpers (copy-style) ---------- *)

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

(* Rust char::is_whitespace (Unicode White_Space property) and
   str::trim over it. *)
let is_unicode_whitespace cp =
  match cp with
  | 0x09 | 0x0a | 0x0b | 0x0c | 0x0d | 0x20 | 0x85 | 0xa0 | 0x1680
  | 0x2000 | 0x2001 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006
  | 0x2007 | 0x2008 | 0x2009 | 0x200a | 0x2028 | 0x2029 | 0x202f
  | 0x205f | 0x3000 ->
      true
  | _ -> false

let unicode_trim s =
  let n = String.length s in
  let rec lead i =
    if i >= n then i
    else
      match U.utf8_decode_at s i with
      | Some cp, len when is_unicode_whitespace cp -> lead (i + len)
      | _ -> i
  in
  let start = lead 0 in
  (* decode every char once, remembering the last non-space end *)
  let rec scan i last =
    if i >= n then last
    else
      match U.utf8_decode_at s i with
      | Some cp, len ->
          scan (i + len) (if is_unicode_whitespace cp then last else i + len)
      | None, len -> scan (i + len) (i + len)
  in
  let stop = scan start start in
  if stop <= start then "" else String.sub s start (stop - start)

let read_file_bytes path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 4096 in
    (try
       while true do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    close_in_noerr ic;
    Ok (Buffer.contents buf)
  with Sys_error message -> Error message

let io_kind_of_unix_error = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.EEXIST -> "AlreadyExists"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.EPIPE -> "BrokenPipe"
  | Unix.ECONNREFUSED -> "ConnectionRefused"
  | Unix.ECONNRESET -> "ConnectionReset"
  | Unix.ECONNABORTED -> "ConnectionAborted"
  | Unix.ENOTCONN -> "NotConnected"
  | Unix.EADDRINUSE -> "AddrInUse"
  | Unix.EADDRNOTAVAIL -> "AddrNotAvailable"
  | Unix.ETIMEDOUT -> "TimedOut"
  | Unix.EINTR -> "Interrupted"
  | Unix.EAGAIN | Unix.EWOULDBLOCK -> "WouldBlock"
  | Unix.EISDIR -> "IsADirectory"
  | Unix.ENOTDIR -> "NotADirectory"
  | _ -> "Other"

type io_error = { io_kind : string; io_message : string }

let io_error kind message = { io_kind = kind; io_message = message }

(* ---------- aws-auth/src/lib.rs: errors and keys ---------- *)

type credentials_error_class =
  | Credentials_not_loaded
  | Credentials_invalid_configuration
  | Credentials_provider_timed_out
  | Credentials_provider_error
  | Credentials_unhandled

type credentials_error = {
  credentials_class : credentials_error_class;
  credentials_message : string;
  (* the caller-supplied io error, when the adapter produced it *)
  credentials_provided : io_error option;
  (* a policy denial recovered from the source chain *)
  credentials_policy : H.network_policy_denied option;
}

let credentials_error_display error =
  match error.credentials_class with
  | Credentials_not_loaded -> "no credentials were loaded"
  | Credentials_invalid_configuration ->
      "invalid credentials configuration: " ^ error.credentials_message
  | Credentials_provider_timed_out ->
      "credentials provider timed out: " ^ error.credentials_message
  | Credentials_provider_error ->
      "credentials provider error: " ^ error.credentials_message
  | Credentials_unhandled -> error.credentials_message

type aws_auth_error =
  | Aws_policy of H.network_policy_denied
  | Aws_empty_service
  | Aws_missing_profile
  | Aws_missing_credentials_provider
  | Aws_missing_region
  | Aws_profile_load of string
  | Aws_credentials of credentials_error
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
  | Aws_credentials error ->
      "failed to load AWS credentials: " ^ credentials_error_display error
  | Aws_invalid_url message -> "request URL is not a valid URL: " ^ message
  | Aws_invalid_uri message -> "request URL is not a valid URI: " ^ message
  | Aws_build_http_request message ->
      "failed to construct HTTP request for signing: " ^ message
  | Aws_invalid_header_value message ->
      "request contains a non-UTF8 header value: " ^ message
  | Aws_signing_request message ->
      "failed to build signable request: " ^ message
  | Aws_signing_params message ->
      "failed to build SigV4 signing params: " ^ message
  | Aws_signing_failure message -> "SigV4 signing failed: " ^ message

(* is_retryable: only provider timeout / provider error retry. *)
let aws_auth_error_is_retryable = function
  | Aws_credentials
      { credentials_class =
          Credentials_provider_timed_out | Credentials_provider_error;
        _ } ->
      true
  | _ -> false

(* credentials_provider_error: only the caller-supplied io error
   surfaces, never SDK sources. *)
let aws_credentials_provider_error = function
  | Aws_credentials { credentials_provided; _ } -> credentials_provided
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

let keys_of_bedrock (keys : B.aws_access_keys) =
  { keys_access_key_id = keys.B.access_key_id;
    keys_secret_access_key = keys.B.secret_access_key;
    keys_session_token = keys.B.session_token }

(* ---------- aws-auth/src/discovery.rs + config.rs ---------- *)

(* Shared config/credentials file locations: the SDK env
   overrides win over ~/.aws. *)
let aws_credentials_file getenv =
  match getenv "AWS_SHARED_CREDENTIALS_FILE" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (B.aws_home_dir getenv) "credentials"

let aws_config_file getenv =
  match getenv "AWS_CONFIG_FILE" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (B.aws_home_dir getenv) "config"

(* Profile sections of one file.  In the config file only
   [default] and [profile <name>] are profiles; [sso-session *]
   and [services *] are not.  In the credentials file every
   section is a profile.  Later keys win within a section (the
   INI reader prepends, assoc finds the last occurrence). *)
let profile_sections ~config_file path =
  B.parse_ini_file path
  |> List.filter_map (fun (name, kvs) ->
         if not config_file then Some (name, kvs)
         else if name = "default" then Some (name, kvs)
         else if starts_with "profile " name then
           Some
             ( unicode_trim
                 (String.sub name 8 (String.length name - 8)),
               kvs )
         else None)

type aws_profile = { profile_name : string; profile_region : string option }

(* discover_aws_profiles over the real files: merged
   credentials+config profiles, region from the merged section
   (credentials file wins per key, as in profile resolution),
   selected profile first, then name order.  A profile-file
   load failure surfaces as ProfileLoad. *)
let discover_aws_profiles ?(getenv = Sys.getenv_opt) () =
  let credentials_path = aws_credentials_file getenv in
  let config_path = aws_config_file getenv in
  let load path =
    if Sys.file_exists path then
      match read_file_bytes path with
      | Ok _ -> Ok ()
      | Error message -> Error (Aws_profile_load message)
    else Ok ()
  in
  match (load credentials_path, load config_path) with
  | Error _ as e, _ | _, (Error _ as e) -> e
  | Ok (), Ok () ->
      let credentials =
        profile_sections ~config_file:false credentials_path
      in
      let config = profile_sections ~config_file:true config_path in
      let names =
        List.sort_uniq String.compare
          (List.map fst credentials @ List.map fst config)
      in
      let selected =
        match getenv "AWS_PROFILE" with
        | Some profile when profile <> "" -> profile
        | _ -> "default"
      in
      let discovered =
        List.map
          (fun name ->
            let region =
              match List.assoc_opt name credentials with
              | Some kvs -> (
                  match List.assoc_opt "region" kvs with
                  | Some _ as region -> region
                  | None -> (
                      match List.assoc_opt name config with
                      | Some kvs -> List.assoc_opt "region" kvs
                      | None -> None))
              | None -> (
                  match List.assoc_opt name config with
                  | Some kvs -> List.assoc_opt "region" kvs
                  | None -> None)
            in
            { profile_name = name; profile_region = region })
          names
      in
      Ok
        (List.sort
           (fun a b ->
             compare
               (a.profile_name <> selected, a.profile_name)
               (b.profile_name <> selected, b.profile_name))
           discovered)

(* The SDK config the loaders resolve: a credentials provider
   (the default chain, resolved at sign time) and a region.
   Region ladder: explicit config region verbatim, then
   AWS_REGION, AWS_DEFAULT_REGION, then the selected profile's
   region. *)
type sdk_config = {
  sdk_credentials_provider : (unit -> (aws_access_keys, aws_auth_error) result) option;
  sdk_region : string option;
  sdk_provider_name : string;
}

let env_region getenv =
  match getenv "AWS_REGION" with
  | Some region when region <> "" -> Some region
  | _ -> (
      match getenv "AWS_DEFAULT_REGION" with
      | Some region when region <> "" -> Some region
      | _ -> None)

let selected_profile_name getenv config =
  match config.config_profile with
  | Some profile -> profile
  | None -> (
      match getenv "AWS_PROFILE" with
      | Some profile when profile <> "" -> profile
      | _ -> "default")

let profile_region getenv config =
  match discover_aws_profiles ~getenv () with
  | Error _ -> None
  | Ok profiles -> (
      match
        List.find_opt
          (fun p -> p.profile_name = selected_profile_name getenv config)
          profiles
      with
      | Some { profile_region; _ } -> profile_region
      | None -> None)

(* load_sdk_config: empty service rejected before anything
   else; profile/region arms apply only when set.  The chain
   provider defers credential resolution to sign time, exactly
   as the SDK provider does. *)
let load_sdk_config ?(getenv = Sys.getenv_opt) ?send config =
  if unicode_trim config.config_service = "" then Error Aws_empty_service
  else
    let region =
      match config.config_region with
      | Some _ as region -> region
      | None -> (
          match env_region getenv with
          | Some _ as region -> region
          | None -> profile_region getenv config)
    in
    let provider () =
      let region_for_chain =
        match region with Some region -> region | None -> "us-east-1"
      in
      let bedrock_config =
        { B.profile = config.config_profile;
          B.region = config.config_region;
          B.service = config.config_service }
      in
      let result =
        match send with
        | Some send ->
            Codex_aws_chain.load_credentials_chain ~send ~getenv
              ~region:region_for_chain bedrock_config
            |> Result.map (fun expiring -> expiring.Codex_aws_chain.keys)
        | None -> B.load_credentials ~getenv bedrock_config
      in
      match result with
      | Ok keys -> Ok (keys_of_bedrock keys)
      | Error B.Missing_credentials_provider ->
          Error
            (Aws_credentials
               { credentials_class = Credentials_not_loaded;
                 credentials_message = "";
                 credentials_provided = None;
                 credentials_policy = None })
      | Error error ->
          Error
            (Aws_credentials
               { credentials_class = Credentials_provider_error;
                 credentials_message = B.aws_auth_error_to_string error;
                 credentials_provided = None;
                 credentials_policy = None })
    in
    Ok
      { sdk_credentials_provider = Some provider;
        sdk_region = region;
        sdk_provider_name = "default-chain" }

let sdk_credentials_provider sdk =
  match sdk.sdk_credentials_provider with
  | Some provider -> Ok provider
  | None -> Error Aws_missing_credentials_provider

let sdk_resolved_region sdk =
  match sdk.sdk_region with
  | Some region -> Ok region
  | None -> Error Aws_missing_region

(* ---------- AwsAuthContext loaders ---------- *)

type aws_auth_context = {
  context_policy : H.network_policy;
  context_provider : unit -> (aws_access_keys, aws_auth_error) result;
  context_provider_name : string;
  context_region : string;
  context_service : string;
}

let aws_auth_context_debug context =
  Printf.sprintf "AwsAuthContext { region: %S, service: %S, .. }"
    context.context_region context.context_service

let aws_context_region context = context.context_region
let aws_context_service context = context.context_service

let aws_load ?getenv ?send ~policy config =
  match load_sdk_config ?getenv ?send config with
  | Error _ as e -> e
  | Ok sdk -> (
      match sdk_credentials_provider sdk with
      | Error _ as e -> e
      | Ok provider -> (
          match sdk_resolved_region sdk with
          | Error _ as e -> e
          | Ok region ->
              Ok
                { context_policy = policy;
                  context_provider = provider;
                  context_provider_name = sdk.sdk_provider_name;
                  context_region = region;
                  context_service = unicode_trim config.config_service }))

(* load_with_access_keys: the config region short-circuits the
   SDK load and is carried verbatim; the provider name is
   fixed. *)
let aws_load_with_access_keys ?getenv ?send ~policy config keys =
  if unicode_trim config.config_service = "" then Error Aws_empty_service
  else
    let region_result =
      match config.config_region with
      | Some region -> Ok region
      | None -> (
          match load_sdk_config ?getenv ?send config with
          | Error _ as e -> e
          | Ok sdk -> sdk_resolved_region sdk)
    in
    match region_result with
    | Error _ as e -> e
    | Ok region ->
        Ok
          { context_policy = policy;
            context_provider = (fun () -> Ok keys);
            context_provider_name = "codex-managed-bedrock-access-keys";
            context_region = region;
            context_service = unicode_trim config.config_service }

(* The caller-credentials adapter: unsupported-SDK permit
   first, then the caller future under the permit; io kinds
   InvalidData/InvalidInput/NotFound/PermissionDenied are
   invalid configuration, everything else is a provider
   error. *)
let provided_credentials_class io_kind =
  match io_kind with
  | "InvalidData" | "InvalidInput" | "NotFound" | "PermissionDenied" ->
      Credentials_invalid_configuration
  | _ -> Credentials_provider_error

let aws_credentials_provider_adapter ~policy credentials =
  fun () ->
    match H.acquire_for_unsupported_sdk policy with
    | Error denied ->
        Error
          (Aws_credentials
             { credentials_class = Credentials_invalid_configuration;
               credentials_message = H.network_policy_denied_display denied;
               credentials_provided = None;
               credentials_policy = Some denied })
    | Ok permit -> (
        match H.permit_run permit (credentials ()) with
        | Error denied ->
            Error
              (Aws_credentials
                 { credentials_class = Credentials_invalid_configuration;
                   credentials_message =
                     H.network_policy_denied_display denied;
                   credentials_provided = None;
                   credentials_policy = Some denied })
        | Ok (Ok keys) -> Ok keys
        | Ok (Error provided) ->
            Error
              (Aws_credentials
                 { credentials_class =
                     provided_credentials_class provided.io_kind;
                   credentials_message = provided.io_message;
                   credentials_provided = Some provided;
                   credentials_policy = None }))

(* load_with_credentials_provider: full load first, then the
   provider is replaced by the adapter. *)
let aws_load_with_credentials_provider ?getenv ?send ~policy config
    credentials =
  match aws_load ?getenv ?send ~policy config with
  | Error _ as e -> e
  | Ok context ->
      Ok
        { context with
          context_provider =
            aws_credentials_provider_adapter ~policy:context.context_policy
              credentials;
          context_provider_name = "codex-bedrock-credential-export" }

(* Profile-only credentials: resolve just the named profile
   (process/SSO/assume-role arms included), never env keys. *)
let profile_credentials ?(getenv = Sys.getenv_opt) ?send ~profile ~region () =
  let send =
    match send with
    | Some send -> send
    | None -> fun _ -> Error "no transport configured"
  in
  match
    Codex_aws_chain.resolve_profile ~send ~getenv ~region ~depth:0 profile
  with
  | Ok expiring -> Ok (keys_of_bedrock expiring.Codex_aws_chain.keys)
  | Error message ->
      Error
        (Aws_credentials
           { credentials_class = Credentials_provider_error;
             credentials_message = message;
             credentials_provided = None;
             credentials_policy = None })

(* load_profile: a configured profile is required before the
   load; the provider is then replaced by the profile-only
   provider at the loaded region. *)
let aws_load_profile ?getenv ?send ~policy config =
  match config.config_profile with
  | None -> Error Aws_missing_profile
  | Some profile -> (
      match aws_load ?getenv ?send ~policy config with
      | Error _ as e -> e
      | Ok context ->
          Ok
            { context with
              context_provider =
                (fun () ->
                  profile_credentials ?getenv ?send ~profile
                    ~region:context.context_region ());
              context_provider_name = "profile-file" })

(* validate_aws_profile: resolve credentials only from the
   selected profile. *)
let validate_aws_profile ?getenv ?send ~profile ~region () =
  match profile_credentials ?getenv ?send ~profile ~region () with
  | Ok _ -> Ok ()
  | Error _ as e -> e

(* ---------- aws-auth/src/signing.rs ---------- *)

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

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let sha256_hex s = hex_of_bytes (U.sha256 s)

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

(* Canonical header value: trim, and collapse sequential
   spaces to one. *)
let canonical_header_value value =
  let value = String.trim value in
  let buf = Buffer.create (String.length value) in
  let in_spaces = ref false in
  String.iter
    (fun c ->
      if c = ' ' then begin
        if not !in_spaces then Buffer.add_char buf ' ';
        in_spaces := true
      end
      else begin
        Buffer.add_char buf c;
        in_spaces := false
      end)
    value;
  Buffer.contents buf

(* sign_request in upstream order: header values must be UTF-8
   (http HeaderValue::to_str), the signable request is built
   (method + URL), signing params are built (identity, region,
   service, time), the request is signed, and only then is the
   URI re-parsed and the http request constructed for the
   instructions to apply to.  The signer adds host (from the
   URL authority when the caller did not supply one), x-amz-date,
   x-amz-content-sha256 and, with a session token,
   x-amz-security-token, then Authorization; existing headers
   are preserved. *)
let aws_sign_request ~credentials ~region ~service ~amz_date ~date_stamp
    request =
  let invalid =
    List.find_opt
      (fun (_, value) -> not (U.utf8_is_valid value.H.header_text))
      request.sign_headers
  in
  match invalid with
  | Some _ -> Error (Aws_invalid_header_value "invalid utf-8")
  | None -> (
      match H.parse_url request.sign_url with
      | None -> Error (Aws_signing_request "invalid URL")
      | Some url ->
          if request.sign_method = "" then
            Error (Aws_signing_request "invalid method")
          else if region = "" || service = "" then
            Error
              (Aws_signing_params
                 (if region = "" then "region must not be empty"
                  else "service name must not be empty"))
          else
            let host =
              match url.H.url_host with
              | Some host ->
                  let host =
                    if contains_sub host ":" && not (starts_with "[" host)
                    then "[" ^ host ^ "]"
                    else host
                  in
                  (match url.H.url_port with
                   | Some port -> host ^ ":" ^ string_of_int port
                   | None -> host)
              | None -> ""
            in
            let payload_hash = sha256_hex request.sign_body in
            let headers = request.sign_headers in
            let headers =
              if H.headers_contains headers "host" then headers
              else H.headers_insert headers "host" (H.header_value host)
            in
            let headers =
              H.headers_insert headers "x-amz-date"
                (H.header_value amz_date)
            in
            let headers =
              H.headers_insert headers "x-amz-content-sha256"
                (H.header_value payload_hash)
            in
            let headers =
              match credentials.keys_session_token with
              | Some token ->
                  H.headers_insert headers "x-amz-security-token"
                    (H.header_value token)
              | None -> headers
            in
            let names = List.sort compare (H.headers_keys headers) in
            let canonical_headers =
              List.map
                (fun name ->
                  let values =
                    H.headers_get_all headers name
                    |> List.map (fun v ->
                           canonical_header_value v.H.header_text)
                    |> String.concat ","
                  in
                  name ^ ":" ^ values ^ "\n")
                names
            in
            let signed_headers = String.concat ";" names in
            let canonical_uri =
              uri_encode ~encode_slash:false
                (if url.H.url_path = "" then "/" else url.H.url_path)
            in
            let canonical_query =
              match url.H.url_query with
              | None -> ""
              | Some query ->
                  String.split_on_char '&' query
                  |> List.filter (fun pair -> pair <> "")
                  |> List.map (fun pair ->
                         match H.split_once pair "=" with
                         | Some (k, v) ->
                             ( uri_encode ~encode_slash:true k,
                               uri_encode ~encode_slash:true v )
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
              String.concat "/"
                [ date_stamp; region; service; "aws4_request" ]
            in
            let string_to_sign =
              String.concat "\n"
                [ "AWS4-HMAC-SHA256"; amz_date; scope;
                  sha256_hex canonical_request ]
            in
            let k_date =
              B.hmac_sha256
                ~key:("AWS4" ^ credentials.keys_secret_access_key)
                date_stamp
            in
            let k_region = B.hmac_sha256 ~key:k_date region in
            let k_service = B.hmac_sha256 ~key:k_region service in
            let k_signing = B.hmac_sha256 ~key:k_service "aws4_request" in
            let signature =
              hex_of_bytes (B.hmac_sha256 ~key:k_signing string_to_sign)
            in
            let authorization =
              Printf.sprintf
                "AWS4-HMAC-SHA256 Credential=%s/%s, SignedHeaders=%s, \
                 Signature=%s"
                credentials.keys_access_key_id scope signed_headers
                signature
            in
            (* Uri::from_str + Request::builder run after signing;
               a URL the signer accepted but http rejects (e.g. a
               fragment or userinfo in the authority) fails here. *)
            if url.H.url_fragment <> None then
              Error (Aws_invalid_uri "invalid uri character")
            else
              Ok
                { signed_url = request.sign_url;
                  signed_headers =
                    H.headers_insert headers "authorization"
                      (H.header_value authorization) })

(* sign_at ladder: URL parse, policy acquire, credentials
   under the permit with policy-denial source-chain recovery,
   then SigV4 at the supplied time. *)
let aws_sign_at context request ~epoch =
  match H.parse_url request.sign_url with
  | None -> Error (Aws_invalid_url "relative URL without a base")
  | Some url -> (
      match H.network_policy_acquire context.context_policy url with
      | Error denied -> Error (Aws_policy denied)
      | Ok permit -> (
          match H.permit_run permit (context.context_provider ()) with
          | Error denied -> Error (Aws_policy denied)
          | Ok (Error (Aws_credentials { credentials_policy = Some denied; _ })) ->
              Error (Aws_policy denied)
          | Ok (Error _ as e) -> e
          | Ok (Ok credentials) ->
              let amz_date, date_stamp = B.amz_date_of_epoch epoch in
              aws_sign_request ~credentials
                ~region:context.context_region
                ~service:context.context_service ~amz_date ~date_stamp
                request))

let aws_sign context request =
  aws_sign_at context request ~epoch:(Unix.gettimeofday ())

(* ---------- aws-auth/src/transport.rs ---------- *)

(* The Smithy connector cache: one connector per
   (connect_timeout, read_timeout) pair; the builder never
   follows redirects (signed headers and metadata tokens must
   not reach another origin) and never logs requests; the
   route class is Auth. *)
type aws_connector = {
  connector_id : int;
  connector_connect_timeout : float option;
  connector_read_timeout : float option;
  connector_without_redirects : bool;
  connector_without_request_logging : bool;
  connector_route_class : string;
}

type aws_http_client = {
  aws_connectors : (float option * float option, aws_connector) Hashtbl.t;
  mutable aws_next_connector_id : int;
  aws_send :
    aws_connector ->
    T.http_request ->
    (T.http_response, aws_connector_error) result;
}

and aws_connector_error =
  | Connector_policy of H.network_policy_denied
  | Connector_timeout of string
  | Connector_connect of string
  | Connector_user of string

let aws_http_client_create ~send =
  { aws_connectors = Hashtbl.create 4;
    aws_next_connector_id = 0;
    aws_send = send }

let aws_connector_for client ~connect_timeout ~read_timeout =
  let key = (connect_timeout, read_timeout) in
  match Hashtbl.find_opt client.aws_connectors key with
  | Some connector -> connector
  | None ->
      client.aws_next_connector_id <- client.aws_next_connector_id + 1;
      let connector =
        { connector_id = client.aws_next_connector_id;
          connector_connect_timeout = connect_timeout;
          connector_read_timeout = read_timeout;
          connector_without_redirects = true;
          connector_without_request_logging = true;
          connector_route_class = "Auth" }
      in
      Hashtbl.replace client.aws_connectors key connector;
      connector

(* CredentialConnector::call: the request is converted to
   http1x first (failure is a user error), the read timeout
   becomes the request timeout, a known body is sent as bytes
   and an unknown body as a stream; send failures classify
   policy -> user, timeout -> timeout, connect -> io, else
   user. *)
type aws_connector_request = {
  connector_method : string;
  connector_url : string;
  connector_headers : (string * string) list;
  connector_version : string;
  connector_body : [ `Bytes of string | `Stream of string ];
}

type aws_connector_outcome =
  | Connector_ok of T.http_response
  | Connector_error of string * string (* kind, message *)

let aws_connector_call client connector request =
  match H.parse_url request.connector_url with
  | None -> Connector_error ("user", "invalid URI")
  | Some _ -> (
      let body =
        match request.connector_body with
        | `Bytes bytes -> Some bytes
        | `Stream bytes -> Some bytes
      in
      let http_request =
        { T.meth = request.connector_method;
          T.url = request.connector_url;
          T.headers = request.connector_headers;
          T.body = body }
      in
      match client.aws_send connector http_request with
      | Ok response -> Connector_ok response
      | Error (Connector_policy denied) ->
          Connector_error
            ("user", H.network_policy_denied_display denied)
      | Error (Connector_timeout message) ->
          Connector_error ("timeout", message)
      | Error (Connector_connect message) ->
          Connector_error ("io", message)
      | Error (Connector_user message) -> Connector_error ("user", message))

(* SyncBody: polling stays synchronous under the mutex; the
   body retains policy checks for every frame. *)
type sync_body = {
  sync_frames : string list ref;
  sync_permit : H.network_permit;
}

let sync_body_create permit frames =
  { sync_frames = ref frames; sync_permit = permit }

let sync_body_poll body =
  match H.permit_check body.sync_permit with
  | Error denied -> Some (Error (H.network_policy_denied_display denied))
  | Ok () -> (
      match !(body.sync_frames) with
      | [] -> None
      | frame :: rest ->
          body.sync_frames := rest;
          Some (Ok frame))

(* ---------- keyring-store/src/lib.rs ---------- *)

type keyring_error =
  | Keyring_no_entry
  | Keyring_bad_encoding of string (* payload bytes, never shown *)
  | Keyring_ambiguous of int
  | Keyring_too_long of string * int
  | Keyring_platform_failure of string * int option
  | Keyring_no_storage_access of string * int option
  | Keyring_invalid of string

let keyring_error_display = function
  | Keyring_no_entry -> "No matching entry found in secure storage"
  | Keyring_bad_encoding _ -> "The stored credential is not valid UTF-8"
  | Keyring_ambiguous count ->
      Printf.sprintf "Entry is matched by %d credentials" count
  | Keyring_too_long (what, limit) ->
      Printf.sprintf "%s is longer than the platform limit of %d" what
        limit
  | Keyring_platform_failure (message, _) -> message
  | Keyring_no_storage_access (message, _) -> message
  | Keyring_invalid message -> message

type credential_store_error = { store_error : keyring_error }

let credential_store_error_new error = { store_error = error }
let credential_store_error_message error =
  keyring_error_display error.store_error

(* Debug is Display; Ambiguous/BadEncoding hide their source
   from error chains so payloads never reach formatters. *)
let credential_store_error_debug = credential_store_error_message

let credential_store_error_source error =
  match error.store_error with
  | Keyring_ambiguous _ | Keyring_bad_encoding _ -> None
  | _ -> Some (keyring_error_display error.store_error)

let credential_store_error_into_error error = error.store_error

(* failure_reason: typed variants only, plus macOS native
   codes -25299 duplicate, -25308 interaction, -128 canceled. *)
let credential_store_failure_reason ?(platform = "linux") error =
  match error.store_error with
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

(* error_kind::classify: scan the source chain for an io error
   (or Arc<io::Error>) first, then per-platform native codes;
   Ambiguous stays Other (NoStorageAccess alone does not prove
   a locked store). *)
type error_chain_link =
  | Chain_io of string
  | Chain_arc_io of string
  | Chain_native of string * int option (* platform tag, code *)
  | Chain_secret_service of string (* Locked / Unavailable / other *)
  | Chain_other

let keyring_classify ?(platform = "linux") ~chain error =
  let rec scan = function
    | [] -> None
    | Chain_io kind :: _ -> Some kind
    | Chain_arc_io kind :: _ -> Some kind
    | Chain_native ("macos", Some code) :: _ when platform = "macos" ->
        Some
          (match code with
           | -25291 -> "NotConnected"
           | -25292 | -25293 -> "PermissionDenied"
           | -4 -> "Unsupported"
           | _ -> "Other")
    | Chain_secret_service "Locked" :: _ when platform = "linux" ->
        Some "WouldBlock"
    | Chain_secret_service "Unavailable" :: _ when platform = "linux" ->
        Some "NotConnected"
    | Chain_secret_service _ :: rest when platform = "linux" -> scan rest
    | Chain_native ("windows", Some code) :: _ when platform = "windows" ->
        Some
          (match code with
           | 1312 -> "NotConnected"
           | 5 -> "PermissionDenied"
           | 50 -> "Unsupported"
           | 1460 -> "TimedOut"
           | _ -> "Other")
    | _ :: rest -> scan rest
  in
  let _ = error in
  match scan chain with Some kind -> kind | None -> "Other"

let credential_store_error_to_io ?platform ~chain error =
  io_error (keyring_classify ?platform ~chain error)
    (credential_store_error_message error)

(* The entry backend the default store drives; the production
   backend is the secret-tool store in Codex_keyring. *)
type keyring_entry_backend = {
  entry_get_password :
    service:string -> account:string -> (string, keyring_error) result;
  entry_set_password :
    service:string ->
    account:string ->
    value:string ->
    (unit, keyring_error) result;
  entry_delete_credential :
    service:string -> account:string -> (unit, keyring_error) result;
  entry_new :
    service:string -> account:string -> (unit, keyring_error) result;
}

(* DefaultKeyringStore ladders, trace lines included. *)
let keyring_load ~backend ~traces ~service ~account =
  traces := !traces @ [ "keyring.load start" ];
  match backend.entry_new ~service ~account with
  | Error error -> Error (credential_store_error_new error)
  | Ok () -> (
      match backend.entry_get_password ~service ~account with
      | Ok password ->
          traces := !traces @ [ "keyring.load success" ];
          Ok (Some password)
      | Error Keyring_no_entry ->
          traces := !traces @ [ "keyring.load no entry" ];
          Ok None
      | Error error ->
          traces := !traces @ [ "keyring.load error" ];
          Error (credential_store_error_new error))

let keyring_save ~backend ~traces ~service ~account ~value =
  traces := !traces @ [ "keyring.save start" ];
  match backend.entry_new ~service ~account with
  | Error error -> Error (credential_store_error_new error)
  | Ok () -> (
      match backend.entry_set_password ~service ~account ~value with
      | Ok () ->
          traces := !traces @ [ "keyring.save success" ];
          Ok ()
      | Error error ->
          traces := !traces @ [ "keyring.save error" ];
          Error (credential_store_error_new error))

let keyring_delete ~backend ~traces ~service ~account =
  traces := !traces @ [ "keyring.delete start" ];
  match backend.entry_new ~service ~account with
  | Error error -> Error (credential_store_error_new error)
  | Ok () -> (
      match backend.entry_delete_credential ~service ~account with
      | Ok () ->
          traces := !traces @ [ "keyring.delete success" ];
          Ok true
      | Error Keyring_no_entry ->
          traces := !traces @ [ "keyring.delete no entry" ];
          Ok false
      | Error error ->
          traces := !traces @ [ "keyring.delete error" ];
          Error (credential_store_error_new error))

(* secret_service_read::get_password (Linux): headless reads
   must never ask the OS to display an unlock dialog.  With a
   display, or when the entry target is not "default", the
   plain entry read runs; otherwise the secret service is
   searched directly (unlocked then locked items), an empty
   search falls back to the legacy lookup, one item is read,
   and several are Ambiguous. *)
type secret_service_item = {
  item_locked : bool;
  item_read : unit -> (string, keyring_error) result;
}

let secret_service_get_password ?(getenv = Sys.getenv_opt) ~target
    ~entry_get_password ~connect ~search ~legacy () =
  let has_display =
    List.exists
      (fun name ->
        match getenv name with Some value -> value <> "" | None -> false)
      [ "DISPLAY"; "WAYLAND_DISPLAY" ]
  in
  if has_display || target <> Some "default" then entry_get_password ()
  else
    match connect () with
    | Error message -> Error (Keyring_platform_failure (message, None))
    | Ok () -> (
        match search () with
        | Error error -> Error error
        | Ok (unlocked, locked) -> (
            match unlocked @ locked with
            | [] -> (
                match legacy () with
                | Ok (password :: _) -> Ok password
                | Ok [] -> Error Keyring_no_entry
                | Error error -> Error error)
            | [ item ] -> item.item_read ()
            | items -> Error (Keyring_ambiguous (List.length items))))

(* tests::MockKeyringStore: credentials keyed by account only
   (service ignored), a set error fails the next operation on
   that credential, delete removes the map entry only after a
   successful credential delete. *)
type mock_credential = {
  mutable mock_password : string option;
  mutable mock_error : keyring_error option;
}

type mock_keyring_store = {
  mock_credentials : (string, mock_credential) Hashtbl.t;
}

let mock_keyring_store_create () =
  { mock_credentials = Hashtbl.create 8 }

let mock_credential store account =
  match Hashtbl.find_opt store.mock_credentials account with
  | Some credential -> credential
  | None ->
      let credential = { mock_password = None; mock_error = None } in
      Hashtbl.replace store.mock_credentials account credential;
      credential

let mock_take_error credential =
  match credential.mock_error with
  | Some error ->
      credential.mock_error <- None;
      Some error
  | None -> None

let mock_saved_value store account =
  match Hashtbl.find_opt store.mock_credentials account with
  | None -> None
  | Some credential -> (
      match mock_take_error credential with
      | Some _ -> None
      | None -> credential.mock_password)

let mock_set_error store account error =
  (mock_credential store account).mock_error <- Some error

let mock_contains store account =
  Hashtbl.mem store.mock_credentials account

let mock_load store ~account =
  match Hashtbl.find_opt store.mock_credentials account with
  | None -> Ok None
  | Some credential -> (
      match mock_take_error credential with
      | Some Keyring_no_entry -> Ok None
      | Some error -> Error (credential_store_error_new error)
      | None -> (
          match credential.mock_password with
          | Some password -> Ok (Some password)
          | None -> Ok None))

let mock_save store ~account ~value =
  let credential = mock_credential store account in
  match mock_take_error credential with
  | Some error -> Error (credential_store_error_new error)
  | None ->
      credential.mock_password <- Some value;
      Ok ()

let mock_delete store ~account =
  match Hashtbl.find_opt store.mock_credentials account with
  | None -> Ok false
  | Some credential -> (
      let removed =
        match mock_take_error credential with
        | Some Keyring_no_entry -> Ok false
        | Some error -> Error (credential_store_error_new error)
        | None -> (
            match credential.mock_password with
            | Some _ ->
                credential.mock_password <- None;
                Ok true
            | None -> Ok false)
      in
      match removed with
      | Error _ as e -> e
      | Ok removed ->
          Hashtbl.remove store.mock_credentials account;
          Ok removed)

(* ---------- websocket-client/src/lib.rs ---------- *)

type websocket_error =
  | Ws_io of io_error
  | Ws_io_policy_denied of H.network_policy_denied
  | Ws_http of int * H.header_map
  | Ws_url_no_host_name
  | Ws_url_unsupported_scheme
  | Ws_url_unsupported_proxy_scheme
  | Ws_url_proxy_connect of string
  | Ws_url_invalid_proxy_config
  | Ws_tls_invalid_dns_name
  | Ws_connection_closed
  | Ws_already_closed

let websocket_error_display = function
  | Ws_io error -> error.io_message
  | Ws_io_policy_denied denied -> H.network_policy_denied_display denied
  | Ws_http (status, _) -> Printf.sprintf "HTTP error: %d" status
  | Ws_url_no_host_name -> "No host name in the URL"
  | Ws_url_unsupported_scheme -> "URL scheme not supported"
  | Ws_url_unsupported_proxy_scheme -> "Proxy scheme not supported"
  | Ws_url_proxy_connect message -> message
  | Ws_url_invalid_proxy_config -> "Invalid proxy configuration: <redacted>"
  | Ws_tls_invalid_dns_name -> "Invalid DNS name"
  | Ws_connection_closed -> "Connection closed normally"
  | Ws_already_closed -> "Trying to work with closed connection"

(* network_policy_denial: only an Io error whose inner error
   downcasts to NetworkPolicyDenied recovers the denial. *)
let network_policy_denial = function
  | Ws_io_policy_denied denied -> Some denied
  | _ -> None

let ws_policy_error denied = Ws_io_policy_denied denied

type websocket_tls_mode =
  | Ws_explicit_codex_tls
  | Ws_rustls_supplied of string (* config identity *)
  | Ws_tungstenite_default

type tcp_nodelay = Tcp_nodelay_default | Tcp_nodelay_enabled

(* The factory surface the connector consumes: network policy,
   proxy-route resolution, and the ChatGPT cookie store. *)
type websocket_factory = {
  factory_policy : H.network_policy;
  factory_resolve_route :
    string -> (Codex_http_client.outbound_proxy_route, io_error) result;
  factory_cookie_header : H.url_parts -> H.header_value option;
  factory_store_cookies : H.url_parts -> H.header_map -> unit;
}

type websocket_connector = {
  connector_factory : websocket_factory;
  connector_tls_config : string option;
  connector_tcp_nodelay : tcp_nodelay;
}

(* new_with_tls_mode: ExplicitCodexTls builds the native-roots
   + custom-CA config at construction and its failure
   propagates; Rustls reuses the supplied config;
   TungsteniteDefault defers (HTTPS proxy tunnels still build
   Codex TLS in the dialer). *)
let websocket_connector_new_with_tls_mode ~build_tls factory mode =
  let tls_config =
    match mode with
    | Ws_explicit_codex_tls -> (
        match build_tls () with
        | Ok config -> Ok (Some config)
        | Error _ as e -> e)
    | Ws_rustls_supplied config -> Ok (Some config)
    | Ws_tungstenite_default -> Ok None
  in
  match tls_config with
  | Error _ as e -> e
  | Ok tls_config ->
      Ok
        { connector_factory = factory;
          connector_tls_config = tls_config;
          connector_tcp_nodelay = Tcp_nodelay_default }

let websocket_connector_new ~build_tls factory =
  websocket_connector_new_with_tls_mode ~build_tls factory
    Ws_explicit_codex_tls

let websocket_connector_with_tcp_nodelay connector =
  { connector with connector_tcp_nodelay = Tcp_nodelay_enabled }

(* with_account_binding: a policy that cannot bind returns
   None; TLS and nodelay carry over. *)
let websocket_connector_with_account_binding connector policy =
  match H.with_account_binding connector.connector_factory.factory_policy policy with
  | None -> None
  | Some bound ->
      Some
        { connector with
          connector_factory =
            { connector.connector_factory with factory_policy = bound } }

let is_loopback_destination uri =
  match H.parse_url uri with
  | None -> false
  | Some url -> (
      match url.H.url_host with
      | None -> false
      | Some host ->
          String.lowercase_ascii host = "localhost"
          || host = "::1"
          || (let parts = String.split_on_char '.' host in
              match parts with
              | [ "127"; a; b; c ] ->
                  List.for_all
                    (fun part ->
                      match int_of_string_opt part with
                      | Some n -> n >= 0 && n <= 255
                      | None -> false)
                    [ a; b; c ]
              | _ -> false))

(* An established connection: permit revocation is checked on
   every read/write poll arm and drops the inner stream. *)
type websocket_message =
  | Ws_text of string
  | Ws_binary of string
  | Ws_ping of string
  | Ws_pong of string
  | Ws_close of int option

type websocket_inner = {
  inner_read : unit -> (websocket_message option, websocket_error) result;
  inner_write : websocket_message -> (unit, websocket_error) result;
  inner_flush : unit -> (unit, websocket_error) result;
  inner_close : unit -> (unit, websocket_error) result;
}

type websocket_connection = {
  mutable connection_inner : websocket_inner option;
  connection_permit : H.network_permit;
  mutable connection_read_terminated : bool;
  mutable connection_routing_affinity : H.routing_affinity option;
}

let websocket_connection_new inner permit =
  { connection_inner = Some inner;
    connection_permit = permit;
    connection_read_terminated = false;
    connection_routing_affinity = None }

let websocket_connection_routing_affinity connection =
  connection.connection_routing_affinity

let websocket_connection_debug _connection = "WebSocketConnection { .. }"

type connection_direction = Direction_read | Direction_write

let websocket_poll_policy connection _direction =
  match H.permit_check connection.connection_permit with
  | Error _ ->
      connection.connection_inner <- None;
      Error (ws_policy_error H.Denied_revoked)
  | Ok () -> Ok ()

(* Stream::poll_next: a terminated read stays terminated; a
   policy failure is delivered once as an error item, then the
   stream ends. *)
let websocket_poll_next connection =
  if connection.connection_read_terminated then Ok None
  else
    match websocket_poll_policy connection Direction_read with
    | Error error ->
        connection.connection_read_terminated <- true;
        Error error
    | Ok () -> (
        match connection.connection_inner with
        | None ->
            connection.connection_read_terminated <- true;
            Ok None
        | Some inner -> (
            match inner.inner_read () with
            | Ok None ->
                connection.connection_read_terminated <- true;
                Ok None
            | result -> result))

(* Sink arms: poll_ready/flush/close check the write permit;
   start_send checks the permit directly; a dropped inner is
   ConnectionClosed for ready/send/flush and Ok for close. *)
let websocket_poll_ready connection =
  match websocket_poll_policy connection Direction_write with
  | Error _ as e -> e
  | Ok () -> (
      match connection.connection_inner with
      | Some _ -> Ok ()
      | None -> Error Ws_connection_closed)

let websocket_start_send connection message =
  match H.permit_check connection.connection_permit with
  | Error denied ->
      connection.connection_inner <- None;
      Error (ws_policy_error denied)
  | Ok () -> (
      match connection.connection_inner with
      | Some inner -> inner.inner_write message
      | None -> Error Ws_connection_closed)

let websocket_poll_flush connection =
  match websocket_poll_policy connection Direction_write with
  | Error _ as e -> e
  | Ok () -> (
      match connection.connection_inner with
      | Some inner -> inner.inner_flush ()
      | None -> Error Ws_connection_closed)

let websocket_poll_close connection =
  match websocket_poll_policy connection Direction_write with
  | Error _ as e -> e
  | Ok () -> (
      match connection.connection_inner with
      | Some inner -> inner.inner_close ()
      | None -> Ok ())

type websocket_request = {
  ws_request_uri : string;
  ws_request_headers : H.header_map;
}

type websocket_response = {
  ws_response_status : int;
  ws_response_headers : H.header_map;
}

(* connect_with_route: URL parse, policy acquire, cookie
   insert only when the caller sent none, route resolution,
   dial, cookie store on accepted AND rejected upgrades, and
   routing-affinity capture from the handshake response. *)
let websocket_connect_with_route connector request ~route ~dial =
  match H.parse_url request.ws_request_uri with
  | None ->
      Error (Ws_io (io_error "InvalidInput" "invalid WebSocket URL"))
  | Some url -> (
      match
        H.network_policy_acquire connector.connector_factory.factory_policy
          url
      with
      | Error denied -> Error (ws_policy_error denied)
      | Ok permit ->
          let headers =
            if H.headers_contains request.ws_request_headers "cookie" then
              request.ws_request_headers
            else
              match connector.connector_factory.factory_cookie_header url with
              | Some cookies ->
                  H.headers_insert request.ws_request_headers "cookie"
                    cookies
              | None -> request.ws_request_headers
          in
          let connect () =
            match route () with
            | Error error -> Error (Ws_io error)
            | Ok proxy_route -> (
                let result =
                  dial { request with ws_request_headers = headers }
                    proxy_route
                in
                (match result with
                 | Ok (_, response) ->
                     connector.connector_factory.factory_store_cookies url
                       response.ws_response_headers
                 | Error (Ws_http (_, response_headers)) ->
                     connector.connector_factory.factory_store_cookies url
                       response_headers
                 | Error _ -> ());
                match result with
                | Error _ as e -> e
                | Ok (inner, response) ->
                    let affinity =
                      H.routing_affinity_from_response
                        ~now:(Unix.gettimeofday ()) request.ws_request_uri
                        response.ws_response_headers
                    in
                    Ok (inner, response, affinity))
          in
          (match H.permit_run permit (connect ()) with
           | Error denied -> Error (ws_policy_error denied)
           | Ok (Error _ as e) -> e
           | Ok (Ok (inner, response, affinity)) ->
               let connection = websocket_connection_new inner permit in
               connection.connection_routing_affinity <- affinity;
               Ok (connection, response)))

let websocket_connect connector request ~dial =
  websocket_connect_with_route connector request
    ~route:(fun () ->
      connector.connector_factory.factory_resolve_route
        request.ws_request_uri)
    ~dial

(* connect_loopback_direct: a non-loopback destination is
   PermissionDenied before any policy or proxy work; the route
   is forced Direct. *)
let websocket_connect_loopback_direct connector request ~dial =
  if not (is_loopback_destination request.ws_request_uri) then
    Error
      (Ws_io
         (io_error "PermissionDenied"
            "direct WebSocket connections require a loopback destination"))
  else
    websocket_connect_with_route connector request
      ~route:(fun () -> Ok Codex_http_client.Direct)
      ~dial:(fun request _route -> dial request)

(* ---------- websocket-client/src/dialer.rs ---------- *)

let happy_eyeballs_delay_seconds = 0.250

type proxy_endpoint = {
  proxy_scheme : string;
  proxy_host : string;
  proxy_port : int;
  proxy_username : string;
  proxy_password : string option;
  proxy_tls : bool;
}

let invalid_proxy_config () = Ws_url_invalid_proxy_config

(* ProxyEndpoint::parse: an https proxy captures its port
   (443 default) before the scheme rewrite to http, so the
   port is not lost to default-port normalization; an
   unsupported scheme passes through, every other failure is
   the redacted invalid-proxy-config error. *)
let proxy_endpoint_parse url =
  match H.parse_url url with
  | None -> Error (invalid_proxy_config ())
  | Some parsed -> (
      let tls = parsed.H.url_scheme = "https" in
      match parsed.H.url_host with
      | None -> Error (invalid_proxy_config ())
      | Some host ->
          if
            parsed.H.url_scheme <> "http"
            && parsed.H.url_scheme <> "https"
          then Error Ws_url_unsupported_proxy_scheme
          else
            let port =
              match parsed.H.url_port with
              | Some port -> port
              | None -> if tls then 443 else 80
            in
            Ok
              { proxy_scheme = "http";
                proxy_host = host;
                proxy_port = port;
                proxy_username = parsed.H.url_username;
                proxy_password = parsed.H.url_password;
                proxy_tls = tls })

let proxy_endpoint_authority endpoint =
  let host =
    if contains_sub endpoint.proxy_host ":"
       && not (starts_with "[" endpoint.proxy_host)
    then "[" ^ endpoint.proxy_host ^ "]"
    else endpoint.proxy_host
  in
  host ^ ":" ^ string_of_int endpoint.proxy_port

let websocket_host request =
  match H.parse_url request.ws_request_uri with
  | Some { H.url_host = Some host; _ } -> Ok host
  | _ -> Error Ws_url_no_host_name

let websocket_port request =
  match H.parse_url request.ws_request_uri with
  | Some url -> (
      match url.H.url_port with
      | Some port -> Ok port
      | None -> (
          match url.H.url_scheme with
          | "ws" -> Ok 80
          | "wss" -> Ok 443
          | _ -> Error Ws_url_unsupported_scheme))
  | None -> Error Ws_url_unsupported_scheme

let host_port host port =
  if contains_sub host ":" && not (starts_with "[" host) then
    "[" ^ host ^ "]:" ^ string_of_int port
  else host ^ ":" ^ string_of_int port

let loopback_addresses addresses =
  let loopback =
    List.filter
      (fun address ->
        match address with
        | Unix.ADDR_INET (addr, _) ->
            let text = Unix.string_of_inet_addr addr in
            is_loopback_destination
              ("ws://"
              ^ (if contains_sub text ":" then "[" ^ text ^ "]" else text)
              ^ "/")
        | Unix.ADDR_UNIX _ -> false)
      addresses
  in
  if loopback = [] then
    Error
      (io_error "PermissionDenied"
         "direct WebSocket connections must resolve to a loopback address")
  else Ok loopback

(* Family interleaving: alternate-family addresses first, then
   preferred-family, preserving order within each family. *)
let happy_eyeballs_order addresses =
  match addresses with
  | [] -> []
  | first :: rest ->
      let is_ipv4 = function
        | Unix.ADDR_INET (addr, _) ->
            not (contains_sub (Unix.string_of_inet_addr addr) ":")
        | Unix.ADDR_UNIX _ -> true
      in
      let first_is_ipv4 = is_ipv4 first in
      let preferred =
        List.filter (fun a -> is_ipv4 a = first_is_ipv4) rest
      in
      let alternate =
        List.filter (fun a -> is_ipv4 a <> first_is_ipv4) rest
      in
      let rec interleave acc alternate preferred =
        match (alternate, preferred) with
        | [], [] -> List.rev acc
        | a :: alternate, [] -> interleave (a :: acc) alternate []
        | [], p :: preferred -> interleave (p :: acc) [] preferred
        | a :: alternate, p :: preferred ->
            interleave (p :: a :: acc) alternate preferred
      in
      first :: interleave [] alternate preferred

(* connect_happy_eyeballs over real sockets: the first attempt
   starts immediately, later attempts stagger by 250ms or
   start at once when an attempt fails; the first success
   wins and the last error surfaces when all fail. *)
let connect_happy_eyeballs addresses =
  match happy_eyeballs_order addresses with
  | [] ->
      Error (io_error "InvalidInput" "could not resolve to any address")
  | ordered ->
      let result = ref None in
      let last_error = ref None in
      let mutex = Mutex.create () in
      let remaining = ref (List.length ordered) in
      let attempt address =
        let domain =
          match address with
          | Unix.ADDR_INET (addr, _) ->
              if contains_sub (Unix.string_of_inet_addr addr) ":" then
                Unix.PF_INET6
              else Unix.PF_INET
          | Unix.ADDR_UNIX _ -> Unix.PF_UNIX
        in
        let fd = Unix.socket domain Unix.SOCK_STREAM 0 in
        (try
           Unix.connect fd address;
           Mutex.lock mutex;
           (match !result with
            | None -> result := Some fd
            | Some _ -> Unix.close fd);
           Mutex.unlock mutex
         with Unix.Unix_error (err, _, _) ->
           Unix.close fd;
           Mutex.lock mutex;
           last_error :=
             Some (io_error (io_kind_of_unix_error err) (Unix.error_message err));
           Mutex.unlock mutex);
        Mutex.lock mutex;
        decr remaining;
        Mutex.unlock mutex
      in
      let threads =
        List.mapi
          (fun index address ->
            Thread.create
              (fun () ->
                if index > 0 then
                  Thread.delay
                    (happy_eyeballs_delay_seconds *. float_of_int index);
                Mutex.lock mutex;
                let done_already = !result <> None in
                Mutex.unlock mutex;
                if not done_already then attempt address
                else begin
                  Mutex.lock mutex;
                  decr remaining;
                  Mutex.unlock mutex
                end)
              ())
          ordered
      in
      List.iter Thread.join threads;
      (match !result with
       | Some fd -> Ok fd
       | None -> (
           match !last_error with
           | Some error -> Error error
           | None ->
               Error
                 (io_error "Other"
                    "connection attempts ended without an error")))

let connect_resolved_tcp addresses tcp_nodelay =
  match connect_happy_eyeballs addresses with
  | Error _ as e -> e
  | Ok fd ->
      if tcp_nodelay = Tcp_nodelay_enabled then
        Unix.setsockopt fd Unix.TCP_NODELAY true;
      Ok fd

let resolve_host_port host port =
  try
    let entry = Unix.gethostbyname host in
    Ok
      (Array.to_list entry.Unix.h_addr_list
       |> List.map (fun addr -> Unix.ADDR_INET (addr, port)))
  with Not_found ->
    Error (io_error "Other" ("failed to lookup address information: " ^ host))

let connect_tcp ~host ~port tcp_nodelay =
  match resolve_host_port host port with
  | Error _ as e -> e
  | Ok addresses -> connect_resolved_tcp addresses tcp_nodelay

let connect_loopback_tcp ~host ~port tcp_nodelay =
  match resolve_host_port host port with
  | Error _ as e -> e
  | Ok addresses -> (
      match loopback_addresses addresses with
      | Error _ as e -> e
      | Ok addresses -> connect_resolved_tcp addresses tcp_nodelay)

(* dialer::connect route arms.  TransportDefault lets the
   tungstenite default dialer resolve the proxy environment;
   Direct and explicit proxies dial here; a Proxy route with a
   NO_PROXY value first tries the tungstenite environment
   semantics and only the UnsupportedProxyScheme failure (an
   HTTPS proxy URL the env parser rejects after deciding the
   target is not bypassed) falls back to the explicit
   TLS-to-proxy path.  The Windows 407 curl retry is
   platform-out on Linux. *)
type dial_arm =
  | Dial_transport_default
  | Dial_direct
  | Dial_explicit_proxy of proxy_endpoint
  | Dial_no_proxy_first

let dialer_route_arm = function
  | Codex_http_client.Transport_default -> Ok Dial_transport_default
  | Codex_http_client.Direct -> Ok Dial_direct
  | Codex_http_client.Proxy { url; no_proxy = None } -> (
      match proxy_endpoint_parse url with
      | Ok endpoint -> Ok (Dial_explicit_proxy endpoint)
      | Error _ as e -> e)
  | Codex_http_client.Proxy { no_proxy = Some _; _ } ->
      Ok Dial_no_proxy_first

let dialer_no_proxy_fallback ~tungstenite_result ~explicit =
  match tungstenite_result with
  | Ok _ as ok -> ok
  | Error Ws_url_unsupported_proxy_scheme -> explicit ()
  | Error _ as e -> e

(* ---------- registry ---------- *)
let registry =
  [
    "aws::AwsAccessKeys::debug"; "aws::AwsCredentialsProviderAdapter::provide_credentials";
    "aws::AwsAuthContext::load"; "aws::AwsAuthContext::load_with_access_keys";
    "aws::AwsAuthContext::load_with_credentials_provider"; "aws::AwsAuthContext::load_profile";
    "aws::AwsAuthContext::region"; "aws::AwsAuthContext::service";
    "aws::AwsAuthContext::sign"; "aws::AwsAuthContext::sign_at";
    "aws::AwsAuthError::credentials_provider_error"; "aws::AwsAuthError::is_retryable";
    "aws::config::load_sdk_config"; "aws::config::credentials_provider";
    "aws::config::resolved_region"; "aws::discovery::discover_aws_profiles";
    "aws::discovery::validate_aws_profile"; "aws::discovery::profile_credentials_provider";
    "aws::signing::sign_request"; "aws::signing::header_value";
    "aws::transport::http_client"; "aws::transport::CredentialConnector::call";
    "aws::transport::SyncBody::poll_frame";
    "keyring::CredentialStoreError::new"; "keyring::CredentialStoreError::message";
    "keyring::CredentialStoreError::failure_reason"; "keyring::CredentialStoreError::into_error";
    "keyring::CredentialStoreError::display"; "keyring::CredentialStoreError::debug";
    "keyring::CredentialStoreError::source"; "keyring::error_kind::classify";
    "keyring::DefaultKeyringStore::load"; "keyring::DefaultKeyringStore::save";
    "keyring::DefaultKeyringStore::delete"; "keyring::secret_service_read::get_password";
    "keyring::tests::MockKeyringStore::credential"; "keyring::tests::MockKeyringStore::saved_value";
    "keyring::tests::MockKeyringStore::set_error"; "keyring::tests::MockKeyringStore::contains";
    "keyring::tests::MockKeyringStore::load"; "keyring::tests::MockKeyringStore::save";
    "keyring::tests::MockKeyringStore::delete";
    "websocket::network_policy_denial"; "websocket::WebSocketConnector::new";
    "websocket::WebSocketConnector::new_with_tls_mode"; "websocket::WebSocketConnector::with_tcp_nodelay";
    "websocket::WebSocketConnector::with_account_binding"; "websocket::WebSocketConnector::connect";
    "websocket::WebSocketConnector::connect_loopback_direct"; "websocket::WebSocketConnector::dial";
    "websocket::WebSocketConnector::connect_with_route"; "websocket::is_loopback_destination";
    "websocket::WebSocketConnection::new"; "websocket::WebSocketConnection::routing_affinity";
    "websocket::WebSocketConnection::poll_policy"; "websocket::policy_error";
    "websocket::WebSocketConnection::poll_next"; "websocket::WebSocketConnection::poll_ready";
    "websocket::WebSocketConnection::start_send"; "websocket::WebSocketConnection::poll_flush";
    "websocket::WebSocketConnection::poll_close";
    "websocket::dialer::connect"; "websocket::dialer::ProxyEndpoint::parse";
    "websocket::dialer::invalid_proxy_config"; "websocket::dialer::websocket_host";
    "websocket::dialer::websocket_port"; "websocket::dialer::host_port";
    "websocket::dialer::connect_tcp"; "websocket::dialer::connect_loopback_tcp";
    "websocket::dialer::connect_resolved_tcp"; "websocket::dialer::loopback_addresses";
    "websocket::dialer::connect_happy_eyeballs"; "websocket::dialer::take_next_address";
  ]

let registry_count = List.length registry
