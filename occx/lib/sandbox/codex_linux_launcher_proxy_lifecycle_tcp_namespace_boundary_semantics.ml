(* Linux launcher / exec-util / proxy-lifecycle / tcp-namespace /
   tcp-net-setup boundary semantics, completeness deepening
   round 85 (sandbox line).

   Upstream: linux-sandbox/src/exec_util.rs, launcher.rs,
   proxy_lifecycle.rs, tcp_namespace.rs, tcp_net_setup.rs and
   lib.rs/main.rs at 52baeae.  Earlier rounds transcribed these
   into Codex_linux_helper_mounts, Codex_bwrap,
   Codex_linux_managed_proxy_routing, Codex_managed_tcp_stack
   and Codex_linux_sandbox; this round re-embodies the boundary
   algebra under upstream names, cross-checking the production
   copies.  No namespace is created, no descriptor is inherited
   and no bubblewrap is exec'ed here.  platform_verified =
   false.

   52 bodies: exec_util 6, launcher 14, proxy_lifecycle 14,
   tcp_namespace 8, tcp_net_setup 8, lib/main 2.

   Production fail-open deviations fixed this round:
   (1) tcp_receive_validate checked all three descriptors before
   claiming any; upstream interleaves check and CLOEXEC claim
   per descriptor, so on a later duplicate/stdio rejection the
   earlier descriptors are already claimed and cannot leak into
   a workload exec.  (2) resolver_mount_decision never applied
   the non-UTF-8 resolver-target refusal, so a non-UTF-8
   canonical target reached mount rendering.  (3)
   detach_bridge_stdio was reduced to its success shape: a
   /dev/null open failure raised instead of running the
   upstream fallback ladder that still redirects bridge output
   away from the inherited stdio.  (4)
   system_bwrap_launcher_of_capabilities kept the program
   spelling as given; upstream AbsolutePathBuf::from_absolute_
   path absolutizes and lexically normalizes it, so a relative
   or dot-dot spelling cannot resolve against a later cwd at
   exec time.  (5) The clear_cloexec C stub always issued
   F_SETFD; upstream returns early when FD_CLOEXEC is already
   clear, and linux_sandbox make_files_inheritable bypassed
   the panic-wording transcription.  (6) listener_info
   swallowed getsockopt/getsockname failures into default
   fields, reporting the InvalidData wording where upstream
   propagates the OS error.

   Upstream allowances kept exactly, never tightened: a system
   bwrap without --argv0 or without fd binds is still selected
   (legacy translation), capability flags may appear on stderr
   alone and as substrings of longer words, --unshare-pid after
   the separator does not insert --as-pid-1, verification flags
   splice after the inner command name only when the trusted
   stage flag precedes the next separator, an already-clear
   FD_CLOEXEC is a no-op, a descriptor already above stdio is
   returned unmoved, uid 0 keeps exactly CAP_SETFCAP, the
   resolver readable check accepts platform-default roots, and
   dispatch without the setup argument is a silent no-op.
   Registered subset: unshare/ioctl/capset effects, SCM_RIGHTS
   transport, --help process capture, OnceLock caching and
   exec itself enter as host inputs.  ococ overlap registered
   only: ococ has no bubblewrap launcher selection, listener
   handoff or transparent-TCP namespace code. *)

let platform_verified = false

module Hm = Codex_linux_helper_mounts
module R = Codex_linux_managed_proxy_routing
module B = Codex_bwrap

let contains = B.contains

(* ---- exec_util.rs (6 bodies) ---- *)

(* argv_to_cstrings: capacity is argv length, order preserved,
   any interior NUL panics with the CString wording naming the
   first NUL position in that entry. *)
let argv_to_cstrings_decision argv =
  let rec go = function
    | [] -> Ok argv
    | arg :: rest ->
        if String.contains arg '\000' then
          Error
            (Printf.sprintf
               "failed to convert argv to CString: nul byte found in \
                provided data at position: %d"
               (String.index arg '\000'))
        else go rest
  in
  go argv

let fd_cloexec = 1

(* clear_cloexec: read flags (panic wording on failure), return
   early when already clear, else F_SETFD flags & ~FD_CLOEXEC
   (panic wording on failure).  Only FD_CLOEXEC is touched. *)
type clear_cloexec_action =
  | Clear_noop
  | Clear_set of int
  | Clear_panic of string

let clear_cloexec_decision ~fd ~flags ~set_error =
  match flags with
  | Error error ->
      Clear_panic
        (Printf.sprintf
           "failed to read fd flags for preserved bubblewrap file \
            descriptor %d: %s"
           fd error)
  | Ok flags ->
      let cleared = flags land lnot fd_cloexec in
      if cleared = flags then Clear_noop
      else
        match set_error with
        | Some error ->
            Clear_panic
              (Printf.sprintf
                 "failed to clear CLOEXEC for preserved bubblewrap \
                  file descriptor %d: %s"
                 fd error)
        | None -> Clear_set cleared

(* make_files_inheritable: every preserved file, in order. *)
let make_files_inheritable_decision fds = fds

(* ---- launcher.rs (14 bodies) ---- *)

type launcher_kind =
  | System_kind of bool (* supports_fd_binds *)
  | Bundled_kind
  | Sealed_kind
  | Unavailable_kind

(* exec_bwrap native_fd_binds: false only for a system launcher
   without fd binds; bundled/sealed/unavailable render native. *)
let native_fd_binds_decision = function
  | System_kind supports_fd_binds -> supports_fd_binds
  | Bundled_kind | Sealed_kind | Unavailable_kind -> true

(* exec_bwrap: --as-pid-1 inserted at index 1 iff --unshare-pid
   appears before the first separator. *)
let insert_as_pid_1_decision argv =
  let rec before_separator = function
    | [] | "--" :: _ -> false
    | "--unshare-pid" :: _ -> true
    | _ :: rest -> before_separator rest
  in
  if before_separator argv then
    match argv with
    | [] -> argv
    | program :: rest -> program :: "--as-pid-1" :: rest
  else argv

(* insert_mount_verification: first separator, inner command
   present, trusted stage flag before the next separator, then
   splice verification args right after the inner command. *)
let insert_mount_verification_decision argv verification_args =
  Hm.insert_mount_verification argv verification_args

type fd_mount_support = Allow_legacy | Require_native

type initialize_outcome =
  | Init_system
  | Init_sealed
  | Init_bundled
  | Init_unavailable
  | Init_panic of string
  | Init_exit_digest_mismatch (* eprintln + exit 8, never panic *)

(* initialize_bwrap_launcher selection order: usable system
   candidate (fd binds or legacy allowed), require_system
   panic, sealed bundle (digest rejection exits 8, plain
   absence panics), bundled, require_native panic, unavailable.
   The returned candidate is Some only for System. *)
let initialize_decision ~system_supports_fd_binds ~require_system
    ~bundled_present ~require_sealed_bundle ~bundled_bwrap_rejected
    ~fd_mounts ~bundled_launcher_present =
  match system_supports_fd_binds with
  | Some supports_fd_binds
    when supports_fd_binds || fd_mounts = Allow_legacy ->
      Init_system
  | _ ->
      if require_system then
        Init_panic
          "transparent TCP requires a supported distro bubblewrap on \
           PATH"
      else if require_sealed_bundle then
        if bundled_present then Init_sealed
        else if bundled_bwrap_rejected then Init_exit_digest_mismatch
        else
          Init_panic
            "no supported system bubblewrap and no verified sealed \
             copy of bundled bubblewrap"
      else if bundled_launcher_present then Init_bundled
      else if fd_mounts = Require_native then
        Init_panic
          "credential projection requires bubblewrap with native \
           descriptor mounts"
      else Init_unavailable

let initialize_returns_candidate = function
  | Init_system -> true
  | Init_sealed | Init_bundled | Init_unavailable | Init_panic _
  | Init_exit_digest_mismatch ->
      false

(* preferred_bwrap_launcher before initialization panics. *)
let preferred_uninitialized_panic =
  "bubblewrap launcher must be initialized with the command's \
   permissions"

(* exec_bwrap Unavailable arm panic wording. *)
let unavailable_panic =
  "bubblewrap is unavailable: no system bwrap was found on PATH and \
   no bundled codex-resources/bwrap binary was found next to the \
   Codex executable"

(* system_bwrap_capabilities: --help capture failure is None;
   --as-pid-1 must appear on stdout or stderr; argv0/perms are
   substring checks on either stream; fd binds need both
   --bind-fd and --ro-bind-fd (each on either stream). *)
type capabilities = {
  supports_argv0 : bool;
  supports_perms : bool;
  supports_fd_binds : bool;
}

let capabilities_decision ~stdout ~stderr =
  let has flag = contains stdout flag || contains stderr flag in
  if not (has "--as-pid-1") then None
  else
    Some
      { supports_argv0 = has "--argv0";
        supports_perms = has "--perms";
        supports_fd_binds = has "--bind-fd" && has "--ro-bind-fd" }

(* system_bwrap_launcher_for_path_with_probe: is_file gate
   first, probe None or perms false rejects, program spelling
   absolutized/normalized (AbsolutePathBuf), argv0 and fd-bind
   support carried through even when false. *)
let normalize_program_decision ~cwd program =
  let expanded =
    if program = "~" then
      match Sys.getenv_opt "HOME" with
      | Some home -> home
      | None -> program
    else if
      String.length program > 1
      && program.[0] = '~' && program.[1] = '/'
    then
      match Sys.getenv_opt "HOME" with
      | Some home ->
          let rest =
            String.sub program 2 (String.length program - 2)
          in
          let rec trim s =
            if String.length s > 0 && s.[0] = '/' then
              trim (String.sub s 1 (String.length s - 1))
            else s
          in
          home ^ "/" ^ trim rest
      | None -> program
    else program
  in
  let absolute =
    if String.length expanded > 0 && expanded.[0] = '/' then expanded
    else cwd ^ "/" ^ expanded
  in
  let parts = String.split_on_char '/' absolute in
  let rec go acc = function
    | [] -> List.rev acc
    | ("" | ".") :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with
        | [] -> go [] rest
        | _ :: acc' -> go acc' rest)
    | part :: rest -> go (part :: acc) rest
  in
  "/" ^ String.concat "/" (go [] parts)

let system_launcher_decision ~is_file ~cwd ~program capabilities =
  if not is_file then None
  else
    match capabilities with
    | Some { supports_argv0; supports_perms = true; supports_fd_binds }
      ->
        Some
          ( normalize_program_decision ~cwd program,
            supports_argv0,
            supports_fd_binds )
    | _ -> None

(* preferred_bwrap_supports_argv0: system carries its probed
   value; bundled/sealed/unavailable report true. *)
let supports_argv0_decision ~system_supports_argv0 = function
  | System_kind _ -> system_supports_argv0
  | Bundled_kind | Sealed_kind | Unavailable_kind -> true

(* exec_system_bwrap: NUL in program path panics with the
   invalid-path wording; execv failure panics naming the
   display path.  argv pointers are NULL-terminated. *)
let exec_system_bwrap_decision ~program ~exec_error =
  if String.contains program '\000' then
    Error
      (Printf.sprintf
         "invalid system bubblewrap path: nul byte found in provided \
          data at position: %d"
         (String.index program '\000'))
  else
    match exec_error with
    | Some error ->
        Error
          (Printf.sprintf "failed to exec system bubblewrap %s: %s"
             program error)
    | None -> Ok ()

(* exec_bwrap dispatch: system makes preserved files
   inheritable, transparent TCP goes through tcp_net_setup
   exec_setup with argv[1..], bundled/sealed exec their file,
   unavailable panics. *)
type exec_dispatch =
  | Dispatch_system of bool (* transparent_tcp setup first *)
  | Dispatch_bundled
  | Dispatch_sealed
  | Dispatch_unavailable_panic

let exec_dispatch_decision ~transparent_tcp = function
  | System_kind _ -> Dispatch_system transparent_tcp
  | Bundled_kind -> Dispatch_bundled
  | Sealed_kind -> Dispatch_sealed
  | Unavailable_kind -> Dispatch_unavailable_panic

(* ---- proxy_lifecycle.rs (14 bodies) ---- *)

let listener_message = 1

(* private_bridge_control close_range path: UNSHARE copy, close
   control+1..=MAX in the copy, then close 3..control one by
   one (errors ignored); stdio and control survive. *)
let private_bridge_close_range_decision ~control =
  (control + 1, "CLOSE_RANGE_UNSHARE", List.init (max 0 (control - 3)) (fun i -> i + 3))

(* private_bridge_control fallback: unshare(CLONE_FILES) failure
   propagates; inherited descriptors are /proc/thread-self/fd
   names parsing as RawFd, above stdio, not control; the
   directory handle drops before closing.  Unparseable names
   are skipped, never an error. *)
let parse_raw_fd name =
  let len = String.length name in
  let start =
    if len > 0 && (name.[0] = '+' || name.[0] = '-') then 1 else 0
  in
  let rec digits i =
    i >= len || (name.[i] >= '0' && name.[i] <= '9' && digits (i + 1))
  in
  if start >= len || not (digits start) then None
  else
    match int_of_string_opt name with
    | Some n when n >= -2147483648 && n <= 2147483647 -> Some n
    | _ -> None

let private_bridge_fallback_decision ~control names =
  List.filter_map
    (fun name ->
      match parse_raw_fd name with
      | Some fd when fd > 2 && fd <> control -> Some fd
      | _ -> None)
    names

(* send_listener: one LISTENER_MESSAGE byte plus SCM_RIGHTS(1),
   MSG_NOSIGNAL, EINTR retried; a missing control header and a
   short send are distinct io::Error::other wordings. *)
let send_listener_decision ~header_pushed ~sent =
  if not header_pushed then
    Error "missing proxy listener control header"
  else if sent <> 1 then Error "failed to transfer proxy listener"
  else Ok ()

(* receive_listener handoff shape: exactly one byte equal to
   LISTENER_MESSAGE, no CTRUNC/TRUNC, no unexpected ancillary,
   exactly one descriptor; every received descriptor is owned
   (and closed on rejection) before the count is checked. *)
let receive_handoff_decision ~bytes ~byte ~ctrunc ~trunc ~unexpected
    ~descriptors =
  if
    bytes <> 1 || byte <> listener_message || ctrunc || trunc
    || unexpected || List.length descriptors <> 1
  then Error "invalid proxy listener handoff"
  else Ok (List.hd descriptors)

(* receive_listener listener shape: STREAM, protocol exactly
   Some(TCP), accepting; sockopt failures propagate as OS
   errors, shape failures are the InvalidData wording. *)
let receive_listener_shape_decision ~socket_type ~protocol
    ~acceptconn =
  if socket_type <> "STREAM" || protocol <> Some "TCP" || not acceptconn
  then Error "proxy handoff requires a TCP listener"
  else Ok ()

(* receive_listener bind shape: IPv4 loopback, non-zero port;
   IPv6 loopback and 0.0.0.0 are refused. *)
let receive_listener_bind_decision ~family ~ip ~port =
  if family <> "V4" || ip <> "127.0.0.1" || port = 0 then
    Error "proxy listener must be bound to IPv4 loopback"
  else Ok ()

(* detach_bridge_stdio ladder.  Each arm still ends with
   stdout/stderr redirected away from the inherited streams;
   temporary /dev/null descriptors above stdio are closed,
   ones landing on stdio slots are kept as the redirect. *)
type detach_step =
  | Detach_dup2 of int * int (* source, stream *)
  | Detach_close of int
  | Detach_return_error of string
  | Detach_ok

let redirect_bridge_output_decision source =
  [ Detach_dup2 (source, 1); Detach_dup2 (source, 2) ]

(* null_read open failed: if stdin itself is invalid the open
   error propagates; otherwise output redirects onto stdin. *)
let detach_null_read_failed_decision ~open_error ~stdin_valid =
  if not stdin_valid then [ Detach_return_error open_error ]
  else redirect_bridge_output_decision 0

(* null_write open failed: stdin takes null_read first (failure
   closes a temp null_read above stdio and propagates), then
   output redirects onto null_read, temp closed after. *)
let detach_null_write_failed_decision ~null_read ~stdin_dup2_error =
  match stdin_dup2_error with
  | Some error ->
      Detach_return_error error
      :: (if null_read > 2 then [ Detach_close null_read ] else [])
  | None ->
      Detach_dup2 (null_read, 0)
      :: redirect_bridge_output_decision null_read
      @ (if null_read > 2 then [ Detach_close null_read ] else [])

(* Both opens succeeded: dup2 read->0, write->1, write->2 in
   order; a failure closes temps above stdio and propagates;
   success closes temps above stdio (close errors propagate
   on the success path only). *)
let detach_both_open_decision ~null_read ~null_write ~dup2_errors =
  let temps =
    List.filter (fun fd -> fd > 2) [ null_read; null_write ]
  in
  let steps =
    [ (null_read, 0); (null_write, 1); (null_write, 2) ]
  in
  let rec go index = function
    | [] ->
        List.map (fun fd -> Detach_dup2 (fst fd, snd fd)) steps
        @ List.map (fun fd -> Detach_close fd) temps
        @ [ Detach_ok ]
    | Some error :: _ ->
        List.filteri (fun i _ -> i < index) steps
        |> List.map (fun (source, stream) -> Detach_dup2 (source, stream))
        |> fun done_steps ->
        done_steps
        @ List.map (fun fd -> Detach_close fd) temps
        @ [ Detach_return_error error ]
    | None :: rest -> go (index + 1) rest
  in
  go 0 dup2_errors

(* move_fd_above_stdio: above stdio returns unmoved (CLOEXEC
   state untouched); otherwise F_DUPFD_CLOEXEC with lower
   bound 3, original owner drops, failure propagates. *)
let move_fd_above_stdio_decision fd =
  if fd > 2 then `Unmoved fd else `Dupfd_cloexec_min_3 fd

(* close_fd: close(2) failure is an io error, never ignored by
   this body itself (callers choose let _ =). *)
let close_fd_decision ~close_error =
  match close_error with
  | Some error -> Error error
  | None -> Ok ()

(* ---- tcp_namespace.rs (8 bodies) ---- *)

(* create() identity maps: euid/egid read first, unshare
   NEWUSER|NEWNET, uid_map, setgroups deny, gid_map, in that
   order; single identity mapping each. *)
let namespace_id_map_steps ~uid ~gid =
  [ "unshare:NEWUSER|NEWNET";
    Printf.sprintf "write:/proc/self/uid_map:%d %d 1\n" uid uid;
    "write:/proc/self/setgroups:deny";
    Printf.sprintf "write:/proc/self/gid_map:%d %d 1\n" gid gid ]

(* create() TUN open: /dev/net/tun read-write O_NOFOLLOW, then
   loopback up, then TUNSETIFF codextun IFF_TUN|IFF_NO_PI. *)
let namespace_tun_steps =
  [ "open:/dev/net/tun:O_RDWR|O_NOFOLLOW";
    "ensure_loopback_interface_up";
    "ioctl:TUNSETIFF:codextun:IFF_TUN|IFF_NO_PI" ]

(* create() interface up: SIOCGIFFLAGS, OR IFF_UP,
   SIOCSIFFLAGS, if_nametoindex zero is last_os_error. *)
let namespace_iface_up_decision ~flags ~index =
  if index = 0 then Error "last_os_error"
  else Ok (flags lor 1 (* IFF_UP *), index)

(* create() IPv4: 192.0.2.1, netmask 255.255.255.255 (/32),
   SIOCSIFADDR then SIOCSIFNETMASK on the v4 socket. *)
let namespace_v4_steps =
  [ "ioctl:SIOCSIFADDR:192.0.2.1"; "ioctl:SIOCSIFNETMASK:255.255.255.255" ]

(* create() IPv6: 2001:db8::1 prefixlen 128 with the interface
   index, SIOCSIFADDR on the v6 socket. *)
let namespace_v6_step ~index =
  Printf.sprintf "ioctl:SIOCSIFADDR6:2001:db8::1/128:ifindex=%d" index

(* create() routes: v4 default RTF_UP via codextun, v6 default
   RTF_UP metric 1 on the index; Ipv6Route size asserted equal
   to libc in6_rtmsg at compile time. *)
let namespace_route_steps ~index =
  [ "ioctl:SIOCADDRT:default:RTF_UP:dev=codextun";
    Printf.sprintf "ioctl:SIOCADDRT6:default:RTF_UP:metric=1:ifindex=%d"
      index ]

(* create() resolver sockets: UDP and TCP both bound
   127.0.0.53:53 after routes, before privilege drop. *)
let namespace_dns_steps =
  [ "bind:udp:127.0.0.53:53"; "bind:tcp:127.0.0.53:53" ]

(* create() privilege drop: keep SETFCAP in effective+permitted
   iff uid 0 (Linux 5.12+ nested mapping), inheritable empty,
   no_new_privs set before capabilities, then tun/udp/tcp each
   moved above stdio in that order. *)
let namespace_privilege_steps ~uid =
  let keep = if uid = 0 then "SETFCAP" else "empty" in
  [ "set_no_new_privs:true";
    Printf.sprintf "set_capabilities:effective=%s,permitted=%s,inheritable=empty"
      keep keep;
    "move_fd_above_stdio:tun";
    "move_fd_above_stdio:udp";
    "move_fd_above_stdio:tcp" ]

(* ---- tcp_net_setup.rs (8 bodies) ---- *)

let setup_arg = "--setup-transparent-tcp"
let resolv_conf = "/etc/resolv.conf"
let resolver_denied = "transparent TCP requires readable /etc/resolv.conf"
let resolver_contents = "nameserver 127.0.0.53\n"

(* exec_setup: /proc/self/exe under the linux-sandbox argv0,
   setup arg, bwrap path, then the bwrap args verbatim;
   failure panics.  Exec drops the attribution token and
   restores dumpability for the ID maps. *)
let exec_setup_argv_decision ~arg0 ~bwrap args =
  ("/proc/self/exe", arg0, setup_arg :: bwrap :: args)

let exec_setup_panic error =
  Printf.sprintf "failed to exec transparent TCP setup: %s" error

(* dispatch gate: anything but the setup arg first is a silent
   no-op return, including no arguments at all. *)
let dispatch_gate_decision = function
  | first :: _ -> first = setup_arg
  | [] -> false

(* dispatch program: missing bwrap path panics before any
   namespace work. *)
let dispatch_program_decision = function
  | _setup :: program :: rest -> Ok (program, rest)
  | _ -> Error "missing system bubblewrap path"

(* dispatch splice: first separator with an inner command
   after it, fd numbers joined with commas, the three
   transparent-tcp args spliced at separator+2, preserved
   files made inheritable, bwrap exec'ed under argv0 bwrap. *)
let dispatch_splice_decision args fd_numbers =
  R.tcp_dispatch_splice args ~fd_numbers:(String.concat "," fd_numbers)

let dispatch_panics =
  ( "missing inner sandbox command",
    "failed to create private TCP namespace: %s",
    "failed to exec bubblewrap in transparent TCP namespace: %s" )

(* resolver_readable: both logical and resolved paths must be
   undenied and readable by policy or platform defaults. *)
let resolver_readable_decision ~can_read ~include_platform_defaults
    ~denied ~logical ~target =
  R.resolver_readable ~can_read ~include_platform_defaults ~denied
    ~logical ~target

(* resolver_mount: canonicalize first (io error propagates),
   readable and regular file or PermissionDenied wording,
   non-UTF-8 target refused last, ReadOnlyBytes contents bound
   onto the resolved target. *)
let resolver_mount_decision ~canonical ~readable ~is_file
    ~target_is_utf8 =
  match canonical with
  | Error error -> Error error
  | Ok target ->
      if (not readable) || not is_file then Error resolver_denied
      else if not target_is_utf8 then Error "non-UTF-8 resolver path"
      else Ok (target, resolver_contents)

(* receive: exactly three descriptors, each above stdio and
   distinct from its predecessors, claimed CLOEXEC in order
   interleaved with the checks; a claim failure propagates the
   OS error with earlier descriptors already claimed. *)
let receive_decision fds =
  match fds with
  | [ _; _; _ ] ->
      let rec go claimed = function
        | [] -> Ok (List.rev claimed)
        | fd :: rest ->
            if fd <= 2 || List.mem fd claimed then
              Error "invalid transparent TCP descriptors"
            else go (fd :: claimed) rest
      in
      go [] fds
  | _ -> Error "invalid transparent TCP descriptors"

(* ---- lib.rs / main.rs (2 bodies) ---- *)

let bundled_bwrap_digest_verification_failure_exit_code = 8

(* run_main: Linux delegates to linux_run_main; other platforms
   panic.  main preserves cwd/env/args into the execv. *)
let run_main_decision ~is_linux =
  if is_linux then Ok "linux_run_main::run_main"
  else Error "codex-linux-sandbox is only supported on Linux"

type probe = { probe_name : string; probe_passed : bool }

let probe name passed = { probe_name = name; probe_passed = passed }

let negative_probes =
  [ probe "argv nul entry refused with position"
      (argv_to_cstrings_decision [ "bwrap"; "a\000b" ]
       = Error
           "failed to convert argv to CString: nul byte found in \
            provided data at position: 1"
       && argv_to_cstrings_decision [ "bwrap"; "--" ] = Ok [ "bwrap"; "--" ]
       && (try
             ignore (Hm.argv_to_cstrings [ "x\000" ]);
             false
           with Failure _ -> true));
    probe "clear cloexec already clear is noop"
      (clear_cloexec_decision ~fd:7 ~flags:(Ok 0) ~set_error:None
       = Clear_noop
       && clear_cloexec_decision ~fd:7 ~flags:(Ok 1) ~set_error:None
          = Clear_set 0);
    probe "clear cloexec read failure panic wording"
      (clear_cloexec_decision ~fd:7
         ~flags:(Error "Bad file descriptor (os error 9)")
         ~set_error:None
       = Clear_panic
           "failed to read fd flags for preserved bubblewrap file \
            descriptor 7: Bad file descriptor (os error 9)");
    probe "clear cloexec set failure panic wording"
      (match
         clear_cloexec_decision ~fd:9 ~flags:(Ok 1)
           ~set_error:(Some "Invalid argument (os error 22)")
       with
       | Clear_panic msg -> contains msg "failed to clear CLOEXEC"
       | _ -> false);
    probe "make files inheritable order preserved"
      (make_files_inheritable_decision [ 9; 7; 11 ] = [ 9; 7; 11 ]
       && make_files_inheritable_decision [] = []);
    probe "production make files inheritable clears cloexec"
      (let fd = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
       let raw = (Obj.magic fd : int) in
       Hm.make_files_inheritable [ raw ];
       let flags = Hm.fcntl_getfd raw in
       Unix.close fd;
       flags land fd_cloexec = 0);
    probe "native fd binds only system legacy renders legacy"
      (not (native_fd_binds_decision (System_kind false))
       && native_fd_binds_decision (System_kind true)
       && native_fd_binds_decision Bundled_kind
       && native_fd_binds_decision Sealed_kind
       && native_fd_binds_decision Unavailable_kind
       && not
            (Hm.bwrap_native_fd_binds
               (Hm.System_launcher
                  { Hm.program = "/usr/bin/bwrap";
                    supports_argv0 = true;
                    supports_fd_binds = false })));
    probe "as pid 1 inserted only before separator"
      (insert_as_pid_1_decision
         [ "bwrap"; "--unshare-pid"; "--"; "cmd" ]
       = [ "bwrap"; "--as-pid-1"; "--unshare-pid"; "--"; "cmd" ]
       && insert_as_pid_1_decision [ "bwrap"; "--"; "--unshare-pid" ]
          = [ "bwrap"; "--"; "--unshare-pid" ]
       && Hm.insert_as_pid_1 [ "bwrap"; "--unshare-pid"; "--"; "cmd" ]
          = insert_as_pid_1_decision
              [ "bwrap"; "--unshare-pid"; "--"; "cmd" ]);
    probe "mount verification missing separator refused"
      (insert_mount_verification_decision [ "bwrap"; "cmd" ]
         [ "--verify-fd-mount"; "7:/tmp" ]
       = Error "bubblewrap argv is missing the command separator '--'");
    probe "mount verification missing inner refused"
      (insert_mount_verification_decision [ "bwrap"; "--" ]
         [ "--verify-fd-mount"; "7:/tmp" ]
       = Error "bubblewrap argv is missing the inner command after '--'");
    probe "mount verification untrusted stage refused"
      (insert_mount_verification_decision
         [ "bwrap"; "--"; "/bin/true"; "--";
           "--apply-seccomp-then-exec" ]
         [ "--verify-fd-mount"; "7:/tmp" ]
       = Error
           "descriptor-backed mounts require the trusted inner sandbox \
            stage"
       && insert_mount_verification_decision
            [ "bwrap"; "--"; "codex-linux-sandbox";
              "--apply-seccomp-then-exec"; "--"; "echo" ]
            [ "--verify-fd-mount"; "7:/tmp" ]
          = Ok
              [ "bwrap"; "--"; "codex-linux-sandbox";
                "--verify-fd-mount"; "7:/tmp";
                "--apply-seccomp-then-exec"; "--"; "echo" ]);
    probe "initialize system legacy allowed require native falls through"
      (initialize_decision ~system_supports_fd_binds:(Some false)
         ~require_system:false ~bundled_present:false
         ~require_sealed_bundle:false ~bundled_bwrap_rejected:false
         ~fd_mounts:Allow_legacy ~bundled_launcher_present:false
       = Init_system
       && initialize_decision ~system_supports_fd_binds:(Some false)
            ~require_system:false ~bundled_present:false
            ~require_sealed_bundle:false ~bundled_bwrap_rejected:false
            ~fd_mounts:Require_native ~bundled_launcher_present:true
          = Init_bundled
       && initialize_returns_candidate Init_system
       && not (initialize_returns_candidate Init_bundled));
    probe "initialize require system panic before sealed"
      (initialize_decision ~system_supports_fd_binds:None
         ~require_system:true ~bundled_present:true
         ~require_sealed_bundle:true ~bundled_bwrap_rejected:false
         ~fd_mounts:Allow_legacy ~bundled_launcher_present:true
       = Init_panic
           "transparent TCP requires a supported distro bubblewrap on \
            PATH");
    probe "initialize sealed digest rejection exits eight"
      (initialize_decision ~system_supports_fd_binds:None
         ~require_system:false ~bundled_present:false
         ~require_sealed_bundle:true ~bundled_bwrap_rejected:true
         ~fd_mounts:Allow_legacy ~bundled_launcher_present:true
       = Init_exit_digest_mismatch
       && bundled_bwrap_digest_verification_failure_exit_code = 8
       && B.bundled_bwrap_digest_verification_failure_exit_code = 8);
    probe "initialize sealed absence panics bundled native panics"
      (match
         ( initialize_decision ~system_supports_fd_binds:None
             ~require_system:false ~bundled_present:false
             ~require_sealed_bundle:true ~bundled_bwrap_rejected:false
             ~fd_mounts:Allow_legacy ~bundled_launcher_present:false,
           initialize_decision ~system_supports_fd_binds:None
             ~require_system:false ~bundled_present:false
             ~require_sealed_bundle:false ~bundled_bwrap_rejected:false
             ~fd_mounts:Require_native ~bundled_launcher_present:false,
           initialize_decision ~system_supports_fd_binds:None
             ~require_system:false ~bundled_present:false
             ~require_sealed_bundle:false ~bundled_bwrap_rejected:false
             ~fd_mounts:Allow_legacy ~bundled_launcher_present:false )
       with
       | Init_panic _, Init_panic _, Init_unavailable -> true
       | _ -> false);
    probe "production select launcher matches initialize order"
      (match
         Hm.select_bwrap_launcher ~system_candidate:None
           ~require_system:true ~bundled_fd:(Some 9)
           ~require_sealed_bundle:true ~bundled_bwrap_rejected:false
           ~fd_mounts:Hm.Allow_legacy ~bundled_program:(Some "/x/bwrap")
       with
       | Error msg -> contains msg "transparent TCP requires"
       | Ok _ -> false);
    probe "preferred uninitialized and unavailable panic wording"
      (contains preferred_uninitialized_panic "must be initialized"
       && Hm.bwrap_launcher_uninitialized_panic
          = preferred_uninitialized_panic
       && Hm.bwrap_unavailable_panic = unavailable_panic);
    probe "capabilities as pid 1 required either stream"
      (capabilities_decision ~stdout:"--perms --argv0" ~stderr:"" = None
       && capabilities_decision ~stdout:"" ~stderr:"--as-pid-1 --perms"
          = Some
              { supports_argv0 = false;
                supports_perms = true;
                supports_fd_binds = false }
       && (match
             Hm.system_bwrap_capabilities_of_help ~stdout:""
               ~stderr:"--as-pid-1 --perms --bind-fd"
           with
           | Some caps -> not caps.Hm.supports_fd_binds
           | None -> false));
    probe "capabilities fd binds need both flags substring ok"
      (capabilities_decision
         ~stdout:"--as-pid-1x --perms --argv0 --bind-fd"
         ~stderr:"--ro-bind-fd"
       = Some
           { supports_argv0 = true;
             supports_perms = true;
             supports_fd_binds = true }
       && capabilities_decision ~stdout:"--as-pid-1 --perms --ro-bind-fd"
            ~stderr:""
          = Some
              { supports_argv0 = false;
                supports_perms = true;
                supports_fd_binds = false });
    probe "system launcher perms gate and missing file"
      (system_launcher_decision ~is_file:true ~cwd:"/work"
         ~program:"/usr/bin/bwrap"
         (Some
            { supports_argv0 = false;
              supports_perms = false;
              supports_fd_binds = false })
       = None
       && system_launcher_decision ~is_file:false ~cwd:"/work"
            ~program:"/usr/bin/bwrap"
            (Some
               { supports_argv0 = true;
                 supports_perms = true;
                 supports_fd_binds = true })
          = None
       && Hm.system_bwrap_launcher_of_capabilities "/definitely/not/a/bwrap"
            (Some
               { Hm.supports_argv0 = true;
                 supports_perms = true;
                 supports_fd_binds = true })
          = None);
    probe "system launcher program absolutized normalized"
      (normalize_program_decision ~cwd:"/work/dir" "bin/../bwrap"
       = "/work/dir/bwrap"
       && normalize_program_decision ~cwd:"/work" "/usr/./bin/../bin/bwrap"
          = "/usr/bin/bwrap"
       && normalize_program_decision ~cwd:"/" "../../bwrap" = "/bwrap");
    probe "supports argv0 bundled sealed unavailable true"
      (supports_argv0_decision ~system_supports_argv0:false Bundled_kind
       && supports_argv0_decision ~system_supports_argv0:false Sealed_kind
       && supports_argv0_decision ~system_supports_argv0:false
            Unavailable_kind
       && not
            (supports_argv0_decision ~system_supports_argv0:false
               (System_kind true))
       && Hm.preferred_bwrap_supports_argv0 Hm.Unavailable_launcher);
    probe "exec system bwrap nul and failure wording"
      (match
         ( exec_system_bwrap_decision ~program:"/usr/bin/bw\000rap"
             ~exec_error:None,
           exec_system_bwrap_decision ~program:"/usr/bin/bwrap"
             ~exec_error:(Some "No such file or directory (os error 2)") )
       with
       | Error a, Error b ->
           contains a "invalid system bubblewrap path"
           && b
              = "failed to exec system bubblewrap /usr/bin/bwrap: No \
                 such file or directory (os error 2)"
       | _ -> false);
    probe "exec dispatch system transparent setup first"
      (exec_dispatch_decision ~transparent_tcp:true (System_kind true)
       = Dispatch_system true
       && exec_dispatch_decision ~transparent_tcp:true Bundled_kind
          = Dispatch_bundled
       && exec_dispatch_decision ~transparent_tcp:false Unavailable_kind
          = Dispatch_unavailable_panic);
    probe "private bridge close range keeps stdio and control"
      (private_bridge_close_range_decision ~control:9
       = (10, "CLOSE_RANGE_UNSHARE", [ 3; 4; 5; 6; 7; 8 ])
       && private_bridge_close_range_decision ~control:3
          = (4, "CLOSE_RANGE_UNSHARE", []));
    probe "private bridge fallback parses and filters"
      (private_bridge_fallback_decision ~control:9
         [ "0"; "1"; "2"; "3"; "9"; "10"; "self"; "0x7"; "-4"; "+11" ]
       = [ 3; 10; 11 ]
       && R.private_bridge_close_list ~control:9 [ 0; 3; 9; 10 ]
          = [ 3; 10 ]);
    probe "send listener header and short send refused"
      (send_listener_decision ~header_pushed:false ~sent:1
       = Error "missing proxy listener control header"
       && send_listener_decision ~header_pushed:true ~sent:0
          = Error "failed to transfer proxy listener"
       && send_listener_decision ~header_pushed:true ~sent:1 = Ok ());
    probe "receive handoff shape refused variants"
      (List.for_all
         (fun result -> result = Error "invalid proxy listener handoff")
         [ receive_handoff_decision ~bytes:0 ~byte:1 ~ctrunc:false
             ~trunc:false ~unexpected:false ~descriptors:[ 7 ];
           receive_handoff_decision ~bytes:1 ~byte:0 ~ctrunc:false
             ~trunc:false ~unexpected:false ~descriptors:[ 7 ];
           receive_handoff_decision ~bytes:1 ~byte:1 ~ctrunc:true
             ~trunc:false ~unexpected:false ~descriptors:[ 7 ];
           receive_handoff_decision ~bytes:1 ~byte:1 ~ctrunc:false
             ~trunc:true ~unexpected:false ~descriptors:[ 7 ];
           receive_handoff_decision ~bytes:1 ~byte:1 ~ctrunc:false
             ~trunc:false ~unexpected:true ~descriptors:[ 7 ];
           receive_handoff_decision ~bytes:1 ~byte:1 ~ctrunc:false
             ~trunc:false ~unexpected:false ~descriptors:[];
           receive_handoff_decision ~bytes:1 ~byte:1 ~ctrunc:false
             ~trunc:false ~unexpected:false ~descriptors:[ 7; 8 ] ]
       && receive_handoff_decision ~bytes:1 ~byte:1 ~ctrunc:false
            ~trunc:false ~unexpected:false ~descriptors:[ 7 ]
          = Ok 7
       && R.validate_listener_handoff ~byte:1 ~truncated:false
            ~unexpected:false ~descriptors:[ 7 ]
          = Ok 7);
    probe "receive listener shape refused variants"
      (List.for_all
         (fun result ->
           result = Error "proxy handoff requires a TCP listener")
         [ receive_listener_shape_decision ~socket_type:"DGRAM"
             ~protocol:(Some "UDP") ~acceptconn:false;
           receive_listener_shape_decision ~socket_type:"STREAM"
             ~protocol:None ~acceptconn:true;
           receive_listener_shape_decision ~socket_type:"STREAM"
             ~protocol:(Some "TCP") ~acceptconn:false ]
       && receive_listener_shape_decision ~socket_type:"STREAM"
            ~protocol:(Some "TCP") ~acceptconn:true
          = Ok ());
    probe "receive listener bind loopback only"
      (List.for_all
         (fun result ->
           result = Error "proxy listener must be bound to IPv4 loopback")
         [ receive_listener_bind_decision ~family:"V4" ~ip:"0.0.0.0"
             ~port:3128;
           receive_listener_bind_decision ~family:"V6" ~ip:"::1"
             ~port:3128;
           receive_listener_bind_decision ~family:"V4" ~ip:"127.0.0.1"
             ~port:0;
           receive_listener_bind_decision ~family:"V4" ~ip:"127.0.0.2"
             ~port:3128 ]
       && receive_listener_bind_decision ~family:"V4" ~ip:"127.0.0.1"
            ~port:3128
          = Ok ());
    probe "detach null read failure ladder"
      (detach_null_read_failed_decision ~open_error:"denied"
         ~stdin_valid:false
       = [ Detach_return_error "denied" ]
       && detach_null_read_failed_decision ~open_error:"denied"
            ~stdin_valid:true
          = [ Detach_dup2 (0, 1); Detach_dup2 (0, 2) ]);
    probe "detach null write failure ladder"
      (detach_null_write_failed_decision ~null_read:9
         ~stdin_dup2_error:None
       = [ Detach_dup2 (9, 0); Detach_dup2 (9, 1); Detach_dup2 (9, 2);
           Detach_close 9 ]
       && detach_null_write_failed_decision ~null_read:9
            ~stdin_dup2_error:(Some "badf")
          = [ Detach_return_error "badf"; Detach_close 9 ]
       && detach_null_write_failed_decision ~null_read:0
            ~stdin_dup2_error:None
          = [ Detach_dup2 (0, 0); Detach_dup2 (0, 1); Detach_dup2 (0, 2) ]);
    probe "detach both open order and temp close"
      (detach_both_open_decision ~null_read:9 ~null_write:10
         ~dup2_errors:[ None; None; None ]
       = [ Detach_dup2 (9, 0); Detach_dup2 (10, 1); Detach_dup2 (10, 2);
           Detach_close 9; Detach_close 10; Detach_ok ]
       && detach_both_open_decision ~null_read:0 ~null_write:1
            ~dup2_errors:[ None; None; None ]
          = [ Detach_dup2 (0, 0); Detach_dup2 (1, 1); Detach_dup2 (1, 2);
              Detach_ok ]);
    probe "detach dup2 failure closes temps propagates"
      (detach_both_open_decision ~null_read:9 ~null_write:10
         ~dup2_errors:[ None; Some "badf"; None ]
       = [ Detach_dup2 (9, 0); Detach_close 9; Detach_close 10;
           Detach_return_error "badf" ]);
    probe "move fd above stdio unmoved or dupfd cloexec"
      (move_fd_above_stdio_decision 7 = `Unmoved 7
       && move_fd_above_stdio_decision 2 = `Dupfd_cloexec_min_3 2
       && move_fd_above_stdio_decision 0 = `Dupfd_cloexec_min_3 0);
    probe "close fd error propagates"
      (close_fd_decision ~close_error:(Some "Bad file descriptor")
       = Error "Bad file descriptor"
       && close_fd_decision ~close_error:None = Ok ());
    probe "namespace id map order and spelling"
      (namespace_id_map_steps ~uid:1000 ~gid:100
       = [ "unshare:NEWUSER|NEWNET";
           "write:/proc/self/uid_map:1000 1000 1\n";
           "write:/proc/self/setgroups:deny";
           "write:/proc/self/gid_map:100 100 1\n" ]
       && R.id_map_text 1000 = "1000 1000 1\n"
       && R.setgroups_deny = "deny");
    probe "namespace tun open nofollow codextun flags"
      (namespace_tun_steps
       = [ "open:/dev/net/tun:O_RDWR|O_NOFOLLOW";
           "ensure_loopback_interface_up";
           "ioctl:TUNSETIFF:codextun:IFF_TUN|IFF_NO_PI" ]
       && R.tun_interface_name = "codextun");
    probe "namespace iface up index zero refused"
      (namespace_iface_up_decision ~flags:0 ~index:0
       = Error "last_os_error"
       && namespace_iface_up_decision ~flags:64 ~index:5 = Ok (65, 5));
    probe "namespace v4 v6 addresses exact"
      (namespace_v4_steps
       = [ "ioctl:SIOCSIFADDR:192.0.2.1";
           "ioctl:SIOCSIFNETMASK:255.255.255.255" ]
       && namespace_v6_step ~index:5
          = "ioctl:SIOCSIFADDR6:2001:db8::1/128:ifindex=5"
       && R.tun_v4_address = "192.0.2.1"
       && R.tun_v6_address = "2001:db8::1");
    probe "namespace routes default up metric"
      (namespace_route_steps ~index:5
       = [ "ioctl:SIOCADDRT:default:RTF_UP:dev=codextun";
           "ioctl:SIOCADDRT6:default:RTF_UP:metric=1:ifindex=5" ]);
    probe "namespace dns bind loopback 53 both"
      (namespace_dns_steps
       = [ "bind:udp:127.0.0.53:53"; "bind:tcp:127.0.0.53:53" ]
       && R.dns_listen_ip = "127.0.0.53" && R.dns_listen_port = 53);
    probe "namespace privilege setfcap root only order"
      (namespace_privilege_steps ~uid:0
       = [ "set_no_new_privs:true";
           "set_capabilities:effective=SETFCAP,permitted=SETFCAP,inheritable=empty";
           "move_fd_above_stdio:tun"; "move_fd_above_stdio:udp";
           "move_fd_above_stdio:tcp" ]
       && (match namespace_privilege_steps ~uid:1000 with
           | _ :: caps :: _ -> contains caps "effective=empty"
           | _ -> false)
       && R.namespace_keep_capabilities ~uid:0 = [ "CAP_SETFCAP" ]
       && R.namespace_keep_capabilities ~uid:1000 = []);
    probe "exec setup argv shape and panic"
      (exec_setup_argv_decision ~arg0:"codex-linux-sandbox"
         ~bwrap:"/usr/bin/bwrap" [ "--ro-bind"; "/"; "/" ]
       = ( "/proc/self/exe",
           "codex-linux-sandbox",
           [ "--setup-transparent-tcp"; "/usr/bin/bwrap"; "--ro-bind";
             "/"; "/" ] )
       && R.transparent_tcp_setup_arg = setup_arg
       && contains (exec_setup_panic "denied")
            "failed to exec transparent TCP setup");
    probe "dispatch gate silent noop variants"
      (not (dispatch_gate_decision [])
       && not (dispatch_gate_decision [ "--apply-seccomp-then-exec" ])
       && dispatch_gate_decision [ "--setup-transparent-tcp" ]);
    probe "dispatch missing program panic"
      (dispatch_program_decision [ "--setup-transparent-tcp" ]
       = Error "missing system bubblewrap path"
       && dispatch_program_decision
            [ "--setup-transparent-tcp"; "/usr/bin/bwrap"; "--"; "cmd" ]
          = Ok ("/usr/bin/bwrap", [ "--"; "cmd" ]));
    probe "dispatch splice separator plus two"
      (dispatch_splice_decision
         [ "--die-with-parent"; "--"; "codex-linux-sandbox";
           "--apply-seccomp-then-exec" ]
         [ "9"; "10"; "11" ]
       = Ok
           [ "--die-with-parent"; "--"; "codex-linux-sandbox";
             "--transparent-tcp"; "--transparent-tcp-fd"; "9,10,11";
             "--apply-seccomp-then-exec" ]
       && dispatch_splice_decision [ "--"; "cmd" ] [ "9"; "10"; "11" ]
          = Ok
              [ "--"; "cmd"; "--transparent-tcp"; "--transparent-tcp-fd";
                "9,10,11" ]
       && dispatch_splice_decision [ "--" ] [ "9"; "10"; "11" ]
          = Error "missing inner sandbox command"
       && dispatch_splice_decision [ "cmd" ] [ "9"; "10"; "11" ]
          = Error "missing inner sandbox command");
    probe "resolver readable logical and target both gated"
      (resolver_readable_decision
         ~can_read:(fun path -> path = "/etc/resolv.conf")
         ~include_platform_defaults:false ~denied:(fun _ -> false)
         ~logical:"/etc/resolv.conf" ~target:"/private/resolv.conf"
       = false
       && resolver_readable_decision ~can_read:(fun _ -> true)
            ~include_platform_defaults:false
            ~denied:(fun path -> path = "/etc/resolv.conf")
            ~logical:"/etc/resolv.conf" ~target:"/etc/resolv.conf"
          = false
       && resolver_readable_decision ~can_read:(fun _ -> false)
            ~include_platform_defaults:true ~denied:(fun _ -> false)
            ~logical:"/etc/resolv.conf" ~target:"/etc/resolv.conf"
          = true);
    probe "resolver mount gates and contents"
      (resolver_mount_decision ~canonical:(Ok "/run/resolv.conf")
         ~readable:true ~is_file:true ~target_is_utf8:true
       = Ok ("/run/resolv.conf", "nameserver 127.0.0.53\n")
       && resolver_mount_decision ~canonical:(Ok "/run/resolv.conf")
            ~readable:false ~is_file:true ~target_is_utf8:true
          = Error resolver_denied
       && resolver_mount_decision ~canonical:(Ok "/run/resolv.conf")
            ~readable:true ~is_file:false ~target_is_utf8:true
          = Error resolver_denied
       && resolver_mount_decision ~canonical:(Ok "/run/\255")
            ~readable:true ~is_file:true ~target_is_utf8:false
          = Error "non-UTF-8 resolver path"
       && R.resolver_mount_contents = resolver_contents
       && R.resolv_conf_path = resolv_conf);
    probe "receive descriptors distinct above stdio"
      (receive_decision [ 9; 10; 11 ] = Ok [ 9; 10; 11 ]
       && List.for_all
            (fun fds ->
              receive_decision fds
              = Error "invalid transparent TCP descriptors")
            [ [ 2; 10; 11 ]; [ 9; 9; 11 ]; [ 9; 10; 9 ]; [ 9; 10 ];
              [ 9; 10; 11; 12 ]; []; [ -1; 10; 11 ] ]);
    probe "production receive claims before later rejection"
      (let fd = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
       let raw = (Obj.magic fd : int) in
       let raw = R.move_fd_above_stdio raw in
       let result = R.tcp_receive_validate [ raw; raw; raw + 1000 ] in
       let claimed = R.fcntl_getfd raw land fd_cloexec <> 0 in
       Unix.close (Obj.magic raw : Unix.file_descr);
       result = Error "invalid transparent TCP descriptors" && claimed);
    probe "run main linux delegates other panics"
      (run_main_decision ~is_linux:true = Ok "linux_run_main::run_main"
       && run_main_decision ~is_linux:false
          = Error "codex-linux-sandbox is only supported on Linux"
       && dispatch_panics
          = ( "missing inner sandbox command",
              "failed to create private TCP namespace: %s",
              "failed to exec bubblewrap in transparent TCP namespace: %s" ))
  ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes

let deepened_bodies =
  [ (* exec_util.rs *)
    "argv_to_cstrings"; "make_files_inheritable"; "clear_cloexec_read";
    "clear_cloexec_noop"; "clear_cloexec_set"; "preserved_order";
    (* launcher.rs *)
    "exec_bwrap_native_fd_binds"; "exec_bwrap_as_pid_1";
    "insert_mount_verification_separator";
    "insert_mount_verification_inner";
    "insert_mount_verification_trusted"; "initialize_system";
    "initialize_require_system"; "initialize_sealed_digest_exit";
    "initialize_sealed_bundled_native"; "preferred_uninitialized";
    "system_bwrap_capabilities"; "system_bwrap_launcher_for_path";
    "preferred_bwrap_supports_argv0"; "exec_system_bwrap";
    (* proxy_lifecycle.rs *)
    "private_bridge_close_range"; "private_bridge_fallback";
    "send_listener"; "receive_listener_handoff";
    "receive_listener_shape"; "receive_listener_bind";
    "detach_null_read_failed"; "detach_null_write_failed";
    "detach_both_open"; "detach_dup2_failure"; "redirect_bridge_output";
    "move_fd_above_stdio"; "close_fd"; "listener_message";
    (* tcp_namespace.rs *)
    "create_id_maps"; "create_tun_open"; "create_iface_up";
    "create_v4_address"; "create_v6_address"; "create_routes";
    "create_dns_bind"; "create_privilege_drop";
    (* tcp_net_setup.rs *)
    "exec_setup"; "dispatch_gate"; "dispatch_program";
    "dispatch_splice"; "resolver_readable"; "resolver_mount";
    "receive_descriptors"; "dispatch_panics";
    (* lib.rs / main.rs *)
    "digest_exit_code"; "run_main_platform" ]

let deepened_count = List.length deepened_bodies
