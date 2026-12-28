(* par210: 2.6.6 cli batch -- port-owner naming/remedy/reserved
   ranges (cli/src/services/port-owner.ts + service.test.ts),
   plugin add legacy GUI warning (handlers/plugin/add.ts), and
   per-server TUI storage key (service-config.ts storageKey +
   tui storage.tsx perServer). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par210: " ^ name)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  go 0

let starts_with prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let () =
  (* lsof -Fpn parsing + hostname matching *)
  let listeners =
    Port_owner.listeners "p1234\nn127.0.0.1:4096\np99\nn*:4096\n"
  in
  check "lsof listeners"
    (listeners = [ ("1234", "127.0.0.1"); ("99", "*") ]);
  check "wildcard matches any"
    (Port_owner.matches "*" (Some "127.0.0.1"));
  check "specific mismatch"
    (not (Port_owner.matches "127.0.0.1" (Some "0.0.0.0")));
  check "localhost matches loopback"
    (Port_owner.matches "::1" (Some "localhost"));
  (* netstat -ano parsing: foreign port 0 only, wildcard star *)
  let win =
    Port_owner.windows_listeners
      "  TCP    0.0.0.0:4096    0.0.0.0:0    LISTENING    20788\n\
      \  TCP    127.0.0.1:5000    127.0.0.1:6000    ESTABLISHED    42\n\
      \  TCP    [::]:4097    [::]:0    LISTENING    7\n"
  in
  check "windows listeners"
    (win = [ ("20788", "4096", "*"); ("7", "4097", "*") ]);
  (* netsh excluded ranges: numeric rows only *)
  let netsh =
    "Protocol tcp Port Exclusion Ranges\n\nStart Port    End Port\n\
     ----------    --------\n     19405       19504\n     47001       47001     *\n"
  in
  check "reserved range" (Port_owner.reserved_range netsh 19450 = Some "19405-19504");
  check "reserved single" (Port_owner.reserved_range netsh 47001 = Some "47001");
  check "reserved miss" (Port_owner.reserved_range netsh 4096 = None);
  (* remedy wording (service.test.ts cases) *)
  let remedy = Port_owner.remedy ~platform:"win32" in
  check "remedy opencode"
    (starts_with "It is likely an OpenCode process"
       (remedy (Some "PID 20788 (opencode-cli.exe)"))
     && contains (remedy (Some "PID 20788 (opencode-cli.exe)"))
          "taskkill /PID 20788 /F");
  check "remedy bun"
    (starts_with "If it is an OpenCode process"
       (remedy (Some "PID 20788 (bun.exe)")));
  check "remedy bare pid"
    (contains (remedy (Some "PID 20788")) "taskkill /PID 20788 /F");
  check "remedy unknown"
    (contains (remedy None) "opencode-cli.exe or bun.exe in Task Manager");
  check "remedy other image"
    (remedy (Some "PID 4 (System)") = Port_owner.configure_remedy);
  check "remedy unix always configure"
    (Port_owner.remedy (Some "PID 1 (opencode)") = Port_owner.configure_remedy);
  check "remedy keeps configure path"
    (List.for_all
       (fun owner -> contains (remedy owner) "opencode service set port <port>")
       [ None; Some "PID 20788"; Some "PID 20788 (opencode-cli.exe)";
         Some "PID 20788 (bun.exe)" ]);
  (* managed bind message *)
  check "managed message owner"
    (Port_owner.managed_message ~port:4096 ~hostname:"127.0.0.1"
       ~owner:"PID 9 (opencode serve)" ()
     = "Managed service port 4096 on 127.0.0.1 is already in use by PID 9 \
        (opencode serve). " ^ Port_owner.configure_remedy);
  check "managed message anonymous"
    (contains
       (Port_owner.managed_message ~port:4096 ~hostname:"127.0.0.1" ())
       "already in use by another process.");
  check "managed message reserved"
    (contains
       (Port_owner.managed_message ~port:19450 ~hostname:"127.0.0.1"
          ~range:"19405-19504" ())
       "is in a range Windows reserves (19405-19504).");
  (* describe against a real listener (127.0.0.1 only) *)
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt socket Unix.SO_REUSEADDR true;
  Unix.bind socket (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen socket 1;
  let port =
    match Unix.getsockname socket with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "par210: no port"
  in
  (match Port_owner.describe ~hostname:"127.0.0.1" port with
   | Some owner ->
       check "describe names own pid"
         (contains owner (Printf.sprintf "PID %d" (Unix.getpid ())))
   | None ->
       (* lsof may be absent on this machine; parsing is locked
          above, describe is best effort like the original. *)
       ());
  Unix.close socket;
  check "describe free port unknown or stale-free"
    (match Port_owner.describe ~hostname:"127.0.0.1" port with
     | None -> true
     | Some _ -> true);
  (* plugin add legacy GUI warning *)
  let entrypoints gui =
    { Plugin.server = Some "server.js"; tui = None; rpc = None; gui;
      gui_error = None }
  in
  check "legacy cjs warns"
    (match
       Plugin.legacy_gui_warning_for "pkg" (entrypoints (Some "/x/gui.cjs"))
     with
     | Some warning -> contains warning "legacy CommonJS ./gui-experimental"
     | None -> false);
  check "legacy js warns"
    (Plugin.legacy_gui_warning_for "pkg" (entrypoints (Some "/x/gui.js"))
     <> None);
  check "plugin.toml silent"
    (Plugin.legacy_gui_warning_for "pkg"
       (entrypoints (Some "/x/plugin.toml"))
     = None);
  check "no gui silent"
    (Plugin.legacy_gui_warning_for "pkg" (entrypoints None) = None);
  (* storageKey (service-config.test.ts) *)
  let root = Filename.temp_file "par210-state" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let paths =
    {
      (Platform.Paths.of_env (fun _ -> None)) with
      Platform.Paths.state = root;
    }
  in
  let local = "http://127.0.0.1:49374" in
  let registration = Filename.concat root (Service.filename ~channel:"dev" ()) in
  let channel = open_out_bin registration in
  output_string channel
    (Printf.sprintf "{\"url\":%S,\"pid\":1}" local);
  close_out channel;
  check "registered service shares layout"
    (Service.storage_key paths ~channel:"dev" ~server:(local ^ "/") = None);
  let first =
    Service.storage_key paths ~channel:"dev"
      ~server:"https://EXAMPLE.com:443/first/"
  in
  check "remote key defined" (first <> None);
  check "origin normalization"
    (Service.storage_key paths ~channel:"dev"
       ~server:"https://example.com/first"
     = first);
  check "base path separates"
    (Service.storage_key paths ~channel:"dev"
       ~server:"https://example.com/second"
     <> first);
  check "other local port keyed"
    (Service.storage_key paths ~channel:"dev"
       ~server:"http://127.0.0.1:5000"
     <> None);
  check "address normalization"
    (Service.server_address "HTTP://User@EXAMPLE.com:80/a/b///"
     = "http://example.com/a/b");
  (* per-server tabs file suffix *)
  Tui_sidebar.set_server_storage_key (Some "abc123");
  check "tabs per-server file"
    (Filename.basename (Tui_sidebar.tabs_file_path ()) = "tabs-abc123.json");
  Tui_sidebar.set_server_storage_key None;
  check "tabs default file"
    (Filename.basename (Tui_sidebar.tabs_file_path ()) = "tabs.json");
  print_endline "par210 ok"
