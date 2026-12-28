(* Config live-body wiring semantics (round 9, T1 config line):
   the decision logic behind the injected transport/auth/proxy
   facts of earlier rounds, plus serde_json malformed-payload
   error wording, UCD/IDNA version pinning + differential
   registration shape, and the config JSON Schema constraint
   keyword inventory.

   Upstream correspondence (baseline 52baeae):
   - login/src/token_data.rs: decode_jwt_payload /
     parse_chatgpt_jwt_claims / parse_jwt_expiration /
     parse_chatgpt_account_user_id / IdTokenInfo(+Error) -- the
     JWT claim parsing backend-client with_bearer_token uses for
     fedramp routing of cloud config traffic.
   - protocol/src/auth.rs: PlanType::from_raw_value / KnownPlan
     spellings reached from those claims.
   - backend-client/src/client.rs: headers_with assembly order
     (user-agent, auth resolve+apply, chatgpt-account-id,
     X-OpenAI-Fedramp, validate), exec_request vs
     exec_request_detailed error classification, exec_bootstrap_get
     retry sequence, get_config_bundle / get_user_settings /
     list_workspace_messages / get_accounts_check request
     construction order over an injected transport.
   - http-client/src/outbound_proxy.rs (965 lines): proxy routing
     behind HttpClientFactory -- OutboundProxyPolicy, route
     resolution order (system decision, then environment, then
     direct), env-var fallback chains per scheme kind, NO_PROXY
     matching, PAC proxy-list token parsing, system-proxy cache
     TTL/eviction/key shape, build-error wording.
   - serde_json 1.0.157 (Cargo.lock pin) + serde derive data-error
     wording: ErrorCode message table, "at line L column C"
     suffix + position computation, Category classification
     (is_data / is_syntax / is_eof / is_io), and a malformed-input
     scanner mirroring read.rs error decisions for the payloads
     config decodes (bundle / accounts / settings).
   - UCD/IDNA pins from Cargo.lock (url 2.5.9, idna 1.1.0,
     idna_adapter 1.2.1, icu_normalizer/icu_properties 2.2.0,
     unicode-normalization 0.1.25) vs this track's transcribed
     Unicode 15.1.0 tables (Codex_config_unicode /
     Codex_config_idna): pin record + differential-entry registry
     shape for post-15.1 code points.  The registry shape is
     occx-side bookkeeping (upstream has no such registry); it is
     labelled as such and fabricates no upstream counts.
   - config/src/schema.rs + config-schema/src/main.rs via the
     checked-in core/config.schema.json: constraint-keyword
     inventory actually emitted (counts from the fixture) and
     draft-07 keyword semantics as schemars 0.8.22 emits them.

   Reuse (iron rule): JSON value/parser from Codex_config_cloud_bundle_delivery
   (ococ lib/json.ml value shape); backend client record, header
   assembly base, RequestError and URL builders from
   Codex_config_cloud_backend; trim from Codex_config_path_and_shell_env.
   ococ has no JWT claim parser (lib/auth_login.ml is the
   opencode OAuth flow, different surface -- rewritten per lion
   criterion), no system-proxy/PAC routing (sqrequest proxy use
   is a fixed egress, no env/PAC semantics), and no serde_json
   error taxonomy; those are new code, noted per section.
   No real network execution: transport, system-proxy resolution
   and auth application stay injected callbacks; only order,
   construction and error classification are transcribed. *)

module C = Codex_config_cloud_bundle_delivery
module CB = Codex_config_cloud_backend
module LT = Codex_config_path_and_shell_env

type coverage_entry = {
  upstream_path : string;
  upstream_lines : int;
  occx_symbol : string;
  status : string;
}

let live_coverage =
  [
    { upstream_path = "login/src/token_data.rs"; upstream_lines = 250;
      occx_symbol = "decode_jwt_payload / parse_chatgpt_jwt_claims";
      status = "transcribed (claims, guards, error wording)" };
    { upstream_path = "protocol/src/auth.rs (PlanType slice)";
      upstream_lines = 120; occx_symbol = "plan_type_of_raw_value";
      status = "transcribed (known spellings + unknown passthrough)" };
    { upstream_path = "backend-client/src/client.rs (config slice)";
      upstream_lines = 1519;
      occx_symbol = "headers_with_steps / exec_*_sequence";
      status = "order + error classification; transport injected" };
    { upstream_path = "http-client/src/outbound_proxy.rs";
      upstream_lines = 965; occx_symbol = "resolve_proxy_route";
      status = "transcribed; platform PAC/WinHTTP resolver injected" };
    { upstream_path = "serde_json 1.0.157 error surface";
      upstream_lines = 0; occx_symbol = "serde_json_error_code table";
      status = "message table + scanner; byte-verify post-hard-rule" };
    { upstream_path = "Cargo.lock UCD/IDNA pins";
      upstream_lines = 0; occx_symbol = "ucd_idna_pins";
      status = "pins recorded; differential registry shape only" };
    { upstream_path = "core/config.schema.json keyword inventory";
      upstream_lines = 0; occx_symbol = "schema_keyword_inventory";
      status = "counts from fixture + draft-07 semantics" };
  ]

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

(* ---------- base64 URL_SAFE_NO_PAD (base64 crate 0.22) ----------

   decode_jwt_payload uses general_purpose::URL_SAFE_NO_PAD:
   alphabet A-Za-z0-9-_ , padding '=' is NOT accepted (it is an
   invalid byte for this engine), and a leftover single symbol
   (input length mod 4 = 1) is InvalidLength.  DecodeError
   Display wording from the base64 crate, transcribed verbatim:
   - InvalidByte(index, byte): "Invalid byte {byte}, offset {index}."
   - InvalidLength(len): "Encoded text cannot have a 6-bit remainder."
     (0.22 wording; the length itself is not printed)
   - InvalidLastSymbol(index, byte):
     "Invalid last symbol {byte}, offset {index}."
   - InvalidPadding: "Invalid padding"
   ococ note: ococ lib has several ad-hoc base64 helpers for
   opencode surfaces; none reproduce the crate's error taxonomy,
   so the decoder + errors are written here. *)

type base64_decode_error =
  | B64_invalid_byte of int * int (* offset, byte *)
  | B64_invalid_length of int
  | B64_invalid_last_symbol of int * int
  | B64_invalid_padding

let base64_decode_error_to_string = function
  | B64_invalid_byte (index, byte) ->
      Printf.sprintf "Invalid byte %d, offset %d." byte index
  | B64_invalid_length _ ->
      "Encoded text cannot have a 6-bit remainder."
  | B64_invalid_last_symbol (index, byte) ->
      Printf.sprintf "Invalid last symbol %d, offset %d." byte index
  | B64_invalid_padding -> "Invalid padding"

let base64_url_value = function
  | 'A' .. 'Z' as c -> Some (Char.code c - Char.code 'A')
  | 'a' .. 'z' as c -> Some (Char.code c - Char.code 'a' + 26)
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0' + 52)
  | '-' -> Some 62
  | '_' -> Some 63
  | _ -> None

(* URL_SAFE_NO_PAD decode.  Trailing-bit strictness: the crate
   rejects non-zero discarded bits in the final symbol
   (InvalidLastSymbol) -- e.g. a 2-symbol tail encodes one byte
   from 12 bits, the low 4 bits of the second symbol must be 0;
   a 3-symbol tail encodes two bytes from 18 bits, the low 2
   bits of the third symbol must be 0. *)
let base64_url_no_pad_decode input
    : (string, base64_decode_error) result =
  let n = String.length input in
  if n mod 4 = 1 then Error (B64_invalid_length n)
  else
    let values = Array.make n 0 in
    let rec validate i =
      if i = n then Ok ()
      else
        match base64_url_value input.[i] with
        | Some v ->
            values.(i) <- v;
            validate (i + 1)
        | None -> Error (B64_invalid_byte (i, Char.code input.[i]))
    in
    match validate 0 with
    | Error e -> Error e
    | Ok () ->
        let tail = n mod 4 in
        let last_bad =
          if tail = 2 && values.(n - 1) land 0x0f <> 0 then
            Some (n - 1)
          else if tail = 3 && values.(n - 1) land 0x03 <> 0 then
            Some (n - 1)
          else None
        in
        (match last_bad with
         | Some i ->
             Error (B64_invalid_last_symbol (i, Char.code input.[i]))
         | None ->
             let buf = Buffer.create (n * 3 / 4 + 3) in
             let rec groups i =
               if i + 4 <= n then begin
                 let v =
                   (values.(i) lsl 18) lor (values.(i + 1) lsl 12)
                   lor (values.(i + 2) lsl 6) lor values.(i + 3)
                 in
                 Buffer.add_char buf (Char.chr ((v lsr 16) land 0xff));
                 Buffer.add_char buf (Char.chr ((v lsr 8) land 0xff));
                 Buffer.add_char buf (Char.chr (v land 0xff));
                 groups (i + 4)
               end
               else if tail = 2 then begin
                 let v = (values.(i) lsl 6) lor values.(i + 1) in
                 Buffer.add_char buf (Char.chr ((v lsr 4) land 0xff))
               end
               else if tail = 3 then begin
                 let v =
                   (values.(i) lsl 12) lor (values.(i + 1) lsl 6)
                   lor values.(i + 2)
                 in
                 Buffer.add_char buf (Char.chr ((v lsr 10) land 0xff));
                 Buffer.add_char buf (Char.chr ((v lsr 2) land 0xff))
               end
             in
             groups 0;
             Ok (Buffer.contents buf))

(* ---------- PlanType (protocol/src/auth.rs) ---------- *)

type known_plan =
  | Plan_free
  | Plan_go
  | Plan_plus
  | Plan_pro
  | Plan_prolite
  | Plan_promax
  | Plan_team
  | Plan_self_serve_business_prolite
  | Plan_self_serve_business_usage_based
  | Plan_business
  | Plan_ent26
  | Plan_hc_consumption
  | Plan_law
  | Plan_finserv
  | Plan_enterprise_cbp_automation
  | Plan_enterprise_cbp_usage_based
  | Plan_enterprise
  | Plan_edu
  | Plan_edu_plus
  | Plan_edu_pro
  | Plan_sci
  | Plan_sci_plus

type plan_type = Plan_known of known_plan | Plan_unknown of string

(* from_raw_value: ASCII-lowercase match; "hc" aliases enterprise,
   "education" aliases edu; unknown keeps the RAW spelling. *)
let plan_type_of_raw_value raw =
  match String.lowercase_ascii raw with
  | "free" -> Plan_known Plan_free
  | "go" -> Plan_known Plan_go
  | "plus" -> Plan_known Plan_plus
  | "pro" -> Plan_known Plan_pro
  | "prolite" -> Plan_known Plan_prolite
  | "promax" -> Plan_known Plan_promax
  | "team" -> Plan_known Plan_team
  | "self_serve_business_prolite" ->
      Plan_known Plan_self_serve_business_prolite
  | "self_serve_business_usage_based" ->
      Plan_known Plan_self_serve_business_usage_based
  | "business" -> Plan_known Plan_business
  | "ent26" -> Plan_known Plan_ent26
  | "hc_consumption" -> Plan_known Plan_hc_consumption
  | "law" -> Plan_known Plan_law
  | "finserv" -> Plan_known Plan_finserv
  | "enterprise_cbp_automation" ->
      Plan_known Plan_enterprise_cbp_automation
  | "enterprise_cbp_usage_based" ->
      Plan_known Plan_enterprise_cbp_usage_based
  | "enterprise" | "hc" -> Plan_known Plan_enterprise
  | "education" | "edu" -> Plan_known Plan_edu
  | "edu_plus" -> Plan_known Plan_edu_plus
  | "edu_pro" -> Plan_known Plan_edu_pro
  | "sci" -> Plan_known Plan_sci
  | "sci_plus" -> Plan_known Plan_sci_plus
  | _ -> Plan_unknown raw

let known_plan_raw_value = function
  | Plan_free -> "free"
  | Plan_go -> "go"
  | Plan_plus -> "plus"
  | Plan_pro -> "pro"
  | Plan_prolite -> "prolite"
  | Plan_promax -> "promax"
  | Plan_team -> "team"
  | Plan_self_serve_business_prolite -> "self_serve_business_prolite"
  | Plan_self_serve_business_usage_based ->
      "self_serve_business_usage_based"
  | Plan_business -> "business"
  | Plan_ent26 -> "ent26"
  | Plan_hc_consumption -> "hc_consumption"
  | Plan_law -> "law"
  | Plan_finserv -> "finserv"
  | Plan_enterprise_cbp_automation -> "enterprise_cbp_automation"
  | Plan_enterprise_cbp_usage_based -> "enterprise_cbp_usage_based"
  | Plan_enterprise -> "enterprise"
  | Plan_edu -> "edu"
  | Plan_edu_plus -> "edu_plus"
  | Plan_edu_pro -> "edu_pro"
  | Plan_sci -> "sci"
  | Plan_sci_plus -> "sci_plus"

(* PlanType untagged serde (protocol/src/auth.rs): exact KnownPlan
   spellings/aliases only, case-SENSITIVE; anything else is
   Unknown with the raw spelling preserved.  The claims path
   deserializes PlanType, so it uses this, not the lowercasing
   from_raw_value above ("PRO" is Unknown, never Known Pro). *)
let plan_type_of_serde_raw raw =
  match raw with
  | "free" -> Plan_known Plan_free
  | "go" -> Plan_known Plan_go
  | "plus" -> Plan_known Plan_plus
  | "pro" -> Plan_known Plan_pro
  | "prolite" -> Plan_known Plan_prolite
  | "promax" -> Plan_known Plan_promax
  | "team" -> Plan_known Plan_team
  | "self_serve_business_prolite" ->
      Plan_known Plan_self_serve_business_prolite
  | "self_serve_business_usage_based" ->
      Plan_known Plan_self_serve_business_usage_based
  | "business" -> Plan_known Plan_business
  | "ent26" -> Plan_known Plan_ent26
  | "hc_consumption" -> Plan_known Plan_hc_consumption
  | "law" -> Plan_known Plan_law
  | "finserv" -> Plan_known Plan_finserv
  | "enterprise_cbp_automation" ->
      Plan_known Plan_enterprise_cbp_automation
  | "enterprise_cbp_usage_based" ->
      Plan_known Plan_enterprise_cbp_usage_based
  | "enterprise" | "hc" -> Plan_known Plan_enterprise
  | "education" | "edu" -> Plan_known Plan_edu
  | "edu_plus" -> Plan_known Plan_edu_plus
  | "edu_pro" -> Plan_known Plan_edu_pro
  | "sci" -> Plan_known Plan_sci
  | "sci_plus" -> Plan_known Plan_sci_plus
  | _ -> Plan_unknown raw

(* ---------- JWT claims (login/src/token_data.rs) ---------- *)

type id_token_info = {
  email : string option;
  chatgpt_plan_type : plan_type option;
  chatgpt_user_id : string option;
  chatgpt_account_id : string option;
  chatgpt_account_is_fedramp : bool;
  raw_jwt : string;
}

let id_token_info_default =
  { email = None; chatgpt_plan_type = None; chatgpt_user_id = None;
    chatgpt_account_id = None; chatgpt_account_is_fedramp = false;
    raw_jwt = "" }

let id_token_is_fedramp_account info = info.chatgpt_account_is_fedramp

(* IdTokenInfoError: InvalidFormat wording verbatim; Base64/Json
   are #[error(transparent)] -- the inner Display passes through.
   The Json arm keeps the serde_json category because
   with_bearer_token branches on err.is_data(). *)
type serde_json_category = Sj_io | Sj_syntax | Sj_data | Sj_eof

type id_token_info_error =
  | Id_invalid_format
  | Id_base64 of base64_decode_error
  | Id_json of serde_json_category * string

let id_token_info_error_to_string = function
  | Id_invalid_format -> "invalid ID token format"
  | Id_base64 e -> base64_decode_error_to_string e
  | Id_json (_, message) -> message

let json_field value name =
  match value with
  | C.Json_object entries -> List.assoc_opt name entries
  | _ -> None

let json_opt_string value name =
  match json_field value name with
  | None | Some C.Json_null -> Ok None
  | Some (C.Json_string s) -> Ok (Some s)
  | Some value ->
      Error
        (Id_json
           ( Sj_data,
             Printf.sprintf
               "invalid type: %s, expected a string for field `%s`"
               (C.json_unexpected value) name ))

let json_opt_bool_default value name =
  match json_field value name with
  | None -> Ok false
  | Some (C.Json_bool b) -> Ok b
  | Some value ->
      Error
        (Id_json
           ( Sj_data,
             Printf.sprintf
               "invalid type: %s, expected a boolean for field `%s`"
               (C.json_unexpected value) name ))

(* serde derive struct shape: the value must be an object (a
   non-object namespace/top-level is a data error, never silently
   defaulted claims) and duplicate known fields error instead of
   first-wins.  Unknown fields stay ignored. *)
let struct_entries struct_name known value =
  match value with
  | C.Json_object entries ->
      let rec go seen = function
        | [] -> Ok entries
        | (key, _) :: rest ->
            if List.mem key known && List.mem key seen then
              Error
                (Id_json
                   (Sj_data, Printf.sprintf "duplicate field `%s`" key))
            else go (key :: seen) rest
      in
      go [] entries
  | value ->
      Error
        (Id_json
           ( Sj_data,
             Printf.sprintf "invalid type: %s, expected struct %s"
               (C.json_unexpected value) struct_name ))

let namespace_entries struct_name known value =
  match value with
  | None | Some C.Json_null -> Ok None
  | Some value -> (
      match struct_entries struct_name known value with
      | Ok entries -> Ok (Some (C.Json_object entries))
      | Error _ as e -> e)

(* decode_jwt_payload envelope: split('.') takes the first three
   parts; header/payload/signature must each be present and
   non-empty.  NOTE upstream quirk: a fourth part is NOT checked
   here (parts.next() x3 only) -- "a.b.c.d" decodes payload "b".
   parse_chatgpt_account_user_id adds its own count==3 guard.
   Payload bytes go through serde_json::from_slice: invalid UTF-8
   inside strings / syntax errors are Sj_syntax/Sj_eof, type
   mismatches against the claim struct are Sj_data. *)
let jwt_payload_bytes jwt : (string, id_token_info_error) result =
  match String.split_on_char '.' jwt with
  | header :: payload :: signature :: _
    when header <> "" && payload <> "" && signature <> "" -> (
      match base64_url_no_pad_decode payload with
      | Ok bytes -> Ok bytes
      | Error e -> Error (Id_base64 e))
  | _ -> Error Id_invalid_format

let jwt_claims_json jwt : (C.json_value, id_token_info_error) result =
  match jwt_payload_bytes jwt with
  | Error e -> Error e
  | Ok bytes -> (
      match C.json_parse bytes with
      | Ok value -> Ok value
      | Error message -> Error (Id_json (Sj_syntax, message)))

let profile_claims_namespace = "https://api.openai.com/profile"
let auth_claims_namespace = "https://api.openai.com/auth"

(* parse_chatgpt_jwt_claims: email = top-level email, else
   profile-namespace email; auth namespace absent -> all-None
   claims with fedramp false (NOT an error); chatgpt_user_id
   falls back to user_id.  Unknown claim fields are ignored
   (no deny_unknown_fields). *)
let parse_chatgpt_jwt_claims jwt
    : (id_token_info, id_token_info_error) result =
  match jwt_claims_json jwt with
  | Error e -> Error e
  | Ok claims -> (
      let ( >>= ) = Result.bind in
      struct_entries "IdClaims"
        [ "email"; profile_claims_namespace; auth_claims_namespace ]
        claims
      >>= fun _ ->
      json_opt_string claims "email" >>= fun top_email ->
      namespace_entries "ProfileClaims" [ "email" ]
        (json_field claims profile_claims_namespace)
      >>= fun profile ->
      (match profile with
       | None -> Ok None
       | Some profile -> json_opt_string profile "email")
      >>= fun profile_email ->
      let email =
        match top_email with Some _ -> top_email | None -> profile_email
      in
      namespace_entries "AuthClaims"
        [ "chatgpt_plan_type"; "chatgpt_user_id"; "user_id";
          "chatgpt_account_id"; "chatgpt_account_is_fedramp" ]
        (json_field claims auth_claims_namespace)
      >>= function
      | None ->
          Ok { id_token_info_default with email; raw_jwt = jwt }
      | Some auth ->
          json_opt_string auth "chatgpt_plan_type" >>= fun plan_raw ->
          json_opt_string auth "chatgpt_user_id" >>= fun user_id ->
          json_opt_string auth "user_id" >>= fun legacy_user_id ->
          json_opt_string auth "chatgpt_account_id" >>= fun account_id ->
          json_opt_bool_default auth "chatgpt_account_is_fedramp"
          >>= fun fedramp ->
          Ok
            { email;
              chatgpt_plan_type =
                Option.map plan_type_of_serde_raw plan_raw;
              chatgpt_user_id =
                (match user_id with
                 | Some _ -> user_id
                 | None -> legacy_user_id);
              chatgpt_account_id = account_id;
              chatgpt_account_is_fedramp = fedramp;
              raw_jwt = jwt })

(* parse_jwt_expiration: StandardJwtClaims { exp: Option<i64> };
   DateTime::<Utc>::from_timestamp(exp, 0) is None outside the
   representable range (about +/-262k years), collapsing to None
   rather than erroring. *)
let chrono_timestamp_range = (-8334601228800L, 8210266876799L)

let parse_jwt_expiration jwt
    : (int64 option, id_token_info_error) result =
  match jwt_claims_json jwt with
  | Error e -> Error e
  | Ok claims -> (
      match struct_entries "StandardJwtClaims" [ "exp" ] claims with
      | Error e -> Error e
      | Ok _ -> (
      match json_field claims "exp" with
      | None | Some C.Json_null -> Ok None
      | Some (C.Json_number raw) -> (
          match Int64.of_string_opt raw with
          | Some exp ->
              let lo, hi = chrono_timestamp_range in
              if exp >= lo && exp <= hi then Ok (Some exp)
              else Ok None
          | None ->
              Error
                (Id_json
                   ( Sj_data,
                     Printf.sprintf "invalid type: %s, expected i64"
                       (C.json_unexpected (C.Json_number raw)) )))
      | Some value ->
          Error
            (Id_json
               ( Sj_data,
                 Printf.sprintf "invalid type: %s, expected i64"
                   (C.json_unexpected value) ))))

(* parse_chatgpt_account_user_id: membership parsing is separate
   so a malformed optional membership disables local verification
   without breaking login.  Guard order: blank/padded account_id
   -> Ok None (before any JWT check); segment count != 3 ->
   InvalidFormat; auth namespace missing -> Ok None; account
   mismatch -> Ok None; user id filtered to non-empty unpadded. *)
let parse_chatgpt_account_user_id jwt ~account_id
    : (string option, id_token_info_error) result =
  if account_id = "" || LT.trim_ascii_ws account_id <> account_id then Ok None
  else if List.length (String.split_on_char '.' jwt) <> 3 then
    Error Id_invalid_format
  else
    match jwt_claims_json jwt with
    | Error e -> Error e
    | Ok claims -> (
        let ( >>= ) = Result.bind in
        struct_entries "AccountUserClaims" [ auth_claims_namespace ]
          claims
        >>= fun _ ->
        namespace_entries "AccountUserAuthClaims"
          [ "chatgpt_account_user_id"; "chatgpt_account_id" ]
          (json_field claims auth_claims_namespace)
        >>= function
        | None -> Ok None
        | Some auth ->
            json_opt_string auth "chatgpt_account_id" >>= fun claim_acct ->
            if claim_acct <> Some account_id then Ok None
            else
              json_opt_string auth "chatgpt_account_user_id"
              >>= fun user_id ->
              Ok
                (match user_id with
                 | Some id when id <> "" && LT.trim_ascii_ws id = id -> Some id
                 | _ -> None))

(* serialize_id_token: the raw JWT string; deserialize_id_token:
   parse, mapping the error through serde::de::Error::custom --
   so auth.json load failures carry the Display wording above. *)
let serialize_id_token info = info.raw_jwt

let deserialize_id_token raw =
  match parse_chatgpt_jwt_claims raw with
  | Ok info -> Ok info
  | Error e -> Error (id_token_info_error_to_string e)

(* with_bearer_token fedramp decision (backend-client client.rs),
   now over the real claim parser instead of injected facts:
   - custom config server (config_server_base_url present):
     claims are never parsed (its own OAuth tokens);
   - parse Ok: is_fedramp_account |= claims.is_fedramp_account();
   - Json error with is_data(): bail "Invalid ChatGPT access
     token claims" -- a well-formed JWT whose claims have wrong
     types is a hard error;
   - any other error (InvalidFormat / Base64 / syntax / eof):
     opaque bearer token, no routing claims, silently continue. *)
type bearer_token_outcome =
  | Bearer_fedramp of bool (* OR into provider flag *)
  | Bearer_invalid_claims (* bail wording below *)
  | Bearer_opaque

let invalid_chatgpt_claims_message = "Invalid ChatGPT access token claims"

let with_bearer_token_outcome ~is_config_server ~token_present token =
  if is_config_server || not token_present then Bearer_opaque
  else
    match parse_chatgpt_jwt_claims token with
    | Ok claims -> Bearer_fedramp (id_token_is_fedramp_account claims)
    | Error (Id_json (Sj_data, _)) -> Bearer_invalid_claims
    | Error _ -> Bearer_opaque

(* ---------- outbound proxy routing ----------
   http-client/src/outbound_proxy.rs.  Module doc verbatim gist:
   "When enabled, platform system discovery is tried first,
   explicit environment proxies are the fallback, and the final
   fallback is a direct connection.  When disabled, callers
   retain the existing reqwest builder behavior."
   ococ note: no counterpart -- opencode/sqrequest proxy handling
   is a fixed egress choice, without system/PAC/env resolution. *)

type client_route_class = Route_auth | Route_api | Route_websocket | Route_other

let client_route_class_to_string = function
  | Route_auth -> "auth"
  | Route_api -> "api"
  | Route_websocket -> "wss"
  | Route_other -> "other"

type route_failure_class =
  | Proxy_resolution_unavailable
  | Connect_timeout
  | Proxy_authentication_required
  | Tls_error
  | Invalid_proxy_config
  | Unsupported_proxy_scheme
  | Resolver_error

let route_failure_class_to_string = function
  | Proxy_resolution_unavailable -> "proxy_resolution_unavailable"
  | Connect_timeout -> "connect_timeout"
  | Proxy_authentication_required -> "proxy_407"
  | Tls_error -> "tls_error"
  | Invalid_proxy_config -> "invalid_proxy_config"
  | Unsupported_proxy_scheme -> "unsupported_proxy_scheme"
  | Resolver_error -> "resolver_error"

(* Callers must choose explicitly so omitting feature resolution
   cannot silently select legacy behavior. *)
type outbound_proxy_policy = Reqwest_default | Respect_system_proxy

(* Proxy URLs / no_proxy are redacted from Debug (may contain
   credentials or private hostnames). *)
type outbound_proxy_route =
  | Transport_default
  | Direct
  | Proxy of { url : string; no_proxy : string option }

let outbound_proxy_route_debug = function
  | Transport_default -> "TransportDefault"
  | Direct -> "Direct"
  | Proxy _ -> "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }"

(* proxy_env_value: the uppercase spelling wins if present at
   all -- an empty uppercase value masks the lowercase one --
   and the surviving value is filtered for emptiness
   (env.var(upper).or_else(lower).filter(non-empty) upstream;
   mixed-case spellings are NOT read). *)
let proxy_env_value ~env upper =
  let lower = String.lowercase_ascii upper in
  let value =
    match env upper with Some _ as value -> value | None -> env lower
  in
  match value with Some v when v <> "" -> Some v | _ -> None

(* The factory's ChatGPT cookie store is shared by clones
   (Arc upstream): cloning copies the factory record but not
   the store, while value equality compares the configured
   cookies, not store identity.  The jar itself lives in
   Codex_config_http_client_surface; the store cell here
   carries the configured cookies and the mutable jar slot. *)
type chatgpt_cookie_store = {
  configured_cookies : string list;
  cookie_jar : string list ref;
}

type http_client_factory = {
  outbound_proxy_policy : outbound_proxy_policy;
  system_proxy_fallback : bool;
  protect_sensitive_headers : bool;
  chatgpt_cookie_store : chatgpt_cookie_store option;
  network_policy_key : string;
}

let http_client_factory_new policy =
  { outbound_proxy_policy = policy; system_proxy_fallback = false;
    protect_sensitive_headers = false; chatgpt_cookie_store = None;
    network_policy_key = "unmanaged" }

let factory_clone factory = { factory with outbound_proxy_policy = factory.outbound_proxy_policy }

let factory_with_network_policy_key factory key =
  { factory with network_policy_key = key }

let factory_chatgpt_cookie_store factory = factory.chatgpt_cookie_store

(* PartialEq upstream: policy, fallback, sensitive-header
   protection, network policy and the configured cookies
   (store identity does not participate). *)
let factory_equal a b =
  a.outbound_proxy_policy = b.outbound_proxy_policy
  && a.system_proxy_fallback = b.system_proxy_fallback
  && a.protect_sensitive_headers = b.protect_sensitive_headers
  && a.network_policy_key = b.network_policy_key
  && Option.map (fun store -> store.configured_cookies)
       a.chatgpt_cookie_store
     = Option.map (fun store -> store.configured_cookies)
         b.chatgpt_cookie_store

let factory_with_sensitive_header_protection f =
  { f with protect_sensitive_headers = true }

let factory_with_outbound_proxy_policy f policy =
  { f with outbound_proxy_policy = policy }

(* Allows bootstrap callers to retry through the system proxy
   when their request is safe to replay; does not change routing
   or enable retries for ordinary HTTP requests. *)
let factory_with_system_proxy_fallback f =
  { f with system_proxy_fallback = true }

let factory_allows_system_proxy_fallback f =
  f.system_proxy_fallback && f.outbound_proxy_policy = Reqwest_default

(* with_chatgpt_cookies: empty iterator -> no store; a fresh
   store replaces any previous one. *)
let factory_with_chatgpt_cookies f cookies =
  { f with
    chatgpt_cookie_store =
      (if cookies = [] then None
       else
         Some { configured_cookies = cookies; cookie_jar = ref [] }) }

(* reusable_default_proxy (macOS): both HTTP and HTTPS env
   proxies configured -> the transport default is reusable
   without consulting the OS; a partial override can still
   pick up the missing values from the OS, so it is not
   reusable; with no env proxies the route is Direct only
   when the OS manual proxies are known disabled.  The OS
   lookup is a thunk upstream and must not run on the first
   two arms. *)
let reusable_default_proxy ~env ~disabled =
  let configured name = proxy_env_value ~env name <> None in
  let http = configured "HTTP_PROXY" in
  let https = configured "HTTPS_PROXY" in
  if http && https then Some Transport_default
  else if http || https || configured "ALL_PROXY" then None
  else match disabled () with Some true -> Some Direct | _ -> None

type env_proxy_kind = Env_http | Env_https | Env_secure_websocket | Env_other

(* scheme via http::Uri parse, ASCII-lowercased; unparseable or
   unknown scheme -> Other. *)
let url_scheme url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = String.sub url 0 i in
      let valid =
        String.length scheme > 0
        && (let c = scheme.[0] in
            (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
               || (c >= '0' && c <= '9') || c = '+' || c = '-' || c = '.')
             scheme
      in
      if valid then Some (String.lowercase_ascii scheme) else None

let env_proxy_kind_of_url url =
  match url_scheme url with
  | Some ("http" | "ws") -> Env_http
  | Some "https" -> Env_https
  | Some "wss" -> Env_secure_websocket
  | _ -> Env_other

(* WebSocket schemes resolve through HTTP equivalents so PAC /
   system APIs apply the same policy.  Prefix match is exact
   lowercase "wss://" / "ws://" (strip_prefix, no case folding). *)
let proxy_resolution_url url =
  if starts_with url "wss://" then
    "https://" ^ String.sub url 6 (String.length url - 6)
  else if starts_with url "ws://" then
    "http://" ^ String.sub url 5 (String.length url - 5)
  else url

type request_origin = { scheme : string; host : string; port : int }

(* RequestOrigin::parse: http::Uri, scheme + host required, host
   brackets trimmed + lowercased, port explicit or scheme
   default (http/ws 80, https/wss 443, other scheme -> None). *)
let request_origin_parse url =
  match url_scheme url with
  | None -> None
  | Some scheme -> (
      let rest =
        String.sub url (String.length scheme + 1)
          (String.length url - String.length scheme - 1)
      in
      if not (starts_with rest "//") then None
      else
        let authority =
          let s = String.sub rest 2 (String.length rest - 2) in
          let cut =
            List.fold_left
              (fun acc c ->
                match (acc, String.index_opt s c) with
                | None, x -> x
                | Some a, Some b -> Some (min a b)
                | Some a, None -> Some a)
              None [ '/'; '?'; '#' ]
          in
          match cut with None -> s | Some i -> String.sub s 0 i
        in
        let hostport =
          match String.rindex_opt authority '@' with
          | Some i ->
              String.sub authority (i + 1)
                (String.length authority - i - 1)
          | None -> authority
        in
        (* An explicit port must be a u16 digit string (empty
           means no port); anything else fails the whole Uri
           parse upstream, so the origin is None and routing
           fails closed to Direct. *)
        let parse_port text =
          if text = "" then Some None
          else if
            String.for_all (fun c -> c >= '0' && c <= '9') text
          then
            match int_of_string_opt text with
            | Some p when p <= 65535 -> Some (Some p)
            | _ -> None
          else None
        in
        let host_port =
          if starts_with hostport "[" then
            match String.index_opt hostport ']' with
            | Some close ->
                let host = String.sub hostport 1 (close - 1) in
                let rest =
                  String.sub hostport (close + 1)
                    (String.length hostport - close - 1)
                in
                if rest = "" then Some (host, None)
                else if starts_with rest ":" then
                  Option.map
                    (fun port -> (host, port))
                    (parse_port
                       (String.sub rest 1 (String.length rest - 1)))
                else None
            | None -> None
          else
            match String.rindex_opt hostport ':' with
            | Some i ->
                Option.map
                  (fun port -> (String.sub hostport 0 i, port))
                  (parse_port
                     (String.sub hostport (i + 1)
                        (String.length hostport - i - 1)))
            | None -> Some (hostport, None)
        in
        match host_port with
        | None -> None
        | Some (host, port) ->
        if
          host = ""
          || String.exists (fun c -> c <= ' ' || c = '\x7f') host
        then None
        else
          let port =
            match port with
            | Some p -> Some p
            | None -> (
                match scheme with
                | "http" | "ws" -> Some 80
                | "https" | "wss" -> Some 443
                | _ -> None)
          in
          Option.map
            (fun port ->
              { scheme; host = String.lowercase_ascii host; port })
            port)

(* resolve_env_proxy_route fallback chains, verbatim order:
   https: HTTPS_PROXY -> ALL_PROXY (never HTTP_PROXY);
   wss: HTTPS_PROXY -> HTTP_PROXY -> ALL_PROXY;
   http/ws: HTTP_PROXY -> ALL_PROXY; other: ALL_PROXY only.
   NO_PROXY rides along only on the env-proxy route. *)
let resolve_env_proxy_route ~env kind =
  let get name = proxy_env_value ~env name in
  let first_some options = List.find_map (fun f -> f ()) options in
  let proxy_url =
    match kind with
    | Env_https ->
        first_some [ (fun () -> get "HTTPS_PROXY");
                     (fun () -> get "ALL_PROXY") ]
    | Env_secure_websocket ->
        first_some [ (fun () -> get "HTTPS_PROXY");
                     (fun () -> get "HTTP_PROXY");
                     (fun () -> get "ALL_PROXY") ]
    | Env_http ->
        first_some [ (fun () -> get "HTTP_PROXY");
                     (fun () -> get "ALL_PROXY") ]
    | Env_other -> get "ALL_PROXY"
  in
  match proxy_url with
  | Some url -> Proxy { url; no_proxy = get "NO_PROXY" }
  | None -> Direct

type system_proxy_decision =
  | System_direct
  | System_proxy of string
  | System_unavailable of route_failure_class

let route_from_system_decision ~env kind = function
  | System_direct -> Direct
  | System_proxy url -> Proxy { url; no_proxy = None }
  | System_unavailable _ -> resolve_env_proxy_route ~env kind

(* resolve_proxy_route: ReqwestDefault short-circuits to
   TransportDefault WITHOUT touching env or system resolver;
   unparseable origin -> Direct (fail-closed to no proxy, not
   transport default). *)
let resolve_proxy_route ~env ~policy ~resolve_system url =
  if policy = Reqwest_default then Transport_default
  else
    let kind = env_proxy_kind_of_url url in
    let resolution_url = proxy_resolution_url url in
    match request_origin_parse resolution_url with
    | None -> Direct
    | Some origin ->
        route_from_system_decision ~env kind
          (resolve_system resolution_url origin)

(* Non-Windows/macOS platform resolver: always Unavailable with
   ProxyResolutionUnavailable, so Linux goes env -> direct. *)
let resolve_platform_system_proxy_linux _url _origin =
  System_unavailable Proxy_resolution_unavailable

(* BuildRouteAwareHttpClientError wording. *)
type build_route_aware_error =
  | Build_custom_ca of string
  | Build_explicit_tls of string
  | Build_invalid_proxy_config of client_route_class

let build_route_aware_error_to_string = function
  | Build_custom_ca message -> message
  | Build_explicit_tls message ->
      "Failed to build HTTP client with explicit TLS configuration: "
      ^ message
  | Build_invalid_proxy_config route_class ->
      "Failed to configure outbound proxy selected for "
      ^ client_route_class_to_string route_class

(* configure_builder_for_resolved_route decision:
   TransportDefault -> builder untouched; Direct -> no_proxy();
   Proxy -> reqwest::Proxy::all(url) (parse failure ->
   InvalidProxyConfig, source dropped) with NoProxy::from_string
   applied (unparseable no_proxy collapses to None). *)
type builder_proxy_action =
  | Builder_untouched
  | Builder_no_proxy
  | Builder_concrete_proxy of { url : string; no_proxy : string option }

(* reqwest::Proxy::all acceptance: an http/https URL with a
   non-empty host and a u16 port when present (no socks
   feature in this crate's reqwest build, so other schemes
   are rejected).  Anything else is InvalidProxyConfig
   before a socket is opened. *)
let proxy_url_valid url =
  if String.exists (fun c -> c <= ' ' || c = '\x7f') url then false
  else
    match url_scheme url with
    | Some ("http" | "https") -> (
        match request_origin_parse url with
        | Some origin -> origin.host <> ""
        | None -> false)
    | _ -> false

let configure_builder_decision ~route_class = function
  | Transport_default -> Ok Builder_untouched
  | Direct -> Ok Builder_no_proxy
  | Proxy { url; no_proxy } ->
      if not (proxy_url_valid url) then
        Error (Build_invalid_proxy_config route_class)
      else
        (* NoProxy::from_string collapses an empty list to
           None upstream. *)
        let no_proxy =
          match no_proxy with
          | Some entries when LT.trim_ascii_ws entries <> "" ->
              Some entries
          | _ -> None
        in
        Ok (Builder_concrete_proxy { url; no_proxy })

(* System-proxy cache: success TTL 60s, unavailable TTL 5s, max
   256 entries; insert first retains unexpired, then evicts the
   earliest-expiring entry only when full AND key is new.
   Cache key = hex sha256("system-proxy-cache-v1\0" ^ url) --
   the digest itself is injected (ococ Provider_bedrock
   sha256_hex is the reuse candidate at link time; this library
   links unix/str only). *)
let system_proxy_success_cache_ttl_secs = 60
let system_proxy_unavailable_cache_ttl_secs = 5
let system_proxy_cache_max_entries = 256
let system_proxy_cache_key_prefix = "system-proxy-cache-v1\x00"

let system_proxy_cache_key ~sha256_hex url =
  sha256_hex (system_proxy_cache_key_prefix ^ url)

type cached_system_proxy_decision = {
  decision : system_proxy_decision;
  expires_at : float;
}

let system_proxy_decision_ttl = function
  | System_direct | System_proxy _ -> system_proxy_success_cache_ttl_secs
  | System_unavailable _ -> system_proxy_unavailable_cache_ttl_secs

let cached_decision_lookup cache ~key ~now =
  match List.assoc_opt key cache with
  | Some entry when entry.expires_at > now -> (Some entry.decision, cache)
  | Some _ -> (None, List.remove_assoc key cache)
  | None -> (None, cache)

let cached_decision_insert cache ~key ~decision ~now =
  let cache =
    List.filter (fun (_, e) -> e.expires_at > now) cache
  in
  let cache =
    if List.length cache >= system_proxy_cache_max_entries
       && not (List.mem_assoc key cache)
    then
      match
        List.fold_left
          (fun acc (k, e) ->
            match acc with
            | None -> Some (k, e.expires_at)
            | Some (_, t) when e.expires_at < t -> Some (k, e.expires_at)
            | some -> some)
          None cache
      with
      | Some (evict, _) -> List.remove_assoc evict cache
      | None -> cache
    else cache
  in
  ( key,
    { decision;
      expires_at = now +. float_of_int (system_proxy_decision_ttl decision) } )
  :: List.remove_assoc key cache

(* cache_system_proxy_route_for_test priming shape. *)
let prime_system_proxy_decision proxy_url =
  match proxy_url with
  | None -> System_direct
  | Some url -> System_proxy url

(* The shared cache behind resolve_system_proxy: one mutex
   guards the entry list and is held across a platform
   resolution, so cache misses are single-flight -- a waiter
   re-checks the cache after acquiring the lock and never
   re-resolves.  The async fast path try-locks instead: a
   contended cache reads as a miss and the caller waits in
   the resolver lane rather than blocking its executor. *)
type system_proxy_cache = {
  spc_mutex : Mutex.t;
  mutable spc_entries :
    (string * cached_system_proxy_decision) list;
}

let system_proxy_cache_new () =
  { spc_mutex = Mutex.create (); spc_entries = [] }

let system_proxy_cache_try_lock_probe cache =
  if Mutex.try_lock cache.spc_mutex then begin
    Mutex.unlock cache.spc_mutex;
    true
  end
  else false

let resolve_system_proxy_with_cache ~sha256_hex cache request_url
    origin resolve_platform =
  Mutex.lock cache.spc_mutex;
  let key = system_proxy_cache_key ~sha256_hex request_url in
  let now = Unix.gettimeofday () in
  let decision =
    match cached_decision_lookup cache.spc_entries ~key ~now with
    | Some decision, entries ->
        cache.spc_entries <- entries;
        decision
    | None, entries ->
        cache.spc_entries <- entries;
        let decision = resolve_platform request_url origin in
        cache.spc_entries <-
          cached_decision_insert cache.spc_entries ~key ~decision
            ~now:(Unix.gettimeofday ());
        decision
  in
  Mutex.unlock cache.spc_mutex;
  decision

let global_system_proxy_cache = system_proxy_cache_new ()

let system_proxy_cache_global_lock () =
  Mutex.lock global_system_proxy_cache.spc_mutex

let system_proxy_cache_global_unlock () =
  Mutex.unlock global_system_proxy_cache.spc_mutex

(* cache_system_proxy_decision: priming silently does nothing
   if the lock is poisoned upstream; here it simply waits. *)
let cache_system_proxy_decision_global ~sha256_hex request_url decision =
  Mutex.lock global_system_proxy_cache.spc_mutex;
  let key = system_proxy_cache_key ~sha256_hex request_url in
  global_system_proxy_cache.spc_entries <-
    cached_decision_insert global_system_proxy_cache.spc_entries ~key
      ~decision ~now:(Unix.gettimeofday ());
  Mutex.unlock global_system_proxy_cache.spc_mutex

(* cached_system_proxy_decision: try-lock; a contended cache
   is a miss, never a block. *)
let cached_system_proxy_decision_global ~sha256_hex request_url =
  if Mutex.try_lock global_system_proxy_cache.spc_mutex then begin
    let key = system_proxy_cache_key ~sha256_hex request_url in
    let decision, entries =
      cached_decision_lookup global_system_proxy_cache.spc_entries ~key
        ~now:(Unix.gettimeofday ())
    in
    global_system_proxy_cache.spc_entries <- entries;
    Mutex.unlock global_system_proxy_cache.spc_mutex;
    decision
  end
  else None

let resolve_system_proxy_global ~sha256_hex ~resolve_platform
    request_url origin =
  resolve_system_proxy_with_cache ~sha256_hex
    global_system_proxy_cache request_url origin resolve_platform

(* resolve_proxy_route_async decision order: ReqwestDefault
   and a cached route resolve before the global permit is
   touched; on Windows/macOS an uncached route waits for the
   single permit and resolves on the blocking lane; elsewhere
   resolution is synchronous. *)
type async_route_resolution =
  | Async_route_ready of outbound_proxy_route
  | Async_route_pending_permit
  | Async_route_sync_resolve

let async_route_resolution ~policy ~platform_windows_or_macos
    ~cached_route ~permit_available =
  if policy = Reqwest_default then Async_route_ready Transport_default
  else
    match cached_route with
    | Some route -> Async_route_ready route
    | None ->
        if platform_windows_or_macos then
          if permit_available then Async_route_sync_resolve
          else Async_route_pending_permit
        else Async_route_sync_resolve

(* NO_PROXY matching (windows/test cfg upstream; transcribed as
   the matching semantics reqwest NoProxy approximates):
   comma split, trim, drop empties; "*" matches all; scheme
   prefix stripped (http:// or https:// only); brackets trimmed;
   host:port split only when host has no ':' (IPv6 entries keep
   their colons and never port-match); port mismatch rejects;
   leading '.' = suffix match incl. bare suffix; '*' anywhere =
   wildcard_host_match; else exact host equality.  All
   case-folded ASCII. *)
let wildcard_host_match pattern host =
  let parts = String.split_on_char '*' pattern in
  let rec go remaining first = function
    | [] -> ends_with pattern "*" || remaining = ""
    | part :: rest ->
        if part = "" then go remaining first rest
        else if first && not (starts_with pattern "*") then
          if starts_with remaining part then
            go
              (String.sub remaining (String.length part)
                 (String.length remaining - String.length part))
              false rest
          else false
        else
          let rec find i =
            if i + String.length part > String.length remaining then None
            else if String.sub remaining i (String.length part) = part
            then Some i
            else find (i + 1)
          in
          (match find 0 with
           | None -> false
           | Some i ->
               go
                 (String.sub remaining (i + String.length part)
                    (String.length remaining - i - String.length part))
                 false rest)
  in
  go host true parts

let no_proxy_entry_matches_origin entry origin =
  if entry = "*" then true
  else
    let entry =
      let stripped =
        if starts_with entry "http://" then
          String.sub entry 7 (String.length entry - 7)
        else if starts_with entry "https://" then
          String.sub entry 8 (String.length entry - 8)
        else entry
      in
      (* trim_matches(['[', ']']): every leading/trailing
         bracket goes, no whitespace trim after the scheme
         strip. *)
      let trimmed =
        let n = String.length stripped in
        let i = ref 0 in
        while !i < n && (stripped.[!i] = '[' || stripped.[!i] = ']') do
          incr i
        done;
        let j = ref (n - 1) in
        while !j >= !i && (stripped.[!j] = '[' || stripped.[!j] = ']')
        do
          decr j
        done;
        if !j < !i then "" else String.sub stripped !i (!j - !i + 1)
      in
      String.lowercase_ascii trimmed
    in
    (* The port candidate parses as a Rust u16: optional
       leading '+', digits only, at most 65535 -- "0x1bb" and
       "4_43" are not ports, so the entry keeps its colon and
       never host-matches. *)
    let parse_u16 text =
      let digits =
        if starts_with text "+" then
          String.sub text 1 (String.length text - 1)
        else text
      in
      if
        digits <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      then
        match int_of_string_opt digits with
        | Some p when p <= 65535 -> Some p
        | _ -> None
      else None
    in
    let entry, port =
      match String.rindex_opt entry ':' with
      | Some i ->
          let host = String.sub entry 0 i in
          if contains_sub host ":" then (entry, None)
          else
            (match
               parse_u16
                 (String.sub entry (i + 1)
                    (String.length entry - i - 1))
             with
             | Some p -> (host, Some p)
             | None -> (entry, None))
      | None -> (entry, None)
    in
    if (match port with Some p -> p <> origin.port | None -> false) then
      false
    else if starts_with entry "." then
      let suffix = String.sub entry 1 (String.length entry - 1) in
      origin.host = suffix || ends_with origin.host ("." ^ suffix)
    else if contains_sub entry "*" then
      wildcard_host_match entry origin.host
    else origin.host = entry

let no_proxy_matches_origin no_proxy origin =
  String.split_on_char ',' no_proxy
  |> List.map LT.trim_ascii_ws
  |> List.filter (fun e -> e <> "")
  |> List.exists (fun e -> no_proxy_entry_matches_origin e origin)

(* PAC proxy-list parsing (windows/test cfg): ';' segments;
   a segment shaped "DIRECTIVE hostport" with directive in
   proxy/http/https/socks/socks4/socks5 is processed as one
   token, otherwise each whitespace token is processed in order;
   first Direct/Proxy decision wins; unsupported schemes are
   remembered but do not stop the scan; final fallback is
   UnsupportedScheme if any was seen, else Unavailable. *)
type parsed_proxy_list_decision =
  | Parsed_direct
  | Parsed_proxy of string
  | Parsed_unsupported_scheme
  | Parsed_unavailable

let proxy_url_from_hostport scheme hostport =
  if hostport = "" then Parsed_unavailable
  else if contains_sub hostport "://" then Parsed_proxy hostport
  else Parsed_proxy (scheme ^ "://" ^ hostport)

let parse_proxy_key_token token ~target_scheme =
  match String.index_opt token '=' with
  | None -> None
  | Some i ->
      let key = String.sub token 0 i in
      let value =
        String.sub token (i + 1) (String.length token - i - 1)
      in
      if String.lowercase_ascii (LT.trim_ascii_ws key)
         = String.lowercase_ascii target_scheme
      then Some (proxy_url_from_hostport "http" (LT.trim_ascii_ws value))
      else Some Parsed_unavailable

let split_whitespace s =
  String.split_on_char ' ' s
  |> List.concat_map (String.split_on_char '\t')
  |> List.concat_map (String.split_on_char '\n')
  |> List.concat_map (String.split_on_char '\r')
  |> List.concat_map (String.split_on_char '\x0b')
  |> List.concat_map (String.split_on_char '\x0c')
  |> List.filter (fun t -> t <> "")

let parse_proxy_token token ~target_scheme =
  if String.lowercase_ascii token = "direct" then Parsed_direct
  else
    match parse_proxy_key_token token ~target_scheme with
    | Some decision -> decision
    | None ->
        if contains_sub token "=" then Parsed_unavailable
        else
          (match split_whitespace token with
           | [ directive; hostport ] -> (
               match String.lowercase_ascii directive with
               | "proxy" | "http" -> proxy_url_from_hostport "http" hostport
               | "https" -> proxy_url_from_hostport "https" hostport
               | "socks" | "socks4" | "socks5" ->
                   Parsed_unsupported_scheme
               | _ -> Parsed_unavailable)
           | _ -> proxy_url_from_hostport "http" token)

let parse_proxy_list input ~target_scheme =
  let saw_unsupported = ref false in
  let process token =
    match parse_proxy_token token ~target_scheme with
    | (Parsed_direct | Parsed_proxy _) as decision -> Some decision
    | Parsed_unsupported_scheme ->
        saw_unsupported := true;
        None
    | Parsed_unavailable -> None
  in
  let segments =
    String.split_on_char ';' input
    |> List.map LT.trim_ascii_ws
    |> List.filter (fun s -> s <> "")
  in
  let rec scan_segments = function
    | [] ->
        if !saw_unsupported then Parsed_unsupported_scheme
        else Parsed_unavailable
    | segment :: rest ->
        let is_proxy_directive =
          match split_whitespace segment with
          | [ directive; _hostport ] ->
              List.mem (String.lowercase_ascii directive)
                [ "proxy"; "http"; "https"; "socks"; "socks4"; "socks5" ]
          | _ -> false
        in
        let tokens =
          if is_proxy_directive then [ segment ]
          else split_whitespace segment
        in
        let rec scan_tokens = function
          | [] -> scan_segments rest
          | token :: more -> (
              match process token with
              | Some decision -> decision
              | None -> scan_tokens more)
        in
        scan_tokens tokens
  in
  scan_segments segments

(* ---------- auth header application + request order ----------
   backend-client/src/client.rs headers_with / exec_request /
   exec_request_detailed / exec_bootstrap_get, over injected
   auth + transport.  HeaderMap insert semantics: inserting an
   existing name REPLACES its value (single-valued here). *)

type header_map = (string * string) list

let header_insert headers name value =
  let lower = String.lowercase_ascii name in
  (lower, value)
  :: List.filter (fun (n, _) -> String.lowercase_ascii n <> lower) headers

let header_get headers name =
  List.assoc_opt (String.lowercase_ascii name) headers

(* Auth application error classification: AuthError::Policy
   stays Policy, everything else collapses to Other
   (From<AuthError> for RequestError, round 8); validate_headers
   failure is always Other regardless of kind. *)
type auth_apply_error =
  | Auth_apply_policy of string
  | Auth_apply_other of string

let request_error_of_auth_apply = function
  | Auth_apply_policy denied -> CB.Request_policy_denied denied
  | Auth_apply_other message -> CB.Request_other message

(* headers_with step order, verbatim:
   1. user-agent insert (configured UA, else static "codex-cli")
      -- overwrites any caller-supplied user-agent;
   2. auth.resolve(&h) -- selection sees the UA header;
   3. selected.auth.apply_auth_headers(h) -- may add/replace
      authorization etc.; error -> RequestError via From;
   4. chatgpt-account-id insert if configured AND valid header
      value (invalid silently skipped, no error);
   5. X-OpenAI-Fedramp: true if fedramp flag (name parse cannot
      fail for the static spelling);
   6. selected.validate_headers(&h) -- error always Other.
   Steps 4-5 run AFTER auth application, so account/fedramp
   headers win over anything the auth provider set. *)
type headers_with_steps =
  | Step_user_agent
  | Step_auth_resolve
  | Step_auth_apply
  | Step_account_id
  | Step_fedramp
  | Step_validate_headers

let headers_with_step_order =
  [ Step_user_agent; Step_auth_resolve; Step_auth_apply; Step_account_id;
    Step_fedramp; Step_validate_headers ]

let headers_with client ~initial ~resolve_auth ~apply_auth
    ~validate_headers =
  let headers =
    header_insert initial "user-agent"
      (match client.CB.client_user_agent with
       | Some ua -> ua
       | None -> CB.default_user_agent)
  in
  match resolve_auth headers with
  | Error e -> Error (request_error_of_auth_apply e)
  | Ok selected -> (
      match apply_auth selected headers with
      | Error e -> Error (request_error_of_auth_apply e)
      | Ok headers ->
          let headers =
            match client.CB.client_chatgpt_account_id with
            | Some account_id when CB.header_value_valid account_id ->
                header_insert headers CB.chatgpt_account_id_header
                  account_id
            | _ -> headers
          in
          let headers =
            if client.CB.client_chatgpt_account_is_fedramp then
              header_insert headers CB.fedramp_header_name "true"
            else headers
          in
          match validate_headers selected headers with
          | Ok () -> Ok headers
          | Error message -> Error (CB.Request_other message))

let headers client ~resolve_auth ~apply_auth ~validate_headers =
  headers_with client ~initial:[] ~resolve_auth ~apply_auth
    ~validate_headers

(* exec_request vs exec_request_detailed classification.
   Both: validate_destination(base_url, url) FIRST (before send;
   error -> Other in detailed, anyhow in plain), then send
   (HttpError -> From mapping), then read content-type
   (missing/invalid -> ""), then body text.
   Difference: plain bails with the formatted string
   "{method} {url} failed: {status}; content-type={ct}; body={body}"
   as anyhow; detailed returns RequestError::UnexpectedStatus
   carrying identity_error_code extracted from response debug
   headers BEFORE the body is read.  Success = status.is_success
   (200-299). *)
type transport_response = {
  status : int;
  content_type : string option;
  identity_error_code : string option;
  body : string;
}

type transport_outcome =
  | Transport_response of transport_response
  | Transport_http_error of CB.http_error_kind
  | Transport_body_error of string

let status_is_success status = status >= 200 && status <= 299

let exec_request_detailed ~method_ ~url ~validate_destination ~send =
  match validate_destination () with
  | Error message -> Error (CB.Request_other message)
  | Ok () -> (
      match send () with
      | Transport_http_error kind ->
          Error (CB.request_error_of_http_error kind)
      | Transport_body_error message -> Error (CB.Request_other message)
      | Transport_response response ->
          let content_type =
            Option.value response.content_type ~default:""
          in
          if status_is_success response.status then
            Ok (response.body, content_type)
          else
            Error
              (CB.Request_unexpected_status
                 { method_; url; status = response.status;
                   content_type; body = response.body;
                   identity_error_code = response.identity_error_code }))

let exec_request_plain ~method_ ~url ~validate_destination ~send =
  match validate_destination () with
  | Error message -> Error message
  | Ok () -> (
      match send () with
      | Transport_http_error kind ->
          Error
            (CB.request_error_to_string
               (CB.request_error_of_http_error kind))
      | Transport_body_error message -> Error message
      | Transport_response response ->
          let content_type =
            Option.value response.content_type ~default:""
          in
          if status_is_success response.status then
            Ok (response.body, content_type)
          else
            Error
              (Printf.sprintf
                 "%s %s failed: %s; content-type=%s; body=%s" method_
                 url (CB.status_display response.status) content_type
                 response.body))

(* exec_bootstrap_get full sequence: headers are built ONCE for
   the first attempt; without fallback the detailed result is
   returned as-is (no timeout wrapper).  With fallback the whole
   GET (send + body) is bounded to 5s; retry happens ONLY on
   timeout expiry or Other(RouteAwareRequestError connect /
   timeout / request) -- Policy and UnexpectedStatus return
   immediately.  The retry clones the pool with
   RespectSystemProxy and REBUILDS headers (auth re-resolved),
   then returns the second result whatever it is (no second
   fallback). *)
type bootstrap_attempt =
  | Bootstrap_ok of (string * string)
  | Bootstrap_error of CB.request_error
  | Bootstrap_route_error of [ `Connect | `Timeout | `Request | `Other ]
  | Bootstrap_elapsed_timeout

let bootstrap_retryable = function
  | Bootstrap_elapsed_timeout -> true
  | Bootstrap_route_error (`Connect | `Timeout | `Request) -> true
  | Bootstrap_ok _ | Bootstrap_error _ | Bootstrap_route_error `Other ->
      false

let exec_bootstrap_get_sequence ~allows_fallback ~first ~retry =
  if not allows_fallback then first ()
  else
    match first () with
    | attempt when bootstrap_retryable attempt -> retry ()
    | attempt -> attempt

(* Config GET construction order (client.rs):
   - get_config_bundle / get_accounts_check: URL from path style,
     then exec_bootstrap_get (headers inside), then decode_json;
     decode failure maps anyhow -> RequestError::Other.
   - get_user_settings / list_workspace_messages: URL, request
     builder, headers().await, THEN cache-control header appended
     ("no-cache, no-store" / "no-store"), exec_request_detailed
     (validate_destination inside, after headers), decode_json.
     Note the asymmetry: headers (auth) are resolved BEFORE
     validate_destination runs in the detailed path. *)
type config_get_kind =
  | Get_config_bundle
  | Get_accounts_check
  | Get_user_settings
  | List_workspace_messages

let config_get_uses_bootstrap = function
  | Get_config_bundle | Get_accounts_check -> true
  | Get_user_settings | List_workspace_messages -> false

let config_get_cache_control = function
  | Get_user_settings -> Some "no-cache, no-store"
  | List_workspace_messages -> Some "no-store"
  | Get_config_bundle | Get_accounts_check -> None

let config_get_url client = function
  | Get_config_bundle -> CB.config_bundle_url client
  | Get_accounts_check -> CB.accounts_check_url client
  | Get_user_settings -> CB.user_settings_url client
  | List_workspace_messages -> CB.workspace_messages_url client

(* decode_json: serde_json::from_str error bails
   "Decode error for {url}: {e}; content-type={ct}; body={body}"
   -- the body is embedded verbatim (no truncation). *)
let decode_json_bail ~url ~content_type ~body ~serde_error =
  CB.decode_json_error ~url ~content_type ~body ~serde_error

(* ---------- serde_json malformed-payload error wording ----------
   serde_json 1.0.157 (Cargo.lock).  Display shape:
   "{message} at line {line} column {column}" when a position is
   known; data errors raised by serde derive during from_str
   also carry the position where the value ended.  Categories:
   Io / Syntax / Data / Eof; is_data() is what with_bearer_token
   branches on.  ococ note: ococ lib/json.ml errors are its own
   wording; no serde taxonomy exists there. *)

type serde_json_error_code =
  | Sj_eof_while_parsing_list
  | Sj_eof_while_parsing_object
  | Sj_eof_while_parsing_string
  | Sj_eof_while_parsing_value
  | Sj_expected_colon
  | Sj_expected_list_comma_or_end
  | Sj_expected_object_comma_or_end
  | Sj_expected_some_ident
  | Sj_expected_some_value
  | Sj_invalid_escape
  | Sj_invalid_number
  | Sj_number_out_of_range
  | Sj_invalid_unicode_code_point
  | Sj_control_character_while_parsing_string
  | Sj_key_must_be_a_string
  | Sj_lone_leading_surrogate_in_hex_escape
  | Sj_unexpected_end_of_hex_escape
  | Sj_recursion_limit_exceeded
  | Sj_trailing_characters
  | Sj_trailing_comma
  | Sj_missing_field of string
  | Sj_unknown_field of string * string list
  | Sj_duplicate_field of string
  | Sj_unknown_variant of string * string list
  | Sj_invalid_type of string * string (* unexpected, expected *)
  | Sj_invalid_value of string * string
  | Sj_custom of string

let serde_json_error_message = function
  | Sj_eof_while_parsing_list -> "EOF while parsing a list"
  | Sj_eof_while_parsing_object -> "EOF while parsing an object"
  | Sj_eof_while_parsing_string -> "EOF while parsing a string"
  | Sj_eof_while_parsing_value -> "EOF while parsing a value"
  | Sj_expected_colon -> "expected `:`"
  | Sj_expected_list_comma_or_end -> "expected `,` or `]`"
  | Sj_expected_object_comma_or_end -> "expected `,` or `}`"
  | Sj_expected_some_ident -> "expected ident"
  | Sj_expected_some_value -> "expected value"
  | Sj_invalid_escape -> "invalid escape"
  | Sj_invalid_number -> "invalid number"
  | Sj_number_out_of_range -> "number out of range"
  | Sj_invalid_unicode_code_point -> "invalid unicode code point"
  | Sj_control_character_while_parsing_string ->
      "control character (\\u0000-\\u001F) found while parsing a string"
  | Sj_key_must_be_a_string -> "key must be a string"
  | Sj_lone_leading_surrogate_in_hex_escape ->
      "lone leading surrogate in hex escape"
  | Sj_unexpected_end_of_hex_escape -> "unexpected end of hex escape"
  | Sj_recursion_limit_exceeded -> "recursion limit exceeded"
  | Sj_trailing_characters -> "trailing characters"
  | Sj_trailing_comma -> "trailing comma"
  | Sj_missing_field field -> Printf.sprintf "missing field `%s`" field
  | Sj_unknown_field (field, expected) ->
      Printf.sprintf "unknown field `%s`, expected %s" field
        (String.concat " or "
           (List.map (fun f -> "`" ^ f ^ "`") expected))
  | Sj_duplicate_field field ->
      Printf.sprintf "duplicate field `%s`" field
  | Sj_unknown_variant (variant, expected) ->
      Printf.sprintf "unknown variant `%s`, expected %s" variant
        (String.concat " or "
           (List.map (fun v -> "`" ^ v ^ "`") expected))
  | Sj_invalid_type (unexpected, expected) ->
      Printf.sprintf "invalid type: %s, expected %s" unexpected expected
  | Sj_invalid_value (unexpected, expected) ->
      Printf.sprintf "invalid value: %s, expected %s" unexpected expected
  | Sj_custom message -> message

let serde_json_error_category = function
  | Sj_eof_while_parsing_list | Sj_eof_while_parsing_object
  | Sj_eof_while_parsing_string | Sj_eof_while_parsing_value ->
      Sj_eof
  | Sj_missing_field _ | Sj_unknown_field _ | Sj_duplicate_field _
  | Sj_unknown_variant _ | Sj_invalid_type _ | Sj_invalid_value _
  | Sj_custom _ ->
      Sj_data
  | _ -> Sj_syntax

(* Position: line/column are 1-based; column counts bytes since
   the last newline (serde_json tracks byte position, so a
   multi-byte UTF-8 char advances the column by its byte length
   for from_slice/from_str errors). *)
let serde_json_position input byte_offset =
  let line = ref 1 and line_start = ref 0 in
  let limit = min byte_offset (String.length input) in
  for i = 0 to limit - 1 do
    if input.[i] = '\n' then begin
      incr line;
      line_start := i + 1
    end
  done;
  (!line, limit - !line_start + 1)

let serde_json_error_display code input byte_offset =
  let line, column = serde_json_position input byte_offset in
  Printf.sprintf "%s at line %d column %d"
    (serde_json_error_message code) line column

(* Unexpected-value spellings serde uses inside invalid type /
   invalid value: unit, boolean `true`, integer `1`,
   floating point `1.5`, string "x", map, sequence, ... *)
let serde_unexpected_of_json = C.json_unexpected

(* Malformed-input scanner mirroring serde_json read.rs decisions
   for the structural errors config payloads can hit.  Returns
   the first error code + byte offset, or None if the input is
   structurally valid JSON (data-shape checks happen later).
   Recursion limit: serde_json default 128 nesting levels. *)
let serde_json_recursion_limit = 128

let serde_json_scan_error input : (serde_json_error_code * int) option =
  let n = String.length input in
  let pos = ref 0 in
  let exception Scan_error of serde_json_error_code * int in
  let fail code offset = raise (Scan_error (code, offset)) in
  let peek () = if !pos < n then Some input.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (input.[!pos] = ' ' || input.[!pos] = '\t'
          || input.[!pos] = '\n' || input.[!pos] = '\r')
    do
      incr pos
    done
  in
  let rec value depth =
    if depth > serde_json_recursion_limit then
      fail Sj_recursion_limit_exceeded !pos;
    skip_ws ();
    match peek () with
    | None -> fail Sj_eof_while_parsing_value !pos
    | Some '{' ->
        incr pos;
        object_body depth
    | Some '[' ->
        incr pos;
        list_body depth
    | Some '"' -> string_body ()
    | Some ('t' | 'f' | 'n') -> ident ()
    | Some ('-' | '0' .. '9') -> number ()
    | Some _ -> fail Sj_expected_some_value !pos
  and ident () =
    let expected =
      match input.[!pos] with
      | 't' -> "true"
      | 'f' -> "false"
      | _ -> "null"
    in
    let len = String.length expected in
    if !pos + len > n
       || String.sub input !pos len <> expected
    then fail Sj_expected_some_ident !pos
    else pos := !pos + len
  and number () =
    if peek () = Some '-' then incr pos;
    (match peek () with
     | Some '0' -> incr pos
     | Some ('1' .. '9') ->
         while
           match peek () with Some ('0' .. '9') -> true | _ -> false
         do
           incr pos
         done
     | _ -> fail Sj_invalid_number !pos);
    if peek () = Some '.' then begin
      incr pos;
      match peek () with
      | Some ('0' .. '9') ->
          while
            match peek () with Some ('0' .. '9') -> true | _ -> false
          do
            incr pos
          done
      | _ -> fail Sj_invalid_number !pos
    end;
    if peek () = Some 'e' || peek () = Some 'E' then begin
      incr pos;
      if peek () = Some '+' || peek () = Some '-' then incr pos;
      match peek () with
      | Some ('0' .. '9') ->
          while
            match peek () with Some ('0' .. '9') -> true | _ -> false
          do
            incr pos
          done
      | _ -> fail Sj_invalid_number !pos
    end
  and string_body () =
    incr pos;
    (* opening quote *)
    let rec go () =
      match peek () with
      | None -> fail Sj_eof_while_parsing_string !pos
      | Some '"' -> incr pos
      | Some '\\' -> (
          incr pos;
          match peek () with
          | None -> fail Sj_eof_while_parsing_string !pos
          | Some ('"' | '\\' | '/' | 'b' | 'f' | 'n' | 'r' | 't') ->
              incr pos;
              go ()
          | Some 'u' ->
              incr pos;
              hex_escape ();
              go ()
          | Some _ -> fail Sj_invalid_escape !pos)
      | Some c when c < '\x20' ->
          fail Sj_control_character_while_parsing_string !pos
      | Some _ ->
          incr pos;
          go ()
    in
    go ()
  and hex_escape () =
    let read4 () =
      let v = ref 0 in
      for _ = 1 to 4 do
        match peek () with
        | None -> fail Sj_unexpected_end_of_hex_escape !pos
        | Some c ->
            let digit =
              match c with
              | '0' .. '9' -> Char.code c - Char.code '0'
              | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
              | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
              | _ -> fail Sj_invalid_escape !pos
            in
            v := (!v lsl 4) lor digit;
            incr pos
      done;
      !v
    in
    let first = read4 () in
    if first >= 0xd800 && first <= 0xdbff then
      (* leading surrogate must be followed by \uDC00-\uDFFF *)
      if !pos + 1 < n && input.[!pos] = '\\' && input.[!pos + 1] = 'u'
      then begin
        pos := !pos + 2;
        let second = read4 () in
        if second < 0xdc00 || second > 0xdfff then
          fail Sj_lone_leading_surrogate_in_hex_escape !pos
      end
      else fail Sj_lone_leading_surrogate_in_hex_escape !pos
    else if first >= 0xdc00 && first <= 0xdfff then
      fail Sj_lone_leading_surrogate_in_hex_escape !pos
  and list_body depth =
    skip_ws ();
    match peek () with
    | None -> fail Sj_eof_while_parsing_list !pos
    | Some ']' -> incr pos
    | Some _ ->
        let rec elements () =
          value (depth + 1);
          skip_ws ();
          match peek () with
          | None -> fail Sj_eof_while_parsing_list !pos
          | Some ',' ->
              incr pos;
              skip_ws ();
              if peek () = Some ']' then
                fail Sj_trailing_comma !pos;
              elements ()
          | Some ']' -> incr pos
          | Some _ -> fail Sj_expected_list_comma_or_end !pos
        in
        elements ()
  and object_body depth =
    skip_ws ();
    match peek () with
    | None -> fail Sj_eof_while_parsing_object !pos
    | Some '}' -> incr pos
    | Some _ ->
        let rec members () =
          skip_ws ();
          (match peek () with
           | None -> fail Sj_eof_while_parsing_object !pos
           | Some '"' -> string_body ()
           | Some _ -> fail Sj_key_must_be_a_string !pos);
          skip_ws ();
          (match peek () with
           | Some ':' -> incr pos
           | _ -> fail Sj_expected_colon !pos);
          value (depth + 1);
          skip_ws ();
          match peek () with
          | None -> fail Sj_eof_while_parsing_object !pos
          | Some ',' ->
              incr pos;
              skip_ws ();
              if peek () = Some '}' then fail Sj_trailing_comma !pos;
              members ()
          | Some '}' -> incr pos
          | Some _ -> fail Sj_expected_object_comma_or_end !pos
        in
        members ()
  in
  try
    value 0;
    skip_ws ();
    if !pos < n then Some (Sj_trailing_characters, !pos) else None
  with Scan_error (code, offset) -> Some (code, offset)

let serde_json_scan_error_display input =
  Option.map
    (fun (code, offset) -> serde_json_error_display code input offset)
    (serde_json_scan_error input)

(* ---------- UCD / IDNA version pins + differential registry ----------
   Pins read from upstream Cargo.lock at baseline 52baeae.
   This track's tables are transcribed Unicode 15.1.0
   (Codex_config_unicode.unicode_version /
   Codex_config_idna.unicode_version).  Upstream reaches IDNA
   through url -> idna -> idna_adapter (ICU4X data), whose
   bundled Unicode version is NOT stated in Cargo.lock; it is
   registered below as unverified rather than guessed, to be
   pinned by differential goldens after the no-network window.
   Code points assigned after 15.1 read as disallowed/unassigned
   in this track until a table refresh. *)

type crate_pin = { crate_name : string; crate_version : string }

let ucd_idna_pins =
  [ { crate_name = "url"; crate_version = "2.5.9" };
    { crate_name = "idna"; crate_version = "1.1.0" };
    { crate_name = "idna_adapter"; crate_version = "1.2.1" };
    { crate_name = "icu_normalizer"; crate_version = "2.2.0" };
    { crate_name = "icu_properties"; crate_version = "2.2.0" };
    { crate_name = "unicode-normalization"; crate_version = "0.1.25" };
    { crate_name = "serde_json"; crate_version = "1.0.157" };
    { crate_name = "base64"; crate_version = "0.22.1" };
    { crate_name = "schemars"; crate_version = "0.8.22" } ]

let occx_table_unicode_version = "15.1.0"

type upstream_unicode_status =
  | Unicode_pinned of string
  | Unicode_unverified of string (* why / how to verify *)

let upstream_idna_unicode_status =
  Unicode_unverified
    "idna_adapter 1.2.1 ICU4X data version not in Cargo.lock; \
     verify by differential goldens over post-15.1 code points"

(* WHATWG domainToASCII parameters the pins imply (already the
   Codex_config_idna constants; restated as the pin contract). *)
type uts46_parameters = {
  check_hyphens : bool;
  check_bidi : bool;
  check_joiners : bool;
  transitional_processing : bool;
  use_std3_ascii_rules : bool;
}

let whatwg_uts46_parameters =
  { check_hyphens = false; check_bidi = true; check_joiners = true;
    transitional_processing = false; use_std3_ascii_rules = false }

(* Differential registry shape (occx-side bookkeeping, NOT an
   upstream artifact): one entry per observed divergence between
   this track's 15.1 tables and upstream behavior, so a table
   refresh can be gated entry-by-entry instead of wholesale. *)
type ucd_diff_kind =
  | Diff_newly_assigned (* unassigned in 15.1, assigned upstream *)
  | Diff_mapping_changed (* IdnaMappingTable status/target delta *)
  | Diff_decomposition_changed
  | Diff_composition_changed
  | Diff_bidi_class_changed
  | Diff_joining_changed
  | Diff_script_changed
  | Diff_age_changed

let ucd_diff_kind_to_string = function
  | Diff_newly_assigned -> "newly_assigned"
  | Diff_mapping_changed -> "mapping_changed"
  | Diff_decomposition_changed -> "decomposition_changed"
  | Diff_composition_changed -> "composition_changed"
  | Diff_bidi_class_changed -> "bidi_class_changed"
  | Diff_joining_changed -> "joining_changed"
  | Diff_script_changed -> "script_changed"
  | Diff_age_changed -> "age_changed"

let ucd_diff_kind_of_string = function
  | "newly_assigned" -> Some Diff_newly_assigned
  | "mapping_changed" -> Some Diff_mapping_changed
  | "decomposition_changed" -> Some Diff_decomposition_changed
  | "composition_changed" -> Some Diff_composition_changed
  | "bidi_class_changed" -> Some Diff_bidi_class_changed
  | "joining_changed" -> Some Diff_joining_changed
  | "script_changed" -> Some Diff_script_changed
  | "age_changed" -> Some Diff_age_changed
  | _ -> None

type ucd_diff_entry = {
  code_point : int;
  kind : ucd_diff_kind;
  occx_value : string; (* 15.1 table reading *)
  upstream_value : string; (* observed upstream reading *)
  first_seen_unicode : string; (* upstream Unicode, once verified *)
  disposition : [ `Accept_delta | `Refresh_table | `Undecided ];
}

(* Golden line format: U+XXXXX kind occx upstream unicode disp.
   Round-trips through parse; unknown kinds/dispositions are
   rejected rather than silently dropped. *)
let ucd_diff_entry_to_line e =
  Printf.sprintf "U+%04X %s %s %s %s %s" e.code_point
    (ucd_diff_kind_to_string e.kind) e.occx_value e.upstream_value
    e.first_seen_unicode
    (match e.disposition with
     | `Accept_delta -> "accept_delta"
     | `Refresh_table -> "refresh_table"
     | `Undecided -> "undecided")

let ucd_diff_entry_of_line line =
  match split_whitespace line with
  | [ cp; kind; occx_value; upstream_value; unicode; disposition ] -> (
      let code_point =
        if starts_with cp "U+" then
          int_of_string_opt
            ("0x" ^ String.sub cp 2 (String.length cp - 2))
        else None
      in
      match (code_point, ucd_diff_kind_of_string kind) with
      | Some code_point, Some kind ->
          let disposition =
            match disposition with
            | "accept_delta" -> Some `Accept_delta
            | "refresh_table" -> Some `Refresh_table
            | "undecided" -> Some `Undecided
            | _ -> None
          in
          Option.map
            (fun disposition ->
              { code_point; kind; occx_value; upstream_value;
                first_seen_unicode = unicode; disposition })
            disposition
      | _ -> None)
  | _ -> None

(* Registry invariants: sorted by (code_point, kind), deduplicated
   on that key with the LATER entry winning (re-observation
   supersedes), gate = refresh required iff any entry is marked
   refresh_table; undecided entries block a silent pin bump. *)
let ucd_diff_registry_normalize entries =
  let key e = (e.code_point, ucd_diff_kind_to_string e.kind) in
  let deduped =
    List.fold_left
      (fun acc e -> e :: List.filter (fun x -> key x <> key e) acc)
      [] entries
  in
  List.sort
    (fun a b -> compare (key a) (key b))
    deduped

type ucd_pin_gate =
  | Gate_pin_unchanged
  | Gate_refresh_required of int (* refresh_table entry count *)
  | Gate_blocked_undecided of int

let ucd_pin_gate entries =
  let count disp =
    List.length (List.filter (fun e -> e.disposition = disp) entries)
  in
  let refresh = count `Refresh_table in
  let undecided = count `Undecided in
  if refresh > 0 then Gate_refresh_required refresh
  else if undecided > 0 then Gate_blocked_undecided undecided
  else Gate_pin_unchanged

(* ---------- config JSON Schema constraint keywords ----------
   Inventory counted from the checked-in upstream fixture
   core/config.schema.json at baseline (232 definitions; counts
   are keyword occurrences in schema position, property names
   excluded by construction of this table).  Generator:
   schemars 0.8.22, SchemaSettings::draft07 with
   option_add_null_type = false (config/src/schema.rs).
   Keywords NOT emitted anywhere in the fixture: const,
   exclusiveMaximum, minItems, maxItems, minProperties,
   uniqueItems, multipleOf, patternProperties, dependencies. *)

type schema_keyword = {
  keyword : string;
  fixture_count : int;
  draft07_semantics : string;
  schemars_source : string;
}

let schema_keyword_inventory =
  [ { keyword = "$schema"; fixture_count = 1;
      draft07_semantics =
        "dialect URI, http://json-schema.org/draft-07/schema#";
      schemars_source = "RootSchema draft07 settings" };
    { keyword = "title"; fixture_count = 3;
      draft07_semantics = "annotation only, no validation effect";
      schemars_source = "root/definition names" };
    { keyword = "description"; fixture_count = 804;
      draft07_semantics = "annotation only (doc comments)";
      schemars_source = "#[schemars(description)] / doc comments" };
    { keyword = "default"; fixture_count = 209;
      draft07_semantics = "annotation only; validators must not apply it";
      schemars_source = "#[schemars(default)] / serde default" };
    { keyword = "type"; fixture_count = 1422;
      draft07_semantics =
        "instance type: boolean 711, string 327, object 206, \
         integer 93, array 70, number 7; never \"null\" \
         (option_add_null_type=false)";
      schemars_source = "field types; Option<T> renders as T" };
    { keyword = "format"; fixture_count = 100;
      draft07_semantics =
        "annotation in draft-07 core; values uint 34, uint64 19, \
         int64 17, uint16 9, uint32 7, double 7, uint8 6, int32 1";
      schemars_source = "integer/float Rust types" };
    { keyword = "enum"; fixture_count = 117;
      draft07_semantics = "value must equal one listed value";
      schemars_source = "unit variants / renamed spellings" };
    { keyword = "properties"; fixture_count = 151;
      draft07_semantics = "per-property subschemas for objects";
      schemars_source = "struct fields" };
    { keyword = "required"; fixture_count = 43;
      draft07_semantics =
        "listed properties must be present; non-Option fields \
         without default";
      schemars_source = "struct fields" };
    { keyword = "additionalProperties"; fixture_count = 189;
      draft07_semantics =
        "false = closed object (deny_unknown_fields / features \
         map); schema value = map value type (mcp_servers)";
      schemars_source = "deny_unknown_fields, HashMap, features_schema" };
    { keyword = "items"; fixture_count = 70;
      draft07_semantics = "every array element matches the subschema";
      schemars_source = "Vec<T>" };
    { keyword = "$ref"; fixture_count = 512;
      draft07_semantics =
        "#/definitions/<Name> pointer; siblings ignored in draft-07, \
         so described refs wrap in allOf";
      schemars_source = "named struct/enum types" };
    { keyword = "definitions"; fixture_count = 1;
      draft07_semantics = "232 named subschemas, not self-validating";
      schemars_source = "RootSchema definitions" };
    { keyword = "allOf"; fixture_count = 337;
      draft07_semantics =
        "all subschemas must match; mainly single-$ref wrappers \
         carrying a description, plus shell-environment-policy \
         not-constraints";
      schemars_source = "described references, schema.rs constraints" };
    { keyword = "anyOf"; fixture_count = 25;
      draft07_semantics =
        "at least one subschema matches (untagged unions, \
         FeatureToml bool-or-table, removed apps override)";
      schemars_source = "untagged enums, FeatureToml<T>" };
    { keyword = "oneOf"; fixture_count = 37;
      draft07_semantics =
        "exactly one subschema matches (tagged/unit enums with \
         variant descriptions)";
      schemars_source = "enums with described variants" };
    { keyword = "not"; fixture_count = 2;
      draft07_semantics =
        "must NOT match: shell-environment-policy forbids \
         {exclude,filters} and {filters,include_only} together";
      schemars_source = "add_shell_environment_policy_constraints" };
    { keyword = "minimum"; fixture_count = 85;
      draft07_semantics = "numeric lower bound, inclusive";
      schemars_source = "unsigned types (0), #[schemars(range)]" };
    { keyword = "maximum"; fixture_count = 22;
      draft07_semantics = "numeric upper bound, inclusive";
      schemars_source = "bounded integer types, range" };
    { keyword = "exclusiveMinimum"; fixture_count = 2;
      draft07_semantics =
        "draft-07 numeric form: value must be strictly greater \
         (NonZero types)";
      schemars_source = "NonZero* fields" };
    { keyword = "minLength"; fixture_count = 3;
      draft07_semantics = "string length at least N code points";
      schemars_source = "#[schemars(length(min = ..))]" };
    { keyword = "maxLength"; fixture_count = 4;
      draft07_semantics = "string length at most N code points";
      schemars_source = "#[schemars(length(max = ..))]" };
    { keyword = "pattern"; fixture_count = 1;
      draft07_semantics = "unanchored ECMA-262 regex search";
      schemars_source = "#[schemars(regex)]" } ]

let schema_keywords_absent =
  [ "const"; "exclusiveMaximum"; "minItems"; "maxItems";
    "minProperties"; "maxProperties"; "uniqueItems"; "multipleOf";
    "patternProperties"; "dependencies"; "if"; "then"; "else" ]

(* Validator-lite over Codex_config_schema.json for the emitted
   keyword subset: type/enum/properties/required/
   additionalProperties/items/allOf/anyOf/oneOf/not/minimum/
   maximum/exclusiveMinimum/minLength/maxLength; annotations
   (title/description/default/format/$schema) never fail.
   $ref resolution is injected (definitions map).  This mirrors
   draft-07 semantics for the fixture's keyword set; it is not
   a general JSON Schema validator. *)
module S = Codex_config_schema

let schema_json_type_name = function
  | S.Null -> "null"
  | S.Bool _ -> "boolean"
  | S.Num raw ->
      if contains_sub raw "." || contains_sub raw "e"
         || contains_sub raw "E"
      then "number"
      else "integer"
  | S.Str _ -> "string"
  | S.Arr _ -> "array"
  | S.Obj _ -> "object"

let schema_obj_get schema key =
  match schema with S.Obj entries -> List.assoc_opt key entries | _ -> None

let rec schema_validate ~resolve_ref schema value =
  match schema with
  | S.Bool true -> true
  | S.Bool false -> false
  | S.Obj _ -> (
      let ref_ok =
        match schema_obj_get schema "$ref" with
        | Some (S.Str pointer) -> (
            match resolve_ref pointer with
            | Some target -> schema_validate ~resolve_ref target value
            | None -> false)
        | _ -> true
      in
      let type_ok =
        match schema_obj_get schema "type" with
        | Some (S.Str expected) ->
            let actual = schema_json_type_name value in
            actual = expected
            || (expected = "number" && actual = "integer")
        | _ -> true
      in
      let enum_ok =
        match schema_obj_get schema "enum" with
        | Some (S.Arr options) -> List.mem value options
        | _ -> true
      in
      let numeric_ok =
        match value with
        | S.Num raw -> (
            match float_of_string_opt raw with
            | None -> false
            | Some v ->
                let bound key cmp =
                  match schema_obj_get schema key with
                  | Some (S.Num b) -> (
                      match float_of_string_opt b with
                      | Some b -> cmp v b
                      | None -> true)
                  | _ -> true
                in
                bound "minimum" ( >= ) && bound "maximum" ( <= )
                && bound "exclusiveMinimum" ( > )
                && bound "exclusiveMaximum" ( < ))
        | _ -> true
      in
      let length_ok =
        match value with
        | S.Str s ->
            let len =
              (* code points, not bytes: count non-continuation *)
              let count = ref 0 in
              String.iter
                (fun c ->
                  if Char.code c land 0xc0 <> 0x80 then incr count)
                s;
              !count
            in
            let bound key cmp =
              match schema_obj_get schema key with
              | Some (S.Num b) -> (
                  match int_of_string_opt b with
                  | Some b -> cmp len b
                  | None -> true)
              | _ -> true
            in
            bound "minLength" ( >= ) && bound "maxLength" ( <= )
        | _ -> true
      in
      let object_ok =
        match value with
        | S.Obj entries ->
            let properties =
              match schema_obj_get schema "properties" with
              | Some (S.Obj props) -> props
              | _ -> []
            in
            let required_ok =
              match schema_obj_get schema "required" with
              | Some (S.Arr names) ->
                  List.for_all
                    (function
                      | S.Str name -> List.mem_assoc name entries
                      | _ -> true)
                    names
              | _ -> true
            in
            let props_ok =
              List.for_all
                (fun (name, v) ->
                  match List.assoc_opt name properties with
                  | Some sub -> schema_validate ~resolve_ref sub v
                  | None -> (
                      match schema_obj_get schema "additionalProperties" with
                      | Some (S.Bool false) -> false
                      | Some sub -> schema_validate ~resolve_ref sub v
                      | None -> true))
                entries
            in
            required_ok && props_ok
        | _ -> true
      in
      let items_ok =
        match (value, schema_obj_get schema "items") with
        | S.Arr items, Some sub ->
            List.for_all (schema_validate ~resolve_ref sub) items
        | _ -> true
      in
      let subschema_list key =
        match schema_obj_get schema key with
        | Some (S.Arr subs) -> subs
        | _ -> []
      in
      let all_of_ok =
        List.for_all
          (fun sub -> schema_validate ~resolve_ref sub value)
          (subschema_list "allOf")
      in
      let any_of_ok =
        match subschema_list "anyOf" with
        | [] -> true
        | subs ->
            List.exists
              (fun sub -> schema_validate ~resolve_ref sub value)
              subs
      in
      let one_of_ok =
        match subschema_list "oneOf" with
        | [] -> true
        | subs ->
            List.length
              (List.filter
                 (fun sub -> schema_validate ~resolve_ref sub value)
                 subs)
            = 1
      in
      let not_ok =
        match schema_obj_get schema "not" with
        | Some sub -> not (schema_validate ~resolve_ref sub value)
        | None -> true
      in
      ref_ok && type_ok && enum_ok && numeric_ok && length_ok
      && object_ok && items_ok && all_of_ok && any_of_ok && one_of_ok
      && not_ok)
  | _ -> true
