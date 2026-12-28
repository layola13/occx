(* Managed-proxy routing, listener handoff, transparent-TCP relay
   pieces: proxy env planning/rewriting, host-bridge route spec,
   connection slots, synthetic DNS names + wire answer, pending
   socket-owner table keys, SOCKS5 handshake framing, TCP packet
   endpoint admission, namespace setup constants/arguments.

   Upstream: codex-rs/linux-sandbox/src/{proxy_routing,
   proxy_lifecycle,managed_tcp,managed_tcp_dns,managed_tcp_pending,
   managed_tcp_stack,tcp_namespace,tcp_net_setup}.rs,
   codex-rs/network-proxy/src/proxy.rs (PROXY_ENV_KEYS /
   PROXY_URL_ENV_KEYS spellings), network-proxy/src/attribution.rs
   (PROXY_ATTRIBUTION_TOKEN_ENV_KEY). Baseline: openai/codex
   HEAD 52baeae.

   managed_tcp_stack.rs run (smoltcp interface/socket-set drive
   loop + TCP state machine), tcp_namespace.rs create
   (unshare/TUN ioctl C batch), and proxy_routing.rs bridge
   spawn + bidirectional copy are transcribed in
   Codex_managed_tcp_stack / Codex_mount_projection_policy; planning,
   spec codec, handoff validation and slot policy are here.
   No network testing this round (user hard rule 2026-12-23).
   ococ reuse: C stub shape from ococ lib/spawn_stubs.c; ococ
   sqrequest proxy handling carries opencode semantics and is not
   reused (CONTRACT section 6). *)

external send_listener_stub : int -> int -> int = "caml_codex_send_listener"
external receive_listener_stub : int -> int * bool * bool * int list
  = "caml_codex_receive_listener"
external listener_info : int -> string = "caml_codex_listener_info"
external ensure_loopback_up_stub : unit -> unit
  = "caml_codex_ensure_loopback_up"
external fcntl_getfd : int -> int = "caml_codex_fcntl_getfd"
external fcntl_setfd : int -> int -> unit = "caml_codex_fcntl_setfd"

(* ---- network-proxy env key spellings (proxy.rs) ---- *)

let proxy_url_env_keys =
  [ "HTTP_PROXY"; "HTTPS_PROXY"; "WS_PROXY"; "WSS_PROXY"; "ALL_PROXY";
    "FTP_PROXY"; "YARN_HTTP_PROXY"; "YARN_HTTPS_PROXY";
    "NPM_CONFIG_HTTP_PROXY"; "NPM_CONFIG_HTTPS_PROXY"; "NPM_CONFIG_PROXY";
    "BUNDLE_HTTP_PROXY"; "BUNDLE_HTTPS_PROXY"; "PIP_PROXY";
    "DOCKER_HTTP_PROXY"; "DOCKER_HTTPS_PROXY" ]

let proxy_env_keys =
  [ "CODEX_NETWORK_PROXY_ACTIVE";
    (* CREDENTIAL_BROKER_ACTIVE_ENV_KEY / BROKERED_CREDENTIALS_ENV_KEY
       spellings live in network-proxy credential broker; registered
       in COVERAGE.md, not guessed here. *)
    "CODEX_NETWORK_ALLOW_LOCAL_BINDING";
    "CODEX_NETWORK_PROXY_ATTRIBUTION"; "ELECTRON_GET_USE_PROXY";
    "NODE_USE_ENV_PROXY"; "HTTP_PROXY"; "HTTPS_PROXY"; "http_proxy";
    "https_proxy"; "YARN_HTTP_PROXY"; "YARN_HTTPS_PROXY";
    "npm_config_http_proxy"; "npm_config_https_proxy"; "npm_config_proxy";
    "NPM_CONFIG_HTTP_PROXY"; "NPM_CONFIG_HTTPS_PROXY"; "NPM_CONFIG_PROXY";
    "BUNDLE_HTTP_PROXY"; "BUNDLE_HTTPS_PROXY"; "PIP_PROXY";
    "DOCKER_HTTP_PROXY"; "DOCKER_HTTPS_PROXY"; "WS_PROXY"; "WSS_PROXY";
    "ws_proxy"; "wss_proxy"; "NO_PROXY"; "no_proxy"; "npm_config_noproxy";
    "NPM_CONFIG_NOPROXY"; "YARN_NO_PROXY"; "BUNDLE_NO_PROXY"; "ALL_PROXY";
    "all_proxy"; "FTP_PROXY"; "ftp_proxy" ]

let proxy_attribution_token_env_key = "CODEX_NETWORK_PROXY_ATTRIBUTION"

(* ---- proxy_routing.rs pure planning ---- *)

let host_bridge_ready = 1
let loopback_interface_name = "lo"
let proxy_handoff_timeout_s = 30
let proxy_max_connections = 128

(* Only exact key spellings overwritten by managed setup may
   nominate a host socket. A caller-controlled mixed-case alias can
   otherwise create a second bridge. (Supersedes the satellite
   approximation in codex_linux_sandbox.) *)
let is_proxy_env_key key =
  List.mem key proxy_env_keys
  && List.exists
       (fun url_key ->
         String.lowercase_ascii key = String.lowercase_ascii url_key)
       proxy_url_env_keys

let is_loopback_host host =
  String.lowercase_ascii host = "localhost" || host = "127.0.0.1"
  || host = "::1"

let default_proxy_port = function
  | "https" -> 443
  | "socks5" | "socks5h" | "socks4" | "socks4a" -> 1080
  | _ -> 80

type proxy_endpoint = { ip : string; port : int }

(* Minimal URL split for proxy values: [scheme://][userinfo@]host
   [:port][/path][?query][#fragment]. Host may be [::1]. *)
type proxy_url = {
  scheme : string;
  userinfo : string option;
  host : string;
  port : int option;
  suffix : string; (* path/query/fragment, may be "" *)
  had_scheme : bool;
}

let parse_proxy_url value =
  let had_scheme, scheme, rest =
    match String.index_opt value ':' with
    | Some i
      when i + 2 < String.length value
           && String.sub value (i + 1) 2 = "//" ->
        ( true,
          String.lowercase_ascii (String.sub value 0 i),
          String.sub value (i + 3) (String.length value - i - 3) )
    | _ -> (false, "http", value)
  in
  if scheme = "" then None
  else
    let authority, suffix =
      let rec find i =
        if i >= String.length rest then (rest, "")
        else if rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#' then
          (String.sub rest 0 i, String.sub rest i (String.length rest - i))
        else find (i + 1)
      in
      find 0
    in
    let userinfo, hostport =
      match String.rindex_opt authority '@' with
      | Some i ->
          ( Some (String.sub authority 0 i),
            String.sub authority (i + 1) (String.length authority - i - 1) )
      | None -> (None, authority)
    in
    let host, port_text =
      if String.length hostport > 0 && hostport.[0] = '[' then
        match String.index_opt hostport ']' with
        | Some i ->
            let host = String.sub hostport 1 (i - 1) in
            let rest =
              String.sub hostport (i + 1) (String.length hostport - i - 1)
            in
            if rest = "" then (host, None)
            else if rest.[0] = ':' then
              (host, Some (String.sub rest 1 (String.length rest - 1)))
            else (host, Some rest)
        | None -> (hostport, None)
      else
        match String.rindex_opt hostport ':' with
        | Some i ->
            ( String.sub hostport 0 i,
              Some
                (String.sub hostport (i + 1)
                   (String.length hostport - i - 1)) )
        | None -> (hostport, None)
    in
    if host = "" then None
    else
      match port_text with
      | None -> Some { scheme; userinfo; host; port = None; suffix; had_scheme }
      | Some text -> (
          match int_of_string_opt text with
          | Some port when port >= 0 && port <= 65535 ->
              Some { scheme; userinfo; host; port = Some port; suffix; had_scheme }
          | _ -> None)

let parse_loopback_proxy_endpoint proxy_url =
  match parse_proxy_url proxy_url with
  | None -> None
  | Some url ->
      if not (is_loopback_host url.host) then None
      else
        let port =
          match url.port with
          | Some port -> port
          | None -> default_proxy_port url.scheme
        in
        if port = 0 then None
        else
          let ip =
            if String.lowercase_ascii url.host = "localhost" then "127.0.0.1"
            else url.host
          in
          Some { ip; port }

type planned_proxy_route = { env_key : string; endpoint : proxy_endpoint }
type proxy_route_plan = { routes : planned_proxy_route list; has_proxy_config : bool }

(* plan_proxy_routes: only the managed policy can authorize a
   bridge to a host port. An older controller that supplied no
   port grants must fail closed even when the environment names a
   proxy. *)
let plan_proxy_routes env ~loopback_ports =
  let rec go routes has_proxy_config = function
    | [] ->
        Ok
          { routes =
              List.sort
                (fun a b -> String.compare a.env_key b.env_key)
                routes;
            has_proxy_config }
    | (key, value) :: rest ->
        if not (is_proxy_env_key key) then go routes has_proxy_config rest
        else
          let trimmed = String.trim value in
          if trimmed = "" then go routes has_proxy_config rest
          else
            match parse_loopback_proxy_endpoint trimmed with
            | None -> go routes true rest
            | Some endpoint ->
                if loopback_ports = [] then go routes true rest
                else if not (List.mem endpoint.port loopback_ports) then
                  Error
                    "proxy endpoint is outside the managed sandbox context"
                else
                  go ({ env_key = key; endpoint } :: routes) true rest
  in
  go [] false env

(* extract_attribution_token_and_plan: the token leaves the env
   before planning (and is removed from the process env upstream
   before bubblewrap/bridge threads start). *)
let extract_attribution_token_and_plan env ~loopback_ports =
  let token = List.assoc_opt proxy_attribution_token_env_key env in
  let env =
    List.filter (fun (key, _) -> key <> proxy_attribution_token_env_key) env
  in
  match plan_proxy_routes env ~loopback_ports with
  | Ok plan -> Ok (token, plan)
  | Error e -> Error e

(* prepare_host_proxy_route_spec refusal wording. *)
let proxy_route_spec_refusal ~transparent_tcp ~loopback_ports plan =
  if transparent_tcp && loopback_ports = [] then
    Some
      "transparent TCP proxy endpoint is outside the managed sandbox context"
  else if plan.routes = [] && loopback_ports <> [] then
    Some
      (if plan.has_proxy_config then
         "managed proxy mode requires a proxy endpoint on an allowed loopback port"
       else "managed proxy mode requires proxy environment variables")
  else None

(* rewrite_proxy_env_value: host becomes 127.0.0.1, port becomes
   the in-netns listener port; scheme-less and trailing-slash
   spellings are preserved. *)
let rewrite_proxy_env_value proxy_url local_port =
  match parse_proxy_url proxy_url with
  | None -> None
  | Some url ->
      let authority =
        (match url.userinfo with Some u -> u ^ "@" | None -> "")
        ^ Printf.sprintf "127.0.0.1:%d" local_port
      in
      let suffix = if url.suffix = "" then "/" else url.suffix in
      let rewritten = url.scheme ^ "://" ^ authority ^ suffix in
      let rewritten =
        if url.had_scheme then rewritten
        else
          let prefix = "http://" in
          if
            String.length rewritten > String.length prefix
            && String.sub rewritten 0 (String.length prefix) = prefix
          then
            String.sub rewritten (String.length prefix)
              (String.length rewritten - String.length prefix)
          else rewritten
      in
      let rewritten =
        if
          (not (String.length proxy_url > 0
                && proxy_url.[String.length proxy_url - 1] = '/'))
          && (not (String.contains proxy_url '?'))
          && (not (String.contains proxy_url '#'))
          && String.length rewritten > 0
          && rewritten.[String.length rewritten - 1] = '/'
        then String.sub rewritten 0 (String.length rewritten - 1)
        else rewritten
      in
      Some rewritten

(* ProxyRouteSpec serde shape: {"routes":[{"env_key":..,
   "control_fd":..}]} *)
type proxy_route_entry = { env_key : string; control_fd : int }

let proxy_route_spec_to_json routes =
  "{\"routes\":["
  ^ String.concat ","
      (List.map
         (fun r ->
           Printf.sprintf "{\"env_key\":\"%s\",\"control_fd\":%d}" r.env_key
             r.control_fd)
         routes)
  ^ "]}"

(* activate_proxy_routes_in_netns validation wording (the socket
   handoff itself is below). *)
let proxy_activate_validate ~routes ~loopback_ports =
  if (routes = []) <> (loopback_ports = []) then
    Error "proxy routes do not match the managed loopback port policy"
  else
    match
      List.find_opt (fun r -> r.control_fd <= 2) routes
    with
    | Some _ ->
        Error "proxy bootstrap channel must not use standard descriptors"
    | None -> Ok ()

let proxy_missing_env_key key =
  Printf.sprintf "missing proxy env key %s" key

let proxy_rewrite_failure key =
  Printf.sprintf "could not rewrite proxy URL for env key %s" key

(* ALL_PROXY socks bridge detection after rewrite. *)
let proxy_socks_bridge_port ~env_key ~rewritten ~local_port =
  if env_key <> "ALL_PROXY" then None
  else
    match parse_proxy_url rewritten with
    | Some url when url.scheme = "socks5h" || url.scheme = "socks5" ->
        Some local_port
    | _ -> None

(* ConnectionSlots: each connection worker holds a permit until it
   exits. TransparentTcp waits in the accept loop; Explicit drops
   the connection when no slot is free. *)
type connection_slots = { mutable available : int }

let connection_slots_new () = { available = proxy_max_connections }

type slot_decision = Acquired | Wait_for_slot | Drop_connection

let connection_slots_try_acquire slots ~transparent_tcp =
  if slots.available > 0 then begin
    slots.available <- slots.available - 1;
    Acquired
  end
  else if transparent_tcp then Wait_for_slot
  else Drop_connection

let connection_slots_release slots =
  if slots.available < proxy_max_connections then
    slots.available <- slots.available + 1

(* run_host_bridge accept-loop errno policy: keep the listener
   available when descriptor pressure subsides. *)
let host_bridge_accept_retry errno =
  errno = Unix.EMFILE || errno = Unix.ENFILE

let host_bridge_startup_failure error =
  Printf.sprintf "failed to start host proxy bridges: %s" error

(* bind_local_loopback_listener retry policy. *)
let loopback_bind_retry errno =
  errno = Unix.EADDRNOTAVAIL || errno = Unix.ENETUNREACH

let ensure_loopback_interface_up () = ensure_loopback_up_stub ()

(* copy_and_shutdown stalled-peer policy: let the other direction
   flush queued bytes; a stalled peer must still release the
   permit after 1s. *)
let bridge_copy_stall_timeout_s = 1
let bridge_thread_panicked = "bridge thread panicked"

(* ---- proxy_lifecycle.rs ---- *)

let listener_message = 1

(* send_listener: missing control header / short send wording. *)
let send_listener channel listener =
  try
    let sent = send_listener_stub channel listener in
    if sent <> 1 then Error "failed to transfer proxy listener" else Ok ()
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* receive_listener validation over the drained ancillary data:
   alignment headroom can fit extra descriptors; own all of them
   before checking the count. *)
let validate_listener_handoff ~byte ~truncated ~unexpected ~descriptors =
  if
    byte <> listener_message || truncated || unexpected
    || List.length descriptors <> 1
  then Error "invalid proxy listener handoff"
  else Ok (List.hd descriptors)

(* Listener shape: TCP stream, accepting, IPv4 loopback, non-zero
   port. SOCK_STREAM=1, IPPROTO_TCP=6, AF_INET=2 on Linux. *)
let validate_proxy_listener fd =
  match String.split_on_char ' ' (listener_info fd) with
  | [ ty; protocol; acceptconn; family; ip; port ] ->
      if ty <> "1" || protocol <> "6" || acceptconn <> "1" then
        Error "proxy handoff requires a TCP listener"
      else if family <> "2" || ip <> "127.0.0.1" || port = "0" then
        Error "proxy listener must be bound to IPv4 loopback"
      else Ok ()
  | _ -> Error "proxy handoff requires a TCP listener"

let receive_listener channel =
  try
    let byte, truncated, unexpected, descriptors =
      receive_listener_stub channel
    in
    match
      validate_listener_handoff ~byte ~truncated ~unexpected ~descriptors
    with
    | Error e ->
        List.iter
          (fun fd -> Unix.close (Obj.magic fd : Unix.file_descr))
          descriptors;
        Error e
    | Ok fd -> (
        match validate_proxy_listener fd with
        | Ok () -> Ok fd
        | Error e ->
            Unix.close (Obj.magic fd : Unix.file_descr);
            Error e)
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* detach_bridge_stdio: /dev/null onto 0/1/2 with the full
   upstream fallback ladder -- a /dev/null open failure still
   redirects bridge output away from the inherited stdio, and
   temporary descriptors above stdio are closed on every arm. *)
let detach_bridge_stdio () =
  let fd_of (d : Unix.file_descr) : int = Obj.magic d in
  let close_temp fd =
    if fd_of fd > 2 then try Unix.close fd with _ -> ()
  in
  let redirect_bridge_output source =
    Unix.dup2 source Unix.stdout;
    Unix.dup2 source Unix.stderr
  in
  match
    (try Ok (Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0)
     with Unix.Unix_error (e, _, _) -> Error e)
  with
  | Error open_error ->
      if fcntl_getfd 0 < 0 then
        raise (Unix.Unix_error (open_error, "open", "/dev/null"))
      else redirect_bridge_output Unix.stdin
  | Ok null_read -> (
      match
        (try Ok (Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0)
         with Unix.Unix_error (e, _, _) -> Error e)
      with
      | Error _ ->
          (try Unix.dup2 null_read Unix.stdin
           with Unix.Unix_error (e, fn, arg) ->
             close_temp null_read;
             raise (Unix.Unix_error (e, fn, arg)));
          (try redirect_bridge_output null_read
           with Unix.Unix_error (e, fn, arg) ->
             close_temp null_read;
             raise (Unix.Unix_error (e, fn, arg)));
          close_temp null_read
      | Ok null_write ->
          (try
             Unix.dup2 null_read Unix.stdin;
             Unix.dup2 null_write Unix.stdout;
             Unix.dup2 null_write Unix.stderr
           with Unix.Unix_error (e, fn, arg) ->
             close_temp null_read;
             close_temp null_write;
             raise (Unix.Unix_error (e, fn, arg)));
          (* Success-path temp closes propagate upstream. *)
          if fd_of null_read > 2 then Unix.close null_read;
          if fd_of null_write > 2 then Unix.close null_write;
          ())

(* move_fd_above_stdio (proxy_lifecycle.rs). *)
external move_fd_above_stdio : int -> int = "caml_codex_move_fd_above_stdio"

(* private_bridge_control fallback: descriptor numbers to close
   after unshare(CLONE_FILES) -- everything above stdio except the
   control descriptor itself. *)
let private_bridge_close_list ~control fds =
  List.filter (fun fd -> fd > 2 && fd <> control) fds

(* ---- managed_tcp_dns.rs: Names + wire answer ---- *)

let dns_max_names = 8192
let dns_v4_base = 0xc6120000 (* 198.18.0.0 *)
let dns_v6_base_hi = 0xfdc0de00 (* fdc0:de00::/32 prefix word *)
let dns_answer_ttl = 60
let dns_max_packet = 4096
let dns_tcp_workers = 4
let dns_tcp_max_queries = 32
let dns_tcp_timeout_s = 2

(* Append only: both synthetic address families encode the same
   one-based index. Addresses never change owners while the
   command runs, including after the client's DNS cache expires. *)
type dns_names = { mutable names : string list }

let dns_names_new () = { names = [] }

let dns_name_id table host =
  let rec index_of i = function
    | [] -> None
    | name :: _ when name = host -> Some i
    | _ :: rest -> index_of (i + 1) rest
  in
  match index_of 0 table.names with
  | Some index -> Some (index + 1)
  | None ->
      if List.length table.names < dns_max_names then begin
        table.names <- table.names @ [ host ];
        Some (List.length table.names)
      end
      else None

let dns_v4_of_id id =
  let addr = dns_v4_base + id in
  Printf.sprintf "%d.%d.%d.%d" ((addr lsr 24) land 0xff)
    ((addr lsr 16) land 0xff) ((addr lsr 8) land 0xff) (addr land 0xff)

let dns_v6_of_id id = Printf.sprintf "fdc0:de00::%x" id

(* lookup: synthetic address -> assigned name; an in-range but
   unassigned address is an error, out-of-range is None. *)
let dns_lookup_v4 table ip =
  match List.map int_of_string_opt (String.split_on_char '.' ip) with
  | [ Some a; Some b; Some c; Some d ] ->
      let addr = (a lsl 24) lor (b lsl 16) lor (c lsl 8) lor d in
      if addr land 0xfffe0000 <> dns_v4_base then Ok None
      else
        let id = addr - dns_v4_base in
        if id >= 1 && id <= List.length table.names then
          Ok (Some (List.nth table.names (id - 1)))
        else Error "unassigned synthetic address"
  | _ -> Ok None

let dns_lookup_v6_id table id =
  if id >= 1 && id <= List.length table.names then
    Ok (Some (List.nth table.names (id - 1)))
  else Error "unassigned synthetic address"

(* answer(): decode one question only. EDNS and other trailing
   bytes never go to a resolver or into the reply, and untrusted
   section counts never size an allocation. Compression and labels
   that would require escapes when converted to a SOCKS hostname
   are rejected. *)
let dns_answer table packet =
  let len = String.length packet in
  if len > dns_max_packet || len < 12 then None
  else
    let u16 i = (Char.code packet.[i] lsl 8) lor Char.code packet.[i + 1] in
    let id = u16 0 and flags = u16 2 in
    let qd = u16 4 and an = u16 6 and ns = u16 8 in
    let is_query = flags land 0x8000 = 0 in
    let opcode = (flags lsr 11) land 0xf in
    if (not is_query) || opcode <> 0 || qd <> 1 || an <> 0 || ns <> 0 then
      None
    else
      (* question name labels from offset 12, no compression *)
      let rec labels i acc =
        if i >= len then None
        else
          let label_len = Char.code packet.[i] in
          if label_len = 0 then Some (List.rev acc, i + 1)
          else if label_len land 0xc0 <> 0 || i + 1 + label_len > len then
            None
          else
            labels (i + 1 + label_len)
              (String.sub packet (i + 1) label_len :: acc)
      in
      match labels 12 [] with
      | None -> None
      | Some (name_labels, after_name) ->
          if after_name + 4 > len then None
          else
            let qtype = u16 after_name and qclass = u16 (after_name + 2) in
            let labels_ok =
              List.for_all
                (fun label ->
                  String.for_all
                    (fun c ->
                      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                      || (c >= '0' && c <= '9') || c = '-' || c = '_')
                    label)
                name_labels
            in
            if not labels_ok then None
            else
              let question =
                String.sub packet 12 (after_name + 4 - 12)
              in
              let host =
                String.lowercase_ascii (String.concat "." name_labels)
              in
              let answer_record =
                if
                  qclass = 1 (* IN *) && (qtype = 1 || qtype = 28)
                  && name_labels <> []
                then
                  match dns_name_id table host with
                  | Some name_id ->
                      let rdata =
                        if qtype = 1 then
                          let addr = dns_v4_base + name_id in
                          String.init 4 (fun i ->
                              Char.chr ((addr lsr (24 - 8 * i)) land 0xff))
                        else
                          (* fdc0:de00:: + id *)
                          let bytes = Bytes.make 16 '\000' in
                          Bytes.set bytes 0 '\xfd';
                          Bytes.set bytes 1 '\xc0';
                          Bytes.set bytes 2 '\xde';
                          Bytes.set bytes 15 (Char.chr (name_id land 0xff));
                          Bytes.set bytes 14
                            (Char.chr ((name_id lsr 8) land 0xff));
                          Bytes.to_string bytes
                      in
                      Some (qtype, rdata)
                  | None -> None (* ServFail below *)
                else None
              in
              let servfail =
                qclass = 1 && (qtype = 1 || qtype = 28)
                && name_labels <> [] && answer_record = None
              in
              let reply_flags =
                0x8000 (* response *)
                lor (flags land 0x0100) (* recursion desired copied *)
                lor 0x0080 (* recursion available *)
                lor if servfail then 2 else 0
              in
              let buf = Buffer.create 64 in
              let add_u16 v =
                Buffer.add_char buf (Char.chr ((v lsr 8) land 0xff));
                Buffer.add_char buf (Char.chr (v land 0xff))
              in
              add_u16 id;
              add_u16 reply_flags;
              add_u16 1;
              add_u16 (match answer_record with Some _ -> 1 | None -> 0);
              add_u16 0;
              add_u16 0;
              Buffer.add_string buf question;
              (match answer_record with
               | Some (rtype, rdata) ->
                   (* name as written in the question (no pointer:
                      upstream re-encodes the parsed name) *)
                   Buffer.add_string buf
                     (String.sub question 0 (String.length question - 4));
                   add_u16 rtype;
                   add_u16 1;
                   add_u16 0;
                   add_u16 dns_answer_ttl;
                   add_u16 (String.length rdata);
                   Buffer.add_string buf rdata
               | None -> ());
              Some (Buffer.contents buf)

(* ---- managed_tcp_pending.rs: owner table keys ---- *)

let pending_interval_ms = 500
let pending_tcp4_table = "/proc/self/net/tcp"
let pending_tcp6_table = "/proc/self/net/tcp6"
let pending_snapshot_max_inodes = 16384

(* procfs renders each 32-bit word in native byte order (little
   endian on x86_64). *)
let proc_word_hex b0 b1 b2 b3 =
  Printf.sprintf "%02X%02X%02X%02X" b3 b2 b1 b0

let pending_v4_key (a, b, c, d) port =
  Printf.sprintf "%s:%04X" (proc_word_hex a b c d) port

let pending_v6_key octets port =
  let words =
    List.init 4 (fun i ->
        proc_word_hex octets.(4 * i) octets.(4 * i + 1) octets.(4 * i + 2)
          octets.(4 * i + 3))
  in
  String.concat "" words ^ Printf.sprintf ":%04X" port

(* IPv4-mapped IPv6 octets for the tcp6 fallback lookup. *)
let pending_v4_mapped_octets (a, b, c, d) =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 0; 0; 0xff; 0xff; a; b; c; d |]

(* find_inode over table text: header must carry local_address and
   inode; records are sl local remote st tx:rx tr:tm retrnsmt uid
   timeout inode ... *)
let pending_find_inode table_text matches =
  match String.split_on_char '\n' table_text with
  | [] -> Error "missing native TCP socket table"
  | header :: records ->
      if
        (not (String.contains header 'l'))
        || not
             (let rec contains i =
                i + 13 <= String.length header
                && (String.sub header i 13 = "local_address" || contains (i + 1))
              in
              contains 0)
        || not
             (let rec contains i =
                i + 5 <= String.length header
                && (String.sub header i 5 = "inode" || contains (i + 1))
              in
              contains 0)
      then Error "missing native TCP socket table"
      else
        let rec go = function
          | [] -> Ok None
          | "" :: rest -> go rest
          | record :: rest -> (
              let fields =
                List.filter (fun s -> s <> "")
                  (String.split_on_char ' ' record)
              in
              match fields with
              | _sl :: local :: remote :: _st :: _queues :: _timer
                :: _retrnsmt :: _uid :: _timeout :: inode_text :: _ -> (
                  match int_of_string_opt inode_text with
                  | None -> Error "unexpected native TCP socket record"
                  | Some inode ->
                      if inode <> 0 && matches local remote inode then
                        Ok (Some inode)
                      else go rest)
              | _ -> Error "unexpected native TCP socket record")
        in
        go records

(* ---- managed_tcp.rs: relay + SOCKS5 framing ---- *)

let managed_tcp_timeout_s = 10
let managed_tcp_probe_ip = "198.18.0.0"
let managed_tcp_probe_port = 9
let managed_tcp_requires_socks5 = "transparent TCP requires managed SOCKS5"
let managed_tcp_stack_exited_prefix = "transparent TCP stack exited: "
let managed_tcp_unexpected_readiness_source = "unexpected readiness source"
let dns_name_table_unavailable = "DNS name table is unavailable"

(* accept_with_backoff errno policy. *)
type accept_decision = Accept_retry | Accept_backoff_100ms | Accept_fail

let accept_decision_of_errno = function
  | Unix.EINTR | Unix.ECONNABORTED -> Accept_retry
  | Unix.EMFILE | Unix.ENFILE | Unix.ENOBUFS | Unix.ENOMEM ->
      Accept_backoff_100ms
  | _ -> Accept_fail

(* SOCKS5 (socks5-protocol crate framing): greeting, no-auth
   selection, CONNECT request, success reply. *)
let socks5_greeting = "\x05\x01\x00" (* VER, NMETHODS=1, NOAUTH *)
let socks5_noauth_selection = "\x05\x00"

let socks5_connect_request_domain host port =
  let buf = Buffer.create (7 + String.length host) in
  Buffer.add_string buf "\x05\x01\x00\x03";
  Buffer.add_char buf (Char.chr (String.length host));
  Buffer.add_string buf host;
  Buffer.add_char buf (Char.chr ((port lsr 8) land 0xff));
  Buffer.add_char buf (Char.chr (port land 0xff));
  Buffer.contents buf

let socks5_connect_request_ipv4 (a, b, c, d) port =
  String.init 10 (fun i ->
      Char.chr
        (match i with
         | 0 -> 5 | 1 -> 1 | 2 -> 0 | 3 -> 1 | 4 -> a | 5 -> b | 6 -> c
         | 7 -> d | 8 -> (port lsr 8) land 0xff | _ -> port land 0xff))

(* Reply validation: REP must be Succeeded and a domain bound
   address must be non-empty. Returns bound-address byte length
   consumed, or the upstream error wording. *)
let socks5_validate_reply reply =
  let len = String.length reply in
  if len < 4 || reply.[0] <> '\x05' then
    Error "invalid managed SOCKS5 success reply"
  else if reply.[1] <> '\x00' then
    Error "invalid managed SOCKS5 success reply"
  else
    match reply.[3] with
    | '\x01' -> if len >= 10 then Ok 10 else Error "invalid managed SOCKS5 success reply"
    | '\x03' ->
        if len < 5 then Error "invalid managed SOCKS5 success reply"
        else
          let name_len = Char.code reply.[4] in
          if name_len = 0 then Error "invalid managed SOCKS5 success reply"
          else if len >= 5 + name_len + 2 then Ok (5 + name_len + 2)
          else Error "invalid managed SOCKS5 success reply"
    | '\x04' -> if len >= 22 then Ok 22 else Error "invalid managed SOCKS5 success reply"
    | _ -> Error "invalid managed SOCKS5 success reply"

let socks5_handshake_failed = "managed SOCKS5 handshake failed"

(* ---- managed_tcp_stack.rs: packet admission + session ---- *)

let stack_mtu = 1500
let stack_max_flows = 128
let stack_window = 32 * 1024
let stack_interface_v4 = "192.0.2.2"
let stack_interface_v6 = "::1"
let stack_insufficient_addresses = "insufficient TCP interface addresses"
let stack_unexpected_readiness_destination =
  "unexpected readiness destination"

type tcp_endpoints = {
  src_ip : string;
  src_port : int;
  dst_ip : string;
  dst_port : int;
  opening_syn : bool;
}

let ipv4_text packet offset =
  Printf.sprintf "%d.%d.%d.%d" (Char.code packet.[offset])
    (Char.code packet.[offset + 1]) (Char.code packet.[offset + 2])
    (Char.code packet.[offset + 3])

let ipv6_text packet offset =
  let groups =
    List.init 8 (fun i ->
        Printf.sprintf "%x"
          ((Char.code packet.[offset + 2 * i] lsl 8)
           lor Char.code packet.[offset + 2 * i + 1]))
  in
  String.concat ":" groups

(* tcp_endpoints: allocate a listener only for an opening SYN.
   Fragmenting payloads, non-TCP, IPv4 auth option, and IPv6
   extensions other than a single hop-by-hop straight to TCP are
   not admitted (matching the stack's supported extensions). *)
let tcp_endpoints_of_packet packet =
  let len = String.length packet in
  if len < 1 then None
  else
    let version = Char.code packet.[0] lsr 4 in
    let header =
      if version = 4 then
        if len < 20 then None
        else
          let ihl = (Char.code packet.[0] land 0xf) * 4 in
          let frag = (Char.code packet.[6] lsl 8) lor Char.code packet.[7] in
          let fragmenting = frag land 0x2000 <> 0 || frag land 0x1fff <> 0 in
          let protocol = Char.code packet.[9] in
          (* auth option (kind 51) anywhere in the options area *)
          let rec has_auth i =
            if i >= ihl || i >= len then false
            else
              let kind = Char.code packet.[i] in
              if kind = 0 then false
              else if kind = 1 then has_auth (i + 1)
              else if kind = 51 then true
              else if i + 1 < len then
                has_auth (i + max 2 (Char.code packet.[i + 1]))
              else false
          in
          if ihl < 20 || len < ihl || fragmenting || protocol <> 6
             || has_auth 20
          then None
          else Some (ihl, ipv4_text packet 12, ipv4_text packet 16)
      else if version = 6 then
        if len < 40 then None
        else
          let next_header = Char.code packet.[6] in
          if next_header = 6 then
            Some (40, ipv6_text packet 8, ipv6_text packet 24)
          else if next_header = 0 && len >= 48 then
            (* hop-by-hop: next must be TCP; length in 8-byte units *)
            let ext_len = (Char.code packet.[41] + 1) * 8 in
            if Char.code packet.[40] = 6 && len >= 40 + ext_len then
              Some (40 + ext_len, ipv6_text packet 8, ipv6_text packet 24)
            else None
          else None
      else None
    in
    match header with
    | None -> None
    | Some (offset, src_ip, dst_ip) ->
        if len < offset + 20 then None
        else
          let u16 i =
            (Char.code packet.[i] lsl 8) lor Char.code packet.[i + 1]
          in
          let src_port = u16 offset and dst_port = u16 (offset + 2) in
          let flags = Char.code packet.[offset + 13] in
          let syn = flags land 0x02 <> 0 in
          let ack = flags land 0x10 <> 0 in
          let rst = flags land 0x04 <> 0 in
          let fin = flags land 0x01 <> 0 in
          Some
            { src_ip;
              src_port;
              dst_ip;
              dst_port;
              opening_syn = syn && not ack && not rst && not fin && dst_port <> 0
            }

(* Session state machine (pump transitions, sans smoltcp socket). *)
type stack_session =
  | Handshake
  | Pending
  | Open of { write_closed : bool; read_closed : bool }
  | Done

(* transfer(): WouldBlock/Interrupted move zero bytes and retry. *)
let stack_transfer = function
  | Ok n -> (n, Ok (Some n))
  | Error (Unix.EAGAIN | Unix.EWOULDBLOCK | Unix.EINTR) -> (0, Ok None)
  | Error e -> (0, Error (Unix.error_message e))

(* Poll timeout policy: pending approvals cap the wait at 25ms. *)
let stack_poll_timeout_ms ~pending ~poll_delay_ms =
  if pending then
    match poll_delay_ms with
    | Some delay -> min delay 25
    | None -> 25
  else match poll_delay_ms with Some delay -> delay | None -> -1

(* ---- tcp_namespace.rs ---- *)

let tun_interface_name = "codextun"
let tun_v4_address = "192.0.2.1"
let tun_v6_address = "2001:db8::1"
let dns_listen_ip = "127.0.0.53"
let dns_listen_port = 53

(* uid/gid map text: single identity mapping. *)
let id_map_text id = Printf.sprintf "%d %d 1\n" id id
let setgroups_deny = "deny"

(* Linux 5.12+ requires SETFCAP to map parent UID 0 into bwrap's
   nested namespace. The inner stage verifies that bwrap dropped
   this final capability. *)
let namespace_keep_capabilities ~uid =
  if uid = 0 then [ "CAP_SETFCAP" ] else []

(* ---- tcp_net_setup.rs ---- *)

let transparent_tcp_setup_arg = "--setup-transparent-tcp"
let resolv_conf_path = "/etc/resolv.conf"
let resolver_denied_message =
  "transparent TCP requires readable /etc/resolv.conf"
let resolver_mount_contents = "nameserver 127.0.0.53\n"
let non_utf8_resolver_path = "non-UTF-8 resolver path"

(* exec_setup panic wording. *)
let tcp_setup_exec_panic error =
  Printf.sprintf "failed to exec transparent TCP setup: %s" error

let tcp_namespace_create_panic error =
  Printf.sprintf "failed to create private TCP namespace: %s" error

let tcp_bwrap_exec_panic error =
  Printf.sprintf "failed to exec bubblewrap in transparent TCP namespace: %s"
    error

(* dispatch() argv splice: insert --transparent-tcp
   --transparent-tcp-fd <tun,udp,tcp> after the inner command name
   (separator + 2). Panic wording for malformed argv. *)
let tcp_dispatch_splice args ~fd_numbers =
  let rec find_separator i = function
    | [] -> None
    | "--" :: _ -> Some i
    | _ :: rest -> find_separator (i + 1) rest
  in
  match find_separator 0 args with
  | Some separator when separator + 1 < List.length args ->
      let insert_at = separator + 2 in
      let rec go i = function
        | [] ->
            if i = insert_at then
              [ "--transparent-tcp"; "--transparent-tcp-fd"; fd_numbers ]
            else []
        | x :: rest ->
            if i = insert_at then
              "--transparent-tcp" :: "--transparent-tcp-fd" :: fd_numbers
              :: x :: rest
            else x :: go (i + 1) rest
      in
      Ok (go 0 args)
  | _ -> Error "missing inner sandbox command"

(* receive(): three distinct live descriptors above stdio, claimed
   CLOEXEC before any workload exec. *)
let tcp_receive_validate fds =
  match fds with
  | [ _; _; _ ] ->
      (* Upstream interleaves the per-descriptor check and the
         CLOEXEC claim: on a later duplicate/stdio rejection the
         earlier descriptors are already claimed. *)
      let rec go claimed = function
        | [] -> Ok fds
        | fd :: rest ->
            if fd <= 2 || List.mem fd claimed then
              Error "invalid transparent TCP descriptors"
            else
              try
                fcntl_setfd fd 1 (* FD_CLOEXEC *);
                go (fd :: claimed) rest
              with Unix.Unix_error (e, _, _) ->
                Error (Unix.error_message e)
      in
      go [] fds
  | _ -> Error "invalid transparent TCP descriptors"

(* resolver_readable: bind onto the existing target so ordinary
   systemd-resolved symlinks work. Reject policies masking either
   the logical name or the resolved location. Platform defaults
   (:minimal) cover /etc via LINUX_PLATFORM_DEFAULT_READ_ROOTS. *)
let resolver_readable ~can_read ~include_platform_defaults ~denied ~logical
    ~target =
  List.for_all
    (fun path ->
      (not (denied path))
      && (can_read path
          || (include_platform_defaults
              && List.exists
                   (fun root ->
                     Codex_sandbox_policy.path_starts_with path root)
                   Codex_bwrap.linux_platform_default_read_roots)))
    [ logical; target ]

(* Rust Path::to_str: the whole spelling must be valid UTF-8. *)
let resolver_target_is_utf8 text =
  let len = String.length text in
  let cont i = i < len && Char.code text.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i >= len then true
    else
      let c = Char.code text.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xc2 && c <= 0xdf then cont (i + 1) && go (i + 2)
      else if c = 0xe0 then
        i + 1 < len
        && Char.code text.[i + 1] >= 0xa0
        && Char.code text.[i + 1] <= 0xbf
        && cont (i + 2) && go (i + 3)
      else if c >= 0xe1 && c <= 0xec then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xed then
        i + 1 < len
        && Char.code text.[i + 1] >= 0x80
        && Char.code text.[i + 1] <= 0x9f
        && cont (i + 2) && go (i + 3)
      else if c >= 0xee && c <= 0xef then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if c = 0xf0 then
        i + 1 < len
        && Char.code text.[i + 1] >= 0x90
        && Char.code text.[i + 1] <= 0xbf
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c >= 0xf1 && c <= 0xf3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if c = 0xf4 then
        i + 1 < len
        && Char.code text.[i + 1] >= 0x80
        && Char.code text.[i + 1] <= 0x8f
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

let resolver_mount_decision ~can_read ~include_platform_defaults ~denied =
  try
    let target = Unix.realpath resolv_conf_path in
    if
      (not
         (resolver_readable ~can_read ~include_platform_defaults ~denied
            ~logical:resolv_conf_path ~target))
      || not (Codex_sandbox_policy.is_file target)
    then Error resolver_denied_message
    else if not (resolver_target_is_utf8 target) then
      Error non_utf8_resolver_path
    else Ok (target, resolver_mount_contents)
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
