(* ReqwestTransport / HttpClient / HttpClientBuilder execution
   bodies (http-client/src/{transport,client,client_builder,
   request,error}.rs), driven over an injected byte-connection
   (the socket/TLS layer stays with the caller, exactly as
   reqwest/hyper sit under the upstream bodies).  Everything
   above the byte stream is transcribed here: request-body
   preparation and trace logging, default headers, redirect
   following for direct clients, the route-aware pool hop
   exchange, HTTP/1.1 framing (content-length / chunked /
   until-close), connection reuse (a request Connection: close
   is never pooled, even when the server answers keep-alive),
   bounded response bodies (declared length is only an early
   check; observed bytes count, including error bodies),
   stream-open deadlines, permit revocation mid-stream, and
   reqwest text() charset decoding for streamed error bodies.

   Classification decisions reuse Codex_config_http_transport_
   decisions; header/draft/policy bodies reuse the pool module
   (which includes the surface).  ococ has no equivalent
   transport execution body to reuse. *)

module P = Codex_config_route_aware_client_pool
module Body = P.Body
module Live = P.Live
module CB = Body.I
module Cloud = Codex_config_cloud_bundle_delivery
module Zstd = Codex_config_zstd_frame_codec

type log_sink = string -> unit

let no_log _ = ()

(* ---------- byte connection (injected socket/TLS) ---------- *)

type conn_error = Conn_timeout | Conn_failed of string

type byte_conn = {
  bc_id : int;
  (* Read up to [max_bytes]; "" is EOF.  [timeout_ms] bounds
     this single read; expiry is Conn_timeout, not EOF. *)
  bc_read : timeout_ms:int option -> max_bytes:int -> (string, conn_error) result;
  bc_write : string -> (unit, string) result;
  bc_close : unit -> unit;
}

(* Connect to host:port (TLS, when the scheme needs it, is the
   injected layer's job); the error string is the io Display. *)
type connect_fn =
  host:string -> port:int -> timeout_ms:int option -> (byte_conn, string) result

type reader = {
  r_conn : byte_conn;
  mutable r_buffer : string;
  mutable r_eof : bool;
  (* Partial line retained across slice-timeout reads, so a
     blocked pull never loses bytes it already consumed. *)
  mutable r_line_partial : string;
}

let reader_new conn =
  { r_conn = conn; r_buffer = ""; r_eof = false; r_line_partial = "" }

let reader_fill reader ~timeout_ms =
  if reader.r_buffer <> "" then Ok true
  else if reader.r_eof then Ok false
  else
    match reader.r_conn.bc_read ~timeout_ms ~max_bytes:65536 with
    | Error _ as e -> e
    | Ok "" ->
        reader.r_eof <- true;
        Ok false
    | Ok data ->
        reader.r_buffer <- data;
        Ok true

let reader_read_upto reader ~timeout_ms max_bytes =
  match reader_fill reader ~timeout_ms with
  | Error _ as e -> e
  | Ok false -> Ok ""
  | Ok true ->
      let n = min max_bytes (String.length reader.r_buffer) in
      let chunk = String.sub reader.r_buffer 0 n in
      reader.r_buffer <-
        String.sub reader.r_buffer n (String.length reader.r_buffer - n);
      Ok chunk

(* One CRLF-terminated line without the CRLF; Ok None is a
   clean EOF before any byte of the line. *)
let reader_read_line reader ~timeout_ms =
  let acc = Buffer.create 128 in
  Buffer.add_string acc reader.r_line_partial;
  reader.r_line_partial <- "";
  let rec go () =
    match String.index_opt reader.r_buffer '\n' with
    | Some i ->
        let line = String.sub reader.r_buffer 0 i in
        reader.r_buffer <-
          String.sub reader.r_buffer (i + 1)
            (String.length reader.r_buffer - i - 1);
        Buffer.add_string acc line;
        let line = Buffer.contents acc in
        let line =
          if P.ends_with line "\r" then
            String.sub line 0 (String.length line - 1)
          else line
        in
        Ok (Some line)
    | None -> (
        Buffer.add_string acc reader.r_buffer;
        reader.r_buffer <- "";
        match reader_fill reader ~timeout_ms with
        | Error _ as e -> e
        | Ok true -> go ()
        | Ok false ->
            if Buffer.length acc = 0 then Ok None
            else Error (Conn_failed "connection closed before message completed"))
  in
  go ()

(* ---------- response stream over HTTP/1.1 framing ---------- *)

type response_stream = {
  rs_status : int;
  rs_headers : Body.header_map;
  rs_version : string;
  rs_content_length : int option;
  (* Pull one body piece; Ok None is the end of the body.
     Errors are already TransportError-classified and never
     carry the request URL. *)
  rs_pull : timeout_ms:int option -> (string option, CB.transport_error) result;
  rs_close : unit -> unit;
}

let network_error message = CB.Transport_network message

let framing_stream ~reader ~head ~request_connection_close ~return_to_pool
    ~close_conn =
  let framing = head.P.hr_body_framing in
  let remaining =
    ref (match framing with `Length n -> n | _ -> 0)
  in
  let chunk_remaining = ref 0 in
  let chunk_crlf_pending = ref false in
  let done_ = ref false in
  let finish () =
    if not !done_ then begin
      done_ := true;
      let reusable =
        head.P.hr_keep_alive && not request_connection_close
        && framing <> `Until_close && reader.r_buffer = ""
        && not reader.r_eof
      in
      if reusable then return_to_pool reader else close_conn ()
    end;
    Ok None
  in
  let fail error =
    if not !done_ then begin
      done_ := true;
      close_conn ()
    end;
    Error error
  in
  (* A slice timeout is not a stream failure: the caller
     re-checks revocation/deadline and pulls again, so the
     framing state (including any partial line) survives. *)
  let conn_fail = function
    | Conn_timeout -> Error CB.Transport_timeout
    | Conn_failed message -> fail (network_error message)
  in
  let rec pull ~timeout_ms =
    if !done_ then Ok None
    else
      match framing with
      | `No_body -> finish ()
      | `Length _ ->
          if !remaining <= 0 then finish ()
          else (
            match
              reader_read_upto reader ~timeout_ms (min !remaining 65536)
            with
            | Error e -> conn_fail e
            | Ok "" ->
                fail
                  (network_error
                     "connection closed before message completed")
            | Ok chunk ->
                remaining := !remaining - String.length chunk;
                Ok (Some chunk))
      | `Until_close -> (
          match reader_read_upto reader ~timeout_ms 65536 with
          | Error e -> conn_fail e
          | Ok "" -> finish ()
          | Ok chunk -> Ok (Some chunk))
      | `Chunked ->
          if !chunk_remaining > 0 then (
            match
              reader_read_upto reader ~timeout_ms
                (min !chunk_remaining 65536)
            with
            | Error e -> conn_fail e
            | Ok "" ->
                fail
                  (network_error
                     "connection closed before message completed")
            | Ok chunk ->
                chunk_remaining :=
                  !chunk_remaining - String.length chunk;
                if !chunk_remaining = 0 then
                  (* The CRLF after the chunk data is consumed
                     by the next pull, so a complete chunk is
                     yielded even if the peer then stalls. *)
                  chunk_crlf_pending := true;
                Ok (Some chunk))
          else if !chunk_crlf_pending then (
            match reader_read_line reader ~timeout_ms with
            | Error e -> conn_fail e
            | Ok (Some "") ->
                chunk_crlf_pending := false;
                pull ~timeout_ms
            | Ok _ -> fail (network_error "invalid chunked response body"))
          else (
            match reader_read_line reader ~timeout_ms with
            | Error e -> conn_fail e
            | Ok None ->
                fail
                  (network_error
                     "connection closed before message completed")
            | Ok (Some size_line) ->
                let size_text =
                  match String.index_opt size_line ';' with
                  | Some i -> P.trim (String.sub size_line 0 i)
                  | None -> P.trim size_line
                in
                (match int_of_string_opt ("0x" ^ size_text) with
                 | None ->
                     fail (network_error "invalid chunk size in response body")
                 | Some 0 ->
                     let rec trailers () =
                       match reader_read_line reader ~timeout_ms with
                       | Error e -> conn_fail e
                       | Ok (Some "") -> finish ()
                       | Ok (Some _) -> trailers ()
                       | Ok None ->
                           fail
                             (network_error
                                "connection closed before message completed")
                     in
                     trailers ()
                 | Some size ->
                     chunk_remaining := size;
                     pull ~timeout_ms))
  in
  let headers =
    List.map
      (fun e -> (e.P.he_name, e.P.he_value.P.hv_bytes))
      head.P.hr_headers
  in
  { rs_status = head.P.hr_status;
    rs_headers = headers;
    rs_version = head.P.hr_version;
    rs_content_length =
      (match framing with `Length n -> Some n | _ -> None);
    rs_pull = pull;
    rs_close =
      (fun () ->
        if not !done_ then begin
          done_ := true;
          close_conn ()
        end) }

(* ---------- HTTP/1.1 client (direct sender + pool) ---------- *)

type http1_client = {
  h1_connect : connect_fn;
  h1_pool : (string * reader) list ref;
}

let http1_client_new connect = { h1_connect = connect; h1_pool = ref [] }

type hop_error = {
  hop_fact : Body.http_error_fact;
  hop_status : int option;
}

let hop_error ~url ~is_connect ~is_timeout ~status message =
  { hop_fact =
      { Body.he_policy = None;
        Body.he_is_connect = is_connect;
        Body.he_is_timeout = is_timeout;
        Body.he_display =
          Printf.sprintf "error sending request for url (%s): %s" url message;
        Body.he_url = Some url };
    hop_status = status }

let request_connection_close headers =
  match P.hm_text headers "connection" with
  | Some value ->
      List.exists
        (fun token -> P.trim (P.lower token) = "close")
        (P.split_on_char ',' value)
  | None -> false

(* One HTTP/1.1 exchange (no redirect following): serialize,
   read the head (skipping interim 1xx), and hand back the
   framed body stream.  [route] selects direct origin-form
   vs plain-HTTP proxy absolute-form; an https proxy tunnel
   (CONNECT) is the injected layer's job and is reported as
   a connect failure here rather than silently downgraded. *)
let http1_exchange client ~route ~timeout_ms (request : P.built_request) =
  let url = request.P.br_url in
  match P.parse_url_facts url with
  | None ->
      Error
        (hop_error ~url ~is_connect:false ~is_timeout:false ~status:None
           "builder error: invalid URL")
  | Some facts -> (
      let via_proxy, target_host, target_port, tunnel =
        match route with
        | Live.Proxy { url = proxy_url; no_proxy }
          when not
                 (match (no_proxy, Live.request_origin_parse url) with
                  | Some entries, Some origin ->
                      Live.no_proxy_matches_origin entries origin
                  | _ -> false) -> (
            match P.parse_url_facts proxy_url with
            | Some proxy ->
                ( true,
                  Option.value proxy.P.uf_host ~default:"",
                  Option.value (P.url_port_or_known_default proxy)
                    ~default:80,
                  facts.P.uf_scheme = "https" || facts.P.uf_scheme = "wss" )
            | None -> (false, "", 0, false))
        | _ ->
            ( false,
              Option.value facts.P.uf_host ~default:"",
              Option.value (P.url_port_or_known_default facts) ~default:80,
              false )
      in
      if target_host = "" then
        Error
          (hop_error ~url ~is_connect:false ~is_timeout:false ~status:None
             "builder error: URL has no host")
      else if tunnel then
        Error
          (hop_error ~url ~is_connect:true ~is_timeout:false ~status:None
             "proxy CONNECT tunnel is not available in this transport")
      else
        let pool_key =
          Printf.sprintf "%s://%s:%d" facts.P.uf_scheme target_host
            target_port
        in
        let pooled =
          match List.assoc_opt pool_key !(client.h1_pool) with
          | Some reader ->
              client.h1_pool :=
                List.filter
                  (fun (key, r) -> not (key = pool_key && r == reader))
                  !(client.h1_pool);
              Some reader
          | None -> None
        in
        let reader_result =
          match pooled with
          | Some reader -> Ok reader
          | None -> (
              match
                client.h1_connect ~host:target_host ~port:target_port
                  ~timeout_ms
              with
              | Ok conn -> Ok (reader_new conn)
              | Error message ->
                  Error
                    (hop_error ~url ~is_connect:true ~is_timeout:false
                       ~status:None message))
        in
        match reader_result with
        | Error _ as e -> e
        | Ok reader ->
            let close_conn () = reader.r_conn.bc_close () in
            let headers =
              if P.hm_contains request.P.br_headers "host" then
                request.P.br_headers
              else
                let host_value =
                  Option.value facts.P.uf_host ~default:""
                  ^
                  match facts.P.uf_port with
                  | Some port -> ":" ^ string_of_int port
                  | None -> ""
                in
                match P.header_value host_value with
                | Some value ->
                    P.hm_append request.P.br_headers "host" value
                | None -> request.P.br_headers
            in
            let wire =
              P.http_serialize_request
                { P.hw_method = request.P.br_method;
                  P.hw_target =
                    P.http_request_target ~via_proxy ~connect:false facts;
                  P.hw_headers = headers;
                  P.hw_body = request.P.br_body;
                  P.hw_chunked = false }
            in
            (match reader.r_conn.bc_write wire with
             | Error message ->
                 close_conn ();
                 Error
                   (hop_error ~url ~is_connect:true ~is_timeout:false
                      ~status:None message)
             | Ok () ->
                 let rec read_head () =
                   let rec lines acc =
                     match reader_read_line reader ~timeout_ms with
                     | Error Conn_timeout ->
                         Error
                           (hop_error ~url ~is_connect:false
                              ~is_timeout:true ~status:None
                              "operation timed out")
                     | Error (Conn_failed message) ->
                         Error
                           (hop_error ~url ~is_connect:false
                              ~is_timeout:false ~status:None message)
                     | Ok None ->
                         Error
                           (hop_error ~url ~is_connect:false
                              ~is_timeout:false ~status:None
                              "connection closed before message completed")
                     | Ok (Some "") -> Ok (List.rev acc)
                     | Ok (Some line) -> lines (line :: acc)
                   in
                   match lines [] with
                   | Error _ as e -> e
                   | Ok head_lines -> (
                       match
                         P.http_parse_response_head
                           ~request_method:request.P.br_method
                           (String.concat "\n" head_lines)
                       with
                       | Error message ->
                           Error
                             (hop_error ~url ~is_connect:false
                                ~is_timeout:false ~status:None message)
                       | Ok head ->
                           if P.http_is_interim head.P.hr_status then
                             read_head ()
                           else Ok head)
                 in
                 (match read_head () with
                  | Error _ as e ->
                      close_conn ();
                      e
                  | Ok head ->
                      Ok
                        (framing_stream ~reader ~head
                           ~request_connection_close:
                             (request_connection_close
                                request.P.br_headers)
                           ~return_to_pool:(fun reader ->
                             client.h1_pool :=
                               (pool_key, reader) :: !(client.h1_pool))
                           ~close_conn))))

(* Direct-client send with reqwest redirect following:
   301/302/303 rewrite, 307/308 require a replayable body
   (a private body prevents replay, so the redirect response
   itself is returned), sensitive headers never cross
   origins, at most max_redirects hops. *)
let http1_send_following client ~route ~follow_redirects ~timeout_ms
    (request : P.built_request) =
  let rec go redirects request =
    match http1_exchange client ~route ~timeout_ms request with
    | Error _ as e -> e
    | Ok response ->
        let next =
          if follow_redirects && Body.is_redirect_status response.rs_status
          then
            let headers =
              List.filter_map
                (fun (name, value) ->
                  Option.map
                    (fun v -> { P.he_name = name; P.he_value = v })
                    (P.header_value value))
                response.rs_headers
            in
            P.redirect_next_request ~status:response.rs_status ~request
              ~headers ~replay:(P.request_try_clone request)
          else None
        in
        (match next with
         | None -> Ok response
         | Some next_request ->
             if redirects >= Body.max_redirects then begin
               response.rs_close ();
               Error
                 (hop_error ~url:request.P.br_url ~is_connect:false
                    ~is_timeout:false ~status:(Some response.rs_status)
                    "too many redirects")
             end
             else begin
               (* Drain the redirect body so the connection can
                  be reused; a drain failure closes it instead. *)
               let rec drain () =
                 match response.rs_pull ~timeout_ms with
                 | Ok (Some _) -> drain ()
                 | _ -> ()
               in
               drain ();
               let next_request =
                 match
                   ( P.parse_url_facts request.P.br_url,
                     P.parse_url_facts next_request.P.br_url )
                 with
                 | Some current, Some next
                   when P.url_origin current <> P.url_origin next ->
                     { next_request with
                       P.br_headers =
                         List.fold_left P.hm_remove next_request.P.br_headers
                           Body.sensitive_redirect_headers }
                 | _ -> next_request
               in
               go (redirects + 1) next_request
             end)
  in
  go 0 request

(* ---------- HttpClient (direct / routed) ---------- *)

type transport_client = {
  tc_h1 : http1_client;
  tc_route : Live.outbound_proxy_route;
  tc_logging : bool;
  tc_default_headers : P.header_map;
  tc_follow_redirects : bool;
  tc_log : log_sink;
}

type routed_client = {
  rc_pool : P.route_pool ref;
  rc_policy : P.network_policy;
  rc_h1 : http1_client;
  rc_env : string -> string option;
  rc_log : log_sink;
  rc_now_ms : unit -> int;
}

type http_client = { hc_backend : backend }

and backend =
  | Direct of transport_client
  | Routed of routed_client

let http_client_direct client = { hc_backend = Direct client }

let http_client_new ~connect ~log =
  http_client_direct
    { tc_h1 = http1_client_new connect;
      tc_route = Live.Direct;
      tc_logging = true;
      tc_default_headers = P.hm_empty;
      tc_follow_redirects = true;
      tc_log = log }

(* without_request_logging preserves routing and the shared
   connection pool; only diagnostics are suppressed, and the
   original client keeps logging (Arc::make_mut upstream). *)
let http_client_without_request_logging client =
  match client.hc_backend with
  | Direct tc -> http_client_direct { tc with tc_logging = false }
  | Routed rc ->
      let pool = !(rc.rc_pool) in
      { hc_backend =
          Routed
            { rc with
              rc_pool =
                ref { pool with P.rp_request_logging = false } } }

let http_client_request_logging_enabled client =
  match client.hc_backend with
  | Direct tc -> tc.tc_logging
  | Routed rc -> (!(rc.rc_pool)).P.rp_request_logging

let http_client_has_default_headers client headers =
  match client.hc_backend with
  | Direct tc -> tc.tc_default_headers = headers
  | Routed rc -> (!(rc.rc_pool)).P.rp_default_headers = headers

(* ---------- factory / pool construction ---------- *)

type factory = {
  f_live : Live.http_client_factory;
  f_network_policy : P.network_policy;
  f_connect : connect_fn;
  f_env : string -> string option;
  f_log : log_sink;
  f_now_ms : unit -> int;
}

let factory_new ~connect ~env ~log ~now_ms policy =
  { f_live = Live.http_client_factory_new policy;
    f_network_policy = P.network_policy_unmanaged;
    f_connect = connect;
    f_env = env;
    f_log = log;
    f_now_ms = now_ms }

let factory_with_network_policy factory policy =
  { factory with f_network_policy = policy }

let factory_network_policy factory = factory.f_network_policy

let routed_client_of_factory factory ~default_headers ~request_logging
    ~follow_redirects =
  let pool = P.route_pool_new factory.f_live.Live.outbound_proxy_policy in
  let pool =
    { pool with
      P.rp_network_policy_managed =
        P.policy_is_managed factory.f_network_policy;
      P.rp_protects_sensitive =
        factory.f_live.Live.protect_sensitive_headers;
      P.rp_default_headers = default_headers;
      P.rp_request_logging = request_logging;
      P.rp_follows_redirects = follow_redirects }
  in
  { rc_pool = ref pool;
    rc_policy = factory.f_network_policy;
    rc_h1 = http1_client_new factory.f_connect;
    rc_env = factory.f_env;
    rc_log = factory.f_log;
    rc_now_ms = factory.f_now_ms }

let pool_new factory _route_class =
  routed_client_of_factory factory ~default_headers:P.hm_empty
    ~request_logging:true ~follow_redirects:true

let pool_into_client routed = { hc_backend = Routed routed }

let resolve_factory_route factory url =
  Live.resolve_proxy_route ~env:factory.f_env
    ~policy:factory.f_live.Live.outbound_proxy_policy
    ~resolve_system:(fun resolution_url origin ->
      Live.resolve_system_proxy_global
        ~sha256_hex:Codex_config_layer_stack_state.sha256_hex
        ~resolve_platform:Live.resolve_platform_system_proxy_linux
        resolution_url origin)
    url

(* build_client: a managed network policy (or sensitive-header
   protection) forces the route-aware pool; otherwise the
   route is resolved once for the fixed destination. *)
let factory_build_client factory url route_class =
  if
    P.policy_is_managed factory.f_network_policy
    || factory.f_live.Live.protect_sensitive_headers
  then Ok (pool_into_client (pool_new factory route_class))
  else
    let route = resolve_factory_route factory url in
    match Live.configure_builder_decision ~route_class route with
    | Error error ->
        Error (Live.build_route_aware_error_to_string error)
    | Ok _ ->
        Ok
          (http_client_direct
             { tc_h1 = http1_client_new factory.f_connect;
               tc_route = route;
               tc_logging = true;
               tc_default_headers = P.hm_empty;
               tc_follow_redirects = true;
               tc_log = factory.f_log })

(* ---------- client builder ---------- *)

type custom_ca_error =
  | Read_ca_file of { source_env : string; path : string; source : string }
  | Invalid_ca_file of { source_env : string; path : string; detail : string }
  | Register_certificate of {
      source_env : string;
      path : string;
      certificate_index : int;
      source : string;
    }
  | Build_client_with_custom_ca of {
      source_env : string;
      path : string;
      source : string;
    }
  | Build_client_with_system_roots of string

let ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it points to a \
   PEM file containing one or more CERTIFICATE blocks, or unset it to use \
   system roots."

let custom_ca_error_display = function
  | Read_ca_file { source_env; path; source } ->
      Printf.sprintf
        "Failed to read CA certificate file %s selected by %s: %s. %s" path
        source_env source ca_cert_hint
  | Invalid_ca_file { source_env; path; detail } ->
      Printf.sprintf
        "Failed to load CA certificates from %s selected by %s: %s. %s" path
        source_env detail ca_cert_hint
  | Register_certificate { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to parse certificate #%d from %s selected by %s: %s. %s"
        certificate_index path source_env source ca_cert_hint
  | Build_client_with_custom_ca { source_env; path; source } ->
      Printf.sprintf
        "Failed to build HTTP client while using CA bundle from %s (%s): %s"
        source_env path source
  | Build_client_with_system_roots source ->
      Printf.sprintf
        "Failed to build HTTP client while using system root certificates: %s"
        source

type client_builder = {
  cb_default_headers : P.header_map option;
  cb_logging : bool;
  cb_follow_redirects : bool;
  cb_connect_timeout_ms : int option;
  cb_reuse_fallback : bool ref option;
}

let client_builder_new =
  { cb_default_headers = None;
    cb_logging = true;
    cb_follow_redirects = true;
    cb_connect_timeout_ms = None;
    cb_reuse_fallback = None }

let builder_default_headers builder headers =
  { builder with cb_default_headers = Some headers }

let builder_without_request_logging builder =
  { builder with cb_logging = false }

let builder_without_redirects builder =
  { builder with cb_follow_redirects = false }

let builder_connect_timeout_ms builder timeout =
  { builder with cb_connect_timeout_ms = Some timeout }

type sender_config = {
  sc_connect : connect_fn;
  sc_route : Live.outbound_proxy_route;
}

let direct_client_of_sender ~log builder sender =
  http_client_direct
    { tc_h1 = http1_client_new sender.sc_connect;
      tc_route = sender.sc_route;
      tc_logging = builder.cb_logging;
      tc_default_headers =
        Option.value builder.cb_default_headers ~default:P.hm_empty;
      tc_follow_redirects = builder.cb_follow_redirects;
      tc_log = log }

(* build_with_custom_ca_fallback_using: a custom-CA build
   failure falls back to system roots (and then to a default
   client) while preserving every other builder setting,
   including default headers and request logging. *)
let builder_build_with_custom_ca_fallback_using builder ~log ~proxy_routing
    ~build_with_custom_ca ~build_fallback ~build_default =
  match build_with_custom_ca proxy_routing builder with
  | Ok sender -> direct_client_of_sender ~log builder sender
  | Error error ->
      (match builder.cb_reuse_fallback with
       | Some flag -> flag := true
       | None -> ());
      log
        "WARN codex_otel.log_only: event.name=codex.http_client.custom_ca_fallback \
         HTTP client fell back to system root certificates";
      log
        (Printf.sprintf
           "WARN codex_http_client::client_builder: error=%s failed to build \
            HTTP client with custom CA"
           (custom_ca_error_display error));
      let sender =
        match build_fallback proxy_routing builder with
        | Ok sender -> sender
        | Error fallback_error ->
            log
              (Printf.sprintf
                 "WARN codex_http_client::client_builder: error=%s failed to \
                  build fallback HTTP client"
                 fallback_error);
            build_default ()
      in
      direct_client_of_sender ~log builder sender

let builder_build_direct builder ~log ~build_with_custom_ca =
  match build_with_custom_ca P.Routing_direct builder with
  | Ok sender -> Ok (direct_client_of_sender ~log builder sender)
  | Error _ as e -> e

let builder_build_respecting_outbound_proxy_policy builder factory url
    route_class =
  if
    P.policy_is_managed factory.f_network_policy
    || factory.f_live.Live.protect_sensitive_headers
  then
    Ok
      (pool_into_client
         (routed_client_of_factory factory
            ~default_headers:
              (Option.value builder.cb_default_headers ~default:P.hm_empty)
            ~request_logging:builder.cb_logging
            ~follow_redirects:builder.cb_follow_redirects))
  else
    let route = resolve_factory_route factory url in
    match Live.configure_builder_decision ~route_class route with
    | Error error -> Error (Live.build_route_aware_error_to_string error)
    | Ok _ ->
        Ok
          (direct_client_of_sender ~log:factory.f_log builder
             { sc_connect = factory.f_connect; sc_route = route })

(* ---------- request builder (client.get(...).send()) ---------- *)

type builder_response = {
  brp_status : int;
  brp_headers : Body.header_map;
  brp_bytes : unit -> (string, CB.transport_error) result;
}

type request_builder = {
  rb_client : http_client;
  rb_method : string;
  rb_url : string;
  rb_headers : P.header_map;
}

let client_request client method_ url =
  { rb_client = client; rb_method = method_; rb_url = url;
    rb_headers = P.hm_empty }

let client_get client url = client_request client "GET" url

let request_builder_header builder name value =
  match P.header_value value with
  | Some v ->
      { builder with rb_headers = P.hm_insert builder.rb_headers name v }
  | None -> builder

(* ---------- charset decoding (reqwest text()) ---------- *)

let windows_1252_high =
  [| 0x20ac; 0x0081; 0x201a; 0x0192; 0x201e; 0x2026; 0x2020; 0x2021;
     0x02c6; 0x2030; 0x0160; 0x2039; 0x0152; 0x008d; 0x017d; 0x008f;
     0x0090; 0x2018; 0x2019; 0x201c; 0x201d; 0x2022; 0x2013; 0x2014;
     0x02dc; 0x2122; 0x0161; 0x203a; 0x0153; 0x009d; 0x017e; 0x0178 |]

let utf8_encode_codepoint buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end

let decode_windows_1252 bytes =
  let buf = Buffer.create (String.length bytes) in
  String.iter
    (fun c ->
      let code = Char.code c in
      let cp =
        if code >= 0x80 && code < 0xa0 then windows_1252_high.(code - 0x80)
        else code
      in
      utf8_encode_codepoint buf cp)
    bytes;
  Buffer.contents buf

let decode_utf16 ~big_endian bytes =
  let n = String.length bytes in
  let unit_at i =
    if big_endian then
      (Char.code bytes.[i] lsl 8) lor Char.code bytes.[i + 1]
    else Char.code bytes.[i] lor (Char.code bytes.[i + 1] lsl 8)
  in
  let buf = Buffer.create n in
  let rec go i =
    if i + 1 < n then begin
      let unit = unit_at i in
      if unit >= 0xd800 && unit < 0xdc00 && i + 3 < n then
        let low = unit_at (i + 2) in
        if low >= 0xdc00 && low < 0xe000 then begin
          utf8_encode_codepoint buf
            (0x10000 + ((unit - 0xd800) lsl 10) + (low - 0xdc00));
          go (i + 4)
        end
        else begin
          utf8_encode_codepoint buf 0xfffd;
          go (i + 2)
        end
      else if unit >= 0xd800 && unit < 0xe000 then begin
        utf8_encode_codepoint buf 0xfffd;
        go (i + 2)
      end
      else begin
        utf8_encode_codepoint buf unit;
        go (i + 2)
      end
    end
    else if i < n then utf8_encode_codepoint buf 0xfffd
  in
  go 0;
  Buffer.contents buf

let charset_of_headers headers =
  match Body.header_get headers "content-type" with
  | None -> None
  | Some content_type ->
      List.find_map
        (fun part ->
          let part = P.trim part in
          if P.starts_with (P.lower part) "charset=" then
            let value =
              P.trim (String.sub part 8 (String.length part - 8))
            in
            let value =
              if
                String.length value >= 2
                && value.[0] = '"'
                && value.[String.length value - 1] = '"'
              then String.sub value 1 (String.length value - 2)
              else value
            in
            Some (P.lower value)
          else None)
        (P.split_on_char ';' content_type)

(* encoding_rs decode as reqwest text() drives it: a BOM
   sniff overrides the label; an unknown label falls back to
   UTF-8; WHATWG labels map iso-8859-1/us-ascii to
   windows-1252 and utf-16 to utf-16le. *)
let decode_response_text headers bytes =
  let starts prefix = P.starts_with bytes prefix in
  if starts "\xef\xbb\xbf" then
    Body.utf8_lossy (String.sub bytes 3 (String.length bytes - 3))
  else if starts "\xff\xfe" then
    decode_utf16 ~big_endian:false
      (String.sub bytes 2 (String.length bytes - 2))
  else if starts "\xfe\xff" then
    decode_utf16 ~big_endian:true
      (String.sub bytes 2 (String.length bytes - 2))
  else
    match charset_of_headers headers with
    | Some
        ( "windows-1252" | "iso-8859-1" | "latin1" | "us-ascii" | "ascii"
        | "iso88591" | "iso8859-1" ) ->
        decode_windows_1252 bytes
    | Some ("utf-16" | "utf-16le") -> decode_utf16 ~big_endian:false bytes
    | Some "utf-16be" -> decode_utf16 ~big_endian:true bytes
    | _ -> Body.utf8_lossy bytes

(* ---------- ReqwestTransport ---------- *)

type transport = {
  tr_client : http_client;
  tr_log : log_sink;
  tr_now : unit -> float;
  tr_now_ms : unit -> int;
}

let transport_from_http_client ~log ~now ~now_ms client =
  { tr_client = client; tr_log = log; tr_now = now; tr_now_ms = now_ms }

let transport_new ~connect ~log ~now ~now_ms =
  transport_from_http_client ~log ~now ~now_ms
    (http_client_new ~connect ~log)

let transport_without_request_logging transport =
  { transport with
    tr_client = http_client_without_request_logging transport.tr_client }

let headers_to_pool headers =
  List.filter_map
    (fun (name, value) ->
      let sensitive =
        List.mem (P.lower name)
          [ "authorization"; "cookie"; "proxy-authorization" ]
      in
      Option.map
        (fun v -> { P.he_name = P.lower name; P.he_value = v })
        (P.header_value ~sensitive value))
    headers

let headers_of_pool headers =
  List.map (fun e -> (e.P.he_name, e.P.he_value.P.hv_bytes)) headers

let compress_zstd ~log bytes =
  let compressed = Zstd.zstd_encode bytes in
  log
    (Printf.sprintf
       "DEBUG codex_http_client::request: pre_compression_bytes=%d \
        post_compression_bytes=%d Compressed request body with zstd"
       (String.length bytes) (String.length compressed));
  Ok compressed

(* send(): prepare the wire body, build the draft (URL
   authentication included), then dispatch direct (default
   headers + private-body redirect prevention + completion
   logging) or routed (pool execution; the final hop's body
   stream is captured for the caller).  The retained permit
   authorizes the whole operation, body included. *)
let transport_send transport (request : Body.http_request) ~deadline_ms =
  let private_body = Body.request_has_private_body request in
  match Body.prepare_wire_body ~compress:(compress_zstd ~log:transport.tr_log) request with
  | Error message -> Error (CB.Transport_build message)
  | Ok wire ->
      let method_ = Body.method_of_bytes_or_get request.Body.rq_method in
      let timeout_ms =
        match (request.Body.rq_timeout_secs, deadline_ms) with
        | Some secs, Some deadline ->
            Some
              (min (int_of_float (secs *. 1000.0))
                 (max 0 (deadline - transport.tr_now_ms ())))
        | Some secs, None -> Some (int_of_float (secs *. 1000.0))
        | None, Some deadline ->
            Some (max 0 (deadline - transport.tr_now_ms ()))
        | None, None -> None
      in
      let draft =
        { (P.draft_from_request ~method_ ~url:request.Body.rq_url
             ~headers:(headers_to_pool wire.Body.wb_headers)
             ~body:wire.Body.wb_body)
          with
          P.rd_private_body = private_body;
          P.rd_timeout_ms = timeout_ms }
      in
      (match transport.tr_client.hc_backend with
       | Direct tc ->
           let built = P.draft_build draft in
           let built =
             { built with
               P.br_headers =
                 P.apply_default_headers built.P.br_headers
                   tc.tc_default_headers }
           in
           let built =
             if private_body then P.prevent_body_redirects built
             else built
           in
           (match
              http1_send_following tc.tc_h1 ~route:tc.tc_route
                ~follow_redirects:tc.tc_follow_redirects ~timeout_ms built
            with
            | Ok response ->
                if tc.tc_logging then
                  tc.tc_log
                    (Printf.sprintf
                       "DEBUG codex_http_client::client: method=%s url=%s \
                        status=%d headers={%s} version=%s Request completed"
                       method_ request.Body.rq_url response.rs_status
                       (String.concat ", "
                          (List.map
                             (fun (name, value) ->
                               Printf.sprintf "%s: %s" name value)
                             response.rs_headers))
                       response.rs_version);
                Ok (response, P.policy_acquire P.network_policy_unmanaged
                              request.Body.rq_url
                              (Option.value
                                 (P.parse_url_facts request.Body.rq_url)
                                 ~default:
                                   { P.uf_scheme = ""; P.uf_username = "";
                                     P.uf_password = None; P.uf_host = None;
                                     P.uf_port = None; P.uf_path = "/";
                                     P.uf_query = None }))
            | Error hop ->
                if tc.tc_logging then
                  tc.tc_log
                    (Printf.sprintf
                       "DEBUG codex_http_client::client: method=%s url=%s \
                        status=%s error=%s Request failed"
                       method_ request.Body.rq_url
                       (match hop.hop_status with
                        | Some status -> string_of_int status
                        | None -> "None")
                       hop.hop_fact.Body.he_display);
                Error (Body.map_http_error hop.hop_fact))
       | Routed rc -> (
           match P.parse_url_facts request.Body.rq_url with
           | None ->
               Error
                 (CB.Transport_build
                    ("invalid URL: " ^ request.Body.rq_url))
           | Some facts -> (
               match
                 P.policy_acquire rc.rc_policy request.Body.rq_url facts
               with
               | Error denied ->
                   let denied =
                     match denied with
                     | P.Denied_unavailable -> CB.Policy_unavailable
                     | P.Denied_destination -> CB.Policy_destination
                     | P.Denied_revoked -> CB.Policy_revoked
                     | P.Denied_unsupported_transport ->
                         CB.Policy_unsupported_transport
                   in
                   Error (CB.Transport_policy denied)
               | Ok permit ->
                   let captured = ref None in
                   let send built route _backend manual =
                     (match !captured with
                      | Some previous -> previous.rs_close ()
                      | None -> ());
                     captured := None;
                     match
                       http1_exchange rc.rc_h1 ~route
                         ~timeout_ms:built.P.br_timeout_ms built
                     with
                     | Ok response ->
                         captured := Some response;
                         let headers =
                           List.filter_map
                             (fun (name, value) ->
                               Option.map
                                 (fun v ->
                                   { P.he_name = name; P.he_value = v })
                                 (P.header_value value))
                             response.rs_headers
                         in
                         ignore manual;
                         P.Hop_response (response.rs_status, headers)
                     | Error hop ->
                         let error =
                           P.Rr_request
                             { P.rhe_message = hop.hop_fact.Body.he_display;
                               P.rhe_status = hop.hop_status;
                               P.rhe_is_connect =
                                 hop.hop_fact.Body.he_is_connect;
                               P.rhe_is_timeout =
                                 hop.hop_fact.Body.he_is_timeout;
                               P.rhe_url = hop.hop_fact.Body.he_url }
                         in
                         let fact =
                           { P.hf_is_timeout =
                               hop.hop_fact.Body.he_is_timeout;
                             P.hf_is_connect =
                               hop.hop_fact.Body.he_is_connect;
                             P.hf_status = hop.hop_status }
                         in
                         if hop.hop_fact.Body.he_is_connect then
                           P.Hop_connect_error (error, [], fact)
                         else P.Hop_error (error, [], fact)
                   in
                   let pool = !(rc.rc_pool) in
                   let result =
                     P.pool_execute pool ~policy:rc.rc_policy ~draft
                       ~now_ms:(rc.rc_now_ms ())
                       ~resolve_route:(fun url ->
                         Ok
                           (Live.resolve_proxy_route ~env:rc.rc_env
                              ~policy:pool.P.rp_policy
                              ~resolve_system:(fun resolution_url origin ->
                                Live.resolve_system_proxy_global
                                  ~sha256_hex:
                                    Codex_config_layer_stack_state.sha256_hex
                                  ~resolve_platform:
                                    Live.resolve_platform_system_proxy_linux
                                  resolution_url origin)
                              url))
                       ~socket_identity:None
                       ~build:(fun _decision route ->
                         match
                           Live.configure_builder_decision
                             ~route_class:Live.Route_api route
                         with
                         | Ok _ -> Ok ()
                         | Error error ->
                             Error
                               (Live.build_route_aware_error_to_string error))
                       ~send
                       ~windows_retry:(fun _replay _route _backend error ->
                         P.Hop_error
                           ( error, [],
                             { P.hf_is_timeout = false;
                               P.hf_is_connect = true; P.hf_status = None } ))
                       ~rustls_retry:
                         (fun _replay _route _backend error _chain ->
                           P.Hop_error
                             ( error, [],
                               { P.hf_is_timeout = false;
                                 P.hf_is_connect = false;
                                 P.hf_status = None } ))
                       ~redirect_next:(fun status built headers replay ->
                         P.redirect_next_request ~status ~request:built
                           ~headers ~replay)
                       ~log:(fun event ->
                         rc.rc_log
                           ("DEBUG codex_http_client::client: "
                            ^ P.request_log_event_to_string event))
                       ()
                   in
                   (match (result, !captured) with
                    | Ok _, Some response -> Ok (response, Ok permit)
                    | Ok _, None ->
                        Error (network_error "route-aware send produced no response")
                    | Error error, _ ->
                        (match !captured with
                         | Some response -> response.rs_close ()
                         | None -> ());
                        Error
                          (P.transport_error_of_route_request_error error)))))

let transport_trace_request transport (request : Body.http_request) =
  if http_client_request_logging_enabled transport.tr_client then
    transport.tr_log
      (Printf.sprintf "TRACE codex_http_client::transport: %s to %s: %s"
         request.Body.rq_method request.Body.rq_url
         (Body.request_body_for_trace request))

(* Bounded + permit-retaining byte stream.  The declared
   content length rejects before any byte is read; observed
   bytes count cumulatively and an oversized piece is
   dropped whole.  Revocation is checked before every pull
   and while a pull is blocked (50ms slices), so a revoked
   permit terminates the stream instead of hanging it. *)
type byte_stream = {
  bs_next : unit -> (string, CB.transport_error) result option;
}

let wrap_stream transport ~permit ~limit ~body_deadline_ms response =
  match limit with
  | Some max_bytes
    when (match response.rs_content_length with
          | Some length -> length > max_bytes
          | None -> false) ->
      response.rs_close ();
      Error (CB.Transport_response_too_large { max_bytes })
  | _ ->
      let terminated = ref false in
      let remaining = ref limit in
      let terminate () =
        terminated := true;
        response.rs_close ()
      in
      let rec next () =
        if !terminated then None
        else
          match P.permit_check permit with
          | Error denied ->
              terminate ();
              let denied =
                match denied with
                | P.Denied_unavailable -> CB.Policy_unavailable
                | P.Denied_destination -> CB.Policy_destination
                | P.Denied_revoked -> CB.Policy_revoked
                | P.Denied_unsupported_transport ->
                    CB.Policy_unsupported_transport
              in
              Some (Error (CB.Transport_policy denied))
          | Ok () ->
              let rec pull () =
                let slice_ms =
                  match body_deadline_ms with
                  | None -> Some 50
                  | Some deadline ->
                      let left = deadline - transport.tr_now_ms () in
                      if left <= 0 then None else Some (min 50 left)
                in
                match slice_ms with
                | None ->
                    terminate ();
                    Some (Error CB.Transport_timeout)
                | Some slice -> (
                    match response.rs_pull ~timeout_ms:(Some slice) with
                    | Error CB.Transport_timeout ->
                        (* Slice expiry: re-check revocation and
                           the body deadline, then keep waiting. *)
                        (match P.permit_check permit with
                         | Error _ -> next ()
                         | Ok () -> pull ())
                    | Ok None ->
                        terminated := true;
                        None
                    | Ok (Some chunk) -> (
                        match !remaining with
                        | Some left when String.length chunk > left ->
                            let max_bytes =
                              Option.value limit ~default:0
                            in
                            terminate ();
                            Some
                              (Error
                                 (CB.Transport_response_too_large
                                    { max_bytes }))
                        | Some left ->
                            remaining := Some (left - String.length chunk);
                            Some (Ok chunk)
                        | None -> Some (Ok chunk))
                    | Error error ->
                        terminate ();
                        Some (Error error))
              in
              pull ()
      in
      Ok { bs_next = next }

let collect_stream stream =
  let buf = Buffer.create 1024 in
  let rec go () =
    match stream.bs_next () with
    | None -> Ok (Buffer.contents buf)
    | Some (Ok chunk) ->
        Buffer.add_string buf chunk;
        go ()
    | Some (Error _ as e) -> e
  in
  go ()

type transport_response = {
  tp_status : int;
  tp_headers : Body.header_map;
  tp_body : string;
}

type stream_response = {
  sr_status : int;
  sr_headers : Body.header_map;
  sr_bytes : byte_stream;
}

let body_deadline transport (request : Body.http_request) deadline_ms =
  match (request.Body.rq_timeout_secs, deadline_ms) with
  | Some secs, Some deadline ->
      Some
        (min deadline
           (transport.tr_now_ms () + int_of_float (secs *. 1000.0)))
  | Some secs, None ->
      Some (transport.tr_now_ms () + int_of_float (secs *. 1000.0))
  | None, deadline -> deadline

(* execute(): the body is read (bounded when a limit is set)
   before the status branch; see Body.transport_execute for
   the error-body classification. *)
let transport_execute transport (request : Body.http_request) =
  transport_trace_request transport request;
  match transport_send transport request ~deadline_ms:None with
  | Error _ as e -> e
  | Ok (response, permit_result) -> (
      match permit_result with
      | Error denied ->
          response.rs_close ();
          Error
            (CB.Transport_policy
               (match denied with
                | P.Denied_unavailable -> CB.Policy_unavailable
                | P.Denied_destination -> CB.Policy_destination
                | P.Denied_revoked -> CB.Policy_revoked
                | P.Denied_unsupported_transport ->
                    CB.Policy_unsupported_transport))
      | Ok permit ->
          let limit = request.Body.rq_response_body_limit_bytes in
          let body_result =
            match
              wrap_stream transport ~permit ~limit
                ~body_deadline_ms:(body_deadline transport request None)
                response
            with
            | Error _ as e -> e
            | Ok stream -> collect_stream stream
          in
          let fact =
            { Body.tr_status = response.rs_status;
              Body.tr_headers = response.rs_headers;
              Body.tr_content_length = response.rs_content_length }
          in
          (match
             Body.transport_execute ~url:request.Body.rq_url
               ~now:(transport.tr_now ()) ~limit fact body_result
           with
           | Ok (Body.Execute_ok { status; headers; body }) ->
               Ok { tp_status = status; tp_headers = headers; tp_body = body }
           | Ok (Body.Execute_error error) -> Error error
           | Error message -> Error (CB.Transport_build message)))

(* stream_with_deadline(): the deadline bounds send and, for
   an error status, reading the diagnostic body; a successful
   stream lives past it. *)
let transport_stream_with_deadline transport (request : Body.http_request)
    deadline_ms =
  transport_trace_request transport request;
  match transport_send transport request ~deadline_ms with
  | Error _ as e -> e
  | Ok (response, permit_result) -> (
      match permit_result with
      | Error denied ->
          response.rs_close ();
          Error
            (CB.Transport_policy
               (match denied with
                | P.Denied_unavailable -> CB.Policy_unavailable
                | P.Denied_destination -> CB.Policy_destination
                | P.Denied_revoked -> CB.Policy_revoked
                | P.Denied_unsupported_transport ->
                    CB.Policy_unsupported_transport))
      | Ok permit ->
          let limit = request.Body.rq_response_body_limit_bytes in
          if Body.status_is_success response.rs_status then
            match
              wrap_stream transport ~permit ~limit
                ~body_deadline_ms:
                  (match request.Body.rq_timeout_secs with
                   | Some secs ->
                       Some
                         (transport.tr_now_ms ()
                          + int_of_float (secs *. 1000.0))
                   | None -> None)
                response
            with
            | Error _ as e -> e
            | Ok stream ->
                Ok
                  { sr_status = response.rs_status;
                    sr_headers = response.rs_headers;
                    sr_bytes = stream }
          else
            let body_result =
              match
                wrap_stream transport ~permit ~limit
                  ~body_deadline_ms:(body_deadline transport request deadline_ms)
                  response
              with
              | Error _ as e -> e
              | Ok stream -> (
                  match collect_stream stream with
                  | Ok bytes when limit = None ->
                      (* Unbounded: resp.text() decodes charset/
                         BOM/replacement, same as the bounded arm
                         after its limit passes. *)
                      Ok (decode_response_text response.rs_headers bytes)
                  | result -> result)
            in
            let fact =
              { Body.tr_status = response.rs_status;
                Body.tr_headers = response.rs_headers;
                Body.tr_content_length = response.rs_content_length }
            in
            (match
               Body.transport_stream_error_outcome
                 ~url:request.Body.rq_url ~now:(transport.tr_now ()) ~limit
                 fact
                 ~decode_text:(decode_response_text response.rs_headers)
                 body_result
             with
             | Body.Stream_open_error error -> Error error
             | Body.Stream_open_ok _ ->
                 Error (network_error "unexpected stream outcome")))

let transport_stream transport request =
  transport_stream_with_deadline transport request None

(* RequestBuilder::send over the same client bodies. *)
let request_builder_send ~log ~now ~now_ms builder =
  let transport =
    transport_from_http_client ~log ~now ~now_ms builder.rb_client
  in
  let request =
    { (Body.http_request_new builder.rb_method builder.rb_url) with
      Body.rq_headers = headers_of_pool builder.rb_headers }
  in
  match transport_send transport request ~deadline_ms:None with
  | Error _ as e -> e
  | Ok (response, permit_result) -> (
      match permit_result with
      | Error _ ->
          response.rs_close ();
          Error (CB.Transport_policy CB.Policy_revoked)
      | Ok permit -> (
          match
            wrap_stream transport ~permit ~limit:None
              ~body_deadline_ms:None response
          with
          | Error _ as e -> e
          | Ok stream ->
              Ok
                { brp_status = response.rs_status;
                  brp_headers = response.rs_headers;
                  brp_bytes = (fun () -> collect_stream stream) }))

(* ---------- request / body Debug shapes ---------- *)

let header_map_debug headers =
  "{"
  ^ String.concat ", "
      (List.map
         (fun (name, value) ->
           Printf.sprintf "%s: %s"
             (Codex_toml.rust_debug_string name)
             (Codex_toml.rust_debug_string value))
         headers)
  ^ "}"

let request_body_debug = function
  | Body.Body_json value ->
      Printf.sprintf "Json(%s)" (Cloud.json_to_string value)
  | Body.Body_encoded_json body ->
      Printf.sprintf "EncodedJson(%s)" (Body.encoded_json_debug body)
  | Body.Body_raw raw ->
      Printf.sprintf "Raw(%s)" (Codex_toml.rust_debug_bytes raw)

let request_debug (request : Body.http_request) =
  Printf.sprintf
    "Request { method: %s, url: %s, headers: %s, body: %s, compression: %s, \
     timeout: %s, response_body_limit_bytes: %s }"
    request.Body.rq_method
    (Codex_toml.rust_debug_string request.Body.rq_url)
    (header_map_debug request.Body.rq_headers)
    (match request.Body.rq_body with
     | None -> "None"
     | Some body -> Printf.sprintf "Some(%s)" (request_body_debug body))
    (match request.Body.rq_compression with
     | Body.Compression_none -> "None"
     | Body.Compression_zstd -> "Zstd")
    (match request.Body.rq_timeout_secs with
     | None -> "None"
     | Some secs -> Printf.sprintf "Some(%gs)" secs)
    (match request.Body.rq_response_body_limit_bytes with
     | None -> "None"
     | Some n -> Printf.sprintf "Some(%d)" n)

let prepared_body_debug (wire : Body.wire_body) =
  Printf.sprintf "PreparedRequestBody { headers: %s, body: %s }"
    (header_map_debug wire.Body.wb_headers)
    (match wire.Body.wb_body with
     | None -> "None"
     | Some body ->
         Printf.sprintf "Some(%s)" (Codex_toml.rust_debug_bytes body))

let transport_error_debug = function
  | CB.Transport_response_too_large { max_bytes } ->
      Printf.sprintf "ResponseTooLarge { max_bytes: %d }" max_bytes
  | CB.Transport_policy denied ->
      Printf.sprintf "Policy(%s)"
        (match denied with
         | CB.Policy_unavailable -> "Unavailable"
         | CB.Policy_destination -> "Destination"
         | CB.Policy_revoked -> "Revoked"
         | CB.Policy_unsupported_transport -> "UnsupportedTransport")
  | CB.Transport_http { status; url; body; _ } ->
      Printf.sprintf "Http { status: %d, url: %s, body: %s, .. }" status
        (match url with
         | None -> "None"
         | Some url ->
             Printf.sprintf "Some(%s)" (Codex_toml.rust_debug_string url))
        (match body with
         | None -> "None"
         | Some body ->
             Printf.sprintf "Some(%s)" (Codex_toml.rust_debug_string body))
  | CB.Transport_retry_limit -> "RetryLimit"
  | CB.Transport_timeout -> "Timeout"
  | CB.Transport_connection message ->
      Printf.sprintf "Connection(%s)" (Codex_toml.rust_debug_string message)
  | CB.Transport_network message ->
      Printf.sprintf "Network(%s)" (Codex_toml.rust_debug_string message)
  | CB.Transport_build message ->
      Printf.sprintf "Build(%s)" (Codex_toml.rust_debug_string message)
