(* App-server account params strict codecs (unit-test
   round 20, 2026-12-27), semantic 1:1 for the upstream
   v2/account.rs LoginAccountParams (internally tagged on
   "type"; LoginAppBrand lowercase codex/chatgpt;
   BedrockProviderId kebab-case amazon-bedrock /
   amazon-bedrock-runtime), the Nullable
   GetAccountRateLimitsParams / GetAccountTokenUsageParams
   arms, and the v1.rs GetConversationSummaryParams
   untagged enum (RolloutPath PathBuf tried before
   ThreadId conversationId).  The envelope previously
   carried these arms as Tagged_params / Nullable_object /
   Untagged_params specs, and normalize_specs checks
   presence/defaults/duplicates but not the type of a
   present field, so a numeric apiKey / accessToken /
   region / threadId, a near-miss appBrand or providerId,
   a numeric rolloutPath and a non-UUID conversationId
   decoded as typed wire (fail-open on the login and
   thread-identity surfaces).  These decoders type-check
   every present field, keep closed enums closed, error
   on duplicate known fields, ignore unknown fields, and
   read Option fields absent-or-null as None, matching
   upstream serde; rendered shapes keep the envelope's
   normalized form (Option fields render null, bool
   defaults skip when false).  Split out of
   codex_app_server_common_envelope_codecs at its
   2000-line cap.
   ococ overlap (registered only, per standing rule):
   ococ has no codex app-server account params surface;
   nothing reused. *)

module J = Codex_json
module V = Codex_app_server_v2_strict_field_validators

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

(* bool default with skip_serializing_if Not::not. *)
let bool_skip_field json name =
  match J.find name json with
  | Some (J.Bool true) -> [ (name, J.Bool true) ]
  | _ -> []

let check_bool_skip_field json name =
  match J.find name json with
  | None | Some (J.Bool _) -> Ok ()
  | Some _ -> Error ("invalid type: expected bool for " ^ name)

(* ---- Nullable account read arms ---- *)

let get_account_rate_limits_params_of_json json =
  let* json = require_object json in
  let* () =
    V.validate_no_duplicate_fields json
      [ "threadId"; "supportsLunaReserve";
        "excludeResetCreditDetails" ]
  in
  let* () =
    V.validate_all
      [ V.check_opt_string_field json "threadId";
        check_bool_skip_field json "supportsLunaReserve";
        check_bool_skip_field json "excludeResetCreditDetails" ]
  in
  Ok
    (J.Object
       (opt_field json "threadId"
        :: bool_skip_field json "supportsLunaReserve"
        @ bool_skip_field json "excludeResetCreditDetails"))

let get_account_token_usage_params_of_json json =
  let* json = require_object json in
  let* () = V.validate_no_duplicate_fields json [ "threadId" ] in
  let* () = V.check_opt_string_field json "threadId" in
  Ok (J.Object [ opt_field json "threadId" ])

(* ---- LoginAccountParams (tag = "type") ---- *)

let bedrock_provider_id_variants =
  [ "amazon-bedrock"; "amazon-bedrock-runtime" ]

let login_account_params_of_json json =
  let* json = require_object json in
  let* () = V.validate_no_duplicate_fields json [ "type" ] in
  match J.find "type" json with
  | Some (J.String tag) -> (
      let render fields =
        Ok (J.Object (("type", J.String tag) :: fields))
      in
      let req_fields names =
        let* () = V.validate_no_duplicate_fields json names in
        let* () =
          V.validate_all
            (List.map (V.check_req_string_field json) names)
        in
        render
          (List.map
             (fun name -> (name, Option.get (J.find name json)))
             names)
      in
      match tag with
      | "apiKey" -> req_fields [ "apiKey" ]
      | "chatgpt" ->
          let* () =
            V.validate_no_duplicate_fields json
              [ "codexStreamlinedLogin";
                "useHostedLoginSuccessPage"; "appBrand" ]
          in
          let* () =
            V.validate_all
              [ check_bool_skip_field json "codexStreamlinedLogin";
                check_bool_skip_field json
                  "useHostedLoginSuccessPage";
                V.check_opt_enum_field json "appBrand"
                  [ "codex"; "chatgpt" ] ]
          in
          render
            (bool_skip_field json "codexStreamlinedLogin"
             @ bool_skip_field json "useHostedLoginSuccessPage"
             @ [ opt_field json "appBrand" ])
      | "chatgptDeviceCode" -> render []
      | "chatgptAuthTokens" ->
          let* () =
            V.validate_no_duplicate_fields json
              [ "accessToken"; "chatgptAccountId";
                "chatgptPlanType" ]
          in
          let* () =
            V.validate_all
              [ V.check_req_string_field json "accessToken";
                V.check_req_string_field json "chatgptAccountId";
                V.check_opt_string_field json "chatgptPlanType" ]
          in
          render
            [ ("accessToken", Option.get (J.find "accessToken" json));
              ( "chatgptAccountId",
                Option.get (J.find "chatgptAccountId" json) );
              opt_field json "chatgptPlanType" ]
      | "amazonBedrock" ->
          let* () =
            V.validate_no_duplicate_fields json
              [ "apiKey"; "region"; "providerId" ]
          in
          let* () =
            V.validate_all
              [ V.check_req_string_field json "apiKey";
                V.check_req_string_field json "region";
                V.check_opt_enum_field json "providerId"
                  bedrock_provider_id_variants ]
          in
          render
            [ ("apiKey", Option.get (J.find "apiKey" json));
              ("region", Option.get (J.find "region" json));
              opt_field json "providerId" ]
      | "amazonBedrockAccessKeys" ->
          let* () =
            V.validate_no_duplicate_fields json
              [ "accessKeyId"; "secretAccessKey"; "sessionToken";
                "region"; "providerId" ]
          in
          let* () =
            V.validate_all
              [ V.check_req_string_field json "accessKeyId";
                V.check_req_string_field json "secretAccessKey";
                V.check_opt_string_field json "sessionToken";
                V.check_req_string_field json "region";
                V.check_opt_enum_field json "providerId"
                  bedrock_provider_id_variants ]
          in
          render
            [ ("accessKeyId", Option.get (J.find "accessKeyId" json));
              ( "secretAccessKey",
                Option.get (J.find "secretAccessKey" json) );
              opt_field json "sessionToken";
              ("region", Option.get (J.find "region" json));
              opt_field json "providerId" ]
      | other -> Error ("unknown variant `" ^ other ^ "`"))
  | _ -> Error "missing field `type`"

(* ---- GetConversationSummaryParams (untagged) ---- *)

let thread_id_shape text =
  let hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  String.length text = 36
  && List.for_all (fun i -> text.[i] = '-') [ 8; 13; 18; 23 ]
  && List.for_all
       (fun i -> List.mem i [ 8; 13; 18; 23 ] || hex text.[i])
       (List.init 36 Fun.id)

(* Untagged order is upstream declaration order: RolloutPath
   first, so a string rolloutPath wins even beside a
   malformed conversationId, and a malformed rolloutPath
   falls through to a valid conversationId.  Duplicate
   known fields fail their variant, as serde struct
   decoding does. *)
let get_conversation_summary_params_of_json json =
  let* json = require_object json in
  let rollout_path =
    let* () = V.validate_no_duplicate_fields json [ "rolloutPath" ] in
    let* () = V.check_req_string_field json "rolloutPath" in
    Ok
      (J.Object
         [ ("rolloutPath", Option.get (J.find "rolloutPath" json)) ])
  in
  match rollout_path with
  | Ok _ as ok -> ok
  | Error _ -> (
      let* () =
        V.validate_no_duplicate_fields json [ "conversationId" ]
      in
      match J.find "conversationId" json with
      | Some (J.String text) when thread_id_shape text ->
          Ok (J.Object [ ("conversationId", J.String text) ])
      | Some (J.String text) ->
          Error ("invalid thread id: " ^ text)
      | Some _ ->
          Error
            "invalid type for conversationId, expected a string"
      | None ->
          Error "data did not match any variant of untagged enum")
