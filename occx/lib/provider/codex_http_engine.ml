(* HTTP request preparation, redirect execution, TLS fallback,
   route-aware pool, native roots.
   Upstream: http-client/src/{request,route_aware_redirect,
   tls_backend_fallback,route_aware_client_pool,
   route_aware_client_pool/execution,native_roots,client_tls}.rs.
   Reuse: Codex_transport sqrequest sending engine (HTTP/1.1);
   policy/decision logic transcribed here. The zstd encoder emits
   a valid zstd frame (stored blocks + xxHash64 content checksum);
   upstream uses zstd level 3, so bytes differ while the wire
   format and content-encoding semantics match. *)

module U = Codex_util
module T = Codex_transport

(* ---------- zstd frame encoder (request.rs Zstd) ---------- *)

let xxhash64 input =
  let open Int64 in
  let prime64_1 = 0x9E3779B185EBCA87L in
  let prime64_2 = 0xC2B2AE3D27D4EB4FL in
  let prime64_3 = 0x165667B19E3779F9L in
  let prime64_4 = 0x85EBCA77C2B2AE63L in
  let prime64_5 = 0x27D4EB2F165667C5L in
  let rotl x r = logor (shift_left x r) (shift_right_logical x (64 - r)) in
  let round acc input =
    let acc = add acc (mul input prime64_2) in
    let acc = rotl acc 31 in
    mul acc prime64_1
  in
  let merge_round acc value =
    let value = round 0L value in
    let acc = logxor acc value in
    add (mul acc prime64_1) prime64_4
  in
  let len = String.length input in
  let read64 pos =
    let v = ref 0L in
    for i = 7 downto 0 do
      v := logor (shift_left !v 8) (of_int (Char.code input.[pos + i]))
    done;
    !v
  in
  let read32 pos =
    let v = ref 0L in
    for i = 3 downto 0 do
      v := logor (shift_left !v 8) (of_int (Char.code input.[pos + i]))
    done;
    !v
  in
  let pos = ref 0 in
  let hash =
    if len >= 32 then (
      let v1 = ref (add prime64_1 prime64_2) in
      let v2 = ref prime64_2 in
      let v3 = ref 0L in
      let v4 = ref (neg prime64_1) in
      while !pos + 32 <= len do
        v1 := round !v1 (read64 !pos);
        v2 := round !v2 (read64 (!pos + 8));
        v3 := round !v3 (read64 (!pos + 16));
        v4 := round !v4 (read64 (!pos + 24));
        pos := !pos + 32
      done;
      let h =
        add (add (rotl !v1 1) (rotl !v2 7)) (add (rotl !v3 12) (rotl !v4 18))
      in
      let h = merge_round h !v1 in
      let h = merge_round h !v2 in
      let h = merge_round h !v3 in
      merge_round h !v4)
    else prime64_5
  in
  let hash = add hash (of_int len) in
  let hash = ref hash in
  while !pos + 8 <= len do
    let k = round 0L (read64 !pos) in
    hash := logxor !hash k;
    hash := add (mul (rotl !hash 27) prime64_1) prime64_4;
    pos := !pos + 8
  done;
  if !pos + 4 <= len then (
    hash := logxor !hash (mul (read32 !pos) prime64_1);
    hash := add (mul (rotl !hash 23) prime64_2) prime64_3;
    pos := !pos + 4);
  while !pos < len do
    hash :=
      logxor !hash (mul (of_int (Char.code input.[!pos])) prime64_5);
    hash := mul (rotl !hash 11) prime64_1;
    incr pos
  done;
  let h = !hash in
  let h = logxor h (shift_right_logical h 33) in
  let h = mul h prime64_2 in
  let h = logxor h (shift_right_logical h 29) in
  let h = mul h prime64_3 in
  logxor h (shift_right_logical h 32)

let zstd_compress input =
  let len = String.length input in
  let buf = Buffer.create (len + 32) in
  Buffer.add_string buf "\x28\xb5\x2f\xfd";
  (* Frame header: FCS field 4 bytes (flag 2), single segment,
     content checksum present. *)
  Buffer.add_char buf '\x24';
  let fcs = Int64.of_int len in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr (Int64.to_int (Int64.logand (Int64.shift_right_logical fcs (8 * i)) 0xffL)))
  done;
  let max_block = 128 * 1024 in
  let rec blocks pos =
    let remaining = len - pos in
    let block_len = min remaining max_block in
    let last = pos + block_len >= len in
    let header = (block_len lsl 3) lor (if last then 1 else 0) in
    for i = 0 to 2 do
      Buffer.add_char buf (Char.chr ((header lsr (8 * i)) land 0xff))
    done;
    Buffer.add_substring buf input pos block_len;
    if not last then blocks (pos + block_len)
  in
  blocks 0;
  let checksum = Int64.logand (xxhash64 input) 0xffffffffL in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical checksum (8 * i)) 0xffL)))
  done;
  Buffer.contents buf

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

let same_origin previous next =
  match
    ( Codex_http_client.parse_url previous, Codex_http_client.parse_url next )
  with
  | Some a, Some b ->
      a.Codex_http_client.scheme = b.Codex_http_client.scheme
      && a.Codex_http_client.host = b.Codex_http_client.host
      && a.Codex_http_client.port = b.Codex_http_client.port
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
        let port_part =
          match prev.Codex_http_client.port with
          | Some port -> ":" ^ string_of_int port
          | None -> ""
        in
        let referer =
          if same_origin previous next then
            let query_part =
              match prev.Codex_http_client.query with
              | Some q -> "?" ^ q
              | None -> ""
            in
            prev.Codex_http_client.scheme ^ "://" ^ host ^ port_part
            ^ prev.Codex_http_client.path ^ query_part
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
        else if redirects >= max_redirects then
          Error "too many redirects"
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
