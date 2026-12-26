(* App-server wire codecs for the small v2/common surfaces the
   round-11 shallow pins exercise (2026-12-24), semantic 1:1.
   Upstream (52baeae):
   - protocol/v2/user_verification.rs (proof, status/enroll/verify
     responses, closed error-details categories; Option fields are
     serde-implicit-default so older servers may omit them, proof
     and error details deny unknown fields),
   - protocol/v2/remote_control.rs (clients list params/response,
     revoke response; Option fields serialize as null),
   - protocol/v2/config.rs (ConfigReadParams default/skip rules,
     RequestHeader + BrowserUseRequirements redacted Debug),
   - protocol/v2/realtime.rs ThreadRealtimeStartTransport
     (existingCall observer default false, skipped when false) and
     the thread/realtime/start ClientRequest envelope +
     serialization scope (protocol/common.rs macro arms),
   - protocol/v2/model_provider_error.rs (tagged variants, title,
     Display, JsonSchema oneOf shape),
   - protocol/common.rs ClientResponsePayload / ClientResponse
     (untagged payload serialization, into_client_response with
     FsReadFileBytes -> FsReadFile and InterruptConversation ->
     None, into/to_jsonrpc_parts preserving request id and serde
     serialization errors),
   - experimental_api.rs derive shapes (unit/tuple/named variant
     reasons, nested Option/Vec/HashMap fields, optional-field
     presence) over Codex_experimental_api_registry's check fold.
   Modelled deltas, as in prior rounds: payloads are the camelCase
   wire JSON upstream serde produces/consumes; a serialization
   failure is (classify, message) where classify is serde_json's
   ErrorCategory name. The non-UTF8 PathBuf failure is modelled by
   carrying the raw path bytes, exactly where upstream's
   PathBuf Serialize fails.
   ococ overlap (registered only, per standing rule): ococ has no
   codex app-server wire surface; nothing reused. *)

module J = Codex_json
module Experimental = Codex_experimental_api_registry

let field json key = J.find key json

let fields_of = function J.Object fields -> fields | _ -> []

let string_field json key =
  match field json key with Some (J.String s) -> Some s | _ -> None

let opt_string_field json key =
  match field json key with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error ("invalid type for " ^ key)

let unknown_fields json allowed =
  List.filter_map
    (fun (key, _) ->
      if List.mem key allowed then None else Some key)
    (fields_of json)

let deny_unknown json allowed =
  match unknown_fields json allowed with
  | [] -> Ok ()
  | key :: _ -> Error ("unknown field `" ^ key ^ "`")

let ( let* ) = Result.bind

(* Round 77 negative probes: serde derived structs error on
   duplicate known fields and on non-map wires; the hand
   decoders below read fields first-spelling-wins and the
   all-Option / all-default structs read non-objects as
   all-absent. Strict struct shape is checked up front. *)
let require_object json =
  match json with
  | J.Object _ -> Ok ()
  | _ -> Error "invalid type: expected struct"

let check_no_duplicates json known =
  let fields = fields_of json in
  match
    List.find_opt
      (fun name ->
        List.length (List.filter (fun (key, _) -> key = name) fields) > 1)
      known
  with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> Ok ()

let strict_struct json known =
  let* () = require_object json in
  check_no_duplicates json known

(* ---- user_verification.rs ---- *)

type user_verification_proof = {
  uvp_credential_id : string;
  uvp_signature : string;
}

let user_verification_proof_of_json json =
  let* () = strict_struct json [ "credentialId"; "signature" ] in
  let* () = deny_unknown json [ "credentialId"; "signature" ] in
  match (string_field json "credentialId", string_field json "signature") with
  | Some credential_id, Some signature ->
      Ok { uvp_credential_id = credential_id; uvp_signature = signature }
  | _ -> Error "missing field in UserVerificationProof"

let user_verification_proof_to_json proof =
  J.obj
    [ ("credentialId", J.some (J.String proof.uvp_credential_id));
      ("signature", J.some (J.String proof.uvp_signature)) ]

(* Debug is finish_non_exhaustive: no field values leak. *)
let user_verification_proof_debug _proof = "UserVerificationProof { .. }"

type user_verification_biometric_type = Fingerprint

let biometric_type_to_string = function Fingerprint -> "fingerprint"

let biometric_type_of_string = function
  | "fingerprint" -> Some Fingerprint
  | _ -> None

type user_verification_verify_response = {
  uvv_proof : user_verification_proof;
  uvv_biometric_type : user_verification_biometric_type option;
}

let user_verification_verify_response_of_json json =
  let* () = strict_struct json [ "proof"; "biometricType" ] in
  let* proof =
    match field json "proof" with
    | Some proof -> user_verification_proof_of_json proof
    | None -> Error "missing field `proof`"
  in
  let* biometric =
    match field json "biometricType" with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match biometric_type_of_string s with
        | Some value -> Ok (Some value)
        | None -> Error ("unknown variant `" ^ s ^ "`"))
    | Some _ -> Error "invalid type for biometricType"
  in
  Ok { uvv_proof = proof; uvv_biometric_type = biometric }

let user_verification_verify_response_to_json response =
  J.obj
    [ ("proof", J.some (user_verification_proof_to_json response.uvv_proof));
      ( "biometricType",
        J.some
          (match response.uvv_biometric_type with
          | None -> J.Null
          | Some value -> J.String (biometric_type_to_string value)) ) ]

type user_verification_enroll_response = {
  uve_credential_id : string;
  uve_algorithm : string option;
  uve_public_key : string option;
}

let user_verification_enroll_response_of_json json =
  let* () =
    strict_struct json [ "credentialId"; "algorithm"; "publicKey" ]
  in
  match string_field json "credentialId" with
  | None -> Error "missing field `credentialId`"
  | Some credential_id ->
      let* algorithm = opt_string_field json "algorithm" in
      let* public_key = opt_string_field json "publicKey" in
      Ok
        { uve_credential_id = credential_id;
          uve_algorithm = algorithm;
          uve_public_key = public_key }

let opt_string_json = function None -> J.Null | Some s -> J.String s

let user_verification_enroll_response_to_json response =
  J.obj
    [ ("credentialId", J.some (J.String response.uve_credential_id));
      ("algorithm", J.some (opt_string_json response.uve_algorithm));
      ("publicKey", J.some (opt_string_json response.uve_public_key)) ]

type user_verification_unavailable_reason =
  | Credential_missing
  | Biometrics_unavailable
  | Provider_unavailable

let unavailable_reason_to_string = function
  | Credential_missing -> "credentialMissing"
  | Biometrics_unavailable -> "biometricsUnavailable"
  | Provider_unavailable -> "providerUnavailable"

let unavailable_reason_of_string = function
  | "credentialMissing" -> Some Credential_missing
  | "biometricsUnavailable" -> Some Biometrics_unavailable
  | "providerUnavailable" -> Some Provider_unavailable
  | _ -> None

type user_verification_status_response = {
  uvs_credential_id : string option;
  uvs_unavailable_reason : user_verification_unavailable_reason option;
  uvs_unavailable_message : string option;
}

let user_verification_status_response_of_json json =
  let* () =
    strict_struct json
      [ "credentialId"; "unavailableReason"; "unavailableMessage" ]
  in
  let* credential_id = opt_string_field json "credentialId" in
  let* reason =
    match field json "unavailableReason" with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match unavailable_reason_of_string s with
        | Some value -> Ok (Some value)
        | None -> Error ("unknown variant `" ^ s ^ "`"))
    | Some _ -> Error "invalid type for unavailableReason"
  in
  let* message = opt_string_field json "unavailableMessage" in
  Ok
    { uvs_credential_id = credential_id;
      uvs_unavailable_reason = reason;
      uvs_unavailable_message = message }

let user_verification_status_response_to_json response =
  J.obj
    [ ("credentialId", J.some (opt_string_json response.uvs_credential_id));
      ( "unavailableReason",
        J.some
          (match response.uvs_unavailable_reason with
          | None -> J.Null
          | Some reason -> J.String (unavailable_reason_to_string reason)) );
      ( "unavailableMessage",
        J.some (opt_string_json response.uvs_unavailable_message) ) ]

(* Closed categories: each type tag admits only its own reason enum
   and deny_unknown_fields rejects native payloads. *)
type user_verification_error_details =
  | Invalid_request of string
  | Unavailable of user_verification_unavailable_reason
  | Cancelled of string
  | Failed of string

let cancellation_reasons = [ "userCancelled"; "interrupted" ]

let failure_reasons =
  [ "authenticationFailed"; "timeout"; "providerError"; "serviceError" ]

let user_verification_error_details_of_json json =
  let* () = strict_struct json [ "type"; "reason" ] in
  let* () = deny_unknown json [ "type"; "reason" ] in
  match (string_field json "type", string_field json "reason") with
  | Some "invalidRequest", Some "invalidParams" ->
      Ok (Invalid_request "invalidParams")
  | Some "unavailable", Some reason -> (
      match unavailable_reason_of_string reason with
      | Some value -> Ok (Unavailable value)
      | None -> Error ("unknown variant `" ^ reason ^ "`"))
  | Some "cancelled", Some reason when List.mem reason cancellation_reasons ->
      Ok (Cancelled reason)
  | Some "failed", Some reason when List.mem reason failure_reasons ->
      Ok (Failed reason)
  | Some tag, Some reason ->
      Error ("unknown variant `" ^ reason ^ "` for type `" ^ tag ^ "`")
  | _ -> Error "missing field in UserVerificationErrorDetails"

let user_verification_error_details_to_json = function
  | Invalid_request reason ->
      J.obj
        [ ("type", J.some (J.String "invalidRequest"));
          ("reason", J.some (J.String reason)) ]
  | Unavailable reason ->
      J.obj
        [ ("type", J.some (J.String "unavailable"));
          ( "reason",
            J.some (J.String (unavailable_reason_to_string reason)) ) ]
  | Cancelled reason ->
      J.obj
        [ ("type", J.some (J.String "cancelled"));
          ("reason", J.some (J.String reason)) ]
  | Failed reason ->
      J.obj
        [ ("type", J.some (J.String "failed"));
          ("reason", J.some (J.String reason)) ]

(* ---- remote_control.rs ---- *)

type remote_control_clients_list_order = Asc | Desc

type remote_control_clients_list_params = {
  rc_environment_id : string;
  rc_cursor : string option;
  rc_limit : int option;
  rc_order : remote_control_clients_list_order option;
}

let remote_control_clients_list_params_to_json params =
  J.obj
    [ ("environmentId", J.some (J.String params.rc_environment_id));
      ("cursor", J.some (opt_string_json params.rc_cursor));
      ( "limit",
        J.some
          (match params.rc_limit with
          | None -> J.Null
          | Some limit -> J.int limit) );
      ( "order",
        J.some
          (match params.rc_order with
          | None -> J.Null
          | Some Asc -> J.String "asc"
          | Some Desc -> J.String "desc") ) ]

let remote_control_clients_list_params_of_json json =
  let* () =
    strict_struct json [ "environmentId"; "cursor"; "limit"; "order" ]
  in
  match string_field json "environmentId" with
  | None -> Error "missing field `environmentId`"
  | Some environment_id ->
      let* cursor = opt_string_field json "cursor" in
      let* limit =
        match field json "limit" with
        | None | Some J.Null -> Ok None
        | Some value -> (
            match J.as_int64 value with
            | Some limit when limit >= 0L && limit <= 4294967295L ->
                Ok (Some (Int64.to_int limit))
            | _ -> Error "invalid value for limit")
      in
      let* order =
        match field json "order" with
        | None | Some J.Null -> Ok None
        | Some (J.String "asc") -> Ok (Some Asc)
        | Some (J.String "desc") -> Ok (Some Desc)
        | Some (J.String other) -> Error ("unknown variant `" ^ other ^ "`")
        | Some _ -> Error "invalid type for order"
      in
      Ok
        { rc_environment_id = environment_id;
          rc_cursor = cursor;
          rc_limit = limit;
          rc_order = order }

let remote_control_clients_revoke_response_to_json () = J.obj []

(* ---- config.rs ---- *)

type config_read_params = {
  cr_include_layers : bool;
  cr_exclude_origins : bool option;
  cr_cwd : string option;
}

let config_read_params_of_json json =
  let* () =
    strict_struct json [ "includeLayers"; "excludeOrigins"; "cwd" ]
  in
  let* include_layers =
    match field json "includeLayers" with
    | None -> Ok false
    | Some (J.Bool value) -> Ok value
    | Some _ -> Error "invalid type for includeLayers"
  in
  let* exclude_origins =
    match field json "excludeOrigins" with
    | None | Some J.Null -> Ok None
    | Some (J.Bool value) -> Ok (Some value)
    | Some _ -> Error "invalid type for excludeOrigins"
  in
  let* cwd = opt_string_field json "cwd" in
  Ok
    { cr_include_layers = include_layers;
      cr_exclude_origins = exclude_origins;
      cr_cwd = cwd }

(* includeLayers skips when false; the Option fields serialize as
   null when None (ts optional = nullable, no serde skip). *)
let config_read_params_to_json params =
  J.obj
    [ ( "includeLayers",
        if params.cr_include_layers then J.some (J.Bool true) else None );
      ( "excludeOrigins",
        J.some
          (match params.cr_exclude_origins with
          | None -> J.Null
          | Some value -> J.Bool value) );
      ("cwd", J.some (opt_string_json params.cr_cwd)) ]

type request_header = { rh_name : string; rh_value : string }

let request_header_of_json json =
  let* () = strict_struct json [ "name"; "value" ] in
  match (string_field json "name", string_field json "value") with
  | Some name, Some value -> Ok { rh_name = name; rh_value = value }
  | _ -> Error "missing field in RequestHeader"

let request_header_to_json header =
  J.obj
    [ ("name", J.some (J.String header.rh_name));
      ("value", J.some (J.String header.rh_value)) ]

let debug_string s = "\"" ^ s ^ "\""

let request_header_debug header =
  "RequestHeader { name: " ^ debug_string header.rh_name
  ^ ", value: \"[REDACTED]\" }"

(* BrowserUseRequirements as far as the header surface reaches:
   extension.requestHeaders plus the remaining Option fields, all
   serializing as null; Debug (compact and alternate) redacts
   header values through RequestHeader's Debug. *)
type browser_use_requirements = {
  bur_request_headers : request_header list option;
  bur_rest : (string * J.t) list;
}

let browser_use_requirements_fields =
  [ "allowWebmcp"; "bypassNetworkSandboxPolicy"; "allowHistoryAccess";
    "disableAutoReview"; "allowGlobalPersistentApproval";
    "defaultOriginPolicy"; "origins" ]

let browser_use_origin_policy_fields =
  [ "access"; "downloads"; "uploads"; "fullCdpAccess"; "autoReview";
    "persistentApproval"; "accessApprovalLifetime" ]

(* Option<bool> / Option<BrowserUseOriginPolicy> /
   Option<BTreeMap<String, BrowserUseOriginPolicy>> shapes;
   policy inner fields are carried verbatim beyond duplicate
   known-field rejection (registered divergence). *)
let validate_browser_use_rest json =
  let bool_fields =
    [ "allowWebmcp"; "bypassNetworkSandboxPolicy"; "allowHistoryAccess";
      "disableAutoReview"; "allowGlobalPersistentApproval" ]
  in
  let* () =
    List.fold_left
      (fun acc name ->
        Result.bind acc (fun () ->
            match field json name with
            | None | Some J.Null | Some (J.Bool _) -> Ok ()
            | Some _ -> Error ("invalid type for " ^ name)))
      (Ok ()) bool_fields
  in
  let* () =
    match field json "defaultOriginPolicy" with
    | None | Some J.Null -> Ok ()
    | Some (J.Object _ as policy) ->
        check_no_duplicates policy browser_use_origin_policy_fields
    | Some _ -> Error "invalid type for defaultOriginPolicy"
  in
  match field json "origins" with
  | None | Some J.Null -> Ok ()
  | Some (J.Object entries) ->
      List.fold_left
        (fun acc (_, policy) ->
          Result.bind acc (fun () ->
              match policy with
              | J.Object _ ->
                  check_no_duplicates policy
                    browser_use_origin_policy_fields
              | _ -> Error "invalid type for origins value"))
        (Ok ()) entries
  | Some _ -> Error "invalid type for origins"

let browser_use_requirements_of_json json =
  let* () =
    strict_struct json ("extension" :: browser_use_requirements_fields)
  in
  let* () = validate_browser_use_rest json in
  let* headers =
    match field json "extension" with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as extension) -> (
        let* () = strict_struct extension [ "requestHeaders" ] in
        match field extension "requestHeaders" with
        | None | Some J.Null -> Ok None
        | Some (J.Array items) ->
            let rec go acc = function
              | [] -> Ok (Some (List.rev acc))
              | item :: rest -> (
                  match request_header_of_json item with
                  | Ok header -> go (header :: acc) rest
                  | Error _ as error -> error)
            in
            go [] items
        | Some _ -> Error "invalid type for requestHeaders")
    | Some _ -> Error "invalid type for extension"
  in
  let rest =
    List.map
      (fun key ->
        (key, match field json key with Some value -> value | None -> J.Null))
      browser_use_requirements_fields
  in
  Ok { bur_request_headers = headers; bur_rest = rest }

let browser_use_requirements_to_json requirements =
  J.obj
    (( "extension",
       J.some
         (J.obj
            [ ( "requestHeaders",
                J.some
                  (match requirements.bur_request_headers with
                  | None -> J.Null
                  | Some headers ->
                      J.Array (List.map request_header_to_json headers)) ) ]) )
    :: List.map (fun (key, value) -> (key, J.some value)) requirements.bur_rest)

let browser_use_requirements_debug ~alternate requirements =
  let headers =
    match requirements.bur_request_headers with
    | None -> "None"
    | Some headers ->
        "Some(BrowserUseExtensionRequirements { request_headers: Some(["
        ^ String.concat ", " (List.map request_header_debug headers)
        ^ "]) })"
  in
  let rest =
    List.map
      (fun (key, _) -> key ^ ": None")
      [ ("allow_webmcp", ()); ("bypass_network_sandbox_policy", ());
        ("allow_history_access", ()); ("disable_auto_review", ());
        ("allow_global_persistent_approval", ());
        ("default_origin_policy", ()); ("origins", ()) ]
  in
  if alternate then
    "BrowserUseRequirements {\n    extension: " ^ headers ^ ",\n    "
    ^ String.concat ",\n    " rest ^ ",\n}"
  else
    "BrowserUseRequirements { extension: " ^ headers ^ ", "
    ^ String.concat ", " rest ^ " }"

(* ---- realtime.rs transport + thread/realtime/start envelope ---- *)

type thread_realtime_start_transport =
  | Websocket
  | Webrtc of string
  | Existing_call of { call_id : string; use_voice_backend_observer : bool }

let thread_realtime_start_transport_of_json json =
  let* () = strict_struct json [ "type" ] in
  match string_field json "type" with
  | Some "websocket" -> Ok Websocket
  | Some "webrtc" -> (
      let* () = check_no_duplicates json [ "sdp" ] in
      match string_field json "sdp" with
      | Some sdp -> Ok (Webrtc sdp)
      | None -> Error "missing field `sdp`")
  | Some "existingCall" -> (
      let* () =
        check_no_duplicates json [ "callId"; "useVoiceBackendObserver" ]
      in
      match string_field json "callId" with
      | None -> Error "missing field `callId`"
      | Some call_id ->
          let* observer =
            match field json "useVoiceBackendObserver" with
            | None -> Ok false
            | Some (J.Bool value) -> Ok value
            | Some _ -> Error "invalid type for useVoiceBackendObserver"
          in
          Ok
            (Existing_call
               { call_id; use_voice_backend_observer = observer }))
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

let thread_realtime_start_transport_to_json = function
  | Websocket -> J.obj [ ("type", J.some (J.String "websocket")) ]
  | Webrtc sdp ->
      J.obj
        [ ("type", J.some (J.String "webrtc"));
          ("sdp", J.some (J.String sdp)) ]
  | Existing_call { call_id; use_voice_backend_observer } ->
      J.obj
        [ ("type", J.some (J.String "existingCall"));
          ("callId", J.some (J.String call_id));
          ( "useVoiceBackendObserver",
            if use_voice_backend_observer then J.some (J.Bool true)
            else None ) ]

(* ClientRequest thread/realtime/start: params keep their wire
   shape, transport round-trips through the typed codec, and the
   serialization scope is Thread { thread_id } (common.rs
   thread_id(params.thread_id) arm). *)
type client_request = {
  crq_id : J.t;
  crq_method : string;
  crq_params : J.t;
}

let client_request_of_json json =
  let* () = strict_struct json [ "id"; "method"; "params"; "trace" ] in
  (* RequestId is untagged String | Integer(i64). *)
  let* () =
    match field json "id" with
    | Some (J.String _) -> Ok ()
    | Some (J.Number _ as id) -> (
        match J.as_int64 id with
        | Some _ -> Ok ()
        | None -> Error "invalid type for id")
    | Some _ -> Error "invalid type for id"
    | None -> Error "missing field `id`"
  in
  match (field json "id", string_field json "method", field json "params") with
  | Some id, Some method_, Some params ->
      let* params =
        if method_ = "thread/realtime/start" then
          let* () = require_object params in
          let* () = check_no_duplicates params [ "threadId"; "transport" ] in
          match field params "transport" with
          | None | Some J.Null -> Ok params
          | Some transport ->
              let* typed = thread_realtime_start_transport_of_json transport in
              Ok
                (J.obj
                   (List.map
                      (fun (key, value) ->
                        ( key,
                          J.some
                            (if key = "transport" then
                               thread_realtime_start_transport_to_json typed
                             else value) ))
                      (fields_of params)))
        else Ok params
      in
      Ok { crq_id = id; crq_method = method_; crq_params = params }
  | _ -> Error "missing field in ClientRequest"

let client_request_to_json request =
  J.obj
    [ ("id", J.some request.crq_id);
      ("method", J.some (J.String request.crq_method));
      ("params", J.some request.crq_params) ]

type client_request_serialization_scope =
  | Global of string
  | Thread_scope of string

let client_request_serialization_scope request =
  if request.crq_method = "thread/realtime/start" then
    match string_field request.crq_params "threadId" with
    | Some thread_id -> Some (Thread_scope thread_id)
    | None -> None
  else None

(* ---- model_provider_error.rs ---- *)

type model_provider_error =
  | Model_provider_mismatch of {
      model_provider : string;
      current_model_provider : string;
    }
  | Model_provider_not_configured of { model_provider : string }
  | Model_provider_policy_conflict of {
      model_provider : string;
      required_model_provider : string;
    }

let model_provider_error_to_json = function
  | Model_provider_mismatch { model_provider; current_model_provider } ->
      J.obj
        [ ("type", J.some (J.String "modelProviderMismatch"));
          ("modelProvider", J.some (J.String model_provider));
          ("currentModelProvider", J.some (J.String current_model_provider)) ]
  | Model_provider_not_configured { model_provider } ->
      J.obj
        [ ("type", J.some (J.String "modelProviderNotConfigured"));
          ("modelProvider", J.some (J.String model_provider)) ]
  | Model_provider_policy_conflict
      { model_provider; required_model_provider } ->
      J.obj
        [ ("type", J.some (J.String "modelProviderPolicyConflict"));
          ("modelProvider", J.some (J.String model_provider));
          ( "requiredModelProvider",
            J.some (J.String required_model_provider) ) ]

let model_provider_error_of_json json =
  let* () = strict_struct json [ "type" ] in
  match string_field json "type" with
  | Some "modelProviderMismatch" -> (
      let* () =
        check_no_duplicates json
          [ "modelProvider"; "currentModelProvider" ]
      in
      match
        (string_field json "modelProvider", string_field json "currentModelProvider")
      with
      | Some model_provider, Some current_model_provider ->
          Ok (Model_provider_mismatch { model_provider; current_model_provider })
      | _ -> Error "missing field in ModelProviderMismatch")
  | Some "modelProviderNotConfigured" -> (
      let* () = check_no_duplicates json [ "modelProvider" ] in
      match string_field json "modelProvider" with
      | Some model_provider ->
          Ok (Model_provider_not_configured { model_provider })
      | None -> Error "missing field `modelProvider`")
  | Some "modelProviderPolicyConflict" -> (
      let* () =
        check_no_duplicates json
          [ "modelProvider"; "requiredModelProvider" ]
      in
      match
        ( string_field json "modelProvider",
          string_field json "requiredModelProvider" )
      with
      | Some model_provider, Some required_model_provider ->
          Ok
            (Model_provider_policy_conflict
               { model_provider; required_model_provider })
      | _ -> Error "missing field in ModelProviderPolicyConflict")
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

let model_provider_error_title = function
  | Model_provider_mismatch _ -> "Model provider mismatch"
  | Model_provider_not_configured _ -> "Model provider unavailable"
  | Model_provider_policy_conflict _ -> "Model provider blocked by policy"

let model_provider_error_display = function
  | Model_provider_mismatch { model_provider; current_model_provider } ->
      "This chat uses " ^ model_provider ^ ", but your current provider is "
      ^ current_model_provider ^ ". Switch to " ^ model_provider
      ^ " to continue."
  | Model_provider_not_configured { model_provider } ->
      "This chat uses model provider \xe2\x80\x9c" ^ model_provider
      ^ "\xe2\x80\x9d, which is no longer configured. Restore this \
         provider\xe2\x80\x99s configuration to continue."
  | Model_provider_policy_conflict { model_provider; required_model_provider }
    when model_provider <> required_model_provider ->
      "This chat uses model provider \xe2\x80\x9c" ^ model_provider
      ^ "\xe2\x80\x9d, but your organization requires \xe2\x80\x9c"
      ^ required_model_provider
      ^ "\xe2\x80\x9d. Contact your administrator or start a new chat using \
         the required provider."
  | Model_provider_policy_conflict _ ->
      "This chat\xe2\x80\x99s model provider settings no longer match your \
       organization\xe2\x80\x99s requirements. Contact your administrator or \
       start a new chat using the current provider settings."

(* schemars shape: oneOf tagged variants, every wire field a
   required property (the #[schemars(rename)] field names). *)
let model_provider_error_schema =
  let variant tag fields =
    J.obj
      [ ("type", J.some (J.String "object"));
        ( "properties",
          J.some
            (J.obj
               (("type",
                 J.some
                   (J.obj
                      [ ("type", J.some (J.String "string"));
                        ( "enum",
                          J.some (J.Array [ J.String tag ]) ) ]))
               :: List.map
                    (fun name ->
                      ( name,
                        J.some
                          (J.obj [ ("type", J.some (J.String "string")) ]) ))
                    fields)) );
        ( "required",
          J.some
            (J.Array (List.map (fun name -> J.String name) ("type" :: fields))) )
      ]
  in
  J.obj
    [ ( "oneOf",
        J.some
          (J.Array
             [ variant "modelProviderMismatch"
                 [ "modelProvider"; "currentModelProvider" ];
               variant "modelProviderNotConfigured" [ "modelProvider" ];
               variant "modelProviderPolicyConflict"
                 [ "modelProvider"; "requiredModelProvider" ] ]) ) ]

(* ---- common.rs ClientResponsePayload / ClientResponse ---- *)

(* RequestId is untagged Integer(i64) | String. *)
type request_id = Integer_id of int | String_id of string

let request_id_to_json = function
  | Integer_id value -> J.int value
  | String_id value -> J.String value

(* FsReadFileBytes { data: Vec<u8> } serializes dataBase64 and
   converts into FsReadFileResponse for the typed response. *)
let base64_encode bytes =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((List.length bytes + 2) / 3 * 4) in
  let rec go = function
    | [] -> ()
    | [ a ] ->
        Buffer.add_char buf alphabet.[a lsr 2];
        Buffer.add_char buf alphabet.[(a land 3) lsl 4];
        Buffer.add_string buf "=="
    | [ a; b ] ->
        Buffer.add_char buf alphabet.[a lsr 2];
        Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
        Buffer.add_char buf alphabet.[(b land 15) lsl 2];
        Buffer.add_char buf '='
    | a :: b :: c :: rest ->
        Buffer.add_char buf alphabet.[a lsr 2];
        Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
        Buffer.add_char buf alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
        Buffer.add_char buf alphabet.[c land 63];
        go rest
  in
  go bytes;
  Buffer.contents buf

type client_response_payload =
  | Thread_archive
  | Interrupt_conversation of string
  | Fs_read_file_bytes of int list
  | Get_auth_status of {
      auth_method : string option;
      auth_token : string option;
      requires_openai_auth : bool option;
    }
  | Get_account of {
      user_id : string option;
      account : J.t option;
      requires_openai_auth : bool;
      workspace_routing : J.t option;
    }
  | Get_conversation_summary of { summary_path_bytes : int list }
  | Other_payload of string * J.t

(* serde_json::to_value of the untagged payload; the summary path
   is a PathBuf whose Serialize fails on non-UTF8 bytes with
   classify Data and serde's path wording. *)
let client_response_payload_to_json = function
  | Thread_archive -> Ok (J.obj [])
  | Interrupt_conversation abort_reason ->
      Ok (J.obj [ ("abortReason", J.some (J.String abort_reason)) ])
  | Fs_read_file_bytes data ->
      Ok (J.obj [ ("dataBase64", J.some (J.String (base64_encode data))) ])
  | Get_auth_status { auth_method; auth_token; requires_openai_auth } ->
      Ok
        (J.obj
           [ ("authMethod", J.some (opt_string_json auth_method));
             ("authToken", J.some (opt_string_json auth_token));
             ( "requiresOpenaiAuth",
               J.some
                 (match requires_openai_auth with
                 | None -> J.Null
                 | Some value -> J.Bool value) ) ])
  | Get_account { user_id; account; requires_openai_auth; workspace_routing } ->
      Ok
        (J.obj
           [ ("userId", J.some (opt_string_json user_id));
             ( "account",
               J.some (match account with None -> J.Null | Some v -> v) );
             ("requiresOpenaiAuth", J.some (J.Bool requires_openai_auth));
             ( "workspaceRouting",
               J.some
                 (match workspace_routing with None -> J.Null | Some v -> v) )
           ])
  | Get_conversation_summary { summary_path_bytes } ->
      let bytes =
        String.of_seq (List.to_seq (List.map Char.chr summary_path_bytes))
      in
      if J.utf8_lossy bytes = bytes then
        Ok (J.obj [ ("summary", J.some (J.obj [ ("path", J.some (J.String bytes)) ])) ])
      else
        Error
          ( "Data",
            "path contains invalid UTF-8 characters" )
  | Other_payload (_, json) -> Ok json

let client_response_payload_variant = function
  | Thread_archive -> "ThreadArchive"
  | Interrupt_conversation _ -> "InterruptConversation"
  | Fs_read_file_bytes _ -> "FsReadFileBytes"
  | Get_auth_status _ -> "GetAuthStatus"
  | Get_account _ -> "GetAccount"
  | Get_conversation_summary _ -> "GetConversationSummary"
  | Other_payload (variant, _) -> variant

type client_response = {
  cres_request_id : request_id;
  cres_variant : string;
  cres_payload : client_response_payload;
}

(* InterruptConversation stays JSON-RPC only; FsReadFileBytes maps
   to the FsReadFile typed response. *)
let client_response_payload_into_client_response payload request_id =
  match payload with
  | Interrupt_conversation _ -> None
  | Fs_read_file_bytes _ ->
      Some
        { cres_request_id = request_id;
          cres_variant = "FsReadFile";
          cres_payload = payload }
  | _ ->
      Some
        { cres_request_id = request_id;
          cres_variant = client_response_payload_variant payload;
          cres_payload = payload }

let client_response_into_jsonrpc_parts response =
  match client_response_payload_to_json response.cres_payload with
  | Ok result -> Ok (response.cres_request_id, result)
  | Error _ as error -> error

let client_response_payload_to_jsonrpc_parts payload request_id =
  match client_response_payload_to_json payload with
  | Ok result -> Ok (request_id, result)
  | Error _ as error -> error

let client_response_payload_into_jsonrpc_parts =
  client_response_payload_to_jsonrpc_parts

(* ---- experimental_api.rs derive shapes ---- *)

type experimental_enum_variant_shapes =
  | Exp_unit
  | Exp_tuple of int
  | Exp_named of int
  | Exp_stable_tuple of int

let experimental_enum_reason = function
  | Exp_unit -> Some "enum/unit"
  | Exp_tuple _ -> Some "enum/tuple"
  | Exp_named _ -> Some "enum/named"
  | Exp_stable_tuple _ -> None

(* #[experimental(nested)] fields delegate through Option / Vec /
   HashMap exactly as the blanket impls do (first hit wins). *)
let experimental_nested_option_reason = function
  | None -> None
  | Some value -> experimental_enum_reason value

let experimental_nested_vec_reason values =
  Experimental.experimental_reason_vec
    (List.map experimental_enum_reason values)

let experimental_nested_map_reason entries =
  Experimental.experimental_reason_vec
    (List.map (fun (_, value) -> experimental_enum_reason value) entries)

(* #[experimental("field/optionalCollection")] on Option<Vec<..>>:
   presence alone marks it, even when the collection is empty. *)
let experimental_optional_collection_reason = function
  | None -> None
  | Some _ -> Some "field/optionalCollection"
