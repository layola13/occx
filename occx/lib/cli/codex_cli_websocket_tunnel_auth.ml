(* Cli round-20 websocket-auth / tcp-tunnel /
   exec-server-cli body semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Flag shapes were flattened into codex_cli_spec in
   earlier rounds; this module transcribes the decision
   bodies 1:1 from upstream 52baeae:

   - websocket-auth/src/lib.rs: try_into_settings guard
     table and wording, policy_from_settings loading
     rules, is_unauthenticated_non_loopback_listener,
     authorize_upgrade (capability digest constant-time
     compare via the in-library SHA-256, signed-bearer
     JWT HS256 claims validation order and wording),
     bearer header parsing, secret-file rules.
   - tcp-tunnel/src/{lib,ssh,transport}.rs: Args guard
     relations, SetupError taxonomy/display and
     connect-rejection classification, ProxyTarget::parse
     validation order, ssh_destination (legacy target vs
     environment headers), oauth_bearer token shape,
     private token-file rules, transport Mode selection
     and race/retry plan, safe_tunnel_error redaction.
     Gateway constants copied 1:1 into code (copy rule;
     values not repeated in reports).
   - exec-server-cli/src/{lib,main,config,
     exec_server_credential,exec_server_telemetry,
     exec_server_auth}.rs: standalone entry plan,
     remote-auth mode table and host restriction,
     stdin credential frame rules and error taxonomy,
     telemetry defaults and shutdown plan, SigV4
     provider preference.  Live transports/processes
     stay integrator-owned; decisions and wording here.

   Reuse: ococ lib/cli.ml, sqrequest/ (Bun-shaped
   gateway transport) and lib/json.ml checked --
   opencode/Bun semantics, no codex tunnel/auth wording,
   nothing carried verbatim per lion criterion; no link
   to ocaml_opencode_lib.  In-library reuse:
   Codex_cli_codec_hash_primitives Sha256, Codex_cli_crypto_dispatch
   HMAC.  New-write share: 100%. *)

module P = Codex_cli_codec_hash_primitives

(* ================= websocket-auth ================= *)

let ws_default_max_clock_skew_seconds = 30
let ws_min_signed_bearer_secret_bytes = 32
let ws_invalid_authorization_header_message =
  "invalid authorization header"

type ws_auth_mode = Capability_token | Signed_bearer_token

let ws_auth_mode_wire = function
  | Capability_token -> "capability-token"
  | Signed_bearer_token -> "signed-bearer-token"

type ws_auth_args = {
  wa_mode : ws_auth_mode option;
  wa_token_file : string option;
  wa_token_sha256 : string option;
  wa_shared_secret_file : string option;
  wa_issuer : string option;
  wa_audience : string option;
  wa_max_clock_skew_seconds : int option;
}

type ws_capability_source =
  | Token_file of string (* absolute path *)
  | Token_sha256 of string (* 32-byte digest *)

type ws_auth_config =
  | Ws_capability of ws_capability_source
  | Ws_signed_bearer of {
      sb_shared_secret_file : string;
      sb_issuer : string option;
      sb_audience : string option;
      sb_max_clock_skew_seconds : int;
    }

let normalize_opt = function
  | None -> None
  | Some value ->
      let trimmed = String.trim value in
      if trimmed = "" then None else Some trimmed

let absolute_path_arg flag path =
  if String.starts_with ~prefix:"/" path then Ok path
  else
    Error
      (Printf.sprintf "%s must be an absolute path" flag)

let sha256_digest_arg flag value =
  let trimmed = String.trim value in
  if String.length trimmed <> 64 then
    Error
      (Printf.sprintf
         "%s must be a 64-character hex SHA-256 digest" flag)
  else
    match P.bytes_of_hex trimmed with
    | Some digest when String.length digest = 32 -> Ok digest
    | _ ->
        Error
          (Printf.sprintf
             "%s must be a 64-character hex SHA-256 digest"
             flag)

(* try_into_settings guard table, upstream order *)
let ws_try_into_settings args =
  match args.wa_mode with
  | Some Capability_token ->
      if
        args.wa_shared_secret_file <> None
        || args.wa_issuer <> None
        || args.wa_audience <> None
        || args.wa_max_clock_skew_seconds <> None
      then
        Error
          "`--ws-shared-secret-file`, `--ws-issuer`, \
           `--ws-audience`, and \
           `--ws-max-clock-skew-seconds` require \
           `--ws-auth signed-bearer-token`"
      else (
        match (args.wa_token_file, args.wa_token_sha256) with
        | Some _, Some _ ->
            Error
              "`--ws-token-file` and `--ws-token-sha256` \
               are mutually exclusive"
        | Some token_file, None -> (
            match
              absolute_path_arg "--ws-token-file" token_file
            with
            | Ok path -> Ok (Some (Ws_capability (Token_file path)))
            | Error e -> Error e)
        | None, Some digest -> (
            match sha256_digest_arg "--ws-token-sha256" digest with
            | Ok digest ->
                Ok (Some (Ws_capability (Token_sha256 digest)))
            | Error e -> Error e)
        | None, None ->
            Error
              "`--ws-token-file` or `--ws-token-sha256` is \
               required when `--ws-auth capability-token` \
               is set")
  | Some Signed_bearer_token ->
      if
        args.wa_token_file <> None
        || args.wa_token_sha256 <> None
      then
        Error
          "`--ws-token-file` and `--ws-token-sha256` \
           require `--ws-auth capability-token`, not \
           `signed-bearer-token`"
      else (
        match args.wa_shared_secret_file with
        | None ->
            Error
              "`--ws-shared-secret-file` is required when \
               `--ws-auth signed-bearer-token` is set"
        | Some secret_file -> (
            match
              absolute_path_arg "--ws-shared-secret-file"
                secret_file
            with
            | Error e -> Error e
            | Ok path ->
                Ok
                  (Some
                     (Ws_signed_bearer
                        {
                          sb_shared_secret_file = path;
                          sb_issuer = normalize_opt args.wa_issuer;
                          sb_audience =
                            normalize_opt args.wa_audience;
                          sb_max_clock_skew_seconds =
                            Option.value
                              args.wa_max_clock_skew_seconds
                              ~default:
                                ws_default_max_clock_skew_seconds;
                        }))))
  | None ->
      if
        args.wa_token_file <> None
        || args.wa_token_sha256 <> None
        || args.wa_shared_secret_file <> None
        || args.wa_issuer <> None
        || args.wa_audience <> None
        || args.wa_max_clock_skew_seconds <> None
      then
        Error
          "websocket auth flags require `--ws-auth \
           capability-token` or `--ws-auth \
           signed-bearer-token`"
      else Ok None

(* policy loading: secrets read once, trimmed, non-empty;
   signed-bearer secret at least 32 bytes; clock skew
   must fit i64 (checked by caller range). *)
let ws_read_trimmed_secret ~path ~raw =
  let trimmed = String.trim raw in
  if trimmed = "" then
    Error
      (Printf.sprintf
         "websocket auth secret %s must not be empty" path)
  else Ok trimmed

let ws_validate_signed_bearer_secret ~path secret =
  if String.length secret < ws_min_signed_bearer_secret_bytes
  then
    Error
      (Printf.sprintf
         "signed websocket bearer secret %s must be at \
          least %d bytes"
         path ws_min_signed_bearer_secret_bytes)
  else Ok ()

let ws_secret_read_error ~path err =
  Printf.sprintf "failed to read websocket auth secret %s: %s"
    path err

type ws_policy =
  | Ws_no_auth
  | Ws_capability_policy of string (* token sha256 digest *)
  | Ws_signed_policy of {
      sp_secret : string;
      sp_issuer : string option;
      sp_audience : string option;
      sp_max_clock_skew_seconds : int;
    }

let ws_policy_debug_name = function
  | Ws_no_auth -> "None"
  | Ws_capability_policy _ -> "CapabilityToken { .. }"
  | Ws_signed_policy _ -> "SignedBearerToken { .. }"

let is_loopback_ip ip =
  ip = "::1" || String.starts_with ~prefix:"127." ip

let is_unauthenticated_non_loopback_listener ~bind_ip policy =
  (not (is_loopback_ip bind_ip)) && policy = Ws_no_auth

type ws_auth_error = { we_status : int; we_message : string }

let unauthorized message = { we_status = 401; we_message = message }

let bearer_token_from_headers authorization =
  match authorization with
  | None -> Error (unauthorized "missing websocket bearer token")
  | Some header -> (
      match String.index_opt header ' ' with
      | None ->
          Error
            (unauthorized
               ws_invalid_authorization_header_message)
      | Some idx ->
          let scheme = String.sub header 0 idx in
          let token =
            String.trim
              (String.sub header (idx + 1)
                 (String.length header - idx - 1))
          in
          if
            String.lowercase_ascii scheme <> "bearer"
            || token = ""
          then
            Error
              (unauthorized
                 ws_invalid_authorization_header_message)
          else Ok token)

let constant_time_eq_32 a b =
  if String.length a <> 32 || String.length b <> 32 then false
  else
    let diff = ref 0 in
    for i = 0 to 31 do
      diff :=
        !diff lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    !diff = 0

type jwt_claims = {
  jc_exp : int;
  jc_nbf : int option;
  jc_iss : string option;
  jc_aud : string list option; (* single or multiple *)
}

(* validate_jwt_claims order: exp, nbf, iss, aud;
   saturating skew arithmetic upstream. *)
let validate_jwt_claims ~now claims ~issuer ~audience
    ~max_clock_skew_seconds =
  if now > claims.jc_exp + max_clock_skew_seconds then
    Error (unauthorized "expired websocket jwt")
  else if
    match claims.jc_nbf with
    | Some nbf -> now < nbf - max_clock_skew_seconds
    | None -> false
  then Error (unauthorized "websocket jwt is not valid yet")
  else if
    match issuer with
    | Some expected -> claims.jc_iss <> Some expected
    | None -> false
  then Error (unauthorized "websocket jwt issuer mismatch")
  else if
    match audience with
    | Some expected -> (
        match claims.jc_aud with
        | Some auds -> not (List.mem expected auds)
        | None -> true)
    | None -> false
  then Error (unauthorized "websocket jwt audience mismatch")
  else Ok ()

(* HS256 decode plan: jsonwebtoken Validation::new(HS256)
   with required_spec_claims cleared and exp/nbf/aud
   validation disabled (manual claims check above);
   any decode failure is "invalid websocket jwt". *)
let ws_jwt_decode_plan =
  [
    "algorithm HS256, secret as decoding key";
    "required_spec_claims cleared";
    "validate_exp/nbf/aud disabled in decoder";
    "decode failure -> 401 invalid websocket jwt";
    "manual exp/nbf/iss/aud validation with clock skew";
  ]

let authorize_upgrade ~authorization policy
    ~jwt_claims_of_token ~now =
  match policy with
  | Ws_no_auth -> Ok ()
  | Ws_capability_policy token_sha256 -> (
      match bearer_token_from_headers authorization with
      | Error e -> Error e
      | Ok token ->
          let actual = P.Sha256.digest token in
          if constant_time_eq_32 token_sha256 actual then
            Ok ()
          else
            Error
              (unauthorized "invalid websocket bearer token"))
  | Ws_signed_policy sp -> (
      match bearer_token_from_headers authorization with
      | Error e -> Error e
      | Ok token -> (
          match jwt_claims_of_token token sp.sp_secret with
          | None -> Error (unauthorized "invalid websocket jwt")
          | Some claims ->
              validate_jwt_claims ~now claims
                ~issuer:sp.sp_issuer ~audience:sp.sp_audience
                ~max_clock_skew_seconds:
                  sp.sp_max_clock_skew_seconds))

(* ================= tcp-tunnel ================= *)

let tunnel_proxy_connect_timeout_secs = 10
let tunnel_max_field_section_size = 64 * 1024
let tunnel_max_token_bytes = 64 * 1024
let tunnel_quic_head_start_ms = 250
let tunnel_quic_attempt_timeout_secs = 5
let tunnel_quic_max_idle_timeout_secs = 30
let tunnel_quic_keep_alive_secs = 10
let tunnel_bridge_buffer_bytes = 64 * 1024
let tunnel_stdin_buffer_bytes = 16 * 1024
let tunnel_duplex_buffer_bytes = 64 * 1024

(* ssh.rs gateway constants, copied 1:1 into code *)
let tunnel_public_gateway =
  "https://codex-portals.api.openai.com"

let tunnel_gateway_origins = [ tunnel_public_gateway ]

type tunnel_mode = Tunnel_auto | Tunnel_connect | Tunnel_websocket

let tunnel_mode_wire = function
  | Tunnel_auto -> "auto"
  | Tunnel_connect -> "connect"
  | Tunnel_websocket -> "websocket"

let tunnel_mode_default = Tunnel_auto

type setup_error =
  | Setup_timeout
  | Setup_rejected of int
  | Setup_connect_blocked of int
  | Setup_upgrade_rejected of int

let setup_error_display = function
  | Setup_timeout -> "SSH tunnel setup timed out"
  | Setup_upgrade_rejected status ->
      Printf.sprintf
        "WebSocket upgrade rejected with status %d" status
  | Setup_rejected status | Setup_connect_blocked status ->
      Printf.sprintf "CONNECT rejected with status %d" status

(* connect_rejection: 405/501, or 403 from a Zscaler/
   intermediary, is retryable-blocked; ordinary 403 is
   an admission decision. *)
let connect_rejection ~status ~server_header =
  if
    status = 405 || status = 501
    || (status = 403
        &&
        match server_header with
        | Some v -> String.starts_with ~prefix:"Zscaler/" v
        | None -> false)
  then Setup_connect_blocked status
  else Setup_rejected status

(* ProxyTarget::parse validation order *)
type proxy_target = {
  pt_host : string;
  pt_port : int;
  pt_authority : string;
}

let proxy_target_parse ~scheme ~username ~password_present
    ~query_present ~fragment_present ~path ~origin
    ~trusted_origins ~host ~port ~target =
  if scheme <> "https" then Error "proxy URL must use HTTPS"
  else if
    username <> "" || password_present || query_present
    || fragment_present || path <> "/"
  then Error "proxy URL must be an HTTPS origin"
  else if not (List.mem origin trusted_origins) then
    Error "proxy URL origin is not trusted"
  else if host = "" then Error "proxy URL has no host"
  else if String.contains target '@' then
    Error "CONNECT target must not contain credentials"
  else
    match String.rindex_opt target ':' with
    | None -> Error "invalid CONNECT target"
    | Some idx ->
        let authority_host = String.sub target 0 idx in
        let port_str =
          String.sub target (idx + 1)
            (String.length target - idx - 1)
        in
        (match int_of_string_opt port_str with
         | Some p when authority_host <> "" && p <> 0 ->
             Ok
               {
                 pt_host = host;
                 pt_port = Option.value port ~default:443;
                 pt_authority = target;
               }
         | _ ->
             Error
               "CONNECT target must include a nonzero port")

(* Args guard relations (clap): environment_id required
   unless target, conflicts target; port requires
   environment_id; target requires token_file, conflicts
   environment_id; transport default auto. *)
let tunnel_args_guards =
  [
    "proxy-url default = PUBLIC_GATEWAY";
    "environment-id required_unless_present target, \
     conflicts_with target";
    "port requires environment_id, NonZeroU16";
    "target requires token_file, conflicts_with \
     environment_id, SocketAddr";
    "transport value_enum default auto";
  ]

(* ssh_destination *)
type ssh_destination =
  | Legacy_target of proxy_target
  | Environment_target of proxy_target * (string * string) list

let valid_environment_id id =
  let n = String.length id in
  n >= 1 && n <= 256
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '-' || c = '_')
       id

let ssh_destination_headers ~environment_id ~port =
  [
    ("x-portals-auth-mode", "oauth");
    ("x-portals-environment-id", environment_id);
    ("x-portals-port", string_of_int (Option.value port ~default:22));
  ]

let legacy_target_valid ~is_ipv4 ~port ~token_file_present =
  is_ipv4 && port <> 0 && token_file_present

(* oauth_bearer token shape *)
let oauth_bearer_valid token =
  let unpadded =
    let rec strip s =
      if String.ends_with ~suffix:"=" s then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip token
  in
  unpadded <> ""
  && String.length token < tunnel_max_token_bytes
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "-._~+/" c)
       unpadded

let oauth_bearer_header token =
  if oauth_bearer_valid token then
    Ok ("Bearer " ^ token, true (* sensitive *))
  else Error "invalid access token"

(* private one-use token file rules *)
let token_file_decision ~is_file ~len ~unix_mode =
  if (not is_file) || len >= tunnel_max_token_bytes then
    Error "invalid private token file"
  else if unix_mode land 0o077 <> 0 then
    Error "token file must be private"
  else Ok "remove file before reading token contents"

(* run_ssh_proxy mode selection *)
let ssh_proxy_mode ~has_target mode =
  match (has_target, mode) with
  | true, Tunnel_websocket ->
      Error "WebSocket requires native OAuth"
  | true, _ -> Ok Tunnel_connect
  | false, mode -> Ok mode

(* transport open race/retry plan *)
let transport_open_plan =
  [
    "overall timeout PROXY_CONNECT_TIMEOUT (10s) -> \
     SetupError::Timeout";
    "websocket mode: TCP dial only, then admit";
    "system proxy present: TCP only (no QUIC race)";
    "auto/connect without proxy: QUIC vs TCP race, TCP \
     delayed by QUIC head start 250ms";
    "auto + HTTP/2 CONNECT blocked: single WebSocket \
     retry with cloned request";
    "request future polled only after gateway TLS \
     verification";
    "QUIC: ALPN h3, early data off, idle 30s, keepalive \
     10s, segmentation offload off on Linux";
  ]

(* safe_tunnel_error: only status survives *)
let safe_tunnel_error = function
  | Some (Setup_rejected status) ->
      setup_error_display (Setup_rejected status)
  | Some (Setup_connect_blocked status) ->
      setup_error_display (Setup_rejected status)
  | Some Setup_timeout -> setup_error_display Setup_timeout
  | Some (Setup_upgrade_rejected status) ->
      setup_error_display (Setup_upgrade_rejected status)
  | None -> "SSH tunnel stream failed"

(* ================= exec-server-cli ================= *)

let exec_server_standalone_name = "codex-exec-server"

let exec_server_standalone_plan =
  [
    "arg0 dispatch first (sandbox/filesystem helper \
     modes before argument parsing)";
    "parse ExecServerCli (flattened CliConfigOverrides + \
     ExecServerCommand), name/bin_name codex-exec-server, \
     version";
    "collect_config_overrides reparse, clap error exits";
    "legacy_keys validation, error as anyhow message";
    "command.run(paths, config_overrides)";
    "jemalloc global allocator on linux musl x86_64/\
     aarch64 only";
    "build-info initialize before run_standalone";
  ]

(* config.rs remote auth *)
let remote_auth_modes =
  [ "ApiKey"; "Chatgpt"; "ChatgptAuthTokens";
    "PersonalAccessToken" ]

(* is_supported_exec_server_remote_auth: ChatGPT or
   API-key auth only (agent identity gated separately) *)
let is_supported_remote_auth ~is_chatgpt_auth ~is_api_key_auth =
  is_chatgpt_auth || is_api_key_auth

let validate_api_key_remote_host ~scheme ~host =
  let is_loopback =
    match host with
    | None -> false
    | Some h ->
        String.lowercase_ascii h = "localhost"
        || is_loopback_ip h
  in
  let is_openai_host =
    match host with
    | None -> false
    | Some h ->
        let h = String.lowercase_ascii h in
        List.exists
          (fun domain ->
            h = domain
            || String.ends_with ~suffix:("." ^ domain) h)
          [ "openai.com"; "openai.org" ]
  in
  match host with
  | None ->
      Error "remote exec-server registration URL must \
             include a host"
  | Some _ ->
      let allowed =
        match scheme with
        | "https" -> is_loopback || is_openai_host
        | "http" -> is_loopback
        | _ -> false
      in
      if allowed then Ok ()
      else
        Error
          "remote exec-server API-key authentication is \
           restricted to HTTPS openai.com and openai.org \
           hosts and subdomains or loopback hosts"

let remote_auth_error_wordings =
  [
    "CODEX_ACCESS_TOKEN is required when \
     --use-agent-identity-auth is set";
    "Agent Identity authentication is unavailable";
    "CODEX_ACCESS_TOKEN did not provide permitted Agent \
     Identity authentication";
    "remote exec-server registration requires ChatGPT \
     authentication or API key authentication; run \
     `codex login` or set CODEX_API_KEY";
    "remote exec-server registration requires ChatGPT \
     authentication or API key authentication; Agent \
     Identity auth requires --use-agent-identity-auth";
    "ChatGPT authentication is not permitted for this \
     account";
  ]

(* ChatGPT stdin auth frame: pipe/socket only, bounded
   newline-terminated token line, account-id claim match *)
let chatgpt_stdin_max_frame_bytes = 64 * 1024

let chatgpt_stdin_wordings =
  [
    "ChatGPT token stdin must be a pipe or socket";
    "ChatGPT token stdin must be piped";
    "expected a bounded, newline-terminated ChatGPT \
     access token";
    "invalid ChatGPT access token";
    "--chatgpt-account-id does not match the token";
    "token has no ChatGPT account ID; supply \
     --chatgpt-account-id";
    "invalid ChatGPT account ID";
  ]

(* exec_server_credential.rs *)
let credential_max_frame_bytes = 16 * 1024
let credential_initial_timeout_secs = 30

type credential_error =
  | Cred_invalid_frame
  | Cred_frame_too_large
  | Cred_wrong_environment
  | Cred_expired
  | Cred_missing
  | Cred_closed
  | Cred_read
  | Cred_clock
  | Cred_initial_timeout

let credential_error_display = function
  | Cred_invalid_frame ->
      "invalid exec-server executor credential frame"
  | Cred_frame_too_large ->
      "exec-server executor credential frame exceeds the \
       size limit"
  | Cred_wrong_environment ->
      "exec-server executor credential is for a different \
       environment"
  | Cred_expired -> "exec-server executor credential is expired"
  | Cred_missing ->
      "exec-server executor credential is unavailable"
  | Cred_closed -> "exec-server executor credential pipe closed"
  | Cred_read ->
      "could not read exec-server executor credential pipe"
  | Cred_clock ->
      "could not check exec-server executor credential \
       expiration"
  | Cred_initial_timeout ->
      "timed out waiting for the initial exec-server \
       executor credential"

(* frame validation order: size, JSON shape, environment
   match, expiry against unix clock *)
let credential_frame_decision ~frame_len ~environment_matches
    ~expires_at ~now =
  if frame_len > credential_max_frame_bytes then
    Error Cred_frame_too_large
  else if not environment_matches then
    Error Cred_wrong_environment
  else if expires_at <= now then Error Cred_expired
  else Ok ()

(* exec_server_telemetry.rs *)
let telemetry_default_analytics_enabled = false

let telemetry_default_log_filter =
  "error,opentelemetry_sdk=off,opentelemetry_otlp=off"

let telemetry_otel_service_name = "codex-exec-server"
let telemetry_stderr_fallback_filter = "error"

let telemetry_wordings =
  [
    "Could not create otel exporter: {error}";
    "Could not read exec-server parent lifetime pipe";
    "Could not listen for exec-server shutdown signal: \
     {error}";
    "Stopping exec-server after its parent closed stdin";
  ]

let telemetry_shutdown_plan =
  [
    "ParentLifetime: stdin-close monitor vs detached";
    "ShutdownBehavior: signal listener (unix) / ctrl-c \
     (windows)";
    "run_until_shutdown races work against parent-close \
     and shutdown signal";
    "stderr EnvFilter from environment, fallback error";
  ]

(* exec_server_auth.rs: SigV4 provider preference *)
let sigv4_provider_plan =
  [
    "explicit profile preferred over default credential \
     chain";
    "aws_sigv4 remote transport requires the provider; \
     direct mode is the clap requires_if pair";
  ]

let tunnel_auth20_goldens_check () =
  [
    ( "ws no-mode no-flags is none",
      ws_try_into_settings
        {
          wa_mode = None;
          wa_token_file = None;
          wa_token_sha256 = None;
          wa_shared_secret_file = None;
          wa_issuer = None;
          wa_audience = None;
          wa_max_clock_skew_seconds = None;
        }
      = Ok None );
    ( "bearer header case-insensitive scheme",
      bearer_token_from_headers (Some "bearer abc")
      = Ok "abc" );
    ( "missing bearer wording",
      match bearer_token_from_headers None with
      | Error e -> e.we_status = 401
      | Ok _ -> false );
    ( "zscaler 403 is connect-blocked",
      connect_rejection ~status:403
        ~server_header:(Some "Zscaler/1.0")
      = Setup_connect_blocked 403 );
    ( "plain 403 is rejected",
      connect_rejection ~status:403 ~server_header:None
      = Setup_rejected 403 );
    ( "environment id shape",
      valid_environment_id "env-1_x"
      && not (valid_environment_id "env.1") );
    ( "oauth bearer shape",
      oauth_bearer_valid "abc-._~+/123=="
      && not (oauth_bearer_valid "a b") );
    ( "api-key host restriction",
      validate_api_key_remote_host ~scheme:"https"
        ~host:(Some "api.openai.com")
      = Ok ()
      && validate_api_key_remote_host ~scheme:"https"
           ~host:(Some "example.com")
         <> Ok () );
    ( "credential frame expiry",
      credential_frame_decision ~frame_len:10
        ~environment_matches:true ~expires_at:100 ~now:100
      = Error Cred_expired );
  ]
