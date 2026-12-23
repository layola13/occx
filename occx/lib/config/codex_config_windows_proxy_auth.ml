(* Round 18 T1 config: live execution本体 residue --
   the two http-client surfaces earlier rounds registered
   but did not transcribe as bodies:

   - http-client/src/windows_proxy_auth.rs (282 lines) +
     windows_proxy_auth/pipe.rs (121 lines): CONNECT 407
     proxy authentication on Windows.  Codex owns the real
     proxy connection; libcurl reaches it through a local
     127.0.0.1 socket used only for authentication
     (Negotiate + separately advertised NTLM, signed-in
     user), and the caller receives the authenticated
     connection plus buffered prefix bytes.  Transcribed
     here as the exact decision/state fold over injected
     socket/curl/listener facts: route gate, proxy URL
     validation, curl option sequence in upstream order,
     open_socket handler, expected-peer accept gate,
     reconnect shutdown, authenticated-connection
     selection by curl local port, prefix drain, upstream
     connect (TCP / TLS-to-HTTPS-proxy), and the named
     pipe adapter (first-instance, prepare-next-before-
     serve, first-upstream reuse, timeout wording).
   - http-client/src/bin/custom_ca_probe.rs (100 lines):
     subprocess probe for CODEX_CA_CERTIFICATE /
     SSL_CERT_FILE handling; env names, builder shape,
     error wording and exit codes copied 1:1.

   Nothing here opens a socket, spawns curl, or reads the
   environment (hard instruction to 2026-12-24 07:36
   CST: transcription only, minimal build sanity); every
   syscall/curl outcome is an injected fact.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): route/proxy URL
   facts and the 407 decision shape from
   Codex_config_ecma_regexp_json_rendering (windows_proxy_auth_plan) and
   Codex_config_route_aware_client_pool execution loop, trim from
   Codex_config_path_and_shell_env.  ococ sqrequest has no Windows
   proxy Negotiate/NTLM authentication, named-pipe
   adapter, or custom-CA probe binary (opencode surface
   rewritten per lion criterion); those bodies are new,
   transcribed from the upstream files above. *)

module LT = Codex_config_path_and_shell_env

let live18_coverage =
  [ ("windows_proxy_auth route gate",
     "can_authenticate_route + parse_proxy_url guards");
    ("curl authentication handle",
     "option sequence, Auth flags, progress cancellation");
    ("open_socket handler",
     "bind loopback, readiness clone, expected peer");
    ("accept/authentication fold",
     "expected-peer gate, reconnect shutdown, join order");
    ("authenticated selection + prefix drain",
     "local-port selection, 8192 recv, Again readiness");
    ("connect_to_proxy",
     "host forms, nodelay, HTTPS-proxy TLS config choice");
    ("named pipe adapter",
     "pipe.rs: counter, path, first instance, serve loop");
    ("connect_with_timeout",
     "optional timeout, TimedOut wording");
    ("custom_ca_probe binary",
     "env names, builder, POST probe, exit codes") ]

(* ---------- io::Error shape (std) ---------- *)

type io_error_kind =
  | Kind_not_found
  | Kind_permission_denied
  | Kind_connection_refused
  | Kind_connection_reset
  | Kind_connection_aborted
  | Kind_not_connected
  | Kind_addr_in_use
  | Kind_addr_not_available
  | Kind_broken_pipe
  | Kind_already_exists
  | Kind_would_block
  | Kind_invalid_input
  | Kind_invalid_data
  | Kind_timed_out
  | Kind_write_zero
  | Kind_interrupted
  | Kind_unexpected_eof
  | Kind_other

let io_error_kind_to_string = function
  | Kind_not_found -> "NotFound"
  | Kind_permission_denied -> "PermissionDenied"
  | Kind_connection_refused -> "ConnectionRefused"
  | Kind_connection_reset -> "ConnectionReset"
  | Kind_connection_aborted -> "ConnectionAborted"
  | Kind_not_connected -> "NotConnected"
  | Kind_addr_in_use -> "AddrInUse"
  | Kind_addr_not_available -> "AddrNotAvailable"
  | Kind_broken_pipe -> "BrokenPipe"
  | Kind_already_exists -> "AlreadyExists"
  | Kind_would_block -> "WouldBlock"
  | Kind_invalid_input -> "InvalidInput"
  | Kind_invalid_data -> "InvalidData"
  | Kind_timed_out -> "TimedOut"
  | Kind_write_zero -> "WriteZero"
  | Kind_interrupted -> "Interrupted"
  | Kind_unexpected_eof -> "UnexpectedEof"
  | Kind_other -> "Other"

type io_error = { ie_kind : io_error_kind; ie_message : string }

let io_error kind message = { ie_kind = kind; ie_message = message }

(* io::Error::other(message): kind Other, message verbatim.
   io::Error::other(error): wraps the source error; its
   Display is the source Display. *)
let io_error_other message = io_error Kind_other message

(* windows_proxy_auth.rs invalid_proxy(): the single
   InvalidInput wording for every route-shape failure. *)
let invalid_proxy_message = "invalid Windows authentication proxy route"

let invalid_proxy () = io_error Kind_invalid_input invalid_proxy_message

(* ---------- URL facts (url crate, injected parse) ---------- *)

(* The WHATWG parser itself is Codex_config_model_provider;
   here only the accessors windows_proxy_auth reads:
   scheme(), username(), password(), host_str(), host(),
   port_or_known_default(). *)
type url_host =
  | Host_domain of string
  | Host_ipv4 of string (* Ipv4Addr Display *)
  | Host_ipv6 of string (* Ipv6Addr Display, no brackets *)

type url_facts = {
  uf_scheme : string;
  uf_username : string;
  uf_password : string option;
  uf_host_str : string option;
  uf_host : url_host option;
  uf_port_or_known_default : int option;
}

let url_host_to_string = function
  | Host_domain domain -> domain
  | Host_ipv4 address -> address
  | Host_ipv6 address -> address

(* parse_proxy_url: Url::parse failure, non-http(s)
   scheme, non-empty username, or any password (even
   empty, password() = Some "") all collapse to
   invalid_proxy().  Note host presence is NOT checked
   here; connect_windows_proxy checks host_str after. *)
let parse_proxy_url parsed =
  match parsed with
  | Error _ -> Error (invalid_proxy ())
  | Ok proxy ->
      if
        (proxy.uf_scheme <> "http" && proxy.uf_scheme <> "https")
        || proxy.uf_username <> ""
        || proxy.uf_password <> None
      then Error (invalid_proxy ())
      else Ok proxy

(* OutboundProxyRoute, only the shape the gate matches. *)
type outbound_proxy_route =
  | Route_direct
  | Route_system
  | Route_proxy of { rp_url : string; rp_no_proxy : string option }

(* can_authenticate_route: only a Proxy route, only an
   https target (Url::parse(target) must succeed and
   scheme() = "https"), only a parseable proxy URL.
   HTTPS proxies needing connection-bound tokens are
   excluded by construction upstream (curl does not own
   that connection); the gate itself does not check the
   proxy scheme beyond parse_proxy_url. *)
let can_authenticate_route ~target_parsed route =
  match route with
  | Route_proxy { rp_url = _; rp_no_proxy = _ } ->
      (match target_parsed with
       | Ok target -> target.uf_scheme = "https"
       | Error _ -> false)
  | Route_direct | Route_system -> false

let can_authenticate_route_full ~target_parsed ~proxy_parsed route =
  can_authenticate_route ~target_parsed route
  && (match parse_proxy_url proxy_parsed with
      | Ok _ -> true
      | Error _ -> false)

(* ---------- WindowsProxyTls ---------- *)

type windows_proxy_tls =
  | Proxy_tls_default
      (* shared default roots + custom CA configuration *)
  | Proxy_tls_custom (* caller's rustls ClientConfig *)

(* ---------- curl authentication handle ---------- *)

(* curl::easy::Auth: gssnegotiate(true).ntlm(true).
   Curl uses the signed-in user for Negotiate and
   separately advertised NTLM; libcurl 8.22 removes NTLM
   from Windows Negotiate (upstream upgrade note, copied
   as data so the differential pass re-checks it). *)
type curl_auth = { ca_gssnegotiate : bool; ca_ntlm : bool }

let windows_proxy_curl_auth = { ca_gssnegotiate = true; ca_ntlm = true }

let libcurl_ntlm_note =
  "libcurl 8.22 removes NTLM from Windows Negotiate; check this \
   behavior on upgrades"

type curl_option =
  | Curl_proxy of string
  | Curl_resolve of string list (* CURLOPT_RESOLVE entries *)
  | Curl_noproxy of string
  | Curl_url of string
  | Curl_http_proxy_tunnel of bool
  | Curl_connect_only of bool
  | Curl_proxy_username of string
  | Curl_proxy_password of string
  | Curl_proxy_auth of curl_auth
  | Curl_progress of bool

let curl_option_name = function
  | Curl_proxy _ -> "proxy"
  | Curl_resolve _ -> "resolve"
  | Curl_noproxy _ -> "noproxy"
  | Curl_url _ -> "url"
  | Curl_http_proxy_tunnel _ -> "http_proxy_tunnel"
  | Curl_connect_only _ -> "connect_only"
  | Curl_proxy_username _ -> "proxy_username"
  | Curl_proxy_password _ -> "proxy_password"
  | Curl_proxy_auth _ -> "proxy_auth"
  | Curl_progress _ -> "progress"

(* The exact setter sequence in connect_windows_proxy.
   Every setter failure maps io::Error::other(curl error)
   and aborts before the next setter.  The resolve entry
   keeps the real proxy hostname (Windows HTTP/<proxy
   host> identity) while resolving it to the local
   listener for this handle only; noproxy("") disables
   NO_PROXY bypass for the local hop; empty proxy
   username/password select the signed-in user. *)
let curl_option_plan ~proxy_host ~local_port ~target_host ~target_port =
  [ Curl_proxy (Printf.sprintf "http://%s:%d" proxy_host local_port);
    Curl_resolve
      [ Printf.sprintf "%s:%d:127.0.0.1" proxy_host local_port ];
    Curl_noproxy "";
    Curl_url (Printf.sprintf "http://%s:%d/" target_host target_port);
    Curl_http_proxy_tunnel true;
    Curl_connect_only true;
    Curl_proxy_username "";
    Curl_proxy_password "";
    Curl_proxy_auth windows_proxy_curl_auth;
    Curl_progress true ]

(* Apply the plan over an injected setter; first failure
   wins, later setters are not called (the ? chain). *)
let curl_apply_plan ~set plan =
  let rec go = function
    | [] -> Ok ()
    | option :: rest -> (
        match set option with
        | Ok () -> go rest
        | Error message -> Error (io_error_other message))
  in
  go plan

(* Handler::progress: continue iff the cancellation watch
   sender is not closed.  Dropping the authentication
   future closes the receiver side upstream; here the
   fact is injected. *)
let curl_progress_continue ~cancellation_closed = not cancellation_closed

(* ---------- CurlSocket open_socket handler ---------- *)

type socket_addr = { sa_ip : string; sa_port : int }

let socket_addr_to_string addr =
  Printf.sprintf "%s:%d" addr.sa_ip addr.sa_port

(* open_socket(family, kind, protocol): create socket,
   bind 127.0.0.1:0, clone for readiness, record
   expected_peer = local_addr, hand the raw socket to
   curl.  Any step failing returns None (curl then fails
   the transfer); a poisoned expected_peer lock also
   returns None.  After CONNECT the readiness duplicate
   lets Tokio wait without polling; reads still go
   through curl so its buffered bytes are preserved. *)
type open_socket_facts = {
  osf_create_ok : bool;
  osf_bind_ok : bool;
  osf_clone_ok : bool;
  osf_lock_ok : bool;
  osf_local_addr : socket_addr option;
}

type open_socket_outcome =
  | Open_socket_none
  | Open_socket_some of {
      oso_readiness_kept : bool;
      oso_expected_peer : socket_addr;
    }

let open_socket facts =
  if
    not
      (facts.osf_create_ok && facts.osf_bind_ok && facts.osf_clone_ok
     && facts.osf_lock_ok)
  then Open_socket_none
  else
    match facts.osf_local_addr with
    | None -> Open_socket_none
    | Some addr ->
        Open_socket_some
          { oso_readiness_kept = true; oso_expected_peer = addr }

(* ---------- connect_windows_proxy preconditions ---------- *)

type connect_preconditions = {
  cp_proxy_host : string;
  cp_target_host : string;
  cp_target_port : int;
}

(* Order: parse_proxy_url, proxy host_str, target
   host_str, target port_or_known_default; each missing
   piece is invalid_proxy().  Only then bind the local
   listener on 127.0.0.1:0 and read its port. *)
let connect_preconditions ~proxy_parsed ~target =
  match parse_proxy_url proxy_parsed with
  | Error e -> Error e
  | Ok proxy -> (
      match proxy.uf_host_str with
      | None -> Error (invalid_proxy ())
      | Some proxy_host -> (
          match target.uf_host_str with
          | None -> Error (invalid_proxy ())
          | Some target_host -> (
              match target.uf_port_or_known_default with
              | None -> Error (invalid_proxy ())
              | Some target_port ->
                  Ok
                    { cp_proxy_host = proxy_host;
                      cp_target_host = target_host;
                      cp_target_port = target_port })))

let local_listener_bind = ("127.0.0.1", 0)

(* ---------- authentication loop fold ---------- *)

(* The tokio::select! loop: authentication task result,
   listener accept, or a finished connection job
   (ignored).  Owning the JoinSet closes the real and
   local sockets if the caller cancels; the listener
   guard inside spawn_blocking keeps the port reserved
   until curl stops even on cancellation. *)
type auth_loop_state = {
  als_expected_peer : socket_addr option;
  als_connection_count : int;
  als_authenticated_port : int option;
}

type auth_loop_event =
  | Event_authentication_done of (int, io_error) result
      (* Ok curl_local_port *)
  | Event_accepted of socket_addr (* peer *)
  | Event_accept_failed of io_error
  | Event_connection_finished
  | Event_expected_peer_poisoned of socket_addr

type auth_loop_action =
  | Action_break_authenticated of int
  | Action_break_error of io_error
  | Action_ignore_accept (* peer mismatch: continue *)
  | Action_spawn_connection of {
      asc_peer : socket_addr;
      asc_shutdown_previous : bool;
    }
  | Action_ignore_join

let auth_loop_step state event =
  match event with
  | Event_authentication_done (Ok local_port) ->
      ( { state with als_authenticated_port = Some local_port },
        Action_break_authenticated local_port )
  | Event_authentication_done (Error e) ->
      (state, Action_break_error e)
  | Event_accept_failed e -> (state, Action_break_error e)
  | Event_connection_finished -> (state, Action_ignore_join)
  | Event_expected_peer_poisoned _ ->
      ( state,
        Action_break_error
          (io_error_other "proxy socket state is poisoned") )
  | Event_accepted peer -> (
      match state.als_expected_peer with
      | Some expected when expected = peer ->
          (* Curl moved to this socket: earlier attempts
             cannot authenticate, shut their jobs down. *)
          ( { state with
              als_expected_peer = None;
              als_connection_count = 1
            },
            Action_spawn_connection
              { asc_peer = peer; asc_shutdown_previous = true } )
      | _ -> (state, Action_ignore_accept))

(* spawn_blocking authentication result mapping:
   JoinError -> io::Error::other, curl perform error ->
   io::Error::other. *)
let authentication_result ~join_error ~perform =
  match join_error with
  | Some message -> Error (io_error_other message)
  | None -> (
      match perform with
      | Ok local_port -> Ok local_port
      | Error message -> Error (io_error_other message))

(* ---------- per-connection job ---------- *)

(* One accepted local socket: connect upstream to the
   real proxy, split both sides, then select between
   the authenticated watch channel and the bidirectional
   copy.  copy flushes before waiting, so rustls sends
   CONNECT before curl waits for the proxy response. *)
type connection_job_outcome =
  | Job_selected of { cjo_shutdown_to_curl : bool }
      (* authenticated = Some(peer.port): shut down the
         writer to curl (not the real writer) so curl
         returns bytes already sent to its local socket;
         yield (from_proxy buffered reader, to_proxy) *)
  | Job_not_selected
      (* authenticated changed to another port / None *)
  | Job_watch_closed of string
  | Job_copy_failed of io_error
  | Job_upstream_failed of io_error

let connection_job ~peer_port ~authenticated_changed ~copy_result =
  match authenticated_changed with
  | Some (Error message) -> Job_watch_closed message
  | Some (Ok authenticated) ->
      if authenticated = Some peer_port then
        Job_selected { cjo_shutdown_to_curl = true }
      else Job_not_selected
  | None -> (
      match copy_result with
      | Ok () -> Job_not_selected
      | Error e -> Job_copy_failed e)

(* The copy pair: from_curl -> to_proxy, and
   copy_buf(from_proxy -> to_curl) then to_curl.shutdown;
   try_join: first error wins. *)
let connection_copy_pair ~from_curl_to_proxy ~from_proxy_to_curl =
  match (from_curl_to_proxy, from_proxy_to_curl) with
  | Error e, _ -> Error e
  | Ok (), Error e -> Error e
  | Ok (), Ok () -> Ok ()

(* ---------- authenticated selection ---------- *)

(* After curl returns: authenticated.send_replace(
   Some(curl.local_port())), then join connection jobs
   until one yields Some(halves); other completions are
   skipped; JoinSet exhaustion is the verbatim error. *)
let select_authenticated results =
  let rec go = function
    | [] ->
        Error (io_error_other "authenticated proxy connection ended")
    | Ok (Some halves) :: _ -> Ok halves
    | _ :: rest -> go rest
  in
  go results

(* readiness take: curl must have opened a proxy
   connection, else the verbatim error. *)
let take_readiness = function
  | Some readiness -> Ok readiness
  | None ->
      Error (io_error_other "curl did not open a proxy connection")

(* ---------- prefix drain ---------- *)

let prefix_buffer_size = 8192

type curl_recv =
  | Recv_bytes of string
  | Recv_again
  | Recv_error of string

(* Drain curl's own buffers into prefix: recv until 0;
   Again waits readable on the readiness socket and
   retries once per wakeup, mapping a second Again to
   WouldBlock for async_io; other errors are
   io::Error::other.  Result stream is
   Cursor(prefix).chain(from_proxy) for reads and
   to_proxy for writes (tokio::io::join). *)
let drain_prefix ~recv ~wait_readable =
  let buf = Buffer.create prefix_buffer_size in
  let rec loop () =
    match recv () with
    | Recv_bytes "" -> Ok (Buffer.contents buf)
    | Recv_bytes bytes ->
        Buffer.add_string buf bytes;
        loop ()
    | Recv_error message -> Error (io_error_other message)
    | Recv_again -> (
        match wait_readable () with
        | Ok (Recv_bytes "") -> Ok (Buffer.contents buf)
        | Ok (Recv_bytes bytes) ->
            Buffer.add_string buf bytes;
            loop ()
        | Ok Recv_again ->
            Error (io_error Kind_would_block "WouldBlock")
        | Ok (Recv_error message) -> Error (io_error_other message)
        | Error e -> Error e)
  in
  loop ()

type authenticated_stream = {
  as_prefix : string;
  as_read_chain : string list; (* ["cursor"; "from_proxy"] *)
  as_write_half : string; (* "to_proxy" *)
}

let authenticated_stream prefix =
  { as_prefix = prefix;
    as_read_chain = [ "cursor"; "from_proxy" ];
    as_write_half = "to_proxy" }

(* ---------- connect_to_proxy ---------- *)

type proxy_upstream_plan = {
  pup_host : string;
  pup_port : int;
  pup_set_nodelay : bool;
  pup_tls : windows_proxy_tls option;
      (* Some iff proxy scheme = https *)
}

(* host(): Domain as-is, Ipv4/Ipv6 Display; missing host
   or port is invalid_proxy().  TcpStream::connect(
   (host, port)), set_nodelay(true) always.  https:
   Default -> build_rustls_client_config_with_custom_ca
   (failure io::Error::other), Custom -> caller's
   config; ServerName::try_from(host) failure is
   invalid_proxy().  http: plain TCP. *)
let connect_to_proxy_plan ~proxy ~proxy_tls =
  match proxy.uf_host with
  | None -> Error (invalid_proxy ())
  | Some host -> (
      match proxy.uf_port_or_known_default with
      | None -> Error (invalid_proxy ())
      | Some port ->
          Ok
            { pup_host = url_host_to_string host;
              pup_port = port;
              pup_set_nodelay = true;
              pup_tls =
                (if proxy.uf_scheme = "https" then Some proxy_tls
                 else None) })

let server_name_of_host ~host ~try_from_ok =
  if try_from_ok then Ok host else Error (invalid_proxy ())

(* ---------- pipe.rs: named pipe adapter ---------- *)

(* static NEXT_PIPE: AtomicU64, fetch_add(1, Relaxed)
   after the first upstream is authenticated. *)
type pipe_counter = { mutable pc_next : int64 }

let pipe_counter_create () = { pc_next = 0L }

let pipe_counter_fetch_add counter =
  let id = counter.pc_next in
  counter.pc_next <- Int64.succ counter.pc_next;
  id

(* \\.\pipe\codex-proxy-auth-<pid>-<id> *)
let pipe_path ~pid ~id =
  Printf.sprintf "\\\\.\\pipe\\codex-proxy-auth-%d-%Ld" pid id

type pipe_server_options = {
  pso_first_pipe_instance : bool;
  pso_reject_remote_clients : bool;
}

(* First instance: first_pipe_instance(true) +
   reject_remote_clients(true).  Subsequent instances
   prepared in the serve loop: reject_remote_clients
   only (first_pipe_instance defaults false). *)
let pipe_first_options =
  { pso_first_pipe_instance = true; pso_reject_remote_clients = true }

let pipe_next_options =
  { pso_first_pipe_instance = false; pso_reject_remote_clients = true }

(* pipe_for proxy_tls selection: Url::parse(proxy_url)
   failure is io::Error::other (NOT invalid_proxy);
   https -> tls.windows_proxy_tls() (may error),
   anything else -> WindowsProxyTls::Default. *)
let pipe_proxy_tls ~proxy_parsed ~windows_proxy_tls =
  match proxy_parsed with
  | Error message -> Error (io_error_other message)
  | Ok proxy ->
      if proxy.uf_scheme = "https" then windows_proxy_tls
      else Ok Proxy_tls_default

(* connect_with_timeout: None = plain connect; Some =
   tokio::time::timeout, elapsed maps to TimedOut with
   the verbatim message. *)
let proxy_auth_timeout_message = "proxy authentication timed out"

type connect_outcome =
  | Connect_ok
  | Connect_failed of io_error
  | Connect_elapsed

let connect_with_timeout ~timeout_seconds outcome =
  match (timeout_seconds, outcome) with
  | Some _, Connect_elapsed ->
      Error (io_error Kind_timed_out proxy_auth_timeout_message)
  | _, Connect_ok -> Ok ()
  | _, Connect_failed e -> Error e
  | None, Connect_elapsed ->
      (* unreachable upstream: no timeout, no elapsed *)
      Error (io_error Kind_timed_out proxy_auth_timeout_message)

(* pipe_for order: select TLS, authenticate the first
   upstream BEFORE creating the pipe (surface auth
   failure before reqwest starts TLS on the pipe and
   obscures the error), fetch pipe id, create first
   instance, spawn listener.  Drop aborts the listener;
   only an accepted connection can outlive it. *)
type pipe_for_step =
  | Pipe_step_select_tls
  | Pipe_step_authenticate_first_upstream
  | Pipe_step_fetch_id
  | Pipe_step_create_first_instance
  | Pipe_step_spawn_listener

let pipe_for_steps =
  [ Pipe_step_select_tls;
    Pipe_step_authenticate_first_upstream;
    Pipe_step_fetch_id;
    Pipe_step_create_first_instance;
    Pipe_step_spawn_listener ]

let pipe_drop_action = "abort listener task"

(* Listener loop: while next.connect() is Ok, prepare
   the NEXT instance before serving this connection
   (reqwest opens pipes without retrying
   ERROR_PIPE_BUSY); create failure breaks the loop.
   Each accepted connection spawns a serve task: first
   connection reuses the pre-authenticated upstream,
   later ones reconnect with the same timeout;
   copy_bidirectional(accepted, upstream); failure is
   debug-logged, never propagated. *)
type pipe_serve_action =
  | Serve_reuse_first_upstream
  | Serve_reconnect
  | Serve_break_create_failed
  | Serve_break_connect_failed

let pipe_serve_action ~connect_ok ~create_next_ok ~first_upstream_left =
  if not connect_ok then Serve_break_connect_failed
  else if not create_next_ok then Serve_break_create_failed
  else if first_upstream_left then Serve_reuse_first_upstream
  else Serve_reconnect

let pipe_serve_error_log kind =
  Printf.sprintf "Windows proxy pipe ended kind=%s"
    (io_error_kind_to_string kind)

(* ---------- custom_ca_probe.rs ---------- *)

let probe_tls13_env = "CODEX_CUSTOM_CA_PROBE_TLS13"
let probe_proxy_env = "CODEX_CUSTOM_CA_PROBE_PROXY"
let probe_url_env = "CODEX_CUSTOM_CA_PROBE_URL"

(* env::var(..).ok(): absent OR non-UTF8 value reads as
   None.  env::var_os(..).is_some(): present with any
   value (empty, non-UTF8) counts.  The probe uses var
   for proxy/url and var_os for the TLS 1.3 switch. *)
type env_value =
  | Env_absent
  | Env_utf8 of string
  | Env_non_utf8

let env_var_ok = function Env_utf8 value -> Some value | _ -> None

let env_var_os_present = function Env_absent -> false | _ -> true

type probe_plan = {
  pp_proxy_url : string option;
  pp_target_url : string option;
  pp_timeout_seconds : int option; (* 5 iff target URL present *)
  pp_min_tls13 : bool;
}

let probe_plan ~proxy_env ~url_env ~tls13_env =
  let target_url = env_var_ok url_env in
  { pp_proxy_url = env_var_ok proxy_env;
    pp_target_url = target_url;
    pp_timeout_seconds =
      (match target_url with Some _ -> Some 5 | None -> None);
    pp_min_tls13 = env_var_os_present tls13_env }

(* build_probe_client: with proxy, reqwest::Proxy::https
   (failure wording includes the proxy URL verbatim),
   then build_reqwest_client_with_custom_ca; without,
   build_reqwest_client_for_subprocess_tests.  Both
   custom-CA failures render error.to_string(). *)
type probe_client_branch =
  | Probe_branch_proxy of string
  | Probe_branch_subprocess_tests

let probe_client_branch plan =
  match plan.pp_proxy_url with
  | Some proxy_url -> Probe_branch_proxy proxy_url
  | None -> Probe_branch_subprocess_tests

let probe_proxy_configure_error ~proxy_url ~source =
  Printf.sprintf "failed to configure probe proxy %s: %s" proxy_url
    source

(* post_probe_request shape, copied 1:1: POST, form
   content type, fixed grant body.  The expected success
   body is exactly "ok". *)
let probe_request_method = "POST"
let probe_request_content_type = "application/x-www-form-urlencoded"
let probe_request_body = "grant_type=authorization_code&code=test"
let probe_expected_body = "ok"

let probe_send_error ~debug_source =
  Printf.sprintf "probe request failed: %s" debug_source

let probe_read_body_error ~source =
  Printf.sprintf "failed to read probe response body: %s" source

(* Status checked before body equality; both failures
   are distinct verbatim wordings.  Status Display is
   e.g. "500 Internal Server Error". *)
let probe_response_verdict ~status_is_success ~status_display ~body =
  if not status_is_success then
    Error
      (Printf.sprintf "probe request returned %s: %s" status_display
         body)
  else if body <> probe_expected_body then
    Error (Printf.sprintf "probe response body mismatch: %s" body)
  else Ok ()

(* main: current-thread tokio runtime; build failure
   eprintln + exit 1; run_probe Ok -> println "ok",
   exit 0; Err -> eprintln message, exit 1. *)
let probe_runtime_error ~source =
  Printf.sprintf "failed to create probe runtime: %s" source

type probe_main_outcome = {
  pmo_stdout : string option;
  pmo_stderr : string option;
  pmo_exit_code : int;
}

let probe_main_outcome result =
  match result with
  | Ok () ->
      { pmo_stdout = Some "ok"; pmo_stderr = None; pmo_exit_code = 0 }
  | Error message ->
      { pmo_stdout = None;
        pmo_stderr = Some message;
        pmo_exit_code = 1 }

(* run_probe order: read proxy/url env, builder, timeout
   iff URL, min TLS 1.3 iff env present, build client,
   POST iff URL.  No URL = construction-only probe. *)
let probe_run_steps plan =
  [ "read proxy env"; "read url env"; "builder" ]
  @ (match plan.pp_timeout_seconds with
     | Some _ -> [ "timeout 5s" ]
     | None -> [])
  @ (if plan.pp_min_tls13 then [ "min_tls_version TLS_1_3" ] else [])
  @ [ "build client" ]
  @ (match plan.pp_target_url with
     | Some _ -> [ "post probe request" ]
     | None -> [])

let _ = LT.trim_ascii_ws

let live18_remaining_long_tail =
  [ "real libcurl Negotiate/NTLM exchange + SSPI token \
     bytes (Windows platform capture, cfg-49)";
    "named-pipe ERROR_PIPE_BUSY / reject-remote-client \
     OS behaviour (Windows platform capture)";
    "custom_ca_probe against a live HTTPS endpoint \
     (mock SSE / state compare, cfg-50)";
    "curl setter failure Display strings per option \
     (crate golden: curl crate pin at 52baeae)" ]
