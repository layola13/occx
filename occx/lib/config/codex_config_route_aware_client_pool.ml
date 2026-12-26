(* Split from codex_config_execution_backend.ml (5790 lines) to satisfy the
   <=2000-line source-file rule; code moved verbatim, semantics
   unchanged.  Upstream sources for the whole exec body are noted
   in the codex_config_execution_backend.ml facade header; this part covers:
   http-client/src/{route_aware_client_pool,
   route_aware_client_pool/execution}.rs plus the socket/TLS
   bodies they drive (Happy-Eyeballs scheduling, HTTP/1.1 wire,
   TLS record layer + handshake grammar; sqrequest/sq_tls.ml
   and sqrequest.ml shapes carried, see facade header).
   Parts form an include chain in original order, so every name
   stays in scope unqualified exactly as in the single file, and
   the facade re-exports the last part. *)

include Codex_config_http_client_surface

(* ---------- route-aware pool本体 ---------- *)

type custom_ca_fallback =
  | Ca_legacy_direct
  | Ca_disabled
  | Ca_legacy_transport_default

type selected_tls_backend = Tls_transport_default | Tls_rustls_fallback

type proxy_routing = Routing_direct | Routing_transport_default

let max_cached_routes = 16

type pool_error =
  | Pool_resolve of string
  | Pool_build of string
  | Pool_build_task of string

let pool_error_display = function
  | Pool_resolve e -> "failed to resolve the outbound proxy route: " ^ e
  | Pool_build e -> e
  | Pool_build_task e -> "HTTP transport construction task failed: " ^ e

(* The reqwest error behind RouteAwareRequestError::Request:
   Display embeds the request URL until without_url strips
   it; is_connect/is_timeout/status are the classification
   facts the transport mapping and failure log consume. *)
type route_http_error = {
  rhe_message : string;
  rhe_status : int option;
  rhe_is_connect : bool;
  rhe_is_timeout : bool;
  rhe_url : string option;
}

type route_request_error =
  | Rr_policy of network_policy_denied
  | Rr_request of route_http_error
  | Rr_route of pool_error
  | Rr_build of string
  | Rr_unsupported_redirect_scheme of string
  | Rr_too_many_redirects
  | Rr_timeout

let route_request_error_display = function
  | Rr_policy denied -> network_policy_denied_display denied
  | Rr_request error -> error.rhe_message
  | Rr_route e -> pool_error_display e
  | Rr_build e -> "failed to build route-aware request: " ^ e
  | Rr_unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Rr_too_many_redirects -> "too many redirects"
  | Rr_timeout -> "route-aware request timed out"

let route_request_error_status = function
  | Rr_request error -> error.rhe_status
  | _ -> None

let route_request_error_is_timeout = function
  | Rr_request error -> error.rhe_is_timeout
  | Rr_timeout -> true
  | _ -> false

let route_request_error_is_connect = function
  | Rr_request error -> error.rhe_is_connect
  | _ -> false

(* without_url: the request URL (and any secret it carries)
   leaves the error Display; classification facts stay. *)
let route_request_error_without_url = function
  | Rr_request error ->
      let message =
        match error.rhe_url with
        | None -> error.rhe_message
        | Some url ->
            let marker = " for url (" ^ url ^ ")" in
            let rec strip i =
              if i + String.length marker <= String.length error.rhe_message
              then
                if String.sub error.rhe_message i (String.length marker)
                   = marker
                then
                  String.sub error.rhe_message 0 i
                  ^ String.sub error.rhe_message
                      (i + String.length marker)
                      (String.length error.rhe_message - i
                       - String.length marker)
                else strip (i + 1)
              else error.rhe_message
            in
            strip 0
      in
      Rr_request { error with rhe_message = message; rhe_url = None }
  | other -> other

(* ReqwestTransport::map_route_aware_error: without_url first,
   then the variant mapping in the transport decisions body. *)
let transport_error_of_route_request_error error =
  Body.map_route_aware_error
    (match error with
     | Rr_policy denied ->
         Body.Ra_policy
           (match denied with
            | Denied_unavailable -> Body.I.Policy_unavailable
            | Denied_destination -> Body.I.Policy_destination
            | Denied_revoked -> Body.I.Policy_revoked
            | Denied_unsupported_transport ->
                Body.I.Policy_unsupported_transport)
     | Rr_request http_error ->
         Body.Ra_request
           { Body.he_policy = None;
             Body.he_is_connect = http_error.rhe_is_connect;
             Body.he_is_timeout = http_error.rhe_is_timeout;
             Body.he_display = http_error.rhe_message;
             Body.he_url = http_error.rhe_url }
     | Rr_timeout -> Body.Ra_timeout
     | Rr_route pool_error -> Body.Ra_route (pool_error_display pool_error)
     | Rr_build message -> Body.Ra_build message
     | Rr_unsupported_redirect_scheme scheme ->
         Body.Ra_unsupported_redirect_scheme scheme
     | Rr_too_many_redirects -> Body.Ra_too_many_redirects)

(* failure_class: timeout first, then 407 status, then the
   source chain (rustls/native-tls marker, tunnel-auth string),
   then build-error classes.  [chain] is the transcribed source
   chain: marker strings the downcast walk would see. *)
let route_failure_class ~is_timeout ~chain error =
  if is_timeout then Some Live.Connect_timeout
  else if route_request_error_status error = Some 407 then
    Some Live.Proxy_authentication_required
  else if
    List.exists
      (fun marker -> marker = "rustls::Error" || marker = "native_tls::Error")
      chain
  then Some Live.Tls_error
  else if
    List.exists
      (fun marker -> marker = "tunnel error: proxy authorization required")
      chain
  then Some Live.Proxy_authentication_required
  else
    match error with
    | Rr_route (Pool_build message)
      when contains_sub message "custom CA"
           || contains_sub message "explicit TLS" ->
        Some Live.Tls_error
    | Rr_route (Pool_build message)
      when contains_sub message "invalid proxy" ->
        Some Live.Invalid_proxy_config
    | Rr_route (Pool_resolve _) -> Some Live.Proxy_resolution_unavailable
    | _ -> None

type pool_client = { pc_id : int; pc_route : Live.outbound_proxy_route }

type route_pool = {
  rp_policy : Live.outbound_proxy_policy;
  rp_custom_ca_fallback : custom_ca_fallback;
  rp_direct_proxy : bool;
  rp_follows_redirects : bool;
  rp_network_policy_managed : bool;
  rp_protects_sensitive : bool;
  rp_tls_fallback_enabled : bool;
  rp_unix_socket : string option;
  rp_default_headers : header_map;
  rp_request_logging : bool;
  mutable rp_clients : (Live.outbound_proxy_route * pool_client) list;
  mutable rp_socket_identity : (int * int * int * int) option;
  mutable rp_next_client_id : int;
  mutable rp_rustls_routes : Live.outbound_proxy_route list;
  mutable rp_rustls_origins : (string * Live.outbound_proxy_route) list;
  rp_redirect_observed : bool ref option;
}

let route_pool_new policy =
  { rp_policy = policy; rp_custom_ca_fallback = Ca_disabled;
    rp_direct_proxy = false; rp_follows_redirects = true;
    rp_network_policy_managed = false; rp_protects_sensitive = false;
    rp_tls_fallback_enabled = false; rp_unix_socket = None;
    rp_default_headers = hm_empty; rp_request_logging = true;
    rp_clients = [];
    rp_socket_identity = None; rp_next_client_id = 1; rp_rustls_routes = [];
    rp_rustls_origins = []; rp_redirect_observed = None }

let pool_with_outbound_proxy_policy pool policy = { pool with rp_policy = policy }
let pool_with_direct_proxy pool = { pool with rp_direct_proxy = true }

let pool_with_legacy_custom_ca_fallback pool =
  { pool with rp_custom_ca_fallback = Ca_legacy_transport_default }

let pool_with_legacy_direct pool =
  { pool with rp_custom_ca_fallback = Ca_legacy_direct }

let pool_with_tls_backend_fallback pool =
  { pool with rp_tls_fallback_enabled = true }

let pool_with_default_headers pool headers =
  { pool with rp_default_headers = headers }

(* new_without_request_logging: routing is unchanged, only
   the request/response diagnostics are suppressed. *)
let pool_without_request_logging pool =
  { pool with rp_request_logging = false }

let pool_without_redirects pool = { pool with rp_follows_redirects = false }

(* with_redirect_tracking: the flag is set as soon as a
   redirect response will be followed, before the scheme /
   count / same-origin gates and before any proxy retry of
   the next hop (execution.rs). *)
let pool_with_redirect_tracking pool observed =
  { pool with rp_redirect_observed = Some observed }

let pool_for_unix_socket pool path =
  { pool with
    rp_direct_proxy = true; rp_follows_redirects = false;
    rp_unix_socket = Some path }

(* follows_redirects_manually: builder follows redirects AND
   (system-proxy policy OR managed network policy OR sensitive
   header protection OR rustls fallback cache present). *)
let pool_follows_redirects_manually pool =
  pool.rp_follows_redirects
  && (pool.rp_policy = Live.Respect_system_proxy
      || pool.rp_network_policy_managed || pool.rp_protects_sensitive
      || pool.rp_tls_fallback_enabled)

(* client_builder_for_route / rustls_client_for_route redirect
   posture: manual following disables reqwest redirects on the
   per-route client. *)
let pool_client_redirects_enabled pool =
  pool.rp_follows_redirects && not (pool_follows_redirects_manually pool)

type build_decision =
  | Build_with_custom_ca_fallback of proxy_routing
  | Build_for_resolved_route

(* The (policy, custom_ca_fallback) match in
   client_for_url_with_resolver, verbatim arms. *)
let pool_build_decision pool =
  match (pool.rp_policy, pool.rp_custom_ca_fallback) with
  | _, Ca_legacy_direct -> Build_with_custom_ca_fallback Routing_direct
  | Live.Reqwest_default, Ca_legacy_transport_default ->
      Build_with_custom_ca_fallback Routing_transport_default
  | Live.Reqwest_default, Ca_disabled
  | Live.Respect_system_proxy, Ca_disabled
  | Live.Respect_system_proxy, Ca_legacy_transport_default ->
      Build_for_resolved_route

let pool_route_is_direct pool =
  pool.rp_direct_proxy || pool.rp_custom_ca_fallback = Ca_legacy_direct

(* Unix-socket identity check: a replaced listener (dev/ino/
   ctime/ctime_nsec change, or metadata gone) clears the whole
   client cache; identity is recorded either way. *)
let pool_check_socket_identity pool identity =
  if pool.rp_unix_socket <> None then begin
    if identity = None || identity <> pool.rp_socket_identity then
      pool.rp_clients <- [];
    pool.rp_socket_identity <- identity
  end

(* RustlsClientCache::remember: https destinations only,
   keyed by (lowercased host, port_or_known_default,
   route) -- the origin text carries exactly that.  A
   duplicate remember is a no-op (the first route client
   is kept); a 17th destination evicts one existing
   destination (HashSet order upstream, oldest here) and
   drops its route client when no destination uses it. *)
let pool_remember_rustls pool url route =
  match parse_url_facts url with
  | Some facts when facts.uf_scheme = "https" && facts.uf_host <> None ->
      let destination = (url_origin facts, route) in
      if not (List.mem destination pool.rp_rustls_origins) then begin
        (if
           List.length pool.rp_rustls_origins
           >= Eff.max_cached_rustls_destinations
         then
           match pool.rp_rustls_origins with
           | (evicted_origin, evicted_route) :: rest ->
               pool.rp_rustls_origins <- rest;
               if
                 not
                   (List.exists
                      (fun (_origin, r) -> r = evicted_route)
                      rest)
               then
                 pool.rp_rustls_routes <-
                   List.filter
                     (fun r -> r <> evicted_route)
                     pool.rp_rustls_routes;
               ignore evicted_origin
           | [] -> ());
        if not (List.mem route pool.rp_rustls_routes) then
          pool.rp_rustls_routes <- pool.rp_rustls_routes @ [ route ];
        pool.rp_rustls_origins <- pool.rp_rustls_origins @ [ destination ]
      end
  | _ -> ()

let pool_requires_rustls pool url route =
  match parse_url_facts url with
  | Some facts when facts.uf_scheme = "https" ->
      List.mem (url_origin facts, route) pool.rp_rustls_origins
  | _ -> false

let pool_rustls_client_for_route pool route =
  List.mem route pool.rp_rustls_routes

(* client_for_url_with_resolver decision order over injected
   resolve/build facts:
   1. direct pools skip resolution entirely;
   2. unix-socket identity eviction;
   3. remembered rustls destination with a cached rustls client
      wins over the transport-default cache;
   4. cached route client;
   5. build (double-checked under the build lock upstream),
      evicting one arbitrary route at MAX_CACHED_ROUTES=16
      (HashMap iteration upstream; first-inserted here, the
      registered deterministic choice), then insert. *)
let pool_client_for_url pool ~url ~resolve_route ~socket_identity ~build =
  let route_result =
    if pool_route_is_direct pool then Ok Live.Direct
    else
      match resolve_route url with
      | Ok route -> Ok route
      | Error e -> Error (Pool_resolve e)
  in
  match route_result with
  | Error _ as e -> e
  | Ok route ->
      pool_check_socket_identity pool socket_identity;
      if
        pool.rp_tls_fallback_enabled && pool_requires_rustls pool url route
        && List.mem route pool.rp_rustls_routes
      then
        Ok
          ( route,
            { pc_id = 0; pc_route = route },
            Tls_rustls_fallback )
      else
        match List.assoc_opt route pool.rp_clients with
        | Some client -> Ok (route, client, Tls_transport_default)
        | None -> (
            match build (pool_build_decision pool) route with
            | Error e -> Error (Pool_build e)
            | Ok () ->
                let client =
                  { pc_id = pool.rp_next_client_id; pc_route = route }
                in
                pool.rp_next_client_id <- pool.rp_next_client_id + 1;
                if List.length pool.rp_clients >= max_cached_routes then
                  pool.rp_clients <-
                    (match pool.rp_clients with
                     | _ :: rest -> rest
                     | [] -> []);
                pool.rp_clients <- pool.rp_clients @ [ (route, client) ];
                Ok (route, client, Tls_transport_default))

(* ---------- execution loop本体 (execution.rs) ---------- *)

type hop_error_fact = {
  hf_is_timeout : bool;
  hf_is_connect : bool;
  hf_status : int option;
}

(* The chain is the error source chain: (Display,
   raw_os_error) per source, as the downcast walk sees. *)
type hop_outcome =
  | Hop_response of int * header_map (* status, headers *)
  | Hop_error of
      route_request_error * (string * int option) list * hop_error_fact
  | Hop_connect_error of
      route_request_error * (string * int option) list * hop_error_fact

(* Request diagnostics (client.rs TransportClient): in manual
   redirect mode only the final outcome is logged, against
   the initial method/URL -- a redirect hop logs nothing, and
   a failure logs the summary form (status/is_timeout/
   is_connect, never the error Display, which would carry
   the redirect target).  In transport-default mode each
   execute logs its own outcome, failures with the full
   error.  Logging disabled suppresses all of it. *)
type request_log_event =
  | Log_completed of {
      method_ : string;
      url : string;
      status : int;
      headers : header_map;
      version : string;
    }
  | Log_failed_summary of {
      method_ : string;
      url : string;
      status : int option;
      is_timeout : bool;
      is_connect : bool;
    }
  | Log_failed of {
      method_ : string;
      url : string;
      status : int option;
      error : string;
    }

let request_log_event_to_string = function
  | Log_completed { method_; url; status; headers; version } ->
      let headers_text =
        headers
        |> List.map (fun e ->
               Printf.sprintf "%s: %s" e.he_name e.he_value.hv_bytes)
        |> String.concat ", "
      in
      Printf.sprintf
        "method=%s url=%s status=%d headers={%s} version=%s Request \
         completed"
        method_ url status headers_text version
  | Log_failed_summary { method_; url; status; is_timeout; is_connect } ->
      Printf.sprintf
        "method=%s url=%s status=%s is_timeout=%b is_connect=%b Request \
         failed"
        method_ url
        (match status with
         | Some status -> string_of_int status
         | None -> "None")
        is_timeout is_connect
  | Log_failed { method_; url; status; error } ->
      Printf.sprintf "method=%s url=%s status=%s error=%s Request failed"
        method_ url
        (match status with
         | Some status -> string_of_int status
         | None -> "None")
        error

type execution_step =
  | Exec_send of built_request * Live.outbound_proxy_route * selected_tls_backend
  | Exec_retry_windows_proxy of built_request
  | Exec_retry_rustls of built_request
  | Exec_redirect of built_request
  | Exec_done of int * header_map
  | Exec_failed of route_request_error

(* set_remaining_timeout: an expired/zero remaining budget is
   RouteAwareRequestError::Timeout before the hop runs. *)
let set_remaining_timeout ~now_ms ~deadline_ms request =
  match deadline_ms with
  | None -> Ok request
  | Some deadline ->
      let remaining = deadline - now_ms in
      if remaining <= 0 then Error Rr_timeout
      else Ok { request with br_timeout_ms = Some remaining }

(* One execution, as a state machine over injected hop outcomes.
   Order transcribed from send_authorized:
   outer permit acquire (send_with_resolver) -> per hop: permit
   acquire, route+client select, draft build once + default
   headers, unix-socket proxy-authorization removal, route-change
   proxy-authorization removal, remaining timeout, private-body
   wrap on hop 0 only, send; on error: Windows connect-407 retry
   first, else rustls retry; on redirect (manual mode): build
   next request, then scheme gate, redirect-count gate,
   same-origin gate, sensitive-header strip, referer insert.
   [send] performs one hop; [resolve_route]/[build] feed the
   pool; [windows]/[rustls_retry] perform the retry sends and
   return their outcome. *)
let pool_execute pool ~policy ~draft ~now_ms ~resolve_route ~socket_identity
    ~build ~send ~windows_retry ~rustls_retry ~redirect_next
    ?(log = fun _event -> ()) () =
  let manual = pool_follows_redirects_manually pool in
  let emit event = if pool.rp_request_logging then log event in
  (* The deadline is a clock, not a snapshot: route
     selection, queued client construction and every
     redirect hop spend from the same budget
     (timeout_at(deadline, hop) upstream), and the permit
     wraps the whole hop, so revocation during route
     selection cancels before a socket opens. *)
  let deadline_ms =
    Option.map (fun t -> now_ms () + t) draft.rd_timeout_ms
  in
  let deadline_exceeded () =
    match deadline_ms with
    | Some deadline -> now_ms () >= deadline
    | None -> false
  in
  match parse_url_facts draft.rd_url with
  | None -> Error (Rr_build ("invalid URL: " ^ draft.rd_url))
  | Some initial_url -> (
      match policy_acquire policy draft.rd_url initial_url with
      | Error denied -> Error (Rr_policy denied)
      | Ok _outer_permit ->
          let rec loop request_opt draft_headers redirects previous_route =
            let current_url_text =
              match request_opt with
              | Some r -> r.br_url
              | None -> draft.rd_url
            in
            match parse_url_facts current_url_text with
            | None -> Error (Rr_build ("invalid URL: " ^ current_url_text))
            | Some current_url -> (
                match policy_acquire policy current_url_text current_url with
                | Error denied -> Error (Rr_policy denied)
                | Ok permit -> (
                    match
                      pool_client_for_url pool ~url:current_url_text
                        ~resolve_route ~socket_identity ~build
                    with
                    | Error e -> Error (Rr_route e)
                    | Ok (route, _client, backend) ->
                        if deadline_exceeded () then Error Rr_timeout
                        else if
                          (match permit_check permit with
                           | Error _ -> true
                           | Ok () -> false)
                        then
                          Error
                            (Rr_policy
                               (match permit_check permit with
                                | Error denied -> denied
                                | Ok () -> Denied_revoked))
                        else
                        let request, draft_headers =
                          match (request_opt, draft_headers) with
                          | _, Some headers ->
                              let built =
                                draft_build
                                  { draft with rd_headers = headers }
                              in
                              let built =
                                { built with
                                  br_headers =
                                    apply_default_headers built.br_headers
                                      pool.rp_default_headers }
                              in
                              (built, None)
                          | Some r, None -> (r, None)
                          | None, None -> (draft_build draft, None)
                        in
                        let request =
                          if pool.rp_unix_socket <> None then
                            { request with
                              br_headers =
                                hm_remove request.br_headers
                                  "proxy-authorization" }
                          else request
                        in
                        let request =
                          match previous_route with
                          | Some prev when prev <> route ->
                              { request with
                                br_headers =
                                  hm_remove request.br_headers
                                    "proxy-authorization" }
                          | _ -> request
                        in
                        (match
                           set_remaining_timeout ~now_ms:(now_ms ())
                             ~deadline_ms request
                         with
                         | Error _ as e -> e
                         | Ok request ->
                             let replay = request_try_clone request in
                             let private_body =
                               draft.rd_private_body && redirects = 0
                             in
                             let send_request =
                               if private_body then
                                 prevent_body_redirects request
                               else request
                             in
                             let outcome =
                               send send_request route backend manual
                             in
                             let outcome =
                               match outcome with
                               | Hop_connect_error (error, chain, _fact)
                                 when route_failure_class ~is_timeout:false
                                        ~chain:(List.map fst chain) error
                                      = Some
                                          Live.Proxy_authentication_required
                                      && (match route with
                                          | Live.Proxy _ -> true
                                          | _ -> false)
                                      && current_url.uf_scheme = "https" ->
                                   windows_retry replay route backend error
                               | Hop_error (Rr_request _ as error, chain, _)
                               | Hop_connect_error
                                   (Rr_request _ as error, chain, _) ->
                                   rustls_retry replay route backend error
                                     chain
                               | other -> other
                             in
                             (match
                                if deadline_exceeded () then
                                  Hop_error
                                    ( Rr_timeout, [],
                                      { hf_is_timeout = true;
                                        hf_is_connect = false;
                                        hf_status = None } )
                                else
                                  match permit_check permit with
                                  | Error denied ->
                                      Hop_error
                                        ( Rr_policy denied, [],
                                          { hf_is_timeout = false;
                                            hf_is_connect = false;
                                            hf_status = None } )
                                  | Ok () -> outcome
                              with
                              | Hop_error (error, _, fact)
                              | Hop_connect_error (error, _, fact) ->
                                  (match error with
                                   | Rr_request _ ->
                                       if manual then
                                         emit
                                           (Log_failed_summary
                                              { method_ = draft.rd_method;
                                                url = draft.rd_url;
                                                status = fact.hf_status;
                                                is_timeout =
                                                  fact.hf_is_timeout;
                                                is_connect =
                                                  fact.hf_is_connect })
                                       else
                                         emit
                                           (Log_failed
                                              { method_ =
                                                  request.br_method;
                                                url = request.br_url;
                                                status = fact.hf_status;
                                                error =
                                                  route_request_error_display
                                                    error })
                                   | _ -> ());
                                  Error error
                              | Hop_response (status, headers) ->
                                  let next =
                                    if manual && Body.is_redirect_status status
                                    then
                                      redirect_next status request headers
                                        (if private_body then None else replay)
                                    else None
                                  in
                                  (match next with
                                   | None ->
                                       emit
                                         (Log_completed
                                            { method_ =
                                                (if manual then
                                                   draft.rd_method
                                                 else request.br_method);
                                              url =
                                                (if manual then draft.rd_url
                                                 else request.br_url);
                                              status; headers;
                                              version = request.br_version });
                                       Ok (status, headers)
                                   | Some next_request -> (
                                       (match pool.rp_redirect_observed with
                                        | Some observed ->
                                            observed := true
                                        | None -> ());
                                       match
                                         parse_url_facts next_request.br_url
                                       with
                                       | None ->
                                           Error
                                             (Rr_build
                                                ("invalid URL: "
                                                 ^ next_request.br_url))
                                       | Some next_url ->
                                           if
                                             next_url.uf_scheme <> "http"
                                             && next_url.uf_scheme <> "https"
                                           then
                                             Error
                                               (Rr_unsupported_redirect_scheme
                                                  next_url.uf_scheme)
                                           else if
                                             redirects >= Body.max_redirects
                                           then Error Rr_too_many_redirects
                                           else if
                                             draft.rd_same_origin_redirects_only
                                             && url_origin current_url
                                                <> url_origin next_url
                                           then
                                             Error (Rr_policy Denied_destination)
                                           else
                                             let sensitive_names =
                                               List.filter_map
                                                 (fun e ->
                                                   if e.he_value.hv_sensitive
                                                   then Some e.he_name
                                                   else None)
                                                 next_request.br_headers
                                             in
                                             let stripped =
                                               if
                                                 url_origin current_url
                                                 = url_origin next_url
                                               then next_request.br_headers
                                               else
                                                 let h =
                                                   List.fold_left hm_remove
                                                     next_request.br_headers
                                                     Body.sensitive_redirect_headers
                                                 in
                                                 if pool.rp_protects_sensitive
                                                 then
                                                   List.fold_left hm_remove h
                                                     sensitive_names
                                                 else h
                                             in
                                             let to_body_fact u =
                                               { Body.uf_scheme = u.uf_scheme;
                                                 Body.uf_host =
                                                   Option.value u.uf_host
                                                     ~default:"";
                                                 Body.uf_port = u.uf_port;
                                                 Body.uf_username =
                                                   u.uf_username;
                                                 Body.uf_password =
                                                   u.uf_password;
                                                 Body.uf_path = u.uf_path;
                                                 Body.uf_query = u.uf_query;
                                                 Body.uf_fragment = None }
                                             in
                                             let with_referer =
                                               let h =
                                                 hm_remove stripped "referer"
                                               in
                                               match
                                                 Body.referer_value
                                                   (to_body_fact current_url)
                                                   (to_body_fact next_url)
                                               with
                                               | Some value -> (
                                                   match header_value value with
                                                   | Some v ->
                                                       hm_insert h "referer" v
                                                   | None -> h)
                                               | None -> h
                                             in
                                             let next_request =
                                               { next_request with
                                                 br_headers = with_referer }
                                             in
                                             loop (Some next_request)
                                               draft_headers (redirects + 1)
                                               (Some route)))))))
          in
          loop None (Some draft.rd_headers) 0 None)

(* redirect_url + redirect_request (route_aware_redirect.rs):
   the Location header joins against the response URL; a
   missing/unparseable Location means no redirect is followed
   and the redirect response itself is the final outcome.
   301/302 rewrite only POST (to GET, dropping the body and
   its content headers); 303 rewrites everything except HEAD;
   307/308 preserve method and body and require a replayable
   request.  The drop-body arm builds a fresh request from
   the current headers; the preserve arm reuses the replay
   request with only its URL replaced. *)
let redirect_url_join base location =
  if
    location = ""
    || String.exists (fun c -> c <= ' ' || c = '\x7f') location
  then None
  else if contains_sub location "://" then Some location
  else
    match parse_url_facts base with
    | None -> None
    | Some facts ->
        let origin = url_origin facts in
        if starts_with location "//" then
          Some (facts.uf_scheme ^ ":" ^ location)
        else if starts_with location "/" then Some (origin ^ location)
        else if starts_with location "?" then
          Some (origin ^ facts.uf_path ^ location)
        else if starts_with location "#" then
          Some
            (origin ^ facts.uf_path
            ^ (match facts.uf_query with
               | Some query -> "?" ^ query
               | None -> "")
            ^ location)
        else
          let directory =
            match String.rindex_opt facts.uf_path '/' with
            | Some i -> String.sub facts.uf_path 0 (i + 1)
            | None -> "/"
          in
          Some (origin ^ directory ^ location)

let redirect_next_request ~status ~request ~headers ~replay =
  match hm_text headers "location" with
  | None -> None
  | Some location -> (
      match redirect_url_join request.br_url location with
      | None -> None
      | Some next_url -> (
          match
            Body.redirect_request_decision ~status
              ~method_:request.br_method
          with
          | Body.Redirect_not_redirect -> None
          | Body.Redirect_follow { method_; drop_body; remove_headers } ->
              if drop_body then
                Some
                  { request with
                    br_method = method_; br_url = next_url;
                    br_headers =
                      List.fold_left hm_remove request.br_headers
                        remove_headers;
                    br_body = None }
              else
                Option.map
                  (fun replay_request ->
                    { replay_request with br_url = next_url })
                  replay))

(* retry_with_rustls gate order: cache present, replay present,
   https, not already rustls, should_retry marker, replay
   cloneable; remember only after a successful retry (and never
   for a Windows auth pipe destination). *)
let rustls_retry_gate pool ~backend ~url ~should_retry ~replay =
  if not pool.rp_tls_fallback_enabled then `Return_error
  else if replay = None then `Return_error
  else
    match parse_url_facts url with
    | Some facts when facts.uf_scheme = "https" ->
        if backend = Tls_rustls_fallback || not should_retry then
          `Return_error
        else `Retry
    | _ -> `Return_error

(* retry_with_rustls本体 (execution.rs): gate order is
   cache present (fallback enabled), replay present,
   https, not already the rustls backend,
   should_retry_with_rustls over the error source chain,
   replay cloneable.  Any gate failure returns the
   original error untouched; the retry's own outcome
   propagates, and the destination is remembered only
   after a successful retry response.  The chain is the
   source chain only -- the request URL (which may carry
   certificate markers in its path) never vetoes, so an
   empty chain falls back to the without_url Display. *)
let pool_rustls_retry_handler pool ~send replay route backend error chain =
  let original =
    Hop_error
      ( error, chain,
        { hf_is_timeout = route_request_error_is_timeout error;
          hf_is_connect = route_request_error_is_connect error;
          hf_status = route_request_error_status error } )
  in
  match replay with
  | None -> original
  | Some replay -> (
      let chain =
        if chain <> [] then chain
        else
          [ ( route_request_error_display
                (route_request_error_without_url error),
              None ) ]
      in
      if
        (not pool.rp_tls_fallback_enabled)
        || backend = Tls_rustls_fallback
        || not
             (Eff.should_retry_with_rustls
                ~is_connect:(route_request_error_is_connect error)
                ~is_timeout:(route_request_error_is_timeout error)
                chain)
      then original
      else
        match parse_url_facts replay.br_url with
        | Some facts when facts.uf_scheme = "https" -> (
            match request_try_clone replay with
            | None -> original
            | Some retry_request ->
                let outcome =
                  send retry_request route Tls_rustls_fallback
                    (pool_follows_redirects_manually pool)
                in
                (match outcome with
                 | Hop_response _ ->
                     pool_remember_rustls pool replay.br_url route
                 | Hop_error _ | Hop_connect_error _ -> ());
                outcome)
        | _ -> original)

(* retry_windows_proxy gate: proxy route, cloneable replay,
   https only; pipe timeout maps to Timeout, other pipe errors
   return the original error. *)
let windows_retry_gate ~route ~url ~replay =
  match route with
  | Live.Proxy _ -> (
      match (replay, parse_url_facts url) with
      | Some _, Some facts when facts.uf_scheme = "https" -> `Retry
      | _ -> `Return_error)
  | _ -> `Return_error

(* ---------- socket本体: Happy Eyeballs connect schedule ---------- *)

(* RFC 8305 as hyper/reqwest's connector drives it: DNS results
   interleaved IPv6-first, attempts staggered (250ms default,
   resolution delay 50ms before the first attempt when only one
   family has answered), first success wins and cancels the
   rest, all-fail aggregates the last error.  Pure schedule:
   given address facts and per-attempt outcomes with latencies,
   compute the attempt timeline and winner. *)
type address_family = Addr_ipv6 | Addr_ipv4

type resolved_address = { ra_text : string; ra_family : address_family }

let interleave_addresses addresses =
  let v6 = List.filter (fun a -> a.ra_family = Addr_ipv6) addresses in
  let v4 = List.filter (fun a -> a.ra_family = Addr_ipv4) addresses in
  let rec go a b =
    match (a, b) with
    | [], rest -> rest
    | rest, [] -> rest
    | x :: xs, y :: ys -> x :: y :: go xs ys
  in
  go v6 v4

type connect_attempt = {
  ca_address : resolved_address;
  ca_start_ms : int;
  ca_end_ms : int;
  ca_result : (unit, string) result;
}

type connect_outcome =
  | Connected of resolved_address * int (* winner, connect time ms *)
  | Connect_failed of string (* last error, hyper shape *)

let happy_eyeballs ~stagger_ms ~resolution_delay_ms addresses outcomes =
  let ordered = interleave_addresses addresses in
  let rec schedule index start acc =
    match ordered with
    | [] -> List.rev acc
    | _ when index >= List.length ordered -> List.rev acc
    | _ ->
        let address = List.nth ordered index in
        let latency, result =
          match List.assoc_opt address.ra_text outcomes with
          | Some pair -> pair
          | None -> (0, Error "no outcome fact")
        in
        let attempt =
          { ca_address = address; ca_start_ms = start;
            ca_end_ms = start + latency; ca_result = result }
        in
        (* next attempt starts at min(stagger, this failure) *)
        let next_start =
          match result with
          | Ok () -> start + stagger_ms
          | Error _ -> min (start + stagger_ms) (start + latency)
        in
        schedule (index + 1) next_start (attempt :: acc)
  in
  let attempts = schedule 0 resolution_delay_ms [] in
  let successes =
    List.filter (fun a -> a.ca_result = Ok ()) attempts
  in
  match successes with
  | [] ->
      let last_error =
        match List.rev attempts with
        | last :: _ -> (
            match last.ca_result with
            | Error e -> e
            | Ok () -> "connect failed")
        | [] -> "no addresses resolved"
      in
      (attempts, Connect_failed last_error)
  | first :: rest ->
      let winner =
        List.fold_left
          (fun best a -> if a.ca_end_ms < best.ca_end_ms then a else best)
          first rest
      in
      (attempts, Connected (winner.ca_address, winner.ca_end_ms))

let happy_eyeballs_defaults =
  (250 (* stagger ms *), 50 (* resolution delay ms *))

(* ---------- HTTP/1.1 wire本体 (hyper client) ---------- *)

(* Request serialization: origin-form for direct, absolute-form
   for plain-HTTP proxies, CONNECT authority-form for tunnels;
   Host first (hyper writes it from the URI), Content-Length
   from the known body, chunked when streaming/unknown. *)
type http_request_wire = {
  hw_method : string;
  hw_target : string;
  hw_headers : header_map;
  hw_body : string option;
  hw_chunked : bool;
}

let http_request_target ~via_proxy ~connect url =
  match (connect, via_proxy, url.uf_host) with
  | true, _, Some host ->
      host ^ ":" ^ string_of_int (Option.value (url_port_or_known_default url) ~default:443)
  | _, true, Some _ ->
      url.uf_scheme ^ "://" ^ url_origin url
      |> fun _ ->
      let origin = url_origin url in
      origin ^ url.uf_path
      ^ (match url.uf_query with Some q -> "?" ^ q | None -> "")
  | _ ->
      url.uf_path ^ (match url.uf_query with Some q -> "?" ^ q | None -> "")

let http_serialize_request wire =
  let buf = Buffer.create 512 in
  Buffer.add_string buf
    (wire.hw_method ^ " " ^ wire.hw_target ^ " HTTP/1.1\r\n");
  List.iter
    (fun e ->
      Buffer.add_string buf (e.he_name ^ ": " ^ e.he_value.hv_bytes ^ "\r\n"))
    wire.hw_headers;
  (match wire.hw_body with
   | Some body when not wire.hw_chunked ->
       if not (hm_contains wire.hw_headers "content-length") then
         Buffer.add_string buf
           ("content-length: " ^ string_of_int (String.length body)
            ^ "\r\n")
   | _ ->
       if wire.hw_chunked then
         Buffer.add_string buf "transfer-encoding: chunked\r\n");
  Buffer.add_string buf "\r\n";
  (match wire.hw_body with
   | Some body when wire.hw_chunked ->
       Buffer.add_string buf
         (Printf.sprintf "%x\r\n%s\r\n0\r\n\r\n" (String.length body) body)
   | Some body -> Buffer.add_string buf body
   | None -> ());
  Buffer.contents buf

type http_response_head = {
  hr_version : string;
  hr_status : int;
  hr_reason : string;
  hr_headers : header_map;
  hr_body_framing : [ `Length of int | `Chunked | `Until_close | `No_body ];
  hr_keep_alive : bool;
}

(* Response head parsing (hyper http1): status line, header
   continuation is rejected (obs-fold), duplicate Content-Length
   must agree, Transfer-Encoding chunked wins over
   Content-Length, 1xx/204/304 and HEAD responses have no body,
   Connection: close / HTTP/1.0 without keep-alive closes. *)
let http_parse_response_head ~request_method text =
  let lines = split_on_char '\n' text in
  let lines =
    List.map
      (fun l -> if ends_with l "\r" then String.sub l 0 (String.length l - 1) else l)
      lines
  in
  match lines with
  | [] -> Error "empty response"
  | status_line :: rest -> (
      let parts = split_on_char ' ' status_line in
      match parts with
      | version :: status_text :: reason_parts
        when starts_with version "HTTP/" -> (
          match int_of_string_opt status_text with
          | None -> Error ("invalid status code: " ^ status_text)
          | Some status ->
              let rec collect acc = function
                | [] -> Ok (List.rev acc)
                | "" :: _ -> Ok (List.rev acc)
                | line :: more ->
                    if line <> "" && (line.[0] = ' ' || line.[0] = '\t') then
                      Error "obsolete line folding rejected"
                    else
                      (match String.index_opt line ':' with
                       | None -> Error ("invalid header line: " ^ line)
                       | Some i ->
                           let name = trim (String.sub line 0 i) in
                           let value =
                             trim
                               (String.sub line (i + 1)
                                  (String.length line - i - 1))
                           in
                           (match header_value value with
                            | None -> Error ("invalid header value: " ^ name)
                            | Some v ->
                                collect
                                  ({ he_name = lower name; he_value = v }
                                   :: acc)
                                  more))
              in
              (match collect [] rest with
               | Error _ as e -> e
               | Ok headers ->
                   let lengths =
                     List.filter_map int_of_string_opt
                       (List.map (fun v -> trim v.hv_bytes)
                          (hm_get_all headers "content-length"))
                   in
                   let length_conflict =
                     match lengths with
                     | [] | [ _ ] -> false
                     | first :: others -> List.exists (fun n -> n <> first) others
                   in
                   if length_conflict then
                     Error "conflicting content-length headers"
                   else
                     let chunked =
                       List.exists
                         (fun v ->
                           contains_sub (lower v.hv_bytes) "chunked")
                         (hm_get_all headers "transfer-encoding")
                     in
                     let no_body =
                       request_method = "HEAD"
                       || (status >= 100 && status < 200)
                       || status = 204 || status = 304
                     in
                     let framing =
                       if no_body then `No_body
                       else if chunked then `Chunked
                       else
                         match lengths with
                         | n :: _ -> `Length n
                         | [] -> `Until_close
                     in
                     let connection =
                       match hm_text headers "connection" with
                       | Some v -> lower v
                       | None -> ""
                     in
                     let keep_alive =
                       if contains_sub connection "close" then false
                       else if version = "HTTP/1.0" then
                         contains_sub connection "keep-alive"
                       else true
                     in
                     Ok
                       { hr_version = version; hr_status = status;
                         hr_reason = String.concat " " reason_parts;
                         hr_headers = headers; hr_body_framing = framing;
                         hr_keep_alive = keep_alive && framing <> `Until_close }))
      | _ -> Error ("invalid status line: " ^ status_line))

(* Chunked body decoding: hex size (extensions ignored),
   trailers collected, final 0-chunk.  Carried decision shape
   from sqrequest dechunking, rewritten to hyper errors. *)
let http_decode_chunked text =
  let n = String.length text in
  let find_crlf from =
    let rec go i =
      if i + 1 >= n then None
      else if text.[i] = '\r' && text.[i + 1] = '\n' then Some i
      else go (i + 1)
    in
    go from
  in
  let buf = Buffer.create 1024 in
  let rec go pos trailers =
    match find_crlf pos with
    | None -> Error "truncated chunked response body"
    | Some eol ->
        let size_line = String.sub text pos (eol - pos) in
        let size_text =
          match String.index_opt size_line ';' with
          | Some i -> trim (String.sub size_line 0 i)
          | None -> trim size_line
        in
        (match int_of_string_opt ("0x" ^ size_text) with
         | None -> Error ("invalid chunk size: " ^ size_line)
         | Some 0 ->
             let rec collect_trailers pos acc =
               match find_crlf pos with
               | None -> Error "truncated chunk trailers"
               | Some eol ->
                   if eol = pos then Ok (Buffer.contents buf, List.rev acc)
                   else
                     let line = String.sub text pos (eol - pos) in
                     collect_trailers (eol + 2) (line :: acc)
             in
             collect_trailers (eol + 2) trailers
         | Some size ->
             let start = eol + 2 in
             if start + size + 2 > n then
               Error "truncated chunked response body"
             else begin
               Buffer.add_string buf (String.sub text start size);
               go (start + size + 2) trailers
             end)
  in
  go 0 []

(* 100-continue / interim responses: 1xx heads are consumed and
   parsing resumes at the next head (101 upgrades stop). *)
let http_is_interim status = status >= 100 && status < 200 && status <> 101

(* ---------- TLS本体: record layer + handshake grammar ---------- *)

(* Record layer (RFC 8446 §5): type(1) version(2) length(2),
   plaintext fragment <= 2^14, ciphertext <= 2^14+256.  Carried
   framing shape from sqrequest/sq_tls.ml record layer. *)
type tls_record = {
  tr_type : int;
  tr_version : int;
  tr_fragment : string;
}

let tls_record_encode record =
  let n = String.length record.tr_fragment in
  let buf = Buffer.create (5 + n) in
  Buffer.add_char buf (Char.chr record.tr_type);
  Buffer.add_char buf (Char.chr ((record.tr_version lsr 8) land 0xff));
  Buffer.add_char buf (Char.chr (record.tr_version land 0xff));
  Buffer.add_char buf (Char.chr ((n lsr 8) land 0xff));
  Buffer.add_char buf (Char.chr (n land 0xff));
  Buffer.add_string buf record.tr_fragment;
  Buffer.contents buf

let tls_record_decode text offset =
  let n = String.length text in
  if offset + 5 > n then Error "truncated TLS record header"
  else
    let typ = Char.code text.[offset] in
    let version =
      (Char.code text.[offset + 1] lsl 8) lor Char.code text.[offset + 2]
    in
    let length =
      (Char.code text.[offset + 3] lsl 8) lor Char.code text.[offset + 4]
    in
    let limit = if typ = 23 then 16640 else 16384 in
    if length > limit then Error "TLS record too large"
    else if offset + 5 + length > n then Error "truncated TLS record"
    else
      Ok
        ( { tr_type = typ; tr_version = version;
            tr_fragment = String.sub text (offset + 5) length },
          offset + 5 + length )

let tls_content_type_name = function
  | 20 -> "change_cipher_spec"
  | 21 -> "alert"
  | 22 -> "handshake"
  | 23 -> "application_data"
  | n -> "unknown(" ^ string_of_int n ^ ")"

let tls_alert_name level description =
  let level_name = if level = 2 then "fatal" else "warning" in
  let description_name =
    match description with
    | 0 -> "close_notify"
    | 10 -> "unexpected_message"
    | 20 -> "bad_record_mac"
    | 40 -> "handshake_failure"
    | 42 -> "bad_certificate"
    | 43 -> "unsupported_certificate"
    | 44 -> "certificate_revoked"
    | 45 -> "certificate_expired"
    | 46 -> "certificate_unknown"
    | 47 -> "illegal_parameter"
    | 48 -> "unknown_ca"
    | 49 -> "access_denied"
    | 50 -> "decode_error"
    | 51 -> "decrypt_error"
    | 70 -> "protocol_version"
    | 71 -> "insufficient_security"
    | 80 -> "internal_error"
    | 86 -> "inappropriate_fallback"
    | 90 -> "user_canceled"
    | 109 -> "missing_extension"
    | 110 -> "unsupported_extension"
    | 111 -> "certificate_unobtainable"
    | 112 -> "unrecognized_name"
    | 113 -> "bad_certificate_status_response"
    | 115 -> "bad_certificate_hash_value"
    | 116 -> "certificate_required"
    | 120 -> "no_application_protocol"
    | n -> "unknown(" ^ string_of_int n ^ ")"
  in
  level_name ^ " " ^ description_name

let u16 n =
  String.make 1 (Char.chr ((n lsr 8) land 0xff))
  ^ String.make 1 (Char.chr (n land 0xff))

let u24 n =
  String.make 1 (Char.chr ((n lsr 16) land 0xff)) ^ u16 n

let vec8 s = String.make 1 (Char.chr (String.length s)) ^ s
let vec16 s = u16 (String.length s) ^ s
let tls_ext typ data = u16 typ ^ vec16 data
let list16 items = vec16 (String.concat "" (List.map u16 items))

(* ClientHello builder (rustls shape): legacy version 0x0303,
   SNI omitted for IP literals (sqrequest carry), ALPN from the
   client config, supported_versions 1.3+1.2, key_share from
   injected shares, pre_shared_key LAST with binder truncation
   point returned for binder computation. *)
type client_hello_config = {
  ch_host : string;
  ch_alpn : string list;
  ch_ciphers : int list;
  ch_groups : int list;
  ch_sigalgs : int list;
  ch_shares : (int * string) list;
  ch_session_id : string;
  ch_random : string;
  ch_cookie : string option;
  ch_psk : (string * int * string) option; (* identity, obfuscated age, binder *)
  ch_ocsp : bool;
}

let tls_is_ip_literal host =
  String.length host > 0
  && (let ok = ref true in
      String.iter
        (fun c ->
          if not ((c >= '0' && c <= '9') || c = '.' || c = ':') then
            ok := false)
        host;
      !ok)

let build_client_hello config =
  let sni =
    if tls_is_ip_literal config.ch_host then ""
    else
      tls_ext 0 (vec16 (String.make 1 '\x00' ^ vec16 config.ch_host))
  in
  let alpn =
    if config.ch_alpn = [] then ""
    else
      tls_ext 16
        (vec16 (String.concat "" (List.map vec8 config.ch_alpn)))
  in
  let extensions =
    String.concat ""
      [ sni;
        tls_ext 23 "";
        tls_ext 65281 "\x00";
        tls_ext 10 (list16 config.ch_groups);
        tls_ext 11 (vec8 "\x00");
        tls_ext 35 "";
        alpn;
        (if config.ch_ocsp then tls_ext 5 "\x01\x00\x00\x00\x00" else "");
        tls_ext 13 (list16 config.ch_sigalgs);
        tls_ext 18 "";
        tls_ext 51
          (vec16
             (String.concat ""
                (List.map
                   (fun (group, public) -> u16 group ^ vec16 public)
                   config.ch_shares)));
        tls_ext 45 (vec8 "\x01");
        tls_ext 43 (vec8 (u16 772 ^ u16 771));
        (match config.ch_cookie with
         | None -> ""
         | Some data -> tls_ext 44 data) ]
  in
  let extensions, binders_len =
    match config.ch_psk with
    | None -> (extensions, 0)
    | Some (identity, age, binder) ->
        let identities =
          vec16
            (vec16 identity
             ^ String.make 1 (Char.chr ((age lsr 24) land 0xff))
             ^ String.make 1 (Char.chr ((age lsr 16) land 0xff))
             ^ u16 age)
        in
        let binders = vec16 (vec8 binder) in
        (extensions ^ tls_ext 41 (identities ^ binders), String.length binders)
  in
  let body =
    u16 771 ^ config.ch_random ^ vec8 config.ch_session_id
    ^ list16 config.ch_ciphers ^ vec8 "\x00" ^ vec16 extensions
  in
  let message = "\x01" ^ u24 (String.length body) ^ body in
  let truncated =
    String.sub message 0 (String.length message - binders_len)
  in
  (message, truncated)

(* ServerHello / HelloRetryRequest parse: random == HRR magic
   distinguishes retry; selected version/ALPN/key_share/group
   extracted from extensions. *)
let hrr_random_magic =
  "\xcf\x21\xad\x74\xe5\x9a\x61\x11\xbe\x1d\x8c\x02\x1e\x65\xb8\x91\
   \xc2\xa2\x11\x16\x7a\xbb\x8c\x5e\x07\x9e\x09\xe2\xc8\xa8\x33\x9c"

type server_hello = {
  sh_is_retry : bool;
  sh_cipher : int;
  sh_version : int option;
  sh_alpn : string option;
  sh_key_share_group : int option;
  sh_cookie : string option;
  sh_psk_selected : int option;
}

let parse_server_hello message =
  let n = String.length message in
  if n < 4 || message.[0] <> '\x02' then Error "not a ServerHello"
  else
    let body_len =
      (Char.code message.[1] lsl 16)
      lor (Char.code message.[2] lsl 8)
      lor Char.code message.[3]
    in
    if 4 + body_len > n then Error "truncated ServerHello"
    else
      let body = String.sub message 4 body_len in
      let bn = String.length body in
      if bn < 2 + 32 + 1 then Error "truncated ServerHello body"
      else
        let random = String.sub body 2 32 in
        let session_len = Char.code body.[34] in
        let pos = 35 + session_len in
        if pos + 3 > bn then Error "truncated ServerHello cipher"
        else
          let cipher =
            (Char.code body.[pos] lsl 8) lor Char.code body.[pos + 1]
          in
          let pos = pos + 3 in
          (* compression method byte skipped *)
          if pos + 2 > bn then
            Ok
              { sh_is_retry = random = hrr_random_magic; sh_cipher = cipher;
                sh_version = None; sh_alpn = None; sh_key_share_group = None;
                sh_cookie = None; sh_psk_selected = None }
          else
            let ext_len =
              (Char.code body.[pos] lsl 8) lor Char.code body.[pos + 1]
            in
            let rec parse_exts pos stop acc =
              if pos + 4 > stop then acc
              else
                let typ =
                  (Char.code body.[pos] lsl 8) lor Char.code body.[pos + 1]
                in
                let len =
                  (Char.code body.[pos + 2] lsl 8)
                  lor Char.code body.[pos + 3]
                in
                let data =
                  if pos + 4 + len <= bn then
                    String.sub body (pos + 4) len
                  else ""
                in
                parse_exts (pos + 4 + len) stop ((typ, data) :: acc)
            in
            let exts = parse_exts (pos + 2) (min bn (pos + 2 + ext_len)) [] in
            let find typ = List.assoc_opt typ exts in
            let version =
              match find 43 with
              | Some data when String.length data >= 2 ->
                  Some ((Char.code data.[0] lsl 8) lor Char.code data.[1])
              | _ -> None
            in
            let alpn =
              match find 16 with
              | Some data when String.length data >= 3 ->
                  let len = Char.code data.[2] in
                  if 3 + len <= String.length data then
                    Some (String.sub data 3 len)
                  else None
              | _ -> None
            in
            let key_share_group =
              match find 51 with
              | Some data when String.length data >= 2 ->
                  Some ((Char.code data.[0] lsl 8) lor Char.code data.[1])
              | _ -> None
            in
            let psk_selected =
              match find 41 with
              | Some data when String.length data >= 2 ->
                  Some ((Char.code data.[0] lsl 8) lor Char.code data.[1])
              | _ -> None
            in
            Ok
              { sh_is_retry = random = hrr_random_magic; sh_cipher = cipher;
                sh_version = version; sh_alpn = alpn;
                sh_key_share_group = key_share_group;
                sh_cookie = find 44; sh_psk_selected = psk_selected }

(* ALPN selection (server picks first of ITS list the client
   offered; rustls client validates the pick was offered). *)
let alpn_select ~server_preference ~client_offered =
  List.find_opt (fun proto -> List.mem proto client_offered) server_preference

let alpn_validate ~client_offered selected =
  match selected with
  | None -> Ok ()
  | Some proto ->
      if List.mem proto client_offered then Ok ()
      else Error "no_application_protocol"

(* Certificate decision chain over injected cert facts
   (webpki/rustls-webpki order): validity window, SAN match
   (wildcard one label, IP exact), EKU serverAuth, basic
   constraints + path length for issuers, unknown issuer.
   Signature verification itself is the crypto track's fact. *)
type cert_facts = {
  cf_subject : string;
  cf_issuer : string;
  cf_sans : string list;
  cf_not_before : int64;
  cf_not_after : int64;
  cf_is_ca : bool;
  cf_path_len : int option;
  cf_eku_server_auth : bool;
  cf_signature_valid : bool;
}

type cert_verdict =
  | Cert_ok
  | Cert_expired
  | Cert_not_yet_valid
  | Cert_name_mismatch
  | Cert_unknown_issuer
  | Cert_bad_signature
  | Cert_not_ca
  | Cert_path_len_exceeded
  | Cert_wrong_eku

let cert_verdict_alert = function
  | Cert_ok -> None
  | Cert_expired | Cert_not_yet_valid -> Some "certificate_expired"
  | Cert_name_mismatch -> Some "bad_certificate"
  | Cert_unknown_issuer -> Some "unknown_ca"
  | Cert_bad_signature -> Some "bad_certificate"
  | Cert_not_ca | Cert_path_len_exceeded -> Some "bad_certificate"
  | Cert_wrong_eku -> Some "unsupported_certificate"

let san_matches ~host san =
  let host = lower host and san = lower san in
  if starts_with san "*." then
    let suffix = String.sub san 1 (String.length san - 1) in
    ends_with host suffix
    && (let label =
          String.sub host 0 (String.length host - String.length suffix)
        in
        label <> "" && not (contains_sub label "."))
  else host = san

let verify_certificate_chain ~now ~host ~roots chain =
  match chain with
  | [] -> Cert_unknown_issuer
  | leaf :: issuers ->
      if now < leaf.cf_not_before then Cert_not_yet_valid
      else if now > leaf.cf_not_after then Cert_expired
      else if not leaf.cf_signature_valid then Cert_bad_signature
      else if not (List.exists (san_matches ~host) leaf.cf_sans) then
        Cert_name_mismatch
      else if not leaf.cf_eku_server_auth then Cert_wrong_eku
      else
        let rec walk depth = function
          | [] ->
              (* chain must terminate at a trusted root *)
              let top = List.nth chain (List.length chain - 1) in
              if List.mem top.cf_subject roots then Cert_ok
              else Cert_unknown_issuer
          | issuer :: rest ->
              if now < issuer.cf_not_before then Cert_not_yet_valid
              else if now > issuer.cf_not_after then Cert_expired
              else if not issuer.cf_signature_valid then Cert_bad_signature
              else if not issuer.cf_is_ca then Cert_not_ca
              else if
                (match issuer.cf_path_len with
                 | Some limit -> depth > limit
                 | None -> false)
              then Cert_path_len_exceeded
              else walk (depth + 1) rest
        in
        walk 0 issuers

(* Session resumption decision: ticket age within lifetime and
   clock skew tolerance, same SNI/ALPN binding, PSK offered
   only for TLS 1.3-capable configs. *)
let psk_resumption_decision ~ticket_age_ms ~lifetime_ms ~skew_ms
    ~same_host ~same_alpn =
  if not same_host then `Full_handshake "different host"
  else if not same_alpn then `Full_handshake "different ALPN"
  else if ticket_age_ms > lifetime_ms then `Full_handshake "ticket expired"
  else if ticket_age_ms < -skew_ms then `Full_handshake "ticket from future"
  else `Offer_psk

