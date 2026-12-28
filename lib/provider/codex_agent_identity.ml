(* Agent identity registration/bootstrap + assertion signing.
   Upstream: agent-identity/src/lib.rs,
   login/src/auth/agent_identity.rs (record surface in
   Codex_auth_modes).
   Reuse: Codex_crypto25519 (Ed25519/X25519/sealed box/RSA verify,
   ococ lib/x25519.ml field mechanism), Codex_age base64,
   Codex_transport sqrequest sending, Codex_http_client host
   policy. Credentials never logged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module C = Codex_crypto25519

let agent_task_registration_timeout_seconds = 30
let agent_identity_jwks_timeout_seconds = 10
let agent_identity_jwt_audience = "codex-app-server"
let agent_identity_jwt_issuer =
  "https://chatgpt.com/codex-backend/agent-identity"
let agent_registration_timeout_seconds = 15
let prod_authapi_base_url = "https://auth.openai.com/api/accounts"
let staging_authapi_base_url = "https://auth.api.openai.org/api/accounts"
let key_seed_bytes = 64
let key_derivation_context = "codex-agent-identity-ed25519-v1"

type chatgpt_environment = Production | Staging

let environment_chatgpt_base_url = function
  | Production -> "https://chatgpt.com/backend-api"
  | Staging -> "https://chatgpt-staging.com/backend-api"

let environment_authapi_base_url = function
  | Production -> prod_authapi_base_url
  | Staging -> staging_authapi_base_url

let environment_of_chatgpt_base_url base_url =
  match Codex_http_client.validate_endpoint_url base_url "chatgpt_base_url" with
  | Error e -> Error e
  | Ok url ->
      let host = Option.value url.Codex_http_client.host ~default:"" in
      let port =
        Option.value url.Codex_http_client.port
          ~default:
            (match String.lowercase_ascii url.Codex_http_client.scheme with
            | "https" | "wss" -> 443
            | "http" | "ws" -> 80
            | _ -> -1)
      in
      let path = U.trim_end_matches '/' url.Codex_http_client.path in
      if
        not
          (Codex_http_client.is_allowed_chatgpt_host host
           && port = 443
           && url.Codex_http_client.query = None
           && List.mem path [ ""; "/backend-api"; "/codex"; "/backend-api/codex" ])
      then
        Error
          "Agent Identity only supports production and staging ChatGPT environments"
      else if
        host = "chatgpt-staging.com"
        || U.ends_with ~suffix:".chatgpt-staging.com" host
      then Ok Staging
      else Ok Production

type agent_identity_key = {
  agent_runtime_id : string;
  private_key_pkcs8_base64 : string;
}

type agent_bill_of_materials = {
  agent_version : string;
  agent_harness_id : string;
  running_location : string;
}

let abom_to_json a =
  J.obj
    [ ("agent_version", J.str a.agent_version);
      ("agent_harness_id", J.str a.agent_harness_id);
      ("running_location", J.str a.running_location) ]

(* build_abom: session_source string as upstream Display *)
let build_abom ~version ~session_source =
  {
    agent_version = version;
    agent_harness_id =
      (if session_source = "vscode" then "codex-app" else "codex-cli");
    running_location = session_source ^ "-linux";
  }

(* ---------- PKCS#8 Ed25519 key material ---------- *)

let pkcs8_prefix =
  "\x30\x2e\x02\x01\x00\x30\x05\x06\x03\x2b\x65\x70\x04\x22\x04\x20"

(* base64 STANDARD engine: canonical padding required, no
   whitespace, no url-safe alphabet, zero trailing bits. *)
let b64_standard_decode_strict s =
  let n = String.length s in
  let value c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  if n = 0 then Ok ""
  else if n mod 4 <> 0 then Error "invalid base64 length"
  else
    let pad = if s.[n - 1] = '=' then if s.[n - 2] = '=' then 2 else 1 else 0 in
    let rec check i =
      i >= n - pad || (value s.[i] >= 0 && check (i + 1))
    in
    let trailing_ok =
      if pad = 1 then value s.[n - 2] land 3 = 0
      else if pad = 2 then value s.[n - 3] land 15 = 0
      else true
    in
    if not (check 0 && trailing_ok) then Error "invalid base64"
    else
      Codex_age.b64_decode_nopad (String.sub s 0 (n - pad))

let seed_of_pkcs8_base64 private_key_pkcs8_base64 =
  match b64_standard_decode_strict private_key_pkcs8_base64 with
  | Error _ -> Error "stored agent identity private key is not valid base64"
  | Ok der ->
      if
        String.length der = 48
        && String.sub der 0 16 = pkcs8_prefix
      then Ok (String.sub der 16 32)
      else Error "stored agent identity private key is not valid PKCS#8"

let pkcs8_base64_of_seed seed =
  Codex_age.b64_encode_padded (pkcs8_prefix ^ seed)

let append_ssh_string buf value =
  let len = String.length value in
  for i = 3 downto 0 do
    Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
  done;
  Buffer.add_string buf value

let encode_ssh_ed25519_public_key public_key =
  let buf = Buffer.create 51 in
  append_ssh_string buf "ssh-ed25519";
  append_ssh_string buf public_key;
  "ssh-ed25519 " ^ Codex_age.b64_encode_padded (Buffer.contents buf)

type generated_key_material = {
  private_key_pkcs8_base64 : string;
  public_key_ssh : string;
}

let generate_agent_key_material () =
  let seed_material = U.random_bytes key_seed_bytes in
  let digest = C.sha512 (key_derivation_context ^ seed_material) in
  let seed = String.sub digest 0 32 in
  {
    private_key_pkcs8_base64 = pkcs8_base64_of_seed seed;
    public_key_ssh = encode_ssh_ed25519_public_key (C.ed_public_key seed);
  }

let public_key_ssh_from_private_key private_key_pkcs8_base64 =
  match seed_of_pkcs8_base64 private_key_pkcs8_base64 with
  | Ok seed -> Ok (encode_ssh_ed25519_public_key (C.ed_public_key seed))
  | Error e -> Error e

let verifying_key_from_private_key private_key_pkcs8_base64 =
  match seed_of_pkcs8_base64 private_key_pkcs8_base64 with
  | Ok seed -> Ok (C.ed_public_key seed)
  | Error e -> Error e

(* curve25519_secret_key_from_signing_key *)
let curve25519_secret_of_seed seed =
  let digest = C.sha512 seed in
  let secret = Bytes.of_string (String.sub digest 0 32) in
  Bytes.set secret 0 (Char.chr (Char.code (Bytes.get secret 0) land 248));
  Bytes.set secret 31
    (Char.chr ((Char.code (Bytes.get secret 31) land 127) lor 64));
  Bytes.to_string secret

let curve25519_secret_from_private_key private_key_pkcs8_base64 =
  match seed_of_pkcs8_base64 private_key_pkcs8_base64 with
  | Ok seed -> Ok (curve25519_secret_of_seed seed)
  | Error e -> Error e

(* ---------- signing / assertion ---------- *)

let sign_payload (key : agent_identity_key) payload =
  match seed_of_pkcs8_base64 key.private_key_pkcs8_base64 with
  | Error e -> Error e
  | Ok seed -> Ok (Codex_age.b64_encode_padded (C.ed_sign seed payload))

let sign_task_registration_payload (key : agent_identity_key) ~timestamp =
  sign_payload key (key.agent_runtime_id ^ ":" ^ timestamp)

let sign_agent_assertion_payload (key : agent_identity_key) ~task_id ~timestamp =
  sign_payload key
    (Printf.sprintf "%s:%s:%s" key.agent_runtime_id task_id timestamp)

type assertion_envelope = {
  agent_runtime_id : string;
  task_id : string;
  timestamp : string;
  signature : string;
}

(* serialize_agent_assertion: BTreeMap key order *)
let serialize_agent_assertion envelope =
  let payload =
    J.to_string
      (J.obj
         [ ("agent_runtime_id", J.str envelope.agent_runtime_id);
           ("signature", J.str envelope.signature);
           ("task_id", J.str envelope.task_id);
           ("timestamp", J.str envelope.timestamp) ])
  in
  U.base64url_encode payload

let authorization_header_for_agent_task ?(now = Unix.gettimeofday ()) key ~task_id =
  let timestamp = U.rfc3339_of_epoch now in
  match sign_agent_assertion_payload key ~task_id ~timestamp with
  | Error e -> Error e
  | Ok signature ->
      Ok
        ("AgentAssertion "
        ^ serialize_agent_assertion
            {
              agent_runtime_id = key.agent_runtime_id;
              task_id;
              timestamp;
              signature;
            })

(* ---------- URLs ---------- *)

let authapi_url base api_path = U.trim_end_matches '/' base ^ api_path

let agent_registration_url base = authapi_url base "/v1/agent/register"

let agent_task_registration_url base agent_runtime_id =
  authapi_url base (Printf.sprintf "/v1/agent/%s/task/register" agent_runtime_id)

let agent_identity_jwks_url base =
  let trimmed = U.trim_end_matches '/' base in
  let contains_backend =
    let rec go i =
      i + 12 <= String.length trimmed
      && (String.sub trimmed i 12 = "/backend-api" || go (i + 1))
    in
    go 0
  in
  if contains_backend then trimmed ^ "/wham/agent-identities/jwks"
  else trimmed ^ "/agent-identities/jwks"

(* ---------- registration HTTP ---------- *)

type registration_http_error = {
  operation : string;
  status : int;
  body : string;
}

let registration_http_error_to_string e =
  if e.body = "" then
    Printf.sprintf "%s failed with status %s" e.operation
      (U.http_status_display e.status)
  else
    Printf.sprintf "%s failed with status %s: %s" e.operation
      (U.http_status_display e.status) e.body

let is_retryable_registration_status status =
  status = 429 || (status >= 500 && status <= 599)

(* body.len() > 512 bytes triggers chars().take(512) + "..." *)
let truncate_body body =
  if String.length body > 512 then U.utf8_take_chars 512 body ^ "..." else body

let decrypt_task_id_response (key : agent_identity_key) encrypted_task_id =
  match seed_of_pkcs8_base64 key.private_key_pkcs8_base64 with
  | Error e -> Error e
  | Ok seed -> (
      match b64_standard_decode_strict encrypted_task_id with
      | Error _ -> Error "encrypted task id is not valid base64"
      | Ok ciphertext ->
          let secret = curve25519_secret_of_seed seed in
          let public = C.x25519_base secret in
          (match
             C.sealed_box_open ~secret_key:secret ~public_key:public ciphertext
           with
           | Ok plaintext ->
               if U.utf8_is_valid plaintext then Ok plaintext
               else Error "decrypted task id is not valid UTF-8"
           | Error _ -> Error "failed to decrypt encrypted task id"))

(* RegisterTaskResponse serde: known fields are
   Option<String> (missing/null -> None, other types and
   duplicate known fields are decode errors); unknown fields
   are ignored. *)
let task_id_from_response (key : agent_identity_key) j =
  let fields = match j with J.Obj fields -> fields | _ -> [] in
  let known =
    [ "task_id"; "taskId"; "encrypted_task_id"; "encryptedTaskId" ]
  in
  let strict =
    match j with
    | J.Obj _ ->
        List.for_all
          (fun name ->
            let occurrences =
              List.filter (fun (k, _) -> k = name) fields
            in
            match occurrences with
            | [] | [ (_, J.Null) ] | [ (_, J.Str _) ] -> true
            | _ -> false)
          known
    | _ -> false
  in
  if not strict then
    Error "failed to decode agent task registration response"
  else
    match (J.get_string "task_id" j, J.get_string "taskId" j) with
    | Some id, _ -> Ok id
    | None, Some id -> Ok id
    | None, None -> (
        match
          ( J.get_string "encrypted_task_id" j,
            J.get_string "encryptedTaskId" j )
        with
        | Some enc, _ -> decrypt_task_id_response key enc
        | None, Some enc -> decrypt_task_id_response key enc
        | None, None ->
            Error "agent task registration response omitted task id")

let register_agent_task ~send ~authapi_base_url key =
  let timestamp = U.rfc3339_of_epoch (Unix.gettimeofday ()) in
  match sign_task_registration_payload key ~timestamp with
  | Error e -> Error e
  | Ok signature ->
      let url = agent_task_registration_url authapi_base_url key.agent_runtime_id in
      let body =
        J.to_string
          (J.obj
             [ ("timestamp", J.str timestamp); ("signature", J.str signature) ])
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
       | Error _ -> Error "failed to register agent task"
       | Ok resp ->
           if resp.T.status < 200 || resp.T.status >= 300 then
             Error
               (registration_http_error_to_string
                  {
                    operation = "agent task registration";
                    status = resp.T.status;
                    body = truncate_body resp.T.body;
                  })
           else
             match J.of_string resp.T.body with
             | Error _ -> Error "failed to decode agent task registration response"
             | Ok j -> task_id_from_response key j)

let register_agent_identity ~send ~authapi_base_url ~access_token
    ~is_fedramp_account ~key_material ~abom ~capabilities =
  let url = agent_registration_url authapi_base_url in
  let body =
    J.to_string
      (J.obj
         [ ("abom", abom_to_json abom);
           ("agent_public_key", J.str key_material.public_key_ssh);
           ("capabilities", J.arr (List.map J.str capabilities));
           ("ttl", J.null) ])
  in
  let headers =
    [ ("authorization", "Bearer " ^ access_token);
      ("content-type", "application/json") ]
    @ if is_fedramp_account then [ ("X-OpenAI-Fedramp", "true") ] else []
  in
  match send { T.meth = "POST"; url; headers; body = Some body } with
  | Error _ ->
      Error
        (Printf.sprintf "failed to send agent identity registration request to %s" url)
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (Printf.sprintf
             "agent identity registration failed for %s: status %d" url
             resp.T.status)
      else
        match J.of_string resp.T.body with
        | Ok j -> (
            (* RegisterAgentResponse serde: one required String;
               a duplicated known field is a decode error. *)
            let occurrences =
              match j with
              | J.Obj fields ->
                  List.filter (fun (k, _) -> k = "agent_runtime_id") fields
              | _ -> []
            in
            match occurrences with
            | [ (_, J.Str id) ] -> Ok id
            | _ ->
                Error (Printf.sprintf "failed to parse agent identity response from %s" url))
        | Error _ ->
            Error (Printf.sprintf "failed to parse agent identity response from %s" url)

(* ---------- JWT claims + JWKS RS256 verification ---------- *)

type jwt_claims = {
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

(* usize (u64 on this platform): "-0" is zero; fractions,
   exponents, negatives and above-u64 spellings fail.
   Values above Int64.max_int saturate instead of failing,
   since the only comparisons are against the current time
   (registered, round 80). *)
let usize_of_json j name =
  match J.get name j with
  | Some (J.Num "-0") -> Some 0L
  | Some (J.Num raw)
    when raw <> ""
         && String.for_all (fun c -> c >= '0' && c <= '9') raw -> (
      match J.as_u64 (J.Num raw) with
      | None -> None
      | Some bits ->
          if Int64.unsigned_compare bits Int64.max_int > 0 then
            Some Int64.max_int
          else Some bits)
  | _ -> None

let claims_of_json j =
  (* email: Option<String>; serde treats a missing Option
     field as None (upstream
     decode_agent_identity_jwt_accepts_missing_email), and a
     present null is also None. *)
  let email_ok =
    match J.get "email" j with
    | None | Some J.Null | Some (J.Str _) -> true
    | Some _ -> false
  in
  (* plan_type: AuthPlanType serde untagged Known/Unknown;
     the hc / education aliases normalize to the canonical
     enterprise / edu spellings (upstream
     decode_agent_identity_jwt_maps_raw_plan_aliases), exact
     known spellings and unknown values pass through. *)
  let normalize_plan_type = function
    | "hc" -> "enterprise"
    | "education" -> "edu"
    | raw -> raw
  in
  let duplicate_known =
    match j with
    | J.Obj fields ->
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          [
            "iss"; "aud"; "iat"; "exp"; "agent_runtime_id";
            "agent_private_key"; "account_id"; "chatgpt_user_id"; "email";
            "plan_type"; "chatgpt_account_is_fedramp";
          ]
    | _ -> true
  in
  match
    ( J.get_string "iss" j, J.get_string "aud" j, usize_of_json j "iat",
      usize_of_json j "exp", J.get_string "agent_runtime_id" j,
      J.get_string "agent_private_key" j, J.get_string "account_id" j,
      J.get_string "chatgpt_user_id" j, J.get_string "plan_type" j,
      J.get_bool "chatgpt_account_is_fedramp" j )
  with
  | ( Some iss, Some aud, Some iat, Some exp, Some agent_runtime_id,
      Some agent_private_key, Some account_id, Some chatgpt_user_id,
      Some plan_type, Some fedramp )
    when email_ok && not duplicate_known ->
      Some
        {
          iss; aud; iat; exp; agent_runtime_id; agent_private_key; account_id;
          chatgpt_user_id; email = J.get_string "email" j;
          plan_type = normalize_plan_type plan_type;
          chatgpt_account_is_fedramp = fedramp;
        }
  | _ -> None

let split_jwt jwt =
  match String.split_on_char '.' jwt with
  | [ h; p; s ] when h <> "" && p <> "" && s <> "" -> Some (h, p, s)
  | _ -> None

let decode_jwt_payload jwt =
  match split_jwt jwt with
  | None -> Error "invalid agent identity JWT format"
  | Some (_, payload_b64, _) -> (
      match U.base64url_decode payload_b64 with
      | Error _ -> Error "agent identity JWT payload is not valid base64url"
      | Ok bytes -> (
          match J.of_string bytes with
          | Error _ -> Error "agent identity JWT payload is not valid JSON"
          | Ok j -> (
              match claims_of_json j with
              | Some claims -> Ok claims
              | None -> Error "agent identity JWT payload is not valid JSON")))

type jwk = { kid : string; modulus_be : string; exponent_be : string }

(* JwkSet serde decode (jsonwebtoken): keys is a required
   Vec<Jwk>; every entry must be an object whose common
   Option fields are correctly typed when present, whose alg
   (when present) is a known Algorithm spelling, and whose
   kty selects a well-formed parameter set (RSA n/e, EC
   crv/x/y, oct k, OKP crv/x).  A malformed entry fails the
   whole decode; it is never silently dropped.  Only RSA
   entries with a kid and base64url-decodable n/e are carried
   into the local list: kidless or non-RSA entries can never
   be selected for RS256 verification, and an undecodable
   n/e fails closed at selection time (registered residual:
   upstream reports a key-build error there instead of
   kid-not-trusted). *)
let jwks_of_json_strict j =
  let opt_string_ok fields name =
    match List.assoc_opt name fields with
    | None | Some J.Null | Some (J.Str _) -> true
    | Some _ -> false
  in
  let opt_string_list_ok fields name =
    match List.assoc_opt name fields with
    | None | Some J.Null -> true
    | Some (J.Arr xs) ->
        List.for_all (function J.Str _ -> true | _ -> false) xs
    | Some _ -> false
  in
  let req_string fields name =
    match List.assoc_opt name fields with
    | Some (J.Str v) -> Some v
    | _ -> None
  in
  let entry key =
    match key with
    | J.Obj fields ->
        let alg_ok =
          match List.assoc_opt "alg" fields with
          | None | Some J.Null -> true
          | Some (J.Str alg) ->
              List.mem alg
                [ "HS256"; "HS384"; "HS512"; "ES256"; "ES384";
                  "RS256"; "RS384"; "RS512"; "PS256"; "PS384";
                  "PS512"; "EdDSA" ]
          | Some _ -> false
        in
        let common_ok =
          alg_ok
          && List.for_all (opt_string_ok fields)
               [ "kid"; "use"; "x5u"; "x5t"; "x5t#S256" ]
          && opt_string_list_ok fields "key_ops"
          && opt_string_list_ok fields "x5c"
        in
        if not common_ok then Error "failed to decode agent identity JWKS"
        else (
          match req_string fields "kty" with
          | Some "RSA" -> (
              match (req_string fields "n", req_string fields "e") with
              | Some n, Some e -> (
                  match
                    ( req_string fields "kid", U.base64url_decode n,
                      U.base64url_decode e )
                  with
                  | Some kid, Ok modulus_be, Ok exponent_be ->
                      Ok (Some { kid; modulus_be; exponent_be })
                  | _ -> Ok None)
              | _ -> Error "failed to decode agent identity JWKS")
          | Some "EC" ->
              if
                req_string fields "crv" <> None
                && req_string fields "x" <> None
                && req_string fields "y" <> None
              then Ok None
              else Error "failed to decode agent identity JWKS"
          | Some "oct" ->
              if req_string fields "k" <> None then Ok None
              else Error "failed to decode agent identity JWKS"
          | Some "OKP" ->
              if
                req_string fields "crv" <> None
                && req_string fields "x" <> None
              then Ok None
              else Error "failed to decode agent identity JWKS"
          | _ -> Error "failed to decode agent identity JWKS")
    | _ -> Error "failed to decode agent identity JWKS"
  in
  match j with
  | J.Obj fields -> (
      let keys_fields =
        List.filter (fun (k, _) -> k = "keys") fields
      in
      match keys_fields with
      | [ (_, J.Arr keys) ] ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | key :: rest -> (
                match entry key with
                | Error e -> Error e
                | Ok None -> go acc rest
                | Ok (Some jwk) -> go (jwk :: acc) rest)
          in
          go [] keys
      | _ -> Error "failed to decode agent identity JWKS")
  | _ -> Error "failed to decode agent identity JWKS"

(* Shaping wrapper for census callers that only count keys;
   the fetch path below uses the strict decode. *)
let jwks_of_json j =
  match jwks_of_json_strict j with Ok keys -> keys | Error _ -> []

let fetch_jwks ~send ~jwt_base_url =
  let url = agent_identity_jwks_url jwt_base_url in
  match send { T.meth = "GET"; url; headers = []; body = None } with
  | Error _ -> Error "failed to request agent identity JWKS"
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error "agent identity JWKS endpoint returned an error"
      else
        match J.of_string resp.T.body with
        | Ok j -> jwks_of_json_strict j
        | Error _ -> Error "failed to decode agent identity JWKS"

let decode_agent_identity_jwt ?(now = Int64.of_float (Unix.gettimeofday ())) jwt jwks =
  match jwks with
  | None -> decode_jwt_payload jwt
  | Some keys -> (
      match split_jwt jwt with
      | None -> Error "invalid agent identity JWT format"
      | Some (header_b64, payload_b64, sig_b64) -> (
          let header =
            match U.base64url_decode header_b64 with
            | Ok bytes -> J.of_string bytes
            | Error _ -> Error "b64"
          in
          match header with
          | Error _ -> Error "failed to decode agent identity JWT header"
          | Ok header_j -> (
              match J.get_string "kid" header_j with
              | None -> Error "agent identity JWT header does not include a kid"
              | Some kid -> (
                  match List.find_opt (fun k -> k.kid = kid) keys with
                  | None ->
                      Error
                        (Printf.sprintf "agent identity JWT kid %s is not trusted" kid)
                  | Some jwk -> (
                      match
                        (decode_jwt_payload jwt, U.base64url_decode sig_b64)
                      with
                      | Ok claims, Ok signature ->
                          let signing_input = header_b64 ^ "." ^ payload_b64 in
                          let alg = J.get_string "alg" header_j in
                          if
                            alg <> Some "RS256"
                            || claims.iss <> agent_identity_jwt_issuer
                            || claims.aud <> agent_identity_jwt_audience
                            || claims.exp < Int64.sub now 60L
                            || (match usize_of_json
                                        (match decode_jwt_payload jwt with
                                         | Ok _ -> (
                                             match split_jwt jwt with
                                             | Some (_, p, _) -> (
                                                 match
                                                   U.base64url_decode p
                                                 with
                                                 | Ok bytes -> (
                                                     match J.of_string bytes with
                                                     | Ok jj -> jj
                                                     | Error _ -> J.null)
                                                 | Error _ -> J.null)
                                             | None -> J.null)
                                         | Error _ -> J.null)
                                        "nbf"
                                with
                               | Some nbf -> nbf > Int64.add now 60L
                               | None -> false)
                            || not
                                 (C.rsa_verify_pkcs1_sha256
                                    ~modulus_be:jwk.modulus_be
                                    ~exponent_be:jwk.exponent_be
                                    ~message:signing_input ~signature)
                          then Error "failed to verify agent identity JWT"
                          else Ok claims
                      | _ -> Error "failed to verify agent identity JWT")))))

(* is_retryable_registration_error over an anyhow chain: any
   cause that is a registration HTTP error with 429/5xx, or
   an HttpError with such a status, or a timeout/connect/
   request HttpError without a status. *)
type registration_error_cause =
  | Registration_http_cause of int
  | Http_status_cause of int
  | Http_timeout_cause
  | Http_connect_cause
  | Http_request_cause
  | Other_cause of string

let is_retryable_registration_cause = function
  | Registration_http_cause status -> is_retryable_registration_status status
  | Http_status_cause status -> is_retryable_registration_status status
  | Http_timeout_cause | Http_connect_cause | Http_request_cause -> true
  | Other_cause _ -> false

let is_retryable_registration_error causes =
  List.exists is_retryable_registration_cause causes

(* register_agent_task / register_agent_identity error
   shaping: transport failure context strings verbatim;
   non-success task registration is the typed HTTP error
   above (retryable by status), while agent registration
   goes through error_for_status with its context. *)
let agent_task_registration_context = "failed to register agent task"

let agent_task_registration_decode_context =
  "failed to decode agent task registration response"

let agent_registration_send_context url =
  Printf.sprintf "failed to send agent identity registration request to %s" url

let agent_registration_failed_context url =
  Printf.sprintf "agent identity registration failed for %s" url

let agent_registration_parse_context url =
  Printf.sprintf "failed to parse agent identity response from %s" url

(* Decrypted task id must be UTF-8. *)
let task_id_plaintext_to_string plaintext =
  if U.utf8_is_valid plaintext then Ok plaintext
  else Error "decrypted task id is not valid UTF-8"
