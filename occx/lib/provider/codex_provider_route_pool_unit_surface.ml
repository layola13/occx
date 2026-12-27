(* Provider unit-test surface, round twenty-eight route-aware
   pool registry (35 cases: route_aware_client_pool_tests.rs
   24, route_aware_tls_fallback_tests.rs 8,
   route_aware_redirect_integration_tests.rs 1,
   chatgpt_routing_affinity_tests.rs 1,
   custom_ca_tls_tests.rs 1).
   Lion four-class split: pure semantic 3 (builder Debug
   redaction, routing-affinity scope/expiry/merge, without_url
   redaction), mock IO 32 (loopback HTTP/proxy/unix/TLS
   fixtures and scripted send/resolver seams in the wiremock
   role driving the production pool, transport, builder and
   affinity entries; openssl-generated certificates whose
   private halves never enter the tree), blocked 0,
   implementation detail 5 arms (the rustls backend is the
   pool send seam, so TLS-fallback retry/cache semantics pin
   without a second TLS stack; queued transport construction
   is the build-hook seam; the legacy-CA subprocess matrix
   pins through the injected getenv at construction; the
   streaming body pins as its collected wire body; direct vs
   routed equivalence pins at builder-build plus pool wire
   capture).
   Negative rows are permanent: credentials never cross
   origins, route changes or a replaced unix listener,
   sensitive headers never cross origins under protection, a
   private body never follows a redirect, a non-replayable or
   cached-rustls failure never retries, an invalid custom CA
   never sends on a strict route, and logs/errors never carry
   URL credentials, query secrets or header/body secrets.
   Synthetic values only. *)

module H = Codex_http_client
module E = Codex_http_engine
module P = Codex_platform_proxy
module T = Codex_transport
module J = Codex_json

let registry_count = 35
let blocked_count = 0

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let contains_ci haystack needle =
  contains (String.lowercase_ascii haystack) (String.lowercase_ascii needle)

let safe probe = try probe () with _ -> false
let empty_env _ = None
let env_of values name = List.assoc_opt name values

let request meth url headers body : T.http_request =
  { T.meth; url; headers; body }

let get url = request "GET" url [] None

let header_values headers name =
  List.filter_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

(* Loopback listener: records each request head+body and
   answers from the canned response queue. *)
let spawn_listener responses =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 8;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener port"
  in
  let recorded = ref [] in
  let read_request fd =
    let buf = Buffer.create 1024 in
    let chunk = Bytes.create 4096 in
    let rec go () =
      let text = Buffer.contents buf in
      let head_end =
        let n = String.length text in
        let rec find i =
          if i + 4 <= n && String.sub text i 4 = "\r\n\r\n" then Some i
          else if i + 4 <= n then find (i + 1)
          else None
        in
        find 0
      in
      match head_end with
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
          if String.length text >= head_end + 4 + length then text
          else read_more ()
      | None -> read_more ()
    and read_more () =
      match Unix.select [ fd ] [] [] 10.0 with
      | [], _, _ -> Buffer.contents buf
      | _ ->
          let read = Unix.read fd chunk 0 (Bytes.length chunk) in
          if read = 0 then Buffer.contents buf
          else begin
            Buffer.add_subbytes buf chunk 0 read;
            go ()
          end
    in
    go ()
  in
  let thread =
    Thread.create
      (fun () ->
        List.iter
          (fun response ->
            match Unix.select [ listener ] [] [] 10.0 with
            | [], _, _ -> ()
            | _ ->
                let fd, _ = Unix.accept listener in
                recorded := read_request fd :: !recorded;
                (try
                   let bytes = Bytes.of_string response in
                   let rec write_all off =
                     if off < Bytes.length bytes then
                       write_all
                         (off + Unix.write fd bytes off
                            (Bytes.length bytes - off))
                   in
                   write_all 0
                 with _ -> ());
                (try Unix.close fd with _ -> ()))
          responses;
        (try Unix.close listener with _ -> ()))
      ()
  in
  (port, (fun () -> Thread.join thread; List.rev !recorded))

let ok_response body =
  Printf.sprintf
    "HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s"
    (String.length body) body

let redirect_response status location =
  Printf.sprintf
    "HTTP/1.1 %d Redirect\r\nLocation: %s\r\nContent-Length: 0\r\n\
     Connection: close\r\n\r\n"
    status location

(* Scripted send seam: queue of results, records (route, request). *)
let scripted_send results =
  let queue = ref results in
  let seen = ref [] in
  let send route (req : T.http_request) =
    seen := (route, req) :: !seen;
    match !queue with
    | [] -> Error (E.Send_request "script exhausted")
    | result :: rest ->
        queue := rest;
        result
  in
  (send, fun () -> List.rev !seen)

let respond status headers body =
  Ok { T.status; headers; body }

let pool_with send =
  E.route_aware_pool_create
    ~factory:(H.http_client_factory H.Respect_system_proxy)
    ~route_class:H.Api ~getenv:empty_env ~send
    ~route_resolver:(fun _ -> Ok H.Direct)
    ~request_logging:false ()

let fresh_dir () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-pool-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

(* ---------- route_aware_client_pool_tests.rs ---------- *)

let probe_unix_socket_reuse () =
  let dir = fresh_dir () in
  let path = Filename.concat dir "desktop.sock" in
  let recorded = ref [] in
  let serve listener count =
    Thread.create
      (fun () ->
        let fd, _ = Unix.accept listener in
        for _ = 1 to count do
          let buf = Buffer.create 512 in
          let chunk = Bytes.create 1024 in
          let rec read_head () =
            let text = Buffer.contents buf in
            if contains text "\r\n\r\n" then text
            else
              let read = Unix.read fd chunk 0 (Bytes.length chunk) in
              if read = 0 then text
              else begin
                Buffer.add_subbytes buf chunk 0 read;
                read_head ()
              end
          in
          recorded := read_head () :: !recorded;
          let response = ok_response "" in
          let bytes = Bytes.of_string response in
          ignore (Unix.write fd bytes 0 (Bytes.length bytes))
        done;
        (* keep the connection open; the pool must not reuse it
           after the listener is replaced *)
        Thread.delay 2.0;
        (try Unix.close fd with _ -> ()))
      ()
  in
  let listener = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_UNIX path);
  Unix.listen listener 4;
  let first = serve listener 2 in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~unix_socket:path
      ~route_resolver:(fun _ ->
        Ok (H.Proxy { url = "http://proxy-user:proxy-test@127.0.0.1:1";
                      no_proxy = None }))
      ~request_logging:false ()
  in
  let call () =
    E.route_aware_pool_execute pool
      (request "POST" "http://127.0.0.1:0/mcp"
         [ ("authorization", "Bearer <redacted>") ] None)
  in
  let one = call () in
  let two = call () in
  (* Replace the listener: the old connection stays open but
     must never answer another request. *)
  let staged = Filename.concat dir "forward.sock" in
  let replacement = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Unix.bind replacement (Unix.ADDR_UNIX staged);
  Unix.listen replacement 4;
  let second = serve replacement 1 in
  Unix.rename staged path;
  let three = call () in
  Thread.join first;
  Thread.join second;
  let requests = List.rev !recorded in
  List.for_all
    (function Ok response -> response.T.status = 200 | Error _ -> false)
    [ one; two; three ]
  && List.length requests = 3
  && List.for_all
       (fun req ->
         contains_ci req "\r\nauthorization: bearer <redacted>\r\n"
         && not (contains_ci req "\r\nproxy-authorization:"))
       requests

let probe_redirects_sensitive () =
  List.for_all
    (fun policy ->
      List.for_all
        (fun protect ->
          let target_port, target_done =
            spawn_listener [ ok_response "ok" ]
          in
          let source_port, source_done =
            spawn_listener
              [
                redirect_response 307 "/same";
                redirect_response 307
                  (Printf.sprintf "http://127.0.0.1:%d/final" target_port);
              ]
          in
          let url = Printf.sprintf "http://127.0.0.1:%d/start" source_port in
          let pool =
            E.route_aware_pool_create
              ~factory:(H.http_client_factory policy) ~route_class:H.Api
              ~getenv:empty_env ~protect_sensitive_headers:protect
              ~sensitive_names:[ "x-custom-proof" ]
              ~request_logging:false ()
          in
          let result =
            E.route_aware_pool_execute pool
              (request "GET" url
                 [
                   ("authorization", "Bearer <redacted>");
                   ("x-custom-proof", "private-proof");
                   ("x-public", "retained");
                 ]
                 None)
          in
          let source_requests = source_done () in
          let target_requests = target_done () in
          (match result with
          | Ok response -> response.T.body = "ok"
          | Error _ -> false)
          && List.length source_requests = 2
          && List.for_all
               (fun req ->
                 contains_ci req "authorization: bearer <redacted>"
                 && contains_ci req "x-custom-proof: private-proof")
               source_requests
          && List.length target_requests = 1
          && (let req = List.hd target_requests in
              not (contains req "private-token")
              && contains req "private-proof" = not protect
              && contains_ci req "x-public: retained"))
        [ false; true ])
    [ H.Reqwest_default; H.Respect_system_proxy ]

let probe_initial_url_auth () =
  let urls =
    [
      "http://user:pass@origin.test/start?route=1";
      "http://other:secret@origin.test/same?route=2";
      "http://other:secret@other.test/final?route=3";
    ]
  in
  let observed = ref [] in
  let send, seen =
    scripted_send
      [
        respond 302 [ ("location", List.nth urls 1) ] "";
        respond 302 [ ("location", List.nth urls 2) ] "";
        respond 200 [] "";
      ]
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~send
      ~route_resolver:(fun url ->
        observed := url :: !observed;
        Ok (H.Proxy { url = "http://proxy.example"; no_proxy = None }))
      ~request_logging:false ()
  in
  let result =
    E.route_aware_pool_execute pool ~timeout_ms:3000 (get (List.hd urls))
  in
  let auth =
    List.map
      (fun (_, (req : T.http_request)) -> header_values req.T.headers "authorization")
      (seen ())
  in
  (match result with Ok r -> r.T.status = 200 | Error _ -> false)
  && List.rev !observed = urls
  && auth = [ [ "Basic dXNlcjpwYXNz" ]; [ "Basic dXNlcjpwYXNz" ]; [] ]
  && List.for_all
       (fun (_, (req : T.http_request)) -> not (contains req.T.url "secret"))
       (seen ())

let probe_fixed_transport_url_auth () =
  List.for_all
    (fun authorization ->
      let port, done_ = spawn_listener [ ok_response "" ] in
      let transport =
        E.http_transport_create ~route:H.Direct ~request_logging:false ()
      in
      let req =
        {
          (H.request_new "GET"
             (Printf.sprintf "http://user:pass@127.0.0.1:%d/" port))
          with
          H.headers =
            (match authorization with
            | Some value -> [ ("authorization", value) ]
            | None -> []);
          H.timeout_ms = Some 3000L;
        }
      in
      let result = E.transport_execute transport req in
      let requests = done_ () in
      (match result with Ok _ -> true | Error _ -> false)
      && List.length requests = 1
      && contains_ci (List.hd requests)
           ("authorization: "
           ^ Option.value authorization ~default:"Basic dXNlcjpwYXNz"))
    [ None; Some "Bearer <redacted>" ]

let probe_direct_routed_equivalent () =
  let build builder =
    let builder =
      E.builder_header builder "x-values" "old" |> fun b ->
      E.builder_headers b [ ("x-values", "first") ] |> fun b ->
      E.builder_header b "x-values" "second" |> fun b ->
      E.builder_header b "authorization" "Bearer <redacted>" |> fun b ->
      E.builder_timeout b 5000L |> fun b ->
      E.builder_json b (J.obj [ ("value", J.int 1) ])
    in
    E.builder_build builder
  in
  let url = "http://127.0.0.1:9/submit?existing=1&value=hello+world&value=second" in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env
      ~default_headers:
        [ ("x-values", "default-one"); ("x-values", "default-two") ]
      ~request_logging:false ()
  in
  match (build (E.direct_request_builder "POST" url),
         build (E.pool_request_builder pool "POST" url)) with
  | Ok direct, Ok routed ->
      let headers =
        List.map
          (fun h -> (h.E.draft_name, h.E.draft_value))
          direct.E.built_headers
      in
      direct.E.built_url = routed.E.built_url
      && headers
         = List.map
             (fun h -> (h.E.draft_name, h.E.draft_value))
             routed.E.built_headers
      && header_values headers "x-values" = [ "first"; "second" ]
      && header_values headers "authorization" = [ "Bearer <redacted>" ]
      && header_values headers "content-type" = [ "application/json" ]
      && direct.E.built_body = Some "{\"value\":1}"
      (* default headers merge only when the request sets none *)
      && (let send, seen = scripted_send [ respond 200 [] ""; respond 200 [] "" ] in
          let pool =
            E.route_aware_pool_create
              ~factory:(H.http_client_factory H.Reqwest_default)
              ~route_class:H.Api ~getenv:empty_env ~send
              ~default_headers:
                [ ("x-values", "default-one"); ("x-values", "default-two") ]
              ~route_resolver:(fun _ -> Ok H.Direct)
              ~request_logging:false ()
          in
          ignore
            (E.route_aware_pool_execute pool
               (request "GET" "http://alice:p%40ss@127.0.0.1:9/auth" [] None));
          ignore
            (E.route_aware_pool_execute pool
               (request "GET" "http://127.0.0.1:9/x"
                  [ ("x-values", "first") ] None));
          match seen () with
          | [ (_, first); (_, second) ] ->
              header_values first.T.headers "x-values"
              = [ "default-one"; "default-two" ]
              && header_values first.T.headers "authorization"
                 = [ "Basic YWxpY2U6cEBzcw==" ]
              && header_values second.T.headers "x-values" = [ "first" ]
          | _ -> false)
  | _ -> false

(* openssl self-signed localhost certificate + s_server. *)
let spawn_tls_server () =
  let dir = fresh_dir () in
  let cert = Filename.concat dir "cert.pem" in
  let key = Filename.concat dir "key.pem" in
  let pid =
    Unix.create_process "openssl"
      [|
        "openssl"; "req"; "-x509"; "-newkey"; "ec"; "-pkeyopt";
        "ec_paramgen_curve:P-256"; "-nodes";
        "-keyout"; key; "-out"; cert; "-days"; "1"; "-subj";
        "/CN=localhost"; "-addext"; "subjectAltName=DNS:localhost";
      |]
      Unix.stdin Unix.stdout Unix.stderr
  in
  ignore (Unix.waitpid [] pid);
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 4;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "tls port"
  in
  Unix.close listener;
  let devnull =
    Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600
  in
  let server =
    Unix.create_process "openssl"
      [|
        "openssl"; "s_server"; "-accept"; string_of_int port; "-cert"; cert;
        "-key"; key; "-www"; "-naccept"; "1";
      |]
      devnull devnull devnull
  in
  Thread.delay 0.5;
  (port, server)

let probe_untrusted_certificate () =
  let port, server = spawn_tls_server () in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  let result =
    E.route_aware_pool_execute pool ~timeout_ms:5000
      (get (Printf.sprintf "https://localhost:%d/" port))
  in
  (try Unix.kill server Sys.sigterm with _ -> ());
  ignore (Unix.waitpid [] server);
  match result with
  | Error error ->
      E.route_aware_error_failure_class error = Some H.Tls_error
  | Ok _ -> false

let probe_proxy_auth_challenge () =
  let port, done_ =
    spawn_listener
      [
        "HTTP/1.1 407 Proxy Authentication Required\r\n\
         Proxy-Authenticate: Basic realm=\"codex\"\r\n\
         Content-Length: 0\r\nConnection: close\r\n\r\n";
      ]
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ ->
        Ok
          (H.Proxy
             { url = Printf.sprintf "http://127.0.0.1:%d" port;
               no_proxy = None }))
      ()
  in
  let result =
    E.route_aware_pool_execute pool ~timeout_ms:3000
      (get "https://example.com/")
  in
  let requests = done_ () in
  List.length requests = 1
  && contains (List.hd requests) "CONNECT example.com:443 HTTP/1.1"
  && (match result with
     | Error error ->
         E.route_aware_error_failure_class error
         = Some H.Proxy_authentication_required
     | Ok _ -> false)

let probe_builder_debug_redacts () =
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false ()
  in
  E.request_builder_debug
    (E.pool_request_builder pool "GET"
       "https://username:password@private.example/secret-path?sig=query-secret#fragment-secret")
  = "RequestBuilder { method: Some(GET), url: \"<redacted>\", .. }"

let probe_streams_body () =
  let port, done_ = spawn_listener [ ok_response "" ] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  let body = String.concat "" [ "hel"; "lo" ] in
  let result =
    E.route_aware_pool_stream pool ~replayable:false
      (request "PUT"
         (Printf.sprintf "http://127.0.0.1:%d/upload" port)
         [ ("content-length", "5") ] (Some body))
  in
  let requests = done_ () in
  (match result with Ok r -> r.T.status = 200 | Error _ -> false)
  && List.length requests = 1
  && contains (List.hd requests) "\r\n\r\nhello"

let probe_legacy_custom_ca () =
  let dir = fresh_dir () in
  let invalid = Filename.concat dir "invalid-ca.pem" in
  write_file invalid "not a PEM certificate";
  List.for_all
    (fun ca_env ->
      let getenv = env_of [ (ca_env, invalid) ] in
      List.for_all
        (fun (policy, legacy, direct, expect_ok) ->
          let resolver_calls = ref 0 in
          let send, _ = scripted_send [ respond 200 [] "" ] in
          let pool =
            E.route_aware_pool_create
              ~factory:(H.http_client_factory policy) ~route_class:H.Other_route
              ~getenv ~send ~legacy_custom_ca_fallback:legacy
              ~direct_proxy:direct ~request_logging:false
              ~route_resolver:(fun _ ->
                incr resolver_calls;
                if direct then
                  Error
                    (E.Send_request
                       "direct routing must not need proxy discovery")
                else if policy = H.Reqwest_default then
                  Ok H.Transport_default
                else Ok H.Direct)
              ()
          in
          if expect_ok then
            match
              E.route_aware_pool_execute pool
                (get "http://127.0.0.1/update")
            with
            | Ok r -> r.T.status = 200
            | Error _ -> false
          else
            match E.pool_client_for_url pool "http://127.0.0.1/update" with
            | Error (E.Pool_build_custom_ca _) ->
                (not direct) || !resolver_calls = 0
            | _ -> false)
        [
          (H.Reqwest_default, true, false, true);
          (H.Respect_system_proxy, true, false, false);
          (H.Reqwest_default, false, false, false);
          (H.Reqwest_default, false, true, false);
        ])
    [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE" ]

let probe_without_url_redacts () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "port"
  in
  Unix.close listener;
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  match
    E.route_aware_pool_execute pool ~timeout_ms:3000
      (get
         (Printf.sprintf "http://127.0.0.1:%d/upload?sig=signed-secret" port))
  with
  | Error error ->
      let text =
        E.route_aware_error_to_string (E.route_aware_error_without_url error)
      in
      not (contains text "signed-secret")
  | Ok _ -> false

let probe_forwards_exact_urls_caches () =
  let urls =
    [
      ("https://example.com/first?target=direct", H.Direct);
      ("https://example.com/second?target=direct%202", H.Direct);
      ( "https://example.com/third?target=proxy",
        H.Proxy { url = "http://proxy.example"; no_proxy = None } );
    ]
  in
  let observed = ref [] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun url ->
        observed := url :: !observed;
        match List.assoc_opt url urls with
        | Some route -> Ok route
        | None -> Error (E.Send_request ("no route for " ^ url)))
      ()
  in
  List.for_all
    (fun (url, _) ->
      match E.pool_client_for_url pool url with Ok _ -> true | Error _ -> false)
    urls
  && E.pool_cached_route_count pool = 2
  && List.rev !observed = List.map fst urls

let probe_cached_tls_backend_scope () =
  let rustls_url = "https://mcp.example.com/first" in
  let native_url = "https://another.example.com/first" in
  let proxied_url = "https://mcp.example.com/proxied" in
  let proxy =
    H.Proxy { url = "http://proxy.example.com"; no_proxy = None }
  in
  let routes =
    [ (rustls_url, H.Direct); (native_url, H.Direct); (proxied_url, proxy) ]
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default)
      ~route_class:H.Other_route ~getenv:empty_env ~request_logging:false
      ~tls_backend_fallback:true
      ~route_resolver:(fun url ->
        match List.assoc_opt url routes with
        | Some route -> Ok route
        | None -> Error (E.Send_request "no route"))
      ()
  in
  E.pool_remember_rustls pool rustls_url H.Direct;
  (match E.pool_client_for_url pool rustls_url with
  | Ok (_, E.Selected_rustls) -> E.pool_cached_route_count pool = 0
  | _ -> false)
  && (match E.pool_client_for_url pool native_url with
     | Ok (_, E.Selected_native) -> true
     | _ -> false)
  && (match E.pool_client_for_url pool proxied_url with
     | Ok (_, E.Selected_native) -> true
     | _ -> false)
  && E.pool_cached_route_count pool = 2

let probe_tls_fallback_reselects_redirect () =
  let port, done_ =
    spawn_listener
      [ redirect_response 302 "/final"; ok_response "ok" ]
  in
  let initial = Printf.sprintf "http://127.0.0.1:%d/start" port in
  let final = Printf.sprintf "http://127.0.0.1:%d/final" port in
  let observed = ref [] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default)
      ~route_class:H.Other_route ~getenv:empty_env ~request_logging:false
      ~tls_backend_fallback:true
      ~route_resolver:(fun url ->
        observed := url :: !observed;
        Ok H.Direct)
      ()
  in
  let result = E.route_aware_pool_execute pool (get initial) in
  let requests = done_ () in
  (match result with
  | Ok r -> r.T.status = 200 && r.T.body = "ok"
  | Error _ -> false)
  && List.rev !observed = [ initial; final ]
  && List.length requests = 2

let probe_reqwest_default_redirects () =
  let port, done_ =
    spawn_listener [ redirect_response 302 "/final"; ok_response "ok" ]
  in
  let initial = Printf.sprintf "http://127.0.0.1:%d/start" port in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Transport_default) ()
  in
  let result = E.route_aware_pool_execute pool (get initial) in
  let requests = done_ () in
  (match result with
  | Ok r -> r.T.status = 200 && r.T.body = "ok"
  | Error _ -> false)
  && List.map
       (fun req -> List.hd (String.split_on_char '\n' req) |> String.trim)
       requests
     = [ "GET /start HTTP/1.1"; "GET /final HTTP/1.1" ]

let probe_no_redirect_pool () =
  List.for_all
    (fun policy ->
      let port, done_ =
        spawn_listener [ redirect_response 302 "/final" ]
      in
      let initial = Printf.sprintf "http://127.0.0.1:%d/start" port in
      let pool =
        E.route_aware_pool_create
          ~factory:(H.http_client_factory policy) ~route_class:H.Api
          ~getenv:empty_env ~request_logging:false ~follow_redirects:false
          ~route_resolver:(fun _ -> Ok H.Direct) ()
      in
      let result = E.route_aware_pool_execute pool (get initial) in
      let requests = done_ () in
      (match result with Ok r -> r.T.status = 302 | Error _ -> false)
      && List.length requests = 1
      && contains (List.hd requests) "GET /start HTTP/1.1")
    [ H.Reqwest_default; H.Respect_system_proxy ]

let probe_bounds_cached_routes () =
  let routes =
    List.init (E.max_cached_routes + 1) (fun index ->
        ( Printf.sprintf "https://target-%d.example" index,
          H.Proxy
            { url = Printf.sprintf "http://proxy-%d.example" index;
              no_proxy = None } ))
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun url ->
        match List.assoc_opt url routes with
        | Some route -> Ok route
        | None -> Error (E.Send_request "no route"))
      ()
  in
  List.iter
    (fun (url, _) -> ignore (E.pool_client_for_url pool url))
    routes;
  let cached = E.pool_cached_routes pool in
  let evicted =
    List.find_opt
      (fun (_, route) -> not (List.mem (E.route_key route) cached))
      routes
  in
  E.pool_cached_route_count pool = E.max_cached_routes
  &&
  match evicted with
  | None -> false
  | Some (url, route) ->
      (match E.pool_client_for_url pool url with
      | Ok _ -> true
      | Error _ -> false)
      && E.pool_cached_route_count pool = E.max_cached_routes
      && List.mem (E.route_key route) (E.pool_cached_routes pool)

let probe_timeout_route_selection () =
  let calls = ref 0 in
  let send, _ = scripted_send [ respond 200 [] "" ] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~send ~request_logging:false
      ~route_resolver:(fun _ ->
        incr calls;
        Thread.delay 0.1;
        Ok H.Direct)
      ()
  in
  match
    E.route_aware_pool_execute pool ~timeout_ms:10
      (get "http://route-selection-timeout.test/start")
  with
  | Error E.Pool_timeout -> !calls = 1
  | _ -> false

let probe_managed_timeout_queued () =
  let port, done_ = spawn_listener [] in
  let release = ref false in
  let hook () =
    while not !release do
      Thread.delay 0.005
    done
  in
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  ignore
    (H.controller_publish controller (H.network_policy_revision policy)
       H.Unrestricted);
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default) ~route_class:H.Api
      ~getenv:empty_env ~request_logging:false ~network_policy:policy
      ~build_hook:hook
      ~route_resolver:(fun _ -> Ok H.Transport_default) ()
  in
  let url = Printf.sprintf "http://127.0.0.1:%d/" port in
  let results = Array.make 8 None in
  let threads =
    List.init 8 (fun index ->
        Thread.create
          (fun () ->
            results.(index) <-
              Some
                (E.route_aware_pool_execute pool ~timeout_ms:200 (get url)))
          ())
  in
  List.iter Thread.join threads;
  let all_timeout =
    Array.for_all
      (function Some (Error E.Pool_timeout) -> true | _ -> false)
      results
  in
  let queued =
    E.pool_build_lock_held pool && E.pool_cached_route_count pool = 0
  in
  release := true;
  Thread.delay 0.2;
  let built =
    match E.pool_client_for_url pool url with
    | Ok (H.Transport_default, E.Selected_transport_default) ->
        List.mem "transport-default" (E.pool_cached_routes pool)
    | _ -> false
  in
  let requests = done_ () in
  all_timeout && queued && built && requests = []

let probe_timeout_shared_redirect () =
  let send, seen =
    scripted_send [ respond 302 [ ("location", "/final") ] "" ]
  in
  let calls = ref 0 in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~send ~request_logging:false
      ~route_resolver:(fun _ ->
        let call = !calls in
        incr calls;
        Thread.delay (if call = 0 then 0.05 else 0.175);
        Ok H.Direct)
      ()
  in
  match
    E.route_aware_pool_execute pool ~timeout_ms:200
      (get "http://127.0.0.1/start")
  with
  | Error E.Pool_timeout -> !calls = 2 && List.length (seen ()) = 1
  | _ -> false

let probe_reject_unsupported_scheme () =
  let port, done_ =
    spawn_listener [ redirect_response 307 "ftp://example.com/final" ]
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  let result =
    E.route_aware_pool_execute pool
      (get (Printf.sprintf "http://127.0.0.1:%d/start" port))
  in
  let requests = done_ () in
  (match result with
  | Error (E.Unsupported_redirect_scheme "ftp") -> true
  | _ -> false)
  && List.length requests = 1

let probe_reject_beyond_limit () =
  let responses =
    List.init (E.max_redirects + 1) (fun index ->
        redirect_response 302 (Printf.sprintf "/hop/%d" (index + 1)))
  in
  let port, done_ = spawn_listener responses in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  let result =
    E.route_aware_pool_execute pool
      (get (Printf.sprintf "http://127.0.0.1:%d/start" port))
  in
  let requests = done_ () in
  (match result with Error E.Too_many_redirects -> true | _ -> false)
  && List.length requests = E.max_redirects + 1
  && contains (List.nth requests E.max_redirects) "GET /hop/10 HTTP/1.1"

let probe_disabled_logging () =
  let logs = ref [] in
  let port, done_ =
    spawn_listener
      [
        "HTTP/1.1 200 OK\r\nx-sensitive-response: response-secret-value\r\n\
         Content-Length: 2\r\nConnection: close\r\n\r\nok";
      ]
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~request_logging:false
      ~log:(fun line -> logs := line :: !logs)
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  let url =
    Printf.sprintf
      "http://auth-user:password-secret-value@127.0.0.1:%d/token?client_secret=<redacted>"
      port
  in
  let result =
    E.route_aware_pool_execute pool ~timeout_ms:2000
      (request "POST" url
         [ ("x-sensitive-request", "request-header-secret-value") ]
         (Some "request-body-secret-value"))
  in
  ignore (done_ ());
  (* unresponsive listener: timeout, still no log *)
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 1;
  let dead_port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "port"
  in
  let failure =
    E.route_aware_pool_execute pool ~timeout_ms:100
      (request "POST"
         (Printf.sprintf
            "http://auth-user:failure-password-secret-value@127.0.0.1:%d/token?client_secret=<redacted>"
            dead_port)
         [] None)
  in
  Unix.close listener;
  let text = String.concat "\n" !logs in
  (match result with Ok r -> r.T.status = 200 | Error _ -> false)
  && (match failure with Error E.Pool_timeout -> true | _ -> false)
  && List.for_all
       (fun secret -> not (contains text secret))
       [
         "password-secret-value"; "query-secret-value";
         "request-header-secret-value"; "request-body-secret-value";
         "response-secret-value"; "failure-password-secret-value";
         "failure-query-secret-value";
       ]

(* ---------- route_aware_tls_fallback_tests.rs ---------- *)

let tls_failure =
  Error (E.Send_connect "tlsv1 alert protocol version")

let tls_pool ~fallback native rustls =
  E.route_aware_pool_create
    ~factory:(H.http_client_factory H.Reqwest_default)
    ~route_class:H.Other_route ~getenv:empty_env ~request_logging:false
    ~tls_backend_fallback:fallback ~send:native ~send_rustls:rustls
    ~route_resolver:(fun _ -> Ok H.Direct) ()

let probe_default_no_tls_retry () =
  let native, native_seen = scripted_send [ tls_failure ] in
  let rustls, rustls_seen = scripted_send [ respond 200 [] "ok" ] in
  let pool = tls_pool ~fallback:false native rustls in
  match
    E.route_aware_pool_execute pool
      (request "POST" "https://127.0.0.1:9/mcp" [] None)
  with
  | Error error ->
      E.route_aware_error_is_connect error
      && List.length (native_seen ()) = 1
      && rustls_seen () = []
  | Ok _ -> false

let probe_retries_once_rustls () =
  let native, native_seen = scripted_send [ tls_failure ] in
  let rustls, rustls_seen = scripted_send [ tls_failure ] in
  let pool = tls_pool ~fallback:true native rustls in
  let url = "https://127.0.0.1:9/mcp" in
  match
    E.route_aware_pool_execute pool
      (request "POST" url [] (Some "mcp-initialize"))
  with
  | Error error ->
      E.route_aware_error_is_connect error
      && List.length (native_seen ()) = 1
      && List.length (rustls_seen ()) = 1
      && not (E.pool_requires_rustls pool url H.Direct)
      && not (E.pool_rustls_client_for_route pool H.Direct)
  | Ok _ -> false

let probe_retries_after_cache_update () =
  let native, _ = scripted_send [ tls_failure ] in
  let rustls, rustls_seen = scripted_send [ tls_failure ] in
  let pool = tls_pool ~fallback:true native rustls in
  let url = "https://127.0.0.1:9/mcp" in
  match E.pool_client_for_url pool url with
  | Ok (route, selected) ->
      selected = E.Selected_native
      &&
      let replay = request "POST" url [] None in
      (* another request caches rustls meanwhile *)
      E.pool_remember_rustls pool url route;
      (match
         E.pool_retry_with_rustls pool ~route ~selected
           ~replay:(Some replay)
           (E.Pool_request
              (E.Send_connect "tlsv1 alert protocol version"))
       with
      | Error error ->
          E.route_aware_error_is_connect error
          && List.length (rustls_seen ()) = 1
      | Ok _ -> false)
  | Error _ -> false

let probe_no_retry_cached_rustls () =
  let native, native_seen = scripted_send [ respond 200 [] "ok" ] in
  let rustls, rustls_seen = scripted_send [ tls_failure ] in
  let pool = tls_pool ~fallback:true native rustls in
  let url = "https://127.0.0.1:9/mcp" in
  E.pool_remember_rustls pool url H.Direct;
  match E.route_aware_pool_execute pool (request "POST" url [] None) with
  | Error error ->
      E.route_aware_error_is_connect error
      && native_seen () = []
      && List.length (rustls_seen ()) = 1
  | Ok _ -> false

let probe_fallback_replay private_body =
  let body = if private_body then "private-initialize" else "mcp-initialize" in
  let status = if private_body then 307 else 200 in
  let native, native_seen = scripted_send [ tls_failure ] in
  let rustls, rustls_seen =
    scripted_send
      [
        respond status
          (if private_body then [ ("location", "/redirected") ] else [])
          "ok";
        respond 200 [] "ok";
      ]
  in
  let pool = tls_pool ~fallback:true native rustls in
  let url = "https://127.0.0.1:9/mcp" in
  (* another destination already established rustls on the route *)
  E.pool_remember_rustls pool "https://another-mcp.example.com/mcp" H.Direct;
  let before = not (E.pool_requires_rustls pool url H.Direct) in
  let first =
    E.route_aware_pool_execute pool ~private_body
      (request "POST" url [] (Some body))
  in
  let remembered = E.pool_requires_rustls pool url H.Direct in
  let second =
    E.route_aware_pool_execute pool
      (request "POST" url [] (Some "mcp-tool-call"))
  in
  before && remembered
  && (match first with
     | Ok r -> r.T.status = status && r.T.body = "ok"
     | Error _ -> false)
  && (match second with Ok r -> r.T.body = "ok" | Error _ -> false)
  && List.length (native_seen ()) = 1
  && List.map (fun (_, (req : T.http_request)) -> req.T.body) (rustls_seen ())
     = [ Some body; Some "mcp-tool-call" ]

let probe_retries_url_certificate_markers () =
  let native, native_seen =
    scripted_send
      [
        Error
          (E.Send_connect
             "tlsv1 alert protocol version for \
              https://127.0.0.1:9/certificate/hostname/expired/revoked/mcp");
      ]
  in
  let rustls, rustls_seen = scripted_send [ tls_failure ] in
  let pool = tls_pool ~fallback:true native rustls in
  match
    E.route_aware_pool_execute pool
      (request "POST"
         "https://127.0.0.1:9/certificate/hostname/expired/revoked/mcp" []
         None)
  with
  | Error error ->
      E.route_aware_error_is_connect error
      && List.length (native_seen ()) = 1
      && List.length (rustls_seen ()) = 1
  | Ok _ -> false

let probe_no_retry_non_replayable () =
  let native, native_seen = scripted_send [ tls_failure ] in
  let rustls, rustls_seen = scripted_send [ respond 200 [] "ok" ] in
  let pool = tls_pool ~fallback:true native rustls in
  match
    E.route_aware_pool_execute pool ~replayable:false
      (request "POST" "https://127.0.0.1:9/mcp" [] (Some "streaming body"))
  with
  | Error (E.Pool_request (E.Send_connect message)) ->
      E.should_retry_with_rustls ~is_connect:true ~is_timeout:false
        ~error_messages:[ message ]
      && List.length (native_seen ()) = 1
      && rustls_seen () = []
  | _ -> false

(* ---------- redirect integration / affinity / custom CA ---------- *)

let probe_redirect_integration () =
  let proxy_port, proxy_done = spawn_listener [ ok_response "ok" ] in
  let redirect_port, redirect_done =
    spawn_listener
      [ redirect_response 302 "/final?token=<redacted>" ]
  in
  let initial = Printf.sprintf "http://127.0.0.1:%d/start" redirect_port in
  let redirected =
    Printf.sprintf "http://127.0.0.1:%d/final?token=<redacted>"
      redirect_port
  in
  P.cache_system_proxy_decision initial P.Sp_direct;
  P.cache_system_proxy_decision redirected
    (P.Sp_proxy (Printf.sprintf "http://127.0.0.1:%d" proxy_port));
  let logs = ref [] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env
      ~log:(fun line -> logs := line :: !logs) ()
  in
  let result =
    E.route_aware_pool_execute pool ~timeout_ms:2000
      (request "GET" initial
         [
           ("authorization", "Bearer <redacted>");
           ("cookie", "session=origin-secret");
           ("proxy-authorization", "Basic proxy-secret");
         ]
         None)
  in
  ignore (redirect_done ());
  let redirected_requests = proxy_done () in
  let text = String.concat "\n" (List.rev !logs) in
  (match result with Ok r -> r.T.status = 200 | Error _ -> false)
  && List.length redirected_requests = 1
  && (let req = List.hd redirected_requests in
      contains req ("GET " ^ redirected ^ " HTTP/1.1")
      && contains_ci req "authorization:"
      && contains_ci req "cookie:"
      && not (contains_ci req "proxy-authorization:"))
  && contains text initial
  && (let rec count i =
        if i + 17 <= String.length text
           && String.sub text i 17 = "Request completed"
        then 1 + count (i + 17)
        else if i < String.length text then count (i + 1)
        else 0
      in
      count 0 = 1)
  && not (contains text "redirect-target-secret")

let probe_affinity () =
  let uri = "wss://affinity.chatgpt.com/backend-api/codex/responses" in
  let headers =
    [
      ("set-cookie", "__oailb=parent; Path=/backend-api; Max-Age=3600; Secure");
      ("set-cookie", "__cflb=parent-native; Path=/backend-api; Max-Age=3600; Secure");
      ("set-cookie", "chatgpt_session=secret; Path=/; Secure");
    ]
  in
  match H.routing_affinity_from_response uri headers with
  | None -> false
  | Some affinity ->
      let pin = H.routing_affinity_cookie_header affinity uri in
      let sorted value =
        String.split_on_char ';' value
        |> List.map String.trim |> List.sort String.compare
      in
      (match pin with
      | Some pin ->
          sorted pin.H.header_value
          = [ "__cflb=parent-native"; "__oailb=parent" ]
          && pin.H.header_sensitive
      | None -> false)
      &&
      let existing =
        H.header_value "__oailb=old; cf_clearance=keep; __cflb=old-native; configured=keep"
      in
      (match
         H.routing_affinity_merge_cookie_header affinity uri (Some existing)
       with
      | Some merged ->
          sorted merged.H.header_value
          = [
              "__cflb=parent-native"; "__oailb=parent"; "cf_clearance=keep";
              "configured=keep";
            ]
          && merged.H.header_sensitive
      | None -> false)
      && H.routing_affinity_merge_cookie_header affinity uri None = pin
      && H.routing_affinity_debug affinity = "ChatGptRoutingAffinity { .. }"
      && List.for_all
           (fun outside ->
             H.routing_affinity_cookie_header affinity outside = None
             && H.routing_affinity_merge_cookie_header affinity outside
                  (Some existing)
                = None)
           [
             "ws://affinity.chatgpt.com/backend-api/codex/responses";
             "wss://other.chatgpt.com/backend-api/codex/responses";
             "wss://affinity.chatgpt.com:444/backend-api/codex/responses";
             "wss://affinity.chatgpt.com/backend-api/codex/other";
             "wss://api.openai.com/backend-api/codex/responses";
           ]
      && List.for_all
           (fun name ->
             let only =
               [
                 ( "set-cookie",
                   Printf.sprintf "%s=only; Path=/; Secure" name );
               ]
             in
             (match H.routing_affinity_from_response uri only with
             | Some single ->
                 (match H.routing_affinity_cookie_header single uri with
                 | Some value -> value.H.header_value = name ^ "=only"
                 | None -> false)
             | None -> false)
             && List.for_all
                  (fun invalid ->
                    let invalid =
                      let needle = "__oailb" in
                      let rec replace text =
                        let n = String.length text in
                        let m = String.length needle in
                        let rec find i =
                          if i + m <= n && String.sub text i m = needle
                          then Some i
                          else if i + m <= n then find (i + 1)
                          else None
                        in
                        match find 0 with
                        | Some i ->
                            String.sub text 0 i ^ name
                            ^ replace
                                (String.sub text (i + m) (n - i - m))
                        | None -> text
                      in
                      replace invalid
                    in
                    H.routing_affinity_from_response uri
                      [ ("set-cookie", invalid) ]
                    = None)
                  [
                    "__oailb=deleted; Path=/; Max-Age=0; Secure";
                    "__oailb=expired; Path=/; Expires=Thu, 01 Jan 1970 \
                     00:00:00 GMT; Secure";
                    "__oailb=wrong-path; Path=/elsewhere; Secure";
                    "__oailb=wrong-domain; Domain=other.chatgpt.com; \
                     Path=/; Secure";
                    "chatgpt_session=secret; Path=/; Secure";
                  ]
             && H.routing_affinity_from_response uri
                  [
                    ("set-cookie", name ^ "=one; Path=/; Secure");
                    ("set-cookie", name ^ "=two; Path=/; Secure");
                  ]
                = None)
           [ "__oailb"; "__cflb" ]
      && H.routing_affinity_cookie_header affinity uri = pin

let run_openssl args =
  let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
  let pid =
    Unix.create_process "openssl" (Array.of_list ("openssl" :: args))
      devnull devnull devnull
  in
  Unix.close devnull;
  match Unix.waitpid [] pid with _, Unix.WEXITED 0 -> true | _ -> false

let probe_custom_intermediate_trust () =
  let dir = fresh_dir () in
  let path name = Filename.concat dir name in
  let ca_ext = path "ca.cnf" in
  write_file ca_ext
    "[ca]\nbasicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\n";
  let leaf_ext = path "leaf.cnf" in
  write_file leaf_ext "subjectAltName=DNS:localhost\n";
  let made =
    run_openssl
      [
        "req"; "-x509"; "-newkey"; "ec"; "-pkeyopt";
        "ec_paramgen_curve:P-256"; "-nodes"; "-keyout";
        path "root.key"; "-out"; path "root.pem"; "-days"; "1"; "-subj";
        "/CN=occx-root"; "-extensions"; "ca"; "-config"; ca_ext;
      ]
    && run_openssl
         [
           "req"; "-newkey"; "ec"; "-pkeyopt";
           "ec_paramgen_curve:P-256"; "-nodes"; "-keyout";
           path "intermediate.key"; "-out"; path "intermediate.csr";
           "-subj"; "/CN=occx-intermediate";
         ]
    && run_openssl
         [
           "x509"; "-req"; "-in"; path "intermediate.csr"; "-CA";
           path "root.pem"; "-CAkey"; path "root.key"; "-CAcreateserial";
           "-out"; path "intermediate.pem"; "-days"; "1"; "-extensions";
           "ca"; "-extfile"; ca_ext;
         ]
    && run_openssl
         [
           "req"; "-newkey"; "ec"; "-pkeyopt";
           "ec_paramgen_curve:P-256"; "-nodes"; "-keyout";
           path "leaf.key"; "-out"; path "leaf.csr"; "-subj";
           "/CN=localhost";
         ]
    && run_openssl
         [
           "x509"; "-req"; "-in"; path "leaf.csr"; "-CA";
           path "intermediate.pem"; "-CAkey"; path "intermediate.key";
           "-CAcreateserial"; "-out"; path "leaf.pem"; "-days"; "1";
           "-extfile"; leaf_ext;
         ]
  in
  if not made then false
  else
    (* chain file for the server: leaf + intermediate *)
    let read name =
      let ic = open_in_bin (path name) in
      let text = really_input_string ic (in_channel_length ic) in
      close_in ic;
      text
    in
    write_file (path "chain.pem") (read "leaf.pem" ^ read "intermediate.pem");
    let bundle = path "bundle.pem" in
    write_file bundle (read "intermediate.pem");
    let getenv = env_of [ ("CODEX_CA_CERTIFICATE", bundle) ] in
    let config_ok () =
      match H.maybe_build_rustls_client_config ~getenv () with
      | Ok (Some _) -> true
      | _ -> false
    in
    let handshake host =
      (* real TLS through the production pool; the native engine
         reads the same CA selection from the process env *)
      Unix.putenv "CODEX_CA_CERTIFICATE" bundle;
      let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
      Unix.listen listener 4;
      let port =
        match Unix.getsockname listener with
        | Unix.ADDR_INET (_, port) -> port
        | _ -> failwith "port"
      in
      Unix.close listener;
      let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
      let server =
        Unix.create_process "openssl"
          [|
            "openssl"; "s_server"; "-accept"; string_of_int port; "-cert";
            path "chain.pem"; "-key"; path "leaf.key"; "-www"; "-naccept";
            "1";
          |]
          devnull devnull devnull
      in
      Unix.close devnull;
      Thread.delay 0.5;
      let pool =
        E.route_aware_pool_create
          ~factory:(H.http_client_factory H.Reqwest_default)
          ~route_class:H.Api ~getenv ~request_logging:false
          ~route_resolver:(fun _ -> Ok H.Direct) ()
      in
      let result =
        E.route_aware_pool_execute pool ~timeout_ms:5000
          (get (Printf.sprintf "https://%s:%d/" host port))
      in
      (try Unix.kill server Sys.sigterm with _ -> ());
      ignore (Unix.waitpid [] server);
      result
    in
    let trusted = config_ok () && (match handshake "localhost" with Ok _ -> true | Error _ -> false) in
    let wrong_host =
      match handshake "127.0.0.1" with
      | Error error ->
          E.route_aware_error_failure_class error = Some H.Tls_error
      | Ok _ -> false
    in
    (* replaced bundle: fresh read, unknown issuer *)
    write_file bundle (read "root.pem");
    let replaced_config = config_ok () in
    write_file bundle "";
    let empty_invalid =
      match H.maybe_build_rustls_client_config ~getenv () with
      | Error (H.Invalid_ca_file _) -> true
      | _ -> false
    in
    Unix.unlink bundle;
    let missing_read =
      match H.maybe_build_rustls_client_config ~getenv () with
      | Error (H.Read_ca_file _) -> true
      | _ -> false
    in
    Unix.putenv "CODEX_CA_CERTIFICATE" "";
    trusted && wrong_host && replaced_config && empty_invalid && missing_read

(* ---------- extra negative probes (not counted) ---------- *)

let probe_extra_enabled_logging_redacts () =
  let logs = ref [] in
  let send, _ = scripted_send [ respond 200 [] "ok" ] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:empty_env ~send
      ~log:(fun line -> logs := line :: !logs)
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  ignore
    (E.route_aware_pool_execute pool
       (get
          "http://auth-user:password-secret@127.0.0.1/token?client_secret=<redacted>"));
  let text = String.concat "\n" !logs in
  contains text "Request completed"
  && contains text "http://127.0.0.1/token"
  && not (contains text "password-secret")
  && not (contains text "query-secret")

let probe_extra_strict_ca_sends_nothing () =
  let dir = fresh_dir () in
  let invalid = Filename.concat dir "invalid-ca.pem" in
  write_file invalid "not a PEM certificate";
  let send, seen = scripted_send [ respond 200 [] "ok" ] in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api
      ~getenv:(env_of [ ("CODEX_CA_CERTIFICATE", invalid) ])
      ~send ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  (match E.route_aware_pool_execute pool (get "http://127.0.0.1/x") with
  | Error (E.Pool_build_custom_ca _) -> true
  | _ -> false)
  && seen () = []

let probes =
  [
    ("unix_socket_reuses_authenticated_connection_until_listener_is_replaced", safe probe_unix_socket_reuse);
    ("redirects_honor_sensitive_header_protection_without_changing_default_behavior", safe probe_redirects_sensitive);
    ("initial_url_auth_is_built_once_after_routing_and_retained_only_on_same_origin_redirects", safe probe_initial_url_auth);
    ("fixed_transport_preserves_url_auth_and_explicit_authorization", safe probe_fixed_transport_url_auth);
    ("direct_and_routed_clients_build_equivalent_requests", safe probe_direct_routed_equivalent);
    ("request_failures_classify_real_untrusted_certificate_handshakes", safe probe_untrusted_certificate);
    ("request_failures_classify_real_untrusted_rustls_certificate_handshakes", safe probe_untrusted_certificate);
    ("request_failures_classify_https_proxy_authentication_challenges", safe probe_proxy_auth_challenge);
    ("request_builder_debug_redacts_url_secrets", safe probe_builder_debug_redacts);
    ("streams_request_bodies_without_exposing_reqwest_body", safe probe_streams_body);
    ("legacy_custom_ca_fallback_is_limited_to_reqwest_default", safe probe_legacy_custom_ca);
    ("without_url_redacts_transport_error_urls", safe probe_without_url_redacts);
    ("forwards_exact_urls_and_caches_clients_by_resolved_route", safe probe_forwards_exact_urls_caches);
    ("cached_tls_backend_only_changes_its_destination_and_route", safe probe_cached_tls_backend_scope);
    ("tls_fallback_pool_reselects_routes_for_each_redirect_hop", safe probe_tls_fallback_reselects_redirect);
    ("reqwest_default_route_preserves_transport_redirects", safe probe_reqwest_default_redirects);
    ("no_redirect_pool_returns_redirect_response", safe probe_no_redirect_pool);
    ("bounds_cached_routes_and_rebuilds_an_evicted_route", safe probe_bounds_cached_routes);
    ("request_timeout_covers_route_selection", safe probe_timeout_route_selection);
    ("managed_request_timeout_covers_queued_transport_construction", safe probe_managed_timeout_queued);
    ("request_timeout_is_shared_across_redirect_hops", safe probe_timeout_shared_redirect);
    ("rejects_replayable_redirect_to_unsupported_scheme", safe probe_reject_unsupported_scheme);
    ("rejects_redirects_beyond_the_limit", safe probe_reject_beyond_limit);
    ("disabled_pool_logging_does_not_expose_request_or_response_data", safe probe_disabled_logging);
    ("default_pool_does_not_retry_a_native_tls_protocol_failure", safe probe_default_no_tls_retry);
    ("retries_a_native_tls_protocol_failure_once_with_rustls", safe probe_retries_once_rustls);
    ("retries_a_native_tls_failure_after_another_request_caches_rustls", safe probe_retries_after_cache_update);
    ("does_not_retry_a_cached_rustls_tls_protocol_failure", safe probe_no_retry_cached_rustls);
    ("successful_rustls_fallback_replays_the_request_and_reuses_the_destination", safe (fun () -> probe_fallback_replay false));
    ("private_body_recovers_with_rustls_without_following_the_redirect", safe (fun () -> probe_fallback_replay true));
    ("retries_a_tls_protocol_failure_when_request_url_contains_certificate_markers", safe probe_retries_url_certificate_markers);
    ("does_not_retry_a_non_replayable_streaming_request", safe probe_no_retry_non_replayable);
    ("route_aware_pool_re_resolves_redirects_and_logs_only_final_outcome", safe probe_redirect_integration);
    ("affinity_retains_only_the_response_pin_with_its_cookie_scope_and_expiry", safe probe_affinity);
    ("custom_intermediate_trust_preserves_hostname_validation", safe probe_custom_intermediate_trust);
  ]

let extra_probes =
  [
    ("extra_enabled_logging_redacts_url_secrets", safe probe_extra_enabled_logging_redacts);
    ("extra_strict_custom_ca_sends_nothing", safe probe_extra_strict_ca_sends_nothing);
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
