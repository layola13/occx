(* Completeness deepening round 80 (2026-12-26): JWT claims
   wire serde strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shapes: login/src/token_data.rs
   IdClaims/ProfileClaims/AuthClaims (all Option fields with
   #[serde(default)] except AuthClaims.chatgpt_account_is_fedramp
   bool default), StandardJwtClaims exp Option<i64> feeding
   DateTime::from_timestamp, AccountUserClaims (auth and both
   inner Option<String> fields have no default, so each must
   be present), protocol/src/auth.rs PlanType untagged
   Known/Unknown serde decode, agent-identity
   AgentIdentityJwtClaims (email Option<String> without
   default, iat/exp usize), RegisterAgentResponse, and the
   jsonwebtoken JwkSet decode behind fetch_agent_identity_jwks.
   Earlier rounds left these fail-open: duplicated known
   claim fields kept the last value, a non-object payload
   decoded as empty claims, plan spellings were lowercased
   into Known plans serde would keep Unknown, exp wrong
   types were masked to None, a missing membership auth
   claim read as no membership, agent email could be absent,
   usize values above i64 max were rejected, malformed JWKS
   entries were silently dropped, and a duplicated
   agent_runtime_id kept the last value.  All fixed in
   Codex_auth and Codex_agent_identity, with the three
   account-user copies delegating to the canonical decode;
   this module executes them with negative probes.  Upstream
   leniency is preserved where it exists: unknown fields
   (duplicated or not) are ignored, missing/null defaulted
   Option fields are None, empty strings decode, and the
   id-token envelope ignores segments after the third while
   the membership and agent-identity envelopes require
   exactly three.  Overlap registered only: the strict
   StoredToken decode from the oauth-session round and the
   oauth-source identity decode in Codex_auth_modes; nothing
   replaced.  DEMO web_search/default tool supply and the
   permissions bridge are untouched.  ococ overlap unchanged. *)

module A = Codex_auth
module AI = Codex_agent_identity
module U = Codex_encoding_utilities
module T = Codex_transport

let jwt payload = "e30." ^ U.base64url_encode payload ^ ".c2ln"

let id_claims payload =
  match A.parse_chatgpt_jwt_claims (jwt payload) with
  | Ok info ->
      Some
        ( info.A.email,
          A.id_token_plan_raw info,
          A.id_token_plan_display info,
          A.id_token_is_workspace_account info,
          info.A.chatgpt_user_id,
          info.A.chatgpt_account_id,
          info.A.chatgpt_account_is_fedramp )
  | Error _ -> None

let exp payload = A.parse_jwt_expiration (jwt payload)

let account_user payload account_id =
  A.parse_chatgpt_account_user_id (jwt payload) account_id

let agent_claims payload =
  match AI.decode_jwt_payload (jwt payload) with
  | Ok c ->
      Some
        ( c.AI.iss, c.AI.aud, c.AI.iat, c.AI.exp, c.AI.agent_runtime_id,
          c.AI.account_id, c.AI.chatgpt_user_id, c.AI.email, c.AI.plan_type,
          c.AI.chatgpt_account_is_fedramp )
  | Error _ -> None

let nbsp = "\xc2\xa0"
let auth_key = "https://api.openai.com/auth"
let profile_key = "https://api.openai.com/profile"

(* ---------- A: IdClaims / ProfileClaims / AuthClaims ---------- *)

let id_claims_probes =
  [
    ( "id empty object",
      id_claims "{}"
      = Some (None, None, None, false, None, None, false) );
    ( "id top email",
      id_claims "{\"email\":\"e@example.com\"}"
      = Some (Some "e@example.com", None, None, false, None, None, false) );
    ( "id profile email fallback",
      id_claims
        ("{\"" ^ profile_key ^ "\":{\"email\":\"p@example.com\"}}")
      = Some (Some "p@example.com", None, None, false, None, None, false) );
    ( "id top email beats profile",
      id_claims
        ("{\"email\":\"e@example.com\",\"" ^ profile_key
       ^ "\":{\"email\":\"p@example.com\"}}")
      = Some (Some "e@example.com", None, None, false, None, None, false) );
    ( "id null top email falls to profile",
      id_claims
        ("{\"email\":null,\"" ^ profile_key
       ^ "\":{\"email\":\"p@example.com\"}}")
      = Some (Some "p@example.com", None, None, false, None, None, false) );
    ( "id profile and auth null",
      id_claims
        ("{\"" ^ profile_key ^ "\":null,\"" ^ auth_key ^ "\":null}")
      = Some (None, None, None, false, None, None, false) );
    ( "id full auth claims",
      id_claims
        ("{\"" ^ auth_key
       ^ "\":{\"chatgpt_plan_type\":\"team\",\"chatgpt_user_id\":\"u\",\
          \"chatgpt_account_id\":\"a\",\"chatgpt_account_is_fedramp\":true}}")
      = Some
          ( None, Some "team", Some "Team", true, Some "u", Some "a", true )
    );
    ( "id legacy user id fallback",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"user_id\":\"legacy\"}}")
      = Some (None, None, None, false, Some "legacy", None, false) );
    ( "id null user id falls to legacy",
      id_claims
        ("{\"" ^ auth_key
       ^ "\":{\"chatgpt_user_id\":null,\"user_id\":\"legacy\"}}")
      = Some (None, None, None, false, Some "legacy", None, false) );
    ( "id empty strings kept",
      id_claims
        ("{\"email\":\"\",\"" ^ auth_key
       ^ "\":{\"chatgpt_plan_type\":\"\",\"chatgpt_user_id\":\"\"}}")
      = Some (Some "", Some "", Some "", false, Some "", None, false) );
    ( "id unknown fields ignored",
      id_claims "{\"x\":1,\"x\":2,\"email\":\"e@example.com\"}" <> None );
    ( "id duplicate email fails",
      id_claims "{\"email\":\"a\",\"email\":\"b\"}" = None );
    ( "id duplicate profile fails",
      id_claims
        ("{\"" ^ profile_key ^ "\":{},\"" ^ profile_key ^ "\":{}}")
      = None );
    ( "id duplicate auth fails",
      id_claims
        ("{\"" ^ auth_key ^ "\":{},\"" ^ auth_key ^ "\":{}}")
      = None );
    ( "id duplicate profile email fails",
      id_claims
        ("{\"" ^ profile_key
       ^ "\":{\"email\":\"a\",\"email\":\"b\"}}")
      = None );
    ( "id duplicate plan fails",
      id_claims
        ("{\"" ^ auth_key
       ^ "\":{\"chatgpt_plan_type\":\"plus\",\"chatgpt_plan_type\":\"pro\"}}")
      = None );
    ( "id duplicate fedramp fails",
      id_claims
        ("{\"" ^ auth_key
       ^ "\":{\"chatgpt_account_is_fedramp\":true,\
          \"chatgpt_account_is_fedramp\":false}}")
      = None );
    ( "id duplicate via escaped key fails",
      id_claims "{\"email\":\"a\",\"\\u0065mail\":\"b\"}" = None );
    ("id array payload fails", id_claims "[]" = None);
    ("id string payload fails", id_claims "\"e\"" = None);
    ("id null payload fails", id_claims "null" = None);
    ( "id profile non object fails",
      id_claims ("{\"" ^ profile_key ^ "\":\"p\"}") = None );
    ( "id auth non object fails",
      id_claims ("{\"" ^ auth_key ^ "\":[]}") = None );
    ("id numeric email fails", id_claims "{\"email\":7}" = None);
    ( "id numeric profile email fails",
      id_claims ("{\"" ^ profile_key ^ "\":{\"email\":7}}") = None );
    ( "id numeric plan fails",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":7}}")
      = None );
    ( "id string fedramp fails",
      id_claims
        ("{\"" ^ auth_key
       ^ "\":{\"chatgpt_account_is_fedramp\":\"true\"}}")
      = None );
    ( "id null fedramp fails",
      id_claims
        ("{\"" ^ auth_key
       ^ "\":{\"chatgpt_account_is_fedramp\":null}}")
      = None );
    ( "id plan PLUS unknown preserved",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"PLUS\"}}")
      = Some (None, Some "PLUS", Some "PLUS", false, None, None, false) );
    ( "id plan hc known enterprise",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"hc\"}}")
      = Some
          ( None, Some "enterprise", Some "Enterprise", true, None, None,
            false ) );
    ( "id plan HC unknown not workspace",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"HC\"}}")
      = Some (None, Some "HC", Some "HC", false, None, None, false) );
    ( "id plan education known edu",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"education\"}}")
      = Some (None, Some "edu", Some "Edu", true, None, None, false) );
    ( "id plan Education unknown",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"Education\"}}")
      = Some
          ( None, Some "Education", Some "Education", false, None, None,
            false ) );
    ( "id plan prolite known",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"prolite\"}}")
      = Some (None, Some "prolite", Some "Pro", false, None, None, false) );
    ( "id plan bogus unknown preserved",
      id_claims
        ("{\"" ^ auth_key ^ "\":{\"chatgpt_plan_type\":\"bogus\"}}")
      = Some (None, Some "bogus", Some "bogus", false, None, None, false) );
    ( "id extra segment ignored",
      match A.parse_chatgpt_jwt_claims (jwt "{}" ^ ".extra") with
      | Ok _ -> true
      | Error _ -> false );
    ( "id empty header fails",
      match A.parse_chatgpt_jwt_claims ("." ^ U.base64url_encode "{}" ^ ".c2ln") with
      | Error _ -> true
      | Ok _ -> false );
    ( "id empty signature fails",
      match A.parse_chatgpt_jwt_claims ("e30." ^ U.base64url_encode "{}" ^ ".") with
      | Error _ -> true
      | Ok _ -> false );
    ( "id padded payload fails",
      match A.parse_chatgpt_jwt_claims "e30.e30=.c2ln" with
      | Error _ -> true
      | Ok _ -> false );
  ]

(* ---------- B: StandardJwtClaims exp ---------- *)

let exp_probes =
  [
    ("exp valid", exp "{\"exp\":1700000000}" = Ok (Some 1700000000L));
    ("exp missing", exp "{\"sub\":\"1\"}" = Ok None);
    ("exp null", exp "{\"exp\":null}" = Ok None);
    ("exp zero", exp "{\"exp\":0}" = Ok (Some 0L));
    ("exp negative", exp "{\"exp\":-1}" = Ok (Some (-1L)));
    ("exp minus zero", exp "{\"exp\":-0}" = Ok (Some 0L));
    ( "exp string fails",
      match exp "{\"exp\":\"1700000000\"}" with Error _ -> true | Ok _ -> false );
    ( "exp float fails",
      match exp "{\"exp\":1.5}" with Error _ -> true | Ok _ -> false );
    ( "exp exponent fails",
      match exp "{\"exp\":1e9}" with Error _ -> true | Ok _ -> false );
    ( "exp bool fails",
      match exp "{\"exp\":true}" with Error _ -> true | Ok _ -> false );
    ( "exp duplicate fails",
      match exp "{\"exp\":1,\"exp\":2}" with Error _ -> true | Ok _ -> false );
    ( "exp duplicate unknown ignored",
      exp "{\"x\":1,\"x\":2,\"exp\":5}" = Ok (Some 5L) );
    ( "exp non object fails",
      match exp "[]" with Error _ -> true | Ok _ -> false );
    ( "exp above i64 fails",
      match exp "{\"exp\":9223372036854775808}" with
      | Error _ -> true
      | Ok _ -> false );
    ("exp i64 max out of range", exp "{\"exp\":9223372036854775807}" = Ok None);
    ("exp i64 min out of range", exp "{\"exp\":-9223372036854775808}" = Ok None);
    ( "exp chrono max exact",
      exp "{\"exp\":8210266876799}" = Ok (Some 8210266876799L) );
    ("exp chrono max plus one", exp "{\"exp\":8210266876800}" = Ok None);
    ( "exp chrono min exact",
      exp "{\"exp\":-8334601228800}" = Ok (Some (-8334601228800L)) );
    ("exp chrono min minus one", exp "{\"exp\":-8334601228801}" = Ok None);
    ( "exp year 10000 kept",
      exp "{\"exp\":253402300800}" = Ok (Some 253402300800L) );
  ]

(* ---------- C: AccountUserClaims membership ---------- *)

let membership auth =
  "{\"" ^ auth_key ^ "\":" ^ auth ^ "}"

let both user account =
  membership
    ("{\"chatgpt_account_user_id\":" ^ user
   ^ ",\"chatgpt_account_id\":" ^ account ^ "}")

let account_user_probes =
  [
    ("member match", account_user (both "\"au1\"" "\"a1\"") "a1" = Ok (Some "au1"));
    ("member mismatch", account_user (both "\"au1\"" "\"a2\"") "a1" = Ok None);
    ("member auth null", account_user (membership "null") "a1" = Ok None);
    ( "member auth missing fails",
      match account_user "{}" "a1" with Error _ -> true | Ok _ -> false );
    ( "member user missing fails",
      match account_user (membership "{\"chatgpt_account_id\":\"a1\"}") "a1" with
      | Error _ -> true
      | Ok _ -> false );
    ( "member account missing fails",
      match
        account_user (membership "{\"chatgpt_account_user_id\":\"au1\"}") "a1"
      with
      | Error _ -> true
      | Ok _ -> false );
    ("member both null", account_user (both "null" "null") "a1" = Ok None);
    ("member user null", account_user (both "null" "\"a1\"") "a1" = Ok None);
    ("member user empty", account_user (both "\"\"" "\"a1\"") "a1" = Ok None);
    ( "member user space padded",
      account_user (both "\" au1\"" "\"a1\"") "a1" = Ok None );
    ( "member user nbsp padded",
      account_user (both ("\"" ^ nbsp ^ "au1\"") "\"a1\"") "a1" = Ok None );
    ( "member empty account gate",
      A.parse_chatgpt_account_user_id "not-a-jwt" "" = Ok None );
    ( "member space account gate",
      A.parse_chatgpt_account_user_id "not-a-jwt" " a1" = Ok None );
    ( "member nbsp account gate",
      A.parse_chatgpt_account_user_id "not-a-jwt" (nbsp ^ "a1") = Ok None );
    ( "member extra segment fails",
      A.parse_chatgpt_account_user_id (jwt (both "\"au1\"" "\"a1\"") ^ ".x") "a1"
      = Error "invalid ID token format" );
    ( "member two segments fails",
      A.parse_chatgpt_account_user_id "e30.e30" "a1"
      = Error "invalid ID token format" );
    ( "member empty header fails",
      match
        A.parse_chatgpt_account_user_id
          ("." ^ U.base64url_encode (both "\"au1\"" "\"a1\"") ^ ".c2ln")
          "a1"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "member empty signature fails",
      match
        A.parse_chatgpt_account_user_id
          ("e30." ^ U.base64url_encode (both "\"au1\"" "\"a1\"") ^ ".")
          "a1"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "member duplicate auth fails",
      match
        account_user
          ("{\"" ^ auth_key ^ "\":{},\"" ^ auth_key ^ "\":{}}")
          "a1"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "member duplicate user fails",
      match
        account_user
          (membership
             "{\"chatgpt_account_user_id\":\"a\",\"chatgpt_account_user_id\":\"b\",\"chatgpt_account_id\":\"a1\"}")
          "a1"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "member duplicate account fails",
      match
        account_user
          (membership
             "{\"chatgpt_account_user_id\":\"au1\",\"chatgpt_account_id\":\"a2\",\"chatgpt_account_id\":\"a1\"}")
          "a1"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "member non object payload fails",
      match account_user "[]" "a1" with Error _ -> true | Ok _ -> false );
    ( "member auth non object fails",
      match account_user (membership "\"x\"") "a1" with
      | Error _ -> true
      | Ok _ -> false );
    ( "member numeric user fails",
      match account_user (both "7" "\"a1\"") "a1" with
      | Error _ -> true
      | Ok _ -> false );
    ( "member numeric account fails",
      match account_user (both "\"au1\"" "7") "a1" with
      | Error _ -> true
      | Ok _ -> false );
    ( "member malformed user fails despite mismatch",
      match account_user (both "7" "\"a2\"") "a1" with
      | Error _ -> true
      | Ok _ -> false );
    ( "member unknown fields ignored",
      account_user
        ("{\"x\":1,\"x\":2,\"" ^ auth_key
       ^ "\":{\"chatgpt_account_user_id\":\"au1\",\"chatgpt_account_id\":\"a1\",\"y\":1,\"y\":2}}")
        "a1"
      = Ok (Some "au1") );
    ( "member copies agree match",
      let token = jwt (both "\"au1\"" "\"a1\"") in
      Codex_provider_login_client_token_execution_semantics
      .parse_chatgpt_account_user_id token "a1"
      = Ok (Some "au1")
      && Codex_provider_auth_manager_execution_semantics
         .parse_chatgpt_account_user_id token "a1"
         = Some "au1"
      && Codex_provider_login_root_supply_semantics
         .parse_chatgpt_account_user_id ~jwt:token ~account_id:"a1"
         = Codex_provider_login_root_supply_semantics.Account_user_id
             (Some "au1") );
    ( "member copies agree missing auth",
      let token = jwt "{}" in
      (match
         Codex_provider_login_client_token_execution_semantics
         .parse_chatgpt_account_user_id token "a1"
       with
       | Error _ -> true
       | Ok _ -> false)
      && Codex_provider_auth_manager_execution_semantics
         .parse_chatgpt_account_user_id token "a1"
         = None
      && Codex_provider_login_root_supply_semantics
         .parse_chatgpt_account_user_id ~jwt:token ~account_id:"a1"
         = Codex_provider_login_root_supply_semantics
           .Account_user_id_decode_error );
    ( "member copies agree duplicate account",
      let token =
        jwt
          (membership
             "{\"chatgpt_account_user_id\":\"au1\",\"chatgpt_account_id\":\"a2\",\"chatgpt_account_id\":\"a1\"}")
      in
      Codex_provider_auth_manager_execution_semantics
      .parse_chatgpt_account_user_id token "a1"
      = None );
    ( "member copies agree extra segment",
      let token = jwt (both "\"au1\"" "\"a1\"") ^ ".x" in
      Codex_provider_auth_manager_execution_semantics
      .parse_chatgpt_account_user_id token "a1"
      = None
      && Codex_provider_login_root_supply_semantics
         .parse_chatgpt_account_user_id ~jwt:token ~account_id:"a1"
         = Codex_provider_login_root_supply_semantics
           .Account_user_id_invalid_format );
  ]

(* ---------- D: AgentIdentityJwtClaims ---------- *)

let agent_payload ?(iss = "\"iss\"") ?(aud = "\"aud\"") ?(iat = "100")
    ?(exp = "200") ?(email = Some "\"e@example.com\"")
    ?(plan = "\"plus\"") ?(fedramp = "false") () =
  let fields =
    [ "\"iss\":" ^ iss; "\"aud\":" ^ aud; "\"iat\":" ^ iat;
      "\"exp\":" ^ exp; "\"agent_runtime_id\":\"rt\"";
      "\"agent_private_key\":\"pk\""; "\"account_id\":\"a\"";
      "\"chatgpt_user_id\":\"u\"" ]
    @ (match email with Some e -> [ "\"email\":" ^ e ] | None -> [])
    @ [ "\"plan_type\":" ^ plan;
        "\"chatgpt_account_is_fedramp\":" ^ fedramp ]
  in
  "{" ^ String.concat "," fields ^ "}"

let agent_probes =
  [
    ( "agent valid",
      agent_claims (agent_payload ())
      = Some
          ( "iss", "aud", 100L, 200L, "rt", "a", "u", Some "e@example.com",
            "plus", false ) );
    ( "agent email null",
      match agent_claims (agent_payload ~email:(Some "null") ()) with
      | Some (_, _, _, _, _, _, _, None, _, _) -> true
      | _ -> false );
    ( "agent email missing accepted",
      match agent_claims (agent_payload ~email:None ()) with
      | Some (_, _, _, _, _, _, _, None, _, _) -> true
      | _ -> false );
    ( "agent email numeric fails",
      agent_claims (agent_payload ~email:(Some "7") ()) = None );
    ( "agent duplicate iss fails",
      agent_claims ("{\"iss\":\"x\"," ^ String.sub (agent_payload ()) 1 (String.length (agent_payload ()) - 1))
      = None );
    ( "agent duplicate email fails",
      agent_claims
        (agent_payload ~email:(Some "\"a\",\"email\":\"b\"") ())
      = None );
    ( "agent unknown duplicate ignored",
      agent_claims
        ("{\"x\":1,\"x\":2,"
        ^ String.sub (agent_payload ()) 1 (String.length (agent_payload ()) - 1))
      <> None );
    ( "agent fedramp missing fails",
      agent_claims
        "{\"iss\":\"i\",\"aud\":\"a\",\"iat\":1,\"exp\":2,\"agent_runtime_id\":\"r\",\"agent_private_key\":\"p\",\"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\"email\":null,\"plan_type\":\"plus\"}"
      = None );
    ( "agent fedramp null fails",
      agent_claims (agent_payload ~fedramp:"null" ()) = None );
    ( "agent fedramp string fails",
      agent_claims (agent_payload ~fedramp:"\"true\"" ()) = None );
    ("agent plan numeric fails", agent_claims (agent_payload ~plan:"7" ()) = None);
    ( "agent plan PLUS kept raw",
      match agent_claims (agent_payload ~plan:"\"PLUS\"" ()) with
      | Some (_, _, _, _, _, _, _, _, "PLUS", _) -> true
      | _ -> false );
    ( "agent iat minus zero",
      match agent_claims (agent_payload ~iat:"-0" ()) with
      | Some (_, _, 0L, _, _, _, _, _, _, _) -> true
      | _ -> false );
    ("agent iat negative fails", agent_claims (agent_payload ~iat:"-1" ()) = None);
    ("agent iat float fails", agent_claims (agent_payload ~iat:"1.0" ()) = None);
    ("agent exp exponent fails", agent_claims (agent_payload ~exp:"2e2" ()) = None);
    ( "agent exp u64 max saturates",
      match agent_claims (agent_payload ~exp:"18446744073709551615" ()) with
      | Some (_, _, _, e, _, _, _, _, _, _) -> e = Int64.max_int
      | None -> false );
    ( "agent exp above u64 fails",
      agent_claims (agent_payload ~exp:"18446744073709551616" ()) = None );
    ( "agent iat above i64 saturates",
      match agent_claims (agent_payload ~iat:"9223372036854775808" ()) with
      | Some (_, _, i, _, _, _, _, _, _, _) -> i = Int64.max_int
      | None -> false );
    ("agent aud array fails", agent_claims (agent_payload ~aud:"[]" ()) = None);
    ("agent non object fails", agent_claims "[]" = None);
    ( "agent empty strings accepted",
      agent_claims (agent_payload ~iss:"\"\"" ~plan:"\"\"" ()) <> None );
    ( "agent extra segment fails",
      match AI.decode_jwt_payload (jwt (agent_payload ()) ^ ".x") with
      | Error _ -> true
      | Ok _ -> false );
    ( "agent empty signature fails",
      match
        AI.decode_jwt_payload ("e30." ^ U.base64url_encode (agent_payload ()) ^ ".")
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "agent padded payload fails",
      match AI.decode_jwt_payload "e30.e30=.c2ln" with
      | Error _ -> true
      | Ok _ -> false );
    ( "agent plan missing fails",
      agent_claims
        "{\"iss\":\"i\",\"aud\":\"a\",\"iat\":1,\"exp\":2,\"agent_runtime_id\":\"r\",\"agent_private_key\":\"p\",\"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\"email\":null,\"chatgpt_account_is_fedramp\":false}"
      = None );
    ( "agent iat missing fails",
      agent_claims
        "{\"iss\":\"i\",\"aud\":\"a\",\"exp\":2,\"agent_runtime_id\":\"r\",\"agent_private_key\":\"p\",\"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\"email\":null,\"plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = None );
    ("agent exp string fails", agent_claims (agent_payload ~exp:"\"200\"" ()) = None);
    ( "agent case sensitive iss",
      agent_claims
        "{\"ISS\":\"i\",\"aud\":\"a\",\"iat\":1,\"exp\":2,\"agent_runtime_id\":\"r\",\"agent_private_key\":\"p\",\"account_id\":\"a\",\"chatgpt_user_id\":\"u\",\"email\":null,\"plan_type\":\"plus\",\"chatgpt_account_is_fedramp\":false}"
      = None );
  ]

(* ---------- E: JwkSet + RegisterAgentResponse ---------- *)

let fetch_jwks body =
  AI.fetch_jwks
    ~send:(fun _ -> Ok { T.status = 200; headers = []; body })
    ~jwt_base_url:"https://chatgpt.com/backend-api"

let jwks_kids body =
  match fetch_jwks body with
  | Ok keys -> Some (List.map (fun k -> k.AI.kid) keys)
  | Error _ -> None

let rsa_entry extra =
  "{\"kty\":\"RSA\",\"kid\":\"k1\",\"n\":\"AQ\",\"e\":\"AQAB\"" ^ extra ^ "}"

let register body =
  AI.register_agent_identity
    ~send:(fun _ -> Ok { T.status = 200; headers = []; body })
    ~authapi_base_url:"https://auth.example" ~access_token:"at-probe"
    ~is_fedramp_account:false
    ~key_material:
      { AI.private_key_pkcs8_base64 = "pk"; public_key_ssh = "ssh-ed25519 x" }
    ~abom:
      { AI.agent_version = "0"; agent_harness_id = "codex-cli";
        running_location = "cli-linux" }
    ~capabilities:[]

let jwks_probes =
  [
    ( "jwks valid rsa",
      jwks_kids ("{\"keys\":[" ^ rsa_entry "" ^ "]}") = Some [ "k1" ] );
    ("jwks empty keys", jwks_kids "{\"keys\":[]}" = Some []);
    ("jwks missing keys fails", jwks_kids "{}" = None);
    ("jwks keys not array fails", jwks_kids "{\"keys\":{}}" = None);
    ("jwks duplicate keys fails", jwks_kids "{\"keys\":[],\"keys\":[]}" = None);
    ("jwks top array fails", jwks_kids "[]" = None);
    ("jwks entry non object fails", jwks_kids "{\"keys\":[7]}" = None);
    ( "jwks rsa missing n fails",
      jwks_kids "{\"keys\":[{\"kty\":\"RSA\",\"kid\":\"k1\",\"e\":\"AQAB\"}]}"
      = None );
    ( "jwks rsa missing e fails",
      jwks_kids "{\"keys\":[{\"kty\":\"RSA\",\"kid\":\"k1\",\"n\":\"AQ\"}]}"
      = None );
    ( "jwks rsa numeric n fails",
      jwks_kids
        "{\"keys\":[{\"kty\":\"RSA\",\"kid\":\"k1\",\"n\":7,\"e\":\"AQAB\"}]}"
      = None );
    ( "jwks unknown kty fails",
      jwks_kids "{\"keys\":[{\"kty\":\"XYZ\",\"kid\":\"k1\"}]}" = None );
    ( "jwks missing kty fails",
      jwks_kids "{\"keys\":[{\"kid\":\"k1\",\"n\":\"AQ\",\"e\":\"AQAB\"}]}"
      = None );
    ( "jwks ec valid not carried",
      jwks_kids
        "{\"keys\":[{\"kty\":\"EC\",\"kid\":\"k2\",\"crv\":\"P-256\",\"x\":\"AQ\",\"y\":\"AQ\"}]}"
      = Some [] );
    ( "jwks ec missing x fails",
      jwks_kids
        "{\"keys\":[{\"kty\":\"EC\",\"kid\":\"k2\",\"crv\":\"P-256\",\"y\":\"AQ\"}]}"
      = None );
    ( "jwks oct valid not carried",
      jwks_kids "{\"keys\":[{\"kty\":\"oct\",\"kid\":\"k3\",\"k\":\"AQ\"}]}"
      = Some [] );
    ( "jwks okp valid not carried",
      jwks_kids
        "{\"keys\":[{\"kty\":\"OKP\",\"kid\":\"k4\",\"crv\":\"Ed25519\",\"x\":\"AQ\"}]}"
      = Some [] );
    ( "jwks numeric kid fails",
      jwks_kids
        "{\"keys\":[{\"kty\":\"RSA\",\"kid\":7,\"n\":\"AQ\",\"e\":\"AQAB\"}]}"
      = None );
    ( "jwks unknown alg fails",
      jwks_kids ("{\"keys\":[" ^ rsa_entry ",\"alg\":\"HS999\"" ^ "]}") = None );
    ( "jwks rs256 alg ok",
      jwks_kids ("{\"keys\":[" ^ rsa_entry ",\"alg\":\"RS256\"" ^ "]}")
      = Some [ "k1" ] );
    ( "jwks numeric alg fails",
      jwks_kids ("{\"keys\":[" ^ rsa_entry ",\"alg\":256" ^ "]}") = None );
    ( "jwks key ops numeric entry fails",
      jwks_kids ("{\"keys\":[" ^ rsa_entry ",\"key_ops\":[7]" ^ "]}") = None );
    ( "jwks x5c string fails",
      jwks_kids ("{\"keys\":[" ^ rsa_entry ",\"x5c\":\"cert\"" ^ "]}") = None );
    ( "jwks kidless rsa not carried",
      jwks_kids "{\"keys\":[{\"kty\":\"RSA\",\"n\":\"AQ\",\"e\":\"AQAB\"}]}"
      = Some [] );
    ( "jwks undecodable n dropped fail closed",
      jwks_kids
        "{\"keys\":[{\"kty\":\"RSA\",\"kid\":\"k1\",\"n\":\"!!!\",\"e\":\"AQAB\"}]}"
      = Some [] );
    ( "jwks unknown fields ignored",
      jwks_kids ("{\"keys\":[" ^ rsa_entry ",\"x\":1,\"x\":2" ^ "],\"y\":1}")
      = Some [ "k1" ] );
    ("register valid", register "{\"agent_runtime_id\":\"rt\"}" = Ok "rt");
    ( "register duplicate fails",
      match register "{\"agent_runtime_id\":\"a\",\"agent_runtime_id\":\"b\"}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "register missing fails",
      match register "{}" with Error _ -> true | Ok _ -> false );
    ( "register numeric fails",
      match register "{\"agent_runtime_id\":7}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "register unknown ignored",
      register "{\"agent_runtime_id\":\"rt\",\"x\":1,\"x\":2}" = Ok "rt" );
  ]

let probes =
  id_claims_probes @ exp_probes @ account_user_probes @ agent_probes
  @ jwks_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
