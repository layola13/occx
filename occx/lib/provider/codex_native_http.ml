(* Native plain-HTTP/1.1 sending engine (provider partition).

   Upstream sends through reqwest/hyper: caller headers go on
   the wire in insertion order with their given (lowercase)
   names, then host, then content-length; no Connection,
   Accept, Accept-Encoding or User-Agent is synthesized. The
   sqrequest subprocess deliberately reproduces Bun fetch
   header shape for ococ (canonical casing, byte-sorted,
   synthesized Connection/Accept-Encoding), which is the
   registered wire-order deviation for codex. For plain
   http:// URLs this engine speaks hyper's shape directly
   over a socket, so local/custom providers match the oracle
   byte-for-byte in header order and casing. https:// keeps
   the sqrequest engine (TLS), as do proxied routes (env
   proxy applicable and not bypassed by no_proxy) and URLs
   with userinfo, which fall back unchanged.

   Redirects follow reqwest's default policy as transcribed
   in http-client/src/route_aware_redirect.rs: 301/302 POST
   and 303 (non-HEAD) become GET without body or content
   headers, 307/308 replay, at most 10 hops, sensitive
   headers (authorization/cookie/cookie2/proxy-authorization/
   www-authenticate) are stripped cross-origin, and Referer
   is inserted per insert_referer. A redirect hop that leaves
   plain HTTP (https, proxied) is handed to the caller's
   fallback engine with the already-shaped request. *)

module H = Codex_http_client

type request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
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

(* Is this URL served natively? Plain http, a host, no
   userinfo, and no applicable env proxy. *)
let applicable url =
  match H.parse_url url with
  | Some
      {
        H.scheme = "http";
        username = "";
        password = None;
        host = Some host;
        port;
        _;
      }
    when host <> "" -> (
      match
        H.resolve_proxy_route H.Respect_system_proxy url
      with
      | H.Direct | H.Transport_default -> true
      | H.Proxy { no_proxy; _ } -> (
          match no_proxy with
          | Some no_proxy ->
              Codex_platform_proxy.no_proxy_matches_origin no_proxy
                {
                  Codex_platform_proxy.scheme = "http";
                  host;
                  port = Option.value port ~default:80;
                }
          | None -> false))
  | _ -> false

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
   carries one. *)
let build_request_head req (u : H.url_parts) =
  let buf = Buffer.create 1024 in
  Buffer.add_string buf req.meth;
  Buffer.add_char buf ' ';
  Buffer.add_string buf (target_of u);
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

type reader = {
  fd : Unix.file_descr;
  mutable buf : string;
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
          r.buf <- r.buf ^ Bytes.sub_string chunk 0 n;
          `Data
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> `Retry
      | exception Unix.Unix_error (err, _, _) ->
          raise (Failed (Unix.error_message err)))

let rec reader_line r =
  match String.index_opt r.buf '\n' with
  | Some i ->
      let line = String.sub r.buf 0 i in
      r.buf <-
        String.sub r.buf (i + 1) (String.length r.buf - i - 1);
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

(* Deliver exactly [n] body bytes (or to EOF when [n] is
   None) through [on_chunk]; returns bytes delivered. *)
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
          (* trailers until the empty line *)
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

let connect (u : H.url_parts) =
  let host = Option.value u.H.host ~default:"" in
  let port = Option.value u.H.port ~default:80 in
  let addr =
    try Unix.inet_addr_of_string host
    with _ -> (
      try (Unix.gethostbyname host).Unix.h_addr_list.(0)
      with _ -> raise Connect_failed)
  in
  let fd = Unix.socket (Unix.domain_of_sockaddr (Unix.ADDR_INET (addr, port))) Unix.SOCK_STREAM 0 in
  (try Unix.connect fd (Unix.ADDR_INET (addr, port))
   with Unix.Unix_error _ ->
     Unix.close fd;
     raise Connect_failed);
  fd

let parse_status_line line =
  (* HTTP/1.1 200 OK *)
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
    | `Eof -> raise (Failed "error sending request")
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
          | `Eof ->
              raise (Failed "error sending request")
        in
        let headers = headers [] in
        (* 1xx informational heads precede the final head,
           except 101 Switching Protocols. *)
        if code >= 100 && code < 200 && code <> 101 then status ()
        else (code, headers)
  in
  status ()

let is_redirect status =
  List.mem status [ 301; 302; 303; 307; 308 ]

let resolve_location (u : H.url_parts) location =
  if String.contains location ':' then
    (* absolute URI (or scheme-relative handled below) *)
    match H.parse_url location with
    | Some _ -> Some location
    | None -> None
  else if String.length location >= 2 && String.sub location 0 2 = "//"
  then Some (u.H.scheme ^ ":" ^ location)
  else if location <> "" && location.[0] = '/' then
    Some (u.H.scheme ^ "://" ^ host_header_of u ^ location)
  else if location = "" then None
  else
    (* relative to the current path's directory *)
    let dir =
      match String.rindex_opt u.H.path '/' with
      | Some i -> String.sub u.H.path 0 (i + 1)
      | None -> "/"
    in
    Some (u.H.scheme ^ "://" ^ host_header_of u ^ dir ^ location)

let same_origin (a : H.url_parts) (b : H.url_parts) =
  a.H.scheme = b.H.scheme && a.H.host = b.H.host
  && Option.value a.H.port ~default:80
     = Option.value b.H.port ~default:80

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
  }

(* One native attempt chain. Returns None when the initial
   URL is not applicable (caller uses its fallback engine);
   redirect hops leaving plain HTTP go to [fallback]. *)
let send_streaming_idle ~idle_timeout_ms ~activity ~fallback req
    ~on_head on_chunk =
  if not (applicable req.url) then None
  else
    let idle_timeout_s =
      if idle_timeout_ms > 0 then
        Some (float_of_int idle_timeout_ms /. 1000.0)
      else None
    in
    let rec hop req redirects_left =
      match H.parse_url req.url with
      | None -> Error (Transport_error ("invalid URL: " ^ req.url))
      | Some u -> (
          let fd = connect u in
          Fun.protect
            ~finally:(fun () -> try Unix.close fd with _ -> ())
            (fun () ->
              write_all fd (build_request_head req u);
              (match req.body with
              | Some body -> write_all fd body
              | None -> ());
              let r = { fd; buf = ""; idle_timeout_s; activity } in
              let status, headers = read_head r in
              let location = header_get headers "location" in
              if is_redirect status && location <> None then begin
                if redirects_left <= 0 then
                  raise
                    (Failed
                       "error following redirect: Too many \
                        redirects");
                (* drain the redirect body before the next hop *)
                let discard _ = () in
                (match header_get headers "transfer-encoding" with
                | Some te
                  when String.lowercase_ascii (String.trim te)
                       = "chunked" ->
                    deliver_chunked r discard
                | _ -> (
                    match header_get headers "content-length" with
                    | Some len -> (
                        match int_of_string_opt (String.trim len) with
                        | Some n -> deliver_bytes r discard (Some n)
                        | None -> ())
                    | None -> ()));
                match
                  resolve_location u (Option.get location)
                with
                | None ->
                    on_head status headers;
                    Ok (status, headers)
                | Some next_url -> (
                    match H.parse_url next_url with
                    | Some next ->
                        let next_req =
                          redirect_request req status next_url u next
                        in
                        if applicable next_url then
                          hop next_req (redirects_left - 1)
                        else fallback next_req
                    | None ->
                        on_head status headers;
                        Ok (status, headers))
              end
              else begin
                on_head status headers;
                let no_body =
                  req.meth = "HEAD" || status = 204 || status = 304
                  || (status >= 100 && status < 200)
                in
                if not no_body then begin
                  match header_get headers "transfer-encoding" with
                  | Some te
                    when String.lowercase_ascii (String.trim te)
                         = "chunked" ->
                      deliver_chunked r on_chunk
                  | _ -> (
                      match header_get headers "content-length" with
                      | Some len -> (
                          match
                            int_of_string_opt (String.trim len)
                          with
                          | Some n ->
                              deliver_bytes r on_chunk (Some n)
                          | None -> deliver_bytes r on_chunk None)
                      | None -> deliver_bytes r on_chunk None)
                end;
                Ok (status, headers)
              end))
    in
    Some
      (try hop req max_redirects with
      | Idle -> Error Idle_timeout
      | Connect_failed ->
          Error (Connection_failed "error sending request")
      | Failed msg -> Error (Transport_error msg)
      | Unix.Unix_error (err, _, _) ->
          Error (Transport_error (Unix.error_message err)))
