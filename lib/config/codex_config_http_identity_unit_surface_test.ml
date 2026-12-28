(* Upstream unit-test assertion-semantics pins for the
   http-client identity/cookie/header/request slice whose
   bodies live in this partition (cfg-90/91/92/94 claim):
   chatgpt_cloudflare_cookies (12 fns), chatgpt_hosts (1),
   chatgpt_routing_affinity (1), openai_endpoints (2),
   header_map (2), request_builder (2) and retry_after (2):
   22 cases, a separate series beside the 640-case registry
   and the earlier unit series, same convention.  The rest
   of http-client (proxy/pool/transport/TLS/custom-CA) is
   not in this series and is not claimed here.
   Input -> output/state/error semantics only; no upstream
   test code is transcribed.

   Lion four-class split of the 22:
   - pure semantic (A): host/endpoint classification,
     cookie-name allowlist, request-id summary, retry
     advice parsing/countdown, draft header precedence;
   - mock IO (B): cookie jar / shared-store / affinity
     state transitions over injected time (no clock, no
     network; the jar is the production RFC 6265 body);
   - blocked (C): sub-arms only -- reqwest's own built
     request as oracle (the draft check pins the exact
     header/body/timeout/sensitivity reqwest produces),
     tokio paused-clock identity (deadline arithmetic is
     pinned over injected receipt time);
   - implementation detail (D): header-map iteration
     order (compared as a multiset, as upstream
     HeaderMap equality does), stamp/identity of the
     affinity capture.

   Negative probes ride inside the checks, fail-open
   first: session/account cookies never enter or leave
   the shared store (mixed headers keep only the
   allowlisted name), plain-http and non-ChatGPT URLs
   neither store nor receive cookies, suffix-trick hosts
   and userinfo/non-443/http OpenAI origins are never
   Supported, sensitive/unreadable request ids are
   omitted from both summary formats, duplicate/expired/
   wrong-path/wrong-domain routing pins are rejected
   whole, same-origin redirects on an unprotected
   transport are a build error, and oversized or
   malformed Retry-After advice is no advice at all. *)

module H = Codex_config.Codex_config_http_client_surface
module B = Codex_config.Codex_config_http_request_builder
module R = Codex_config.Codex_config_callback_boundaries
module C = Codex_config.Codex_config_cloud_bundle_delivery

let results : (string, bool) Hashtbl.t = Hashtbl.create 32

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let now = 1_700_000_000L

let url text =
  match H.parse_url_facts text with
  | Some u -> u
  | None -> failwith ("bad url " ^ text)

let hv ?(sensitive = false) text =
  match H.header_value ~sensitive text with
  | Some v -> v
  | None -> failwith ("bad header value " ^ text)

let sorted_cookies header =
  String.split_on_char ';' header
  |> List.map String.trim |> List.sort compare

(* ---------- chatgpt_cloudflare_cookies (12) ---------- *)

let () =
  (* Shared store: http set is visible to the wss factory
     read (sensitive), wss response set is visible to the
     http store read; ws and non-ChatGPT reads are None.
     The shared jar is process-global upstream; this check
     uses its own subdomain, as upstream does. *)
  let configured = [ ("configured=owner", false) ] in
  let https = url "https://http-websocket-cookies.chatgpt.com/api" in
  H.shared_chatgpt_cloudflare_jar :=
    H.cloudflare_store_set ~now !H.shared_chatgpt_cloudflare_jar https
      [ "__oailb=from-http; Path=/; Secure" ];
  let header =
    H.chatgpt_cookie_header ~now configured
      "wss://http-websocket-cookies.chatgpt.com/api"
  in
  let response_headers =
    H.hm_insert H.hm_empty "set-cookie"
      (hv "__oailb=from-wss; Path=/; Secure")
  in
  H.store_chatgpt_response_cookies ~now
    "wss://http-websocket-cookies.chatgpt.com/api" response_headers;
  check "http_and_websocket_cookies_share_the_factory_store"
    (header = Some ("__oailb=from-http; configured=owner", true)
     && H.chatgpt_cookie_store_cookies ~now
          !H.shared_chatgpt_cloudflare_jar configured https
        = Some ("__oailb=from-wss; configured=owner", false)
     && H.chatgpt_cookie_header ~now configured
          "ws://http-websocket-cookies.chatgpt.com/api"
        = None
     && H.chatgpt_cookie_header ~now configured
          "wss://api.openai.com/api"
        = None)

let () =
  let jar =
    H.cloudflare_store_set ~now []
      (url "https://cookies.chatgpt.com/a")
      [ "__cflb=current; Path=/a; Secure" ]
  in
  let configured =
    [ ("additional=true", true); ("another=enabled", false) ]
  in
  let first = url "https://cookies.chatgpt.com/a" in
  let second = url "https://cookies.chatgpt.com/b" in
  let jar =
    H.cloudflare_store_set ~now jar first
      [ "__cflb=; Max-Age=0; Path=/a; Secure" ]
  in
  check "additional_cookies_use_current_path_scoped_cloudflare_cookies"
    (H.chatgpt_cookie_store_cookies ~now
       (H.cloudflare_store_set ~now []
          (url "https://cookies.chatgpt.com/a")
          [ "__cflb=current; Path=/a; Secure" ])
       configured first
     = Some ("__cflb=current; additional=true; another=enabled", true)
     && H.chatgpt_cookie_store_cookies ~now
          (H.cloudflare_store_set ~now []
             (url "https://cookies.chatgpt.com/a")
             [ "__cflb=current; Path=/a; Secure" ])
          configured second
        = Some ("additional=true; another=enabled", true)
     && H.chatgpt_cookie_store_cookies ~now jar configured first
        = Some ("additional=true; another=enabled", true))

let () =
  let configured = [ ("additional=true", false) ] in
  check "additional_cookies_are_restricted_to_https_chatgpt_hosts"
    (H.chatgpt_cookie_store_cookies ~now [] configured
       (url "http://chatgpt.com/a")
     = None
     && H.chatgpt_cookie_store_cookies ~now [] configured
          (url "https://api.openai.com/a")
        = None
     && H.chatgpt_cookie_store_cookies ~now [] configured
          (url "https://chatgpt.com/a")
        = Some ("additional=true", false))

let () =
  let u = url "https://chatgpt.com/backend-api/codex/responses" in
  let jar =
    H.cloudflare_store_set ~now [] u
      [ "__cflb=west; Path=/; Secure; HttpOnly";
        "_cfuvid=visitor; Path=/; Secure; HttpOnly";
        "cf_clearance=clearance; Path=/; Secure; HttpOnly" ]
  in
  check "stores_and_returns_cloudflare_cookies_for_chatgpt_hosts"
    (match H.cloudflare_store_cookies ~now jar u with
     | Some header ->
         sorted_cookies header
         = [ "__cflb=west"; "_cfuvid=visitor"; "cf_clearance=clearance" ]
     | None -> false)

let () =
  let u = url "https://chatgpt.com/backend-api/codex/responses" in
  let jar =
    H.cloudflare_store_set ~now [] u
      [ "__oailb=route; Path=/backend-api; Max-Age=3600; Secure; \
         HttpOnly; SameSite=Lax" ]
  in
  let followup = url "https://chatgpt.com/backend-api/ps/mcp" in
  let jar =
    H.cloudflare_store_set ~now jar u
      [ "__oailb=; Path=/backend-api; Max-Age=0; Secure; HttpOnly; \
         SameSite=Lax" ]
  in
  let jar_before =
    H.cloudflare_store_set ~now [] u
      [ "__oailb=route; Path=/backend-api; Max-Age=3600; Secure; \
         HttpOnly; SameSite=Lax" ]
  in
  check "oailb_cookies_are_replayed_with_scope_and_expiration"
    (H.cloudflare_store_cookies ~now jar_before followup
     = Some "__oailb=route"
     && List.for_all
          (fun outside ->
            H.cloudflare_store_cookies ~now jar_before (url outside)
            = None)
          [ "https://chatgpt.com/";
            "https://other.chatgpt.com/backend-api/ps/mcp";
            "https://api.openai.com/backend-api/ps/mcp";
            "http://chatgpt.com/backend-api/ps/mcp" ]
     && H.cloudflare_store_cookies ~now jar followup = None)

let () =
  let u = url "https://api.openai.com/v1/responses" in
  let jar =
    H.cloudflare_store_set ~now [] u
      [ "_cfuvid=visitor; Path=/; Secure; HttpOnly" ]
  in
  check "ignores_non_chatgpt_cookies"
    (H.cloudflare_store_cookies ~now jar u = None)

let () =
  let u = url "https://chatgpt.com/backend-api/codex/responses" in
  let jar =
    H.cloudflare_store_set ~now [] u
      [ "__Secure-next-auth.session-token=secret; Path=/; Secure; \
         HttpOnly" ]
  in
  check "ignores_non_cloudflare_cookies_for_chatgpt_hosts"
    (H.cloudflare_store_cookies ~now jar u = None)

let () =
  let u = url "https://chatgpt.com/backend-api/codex/responses" in
  let jar =
    H.cloudflare_store_set ~now [] u
      [ "_cfuvid=visitor; Path=/; Secure; HttpOnly";
        "chatgpt_session=secret; Path=/; Secure; HttpOnly" ]
  in
  check "ignores_mixed_non_cloudflare_cookies_for_chatgpt_hosts"
    (H.cloudflare_store_cookies ~now jar u = Some "_cfuvid=visitor")

let () =
  let chatgpt = url "https://chatgpt.com/backend-api/codex/responses" in
  let jar =
    H.cloudflare_store_set ~now [] chatgpt
      [ "_cfuvid=visitor; Path=/; Secure; HttpOnly" ]
  in
  check "does_not_return_chatgpt_cloudflare_cookies_for_other_hosts"
    (H.cloudflare_store_cookies ~now jar
       (url "https://api.openai.com/v1/responses")
     = None)

let () =
  let http = url "http://chatgpt.com/backend-api/codex/responses" in
  let https = url "https://chatgpt.com/backend-api/codex/responses" in
  let jar =
    H.cloudflare_store_set ~now [] http
      [ "_cfuvid=visitor; Path=/; Secure; HttpOnly" ]
  in
  check "rejects_plain_http_chatgpt_cookie_urls"
    (H.cloudflare_store_cookies ~now jar http = None
     && H.cloudflare_store_cookies ~now jar https = None)

let () =
  check "only_allows_https_urls"
    (not
       (H.is_chatgpt_cookie_url
          (url "http://chatgpt.com/backend-api/codex/responses"))
     && not
          (H.is_chatgpt_cookie_url
             (url "wss://chatgpt.com/backend-api/codex/responses")))

let () =
  check "allows_only_known_cloudflare_cookie_names"
    (List.for_all H.is_allowed_cloudflare_cookie_name
       [ "__cf_bm"; "__cflb"; "__cfruid"; "__cfseq"; "__cfwaitingroom";
         "_cfuvid"; "cf_clearance"; "cf_ob_info"; "cf_use_ob";
         "cf_chl_rc_i" ]
     && List.for_all
          (fun name -> not (H.is_allowed_cloudflare_cookie_name name))
          [ "__Secure-next-auth.session-token"; "chatgpt_session";
            "oai-auth-token"; "not_cf_clearance" ])

(* ---------- chatgpt_hosts (1) + openai_endpoints (2) ---------- *)

let () =
  check "recognizes_chatgpt_hosts_without_suffix_tricks"
    (List.for_all H.is_allowed_chatgpt_host
       [ "chatgpt.com"; "foo.chatgpt.com"; "staging.chatgpt.com";
         "chat.openai.com"; "chatgpt-staging.com";
         "api.chatgpt-staging.com" ]
     && List.for_all
          (fun host -> not (H.is_allowed_chatgpt_host host))
          [ "evilchatgpt.com"; "chatgpt.com.evil.example";
            "api.openai.com"; "foo.chat.openai.com" ])

let () =
  check "unsupported_openai_origins_are_distinct_from_other_providers"
    (List.for_all
       (fun d -> H.classify_openai_api_url d = H.Dest_unsupported)
       [ "https://unknown.api.openai.com/v1";
         "https://api.openai.com../v1";
         "https://api.openai.com:8443/v1";
         "http://api.openai.com/v1";
         "https://user@api.openai.com/v1";
         "https://other.openai.org/v1" ]
     && List.for_all
          (fun d -> H.classify_openai_api_url d = H.Dest_other)
          [ "https://api.openai.com.example.test/v1";
            "https://example.test/v1"; "http://127.0.0.1:8080/v1" ])

let () =
  check "runtime_credentials_require_a_trusted_https_origin"
    (List.for_all H.is_openai_api_url
       [ "https://api.openai.com/v1";
         "https://api.openai.com.:443/v1";
         "https://gov.api.openai.com/v1";
         "https://eu.api.openai.com/v1";
         "https://us.api.openai.com/v1";
         "https://au.api.openai.com/v1";
         "https://ca.api.openai.com/v1";
         "https://jp.api.openai.com/v1";
         "https://in.api.openai.com/v1";
         "https://sg.api.openai.com/v1";
         "https://kr.api.openai.com/v1";
         "https://gb.api.openai.com/v1";
         "https://ae.api.openai.com/v1";
         "https://mtls.api.openai.com/v1";
         "https://mtls-us.api.openai.com/v1";
         "https://mtls-eu.api.openai.com/v1";
         "https://api.openai.org/v1";
         "https://api.openai-staging.com/v1";
         "https://chatgpt.com/backend-api";
         "https://chat.openai.com/backend-api";
         "https://us.chatgpt.com/backend-api";
         "https://chatgpt-staging.com/backend-api";
         "https://us.chatgpt-staging.com/backend-api" ]
     && List.for_all
          (fun d -> not (H.is_openai_api_url d))
          [ "http://api.openai.com/v1";
            "https://api.openai.com:8443/v1";
            "https://user@api.openai.com/v1";
            "https://user:password@chatgpt.com/backend-api";
            "https://api.openai.com.example.test/v1";
            "https://eu.api.openai.com.example.test/v1";
            "https://unknown.api.openai.com/v1";
            "https://evilchatgpt.com/backend-api";
            "https://chatgpt.com.example.test/backend-api";
            "https://foo.chat.openai.com/backend-api";
            "http://127.0.0.1:8080/v1"; "https://example.test/v1" ])

(* ---------- routing affinity (1) ---------- *)

let () =
  let uri = "wss://affinity.chatgpt.com/backend-api/codex/responses" in
  let headers_of cookies =
    List.fold_left
      (fun acc c -> H.hm_append acc "set-cookie" (hv c))
      H.hm_empty cookies
  in
  let affinity =
    H.routing_affinity_from_response ~now uri
      (headers_of
         [ "__oailb=parent; Path=/backend-api; Max-Age=3600; Secure";
           "__cflb=parent-native; Path=/backend-api; Max-Age=3600; \
            Secure";
           "chatgpt_session=secret; Path=/; Secure" ])
  in
  let pin =
    Option.bind affinity (fun a ->
        H.routing_affinity_cookie_header ~now a uri)
  in
  let existing =
    "__oailb=old; cf_clearance=keep; __cflb=old-native; \
     configured=keep"
  in
  let merged =
    Option.bind affinity (fun a ->
        H.routing_affinity_merge ~now a uri (Some existing))
  in
  let outside_ok =
    match affinity with
    | None -> false
    | Some a ->
        List.for_all
          (fun outside ->
            H.routing_affinity_cookie_header ~now a outside = None
            && H.routing_affinity_merge ~now a outside (Some existing)
               = None)
          [ "ws://affinity.chatgpt.com/backend-api/codex/responses";
            "wss://other.chatgpt.com/backend-api/codex/responses";
            "wss://affinity.chatgpt.com:444/backend-api/codex/responses";
            "wss://affinity.chatgpt.com/backend-api/codex/other";
            "wss://api.openai.com/backend-api/codex/responses" ]
  in
  let single_and_invalid_ok =
    List.for_all
      (fun name ->
        let single =
          H.routing_affinity_from_response ~now uri
            (headers_of [ name ^ "=only; Path=/; Secure" ])
        in
        Option.bind single (fun a ->
            H.routing_affinity_cookie_header ~now a uri)
        = Some (name ^ "=only")
        && List.for_all
             (fun invalid ->
               let invalid =
                 Str.global_replace (Str.regexp_string "__oailb") name
                   invalid
               in
               H.routing_affinity_from_response ~now uri
                 (headers_of [ invalid ])
               = None)
             [ "__oailb=deleted; Path=/; Max-Age=0; Secure";
               "__oailb=expired; Path=/; Expires=Thu, 01 Jan 1970 \
                00:00:00 GMT; Secure";
               "__oailb=wrong-path; Path=/elsewhere; Secure";
               "__oailb=wrong-domain; Domain=other.chatgpt.com; \
                Path=/; Secure";
               "chatgpt_session=secret; Path=/; Secure" ]
        && H.routing_affinity_from_response ~now uri
             (headers_of
                [ name ^ "=one; Path=/; Secure";
                  name ^ "=two; Path=/; Secure" ])
           = None)
      [ "__oailb"; "__cflb" ]
  in
  check "affinity_retains_only_the_response_pin_with_its_cookie_scope_and_expiry"
    (match (pin, merged) with
     | Some pin, Some merged ->
         sorted_cookies pin = [ "__cflb=parent-native"; "__oailb=parent" ]
         && sorted_cookies merged
            = [ "__cflb=parent-native"; "__oailb=parent";
                "cf_clearance=keep"; "configured=keep" ]
         && Option.bind affinity (fun a ->
                H.routing_affinity_merge ~now a uri None)
            = Some pin
         && (match affinity with
             | Some a ->
                 (match
                    H.routing_affinity_cookie_header_value ~now a uri
                  with
                  | Some v ->
                      v.H.hv_sensitive
                      && H.header_value_debug v = "Sensitive"
                  | None -> false)
                 && (match
                       H.routing_affinity_merge_value ~now a uri
                         (Some existing)
                     with
                     | Some v -> v.H.hv_sensitive
                     | None -> false)
                 && H.routing_affinity_debug a
                    = "ChatGptRoutingAffinity { .. }"
             | None -> false)
         && outside_ok && single_and_invalid_ok
         && Option.bind affinity (fun a ->
                H.routing_affinity_cookie_header ~now a uri)
            = Some pin
     | _ -> false)

(* ---------- header_map (2) ---------- *)

let () =
  let headers =
    H.hm_insert H.hm_empty "x-request-id"
      { H.hv_bytes = "\xff"; hv_sensitive = false }
  in
  let headers =
    H.hm_insert headers "x-oai-request-id" (hv ~sensitive:true "secret")
  in
  let none_ok = H.request_id_summary_display headers = "none" in
  let headers = H.hm_insert headers "x-ms-request-id" (hv "ms") in
  let headers = H.hm_insert headers "cf-ray" (hv "ray") in
  let headers = H.hm_insert headers "authorization" (hv "bearer") in
  check "summary_formats_only_available_ids"
    (none_ok
     && H.request_id_summary_display headers
        = "x-ms-request-id: ms, cf-ray: ray"
     && H.request_id_summary_debug headers
        = "{\"x-ms-request-id\": \"ms\", \"cf-ray\": \"ray\"}")

let () =
  let headers = H.hm_insert H.hm_empty "x-request-id" (hv "") in
  let headers =
    H.hm_insert headers "x-oai-request-id" (hv "secondary")
  in
  check "empty_request_id_falls_back_to_oai_request_id"
    (H.hm_preferred_request_id headers = Some "secondary"
     && H.request_id_summary_display headers
        = "x-oai-request-id: secondary")

(* ---------- request_builder (2) ---------- *)

let () =
  let unprotected =
    B.builder_routed ~protects_sensitive_headers:false ~method_:"GET"
      ~url:"https://example.com"
  in
  let protected =
    B.builder_routed ~protects_sensitive_headers:true ~method_:"GET"
      ~url:"https://example.com"
  in
  check
    "same_origin_redirects_reject_a_transport_that_can_follow_redirects_internally"
    ((match (B.builder_same_origin_redirects_only unprotected).B.rb_request with
      | Error (B.Http_build _) -> true
      | _ -> false)
     && (match (B.builder_same_origin_redirects_only protected).B.rb_request with
         | Ok draft -> draft.H.rd_same_origin_redirects_only
         | Error _ -> false))

let () =
  let body = C.Json_object [ ("query", C.Json_string "test") ] in
  let previous = C.Json_object [ ("previous", C.Json_bool true) ] in
  let headers =
    H.hm_insert
      (H.hm_insert H.hm_empty "authorization" (hv "Bearer headers"))
      "content-type" (hv "application/custom+json")
  in
  (* (url, Basic value reqwest derives from its userinfo) *)
  let urls =
    [ ("https://example.com/path", None);
      ("https://user:p%40ss@example.com/path",
       Some "Basic dXNlcjpwQHNz");
      ("https://:%E2%98%83@example.com/path", Some "Basic OuKYgw==");
      ("https://%FF:password@example.com/path",
       Some "Basic 77+9OnBhc3N3b3Jk") ]
  in
  let build builder =
    let builder = B.builder_json builder body in
    let builder = B.builder_timeout builder 7000 in
    match builder.B.rb_request with
    | Ok draft -> Some (H.draft_build draft)
    | Error _ -> None
  in
  let header_set built =
    List.map
      (fun e -> (e.H.he_name, e.H.he_value.H.hv_bytes,
                 e.H.he_value.H.hv_sensitive))
      built.H.br_headers
    |> List.sort compare
  in
  let expected basic auths content_type =
    let auths =
      match (auths, basic) with
      | [], Some basic -> [ ("authorization", basic, true) ]
      | auths, _ ->
          List.map (fun v -> ("authorization", v, false)) auths
    in
    List.sort compare
      (auths @ [ ("content-type", content_type, false) ])
  in
  let combos url basic =
    let post () =
      B.builder_routed ~protects_sensitive_headers:true ~method_:"POST"
        ~url
    in
    [ (post (), expected basic [] "application/json");
      ( B.builder_header (post ()) "authorization" "Bearer explicit",
        expected basic [ "Bearer explicit" ] "application/json" );
      ( B.builder_header
          (B.builder_headers
             (B.builder_header (post ()) "authorization"
                "Bearer explicit")
             headers)
          "authorization" "Bearer final",
        expected basic
          [ "Bearer final"; "Bearer headers" ]
          "application/custom+json" );
      ( B.builder_headers
          (B.builder_header (post ()) "content-type"
             "application/custom+json")
          H.hm_empty,
        expected basic [] "application/custom+json" );
      (B.builder_json (post ()) previous,
       expected basic [] "application/json") ]
  in
  check "request_draft_preserves_reqwest_url_auth_and_header_precedence"
    (List.for_all
       (fun (url, basic) ->
         List.for_all
           (fun (builder, want) ->
             match build builder with
             | Some built ->
                 built.H.br_method = "POST"
                 && built.H.br_body = Some "{\"query\":\"test\"}"
                 && built.H.br_timeout_ms = Some 7000
                 && header_set built = want
             | None -> false)
           (combos url basic))
       urls)

(* ---------- retry_after (2) ---------- *)

let () =
  let receipt = 1_700_000_000.0 in
  let advice =
    R.retry_after_of_headers ~now:receipt [ ("retry-after", "10") ]
  in
  let remaining elapsed =
    Option.map (fun delay -> max 0.0 (delay -. elapsed)) advice
  in
  check "delta_seconds_count_down_to_zero"
    (advice = Some 10.0 && remaining 0.0 = Some 10.0
     && remaining 4.0 = Some 6.0 && remaining 11.0 = Some 0.0)

let () =
  (* Receipt at 2023-11-14T22:13:20Z; advice dates are
     receipt + 60s in each httpdate format. *)
  let receipt = 1_700_000_000.0 in
  let dates =
    [ "Tue, 14 Nov 2023 22:14:20 GMT";
      "Tuesday, 14-Nov-23 22:14:20 GMT";
      "Tue Nov 14 22:14:20 2023" ]
  in
  check "http_dates_and_invalid_advice"
    (List.for_all
       (fun date ->
         R.retry_after_delay_secs ~now:receipt date = Some 60.0
         && Option.map
              (fun delay -> max 0.0 (delay -. 3.0))
              (R.retry_after_delay_secs ~now:receipt date)
            = Some 57.0)
       dates
     && List.for_all
          (fun value ->
            R.retry_after_delay_secs ~now:receipt value = Some 0.0)
          [ "0"; "Thu, 01 Jan 1970 00:00:00 GMT" ]
     && List.for_all
          (fun value ->
            R.retry_after_delay_secs ~now:receipt value = None)
          [ ""; "-1"; "+1"; "1.5"; "invalid";
            "18446744073709551615";
            "Tue, 32 Nov 2023 22:14:20 GMT";
            "Tue, 14 Nov 2023 25:14:20 GMT" ])

let registry =
  [ "http_and_websocket_cookies_share_the_factory_store";
    "additional_cookies_use_current_path_scoped_cloudflare_cookies";
    "additional_cookies_are_restricted_to_https_chatgpt_hosts";
    "stores_and_returns_cloudflare_cookies_for_chatgpt_hosts";
    "oailb_cookies_are_replayed_with_scope_and_expiration";
    "ignores_non_chatgpt_cookies";
    "ignores_non_cloudflare_cookies_for_chatgpt_hosts";
    "ignores_mixed_non_cloudflare_cookies_for_chatgpt_hosts";
    "does_not_return_chatgpt_cloudflare_cookies_for_other_hosts";
    "rejects_plain_http_chatgpt_cookie_urls";
    "only_allows_https_urls";
    "allows_only_known_cloudflare_cookie_names";
    "recognizes_chatgpt_hosts_without_suffix_tricks";
    "unsupported_openai_origins_are_distinct_from_other_providers";
    "runtime_credentials_require_a_trusted_https_origin";
    "affinity_retains_only_the_response_pin_with_its_cookie_scope_and_expiry";
    "summary_formats_only_available_ids";
    "empty_request_id_falls_back_to_oai_request_id";
    "same_origin_redirects_reject_a_transport_that_can_follow_redirects_internally";
    "request_draft_preserves_reqwest_url_auth_and_header_precedence";
    "delta_seconds_count_down_to_zero";
    "http_dates_and_invalid_advice" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d http-client identity unit cases registered; %d checks \
     executed, %d failures (blocked sub-arms: reqwest built \
     request oracle, tokio paused clock)\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
