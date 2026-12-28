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

module HC = Codex_http_client

(* prepare_encoded_json: a prepared body is already the wire
   bytes; otherwise compression applies once and JSON content
   type is added only when absent. *)
let prepare_encoded_json headers compression
    (body : HC.encoded_json_body) =
  if body.HC.encoded_prepared then Ok (headers, Some body.HC.encoded_bytes)
  else
    match compression with
    | HC.No_compression ->
        let headers =
          if has_header headers "content-type" then headers
          else headers @ [ ("content-type", "application/json") ]
        in
        Ok (headers, Some body.HC.encoded_bytes)
    | HC.Zstd ->
        if has_header headers "content-encoding" then
          Error
            "request compression was requested but content-encoding is \
             already set"
        else
          let compressed = zstd_compress body.HC.encoded_bytes in
          let headers = headers @ [ ("content-encoding", "zstd") ] in
          let headers =
            if has_header headers "content-type" then headers
            else headers @ [ ("content-type", "application/json") ]
          in
          Ok (headers, Some compressed)

(* prepare_wire_body: private JSON is allowed here; only the
   public prepare_body_for_send refuses it. *)
let prepare_wire_body (request : HC.request) =
  match request.HC.body with
  | HC.Raw_body raw ->
      if request.HC.compression <> HC.No_compression then
        Error "request compression cannot be used with raw bodies"
      else Ok (request.HC.headers, Some raw)
  | HC.No_body -> Ok (request.HC.headers, None)
  | HC.Json_body json ->
      prepare_encoded_json request.HC.headers request.HC.compression
        (HC.encoded_json_encode json)
  | HC.Encoded_json_body body ->
      prepare_encoded_json request.HC.headers request.HC.compression body

let prepare_body_for_send (request : HC.request) =
  if HC.request_has_private_body request.HC.body then
    Error "private JSON requires Request::into_prepared"
  else prepare_wire_body request

type prepared_request_body = {
  prepared_headers : (string * string) list;
  prepared_body : string option;
}

let prepared_request_body_debug prepared =
  Printf.sprintf "PreparedRequestBody { headers: [%s], body: %s }"
    (String.concat ", "
       (List.map
          (fun (name, value) -> name ^ ": " ^ value)
          prepared.prepared_headers))
    (match prepared.prepared_body with
    | None -> "None"
    | Some body -> "Some(" ^ HC.rust_bytes_debug body ^ ")")

(* into_prepared: prepare once and store the exact wire bytes
   so retries/signing reuse them.  Trace bytes retain the
   canonical JSON for private bodies, and for compressed
   bodies when trace logging is enabled; omitted bodies keep
   no trace form. *)
let request_into_prepared ?(trace_enabled = false) (request : HC.request) =
  let is_json =
    match request.HC.body with
    | HC.Json_body _ | HC.Encoded_json_body _ -> true
    | HC.Raw_body _ | HC.No_body -> false
  in
  let omit_from_logs =
    match request.HC.body with
    | HC.Encoded_json_body body -> body.HC.encoded_omit_from_logs
    | _ -> false
  in
  let private_trace =
    match request.HC.body with
    | HC.Encoded_json_body body when body.HC.encoded_private ->
        body.HC.encoded_trace_bytes
    | _ -> None
  in
  let private_body = private_trace <> None in
  let trace_bytes =
    if private_body then private_trace
    else if
      (not omit_from_logs)
      && request.HC.compression <> HC.No_compression && trace_enabled
    then
      match request.HC.body with
      | HC.Json_body json -> Some (Codex_json.to_string json)
      | HC.Encoded_json_body body -> Some body.HC.encoded_bytes
      | HC.Raw_body _ | HC.No_body -> None
    else None
  in
  match prepare_wire_body request with
  | Error _ as error -> error
  | Ok (headers, body) ->
      Ok
        {
          request with
          HC.headers;
          HC.body =
            (match (is_json, body) with
            | true, Some bytes ->
                HC.Encoded_json_body
                  {
                    HC.encoded_bytes = bytes;
                    HC.encoded_trace_bytes = trace_bytes;
                    HC.encoded_prepared = true;
                    HC.encoded_private = private_body;
                    HC.encoded_omit_from_logs = omit_from_logs;
                  }
            | false, Some raw -> HC.Raw_body raw
            | _, None -> HC.No_body);
          HC.compression = HC.No_compression;
        }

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
  if
    U.starts_with ~prefix:"http://" location
    || U.starts_with ~prefix:"https://" location
    ||
    (* any other absolute scheme surfaces verbatim so the
       caller can reject it as unsupported, never as a path *)
    (match String.index_opt location ':' with
    | Some i ->
        i > 0
        && String.length location > i + 2
        && String.sub location (i + 1) 2 = "//"
    | None -> false)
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
  | Pool_build_custom_ca of H.build_custom_ca_error
  | Pool_timeout
  | Pool_request of route_send_error
  | Pool_policy of H.network_policy_denied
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
  | Pool_build_custom_ca error -> H.build_custom_ca_error_to_string error
  | Pool_timeout -> "request timed out"
  | Pool_request (Send_connect message) -> message
  | Pool_request Send_timeout -> "request timed out"
  | Pool_request (Send_request message) -> message
  | Pool_policy denied -> H.network_policy_denied_to_string denied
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
  | Pool_policy denied ->
      Transport_other (H.network_policy_denied_to_string denied)
  | Pool_build _ | Pool_build_custom_ca _ -> Transport_build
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
  | Some (Error (Codex_native_http.Response_too_large max_bytes)) ->
      Error
        (Send_request
           (Printf.sprintf "response body exceeds the %d byte limit"
              max_bytes))
  | Some (Error (Codex_native_http.Policy_denied denied)) ->
      Error (Send_request (H.network_policy_denied_to_string denied))
  | Some (Error Codex_native_http.Deadline_timeout) -> Error Send_timeout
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
  pool_network_policy : H.network_policy option;
  pool_route_resolver :
    (string -> (H.outbound_proxy_route, route_send_error) result) option;
  pool_redirect_tracking : bool ref option;
  pool_follow_redirects : bool;
  pool_tls_fallback : bool;
  pool_legacy_ca_fallback : bool;
  pool_direct_proxy : bool;
  pool_unix_socket : string option;
  pool_send_rustls :
    (H.outbound_proxy_route -> T.http_request ->
     (T.http_response, route_send_error) result)
    option;
  pool_build_hook : (unit -> unit) option;
  pool_clients : route_pool;
  pool_rustls : rustls_client_cache;
  pool_rustls_routes : string list ref;
  pool_build_mutex : Mutex.t;
  pool_unix_conn : (Unix.file_descr * (int * int)) option ref;
}

type selected_tls_backend =
  | Selected_native
  | Selected_rustls
  | Selected_transport_default

let route_key = function
  | H.Transport_default -> "transport-default"
  | H.Direct -> "direct"
  | H.Proxy { url; _ } -> "proxy:" ^ url

let route_aware_error_failure_class = function
  | Pool_request (Send_connect message) | Pool_request (Send_request message) ->
      let m = String.lowercase_ascii message in
      if
        contains_ci m "407" || contains_ci m "proxy authentication"
        || contains_ci m "proxy-authenticate"
      then Some H.Proxy_authentication_required
      else if
        List.exists (contains_ci m)
          [ "certificate"; "untrusted"; "self-signed"; "self signed";
            "unknown issuer"; "tls"; "ssl"; "handshake" ]
      then Some H.Tls_error
      else None
  | Pool_timeout | Pool_request Send_timeout -> Some H.Connect_timeout
  | Pool_build _ -> Some H.Invalid_proxy_config
  | _ -> None

(* without_url: strip any URL token and signed query values
   from error text before it reaches callers or logs. *)
let strip_url_tokens message =
  String.split_on_char ' ' message
  |> List.map (fun token ->
         if contains_ci token "://" then "<url>"
         else if contains_ci token "sig=" then
           match String.index_opt token '?' with
           | Some i -> String.sub token 0 i
           | None -> "<redacted>"
         else token)
  |> String.concat " "

let route_aware_error_without_url = function
  | Pool_request (Send_connect message) ->
      Pool_request (Send_connect (strip_url_tokens message))
  | Pool_request (Send_request message) ->
      Pool_request (Send_request (strip_url_tokens message))
  | other -> other

let pool_cached_route_count pool = List.length pool.pool_clients.routes
let pool_cached_routes pool = pool.pool_clients.routes

let pool_requires_rustls pool url route =
  rustls_cache_requires pool.pool_rustls url (route_key route)

let pool_rustls_client_for_route pool route =
  List.mem (route_key route) !(pool.pool_rustls_routes)

let pool_remember_rustls pool url route =
  rustls_cache_remember pool.pool_rustls url (route_key route);
  if not (pool_rustls_client_for_route pool route) then
    pool.pool_rustls_routes := route_key route :: !(pool.pool_rustls_routes)

let route_aware_pool_create ~factory ~route_class
    ?(getenv = Sys.getenv_opt)
    ?(platform_resolve =
      Codex_platform_proxy.linux_platform.resolve_system_proxy)
    ?(send = route_aware_default_send) ?(default_headers = [])
    ?(request_logging = true) ?(log = fun _ -> ())
    ?(protect_sensitive_headers = false) ?(sensitive_names = [])
    ?network_policy ?route_resolver ?redirect_tracking
    ?(follow_redirects = true) ?(tls_backend_fallback = false)
    ?(legacy_custom_ca_fallback = false) ?(direct_proxy = false)
    ?unix_socket ?send_rustls ?build_hook () =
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
    pool_network_policy = network_policy;
    pool_route_resolver = route_resolver;
    pool_redirect_tracking = redirect_tracking;
    pool_follow_redirects = follow_redirects;
    pool_tls_fallback = tls_backend_fallback;
    pool_legacy_ca_fallback = legacy_custom_ca_fallback;
    pool_direct_proxy = direct_proxy;
    pool_unix_socket = unix_socket;
    pool_send_rustls = send_rustls;
    pool_build_hook = build_hook;
    pool_clients = route_pool_create ();
    pool_rustls = rustls_cache_create ();
    pool_rustls_routes = ref [];
    pool_build_mutex = Mutex.create ();
    pool_unix_conn = ref None;
  }

(* Custom-CA gate at client construction: an invalid configured
   bundle is a build error on every route except the legacy
   reqwest-default fallback, which keeps system roots. *)
let pool_validate_custom_ca pool route =
  match H.maybe_build_rustls_client_config ~getenv:pool.pool_getenv () with
  | Ok _ -> Ok ()
  | Error error ->
      if
        pool.pool_legacy_ca_fallback
        && pool.pool_factory.H.outbound_proxy_policy = H.Reqwest_default
        && route = H.Transport_default && not pool.pool_direct_proxy
      then Ok ()
      else Error (Pool_build_custom_ca error)

(* Client construction for a resolved route: CA gate, build
   lane (hook seam for queued transport construction), then
   the bounded route cache.  A destination remembered for
   rustls builds no native client and enters no native cache. *)
let pool_construct_client pool route url =
  match pool_validate_custom_ca pool route with
  | Error _ as error -> error
  | Ok () ->
      Mutex.lock pool.pool_build_mutex;
      (match pool.pool_build_hook with
      | Some hook -> (try hook () with _ -> ())
      | None -> ());
      let backend =
        if pool.pool_tls_fallback && pool_requires_rustls pool url route
        then Selected_rustls
        else begin
          ignore (route_pool_client_for pool.pool_clients (route_key route));
          match route with
          | H.Transport_default -> Selected_transport_default
          | H.Direct | H.Proxy _ -> Selected_native
        end
      in
      Mutex.unlock pool.pool_build_mutex;
      Ok backend

let pool_resolve_route pool url =
  if pool.pool_direct_proxy then Ok H.Direct
  else
    match pool.pool_route_resolver with
    | Some resolver -> (
        match resolver url with
        | Ok route -> Ok route
        | Error send_error -> Error (Pool_request send_error))
    | None ->
        Ok
          (Codex_platform_proxy.resolve_proxy_route_with
             ~getenv:pool.pool_getenv
             ~platform_resolve:pool.pool_platform_resolve
             pool.pool_factory.H.outbound_proxy_policy url)

let pool_client_for_url pool url =
  match pool_resolve_route pool url with
  | Error _ as error -> error
  | Ok route -> (
      match
        configure_builder_for_resolved_route
          ~route_class:pool.pool_route_class route
          H.default_http_client_builder
      with
      | Error build_error -> Error (Pool_build build_error)
      | Ok _ -> (
          match pool_construct_client pool route url with
          | Ok backend -> Ok (route, backend)
          | Error _ as error -> error))

let pool_build_lock_held pool =
  if Mutex.try_lock pool.pool_build_mutex then begin
    Mutex.unlock pool.pool_build_mutex;
    false
  end
  else true

(* with_account_binding: bind the pool's policy to captured
   credentials without widening either; incompatible
   controllers/accounts yield None. *)
let route_aware_pool_with_account_binding pool credentials =
  let caller =
    Option.value pool.pool_network_policy
      ~default:H.network_policy_unmanaged
  in
  match H.policy_with_account_binding caller credentials with
  | None -> None
  | Some bound ->
      Some
        {
          pool with
          pool_network_policy =
            (if H.network_policy_is_managed bound then Some bound else None);
        }

let route_aware_pool_protects_sensitive_headers pool =
  pool.pool_protect_sensitive_headers


let strip_userinfo url =
  match H.parse_url url with
  | Some u when u.H.username <> "" || u.H.password <> None -> (
      match u.H.host with
      | Some host ->
          u.H.scheme ^ "://" ^ host
          ^ (match u.H.port with
            | Some port -> ":" ^ string_of_int port
            | None -> "")
          ^ (if u.H.path = "" then "/" else u.H.path)
          ^ (match u.H.query with Some q -> "?" ^ q | None -> "")
          ^ (match u.H.fragment with Some f -> "#" ^ f | None -> "")
      | None -> url)
  | _ -> url

let base64_std s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create (((String.length s + 2) / 3) * 4) in
  let rec go i =
    if i < String.length s then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < String.length s then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < String.length s then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < String.length s then
           alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < String.length s then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let basic_auth_of_url url =
  match H.parse_url url with
  | Some u when u.H.username <> "" || u.H.password <> None ->
      let user = U.utf8_lossy (U.percent_decode u.H.username) in
      let pass =
        U.utf8_lossy
          (U.percent_decode (Option.value u.H.password ~default:""))
      in
      Some ("Basic " ^ base64_std (user ^ ":" ^ pass))
  | _ -> None

let sanitize_log_url url =
  let url = strip_userinfo url in
  match String.index_opt url '?' with
  | Some i -> String.sub url 0 i
  | None -> (
      match String.index_opt url '#' with
      | Some i -> String.sub url 0 i
      | None -> url)

(* Run a stage under the shared request deadline; a stage that
   overruns reports Pool_timeout and its late result is dropped
   (the caller re-checks the deadline before any send). *)
let with_deadline deadline f =
  match deadline with
  | None -> f ()
  | Some at ->
      if Unix.gettimeofday () >= at then Error Pool_timeout
      else
        let outcome = ref None in
        ignore
          (Thread.create
             (fun () ->
               outcome :=
                 Some
                   (try f ()
                    with exn ->
                      Error
                        (Pool_request
                           (Send_request (Printexc.to_string exn)))))
             ());
        let rec wait () =
          match !outcome with
          | Some result -> result
          | None ->
              if Unix.gettimeofday () >= at then Error Pool_timeout
              else begin
                Thread.delay 0.002;
                wait ()
              end
        in
        wait ()

(* Unix-socket pool send: one authenticated connection is
   reused while the listener identity is unchanged; a replaced
   listener (dev/ino change) forces a fresh connection.  The
   resolver/proxy route is never consulted. *)
let pool_unix_send pool path (request : T.http_request) =
  let identity () =
    let st = Unix.stat path in
    (st.Unix.st_dev, st.Unix.st_ino)
  in
  let connect () =
    let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    Unix.connect fd (Unix.ADDR_UNIX path);
    pool.pool_unix_conn := Some (fd, identity ());
    fd
  in
  try
    let fd =
      match !(pool.pool_unix_conn) with
      | Some (fd, id) when id = identity () -> fd
      | Some (fd, _) ->
          (try Unix.close fd with _ -> ());
          connect ()
      | None -> connect ()
    in
    let target =
      match H.parse_url request.T.url with
      | Some u ->
          (if u.H.path = "" then "/" else u.H.path)
          ^ (match u.H.query with Some q -> "?" ^ q | None -> "")
      | None -> "/"
    in
    let headers =
      List.filter
        (fun (k, _) -> String.lowercase_ascii k <> "proxy-authorization")
        request.T.headers
    in
    let body = Option.value request.T.body ~default:"" in
    let head =
      Printf.sprintf "%s %s HTTP/1.1\r\n" request.T.meth target
      ^ String.concat ""
          (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") headers)
      ^ Printf.sprintf "content-length: %d\r\n\r\n" (String.length body)
      ^ body
    in
    let bytes = Bytes.of_string head in
    let rec write_all off =
      if off < Bytes.length bytes then
        write_all (off + Unix.write fd bytes off (Bytes.length bytes - off))
    in
    write_all 0;
    let buf = Buffer.create 1024 in
    let chunk = Bytes.create 4096 in
    let rec read_more () =
      let text = Buffer.contents buf in
      let complete =
        match
          let n = String.length text in
          let rec find i =
            if i + 4 <= n && String.sub text i 4 = "\r\n\r\n" then Some i
            else if i + 4 <= n then find (i + 1)
            else None
          in
          find 0
        with
        | None -> false
        | Some head_end ->
            let head = String.sub text 0 head_end in
            let length =
              String.split_on_char '\n' head
              |> List.find_map (fun line ->
                     match String.split_on_char ':' line with
                     | name :: rest
                       when String.lowercase_ascii (String.trim name)
                            = "content-length" ->
                         int_of_string_opt
                           (String.trim (String.concat ":" rest))
                     | _ -> None)
              |> Option.value ~default:0
            in
            String.length text >= head_end + 4 + length
      in
      if complete then text
      else
        let read = Unix.read fd chunk 0 (Bytes.length chunk) in
        if read = 0 then text
        else begin
          Buffer.add_subbytes buf chunk 0 read;
          read_more ()
        end
    in
    let text = read_more () in
    let lines = String.split_on_char '\n' text in
    let status =
      match lines with
      | first :: _ -> (
          match String.split_on_char ' ' (String.trim first) with
          | _ :: code :: _ -> Option.value (int_of_string_opt code) ~default:0
          | _ -> 0)
      | [] -> 0
    in
    let body =
      let n = String.length text in
      let rec find i =
        if i + 4 <= n && String.sub text i 4 = "\r\n\r\n" then
          String.sub text (i + 4) (n - i - 4)
        else if i + 4 <= n then find (i + 1)
        else ""
      in
      find 0
    in
    Ok { T.status; headers = []; body }
  with exn ->
    pool.pool_unix_conn := None;
    Error (Send_connect (Printexc.to_string exn))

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
let route_aware_pool_execute pool ?(replayable = true) ?timeout_ms
    ?(private_body = false) (request : T.http_request) =
  let initial_method = request.T.meth in
  let initial_url = request.T.url in
  let deadline =
    Option.map
      (fun ms -> Unix.gettimeofday () +. (float_of_int ms /. 1000.0))
      timeout_ms
  in
  (* URL authentication is built once from the initial URL and
     retained only on same-origin hops; an explicit
     Authorization header always wins. *)
  let initial_auth =
    if has_header request.T.headers "authorization" then None
    else basic_auth_of_url initial_url
  in
  let log_completed status =
    if pool.pool_request_logging then
      pool.pool_log
        (Printf.sprintf
           "Request completed method=%s url=%s status=%d" initial_method
           (sanitize_log_url initial_url) status)
  in
  let log_failed error =
    if pool.pool_request_logging then
      pool.pool_log
        (Printf.sprintf
           "Request failed method=%s url=%s status=none is_timeout=%b \
            is_connect=%b"
           initial_method (sanitize_log_url initial_url)
           (route_aware_error_is_timeout error)
           (route_aware_error_is_connect error))
  in
  (* Route selection runs under the hop permit: revocation
     while a resolver is still deciding cancels the hop
     before any socket opens. *)
  let resolve_route permit url =
    let resolve () =
      if pool.pool_direct_proxy || pool.pool_unix_socket <> None then
        Ok H.Direct
      else
      match pool.pool_route_resolver with
      | Some resolver -> resolver url
      | None ->
          Ok
            (Codex_platform_proxy.resolve_proxy_route_with
               ~getenv:pool.pool_getenv
               ~platform_resolve:pool.pool_platform_resolve
               pool.pool_factory.H.outbound_proxy_policy url)
    in
    match permit with
    | None -> (
        match resolve () with
        | Ok route -> Ok route
        | Error send_error -> Error (Pool_request send_error))
    | Some permit -> (
        match H.network_permit_check permit with
        | Error denied -> Error (Pool_policy denied)
        | Ok () ->
            let outcome = ref None in
            let _thread =
              Thread.create
                (fun () ->
                  outcome :=
                    Some
                      (try resolve ()
                       with exn ->
                         Error (Send_request (Printexc.to_string exn))))
                ()
            in
            let rec wait () =
              match !outcome with
              | Some (Ok route) -> Ok route
              | Some (Error send_error) -> Error (Pool_request send_error)
              | None -> (
                  match H.network_permit_check permit with
                  | Error denied -> Error (Pool_policy denied)
                  | Ok () ->
                      Thread.delay 0.005;
                      wait ())
            in
            wait ())
  in
  let rec go redirects previous_route (request : T.http_request) =
    if redirects > 0 then
      Option.iter (fun tracking -> tracking := true)
        pool.pool_redirect_tracking;
    let permit =
      match pool.pool_network_policy with
      | None -> Ok None
      | Some policy -> (
          match H.network_policy_acquire policy request.T.url with
          | Ok permit -> Ok (Some permit)
          | Error denied -> Error (Pool_policy denied))
    in
    match permit with
    | Error error ->
        log_failed error;
        Error error
    | Ok permit -> (
        match
          with_deadline deadline (fun () ->
              resolve_route permit request.T.url)
        with
        | Error error ->
            log_failed error;
            Error error
        | Ok route -> (
            match
              configure_builder_for_resolved_route
                ~route_class:pool.pool_route_class route
                H.default_http_client_builder
            with
            | Error build_error -> Error (Pool_build build_error)
            | Ok _ -> (
            match
              with_deadline deadline (fun () ->
                  pool_construct_client pool route request.T.url)
            with
            | Error error ->
                log_failed error;
                Error error
            | Ok backend ->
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
        let headers =
          match initial_auth with
          | Some auth
            when same_origin initial_url request.T.url
                 && not (has_header headers "authorization") ->
              headers @ [ ("authorization", auth) ]
          | _ -> headers
        in
        let request =
          { request with T.headers; url = strip_userinfo request.T.url }
        in
        (match
           match permit with
           | Some permit -> H.network_permit_check permit
           | None -> Ok ()
         with
         | Error denied ->
             let error = Pool_policy denied in
             log_failed error;
             Error error
         | Ok () -> (
             let send_once backend =
               match pool.pool_unix_socket with
               | Some path -> pool_unix_send pool path request
               | None -> (
                   match (backend, pool.pool_send_rustls) with
                   | Selected_rustls, Some send_rustls ->
                       send_rustls route request
                   | _ -> pool.pool_send route request)
             in
             let send_result =
               with_deadline deadline (fun () ->
                   match send_once backend with
                   | Ok _ as ok -> ok
                   | Error send_error -> Error (Pool_request send_error))
             in
             let send_result =
               match send_result with
               | Error (Pool_request (Send_connect message))
                 when pool.pool_tls_fallback && backend <> Selected_rustls
                      && replayable
                      && should_retry_with_rustls ~is_connect:true
                           ~is_timeout:false
                           ~error_messages:
                             [ sanitize_error_message
                                 ~urls:[ initial_url; request.T.url ]
                                 message ] -> (
                   match
                     with_deadline deadline (fun () ->
                         match send_once Selected_rustls with
                         | Ok _ as ok -> ok
                         | Error send_error ->
                             Error (Pool_request send_error))
                   with
                   | Ok response ->
                       pool_remember_rustls pool request.T.url route;
                       Ok response
                   | Error _ as error -> error)
               | other -> other
             in
             match send_result with
         | Error Pool_timeout ->
             log_failed Pool_timeout;
             Error Pool_timeout
         | Error (Pool_request send_error) ->
             let error =
               Pool_request
                 (sanitize_route_send_error
                    ~urls:[ initial_url; request.T.url ] send_error)
             in
             log_failed error;
             Error error
         | Error error ->
             log_failed error;
             Error error
         | Ok response
           when response.T.status = 407
                && (match route with H.Proxy _ -> true | _ -> false)
                && (match H.parse_url request.T.url with
                   | Some u -> u.H.scheme = "https"
                   | None -> false) ->
             let error =
               Pool_request
                 (Send_connect "proxy authentication required (407)")
             in
             log_failed error;
             Error error
         | Ok response ->
             let location =
               if
                 is_redirect response.T.status
                 && pool.pool_follow_redirects && not private_body
               then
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
                      { next_request with T.headers }))))))
  in
  go 0 None request

(* retry_with_rustls: an in-flight native failure retries once
   even if another request cached rustls meanwhile; a cached
   rustls failure or a non-replayable request never retries,
   and a failed retry remembers nothing. *)
let pool_retry_with_rustls pool ~route ~selected ~replay error =
  match (selected, replay, error) with
  | Selected_rustls, _, _ | _, None, _ -> Error error
  | _, Some request, Pool_request (Send_connect message)
    when should_retry_with_rustls ~is_connect:true ~is_timeout:false
           ~error_messages:[ strip_url_tokens message ] -> (
      let send =
        match pool.pool_send_rustls with
        | Some send_rustls -> send_rustls
        | None -> pool.pool_send
      in
      match send route request with
      | Ok response ->
          pool_remember_rustls pool request.T.url route;
          Ok response
      | Error send_error -> Error (Pool_request send_error))
  | _ -> Error error

(* Streaming execution follows the same routed redirect path;
   the body is collected at this boundary. *)
let route_aware_pool_stream pool ?replayable ?timeout_ms ?private_body
    request =
  route_aware_pool_execute pool ?replayable ?timeout_ms ?private_body
    request

(* ---------- transport.rs bounded bodies / logging ---------- *)

type transport_error =
  | Transport_http of {
      status : int;
      headers : (string * string) list;
      body : string option;
    }
  | Transport_connection of string
  | Transport_network of string
  | Transport_timeout
  | Transport_response_too_large of int
  | Transport_policy of H.network_policy_denied
  | Transport_build of string

let transport_error_to_string = function
  | Transport_http { status; body; _ } ->
      Printf.sprintf "http %d: %s" status
        (match body with
        | None -> "None"
        | Some body -> "Some(" ^ Printf.sprintf "%S" body ^ ")")
  | Transport_connection message -> "connection failed: " ^ message
  | Transport_network message -> "network error: " ^ message
  | Transport_timeout -> "timeout"
  | Transport_response_too_large max_bytes ->
      Printf.sprintf "response body exceeds the %d byte limit" max_bytes
  | Transport_policy denied -> H.network_policy_denied_to_string denied
  | Transport_build message -> "request build error: " ^ message

let transport_error_debug = function
  | Transport_response_too_large max_bytes ->
      Printf.sprintf "ResponseTooLarge { max_bytes: %d }" max_bytes
  | Transport_policy denied ->
      "Policy("
      ^ (match denied with
        | H.Unavailable -> "Unavailable"
        | H.Destination_denied -> "Destination"
        | H.Revoked -> "Revoked"
        | H.Unsupported_transport -> "UnsupportedTransport")
      ^ ")"
  | Transport_timeout -> "Timeout"
  | Transport_connection message ->
      "Connection(" ^ Printf.sprintf "%S" message ^ ")"
  | Transport_network message ->
      "Network(" ^ Printf.sprintf "%S" message ^ ")"
  | Transport_build message -> "Build(" ^ Printf.sprintf "%S" message ^ ")"
  | Transport_http { status; body; _ } ->
      Printf.sprintf "Http { status: %d, body: %s, .. }" status
        (match body with
        | None -> "None"
        | Some body -> "Some(" ^ Printf.sprintf "%S" body ^ ")")

type http_transport = {
  transport_policy : H.network_policy option;
  transport_request_logging : bool;
  transport_log : string -> unit;
  transport_route : H.outbound_proxy_route option;
}

let http_transport_create ?policy ?(request_logging = true)
    ?(log = fun _ -> ()) ?route () =
  {
    transport_policy = policy;
    transport_request_logging = request_logging;
    transport_log = log;
    transport_route = route;
  }

(* without_request_logging returns a copy; the original keeps
   logging (client.rs RequestLogging is per-client state). *)
let transport_without_request_logging transport =
  { transport with transport_request_logging = false }

let transport_request_logging_enabled transport =
  transport.transport_request_logging

let trace_transport_request transport (request : H.request) =
  if transport.transport_request_logging then
    transport.transport_log
      (Printf.sprintf "%s to %s: %s" request.H.meth request.H.url
         (H.request_body_for_trace request))

(* reqwest Response::text decoding: charset label wins,
   BOM sniffing strips a UTF-8 BOM, unknown labels fall back
   to UTF-8 lossy. *)
let decode_text_body headers body =
  let content_type =
    List.find_map
      (fun (name, value) ->
        if String.lowercase_ascii name = "content-type" then Some value
        else None)
      headers
  in
  let charset =
    match content_type with
    | None -> None
    | Some value ->
        String.split_on_char ';' value
        |> List.find_map (fun part ->
               match String.split_on_char '=' (String.trim part) with
               | [ name; label ]
                 when String.lowercase_ascii (String.trim name) = "charset" ->
                   let label = String.trim label in
                   let label =
                     if
                       String.length label >= 2
                       && label.[0] = '"'
                       && label.[String.length label - 1] = '"'
                     then String.sub label 1 (String.length label - 2)
                     else label
                   in
                   Some (String.lowercase_ascii label)
               | _ -> None)
  in
  let utf8_bom = "\xef\xbb\xbf" in
  match charset with
  | Some ("windows-1252" | "iso-8859-1" | "latin1") ->
      let buf = Buffer.create (String.length body) in
      let windows_1252_high =
        [|
          0x20ac; 0x0081; 0x201a; 0x0192; 0x201e; 0x2026; 0x2020; 0x2021;
          0x02c6; 0x2030; 0x0160; 0x2039; 0x0152; 0x008d; 0x017d; 0x008f;
          0x0090; 0x2018; 0x2019; 0x201c; 0x201d; 0x2022; 0x2013; 0x2014;
          0x02dc; 0x2122; 0x0161; 0x203a; 0x0153; 0x009d; 0x017e; 0x0178;
        |]
      in
      String.iter
        (fun c ->
          let code = Char.code c in
          let cp =
            if code >= 0x80 && code < 0xa0 then
              windows_1252_high.(code - 0x80)
            else code
          in
          if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
          else if cp < 0x800 then begin
            Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
            Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
          end
          else begin
            Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
            Buffer.add_char buf
              (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
            Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
          end)
        body;
      Buffer.contents buf
  | _ ->
      let body =
        if
          String.length body >= 3
          && String.sub body 0 3 = utf8_bom
        then String.sub body 3 (String.length body - 3)
        else body
      in
      U.utf8_lossy body

let is_success_status status = status >= 200 && status < 300

(* Shared execute/stream core.  The limit counts observed
   body bytes on success and error responses alike; a
   declared length is only an early-rejection check.  A
   stream setup deadline ends at successful headers, or
   after the error body; policy revocation stops a stalled
   body through the native abort poll. *)
let transport_send transport (request : H.request) ~deadline_ms ~collect
    ~on_chunk =
  (* Fixed transport preserves URL authentication: userinfo
     becomes Basic only when no explicit Authorization rides,
     and never reaches the wire. *)
  let request =
    match basic_auth_of_url request.H.url with
    | Some auth when not (has_header request.H.headers "authorization") ->
        {
          request with
          H.url = strip_userinfo request.H.url;
          headers = request.H.headers @ [ ("authorization", auth) ];
        }
    | Some _ -> { request with H.url = strip_userinfo request.H.url }
    | None -> request
  in
  trace_transport_request transport request;
  match prepare_wire_body request with
  | Error message -> Error (Transport_build message)
  | Ok (headers, body) -> (
      let permit =
        match transport.transport_policy with
        | None -> Ok None
        | Some policy -> (
            match H.network_policy_acquire policy request.H.url with
            | Ok permit -> Ok (Some permit)
            | Error denied -> Error (Transport_policy denied))
      in
      match permit with
      | Error _ as error -> error
      | Ok permit ->
          let limit =
            Option.map Int64.to_int request.H.response_body_limit_bytes
          in
          let head = ref None in
          let remaining = ref limit in
          let collected = Buffer.create 1024 in
          let started = Unix.gettimeofday () in
          let deadline =
            Option.map
              (fun ms -> started +. (float_of_int ms /. 1000.0))
              deadline_ms
          in
          let timeout_deadline =
            Option.map
              (fun ms ->
                started +. (Int64.to_float ms /. 1000.0))
              request.H.timeout_ms
          in
          let abort_check () =
            let now = Unix.gettimeofday () in
            match permit with
            | Some permit -> (
                match H.network_permit_check permit with
                | Error denied ->
                    Some (Codex_native_http.Policy_denied denied)
                | Ok () -> None)
            | None -> None
            |> function
            | Some _ as abort -> abort
            | None -> (
                match timeout_deadline with
                | Some at when now >= at ->
                    Some Codex_native_http.Idle_timeout
                | _ -> (
                    match deadline with
                    | Some at when now >= at -> (
                        match !head with
                        | Some (status, _) when is_success_status status ->
                            None
                        | _ -> Some Codex_native_http.Deadline_timeout)
                    | _ -> None))
          in
          let on_response_head status headers =
            let redirect_hop =
              is_redirect status
              && List.exists
                   (fun (name, _) ->
                     String.lowercase_ascii name = "location")
                   headers
            in
            if not redirect_hop then begin
              head := Some (status, headers);
              (match abort_check () with
              | Some error -> raise (Codex_native_http.Abort_stream error)
              | None -> ());
              (match limit with
              | Some max_bytes ->
                  let chunked =
                    match
                      List.find_map
                        (fun (name, value) ->
                          if String.lowercase_ascii name = "transfer-encoding"
                          then Some value
                          else None)
                        headers
                    with
                    | Some value ->
                        String.lowercase_ascii (String.trim value) = "chunked"
                    | None -> false
                  in
                  if not chunked then
                    (match
                      List.find_map
                        (fun (name, value) ->
                          if String.lowercase_ascii name = "content-length"
                          then int_of_string_opt (String.trim value)
                          else None)
                        headers
                    with
                    | Some length when length > max_bytes ->
                        raise
                          (Codex_native_http.Abort_stream
                             (Codex_native_http.Response_too_large max_bytes))
                    | _ -> ())
              | None -> ())
            end
          in
          let deliver chunk =
            match !head with
            | None -> ()
            | Some (status, _) ->
                (match abort_check () with
                | Some error ->
                    raise (Codex_native_http.Abort_stream error)
                | None -> ());
                (match !remaining with
                | Some left ->
                    if String.length chunk > left then
                      raise
                        (Codex_native_http.Abort_stream
                           (Codex_native_http.Response_too_large
                              (Option.get limit)))
                    else remaining := Some (left - String.length chunk)
                | None -> ());
                if is_success_status status then begin
                  if collect then Buffer.add_string collected chunk
                  else on_chunk chunk
                end
                else Buffer.add_string collected chunk
          in
          let fallback _ =
            Error
              (Codex_native_http.Transport_error
                 "request shape cannot be served by the native engine")
          in
          let result =
            Codex_native_http.send_streaming_idle_with_route
              ?route_override:transport.transport_route
              ~follow_redirects:true ~on_response_head ~abort_check
              ~idle_timeout_ms:0 ~activity:Unix.gettimeofday ~fallback
              {
                Codex_native_http.meth = request.H.meth;
                url = request.H.url;
                headers;
                body;
                client_identity = None;
              }
              ~on_head:(fun _ _ -> ()) deliver
          in
          let error_http status headers body =
            Error (Transport_http { status; headers; body })
          in
          match result with
          | Some (Ok (status, headers)) ->
              if is_success_status status then
                Ok (status, headers, Buffer.contents collected)
              else
                let raw = Buffer.contents collected in
                let body =
                  if collect then
                    (* execute: strict UTF-8, invalid is None *)
                    if U.utf8_is_valid raw then Some raw else None
                  else Some (decode_text_body headers raw)
                in
                error_http status headers body
          | Some (Error (Codex_native_http.Response_too_large max_bytes)) ->
              Error (Transport_response_too_large max_bytes)
          | Some (Error (Codex_native_http.Policy_denied denied)) ->
              Error (Transport_policy denied)
          | Some (Error Codex_native_http.Deadline_timeout) -> (
              match !head with
              | Some (status, headers) when not (is_success_status status) ->
                  error_http status headers None
              | _ -> Error Transport_timeout)
          | Some (Error Codex_native_http.Idle_timeout) ->
              Error Transport_timeout
          | Some (Error (Codex_native_http.Connection_failed message)) ->
              Error (Transport_connection message)
          | Some (Error (Codex_native_http.Transport_error message)) -> (
              match !head with
              | Some (status, headers)
                when (not (is_success_status status))
                     && (limit <> None || not collect) ->
                  (* A failed diagnostic body must not hide HTTP
                     auth/retry semantics when bounded or
                     streaming; unbounded buffered execute keeps
                     the network classification. *)
                  error_http status headers None
              | _ -> Error (Transport_network message))
          | None ->
              Error
                (Transport_network
                   "request shape cannot be served by the native engine"))

let transport_execute transport request =
  match
    transport_send transport request ~deadline_ms:None ~collect:true
      ~on_chunk:(fun _ -> ())
  with
  | Ok (status, headers, body) -> Ok { H.status; headers; body }
  | Error _ as error -> error

(* Streaming: success chunks are delivered as they arrive;
   error statuses collect the (bounded) diagnostic body and
   return Transport_http before any chunk is delivered. *)
let transport_stream ?deadline_ms transport request ~on_chunk =
  match
    transport_send transport request ~deadline_ms ~collect:false ~on_chunk
  with
  | Ok (status, headers, _) -> Ok (status, headers)
  | Error _ as error -> error

include Codex_http_request_builder

let pool_request_builder pool meth url =
  request_builder_create
    ~protects_sensitive:pool.pool_protect_sensitive_headers meth url

(* ---------- tls_backend_fallback.rs cache introspection ---------- *)

let rustls_cache_destination_count cache =
  List.length cache.destinations

let rustls_cache_route_client_count cache =
  List.fold_left
    (fun routes destination ->
      if List.mem destination.route routes then routes
      else destination.route :: routes)
    [] cache.destinations
  |> List.length

let rustls_cache_client_for_route cache route =
  List.exists (fun destination -> destination.route = route) cache.destinations
