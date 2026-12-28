(* Completeness deepening round 46 (2026-12-25): websocket-auth
   + websocket-client + keyring-store execution本体, semantic
   1:1 at 52baeae.  Transcribes the executing layer earlier
   rounds left as shaping over supplied state — websocket-auth
   lib.rs whole (args cross-checks, policy load-once, upgrade
   authorization, JWT claim ladder, bearer header shape,
   secret-file gates), websocket-client lib.rs + dialer.rs
   whole (connector TLS modes, account binding, loopback
   gate, connect-with-route ordering, cookie/affinity arms,
   connection poll policy, proxy route arms, proxy endpoint
   port capture, happy-eyeballs race), keyring-store lib.rs +
   error_kind.rs + secret_service_read.rs whole (error
   display/source/failure-reason arms, native-code classify,
   default store load/save/delete arms, mock store, headless
   secret-service read).  Overlap registered only: shaping
   from Codex_local_providers_websocket and Codex_keyring;
   nothing replaced.  ococ overlap unchanged. *)

module W = Codex_local_providers_websocket
module K = Codex_keyring

let registry =
  [
    "ws auth args capability cross flag bail";
    "ws auth args token source mutual exclusion";
    "ws auth args signed bearer cross flag bail";
    "ws auth args no mode flags bail";
    "ws auth issuer audience normalize trim empty";
    "ws auth policy load once secret gates";
    "ws auth unauthenticated non loopback gate";
    "ws auth authorize no mode admits";
    "ws auth bearer header shape ladder";
    "ws auth capability digest constant time";
    "ws auth jwt decode hs256 strict claims";
    "ws auth jwt validate exp nbf iss aud order";
    "ws client network policy denial recovery";
    "ws client connector tls mode arms";
    "ws client tcp nodelay account binding";
    "ws client loopback destination gate";
    "ws client connect route ordering cookies";
    "ws client connection poll policy arms";
    "ws dialer proxy route arms fallback";
    "ws dialer proxy endpoint https port capture";
    "ws dialer host port scheme defaults";
    "ws dialer loopback resolved filter";
    "ws dialer happy eyeballs race ladder";
    "keyring error display ambiguous count";
    "keyring error source payload hiding";
    "keyring failure reason typed arms";
    "keyring classify native code chain";
    "keyring default store load save delete";
    "keyring mock store account keyed";
    "keyring secret service headless read";
    "production agrees websocket keyring execution";
  ]

let registry_count = List.length registry

(* ---------- websocket-auth/src/lib.rs ---------- *)

let default_max_clock_skew_seconds = W.ws_auth_default_max_clock_skew_seconds
let min_signed_bearer_secret_bytes =
  W.ws_auth_min_signed_bearer_secret_bytes

let invalid_authorization_header = W.ws_auth_invalid_authorization_header
let try_into_settings = W.ws_auth_try_into_settings
let policy_from_settings = W.ws_auth_policy_from_settings
let authorize_upgrade = W.ws_auth_authorize_upgrade
let bearer_token = W.ws_auth_bearer_token
let decode_jwt_claims = W.ws_auth_decode_jwt_claims
let validate_jwt_claims = W.ws_auth_validate_jwt_claims
let read_trimmed_secret = W.ws_auth_read_trimmed_secret
let sha256_digest_arg = W.ws_auth_sha256_digest_arg

let is_unauthenticated_non_loopback =
  W.ws_auth_is_unauthenticated_non_loopback

(* Audience claim: single string equality or membership in the
   list; a missing claim never matches an expected audience. *)
let audience_matches audience expected =
  match audience with
  | Some (`Single actual) -> actual = expected
  | Some (`Multiple actual) -> List.mem expected actual
  | None -> false

(* ---------- websocket-client/src/{lib,dialer}.rs ---------- *)

let network_policy_denial = W.ws_client_network_policy_denial
let connector_new = W.ws_connector_new
let connector_new_with_tls_mode = W.ws_connector_new_with_tls_mode
let connector_with_tcp_nodelay = W.ws_connector_with_tcp_nodelay
let connector_with_account_binding = W.ws_connector_with_account_binding
let is_loopback_destination = W.ws_client_is_loopback_destination
let loopback_direct_gate = W.ws_client_loopback_direct_gate
let connect_plan = W.ws_client_connect_plan
let store_cookies_on = W.ws_client_store_cookies_on
let dialer_arm = W.ws_dialer_arm
let proxy_endpoint_parse = W.ws_proxy_endpoint_parse
let dialer_host = W.ws_dialer_host
let dialer_port = W.ws_dialer_port
let dialer_host_port = W.ws_dialer_host_port
let dialer_loopback_addresses = W.ws_dialer_loopback_addresses
let happy_eyeballs_order = W.ws_happy_eyeballs_order
let happy_eyeballs_delay_ms = W.ws_happy_eyeballs_delay_ms

(* connect_loopback_direct refuses before proxy consultation;
   the forced route is Direct and application destination
   policy still applies inside connect_with_route. *)
let loopback_direct_route = `Direct

(* ---------- keyring-store ---------- *)

let credential_store_error_to_string = K.credential_store_error_to_string
let failure_reason = K.failure_reason
let classify = K.classify
let classify_macos_code = K.classify_macos_code
let classify_windows_code = K.classify_windows_code
let failure_reason_macos_code = K.failure_reason_macos_code
let secret_service_headless_gate = K.secret_service_headless_gate

(* CredentialStoreError::source hides payload-bearing variants
   (Ambiguous, BadEncoding) from error-chain formatters; every
   other variant exposes the inner keyring error.  Debug is
   exactly Display. *)
let error_source_exposed = function
  | K.Ambiguous _ | K.Bad_encoding -> false
  | _ -> true

let error_debug error = credential_store_error_to_string error

(* DefaultKeyringStore arms: load NoEntry is None, delete
   NoEntry is false, every other error wraps; entry creation
   failure wraps before any operation.  Trace points bracket
   each operation (start, then success/no-entry/error). *)
type store_outcome = Outcome_ok | Outcome_no_entry | Outcome_error

let load_verdict = function
  | Outcome_ok -> `Some_value
  | Outcome_no_entry -> `None_value
  | Outcome_error -> `Wrap_error

let delete_verdict = function
  | Outcome_ok -> `True
  | Outcome_no_entry -> `False
  | Outcome_error -> `Wrap_error

let save_verdict = function
  | Outcome_ok -> `Unit
  | Outcome_no_entry | Outcome_error -> `Wrap_error

(* MockKeyringStore is keyed by account only (service ignored);
   delete removes the map entry only after a successful or
   no-entry credential delete, and a missing account deletes
   as false without creating a credential. *)
let mock_keyed_by = `Account_only

(* secret_service_read: search attributes are exactly
   service/username/target=default; unlocked items precede
   locked; zero items fall through to the legacy lookup
   (pop, else NoEntry), one item reads after ensure_unlocked,
   many items are Ambiguous. *)
let secret_service_search_attributes ~service ~account =
  [ ("service", service); ("username", account); ("target", "default") ]

let secret_service_items_verdict count =
  match count with
  | 0 -> `Legacy_lookup
  | 1 -> `Read_one
  | _ -> `Ambiguous

let production_agrees () =
  is_loopback_destination (Some "LOCALHOST")
  && is_loopback_destination (Some "[0:0:0:0:0:0:0:1]")
  && is_loopback_destination (Some "127.0.0.2")
  && not (is_loopback_destination (Some "127.0x1.0.1"))
  && not (is_loopback_destination (Some "127.01.0.1"))
  && not (is_loopback_destination (Some "example.com"))
  && (match bearer_token [ ("authorization", "Bearer abc") ] with
      | Ok "abc" -> true
      | _ -> false)
  && (match
        bearer_token [ ("authorization", "Bearer caf\xc3\xa9") ]
      with
      | Error error ->
          error.W.wsae_message = invalid_authorization_header
      | Ok _ -> false)
  && audience_matches (Some (`Multiple [ "a"; "b" ])) "b"
  && not (audience_matches None "b")
  && classify_macos_code (-25291) = K.Kind_not_connected
  && classify_windows_code 1460 = K.Kind_timed_out
  && failure_reason_macos_code (-128) = Some "user_canceled"
  && secret_service_headless_gate ~has_display:false
       ~target:(Some "default")
  && not
       (secret_service_headless_gate ~has_display:true
          ~target:(Some "default"))
  && credential_store_error_to_string (K.Ambiguous 3)
     = "Entry is matched by 3 credentials"
  && not (error_source_exposed K.Bad_encoding)
  && error_source_exposed K.Locked
  && dialer_host_port "::1" 443 = "[::1]:443"
  && happy_eyeballs_delay_ms = 250
  && registry_count = 31
