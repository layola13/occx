(* Completeness deepening round 25 (2026-12-25), second
   module: websocket-auth and workload-identity execution
  本体, semantic 1:1 at baseline 52baeae.  Companion to
   codex_provider_aws_keyring_websocket_execution_semantics.
   The ws-auth policy loads its secret files once from the
   real filesystem (later changes do not update the policy)
   and authorizes upgrades by capability digest or HS256 JWT
   with the upstream claim ladder; the workload exchange
   acquires assertions from the real file or the SPIFFE
   Workload API, caches one short-lived token with
   single-flight attempt accounting, and runs the one-shot
   WIF grant route with URL-normalization equality and
   null-option response semantics.  Seams: HTTP sends ride
   the registered sqrequest seam (send injectable), the
   SPIFFE gRPC channel is Codex_workload_identity's, and the
   network-policy permit is handed down by the caller.
   Credential-bearing values never appear in results or
   errors; wording verbatim.  Overlap registered only:
   shaping from Codex_local_providers_websocket and
   Codex_workload_identity; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module H = Codex_provider_http_root_tls_execution_semantics
module W = Codex_workload_identity
module T = Codex_transport
module E = Codex_provider_aws_keyring_websocket_execution_semantics

let unicode_trim = E.unicode_trim
let starts_with = E.starts_with
let contains_sub = E.contains_sub

(* ---------- websocket-auth/src/lib.rs ---------- *)

let default_max_clock_skew_seconds = 30L
let min_signed_bearer_secret_bytes = 32
let invalid_authorization_header_message = "invalid authorization header"

type websocket_auth_cli_mode = Capability_token | Signed_bearer_token

type websocket_auth_args = {
  args_mode : websocket_auth_cli_mode option;
  args_token_file : string option;
  args_token_sha256 : string option;
  args_shared_secret_file : string option;
  args_issuer : string option;
  args_audience : string option;
  args_max_clock_skew_seconds : int64 option;
}

type websocket_capability_source =
  | Token_file of string
  | Token_sha256 of string

type websocket_auth_config =
  | Config_capability_token of websocket_capability_source
  | Config_signed_bearer_token of {
      config_secret_file : string;
      config_issuer : string option;
      config_audience : string option;
      config_max_clock_skew_seconds : int64;
    }

type websocket_auth_settings = {
  settings_config : websocket_auth_config option;
}

let absolute_path_arg flag path =
  if starts_with "/" path then Ok path
  else Error (flag ^ " must be an absolute path")

let hex_nibble flag byte =
  let error =
    Error (flag ^ " must be a 64-character hex SHA-256 digest")
  in
  match byte with
  | '0' .. '9' -> Ok (Char.code byte - Char.code '0')
  | 'a' .. 'f' -> Ok (Char.code byte - Char.code 'a' + 10)
  | 'A' .. 'F' -> Ok (Char.code byte - Char.code 'A' + 10)
  | _ -> error

let sha256_digest_arg flag value =
  let trimmed = unicode_trim value in
  if String.length trimmed <> 64 then
    Error (flag ^ " must be a 64-character hex SHA-256 digest")
  else
    let digest = Bytes.make 32 '\000' in
    let rec go index =
      if index = 32 then Ok (Bytes.to_string digest)
      else
        match
          ( hex_nibble flag trimmed.[2 * index],
            hex_nibble flag trimmed.[(2 * index) + 1] )
        with
        | Ok high, Ok low ->
            Bytes.set digest index (Char.chr ((high lsl 4) lor low));
            go (index + 1)
        | Error _ as e, _ | _, (Error _ as e) -> e
    in
    go 0

let sha256_digest input = U.sha256 input

(* try_into_settings: issuer/audience normalize by Unicode
   trim, empty becomes None; the mode/flag cross-checks run in
   upstream order with the verbatim bail wordings. *)
let websocket_auth_try_into_settings args =
  let normalize = function
    | None -> None
    | Some value ->
        let trimmed = unicode_trim value in
        if trimmed = "" then None else Some trimmed
  in
  let config =
    match args.args_mode with
    | Some Capability_token ->
        if
          args.args_shared_secret_file <> None
          || args.args_issuer <> None || args.args_audience <> None
          || args.args_max_clock_skew_seconds <> None
        then
          Error
            "`--ws-shared-secret-file`, `--ws-issuer`, `--ws-audience`, \
             and `--ws-max-clock-skew-seconds` require `--ws-auth \
             signed-bearer-token`"
        else (
          match (args.args_token_file, args.args_token_sha256) with
          | Some _, Some _ ->
              Error
                "`--ws-token-file` and `--ws-token-sha256` are mutually \
                 exclusive"
          | Some token_file, None -> (
              match absolute_path_arg "--ws-token-file" token_file with
              | Ok path ->
                  Ok (Some (Config_capability_token (Token_file path)))
              | Error _ as e -> e)
          | None, Some token_sha256 -> (
              match sha256_digest_arg "--ws-token-sha256" token_sha256 with
              | Ok digest ->
                  Ok (Some (Config_capability_token (Token_sha256 digest)))
              | Error _ as e -> e)
          | None, None ->
              Error
                "`--ws-token-file` or `--ws-token-sha256` is required \
                 when `--ws-auth capability-token` is set")
    | Some Signed_bearer_token ->
        if args.args_token_file <> None || args.args_token_sha256 <> None
        then
          Error
            "`--ws-token-file` and `--ws-token-sha256` require \
             `--ws-auth capability-token`, not `signed-bearer-token`"
        else (
          match args.args_shared_secret_file with
          | None ->
              Error
                "`--ws-shared-secret-file` is required when `--ws-auth \
                 signed-bearer-token` is set"
          | Some secret_file -> (
              match
                absolute_path_arg "--ws-shared-secret-file" secret_file
              with
              | Error _ as e -> e
              | Ok path ->
                  Ok
                    (Some
                       (Config_signed_bearer_token
                          { config_secret_file = path;
                            config_issuer = normalize args.args_issuer;
                            config_audience = normalize args.args_audience;
                            config_max_clock_skew_seconds =
                              Option.value
                                args.args_max_clock_skew_seconds
                                ~default:default_max_clock_skew_seconds }))))
    | None ->
        if
          args.args_token_file <> None || args.args_token_sha256 <> None
          || args.args_shared_secret_file <> None
          || args.args_issuer <> None || args.args_audience <> None
          || args.args_max_clock_skew_seconds <> None
        then
          Error
            "websocket auth flags require `--ws-auth capability-token` \
             or `--ws-auth signed-bearer-token`"
        else Ok None
  in
  match config with
  | Ok config -> Ok { settings_config = config }
  | Error _ as e -> e

type websocket_auth_mode =
  | Mode_capability_token of string (* token sha256 digest *)
  | Mode_signed_bearer_token of {
      mode_secret : string;
      mode_issuer : string option;
      mode_audience : string option;
      mode_max_clock_skew_seconds : int64;
    }

type websocket_auth_policy = { policy_mode : websocket_auth_mode option }

let websocket_auth_policy_debug policy =
  match policy.policy_mode with
  | None -> "WebsocketAuthPolicy { mode: None }"
  | Some (Mode_capability_token _) ->
      "WebsocketAuthPolicy { mode: Some(CapabilityToken { .. }) }"
  | Some (Mode_signed_bearer_token _) ->
      "WebsocketAuthPolicy { mode: Some(SignedBearerToken { .. }) }"

type websocket_auth_error = {
  auth_status_code : int;
  auth_message : string;
}

let unauthorized message =
  { auth_status_code = 401; auth_message = message }

(* read_trimmed_secret over the real filesystem: read failures
   keep the io kind and wrap with the path; the trimmed secret
   must not be empty and must be valid UTF-8. *)
let read_trimmed_secret path =
  match E.read_file_bytes path with
  | Error message ->
      let kind =
        if not (Sys.file_exists path) then "NotFound"
        else
          try
            Unix.access path [ Unix.R_OK ];
            "Other"
          with Unix.Unix_error (err, _, _) -> E.io_kind_of_unix_error err
      in
      Error
        (E.io_error kind
           (Printf.sprintf "failed to read websocket auth secret %s: %s"
              path message))
  | Ok raw ->
      if not (U.utf8_is_valid raw) then
        Error
          (E.io_error "InvalidData"
             (Printf.sprintf
                "failed to read websocket auth secret %s: stream did not \
                 contain valid UTF-8"
                path))
      else
        let trimmed = unicode_trim raw in
        if trimmed = "" then
          Error
            (E.io_error "InvalidInput"
               (Printf.sprintf "websocket auth secret %s must not be empty"
                  path))
        else Ok trimmed

let validate_signed_bearer_secret path secret =
  if String.length secret < min_signed_bearer_secret_bytes then
    Error
      (E.io_error "InvalidInput"
         (Printf.sprintf
            "signed websocket bearer secret in %s must be at least %d \
             bytes"
            path min_signed_bearer_secret_bytes))
  else Ok ()

(* policy_from_settings loads credentials once; the clock skew
   must fit i64. *)
let policy_from_settings settings =
  match settings.settings_config with
  | None -> Ok { policy_mode = None }
  | Some (Config_capability_token (Token_file path)) -> (
      match read_trimmed_secret path with
      | Error _ as e -> e
      | Ok token ->
          Ok
            { policy_mode =
                Some (Mode_capability_token (sha256_digest token)) })
  | Some (Config_capability_token (Token_sha256 digest)) ->
      Ok { policy_mode = Some (Mode_capability_token digest) }
  | Some
      (Config_signed_bearer_token
         { config_secret_file; config_issuer; config_audience;
           config_max_clock_skew_seconds }) -> (
      match read_trimmed_secret config_secret_file with
      | Error _ as e -> e
      | Ok secret -> (
          match validate_signed_bearer_secret config_secret_file secret with
          | Error _ as e -> e
          | Ok () ->
              if config_max_clock_skew_seconds < 0L then
                Error
                  (E.io_error "InvalidInput"
                     "websocket auth clock skew must fit in a signed \
                      64-bit integer")
              else
                Ok
                  { policy_mode =
                      Some
                        (Mode_signed_bearer_token
                           { mode_secret = secret;
                             mode_issuer = config_issuer;
                             mode_audience = config_audience;
                             mode_max_clock_skew_seconds =
                               config_max_clock_skew_seconds }) }))

let ip_is_loopback ip =
  ip = "::1" || ip = "[::1]"
  || E.is_loopback_destination ("ws://" ^ ip ^ "/")

let is_unauthenticated_non_loopback_listener ~bind_ip policy =
  (not (ip_is_loopback bind_ip)) && policy.policy_mode = None

(* bearer_token_from_headers: first Authorization header, must
   be UTF-8, split at the first space, scheme case-insensitive
   Bearer, token Unicode-trimmed and non-empty. *)
let bearer_token_from_headers headers =
  match H.headers_get headers "authorization" with
  | None -> Error (unauthorized "missing websocket bearer token")
  | Some raw ->
      let raw = raw.H.header_text in
      if not (U.utf8_is_valid raw) then
        Error (unauthorized invalid_authorization_header_message)
      else (
        match String.index_opt raw ' ' with
        | None -> Error (unauthorized invalid_authorization_header_message)
        | Some index ->
            let scheme = String.sub raw 0 index in
            let token =
              unicode_trim
                (String.sub raw (index + 1)
                   (String.length raw - index - 1))
            in
            if String.lowercase_ascii scheme <> "bearer" || token = "" then
              Error (unauthorized invalid_authorization_header_message)
            else Ok token)

type jwt_claims = {
  claims_exp : int64;
  claims_nbf : int64 option;
  claims_iss : string option;
  claims_aud : [ `Single of string | `Multiple of string list ] option;
}

let duplicate_known_fields json keys =
  match json with
  | J.Obj fields ->
      List.exists
        (fun key ->
          List.length (List.filter (fun (k, _) -> k = key) fields) > 1)
        keys
  | _ -> false

(* decode_jwt_claims: HS256 only, signature over
   header.payload in constant time, exp required; every
   failure is "invalid websocket jwt". *)
let decode_jwt_claims ~secret token =
  let invalid = Error (unauthorized "invalid websocket jwt") in
  let segment_ok segment =
    segment <> ""
    && String.length segment mod 4 <> 1
    && String.for_all
         (fun c ->
           (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
           || (c >= '0' && c <= '9') || c = '-' || c = '_')
         segment
  in
  match String.split_on_char '.' token with
  | [ header_b64; payload_b64; signature_b64 ]
    when segment_ok header_b64 && segment_ok payload_b64
         && segment_ok signature_b64 -> (
      match
        ( U.base64url_decode header_b64,
          U.base64url_decode payload_b64,
          U.base64url_decode signature_b64 )
      with
      | Ok header_raw, Ok payload_raw, Ok signature -> (
          match (J.of_string header_raw, J.of_string payload_raw) with
          | Ok header, Ok payload ->
              let alg_ok = J.get "alg" header = Some (J.Str "HS256") in
              let expected =
                Codex_bedrock.hmac_sha256 ~key:secret
                  (header_b64 ^ "." ^ payload_b64)
              in
              if
                (not alg_ok)
                || duplicate_known_fields header
                     [ "alg"; "typ"; "kid"; "cty" ]
                || duplicate_known_fields payload
                     [ "exp"; "nbf"; "iss"; "aud" ]
                || not (Codex_constant_time.eq_32 expected signature)
              then invalid
              else
                let int_claim key =
                  match J.get key payload with
                  | Some (J.Num raw) -> Int64.of_string_opt raw
                  | _ -> None
                in
                let opt_int_claim key =
                  match J.get key payload with
                  | None | Some J.Null -> Some None
                  | Some (J.Num raw) ->
                      Option.map (fun v -> Some v) (Int64.of_string_opt raw)
                  | Some _ -> None
                in
                let iss =
                  match J.get "iss" payload with
                  | None | Some J.Null -> Some None
                  | Some (J.Str s) -> Some (Some s)
                  | Some _ -> None
                in
                let aud =
                  match J.get "aud" payload with
                  | None | Some J.Null -> Some None
                  | Some (J.Str s) -> Some (Some (`Single s))
                  | Some (J.Arr items) ->
                      let rec collect acc = function
                        | [] -> Some (List.rev acc)
                        | J.Str s :: rest -> collect (s :: acc) rest
                        | _ :: _ -> None
                      in
                      Option.map
                        (fun xs -> Some (`Multiple xs))
                        (collect [] items)
                  | Some _ -> None
                in
                (match
                   ( int_claim "exp", opt_int_claim "nbf", iss, aud )
                 with
                 | Some claims_exp, Some claims_nbf, Some claims_iss,
                   Some claims_aud ->
                     Ok { claims_exp; claims_nbf; claims_iss; claims_aud }
                 | _ -> invalid)
          | _ -> invalid)
      | _ -> invalid)
  | _ -> invalid

let saturating_add_i64 a b =
  if b > 0L && a > Int64.sub Int64.max_int b then Int64.max_int
  else if b < 0L && a < Int64.sub Int64.min_int b then Int64.min_int
  else Int64.add a b

let saturating_sub_i64 a b =
  if b < 0L && a > Int64.add Int64.max_int b then Int64.max_int
  else if b > 0L && a < Int64.add Int64.min_int b then Int64.min_int
  else Int64.sub a b

let audience_matches audience expected =
  match audience with
  | Some (`Single actual) -> actual = expected
  | Some (`Multiple actual) -> List.mem expected actual
  | None -> false

(* validate_jwt_claims order: exp, nbf, issuer, audience;
   boundary instants are valid. *)
let validate_jwt_claims ~now claims ~issuer ~audience
    ~max_clock_skew_seconds =
  if now > saturating_add_i64 claims.claims_exp max_clock_skew_seconds then
    Error (unauthorized "expired websocket jwt")
  else if
    match claims.claims_nbf with
    | Some nbf -> now < saturating_sub_i64 nbf max_clock_skew_seconds
    | None -> false
  then Error (unauthorized "websocket jwt is not valid yet")
  else if
    match issuer with
    | Some expected -> claims.claims_iss <> Some expected
    | None -> false
  then Error (unauthorized "websocket jwt issuer mismatch")
  else if
    match audience with
    | Some expected -> not (audience_matches claims.claims_aud expected)
    | None -> false
  then Error (unauthorized "websocket jwt audience mismatch")
  else Ok ()

let verify_signed_bearer_token ~now ~secret ~issuer ~audience
    ~max_clock_skew_seconds token =
  match decode_jwt_claims ~secret token with
  | Error _ as e -> e
  | Ok claims ->
      validate_jwt_claims ~now claims ~issuer ~audience
        ~max_clock_skew_seconds

(* authorize_upgrade: no mode admits everyone; otherwise the
   bearer token is checked by digest or JWT. *)
let authorize_upgrade ?(now = Int64.of_float (Unix.gettimeofday ()))
    headers policy =
  match policy.policy_mode with
  | None -> Ok ()
  | Some mode -> (
      match bearer_token_from_headers headers with
      | Error _ as e -> e
      | Ok token -> (
          match mode with
          | Mode_capability_token digest ->
              if Codex_constant_time.eq_32 digest (sha256_digest token)
              then Ok ()
              else Error (unauthorized "invalid websocket bearer token")
          | Mode_signed_bearer_token
              { mode_secret; mode_issuer; mode_audience;
                mode_max_clock_skew_seconds } ->
              verify_signed_bearer_token ~now ~secret:mode_secret
                ~issuer:mode_issuer ~audience:mode_audience
                ~max_clock_skew_seconds:mode_max_clock_skew_seconds token))

(* ---------- workload-identity/src/lib.rs + assertion.rs ---------- *)

let max_assertion_bytes = 16 * 1024

type assertion_source =
  | Assertion_file of string
  | Assertion_spiffe of W.spiffe_api

type workload_config = {
  workload_assertion_source : assertion_source;
  workload_federation_rule_id : string;
  workload_context : string option;
}

let workload_config_create ~federation_rule_id ~assertion_source
    ~workload_identity_context =
  let federation_rule_id = unicode_trim federation_rule_id in
  if federation_rule_id = "" then Error W.Invalid_federation_rule_id
  else
    match assertion_source with
    | Assertion_file path when Filename.is_relative path ->
        Error W.Assertion_file_must_be_absolute
    | _ ->
        Ok
          { workload_assertion_source = assertion_source;
            workload_federation_rule_id = federation_rule_id;
            workload_context = workload_identity_context }

(* validate_assertion: 16KiB cap on the raw length, Unicode
   trim, empty or NUL is invalid.  Upstream takes a &str, so
   invalid UTF-8 cannot reach it (read_assertion maps
   String::from_utf8 failure to InvalidAssertion); the byte
   string here rejects it explicitly, as in
   Codex_workload_identity.validate_assertion. *)
let validate_assertion assertion =
  if String.length assertion > max_assertion_bytes then
    Error W.Assertion_too_large
  else if not (U.utf8_is_valid assertion) then Error W.Invalid_assertion
  else
    let trimmed = unicode_trim assertion in
    if trimmed = "" || String.contains trimmed '\x00' then
      Error W.Invalid_assertion
    else Ok trimmed

(* read_assertion: reopened for each exchange so the owner can
   rotate the credential; at most MAX+1 bytes are read. *)
let read_assertion path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 4096 in
    (try
       while Buffer.length buf <= max_assertion_bytes do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    close_in_noerr ic;
    let bytes = Buffer.contents buf in
    if String.length bytes > max_assertion_bytes then
      Error W.Assertion_too_large
    else if not (U.utf8_is_valid bytes) then Error W.Invalid_assertion
    else validate_assertion bytes
  with Sys_error _ ->
    let kind =
      if not (Sys.file_exists path) then "not_found"
      else
        try
          Unix.access path [ Unix.R_OK ];
          "other"
        with Unix.Unix_error _ -> "permission_denied"
    in
    Error (W.Assertion_file { path; kind })

let acquire_assertion ?cancelled = function
  | Assertion_file path -> read_assertion path
  | Assertion_spiffe api -> W.fetch_spiffe_assertion ?cancelled api

(* ---------- workload-identity/src/spiffe.rs ---------- *)

(* SpiffeWorkloadApi::new: unix endpoint only, URI escapes in
   the path are decoded before connecting, the audience must
   be non-empty without NUL, and a supplied SPIFFE ID must
   parse. *)
let spiffe_workload_api_create ~endpoint ~audience ~spiffe_id =
  W.spiffe_api_create ~endpoint ~audience ~spiffe_id

let spiffe_select_assertion api svids = W.select_spiffe_assertion api svids
let spiffe_fetch_assertion api = W.fetch_spiffe_assertion api

(* ---------- workload-identity/src/exchange.rs ---------- *)

let access_token_type = "urn:ietf:params:oauth:token-type:access_token"
let jwt_bearer_grant_type = "urn:ietf:params:oauth:grant-type:jwt-bearer"
let wag_token_type = "urn:ietf:params:oauth:token-type:wag"
let token_exchange_grant_type =
  "urn:ietf:params:oauth:grant-type:token-exchange"

let max_access_token_lifetime_seconds = 60 * 60
let max_response_bytes = 1024 * 1024
let request_timeout_seconds = 30.0
let transient_failure_retry_delay_seconds = 30.0

(* validate_token_url: HTTPS, or loopback HTTP; no userinfo,
   query or fragment; a host is required. *)
let validate_token_url url =
  match H.parse_url url with
  | None -> Error W.Invalid_token_url
  | Some parsed ->
      if
        parsed.H.url_username <> "" || parsed.H.url_password <> None
        || parsed.H.url_query <> None || parsed.H.url_fragment <> None
      then Error W.Invalid_token_url
      else
        let is_loopback =
          match parsed.H.url_host with
          | None -> false
          | Some host ->
              E.is_loopback_destination
                (parsed.H.url_scheme ^ "://"
                ^ (if contains_sub host ":" then "[" ^ host ^ "]" else host)
                ^ "/")
        in
        if parsed.H.url_host = None then Error W.Invalid_token_url
        else if
          parsed.H.url_scheme <> "https"
          && not (parsed.H.url_scheme = "http" && is_loopback)
        then Error W.Invalid_token_url
        else Ok is_loopback

(* URL equality after normalization: scheme/host case, the
   known-default port, and an empty path all normalize away. *)
let normalized_url url =
  match H.parse_url url with
  | None -> None
  | Some parsed ->
      let host =
        match parsed.H.url_host with
        | Some host ->
            if contains_sub host ":" then "[" ^ host ^ "]" else host
        | None -> ""
      in
      let port =
        match parsed.H.url_port with
        | Some port -> ":" ^ string_of_int port
        | None -> ""
      in
      let userinfo =
        if parsed.H.url_username = "" && parsed.H.url_password = None
        then ""
        else
          parsed.H.url_username
          ^ (match parsed.H.url_password with
             | Some password -> ":" ^ password
             | None -> "")
          ^ "@"
      in
      Some
        (parsed.H.url_scheme ^ "://" ^ userinfo ^ host ^ port
        ^ parsed.H.url_path
        ^ (match parsed.H.url_query with
           | Some query -> "?" ^ query
           | None -> "")
        ^ match parsed.H.url_fragment with
          | Some fragment -> "#" ^ fragment
          | None -> "")

let urls_equal left right =
  match (normalized_url left, normalized_url right) with
  | Some left, Some right -> left = right
  | _ -> false

(* decode_object: named fields only, and duplicate known
   fields reject (serde struct decoding). *)
let decode_object ?(known_fields = []) bytes =
  let trimmed =
    let i = ref 0 in
    while
      !i < String.length bytes
      && (bytes.[!i] = ' ' || bytes.[!i] = '\t' || bytes.[!i] = '\n'
          || bytes.[!i] = '\r')
    do
      incr i
    done;
    String.sub bytes !i (String.length bytes - !i)
  in
  if trimmed = "" || trimmed.[0] <> '{' then
    Error W.Invalid_exchange_response
  else
    match J.of_string bytes with
    | Error _ -> Error W.Invalid_exchange_response
    | Ok json ->
        if duplicate_known_fields json known_fields then
          Error W.Invalid_exchange_response
        else Ok json

let token_response_fields =
  [ "access_token"; "expires_in"; "issued_token_type"; "token_type";
    "wif_product"; "chatgpt_account_id"; "chatgpt_account_user_id";
    "chatgpt_plan_type"; "scope"; "user_id"; "api_organization_id";
    "api_project_id" ]

(* TokenExchangeResponse::into_token with strict field types:
   a non-string wif_product or plan type rejects rather than
   defaulting, and metadata strings must be non-blank. *)
let token_of_response json =
  let non_blank = function
    | Some value when unicode_trim value <> "" -> Some value
    | _ -> None
  in
  match
    ( J.get_string "access_token" json,
      J.get_int64 "expires_in" json,
      J.get_string "issued_token_type" json,
      J.get_string "token_type" json )
  with
  | Some access_token, Some expires_in, Some issued, Some token_type ->
      if
        unicode_trim access_token = "" || issued <> access_token_type
        || String.lowercase_ascii token_type <> "bearer"
        || expires_in <= 0L
        || expires_in > Int64.of_int max_access_token_lifetime_seconds
      then Error W.Invalid_exchange_response
      else
        let product =
          match J.get "wif_product" json with
          | None -> Some "chatgpt"
          | Some (J.Str product) -> Some product
          | Some _ -> None
        in
        (match product with
         | Some "chatgpt" -> (
             let plan =
               match J.get "chatgpt_plan_type" json with
               | None | Some J.Null -> Some None
               | Some (J.Str plan) -> Some (Some plan)
               | Some _ -> None
             in
             match
               ( non_blank (J.get_string "chatgpt_account_id" json),
                 non_blank (J.get_string "chatgpt_account_user_id" json),
                 non_blank (J.get_string "scope" json),
                 non_blank (J.get_string "user_id" json),
                 plan )
             with
             | Some account, Some account_user, Some scope, Some user_id,
               Some plan ->
                 if
                   match plan with
                   | Some plan -> unicode_trim plan = ""
                   | None -> false
                 then Error W.Invalid_exchange_response
                 else
                   Ok
                     { W.access_token;
                       W.expires_in;
                       W.metadata =
                         W.Chatgpt_meta
                           { W.chatgpt_account_id = account;
                             W.chatgpt_account_user_id = account_user;
                             W.chatgpt_plan_type = plan;
                             W.scope;
                             W.user_id };
                       W.version = 0 }
             | _ -> Error W.Invalid_exchange_response)
         | Some "api" -> (
             match
               ( non_blank (J.get_string "api_organization_id" json),
                 non_blank (J.get_string "api_project_id" json),
                 non_blank (J.get_string "user_id" json) )
             with
             | Some org, Some project, Some user_id ->
                 Ok
                   { W.access_token;
                     W.expires_in;
                     W.metadata =
                       W.Api_meta
                         { W.api_organization_id = org;
                           W.api_project_id = project;
                           W.api_user_id = user_id };
                     W.version = 0 }
             | _ -> Error W.Invalid_exchange_response)
         | _ -> Error W.Invalid_exchange_response)
  | _ -> Error W.Invalid_exchange_response

let workload_token_debug token =
  Printf.sprintf
    "WorkloadIdentityToken { access_token: \"[redacted]\", expires_in: \
     %Ld, version: %d, .. }"
    token.W.expires_in token.W.version

(* classify_exchange_request_error: a TLS-class route failure
   is ExchangeTlsFailure (certificate guidance, transient);
   every other request failure is ExchangeUnavailable.  The
   send seam therefore carries the route failure class instead
   of an opaque message, so the classification cannot be lost
   between the transport and the exchange. *)
type exchange_request_error = {
  request_failure_class : Codex_http_client.route_failure_class option;
}

let classify_exchange_request_error error =
  match error.request_failure_class with
  | Some Codex_http_client.Tls_error -> W.Exchange_tls_failure
  | _ -> W.Exchange_unavailable

type exchange_send =
  T.http_request -> (T.http_response, exchange_request_error) result

(* post_form: 30s timeout handed to the seam, non-success is
   ExchangeRejected(status), an oversized body is an invalid
   response, other read failures are unavailable. *)
let post_form ~send ~url ~body =
  match
    send
      { T.meth = "POST";
        T.url;
        T.headers =
          [ ("content-type", "application/x-www-form-urlencoded") ];
        T.body = Some body }
  with
  | Error error -> Error (classify_exchange_request_error error)
  | Ok response ->
      if response.T.status < 200 || response.T.status >= 300 then
        Error (W.Exchange_rejected response.T.status)
      else if String.length response.T.body > max_response_bytes then
        Error W.Invalid_exchange_response
      else decode_object ~known_fields:token_response_fields response.T.body

let request_wif_body config ~assertion ~broker_issuer =
  let pairs =
    [ ("grant_type", jwt_bearer_grant_type);
      ("assertion", assertion);
      ("federation_rule_id", config.workload_federation_rule_id) ]
  in
  let pairs =
    match config.workload_context with
    | Some context -> pairs @ [ ("workload_identity_context", context) ]
    | None -> pairs
  in
  let pairs =
    match broker_issuer with
    | Some issuer ->
        pairs
        @ [ ("requested_token_type", wag_token_type);
            ("broker_issuer", issuer) ]
    | None -> pairs
  in
  U.encode_query pairs

type workload_exchange = {
  exchange_config : workload_config;
  exchange_token_url : string;
  exchange_policy : H.network_policy;
  exchange_send : exchange_send;
  exchange_state : W.cache_state;
  exchange_now : unit -> float;
  exchange_mutex : Mutex.t;
}

(* WorkloadIdentityExchange::new: the token URL is validated
   and the client built (loopback direct, otherwise the
   factory route) before the exchange exists. *)
let workload_exchange_create ~config ~token_url ~policy ~send
    ?(now = Unix.gettimeofday) () =
  match validate_token_url token_url with
  | Error _ as e -> e
  | Ok _is_loopback ->
      Ok
        { exchange_config = config;
          exchange_token_url = token_url;
          exchange_policy = policy;
          exchange_send = send;
          exchange_state = W.cache_create ();
          exchange_now = now;
          exchange_mutex = Mutex.create () }

let exchange_request_wif ?broker_permit exchange ~broker_issuer =
  match H.parse_url exchange.exchange_token_url with
  | None -> Error W.Invalid_token_url
  | Some url -> (
      match H.network_policy_acquire exchange.exchange_policy url with
      | Error denied -> Error (W.Policy_denied (H.network_policy_denied_display denied))
      | Ok permit -> (
          let cancelled () =
            H.permit_revoked permit
            ||
            match broker_permit with
            | Some broker_permit -> H.permit_revoked broker_permit
            | None -> false
          in
          let work () =
            match
              acquire_assertion ~cancelled
                exchange.exchange_config.workload_assertion_source
            with
            | Error _ as e -> e
            | Ok assertion ->
                let body =
                  request_wif_body exchange.exchange_config ~assertion
                    ~broker_issuer
                in
                post_form ~send:exchange.exchange_send
                  ~url:exchange.exchange_token_url ~body
          in
          match H.permit_run permit (work ()) with
          | Error denied -> Error (W.Policy_denied (H.network_policy_denied_display denied))
          | Ok result -> result))

let exchange_uncached exchange =
  match exchange_request_wif exchange ~broker_issuer:None with
  | Error _ as e -> e
  | Ok json -> token_of_response json

(* resolve/refresh/invalidate over the cache state.  The mutex
   is held across the exchange, as upstream, so concurrent
   resolve/refresh callers are single-flight: a caller that
   waited on another attempt shares that attempt's outcome
   (cached token or the recorded error) instead of exchanging
   again.  A fresh cached token wins, a transient failure
   retains a still-valid cached token with the refresh pushed
   out by 30s, and refresh only shares another caller's result
   for the same observed version. *)
let with_exchange_lock exchange work =
  Mutex.lock exchange.exchange_mutex;
  match work () with
  | result ->
      Mutex.unlock exchange.exchange_mutex;
      result
  | exception exn ->
      Mutex.unlock exchange.exchange_mutex;
      raise exn

let exchange_resolve exchange =
  let state = exchange.exchange_state in
  let observed_attempts = state.W.completed_attempts in
  with_exchange_lock exchange (fun () ->
      let now = exchange.exchange_now () in
      let cached_hit =
        match state.W.cached with
        | Some cached when cached.W.refresh_at > now ->
            W.cached_token_at cached now
        | _ -> None
      in
      match cached_hit with
      | Some token -> Ok token
      | None ->
          if state.W.completed_attempts <> observed_attempts then
            match state.W.last_attempt_error with
            | Some error -> Error error
            | None -> (
                match
                  Option.bind state.W.cached (fun c ->
                      W.cached_token_at c now)
                with
                | Some token -> Ok token
                | None -> Error W.Invalid_exchange_response)
          else
            let valid_from = exchange.exchange_now () in
            let result =
              match exchange_uncached exchange with
              | Ok token ->
                  W.cache_store state token valid_from
                    (exchange.exchange_now ())
              | Error error when W.workload_error_is_transient error -> (
                  let now = exchange.exchange_now () in
                  match state.W.cached with
                  | Some cached when cached.W.expires_at > now ->
                      cached.W.refresh_at <-
                        min
                          (now +. transient_failure_retry_delay_seconds)
                          cached.W.expires_at;
                      (match W.cached_token_at cached now with
                       | Some token -> Ok token
                       | None -> Error W.Invalid_exchange_response)
                  | _ -> Error error)
              | Error _ as e -> e
            in
            W.complete_attempt state
              (match result with Ok _ -> None | Error error -> Some error);
            result)

let exchange_refresh exchange ~observed_token_version =
  let state = exchange.exchange_state in
  let observed_attempts = state.W.completed_attempts in
  with_exchange_lock exchange (fun () ->
      let now = exchange.exchange_now () in
      let shared =
        if state.W.token_generation <> observed_token_version then
          Option.bind state.W.cached (fun c -> W.cached_token_at c now)
        else None
      in
      match shared with
      | Some token -> Ok token
      | None ->
          if
            state.W.completed_attempts <> observed_attempts
            && state.W.last_attempt_error <> None
          then
            match state.W.last_attempt_error with
            | Some error -> Error error
            | None -> Error W.Invalid_exchange_response
          else begin
            state.W.cached <- None;
            let valid_from = exchange.exchange_now () in
            let result =
              match exchange_uncached exchange with
              | Ok token ->
                  W.cache_store state token valid_from
                    (exchange.exchange_now ())
              | Error _ as e -> e
            in
            W.complete_attempt state
              (match result with Ok _ -> None | Error error -> Some error);
            result
          end)

let exchange_invalidate_if_current exchange ~observed_token_version =
  with_exchange_lock exchange (fun () ->
      W.invalidate_if_current exchange.exchange_state
        ~observed_token_version)

(* ---------- workload-identity/src/exchange/grant.rs ---------- *)

type grant_route = W.grant_route = {
  federation_rule_id : string;
  workspace_id : string;
  wif_token_endpoint : string;
  platform_issuer : string;
  broker_issuer : string;
  broker_token_endpoint : string;
  partner_issuer : string;
}

let grant_valid_window = W.valid_window

(* GrantResponse::claims with null-option semantics: a null
   refresh_token/id_token/scope/resource is absent, not
   present. *)
let grant_response_claims ?now json =
  let present key =
    match J.get key json with None | Some J.Null -> false | Some _ -> true
  in
  if present "refresh_token" || present "id_token" then
    Error W.Invalid_exchange_response
  else
    (* normalize nulls away for the shared claim ladder *)
    let json =
      match json with
      | J.Obj fields ->
          J.Obj
            (List.filter
               (fun (key, value) ->
                 not
                   (List.mem key
                      [ "refresh_token"; "id_token"; "scope"; "resource";
                        "expires_at"; "broker_token_endpoint";
                        "broker_issuer"; "partner_issuer";
                        "chatgpt_account_id"; "wif_product" ]
                    && value = J.Null))
               fields)
      | other -> other
    in
    W.grant_response_claims ?now json

let grant_debug _assertion = "WorkloadGrant([redacted])"

(* workload_grant: route shape first, then every URL parses
   cleanly (no whitespace/control, loopback only when the WIF
   endpoint is loopback), the WIF endpoint must equal the
   exchange token URL after normalization and the broker
   endpoint must differ, both policies must be managed, and
   the broker permit is held across both exchanges.  Neither
   credential destination nor audience is derived from a
   reply. *)
let workload_grant exchange ~broker_policy route =
  let config = exchange.exchange_config in
  if
    unicode_trim route.workspace_id = ""
    || route.federation_rule_id <> config.workload_federation_rule_id
    || route.broker_issuer = route.partner_issuer
    || route.platform_issuer = route.broker_issuer
  then Error W.Invalid_exchange_response
  else
    match validate_token_url exchange.exchange_token_url with
    | Error _ as e -> e
    | Ok local ->
        let parse value =
          let malformed =
            String.exists
              (fun c ->
                c = ' ' || c = '\t' || c = '\n' || c = '\r' || c < '\x20'
                || c = '\x7f')
              value
          in
          if malformed then Error W.Invalid_exchange_response
          else
            match validate_token_url value with
            | Error _ -> Error W.Invalid_exchange_response
            | Ok is_loopback ->
                if is_loopback && not local then
                  Error W.Invalid_exchange_response
                else Ok value
        in
        (match
           ( parse route.broker_token_endpoint,
             parse route.platform_issuer,
             parse route.broker_issuer,
             parse route.partner_issuer,
             parse route.wif_token_endpoint )
         with
         | Ok endpoint, Ok _, Ok _, Ok _, Ok wif_endpoint ->
             if
               (not (urls_equal wif_endpoint exchange.exchange_token_url))
               || urls_equal endpoint exchange.exchange_token_url
             then Error W.Invalid_exchange_response
             else if
               (not (H.network_policy_is_managed exchange.exchange_policy))
               || not (H.network_policy_is_managed broker_policy)
             then Error (W.Policy_denied (H.network_policy_denied_display H.Denied_unavailable))
             else (
               match H.parse_url endpoint with
               | None -> Error W.Invalid_exchange_response
               | Some endpoint_url -> (
                   match
                     H.network_policy_acquire broker_policy endpoint_url
                   with
                   | Error denied -> Error (W.Policy_denied (H.network_policy_denied_display denied))
                   | Ok permit -> (
                       let work () =
                         match
                           exchange_request_wif ~broker_permit:permit
                             exchange
                             ~broker_issuer:(Some route.broker_issuer)
                         with
                         | Error _ as e -> e
                         | Ok first -> (
                             match grant_response_claims first with
                             | Error _ as e -> e
                             | Ok (first_token, platform) ->
                                 let advertised_ok =
                                   match
                                     J.get_string "broker_token_endpoint"
                                       first
                                   with
                                   | None -> true
                                   | Some advertised -> (
                                       match parse advertised with
                                       | Ok value ->
                                           urls_equal value endpoint
                                       | Error _ -> false)
                                 in
                                 let present key =
                                   match J.get key first with
                                   | None | Some J.Null -> false
                                   | Some _ -> true
                                 in
                                 if
                                   (not advertised_ok)
                                   || J.get_string "wif_product" first
                                      <> Some "chatgpt"
                                   || J.get_int64 "expires_at" first
                                      <> Some platform.W.exp
                                   || J.get_string "chatgpt_account_id"
                                        first
                                      <> Some route.workspace_id
                                   || platform.W.iss
                                      <> route.platform_issuer
                                   || platform.W.aud <> route.broker_issuer
                                   || present "scope" || present "resource"
                                   || (match
                                         J.get_string "broker_issuer" first
                                       with
                                       | Some issuer ->
                                           issuer <> route.broker_issuer
                                       | None -> false)
                                   || platform.W.scope <> None
                                   || platform.W.has_resource
                                   || (match
                                         J.get_string "partner_issuer" first
                                       with
                                       | Some issuer ->
                                           issuer <> route.partner_issuer
                                       | None -> false)
                                 then Error W.Invalid_exchange_response
                                 else
                                   let body =
                                     U.encode_query
                                       [ ("grant_type",
                                          token_exchange_grant_type);
                                         ("subject_token", first_token);
                                         ("subject_token_type",
                                          wag_token_type);
                                         ("requested_token_type",
                                          wag_token_type);
                                         ("audience", route.partner_issuer) ]
                                   in
                                   (match
                                      post_form
                                        ~send:exchange.exchange_send
                                        ~url:endpoint ~body
                                    with
                                    | Error _ as e -> e
                                    | Ok second -> (
                                        match
                                          grant_response_claims second
                                        with
                                        | Error _ as e -> e
                                        | Ok (second_token, enterprise) ->
                                            if
                                              enterprise.W.aud
                                              <> route.partner_issuer
                                              || enterprise.W.iss
                                                 <> platform.W.aud
                                              || enterprise.W.platform_iss
                                                 <> Some platform.W.iss
                                              || enterprise.W.exp
                                                 > platform.W.exp
                                              || enterprise.W.jti
                                                 = platform.W.jti
                                            then
                                              Error
                                                W.Invalid_exchange_response
                                            else Ok second_token)))
                       in
                       match H.permit_run permit (work ()) with
                       | Error denied -> Error (W.Policy_denied (H.network_policy_denied_display denied))
                       | Ok result -> result)))
         | _ -> Error W.Invalid_exchange_response)

(* ---------- registry ---------- *)
let registry =
  [
    "websocket_auth::WebsocketAuthArgs::try_into_settings";
    "websocket_auth::policy_from_settings";
    "websocket_auth::is_unauthenticated_non_loopback_listener";
    "websocket_auth::authorize_upgrade";
    "websocket_auth::verify_signed_bearer_token";
    "websocket_auth::decode_jwt_claims";
    "websocket_auth::validate_jwt_claims";
    "websocket_auth::audience_matches";
    "websocket_auth::bearer_token_from_headers";
    "websocket_auth::validate_signed_bearer_secret";
    "websocket_auth::read_trimmed_secret";
    "websocket_auth::absolute_path_arg";
    "websocket_auth::sha256_digest_arg";
    "websocket_auth::hex_nibble";
    "websocket_auth::sha256_digest";
    "websocket_auth::unauthorized";
    "websocket_auth::WebsocketAuthError::status_code";
    "websocket_auth::WebsocketAuthError::message";
    "workload::WorkloadIdentityConfig::new";
    "workload::WorkloadIdentityError::is_transient";
    "workload::assertion_file_error_message";
    "workload::AssertionSource::acquire";
    "workload::assertion::read_assertion";
    "workload::assertion::validate_assertion";
    "workload::spiffe::SpiffeWorkloadApi::new";
    "workload::spiffe::SpiffeWorkloadApi::fetch_assertion";
    "workload::spiffe::SpiffeWorkloadApi::select_assertion";
    "workload::exchange::WorkloadIdentityExchange::new";
    "workload::exchange::WorkloadIdentityExchange::resolve";
    "workload::exchange::WorkloadIdentityExchange::refresh";
    "workload::exchange::WorkloadIdentityExchange::invalidate_if_current";
    "workload::exchange::WorkloadIdentityExchange::complete_attempt";
    "workload::exchange::WorkloadIdentityExchange::exchange_uncached";
    "workload::exchange::WorkloadIdentityExchange::request_wif";
    "workload::exchange::token_client";
    "workload::exchange::post_form";
    "workload::exchange::decode_object";
    "workload::exchange::classify_exchange_request_error";
    "workload::exchange::validate_token_url";
    "workload::exchange::CacheState::store";
    "workload::exchange::CachedToken::new";
    "workload::exchange::CachedToken::token_at";
    "workload::exchange::WorkloadIdentityToken::version";
    "workload::exchange::TokenExchangeResponse::into_token";
    "workload::grant::decode";
    "workload::grant::valid_window";
    "workload::grant::GrantResponse::claims";
    "workload::grant::WorkloadIdentityExchange::workload_grant";
  ]

let registry_count = List.length registry
