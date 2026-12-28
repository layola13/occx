(* responses-api-proxy standalone proxy logic.
   Upstream: responses-api-proxy/src/{lib,main,auth,dump,
   github_oidc,read_api_key}.rs.
   Reuse: Codex_transport sqrequest sending for upstream/token
   requests; loopback TCP server mirrors tiny_http usage upstream.
   Credentials never logged or dumped (authorization/cookie
   redacted in dumps). *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let openai_responses_url = "https://api.openai.com/v1/responses"
let openai_token_url = "https://auth.openai.com/oauth/token"
let max_token_bytes = 16 * 1024
let max_response_bytes = 64 * 1024
let max_exchange_request_bytes = 64 * 1024
let token_request_timeout_seconds = 30
let max_federated_token_lifetime_seconds = 3600L
let initial_renewal_backoff_seconds = 1.0
let max_renewal_backoff_seconds = 30.0
let api_key_buffer_size = 1024
let auth_header_prefix = "Bearer "

type args = {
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

let default_args =
  {
    port = None;
    server_info = None;
    http_shutdown = false;
    upstream_url = openai_responses_url;
    dump_dir = None;
    github_oidc = false;
    oidc_audience = None;
    identity_provider_id = None;
    service_account_id = None;
    github_oidc_request_url = None;
  }

let parse_args argv =
  let args = ref default_args in
  let rec go = function
    | [] -> Ok !args
    | "--port" :: value :: rest -> (
        match int_of_string_opt value with
        | Some port when port >= 0 && port <= 65535 ->
            args := { !args with port = Some port };
            go rest
        | _ -> Error (Printf.sprintf "invalid value '%s' for '--port'" value))
    | "--server-info" :: value :: rest ->
        args := { !args with server_info = Some value };
        go rest
    | "--http-shutdown" :: rest ->
        args := { !args with http_shutdown = true };
        go rest
    | "--upstream-url" :: value :: rest ->
        args := { !args with upstream_url = value };
        go rest
    | "--dump-dir" :: value :: rest ->
        args := { !args with dump_dir = Some value };
        go rest
    | "--github-oidc" :: rest ->
        args := { !args with github_oidc = true };
        go rest
    | "--oidc-audience" :: value :: rest ->
        args := { !args with oidc_audience = Some value };
        go rest
    | "--identity-provider-id" :: value :: rest ->
        args := { !args with identity_provider_id = Some value };
        go rest
    | "--service-account-id" :: value :: rest ->
        args := { !args with service_account_id = Some value };
        go rest
    | "--github-oidc-request-url" :: value :: rest ->
        args := { !args with github_oidc_request_url = Some value };
        go rest
    | unknown :: _ -> Error (Printf.sprintf "unexpected argument '%s'" unknown)
  in
  match go argv with
  | Error e -> Error e
  | Ok parsed ->
      (* clap requires_all / requires relations *)
      let required_for_github =
        [ ("--oidc-audience", parsed.oidc_audience);
          ("--identity-provider-id", parsed.identity_provider_id);
          ("--service-account-id", parsed.service_account_id);
          ("--github-oidc-request-url", parsed.github_oidc_request_url) ]
      in
      if parsed.github_oidc then
        match
          List.find_opt (fun (_, v) -> v = None) required_for_github
        with
        | Some (name, _) ->
            Error
              (Printf.sprintf
                 "the following required arguments were not provided: %s" name)
        | None -> Ok parsed
      else
        match
          List.find_opt (fun (_, v) -> v <> None) required_for_github
        with
        | Some (name, _) ->
            Error
              (Printf.sprintf "the argument '%s' requires '--github-oidc'" name)
        | None -> Ok parsed

let required_arg value name =
  match value with
  | Some v when String.trim v <> "" -> Ok v
  | _ -> Error (Printf.sprintf "workload identity requires a nonempty %s" name)

(* ---------- read_api_key.rs ---------- *)

let validate_api_key_bytes raw =
  let rec trim_end s =
    if s <> "" && (s.[String.length s - 1] = '\n' || s.[String.length s - 1] = '\r')
    then trim_end (String.sub s 0 (String.length s - 1))
    else s
  in
  let key = trim_end raw in
  if key = "" then
    Error
      "API key must be provided via stdin (e.g. printenv OPENAI_API_KEY | env -u \
       OPENAI_API_KEY codex-responses-api-proxy)"
  else if
    String.for_all
      (fun c ->
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9') || c = '-' || c = '_')
      key
  then Ok key
  else Error "API key may only contain ASCII letters, numbers, '-' or '_'"

let validate_bearer_token raw =
  let token =
    let s =
      if U.ends_with ~suffix:"\n" raw then String.sub raw 0 (String.length raw - 1)
      else raw
    in
    if U.ends_with ~suffix:"\r" s then String.sub s 0 (String.length s - 1) else s
  in
  if
    token = "" || String.length token > max_token_bytes
    || not
         (String.for_all
            (fun c ->
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9')
              || String.contains "-._~+/=" c)
            token)
  then Error "invalid workload identity bearer token"
  else Ok token

(* Read one credential line from a reader, bounded; returns the
   full "Bearer <token>" header value. *)
let read_auth_header_with ~buffer_size ~read_chunk ~validate ~buffer_full_error =
  let capacity = buffer_size - String.length auth_header_prefix in
  let buf = Buffer.create capacity in
  let rec loop () =
    if Buffer.length buf >= capacity then
      if String.contains (Buffer.contents buf) '\n' then finish ()
      else Error buffer_full_error
    else
      match read_chunk (capacity - Buffer.length buf) with
      | Error e -> Error e
      | Ok "" -> finish ()
      | Ok chunk ->
          Buffer.add_string buf chunk;
          if String.contains chunk '\n' then finish () else loop ()
  and finish () =
    let raw = Buffer.contents buf in
    let raw =
      match String.index_opt raw '\n' with
      | Some i -> String.sub raw 0 (i + 1)
      | None -> raw
    in
    match validate raw with
    | Ok token -> Ok (auth_header_prefix ^ token)
    | Error e -> Error e
  in
  loop ()

let stdin_reader max_len =
  let bytes = Bytes.create max_len in
  try
    let read = Unix.read Unix.stdin bytes 0 max_len in
    Ok (Bytes.sub_string bytes 0 read)
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let read_api_key_header_from_stdin () =
  read_auth_header_with ~buffer_size:api_key_buffer_size ~read_chunk:stdin_reader
    ~validate:validate_api_key_bytes
    ~buffer_full_error:
      (Printf.sprintf "API key is too large to fit in the %d-byte buffer"
         api_key_buffer_size)

let read_github_request_auth_with read_chunk =
  let buffer_size = String.length auth_header_prefix + max_token_bytes + 2 in
  match
    read_auth_header_with ~buffer_size
      ~read_chunk:(fun max_len ->
        match read_chunk max_len with
        | Ok s -> Ok s
        | Error _ ->
            Error "could not read GitHub OIDC request credential from stdin")
      ~validate:validate_bearer_token
      ~buffer_full_error:"GitHub OIDC request credential too large"
  with
  | Ok header -> Ok header
  | Error e -> Error e

let read_github_request_auth_from_stdin () =
  read_github_request_auth_with stdin_reader

(* ---------- github_oidc.rs ---------- *)

let github_oidc_request_url_with_audience request_url audience =
  match Codex_http_client.parse_url request_url with
  | None -> Error "invalid GitHub OIDC request URL"
  | Some parsed ->
      if
        parsed.Codex_http_client.scheme <> "https"
        || parsed.Codex_http_client.host = None
        || parsed.Codex_http_client.username <> ""
        || parsed.Codex_http_client.password <> None
        || parsed.Codex_http_client.fragment <> None
      then
        Error "GitHub OIDC request URL must be HTTPS without user info or fragment"
      else
        let pairs =
          match parsed.Codex_http_client.query with
          | Some query ->
              List.filter (fun (k, _) -> k <> "audience") (U.decode_query query)
          | None -> []
        in
        let pairs = pairs @ [ ("audience", audience) ] in
        let base =
          match String.index_opt request_url '?' with
          | Some i -> String.sub request_url 0 i
          | None -> request_url
        in
        Ok (base ^ "?" ^ U.encode_query pairs)

type github_oidc = { request_url : string; request_auth : string }

let github_oidc_from_stdin ~request_url ~audience =
  match github_oidc_request_url_with_audience request_url audience with
  | Error e -> Error e
  | Ok url -> (
      match read_github_request_auth_from_stdin () with
      | Ok request_auth -> Ok { request_url = url; request_auth }
      | Error e -> Error e)

(* Serde struct decode strictness (GithubResponse /
   ExchangeResponse derives): a duplicated known field is a
   decode failure (escaped spelling included, since the JSON
   parser already unescaped keys), unknown fields duplicated
   or not are ignored, and u64 fields read through
   Number::as_u64 ("-0" is zero, fractions/exponents/negatives
   and above-u64 fail).  Treating a duplicate as absent is
   safe here because every known field is required. *)
let strict_get name = function
  | J.Obj fields -> (
      match List.filter (fun (key, _) -> key = name) fields with
      | [ (_, value) ] -> Some value
      | _ -> None)
  | _ -> None

let strict_string name json =
  match strict_get name json with Some (J.Str value) -> Some value | _ -> None

let strict_u64 name json =
  match strict_get name json with Some value -> J.as_u64 value | None -> None

(* read_response (auth.rs): bounded, no error body exposure *)
let read_token_response ~source resp =
  if resp.T.status < 200 || resp.T.status >= 300 then
    Error
      (Printf.sprintf "%s token request rejected (HTTP %d)" source resp.T.status)
  else if String.length resp.T.body > max_response_bytes then
    Error (Printf.sprintf "%s returned an oversized token response" source)
  else
    match J.of_string resp.T.body with
    | Ok j -> Ok j
    | Error _ -> Error (Printf.sprintf "%s returned an invalid token response" source)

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
      | Error e -> Error e
      | Ok j -> (
          match strict_string "value" j with
          | Some value -> Ok value
          | None -> Error "GitHub OIDC returned an invalid token response"))

(* ---------- auth.rs federated exchange ---------- *)

type auth_header = { value : string; rejected : bool ref option }

let invalidate_auth_header header =
  match header.rejected with Some flag -> flag := true | None -> ()

type cached_federated = {
  header : auth_header;
  renew_at : float;
  expires_at : float;
}

type federated_state = {
  provider : string;
  service_account : string;
  (* Auth::Federated state mutex upstream: one exchange at a
     time, waiters share the cached credential or the renewal
     failure instead of each retrying the token endpoints. *)
  lock : Mutex.t;
  mutable cached : cached_federated option;
  mutable renewal_failure : (float * float) option; (* retry_at, delay *)
}

let federated_state_create ~provider ~service_account =
  { provider; service_account; lock = Mutex.create (); cached = None;
    renewal_failure = None }

type auth =
  | Api_key of string
  | Federated of federated_state

(* Debug for Auth upstream: credentials never render, in either
   the compact or the pretty format. *)
let auth_debug ?(pretty = false) = function
  | Api_key _ ->
      if pretty then "ApiKey(\n    \"[REDACTED]\",\n)"
      else "ApiKey(\"[REDACTED]\")"
  | Federated _ ->
      if pretty then "Federated {\n    state: \"[REDACTED]\",\n}"
      else "Federated { state: \"[REDACTED]\" }" 

let validate_federated_upstream upstream =
  if upstream <> openai_responses_url then
    Error "workload identity requires the default OpenAI Responses endpoint"
  else Ok ()

(* bearer_header (auth.rs): exact token bytes, no line-
   terminator stripping (that is only the stdin credential
   validator); empty/oversized/non-alphabet rejected. *)
let bearer_header token =
  if
    token = "" || String.length token > max_token_bytes
    || not
         (String.for_all
            (fun c ->
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9')
              || String.contains "-._~+/=" c)
            token)
  then Error "invalid workload identity bearer token"
  else Ok (auth_header_prefix ^ token)

let federated_exchange ~send ~subject_token state =
  match subject_token () with
  | Error e -> Error e
  | Ok subject ->
      if subject = "" || String.length subject > max_token_bytes then
        Error "workload identity source returned an invalid subject token"
      else
        let request =
          J.obj
            [ ("grant_type", J.str "urn:ietf:params:oauth:grant-type:token-exchange");
              ("subject_token_type", J.str "urn:ietf:params:oauth:token-type:jwt");
              ("subject_token", J.str subject);
              ("identity_provider_id", J.str state.provider);
              ("service_account_id", J.str state.service_account) ]
        in
        let body = J.to_string request in
        if String.length body > max_exchange_request_bytes then
          Error
            (Printf.sprintf
               "OpenAI workload identity exchange request exceeds %d bytes"
               max_exchange_request_bytes)
        else
          let started = Unix.gettimeofday () in
          (match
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
               | Error e -> Error e
               | Ok exchange -> (
                   match
                     ( strict_string "access_token" exchange,
                       strict_string "token_type" exchange,
                       strict_string "issued_token_type" exchange,
                       strict_u64 "expires_in" exchange,
                       strict_u64 "expires_at" exchange )
                   with
                   | ( Some access_token, Some token_type, Some issued,
                       Some expires_in, Some expires_at ) ->
                       if
                         String.lowercase_ascii token_type <> "bearer"
                         || issued
                            <> "urn:ietf:params:oauth:token-type:access_token"
                       then
                         Error
                           "OpenAI returned an unsupported workload identity token type"
                       else if
                         Int64.unsigned_compare expires_in
                           max_federated_token_lifetime_seconds
                         > 0
                       then Error "OpenAI returned an invalid token lifetime"
                       else
                         (match bearer_header access_token with
                          | Error e -> Error e
                          | Ok header_value ->
                              (* UNIX_EPOCH.checked_add(Duration):
                                 an expires_at beyond the system
                                 time range is the expired arm,
                                 never a far-future deadline the
                                 relative TTL then caps. *)
                              if
                                Int64.unsigned_compare expires_at
                                  Int64.max_int
                                > 0
                              then
                                Error
                                  "OpenAI returned an expired workload \
                                   identity token"
                              else
                              let now = Unix.gettimeofday () in
                              let remaining_absolute =
                                Int64.to_float expires_at -. now
                              in
                              let remaining_relative =
                                Int64.to_float expires_in
                                -. (Unix.gettimeofday () -. started)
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
                                    header =
                                      {
                                        value = header_value;
                                        rejected = Some (ref false);
                                      };
                                    renew_at = now +. remaining -. skew;
                                    expires_at = now +. remaining;
                                  })
                   | _ ->
                       Error
                         "OpenAI workload identity returned an invalid token response")))

let auth_header_at ~now ~send ~subject_token = function
  | Api_key value -> Ok { value; rejected = None }
  | Federated state ->
      Mutex.lock state.lock;
      Fun.protect
        ~finally:(fun () -> Mutex.unlock state.lock)
        (fun () ->
          let started = now () in
          let cached_valid =
            match state.cached with
            | Some cached
              when started < cached.renew_at
                   && Unix.gettimeofday () < cached.expires_at
                   && (match cached.header.rejected with
                       | Some flag -> not !flag
                       | None -> true) ->
                Some cached.header
            | _ -> None
          in
          match cached_valid with
          | Some header -> Ok header
          | None -> (
              match state.renewal_failure with
              | Some (retry_at, _) when started < retry_at ->
                  Error
                    "workload identity renewal temporarily unavailable; \
                     retry later"
              | _ ->
                  state.cached <- None;
                  (match federated_exchange ~send ~subject_token state with
                   | Ok cached ->
                       let header = cached.header in
                       state.cached <- Some cached;
                       state.renewal_failure <- None;
                       Ok header
                   | Error e ->
                       let delay =
                         match state.renewal_failure with
                         | Some (_, previous) ->
                             min (previous *. 2.0)
                               max_renewal_backoff_seconds
                         | None -> initial_renewal_backoff_seconds
                       in
                       (* Backoff starts when the failed exchange
                          completes, not when it started. *)
                       state.renewal_failure <- Some (now () +. delay, delay);
                       Error e)))

let auth_header ~send ~subject_token auth =
  auth_header_at ~now:Unix.gettimeofday ~send ~subject_token auth

let auth_redirects_allowed = function Api_key _ -> true | Federated _ -> false

(* ---------- dump.rs ---------- *)

let should_redact_header name =
  let lower = String.lowercase_ascii name in
  lower = "authorization"
  || (let rec contains i =
        i + 6 <= String.length lower
        && (String.sub lower i 6 = "cookie" || contains (i + 1))
      in
      contains 0)

let header_dump_json headers =
  J.arr
    (List.map
       (fun (name, value) ->
         J.obj
           [ ("name", J.str name);
             ( "value",
               J.str (if should_redact_header name then "[REDACTED]" else value) )
           ])
       headers)

let dump_body body =
  match J.of_string body with Ok j -> j | Error _ -> J.str body

type dumper = { dump_dir : string; mutable next_sequence : int }

let dumper_create dump_dir =
  let rec mkdir_p path =
    if path <> "" && path <> "." && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      Unix.mkdir path 0o755
    end
  in
  try
    mkdir_p dump_dir;
    Ok { dump_dir; next_sequence = 1 }
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let write_json_dump path json =
  let oc = open_out_bin path in
  output_string oc (J.to_string_pretty json);
  output_char oc '\n';
  close_out oc

let dump_request dumper ~meth ~url ~headers ~body =
  let sequence = dumper.next_sequence in
  dumper.next_sequence <- sequence + 1;
  let timestamp_ms = int_of_float (Unix.gettimeofday () *. 1000.0) in
  let prefix = Printf.sprintf "%06d-%d" sequence timestamp_ms in
  let request_path =
    Filename.concat dumper.dump_dir (prefix ^ "-request.json")
  in
  let response_path =
    Filename.concat dumper.dump_dir (prefix ^ "-response.json")
  in
  let dump =
    J.obj
      [ ("method", J.str meth);
        ("url", J.str url);
        ("headers", header_dump_json headers);
        ("body", dump_body body) ]
  in
  try
    write_json_dump request_path dump;
    Ok response_path
  with Sys_error msg -> Error msg

let dump_response response_path ~status ~headers ~body =
  let dump =
    J.obj
      [ ("status", J.int status);
        ("headers", header_dump_json headers);
        ("body", dump_body body) ]
  in
  try
    write_json_dump response_path dump;
    Ok ()
  with Sys_error msg -> Error msg

(* ---------- lib.rs forwarding ---------- *)

let upstream_host_header upstream_url =
  match Codex_http_client.parse_url upstream_url with
  | Some parsed -> (
      match (parsed.Codex_http_client.host, parsed.Codex_http_client.port) with
      | Some host, Some port -> Ok (Printf.sprintf "%s:%d" host port)
      | Some host, None -> Ok host
      | None, _ -> Error "upstream URL must include a host")
  | None -> Error "parsing --upstream-url"

let forward_headers incoming ~auth_value ~host_header =
  let forwarded =
    List.filter
      (fun (name, _) ->
        let lower = String.lowercase_ascii name in
        lower <> "authorization" && lower <> "host")
      incoming
  in
  forwarded @ [ ("authorization", auth_value); ("host", host_header) ]

let response_headers_forward headers =
  List.filter
    (fun (name, _) ->
      not
        (List.mem (String.lowercase_ascii name)
           [ "content-length"; "transfer-encoding"; "connection"; "trailer";
             "upgrade" ]))
    headers

type forward_result = {
  status : int;
  headers : (string * string) list;
  body : string;
}

let forward_request ~send ~auth ~subject_token ~upstream_url ~host_header
    ~dumper ~meth ~path ~headers ~body =
  if not (meth = "POST" && path = "/v1/responses") then
    Ok { status = 403; headers = []; body = "" }
  else
    let response_dump_path =
      match dumper with
      | None -> None
      | Some d -> (
          match dump_request d ~meth ~url:path ~headers ~body with
          | Ok path -> Some path
          | Error err ->
              Printf.eprintf "responses-api-proxy failed to dump request: %s\n%!" err;
              None)
    in
    match auth_header ~send ~subject_token auth with
    | Error e ->
        (* caller responds 502, error not exposed *)
        Error e
    | Ok header -> (
        let upstream_headers =
          forward_headers headers ~auth_value:header.value ~host_header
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
        | Error e -> Error (Printf.sprintf "forwarding request to upstream: %s" e)
        | Ok resp ->
            if resp.T.status = 401 then invalidate_auth_header header;
            (match response_dump_path with
             | Some path -> (
                 match
                   dump_response path ~status:resp.T.status
                     ~headers:resp.T.headers ~body:resp.T.body
                 with
                 | Ok () -> ()
                 | Error err ->
                     Printf.eprintf
                       "responses-api-proxy failed to write %s: %s\n%!" path err)
             | None -> ());
            Ok
              {
                status = resp.T.status;
                headers = response_headers_forward resp.T.headers;
                body = resp.T.body;
              })

let write_server_info path port =
  let parent = Filename.dirname path in
  (try
     if parent <> "" && parent <> "." && not (Sys.file_exists parent) then
       Unix.mkdir parent 0o755
   with Unix.Unix_error _ -> ());
  let oc = open_out_bin path in
  output_string oc
    (J.to_string
       (J.obj [ ("port", J.int port); ("pid", J.int (Unix.getpid ())) ]));
  output_char oc '\n';
  close_out oc

(* Loopback HTTP server: one forked child per request, mirroring
   upstream thread-per-request. *)
let run_server ~args ~auth ~subject_token ~send =
  match upstream_host_header args.upstream_url with
  | Error e -> Error e
  | Ok host_header -> (
      let dumper_result =
        match args.dump_dir with
        | None -> Ok None
        | Some dir -> (
            match dumper_create dir with
            | Ok d -> Ok (Some d)
            | Error e -> Error ("creating --dump-dir: " ^ e))
      in
      match dumper_result with
      | Error e -> Error e
      | Ok dumper -> (
          let port = Option.value args.port ~default:0 in
          let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
          Unix.setsockopt sock Unix.SO_REUSEADDR true;
          (try
             Unix.bind sock (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
             Unix.listen sock 128;
             let bound_port =
               match Unix.getsockname sock with
               | Unix.ADDR_INET (_, p) -> p
               | _ -> port
             in
             (match args.server_info with
              | Some path -> write_server_info path bound_port
              | None -> ());
             Printf.eprintf "responses-api-proxy listening on 127.0.0.1:%d\n%!"
               bound_port;
             let rec accept_loop () =
               let client, _ = Unix.accept sock in
               (match Unix.fork () with
                | 0 ->
                    Unix.close sock;
                    (try
                       let ic = Unix.in_channel_of_descr client in
                       let request_line = input_line ic in
                       let parts = String.split_on_char ' ' request_line in
                       let meth, path =
                         match parts with
                         | m :: p :: _ -> (m, p)
                         | _ -> ("", "")
                       in
                       let rec read_headers acc =
                         let line = input_line ic in
                         let line = String.trim line in
                         if line = "" then List.rev acc
                         else
                           match String.index_opt line ':' with
                           | Some i ->
                               read_headers
                                 (( String.trim (String.sub line 0 i),
                                    String.trim
                                      (String.sub line (i + 1)
                                         (String.length line - i - 1)) )
                                 :: acc)
                           | None -> read_headers acc
                       in
                       let headers = read_headers [] in
                       let content_length =
                         match
                           List.find_map
                             (fun (k, v) ->
                               if String.lowercase_ascii k = "content-length"
                               then int_of_string_opt v
                               else None)
                             headers
                         with
                         | Some n -> n
                         | None -> 0
                       in
                       let body =
                         if content_length = 0 then ""
                         else really_input_string ic content_length
                       in
                       let respond status resp_headers resp_body =
                         let oc = Unix.out_channel_of_descr client in
                         Printf.fprintf oc "HTTP/1.1 %d\r\n" status;
                         List.iter
                           (fun (k, v) -> Printf.fprintf oc "%s: %s\r\n" k v)
                           resp_headers;
                         Printf.fprintf oc "content-length: %d\r\n\r\n"
                           (String.length resp_body);
                         output_string oc resp_body;
                         flush oc
                       in
                       if args.http_shutdown && meth = "GET" && path = "/shutdown"
                       then begin
                         respond 200 [] "";
                         Unix.close client;
                         exit 0
                       end;
                       (match
                          forward_request ~send ~auth ~subject_token
                            ~upstream_url:args.upstream_url ~host_header ~dumper
                            ~meth ~path ~headers ~body
                        with
                        | Ok result ->
                            respond result.status result.headers result.body
                        | Error e ->
                            Printf.eprintf "forwarding error: %s\n%!" e;
                            respond 502 [] "");
                       Unix.close client
                     with _ -> (try Unix.close client with Unix.Unix_error _ -> ()));
                    exit 0
                | _pid -> Unix.close client);
               accept_loop ()
             in
             accept_loop ()
           with Unix.Unix_error (e, _, _) ->
             Error
               (Printf.sprintf "failed to bind 127.0.0.1:%d: %s" port
                  (Unix.error_message e)))))

let run_main ~send argv =
  match parse_args argv with
  | Error e -> Error e
  | Ok args -> (
      let auth_result =
        if args.github_oidc then
          match validate_federated_upstream args.upstream_url with
          | Error e -> Error e
          | Ok () -> (
              match
                ( required_arg args.identity_provider_id "--identity-provider-id",
                  required_arg args.service_account_id "--service-account-id",
                  required_arg args.oidc_audience "--oidc-audience",
                  required_arg args.github_oidc_request_url
                    "--github-oidc-request-url" )
              with
              | Ok provider, Ok service_account, Ok audience, Ok request_url -> (
                  match github_oidc_from_stdin ~request_url ~audience with
                  | Error e -> Error e
                  | Ok oidc ->
                      Ok
                        ( Federated
                            (federated_state_create ~provider
                               ~service_account),
                          fun () -> github_subject_token ~send oidc ))
              | Error e, _, _, _ -> Error e
              | _, Error e, _, _ -> Error e
              | _, _, Error e, _ -> Error e
              | _, _, _, Error e -> Error e)
        else
          match read_api_key_header_from_stdin () with
          | Ok header -> Ok (Api_key header, fun () -> Error "no subject token")
          | Error e -> Error e
      in
      match auth_result with
      | Error e -> Error e
      | Ok (auth, subject_token) ->
          (* federated: complete initial exchange before server info *)
          let initial =
            if args.github_oidc then
              match auth_header ~send ~subject_token auth with
              | Ok _ -> Ok ()
              | Error e -> Error e
            else Ok ()
          in
          (match initial with
           | Error e -> Error e
           | Ok () -> run_server ~args ~auth ~subject_token ~send))
