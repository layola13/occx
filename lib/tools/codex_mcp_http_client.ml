(* Live streamable-HTTP MCP client effect (differential fix
   round 3): the transport the registry assembly was missing
   for [mcp_servers.*] url entries (previously a startup
   error, "HTTP MCP transport is not wired").

   Upstream: rmcp-client/src/http_client_adapter.rs
   (post_message_inner / get_stream / delete_session_inner
   status gates and wordings, transcribed in
   Codex_rmcp_http_adapter_body and reused here),
   http_client_redirect.rs (same-origin redirect hops),
   utils.rs build_default_headers (user-agent
   codex-mcp-client/<version>, static + env headers),
   rmcp_client.rs (initialize handshake, tools/list
   pagination, tools/call).  The rmcp StreamableHttpClient
   worker semantics mirrored: POST each JSON-RPC message
   with Accept: text/event-stream, application/json;
   capture Mcp-Session-Id from the initialize response and
   replay it; a JSON body answers directly, an SSE body
   streams server requests/notifications until the response
   with our id; 202/204 is Accepted; 404 with a session is
   session expiry; 401 with WWW-Authenticate is auth
   required; close DELETEs the session (405 tolerated).

   https:// runs over an openssl s_client TLS transport
   (fix round 10); outbound proxy routing (fix round 11)
   resolves the environment route through
   Codex_http_proxy_sqlite_body (scheme-specific env
   order, NO_PROXY reqwest matching), speaks absolute-form
   for http origins and CONNECT tunnels for https origins,
   with Basic proxy authorization from the proxy URL
   userinfo sent only on the wire, never argv or logs.
   OAuth bearer acquisition is likewise not
   performed here: a configured bearer token env var /
   static Authorization header is sent verbatim, and a 401
   challenge surfaces as Auth_required for the caller.

   ococ reuse: copy-style only; Codex_json,
   Codex_mcp_rmcp initialize/decode shapes,
   Codex_rmcp_http_adapter_body decision functions and
   Codex_mcp_dispatch result conversion reused unchanged.
   No credential value is logged or embedded. *)

module Json = Codex_json
module Rmcp = Codex_mcp_rmcp
module Adapter = Codex_rmcp_http_adapter_body
module Dispatch = Codex_mcp_dispatch
module Stdio = Codex_mcp_stdio_client
module Proxy_body = Codex_http_proxy_sqlite_body

type server_config = {
  url : string;
  http_headers : (string * string) list;
  env_http_headers : (string * string) list;
  bearer_token_env_var : string option;
}

let server_config ~url ?(http_headers = []) ?(env_http_headers = [])
    ?bearer_token_env_var () =
  { url; http_headers; env_http_headers; bearer_token_env_var }

type error =
  | Unsupported_scheme of string
  | Invalid_url of string
  | Connect_error of string
  | Handshake_timeout of int
  | Request_timeout of { method_ : string; timeout_secs : int }
  | Transport_closed of string
  | Protocol_error of { code : int; message : string; data : Json.t option }
  | Http_status of { status : int; body : string }
  | Session_expired
  | Auth_required of string
  | Insufficient_scope of { challenge : string; required_scope : string option }
  | Malformed_message of string

let error_to_string = function
  | Unsupported_scheme scheme ->
      Printf.sprintf "unsupported MCP server url scheme: %s" scheme
  | Invalid_url url -> Printf.sprintf "invalid MCP server url: %s" url
  | Connect_error message -> message
  | Handshake_timeout secs -> Rmcp.handshake_timeout_message secs
  | Request_timeout { method_; timeout_secs } ->
      Printf.sprintf "timed out waiting for MCP %s after %ds" method_
        timeout_secs
  | Transport_closed message -> message
  | Protocol_error { code; message; _ } ->
      Printf.sprintf "MCP error %d: %s" code message
  | Http_status { status; body } ->
      (* StreamableHttpClientAdapterError::HttpStatus display *)
      if body = "" then Printf.sprintf "HTTP %d" status
      else Printf.sprintf "HTTP %d: %s" status body
  | Session_expired -> "MCP session expired (HTTP 404)"
  | Auth_required challenge ->
      Printf.sprintf "MCP server requires authentication: %s" challenge
  | Insufficient_scope { required_scope; _ } ->
      Printf.sprintf "MCP server requires additional scope: %s"
        (Option.value required_scope ~default:"")
  | Malformed_message message -> message

(* ---- URL parsing (http only; userinfo/query preserved) ---- *)

type parsed_url = {
  scheme : string;
  host : string;
  port : int;
  path_query : string;
  origin : string;
}

let default_port scheme = if scheme = "https" then 443 else 80

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let parse_url url =
  let scheme_end =
    let rec find i =
      if i + 2 < String.length url && String.sub url i 3 = "://"
      then Some i
      else if i < String.length url then find (i + 1)
      else None
    in
    find 0
  in
  match scheme_end with
  | None -> Error (Invalid_url url)
  | Some i ->
      let scheme = String.lowercase_ascii (String.sub url 0 i) in
      if scheme <> "http" && scheme <> "https" then
        Error (Unsupported_scheme scheme)
      else
        let rest = String.sub url (i + 3) (String.length url - i - 3) in
        let authority, path_query =
          match String.index_opt rest '/' with
          | Some slash ->
              ( String.sub rest 0 slash,
                String.sub rest slash (String.length rest - slash) )
          | None -> (
              match String.index_opt rest '?' with
              | Some q ->
                  ( String.sub rest 0 q,
                    "/" ^ String.sub rest q (String.length rest - q) )
              | None -> (rest, "/"))
        in
        let host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let host, port =
          if starts_with "[" host_port then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 1 (close - 1) in
                let port =
                  if
                    close + 1 < String.length host_port
                    && host_port.[close + 1] = ':'
                  then
                    int_of_string_opt
                      (String.sub host_port (close + 2)
                         (String.length host_port - close - 2))
                  else Some (default_port scheme)
                in
                (host, port)
            | None -> (host_port, None)
          else
            match String.rindex_opt host_port ':' with
            | Some colon ->
                ( String.sub host_port 0 colon,
                  int_of_string_opt
                    (String.sub host_port (colon + 1)
                       (String.length host_port - colon - 1)) )
            | None -> (host_port, Some (default_port scheme))
        in
        (match (host, port) with
         | "", _ | _, None -> Error (Invalid_url url)
         | host, Some port ->
             Ok
               {
                 scheme;
                 host;
                 port;
                 path_query;
                 origin =
                   Printf.sprintf "%s://%s" scheme
                     (if String.contains host ':' then
                        Printf.sprintf "[%s]:%d" host port
                      else Printf.sprintf "%s:%d" host port);
               })

(* Resolve a redirect Location against the current URL,
   same-origin only (http_client_redirect.rs: cross-origin
   hops are refused, credentials never forwarded). *)
let resolve_redirect current location =
  let absolute =
    if starts_with "http://" location || starts_with "https://" location
    then location
    else if starts_with "/" location then current.origin ^ location
    else
      let base_path =
        match String.index_opt current.path_query '?' with
        | Some q -> String.sub current.path_query 0 q
        | None -> current.path_query
      in
      let dir =
        match String.rindex_opt base_path '/' with
        | Some slash -> String.sub base_path 0 (slash + 1)
        | None -> "/"
      in
      current.origin ^ dir ^ location
  in
  match parse_url absolute with
  | Ok parsed when parsed.origin = current.origin -> Ok parsed
  | Ok _ ->
      Error
        (Connect_error
           (Printf.sprintf "refusing cross-origin MCP redirect to %s"
              absolute))
  | Error e -> Error e

(* ---- minimal HTTP/1.1 over a fresh connection per POST ---- *)

type http_response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

let header_value headers name =
  let name = String.lowercase_ascii name in
  List.find_map
    (fun (key, value) ->
      if String.lowercase_ascii key = name then Some value else None)
    headers

let header_values headers name =
  let name = String.lowercase_ascii name in
  List.filter_map
    (fun (key, value) ->
      if String.lowercase_ascii key = name then Some value else None)
    headers

let trim = Adapter.trim

let connect_socket parsed ~deadline =
  let addresses =
    try
      (Unix.gethostbyname parsed.host).Unix.h_addr_list |> Array.to_list
    with Not_found -> []
  in
  match addresses with
  | [] ->
      Error
        (`Failed
          (Connect_error
             (Printf.sprintf "failed to resolve MCP server host %s"
                parsed.host)))
  | address :: _ -> (
      let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.set_nonblock fd;
      let result =
        try
          Unix.connect fd (Unix.ADDR_INET (address, parsed.port));
          Ok ()
        with
        | Unix.Unix_error (Unix.EINPROGRESS, _, _) -> (
            let remaining = deadline -. Unix.gettimeofday () in
            if remaining <= 0.0 then Error `Timeout
            else
              match Unix.select [] [ fd ] [] remaining with
              | _, [ _ ], _ -> (
                  match Unix.getsockopt_error fd with
                  | None -> Ok ()
                  | Some err -> Error (`Failed err))
              | _ -> Error `Timeout)
        | Unix.Unix_error (err, _, _) -> Error (`Failed err)
      in
      match result with
      | Ok () ->
          Unix.clear_nonblock fd;
          Ok fd
      | Error `Timeout ->
          Unix.close fd;
          Error `Timeout
      | Error (`Failed err) ->
          Unix.close fd;
          Error
            (`Failed
              (Connect_error
                 (Printf.sprintf "failed to connect to MCP server %s: %s"
                    parsed.origin (Unix.error_message err)))))


(* ---- transport: plain socket or TLS subprocess ---- *)

type transport = {
  read_fd : Unix.file_descr;
  write_fd : Unix.file_descr;
  close_transport : unit -> unit;
  stderr_text : unit -> string;
  (* set when this transport is a plain-http exchange
     through a proxy: absolute-form request target plus
     Proxy-Authorization header *)
  absolute_form : bool;
  proxy_authorization : string option;
}

let direct_transport read_fd write_fd close_transport stderr_text =
  { read_fd; write_fd; close_transport; stderr_text;
    absolute_form = false; proxy_authorization = None }

let ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it \
   points to a PEM file containing one or more CERTIFICATE \
   blocks, or unset it to use system roots."

(* custom_ca.rs: CODEX_CA_CERTIFICATE takes precedence
   over SSL_CERT_FILE; empty values are unset; the bundle
   is added to system roots; unreadable or certificate-
   free bundles fail before any network traffic with the
   upstream wording. *)
let custom_ca_file () =
  let selected =
    List.find_map
      (fun name ->
        match Sys.getenv_opt name with
        | Some path when path <> "" -> Some (name, path)
        | _ -> None)
      [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE" ]
  in
  match selected with
  | None -> Ok None
  | Some (env_name, path) -> (
      let contents =
        try
          let ic = open_in_bin path in
          let text =
            really_input_string ic (in_channel_length ic)
          in
          close_in ic;
          Ok text
        with Sys_error message -> Error message
      in
      match contents with
      | Error message ->
          Error
            (Connect_error
               (Printf.sprintf
                  "Failed to read CA certificate file %s selected \
                   by %s: %s. %s"
                  path env_name message ca_cert_hint))
      | Ok text ->
          let has_certificate =
            let needle = "-----BEGIN CERTIFICATE-----" in
            let rec go i =
              i + String.length needle <= String.length text
              && (String.sub text i (String.length needle) = needle
                  || go (i + 1))
            in
            go 0
          in
          if has_certificate then Ok (Some path)
          else
            Error
              (Connect_error
                 (Printf.sprintf
                    "Failed to load CA certificates from %s \
                     selected by %s: no CERTIFICATE blocks found. \
                     %s"
                    path env_name ca_cert_hint)))

let is_ip_literal host =
  let ipv4 =
    String.split_on_char '.' host
    |> List.for_all (fun part ->
           part <> ""
           && String.for_all
                (fun c -> c >= '0' && c <= '9')
                part)
  in
  ipv4 || String.contains host ':'

(* https: openssl s_client as the TLS transport.
   Verification is strict: -verify_return_error with
   hostname checking, system roots (-CApath) plus the
   custom CA bundle when configured, SNI for DNS names,
   ALPN http/1.1, TLS 1.2 floor (rustls supports
   1.2/1.3 only) and rustls's cipher suites.  The
   request (which may carry credentials) travels only
   over the child's stdin pipe, never argv or logs;
   stderr is drained for error reporting only. *)
(* [parsed] is the TLS server identity (origin, or the
   proxy itself for an https proxy); [via_unix] redirects
   the TCP endpoint to a local unix socket whose bytes we
   pump through a CONNECT tunnel, so proxy credentials
   never reach openssl argv. *)
let connect_tls ?via_unix parsed =
  match custom_ca_file () with
  | Error error -> Error (`Failed error)
  | Ok ca_file ->
      let args = ref [ "s_client" ] in
      let add arg = args := !args @ [ arg ] in
      (match via_unix with
       | Some path ->
           add "-unix";
           add path
       | None ->
           add "-connect";
           add
             (if String.contains parsed.host ':' then
                Printf.sprintf "[%s]:%d" parsed.host parsed.port
              else Printf.sprintf "%s:%d" parsed.host parsed.port));
      if not (is_ip_literal parsed.host) then begin
        add "-servername";
        add parsed.host
      end;
      (* openssl checks IP SANs only via -verify_ip *)
      if is_ip_literal parsed.host then add "-verify_ip"
      else add "-verify_hostname";
      add parsed.host;
      add "-verify_return_error";
      add "-alpn";
      add "http/1.1";
      add "-min_protocol";
      add "TLSv1.2";
      add "-ciphersuites";
      add
        "TLS_AES_128_GCM_SHA256:TLS_AES_256_GCM_SHA384:\
         TLS_CHACHA20_POLY1305_SHA256";
      add "-cipher";
      add
        "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-\
         SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-\
         AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:\
         ECDHE-RSA-CHACHA20-POLY1305";
      (match ca_file with
       | Some path ->
           add "-CAfile";
           add path
       | None -> ());
      if Sys.file_exists "/etc/ssl/certs" then begin
        add "-CApath";
        add "/etc/ssl/certs"
      end;
      add "-quiet";
      let stdin_r, stdin_w = Unix.pipe () in
      let stdout_r, stdout_w = Unix.pipe () in
      let stderr_r, stderr_w = Unix.pipe () in
      Unix.set_close_on_exec stdin_w;
      Unix.set_close_on_exec stdout_r;
      Unix.set_close_on_exec stderr_r;
      (match Unix.fork () with
       | 0 ->
           (try
              Unix.dup2 stdin_r Unix.stdin;
              Unix.dup2 stdout_w Unix.stdout;
              Unix.dup2 stderr_w Unix.stderr;
              List.iter Unix.close
                [ stdin_r; stdin_w; stdout_r; stdout_w; stderr_r;
                  stderr_w ];
              Unix.execvp "openssl"
                (Array.of_list ("openssl" :: !args))
            with _ -> ());
           Unix._exit 127
       | pid ->
           Unix.close stdin_r;
           Unix.close stdout_w;
           Unix.close stderr_w;
           let stderr_buffer = Buffer.create 1024 in
           let stderr_mutex = Mutex.create () in
           ignore
             (Thread.create
                (fun () ->
                  let chunk = Bytes.create 4096 in
                  let rec drain () =
                    match
                      try
                        Unix.read stderr_r chunk 0
                          (Bytes.length chunk)
                      with _ -> 0
                    with
                    | 0 -> Unix.close stderr_r
                    | read ->
                        Mutex.lock stderr_mutex;
                        if Buffer.length stderr_buffer < 65536 then
                          Buffer.add_subbytes stderr_buffer chunk 0
                            read;
                        Mutex.unlock stderr_mutex;
                        drain ()
                  in
                  drain ())
                ());
           let closed = ref false in
           Ok
             (direct_transport stdout_r stdin_w
                (fun () ->
                  if not !closed then begin
                    closed := true;
                    (try Unix.close stdin_w with _ -> ());
                    (try Unix.close stdout_r with _ -> ());
                    (try Unix.kill pid Sys.sigterm with _ -> ());
                    (try ignore (Unix.waitpid [] pid) with _ -> ())
                  end)
                (fun () ->
                  Mutex.lock stderr_mutex;
                  let text = Buffer.contents stderr_buffer in
                  Mutex.unlock stderr_mutex;
                  text)))

(* ---- outbound proxy (http-client outbound_proxy.rs) ---- *)

type proxy_config = {
  proxy_scheme : string;
  proxy_host : string;
  proxy_port : int;
  proxy_authorization : string option;
}

let percent_decode text =
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if
        text.[i] = '%' && i + 2 < String.length text
        && (match
              int_of_string_opt
                ("0x" ^ String.sub text (i + 1) 2)
            with
            | Some _ -> true
            | None -> false)
      then begin
        Buffer.add_char buf
          (Char.chr
             (int_of_string
                ("0x" ^ String.sub text (i + 1) 2)));
        go (i + 3)
      end
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* reqwest Proxy::all: http/https proxy schemes only in
   this build (no socks feature), so socks and other
   schemes are InvalidProxyConfig for the route class,
   with the upstream wording and no URL echoed.  A
   scheme-less env value is read as http:// (reqwest
   environment parsing). *)
let parse_proxy_url url =
  let invalid =
    Error
      (Connect_error
         (Proxy_body.invalid_proxy_config_message
            Proxy_body.Route_other))
  in
  let url =
    if starts_with "http://" url || starts_with "https://" url
       || String.contains url ':'
         && (let colon = String.index url ':' in
             colon + 2 < String.length url
             && String.sub url colon 3 = "://")
    then url
    else "http://" ^ url
  in
  match String.index_opt url ':' with
  | None -> invalid
  | Some colon ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 colon)
      in
      if scheme <> "http" && scheme <> "https" then invalid
      else
        let rest =
          String.sub url (colon + 3)
            (String.length url - colon - 3)
        in
        let authority =
          let rec go i =
            if i >= String.length rest then rest
            else if
              rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#'
            then String.sub rest 0 i
            else go (i + 1)
          in
          go 0
        in
        let userinfo, host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              ( Some (String.sub authority 0 at),
                String.sub authority (at + 1)
                  (String.length authority - at - 1) )
          | None -> (None, authority)
        in
        let host, port =
          if starts_with "[" host_port then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 1 (close - 1) in
                let port =
                  if
                    close + 1 < String.length host_port
                    && host_port.[close + 1] = ':'
                  then
                    int_of_string_opt
                      (String.sub host_port (close + 2)
                         (String.length host_port - close - 2))
                  else Some (default_port scheme)
                in
                (host, port)
            | None -> (host_port, None)
          else
            match String.rindex_opt host_port ':' with
            | Some colon ->
                ( String.sub host_port 0 colon,
                  int_of_string_opt
                    (String.sub host_port (colon + 1)
                       (String.length host_port - colon - 1)) )
            | None -> (host_port, Some (default_port scheme))
        in
        (match (host, port) with
         | "", _ | _, None -> invalid
         | host, Some port ->
             let proxy_authorization =
               Option.map
                 (fun userinfo ->
                   let user, password =
                     match String.index_opt userinfo ':' with
                     | Some colon ->
                         ( String.sub userinfo 0 colon,
                           String.sub userinfo (colon + 1)
                             (String.length userinfo - colon - 1)
                         )
                     | None -> (userinfo, "")
                   in
                   "Basic "
                   ^ Codex_fs_helper_image_codec_body
                     .base64_encode
                       (percent_decode user ^ ":"
                        ^ percent_decode password))
                 userinfo
             in
             Ok
               { proxy_scheme = scheme;
                 proxy_host = host;
                 proxy_port = port;
                 proxy_authorization })

(* Environment route resolution: scheme-specific variable
   first (upper then lower, empty unset), then ALL_PROXY;
   NO_PROXY reqwest matching bypasses.  On Linux the
   system-proxy decision is unavailable and falls back to
   exactly this env route under either policy. *)
let resolve_proxy parsed =
  let kind =
    if parsed.scheme = "https" then Proxy_body.Env_https
    else Proxy_body.Env_http
  in
  match
    Proxy_body.resolve_env_proxy_route Sys.getenv_opt kind
  with
  | Proxy_body.Route_direct | Proxy_body.Route_transport_default ->
      Ok None
  | Proxy_body.Route_proxy { url; no_proxy } ->
      let bypassed =
        match no_proxy with
        | Some no_proxy ->
            Proxy_body.reqwest_no_proxy_matches no_proxy
              parsed.host
        | None -> false
      in
      if bypassed then Ok None
      else
        (match parse_proxy_url url with
         | Ok proxy -> Ok (Some proxy)
         | Error error -> Error error)

let write_all_raw fd text ~deadline =
  let bytes = Bytes.of_string text in
  let rec go offset =
    if offset >= Bytes.length bytes then Ok ()
    else
      let remaining = deadline -. Unix.gettimeofday () in
      if remaining <= 0.0 then Error `Timeout
      else
        match Unix.select [] [ fd ] [] remaining with
        | _, [], _ -> Error `Timeout
        | _ -> (
            try
              let written =
                Unix.write fd bytes offset
                  (Bytes.length bytes - offset)
              in
              go (offset + written)
            with
            | Unix.Unix_error (Unix.EINTR, _, _) -> go offset
            | Unix.Unix_error (err, _, _) ->
                Error (`Failed (Connect_error (Unix.error_message err))))
  in
  Unix.set_nonblock fd;
  let result = go 0 in
  (try Unix.clear_nonblock fd with _ -> ());
  result

(* CONNECT tunnel establishment over an established proxy
   stream: 2xx opens the tunnel, 407 is proxy
   authentication required, anything else fails with the
   status.  Returns bytes already read past the response
   head (the start of the origin TLS stream). *)
let connect_tunnel base parsed proxy ~deadline =
  let authority =
    if String.contains parsed.host ':' then
      Printf.sprintf "[%s]:%d" parsed.host parsed.port
    else Printf.sprintf "%s:%d" parsed.host parsed.port
  in
  let request =
    let buf = Buffer.create 256 in
    Printf.bprintf buf "CONNECT %s HTTP/1.1\r\n" authority;
    Printf.bprintf buf "host: %s\r\n" authority;
    (match proxy.proxy_authorization with
     | Some authorization ->
         Printf.bprintf buf "proxy-authorization: %s\r\n"
           authorization
     | None -> ());
    Buffer.add_string buf "\r\n";
    Buffer.contents buf
  in
  match write_all_raw base.write_fd request ~deadline with
  | Error e -> Error e
  | Ok () ->
      Unix.set_nonblock base.read_fd;
      let buffer = Buffer.create 1024 in
      let chunk = Bytes.create 4096 in
      let rec read_head () =
        let text = Buffer.contents buffer in
        let rec find i =
          if
            i + 3 < String.length text
            && String.sub text i 4 = "\r\n\r\n"
          then Some (i, 4)
          else if
            i + 1 < String.length text
            && String.sub text i 2 = "\n\n"
          then Some (i, 2)
          else if i < String.length text then find (i + 1)
          else None
        in
        match find 0 with
        | Some (split, sep_len) ->
            Ok
              ( String.sub text 0 split,
                String.sub text (split + sep_len)
                  (String.length text - split - sep_len) )
        | None ->
            if Buffer.length buffer > 65536 then
              Error
                (`Failed
                   (Connect_error
                      "proxy CONNECT response too large"))
            else
              let remaining =
                deadline -. Unix.gettimeofday ()
              in
              if remaining <= 0.0 then Error `Timeout
              else
                match
                  Unix.select [ base.read_fd ] [] [] remaining
                with
                | [], _, _ -> Error `Timeout
                | _ -> (
                    try
                      let read =
                        Unix.read base.read_fd chunk 0
                          (Bytes.length chunk)
                      in
                      if read = 0 then
                        Error
                          (`Failed
                             (Connect_error
                                "proxy closed CONNECT tunnel"))
                      else begin
                        Buffer.add_subbytes buffer chunk 0 read;
                        read_head ()
                      end
                    with
                    | Unix.Unix_error (Unix.EINTR, _, _) ->
                        read_head ()
                    | Unix.Unix_error (Unix.EAGAIN, _, _) ->
                        read_head ()
                    | Unix.Unix_error (err, _, _) ->
                        Error
                          (`Failed
                             (Connect_error
                                (Unix.error_message err))))
      in
      let result = read_head () in
      (try Unix.clear_nonblock base.read_fd with _ -> ());
      (match result with
       | Error e -> Error e
       | Ok (head, leftover) ->
           let status =
             match
               String.split_on_char ' '
                 (trim
                    (match String.split_on_char '\n' head with
                     | first :: _ -> first
                     | [] -> ""))
             with
             | _ :: code :: _ -> int_of_string_opt code
             | _ -> None
           in
           (match status with
            | Some code when code >= 200 && code < 300 ->
                Ok leftover
            | Some 407 ->
                Error
                  (`Failed
                     (Connect_error
                        "proxy authentication required (HTTP \
                         407)"))
            | Some code ->
                Error
                  (`Failed
                     (Connect_error
                        (Printf.sprintf
                           "proxy CONNECT failed with HTTP %d"
                           code)))
            | None ->
                Error
                  (`Failed
                     (Connect_error
                        "malformed proxy CONNECT response"))))

(* Byte pump between the accepted unix socket (openssl's
   endpoint) and the tunnel stream. *)
let start_pump ~accepted ~upstream_read ~upstream_write ~prefix =
  let closed = ref false in
  let copy ~from_fd ~to_fd ~initial =
    (try
       if initial <> "" then
         ignore
           (write_all_raw to_fd initial
              ~deadline:(Unix.gettimeofday () +. 30.0));
       let chunk = Bytes.create 16384 in
       let rec go () =
         match
           (try Unix.read from_fd chunk 0 (Bytes.length chunk)
            with _ -> 0)
         with
         | 0 -> ()
         | read ->
             let rec write_all offset =
               if offset < read then
                 let written =
                   Unix.write to_fd chunk offset (read - offset)
                 in
                 write_all (offset + written)
             in
             write_all 0;
             go ()
       in
       go ()
     with _ -> ());
    (try Unix.shutdown to_fd Unix.SHUTDOWN_SEND with _ -> ())
  in
  ignore
    (Thread.create
       (fun () ->
         copy ~from_fd:accepted ~to_fd:upstream_write
           ~initial:"")
       ());
  ignore
    (Thread.create
       (fun () ->
         copy ~from_fd:upstream_read ~to_fd:accepted
           ~initial:prefix)
       ());
  fun () ->
    if not !closed then begin
      closed := true;
      (try Unix.close accepted with _ -> ())
    end

let connect_transport_direct parsed ~deadline =
  if parsed.scheme = "https" then connect_tls parsed
  else
    match connect_socket parsed ~deadline with
    | Error e -> Error e
    | Ok fd ->
        let closed = ref false in
        Ok
          (direct_transport fd fd
             (fun () ->
               if not !closed then begin
                 closed := true;
                 try Unix.close fd with _ -> ()
               end)
             (fun () -> ""))

let connect_transport parsed ~deadline =
  match resolve_proxy parsed with
  | Error error -> Error (`Failed error)
  | Ok None -> connect_transport_direct parsed ~deadline
  | Ok (Some proxy) -> (
      let proxy_parsed =
        { scheme = proxy.proxy_scheme;
          host = proxy.proxy_host;
          port = proxy.proxy_port;
          path_query = "/";
          origin =
            Printf.sprintf "%s://%s:%d" proxy.proxy_scheme
              proxy.proxy_host proxy.proxy_port }
      in
      (* stream to the proxy itself: TLS when the proxy
         scheme is https, plain socket otherwise *)
      let base_result =
        if proxy.proxy_scheme = "https" then
          connect_tls proxy_parsed
        else
          match connect_socket proxy_parsed ~deadline with
          | Error e -> Error e
          | Ok fd ->
              let closed = ref false in
              Ok
                (direct_transport fd fd
                   (fun () ->
                     if not !closed then begin
                       closed := true;
                       try Unix.close fd with _ -> ()
                     end)
                   (fun () -> ""))
      in
      match base_result with
      | Error e -> Error e
      | Ok base ->
          if parsed.scheme = "http" then
            (* absolute-form over the proxy stream *)
            Ok
              { base with
                absolute_form = true;
                proxy_authorization =
                  proxy.proxy_authorization }
          else
            (* https origin: CONNECT, then origin TLS over
               a unix socket pumped through the tunnel *)
            (match
               connect_tunnel base parsed proxy ~deadline
             with
             | Error e ->
                 base.close_transport ();
                 Error e
             | Ok leftover ->
                 let socket_path =
                   Filename.concat
                     (Filename.get_temp_dir_name ())
                     (Printf.sprintf "occx-mcp-proxy-%d-%d.sock"
                        (Unix.getpid ())
                        (Random.int 1_000_000_000))
                 in
                 let listener =
                   Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0
                 in
                 (try Unix.unlink socket_path with _ -> ());
                 Unix.bind listener
                   (Unix.ADDR_UNIX socket_path);
                 (try Unix.chmod socket_path 0o600 with _ -> ());
                 Unix.listen listener 1;
                 (match
                    connect_tls ~via_unix:socket_path parsed
                  with
                  | Error e ->
                      Unix.close listener;
                      (try Unix.unlink socket_path with _ -> ());
                      base.close_transport ();
                      Error e
                  | Ok origin_tls ->
                      let accepted, _ =
                        Unix.accept listener
                      in
                      Unix.close listener;
                      let close_pump =
                        start_pump ~accepted
                          ~upstream_read:base.read_fd
                          ~upstream_write:base.write_fd
                          ~prefix:leftover
                      in
                      let closed = ref false in
                      Ok
                        { origin_tls with
                          close_transport =
                            (fun () ->
                              if not !closed then begin
                                closed := true;
                                origin_tls.close_transport ();
                                close_pump ();
                                base.close_transport ();
                                (try Unix.unlink socket_path
                                 with _ -> ())
                              end) })))

(* Last meaningful TLS stderr line, for connect errors.
   Never contains request data (openssl diagnostics). *)
let tls_error_detail transport =
  let lines =
    String.split_on_char '
' (transport.stderr_text ())
    |> List.map trim
    |> List.filter (fun line ->
           line <> ""
           && not (starts_with "depth=" line)
           && not (starts_with "verify return:" line))
  in
  match List.rev lines with
  | [] -> "TLS handshake failed"
  | line :: _ -> line

let write_all_fd fd text ~deadline =
  let bytes = Bytes.of_string text in
  let rec go offset =
    if offset >= Bytes.length bytes then Ok ()
    else
      let remaining = deadline -. Unix.gettimeofday () in
      if remaining <= 0.0 then Error `Timeout
      else
        match Unix.select [] [ fd ] [] remaining with
        | _, [], _ -> Error `Timeout
        | _ -> (
            try
              let written =
                Unix.write fd bytes offset (Bytes.length bytes - offset)
              in
              go (offset + written)
            with
            | Unix.Unix_error (Unix.EINTR, _, _) -> go offset
            | Unix.Unix_error (err, _, _) ->
                Error (`Failed (Unix.error_message err)))
  in
  Unix.set_nonblock fd;
  let result = go 0 in
  Unix.clear_nonblock fd;
  result

(* Read until EOF (Connection: close), a Content-Length body
   is complete, or the deadline passes.  Chunked bodies are
   decoded after the read; SSE bodies are read whole because
   our POSTs are request/response (the standalone GET
   stream is not held open). *)
let read_all_fd fd ~deadline =
  Unix.set_nonblock fd;
  let buffer = Buffer.create 8192 in
  let chunk = Bytes.create 8192 in
  let rec go () =
    let remaining = deadline -. Unix.gettimeofday () in
    if remaining <= 0.0 then Error `Timeout
    else
      match Unix.select [ fd ] [] [] remaining with
      | [], _, _ -> Error `Timeout
      | _ -> (
          try
            let read = Unix.read fd chunk 0 (Bytes.length chunk) in
            if read = 0 then Ok (Buffer.contents buffer)
            else begin
              Buffer.add_subbytes buffer chunk 0 read;
              go ()
            end
          with
          | Unix.Unix_error (Unix.EINTR, _, _) -> go ()
          | Unix.Unix_error (Unix.EAGAIN, _, _) -> go ()
          | Unix.Unix_error (err, _, _) ->
              Error (`Failed (Unix.error_message err)))
  in
  let result = go () in
  Unix.clear_nonblock fd;
  result

let decode_chunked body =
  let len = String.length body in
  let out = Buffer.create len in
  let rec go pos =
    if pos >= len then Buffer.contents out
    else
      match String.index_from_opt body pos '\n' with
      | None -> Buffer.contents out
      | Some newline ->
          let size_line = trim (String.sub body pos (newline - pos)) in
          let size_text =
            match String.index_opt size_line ';' with
            | Some semi -> String.sub size_line 0 semi
            | None -> size_line
          in
          (match int_of_string_opt ("0x" ^ trim size_text) with
           | None | Some 0 -> Buffer.contents out
           | Some size ->
               let start = newline + 1 in
               let available = min size (len - start) in
               Buffer.add_string out (String.sub body start available);
               (* skip chunk + trailing CRLF *)
               go (start + size + 2))
  in
  go 0

(* Incremental chunked transfer decoder for the standalone
   GET stream: chunk-size lines, chunk data and the CRLF
   after each chunk may split across arbitrary read
   boundaries (including inside the header/body prefix).
   Feed raw bytes, get decoded body bytes; terminal chunk
   (size 0) latches [finished] and trailers are dropped. *)
type chunked_decoder = {
  mutable pending : string;
  mutable remaining : int option;
  mutable finished : bool;
}

let chunked_decoder_new () =
  { pending = ""; remaining = None; finished = false }

let chunked_decoder_feed decoder text =
  if decoder.finished then ""
  else begin
    decoder.pending <- decoder.pending ^ text;
    let out = Buffer.create 256 in
    let rec go () =
      match decoder.remaining with
      | None -> (
          match String.index_opt decoder.pending '\n' with
          | None -> ()
          | Some newline ->
              let size_line =
                trim (String.sub decoder.pending 0 newline)
              in
              let size_text =
                match String.index_opt size_line ';' with
                | Some semi -> String.sub size_line 0 semi
                | None -> size_line
              in
              decoder.pending <-
                String.sub decoder.pending (newline + 1)
                  (String.length decoder.pending - newline - 1);
              (match int_of_string_opt ("0x" ^ trim size_text) with
               | Some 0 ->
                   decoder.finished <- true;
                   decoder.pending <- ""
               | Some size ->
                   decoder.remaining <- Some size;
                   go ()
               | None ->
                   decoder.finished <- true;
                   decoder.pending <- ""))
      | Some remaining ->
          if remaining = 0 then begin
            (* trailing CRLF (or bare LF) after chunk data *)
            if String.length decoder.pending >= 2 then begin
              let skip =
                if String.sub decoder.pending 0 2 = "\r\n" then 2
                else if decoder.pending.[0] = '\n' then 1
                else 0
              in
              decoder.pending <-
                String.sub decoder.pending skip
                  (String.length decoder.pending - skip);
              decoder.remaining <- None;
              go ()
            end
            else if
              String.length decoder.pending = 1
              && decoder.pending.[0] = '\n'
            then begin
              decoder.pending <- "";
              decoder.remaining <- None
            end
            (* a lone '\r' waits for its '\n' *)
          end
          else begin
            let take =
              min remaining (String.length decoder.pending)
            in
            if take > 0 then begin
              Buffer.add_string out
                (String.sub decoder.pending 0 take);
              decoder.pending <-
                String.sub decoder.pending take
                  (String.length decoder.pending - take);
              decoder.remaining <- Some (remaining - take);
              go ()
            end
          end
    in
    go ();
    Buffer.contents out
  end


let parse_response raw =
  let header_end =
    let rec find i =
      if i + 3 < String.length raw && String.sub raw i 4 = "\r\n\r\n"
      then Some (i, 4)
      else if i + 1 < String.length raw && String.sub raw i 2 = "\n\n"
      then Some (i, 2)
      else if i < String.length raw then find (i + 1)
      else None
    in
    find 0
  in
  match header_end with
  | None -> Error (Malformed_message "malformed HTTP response from MCP server")
  | Some (split, sep_len) ->
      let head = String.sub raw 0 split in
      let body =
        String.sub raw (split + sep_len)
          (String.length raw - split - sep_len)
      in
      let lines = String.split_on_char '\n' head in
      (match lines with
       | [] -> Error (Malformed_message "empty HTTP response from MCP server")
       | status_line :: header_lines ->
           let status =
             match String.split_on_char ' ' (trim status_line) with
             | _ :: code :: _ -> int_of_string_opt code
             | _ -> None
           in
           (match status with
            | None ->
                Error
                  (Malformed_message
                     (Printf.sprintf "malformed HTTP status line: %s"
                        (trim status_line)))
            | Some status ->
                let headers =
                  List.filter_map
                    (fun line ->
                      match String.index_opt line ':' with
                      | Some colon ->
                          Some
                            ( trim (String.sub line 0 colon),
                              trim
                                (String.sub line (colon + 1)
                                   (String.length line - colon - 1)) )
                      | None -> None)
                    header_lines
                in
                let body =
                  match header_value headers "transfer-encoding" with
                  | Some encoding
                    when String.lowercase_ascii encoding = "chunked" ->
                      decode_chunked body
                  | _ -> (
                      match header_value headers "content-length" with
                      | Some length -> (
                          match int_of_string_opt (trim length) with
                          | Some length when length < String.length body ->
                              String.sub body 0 length
                          | _ -> body)
                      | None -> body)
                in
                Ok { status; headers; body }))

(* ---- client ---- *)

type client = {
  config : server_config;
  mutable parsed : parsed_url;
  client_version : string;
  mutable session_id : string option;
  mutable protocol_version : string option;
  mutable next_id : int;
  mutable closed : bool;
  mutable initialize_result : Json.t option;
  on_notification : string -> Json.t -> unit;
  on_server_request :
    string -> Json.t -> Stdio.server_request_outcome;
  mutable get_stream_transport : transport option;
}

let initialize_result client = client.initialize_result
let session_id client = client.session_id
let is_closed client = client.closed

(* build_default_headers: user-agent first, then static
   headers, then env headers (blank env values skipped,
   invalid names/values skipped). *)
let build_default_headers ~client_version config =
  let headers = [ ("user-agent", "codex-mcp-client/" ^ client_version) ] in
  let add headers (name, value) =
    if Adapter.header_name_valid name && Adapter.header_value_valid value
    then
      Adapter.headers_insert
        (List.map
           (fun (n, v) -> { Adapter.header_name = n; header_value = v })
           headers)
        name value
      |> List.map (fun h -> (h.Adapter.header_name, h.Adapter.header_value))
    else headers
  in
  let headers = List.fold_left add headers config.http_headers in
  List.fold_left
    (fun headers (name, env_var) ->
      match Sys.getenv_opt env_var with
      | Some value when trim value <> "" -> add headers (name, value)
      | _ -> headers)
    headers config.env_http_headers

let default_headers client =
  build_default_headers ~client_version:client.client_version client.config

let bearer_token client =
  match client.config.bearer_token_env_var with
  | Some env_var -> (
      match Sys.getenv_opt env_var with
      | Some token when trim token <> "" -> Some token
      | _ -> None)
  | None -> None

let max_redirect_hops = 10

(* One HTTP exchange with same-origin redirect following
   (301/302/303 rewrite POST to GET without body except
   307/308 preserve; MCP posts only follow for GET/DELETE
   and 307/308 in practice, upstream policy mode Legacy). *)
let rec http_exchange client ~method_ ~headers ~body ~deadline ~hops =
  match connect_transport client.parsed ~deadline with
  | Error `Timeout -> Error `Timeout
  | Error (`Failed error) -> Error (`Failed error)
  | Ok transport ->
      let host_header =
        if client.parsed.port = default_port client.parsed.scheme then
          client.parsed.host
        else Printf.sprintf "%s:%d" client.parsed.host client.parsed.port
      in
      let request =
        let buffer = Buffer.create 1024 in
        Printf.bprintf buffer "%s %s HTTP/1.1\r\n" method_
          (if transport.absolute_form then
             client.parsed.origin ^ client.parsed.path_query
           else client.parsed.path_query);
        Printf.bprintf buffer "host: %s\r\n" host_header;
        (match transport.proxy_authorization with
         | Some authorization ->
             Printf.bprintf buffer "proxy-authorization: %s\r\n"
               authorization
         | None -> ());
        List.iter
          (fun (name, value) -> Printf.bprintf buffer "%s: %s\r\n" name value)
          headers;
        (match body with
         | Some body ->
             Printf.bprintf buffer "content-length: %d\r\n"
               (String.length body)
         | None -> ());
        Buffer.add_string buffer "connection: close\r\n\r\n";
        (match body with Some body -> Buffer.add_string buffer body | None -> ());
        Buffer.contents buffer
      in
      let result =
        match write_all_fd transport.write_fd request ~deadline with
        | Error `Timeout -> Error `Timeout
        | Error (`Failed message) -> Error (`Failed (Connect_error message))
        | Ok () -> (
            match read_all_fd transport.read_fd ~deadline with
            | Error `Timeout -> Error `Timeout
            | Error (`Failed message) ->
                Error (`Failed (Connect_error message))
            | Ok raw -> (
                if raw = "" then
                  Error
                    (`Failed
                       (Connect_error (tls_error_detail transport)))
                else
                  match parse_response raw with
                  | Error error -> Error (`Failed error)
                  | Ok response -> Ok response))
      in
      transport.close_transport ();
      (match result with
       | Ok response
         when List.mem response.status [ 301; 302; 303; 307; 308 ]
              && hops < max_redirect_hops -> (
           match header_value response.headers "location" with
           | None -> Ok response
           | Some location -> (
               match resolve_redirect client.parsed location with
               | Error error -> Error (`Failed error)
               | Ok parsed ->
                   client.parsed <- parsed;
                   let method_, body =
                     if response.status = 303 && method_ <> "GET" then
                       ("GET", None)
                     else (method_, body)
                   in
                   http_exchange client ~method_ ~headers ~body ~deadline
                     ~hops:(hops + 1)))
       | other -> other)

(* POST one JSON-RPC message; returns the decoded messages
   carried by the response (JSON single message or SSE
   event data lines), or Accepted for 202/204. *)
type post_result =
  | Post_accepted
  | Post_messages of Rmcp.incoming list

let insufficient_scope_of headers =
  (* www_authenticate.rs: Bearer error="insufficient_scope"
     with an optional scope parameter *)
  List.find_map
    (fun challenge ->
      let lower = String.lowercase_ascii challenge in
      let contains needle =
        let rec go i =
          i + String.length needle <= String.length lower
          && (String.sub lower i (String.length needle) = needle
              || go (i + 1))
        in
        go 0
      in
      if contains "insufficient_scope" then
        let scope =
          (* scope="a b" auth-param, RFC 6750 *)
          let needle = "scope=\"" in
          let rec find i =
            if i + String.length needle > String.length lower then None
            else if String.sub lower i (String.length needle) = needle then
              let start = i + String.length needle in
              match String.index_from_opt challenge start '"' with
              | Some stop -> Some (String.sub challenge start (stop - start))
              | None -> None
            else find (i + 1)
          in
          find 0
        in
        Some (challenge, scope)
      else None)
    (header_values headers "www-authenticate")

let post_message client ~message ~is_reply ~deadline =
  let headers = default_headers client in
  let headers =
    Adapter.headers_insert
      (List.map
         (fun (n, v) -> { Adapter.header_name = n; header_value = v })
         headers)
      "accept" "text/event-stream, application/json"
    |> List.map (fun h -> (h.Adapter.header_name, h.Adapter.header_value))
  in
  let headers = headers @ [ ("content-type", "application/json") ] in
  let headers =
    match bearer_token client with
    | Some token -> headers @ [ ("authorization", "Bearer " ^ token) ]
    | None -> headers
  in
  let headers =
    match client.session_id with
    | Some session -> headers @ [ ("mcp-session-id", session) ]
    | None -> headers
  in
  let headers =
    match client.protocol_version with
    | Some version -> headers @ [ ("mcp-protocol-version", version) ]
    | None -> headers
  in
  match
    http_exchange client ~method_:"POST" ~headers ~body:(Some message)
      ~deadline ~hops:0
  with
  | Error `Timeout -> Error `Timeout
  | Error (`Failed error) -> Error (`Failed error)
  | Ok response -> (
      (match header_value response.headers Adapter.header_session_id with
       | Some session when Adapter.status_is_success response.status ->
           client.session_id <- Some session
       | _ -> ());
      let challenges = header_values response.headers "www-authenticate" in
      match
        Adapter.post_early_outcome ~status:response.status
          ~is_handshake:false
          ~has_session_id:(client.session_id <> None)
          ~www_authenticate_challenges:challenges
          ~insufficient_scope:(insufficient_scope_of response.headers)
          ~message_is_reply:is_reply
      with
      | Some Adapter.Outcome_session_expired ->
          Error (`Failed Session_expired)
      | Some (Adapter.Outcome_auth_required challenge) ->
          Error (`Failed (Auth_required challenge))
      | Some (Adapter.Outcome_insufficient_scope { challenge; required_scope })
        ->
          Error (`Failed (Insufficient_scope { challenge; required_scope }))
      | Some Adapter.Outcome_accepted -> Ok Post_accepted
      | Some (Adapter.Outcome_reply_acknowledgement_error status) ->
          Error
            (`Failed
              (Malformed_message (Adapter.reply_acknowledgement_wording status)))
      | _ ->
          if not (Adapter.status_is_success response.status) then
            (* correlated RPC error body still answers the call *)
            match Adapter.classify_http_rejection ~status:response.status
                    response.body with
            | Adapter.Rejection_rpc_error _ ->
                Ok (Post_messages [ Rmcp.decode_line response.body ])
            | _ ->
                Error
                  (`Failed
                    (Http_status
                       {
                         status = response.status;
                         body = Adapter.body_preview response.body;
                       }))
          else
            let content_type = header_value response.headers "content-type" in
            (match
               Adapter.success_dispatch ~content_type ~task_request:false
                 ~body_preview_text:response.body
             with
             | Adapter.Dispatch_json ->
                 if trim response.body = "" then Ok Post_accepted
                 else Ok (Post_messages [ Rmcp.decode_line response.body ])
             | Adapter.Dispatch_sse ->
                 let messages =
                   let data_lines = ref [] in
                   let events = ref [] in
                   let flush () =
                     if !data_lines <> [] then begin
                       events :=
                         Rmcp.decode_line
                           (String.concat "\n" (List.rev !data_lines))
                         :: !events;
                       data_lines := []
                     end
                   in
                   List.iter
                     (fun line ->
                       let line = trim line in
                       if line = "" then flush ()
                       else if starts_with "data:" line then
                         data_lines :=
                           trim
                             (String.sub line 5 (String.length line - 5))
                           :: !data_lines)
                     (String.split_on_char '\n' response.body);
                   flush ();
                   List.rev !events
                 in
                 if messages = [] then
                   Error (`Failed (Malformed_message Adapter.empty_sse_stream_wording))
                 else Ok (Post_messages messages)
             | Adapter.Dispatch_unexpected detail ->
                 Error
                   (`Failed
                     (Malformed_message
                        (Printf.sprintf "unexpected MCP HTTP content type: %s"
                           (Option.value detail
                              ~default:"missing-content-type"))))))

let respond_to_server_request client id outcome ~deadline =
  let message =
    match outcome with
    | Stdio.Server_request_result result ->
        Json.to_string
          (Json.Object
             [
               ("jsonrpc", Json.String "2.0");
               ("id", Rmcp.request_id_to_json id);
               ("result", result);
             ])
    | Stdio.Server_request_error { code; message } ->
        Json.to_string
          (Json.Object
            [
              ("jsonrpc", Json.String "2.0");
              ("id", Rmcp.request_id_to_json id);
              ( "error",
                Json.Object
                  [
                    ("code", Json.Int code);
                    ("message", Json.String message);
                  ] );
            ])
  in
  ignore (post_message client ~message ~is_reply:true ~deadline)

let request client ~method_ ~params ~timeout_secs =
  if client.closed then Error (Transport_closed "MCP client is closed")
  else begin
    client.next_id <- client.next_id + 1;
    let id = Rmcp.Id_number client.next_id in
    let message =
      Json.to_string
        (Json.Object
           [
             ("jsonrpc", Json.String "2.0");
             ("id", Rmcp.request_id_to_json id);
             ("method", Json.String method_);
             ( "params",
               Rmcp.with_progress_meta ~method_ ~id params );
           ])
    in
    let deadline = Unix.gettimeofday () +. float_of_int timeout_secs in
    match post_message client ~message ~is_reply:false ~deadline with
    | Error `Timeout -> Error (Request_timeout { method_; timeout_secs })
    | Error (`Failed error) -> Error error
    | Ok Post_accepted ->
        Error
          (Malformed_message
             (Printf.sprintf "MCP %s was accepted without a response" method_))
    | Ok (Post_messages messages) ->
        let rec go = function
          | [] ->
              Error
                (Malformed_message
                   (Printf.sprintf
                      "MCP %s response stream ended without a response"
                      method_))
          | Rmcp.Response_result { id = response_id; result } :: _
            when response_id = id ->
              Ok result
          | Rmcp.Response_error { id = Some response_id; code; message; data }
            :: _
            when response_id = id ->
              Error (Protocol_error { code; message; data })
          | Rmcp.Server_request { id = request_id; method_; params } :: rest ->
              let outcome =
                try client.on_server_request method_ params
                with _ ->
                  Stdio.Server_request_error
                    { code = -32603; message = "Internal error" }
              in
              respond_to_server_request client request_id outcome ~deadline;
              go rest
          | Rmcp.Server_notification { method_; params } :: rest ->
              (try client.on_notification method_ params with _ -> ());
              go rest
          | Rmcp.Response_result _ :: rest | Rmcp.Response_error _ :: rest ->
              go rest
          | Rmcp.Malformed message :: _ -> Error (Malformed_message message)
        in
        go messages
  end

let notify client ~method_ ~params =
  if client.closed then Error (Transport_closed "MCP client is closed")
  else
    let message =
      Json.to_string
        (Json.Object
           [
             ("jsonrpc", Json.String "2.0");
             ("method", Json.String method_);
             ("params", params);
           ])
    in
    let deadline = Unix.gettimeofday () +. 30.0 in
    match post_message client ~message ~is_reply:false ~deadline with
    | Error `Timeout -> Error (Request_timeout { method_; timeout_secs = 30 })
    | Error (`Failed error) -> Error error
    | Ok _ -> Ok ()

let list_tools client ?(timeout_secs = Rmcp.default_tool_timeout_secs) () =
  let rec go cursor acc =
    let params =
      match cursor with
      | None -> Json.Object []
      | Some cursor -> Json.Object [ ("cursor", Json.String cursor) ]
    in
    match request client ~method_:"tools/list" ~params ~timeout_secs with
    | Error e -> Error e
    | Ok result ->
        let tools =
          match Json.member "tools" result with
          | Some (Json.Array items) -> items
          | _ -> []
        in
        (match Json.member "nextCursor" result with
         | Some (Json.String next) when next <> "" -> go (Some next) (acc @ tools)
         | _ -> Ok (acc @ tools))
  in
  go None []

let call_tool client ~name ~arguments ?meta
    ?(timeout_secs = Rmcp.default_tool_timeout_secs) () =
  let params =
    Json.Object
      ((match meta with
        | Some meta -> [ ("_meta", meta) ]
        | None -> [])
       @ [ ("name", Json.String name); ("arguments", arguments) ])
  in
  match request client ~method_:"tools/call" ~params ~timeout_secs with
  | Error e -> Error e
  | Ok result -> Ok (Dispatch.call_tool_result_of_json result)

let ping client ?(timeout_secs = Rmcp.default_tool_timeout_secs) () =
  match request client ~method_:"ping" ~params:(Json.Object []) ~timeout_secs with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* delete_session_inner: DELETE with the session id; 405 is
   success, other non-success is "DELETE returned HTTP n"
   (best-effort at close: failures are swallowed). *)
let delete_session client =
  match client.session_id with
  | None -> Ok ()
  | Some session ->
      let headers = default_headers client in
      let headers =
        match bearer_token client with
        | Some token -> headers @ [ ("authorization", "Bearer " ^ token) ]
        | None -> headers
      in
      let headers = headers @ [ ("mcp-session-id", session) ] in
      let deadline = Unix.gettimeofday () +. 5.0 in
      (match
         http_exchange client ~method_:"DELETE" ~headers ~body:None ~deadline
           ~hops:0
       with
       | Ok response ->
           if response.status = 405 || Adapter.status_is_success response.status
           then Ok ()
           else
             Error
               (Http_status
                  {
                    status = response.status;
                    body =
                      Printf.sprintf "DELETE returned HTTP %d" response.status;
                  })
       | Error `Timeout -> Error (Request_timeout { method_ = "DELETE"; timeout_secs = 5 })
       | Error (`Failed error) -> Error error)

let terminate client =
  if not client.closed then begin
    client.closed <- true;
    (match client.get_stream_transport with
     | Some transport ->
         client.get_stream_transport <- None;
         transport.close_transport ()
     | None -> ());
    ignore (delete_session client)
  end

(* get_stream (http_client_adapter.rs): the rmcp worker
   opens the standalone SSE GET stream after initialize;
   405 (server offers no stream) is tolerated.  Pass5:
   held open on a reader thread dispatching server
   notifications/requests (replies POSTed back), instead
   of the previous bounded probe-and-close. *)
let dispatch_stream_message client data =
  match Rmcp.decode_line data with
  | Rmcp.Server_notification { method_; params } ->
      (try client.on_notification method_ params with _ -> ())
  | Rmcp.Server_request { id; method_; params } ->
      let outcome =
        try client.on_server_request method_ params
        with _ ->
          Stdio.Server_request_error
            { code = -32603; message = "Internal error" }
      in
      respond_to_server_request client id outcome
        ~deadline:(Unix.gettimeofday () +. 30.0)
  | _ -> ()

let get_stream_thread client fd =
  let header_buffer = ref "" in
  let sse_buffer = ref "" in
  let chunk = Bytes.create 8192 in
  let headers_done = ref false in
  let decoder = ref None in
  let sse_data = ref [] in
  let feed_sse text =
    sse_buffer := !sse_buffer ^ text;
    let rec lines () =
      match String.index_opt !sse_buffer '\n' with
      | None -> ()
      | Some newline ->
          let line = String.sub !sse_buffer 0 newline in
          sse_buffer :=
            String.sub !sse_buffer (newline + 1)
              (String.length !sse_buffer - newline - 1);
          let line =
            if String.length line > 0
               && line.[String.length line - 1] = '\r'
            then String.sub line 0 (String.length line - 1)
            else line
          in
          if line = "" then begin
            if !sse_data <> [] then
              dispatch_stream_message client
                (String.concat "\n" (List.rev !sse_data));
            sse_data := []
          end
          else if starts_with "data:" line then begin
            let data =
              String.sub line 5 (String.length line - 5)
            in
            let data =
              if String.length data > 0 && data.[0] = ' ' then
                String.sub data 1 (String.length data - 1)
              else data
            in
            sse_data := data :: !sse_data
          end;
          lines ()
    in
    lines ()
  in
  let feed_body text =
    match !decoder with
    | None -> feed_sse text
    | Some decoder -> feed_sse (chunked_decoder_feed decoder text)
  in
  (* Split head from body at the first blank line without
     decoding any body prefix: bytes after the separator go
     through the same incremental decoder as later reads, so
     a chunk split across the header/body boundary (or any
     read boundary) is reassembled exactly. *)
  let split_head raw =
    let rec find i =
      if i + 3 < String.length raw && String.sub raw i 4 = "\r\n\r\n"
      then Some (i, 4)
      else if i + 1 < String.length raw && String.sub raw i 2 = "\n\n"
      then Some (i, 2)
      else if i < String.length raw then find (i + 1)
      else None
    in
    match find 0 with
    | None -> None
    | Some (split, sep_len) ->
        Some
          ( String.sub raw 0 (split + sep_len),
            String.sub raw (split + sep_len)
              (String.length raw - split - sep_len) )
  in
  let rec read_loop () =
    if client.closed then ()
    else
      match
        (try Unix.read fd chunk 0 (Bytes.length chunk)
         with Unix.Unix_error _ -> 0)
      with
      | 0 -> ()
      | read ->
          let text = Bytes.sub_string chunk 0 read in
          if not !headers_done then begin
            header_buffer := !header_buffer ^ text;
            match split_head !header_buffer with
            | None ->
                if String.length !header_buffer > 65536 then ()
                else read_loop ()
            | Some (head, body_prefix) -> (
                match parse_response head with
                | Ok response ->
                    headers_done := true;
                    header_buffer := "";
                    if response.status = 405
                       || not (Adapter.status_is_success response.status)
                    then ()
                    else begin
                      decoder :=
                        (match
                           header_value response.headers
                             "transfer-encoding"
                         with
                         | Some encoding
                           when String.lowercase_ascii encoding
                                = "chunked" ->
                             Some (chunked_decoder_new ())
                         | _ -> None);
                      feed_body body_prefix;
                      read_loop ()
                    end
                | Error _ -> ())
          end
          else begin
            feed_body text;
            read_loop ()
          end
  in
  read_loop ()

let get_stream_probe client =
  let headers = default_headers client in
  let headers = headers @ [ ("accept", "text/event-stream") ] in
  let headers =
    match bearer_token client with
    | Some token -> headers @ [ ("authorization", "Bearer " ^ token) ]
    | None -> headers
  in
  let headers =
    match client.session_id with
    | Some session -> headers @ [ ("mcp-session-id", session) ]
    | None -> headers
  in
  let headers =
    match client.protocol_version with
    | Some version -> headers @ [ ("mcp-protocol-version", version) ]
    | None -> headers
  in
  let deadline = Unix.gettimeofday () +. 5.0 in
  match connect_transport client.parsed ~deadline with
  | Error _ -> ()
  | Ok transport ->
      let host_header =
        if client.parsed.port = default_port client.parsed.scheme then
          client.parsed.host
        else Printf.sprintf "%s:%d" client.parsed.host client.parsed.port
      in
      let request =
        let buffer = Buffer.create 512 in
        Printf.bprintf buffer "GET %s HTTP/1.1\r\n"
          (if transport.absolute_form then
             client.parsed.origin ^ client.parsed.path_query
           else client.parsed.path_query);
        Printf.bprintf buffer "host: %s\r\n" host_header;
        (match transport.proxy_authorization with
         | Some authorization ->
             Printf.bprintf buffer "proxy-authorization: %s\r\n"
               authorization
         | None -> ());
        List.iter
          (fun (name, value) -> Printf.bprintf buffer "%s: %s\r\n" name value)
          headers;
        Buffer.add_string buffer "connection: close\r\n\r\n";
        Buffer.contents buffer
      in
      (match write_all_fd transport.write_fd request ~deadline with
       | Ok () ->
           client.get_stream_transport <- Some transport;
           ignore
             (Thread.create
                (fun () -> get_stream_thread client transport.read_fd)
                ())
       | Error _ -> transport.close_transport ())

let connect ?(startup_timeout_secs = Rmcp.default_startup_timeout_secs)
    ?(client_version = "0.164.0-alpha.9")
    ?(on_notification = fun _ _ -> ())
    ?(on_server_request =
      fun _ _ ->
        Stdio.Server_request_error { code = -32601; message = "Method not found" })
    config =
  match parse_url config.url with
  | Error error -> Error error
  | Ok parsed ->
      let client =
        {
          config;
          parsed;
          client_version;
          session_id = None;
          protocol_version = None;
          next_id = -1; (* rmcp worker ids start at 0 *)
          closed = false;
          initialize_result = None;
          on_notification;
          on_server_request;
          get_stream_transport = None;
        }
      in
      let params =
        Rmcp.initialize_params ~client_name:"codex-mcp-client" ~client_version ()
      in
      (match
         request client ~method_:"initialize" ~params
           ~timeout_secs:startup_timeout_secs
       with
       | Error (Request_timeout _) -> Error (Handshake_timeout startup_timeout_secs)
       | Error error -> Error error
       | Ok result ->
           client.initialize_result <- Some result;
           client.protocol_version <-
             (match Json.member "protocolVersion" result with
              | Some (Json.String version) -> Some version
              | _ -> Some Rmcp.mcp_protocol_version);
           (* rmcp sends notifications/initialized without params *)
           (match
              post_message client
                ~message:(Json.to_string Rmcp.initialized_notification)
                ~is_reply:false
                ~deadline:(Unix.gettimeofday () +. 30.0)
            with
            | Ok _ ->
                get_stream_probe client;
                Ok client
            | Error `Timeout ->
                terminate client;
                Error (Handshake_timeout startup_timeout_secs)
            | Error (`Failed error) ->
                terminate client;
                Error error))
