(* Completeness deepening round 79 (2026-12-26): login token
   wire serde strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shapes: server.rs ExchangedTokens (three
   required Strings) and obtain_api_key ExchangeResp (one
   required String), auth/manager.rs RefreshResponse (three
   Option<String>), auth/manager/workspace_switching.rs
   WorkspaceTokenResponse (one required String),
   device_code_auth.rs UserCodeResp (device_auth_id + user_code
   with usercode alias + deserialize_interval string-u64
   defaulting to 0) and CodeSuccessResp (three required
   Strings), auth/personal_access_token.rs
   PersonalAccessTokenMetadata (email Option<String>, user /
   account / plan required Strings, fedramp required bool),
   and oauth/error.rs TokenErrorDetail::parse over a
   serde_json::Value (duplicate keys last-wins, nonempty_text
   and body trim are Rust Unicode White_Space trim).
   Earlier rounds left the production decoders fail-open:
   duplicated known fields kept the last value in the
   exchanged / api-key / workspace / device-success / PAT
   decoders, RefreshResponse masked a present wrong-typed
   field to None so a bad shape still merged, the device
   interval trimmed ASCII only and rejected u64 values above
   OCaml max_int, and TokenErrorDetail trimmed ASCII only.
   All fixed in Codex_login_flow, Codex_auth_modes and
   Codex_saved_accounts; this module executes them with
   negative probes.  Upstream leniency is preserved where it
   exists: unknown fields (duplicated or not) are ignored,
   missing/null Option fields are None, empty strings decode,
   and the error-detail Value surface stays last-wins.
   Overlap registered only: the strict StoredToken /
   gateway TokenResponse decode from the oauth-session round;
   nothing replaced.  DEMO web_search/default tool supply and
   the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module L = Codex_login_flow
module M = Codex_auth_modes
module S = Codex_saved_accounts

let exchanged body =
  match L.parse_exchanged_tokens body with
  | Ok t -> Some (t.L.id_token, t.L.access_token, t.L.refresh_token)
  | Error _ -> None

let refresh body =
  match L.parse_refresh_response body with
  | Ok t -> Some (t.L.id_token, t.L.access_token, t.L.refresh_token)
  | Error _ -> None

let api_key body =
  match L.parse_api_key_exchange_response body with
  | Ok key -> Some key
  | Error _ -> None

let workspace body =
  match S.parse_workspace_token_response body with
  | Ok token -> Some token
  | Error _ -> None

let user_code body =
  match L.parse_user_code_response body with
  | Ok triple -> Some triple
  | Error _ -> None

let device_success body =
  match L.parse_device_code_success body with
  | Ok s -> Some (s.L.authorization_code, s.L.code_challenge, s.L.code_verifier)
  | Error _ -> None

let pat body =
  match
    M.hydrate_personal_access_token
      ~get:(fun _ _ -> Ok (200, body))
      ~endpoint:"https://auth.example/whoami" ~access_token:"at-probe"
  with
  | Ok p ->
      Some
        ( p.M.pat_email,
          p.M.pat_chatgpt_user_id,
          p.M.pat_chatgpt_account_id,
          p.M.pat_chatgpt_plan_type,
          p.M.pat_chatgpt_account_is_fedramp )
  | Error _ -> None

let detail body = L.parse_token_error_detail ~secrets:[] body
let detail_code body = (detail body).L.detail_error_code
let detail_display body = (detail body).L.detail_display_message

let nbsp = "\xc2\xa0"

(* ---------- A: ExchangedTokens ---------- *)

let exchanged_probes =
  [
    ( "exchanged valid",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = Some ("i", "a", "r") );
    ( "exchanged empty strings accepted",
      exchanged
        "{\"id_token\":\"\",\"access_token\":\"\",\"refresh_token\":\"\"}"
      = Some ("", "", "") );
    ( "exchanged unknown fields ignored",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\",\"expires_in\":3600,\"x\":{\"y\":1}}"
      = Some ("i", "a", "r") );
    ( "exchanged duplicate unknown ignored",
      exchanged
        "{\"x\":1,\"x\":2,\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = Some ("i", "a", "r") );
    ( "exchanged duplicate id fails",
      exchanged
        "{\"id_token\":\"i\",\"id_token\":\"j\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged duplicate access fails",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"access_token\":\"b\",\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged duplicate refresh fails",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\",\"refresh_token\":\"s\"}"
      = None );
    ( "exchanged duplicate via escaped key fails",
      exchanged
        "{\"id_token\":\"i\",\"\\u0069d_token\":\"j\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged missing id fails",
      exchanged "{\"access_token\":\"a\",\"refresh_token\":\"r\"}" = None );
    ( "exchanged missing access fails",
      exchanged "{\"id_token\":\"i\",\"refresh_token\":\"r\"}" = None );
    ( "exchanged missing refresh fails",
      exchanged "{\"id_token\":\"i\",\"access_token\":\"a\"}" = None );
    ( "exchanged null id fails",
      exchanged
        "{\"id_token\":null,\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged numeric access fails",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":7,\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged bool refresh fails",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":true}"
      = None );
    ( "exchanged object id fails",
      exchanged
        "{\"id_token\":{},\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged array access fails",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":[],\"refresh_token\":\"r\"}"
      = None );
    ( "exchanged case sensitive keys",
      exchanged
        "{\"ID_TOKEN\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = None );
    ("exchanged array payload fails", exchanged "[\"i\",\"a\",\"r\"]" = None);
    ("exchanged string payload fails", exchanged "\"i\"" = None);
    ("exchanged null payload fails", exchanged "null" = None);
    ("exchanged empty object fails", exchanged "{}" = None);
    ( "exchanged trailing characters fail",
      exchanged
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\"} x"
      = None );
    ( "exchanged whitespace padded accepted",
      exchanged
        "  {\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\"}\n"
      = Some ("i", "a", "r") );
    ("exchanged invalid json fails", exchanged "nope" = None);
  ]

(* ---------- B: ExchangeResp + WorkspaceTokenResponse ---------- *)

let single_token_probes =
  [
    ("api key valid", api_key "{\"access_token\":\"k\"}" = Some "k");
    ("api key empty accepted", api_key "{\"access_token\":\"\"}" = Some "");
    ( "api key unknown ignored",
      api_key "{\"access_token\":\"k\",\"token_type\":\"bearer\"}" = Some "k"
    );
    ( "api key duplicate unknown ignored",
      api_key "{\"x\":1,\"x\":2,\"access_token\":\"k\"}" = Some "k" );
    ( "api key duplicate fails",
      api_key "{\"access_token\":\"k\",\"access_token\":\"k\"}" = None );
    ("api key missing fails", api_key "{}" = None);
    ("api key null fails", api_key "{\"access_token\":null}" = None);
    ("api key numeric fails", api_key "{\"access_token\":7}" = None);
    ("api key bool fails", api_key "{\"access_token\":false}" = None);
    ("api key array payload fails", api_key "[\"k\"]" = None);
    ("api key trailing fails", api_key "{\"access_token\":\"k\"}x" = None);
    ("workspace valid", workspace "{\"access_token\":\"w\"}" = Some "w");
    ("workspace empty accepted", workspace "{\"access_token\":\"\"}" = Some "");
    ( "workspace unknown ignored",
      workspace "{\"access_token\":\"w\",\"workspace_id\":\"ws\"}" = Some "w"
    );
    ( "workspace duplicate unknown ignored",
      workspace "{\"x\":1,\"x\":2,\"access_token\":\"w\"}" = Some "w" );
    ( "workspace duplicate fails",
      workspace "{\"access_token\":\"w\",\"access_token\":\"v\"}" = None );
    ("workspace missing fails", workspace "{}" = None);
    ("workspace null fails", workspace "{\"access_token\":null}" = None);
    ("workspace object fails", workspace "{\"access_token\":{}}" = None);
    ("workspace string payload fails", workspace "\"w\"" = None);
    ("workspace trailing fails", workspace "{\"access_token\":\"w\"} x" = None);
  ]

(* ---------- C: RefreshResponse Option fields ---------- *)

let refresh_probes =
  [
    ("refresh empty object all none", refresh "{}" = Some (None, None, None));
    ( "refresh nulls all none",
      refresh
        "{\"id_token\":null,\"access_token\":null,\"refresh_token\":null}"
      = Some (None, None, None) );
    ( "refresh full",
      refresh
        "{\"id_token\":\"i\",\"access_token\":\"a\",\"refresh_token\":\"r\"}"
      = Some (Some "i", Some "a", Some "r") );
    ( "refresh partial access only",
      refresh "{\"access_token\":\"a\"}" = Some (None, Some "a", None) );
    ( "refresh empty string kept",
      refresh "{\"access_token\":\"\"}" = Some (None, Some "", None) );
    ( "refresh unknown ignored",
      refresh "{\"access_token\":\"a\",\"expires_in\":3600}"
      = Some (None, Some "a", None) );
    ( "refresh duplicate unknown ignored",
      refresh "{\"x\":1,\"x\":2,\"access_token\":\"a\"}"
      = Some (None, Some "a", None) );
    ( "refresh wrong typed id fails whole",
      refresh "{\"id_token\":7,\"access_token\":\"a\"}" = None );
    ( "refresh wrong typed access fails whole",
      refresh "{\"access_token\":true,\"refresh_token\":\"r\"}" = None );
    ( "refresh wrong typed refresh fails whole",
      refresh "{\"access_token\":\"a\",\"refresh_token\":[]}" = None );
    ( "refresh object id fails",
      refresh "{\"id_token\":{\"x\":1}}" = None );
    ( "refresh duplicate id fails",
      refresh "{\"id_token\":\"i\",\"id_token\":\"j\"}" = None );
    ( "refresh duplicate null then string fails",
      refresh "{\"access_token\":null,\"access_token\":\"a\"}" = None );
    ( "refresh duplicate string then null fails",
      refresh "{\"access_token\":\"a\",\"access_token\":null}" = None );
    ("refresh array payload fails", refresh "[]" = None);
    ("refresh null payload fails", refresh "null" = None);
    ("refresh string payload fails", refresh "\"a\"" = None);
    ("refresh number payload fails", refresh "7" = None);
    ( "refresh trailing characters fail",
      refresh "{\"access_token\":\"a\"} x" = None );
    ("refresh invalid json fails", refresh "{" = None);
    ( "refresh case sensitive keys",
      refresh "{\"ACCESS_TOKEN\":\"a\"}" = Some (None, None, None) );
    ( "refresh whitespace padded accepted",
      refresh " {\"refresh_token\":\"r\"} " = Some (None, None, Some "r") );
  ]

(* ---------- D: UserCodeResp + interval ---------- *)

let user_code_probes =
  [
    ( "user code valid interval default",
      user_code "{\"device_auth_id\":\"d\",\"user_code\":\"U-1\"}"
      = Some ("d", "U-1", 0) );
    ( "user code alias usercode",
      user_code "{\"device_auth_id\":\"d\",\"usercode\":\"U-2\"}"
      = Some ("d", "U-2", 0) );
    ( "user code both spellings duplicate fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"usercode\":\"U\"}"
      = None );
    ( "user code duplicate same spelling fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"user_code\":\"V\"}"
      = None );
    ( "user code duplicate device id fails",
      user_code
        "{\"device_auth_id\":\"d\",\"device_auth_id\":\"e\",\"user_code\":\"U\"}"
      = None );
    ( "user code missing device id fails",
      user_code "{\"user_code\":\"U\"}" = None );
    ( "user code missing code fails",
      user_code "{\"device_auth_id\":\"d\"}" = None );
    ( "user code numeric device id fails",
      user_code "{\"device_auth_id\":7,\"user_code\":\"U\"}" = None );
    ( "user code null code fails",
      user_code "{\"device_auth_id\":\"d\",\"user_code\":null}" = None );
    ( "user code unknown ignored",
      user_code "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"x\":1,\"x\":2}"
      = Some ("d", "U", 0) );
    ( "interval string parsed",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"5\"}"
      = Some ("d", "U", 5) );
    ( "interval ascii trim",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\" 5 \"}"
      = Some ("d", "U", 5) );
    ( "interval unicode trim",
      user_code
        ("{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\""
        ^ nbsp ^ "5" ^ nbsp ^ "\"}")
      = Some ("d", "U", 5) );
    ( "interval leading plus",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"+5\"}"
      = Some ("d", "U", 5) );
    ( "interval leading zeros",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"007\"}"
      = Some ("d", "U", 7) );
    ( "interval many leading zeros",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"00000000000000000000000005\"}"
      = Some ("d", "U", 5) );
    ( "interval zero",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"0\"}"
      = Some ("d", "U", 0) );
    ( "interval max int exact",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"4611686018427387903\"}"
      = Some ("d", "U", max_int) );
    ( "interval above max int saturates",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"4611686018427387904\"}"
      = Some ("d", "U", max_int) );
    ( "interval u64 max saturates",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"18446744073709551615\"}"
      = Some ("d", "U", max_int) );
    ( "interval above u64 fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"18446744073709551616\"}"
      = None );
    ( "interval empty fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"\"}"
      = None );
    ( "interval blank fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"  \"}"
      = None );
    ( "interval negative fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"-1\"}"
      = None );
    ( "interval float fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"5.0\"}"
      = None );
    ( "interval underscore fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"1_0\"}"
      = None );
    ( "interval hex fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"0x10\"}"
      = None );
    ( "interval inner space fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"+ 5\"}"
      = None );
    ( "interval numeric json fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":5}"
      = None );
    ( "interval null fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":null}"
      = None );
    ( "interval bool fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":true}"
      = None );
    ( "interval duplicate fails",
      user_code
        "{\"device_auth_id\":\"d\",\"user_code\":\"U\",\"interval\":\"5\",\"interval\":\"6\"}"
      = None );
    ("user code array payload fails", user_code "[]" = None);
  ]

(* ---------- E: CodeSuccessResp ---------- *)

let device_success_probes =
  [
    ( "device success valid",
      device_success
        "{\"authorization_code\":\"c\",\"code_challenge\":\"h\",\"code_verifier\":\"v\"}"
      = Some ("c", "h", "v") );
    ( "device success empty strings accepted",
      device_success
        "{\"authorization_code\":\"\",\"code_challenge\":\"\",\"code_verifier\":\"\"}"
      = Some ("", "", "") );
    ( "device success unknown ignored",
      device_success
        "{\"authorization_code\":\"c\",\"code_challenge\":\"h\",\"code_verifier\":\"v\",\"x\":1,\"x\":2}"
      = Some ("c", "h", "v") );
    ( "device success missing code fails",
      device_success "{\"code_challenge\":\"h\",\"code_verifier\":\"v\"}"
      = None );
    ( "device success missing challenge fails",
      device_success "{\"authorization_code\":\"c\",\"code_verifier\":\"v\"}"
      = None );
    ( "device success missing verifier fails",
      device_success "{\"authorization_code\":\"c\",\"code_challenge\":\"h\"}"
      = None );
    ( "device success numeric code fails",
      device_success
        "{\"authorization_code\":7,\"code_challenge\":\"h\",\"code_verifier\":\"v\"}"
      = None );
    ( "device success null challenge fails",
      device_success
        "{\"authorization_code\":\"c\",\"code_challenge\":null,\"code_verifier\":\"v\"}"
      = None );
    ( "device success duplicate code fails",
      device_success
        "{\"authorization_code\":\"c\",\"authorization_code\":\"d\",\"code_challenge\":\"h\",\"code_verifier\":\"v\"}"
      = None );
    ( "device success duplicate verifier fails",
      device_success
        "{\"authorization_code\":\"c\",\"code_challenge\":\"h\",\"code_verifier\":\"v\",\"code_verifier\":\"w\"}"
      = None );
    ("device success array payload fails", device_success "[]" = None);
    ("device success null payload fails", device_success "null" = None);
    ( "device success trailing fails",
      device_success
        "{\"authorization_code\":\"c\",\"code_challenge\":\"h\",\"code_verifier\":\"v\"} x"
      = None );
  ]

(* ---------- F: PersonalAccessTokenMetadata whoami ---------- *)

let pat_body extra =
  "{\"email\":\"e@example.com\",\"chatgpt_user_id\":\"u\","
  ^ "\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\","
  ^ "\"chatgpt_account_is_fedramp\":false" ^ extra ^ "}"

let pat_probes =
  [
    ( "pat valid",
      pat (pat_body "")
      = Some (Some "e@example.com", "u", "a", "plus", false) );
    ( "pat fedramp true",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":true}"
      = Some (None, "u", "a", "pro", true) );
    ( "pat email null",
      pat
        "{\"email\":null,\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = Some (None, "u", "a", "plus", false) );
    ( "pat email empty kept",
      pat
        "{\"email\":\"\",\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"\",\"chatgpt_account_is_fedramp\":false}"
      = Some (Some "", "u", "a", "", false) );
    ("pat unknown ignored", pat (pat_body ",\"x\":1,\"x\":2") <> None);
    ( "pat email wrong type fails",
      pat
        "{\"email\":7,\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = None );
    ( "pat missing user fails",
      pat
        "{\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = None );
    ( "pat missing account fails",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = None );
    ( "pat missing plan fails",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_account_is_fedramp\":false}"
      = None );
    ( "pat missing fedramp fails",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\"}"
      = None );
    ( "pat fedramp string fails",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":\"true\"}"
      = None );
    ( "pat fedramp numeric fails",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":1}"
      = None );
    ( "pat fedramp null fails",
      pat
        "{\"chatgpt_user_id\":\"u\",\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":null}"
      = None );
    ( "pat numeric user fails",
      pat
        "{\"chatgpt_user_id\":7,\"chatgpt_account_id\":\"a\",\"chatgpt_plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = None );
    ( "pat duplicate email fails",
      pat (pat_body ",\"email\":\"f@example.com\"") = None );
    ( "pat duplicate user fails",
      pat (pat_body ",\"chatgpt_user_id\":\"v\"") = None );
    ( "pat duplicate account fails",
      pat (pat_body ",\"chatgpt_account_id\":\"b\"") = None );
    ( "pat duplicate plan fails",
      pat (pat_body ",\"chatgpt_plan_type\":\"pro\"") = None );
    ( "pat duplicate fedramp fails",
      pat (pat_body ",\"chatgpt_account_is_fedramp\":true") = None );
    ("pat array payload fails", pat "[]" = None);
    ("pat null payload fails", pat "null" = None);
    ("pat trailing fails", pat (pat_body "" ^ " x") = None);
    ("pat invalid json fails", pat "nope" = None);
  ]

(* ---------- G: TokenErrorDetail Value parse ---------- *)

let error_detail_probes =
  [
    ( "detail flat code and description",
      detail_code
        "{\"error\":\"invalid_grant\",\"error_description\":\"bad grant\"}"
      = Some "invalid_grant"
      && detail_display
           "{\"error\":\"invalid_grant\",\"error_description\":\"bad grant\"}"
         = "bad grant" );
    ( "detail nested code and message",
      detail_code "{\"error\":{\"code\":\"nested\",\"message\":\"oops\"}}"
      = Some "nested"
      && detail_display "{\"error\":{\"code\":\"nested\",\"message\":\"oops\"}}"
         = "oops" );
    ( "detail top code recovery only",
      detail_code "{\"code\":\"only_top\"}" = Some "only_top"
      && detail_display "{\"code\":\"only_top\"}"
         = "{\"code\":\"only_top\"}" );
    ( "detail description beats nested message",
      detail_display
        "{\"error\":{\"code\":\"c\",\"message\":\"nested\"},\"error_description\":\"flat\"}"
      = "flat" );
    ( "detail blank description falls to nested",
      detail_display
        "{\"error\":{\"code\":\"c\",\"message\":\"nested\"},\"error_description\":\"  \"}"
      = "nested" );
    ( "detail blank error falls to top code",
      detail_code "{\"error\":\"  \",\"code\":\"top\"}" = Some "top" );
    ( "detail numeric error falls to top code",
      detail_code "{\"error\":7,\"code\":\"top\"}" = Some "top" );
    ( "detail array error no code",
      detail_code "{\"error\":[\"x\"]}" = None );
    ("detail null error no code", detail_code "{\"error\":null}" = None);
    ( "detail duplicate error last wins",
      detail_code "{\"error\":\"first\",\"error\":\"second\"}"
      = Some "second" );
    ( "detail duplicate nested code last wins",
      detail_code "{\"error\":{\"code\":\"first\",\"code\":\"second\"}}"
      = Some "second" );
    ( "detail duplicate description last wins",
      detail_display
        "{\"error\":\"e\",\"error_description\":\"first\",\"error_description\":\"second\"}"
      = "second" );
    ( "detail untrimmed code kept",
      detail_code "{\"error\":\" x \"}" = Some " x "
      && detail_display "{\"error\":\" x \"}" = " x " );
    ( "detail nbsp only error is blank",
      detail_code ("{\"error\":\"" ^ nbsp ^ "\",\"code\":\"top\"}")
      = Some "top" );
    ( "detail plain text body trimmed",
      detail_display "  service unavailable \n" = "service unavailable"
      && detail_code "  service unavailable \n" = None );
    ("detail empty body unknown", detail_display "" = "unknown error");
    ( "detail nbsp only body unknown",
      detail_display nbsp = "unknown error" );
    ( "detail nbsp padded json parsed",
      detail_code (nbsp ^ "{\"error\":\"e\"}" ^ nbsp) = Some "e" );
    ( "detail numeric description falls to code display",
      detail_display "{\"error\":\"e\",\"error_description\":7}" = "e" );
    ( "detail nested blank message falls to code",
      detail_display "{\"error\":{\"code\":\"c\",\"message\":\" \"}}" = "c" );
    ( "detail non object json display is body",
      detail_display "[1,2]" = "[1,2]" && detail_code "[1,2]" = None );
    ( "detail secret redacted in display",
      (L.parse_token_error_detail ~secrets:[ "s3cr3t" ]
         "{\"error\":\"e\",\"error_description\":\"bad s3cr3t\"}")
        .L.detail_display_message
      = "bad [REDACTED]" );
    ( "detail secret redacted in diagnostic code",
      (L.parse_token_error_detail ~secrets:[ "s3cr3t" ]
         "{\"error\":\"s3cr3t\"}")
        .L.detail_diagnostic_code
      = Some "[REDACTED]" );
  ]

let probes =
  exchanged_probes @ single_token_probes @ refresh_probes @ user_code_probes
  @ device_success_probes @ pat_probes @ error_detail_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
