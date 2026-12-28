(* Websocket-auth slice (unit-test round 20, config line): the
   decision bodies of websocket-auth/src/lib.rs, whose
   neighbours already live in this partition (AbsolutePathBuf
   in Codex_config_absolute_path, JWT/base64url in
   Codex_config_auth_claims_proxy_routing, HMAC/SHA-256 in
   Codex_config_layer_stack_state, constant-time compare in
   Codex_config_tls_crypto, JSON values in
   Codex_config_cloud_bundle_delivery, Rust trim in
   Codex_config_merge).

   Upstream semantics pinned here:
   - WebsocketAuthArgs::try_into_settings cross-flag guards in
     upstream order: capability-token rejects the signed-bearer
     flags before checking its token source, requires exactly
     one of token file / token sha256; signed-bearer-token
     rejects the token flags before requiring the shared-secret
     file, trims issuer/audience (blank becomes None) and
     defaults the clock skew to 30s; no mode rejects every
     mode-specific flag by presence, empty strings included.
   - Path flags go through AbsolutePathBuf::try_from, which
     absolutizes rather than requiring an absolute spelling:
     relative paths join the cwd, "~" expands against the home
     directory, dot segments normalize away.  The "must be an
     absolute path" context only surfaces when cwd lookup
     fails.
   - policy_from_settings loads credentials once: secret files
     are read as UTF-8, trimmed, and must not be empty; the
     capability token is retained only as its SHA-256 digest;
     the signed-bearer secret must be at least 32 bytes after
     trimming, checked before the u64 skew is converted to i64
     (overflow is InvalidInput).  Policy Debug redacts both
     modes.
   - authorize_upgrade: the default (no-mode) policy permits
     everything -- the listener gate
     is_unauthenticated_non_loopback_listener decides where
     that is allowed (loopback is 127.0.0.0/8 or ::1 only; a
     v4-mapped IPv6 spelling is not loopback).  With a mode,
     the Authorization header must be "Bearer <token>"
     (scheme case-insensitive, split on the first space, token
     trimmed and non-empty, header value must be ASCII);
     capability tokens compare by digest in constant time;
     signed tokens are HS256 JWTs (jsonwebtoken Validation
     with spec-claim checks off: alg must be HS256, signature
     must verify, exp is required by the claims struct) and
     then exp/nbf/issuer/audience are checked in that order
     with saturating skew arithmetic.  Every failure is 401
     with the upstream message.  Clock, cwd and home are
     injected; wrappers read the real clock.

   Reuse: modules named above; no linking outside the
   partition.  ococ has no websocket-auth surface. *)

module Abs = Codex_config_absolute_path
module PathEnv = Codex_config_path_and_shell_env
module Home = Codex_config_home_directory
module Layer = Codex_config_layer_stack_state
module Live = Codex_config_auth_claims_proxy_routing
module C = Codex_config_cloud_bundle_delivery
module Crypto = Codex_config_tls_crypto
module Merge = Codex_config_merge
module AI = Codex_config_agent_identity

let default_max_clock_skew_seconds = 30L
let min_signed_bearer_secret_bytes = 32
let invalid_authorization_header_message = "invalid authorization header"

type cli_mode = Capability_token_mode | Signed_bearer_token_mode

let cli_mode_to_string = function
  | Capability_token_mode -> "capability-token"
  | Signed_bearer_token_mode -> "signed-bearer-token"

let cli_mode_of_string = function
  | "capability-token" -> Some Capability_token_mode
  | "signed-bearer-token" -> Some Signed_bearer_token_mode
  | _ -> None

type websocket_auth_args = {
  ws_auth : cli_mode option;
  ws_token_file : string option;
  ws_token_sha256 : string option;
  ws_shared_secret_file : string option;
  ws_issuer : string option;
  ws_audience : string option;
  ws_max_clock_skew_seconds : int64 option; (* u64 upstream *)
}

type capability_token_source =
  | Token_file of { token_file : string }
  | Token_sha256 of { token_sha256 : string }

type websocket_auth_config =
  | Capability_token of { source : capability_token_source }
  | Signed_bearer_token of {
      shared_secret_file : string;
      issuer : string option;
      audience : string option;
      max_clock_skew_seconds : int64; (* u64 upstream *)
    }

type websocket_auth_settings = { config : websocket_auth_config option }

type auth_mode =
  | Mode_capability_token of { token_sha256 : string }
  | Mode_signed_bearer_token of {
      shared_secret : string;
      issuer : string option;
      audience : string option;
      max_clock_skew_seconds : int64;
    }

type websocket_auth_policy = { mode : auth_mode option }

let default_policy = { mode = None }

let policy_debug_string policy =
  match policy.mode with
  | None -> "WebsocketAuthPolicy { mode: None }"
  | Some (Mode_capability_token _) ->
      "WebsocketAuthPolicy { mode: Some(CapabilityToken { .. }) }"
  | Some (Mode_signed_bearer_token _) ->
      "WebsocketAuthPolicy { mode: Some(SignedBearerToken { .. }) }"

type websocket_auth_error = { status_code : int; message : string }

let unauthorized message = { status_code = 401; message }

let sha256_digest input = Layer.sha256_bytes input

(* ---------- args -> settings ---------- *)

let absolute_path_arg ~home ~cwd flag_name path =
  match
    Abs.from_absolute_path ~convention:PathEnv.Posix ~home ~cwd path
  with
  | Ok resolved -> Ok resolved
  | Error _ -> Error (flag_name ^ " must be an absolute path")

let sha256_digest_arg flag_name value =
  let trimmed = Merge.rust_trim value in
  let fail =
    Error (flag_name ^ " must be a 64-character hex SHA-256 digest")
  in
  if String.length trimmed <> 64 then fail
  else
    let nibble c =
      if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
      else if c >= 'a' && c <= 'f' then
        Some (Char.code c - Char.code 'a' + 10)
      else if c >= 'A' && c <= 'F' then
        Some (Char.code c - Char.code 'A' + 10)
      else None
    in
    let digest = Bytes.make 32 '\x00' in
    let rec go i =
      if i = 32 then Ok (Bytes.to_string digest)
      else
        match (nibble trimmed.[2 * i], nibble trimmed.[2 * i + 1]) with
        | Some high, Some low ->
            Bytes.set digest i (Char.chr ((high lsl 4) lor low));
            go (i + 1)
        | _ -> fail
    in
    go 0

let try_into_settings ~home ~cwd (args : websocket_auth_args) =
  let normalize = function
    | None -> None
    | Some value ->
        let trimmed = Merge.rust_trim value in
        if trimmed = "" then None else Some trimmed
  in
  match args.ws_auth with
  | Some Capability_token_mode ->
      if
        args.ws_shared_secret_file <> None || args.ws_issuer <> None
        || args.ws_audience <> None
        || args.ws_max_clock_skew_seconds <> None
      then
        Error
          "`--ws-shared-secret-file`, `--ws-issuer`, `--ws-audience`, \
           and `--ws-max-clock-skew-seconds` require `--ws-auth \
           signed-bearer-token`"
      else
        (match (args.ws_token_file, args.ws_token_sha256) with
         | Some _, Some _ ->
             Error
               "`--ws-token-file` and `--ws-token-sha256` are mutually \
                exclusive"
         | Some token_file, None -> (
             match
               absolute_path_arg ~home ~cwd "--ws-token-file" token_file
             with
             | Ok token_file ->
                 Ok
                   { config =
                       Some
                         (Capability_token
                            { source = Token_file { token_file } }) }
             | Error _ as e -> e)
         | None, Some token_sha256 -> (
             match sha256_digest_arg "--ws-token-sha256" token_sha256 with
             | Ok token_sha256 ->
                 Ok
                   { config =
                       Some
                         (Capability_token
                            { source = Token_sha256 { token_sha256 } }) }
             | Error _ as e -> e)
         | None, None ->
             Error
               "`--ws-token-file` or `--ws-token-sha256` is required \
                when `--ws-auth capability-token` is set")
  | Some Signed_bearer_token_mode ->
      if args.ws_token_file <> None || args.ws_token_sha256 <> None then
        Error
          "`--ws-token-file` and `--ws-token-sha256` require \
           `--ws-auth capability-token`, not `signed-bearer-token`"
      else
        (match args.ws_shared_secret_file with
         | None ->
             Error
               "`--ws-shared-secret-file` is required when `--ws-auth \
                signed-bearer-token` is set"
         | Some shared_secret_file -> (
             match
               absolute_path_arg ~home ~cwd "--ws-shared-secret-file"
                 shared_secret_file
             with
             | Ok shared_secret_file ->
                 Ok
                   { config =
                       Some
                         (Signed_bearer_token
                            { shared_secret_file;
                              issuer = normalize args.ws_issuer;
                              audience = normalize args.ws_audience;
                              max_clock_skew_seconds =
                                Option.value
                                  args.ws_max_clock_skew_seconds
                                  ~default:default_max_clock_skew_seconds
                            }) }
             | Error _ as e -> e))
  | None ->
      if
        args.ws_token_file <> None || args.ws_token_sha256 <> None
        || args.ws_shared_secret_file <> None || args.ws_issuer <> None
        || args.ws_audience <> None
        || args.ws_max_clock_skew_seconds <> None
      then
        Error
          "websocket auth flags require `--ws-auth capability-token` \
           or `--ws-auth signed-bearer-token`"
      else Ok { config = None }

(* ---------- policy loading ---------- *)

let io_error_kind_of_unix = function
  | Unix.ENOENT -> Home.Kind_not_found
  | Unix.EACCES | Unix.EPERM -> Home.Kind_permission_denied
  | Unix.EINVAL -> Home.Kind_invalid_input
  | _ -> Home.Kind_other

let read_trimmed_secret path =
  let read_all () =
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () ->
        let buf = Buffer.create 256 in
        let chunk = Bytes.make 4096 '\x00' in
        let rec go () =
          let n = input ic chunk 0 4096 in
          if n > 0 then begin
            Buffer.add_subbytes buf chunk 0 n;
            go ()
          end
        in
        go ();
        Buffer.contents buf)
  in
  match (try Ok (read_all ()) with Unix.Unix_error (err, _, _) ->
           Error err
         | Sys_error _ -> Error Unix.ENOENT)
  with
  | Error err ->
      Error
        (Home.io_error (io_error_kind_of_unix err)
           (Printf.sprintf "failed to read websocket auth secret %s: %s"
              path (Unix.error_message err)))
  | Ok raw ->
      if not (AI.valid_utf8 raw) then
        Error
          (Home.io_error Home.Kind_invalid_data
             (Printf.sprintf
                "failed to read websocket auth secret %s: stream did \
                 not contain valid UTF-8"
                path))
      else
        let trimmed = Merge.rust_trim raw in
        if trimmed = "" then
          Error
            (Home.io_error Home.Kind_invalid_input
               (Printf.sprintf "websocket auth secret %s must not be empty"
                  path))
        else Ok trimmed

let validate_signed_bearer_secret path shared_secret =
  if String.length shared_secret < min_signed_bearer_secret_bytes then
    Error
      (Home.io_error Home.Kind_invalid_input
         (Printf.sprintf
            "signed websocket bearer token secret %s must be at least \
             %d bytes"
            path min_signed_bearer_secret_bytes))
  else Ok ()

let policy_from_settings (settings : websocket_auth_settings) =
  match settings.config with
  | None -> Ok default_policy
  | Some (Capability_token { source }) -> (
      match source with
      | Token_sha256 { token_sha256 } ->
          Ok { mode = Some (Mode_capability_token { token_sha256 }) }
      | Token_file { token_file } -> (
          match read_trimmed_secret token_file with
          | Error _ as e -> e
          | Ok token ->
              Ok
                { mode =
                    Some
                      (Mode_capability_token
                         { token_sha256 = sha256_digest token }) }))
  | Some
      (Signed_bearer_token
         { shared_secret_file; issuer; audience;
           max_clock_skew_seconds }) -> (
      match read_trimmed_secret shared_secret_file with
      | Error _ as e -> e
      | Ok shared_secret -> (
          match
            validate_signed_bearer_secret shared_secret_file shared_secret
          with
          | Error _ as e -> e
          | Ok () ->
              (* u64 -> i64 conversion: a negative bit pattern is
                 a u64 above i64::MAX. *)
              if max_clock_skew_seconds < 0L then
                Error
                  (Home.io_error Home.Kind_invalid_input
                     "websocket auth clock skew must fit in a signed \
                      64-bit integer")
              else
                Ok
                  { mode =
                      Some
                        (Mode_signed_bearer_token
                           { shared_secret; issuer; audience;
                             max_clock_skew_seconds }) }))

(* ---------- listener gate ---------- *)

(* SocketAddr spelling -> loopback verdict.  IPv4 loopback is
   127.0.0.0/8; IPv6 loopback is ::1 only (a v4-mapped spelling
   is not loopback, matching Ipv6Addr::is_loopback). *)
let bind_address_is_loopback bind_address =
  let host =
    if String.length bind_address > 0 && bind_address.[0] = '[' then
      match String.index_opt bind_address ']' with
      | Some close -> String.sub bind_address 1 (close - 1)
      | None -> bind_address
    else
      match String.rindex_opt bind_address ':' with
      | Some colon -> String.sub bind_address 0 colon
      | None -> bind_address
  in
  if String.contains host ':' then
    (* IPv6: expand "::" and compare against ::1. *)
    let groups =
      let split s =
        if s = "" then []
        else
          List.map
            (fun g -> int_of_string_opt ("0x" ^ g))
            (String.split_on_char ':' s)
      in
      match String.split_on_char ':' host with
      | _ -> (
          (* Find the "::" gap, if any. *)
          let n = String.length host in
          let rec find_gap i =
            if i + 1 >= n then None
            else if host.[i] = ':' && host.[i + 1] = ':' then Some i
            else find_gap (i + 1)
          in
          match find_gap 0 with
          | None -> split host
          | Some gap ->
              let left = split (String.sub host 0 gap) in
              let right =
                split (String.sub host (gap + 2) (n - gap - 2))
              in
              let missing = 8 - List.length left - List.length right in
              if missing < 0 then [ None ]
              else
                left
                @ List.init missing (fun _ -> Some 0)
                @ right)
    in
    groups = [ Some 0; Some 0; Some 0; Some 0; Some 0; Some 0; Some 0;
               Some 1 ]
  else
    match String.split_on_char '.' host with
    | [ first; _; _; _ ] -> int_of_string_opt first = Some 127
    | _ -> false

let is_unauthenticated_non_loopback_listener bind_address policy =
  (not (bind_address_is_loopback bind_address)) && policy.mode = None

(* ---------- upgrade authorization ---------- *)

let bearer_token_from_headers headers =
  let raw =
    List.find_map
      (fun (name, value) ->
        if String.lowercase_ascii name = "authorization" then Some value
        else None)
      headers
  in
  match raw with
  | None -> Error (unauthorized "missing websocket bearer token")
  | Some header ->
      (* HeaderValue::to_str: visible ASCII, space and tab only. *)
      let ascii_ok =
        let rec go i =
          i = String.length header
          ||
          let c = Char.code header.[i] in
          ((c >= 0x20 && c <= 0x7e) || c = 0x09) && go (i + 1)
        in
        go 0
      in
      if not ascii_ok then
        Error (unauthorized invalid_authorization_header_message)
      else
        (match String.index_opt header ' ' with
         | None ->
             Error (unauthorized invalid_authorization_header_message)
         | Some split ->
             let scheme = String.sub header 0 split in
             let token =
               Merge.rust_trim
                 (String.sub header (split + 1)
                    (String.length header - split - 1))
             in
             if
               String.lowercase_ascii scheme <> "bearer" || token = ""
             then
               Error (unauthorized invalid_authorization_header_message)
             else Ok token)

type jwt_claims = {
  exp : int64;
  nbf : int64 option;
  iss : string option;
  aud : [ `Single of string | `Multiple of string list ] option;
}

let json_i64 = function
  | C.Json_number raw ->
      (* serde i64: integer spelling only, in range. *)
      let digits =
        if String.length raw > 0 && raw.[0] = '-' then
          String.sub raw 1 (String.length raw - 1)
        else raw
      in
      if
        digits = ""
        || not
             (String.for_all (fun c -> c >= '0' && c <= '9') digits)
      then None
      else Int64.of_string_opt raw
  | _ -> None

let claims_of_json value =
  match value with
  | C.Json_object entries ->
      let known = [ "exp"; "nbf"; "iss"; "aud" ] in
      let duplicated =
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) entries)
            > 1)
          known
      in
      if duplicated then None
      else
        let field name = List.assoc_opt name entries in
        let opt_i64 name =
          match field name with
          | None | Some C.Json_null -> Some None
          | Some v -> (
              match json_i64 v with
              | Some n -> Some (Some n)
              | None -> None)
        in
        let opt_string name =
          match field name with
          | None | Some C.Json_null -> Some None
          | Some (C.Json_string s) -> Some (Some s)
          | Some _ -> None
        in
        let aud =
          match field "aud" with
          | None | Some C.Json_null -> Some None
          | Some (C.Json_string s) -> Some (Some (`Single s))
          | Some (C.Json_array items) ->
              let rec strings acc = function
                | [] -> Some (Some (`Multiple (List.rev acc)))
                | C.Json_string s :: rest -> strings (s :: acc) rest
                | _ -> None
              in
              strings [] items
          | Some _ -> None
        in
        (match (field "exp", opt_i64 "nbf", opt_string "iss", aud) with
         | Some exp_value, Some nbf, Some iss, Some aud -> (
             match json_i64 exp_value with
             | Some exp -> Some { exp; nbf; iss; aud }
             | None -> None)
         | _ -> None)
  | _ -> None

let decode_jwt_claims token shared_secret =
  let invalid = Error (unauthorized "invalid websocket jwt") in
  match String.split_on_char '.' token with
  | [ header_b64; payload_b64; signature_b64 ] -> (
      let header_alg =
        match Live.base64_url_no_pad_decode header_b64 with
        | Error _ -> None
        | Ok bytes -> (
            match C.json_parse bytes with
            | Ok (C.Json_object entries) ->
                if
                  List.length
                    (List.filter (fun (k, _) -> k = "alg") entries)
                  > 1
                then None
                else
                  (match List.assoc_opt "alg" entries with
                   | Some (C.Json_string alg) -> Some alg
                   | _ -> None)
            | _ -> None)
      in
      match
        ( header_alg,
          Live.base64_url_no_pad_decode signature_b64,
          Live.base64_url_no_pad_decode payload_b64 )
      with
      | Some "HS256", Ok signature, Ok payload_bytes ->
          let expected =
            Layer.hmac_sha256 ~key:shared_secret
              (header_b64 ^ "." ^ payload_b64)
          in
          if not (Crypto.ct_equal expected signature) then invalid
          else
            (match C.json_parse payload_bytes with
             | Ok value -> (
                 match claims_of_json value with
                 | Some claims -> Ok claims
                 | None -> invalid)
             | Error _ -> invalid)
      | _ -> invalid)
  | _ -> invalid

let saturating_add a b =
  if b > 0L && a > Int64.sub Int64.max_int b then Int64.max_int
  else if b < 0L && a < Int64.sub Int64.min_int b then Int64.min_int
  else Int64.add a b

let saturating_sub a b =
  if b < 0L && a > Int64.add Int64.max_int b then Int64.max_int
  else if b > 0L && a < Int64.add Int64.min_int b then Int64.min_int
  else Int64.sub a b

let audience_matches aud expected =
  match aud with
  | Some (`Single actual) -> actual = expected
  | Some (`Multiple actual) -> List.exists (( = ) expected) actual
  | None -> false

let validate_jwt_claims_at ~now claims issuer audience skew =
  if now > saturating_add claims.exp skew then
    Error (unauthorized "expired websocket jwt")
  else if
    match claims.nbf with
    | Some nbf -> now < saturating_sub nbf skew
    | None -> false
  then Error (unauthorized "websocket jwt is not valid yet")
  else if
    match issuer with
    | Some expected -> claims.iss <> Some expected
    | None -> false
  then Error (unauthorized "websocket jwt issuer mismatch")
  else if
    match audience with
    | Some expected -> not (audience_matches claims.aud expected)
    | None -> false
  then Error (unauthorized "websocket jwt audience mismatch")
  else Ok ()

let verify_signed_bearer_token_at ~now token shared_secret issuer
    audience max_clock_skew_seconds =
  match decode_jwt_claims token shared_secret with
  | Error _ as e -> e
  | Ok claims ->
      validate_jwt_claims_at ~now claims issuer audience
        max_clock_skew_seconds

let authorize_upgrade_at ~now headers policy =
  match policy.mode with
  | None -> Ok ()
  | Some mode -> (
      match bearer_token_from_headers headers with
      | Error _ as e -> e
      | Ok token -> (
          match mode with
          | Mode_capability_token { token_sha256 } ->
              if
                Crypto.ct_equal token_sha256 (sha256_digest token)
              then Ok ()
              else
                Error (unauthorized "invalid websocket bearer token")
          | Mode_signed_bearer_token
              { shared_secret; issuer; audience;
                max_clock_skew_seconds } ->
              verify_signed_bearer_token_at ~now token shared_secret
                issuer audience max_clock_skew_seconds))

let authorize_upgrade headers policy =
  authorize_upgrade_at
    ~now:(Int64.of_float (Unix.time ()))
    headers policy
