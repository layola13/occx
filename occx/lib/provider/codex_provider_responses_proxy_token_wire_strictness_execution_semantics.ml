(* Completeness deepening round 84 (2026-12-26): responses-api-proxy
   token wire serde strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shapes (responses-api-proxy/src/auth.rs,
   github_oidc.rs): GithubResponse { value: Zeroizing<String> },
   ExchangeResponse { access_token, token_type, issued_token_type,
   expires_in: u64, expires_at: u64 }, both plain Deserialize
   derives read through read_response (success status only, body
   bounded at 64KiB, error body never exposed), then the exchange
   journey checks token_type eq_ignore_ascii_case "bearer", the
   exact issued_token_type URN, expires_in <= 3600, the RFC6750
   bearer alphabet, and UNIX_EPOCH.checked_add(expires_at) against
   the relative TTL.
   Earlier rounds left the production decode fail-open through
   last-wins J.get helpers: a duplicated value/access_token/
   token_type/expires_in picked the later spelling, so a second
   token, a bearer flip or a longer lifetime smuggled past the
   first; expires_in/expires_at read through OCaml int64 spelling,
   so above-int64 values read as invalid instead of the upstream
   lifetime/expired arms and a huge expires_at could float-cap
   into a live deadline.  The census copy in
   Codex_provider_proxy_secrets_execution_semantics was strict in
   the opposite direction (any duplicate, unknown included, was
   fatal; "-0" and above-int64 u64 spellings failed).  Both now
   follow the derive: duplicated known fields fail (escaped
   spelling included), unknown fields duplicated or not are
   ignored, u64 fields read through Number::as_u64, the lifetime
   compare is unsigned, and an expires_at beyond the system-time
   range is the expired arm.  Upstream leniency preserved: empty
   GitHub value decodes (the subject bound rejects it later),
   token_type case folds, unknown members ride along.
   Overlap registered only: the census proxy/secrets copy above;
   nothing replaced.  DEMO web_search/default tool supply and the
   permissions bridge untouched.  ococ overlap unchanged. *)

module RP = Codex_responses_proxy
module PS = Codex_provider_proxy_secrets_execution_semantics
module T = Codex_transport
module J = Codex_json

let resp ?(status = 200) body = { T.status; headers = []; body }

let oidc : RP.github_oidc =
  { RP.request_url = "https://token.actions.example/oidc?audience=api";
    request_auth = "Bearer request-token" }

let github ?status body =
  match RP.github_subject_token ~send:(fun _ -> Ok (resp ?status body)) oidc with
  | Ok value -> "ok:" ^ value
  | Error e -> e

let github_invalid = "GitHub OIDC returned an invalid token response"

let future seconds =
  string_of_int (int_of_float (Unix.gettimeofday ()) + seconds)

let exchange_body ?(access = "\"tok.en-1_~+/=\"") ?(ttype = "\"bearer\"")
    ?(issued = "\"urn:ietf:params:oauth:token-type:access_token\"")
    ?(expires_in = "600") ?expires_at ?(extra = "") () =
  let expires_at =
    match expires_at with Some value -> value | None -> future 3600
  in
  Printf.sprintf
    "{\"access_token\":%s,\"token_type\":%s,\"issued_token_type\":%s,\
     \"expires_in\":%s,\"expires_at\":%s%s}"
    access ttype issued expires_in expires_at extra

let state () : RP.federated_state =
  { RP.provider = "prov"; service_account = "sa"; cached = None;
    renewal_failure = None }

let exchange ?status ?(subject = Ok "subject.jwt") body =
  match
    RP.federated_exchange
      ~send:(fun _ -> Ok (resp ?status body))
      ~subject_token:(fun () -> subject) (state ())
  with
  | Ok cached -> "ok:" ^ cached.RP.header.RP.value
  | Error e -> e

let exchange_ok body = exchange body = "ok:Bearer tok.en-1_~+/="
let invalid = "OpenAI workload identity returned an invalid token response"
let unsupported = "OpenAI returned an unsupported workload identity token type"
let lifetime = "OpenAI returned an invalid token lifetime"
let expired = "OpenAI returned an expired workload identity token"
let bearer_invalid = "invalid workload identity bearer token"

(* ---------- GithubResponse ---------- *)

let padded_github total =
  let prefix = "{\"value\":\"x\",\"pad\":\"" in
  let suffix = "\"}" in
  prefix
  ^ String.make (total - String.length prefix - String.length suffix) 'p'
  ^ suffix

let github_probes =
  [
    ("github bare", github "{\"value\":\"jwt.1\"}" = "ok:jwt.1");
    ("github empty value decodes", github "{\"value\":\"\"}" = "ok:");
    ( "github unicode value",
      github "{\"value\":\"\\u00e9\\u4e2d\"}" = "ok:\xc3\xa9\xe4\xb8\xad" );
    ( "github escaped value verbatim",
      github "{\"value\":\"a\\nb c\"}" = "ok:a\nb c" );
    ( "github unknown field ignored",
      github "{\"value\":\"v\",\"count\":7}" = "ok:v" );
    ( "github unknown duplicate ignored",
      github "{\"value\":\"v\",\"count\":7,\"count\":8}" = "ok:v" );
    ( "github unknown nested ignored",
      github "{\"value\":\"v\",\"meta\":{\"value\":\"inner\"}}" = "ok:v" );
    ( "github duplicate value rejected",
      github "{\"value\":\"first\",\"value\":\"second\"}" = github_invalid );
    ( "github duplicate value same rejected",
      github "{\"value\":\"v\",\"value\":\"v\"}" = github_invalid );
    ( "github escaped duplicate value rejected",
      github "{\"value\":\"first\",\"valu\\u0065\":\"second\"}"
      = github_invalid );
    ("github missing value rejected", github "{}" = github_invalid);
    ( "github null value rejected",
      github "{\"value\":null}" = github_invalid );
    ( "github numeric value rejected",
      github "{\"value\":7}" = github_invalid );
    ( "github bool value rejected",
      github "{\"value\":true}" = github_invalid );
    ( "github object value rejected",
      github "{\"value\":{}}" = github_invalid );
    ( "github array value rejected",
      github "{\"value\":[]}" = github_invalid );
    ( "github case sensitive field",
      github "{\"Value\":\"v\"}" = github_invalid );
    ( "github trailing rejected",
      github "{\"value\":\"v\"} {\"value\":\"w\"}" = github_invalid );
    ( "github leading whitespace ok",
      github "  {\"value\":\"v\"}\n" = "ok:v" );
    ("github array payload rejected", github "[\"v\"]" = github_invalid);
    ("github string payload rejected", github "\"v\"" = github_invalid);
    ("github number payload rejected", github "7" = github_invalid);
    ("github null payload rejected", github "null" = github_invalid);
    ("github bool payload rejected", github "true" = github_invalid);
    ("github invalid json rejected", github "not json" = github_invalid);
    ("github empty body rejected", github "" = github_invalid);
    ( "github status 201 ok",
      github ~status:201 "{\"value\":\"v\"}" = "ok:v" );
    ( "github status 204 body still read",
      github ~status:204 "{\"value\":\"v\"}" = "ok:v" );
    ( "github status 299 ok",
      github ~status:299 "{\"value\":\"v\"}" = "ok:v" );
    ( "github status 199 rejected",
      github ~status:199 "{\"value\":\"v\"}"
      = "GitHub OIDC token request rejected (HTTP 199)" );
    ( "github status 300 rejected",
      github ~status:300 "{\"value\":\"v\"}"
      = "GitHub OIDC token request rejected (HTTP 300)" );
    ( "github status 401 body unexposed",
      github ~status:401 "{\"value\":\"secret\"}"
      = "GitHub OIDC token request rejected (HTTP 401)" );
    ( "github status 500 rejected",
      github ~status:500 "boom"
      = "GitHub OIDC token request rejected (HTTP 500)" );
    ( "github body at limit ok",
      github (padded_github (64 * 1024)) = "ok:x" );
    ( "github body over limit rejected",
      github (padded_github ((64 * 1024) + 1))
      = "GitHub OIDC returned an oversized token response" );
    ( "github nested duplicate unknown ignored",
      github "{\"value\":\"v\",\"meta\":{\"x\":1,\"x\":2}}" = "ok:v" );
    ( "github status 100 rejected",
      github ~status:100 "{\"value\":\"v\"}"
      = "GitHub OIDC token request rejected (HTTP 100)" );
    ( "github transport error",
      (match
         RP.github_subject_token ~send:(fun _ -> Error "down") oidc
       with
       | Error e -> e = "GitHub OIDC token request failed"
       | Ok _ -> false) );
    ( "github request shape",
      let seen = ref None in
      let _ =
        RP.github_subject_token
          ~send:(fun req ->
            seen := Some req;
            Ok (resp "{\"value\":\"v\"}"))
          oidc
      in
      match !seen with
      | Some req ->
          req.T.meth = "GET"
          && req.T.url = oidc.RP.request_url
          && req.T.headers = [ ("authorization", "Bearer request-token") ]
          && req.T.body = None
      | None -> false );
  ]

(* ---------- ExchangeResponse decode ---------- *)

let exchange_decode_probes =
  [
    ("exchange bare", exchange_ok (exchange_body ()));
    ( "exchange token type upper",
      exchange_ok (exchange_body ~ttype:"\"BEARER\"" ()) );
    ( "exchange token type mixed",
      exchange_ok (exchange_body ~ttype:"\"BeArEr\"" ()) );
    ( "exchange token type padded rejected",
      exchange (exchange_body ~ttype:"\"bearer \"" ()) = unsupported );
    ( "exchange token type basic rejected",
      exchange (exchange_body ~ttype:"\"basic\"" ()) = unsupported );
    ( "exchange token type empty rejected",
      exchange (exchange_body ~ttype:"\"\"" ()) = unsupported );
    ( "exchange issued case rejected",
      exchange
        (exchange_body
           ~issued:"\"URN:ietf:params:oauth:token-type:access_token\"" ())
      = unsupported );
    ( "exchange issued trailing rejected",
      exchange
        (exchange_body
           ~issued:"\"urn:ietf:params:oauth:token-type:access_token \"" ())
      = unsupported );
    ( "exchange issued jwt rejected",
      exchange
        (exchange_body ~issued:"\"urn:ietf:params:oauth:token-type:jwt\"" ())
      = unsupported );
    ( "exchange unknown field ignored",
      exchange_ok (exchange_body ~extra:",\"scope\":\"openid\"" ()) );
    ( "exchange unknown duplicate ignored",
      exchange_ok (exchange_body ~extra:",\"scope\":\"a\",\"scope\":\"b\"" ()) );
    ( "exchange duplicate access rejected",
      exchange (exchange_body ~extra:",\"access_token\":\"other\"" ())
      = invalid );
    ( "exchange duplicate access same rejected",
      exchange (exchange_body ~extra:",\"access_token\":\"tok.en-1_~+/=\"" ())
      = invalid );
    ( "exchange escaped duplicate access rejected",
      exchange (exchange_body ~extra:",\"access_toke\\u006e\":\"other\"" ())
      = invalid );
    ( "exchange duplicate token type flip rejected",
      exchange
        (exchange_body ~ttype:"\"basic\"" ~extra:",\"token_type\":\"bearer\""
           ())
      = invalid );
    ( "exchange duplicate issued rejected",
      exchange
        (exchange_body
           ~extra:
             ",\"issued_token_type\":\
              \"urn:ietf:params:oauth:token-type:access_token\""
           ())
      = invalid );
    ( "exchange duplicate expires in rejected",
      exchange (exchange_body ~extra:",\"expires_in\":3600" ()) = invalid );
    ( "exchange duplicate expires at rejected",
      exchange
        (exchange_body ~extra:(",\"expires_at\":" ^ future 7200) ())
      = invalid );
    ( "exchange missing access rejected",
      exchange
        "{\"token_type\":\"bearer\",\"issued_token_type\":\
         \"urn:ietf:params:oauth:token-type:access_token\",\
         \"expires_in\":600,\"expires_at\":9999999999}"
      = invalid );
    ( "exchange missing token type rejected",
      exchange
        "{\"access_token\":\"tok\",\"issued_token_type\":\
         \"urn:ietf:params:oauth:token-type:access_token\",\
         \"expires_in\":600,\"expires_at\":9999999999}"
      = invalid );
    ( "exchange missing issued rejected",
      exchange
        "{\"access_token\":\"tok\",\"token_type\":\"bearer\",\
         \"expires_in\":600,\"expires_at\":9999999999}"
      = invalid );
    ( "exchange missing expires in rejected",
      exchange
        "{\"access_token\":\"tok\",\"token_type\":\"bearer\",\
         \"issued_token_type\":\
         \"urn:ietf:params:oauth:token-type:access_token\",\
         \"expires_at\":9999999999}"
      = invalid );
    ( "exchange missing expires at rejected",
      exchange
        "{\"access_token\":\"tok\",\"token_type\":\"bearer\",\
         \"issued_token_type\":\
         \"urn:ietf:params:oauth:token-type:access_token\",\
         \"expires_in\":600}"
      = invalid );
    ( "exchange null access rejected",
      exchange (exchange_body ~access:"null" ()) = invalid );
    ( "exchange null token type rejected",
      exchange (exchange_body ~ttype:"null" ()) = invalid );
    ( "exchange null issued rejected",
      exchange (exchange_body ~issued:"null" ()) = invalid );
    ( "exchange null expires in rejected",
      exchange (exchange_body ~expires_in:"null" ()) = invalid );
    ( "exchange null expires at rejected",
      exchange (exchange_body ~expires_at:"null" ()) = invalid );
    ( "exchange numeric access rejected",
      exchange (exchange_body ~access:"7" ()) = invalid );
    ( "exchange bool token type rejected",
      exchange (exchange_body ~ttype:"true" ()) = invalid );
    ( "exchange object issued rejected",
      exchange (exchange_body ~issued:"{}" ()) = invalid );
    ( "exchange array payload rejected", exchange "[1]" = invalid );
    ( "exchange string payload rejected", exchange "\"tok\"" = invalid );
    ( "exchange null payload rejected", exchange "null" = invalid );
    ( "exchange invalid json rejected", exchange "not json" = invalid );
    ( "exchange trailing rejected",
      exchange (exchange_body () ^ " {}") = invalid );
    ( "exchange case sensitive fields",
      exchange
        "{\"Access_Token\":\"tok\",\"token_type\":\"bearer\",\
         \"issued_token_type\":\
         \"urn:ietf:params:oauth:token-type:access_token\",\
         \"expires_in\":600,\"expires_at\":9999999999}"
      = invalid );
  ]

(* ---------- expires_in / expires_at u64 arms ---------- *)

let exchange_expiry_probes =
  [
    ("expires in 1 ok", exchange_ok (exchange_body ~expires_in:"1" ()));
    ("expires in 3600 ok", exchange_ok (exchange_body ~expires_in:"3600" ()));
    ( "expires in 3601 lifetime",
      exchange (exchange_body ~expires_in:"3601" ()) = lifetime );
    ( "expires in zero expired",
      exchange (exchange_body ~expires_in:"0" ()) = expired );
    ( "expires in minus zero expired",
      exchange (exchange_body ~expires_in:"-0" ()) = expired );
    ( "expires in negative invalid",
      exchange (exchange_body ~expires_in:"-5" ()) = invalid );
    ( "expires in fraction invalid",
      exchange (exchange_body ~expires_in:"600.0" ()) = invalid );
    ( "expires in exponent invalid",
      exchange (exchange_body ~expires_in:"6e2" ()) = invalid );
    ( "expires in string invalid",
      exchange (exchange_body ~expires_in:"\"600\"" ()) = invalid );
    ( "expires in leading zero invalid",
      exchange (exchange_body ~expires_in:"0600" ()) = invalid );
    ( "expires in i64 max lifetime",
      exchange (exchange_body ~expires_in:"9223372036854775807" ())
      = lifetime );
    ( "expires in above i64 lifetime",
      exchange (exchange_body ~expires_in:"9223372036854775808" ())
      = lifetime );
    ( "expires in u64 max lifetime",
      exchange (exchange_body ~expires_in:"18446744073709551615" ())
      = lifetime );
    ( "expires in above u64 invalid",
      exchange (exchange_body ~expires_in:"18446744073709551616" ())
      = invalid );
    ( "expires at past expired",
      exchange (exchange_body ~expires_at:(future (-60)) ()) = expired );
    ( "expires at epoch expired",
      exchange (exchange_body ~expires_at:"0" ()) = expired );
    ( "expires at minus zero expired",
      exchange (exchange_body ~expires_at:"-0" ()) = expired );
    ( "expires at negative invalid",
      exchange (exchange_body ~expires_at:"-5" ()) = invalid );
    ( "expires at fraction invalid",
      exchange (exchange_body ~expires_at:"9999999999.0" ()) = invalid );
    ( "expires at exponent invalid",
      exchange (exchange_body ~expires_at:"1e10" ()) = invalid );
    ( "expires at string invalid",
      exchange (exchange_body ~expires_at:"\"9999999999\"" ()) = invalid );
    ( "expires at i64 max capped ok",
      exchange_ok (exchange_body ~expires_at:"9223372036854775807" ()) );
    ( "expires at above i64 expired",
      exchange (exchange_body ~expires_at:"9223372036854775808" ())
      = expired );
    ( "expires at u64 max expired",
      exchange (exchange_body ~expires_at:"18446744073709551615" ())
      = expired );
    ( "expires at above u64 invalid",
      exchange (exchange_body ~expires_at:"18446744073709551616" ())
      = invalid );
    ( "expires at sooner caps deadline",
      match
        RP.federated_exchange
          ~send:(fun _ -> Ok (resp (exchange_body ~expires_at:(future 60) ())))
          ~subject_token:(fun () -> Ok "subject.jwt") (state ())
      with
      | Ok cached ->
          let now = Unix.gettimeofday () in
          cached.RP.expires_at -. now > 50.0
          && cached.RP.expires_at -. now < 61.0
          && cached.RP.renew_at < cached.RP.expires_at
      | Error _ -> false );
    ( "relative ttl caps deadline and skew",
      match
        RP.federated_exchange
          ~send:(fun _ -> Ok (resp (exchange_body ())))
          ~subject_token:(fun () -> Ok "subject.jwt") (state ())
      with
      | Ok cached ->
          let now = Unix.gettimeofday () in
          cached.RP.expires_at -. now > 590.0
          && cached.RP.expires_at -. now < 601.0
          && cached.RP.renew_at -. now > 530.0
          && cached.RP.renew_at -. now < 545.0
      | Error _ -> false );
  ]

(* ---------- bearer alphabet / subject / transport arms ---------- *)

let exchange_journey_probes =
  [
    ( "access empty bearer rejected",
      exchange (exchange_body ~access:"\"\"" ()) = bearer_invalid );
    ( "access space bearer rejected",
      exchange (exchange_body ~access:"\"a b\"" ()) = bearer_invalid );
    ( "access newline bearer rejected",
      exchange (exchange_body ~access:"\"a\\nb\"" ()) = bearer_invalid );
    ( "access colon bearer rejected",
      exchange (exchange_body ~access:"\"a:b\"" ()) = bearer_invalid );
    ( "access unicode bearer rejected",
      exchange (exchange_body ~access:"\"\\u00e9\"" ()) = bearer_invalid );
    ( "access alphabet ok",
      exchange (exchange_body ~access:"\"AZaz09-._~+/=\"" ())
      = "ok:Bearer AZaz09-._~+/=" );
    ( "access at limit ok",
      let token = String.make (16 * 1024) 'a' in
      exchange (exchange_body ~access:("\"" ^ token ^ "\"") ())
      = "ok:Bearer " ^ token );
    ( "access over limit bearer rejected",
      let token = String.make ((16 * 1024) + 1) 'a' in
      exchange (exchange_body ~access:("\"" ^ token ^ "\"") ())
      = bearer_invalid );
    ( "exchange bool expires in rejected",
      exchange (exchange_body ~expires_in:"true" ()) = invalid );
    ( "exchange bool expires at rejected",
      exchange (exchange_body ~expires_at:"false" ()) = invalid );
    ( "exchange issued empty rejected",
      exchange (exchange_body ~issued:"\"\"" ()) = unsupported );
    ( "exchange token type unicode lookalike rejected",
      exchange (exchange_body ~ttype:"\"bearer\\u00a0\"" ()) = unsupported );
    ( "access tab bearer rejected",
      exchange (exchange_body ~access:"\"a\\tb\"" ()) = bearer_invalid );
    ( "subject at limit ok",
      exchange ~subject:(Ok (String.make (16 * 1024) 's')) (exchange_body ())
      = "ok:Bearer tok.en-1_~+/=" );
    ( "subject empty rejected",
      exchange ~subject:(Ok "") (exchange_body ())
      = "workload identity source returned an invalid subject token" );
    ( "subject oversized rejected",
      exchange ~subject:(Ok (String.make ((16 * 1024) + 1) 's'))
        (exchange_body ())
      = "workload identity source returned an invalid subject token" );
    ( "subject error propagated",
      exchange ~subject:(Error "no subject") (exchange_body ())
      = "no subject" );
    ( "exchange transport error",
      match
        RP.federated_exchange ~send:(fun _ -> Error "down")
          ~subject_token:(fun () -> Ok "subject.jwt") (state ())
      with
      | Error e -> e = "OpenAI workload identity token exchange failed"
      | Ok _ -> false );
    ( "exchange status 302 rejected",
      exchange ~status:302 (exchange_body ())
      = "OpenAI workload identity token request rejected (HTTP 302)" );
    ( "exchange status 401 body unexposed",
      exchange ~status:401 (exchange_body ())
      = "OpenAI workload identity token request rejected (HTTP 401)" );
    ( "exchange oversized body rejected",
      exchange (exchange_body ~extra:(",\"pad\":\"" ^ String.make 70000 'p' ^ "\"") ())
      = "OpenAI workload identity returned an oversized token response" );
    ( "exchange request shape",
      let seen = ref None in
      let _ =
        RP.federated_exchange
          ~send:(fun req ->
            seen := Some req;
            Ok (resp (exchange_body ())))
          ~subject_token:(fun () -> Ok "subject.jwt") (state ())
      in
      match !seen with
      | Some req -> (
          req.T.meth = "POST" && req.T.url = RP.openai_token_url
          && req.T.headers = [ ("content-type", "application/json") ]
          &&
          match req.T.body with
          | Some body -> (
              match J.of_string body with
              | Ok json ->
                  J.get_string "grant_type" json
                  = Some "urn:ietf:params:oauth:grant-type:token-exchange"
                  && J.get_string "subject_token_type" json
                     = Some "urn:ietf:params:oauth:token-type:jwt"
                  && J.get_string "subject_token" json = Some "subject.jwt"
                  && J.get_string "identity_provider_id" json = Some "prov"
                  && J.get_string "service_account_id" json = Some "sa"
              | Error _ -> false)
          | None -> false)
      | None -> false );
    ( "github value feeds exchange journey",
      match
        RP.github_subject_token
          ~send:(fun _ -> Ok (resp "{\"value\":\"subject.jwt\"}")) oidc
      with
      | Ok subject ->
          exchange ~subject:(Ok subject) (exchange_body ())
          = "ok:Bearer tok.en-1_~+/="
      | Error _ -> false );
    ( "duplicate github value blocks journey",
      match
        RP.github_subject_token
          ~send:(fun _ ->
            Ok (resp "{\"value\":\"a\",\"value\":\"subject.jwt\"}"))
          oidc
      with
      | Error e -> e = github_invalid
      | Ok _ -> false );
    ( "empty github value blocked at subject bound",
      match
        RP.github_subject_token
          ~send:(fun _ -> Ok (resp "{\"value\":\"\"}")) oidc
      with
      | Ok subject ->
          exchange ~subject:(Ok subject) (exchange_body ())
          = "workload identity source returned an invalid subject token"
      | Error _ -> false );
    ( "cached header second read sends once",
      let sends = ref 0 in
      let auth = RP.Federated (state ()) in
      let send _ =
        incr sends;
        Ok (resp (exchange_body ()))
      in
      let first =
        RP.auth_header ~send ~subject_token:(fun () -> Ok "subject.jwt") auth
      in
      let second =
        RP.auth_header ~send ~subject_token:(fun () -> Ok "subject.jwt") auth
      in
      !sends = 1
      &&
      match (first, second) with
      | Ok a, Ok b -> a.RP.value = b.RP.value
      | _ -> false );
  ]

(* ---------- census copy agreement ---------- *)

let copy_github body =
  match
    PS.github_subject_token ~send:(fun _ -> Ok (resp body)) oidc
  with
  | Ok value -> "ok:" ^ value
  | Error e -> e

let copy_exchange body =
  let now = Unix.gettimeofday () in
  let copy_state : PS.federated_auth =
    { PS.provider = "prov"; service_account = "sa"; cached = None;
      renewal_failure = None }
  in
  match
    PS.federated_exchange ~now:(fun () -> now)
      ~send:(fun _ -> Ok (resp body))
      ~subject_token:(fun () -> Ok "subject.jwt") copy_state
  with
  | Ok cached -> "ok:" ^ cached.PS.cached_header.PS.header_value
  | Error e -> e

let copy_probes =
  [
    ("copy github bare", copy_github "{\"value\":\"v\"}" = "ok:v");
    ( "copy github duplicate rejected",
      copy_github "{\"value\":\"a\",\"value\":\"b\"}" = github_invalid );
    ( "copy github unknown duplicate ignored",
      copy_github "{\"value\":\"v\",\"x\":1,\"x\":2}" = "ok:v" );
    ( "copy github escaped duplicate rejected",
      copy_github "{\"value\":\"a\",\"valu\\u0065\":\"b\"}" = github_invalid );
    ("copy exchange bare", copy_exchange (exchange_body ()) = "ok:Bearer tok.en-1_~+/=");
    ( "copy exchange duplicate rejected",
      copy_exchange (exchange_body ~extra:",\"access_token\":\"other\"" ())
      = invalid );
    ( "copy exchange unknown duplicate ignored",
      copy_exchange (exchange_body ~extra:",\"scope\":\"a\",\"scope\":\"b\"" ())
      = "ok:Bearer tok.en-1_~+/=" );
    ( "copy expires in minus zero expired",
      copy_exchange (exchange_body ~expires_in:"-0" ()) = expired );
    ( "copy expires in u64 max lifetime",
      copy_exchange (exchange_body ~expires_in:"18446744073709551615" ())
      = lifetime );
    ( "copy expires in above u64 invalid",
      copy_exchange (exchange_body ~expires_in:"18446744073709551616" ())
      = invalid );
    ( "copy expires at i64 max ok",
      copy_exchange (exchange_body ~expires_at:"9223372036854775807" ())
      = "ok:Bearer tok.en-1_~+/=" );
    ( "copy expires at above i64 expired",
      copy_exchange (exchange_body ~expires_at:"9223372036854775808" ())
      = expired );
    ( "copy expires at u64 max expired",
      copy_exchange (exchange_body ~expires_at:"18446744073709551615" ())
      = expired );
    ( "copy token type case ok",
      copy_exchange (exchange_body ~ttype:"\"BEARER\"" ())
      = "ok:Bearer tok.en-1_~+/=" );
    ( "copy agrees github duplicate",
      copy_github "{\"value\":\"a\",\"value\":\"b\"}"
      = github "{\"value\":\"a\",\"value\":\"b\"}" );
    ( "copy agrees exchange duplicate",
      copy_exchange (exchange_body ~extra:",\"expires_in\":3600" ())
      = exchange (exchange_body ~extra:",\"expires_in\":3600" ()) );
  ]

let probes =
  github_probes @ exchange_decode_probes @ exchange_expiry_probes
  @ exchange_journey_probes @ copy_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
