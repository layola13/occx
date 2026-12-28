(* Login token-data claim surface (unit-test round 18, T1 config):
   the IdTokenInfo / TokenData bodies of login/src/token_data.rs
   and the KnownPlan display/workspace/serde arms of
   protocol/src/auth.rs that the claim parser in
   Codex_config_auth_claims_proxy_routing reaches.  Claim parsing
   itself stays there; this module carries plan classification,
   the TokenData auth.json record shape, and managed_session_id.

   Upstream semantics pinned here:
   - KnownPlan::display_name / is_workspace_account tables.
   - PlanType serde is untagged over KnownPlan (lowercase renames
     plus hc/education aliases, case-SENSITIVE) then Unknown(raw):
     "PRO" deserializes as Unknown("PRO"), unlike
     PlanType::from_raw_value which ASCII-lowercases first.  The
     claims path uses serde, so it must use plan_type_of_serde_raw.
   - TokenData: id_token (de)serializes as the raw JWT string via
     parse_chatgpt_jwt_claims; oauth_provenance and login_owner_id
     default to None and are skipped when None (legacy records
     never infer provenance from unverified claims); account_id is
     an Option without skip, so it encodes as null.  Unknown
     fields are ignored (no deny_unknown_fields).
   - managed_session_id: login_owner_id when non-empty, else the
     id-token chatgpt_user_id; None when the user id is missing or
     empty, even if a login owner is present.

   Reuse: claim parser + plan raw table from
   Codex_config_auth_claims_proxy_routing, JSON value from
   Codex_config_cloud_bundle_delivery.  ococ has no codex
   token-data record (lib/auth_login.ml is the opencode OAuth
   flow); provider track carries its own auth copy, not linked. *)

module Live = Codex_config_auth_claims_proxy_routing
module C = Codex_config_cloud_bundle_delivery

(* ---------- KnownPlan display / workspace (protocol auth.rs) ---------- *)

let known_plan_display_name = function
  | Live.Plan_free -> "Free"
  | Live.Plan_go -> "Go"
  | Live.Plan_plus -> "Plus"
  | Live.Plan_pro -> "Pro (More)"
  | Live.Plan_prolite -> "Pro"
  | Live.Plan_promax -> "Pro (Max)"
  | Live.Plan_team -> "Team"
  | Live.Plan_self_serve_business_prolite -> "Self Serve Business ProLite"
  | Live.Plan_self_serve_business_usage_based ->
      "Self Serve Business Usage Based"
  | Live.Plan_business -> "Business"
  | Live.Plan_ent26 -> "Enterprise"
  | Live.Plan_enterprise_cbp_automation -> "Enterprise (Automation)"
  | Live.Plan_enterprise_cbp_usage_based -> "Enterprise CBP Usage Based"
  | Live.Plan_enterprise | Live.Plan_hc_consumption | Live.Plan_law
  | Live.Plan_finserv ->
      "Enterprise"
  | Live.Plan_edu -> "Edu"
  | Live.Plan_edu_plus -> "Edu Plus"
  | Live.Plan_edu_pro -> "Edu Pro"
  | Live.Plan_sci -> "Academic Researchers"
  | Live.Plan_sci_plus -> "Academic Researchers Plus"

let known_plan_is_workspace_account = function
  | Live.Plan_team | Live.Plan_self_serve_business_prolite
  | Live.Plan_self_serve_business_usage_based | Live.Plan_business
  | Live.Plan_ent26 | Live.Plan_hc_consumption | Live.Plan_law
  | Live.Plan_finserv | Live.Plan_enterprise_cbp_automation
  | Live.Plan_enterprise_cbp_usage_based | Live.Plan_enterprise
  | Live.Plan_edu | Live.Plan_edu_plus | Live.Plan_edu_pro | Live.Plan_sci
  | Live.Plan_sci_plus ->
      true
  | Live.Plan_free | Live.Plan_go | Live.Plan_plus | Live.Plan_pro
  | Live.Plan_prolite | Live.Plan_promax ->
      false

let plan_type_of_serde_raw = Live.plan_type_of_serde_raw

(* ---------- IdTokenInfo plan accessors ---------- *)

let id_token_plan_display info =
  Option.map
    (function
      | Live.Plan_known plan -> known_plan_display_name plan
      | Live.Plan_unknown raw -> raw)
    info.Live.chatgpt_plan_type

let id_token_plan_raw info =
  Option.map
    (function
      | Live.Plan_known plan -> Live.known_plan_raw_value plan
      | Live.Plan_unknown raw -> raw)
    info.Live.chatgpt_plan_type

let id_token_is_workspace_account info =
  match info.Live.chatgpt_plan_type with
  | Some (Live.Plan_known plan) -> known_plan_is_workspace_account plan
  | Some (Live.Plan_unknown _) | None -> false

(* ---------- TokenData (auth.json record) ---------- *)

type account_oauth_provenance = { issuer : string; client_id : string }

type token_data = {
  id_token : Live.id_token_info;
  access_token : string;
  refresh_token : string;
  oauth_provenance : account_oauth_provenance option;
  login_owner_id : string option;
  account_id : string option;
}

let managed_session_id tokens =
  match tokens.id_token.Live.chatgpt_user_id with
  | None | Some "" -> None
  | Some user_id -> (
      match tokens.login_owner_id with
      | Some owner when owner <> "" -> Some owner
      | _ -> Some user_id)

(* serde derive shape: duplicate known fields error, unknown
   fields ignored, Option fields default to None when missing. *)
let fields_of known = function
  | C.Json_object entries ->
      let rec go seen = function
        | [] -> Ok entries
        | (key, _) :: rest ->
            if List.mem key known && List.mem key seen then
              Error (Printf.sprintf "duplicate field `%s`" key)
            else go (key :: seen) rest
      in
      go [] entries
  | value ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct TokenData"
           (C.json_unexpected value))

let required_string entries name =
  match List.assoc_opt name entries with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (C.Json_string s) -> Ok s
  | Some value ->
      Error
        (Printf.sprintf "invalid type: %s, expected a string for field `%s`"
           (C.json_unexpected value) name)

let optional_string entries name =
  match List.assoc_opt name entries with
  | None | Some C.Json_null -> Ok None
  | Some (C.Json_string s) -> Ok (Some s)
  | Some value ->
      Error
        (Printf.sprintf "invalid type: %s, expected a string for field `%s`"
           (C.json_unexpected value) name)

let provenance_of_json = function
  | C.Json_null -> Ok None
  | C.Json_object _ as value -> (
      match fields_of [ "issuer"; "client_id" ] value with
      | Error _ as e -> e
      | Ok entries -> (
          match
            ( required_string entries "issuer",
              required_string entries "client_id" )
          with
          | Ok issuer, Ok client_id -> Ok (Some { issuer; client_id })
          | Error _ as e, _ -> e
          | _, (Error _ as e) -> e))
  | value ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected struct AccountOAuthProvenance"
           (C.json_unexpected value))

let token_data_of_json value =
  let ( >>= ) = Result.bind in
  fields_of
    [ "id_token"; "access_token"; "refresh_token"; "oauth_provenance";
      "login_owner_id"; "account_id" ]
    value
  >>= fun entries ->
  required_string entries "id_token" >>= fun raw_jwt ->
  Live.deserialize_id_token raw_jwt >>= fun id_token ->
  required_string entries "access_token" >>= fun access_token ->
  required_string entries "refresh_token" >>= fun refresh_token ->
  (match List.assoc_opt "oauth_provenance" entries with
   | None -> Ok None
   | Some value -> provenance_of_json value)
  >>= fun oauth_provenance ->
  optional_string entries "login_owner_id" >>= fun login_owner_id ->
  optional_string entries "account_id" >>= fun account_id ->
  Ok
    { id_token; access_token; refresh_token; oauth_provenance;
      login_owner_id; account_id }

let token_data_to_json tokens =
  let entries =
    [ ("id_token", C.Json_string (Live.serialize_id_token tokens.id_token));
      ("access_token", C.Json_string tokens.access_token);
      ("refresh_token", C.Json_string tokens.refresh_token) ]
  in
  let entries =
    match tokens.oauth_provenance with
    | None -> entries
    | Some provenance ->
        entries
        @ [ ( "oauth_provenance",
              C.Json_object
                [ ("issuer", C.Json_string provenance.issuer);
                  ("client_id", C.Json_string provenance.client_id) ] ) ]
  in
  let entries =
    match tokens.login_owner_id with
    | None -> entries
    | Some owner -> entries @ [ ("login_owner_id", C.Json_string owner) ]
  in
  C.Json_object
    (entries
    @ [ ( "account_id",
          match tokens.account_id with
          | None -> C.Json_null
          | Some account -> C.Json_string account ) ])
