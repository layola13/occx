(* par188: pty/shell dual-serve vs original v2.5.1 (fresh HOME,
   Basic auth, 127.0.0.1 probes; ~99-case decode/lifecycle round +
   91-case content-type/connect round + auth/params ordering).
   - Already matched: pty/shell/persistent-pty create decode,
     update title/size, connect-token, output cursor/limit,
     signal/exit shapes, list/get/remove lifecycle, methods,
     auth, session terminal list/create/read.
   - Diffs fixed:
     * A payload route with an empty body and a non-JSON
       content-type (pty.create/update, shell.create,
       persistentPty.create/update) is a plain-text 415 like
       the original; ours exempted empty bodies and reported
       400 "Expected object".
     * persistentPty.create/update non-object or empty bodies
       report the named schemas PersistentPty.CreateInput /
       PersistentPty.UpdateInput, not generic "Expected object".
     * pty.connect / persistentPty.connect with a ptyID lacking
       the "pty" prefix is a 400 Params decode error after auth
       and before origin/existence checks; ours returned a bare
       404 (pty) or bare 400 (persistent), and upgraded the
       websocket for a bad-prefix persistent id.
     * persistentPty.connect for an unknown id upgraded the
       websocket (101); the original answers bare 400.
   - Residual: shell timeout kill timing granularity (the
     original's daemon timer fires later than our poll, so a
     short sleep can finish as timeout/exit 0 there and as
     timeout/SIGTERM here); legacy Web bundle fidelity. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par188: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par188-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  let state = Server_gap.make_state ~directory:base () in
  let call ?(headers = []) ?(body = "") method_ path =
    let route, params =
      match Protocol.match_route ~method_ ~path with
      | Some found -> found
      | None -> failwith ("par188: route " ^ path)
    in
    let request : Http_server.request =
      { method_; path; query = []; headers; body }
    in
    (* Full HTTP layer, so the content-type gate runs. *)
    Http_server.handle ~handler:(Server_gap.handler state) request
    |> fun response ->
    ignore (route, params);
    (response.Http_server.status, response.body)
  in
  let form = [ ("content-type", "application/x-www-form-urlencoded") ] in
  let json_ct = [ ("content-type", "application/json") ] in
  (* empty body + non-JSON content-type on payload routes: 415 *)
  List.iter
    (fun (method_, path) ->
      let status, body = call ~headers:form method_ path in
      check ("415 " ^ path) (status = 415);
      check ("415 body " ^ path)
        (body = "Unsupported content-type: application/x-www-form-urlencoded"))
    [ ("POST", "/api/pty");
      ("PUT", "/api/pty/pty_nope");
      ("POST", "/api/shell");
      ("POST", "/api/experimental/session/ses_nope/terminal");
      ("PUT", "/api/experimental/persistent-pty/pty_nope") ];
  (* empty body + JSON content-type: named persistent schemas,
     generic wording elsewhere *)
  let status, body =
    call ~headers:json_ct "POST" "/api/experimental/session/ses_nope/terminal"
  in
  check "ppt create named" (status = 400 && contains body "PersistentPty.CreateInput");
  let status, body =
    call ~headers:json_ct ~body:"[]" "PUT"
      "/api/experimental/persistent-pty/pty_nope"
  in
  check "ppt update named" (status = 400 && contains body "PersistentPty.UpdateInput");
  let status, body = call ~headers:json_ct "POST" "/api/pty" in
  check "pty create generic" (status = 400 && contains body "Expected object");
  (* connect params decode: bad prefix is 400 Params, after auth *)
  let socket_call ?password ?(headers = []) path =
    let route, params =
      match Protocol.match_route ~method_:"GET" ~path with
      | Some found -> found
      | None -> failwith ("par188: route " ^ path)
    in
    let request : Http_server.request =
      { method_ = "GET"; path; query = []; headers; body = "" }
    in
    let fd = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
    let result =
      Server_gap.socket_connect state ~password request route params fd
    in
    Unix.close fd;
    match result with
    | Some (Error response) -> (response.Http_server.status, response.body)
    | Some (Ok _) -> (101, "")
    | None -> (-1, "")
  in
  let auth =
    [ ( "authorization",
        "Basic " ^ Websocket.base64_encode "opencode:pw188" ) ]
  in
  List.iter
    (fun path ->
      let status, body = socket_call ~password:"pw188" ~headers:auth path in
      check ("connect params " ^ path) (status = 400);
      check ("connect params body " ^ path)
        (contains body "Expected a string starting with"
         && contains body "\"kind\":\"Params\""))
    [ "/api/pty/xyz/connect";
      "/api/pty/pt/connect";
      "/api/experimental/persistent-pty/xyz/connect" ];
  (* no auth: 401 wins over params decode *)
  let status, _ = socket_call ~password:"pw188" "/api/pty/xyz/connect" in
  check "connect noauth 401" (status = 401);
  (* persistent connect unknown id: bare 400, no upgrade *)
  let upgrade =
    auth
    @ [ ("upgrade", "websocket");
        ("connection", "Upgrade");
        ("sec-websocket-key", "dGhlIHNhbXBsZSBub25jZQ==");
        ("sec-websocket-version", "13") ]
  in
  let status, body =
    socket_call ~password:"pw188" ~headers:upgrade
      "/api/experimental/persistent-pty/pty_nope/connect"
  in
  check "ppt connect unknown 400" (status = 400 && body = "");
  ignore (Sys.command (Printf.sprintf "rm -rf %s" (Filename.quote base)));
  print_endline "par188 ok"
