(* Native HTTP sending engine (provider partition).

   Upstream sends through reqwest/hyper over rustls: caller
   headers go on the wire in insertion order with their given
   (lowercase) names, then host, then content-length; no
   Connection, Accept, Accept-Encoding or User-Agent is
   synthesized; ALPN offers [h2; http/1.1]. The sqrequest
   subprocess deliberately reproduces Bun fetch header shape
   for ococ (canonical casing, byte-sorted, synthesized
   Connection/Accept-Encoding, ALPN http/1.1 only), which is
   the registered wire-shape deviation for codex.

   This engine speaks hyper's shape directly:
   - http:// over a socket (absolute-form + Proxy-Authorization
     through an http:// env proxy, as reqwest does);
   - https:// through the system openssl s_client helper
     (the secret-tool/flock helper pattern: a system tool for
     an OS/crypto primitive, semantics here) with SNI,
     hostname/IP verification, CODEX_CA_CERTIFICATE /
     SSL_CERT_FILE / SSL_CERT_DIR trust selection, TLS 1.2+
     and a rustls-shaped cipher/curve offer, ALPN
     [h2; http/1.1] (CONNECT through an http:// env proxy via
     openssl -proxy; credentialled proxies stay on sqrequest
     so no secret reaches argv);
   - h2 when the server's first frame is its SETTINGS
     (Codex_http2_engine over the helper's pipes); an https
     attempt that fails before the head after offering h2 is
     retried once offering http/1.1 only, covering servers
     that negotiate h2 but wait for the client preface.
   URLs with userinfo, https/socks proxies, and https when
   openssl is absent fall back to the caller's sqrequest
   engine unchanged. The remaining wire deviation is the
   TLS ClientHello fingerprint (openssl vs rustls).

   Redirects follow reqwest's default policy as transcribed
   in http-client/src/route_aware_redirect.rs: 301/302 POST
   and 303 (non-HEAD) become GET without body or content
   headers, 307/308 replay, at most 10 hops, sensitive
   headers (authorization/cookie/cookie2/proxy-authorization/
   www-authenticate) are stripped cross-origin, and Referer
   is inserted per insert_referer. A redirect hop this engine
   cannot serve is handed to the fallback engine with the
   already-shaped request. *)

module H = Codex_http_client

type request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
  (* PEM certificate/key file references for mTLS client
     identity presentation (https only); never key bytes. *)
  client_identity : (string * string) option;
}

(* Connection_failed mirrors TransportError::Connection
   (reqwest is_connect: DNS/connect/TLS handshake), whose
   protocol Display is "Connection failed: {source}" with
   source the reqwest Display without URL ("error sending
   request"). Transport_error mirrors TransportError::Network
   (everything after connect), mapped to CodexErr::Stream. *)
type stream_error =
  | Idle_timeout
  | Connection_failed of string
  | Transport_error of string

type send_result = (int * (string * string) list, stream_error) result

let max_redirects = 10

let lower = String.lowercase_ascii

let header_get headers name =
  List.find_map
    (fun (k, v) -> if lower k = name then Some v else None)
    headers

let has_header headers name = header_get headers name <> None

let default_port = function "https" | "wss" -> 443 | _ -> 80

(* ---------- routing ---------- *)

type route = Direct | Http_proxy of H.url_parts

let find_in_path name =
  match Sys.getenv_opt "PATH" with
  | None -> None
  | Some path ->
      String.split_on_char ':' path
      |> List.find_map (fun dir ->
             let candidate = Filename.concat dir name in
             try
               Unix.access candidate [ Unix.X_OK ];
               Some candidate
             with Unix.Unix_error _ -> None)

let openssl_path = lazy (find_in_path "openssl")

let route_of url (u : H.url_parts) =
  match H.resolve_proxy_route H.Respect_system_proxy url with
  | H.Direct | H.Transport_default -> Some Direct
  | H.Proxy { url = proxy_url; no_proxy } -> (
      let bypassed =
        match no_proxy with
        | Some no_proxy ->
            Codex_platform_proxy.no_proxy_matches_origin no_proxy
              {
                Codex_platform_proxy.scheme = u.H.scheme;
                host = Option.value u.H.host ~default:"";
                port =
                  Option.value u.H.port
                    ~default:(default_port u.H.scheme);
              }
        | None -> false
      in
      if bypassed then Some Direct
      else
        match H.parse_url proxy_url with
        | Some ({ H.scheme = "http"; host = Some _; _ } as proxy) ->
            (* credentialled https proxies would put the secret
               in openssl argv; sqrequest keeps those *)
            if u.H.scheme = "https" && proxy.H.username <> "" then
              None
            else Some (Http_proxy proxy)
        | _ -> None)

let parse_applicable url =
  match H.parse_url url with
  | Some
      ({
         H.scheme = ("http" | "https") as scheme;
         username = "";
         password = None;
         host = Some host;
         _;
       } as u)
    when host <> "" ->
      if scheme = "https" && Lazy.force openssl_path = None then
        None
      else
        Option.map (fun route -> (u, route)) (route_of url u)
  | _ -> None

let applicable url = parse_applicable url <> None

let host_header_of (u : H.url_parts) =
  match (u.H.host, u.H.port) with
  | Some host, Some port ->
      let host =
        if String.contains host ':' then "[" ^ host ^ "]" else host
      in
      Printf.sprintf "%s:%d" host port
  | Some host, None ->
      if String.contains host ':' then "[" ^ host ^ "]" else host
  | None, _ -> ""

let target_of (u : H.url_parts) =
  let path = if u.H.path = "" then "/" else u.H.path in
  match u.H.query with
  | Some query -> path ^ "?" ^ query
  | None -> path

(* hyper request head: request line, caller headers in order
   (content-length/host supplied by the caller are dropped
   and re-emitted in hyper's tail position), host,
   content-length when a body is present or the method
   carries one. Through an http proxy the target is the
   absolute URI and Proxy-Authorization (basic, from the
   proxy URL userinfo) precedes host, as reqwest emits. *)
let build_request_head ?(proxy_auth = None) ?(absolute_target = None)
    req (u : H.url_parts) =
  let buf = Buffer.create 1024 in
  Buffer.add_string buf req.meth;
  Buffer.add_char buf ' ';
  Buffer.add_string buf
    (Option.value absolute_target ~default:(target_of u));
  Buffer.add_string buf " HTTP/1.1\r\n";
  List.iter
    (fun (name, value) ->
      let lname = lower name in
      if lname <> "host" && lname <> "content-length" then begin
        Buffer.add_string buf name;
        Buffer.add_string buf ": ";
        Buffer.add_string buf value;
        Buffer.add_string buf "\r\n"
      end)
    req.headers;
  (match proxy_auth with
  | Some value ->
      Buffer.add_string buf "proxy-authorization: Basic ";
      Buffer.add_string buf value;
      Buffer.add_string buf "\r\n"
  | None -> ());
  Buffer.add_string buf "host: ";
  Buffer.add_string buf (host_header_of u);
  Buffer.add_string buf "\r\n";
  (match req.body with
  | Some body ->
      Buffer.add_string buf "content-length: ";
      Buffer.add_string buf (string_of_int (String.length body));
      Buffer.add_string buf "\r\n"
  | None ->
      if List.mem req.meth [ "POST"; "PUT"; "PATCH" ] then
        Buffer.add_string buf "content-length: 0\r\n");
  Buffer.add_string buf "\r\n";
  Buffer.contents buf

exception Idle
exception Failed of string
exception Connect_failed
exception Pre_head_eof

(* ---------- buffered reader ---------- *)

type reader = {
  fd : Unix.file_descr;
  mutable buf : string;
  mutable received_any : bool;
  idle_timeout_s : float option;
  activity : unit -> float;
}

let reader_fill r =
  let wait =
    match r.idle_timeout_s with
    | None -> -1.0
    | Some idle ->
        let remaining = r.activity () +. idle -. Unix.gettimeofday () in
        if remaining <= 0.0 then 0.0 else remaining
  in
  let readable =
    try
      let readable, _, _ = Unix.select [ r.fd ] [] [] wait in
      Some readable
    with Unix.Unix_error (Unix.EINTR, _, _) -> None
  in
  match readable with
  | None -> `Retry
  | Some [] -> if r.idle_timeout_s = None then `Retry else `Idle
  | Some (_ :: _) -> (
      let chunk = Bytes.create 16384 in
      match Unix.read r.fd chunk 0 (Bytes.length chunk) with
      | 0 -> `Eof
      | n ->
          r.received_any <- true;
          r.buf <- r.buf ^ Bytes.sub_string chunk 0 n;
          `Data
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> `Retry
      | exception Unix.Unix_error (err, _, _) ->
          raise (Failed (Unix.error_message err)))

let rec reader_line r =
  match String.index_opt r.buf '\n' with
  | Some i ->
      let line = String.sub r.buf 0 i in
      r.buf <- String.sub r.buf (i + 1) (String.length r.buf - i - 1);
      let line =
        if line <> "" && line.[String.length line - 1] = '\r' then
          String.sub line 0 (String.length line - 1)
        else line
      in
      `Line line
  | None -> (
      match reader_fill r with
      | `Data | `Retry -> reader_line r
      | `Eof -> `Eof
      | `Idle -> raise Idle)

let rec deliver_bytes r on_chunk remaining =
  match remaining with
  | Some 0 -> ()
  | _ ->
      if r.buf <> "" then begin
        let take =
          match remaining with
          | Some n -> min n (String.length r.buf)
          | None -> String.length r.buf
        in
        on_chunk (String.sub r.buf 0 take);
        r.buf <-
          String.sub r.buf take (String.length r.buf - take);
        deliver_bytes r on_chunk
          (Option.map (fun n -> n - take) remaining)
      end
      else
        match reader_fill r with
        | `Data | `Retry -> deliver_bytes r on_chunk remaining
        | `Idle -> raise Idle
        | `Eof -> (
            match remaining with
            | Some n when n > 0 ->
                raise
                  (Failed
                     "error decoding response body: request or \
                      response body error: end of file before \
                      message length reached")
            | _ -> ())

let deliver_chunked r on_chunk =
  let rec go () =
    match reader_line r with
    | `Eof ->
        raise
          (Failed
             "error decoding response body: request or response \
              body error: end of file before message length \
              reached")
    | `Line line ->
        let size_text =
          match String.index_opt line ';' with
          | Some i -> String.sub line 0 i
          | None -> line
        in
        let size =
          try int_of_string ("0x" ^ String.trim size_text)
          with _ ->
            raise
              (Failed
                 "error decoding response body: request or \
                  response body error: invalid chunk size")
        in
        if size = 0 then begin
          let rec trailers () =
            match reader_line r with
            | `Line "" | `Eof -> ()
            | `Line _ -> trailers ()
          in
          trailers ()
        end
        else begin
          deliver_bytes r on_chunk (Some size);
          (match reader_line r with
          | `Line "" -> ()
          | `Line _ | `Eof ->
              raise
                (Failed
                   "error decoding response body: request or \
                    response body error: invalid chunk ending"));
          go ()
        end
  in
  go ()

let write_all fd s =
  let b = Bytes.of_string s in
  let rec go off =
    if off < Bytes.length b then
      go (off + Unix.write fd b off (Bytes.length b - off))
  in
  go 0

(* ---------- channels ---------- *)

type channel = {
  read_fd : Unix.file_descr;
  write_fd : Unix.file_descr;
  close : unit -> unit;
}

let connect_tcp ~host ~port =
  let addr =
    try Unix.inet_addr_of_string host
    with _ -> (
      try (Unix.gethostbyname host).Unix.h_addr_list.(0)
      with _ -> raise Connect_failed)
  in
  let fd =
    Unix.socket
      (Unix.domain_of_sockaddr (Unix.ADDR_INET (addr, port)))
      Unix.SOCK_STREAM 0
  in
  (try Unix.connect fd (Unix.ADDR_INET (addr, port))
   with Unix.Unix_error _ ->
     Unix.close fd;
     raise Connect_failed);
  fd

let socket_channel fd =
  {
    read_fd = fd;
    write_fd = fd;
    close =
      (fun () ->
        (try Unix.shutdown fd Unix.SHUTDOWN_ALL
         with Unix.Unix_error _ -> ());
        try Unix.close fd with Unix.Unix_error _ -> ());
  }

let is_ip_literal host =
  try
    ignore (Unix.inet_addr_of_string host);
    true
  with _ -> false

(* openssl s_client arguments: verification always on,
   trust from the custom-CA selection (CODEX_CA_CERTIFICATE
   wins over SSL_CERT_FILE; SSL_CERT_DIR as -CApath), TLS
   1.2 floor and a rustls-shaped offer (AEAD ciphersuites,
   ECDHE+AEAD TLS 1.2 ciphers, X25519/P-256/P-384). *)
let openssl_args ~host ~port ~route ~alpn ~client_identity =
  let trust =
    match H.selected_ca_file () with
    | Some (path, _) -> [ "-CAfile"; path ]
    | None -> (
        match Sys.getenv_opt "SSL_CERT_DIR" with
        | Some dir when dir <> "" -> [ "-CApath"; dir ]
        | _ -> [])
  in
  let proxy =
    match route with
    | Direct -> []
    | Http_proxy proxy ->
        let proxy_host = Option.value proxy.H.host ~default:"" in
        let proxy_port = Option.value proxy.H.port ~default:80 in
        [
          "-proxy";
          Printf.sprintf "%s:%d" proxy_host proxy_port;
        ]
  in
  let server_name =
    if is_ip_literal host then [ "-noservername" ]
    else [ "-servername"; host ]
  in
  let verify_name =
    if is_ip_literal host then [ "-verify_ip"; host ]
    else [ "-verify_hostname"; host ]
  in
  [
    "s_client";
    "-connect";
    Printf.sprintf "%s:%d" host port;
  ]
  @ proxy @ server_name
  @ [ "-verify_return_error"; "-verify_quiet" ]
  @ verify_name
  @ [
      "-alpn";
      alpn;
      "-quiet";
      "-ign_eof";
      "-min_protocol";
      "TLSv1.2";
      "-ciphersuites";
      "TLS_AES_128_GCM_SHA256:TLS_AES_256_GCM_SHA384:\
       TLS_CHACHA20_POLY1305_SHA256";
      "-cipher";
      "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:\
       ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:\
       ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305";
      "-curves";
      "X25519:P-256:P-384";
    ]
  @ trust
  @ (match client_identity with
     | Some (certificate_path, key_path) ->
         [ "-cert"; certificate_path; "-key"; key_path ]
     | None -> [])

let openssl_channel ~host ~port ~route ~alpn
    ?(client_identity = None) () =
  match Lazy.force openssl_path with
  | None -> raise Connect_failed
  | Some prog ->
      let stdin_r, stdin_w = Unix.pipe () in
      let stdout_r, stdout_w = Unix.pipe () in
      let stderr_r, stderr_w = Unix.pipe () in
      List.iter Unix.set_close_on_exec [ stdin_w; stdout_r; stderr_r ];
      let argv =
        Array.of_list
          (prog :: openssl_args ~host ~port ~route ~alpn
               ~client_identity)
      in
      let pid =
        try
          Unix.create_process prog argv stdin_r stdout_w stderr_w
        with Unix.Unix_error _ ->
          List.iter
            (fun fd -> try Unix.close fd with Unix.Unix_error _ -> ())
            [ stdin_r; stdin_w; stdout_r; stdout_w; stderr_r; stderr_w ];
          raise Connect_failed
      in
      Unix.close stdin_r;
      Unix.close stdout_w;
      Unix.close stderr_w;
      (* drain stderr so a chatty failure cannot block the
         helper; its text never surfaces (wording is ours) *)
      let _drain =
        Thread.create
          (fun () ->
            let chunk = Bytes.create 4096 in
            let rec go () =
              match Unix.read stderr_r chunk 0 (Bytes.length chunk) with
              | 0 -> ()
              | _ -> go ()
              | exception Unix.Unix_error _ -> ()
            in
            go ();
            try Unix.close stderr_r with Unix.Unix_error _ -> ())
          ()
      in
      {
        read_fd = stdout_r;
        write_fd = stdin_w;
        close =
          (fun () ->
            (try Unix.close stdin_w with Unix.Unix_error _ -> ());
            (try Unix.close stdout_r with Unix.Unix_error _ -> ());
            (try Unix.kill pid Sys.sigkill
             with Unix.Unix_error _ -> ());
            try ignore (Unix.waitpid [] pid)
            with Unix.Unix_error _ -> ());
      }

(* After offering [h2; http/1.1], an h2 server speaks first
   (its SETTINGS frame is the server connection preface).
   Peek briefly: a SETTINGS frame means h2; silence means
   http/1.1 was negotiated (or the server waits for the
   client preface, which the downgrade retry covers). *)
let peek_h2 channel =
  let fd = channel.read_fd in
  let readable =
    try
      let readable, _, _ = Unix.select [ fd ] [] [] 0.25 in
      readable <> []
    with Unix.Unix_error _ -> false
  in
  if not readable then `Http11 ""
  else begin
    Unix.set_nonblock fd;
    let chunk = Bytes.create 65536 in
    let data =
      match Unix.read fd chunk 0 (Bytes.length chunk) with
      | 0 -> ""
      | n -> Bytes.sub_string chunk 0 n
      | exception Unix.Unix_error _ -> ""
    in
    Unix.clear_nonblock fd;
    if
      String.length data >= 9
      && Char.code data.[3] = 4 (* SETTINGS *)
      && Char.code data.[5] land 0x7f = 0
      && Char.code data.[6] = 0
      && Char.code data.[7] = 0
      && Char.code data.[8] = 0
    then `Http2 data
    else `Http11 data
  end

(* ---------- HTTP/1.1 exchange ---------- *)

let parse_status_line line =
  match String.split_on_char ' ' line with
  | version :: code :: _ when String.length version >= 5
                             && String.sub version 0 5 = "HTTP/" -> (
      match int_of_string_opt code with
      | Some status -> status
      | None -> raise (Failed ("invalid HTTP status line: " ^ line)))
  | _ -> raise (Failed ("invalid HTTP response: " ^ line))

let read_head r =
  let rec status () =
    match reader_line r with
    | `Eof -> raise Pre_head_eof
    | `Line line ->
        let code = parse_status_line line in
        let rec headers acc =
          match reader_line r with
          | `Line "" -> List.rev acc
          | `Line header -> (
              match String.index_opt header ':' with
              | Some i ->
                  let name = String.sub header 0 i in
                  let value =
                    String.trim
                      (String.sub header (i + 1)
                         (String.length header - i - 1))
                  in
                  headers ((name, value) :: acc)
              | None -> headers acc)
          | `Eof -> raise Pre_head_eof
        in
        let headers = headers [] in
        if code >= 100 && code < 200 && code <> 101 then status ()
        else (code, headers)
  in
  status ()

(* Write head+body; a writer thread for large bodies so an
   early response cannot deadlock against pipe buffers. *)
let write_request channel head body =
  let payload = head ^ Option.value body ~default:"" in
  if String.length payload <= 65536 then begin
    (try write_all channel.write_fd payload
     with Unix.Unix_error _ -> raise Pre_head_eof);
    fun () -> ()
  end
  else begin
    let thread =
      Thread.create
        (fun () ->
          try write_all channel.write_fd payload
          with Unix.Unix_error _ -> ())
        ()
    in
    fun () -> Thread.join thread
  end

let exchange_http11 ?(connect_class_pre_head = false) channel
    ~initial_buf ~idle_timeout_s ~activity ~head ~body req ~on_head
    on_chunk =
  let finish_write =
    try write_request channel head body
    with Pre_head_eof ->
      (* https: the helper died before any response byte, i.e.
         the TLS handshake failed (connection class, as
         reqwest is_connect); plain http keeps network class *)
      if connect_class_pre_head then raise Connect_failed
      else raise Pre_head_eof
  in
  Fun.protect ~finally:finish_write (fun () ->
      let r =
        {
          fd = channel.read_fd;
          buf = initial_buf;
          received_any = initial_buf <> "";
          idle_timeout_s;
          activity;
        }
      in
      let status, headers =
        try read_head r
        with Pre_head_eof ->
          if r.received_any then
            raise (Failed "error sending request")
          else raise Connect_failed
      in
      on_head status headers;
      let no_body =
        req.meth = "HEAD" || status = 204 || status = 304
        || (status >= 100 && status < 200)
      in
      if not no_body then begin
        match header_get headers "transfer-encoding" with
        | Some te
          when String.lowercase_ascii (String.trim te) = "chunked" ->
            deliver_chunked r on_chunk
        | _ -> (
            match header_get headers "content-length" with
            | Some len -> (
                match int_of_string_opt (String.trim len) with
                | Some n -> deliver_bytes r on_chunk (Some n)
                | None -> deliver_bytes r on_chunk None)
            | None -> deliver_bytes r on_chunk None)
      end;
      (status, headers))

(* ---------- redirects ---------- *)

let is_redirect status =
  List.mem status [ 301; 302; 303; 307; 308 ]

let resolve_location (u : H.url_parts) location =
  if String.contains location ':' then
    match H.parse_url location with
    | Some _ -> Some location
    | None -> None
  else if String.length location >= 2 && String.sub location 0 2 = "//"
  then Some (u.H.scheme ^ ":" ^ location)
  else if location <> "" && location.[0] = '/' then
    Some (u.H.scheme ^ "://" ^ host_header_of u ^ location)
  else if location = "" then None
  else
    let dir =
      match String.rindex_opt u.H.path '/' with
      | Some i -> String.sub u.H.path 0 (i + 1)
      | None -> "/"
    in
    Some (u.H.scheme ^ "://" ^ host_header_of u ^ dir ^ location)

let same_origin (a : H.url_parts) (b : H.url_parts) =
  a.H.scheme = b.H.scheme && a.H.host = b.H.host
  && Option.value a.H.port ~default:(default_port a.H.scheme)
     = Option.value b.H.port ~default:(default_port b.H.scheme)

let redirect_request req status next_url (prev : H.url_parts)
    (next : H.url_parts) =
  let drop_body, meth =
    match status with
    | 301 | 302 when req.meth = "POST" -> (true, "GET")
    | 303 -> (true, if req.meth = "HEAD" then "HEAD" else "GET")
    | _ -> (false, req.meth)
  in
  let headers =
    if drop_body then
      List.filter
        (fun (name, _) ->
          not
            (List.mem (lower name)
               [ "content-type"; "content-length";
                 "content-encoding"; "transfer-encoding" ]))
        req.headers
    else req.headers
  in
  let headers =
    if same_origin prev next then headers
    else
      List.filter
        (fun (name, _) ->
          not
            (List.mem (lower name)
               [ "authorization"; "cookie"; "cookie2";
                 "proxy-authorization"; "www-authenticate" ]))
        headers
  in
  let headers =
    List.filter (fun (name, _) -> lower name <> "referer") headers
  in
  let headers =
    if next.H.scheme = "http" && prev.H.scheme = "https" then headers
    else
      let referer =
        if same_origin prev next then
          prev.H.scheme ^ "://" ^ host_header_of prev ^ target_of prev
        else prev.H.scheme ^ "://" ^ host_header_of prev ^ "/"
      in
      headers @ [ ("referer", referer) ]
  in
  {
    meth;
    url = next_url;
    headers;
    body = (if drop_body then None else req.body);
    client_identity =
      (if next.H.scheme = "https" then req.client_identity
       else None);
  }

(* ---------- one attempt chain ---------- *)

type alpn_mode = Offer_h2 | Http11_only

let send_streaming_idle ~idle_timeout_ms ~activity ~fallback req
    ~on_head on_chunk =
  (* a helper/socket that dies mid-write must surface as an
     error, never SIGPIPE the process *)
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  match parse_applicable req.url with
  | None -> None
  | Some _ ->
      let idle_timeout_s =
        if idle_timeout_ms > 0 then
          Some (float_of_int idle_timeout_ms /. 1000.0)
        else None
      in
      let rec hop req redirects_left alpn_mode =
        match parse_applicable req.url with
        | None -> fallback req
        | Some (u, route) ->
            let host = Option.value u.H.host ~default:"" in
            let port =
              Option.value u.H.port
                ~default:(default_port u.H.scheme)
            in
            (* head/chunk wrappers: the head is recorded first
               so redirect bodies can be discarded before the
               caller sees either *)
            let head_ref = ref None in
            let emitted = ref false in
            let will_redirect () =
              match !head_ref with
              | Some (status, headers) ->
                  is_redirect status
                  && header_get headers "location" <> None
                  && redirects_left > 0
              | None -> false
            in
            let wrapped_on_head status headers =
              head_ref := Some (status, headers)
            in
            let wrapped_on_chunk chunk =
              if will_redirect () then ()
              else begin
                (match !head_ref with
                | Some (status, headers) when not !emitted ->
                    emitted := true;
                    on_head status headers
                | _ -> ());
                on_chunk chunk
              end
            in
            let exchange alpn_mode =
              match (u.H.scheme, route) with
              | "http", Direct ->
                  let fd = connect_tcp ~host ~port in
                  let channel = socket_channel fd in
                  Fun.protect ~finally:channel.close (fun () ->
                      exchange_http11 channel ~initial_buf:""
                        ~idle_timeout_s ~activity
                        ~head:(build_request_head req u)
                        ~body:req.body req
                        ~on_head:wrapped_on_head wrapped_on_chunk)
              | "http", Http_proxy proxy ->
                  let proxy_host =
                    Option.value proxy.H.host ~default:""
                  in
                  let proxy_port =
                    Option.value proxy.H.port ~default:80
                  in
                  let fd =
                    connect_tcp ~host:proxy_host ~port:proxy_port
                  in
                  let channel = socket_channel fd in
                  let proxy_auth =
                    if proxy.H.username = "" then None
                    else
                      Some
                        (Codex_age.b64_encode_padded
                           (proxy.H.username
                           ^ ":"
                           ^ Option.value proxy.H.password
                               ~default:""))
                  in
                  Fun.protect ~finally:channel.close (fun () ->
                      exchange_http11 channel ~initial_buf:""
                        ~idle_timeout_s ~activity
                        ~head:
                          (build_request_head ~proxy_auth
                             ~absolute_target:(Some req.url) req u)
                        ~body:req.body req
                        ~on_head:wrapped_on_head wrapped_on_chunk)
              | "https", _ ->
                  let alpn =
                    match alpn_mode with
                    | Offer_h2 -> "h2,http/1.1"
                    | Http11_only -> "http/1.1"
                  in
                  let channel =
                    openssl_channel ~host ~port ~route ~alpn
                      ~client_identity:req.client_identity ()
                  in
                  Fun.protect ~finally:channel.close (fun () ->
                      match
                        match alpn_mode with
                        | Offer_h2 -> peek_h2 channel
                        | Http11_only -> `Http11 ""
                      with
                      | `Http2 initial_buf -> (
                          match
                            Codex_http2_engine.send_request
                              ~read_fd:channel.read_fd
                              ~write_fd:channel.write_fd ~initial_buf
                              ~idle_timeout_s ~activity ~meth:req.meth
                              ~scheme:"https"
                              ~authority:(host_header_of u)
                              ~path:(target_of u) ~headers:req.headers
                              ~body:req.body
                              ~on_head:wrapped_on_head
                              wrapped_on_chunk
                          with
                          | Ok result -> result
                          | Error Codex_http2_engine.Idle_timeout ->
                              raise Idle
                          | Error (Codex_http2_engine.Pre_head _) ->
                              raise Connect_failed
                          | Error (Codex_http2_engine.Mid_body msg) ->
                              raise (Failed msg))
                      | `Http11 initial_buf ->
                          exchange_http11
                            ~connect_class_pre_head:true channel
                            ~initial_buf ~idle_timeout_s ~activity
                            ~head:(build_request_head req u)
                            ~body:req.body req
                            ~on_head:wrapped_on_head
                            wrapped_on_chunk)
              | _ -> raise Connect_failed
            in
            let status, headers =
              try exchange alpn_mode
              with Connect_failed
                when u.H.scheme = "https" && alpn_mode = Offer_h2 ->
                (* negotiated h2 but the server waited for the
                   client preface (or TLS failed): one retry
                   offering http/1.1 only distinguishes them *)
                head_ref := None;
                emitted := false;
                exchange Http11_only
            in
            finish_hop req u status headers redirects_left
              head_ref emitted on_head
      and finish_hop req u status headers redirects_left head_ref
          emitted on_head =
        let location = header_get headers "location" in
        if is_redirect status && location <> None then begin
          if redirects_left <= 0 then
            raise
              (Failed
                 "error following redirect: Too many redirects");
          match resolve_location u (Option.get location) with
          | None ->
              if not !emitted then on_head status headers;
              Ok (status, headers)
          | Some next_url -> (
              match H.parse_url next_url with
              | Some next ->
                  let next_req =
                    redirect_request req status next_url u next
                  in
                  if applicable next_url then
                    hop next_req (redirects_left - 1) Offer_h2
                  else fallback next_req
              | None ->
                  if not !emitted then on_head status headers;
                  Ok (status, headers))
        end
        else begin
          if not !emitted then on_head status headers;
          ignore head_ref;
          Ok (status, headers)
        end
      in
      Some
        (try hop req max_redirects Offer_h2 with
        | Idle -> Error Idle_timeout
        | Connect_failed ->
            Error (Connection_failed "error sending request")
        | Pre_head_eof ->
            Error (Transport_error "error sending request")
        | Failed msg -> Error (Transport_error msg)
        | Unix.Unix_error (err, _, _) ->
            Error (Transport_error (Unix.error_message err)))
