(* JWT grant/presentation boundary semantics, completeness
   deepening round 75 (sandbox line).

   Upstream: network-proxy/src/jwt_presentation.rs (235) and
   jwt_grant.rs (241) plus their test files at 52baeae -- a
   host-attached JWT grant exposes a decodeable ES256 alias
   carrying only explicitly disclosed scalar claims, and the
   real bearer is refreshed only after the proxy admits a
   request for that alias.  Earlier rounds transcribed these
   into Codex_credential_broker_policy sections 7-8; this
   round re-embodies the boundary algebra under upstream
   names, cross-checking that production copy.  No socket is
   opened, no issuer is contacted and no real credential is
   read; refresh outcomes are modelled, not executed.
   platform_verified = false.

   52 bodies: compact/base64 6 (segment count, padding,
   trailing bits, empty signature, source size cap, disclose
   count cap), header 6 (alg none spellings, alg shape,
   crit, b64, duplicate alg, private wire key), validity 6
   (exp shape, nbf window, iat/jti shape, numeric-date
   range, expired initial identity, trailing garbage),
   stable claims 8 (float at depth, negative zero, exponent
   spelling, past u64, escaped duplicate key, nested
   private key, reorder equality, escaped/big-int
   identity), disclosure 8 (missing/temporal names, secret
   names, non-scalar values, escaped control text, text
   bounds, duplicate disclosure, name bounds, scalar
   payload), alias 4 (shape, sentinel, only requested
   claims, debug opacity), grant lifecycle 14 (new cached,
   new expired, new error wording, bearer gate, invalidate,
   invalidate overflow, revoke permanent, resolved current,
   resolved zero generation, resolve decision, refresh
   admission, refresh failure revokes, refresh stale
   generation loops, refresh expired result).

   Production fail-open deviations fixed this round, all in
   Codex_credential_broker_policy: (1) the JSON member scan
   accepted trailing garbage after the closing brace, a
   trailing comma, a missing member value, invalid string
   escapes and raw control bytes, and compared keys without
   decoding \u escapes, so an escaped duplicate key, an
   escaped private serde key and an escaped "none" alg
   (n\u006fne) all slipped through; members are now strict
   serde_json shape with decoded keys.  (2) Stable claims
   were never Claim-parsed unless disclosed, so float,
   -0, exponent and past-u64 numbers and nested duplicate
   or private keys rode into the authority digest, and the
   digest hashed raw spellings, so reordered nested claims
   or re-escaped strings projected as a different authority
   on refresh; every stable claim now canonicalizes through
   the Claim visitor (integer-only numbers, sorted nested
   keys, decoded strings).  (3) Disclosed string bounds
   measured the raw escape spelling, so "\n" read as two
   graphic bytes and disclosed a newline the upstream
   graphic-text rule rejects; bounds now measure the
   decoded text and its serialization.  (4) jti only had
   to start with a quote; it must be exactly one JSON
   string, and alg is compared decoded.  (5) numeric_date
   accepted any machine int, so an exp past every
   representable date read as never expiring; the time
   crate OffsetDateTime range (years 0000..=9999) applies.
   (6) base64 decoding ignored nonzero trailing bits, so a
   signature segment "YR" decoded like "YQ"; the base64
   crate engines reject those.  (7) resolved_jwt_is_current
   admitted generation 0 on both sides; zero is permanently
   revoked and never current.

   Upstream allowances kept exactly, never tightened: an
   expired initial token still establishes identity (only
   redemption enforces expiry), a provider-defined alg is
   accepted, b64:true is accepted, ordinary string content
   naming a private key is not a member, sibling objects
   have separate keys, exactly 16 KiB of source and exactly
   8 disclosures parse, a 256-byte disclosed text parses,
   and -0 as a numeric date reads as 0.  platform_verified
   = false.  ococ overlap registered only: ococ has no
   credential-broker JWT alias/grant code to reuse. *)

let platform_verified = false

let deepened_count = 52

module Broker = Codex_credential_broker_policy

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let now = 100

let header_json = "{\"alg\":\"HS256\",\"kid\":\"private-key-id\"}"

let token_of header payload =
  Broker.b64_encode_url_no_pad header
  ^ "." ^ Broker.b64_encode_url_no_pad payload
  ^ "." ^ Broker.b64_encode_url_no_pad (String.make 32 '\007')

let good_payload =
  "{\"exp\":120,\"sub\":\"private-subject\",\"role\":\"reader\",\
   \"seats\":2,\"active\":true}"

let good_token = token_of header_json good_payload

let parse ?(disclose = []) token =
  Broker.parse_source_jwt token ~disclose ~now_unix_seconds:now

let parses ?disclose token = parse ?disclose token <> None

let rejects ?disclose token = parse ?disclose token = None

let projection_of ?disclose token =
  match parse ?disclose token with
  | Some (_, projection) -> Some projection
  | None -> None

let projection_eq a b =
  match (a, b) with
  | Some a, Some b ->
      a.Broker.encoded_payload = b.Broker.encoded_payload
      && a.Broker.authority_digest_hex
         = b.Broker.authority_digest_hex
  | _ -> false

let alias_payload_json alias =
  match String.split_on_char '.' alias with
  | [ _; payload; _ ] -> Broker.b64_decode_url_no_pad payload
  | _ -> None

(* ---- grant lifecycle algebra (jwt_grant.rs) ---- *)

(* HeaderValue::from_str for "Bearer {token}": visible ASCII
   and tab/space (obs-text aside, a compact token that got
   this far is base64url and dots). *)
let bearer_of_token token =
  let text = "Bearer " ^ token in
  let rec go i =
    i >= String.length text
    || ((text.[i] = '\t'
         || (text.[i] >= ' ' && text.[i] <= '~'))
        && go (i + 1))
  in
  if go 0 then Some text else None

(* JwtBearerGrant::new outcome: parse failure and (only when
   the initial token is still live) bearer failure are
   errors with upstream wording; an expired initial token
   establishes identity uncached. *)
type grant_new_outcome =
  | Grant_new_error of string
  | Grant_new_cached of int (* expires_at *)
  | Grant_new_uncached

let grant_new_outcome ~parse_ok ~bearer_ok ~expires_at ~now =
  if not parse_ok then
    Grant_new_error Broker.jwt_grant_new_error
  else if expires_at > now then
    if bearer_ok then Grant_new_cached expires_at
    else Grant_new_error Broker.jwt_grant_bearer_error
  else Grant_new_uncached

(* resolve_generation loop outcomes for one awaited pending
   refresh: failure (none, timeout, panic, queued-unlink)
   permanently revokes; a success stamped with a stale
   generation loops back to refresh under the current one;
   a success that is no longer current at publication
   (expired in flight) returns None without revoking and
   without caching. *)
type refresh_outcome =
  | Refresh_failed
  | Refresh_stale_generation
  | Refresh_expired_in_flight
  | Refresh_admitted of int (* expires_at *)

type resolve_outcome =
  | Resolve_none_revoked
  | Resolve_none_retry
  | Resolve_loop_refresh
  | Resolve_some_cached of int

let resolve_outcome_of_refresh = function
  | Refresh_failed -> Resolve_none_revoked
  | Refresh_stale_generation -> Resolve_loop_refresh
  | Refresh_expired_in_flight -> Resolve_none_retry
  | Refresh_admitted expires_at -> Resolve_some_cached expires_at

let refresh_timeout_seconds = Broker.jwt_refresh_timeout_seconds

let negative_probes =
  [ (* ---- compact / base64 (6) ---- *)
    probe "compact segment count"
      (parses good_token
       && rejects (good_token ^ ".extra")
       && rejects
            (Broker.b64_encode_url_no_pad header_json ^ "."
             ^ Broker.b64_encode_url_no_pad good_payload)
       && rejects ""
       && rejects ".."
       && rejects (token_of "[]" "{\"exp\":120}"));
    probe "base64 padding rejected"
      (let head = Broker.b64_encode_url_no_pad header_json in
       let payload = Broker.b64_encode_url_no_pad good_payload in
       rejects (head ^ "=." ^ payload ^ ".YQ")
       && rejects (head ^ "." ^ payload ^ "=.YQ")
       && rejects (head ^ "." ^ payload ^ ".=")
       && Broker.b64_decode_url_no_pad "YQ==" = None);
    probe "base64 trailing bits rejected"
      (let prefix =
         Broker.b64_encode_url_no_pad header_json
         ^ "." ^ Broker.b64_encode_url_no_pad "{\"exp\":120}"
       in
       parses (prefix ^ ".YQ")
       && rejects (prefix ^ ".YR")
       && Broker.b64_decode_url_no_pad "YR" = None
       && Broker.b64_decode_url_no_pad "YQ" = Some "a");
    probe "empty signature rejected"
      (let prefix =
         Broker.b64_encode_url_no_pad header_json
         ^ "." ^ Broker.b64_encode_url_no_pad "{\"exp\":120}"
       in
       rejects (prefix ^ ".")
       && rejects (prefix ^ ".Y")
       && rejects (prefix ^ ".Y*"));
    probe "source size cap"
      (let filler = String.make Broker.max_source_jwt_bytes 'a' in
       rejects (filler ^ good_token)
       && Broker.max_source_jwt_bytes = 16 * 1024
       && parses
            (token_of header_json
               ("{\"exp\":120,\"pad\":\""
                ^ String.make 11000 'a' ^ "\"}")));
    probe "disclose count cap"
      (parses ~disclose:[ "role" ] good_token
       && rejects
            ~disclose:
              (List.init (Broker.max_disclosed_claims + 1)
                 (fun _ -> "role"))
            good_token
       && Broker.max_disclosed_claims = 8);
    (* ---- header (6) ---- *)
    probe "alg none spellings rejected"
      (rejects (token_of "{\"alg\":\"none\"}" "{\"exp\":120}")
       && rejects (token_of "{\"alg\":\"NONE\"}" "{\"exp\":120}")
       && rejects (token_of "{\"alg\":\"NoNe\"}" "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"n\\u006fne\"}" "{\"exp\":120}")
       && parses
            (token_of "{\"alg\":\"provider-signature-v1\"}"
               "{\"exp\":120}"));
    probe "alg shape"
      (rejects (token_of "{\"alg\":\"\"}" "{\"exp\":120}")
       && rejects (token_of "{\"alg\":256}" "{\"exp\":120}")
       && rejects (token_of "{\"kid\":\"x\"}" "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"HS 256\"}" "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"HS\\u0009256\"}" "{\"exp\":120}"));
    probe "crit header rejected"
      (rejects
         (token_of
            "{\"alg\":\"HS256\",\"crit\":[\"extension\"]}"
            "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"HS256\",\"crit\":[]}"
               "{\"exp\":120}"));
    probe "b64 header gate"
      (parses
         (token_of "{\"alg\":\"HS256\",\"b64\":true}"
            "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"HS256\",\"b64\":false}"
               "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"HS256\",\"b64\":\"true\"}"
               "{\"exp\":120}"));
    probe "duplicate alg rejected"
      (rejects
         (token_of "{\"alg\":\"none\",\"alg\":\"HS256\"}"
            "{\"exp\":120}")
       && rejects
            (token_of "{\"alg\":\"HS256\",\"a\\u006cg\":\"HS384\"}"
               "{\"exp\":120}"));
    probe "private wire key rejected"
      (rejects
         (token_of
            "{\"$serde_json::private::RawValue\":\"{\\\"alg\\\":\\\"HS256\\\"}\"}"
            "{\"exp\":120}")
       && rejects
            (token_of header_json
               "{\"\\u0024serde_json::private::Ra\\u0077Value\":\"{\\\"exp\\\":120}\"}")
       && parses
            (token_of header_json
               "{\"exp\":120,\"rows\":[{\"v\":\"$serde_json::private::Number\"}]}"));
    (* ---- validity (6) ---- *)
    probe "exp shape"
      (rejects (token_of header_json "{\"tenant\":\"a\"}")
       && rejects (token_of header_json "{\"exp\":\"120\"}")
       && rejects (token_of header_json "{\"exp\":120.75}")
       && rejects (token_of header_json "{\"exp\":null}")
       && rejects
            (token_of header_json
               "{\"exp\":{\"$serde_json::private::Number\":\"120\"}}"));
    probe "nbf window"
      (parses (token_of header_json "{\"exp\":120,\"nbf\":100}")
       && parses (token_of header_json "{\"exp\":120,\"nbf\":1}")
       && rejects (token_of header_json "{\"exp\":120,\"nbf\":101}")
       && rejects (token_of header_json "{\"exp\":120,\"nbf\":120}")
       && rejects
            (token_of header_json "{\"exp\":120,\"nbf\":100.5}")
       && rejects
            (token_of header_json "{\"exp\":120,\"nbf\":null}"));
    probe "iat jti shape"
      (parses
         (token_of header_json
            "{\"exp\":120,\"iat\":2,\"jti\":\"per-token\"}")
       && rejects (token_of header_json "{\"exp\":120,\"iat\":{}}")
       && rejects (token_of header_json "{\"exp\":120,\"jti\":[]}")
       && rejects (token_of header_json "{\"exp\":120,\"jti\":7}")
       && parses
            (token_of header_json
               "{\"exp\":120,\"jti\":\"a\\u0062c\"}"));
    probe "numeric date range"
      (Broker.jwt_numeric_date "120" = Some 120
       && Broker.jwt_numeric_date "-0" = Some 0
       && Broker.jwt_numeric_date "253402300799"
          = Some 253402300799
       && Broker.jwt_numeric_date "253402300800" = None
       && Broker.jwt_numeric_date "9999999999999999" = None
       && Broker.jwt_numeric_date "0120" = None
       && Broker.jwt_numeric_date "+120" = None
       && Broker.jwt_numeric_date "120.0" = None);
    probe "expired initial identity"
      (match
         parse
           (token_of header_json
              "{\"exp\":90,\"nbf\":1,\"iat\":2,\"jti\":\"old\",\"role\":\"reader\"}")
           ~disclose:[ "role" ]
       with
       | Some (90, _) -> true
       | _ -> false);
    probe "trailing garbage rejected"
      (rejects (token_of header_json "{\"exp\":120}{}")
       && rejects (token_of header_json "{\"exp\":120,}")
       && rejects (token_of header_json "{\"exp\":}")
       && rejects (token_of "{\"alg\":\"HS256\",}" "{\"exp\":120}")
       && rejects
            (token_of header_json
               "{\"exp\":120,\"note\":\"bad\\xescape\"}")
       && parses
            (token_of header_json
               "{\"exp\":120,\"note\":\"literal \\\":\\\" and \\\\ and \\u003a\"}"));
    (* ---- stable claims (8) ---- *)
    probe "stable float at depth rejected"
      (rejects (token_of header_json "{\"exp\":120,\"quota\":0.5}")
       && rejects
            (token_of header_json
               "{\"exp\":120,\"rows\":[{\"quota\":1.5}]}"));
    probe "stable negative zero rejected"
      (rejects (token_of header_json "{\"exp\":120,\"quota\":-0}")
       && parses (token_of header_json "{\"exp\":120,\"quota\":0}"));
    probe "stable exponent rejected"
      (rejects
         (token_of header_json
            "{\"exp\":120,\"rows\":[{\"quota\":1e0}]}")
       && rejects
            (token_of header_json "{\"exp\":120,\"quota\":1E2}"));
    probe "stable past u64 rejected"
      (rejects
         (token_of header_json
            "{\"exp\":120,\"quota\":18446744073709551616}")
       && parses
            (token_of header_json
               "{\"exp\":120,\"quota\":18446744073709551615}")
       && parses
            (token_of header_json
               "{\"exp\":120,\"quota\":-9223372036854775808}")
       && rejects
            (token_of header_json
               "{\"exp\":120,\"quota\":-9223372036854775809}"));
    probe "stable escaped duplicate key rejected"
      (rejects
         (token_of header_json
            "{\"exp\":120,\"rows\":[{\"role\":\"reader\",\"r\\u006fle\":\"admin\"}]}")
       && rejects
            (token_of header_json
               "{\"exp\":120,\"s\\u0075b\":\"admin\",\"sub\":\"viewer\"}")
       && parses
            (token_of header_json
               "{\"exp\":120,\"rows\":[{\"v\":1},{\"v\":2}]}"));
    probe "stable nested private key rejected"
      (rejects
         (token_of header_json
            "{\"exp\":120,\"hidden\":{\"$serde_json::private::Number\":\"42\"}}")
       && rejects
            (token_of header_json
               "{\"exp\":120,\"sub\":\"a\",\"sub\":\"b\"}"));
    probe "stable reorder equality"
      (let disclose = [ "role" ] in
       projection_eq
         (projection_of ~disclose
            (token_of header_json
               "{\"exp\":90,\"role\":\"reader\",\"identity\":{\"sub\":\"one\",\"scope\":[\"read\",\"write\"]}}"))
         (projection_of ~disclose
            (token_of header_json
               "{\"identity\":{\"scope\":[\"read\",\"write\"],\"sub\":\"one\"},\"role\":\"reader\",\"jti\":\"new\",\"iat\":95,\"nbf\":95,\"exp\":190}"))
       && not
            (projection_eq
               (projection_of ~disclose
                  (token_of header_json
                     "{\"exp\":120,\"role\":\"reader\",\"identity\":{\"sub\":\"one\"}}"))
               (projection_of ~disclose
                  (token_of header_json
                     "{\"exp\":120,\"role\":\"reader\",\"identity\":{\"sub\":\"two\"}}"))));
    probe "stable escaped and big int identity"
      (let disclose = [ "role" ] in
       projection_eq
         (projection_of ~disclose
            (token_of header_json
               "{\"exp\":120,\"role\":\"reader\",\"rows\":[{\"a\":9007199254740992,\"b\":0}]}"))
         (projection_of ~disclose
            (token_of header_json
               "{\"exp\":120,\"role\":\"r\\u0065ader\",\"rows\":[{\"b\": 0, \"a\":9007199254740992}]}"))
       && not
            (projection_eq
               (projection_of ~disclose
                  (token_of header_json
                     "{\"exp\":120,\"role\":\"reader\",\"a\":9007199254740992}"))
               (projection_of ~disclose
                  (token_of header_json
                     "{\"exp\":120,\"role\":\"reader\",\"a\":9007199254740993}"))));
    (* ---- disclosure (8) ---- *)
    probe "disclose missing or temporal rejected"
      (List.for_all
         (fun name -> rejects ~disclose:[ name ] good_token)
         [ "missing"; "exp"; "iat"; "nbf"; "jti" ]);
    probe "disclose secret names rejected"
      (let token =
         token_of header_json
           "{\"exp\":120,\"access_token\":\"a\",\"refresh_token\":\"b\",\"id_token\":\"c\",\"client_secret\":\"d\"}"
       in
       List.for_all
         (fun name -> rejects ~disclose:[ name ] token)
         [ "access_token"; "refresh_token"; "id_token";
           "client_secret" ]);
    probe "disclose non scalar rejected"
      (let token =
         token_of header_json
           "{\"exp\":120,\"a\":[\"a\"],\"o\":{},\"n\":null}"
       in
       List.for_all
         (fun name -> rejects ~disclose:[ name ] token)
         [ "a"; "o"; "n" ]);
    probe "disclose escaped control text rejected"
      (rejects ~disclose:[ "line" ]
         (token_of header_json
            "{\"exp\":120,\"line\":\"bad\\nvalue\"}")
       && rejects ~disclose:[ "line" ]
            (token_of header_json
               "{\"exp\":120,\"line\":\"bad\\u0000value\"}")
       && parses ~disclose:[ "line" ]
            (token_of header_json
               "{\"exp\":120,\"line\":\"two words\"}"));
    probe "disclose text bounds"
      (let at_cap = String.make Broker.max_claim_text_bytes 'a' in
       let over_cap =
         String.make (Broker.max_claim_text_bytes + 1) 'a'
       in
       parses ~disclose:[ "big" ]
         (token_of header_json
            ("{\"exp\":120,\"big\":\"" ^ at_cap ^ "\"}"))
       && rejects ~disclose:[ "big" ]
            (token_of header_json
               ("{\"exp\":120,\"big\":\"" ^ over_cap ^ "\"}"))
       && Broker.max_claim_text_bytes = 256);
    probe "disclose duplicate rejected"
      (rejects ~disclose:[ "role"; "role" ] good_token
       && parses ~disclose:[ "role"; "seats" ] good_token);
    probe "disclose name bounds"
      (rejects ~disclose:[ "" ] good_token
       && rejects
            ~disclose:
              [ String.make (Broker.max_claim_name_bytes + 1) 'a' ]
            good_token
       && rejects ~disclose:[ "has space" ] good_token
       && Broker.max_claim_name_bytes = 128
       && Broker.disclosed_claim_name_valid "role"
       && not (Broker.disclosed_claim_name_valid "refresh_token"));
    probe "disclose scalar payload sorted"
      (match
         projection_of
           ~disclose:[ "seats"; "role"; "active" ]
           good_token
       with
       | Some projection ->
           Broker.b64_decode_url_no_pad
             projection.Broker.encoded_payload
           = Some "{\"active\":true,\"role\":\"reader\",\"seats\":2}"
       | None -> false);
    (* ---- alias (4) ---- *)
    probe "alias shape"
      (match projection_of ~disclose:[ "role" ] good_token with
       | Some projection -> (
           match
             Broker.jwt_new_alias projection
               ~sentinel_bytes:(String.make 32 '\007')
           with
           | Some alias -> (
               match String.split_on_char '.' alias with
               | [ head; _; sentinel ] ->
                   Broker.b64_decode_url_no_pad head
                   = Some "{\"alg\":\"ES256\",\"typ\":\"JWT\"}"
                   && alias_payload_json alias
                      = Some "{\"role\":\"reader\"}"
                   && (match Broker.b64_decode_url_no_pad sentinel with
                       | Some bytes -> String.length bytes = 32
                       | None -> false)
               | _ -> false)
           | None -> false)
       | None -> false);
    probe "alias sentinel fresh"
      (match projection_of ~disclose:[ "role" ] good_token with
       | Some projection ->
           let a =
             Broker.jwt_new_alias projection
               ~sentinel_bytes:(String.make 32 '\001')
           in
           let b =
             Broker.jwt_new_alias projection
               ~sentinel_bytes:(String.make 32 '\002')
           in
           a <> b && a <> None
           && Broker.jwt_new_alias projection
                ~sentinel_bytes:(String.make 31 '\001')
              = None
           && Broker.jwt_new_alias projection
                ~sentinel_bytes:(String.make 33 '\001')
              = None
       | None -> false);
    probe "alias only requested claims"
      (match projection_of good_token with
       | Some projection ->
           Broker.b64_decode_url_no_pad
             projection.Broker.encoded_payload
           = Some "{}"
       | None -> false);
    probe "projection debug opacity"
      (* JwtProjection Debug is finish_non_exhaustive: the
         disclosed text never renders.  Modelled on the
         digest: it is hex, fixed width, and carries no
         claim text. *)
      (match projection_of ~disclose:[ "role" ] good_token with
       | Some projection ->
           let digest = projection.Broker.authority_digest_hex in
           String.length digest = 64
           && not (Broker.contains_char digest 'r')
       | None -> false);
    (* ---- grant lifecycle (14) ---- *)
    probe "grant new cached"
      (grant_new_outcome ~parse_ok:true ~bearer_ok:true
         ~expires_at:120 ~now
       = Grant_new_cached 120
       && (let state = Broker.jwt_grant_new ~expires_at:120 ~now in
           state.Broker.grant_generation = 1
           && state.Broker.grant_cached_expires_at = Some 120
           && Broker.jwt_grant_is_active state));
    probe "grant new expired uncached"
      (grant_new_outcome ~parse_ok:true ~bearer_ok:true
         ~expires_at:90 ~now
       = Grant_new_uncached
       && grant_new_outcome ~parse_ok:true ~bearer_ok:true
            ~expires_at:now ~now
          = Grant_new_uncached
       && (Broker.jwt_grant_new ~expires_at:90 ~now)
            .Broker.grant_cached_expires_at
          = None);
    probe "grant new error wording"
      (grant_new_outcome ~parse_ok:false ~bearer_ok:true
         ~expires_at:120 ~now
       = Grant_new_error "invalid host JWT or claim disclosure policy"
       && Broker.jwt_grant_new_error
          = "invalid host JWT or claim disclosure policy");
    probe "grant bearer gate"
      (grant_new_outcome ~parse_ok:true ~bearer_ok:false
         ~expires_at:120 ~now
       = Grant_new_error "invalid host JWT bearer"
       && grant_new_outcome ~parse_ok:true ~bearer_ok:false
            ~expires_at:90 ~now
          = Grant_new_uncached
       && bearer_of_token good_token = Some ("Bearer " ^ good_token)
       && bearer_of_token "a b" = Some "Bearer a b"
       && bearer_of_token "a\nb" = None
       && bearer_of_token "a\127b" = None);
    probe "grant invalidate"
      (let state = Broker.jwt_grant_new ~expires_at:120 ~now in
       let bumped = Broker.jwt_grant_invalidate state in
       bumped.Broker.grant_generation = 2
       && Broker.jwt_grant_is_active bumped
       && (Broker.jwt_grant_invalidate
             (Broker.jwt_grant_revoke state))
            .Broker.grant_generation
          = 0);
    probe "grant invalidate overflow revokes"
      (let state =
         { Broker.grant_generation = max_int;
           grant_cached_expires_at = Some 120;
           grant_pending = false }
       in
       (Broker.jwt_grant_invalidate state).Broker.grant_generation
       = 0);
    probe "grant revoke permanent"
      (let state =
         Broker.jwt_grant_revoke
           (Broker.jwt_grant_new ~expires_at:120 ~now)
       in
       state.Broker.grant_generation = 0
       && not (Broker.jwt_grant_is_active state)
       && Broker.jwt_resolve_decision state ~now
          = Broker.Resolve_revoked);
    probe "resolved current strict expiry"
      (Broker.resolved_jwt_is_current ~generation:1
         ~lifecycle_generation:1 ~expires_at:120 ~now
       && not
            (Broker.resolved_jwt_is_current ~generation:1
               ~lifecycle_generation:1 ~expires_at:now ~now)
       && not
            (Broker.resolved_jwt_is_current ~generation:1
               ~lifecycle_generation:2 ~expires_at:120 ~now));
    probe "resolved zero generation never current"
      (not
         (Broker.resolved_jwt_is_current ~generation:0
            ~lifecycle_generation:0 ~expires_at:120 ~now)
       && not
            (Broker.resolved_jwt_is_current ~generation:1
               ~lifecycle_generation:0 ~expires_at:120 ~now));
    probe "resolve decision"
      (let cached = Broker.jwt_grant_new ~expires_at:120 ~now in
       let expired = Broker.jwt_grant_new ~expires_at:90 ~now in
       Broker.jwt_resolve_decision cached ~now
       = Broker.Resolve_cached
       && Broker.jwt_resolve_decision expired ~now
          = Broker.Resolve_refresh
       && Broker.jwt_resolve_decision
            { expired with Broker.grant_pending = true }
            ~now
          = Broker.Resolve_wait_pending
       && Broker.jwt_resolve_decision cached ~now:120
          = Broker.Resolve_refresh);
    probe "refresh admission"
      (Broker.jwt_refresh_admission ~projection_matches:true
         ~expires_at:190 ~now ~generation:1
         ~lifecycle_generation:1
       && not
            (Broker.jwt_refresh_admission
               ~projection_matches:false ~expires_at:190 ~now
               ~generation:1 ~lifecycle_generation:1)
       && not
            (Broker.jwt_refresh_admission ~projection_matches:true
               ~expires_at:now ~now ~generation:1
               ~lifecycle_generation:1)
       && not
            (Broker.jwt_refresh_admission ~projection_matches:true
               ~expires_at:190 ~now ~generation:1
               ~lifecycle_generation:2));
    probe "refresh failure revokes"
      (resolve_outcome_of_refresh Refresh_failed
       = Resolve_none_revoked
       && refresh_timeout_seconds = 30);
    probe "refresh stale generation loops"
      (resolve_outcome_of_refresh Refresh_stale_generation
       = Resolve_loop_refresh);
    probe "refresh expired result retries"
      (resolve_outcome_of_refresh Refresh_expired_in_flight
       = Resolve_none_retry
       && resolve_outcome_of_refresh (Refresh_admitted 190)
          = Resolve_some_cached 190) ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
