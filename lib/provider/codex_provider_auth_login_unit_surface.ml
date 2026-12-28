(* Provider unit-test surface, round twenty login auth registry
   (49 cases pinned from login/src/auth/auth_tests.rs: header
   account id, login_with_api_key/access_token agent-identity
   and personal-access-token arms with staging endpoint
   overrides, stored/missing/pro/api-key loads, logout,
   unauthorized-recovery names, auth config preservation,
   workload-identity preference over an explicit access token,
   env access-token loads and workspace rejection, login
   restriction enforcement, plan-type mapping, and failed
   logout keeping the external identity).
   Lion four-class split: pure semantic 14 (header account id,
   endpoint-override validation, auth config preservation,
   plan mapping, recovery names), mock IO 35 (capturing send
   seam in the wiremock role for JWKS, task registration and
   whoami; temp homes; injected env; openssl-generated RS256
   signing key whose private half never enters the tree),
   blocked 0, implementation detail 2 arms (the saved-account
   single-login gate is pinned through the manager policy
   surface; workload-identity process-session registry
   conflict is not modelled, the selected partial
   configuration still fails closed before any other
   credential source).
   Negative rows are permanent: unsigned and tampered agent
   JWTs never write auth.json, workspace mismatches reject
   before hydration or persistence, endpoint overrides never
   bypass environment validation, and a failed logout never
   drops the selected external identity.  Synthetic values
   only. *)

module A = Codex_auth
module M = Codex_auth_modes
module MG = Codex_provider_auth_manager_execution_semantics
module MS = Codex_provider_auth_manager_state_execution_semantics
module ST = Codex_provider_auth_storage_execution_semantics
module AI = Codex_agent_identity
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let registry_count = 49
let blocked_count = 0

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let allowed_workspace = "123e4567-e89b-42d3-a456-426614174000"
let second_workspace = "123e4567-e89b-42d3-a456-426614174001"
let disallowed_workspace = "123e4567-e89b-42d3-a456-426614174002"

let fresh_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-auth-login-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let auth_file home = Filename.concat home "auth.json"

let getenv_of pairs name = List.assoc_opt name pairs
let empty_env _ = None

(* ---------- capturing send seam (wiremock role) ---------- *)

type captured = {
  cap_meth : string;
  cap_url : string;
  cap_headers : (string * string) list;
  cap_body : string option;
}

let capturing_send handler =
  let requests = ref [] in
  let send (req : T.http_request) =
    requests :=
      {
        cap_meth = req.T.meth;
        cap_url = req.T.url;
        cap_headers = req.T.headers;
        cap_body = req.T.body;
      }
      :: !requests;
    handler req
  in
  (send, requests)

let request_urls requests =
  List.rev_map (fun r -> (r.cap_meth, r.cap_url)) !requests

let header_of captured name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    captured.cap_headers

(* ---------- RS256 signing fixture (openssl, runtime only) ---------- *)

let hex_decode text =
  let value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> failwith "hex"
  in
  let n = String.length text / 2 in
  String.init n (fun i ->
      Char.chr ((value text.[2 * i] lsl 4) lor value text.[(2 * i) + 1]))

type signing_fixture = { fixture_dir : string; modulus_b64url : string }

let signing_fixture =
  lazy
    (let dir = fresh_home () in
     let key = Filename.concat dir "key.pem" in
     let run command =
       if Sys.command command <> 0 then failwith "openssl fixture"
     in
     run
       (Printf.sprintf
          "openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 \
           -out %s 2>/dev/null"
          (Filename.quote key));
     let modulus_file = Filename.concat dir "modulus.txt" in
     run
       (Printf.sprintf "openssl rsa -in %s -modulus -noout > %s 2>/dev/null"
          (Filename.quote key) (Filename.quote modulus_file));
     let text = String.trim (read_file modulus_file) in
     let hex =
       match String.index_opt text '=' with
       | Some i -> String.sub text (i + 1) (String.length text - i - 1)
       | None -> failwith "modulus"
     in
     let modulus = hex_decode hex in
     let modulus =
       if String.length modulus > 0 && modulus.[0] = '\x00' then
         String.sub modulus 1 (String.length modulus - 1)
       else modulus
     in
     { fixture_dir = dir; modulus_b64url = U.base64url_encode modulus })

let jwks_body () =
  let fixture = Lazy.force signing_fixture in
  J.to_string
    (J.obj
       [
         ( "keys",
           J.arr
             [
               J.obj
                 [
                   ("kty", J.str "RSA");
                   ("kid", J.str "test-key");
                   ("use", J.str "sig");
                   ("alg", J.str "RS256");
                   ("n", J.str fixture.modulus_b64url);
                   ("e", J.str "AQAB");
                 ];
             ] );
       ])

let sign_payload payload =
  let fixture = Lazy.force signing_fixture in
  let header = "{\"alg\":\"RS256\",\"kid\":\"test-key\",\"typ\":\"JWT\"}" in
  let signing_input =
    U.base64url_encode header ^ "." ^ U.base64url_encode payload
  in
  let input = Filename.concat fixture.fixture_dir "signing-input.txt" in
  let signature = Filename.concat fixture.fixture_dir "signature.bin" in
  write_file input signing_input;
  let key = Filename.concat fixture.fixture_dir "key.pem" in
  if
    Sys.command
      (Printf.sprintf "openssl dgst -sha256 -sign %s -out %s %s 2>/dev/null"
         (Filename.quote key) (Filename.quote signature)
         (Filename.quote input))
    <> 0
  then failwith "openssl sign";
  signing_input ^ "." ^ U.base64url_encode (read_file signature)

(* ---------- agent identity / PAT fixtures ---------- *)

type agent_fixture = {
  record : M.agent_identity_record;
  jwt : string;
}

let agent_fixture ~account_id ~plan_type =
  let key_material = AI.generate_agent_key_material () in
  let record : M.agent_identity_record =
    {
      agent_runtime_id = "agent-runtime-id";
      agent_private_key = key_material.AI.private_key_pkcs8_base64;
      account_id;
      chatgpt_user_id = "user-id";
      email = Some "user@example.com";
      plan_type;
      chatgpt_account_is_fedramp = false;
      task_id = None;
    }
  in
  let payload =
    J.to_string
      (J.obj
         [
           ("iss", J.str "https://chatgpt.com/codex-backend/agent-identity");
           ("aud", J.str "codex-app-server");
           ("iat", J.int64 1700000000L);
           ("exp", J.int64 4000000000L);
           ("agent_runtime_id", J.str record.agent_runtime_id);
           ("agent_private_key", J.str record.agent_private_key);
           ("account_id", J.str account_id);
           ("chatgpt_user_id", J.str "user-id");
           ("email", J.str "user@example.com");
           ("plan_type", J.str plan_type);
           ("chatgpt_account_is_fedramp", J.bool false);
         ])
  in
  { record; jwt = sign_payload payload }

let unsigned_agent_jwt ~account_id =
  let fixture = agent_fixture ~account_id ~plan_type:"pro" in
  let payload =
    match String.split_on_char '.' fixture.jwt with
    | [ _; payload; _ ] -> payload
    | _ -> failwith "jwt shape"
  in
  U.base64url_encode "{\"alg\":\"EdDSA\",\"typ\":\"JWT\"}"
  ^ "." ^ payload ^ "." ^ U.base64url_encode "sig"

let whoami_body account_id =
  J.to_string
    (J.obj
       [
         ("email", J.str "user@example.com");
         ("chatgpt_user_id", J.str "user-123");
         ("chatgpt_account_id", J.str account_id);
         ("chatgpt_plan_type", J.str "business");
         ("chatgpt_account_is_fedramp", J.bool true);
       ])

(* Handler for the three auth endpoints; anything else is a
   transport error so an unexpected request fails the probe. *)
let auth_handler ?(whoami_account = allowed_workspace)
    ?(whoami_status = 200) ?(task_id = "task-123") () (req : T.http_request) =
  if contains req.T.url "agent-identities/jwks" then
    Ok { T.status = 200; headers = []; body = jwks_body () }
  else if contains req.T.url "/task/register" then
    Ok
      {
        T.status = 200;
        headers = [];
        body = J.to_string (J.obj [ ("task_id", J.str task_id) ]);
      }
  else if contains req.T.url "/v1/user-auth-credential/whoami" then
    Ok
      {
        T.status = whoami_status;
        headers = [];
        body = whoami_body whoami_account;
      }
  else Error ("unexpected request " ^ req.T.meth ^ " " ^ req.T.url)

let hydration_of send getenv = MG.default_hydration ~send ~getenv ()

let config_of home = MG.auth_config_default home

let single_login_only manager =
  ST.policy_set_enabled (MS.manager_saved_account_policy manager) true;
  (not (MS.supports_saved_accounts manager))
  &&
  match MS.saved_accounts manager with Error _ -> true | Ok _ -> false

(* ---------- stored ChatGPT auth file fixture ---------- *)

let fake_id_jwt ~plan_type ~account_id =
  let auth_claims =
    [ ("chatgpt_user_id", J.str "user-12345"); ("user_id", J.str "user-12345") ]
  in
  let auth_claims =
    match plan_type with
    | Some plan -> auth_claims @ [ ("chatgpt_plan_type", J.str plan) ]
    | None -> auth_claims
  in
  let auth_claims =
    match account_id with
    | Some account -> auth_claims @ [ ("chatgpt_account_id", J.str account) ]
    | None -> auth_claims
  in
  let payload =
    J.to_string
      (J.obj
         [
           ("email", J.str "user@example.com");
           ("email_verified", J.bool true);
           ("https://api.openai.com/auth", J.obj auth_claims);
         ])
  in
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode payload ^ "." ^ U.base64url_encode "sig"

let write_auth_file home ~plan_type ~account_id =
  let jwt = fake_id_jwt ~plan_type ~account_id in
  let doc =
    J.obj
      [
        ("OPENAI_API_KEY", J.null);
        ( "tokens",
          J.obj
            [
              ("id_token", J.str jwt);
              ("access_token", J.str "test-access-token");
              ("refresh_token", J.str "test-refresh-token");
            ] );
        ("last_refresh", J.str (U.rfc3339_of_epoch (Unix.gettimeofday ())));
      ]
  in
  write_file (auth_file home) (J.to_string doc);
  jwt

let load_stored home =
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  let result =
    MG.load_auth ~hydration ~getenv:empty_env ~codex_home:home
      ~enable_codex_api_key_env:false ~store_mode:M.File
      ~allowed_login_methods:None ~forced_workspace_id:None
      ~chatgpt_base_url:None ~keyring_kind:M.Direct
      ~agent_identity_authapi_base_url:None ~cached_auth:None
      ~allowed_auth_modes:None ()
  in
  (result, requests)

let must_auth = function Ok (Some auth) -> auth | _ -> failwith "auth load"

(* ---------- header / login writes ---------- *)

let probe_header_account_id () =
  let cases =
    [
      (Some allowed_workspace, Some allowed_workspace);
      (None, None);
      (Some "", None);
      (Some " account ", None);
      (Some "\xff", None);
    ]
  in
  List.for_all
    (fun (header, expected) ->
      let headers =
        match header with
        | Some value -> [ ("chatgpt-account-id", value) ]
        | None -> []
      in
      MG.get_account_id (MG.Auth_headers headers) = expected)
    cases

let login_api_key_rows = [ "sk-new"; "sk-proj-fedramp-synthetic-test-key"; "sk-svcacct-fedramp-synthetic-test-key" ]

let probe_login_api_key_overwrites () =
  let home = fresh_home () in
  List.for_all
    (fun api_key ->
      write_file (auth_file home)
        (J.to_string
           (J.obj
              [
                ("OPENAI_API_KEY", J.str "sk-old");
                ( "tokens",
                  J.obj
                    [
                      ("id_token", J.str "stale.header.payload");
                      ("access_token", J.str "stale-access");
                      ("refresh_token", J.str "stale-refresh");
                      ("account_id", J.str "stale-acc");
                    ] );
              ]));
      match
        MG.login_with_api_key ~codex_home:home ~api_key ~store_mode:M.File
          ~keyring_kind:M.default_auth_keyring_backend_kind
      with
      | Error _ -> false
      | Ok () -> (
          match
            MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
              ~keyring_kind:M.default_auth_keyring_backend_kind
          with
          | Ok (Some auth) ->
              auth.A.openai_api_key = Some api_key && auth.A.tokens = None
          | _ -> false))
    login_api_key_rows

let probe_login_agent_jwt () =
  let home = fresh_home () in
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:fixture.jwt ~store_mode:M.File ~forced_workspace_id:None
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () -> (
      match
        MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
          ~keyring_kind:M.default_auth_keyring_backend_kind
      with
      | Ok (Some auth) ->
          auth.A.auth_mode = Some A.Agent_identity
          && auth.A.agent_identity = Some (J.str fixture.jwt)
          && auth.A.tokens = None && auth.A.openai_api_key = None
          && request_urls requests
             = [
                 ( "GET",
                   "https://chatgpt.example/backend-api/wham/agent-identities/jwks"
                 );
               ]
      | _ -> false)

let probe_login_agent_mismatch () =
  let home = fresh_home () in
  let fixture =
    agent_fixture ~account_id:disallowed_workspace ~plan_type:"pro"
  in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:fixture.jwt ~store_mode:M.File
      ~forced_workspace_id:(Some [ allowed_workspace ])
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok () -> false
  | Error e ->
      e.ST.kind = "PermissionDenied"
      && not (Sys.file_exists (auth_file home))
      && !requests = []

let staging_env authapi jwks =
  getenv_of
    [
      ("CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL", authapi);
      ("CODEX_AGENT_IDENTITY_JWKS_BASE_URL", jwks);
    ]

let probe_staging_overrides () =
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ~task_id:"task-id" ()) in
  let getenv =
    staging_env "https://authapi.example/api/accounts/"
      "https://jwks.example/api/codex/"
  in
  let hydration = hydration_of send getenv in
  match
    MG.from_agent_identity_jwt ~hydration ~getenv ~jwt:fixture.jwt
      ~chatgpt_base_url:(Some (AI.environment_chatgpt_base_url AI.Staging))
      ()
  with
  | Ok auth ->
      MG.run_task_id auth = Some "task-id"
      && request_urls requests
         = [
             ("GET", "https://jwks.example/api/codex/agent-identities/jwks");
             ( "POST",
               "https://authapi.example/api/accounts/v1/agent/agent-runtime-id/task/register"
             );
           ]
  | Error _ -> false

let probe_staging_launcher () =
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ~task_id:"task-id" ()) in
  let jwks_base = "https://jwks.example/api/codex" in
  let getenv =
    staging_env "https://authapi.example/api/accounts" jwks_base
  in
  let hydration = hydration_of send getenv in
  match
    MG.from_agent_identity_jwt ~hydration ~getenv ~jwt:fixture.jwt
      ~chatgpt_base_url:(Some jwks_base) ()
  with
  | Ok auth ->
      MG.run_task_id auth = Some "task-id"
      && request_urls requests
         = [
             ("GET", "https://jwks.example/api/codex/agent-identities/jwks");
             ( "POST",
               "https://authapi.example/api/accounts/v1/agent/agent-runtime-id/task/register"
             );
           ]
  | Error _ -> false

let environment_error =
  "Agent Identity only supports production and staging ChatGPT environments"

let probe_authapi_override_validation () =
  let getenv =
    staging_env "https://authapi.example/api/accounts"
      "https://jwks.example/api/codex"
  in
  match
    M.agent_identity_authapi_base_url ~getenv
      ~chatgpt_base_url:(Some "https://attacker.example/backend-api")
      ()
  with
  | Error message -> message = environment_error
  | Ok _ -> false

let probe_custom_jwks_requires_authapi () =
  let jwks_base = "https://jwks.example/api/codex" in
  let getenv = getenv_of [ ("CODEX_AGENT_IDENTITY_JWKS_BASE_URL", jwks_base) ] in
  match
    M.agent_identity_authapi_base_url ~getenv
      ~chatgpt_base_url:(Some jwks_base) ()
  with
  | Error message -> message = environment_error
  | Ok _ -> false

let probe_jwks_override_validation () =
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ()) in
  let getenv =
    getenv_of
      [ ("CODEX_AGENT_IDENTITY_JWKS_BASE_URL", "https://jwks.example/api/codex") ]
  in
  let hydration = hydration_of send getenv in
  match
    MG.verified_record_from_jwt ~hydration ~jwt:fixture.jwt
      ~chatgpt_base_url:"https://attacker.example/backend-api"
  with
  | Error e -> e.ST.message = environment_error && !requests = []
  | Ok _ -> false

let probe_stored_agent_jwt () =
  let home = fresh_home () in
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ~task_id:"task-id" ()) in
  let hydration = hydration_of send empty_env in
  let stored =
    {
      A.empty_auth with
      A.auth_mode = Some A.Agent_identity;
      agent_identity = Some (J.str fixture.jwt);
    }
  in
  match
    MG.save_auth ~codex_home:home ~auth:stored ~store_mode:M.File
      ~keyring_kind:M.Direct
  with
  | Error _ -> false
  | Ok () -> (
      match
        MG.load_auth ~hydration ~getenv:empty_env ~codex_home:home
          ~enable_codex_api_key_env:false ~store_mode:M.File
          ~allowed_login_methods:None ~forced_workspace_id:None
          ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
          ~keyring_kind:M.Direct
          ~agent_identity_authapi_base_url:(Some "https://authapi.example")
          ~cached_auth:None ~allowed_auth_modes:None ()
      with
      | Ok (Some auth) ->
          let manager =
            MS.manager_from_auth_for_testing ~hydration ~send auth
          in
          single_login_only manager
          && MG.run_task_id auth = Some "task-id"
          && (match
                MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
                  ~keyring_kind:M.Direct
              with
             | Ok (Some doc) -> doc.A.agent_identity = Some (J.str fixture.jwt)
             | _ -> false)
          && request_urls requests
             = [
                 ( "GET",
                   "https://chatgpt.example/backend-api/wham/agent-identities/jwks"
                 );
                 ( "POST",
                   "https://authapi.example/v1/agent/agent-runtime-id/task/register"
                 );
               ]
      | _ -> false)

let pat_env =
  getenv_of [ ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example") ]

let probe_login_pat_only () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send pat_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:"at-login-test" ~store_mode:M.File
      ~forced_workspace_id:(Some [ allowed_workspace ]) ~chatgpt_base_url:None
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () -> (
      match
        MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
          ~keyring_kind:M.default_auth_keyring_backend_kind
      with
      | Ok (Some auth) ->
          auth.A.auth_mode = None && auth.A.openai_api_key = None
          && auth.A.tokens = None && auth.A.last_refresh = None
          && auth.A.agent_identity = None
          && auth.A.personal_access_token = Some "at-login-test"
          && auth.A.bedrock_api_key = None
          && auth.A.bedrock_access_keys = None
          && ST.resolved_mode auth = A.Personal_access_token
          && (match J.of_string (read_file (auth_file home)) with
             | Ok (J.Obj fields) -> not (List.mem_assoc "auth_mode" fields)
             | _ -> false)
          && (match !requests with
             | [ request ] ->
                 request.cap_meth = "GET"
                 && request.cap_url
                    = "https://authapi.example/v1/user-auth-credential/whoami"
                 && header_of request "authorization"
                    = Some "Bearer at-login-test"
             | _ -> false)
      | _ -> false)

let probe_login_pat_mismatch () =
  let home = fresh_home () in
  let send, requests =
    capturing_send (auth_handler ~whoami_account:disallowed_workspace ())
  in
  let hydration = hydration_of send pat_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:"at-workspace-mismatch" ~store_mode:M.File
      ~forced_workspace_id:(Some [ allowed_workspace ]) ~chatgpt_base_url:None
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok () -> false
  | Error e ->
      e.ST.kind = "PermissionDenied"
      && not (Sys.file_exists (auth_file home))
      && List.length !requests = 1

let probe_login_pat_invalid () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ~whoami_status:403 ()) in
  let hydration = hydration_of send pat_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:"at-invalid-login" ~store_mode:M.File
      ~forced_workspace_id:None ~chatgpt_base_url:None
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok () -> false
  | Error e ->
      e.ST.kind = "Other"
      && not (Sys.file_exists (auth_file home))
      && List.length !requests = 1

let probe_login_invalid_jwt () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:"not-a-jwt" ~store_mode:M.File ~forced_workspace_id:None
      ~chatgpt_base_url:None
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok () -> false
  | Error e ->
      e.ST.kind = "Other"
      && not (Sys.file_exists (auth_file home))
      && !requests = []

let probe_login_unsigned_jwt () =
  let home = fresh_home () in
  let jwt = unsigned_agent_jwt ~account_id:allowed_workspace in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home ~access_token:jwt
      ~store_mode:M.File ~forced_workspace_id:None
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok () -> false
  | Error _ ->
      not (Sys.file_exists (auth_file home))
      && request_urls requests
         = [
             ( "GET",
               "https://chatgpt.example/backend-api/wham/agent-identities/jwks"
             );
           ]

let probe_missing_auth () =
  let home = fresh_home () in
  match load_stored home with Ok None, _ -> true | _ -> false

let probe_pro_account () =
  let home = fresh_home () in
  let jwt =
    write_auth_file home ~plan_type:(Some "pro") ~account_id:None
  in
  match load_stored home with
  | Ok (Some auth), _ ->
      MG.api_key_of auth = None
      && MG.auth_mode auth = A.Chatgpt
      && MG.get_chatgpt_user_id auth = Some "user-12345"
      &&
      (match MG.get_current_auth_json auth with
      | Some doc ->
          doc.A.last_refresh <> None && doc.A.auth_mode = None
          && doc.A.openai_api_key = None && doc.A.agent_identity = None
          && doc.A.personal_access_token = None
          && doc.A.bedrock_api_key = None
          && doc.A.bedrock_access_keys = None
          &&
          (match doc.A.tokens with
          | Some tokens ->
              tokens.A.id_token.A.email = Some "user@example.com"
              && tokens.A.id_token.A.chatgpt_plan_type
                 = Some (A.Known A.Pro)
              && tokens.A.id_token.A.chatgpt_user_id = Some "user-12345"
              && tokens.A.id_token.A.chatgpt_account_id = None
              && tokens.A.id_token.A.chatgpt_account_is_fedramp = false
              && tokens.A.id_token.A.raw_jwt = jwt
              && tokens.A.access_token = "test-access-token"
              && tokens.A.refresh_token = "test-refresh-token"
              && tokens.A.oauth_provenance = None
              && tokens.A.login_owner_id = None
              && tokens.A.account_id = None
          | None -> false)
      | None -> false)
  | _ -> false

let api_key_load_rows = [ ("sk-test-key", false); ("sk-proj-fedramp-synthetic-test-key", true); ("sk-svcacct-fedramp-synthetic-test-key", true); ("sk-proj-synthetic-test-key", false); ("sk-svcacct-synthetic-test-key", false); ("sk-proj-fedramp", false); ("sk-svcacct-fedrampish-test-key", false); ("sk-proj-FEDRAMP-test-key", false); ("sk-admin-fedramp-test-key", false); ("other-sk-proj-fedramp-test-key", false) ]

let probe_loads_api_key () =
  let home = fresh_home () in
  List.for_all
    (fun (api_key, expected_fedramp) ->
      write_file (auth_file home)
        (J.to_string
           (J.obj
              [
                ("OPENAI_API_KEY", J.str api_key);
                ("tokens", J.null);
                ("last_refresh", J.null);
              ]));
      match load_stored home with
      | Ok (Some auth), _ ->
          MG.auth_mode auth = A.Api_key
          && MG.api_key_of auth = Some api_key
          && MG.get_token auth = Ok api_key
          && MG.is_fedramp_account auth = expected_fedramp
          && (match MG.get_token_data auth with Error _ -> true | Ok _ -> false)
      | _ -> false)
    api_key_load_rows

let probe_logout_missing () =
  let root = fresh_home () in
  let missing = Filename.concat root "missing" in
  MG.logout ~codex_home:missing ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind
  = Ok false
  && not (Sys.file_exists missing)

let probe_logout_removes () =
  let home = fresh_home () in
  let doc =
    {
      A.empty_auth with
      A.auth_mode = Some A.Api_key;
      openai_api_key = Some "sk-test";
    }
  in
  match
    MG.save_auth ~codex_home:home ~auth:doc ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () ->
      Sys.file_exists (auth_file home)
      && MG.logout ~codex_home:home ~store_mode:M.File
           ~keyring_kind:M.default_auth_keyring_backend_kind
         = Ok true
      && not (Sys.file_exists (auth_file home))

let probe_recovery_names () =
  let home = fresh_home () in
  let send, _requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  let managed =
    MS.manager_new ~hydration ~send ~getenv:empty_env (config_of home)
      ~enable_codex_api_key_env:false
  in
  let managed_recovery = MS.unauthorized_recovery_new managed in
  let external_manager =
    MS.manager_from_api_key ~hydration ~send ~api_key:"sk-test"
      ~codex_home:home
  in
  let external_recovery = MS.unauthorized_recovery_new external_manager in
  MS.recovery_mode_name managed_recovery = "managed"
  && MS.recovery_step_name managed_recovery = "reload"
  && MS.recovery_mode_name external_recovery = "external"
  && MS.recovery_step_name external_recovery = "external_refresh"

(* ---------- config / env / manager policy ---------- *)

let test_source home : MG.auth_manager_config_source =
  {
    src_codex_home = home;
    src_store_mode = M.File;
    src_keyring_kind = M.Direct;
    src_forced_login_method = Some MG.Forced_chatgpt;
    src_forced_workspace_id = Some [ "forced-workspace" ];
    src_managed_policy =
      {
        MG.policy_allowed_login_methods = Some [ MG.Forced_chatgpt ];
        policy_allowed_chatgpt_workspaces =
          Some [ "forced-workspace"; "managed-workspace" ];
      };
    src_chatgpt_base_url = "https://chatgpt-staging.com/backend-api";
  }

let probe_auth_config_from () =
  let home = fresh_home () in
  let config = MG.auth_config_from (test_source home) in
  config.MG.cfg_codex_home = home && config.MG.cfg_store_mode = M.File
  && config.MG.cfg_keyring_kind = M.Direct
  && config.MG.cfg_forced_login_method = Some MG.Forced_chatgpt
  && config.MG.cfg_chatgpt_base_url
     = Some "https://chatgpt-staging.com/backend-api"
  && config.MG.cfg_forced_workspace_id = Some [ "forced-workspace" ]
  && config.MG.cfg_managed_policy.MG.policy_allowed_login_methods
     = Some [ MG.Forced_chatgpt ]
  && config.MG.cfg_managed_policy.MG.policy_allowed_chatgpt_workspaces
     = Some [ "forced-workspace"; "managed-workspace" ]

let probe_shared_prefers_workload () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ()) in
  let getenv =
    getenv_of
      [
        ("CODEX_ACCESS_TOKEN", "at-explicit");
        ("OPENAI_FEDERATION_RULE_ID", "rule-one");
      ]
  in
  let hydration = hydration_of send getenv in
  match
    MS.shared_from_config ~hydration ~send ~getenv (test_source home)
      ~enable_codex_api_key_env:false
  with
  | Error e ->
      contains e.ST.message "OPENAI_IDENTITY_TOKEN_FILE" && !requests = []
  | Ok _ -> false

let probe_env_agent_token () =
  let home = fresh_home () in
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ~task_id:"task-123" ()) in
  let getenv = getenv_of [ ("CODEX_ACCESS_TOKEN", fixture.jwt) ] in
  let hydration = hydration_of send getenv in
  match
    MG.load_auth ~hydration ~getenv ~codex_home:home
      ~enable_codex_api_key_env:false ~store_mode:M.File
      ~allowed_login_methods:None ~forced_workspace_id:None
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~keyring_kind:M.Direct
      ~agent_identity_authapi_base_url:(Some "https://authapi.example")
      ~cached_auth:None ~allowed_auth_modes:None ()
  with
  | Ok (Some auth) ->
      let expected =
        { fixture.record with M.task_id = Some "task-123" }
      in
      MG.agent_identity_record_of_auth auth = Some expected
      && MG.run_task_id auth = Some "task-123"
      && not (Sys.file_exists (auth_file home))
      && request_urls requests
         = [
             ( "GET",
               "https://chatgpt.example/backend-api/wham/agent-identities/jwks"
             );
             ( "POST",
               "https://authapi.example/v1/agent/agent-runtime-id/task/register"
             );
           ]
  | _ -> false

let probe_env_pat_token () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ()) in
  let getenv =
    getenv_of
      [
        ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example");
        ("CODEX_ACCESS_TOKEN", "at-env-test");
      ]
  in
  let hydration = hydration_of send getenv in
  let modes_ok =
    List.for_all
      (fun store_mode ->
        match
          MG.load_auth ~hydration ~getenv ~codex_home:home
            ~enable_codex_api_key_env:false ~store_mode
            ~allowed_login_methods:None ~forced_workspace_id:None
            ~chatgpt_base_url:None
            ~keyring_kind:M.default_auth_keyring_backend_kind
            ~agent_identity_authapi_base_url:None ~cached_auth:None
            ~allowed_auth_modes:None ()
        with
        | Ok (Some auth) ->
            MG.api_auth_mode auth = A.Personal_access_token
            && MG.get_token auth = Ok "at-env-test"
            && MG.get_account_id auth = Some allowed_workspace
            && MG.get_chatgpt_user_id auth = Some "user-123"
            && MG.get_account_email auth = Some "user@example.com"
            && MG.account_plan_type auth = Some (A.Known A.Business)
            && MG.is_fedramp_account auth
            &&
            let config =
              {
                (config_of home) with
                MG.cfg_store_mode = store_mode;
              }
            in
            List.for_all
              (fun workspace ->
                let config =
                  {
                    config with
                    MG.cfg_forced_workspace_id = Some [ workspace ];
                  }
                in
                match
                  MG.config_load_auth_with_cached ~hydration ~getenv config
                    ~enable_codex_api_key_env:false
                    ~allowed_auth_modes:(Some [ A.Personal_access_token ])
                    ~cached_auth:(Some auth)
                with
                | Ok (Some cached) ->
                    workspace = allowed_workspace && MG.auth_equal cached auth
                | Ok None -> workspace <> allowed_workspace
                | Error _ -> false)
              [ allowed_workspace; disallowed_workspace ]
        | _ -> false)
      [ M.File; M.Ephemeral ]
  in
  modes_ok
  && not (Sys.file_exists (auth_file home))
  && List.length !requests = 2
  && List.for_all
       (fun request ->
         header_of request "authorization" = Some "Bearer at-env-test")
       !requests

let manager_of ~send ~getenv config =
  let hydration = hydration_of send getenv in
  MS.manager_new ~hydration ~send ~getenv config
    ~enable_codex_api_key_env:false

let probe_manager_env_pat_mismatch () =
  let home = fresh_home () in
  let send, requests =
    capturing_send (auth_handler ~whoami_account:disallowed_workspace ())
  in
  let getenv =
    getenv_of
      [
        ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example");
        ("CODEX_ACCESS_TOKEN", "at-env-workspace-mismatch");
      ]
  in
  let config =
    {
      (config_of home) with
      MG.cfg_forced_workspace_id = Some [ allowed_workspace ];
    }
  in
  let manager = manager_of ~send ~getenv config in
  MS.manager_auth manager = None && List.length !requests = 1

let probe_manager_stored_pat_mismatch () =
  let send, requests =
    capturing_send (auth_handler ~whoami_account:disallowed_workspace ())
  in
  let getenv =
    getenv_of [ ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example") ]
  in
  let hydration = hydration_of send getenv in
  let modes_ok =
    List.for_all
      (fun store_mode ->
        let home = fresh_home () in
        match
          MG.login_with_access_token ~hydration ~codex_home:home
            ~access_token:"at-stored-workspace-mismatch" ~store_mode
            ~forced_workspace_id:None ~chatgpt_base_url:None
            ~keyring_kind:M.default_auth_keyring_backend_kind
        with
        | Error _ -> false
        | Ok () ->
            let config =
              {
                (config_of home) with
                MG.cfg_store_mode = store_mode;
                cfg_forced_workspace_id = Some [ allowed_workspace ];
              }
            in
            let manager = manager_of ~send ~getenv config in
            MS.manager_auth manager = None)
      [ M.File; M.Ephemeral ]
  in
  modes_ok && List.length !requests = 4

let probe_pat_no_recovery () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ()) in
  let getenv =
    getenv_of
      [
        ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example");
        ("CODEX_ACCESS_TOKEN", "at-no-unauthorized-recovery");
      ]
  in
  let manager = manager_of ~send ~getenv (config_of home) in
  let recovery = MS.unauthorized_recovery_new manager in
  single_login_only manager
  && not (MS.recovery_has_next recovery)
  && MS.recovery_unavailable_reason recovery = "not_refreshable_auth"
  && (match MS.refresh_token_from_authority manager with
     | Ok () -> true
     | Error _ -> false)
  && List.length !requests = 1

let probe_api_key_env_precedence () =
  let home = fresh_home () in
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let send, requests = capturing_send (auth_handler ()) in
  let getenv =
    getenv_of
      [ ("CODEX_ACCESS_TOKEN", fixture.jwt); ("CODEX_API_KEY", "sk-env") ]
  in
  let hydration = hydration_of send getenv in
  match
    MG.load_auth ~hydration ~getenv ~codex_home:home
      ~enable_codex_api_key_env:true ~store_mode:M.File
      ~allowed_login_methods:None ~forced_workspace_id:None
      ~chatgpt_base_url:None ~keyring_kind:M.Direct
      ~agent_identity_authapi_base_url:None ~cached_auth:None
      ~allowed_auth_modes:None ()
  with
  | Ok (Some auth) -> MG.api_key_of auth = Some "sk-env" && !requests = []
  | _ -> false

let enforce ~send ~getenv config =
  let hydration = hydration_of send getenv in
  MG.enforce_login_restrictions ~hydration ~getenv config

let probe_enforce_method_mismatch () =
  let home = fresh_home () in
  let send, _requests = capturing_send (auth_handler ()) in
  match
    MG.login_with_api_key ~codex_home:home ~api_key:"sk-test"
      ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () ->
      let config =
        {
          (config_of home) with
          MG.cfg_forced_login_method = Some MG.Forced_chatgpt;
        }
      in
      (match enforce ~send ~getenv:empty_env config with
      | Error e ->
          contains e.ST.message "ChatGPT login is required"
          && not (Sys.file_exists (auth_file home))
      | Ok () -> false)

let probe_manager_disallowed_stored_external () =
  let home = fresh_home () in
  let send, _requests = capturing_send (auth_handler ()) in
  match
    MG.login_with_api_key ~codex_home:home ~api_key:"sk-test"
      ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () ->
      let config =
        {
          (config_of home) with
          MG.cfg_managed_policy =
            {
              MG.managed_auth_policy_default with
              MG.policy_allowed_login_methods = Some [ MG.Forced_chatgpt ];
            };
        }
      in
      let hydration = hydration_of send empty_env in
      (match
         MS.shared_from_auth_config ~hydration ~send ~getenv:empty_env config
           ~enable_codex_api_key_env:false
       with
      | Error _ -> false
      | Ok manager ->
          MS.manager_auth manager = None
          &&
          (match
             MS.set_external_auth manager
               (MS.fixed_api_key_external_auth (MG.from_api_key "sk-external"))
           with
          | Error _ -> true
          | Ok () -> false))

let probe_api_only_before_hydration () =
  let home = fresh_home () in
  let send, requests = capturing_send (auth_handler ()) in
  let getenv =
    getenv_of
      [
        ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example");
        ("CODEX_ACCESS_TOKEN", "at-rejected");
      ]
  in
  let config =
    {
      (config_of home) with
      MG.cfg_managed_policy =
        {
          MG.managed_auth_policy_default with
          MG.policy_allowed_login_methods = Some [ MG.Forced_api ];
        };
    }
  in
  let hydration = hydration_of send getenv in
  match
    MS.shared_from_auth_config ~hydration ~send ~getenv config
      ~enable_codex_api_key_env:false
  with
  | Ok manager -> MS.manager_auth manager = None && !requests = []
  | Error _ -> false

let probe_workspace_agent_before_hydration () =
  let home = fresh_home () in
  let fixture =
    agent_fixture ~account_id:disallowed_workspace ~plan_type:"pro"
  in
  let send, requests = capturing_send (auth_handler ()) in
  let policy =
    {
      MG.managed_auth_policy_default with
      MG.policy_allowed_chatgpt_workspaces = Some [ allowed_workspace ];
    }
  in
  let config = { (config_of home) with MG.cfg_managed_policy = policy } in
  let env_getenv =
    getenv_of
      [
        ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example");
        ("CODEX_ACCESS_TOKEN", fixture.jwt);
      ]
  in
  let hydration = hydration_of send env_getenv in
  let env_ok =
    match
      MS.shared_from_auth_config ~hydration ~send ~getenv:env_getenv config
        ~enable_codex_api_key_env:false
    with
    | Ok manager -> MS.manager_auth manager = None
    | Error _ -> false
  in
  let stored_ok =
    List.for_all
      (fun material ->
        let doc =
          {
            A.empty_auth with
            A.auth_mode = Some A.Agent_identity;
            agent_identity = Some material;
          }
        in
        match
          MG.save_auth ~codex_home:home ~auth:doc ~store_mode:M.File
            ~keyring_kind:M.Direct
        with
        | Error _ -> false
        | Ok () -> (
            let getenv =
              getenv_of
                [ ("CODEX_AUTHAPI_BASE_URL", "https://authapi.example") ]
            in
            let hydration = hydration_of send getenv in
            match
              MS.shared_from_auth_config ~hydration ~send ~getenv config
                ~enable_codex_api_key_env:false
            with
            | Ok manager -> MS.manager_auth manager = None
            | Error _ -> false))
      [
        J.str fixture.jwt;
        M.agent_identity_record_to_json fixture.record;
      ]
  in
  env_ok && stored_ok && !requests = []

let probe_workspace_selected_account () =
  let home = fresh_home () in
  ignore
    (write_auth_file home ~plan_type:(Some "pro")
       ~account_id:(Some allowed_workspace));
  let doc =
    match J.of_string (read_file (auth_file home)) with
    | Ok (J.Obj fields) -> fields
    | _ -> failwith "auth doc"
  in
  let tokens =
    match List.assoc_opt "tokens" doc with
    | Some (J.Obj fields) ->
        J.obj (fields @ [ ("account_id", J.str disallowed_workspace) ])
    | _ -> failwith "tokens"
  in
  let doc =
    List.map
      (fun (name, value) -> if name = "tokens" then (name, tokens) else (name, value))
      doc
  in
  write_file (auth_file home) (J.to_string (J.obj doc));
  let send, _requests = capturing_send (auth_handler ()) in
  let config =
    {
      (config_of home) with
      MG.cfg_forced_workspace_id = Some [ allowed_workspace ];
    }
  in
  let hydration = hydration_of send empty_env in
  match
    MS.shared_from_auth_config ~hydration ~send ~getenv:empty_env config
      ~enable_codex_api_key_env:false
  with
  | Ok manager -> MS.manager_auth manager = None
  | Error _ -> false

let probe_enforce_workspace_mismatch () =
  let home = fresh_home () in
  ignore
    (write_auth_file home ~plan_type:(Some "pro")
       ~account_id:(Some disallowed_workspace));
  let send, _requests = capturing_send (auth_handler ()) in
  let config =
    {
      (config_of home) with
      MG.cfg_forced_workspace_id = Some [ allowed_workspace ];
    }
  in
  match enforce ~send ~getenv:empty_env config with
  | Error e ->
      contains e.ST.message
        (Printf.sprintf "workspace(s) %s" allowed_workspace)
      && not (Sys.file_exists (auth_file home))
  | Ok () -> false

let probe_enforce_pat_workspace_mismatch () =
  let home = fresh_home () in
  let send, requests =
    capturing_send (auth_handler ~whoami_account:disallowed_workspace ())
  in
  let hydration = hydration_of send pat_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home
      ~access_token:"at-workspace-mismatch" ~store_mode:M.File
      ~forced_workspace_id:None ~chatgpt_base_url:None
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () ->
      let config =
        {
          (config_of home) with
          MG.cfg_forced_workspace_id = Some [ allowed_workspace ];
        }
      in
      (match enforce ~send ~getenv:pat_env config with
      | Error e ->
          contains e.ST.message
            (Printf.sprintf "current credentials belong to %s"
               disallowed_workspace)
          && not (Sys.file_exists (auth_file home))
          && List.length !requests = 2
      | Ok () -> false)

let probe_enforce_matching_workspace () =
  let home = fresh_home () in
  ignore
    (write_auth_file home ~plan_type:(Some "pro")
       ~account_id:(Some allowed_workspace));
  let send, _requests = capturing_send (auth_handler ()) in
  let config =
    {
      (config_of home) with
      MG.cfg_forced_workspace_id = Some [ allowed_workspace ];
    }
  in
  enforce ~send ~getenv:empty_env config = Ok ()
  && Sys.file_exists (auth_file home)

let probe_enforce_any_workspace () =
  let home = fresh_home () in
  ignore
    (write_auth_file home ~plan_type:(Some "pro")
       ~account_id:(Some allowed_workspace));
  let send, _requests = capturing_send (auth_handler ()) in
  let config =
    {
      (config_of home) with
      MG.cfg_forced_workspace_id =
        Some [ second_workspace; allowed_workspace ];
    }
  in
  enforce ~send ~getenv:empty_env config = Ok ()

let probe_enforce_agent_workspace_mismatch () =
  let home = fresh_home () in
  let fixture =
    agent_fixture ~account_id:disallowed_workspace ~plan_type:"pro"
  in
  let send, requests = capturing_send (auth_handler ~task_id:"task-123" ()) in
  let doc =
    {
      A.empty_auth with
      A.auth_mode = Some A.Agent_identity;
      agent_identity = Some (J.str fixture.jwt);
    }
  in
  match
    MG.save_auth ~codex_home:home ~auth:doc ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () ->
      let config =
        {
          (config_of home) with
          MG.cfg_keyring_kind = M.Direct;
          cfg_chatgpt_base_url =
            Some "https://chatgpt.example/backend-api";
          cfg_forced_workspace_id = Some [ allowed_workspace ];
        }
      in
      let hydration = hydration_of send empty_env in
      (match
         MG.enforce_login_restrictions_with_agent_identity_authapi_base_url
           ~hydration ~getenv:empty_env config
           ~agent_identity_authapi_base_url:(Some "https://authapi.example")
       with
      | Error e ->
          contains e.ST.message
            (Printf.sprintf "current credentials belong to %s"
               disallowed_workspace)
          && not (Sys.file_exists (auth_file home))
          && request_urls requests
             = [
                 ( "GET",
                   "https://chatgpt.example/backend-api/wham/agent-identities/jwks"
                 );
                 ( "POST",
                   "https://authapi.example/v1/agent/agent-runtime-id/task/register"
                 );
               ]
      | Ok () -> false)

let probe_enforce_api_key_workspace_set () =
  let home = fresh_home () in
  let send, _requests = capturing_send (auth_handler ()) in
  match
    MG.login_with_api_key ~codex_home:home ~api_key:"sk-test"
      ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Error _ -> false
  | Ok () ->
      let config =
        {
          (config_of home) with
          MG.cfg_forced_workspace_id = Some [ allowed_workspace ];
        }
      in
      enforce ~send ~getenv:empty_env config = Ok ()
      && Sys.file_exists (auth_file home)

let probe_enforce_env_api_key_blocked () =
  let home = fresh_home () in
  let send, _requests = capturing_send (auth_handler ()) in
  let getenv = getenv_of [ ("CODEX_API_KEY", "sk-env") ] in
  let config =
    {
      (config_of home) with
      MG.cfg_forced_login_method = Some MG.Forced_chatgpt;
    }
  in
  match enforce ~send ~getenv config with
  | Error e ->
      contains e.ST.message
        "ChatGPT login is required, but an API key is currently being used."
  | Ok () -> false

(* ---------- plan mapping / failed logout ---------- *)

let probe_agent_plan_alias raw expected =
  let fixture = agent_fixture ~account_id:"account-id" ~plan_type:raw in
  let send, requests = capturing_send (auth_handler ~task_id:"task-123" ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.from_agent_identity_jwt_with_authapi_base_url ~hydration
      ~jwt:fixture.jwt
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~authapi_base_url:"https://authapi.example"
  with
  | Ok auth ->
      MG.account_plan_type auth = Some expected
      && List.length !requests = 2
  | Error _ -> false

let probe_plan_of_file plan_type expected =
  let home = fresh_home () in
  ignore (write_auth_file home ~plan_type ~account_id:None);
  match load_stored home with
  | Ok (Some auth), _ -> MG.account_plan_type auth = Some expected
  | _ -> false

let probe_failed_logout_external () =
  let home = fresh_home () in
  let send, _requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MS.shared_from_auth_config ~hydration ~send ~getenv:empty_env
      (config_of home) ~enable_codex_api_key_env:false
  with
  | Error _ -> false
  | Ok manager ->
      write_file (auth_file home) "{\"OPENAI_API_KEY\":\"stored\"}";
      Unix.mkdir (Filename.concat home "auth.json.lock") 0o700;
      (match
         MS.set_external_auth manager
           (MS.fixed_api_key_external_auth (MG.from_api_key "selected"))
       with
      | Error _ -> false
      | Ok () ->
          List.for_all
            (fun revoke ->
              let result =
                if revoke then MS.manager_logout_with_revoke manager
                else MS.manager_logout manager
              in
              (match result with Error _ -> true | Ok _ -> false)
              && MS.has_external_auth manager
              &&
              match MS.auth_cached manager with
              | Some auth -> MG.api_key_of auth = Some "selected"
              | None -> false)
            [ false; true ])

(* ---------- extra negative probes ---------- *)

let probe_extra_tampered_jwt () =
  let home = fresh_home () in
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let jwt =
    let n = String.length fixture.jwt in
    let replacement = if fixture.jwt.[n - 2] = 'A' then 'B' else 'A' in
    String.sub fixture.jwt 0 (n - 2)
    ^ String.make 1 replacement
    ^ String.sub fixture.jwt (n - 1) 1
  in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.login_with_access_token ~hydration ~codex_home:home ~access_token:jwt
      ~store_mode:M.File ~forced_workspace_id:None
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok () -> false
  | Error _ ->
      not (Sys.file_exists (auth_file home)) && List.length !requests = 1

let probe_extra_bad_agent_key () =
  let home = fresh_home () in
  let fixture = agent_fixture ~account_id:allowed_workspace ~plan_type:"pro" in
  let record = { fixture.record with M.agent_private_key = "not-a-key" } in
  let doc =
    {
      A.empty_auth with
      A.auth_mode = Some A.Agent_identity;
      agent_identity = Some (M.agent_identity_record_to_json record);
    }
  in
  let send, requests = capturing_send (auth_handler ()) in
  let hydration = hydration_of send empty_env in
  match
    MG.save_auth ~codex_home:home ~auth:doc ~store_mode:M.File
      ~keyring_kind:M.Direct
  with
  | Error _ -> false
  | Ok () -> (
      match
        MG.load_auth ~hydration ~getenv:empty_env ~codex_home:home
          ~enable_codex_api_key_env:false ~store_mode:M.File
          ~allowed_login_methods:None ~forced_workspace_id:None
          ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
          ~keyring_kind:M.Direct
          ~agent_identity_authapi_base_url:(Some "https://authapi.example")
          ~cached_auth:None ~allowed_auth_modes:None ()
      with
      | Error _ -> !requests = []
      | Ok _ -> false)

let probes =
  [
    ("header_auth_exposes_a_valid_chatgpt_account_id", safe probe_header_account_id);
    ("login_with_api_key_overwrites_existing_auth_json", safe probe_login_api_key_overwrites);
    ("login_with_access_token_writes_agent_identity_jwt", safe probe_login_agent_jwt);
    ("login_with_access_token_rejects_agent_identity_workspace_mismatch", safe probe_login_agent_mismatch);
    ("agent_identity_jwt_uses_explicit_staging_endpoint_overrides", safe probe_staging_overrides);
    ("agent_identity_jwt_supports_existing_staging_launcher", safe probe_staging_launcher);
    ("agent_identity_authapi_override_preserves_chatgpt_environment_validation", safe probe_authapi_override_validation);
    ("agent_identity_custom_jwks_base_requires_explicit_authapi_override", safe probe_custom_jwks_requires_authapi);
    ("agent_identity_jwks_override_preserves_chatgpt_environment_validation", safe probe_jwks_override_validation);
    ("stored_agent_identity_jwt_keeps_auth_json_unchanged", safe probe_stored_agent_jwt);
    ("login_with_access_token_writes_only_personal_access_token", safe probe_login_pat_only);
    ("login_with_access_token_rejects_personal_access_token_workspace_mismatch", safe probe_login_pat_mismatch);
    ("login_with_access_token_rejects_invalid_personal_access_token", safe probe_login_pat_invalid);
    ("login_with_access_token_rejects_invalid_jwt", safe probe_login_invalid_jwt);
    ("login_with_access_token_rejects_unsigned_jwt", safe probe_login_unsigned_jwt);
    ("missing_auth_json_returns_none", safe probe_missing_auth);
    ("pro_account_with_no_api_key_uses_chatgpt_auth", safe probe_pro_account);
    ("loads_api_key_from_auth_json", safe probe_loads_api_key);
    ("logout_does_not_create_a_missing_file_store", safe probe_logout_missing);
    ("logout_removes_auth_file", safe probe_logout_removes);
    ("unauthorized_recovery_reports_mode_and_step_names", safe probe_recovery_names);
    ("auth_config_from_preserves_all_fields", safe probe_auth_config_from);
    ("shared_from_config_prefers_workload_identity_to_explicit_access_token", safe probe_shared_prefers_workload);
    ("load_auth_reads_access_token_from_env", safe probe_env_agent_token);
    ("load_auth_reads_personal_access_token_from_env", safe probe_env_pat_token);
    ("auth_manager_rejects_env_personal_access_token_workspace_mismatch", safe probe_manager_env_pat_mismatch);
    ("auth_manager_rejects_stored_personal_access_token_workspace_mismatch", safe probe_manager_stored_pat_mismatch);
    ("personal_access_token_does_not_offer_unauthorized_recovery", safe probe_pat_no_recovery);
    ("load_auth_keeps_codex_api_key_env_precedence", safe probe_api_key_env_precedence);
    ("enforce_login_restrictions_logs_out_for_method_mismatch", safe probe_enforce_method_mismatch);
    ("auth_manager_rejects_disallowed_stored_and_external_auth", safe probe_manager_disallowed_stored_external);
    ("api_only_policy_rejects_access_tokens_before_hydration", safe probe_api_only_before_hydration);
    ("workspace_policy_rejects_agent_identity_before_hydration", safe probe_workspace_agent_before_hydration);
    ("workspace_policy_checks_the_selected_request_account", safe probe_workspace_selected_account);
    ("enforce_login_restrictions_logs_out_for_workspace_mismatch", safe probe_enforce_workspace_mismatch);
    ("enforce_login_restrictions_logs_out_for_personal_access_token_workspace_mismatch", safe probe_enforce_pat_workspace_mismatch);
    ("enforce_login_restrictions_allows_matching_workspace", safe probe_enforce_matching_workspace);
    ("enforce_login_restrictions_allows_any_matching_workspace_in_list", safe probe_enforce_any_workspace);
    ("enforce_login_restrictions_logs_out_for_agent_identity_workspace_mismatch", safe probe_enforce_agent_workspace_mismatch);
    ("enforce_login_restrictions_allows_api_key_if_login_method_not_set_but_forced_chatgpt_workspace_id_is_set", safe probe_enforce_api_key_workspace_set);
    ("enforce_login_restrictions_blocks_env_api_key_when_chatgpt_required", safe probe_enforce_env_api_key_blocked);
    ("agent_identity_plan_type_maps_raw_enterprise_alias", safe (fun () -> probe_agent_plan_alias "hc" (A.Known A.Enterprise)));
    ("agent_identity_plan_type_maps_raw_education_alias", safe (fun () -> probe_agent_plan_alias "education" (A.Known A.Edu)));
    ("plan_type_maps_known_plan", safe (fun () -> probe_plan_of_file (Some "pro") (A.Known A.Pro)));
    ("plan_type_maps_self_serve_business_usage_based_plan", safe (fun () -> probe_plan_of_file (Some "self_serve_business_usage_based") (A.Known A.Self_serve_business_usage_based)));
    ("plan_type_maps_enterprise_cbp_usage_based_plan", safe (fun () -> probe_plan_of_file (Some "enterprise_cbp_usage_based") (A.Known A.Enterprise_cbp_usage_based)));
    ("plan_type_maps_unknown_to_unknown", safe (fun () -> probe_plan_of_file (Some "mystery-tier") (A.Unknown "unknown")));
    ("missing_plan_type_maps_to_unknown", safe (fun () -> probe_plan_of_file None (A.Unknown "unknown")));
    ("failed_logout_keeps_external_identity_selected", safe probe_failed_logout_external);
  ]

let extra_probes =
  [
    ("extra_tampered_agent_jwt_never_writes_auth_json", safe probe_extra_tampered_jwt);
    ("extra_bad_agent_private_key_fails_before_registration", safe probe_extra_bad_agent_key);
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
