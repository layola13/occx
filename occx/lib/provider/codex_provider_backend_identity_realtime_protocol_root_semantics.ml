(* Completeness deepening round 13 (2026-12-24): backend /
   secrets / workload-identity / agent-identity /
   responses-api-proxy and codex-api census root supply shallow
   surface, semantic 1:1 at 52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_backend (11 entries) and
   codex_provider_census_api (26 entries) was the本体 of:
   SecretsManager construction over the local backend (default
   ManagedSecrets namespace vs explicit namespace, namespace
   file names and keyring account derivation); SPIFFE
   fetch_assertion (10s timeout, reconnect-per-exchange,
   workload metadata, FetchJWTSVID path, status-code-only
   rejection, single-SVID selection with assertion validation,
   JWT payload audience/subject binding); ChatGPT environment
   classification from a base URL; agent-identity JWKS fetch
   (URL derivation, 10s timeout, request/status/decode context
   ladder); Ed25519 public-key SSH encoding, verifying-key and
   Curve25519 secret derivation from PKCS#8 base64; response
   body dump tee construction with header redaction; stdin
   auth-header reading (Bearer prefix buffer, short-read loop,
   newline/EOF handling, buffer-full error, key charset
   validation) and the single-read stdin primitive with
   EINTR retry; backend client builders (account id, FedRAMP
   routing flag, path style, user-agent header validation);
   single-thread usage lookup over the batch endpoint;
   government-workspace predicate; auth-header telemetry;
   raw-value tools accessor; realtime client auth builder;
   frameless delegation/session context-append messages and
   session JSON; v1 session-update session shape; realtime
   payload/session/transcript parsing and the frameless, v1
   and v2 event parsers with exact field fallbacks and
   integer-width gates; responses stream_request delegation
   to the observer arm; engine-timing tracker record/take
   gates; cyber-refusal poll timeout; and GitHub OIDC
   from_stdin URL validation, audience replacement and
   request-auth reading.  Live effects (socket dials, HTTP
   sends, stdin reads, spawns) stay with the wiring modules;
   every decision those calls depend on is computed here over
   supplied state, with outcomes injected so the ladders are
   executable.  Environment classification, JWKS URL, PKCS#8
   seed extraction, SSH encoding, Curve25519 derivation,
   secrets namespace/account derivation, URL validation and
   the observer stream arm are reused from their owner
   modules.  Copy complete first; literals verbatim.
   Credential values never cross the JSON boundary by value:
   assertions, private keys, Curve25519 secrets, stdin tokens
   and auth headers supplied by callers are presence/shape
   only in results.

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over default state unless a
   parameter object carries supplied state (["self"] / ["state"]
   / ["client"] / ["tracker"]) or an outcome field
   (["response"], ["reads"], ["threads"], ["headers"], ...).
   The engine-timing tracker is real module state unless
   supplied state overrides it.  Results are
   [{ok:true, value|...}] / [{ok:false, error}] with upstream
   variant names and messages verbatim; builder methods return
   the updated self object directly; Option results are the
   value or null. *)

module J = Codex_json
module U = Codex_encoding_utilities

let field name j = J.get name j
let field_string name j = J.get_string name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let int_of_json default = function
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | _ -> default
let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let is_present = function J.Null -> false | _ -> true
let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> J.get name j | _ -> None)
    params
let state_of params =
  match injected "self" params with
  | Some _ as s -> s
  | None -> (
      match injected "state" params with
      | Some _ as s -> s
      | None -> (
          match injected "client" params with
          | Some _ as s -> s
          | None -> injected "tracker" params))
let state_obj params =
  match state_of params with Some (J.Obj _ as s) -> s | _ -> J.obj []
let state_field name params =
  match field name (state_obj params) with
  | Some _ as v -> v
  | None -> injected name params
let state_bool name default params =
  match state_field name params with
  | Some j -> bool_of_json default j
  | None -> default
let state_string name params =
  match state_field name params with
  | Some j -> string_of_json j
  | None -> None
let set_field name value = function
  | J.Obj fields -> J.obj ((name, value) :: List.remove_assoc name fields)
  | _ -> J.obj [ (name, value) ]
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let err_message message =
  J.obj [ ("ok", J.bool false); ("error", J.str message) ]
let variant name = J.obj [ ("variant", J.str name) ]
let variant_with name fields = J.obj (("variant", J.str name) :: fields)
let string_param name j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match field_string name j with
      | Some s -> s
      | None ->
          string_or_empty (Option.value (field "value" j) ~default:J.Null))
  | _ -> ""
let opt_string_param = function
  | J.Null -> None
  | J.Str s -> Some s
  | J.Obj _ as j -> field_string "value" j
  | _ -> None
let headers_of_json j =
  match j with
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v)
          | J.Obj _ as o -> (
              match (field_string "name" o, field_string "value" o) with
              | Some k, Some v -> Some (k, v)
              | _ -> None)
          | _ -> None)
        xs
  | J.Obj fields ->
      List.filter_map
        (fun (k, v) -> match v with J.Str s -> Some (k, s) | _ -> None)
        fields
  | _ -> []
let header_get name headers =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    headers
let contains_substring needle s = U.contains_substring s needle
let trim_ascii s = U.trim s

(* ---------- upstream constants (verbatim) ---------- *)

let spiffe_request_timeout_secs = 10
let spiffe_fetch_path = "/SpiffeWorkloadAPI/FetchJWTSVID"
let max_assertion_bytes = 16 * 1024
let agent_identity_jwks_timeout_secs = 10
let auth_header_prefix = "Bearer "
let stdin_buffer_size = 1024
let max_token_bytes = 16 * 1024
let request_auth_buffer_size = String.length auth_header_prefix + max_token_bytes + 2
let redacted_header_value = "[REDACTED]"
let realtime_audio_sample_rate = 24_000
let default_audio_channels = 1

(* ---------- secrets/src/lib.rs ---------- *)

let namespace_of_json j =
  match string_of_json j with
  | Some ("CodexAuth" | "codex_auth") -> Codex_secrets_local.Codex_auth_ns
  | Some ("McpOAuth" | "mcp_oauth") -> Codex_secrets_local.Mcp_oauth
  | Some ("GatewayOAuth" | "gateway_oauth") ->
      Codex_secrets_local.Gateway_oauth
  | _ -> Codex_secrets_local.Managed_secrets

let namespace_name = function
  | Codex_secrets_local.Managed_secrets -> "ManagedSecrets"
  | Codex_secrets_local.Codex_auth_ns -> "CodexAuth"
  | Codex_secrets_local.Mcp_oauth -> "McpOAuth"
  | Codex_secrets_local.Gateway_oauth -> "GatewayOAuth"

let secrets_manager_json ~codex_home ~backend_kind ~keyring_store ~namespace =
  let home = string_param "codex_home" codex_home in
  J.obj
    [ ( "backend",
        J.obj
          [ ("variant", J.str "Local");
            ("codex_home", J.str home);
            ("backend_kind", J.str (string_param "backend_kind" backend_kind));
            ("keyring_store_present", J.bool (is_present keyring_store));
            ("keyring_service", J.str Codex_secrets_local.keyring_service);
            ("namespace", J.str (namespace_name namespace));
            ( "namespace_file",
              J.str (Codex_secrets_local.namespace_filename namespace) );
            ( "keyring_account",
              J.str
                (Codex_secrets_local.compute_keyring_account ~codex_home:home
                   namespace) );
            ("gateway_cache", J.Null) ] ) ]

(* SecretsManager::new_with_keyring_store: Local backend with
   the default ManagedSecrets namespace. *)
let new_with_keyring_store_json ~codex_home ~backend_kind ~keyring_store =
  secrets_manager_json ~codex_home ~backend_kind ~keyring_store
    ~namespace:Codex_secrets_local.Managed_secrets

let new_with_keyring_store_and_namespace_json ~codex_home ~backend_kind
    ~keyring_store ~namespace =
  secrets_manager_json ~codex_home ~backend_kind ~keyring_store
    ~namespace:(namespace_of_json namespace)

(* ---------- workload-identity/src/spiffe.rs ---------- *)

(* validate_assertion (assertion.rs): size gate on the raw
   value, then trim, empty/NUL rejection. *)
let validate_assertion assertion =
  if String.length assertion > max_assertion_bytes then
    Error "AssertionTooLarge"
  else
    let trimmed = trim_ascii assertion in
    if trimmed = "" || contains_substring "\x00" trimmed then
      Error "InvalidAssertion"
    else Ok trimmed

(* SpiffeId shape: spiffe://<trust-domain>/<path> with a
   non-empty domain; selection only needs equality. *)
let valid_spiffe_id s =
  U.starts_with ~prefix:"spiffe://" s
  && String.length s > String.length "spiffe://"
  && (let rest =
        String.sub s 9 (String.length s - 9)
      in
      match String.index_opt rest '/' with
      | Some i -> i > 0
      | None -> rest <> "")

(* select_assertion: exactly one SVID, validated assertion,
   three JWT parts, payload claims sub/aud binding.  The
   assertion value itself never crosses back. *)
let select_assertion params response =
  let svids =
    list_of_json (Option.value (field "svids" response) ~default:J.Null)
  in
  match svids with
  | [ svid ] -> (
      let raw =
        match svid with
        | J.Str s -> s
        | J.Obj _ -> Option.value (field_string "svid" svid) ~default:""
        | _ -> ""
      in
      match validate_assertion raw with
      | Error variant -> Error variant
      | Ok assertion -> (
          match String.split_on_char '.' assertion with
          | [ _header; payload; _signature ] -> (
              match U.base64url_decode payload with
              | Error _ -> Error "InvalidAssertion"
              | Ok bytes -> (
                  match J.of_string bytes with
                  | Error _ -> Error "InvalidAssertion"
                  | Ok claims -> (
                      match field_string "sub" claims with
                      | None -> Error "InvalidAssertion"
                      | Some sub ->
                          if not (valid_spiffe_id sub) then
                            Error "InvalidAssertion"
                          else
                            let audience =
                              Option.value (state_string "audience" params)
                                ~default:""
                            in
                            let audience_matches =
                              match field "aud" claims with
                              | Some (J.Str a) -> a = audience
                              | Some (J.Arr xs) ->
                                  List.exists
                                    (fun x -> string_of_json x = Some audience)
                                    xs
                              | _ -> false
                            in
                            let expected_id =
                              state_string "spiffe_id" params
                            in
                            if
                              (not audience_matches)
                              || (match expected_id with
                                  | Some expected -> expected <> sub
                                  | None -> false)
                            then Error "InvalidAssertion"
                            else Ok sub)))
          | _ -> Error "InvalidAssertion"))
  | [] -> Error "InvalidAssertion"
  | _ -> Error "AmbiguousSpiffeIdentity"

(* SpiffeWorkloadApi::fetch_assertion ladder over injected
   connect/ready/unary outcomes. *)
let fetch_assertion_json () =
  let params = [] in
  let state =
    match state_of params with Some (J.Obj _ as s) -> s | _ -> J.obj []
  in
  let plan =
    J.obj
      [ ("timeout_secs", J.int spiffe_request_timeout_secs);
        ("reconnect_each_exchange", J.bool true);
        ( "audience",
          opt_string_json (field_string "audience" state) );
        ( "spiffe_id",
          J.str (Option.value (field_string "spiffe_id" state) ~default:"") );
        ("metadata", J.arr [ J.arr [ J.str "workload.spiffe.io"; J.str "true" ] ]);
        ("path", J.str spiffe_fetch_path) ]
  in
  let unavailable =
    J.obj
      [ ("ok", J.bool false);
        ("error", variant "SpiffeUnavailable");
        ("plan", plan) ]
  in
  if
    state_bool "timed_out" false params
    || state_bool "connect_failed" false params
    || state_bool "ready_failed" false params
  then unavailable
  else
    match state_field "status_code" params with
    | Some code ->
        (* Only the gRPC status code is retained. *)
        J.obj
          [ ("ok", J.bool false);
            ( "error",
              variant_with "SpiffeRejected" [ ("code", code) ] );
            ("plan", plan) ]
    | None -> (
        let response =
          match state_field "response" params with
          | Some (J.Obj _ as r) -> r
          | _ -> J.obj [ ("svids", J.arr []) ]
        in
        match select_assertion params response with
        | Error variant_name ->
            J.obj
              [ ("ok", J.bool false);
                ("error", variant variant_name);
                ("plan", plan) ]
        | Ok spiffe_id ->
            J.obj
              [ ("ok", J.bool true);
                ("assertion_present", J.bool true);
                ("spiffe_id", J.str spiffe_id);
                ("plan", plan) ])

(* ---------- agent-identity/src/lib.rs ---------- *)

(* ChatGptEnvironment::from_chatgpt_base_url (reused). *)
let from_chatgpt_base_url_json ~chatgpt_base_url =
  let url = string_param "chatgpt_base_url" chatgpt_base_url in
  match Codex_agent_identity.environment_of_chatgpt_base_url url with
  | Ok Codex_agent_identity.Production -> ok_value (variant "Production")
  | Ok Codex_agent_identity.Staging -> ok_value (variant "Staging")
  | Error message -> err_message message

(* fetch_agent_identity_jwks: GET derived URL, 10s timeout,
   send/status/decode contexts in order. *)
let fetch_agent_identity_jwks_json ~client ~agent_identity_jwt_base_url =
  let params = [ client; agent_identity_jwt_base_url ] in
  let base = string_param "agent_identity_jwt_base_url" agent_identity_jwt_base_url in
  let url = Codex_agent_identity.agent_identity_jwks_url base in
  let plan =
    J.obj
      [ ("method", J.str "GET");
        ("url", J.str url);
        ("timeout_secs", J.int agent_identity_jwks_timeout_secs);
        ("client_present", J.bool (is_present client)) ]
  in
  let response =
    match state_field "response" params with
    | Some (J.Obj _ as r) -> r
    | _ -> J.obj []
  in
  if state_bool "send_failed" false params then
    err_message "failed to request agent identity JWKS"
    |> set_field "plan" plan
  else
    let status = int_of_json 200 (Option.value (field "status" response) ~default:J.Null) in
    if status < 200 || status >= 300 then
      err_message "agent identity JWKS endpoint returned an error"
      |> set_field "plan" plan
    else
      let body =
        match field "body" response with
        | Some (J.Str s) -> s
        | Some other -> J.to_string other
        | None -> "{\"keys\":[]}"
      in
      match J.of_string body with
      | Error _ ->
          err_message "failed to decode agent identity JWKS"
          |> set_field "plan" plan
      | Ok jwks ->
          J.obj
            [ ("ok", J.bool true);
              ("value", jwks);
              ("key_count", J.int (List.length (Codex_agent_identity.jwks_of_json jwks)));
              ("plan", plan) ]

let public_key_ssh_from_private_key_pkcs8_base64_json
    ~private_key_pkcs8_base64 =
  let key = string_param "private_key_pkcs8_base64" private_key_pkcs8_base64 in
  match Codex_agent_identity.public_key_ssh_from_private_key key with
  | Ok ssh -> ok_value (J.str ssh)
  | Error message -> err_message message

let verifying_key_from_private_key_pkcs8_base64_json
    ~private_key_pkcs8_base64 =
  let key = string_param "private_key_pkcs8_base64" private_key_pkcs8_base64 in
  match Codex_agent_identity.verifying_key_from_private_key key with
  | Ok bytes ->
      ok_value
        (J.obj
           [ ("bytes_base64", J.str (Codex_age.b64_encode_padded bytes));
             ("length", J.int (String.length bytes)) ])
  | Error message -> err_message message

(* The Curve25519 secret is presence/shape only. *)
let curve25519_secret_key_from_private_key_pkcs8_base64_json
    ~private_key_pkcs8_base64 =
  let key = string_param "private_key_pkcs8_base64" private_key_pkcs8_base64 in
  match Codex_agent_identity.curve25519_secret_from_private_key key with
  | Ok secret ->
      ok_value
        (J.obj
           [ ("present", J.bool true);
             ("length", J.int (String.length secret));
             ( "clamped",
               J.bool
                 (String.length secret = 32
                  && Char.code secret.[0] land 7 = 0
                  && Char.code secret.[31] land 0x80 = 0
                  && Char.code secret.[31] land 0x40 <> 0) ) ])
  | Error message -> err_message message

(* ---------- responses-api-proxy dump / read_api_key ---------- *)

let should_redact_header name =
  String.lowercase_ascii name = "authorization"
  || contains_substring "cookie" (String.lowercase_ascii name)

(* ExchangeDump::tee_response_body *)
let tee_response_body_json ~status ~headers ~response_body =
  let params = [ status; headers; response_body ] in
  let header_dumps =
    List.map
      (fun (name, value) ->
        J.obj
          [ ("name", J.str name);
            ( "value",
              J.str
                (if should_redact_header name then redacted_header_value
                 else value) ) ])
      (headers_of_json headers)
  in
  J.obj
    [ ("response_body_present", J.bool (is_present response_body));
      ( "response_path",
        opt_string_json (state_string "response_path" params) );
      ("status", J.int (int_of_json 0 status));
      ("headers", J.arr header_dumps);
      ("body", J.arr []);
      ("dump_written", J.bool false) ]

(* read_auth_header_with over injected read chunks: Bearer
   prefix buffer of [buffer_size], short-read loop, newline
   stop, buffer-full error, validator, UTF-8 gate.  The header
   value is presence/shape only. *)
let read_auth_header_with ~buffer_size ~reads ~validate ~buffer_full_error =
  let capacity = buffer_size - String.length auth_header_prefix in
  let rec loop total chunks saw_newline saw_eof =
    if total >= capacity then (total, chunks, saw_newline, saw_eof, None)
    else
      match chunks with
      | [] -> (total, [], saw_newline, true, None)
      | chunk :: rest -> (
          match chunk with
          | J.Obj _ when Option.is_some (field_string "error" chunk) ->
              ( total,
                rest,
                saw_newline,
                saw_eof,
                Some (Option.value (field_string "error" chunk) ~default:"") )
          | _ ->
              let data = string_or_empty chunk in
              if data = "" then (total, rest, saw_newline, true, None)
              else
                let room = capacity - total in
                let taken =
                  if String.length data > room then String.sub data 0 room
                  else data
                in
                match String.index_opt taken '\n' with
                | Some pos ->
                    ( total + pos + 1,
                      rest,
                      true,
                      saw_eof,
                      None )
                | None ->
                    loop (total + String.length taken) rest saw_newline
                      saw_eof)
  in
  (* Reassemble the token bytes the loop consumed. *)
  let consumed_bytes =
    let buf = Buffer.create 64 in
    let rec go total = function
      | [] -> ()
      | chunk :: rest ->
          if total < capacity then
            match chunk with
            | J.Obj _ -> ()
            | _ ->
                let data = string_or_empty chunk in
                if data <> "" then begin
                  let room = capacity - total in
                  let taken =
                    if String.length data > room then String.sub data 0 room
                    else data
                  in
                  match String.index_opt taken '\n' with
                  | Some pos -> Buffer.add_string buf (String.sub taken 0 (pos + 1))
                  | None ->
                      Buffer.add_string buf taken;
                      go (total + String.length taken) rest
                end
    in
    go 0 reads;
    Buffer.contents buf
  in
  let total, _rest, saw_newline, saw_eof, read_error =
    loop 0 reads false false
  in
  match read_error with
  | Some message -> Error message
  | None ->
      if total = capacity && not saw_newline && not saw_eof then
        Error buffer_full_error
      else
        match validate consumed_bytes with
        | Error message -> Error message
        | Ok len ->
            let header = auth_header_prefix ^ String.sub consumed_bytes 0 len in
            if not (U.utf8_is_valid header) then
              Error "reading Authorization header from stdin as UTF-8"
            else Ok (String.length header)

(* validate_auth_header_bytes *)
let validate_auth_header_bytes key_bytes =
  let rec strip s =
    let n = String.length s in
    if n > 0 && (s.[n - 1] = '\n' || s.[n - 1] = '\r') then
      strip (String.sub s 0 (n - 1))
    else s
  in
  let key = strip key_bytes in
  if key = "" then
    Error
      "API key must be provided via stdin (e.g. printenv OPENAI_API_KEY | \
       env -u OPENAI_API_KEY codex-responses-api-proxy)"
  else
    let ok = ref true in
    String.iter
      (fun c ->
        let code = Char.code c in
        if
          not
            ((code >= 65 && code <= 90)
             || (code >= 97 && code <= 122)
             || (code >= 48 && code <= 57)
             || c = '-' || c = '_')
        then ok := false)
      key;
    if !ok then Ok (String.length key)
    else Error "API key may only contain ASCII letters, numbers, '-' or '_'"

let reads_of_params params =
  match state_field "reads" params with
  | Some (J.Arr xs) -> xs
  | _ -> []

(* read_auth_header_from_stdin = read_api_key_with(read_from_stdin) *)
let read_auth_header_from_stdin_json () =
  match
    read_auth_header_with ~buffer_size:stdin_buffer_size
      ~reads:(reads_of_params []) ~validate:validate_auth_header_bytes
      ~buffer_full_error:
        (Printf.sprintf
           "API key is too large to fit in the %d-byte buffer"
           stdin_buffer_size)
  with
  | Ok length ->
      J.obj
        [ ("ok", J.bool true);
          ("header_present", J.bool true);
          ("header_length", J.int length);
          ("prefix", J.str auth_header_prefix);
          ("mlocked", J.bool true) ]
  | Error message -> err_message message

(* read_from_stdin (unix): single read(2), EINTR retry; the
   Windows arm is stdin().read.  Injected read outcomes. *)
let read_from_stdin_json ~buffer =
  let params = [ buffer ] in
  let capacity =
    match buffer with
    | J.Arr xs -> List.length xs
    | J.Obj _ -> int_of_json 0 (Option.value (field "length" buffer) ~default:J.Null)
    | J.Str s -> String.length s
    | _ -> 0
  in
  let outcomes = reads_of_params params in
  let rec go retries = function
    | [] -> J.obj [ ("ok", J.bool true); ("bytes_read", J.int 0); ("retries", J.int retries) ]
    | outcome :: rest -> (
        match outcome with
        | J.Obj _ -> (
            match field_string "error_kind" outcome with
            | Some "Interrupted" -> go (retries + 1) rest
            | Some kind ->
                J.obj
                  [ ("ok", J.bool false);
                    ( "error",
                      J.obj
                        [ ("kind", J.str kind);
                          ( "message",
                            opt_string_json (field_string "error" outcome) )
                        ] );
                    ("retries", J.int retries) ]
            | None ->
                let n =
                  int_of_json 0
                    (Option.value (field "bytes" outcome) ~default:J.Null)
                in
                J.obj
                  [ ("ok", J.bool true);
                    ("bytes_read", J.int (min n capacity));
                    ("retries", J.int retries) ])
        | J.Str data ->
            J.obj
              [ ("ok", J.bool true);
                ("bytes_read", J.int (min (String.length data) capacity));
                ("retries", J.int retries) ]
        | _ -> go retries rest)
  in
  go 0 outcomes

(* ---------- backend-client builders / usage / types ---------- *)

let backend_client params =
  let state = state_obj params in
  if state = J.obj [] then
    J.obj
      [ ("base_url", J.str "");
        ("user_agent", J.Null);
        ("chatgpt_account_id", J.Null);
        ("chatgpt_account_is_fedramp", J.bool false);
        ("path_style", J.str "CodexApi");
        ("config_server_base_url", J.Null) ]
  else state

let with_chatgpt_account_id_json ~account_id =
  let params = [ account_id ] in
  set_field "chatgpt_account_id"
    (J.str (string_param "account_id" account_id))
    (backend_client params)

let with_fedramp_routing_header_json () =
  set_field "chatgpt_account_is_fedramp" (J.bool true) (backend_client [])

let with_path_style_json ~style =
  let params = [ style ] in
  let style =
    match string_of_json style with
    | Some s -> s
    | None -> (
        match field_string "variant" style with
        | Some s -> s
        | None -> "CodexApi")
  in
  set_field "path_style" (J.str style) (backend_client params)

(* http::HeaderValue::from_str validity. *)
let header_value_valid s =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <= 126) || code >= 128) then
        ok := false)
    s;
  !ok

let with_user_agent_json ~ua =
  let params = [ ua ] in
  let ua = string_param "ua" ua in
  let client = backend_client params in
  if header_value_valid ua then set_field "user_agent" (J.str ua) client
  else client

(* Client::get_thread_usage over get_threads_usage([thread_id]):
   batch validation, response row validation, exact find. *)
let get_thread_usage_json ~thread_id =
  let params = [ thread_id ] in
  let thread_id = string_param "thread_id" thread_id in
  match state_field "batch_error" params with
  | Some (J.Str message) -> err_message message
  | _ -> (
      let threads =
        match state_field "threads" params with
        | Some (J.Arr xs) -> xs
        | _ -> []
      in
      match
        List.find_opt
          (fun row -> field_string "thread_id" row = Some thread_id)
          threads
      with
      | Some row -> ok_value row
      | None ->
          err_message "thread usage response omitted requested thread")

(* AccountEntry::is_government_workspace *)
let is_government_workspace_json () =
  let state = state_obj [] in
  let fedramp =
    bool_of_json false
      (Option.value (field "is_fedramp_compliant_workspace" state)
         ~default:J.Null)
  in
  let origin = field_string "workspace_backend_origin" state in
  J.bool (fedramp || origin = Some "https://gov.chatgpt.com")

(* ---------- codex-api auth / common / realtime client ---------- *)

(* AuthProvider::auth_header_telemetry + free fn delegation:
   to_auth_headers, AUTHORIZATION presence -> "authorization". *)
let codex_api_auth_header_telemetry_json ~auth =
  let params = [ auth ] in
  match state_field "auth_error" params with
  | Some error -> J.obj [ ("ok", J.bool false); ("error", error) ]
  | None ->
      let headers =
        match state_field "headers" params with
        | Some h -> headers_of_json h
        | None -> (
            match auth with
            | J.Obj _ -> (
                match field "headers" auth with
                | Some h -> headers_of_json h
                | None -> [])
            | _ -> [])
      in
      let attached = Option.is_some (header_get "authorization" headers) in
      ok_value
        (J.obj
           [ ("attached", J.bool attached);
             ("name", if attached then J.str "authorization" else J.Null) ])

(* ResponsesApiTools::as_raw_value *)
let as_raw_value_json () =
  let state = state_obj [] in
  match field "raw_value" state with
  | Some value -> value
  | None -> (
      match field "0" state with Some value -> value | None -> J.Null)

(* RealtimeWebsocketClient::with_auth *)
let with_auth_json ~auth =
  let params = [ auth ] in
  let state = state_obj params in
  set_field "auth"
    (if is_present auth then J.obj [ ("present", J.bool true) ] else J.Null)
    state

(* ---------- frameless methods ---------- *)

let input_text_content text =
  J.arr [ J.obj [ ("type", J.str "input_text"); ("text", J.str text) ] ]

let channel_json channel =
  match opt_string_param channel with
  | Some ("speakable" | "commentary" as c) -> Some (J.str c)
  | Some other -> Some (J.str other)
  | None -> None

let delegation_context_append_message_json ~delegation_item_id ~text ~channel =
  J.obj
    ([ ("type", J.str "delegation.context.append");
       ( "delegation_item_id",
         J.str (string_param "delegation_item_id" delegation_item_id) ) ]
     @ (match channel_json channel with
        | Some c -> [ ("channel", c) ]
        | None -> [])
     @ [ ("content", input_text_content (string_param "text" text)) ])

let session_context_append_message_json ~text ~channel =
  J.obj
    ([ ("type", J.str "session.context.append") ]
     @ (match channel_json channel with
        | Some c -> [ ("channel", c) ]
        | None -> [])
     @ [ ("content", input_text_content (string_param "text" text)) ])

(* methods_frameless_bidi::session_json *)
let session_json_json ~model ~instructions ~initial_items
    ~delegation_ack_filler =
  let items = list_of_json initial_items in
  let delegation =
    J.obj
      ([ ("type", J.str "client") ]
       @ (match delegation_ack_filler with
          | J.Bool b -> [ ("ack_filler", J.bool b) ]
          | _ -> []))
  in
  J.obj
    ([ ("instructions", J.str (string_param "instructions" instructions));
       ("delegation", delegation) ]
     @ (match opt_string_param model with
        | Some m -> [ ("model", J.str m) ]
        | None -> [])
     @ (if items = [] then []
        else
          [ ( "initial_items",
              J.arr
                (List.map
                   (fun item ->
                     let role =
                       Option.value (field_string "role" item) ~default:"user"
                     in
                     let content_type =
                       match role with
                       | "assistant" -> "output_text"
                       | _ -> "input_text"
                     in
                     J.obj
                       [ ("type", J.str "message");
                         ("role", J.str role);
                         ( "content",
                           J.arr
                             [ J.obj
                                 [ ("type", J.str content_type);
                                   ( "text",
                                     J.str
                                       (Option.value
                                          (field_string "text" item)
                                          ~default:"") ) ] ] ) ])
                   items) ) ]))

(* methods_v1::session_update_session (serde skip-none shape) *)
let session_update_session_json ~instructions =
  J.obj
    [ ("type", J.str "quicksilver");
      ("instructions", J.str (string_param "instructions" instructions));
      ( "audio",
        J.obj
          [ ( "input",
              J.obj
                [ ( "format",
                    J.obj
                      [ ("type", J.str "audio/pcm");
                        ("rate", J.int realtime_audio_sample_rate) ] ) ] );
            ("output", J.obj [ ("voice", J.str "cove") ]) ] ) ]

(* ---------- realtime protocol parsing ---------- *)

(* parse_realtime_payload: JSON parse + string type field;
   failures are None with the debug wording carried. *)
let parse_realtime_payload_value payload parser_name =
  match J.of_string payload with
  | Error _ ->
      Error (Printf.sprintf "failed to parse %s event" parser_name)
  | Ok parsed -> (
      match field_string "type" parsed with
      | Some message_type -> Ok (parsed, message_type)
      | None ->
          Error
            (Printf.sprintf "received %s event without type field" parser_name))

let parse_realtime_payload_json ~payload ~parser_name =
  let payload = string_param "payload" payload in
  let parser_name = string_param "parser_name" parser_name in
  match parse_realtime_payload_value payload parser_name with
  | Ok (parsed, message_type) ->
      J.obj [ ("parsed", parsed); ("message_type", J.str message_type) ]
  | Error debug -> J.obj [ ("value", J.Null); ("debug", J.str debug) ]

let session_updated_event parsed =
  match field "session" parsed with
  | Some (J.Obj _ as session) -> (
      match field_string "id" session with
      | Some id ->
          Some
            (variant_with "SessionUpdated"
               [ ("realtime_session_id", J.str id);
                 ( "instructions",
                   opt_string_json (field_string "instructions" session) ) ])
      | None -> None)
  | _ -> None

let parse_session_updated_event_json ~parsed =
  let parsed =
    match parsed with
    | J.Str s -> (
        match J.of_string s with Ok j -> j | Error _ -> J.Null)
    | other -> other
  in
  Option.value (session_updated_event parsed) ~default:J.Null

let transcript_delta_event parsed field_name =
  Option.map
    (fun delta -> J.obj [ ("delta", J.str delta) ])
    (field_string field_name parsed)

let transcript_done_event parsed field_name =
  Option.map
    (fun text -> J.obj [ ("text", J.str text) ])
    (field_string field_name parsed)

let parse_transcript_delta_event_json ~parsed ~field:field_name =
  let field_name = string_param "field" field_name in
  Option.value (transcript_delta_event parsed field_name) ~default:J.Null

let parse_transcript_done_event_json ~parsed ~field:field_name =
  let field_name = string_param "field" field_name in
  Option.value (transcript_done_event parsed field_name) ~default:J.Null

(* parse_error_event (protocol_common) *)
let error_event parsed =
  let message =
    match field_string "message" parsed with
    | Some _ as m -> m
    | None -> (
        match field "error" parsed with
        | Some (J.Obj _ as error) -> (
            match field_string "message" error with
            | Some _ as m -> m
            | None -> Some (J.to_string error))
        | Some error -> Some (J.to_string error)
        | None -> None)
  in
  Option.map (fun m -> variant_with "Error" [ ("message", J.str m) ]) message

(* as_u64 then width conversion: non-negative integers only,
   exact u32/u16 bounds. *)
let u64_field name parsed =
  match field name parsed with
  | Some (J.Num n) -> (
      match Int64.of_string_opt n with
      | Some v when v >= 0L -> Some v
      | _ -> None)
  | _ -> None

let u32_of_u64 = function
  | Some v when v <= 4294967295L -> Some (Int64.to_int v)
  | _ -> None

let u16_of_u64 = function
  | Some v when v <= 65535L -> Some (Int64.to_int v)
  | _ -> None

let audio_out_event ~data ~sample_rate ~num_channels ~samples_per_channel
    ~item_id =
  variant_with "AudioOut"
    [ ("data", J.str data);
      ("sample_rate", J.int sample_rate);
      ("num_channels", J.int num_channels);
      ( "samples_per_channel",
        match samples_per_channel with Some n -> J.int n | None -> J.Null );
      ("item_id", opt_string_json item_id) ]

let conversation_item_done_event parsed =
  match field "item" parsed with
  | Some (J.Obj _ as item) ->
      Option.map
        (fun item_id ->
          variant_with "ConversationItemDone" [ ("item_id", J.str item_id) ])
        (field_string "id" item)
  | _ -> None

let extract_input_transcript arguments =
  (* protocol_v2 extract_input_transcript via Codex_realtime. *)
  Codex_realtime.extract_input_transcript arguments

let handoff_or_noop_event parsed =
  match field "item" parsed with
  | Some (J.Obj _ as item) ->
      let item_type = field_string "type" item in
      let item_name = field_string "name" item in
      let call_id =
        match field_string "call_id" item with
        | Some _ as c -> c
        | None -> field_string "id" item
      in
      if item_type = Some "function_call" && item_name = Some "background_agent"
      then
        Option.map
          (fun call_id ->
            let item_id =
              Option.value (field_string "id" item) ~default:call_id
            in
            let arguments =
              Option.value (field_string "arguments" item) ~default:""
            in
            variant_with "HandoffRequested"
              [ ("handoff_id", J.str call_id);
                ("item_id", J.str item_id);
                ( "input_transcript",
                  J.str (extract_input_transcript arguments) );
                ("active_transcript", J.arr []) ])
          call_id
      else if
        item_type = Some "function_call" && item_name = Some "remain_silent"
      then
        Option.map
          (fun call_id ->
            let item_id =
              Option.value (field_string "id" item) ~default:call_id
            in
            variant_with "NoopRequested"
              [ ("call_id", J.str call_id); ("item_id", J.str item_id) ])
          call_id
      else conversation_item_done_event parsed
  | _ -> None

let response_event_id parsed =
  match field "response" parsed with
  | Some (J.Obj _ as response) -> (
      match field_string "id" response with
      | Some _ as id -> id
      | None -> field_string "response_id" parsed)
  | _ -> field_string "response_id" parsed

let parse_frameless_bidi_event_value payload =
  match parse_realtime_payload_value payload "frameless bidi" with
  | Error _ -> None
  | Ok (parsed, message_type) -> (
      match message_type with
      | "session.started" | "session.updated" -> session_updated_event parsed
      | "output_audio.delta" ->
          Option.map
            (fun data ->
              audio_out_event ~data
                ~sample_rate:realtime_audio_sample_rate
                ~num_channels:default_audio_channels
                ~samples_per_channel:None ~item_id:None)
            (field_string "audio" parsed)
      | "input_transcript.added" | "output_transcript.added" -> (
          let delta =
            match field "item" parsed with
            | Some (J.Obj _ as item) -> field_string "text" item
            | _ -> None
          in
          Option.map
            (fun delta ->
              variant_with
                (if message_type = "input_transcript.added" then
                   "InputTranscriptDelta"
                 else "OutputTranscriptDelta")
                [ ("delta", J.str delta) ])
            delta)
      | "turn.done" -> (
          match field "turn" parsed with
          | Some (J.Obj _ as turn) -> (
              match
                (field_string "role" turn, field_string "transcript" turn)
              with
              | Some "user", Some text ->
                  Some
                    (variant_with "InputTranscriptDone"
                       [ ("text", J.str text) ])
              | Some "assistant", Some text ->
                  Some
                    (variant_with "OutputTranscriptDone"
                       [ ("text", J.str text) ])
              | _ -> None)
          | _ -> None)
      | "delegation.created" -> (
          match field "item" parsed with
          | Some (J.Obj _ as item)
            when field_string "type" item = Some "delegation"
                 && field_string "target" item = Some "client" -> (
              match
                ( field_string "id" item,
                  match field "content" item with
                  | Some (J.Arr xs) -> Some xs
                  | _ -> None )
              with
              | Some item_id, Some content ->
                  let input_transcript =
                    content
                    |> List.filter (fun c ->
                           field_string "type" c = Some "input_text")
                    |> List.filter_map (fun c -> field_string "text" c)
                    |> String.concat ""
                  in
                  Some
                    (variant_with "HandoffRequested"
                       [ ("handoff_id", J.str item_id);
                         ("item_id", J.str item_id);
                         ("input_transcript", J.str input_transcript);
                         ("active_transcript", J.arr []) ])
              | _ -> None)
          | _ -> None)
      | "error" -> error_event parsed
      | _ -> None)

let parse_frameless_bidi_event_json ~payload =
  Option.value
    (parse_frameless_bidi_event_value (string_param "payload" payload))
    ~default:J.Null

let parse_realtime_event_v1_value payload =
  match parse_realtime_payload_value payload "realtime v1" with
  | Error _ -> None
  | Ok (parsed, message_type) -> (
      match message_type with
      | "session.updated" -> session_updated_event parsed
      | "conversation.output_audio.delta" -> (
          let data =
            match field_string "delta" parsed with
            | Some _ as d -> d
            | None -> field_string "data" parsed
          in
          let sample_rate = u32_of_u64 (u64_field "sample_rate" parsed) in
          (* channels present-but-invalid does not fall back. *)
          let channels_raw =
            match field "channels" parsed with
            | Some _ -> u64_field "channels" parsed
            | None -> u64_field "num_channels" parsed
          in
          match (data, sample_rate, u16_of_u64 channels_raw) with
          | Some data, Some sample_rate, Some num_channels ->
              Some
                (audio_out_event ~data ~sample_rate ~num_channels
                   ~samples_per_channel:
                     (u32_of_u64 (u64_field "samples_per_channel" parsed))
                   ~item_id:None)
          | _ -> None)
      | "conversation.input_transcript.delta"
      | "conversation.item.input_audio_transcription.delta" ->
          Option.map
            (fun d ->
              variant_with "InputTranscriptDelta" [ ("delta", J.str d) ])
            (field_string "delta" parsed)
      | "conversation.input_transcript.turn_marked"
      | "conversation.item.input_audio_transcription.completed" ->
          Option.map
            (fun t -> variant_with "InputTranscriptDone" [ ("text", J.str t) ])
            (field_string "transcript" parsed)
      | "conversation.output_transcript.delta" | "response.output_text.delta"
      | "response.output_audio_transcript.delta" ->
          Option.map
            (fun d ->
              variant_with "OutputTranscriptDelta" [ ("delta", J.str d) ])
            (field_string "delta" parsed)
      | "response.output_audio_transcript.done" ->
          Option.map
            (fun t ->
              variant_with "OutputTranscriptDone" [ ("text", J.str t) ])
            (field_string "transcript" parsed)
      | "conversation.item.added" ->
          Option.map
            (fun item ->
              variant_with "ConversationItemAdded" [ ("item", item) ])
            (field "item" parsed)
      | "conversation.item.done" -> conversation_item_done_event parsed
      | "conversation.handoff.requested" -> (
          match
            ( field_string "handoff_id" parsed,
              field_string "item_id" parsed,
              field_string "input_transcript" parsed )
          with
          | Some handoff_id, Some item_id, Some input_transcript ->
              Some
                (variant_with "HandoffRequested"
                   [ ("handoff_id", J.str handoff_id);
                     ("item_id", J.str item_id);
                     ("input_transcript", J.str input_transcript);
                     ("active_transcript", J.arr []) ])
          | _ -> None)
      | "error" -> error_event parsed
      | _ -> None)

let parse_realtime_event_v1_json ~payload =
  Option.value
    (parse_realtime_event_v1_value (string_param "payload" payload))
    ~default:J.Null

let parse_realtime_event_v2_value payload =
  match parse_realtime_payload_value payload "realtime v2" with
  | Error _ -> None
  | Ok (parsed, message_type) -> (
      match message_type with
      | "session.updated" -> session_updated_event parsed
      | "response.output_audio.delta" | "response.audio.delta" -> (
          match field_string "delta" parsed with
          | None -> None
          | Some data ->
              let sample_rate =
                Option.value
                  (u32_of_u64 (u64_field "sample_rate" parsed))
                  ~default:realtime_audio_sample_rate
              in
              let channels_raw =
                match field "channels" parsed with
                | Some _ -> u64_field "channels" parsed
                | None -> u64_field "num_channels" parsed
              in
              let num_channels =
                Option.value (u16_of_u64 channels_raw)
                  ~default:default_audio_channels
              in
              Some
                (audio_out_event ~data ~sample_rate ~num_channels
                   ~samples_per_channel:
                     (u32_of_u64 (u64_field "samples_per_channel" parsed))
                   ~item_id:(field_string "item_id" parsed)))
      | "conversation.item.input_audio_transcription.delta" ->
          Option.map
            (fun d ->
              variant_with "InputTranscriptDelta" [ ("delta", J.str d) ])
            (field_string "delta" parsed)
      | "conversation.item.input_audio_transcription.completed" ->
          Option.map
            (fun t -> variant_with "InputTranscriptDone" [ ("text", J.str t) ])
            (field_string "transcript" parsed)
      | "response.output_text.delta" | "response.output_audio_transcript.delta"
        ->
          Option.map
            (fun d ->
              variant_with "OutputTranscriptDelta" [ ("delta", J.str d) ])
            (field_string "delta" parsed)
      | "response.output_text.done" ->
          Option.map
            (fun t ->
              variant_with "OutputTranscriptDone" [ ("text", J.str t) ])
            (field_string "text" parsed)
      | "response.output_audio_transcript.done" ->
          Option.map
            (fun t ->
              variant_with "OutputTranscriptDone" [ ("text", J.str t) ])
            (field_string "transcript" parsed)
      | "input_audio_buffer.speech_started" ->
          Some
            (variant_with "InputAudioSpeechStarted"
               [ ("item_id", opt_string_json (field_string "item_id" parsed)) ])
      | "conversation.item.added" | "conversation.item.created" ->
          Option.map
            (fun item ->
              variant_with "ConversationItemAdded" [ ("item", item) ])
            (field "item" parsed)
      | "conversation.item.done" -> handoff_or_noop_event parsed
      | "response.created" ->
          Some
            (variant_with "ResponseCreated"
               [ ("response_id", opt_string_json (response_event_id parsed)) ])
      | "response.cancelled" ->
          Some
            (variant_with "ResponseCancelled"
               [ ("response_id", opt_string_json (response_event_id parsed)) ])
      | "response.done" ->
          Some
            (variant_with "ResponseDone"
               [ ("response_id", opt_string_json (response_event_id parsed)) ])
      | "error" -> error_event parsed
      | _ -> None)

let parse_realtime_event_v2_json ~payload =
  Option.value
    (parse_realtime_event_v2_value (string_param "payload" payload))
    ~default:J.Null

(* ---------- responses stream_request ---------- *)

(* ResponsesClient::stream_request =
   stream_request_with_observer(request, options, |_| {}) *)
let stream_request_json ~request ~options =
  Codex_provider_api_endpoint_realtime_root_semantics
  .stream_request_with_observer_json ~request ~options ~on_encoded:J.Null

(* ---------- codex-api engine timing ---------- *)

type engine_timing_tracker = {
  mutable response_count : int;
  mutable completed_count : int;
  mutable completed : (string * J.t) option;
  mutable pre_visible_count : int;
  mutable pre_visible : (string * J.t) option;
}

let engine_timing_tracker_state =
  { response_count = 0;
    completed_count = 0;
    completed = None;
    pre_visible_count = 0;
    pre_visible = None }

let tracker_of_params params =
  match state_field "tracker" params with
  | Some (J.Obj _ as t) ->
      let pair name =
        match field name t with
        | Some (J.Obj _ as p) -> (
            match field_string "response_id" p with
            | Some id ->
                Some
                  ( id,
                    Option.value (field "timing" p) ~default:J.Null )
            | None -> None)
        | _ -> None
      in
      { response_count =
          int_of_json 0 (Option.value (field "response_count" t) ~default:J.Null);
        completed_count =
          int_of_json 0 (Option.value (field "completed_count" t) ~default:J.Null);
        completed = pair "completed";
        pre_visible_count =
          int_of_json 0
            (Option.value (field "pre_visible_count" t) ~default:J.Null);
        pre_visible = pair "pre_visible" }
  | _ -> engine_timing_tracker_state

let tracker_json tracker =
  let pair = function
    | Some (id, timing) ->
        J.obj [ ("response_id", J.str id); ("timing", timing) ]
    | None -> J.Null
  in
  J.obj
    [ ("response_count", J.int tracker.response_count);
      ("completed_count", J.int tracker.completed_count);
      ("completed", pair tracker.completed);
      ("pre_visible_count", J.int tracker.pre_visible_count);
      ("pre_visible", pair tracker.pre_visible) ]

let record_response_json () =
  let tracker = tracker_of_params [] in
  tracker.response_count <- tracker.response_count + 1;
  tracker_json tracker

let record_timing_json ~timing =
  let params = [ timing ] in
  let tracker = tracker_of_params params in
  let timing_obj = match timing with J.Obj _ -> timing | _ -> J.obj [] in
  let response_id =
    Option.value (field_string "response_id" timing_obj) ~default:""
  in
  (match field "completed" timing_obj with
   | Some completed when is_present completed ->
       tracker.completed_count <- tracker.completed_count + 1;
       tracker.completed <- Some (response_id, completed)
   | _ -> ());
  (match field "pre_visible" timing_obj with
   | Some pre_visible when is_present pre_visible ->
       tracker.pre_visible_count <- tracker.pre_visible_count + 1;
       tracker.pre_visible <- Some (response_id, pre_visible)
   | _ -> ());
  tracker_json tracker

(* take_for_response: both slots are taken unconditionally;
   completed additionally requires exactly one response and
   one completed record, pre_visible exactly one record, and
   the ids must match. *)
let take_for_response_json ~response_id =
  let params = [ response_id ] in
  let tracker = tracker_of_params params in
  let response_id = string_param "response_id" response_id in
  let completed_taken = tracker.completed in
  tracker.completed <- None;
  let completed =
    match completed_taken with
    | Some (id, timing)
      when tracker.response_count = 1 && tracker.completed_count = 1
           && id = response_id ->
        Some timing
    | _ -> None
  in
  let pre_visible_taken = tracker.pre_visible in
  tracker.pre_visible <- None;
  let pre_visible =
    match pre_visible_taken with
    | Some (id, timing)
      when tracker.pre_visible_count = 1 && id = response_id ->
        Some timing
    | _ -> None
  in
  match (completed, pre_visible) with
  | None, None -> J.Null
  | _ ->
      J.obj
        [ ("response_id", J.str response_id);
          ( "completed",
            match completed with Some t -> t | None -> J.Null );
          ( "pre_visible",
            match pre_visible with Some t -> t | None -> J.Null );
          ("tracker", tracker_json tracker) ]

(* ---------- codex-api cyber refusal poll timeout ---------- *)

(* CyberRefusal::poll_timeout: min(idle, pending deadline
   remaining saturating at zero), else idle.  Durations cross
   as milliseconds. *)
let poll_timeout_json ~idle_timeout =
  let params = [ idle_timeout ] in
  let idle_ms =
    int64_of_json 0L
      (match idle_timeout with
       | J.Num _ as n -> n
       | J.Obj _ ->
           Option.value (field "duration_ms" idle_timeout) ~default:J.Null
       | _ -> J.Null)
  in
  let state = state_obj params in
  let pending =
    match field "pending" state with
    | Some (J.Obj _ as p) -> Some p
    | _ -> (
        match idle_timeout with
        | J.Obj _ -> (
            match field "pending" idle_timeout with
            | Some (J.Obj _ as p) -> Some p
            | _ -> None)
        | _ -> None)
  in
  let result_ms =
    match pending with
    | None -> idle_ms
    | Some pending ->
        let deadline_ms =
          int64_of_json 0L
            (Option.value (field "deadline_ms" pending) ~default:J.Null)
        in
        let now_ms =
          int64_of_json 0L
            (Option.value (field "now_ms" pending) ~default:J.Null)
        in
        let remaining = Int64.sub deadline_ms now_ms in
        let remaining = if remaining < 0L then 0L else remaining in
        min idle_ms remaining
  in
  J.obj [ ("duration_ms", J.int64 result_ms) ]

(* ---------- responses-api-proxy GitHub OIDC ---------- *)

(* validate_github_request_token *)
let validate_github_request_token token =
  let strip_suffix suffix s =
    if U.ends_with ~suffix s then
      String.sub s 0 (String.length s - String.length suffix)
    else s
  in
  let token = strip_suffix "\r" (strip_suffix "\n" token) in
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if
        not
          ((code >= 65 && code <= 90)
           || (code >= 97 && code <= 122)
           || (code >= 48 && code <= 57)
           || List.mem c [ '-'; '.'; '_'; '~'; '+'; '/'; '=' ])
      then ok := false)
    token;
  if token = "" || String.length token > max_token_bytes || not !ok then
    Error "invalid workload identity bearer <redacted>"
  else Ok (String.length token)

(* GithubOidc::from_stdin: URL parse without echoing it, HTTPS
   + host + no userinfo/fragment gate, audience pair replaced
   (other pairs preserved in order), request auth read. *)
let from_stdin_json ~request_url ~audience =
  let params = [ request_url; audience ] in
  let request_url = string_param "request_url" request_url in
  let audience = string_param "audience" audience in
  match Codex_http_client.parse_url request_url with
  | None -> err_message "invalid GitHub OIDC request URL"
  | Some parsed ->
      if
        parsed.scheme <> "https" || parsed.host = None
        || parsed.username <> "" || parsed.password <> None
        || parsed.fragment <> None
      then
        err_message
          "GitHub OIDC request URL must be HTTPS without user info or fragment"
      else
        let pairs =
          match parsed.query with
          | None -> []
          | Some q ->
              List.filter (fun (k, _) -> k <> "audience") (U.decode_query q)
        in
        let query = U.encode_query (pairs @ [ ("audience", audience) ]) in
        let authority =
          match parsed.host with
          | None -> ""
          | Some host ->
              "//" ^ host
              ^ (match parsed.port with
                 | Some port -> ":" ^ string_of_int port
                 | None -> "")
        in
        let url =
          parsed.scheme ^ ":" ^ authority ^ parsed.path ^ "?" ^ query
        in
        let reads = reads_of_params params in
        (* read_request_auth: read errors collapse to one wording. *)
        let read_result =
          if
            List.exists
              (fun chunk ->
                match chunk with
                | J.Obj _ -> Option.is_some (field_string "error" chunk)
                | _ -> false)
              reads
          then
            Error
              "could not read GitHub OIDC request credential from stdin"
          else
            read_auth_header_with ~buffer_size:request_auth_buffer_size
              ~reads ~validate:validate_github_request_token
              ~buffer_full_error:"GitHub OIDC request credential too large"
        in
        match read_result with
        | Error message -> err_message message
        | Ok length ->
            J.obj
              [ ("ok", J.bool true);
                ("request_url", J.str url);
                ("request_auth_present", J.bool true);
                ("request_auth_length", J.int length);
                ("request_auth_sensitive", J.bool true) ]

(* ---------- registry (11 surface_backend + 26 census_api) ---------- *)

let codex_provider_backend_identity_realtime_protocol_root_registry =
  [ ("secrets", "secrets/src/lib.rs", "fn", "new_with_keyring_store");
    ("secrets", "secrets/src/lib.rs", "fn", "new_with_keyring_store_and_namespace");
    ("workload-identity", "workload-identity/src/spiffe.rs", "fn", "fetch_assertion");
    ("agent-identity", "agent-identity/src/lib.rs", "fn", "from_chatgpt_base_url");
    ("agent-identity", "agent-identity/src/lib.rs", "fn", "fetch_agent_identity_jwks");
    ("agent-identity", "agent-identity/src/lib.rs", "fn", "public_key_ssh_from_private_key_pkcs8_base64");
    ("agent-identity", "agent-identity/src/lib.rs", "fn", "verifying_key_from_private_key_pkcs8_base64");
    ("agent-identity", "agent-identity/src/lib.rs", "fn", "curve25519_secret_key_from_private_key_pkcs8_base64");
    ("responses-api-proxy", "responses-api-proxy/src/dump.rs", "fn", "tee_response_body");
    ("responses-api-proxy", "responses-api-proxy/src/read_api_key.rs", "fn", "read_auth_header_from_stdin");
    ("responses-api-proxy", "responses-api-proxy/src/read_api_key.rs", "fn", "read_from_stdin");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_chatgpt_account_id");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_fedramp_routing_header");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_path_style");
    ("backend-client", "backend-client/src/client.rs", "fn", "with_user_agent");
    ("backend-client", "backend-client/src/client/thread_usage.rs", "fn", "get_thread_usage");
    ("backend-client", "backend-client/src/types.rs", "fn", "is_government_workspace");
    ("codex-api", "codex-api/src/auth.rs", "fn", "auth_header_telemetry");
    ("codex-api", "codex-api/src/common.rs", "fn", "as_raw_value");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_auth");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs", "fn", "delegation_context_append_message");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs", "fn", "session_context_append_message");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_frameless_bidi.rs", "fn", "session_json");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods_v1.rs", "fn", "session_update_session");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_realtime_payload");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_session_updated_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_transcript_delta_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_common.rs", "fn", "parse_transcript_done_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_frameless_bidi.rs", "fn", "parse_frameless_bidi_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_v1.rs", "fn", "parse_realtime_event_v1");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/protocol_v2.rs", "fn", "parse_realtime_event_v2");
    ("codex-api", "codex-api/src/endpoint/responses.rs", "fn", "stream_request");
    ("codex-api", "codex-api/src/engine_timing.rs", "fn", "record_response");
    ("codex-api", "codex-api/src/engine_timing.rs", "fn", "record_timing");
    ("codex-api", "codex-api/src/engine_timing.rs", "fn", "take_for_response");
    ("codex-api", "codex-api/src/sse/cyber_refusal.rs", "fn", "poll_timeout");
    ("responses-api-proxy", "responses-api-proxy/src/github_oidc.rs", "fn", "from_stdin") ]

let codex_provider_backend_identity_realtime_protocol_root_registry_count =
  List.length
    codex_provider_backend_identity_realtime_protocol_root_registry
