(* proxyflag: --proxy (opencode-fast addition; original v2.5.1
   has no such flag). Explicit URL, bare sing-box form, node
   link -> outbound conversion, random generated port. No
   polling/failover. Fake node values only, probes 127.0.0.1. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then begin
    Printf.eprintf "FAIL %s\n" name;
    exit 1
  end

let () =
  (* extract *)
  (match Proxy_flag.extract [ "--proxy"; "run"; "hi" ] with
   | Ok ([ "run"; "hi" ], Some Proxy_flag.Auto) -> ()
   | _ -> check "bare before subcommand" false);
  (match
     Proxy_flag.extract [ "--proxy"; "socks5h://127.0.0.1:1080"; "run" ]
   with
   | Ok ([ "run" ], Some (Proxy_flag.Explicit "socks5h://127.0.0.1:1080"))
     -> ()
   | _ -> check "explicit space form" false);
  (match Proxy_flag.extract [ "--proxy=http://127.0.0.1:8080"; "--help" ] with
   | Ok ([ "--help" ], Some (Proxy_flag.Explicit _)) -> ()
   | _ -> check "explicit eq form" false);
  (match Proxy_flag.extract [ "run"; "--"; "--proxy" ] with
   | Ok ([ "run"; "--"; "--proxy" ], None) -> ()
   | _ -> check "after -- untouched" false);
  (match Proxy_flag.extract [ "run"; "hi" ] with
   | Ok ([ "run"; "hi" ], None) -> ()
   | _ -> check "no flag untouched" false);
  check "empty eq is error"
    (match Proxy_flag.extract [ "--proxy=" ] with
     | Error _ -> true
     | Ok _ -> false);
  (* validate *)
  check "bare host port"
    (Proxy_flag.validate_explicit "127.0.0.1:8080"
     = Ok "http://127.0.0.1:8080");
  check "bad scheme"
    (match Proxy_flag.validate_explicit "ftp://127.0.0.1:21" with
     | Error _ -> true
     | Ok _ -> false);
  (* explicit env: socks sets ALL, clears scheme vars *)
  Unix.putenv "HTTPS_PROXY" "http://127.0.0.1:9999";
  (match Proxy_flag.apply_explicit "socks5h://127.0.0.1:1080" with
   | Ok () -> ()
   | Error _ -> check "apply socks" false);
  check "socks ALL_PROXY"
    (Sys.getenv_opt "ALL_PROXY" = Some "socks5h://127.0.0.1:1080");
  check "socks clears HTTPS_PROXY" (Sys.getenv_opt "HTTPS_PROXY" = None);
  (match Proxy_flag.apply_explicit "http://127.0.0.1:8080" with
   | Ok () -> ()
   | Error _ -> check "apply http" false);
  check "http HTTPS_PROXY"
    (Sys.getenv_opt "HTTPS_PROXY" = Some "http://127.0.0.1:8080");
  check "http clears ALL_PROXY" (Sys.getenv_opt "ALL_PROXY" = None);
  (* node links -> outbound *)
  let outbound node =
    match Proxy_flag.outbound_of_node node with
    | Ok obj -> obj
    | Error message ->
        Printf.eprintf "FAIL outbound: %s\n" message;
        exit 1
  in
  let field obj key =
    match Json.find key obj with
    | Some (Json.String s) -> s
    | _ -> ""
  in
  let vless =
    outbound
      "vless://11111111-2222-3333-4444-555555555555@example.com:443\
       ?encryption=none&security=tls&sni=example.com&fp=chrome\
       &type=ws&host=cdn.example.com&path=%2Fws#name"
  in
  check "vless type" (field vless "type" = "vless");
  check "vless server" (field vless "server" = "example.com");
  check "vless uuid"
    (field vless "uuid" = "11111111-2222-3333-4444-555555555555");
  (match Json.find "tls" vless with
   | Some tls ->
       check "vless tls sni" (field tls "server_name" = "example.com")
   | None -> check "vless tls present" false);
  (match Json.find "transport" vless with
   | Some transport ->
       check "vless ws" (field transport "type" = "ws");
       check "vless ws path" (field transport "path" = "/ws")
   | None -> check "vless transport present" false);
  let trojan = outbound "trojan://secretpw@example.com:443?sni=example.com" in
  check "trojan type" (field trojan "type" = "trojan");
  check "trojan password" (field trojan "password" = "secretpw");
  let ss =
    outbound "ss://YWVzLTI1Ni1nY206c2VjcmV0cHc=@example.com:8388#x"
  in
  check "ss type" (field ss "type" = "shadowsocks");
  check "ss method" (field ss "method" = "aes-256-gcm");
  let vmess =
    outbound
      "vmess://eyJ2IjogIjIiLCAicHMiOiAieCIsICJhZGQiOiAiZXhhbXBsZS5jb20iLCAicG9ydCI6ICI0NDMiLCAiaWQiOiAiMTExMTExMTEtMjIyMi0zMzMzLTQ0NDQtNTU1NTU1NTU1NTU1IiwgImFpZCI6ICIwIiwgInNjeSI6ICJhdXRvIiwgIm5ldCI6ICJ3cyIsICJ0eXBlIjogIm5vbmUiLCAiaG9zdCI6ICJjZG4uZXhhbXBsZS5jb20iLCAicGF0aCI6ICIvd3MiLCAidGxzIjogInRscyIsICJzbmkiOiAiZXhhbXBsZS5jb20ifQ=="
  in
  check "vmess type" (field vmess "type" = "vmess");
  check "vmess server" (field vmess "server" = "example.com");
  let hy2 = outbound "hysteria2://secretpw@example.com:443?sni=example.com" in
  check "hy2 type" (field hy2 "type" = "hysteria2");
  let raw =
    outbound {|{"type":"socks","server":"127.0.0.1","server_port":1080}|}
  in
  check "raw outbound tag" (field raw "tag" = "proxy");
  check "bad node error does not echo"
    (match
       Proxy_flag.outbound_of_node "vless://secretpw@"
     with
     | Error message ->
         not
           (let n = String.length message in
            let rec has i =
              i + 8 <= n
              && (String.sub message i 8 = "secretpw" || has (i + 1))
            in
            has 0)
     | Ok _ -> false);
  (* generated config: random port, never fixed proxy ports *)
  for _ = 1 to 20 do
    let port = Proxy_flag.free_port () in
    check "random port range" (port > 1024 && port <= 65535);
    check "random port not fixed"
      (not (List.mem port [ 1080; 3128; 7890; 8080; 10808 ]))
  done;
  let config = Proxy_flag.config_of_outbound ~port:23456 vless in
  (match Json.find "inbounds" config with
   | Some (Json.Array [ inbound ]) ->
       check "mixed inbound" (field inbound "type" = "mixed");
       check "mixed listen" (field inbound "listen" = "127.0.0.1");
       check "mixed port"
         (Json.find "listen_port" inbound = Some (Json.Number "23456"))
   | _ -> check "config inbounds" false);
  (* system proxy host:port + connectivity (127.0.0.1 only) *)
  check "host_port socks"
    (Proxy_flag.proxy_host_port "socks5h://user:pw@127.0.0.1:1080"
     = Some ("127.0.0.1", 1080));
  check "host_port bare"
    (Proxy_flag.proxy_host_port "127.0.0.1:8080"
     = Some ("127.0.0.1", 8080));
  check "host_port default"
    (Proxy_flag.proxy_host_port "http://127.0.0.1"
     = Some ("127.0.0.1", 80));
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 1;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> 0
  in
  check "connectable listener"
    (Proxy_flag.tcp_connectable "127.0.0.1" port);
  Unix.close listener;
  check "unconnectable closed port"
    (not (Proxy_flag.tcp_connectable "127.0.0.1" port));
  print_endline "test_proxyflag ok"
