(* par212b: bare tool names in Claude Agent (d3d09315), MCP OAuth
   same-origin headers + Entra {tenantid} issuer template
   (b82cfd4a + 195dafe5), Claude usage window on quota errors
   (4fecc60d), gateway discovery refresh cadence (a8f094f3).
   No Claude Agent runtime here, so the tool-name and quota
   pieces are the pure functions; the gateway piece tests the
   cache key plus Shared_cache semantics with a virtual clock
   (the cli harness around discover_gateway is too heavy). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let () =
  let module Claude = Provider_plugins.Claude_agent in
  (* --- 1. bare tool names --- *)
  check "prefix" (Claude.tool_prefix = "mcp__opencode__");
  check "short plain" (Claude.short_tool_name "lookup" = "lookup");
  check "short 49 ok"
    (Claude.short_tool_name (String.make 49 'a') = String.make 49 'a');
  let long = String.make 60 'a' in
  let shortened = Claude.short_tool_name long in
  check "short >49 length 49" (String.length shortened = 49);
  check "short >49 shape"
    (String.sub shortened 0 38 = String.make 38 'a'
    && shortened.[38] = '_'
    && String.sub shortened 39 10
       = String.sub (Provider_bedrock.sha256_hex long) 0 10);
  let dotted = Claude.short_tool_name "foo.bar/baz" in
  check "short invalid chars hashed"
    (String.sub dotted 0 11 = "foo_bar_baz"
    && dotted.[11] = '_'
    && String.length dotted = 22);
  check "aliases none without tools" (Claude.tool_aliases [] = None);
  let aliases = Claude.tool_aliases [ "lookup"; "confirm" ] in
  check "lookup/confirm aliases"
    (aliases
    = Some
        [
          ("lookup", "mcp__opencode__lookup");
          ("confirm", "mcp__opencode__confirm");
        ]);
  check "bare name rewritten"
    (Claude.rewrite_bare_tool_name aliases "lookup"
    = "mcp__opencode__lookup");
  check "prefixed name untouched"
    (Claude.rewrite_bare_tool_name aliases "mcp__opencode__lookup"
    = "mcp__opencode__lookup");
  check "unknown name untouched"
    (Claude.rewrite_bare_tool_name aliases "other" = "other");
  check "no aliases untouched"
    (Claude.rewrite_bare_tool_name None "lookup" = "lookup");
  check "prefixed short gets no self-alias"
    (Claude.tool_aliases [ "mcp__opencode__lookup" ] = Some []);
  check "duplicate short keeps one entry"
    (Claude.tool_aliases [ "lookup"; "lookup" ]
    = Some [ ("lookup", "mcp__opencode__lookup") ]);
  check "original lookup"
    (Claude.original_tool_name "mcp__opencode__lookup"
       [ "lookup"; "confirm" ]
    = Some "lookup");
  check "original bare is not offered"
    (Claude.original_tool_name "lookup" [ "lookup" ] = None);
  check "original unknown"
    (Claude.original_tool_name "mcp__opencode__other" [ "lookup" ] = None);

  (* --- 3. Claude usage window --- *)
  let rejected =
    Json.Object
      [
        ("status", Json.String "rejected");
        ("rateLimitType", Json.String "five_hour");
        ("resetsAt", Json.Number "1234567890");
      ]
  in
  check "quota body verbatim"
    (Claude.quota_body ~limited:true ~rejected:(Some rejected)
    = Some (Json.to_string rejected));
  check "quota body no window"
    (Claude.quota_body ~limited:true ~rejected:None = None);
  check "quota body not limited"
    (Claude.quota_body ~limited:false ~rejected:(Some rejected) = None);

  (* --- 2a. {tenantid} issuer template --- *)
  let origin = "https://login.example.com" in
  let expected = origin ^ "/organizations/v2.0" in
  let matches received =
    Mcp_remote.issuer_matches ~expected ~received
  in
  check "tenantid accepted" (matches (origin ^ "/{tenantid}/v2.0"));
  check "exact issuer still accepted" (matches expected);
  check "trailing slash still forgiven" (matches (expected ^ "/"));
  List.iter
    (fun received ->
      check ("tenantid rejected: " ^ received) (not (matches received)))
    [
      origin ^ "/other/v2.0";
      origin ^ "/{tenant}/v2.0";
      origin ^ "/{tenantid}/v1.0";
      origin ^ "/{tenantid}";
      origin ^ "/{tenantid}/v2.0/";
      origin ^ "/{tenantid}/v2.0?x=1";
      origin ^ "/{tenantid}/v2.0#x";
      origin ^ "/other/../{tenantid}/v2.0";
      "https://login.example/{tenantid}/v2.0";
      "https://user@login.example.com/{tenantid}/v2.0";
    ];
  check "no tenant segment rejected"
    (not
       (Mcp_remote.issuer_matches ~expected:origin
          ~received:(origin ^ "/{tenantid}")));
  check "root path rejected"
    (not
       (Mcp_remote.issuer_matches ~expected:(origin ^ "/")
          ~received:(origin ^ "/{tenantid}")));
  check "expected query rejected"
    (not
       (Mcp_remote.issuer_matches ~expected:(expected ^ "?x=1")
          ~received:(origin ^ "/{tenantid}/v2.0")));
  check "expected fragment rejected"
    (not
       (Mcp_remote.issuer_matches ~expected:(expected ^ "#x")
          ~received:(origin ^ "/{tenantid}/v2.0")));
  check "expected userinfo rejected"
    (not
       (Mcp_remote.issuer_matches
          ~expected:"https://user@login.example.com/organizations/v2.0"
          ~received:(origin ^ "/{tenantid}/v2.0")));
  check "non-http expected rejected"
    (not
       (Mcp_remote.issuer_matches
          ~expected:"ftp://login.example.com/organizations/v2.0"
          ~received:"ftp://login.example.com/{tenantid}/v2.0"));
  check "default port normalized"
    (Mcp_remote.issuer_matches
       ~expected:"https://login.example.com:443/organizations/v2.0"
       ~received:(origin ^ "/{tenantid}/v2.0"));
  check "validate_metadata_issuer accepts template"
    (match
       Mcp_remote.decode_server_metadata
         (Json.Object
            [ ("issuer", Json.String (origin ^ "/{tenantid}/v2.0")) ])
     with
     | Some metadata ->
         Mcp_remote.validate_metadata_issuer ~expected metadata = Ok ()
     | None -> false);

  (* --- 2b. same-origin OAuth headers --- *)
  let configured = [ ("CF-Access-Client-Id", "id"); ("X-Team", "blue") ] in
  let server_url = "https://mcp.example.com/mcp" in
  check "same origin merges"
    (Mcp_remote.oauth_headers ~server_url ~configured
       ~url:"https://mcp.example.com/.well-known/oauth-protected-resource/mcp"
       [ ("accept", "application/json") ]
    = configured @ [ ("accept", "application/json") ]);
  check "cross origin sends nothing configured"
    (Mcp_remote.oauth_headers ~server_url ~configured
       ~url:"https://auth.example.com/.well-known/oauth-authorization-server"
       [ ("accept", "application/json") ]
    = [ ("accept", "application/json") ]);
  check "request header overrides case-insensitively"
    (Mcp_remote.oauth_headers ~server_url ~configured
       ~url:"https://mcp.example.com/token"
       [ ("cf-access-client-id", "request") ]
    = [ ("X-Team", "blue"); ("cf-access-client-id", "request") ]);
  check "default port is same origin"
    (Mcp_remote.same_origin "https://mcp.example.com:443/mcp"
       "https://mcp.example.com/token");
  check "scheme differs is cross origin"
    (not
       (Mcp_remote.same_origin "https://mcp.example.com/mcp"
          "http://mcp.example.com/token"));
  check "no configured headers is identity"
    (Mcp_remote.oauth_headers ~server_url ~configured:[]
       ~url:"https://mcp.example.com/token" [ ("accept", "x") ]
    = [ ("accept", "x") ]);

  (* --- 2d. refresh headers pass through --- *)
  let credential =
    Credential.OAuth
      {
        method_id = "browser";
        refresh = "r1";
        access = "a1";
        expires = 0;
        metadata = None;
      }
  in
  let sent = ref None in
  let result =
    Oauth_refresh.refresh_via_endpoint ~url:"https://mcp.example.com/token"
      ~client_id:"client"
      ~headers:[ ("CF-Access-Client-Id", "id") ]
      ~send:(fun request ->
        sent := Some request;
        Ok (200, {|{"access_token":"a2","refresh_token":"r2"}|}))
      ~now_ms:1000 credential
  in
  check "refresh ok" (Result.is_ok result);
  check "refresh request carries headers"
    (match !sent with
     | Some request ->
         request.Oauth_refresh.headers = [ ("CF-Access-Client-Id", "id") ]
     | None -> false);

  (* --- 4. gateway discovery cache key + cadence --- *)
  let key ?(provider_id = "acme") ?(credential_id = "cred-1")
      ?(api_key = Some "secret-1")
      ?(headers = [ ("accept", "application/json") ])
      ?(format = "openai") ?(list_url = "https://gateway.test/v1/models") () =
    Provider_plugins.Gateway_plugin.discovery_cache_key ~provider_id
      ~credential_id ~api_key ~headers ~format ~list_url
  in
  check "key shape"
    (String.starts_with ~prefix:"gateway-discovery:acme:cred-1:" (key ()));
  check "key hides the api key"
    (not
       (let k = key () in
        let rec contains i =
          i + 8 <= String.length k
          && (String.sub k i 8 = "secret-1" || contains (i + 1))
        in
        contains 0));
  check "key stable" (key () = key ());
  check "key changes with credential" (key () <> key ~credential_id:"cred-2" ());
  check "key changes with api key" (key () <> key ~api_key:(Some "secret-2") ());
  check "key changes with headers"
    (key () <> key ~headers:[ ("accept", "text/plain") ] ());
  check "key changes with format" (key () <> key ~format:"litellm" ());
  check "key changes with list url"
    (key () <> key ~list_url:"https://gateway.test/v2/models" ());

  let clock = Shared_cache.Virtual_clock.make () in
  let cache = Shared_cache.make (Shared_cache.Virtual_clock.clock clock) in
  let requests = ref 0 in
  let failing = ref false in
  let fetch cache_key =
    Shared_cache.get cache ~key:cache_key
      ~interval_ms:Shared_cache.interval_ms
      ~keep:(fun _ -> true)
      ~load:(fun () ->
        incr requests;
        if !failing then Shared_cache.Failure ()
        else Shared_cache.Success [ Printf.sprintf "model-%d" !requests ])
      ()
  in
  check "first fetch loads" (fetch (key ()) = Shared_cache.Success [ "model-1" ]);
  Shared_cache.Virtual_clock.advance clock (9 * 60 * 1000);
  check "within ten minutes no refetch"
    (fetch (key ()) = Shared_cache.Success [ "model-1" ] && !requests = 1);
  Shared_cache.Virtual_clock.advance clock (60 * 1000);
  check "ten minutes after response refetches"
    (fetch (key ()) = Shared_cache.Success [ "model-2" ] && !requests = 2);
  check "changed key refetches at once"
    (fetch (key ~credential_id:"cred-2" ())
     = Shared_cache.Success [ "model-3" ]);
  failing := true;
  Shared_cache.Virtual_clock.advance clock Shared_cache.interval_ms;
  check "failed refresh keeps last list"
    (fetch (key ()) = Shared_cache.Success [ "model-2" ]);
  print_endline "test_par212b: ok"
