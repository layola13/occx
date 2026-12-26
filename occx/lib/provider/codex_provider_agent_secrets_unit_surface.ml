(* Provider unit-test surface, agent-identity + secrets
   cluster registry.  Semantic 1:1 pins beyond the 633 cases
   registered in UNIT-TEST-VERDICT.md (denominator 1,254):
   the remaining agent-identity cases (13 of 16; registration
   URL and retryable-status arms were pinned in the first
   scan) and the remaining secrets cases (6 of 12; redaction,
   environment id, manager round-trip, schema version and
   keyring-unavailable arms were pinned earlier), closing
   both crates.  Lion four-class split: pure semantic 10
   (task request shape, assertion envelope, JWT claims,
   environment mapping, JWKS URLs), mock IO 9 (injected send
   for task registration, temp homes with a mock keyring for
   the secrets cache/file arms, real threads for concurrent
   cold reads), blocked 0, implementation detail 3 arms
   (cache snapshot physical identity is the upstream
   Arc::ptr_eq assertion; the RS256 signatures are
   precomputed over fixed synthetic payloads so no private
   key material lives in the tree).  Negative rows are
   permanent: untrusted kid, missing issuer/audience, custom
   environment URLs, removed/rotated/erroring keyring keys,
   invalid ciphertext and a failed atomic commit never serve
   stale plaintext.  Synthetic values only. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module AI = Codex_agent_identity
module C = Codex_crypto25519
module S = Codex_secrets_local
module B = Codex_backend

let registry_count = 19

let safe probe = try probe () with _ -> false

let temp_dir () =
  let dir =
    Filename.temp_file "occx-ut14" "" |> fun f ->
    Sys.remove f;
    f
  in
  Unix.mkdir dir 0o700;
  dir

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 8192
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

(* ---------- agent-identity fixtures ---------- *)

let test_seed = String.make 32 '\x07'

let test_key : AI.agent_identity_key =
  {
    agent_runtime_id = "agent-123";
    private_key_pkcs8_base64 = AI.pkcs8_base64_of_seed test_seed;
  }

let claims_payload ?(email = Some "user@example.com") ?(plan = "pro") () =
  let email_field =
    match email with
    | Some value -> Printf.sprintf "\"email\":\"%s\"," value
    | None -> ""
  in
  Printf.sprintf
    "{\"iss\":\"https://chatgpt.com/codex-backend/agent-identity\",\"aud\":\"codex-app-server\",\"iat\":1700000000,\"exp\":4000000000,\"agent_runtime_id\":\"agent-runtime-id\",\"agent_private_key\":\"private-key\",\"account_id\":\"account-id\",\"chatgpt_user_id\":\"user-id\",%s\"plan_type\":\"%s\",\"chatgpt_account_is_fedramp\":false}"
    email_field plan

let jwt_with_payload payload =
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode payload ^ "." ^ U.base64url_encode "sig"

let expected_claims : AI.jwt_claims =
  {
    iss = AI.agent_identity_jwt_issuer;
    aud = AI.agent_identity_jwt_audience;
    iat = 1_700_000_000L;
    exp = 4_000_000_000L;
    agent_runtime_id = "agent-runtime-id";
    agent_private_key = "private-key";
    account_id = "account-id";
    chatgpt_user_id = "user-id";
    email = Some "user@example.com";
    plan_type = "pro";
    chatgpt_account_is_fedramp = false;
  }

(* Throwaway synthetic RSA-2048 test key: only the public
   modulus and precomputed RS256 signatures over the fixed
   payloads below are pinned; the private key was discarded
   after signing and never enters the tree. *)
let rsa_modulus_b64url =
  "hWy-R01vzykfNVXUmllEIiB__kbyrT9x4_SXS5OJ4VjMn4OuYNC92xH3-bJTiZIt-k3WbjnK1-wh7NLJQ43aGmbHZO77YPywTw6or944FnUUg8Gvp014oRayvwUkt8Z4F249dAk_BJ-hGILroF6wPEYj2BgSiY0WyM9JsHrmlv-CLNwehZKb7OwvpOAC64bVAgV7yydKywP5KMZYV7bAhgko6jqbpX1SUNH9XRF1e2Q-pTSuygWQd9NKHJHRe1Fm_CaAmmOWuIwW54xq5u2zmbiFSuK_6-KIpCl0liq61NZfQj8RsZMZHp6XblXU-z-IkzSBfyl5abougv_YPVjnCw"

let hex_decode hex =
  let value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | _ -> 0
  in
  String.init (String.length hex / 2) (fun i ->
      Char.chr ((value hex.[2 * i] lsl 4) lor value hex.[(2 * i) + 1]))

let signed_jwt payload signature_hex =
  U.base64url_encode "{\"alg\":\"RS256\",\"kid\":\"test-key\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode payload ^ "."
  ^ U.base64url_encode (hex_decode signature_hex)

let valid_payload = claims_payload ()

let valid_signature_hex =
  "4be3c780ec94c93aae4dd33004fa256dcc6e0825292acdc90208b3e5d9a3fcf7a67c6ffde1d19082f9f507d0904e4584d97757b528ed784b3f945919efd69f71c04a3a966dc7f77ffdbe345dfcf1b794d08a0b8b813a8c7474ca2c46f213e21f61d8ffd258c26e611c300d8cf624ee958830745cf94e5840e382c163ca0dbbc8f728cbfafc721d125a1602a99cff63d15d96fcc994fd8f8dc1659867410fbd0173fe97fbc9709776b30417d7890f7bf2e94ecf4b2806cf1b664d789e77f8493c4e24cd6de8359bffc3db6e9322c6ce545f95598f7086429f7ce8205650187d0ae237dc29cbf24d37f8942109c9e4d7a40c4eb8627c6336d4a4dbbafba53a3e01"

let missing_iss_aud_payload =
  "{\"iat\":1700000000,\"exp\":4000000000,\"agent_runtime_id\":\"agent-runtime-id\",\"agent_private_key\":\"private-key\",\"account_id\":\"account-id\",\"chatgpt_user_id\":\"user-id\",\"email\":\"user@example.com\",\"plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":false}"

let missing_iss_aud_signature_hex =
  "3af6b36233b8518b78c0c4a9e5e0e1b388c9eda20c4d0a2cafd5fbec442839ddb00e1f83a4a3217745d15175ccb8349076e06179cb256821eb91e823cec1ad21e8b472f0d4ca4d0d3a88be83ec07f037d4fb8c31e61f4f3b49358dbdf998e8eb6f058b7189451af724e03ae6a75b465e9a44c4f80ec85a26ced3ce411af7699ddf5bb65f2946eb0e925a957ac8fcd7ea84a24ccf3ca89fc8575fab1ad3f8ef211239760b3fae18af5eff175a349fbc88a9bb372be5a34b0da8b674e6fc8c6cbb07011592d86c7da63428627c08220bb06df8c8079480431b08e131a73e577d6ec7698a701ba9354aa6ad918797648080596ef8d18a854c6b69aa2450d3046e95"

let test_jwks kid =
  match
    J.of_string
      (Printf.sprintf
         "{\"keys\":[{\"kty\":\"RSA\",\"kid\":\"%s\",\"use\":\"sig\",\"alg\":\"RS256\",\"n\":\"%s\",\"e\":\"AQAB\"}]}"
         kid rsa_modulus_b64url)
  with
  | Ok j -> (
      match AI.jwks_of_json_strict j with Ok keys -> keys | Error _ -> [])
  | Error _ -> []

let agent_probes =
  [
    ( "register_task_request_uses_single_run_task_shape",
      safe (fun () ->
          let sent = ref None in
          let send (req : T.http_request) =
            sent := Some req;
            Ok { T.status = 200; headers = []; body = "{\"task_id\":\"task-1\"}" }
          in
          match
            AI.register_agent_task ~send
              ~authapi_base_url:"https://auth.openai.com/api/accounts" test_key
          with
          | Ok "task-1" -> (
              match !sent with
              | Some req ->
                  req.T.meth = "POST"
                  && req.T.url
                     = "https://auth.openai.com/api/accounts/v1/agent/agent-123/task/register"
                  &&
                  (match Option.bind req.T.body (fun body ->
                             match J.of_string body with
                             | Ok j -> Some j
                             | Error _ -> None) with
                   | Some (J.Obj fields) ->
                       List.map fst fields = [ "timestamp"; "signature" ]
                       &&
                       (match
                          ( J.get_string "timestamp" (J.Obj fields),
                            J.get_string "signature" (J.Obj fields) )
                        with
                        | Some timestamp, Some signature -> (
                            match AI.b64_standard_decode_strict signature with
                            | Ok signature_bytes ->
                                C.ed_verify (C.ed_public_key test_seed)
                                  ("agent-123:" ^ timestamp) signature_bytes
                            | Error _ -> false)
                        | _ -> false)
                   | _ -> false)
              | None -> false)
          | _ -> false) );
    ( "authorization_header_for_agent_task_serializes_signed_agent_assertion",
      safe (fun () ->
          match AI.authorization_header_for_agent_task test_key ~task_id:"task-123" with
          | Error _ -> false
          | Ok header -> (
              let prefix = "AgentAssertion " in
              String.length header > String.length prefix
              && String.sub header 0 (String.length prefix) = prefix
              &&
              let token =
                String.sub header (String.length prefix)
                  (String.length header - String.length prefix)
              in
              match U.base64url_decode token with
              | Error _ -> false
              | Ok payload -> (
                  match J.of_string payload with
                  | Ok (J.Obj fields as envelope) ->
                      List.map fst fields
                      = [ "agent_runtime_id"; "signature"; "task_id"; "timestamp" ]
                      && J.get_string "agent_runtime_id" envelope = Some "agent-123"
                      && J.get_string "task_id" envelope = Some "task-123"
                      &&
                      (match
                         ( J.get_string "timestamp" envelope,
                           J.get_string "signature" envelope )
                       with
                       | Some timestamp, Some signature -> (
                           match AI.b64_standard_decode_strict signature with
                           | Ok signature_bytes ->
                               C.ed_verify (C.ed_public_key test_seed)
                                 (Printf.sprintf "agent-123:task-123:%s" timestamp)
                                 signature_bytes
                           | Error _ -> false)
                       | _ -> false)
                  | _ -> false))) );
    ( "decode_agent_identity_jwt_reads_claims",
      safe (fun () ->
          AI.decode_agent_identity_jwt (jwt_with_payload valid_payload) None
          = Ok expected_claims) );
    ( "decode_agent_identity_jwt_accepts_missing_email",
      safe (fun () ->
          match
            AI.decode_agent_identity_jwt
              (jwt_with_payload (claims_payload ~email:None ()))
              None
          with
          | Ok claims -> claims.AI.email = None
          | Error _ -> false) );
    ( "decode_agent_identity_jwt_maps_raw_plan_aliases",
      safe (fun () ->
          match
            AI.decode_agent_identity_jwt
              (jwt_with_payload (claims_payload ~plan:"hc" ()))
              None
          with
          | Ok claims -> claims.AI.plan_type = "enterprise"
          | Error _ -> false) );
    ( "decode_agent_identity_jwt_verifies_when_jwks_is_present",
      safe (fun () ->
          AI.decode_agent_identity_jwt
            (signed_jwt valid_payload valid_signature_hex)
            (Some (test_jwks "test-key"))
          = Ok expected_claims) );
    ( "decode_agent_identity_jwt_rejects_untrusted_kid",
      safe (fun () ->
          match
            AI.decode_agent_identity_jwt
              (signed_jwt valid_payload valid_signature_hex)
              (Some (test_jwks "other-key"))
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "decode_agent_identity_jwt_requires_issuer_and_audience",
      safe (fun () ->
          match
            AI.decode_agent_identity_jwt
              (signed_jwt missing_iss_aud_payload missing_iss_aud_signature_hex)
              (Some (test_jwks "test-key"))
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "chatgpt_environment_maps_known_urls_to_authapi",
      safe (fun () ->
          AI.environment_of_chatgpt_base_url
            "https://chatgpt.com/backend-api/codex"
          = Ok AI.Production
          && AI.environment_authapi_base_url AI.Production
             = "https://auth.openai.com/api/accounts"
          && AI.environment_of_chatgpt_base_url
               "https://chatgpt-staging.com/backend-api"
             = Ok AI.Staging
          && AI.environment_authapi_base_url AI.Staging
             = "https://auth.api.openai.org/api/accounts"
          && AI.environment_of_chatgpt_base_url "https://us.chatgpt.com/backend-api"
             = Ok AI.Production
          && AI.environment_of_chatgpt_base_url
               "https://us.chatgpt-staging.com/backend-api"
             = Ok AI.Staging) );
    ( "chatgpt_environment_rejects_custom_urls",
      safe (fun () ->
          List.for_all
            (fun base ->
              match AI.environment_of_chatgpt_base_url base with
              | Error _ -> true
              | Ok _ -> false)
            [
              "http://localhost:8080";
              "http://us.chatgpt.com";
              "https://chatgpt.com.evil.example";
              "https://us.chatgpt.com:8443";
              "https://u@us.chatgpt.com";
              "https://chatgpt.com/custom";
            ]) );
    ( "agent_task_registration_url_appends_to_authapi_base_url",
      safe (fun () ->
          AI.agent_task_registration_url "https://auth.openai.com/api/accounts"
            "agent-runtime-id"
          = "https://auth.openai.com/api/accounts/v1/agent/agent-runtime-id/task/register"
          && AI.agent_task_registration_url "https://auth.openai.com/api/accounts/"
               "agent-runtime-id"
             = "https://auth.openai.com/api/accounts/v1/agent/agent-runtime-id/task/register"
          && AI.agent_task_registration_url "http://localhost:8080" "agent-runtime-id"
             = "http://localhost:8080/v1/agent/agent-runtime-id/task/register") );
    ( "agent_identity_jwks_url_uses_agent_identity_jwt_route",
      safe (fun () ->
          AI.agent_identity_jwks_url "https://chatgpt.com/backend-api"
          = "https://chatgpt.com/backend-api/wham/agent-identities/jwks"
          && AI.agent_identity_jwks_url "https://chatgpt.com/backend-api/"
             = "https://chatgpt.com/backend-api/wham/agent-identities/jwks") );
    ( "agent_identity_jwks_url_uses_jwt_issuer_base_url",
      safe (fun () ->
          AI.agent_identity_jwks_url "http://localhost:8080/api/codex"
          = "http://localhost:8080/api/codex/agent-identities/jwks"
          && AI.agent_identity_jwks_url "http://localhost:8080/api/codex/"
             = "http://localhost:8080/api/codex/agent-identities/jwks") );
  ]

(* ---------- secrets fixtures ---------- *)

type mock_keyring = {
  entries : (string, string) Hashtbl.t;
  errors : (string, string) Hashtbl.t;
}

let mock_keyring () =
  { entries = Hashtbl.create 8; errors = Hashtbl.create 8 }

let backend_with home keyring namespace =
  S.make_backend ~codex_home:home ~namespace
    ~load_key:(fun ~service:_ ~account ->
      match Hashtbl.find_opt keyring.errors account with
      | Some message -> Error message
      | None -> Ok (Hashtbl.find_opt keyring.entries account))
    ~save_key:(fun ~service:_ ~account ~value ->
      match Hashtbl.find_opt keyring.errors account with
      | Some message -> Error message
      | None ->
          Hashtbl.replace keyring.entries account value;
          Ok ())

let secret_name =
  match B.secret_name_create "TEST_SECRET" with Ok name -> name | Error _ -> ""

let cached_file backend =
  match !(S.decrypted_cache backend) with
  | Some cached -> Some cached.S.file
  | None -> None

let is_error = function Error _ -> true | Ok _ -> false

(* Seed an encrypted secrets file directly at a reduced
   scrypt work factor (in-band in the age format); reads,
   lists and decrypt failures still run production code. *)
let seed_secret home keyring namespace value =
  let backend = backend_with home keyring namespace in
  let passphrase = "synthetic-seed-passphrase" in
  Hashtbl.replace keyring.entries
    (S.compute_keyring_account ~codex_home:home namespace)
    passphrase;
  (try Unix.mkdir (S.secrets_dir backend) 0o700
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let plaintext =
    J.to_string
      (S.secrets_file_to_json
         {
           S.version = S.secrets_version;
           secrets = [ ("global/TEST_SECRET", value) ];
         })
  in
  write_file (S.secrets_path backend)
    (Codex_age.encrypt_with_passphrase ~log_n:10 ~passphrase plaintext);
  backend

let secrets_probes =
  [
    ( "save_file_does_not_leave_temp_files",
      safe (fun () ->
          let home = temp_dir () in
          let keyring = mock_keyring () in
          let backend = backend_with home keyring S.Managed_secrets in
          S.set backend B.Global secret_name "one" = Ok ()
          && S.set backend B.Global secret_name "two" = Ok ()
          && Array.to_list (Sys.readdir (S.secrets_dir backend)) = [ "local.age" ]
          && S.get backend B.Global secret_name = Ok (Some "two")
          &&
          let mcp = backend_with home keyring S.Mcp_oauth in
          match !(S.decrypted_cache mcp) with
          | None -> true
          | Some cached -> cached.S.path <> S.secrets_path backend) );
    ( "local_namespaces_write_separate_files",
      safe (fun () ->
          let home = temp_dir () in
          let keyring = mock_keyring () in
          let codex_auth = backend_with home keyring S.Codex_auth_ns in
          let mcp = backend_with home keyring S.Mcp_oauth in
          let gateway = backend_with home keyring S.Gateway_oauth in
          S.set codex_auth B.Global secret_name "codex-auth-value" = Ok ()
          && S.set mcp B.Global secret_name "mcp-value" = Ok ()
          && S.set gateway B.Global secret_name "gateway-value" = Ok ()
          && S.get codex_auth B.Global secret_name = Ok (Some "codex-auth-value")
          &&
          (match !(S.decrypted_cache mcp) with
           | None -> true
           | Some cached -> cached.S.path <> S.secrets_path codex_auth)
          && S.get mcp B.Global secret_name = Ok (Some "mcp-value")
          && Sys.file_exists (Filename.concat home "secrets/codex_auth.age")
          && Sys.file_exists (Filename.concat home "secrets/mcp_oauth.age")
          && not (Sys.file_exists (Filename.concat home "secrets/local.age"))
          && Sys.file_exists (Filename.concat home "secrets/gateway_oauth.age")
          &&
          (Hashtbl.remove keyring.entries
             (S.compute_keyring_account ~codex_home:home S.Codex_auth_ns);
           S.get gateway B.Global secret_name = Ok (Some "gateway-value"))) );
    ( "shared_namespace_caches_reuse_plaintext_and_detect_ciphertext_changes",
      safe (fun () ->
          List.for_all
            (fun namespace ->
              let home = temp_dir () in
              let keyring = mock_keyring () in
              let first = backend_with home keyring namespace in
              let second = backend_with home keyring namespace in
              S.set first B.Global secret_name "one" = Ok ()
              &&
              let original_ciphertext = read_file (S.secrets_path first) in
              S.decrypted_cache first := None;
              let results = Array.make 2 None in
              let threads =
                List.mapi
                  (fun index backend ->
                    Thread.create
                      (fun () ->
                        results.(index) <-
                          Some (S.get backend B.Global secret_name))
                      ())
                  [ first; second ]
              in
              List.iter Thread.join threads;
              results.(0) = Some (Ok (Some "one"))
              && results.(1) = Some (Ok (Some "one"))
              &&
              match cached_file first with
              | None -> false
              | Some first_cached ->
                  S.get second B.Global secret_name = Ok (Some "one")
                  && cached_file first = Some first_cached
                  && (match cached_file first with
                      | Some file -> file == first_cached
                      | None -> false)
                  && S.set first B.Global secret_name "two" = Ok ()
                  &&
                  (match cached_file first with
                   | None -> false
                   | Some updated_cached ->
                       not (updated_cached == first_cached)
                       && S.get second B.Global secret_name = Ok (Some "two")
                       && (match cached_file first with
                           | Some file -> file == updated_cached
                           | None -> false)
                       &&
                       (write_file (S.secrets_path first) original_ciphertext;
                        S.get second B.Global secret_name = Ok (Some "one"))
                       && S.delete first B.Global secret_name = Ok true
                       &&
                       (match cached_file first with
                        | None -> false
                        | Some deleted_cached ->
                            S.get second B.Global secret_name = Ok None
                            && (match cached_file first with
                                | Some file -> file == deleted_cached
                                | None -> false))))
            [ S.Managed_secrets ]) );
    ( "cached_reads_check_file_presence_key_rotation_and_keyring_errors",
      safe (fun () ->
          List.for_all
            (fun namespace ->
              let home = temp_dir () in
              let keyring = mock_keyring () in
              let backend = seed_secret home keyring namespace "original" in
              S.get backend B.Global secret_name = Ok (Some "original")
              &&
              let ciphertext = read_file (S.secrets_path backend) in
              let account =
                S.compute_keyring_account ~codex_home:home namespace
              in
              match Hashtbl.find_opt keyring.entries account with
              | None -> false
              | Some original_key ->
                  Sys.remove (S.secrets_path backend);
                  S.get backend B.Global secret_name = Ok None
                  && S.list backend None = Ok []
                  &&
                  (write_file (S.secrets_path backend) ciphertext;
                   S.get backend B.Global secret_name = Ok (Some "original"))
                  &&
                  (Hashtbl.remove keyring.entries account;
                   is_error (S.get backend B.Global secret_name)
                   &&
                   (match S.set backend B.Global secret_name "replacement" with
                    | Error e -> S.local_failure e = Some ("key_missing", None)
                    | Ok () -> false)
                   && Hashtbl.find_opt keyring.entries account = None)
                  &&
                  (Hashtbl.replace keyring.entries account
                     (S.generate_passphrase ());
                   (match S.get backend B.Global secret_name with
                    | Error e ->
                        S.local_failure e
                        = Some ("decrypt", Some "decryption_failed")
                    | Ok _ -> false))
                  &&
                  (Hashtbl.replace keyring.entries account original_key;
                   S.get backend B.Global secret_name = Ok (Some "original"))
                  &&
                  (Hashtbl.replace keyring.errors account "keyring is locked";
                   let locked = is_error (S.get backend B.Global secret_name) in
                   Hashtbl.remove keyring.errors account;
                   locked)
                  &&
                  (write_file (S.secrets_path backend) "invalid ciphertext";
                   is_error (S.get backend B.Global secret_name))
                  &&
                  (write_file (S.secrets_path backend) ciphertext;
                   S.get backend B.Global secret_name = Ok (Some "original"))
                  &&
                  (match S.read_snapshot backend with
                   | Ok (Some snapshot) ->
                       S.set backend B.Global secret_name "replacement" = Ok ()
                       && S.snapshot_get snapshot B.Global secret_name
                          = Ok (Some "original")
                       && S.get backend B.Global secret_name
                          = Ok (Some "replacement")
                   | _ -> false))
            [ S.Codex_auth_ns ]) );
    ( "shared_caches_keep_homes_and_namespaces_isolated",
      safe (fun () ->
          let homes = [ temp_dir (); temp_dir () ] in
          let keyring = mock_keyring () in
          let namespaces =
            [
              (S.Managed_secrets, "ManagedSecrets");
              (S.Codex_auth_ns, "CodexAuth");
              (S.Mcp_oauth, "McpOAuth");
            ]
          in
          let backends =
            List.concat
              (List.mapi
                 (fun index home ->
                   List.map
                     (fun (namespace, label) ->
                       let value = Printf.sprintf "%d-%s" index label in
                       let backend = seed_secret home keyring namespace value in
                       (backend, value, Ok ()))
                     namespaces)
                 homes)
          in
          List.for_all (fun (_, _, result) -> result = Ok ()) backends
          && List.for_all
               (fun (backend, value, _) ->
                 S.get backend B.Global secret_name = Ok (Some value)
                 && S.list backend (Some B.Global)
                    = Ok [ (B.Global, secret_name) ])
               (List.rev backends @ backends)) );
    ( "saves_cache_committed_contents_and_preserve_them_after_a_failed_commit",
      safe (fun () ->
          List.for_all
            (fun namespace ->
              let home = temp_dir () in
              let keyring = mock_keyring () in
              let backend = backend_with home keyring namespace in
              S.set backend B.Global secret_name "committed" = Ok ()
              &&
              match cached_file backend with
              | None -> false
              | Some committed ->
                  S.get backend B.Global secret_name = Ok (Some "committed")
                  && (match cached_file backend with
                      | Some file -> file == committed
                      | None -> false)
                  &&
                  let path = S.secrets_path backend in
                  let backup = Filename.concat home "committed.age" in
                  Unix.rename path backup;
                  Unix.mkdir path 0o700;
                  let failed =
                    match S.load_or_create_passphrase backend with
                    | Error _ -> false
                    | Ok passphrase -> (
                        match S.save_file backend S.empty_secrets_file passphrase with
                        | Error e ->
                            S.local_failure e = Some ("file_replace", None)
                        | Ok () -> false)
                  in
                  let retained =
                    match cached_file backend with
                    | Some file -> file == committed
                    | None -> false
                  in
                  Unix.rmdir path;
                  Unix.rename backup path;
                  failed && retained
                  && S.get backend B.Global secret_name = Ok (Some "committed"))
            [ S.Managed_secrets; S.Gateway_oauth ]) );
  ]

(* Extra permanent negative probes, not counted in the
   registry: a tampered RS256 signature, a validly signed
   wrong-issuer token and a validly signed expired token all
   reject under JWKS verification. *)
let wrong_issuer_payload =
  "{\"iss\":\"https://evil.example/agent-identity\",\"aud\":\"codex-app-server\",\"iat\":1700000000,\"exp\":4000000000,\"agent_runtime_id\":\"agent-runtime-id\",\"agent_private_key\":\"private-key\",\"account_id\":\"account-id\",\"chatgpt_user_id\":\"user-id\",\"email\":\"user@example.com\",\"plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":false}"

let wrong_issuer_signature_hex =
  "8550e04023b722ae57708d4d5b963034b6668aaffbedf8377491ad99f54bb168742cd550582b45039cdfca48e82ac042869b682fbb682a92dd0ea89c4fdc7976bc84e7e342f523327fac365e61318ea622dbe8a83499045dab23c24e8490b2b39f88688b3247cdeb47325b963b7980c7aa24d51459994a0d7592ac98854d69c588c5001684d78f297f0ccc4c9df94975c95d4a8d6e8d12f7ed8954ded11910306b61404d640a125f97e39a2a85c2aafe62655961c74a0798e2af8e0f5e9871e025605b3869d38240236a5cd506549d0353602faa51374ab1e2bd6f5327ee8552d4112f851ccf2b9ccda796132abf64f83d4a7a02e793bcae79306aa9f4207f64"

let expired_payload =
  "{\"iss\":\"https://chatgpt.com/codex-backend/agent-identity\",\"aud\":\"codex-app-server\",\"iat\":1700000000,\"exp\":1700000000,\"agent_runtime_id\":\"agent-runtime-id\",\"agent_private_key\":\"private-key\",\"account_id\":\"account-id\",\"chatgpt_user_id\":\"user-id\",\"email\":\"user@example.com\",\"plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":false}"

let expired_signature_hex =
  "64417afd287104fface4650f66f354c95a549e7c1b369b8da3f3b808c59d47c5ad167b5f7b9778f4f636f776baa4210b696ab3fea1a190e7c61418e2e04041ecccc5da9d04dcaa15b0f10fa66bca3c0fd845770e71244eeeb4d5b00426f4ddc1bebba823bd3f5e1638c90c2586da8271c96b7a930f0fe9b536eef2ebc4705a78249675583844d0af8647d61befa744b63424294b6213b6155c22cc70a20ab5366849acd472744f1a1846af48fb409fa1e0e9286044e0e0529424f677f6a29344c1db11776f96dd1918efbb5beb0a25495b582fcb7497657a833a66ddbd51e49f84793891dc327cf270a793ccba48bdb2e6aa3ffdfd77b886f490743b35fefdd9"

let extra_probes =
  [
    ( "extra_tampered_rs256_signature_rejects",
      safe (fun () ->
          let signature = Bytes.of_string (hex_decode valid_signature_hex) in
          Bytes.set signature 0
            (Char.chr (Char.code (Bytes.get signature 0) lxor 1));
          let jwt =
            U.base64url_encode
              "{\"alg\":\"RS256\",\"kid\":\"test-key\",\"typ\":\"JWT\"}"
            ^ "." ^ U.base64url_encode valid_payload ^ "."
            ^ U.base64url_encode (Bytes.to_string signature)
          in
          is_error
            (AI.decode_agent_identity_jwt jwt (Some (test_jwks "test-key")))) );
    ( "extra_wrong_issuer_valid_signature_rejects",
      safe (fun () ->
          is_error
            (AI.decode_agent_identity_jwt
               (signed_jwt wrong_issuer_payload wrong_issuer_signature_hex)
               (Some (test_jwks "test-key")))) );
    ( "extra_expired_valid_signature_rejects",
      safe (fun () ->
          is_error
            (AI.decode_agent_identity_jwt
               (signed_jwt expired_payload expired_signature_hex)
               (Some (test_jwks "test-key")))) );
  ]

let probes = agent_probes @ secrets_probes

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
