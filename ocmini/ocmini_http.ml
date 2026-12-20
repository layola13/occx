(* Minimal HTTP/1.1 client for ocmini: TLS via sqrequest's Sq_tls
   linked in-process (merged only into ocmini; occ keeps sqrequest
   standalone), proxy from env (https_proxy > ALL_PROXY, http
   CONNECT and socks5/socks5h), chunked + content-length bodies,
   line streaming for SSE. *)

type url = {
  scheme : string;
  host : string;
  port : int;
  path : string;
  userinfo : string option;
}

let parse_url s =
  let find_sub sub =
    let n = String.length s and m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub "://" with
  | None -> Error ("bad url: " ^ s)
  | Some i ->
      let scheme = String.sub s 0 i in
      let rest = String.sub s (i + 3) (String.length s - i - 3) in
      let slash =
        match String.index_opt rest '/' with
        | Some j -> j
        | None -> String.length rest
      in
      let authority = String.sub rest 0 slash in
      let path =
        if slash < String.length rest then
          String.sub rest slash (String.length rest - slash)
        else "/"
      in
      let userinfo, authority =
        match String.rindex_opt authority '@' with
        | Some j ->
            ( Some (String.sub authority 0 j),
              String.sub authority (j + 1)
                (String.length authority - j - 1) )
        | None -> (None, authority)
      in
      let host, port =
        match String.rindex_opt authority ':' with
        | Some j ->
            ( String.sub authority 0 j,
              int_of_string_opt
                (String.sub authority (j + 1)
                   (String.length authority - j - 1))
              |> Option.value
                   ~default:(if scheme = "https" then 443 else 80) )
        | None -> (authority, if scheme = "https" then 443 else 80)
      in
      Ok { scheme; host; port; path; userinfo }

type channel = {
  read : Bytes.t -> int -> int -> int;
  write_all : string -> unit;
  close : unit -> unit;
}

let write_all_fd fd s =
  let b = Bytes.unsafe_of_string s in
  let rec go off =
    if off < Bytes.length b then
      go (off + Unix.write fd b off (Bytes.length b - off))
  in
  go 0

let read_exact read n =
  let buf = Bytes.create n in
  let rec go off =
    if off < n then begin
      let r = read buf off (n - off) in
      if r = 0 then failwith "connection closed by peer";
      go (off + r)
    end
  in
  go 0;
  Bytes.to_string buf

let tcp_connect host port =
  let addrs =
    Unix.getaddrinfo host (string_of_int port)
      [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
  in
  match addrs with
  | [] -> Error ("ENOTFOUND: cannot resolve " ^ host)
  | addr :: _ -> (
      let fd = Unix.socket addr.Unix.ai_family Unix.SOCK_STREAM 0 in
      try
        Unix.setsockopt_float fd Unix.SO_RCVTIMEO 120.0;
        Unix.setsockopt_float fd Unix.SO_SNDTIMEO 30.0;
        Unix.connect fd addr.Unix.ai_addr;
        Ok fd
      with Unix.Unix_error (err, _, _) ->
        (try Unix.close fd with _ -> ());
        Error
          ((match err with
            | Unix.ECONNREFUSED -> "ECONNREFUSED: "
            | Unix.ETIMEDOUT -> "ETIMEDOUT: "
            | _ -> "")
          ^ Unix.error_message err))

let base64 s =
  let tbl =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length s + 2) / 3 * 4) in
  let rec go i =
    if i < String.length s then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < String.length s then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < String.length s then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf tbl.[a lsr 2];
      Buffer.add_char buf tbl.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < String.length s then
           tbl.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < String.length s then tbl.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let proxy_env () =
  let get names =
    List.find_map
      (fun n ->
        match Sys.getenv_opt n with
        | Some v when String.trim v <> "" -> Some v
        | _ -> None)
      names
  in
  match get [ "https_proxy"; "HTTPS_PROXY" ] with
  | Some _ as v -> v
  | None -> get [ "all_proxy"; "ALL_PROXY" ]

let no_proxy_matches host =
  let entries =
    match Sys.getenv_opt "no_proxy" with
    | Some v -> v
    | None -> Option.value (Sys.getenv_opt "NO_PROXY") ~default:""
  in
  String.split_on_char ',' entries
  |> List.exists (fun e ->
         let e = String.trim e in
         e = host || e = "*"
         || (String.length e > 0
            && e.[0] = '.'
            && String.length host > String.length e
            && String.sub host (String.length host - String.length e)
                 (String.length e)
               = e))

(* Open raw channel to target, through proxy if configured. *)
let open_raw (target : url) =
  let direct () =
    match tcp_connect target.host target.port with
    | Error e -> Error e
    | Ok fd ->
        Ok
          {
            read = (fun b o l -> Unix.read fd b o l);
            write_all = write_all_fd fd;
            close = (fun () -> try Unix.close fd with _ -> ());
          }
  in
  match proxy_env () with
  | None -> direct ()
  | Some _ when no_proxy_matches target.host -> direct ()
  | Some proxy -> (
      match parse_url proxy with
      | Error e -> Error ("ERR_PROXY: " ^ e)
      | Ok p -> (
          match tcp_connect p.host p.port with
          | Error e -> Error ("ERR_PROXY_TUNNEL: " ^ e)
          | Ok fd -> (
              let read b o l = Unix.read fd b o l in
              let write = write_all_fd fd in
              try
                if p.scheme = "socks5" || p.scheme = "socks5h" then begin
                  write "\x05\x01\x00";
                  let resp = read_exact read 2 in
                  if resp.[0] <> '\x05' || resp.[1] <> '\x00' then
                    failwith "socks5 auth rejected";
                  let host = target.host in
                  write
                    ("\x05\x01\x00\x03"
                    ^ String.make 1 (Char.chr (String.length host))
                    ^ host
                    ^ String.make 1 (Char.chr (target.port lsr 8))
                    ^ String.make 1 (Char.chr (target.port land 0xff)));
                  let head = read_exact read 4 in
                  if head.[1] <> '\x00' then
                    failwith
                      (Printf.sprintf "socks5 connect failed (%d)"
                         (Char.code head.[1]));
                  let skip =
                    match head.[3] with
                    | '\x01' -> 4 + 2
                    | '\x03' ->
                        let l = read_exact read 1 in
                        Char.code l.[0] + 2
                    | '\x04' -> 16 + 2
                    | _ -> failwith "socks5 bad atyp"
                  in
                  ignore (read_exact read skip)
                end
                else begin
                  (* http CONNECT *)
                  let auth =
                    match p.userinfo with
                    | Some ui ->
                        "Proxy-Authorization: Basic " ^ base64 ui ^ "\r\n"
                    | None -> ""
                  in
                  write
                    (Printf.sprintf
                       "CONNECT %s:%d HTTP/1.1\r\nHost: %s:%d\r\n%s\r\n"
                       target.host target.port target.host target.port auth);
                  let buf = Buffer.create 256 in
                  let rec until_head () =
                    let s = Buffer.contents buf in
                    let n = String.length s in
                    if n >= 4 && String.sub s (n - 4) 4 = "\r\n\r\n" then s
                    else begin
                      let b = Bytes.create 1 in
                      let r = read b 0 1 in
                      if r = 0 then failwith "proxy closed";
                      Buffer.add_char buf (Bytes.get b 0);
                      until_head ()
                    end
                  in
                  let head = until_head () in
                  if not (Ocmini_lib.Ocmini_error.contains head " 200") then
                    failwith ("proxy CONNECT failed: " ^ head)
                end;
                Ok
                  {
                    read;
                    write_all = write;
                    close = (fun () -> try Unix.close fd with _ -> ());
                  }
              with Failure msg ->
                (try Unix.close fd with _ -> ());
                Error ("ERR_PROXY_TUNNEL: " ^ msg))))

let open_channel (target : url) =
  match open_raw target with
  | Error e -> Error e
  | Ok raw ->
      if target.scheme = "https" then
        match
          Sq_tls.connect_over ~host:target.host ~port:target.port
            ~raw_read:raw.read ~raw_write_all:raw.write_all
            ~raw_close:raw.close
        with
        | Ok conn ->
            Ok
              {
                read = conn.Sq_tls.read;
                write_all = conn.Sq_tls.write_all;
                close = conn.Sq_tls.close;
              }
        | Error e -> Error e
      else Ok raw

(* POST, stream body lines to [on_line]; returns (status, body_tail)
   where body_tail is the full body when status >= 400 (for error
   explanation), else "". *)
let post_stream ~url ~headers ~body ~on_line =
  match parse_url url with
  | Error e -> Error e
  | Ok target -> (
      match open_channel target with
      | Error e -> Error e
      | Ok ch -> (
          try
            let req = Buffer.create 512 in
            Buffer.add_string req
              (Printf.sprintf "POST %s HTTP/1.1\r\n" target.path);
            Buffer.add_string req
              (Printf.sprintf "Host: %s\r\n" target.host);
            List.iter
              (fun (k, v) ->
                Buffer.add_string req (Printf.sprintf "%s: %s\r\n" k v))
              headers;
            Buffer.add_string req
              (Printf.sprintf "Content-Length: %d\r\n" (String.length body));
            Buffer.add_string req "Connection: close\r\n\r\n";
            Buffer.add_string req body;
            ch.write_all (Buffer.contents req);
            (* buffered reader *)
            let pending = ref "" in
            let fill () =
              let b = Bytes.create 16384 in
              let r = ch.read b 0 (Bytes.length b) in
              if r = 0 then false
              else begin
                pending := !pending ^ Bytes.sub_string b 0 r;
                true
              end
            in
            let rec read_until marker =
              let s = !pending in
              let n = String.length s and m = String.length marker in
              let rec find i =
                if i + m > n then None
                else if String.sub s i m = marker then Some i
                else find (i + 1)
              in
              match find 0 with
              | Some i ->
                  let head = String.sub s 0 i in
                  pending := String.sub s (i + m) (n - i - m);
                  Some head
              | None -> if fill () then read_until marker else None
            in
            let head =
              match read_until "\r\n\r\n" with
              | Some h -> h
              | None -> failwith "no response head"
            in
            let status =
              match String.split_on_char ' ' head with
              | _ :: code :: _ -> int_of_string_opt code |> Option.value ~default:0
              | _ -> 0
            in
            let chunked =
              Ocmini_lib.Ocmini_error.contains (String.lowercase_ascii head)
                "transfer-encoding: chunked"
            in
            let collected = Buffer.create 256 in
            let emit_line line =
              if status >= 400 then begin
                Buffer.add_string collected line;
                Buffer.add_char collected '\n'
              end
              else on_line line
            in
            let line_buf = Buffer.create 256 in
            let feed_bytes s =
              String.iter
                (fun c ->
                  if c = '\n' then begin
                    let line = Buffer.contents line_buf in
                    Buffer.clear line_buf;
                    let line =
                      if
                        String.length line > 0
                        && line.[String.length line - 1] = '\r'
                      then String.sub line 0 (String.length line - 1)
                      else line
                    in
                    emit_line line
                  end
                  else Buffer.add_char line_buf c)
                s
            in
            if chunked then begin
              let rec chunks () =
                match read_until "\r\n" with
                | None -> ()
                | Some size_line ->
                    let size =
                      int_of_string_opt ("0x" ^ String.trim size_line)
                      |> Option.value ~default:0
                    in
                    if size = 0 then ()
                    else begin
                      let rec take n =
                        if n > 0 then
                          if String.length !pending = 0 then begin
                            if fill () then take n
                          end
                          else begin
                            let k = min n (String.length !pending) in
                            feed_bytes (String.sub !pending 0 k);
                            pending :=
                              String.sub !pending k
                                (String.length !pending - k);
                            take (n - k)
                          end
                      in
                      take size;
                      ignore (read_until "\r\n");
                      chunks ()
                    end
              in
              chunks ()
            end
            else begin
              if !pending <> "" then begin
                feed_bytes !pending;
                pending := ""
              end;
              let rec drain () =
                let b = Bytes.create 16384 in
                let r = ch.read b 0 (Bytes.length b) in
                if r > 0 then begin
                  feed_bytes (Bytes.sub_string b 0 r);
                  drain ()
                end
              in
              drain ()
            end;
            if Buffer.length line_buf > 0 then
              emit_line (Buffer.contents line_buf);
            ch.close ();
            Ok (status, Buffer.contents collected)
          with
          | Failure msg ->
              (try ch.close () with _ -> ());
              Error msg
          | Unix.Unix_error (err, _, _) ->
              (try ch.close () with _ -> ());
              Error (Unix.error_message err)))
