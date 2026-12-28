(* Semantics behind the config track's injection points: the
   callback shapes and outcome classification for the HTTP
   transport, OAuth session manager and keyring store, plus the
   CoreFoundation and Windows owner/ACL probes.  The sockets,
   browser/device sign-in, OS keyring and FFI themselves belong
   to the provider/auth/exec-server tracks (upstream separates
   them into http-client, backend-client, login, keyring-store
   and windows-sandbox crates); what config decides from their
   outcomes is transcribed here so an injected implementation
   only has to produce these shapes.

   Upstream correspondence (baseline 52baeae):
   - NetworkPolicyDenied / DestinationPolicy::allows:
     http-client/src/network_policy.rs (wording verbatim)
   - TransportError + Retry-After capture:
     http-client/src/error.rs, http-client/src/retry_after.rs
   - RequestError::status / is_unauthorized and
     is_runtime_auth_denial: backend-client/src/client.rs,
     protocol/src/error.rs
   - bundle_request_error classification:
     cloud-config/src/backend.rs (via Codex_config_cloud_bundle_delivery)
   - OAuthSessionError wording + session manager callback
     shape: login/src/oauth_session.rs; io-kind classification
     in cloud-config/src/config_server.rs (auth_io_error /
     auth_request_error, via Codex_config_cloud_bundle_delivery)
   - KeyringStore trait, CredentialStoreError display /
     failure_reason / io-kind classification:
     keyring-store/src/lib.rs, keyring-store/src/error_kind.rs
   - CFPreferences forced-string protocol:
     config/src/loader/macos.rs (via Codex_config_layer_stack_state)
   - Windows namespace probe + DACL/owner semantics:
     config/src/loader/windows.rs,
     windows-sandbox-rs/src/acl.rs

   Reuse note: ococ sqrequest owns a real HTTP/TLS transport
   with opencode gateway semantics (lion criterion: surface
   rewritten; the transport itself is the provider track's to
   inject), ococ lib/platform.ml has no CoreFoundation or
   Windows ACL probes, and ococ auth storage is file-based, so
   these shapes are new code over the classifications already
   carried in Codex_config_cloud_bundle_delivery / Codex_config_layer_stack_state.  On
   Linux the macOS/Windows probes are inert exactly as
   upstream: macos.rs/windows.rs are not compiled there, and
   the Linux arms below return the no-layer / missing results
   without touching any FFI. *)

module Cloud = Codex_config_cloud_bundle_delivery
module State = Codex_config_layer_stack_state

(* ---------- network policy (http-client) ---------- *)

type network_policy_denied =
  | Policy_unavailable
  | Policy_destination
  | Policy_revoked
  | Policy_unsupported_transport

let network_policy_denied_message = function
  | Policy_unavailable -> "application network policy is unavailable"
  | Policy_destination ->
      "destination denied by application network policy"
  | Policy_revoked -> "application network permission was revoked"
  | Policy_unsupported_transport ->
      "this SDK transport is disabled by application network restrictions"

(* DestinationPolicy: unrestricted, or HTTPS/WSS to exact
   normalized hosts only (one trailing dot stripped) *)
type destination_policy =
  | Destination_unrestricted
  | Destination_restricted of string list (* allowed hosts *)

let destination_policy_allows policy ~scheme ~host =
  match policy with
  | Destination_unrestricted -> true
  | Destination_restricted allowed_hosts ->
      (scheme = "https" || scheme = "wss")
      &&
      match host with
      | None -> false
      | Some host ->
          let host =
            if
              String.length host > 0
              && host.[String.length host - 1] = '.'
            then String.sub host 0 (String.length host - 1)
            else host
          in
          List.mem host allowed_hosts

(* ---------- HTTP transport callback shape ---------- *)

type http_request = {
  method_ : string;
  url : string;
  headers : (string * string) list;
  body : string option;
  timeout_ms : int option;
}

type http_response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

(* TransportError (http-client/src/error.rs), Display verbatim *)
type transport_error =
  | Transport_policy of network_policy_denied
  | Transport_http of {
      status : int;
      url : string option;
      headers : (string * string) list option;
      body : string option;
      retry_after_secs : float option;
    }
  | Transport_retry_limit
  | Transport_timeout
  | Transport_connection of string
  | Transport_network of string
  | Transport_build of string
  | Transport_response_too_large of { max_bytes : int }

let transport_error_message = function
  | Transport_policy denied -> network_policy_denied_message denied
  | Transport_http { status; body; _ } ->
      Printf.sprintf "http %d: %s" status
        (match body with
        | None -> "None"
        | Some body -> Printf.sprintf "Some(%s)" (Codex_toml.rust_debug_string body))
  | Transport_retry_limit -> "retry limit reached"
  | Transport_timeout -> "timeout"
  | Transport_connection message ->
      Printf.sprintf "connection failed: %s" message
  | Transport_network message ->
      Printf.sprintf "network error: %s" message
  | Transport_build message ->
      Printf.sprintf "request build error: %s" message
  | Transport_response_too_large { max_bytes } ->
      Printf.sprintf "response body exceeds the %d byte limit"
        max_bytes

(* Retry-After: nonnegative delay-seconds, or an HTTP date
   measured against [now] epoch seconds; a past date is a
   zero delay, an unparseable value is no advice.  Captured
   once at receipt upstream so the deadline does not restart
   when the error changes hands.  httpdate accepts all three
   HTTP-date formats (IMF-fixdate, RFC 850, asctime) and
   validates the calendar fields; a delay so large that
   Instant::checked_add overflows is no advice, not a
   far-future deadline. *)
let retry_after_delay_secs ~now value =
  let value = String.trim value in
  if
    value <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') value
  then
    (* u64 parse, then checked_add on the monotonic clock:
       anything past the i64-second horizon overflows. *)
    let digits =
      let rec strip i =
        if i < String.length value - 1 && value.[i] = '0' then
          strip (i + 1)
        else String.sub value i (String.length value - i)
      in
      strip 0
    in
    if
      String.length digits > 19
      || (String.length digits = 19
          && digits > "9223372036854775807")
    then None
    else float_of_string_opt value
  else
    let months =
      [ ("Jan", 1); ("Feb", 2); ("Mar", 3); ("Apr", 4);
        ("May", 5); ("Jun", 6); ("Jul", 7); ("Aug", 8);
        ("Sep", 9); ("Oct", 10); ("Nov", 11); ("Dec", 12) ]
    in
    let weekdays_short =
      [ "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat"; "Sun" ]
    in
    let weekdays_long =
      [ "Monday"; "Tuesday"; "Wednesday"; "Thursday"; "Friday";
        "Saturday"; "Sunday" ]
    in
    let two_digits text =
      if
        String.length text = 2
        && String.for_all (fun c -> c >= '0' && c <= '9') text
      then int_of_string_opt text
      else None
    in
    let time_of_day text =
      match String.split_on_char ':' text with
      | [ h; m; s ] -> (
          match (two_digits h, two_digits m, two_digits s) with
          | Some h, Some m, Some s -> Some (h, m, s)
          | _ -> None)
      | _ -> None
    in
    let fields =
      (* IMF-fixdate: "Sun, 06 Nov 1994 08:49:37 GMT" *)
      (try
         Scanf.sscanf value "%s@, %s %s %s %s GMT"
           (fun weekday day month year time ->
             if
               List.mem weekday weekdays_short
               && String.length year = 4
             then
               match
                 ( two_digits day, List.assoc_opt month months,
                   int_of_string_opt year, time_of_day time )
               with
               | Some d, Some mo, Some y, Some t -> Some (d, mo, y, t)
               | _ -> None
             else None)
       with _ -> None)
    in
    let fields =
      match fields with
      | Some _ as hit -> hit
      | None ->
          (* RFC 850: "Sunday, 06-Nov-94 08:49:37 GMT"; the
             two-digit year pivots at 70 (httpdate). *)
          (try
             Scanf.sscanf value "%s@, %s %s GMT"
               (fun weekday date time ->
                 if List.mem weekday weekdays_long then
                   match String.split_on_char '-' date with
                   | [ day; month; year ] -> (
                       match
                         ( two_digits day,
                           List.assoc_opt month months,
                           two_digits year, time_of_day time )
                       with
                       | Some d, Some mo, Some y, Some t ->
                           Some
                             ( d, mo,
                               (if y >= 70 then 1900 + y else 2000 + y),
                               t )
                       | _ -> None)
                   | _ -> None
                 else None)
           with _ -> None)
    in
    let fields =
      match fields with
      | Some _ as hit -> hit
      | None ->
          (* asctime: "Sun Nov  6 08:49:37 1994" (the day is
             space-padded, so split on runs of spaces). *)
          let tokens =
            String.split_on_char ' ' value
            |> List.filter (fun t -> t <> "")
          in
          (match tokens with
           | [ weekday; month; day; time; year ]
             when List.mem weekday weekdays_short
                  && String.length year = 4 -> (
               let day =
                 if String.length day = 1 then two_digits ("0" ^ day)
                 else two_digits day
               in
               match
                 ( day, List.assoc_opt month months,
                   int_of_string_opt year, time_of_day time )
               with
               | Some d, Some mo, Some y, Some t -> Some (d, mo, y, t)
               | _ -> None)
           | _ -> None)
    in
    match fields with
    | None -> None
    | Some (day, month, year, (hour, minute, second)) ->
        let leap =
          year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
        in
        let days_in_month =
          match month with
          | 2 -> if leap then 29 else 28
          | 4 | 6 | 9 | 11 -> 30
          | _ -> 31
        in
        if
          day < 1 || day > days_in_month || hour > 23 || minute > 59
          || second > 60
        then None
        else
          (* days from civil (Howard Hinnant's algorithm) *)
          let y = if month <= 2 then year - 1 else year in
          let era = if y >= 0 then y else y - 399 in
          let era = era / 400 in
          let yoe = y - (era * 400) in
          let mp = (month + 9) mod 12 in
          let doy = ((153 * mp) + 2) / 5 + day - 1 in
          let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
          let days = (era * 146097) + doe - 719468 in
          let epoch =
            float_of_int
              ((days * 86400) + (hour * 3600) + (minute * 60) + second)
          in
          Some (max 0.0 (epoch -. now))

let retry_after_of_headers ~now headers =
  match
    List.find_opt
      (fun (name, _) ->
        String.lowercase_ascii name = "retry-after")
      headers
  with
  | None -> None
  | Some (_, value) -> retry_after_delay_secs ~now value

(* the injected transport: one request, one outcome; policy
   denial is deterministic and distinct from retryable network
   failure, exactly as upstream separates them *)
type http_transport = {
  send : http_request -> (http_response, transport_error) result;
}

(* is_runtime_auth_denial (protocol/src/error.rs): 401/403 with
   a terminal runtime identity error code, from the explicit
   identity_error_code or the body's /error/code *)
let runtime_auth_denial_terminal_codes =
  [
    "runtime_assertion_invalid";
    "runtime_instance_paused";
    "runtime_instance_revoked";
    "invalid_agent_instance_assertion";
  ]

let rec body_error_code body =
  (* minimal /error/code extraction over the JSON body *)
  let find_sub needle =
    let n = String.length body and m = String.length needle in
    let rec go i =
      if i + m > n then None
      else if String.sub body i m = needle then Some (i + m)
      else go (i + 1)
    in
    go 0
  in
  match find_sub "\"code\"" with
  | None -> None
  | Some pos -> (
      match find_sub_from body ":" pos with
      | None -> None
      | Some pos ->
          let rec skip_ws i =
            if
              i < String.length body
              && (body.[i] = ' ' || body.[i] = '\t'
                 || body.[i] = '\n' || body.[i] = '\r')
            then skip_ws (i + 1)
            else i
          in
          let pos = skip_ws pos in
          if pos < String.length body && body.[pos] = '"' then
            match String.index_from_opt body (pos + 1) '"' with
            | Some end_pos ->
                Some (String.sub body (pos + 1) (end_pos - pos - 1))
            | None -> None
          else None)

and find_sub_from text needle start =
  let n = String.length text and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub text i m = needle then Some (i + m)
    else go (i + 1)
  in
  go start

let is_runtime_auth_denial ~status ~body ~identity_error_code =
  if status <> 401 && status <> 403 then false
  else
    let is_terminal = function
      | Some code -> List.mem code runtime_auth_denial_terminal_codes
      | None -> false
    in
    is_terminal identity_error_code
    || is_terminal (body_error_code body)

(* RequestError (backend-client): status and unauthorized
   classification feeding bundle_request_error *)
type backend_request_error =
  | Backend_policy of network_policy_denied
  | Backend_unexpected_status of {
      method_ : string;
      url : string;
      status : int;
      content_type : string;
      body : string;
      identity_error_code : string option;
    }
  | Backend_other of string

let backend_request_error_status = function
  | Backend_unexpected_status { status; _ } -> Some status
  | Backend_policy _ | Backend_other _ -> None

let backend_request_error_is_unauthorized = function
  | Backend_unexpected_status { status; body; identity_error_code; _ }
    ->
      status = 401
      && not
           (is_runtime_auth_denial ~status ~body
              ~identity_error_code)
  | Backend_policy _ | Backend_other _ -> false

let backend_request_error_message = function
  | Backend_policy denied -> network_policy_denied_message denied
  | Backend_unexpected_status
      { method_; url; status; content_type; body; _ } ->
      Printf.sprintf "%s %s failed: %d; content-type=%s; body=%s"
        method_ url status content_type body
  | Backend_other message -> message

(* bundle fetch outcome classification (backend.rs
   bundle_request_error over the injected client) *)
let classify_bundle_fetch_error error =
  Cloud.bundle_request_error_of_response
    ~policy_denied:
      (match error with
      | Backend_policy denied ->
          Some (network_policy_denied_message denied)
      | _ -> None)
    ~status_code:(backend_request_error_status error)
    ~unauthorized:(backend_request_error_is_unauthorized error)

(* ---------- OAuth session callback shape ---------- *)

(* OAuthSessionError (login/src/oauth_session.rs), wording
   verbatim; the manager resolves/persists an access token
   without knowing how the consumer uses it *)
type oauth_session_error =
  | Oauth_login_required
  | Oauth_device_login_required
  | Oauth_login_in_progress

let oauth_session_error_message = function
  | Oauth_login_required ->
      "Gateway sign-in required. Choose Sign in or Reconnect, then retry your request"
  | Oauth_device_login_required ->
      "Gateway sign-in required. Start a new interactive session with `codex` to sign in, then retry.\n\nIf you use `[model_providers.<id>.gateway_oauth]` and sign-in doesn't start, try `codex --no-daemon`."
  | Oauth_login_in_progress ->
      "Another sign-in for this credential is in progress. Finish or cancel it, then retry."

(* io::ErrorKind classification at the config-server boundary:
   LoginRequired surfaces as the login-required load error;
   PermissionDenied / InvalidInput / InvalidData are fatal
   auth failures; anything else is retryable (auth recovery
   when recovering, plain request retry otherwise) *)
type io_error_kind =
  | Io_permission_denied
  | Io_invalid_input
  | Io_invalid_data
  | Io_not_connected
  | Io_would_block
  | Io_unsupported
  | Io_timed_out
  | Io_other

let oauth_error_kind = function
  | Oauth_login_required -> Cloud.Session_login_required
  | Oauth_device_login_required -> Cloud.Session_login_required
  | Oauth_login_in_progress -> Cloud.Session_other "login in progress"

let oauth_io_error_kind = function
  | Cloud.Session_login_required -> Io_permission_denied
  | Cloud.Session_permission_denied -> Io_permission_denied
  | Cloud.Session_invalid_input -> Io_invalid_input
  | Cloud.Session_invalid_data -> Io_invalid_data
  | Cloud.Session_other _ -> Io_other

(* the injected session manager: resolve a token for the
   configured session, reject stored credentials after a 401
   (recover_auth), and report identity for cache namespacing;
   tokens never enter config files or logs *)
type oauth_session_manager = {
  resolve_token :
    Codex_config_model_provider.oauth_session_config ->
    (string, Cloud.oauth_session_error_kind) result;
  reject_credentials :
    Codex_config_model_provider.oauth_session_config -> bool;
  authorization_id :
    Codex_config_model_provider.oauth_session_config ->
    string option;
}

(* ---------- keyring callback shape ---------- *)

(* keyring::Error variants the store surfaces; Ambiguous and
   BadEncoding payloads are never exposed to error-chain
   formatters upstream (source() is None for them) *)
(* PlatformFailure / NoStorageAccess / Invalid carry the
   keyring crate's full Display (the native source text is
   part of it: "Platform secure storage failure: <source>");
   the int option is the captured native code, used only
   for failure_reason / io-kind classification.  Display
   spellings cross-checked against the provider line's
   verified keyring surface. *)
type keyring_error =
  | Keyring_no_entry
  | Keyring_ambiguous of int (* matching credential count *)
  | Keyring_bad_encoding
  | Keyring_too_long of string * int (* attribute, limit *)
  | Keyring_platform_failure of string * int option
  | Keyring_no_storage_access of string * int option
  | Keyring_invalid of string (* full Display *)
  | Keyring_other of string

let keyring_error_message = function
  | Keyring_no_entry -> "No matching entry found in secure storage"
  | Keyring_ambiguous count ->
      Printf.sprintf "Entry is matched by %d credentials" count
  | Keyring_bad_encoding -> "Data is not UTF-8 encoded"
  | Keyring_too_long (attribute, limit) ->
      Printf.sprintf
        "%s is longer than the platform limit of %d" attribute limit
  | Keyring_platform_failure (message, _)
  | Keyring_no_storage_access (message, _)
  | Keyring_invalid message
  | Keyring_other message ->
      message

(* failure_reason telemetry tags (keyring-store/src/lib.rs):
   typed errors only, never credential payloads; the macOS
   native codes are errSecDuplicateItem /
   errSecInteractionNotAllowed / errSecUserCanceled *)
let keyring_failure_reason = function
  | Keyring_bad_encoding -> Some "bad_encoding"
  | Keyring_ambiguous _ -> Some "ambiguous"
  | Keyring_too_long _ -> Some "too_long"
  | Keyring_platform_failure (_, Some (-25299))
  | Keyring_no_storage_access (_, Some (-25299)) ->
      Some "duplicate_entry"
  | Keyring_platform_failure (_, Some (-25308))
  | Keyring_no_storage_access (_, Some (-25308)) ->
      Some "interaction_not_allowed"
  | Keyring_platform_failure (_, Some (-128))
  | Keyring_no_storage_access (_, Some (-128)) ->
      Some "user_canceled"
  | _ -> None

(* io-kind classification (keyring-store/src/error_kind.rs):
   reliable native failures only; Ambiguous stays Other because
   NoStorageAccess alone does not prove a locked store.
   [native] is the platform error the callback captured:
   macOS Security framework code, Linux secret-service state,
   or Windows error code. *)
type keyring_native_error =
  | Native_macos_security of int
  | Native_linux_secret_service_locked
  | Native_linux_secret_service_unavailable
  | Native_windows of int
  | Native_io of io_error_kind

let keyring_io_error_kind = function
  | Native_io kind -> kind
  | Native_macos_security code -> (
      match code with
      | -25291 -> Io_not_connected (* errSecNotAvailable *)
      | -25292 | -25293 -> Io_permission_denied
      (* errSecReadOnly / errSecAuthFailed *)
      | -4 -> Io_unsupported (* errSecUnimplemented *)
      | _ -> Io_other)
  | Native_linux_secret_service_locked -> Io_would_block
  | Native_linux_secret_service_unavailable -> Io_not_connected
  | Native_windows code -> (
      match code with
      | 1312 -> Io_not_connected (* ERROR_NO_SUCH_LOGON_SESSION *)
      | 5 -> Io_permission_denied (* ERROR_ACCESS_DENIED *)
      | 50 -> Io_unsupported (* ERROR_NOT_SUPPORTED *)
      | 1460 -> Io_timed_out (* ERROR_TIMEOUT *)
      | _ -> Io_other)

(* KeyringStore trait shape: load maps NoEntry to None, delete
   maps NoEntry to false; every other error propagates *)
type keyring_store = {
  keyring_load :
    service:string ->
    account:string ->
    (string option, keyring_error) result;
  keyring_save :
    service:string ->
    account:string ->
    value:string ->
    (unit, keyring_error) result;
  keyring_delete :
    service:string -> account:string -> (bool, keyring_error) result;
}

let keyring_load_result = function
  | Ok password -> Ok (Some password)
  | Error Keyring_no_entry -> Ok None
  | Error error -> Error error

let keyring_delete_result = function
  | Ok () -> Ok true
  | Error Keyring_no_entry -> Ok false
  | Error error -> Error error

(* credentials-store selection (oauth_session.rs): keyring is
   the default and is skipped in serialization; file store is
   plaintext under $CODEX_HOME/secrets/gateway_oauth.json *)
let oauth_credentials_store_is_default = function
  | Codex_config_model_provider.Keyring -> true
  | Codex_config_model_provider.File -> false

let gateway_oauth_file_store_path codex_home =
  codex_home ^ "/secrets/gateway_oauth.json"

(* ---------- CoreFoundation probe (loader/macos.rs) ---------- *)

(* The FFI surface, for the platform track to inject on macOS:
   CFPreferencesAppValueIsForced and CFPreferencesCopyAppValue
   over CFString key/application id, CFPreferencesAppSynchronize
   for the sync probe.  CopyAppValue returns an owned
   property-list value, not necessarily a string; only forced
   values may supply managed configuration, and forced-ness is
   re-checked after the copy because the calls are not atomic
   (State.load_managed_preference_with). *)
type core_foundation_probe = {
  cf_is_forced : key:string -> application_id:string -> bool;
  cf_copy_value :
    key:string ->
    application_id:string ->
    State.managed_preference_value option;
  cf_synchronize : application_id:string -> bool;
}

let load_managed_preference_via probe key_name =
  State.load_managed_preference_with ~key_name
    ~is_forced:(fun () ->
      probe.cf_is_forced ~key:key_name
        ~application_id:State.managed_preferences_application_id)
    ~copy_value:(fun () ->
      probe.cf_copy_value ~key:key_name
        ~application_id:State.managed_preferences_application_id)

let synchronize_managed_preferences_via probe =
  if
    probe.cf_synchronize
      ~application_id:State.managed_preferences_application_id
  then Ok ()
  else Error State.failed_to_synchronize_managed_preferences

(* Linux arm: macos.rs is not compiled upstream, managed
   preferences never produce a layer *)
let linux_managed_preference _key_name = Ok None
let linux_synchronize_managed_preferences () = Ok ()

(* ---------- Windows owner/ACL probe (loader/windows.rs,
   windows-sandbox-rs/src/acl.rs) ---------- *)

(* trusted owners: Administrators, SYSTEM, and the deterministic
   TrustedInstaller service SID (not a machine-local account) *)
let windows_trusted_installer_sid =
  "S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464"

let windows_trusted_owner_labels =
  [ "Administrators"; "SYSTEM"; windows_trusted_installer_sid ]

(* broad standard-user principals checked for mutation allows *)
let windows_standard_user_labels =
  [ "Users"; "Authenticated Users"; "Everyone" ]

(* STANDARD_USER_MUTATION_MASK: FILE_WRITE_DATA |
   FILE_APPEND_DATA | FILE_WRITE_EA | FILE_WRITE_ATTRIBUTES |
   DELETE | FILE_DELETE_CHILD | WRITE_DAC | WRITE_OWNER *)
let windows_file_write_data = 0x0002
let windows_file_append_data = 0x0004
let windows_file_write_ea = 0x0010
let windows_file_write_attributes = 0x0100
let windows_delete = 0x00010000
let windows_file_delete_child = 0x0040
let windows_write_dac = 0x00040000
let windows_write_owner = 0x00080000

let windows_standard_user_mutation_mask =
  windows_file_write_data lor windows_file_append_data
  lor windows_file_write_ea lor windows_file_write_attributes
  lor windows_delete lor windows_file_delete_child
  lor windows_write_dac lor windows_write_owner

(* generic masks and their file-object mapping (MapGenericMask
   with FILE_GENERIC_READ/WRITE/EXECUTE and FILE_ALL_ACCESS) *)
let windows_generic_read_mask = 0x80000000
let windows_generic_write_mask = 0x40000000
let windows_generic_execute_mask = 0x20000000
let windows_generic_all_mask = 0x10000000
let windows_file_generic_read = 0x00120089
let windows_file_generic_write = 0x00120116
let windows_file_generic_execute = 0x001200a0
let windows_file_all_access = 0x001f01ff
let windows_access_allowed_ace_type = 0
let windows_access_denied_ace_type = 1
let windows_inherit_only_ace = 0x08
let windows_object_inherit_ace = 0x01
let windows_inherited_ace = 0x10

let windows_map_generic_mask mask =
  let mapped = ref (mask land 0x0fffffff) in
  if mask land windows_generic_read_mask <> 0 then
    mapped := !mapped lor windows_file_generic_read;
  if mask land windows_generic_write_mask <> 0 then
    mapped := !mapped lor windows_file_generic_write;
  if mask land windows_generic_execute_mask <> 0 then
    mapped := !mapped lor windows_file_generic_execute;
  if mask land windows_generic_all_mask <> 0 then
    mapped := !mapped lor windows_file_all_access;
  !mapped

(* one DACL ACE as the probe sees it *)
type windows_ace = {
  ace_type : int;
  ace_flags : int;
  ace_mask : int;
  ace_sid : string;
}

type windows_ace_scope =
  | Ace_effective
  | Ace_explicit
  | Ace_effective_or_child_file

(* dacl_mask_allows_with_scope: allow ACEs only (deny ACEs are
   not evaluated against a concrete token -- the check is
   intentionally conservative), inherit-only ACEs skipped
   unless they inherit to child files in child scope,
   inherited ACEs skipped in explicit scope, generic bits
   mapped before the mask test *)
let windows_dacl_mask_allows ~aces ~sids ~desired_mask
    ~require_all_bits ~scope =
  List.exists
    (fun ace ->
      ace.ace_type = windows_access_allowed_ace_type
      && not
           (ace.ace_flags land windows_inherit_only_ace <> 0
           && (scope <> Ace_effective_or_child_file
              || ace.ace_flags land windows_object_inherit_ace = 0))
      && not
           (scope = Ace_explicit
           && ace.ace_flags land windows_inherited_ace <> 0)
      && List.mem ace.ace_sid sids
      &&
      let mask = windows_map_generic_mask ace.ace_mask in
      if require_all_bits then
        mask land desired_mask = desired_mask
      else mask land desired_mask <> 0)
    aces

(* path_has_standard_user_mutation_allow over a fetched DACL:
   a null DACL allows everyone (true), an invalid DACL is an
   error, otherwise the mask check over the standard-user SIDs *)
type windows_dacl =
  | Dacl_null
  | Dacl_invalid
  | Dacl_aces of windows_ace list

let windows_standard_user_mutation_allow ~path ~dacl ~scope =
  match dacl with
  | Dacl_null -> Ok true
  | Dacl_invalid ->
      Error (Printf.sprintf "invalid DACL for %s" path)
  | Dacl_aces aces ->
      Ok
        (windows_dacl_mask_allows ~aces
           ~sids:windows_standard_user_labels
           ~desired_mask:windows_standard_user_mutation_mask
           ~require_all_bits:false ~scope)

(* path_has_trusted_system_owner over the fetched owner SID;
   GetNamedSecurityInfoW failure and a missing owner are
   errors, wording verbatim *)
let windows_trusted_system_owner ~path ~owner ~error_code =
  match (owner, error_code) with
  | _, Some code ->
      Error
        (Printf.sprintf "GetNamedSecurityInfoW failed for %s: %d"
           path code)
  | None, None ->
      Error (Printf.sprintf "missing owner for %s" path)
  | Some owner, None ->
      Ok (List.mem owner windows_trusted_owner_labels)

(* the injected Windows probe: directory type, trusted owner
   and mutation-allow results feed State's probe decision
   order (parent OpenAI dir first, then the Codex dir, the
   latter with child-file scope) *)
type windows_namespace_probe = {
  probe_is_dir : string -> bool;
  probe_trusted_owner : string -> (bool, string) result;
  probe_mutation_allow :
    string -> windows_ace_scope -> (bool, string) result;
}

let probe_windows_directory_via probe ~path ~scope =
  State.probe_windows_directory
    ~is_dir:(probe.probe_is_dir path)
    ~trusted_owner:
      (Result.map_error
         (fun _ -> ())
         (probe.probe_trusted_owner path))
    ~mutation_allow:
      (Result.map_error
         (fun _ -> ())
         (probe.probe_mutation_allow path scope))

(* Linux arm: windows.rs is not compiled upstream; the system
   namespace probe is inert and never blocks loading *)
let linux_windows_namespace_probe =
  State.Probe_missing
