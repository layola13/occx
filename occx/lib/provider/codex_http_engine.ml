(* HTTP request preparation, redirect execution, TLS fallback,
   route-aware pool, native roots.
   Upstream: http-client/src/{request,route_aware_redirect,
   tls_backend_fallback,route_aware_client_pool,
   route_aware_client_pool/execution,native_roots,client_tls}.rs.
   Reuse: Codex_transport sqrequest sending engine (HTTP/1.1);
   policy/decision logic transcribed here. The zstd encoder is
   Codex_zstd_fse.zstd_compress_full (sequence blocks +
   Huffman literals, activated fix round 4 after reference-
   decoder verification); upstream uses zstd level 3, so
   bytes differ while the wire format, ratio class and
   content-encoding semantics match. *)

module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- zstd frame encoder (request.rs Zstd) ---------- *)

let xxhash64 = Codex_compress.xxhash64

(* Frame encoder lives in Codex_zstd_fse (full sequence +
   Huffman emission); this name is kept for existing callers. *)
let zstd_compress = Codex_zstd_fse.zstd_compress_full

(* ---------- request.rs prepare_body_for_send ---------- *)

let has_header headers name =
  List.exists (fun (k, _) -> String.lowercase_ascii k = name) headers

let prepare_body_for_send (request : Codex_http_client.request) =
  match request.Codex_http_client.body with
  | Codex_http_client.Raw_body raw ->
      if request.Codex_http_client.compression <> Codex_http_client.No_compression
      then Error "request compression cannot be used with raw bodies"
      else Ok (request.Codex_http_client.headers, Some raw)
  | Codex_http_client.No_body -> Ok (request.Codex_http_client.headers, None)
  | Codex_http_client.Json_body json ->
      let bytes = Codex_json.to_string json in
      let headers = request.Codex_http_client.headers in
      (match request.Codex_http_client.compression with
       | Codex_http_client.No_compression ->
           let headers =
             if has_header headers "content-type" then headers
             else headers @ [ ("content-type", "application/json") ]
           in
           Ok (headers, Some bytes)
       | Codex_http_client.Zstd ->
           if has_header headers "content-encoding" then
             Error
               "request compression was requested but content-encoding is \
                already set"
           else
             let compressed = zstd_compress bytes in
             let headers = headers @ [ ("content-encoding", "zstd") ] in
             let headers =
               if has_header headers "content-type" then headers
               else headers @ [ ("content-type", "application/json") ]
             in
             Ok (headers, Some compressed))

(* ---------- route_aware_redirect.rs ---------- *)

let max_redirects = 10

let is_redirect status =
  List.mem status [ 301; 302; 303; 307; 308 ]

(* port_or_known_default: an explicit default port is the same
   origin as no port (round-32 fix; was raw port equality). *)
let port_or_known_default (url : Codex_http_client.url_parts) =
  match url.Codex_http_client.port with
  | Some _ as port -> port
  | None -> (
      match url.Codex_http_client.scheme with
      | "http" | "ws" -> Some 80
      | "https" | "wss" -> Some 443
      | "ftp" -> Some 21
      | _ -> None)

let same_origin previous next =
  match
    ( Codex_http_client.parse_url previous, Codex_http_client.parse_url next )
  with
  | Some a, Some b ->
      a.Codex_http_client.scheme = b.Codex_http_client.scheme
      && a.Codex_http_client.host = b.Codex_http_client.host
      && port_or_known_default a = port_or_known_default b
  | _ -> false

let resolve_redirect_url ~current ~location =
  if U.starts_with ~prefix:"http://" location
     || U.starts_with ~prefix:"https://" location
  then Some location
  else
    match Codex_http_client.parse_url current with
    | None -> None
    | Some url -> (
        match url.Codex_http_client.host with
        | None -> None
        | Some host ->
            let port_part =
              match url.Codex_http_client.port with
              | Some port -> ":" ^ string_of_int port
              | None -> ""
            in
            let origin =
              url.Codex_http_client.scheme ^ "://" ^ host ^ port_part
            in
            if U.starts_with ~prefix:"//" location then
              Some (url.Codex_http_client.scheme ^ ":" ^ location)
            else if U.starts_with ~prefix:"/" location then
              Some (origin ^ location)
            else
              let path = url.Codex_http_client.path in
              let dir =
                match String.rindex_opt path '/' with
                | Some i -> String.sub path 0 (i + 1)
                | None -> "/"
              in
              Some (origin ^ dir ^ location))

let redirect_request_shape ~status ~meth =
  match status with
  | 301 | 302 when meth = "POST" -> Some ("GET", true)
  | 303 -> Some ((if meth = "HEAD" then "HEAD" else "GET"), true)
  | 301 | 302 | 307 | 308 -> Some (meth, false)
  | _ -> None

let remove_sensitive_headers ~headers ~previous ~next
    ~protect_sensitive_headers ~sensitive_names =
  if same_origin previous next then headers
  else
    let remove =
      [ "authorization"; "cookie"; "proxy-authorization"; "www-authenticate";
        "cookie2" ]
      @ (if protect_sensitive_headers then
           List.map String.lowercase_ascii sensitive_names
         else [])
    in
    List.filter
      (fun (k, _) -> not (List.mem (String.lowercase_ascii k) remove))
      headers

let insert_referer ~headers ~previous ~next =
  let headers =
    List.filter (fun (k, _) -> String.lowercase_ascii k <> "referer") headers
  in
  match
    ( Codex_http_client.parse_url previous, Codex_http_client.parse_url next )
  with
  | Some prev, Some nxt ->
      if nxt.Codex_http_client.scheme = "http"
         && prev.Codex_http_client.scheme = "https"
      then headers
      else
        let host = Option.value prev.Codex_http_client.host ~default:"" in
        (* Url serialization drops an explicit default port and
           an empty path serializes as "/" (round-32 fix). *)
        let port_part =
          match prev.Codex_http_client.port with
          | Some port
            when Some port
                 <> (match prev.Codex_http_client.scheme with
                    | "http" | "ws" -> Some 80
                    | "https" | "wss" -> Some 443
                    | "ftp" -> Some 21
                    | _ -> None) ->
              ":" ^ string_of_int port
          | _ -> ""
        in
        let referer =
          if same_origin previous next then
            let query_part =
              match prev.Codex_http_client.query with
              | Some q -> "?" ^ q
              | None -> ""
            in
            let path =
              if prev.Codex_http_client.path = "" then "/"
              else prev.Codex_http_client.path
            in
            prev.Codex_http_client.scheme ^ "://" ^ host ^ port_part ^ path
            ^ query_part
          else prev.Codex_http_client.scheme ^ "://" ^ host ^ port_part ^ "/"
        in
        headers @ [ ("referer", referer) ]
  | _ -> headers

(* Redirect-following execution over the transport abstraction. *)
let execute_with_redirects ~send ~protect_sensitive_headers
    ?(sensitive_names = []) (request : T.http_request) =
  let rec go redirects (request : T.http_request) =
    match send request with
    | Error e -> Error e
    | Ok response ->
        if not (is_redirect response.T.status) then Ok response
        else
          (match
             List.find_map
               (fun (k, v) ->
                 if String.lowercase_ascii k = "location" then Some v
                 else None)
               response.T.headers
           with
           | None -> Ok response
           | Some location -> (
               match resolve_redirect_url ~current:request.T.url ~location with
               | None -> Ok response
               | Some next_url -> (
                   match
                     redirect_request_shape ~status:response.T.status
                       ~meth:request.T.meth
                   with
                   | None -> Ok response
                   | Some (meth, drop_body) ->
                       (* Upstream order: scheme, then limit, after
                          the next request exists (round-32 fix). *)
                       let scheme =
                         match Codex_http_client.parse_url next_url with
                         | Some parsed -> parsed.Codex_http_client.scheme
                         | None -> ""
                       in
                       if scheme <> "http" && scheme <> "https" then
                         Error
                           ("redirect target uses unsupported URL scheme: "
                           ^ scheme)
                       else if redirects >= max_redirects then
                         Error "too many redirects"
                       else
                       let headers =
                         if drop_body then
                           List.filter
                             (fun (k, _) ->
                               not
                                 (List.mem (String.lowercase_ascii k)
                                    [ "content-type"; "content-length";
                                      "content-encoding";
                                      "transfer-encoding" ]))
                             request.T.headers
                         else request.T.headers
                       in
                       let headers =
                         remove_sensitive_headers ~headers
                           ~previous:request.T.url ~next:next_url
                           ~protect_sensitive_headers ~sensitive_names
                       in
                       let headers =
                         insert_referer ~headers ~previous:request.T.url
                           ~next:next_url
                       in
                       go (redirects + 1)
                         {
                           T.meth;
                           url = next_url;
                           headers;
                           body = (if drop_body then None else request.T.body);
                         })))
  in
  go 0 request

(* ---------- tls_backend_fallback.rs ---------- *)

let max_cached_rustls_destinations = 16

let contains_ci hay needle =
  let hay = String.lowercase_ascii hay in
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  go 0

let has_retryable_tls_error messages =
  let recognized = ref false in
  let blocked = ref false in
  List.iter
    (fun message ->
      if
        List.exists (contains_ci message)
          [ "certificate"; "unknown issuer"; "unknown ca"; "untrusted";
            "self signed"; "self-signed"; "hostname"; "expired"; "revoked" ]
      then blocked := true;
      if
        contains_ci message "bad protocol version"
        || contains_ci message "tlsv1 alert protocol version"
        || contains_ci message "(os error -2146893054)"
        || contains_ci message "0x80090302"
      then recognized := true)
    messages;
  !recognized && not !blocked

let should_retry_with_rustls ~is_connect ~is_timeout ~error_messages =
  is_connect && (not is_timeout) && has_retryable_tls_error error_messages

type destination_route = { host : string; port : int; route : string }

let destination_route_of_url url route =
  match Codex_http_client.parse_url url with
  | Some parsed when parsed.Codex_http_client.scheme = "https" -> (
      match parsed.Codex_http_client.host with
      | Some host ->
          Some
            {
              host = String.lowercase_ascii host;
              port = Option.value parsed.Codex_http_client.port ~default:443;
              route;
            }
      | None -> None)
  | _ -> None

type rustls_client_cache = { mutable destinations : destination_route list }

let rustls_cache_create () = { destinations = [] }

let rustls_cache_requires cache url route =
  match destination_route_of_url url route with
  | Some destination -> List.mem destination cache.destinations
  | None -> false

let rustls_cache_remember cache url route =
  match destination_route_of_url url route with
  | None -> ()
  | Some destination ->
      if List.mem destination cache.destinations then ()
      else (
        (if
           List.length cache.destinations >= max_cached_rustls_destinations
         then
           match cache.destinations with
           | _ :: rest -> cache.destinations <- rest
           | [] -> ());
        cache.destinations <- cache.destinations @ [ destination ])

(* ---------- route_aware_client_pool.rs ---------- *)

let max_cached_routes = 16

type route_pool = { mutable routes : string list }

let route_pool_create () = { routes = [] }

let route_pool_client_for pool route =
  if List.mem route pool.routes then route
  else (
    (if List.length pool.routes >= max_cached_routes then
       match pool.routes with
       | _ :: rest -> pool.routes <- rest
       | [] -> ());
    pool.routes <- pool.routes @ [ route ];
    route)

type route_failure_class =
  | Route_connect
  | Route_timeout
  | Route_builder
  | Route_body
  | Route_request
  | Route_status of int

(* ---------- native_roots.rs ---------- *)

let native_roots_fresh_read ?(getenv = Sys.getenv_opt) () =
  getenv "SSL_CERT_FILE" <> None || getenv "SSL_CERT_DIR" <> None

let system_ca_bundle_candidates =
  [ "/etc/ssl/certs/ca-certificates.crt"; "/etc/pki/tls/certs/ca-bundle.crt";
    "/etc/ssl/cert.pem"; "/etc/pki/tls/cert.pem";
    "/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem" ]

let load_native_roots ?(getenv = Sys.getenv_opt) () =
  let explicit =
    match getenv "SSL_CERT_FILE" with
    | Some path when path <> "" -> Some path
    | _ -> None
  in
  let candidates =
    match explicit with
    | Some path -> [ path ]
    | None -> system_ca_bundle_candidates
  in
  List.find_map
    (fun path ->
      try
        let ic = open_in_bin path in
        let text =
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () -> really_input_string ic (in_channel_length ic))
        in
        let count = ref 0 in
        let needle = "-----BEGIN CERTIFICATE-----" in
        let n = String.length text and m = String.length needle in
        for i = 0 to n - m do
          if String.sub text i m = needle then incr count
        done;
        Some (path, !count)
      with _ -> None)
    candidates

(* HTTP/2 policy surface: prior-knowledge and ALPN selection are
   decided here; the sqrequest engine speaks HTTP/1.1, so an h2
   preference degrades to h1 on the wire (registered in
   COVERAGE.md as an engine limitation, not a policy gap). *)
type http_version_preference = Http1_only | Http2_prior_knowledge | Alpn_h2_h1

let negotiate_http_version preference ~server_supports_h2 =
  match preference with
  | Http1_only -> "http/1.1"
  | Http2_prior_knowledge -> if server_supports_h2 then "h2" else "http/1.1"
  | Alpn_h2_h1 -> if server_supports_h2 then "h2" else "http/1.1"

(* ---------- route_aware_client_pool.rs execution ---------- *)

module H = Codex_http_client

(* redirect_request (route_aware_redirect.rs): 301/302 POST and
   303 (except HEAD) become GET with the body and its headers
   dropped; other redirects replay the original request at the
   new URL, so a non-replayable body is not followed at all,
   whatever the target scheme.  Version and timeout ride along
   in both arms. *)
type replay_request = {
  replay_request : T.http_request;
  replay_version : string;
  replay_timeout_ms : int64 option;
}

type redirected_request = {
  redirected_request : T.http_request;
  redirected_version : string;
  redirected_timeout_ms : int64 option;
}

let redirect_request ~status ~meth ~headers ~version ~timeout_ms ~replay
    ~next_url =
  let shape = redirect_request_shape ~status ~meth in
  match shape with
  | None -> None
  | Some (next_meth, true) ->
      let headers =
        List.filter
          (fun (k, _) ->
            not
              (List.mem (String.lowercase_ascii k)
                 [
                   "content-type"; "content-length"; "content-encoding";
                   "transfer-encoding";
                 ]))
          headers
      in
      Some
        {
          redirected_request =
            { T.meth = next_meth; url = next_url; headers; body = None };
          redirected_version = version;
          redirected_timeout_ms = timeout_ms;
        }
  | Some (_, false) -> (
      match replay with
      | None -> None
      | Some replay ->
          Some
            {
              redirected_request =
                { replay.replay_request with T.url = next_url };
              redirected_version = replay.replay_version;
              redirected_timeout_ms = replay.replay_timeout_ms;
            })

(* configure_builder_for_resolved_route: TransportDefault
   leaves the builder alone, Direct disables proxies, and a
   concrete proxy must parse as an http/https proxy URL
   (reqwest is built without the socks feature, so a socks
   proxy is an invalid configuration, never dialed).  The
   failure carries only the route class, never the proxy URL. *)
type build_route_error =
  | Invalid_proxy_config of H.client_route_class

let proxy_url_is_valid proxy_url =
  match H.parse_url proxy_url with
  | Some u ->
      (u.H.scheme = "http" || u.H.scheme = "https") && u.H.host <> None
  | None -> false

let configure_builder_for_resolved_route ~route_class route builder =
  match route with
  | H.Transport_default | H.Direct -> Ok builder
  | H.Proxy { url; _ } ->
      if proxy_url_is_valid url then Ok builder
      else Error (Invalid_proxy_config route_class)

type route_send_error =
  | Send_connect of string
  | Send_timeout
  | Send_request of string

type route_aware_error =
  | Pool_build of build_route_error
  | Pool_timeout
  | Pool_request of route_send_error
  | Unsupported_redirect_scheme of string
  | Too_many_redirects

let route_aware_error_is_timeout = function
  | Pool_timeout | Pool_request Send_timeout -> true
  | _ -> false

let route_aware_error_is_connect = function
  | Pool_request (Send_connect _) -> true
  | _ -> false

let route_aware_error_to_string = function
  | Pool_build (Invalid_proxy_config _) ->
      "invalid proxy configuration for route"
  | Pool_timeout -> "request timed out"
  | Pool_request (Send_connect message) -> message
  | Pool_request Send_timeout -> "request timed out"
  | Pool_request (Send_request message) -> message
  | Unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Too_many_redirects -> "too many redirects"

(* TransportError classification at the pool boundary: route
   construction failures are build errors, connect failures
   stay connection errors, everything else is a request error.
   Messages never carry the request URL (sanitized below). *)
type transport_error_class =
  | Transport_build
  | Transport_connection of string
  | Transport_other of string

let classify_transport_error error =
  match error with
  | Pool_build _ -> Transport_build
  | Pool_request (Send_connect message) -> Transport_connection message
  | other -> Transport_other (route_aware_error_to_string other)

let replace_all ~needle ~replacement haystack =
  if needle = "" then haystack
  else
    let n = String.length needle and h = String.length haystack in
    let buf = Buffer.create h in
    let rec go i =
      if i + n <= h && String.sub haystack i n = needle then begin
        Buffer.add_string buf replacement;
        go (i + n)
      end
      else if i < h then begin
        Buffer.add_char buf haystack.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

(* Error text from the sending engine must not echo request
   URLs or their query strings back into logs or callers. *)
let sanitize_error_message ~urls message =
  List.fold_left
    (fun message url ->
      let message = replace_all ~needle:url ~replacement:"<url>" message in
      match String.index_opt url '?' with
      | Some i ->
          let query =
            String.sub url i (String.length url - i)
          in
          replace_all ~needle:query ~replacement:"" message
      | None -> message)
    message urls

let sanitize_route_send_error ~urls = function
  | Send_connect message ->
      Send_connect (sanitize_error_message ~urls message)
  | Send_timeout -> Send_timeout
  | Send_request message ->
      Send_request (sanitize_error_message ~urls message)

(* Default sending engine for a resolved route: the native
   engine with the route pinned for this hop and redirects
   left to the pool; shapes the native engine cannot serve
   fall back to sqrequest only for Transport_default, where
   the transport owns proxy selection.  A concrete route is
   never silently dropped. *)
let route_aware_default_send route (request : T.http_request) =
  let body = Buffer.create 4096 in
  let fallback _ =
    Error
      (Codex_native_http.Transport_error
         "request shape cannot be served on the resolved route")
  in
  match
    Codex_native_http.send_streaming_idle_with_route ~route_override:route
      ~follow_redirects:false ~idle_timeout_ms:0
      ~activity:Unix.gettimeofday ~fallback
      {
        Codex_native_http.meth = request.T.meth;
        url = request.T.url;
        headers = request.T.headers;
        body = request.T.body;
        client_identity = None;
      }
      ~on_head:(fun _ _ -> ()) (Buffer.add_string body)
  with
  | Some (Ok (status, headers)) ->
      Ok { T.status; headers; body = Buffer.contents body }
  | Some (Error Codex_native_http.Idle_timeout) -> Error Send_timeout
  | Some (Error (Codex_native_http.Connection_failed message)) ->
      Error (Send_connect message)
  | Some (Error (Codex_native_http.Transport_error message)) ->
      Error (Send_request message)
  | None -> (
      match route with
      | H.Transport_default -> (
          match T.Sqrequest_transport.send request with
          | Ok response -> Ok response
          | Error message -> Error (Send_request message))
      | H.Direct | H.Proxy _ ->
          Error
            (Send_request
               "request shape cannot be served on the resolved route"))

type route_aware_pool = {
  pool_factory : H.http_client_factory;
  pool_route_class : H.client_route_class;
  pool_getenv : string -> string option;
  pool_platform_resolve :
    string -> Codex_platform_proxy.request_origin ->
    Codex_platform_proxy.system_proxy_decision;
  pool_send :
    H.outbound_proxy_route -> T.http_request ->
    (T.http_response, route_send_error) result;
  pool_default_headers : (string * string) list;
  pool_request_logging : bool;
  pool_log : string -> unit;
  pool_protect_sensitive_headers : bool;
  pool_sensitive_names : string list;
}

let route_aware_pool_create ~factory ~route_class
    ?(getenv = Sys.getenv_opt)
    ?(platform_resolve =
      Codex_platform_proxy.linux_platform.resolve_system_proxy)
    ?(send = route_aware_default_send) ?(default_headers = [])
    ?(request_logging = true) ?(log = fun _ -> ())
    ?(protect_sensitive_headers = false) ?(sensitive_names = []) () =
  {
    pool_factory = factory;
    pool_route_class = route_class;
    pool_getenv = getenv;
    pool_platform_resolve = platform_resolve;
    pool_send = send;
    pool_default_headers = default_headers;
    pool_request_logging = request_logging;
    pool_log = log;
    pool_protect_sensitive_headers = protect_sensitive_headers;
    pool_sensitive_names = sensitive_names;
  }

let apply_default_headers headers defaults =
  let present name =
    List.exists
      (fun (k, _) -> String.lowercase_ascii k = String.lowercase_ascii name)
      headers
  in
  headers
  @ List.filter (fun (name, _) -> not (present name)) defaults

(* Pool execution: the route is resolved for the exact URL of
   every hop (redirect targets included), credentials are
   stripped cross-origin and Proxy-Authorization is dropped
   whenever the route changes, and only the final outcome is
   logged, against the initial URL, without redirect targets
   or error text. *)
let route_aware_pool_execute pool ?(replayable = true)
    (request : T.http_request) =
  let initial_method = request.T.meth in
  let initial_url = request.T.url in
  let log_completed status =
    if pool.pool_request_logging then
      pool.pool_log
        (Printf.sprintf
           "Request completed method=%s url=%s status=%d" initial_method
           initial_url status)
  in
  let log_failed error =
    if pool.pool_request_logging then
      pool.pool_log
        (Printf.sprintf
           "Request failed method=%s url=%s status=none is_timeout=%b \
            is_connect=%b"
           initial_method initial_url
           (route_aware_error_is_timeout error)
           (route_aware_error_is_connect error))
  in
  let rec go redirects previous_route (request : T.http_request) =
    let route =
      Codex_platform_proxy.resolve_proxy_route_with
        ~getenv:pool.pool_getenv
        ~platform_resolve:pool.pool_platform_resolve
        pool.pool_factory.H.outbound_proxy_policy request.T.url
    in
    match
      configure_builder_for_resolved_route
        ~route_class:pool.pool_route_class route
        H.default_http_client_builder
    with
    | Error build_error -> Error (Pool_build build_error)
    | Ok _ ->
        let headers =
          apply_default_headers request.T.headers
            pool.pool_default_headers
        in
        let headers =
          match previous_route with
          | Some previous when previous <> route ->
              List.filter
                (fun (k, _) ->
                  String.lowercase_ascii k <> "proxy-authorization")
                headers
          | _ -> headers
        in
        let request = { request with T.headers } in
        (match pool.pool_send route request with
         | Error send_error ->
             let error =
               Pool_request
                 (sanitize_route_send_error
                    ~urls:[ initial_url; request.T.url ] send_error)
             in
             log_failed error;
             Error error
         | Ok response ->
             let location =
               if is_redirect response.T.status then
                 List.find_map
                   (fun (k, v) ->
                     if String.lowercase_ascii k = "location" then Some v
                     else None)
                   response.T.headers
               else None
             in
             let next =
               match location with
               | None -> None
               | Some location -> (
                   match
                     resolve_redirect_url ~current:request.T.url ~location
                   with
                   | None -> None
                   | Some next_url ->
                       redirect_request ~status:response.T.status
                         ~meth:request.T.meth ~headers:request.T.headers
                         ~version:"HTTP/1.1" ~timeout_ms:None
                         ~replay:
                           (if replayable then
                              Some
                                {
                                  replay_request = request;
                                  replay_version = "HTTP/1.1";
                                  replay_timeout_ms = None;
                                }
                            else None)
                         ~next_url)
             in
             (match next with
              | None ->
                  log_completed response.T.status;
                  Ok response
              | Some redirected ->
                  let next_request = redirected.redirected_request in
                  let scheme =
                    match H.parse_url next_request.T.url with
                    | Some parsed -> parsed.H.scheme
                    | None -> ""
                  in
                  if scheme <> "http" && scheme <> "https" then
                    Error (Unsupported_redirect_scheme scheme)
                  else if redirects >= max_redirects then
                    Error Too_many_redirects
                  else
                    let headers =
                      remove_sensitive_headers
                        ~headers:next_request.T.headers
                        ~previous:request.T.url ~next:next_request.T.url
                        ~protect_sensitive_headers:
                          pool.pool_protect_sensitive_headers
                        ~sensitive_names:pool.pool_sensitive_names
                    in
                    let headers =
                      insert_referer ~headers ~previous:request.T.url
                        ~next:next_request.T.url
                    in
                    go (redirects + 1) (Some route)
                      { next_request with T.headers }))
  in
  go 0 None request

(* Streaming execution follows the same routed redirect path;
   the body is collected at this boundary. *)
let route_aware_pool_stream pool ?replayable request =
  route_aware_pool_execute pool ?replayable request
