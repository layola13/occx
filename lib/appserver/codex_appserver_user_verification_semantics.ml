(* Completeness deepening round 14 (overall round 13, appserver
   line): behavioral 1:1 transcription of the user-verification
   Partial modules that earlier rounds only noted generically
   (backend/long-tail notes): app-server user_verification,
   user_verification_adapter, user_verification_auth,
   user_verification_response, app-server-protocol
   export_user_verification and protocol/v2/user_verification
   (openai/codex 52baeae).  Local-operation admission and guard
   rules, challenge/display validation bounds, native error
   mapping without diagnostic leakage, the single bounded native
   worker, auth-revision ownership, elicitation proof response
   handling and stable-export filtering; the native platform
   provider, backend registration and live elicitation transport
   stay in COVERAGE.md.  Overlap registered only: ococ
   lib/json.ml shapes overlap in JSON framing; no ococ code
   linked or copied. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server/src/user_verification.rs", 279);
    ("app-server/src/user_verification_adapter.rs", 130);
    ("app-server/src/user_verification_auth.rs", 72);
    ("app-server/src/user_verification_response.rs", 63);
    ("app-server-protocol/src/export_user_verification.rs", 57);
    ("app-server-protocol/src/protocol/v2/user_verification.rs", 185);
  ]

(* ---------- protocol/v2/user_verification.rs wire ---------- *)

(* Proof is camelCase with unknown fields denied; credentialId
   plus an unpadded base64url DER ECDSA (P-256/SHA-256) signature
   over the exact decoded challenge.  Its Debug form is
   non-exhaustive: neither field is ever printed. *)
let verification_proof_fields = [ "credentialId"; "signature" ]
let verification_proof_debug = "UserVerificationProof { .. }"

let verification_unavailable_reason_wire = function
  | `Credential_missing -> "credentialMissing"
  | `Biometrics_unavailable -> "biometricsUnavailable"
  | `Provider_unavailable -> "providerUnavailable"

let verification_cancellation_reason_wire = function
  | `User_cancelled -> "userCancelled"
  | `Interrupted -> "interrupted"

(* ServiceError exists on the wire enum although the native
   adapter mapping below never produces it. *)
let verification_failure_reason_wire = function
  | `Authentication_failed -> "authenticationFailed"
  | `Timeout -> "timeout"
  | `Provider_error -> "providerError"
  | `Service_error -> "serviceError"

let verification_invalid_request_reason_wire = function
  | `Invalid_params -> "invalidParams"

(* Error details are a closed type-tagged union with unknown
   fields denied: a reason from another category, or any native
   diagnostic payload, does not deserialize. *)
type verification_error_details =
  | Details_invalid_request of string
  | Details_unavailable of string
  | Details_cancelled of string
  | Details_failed of string

let verification_error_details_tag = function
  | Details_invalid_request _ -> "invalidRequest"
  | Details_unavailable _ -> "unavailable"
  | Details_cancelled _ -> "cancelled"
  | Details_failed _ -> "failed"

let verification_error_details_of_wire ~tag ~reason ~extra_fields =
  if extra_fields <> [] then None
  else
    match (tag, reason) with
    | "invalidRequest", "invalidParams" ->
        Some (Details_invalid_request reason)
    | "unavailable", ("credentialMissing" | "biometricsUnavailable"
                     | "providerUnavailable") ->
        Some (Details_unavailable reason)
    | "cancelled", ("userCancelled" | "interrupted") ->
        Some (Details_cancelled reason)
    | "failed", ("authenticationFailed" | "timeout"
                | "providerError" | "serviceError") ->
        Some (Details_failed reason)
    | _ -> None

(* The RPC error object inside the JSON-RPC envelope denies
   unknown fields; params for status/enroll/delete are empty and
   deny unknown fields; verify/cancel params deny them too. *)
let verification_rpc_error_fields = [ "code"; "message"; "data" ]

let verification_deny_unknown_fields =
  [
    "UserVerificationProof";
    "UserVerificationErrorDetails";
    "UserVerificationRpcError";
    "UserVerificationStatusParams";
    "UserVerificationEnrollParams";
    "UserVerificationDeleteParams";
    "UserVerificationVerifyParams";
    "UserVerificationCancelParams";
  ]

(* Status is local readiness only (no prompt, no server
   registration query); credentialId can stay present while
   biometrics are unavailable.  Enroll metadata (algorithm,
   publicKey) is optional for older servers and both must be
   checked before backend registration; verify biometricType is
   likewise optional approval context, not part of the proof. *)
let verification_status_fields =
  [ "credentialId"; "unavailableReason"; "unavailableMessage" ]

let verification_enroll_fields =
  [ "credentialId"; "algorithm"; "publicKey" ]

let verification_enroll_registration_ready ~algorithm ~public_key =
  Option.is_some algorithm && Option.is_some public_key

let verification_verify_fields = [ "challenge"; "title"; "description" ]
let verification_verify_response_fields = [ "proof"; "biometricType" ]

let verification_biometric_type_wire = function
  | `Fingerprint -> "fingerprint"

(* Cancel targets a native RPC on the same connection by request
   id (fresh id per operation, distinct id for the cancel RPC);
   unknown/finished requests are a no-op and completed effects
   are not rolled back. *)
let verification_cancel_fields = [ "requestId" ]
let verification_cancel_unknown_is_noop = true
let verification_cancel_rolls_back_completed = false

(* ---------- user_verification_adapter.rs ---------- *)

let verification_unavailable_message =
  "User verification is not available in this build or account."

let verification_invalid_message =
  "Invalid verification challenge or display text."

(* Bounds are byte lengths: encoded challenge at most 5462,
   title 1..256, description at most 4096, decoded challenge
   1..4096.  The cheap length checks run before decoding. *)
let verification_max_encoded_challenge = 5462
let verification_max_title_bytes = 256
let verification_max_description_bytes = 4096
let verification_max_challenge_bytes = 4096

let base64url_value c =
  if c >= 'A' && c <= 'Z' then Some (Char.code c - Char.code 'A')
  else if c >= 'a' && c <= 'z' then
    Some (Char.code c - Char.code 'a' + 26)
  else if c >= '0' && c <= '9' then
    Some (Char.code c - Char.code '0' + 52)
  else if c = '-' then Some 62
  else if c = '_' then Some 63
  else None

(* Unpadded base64url decoding: padding, foreign alphabets and a
   dangling single character (length mod 4 = 1) are rejected. *)
let decode_base64url_no_pad s =
  let n = String.length s in
  if n mod 4 = 1 then None
  else
    let values = Array.make n 0 in
    let rec fill i =
      if i = n then true
      else
        match base64url_value s.[i] with
        | None -> false
        | Some v ->
            values.(i) <- v;
            fill (i + 1)
    in
    if not (fill 0) then None
    else
      let out = Buffer.create ((n * 3 / 4) + 3) in
      let rec go i =
        if i + 4 <= n then begin
          let v =
            (values.(i) lsl 18) lor (values.(i + 1) lsl 12)
            lor (values.(i + 2) lsl 6) lor values.(i + 3)
          in
          Buffer.add_char out (Char.chr ((v lsr 16) land 0xff));
          Buffer.add_char out (Char.chr ((v lsr 8) land 0xff));
          Buffer.add_char out (Char.chr (v land 0xff));
          go (i + 4)
        end
        else if i + 3 = n then begin
          let v =
            (values.(i) lsl 18) lor (values.(i + 1) lsl 12)
            lor (values.(i + 2) lsl 6)
          in
          Buffer.add_char out (Char.chr ((v lsr 16) land 0xff));
          Buffer.add_char out (Char.chr ((v lsr 8) land 0xff))
        end
        else if i + 2 = n then begin
          let v = (values.(i) lsl 18) lor (values.(i + 1) lsl 12) in
          Buffer.add_char out (Char.chr ((v lsr 16) land 0xff))
        end
      in
      go 0;
      Some (Buffer.contents out)

type verification_request = {
  challenge_bytes : string;
  title : string;
  description : string;
}

let validate_verification_verify ~challenge ~title ~description =
  if
    String.length challenge > verification_max_encoded_challenge
    || title = ""
    || String.length title > verification_max_title_bytes
    || String.length description > verification_max_description_bytes
  then Error verification_invalid_message
  else
    match decode_base64url_no_pad challenge with
    | None -> Error verification_invalid_message
    | Some decoded ->
        if
          decoded = ""
          || String.length decoded > verification_max_challenge_bytes
        then Error verification_invalid_message
        else Ok { challenge_bytes = decoded; title; description }

(* Error envelope: invalid-request details carry -32602, every
   other category -32603; if details fail to serialize the data
   falls back to a generic failed/providerError object. *)
let verification_error_code = function
  | Details_invalid_request _ -> -32602
  | Details_unavailable _ | Details_cancelled _ | Details_failed _ ->
      -32603

let verification_error_data_fallback =
  J.Object
    [ ("type", J.String "failed"); ("reason", J.String "providerError") ]

let verification_unavailable_error =
  ( Details_unavailable "providerUnavailable",
    verification_unavailable_message )

(* Native errors map to bounded typed reasons with fixed client
   messages; native diagnostics never cross the boundary. *)
type native_verification_error =
  | Native_unavailable of string (* unavailable reason wire *)
  | Native_cancelled of string (* cancellation reason wire *)
  | Native_failed of string (* failure reason wire *)

let native_verification_error_map = function
  | Native_unavailable reason ->
      ( Details_unavailable reason,
        "Local user verification is unavailable." )
  | Native_cancelled reason ->
      (Details_cancelled reason, "User verification was cancelled.")
  | Native_failed reason ->
      (Details_failed reason, "User verification failed.")

(* ---------- user_verification.rs service ---------- *)

type verification_operation =
  | Op_status
  | Op_enroll
  | Op_delete
  | Op_verify

(* Admission order: a network peer (websocket/remote control)
   may only read status -- non-status operations are unavailable
   before any parameter validation, since the peer must sign on
   its own device.  Verify params validate next.  Then identity
   (cached ChatGPT account user id) and platform support gate
   the provider: without either, status still answers local
   readiness (providerUnavailable) while enroll/delete/verify
   are unavailable errors. *)
type verification_admission =
  | Admit_network_blocked
  | Admit_invalid_params
  | Admit_status_unavailable
  | Admit_unavailable
  | Admit_run

let verification_admission ~origin ~operation ~params_valid
    ~has_identity ~platform_supported =
  let network =
    origin = `Websocket || origin = `Remote_control
  in
  if network && operation <> Op_status then Admit_network_blocked
  else if operation = Op_verify && not params_valid then
    Admit_invalid_params
  else if not (has_identity && platform_supported) then
    if operation = Op_status then Admit_status_unavailable
    else Admit_unavailable
  else Admit_run

let verification_status_unavailable_payload =
  (None, Some "providerUnavailable",
   Some verification_unavailable_message)

(* The request guard stays active through response delivery: the
   connection must be open, the RPC not cancelled, the auth
   revision unchanged (watch revisions, so a switch-and-switch-
   back still cancels) and the identity still the same. *)
let verification_guard_active ~connection_closed ~cancelled
    ~auth_revision ~captured_revision ~identity ~captured_identity =
  (not connection_closed) && not cancelled
  && auth_revision = captured_revision
  && identity = captured_identity

(* One bounded native worker per service: a single permit taken
   with try-acquire (never queued), held by the worker thread
   until it exits even after RPC cancellation, on a dedicated
   thread named below rather than Tokio's blocking pool. *)
let verification_worker_permits = 1
let verification_worker_thread_name = "user-verification"
let verification_timeout_secs = 120

let verification_busy_error =
  ( Details_failed "providerError",
    "Another user verification operation is still running." )

let verification_spawn_error =
  (Details_failed "providerError", "User verification could not start.")

let verification_channel_error =
  ( Details_failed "providerError",
    "User verification could not complete." )

let verification_timeout_error =
  (Details_failed "timeout", "User verification timed out.")

(* Worker steps: guard check, native call, guard check again,
   release the permit, deliver.  After delivery the caller
   re-checks the guard on success only (the UI may disconnect or
   change accounts while the result is in flight), and the
   guarded response re-checks once more at into_parts time;
   dropping the RPC future cancels the guard. *)
let verification_worker_steps =
  [ "guard-check"; "native-call"; "guard-check"; "release-permit";
    "deliver" ]

let verification_post_delivery_check ~result_ok = result_ok

(* Native payload mapping: status forwards credential id and the
   unavailable reason/message; enroll returns the local
   credential id with algorithm/public-key metadata (backend
   registration is the caller's; delete only removes the local
   key, no server revocation yet); verify returns the proof plus
   the native biometric type (fingerprint is the only arm). *)
let verification_enroll_metadata_present = (true, true)
let verification_delete_revokes_server_registration = false

(* ---------- user_verification_auth.rs ---------- *)

(* Trusted host activation enables a connection for ceremonies;
   disconnect removes it and drops its pending callbacks
   immediately, without waiting for unrelated RPCs to drain.
   Other owners' and unowned callbacks are retained. *)
let verification_disconnect_retains ~owner ~disconnected =
  owner <> Some disconnected

(* The auth watcher is installed once (a second install is a
   no-op); on every auth change it retains only unowned
   callbacks and callbacks created at the current revision --
   comparing revisions, since watch can coalesce a switch and
   switch back.  It stops when the outgoing sender is gone. *)
let verification_auth_change_retains ~owner ~entry_revision
    ~current_revision =
  Option.is_none owner || entry_revision = current_revision

let verification_watcher_install ~already_installed =
  not already_installed

(* Identity needs both the ChatGPT user id and the account id;
   the revision is absent until the watcher is installed. *)
let verification_identity ~user_id ~account_id =
  match (user_id, account_id) with
  | Some user, Some account -> Some (user, account)
  | _ -> None

(* ---------- user_verification_response.rs ---------- *)

(* Device proofs travel only in elicitation content, never in
   diagnostic metadata: metadata is stripped from every accepted
   or terminal response, and only a known client reason is
   re-attached (as meta) to decline/cancel. *)
type elicitation_outcome =
  | Elicit_accept_valid_proof
  | Elicit_accept_invalid_proof
  | Elicit_decline of string option (* known client reason *)
  | Elicit_cancel of string option
  | Elicit_unparseable
  | Elicit_client_error of bool (* turn-transition pending *)
  | Elicit_channel_closed

type elicitation_decision = {
  action : string;
  keep_content : bool;
  meta_reason : string option;
}

let elicitation_response_decision = function
  | Elicit_accept_valid_proof ->
      { action = "accept"; keep_content = true; meta_reason = None }
  | Elicit_decline reason ->
      { action = "decline"; keep_content = false; meta_reason = reason }
  | Elicit_cancel reason ->
      { action = "cancel"; keep_content = false; meta_reason = reason }
  | Elicit_accept_invalid_proof ->
      {
        action = "cancel";
        keep_content = false;
        meta_reason = Some "invalidProof";
      }
  | Elicit_unparseable ->
      {
        action = "cancel";
        keep_content = false;
        meta_reason = Some "invalidResponse";
      }
  | Elicit_client_error true ->
      {
        action = "cancel";
        keep_content = false;
        meta_reason = Some "interrupted";
      }
  | Elicit_client_error false ->
      {
        action = "cancel";
        keep_content = false;
        meta_reason = Some "responseError";
      }
  | Elicit_channel_closed ->
      {
        action = "cancel";
        keep_content = false;
        meta_reason = Some "responseChannelClosed";
      }

(* ---------- export_user_verification.rs ---------- *)

(* The opt-in verification elicitation mode is removed from the
   flattened stable exports only: TS union arms whose mode
   discriminator is the verification mode are dropped from
   parenthesized union parts, and JSON array items whose
   /properties/mode/enum is exactly [mode] are removed
   recursively; everything else is preserved verbatim. *)
let verification_elicitation_mode = "openai/userVerification"

let export_ts_arm_removed ~mode_discriminator =
  mode_discriminator = Some verification_elicitation_mode

let rec export_filter_json (value : J.t) : J.t =
  match value with
  | J.Array items ->
      J.Array
        (List.filter_map
           (fun item ->
             let mode_enum =
               match J.find "properties" item with
               | Some properties -> (
                   match J.find "mode" properties with
                   | Some mode -> J.find "enum" mode
                   | None -> None)
               | None -> None
             in
             if
               mode_enum
               = Some (J.Array [ J.String verification_elicitation_mode ])
             then None
             else Some (export_filter_json item))
           items)
  | J.Object fields ->
      J.Object
        (List.map (fun (k, v) -> (k, export_filter_json v)) fields)
  | (J.Null | J.Bool _ | J.Number _ | J.String _) as scalar -> scalar
