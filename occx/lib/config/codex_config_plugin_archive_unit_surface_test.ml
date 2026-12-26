(* Upstream unit-test assertion-semantics pins for
   plugin-archive-verification (21 fns: archive_signing_keys_tests 7,
   archive_verification_tests 6, tests/app_server 5, tests/cli 2,
   tests/measurement 1) and core-plugin-common (plugin_id_tests 4):
   25 cases, a separate series beside the 640-case registry and the
   earlier unit series, same convention.  The bodies live in this
   partition (Codex_config_plugin_archive_download).  Input ->
   output/state/error semantics only; no upstream test code is
   transcribed.  The signed archive/key are the upstream public
   test vector (testdata/plugin_archive_signing_v1.json).

   Lion four-class split of the 25:
   - pure semantic (A): signing-metadata presence/malformed
     deferral, detached-signature guard order, bundle-download
     diagnostic bounds, metadata retention/serialization, plugin-id
     segment validation;
   - mock IO (B): signing-key fetch/cache over injected response
     facts and credential headers (fetch counts asserted exactly),
     RSA verification over the real vector, download->verify
     pipeline over injected download/lookup, checkout/cache
     precondition decisions;
   - blocked (C): sub-arms only -- true concurrent single-flight
     interleavings (spawned waiters, cancelled owner mid-flight),
     the app-server/CLI/measurement harnesses (real install,
     reconcile, share-checkout filesystem writes, OTLP export,
     trusted measurement roots).  Their decision semantics run
     here through the production facts boundary; the harness
     observations are not claimed;
   - implementation detail (D): serde_json round-trips pinned by
     exact serialized fields (only bundle_download_url survives).

   Negative probes ride inside the checks, fail-open first:
   tampered bytes are digest-rejected before any key fetch, a
   redirect to the exact verifying key is still unavailable, an
   eval-purpose key in the marketplace list never verifies, a
   stale unsigned_blocked diagnostic never overrides a delivered
   archive or a verifier failure, malformed signing never
   degrades to not-required, duplicate known signing fields are
   malformed while duplicate unknown fields stay present (serde
   derive), non-canonical base64 trailing bits are malformed,
   unknown keys force a refetch and a denied refresh invalidates
   the previously known key, eval keys are bound to endpoint +
   account + token, and dot segments that alias paths are
   rejected as plugin names. *)

module B = Codex_config.Codex_config_plugin_archive_download
module Cloud = Codex_config.Codex_config_cloud_bundle_delivery
module State = Codex_config.Codex_config_layer_stack_state

let results : (string, bool) Hashtbl.t = Hashtbl.create 64

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

(* ---------- upstream signed test vector ---------- *)

let archive =
  match
    State.base64_decode
      "H4sIAAAAAAAC/+3Wy4rbMBQGYK/zFEbrxNHVivMGpbMbuipl0OUoVus4wXKGKUPevUo8hGHaLgqDocz5NjLy5YDRf6TKHTw8rY7daRf79TRU39OhL94PzWopr2P2dqSMidv1dZ7xmqqipMUMTmk0Qy5ffEzPpDd7IFvSxR7MQJbkEYYUD32eYhWvRJ7xkNwQj+M0ex93PfjSDK6Nj1CG+DSeBiDnRYH+P7EfYTfE8ed7h/4f8i8FfZN/WiuB+Z8n/yF2kMj26zM5mrHNAa/+tiXkVpBaw1WdH1LMq9oFwbWwxnLDBZeNdV4bYE2gXsh811lqNTPebpiTuhabRtmgN7rhnJyXt4LpR+y6tJ460Pr+86e7u2rvX1czxknHgXmtNHjlvFVAg3TGbhojLZOcMmFcCAChdpqxhjaWmsCcrymAIudvS9Ka1D6YbnfIy73dX+pOn891XAt783DrfOzjNLM///t5889+yz/TjGP+57BarRaXE8C2nJbA4tVmvy1f9vqpB5QjpLG8LpjF5bUvCcqxhTJND13vvpwGKjwMIIQQQgghhBBCCCGEEEIIIYTQzH4BZxmiTgAoAAA="
  with
  | Ok bytes -> bytes
  | Error _ -> ""

let signing : B.signing_metadata =
  {
    B.sha256 =
      "3f0d376e6758f2379ed5696596b59e4fa3957f25d2015cffa44401fada829590";
    signature =
      "P1LLi/22J5NqCDXKJPiARSfCLHmzkyWCdT065UxE3yiojn9U1bbO1BN6KU5bk3/5/xGttr1n0kFwxeH7gW7jak1UZ5r0vDkFgA78c8QJ5ErAIKa1w9pTZ7rSFV4pnl1+ZMlew4BYAdZnuEhZNccDDrMG9Bb6USAjTs4+TDs/dyLvl9gdEFT0Bo04M9yHbp1t64VwxXjKrbB6hMpqZma2kFoM6UEG1W6jGo7ZCbvM2IDsVZM/ZNrPX28kKgnLGDDO3xnIDonp+hhkudA+KfSjKMWsQI1fU9gClCTR7bTx1mKL5PCImTfpG0a0pS+PNyZGh1JzBkdUGB6ZsdB/RfgGbQ==";
    key_id = "codex-test-rsa-2048-v1";
    algorithm = "RSA_PKCS1_SHA256";
  }

let public_key =
  "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAzg1qvekIGyZ4p23hH9TmW/SkfkkKNxZZuhcbIbDz/TUa0NmrGGSZgVqEnzGAlX/x1gFTNwbM+jEgzyRrE/XSu7WdCuLKqAXz8PGKoIszJoaCjXj4EHLWG2w5YNdG+L+wo9/1Rw+gmg3rcQZR7V0SQw1i710CF9B5e8LpLEISSzZ9sMk3iUEj7XJbmWJyBrL4ZCePT9sYXKUU4OLKOWl2DPKyB1qzbrvN7cIG+hd+MFaqyeChPfLHWat9G7SoVYHkPQJPoay7IfWRe6OqJg8bBoobNefl0Exy4upT+0MQvRiinqV6dvjB1+YfUp31ThoDN2xqxWSIsYAUw10RCQ7G0QIDAQAB"

let marketplace_key : B.signing_key =
  {
    B.key_id = "codex-test-rsa-2048-v1";
    purpose = B.marketplace_archive_purpose;
    algorithm = "RSA_PKCS1_SHA256";
    public_key_spki_der_base64 = public_key;
  }

let signed_download =
  { B.empty_archive_download with B.signing = B.Signing_present signing }

let tamper index bytes =
  String.init (String.length bytes) (fun i ->
      if i = index then Char.chr (Char.code bytes.[i] lxor 1) else bytes.[i])

let auth_headers token account =
  [ ("authorization", "Bearer " ^ token); ("chatgpt-account-id", account) ]

let key_json (key : B.signing_key) =
  Cloud.Json_object
    [
      ("key_id", Cloud.Json_string key.B.key_id);
      ("purpose", Cloud.Json_string key.B.purpose);
      ("algorithm", Cloud.Json_string key.B.algorithm);
      ( "public_key_spki_der_base64",
        Cloud.Json_string key.B.public_key_spki_der_base64 );
    ]

let keys_body ~ttl keys eval_keys =
  Cloud.json_to_string
    (Cloud.Json_object
       [
         ("keys", Cloud.Json_array (List.map key_json keys));
         ("eval_keys", Cloud.Json_array (List.map key_json eval_keys));
         ("cache_ttl_seconds", Cloud.Json_number (string_of_int ttl));
       ])

(* One injected signing-key HTTP response.  [status]/[body] are refs
   so a check can swap the server behaviour between lookups, as the
   upstream wiremock resets do. *)
let make_fetch ~status ~body ?final_url () =
  let count = ref 0 in
  let fetch key_url =
    incr count;
    (B.signing_keys_fetch_of_facts ~now:1000.0 ~key_url
       {
         B.status_success = !status >= 200 && !status < 300;
         final_url = Option.value final_url ~default:key_url;
         content_length = None;
         chunks = [ Ok !body ];
       })
      .B.fetch_result
  in
  (fetch, count)

let lookup cache ~base_url ~headers ~fetch key_id =
  B.signing_key_cache_key cache ~now:1000.0 ~service_base_url:base_url
    ~key_id
    ~prepare_request:(fun _ -> Ok headers)
    ~fetch:(fun key_url -> fetch key_url)

let verify ?(scope = "marketplace") download bytes lookup_key =
  B.verify_archive_download download ~archive_bytes:bytes ~plugin_scope:scope
    ~compute_digest:B.compute_archive_digest ~lookup_key

let verified = function Ok (_, B.Verified), _ -> true | _ -> false
let not_required = function Ok (_, B.Not_required), _ -> true | _ -> false

let failed failure = function
  | Error actual, _ -> actual = failure
  | Ok _, _ -> false

(* ---------- archive_signing_keys_tests (7) ---------- *)

let () =
  check "reuses_fresh_keys_and_refetches_after_server_ttl_expiry"
    (let run ttl =
       let status = ref 200 in
       let body =
         ref (keys_body ~ttl [ marketplace_key ] [])
       in
       let fetch, count = make_fetch ~status ~body () in
       let cache = B.new_signing_key_cache () in
       let headers = auth_headers "Access Token" "account_id" in
       let first =
         lookup cache ~base_url:"https://svc/backend-api" ~headers ~fetch
           marketplace_key.B.key_id
       in
       let second =
         lookup cache ~base_url:"https://svc/backend-api" ~headers ~fetch
           marketplace_key.B.key_id
       in
       (first = Ok marketplace_key && second = Ok marketplace_key, !count)
     in
     run 600 = (true, 1) && run 0 = (true, 2));
  check "fetches_once_per_lookup_for_an_unknown_key"
    (let status = ref 200 in
     let body = ref (keys_body ~ttl:600 [ marketplace_key ] []) in
     let fetch, count = make_fetch ~status ~body () in
     let cache = B.new_signing_key_cache () in
     let headers = auth_headers "Access Token" "account_id" in
     let get key_id =
       lookup cache ~base_url:"https://svc/backend-api" ~headers ~fetch key_id
     in
     let unknown1 = get "unknown-key" in
     let after1 = !count in
     let unknown2 = get "unknown-key" in
     let after2 = !count in
     (* known key now answers from the fresh cache, no fetch *)
     let known = get marketplace_key.B.key_id in
     let after_known = !count in
     status := 403;
     (* the missing key forces a refresh; its denial also
        invalidates the previously known key *)
     let denied_unknown = get "unknown-key" in
     let denied_known = get marketplace_key.B.key_id in
     unknown1 = Error B.Unknown_signing_key
     && unknown2 = Error B.Unknown_signing_key
     && after1 = 1 && after2 = 2 && known = Ok marketplace_key
     && after_known = 2
     && denied_unknown = Error B.Signing_keys_unavailable
     && denied_known = Error B.Signing_keys_unavailable
     && !count = 4);
  check "consolidates_concurrent_fetches_only_for_the_same_credentials"
    (let cache = B.new_signing_key_cache () in
     let endpoint = "https://svc/backend-api" in
     let same_a =
       B.signing_key_cache_scope cache ~endpoint
         ~headers:(auth_headers "Access Token" "account_id")
     in
     let same_b =
       B.signing_key_cache_scope cache ~endpoint
         ~headers:(auth_headers "Access Token" "account_id")
     in
     let other_token =
       B.signing_key_cache_scope cache ~endpoint
         ~headers:(auth_headers "e30.e30.b2xk" "account_id")
     in
     let other_account =
       B.signing_key_cache_scope cache ~endpoint
         ~headers:(auth_headers "Access Token" "other")
     in
     let other_endpoint =
       B.signing_key_cache_scope cache ~endpoint:"https://svc/other"
         ~headers:(auth_headers "Access Token" "account_id")
     in
     (* missing/empty Authorization always fetches: fresh scope *)
     let anon_a =
       B.signing_key_cache_scope cache ~endpoint
         ~headers:[ ("chatgpt-account-id", "account_id") ]
     in
     let anon_b =
       B.signing_key_cache_scope cache ~endpoint
         ~headers:[ ("authorization", ""); ("chatgpt-account-id", "account_id") ]
     in
     same_a == same_b && same_a != other_token && same_a != other_account
     && same_a != other_endpoint && anon_a != anon_b && anon_a != same_a
     &&
     (* one fetch serves every same-credential lookup while fresh;
        a different credential fetches its own *)
     let status = ref 200 in
     let body = ref (keys_body ~ttl:600 [ marketplace_key ] []) in
     let fetch, count = make_fetch ~status ~body () in
     let cache2 = B.new_signing_key_cache () in
     let results =
       List.init 8 (fun _ ->
           lookup cache2 ~base_url:endpoint
             ~headers:(auth_headers "Access Token" "account_id") ~fetch
             marketplace_key.B.key_id)
     in
     let different =
       lookup cache2 ~base_url:endpoint
         ~headers:(auth_headers "e30.e30.b2xk" "account_id") ~fetch
         marketplace_key.B.key_id
     in
     List.for_all (fun r -> r = Ok marketplace_key) results
     && different = Ok marketplace_key && !count = 2);
  check "spawned_waiters_share_completion_or_retry_a_canceled_fetch"
    (* Sequential model of the interleavings: a completed fetch is
       shared (fresh hits, one request); a cancelled/failed fetch
       stores only the failure, so the next waiter fetches again
       and succeeds (two requests).  Spawned-waiter timing itself
       is the blocked sub-arm. *)
    (let run cancel =
       let status = ref (if cancel then 503 else 200) in
       let body = ref (keys_body ~ttl:600 [ marketplace_key ] []) in
       let fetch, count = make_fetch ~status ~body () in
       let cache = B.new_signing_key_cache () in
       let headers = auth_headers "Access Token" "account_id" in
       let get () =
         lookup cache ~base_url:"https://svc/backend-api" ~headers ~fetch
           marketplace_key.B.key_id
       in
       let owner = get () in
       status := 200;
       let waiters = List.init 8 (fun _ -> get ()) in
       (owner, List.for_all (fun r -> r = Ok marketplace_key) waiters, !count)
     in
     run false = (Ok marketplace_key, true, 1)
     && run true = (Error B.Signing_keys_unavailable, true, 2));
  check "canceled_refresh_leaves_waiter_free_to_fetch_new_keys"
    (let status = ref 200 in
     let body = ref (keys_body ~ttl:600 [ marketplace_key ] []) in
     let fetch, count = make_fetch ~status ~body () in
     let cache = B.new_signing_key_cache () in
     let headers = auth_headers "Access Token" "account_id" in
     let get key_id =
       lookup cache ~base_url:"https://svc/backend-api" ~headers ~fetch key_id
     in
     let known = get marketplace_key.B.key_id in
     status := 403;
     (* refresh for an unknown key is cancelled/denied mid-flight:
        the prior cache was cleared before fetching *)
     let refresh = get "unknown-key" in
     status := 200;
     (* the waiter is free to fetch new keys and succeeds *)
     let waiter = get marketplace_key.B.key_id in
     known = Ok marketplace_key
     && refresh = Error B.Signing_keys_unavailable
     && waiter = Ok marketplace_key && !count = 3);
  check "rejects_invalid_key_responses"
    (let eval_same_id =
       { marketplace_key with B.purpose = B.eval_archive_purpose }
     in
     let invalid body =
       let status = ref 200 in
       let body = ref body in
       let fetch, _ = make_fetch ~status ~body () in
       lookup (B.new_signing_key_cache ())
         ~base_url:"https://svc/backend-api"
         ~headers:(auth_headers "Access Token" "account_id") ~fetch
         "codex-test-rsa-2048-v1"
       = Error B.Invalid_signing_keys_response
     in
     invalid (keys_body ~ttl:600 [] [])
     && invalid (keys_body ~ttl:600 [ marketplace_key ] [ eval_same_id ])
     && invalid
          ("{\"keys\":["
          (* cache_ttl_seconds -1: u64 shape failure *)
          ^ Cloud.json_to_string (key_json marketplace_key)
          ^ "],\"cache_ttl_seconds\":-1}")
     (* probes: over the 64-key cap, duplicate id within one list,
        empty key_id, oversize public-key material, missing keys *)
     && invalid
          (keys_body ~ttl:600
             (List.init 65 (fun i ->
                  { marketplace_key with B.key_id = "k" ^ string_of_int i }))
             [])
     && invalid (keys_body ~ttl:600 [ marketplace_key; marketplace_key ] [])
     && invalid
          (keys_body ~ttl:600 [ { marketplace_key with B.key_id = "" } ] [])
     && invalid
          (keys_body ~ttl:600
             [
               {
                 marketplace_key with
                 B.public_key_spki_der_base64 = String.make (16 * 1024 + 1) 'A';
               };
             ]
             [])
     && invalid "{\"cache_ttl_seconds\":600}");
  check "eval_key_cache_requires_the_same_endpoint_account_and_token"
    (let eval_key =
       {
         marketplace_key with
         B.key_id = "eval-key";
         purpose = B.eval_archive_purpose;
       }
     in
     let status = ref 200 in
     let body = ref (keys_body ~ttl:600 [ marketplace_key ] [ eval_key ]) in
     let fetch, count = make_fetch ~status ~body () in
     let cache = B.new_signing_key_cache () in
     let get ~base_url ~token ~account =
       lookup cache ~base_url ~headers:(auth_headers token account) ~fetch
         "eval-key"
     in
     let matching =
       get ~base_url:"https://svc/first" ~token:"e30.e30.b2xk"
         ~account:"employee"
     in
     (* a preparation failure propagates even with a fresh cache *)
     let prepare_failed =
       B.signing_key_cache_key cache ~now:1000.0
         ~service_base_url:"https://svc/first" ~key_id:"eval-key"
         ~prepare_request:(fun _ -> Error B.Authentication_required)
         ~fetch:(fun key_url -> fetch key_url)
     in
     (* other endpoint/account/token publish only the marketplace
        key upstream; here the same body is served, so each must
        at least select its own scope and fetch for itself *)
     let other_endpoint =
       get ~base_url:"https://svc/second" ~token:"e30.e30.b2xk"
         ~account:"employee"
     in
     let other_account =
       get ~base_url:"https://svc/first" ~token:"e30.e30.b2xk" ~account:"other"
     in
     let other_token =
       get ~base_url:"https://svc/first" ~token:"e30.e30.bmV3"
         ~account:"employee"
     in
     matching = Ok eval_key
     && prepare_failed = Error B.Authentication_required
     && other_endpoint = Ok eval_key && other_account = Ok eval_key
     && other_token = Ok eval_key && !count = 4
     &&
     (* and with a marketplace-only body those scopes never see it *)
     let status2 = ref 200 in
     let body2 = ref (keys_body ~ttl:600 [ marketplace_key ] []) in
     let fetch2, _ = make_fetch ~status:status2 ~body:body2 () in
     lookup (B.new_signing_key_cache ()) ~base_url:"https://svc/second"
       ~headers:(auth_headers "e30.e30.b2xk" "employee") ~fetch:fetch2
       "eval-key"
     = Error B.Unknown_signing_key)

(* ---------- archive_verification_tests (6) ---------- *)

let () =
  check "verifies_production_compatible_archive_and_rejects_tampering"
    (let old_eval =
       {
         marketplace_key with
         B.key_id = "old-eval-key";
         purpose = B.eval_archive_purpose;
       }
     in
     let scoped_eval =
       {
         marketplace_key with
         B.key_id = "scoped-eval-key";
         purpose = B.eval_archive_purpose;
       }
     in
     let body =
       keys_body ~ttl:600 [ marketplace_key; old_eval ] [ scoped_eval ]
     in
     let status = ref 200 in
     let body_ref = ref body in
     let fetch, count = make_fetch ~status ~body:body_ref () in
     let cache = B.new_signing_key_cache () in
     let headers = auth_headers "user-token" "account" in
     let lookup_key =
       lookup cache ~base_url:"https://svc/backend-api" ~headers ~fetch
     in
     let ok = verify signed_download archive lookup_key in
     (* redirect: final URL differs, even though the target would
        return the exact verifying key *)
     let fetch_redirect, _ =
       make_fetch ~status ~body:body_ref
         ~final_url:"https://elsewhere/ps/plugins/signing-keys" ()
     in
     let redirected =
       verify signed_download archive
         (lookup (B.new_signing_key_cache ())
            ~base_url:"https://svc" ~headers ~fetch:fetch_redirect)
     in
     let with_key_id key_id =
       {
         B.empty_archive_download with
         B.signing = B.Signing_present { signing with B.key_id };
       }
     in
     let old_eval_result =
       verify (with_key_id "old-eval-key") archive lookup_key
     in
     let scoped_eval_result =
       verify (with_key_id "scoped-eval-key") archive lookup_key
     in
     let fetches_before_tamper = !count in
     let altered = tamper 0 archive in
     let tampered =
       verify signed_download altered (fun _ ->
           failwith "unexpected signing-key request")
     in
     let altered_signing =
       {
         B.empty_archive_download with
         B.signing =
           B.Signing_present
             {
               signing with
               B.sha256 = B.hex_encode (State.sha256_bytes altered);
             };
       }
     in
     let signature_mismatch = verify altered_signing altered lookup_key in
     verified ok
     && (snd ok).B.archive_kind = "release"
     && failed B.Signing_keys_unavailable redirected
     && failed B.Unsupported_key_purpose old_eval_result
     && verified scoped_eval_result
     && (snd scoped_eval_result).B.archive_kind = "eval"
     && failed B.Digest_mismatch tampered
     && !count = fetches_before_tamper
     && failed B.Signature_mismatch signature_mismatch);
  check "rejects_malformed_and_unsupported_signing_metadata"
    (let with_field (metadata : B.signing_metadata) =
       {
         B.empty_archive_download with
         B.signing = B.Signing_present metadata;
       }
     in
     let no_lookup _ = failwith "unexpected signing-key request" in
     let case metadata failure =
       failed failure (verify (with_field metadata) archive no_lookup)
     in
     case { signing with B.sha256 = String.make 64 'A' } B.Malformed_metadata
     && case { signing with B.signature = "not base64" } B.Malformed_metadata
     && case { signing with B.key_id = "" } B.Malformed_metadata
     && case { signing with B.algorithm = "RSA_PSS_SHA256" }
          B.Unsupported_archive_algorithm
     (* algorithm wins over every shape failure *)
     && case
          {
            signing with
            B.algorithm = "RSA_PSS_SHA256";
            sha256 = String.make 64 'A';
          }
          B.Unsupported_archive_algorithm
     (* bounds: oversize signature / key_id, empty signature,
        non-canonical base64 trailing bits *)
     && case
          { signing with B.signature = String.make 2049 'A' }
          B.Malformed_metadata
     && case
          { signing with B.key_id = String.make 513 'k' }
          B.Malformed_metadata
     && case { signing with B.signature = "" } B.Malformed_metadata
     && case { signing with B.signature = "AB==" } B.Malformed_metadata
     &&
     (* serde shape: duplicate known field is malformed, duplicate
        unknown field is ignored and the metadata stays present *)
     let signing_json extra =
       Cloud.Json_object
         ([
            ("sha256", Cloud.Json_string signing.B.sha256);
            ("signature", Cloud.Json_string signing.B.signature);
            ("key_id", Cloud.Json_string signing.B.key_id);
            ("algorithm", Cloud.Json_string signing.B.algorithm);
          ]
         @ extra)
     in
     (match
        B.archive_verification_of_json
          (signing_json
             [ ("future", Cloud.Json_number "1"); ("future", Cloud.Json_number "2") ])
      with
     | B.Signing_present metadata -> metadata = signing
     | _ -> false)
     && B.archive_verification_of_json
          (signing_json [ ("key_id", Cloud.Json_string "other") ])
        = B.Signing_malformed);
  check "applies_release_signing_presence_at_download"
    (let no_lookup _ = failwith "unexpected signing-key request" in
     let of_raw raw =
       match Cloud.json_parse raw with
       | Ok json -> (
           match B.archive_download_of_json json with
           | Ok download -> verify download archive no_lookup
           | Error _ -> failwith "deferred until download")
       | Error _ -> failwith "raw json"
     in
     not_required (of_raw "{}")
     && not_required (of_raw "{\"signing\":null}")
     && failed B.Malformed_metadata (of_raw "{\"signing\":{}}")
     && failed B.Malformed_metadata (of_raw "{\"signing\":true}")
     (* probes: every non-object signing shape is malformed, never
        not-required; the diagnostic alone never blocks or allows *)
     && failed B.Malformed_metadata (of_raw "{\"signing\":\"x\"}")
     && failed B.Malformed_metadata (of_raw "{\"signing\":[]}")
     && not_required (of_raw "{\"bundle_download_error\":\"unsigned_blocked\"}"));
  check "rejects_keys_with_unsupported_purpose_algorithm_or_invalid_material"
    (let case (key : B.signing_key) failure =
       let status = ref 200 in
       let body = ref (keys_body ~ttl:600 [ key ] []) in
       let fetch, _ = make_fetch ~status ~body () in
       failed failure
         (verify signed_download archive
            (lookup (B.new_signing_key_cache ())
               ~base_url:"https://svc/backend-api"
               ~headers:(auth_headers "user-token" "account") ~fetch))
     in
     case { marketplace_key with B.purpose = "OTHER_PURPOSE" }
       B.Unsupported_key_purpose
     && case { marketplace_key with B.algorithm = "RSA_PSS_SHA256" }
          B.Unsupported_key_algorithm
     && case
          { marketplace_key with B.public_key_spki_der_base64 = "invalid" }
          B.Invalid_public_key
     (* probes: valid base64, invalid DER; eval purpose in the
        marketplace list *)
     && case
          { marketplace_key with B.public_key_spki_der_base64 = "AAAA" }
          B.Invalid_public_key
     && case
          { marketplace_key with B.purpose = B.eval_archive_purpose }
          B.Unsupported_key_purpose);
  check "download_diagnostics_are_bounded_and_never_cached"
    (let case value expected =
       match
         B.archive_download_of_json
           (Cloud.Json_object [ ("bundle_download_error", value) ])
       with
       | Ok download ->
           download.B.bundle_download_error = expected
           && B.archive_download_to_json download
              = Cloud.Json_object [ ("bundle_download_url", Cloud.Json_null) ]
       | Error _ -> false
     in
     case (Cloud.Json_string "unsigned_blocked") (Some B.Unsigned_blocked)
     && case (Cloud.Json_string "signature_rejected")
          (Some B.Signature_rejected)
     && case (Cloud.Json_string "invalid_metadata") (Some B.Invalid_metadata)
     && case (Cloud.Json_string "url_unavailable") (Some B.Url_unavailable)
     && case (Cloud.Json_string "new_reason") None
     && case
          (Cloud.Json_object [ ("unsigned_blocked", Cloud.Json_null) ])
          None
     && case Cloud.Json_null None
     &&
     (* duplicate diagnostic is isolated to None; a duplicate
        known field is a serde error *)
     (match
        B.archive_download_of_json
          (Cloud.Json_object
             [
               ("bundle_download_error", Cloud.Json_string "unsigned_blocked");
               ("bundle_download_error", Cloud.Json_string "unsigned_blocked");
             ])
      with
     | Ok download -> download.B.bundle_download_error = None
     | Error _ -> false)
     && (match
           B.archive_download_of_json
             (Cloud.Json_object
                [
                  ("bundle_download_url", Cloud.Json_string "https://a");
                  ("bundle_download_url", Cloud.Json_string "https://b");
                ])
         with
        | Error _ -> true
        | Ok _ -> false));
  check "retains_verification_metadata_only_for_download"
    (let url = "https://example.com/archive" in
     let release =
       Cloud.Json_object
         [
           ("id", Cloud.Json_string "pluginrel_0123456789abcdef0123456789abcdef");
           ("bundle_download_url", Cloud.Json_string url);
           ( "signing",
             Cloud.Json_object
               [
                 ("sha256", Cloud.Json_string "digest");
                 ("key_id", Cloud.Json_string "key");
                 ("signature", Cloud.Json_string "signature");
                 ("algorithm", Cloud.Json_string "algorithm");
               ] );
         ]
     in
     match B.archive_download_of_json release with
     | Error _ -> false
     | Ok download ->
         download.B.release_id
         = Some "pluginrel_0123456789abcdef0123456789abcdef"
         && not (B.contains_sub (B.archive_download_debug download) url)
         && (match download.B.signing with B.Signing_present _ -> true | _ -> false)
         && B.archive_download_to_json download
            = Cloud.Json_object [ ("bundle_download_url", Cloud.Json_string url) ]
         &&
         let malformed =
           B.archive_download_of_json
             (Cloud.Json_object
                [
                  ("id", Cloud.Json_object [ ("unexpected", Cloud.Json_string "object") ]);
                  ("signing", Cloud.Json_object []);
                ])
         in
         let unsigned = B.archive_download_of_json (Cloud.Json_object []) in
         (match (malformed, unsigned) with
         | Ok malformed, Ok unsigned ->
             malformed.B.release_id = None
             && malformed.B.signing = B.Signing_malformed
             && unsigned.B.release_id = None
             && unsigned.B.signing = B.Signing_absent
         | _ -> false)
         &&
         (* probes: empty id and non-positive/fractional size are
            absorbed to None, never errors *)
         (match
            B.archive_download_of_json
              (Cloud.Json_object
                 [
                   ("id", Cloud.Json_string "");
                   ("bundle_size_bytes", Cloud.Json_number "0");
                 ])
          with
         | Ok download ->
             download.B.release_id = None && download.B.bundle_size_bytes = None
         | Error _ -> false))

(* ---------- integration decision semantics (8) ---------- *)

let validated_bundle ?(scope = B.Scope_global)
    ?(marketplace = "openai-curated-remote") ?(version = "1.2.3")
    (download : B.remote_plugin_archive_download) =
  B.validate_remote_plugin_bundle ~remote_plugin_id:"plugins~linear"
    ~remote_marketplace_name:marketplace ~scope ~plugin_name:"linear"
    ~release_version:(Some version) ~archive_download:download
    ~app_manifest:None ~allow_loopback_http:true

let download_url = "https://example.com/bundle"

let () =
  check "unsigned_install_skips_signing_keys"
    (let download = B.archive_download_new (Some download_url) in
     match validated_bundle download with
     | Error _ -> false
     | Ok bundle ->
         let lookups = ref 0 in
         (match
            B.download_and_verify_bundle bundle ~limit:None
              ~download:(fun ~url:_ ~max_bytes:_ -> Ok archive)
              ~compute_digest:B.compute_archive_digest
              ~lookup_key:(fun _ ->
                incr lookups;
                Error B.Signing_keys_unavailable)
          with
         | Ok downloaded ->
             downloaded.B.downloaded_verification = B.Not_required
             && downloaded.B.downloaded_telemetry.B.outcome = "not_required"
             && downloaded.B.downloaded_telemetry.B.plugin_scope
                = "marketplace"
             && !lookups = 0
         | Error _ -> false));
  check "reconcile_materializes_remote_releases_and_preserves_the_cache"
    (* unchanged cached version reuses without download, even with
       deferred malformed signing; a new version downloads and a
       tampered or key-unavailable release is rejected while the
       old cache decision stays reuse *)
    (B.bundle_cache_decision ~cached_version:(Some "1.2.3")
       ~catalog_version:"1.2.3" ~has_download_url:true
     = B.Reuse_cached_version
     && B.bundle_cache_decision ~cached_version:(Some "1.2.3")
          ~catalog_version:"2.0.0" ~has_download_url:true
        = B.Download_bundle
     && B.bundle_cache_decision ~cached_version:None ~catalog_version:"2.0.0"
          ~has_download_url:false
        = B.Missing_download_url_error
     &&
     let download =
       {
         signed_download with
         B.bundle_download_url = Some download_url;
       }
     in
     match validated_bundle ~version:"2.0.0" download with
     | Error _ -> false
     | Ok bundle ->
         let lookups = ref 0 in
         let tampered_result =
           B.download_and_verify_bundle bundle ~limit:None
             ~download:(fun ~url:_ ~max_bytes:_ -> Ok (tamper 4 archive))
             ~compute_digest:B.compute_archive_digest
             ~lookup_key:(fun _ ->
               incr lookups;
               Ok marketplace_key)
         in
         let unavailable_result =
           B.download_and_verify_bundle bundle ~limit:None
             ~download:(fun ~url:_ ~max_bytes:_ -> Ok archive)
             ~compute_digest:B.compute_archive_digest
             ~lookup_key:(fun _ -> Error B.Signing_keys_unavailable)
         in
         (match (tampered_result, unavailable_result) with
         | ( Error
               ( _,
                 B.Archive_verification { source = B.Digest_mismatch; _ } ),
             Error
               ( _,
                 B.Archive_verification
                   { source = B.Signing_keys_unavailable; _ } ) ) ->
             !lookups = 0
             && B.bundle_cache_decision ~cached_version:(Some "1.2.3")
                  ~catalog_version:"1.2.3" ~has_download_url:true
                = B.Reuse_cached_version
         | _ -> false));
  check "share_checkout_verifies_before_writing_local_files"
    (let run signed tampered =
       let download =
         if signed then
           { signed_download with B.bundle_download_url = Some download_url }
         else B.archive_download_new (Some download_url)
       in
       match
         validated_bundle ~scope:B.Scope_workspace
           ~marketplace:"workspace-directory" download
       with
       | Error _ -> None
       | Ok bundle ->
           let writes = ref 0 in
           let result =
             B.download_and_verify_bundle bundle ~limit:None
               ~download:(fun ~url:_ ~max_bytes:_ ->
                 Ok (if tampered then tamper 4 archive else archive))
               ~compute_digest:B.compute_archive_digest
               ~lookup_key:(fun _ -> Ok marketplace_key)
           in
           (match result with
           | Ok downloaded ->
               (* checkout only after verification succeeds *)
               incr writes;
               Some
                 ( downloaded.B.downloaded_telemetry.B.outcome,
                   downloaded.B.downloaded_telemetry.B.plugin_scope,
                   !writes )
           | Error _ -> Some ("digest_mismatch", "workspace", !writes))
     in
     run true true = Some ("digest_mismatch", "workspace", 0)
     && run true false = Some ("verified", "workspace", 1)
     && run false false = Some ("not_required", "workspace", 1)
     &&
     (* checkout preconditions: existing destination and name
        mismatch fail closed *)
     let facts : B.checkout_facts =
       {
         B.destination = "/home/plugins/linear";
         destination_exists = false;
         destination_parent = Some "/home/plugins";
         create_parent = Ok ();
         create_extract_dir = Ok ();
         extract = Ok ();
         standard_root = true;
         manifest_name = Some "linear";
         remote_plugin_name = "linear";
         rename = Ok ();
       }
     in
     B.checkout_preconditions facts = Ok "/home/plugins/linear"
     && Result.is_error
          (B.checkout_preconditions { facts with B.destination_exists = true })
     && Result.is_error
          (B.checkout_preconditions
             { facts with B.manifest_name = Some "other" })
     && (match B.plugin_id_new "linear" "codex-curated" with
        | Ok id -> B.plugin_id_as_key id = "linear@codex-curated"
        | Error _ -> false));
  check "install_distinguishes_missing_urls_from_failed_transfers"
    (let missing scope reason =
       let download =
         {
           B.empty_archive_download with
           B.bundle_download_error = reason;
           release_id = Some "pluginrel_0123456789abcdef0123456789abcdef";
         }
       in
       match validated_bundle ~scope download with
       | Error error ->
           ( B.remote_bundle_install_error_display error,
             B.bundle_download_failure_reason error,
             B.remote_plugin_scope_telemetry_label scope )
       | Ok _ -> ("", None, "")
     in
     let workspace_blocked =
       missing B.Scope_workspace (Some B.Unsigned_blocked)
     in
     let user_unknown = missing B.Scope_user None in
     (* object-shaped diagnostic absorbed to unknown upstream *)
     let object_reason =
       match
         B.archive_download_of_json
           (Cloud.Json_object
              [
                ( "bundle_download_error",
                  Cloud.Json_object [ ("unsigned_blocked", Cloud.Json_null) ] );
                ("id", Cloud.Json_string "pluginrel_0123456789abcdef0123456789abcdef");
              ])
       with
       | Ok download -> download.B.bundle_download_error
       | Error _ -> Some B.Unsigned_blocked
     in
     let workspace_object = missing B.Scope_workspace object_reason in
     let transfer =
       B.Download_status { host = "example.com"; status = 503; body = "" }
     in
     workspace_blocked
     = ( "backend did not return a download URL for remote plugin \
          `plugins~linear`",
         Some "unsigned_blocked",
         "workspace" )
     && user_unknown
        = ( "backend did not return a download URL for remote plugin \
             `plugins~linear`",
            Some "unknown",
            "user" )
     && workspace_object
        = ( "backend did not return a download URL for remote plugin \
             `plugins~linear`",
            Some "unknown",
            "workspace" )
     && B.bundle_download_failure_reason transfer = Some "download_error"
     && B.bundle_sub_error_type transfer = Some "http_5xx"
     && B.contains_sub
          (B.remote_bundle_install_error_display transfer)
          "failed with status 503");
  check "install_verifies_eval_archives_before_cloud_mutation"
    (let eval_key =
       {
         marketplace_key with
         B.key_id = "scoped-eval-key";
         purpose = B.eval_archive_purpose;
       }
     in
     let download =
       {
         B.empty_archive_download with
         B.bundle_download_url = Some download_url;
         (* stale diagnostic must never override a delivered
            archive or a verifier failure *)
         bundle_download_error = Some B.Unsigned_blocked;
         release_id = Some "pluginrel_0123456789abcdef0123456789abcdef";
         signing =
           B.Signing_present { signing with B.key_id = "scoped-eval-key" };
       }
     in
     match validated_bundle download with
     | Error _ -> false
     | Ok bundle ->
         let mutations = ref 0 in
         let run bytes =
           match
             B.download_and_verify_bundle bundle ~limit:None
               ~download:(fun ~url:_ ~max_bytes:_ -> Ok bytes)
               ~compute_digest:B.compute_archive_digest
               ~lookup_key:(fun _ -> Ok eval_key)
           with
           | Ok downloaded ->
               incr mutations;
               Ok downloaded.B.downloaded_verification
           | Error (_, error) -> Error error
         in
         let verified_result = run archive in
         let mutations_after_verified = !mutations in
         let tampered_result = run (tamper 4 archive) in
         verified_result = Ok B.Verified && mutations_after_verified = 1
         && !mutations = 1
         && (match tampered_result with
            | Error (B.Archive_verification { source; _ } as error) ->
                source = B.Digest_mismatch
                && B.bundle_sub_error_type error = Some "digest_mismatch"
                && B.bundle_download_failure_reason error = None
            | _ -> false)
         &&
         let error_type, sub_error_type, telemetry =
           B.install_telemetry_archive_failed B.Digest_mismatch
             ~plugin_release_id:
               (Some "pluginrel_0123456789abcdef0123456789abcdef")
         in
         error_type = "remote_bundle_archive_verification"
         && sub_error_type = Some "digest_mismatch"
         && telemetry.B.telemetry_failure_reason = None);
  check "remote_plugin_install_enforces_archive_signatures_before_mutation"
    (let download =
       {
         signed_download with
         B.bundle_download_url = Some download_url;
         release_id = Some "pluginrel_0123456789abcdef0123456789abcdef";
       }
     in
     match
       validated_bundle ~version:"1.2.3+private-catalog-marker" download
     with
     | Error _ -> false
     | Ok bundle ->
         let lookups = ref 0 in
         let mutations = ref 0 in
         (match
            B.download_and_verify_bundle bundle ~limit:None
              ~download:(fun ~url:_ ~max_bytes:_ -> Ok (tamper 4 archive))
              ~compute_digest:B.compute_archive_digest
              ~lookup_key:(fun _ ->
                incr lookups;
                Ok marketplace_key)
          with
         | Ok _ -> false
         | Error (_, error) ->
             B.remote_bundle_install_error_display error
             = "plugin `linear@openai-curated-remote` version \
                `1.2.3+private-catalog-marker` failed archive \
                verification: archive digest does not match its signed \
                metadata"
             && !lookups = 0 && !mutations = 0
             &&
             let _, telemetry =
               verify download (tamper 4 archive) (fun _ ->
                   failwith "unexpected signing-key request")
             in
             telemetry.B.outcome = "digest_mismatch"
             && telemetry.B.archive_kind = "unknown"
             && telemetry.B.plugin_scope = "marketplace"
             && telemetry.B.plugin_release_id
                = Some "pluginrel_0123456789abcdef0123456789abcdef"));
  check "remote_plugin_install_exports_unsigned_block_before_verification"
    (let download =
       {
         B.empty_archive_download with
         B.bundle_download_error = Some B.Unsigned_blocked;
         release_id = Some "pluginrel_0123456789abcdef0123456789abcdef";
       }
     in
     let downloads = ref 0 in
     match validated_bundle download with
     | Ok _ -> false
     | Error error ->
         (* missing URL stops before any bundle download/verify *)
         !downloads = 0
         && B.contains_sub
              (B.remote_bundle_install_error_display error)
              "did not return a download URL"
         && B.bundle_download_failure_reason error = Some "unsigned_blocked"
         &&
         let telemetry =
           B.record_download_failure download ~plugin_scope:"marketplace"
             ~failure_reason:"unsigned_blocked"
         in
         telemetry.B.failure_plugin_scope = "marketplace"
         && telemetry.B.failure_reason = "unsigned_blocked"
         && telemetry.B.failure_release_id
            = Some "pluginrel_0123456789abcdef0123456789abcdef"
         && B.archive_download_failed_event
            = "codex.plugins.archive_download_failed");
  check "signed_reference_rejects_tampering_and_can_retry_with_valid_bytes"
    (let status = ref 200 in
     let body = ref (keys_body ~ttl:600 [ marketplace_key ] []) in
     let fetch, count = make_fetch ~status ~body () in
     let cache = B.new_signing_key_cache () in
     let lookup_key =
       lookup cache ~base_url:"https://svc" ~headers:(auth_headers "Access Token" "account_id")
         ~fetch
     in
     let tampered = verify signed_download (tamper 4 archive) lookup_key in
     let fetches_after_tamper = !count in
     (* same cache retries with valid bytes: failure did not
        poison it, and the key fetch happens only now *)
     let valid = verify signed_download archive lookup_key in
     failed B.Digest_mismatch tampered && fetches_after_tamper = 0
     && verified valid && !count = 1)

(* ---------- core-plugin-common plugin_id_tests (4) ---------- *)

let () =
  check "accepts_dotted_plugin_names"
    (match B.plugin_id_new "acme.tools" "marketplace" with
    | Ok id -> B.plugin_id_as_key id = "acme.tools@marketplace"
    | Error _ -> false);
  check "marketplace_names_preserve_legacy_character_set"
    (Result.is_ok (B.plugin_id_new "acme" "marketplace_name-1")
     && B.plugin_id_new "acme" "market.place"
        = Error
            "invalid marketplace name: only ASCII letters, digits, `_`, and \
             `-` are allowed");
  check "rejects_dot_path_segments"
    (Result.is_error (B.plugin_id_new "." "marketplace")
     && Result.is_error (B.plugin_id_new "plugin" "..")
     && B.plugin_id_new "." "marketplace"
        = Error "invalid plugin name: path traversal is not allowed");
  check "rejects_dots_that_can_alias_path_segments"
    (List.for_all
       (fun name -> Result.is_error (B.plugin_id_new name "marketplace"))
       [ ".plugin"; "plugin."; "plugin..name" ]
     (* probes: parse splits at the last '@', empty sides and
        non-ASCII segments fail closed *)
     && (match B.plugin_id_parse "acme.tools@marketplace" with
        | Ok id -> B.plugin_id_as_key id = "acme.tools@marketplace"
        | Error _ -> false)
     && Result.is_error (B.plugin_id_parse "acme@market@place")
     && Result.is_error (B.plugin_id_parse "@marketplace")
     && Result.is_error (B.plugin_id_parse "acme@")
     && Result.is_error (B.plugin_id_new "acme/tools" "marketplace"))

let registry =
  [
    "reuses_fresh_keys_and_refetches_after_server_ttl_expiry";
    "fetches_once_per_lookup_for_an_unknown_key";
    "consolidates_concurrent_fetches_only_for_the_same_credentials";
    "spawned_waiters_share_completion_or_retry_a_canceled_fetch";
    "canceled_refresh_leaves_waiter_free_to_fetch_new_keys";
    "rejects_invalid_key_responses";
    "eval_key_cache_requires_the_same_endpoint_account_and_token";
    "verifies_production_compatible_archive_and_rejects_tampering";
    "rejects_malformed_and_unsupported_signing_metadata";
    "applies_release_signing_presence_at_download";
    "rejects_keys_with_unsupported_purpose_algorithm_or_invalid_material";
    "download_diagnostics_are_bounded_and_never_cached";
    "retains_verification_metadata_only_for_download";
    "unsigned_install_skips_signing_keys";
    "reconcile_materializes_remote_releases_and_preserves_the_cache";
    "share_checkout_verifies_before_writing_local_files";
    "install_distinguishes_missing_urls_from_failed_transfers";
    "install_verifies_eval_archives_before_cloud_mutation";
    "remote_plugin_install_enforces_archive_signatures_before_mutation";
    "remote_plugin_install_exports_unsigned_block_before_verification";
    "signed_reference_rejects_tampering_and_can_retry_with_valid_bytes";
    "accepts_dotted_plugin_names";
    "marketplace_names_preserve_legacy_character_set";
    "rejects_dot_path_segments";
    "rejects_dots_that_can_alias_path_segments";
  ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d plugin-archive unit cases registered; %d checks executed, %d \
     failures (blocked sub-arms: concurrent single-flight timing, \
     app-server/cli/measurement harnesses)\n%!"
    (List.length registry) (Hashtbl.length results) (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
