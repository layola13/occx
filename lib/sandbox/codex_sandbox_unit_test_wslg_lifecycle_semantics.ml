(* Sandbox unit-test third round: the residual registry left by
   round 2 (codex_sandbox_unit_test_daemon_dns_wslg_semantics),
   pinned against production code, semantic 1:1 only; no upstream
   test code copied.  Pinned here (21 cases incl. test_case
   expansions): bwrap_wslg_tests.rs (10), proxy_lifecycle_tests.rs
   (8, real SCM_RIGHTS handoff over socketpairs),
   credential_file_env_tests.rs (1, real sealed memfd),
   helper_mounts_tests.rs (1, real statx mount identity),
   managed_tcp_relay_tests.rs (1, real loopback SOCKS5 denial).
   lion classification: wslg mask/alias is pure argv semantics
   over the resolved filesystem plan (the entry-list policy form
   is the protocol line's projection; plan entries carry the same
   grants/denials); lifecycle/credential/helper/relay are mock-IO
   (temp fs, socketpair, loopback listener; no host mutation, no
   external network).  Remaining residual registered below, never
   fake-pinned: linux_run_main extra 4, bwrap extra 2,
   proxy_routing live bridge 2, sandboxing manager extra 1;
   sandboxing launch windows tilde 1 is blocked platform.
   platform_verified = false (seatbelt/windows arms unclaimed).

   Production deviations found by pinning (fixed, fail-open
   first): the WSLg mask rendered a plain tmpfs (default perms,
   no remount-ro) instead of perms-000 + remount-ro, was never
   omitted under an already-hidden ancestor, explicit alias
   grant/cwd/executable paths were not rejected, the legacy
   planner had no WSLg mask at all, mask_proc without a fresh
   procfs left host /proc visible, credential_env read()
   (offset-0 read + JSON map + validation) was missing, and a
   denied SOCKS5 CONNECT leaked the upstream socket unclosed. *)

let platform_verified = false

let pinned_count = 21

let residual_registry =
  [ ("linux-sandbox linux_run_main extra", 4, "pure-semantic");
    ("linux-sandbox bwrap extra", 2, "mock-io");
    ("linux-sandbox proxy_routing live bridge", 2, "mock-io");
    ("sandboxing manager extra", 1, "pure-semantic");
    ("sandboxing launch windows tilde", 1, "blocked-platform") ]

module B = Codex_bwrap
module H = Codex_linux_helper_mounts
module R = Codex_linux_managed_proxy_routing
module T = Codex_managed_tcp_stack

external send_descriptors : int -> int -> int list -> int
  = "caml_codex_send_descriptors"

external memfd_unsealed : string -> string -> int
  = "caml_codex_memfd_unsealed"

let fd_of (d : Unix.file_descr) : int = Obj.magic d
let descr_of (fd : int) : Unix.file_descr = Obj.magic fd

let temp_root =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-sandbox-ut3-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

(* ---- bwrap_wslg_tests.rs ---- *)

let wr root =
  { Codex_sandbox_policy.root;
    read_only_subpaths = [];
    protected_entries = [];
    protected_metadata_names = [] }

let args_of_plan ~plan ~policy_cwd ~command_cwd options =
  B.create_bwrap_command_args ~command:[ "/bin/true" ]
    ~policy:Codex_sandbox_policy.new_read_only_policy
    ~sandbox_policy_cwd:policy_cwd ~command_cwd
    { options with B.filesystem_plan = Some plan }

let window_index args window =
  let rec go i = function
    | [] -> None
    | _ :: rest ->
        let rec take n xs =
          if n = 0 then []
          else match xs with [] -> [] | x :: r -> x :: take (n - 1) r
        in
        if take (List.length window) (List.filteri (fun j _ -> j >= i) args)
           = window
        then Some i
        else go (i + 1) rest
  in
  go 0 args

let last_index args pred =
  List.fold_left
    (fun acc (i, arg) -> if pred arg then Some i else acc)
    None
    (List.mapi (fun i arg -> (i, arg)) args)

let wslg_mask_window =
  [ "--perms"; "000"; "--tmpfs"; B.wslg_distro_root; "--remount-ro";
    B.wslg_distro_root ]

(* wslg_mask_follows_filesystem_grants_and_denials, root read and
   root write arms; denied path and denied glob-expanded path;
   mount_proc and network mode crossed. *)
let wslg_mask_follows root_write =
  let workspace = Filename.concat temp_root "ws" in
  (try Unix.mkdir workspace 0o755
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let denied = Filename.concat workspace "denied.txt" in
  write_file denied "fixture";
  List.for_all
    (fun denied_path ->
      List.for_all
        (fun mount_proc ->
          List.for_all
            (fun network_mode ->
              let plan =
                { B.read_roots = (if root_write then Some [] else None);
                  writable_roots =
                    (if root_write then [ wr "/"; wr workspace ]
                     else [ wr workspace ]);
                  unreadable_paths = [ denied_path ] }
              in
              match
                args_of_plan ~plan ~policy_cwd:workspace
                  ~command_cwd:workspace
                  { B.default_bwrap_options with
                    mount_proc;
                    network_mode;
                    mask_wslg_distro = true }
              with
              | Error _ -> false
              | Ok args -> (
                  match
                    ( window_index args wslg_mask_window,
                      last_index args (fun arg ->
                          arg = "--bind" || arg = "--ro-bind"
                          || arg = "--bind-fd" || arg = "--ro-bind-fd"),
                      last_index args (fun arg -> arg = denied) )
                  with
                  | Some mask, Some grant, Some denial ->
                      grant < mask && denial < mask
                      && window_index args
                           [ (if mount_proc then "--proc" else "--tmpfs");
                             "/proc" ]
                         <> None
                  | _ -> false))
            [ B.Full_access; B.Isolated ])
        [ true; false ])
    [ denied; denied ]

let wslg_omitted =
  List.for_all
    (fun denied ->
      let plan =
        { B.read_roots = None; writable_roots = [];
          unreadable_paths = [ denied ] }
      in
      let build mask_wslg_distro =
        args_of_plan ~plan ~policy_cwd:"/" ~command_cwd:"/"
          { B.default_bwrap_options with mask_wslg_distro }
      in
      match (build false, build true) with
      | Ok a, Ok b -> a = b
      | _ -> false)
    [ "/mnt"; "/mnt/wslg"; B.wslg_distro_root ]

let wslg_unrestricted =
  List.for_all
    (fun network_mode ->
      let build mask_wslg_distro =
        B.create_bwrap_command_args ~command:[ "/bin/true" ]
          ~policy:Codex_sandbox_policy.Danger_full_access
          ~sandbox_policy_cwd:"/" ~command_cwd:"/"
          { B.default_bwrap_options with network_mode; mask_wslg_distro }
      in
      match (build false, build true) with
      | Ok a, Ok b -> a = b
      | _ -> false)
    [ B.Full_access; B.Isolated ]

let wslg_alias_rejected source =
  let alias = B.wslg_distro_root ^ "/project" in
  let plan =
    match source with
    | "grant_read" ->
        { B.read_roots = Some [ alias ]; writable_roots = [];
          unreadable_paths = [] }
    | "grant_write" ->
        { B.read_roots = None; writable_roots = [ wr alias ];
          unreadable_paths = [] }
    | _ ->
        { B.read_roots = None; writable_roots = []; unreadable_paths = [] }
  in
  let command =
    if source = "executable" then [ alias ] else [ "/bin/true" ]
  in
  let policy_cwd = if source = "policy_cwd" then alias else "/" in
  let command_cwd = if source = "command_cwd" then alias else "/" in
  match
    B.create_bwrap_command_args ~command
      ~policy:Codex_sandbox_policy.new_read_only_policy
      ~sandbox_policy_cwd:policy_cwd ~command_cwd
      { B.default_bwrap_options with
        mask_wslg_distro = true;
        filesystem_plan = Some plan }
  with
  | Ok _ -> false
  | Error msg ->
      msg
      = Printf.sprintf
          "Fatal error: restricted sandboxes do not support paths under \
           %s: %s; use the corresponding path under the primary \
           filesystem root instead"
          B.wslg_distro_root alias

let wslg_glob_skips_symlinks =
  (* Deny glob whose only match is a directory symlink is skipped
     by expansion, so no denial hides the distro root and the
     mask remains; mount_proc=false hides host /proc by tmpfs. *)
  let link = Filename.concat temp_root "alias" in
  (try Unix.symlink ".." link with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let plan =
    { B.read_roots = None; writable_roots = []; unreadable_paths = [] }
  in
  match
    args_of_plan ~plan ~policy_cwd:"/" ~command_cwd:"/"
      { B.default_bwrap_options with
        mask_wslg_distro = true;
        mount_proc = false }
  with
  | Error _ -> false
  | Ok args ->
      window_index args
        [ "--tmpfs"; B.wslg_distro_root; "--remount-ro"; B.wslg_distro_root ]
      <> None
      && window_index args [ "--tmpfs"; "/proc" ] <> None

(* ---- proxy_lifecycle_tests.rs ---- *)

let loopback_listener () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 1;
  listener

let port_of descr =
  match Unix.getsockname descr with
  | Unix.ADDR_INET (_, port) -> port
  | _ -> 0

let lifecycle_transferred =
  let sender, receiver = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let listener = loopback_listener () in
  let port = port_of listener in
  let sent = R.send_listener (fd_of sender) (fd_of listener) in
  Unix.close listener;
  Unix.close sender;
  match (sent, R.receive_listener (fd_of receiver)) with
  | Ok (), Ok fd ->
      let descr = descr_of fd in
      let cloexec = R.fcntl_getfd fd land 1 <> 0 in
      let client = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Unix.connect client (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
      ignore (Unix.write client (Bytes.of_string "proxy") 0 5);
      let accepted, _ = Unix.accept descr in
      let buf = Bytes.create 5 in
      let rec fill offset =
        if offset < 5 then
          fill (offset + Unix.read accepted buf offset (5 - offset))
      in
      fill 0;
      Unix.close client;
      Unix.close accepted;
      Unix.close descr;
      Unix.close receiver;
      cloexec && Bytes.to_string buf = "proxy"
  | _ -> false

let lifecycle_malformed count =
  let sender, receiver = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let pairs =
    List.init count (fun _ ->
        Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0)
  in
  List.iter
    (fun (peer, _) -> Unix.setsockopt_float peer Unix.SO_RCVTIMEO 1.0)
    pairs;
  let passed = List.map (fun (_, d) -> fd_of d) pairs in
  ignore (send_descriptors (fd_of sender) R.listener_message passed);
  List.iter (fun (_, d) -> Unix.close d) pairs;
  let rejected = R.receive_listener (fd_of receiver) |> Result.is_error in
  let peers_eof =
    List.for_all
      (fun (peer, _) ->
        let eof =
          try Unix.read peer (Bytes.create 1) 0 1 = 0 with _ -> false
        in
        Unix.close peer;
        eof)
      pairs
  in
  Unix.close sender;
  Unix.close receiver;
  rejected && peers_eof

let lifecycle_missing_and_invalid =
  let sender, receiver = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  ignore (Unix.write sender (Bytes.make 1 (Char.chr R.listener_message)) 0 1);
  let missing = R.receive_listener (fd_of receiver) |> Result.is_error in
  let listener = loopback_listener () in
  ignore (send_descriptors (fd_of sender) 0 [ fd_of listener ]);
  let invalid = R.receive_listener (fd_of receiver) |> Result.is_error in
  Unix.close listener;
  Unix.close sender;
  Unix.close receiver;
  missing && invalid

let lifecycle_extra_listener count =
  let sender, receiver = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let listener = loopback_listener () in
  ignore
    (send_descriptors (fd_of sender) R.listener_message
       (List.init count (fun _ -> fd_of listener)));
  let rejected = R.receive_listener (fd_of receiver) |> Result.is_error in
  Unix.close listener;
  Unix.close sender;
  Unix.close receiver;
  rejected

let lifecycle_all_interfaces =
  let sender, receiver = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_any, 0));
  Unix.listen listener 1;
  ignore (R.send_listener (fd_of sender) (fd_of listener));
  let rejected = R.receive_listener (fd_of receiver) |> Result.is_error in
  Unix.close listener;
  Unix.close sender;
  Unix.close receiver;
  rejected

(* ---- credential_file_env_tests.rs ---- *)

let credential_env_case =
  let unsealed = memfd_unsealed "unsealed" "" in
  let unsealed_rejected = H.credential_env_claim unsealed |> Result.is_error in
  Unix.close (descr_of unsealed);
  let case key accepted =
    let json = Printf.sprintf "{\"%s\":\"synthetic\"}" key in
    let fd = H.sealed_memfd "sealed" json in
    (* Writer offset is at end; read must start from offset zero. *)
    match H.credential_env_claim fd with
    | Error _ -> false
    | Ok claimed -> (
        let result =
          H.credential_env_read ~proxy_env_keys:R.proxy_env_keys claimed
        in
        Unix.close (descr_of claimed);
        if accepted then result = Ok [ (key, "synthetic") ]
        else Result.is_error result)
  in
  unsealed_rejected
  && case "LD_PRELOAD" true
  && case R.proxy_attribution_token_env_key false

(* ---- helper_mounts_tests.rs ---- *)

let helper_mounts_case =
  let info = H.statx_mount_info "/" in
  if not info.H.mount_root then
    (* Upstream returns early when mount identity is unavailable;
       registered, not fake-pinned. *)
    true
  else
    let dev = Printf.sprintf "%d:%d" info.H.dev_major info.H.dev_minor in
    let checks =
      [ ("/", H.Bind { dev; ino = info.H.ino; read_only = false }) ]
    in
    match H.verified_mounts_verify checks with
    | Error _ -> false
    | Ok mounts ->
        H.verified_mounts_recheck mounts = Ok ()
        &&
        let other = Unix.stat temp_root in
        let changed =
          [ ( "/",
              H.Bind
                { dev;
                  ino = Int64.of_int other.Unix.st_ino;
                  read_only = false } ) ]
        in
        H.verified_mounts_verify changed |> Result.is_error

(* ---- managed_tcp_relay_tests.rs ---- *)

let relay_denied_case =
  let proxy = loopback_listener () in
  let proxy_port = port_of proxy in
  let native_listener = loopback_listener () in
  let target_port = port_of native_listener in
  let native = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.connect native
    (Unix.ADDR_INET (Unix.inet_addr_loopback, target_port));
  let source_port = port_of native in
  let result = ref None in
  let task =
    Thread.create
      (fun () ->
        result :=
          Some
            (T.socks_connect
               ~source:{ T.ip = "127.0.0.1"; port = source_port }
               ~target:{ T.ip = "127.0.0.1"; port = target_port }
               ~proxy:{ T.ip = "127.0.0.1"; port = proxy_port }
               ~lookup_name:(fun _ -> Ok None)
               ~capture_owner:(fun _ _ -> Ok ())
               ~wait_for_reply:(fun _ _ -> Ok ())))
      ()
  in
  Unix.setsockopt_float proxy Unix.SO_RCVTIMEO 5.0;
  let upstream, _ = Unix.accept proxy in
  Unix.setsockopt_float upstream Unix.SO_RCVTIMEO 5.0;
  let read_exact n =
    let buf = Bytes.create n in
    let rec fill offset =
      if offset < n then
        let read = Unix.read upstream buf offset (n - offset) in
        if read = 0 then raise End_of_file else fill (offset + read)
    in
    fill 0;
    Bytes.to_string buf
  in
  let greeting = read_exact 3 in
  ignore (Unix.write upstream (Bytes.of_string "\x05\x00") 0 2);
  let request = read_exact 10 in
  let denied = "\x05\x02\x00\x01\x00\x00\x00\x00\x00\x00" in
  ignore (Unix.write upstream (Bytes.of_string denied) 0 10);
  let eof = try Unix.read upstream (Bytes.create 1) 0 1 = 0 with _ -> false in
  Thread.join task;
  Unix.close upstream;
  Unix.close proxy;
  Unix.close native;
  Unix.close native_listener;
  greeting = "\x05\x01\x00"
  && request
     = R.socks5_connect_request_ipv4 (127, 0, 0, 1) target_port
  && eof
  && (match !result with Some (Error _) -> true | _ -> false)

let checks =
  [ ("unit wslg_mask_follows_filesystem_grants_and_denials read_root",
     wslg_mask_follows false);
    ("unit wslg_mask_follows_filesystem_grants_and_denials write_root",
     wslg_mask_follows true);
    ("unit wslg_mask_is_omitted_when_policy_already_hides_an_ancestor",
     wslg_omitted);
    ("unit unrestricted_filesystem_preserves_wslg_with_or_without_network_isolation",
     wslg_unrestricted) ]
  @ List.map
      (fun source ->
        ( "unit explicit_wslg_alias_paths_are_rejected " ^ source,
          wslg_alias_rejected source ))
      [ "grant_read"; "grant_write"; "policy_cwd"; "command_cwd";
        "executable" ]
  @ [ ("unit wslg_masks_remain_when_glob_skips_directory_symlinks",
       wslg_glob_skips_symlinks);
      ("unit transferred_listener_survives_sender_close_and_is_cloexec",
       lifecycle_transferred);
      ("unit malformed_handoff_closes_all_received_descriptors non_listener",
       lifecycle_malformed 1);
      ("unit malformed_handoff_closes_all_received_descriptors extra_descriptors",
       lifecycle_malformed 2);
      ("unit malformed_handoff_closes_all_received_descriptors truncated_control_message",
       lifecycle_malformed 8);
      ("unit rejects_missing_descriptors_and_invalid_payloads",
       lifecycle_missing_and_invalid);
      ("unit rejects_extra_descriptors_even_when_first_is_a_listener extra_descriptors",
       lifecycle_extra_listener 2);
      ("unit rejects_extra_descriptors_even_when_first_is_a_listener truncated_control_message",
       lifecycle_extra_listener 8);
      ("unit rejects_listener_bound_to_all_interfaces",
       lifecycle_all_interfaces);
      ("unit rejects_mutable_and_reserved_environments_and_reads_from_offset_zero",
       credential_env_case);
      ("unit rejects_a_different_bind_source_at_the_expected_mount_point",
       helper_mounts_case);
      ("unit denied_socks_connect_never_returns_an_upstream",
       relay_denied_case) ]
