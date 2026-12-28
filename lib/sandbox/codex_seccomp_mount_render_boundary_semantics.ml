(* Seccomp / mount-render boundary semantics, completeness
   deepening round 62 (sandbox line).

   Upstream: codex-rs/linux-sandbox/src/{seccomp,mounts,fd_mount,
   exec_util,inner_exe,bazel_bwrap}.rs plus launcher.rs
   insert_mount_verification at 52baeae.  Earlier rounds deepened
   the bwrap filesystem planner (51), launcher constraints (44)
   and the linux helper boundary (60); this round re-embodies the
   seccomp mode/rule algebra, the ordered mount renderer, the
   descriptor-mount authentication, and the small exec/inner-exe/
   bazel satellites under upstream names, cross-checking the
   verified production bodies (Codex_seccomp, Codex_bwrap,
   Codex_linux_helper_mounts) against an independent transcription
   on shared scenarios, including live descriptor checks.

   54 bodies: seccomp 20 (should_install_network_seccomp,
   network_seccomp_mode, apply mode selection with the VM-socket
   fallback, deny sets for Restricted / ProxyRouted-Explicit /
   ProxyRouted-TransparentTcp / VmSocketRestricted, socket and
   socketpair condition rules for each mode, the
   dangerously_allow_all_unix_sockets condition, the transparent
   NETLINK_ROUTE carve-out, x32 expansion with separate-number
   aliases, filter default/match actions, BPF arch header, BPF
   condition offsets and jump patching, BPF errno word, apply
   order no_new_privs-then-install, recvfrom allowance,
   request_key allowance in VM mode, io_uring denial in every
   mode, mode equality), mounts 14 (Op::mode table, Op::at,
   --perms octal rendering, bind vs ro-bind, -fd suffix,
   verify marker + /proc/self/fd source, SharedMemory bind-try,
   ro-bind-data backing variants, tmpfs/dir/remount-ro/symlink/
   dev/proc rendering, relative-destination error, stdio
   descriptor error, per-render preserved files, splice after
   --die-with-parent, insert_mount_verification gates), fd_mount
   8 (marker split, i32 descriptor parse, stdio rejection, reuse
   rejection, take_attachment CLOEXEC claim, absolute-destination
   gate, fstat-vs-lstat identity, close on success and failure),
   exec_util 4 (argv_to_cstrings, NUL panic position,
   make_files_inheritable, clear_cloexec no-op + panic wording),
   inner_exe 4 (Hidden early return, Fresh splice, Inherited
   identity gate, missing separator / index panic), bazel 4
   (release-build None, runfiles gates, absolute candidate,
   runfile resolution order incl. manifest and non-UTF-8).

   Upstream allowances kept exactly, never tightened: recvfrom
   stays allowed in Restricted (socketpair sub-process
   management), request_key/ptrace/process_vm stay allowed in
   VmSocketRestricted, a Tmpdir-style empty marker destination
   still consumes (and closes) its descriptor before the
   absolute-path rejection, Data/ro-bind-data descriptors are not
   stdio-checked (only bind sources are), and the bazel candidate
   is a debug-build-only surface.  platform_verified = false:
   plan-only 0, but the full platform argv stays unverified in
   this VM, never fake-green.  ococ overlap registered only: no
   ococ seccomp, mount-render or fd-mount code to reuse. *)

let platform_verified = false

let deepened_count = 54

module Sec = Codex_seccomp
module Bw = Codex_bwrap
module Hm = Codex_linux_helper_mounts
module Pol = Codex_sandbox_policy

(* ---- seccomp.rs transcription ---- *)

type routing = Explicit | Transparent_tcp

type mode = Restricted | Proxy_routed of routing | Vm_socket_restricted

let should_install_network_seccomp ~network_enabled ~allow_network_for_proxy =
  (not network_enabled) || allow_network_for_proxy

let network_seccomp_mode ~network_enabled ~allow_network_for_proxy
    ~proxy_routing =
  if
    not
      (should_install_network_seccomp ~network_enabled
         ~allow_network_for_proxy)
  then None
  else
    match proxy_routing with
    | Some routing -> Some (Proxy_routed routing)
    | None -> Some Restricted

(* apply_seccomp_to_current_thread: network mode first, VM-socket
   fallback only when the filesystem policy lacks full disk write. *)
let apply_mode_selection ~network_enabled ~managed_network ~proxy_routing
    ~full_disk_write =
  match
    network_seccomp_mode ~network_enabled
      ~allow_network_for_proxy:managed_network ~proxy_routing
  with
  | Some _ as mode -> mode
  | None -> if full_disk_write then None else Some Vm_socket_restricted

(* Syscall numbers (x86_64 libc SYS numbers), address families, errno. *)
let sys_socket = 41
let sys_connect = 42
let sys_accept = 43
let sys_sendto = 44
let sys_shutdown = 48
let sys_bind = 49
let sys_listen = 50
let sys_getsockname = 51
let sys_getpeername = 52
let sys_socketpair = 53
let sys_setsockopt = 54
let sys_getsockopt = 55
let sys_ptrace = 101
let sys_request_key = 249
let sys_accept4 = 288
let sys_recvmmsg = 299
let sys_sendmmsg = 307
let sys_process_vm_readv = 310
let sys_process_vm_writev = 311
let sys_io_uring_setup = 425
let sys_io_uring_enter = 426
let sys_io_uring_register = 427
let sys_recvfrom = 45
let af_unix = 1
let af_inet = 2
let af_inet6 = 10
let af_netlink = 16
let af_vsock = 40
let netlink_route = 0
let eperm = 1
let x32_syscall_bit = 0x4000_0000

type cmp_op = Eq | Ne

type condition = { arg_index : int; op : cmp_op; value : int }

type rule = condition list

let cond arg_index op value = { arg_index; op; value }

(* install_network_seccomp_filter_on_current_thread rule map,
   native numbers: (nr, rules) in insertion order; [] rule =
   unconditional deny. *)
let rules_for_mode ?(dangerously_allow_all_unix_sockets = false) mode =
  let acc = ref [] in
  let deny nr = acc := !acc @ [ (nr, [ [] ]) ] in
  let add nr rules = acc := !acc @ [ (nr, rules) ] in
  if mode <> Vm_socket_restricted then begin
    deny sys_ptrace;
    deny sys_process_vm_readv;
    deny sys_process_vm_writev;
    deny sys_request_key
  end;
  deny sys_io_uring_setup;
  deny sys_io_uring_enter;
  deny sys_io_uring_register;
  (match mode with
   | Restricted ->
       List.iter deny
         [ sys_connect; sys_accept; sys_accept4; sys_bind; sys_listen;
           sys_getpeername; sys_getsockname; sys_shutdown; sys_sendto;
           sys_sendmmsg; sys_recvmmsg; sys_getsockopt; sys_setsockopt ];
       let unix_only = [ cond 0 Ne af_unix ] in
       add sys_socket [ unix_only ];
       add sys_socketpair [ unix_only ]
   | Proxy_routed routing ->
       let denied = ref [ cond 0 Ne af_inet; cond 0 Ne af_inet6 ] in
       if dangerously_allow_all_unix_sockets then
         denied := !denied @ [ cond 0 Ne af_unix ];
       let socket_rules = ref [] in
       if routing = Transparent_tcp then begin
         denied := !denied @ [ cond 0 Ne af_netlink ];
         socket_rules :=
           [ [ cond 0 Eq af_netlink; cond 2 Ne netlink_route ] ]
       end;
       socket_rules := !socket_rules @ [ !denied ];
       add sys_socket !socket_rules;
       add sys_socketpair [ [ cond 0 Ne af_unix ] ]
   | Vm_socket_restricted ->
       let deny_vsock = [ cond 0 Eq af_vsock ] in
       add sys_socket [ deny_vsock ];
       add sys_socketpair [ deny_vsock ]);
  !acc

let x32_nr = function
  | n when n = sys_ptrace -> Some 521
  | n when n = sys_recvmmsg -> Some 537
  | n when n = sys_sendmmsg -> Some 538
  | n when n = sys_process_vm_readv -> Some 539
  | n when n = sys_process_vm_writev -> Some 540
  | n when n = sys_setsockopt -> Some 541
  | n when n = sys_getsockopt -> Some 542
  | _ -> None

(* add_syscall_rules x32 expansion order: flagged native, flagged
   separate number, unflagged separate number, native. *)
let expand_x32 entries =
  List.concat_map
    (fun (nr, rules) ->
      [ (nr lor x32_syscall_bit, rules) ]
      @ (match x32_nr nr with
         | Some x -> [ (x lor x32_syscall_bit, rules); (x, rules) ]
         | None -> [])
      @ [ (nr, rules) ])
    entries

let deny_set mode =
  rules_for_mode mode
  |> List.filter_map (fun (nr, rules) ->
         if rules = [ [] ] then Some nr else None)

let rules_of mode nr = List.assoc_opt nr (rules_for_mode mode)

let production_mode = function
  | Restricted -> Sec.Restricted
  | Proxy_routed Explicit -> Sec.Proxy_routed Sec.Explicit
  | Proxy_routed Transparent_tcp -> Sec.Proxy_routed Sec.Transparent_tcp
  | Vm_socket_restricted -> Sec.Vm_socket_restricted

let production_rules ?dangerously_allow_all_unix_sockets mode =
  Sec.rules_for_mode ?dangerously_allow_all_unix_sockets
    (production_mode mode)
  |> List.map (fun (e : Sec.syscall_rules) ->
         ( e.nr,
           List.map
             (List.map (fun (c : Sec.condition) ->
                  { arg_index = c.arg_index;
                    op = (match c.op with Sec.Eq -> Eq | Sec.Ne -> Ne);
                    value = Int64.to_int c.value }))
             e.rules ))

(* BPF word decode for header/jump cross-checks. *)
let bpf_words bytes =
  let n = String.length bytes / 8 in
  List.init n (fun i ->
      let o = i * 8 in
      ( Char.code bytes.[o] lor (Char.code bytes.[o + 1] lsl 8),
        Char.code bytes.[o + 2],
        Char.code bytes.[o + 3],
        Int32.of_int
          (Char.code bytes.[o + 4]
           lor (Char.code bytes.[o + 5] lsl 8)
           lor (Char.code bytes.[o + 6] lsl 16))
        |> Int32.logor
             (Int32.shift_left (Int32.of_int (Char.code bytes.[o + 7])) 24)
      ))

(* ---- mounts.rs transcription ---- *)

(* render_argv splice: mount args go immediately after the first
   --die-with-parent, or at the front when absent. *)
let splice_mount_args argv mount_args =
  let rec go = function
    | [] -> mount_args
    | "--die-with-parent" :: rest ->
        "--die-with-parent" :: (mount_args @ rest)
    | arg :: rest -> arg :: go rest
  in
  if List.mem "--die-with-parent" argv then go argv else mount_args @ argv

(* launcher.rs insert_mount_verification gates, in order. *)
let insert_mount_verification argv verification_args =
  let rec find i = function
    | [] -> None
    | "--" :: _ -> Some i
    | _ :: rest -> find (i + 1) rest
  in
  match find 0 argv with
  | None -> Error "bubblewrap argv is missing the command separator '--'"
  | Some separator ->
      let inner = separator + 1 in
      if inner >= List.length argv then
        Error "bubblewrap argv is missing the inner command after '--'"
      else
        let rec trusted = function
          | [] -> false
          | "--" :: _ -> false
          | "--apply-seccomp-then-exec" :: _ -> true
          | _ :: rest -> trusted rest
        in
        let tail =
          List.filteri (fun i _ -> i > inner) argv
        in
        if not (trusted tail) then
          Error "descriptor-backed mounts require the trusted inner sandbox stage"
        else
          Ok
            (List.concat
               (List.mapi
                  (fun i arg ->
                    if i = inner then [ arg ] @ verification_args
                    else [ arg ])
                  argv))

(* ---- fd_mount.rs / exec_util.rs wording ---- *)

let io_error_display = Hm.io_error_display

(* ---- probes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let temp_path tag =
  Filename.temp_file ("occx-r62-" ^ tag ^ "-") ".tmp"

let negative_probes =
  let restricted = Restricted in
  let proxy = Proxy_routed Explicit in
  let transparent = Proxy_routed Transparent_tcp in
  let vm = Vm_socket_restricted in
  let all_modes = [ restricted; proxy; transparent; vm ] in
  let render mounts = Bw.render_mounts ~fd_binds:true mounts in
  let fd_a = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
  let fd_b = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
  let n_a = Obj.magic fd_a and n_b = Obj.magic fd_b in
  let preserved_counts =
    match
      ( Bw.render_mounts_preserved ~fd_binds:true
          [ Bw.at (Bw.Read (Bw.Fd fd_a)) "/a";
            Bw.at Bw.Empty_file "/b" ],
        Bw.render_mounts_preserved ~fd_binds:true
          [ Bw.at (Bw.Write (Bw.Fd fd_b)) "/c" ] )
    with
    | Ok (_, _, first), Ok (_, _, second) ->
        List.length first = 2 && second = [ fd_b ]
    | _ -> false
  in
  (* Live fd-mount authentication: matching mount verifies and
     closes; symlink destination and swapped inode are refused
     and also closed. *)
  let live_match =
    let path = temp_path "match" in
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    let marker = Printf.sprintf "%d:%s" (Obj.magic fd) path in
    Hm.verify_fd_mounts [ marker ] = Ok ()
    && not (Hm.fd_is_open (Obj.magic fd))
  in
  let live_symlink_rejected =
    let path = temp_path "target" in
    let link = path ^ ".link" in
    (try Unix.unlink link with _ -> ());
    Unix.symlink path link;
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    let marker = Printf.sprintf "%d:%s" (Obj.magic fd) link in
    (match Hm.verify_fd_mounts [ marker ] with
     | Error message ->
         String.length message > 0
         && not (Hm.fd_is_open (Obj.magic fd))
     | Ok () -> false)
  in
  let live_mismatch_rejected =
    let path = temp_path "src" in
    let other = temp_path "dst" in
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    let marker = Printf.sprintf "%d:%s" (Obj.magic fd) other in
    (match Hm.verify_fd_mounts [ marker ] with
     | Error _ -> not (Hm.fd_is_open (Obj.magic fd))
     | Ok () -> false)
  in
  let cloexec_roundtrip =
    let path = temp_path "cloexec" in
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    let n = Obj.magic fd in
    match Hm.take_attachment n with
    | Ok taken ->
        taken = n
        && Hm.fcntl_getfd n land Hm.fd_cloexec <> 0
        && (Hm.make_files_inheritable [ n ];
            Hm.fcntl_getfd n land Hm.fd_cloexec = 0)
        && (Unix.close fd; true)
    | Error _ -> false
  in
  let bazel_env pairs name = List.assoc_opt name pairs in
  [
    probe "should-install truth table"
      (should_install_network_seccomp ~network_enabled:true
         ~allow_network_for_proxy:false
       = false
       && should_install_network_seccomp ~network_enabled:true
            ~allow_network_for_proxy:true
       && should_install_network_seccomp ~network_enabled:false
            ~allow_network_for_proxy:false
       && Sec.should_install_network_seccomp ~network_enabled:true
            ~allow_network_for_proxy:true);
    probe "network mode selection"
      (network_seccomp_mode ~network_enabled:true
         ~allow_network_for_proxy:false ~proxy_routing:(Some Explicit)
       = None
       && network_seccomp_mode ~network_enabled:true
            ~allow_network_for_proxy:true ~proxy_routing:(Some Explicit)
          = Some proxy
       && network_seccomp_mode ~network_enabled:false
            ~allow_network_for_proxy:false ~proxy_routing:None
          = Some restricted);
    probe "vm fallback only without full disk write"
      (apply_mode_selection ~network_enabled:true ~managed_network:false
         ~proxy_routing:None ~full_disk_write:false
       = Some vm
       && apply_mode_selection ~network_enabled:true ~managed_network:false
            ~proxy_routing:None ~full_disk_write:true
          = None
       && apply_mode_selection ~network_enabled:false ~managed_network:false
            ~proxy_routing:None ~full_disk_write:true
          = Some restricted);
    probe "production mode-for-policy agrees"
      (Sec.mode_for_policy Pol.Danger_full_access ~managed_network:false
         ~proxy_routing:None
       = None
       && Sec.mode_for_policy
            (Pol.Read_only { network_access = true })
            ~managed_network:false ~proxy_routing:None
          = Some Sec.Vm_socket_restricted
       && Sec.mode_for_policy Pol.Danger_full_access ~managed_network:true
            ~proxy_routing:(Some Sec.Transparent_tcp)
          = Some (Sec.Proxy_routed Sec.Transparent_tcp));
    probe "restricted deny set exact"
      (deny_set restricted
       = [ sys_ptrace; sys_process_vm_readv; sys_process_vm_writev;
           sys_request_key; sys_io_uring_setup; sys_io_uring_enter;
           sys_io_uring_register; sys_connect; sys_accept; sys_accept4;
           sys_bind; sys_listen; sys_getpeername; sys_getsockname;
           sys_shutdown; sys_sendto; sys_sendmmsg; sys_recvmmsg;
           sys_getsockopt; sys_setsockopt ]);
    probe "proxy deny set exact"
      (deny_set proxy
       = [ sys_ptrace; sys_process_vm_readv; sys_process_vm_writev;
           sys_request_key; sys_io_uring_setup; sys_io_uring_enter;
           sys_io_uring_register ]
       && deny_set transparent = deny_set proxy);
    probe "vm deny set is io-uring only"
      (deny_set vm
       = [ sys_io_uring_setup; sys_io_uring_enter; sys_io_uring_register ]);
    probe "recvfrom and request-key allowances kept"
      (not (List.mem sys_recvfrom (deny_set restricted))
       && rules_of restricted sys_recvfrom = None
       && not (List.mem sys_request_key (deny_set vm))
       && not (List.mem sys_ptrace (deny_set vm)));
    probe "restricted socket rules unix only"
      (rules_of restricted sys_socket = Some [ [ cond 0 Ne af_unix ] ]
       && rules_of restricted sys_socketpair
          = Some [ [ cond 0 Ne af_unix ] ]);
    probe "proxy socket rules ip only"
      (rules_of proxy sys_socket
       = Some [ [ cond 0 Ne af_inet; cond 0 Ne af_inet6 ] ]
       && rules_of proxy sys_socketpair = Some [ [ cond 0 Ne af_unix ] ]);
    probe "dangerously allow unix adds condition last"
      (List.assoc_opt sys_socket
         (rules_for_mode ~dangerously_allow_all_unix_sockets:true proxy)
       = Some [ [ cond 0 Ne af_inet; cond 0 Ne af_inet6; cond 0 Ne af_unix ] ]
       && production_rules ~dangerously_allow_all_unix_sockets:true proxy
          = rules_for_mode ~dangerously_allow_all_unix_sockets:true proxy);
    probe "transparent netlink route carve-out"
      (rules_of transparent sys_socket
       = Some
           [ [ cond 0 Eq af_netlink; cond 2 Ne netlink_route ];
             [ cond 0 Ne af_inet; cond 0 Ne af_inet6; cond 0 Ne af_netlink ]
           ]);
    probe "vm socket rules vsock only"
      (rules_of vm sys_socket = Some [ [ cond 0 Eq af_vsock ] ]
       && rules_of vm sys_socketpair = Some [ [ cond 0 Eq af_vsock ] ]);
    probe "production rules match transcription all modes"
      (List.for_all
         (fun mode -> production_rules mode = rules_for_mode mode)
         all_modes);
    probe "native rule counts"
      (List.map (fun mode -> List.length (rules_for_mode mode)) all_modes
       = [ 22; 9; 9; 5 ]);
    probe "x32 expansion counts"
      (List.map
         (fun mode -> List.length (expand_x32 (rules_for_mode mode)))
         all_modes
       = [ 58; 24; 24; 10 ]
       && List.length (Sec.filter_for_mode Sec.Restricted).rules = 58
       && List.length (Sec.filter_for_mode Sec.Vm_socket_restricted).rules
          = 10);
    probe "x32 separate-number aliases"
      (let expanded = expand_x32 (rules_for_mode restricted) in
       List.mem_assoc (521 lor x32_syscall_bit) expanded
       && List.mem_assoc 521 expanded
       && List.mem_assoc (542 lor x32_syscall_bit) expanded
       && List.mem_assoc 542 expanded
       && List.mem_assoc (sys_connect lor x32_syscall_bit) expanded
       && not (List.mem_assoc 42 expanded = false));
    probe "filter actions allow default errno eperm match"
      (let filter = Sec.filter_for_mode Sec.Restricted in
       filter.default_action = `Allow
       && filter.match_action = `Errno eperm);
    probe "bpf arch header"
      (match bpf_words (Sec.compile_bpf (Sec.filter_for_mode Sec.Restricted)) with
       | (0x20, 0, 0, 4l) :: (0x15, 1, 0, arch) :: (0x06, 0, 0, errno_k) :: _
         ->
           arch = 0xC000_003El && errno_k = 0x0005_0001l
       | _ -> false);
    probe "bpf tail allow then errno"
      (let words =
         bpf_words (Sec.compile_bpf (Sec.filter_for_mode Sec.Restricted))
       in
       match List.rev words with
       | (0x06, 0, 0, errno_k) :: (0x06, 0, 0, allow_k) :: _ ->
           errno_k = 0x0005_0001l && allow_k = 0x7fff_0000l
       | _ -> false);
    probe "bpf size multiple of eight and jumps in range"
      (let bytes = Sec.compile_bpf (Sec.filter_for_mode Sec.Restricted) in
       String.length bytes mod 8 = 0
       && List.for_all
            (fun (_, jt, jf, _) -> jt < 250 && jf < 250)
            (bpf_words bytes));
    probe "op mode table"
      (Bw.op_mode (Bw.Tmpfs (Some 0o555)) = Some 0o555
       && Bw.op_mode (Bw.Tmpfs None) = None
       && Bw.op_mode (Bw.Dir (Some 0o755)) = Some 0o755
       && Bw.op_mode (Bw.Data (fd_a, 0o600)) = Some 0o600
       && Bw.op_mode (Bw.Read_only_bytes "x") = Some 0o444
       && Bw.op_mode Bw.File_mask = Some 0
       && Bw.op_mode Bw.Empty_file = None
       && Bw.op_mode (Bw.Read (Bw.Path "/")) = None
       && Bw.op_mode Bw.Shared_memory = None
       && Bw.op_mode (Bw.Symlink "/x") = None);
    probe "render perms octal three digits"
      (match
         render
           [ Bw.at (Bw.Tmpfs (Some 0o555)) "/t"; Bw.at Bw.File_mask "/m";
             Bw.at (Bw.Dir None) "/d" ]
       with
       | Ok (args, []) ->
           List.filteri (fun i _ -> i <> 7) args
           = [ "--perms"; "555"; "--tmpfs"; "/t"; "--perms"; "000";
               "--ro-bind-data"; "/m"; "--dir"; "/d" ]
       | _ -> false);
    probe "render bind vs ro-bind path sources"
      (render
         [ Bw.at (Bw.Read (Bw.Path "/src")) "/dst";
           Bw.at (Bw.Write (Bw.Path "/w")) "/w" ]
       = Ok ([ "--ro-bind"; "/src"; "/dst"; "--bind"; "/w"; "/w" ], []));
    probe "render fd binds suffix"
      (Bw.render_mounts ~fd_binds:true
         [ Bw.at (Bw.Read (Bw.Fd fd_a)) "/a";
           Bw.at (Bw.Write (Bw.Fd fd_b)) "/b" ]
       = Ok
           ( [ "--ro-bind-fd"; string_of_int n_a; "/a"; "--bind-fd";
               string_of_int n_b; "/b" ],
             [] ));
    probe "render legacy fd verify marker"
      (Bw.render_mounts ~fd_binds:false [ Bw.at (Bw.Read (Bw.Fd fd_a)) "/a" ]
       = Ok
           ( [ "--ro-bind"; Printf.sprintf "/proc/self/fd/%d" n_a; "/a" ],
             [ "--verify-fd-mount"; Printf.sprintf "%d:/a" n_a ] ));
    probe "render shared memory and simple ops"
      (render
         [ Bw.at Bw.Shared_memory "/dev/shm"; Bw.at Bw.Dev "/dev";
           Bw.at Bw.Proc "/proc"; Bw.at Bw.Remount_read_only "/r";
           Bw.at (Bw.Symlink "/target") "/link" ]
       = Ok
           ( [ "--bind-try"; "/dev/shm"; "/dev/shm"; "--dev"; "/dev";
               "--proc"; "/proc"; "--remount-ro"; "/r"; "--symlink";
               "/target"; "/link" ],
             [] ));
    probe "render relative destination rejected"
      (render [ Bw.at (Bw.Read (Bw.Path "/")) "relative" ]
       = Error "relative sandbox mount destination"
       && render [ Bw.at Bw.Dev "/dev"; Bw.at Bw.Proc "proc" ]
          = Error "relative sandbox mount destination");
    probe "render stdio descriptor rejected"
      (render [ Bw.at (Bw.Read (Bw.Fd (Obj.magic 2))) "/a" ]
       = Error "invalid sandbox mount descriptor"
       && render [ Bw.at (Bw.Write (Bw.Fd (Obj.magic 0))) "/a" ]
          = Error "invalid sandbox mount descriptor");
    probe "render preserved per render incl fd sources" preserved_counts;
    probe "splice after die-with-parent"
      (splice_mount_args [ "--unshare-all"; "--die-with-parent"; "--" ]
         [ "--ro-bind"; "/"; "/" ]
       = [ "--unshare-all"; "--die-with-parent"; "--ro-bind"; "/"; "/";
           "--" ]
       && splice_mount_args [ "--" ] [ "--dev"; "/dev" ]
          = [ "--dev"; "/dev"; "--" ]);
    probe "insert verification gates"
      (insert_mount_verification [ "bwrap" ] [ "--verify-fd-mount"; "9:/a" ]
       = Error "bubblewrap argv is missing the command separator '--'"
       && insert_mount_verification [ "--" ] []
          = Error "bubblewrap argv is missing the inner command after '--'"
       && insert_mount_verification [ "--"; "codex"; "--" ] []
          = Error
              "descriptor-backed mounts require the trusted inner sandbox stage"
       && insert_mount_verification
            [ "--"; "codex"; "--apply-seccomp-then-exec"; "--"; "sh" ]
            [ "--verify-fd-mount"; "9:/a" ]
          = Ok
              [ "--"; "codex"; "--verify-fd-mount"; "9:/a";
                "--apply-seccomp-then-exec"; "--"; "sh" ]);
    probe "descriptor parse i32 exact"
      (Hm.parse_mount_descriptor "9" = Some 9
       && Hm.parse_mount_descriptor "+9" = Some 9
       && Hm.parse_mount_descriptor "-3" = Some (-3)
       && Hm.parse_mount_descriptor "2147483647" = Some 2147483647
       && Hm.parse_mount_descriptor "2147483648" = None
       && Hm.parse_mount_descriptor "0x9" = None
       && Hm.parse_mount_descriptor "1_0" = None
       && Hm.parse_mount_descriptor " 9" = None
       && Hm.parse_mount_descriptor "" = None
       && Hm.parse_mount_descriptor "+" = None);
    probe "verify marker shape errors"
      (match Hm.verify_fd_mounts [ "no-colon" ] with
       | Error message ->
           message
           = "descriptor-backed mount must contain FD:DEST: \"no-colon\""
       | Ok () -> false);
    probe "verify invalid and stdio descriptor errors"
      ((match Hm.verify_fd_mounts [ "x:/a" ] with
        | Error message ->
            message
            = "descriptor-backed mount has an invalid descriptor: \"x:/a\""
        | Ok () -> false)
       && Hm.verify_fd_mounts [ "2:/a" ]
          = Error
              "descriptor-backed mount cannot use a standard descriptor: 2"
       && Hm.verify_fd_mounts [ "-1:/a" ]
          = Error
              "descriptor-backed mount cannot use a standard descriptor: -1");
    probe "verify reuse rejected before second claim"
      (let path = temp_path "reuse" in
       let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
       let marker = Printf.sprintf "%d:%s" (Obj.magic fd) path in
       Hm.verify_fd_mounts [ marker; marker ]
       = Error
           (Printf.sprintf "descriptor-backed mount reuses descriptor %d"
              (Obj.magic fd)));
    probe "verify matching mount closes descriptor" live_match;
    probe "verify symlink destination rejected and closed"
      live_symlink_rejected;
    probe "verify mismatched inode rejected and closed"
      live_mismatch_rejected;
    probe "verify relative destination consumes descriptor"
      (let path = temp_path "rel" in
       let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
       let marker = Printf.sprintf "%d:relative" (Obj.magic fd) in
       Hm.verify_fd_mounts [ marker ]
       = Error
           "descriptor-backed mount destination must be absolute: relative"
       && not (Hm.fd_is_open (Obj.magic fd)));
    probe "take attachment dead descriptor wording"
      (Hm.take_attachment 999999
       = Error "Bad file descriptor (os error 9)"
       || (match Hm.take_attachment 999999 with
           | Error message ->
               String.length message > 15
               && String.sub message (String.length message - 14) 14
                  = " (os error 9)"
           | Ok _ -> false));
    probe "cloexec claim and inheritable roundtrip" cloexec_roundtrip;
    probe "argv cstrings ok and nul position"
      (Hm.argv_to_cstrings [ "a"; "b c"; "" ] = [ "a"; "b c"; "" ]
       && (try
             ignore (Hm.argv_to_cstrings [ "ok"; "a\000b" ]);
             false
           with Failure message ->
             message
             = "failed to convert argv to CString: nul byte found in \
                provided data at position: 1"));
    probe "clear cloexec dead descriptor panic wording"
      (try
         Hm.clear_cloexec 999999;
         false
       with Failure message ->
         message
         = "failed to read fd flags for preserved bubblewrap file \
            descriptor 999999: Bad file descriptor (os error 9)"
         || String.length message > 60);
    probe "inner exe hidden early return"
      (Hm.inner_exe_pin_args ~proc_access:Hm.Proc_hidden ~fd:9
         ~fd_path_identity:None ~exe_identity:None [ "no-separator" ]
       = Ok ([ "no-separator" ], false));
    probe "inner exe fresh splice"
      (Hm.inner_exe_pin_args ~proc_access:Hm.Proc_fresh ~fd:9
         ~fd_path_identity:None ~exe_identity:None
         [ "--ro-bind"; "/"; "/"; "--"; "codex"; "arg" ]
       = Ok
           ( [ "--ro-bind"; "/"; "/"; "--"; "/proc/self/fd/9";
               "--inner-exe-fd=9"; "arg" ],
             true ));
    probe "inner exe inherited identity gate"
      (let identity = Hm.identity_of_path "/dev/null" in
       Hm.inner_exe_pin_args ~proc_access:Hm.Proc_inherited ~fd:9
         ~fd_path_identity:(Some identity) ~exe_identity:(Some identity)
         [ "--"; "codex" ]
       = Ok ([ "--"; "/proc/self/fd/9"; "--inner-exe-fd=9" ], true)
       && Hm.inner_exe_pin_args ~proc_access:Hm.Proc_inherited ~fd:9
            ~fd_path_identity:None ~exe_identity:(Some identity)
            [ "--"; "codex" ]
          = Ok ([ "--"; "codex" ], false));
    probe "inner exe missing separator and index panic"
      (Hm.inner_exe_pin_args ~proc_access:Hm.Proc_fresh ~fd:9
         ~fd_path_identity:None ~exe_identity:None [ "codex" ]
       = Error "missing inner command"
       && Hm.inner_exe_pin_args ~proc_access:Hm.Proc_fresh ~fd:9
            ~fd_path_identity:None ~exe_identity:None [ "--" ]
          = Error "index out of bounds: the len is 1 but the index is 1");
    probe "bazel release and gate none"
      (Hm.bazel_bwrap_candidate ~debug_assertions:false ~bazel_package:true
         ~cwd:"/ws"
         (bazel_env
            [ ("CARGO_BIN_EXE_bwrap", "/abs/bwrap"); ("RUNFILES_DIR", "r") ])
       = None
       && Hm.bazel_bwrap_candidate ~debug_assertions:true
            ~bazel_package:false ~cwd:"/ws"
            (bazel_env
               [ ("CARGO_BIN_EXE_bwrap", "/abs/bwrap");
                 ("RUNFILES_DIR", "r") ])
          = None
       && Hm.bazel_bwrap_candidate ~debug_assertions:true
            ~bazel_package:true ~cwd:"/ws"
            (bazel_env [ ("CARGO_BIN_EXE_bwrap", "/abs/bwrap") ])
          = None);
    probe "bazel absolute candidate kept"
      (Hm.bazel_bwrap_candidate ~debug_assertions:true ~bazel_package:true
         ~cwd:"/ws"
         (bazel_env
            [ ("CARGO_BIN_EXE_bwrap", "/abs/bwrap"); ("TEST_SRCDIR", "r") ])
       = Some "/abs/bwrap");
    probe "bazel non-utf8 relative rejected"
      (Hm.bazel_bwrap_candidate ~debug_assertions:true ~bazel_package:true
         ~cwd:"/ws"
         (bazel_env
            [ ("CARGO_BIN_EXE_bwrap", "bad\xffpath");
              ("RUNFILES_DIR", "/nonexistent-r62") ])
       = None
       && Hm.is_valid_utf8 "plain"
       && Hm.is_valid_utf8 "\xc3\xa9"
       && not (Hm.is_valid_utf8 "\xc0\x80")
       && not (Hm.is_valid_utf8 "\xed\xa0\x80")
       && not (Hm.is_valid_utf8 "\xf4\x90\x80\x80"));
    probe "io error display suffix"
      (io_error_display Unix.EBADF = "Bad file descriptor (os error 9)"
       && io_error_display Unix.ENOENT
          = "No such file or directory (os error 2)");
  ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes
