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

(* IpAddr::is_loopback: IPv4 127.0.0.0/8, IPv6 ::1 only.
   A malformed address is not loopback (fail-closed for the
   unauthenticated-listener warning). *)
let is_loopback_ip ip =
  if ip = "::1" then true
  else
    match String.split_on_char '.' ip with
    | [ a; b; c; d ] ->
        let octet s =
          s <> ""
          && String.length s <= 3
          && String.for_all (fun ch -> ch >= '0' && ch <= '9') s
          && (String.length s = 1 || s.[0] <> '0')
          && int_of_string s <= 255
        in
        octet a && octet b && octet c && octet d && a = "127"
    | _ -> false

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
let saturating_add_int a b =
  if b > 0 && a > max_int - b then max_int
  else if b < 0 && a < min_int - b then min_int
  else a + b

let validate_jwt_claims ~now claims ~issuer ~audience
    ~max_clock_skew_seconds =
  if now > saturating_add_int claims.jc_exp max_clock_skew_seconds
  then Error (unauthorized "expired websocket jwt")
  else if
    match claims.jc_nbf with
    | Some nbf ->
        now < saturating_add_int nbf (-max_clock_skew_seconds)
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

(* ---- real HS256 JWT verification (decode_jwt_claims) ----
   jsonwebtoken Validation::new(HS256): required_spec_claims
   cleared, exp/nbf/aud decoder validation off, manual claims
   check after.  Every decode failure is the same 401
   "invalid websocket jwt" -- alg confusion, tampering,
   malformed base64url/JSON and wrong-typed claims included. *)

let ws_hmac_sha256 ~key message =
  let block = 64 in
  let key =
    if String.length key > block then P.Sha256.digest key else key
  in
  let key = key ^ String.make (block - String.length key) '\x00' in
  let xor_with byte =
    String.map (fun c -> Char.chr (Char.code c lxor byte)) key
  in
  P.Sha256.digest
    (xor_with 0x5c ^ P.Sha256.digest (xor_with 0x36 ^ message))

(* URL_SAFE_NO_PAD: padding and foreign alphabets rejected. *)
let base64url_decode_nopad s =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '-' -> 62
    | '_' -> 63
    | _ -> -1
  in
  let n = String.length s in
  if n mod 4 = 1 then None
  else
    let buf = Buffer.create (n * 3 / 4 + 3) in
    let rec go i acc bits =
      if i = n then
        (* leftover bits must be zero (canonical encoding) *)
        if bits > 0 && acc land ((1 lsl bits) - 1) <> 0 then None
        else Some (Buffer.contents buf)
      else
        let v = value s.[i] in
        if v < 0 then None
        else
          let acc = (acc lsl 6) lor v and bits = bits + 6 in
          if bits >= 8 then (
            let bits = bits - 8 in
            Buffer.add_char buf
              (Char.chr ((acc lsr bits) land 0xff));
            go (i + 1) (acc land ((1 lsl bits) - 1)) bits)
          else go (i + 1) acc bits
    in
    go 0 0 0

module Jwt_json = Codex_exec_events

let jwt_json_object s =
  match Jwt_json.json_value_of_string s with
  | Ok (Jwt_json.Json_object fields) -> Some fields
  | _ -> None

(* serde derive: a known field appearing twice is an error. *)
let jwt_field fields name =
  match List.filter (fun (k, _) -> k = name) fields with
  | [] -> `Absent
  | [ (_, v) ] -> `Present v
  | _ -> `Duplicate

let jwt_i64 = function
  | Jwt_json.Json_number spelling -> (
      (* serde i64: integer spelling only, in range *)
      match Int64.of_string_opt spelling with
      | Some v
        when Int64.to_string v = spelling
             || (String.length spelling > 1
                 && spelling.[0] = '-'
                 && Int64.to_string v = spelling) ->
          Some v
      | _ -> None)
  | _ -> None

type jwt_claims_i64 = {
  jx_exp : int64;
  jx_nbf : int64 option;
  jx_iss : string option;
  jx_aud : string list option;
}

let decode_jwt_claims token shared_secret =
  let invalid = Error (unauthorized "invalid websocket jwt") in
  match String.split_on_char '.' token with
  | [ header_seg; claims_seg; signature_seg ] -> (
      match
        ( base64url_decode_nopad header_seg,
          base64url_decode_nopad claims_seg,
          base64url_decode_nopad signature_seg )
      with
      | Some header_raw, Some claims_raw, Some signature -> (
          let alg_ok =
            match jwt_json_object header_raw with
            | Some fields -> (
                match jwt_field fields "alg" with
                | `Present (Jwt_json.Json_string "HS256") -> true
                | _ -> false)
            | None -> false
          in
          let expected =
            ws_hmac_sha256 ~key:shared_secret
              (header_seg ^ "." ^ claims_seg)
          in
          if
            (not alg_ok)
            || not (constant_time_eq_32 expected signature)
          then invalid
          else
            match jwt_json_object claims_raw with
            | None -> invalid
            | Some fields -> (
                let opt_i64 name =
                  match jwt_field fields name with
                  | `Absent -> Ok None
                  | `Present Jwt_json.Json_null -> Ok None
                  | `Present v -> (
                      match jwt_i64 v with
                      | Some x -> Ok (Some x)
                      | None -> Error ())
                  | `Duplicate -> Error ()
                in
                let opt_string name =
                  match jwt_field fields name with
                  | `Absent -> Ok None
                  | `Present Jwt_json.Json_null -> Ok None
                  | `Present (Jwt_json.Json_string s) -> Ok (Some s)
                  | _ -> Error ()
                in
                let aud =
                  match jwt_field fields "aud" with
                  | `Absent -> Ok None
                  | `Present Jwt_json.Json_null -> Ok None
                  | `Present (Jwt_json.Json_string s) ->
                      Ok (Some [ s ])
                  | `Present (Jwt_json.Json_array items) ->
                      let rec strs acc = function
                        | [] -> Ok (Some (List.rev acc))
                        | Jwt_json.Json_string s :: rest ->
                            strs (s :: acc) rest
                        | _ -> Error ()
                      in
                      strs [] items
                  | _ -> Error ()
                in
                match
                  ( (match jwt_field fields "exp" with
                     | `Present v -> jwt_i64 v
                     | _ -> None),
                    opt_i64 "nbf",
                    opt_string "iss",
                    aud )
                with
                | Some exp, Ok nbf, Ok iss, Ok aud ->
                    Ok
                      {
                        jx_exp = exp;
                        jx_nbf = nbf;
                        jx_iss = iss;
                        jx_aud = aud;
                      }
                | _ -> invalid))
      | _ -> invalid)
  | _ -> invalid

let saturating_add_i64 a b =
  if b > 0L && a > Int64.sub Int64.max_int b then Int64.max_int
  else if b < 0L && a < Int64.sub Int64.min_int b then
    Int64.min_int
  else Int64.add a b

let validate_jwt_claims_i64 ~now claims ~issuer ~audience
    ~max_clock_skew_seconds =
  let now = Int64.of_int now
  and skew = Int64.of_int max_clock_skew_seconds in
  if now > saturating_add_i64 claims.jx_exp skew then
    Error (unauthorized "expired websocket jwt")
  else if
    match claims.jx_nbf with
    | Some nbf -> now < saturating_add_i64 nbf (Int64.neg skew)
    | None -> false
  then Error (unauthorized "websocket jwt is not valid yet")
  else if
    match issuer with
    | Some expected -> claims.jx_iss <> Some expected
    | None -> false
  then Error (unauthorized "websocket jwt issuer mismatch")
  else if
    match audience with
    | Some expected -> (
        match claims.jx_aud with
        | Some auds -> not (List.mem expected auds)
        | None -> true)
    | None -> false
  then Error (unauthorized "websocket jwt audience mismatch")
  else Ok ()

let verify_signed_bearer_token ~now token shared_secret ~issuer
    ~audience ~max_clock_skew_seconds =
  match decode_jwt_claims token shared_secret with
  | Error e -> Error e
  | Ok claims ->
      validate_jwt_claims_i64 ~now claims ~issuer ~audience
        ~max_clock_skew_seconds

(* authorize_upgrade with the real decoder wired in (the
   callback form above stays for classified-input callers). *)
let authorize_upgrade_real ~authorization policy ~now =
  match policy with
  | Ws_no_auth -> Ok ()
  | Ws_capability_policy token_sha256 -> (
      match bearer_token_from_headers authorization with
      | Error e -> Error e
      | Ok token ->
          if
            constant_time_eq_32 token_sha256
              (P.Sha256.digest token)
          then Ok ()
          else
            Error
              (unauthorized "invalid websocket bearer token"))
  | Ws_signed_policy sp -> (
      match bearer_token_from_headers authorization with
      | Error e -> Error e
      | Ok token ->
          verify_signed_bearer_token ~now token sp.sp_secret
            ~issuer:sp.sp_issuer ~audience:sp.sp_audience
            ~max_clock_skew_seconds:
              sp.sp_max_clock_skew_seconds)

(* policy_from_settings: credentials loaded once from disk,
   trimmed, non-empty; signed secret at least 32 bytes. *)
let ws_read_secret_file path =
  match
    (try
       let ic = open_in_bin path in
       let raw =
         Fun.protect
           ~finally:(fun () -> close_in_noerr ic)
           (fun () -> really_input_string ic (in_channel_length ic))
       in
       Ok raw
     with Sys_error msg -> Error msg)
  with
  | Error msg -> Error (ws_secret_read_error ~path msg)
  | Ok raw ->
      (* read_to_string: invalid UTF-8 is a read error *)
      let n = String.length raw in
      let rec valid i =
        if i >= n then true
        else
          let c = Char.code raw.[i] in
          let cont j =
            j < n && Char.code raw.[j] land 0xc0 = 0x80
          in
          if c < 0x80 then valid (i + 1)
          else if c >= 0xc2 && c <= 0xdf then
            cont (i + 1) && valid (i + 2)
          else if c >= 0xe0 && c <= 0xef then
            cont (i + 1) && cont (i + 2) && valid (i + 3)
          else if c >= 0xf0 && c <= 0xf4 then
            cont (i + 1) && cont (i + 2) && cont (i + 3)
            && valid (i + 4)
          else false
      in
      if valid 0 then ws_read_trimmed_secret ~path ~raw
      else
        Error
          (ws_secret_read_error ~path
             "stream did not contain valid UTF-8")

let ws_policy_from_settings config =
  match config with
  | None -> Ok Ws_no_auth
  | Some (Ws_capability (Token_sha256 digest)) ->
      Ok (Ws_capability_policy digest)
  | Some (Ws_capability (Token_file path)) -> (
      match ws_read_secret_file path with
      | Error e -> Error e
      | Ok token -> Ok (Ws_capability_policy (P.Sha256.digest token)))
  | Some
      (Ws_signed_bearer
         {
           sb_shared_secret_file;
           sb_issuer;
           sb_audience;
           sb_max_clock_skew_seconds;
         }) -> (
      match ws_read_secret_file sb_shared_secret_file with
      | Error e -> Error e
      | Ok secret -> (
          match
            ws_validate_signed_bearer_secret
              ~path:sb_shared_secret_file secret
          with
          | Error e -> Error e
          | Ok () ->
              Ok
                (Ws_signed_policy
                   {
                     sp_secret = secret;
                     sp_issuer = sb_issuer;
                     sp_audience = sb_audience;
                     sp_max_clock_skew_seconds =
                       sb_max_clock_skew_seconds;
                   })))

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


(* ---- exec-server-cli command/config bodies (unit-test
   round 21): command.rs validate_remote_transport +
   should_load_cloud_config, config.rs
   validate_api_key_remote_host (full URL),
   chatgpt_auth_from_line, executor_plugin_config gate
   order, is_supported_exec_server_remote_auth by mode.
   Live config/auth/plugin bodies stay with their owners;
   classified inputs enter here, decisions/wording 1:1. *)

type remote_transport = Noise_transport | Direct_transport

let remote_transport_wire = function
  | Noise_transport -> "noise"
  | Direct_transport -> "direct"

type exec_server_command = {
  esc_forward_connect : string option;
  esc_listen : string option;
  esc_remote : string option;
  esc_remote_transport : remote_transport;
  esc_environment_id : string option;
  esc_name : string option;
  esc_strict_config : bool;
  esc_use_agent_identity_auth : bool;
  esc_registration_bearer_stdin : bool;
  esc_executor_credential_stdin : bool;
  esc_chatgpt_token_stdin : bool;
  esc_chatgpt_account_id : string option;
  esc_aws_sigv4 : bool;
  esc_aws_profile : string option;
  esc_aws_region : string option;
  esc_aws_service : string;
  esc_exit_on_stdin_close : bool;
  esc_concurrent_requests : int;
  esc_linux_sandbox_pid_namespace : string;
}

let exec_server_command_default =
  {
    esc_forward_connect = None;
    esc_listen = None;
    esc_remote = None;
    esc_remote_transport = Noise_transport;
    esc_environment_id = None;
    esc_name = None;
    esc_strict_config = false;
    esc_use_agent_identity_auth = false;
    esc_registration_bearer_stdin = false;
    esc_executor_credential_stdin = false;
    esc_chatgpt_token_stdin = false;
    esc_chatgpt_account_id = None;
    esc_aws_sigv4 = false;
    esc_aws_profile = None;
    esc_aws_region = None;
    esc_aws_service = "execute-api";
    esc_exit_on_stdin_close = false;
    esc_concurrent_requests = 32;
    esc_linux_sandbox_pid_namespace = "isolate";
  }

(* std::net::SocketAddr::from_str: IPv4 (no leading-zero
   octets) or [IPv6] with optional %scope, u16 port
   (leading '+' accepted by Rust integer parse). *)
let socket_addr_valid v =
  let digits s =
    s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s
  in
  let port_ok p =
    let p =
      if p <> "" && p.[0] = '+' then
        String.sub p 1 (String.length p - 1)
      else p
    in
    digits p
    && (match int_of_string_opt p with
       | Some n -> n <= 65535
       | None -> false)
  in
  let ipv4_ok host =
    match String.split_on_char '.' host with
    | [ a; b; c; d ] ->
        List.for_all
          (fun o ->
            digits o
            && (String.length o = 1 || o.[0] <> '0')
            && int_of_string o <= 255)
          [ a; b; c; d ]
    | _ -> false
  in
  let hex_group g =
    g <> "" && String.length g <= 4
    && String.for_all
         (fun c ->
           (c >= '0' && c <= '9')
           || (c >= 'a' && c <= 'f')
           || (c >= 'A' && c <= 'F'))
         g
  in
  (* Count 16-bit groups; embedded IPv4 tail counts 2.
     [compressed] allows fewer than 8. *)
  let groups_ok ~compressed parts =
    let rec go count = function
      | [] -> if compressed then count < 8 else count = 8
      | [ last ] when String.contains last '.' ->
          ipv4_ok last
          && (if compressed then count + 2 < 8 else count + 2 = 8)
      | g :: rest -> hex_group g && go (count + 1) rest
    in
    go 0 parts
  in
  let ipv6_ok host =
    let host =
      match String.index_opt host '%' with
      | Some i ->
          let scope =
            String.sub host (i + 1) (String.length host - i - 1)
          in
          if digits scope then String.sub host 0 i else ""
      | None -> host
    in
    if host = "" then false
    else
      (* split on "::" (at most once) *)
      let n = String.length host in
      let rec find_dc i =
        if i + 1 >= n then None
        else if host.[i] = ':' && host.[i + 1] = ':' then Some i
        else find_dc (i + 1)
      in
      match find_dc 0 with
      | Some i ->
          let left = String.sub host 0 i in
          let right = String.sub host (i + 2) (n - i - 2) in
          let parts s =
            if s = "" then [] else String.split_on_char ':' s
          in
          (not (String.contains right ':'
                && (let rec second j =
                      j + 1 < String.length right
                      && ((right.[j] = ':' && right.[j + 1] = ':')
                          || second (j + 1))
                    in
                    second 0)))
          && groups_ok ~compressed:true (parts left @ parts right)
      | None -> groups_ok ~compressed:false
                  (String.split_on_char ':' host)
  in
  if v <> "" && v.[0] = '[' then
    match String.index_opt v ']' with
    | Some i
      when i + 2 < String.length v && v.[i + 1] = ':'
           && port_ok
                (String.sub v (i + 2) (String.length v - i - 2)) ->
        ipv6_ok (String.sub v 1 (i - 1))
    | _ -> false
  else
    match String.rindex_opt v ':' with
    | None -> false
    | Some i ->
        ipv4_ok (String.sub v 0 i)
        && port_ok (String.sub v (i + 1) (String.length v - i - 1))

(* command.rs validate_remote_transport, guard order 1:1:
   clap checks global conflicts separately on either side
   of forward, so the registration/credential pair is
   rechecked here first. *)
let validate_remote_transport cmd =
  if
    cmd.esc_registration_bearer_stdin
    && cmd.esc_executor_credential_stdin
  then
    Error
      "--registration-bearer-stdin cannot be used with \
       --executor-credential-stdin"
  else if
    cmd.esc_chatgpt_token_stdin && cmd.esc_forward_connect <> None
  then Error "--chatgpt-token-stdin cannot be used with forward"
  else if
    not
      (cmd.esc_remote = None || cmd.esc_listen = None
      || (cmd.esc_remote_transport = Noise_transport
          && cmd.esc_forward_connect = None
          && (match cmd.esc_listen with
             | Some s ->
                 String.length s > 5
                 && String.sub s 0 5 = "ws://"
                 && socket_addr_valid
                      (String.sub s 5 (String.length s - 5))
             | None -> false)))
  then
    Error
      "remote --listen requires ws://IP:PORT, Noise transport, \
       and no forward"
  else
    match (cmd.esc_remote_transport, cmd.esc_aws_sigv4) with
    | Noise_transport, true ->
        Error "--aws-sigv4 requires --remote-transport direct"
    | Direct_transport, false ->
        Error "--remote-transport direct requires --aws-sigv4"
    | Noise_transport, false | Direct_transport, true ->
        if
          cmd.esc_remote_transport = Direct_transport
          && cmd.esc_forward_connect <> None
        then
          Error "direct exec-server transport does not support forwarding"
        else Ok ()

(* command.rs should_load_cloud_config *)
let should_load_cloud_config cmd =
  cmd.esc_remote <> None
  && cmd.esc_forward_connect = None
  && not cmd.esc_executor_credential_stdin
  && not cmd.esc_registration_bearer_stdin
  && not cmd.esc_aws_sigv4
  && not cmd.esc_use_agent_identity_auth

(* Typed view of parsed matches (standalone ExecServerCli
   or `codex exec-server`): clap defaults materialise as
   occurrences, so transport/service read through. *)
let exec_server_command_of_matches (m : Codex_clap.matches) =
  let get id = Codex_clap.get_one m id in
  let flag id = Codex_clap.get_flag m id in
  {
    esc_forward_connect =
      (if List.mem "forward" m.Codex_clap.command_path then
         get "connect"
       else None);
    esc_listen = get "listen";
    esc_remote = get "exec_server_remote";
    esc_remote_transport =
      (match get "remote_transport" with
      | Some "direct" -> Direct_transport
      | _ -> Noise_transport);
    esc_environment_id = get "environment_id";
    esc_name = get "name";
    esc_strict_config = flag "exec_server_strict_config";
    esc_use_agent_identity_auth = flag "use_agent_identity_auth";
    esc_registration_bearer_stdin = flag "registration_bearer_stdin";
    esc_executor_credential_stdin = flag "executor_credential_stdin";
    esc_chatgpt_token_stdin = flag "chatgpt_token_stdin";
    esc_chatgpt_account_id = get "chatgpt_account_id";
    esc_aws_sigv4 = flag "aws_sigv4";
    esc_aws_profile = get "aws_profile";
    esc_aws_region = get "aws_region";
    esc_aws_service =
      Option.value (get "aws_service") ~default:"execute-api";
    esc_exit_on_stdin_close = flag "exit_on_stdin_close";
    esc_concurrent_requests =
      (match get "request_dispatch_mode" with
      | Some v -> Option.value (int_of_string_opt v) ~default:32
      | None -> 32);
    esc_linux_sandbox_pid_namespace =
      Option.value (get "linux_sandbox_pid_namespace")
        ~default:"isolate";
  }

(* protocol auth::AuthMode + config.rs
   is_supported_exec_server_remote_auth: ChatGPT-account
   modes (Chatgpt/ChatgptAuthTokens/PersonalAccessToken)
   or ApiKey; agent identity is gated separately. *)
type remote_auth_mode =
  | Auth_api_key
  | Auth_chatgpt
  | Auth_chatgpt_auth_tokens
  | Auth_personal_access_token
  | Auth_headers
  | Auth_agent_identity
  | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

let is_supported_remote_auth_mode = function
  | Auth_api_key | Auth_chatgpt | Auth_chatgpt_auth_tokens
  | Auth_personal_access_token ->
      true
  | Auth_headers | Auth_agent_identity | Auth_bedrock_api_key
  | Auth_bedrock_access_keys ->
      false

(* config.rs validate_api_key_remote_host over a full URL
   (url::Url::parse).  WHATWG host parsing for the shapes
   a registration URL can take: tab/newline stripping,
   special-scheme slash leniency, userinfo, percent-decoded
   lowercased domain, WHATWG IPv4 (decimal/octal/hex
   parts), bracketed IPv6.  Fail-closed: anything not
   HTTPS OpenAI domain/subdomain or loopback is rejected
   with the upstream wording. *)
let validate_api_key_remote_host_url raw =
  let restricted =
    Error
      "remote exec-server API-key authentication is restricted \
       to HTTPS openai.com and openai.org hosts and subdomains \
       or loopback hosts"
  in
  let invalid msg =
    Error ("invalid remote exec-server registration URL: " ^ msg)
  in
  (* WHATWG: remove all tab/LF/CR, trim leading/trailing
     C0-control-or-space *)
  let stripped =
    let buf = Buffer.create (String.length raw) in
    String.iter
      (fun c ->
        if c <> '\t' && c <> '\n' && c <> '\r' then
          Buffer.add_char buf c)
      raw;
    Buffer.contents buf
  in
  let trim_c0 s =
    let n = String.length s in
    let lo = ref 0 and hi = ref (n - 1) in
    while !lo < n && Char.code s.[!lo] <= 0x20 do
      incr lo
    done;
    while !hi >= !lo && Char.code s.[!hi] <= 0x20 do
      decr hi
    done;
    if !hi < !lo then "" else String.sub s !lo (!hi - !lo + 1)
  in
  let url = trim_c0 stripped in
  let scheme_end =
    let n = String.length url in
    let rec go i =
      if i >= n then None
      else
        let c = url.[i] in
        if c = ':' then if i = 0 then None else Some i
        else if
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (i > 0
              && ((c >= '0' && c <= '9') || c = '+' || c = '-'
                  || c = '.'))
        then go (i + 1)
        else None
    in
    go 0
  in
  match scheme_end with
  | None -> invalid "relative URL without a base"
  | Some i ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 i)
      in
      let rest =
        String.sub url (i + 1) (String.length url - i - 1)
      in
      let special =
        List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp"; "file" ]
      in
      (* authority present?  Special schemes tolerate
         missing/backslash slashes; non-special need //.
         Otherwise the URL has no host (cannot-be-a-base
         or path-only), which upstream reports as the
         must-include-a-host error. *)
      let authority =
        let strip_slashes s =
          let n = String.length s in
          let j = ref 0 in
          while !j < n && (s.[!j] = '/' || s.[!j] = '\\') do
            incr j
          done;
          String.sub s !j (n - !j)
        in
        if special then Some (strip_slashes rest)
        else if String.length rest >= 2 && String.sub rest 0 2 = "//"
        then Some (String.sub rest 2 (String.length rest - 2))
        else None
      in
      (match authority with
      | None ->
          Error "remote exec-server registration URL must include a host"
      | Some auth ->
          let auth =
            let cut =
              List.fold_left
                (fun acc c ->
                  match String.index_opt auth c with
                  | Some j -> min acc j
                  | None -> acc)
                (String.length auth)
                (if special then [ '/'; '\\'; '?'; '#' ]
                 else [ '/'; '?'; '#' ])
            in
            String.sub auth 0 cut
          in
          (* userinfo: last '@' wins *)
          let hostport =
            match String.rindex_opt auth '@' with
            | Some j ->
                String.sub auth (j + 1) (String.length auth - j - 1)
            | None -> auth
          in
          let host_str, port_str =
            if hostport <> "" && hostport.[0] = '[' then
              match String.index_opt hostport ']' with
              | Some j ->
                  let h = String.sub hostport 0 (j + 1) in
                  let tail =
                    String.sub hostport (j + 1)
                      (String.length hostport - j - 1)
                  in
                  if tail = "" then (h, None)
                  else if tail.[0] = ':' then
                    ( h,
                      Some
                        (String.sub tail 1 (String.length tail - 1))
                    )
                  else (h, Some "\x00invalid")
              | None -> (hostport, Some "\x00invalid")
            else
              match String.rindex_opt hostport ':' with
              | Some j ->
                  ( String.sub hostport 0 j,
                    Some
                      (String.sub hostport (j + 1)
                         (String.length hostport - j - 1)) )
              | None -> (hostport, None)
          in
          let port_ok =
            match port_str with
            | None | Some "" -> true
            | Some p ->
                String.for_all (fun c -> c >= '0' && c <= '9') p
                && (match int_of_string_opt p with
                   | Some n -> n <= 65535
                   | None -> false)
          in
          if not port_ok then invalid "invalid port number"
          else if host_str = "" then
            if special && scheme <> "file" then invalid "empty host"
            else
              Error
                "remote exec-server registration URL must include \
                 a host"
          else
            (* classify host: bracketed IPv6, WHATWG IPv4,
               or domain *)
            let percent_decode s =
              let n = String.length s in
              let buf = Buffer.create n in
              let hex c =
                if c >= '0' && c <= '9' then Char.code c - 48
                else if c >= 'a' && c <= 'f' then Char.code c - 87
                else if c >= 'A' && c <= 'F' then Char.code c - 55
                else -1
              in
              let rec go i =
                if i < n then
                  if
                    s.[i] = '%' && i + 2 < n
                    && hex s.[i + 1] >= 0 && hex s.[i + 2] >= 0
                  then (
                    Buffer.add_char buf
                      (Char.chr
                         ((hex s.[i + 1] * 16) + hex s.[i + 2]));
                    go (i + 3))
                  else (
                    Buffer.add_char buf s.[i];
                    go (i + 1))
              in
              go 0;
              Buffer.contents buf
            in
            (* WHATWG IPv4 number: 0x hex, 0-prefixed octal,
               else decimal; empty after prefix is 0 *)
            let ipv4_number part =
              let n = String.length part in
              if n = 0 then None
              else
                let radix, digits =
                  if n >= 2 && part.[0] = '0'
                     && (part.[1] = 'x' || part.[1] = 'X')
                  then (16, String.sub part 2 (n - 2))
                  else if n >= 2 && part.[0] = '0' then
                    (8, String.sub part 1 (n - 1))
                  else (10, part)
                in
                if digits = "" then Some 0L
                else
                  let value = ref 0L and ok = ref true in
                  String.iter
                    (fun c ->
                      let d =
                        if c >= '0' && c <= '9' then Char.code c - 48
                        else if c >= 'a' && c <= 'f' then
                          Char.code c - 87
                        else if c >= 'A' && c <= 'F' then
                          Char.code c - 55
                        else -1
                      in
                      if d < 0 || d >= radix then ok := false
                      else if !value <= 0xFFFFFFFFL then
                        value :=
                          Int64.add
                            (Int64.mul !value (Int64.of_int radix))
                            (Int64.of_int d))
                    digits;
                  if !ok then Some !value else None
            in
            (* Some (is_loopback) if the host ends in a
               number (WHATWG ipv4 attempt), None for a
               plain domain, Error for a failed ipv4 *)
            let ipv4_attempt host =
              let parts = String.split_on_char '.' host in
              let parts =
                match List.rev parts with
                | "" :: rest when List.length parts > 1 ->
                    List.rev rest
                | _ -> parts
              in
              if List.length parts > 4 then
                match List.rev parts with
                | last :: _ when ipv4_number last <> None ->
                    Some (Error "invalid IPv4 address")
                | _ -> None
              else
                match List.rev parts with
                | [] -> None
                | last :: _ -> (
                    match ipv4_number last with
                    | None -> None
                    | Some _ ->
                        let numbers =
                          List.map ipv4_number parts
                        in
                        if List.exists (fun o -> o = None) numbers
                        then Some (Error "invalid IPv4 address")
                        else
                          let nums =
                            List.map Option.get numbers
                          in
                          let head, tail =
                            match List.rev nums with
                            | t :: h -> (List.rev h, t)
                            | [] -> ([], 0L)
                          in
                          let tail_limit =
                            Int64.shift_left 1L
                              (8 * (5 - List.length nums))
                          in
                          if
                            List.exists (fun v -> v > 255L) head
                            || tail >= tail_limit
                          then Some (Error "invalid IPv4 address")
                          else
                            let first =
                              match nums with
                              | [ only ] ->
                                  Int64.to_int
                                    (Int64.shift_right_logical only 24)
                              | f :: _ -> Int64.to_int f
                              | [] -> 0
                            in
                            Some (Ok (first = 127)))
            in
            let classify =
              if host_str.[0] = '[' then
                let inside =
                  String.sub host_str 1 (String.length host_str - 2)
                in
                if socket_addr_valid ("[" ^ inside ^ "]:80") then
                  (* loopback iff ::1 in any spelling *)
                  let norm =
                    String.lowercase_ascii inside
                  in
                  let is_one =
                    norm = "::1" || norm = "0:0:0:0:0:0:0:1"
                    || norm = "0:0:0:0:0:0:0:0001"
                    || norm = "::0.0.0.1"
                    || norm = "0:0:0:0:0:0:0.0.0.1"
                  in
                  Ok (`Loopback is_one)
                else Error "invalid IPv6 address"
              else
                let decoded = percent_decode host_str in
                (* forbidden domain codepoints fail closed *)
                let forbidden =
                  String.exists
                    (fun c ->
                      Char.code c <= 0x20 || Char.code c = 0x7f
                      || List.mem c
                           [ '#'; '%'; '/'; ':'; '<'; '>'; '?'; '@';
                             '['; '\\'; ']'; '^'; '|' ])
                    decoded
                in
                if forbidden then Error "invalid domain character"
                else
                  let host = String.lowercase_ascii decoded in
                  match ipv4_attempt host with
                  | Some (Ok loop) -> Ok (`Loopback loop)
                  | Some (Error msg) -> Error msg
                  | None -> Ok (`Domain host)
            in
            (match classify with
            | Error msg -> invalid msg
            | Ok kind ->
                let is_loopback, is_openai =
                  match kind with
                  | `Loopback b -> (b, false)
                  | `Domain host ->
                      ( host = "localhost",
                        List.exists
                          (fun domain ->
                            host = domain
                            || String.ends_with
                                 ~suffix:("." ^ domain) host)
                          [ "openai.com"; "openai.org" ] )
                in
                let allowed =
                  match scheme with
                  | "https" -> is_loopback || is_openai
                  | "http" -> is_loopback
                  | _ -> false
                in
                if allowed then Ok () else restricted))

(* config.rs chatgpt_auth_from_line + login
   parse_chatgpt_jwt_claims (payload-only decode; the
   upstream split takes the first three segments and
   ignores any tail). *)
type chatgpt_stdin_auth = {
  csa_token : string;
  csa_account_id : string;
  csa_plan_override : string option;
}

let chatgpt_jwt_account_claim token =
  let opt_string_field fields name =
    match jwt_field fields name with
    | `Absent -> Ok None
    | `Duplicate -> Error ()
    | `Present Jwt_json.Json_null -> Ok None
    | `Present (Jwt_json.Json_string s) -> Ok (Some s)
    | `Present _ -> Error ()
  in
  match String.split_on_char '.' token with
  | header :: payload :: signature :: _rest
    when header <> "" && payload <> "" && signature <> "" -> (
      match base64url_decode_nopad payload with
      | None -> Error ()
      | Some raw -> (
          match jwt_json_object raw with
          | None -> Error ()
          | Some fields -> (
              (* IdClaims serde shape: known fields typed,
                 duplicates rejected, unknowns ignored *)
              let email = opt_string_field fields "email" in
              let profile =
                match
                  jwt_field fields "https://api.openai.com/profile"
                with
                | `Absent -> Ok ()
                | `Duplicate -> Error ()
                | `Present Jwt_json.Json_null -> Ok ()
                | `Present (Jwt_json.Json_object pf) -> (
                    match opt_string_field pf "email" with
                    | Ok _ -> Ok ()
                    | Error () -> Error ())
                | `Present _ -> Error ()
              in
              let auth =
                match
                  jwt_field fields "https://api.openai.com/auth"
                with
                | `Absent -> Ok None
                | `Duplicate -> Error ()
                | `Present Jwt_json.Json_null -> Ok None
                | `Present (Jwt_json.Json_object af) ->
                    let plan = opt_string_field af "chatgpt_plan_type" in
                    let user = opt_string_field af "chatgpt_user_id" in
                    let user2 = opt_string_field af "user_id" in
                    let account =
                      opt_string_field af "chatgpt_account_id"
                    in
                    let fedramp =
                      match
                        jwt_field af "chatgpt_account_is_fedramp"
                      with
                      | `Absent -> Ok ()
                      | `Duplicate -> Error ()
                      | `Present (Jwt_json.Json_bool _) -> Ok ()
                      | `Present _ -> Error ()
                    in
                    (match (plan, user, user2, account, fedramp) with
                    | Ok _, Ok _, Ok _, Ok account_id, Ok () ->
                        Ok account_id
                    | _ -> Error ())
                | `Present _ -> Error ()
              in
              match (email, profile, auth) with
              | Ok _, Ok (), Ok account_id -> Ok account_id
              | _ -> Error ())))
  | _ -> Error ()

let chatgpt_auth_from_line line account_id =
  let graphic s =
    s <> ""
    && String.for_all
         (fun c -> Char.code c >= 0x21 && Char.code c <= 0x7e)
         s
  in
  let n = String.length line in
  if n = 0 || line.[n - 1] <> '\n' then
    Error
      "expected a bounded, newline-terminated ChatGPT access token"
  else
    let token = String.sub line 0 (n - 1) in
    let token =
      let m = String.length token in
      if m > 0 && token.[m - 1] = '\r' then
        String.sub token 0 (m - 1)
      else token
    in
    if not (graphic token) then
      Error "invalid ChatGPT access token"
    else
      match chatgpt_jwt_account_claim token with
      | Error () -> Error "invalid ChatGPT access token"
      | Ok claimed_id -> (
          match (account_id, claimed_id) with
          | Some id, Some claim when id <> claim ->
              Error "--chatgpt-account-id does not match the token"
          | _ ->
              let plan_override =
                if claimed_id = None then Some "unknown" else None
              in
              (match
                 match account_id with
                 | Some _ as a -> a
                 | None -> claimed_id
               with
              | None ->
                  Error
                    "token has no ChatGPT account ID; supply \
                     --chatgpt-account-id"
              | Some account ->
                  if not (graphic account) then
                    Error "invalid ChatGPT account ID"
                  else
                    Ok
                      {
                        csa_token = token;
                        csa_account_id = account;
                        csa_plan_override = plan_override;
                      }))

(* config.rs executor_plugin_config gate order over
   classified config inputs (config load / runtime setup
   bodies are other tracks'): a project layer forces a
   rebuild without project context (failure disables
   reconcile, never downgrades); then plugins-enabled
   and managed config-server application gate; then
   runtime auth setup (an unusable installation_id
   disables reconcile for both assertion modes). *)
type executor_reconcile_inputs = {
  eri_has_project_layer : bool;
  eri_account_config_load_ok : bool;
  eri_plugins_enabled : bool;
  eri_config_server_applied_ok : bool;
  eri_runtime_setup_ok : bool;
}

let executor_plugin_config_enabled inputs =
  if inputs.eri_has_project_layer
     && not inputs.eri_account_config_load_ok
  then false
  else if
    (not inputs.eri_plugins_enabled)
    || not inputs.eri_config_server_applied_ok
  then false
  else inputs.eri_runtime_setup_ok

(* Startup plugins value sees the trusted project layer
   (cli override wins); the executor rebuild drops the
   project layer (cli override still wins, else home). *)
let reconcile_plugins_enabled ~home ~project ~cli_override
    ~executor =
  match cli_override with
  | Some v -> v
  | None -> if executor then home else project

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
