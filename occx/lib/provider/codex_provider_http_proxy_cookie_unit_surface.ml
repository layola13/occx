(* Provider unit-test surface, http proxy/redirect/cookie
   cluster registry.  Semantic 1:1 pins beyond the 384 cases
   registered in UNIT-TEST-VERDICT.md (denominator 1,254):
   outbound_proxy_tests remainder (17 of 23; proxy_env/PAC/
   direct/no_proxy were registered in round one, the two
   async-resolution cases are cfg windows/macos and blocked),
   outbound_proxy_redirect_coverage_tests (6),
   route_aware_redirect_tests (4), and
   chatgpt_cloudflare_cookies tests (12).
   Lion four-class split: pure semantic 27 (proxy route/cache
   decisions, redirect shaping, cookie allowlist/scope),
   mock IO 12 (loopback proxy/origin listeners driving the
   production route-aware pool and native sending engine,
   single-flight resolver threads), blocked 2 (async
   resolution permit/cache-lock cases are windows/macOS cfg
   arms; the cache-before-permit decision itself pins through
   cached_proxy_route), implementation detail 0.
   Every probe drives production entries (Codex_platform_proxy
   route resolution and decision cache, Codex_http_engine
   route-aware pool/redirect helpers, Codex_http_client
   factory cookie store) with synthetic values only.
   Negative rows are permanent: credentials never cross
   origins or route changes, session cookies never enter the
   shared store, invalid/socks proxies are build errors, and
   logs/errors never carry redirect targets or query secrets. *)

module H = Codex_http_client
module P = Codex_platform_proxy
module E = Codex_http_engine
module T = Codex_transport

let registry_count = 39

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let contains_ci haystack needle =
  contains (String.lowercase_ascii haystack)
    (String.lowercase_ascii needle)

let env_of values name = List.assoc_opt name values

let request meth url headers body : T.http_request =
  { T.meth; url; headers; body }

let get url = request "GET" url [] None

(* Loopback listener: records each request head+body and
   answers from the canned response queue, like the upstream
   mock proxy/origin servers. *)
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
  let read_request fd =
    let buf = Buffer.create 1024 in
    let chunk = Bytes.create 4096 in
    let complete () =
      let text = Buffer.contents buf in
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
      | Some header_end ->
          let headers =
            String.lowercase_ascii (String.sub text 0 header_end)
          in
          let content_length =
            match
              List.find_map
                (fun line ->
                  match String.index_opt line ':' with
                  | Some i
                    when String.trim (String.sub line 0 i)
                         = "content-length" ->
                      int_of_string_opt
                        (String.trim
                           (String.sub line (i + 1)
                              (String.length line - i - 1)))
                  | _ -> None)
                (String.split_on_char '\n' headers)
            with
            | Some length -> length
            | None -> 0
          in
          String.length text >= header_end + 4 + content_length
    in
    let rec go () =
      if complete () then Buffer.contents buf
      else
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
  let recorded_requests = ref [] in
  let thread =
    Thread.create
      (fun () ->
        let requests =
          List.map
            (fun response ->
              match Unix.select [ listener ] [] [] 10.0 with
              | [], _, _ -> ""
              | _ ->
                  let fd, _ = Unix.accept listener in
                  let recorded = read_request fd in
                  (match response with
                   | Some response ->
                       let bytes = Bytes.of_string response in
                       let rec write off =
                         if off < Bytes.length bytes then
                           write
                             (off
                              + Unix.write fd bytes off
                                  (Bytes.length bytes - off))
                       in
                       write 0
                   | None -> ());
                  Unix.close fd;
                  recorded)
            responses
        in
        Unix.close listener;
        recorded_requests := requests)
      ()
  in
  ( port,
    fun () ->
      Thread.join thread;
      !recorded_requests )

let ok_response =
  Some "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok"

let redirect_response location =
  Some
    (Printf.sprintf
       "HTTP/1.1 302 Found\r\nLocation: %s\r\nContent-Length: 0\r\n\
        Connection: close\r\n\r\n"
       location)

let first_line text =
  match String.index_opt text '\n' with
  | Some i -> String.trim (String.sub text 0 i)
  | None -> String.trim text

let credential_headers recorded =
  let names =
    String.split_on_char '\n' recorded
    |> List.filter_map (fun line ->
           match String.index_opt line ':' with
           | Some i ->
               Some
                 (String.lowercase_ascii
                    (String.trim (String.sub line 0 i)))
           | None -> None)
  in
  ( List.mem "authorization" names,
    List.mem "cookie" names,
    List.mem "proxy-authorization" names )

let respect_factory = H.http_client_factory H.Respect_system_proxy

let pool ?default_headers ?request_logging ?log () =
  E.route_aware_pool_create ~factory:respect_factory ~route_class:H.Api
    ?default_headers ?request_logging ?log ()

(* ---------- outbound_proxy_tests remainder (17) ---------- *)

let outbound_probes =
  [
    ( "macos_reuse_requires_a_known_proxy_route",
      let getenv = env_of [] in
      P.reusable_default_proxy ~getenv ~manual_disabled:(fun () -> Some true)
      = Some P.Routing_direct
      && P.reusable_default_proxy ~getenv
           ~manual_disabled:(fun () -> Some false)
         = None
      && P.reusable_default_proxy ~getenv ~manual_disabled:(fun () -> None)
         = None
      && P.reusable_default_proxy
           ~getenv:(env_of [ ("https_proxy", "http://proxy") ])
           ~manual_disabled:(fun () -> Some true)
         = None
      && P.reusable_default_proxy
           ~getenv:
             (env_of
                [
                  ("https_proxy", "http://proxy");
                  ("HTTP_PROXY", "http://proxy");
                ])
           ~manual_disabled:(fun () -> failwith "unneeded OS lookup")
         = Some P.Routing_transport_default );
    ( "cloned_factories_share_chatgpt_cookie_stores_without_changing_value_equality",
      let cookies =
        [ H.header_value "first=true"; H.header_value "second=true" ]
      in
      let factory =
        H.factory_with_chatgpt_cookies
          (H.http_client_factory H.Reqwest_default) cookies
      in
      let cloned = H.factory_clone factory in
      (match
         ( H.factory_chatgpt_cookie_store factory,
           H.factory_chatgpt_cookie_store cloned )
       with
       | Some a, Some b -> a == b
       | _ -> false)
      && H.factory_equal factory
           (H.factory_with_chatgpt_cookies
              (H.http_client_factory H.Reqwest_default) cookies)
      && not
           (H.factory_equal factory
              (H.factory_with_chatgpt_cookies
                 (H.http_client_factory H.Reqwest_default)
                 [ H.header_value "first=true" ])) );
    ( "websocket_route_uses_http_equivalent_for_system_resolution",
      let seen = ref None in
      let route =
        P.resolve_proxy_route_with ~getenv:(env_of [])
          ~platform_resolve:(fun resolution_url origin ->
            seen := Some (resolution_url, origin);
            P.Sp_proxy "http://proxy.example:8080")
          H.Respect_system_proxy
          "wss://api.openai.com/v1/responses-ut6-websocket"
      in
      route = H.Proxy { url = "http://proxy.example:8080"; no_proxy = None }
      &&
      match !seen with
      | Some (url, origin) ->
          url = "https://api.openai.com/v1/responses-ut6-websocket"
          && origin.P.scheme = "https" && origin.P.host = "api.openai.com"
          && origin.P.port = 443
      | None -> false );
    ( "reqwest_default_route_preserves_transport_proxy_behavior",
      P.resolve_proxy_route_with ~getenv:(env_of [])
        ~platform_resolve:(fun _ _ ->
          failwith "default policy should not resolve system proxy")
        H.Reqwest_default "wss://api.openai.com/v1/responses-ut6-default"
      = H.Transport_default );
    ( "macos_proxy_configuration_rejects_invalid_destination",
      P.macos_system_proxy_configuration_of_url
        ~cf_url_ok:(fun url -> P.request_origin_parse url <> None)
        ~settings:(fun () -> failwith "settings must not be read")
        ~copy_proxies:(fun _ _ -> failwith "proxies must not be read")
        "not a valid destination"
      = P.Macos_unavailable
      && P.macos_system_proxy_configuration_of_url
           ~cf_url_ok:(fun _ -> true)
           ~settings:(fun () -> Some [])
           ~copy_proxies:(fun _ _ ->
             Some
               [
                 {
                   P.cf_type = Some P.cf_proxy_type_http;
                   cf_host = Some "proxy.example";
                   cf_port = Some 8080;
                   cf_pac_url = None;
                   cf_pac_script = None;
                 };
               ])
           "https://example.com/"
         = P.Macos_manual );
    ( "environment_fallback_reads_injected_proxy_environment",
      let route =
        H.resolve_env_proxy_route
          (env_of [ ("HTTPS_PROXY", "://invalid") ])
          H.Env_https
      in
      E.configure_builder_for_resolved_route ~route_class:H.Auth route
        H.default_http_client_builder
      = Error (E.Invalid_proxy_config H.Auth)
      && E.configure_builder_for_resolved_route ~route_class:H.Auth
           (H.Proxy { url = "socks5://proxy.example:1080"; no_proxy = None })
           H.default_http_client_builder
         = Error (E.Invalid_proxy_config H.Auth) );
    ( "unavailable_system_route_resolves_environment_or_direct_explicitly",
      let unavailable =
        P.Sp_unavailable H.Proxy_resolution_unavailable
      in
      P.route_from_system_decision
        ~getenv:
          (env_of
             [
               ("HTTPS_PROXY", "http://proxy.example:8080");
               ("NO_PROXY", "localhost,.internal");
             ])
        H.Env_https unavailable
      = H.Proxy
          {
            url = "http://proxy.example:8080";
            no_proxy = Some "localhost,.internal";
          }
      && P.route_from_system_decision ~getenv:(env_of []) H.Env_https
           unavailable
         = H.Direct );
    ( "unavailable_system_route_preserves_wss_http_proxy_fallback",
      P.resolve_proxy_route_with
        ~getenv:(env_of [ ("HTTP_PROXY", "http://proxy.example:8080") ])
        ~platform_resolve:(fun _ _ ->
          P.Sp_unavailable H.Proxy_resolution_unavailable)
        H.Respect_system_proxy "wss://api.openai.com/v1/responses-ut6-wss"
      = H.Proxy { url = "http://proxy.example:8080"; no_proxy = None } );
    ( "enabled_environment_proxy_routes_request_through_proxy",
      let port, thread = spawn_listener [ ok_response ] in
      Unix.putenv "HTTP_PROXY" (Printf.sprintf "http://127.0.0.1:%d" port);
      Unix.putenv "NO_PROXY" "";
      let result =
        E.route_aware_pool_execute (pool ())
          (get "http://enabled-proxy-ut6.test/proxy-check")
      in
      Unix.putenv "HTTP_PROXY" "";
      let requests = thread () in
      (match result with
       | Ok response -> response.T.status = 200 && response.T.body = "ok"
       | Error _ -> false)
      && List.map first_line requests
         = [ "GET http://enabled-proxy-ut6.test/proxy-check HTTP/1.1" ] );
    ( "route_aware_builder_preserves_default_headers",
      let port, thread = spawn_listener [ ok_response ] in
      let url =
        Printf.sprintf "http://127.0.0.1:%d/builder-check-ut6" port
      in
      P.cache_system_proxy_decision url P.Sp_direct;
      let result =
        E.route_aware_pool_execute
          (pool ~default_headers:[ ("x-builder-test", "preserved") ] ())
          (get url)
      in
      let requests = thread () in
      (match result with Ok response -> response.T.status = 200 | _ -> false)
      && List.exists
           (fun recorded ->
             contains_ci recorded "x-builder-test: preserved")
           requests );
    ( "route_aware_pool_uses_respect_system_proxy_route_for_exact_url",
      let port, thread = spawn_listener [ ok_response ] in
      let url = "http://route-aware-proxy-ut6.test/proxy-check?pac=exact" in
      P.cache_system_proxy_decision url
        (P.Sp_proxy (Printf.sprintf "http://127.0.0.1:%d" port));
      let result = E.route_aware_pool_execute (pool ()) (get url) in
      let requests = thread () in
      (match result with
       | Ok response -> response.T.status = 200 && response.T.body = "ok"
       | Error _ -> false)
      && List.map first_line requests
         = [
             "GET http://route-aware-proxy-ut6.test/proxy-check?pac=exact \
              HTTP/1.1";
           ] );
    ( "route_aware_pool_logs_only_the_final_redirect_outcome",
      let proxy_port, proxy_thread = spawn_listener [ ok_response ] in
      let redirected_url =
        "http://redirect-target-ut6.test/final?token=redirect-target-secret"
      in
      let redirect_port, redirect_thread =
        spawn_listener [ redirect_response redirected_url ]
      in
      let initial_url =
        Printf.sprintf "http://127.0.0.1:%d/start-ut6" redirect_port
      in
      P.cache_system_proxy_decision initial_url P.Sp_direct;
      P.cache_system_proxy_decision redirected_url
        (P.Sp_proxy (Printf.sprintf "http://127.0.0.1:%d" proxy_port));
      let logs = ref [] in
      let result =
        E.route_aware_pool_execute
          (pool ~log:(fun line -> logs := line :: !logs) ())
          (get initial_url)
      in
      ignore (redirect_thread ());
      ignore (proxy_thread ());
      let logs = String.concat "\n" (List.rev !logs) in
      (match result with Ok response -> response.T.status = 200 | _ -> false)
      && contains logs initial_url
      && contains logs "Request completed"
      && not (contains_ci logs "redirect-target-secret")
      && not (contains_ci logs redirected_url)
      && not (contains_ci logs "location") );
    ( "unavailable_system_proxy_decision_is_cached",
      let cache = P.create_decision_cache () in
      let url = "https://unavailable-cache-ut6.test/oauth/token" in
      let decision = P.Sp_unavailable H.Proxy_resolution_unavailable in
      let key = P.system_proxy_cache_key url in
      P.insert_decision_cache_entry cache ~cache_key:key decision
        ~now:1000.0;
      P.cached_decision_from_cache cache ~cache_key:key ~now:1000.0
      = Some decision
      && P.cached_decision_from_cache cache ~cache_key:key ~now:1006.0
         = None );
    ( "system_proxy_resolution_is_single_flight",
      let url = "https://single-flight-ut6.test/models" in
      let resolutions = ref 0 in
      let started = ref false in
      let release_r, release_w = Unix.pipe () in
      let resolve _ _ =
        incr resolutions;
        started := true;
        let byte = Bytes.create 1 in
        ignore (Unix.read release_r byte 0 1);
        P.Sp_direct
      in
      let run () =
        P.resolve_proxy_route_with ~getenv:(env_of [])
          ~platform_resolve:resolve H.Respect_system_proxy url
      in
      let first_route = ref H.Transport_default in
      let first =
        Thread.create (fun () -> first_route := run ()) ()
      in
      let rec wait_started attempts =
        if !started || attempts = 0 then ()
        else begin
          Thread.delay 0.01;
          wait_started (attempts - 1)
        end
      in
      wait_started 500;
      let second_done = ref false in
      let second_route = ref H.Transport_default in
      let second =
        Thread.create
          (fun () ->
            second_route := run ();
            second_done := true)
          ()
      in
      Thread.delay 0.2;
      let blocked = not !second_done && !resolutions = 1 in
      ignore (Unix.write release_w (Bytes.of_string "x") 0 1);
      Thread.join first;
      Thread.join second;
      let first_route = !first_route in
      let second_route = !second_route in
      Unix.close release_r;
      Unix.close release_w;
      blocked && first_route = H.Direct && second_route = H.Direct
      && !resolutions = 1
      && P.resolve_proxy_route_with ~getenv:(env_of [])
           ~platform_resolve:(fun _ _ ->
             failwith "cached waiter should not resolve again")
           H.Respect_system_proxy url
         = H.Direct );
    ( "system_proxy_cache_is_bounded",
      let cache = P.create_decision_cache () in
      for index = 0 to P.system_proxy_cache_max_entries do
        P.insert_decision_cache_entry cache
          ~cache_key:
            (Printf.sprintf "https://bounded-cache-ut6.test/%d" index)
          P.Sp_direct ~now:1000.0
      done;
      Hashtbl.length cache = P.system_proxy_cache_max_entries );
    ( "parses_static_winhttp_proxy_entries_for_target_scheme",
      P.parse_proxy_list "http=web-proxy:8080;https=secure-proxy:8443"
        "https"
      = P.Pl_proxy "http://secure-proxy:8443"
      && P.parse_proxy_list "http=web-proxy:8080 https=secure-proxy:8443"
           "https"
         = P.Pl_proxy "http://secure-proxy:8443"
      && P.parse_proxy_list "http=web-proxy:8080" "https"
         = P.Pl_unavailable
      && P.parse_proxy_list "proxy.internal:8080" "https"
         = P.Pl_proxy "http://proxy.internal:8080" );
    ( "system_proxy_cache_key_preserves_url_specific_pac_decisions",
      let url = "https://auth.openai.com/oauth/token?access_token=secret" in
      let key = P.system_proxy_cache_key url in
      key <> P.system_proxy_cache_key "https://auth.openai.com/oauth/revoke"
      && not (contains key url)
      && not (contains key "secret") );
  ]

(* ---------- redirect coverage (6) + redirect rules (4) ---------- *)

let redirect_probes =
  [
    ( "transport_resolves_routes_for_execute_and_stream_redirects",
      let initial_url = "http://transport-start-ut6.test/start" in
      let destination_url = "http://transport-final-ut6.test/final" in
      let destination_port, destination_thread =
        spawn_listener [ ok_response; ok_response ]
      in
      let initial_port, initial_thread =
        spawn_listener
          [
            Some
              (Printf.sprintf
                 "HTTP/1.1 307 Temporary Redirect\r\nLocation: %s\r\n\
                  Content-Length: 0\r\nConnection: close\r\n\r\n"
                 destination_url);
            Some
              (Printf.sprintf
                 "HTTP/1.1 307 Temporary Redirect\r\nLocation: %s\r\n\
                  Content-Length: 0\r\nConnection: close\r\n\r\n"
                 destination_url);
          ]
      in
      P.cache_system_proxy_decision initial_url
        (P.Sp_proxy (Printf.sprintf "http://127.0.0.1:%d" initial_port));
      P.cache_system_proxy_decision destination_url
        (P.Sp_proxy
           (Printf.sprintf "http://127.0.0.1:%d" destination_port));
      let body = "{\"input\":\"redirected request\"}" in
      let make_request () =
        request "POST" initial_url
          [ ("content-type", "application/json") ]
          (Some body)
      in
      let executed =
        E.route_aware_pool_execute (pool ()) (make_request ())
      in
      let streamed =
        E.route_aware_pool_stream (pool ()) (make_request ())
      in
      let initial_requests = initial_thread () in
      let destination_requests = destination_thread () in
      (match (executed, streamed) with
       | Ok a, Ok b -> a.T.body = "ok" && b.T.body = "ok"
       | _ -> false)
      && List.length initial_requests = 2
      && List.length destination_requests = 2
      && List.for_all
           (fun recorded ->
             first_line recorded
             = "POST http://transport-start-ut6.test/start HTTP/1.1"
             && contains recorded body)
           initial_requests
      && List.for_all
           (fun recorded ->
             first_line recorded
             = "POST http://transport-final-ut6.test/final HTTP/1.1"
             && contains recorded body)
           destination_requests );
    ( "transport_classifies_route_construction_failures_as_build_errors",
      let url = "http://transport-invalid-proxy-ut6.test/request" in
      P.cache_system_proxy_decision url (P.Sp_proxy "://invalid");
      match E.route_aware_pool_execute (pool ()) (get url) with
      | Error error -> E.classify_transport_error error = E.Transport_build
      | Ok _ -> false );
    ( "transport_classifies_connection_failures_without_request_urls",
      let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
      let port =
        match Unix.getsockname listener with
        | Unix.ADDR_INET (_, port) -> port
        | _ -> failwith "port"
      in
      Unix.close listener;
      let url =
        "http://transport-unavailable-proxy-ut6.test/request?token=url-secret"
      in
      P.cache_system_proxy_decision url
        (P.Sp_proxy (Printf.sprintf "http://127.0.0.1:%d" port));
      match E.route_aware_pool_stream (pool ()) (get url) with
      | Error error -> (
          match E.classify_transport_error error with
          | E.Transport_connection message ->
              not (contains message "url-secret")
          | _ -> false)
      | Ok _ -> false );
    ( "route_aware_pool_strips_credentials_on_cross_origin_redirect",
      let destination_port, destination_thread =
        spawn_listener [ ok_response ]
      in
      let destination_url =
        Printf.sprintf "http://127.0.0.1:%d/final-ut6" destination_port
      in
      let redirect_port, redirect_thread =
        spawn_listener [ redirect_response destination_url ]
      in
      let initial_url =
        Printf.sprintf "http://127.0.0.1:%d/start-ut6" redirect_port
      in
      P.cache_system_proxy_decision initial_url P.Sp_direct;
      P.cache_system_proxy_decision destination_url P.Sp_direct;
      let result =
        E.route_aware_pool_execute (pool ())
          (request "GET" initial_url
             [
               ("authorization", "Bearer origin-secret");
               ("cookie", "session=origin-secret");
               ("proxy-authorization", "Basic proxy-secret");
             ]
             None)
      in
      let initial = redirect_thread () in
      let destination = destination_thread () in
      (match result with Ok response -> response.T.status = 200 | _ -> false)
      && List.map credential_headers initial = [ (true, true, true) ]
      && List.map credential_headers destination
         = [ (false, false, false) ] );
    ( "route_aware_pool_retains_credentials_for_same_origin_and_route",
      let proxy_port, proxy_thread =
        spawn_listener [ redirect_response "/final"; ok_response ]
      in
      let initial_url = "http://same-route-ut6.test/start" in
      let redirected_url = "http://same-route-ut6.test/final" in
      let route =
        P.Sp_proxy (Printf.sprintf "http://127.0.0.1:%d" proxy_port)
      in
      P.cache_system_proxy_decision initial_url route;
      P.cache_system_proxy_decision redirected_url route;
      let result =
        E.route_aware_pool_execute (pool ())
          (request "GET" initial_url
             [
               ("authorization", "Bearer origin-secret");
               ("cookie", "session=origin-secret");
               ("proxy-authorization", "Basic proxy-secret");
             ]
             None)
      in
      let requests = proxy_thread () in
      (match result with Ok response -> response.T.status = 200 | _ -> false)
      && List.map credential_headers requests
         = [ (true, true, true); (true, true, true) ] );
    ( "route_aware_pool_sanitizes_redirected_failure_logs",
      let run_scenario tag request_logging logs =
        let failure_port, failure_thread = spawn_listener [ None ] in
        let target_url =
          Printf.sprintf "http://127.0.0.1:%d/final?token=%s-target-secret"
            failure_port tag
        in
        let redirect_port, redirect_thread =
          spawn_listener [ redirect_response target_url ]
        in
        let initial_url =
          Printf.sprintf "http://127.0.0.1:%d/start-%s" redirect_port tag
        in
        P.cache_system_proxy_decision initial_url P.Sp_direct;
        P.cache_system_proxy_decision target_url P.Sp_direct;
        let result =
          E.route_aware_pool_execute
            (pool ~request_logging
               ~log:(fun line -> logs := line :: !logs)
               ())
            (get initial_url)
        in
        ignore (redirect_thread ());
        ignore (failure_thread ());
        (initial_url, target_url, result)
      in
      let logs = ref [] in
      let enabled_initial, enabled_target, enabled_result =
        run_scenario "enabled" true logs
      in
      let disabled_initial, disabled_target, disabled_result =
        run_scenario "disabled" false logs
      in
      let logs = String.concat "\n" (List.rev !logs) in
      (match (enabled_result, disabled_result) with
       | Error (E.Pool_request _), Error (E.Pool_request _) -> true
       | _ -> false)
      && contains logs enabled_initial
      && not (contains logs disabled_initial)
      && contains logs "Request failed"
      && contains logs "is_timeout"
      && contains logs "is_connect"
      && not (contains logs "enabled-target-secret")
      && not (contains logs "disabled-target-secret")
      && not (contains logs enabled_target)
      && not (contains logs disabled_target)
      && not (contains logs "error=") );
    ( "redirects_match_reqwest_method_and_body_rules",
      let headers =
        [
          ("content-type", "application/json");
          ("content-length", "2");
          ("content-encoding", "identity");
          ("transfer-encoding", "chunked");
          ("accept", "application/json");
        ]
      in
      let cases =
        [
          (301, "POST", "GET", true);
          (302, "POST", "GET", true);
          (303, "POST", "GET", true);
          (303, "HEAD", "HEAD", true);
          (301, "PUT", "PUT", false);
          (302, "PUT", "PUT", false);
          (307, "POST", "POST", false);
          (308, "POST", "POST", false);
        ]
      in
      List.for_all
        (fun (status, meth, expected_meth, drop_body) ->
          let replay =
            {
              E.replay_request =
                request meth "https://example.com/original" headers
                  (Some "{}");
              replay_version = "HTTP/2";
              replay_timeout_ms = Some 7000L;
            }
          in
          match
            E.redirect_request ~status ~meth ~headers ~version:"HTTP/2"
              ~timeout_ms:(Some 7000L) ~replay:(Some replay)
              ~next_url:"https://example.com/next"
          with
          | None -> false
          | Some redirected ->
              let next = redirected.E.redirected_request in
              next.T.meth = expected_meth
              && next.T.url = "https://example.com/next"
              && redirected.E.redirected_version = "HTTP/2"
              && redirected.E.redirected_timeout_ms = Some 7000L
              && next.T.body = (if drop_body then None else Some "{}")
              && next.T.headers
                 = (if drop_body then
                      [ ("accept", "application/json") ]
                    else headers))
        cases );
    ( "redirect_referer_follows_strict_origin_when_cross_origin",
      let previous =
        "https://user:password@example.com/start?access_token=secret#fragment"
      in
      E.insert_referer ~headers:[] ~previous
        ~next:"https://example.com/next"
      = [ ("referer", "https://example.com/start?access_token=secret") ]
      && E.insert_referer ~headers:[] ~previous
           ~next:"https://other.example/next"
         = [ ("referer", "https://example.com/") ]
      && E.insert_referer
           ~headers:[ ("referer", "https://stale.example/path?secret=value") ]
           ~previous ~next:"http://other.example/next"
         = [] );
    ( "non_replayable_redirect_is_not_followed_regardless_of_target_scheme",
      E.redirect_request ~status:307 ~meth:"POST" ~headers:[]
        ~version:"HTTP/1.1" ~timeout_ms:None ~replay:None
        ~next_url:"ftp://example.com/next"
      = None );
    ( "redirect_credentials_are_retained_only_for_the_same_origin",
      let headers =
        [
          ("authorization", "Bearer secret");
          ("cookie", "session=secret");
        ]
      in
      List.for_all
        (fun (previous, next, retain) ->
          let kept =
            E.remove_sensitive_headers ~headers ~previous ~next
              ~protect_sensitive_headers:false ~sensitive_names:[]
          in
          (kept = headers) = retain)
        [
          ( "https://example.com:8080/start",
            "https://example.com:8080/next",
            true );
          ( "https://example.com:8080/start",
            "http://example.com:8080/next",
            false );
          ( "https://example.com:8080/start",
            "https://other.example:8080/next",
            false );
          ( "https://example.com:8080/start",
            "https://example.com:8081/next",
            false );
        ] );
  ]

(* ---------- chatgpt_cloudflare_cookies (12) ---------- *)

let cookie_header store url =
  Option.map
    (fun value -> value.H.header_value)
    (H.chatgpt_store_cookies store url)

let cloudflare_header store url =
  Option.map
    (fun value -> value.H.header_value)
    (H.cloudflare_cookies store url)

let cookie_probes =
  [
    ( "http_and_websocket_cookies_share_the_factory_store",
      let factory =
        H.factory_with_chatgpt_cookies
          (H.http_client_factory H.Reqwest_default)
          [ H.header_value "configured=owner" ]
      in
      let https = "https://http-websocket-cookies-ut6.chatgpt.com/api" in
      let wss = "wss://http-websocket-cookies-ut6.chatgpt.com/api" in
      (match H.factory_chatgpt_cookie_store factory with
       | Some store ->
           H.chatgpt_store_set_cookies store https
             [ "__oailb=from-http; Path=/; Secure" ]
       | None -> ());
      let header = H.factory_chatgpt_cookie_header factory wss in
      H.factory_store_chatgpt_response_cookies factory wss
        [ ("set-cookie", "__oailb=from-wss; Path=/; Secure") ];
      let store_header =
        match H.factory_chatgpt_cookie_store factory with
        | Some store -> cookie_header store https
        | None -> None
      in
      (match header with
       | Some value ->
           value.H.header_value = "__oailb=from-http; configured=owner"
           && value.H.header_sensitive
       | None -> false)
      && store_header = Some "__oailb=from-wss; configured=owner"
      && H.factory_chatgpt_cookie_header factory
           "ws://http-websocket-cookies-ut6.chatgpt.com/api"
         = None
      && H.factory_chatgpt_cookie_header factory "wss://api.openai.com/api"
         = None );
    ( "additional_cookies_use_current_path_scoped_cloudflare_cookies",
      let cloudflare = H.cloudflare_cookie_store_new () in
      let store =
        H.chatgpt_cookie_store_with_cloudflare cloudflare
          [
            H.header_value ~sensitive:true "additional=true";
            H.header_value "another=enabled";
          ]
      in
      let first = "https://cookies-ut6.chatgpt.com/a" in
      let second = "https://cookies-ut6.chatgpt.com/b" in
      H.cloudflare_set_cookies cloudflare first
        [ "__cflb=current; Path=/a; Secure" ];
      let first_header = H.chatgpt_store_cookies store first in
      H.chatgpt_store_set_cookies store first
        [ "__cflb=; Max-Age=0; Path=/a; Secure" ];
      (match first_header with
       | Some value ->
           value.H.header_value
           = "__cflb=current; additional=true; another=enabled"
           && value.H.header_sensitive
       | None -> false)
      && cookie_header store second
         = Some "additional=true; another=enabled"
      && cookie_header store first
         = Some "additional=true; another=enabled" );
    ( "additional_cookies_are_restricted_to_https_chatgpt_hosts",
      let store =
        H.chatgpt_cookie_store_with_cloudflare
          (H.cloudflare_cookie_store_new ())
          [ H.header_value "additional=true" ]
      in
      cookie_header store "http://chatgpt.com/a" = None
      && cookie_header store "https://api.openai.com/a" = None
      &&
      match H.chatgpt_store_cookies store "https://chatgpt.com/a" with
      | Some value ->
          value.H.header_value = "additional=true"
          && not value.H.header_sensitive
      | None -> false );
    ( "stores_and_returns_cloudflare_cookies_for_chatgpt_hosts",
      let store = H.cloudflare_cookie_store_new () in
      let url = "https://chatgpt.com/backend-api/codex/responses" in
      H.cloudflare_set_cookies store url
        [
          "__cflb=west; Path=/; Secure; HttpOnly";
          "_cfuvid=visitor; Path=/; Secure; HttpOnly";
          "cf_clearance=clearance; Path=/; Secure; HttpOnly";
        ];
      match cloudflare_header store url with
      | None -> false
      | Some header ->
          List.sort compare (String.split_on_char ';' header
                             |> List.map String.trim)
          = [ "__cflb=west"; "_cfuvid=visitor"; "cf_clearance=clearance" ] );
    ( "oailb_cookies_are_replayed_with_scope_and_expiration",
      let store = H.cloudflare_cookie_store_new () in
      let url = "https://chatgpt.com/backend-api/codex/responses" in
      H.cloudflare_set_cookies store url
        [
          "__oailb=route; Path=/backend-api; Max-Age=3600; Secure; \
           HttpOnly; SameSite=Lax";
        ];
      let followup = "https://chatgpt.com/backend-api/ps/mcp" in
      let scoped = cloudflare_header store followup = Some "__oailb=route" in
      let outside =
        List.for_all
          (fun outside -> cloudflare_header store outside = None)
          [
            "https://chatgpt.com/";
            "https://other.chatgpt.com/backend-api/ps/mcp";
            "https://api.openai.com/backend-api/ps/mcp";
            "http://chatgpt.com/backend-api/ps/mcp";
          ]
      in
      H.cloudflare_set_cookies store url
        [
          "__oailb=; Path=/backend-api; Max-Age=0; Secure; HttpOnly; \
           SameSite=Lax";
        ];
      scoped && outside && cloudflare_header store followup = None );
    ( "ignores_non_chatgpt_cookies",
      let store = H.cloudflare_cookie_store_new () in
      let url = "https://api.openai.com/v1/responses" in
      H.cloudflare_set_cookies store url
        [ "_cfuvid=visitor; Path=/; Secure; HttpOnly" ];
      cloudflare_header store url = None );
    ( "ignores_non_cloudflare_cookies_for_chatgpt_hosts",
      let store = H.cloudflare_cookie_store_new () in
      let url = "https://chatgpt.com/backend-api/codex/responses" in
      H.cloudflare_set_cookies store url
        [ "__Secure-next-auth.session-token=secret; Path=/; Secure; HttpOnly" ];
      cloudflare_header store url = None );
    ( "ignores_mixed_non_cloudflare_cookies_for_chatgpt_hosts",
      let store = H.cloudflare_cookie_store_new () in
      let url = "https://chatgpt.com/backend-api/codex/responses" in
      H.cloudflare_set_cookies store url
        [
          "_cfuvid=visitor; Path=/; Secure; HttpOnly";
          "chatgpt_session=secret; Path=/; Secure; HttpOnly";
        ];
      cloudflare_header store url = Some "_cfuvid=visitor" );
    ( "does_not_return_chatgpt_cloudflare_cookies_for_other_hosts",
      let store = H.cloudflare_cookie_store_new () in
      H.cloudflare_set_cookies store
        "https://chatgpt.com/backend-api/codex/responses"
        [ "_cfuvid=visitor; Path=/; Secure; HttpOnly" ];
      cloudflare_header store "https://api.openai.com/v1/responses" = None );
    ( "rejects_plain_http_chatgpt_cookie_urls",
      let store = H.cloudflare_cookie_store_new () in
      let http_url = "http://chatgpt.com/backend-api/codex/responses" in
      H.cloudflare_set_cookies store http_url
        [ "_cfuvid=visitor; Path=/; Secure; HttpOnly" ];
      cloudflare_header store http_url = None
      && cloudflare_header store
           "https://chatgpt.com/backend-api/codex/responses"
         = None );
    ( "only_allows_https_urls",
      not
        (H.is_chatgpt_cookie_url
           "http://chatgpt.com/backend-api/codex/responses")
      && not
           (H.is_chatgpt_cookie_url
              "wss://chatgpt.com/backend-api/codex/responses")
      && H.is_chatgpt_cookie_url
           "https://chatgpt.com/backend-api/codex/responses" );
    ( "allows_only_known_cloudflare_cookie_names",
      List.for_all H.is_allowed_cloudflare_cookie_name
        [
          "__cf_bm"; "__cflb"; "__cfruid"; "__cfseq"; "__cfwaitingroom";
          "_cfuvid"; "cf_clearance"; "cf_ob_info"; "cf_use_ob";
          "cf_chl_rc_i";
        ]
      && List.for_all
           (fun name -> not (H.is_allowed_cloudflare_cookie_name name))
           [
             "__Secure-next-auth.session-token"; "chatgpt_session";
             "oai-auth-token"; "not_cf_clearance";
           ] );
  ]

let probes = outbound_probes @ redirect_probes @ cookie_probes

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
