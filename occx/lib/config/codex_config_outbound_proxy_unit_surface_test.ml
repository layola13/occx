(* Upstream unit-test assertion-semantics pins for the
   http-client outbound-proxy slice whose bodies live in this
   partition: outbound_proxy_tests (23 fns, incl. two macOS-cfg
   and two windows/macos-cfg async fns),
   outbound_proxy_redirect_coverage_tests (6) and
   outbound_proxy/windows_tests (1): 30 cases, a separate
   series beside the 640-case registry and the earlier unit
   series, same convention.  The rest of http-client (pool
   census, transport limits, TLS/custom-CA, network policy)
   is not in this series and is not claimed here.
   Input -> output/state/error semantics only; no upstream
   test code is transcribed.

   Lion four-class split of the 30:
   - pure semantic (A): env casing/masking, route resolution
     order, PAC/WinHTTP token parsing, NO_PROXY/bypass
     matching, cache key/TTL/bounds, factory equality;
   - mock IO (B): real loopback TCP listeners driven through
     the production pool execution state machine (proxy
     absolute-form, redirect re-resolution, credential
     stripping/retention, final-outcome logging), the
     single-flight cache over a real mutex/thread, injected
     env/system decisions;
   - blocked (C): sub-arms only -- real CFNetwork/WinHTTP
     host observation (the macOS decision bodies run over
     injected settings facts), tokio permit/executor identity
     (cached-before-permit and locked-cache yielding are
     pinned as resolution decisions over the real cache
     lock), reqwest as wire oracle (exact request line,
     headers and body reqwest produces are pinned);
   - implementation detail (D): cache-key digest spelling
     (pinned to the upstream sha256 construction), log line
     field layout (only the upstream-asserted substrings and
     absences are pinned).

   Negative probes ride inside the checks, fail-open first:
   an empty uppercase proxy var masks the lowercase one,
   ReqwestDefault never touches env or the system resolver,
   invalid proxy URLs are build errors before any socket,
   credentials never cross origins or survive a route
   change, redirect/failure logs never carry the target URL
   or its secrets, unsupported PAC schemes never stop the
   scan, and a bare suffix never matches a subdomain. *)

module P = Codex_config.Codex_config_route_aware_client_pool
module Live = Codex_config.Codex_config_auth_claims_proxy_routing
module Body = Codex_config.Codex_config_http_transport_decisions
module State = Codex_config.Codex_config_layer_stack_state
module CB = Codex_config.Codex_config_callback_boundaries

let results : (string, bool) Hashtbl.t = Hashtbl.create 40

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub haystack i m = needle then true
    else go (i + 1)
  in
  m = 0 || go 0

let count_occurrences haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i acc =
    if i + m > n then acc
    else if String.sub haystack i m = needle then go (i + m) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let env_of pairs key = List.assoc_opt key pairs

let hv text =
  match P.header_value text with
  | Some v -> v
  | None -> failwith ("bad header value " ^ text)

let headers_of pairs =
  List.fold_left
    (fun acc (name, value) -> P.hm_insert acc name (hv value))
    P.hm_empty pairs

(* ---------- loopback listener harness (mock IO) ---------- *)

type listener = {
  l_fd : Unix.file_descr;
  l_port : int;
  l_responses : string list ref;
  l_requests : string list ref;
  l_fail : bool;
}

let listeners : listener list ref = ref []

let spawn_listener ?(fail = false) responses =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt fd Unix.SO_REUSEADDR true;
  Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen fd 5;
  let port =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener address"
  in
  let listener =
    { l_fd = fd; l_port = port; l_responses = ref responses;
      l_requests = ref []; l_fail = fail }
  in
  listeners := listener :: !listeners;
  listener

let spawn_proxy_listener () =
  spawn_listener
    [ "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok" ]

let spawn_redirect_listener location =
  spawn_listener
    [ Printf.sprintf
        "HTTP/1.1 302 Found\r\nLocation: %s\r\nContent-Length: 0\r\n\
         Connection: close\r\n\r\n"
        location ]

let read_http_message fd =
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 1024 in
  let header_end () =
    let text = Buffer.contents buf in
    let n = String.length text in
    let rec find i =
      if i + 4 > n then None
      else if String.sub text i 4 = "\r\n\r\n" then Some (i + 4)
      else find (i + 1)
    in
    find 0
  in
  let content_length head =
    String.split_on_char '\n' head
    |> List.filter_map (fun line ->
           match String.index_opt line ':' with
           | Some i ->
               let name =
                 String.lowercase_ascii
                   (String.trim (String.sub line 0 i))
               in
               if name = "content-length" then
                 int_of_string_opt
                   (String.trim
                      (String.sub line (i + 1)
                         (String.length line - i - 1)))
               else None
           | None -> None)
    |> (function [] -> 0 | n :: _ -> n)
  in
  let rec loop () =
    match header_end () with
    | Some body_start
      when Buffer.length buf
           >= body_start
              + content_length
                  (String.sub (Buffer.contents buf) 0 body_start) ->
        ()
    | _ ->
        let ready, _, _ = Unix.select [ fd ] [] [] 2.0 in
        if ready = [] then failwith "listener read timeout";
        let n = Unix.read fd chunk 0 1024 in
        if n = 0 then ()
        else begin
          Buffer.add_subbytes buf chunk 0 n;
          loop ()
        end
  in
  loop ();
  Buffer.contents buf

(* Accept one pending connection on whichever listener has one,
   record its request and answer (or drop it, for the failing
   listener).  Runs inside the send callback after the client
   has written its request, so no threads are needed. *)
let serve_pending () =
  let fds = List.map (fun l -> l.l_fd) !listeners in
  let ready, _, _ = Unix.select fds [] [] 2.0 in
  match ready with
  | [] -> failwith "no listener received a request"
  | fd :: _ ->
      let listener = List.find (fun l -> l.l_fd = fd) !listeners in
      let conn, _ = Unix.accept fd in
      let request = read_http_message conn in
      listener.l_requests := !(listener.l_requests) @ [ request ];
      if listener.l_fail then Unix.close conn
      else begin
        match !(listener.l_responses) with
        | [] -> Unix.close conn
        | response :: rest ->
            listener.l_responses := rest;
            let bytes = Bytes.of_string response in
            ignore (Unix.write conn bytes 0 (Bytes.length bytes));
            Unix.close conn
      end

let only_request listener =
  match !(listener.l_requests) with
  | [ request ] -> request
  | requests ->
      failwith
        (Printf.sprintf "expected one request, got %d"
           (List.length requests))

let first_line request =
  match String.index_opt request '\n' with
  | Some i ->
      let line = String.sub request 0 i in
      if String.length line > 0 && line.[String.length line - 1] = '\r'
      then String.sub line 0 (String.length line - 1)
      else line
  | None -> request

let credential_headers request =
  let names =
    String.split_on_char '\n' request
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

(* ---------- pool execution harness ---------- *)

type execution = {
  ex_result :
    (int * P.header_map, P.route_request_error) result;
  ex_final_url : string;
  ex_final_body : string;
}

let prime url decision =
  Live.cache_system_proxy_decision_global ~sha256_hex:State.sha256_hex
    url decision

let resolve_route_of_env env policy url =
  Ok
    (Live.resolve_proxy_route ~env ~policy
       ~resolve_system:(fun resolution_url origin ->
         Live.resolve_system_proxy_global ~sha256_hex:State.sha256_hex
           ~resolve_platform:Live.resolve_platform_system_proxy_linux
           resolution_url origin)
       url)

let execute_pool ?(env = env_of []) ?(log_buffer = ref "")
    ?(default_headers = P.hm_empty) ?(request_logging = true) pool
    draft =
  let pool =
    if default_headers = P.hm_empty then pool
    else P.pool_with_default_headers pool default_headers
  in
  let pool =
    if request_logging then pool else P.pool_without_request_logging pool
  in
  let final_url = ref "" in
  let final_body = ref "" in
  let last_fact =
    ref
      { P.hf_is_timeout = false; P.hf_is_connect = false;
        P.hf_status = None }
  in
  let send (request : P.built_request) route _backend _manual =
    final_url := request.P.br_url;
    let url_facts =
      match P.parse_url_facts request.P.br_url with
      | Some facts -> facts
      | None -> failwith ("bad request url " ^ request.P.br_url)
    in
    let origin =
      match Live.request_origin_parse request.P.br_url with
      | Some origin -> origin
      | None -> failwith ("bad origin " ^ request.P.br_url)
    in
    let via_proxy, target_host, target_port =
      match route with
      | Live.Proxy { url = proxy_url; no_proxy }
        when not
               (match no_proxy with
                | Some entries ->
                    Live.no_proxy_matches_origin entries origin
                | None -> false) -> (
          match P.parse_url_facts proxy_url with
          | Some facts ->
              ( true,
                Option.value facts.P.uf_host ~default:"",
                Option.value (P.url_port_or_known_default facts)
                  ~default:80 )
          | None -> failwith ("bad proxy url " ^ proxy_url))
      | _ ->
          ( false,
            Option.value url_facts.P.uf_host ~default:"",
            Option.value (P.url_port_or_known_default url_facts)
              ~default:80 )
    in
    let address =
      try Unix.inet_addr_of_string target_host
      with _ -> (Unix.gethostbyname target_host).Unix.h_addr_list.(0)
    in
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    let connect_result =
      try
        Unix.connect fd (Unix.ADDR_INET (address, target_port));
        Ok ()
      with Unix.Unix_error (error, _, _) -> Error error
    in
    match connect_result with
    | Error error ->
        Unix.close fd;
        let fact =
          { P.hf_is_timeout = false; P.hf_is_connect = true;
            P.hf_status = None }
        in
        last_fact := fact;
        P.Hop_connect_error
          ( P.Rr_request
              { P.rhe_message =
                  Printf.sprintf
                    "error sending request for url (%s): %s"
                    request.P.br_url (Unix.error_message error);
                P.rhe_status = None; P.rhe_is_connect = true;
                P.rhe_is_timeout = false;
                P.rhe_url = Some request.P.br_url },
            [], fact )
    | Ok () ->
        let headers =
          if P.hm_contains request.P.br_headers "host" then
            request.P.br_headers
          else
            P.hm_append request.P.br_headers "host"
              (hv
                 (Option.value url_facts.P.uf_host ~default:""
                 ^
                 match url_facts.P.uf_port with
                 | Some port -> ":" ^ string_of_int port
                 | None -> ""))
        in
        let wire =
          P.http_serialize_request
            { P.hw_method = request.P.br_method;
              P.hw_target =
                P.http_request_target ~via_proxy ~connect:false
                  url_facts;
              P.hw_headers = headers; P.hw_body = request.P.br_body;
              P.hw_chunked = false }
        in
        let bytes = Bytes.of_string wire in
        ignore (Unix.write fd bytes 0 (Bytes.length bytes));
        serve_pending ();
        let response = read_http_message fd in
        Unix.close fd;
        if response = "" then begin
          let fact =
            { P.hf_is_timeout = false; P.hf_is_connect = false;
              P.hf_status = None }
          in
          last_fact := fact;
          P.Hop_error
            ( P.Rr_request
                { P.rhe_message =
                    Printf.sprintf
                      "error sending request for url (%s): connection \
                       closed before message completed"
                      request.P.br_url;
                  P.rhe_status = None; P.rhe_is_connect = false;
                  P.rhe_is_timeout = false;
                  P.rhe_url = Some request.P.br_url },
              [], fact )
        end
        else begin
          let head, body =
            let n = String.length response in
            let rec find i =
              if i + 4 > n then (response, "")
              else if String.sub response i 4 = "\r\n\r\n" then
                ( String.sub response 0 i,
                  String.sub response (i + 4) (n - i - 4) )
              else find (i + 1)
            in
            find 0
          in
          match
            P.http_parse_response_head
              ~request_method:request.P.br_method head
          with
          | Ok parsed ->
              final_body := body;
              P.Hop_response (parsed.P.hr_status, parsed.P.hr_headers)
          | Error message -> failwith ("bad response head: " ^ message)
        end
  in
  let build _decision route =
    match
      Live.configure_builder_decision ~route_class:Live.Route_api route
    with
    | Ok _ -> Ok ()
    | Error error -> Error (Live.build_route_aware_error_to_string error)
  in
  let result =
    P.pool_execute pool ~policy:P.network_policy_unmanaged ~draft
      ~now_ms:(fun () -> 0)
      ~resolve_route:(resolve_route_of_env env pool.P.rp_policy)
      ~socket_identity:None ~build ~send
      ~windows_retry:(fun _replay _route _backend error ->
        P.Hop_error (error, [], !last_fact))
      ~rustls_retry:(fun _replay _route _backend error _chain ->
        P.Hop_error (error, [], !last_fact))
      ~redirect_next:(fun status request headers replay ->
        P.redirect_next_request ~status ~request ~headers ~replay)
      ~log:(fun event ->
        log_buffer :=
          !log_buffer ^ P.request_log_event_to_string event ^ "\n")
      ()
  in
  { ex_result = result; ex_final_url = !final_url;
    ex_final_body = !final_body }

let draft_get url =
  { (P.draft_from_request ~method_:"GET" ~url ~headers:P.hm_empty
       ~body:None) with
    P.rd_timeout_ms = Some 2000 }

let status_of execution =
  match execution.ex_result with Ok (status, _) -> Some status | _ -> None

(* ---------- outbound_proxy_tests (23) ---------- *)

let () =
  (* macOS-cfg upstream; the decision body runs over injected
     env/settings facts, the CFNetwork observation is blocked. *)
  let disabled_calls = ref 0 in
  let disabled value () =
    incr disabled_calls;
    value
  in
  let empty = env_of [] in
  let first =
    Live.reusable_default_proxy ~env:empty
      ~disabled:(disabled (Some true))
  in
  let second =
    Live.reusable_default_proxy ~env:empty
      ~disabled:(disabled (Some false))
  in
  let third =
    Live.reusable_default_proxy ~env:empty ~disabled:(disabled None)
  in
  let https_only =
    env_of [ ("https_proxy", "http://proxy") ]
  in
  let partial =
    Live.reusable_default_proxy ~env:https_only
      ~disabled:(fun () -> failwith "unneeded OS lookup")
  in
  let both =
    env_of
      [ ("https_proxy", "http://proxy"); ("HTTP_PROXY", "http://proxy") ]
  in
  let complete =
    Live.reusable_default_proxy ~env:both
      ~disabled:(fun () -> failwith "unneeded OS lookup")
  in
  check "macos_reuse_requires_a_known_proxy_route"
    (first = Some Live.Direct && second = None && third = None
     && partial = None && complete = Some Live.Transport_default
     && !disabled_calls = 3)

let () =
  let factory =
    Live.factory_with_chatgpt_cookies
      (Live.http_client_factory_new Live.Reqwest_default)
      [ "first=true"; "second=true" ]
  in
  let cloned = Live.factory_clone factory in
  let store = Live.factory_chatgpt_cookie_store factory in
  let cloned_store = Live.factory_chatgpt_cookie_store cloned in
  let rebuilt =
    Live.factory_with_chatgpt_cookies
      (Live.http_client_factory_new Live.Reqwest_default)
      [ "first=true"; "second=true" ]
  in
  let reordered =
    Live.factory_with_chatgpt_cookies
      (Live.http_client_factory_new Live.Reqwest_default)
      [ "second=true"; "first=true" ]
  in
  let empty_cookies =
    Live.factory_with_chatgpt_cookies
      (Live.http_client_factory_new Live.Reqwest_default) []
  in
  check "cloned_factories_share_chatgpt_cookie_stores_without_changing_value_equality"
    (store <> None && store == cloned_store
     && Live.factory_equal factory rebuilt
     && not (Live.factory_equal factory reordered)
     && Live.factory_chatgpt_cookie_store empty_cookies = None
     && Live.factory_equal empty_cookies
          (Live.http_client_factory_new Live.Reqwest_default))

let () =
  let seen = ref None in
  let route =
    Live.resolve_proxy_route ~env:(env_of [])
      ~policy:Live.Respect_system_proxy
      ~resolve_system:(fun request_url origin ->
        seen := Some (request_url, origin);
        Live.System_proxy "http://proxy.example:8080")
      "wss://api.openai.com/v1/responses"
  in
  let origin_ok =
    match !seen with
    | Some (request_url, origin) ->
        request_url = "https://api.openai.com/v1/responses"
        && origin.Live.scheme = "https"
        && origin.Live.host = "api.openai.com"
        && origin.Live.port = 443
    | None -> false
  in
  (* Negative: an unparseable origin fails closed to Direct
     without consulting the system resolver. *)
  let invalid =
    Live.resolve_proxy_route ~env:(env_of [])
      ~policy:Live.Respect_system_proxy
      ~resolve_system:(fun _ _ ->
        failwith "resolver must not run for an invalid origin")
      "https://api.openai.com:notaport/v1"
  in
  check "websocket_route_uses_http_equivalent_for_system_resolution"
    (route
     = Live.Proxy { url = "http://proxy.example:8080"; no_proxy = None }
     && origin_ok && invalid = Live.Direct)

let () =
  let route =
    Live.resolve_proxy_route
      ~env:(fun _ -> failwith "default policy must not read env")
      ~policy:Live.Reqwest_default
      ~resolve_system:(fun _ _ ->
        failwith "default policy should not resolve system proxy settings")
      "wss://api.openai.com/v1/responses"
  in
  check "reqwest_default_route_preserves_transport_proxy_behavior"
    (route = Live.Transport_default)

let () =
  (* macOS-cfg upstream; CFNetwork settings are injected facts,
     the invalid-destination arm runs here. *)
  check "macos_proxy_configuration_rejects_invalid_destination"
    (Body.macos_configuration_for_url ~settings_present:true
       ~proxies:(Some [ Body.Mac_none ]) "not a valid destination"
     = Body.Mac_config_unavailable
     && Body.macos_configuration_for_url ~settings_present:true
          ~proxies:(Some [ Body.Mac_none ])
          "https://api.openai.com/v1"
        = Body.Mac_config_direct)

let () =
  let env =
    env_of
      [ ("HTTPS_PROXY", "upper"); ("https_proxy", "lower");
        ("http_proxy", "lower-only"); ("ALL_PROXY", "");
        ("all_proxy", "masked") ]
  in
  check "proxy_env_value_matches_reqwest_casing_precedence"
    (Live.proxy_env_value ~env "HTTPS_PROXY" = Some "upper"
     && Live.proxy_env_value ~env "HTTP_PROXY" = Some "lower-only"
     && Live.proxy_env_value ~env "ALL_PROXY" = None
     && Live.proxy_env_value
          ~env:(env_of [ ("Https_Proxy", "mixed") ]) "HTTPS_PROXY"
        = None)

let () =
  let env = env_of [ ("HTTPS_PROXY", "://invalid") ] in
  let route = Live.resolve_env_proxy_route ~env Live.Env_https in
  let result =
    Live.configure_builder_decision ~route_class:Live.Route_auth route
  in
  let invalid url =
    Live.configure_builder_decision ~route_class:Live.Route_api
      (Live.Proxy { url; no_proxy = None })
    = Error (Live.Build_invalid_proxy_config Live.Route_api)
  in
  let valid url =
    match
      Live.configure_builder_decision ~route_class:Live.Route_api
        (Live.Proxy { url; no_proxy = Some "" })
    with
    | Ok (Live.Builder_concrete_proxy { no_proxy = None; _ }) -> true
    | _ -> false
  in
  check "environment_fallback_reads_injected_proxy_environment"
    (result = Error (Live.Build_invalid_proxy_config Live.Route_auth)
     && invalid "http://" && invalid "http://proxy.example:99999"
     && invalid "http://proxy.example:abc"
     && invalid "ftp://proxy.example:21" && invalid ""
     && valid "http://proxy.example:8080"
     && valid "https://user:pass@proxy.example:8443")

let () =
  let env =
    env_of
      [ ("HTTPS_PROXY", "http://proxy.example:8080");
        ("NO_PROXY", "localhost,.internal") ]
  in
  let unavailable =
    Live.System_unavailable Live.Proxy_resolution_unavailable
  in
  check "unavailable_system_route_resolves_environment_or_direct_explicitly"
    (Live.route_from_system_decision ~env Live.Env_https unavailable
     = Live.Proxy
         { url = "http://proxy.example:8080";
           no_proxy = Some "localhost,.internal" }
     && Live.route_from_system_decision ~env:(env_of []) Live.Env_https
          unavailable
        = Live.Direct
     (* https never falls back to HTTP_PROXY. *)
     && Live.route_from_system_decision
          ~env:(env_of [ ("HTTP_PROXY", "http://proxy.example:8080") ])
          Live.Env_https unavailable
        = Live.Direct)

let () =
  let env =
    env_of [ ("HTTP_PROXY", "http://proxy.example:8080") ]
  in
  let route =
    Live.resolve_proxy_route ~env ~policy:Live.Respect_system_proxy
      ~resolve_system:(fun _ _ ->
        Live.System_unavailable Live.Proxy_resolution_unavailable)
      "wss://api.openai.com/v1/responses"
  in
  check "unavailable_system_route_preserves_wss_http_proxy_fallback"
    (route
     = Live.Proxy { url = "http://proxy.example:8080"; no_proxy = None })

let () =
  (* windows/macos-cfg upstream; the cached-before-permit
     decision runs over the real primed cache, tokio permit
     identity is blocked. *)
  let request_url = "https://cached-fast-path.test/request" in
  prime request_url Live.System_direct;
  let permit_acquires = ref 0 in
  let cached_route =
    match
      Live.cached_system_proxy_decision_global
        ~sha256_hex:State.sha256_hex request_url
    with
    | Some decision ->
        Some
          (Live.route_from_system_decision ~env:(env_of [])
             Live.Env_https decision)
    | None -> None
  in
  let resolution =
    Live.async_route_resolution ~policy:Live.Respect_system_proxy
      ~platform_windows_or_macos:true ~cached_route
      ~permit_available:false
  in
  check "async_resolution_uses_cached_route_before_global_permit"
    (resolution = Live.Async_route_ready Live.Direct
     && !permit_acquires = 0
     && Live.async_route_resolution ~policy:Live.Reqwest_default
          ~platform_windows_or_macos:true ~cached_route:None
          ~permit_available:false
        = Live.Async_route_ready Live.Transport_default)

let () =
  (* windows/macos-cfg upstream; a real thread holds the cache
     lock while the permit is held, so resolution must yield
     (pending) instead of blocking, then complete Direct. *)
  let request_url = "https://contended-cache.test/request" in
  prime request_url Live.System_direct;
  let locked = ref false in
  let release = ref false in
  let holder =
    Thread.create
      (fun () ->
        Live.system_proxy_cache_global_lock ();
        locked := true;
        while not !release do
          Thread.delay 0.005
        done;
        Live.system_proxy_cache_global_unlock ())
      ()
  in
  while not !locked do
    Thread.delay 0.005
  done;
  let cached_while_locked =
    Live.cached_system_proxy_decision_global
      ~sha256_hex:State.sha256_hex request_url
  in
  let yielded =
    Live.async_route_resolution ~policy:Live.Respect_system_proxy
      ~platform_windows_or_macos:true ~cached_route:None
      ~permit_available:false
    = Live.Async_route_pending_permit
  in
  release := true;
  Thread.join holder;
  let cached_after =
    Live.cached_system_proxy_decision_global
      ~sha256_hex:State.sha256_hex request_url
  in
  check "async_resolution_yields_while_cache_is_locked"
    (cached_while_locked = None && yielded
     && cached_after = Some Live.System_direct)

let () =
  let proxy = spawn_proxy_listener () in
  let env =
    env_of
      [ ("HTTP_PROXY", Printf.sprintf "http://127.0.0.1:%d" proxy.l_port) ]
  in
  let request_url = "http://enabled-proxy.test/proxy-check" in
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let execution = execute_pool ~env pool (draft_get request_url) in
  let proxy_request = only_request proxy in
  check "enabled_environment_proxy_routes_request_through_proxy"
    (status_of execution = Some 200
     && first_line proxy_request
        = "GET http://enabled-proxy.test/proxy-check HTTP/1.1")

let () =
  let server = spawn_proxy_listener () in
  let request_url =
    Printf.sprintf "http://127.0.0.1:%d/builder-check" server.l_port
  in
  prime request_url Live.System_direct;
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let execution =
    execute_pool pool (draft_get request_url)
      ~default_headers:
        (headers_of [ ("x-builder-test", "preserved") ])
  in
  let request = only_request server in
  check "route_aware_builder_preserves_default_headers"
    ((match status_of execution with
      | Some status -> status >= 200 && status < 300
      | None -> false)
     && contains (String.lowercase_ascii request)
          "x-builder-test: preserved")

let () =
  let proxy = spawn_proxy_listener () in
  let request_url = "http://route-aware-proxy.test/proxy-check?pac=exact" in
  prime request_url
    (Live.System_proxy
       (Printf.sprintf "http://127.0.0.1:%d" proxy.l_port));
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let execution = execute_pool pool (draft_get request_url) in
  let proxy_request = only_request proxy in
  check "route_aware_pool_uses_respect_system_proxy_route_for_exact_url"
    (status_of execution = Some 200
     && first_line proxy_request
        = "GET http://route-aware-proxy.test/proxy-check?pac=exact \
           HTTP/1.1")

let () =
  let proxy = spawn_proxy_listener () in
  let redirected_url =
    "http://redirect-target.test/final?token=redirect-target-secret-value"
  in
  let redirect = spawn_redirect_listener redirected_url in
  let initial_url =
    Printf.sprintf "http://127.0.0.1:%d/start" redirect.l_port
  in
  prime initial_url Live.System_direct;
  prime redirected_url
    (Live.System_proxy
       (Printf.sprintf "http://127.0.0.1:%d" proxy.l_port));
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let log_buffer = ref "log capture sentinel\n" in
  let execution =
    execute_pool ~log_buffer pool (draft_get initial_url)
  in
  ignore (only_request redirect);
  ignore (only_request proxy);
  let logs = !log_buffer in
  let lowered = String.lowercase_ascii logs in
  check "route_aware_pool_logs_only_the_final_redirect_outcome"
    (status_of execution = Some 200
     && contains logs "log capture sentinel"
     && contains logs initial_url
     && count_occurrences logs "Request completed" = 1
     && not (contains lowered "redirect-target-secret-value")
     && not (contains lowered (String.lowercase_ascii redirected_url))
     && not (contains lowered "location"))

let () =
  check "parses_pac_proxy_tokens"
    (Live.parse_proxy_list "PROXY proxy.internal:8080; DIRECT"
       ~target_scheme:"https"
     = Live.Parsed_proxy "http://proxy.internal:8080"
     && Live.parse_proxy_list "HTTPS proxy.internal:8443"
          ~target_scheme:"https"
        = Live.Parsed_proxy "https://proxy.internal:8443"
     && Live.parse_proxy_list "SOCKS5 proxy.internal:1080; PROXY \
                               other.internal:8080"
          ~target_scheme:"https"
        = Live.Parsed_proxy "http://other.internal:8080"
     && Live.parse_proxy_list "" ~target_scheme:"https"
        = Live.Parsed_unavailable)

let () =
  let request_url = "https://unavailable-cache.test/oauth/token" in
  let decision =
    Live.System_unavailable Live.Proxy_resolution_unavailable
  in
  let cache_key =
    Live.system_proxy_cache_key ~sha256_hex:State.sha256_hex request_url
  in
  let now = 1000.0 in
  let cache =
    Live.cached_decision_insert [] ~key:cache_key ~decision ~now
  in
  let hit, _ = Live.cached_decision_lookup cache ~key:cache_key ~now in
  let expired, cache_after =
    Live.cached_decision_lookup cache ~key:cache_key ~now:(now +. 5.0)
  in
  check "unavailable_system_proxy_decision_is_cached"
    (hit = Some decision && expired = None && cache_after = [])

let () =
  let cache = Live.system_proxy_cache_new () in
  let request_url = "https://single-flight.test/models" in
  let origin =
    match Live.request_origin_parse request_url with
    | Some origin -> origin
    | None -> failwith "valid request URL"
  in
  let started = ref false in
  let release = ref false in
  let resolver_calls = ref 0 in
  let worker_result = ref None in
  let worker =
    Thread.create
      (fun () ->
        worker_result :=
          Some
            (Live.resolve_system_proxy_with_cache
               ~sha256_hex:State.sha256_hex cache request_url origin
               (fun _ _ ->
                 incr resolver_calls;
                 started := true;
                 while not !release do
                   Thread.delay 0.005
                 done;
                 Live.System_direct)))
      ()
  in
  while not !started do
    Thread.delay 0.005
  done;
  let try_lock_blocked =
    not (Live.system_proxy_cache_try_lock_probe cache)
  in
  release := true;
  Thread.join worker;
  let worker_decision = !worker_result in
  let cached =
    Live.resolve_system_proxy_with_cache ~sha256_hex:State.sha256_hex
      cache request_url origin (fun _ _ ->
        failwith "cached waiter should not resolve the platform proxy again")
  in
  check "system_proxy_resolution_is_single_flight"
    (try_lock_blocked && worker_decision = Some Live.System_direct
     && cached = Live.System_direct && !resolver_calls = 1)

let () =
  let now = 1000.0 in
  let cache = ref [] in
  for index = 0 to Live.system_proxy_cache_max_entries do
    cache :=
      Live.cached_decision_insert !cache
        ~key:(Printf.sprintf "https://bounded-cache.test/%d" index)
        ~decision:Live.System_direct ~now
  done;
  let bounded = List.length !cache in
  let refreshed =
    Live.cached_decision_insert !cache
      ~key:"https://bounded-cache.test/1" ~decision:Live.System_direct
      ~now
  in
  check "system_proxy_cache_is_bounded"
    (bounded = Live.system_proxy_cache_max_entries
     && List.length refreshed = Live.system_proxy_cache_max_entries
     && List.mem_assoc "https://bounded-cache.test/1" refreshed)

let () =
  check "parses_static_winhttp_proxy_entries_for_target_scheme"
    (Live.parse_proxy_list "http=web-proxy:8080;https=secure-proxy:8443"
       ~target_scheme:"https"
     = Live.Parsed_proxy "http://secure-proxy:8443"
     && Live.parse_proxy_list
          "http=web-proxy:8080 https=secure-proxy:8443"
          ~target_scheme:"https"
        = Live.Parsed_proxy "http://secure-proxy:8443"
     && Live.parse_proxy_list "http=web-proxy:8080"
          ~target_scheme:"https"
        = Live.Parsed_unavailable
     && Live.parse_proxy_list "proxy.internal:8080"
          ~target_scheme:"https"
        = Live.Parsed_proxy "http://proxy.internal:8080"
     && Live.parse_proxy_list "HTTPS=secure-proxy:8443"
          ~target_scheme:"https"
        = Live.Parsed_proxy "http://secure-proxy:8443"
     && Live.parse_proxy_list "https=" ~target_scheme:"https"
        = Live.Parsed_unavailable)

let () =
  check "reports_direct_and_unsupported_proxy_tokens"
    (Live.parse_proxy_list "DIRECT; PROXY proxy.internal:8080"
       ~target_scheme:"https"
     = Live.Parsed_direct
     && Live.parse_proxy_list "DIRECT" ~target_scheme:"https"
        = Live.Parsed_direct
     && Live.parse_proxy_list "SOCKS proxy.internal:1080"
          ~target_scheme:"https"
        = Live.Parsed_unsupported_scheme
     && Live.parse_proxy_list "SOCKS5 proxy.internal:1080; DIRECT"
          ~target_scheme:"https"
        = Live.Parsed_direct)

let () =
  let origin =
    { Live.scheme = "https"; Live.host = "auth.openai.com";
      Live.port = 443 }
  in
  check "no_proxy_matches_exact_suffix_wildcard_and_port"
    (Live.no_proxy_matches_origin "auth.openai.com" origin
     && not (Live.no_proxy_matches_origin "openai.com" origin)
     && Live.no_proxy_matches_origin ".openai.com" origin
     && Live.no_proxy_matches_origin "*.openai.com" origin
     && Live.no_proxy_matches_origin "auth.openai.com:443" origin
     && not (Live.no_proxy_matches_origin "auth.openai.com:8443" origin)
     && Live.no_proxy_matches_origin "*" origin
     && Live.no_proxy_matches_origin "AUTH.OPENAI.COM" origin
     && Live.no_proxy_matches_origin "[[auth.openai.com]]" origin
     && Live.no_proxy_matches_origin "https://auth.openai.com" origin
     && not (Live.no_proxy_matches_origin "auth.openai.com:0x1bb" origin)
     && not
          (Live.no_proxy_matches_origin "*.openai.com"
             { origin with Live.host = "openai.com" }))

let () =
  let request_url =
    "https://auth.openai.com/oauth/token?access_token=cache-key-secret"
  in
  let cache_key =
    Live.system_proxy_cache_key ~sha256_hex:State.sha256_hex request_url
  in
  check "system_proxy_cache_key_preserves_url_specific_pac_decisions"
    (cache_key
     <> Live.system_proxy_cache_key ~sha256_hex:State.sha256_hex
          "https://auth.openai.com/oauth/revoke"
     && not (contains cache_key request_url)
     && cache_key
        = "d253572c54fe5ca9392abe9e20d7ae5a39b089c0551e17f8b1b23894ff3edac2")

(* ---------- outbound_proxy_redirect_coverage_tests (6) ---------- *)

let () =
  let initial_url = "http://transport-start.test/start" in
  let destination_url = "http://transport-final.test/final" in
  let destination =
    spawn_listener
      [ "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok";
        "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok" ]
  in
  let initial =
    spawn_listener
      [ Printf.sprintf
          "HTTP/1.1 307 Temporary Redirect\r\nLocation: %s\r\n\
           Content-Length: 0\r\nConnection: close\r\n\r\n"
          destination_url;
        Printf.sprintf
          "HTTP/1.1 307 Temporary Redirect\r\nLocation: %s\r\n\
           Content-Length: 0\r\nConnection: close\r\n\r\n"
          destination_url ]
  in
  prime initial_url
    (Live.System_proxy
       (Printf.sprintf "http://127.0.0.1:%d" initial.l_port));
  prime destination_url
    (Live.System_proxy
       (Printf.sprintf "http://127.0.0.1:%d" destination.l_port));
  let body = "{\"input\":\"redirected request\"}" in
  let draft =
    { (P.draft_from_request ~method_:"POST" ~url:initial_url
         ~headers:
           (headers_of [ ("content-type", "application/json") ])
         ~body:(Some body)) with
      P.rd_timeout_ms = Some 2000 }
  in
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let executed = execute_pool pool draft in
  let streamed = execute_pool pool draft in
  let initial_requests = !(initial.l_requests) in
  let destination_requests = !(destination.l_requests) in
  let body_of request =
    match String.index_opt request '\r' with
    | _ -> (
        let n = String.length request in
        let rec find i =
          if i + 4 > n then ""
          else if String.sub request i 4 = "\r\n\r\n" then
            String.sub request (i + 4) (n - i - 4)
          else find (i + 1)
        in
        find 0)
  in
  check "transport_resolves_routes_for_execute_and_stream_redirects"
    (executed.ex_final_body = "ok" && streamed.ex_final_body = "ok"
     && List.length initial_requests = 2
     && List.length destination_requests = 2
     && List.for_all
          (fun (initial_request, destination_request) ->
            first_line initial_request
            = "POST http://transport-start.test/start HTTP/1.1"
            && first_line destination_request
               = "POST http://transport-final.test/final HTTP/1.1"
            && body_of initial_request = body
            && body_of destination_request = body)
          (List.combine initial_requests destination_requests))

let () =
  let request_url = "http://transport-invalid-proxy.test/request" in
  prime request_url (Live.System_proxy "://invalid");
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let execution = execute_pool pool (draft_get request_url) in
  let classified =
    match execution.ex_result with
    | Error error -> (
        match P.transport_error_of_route_request_error error with
        | CB.Transport_build message ->
            contains message
              "Failed to configure outbound proxy selected for api"
        | _ -> false)
    | Ok _ -> false
  in
  check "transport_classifies_route_construction_failures_as_build_errors"
    classified

let () =
  let listener = spawn_listener [] in
  let closed_port = listener.l_port in
  Unix.close listener.l_fd;
  listeners := List.filter (fun l -> l.l_port <> closed_port) !listeners;
  let request_url =
    "http://transport-unavailable-proxy.test/request?token=url-secret"
  in
  prime request_url
    (Live.System_proxy (Printf.sprintf "http://127.0.0.1:%d" closed_port));
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let execution = execute_pool pool (draft_get request_url) in
  let classified =
    match execution.ex_result with
    | Error error -> (
        match P.transport_error_of_route_request_error error with
        | CB.Transport_connection message ->
            not (contains message "url-secret")
            && not (contains message request_url)
        | _ -> false)
    | Ok _ -> false
  in
  check "transport_classifies_connection_failures_without_request_urls"
    classified

let () =
  let destination = spawn_proxy_listener () in
  let destination_url =
    Printf.sprintf "http://127.0.0.1:%d/final" destination.l_port
  in
  let redirect = spawn_redirect_listener destination_url in
  let initial_url =
    Printf.sprintf "http://127.0.0.1:%d/start" redirect.l_port
  in
  prime initial_url Live.System_direct;
  prime destination_url Live.System_direct;
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let draft =
    { (P.draft_from_request ~method_:"GET" ~url:initial_url
         ~headers:
           (headers_of
              [ ("authorization", "Bearer origin-secret");
                ("cookie", "session=origin-secret");
                ("proxy-authorization", "Basic proxy-secret") ])
         ~body:None) with
      P.rd_timeout_ms = Some 2000 }
  in
  let execution = execute_pool pool draft in
  let initial_request = only_request redirect in
  let destination_request = only_request destination in
  check "route_aware_pool_strips_credentials_on_cross_origin_redirect"
    (execution.ex_final_url = destination_url
     && [ credential_headers initial_request;
          credential_headers destination_request ]
        = [ (true, true, true); (false, false, false) ])

let () =
  let proxy =
    spawn_listener
      [ "HTTP/1.1 302 Found\r\nLocation: /final\r\nContent-Length: 0\r\n\
         Connection: close\r\n\r\n";
        "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok" ]
  in
  let initial_url = "http://same-route.test/start" in
  let redirected_url = "http://same-route.test/final" in
  let route =
    Live.System_proxy (Printf.sprintf "http://127.0.0.1:%d" proxy.l_port)
  in
  prime initial_url route;
  prime redirected_url route;
  let pool = P.route_pool_new Live.Respect_system_proxy in
  let draft =
    { (P.draft_from_request ~method_:"GET" ~url:initial_url
         ~headers:
           (headers_of
              [ ("authorization", "Bearer origin-secret");
                ("cookie", "session=origin-secret");
                ("proxy-authorization", "Basic proxy-secret") ])
         ~body:None) with
      P.rd_timeout_ms = Some 2000 }
  in
  let execution = execute_pool pool draft in
  let requests = !(proxy.l_requests) in
  check "route_aware_pool_retains_credentials_for_same_origin_and_route"
    (execution.ex_final_url = redirected_url
     && List.map credential_headers requests
        = [ (true, true, true); (true, true, true) ]
     && (match requests with
         | [ _; second ] ->
             contains (String.lowercase_ascii second)
               "referer: http://same-route.test/start"
         | _ -> false))

let () =
  (* Upstream isolates this in a subprocess for the tracing
     subscriber; here the log buffer is per-execution. *)
  let log_buffer = ref "log capture sentinel\n" in
  let run ~request_logging ~secret =
    let failing = spawn_listener ~fail:true [] in
    let target_url =
      Printf.sprintf "http://127.0.0.1:%d/final?token=%s" failing.l_port
        secret
    in
    let redirect = spawn_redirect_listener target_url in
    let initial_url =
      Printf.sprintf "http://127.0.0.1:%d/start" redirect.l_port
    in
    prime initial_url Live.System_direct;
    prime target_url Live.System_direct;
    let pool = P.route_pool_new Live.Respect_system_proxy in
    let execution =
      execute_pool ~log_buffer ~request_logging pool
        (draft_get initial_url)
    in
    ignore (only_request redirect);
    ignore (only_request failing);
    (initial_url, target_url, execution)
  in
  let enabled_initial, enabled_target, enabled =
    run ~request_logging:true ~secret:"enabled-target-secret"
  in
  let disabled_initial, disabled_target, disabled =
    run ~request_logging:false ~secret:"disabled-target-secret"
  in
  let is_request_error execution =
    match execution.ex_result with
    | Error (P.Rr_request _) -> true
    | _ -> false
  in
  let logs = !log_buffer in
  check "route_aware_pool_sanitizes_redirected_failure_logs"
    (is_request_error enabled && is_request_error disabled
     && contains logs "log capture sentinel"
     && contains logs enabled_initial
     && not (contains logs disabled_initial)
     && count_occurrences logs "Request failed" = 1
     && contains logs "is_timeout" && contains logs "is_connect"
     && not (contains logs "enabled-target-secret")
     && not (contains logs "disabled-target-secret")
     && not (contains logs enabled_target)
     && not (contains logs disabled_target)
     && not (contains logs "error="))

(* ---------- outbound_proxy/windows_tests (1) ---------- *)

let () =
  (* windows-cfg upstream; bypass matching is pure semantics
     over the injected origin, WinHTTP observation is blocked. *)
  let local_origin =
    { Live.scheme = "https"; Live.host = "intranet"; Live.port = 443 }
  in
  let corp_origin =
    { Live.scheme = "https"; Live.host = "service.corp"; Live.port = 443 }
  in
  check "proxy_bypass_matches_whitespace_separated_winhttp_entries"
    (Body.proxy_bypass_matches_origin "<local> *.corp" local_origin
     && Body.proxy_bypass_matches_origin "<local> *.corp" corp_origin
     && not
          (Body.proxy_bypass_matches_origin "<local>"
             { local_origin with Live.host = "example.com" })
     && Body.proxy_bypass_matches_origin "<LOCAL>;*.corp" local_origin
     && not
          (Body.proxy_bypass_matches_origin "*.corp"
             { corp_origin with Live.host = "corp" }))

let registry =
  [ "macos_reuse_requires_a_known_proxy_route";
    "cloned_factories_share_chatgpt_cookie_stores_without_changing_value_equality";
    "websocket_route_uses_http_equivalent_for_system_resolution";
    "reqwest_default_route_preserves_transport_proxy_behavior";
    "macos_proxy_configuration_rejects_invalid_destination";
    "proxy_env_value_matches_reqwest_casing_precedence";
    "environment_fallback_reads_injected_proxy_environment";
    "unavailable_system_route_resolves_environment_or_direct_explicitly";
    "unavailable_system_route_preserves_wss_http_proxy_fallback";
    "async_resolution_uses_cached_route_before_global_permit";
    "async_resolution_yields_while_cache_is_locked";
    "enabled_environment_proxy_routes_request_through_proxy";
    "route_aware_builder_preserves_default_headers";
    "route_aware_pool_uses_respect_system_proxy_route_for_exact_url";
    "route_aware_pool_logs_only_the_final_redirect_outcome";
    "parses_pac_proxy_tokens";
    "unavailable_system_proxy_decision_is_cached";
    "system_proxy_resolution_is_single_flight";
    "system_proxy_cache_is_bounded";
    "parses_static_winhttp_proxy_entries_for_target_scheme";
    "reports_direct_and_unsupported_proxy_tokens";
    "no_proxy_matches_exact_suffix_wildcard_and_port";
    "system_proxy_cache_key_preserves_url_specific_pac_decisions";
    "transport_resolves_routes_for_execute_and_stream_redirects";
    "transport_classifies_route_construction_failures_as_build_errors";
    "transport_classifies_connection_failures_without_request_urls";
    "route_aware_pool_strips_credentials_on_cross_origin_redirect";
    "route_aware_pool_retains_credentials_for_same_origin_and_route";
    "route_aware_pool_sanitizes_redirected_failure_logs";
    "proxy_bypass_matches_whitespace_separated_winhttp_entries" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d outbound-proxy unit cases registered; %d checks executed, %d \
     failures (blocked sub-arms: CFNetwork/WinHTTP host observation, \
     tokio permit identity, reqwest wire oracle)\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
