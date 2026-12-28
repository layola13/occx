(* Linux helper boundary semantics, completeness deepening
   round 60 (sandbox line).

   Upstream: codex-rs/linux-sandbox/src/{seccomp,mounts,fd_mount,
   exec_util,wslg,bazel_bwrap,inner_exe,lib,main}.rs at 52baeae.
   Round 44 deepened the bundled/launcher constraint cluster;
   this round re-embodies the remaining linux-sandbox helper
   boundaries under upstream names and cross-checks the verified
   production bodies (Codex_seccomp rule table + BPF lowering,
   Codex_bwrap mount render, Codex_linux_helper_mounts fd/wslg/
   bazel/inner-exe, Codex_sandbox_policy path join) against an
   independent transcription, including a classic-BPF evaluator
   that executes the production compile_bpf bytes against
   synthetic seccomp_data.

   55 bodies: seccomp 14 (should_install_network_seccomp,
   network_seccomp_mode, apply_seccomp_to_current_thread mode
   selection incl. the VmSocketRestricted fallback,
   set_no_new_privs ordering, deny_syscall/add_syscall_rules x32
   expansion, the three mode rule tables, socket-family
   decision matrix, filter default/match actions, target-arch
   selection with the unimplemented panic, BPF arch gate, BPF
   nr dispatch, Dword argument conditions, x32 number coverage,
   recvfrom allowance), mounts 10 (Op::mode, Op::at, render_argv
   per-op argv, --perms formatting, fd-source bind-fd vs
   verify-marker forms, relative-destination and invalid-
   descriptor errors, preserved-files order, verify insertion,
   --die-with-parent splice, error short-circuit), fd_mount 7
   (marker split, descriptor parse, stdio rejection, claim-once
   reuse, take_attachment cloexec, absolute destination,
   dev+ino identity match + close), exec_util 4
   (argv_to_cstrings NUL panic, clear_cloexec decision,
   make_files_inheritable order, unchanged-flags no-op), wslg 6
   (mount_identity fields, ambiguous identity, is_duplicate_root
   stat arm, NotFound/NotADirectory arm, mountinfo fallback arm,
   ensure_supported_path wording), bazel_bwrap 6 (release gate,
   BAZEL_PACKAGE gate, runfiles env presence, absolute candidate,
   resolve_runfile root order, manifest lookup), inner_exe 4
   (Hidden never pins, Fresh pins, Inherited identity gate,
   missing-separator / index panic), lib+main 4 (digest exit
   code 8, run_main Linux delegation, non-Linux panic, module
   surface).

   Host effects (prctl/seccomp install, memfd, fcntl, stat,
   canonicalize, execv) enter as injected fields/callbacks or
   are cross-checked through production pure projections; no
   filter is installed by this module.  platform_verified =
   false: plan-only 0, but the full platform argv stays
   unverified in this VM, never fake-green.
   ococ overlap registered only: no ococ seccomp/mount/fd-mount
   code to reuse. *)

let platform_verified = false

let deepened_count = 55

(* ---- shared path shapes (Rust Path parent/join/components) ---- *)

let is_absolute path = String.length path > 0 && path.[0] = '/'

let path_join root name =
  if is_absolute name then name
  else if root = "" then name
  else if root.[String.length root - 1] = '/' then root ^ name
  else root ^ "/" ^ name

let path_parent path =
  if path = "" || path = "/" then None
  else
    match String.rindex_opt path '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* ================= seccomp.rs ================= *)

type proxy_routing = Explicit | Transparent_tcp

type network_seccomp_mode =
  | Restricted
  | Proxy_routed of proxy_routing
  | Vm_socket_restricted

(* Managed-network sessions remain fail-closed even for policies
   that would normally grant full network access (for example,
   DangerFullAccess). *)
let should_install_network_seccomp ~network_enabled
    ~allow_network_for_proxy =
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

(* apply_seccomp_to_current_thread: VM sockets can reach host
   services outside the filesystem sandbox; in WSL2 they also
   allow Windows process launch through an alias of the interop
   socket, even when /run/WSL is masked.  Keep ordinary network
   access while denying that host bridge. *)
let apply_seccomp_mode_selection ~network_enabled ~managed_network
    ~proxy_routing ~has_full_disk_write_access =
  match
    network_seccomp_mode ~network_enabled
      ~allow_network_for_proxy:managed_network ~proxy_routing
  with
  | Some _ as mode -> mode
  | None ->
      if has_full_disk_write_access then None
      else Some Vm_socket_restricted

(* Seccomp requires no_new_privs; setting it also disables setuid
   privilege elevation.  Order is fixed: prctl first, filter
   second, and neither when no mode applies. *)
let apply_seccomp_steps mode =
  match mode with
  | None -> []
  | Some _ -> [ "set_no_new_privs"; "install_network_seccomp_filter" ]

let set_no_new_privs_result prctl_result =
  if prctl_result = 0 then Ok () else Error "last_os_error"

(* libc constants and x86_64 syscall numbers. *)
let af_unix = 1
let af_inet = 2
let af_inet6 = 10
let af_netlink = 16
let af_vsock = 40
let netlink_route = 0
let eperm = 1
let sys_socket = 41
let sys_connect = 42
let sys_accept = 43
let sys_sendto = 44
let sys_recvfrom = 45
let sys_bind = 49
let sys_listen = 50
let sys_getsockname = 51
let sys_getpeername = 52
let sys_socketpair = 53
let sys_setsockopt = 54
let sys_getsockopt = 55
let sys_shutdown = 48
let sys_ptrace = 101
let sys_recvmmsg = 299
let sys_sendmmsg = 307
let sys_process_vm_readv = 310
let sys_process_vm_writev = 311
let sys_request_key = 249
let sys_accept4 = 288
let sys_io_uring_setup = 425
let sys_io_uring_enter = 426
let sys_io_uring_register = 427
let x32_syscall_bit = 0x4000_0000

type cmp_op = Eq | Ne

type condition = { arg_index : int; op : cmp_op; value : int }

type rule = condition list

let cond arg_index op value = { arg_index; op; value }

(* add_syscall_rules: x32 shares AUDIT_ARCH_X86_64, so the
   architecture check alone does not enforce these restrictions
   for x32 callers.  Separate x32 numbers exist for seven calls;
   before Linux 5.4 both the unflagged x32 number and the flagged
   native number could also reach them, so all three spellings
   are inserted. *)
let x32_separate_number = function
  | n when n = sys_ptrace -> Some 521
  | n when n = sys_recvmmsg -> Some 537
  | n when n = sys_sendmmsg -> Some 538
  | n when n = sys_process_vm_readv -> Some 539
  | n when n = sys_process_vm_writev -> Some 540
  | n when n = sys_setsockopt -> Some 541
  | n when n = sys_getsockopt -> Some 542
  | _ -> None

let add_syscall_rule_numbers nr =
  [ nr lor x32_syscall_bit ]
  @ (match x32_separate_number nr with
     | Some x -> [ x lor x32_syscall_bit; x ]
     | None -> [])
  @ [ nr ]

(* install_network_seccomp_filter_on_current_thread rule map,
   native numbers; empty rule list per syscall in the BTreeMap
   value means one unconditional rule here. *)
let seccomp_rules_for_mode ?(dangerously_allow_all_unix_sockets = false)
    mode =
  let acc = ref [] in
  let deny nr = acc := !acc @ [ (nr, [ [] ]) ] in
  let add nr rules = acc := !acc @ [ (nr, rules) ] in
  if mode <> Vm_socket_restricted then begin
    deny sys_ptrace;
    deny sys_process_vm_readv;
    deny sys_process_vm_writev;
    (* request_key can invoke host helpers that perform network
       requests outside the sandbox's network namespace and proxy
       policy. *)
    deny sys_request_key
  end;
  (* io_uring can create AF_VSOCK sockets without a socket()
     syscall, so keep it unavailable in every mode with
     socket-family restrictions. *)
  deny sys_io_uring_setup;
  deny sys_io_uring_enter;
  deny sys_io_uring_register;
  (match mode with
   | Restricted ->
       deny sys_connect;
       deny sys_accept;
       deny sys_accept4;
       deny sys_bind;
       deny sys_listen;
       deny sys_getpeername;
       deny sys_getsockname;
       deny sys_shutdown;
       deny sys_sendto;
       deny sys_sendmmsg;
       (* NOTE: allowing recvfrom allows some tools like
          `cargo clippy` to run with their socketpair + child
          processes for sub-proc management. *)
       deny sys_recvmmsg;
       deny sys_getsockopt;
       deny sys_setsockopt;
       let unix_only = [ cond 0 Ne af_unix ] in
       add sys_socket [ unix_only ];
       add sys_socketpair [ unix_only ]
   | Proxy_routed routing ->
       (* IP sockets in the isolated namespace reach the local
          TCP bridge; standalone Unix sockets require an
          explicit managed-policy grant; transparent TCP also
          permits route enumeration in its private namespace. *)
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

(* SeccompFilter::new(rules, Allow, Errno(EPERM), arch): the
   default action allows, a matched rule returns EPERM. *)
type seccomp_action = Allow | Errno of int

let seccomp_filter_actions = (Allow, Errno eperm)

let seccomp_target_arch = function
  | "x86_64" -> Ok "x86_64"
  | "aarch64" -> Ok "aarch64"
  | _ -> Error "unsupported architecture for seccomp filter"

let condition_holds args c =
  let actual = args.(c.arg_index) land 0xffffffff in
  match c.op with Eq -> actual = c.value | Ne -> actual <> c.value

(* Decision over the expanded (x32-inclusive) rule map. *)
let seccomp_decision ?dangerously_allow_all_unix_sockets mode ~nr ~args
    =
  let rules = seccomp_rules_for_mode ?dangerously_allow_all_unix_sockets mode in
  let expanded =
    List.concat_map
      (fun (native, rs) ->
        List.map (fun n -> (n, rs)) (add_syscall_rule_numbers native))
      rules
  in
  match List.assoc_opt nr expanded with
  | None -> Allow
  | Some rs ->
      if
        List.exists
          (fun rule -> List.for_all (condition_holds args) rule)
          rs
      then Errno eperm
      else Allow

(* Classic-BPF evaluator for the production compile_bpf bytes:
   seccomp_data nr @0, arch @4, args[i] low dword @16+8i. *)
let audit_arch_x86_64 = 0xC000_003E

let bpf_evaluate program ~arch ~nr ~args =
  let word offset =
    if offset = 0 then nr
    else if offset = 4 then arch
    else if offset >= 16 && (offset - 16) mod 8 = 0 then
      args.((offset - 16) / 8) land 0xffffffff
    else 0
  in
  let insn pc =
    let o = pc * 8 in
    let code =
      Char.code program.[o] lor (Char.code program.[o + 1] lsl 8)
    in
    let jt = Char.code program.[o + 2] in
    let jf = Char.code program.[o + 3] in
    let k =
      Char.code program.[o + 4]
      lor (Char.code program.[o + 5] lsl 8)
      lor (Char.code program.[o + 6] lsl 16)
      lor (Char.code program.[o + 7] lsl 24)
    in
    (code, jt, jf, k)
  in
  let rec run pc acc steps =
    if steps <= 0 then Error "bpf step bound"
    else
      let code, jt, jf, k = insn pc in
      match code with
      | 0x20 -> run (pc + 1) (word k) (steps - 1) (* LD_W_ABS *)
      | 0x15 ->
          run (pc + 1 + if acc = k then jt else jf) acc (steps - 1)
      | 0x05 -> run (pc + 1 + k) acc (steps - 1) (* JA *)
      | 0x06 -> Ok k (* RET_K *)
      | _ -> Error (Printf.sprintf "unknown bpf code %d" code)
  in
  run 0 0 10000

let seccomp_ret_allow = 0x7fff_0000
let seccomp_ret_errno_eperm = 0x0005_0000 lor eperm

(* ================= mounts.rs ================= *)

(* Ordered Linux mount operations.  Sources stay open through
   planning and verification; only the launcher renders
   descriptor numbers into argv. *)
type mount_source = Path_source of string | Fd_source of int

type mount_op =
  | Read of mount_source
  | Write of mount_source
  | Shared_memory
  | File_mask
  | Empty_file
  | Read_only_bytes of string
  | Data of int * int
  | Tmpfs of int option
  | Dir of int option
  | Remount_read_only
  | Symlink of string
  | Dev
  | Proc

type mount = { dest : string; op : mount_op }

let op_mode = function
  | Tmpfs mode | Dir mode -> mode
  | Data (_, mode) -> Some mode
  | Read_only_bytes _ -> Some 0o444
  | File_mask -> Some 0
  | _ -> None

let op_at op dest = { dest; op }

(* render_argv plan: argv fragments, verify markers and the
   preserved descriptor numbers in render order.  Backing files
   for ReadOnlyBytes/Data/FileMask/EmptyFile are represented by
   their descriptor placeholder [data_fd]; the host opens the
   memfd ("codex-overlay", rewound) or /dev/null at render time,
   after the supervisors fork. *)
type render_plan = {
  mount_args : string list;
  verify_args : string list;
  preserved : int list;
}

let render_mounts_plan ~fd_binds ~data_fd mounts =
  let rec go args verify preserved = function
    | [] ->
        Ok
          { mount_args = List.concat (List.rev args);
            verify_args = List.concat (List.rev verify);
            preserved = List.rev preserved }
    | { dest; op } :: rest ->
        if not (is_absolute dest) then
          Error "relative sandbox mount destination"
        else
          let perms =
            match op_mode op with
            | Some mode -> [ "--perms"; Printf.sprintf "%03o" mode ]
            | None -> []
          in
          let fragment =
            match op with
            | Read source | Write source ->
                let writable =
                  match op with Write _ -> true | _ -> false
                in
                let flag = if writable then "--bind" else "--ro-bind" in
                (match source with
                 | Path_source path -> Ok ([ flag; path ], [], preserved)
                 | Fd_source fd ->
                     if fd <= 2 then
                       Error "invalid sandbox mount descriptor"
                     else if fd_binds then
                       Ok
                         ( [ flag ^ "-fd"; string_of_int fd ],
                           [],
                           fd :: preserved )
                     else
                       Ok
                         ( [ flag; Printf.sprintf "/proc/self/fd/%d" fd ],
                           [ "--verify-fd-mount";
                             Printf.sprintf "%d:%s" fd dest ],
                           fd :: preserved ))
            | Shared_memory -> Ok ([ "--bind-try"; "/dev/shm" ], [], preserved)
            | Read_only_bytes _ | Data _ | File_mask | Empty_file ->
                let fd =
                  match op with Data (fd, _) -> fd | _ -> data_fd
                in
                Ok
                  ( [ "--ro-bind-data"; string_of_int fd ],
                    [],
                    fd :: preserved )
            | Tmpfs _ -> Ok ([ "--tmpfs" ], [], preserved)
            | Dir _ -> Ok ([ "--dir" ], [], preserved)
            | Remount_read_only -> Ok ([ "--remount-ro" ], [], preserved)
            | Symlink link -> Ok ([ "--symlink"; link ], [], preserved)
            | Dev -> Ok ([ "--dev" ], [], preserved)
            | Proc -> Ok ([ "--proc" ], [], preserved)
          in
          (match fragment with
           | Error _ as e -> e
           | Ok (frag, verify_frag, preserved) ->
               go ((perms @ frag @ [ dest ]) :: args)
                 (verify_frag :: verify) preserved rest)
  in
  go [] [] [] mounts

(* Render only after credential and resolver overlays are in
   place: mount args splice in right after --die-with-parent
   (or at the front when the prefix is absent), and verification
   flags are inserted into the trusted inner stage. *)
let render_argv_splice base_args mount_args =
  let rec find i = function
    | [] -> None
    | "--die-with-parent" :: _ -> Some i
    | _ :: rest -> find (i + 1) rest
  in
  let pos =
    match find 0 base_args with Some i -> i + 1 | None -> 0
  in
  List.filteri (fun i _ -> i < pos) base_args
  @ mount_args
  @ List.filteri (fun i _ -> i >= pos) base_args

(* ================= fd_mount.rs ================= *)

(* Authenticate descriptor-backed mounts before sandboxed code
   can inherit them. *)
let parse_fd_mount_marker marker =
  match String.index_opt marker ':' with
  | None ->
      Error
        (Printf.sprintf
           "descriptor-backed mount must contain FD:DEST: %S" marker)
  | Some i ->
      let descriptor_text = String.sub marker 0 i in
      let destination =
        String.sub marker (i + 1) (String.length marker - i - 1)
      in
      (match
         Codex_linux_helper_mounts.parse_mount_descriptor
           descriptor_text
       with
       | None ->
           Error
             (Printf.sprintf
                "descriptor-backed mount has an invalid descriptor: %S"
                marker)
       | Some descriptor -> Ok (descriptor, destination))

(* take_attachment: the launcher transfers each distinct
   descriptor exactly once across bubblewrap, so first confirm
   it is live before assuming ownership, then set CLOEXEC. *)
let take_attachment_decision ~flags =
  match flags with
  | None -> Error "last_os_error"
  | Some flags -> Ok (flags lor 1 (* FD_CLOEXEC *))

type fd_mount_host = {
  take : int -> (unit, string) result;
  identity : string -> (int * int, string) result;
  descriptor_identity : int -> (int * int, string) result;
  close : int -> unit;
}

(* verify_fd_mounts sequence: split, parse, stdio rejection,
   claim-once, take, absolute destination, dev+ino match, close
   immediately (a writable host directory descriptor must not
   reach bridge workers or the sandboxed command). *)
let verify_fd_mounts_with host mounts =
  let claimed = ref [] in
  let rec go = function
    | [] -> Ok ()
    | marker :: rest -> (
        match parse_fd_mount_marker marker with
        | Error _ as e -> e
        | Ok (descriptor, destination) ->
            if descriptor <= 2 then
              Error
                (Printf.sprintf
                   "descriptor-backed mount cannot use a standard descriptor: %d"
                   descriptor)
            else if List.mem descriptor !claimed then
              Error
                (Printf.sprintf
                   "descriptor-backed mount reuses descriptor %d"
                   descriptor)
            else begin
              claimed := descriptor :: !claimed;
              match host.take descriptor with
              | Error _ as e -> e
              | Ok () ->
                  let result =
                    if not (is_absolute destination) then
                      Error
                        (Printf.sprintf
                           "descriptor-backed mount destination must be absolute: %s"
                           destination)
                    else
                      match
                        ( host.descriptor_identity descriptor,
                          host.identity destination )
                      with
                      | Error _ as e, _ -> e
                      | _, (Error _ as e) -> e
                      | Ok a, Ok b ->
                          if a <> b then
                            Error
                              (Printf.sprintf
                                 "descriptor-backed mount does not match its destination: %s"
                                 destination)
                          else Ok ()
                  in
                  host.close descriptor;
                  match result with
                  | Error _ as e -> e
                  | Ok () -> go rest
            end)
  in
  go mounts

(* ================= exec_util.rs ================= *)

let argv_to_cstrings argv =
  let rec go = function
    | [] -> Ok argv
    | arg :: rest ->
        if String.contains arg '\000' then
          Error
            (Printf.sprintf
               "failed to convert argv to CString: nul byte found in provided data at position: %d"
               (String.index arg '\000'))
        else go rest
  in
  go argv

(* clear_cloexec: read flags, no-op when already clear, else
   write back with FD_CLOEXEC removed; both failures panic with
   the descriptor named. *)
let clear_cloexec_decision ~fd ~flags ~set_result =
  match flags with
  | None ->
      Error
        (Printf.sprintf
           "failed to read fd flags for preserved bubblewrap file descriptor %d: %s"
           fd "last_os_error")
  | Some flags ->
      let cleared = flags land lnot 1 in
      if cleared = flags then Ok `Unchanged
      else
        match set_result with
        | Ok () -> Ok (`Set cleared)
        | Error e ->
            Error
              (Printf.sprintf
                 "failed to clear CLOEXEC for preserved bubblewrap file descriptor %d: %s"
                 fd e)

let make_files_inheritable_order fds = fds

(* ================= wslg.rs ================= *)

(* Identify WSLg's duplicate root without relying on filtered
   environment variables or kernel branding.  An unrelated
   directory at the same path is left untouched. *)
let wslg_distro_root = "/mnt/wslg/distro"

let mount_identity mountinfo path =
  let identities =
    String.split_on_char '\n' mountinfo
    |> List.filter_map (fun line ->
           let fields =
             line
             |> String.map (fun c ->
                    match c with
                    | '\t' | '\r' | '\x0c' -> ' '
                    | c -> c)
             |> String.split_on_char ' '
             |> List.filter (fun s -> s <> "")
           in
           match fields with
           | _id :: _parent :: device :: root :: mountpoint :: _
             when mountpoint = path ->
               Some (device, root)
           | _ -> None)
  in
  match identities with
  | [] -> Ok None
  | first :: rest ->
      if List.exists (fun other -> other <> first) rest then
        Error "mount identity is ambiguous"
      else Ok (Some first)

type wslg_stat =
  | Stat_ok of { is_dir : bool; dev : int; ino : int }
  | Stat_not_found
  | Stat_not_a_directory
  | Stat_other_error

(* is_duplicate_root decision tree: symlink_metadata first
   (a symlink to / is not itself the duplicate root), missing
   paths are not duplicates, and any other stat failure falls
   back to mountinfo identity rather than guessing. *)
let is_duplicate_root_decision ~stat ~root_identity ~mountinfo ~path =
  match stat with
  | Stat_ok { is_dir; dev; ino } ->
      let root_dev, root_ino = root_identity in
      Ok (is_dir && dev = root_dev && ino = root_ino)
  | Stat_not_found | Stat_not_a_directory -> Ok false
  | Stat_other_error -> (
      (* Mount metadata remains readable when an ancestor is not
         searchable.  If neither observation is available, fail
         rather than guess that an inaccessible duplicate can
         safely remain in the sandbox. *)
      match mount_identity mountinfo "/" with
      | Error _ as e -> e
      | Ok None -> Error "root mount identity is unavailable"
      | Ok (Some root) -> (
          match mount_identity mountinfo path with
          | Error _ as e -> e
          | Ok identity -> Ok (identity = Some root)))

(* ensure_supported_path: explicit alias paths are rejected
   before building the restricted filesystem; a canonicalized
   path under the alias is rejected too. *)
let ensure_supported_path_decision ~path ~canonical =
  let under_alias p =
    p = wslg_distro_root
    || (String.length p > String.length wslg_distro_root
        && String.sub p 0 (String.length wslg_distro_root + 1)
           = wslg_distro_root ^ "/")
  in
  if under_alias path || (match canonical with
       | Some resolved -> under_alias resolved
       | None -> false)
  then
    Error
      (Printf.sprintf
         "restricted sandboxes do not support paths under %s: %s; use the corresponding path under the primary filesystem root instead"
         wslg_distro_root path)
  else Ok ()

(* ================= bazel_bwrap.rs ================= *)

let bazel_bwrap_env_var = "CARGO_BIN_EXE_bwrap"

let bazel_runfiles_env_present env =
  env "RUNFILES_DIR" <> None
  || env "TEST_SRCDIR" <> None
  || env "RUNFILES_MANIFEST_FILE" <> None

(* resolve_runfile: workspace-prefixed logical path second,
   RUNFILES_DIR before TEST_SRCDIR, manifest last; the first
   existing candidate wins and manifest values join onto cwd. *)
let bazel_resolve_runfile ~logical_path ~cwd ~env ~exists
    ~read_manifest =
  let logical_paths =
    match env "TEST_WORKSPACE" with
    | Some workspace when workspace <> "" ->
        [ logical_path; workspace ^ "/" ^ logical_path ]
    | _ -> [ logical_path ]
  in
  let from_roots =
    List.fold_left
      (fun found root_env ->
        match (found, env root_env) with
        | Some _, _ -> found
        | None, None -> None
        | None, Some root ->
            let root = path_join cwd root in
            List.find_map
              (fun logical ->
                let candidate = path_join root logical in
                if exists candidate then Some candidate else None)
              logical_paths)
      None [ "RUNFILES_DIR"; "TEST_SRCDIR" ]
  in
  match from_roots with
  | Some _ as found -> found
  | None -> (
      match env "RUNFILES_MANIFEST_FILE" with
      | None -> None
      | Some manifest -> (
          match read_manifest (path_join cwd manifest) with
          | None -> None
          | Some text ->
              text |> String.split_on_char '\n'
              |> List.map (fun line ->
                     let n = String.length line in
                     if n > 0 && line.[n - 1] = '\r' then
                       String.sub line 0 (n - 1)
                     else line)
              |> List.find_map (fun line ->
                     match String.index_opt line ' ' with
                     | None -> None
                     | Some i ->
                         let key = String.sub line 0 i in
                         let value =
                           String.sub line (i + 1)
                             (String.length line - i - 1)
                         in
                         if List.mem key logical_paths then
                           Some (path_join cwd value)
                         else None)))

(* candidate: debug builds only, BAZEL_PACKAGE compile-time
   gate, runfiles env required, absolute env value used as-is. *)
let bazel_bwrap_candidate ~debug_assertions ~bazel_package ~cwd ~env
    ~exists ~read_manifest =
  if
    (not debug_assertions) || not bazel_package
    || not (bazel_runfiles_env_present env)
  then None
  else
    match env bazel_bwrap_env_var with
    | None -> None
    | Some raw ->
        if is_absolute raw then Some raw
        else
          bazel_resolve_runfile ~logical_path:raw ~cwd ~env ~exists
            ~read_manifest

(* ================= inner_exe.rs ================= *)

type proc_access = Proc_fresh | Proc_inherited | Proc_hidden

(* pin_if_visible: use the running executable if its fd will be
   reachable inside the mounts.  Hidden returns before opening
   anything; a bind carries host submounts and masks along with
   procfs, so Inherited requires the fd path to resolve to the
   same dev+ino. *)
let pin_if_visible_decision ~proc_access ~fd ~fd_identity ~exe_identity
    args =
  match proc_access with
  | Proc_hidden -> Ok (args, false)
  | Proc_fresh | Proc_inherited -> (
      let rec find_separator i = function
        | [] -> None
        | "--" :: _ -> Some i
        | _ :: rest -> find_separator (i + 1) rest
      in
      match find_separator 0 args with
      | None -> Error "missing inner command"
      | Some separator ->
          let use_fd =
            match proc_access with
            | Proc_fresh -> true
            | Proc_hidden -> false
            | Proc_inherited -> (
                match (fd_identity, exe_identity) with
                | Some a, Some b -> a = b
                | _ -> false)
          in
          if not use_fd then Ok (args, false)
          else if separator + 1 >= List.length args then
            Error
              (Printf.sprintf
                 "index out of bounds: the len is %d but the index is %d"
                 (List.length args) (separator + 1))
          else
            let fd_path = Printf.sprintf "/proc/self/fd/%d" fd in
            let flag = Printf.sprintf "--inner-exe-fd=%d" fd in
            let args =
              List.mapi
                (fun i arg -> if i = separator + 1 then fd_path else arg)
                args
            in
            let rec insert i = function
              | [] -> [ flag ]
              | x :: rest ->
                  if i = separator + 2 then flag :: x :: rest
                  else x :: insert (i + 1) rest
            in
            Ok (insert 0 args, true))

(* ================= lib.rs / main.rs ================= *)

(* Exit status returned when bundled bubblewrap fails digest
   verification. *)
let bundled_bwrap_digest_verification_failure_exit_code = 8

let linux_sandbox_modules =
  [ "bazel_bwrap"; "bundled_bwrap"; "bwrap"; "credential_file";
    "credential_file_env"; "daemon_mounts"; "exec_util"; "fd_mount";
    "helper_mounts"; "inner_exe"; "launcher"; "linux_run_main";
    "managed_tcp"; "managed_tcp_dns"; "mounts"; "proxy_lifecycle";
    "proxy_routing"; "seccomp"; "tcp_namespace"; "tcp_net_setup";
    "wslg" ]

let linux_sandbox_public_surface =
  [ "find_bundled_bwrap_for_exe"; "prepare_bundled_bwrap";
    "expand_unreadable_globs"; "HelperMounts"; "VerifiedMounts";
    "BUNDLED_BWRAP_DIGEST_VERIFICATION_FAILURE_EXIT_CODE";
    "run_main" ]

let run_main_decision ~target_os =
  if target_os = "linux" then Ok "linux_run_main::run_main"
  else Error "codex-linux-sandbox is only supported on Linux"

(* main.rs: cwd, env and command args are preserved in the
   ultimate execv; the caller ensures those values are correct. *)
let main_decision = "codex_linux_sandbox::run_main"

(* ================= negative / constraint probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

module Sec = Codex_seccomp
module Bw = Codex_bwrap
module Hm = Codex_linux_helper_mounts
module Pol = Codex_sandbox_policy

let production_mode = function
  | Restricted -> Sec.Restricted
  | Proxy_routed Explicit -> Sec.Proxy_routed Sec.Explicit
  | Proxy_routed Transparent_tcp -> Sec.Proxy_routed Sec.Transparent_tcp
  | Vm_socket_restricted -> Sec.Vm_socket_restricted

(* Production rule table agrees with the transcription, native
   numbers and condition shapes alike. *)
let production_rules_agree ?dangerously_allow_all_unix_sockets mode =
  let mine =
    seccomp_rules_for_mode ?dangerously_allow_all_unix_sockets mode
  in
  let theirs =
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
  in
  mine = theirs

(* Execute the production BPF bytes against synthetic
   seccomp_data and compare with the decision transcription. *)
let bpf_agrees ?dangerously_allow_all_unix_sockets mode ~nr ~args =
  let program =
    Sec.compile_bpf
      (Sec.filter_for_mode ?dangerously_allow_all_unix_sockets
         (production_mode mode))
  in
  match bpf_evaluate program ~arch:audit_arch_x86_64 ~nr ~args with
  | Error _ -> false
  | Ok ret ->
      let expected =
        match
          seccomp_decision ?dangerously_allow_all_unix_sockets mode ~nr
            ~args
        with
        | Allow -> seccomp_ret_allow
        | Errno _ -> seccomp_ret_errno_eperm
      in
      ret = expected

let args6 a0 a2 = [| a0; 0; a2; 0; 0; 0 |]

let negative_probes =
  [ probe "managed network fail-closed under full network policy"
      (should_install_network_seccomp ~network_enabled:true
         ~allow_network_for_proxy:true
       && Sec.should_install_network_seccomp ~network_enabled:true
            ~allow_network_for_proxy:true);
    probe "full network without managed skips seccomp"
      (not
         (should_install_network_seccomp ~network_enabled:true
            ~allow_network_for_proxy:false));
    probe "restricted network always installs"
      (should_install_network_seccomp ~network_enabled:false
         ~allow_network_for_proxy:false);
    probe "vm socket fallback only when filesystem restricted"
      (apply_seccomp_mode_selection ~network_enabled:true
         ~managed_network:false ~proxy_routing:None
         ~has_full_disk_write_access:false
       = Some Vm_socket_restricted
       && apply_seccomp_mode_selection ~network_enabled:true
            ~managed_network:false ~proxy_routing:None
            ~has_full_disk_write_access:true
          = None);
    probe "proxy routing wins over restricted"
      (network_seccomp_mode ~network_enabled:false
         ~allow_network_for_proxy:true
         ~proxy_routing:(Some Transparent_tcp)
       = Some (Proxy_routed Transparent_tcp));
    probe "no_new_privs before filter, neither without mode"
      (apply_seccomp_steps None = []
       && apply_seccomp_steps (Some Restricted)
          = [ "set_no_new_privs"; "install_network_seccomp_filter" ]);
    probe "unsupported arch panics wording"
      (seccomp_target_arch "riscv64"
       = Error "unsupported architecture for seccomp filter"
       && seccomp_target_arch "aarch64" = Ok "aarch64");
    probe "production restricted rules agree"
      (production_rules_agree Restricted);
    probe "production explicit proxy rules agree"
      (production_rules_agree (Proxy_routed Explicit));
    probe "production transparent rules agree"
      (production_rules_agree (Proxy_routed Transparent_tcp));
    probe "production vm socket rules agree"
      (production_rules_agree Vm_socket_restricted);
    probe "production unix-grant rules agree"
      (production_rules_agree ~dangerously_allow_all_unix_sockets:true
         (Proxy_routed Explicit));
    probe "restricted denies connect ptrace request_key io_uring"
      (List.for_all
         (fun nr ->
           seccomp_decision Restricted ~nr ~args:(args6 0 0)
           = Errno eperm)
         [ sys_connect; sys_ptrace; sys_request_key;
           sys_io_uring_setup; sys_io_uring_enter;
           sys_io_uring_register ]);
    probe "restricted allows recvfrom and unix socket"
      (seccomp_decision Restricted ~nr:sys_recvfrom ~args:(args6 0 0)
       = Allow
       && seccomp_decision Restricted ~nr:sys_socket
            ~args:(args6 af_unix 0)
          = Allow
       && seccomp_decision Restricted ~nr:sys_socket
            ~args:(args6 af_inet 0)
          = Errno eperm);
    probe "vm socket mode denies vsock only"
      (seccomp_decision Vm_socket_restricted ~nr:sys_socket
         ~args:(args6 af_vsock 0)
       = Errno eperm
       && seccomp_decision Vm_socket_restricted ~nr:sys_socket
            ~args:(args6 af_inet 0)
          = Allow
       && seccomp_decision Vm_socket_restricted ~nr:sys_request_key
            ~args:(args6 0 0)
          = Allow
       && seccomp_decision Vm_socket_restricted
            ~nr:sys_io_uring_setup ~args:(args6 0 0)
          = Errno eperm);
    probe "explicit proxy denies unix without grant, allows with"
      (seccomp_decision (Proxy_routed Explicit) ~nr:sys_socket
         ~args:(args6 af_unix 0)
       = Errno eperm
       && seccomp_decision ~dangerously_allow_all_unix_sockets:true
            (Proxy_routed Explicit) ~nr:sys_socket
            ~args:(args6 af_unix 0)
          = Allow
       && seccomp_decision (Proxy_routed Explicit) ~nr:sys_socket
            ~args:(args6 af_vsock 0)
          = Errno eperm);
    probe "transparent netlink route only"
      (seccomp_decision (Proxy_routed Transparent_tcp) ~nr:sys_socket
         ~args:(args6 af_netlink netlink_route)
       = Allow
       && seccomp_decision (Proxy_routed Transparent_tcp)
            ~nr:sys_socket ~args:(args6 af_netlink 1)
          = Errno eperm
       && seccomp_decision (Proxy_routed Explicit) ~nr:sys_socket
            ~args:(args6 af_netlink netlink_route)
          = Errno eperm);
    probe "socketpair non-unix denied in proxy modes"
      (seccomp_decision (Proxy_routed Transparent_tcp)
         ~nr:sys_socketpair ~args:(args6 af_inet 0)
       = Errno eperm
       && seccomp_decision (Proxy_routed Transparent_tcp)
            ~nr:sys_socketpair ~args:(args6 af_unix 0)
          = Allow);
    probe "x32 spellings denied"
      (seccomp_decision Restricted
         ~nr:(sys_ptrace lor x32_syscall_bit) ~args:(args6 0 0)
       = Errno eperm
       && seccomp_decision Restricted ~nr:521 ~args:(args6 0 0)
          = Errno eperm
       && seccomp_decision Restricted
            ~nr:(521 lor x32_syscall_bit) ~args:(args6 0 0)
          = Errno eperm
       && seccomp_decision Restricted
            ~nr:(sys_connect lor x32_syscall_bit) ~args:(args6 0 0)
          = Errno eperm);
    probe "bpf restricted connect denied unix allowed"
      (bpf_agrees Restricted ~nr:sys_connect ~args:(args6 0 0)
       && bpf_agrees Restricted ~nr:sys_socket ~args:(args6 af_unix 0)
       && bpf_agrees Restricted ~nr:sys_socket ~args:(args6 af_inet6 0)
       && bpf_agrees Restricted ~nr:sys_recvfrom ~args:(args6 0 0));
    probe "bpf vm socket and transparent netlink"
      (bpf_agrees Vm_socket_restricted ~nr:sys_socket
         ~args:(args6 af_vsock 0)
       && bpf_agrees Vm_socket_restricted ~nr:sys_socket
            ~args:(args6 af_inet 0)
       && bpf_agrees (Proxy_routed Transparent_tcp) ~nr:sys_socket
            ~args:(args6 af_netlink 1)
       && bpf_agrees (Proxy_routed Transparent_tcp) ~nr:sys_socket
            ~args:(args6 af_netlink 0));
    probe "bpf x32 and unknown syscall"
      (bpf_agrees Restricted ~nr:521 ~args:(args6 0 0)
       && bpf_agrees Restricted ~nr:999 ~args:(args6 0 0));
    probe "bpf arch mismatch returns errno"
      (let program =
         Sec.compile_bpf (Sec.filter_for_mode Sec.Restricted)
       in
       bpf_evaluate program ~arch:0xC000_00B7 ~nr:sys_recvfrom
         ~args:(args6 0 0)
       = Ok seccomp_ret_errno_eperm);
    probe "mount op modes"
      (op_mode (Tmpfs (Some 0o755)) = Some 0o755
       && op_mode (Dir None) = None
       && op_mode (Data (9, 0o600)) = Some 0o600
       && op_mode (Read_only_bytes "x") = Some 0o444
       && op_mode File_mask = Some 0
       && op_mode Empty_file = None
       && op_mode Shared_memory = None
       && Bw.op_mode (Bw.Tmpfs (Some 0o755)) = Some 0o755
       && Bw.op_mode Bw.File_mask = Some 0);
    probe "render plan per-op argv and splice"
      (match
         render_mounts_plan ~fd_binds:true ~data_fd:9
           [ op_at (Read (Path_source "/usr")) "/usr";
             op_at (Write (Fd_source 7)) "/w";
             op_at Shared_memory "/dev/shm";
             op_at (Tmpfs (Some 0o555)) "/t";
             op_at Remount_read_only "/t";
             op_at (Symlink "/usr/bin") "/bin";
             op_at Dev "/dev"; op_at Proc "/proc" ]
       with
       | Ok plan ->
           plan.mount_args
           = [ "--ro-bind"; "/usr"; "/usr"; "--bind-fd"; "7"; "/w";
               "--bind-try"; "/dev/shm"; "/dev/shm"; "--perms"; "555";
               "--tmpfs"; "/t"; "--remount-ro"; "/t"; "--symlink";
               "/usr/bin"; "/bin"; "--dev"; "/dev"; "--proc"; "/proc" ]
           && plan.preserved = [ 7 ]
           && render_argv_splice
                [ "--new-session"; "--die-with-parent"; "--unshare-user" ]
                plan.mount_args
              = [ "--new-session"; "--die-with-parent" ]
                @ plan.mount_args @ [ "--unshare-user" ]
       | Error _ -> false);
    probe "render legacy fd form collects verify marker"
      (match
         render_mounts_plan ~fd_binds:false ~data_fd:9
           [ op_at (Read (Fd_source 7)) "/w" ]
       with
       | Ok plan ->
           plan.mount_args = [ "--ro-bind"; "/proc/self/fd/7"; "/w" ]
           && plan.verify_args = [ "--verify-fd-mount"; "7:/w" ]
       | Error _ -> false);
    probe "render relative dest and stdio fd rejected"
      (render_mounts_plan ~fd_binds:true ~data_fd:9
         [ op_at (Tmpfs None) "relative" ]
       = Error "relative sandbox mount destination"
       && render_mounts_plan ~fd_binds:true ~data_fd:9
            [ op_at (Read (Fd_source 2)) "/w" ]
          = Error "invalid sandbox mount descriptor"
       && (match
             Bw.render_mounts ~fd_binds:true
               [ Bw.at (Bw.Tmpfs None) "relative" ]
           with
           | Error e -> e = "relative sandbox mount destination"
           | Ok _ -> false));
    probe "production render agrees on path mounts"
      (match
         Bw.render_mounts ~fd_binds:true
           [ Bw.at (Bw.Read (Bw.Path "/usr")) "/usr";
             Bw.at (Bw.Tmpfs (Some 0o555)) "/t";
             Bw.at Bw.Remount_read_only "/t" ]
       with
       | Ok (args, verify) ->
           args
           = [ "--ro-bind"; "/usr"; "/usr"; "--perms"; "555";
               "--tmpfs"; "/t"; "--remount-ro"; "/t" ]
           && verify = []
       | Error _ -> false);
    probe "fd mount marker parse strictness"
      (parse_fd_mount_marker "7:/w" = Ok (7, "/w")
       && parse_fd_mount_marker "+7:/w" = Ok (7, "/w")
       && (match parse_fd_mount_marker "0x7:/w" with
           | Error e -> contains e "invalid descriptor"
           | Ok _ -> false)
       && (match parse_fd_mount_marker "7_0:/w" with
           | Error e -> contains e "invalid descriptor"
           | Ok _ -> false)
       && (match parse_fd_mount_marker "9999999999:/w" with
           | Error e -> contains e "invalid descriptor"
           | Ok _ -> false)
       && (match parse_fd_mount_marker "7" with
           | Error e -> contains e "must contain FD:DEST"
           | Ok _ -> false));
    probe "production verify rejects stdio and bad descriptor"
      ((match Hm.verify_fd_mounts [ "2:/tmp" ] with
        | Error e -> contains e "standard descriptor: 2"
        | Ok () -> false)
       && (match Hm.verify_fd_mounts [ "0x7:/tmp" ] with
           | Error e -> contains e "invalid descriptor"
           | Ok () -> false)
       && (match Hm.verify_fd_mounts [ "+2:/tmp" ] with
           | Error e -> contains e "standard descriptor: 2"
           | Ok () -> false));
    probe "verify sequence claim reuse and identity"
      (let closed = ref [] in
       let host =
         { take = (fun _ -> Ok ());
           identity = (fun _ -> Ok (1, 2));
           descriptor_identity = (fun _ -> Ok (1, 2));
           close = (fun fd -> closed := fd :: !closed) }
       in
       verify_fd_mounts_with host [ "7:/a"; "8:/b" ] = Ok ()
       && !closed = [ 8; 7 ]
       && (match verify_fd_mounts_with host [ "7:/a"; "7:/b" ] with
           | Error e -> contains e "reuses descriptor 7"
           | Ok () -> false)
       && (match
             verify_fd_mounts_with
               { host with descriptor_identity = (fun _ -> Ok (9, 9)) }
               [ "7:/a" ]
           with
           | Error e -> contains e "does not match its destination"
           | Ok () -> false)
       && (match verify_fd_mounts_with host [ "7:relative" ] with
           | Error e -> contains e "must be absolute"
           | Ok () -> false));
    probe "take attachment sets cloexec"
      (take_attachment_decision ~flags:(Some 0) = Ok 1
       && take_attachment_decision ~flags:None
          = Error "last_os_error");
    probe "argv cstrings nul panic position"
      ((match argv_to_cstrings [ "ok"; "a\000b" ] with
        | Error e -> contains e "position: 1"
        | Ok _ -> false)
       && argv_to_cstrings [ "ok" ] = Ok [ "ok" ]
       && (try
             ignore (Hm.argv_to_cstrings [ "a\000b" ]);
             false
           with Failure e -> contains e "position: 1"));
    probe "clear cloexec decision arms"
      (clear_cloexec_decision ~fd:7 ~flags:(Some 0) ~set_result:(Ok ())
       = Ok `Unchanged
       && clear_cloexec_decision ~fd:7 ~flags:(Some 1)
            ~set_result:(Ok ())
          = Ok (`Set 0)
       && (match
             clear_cloexec_decision ~fd:7 ~flags:None
               ~set_result:(Ok ())
           with
           | Error e -> contains e "failed to read fd flags"
           | Ok _ -> false));
    probe "mount identity fields and ambiguity"
      (let info =
         "1 0 8:1 / / rw - ext4 /dev/sda rw\n\
          2 1 8:1 / /mnt/wslg/distro rw - ext4 /dev/sda rw\n"
       in
       mount_identity info "/" = Ok (Some ("8:1", "/"))
       && mount_identity info "/mnt/wslg/distro"
          = Ok (Some ("8:1", "/"))
       && mount_identity info "/absent" = Ok None
       && Hm.mount_identity info "/" = Ok (Some ("8:1", "/"))
       && mount_identity
            (info ^ "3 1 8:2 /other / rw - ext4 /dev/sdb rw\n") "/"
          = Error "mount identity is ambiguous");
    probe "mount identity tab separated fields"
      (Hm.mount_identity "1\t0\t8:1\t/\t/\trw\n" "/"
       = Ok (Some ("8:1", "/")));
    probe "duplicate root decision arms"
      (is_duplicate_root_decision
         ~stat:(Stat_ok { is_dir = true; dev = 8; ino = 2 })
         ~root_identity:(8, 2) ~mountinfo:"" ~path:wslg_distro_root
       = Ok true
       && is_duplicate_root_decision
            ~stat:(Stat_ok { is_dir = false; dev = 8; ino = 2 })
            ~root_identity:(8, 2) ~mountinfo:"" ~path:wslg_distro_root
          = Ok false
       && is_duplicate_root_decision ~stat:Stat_not_found
            ~root_identity:(8, 2) ~mountinfo:"" ~path:wslg_distro_root
          = Ok false
       && is_duplicate_root_decision ~stat:Stat_other_error
            ~root_identity:(8, 2)
            ~mountinfo:
              "1 0 8:1 / / rw\n2 1 8:1 / /mnt/wslg/distro rw\n"
            ~path:wslg_distro_root
          = Ok true
       && is_duplicate_root_decision ~stat:Stat_other_error
            ~root_identity:(8, 2) ~mountinfo:"" ~path:wslg_distro_root
          = Error "root mount identity is unavailable");
    probe "ensure supported path alias and canonical arm"
      ((match
          ensure_supported_path_decision
            ~path:"/mnt/wslg/distro/home/u" ~canonical:None
        with
        | Error e -> contains e "restricted sandboxes do not support"
        | Ok () -> false)
       && ensure_supported_path_decision ~path:"/mnt/wslg/distro2"
            ~canonical:None
          = Ok ()
       && (match
             ensure_supported_path_decision ~path:"/home/u/link"
               ~canonical:(Some "/mnt/wslg/distro/home/u")
           with
           | Error _ -> true
           | Ok () -> false)
       && (match Hm.wslg_ensure_supported_path "/mnt/wslg/distro/x" with
           | Error e -> contains e "restricted sandboxes do not support"
           | Ok () -> false));
    probe "bazel candidate gates"
      (let env = function
         | "RUNFILES_DIR" -> Some "/rf"
         | "CARGO_BIN_EXE_bwrap" -> Some "/abs/bwrap"
         | _ -> None
       in
       bazel_bwrap_candidate ~debug_assertions:false
         ~bazel_package:true ~cwd:"/w" ~env ~exists:(fun _ -> true)
         ~read_manifest:(fun _ -> None)
       = None
       && bazel_bwrap_candidate ~debug_assertions:true
            ~bazel_package:false ~cwd:"/w" ~env
            ~exists:(fun _ -> true) ~read_manifest:(fun _ -> None)
          = None
       && bazel_bwrap_candidate ~debug_assertions:true
            ~bazel_package:true ~cwd:"/w" ~env
            ~exists:(fun _ -> true) ~read_manifest:(fun _ -> None)
          = Some "/abs/bwrap");
    probe "bazel resolve root order and manifest crlf"
      (let env = function
         | "TEST_WORKSPACE" -> Some "ws"
         | "RUNFILES_DIR" -> Some "rf"
         | "RUNFILES_MANIFEST_FILE" -> Some "manifest"
         | _ -> None
       in
       bazel_resolve_runfile ~logical_path:"bwrap" ~cwd:"/w" ~env
         ~exists:(fun p -> p = "/w/rf/ws/bwrap")
         ~read_manifest:(fun _ -> None)
       = Some "/w/rf/ws/bwrap"
       && bazel_resolve_runfile ~logical_path:"bwrap" ~cwd:"/w" ~env
            ~exists:(fun _ -> false)
            ~read_manifest:(fun _ -> Some "ws/bwrap /opt/bwrap\r\n")
          = Some "/opt/bwrap");
    probe "inner exe pin arms"
      (pin_if_visible_decision ~proc_access:Proc_hidden ~fd:7
         ~fd_identity:None ~exe_identity:None [ "--"; "cmd" ]
       = Ok ([ "--"; "cmd" ], false)
       && pin_if_visible_decision ~proc_access:Proc_fresh ~fd:7
            ~fd_identity:None ~exe_identity:None
            [ "bwrap"; "--"; "cmd"; "arg" ]
          = Ok
              ( [ "bwrap"; "--"; "/proc/self/fd/7";
                  "--inner-exe-fd=7"; "arg" ],
                true )
       && pin_if_visible_decision ~proc_access:Proc_inherited ~fd:7
            ~fd_identity:(Some (1, 2)) ~exe_identity:(Some (1, 3))
            [ "--"; "cmd" ]
          = Ok ([ "--"; "cmd" ], false)
       && pin_if_visible_decision ~proc_access:Proc_fresh ~fd:7
            ~fd_identity:None ~exe_identity:None [ "bwrap" ]
          = Error "missing inner command"
       && (match
             pin_if_visible_decision ~proc_access:Proc_fresh ~fd:7
               ~fd_identity:None ~exe_identity:None [ "--" ]
           with
           | Error e -> contains e "index out of bounds"
           | Ok _ -> false));
    probe "production inner exe pin agrees"
      (match
         Hm.inner_exe_pin_args ~proc_access:Hm.Proc_fresh ~fd:7
           ~fd_path_identity:None ~exe_identity:None
           [ "bwrap"; "--"; "cmd" ]
       with
       | Ok (args, true) ->
           args
           = [ "bwrap"; "--"; "/proc/self/fd/7"; "--inner-exe-fd=7" ]
       | _ -> false);
    probe "path join rust semantics production"
      (Pol.join "" "bwrap" = "bwrap"
       && Pol.join "/w" "/abs" = "/abs"
       && Pol.join "/" "bwrap" = "/bwrap"
       && Pol.join "/w/" "bwrap" = "/w/bwrap"
       && path_join "" "bwrap" = "bwrap");
    probe "legacy candidates bare and root exe production"
      (Hm.legacy_bundled_candidates "codex" None
       = [ "codex-resources/bwrap"; "bwrap" ]
       && Hm.legacy_bundled_candidates "/codex" None
          = [ "/codex-resources/bwrap"; "/bwrap" ]
       && Hm.legacy_bundled_candidates "a/codex" (Some "/bazel/bwrap")
          = [ "a/codex-resources/bwrap"; "codex-resources/bwrap";
              "a/bwrap"; "/bazel/bwrap" ]);
    probe "compare path component order production"
      (Bw.compare_path "/a/b" "/a-b" < 0
       && Bw.compare_path "../x" "-x" < 0
       && Bw.compare_path "./a" "a" < 0
       && Bw.compare_path "/a" "a" < 0
       && Bw.compare_path "/a/./b" "/a/b" = 0);
    probe "parse sha256 strict hex production"
      ((match
          Hm.parse_sha256_hex (String.make 63 'a' ^ "_")
        with
        | Error e -> contains e "invalid hex byte at offset 62"
        | Ok _ -> false)
       && (match Hm.parse_sha256_hex (String.make 64 'A') with
           | Ok _ -> true
           | Error _ -> false));
    probe "lib surface and exit code"
      (bundled_bwrap_digest_verification_failure_exit_code = 8
       && List.length linux_sandbox_modules = 21
       && run_main_decision ~target_os:"linux"
          = Ok "linux_run_main::run_main"
       && run_main_decision ~target_os:"macos"
          = Error "codex-linux-sandbox is only supported on Linux"
       && main_decision = "codex_linux_sandbox::run_main");
    probe "insert mount verification trusted stage production"
      ((match
          Hm.insert_mount_verification
            [ "bwrap"; "--"; "cmd"; "--verify-fd-mount"; "7:/w" ]
            [ "--verify-fd-mount"; "7:/w" ]
        with
        | Error e -> contains e "trusted inner sandbox stage"
        | Ok _ -> false)
       && (match
             Hm.insert_mount_verification
               [ "bwrap"; "--"; "cmd"; "--apply-seccomp-then-exec" ]
               [ "--verify-fd-mount"; "7:/w" ]
           with
           | Ok args ->
               args
               = [ "bwrap"; "--"; "cmd"; "--verify-fd-mount"; "7:/w";
                   "--apply-seccomp-then-exec" ]
           | Error _ -> false));
  ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes
