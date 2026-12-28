(* Completeness deepening round 83 (2026-12-26): workload-identity
   wire serde strictness execution本体, semantic 1:1 at 52baeae.
   Upstream shapes (workload-identity/src/exchange.rs,
   exchange/grant.rs, spiffe.rs): TokenExchangeResponse (required
   access_token / expires_in u64 / issued_token_type / token_type,
   wif_product enum with serde default, flatten metadata Value
   re-decoded as ChatgptTokenMetadata or ApiTokenMetadata),
   GrantResponse (required fields plus Option expires_at u64,
   broker/partner/chatgpt strings, scope/resource/refresh/id
   Option<IgnoredAny>, wif_product Option enum), the grant JWT
   Header / Claims derives, and the SPIFFE JwtClaims derive with
   untagged Audience.
   Earlier rounds left these decodes fail-open through the
   last-wins J.get helpers and one global duplicate list in
   decode_object: wrong-typed Option fields (claims scope /
   nbf / platform_iss, grant expires_at / broker endpoints /
   issuers) were silently masked as absent, so a scoped or
   misdirected grant still passed; a null scope/resource read as
   present while an unknown-field duplicate read as fatal;
   ASCII-only trim accepted Unicode-whitespace-only tokens,
   metadata and scopes serde-side validation rejects; the SPIFFE
   audience array accepted non-string elements beside a match.
   All fixed in Codex_workload_identity with per-shape strict
   wire field helpers.  Upstream leniency is preserved where it
   exists: unknown fields (duplicated or not) are ignored,
   Option fields may be absent or null, flatten metadata keys
   collapse last-wins through the Value map, and empty strings
   decode where only presence is checked later.
   Overlap registered only: the census workload copies of the
   exchange field lists; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge are
   untouched.  ococ overlap unchanged. *)

module W = Codex_workload_identity
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- token exchange response ---------- *)

let chatgpt_meta =
  ",\"chatgpt_account_id\":\"acct\",\"chatgpt_account_user_id\":\"au\",\
   \"scope\":\"openid\",\"user_id\":\"u1\""

let api_meta =
  ",\"api_organization_id\":\"org\",\"api_project_id\":\"proj\",\
   \"user_id\":\"u1\""

let exchange ?(access = "\"tok\"") ?(expires = "600")
    ?(issued = "\"urn:ietf:params:oauth:token-type:access_token\"")
    ?(ttype = "\"bearer\"") ?(product = "") ?(meta = chatgpt_meta) () =
  Printf.sprintf
    "{\"access_token\":%s,\"expires_in\":%s,\"issued_token_type\":%s,\
     \"token_type\":%s%s%s}"
    access expires issued ttype product meta

let token_summary text =
  match J.of_string text with
  | Error _ -> "err"
  | Ok json -> (
      match W.token_of_response json with
      | Error _ -> "err"
      | Ok token -> (
          match token.W.metadata with
          | W.Chatgpt_meta meta ->
              "chatgpt:" ^ meta.W.chatgpt_account_id ^ ":"
              ^ Option.value meta.W.chatgpt_plan_type ~default:"-"
          | W.Api_meta meta -> "api:" ^ meta.W.api_organization_id))

let token_ok text = token_summary text <> "err"

let exchange_probes =
  [
    ("exchange chatgpt bare", token_summary (exchange ()) = "chatgpt:acct:-");
    ( "exchange api product",
      token_summary (exchange ~product:",\"wif_product\":\"api\"" ~meta:api_meta ())
      = "api:org" );
    ( "exchange explicit chatgpt product",
      token_ok (exchange ~product:",\"wif_product\":\"chatgpt\"" ()) );
    ("exchange array payload rejected", not (token_ok "[1]"));
    ("exchange string payload rejected", not (token_ok "\"tok\""));
    ("exchange null payload rejected", not (token_ok "null"));
    ("exchange invalid json rejected", not (token_ok "not json"));
    ( "exchange missing access token rejected",
      not
        (token_ok
           "{\"expires_in\":600,\"issued_token_type\":\
            \"urn:ietf:params:oauth:token-type:access_token\",\
            \"token_type\":\"bearer\"}") );
    ("exchange null access token rejected", not (token_ok (exchange ~access:"null" ())));
    ("exchange numeric access token rejected", not (token_ok (exchange ~access:"7" ())));
    ("exchange empty access token rejected", not (token_ok (exchange ~access:"\"\"" ())));
    ( "exchange blank access token rejected",
      not (token_ok (exchange ~access:"\"  \"" ())) );
    ( "exchange unicode blank access token rejected",
      not (token_ok (exchange ~access:"\"\\u00a0\\u2003\"" ())) );
    ("exchange padded access token accepted", token_ok (exchange ~access:"\" tok \"" ()));
    ( "exchange duplicate access token rejected",
      not (token_ok (exchange ~meta:(",\"access_token\":\"other\"" ^ chatgpt_meta) ())) );
    ( "exchange duplicate access token same rejected",
      not (token_ok (exchange ~meta:(",\"access_token\":\"tok\"" ^ chatgpt_meta) ())) );
    ( "exchange escaped duplicate access token rejected",
      not
        (token_ok (exchange ~meta:(",\"access_toke\\u006e\":\"other\"" ^ chatgpt_meta) ())) );
    ("exchange expires 1 accepted", token_ok (exchange ~expires:"1" ()));
    ("exchange expires 3600 accepted", token_ok (exchange ~expires:"3600" ()));
    ("exchange expires 3601 rejected", not (token_ok (exchange ~expires:"3601" ())));
    ("exchange expires zero rejected", not (token_ok (exchange ~expires:"0" ())));
    ("exchange expires minus zero rejected", not (token_ok (exchange ~expires:"-0" ())));
    ("exchange expires negative rejected", not (token_ok (exchange ~expires:"-5" ())));
    ("exchange expires fraction rejected", not (token_ok (exchange ~expires:"60.0" ())));
    ("exchange expires exponent rejected", not (token_ok (exchange ~expires:"6e2" ())));
    ("exchange expires string rejected", not (token_ok (exchange ~expires:"\"600\"" ())));
    ("exchange expires null rejected", not (token_ok (exchange ~expires:"null" ())));
    ( "exchange expires u64 max rejected",
      not (token_ok (exchange ~expires:"18446744073709551615" ())) );
    ( "exchange expires above u64 rejected",
      not (token_ok (exchange ~expires:"18446744073709551616" ())) );
    ( "exchange duplicate expires rejected",
      not (token_ok (exchange ~meta:(",\"expires_in\":60" ^ chatgpt_meta) ())) );
    ( "exchange wrong issued type rejected",
      not (token_ok (exchange ~issued:"\"urn:ietf:params:oauth:token-type:wag\"" ())) );
    ( "exchange issued type case rejected",
      not
        (token_ok
           (exchange
              ~issued:"\"URN:IETF:PARAMS:OAUTH:TOKEN-TYPE:ACCESS_TOKEN\"" ())) );
    ("exchange numeric issued type rejected", not (token_ok (exchange ~issued:"1" ())));
    ( "exchange duplicate issued type rejected",
      not
        (token_ok
           (exchange
              ~meta:
                (",\"issued_token_type\":\
                  \"urn:ietf:params:oauth:token-type:access_token\""
                ^ chatgpt_meta)
              ())) );
    ("exchange bearer upper accepted", token_ok (exchange ~ttype:"\"BEARER\"" ()));
    ("exchange bearer mixed accepted", token_ok (exchange ~ttype:"\"BeArEr\"" ()));
    ("exchange bearer padded rejected", not (token_ok (exchange ~ttype:"\"bearer \"" ())));
    ("exchange token type other rejected", not (token_ok (exchange ~ttype:"\"mac\"" ())));
    ("exchange token type null rejected", not (token_ok (exchange ~ttype:"null" ())));
    ( "exchange duplicate token type rejected",
      not (token_ok (exchange ~meta:(",\"token_type\":\"bearer\"" ^ chatgpt_meta) ())) );
    ( "exchange product null rejected",
      not (token_ok (exchange ~product:",\"wif_product\":null" ())) );
    ( "exchange product capital rejected",
      not (token_ok (exchange ~product:",\"wif_product\":\"ChatGPT\"" ())) );
    ( "exchange product unknown rejected",
      not (token_ok (exchange ~product:",\"wif_product\":\"enterprise\"" ())) );
    ( "exchange product numeric rejected",
      not (token_ok (exchange ~product:",\"wif_product\":1" ())) );
    ( "exchange product duplicate rejected",
      not
        (token_ok
           (exchange
              ~product:",\"wif_product\":\"chatgpt\",\"wif_product\":\"chatgpt\""
              ())) );
    ( "exchange api product chatgpt meta rejected",
      not (token_ok (exchange ~product:",\"wif_product\":\"api\"" ())) );
    ( "exchange chatgpt product api meta rejected",
      not
        (token_ok
           (exchange ~product:",\"wif_product\":\"chatgpt\"" ~meta:api_meta ())) );
    ( "exchange unknown field ignored",
      token_ok (exchange ~meta:(chatgpt_meta ^ ",\"extra\":{\"a\":[1]}") ()) );
    ( "exchange unknown duplicate ignored",
      token_ok (exchange ~meta:(chatgpt_meta ^ ",\"extra\":1,\"extra\":2") ()) );
    ( "exchange grant field duplicate ignored",
      token_ok (exchange ~meta:(chatgpt_meta ^ ",\"iss\":\"a\",\"iss\":\"b\"") ()) );
  ]

let metadata_probes =
  [
    ( "meta missing account rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_user_id\":\"au\",\"scope\":\"openid\",\
                 \"user_id\":\"u1\""
              ())) );
    ( "meta numeric account rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":7,\"chatgpt_account_user_id\":\"au\",\
                 \"scope\":\"openid\",\"user_id\":\"u1\""
              ())) );
    ( "meta empty account rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"\",\"chatgpt_account_user_id\":\"au\",\
                 \"scope\":\"openid\",\"user_id\":\"u1\""
              ())) );
    ( "meta unicode blank account rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"\\u3000\",\
                 \"chatgpt_account_user_id\":\"au\",\"scope\":\"openid\",\
                 \"user_id\":\"u1\""
              ())) );
    ( "meta missing account user rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"acct\",\"scope\":\"openid\",\
                 \"user_id\":\"u1\""
              ())) );
    ( "meta missing scope rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"acct\",\
                 \"chatgpt_account_user_id\":\"au\",\"user_id\":\"u1\""
              ())) );
    ( "meta blank scope rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"acct\",\
                 \"chatgpt_account_user_id\":\"au\",\"scope\":\"\\u00a0\",\
                 \"user_id\":\"u1\""
              ())) );
    ( "meta array scope rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"acct\",\
                 \"chatgpt_account_user_id\":\"au\",\"scope\":[\"openid\"],\
                 \"user_id\":\"u1\""
              ())) );
    ( "meta missing user rejected",
      not
        (token_ok
           (exchange
              ~meta:
                ",\"chatgpt_account_id\":\"acct\",\
                 \"chatgpt_account_user_id\":\"au\",\"scope\":\"openid\""
              ())) );
    ( "meta plan accepted",
      token_summary (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":\"plus\"") ())
      = "chatgpt:acct:plus" );
    ( "meta plan null accepted",
      token_summary (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":null") ())
      = "chatgpt:acct:-" );
    ( "meta plan numeric rejected",
      not (token_ok (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":3") ())) );
    ( "meta plan blank rejected",
      not
        (token_ok (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":\"  \"") ())) );
    ( "meta plan unicode blank rejected",
      not
        (token_ok
           (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":\"\\u2003\"") ())) );
    ( "meta plan padded accepted",
      token_ok (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":\" plus \"") ()) );
    ( "meta duplicate scope last wins",
      token_ok (exchange ~meta:(chatgpt_meta ^ ",\"scope\":\"openid\"") ()) );
    ( "meta duplicate scope empty last rejected",
      not (token_ok (exchange ~meta:(chatgpt_meta ^ ",\"scope\":\"\"") ())) );
    ( "meta duplicate account last wins",
      token_summary (exchange ~meta:(chatgpt_meta ^ ",\"chatgpt_account_id\":\"acct2\"") ())
      = "chatgpt:acct2:-" );
    ( "meta duplicate plan null last wins",
      token_summary
        (exchange
           ~meta:(chatgpt_meta ^ ",\"chatgpt_plan_type\":\"plus\",\
                                  \"chatgpt_plan_type\":null")
           ())
      = "chatgpt:acct:-" );
    ( "meta duplicate user wrong type last rejected",
      not (token_ok (exchange ~meta:(chatgpt_meta ^ ",\"user_id\":9") ())) );
    ( "api meta missing org rejected",
      not
        (token_ok
           (exchange ~product:",\"wif_product\":\"api\""
              ~meta:",\"api_project_id\":\"proj\",\"user_id\":\"u1\"" ())) );
    ( "api meta blank project rejected",
      not
        (token_ok
           (exchange ~product:",\"wif_product\":\"api\""
              ~meta:
                ",\"api_organization_id\":\"org\",\"api_project_id\":\"\\u00a0\",\
                 \"user_id\":\"u1\""
              ())) );
    ( "api meta numeric user rejected",
      not
        (token_ok
           (exchange ~product:",\"wif_product\":\"api\""
              ~meta:
                ",\"api_organization_id\":\"org\",\"api_project_id\":\"proj\",\
                 \"user_id\":9"
              ())) );
    ( "api meta duplicate org last wins",
      token_summary
        (exchange ~product:",\"wif_product\":\"api\""
           ~meta:(api_meta ^ ",\"api_organization_id\":\"org2\"") ())
      = "api:org2" );
    ( "api meta extra chatgpt fields ignored",
      token_ok
        (exchange ~product:",\"wif_product\":\"api\""
           ~meta:(api_meta ^ ",\"chatgpt_account_id\":7") ()) );
  ]

(* ---------- grant response + JWT header/claims ---------- *)

let now = 1_000_000L

let jwt header claims =
  U.base64url_encode header ^ "." ^ U.base64url_encode claims ^ ".AA"

let good_header = "{\"typ\":\"oauth-wag+jwt\",\"alg\":\"ES256\"}"

let good_claims =
  "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\"jti\":\"j1\",\
   \"iat\":999990,\"exp\":1000050}"

let grant ?(header = good_header) ?(claims = good_claims)
    ?(issued = "\"urn:ietf:params:oauth:token-type:wag\"")
    ?(ttype = "\"N_A\"") ?(expires = "60") ?(extra = "") () =
  Printf.sprintf
    "{\"access_token\":\"%s\",\"issued_token_type\":%s,\"token_type\":%s,\
     \"expires_in\":%s%s}"
    (jwt header claims) issued ttype expires extra

let grant_summary text =
  match J.of_string text with
  | Error _ -> "err"
  | Ok json -> (
      match W.grant_response_claims ~now json with
      | Error _ -> "err"
      | Ok (_, claims) ->
          claims.W.iss ^ ":" ^ claims.W.aud ^ ":"
          ^ Option.value claims.W.scope ~default:"-"
          ^ ":"
          ^ (if claims.W.has_resource then "res" else "-")
          ^ ":"
          ^ Option.value claims.W.platform_iss ~default:"-")

let grant_ok text = grant_summary text <> "err"

let grant_probes =
  [
    ("grant bare", grant_summary (grant ()) = "platform:broker:-:-:-");
    ("grant token type lower", grant_ok (grant ~ttype:"\"n_a\"" ()));
    ("grant token type bearer rejected", not (grant_ok (grant ~ttype:"\"bearer\"" ())));
    ( "grant issued access type rejected",
      not
        (grant_ok
           (grant ~issued:"\"urn:ietf:params:oauth:token-type:access_token\"" ())) );
    ("grant expires zero rejected", not (grant_ok (grant ~expires:"0" ())));
    ("grant expires minus zero rejected", not (grant_ok (grant ~expires:"-0" ())));
    ("grant expires above ttl rejected", not (grant_ok (grant ~expires:"61" ())));
    ("grant expires fraction rejected", not (grant_ok (grant ~expires:"60.0" ())));
    ("grant expires exponent rejected", not (grant_ok (grant ~expires:"6e1" ())));
    ("grant expires string rejected", not (grant_ok (grant ~expires:"\"60\"" ())));
    ( "grant duplicate expires rejected",
      not (grant_ok (grant ~extra:",\"expires_in\":60" ())) );
    ( "grant duplicate access token rejected",
      not (grant_ok (grant ~extra:",\"access_token\":\"x.y.z\"" ())) );
    ("grant refresh present rejected", not (grant_ok (grant ~extra:",\"refresh_token\":\"r\"" ())));
    ("grant refresh numeric rejected", not (grant_ok (grant ~extra:",\"refresh_token\":1" ())));
    ("grant refresh null accepted", grant_ok (grant ~extra:",\"refresh_token\":null" ()));
    ( "grant refresh duplicate null rejected",
      not (grant_ok (grant ~extra:",\"refresh_token\":null,\"refresh_token\":null" ())) );
    ("grant id token present rejected", not (grant_ok (grant ~extra:",\"id_token\":\"i\"" ())));
    ("grant id token null accepted", grant_ok (grant ~extra:",\"id_token\":null" ()));
    ("grant expires at matching", grant_ok (grant ~extra:",\"expires_at\":1000050" ()));
    ("grant expires at absent", grant_ok (grant ()));
    ("grant expires at null", grant_ok (grant ~extra:",\"expires_at\":null" ()));
    ( "grant expires at mismatch rejected",
      not (grant_ok (grant ~extra:",\"expires_at\":1000051" ())) );
    ( "grant expires at string rejected",
      not (grant_ok (grant ~extra:",\"expires_at\":\"1000050\"" ())) );
    ( "grant expires at fraction rejected",
      not (grant_ok (grant ~extra:",\"expires_at\":1000050.0" ())) );
    ( "grant expires at negative rejected",
      not (grant_ok (grant ~extra:",\"expires_at\":-1" ())) );
    ( "grant expires at duplicate rejected",
      not
        (grant_ok (grant ~extra:",\"expires_at\":1000050,\"expires_at\":1000050" ())) );
    ( "grant broker endpoint string accepted",
      grant_ok (grant ~extra:",\"broker_token_endpoint\":\"https://broker.example\"" ()) );
    ( "grant broker endpoint numeric rejected",
      not (grant_ok (grant ~extra:",\"broker_token_endpoint\":7" ())) );
    ( "grant broker endpoint null accepted",
      grant_ok (grant ~extra:",\"broker_token_endpoint\":null" ()) );
    ( "grant broker issuer numeric rejected",
      not (grant_ok (grant ~extra:",\"broker_issuer\":7" ())) );
    ( "grant partner issuer numeric rejected",
      not (grant_ok (grant ~extra:",\"partner_issuer\":false" ())) );
    ( "grant chatgpt account numeric rejected",
      not (grant_ok (grant ~extra:",\"chatgpt_account_id\":7" ())) );
    ( "grant broker issuer duplicate rejected",
      not
        (grant_ok (grant ~extra:",\"broker_issuer\":\"broker\",\"broker_issuer\":\"broker\"" ())) );
    ("grant scope string carried", grant_ok (grant ~extra:",\"scope\":\"openid\"" ()));
    ("grant scope numeric carried", grant_ok (grant ~extra:",\"scope\":7" ()));
    ("grant scope null absent", grant_ok (grant ~extra:",\"scope\":null" ()));
    ( "grant scope duplicate rejected",
      not (grant_ok (grant ~extra:",\"scope\":null,\"scope\":null" ())) );
    ("grant resource object carried", grant_ok (grant ~extra:",\"resource\":{}" ()));
    ("grant resource null absent", grant_ok (grant ~extra:",\"resource\":null" ()));
    ( "grant product chatgpt accepted",
      grant_ok (grant ~extra:",\"wif_product\":\"chatgpt\"" ()) );
    ("grant product api accepted", grant_ok (grant ~extra:",\"wif_product\":\"api\"" ()));
    ("grant product null accepted", grant_ok (grant ~extra:",\"wif_product\":null" ()));
    ( "grant product unknown rejected",
      not (grant_ok (grant ~extra:",\"wif_product\":\"enterprise\"" ())) );
    ( "grant product numeric rejected",
      not (grant_ok (grant ~extra:",\"wif_product\":1" ())) );
    ( "grant product duplicate rejected",
      not
        (grant_ok (grant ~extra:",\"wif_product\":\"chatgpt\",\"wif_product\":\"api\"" ())) );
    ("grant unknown duplicate ignored", grant_ok (grant ~extra:",\"extra\":1,\"extra\":2" ()));
    ( "grant claims field duplicate ignored",
      grant_ok (grant ~extra:",\"iss\":\"a\",\"iss\":\"b\"" ()) );
    ("grant non-object rejected", not (grant_ok "[1]"));
    ("grant invalid json rejected", not (grant_ok "not json"));
  ]

let claims_with extra =
  "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\"jti\":\"j1\",\
   \"iat\":999990,\"exp\":1000050" ^ extra ^ "}"

let header_claims_probes =
  [
    ( "header typ upper accepted",
      grant_ok (grant ~header:"{\"typ\":\"OAUTH-WAG+JWT\",\"alg\":\"RS256\"}" ()) );
    ( "header typ application accepted",
      grant_ok
        (grant ~header:"{\"typ\":\"application/oauth-wag+jwt\",\"alg\":\"PS256\"}" ()) );
    ( "header typ jwt rejected",
      not (grant_ok (grant ~header:"{\"typ\":\"jwt\",\"alg\":\"ES256\"}" ())) );
    ( "header alg hs rejected",
      not (grant_ok (grant ~header:"{\"typ\":\"oauth-wag+jwt\",\"alg\":\"HS256\"}" ())) );
    ( "header alg lower rejected",
      not (grant_ok (grant ~header:"{\"typ\":\"oauth-wag+jwt\",\"alg\":\"es256\"}" ())) );
    ( "header missing typ rejected",
      not (grant_ok (grant ~header:"{\"alg\":\"ES256\"}" ())) );
    ( "header numeric alg rejected",
      not (grant_ok (grant ~header:"{\"typ\":\"oauth-wag+jwt\",\"alg\":256}" ())) );
    ( "header duplicate typ rejected",
      not
        (grant_ok
           (grant
              ~header:
                "{\"typ\":\"oauth-wag+jwt\",\"typ\":\"oauth-wag+jwt\",\
                 \"alg\":\"ES256\"}"
              ())) );
    ( "header unknown duplicate ignored",
      grant_ok
        (grant
           ~header:
             "{\"typ\":\"oauth-wag+jwt\",\"alg\":\"ES256\",\"kid\":\"a\",\
              \"kid\":\"b\"}"
           ()) );
    ("header array rejected", not (grant_ok (grant ~header:"[1]" ())));
    ( "claims missing iss rejected",
      not
        (grant_ok
           (grant
              ~claims:
                "{\"sub\":\"s1\",\"aud\":\"broker\",\"jti\":\"j1\",\
                 \"iat\":999990,\"exp\":1000050}"
              ())) );
    ( "claims empty iss rejected",
      not (grant_ok (grant ~claims:(claims_with "" |> fun _ ->
        "{\"iss\":\"\",\"sub\":\"s1\",\"aud\":\"broker\",\"jti\":\"j1\",\
         \"iat\":999990,\"exp\":1000050}") ())) );
    ( "claims numeric sub rejected",
      not
        (grant_ok
           (grant
              ~claims:
                "{\"iss\":\"platform\",\"sub\":7,\"aud\":\"broker\",\
                 \"jti\":\"j1\",\"iat\":999990,\"exp\":1000050}"
              ())) );
    ( "claims duplicate iss rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"iss\":\"platform\"") ())) );
    ( "claims unknown duplicate ignored",
      grant_ok (grant ~claims:(claims_with ",\"extra\":1,\"extra\":2") ()) );
    ( "claims scope carried",
      grant_summary (grant ~claims:(claims_with ",\"scope\":\"openid\"") ())
      = "platform:broker:openid:-:-" );
    ( "claims scope numeric rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"scope\":7") ())) );
    ( "claims scope array rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"scope\":[\"openid\"]") ())) );
    ( "claims scope null absent",
      grant_summary (grant ~claims:(claims_with ",\"scope\":null") ())
      = "platform:broker:-:-:-" );
    ( "claims scope blank rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"scope\":\"  \"") ())) );
    ( "claims scope unicode blank rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"scope\":\"\\u00a0\"") ())) );
    ( "claims scope padded accepted",
      grant_ok (grant ~claims:(claims_with ",\"scope\":\" openid \"") ()) );
    ( "claims resource present",
      grant_summary (grant ~claims:(claims_with ",\"resource\":\"r\"") ())
      = "platform:broker:-:res:-" );
    ( "claims resource null absent",
      grant_summary (grant ~claims:(claims_with ",\"resource\":null") ())
      = "platform:broker:-:-:-" );
    ( "claims nbf past accepted",
      grant_ok (grant ~claims:(claims_with ",\"nbf\":999999") ()) );
    ( "claims nbf now accepted",
      grant_ok (grant ~claims:(claims_with ",\"nbf\":1000000") ()) );
    ( "claims nbf future rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"nbf\":1000001") ())) );
    ( "claims nbf string rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"nbf\":\"999999\"") ())) );
    ( "claims nbf fraction rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"nbf\":999999.0") ())) );
    ( "claims nbf negative rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"nbf\":-1") ())) );
    ( "claims nbf null absent",
      grant_ok (grant ~claims:(claims_with ",\"nbf\":null") ()) );
    ( "claims platform iss carried",
      grant_summary (grant ~claims:(claims_with ",\"platform_iss\":\"platform\"") ())
      = "platform:broker:-:-:platform" );
    ( "claims platform iss numeric rejected",
      not (grant_ok (grant ~claims:(claims_with ",\"platform_iss\":7") ())) );
    ( "claims platform iss null absent",
      grant_ok (grant ~claims:(claims_with ",\"platform_iss\":null") ()) );
    ( "claims iat lead five accepted",
      grant_ok
        (grant
           ~claims:
             "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\
              \"jti\":\"j1\",\"iat\":1000005,\"exp\":1000065}"
           ()) );
    ( "claims iat lead six rejected",
      not
        (grant_ok
           (grant
              ~claims:
                "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\
                 \"jti\":\"j1\",\"iat\":1000006,\"exp\":1000066}"
              ())) );
    ( "claims exp now rejected",
      not
        (grant_ok
           (grant ~expires:"10"
              ~claims:
                "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\
                 \"jti\":\"j1\",\"iat\":999990,\"exp\":1000000}"
              ())) );
    ( "claims ttl above sixty rejected",
      not
        (grant_ok
           (grant
              ~claims:
                "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\
                 \"jti\":\"j1\",\"iat\":999990,\"exp\":1000051}"
              ())) );
    ( "claims iat fraction rejected",
      not
        (grant_ok
           (grant
              ~claims:
                "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\
                 \"jti\":\"j1\",\"iat\":999990.0,\"exp\":1000050}"
              ())) );
    ( "claims exp exponent rejected",
      not
        (grant_ok
           (grant
              ~claims:
                "{\"iss\":\"platform\",\"sub\":\"s1\",\"aud\":\"broker\",\
                 \"jti\":\"j1\",\"iat\":999990,\"exp\":1.00005e6}"
              ())) );
    ("claims array rejected", not (grant_ok (grant ~claims:"[1]" ())));
  ]

(* ---------- SPIFFE selection claims + grant journey ---------- *)

let spiffe_summary claims =
  match
    W.spiffe_api_create ~endpoint:"unix:/tmp/spiffe.sock" ~audience:"aud1"
      ~spiffe_id:None
  with
  | Error _ -> "err"
  | Ok api -> (
      let assertion = "e30." ^ U.base64url_encode claims ^ ".AA" in
      match W.select_spiffe_assertion api [ assertion ] with
      | Ok _ -> "ok"
      | Error _ -> "err")

let spiffe_probes =
  [
    ( "spiffe aud string",
      spiffe_summary "{\"sub\":\"spiffe://example.org/workload\",\"aud\":\"aud1\"}"
      = "ok" );
    ( "spiffe aud array",
      spiffe_summary
        "{\"sub\":\"spiffe://example.org/workload\",\"aud\":[\"other\",\"aud1\"]}"
      = "ok" );
    ( "spiffe aud array numeric element rejected",
      spiffe_summary
        "{\"sub\":\"spiffe://example.org/workload\",\"aud\":[\"aud1\",7]}"
      = "err" );
    ( "spiffe aud numeric rejected",
      spiffe_summary "{\"sub\":\"spiffe://example.org/workload\",\"aud\":7}" = "err" );
    ( "spiffe aud mismatch rejected",
      spiffe_summary "{\"sub\":\"spiffe://example.org/workload\",\"aud\":\"other\"}"
      = "err" );
    ( "spiffe missing sub rejected",
      spiffe_summary "{\"aud\":\"aud1\"}" = "err" );
    ( "spiffe missing aud rejected",
      spiffe_summary "{\"sub\":\"spiffe://example.org/workload\"}" = "err" );
    ( "spiffe duplicate sub rejected",
      spiffe_summary
        "{\"sub\":\"spiffe://example.org/workload\",\
         \"sub\":\"spiffe://example.org/workload\",\"aud\":\"aud1\"}"
      = "err" );
    ( "spiffe duplicate aud rejected",
      spiffe_summary
        "{\"sub\":\"spiffe://example.org/workload\",\"aud\":\"aud1\",\
         \"aud\":\"aud1\"}"
      = "err" );
    ( "spiffe unknown duplicate ignored",
      spiffe_summary
        "{\"sub\":\"spiffe://example.org/workload\",\"aud\":\"aud1\",\
         \"exp\":1,\"exp\":2}"
      = "ok" );
    ("spiffe non-object rejected", spiffe_summary "[1]" = "err");
    ( "spiffe invalid id rejected",
      spiffe_summary "{\"sub\":\"https://example.org\",\"aud\":\"aud1\"}" = "err" );
    ( "spiffe unicode blank audience rejected",
      match
        W.spiffe_api_create ~endpoint:"unix:/tmp/spiffe.sock"
          ~audience:"\xc2\xa0" ~spiffe_id:None
      with
      | Error _ -> true
      | Ok _ -> false );
  ]

let grant_journey first_extra second_claims_extra =
  let path, oc = Filename.open_temp_file "occx-wif" ".jwt" in
  output_string oc "assertion";
  close_out oc;
  let cleanup result =
    (try Sys.remove path with _ -> ());
    result
  in
  match
    W.config_create ~federation_rule_id:"rule"
      ~assertion_source:(W.File path) ~workload_identity_context:None
  with
  | Error _ -> cleanup "err"
  | Ok config ->
      let now_s = Int64.of_float (Unix.gettimeofday ()) in
      let iat = Int64.sub now_s 10L and exp = Int64.add now_s 50L in
      let claims iss aud jti extra =
        Printf.sprintf
          "{\"iss\":\"%s\",\"sub\":\"s1\",\"aud\":\"%s\",\"jti\":\"%s\",\
           \"iat\":%Ld,\"exp\":%Ld%s}"
          iss aud jti iat exp extra
      in
      let first =
        Printf.sprintf
          "{\"access_token\":\"%s\",\"issued_token_type\":\
           \"urn:ietf:params:oauth:token-type:wag\",\"token_type\":\"N_A\",\
           \"expires_in\":60,\"expires_at\":%Ld,\
           \"chatgpt_account_id\":\"ws1\",\"wif_product\":\"chatgpt\"%s}"
          (jwt good_header (claims "https://platform.example" "https://broker.example" "j1" ""))
          exp first_extra
      in
      let second =
        Printf.sprintf
          "{\"access_token\":\"%s\",\"issued_token_type\":\
           \"urn:ietf:params:oauth:token-type:wag\",\"token_type\":\"N_A\",\
           \"expires_in\":60}"
          (jwt good_header
             (claims "https://broker.example" "https://partner.example" "j2"
                (",\"platform_iss\":\"https://platform.example\""
                ^ second_claims_extra)))
      in
      let send (req : T.http_request) =
        Ok
          {
            T.status = 200;
            headers = [];
            body =
              (if req.T.url = "https://broker.example/token" then second
               else first);
          }
      in
      let route : W.grant_route =
        {
          federation_rule_id = "rule";
          workspace_id = "ws1";
          wif_token_endpoint = "https://wif.example/token";
          platform_issuer = "https://platform.example";
          broker_issuer = "https://broker.example";
          broker_token_endpoint = "https://broker.example/token";
          partner_issuer = "https://partner.example";
        }
      in
      cleanup
        (match
           W.workload_grant ~send ~config
             ~token_url:"https://wif.example/token" route
         with
        | Ok _ -> "ok"
        | Error _ -> "err")

let journey_probes =
  [
    ("journey grant bare", grant_journey "" "" = "ok");
    ("journey grant null scope", grant_journey ",\"scope\":null" "" = "ok");
    ("journey grant scoped rejected", grant_journey ",\"scope\":\"openid\"" "" = "err");
    ( "journey grant broker endpoint numeric rejected",
      grant_journey ",\"broker_token_endpoint\":7" "" = "err" );
    ( "journey grant broker issuer numeric rejected",
      grant_journey ",\"broker_issuer\":7" "" = "err" );
    ( "journey grant partner issuer numeric rejected",
      grant_journey ",\"partner_issuer\":7" "" = "err" );
    ( "journey second scope numeric rejected",
      grant_journey "" ",\"scope\":7" = "err" );
    ( "journey second scope unicode blank rejected",
      grant_journey "" ",\"scope\":\"\\u00a0\"" = "err" );
  ]

let probes =
  exchange_probes @ metadata_probes @ grant_probes @ header_claims_probes
  @ spiffe_probes @ journey_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
