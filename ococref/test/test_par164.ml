(* par164: config endpoints dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 127.0.0.1 probes; ~200 cases over
   GET /api/config, GET /api/config/shell, PATCH
   /api/experimental/config, rich/odd/malformed config files,
   shell env variants).
   - Already matched: routes/methods/location query errors,
     rich and odd-typed config encoding, malformed documents,
     the PATCH payload matrix (only shell is a supported field;
     other keys are accepted and ignored, shell values are
     stored verbatim), shell list under SHELL variants.
   - Diffs fixed:
     * config.get ignored the request location and always
       served the serve directory's entries; a location[directory]
       (or x-opencode-directory) elsewhere now resolves that
       location's entries (global + its project documents).
     * Static route segments below the mount match
       case-insensitively (/api/CONFIG/SHELL, /auth/CONNECT/x
       route; /API/config still falls to the web shell, params
       keep their case).
     * Unknown/lowercase HTTP methods routed or 404'd instead
       of Node llhttp's bare 400; CONNECT now closes with no
       response like Node with no connect handler.
     * Empty responses (204 config.update, web-fallback 405)
       and the HEAD web shell carried vary Origin,
       Accept-Encoding; the compression middleware is bypassed
       there, so vary is Origin only. HEAD on an api route
       keeps Accept-Encoding.
   - Residual: legacy Web bundle fidelity (known). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par164: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let parse method_ path =
  Http_server.parse_request
    (Printf.sprintf "%s %s HTTP/1.1\r\nhost: localhost\r\n\r\n" method_
       path)

let () =
  (* case-insensitive static segments below the mount *)
  (match
     Protocol.match_route ~method_:"GET" ~path:"/api/CONFIG/SHELL"
   with
  | Some (route, _) ->
      check "config shells uppercase" (route.operation = "config.shells")
  | None -> check "config shells uppercase" false);
  (match Protocol.match_route ~method_:"GET" ~path:"/API/config" with
  | Some _ -> check "mount segment exact" false
  | None -> ());
  (match
     Protocol.match_route ~method_:"GET" ~path:"/api/PROVIDER/OpenAI"
   with
  | Some (_, params) ->
      check "param keeps case"
        (List.assoc_opt "providerID" params = Some "OpenAI")
  | None -> check "param keeps case" false);
  (match
     Protocol.match_route ~method_:"GET" ~path:"/auth/CONNECT/AbC"
   with
  | Some (route, params) ->
      check "auth connect uppercase"
        (route.operation = "server.connect"
        && List.assoc_opt "code" params = Some "AbC")
  | None -> check "auth connect uppercase" false);
  (* llhttp method table *)
  List.iter
    (fun method_ ->
      check ("known method " ^ method_)
        (match parse method_ "/api/info" with Ok _ -> true | Error _ -> false))
    [
      "GET"; "HEAD"; "POST"; "PUT"; "DELETE"; "PATCH"; "OPTIONS";
      "TRACE"; "PROPFIND"; "MKCOL"; "COPY"; "MOVE"; "LOCK"; "UNLOCK";
      "PURGE"; "SEARCH"; "REPORT"; "CHECKOUT"; "ACL"; "BIND"; "LINK";
      "M-SEARCH"; "MERGE"; "MKACTIVITY"; "MKCALENDAR"; "NOTIFY";
      "PROPPATCH"; "QUERY"; "REBIND"; "SOURCE"; "SUBSCRIBE"; "UNBIND";
      "UNLINK"; "UNSUBSCRIBE"; "CONNECT";
    ];
  List.iter
    (fun method_ ->
      check ("unknown method " ^ method_)
        (match parse method_ "/api/info" with
        | Ok _ -> false
        | Error _ -> true))
    [ "FOO"; "get"; "GeT"; "post"; "G"; "GETS"; "DESCRIBE"; "PLAY" ];
  check "connect authority-form parses"
    (match parse "CONNECT" "example.com:443" with
    | Ok request -> request.method_ = "CONNECT"
    | Error _ -> false);
  (* config.get per-location entries + vary on empty responses *)
  let dir = Filename.temp_file "par164" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1"
      ~config_entries:
        [ Json.Object [ ("type", Json.String "serve") ] ]
      store
  in
  ctx.Server_handlers.config_entries_for <-
    Some
      (fun directory ->
        if directory = "/tmp" then
          Some [ Json.Object [ ("type", Json.String "tmp") ] ]
        else None);
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path =
    match parse method_ path with
    | Ok request ->
        Http_server.handle ~handler:(Server_events.handler ctx producer)
          request
    | Error message -> failwith message
  in
  let vary response = List.assoc_opt "vary" response.Http_server.headers in
  let response = call "GET" "/api/config" in
  check "config default entries" (contains response.body "\"serve\"");
  let response = call "GET" "/api/config?location[directory]=/tmp" in
  check "config location entries" (contains response.body "\"tmp\"");
  let response = call "GET" "/api/CONFIG?location[directory]=/tmp" in
  check "config uppercase location entries"
    (contains response.body "\"tmp\"");
  let response = call "PATCH" "/config" in
  check "web 405 vary origin"
    (response.status = 405 && vary response = Some "Origin");
  let response = call "HEAD" "/config" in
  check "head shell vary origin" (vary response = Some "Origin");
  let response = call "HEAD" "/api/config" in
  (* 2.6.6 etag middleware: catalog HEAD vary gains
     Authorization/X-OpenCode-Directory, cors merges Origin *)
  check "head api vary accept-encoding"
    (vary response
    = Some "Accept-Encoding, Authorization, X-OpenCode-Directory, Origin");
  let response = call "GET" "/api/nope" in
  check "bare 404 vary origin"
    (response.status = 404 && vary response = Some "Origin")
