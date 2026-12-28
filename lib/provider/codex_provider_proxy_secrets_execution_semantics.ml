(* Completeness deepening round 33 (2026-12-25):
   responses-api-proxy + secrets execution本体, semantic 1:1
   at 52baeae.  Transcribes the executing layer earlier rounds
   left as shaping helpers over supplied state:
   responses-api-proxy/src/lib.rs whole (Args + clap
   requires_all/requires relations, Args::auth ordering,
   required, ServerInfo, ForwardConfig, run_main ladder incl.
   federated initial exchange before server info, upstream
   host header, bind_listener loopback, write_server_info
   parent creation + single-line JSON, forward_request
   POST /v1/responses-only 403 gate, dump-request failure
   tolerance, header forwarding minus authorization/host with
   invalid name/value skipping, auth failure 502 without
   exposure, 401 issuance invalidation without replay,
   response header filtering, content-length bound, tee dump),
   main.rs whole (parse + run_main), auth.rs whole
   (SubjectTokenSource, TokenClient builder policy, Auth Debug
   redaction, AuthHeader invalidate, validate_federated_
   upstream, federated construction, redirect_policy, header
   api-key/federated arms, FederatedAuth header cache/renewal
   backoff ladder, exchange subject bounds + fixed-size
   serialized request bound + token-type/lifetime/expiry
   validation + skew renewal, ExchangeRequest/Response strict
   decode, read_response success/bounded/invalid arms without
   error-body exposure, bearer_header exact RFC6750 alphabet),
   github_oidc.rs whole (from_stdin URL validation + audience
   replacement preserving other pairs, subject_token request,
   GithubResponse strict decode, read_request_auth buffer
   sizing + safe stdin error, validate_github_request_token),
   dump.rs whole (ExchangeDumper new/dump_request sequence +
   timestamp prefix, ExchangeDump tee_response_body,
   ResponseBodyDump read/EOF/drop write-once, HeaderDump both
   conversions, should_redact_header, dump_body JSON-or-lossy,
   write_json_dump pretty + newline), read_api_key.rs whole
   (read_auth_header_from_stdin, read_api_key_with, unix
   read_from_stdin single-read/EINTR retry, read_auth_header_
   with bounded line reader incl. buffer-full/validator/UTF-8
   arms, mlock_str page rounding, validate_auth_header_bytes);
   secrets/src/lib.rs whole (SecretName new/as_str/Display,
   SecretScope environment/canonical_key, SecretListEntry,
   SecretsBackendKind serde name, SecretsBackend trait,
   SecretsManager new/new_with_keyring_store/
   new_with_keyring_store_and_namespace/set/get/delete/list,
   environment_id_from_cwd git-root + cwd-hash arms,
   compute_keyring_account namespace arms, keyring_service),
   local.rs whole (LocalSecretsNamespace, SecretsFile
   new_empty + strict decode, CachedSecrets, LocalSecrets
   Snapshot get/open, LocalSecretsBackend new/
   new_with_namespace/Debug shape/set/get/delete/list,
   secrets_dir/path, decrypted_cache namespace cells,
   read_snapshot, decrypt_file cache-hash/version ladder,
   save_file directory/serialize/encrypt/atomic/cache-publish
   ladder, load_passphrase, load_or_create_passphrase,
   SecretsBackend impl forwarding, write_file_atomically
   temp naming/create_new/write/sync/rename + cleanup,
   generate_passphrase, wipe_bytes, encrypt/decrypt_with_
   passphrase, parse_canonical_key), local_error.rs whole
   (LocalContext Display, at, local_failure stage/reason
   labels), sanitizer.rs whole (four redact_secrets regex
   passes in order, redact_command_history whole-text gate +
   bearer/AWS passes + assignment/URL/token line masking,
   compile_regex panic wording).  Sends, stdin reads, keyring
   and the age cipher are host seams where upstream holds
   those clients; clocks are injectable; the loopback server
   runs over real sockets through the production seam.
   Overlap registered only: transport sending from
   Codex_transport, age cipher from Codex_age, redaction
   passes from Codex_backend/Codex_provider_shallow_semantics,
   URL parsing from Codex_http_client; nothing replaced.
   ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module B = Codex_backend
module RP = Codex_responses_proxy
module SL = Codex_secrets_local

let registry_count = 54
let codex_provider_proxy_secrets_execution_registry_count = registry_count

(* ---------- strict JSON helpers (serde struct decode) ---------- *)

(* Serde struct decode: duplicated known fields fail, unknown
   fields duplicated or not are ignored. *)
let strict_fields known json =
  match json with
  | J.Obj fields ->
      let duplicated name =
        List.length (List.filter (fun (key, _) -> key = name) fields) > 1
      in
      if List.exists duplicated known then None else Some fields
  | _ -> None

let strict_string fields name =
  match List.assoc_opt name fields with
  | Some (J.Str value) -> Some value
  | _ -> None

(* serde u64 via Number::as_u64: "-0" is zero, fractions,
   exponents, negatives and above-u64 fail; the full u64 range
   rides in int64 bit patterns. *)
let strict_u64 fields name =
  match List.assoc_opt name fields with
  | Some value -> J.as_u64 value
  | None -> None

(* ---------- read_api_key.rs ---------- *)

let api_key_buffer_size = RP.api_key_buffer_size
let auth_header_prefix = RP.auth_header_prefix
let max_token_bytes = RP.max_token_bytes
let max_response_bytes = RP.max_response_bytes
let max_exchange_request_bytes = RP.max_exchange_request_bytes
let token_request_timeout_seconds = RP.token_request_timeout_seconds
let openai_responses_url = RP.openai_responses_url
let openai_token_url = RP.openai_token_url

let validate_auth_header_bytes = RP.validate_api_key_bytes

(* validate_github_request_token / bearer alphabet: strip one
   trailing LF then one CR for the stdin credential only. *)
let validate_github_request_token = RP.validate_bearer_token

(* bearer_header (auth.rs): the token bytes themselves, no
   line-terminator stripping; empty/oversized/non-alphabet
   rejected. *)
let bearer_token_alphabet_ok token =
  token <> ""
  && String.length token <= max_token_bytes
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || String.contains "-._~+/=" c)
       token

let bearer_header token =
  if bearer_token_alphabet_ok token then Ok (auth_header_prefix ^ token)
  else Error "invalid workload identity bearer token"

(* read_auth_header_with: bounded line reader.  Reads until a
   newline, EOF, or a full buffer; a full buffer without
   newline/EOF is the buffer-full error; the validator sees
   the raw token line and returns its validated prefix. *)
let read_auth_header_with ~buffer_size ~read_chunk ~validate
    ~buffer_full_error =
  RP.read_auth_header_with ~buffer_size ~read_chunk ~validate
    ~buffer_full_error

let read_api_key_with read_chunk =
  read_auth_header_with ~buffer_size:api_key_buffer_size ~read_chunk
    ~validate:validate_auth_header_bytes
    ~buffer_full_error:
      (Printf.sprintf "API key is too large to fit in the %d-byte buffer"
         api_key_buffer_size)

let read_from_stdin = RP.stdin_reader
let read_auth_header_from_stdin = RP.read_api_key_header_from_stdin

(* mlock_str page rounding (unix): start/end page alignment,
   zero size or overflow is a no-op. *)
let mlock_range ~page_size ~addr ~len =
  if len = 0 || page_size <= 0 then None
  else
    let start = addr land lnot (page_size - 1) in
    let addr_end = addr + len + page_size - 1 in
    if addr_end < addr then None
    else
      let finish = addr_end land lnot (page_size - 1) in
      let size = finish - start in
      if size = 0 then None else Some (start, size)

(* ---------- github_oidc.rs ---------- *)

let github_request_auth_buffer_size =
  String.length auth_header_prefix + max_token_bytes + 2

let read_request_auth read_chunk =
  read_auth_header_with ~buffer_size:github_request_auth_buffer_size
    ~read_chunk:(fun max_len ->
      match read_chunk max_len with
      | Ok _ as ok -> ok
      | Error _ ->
          Error "could not read GitHub OIDC request credential from stdin")
    ~validate:validate_github_request_token
    ~buffer_full_error:"GitHub OIDC request credential too large"

let github_oidc_request_url_with_audience =
  RP.github_oidc_request_url_with_audience

type github_oidc = RP.github_oidc = {
  request_url : string;
  request_auth : string;
}

let github_oidc_from_parts ~request_url ~audience ~read_chunk =
  match github_oidc_request_url_with_audience request_url audience with
  | Error _ as error -> error
  | Ok url -> (
      match read_request_auth read_chunk with
      | Ok request_auth -> Ok { request_url = url; request_auth }
      | Error _ as error -> error)

let github_oidc_from_stdin = RP.github_oidc_from_stdin

(* read_response: non-2xx rejected by status only, body never
   read; oversized and invalid bodies get fixed wording. *)
let read_token_response ~source resp =
  if resp.T.status < 200 || resp.T.status >= 300 then
    Error
      (Printf.sprintf "%s token request rejected (HTTP %d)" source
         resp.T.status)
  else if String.length resp.T.body > max_response_bytes then
    Error (Printf.sprintf "%s returned an oversized token response" source)
  else
    match J.of_string resp.T.body with
    | Ok json -> Ok json
    | Error _ ->
        Error (Printf.sprintf "%s returned an invalid token response" source)

let github_subject_token ~send oidc =
  match
    send
      {
        T.meth = "GET";
        url = oidc.request_url;
        headers = [ ("authorization", oidc.request_auth) ];
        body = None;
      }
  with
  | Error _ -> Error "GitHub OIDC token request failed"
  | Ok resp -> (
      match read_token_response ~source:"GitHub OIDC" resp with
      | Error _ as error -> error
      | Ok json -> (
          match strict_fields [ "value" ] json with
          | Some fields -> (
              match strict_string fields "value" with
              | Some value -> Ok value
              | None ->
                  Error "GitHub OIDC returned an invalid token response")
          | None -> Error "GitHub OIDC returned an invalid token response"))

(* ---------- auth.rs ---------- *)

type auth_header = { header_value : string; rejected : bool ref option }

let auth_header_invalidate header =
  match header.rejected with Some flag -> flag := true | None -> ()

let auth_debug = function
  | `Api_key -> "ApiKey(\"[REDACTED]\")"
  | `Federated -> "Federated { state: \"[REDACTED]\" }"

let validate_federated_upstream = RP.validate_federated_upstream

(* TokenClient policy: system-proxy factory, Auth route class,
   10s connect timeout, no redirects, no request logging. *)
type token_client_policy = {
  connect_timeout_seconds : int;
  follow_redirects : bool;
  request_logging : bool;
  route_class : string;
  outbound_proxy_policy : string;
}

let token_client_policy =
  {
    connect_timeout_seconds = 10;
    follow_redirects = false;
    request_logging = false;
    route_class = "auth";
    outbound_proxy_policy = "respect_system_proxy";
  }

type cached_token = {
  cached_header : auth_header;
  renew_at : float;
  expires_at : float;
}

type federated_auth = {
  provider : string;
  service_account : string;
  mutable cached : cached_token option;
  mutable renewal_failure : (float * float) option;
}

type auth = Api_key_auth of string | Federated_auth of federated_auth

let auth_redirect_policy = function
  | Api_key_auth _ -> "default"
  | Federated_auth _ -> "none"

let federated_new ~provider ~service_account =
  Federated_auth
    { provider; service_account; cached = None; renewal_failure = None }

let exchange_request_json ~subject ~provider ~service_account =
  J.obj
    [
      ("grant_type", J.str "urn:ietf:params:oauth:grant-type:token-exchange");
      ("subject_token_type", J.str "urn:ietf:params:oauth:token-type:jwt");
      ("subject_token", J.str subject);
      ("identity_provider_id", J.str provider);
      ("service_account_id", J.str service_account);
    ]

(* FederatedAuth::exchange with injectable clock/send/subject. *)
let federated_exchange ~now ~send ~subject_token state =
  match subject_token () with
  | Error _ as error -> error
  | Ok subject ->
      if subject = "" || String.length subject > max_token_bytes then
        Error "workload identity source returned an invalid subject token"
      else
        let body =
          J.to_string
            (exchange_request_json ~subject ~provider:state.provider
               ~service_account:state.service_account)
        in
        if String.length body > max_exchange_request_bytes then
          Error
            (Printf.sprintf
               "OpenAI workload identity exchange request exceeds %d bytes"
               max_exchange_request_bytes)
        else
          let started = now () in
          match
            send
              {
                T.meth = "POST";
                url = openai_token_url;
                headers = [ ("content-type", "application/json") ];
                body = Some body;
              }
          with
          | Error _ -> Error "OpenAI workload identity token exchange failed"
          | Ok resp -> (
              match read_token_response ~source:"OpenAI workload identity" resp with
              | Error _ as error -> error
              | Ok json -> (
                  let decoded =
                    match
                      strict_fields
                        [ "access_token"; "token_type";
                          "issued_token_type"; "expires_in"; "expires_at" ]
                        json
                    with
                    | Some fields -> (
                        match
                          ( strict_string fields "access_token",
                            strict_string fields "token_type",
                            strict_string fields "issued_token_type",
                            strict_u64 fields "expires_in",
                            strict_u64 fields "expires_at" )
                        with
                        | Some token, Some token_type, Some issued, Some expires_in, Some expires_at ->
                            Some (token, token_type, issued, expires_in, expires_at)
                        | _ -> None)
                    | None -> None
                  in
                  match decoded with
                  | None ->
                      Error
                        "OpenAI workload identity returned an invalid token response"
                  | Some (access_token, token_type, issued, expires_in, expires_at) ->
                      if
                        String.lowercase_ascii token_type <> "bearer"
                        || issued
                           <> "urn:ietf:params:oauth:token-type:access_token"
                      then
                        Error
                          "OpenAI returned an unsupported workload identity token type"
                      else if
                        Int64.unsigned_compare expires_in 3600L > 0
                      then
                        Error "OpenAI returned an invalid token lifetime"
                      else
                        match bearer_header access_token with
                        | Error _ as error -> error
                        | Ok header_value ->
                            if
                              Int64.unsigned_compare expires_at
                                Int64.max_int
                              > 0
                            then
                              Error
                                "OpenAI returned an expired workload identity token"
                            else
                            let current = now () in
                            let remaining_absolute =
                              Int64.to_float expires_at -. current
                            in
                            let remaining_relative =
                              Int64.to_float expires_in -. (current -. started)
                            in
                            let remaining =
                              min remaining_absolute remaining_relative
                            in
                            if remaining <= 0.0 then
                              Error
                                "OpenAI returned an expired workload identity token"
                            else
                              let skew = min (remaining /. 10.0) 60.0 in
                              Ok
                                {
                                  cached_header =
                                    {
                                      header_value;
                                      rejected = Some (ref false);
                                    };
                                  renew_at = current +. remaining -. skew;
                                  expires_at = current +. remaining;
                                }))

(* FederatedAuth::header: cache hit requires monotonic and
   wall deadlines plus an unrejected issuance; renewal failure
   backoff doubles 1s..30s and fails closed. *)
let federated_header ~now ~send ~subject_token state =
  let current = now () in
  let cached_valid =
    match state.cached with
    | Some cached
      when current < cached.renew_at && current < cached.expires_at
           && (match cached.cached_header.rejected with
              | Some flag -> not !flag
              | None -> true) ->
        Some cached.cached_header
    | _ -> None
  in
  match cached_valid with
  | Some header -> Ok header
  | None -> (
      match state.renewal_failure with
      | Some (retry_at, _) when current < retry_at ->
          Error
            "workload identity renewal temporarily unavailable; retry later"
      | _ ->
          state.cached <- None;
          match federated_exchange ~now ~send ~subject_token state with
          | Ok cached ->
              let header = cached.cached_header in
              state.cached <- Some cached;
              state.renewal_failure <- None;
              Ok header
          | Error _ as error ->
              let delay =
                match state.renewal_failure with
                | Some (_, previous) -> min (previous *. 2.0) 30.0
                | None -> 1.0
              in
              state.renewal_failure <- Some (now () +. delay, delay);
              error)

let auth_header_of ~now ~send ~subject_token = function
  | Api_key_auth value -> Ok { header_value = value; rejected = None }
  | Federated_auth state -> federated_header ~now ~send ~subject_token state

(* ---------- dump.rs ---------- *)

let should_redact_header = RP.should_redact_header
let redacted_header_value = "[REDACTED]"

let header_dump headers =
  List.map
    (fun (name, value) ->
      (name, if should_redact_header name then redacted_header_value else value))
    headers

let dump_body body =
  match J.of_string body with Ok json -> json | Error _ -> J.str body

let write_json_dump path json =
  try
    let oc = open_out_bin path in
    output_string oc (J.to_string_pretty json);
    output_char oc '\n';
    close_out oc;
    Ok ()
  with Sys_error message -> Error message

type exchange_dumper = {
  dump_dir : string;
  mutable next_sequence : int64;
  dumper_now_ms : unit -> int64;
}

let exchange_dumper_new ?(now_ms = fun () ->
      Int64.of_float (Unix.gettimeofday () *. 1000.0)) dump_dir =
  let rec mkdir_all path =
    if path = "" || path = "." || path = "/" || Sys.file_exists path then Ok ()
    else
      match mkdir_all (Filename.dirname path) with
      | Error _ as error -> error
      | Ok () -> (
          try
            Unix.mkdir path 0o777;
            Ok ()
          with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
            | Unix.Unix_error (error, _, _) -> Error (Unix.error_message error))
  in
  match mkdir_all dump_dir with
  | Ok () -> Ok { dump_dir; next_sequence = 1L; dumper_now_ms = now_ms }
  | Error _ as error -> error

type exchange_dump = { response_path : string }

let dump_request dumper ~meth ~url ~headers ~body =
  let sequence = dumper.next_sequence in
  dumper.next_sequence <- Int64.add sequence 1L;
  let prefix =
    Printf.sprintf "%06Ld-%Ld" sequence (dumper.dumper_now_ms ())
  in
  let request_path =
    Filename.concat dumper.dump_dir (prefix ^ "-request.json")
  in
  let response_path =
    Filename.concat dumper.dump_dir (prefix ^ "-response.json")
  in
  let dump =
    J.obj
      [
        ("method", J.str meth);
        ("url", J.str url);
        ( "headers",
          J.arr
            (List.map
               (fun (name, value) ->
                 J.obj [ ("name", J.str name); ("value", J.str value) ])
               (header_dump headers)) );
        ("body", dump_body body);
      ]
  in
  match write_json_dump request_path dump with
  | Ok () -> Ok { response_path }
  | Error _ as error -> error

(* ResponseBodyDump: tee reads, write once at EOF or drop. *)
type response_body_dump = {
  dump_status : int;
  dump_headers : (string * string) list;
  dump_response_path : string;
  mutable dump_body_bytes : string;
  mutable dump_written : bool;
  dump_errors : string list ref;
}

let tee_response_body exchange ~status ~headers =
  {
    dump_status = status;
    dump_headers = header_dump headers;
    dump_response_path = exchange.response_path;
    dump_body_bytes = "";
    dump_written = false;
    dump_errors = ref [];
  }

let response_dump_write_if_needed dump =
  if not dump.dump_written then begin
    dump.dump_written <- true;
    let json =
      J.obj
        [
          ("status", J.int dump.dump_status);
          ( "headers",
            J.arr
              (List.map
                 (fun (name, value) ->
                   J.obj [ ("name", J.str name); ("value", J.str value) ])
                 dump.dump_headers) );
          ("body", dump_body dump.dump_body_bytes);
        ]
    in
    match write_json_dump dump.dump_response_path json with
    | Ok () -> ()
    | Error message ->
        dump.dump_errors :=
          Printf.sprintf "responses-api-proxy failed to write %s: %s"
            dump.dump_response_path message
          :: !(dump.dump_errors)
  end

let response_dump_read dump chunk =
  if chunk = "" then begin
    response_dump_write_if_needed dump;
    0
  end
  else begin
    dump.dump_body_bytes <- dump.dump_body_bytes ^ chunk;
    String.length chunk
  end

let response_dump_drop = response_dump_write_if_needed

(* ---------- lib.rs: Args ---------- *)

type args = RP.args = {
  port : int option;
  server_info : string option;
  http_shutdown : bool;
  upstream_url : string;
  dump_dir : string option;
  github_oidc : bool;
  oidc_audience : string option;
  identity_provider_id : string option;
  service_account_id : string option;
  github_oidc_request_url : string option;
}

let default_args = RP.default_args
let parse_args = RP.parse_args
let required_arg = RP.required_arg

(* Args::auth ordering: federated upstream validated before any
   credential is read; required fields in provider, service
   account, audience, request-url order. *)
let args_auth_plan args =
  if args.github_oidc then
    match validate_federated_upstream args.upstream_url with
    | Error _ as error -> error
    | Ok () -> (
        match
          ( required_arg args.identity_provider_id "--identity-provider-id",
            required_arg args.service_account_id "--service-account-id",
            required_arg args.oidc_audience "--oidc-audience",
            required_arg args.github_oidc_request_url
              "--github-oidc-request-url" )
        with
        | Ok provider, Ok service_account, Ok audience, Ok request_url ->
            Ok (`Federated (provider, service_account, audience, request_url))
        | Error message, _, _, _ -> Error message
        | _, Error message, _, _ -> Error message
        | _, _, Error message, _ -> Error message
        | _, _, _, Error message -> Error message)
  else Ok `Api_key

(* ---------- lib.rs: server info / bind / forward ---------- *)

let write_server_info path port =
  let parent = Filename.dirname path in
  let create_parent =
    if parent = "" || parent = "." then Ok ()
    else
      let rec mkdir_all path =
        if path = "" || path = "." || path = "/" || Sys.file_exists path
        then Ok ()
        else
          match mkdir_all (Filename.dirname path) with
          | Error _ as error -> error
          | Ok () -> (
              try
                Unix.mkdir path 0o777;
                Ok ()
              with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                | Unix.Unix_error (error, _, _) ->
                    Error (Unix.error_message error))
      in
      mkdir_all parent
  in
  match create_parent with
  | Error _ as error -> error
  | Ok () -> (
      try
        let oc = open_out_bin path in
        output_string oc
          (J.to_string
             (J.obj
                [ ("port", J.int port); ("pid", J.int (Unix.getpid ())) ]));
        output_char oc '\n';
        close_out oc;
        Ok ()
      with Sys_error message -> Error message)

let bind_listener port =
  let port = Option.value port ~default:0 in
  let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  try
    Unix.bind sock (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
    Unix.listen sock 128;
    let bound_port =
      match Unix.getsockname sock with
      | Unix.ADDR_INET (_, bound) -> bound
      | _ -> port
    in
    Ok (sock, bound_port)
  with Unix.Unix_error (error, _, _) ->
    Unix.close sock;
    Error
      (Printf.sprintf "failed to bind 127.0.0.1:%d: %s" port
         (Unix.error_message error))

let upstream_host_header = RP.upstream_host_header

let header_name_valid name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let header_value_valid value =
  String.for_all
    (fun c -> c = '\t' || (c >= ' ' && c <> '\127'))
    value

(* Forward everything except authorization/host; invalid
   header names/values are skipped, duplicates appended. *)
let forward_headers incoming ~auth_value ~host_header =
  let forwarded =
    List.filter_map
      (fun (name, value) ->
        let lower = String.lowercase_ascii name in
        if lower = "authorization" || lower = "host" then None
        else if not (header_name_valid lower) then None
        else if not (header_value_valid value) then None
        else Some (lower, value))
      incoming
  in
  forwarded @ [ ("authorization", auth_value); ("host", host_header) ]

let response_headers_forward headers =
  List.filter
    (fun (name, value) ->
      header_name_valid (String.lowercase_ascii name)
      && header_value_valid value
      && not
           (List.mem (String.lowercase_ascii name)
              [
                "content-length";
                "transfer-encoding";
                "connection";
                "trailer";
                "upgrade";
              ]))
    headers

type forward_outcome =
  | Forward_respond of {
      status : int;
      headers : (string * string) list;
      body : string;
    }
  | Forward_auth_failed of string
  | Forward_upstream_failed of string

let forward_request ~now ~send ~subject_token ~auth ~upstream_url
    ~host_header ~dumper ~meth ~path ~headers ~body =
  if not (meth = "POST" && path = "/v1/responses") then
    Forward_respond { status = 403; headers = []; body = "" }
  else begin
    let exchange_dump =
      match dumper with
      | None -> None
      | Some dumper -> (
          match dump_request dumper ~meth ~url:path ~headers ~body with
          | Ok dump -> Some dump
          | Error message ->
              Printf.eprintf
                "responses-api-proxy failed to dump request: %s\n%!" message;
              None)
    in
    match auth_header_of ~now ~send ~subject_token auth with
    | Error message -> Forward_auth_failed message
    | Ok header -> (
        let upstream_headers =
          forward_headers headers ~auth_value:header.header_value
            ~host_header
        in
        match
          send
            {
              T.meth = "POST";
              url = upstream_url;
              headers = upstream_headers;
              body = Some body;
            }
        with
        | Error message ->
            Forward_upstream_failed
              (Printf.sprintf "forwarding request to upstream: %s" message)
        | Ok resp ->
            if resp.T.status = 401 then auth_header_invalidate header;
            (match exchange_dump with
            | Some dump ->
                let tee =
                  tee_response_body dump ~status:resp.T.status
                    ~headers:resp.T.headers
                in
                ignore (response_dump_read tee resp.T.body);
                ignore (response_dump_read tee "")
            | None -> ());
            Forward_respond
              {
                status = resp.T.status;
                headers = response_headers_forward resp.T.headers;
                body = resp.T.body;
              })
  end

let shutdown_request ~http_shutdown ~meth ~path =
  http_shutdown && meth = "GET" && path = "/shutdown"

(* run_main ladder with injectable auth/server seams: federated
   initial exchange completes before the server (and its
   server-info publication) starts. *)
let run_main_ladder ~args ~make_auth ~initial_header ~serve =
  match args_auth_plan args with
  | Error _ as error -> error
  | Ok plan -> (
      match make_auth plan with
      | Error _ as error -> error
      | Ok auth ->
          let initial =
            if args.github_oidc then initial_header auth else Ok ()
          in
          match initial with
          | Error _ as error -> error
          | Ok () -> (
              match upstream_host_header args.upstream_url with
              | Error message -> Error ("parsing --upstream-url: " ^ message)
              | Ok host_header -> serve ~auth ~host_header))

let run_main_real ~send argv = RP.run_main ~send argv

(* ---------- secrets/src/lib.rs ---------- *)

let keyring_service = SL.keyring_service

let secret_name_new = B.secret_name_create
let secret_name_as_str name = name
let secret_name_display name = name

type secret_scope = B.secret_scope = Global | Environment of string

let secret_scope_environment = B.secret_scope_environment
let secret_scope_canonical_key = B.secret_canonical_key

type secret_list_entry = { entry_scope : secret_scope; entry_name : string }

type secrets_backend_kind = Local_backend_kind

let secrets_backend_kind_to_string Local_backend_kind = "local"

let secrets_backend_kind_of_string = function
  | "local" -> Some Local_backend_kind
  | _ -> None

let secrets_backend_kind_default = Local_backend_kind

type local_secrets_namespace = SL.local_secrets_namespace =
  | Managed_secrets
  | Codex_auth_ns
  | Mcp_oauth
  | Gateway_oauth

let namespace_filename = SL.namespace_filename
let compute_keyring_account = SL.compute_keyring_account

(* environment_id_from_cwd: git root file name (trimmed,
   non-empty) wins; otherwise cwd-<first 12 sha256 hex of the
   canonical path>.  A root without a file name ("/") falls
   through to the hash arm. *)
let environment_id_from_cwd ~cwd ~git_repo_root =
  let from_root =
    match git_repo_root with
    | Some root ->
        let trimmed_root =
          let rec strip s =
            if s <> "" && s.[String.length s - 1] = '/' then
              strip (String.sub s 0 (String.length s - 1))
            else s
          in
          strip root
        in
        if trimmed_root = "" then None
        else
          let name = String.trim (Filename.basename trimmed_root) in
          if name = "" || name = "/" then None else Some name
    | None -> None
  in
  match from_root with
  | Some name -> name
  | None -> SL.environment_id_from_cwd ~cwd ~git_repo_root:None

(* ---------- local_error.rs ---------- *)

type local_error = SL.local_error = {
  stage : string;
  message : string;
  decrypt_reason : string option;
}

let local_error_at = SL.at
let local_error_display error = error.message
let local_failure = SL.local_failure

let local_failure_reason_of_decrypt_kind = function
  | "decryption_failed" -> Some "decryption_failed"
  | "invalid_header" | "invalid_mac" -> Some "invalid_ciphertext"
  | "key_decryption_failed" | "no_matching_keys" ->
      Some "key_decryption_failed"
  | "excessive_work" -> Some "excessive_work"
  | "unknown_format" -> Some "unknown_format"
  | _ -> None

(* ---------- local.rs: file shape ---------- *)

let secrets_version = SL.secrets_version

type secrets_file = { file_version : int; file_secrets : (string * string) list }

let secrets_file_new_empty =
  { file_version = secrets_version; file_secrets = [] }

let secrets_file_to_json file =
  SL.secrets_file_to_json
    { SL.version = file.file_version; secrets = file.file_secrets }

(* Strict SecretsFile decode delegates to the canonical
   Codex_secrets_local decode (round 85: duplicated known
   fields fail, "-0" version is zero, BTreeMap order). *)
let secrets_file_of_json json =
  Option.map
    (fun file ->
      { file_version = file.SL.version; file_secrets = file.SL.secrets })
    (SL.secrets_file_of_json json)

let parse_canonical_key canonical_key =
  Option.map
    (fun (scope, name) -> { entry_scope = scope; entry_name = name })
    (SL.parse_canonical_key canonical_key)

(* ---------- local.rs: backend ---------- *)

type keyring_store = {
  keyring_load :
    service:string -> account:string -> (string option, string) result;
  keyring_save :
    service:string -> account:string -> value:string -> (unit, string) result;
}

type cached_secrets = {
  cached_path : string;
  cached_ciphertext_hash : string;
  cached_passphrase_hash : string;
  cached_file : secrets_file;
}

(* Process-global namespace cells; gateway is per-backend. *)
let managed_secrets_cache : cached_secrets option ref = ref None
let codex_auth_cache : cached_secrets option ref = ref None
let mcp_oauth_cache : cached_secrets option ref = ref None

type local_secrets_backend = {
  backend_codex_home : string;
  backend_keyring : keyring_store;
  backend_namespace : local_secrets_namespace;
  backend_gateway_cache : cached_secrets option ref;
}

let local_backend_new_with_namespace ~codex_home ~keyring namespace =
  {
    backend_codex_home = codex_home;
    backend_keyring = keyring;
    backend_namespace = namespace;
    backend_gateway_cache = ref None;
  }

let local_backend_new ~codex_home ~keyring =
  local_backend_new_with_namespace ~codex_home ~keyring Managed_secrets

let local_backend_debug backend =
  Printf.sprintf
    "LocalSecretsBackend { codex_home: %S, namespace: %s, .. }"
    backend.backend_codex_home
    (match backend.backend_namespace with
    | Managed_secrets -> "ManagedSecrets"
    | Codex_auth_ns -> "CodexAuth"
    | Mcp_oauth -> "McpOAuth"
    | Gateway_oauth -> "GatewayOAuth")

let secrets_dir backend = Filename.concat backend.backend_codex_home "secrets"

let secrets_path backend =
  Filename.concat (secrets_dir backend)
    (namespace_filename backend.backend_namespace)

let decrypted_cache backend =
  match backend.backend_namespace with
  | Managed_secrets -> managed_secrets_cache
  | Codex_auth_ns -> codex_auth_cache
  | Mcp_oauth -> mcp_oauth_cache
  | Gateway_oauth -> backend.backend_gateway_cache

type local_secrets_snapshot = {
  snapshot_backend : local_secrets_backend;
  snapshot_ciphertext : string;
}

let read_snapshot backend =
  let path = secrets_path backend in
  try
    let ic = open_in_bin path in
    let ciphertext =
      try really_input_string ic (in_channel_length ic)
      with exn ->
        close_in_noerr ic;
        raise exn
    in
    close_in ic;
    Ok (Some { snapshot_backend = backend; snapshot_ciphertext = ciphertext })
  with Sys_error _ ->
    if Sys.file_exists path then
      Error
        (local_error_at "file_read"
           (Printf.sprintf "failed to read secrets file at %s" path))
    else Ok None

let load_passphrase backend =
  let account =
    compute_keyring_account ~codex_home:backend.backend_codex_home
      backend.backend_namespace
  in
  match
    backend.backend_keyring.keyring_load ~service:keyring_service ~account
  with
  | Ok value -> Ok value
  | Error _ ->
      Error
        (local_error_at "keyring_load"
           (Printf.sprintf "failed to load secrets key from keyring for %s"
              account))

let generate_passphrase () = SL.generate_passphrase ()

let wipe_bytes bytes = Bytes.fill bytes 0 (Bytes.length bytes) '\000'

let load_or_create_passphrase backend =
  match load_passphrase backend with
  | Error _ as error -> error
  | Ok (Some existing) -> Ok existing
  | Ok None ->
      let generated = generate_passphrase () in
      let account =
        compute_keyring_account ~codex_home:backend.backend_codex_home
          backend.backend_namespace
      in
      (match
         backend.backend_keyring.keyring_save ~service:keyring_service
           ~account ~value:generated
       with
      | Ok () -> Ok generated
      | Error _ ->
          Error
            (local_error_at "keyring_create"
               "failed to persist secrets key in keyring"))

let encrypt_with_passphrase ~passphrase plaintext =
  Ok (Codex_age.encrypt_with_passphrase ~passphrase plaintext)

let decrypt_with_passphrase ~passphrase ciphertext =
  match Codex_age.decrypt_with_passphrase ~passphrase ciphertext with
  | Ok plaintext -> Ok plaintext
  | Error decrypt_error ->
      Error
        {
          stage = "decrypt";
          message = "failed to decrypt secrets file";
          decrypt_reason = Codex_age.decrypt_error_reason decrypt_error;
        }

let decrypt_file backend ~ciphertext ~passphrase =
  let path = secrets_path backend in
  let ciphertext_hash = U.sha256 ciphertext in
  let passphrase_hash = U.sha256 passphrase in
  let cache = decrypted_cache backend in
  match !cache with
  | Some cached
    when cached.cached_path = path
         && cached.cached_ciphertext_hash = ciphertext_hash
         && cached.cached_passphrase_hash = passphrase_hash ->
      Ok cached.cached_file
  | _ -> (
      match decrypt_with_passphrase ~passphrase ciphertext with
      | Error _ as error -> error
      | Ok plaintext -> (
          let parsed =
            match J.of_string plaintext with
            | Ok json -> secrets_file_of_json json
            | Error _ -> None
          in
          match parsed with
          | None ->
              Error
                (local_error_at "deserialize"
                   (Printf.sprintf
                      "failed to deserialize decrypted secrets file at %s"
                      path))
          | Some parsed ->
              let parsed =
                if parsed.file_version = 0 then
                  { parsed with file_version = secrets_version }
                else parsed
              in
              if parsed.file_version > secrets_version then
                Error
                  (local_error_at "version_check"
                     (Printf.sprintf
                        "secrets file version %d is newer than supported version %d"
                        parsed.file_version secrets_version))
              else begin
                cache :=
                  Some
                    {
                      cached_path = path;
                      cached_ciphertext_hash = ciphertext_hash;
                      cached_passphrase_hash = passphrase_hash;
                      cached_file = parsed;
                    };
                Ok parsed
              end))

let snapshot_open snapshot =
  match load_passphrase snapshot.snapshot_backend with
  | Error _ as error -> error
  | Ok None ->
      Error
        (local_error_at "key_missing"
           "missing keyring passphrase for the existing encrypted secrets file")
  | Ok (Some passphrase) -> (
      match
        decrypt_file snapshot.snapshot_backend
          ~ciphertext:snapshot.snapshot_ciphertext ~passphrase
      with
      | Ok file -> Ok (file, passphrase)
      | Error _ as error -> error)

let snapshot_get snapshot scope name =
  match snapshot_open snapshot with
  | Error _ as error -> error
  | Ok (file, _) ->
      Ok (List.assoc_opt (secret_scope_canonical_key scope name) file.file_secrets)

let write_file_atomically path contents =
  let dir = Filename.dirname path in
  let filename = Filename.basename path in
  let nonce = int_of_float (Unix.gettimeofday () *. 1e9) in
  let tmp_path =
    Filename.concat dir
      (Printf.sprintf ".%s.tmp-%d-%d" filename (Unix.getpid ()) nonce)
  in
  (* Stage wording verbatim from write_file_atomically:
     create/write file_write, sync file_sync, rename
     file_replace. *)
  let stage_error stage message error =
    Error
      (local_error_at stage
         (Printf.sprintf "%s: %s" message (Unix.error_message error)))
  in
  match
    (try
       Ok
         (Unix.openfile tmp_path
            [ Unix.O_CREAT; Unix.O_EXCL; Unix.O_WRONLY ] 0o600)
     with Unix.Unix_error (error, _, _) ->
       stage_error "file_write"
         (Printf.sprintf "failed to create temp secrets file at %s" tmp_path)
         error)
  with
  | Error error -> Error error
  | Ok fd ->
      let bytes = Bytes.of_string contents in
      let rec write_all offset =
        if offset < Bytes.length bytes then
          let written = Unix.write fd bytes offset (Bytes.length bytes - offset) in
          write_all (offset + written)
      in
      let written =
        try
          write_all 0;
          Ok ()
        with Unix.Unix_error (error, _, _) ->
          stage_error "file_write"
            (Printf.sprintf "failed to write temp secrets file at %s" tmp_path)
            error
      in
      let synced =
        match written with
        | Error error -> Error error
        | Ok () -> (
            try
              Unix.fsync fd;
              Ok ()
            with Unix.Unix_error (error, _, _) ->
              stage_error "file_sync"
                (Printf.sprintf "failed to sync temp secrets file at %s"
                   tmp_path)
                error)
      in
      (try Unix.close fd with Unix.Unix_error _ -> ());
      (match synced with
       | Error error ->
           (try Sys.remove tmp_path with Sys_error _ -> ());
           Error error
       | Ok () -> (
           try
             Unix.rename tmp_path path;
             Ok ()
           with Unix.Unix_error (error, _, _) ->
             (try Sys.remove tmp_path with Sys_error _ -> ());
             stage_error "file_replace"
               (Printf.sprintf
                  "failed to atomically replace secrets file at %s with %s"
                  path tmp_path)
               error))

let save_file backend file passphrase =
  let dir = secrets_dir backend in
  let rec mkdir_all path =
    if path = "" || path = "." || path = "/" || Sys.file_exists path then Ok ()
    else
      match mkdir_all (Filename.dirname path) with
      | Error _ as error -> error
      | Ok () -> (
          try
            Unix.mkdir path 0o700;
            Ok ()
          with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
            | Unix.Unix_error (error, _, _) ->
                Error
                  (local_error_at "directory_create"
                     (Printf.sprintf "failed to create secrets dir %s: %s" path
                        (Unix.error_message error))))
  in
  match mkdir_all dir with
  | Error _ as error -> error
  | Ok () -> (
      let plaintext = J.to_string (secrets_file_to_json file) in
      match encrypt_with_passphrase ~passphrase plaintext with
      | Error _ as error -> error
      | Ok ciphertext -> (
          let path = secrets_path backend in
          match write_file_atomically path ciphertext with
          | Error _ as error -> error
          | Ok () ->
              let cache = decrypted_cache backend in
              if file.file_version = secrets_version then
                cache :=
                  Some
                    {
                      cached_path = path;
                      cached_ciphertext_hash = U.sha256 ciphertext;
                      cached_passphrase_hash = U.sha256 passphrase;
                      cached_file = file;
                    }
              else if
                match !cache with
                | Some cached -> cached.cached_path = path
                | None -> false
              then cache := None;
              Ok ()))

let backend_set backend scope name value =
  if value = "" then
    Error (local_error_at "set" "secret value must not be empty")
  else
    let canonical_key = secret_scope_canonical_key scope name in
    let opened =
      match read_snapshot backend with
      | Error _ as error -> error
      | Ok (Some snapshot) -> snapshot_open snapshot
      | Ok None -> (
          match load_or_create_passphrase backend with
          | Ok passphrase -> Ok (secrets_file_new_empty, passphrase)
          | Error _ as error -> error)
    in
    match opened with
    | Error _ as error -> error
    | Ok (file, passphrase) ->
        save_file backend
          {
            file with
            file_secrets =
              (canonical_key, value)
              :: List.remove_assoc canonical_key file.file_secrets;
          }
          passphrase

let backend_get backend scope name =
  match read_snapshot backend with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some snapshot) -> snapshot_get snapshot scope name

let backend_delete backend scope name =
  let canonical_key = secret_scope_canonical_key scope name in
  match read_snapshot backend with
  | Error _ as error -> error
  | Ok None -> Ok false
  | Ok (Some snapshot) -> (
      match snapshot_open snapshot with
      | Error _ as error -> error
      | Ok (file, passphrase) ->
          if not (List.mem_assoc canonical_key file.file_secrets) then
            Ok false
          else
            match
              save_file backend
                {
                  file with
                  file_secrets =
                    List.remove_assoc canonical_key file.file_secrets;
                }
                passphrase
            with
            | Ok () -> Ok true
            | Error _ as error -> error)

let backend_list backend scope_filter =
  match read_snapshot backend with
  | Error _ as error -> error
  | Ok None -> Ok []
  | Ok (Some snapshot) -> (
      match snapshot_open snapshot with
      | Error _ as error -> error
      | Ok (file, _) ->
          let keys =
            List.sort String.compare (List.map fst file.file_secrets)
          in
          Ok
            (List.filter_map
               (fun canonical_key ->
                 match parse_canonical_key canonical_key with
                 | None -> None
                 | Some entry -> (
                     match scope_filter with
                     | Some filter when filter <> entry.entry_scope -> None
                     | _ -> Some entry))
               keys))

(* SecretsBackend trait record + SecretsManager forwarding. *)
type secrets_backend = {
  backend_set_op : secret_scope -> string -> string -> (unit, local_error) result;
  backend_get_op :
    secret_scope -> string -> (string option, local_error) result;
  backend_delete_op : secret_scope -> string -> (bool, local_error) result;
  backend_list_op :
    secret_scope option -> (secret_list_entry list, local_error) result;
}

let secrets_backend_of_local backend =
  {
    backend_set_op = backend_set backend;
    backend_get_op = backend_get backend;
    backend_delete_op = backend_delete backend;
    backend_list_op = backend_list backend;
  }

type secrets_manager = { manager_backend : secrets_backend }

let secrets_manager_new_with_keyring_store_and_namespace ~codex_home
    ~backend_kind ~keyring namespace =
  match backend_kind with
  | Local_backend_kind ->
      {
        manager_backend =
          secrets_backend_of_local
            (local_backend_new_with_namespace ~codex_home ~keyring namespace);
      }

let secrets_manager_new_with_keyring_store ~codex_home ~backend_kind ~keyring =
  secrets_manager_new_with_keyring_store_and_namespace ~codex_home
    ~backend_kind ~keyring Managed_secrets

let secrets_manager_new ~codex_home ~backend_kind ~keyring =
  secrets_manager_new_with_keyring_store ~codex_home ~backend_kind ~keyring

let manager_set manager = manager.manager_backend.backend_set_op
let manager_get manager = manager.manager_backend.backend_get_op
let manager_delete manager = manager.manager_backend.backend_delete_op
let manager_list manager = manager.manager_backend.backend_list_op

(* ---------- sanitizer.rs ---------- *)

let redact_secrets = B.redact_secrets
let redact_command_history = Codex_provider_shallow_semantics.redact_command_history

let compile_regex_error pattern message =
  Printf.sprintf "invalid regex pattern `%s`: %s" pattern message
