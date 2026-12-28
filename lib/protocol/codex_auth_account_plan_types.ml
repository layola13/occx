(* Protocol round 20, part 1: auth.rs + account.rs live
   bodies (T2 protocol, 2026-12-23; transcription only,
   hard rule until 2026-12-24 07:36 CST: no network /
   login / dialogue testing, no debugging, compile
   sanity only).

   Upstream: codex-rs/protocol/src/auth.rs (AuthMode,
   PlanType/KnownPlan, RefreshTokenFailedError) and
   codex-rs/protocol/src/account.rs (account PlanType,
   ProviderAccount, plan-family predicates, conversions).
   Earlier rounds registered only the generated-schema
   PlanType variant names; the predicate/conversion
   bodies were unnamed in this track (round-20 pub-fn
   census). Wire names, aliases, display names and
   predicate membership transcribed verbatim
   (copy-first, masking later; values in code only).

   Reuse (iron rule): ococ has no codex auth-plan /
   account-plan code with these semantics (its provider
   auth shapes differ); no dune dependency on the ococ
   library. JSON helpers from Codex_json (ococ
   lib/json.ml shape) for wire encode/decode. *)

module J = Codex_json

(* ---------- auth.rs: AuthMode ---------- *)

type auth_mode =
  | Auth_api_key
  | Auth_chatgpt
  | Auth_chatgpt_auth_tokens
  | Auth_headers
  | Auth_agent_identity
  | Auth_personal_access_token
  | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

(* serde rename_all = "lowercase" with explicit renames;
   strum Display uses the same strings. *)
let auth_mode_to_wire = function
  | Auth_api_key -> "apikey"
  | Auth_chatgpt -> "chatgpt"
  | Auth_chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Auth_headers -> "headers"
  | Auth_agent_identity -> "agentIdentity"
  | Auth_personal_access_token -> "personalAccessToken"
  | Auth_bedrock_api_key -> "bedrockApiKey"
  | Auth_bedrock_access_keys -> "bedrockAccessKeys"

let auth_mode_of_wire = function
  | "apikey" -> Some Auth_api_key
  | "chatgpt" -> Some Auth_chatgpt
  | "chatgptAuthTokens" -> Some Auth_chatgpt_auth_tokens
  | "headers" -> Some Auth_headers
  | "agentIdentity" -> Some Auth_agent_identity
  | "personalAccessToken" -> Some Auth_personal_access_token
  | "bedrockApiKey" -> Some Auth_bedrock_api_key
  | "bedrockAccessKeys" -> Some Auth_bedrock_access_keys
  | _ -> None

let auth_mode_all =
  [ Auth_api_key; Auth_chatgpt; Auth_chatgpt_auth_tokens;
    Auth_headers; Auth_agent_identity;
    Auth_personal_access_token; Auth_bedrock_api_key;
    Auth_bedrock_access_keys ]

(* has_chatgpt_account: authenticated human ChatGPT
   account modes only. *)
let auth_mode_has_chatgpt_account = function
  | Auth_chatgpt | Auth_chatgpt_auth_tokens
  | Auth_personal_access_token -> true
  | Auth_api_key | Auth_headers | Auth_agent_identity
  | Auth_bedrock_api_key | Auth_bedrock_access_keys -> false

(* uses_codex_backend: backed by Codex services rather
   than a direct model API. *)
let auth_mode_uses_codex_backend = function
  | Auth_chatgpt | Auth_chatgpt_auth_tokens | Auth_headers
  | Auth_agent_identity | Auth_personal_access_token -> true
  | Auth_api_key | Auth_bedrock_api_key
  | Auth_bedrock_access_keys -> false

(* ---------- auth.rs: KnownPlan / PlanType ---------- *)

type known_plan =
  | Known_free
  | Known_go
  | Known_plus
  | Known_pro
  | Known_pro_lite
  | Known_pro_max
  | Known_team
  | Known_self_serve_business_pro_lite
  | Known_self_serve_business_usage_based
  | Known_business
  | Known_ent26
  | Known_hc_consumption
  | Known_law
  | Known_fin_serv
  | Known_enterprise_cbp_automation
  | Known_enterprise_cbp_usage_based
  | Known_enterprise
  | Known_edu
  | Known_edu_plus
  | Known_edu_pro
  | Known_sci
  | Known_sci_plus

type auth_plan_type =
  | Auth_plan_known of known_plan
  | Auth_plan_unknown of string

let known_plan_all =
  [ Known_free; Known_go; Known_plus; Known_pro;
    Known_pro_lite; Known_pro_max; Known_team;
    Known_self_serve_business_pro_lite;
    Known_self_serve_business_usage_based; Known_business;
    Known_ent26; Known_hc_consumption; Known_law;
    Known_fin_serv; Known_enterprise_cbp_automation;
    Known_enterprise_cbp_usage_based; Known_enterprise;
    Known_edu; Known_edu_plus; Known_edu_pro; Known_sci;
    Known_sci_plus ]

(* raw_value: canonical wire string (serde lowercase +
   explicit renames). *)
let known_plan_raw_value = function
  | Known_free -> "free"
  | Known_go -> "go"
  | Known_plus -> "plus"
  | Known_pro -> "pro"
  | Known_pro_lite -> "prolite"
  | Known_pro_max -> "promax"
  | Known_team -> "team"
  | Known_self_serve_business_pro_lite ->
      "self_serve_business_prolite"
  | Known_self_serve_business_usage_based ->
      "self_serve_business_usage_based"
  | Known_business -> "business"
  | Known_ent26 -> "ent26"
  | Known_hc_consumption -> "hc_consumption"
  | Known_law -> "law"
  | Known_fin_serv -> "finserv"
  | Known_enterprise_cbp_automation ->
      "enterprise_cbp_automation"
  | Known_enterprise_cbp_usage_based ->
      "enterprise_cbp_usage_based"
  | Known_enterprise -> "enterprise"
  | Known_edu -> "edu"
  | Known_edu_plus -> "edu_plus"
  | Known_edu_pro -> "edu_pro"
  | Known_sci -> "sci"
  | Known_sci_plus -> "sci_plus"

(* display_name verbatim, incl. the Pro/ProLite/ProMax
   display skew and industry plans displaying as the
   enterprise name. *)
let known_plan_display_name = function
  | Known_free -> "Free"
  | Known_go -> "Go"
  | Known_plus -> "Plus"
  | Known_pro -> "Pro (More)"
  | Known_pro_lite -> "Pro"
  | Known_pro_max -> "Pro (Max)"
  | Known_team -> "Team"
  | Known_self_serve_business_pro_lite ->
      "Self Serve Business ProLite"
  | Known_self_serve_business_usage_based ->
      "Self Serve Business Usage Based"
  | Known_business -> "Business"
  | Known_ent26 -> "Enterprise"
  | Known_enterprise_cbp_automation ->
      "Enterprise (Automation)"
  | Known_enterprise_cbp_usage_based ->
      "Enterprise CBP Usage Based"
  | Known_enterprise | Known_hc_consumption | Known_law
  | Known_fin_serv -> "Enterprise"
  | Known_edu -> "Edu"
  | Known_edu_plus -> "Edu Plus"
  | Known_edu_pro -> "Edu Pro"
  | Known_sci -> "Academic Researchers"
  | Known_sci_plus -> "Academic Researchers Plus"

let known_plan_is_workspace_account = function
  | Known_team | Known_self_serve_business_pro_lite
  | Known_self_serve_business_usage_based | Known_business
  | Known_ent26 | Known_hc_consumption | Known_law
  | Known_fin_serv | Known_enterprise_cbp_automation
  | Known_enterprise_cbp_usage_based | Known_enterprise
  | Known_edu | Known_edu_plus | Known_edu_pro | Known_sci
  | Known_sci_plus -> true
  | Known_free | Known_go | Known_plus | Known_pro
  | Known_pro_lite | Known_pro_max -> false

(* PlanType::from_raw_value: ASCII-lowercase first, then
   exact match incl. the two alias arms; unknown keeps
   the ORIGINAL (non-lowercased) raw string. *)
let auth_plan_type_from_raw_value raw =
  match String.lowercase_ascii raw with
  | "free" -> Auth_plan_known Known_free
  | "go" -> Auth_plan_known Known_go
  | "plus" -> Auth_plan_known Known_plus
  | "pro" -> Auth_plan_known Known_pro
  | "prolite" -> Auth_plan_known Known_pro_lite
  | "promax" -> Auth_plan_known Known_pro_max
  | "team" -> Auth_plan_known Known_team
  | "self_serve_business_prolite" ->
      Auth_plan_known Known_self_serve_business_pro_lite
  | "self_serve_business_usage_based" ->
      Auth_plan_known Known_self_serve_business_usage_based
  | "business" -> Auth_plan_known Known_business
  | "ent26" -> Auth_plan_known Known_ent26
  | "hc_consumption" -> Auth_plan_known Known_hc_consumption
  | "law" -> Auth_plan_known Known_law
  | "finserv" -> Auth_plan_known Known_fin_serv
  | "enterprise_cbp_automation" ->
      Auth_plan_known Known_enterprise_cbp_automation
  | "enterprise_cbp_usage_based" ->
      Auth_plan_known Known_enterprise_cbp_usage_based
  | "enterprise" | "hc" -> Auth_plan_known Known_enterprise
  | "education" | "edu" -> Auth_plan_known Known_edu
  | "edu_plus" -> Auth_plan_known Known_edu_plus
  | "edu_pro" -> Auth_plan_known Known_edu_pro
  | "sci" -> Auth_plan_known Known_sci
  | "sci_plus" -> Auth_plan_known Known_sci_plus
  | _ -> Auth_plan_unknown raw

(* serde untagged PlanType: KnownPlan deserialize is
   case-SENSITIVE (lowercase renames + hc/education
   aliases only); anything else falls to Unknown(String)
   with the string unchanged. This differs from
   from_raw_value, which lowercases first. *)
let known_plan_of_wire = function
  | "hc" -> Some Known_enterprise
  | "education" -> Some Known_edu
  | s ->
      List.find_opt
        (fun p -> known_plan_raw_value p = s)
        known_plan_all

let auth_plan_type_of_wire s =
  match known_plan_of_wire s with
  | Some p -> Auth_plan_known p
  | None -> Auth_plan_unknown s

let auth_plan_type_to_wire = function
  | Auth_plan_known p -> known_plan_raw_value p
  | Auth_plan_unknown s -> s

let auth_plan_type_to_json p = J.String (auth_plan_type_to_wire p)

let auth_plan_type_of_json = function
  | J.String s -> Some (auth_plan_type_of_wire s)
  | _ -> None

(* ---------- auth.rs: RefreshTokenFailedError ---------- *)

type refresh_token_failed_reason =
  | Refresh_expired
  | Refresh_exhausted
  | Refresh_revoked
  | Refresh_other

type refresh_token_failed_error = {
  rtfe_reason : refresh_token_failed_reason;
  rtfe_message : string;
}

let refresh_token_failed_error_new reason message =
  { rtfe_reason = reason; rtfe_message = message }

(* thiserror #[error("{message}")]: Display is the
   message alone, reason not rendered. *)
let refresh_token_failed_error_display e = e.rtfe_message

(* ---------- account.rs: PlanType ---------- *)

type account_plan_type =
  | Account_free
  | Account_go
  | Account_plus
  | Account_pro
  | Account_pro_lite
  | Account_pro_max
  | Account_team
  | Account_self_serve_business_pro_lite
  | Account_self_serve_business_usage_based
  | Account_business
  | Account_ent26
  | Account_hc_consumption
  | Account_law
  | Account_fin_serv
  | Account_enterprise_cbp_automation
  | Account_enterprise_cbp_usage_based
  | Account_enterprise
  | Account_edu
  | Account_edu_plus
  | Account_edu_pro
  | Account_sci
  | Account_sci_plus
  | Account_unknown

let account_plan_type_default = Account_free

let account_plan_type_all =
  [ Account_free; Account_go; Account_plus; Account_pro;
    Account_pro_lite; Account_pro_max; Account_team;
    Account_self_serve_business_pro_lite;
    Account_self_serve_business_usage_based; Account_business;
    Account_ent26; Account_hc_consumption; Account_law;
    Account_fin_serv; Account_enterprise_cbp_automation;
    Account_enterprise_cbp_usage_based; Account_enterprise;
    Account_edu; Account_edu_plus; Account_edu_pro;
    Account_sci; Account_sci_plus; Account_unknown ]

(* serde rename_all = "lowercase" + explicit renames;
   Unknown is #[serde(other)] on decode. Its serialize
   form is the lowercase variant name. *)
let account_plan_type_to_wire = function
  | Account_free -> "free"
  | Account_go -> "go"
  | Account_plus -> "plus"
  | Account_pro -> "pro"
  | Account_pro_lite -> "prolite"
  | Account_pro_max -> "promax"
  | Account_team -> "team"
  | Account_self_serve_business_pro_lite ->
      "self_serve_business_prolite"
  | Account_self_serve_business_usage_based ->
      "self_serve_business_usage_based"
  | Account_business -> "business"
  | Account_ent26 -> "ent26"
  | Account_hc_consumption -> "hc_consumption"
  | Account_law -> "law"
  | Account_fin_serv -> "finserv"
  | Account_enterprise_cbp_automation ->
      "enterprise_cbp_automation"
  | Account_enterprise_cbp_usage_based ->
      "enterprise_cbp_usage_based"
  | Account_enterprise -> "enterprise"
  | Account_edu -> "edu"
  | Account_edu_plus -> "edu_plus"
  | Account_edu_pro -> "edu_pro"
  | Account_sci -> "sci"
  | Account_sci_plus -> "sci_plus"
  | Account_unknown -> "unknown"

(* Decode: NO aliases here (hc/education are auth-side
   only) and case-sensitive; unrecognized -> Unknown
   via #[serde(other)], never an error. *)
let account_plan_type_of_wire s =
  match
    List.find_opt
      (fun p ->
        p <> Account_unknown
        && account_plan_type_to_wire p = s)
      account_plan_type_all
  with
  | Some p -> p
  | None -> Account_unknown

let account_plan_type_to_json p =
  J.String (account_plan_type_to_wire p)

let account_plan_type_of_json = function
  | J.String s -> Some (account_plan_type_of_wire s)
  | _ -> None

(* Plan-family predicates, membership verbatim. *)
let account_plan_has_native_usd_thread_usage = function
  | Account_ent26 | Account_hc_consumption | Account_law
  | Account_fin_serv -> true
  | _ -> false

let account_plan_supports_thread_usage p =
  account_plan_has_native_usd_thread_usage p
  ||
  match p with
  | Account_business | Account_enterprise_cbp_usage_based
  | Account_enterprise_cbp_automation -> true
  | _ -> false

let account_plan_is_team_like = function
  | Account_team | Account_self_serve_business_pro_lite
  | Account_self_serve_business_usage_based -> true
  | _ -> false

let account_plan_is_business_like = function
  | Account_business | Account_ent26
  | Account_hc_consumption | Account_law | Account_fin_serv
  | Account_enterprise_cbp_automation
  | Account_enterprise_cbp_usage_based -> true
  | _ -> false

(* Groups education plans by workspace capabilities
   without losing their SKU identity. *)
let account_plan_is_education_like = function
  | Account_edu | Account_edu_plus | Account_edu_pro -> true
  | _ -> false

let account_plan_is_workspace_account p =
  account_plan_is_team_like p
  || account_plan_is_business_like p
  || account_plan_is_education_like p
  ||
  match p with
  | Account_enterprise | Account_sci | Account_sci_plus ->
      true
  | _ -> false

(* From<KnownPlan> and From<AuthPlanType>: identity by
   variant; auth Unknown(_) collapses to account
   Unknown, losing the raw string. *)
let account_plan_of_known_plan = function
  | Known_free -> Account_free
  | Known_go -> Account_go
  | Known_plus -> Account_plus
  | Known_pro -> Account_pro
  | Known_pro_lite -> Account_pro_lite
  | Known_pro_max -> Account_pro_max
  | Known_team -> Account_team
  | Known_self_serve_business_pro_lite ->
      Account_self_serve_business_pro_lite
  | Known_self_serve_business_usage_based ->
      Account_self_serve_business_usage_based
  | Known_business -> Account_business
  | Known_ent26 -> Account_ent26
  | Known_hc_consumption -> Account_hc_consumption
  | Known_law -> Account_law
  | Known_fin_serv -> Account_fin_serv
  | Known_enterprise_cbp_automation ->
      Account_enterprise_cbp_automation
  | Known_enterprise_cbp_usage_based ->
      Account_enterprise_cbp_usage_based
  | Known_enterprise -> Account_enterprise
  | Known_edu -> Account_edu
  | Known_edu_plus -> Account_edu_plus
  | Known_edu_pro -> Account_edu_pro
  | Known_sci -> Account_sci
  | Known_sci_plus -> Account_sci_plus

let account_plan_of_auth_plan_type = function
  | Auth_plan_known p -> account_plan_of_known_plan p
  | Auth_plan_unknown _ -> Account_unknown

(* ---------- account.rs: ProviderAccount ---------- *)

(* Account state returned by a model provider before it
   is adapted to an app-facing wire type. Not serde. *)
type provider_account =
  | Provider_api_key
  | Provider_chatgpt of {
      pa_email : string option;
      pa_plan_type : account_plan_type;
    }
  | Provider_amazon_bedrock of {
      pa_uses_codex_managed_credentials : bool;
    }
  | Provider_gcp

(* Census/audit helpers for the differential loop
   (registered, not executed): every known plan's wire
   name round-trips through both decoders, and the
   auth/account workspace predicates agree on known
   plans. *)
let auth_account_audit () =
  List.for_all
    (fun p ->
      auth_plan_type_of_wire (known_plan_raw_value p)
      = Auth_plan_known p
      && account_plan_type_of_wire (known_plan_raw_value p)
         = account_plan_of_known_plan p
      && known_plan_is_workspace_account p
         = account_plan_is_workspace_account
             (account_plan_of_known_plan p))
    known_plan_all
