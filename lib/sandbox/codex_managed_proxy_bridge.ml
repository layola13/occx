(* Managed-proxy host bridges: the live executor behind
   proxy_routing.rs prepare_host_proxy_route_spec /
   start_host_proxy_bridges / run_host_bridge /
   activate_proxy_routes_in_netns and proxy_lifecycle.rs listener
   handoff. Planning, env rewriting, spec codec, handoff
   validation and slot policy are transcribed in
   Codex_linux_managed_proxy_routing; this module owns the
   sockets, threads and descriptor lifecycle.

   Upstream: codex-rs/linux-sandbox/src/proxy_routing.rs,
   proxy_lifecycle.rs; attribution frame from
   network-proxy/src/attribution.rs (Codex_proxy_attribution).
   Baseline: openai/codex HEAD 52baeae.

   Shape: one bootstrap socketpair per upstream endpoint. The
   outer supervisor holds the host end and, after the sandbox
   child inherits stdio, starts one bridge thread per endpoint;
   the inner helper (inside the bwrap network namespace) binds a
   loopback listener, passes it to the host over the bootstrap
   channel (SCM_RIGHTS), waits for the ready byte, rewrites the
   proxy env values to the in-netns listener port, and closes
   both bootstrap descriptors before seccomp/exec. Each accepted
   connection is dialed to the upstream proxy endpoint from the
   host namespace, preceded by the attribution frame when a token
   was extracted, then copied bidirectionally.

   Residuals (registered in COVERAGE.md): the private per-thread
   descriptor table (proxy_lifecycle private_bridge_control,
   close_range UNSHARE) is not reproduced -- OCaml threads share
   one descriptor table, so bridges run on upstream's documented
   fallback arm (shared table); fd-pressure isolation between
   routes is therefore weaker than upstream's primary arm.
   Route-spec serde error wording is approximated. The copy pump
   is upstream's two copy threads (copy_and_shutdown): half-close
   (shutdown write on EOF), the 1s error-then-stall shutdown, and
   clean-EOF waits unbounded exactly as upstream.

   ococ reuse: no ococ proxy bridge exists (sqrequest carries
   opencode semantics, CONTRACT section 6); C stub shape follows
   ococ lib/spawn_stubs.c via sandbox_stubs.c. *)

module R = Codex_linux_managed_proxy_routing

external unsetenv : string -> unit = "caml_codex_unsetenv"

type routing = Codex_seccomp.proxy_routing

(* HostProxyBridge: only the sandbox end crosses exec. *)
type host_proxy_bridge = {
  endpoint : R.proxy_endpoint;
  bridge_routing : routing;
  host_control : int;
  sandbox_control : int;
  attribution_token : string option;
}

let fd_of (d : Unix.file_descr) : int = Obj.magic d
let descr_of (fd : int) : Unix.file_descr = Obj.magic fd

let close_quietly fd = try Unix.close (descr_of fd) with _ -> ()

(* io::Error Display shape for OS errors: "<strerror> (os error N)".
   OCaml's Unix.error variant index is not the errno, so map the
   spellings this module can surface. *)
let errno_of_unix_error = function
  | Unix.EPERM -> 1
  | Unix.ENOENT -> 2
  | Unix.EINTR -> 4
  | Unix.EIO -> 5
  | Unix.EBADF -> 9
  | Unix.EAGAIN -> 11
  | Unix.ENOMEM -> 12
  | Unix.EACCES -> 13
  | Unix.E2BIG -> 7
  | Unix.ENOEXEC -> 8
  | Unix.EEXIST -> 17
  | Unix.ENOTDIR -> 20
  | Unix.EISDIR -> 21
  | Unix.EINVAL -> 22
  | Unix.EROFS -> 30
  | Unix.ENAMETOOLONG -> 36
  | Unix.ELOOP -> 40
  | Unix.ENFILE -> 23
  | Unix.EMFILE -> 24
  | Unix.EPIPE -> 32
  | Unix.ENOSPC -> 28
  | Unix.ECONNRESET -> 104
  | Unix.ENOTCONN -> 107
  | Unix.ETIMEDOUT -> 110
  | Unix.ECONNREFUSED -> 111
  | Unix.EADDRINUSE -> 98
  | Unix.EADDRNOTAVAIL -> 99
  | Unix.ENETUNREACH -> 101
  | _ -> 1

let os_error_string error =
  Printf.sprintf "%s (os error %d)" (Unix.error_message error)
    (errno_of_unix_error error)

let environment_pairs () =
  Array.to_list (Unix.environment ())
  |> List.filter_map (fun entry ->
         match String.index_opt entry '=' with
         | Some i ->
             Some
               ( String.sub entry 0 i,
                 String.sub entry (i + 1) (String.length entry - i - 1) )
         | None -> None)

(* prepare_host_proxy_route_spec: the outer supervisor holds the
   upstream credential and host sockets. The attribution token
   leaves the process environment before bubblewrap and the
   bridge threads start, even when planning then fails. *)
let prepare_host_proxy_route_spec ~loopback_ports ~routing () =
  try
    Codex_linux_helper_mounts.disable_process_dumping ();
    let plan =
      R.extract_attribution_token_and_plan (environment_pairs ())
        ~loopback_ports
    in
    (try unsetenv R.proxy_attribution_token_env_key with _ -> ());
    match plan with
    | Error e -> Error e
    | Ok (attribution_token, plan) -> (
        match
          R.proxy_route_spec_refusal
            ~transparent_tcp:(routing = Codex_seccomp.Transparent_tcp)
            ~loopback_ports plan
        with
        | Some refusal -> Error refusal
        | None ->
            (* BTreeMap<SocketAddr, HostProxyBridge>: one bridge
               per endpoint, bridges ordered by endpoint. *)
            let bridges = ref [] in
            let bridge_for endpoint =
              match
                List.find_opt
                  (fun b -> b.endpoint = endpoint)
                  !bridges
              with
              | Some bridge -> bridge
              | None ->
                  let host, sandbox =
                    Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
                  in
                  let bridge =
                    { endpoint;
                      bridge_routing = routing;
                      host_control =
                        R.move_fd_above_stdio (fd_of host);
                      sandbox_control =
                        R.move_fd_above_stdio (fd_of sandbox);
                      attribution_token }
                  in
                  bridges := bridge :: !bridges;
                  bridge
            in
            let routes =
              List.map
                (fun (route : R.planned_proxy_route) ->
                  let bridge = bridge_for route.endpoint in
                  { R.env_key = route.env_key;
                    control_fd = bridge.sandbox_control })
                plan.routes
            in
            let bridges =
              List.sort
                (fun a b ->
                  match String.compare a.endpoint.ip b.endpoint.ip with
                  | 0 -> compare a.endpoint.port b.endpoint.port
                  | n -> n)
                !bridges
            in
            Ok (R.proxy_route_spec_to_json routes, bridges))
  with Unix.Unix_error (error, _, _) -> Error (os_error_string error)

let sandbox_control_fds bridges =
  List.map (fun b -> b.sandbox_control) bridges

(* ---- bidirectional copy (proxy_bidirectional) ---- *)

let write_all fd bytes offset length =
  let rec go offset length =
    if length > 0 then
      let written = Unix.write fd bytes offset length in
      go (offset + written) (length - written)
  in
  go offset length

(* proxy_routing.rs copy_and_shutdown: copy one direction to
   EOF/error, shut down the destination write side, signal the
   peer direction, and -- only on error -- give the peer up to
   [bridge_copy_stall_timeout_s] to flush queued bytes before
   shutting both sockets down so a stalled peer still releases
   the connection slot.  The copy error itself is returned, never
   swallowed: an immediate both-sides shutdown on error (the
   previous select pump) truncated a pending response when the
   upload side failed first. *)
let copy_and_shutdown source destination ~done_write ~peer_read =
  let buffer = Bytes.create 16384 in
  let shutdown_quietly fd how =
    try Unix.shutdown fd how with _ -> ()
  in
  let result =
    try
      let rec loop () =
        match Unix.read source buffer 0 (Bytes.length buffer) with
        | 0 -> ()
        | n ->
            write_all destination buffer 0 n;
            loop ()
      in
      loop ();
      Ok ()
    with Unix.Unix_error (error, _, _) -> Error (os_error_string error)
  in
  shutdown_quietly destination Unix.SHUTDOWN_SEND;
  (try ignore (Unix.write done_write (Bytes.make 1 'x') 0 1) with _ -> ());
  (match result with
   | Ok () -> ()
   | Error _ -> (
       match Unix.select [ peer_read ] [] []
             (float_of_int R.bridge_copy_stall_timeout_s) with
       | [], _, _ ->
           shutdown_quietly source Unix.SHUTDOWN_ALL;
           shutdown_quietly destination Unix.SHUTDOWN_ALL
       | _ -> ()
       | exception Unix.Unix_error _ -> ()));
  result

(* proxy_routing.rs proxy_bidirectional: the download direction
   runs on its own thread, the upload direction on the caller's;
   the download result is joined first and its error wins, then
   the upload result is returned. *)
let proxy_bidirectional upstream client =
  let upload_done_read, upload_done_write = Unix.pipe () in
  let download_done_read, download_done_write = Unix.pipe () in
  let response_result = ref (Error R.bridge_thread_panicked) in
  let response_thread =
    Thread.create
      (fun () ->
        response_result :=
          (try
             copy_and_shutdown upstream client
               ~done_write:download_done_write ~peer_read:upload_done_read
           with _ -> Error R.bridge_thread_panicked))
      ()
  in
  let request_result =
    copy_and_shutdown client upstream ~done_write:upload_done_write
      ~peer_read:download_done_read
  in
  Thread.join response_thread;
  List.iter close_quietly
    [ fd_of upload_done_read; fd_of upload_done_write;
      fd_of download_done_read; fd_of download_done_write ];
  match !response_result with
  | Error _ as error -> error
  | Ok () -> request_result

(* ---- host bridge (run_host_bridge) ---- *)

type connection_slots = {
  slots : R.connection_slots;
  slots_mutex : Mutex.t;
}

let slots_acquire slots ~transparent_tcp =
  (* TransparentTcp waits in the accept loop, before allocating
     another thread or upstream socket; Explicit drops the
     connection when no slot is free. *)
  let rec go () =
    Mutex.lock slots.slots_mutex;
    let decision =
      R.connection_slots_try_acquire slots.slots ~transparent_tcp
    in
    Mutex.unlock slots.slots_mutex;
    match decision with
    | R.Acquired -> true
    | R.Drop_connection -> false
    | R.Wait_for_slot ->
        Thread.delay 0.01;
        go ()
  in
  go ()

let slots_release slots =
  Mutex.lock slots.slots_mutex;
  R.connection_slots_release slots.slots;
  Mutex.unlock slots.slots_mutex

let serve_connection bridge client =
  let endpoint = bridge.endpoint in
  let upstream =
    try
      let socket =
        Unix.socket
          (if String.contains endpoint.ip ':' then Unix.PF_INET6
           else Unix.PF_INET)
          Unix.SOCK_STREAM 0
      in
      Unix.connect socket
        (Unix.ADDR_INET
           (Unix.inet_addr_of_string endpoint.ip, endpoint.port));
      Some socket
    with Unix.Unix_error _ -> None
  in
  match upstream with
  | None -> (try Unix.close client with _ -> ())
  | Some upstream ->
      let attributed =
        match bridge.attribution_token with
        | None -> true
        | Some token -> (
            (* The shared ingress must reject unauthenticated
               connections; do not forward application bytes if
               this bridge cannot prove the exec attribution
               first. *)
            match Codex_proxy_attribution.write_attribution_frame token with
            | Error _ -> false
            | Ok frame -> (
                try
                  write_all upstream (Bytes.of_string frame) 0
                    (String.length frame);
                  true
                with Unix.Unix_error _ -> false))
      in
      if attributed then ignore (proxy_bidirectional upstream client);
      (try Unix.close upstream with _ -> ());
      (try Unix.close client with _ -> ())

let run_host_bridge bridge =
  (* The listener stays in the sandbox network namespace.
     Connections to the upstream proxy are opened here in the
     host network namespace. *)
  match R.receive_listener bridge.host_control with
  | Error e -> Error e
  | Ok listener -> (
      try
        write_all (descr_of bridge.host_control)
          (Bytes.make 1 (Char.chr R.host_bridge_ready))
          0 1;
        close_quietly bridge.host_control;
        let slots =
          { slots = R.connection_slots_new (); slots_mutex = Mutex.create () }
        in
        let transparent_tcp =
          bridge.bridge_routing = Codex_seccomp.Transparent_tcp
        in
        let rec accept_loop () =
          match Unix.accept (descr_of listener) with
          | client, _ ->
              if slots_acquire slots ~transparent_tcp then begin
                let _thread =
                  Thread.create
                    (fun () ->
                      (try serve_connection bridge client with _ -> ());
                      slots_release slots)
                    ()
                in
                ()
              end
              else (try Unix.close client with _ -> ());
              accept_loop ()
          | exception Unix.Unix_error (error, _, _) ->
              if R.host_bridge_accept_retry error then begin
                (* Keep the listener available when descriptor
                   pressure subsides. *)
                Thread.delay 0.1;
                accept_loop ()
              end
              else Error (os_error_string error)
        in
        accept_loop ()
      with Unix.Unix_error (error, _, _) -> Error (os_error_string error))

(* start_host_proxy_bridges: bridge threads start only in the
   outer supervisor, after the child inherits the command's
   stdio. If setup fails, closing a host socket fails the
   handoff. Diagnostics go to the stderr saved before detaching. *)
let start_host_proxy_bridges bridges =
  let startup_stderr = ref None in
  let result =
    try
      List.iteri
        (fun index bridge ->
          close_quietly bridge.sandbox_control;
          if index = 0 then begin
            (* Reuse the slot freed above for diagnostics, even at
               the FD limit. The child already inherited its
               stdio; detach ours before starting any worker. *)
            startup_stderr :=
              (try Some (Unix.dup Unix.stderr) with _ -> None);
            R.detach_bridge_stdio ()
          end;
          let _thread =
            Thread.create
              (fun () -> ignore (run_host_bridge bridge))
              ()
          in
          ())
        bridges;
      Ok ()
    with Unix.Unix_error (error, _, _) -> Error (os_error_string error)
  in
  match (result, !startup_stderr) with
  | Error e, Some stderr ->
      let line = R.host_bridge_startup_failure e ^ "\n" in
      (try write_all stderr (Bytes.of_string line) 0 (String.length line)
       with _ -> ())
  | _ -> ()

(* ---- inner activation (activate_proxy_routes_in_netns) ---- *)

(* ProxyRouteSpec serde shape:
   {"routes":[{"env_key":"HTTP_PROXY","control_fd":7}]} *)
let parse_proxy_route_spec spec =
  let find_sub_from s sub start =
    let ls = String.length s and lsub = String.length sub in
    let rec go i =
      if i + lsub > ls then None
      else if String.sub s i lsub = sub then Some i
      else go (i + 1)
    in
    go start
  in
  let rec entries acc pos =
    match find_sub_from spec "\"env_key\"" pos with
    | None -> List.rev acc
    | Some at -> (
        match find_sub_from spec "\"" (at + 9) with
        | None -> List.rev acc
        | Some open_quote -> (
            match find_sub_from spec "\"" (open_quote + 1) with
            | None -> List.rev acc
            | Some close_quote -> (
                let env_key =
                  String.sub spec (open_quote + 1)
                    (close_quote - open_quote - 1)
                in
                match find_sub_from spec "\"control_fd\"" close_quote with
                | None -> List.rev acc
                | Some fd_at ->
                    let start = ref (fd_at + 12) in
                    while
                      !start < String.length spec
                      && (spec.[!start] = ':' || spec.[!start] = ' ')
                    do
                      incr start
                    done;
                    let stop = ref !start in
                    while
                      !stop < String.length spec
                      && spec.[!stop] >= '0' && spec.[!stop] <= '9'
                    do
                      incr stop
                    done;
                    if !stop = !start then List.rev acc
                    else
                      let control_fd =
                        int_of_string
                          (String.sub spec !start (!stop - !start))
                      in
                      entries
                        ({ R.env_key; control_fd } :: acc)
                        !stop)))
  in
  if find_sub_from spec "\"routes\"" 0 = None then
    Error "missing field `routes` at line 1 column 2"
  else Ok (entries [] 0)

(* bind_local_loopback_listener: retry once after bringing the
   loopback interface up when the namespace has no lo yet. *)
let bind_local_loopback_listener () =
  let bind_once () =
    let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt socket Unix.SO_REUSEADDR true;
    Unix.bind socket
      (Unix.ADDR_INET (Unix.inet_addr_of_string "127.0.0.1", 0));
    Unix.listen socket 128;
    socket
  in
  try Ok (bind_once ())
  with Unix.Unix_error (error, _, _) ->
    if R.loopback_bind_retry error then
      try
        R.ensure_loopback_interface_up ();
        Ok (bind_once ())
      with Unix.Unix_error (error, _, _) -> Error (os_error_string error)
    else Error (os_error_string error)

let read_exact_byte fd =
  let buffer = Bytes.create 1 in
  let rec go () =
    match Unix.read fd buffer 0 1 with
    | 1 -> Ok (Bytes.get buffer 0)
    | 0 -> Error "failed to fill whole buffer"
    | _ -> go ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
    | exception Unix.Unix_error (error, _, _) ->
        Error (os_error_string error)
  in
  go ()

(* activate_proxy_routes_in_netns: claim each bootstrap descriptor
   once, hand the host a loopback listener bound in this
   namespace, wait for its ready byte, then rewrite the proxy
   env values to the local listener port. Returns the SOCKS
   bridge port when ALL_PROXY rewrites to a socks5/socks5h URL
   (transparent-TCP relay input). *)
let activate_proxy_routes_in_netns ~spec ~loopback_ports =
  match parse_proxy_route_spec spec with
  | Error _ as e -> e
  | Ok routes -> (
      match R.proxy_activate_validate ~routes ~loopback_ports with
      | Error _ as e -> e
      | Ok () ->
          let local_port_by_control = ref [] in
          let rec claim = function
            | [] -> Ok ()
            | (route : R.proxy_route_entry) :: rest ->
                if List.mem_assoc route.control_fd !local_port_by_control
                then claim rest
                else
                  let control = route.control_fd in
                  (match
                     try Ok (R.fcntl_getfd control)
                     with Unix.Unix_error (error, _, _) ->
                       Error (os_error_string error)
                   with
                   | Error _ as e -> e
                   | Ok flags -> (
                       (* Claim the descriptor: CLOEXEC so neither it
                          nor the listener can reach the namespace
                          reaper or the untrusted command. *)
                       (try R.fcntl_setfd control (flags lor 1)
                        with _ -> ());
                       (try
                          Unix.setsockopt_float (descr_of control)
                            Unix.SO_RCVTIMEO
                            (float_of_int R.proxy_handoff_timeout_s)
                        with _ -> ());
                       match bind_local_loopback_listener () with
                       | Error _ as e -> e
                       | Ok listener ->
                           let local_port =
                             match Unix.getsockname listener with
                             | Unix.ADDR_INET (_, port) -> port
                             | _ -> 0
                           in
                           let handoff =
                             match
                               R.send_listener control (fd_of listener)
                             with
                             | Error _ as e -> e
                             | Ok () -> (
                                 match
                                   read_exact_byte (descr_of control)
                                 with
                                 | Ok byte
                                   when Char.code byte
                                        = R.host_bridge_ready ->
                                     Ok ()
                                 | Ok _ ->
                                     Error
                                       "host bridge did not accept its \
                                        listener"
                                 | Error _ as e -> e)
                           in
                           (* Loop scope closes both descriptors,
                              leaving only the host's listener. *)
                           (try Unix.close listener with _ -> ());
                           close_quietly control;
                           (match handoff with
                            | Error _ as e -> e
                            | Ok () ->
                                local_port_by_control :=
                                  (control, local_port)
                                  :: !local_port_by_control;
                                claim rest)))
          in
          (match claim routes with
           | Error _ as e -> e
           | Ok () ->
               let socks_bridge = ref None in
               let rec rewrite = function
                 | [] -> Ok !socks_bridge
                 | (route : R.proxy_route_entry) :: rest -> (
                     match
                       List.assoc_opt route.control_fd
                         !local_port_by_control
                     with
                     | None -> Error "missing proxy listener port"
                     | Some local_port -> (
                         match Sys.getenv_opt route.env_key with
                         | None ->
                             Error (R.proxy_missing_env_key route.env_key)
                         | Some original -> (
                             match
                               R.rewrite_proxy_env_value original local_port
                             with
                             | None ->
                                 Error
                                   (R.proxy_rewrite_failure route.env_key)
                             | Some rewritten ->
                                 (match
                                    R.proxy_socks_bridge_port
                                      ~env_key:route.env_key ~rewritten
                                      ~local_port
                                  with
                                  | Some _ as port ->
                                      socks_bridge := port
                                  | None -> ());
                                 Unix.putenv route.env_key rewritten;
                                 rewrite rest)))
               in
               rewrite routes))
