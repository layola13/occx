(* Completeness deepening round 38 (2026-12-25): agent-identity
   execution本体, semantic 1:1 at 52baeae.  Transcribes the
   executing layer earlier rounds left as shaping helpers over
   supplied state — agent-identity/src/lib.rs whole
   (ChatGptEnvironment from_chatgpt_base_url host/port/query/path
   ladder with scheme-default port, chatgpt/authapi base urls,
   AgentIdentityKey, AgentBillOfMaterials serde + build_abom
   harness/running-location arms, GeneratedAgentKeyMaterial,
   AgentIdentityJwtClaims strict serde, assertion envelope
   BTreeMap serialization, register task/agent request+response
   serde, registration HTTP error Display + retryable chain
   classification, authorization_header_for_agent_task,
   fetch_agent_identity_jwks ladder, decode_agent_identity_jwt
   payload-only and JWKS RS256 arms with kid lookup, audience/
   issuer/required-claims and jsonwebtoken 60s leeway,
   sign_task_registration_payload, register_agent_task
   sign-before-send + non-success body truncation,
   register_agent_identity bearer/fedramp/ttl-null ladder,
   task_id plain/camel/encrypted precedence, decrypt sealed
   task id with strict STANDARD base64 + UTF-8 gate,
   generate_agent_key_material 64-byte seed derivation,
   public/verifying/curve25519 key projections, registration/
   task/JWKS URL builders, encode_ssh_ed25519_public_key,
   assertion signing, curve25519 clamp, ssh string framing,
   PKCS#8 strict parse) and login/src/auth/agent_identity.rs
   whole (endpoint override trim/empty, JWKS base match,
   authapi base-url environment/override matrix,
   require_agent_identity_authapi_base_url, bootstrap error
   Display/downcast, retryable wrapper, AgentIdentityAuth
   from_record/from_jwt/run_task_id/accessors, managed
   registration generate/client/retry/classify/record ladder,
   verified_record_from_jwt pre-check + JWKS base selection,
   record_needs_task_registration, binding match,
   classify_bootstrap_error, retry_registration 3-attempt
   ladder, task registration retry wrapping, key_for_record).
   HTTP/clock/RNG/env are host callbacks with the same ordering;
   signing/sealed-box/RSA execute for real through
   Codex_crypto25519.  Credential values stay in-process and
   never appear in results, errors or Debug output.  Overlap
   registered only: key/signing/URL shaping from
   Codex_agent_identity, record/bootstrap shaping from
   Codex_auth_modes, endpoint validation from
   Codex_http_client; nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module AI = Codex_agent_identity
module M = Codex_auth_modes
module C = Codex_crypto25519
module T = Codex_transport

let registry =
  [
    "environment from chatgpt base url ladder";
    "environment scheme default port gate";
    "environment staging host suffix";
    "environment chatgpt base url";
    "environment authapi base url";
    "agent identity key record";
    "abom serde roundtrip";
    "build abom harness arms";
    "build abom running location";
    "generated key material shape";
    "jwt claims strict serde";
    "jwt claims email option arm";
    "jwt claims usize iat exp";
    "assertion envelope btreemap order";
    "register task request shape";
    "register task response serde strict";
    "register agent request ttl null";
    "register agent response strict";
    "registration http error display";
    "retryable registration chain";
    "retryable registration status range";
    "authorization header for agent task";
    "fetch jwks request ladder";
    "fetch jwks error contexts";
    "decode jwt payload only";
    "decode jwt format arms";
    "decode jwt jwks kid lookup";
    "decode jwt rs256 audience issuer";
    "decode jwt leeway nbf arms";
    "sign task registration payload";
    "register agent task sign before send";
    "register agent task non-success truncation";
    "register agent task decode context";
    "register agent identity bearer fedramp";
    "register agent identity error contexts";
    "task id precedence plain camel encrypted";
    "decrypt task id sealed box";
    "decrypt task id strict base64 utf8";
    "generate key material derivation";
    "public key ssh projection";
    "verifying key projection";
    "curve25519 secret clamp projection";
    "registration and task urls";
    "jwks url backend-api arm";
    "encode ssh ed25519 public key";
    "sign assertion payload";
    "pkcs8 strict standard base64";
    "endpoint override trim empty";
    "authapi base url override matrix";
    "require authapi base url";
    "bootstrap error display downcast";
    "agent identity auth from record";
    "managed registration retry classify";
    "verified record jwks base selection";
    "record needs task registration";
    "retry registration three attempts";
  ]

let registry_count = List.length registry

(* ---------- constants (verbatim) ---------- *)

let agent_task_registration_timeout_seconds =
  AI.agent_task_registration_timeout_seconds

let agent_identity_jwks_timeout_seconds =
  AI.agent_identity_jwks_timeout_seconds

let agent_identity_jwt_audience = AI.agent_identity_jwt_audience
let agent_identity_jwt_issuer = AI.agent_identity_jwt_issuer

let agent_registration_timeout_seconds =
  AI.agent_registration_timeout_seconds

let prod_authapi_base_url = AI.prod_authapi_base_url
let staging_authapi_base_url = AI.staging_authapi_base_url
let key_seed_bytes = AI.key_seed_bytes
let key_derivation_context = AI.key_derivation_context
let max_bootstrap_attempts = M.max_agent_identity_bootstrap_attempts

(* ---------- ChatGptEnvironment ---------- *)

type environment = AI.chatgpt_environment = Production | Staging

let environment_of_chatgpt_base_url = AI.environment_of_chatgpt_base_url
let environment_chatgpt_base_url = AI.environment_chatgpt_base_url
let environment_authapi_base_url = AI.environment_authapi_base_url
let default_environment = Production

let environment_debug = function
  | Production -> "Production"
  | Staging -> "Staging"

(* ---------- key material / ABOM ---------- *)

type key = AI.agent_identity_key = {
  agent_runtime_id : string;
  private_key_pkcs8_base64 : string;
}

type abom = AI.agent_bill_of_materials = {
  agent_version : string;
  agent_harness_id : string;
  running_location : string;
}

type generated_key_material = AI.generated_key_material = {
  private_key_pkcs8_base64 : string;
  public_key_ssh : string;
}

let abom_to_json = AI.abom_to_json

let abom_of_json j =
  let fields = match j with J.Obj fields -> fields | _ -> [] in
  let duplicate name =
    List.length (List.filter (fun (k, _) -> k = name) fields) > 1
  in
  match
    ( J.get_string "agent_version" j,
      J.get_string "agent_harness_id" j,
      J.get_string "running_location" j )
  with
  | Some agent_version, Some agent_harness_id, Some running_location
    when not
           (List.exists duplicate
              [ "agent_version"; "agent_harness_id"; "running_location" ]) ->
      Ok { agent_version; agent_harness_id; running_location }
  | _ -> Error "failed to decode agent bill of materials"

(* SessionSource Display spellings upstream: cli, vscode, exec,
   mcp, custom:<name> is not Display — running_location uses
   the Display impl, harness matches the variant.  The caller
   supplies both, exactly where upstream matches the enum. *)
let build_abom ~version ~session_source ~is_vscode ~os =
  {
    agent_version = version;
    agent_harness_id = (if is_vscode then "codex-app" else "codex-cli");
    running_location = session_source ^ "-" ^ os;
  }

let build_abom_linux ~version ~session_source =
  AI.build_abom ~version ~session_source

let generate_key_material_from_seed_material seed_material =
  if String.length seed_material <> key_seed_bytes then
    Error "failed to generate agent identity private key seed material"
  else
    let digest = C.sha512 (key_derivation_context ^ seed_material) in
    let seed = String.sub digest 0 32 in
    Ok
      {
        private_key_pkcs8_base64 = AI.pkcs8_base64_of_seed seed;
        public_key_ssh =
          AI.encode_ssh_ed25519_public_key (C.ed_public_key seed);
      }

let generate_agent_key_material () = AI.generate_agent_key_material ()
let seed_of_pkcs8_base64 = AI.seed_of_pkcs8_base64
let pkcs8_base64_of_seed = AI.pkcs8_base64_of_seed

let public_key_ssh_from_private_key = AI.public_key_ssh_from_private_key
let verifying_key_from_private_key = AI.verifying_key_from_private_key
let curve25519_secret_from_private_key =
  AI.curve25519_secret_from_private_key

let curve25519_secret_of_seed = AI.curve25519_secret_of_seed
let encode_ssh_ed25519_public_key = AI.encode_ssh_ed25519_public_key

(* Parse the ssh-ed25519 wire blob back: length-prefixed
   "ssh-ed25519" then the 32-byte key, nothing trailing. *)
let decode_ssh_ed25519_public_key text =
  let prefix = "ssh-ed25519 " in
  if not (U.starts_with ~prefix text) then
    Error "invalid ssh ed25519 public key"
  else
    let encoded =
      String.sub text (String.length prefix)
        (String.length text - String.length prefix)
    in
    match AI.b64_standard_decode_strict encoded with
    | Error _ -> Error "invalid ssh ed25519 public key"
    | Ok blob ->
        let read_string offset =
          if offset + 4 > String.length blob then None
          else
            let len =
              (Char.code blob.[offset] lsl 24)
              lor (Char.code blob.[offset + 1] lsl 16)
              lor (Char.code blob.[offset + 2] lsl 8)
              lor Char.code blob.[offset + 3]
            in
            if offset + 4 + len > String.length blob then None
            else Some (String.sub blob (offset + 4) len, offset + 4 + len)
        in
        (match read_string 0 with
        | Some ("ssh-ed25519", next) -> (
            match read_string next with
            | Some (key, stop)
              when String.length key = 32 && stop = String.length blob ->
                Ok key
            | _ -> Error "invalid ssh ed25519 public key")
        | _ -> Error "invalid ssh ed25519 public key")

(* ---------- signing / assertion ---------- *)

let sign_task_registration_payload = AI.sign_task_registration_payload
let sign_agent_assertion_payload = AI.sign_agent_assertion_payload
let serialize_agent_assertion = AI.serialize_agent_assertion

let authorization_header_for_agent_task_at ~now key ~task_id =
  AI.authorization_header_for_agent_task ~now key ~task_id

let authorization_header_for_agent_task key ~task_id =
  AI.authorization_header_for_agent_task key ~task_id

(* Decode + verify an AgentAssertion header against a public
   key: strict base64url-no-pad envelope, BTreeMap field set,
   signature over "{runtime}:{task}:{timestamp}". *)
let verify_authorization_header ~public_key header =
  let prefix = "AgentAssertion " in
  if not (U.starts_with ~prefix header) then
    Error "invalid agent assertion header"
  else
    let encoded =
      String.sub header (String.length prefix)
        (String.length header - String.length prefix)
    in
    if String.contains encoded '=' || String.contains encoded '+'
       || String.contains encoded '/'
    then Error "invalid agent assertion envelope"
    else
      match U.base64url_decode encoded with
      | Error _ -> Error "invalid agent assertion envelope"
      | Ok bytes -> (
          match J.of_string bytes with
          | Error _ -> Error "invalid agent assertion envelope"
          | Ok j -> (
              match
                ( J.get_string "agent_runtime_id" j,
                  J.get_string "task_id" j,
                  J.get_string "timestamp" j,
                  J.get_string "signature" j )
              with
              | Some runtime, Some task, Some timestamp, Some signature -> (
                  match AI.b64_standard_decode_strict signature with
                  | Ok raw
                    when C.ed_verify public_key
                           (runtime ^ ":" ^ task ^ ":" ^ timestamp)
                           raw ->
                      Ok
                        {
                          AI.agent_runtime_id = runtime;
                          task_id = task;
                          timestamp;
                          signature;
                        }
                  | _ -> Error "invalid agent assertion signature")
              | _ -> Error "invalid agent assertion envelope"))

(* ---------- URLs ---------- *)

let agent_registration_url = AI.agent_registration_url
let agent_task_registration_url = AI.agent_task_registration_url
let agent_identity_jwks_url = AI.agent_identity_jwks_url

(* ---------- registration errors / retryable chain ---------- *)

type registration_http_error = AI.registration_http_error = {
  operation : string;
  status : int;
  body : string;
}

let registration_http_error_to_string =
  AI.registration_http_error_to_string

let registration_http_error_status e = e.status
let is_retryable_registration_status = AI.is_retryable_registration_status
let is_retryable_registration_error = AI.is_retryable_registration_error
let truncate_body = AI.truncate_body

(* ---------- JWT claims / JWKS ---------- *)

type jwt_claims = AI.jwt_claims = {
  iss : string;
  aud : string;
  iat : int64;
  exp : int64;
  agent_runtime_id : string;
  agent_private_key : string;
  account_id : string;
  chatgpt_user_id : string;
  email : string option;
  plan_type : string;
  chatgpt_account_is_fedramp : bool;
}

let claims_of_json = AI.claims_of_json
let decode_jwt_payload = AI.decode_jwt_payload
let fetch_jwks = AI.fetch_jwks
let jwks_of_json = AI.jwks_of_json

let decode_agent_identity_jwt_at ~now jwt jwks =
  AI.decode_agent_identity_jwt ~now jwt jwks

let decode_agent_identity_jwt jwt jwks = AI.decode_agent_identity_jwt jwt jwks

(* JwkSet strict shape: {"keys":[...]} with object entries;
   a kid-less or non-RSA entry simply never matches, exactly
   where jsonwebtoken's find() skips it. *)
let jwks_shape_ok j =
  match J.get "keys" j with
  | Some (J.Arr keys) ->
      List.for_all (function J.Obj _ -> true | _ -> false) keys
  | _ -> false

let fetch_jwks_strict ~send ~jwt_base_url =
  let url = agent_identity_jwks_url jwt_base_url in
  match send { T.meth = "GET"; url; headers = []; body = None } with
  | Error _ -> Error "failed to request agent identity JWKS"
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error "agent identity JWKS endpoint returned an error"
      else
        match J.of_string resp.T.body with
        | Ok j when jwks_shape_ok j -> Ok (AI.jwks_of_json j)
        | _ -> Error "failed to decode agent identity JWKS"

(* ---------- registration HTTP ladders ---------- *)

let register_task_request_json ~timestamp ~signature =
  J.obj [ ("timestamp", J.str timestamp); ("signature", J.str signature) ]

let register_agent_request_json ~abom ~public_key_ssh ~capabilities =
  J.obj
    [
      ("abom", AI.abom_to_json abom);
      ("agent_public_key", J.str public_key_ssh);
      ("capabilities", J.arr (List.map J.str capabilities));
      ("ttl", J.null);
    ]

let register_agent_response_of_json ~url j =
  let fields = match j with J.Obj fields -> fields | _ -> [] in
  let duplicates =
    List.length
      (List.filter (fun (k, _) -> k = "agent_runtime_id") fields)
    > 1
  in
  match J.get_string "agent_runtime_id" j with
  | Some id when not duplicates -> Ok id
  | _ ->
      Error
        (Printf.sprintf "failed to parse agent identity response from %s" url)

let task_id_from_response = AI.task_id_from_response
let decrypt_task_id_response = AI.decrypt_task_id_response

(* register_agent_task with an injected clock: signing happens
   before any send, so a bad key never reaches the wire. *)
let register_agent_task_at ~send ~now ~authapi_base_url key =
  let timestamp = U.rfc3339_of_epoch now in
  match AI.sign_task_registration_payload key ~timestamp with
  | Error e -> Error e
  | Ok signature ->
      let url =
        AI.agent_task_registration_url authapi_base_url key.agent_runtime_id
      in
      let body =
        J.to_string (register_task_request_json ~timestamp ~signature)
      in
      (match
         send
           {
             T.meth = "POST";
             url;
             headers = [ ("content-type", "application/json") ];
             body = Some body;
           }
       with
       | Error _ -> Error AI.agent_task_registration_context
       | Ok resp ->
           if resp.T.status < 200 || resp.T.status >= 300 then
             Error
               (AI.registration_http_error_to_string
                  {
                    operation = "agent task registration";
                    status = resp.T.status;
                    body = AI.truncate_body resp.T.body;
                  })
           else
             match J.of_string resp.T.body with
             | Error _ -> Error AI.agent_task_registration_decode_context
             | Ok j -> AI.task_id_from_response key j)

let register_agent_task = AI.register_agent_task
let register_agent_identity = AI.register_agent_identity

(* ---------- login/src/auth/agent_identity.rs ---------- *)

let authapi_base_url_env_var = M.agent_identity_authapi_base_url_env_var
let jwks_base_url_env_var = M.agent_identity_jwks_base_url_env_var
let endpoint_override = M.agent_identity_endpoint_override
let jwks_base_url_matches = M.agent_identity_jwks_base_url_matches
let authapi_base_url = M.agent_identity_authapi_base_url
let require_authapi_base_url = M.require_agent_identity_authapi_base_url
let jwks_base_url = M.agent_identity_jwks_base_url
let record_needs_task_registration = M.record_needs_task_registration
let retry_registration = M.retry_registration
let classify_bootstrap_error = M.classify_bootstrap_error
let classify_bootstrap_error_typed = M.classify_bootstrap_error_typed
let bootstrap_unavailable_of_error = M.bootstrap_unavailable_of_error
let agent_identity_auth_error_to_string =
  M.agent_identity_auth_error_to_string

type bootstrap_error = M.agent_identity_bootstrap_error = {
  bootstrap_message : string;
  retryable_registration : bool;
}

let retryable_registration_error = M.retryable_registration_error
let plain_bootstrap_error = M.plain_bootstrap_error

let is_retryable_io_registration_error error =
  error.retryable_registration

let retryable_wrapper_message message =
  "retryable agent identity registration failure: " ^ message

(* Wrap a registration result the way register_task_for_record /
   register_managed_* do: retryable causes keep their message
   inside the retryable wrapper, others pass through plain. *)
let wrap_registration_result ~causes = function
  | Ok value -> Ok value
  | Error message ->
      if AI.is_retryable_registration_error causes then
        Error (M.retryable_registration_error message)
      else Error (M.plain_bootstrap_error message)

type record = M.agent_identity_record = {
  agent_runtime_id : string;
  agent_private_key : string;
  account_id : string;
  chatgpt_user_id : string;
  email : string option;
  plan_type : string;
  chatgpt_account_is_fedramp : bool;
  task_id : string option;
}

let key_for_record (record : record) : key =
  {
    agent_runtime_id = record.agent_runtime_id;
    private_key_pkcs8_base64 = record.agent_private_key;
  }

type auth = { record : record }

(* AgentIdentityAuth::from_record: the stored key must parse
   before any task registration is attempted; a present,
   non-blank task id is kept without traffic. *)
let auth_from_record ~register_task (record : record) =
  match AI.public_key_ssh_from_private_key record.agent_private_key with
  | Error e -> Error (M.plain_bootstrap_error e)
  | Ok _ ->
      if M.record_needs_task_registration record then
        match register_task record with
        | Ok task_id -> Ok { record = { record with task_id = Some task_id } }
        | Error e -> Error e
      else Ok { record }

let auth_from_initialized_record (record : record) ~run_task_id =
  { record = { record with task_id = Some run_task_id } }

let auth_record auth = auth.record

let auth_run_task_id auth =
  match auth.record.task_id with
  | Some task_id -> task_id
  | None ->
      invalid_arg
        "AgentIdentityAuth should only be constructed with a task_id"

let auth_account_id auth = auth.record.account_id
let auth_chatgpt_user_id auth = auth.record.chatgpt_user_id
let auth_email auth = auth.record.email
let auth_plan_type auth = auth.record.plan_type
let auth_is_fedramp_account auth = auth.record.chatgpt_account_is_fedramp

let record_of_claims (claims : jwt_claims) : record =
  {
    agent_runtime_id = claims.agent_runtime_id;
    agent_private_key = claims.agent_private_key;
    account_id = claims.account_id;
    chatgpt_user_id = claims.chatgpt_user_id;
    email = claims.email;
    plan_type = claims.plan_type;
    chatgpt_account_is_fedramp = claims.chatgpt_account_is_fedramp;
    task_id = None;
  }

let record_matches_managed_binding = M.record_matches_managed_chatgpt_binding

type managed_binding = {
  binding_account_id : string;
  binding_chatgpt_user_id : string;
  binding_email : string option;
  binding_plan_type : string;
  binding_is_fedramp : bool;
  binding_access_token : string;
}

(* register_managed_chatgpt_agent_identity ladder with injected
   effects in upstream order: generate material, build the
   client for the registration URL, retry the registration,
   classify under "agent identity registration", build the
   record, then from_record under "agent task registration". *)
let register_managed ~generate ~create_client ~register ~register_task
    ~authapi_base_url ~session_source ~version binding =
  match generate () with
  | Error e -> Error (M.plain_bootstrap_error e)
  | Ok (key_material : generated_key_material) -> (
      let registration_url = AI.agent_registration_url authapi_base_url in
      match create_client registration_url with
      | Error e -> Error e
      | Ok client -> (
          let attempt () =
            register client
              ~abom:
                (build_abom ~version ~session_source
                   ~is_vscode:(session_source = "vscode") ~os:"linux")
              ~capabilities:M.managed_registration_capabilities
              ~key_material binding
          in
          match M.retry_registration attempt with
          | Error e ->
              Error
                (M.classify_bootstrap_error
                   ~operation:M.managed_registration_operation e)
          | Ok runtime_id ->
              let record =
                M.record_of_managed_binding ~runtime_id
                  ~private_key:key_material.private_key_pkcs8_base64
                  ~account_id:binding.binding_account_id
                  ~chatgpt_user_id:binding.binding_chatgpt_user_id
                  ~email:binding.binding_email
                  ~plan_type:binding.binding_plan_type
                  ~chatgpt_account_is_fedramp:binding.binding_is_fedramp
              in
              (match auth_from_record ~register_task record with
              | Ok auth -> Ok auth
              | Error e ->
                  Error
                    (M.classify_bootstrap_error
                       ~operation:M.managed_task_registration_operation e))))

(* verified_record_from_jwt ladder: the unverified record
   pre-check runs before any JWKS traffic, the JWKS base is
   selected (override match/mismatch arms), the client is
   built for the JWKS URL, then fetch + verify. *)
let verified_record_from_jwt ~getenv ~precheck ~create_client ~fetch
    ~decode ~jwt ~chatgpt_base_url () =
  match precheck jwt with
  | Error e -> Error (M.plain_bootstrap_error e)
  | Ok () -> (
      match M.agent_identity_jwks_base_url ~getenv ~chatgpt_base_url () with
      | Error e -> Error (M.plain_bootstrap_error e)
      | Ok base_url -> (
          let jwks_url = AI.agent_identity_jwks_url base_url in
          match create_client jwks_url with
          | Error e -> Error e
          | Ok client -> (
              match fetch client base_url with
              | Error e -> Error (M.plain_bootstrap_error e)
              | Ok jwks -> (
                  match decode jwt (Some jwks) with
                  | Error e -> Error (M.plain_bootstrap_error e)
                  | Ok claims -> Ok (record_of_claims claims)))))

let auth_from_jwt ~verified_record ~register_task =
  match verified_record with
  | Error e -> Error e
  | Ok record -> auth_from_record ~register_task record

(* register_task_for_record_with_retries: client built for the
   task URL first, then the retry ladder wraps each attempt's
   retryable classification. *)
let register_task_with_retries ~create_client ~register ~authapi_base_url
    (record : record) =
  let task_url =
    AI.agent_task_registration_url authapi_base_url record.agent_runtime_id
  in
  match create_client task_url with
  | Error e -> Error e
  | Ok client ->
      M.retry_registration (fun () ->
          register client (key_for_record record))

let auth_debug auth =
  Printf.sprintf
    "AgentIdentityAuth { record: AgentIdentityAuthRecord { \
     agent_runtime_id: %S, agent_private_key: \"<redacted>\", \
     account_id: %S, chatgpt_user_id: %S, task_id: %s } }"
    auth.record.agent_runtime_id auth.record.account_id
    auth.record.chatgpt_user_id
    (match auth.record.task_id with
    | Some _ -> "Some(\"<redacted>\")"
    | None -> "None")
