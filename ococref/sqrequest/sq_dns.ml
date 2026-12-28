(* DNS resolution with an Android/Termux fallback.

   musl's getaddrinfo reads /etc/resolv.conf, which does not
   exist on Android (Termux keeps its own under $PREFIX/etc,
   and the Google Play Termux build may not even have that
   seeded).  When the system resolver fails, fall back to a
   plain UDP DNS query (A + AAAA) against, in order:
   $OCC_DNS_SERVERS (comma separated), nameservers from
   $PREFIX/etc/resolv.conf, then 1.1.1.1 / 8.8.8.8.  This is
   only a fallback: a working system resolver (desktop,
   F-Droid Termux, proot) is always preferred, so behaviour
   there is unchanged. *)

let nameservers () =
  let from_env =
    match Sys.getenv_opt "OCC_DNS_SERVERS" with
    | Some s when s <> "" ->
        String.split_on_char ',' s
        |> List.map String.trim
        |> List.filter (fun x -> x <> "")
    | _ -> []
  in
  let from_prefix =
    match Sys.getenv_opt "PREFIX" with
    | Some prefix when prefix <> "" -> (
        try
          let ic = open_in (prefix ^ "/etc/resolv.conf") in
          let acc = ref [] in
          (try
             while true do
               let line = input_line ic in
               match
                 String.split_on_char ' ' (String.trim line)
                 |> List.filter (fun x -> x <> "")
               with
               | "nameserver" :: ip :: _ -> acc := ip :: !acc
               | _ -> ()
             done
           with End_of_file -> ());
          close_in ic;
          List.rev !acc
        with Sys_error _ -> [])
    | _ -> []
  in
  match from_env @ from_prefix with
  | [] -> [ "1.1.1.1"; "8.8.8.8" ]
  | servers -> servers

let encode_name host =
  let buf = Buffer.create 64 in
  String.split_on_char '.' host
  |> List.iter (fun label ->
         if label <> "" then begin
           Buffer.add_char buf (Char.chr (String.length label));
           Buffer.add_string buf label
         end);
  Buffer.add_char buf '\000';
  Buffer.contents buf

let query_packet ~id ~host ~qtype =
  let buf = Buffer.create 64 in
  let u16 n =
    Buffer.add_char buf (Char.chr ((n lsr 8) land 0xff));
    Buffer.add_char buf (Char.chr (n land 0xff))
  in
  u16 id;
  u16 0x0100 (* RD *);
  u16 1;
  u16 0;
  u16 0;
  u16 0;
  Buffer.add_string buf (encode_name host);
  u16 qtype;
  u16 1 (* IN *);
  Buffer.contents buf

(* Skip a possibly-compressed DNS name at [pos]; return the
   offset just past it in the original stream. *)
let skip_name msg pos =
  let len = String.length msg in
  let rec go pos jumped =
    if pos >= len then None
    else
      let n = Char.code msg.[pos] in
      if n = 0 then Some (if jumped then pos else pos + 1)
      else if n land 0xc0 = 0xc0 then
        if pos + 1 >= len then None
        else if jumped then Some pos
        else Some (pos + 2)
      else go (pos + 1 + n) jumped
  in
  go pos false

let parse_answers msg ~qtype =
  let len = String.length msg in
  let u16 pos =
    if pos + 1 >= len then None
    else Some ((Char.code msg.[pos] lsl 8) lor Char.code msg.[pos + 1])
  in
  match (u16 4, u16 6) with
  | Some qd, Some an -> (
      let rec skip_questions pos n =
        if n = 0 then Some pos
        else
          match skip_name msg pos with
          | Some p -> skip_questions (p + 4) (n - 1)
          | None -> None
      in
      match skip_questions 12 qd with
      | None -> []
      | Some start ->
          let rec loop pos n acc =
            if n = 0 then List.rev acc
            else
              match skip_name msg pos with
              | None -> List.rev acc
              | Some p -> (
                  match (u16 p, u16 (p + 8)) with
                  | Some typ, Some rdlen ->
                      let rdata = p + 10 in
                      let acc =
                        if typ = qtype && rdata + rdlen <= len then
                          let raw = String.sub msg rdata rdlen in
                          if qtype = 1 && rdlen = 4 then
                            Printf.sprintf "%d.%d.%d.%d"
                              (Char.code raw.[0]) (Char.code raw.[1])
                              (Char.code raw.[2]) (Char.code raw.[3])
                            :: acc
                          else if qtype = 28 && rdlen = 16 then
                            let parts =
                              List.init 8 (fun i ->
                                  Printf.sprintf "%x"
                                    ((Char.code raw.[2 * i] lsl 8)
                                     lor Char.code raw.[(2 * i) + 1]))
                            in
                            String.concat ":" parts :: acc
                          else acc
                        else acc
                      in
                      loop (rdata + rdlen) (n - 1) acc
                  | _ -> List.rev acc)
          in
          loop start an [])
  | _ -> []

let udp_query ~server ~host ~qtype =
  try
    let id = Random.int 65536 in
    let packet = query_packet ~id ~host ~qtype in
    let family =
      if String.contains server ':' then Unix.PF_INET6 else Unix.PF_INET
    in
    let fd = Unix.socket family Unix.SOCK_DGRAM 0 in
    Fun.protect
      ~finally:(fun () -> try Unix.close fd with _ -> ())
      (fun () ->
        Unix.setsockopt_float fd Unix.SO_RCVTIMEO 3.0;
        let addr =
          Unix.ADDR_INET (Unix.inet_addr_of_string server, 53)
        in
        ignore
          (Unix.sendto fd (Bytes.of_string packet) 0
             (String.length packet) [] addr);
        let buf = Bytes.create 4096 in
        let n, _ = Unix.recvfrom fd buf 0 (Bytes.length buf) [] in
        parse_answers (Bytes.sub_string buf 0 n) ~qtype)
  with _ -> []

let fallback_addrs ~host ~port =
  let servers = nameservers () in
  let ips =
    List.concat_map
      (fun qtype ->
        let rec try_servers = function
          | [] -> []
          | server :: rest -> (
              match udp_query ~server ~host ~qtype with
              | [] -> try_servers rest
              | ips -> ips)
        in
        try_servers servers)
      [ 1; 28 ]
  in
  List.filter_map
    (fun ip ->
      try
        let inet = Unix.inet_addr_of_string ip in
        let family =
          if String.contains ip ':' then Unix.PF_INET6 else Unix.PF_INET
        in
        Some
          {
            Unix.ai_family = family;
            ai_socktype = Unix.SOCK_STREAM;
            ai_protocol = 0;
            ai_addr = Unix.ADDR_INET (inet, port);
            ai_canonname = "";
          }
      with _ -> None)
    ips

(* Same shape as the getaddrinfo calls it replaces. *)
let literal_addrs ~host ~port =
  let ip =
    if host = "localhost" then Some "127.0.0.1"
    else
      try
        ignore (Unix.inet_addr_of_string host);
        Some host
      with _ -> None
  in
  match ip with
  | None -> []
  | Some ip ->
      [
        {
          Unix.ai_family =
            (if String.contains ip ':' then Unix.PF_INET6
             else Unix.PF_INET);
          ai_socktype = Unix.SOCK_STREAM;
          ai_protocol = 0;
          ai_addr = Unix.ADDR_INET (Unix.inet_addr_of_string ip, port);
          ai_canonname = "";
        };
      ]

let getaddrinfo host port =
  match literal_addrs ~host ~port with
  | _ :: _ as addrs -> addrs
  | [] ->
  if Sys.getenv_opt "OCC_DNS_FALLBACK" = Some "1" then
    fallback_addrs ~host ~port
  else
  match
    Unix.getaddrinfo host (string_of_int port)
      [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
  with
  | [] -> fallback_addrs ~host ~port
  | addrs -> addrs
  | exception Unix.Unix_error _ -> fallback_addrs ~host ~port
