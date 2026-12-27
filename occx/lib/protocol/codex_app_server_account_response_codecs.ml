(* App-server account response strict codecs (unit-test
   round 22, 2026-12-27), semantic 1:1 for the upstream
   v2/account.rs response shapes: Account and
   LoginAccountResponse (internally tagged on "type",
   camelCase variant renames), GetAccountResponse, and
   WorkspaceRouting (AccountRoutingOverride snake_case
   with the explicit NO_CONSTRAINT rename).  The envelope
   previously carried Account / LoginAccountResponse as
   normalize_tagged specs, and normalize_specs checks
   presence/defaults/duplicates but not the type of a
   present field, so a numeric email / planType / loginId /
   authUrl / userCode, a string
   usesCodexManagedCredentials flag and a forged routing
   override decoded as typed wire (fail-open on the
   account identity and login surfaces);
   make_client_response additionally dropped every
   non-ThreadStart response to an empty object.  These
   decoders type-check every present field, keep closed
   enums closed, error on duplicate known fields, ignore
   unknown fields, read Option fields absent-or-null as
   None and fill serde defaults, matching upstream serde;
   rendered shapes keep the envelope's normalized form
   (Option fields render null).  PlanType is the protocol
   account enum (lowercase, explicit snake_case renames):
   an unrecognized string folds to Unknown via
   #[serde(other)] and renders "unknown", never an error
   and never the forged spelling; a non-string planType
   errors.  Split out of
   codex_app_server_common_envelope_codecs at its
   2000-line cap.
   ococ overlap (registered only, per standing rule):
   ococ has no codex app-server account response surface;
   nothing reused.  PlanType wire spellings reuse
   Codex_auth_account_plan_types, the canonical account
   PlanType transcription. *)

module J = Codex_json
module V = Codex_app_server_v2_strict_field_validators
module Plan = Codex_auth_account_plan_types

let ( let* ) = Result.bind

let require_object = function
  | J.Object _ as json -> Ok json
  | J.Null -> Error "invalid type: null, expected struct"
  | _ -> Error "invalid type, expected struct"

(* Option<T> field rendered as null when absent-or-null. *)
let opt_field json name =
  match J.find name json with
  | Some value -> (name, value)
  | None -> (name, J.Null)

let req_field json name = (name, Option.get (J.find name json))

let check_req_bool_field json name =
  match J.find name json with
  | Some (J.Bool _) -> Ok ()
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a boolean")

(* bool with #[serde(default)]: absent reads false and
   renders false (no skip_serializing_if upstream). *)
let check_bool_default_field json name =
  match J.find name json with
  | None | Some (J.Bool _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a boolean")

let bool_default_field json name =
  match J.find name json with
  | Some (J.Bool value) -> (name, J.Bool value)
  | _ -> (name, J.Bool false)

(* Internally tagged dispatch: duplicate tag errors,
   missing/non-string tag is a missing field, unknown tag
   is an unknown variant, matching serde. *)
let tagged json known_tags =
  let* json = require_object json in
  let* () = V.validate_no_duplicate_fields json [ "type" ] in
  match J.find "type" json with
  | Some (J.String tag) when List.mem tag known_tags -> Ok (json, tag)
  | Some (J.String tag) -> Error ("unknown variant `" ^ tag ^ "`")
  | _ -> Error "missing field `type`"

(* ---- Account ---- *)

let account_of_json json =
  let* json, tag =
    tagged json [ "apiKey"; "chatgpt"; "amazonBedrock"; "gcp" ]
  in
  match tag with
  | "apiKey" | "gcp" -> Ok (J.Object [ ("type", J.String tag) ])
  | "amazonBedrock" ->
      let* () =
        V.validate_no_duplicate_fields json
          [ "usesCodexManagedCredentials" ]
      in
      let* () =
        check_bool_default_field json "usesCodexManagedCredentials"
      in
      Ok
        (J.Object
           [ ("type", J.String tag);
             bool_default_field json "usesCodexManagedCredentials" ])
  | _ ->
      (* chatgpt *)
      let* () =
        V.validate_no_duplicate_fields json
          [ "email"; "planType"; "workspaceName" ]
      in
      let* () =
        V.validate_all
          [ V.check_opt_string_field json "email";
            V.check_req_string_field json "planType";
            V.check_opt_string_field json "workspaceName" ]
      in
      let plan =
        match J.find "planType" json with
        | Some (J.String value) ->
            Plan.account_plan_type_to_wire
              (Plan.account_plan_type_of_wire value)
        | _ -> "unknown"
      in
      Ok
        (J.Object
           [ ("type", J.String tag);
             opt_field json "email";
             ("planType", J.String plan);
             opt_field json "workspaceName" ])

let account_to_json = account_of_json

(* ---- LoginAccountResponse ---- *)

let login_account_response_of_json json =
  let* json, tag =
    tagged json
      [ "apiKey"; "chatgpt"; "chatgptDeviceCode";
        "chatgptAuthTokens"; "amazonBedrock" ]
  in
  let req_strings names =
    let* () = V.validate_no_duplicate_fields json names in
    let* () =
      V.validate_all
        (List.map (V.check_req_string_field json) names)
    in
    Ok
      (J.Object
         (("type", J.String tag)
          :: List.map (req_field json) names))
  in
  match tag with
  | "chatgpt" -> req_strings [ "loginId"; "authUrl" ]
  | "chatgptDeviceCode" ->
      req_strings [ "loginId"; "verificationUrl"; "userCode" ]
  | _ -> Ok (J.Object [ ("type", J.String tag) ])

let login_account_response_to_json = login_account_response_of_json

(* ---- WorkspaceRouting ---- *)

let workspace_routing_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "chatgptAccountId"; "backendOrigin";
        "accountRoutingOverride" ]
  in
  let* () =
    V.validate_all
      [ V.check_req_string_field json "chatgptAccountId";
        V.check_req_string_field json "backendOrigin";
        V.check_req_enum_field json "accountRoutingOverride"
          [ "NO_CONSTRAINT"; "us"; "us_cr" ] ]
  in
  Ok
    (J.Object
       [ req_field json "chatgptAccountId";
         req_field json "backendOrigin";
         req_field json "accountRoutingOverride" ])

(* ---- GetAccountResponse ---- *)

let get_account_response_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "account"; "userId"; "requiresOpenaiAuth";
        "workspaceRouting" ]
  in
  let* () =
    V.validate_all
      [ V.check_opt_string_field json "userId";
        check_req_bool_field json "requiresOpenaiAuth" ]
  in
  let* account =
    match J.find "account" json with
    | None | Some J.Null -> Ok J.Null
    | Some value -> account_of_json value
  in
  let* routing =
    match J.find "workspaceRouting" json with
    | None | Some J.Null -> Ok J.Null
    | Some value -> workspace_routing_of_json value
  in
  Ok
    (J.Object
       [ ("account", account);
         opt_field json "userId";
         req_field json "requiresOpenaiAuth";
         ("workspaceRouting", routing) ])

let get_account_response_to_json = get_account_response_of_json
