(* Upstream unit-test assertion-semantics pins for the
   http-client route-aware pool slice whose bodies live in
   this partition: route_aware_client_pool_tests (24 fns),
   route_aware_policy_tests (4), route_aware_redirect_tests
   (4) and route_aware_redirect_integration_tests (1): 33
   cases, a separate series beside the 640-case registry and
   the earlier unit series, same convention.  The rest of
   http-client (TLS fallback, custom-CA/native-roots/windows
   TLS, client trace headers) is not in this series and is
   not claimed here.  Input -> output/state/error semantics
   only; no upstream test code is transcribed.

   Lion four-class split of the 33:
   - pure semantic (A): redirect method/body/referer/
     credential-origin rules, failure classification,
     builder Debug redaction, route cache bounds;
   - mock IO (B): real loopback TCP (and unix-socket)
     fixtures driven through the production pool execution,
     HTTP/1.1 exchange, builder and policy bodies;
   - blocked (C): sub-arms only -- real rustls/native-tls
     handshake as oracle (the untrusted-certificate verdict
     and the failure classification it produces are pinned;
     a native/rustls TLS client execution body is what a
     full arm needs), tokio executor identity (deadline
     covering route selection, queued construction and
     redirect hops, and revocation cancelling route
     selection, are pinned over the production clock/permit
     facts; eight-way queued-construction concurrency is
     the executor's), subprocess env isolation for the CA
     arms (env is injected instead), reqwest as wire oracle
     (the exact request line/headers/body it produces are
     pinned);
   - implementation detail (D): header-map order compared
     through the wire text both clients produce, log field
     layout beyond the upstream-asserted substrings,
     absences and completion count.

   Negative probes ride inside the checks, fail-open first:
   credentials and sensitive-marked headers never cross
   origins (default and protected arms), URL auth is built
   once and stripped cross-origin, proxy-authorization
   never reaches a unix socket or survives a route change,
   an unavailable/revoked policy never opens a socket,
   unsupported redirect schemes and redirect overflow are
   errors, disabled logging exposes no request/response
   secret, and an untrusted certificate is a TLS failure,
   never a downgrade. *)

module P = Codex_config.Codex_config_route_aware_client_pool
module Body = P.Body
module Exec = Codex_config.Codex_config_http_transport_execution
module Live = P.Live
module CB = Body.I
module Cloud = Codex_config.Codex_config_cloud_bundle_delivery
module Ca = Codex_config.Codex_config_custom_ca_native_roots

let results : (string, bool) Hashtbl.t = Hashtbl.create 40

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let now_ms () = int_of_float (Unix.gettimeofday () *. 1000.0)
let now () = Unix.gettimeofday ()

(* ---------- loopback fixtures (mock IO) ---------- *)

let next_conn_id = ref 0

let byte_conn_of_fd fd =
  incr next_conn_id;
  let closed = ref false in
  { Exec.bc_id = !next_conn_id;
    Exec.bc_read =
      (fun ~timeout_ms ~max_bytes ->
        let timeout =
          match timeout_ms with
          | Some ms -> float_of_int ms /. 1000.0
          | None -> 5.0
        in
        let ready, _, _ = Unix.select [ fd ] [] [] timeout in
        if ready = [] then Error Exec.Conn_timeout
        else
          let chunk = Bytes.create max_bytes in
          try
            let n = Unix.read fd chunk 0 max_bytes in
            Ok (Bytes.sub_string chunk 0 n)
          with Unix.Unix_error (error, _, _) ->
            Error (Exec.Conn_failed (Unix.error_message error)));
    Exec.bc_write =
      (fun data ->
        try
          let bytes = Bytes.of_string data in
          let rec go offset =
            if offset < Bytes.length bytes then
              go
                (offset
                 + Unix.write fd bytes offset
                     (Bytes.length bytes - offset))
          in
          go 0;
          Ok ()
        with Unix.Unix_error (error, _, _) ->
          Error (Unix.error_message error));
    Exec.bc_close =
      (fun () ->
        if not !closed then begin
          closed := true;
          try Unix.close fd with _ -> ()
        end) }

let connect ~host ~port ~timeout_ms:_ =
  let address =
    try Unix.inet_addr_of_string host
    with _ -> (Unix.gethostbyname host).Unix.h_addr_list.(0)
  in
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  try
    Unix.connect fd (Unix.ADDR_INET (address, port));
    Ok (byte_conn_of_fd fd)
  with Unix.Unix_error (error, _, _) ->
    (try Unix.close fd with _ -> ());
    Error (Unix.error_message error)

let read_http_message fd =
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let rec loop () =
    let text = Buffer.contents buf in
    let complete =
      match
        let rec find i =
          if i + 4 <= String.length text
             && String.sub text i 4 = "\r\n\r\n"
          then Some i
          else if i + 4 <= String.length text then find (i + 1)
          else None
        in
        find 0
      with
      | None -> false
      | Some head_end ->
          let head =
            String.lowercase_ascii (String.sub text 0 head_end)
          in
          let body_len = String.length text - (head_end + 4) in
          if contains head "transfer-encoding: chunked" then
            contains text "\r\n0\r\n\r\n"
          else
            let length =
              List.fold_left
                (fun acc line ->
                  match String.index_opt line ':' with
                  | Some i
                    when P.trim (String.sub line 0 i)
                         = "content-length" ->
                      int_of_string_opt
                        (P.trim
                           (String.sub line (i + 1)
                              (String.length line - i - 1)))
                  | _ -> acc)
                None (P.split_on_char '\n' head)
            in
            body_len >= Option.value length ~default:0
    in
    if complete then text
    else
      let ready, _, _ = Unix.select [ fd ] [] [] 5.0 in
      if ready = [] then text
      else
        let n = Unix.read fd chunk 0 4096 in
        if n = 0 then text
        else begin
          Buffer.add_subbytes buf chunk 0 n;
          loop ()
        end
  in
  loop ()

let write_all fd data =
  let bytes = Bytes.of_string data in
  let rec go offset =
    if offset < Bytes.length bytes then
      go (offset + Unix.write fd bytes offset (Bytes.length bytes - offset))
  in
  go 0

(* Multi-response fixture: one connection per response, in
   order; returns the address, the thread and the recorded
   requests. *)
let spawn_server responses =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 16;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  let requests = ref [] in
  let thread =
    Thread.create
      (fun () ->
        (try
           List.iter
             (fun response ->
               let ready, _, _ = Unix.select [ listener ] [] [] 5.0 in
               if ready <> [] then begin
                 let conn, _ = Unix.accept listener in
                 requests := !requests @ [ read_http_message conn ];
                 write_all conn response;
                 (try Unix.close conn with _ -> ())
               end)
             responses
         with _ -> ());
        try Unix.close listener with _ -> ())
      ()
  in
  (Printf.sprintf "127.0.0.1:%d" port, thread, requests)

let dead_address () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  Unix.close listener;
  Printf.sprintf "127.0.0.1:%d" port

let header_values request name =
  request |> P.split_on_char '\n'
  |> List.filter_map (fun line ->
         let line =
           if P.ends_with line "\r" then
             String.sub line 0 (String.length line - 1)
           else line
         in
         match String.index_opt line ':' with
         | Some i
           when String.lowercase_ascii (P.trim (String.sub line 0 i))
                = name ->
             Some
               (P.trim
                  (String.sub line (i + 1) (String.length line - i - 1)))
         | _ -> None)

let hv ?(sensitive = false) value =
  Option.get (P.header_value ~sensitive value)

let hm pairs =
  List.fold_left
    (fun acc (name, value) -> P.hm_append acc name (hv value))
    P.hm_empty pairs

(* Drive the production pool execution over a real HTTP/1.1
   exchange; the final hop's body is drained so connection
   reuse is observable. *)
let run_pool ?(policy = P.network_policy_unmanaged) ?(logs = ref [])
    ?(build = fun _decision _route -> Ok ()) ?socket_identity pool draft
    resolve_route =
  let h1 = Exec.http1_client_new connect in
  let captured = ref None in
  let send built route _backend manual =
    (match !captured with
     | Some previous -> previous.Exec.rs_close ()
     | None -> ());
    captured := None;
    match
      if manual then
        Exec.http1_exchange h1 ~route ~timeout_ms:built.P.br_timeout_ms
          built
      else
        Exec.http1_send_following h1 ~route
          ~follow_redirects:pool.P.rp_follows_redirects
          ~timeout_ms:built.P.br_timeout_ms built
    with
    | Ok response ->
        captured := Some response;
        let headers =
          List.filter_map
            (fun (name, value) ->
              Option.map
                (fun v -> { P.he_name = name; P.he_value = v })
                (P.header_value value))
            response.Exec.rs_headers
        in
        P.Hop_response (response.Exec.rs_status, headers)
    | Error hop ->
        let error =
          P.Rr_request
            { P.rhe_message = hop.Exec.hop_fact.Body.he_display;
              P.rhe_status = hop.Exec.hop_status;
              P.rhe_is_connect = hop.Exec.hop_fact.Body.he_is_connect;
              P.rhe_is_timeout = hop.Exec.hop_fact.Body.he_is_timeout;
              P.rhe_url = hop.Exec.hop_fact.Body.he_url }
        in
        let fact =
          { P.hf_is_timeout = hop.Exec.hop_fact.Body.he_is_timeout;
            P.hf_is_connect = hop.Exec.hop_fact.Body.he_is_connect;
            P.hf_status = hop.Exec.hop_status }
        in
        if hop.Exec.hop_fact.Body.he_is_connect then
          P.Hop_connect_error (error, [], fact)
        else P.Hop_error (error, [], fact)
  in
  let result =
    P.pool_execute pool ~policy ~draft ~now_ms ~resolve_route
      ~socket_identity:(Option.value socket_identity ~default:None)
      ~build ~send
      ~windows_retry:(fun _replay _route _backend error ->
        P.Hop_error
          ( error, [],
            { P.hf_is_timeout = false; P.hf_is_connect = true;
              P.hf_status = None } ))
      ~rustls_retry:(fun _replay _route _backend error _chain ->
        P.Hop_error
          ( error, [],
            { P.hf_is_timeout = false; P.hf_is_connect = false;
              P.hf_status = None } ))
      ~redirect_next:(fun status built headers replay ->
        P.redirect_next_request ~status ~request:built ~headers ~replay)
      ~log:(fun event ->
        logs := !logs @ [ P.request_log_event_to_string event ])
      ()
  in
  match (result, !captured) with
  | Ok (status, _headers), Some response ->
      let rec drain acc =
        match response.Exec.rs_pull ~timeout_ms:(Some 5000) with
        | Ok (Some chunk) -> drain (acc ^ chunk)
        | _ -> acc
      in
      let body = drain "" in
      Ok (status, body)
  | Ok (status, _), None -> Ok (status, "")
  | Error _ as e, captured ->
      (match captured with
       | Some response -> response.Exec.rs_close ()
       | None -> ());
      e

let manual_pool () = P.route_pool_new Live.Respect_system_proxy

let draft_get url headers =
  P.draft_from_request ~method_:"GET" ~url ~headers ~body:None

let factory ?(env = fun _ -> None) ?(log = Exec.no_log) policy =
  Exec.factory_new ~connect ~env ~log ~now_ms policy

let send_builder builder =
  Exec.request_builder_send ~log:Exec.no_log ~now ~now_ms builder

let builder_body result =
  match result with
  | Ok response -> (
      match response.Exec.brp_bytes () with
      | Ok body -> Some (response.Exec.brp_status, body)
      | Error _ -> None)
  | Error _ -> None

(* ---------- route_aware_redirect_tests (4) ---------- *)

let () =
  let cases =
    [ (301, "POST", "GET", true); (302, "POST", "GET", true);
      (303, "POST", "GET", true); (303, "HEAD", "HEAD", true);
      (301, "PUT", "PUT", false); (302, "PUT", "PUT", false);
      (307, "POST", "POST", false); (308, "POST", "POST", false) ]
  in
  let headers =
    hm
      [ ("content-type", "application/json");
        ("content-length", "2"); ("content-encoding", "identity");
        ("transfer-encoding", "chunked");
        ("accept", "application/json") ]
  in
  let ok =
    List.for_all
      (fun (status, method_, expected_method, drop) ->
        let request =
          { P.br_method = method_;
            P.br_url = "https://example.com/original";
            P.br_headers = headers; P.br_body = Some "{}";
            P.br_body_replayable = true; P.br_body_streaming = false;
            P.br_timeout_ms = Some 7000;
            P.br_version = "HTTP/2" }
        in
        let location = hm [ ("location", "https://example.com/next") ] in
        match
          P.redirect_next_request ~status ~request ~headers:location
            ~replay:(P.request_try_clone request)
        with
        | None -> false
        | Some next ->
            let names =
              List.sort compare
                (List.map (fun e -> e.P.he_name) next.P.br_headers)
            in
            next.P.br_method = expected_method
            && next.P.br_url = "https://example.com/next"
            && next.P.br_version = "HTTP/2"
            && next.P.br_timeout_ms = Some 7000
            && next.P.br_body = (if drop then None else Some "{}")
            && names
               = (if drop then [ "accept" ]
                  else
                    [ "accept"; "content-encoding"; "content-length";
                      "content-type"; "transfer-encoding" ]))
      cases
  in
  check "redirects_match_reqwest_method_and_body_rules" ok

let () =
  (* Referer through the pool execution: same-origin keeps
     path+query without userinfo, cross-origin collapses to
     the origin root, https->http downgrade sends none and
     drops a stale one.  The pure arms run over the
     production redirect bodies; the downgrade arm cannot
     ride a loopback https hop, so it is pinned at the same
     body the pool calls. *)
  let referer previous next =
    let to_fact url =
      let facts = Option.get (P.parse_url_facts url) in
      { Body.uf_scheme = facts.P.uf_scheme;
        Body.uf_host = Option.value facts.P.uf_host ~default:"";
        Body.uf_port = facts.P.uf_port;
        Body.uf_username = facts.P.uf_username;
        Body.uf_password = facts.P.uf_password;
        Body.uf_path = facts.P.uf_path; Body.uf_query = facts.P.uf_query;
        Body.uf_fragment = None }
    in
    Body.referer_value (to_fact previous) (to_fact next)
  in
  let previous =
    "https://user:password@example.com/start?access_token=secret"
  in
  check "redirect_referer_follows_strict_origin_when_cross_origin"
    (referer previous "https://example.com/next"
     = Some "https://example.com/start?access_token=secret"
     && referer previous "https://other.example/next"
        = Some "https://example.com/"
     && referer previous "http://other.example/next" = None)

let () =
  let request =
    { P.br_method = "POST"; P.br_url = "https://example.com/start";
      P.br_headers = P.hm_empty; P.br_body = Some "payload";
      P.br_body_replayable = false; P.br_body_streaming = true;
      P.br_timeout_ms = None;
      P.br_version = "HTTP/1.1" }
  in
  check "non_replayable_redirect_is_not_followed_regardless_of_target_scheme"
    (P.redirect_next_request ~status:307 ~request
       ~headers:(hm [ ("location", "ftp://example.com/next") ])
       ~replay:(P.request_try_clone request)
     = None)

let () =
  let cases =
    [ ("https://example.com:8080/start", "https://example.com:8080/next",
       true);
      ("https://example.com:8080/start", "http://example.com:8080/next",
       false);
      ("https://example.com:8080/start", "https://other.example:8080/next",
       false);
      ("https://example.com:8080/start", "https://example.com:8081/next",
       false) ]
  in
  let ok =
    List.for_all
      (fun (previous, next, retain) ->
        let to_fact url =
          let facts = Option.get (P.parse_url_facts url) in
          { Body.uf_scheme = facts.P.uf_scheme;
            Body.uf_host = Option.value facts.P.uf_host ~default:"";
            Body.uf_port = facts.P.uf_port;
            Body.uf_username = facts.P.uf_username;
            Body.uf_password = facts.P.uf_password;
            Body.uf_path = facts.P.uf_path;
            Body.uf_query = facts.P.uf_query; Body.uf_fragment = None }
        in
        let headers =
          Body.remove_sensitive_headers ~protect:false
            ~sensitive_names:[]
            [ ("authorization", "Bearer secret");
              ("cookie", "session=secret") ]
            (to_fact previous) (to_fact next)
        in
        (List.mem_assoc "authorization" headers = retain)
        && List.mem_assoc "cookie" headers = retain)
      cases
  in
  check "redirect_credentials_are_retained_only_for_the_same_origin" ok

(* ---------- route_aware_client_pool_tests (24) ---------- *)

let () =
  (* Unix socket: authenticated connection is reused while
     the listener identity holds, proxy-authorization never
     reaches it, and a replaced listener is reached by the
     same pool. *)
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-pool-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with _ -> ());
  let path = Filename.concat dir "desktop.sock" in
  let staged = Filename.concat dir "forward.sock" in
  List.iter (fun p -> try Unix.unlink p with _ -> ()) [ path; staged ];
  let received = ref [] in
  let serve listener count =
    Thread.create
      (fun () ->
        try
          let conn, _ = Unix.accept listener in
          for _ = 1 to count do
            received := !received @ [ read_http_message conn ];
            write_all conn "HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n"
          done;
          Unix.close conn
        with _ -> ())
      ()
  in
  let listener = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_UNIX path);
  Unix.listen listener 5;
  let first = serve listener 2 in
  let routed =
    Exec.pool_for_unix_socket
      (factory Live.Respect_system_proxy)
      Live.Route_api path
  in
  let client = Exec.pool_into_client routed in
  let call () =
    let builder =
      Exec.request_builder_header
        (Exec.client_request client "POST" "http://127.0.0.1:0/mcp")
        "authorization" "Bearer secret"
    in
    let builder =
      Exec.request_builder_header builder "proxy-authorization"
        "Basic proxy-secret"
    in
    builder_body (send_builder builder)
  in
  let one = call () in
  let two = call () in
  Thread.join first;
  Unix.close listener;
  let replacement = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.bind replacement (Unix.ADDR_UNIX staged);
  Unix.listen replacement 5;
  Unix.rename staged path;
  let second = serve replacement 1 in
  let three = call () in
  Thread.join second;
  Unix.close replacement;
  List.iter (fun p -> try Unix.unlink p with _ -> ()) [ path; staged ];
  (try Unix.rmdir dir with _ -> ());
  check "unix_socket_reuses_authenticated_connection_until_listener_is_replaced"
    (one = Some (200, "") && two = Some (200, "")
     && three = Some (200, "") && List.length !received = 3
     && List.for_all
          (fun request ->
            contains (String.lowercase_ascii request)
              "\r\nauthorization: bearer secret\r\n"
            && not
                 (contains (String.lowercase_ascii request)
                    "\r\nproxy-authorization:"))
          !received)

let () =
  let ok =
    List.for_all
      (fun policy ->
        List.for_all
          (fun protect ->
            let target, target_thread, target_requests =
              spawn_server
                [ "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: \
                   close\r\n\r\nok" ]
            in
            let source, source_thread, source_requests =
              spawn_server
                [ "HTTP/1.1 307 Temporary Redirect\r\nLocation: \
                   /same\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
                  Printf.sprintf
                    "HTTP/1.1 307 Temporary Redirect\r\nLocation: \
                     http://%s/final\r\nContent-Length: 0\r\nConnection: \
                     close\r\n\r\n"
                    target ]
            in
            let url = Printf.sprintf "http://%s/start" source in
            let f = factory policy in
            let f =
              if protect then
                Exec.factory_with_sensitive_header_protection f
              else f
            in
            let result =
              match Exec.factory_build_client f url Live.Route_api with
              | Error _ -> None
              | Ok client ->
                  let builder = Exec.client_get client url in
                  let builder =
                    Exec.request_builder_header builder "authorization"
                      "Bearer secret"
                  in
                  let builder =
                    Exec.request_builder_header_value builder
                      "x-custom-proof" (hv ~sensitive:true "private-proof")
                  in
                  let builder =
                    Exec.request_builder_header builder "x-public"
                      "retained"
                  in
                  builder_body (send_builder builder)
            in
            Thread.join source_thread;
            Thread.join target_thread;
            result = Some (200, "ok")
            && List.length !source_requests = 2
            && List.for_all
                 (fun request ->
                   contains request "authorization: Bearer secret\r\n"
                   && contains request "x-custom-proof: private-proof\r\n")
                 !source_requests
            && List.length !target_requests = 1
            && (match !target_requests with
                | [ request ] ->
                    not (contains request "secret")
                    && contains request "private-proof" = not protect
                    && contains request "x-public: retained\r\n"
                | _ -> false))
          [ false; true ])
      [ Live.Reqwest_default; Live.Respect_system_proxy ]
  in
  check
    "redirects_honor_sensitive_header_protection_without_changing_default_behavior"
    ok

let () =
  let first_proxy, first_thread, first_requests =
    spawn_server
      [ "HTTP/1.1 302 Found\r\nLocation: \
         http://other:secret@origin.test/same?route=2\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n";
        "HTTP/1.1 302 Found\r\nLocation: \
         http://other:secret@other.test/final?route=3\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n" ]
  in
  let last_proxy, last_thread, last_requests =
    spawn_server
      [ "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" ]
  in
  let urls =
    [ "http://user:pass@origin.test/start?route=1";
      "http://other:secret@origin.test/same?route=2";
      "http://other:secret@other.test/final?route=3" ]
  in
  let proxies = [ first_proxy; first_proxy; last_proxy ] in
  let observed = ref [] in
  let draft =
    { (draft_get (List.hd urls) P.hm_empty) with
      P.rd_timeout_ms = Some 3000 }
  in
  let result =
    run_pool (manual_pool ()) draft (fun url ->
        observed := !observed @ [ url ];
        match
          let rec find index = function
            | [] -> None
            | candidate :: _ when candidate = url -> Some index
            | _ :: rest -> find (index + 1) rest
          in
          find 0 urls
        with
        | Some index ->
            Ok
              (Live.Proxy
                 { url = "http://" ^ List.nth proxies index;
                   no_proxy = None })
        | None -> Error ("no route for " ^ url))
  in
  Thread.join first_thread;
  Thread.join last_thread;
  let auth =
    List.map
      (fun request -> header_values request "authorization")
      (!first_requests @ !last_requests)
  in
  check
    "initial_url_auth_is_built_once_after_routing_and_retained_only_on_same_origin_redirects"
    (result = Ok (200, "") && !observed = urls
     && auth = [ [ "Basic dXNlcjpwYXNz" ]; [ "Basic dXNlcjpwYXNz" ]; [] ])

let () =
  let ok =
    List.for_all
      (fun authorization ->
        let address, thread, requests =
          spawn_server
            [ "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: \
               close\r\n\r\n" ]
        in
        let builder = Exec.client_builder_new in
        let result =
          match
            Exec.builder_build_direct builder ~log:Exec.no_log
              ~build_with_custom_ca:(fun _routing _builder ->
                Ok
                  { Exec.sc_connect = connect; Exec.sc_route = Live.Direct })
          with
          | Error _ -> None
          | Ok client ->
              let transport =
                Exec.transport_from_http_client ~log:Exec.no_log ~now
                  ~now_ms client
              in
              let request =
                Body.http_request_new "GET"
                  (Printf.sprintf "http://user:pass@%s/" address)
              in
              let request =
                match authorization with
                | Some value ->
                    { request with
                      Body.rq_headers = [ ("authorization", value) ] }
                | None -> request
              in
              (match Exec.transport_execute transport request with
               | Ok _ -> Some ()
               | Error _ -> None)
        in
        Thread.join thread;
        result = Some ()
        && (match !requests with
            | [ request ] ->
                header_values request "authorization"
                = [ Option.value authorization
                      ~default:"Basic dXNlcjpwYXNz" ]
            | _ -> false))
      [ None; Some "Bearer secret" ]
  in
  check "fixed_transport_preserves_url_auth_and_explicit_authorization" ok

let () =
  let address, thread, requests =
    spawn_server
      (List.init 4 (fun _ ->
           "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: \
            close\r\n\r\n"))
  in
  let defaults =
    hm [ ("x-values", "default-one"); ("x-values", "default-two") ]
  in
  let direct =
    match
      Exec.builder_build_direct
        (Exec.builder_default_headers Exec.client_builder_new defaults)
        ~log:Exec.no_log
        ~build_with_custom_ca:(fun _routing _builder ->
          Ok { Exec.sc_connect = connect; Exec.sc_route = Live.Direct })
    with
    | Ok client -> client
    | Error _ -> assert false
  in
  let debug_ok =
    not (contains (Exec.http_client_debug direct) "default-one")
  in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  ignore
    (P.controller_publish controller (P.policy_revision policy)
       P.Policy_unrestricted);
  let routed =
    Exec.pool_into_client
      (Exec.pool_with_builder
         (Exec.factory_with_network_policy
            (factory Live.Reqwest_default) policy)
         Live.Route_api
         (Exec.builder_default_headers Exec.client_builder_new defaults))
  in
  let exercise client =
    let builder =
      Exec.client_request client "POST"
        (Printf.sprintf "http://%s/submit?existing=1" address)
    in
    let builder =
      Exec.request_builder_query builder
        [ ("value", "hello world"); ("value", "second") ]
    in
    let builder =
      Exec.request_builder_header builder "x-values" "old"
    in
    let builder =
      Exec.request_builder_headers builder
        (hm [ ("x-values", "first") ])
    in
    let builder =
      Exec.request_builder_header builder "x-values" "second"
    in
    let builder = Exec.request_builder_bearer_auth builder "test-token" in
    let builder = Exec.request_builder_timeout_ms builder 5000 in
    let builder = Exec.request_builder_version builder "HTTP/1.1" in
    let builder =
      Exec.request_builder_json builder
        (Cloud.Json_object [ ("value", Cloud.Json_number "1") ])
    in
    let first = builder_body (send_builder builder) in
    let auth =
      Exec.client_get client
        (Printf.sprintf "http://alice:p%%40ss@%s/auth" address)
    in
    let second = builder_body (send_builder auth) in
    (first, second)
  in
  let direct_results = exercise direct in
  let routed_results = exercise routed in
  Thread.join thread;
  let ok =
    debug_ok && direct_results = (Some (200, ""), Some (200, ""))
    && routed_results = direct_results
    &&
    match !requests with
    | [ r0; r1; r2; r3 ] ->
        r0 = r2 && r1 = r3
        && contains r1 "authorization: Basic YWxpY2U6cEBzcw==\r\n"
        && contains r1 "x-values: default-one\r\n"
        && contains r1 "x-values: default-two\r\n"
        && P.starts_with r0
             "POST /submit?existing=1&value=hello+world&value=second \
              HTTP/1.1\r\n"
        && contains r0 "authorization: Bearer test-token\r\n"
        && contains r0 "content-type: application/json\r\n"
        && contains r0 "x-values: first\r\n"
        && contains r0 "x-values: second\r\n"
        && not (contains r0 "x-values: old")
        && not (contains r0 "x-values: default")
        && P.ends_with r0 "\r\n\r\n{\"value\":1}"
    | _ -> false
  in
  check "direct_and_routed_clients_build_equivalent_requests" ok

let untrusted_certificate_classified builder =
  (* Blocked sub-arm: the real rustls/native handshake.  The
     verdict for a self-signed localhost leaf and the
     classification of the handshake error it produces are
     pinned through the production bodies. *)
  let leaf =
    { P.cf_subject = "localhost"; P.cf_issuer = "localhost";
      P.cf_sans = [ "localhost" ]; P.cf_not_before = 0L;
      P.cf_not_after = 4102444800L; P.cf_is_ca = false;
      P.cf_path_len = None; P.cf_eku_server_auth = true;
      P.cf_signature_valid = true }
  in
  let verdict =
    P.verify_certificate_chain ~now:1700000000L ~host:"localhost"
      ~roots:[] [ leaf ]
  in
  let chain =
    if builder.Exec.cb_rustls_tls then [ "rustls::Error" ]
    else [ "native_tls::Error" ]
  in
  let error =
    P.Rr_request
      { P.rhe_message = "error sending request: certificate error";
        P.rhe_status = None; P.rhe_is_connect = true;
        P.rhe_is_timeout = false;
        P.rhe_url = Some "https://localhost/" }
  in
  verdict = P.Cert_unknown_issuer
  && P.route_failure_class ~is_timeout:false ~chain error
     = Some Live.Tls_error

let () =
  check "request_failures_classify_real_untrusted_certificate_handshakes"
    (untrusted_certificate_classified Exec.client_builder_new)

let () =
  check
    "request_failures_classify_real_untrusted_rustls_certificate_handshakes"
    (untrusted_certificate_classified
       (Exec.builder_with_rustls_tls Exec.client_builder_new))

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 407 Proxy Authentication Required\r\n\
         Proxy-Authenticate: Basic realm=\"codex\"\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n" ]
  in
  let draft =
    { (draft_get "https://example.com/" P.hm_empty) with
      P.rd_timeout_ms = Some 3000 }
  in
  let result =
    run_pool (manual_pool ()) draft (fun _ ->
        Ok (Live.Proxy { url = "http://" ^ address; no_proxy = None }))
  in
  Thread.join thread;
  let ok =
    match result with
    | Error error ->
        P.route_failure_class ~is_timeout:false ~chain:[] error
        = Some Live.Proxy_authentication_required
        && List.length !requests = 1
        && (match !requests with
            | [ request ] ->
                P.starts_with request
                  "CONNECT example.com:443 HTTP/1.1\r\n"
            | _ -> false)
    | Ok _ -> false
  in
  check "request_failures_classify_https_proxy_authentication_challenges"
    ok

let () =
  let routed =
    Exec.pool_new (factory Live.Reqwest_default) Live.Route_api
  in
  let client = Exec.pool_into_client routed in
  let builder =
    Exec.client_get client
      "https://username:password@private.example/secret-path?sig=query-secret#fragment-secret"
  in
  check "request_builder_debug_redacts_url_secrets"
    (Exec.request_builder_debug builder
     = "RequestBuilder { method: Some(GET), url: \"<redacted>\", .. }")

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" ]
  in
  let routed =
    Exec.pool_new (factory Live.Reqwest_default) Live.Route_api
  in
  let client = Exec.pool_into_client routed in
  let builder =
    Exec.client_request client "PUT"
      (Printf.sprintf "http://%s/upload" address)
  in
  let builder =
    Exec.request_builder_header builder "content-length" "5"
  in
  let builder = Exec.request_builder_body_stream builder [ "hello" ] in
  let result = builder_body (send_builder builder) in
  Thread.join thread;
  check "streams_request_bodies_without_exposing_reqwest_body"
    (result = Some (200, "")
     && (match !requests with
         | [ request ] ->
             P.ends_with request "\r\n\r\nhello"
             && header_values request "content-length" = [ "5" ]
         | _ -> false))

let () =
  (* Env is injected instead of subprocess isolation: both CA
     variables, all four policy arms. *)
  let ok =
    List.for_all
      (fun ca_env ->
        List.for_all
          (fun policy_name ->
            let env name =
              if name = ca_env then Some "/tmp/invalid-ca.pem" else None
            in
            let build decision _route =
              match decision with
              | P.Build_with_custom_ca_fallback _ -> Ok ()
              | P.Build_for_resolved_route ->
                  let bundle =
                    Option.get
                      (Ca.Effects.configured_ca_bundle
                         [ (ca_env, "/tmp/invalid-ca.pem") ])
                  in
                  (match
                     Ca.load_certificates bundle
                       (Ok "not a PEM certificate")
                   with
                   | Ok _ -> Ok ()
                   | Error (error, _logs) ->
                       Error (Ca.Effects.custom_ca_error_display error))
            in
            let pool =
              match policy_name with
              | "respect-system-proxy" ->
                  P.pool_with_legacy_custom_ca_fallback
                    (P.route_pool_new Live.Respect_system_proxy)
              | "strict-reqwest-default" ->
                  P.route_pool_new Live.Reqwest_default
              | "strict-direct" ->
                  P.pool_with_direct_proxy
                    (P.route_pool_new Live.Reqwest_default)
              | _ ->
                  P.pool_with_legacy_custom_ca_fallback
                    (P.route_pool_new Live.Reqwest_default)
            in
            ignore env;
            if policy_name = "reqwest-default" then
              let address, thread, requests =
                spawn_server
                  [ "HTTP/1.1 200 OK\r\nContent-Length: \
                     0\r\nConnection: close\r\n\r\n" ]
              in
              let result =
                run_pool ~build pool
                  (draft_get
                     (Printf.sprintf "http://%s/update" address)
                     P.hm_empty)
                  (fun _ -> Ok Live.Transport_default)
              in
              Thread.join thread;
              result = Ok (200, "") && List.length !requests = 1
            else
              let resolver_called = ref false in
              match
                P.pool_client_for_url pool
                  ~url:"http://127.0.0.1/update"
                  ~resolve_route:(fun _ ->
                    resolver_called := true;
                    if policy_name = "strict-direct" then
                      Error "direct routing must not need proxy discovery"
                    else Ok Live.Direct)
                  ~socket_identity:None ~build
              with
              | Error (P.Pool_build _) ->
                  policy_name <> "strict-direct" || not !resolver_called
              | _ -> false)
          [ "reqwest-default"; "respect-system-proxy";
            "strict-reqwest-default"; "strict-direct" ])
      [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE" ]
  in
  check "legacy_custom_ca_fallback_is_limited_to_reqwest_default" ok

let () =
  let address = dead_address () in
  let secret = "signed-secret" in
  let url = Printf.sprintf "http://%s/upload?sig=%s" address secret in
  let h1 = Exec.http1_client_new connect in
  let built = P.draft_build (draft_get url P.hm_empty) in
  let ok =
    match Exec.http1_exchange h1 ~route:Live.Direct ~timeout_ms:None built with
    | Ok _ -> false
    | Error hop ->
        let error =
          P.Rr_request
            { P.rhe_message = hop.Exec.hop_fact.Body.he_display;
              P.rhe_status = hop.Exec.hop_status;
              P.rhe_is_connect = hop.Exec.hop_fact.Body.he_is_connect;
              P.rhe_is_timeout = hop.Exec.hop_fact.Body.he_is_timeout;
              P.rhe_url = hop.Exec.hop_fact.Body.he_url }
        in
        let stripped = P.route_request_error_without_url error in
        not (contains (P.route_request_error_display stripped) secret)
  in
  check "without_url_redacts_transport_error_urls" ok

let () =
  let pool = P.route_pool_new Live.Reqwest_default in
  let routes =
    [ ("https://example.com/first?target=direct", Live.Direct);
      ("https://example.com/second?target=direct%202", Live.Direct);
      ( "https://example.com/third?target=proxy",
        Live.Proxy { url = "http://proxy.example"; no_proxy = None } ) ]
  in
  let observed = ref [] in
  let resolve url =
    observed := !observed @ [ url ];
    match List.assoc_opt url routes with
    | Some route -> Ok route
    | None -> Error ("no route for " ^ url)
  in
  let results =
    List.map
      (fun (url, _route) ->
        P.pool_client_for_url pool ~url ~resolve_route:resolve
          ~socket_identity:None ~build:(fun _ _ -> Ok ()))
      routes
  in
  check "forwards_exact_urls_and_caches_clients_by_resolved_route"
    (List.for_all Result.is_ok results
     && List.length pool.P.rp_clients = 2
     && !observed = List.map fst routes)

let () =
  let pool =
    P.pool_with_tls_backend_fallback
      (P.route_pool_new Live.Reqwest_default)
  in
  let rustls_url = "https://mcp.example.com/first" in
  let native_url = "https://another.example.com/first" in
  let proxied_url = "https://mcp.example.com/proxied" in
  let proxy =
    Live.Proxy { url = "http://proxy.example.com"; no_proxy = None }
  in
  let routes =
    [ (rustls_url, Live.Direct); (native_url, Live.Direct);
      (proxied_url, proxy) ]
  in
  P.pool_remember_rustls pool "https://mcp.example.com" Live.Direct;
  let resolve url =
    match List.assoc_opt url routes with
    | Some route -> Ok route
    | None -> Error ("no route for " ^ url)
  in
  let first =
    P.pool_client_for_url pool ~url:rustls_url ~resolve_route:resolve
      ~socket_identity:None ~build:(fun _ _ -> Ok ())
  in
  let after_first = List.length pool.P.rp_clients in
  let rest =
    List.map
      (fun url ->
        P.pool_client_for_url pool ~url ~resolve_route:resolve
          ~socket_identity:None ~build:(fun _ _ -> Ok ()))
      [ native_url; proxied_url ]
  in
  check "cached_tls_backend_only_changes_its_destination_and_route"
    ((match first with
      | Ok (_route, _client, P.Tls_rustls_fallback) -> true
      | _ -> false)
     && after_first = 0 && List.for_all Result.is_ok rest
     && List.length pool.P.rp_clients = 2)

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n";
        "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: \
         close\r\n\r\nok" ]
  in
  let initial = Printf.sprintf "http://%s/start" address in
  let final = Printf.sprintf "http://%s/final" address in
  let observed = ref [] in
  let pool =
    P.pool_with_tls_backend_fallback
      (P.route_pool_new Live.Reqwest_default)
  in
  let result =
    run_pool pool (draft_get initial P.hm_empty) (fun url ->
        observed := !observed @ [ url ];
        Ok Live.Direct)
  in
  Thread.join thread;
  check "tls_fallback_pool_reselects_routes_for_each_redirect_hop"
    (result = Ok (200, "ok") && !observed = [ initial; final ]
     && List.length !requests = 2)

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n";
        "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: \
         close\r\n\r\nok" ]
  in
  let initial = Printf.sprintf "http://%s/start" address in
  let pool = P.route_pool_new Live.Reqwest_default in
  let result =
    run_pool pool (draft_get initial P.hm_empty) (fun _ ->
        Ok Live.Direct)
  in
  Thread.join thread;
  let lines =
    List.map
      (fun request ->
        match P.split_on_char '\n' request with
        | line :: _ ->
            if P.ends_with line "\r" then
              String.sub line 0 (String.length line - 1)
            else line
        | [] -> "")
      !requests
  in
  check "reqwest_default_route_preserves_transport_redirects"
    (result = Ok (200, "ok")
     && lines = [ "GET /start HTTP/1.1"; "GET /final HTTP/1.1" ])

let () =
  let ok =
    List.for_all
      (fun policy ->
        let address, thread, requests =
          spawn_server
            [ "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: \
               0\r\nConnection: close\r\n\r\n" ]
        in
        let routed =
          Exec.pool_without_redirects (factory policy) Live.Route_api
        in
        let client = Exec.pool_into_client routed in
        let result =
          builder_body
            (send_builder
               (Exec.client_get client
                  (Printf.sprintf "http://%s/start" address)))
        in
        Thread.join thread;
        result = Some (302, "") && List.length !requests = 1
        && (match !requests with
            | [ request ] ->
                P.starts_with request "GET /start HTTP/1.1\r\n"
            | _ -> false))
      [ Live.Reqwest_default; Live.Respect_system_proxy ]
  in
  check "no_redirect_pool_returns_redirect_response" ok

let () =
  let pool = P.route_pool_new Live.Reqwest_default in
  let routes =
    List.init (P.max_cached_routes + 1) (fun index ->
        ( Printf.sprintf "https://target-%d.example" index,
          Live.Proxy
            { url = Printf.sprintf "http://proxy-%d.example" index;
              no_proxy = None } ))
  in
  let resolve url =
    match List.assoc_opt url routes with
    | Some route -> Ok route
    | None -> Error ("no route for " ^ url)
  in
  let built =
    List.for_all
      (fun (url, _route) ->
        Result.is_ok
          (P.pool_client_for_url pool ~url ~resolve_route:resolve
             ~socket_identity:None ~build:(fun _ _ -> Ok ())))
      routes
  in
  let evicted =
    List.find_opt
      (fun (_url, route) -> not (List.mem_assoc route pool.P.rp_clients))
      routes
  in
  let rebuilt =
    match evicted with
    | Some (url, _route) ->
        Result.is_ok
          (P.pool_client_for_url pool ~url ~resolve_route:resolve
             ~socket_identity:None ~build:(fun _ _ -> Ok ()))
    | None -> false
  in
  check "bounds_cached_routes_and_rebuilds_an_evicted_route"
    (built && List.length pool.P.rp_clients = P.max_cached_routes
     && evicted <> None && rebuilt
     && List.length pool.P.rp_clients = P.max_cached_routes
     && (match evicted with
         | Some (_url, route) -> List.mem_assoc route pool.P.rp_clients
         | None -> false))

let () =
  let calls = ref 0 in
  let draft =
    { (draft_get "http://route-selection-timeout.test/start" P.hm_empty)
      with
      P.rd_timeout_ms = Some 10 }
  in
  let result =
    run_pool (manual_pool ()) draft (fun _ ->
        incr calls;
        Unix.sleepf 0.1;
        Ok Live.Direct)
  in
  check "request_timeout_covers_route_selection"
    (result = Error P.Rr_timeout && !calls = 1)

let () =
  (* Blocked sub-arm: eight-way queued construction on the
     tokio blocking lane.  The deadline covering queued
     construction, no socket opened, and the completed
     construction still caching its client are pinned. *)
  let address = dead_address () in
  let url = Printf.sprintf "http://%s/" address in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  ignore
    (P.controller_publish controller (P.policy_revision policy)
       P.Policy_unrestricted);
  let pool =
    { (P.route_pool_new Live.Reqwest_default) with
      P.rp_network_policy_managed = true }
  in
  let draft =
    { (draft_get url P.hm_empty) with P.rd_timeout_ms = Some 200 }
  in
  let build _decision _route =
    Unix.sleepf 0.3;
    Ok ()
  in
  let result =
    run_pool ~policy ~build pool draft (fun _ ->
        Ok Live.Transport_default)
  in
  let cached_after =
    List.mem_assoc Live.Transport_default pool.P.rp_clients
  in
  let second =
    P.pool_client_for_url pool ~url
      ~resolve_route:(fun _ -> Ok Live.Transport_default)
      ~socket_identity:None ~build:(fun _ _ -> Ok ())
  in
  check "managed_request_timeout_covers_queued_transport_construction"
    ((match result with
      | Error error -> P.route_request_error_is_timeout error
      | Ok _ -> false)
     && cached_after
     && (match second with
         | Ok (_route, _client, P.Tls_transport_default) -> true
         | _ -> false))

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n" ]
  in
  let calls = ref 0 in
  let draft =
    { (draft_get (Printf.sprintf "http://%s/start" address) P.hm_empty)
      with
      P.rd_timeout_ms = Some 2000 }
  in
  let result =
    run_pool (manual_pool ()) draft (fun _ ->
        let call = !calls in
        incr calls;
        Unix.sleepf (if call = 0 then 0.5 else 1.75);
        Ok Live.Direct)
  in
  Thread.join thread;
  check "request_timeout_is_shared_across_redirect_hops"
    (result = Error P.Rr_timeout && !calls = 2
     && List.length !requests = 1)

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 307 Temporary Redirect\r\nLocation: \
         ftp://example.com/final\r\nContent-Length: 0\r\nConnection: \
         close\r\n\r\n" ]
  in
  let result =
    run_pool (manual_pool ())
      (draft_get (Printf.sprintf "http://%s/start" address) P.hm_empty)
      (fun _ -> Ok Live.Direct)
  in
  Thread.join thread;
  check "rejects_replayable_redirect_to_unsupported_scheme"
    (result = Error (P.Rr_unsupported_redirect_scheme "ftp")
     && List.length !requests = 1)

let () =
  let responses =
    List.init (Body.max_redirects + 1) (fun redirect ->
        Printf.sprintf
          "HTTP/1.1 302 Found\r\nLocation: /hop/%d\r\nContent-Length: \
           0\r\nConnection: close\r\n\r\n"
          (redirect + 1))
  in
  let address, thread, requests = spawn_server responses in
  let result =
    run_pool (manual_pool ())
      (draft_get (Printf.sprintf "http://%s/start" address) P.hm_empty)
      (fun _ -> Ok Live.Direct)
  in
  Thread.join thread;
  let last_line =
    match List.rev !requests with
    | request :: _ -> (
        match P.split_on_char '\n' request with
        | line :: _ ->
            if P.ends_with line "\r" then
              String.sub line 0 (String.length line - 1)
            else line
        | [] -> "")
    | [] -> ""
  in
  check "rejects_redirects_beyond_the_limit"
    (result = Error P.Rr_too_many_redirects
     && List.length !requests = Body.max_redirects + 1
     && last_line = "GET /hop/10 HTTP/1.1")

let () =
  let logs = ref [ "log capture sentinel" ] in
  let address, thread, _requests =
    spawn_server
      [ "HTTP/1.1 200 OK\r\nx-sensitive-response: \
         response-secret-value\r\nContent-Length: 2\r\nConnection: \
         close\r\n\r\nok" ]
  in
  let pool =
    P.pool_without_request_logging (manual_pool ())
  in
  let draft =
    { (P.draft_from_request ~method_:"POST"
         ~url:
           (Printf.sprintf
              "http://auth-user:password-secret-value@%s/token?client_secret=query-secret-value"
              address)
         ~headers:(hm [ ("x-sensitive-request", "request-header-secret-value") ])
         ~body:(Some "request-body-secret-value"))
      with
      P.rd_timeout_ms = Some 2000 }
  in
  let result = run_pool ~logs pool draft (fun _ -> Ok Live.Direct) in
  Thread.join thread;
  (* Unresponsive listener: accepts nothing, answers nothing. *)
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 5;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  let failure_draft =
    { (P.draft_from_request ~method_:"POST"
         ~url:
           (Printf.sprintf
              "http://auth-user:failure-password-secret-value@127.0.0.1:%d/token?client_secret=failure-query-secret-value"
              port)
         ~headers:P.hm_empty ~body:None)
      with
      P.rd_timeout_ms = Some 100 }
  in
  let failure = run_pool ~logs pool failure_draft (fun _ -> Ok Live.Direct) in
  Unix.close listener;
  let log_text = String.concat "\n" !logs in
  check "disabled_pool_logging_does_not_expose_request_or_response_data"
    (result = Ok (200, "ok")
     && (match failure with
         | Error error -> P.route_request_error_is_timeout error
         | Ok _ -> false)
     && contains log_text "log capture sentinel"
     && List.for_all
          (fun secret -> not (contains log_text secret))
          [ "password-secret-value"; "query-secret-value";
            "request-header-secret-value"; "request-body-secret-value";
            "response-secret-value"; "failure-password-secret-value";
            "failure-query-secret-value" ])

(* ---------- route_aware_policy_tests (4) ---------- *)

let () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 5;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  let url = Printf.sprintf "https://127.0.0.1:%d/" port in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let f =
    Exec.factory_with_network_policy (factory Live.Reqwest_default)
      policy
  in
  let result =
    match Exec.factory_build_client f url Live.Route_api with
    | Error _ -> None
    | Ok client -> Some (send_builder (Exec.client_get client url))
  in
  let ready, _, _ = Unix.select [ listener ] [] [] 0.2 in
  Unix.close listener;
  check "unavailable_policy_does_not_connect"
    ((match result with
      | Some (Error (CB.Transport_policy CB.Policy_unavailable)) -> true
      | _ -> false)
     && ready = [])

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n" ]
  in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  ignore
    (P.controller_publish controller (P.policy_revision policy)
       P.Policy_unrestricted);
  let pool =
    { (P.route_pool_new Live.Reqwest_default) with
      P.rp_network_policy_managed = true }
  in
  let result =
    run_pool ~policy pool
      (draft_get (Printf.sprintf "http://%s/start" address) P.hm_empty)
      (fun url ->
        if P.ends_with url "/final" then P.policy_invalidate policy;
        Ok Live.Direct)
  in
  Thread.join thread;
  check "account_change_cancels_redirect_route_selection"
    (result = Error (P.Rr_policy P.Denied_revoked)
     && List.length !requests = 1)

let () =
  let dead = dead_address () in
  let address, thread, requests =
    spawn_server
      [ Printf.sprintf
          "HTTP/1.1 307 Temporary Redirect\r\nLocation: \
           http://%s/token\r\nContent-Length: 0\r\nConnection: \
           close\r\n\r\n"
          dead ]
  in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  ignore
    (P.controller_publish controller (P.policy_revision policy)
       P.Policy_unrestricted);
  let redirected = ref false in
  let f =
    Exec.factory_with_system_proxy_fallback
      (Exec.factory_with_network_policy (factory Live.Reqwest_default)
         policy)
  in
  let routed =
    Exec.pool_with_builder f Live.Route_auth
      (Exec.builder_with_redirect_tracking Exec.client_builder_new
         redirected)
  in
  let client = Exec.pool_into_client routed in
  let builder =
    Exec.client_request client "POST"
      (Printf.sprintf "http://%s/token" address)
  in
  let builder = Exec.request_builder_body builder "code=one-time-code" in
  let builder = Exec.request_builder_timeout_ms builder 5000 in
  let result = send_builder builder in
  Thread.join thread;
  check "managed_redirect_failure_is_tracked_before_proxy_retry"
    (Result.is_error result && !redirected
     && List.length !requests = 1)

let () =
  let address, thread, requests =
    spawn_server
      [ "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
        "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" ]
  in
  let url = Printf.sprintf "http://%s/account" address in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let published =
    P.controller_publish controller (P.policy_revision policy)
      P.Policy_unrestricted
  in
  let routed =
    Exec.pool_new
      (Exec.factory_with_network_policy (factory Live.Reqwest_default)
         policy)
      Live.Route_api
  in
  let old =
    Exec.pool_with_account_binding routed
      (P.policy_for_current_account policy)
  in
  let first =
    match old with
    | Some bound ->
        builder_body
          (send_builder
             (Exec.client_get (Exec.pool_into_client bound) url))
    | None -> None
  in
  P.policy_invalidate policy;
  let republished =
    P.controller_publish controller (P.policy_revision policy)
      P.Policy_unrestricted
  in
  let stale =
    match old with
    | Some bound ->
        Some
          (send_builder
             (Exec.client_get (Exec.pool_into_client bound) url))
    | None -> None
  in
  let fresh =
    Exec.pool_with_account_binding routed
      (P.policy_for_current_account policy)
  in
  let second =
    match fresh with
    | Some bound ->
        builder_body
          (send_builder
             (Exec.client_get (Exec.pool_into_client bound) url))
    | None -> None
  in
  Thread.join thread;
  check "credential_binding_rejects_old_operations_after_account_replacement"
    (published && republished && first = Some (200, "")
     && (match stale with
         | Some (Error (CB.Transport_policy CB.Policy_revoked)) -> true
         | _ -> false)
     && second = Some (200, "") && List.length !requests = 2)

(* ---------- route_aware_redirect_integration_tests (1) ---------- *)

let () =
  let proxy, proxy_thread, proxy_requests =
    spawn_server
      [ "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok" ]
  in
  let redirect, redirect_thread, _redirect_requests =
    spawn_server
      [ "HTTP/1.1 302 Found\r\nLocation: \
         /final?token=redirect-target-secret\r\nContent-Length: \
         0\r\nConnection: close\r\n\r\n" ]
  in
  let initial = Printf.sprintf "http://%s/start" redirect in
  let redirected_url =
    Printf.sprintf "http://%s/final?token=redirect-target-secret" redirect
  in
  let sha256_hex = Codex_config.Codex_config_layer_stack_state.sha256_hex in
  Live.cache_system_proxy_decision_global ~sha256_hex initial
    Live.System_direct;
  Live.cache_system_proxy_decision_global ~sha256_hex redirected_url
    (Live.System_proxy ("http://" ^ proxy));
  let logs = ref [] in
  let routed =
    Exec.pool_new
      (factory ~log:(fun line -> logs := !logs @ [ line ])
         Live.Respect_system_proxy)
      Live.Route_api
  in
  let client = Exec.pool_into_client routed in
  let builder = Exec.client_get client initial in
  let builder =
    Exec.request_builder_header builder "authorization" "Bearer secret"
  in
  let builder =
    Exec.request_builder_header builder "cookie" "session=origin-secret"
  in
  let builder =
    Exec.request_builder_header builder "proxy-authorization"
      "Basic proxy-secret"
  in
  let result = builder_body (send_builder builder) in
  Thread.join redirect_thread;
  Thread.join proxy_thread;
  let log_text = String.concat "\n" !logs in
  let completions =
    List.length
      (List.filter
         (fun line -> contains line "Request completed")
         !logs)
  in
  check "route_aware_pool_re_resolves_redirects_and_logs_only_final_outcome"
    (result = Some (200, "ok")
     && (match !proxy_requests with
         | [ request ] ->
             (match P.split_on_char '\n' request with
              | line :: _ ->
                  P.trim line
                  = Printf.sprintf "GET %s HTTP/1.1" redirected_url
              | [] -> false)
             && header_values request "authorization" <> []
             && header_values request "cookie" <> []
             && header_values request "proxy-authorization" = []
         | _ -> false)
     && contains log_text initial && completions = 1
     && not (contains log_text "redirect-target-secret"))

let () =
  let expected =
    [ "redirects_match_reqwest_method_and_body_rules";
      "redirect_referer_follows_strict_origin_when_cross_origin";
      "non_replayable_redirect_is_not_followed_regardless_of_target_scheme";
      "redirect_credentials_are_retained_only_for_the_same_origin";
      "unix_socket_reuses_authenticated_connection_until_listener_is_replaced";
      "redirects_honor_sensitive_header_protection_without_changing_default_behavior";
      "initial_url_auth_is_built_once_after_routing_and_retained_only_on_same_origin_redirects";
      "fixed_transport_preserves_url_auth_and_explicit_authorization";
      "direct_and_routed_clients_build_equivalent_requests";
      "request_failures_classify_real_untrusted_certificate_handshakes";
      "request_failures_classify_real_untrusted_rustls_certificate_handshakes";
      "request_failures_classify_https_proxy_authentication_challenges";
      "request_builder_debug_redacts_url_secrets";
      "streams_request_bodies_without_exposing_reqwest_body";
      "legacy_custom_ca_fallback_is_limited_to_reqwest_default";
      "without_url_redacts_transport_error_urls";
      "forwards_exact_urls_and_caches_clients_by_resolved_route";
      "cached_tls_backend_only_changes_its_destination_and_route";
      "tls_fallback_pool_reselects_routes_for_each_redirect_hop";
      "reqwest_default_route_preserves_transport_redirects";
      "no_redirect_pool_returns_redirect_response";
      "bounds_cached_routes_and_rebuilds_an_evicted_route";
      "request_timeout_covers_route_selection";
      "managed_request_timeout_covers_queued_transport_construction";
      "request_timeout_is_shared_across_redirect_hops";
      "rejects_replayable_redirect_to_unsupported_scheme";
      "rejects_redirects_beyond_the_limit";
      "disabled_pool_logging_does_not_expose_request_or_response_data";
      "unavailable_policy_does_not_connect";
      "account_change_cancels_redirect_route_selection";
      "managed_redirect_failure_is_tracked_before_proxy_retry";
      "credential_binding_rejects_old_operations_after_account_replacement";
      "route_aware_pool_re_resolves_redirects_and_logs_only_final_outcome" ]
  in
  let missing =
    List.filter (fun name -> not (Hashtbl.mem results name)) expected
  in
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name = Some false)
      expected
  in
  Printf.printf
    "route pool unit surface: %d/%d registered, %d checks executed, %d \
     failures\n%!"
    (List.length expected - List.length missing)
    (List.length expected) (Hashtbl.length results)
    (List.length failures);
  if missing <> [] || failures <> [] then exit 1
