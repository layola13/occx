(* Provider unit-test surface, round twenty-seven login/local
   remainder registry (37 cases: login agent-identity
   registration 6 from auth_tests.rs, device_code_login.rs 5,
   login_server_e2e.rs 9, ollama client/lib 9, lmstudio
   client 8; closes the login, ollama and lmstudio crates).
   Lion four-class split: pure semantic 4 (forced-workspace
   query shaping, find_lms fallback shaping, proxy-policy and
   custom-CA policy decisions), mock IO 33 (scripted send seam
   in the wiremock role, real loopback login server, temp
   homes, openssl-generated RS256 signing key whose private
   half never enters the tree), blocked 0 (the fallback-port
   case skips only when 1455/1457 are already occupied, as
   upstream), implementation detail 3 arms (connect timeout
   pinned as connect-only through a slow scripted response,
   proxy routing pinned at the send seam with the policy
   carried on the client, custom-CA validity injected at the
   connect seam).
   Negative rows are permanent: workspace mismatch and
   entitlement denial never persist credentials, unrecognized
   state metadata is rejected before code processing, a
   non-retryable registration is a hard failure with no stored
   record, JWT task-registration exhaustion stays strict, and
   an invalid custom CA under the system-proxy policy sends
   nothing. Synthetic values only. *)

module A = Codex_auth
module M = Codex_auth_modes
module MG = Codex_provider_auth_manager_execution_semantics
module LF = Codex_login_flow
module LP = Codex_local_providers_websocket
module AI = Codex_agent_identity
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let registry_count = 37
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
      (Printf.sprintf "occx-unit-login-local-%d-%d" (Unix.getpid ())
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
let empty_env _ = None

let fake_jwt claims =
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode (J.to_string claims)
  ^ "." ^ U.base64url_encode "sig"

let account_jwt account_id =
  fake_jwt
    (J.obj
       [
         ("email", J.str "user@example.com");
         ( "https://api.openai.com/auth",
           J.obj
             [
               ("chatgpt_plan_type", J.str "pro");
               ("chatgpt_account_id", J.str account_id);
               ("chatgpt_user_id", J.str "user-12345");
               ("user_id", J.str "user-12345");
             ] );
       ])

(* ---------- agent identity registration (auth_tests.rs) ---------- *)

let write_chatgpt_auth home ?login_owner_id () =
  let tokens =
    [
      ("id_token", J.str (account_jwt "account-123"));
      ("access_token", J.str "test-access-token");
      ("refresh_token", J.str "test-refresh-token");
    ]
  in
  let tokens =
    match login_owner_id with
    | Some owner -> tokens @ [ ("login_owner_id", J.str owner) ]
    | None -> tokens
  in
  write_file (auth_file home)
    (J.to_string
       (J.obj
          [
            ("OPENAI_API_KEY", J.null);
            ("tokens", J.obj tokens);
            ( "last_refresh",
              J.str (U.rfc3339_of_epoch (Unix.gettimeofday ())) );
          ]))

let load_chatgpt home send =
  let hydration = MG.default_hydration ~send ~getenv:empty_env () in
  match
    MG.load_auth ~hydration ~getenv:empty_env ~codex_home:home
      ~enable_codex_api_key_env:false ~store_mode:M.File
      ~allowed_login_methods:None ~forced_workspace_id:None
      ~chatgpt_base_url:None ~keyring_kind:M.Direct
      ~agent_identity_authapi_base_url:None ~cached_auth:None
      ~allowed_auth_modes:None ()
  with
  | Ok (Some auth) -> (auth, hydration)
  | _ -> failwith "auth load"

let agent_auth_of hydration auth policy base_url =
  MG.agent_identity_auth ~hydration auth ~policy
    ~agent_identity_authapi_base_url:base_url ~forced_workspace_id:None

let record_of = function
  | Ok (Some auth) -> MG.agent_identity_record_of_auth auth
  | _ -> None

let probe_registers_agent_identity () =
  let home = fresh_home () in
  write_chatgpt_auth home ~login_owner_id:"login-a" ();
  let register_count = ref 0 in
  let task_count = ref 0 in
  let register_bodies = ref [] in
  let send (req : T.http_request) =
    if contains req.T.url "/v1/agent/register" then begin
      incr register_count;
      register_bodies := req :: !register_bodies;
      Ok
        {
          T.status = 200;
          headers = [];
          body =
            J.to_string
              (J.obj [ ("agent_runtime_id", J.str "agent-runtime-123") ]);
        }
    end
    else if contains req.T.url "/task/register" then begin
      incr task_count;
      Ok
        {
          T.status = 200;
          headers = [];
          body = J.to_string (J.obj [ ("task_id", J.str "task-123") ]);
        }
    end
    else Error ("unexpected " ^ req.T.url)
  in
  let auth, hydration = load_chatgpt home send in
  (* An older client rewrites the same credentials without
     login metadata; JwtOnly still registers nothing. *)
  write_chatgpt_auth home ();
  let jwt_only =
    agent_auth_of hydration auth M.Jwt_only None = Ok None
    && !register_count = 0
  in
  let base = Some "https://authapi.example" in
  let first = agent_auth_of hydration auth M.Chatgpt_auth_policy base in
  let reused = agent_auth_of hydration auth M.Chatgpt_auth_policy base in
  let record = record_of first in
  let shape =
    match (!register_bodies, record) with
    | [ req ], Some record ->
        List.assoc_opt "authorization" req.T.headers
        = Some "Bearer test-access-token"
        &&
        (match req.T.body with
        | Some body -> (
            match J.of_string body with
            | Ok json ->
                (match J.get "abom" json with
                | Some abom ->
                    J.get_string "agent_harness_id" abom = Some "codex-cli"
                | None -> false)
                && J.get "capabilities" json
                   = Some (J.arr [ J.str "responsesapi" ])
                && J.get "ttl" json = Some J.null
            | Error _ -> false)
        | None -> false)
        && record.M.agent_runtime_id = "agent-runtime-123"
        && record.M.account_id = "account-123"
        && record.M.chatgpt_user_id = "user-12345"
        && record.M.task_id = Some "task-123"
    | _ -> false
  in
  let persisted =
    MG.stored_managed_chatgpt_agent_identity_record auth "account-123"
  in
  let reloaded_auth, reloaded_hydration = load_chatgpt home send in
  let reloaded =
    agent_auth_of reloaded_hydration reloaded_auth M.Chatgpt_auth_policy base
  in
  jwt_only && shape && record_of reused = record
  && persisted = record
  && record_of reloaded = record
  && !register_count = 1 && !task_count = 1

let registration_probe ~register_statuses ~task_status =
  let home = fresh_home () in
  write_chatgpt_auth home ();
  let register_count = ref 0 in
  let task_count = ref 0 in
  let send (req : T.http_request) =
    if contains req.T.url "/v1/agent/register" then begin
      let index = !register_count in
      incr register_count;
      let status =
        match List.nth_opt register_statuses index with
        | Some status -> status
        | None -> 200
      in
      Ok
        {
          T.status;
          headers = [];
          body =
            (if status = 200 then
               J.to_string
                 (J.obj [ ("agent_runtime_id", J.str "agent-runtime-123") ])
             else "");
        }
    end
    else if contains req.T.url "/task/register" then begin
      incr task_count;
      Ok
        {
          T.status = task_status;
          headers = [];
          body =
            (if task_status = 200 then
               J.to_string (J.obj [ ("task_id", J.str "task-123") ])
             else "");
        }
    end
    else Error ("unexpected " ^ req.T.url)
  in
  let auth, hydration = load_chatgpt home send in
  let result =
    agent_auth_of hydration auth M.Chatgpt_auth_policy
      (Some "https://authapi.example")
  in
  (auth, result, register_count, task_count)

let probe_retries_transient_registration () =
  let auth, result, register_count, _task_count =
    registration_probe ~register_statuses:[ 503; 503; 200 ] ~task_status:200
  in
  !register_count = 3
  &&
  match record_of result with
  | Some record ->
      record.M.agent_runtime_id = "agent-runtime-123"
      && record.M.task_id = Some "task-123"
      && (MG.stored_managed_chatgpt_agent_identity_record auth "account-123"
          |> Option.map (fun r -> r.M.task_id))
         = Some (Some "task-123")
  | None -> false

let probe_registration_exhaustion_fallback () =
  let auth, result, register_count, _ =
    registration_probe ~register_statuses:[ 503; 503; 503 ] ~task_status:200
  in
  !register_count = 3
  &&
  match result with
  | Error e ->
      MG.bootstrap_unavailable_of_io_error e <> None
      && MG.stored_managed_chatgpt_agent_identity_record auth "account-123"
         = None
  | Ok _ -> false

let probe_task_exhaustion_fallback () =
  let home = fresh_home () in
  write_chatgpt_auth home ();
  let key_material = AI.generate_agent_key_material () in
  let record : M.agent_identity_record =
    {
      agent_runtime_id = "agent-runtime-id";
      agent_private_key = key_material.AI.private_key_pkcs8_base64;
      account_id = "account-123";
      chatgpt_user_id = "user-12345";
      email = Some "user@example.com";
      plan_type = "pro";
      chatgpt_account_is_fedramp = false;
      task_id = None;
    }
  in
  let doc =
    match J.of_string (read_file (auth_file home)) with
    | Ok (J.Obj fields) ->
        J.obj
          (fields
          @ [ ("agent_identity", M.agent_identity_record_to_json record) ])
    | _ -> failwith "auth doc"
  in
  write_file (auth_file home) (J.to_string doc);
  let task_count = ref 0 in
  let send (req : T.http_request) =
    if contains req.T.url "/task/register" then begin
      incr task_count;
      Ok { T.status = 503; headers = []; body = "" }
    end
    else Error ("unexpected " ^ req.T.url)
  in
  let auth, hydration = load_chatgpt home send in
  match
    agent_auth_of hydration auth M.Chatgpt_auth_policy
      (Some "https://authapi.example")
  with
  | Error e ->
      !task_count = 3
      && MG.bootstrap_unavailable_of_io_error e <> None
      && MG.stored_managed_chatgpt_agent_identity_record auth "account-123"
         = Some record
  | Ok _ -> false

let probe_non_retryable_hard_failure () =
  let auth, result, register_count, _ =
    registration_probe ~register_statuses:[ 403 ] ~task_status:200
  in
  !register_count = 1
  &&
  match result with
  | Error e ->
      MG.bootstrap_unavailable_of_io_error e = None
      && MG.stored_managed_chatgpt_agent_identity_record auth "account-123"
         = None
  | Ok _ -> false

(* RS256 signing fixture (openssl; private half stays in a
   temp dir, never in the tree). *)
let hex_decode text =
  let value = function
    | '0' .. '9' as c -> Char.code c - Char.code '0'
    | 'a' .. 'f' as c -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' as c -> Char.code c - Char.code 'A' + 10
    | _ -> failwith "hex"
  in
  String.init (String.length text / 2) (fun i ->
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

let probe_jwt_task_exhaustion_strict () =
  let key_material = AI.generate_agent_key_material () in
  let payload =
    J.to_string
      (J.obj
         [
           ("iss", J.str "https://chatgpt.com/codex-backend/agent-identity");
           ("aud", J.str "codex-app-server");
           ("iat", J.int64 1700000000L);
           ("exp", J.int64 4000000000L);
           ("agent_runtime_id", J.str "agent-runtime-id");
           ( "agent_private_key",
             J.str key_material.AI.private_key_pkcs8_base64 );
           ("account_id", J.str allowed_workspace);
           ("chatgpt_user_id", J.str "user-id");
           ("email", J.str "user@example.com");
           ("plan_type", J.str "pro");
           ("chatgpt_account_is_fedramp", J.bool false);
         ])
  in
  let jwt = sign_payload payload in
  let jwks_count = ref 0 in
  let task_count = ref 0 in
  let send (req : T.http_request) =
    if contains req.T.url "/backend-api/wham/agent-identities/jwks" then begin
      incr jwks_count;
      Ok { T.status = 200; headers = []; body = jwks_body () }
    end
    else if contains req.T.url "/task/register" then begin
      incr task_count;
      Ok { T.status = 503; headers = []; body = "" }
    end
    else Error ("unexpected " ^ req.T.url)
  in
  let hydration = MG.default_hydration ~send ~getenv:empty_env () in
  match
    MG.from_agent_identity_jwt_with_authapi_base_url ~hydration ~jwt
      ~chatgpt_base_url:(Some "https://authapi.example/backend-api")
      ~authapi_base_url:"https://authapi.example"
  with
  | Error e ->
      !jwks_count = 1 && !task_count = 3
      && MG.bootstrap_unavailable_of_io_error e = None
  | Ok _ -> false

(* ---------- device code login ---------- *)

let device_options home =
  {
    (LF.default_server_options ~codex_home:home) with
    LF.client_id = "client-id";
    issuer = "https://issuer.example";
    open_browser = false;
    port = 0;
  }

let device_send ~usercode_status ~poll_responses ~jwt =
  let poll_count = ref 0 in
  let send (req : T.http_request) =
    if contains req.T.url "/api/accounts/deviceauth/usercode" then
      Ok
        {
          T.status = usercode_status;
          headers = [];
          body =
            (if usercode_status = 200 then
               J.to_string
                 (J.obj
                    [
                      ("device_auth_id", J.str "device-auth-123");
                      ("user_code", J.str "CODE-12345");
                      ("interval", J.str "0");
                    ])
             else "");
        }
    else if contains req.T.url "/api/accounts/deviceauth/token" then begin
      let index = !poll_count in
      incr poll_count;
      let status, body =
        match List.nth_opt poll_responses index with
        | Some pair -> pair
        | None -> (404, "")
      in
      Ok { T.status; headers = []; body }
    end
    else if contains req.T.url "/oauth/token" then
      Ok
        {
          T.status = 200;
          headers = [];
          body =
            J.to_string
              (J.obj
                 [
                   ("id_token", J.str jwt);
                   ("access_token", J.str "access-token-123");
                   ("refresh_token", J.str "refresh-token-123");
                 ]);
        }
    else Error ("unexpected " ^ req.T.url)
  in
  (send, poll_count)

let poll_success =
  ( 200,
    J.to_string
      (J.obj
         [
           ("authorization_code", J.str "poll-code-321");
           ("code_challenge", J.str "code-challenge-321");
           ("code_verifier", J.str "code-verifier-321");
         ]) )

let stored_auth home =
  match
    MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind
  with
  | Ok auth -> auth
  | Error _ -> None

let probe_device_succeeds () =
  let home = fresh_home () in
  let jwt = account_jwt allowed_workspace in
  let send, poll_count =
    device_send ~usercode_status:200
      ~poll_responses:[ (404, ""); poll_success ] ~jwt
  in
  match
    LF.run_device_code_login_with_send_typed ~send
      ~options:(device_options home) ~version:"0.0.0"
  with
  | Error _ -> false
  | Ok () -> (
      !poll_count = 2
      &&
      match stored_auth home with
      | Some { A.tokens = Some tokens; _ } ->
          tokens.A.access_token = "access-token-123"
          && tokens.A.refresh_token = "refresh-token-123"
          && tokens.A.id_token.A.raw_jwt = jwt
          && tokens.A.account_id = Some allowed_workspace
          && (match tokens.A.login_owner_id with
              | Some owner -> owner <> ""
              | None -> false)
          && tokens.A.oauth_provenance
             = Some
                 {
                   A.issuer = "https://issuer.example";
                   client_id = "client-id";
                 }
      | _ -> false)

let probe_device_workspace_mismatch () =
  let home = fresh_home () in
  let send, _ =
    device_send ~usercode_status:200
      ~poll_responses:[ (404, ""); poll_success ]
      ~jwt:(account_jwt disallowed_workspace)
  in
  let options =
    {
      (device_options home) with
      LF.forced_chatgpt_workspace_id = Some [ allowed_workspace ];
    }
  in
  match
    LF.run_device_code_login_with_send_typed ~send ~options ~version:"0.0.0"
  with
  | Error e ->
      e.LF.login_error_kind = "PermissionDenied" && stored_auth home = None
  | Ok () -> false

let probe_device_usercode_failure () =
  let home = fresh_home () in
  let send, _ =
    device_send ~usercode_status:503 ~poll_responses:[]
      ~jwt:(account_jwt allowed_workspace)
  in
  match
    LF.run_device_code_login_with_send_typed ~send
      ~options:(device_options home) ~version:"0.0.0"
  with
  | Error e ->
      contains e.LF.login_error_message
        "device code request failed with status"
      && stored_auth home = None
  | Ok () -> false

let probe_device_persists_without_api_key () =
  let home = fresh_home () in
  let jwt = fake_jwt (J.obj []) in
  let send, _ =
    device_send ~usercode_status:200
      ~poll_responses:[ (404, ""); poll_success ] ~jwt
  in
  match
    LF.run_device_code_login_with_send_typed ~send
      ~options:(device_options home) ~version:"0.0.0"
  with
  | Error _ -> false
  | Ok () -> (
      match stored_auth home with
      | Some auth ->
          auth.A.openai_api_key = None
          &&
          (match auth.A.tokens with
          | Some tokens ->
              tokens.A.access_token = "access-token-123"
              && tokens.A.refresh_token = "refresh-token-123"
              && tokens.A.id_token.A.raw_jwt = jwt
          | None -> false)
      | None -> false)

let probe_device_error_payload () =
  let home = fresh_home () in
  let body =
    J.to_string
      (J.obj
         [
           ("error", J.str "authorization_declined");
           ("error_description", J.str "Denied");
         ])
  in
  let send, _ =
    device_send ~usercode_status:200 ~poll_responses:[ (401, body) ]
      ~jwt:(account_jwt allowed_workspace)
  in
  match
    LF.run_device_code_login_with_send_typed ~send
      ~options:(device_options home) ~version:"0.0.0"
  with
  | Error e ->
      (contains e.LF.login_error_message "authorization_declined"
      || contains e.LF.login_error_message "401")
      && stored_auth home = None
  | Ok () -> false

(* ---------- login server e2e ---------- *)

let issuer_send account_id =
  let jwt = account_jwt account_id in
  fun (req : T.http_request) ->
    if contains req.T.url "/oauth/token" then
      Ok
        {
          T.status = 200;
          headers = [];
          body =
            J.to_string
              (J.obj
                 [
                   ("id_token", J.str jwt);
                   ("access_token", J.str "access-123");
                   ("refresh_token", J.str "refresh-123");
                 ]);
        }
    else Error ("unexpected " ^ req.T.url)

let server_options home ~state =
  {
    (LF.default_server_options ~codex_home:home) with
    LF.client_id = "client-id";
    issuer = "https://issuer.example";
    port = 0;
    open_browser = false;
    force_state = Some state;
  }

let spawn_server send server =
  let result = ref None in
  let thread =
    Thread.create
      (fun () ->
        result := Some (LF.block_until_done_with_send_typed ~send server))
      ()
  in
  (thread, result)

let http_get port path =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt_float fd Unix.SO_RCVTIMEO 5.0;
  Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
  let req =
    Printf.sprintf
      "GET %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: close\r\n\r\n"
      path port
  in
  ignore (Unix.write_substring fd req 0 (String.length req));
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  (try
     let rec go () =
       let n = Unix.read fd chunk 0 (Bytes.length chunk) in
       if n > 0 then begin
         Buffer.add_subbytes buf chunk 0 n;
         go ()
       end
     in
     go ()
   with Unix.Unix_error _ -> ());
  Unix.close fd;
  Buffer.contents buf

let status_of response =
  match String.split_on_char ' ' response with
  | _ :: code :: _ -> int_of_string_opt code
  | _ -> None

let header_of_response response name =
  String.split_on_char '\n' response
  |> List.find_map (fun line ->
         let line = String.trim line in
         match String.index_opt line ':' with
         | Some i
           when String.lowercase_ascii (String.sub line 0 i) = name ->
             Some
               (String.trim
                  (String.sub line (i + 1) (String.length line - i - 1)))
         | _ -> None)

let query_params url =
  match String.index_opt url '?' with
  | None -> []
  | Some i ->
      LF.parse_query
        (String.sub url (i + 1) (String.length url - i - 1))

let probe_login_e2e () =
  let home = fresh_home () in
  let account = "12345678-0000-0000-0000-000000000000" in
  let stale =
    J.obj
      [
        ("OPENAI_API_KEY", J.str "sk-stale");
        ( "tokens",
          J.obj
            [
              ("id_token", J.str "stale.header.payload");
              ("access_token", J.str "stale-access");
              ("refresh_token", J.str "stale-refresh");
              ("account_id", J.str "stale-acc");
            ] );
      ]
  in
  write_file (auth_file home) (J.to_string_pretty stale);
  let options =
    {
      (server_options home ~state:"test_state_123") with
      LF.forced_chatgpt_workspace_id = Some [ account ];
    }
  in
  match LF.run_login_server options with
  | Error _ -> false
  | Ok server ->
      let thread, result =
        spawn_server (issuer_send account) server
      in
      let port = server.LF.actual_port in
      let callback =
        List.assoc_opt "redirect_uri" (query_params server.LF.auth_url)
      in
      let rejected =
        List.for_all
          (fun state ->
            let response =
              http_get port
                (Printf.sprintf
                   "/auth/callback?state=%s&code=untrusted&error=access_denied"
                   state)
            in
            status_of response = Some 400
            && contains response "State mismatch")
          [
            "wrong_state.onboarding_entrypoint=life_sciences";
            "test_state_123.onboarding_entrypoint=unknown";
            "test_state_123.onboarding_entrypoint=life_sciences.onboarding_entrypoint=life_sciences";
            "test_state_123.extra=value.onboarding_entrypoint=life_sciences";
          ]
      in
      let unchanged =
        match J.of_string (read_file (auth_file home)) with
        | Ok json -> json = stale
        | Error _ -> false
      in
      let response =
        http_get port
          "/auth/callback?code=abc&state=test_state_123.onboarding_entrypoint=life_sciences"
      in
      let location = header_of_response response "location" in
      let success_ok =
        match location with
        | Some url ->
            contains url
              (Printf.sprintf "http://127.0.0.1:%d/success?" port)
            &&
            let path =
              String.sub url
                (String.length
                   (Printf.sprintf "http://127.0.0.1:%d" port))
                (String.length url
                - String.length (Printf.sprintf "http://127.0.0.1:%d" port))
            in
            status_of (http_get port path) = Some 200
        | None -> false
      in
      Thread.join thread;
      contains server.LF.auth_url ("allowed_workspace_id=" ^ account)
      && callback
         = Some (Printf.sprintf "http://127.0.0.1:%d/auth/callback" port)
      && rejected && unchanged
      && status_of response = Some 302
      && header_of_response response "connection" = Some "close"
      && success_ok
      &&
      (match !result with
      | Some
          (Ok
            {
              M.onboarding_entrypoint = Some M.Life_sciences;
            }) ->
          true
      | _ -> false)
      &&
      match stored_auth home with
      | Some auth ->
          auth.A.openai_api_key = Some "access-123"
          &&
          (match auth.A.tokens with
          | Some tokens ->
              tokens.A.access_token = "access-123"
              && tokens.A.refresh_token = "refresh-123"
              && tokens.A.account_id = Some account
              && (match tokens.A.login_owner_id with
                  | Some owner -> owner <> ""
                  | None -> false)
              && tokens.A.oauth_provenance
                 = Some
                     {
                       A.issuer = "https://issuer.example";
                       client_id = "client-id";
                     }
          | None -> false)
      | None -> false

let probe_hosted_redirect () =
  let home = fresh_home () in
  let options =
    {
      (server_options home ~state:"streamlined_state") with
      LF.login_success_page =
        LF.Hosted_page
          {
            url = "http://localhost:3000/codex/open-app?source=old";
            app_brand = LF.Chatgpt_brand;
          };
    }
  in
  match LF.run_login_server options with
  | Error _ -> false
  | Ok server ->
      let thread, result =
        spawn_server (issuer_send allowed_workspace) server
      in
      let response =
        http_get server.LF.actual_port
          "/auth/callback?code=abc&state=streamlined_state"
      in
      Thread.join thread;
      status_of response = Some 302
      && header_of_response response "location"
         = Some "http://localhost:3000/codex/open-app?source=login&app_brand=chatgpt"
      && (match !result with Some (Ok _) -> true | _ -> false)

let probe_creates_missing_home () =
  let parent = fresh_home () in
  let home = Filename.concat parent "missing-subdir" in
  let options = server_options home ~state:"state2" in
  match LF.run_login_server options with
  | Error _ -> false
  | Ok server ->
      let thread, result =
        spawn_server (issuer_send allowed_workspace) server
      in
      let port = server.LF.actual_port in
      let response =
        http_get port "/auth/callback?code=abc&state=state2"
      in
      let location = header_of_response response "location" in
      let followed =
        match location with
        | Some url ->
            let prefix = Printf.sprintf "http://127.0.0.1:%d" port in
            let path =
              String.sub url (String.length prefix)
                (String.length url - String.length prefix)
            in
            status_of (http_get port path) = Some 200
        | None -> false
      in
      Thread.join thread;
      followed
      && (match !result with Some (Ok _) -> true | _ -> false)
      && Sys.file_exists (auth_file home)

let probe_forced_workspaces_one_param () =
  let home = fresh_home () in
  let options =
    {
      (server_options home ~state:"state-multi") with
      LF.forced_chatgpt_workspace_id =
        Some [ allowed_workspace; second_workspace ];
    }
  in
  match LF.run_login_server options with
  | Error _ -> false
  | Ok server ->
      let values =
        query_params server.LF.auth_url
        |> List.filter_map (fun (k, v) ->
               if k = "allowed_workspace_id" then Some v else None)
      in
      LF.cancel_login_server server;
      values = [ allowed_workspace ^ "," ^ second_workspace ]

let probe_workspace_mismatch_blocks () =
  let home = fresh_home () in
  let options =
    {
      (server_options home ~state:"state-mismatch") with
      LF.forced_chatgpt_workspace_id = Some [ allowed_workspace ];
    }
  in
  match LF.run_login_server options with
  | Error _ -> false
  | Ok server ->
      let thread, result =
        spawn_server (issuer_send disallowed_workspace) server
      in
      let response =
        http_get server.LF.actual_port
          "/auth/callback?code=abc&state=state-mismatch"
      in
      Thread.join thread;
      contains server.LF.auth_url
        ("allowed_workspace_id=" ^ allowed_workspace)
      && status_of response = Some 200
      && contains response
           ("Login is restricted to workspace id(s) " ^ allowed_workspace)
      &&
      (match !result with
      | Some (Error e) -> e.LF.login_error_kind = "PermissionDenied"
      | _ -> false)
      && not (Sys.file_exists (auth_file home))

let denial_probe ~state ~description ~body_checks ~message_check =
  let home = fresh_home () in
  let options = server_options home ~state in
  match LF.run_login_server options with
  | Error _ -> false
  | Ok server ->
      let thread, result =
        spawn_server (issuer_send allowed_workspace) server
      in
      let response =
        http_get server.LF.actual_port
          (Printf.sprintf
             "/auth/callback?state=%s&error=access_denied&error_description=%s"
             state description)
      in
      Thread.join thread;
      status_of response = Some 200 && body_checks response
      &&
      (match !result with
      | Some (Error e) ->
          e.LF.login_error_kind = "PermissionDenied"
          && message_check e.LF.login_error_message
      | _ -> false)
      && not (Sys.file_exists (auth_file home))

let probe_entitlement_denial () =
  denial_probe ~state:"state-entitlement"
    ~description:"missing_codex_entitlement"
    ~body_checks:(fun body ->
      contains body "You do not have access to Codex"
      && contains body "Contact your workspace administrator"
      && contains body "access_denied"
      && not (contains body "missing_codex_entitlement"))
    ~message_check:(fun message ->
      contains message "Contact your workspace administrator")

let probe_generic_denial () =
  denial_probe ~state:"state-generic-denial"
    ~description:"some_other_reason"
    ~body_checks:(fun body ->
      contains body "Sign-in could not be completed"
      && contains body "Sign-in failed: some_other_reason"
      && contains body "Return to Codex to retry"
      && contains body "access_denied"
      && contains body "some_other_reason"
      && not (contains body "You do not have access to Codex")
      && not (contains body "get access to Codex"))
    ~message_check:(fun message ->
      contains message "Sign-in failed: some_other_reason")

let port_free port =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  let free =
    try
      Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
      true
    with Unix.Unix_error _ -> false
  in
  Unix.close fd;
  free

let probe_fallback_port () =
  if not (port_free 1457) then true (* upstream skip *)
  else
    let occupier = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt occupier Unix.SO_REUSEADDR true;
    match
      (try
         Unix.bind occupier (Unix.ADDR_INET (Unix.inet_addr_loopback, 1455));
         Unix.listen occupier 4;
         Ok ()
       with Unix.Unix_error _ -> Error ())
    with
    | Error () -> true (* upstream skip *)
    | Ok () ->
        let stop = ref false in
        let thread =
          Thread.create
            (fun () ->
              while not !stop do
                match Unix.select [ occupier ] [] [] 0.2 with
                | [ fd ], _, _ -> (
                    let client, _ = Unix.accept fd in
                    let chunk = Bytes.create 4096 in
                    ignore
                      (try Unix.read client chunk 0 4096
                       with Unix.Unix_error _ -> 0);
                    let body = "not codex" in
                    let response =
                      Printf.sprintf
                        "HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s"
                        (String.length body) body
                    in
                    ignore
                      (Unix.write_substring client response 0
                         (String.length response));
                    Unix.close client)
                | _ -> ()
              done)
            ()
        in
        let home = fresh_home () in
        let options =
          {
            (server_options home ~state:"fallback_state") with
            LF.port = 1455;
          }
        in
        let outcome =
          match LF.run_login_server options with
          | Error _ -> false
          | Ok server ->
              let actual = server.LF.actual_port in
              let auth_url = server.LF.auth_url in
              let thread2, result =
                spawn_server (issuer_send allowed_workspace) server
              in
              LF.cancel_login_server server;
              Thread.join thread2;
              actual = 1457
              && contains auth_url
                   "redirect_uri=http%3A%2F%2F127.0.0.1%3A1457%2Fauth%2Fcallback"
              && (match !result with
                  | Some (Error e) ->
                      e.LF.login_error_kind = "Interrupted"
                  | _ -> false)
        in
        stop := true;
        Thread.join thread;
        Unix.close occupier;
        outcome

let probe_cancels_previous () =
  let home1 = fresh_home () in
  match
    LF.run_login_server (server_options home1 ~state:"cancel_state")
  with
  | Error _ -> false
  | Ok first ->
      let port = first.LF.actual_port in
      let thread1, result1 =
        spawn_server (issuer_send allowed_workspace) first
      in
      Unix.sleepf 0.1;
      let home2 = fresh_home () in
      let options2 =
        {
          (server_options home2 ~state:"cancel_state_2") with
          LF.port = port;
        }
      in
      (match LF.run_login_server options2 with
      | Error _ ->
          LF.cancel_login_server first;
          Thread.join thread1;
          false
      | Ok second ->
          let same_port = second.LF.actual_port = port in
          Thread.join thread1;
          let first_cancelled =
            match !result1 with
            | Some (Error e) -> e.LF.login_error_kind = "Interrupted"
            | _ -> false
          in
          let thread2, result2 =
            spawn_server (issuer_send allowed_workspace) second
          in
          let response = http_get port "/cancel" in
          Thread.join thread2;
          same_port && first_cancelled
          && status_of response = Some 200
          && (match !result2 with
              | Some (Error e) -> e.LF.login_error_kind = "Interrupted"
              | _ -> false))

(* ---------- ollama ---------- *)

let local_send_of handler =
  let requests = ref [] in
  let send ~meth ~url ~headers:_ ~body =
    requests := (meth, url, body) :: !requests;
    handler meth url
  in
  (send, requests)

let path_of url =
  match String.index_opt url '/' with
  | None -> url
  | Some _ -> (
      (* strip scheme://host *)
      let rec find i count =
        if i >= String.length url then String.length url
        else if url.[i] = '/' then
          if count = 2 then i else find (i + 1) (count + 1)
        else find (i + 1) count
      in
      let start = find 0 0 in
      if start >= String.length url then "/"
      else String.sub url start (String.length url - start))

let routes_send routes =
  local_send_of (fun _meth url ->
      match List.assoc_opt (path_of url) routes with
      | Some (status, body) -> Ok (status, body)
      | None -> Ok (404, ""))

let count_requests requests path =
  List.length
    (List.filter (fun (_, url, _) -> path_of url = path) !requests)

let probe_ollama_fetch_models () =
  let send, _ =
    routes_send
      [
        ( "/api/tags",
          ( 200,
            J.to_string
              (J.obj
                 [
                   ( "models",
                     J.arr
                       [
                         J.obj [ ("name", J.str "llama3.2:3b") ];
                         J.obj [ ("name", J.str "mistral") ];
                       ] );
                 ]) ) );
      ]
  in
  match LP.ollama_connect ~send "http://ollama.example" with
  | Error _ -> false
  | Ok conn -> (
      match LP.ollama_fetch_models conn with
      | Ok models ->
          List.mem "llama3.2:3b" models && List.mem "mistral" models
      | Error _ -> false)

let probe_ollama_fetch_version () =
  let send, _ =
    routes_send
      [
        ("/api/tags", (200, "{\"models\":[]}"));
        ("/api/version", (200, "{\"version\":\"0.14.1\"}"));
      ]
  in
  match LP.ollama_connect ~send "http://ollama.example" with
  | Error _ -> false
  | Ok conn -> (
      match LP.ollama_fetch_version conn with
      | Ok (Some v) ->
          v.LP.sv_major = 0 && v.LP.sv_minor = 14 && v.LP.sv_patch = 1
      | _ -> false)

let probe_ollama_pull_large_lines () =
  let body =
    J.to_string
      (J.obj
         [
           ("status", J.str "pulling layers");
           ("padding", J.str (String.make (128 * 1024) 'x'));
         ])
    ^ "\n"
    ^ J.to_string (J.obj [ ("status", J.str "complete") ])
    ^ "\n"
  in
  let send, _ =
    routes_send [ ("/api/tags", (200, "")); ("/api/pull", (200, body)) ]
  in
  match LP.ollama_connect ~send "http://ollama.example" with
  | Error _ -> false
  | Ok conn -> (
      match LP.ollama_pull_model_stream conn "test-model" with
      | Ok
          [
            LP.Pull_status "pulling layers";
            LP.Pull_status "complete";
          ] ->
          true
      | _ -> false)

let probe_ollama_probe_both () =
  let send, requests =
    routes_send [ ("/api/tags", (200, "")); ("/v1/models", (200, "")) ]
  in
  match LP.ollama_connect ~send "http://ollama.example" with
  | Error _ -> false
  | Ok native -> (
      LP.ollama_probe_server native = Ok ()
      &&
      match LP.ollama_connect ~send "http://ollama.example/v1" with
      | Error _ -> false
      | Ok compat ->
          LP.ollama_probe_server compat = Ok ()
          && count_requests requests "/api/tags" = 2
          && count_requests requests "/v1/models" = 2)

let probe_ollama_oss_ok () =
  let send, _ = routes_send [ ("/v1/models", (200, "")) ] in
  match LP.ollama_connect ~send "http://ollama.example/v1" with
  | Ok _ -> true
  | Error _ -> false

let probe_ollama_proxy_policy () =
  let send, requests =
    local_send_of (fun _meth url ->
        if url = "http://ollama-proxy.invalid/api/tags" then Ok (200, "")
        else Ok (404, ""))
  in
  match
    LP.ollama_connect ~send ~policy:LP.Respect_system_proxy
      "http://ollama-proxy.invalid"
  with
  | Error _ -> false
  | Ok conn ->
      conn.LP.ol_conn_policy = LP.Respect_system_proxy
      && List.length !requests = 1

let probe_ollama_invalid_ca () =
  List.for_all
    (fun env_name ->
      let send1, requests1 =
        routes_send [ ("/api/tags", (200, "")) ]
      in
      let default_ok =
        match
          LP.ollama_connect ~send:send1 ~policy:LP.Reqwest_default
            ~custom_ca:(env_name, false) "http://ollama.example"
        with
        | Ok _ -> List.length !requests1 = 1
        | Error _ -> false
      in
      let send2, requests2 =
        routes_send [ ("/api/tags", (200, "")) ]
      in
      let proxy_rejects =
        match
          LP.ollama_connect ~send:send2 ~policy:LP.Respect_system_proxy
            ~custom_ca:(env_name, false) "http://ollama.example"
        with
        | Error e ->
            contains e env_name && e <> LP.ollama_connection_error
            && !requests2 = []
        | Ok _ -> false
      in
      default_ok && proxy_rejects)
    [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE" ]

let probe_ollama_server_missing () =
  let send, _ = routes_send [] in
  match LP.ollama_connect ~send "http://ollama.example/v1" with
  | Error e -> e = LP.ollama_connection_error
  | Ok _ -> false

let probe_ollama_version_reuses_client () =
  let send, requests =
    routes_send
      [
        ( "/api/tags",
          (200, "{\"models\":[{\"name\":\"custom-model\"}]}") );
        ("/api/version", (200, "{\"version\":\"0.14.1\"}"));
      ]
  in
  match LP.ollama_connect ~send "http://ollama.example" with
  | Error _ -> false
  | Ok conn ->
      LP.ollama_ensure_responses_supported_conn conn = Ok ()
      && LP.ollama_ensure_oss_ready conn ~model:"custom-model"
           ~on_event:(fun _ -> Ok ())
           ()
         = Ok ()
      && count_requests requests "/api/tags" = 2
      && count_requests requests "/api/version" = 1

(* ---------- lmstudio ---------- *)

let probe_lmstudio_fetch_models () =
  let send, _ =
    routes_send
      [
        ( "/models",
          (200, "{\"data\":[{\"id\":\"openai/gpt-oss-20b\"}]}") );
      ]
  in
  match LP.lmstudio_connect ~send "http://lmstudio.example" with
  | Error _ -> false
  | Ok conn -> (
      match LP.lmstudio_fetch_models conn with
      | Ok models -> List.mem "openai/gpt-oss-20b" models
      | Error _ -> false)

let probe_lmstudio_no_data () =
  let send, _ = routes_send [ ("/models", (200, "{}")) ] in
  match LP.lmstudio_connect ~send "http://lmstudio.example" with
  | Error _ -> false
  | Ok conn -> (
      match LP.lmstudio_fetch_models conn with
      | Error (LP.Lm_invalid_data message) ->
          contains message "No 'data' array in response"
      | _ -> false)

let probe_lmstudio_server_error () =
  let calls = ref 0 in
  let send, _ =
    local_send_of (fun _meth _url ->
        incr calls;
        if !calls = 1 then Ok (200, "{}") else Ok (500, ""))
  in
  match LP.lmstudio_connect ~send "http://lmstudio.example" with
  | Error _ -> false
  | Ok conn -> (
      match LP.lmstudio_fetch_models conn with
      | Error (LP.Lm_other message) ->
          contains message "Failed to fetch models: 500"
      | _ -> false)

let probe_lmstudio_check_happy () =
  let send, _ = routes_send [ ("/models", (200, "")) ] in
  match LP.lmstudio_connect ~send "http://lmstudio.example" with
  | Error _ -> false
  | Ok conn -> LP.lmstudio_check_server conn = Ok ()

let probe_lmstudio_slow_response () =
  let send, _ =
    local_send_of (fun _meth _url ->
        Unix.sleepf 0.25;
        Ok (200, ""))
  in
  match
    LP.lmstudio_connect ~send ~connect_timeout_secs:0.1
      "http://lmstudio.example"
  with
  | Ok conn -> LP.lmstudio_check_server conn = Ok ()
  | Error _ -> false

let probe_lmstudio_check_error () =
  let send, _ = routes_send [ ("/models", (404, "")) ] in
  match LP.lmstudio_connect ~send "http://lmstudio.example" with
  | Ok _ -> false
  | Error e -> contains e "Server returned error: 404"

let probe_lmstudio_find_lms () =
  match LP.lmstudio_find_lms_real () with
  | Ok _ -> true
  | Error (_kind, message) -> contains message "LM Studio not found"

let probe_lmstudio_find_lms_mock_home () =
  let getenv = function "PATH" -> Some "/nonexistent" | _ -> None in
  match
    LP.lmstudio_find_lms_real ~home_dir:"/test/home" ~getenv ()
  with
  | Ok _ -> false
  | Error (_kind, message) -> contains message "LM Studio not found"

(* ---------- extra negative probes (not counted) ---------- *)

let probe_extra_pull_error_event () =
  let body =
    "{\"status\":\"pulling\"}\n{\"error\":\"model not found\"}\n\
     {\"status\":\"success\"}\n"
  in
  let send, _ =
    routes_send [ ("/api/tags", (200, "")); ("/api/pull", (200, body)) ]
  in
  match LP.ollama_connect ~send "http://ollama.example" with
  | Error _ -> false
  | Ok conn ->
      LP.ollama_pull_with_reporter conn "missing" ~on_event:(fun _ -> Ok ())
      = Error "Pull failed: model not found"

let probe_extra_find_lms_fallback () =
  let home = fresh_home () in
  let bin = Filename.concat home ".lmstudio/bin" in
  Unix.mkdir (Filename.concat home ".lmstudio") 0o700;
  Unix.mkdir bin 0o700;
  let lms = Filename.concat bin "lms" in
  write_file lms "#!/bin/sh\n";
  Unix.chmod lms 0o755;
  let getenv = function "PATH" -> Some "/nonexistent" | _ -> None in
  LP.lmstudio_find_lms_real ~home_dir:home ~getenv () = Ok lms

let probes =
  [
    ("chatgpt_auth_registers_agent_identity_when_enabled", safe probe_registers_agent_identity);
    ("chatgpt_auth_retries_transient_agent_identity_registration", safe probe_retries_transient_registration);
    ("chatgpt_auth_registration_retry_exhaustion_is_fallback_eligible", safe probe_registration_exhaustion_fallback);
    ("chatgpt_auth_task_registration_retry_exhaustion_is_fallback_eligible", safe probe_task_exhaustion_fallback);
    ("chatgpt_auth_non_retryable_registration_error_is_hard_failure", safe probe_non_retryable_hard_failure);
    ("agent_identity_jwt_task_registration_retry_exhaustion_is_strict", safe probe_jwt_task_exhaustion_strict);
    ("device_code_login_integration_succeeds", safe probe_device_succeeds);
    ("device_code_login_rejects_workspace_mismatch", safe probe_device_workspace_mismatch);
    ("device_code_login_integration_handles_usercode_http_failure", safe probe_device_usercode_failure);
    ("device_code_login_integration_persists_without_api_key_on_exchange_failure", safe probe_device_persists_without_api_key);
    ("device_code_login_integration_handles_error_payload", safe probe_device_error_payload);
    ("end_to_end_login_flow_persists_auth_json", safe probe_login_e2e);
    ("hosted_login_redirects_to_configured_open_app_url", safe probe_hosted_redirect);
    ("creates_missing_codex_home_dir", safe probe_creates_missing_home);
    ("login_server_includes_forced_workspaces_as_one_query_param", safe probe_forced_workspaces_one_param);
    ("forced_chatgpt_workspace_id_mismatch_blocks_login", safe probe_workspace_mismatch_blocks);
    ("oauth_access_denied_missing_entitlement_blocks_login_with_clear_error", safe probe_entitlement_denial);
    ("oauth_access_denied_unknown_reason_uses_generic_error_page", safe probe_generic_denial);
    ("falls_back_to_registered_fallback_port_when_default_port_is_in_use", safe probe_fallback_port);
    ("cancels_previous_login_server_when_port_is_in_use", safe probe_cancels_previous);
    ("test_fetch_models_happy_path_ollama", safe probe_ollama_fetch_models);
    ("test_fetch_version", safe probe_ollama_fetch_version);
    ("test_pull_model_stream_parses_large_json_lines", safe probe_ollama_pull_large_lines);
    ("test_probe_server_happy_path_openai_compat_and_native", safe probe_ollama_probe_both);
    ("test_try_from_oss_provider_ok_when_server_running", safe probe_ollama_oss_ok);
    ("test_try_from_provider_preserves_outbound_proxy_policy", safe probe_ollama_proxy_policy);
    ("test_try_from_provider_handles_invalid_custom_ca_by_proxy_policy", safe probe_ollama_invalid_ca);
    ("test_try_from_oss_provider_err_when_server_missing", safe probe_ollama_server_missing);
    ("version_check_reuses_existing_ollama_client", safe probe_ollama_version_reuses_client);
    ("test_fetch_models_happy_path_lmstudio", safe probe_lmstudio_fetch_models);
    ("test_fetch_models_no_data_array", safe probe_lmstudio_no_data);
    ("test_fetch_models_server_error", safe probe_lmstudio_server_error);
    ("test_check_server_happy_path", safe probe_lmstudio_check_happy);
    ("test_check_server_allows_slow_response_after_connect", safe probe_lmstudio_slow_response);
    ("test_check_server_error", safe probe_lmstudio_check_error);
    ("test_find_lms", safe probe_lmstudio_find_lms);
    ("test_find_lms_with_mock_home", safe probe_lmstudio_find_lms_mock_home);
  ]

let extra_probes =
  [
    ("extra_ollama_pull_error_event_fails", safe probe_extra_pull_error_event);
    ("extra_find_lms_fallback_path", safe probe_extra_find_lms_fallback);
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
