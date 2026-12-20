(* PSK ClientHello parity (pskparity): sqrequest resident host,
   three sequential requests to one local TLS 1.3 host that closes
   each connection and issues NewSessionTickets. The server peeks
   each ClientHello and logs its extension sequence.

   Reference shape measured 2026-12-20 against Bun 1.4.4 fetch
   (the original's transport), same local server, same scenario:
     hello 1: 0,23,65281,10,11,35,16,5,13,18,51,45,43
     hello 2: same + 41 (pre_shared_key, last)
     hello 3: same + 41
   i.e. Bun DOES resume: the second ClientHello appends ext 41.
   sqrequest must produce the identical sequences (1:1
   fingerprint); disabling PSK would deviate from Bun.
   Skips when python3/openssl or the sqrequest binary is absent. *)

let check name cond =
  if not cond then failwith ("pskparity: " ^ name)

let sqrequest_bin () =
  let candidates =
    [ "../sqrequest/sqrequest.exe";
      "_build/default/sqrequest/sqrequest.exe" ]
  in
  List.find_opt Sys.file_exists candidates

let have cmd =
  Sys.command (Printf.sprintf "command -v %s >/dev/null 2>&1" cmd) = 0

let server_py =
  {|import ssl, socket, struct, sys, time
port = int(sys.argv[1]); cert = sys.argv[2]; key = sys.argv[3]
def exts_of(data):
    rec_len = struct.unpack(">H", data[3:5])[0]
    body = data[5:5+rec_len]
    hs_len = int.from_bytes(body[1:4], "big")
    ch = body[4:4+hs_len]
    p = 2 + 32
    p += 1 + ch[p]
    p += 2 + struct.unpack(">H", ch[p:p+2])[0]
    p += 1 + ch[p]
    exts = []
    total = struct.unpack(">H", ch[p:p+2])[0]; p += 2
    end = min(len(ch), p + total)
    while p + 4 <= end:
        etype, elen = struct.unpack(">HH", ch[p:p+4]); p += 4
        exts.append(str(etype)); p += elen
    return ",".join(exts)
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.minimum_version = ssl.TLSVersion.TLSv1_3
ctx.maximum_version = ssl.TLSVersion.TLSv1_3
ctx.load_cert_chain(cert, key)
ls = socket.socket()
ls.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
ls.bind(('127.0.0.1', port)); ls.listen(5)
print('ready', flush=True)
for _ in range(3):
    c, _ = ls.accept()
    c.settimeout(10)
    try:
        print('exts=' + exts_of(c.recv(65536, socket.MSG_PEEK)), flush=True)
        s = ctx.wrap_socket(c, server_side=True)
        data = b''
        while b'\r\n\r\n' not in data:
            chunk = s.recv(4096)
            if not chunk: break
            data += chunk
        s.sendall(b'HTTP/1.1 200 OK\r\ncontent-length: 5\r\n'
                  b'connection: close\r\n\r\nhello')
        time.sleep(0.3)
        s.close()
    except Exception as e:
        print('error %r' % (e,), flush=True)
|}

let free_port () =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let port =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (_, p) -> p
    | _ -> failwith "pskparity: getsockname"
  in
  Unix.close fd;
  port

let write_file path body =
  let oc = open_out path in
  output_string oc body;
  close_out oc

let () =
  match sqrequest_bin () with
  | None -> print_endline "test_pskparity skipped (no sqrequest binary)"
  | Some bin ->
      if not (have "python3" && have "openssl") then
        print_endline "test_pskparity skipped (no python3/openssl)"
      else begin
        ignore (Unix.alarm 60);
        let dir = Filename.temp_file "pskparity-" "" in
        Unix.unlink dir;
        Unix.mkdir dir 0o755;
        write_file (Filename.concat dir "server.py") server_py;
        let rc =
          Sys.command
            (Printf.sprintf
               "openssl req -x509 -newkey rsa:2048 -keyout %s/key.pem \
                -out %s/cert.pem -days 1 -nodes -subj /CN=localhost \
                -addext subjectAltName=DNS:localhost >/dev/null 2>&1"
               dir dir)
        in
        check "certgen" (rc = 0);
        let port = free_port () in
        let log_path = Filename.concat dir "server.log" in
        let log_fd =
          Unix.openfile log_path
            [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o644
        in
        let server_pid =
          Unix.create_process "python3"
            [| "python3"; Filename.concat dir "server.py";
               string_of_int port; Filename.concat dir "cert.pem";
               Filename.concat dir "key.pem" |]
            Unix.stdin log_fd log_fd
        in
        Unix.close log_fd;
        Unix.sleepf 0.7;
        let env =
          Array.of_list
            (("SQREQUEST_CA_FILE=" ^ Filename.concat dir "cert.pem")
             :: List.filter
                  (fun e ->
                     let lower = String.lowercase_ascii e in
                     not
                       (String.length lower >= 6
                        && (String.sub lower 0 6 = "http_p"
                            || String.sub lower 0 6 = "https_"
                            || String.sub lower 0 6 = "all_pr")))
                  (Array.to_list (Unix.environment ())))
        in
        let in_r, in_w = Unix.pipe () in
        let out_r, out_w = Unix.pipe () in
        List.iter Unix.set_close_on_exec [ in_r; in_w; out_r; out_w ];
        let host_pid =
          Unix.create_process_env bin [| bin |] env in_r out_w
            Unix.stderr
        in
        Unix.close in_r;
        Unix.close out_w;
        let ic = Unix.in_channel_of_descr out_r in
        let oc = Unix.out_channel_of_descr in_w in
        let request id =
          Printf.fprintf oc
            "{\"id\":%d,\"url\":\"https://localhost:%d/\",\"method\":\"GET\",\
             \"headers\":{},\"body_len\":0}\n"
            id port;
          flush oc;
          let rec loop () =
            let line = input_line ic in
            let has sub =
              let n = String.length line and m = String.length sub in
              let rec go i =
                i + m <= n && (String.sub line i m = sub || go (i + 1))
              in
              go 0
            in
            if has "\"type\":\"chunk\"" then begin
              let key = "\"len\":" in
              let i =
                let rec find i =
                  if String.sub line i (String.length key) = key then i
                  else find (i + 1)
                in
                find 0
              in
              let len =
                int_of_string
                  (String.sub line (i + String.length key)
                     (String.length line - i - String.length key - 1))
              in
              really_input ic (Bytes.create len) 0 len;
              loop ()
            end
            else if has "\"type\":\"end\"" then ()
            else if has "\"type\":\"error\"" then
              failwith ("pskparity: sqrequest error frame: " ^ line)
            else loop ()
          in
          loop ();
          Unix.sleepf 0.3
        in
        List.iter request [ 1; 2; 3 ];
        close_out oc;
        close_in ic;
        ignore (Unix.waitpid [] host_pid);
        ignore (Unix.waitpid [] server_pid);
        let ic = open_in log_path in
        let lines = ref [] in
        (try
           while true do
             lines := input_line ic :: !lines
           done
         with End_of_file -> ());
        close_in ic;
        let exts =
          List.filter
            (fun l ->
               String.length l >= 5 && String.sub l 0 5 = "exts=")
            (List.rev !lines)
        in
        let first = "exts=0,23,65281,10,11,35,16,5,13,18,51,45,43" in
        check
          ("hello shapes: " ^ String.concat " | " exts)
          (exts = [ first; first ^ ",41"; first ^ ",41" ]);
        print_endline "test_pskparity ok"
      end
