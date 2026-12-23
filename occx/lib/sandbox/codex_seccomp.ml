(* Seccomp policy as pure data.

   Upstream: codex-rs/linux-sandbox/src/seccomp.rs
   (apply_seccomp_to_current_thread, NetworkSeccompMode,
   install_network_seccomp_filter_on_current_thread rule table,
   set_no_new_privs). Baseline: openai/codex HEAD 52baeae.
   Decision 8-5: seccomp via C stubs.

   The rule table is transcribed exactly: default action Allow,
   matched rules return EPERM. Syscall numbers are Linux x86_64
   (libc SYS_xx on the target); the x32 compat numbers/flag from
   upstream add_syscall_rules are included.

   STUB(codex-rs/linux-sandbox/src/seccomp.rs): actually installing
   the filter (seccompiler BPF program + apply_filter) and
   prctl(PR_SET_NO_NEW_PRIVS) need C stubs; [apply] returns an error
   until they land. *)

open Codex_sandbox_policy

type proxy_routing = Explicit | Transparent_tcp

type network_seccomp_mode =
  | Restricted
  | Proxy_routed of proxy_routing
  | Vm_socket_restricted

(* should_install_network_seccomp: managed-network sessions remain
   fail-closed even for policies that would normally grant full
   network access (for example, DangerFullAccess). *)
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

(* apply_seccomp_to_current_thread mode selection: VM sockets can
   reach host services outside the filesystem sandbox, so a
   filesystem-restricted policy still gets VmSocketRestricted when no
   network mode applies. *)
let mode_for_policy policy ~managed_network ~proxy_routing =
  match
    network_seccomp_mode
      ~network_enabled:(has_full_network_access policy)
      ~allow_network_for_proxy:managed_network ~proxy_routing
  with
  | Some _ as mode -> mode
  | None ->
      if has_full_disk_write_access policy then None
      else Some Vm_socket_restricted

(* ---- rule table ---- *)

(* SeccompCmpOp / condition on one syscall argument (Dword). *)
type cmp_op = Eq | Ne

type condition = { arg_index : int; op : cmp_op; value : int64 }

(* A rule is a conjunction of conditions; [] = unconditional match. *)
type rule = condition list

type syscall_rules = { nr : int; name : string; rules : rule list }

(* libc constants (Linux). *)
let af_unix = 1
let af_inet = 2
let af_inet6 = 10
let af_netlink = 16
let af_vsock = 40
let netlink_route = 0
let eperm = 1

(* x86_64 syscall numbers (libc SYS_xx). *)
let sys_socket = 41
let sys_connect = 42
let sys_accept = 43
let sys_sendto = 44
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

(* Separate x32 syscall numbers for restricted calls (seccomp.rs). *)
let x32_nr = function
  | n when n = sys_ptrace -> Some 521
  | n when n = sys_recvmmsg -> Some 537
  | n when n = sys_sendmmsg -> Some 538
  | n when n = sys_process_vm_readv -> Some 539
  | n when n = sys_process_vm_writev -> Some 540
  | n when n = sys_setsockopt -> Some 541
  | n when n = sys_getsockopt -> Some 542
  | _ -> None

let cond arg_index op value =
  { arg_index; op; value = Int64.of_int value }

(* install_network_seccomp_filter_on_current_thread rule map,
   native numbers only; [expand_x32] adds the compat entries. *)
let rules_for_mode ?(dangerously_allow_all_unix_sockets = false) mode =
  let acc = ref [] in
  let deny nr name = acc := !acc @ [ { nr; name; rules = [ [] ] } ] in
  let add nr name rules = acc := !acc @ [ { nr; name; rules } ] in
  if mode <> Vm_socket_restricted then begin
    deny sys_ptrace "ptrace";
    deny sys_process_vm_readv "process_vm_readv";
    deny sys_process_vm_writev "process_vm_writev";
    (* request_key can invoke host helpers that perform network
       requests outside the sandbox's network namespace and proxy
       policy. *)
    deny sys_request_key "request_key"
  end;
  (* io_uring can create AF_VSOCK sockets without a socket() syscall,
     so keep it unavailable in every mode with socket-family
     restrictions. *)
  deny sys_io_uring_setup "io_uring_setup";
  deny sys_io_uring_enter "io_uring_enter";
  deny sys_io_uring_register "io_uring_register";
  (match mode with
   | Restricted ->
       deny sys_connect "connect";
       deny sys_accept "accept";
       deny sys_accept4 "accept4";
       deny sys_bind "bind";
       deny sys_listen "listen";
       deny sys_getpeername "getpeername";
       deny sys_getsockname "getsockname";
       deny sys_shutdown "shutdown";
       deny sys_sendto "sendto";
       deny sys_sendmmsg "sendmmsg";
       (* NOTE: allowing recvfrom allows some tools like
          `cargo clippy` to run with their socketpair + child
          processes for sub-proc management. *)
       deny sys_recvmmsg "recvmmsg";
       deny sys_getsockopt "getsockopt";
       deny sys_setsockopt "setsockopt";
       (* For `socket` we allow AF_UNIX (arg0 == AF_UNIX) and deny
          everything else. *)
       let unix_only_rule = [ cond 0 Ne af_unix ] in
       add sys_socket "socket" [ unix_only_rule ];
       add sys_socketpair "socketpair" [ unix_only_rule ]
   | Proxy_routed routing ->
       (* In proxy-routed mode we allow IP sockets in the isolated
          namespace (used to reach the local TCP bridge). Standalone
          Unix sockets require an explicit managed-policy grant.
          Transparent TCP also permits route enumeration in its
          private network namespace. *)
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
       let deny_non_unix_socketpair = [ cond 0 Ne af_unix ] in
       add sys_socket "socket" !socket_rules;
       add sys_socketpair "socketpair" [ deny_non_unix_socketpair ]
   | Vm_socket_restricted ->
       let deny_vsock = [ cond 0 Eq af_vsock ] in
       add sys_socket "socket" [ deny_vsock ];
       add sys_socketpair "socketpair" [ deny_vsock ]);
  !acc

(* add_syscall_rules x32 expansion: x32 shares AUDIT_ARCH_X86_64, so
   the architecture check alone does not enforce these restrictions
   for x32 callers. *)
let expand_x32 entries =
  List.concat_map
    (fun e ->
      [ { e with nr = e.nr lor x32_syscall_bit } ]
      @ (match x32_nr e.nr with
         | Some x ->
             [ { e with nr = x lor x32_syscall_bit }; { e with nr = x } ]
         | None -> [])
      @ [ e ])
    entries

(* SeccompFilter::new(rules, Allow, Errno(EPERM), arch). *)
type filter = {
  default_action : [ `Allow ];
  match_action : [ `Errno of int ];
  rules : syscall_rules list;
}

let filter_for_mode ?dangerously_allow_all_unix_sockets mode =
  { default_action = `Allow;
    match_action = `Errno eperm;
    rules =
      expand_x32 (rules_for_mode ?dangerously_allow_all_unix_sockets mode) }

(* STUB(codex-rs/linux-sandbox/src/seccomp.rs): set_no_new_privs
   (prctl PR_SET_NO_NEW_PRIVS, 1) + apply_filter need C stubs
   (decision 8-5). Seccomp requires no_new_privs; setting it also
   disables setuid privilege elevation. *)
let apply _filter =
  Error
    "STUB: seccomp filter installation requires C stubs \
     (linux-sandbox/src/seccomp.rs)"
