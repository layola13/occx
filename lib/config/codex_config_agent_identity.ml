(* Agent Identity slice (unit-test round 19, config line): the
   decision bodies of agent-identity/src/lib.rs whose neighbours
   already live in this partition (auth claims / plan serde in
   Codex_config_auth_claims_proxy_routing, allowed ChatGPT hosts
   and URL facts in Codex_config_http_client_surface, Ed25519
   sign/verify in Codex_config_tls_public_key, RSA PKCS#1 v1.5
   verify in Codex_config_plugin_archive_download, JSON values in
   Codex_config_cloud_bundle_delivery).

   Upstream semantics pinned here:
   - ChatGptEnvironment::from_chatgpt_base_url: endpoint
     validation first (HTTPS or loopback HTTP, no userinfo, no
     fragment), then allowed-host + port 443 + no query + path in
     {"", /backend-api, /codex, /backend-api/codex} after
     trimming trailing slashes; staging iff the host is
     chatgpt-staging.com or a subdomain of it.
   - AgentIdentityJwtClaims serde shape: iss/aud/iat/exp/
     agent_runtime_id/agent_private_key/account_id/
     chatgpt_user_id/plan_type/chatgpt_account_is_fedramp
     required, email optional (missing or null), iat/exp usize,
     plan_type through the case-sensitive PlanType serde table
     (hc alias maps to Enterprise, unknown spellings stay
     Unknown), duplicate known fields error, unknown fields
     ignored.  The no-JWKS path is payload-only (exactly three
     non-empty segments; a fourth segment is an error here,
     unlike the login claim parser) and does NOT verify the
     signature, issuer, audience or expiry -- that is the
     upstream contract, pinned, not widened.
   - The JWKS path requires a kid header naming a trusted RSA
     key, RS256 only, a valid PKCS#1 v1.5 SHA-256 signature, and
     jsonwebtoken Validation defaults: iss/aud required and
     equal to the agent-identity constants, exp required and not
     expired beyond the 60s leeway.  Clock is injected.
   - Registration/task/JWKS URL joining trims trailing slashes
     from the base; the JWKS route inserts /wham when the base
     contains /backend-api anywhere.
   - Retryable registration errors: any cause in the chain that
     is a registration HTTP error or HTTP error with status 429
     or 5xx, or an HTTP timeout/connect/request error.
   - Task-id selection precedence task_id > taskId >
     encrypted_task_id > encryptedTaskId, with no emptiness
     check (Some("") wins); the encrypted arm goes through the
     injected unseal boundary (crypto_box XSalsa20Poly1305 has
     no body in this partition yet -- ledgered, not faked).
   - Ed25519 key material: PKCS#8 canonical form, SSH public
     key blob, assertion/registration payload signing formats,
     key derivation from 64 bytes of seed material
     (SHA-512(context || seed)[..32] as the Ed25519 seed; the
     OS RNG draw itself is the caller's), Curve25519 secret
     derivation (clamped SHA-512(seed)[..32]).
   - ABOM harness id: VSCode -> codex-app, every other session
     source -> codex-cli; running_location is
     "<session-source-display>-<os>".

   Reuse: modules named above; no linking outside the partition.
   ococ has no agent-identity surface. *)

module Live = Codex_config_auth_claims_proxy_routing
module C = Codex_config_cloud_bundle_delivery
module H = Codex_config_http_client_surface
module Pk = Codex_config_tls_public_key
module Crypto = Codex_config_tls_crypto
module Archive = Codex_config_plugin_archive_download

let agent_task_registration_timeout_secs = 30
let agent_identity_jwks_timeout_secs = 10
let agent_registration_timeout_secs = 15
let agent_identity_jwt_audience = "codex-app-server"

let agent_identity_jwt_issuer =
  "https://chatgpt.com/codex-backend/agent-identity"

let prod_agent_identity_authapi_base_url =
  "https://auth.openai.com/api/accounts"

let staging_agent_identity_authapi_base_url =
  "https://auth.api.openai.org/api/accounts"

let agent_identity_key_seed_bytes = 64
let agent_identity_key_derivation_context = "codex-agent-identity-ed25519-v1"

(* ---------- base64 standard / url-no-pad encode ---------- *)

let base64_encode_with alphabet pad bytes =
  let n = String.length bytes in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code bytes.[i] in
      let b = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
      else if pad then Buffer.add_char buf '=';
      if i + 2 < n then Buffer.add_char buf alphabet.[c land 63]
      else if pad then Buffer.add_char buf '=';
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_standard_encode =
  base64_encode_with
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" true

let base64_url_no_pad_encode =
  base64_encode_with
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    false

(* BASE64_STANDARD decode: canonical padding required, no
   whitespace, standard alphabet only. *)
let base64_standard_decode input =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length input in
  if n mod 4 <> 0 then Error "invalid base64 length"
  else begin
    let pad =
      if n >= 2 && input.[n - 1] = '=' && input.[n - 2] = '=' then 2
      else if n >= 1 && input.[n - 1] = '=' then 1
      else 0
    in
    let buf = Buffer.create (n / 4 * 3) in
    let ok = ref true in
    for i = 0 to n / 4 - 1 do
      let chunk = String.sub input (i * 4) 4 in
      let last = i = n / 4 - 1 in
      let vals =
        Array.init 4 (fun j ->
            if chunk.[j] = '=' then
              if last && j >= 4 - pad then 0
              else begin
                ok := false;
                0
              end
            else
              let v = value chunk.[j] in
              if v < 0 then ok := false;
              max v 0)
      in
      Buffer.add_char buf
        (Char.chr ((vals.(0) lsl 2) lor (vals.(1) lsr 4)));
      if not (last && pad = 2) then
        Buffer.add_char buf
          (Char.chr (((vals.(1) land 15) lsl 4) lor (vals.(2) lsr 2)));
      if not (last && pad >= 1) then
        Buffer.add_char buf
          (Char.chr (((vals.(2) land 3) lsl 6) lor vals.(3)))
    done;
    if !ok then Ok (Buffer.contents buf) else Error "invalid base64 symbol"
  end

(* ---------- ChatGptEnvironment ---------- *)

type chatgpt_environment = Production | Staging

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let trim_end_matches s c =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

(* validate_endpoint_url (http-client lib.rs): errors name the
   field, never the URL.  Loopback HTTP passes this layer and is
   rejected by the environment layer below. *)
(* Url::parse rejects a non-numeric port; parse_url_facts drops
   it to None, so re-check the authority port syntax here or
   "chatgpt.com:443.evil.example" would pass as port 443. *)
let authority_port_syntax_ok value =
  match String.index_opt value '/' with
  | _ -> (
      let scheme_end =
        let rec find i =
          if i + 2 < String.length value
             && String.sub value i 3 = "://"
          then Some (i + 3)
          else if i < String.length value then find (i + 1)
          else None
        in
        find 0
      in
      match scheme_end with
      | None -> false
      | Some start ->
          let rest = String.sub value start (String.length value - start) in
          let authority =
            match
              String.index_opt rest '/'
            with
            | Some i -> String.sub rest 0 i
            | None -> (
                match String.index_opt rest '?' with
                | Some i -> String.sub rest 0 i
                | None -> (
                    match String.index_opt rest '#' with
                    | Some i -> String.sub rest 0 i
                    | None -> rest))
          in
          let hostport =
            match String.rindex_opt authority '@' with
            | Some at ->
                String.sub authority (at + 1)
                  (String.length authority - at - 1)
            | None -> authority
          in
          if String.length hostport > 0 && hostport.[0] = '[' then
            match String.index_opt hostport ']' with
            | Some close ->
                let tail =
                  String.sub hostport (close + 1)
                    (String.length hostport - close - 1)
                in
                tail = ""
                || (String.length tail > 0 && tail.[0] = ':'
                   && String.for_all
                        (fun c -> c >= '0' && c <= '9')
                        (String.sub tail 1 (String.length tail - 1)))
            | None -> false
          else
            match String.rindex_opt hostport ':' with
            | None -> true
            | Some colon ->
                String.for_all
                  (fun c -> c >= '0' && c <= '9')
                  (String.sub hostport (colon + 1)
                     (String.length hostport - colon - 1)))

let validate_endpoint_url value field =
  if not (authority_port_syntax_ok value) then
    Error (Printf.sprintf "invalid %s URL" field)
  else
  match H.parse_url_facts value with
  | None -> Error (Printf.sprintf "invalid %s URL" field)
  | Some url ->
      let loopback =
        match url.H.uf_host with
        | Some host ->
            String.lowercase_ascii host = "localhost"
            || host = "127.0.0.1" || host = "[::1]"
            || (String.length host > 4
               && String.sub host 0 4 = "127.")
        | None -> false
      in
      if
        url.H.uf_host = None || url.H.uf_username <> ""
        || url.H.uf_password <> None || String.contains value '#'
        || not
             (url.H.uf_scheme = "https"
             || (url.H.uf_scheme = "http" && loopback))
      then
        Error
          (Printf.sprintf
             "%s must use HTTPS (or loopback HTTP), without userinfo or a \
              fragment"
             field)
      else Ok url

let environment_of_chatgpt_base_url chatgpt_base_url =
  match validate_endpoint_url chatgpt_base_url "chatgpt_base_url" with
  | Error _ as e -> e
  | Ok url ->
      let host = Option.value url.H.uf_host ~default:"" in
      let path = trim_end_matches url.H.uf_path '/' in
      if
        H.is_allowed_chatgpt_host host
        && H.url_port_or_known_default url = Some 443
        && url.H.uf_query = None
        && List.mem path [ ""; "/backend-api"; "/codex"; "/backend-api/codex" ]
      then
        if host = "chatgpt-staging.com" || ends_with host ".chatgpt-staging.com"
        then Ok Staging
        else Ok Production
      else
        Error
          "Agent Identity only supports production and staging ChatGPT \
           environments"

let environment_chatgpt_base_url = function
  | Production -> "https://chatgpt.com/backend-api"
  | Staging -> "https://chatgpt-staging.com/backend-api"

let environment_authapi_base_url = function
  | Production -> prod_agent_identity_authapi_base_url
  | Staging -> staging_agent_identity_authapi_base_url

(* ---------- URLs ---------- *)

let authapi_url base api_path = trim_end_matches base '/' ^ api_path

let agent_registration_url base = authapi_url base "/v1/agent/register"

let agent_task_registration_url base agent_runtime_id =
  authapi_url base
    (Printf.sprintf "/v1/agent/%s/task/register" agent_runtime_id)

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let agent_identity_jwks_url base =
  let trimmed = trim_end_matches base '/' in
  if contains_sub trimmed "/backend-api" then
    trimmed ^ "/wham/agent-identities/jwks"
  else trimmed ^ "/agent-identities/jwks"

(* ---------- registration errors / retry ---------- *)

type registration_http_error = {
  reg_operation : string;
  reg_status : int;
  reg_body : string;
}

let registration_http_error_to_string e =
  if e.reg_body = "" then
    Printf.sprintf "%s failed with status %d" e.reg_operation e.reg_status
  else
    Printf.sprintf "%s failed with status %d: %s" e.reg_operation e.reg_status
      e.reg_body

(* Error-chain causes, outermost first; the upstream walk is
   chain().any(...), so order does not matter, presence does. *)
type registration_error_cause =
  | Cause_registration_http of int
  | Cause_http_status of int
  | Cause_http_timeout
  | Cause_http_connect
  | Cause_http_request
  | Cause_other

let is_retryable_registration_status status =
  status = 429 || (status >= 500 && status <= 599)

let is_retryable_registration_error causes =
  List.exists
    (function
      | Cause_registration_http status | Cause_http_status status ->
          is_retryable_registration_status status
      | Cause_http_timeout | Cause_http_connect | Cause_http_request -> true
      | Cause_other -> false)
    causes

(* register_agent_task error body: truncated to 512 chars plus
   "..." when longer (chars, not bytes). *)
let truncate_registration_error_body body =
  let chars = ref [] in
  let i = ref 0 in
  let n = String.length body in
  while !i < n do
    let len =
      let c = Char.code body.[!i] in
      if c < 0x80 then 1
      else if c < 0xe0 then 2
      else if c < 0xf0 then 3
      else 4
    in
    let len = min len (n - !i) in
    chars := String.sub body !i len :: !chars;
    i := !i + len
  done;
  let chars = List.rev !chars in
  if List.length chars > 512 then
    String.concat "" (List.filteri (fun idx _ -> idx < 512) chars) ^ "..."
  else body

(* ---------- ABOM / session source ---------- *)

type session_source =
  | Source_cli
  | Source_vscode
  | Source_exec
  | Source_mcp
  | Source_custom of string
  | Source_internal of string
  | Source_sub_agent of string
  | Source_unknown

let session_source_display = function
  | Source_cli -> "cli"
  | Source_vscode -> "vscode"
  | Source_exec -> "exec"
  | Source_mcp -> "mcp"
  | Source_custom s -> s
  | Source_internal s -> "internal_" ^ s
  | Source_sub_agent s -> "subagent_" ^ s
  | Source_unknown -> "unknown"

type agent_bill_of_materials = {
  abom_agent_version : string;
  abom_agent_harness_id : string;
  abom_running_location : string;
}

(* agent_version is CARGO_PKG_VERSION and os is
   std::env::consts::OS upstream; both injected here. *)
let build_abom ~agent_version ~os session_source =
  { abom_agent_version = agent_version;
    abom_agent_harness_id =
      (match session_source with
      | Source_vscode -> "codex-app"
      | Source_cli | Source_exec | Source_mcp | Source_custom _
      | Source_internal _ | Source_sub_agent _ | Source_unknown ->
          "codex-cli");
    abom_running_location = session_source_display session_source ^ "-" ^ os
  }

let abom_to_json abom =
  C.Json_object
    [ ("agent_version", C.Json_string abom.abom_agent_version);
      ("agent_harness_id", C.Json_string abom.abom_agent_harness_id);
      ("running_location", C.Json_string abom.abom_running_location) ]

(* RegisterAgentRequest wire shape: ttl is always None upstream
   (serialized as null, no skip). *)
let register_agent_request_json ~abom ~agent_public_key ~capabilities =
  C.Json_object
    [ ("abom", abom_to_json abom);
      ("agent_public_key", C.Json_string agent_public_key);
      ( "capabilities",
        C.Json_array (List.map (fun c -> C.Json_string c) capabilities) );
      ("ttl", C.Json_null) ]

let register_agent_headers ~is_fedramp_account =
  if is_fedramp_account then [ ("X-OpenAI-Fedramp", "true") ] else []

let register_task_request_json ~timestamp ~signature =
  C.Json_object
    [ ("timestamp", C.Json_string timestamp);
      ("signature", C.Json_string signature) ]

(* ---------- Ed25519 key material ---------- *)

let pkcs8_ed25519_prefix =
  "\x30\x2e\x02\x01\x00\x30\x05\x06\x03\x2b\x65\x70\x04\x22\x04\x20"

let seed_of_private_key_pkcs8_base64 private_key_pkcs8_base64 =
  match base64_standard_decode private_key_pkcs8_base64 with
  | Error _ -> Error "stored agent identity private key is not valid base64"
  | Ok der ->
      let plen = String.length pkcs8_ed25519_prefix in
      if
        String.length der = plen + 32
        && String.sub der 0 plen = pkcs8_ed25519_prefix
      then Ok (String.sub der plen 32)
      else Error "stored agent identity private key is not valid PKCS#8"

let private_key_pkcs8_base64_of_seed seed =
  base64_standard_encode (pkcs8_ed25519_prefix ^ seed)

let encode_ssh_ed25519_public_key public_key =
  let blob = Buffer.create 51 in
  let append_string value =
    let len = String.length value in
    Buffer.add_string blob
      (String.init 4 (fun i ->
           Char.chr ((len lsr (8 * (3 - i))) land 0xff)));
    Buffer.add_string blob value
  in
  append_string "ssh-ed25519";
  append_string public_key;
  "ssh-ed25519 " ^ base64_standard_encode (Buffer.contents blob)

type generated_agent_key_material = {
  gen_private_key_pkcs8_base64 : string;
  gen_public_key_ssh : string;
}

(* generate_agent_key_material with the 64-byte OsRng draw
   injected: seed = SHA-512(context || seed_material)[..32]. *)
let key_material_of_seed_material seed_material =
  if String.length seed_material <> agent_identity_key_seed_bytes then
    Error "failed to generate agent identity private key seed material"
  else
    let digest =
      Crypto.sha512 (agent_identity_key_derivation_context ^ seed_material)
    in
    let seed = String.sub digest 0 32 in
    Ok
      { gen_private_key_pkcs8_base64 = private_key_pkcs8_base64_of_seed seed;
        gen_public_key_ssh =
          encode_ssh_ed25519_public_key (Pk.Bear_ec.ed_public_key seed) }

let public_key_ssh_of_private_key_pkcs8_base64 private_key_pkcs8_base64 =
  match seed_of_private_key_pkcs8_base64 private_key_pkcs8_base64 with
  | Error _ as e -> e
  | Ok seed ->
      Ok (encode_ssh_ed25519_public_key (Pk.Bear_ec.ed_public_key seed))

let verifying_key_of_private_key_pkcs8_base64 private_key_pkcs8_base64 =
  match seed_of_private_key_pkcs8_base64 private_key_pkcs8_base64 with
  | Error _ as e -> e
  | Ok seed -> Ok (Pk.Bear_ec.ed_public_key seed)

(* curve25519_secret_key_from_signing_key: clamped
   SHA-512(seed)[..32] -- note this hashes the 32-byte seed
   (SigningKey::to_bytes), not the clamped Ed25519 scalar. *)
let curve25519_secret_of_seed seed =
  let digest = Crypto.sha512 seed in
  let secret = Bytes.of_string (String.sub digest 0 32) in
  Bytes.set secret 0 (Char.chr (Char.code (Bytes.get secret 0) land 248));
  Bytes.set secret 31
    (Char.chr ((Char.code (Bytes.get secret 31) land 127) lor 64));
  Bytes.to_string secret

let curve25519_secret_of_private_key_pkcs8_base64 private_key_pkcs8_base64 =
  match seed_of_private_key_pkcs8_base64 private_key_pkcs8_base64 with
  | Error _ as e -> e
  | Ok seed -> Ok (curve25519_secret_of_seed seed)

(* ---------- signing payloads / assertion header ---------- *)

type agent_identity_key = {
  key_agent_runtime_id : string;
  key_private_key_pkcs8_base64 : string;
}

let sign_payload key payload =
  match seed_of_private_key_pkcs8_base64 key.key_private_key_pkcs8_base64 with
  | Error _ as e -> e
  | Ok seed -> Ok (base64_standard_encode (Pk.Bear_ec.ed_sign seed payload))

let sign_task_registration_payload key ~timestamp =
  sign_payload key (key.key_agent_runtime_id ^ ":" ^ timestamp)

let sign_agent_assertion_payload key ~task_id ~timestamp =
  sign_payload key
    (key.key_agent_runtime_id ^ ":" ^ task_id ^ ":" ^ timestamp)

(* BTreeMap serialization: keys sorted agent_runtime_id,
   signature, task_id, timestamp; base64url-no-pad of the JSON. *)
let serialize_agent_assertion ~agent_runtime_id ~task_id ~timestamp
    ~signature =
  let json =
    C.Json_object
      [ ("agent_runtime_id", C.Json_string agent_runtime_id);
        ("signature", C.Json_string signature);
        ("task_id", C.Json_string task_id);
        ("timestamp", C.Json_string timestamp) ]
  in
  base64_url_no_pad_encode (C.json_to_string json)

(* authorization_header_for_agent_task with the RFC3339-seconds
   timestamp injected (Utc::now upstream). *)
let authorization_header_for_agent_task key ~task_id ~timestamp =
  match sign_agent_assertion_payload key ~task_id ~timestamp with
  | Error _ as e -> e
  | Ok signature ->
      Ok
        ("AgentAssertion "
        ^ serialize_agent_assertion
            ~agent_runtime_id:key.key_agent_runtime_id ~task_id ~timestamp
            ~signature)

(* ---------- task-id response selection ---------- *)

type register_task_response = {
  resp_task_id : string option;
  resp_task_id_camel : string option;
  resp_encrypted_task_id : string option;
  resp_encrypted_task_id_camel : string option;
}

let register_task_response_of_json value =
  let opt_string name =
    match Live.json_field value name with
    | None | Some C.Json_null -> Ok None
    | Some (C.Json_string s) -> Ok (Some s)
    | Some other ->
        Error
          (Printf.sprintf "invalid type: %s, expected a string for field `%s`"
             (C.json_unexpected other) name)
  in
  match value with
  | C.Json_object _ -> (
      match
        ( opt_string "task_id", opt_string "taskId",
          opt_string "encrypted_task_id", opt_string "encryptedTaskId" )
      with
      | Ok a, Ok b, Ok c, Ok d ->
          Ok
            { resp_task_id = a; resp_task_id_camel = b;
              resp_encrypted_task_id = c; resp_encrypted_task_id_camel = d }
      | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
      | _, _, _, Error e ->
          Error e)
  | other ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct RegisterTaskResponse"
           (C.json_unexpected other))

let valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xc2 && c <= 0xdf then cont (i + 1) && go (i + 2)
      else if c = 0xe0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xa0
        && Char.code s.[i + 1] <= 0xbf
        && cont (i + 2) && go (i + 3)
      else if c >= 0xe1 && c <= 0xec then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xed then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x9f
        && cont (i + 2) && go (i + 3)
      else if c >= 0xee && c <= 0xef then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xf0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90
        && Char.code s.[i + 1] <= 0xbf
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xf1 && c <= 0xf3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xf4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x8f
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* decrypt_task_id_response up to the crypto_box unseal
   boundary, which is injected: base64 first, then unseal, then
   UTF-8.  No unseal body exists in this partition yet. *)
let decrypt_task_id_response_with ~unseal key encrypted_task_id =
  match seed_of_private_key_pkcs8_base64 key.key_private_key_pkcs8_base64 with
  | Error _ as e -> e
  | Ok seed -> (
      match base64_standard_decode encrypted_task_id with
      | Error _ -> Error "encrypted task id is not valid base64"
      | Ok ciphertext -> (
          match unseal ~secret:(curve25519_secret_of_seed seed) ciphertext with
          | None -> Error "failed to decrypt encrypted task id"
          | Some plaintext ->
              if valid_utf8 plaintext then Ok plaintext
              else Error "decrypted task id is not valid UTF-8"))

let task_id_from_register_task_response_with ~unseal key response =
  match response.resp_task_id with
  | Some task_id -> Ok task_id
  | None -> (
      match response.resp_task_id_camel with
      | Some task_id -> Ok task_id
      | None -> (
          let encrypted =
            match response.resp_encrypted_task_id with
            | Some _ as e -> e
            | None -> response.resp_encrypted_task_id_camel
          in
          match encrypted with
          | None -> Error "agent task registration response omitted task id"
          | Some encrypted_task_id ->
              decrypt_task_id_response_with ~unseal key encrypted_task_id))

(* ---------- Agent Identity JWT claims ---------- *)

type agent_identity_jwt_claims = {
  jwt_iss : string;
  jwt_aud : string;
  jwt_iat : int64;
  jwt_exp : int64;
  jwt_agent_runtime_id : string;
  jwt_agent_private_key : string;
  jwt_account_id : string;
  jwt_chatgpt_user_id : string;
  jwt_email : string option;
  jwt_plan_type : Live.plan_type;
  jwt_chatgpt_account_is_fedramp : bool;
}

let claims_known_fields =
  [ "iss"; "aud"; "iat"; "exp"; "agent_runtime_id"; "agent_private_key";
    "account_id"; "chatgpt_user_id"; "email"; "plan_type";
    "chatgpt_account_is_fedramp" ]

let claims_of_json value =
  let fail message = Error message in
  match value with
  | C.Json_object entries -> (
      let duplicate =
        let rec go seen = function
          | [] -> None
          | (key, _) :: rest ->
              if List.mem key claims_known_fields && List.mem key seen then
                Some key
              else go (key :: seen) rest
        in
        go [] entries
      in
      match duplicate with
      | Some key -> fail (Printf.sprintf "duplicate field `%s`" key)
      | None ->
          let field name = List.assoc_opt name entries in
          let req_string name =
            match field name with
            | None -> Error (Printf.sprintf "missing field `%s`" name)
            | Some (C.Json_string s) -> Ok s
            | Some other ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for field `%s`"
                     (C.json_unexpected other) name)
          in
          let req_usize name =
            match field name with
            | None -> Error (Printf.sprintf "missing field `%s`" name)
            | Some (C.Json_number raw) -> (
                match Int64.of_string_opt raw with
                | Some v when v >= 0L -> Ok v
                | _ ->
                    Error
                      (Printf.sprintf
                         "invalid value: %s, expected usize for field `%s`"
                         raw name))
            | Some other ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected usize for field `%s`"
                     (C.json_unexpected other) name)
          in
          let opt_string name =
            match field name with
            | None | Some C.Json_null -> Ok None
            | Some (C.Json_string s) -> Ok (Some s)
            | Some other ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for field `%s`"
                     (C.json_unexpected other) name)
          in
          let req_bool name =
            match field name with
            | None -> Error (Printf.sprintf "missing field `%s`" name)
            | Some (C.Json_bool b) -> Ok b
            | Some other ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a boolean for field `%s`"
                     (C.json_unexpected other) name)
          in
          let ( let* ) = Result.bind in
          let* iss = req_string "iss" in
          let* aud = req_string "aud" in
          let* iat = req_usize "iat" in
          let* exp = req_usize "exp" in
          let* runtime = req_string "agent_runtime_id" in
          let* private_key = req_string "agent_private_key" in
          let* account = req_string "account_id" in
          let* user = req_string "chatgpt_user_id" in
          let* email = opt_string "email" in
          let* plan = req_string "plan_type" in
          let* fedramp = req_bool "chatgpt_account_is_fedramp" in
          Ok
            { jwt_iss = iss; jwt_aud = aud; jwt_iat = iat; jwt_exp = exp;
              jwt_agent_runtime_id = runtime;
              jwt_agent_private_key = private_key; jwt_account_id = account;
              jwt_chatgpt_user_id = user; jwt_email = email;
              jwt_plan_type = Live.plan_type_of_serde_raw plan;
              jwt_chatgpt_account_is_fedramp = fedramp })
  | other ->
      fail
        (Printf.sprintf "invalid type: %s, expected struct AgentIdentityJwtClaims"
           (C.json_unexpected other))

(* decode_agent_identity_jwt_payload: exactly three non-empty
   segments, payload base64url-no-pad, then serde_json. *)
let jwt_segments jwt =
  match String.split_on_char '.' jwt with
  | [ header; payload; signature ]
    when header <> "" && payload <> "" && signature <> "" ->
      Ok (header, payload, signature)
  | _ -> Error "invalid agent identity JWT format"

let decode_agent_identity_jwt_payload jwt =
  match jwt_segments jwt with
  | Error _ as e -> e
  | Ok (_header, payload, _signature) -> (
      match Live.base64_url_no_pad_decode payload with
      | Error _ -> Error "agent identity JWT payload is not valid base64url"
      | Ok bytes -> (
          match C.json_parse bytes with
          | Error _ -> Error "agent identity JWT payload is not valid JSON"
          | Ok value -> (
              match claims_of_json value with
              | Ok claims -> Ok claims
              | Error message ->
                  Error
                    ("agent identity JWT payload is not valid JSON: "
                    ^ message))))

(* ---------- JWKS verification ---------- *)

type jwk = {
  jwk_kid : string option;
  jwk_kty : string;
  jwk_n : string option;
  jwk_e : string option;
}

let jwks_of_json value =
  match Live.json_field value "keys" with
  | Some (C.Json_array keys) ->
      Ok
        (List.map
           (fun key ->
             let str name =
               match Live.json_field key name with
               | Some (C.Json_string s) -> Some s
               | _ -> None
             in
             { jwk_kid = str "kid";
               jwk_kty = Option.value (str "kty") ~default:"";
               jwk_n = str "n"; jwk_e = str "e" })
           keys)
  | _ -> Error "failed to decode agent identity JWKS"

let jsonwebtoken_leeway_secs = 60L

(* decode_agent_identity_jwt with JWKS present.  now injected
   (jsonwebtoken reads the system clock upstream). *)
let decode_agent_identity_jwt_with_jwks ~now jwt jwks =
  let verify_error = Error "failed to verify agent identity JWT" in
  match jwt_segments jwt with
  | Error _ -> Error "failed to decode agent identity JWT header"
  | Ok (header_b64, payload_b64, signature_b64) -> (
      let header_json =
        match Live.base64_url_no_pad_decode header_b64 with
        | Error _ -> None
        | Ok bytes -> (
            match C.json_parse bytes with Ok v -> Some v | Error _ -> None)
      in
      match header_json with
      | None -> Error "failed to decode agent identity JWT header"
      | Some header -> (
          let alg =
            match Live.json_field header "alg" with
            | Some (C.Json_string s) -> Some s
            | _ -> None
          in
          let kid =
            match Live.json_field header "kid" with
            | Some (C.Json_string s) -> Some s
            | _ -> None
          in
          match kid with
          | None -> Error "agent identity JWT header does not include a kid"
          | Some kid -> (
              match List.find_opt (fun k -> k.jwk_kid = Some kid) jwks with
              | None ->
                  Error
                    (Printf.sprintf
                       "agent identity JWT kid %s is not trusted" kid)
              | Some jwk -> (
                  match (jwk.jwk_kty, jwk.jwk_n, jwk.jwk_e) with
                  | "RSA", Some n_b64, Some e_b64 -> (
                      match
                        ( Live.base64_url_no_pad_decode n_b64,
                          Live.base64_url_no_pad_decode e_b64,
                          Live.base64_url_no_pad_decode signature_b64 )
                      with
                      | Ok n_bytes, Ok e_bytes, Ok signature ->
                          if alg <> Some "RS256" then verify_error
                          else if
                            not
                              (Archive.rsa_pkcs1_sha256_digest_verify
                                 ~n_bytes ~e_bytes
                                 ~digest:
                                   (Crypto.sha256
                                      (header_b64 ^ "." ^ payload_b64))
                                 ~signature)
                          then verify_error
                          else (
                            match decode_agent_identity_jwt_payload jwt with
                            | Error _ -> verify_error
                            | Ok claims ->
                                if
                                  claims.jwt_iss <> agent_identity_jwt_issuer
                                  || claims.jwt_aud
                                     <> agent_identity_jwt_audience
                                  || claims.jwt_exp
                                     < Int64.sub now jsonwebtoken_leeway_secs
                                then verify_error
                                else Ok claims)
                      | _ -> Error "failed to build JWT decoding key")
                  | _ -> Error "failed to build JWT decoding key"))))

let decode_agent_identity_jwt ~now jwt jwks_opt =
  match jwks_opt with
  | None -> decode_agent_identity_jwt_payload jwt
  | Some jwks -> decode_agent_identity_jwt_with_jwks ~now jwt jwks
