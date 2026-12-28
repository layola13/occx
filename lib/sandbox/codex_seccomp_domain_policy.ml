(* Sandbox long-tail edges, round 5: seccomp architecture
   differences, network domain-allow semantics, execpolicy
   managed-requirement preservation, dangerous-command precision
   tables, platform spawn argv0/fd protocol, seatbelt/windows P2
   registration.

   Upstream (openai/codex 52baeae):
   - linux-sandbox/src/seccomp.rs + seccomp_tests.rs (BTreeMap
     rule map, x32 expansion, TargetArch selection),
   - network-proxy/src/policy.rs (numeric_host_address,
     is_non_public_ip, canonical_ip_for_restrictions,
     DomainPattern constraint algebra), connect_policy.rs
     (DialPolicy::for_target, is_non_public_target,
     allows_non_public_target, ResolvedTargetsDenied),
     domain_matcher.rs (pattern identity spellings),
   - execpolicy-rules/src/policy.rs (preserves_managed_
     requirements, can_weaken_fallback, candidates/host-executable
     rule retention), execpolicy/src/parser.rs (pending example
     validation order, host_executable dedup),
   - shell-command is_dangerous_command.rs test table,
   - sandboxing/src/linux_pid_namespace.rs, linux-sandbox/src/
     fd_mount.rs, exec_util.rs, inner_exe.rs (argv0 helper + fd
     passing protocol),
   - sandboxing/src/seatbelt_daemon.rs, seatbelt_scratch.rs,
     windows_mxc.rs (P2 surface registration).

   Reuse: rule tables from Codex_seccomp, policy types from
   Codex_execpolicy, domain normalization from
   Codex_domain_matcher, mount types from Codex_bwrap. ococ has
   no seccomp/domain/execpolicy code to reuse (checked earlier
   rounds); new code here is decision semantics only -- nothing
   installs a filter, opens a socket, or spawns a process. *)

module S = Codex_seccomp
module E = Codex_execpolicy
module D = Codex_domain_matcher

(* ================= seccomp architecture edges ================= *)

type target_arch = Arch_x86_64 | Arch_aarch64 | Arch_unsupported of string

(* seccomp.rs: cfg!(target_arch) selection; anything else is
   unimplemented!("unsupported architecture for seccomp filter"). *)
let target_arch_of_string = function
  | "x86_64" -> Arch_x86_64
  | "aarch64" -> Arch_aarch64
  | other -> Arch_unsupported other

let unsupported_arch_message = "unsupported architecture for seccomp filter"

(* AUDIT_ARCH values seccompiler checks in the BPF header. *)
let audit_arch = function
  | Arch_x86_64 -> Some 0xC000_003El
  | Arch_aarch64 -> Some 0xC000_00B7l
  | Arch_unsupported _ -> None

(* aarch64 syscall numbers (asm-generic unistd). io_uring numbers
   coincide with x86_64 by design; socket family does not. There
   is no x32 compat on aarch64, so add_syscall_rules inserts only
   the native number there. *)
let aarch64_syscall_number = function
  | "socket" -> Some 198
  | "socketpair" -> Some 199
  | "bind" -> Some 200
  | "listen" -> Some 201
  | "accept" -> Some 202
  | "connect" -> Some 203
  | "getsockname" -> Some 204
  | "getpeername" -> Some 205
  | "sendto" -> Some 206
  | "setsockopt" -> Some 208
  | "getsockopt" -> Some 209
  | "shutdown" -> Some 210
  | "accept4" -> Some 242
  | "recvmmsg" -> Some 243
  | "sendmmsg" -> Some 269
  | "ptrace" -> Some 117
  | "process_vm_readv" -> Some 270
  | "process_vm_writev" -> Some 271
  | "request_key" -> Some 218
  | "io_uring_setup" -> Some 425
  | "io_uring_enter" -> Some 426
  | "io_uring_register" -> Some 427
  | _ -> None

let x86_64_syscall_number = function
  | "socket" -> Some S.sys_socket
  | "connect" -> Some S.sys_connect
  | "accept" -> Some S.sys_accept
  | "sendto" -> Some S.sys_sendto
  | "bind" -> Some S.sys_bind
  | "listen" -> Some S.sys_listen
  | "getsockname" -> Some S.sys_getsockname
  | "getpeername" -> Some S.sys_getpeername
  | "socketpair" -> Some S.sys_socketpair
  | "setsockopt" -> Some S.sys_setsockopt
  | "getsockopt" -> Some S.sys_getsockopt
  | "shutdown" -> Some S.sys_shutdown
  | "ptrace" -> Some S.sys_ptrace
  | "recvmmsg" -> Some S.sys_recvmmsg
  | "sendmmsg" -> Some S.sys_sendmmsg
  | "process_vm_readv" -> Some S.sys_process_vm_readv
  | "process_vm_writev" -> Some S.sys_process_vm_writev
  | "request_key" -> Some S.sys_request_key
  | "accept4" -> Some S.sys_accept4
  | "io_uring_setup" -> Some S.sys_io_uring_setup
  | "io_uring_enter" -> Some S.sys_io_uring_enter
  | "io_uring_register" -> Some S.sys_io_uring_register
  | _ -> None

(* Rule map construction with BTreeMap semantics: inserting a
   syscall number that already exists REPLACES its rules (last
   add_syscall_rules wins), and iteration is ascending by number.
   Codex_seccomp.expand_x32 preserves insertion order; this is the
   canonical map the BPF compiler actually receives. *)
let rule_map_insert map (entry : S.syscall_rules) =
  (entry.nr, entry) :: List.remove_assoc entry.nr map
  |> List.sort (fun (a, _) (b, _) -> compare a b)

let rule_map_of_entries entries =
  List.fold_left rule_map_insert [] entries |> List.map snd

(* add_syscall_rules for one architecture: x86_64 gets the flagged
   native number, plus separate x32 numbers flagged AND unflagged
   (pre-5.4 alias); aarch64 gets only the native number. *)
let expand_for_arch arch entries =
  match arch with
  | Arch_x86_64 -> rule_map_of_entries (S.expand_x32 entries)
  | Arch_aarch64 ->
      entries
      |> List.filter_map (fun (e : S.syscall_rules) ->
             match aarch64_syscall_number e.name with
             | Some nr -> Some { e with nr }
             | None -> None)
      |> rule_map_of_entries
  | Arch_unsupported _ -> []

let filter_for_arch arch ?dangerously_allow_all_unix_sockets mode =
  match arch with
  | Arch_unsupported _ -> Error unsupported_arch_message
  | _ ->
      Ok
        (expand_for_arch arch
           (S.rules_for_mode ?dangerously_allow_all_unix_sockets mode))

(* Filter decision simulation (seccompiler lowering semantics):
   arch mismatch -> match action (Errno EPERM); otherwise the
   first rule whose Dword conditions all hold -> Errno EPERM;
   no rule -> Allow. Dword conditions compare only the low 32
   bits of the argument register, so AF_UNIX|2^32 still reads as
   AF_UNIX. An empty rule list entry is unconditional; an entry
   with zero rules never matches (deny_syscall uses [[]]). *)
type seccomp_decision = Seccomp_allow | Seccomp_errno of int

let simulate_filter ~arch ~call_arch entries ~nr ~args =
  match audit_arch arch with
  | None -> Seccomp_errno S.eperm
  | Some expected when call_arch <> expected -> Seccomp_errno S.eperm
  | Some _ -> (
      match
        List.find_opt (fun (e : S.syscall_rules) -> e.nr = nr) entries
      with
      | None -> Seccomp_allow
      | Some entry ->
          let condition_holds (c : S.condition) =
            let arg =
              if c.arg_index < List.length args then
                List.nth args c.arg_index
              else 0L
            in
            let dword = Int64.logand arg 0xFFFF_FFFFL in
            let value = Int64.logand c.value 0xFFFF_FFFFL in
            match c.op with S.Eq -> dword = value | S.Ne -> dword <> value
          in
          if
            List.exists
              (fun rule -> List.for_all condition_holds rule)
              entry.rules
          then Seccomp_errno S.eperm
          else Seccomp_allow)

(* seccomp_tests.rs invariants as data: request_key is denied in
   every mode except VmSocketRestricted; io_uring trio denied in
   every mode; ptrace/process_vm denied except VmSocketRestricted. *)
let mode_denies_unconditionally mode name =
  let entries = S.rules_for_mode mode in
  List.exists
    (fun (e : S.syscall_rules) -> e.name = name && e.rules = [ [] ])
    entries

(* ================= network domain-allow edges ================= *)

type ip_addr = Ipv4 of (int * int * int * int) | Ipv6 of int list
(* Ipv6: 8 segments *)

let ipv4_to_int32 (a, b, c, d) =
  Int32.logor
    (Int32.shift_left (Int32.of_int a) 24)
    (Int32.logor
       (Int32.shift_left (Int32.of_int b) 16)
       (Int32.logor (Int32.shift_left (Int32.of_int c) 8) (Int32.of_int d)))

let ipv4_in_cidr ip base prefix =
  if prefix = 0 then true
  else
    let mask = Int32.shift_left (-1l) (32 - prefix) in
    Int32.logand (ipv4_to_int32 ip) mask
    = Int32.logand (ipv4_to_int32 base) mask

let ipv4_is_private (a, b, _, _) =
  a = 10 || (a = 172 && b >= 16 && b <= 31) || (a = 192 && b = 168)

let ipv4_is_loopback (a, _, _, _) = a = 127
let ipv4_is_link_local (a, b, _, _) = a = 169 && b = 254
let ipv4_is_unspecified ip = ip = (0, 0, 0, 0)
let ipv4_is_multicast (a, _, _, _) = a >= 224 && a <= 239
let ipv4_is_broadcast ip = ip = (255, 255, 255, 255)

(* policy.rs is_non_public_ipv4: stdlib helpers + CIDR fallbacks
   (this-network, CGNAT, IETF assignments, TEST-NETs, benchmarking,
   reserved). *)
let is_non_public_ipv4 ip =
  ipv4_is_loopback ip || ipv4_is_private ip || ipv4_is_link_local ip
  || ipv4_is_unspecified ip || ipv4_is_multicast ip
  || ipv4_is_broadcast ip
  || ipv4_in_cidr ip (0, 0, 0, 0) 8
  || ipv4_in_cidr ip (100, 64, 0, 0) 10
  || ipv4_in_cidr ip (192, 0, 0, 0) 24
  || ipv4_in_cidr ip (192, 0, 2, 0) 24
  || ipv4_in_cidr ip (198, 18, 0, 0) 15
  || ipv4_in_cidr ip (198, 51, 100, 0) 24
  || ipv4_in_cidr ip (203, 0, 113, 0) 24
  || ipv4_in_cidr ip (240, 0, 0, 0) 4

let ipv6_segments ip =
  match ip with Ipv6 segs -> segs | Ipv4 _ -> []

(* Ipv6Addr::to_ipv4: ::ffff:a.b.c.d and ::a.b.c.d forms. *)
let ipv6_to_ipv4 segs =
  match segs with
  | [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] | [ 0; 0; 0; 0; 0; 0; hi; lo ] ->
      Some (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
  | _ -> None

(* canonical_ip_for_restrictions: NAT64 well-known 64:ff9b::/96
   embeds IPv4 in the last 32 bits; otherwise to_canonical
   (v4-mapped -> v4). Grants/routing keep the original IP. *)
let canonical_ip_for_restrictions = function
  | Ipv4 _ as ip -> ip
  | Ipv6 segs -> (
      match segs with
      | [ 0x64; 0xFF9B; 0; 0; 0; 0; hi; lo ] ->
          Ipv4 (hi lsr 8, hi land 0xFF, lo lsr 8, lo land 0xFF)
      | _ -> (
          match ipv6_to_ipv4 segs with
          | Some (a, b, c, d)
            when List.nth segs 5 = 0xFFFF ->
              Ipv4 (a, b, c, d)
          | _ -> Ipv6 segs))

let ipv6_is_loopback segs = segs = [ 0; 0; 0; 0; 0; 0; 0; 1 ]
let ipv6_is_unspecified segs = List.for_all (( = ) 0) segs

let ipv6_is_multicast segs =
  match segs with s :: _ -> s land 0xFF00 = 0xFF00 | [] -> false

let ipv6_is_unique_local segs =
  match segs with s :: _ -> s land 0xFE00 = 0xFC00 | [] -> false

let ipv6_is_unicast_link_local segs =
  match segs with s :: _ -> s land 0xFFC0 = 0xFE80 | [] -> false

(* is_non_public_ipv6: v4-embedded delegates, 64:ff9b:1::/48 local
   NAT64 is non-public, else loopback/unspecified/multicast/
   unique-local/link-local. *)
let is_non_public_ipv6 segs =
  match ipv6_to_ipv4 segs with
  | Some v4 -> is_non_public_ipv4 v4 || ipv6_is_loopback segs
  | None ->
      (match segs with
       | 0x64 :: 0xFF9B :: 1 :: _ -> true
       | _ -> false)
      || ipv6_is_loopback segs || ipv6_is_unspecified segs
      || ipv6_is_multicast segs || ipv6_is_unique_local segs
      || ipv6_is_unicast_link_local segs

let is_non_public_ip ip =
  match canonical_ip_for_restrictions ip with
  | Ipv4 v4 -> is_non_public_ipv4 v4
  | Ipv6 segs -> is_non_public_ipv6 segs

(* is_private_network_ip: private v4 + CGNAT; v6 via to_ipv4 or
   unique-local. Loopback/link-local keep normal routing. *)
let rec is_private_network_ip = function
  | Ipv4 v4 -> ipv4_is_private v4 || ipv4_in_cidr v4 (100, 64, 0, 0) 10
  | Ipv6 segs -> (
      match ipv6_to_ipv4 segs with
      | Some (a, b, c, d) -> is_private_network_ip (Ipv4 (a, b, c, d))
      | None -> ipv6_is_unique_local segs)

let ip_is_loopback = function
  | Ipv4 v4 -> ipv4_is_loopback v4
  | Ipv6 segs -> ipv6_is_loopback segs

(* numeric_host_address: WHATWG URL IPv4 spellings -- shortened
   (127.1), integer (2130706433), octal (0177.0.0.1), hex
   (0x7f.0.0.1) -- without DNS. Gate: first byte digit and every
   byte hexdigit/dot/x/X, else not numeric. *)
let parse_whatwg_ipv4 host =
  let parts = String.split_on_char '.' host in
  let parts =
    match List.rev parts with
    | "" :: rest when List.length parts > 1 -> List.rev rest
    | _ -> parts
  in
  if parts = [] || List.length parts > 4 then None
  else
    let parse_part s =
      if s = "" then None
      else if
        String.length s >= 2
        && s.[0] = '0'
        && (s.[1] = 'x' || s.[1] = 'X')
      then
        let digits = String.sub s 2 (String.length s - 2) in
        if digits = "" then Some 0L
        else
          try Some (Int64.of_string ("0x" ^ digits)) with _ -> None
      else if String.length s >= 2 && s.[0] = '0' then
        try Some (Int64.of_string ("0o" ^ s)) with _ -> None
      else
        try Some (Int64.of_string s) with _ -> None
    in
    let values = List.map parse_part parts in
    if List.exists Option.is_none values then None
    else
      let values = List.map Option.get values in
      let n = List.length values in
      let last = List.nth values (n - 1) in
      let head = List.filteri (fun i _ -> i < n - 1) values in
      if List.exists (fun v -> v > 255L) head then None
      else if last >= Int64.shift_left 1L (8 * (5 - n)) then None
      else
        let addr =
          List.fold_left
            (fun acc (i, v) ->
              Int64.logor acc (Int64.shift_left v (8 * (3 - i))))
            last
            (List.mapi (fun i v -> (i, v)) head)
        in
        Some
          ( Int64.to_int (Int64.shift_right_logical addr 24) land 0xFF,
            Int64.to_int (Int64.shift_right_logical addr 16) land 0xFF,
            Int64.to_int (Int64.shift_right_logical addr 8) land 0xFF,
            Int64.to_int addr land 0xFF )

let numeric_host_address host =
  let host = Option.value (D.unscoped_ip_literal host) ~default:host in
  (* policy.rs: std IpAddr parse first (round 58: the IPv6 arm
     was missing, so "::1" / "fe80::1" were not numeric hosts),
     then the WHATWG numeric IPv4 spellings behind the gate. *)
  match D.parse_ip_addr host with
  | Some (D.Ipv4_addr (a, b, c, d)) -> Some (Ipv4 (a, b, c, d))
  | Some (D.Ipv6_addr segs) -> Some (Ipv6 segs)
  | None ->
      if
        host = ""
        || not (host.[0] >= '0' && host.[0] <= '9')
        || not
             (String.for_all
                (fun c ->
                  (c >= '0' && c <= '9')
                  || (c >= 'a' && c <= 'f')
                  || (c >= 'A' && c <= 'F')
                  || c = '.' || c = 'x' || c = 'X')
                host)
      then None
      else
        match parse_whatwg_ipv4 host with
        | Some (a, b, c, d) -> Some (Ipv4 (a, b, c, d))
        | None -> None

let trim_trailing_dots s =
  let rec go s =
    if s <> "" && s.[String.length s - 1] = '.' then
      go (String.sub s 0 (String.length s - 1))
    else s
  in
  go s

(* is_loopback_host / is_local_literal / is_default_proxy_bypass:
   localhost spellings are exact after normalization (trailing
   dot + case), never suffix matches -- except the NO_PROXY
   bypass, which also matches *.localhost. *)
(* policy.rs is_loopback_host / is_local_literal /
   is_default_proxy_bypass_host all consult std IpAddr parse
   only: the numeric WHATWG spellings ("2130706433", "127.1")
   deliberately do not qualify here (round 58: the earlier
   numeric_host_address routing made them loopback/local/
   bypass, and "::1" missed the NO_PROXY bypass entirely).
   is_loopback_host takes an already-normalized Host;
   is_local_literal does not normalize; the bypass normalizes. *)
let std_ip host =
  match D.parse_ip_addr host with
  | Some (D.Ipv4_addr quad) -> Some (Ipv4 quad)
  | Some (D.Ipv6_addr segs) -> Some (Ipv6 segs)
  | None -> None

let is_loopback_host host =
  let host = D.normalize_host host in
  let unscoped = Option.value (D.unscoped_ip_literal host) ~default:host in
  if host = "localhost" then true
  else
    match std_ip unscoped with
    | Some ip -> ip_is_loopback ip
    | None -> false

let is_local_literal host =
  let unscoped = Option.value (D.unscoped_ip_literal host) ~default:host in
  host = "localhost"
  ||
  match std_ip unscoped with
  | Some ip -> is_non_public_ip ip
  | None -> false

let is_default_proxy_bypass_host host =
  let host = D.normalize_host host in
  match std_ip host with
  | Some (Ipv4 v4) -> v4 = (127, 0, 0, 1) || ipv4_is_private v4
  | Some (Ipv6 segs) -> ipv6_is_loopback segs
  | None ->
      host = "localhost"
      || (String.length host > 10
          && String.sub host (String.length host - 10) 10 = ".localhost")

(* DomainPattern constraint algebra (policy.rs): **. apex+subs,
   *. subs-only, exact. allows() is pattern-vs-pattern inclusion
   for constraint comparisons, distinct from host matching. *)
type domain_pattern =
  | Apex_and_subdomains of string
  | Subdomains_only of string
  | Exact_domain of string

let normalize_domain domain =
  String.lowercase_ascii (trim_trailing_dots domain)

let domain_eq a b = normalize_domain a = normalize_domain b

let is_subdomain_or_equal child parent =
  let child = normalize_domain child and parent = normalize_domain parent in
  child = parent
  || (String.length child > String.length parent
      && String.sub child
           (String.length child - String.length parent - 1)
           (String.length parent + 1)
         = "." ^ parent)

let is_strict_subdomain child parent =
  normalize_domain child <> normalize_domain parent
  && is_subdomain_or_equal child parent

(* policy.rs parse_domain_for_constraints (round 80: this copy
   only normalized, so a junk spelling like "foo bar.example.com"
   or "a/b.example.com" read as a subdomain of a managed
   **.example.com pattern and passed the constraint subset check
   where UrlHost::parse fails upstream and the domain collapses
   to empty; bracketed IPv6 also never matched its unbracketed
   spelling).  Trim, strip trailing dots, unwrap brackets,
   keep */?/% spellings verbatim, otherwise the UrlHost subset:
   WHATWG IPv4 (an ends-in-number host that is not a valid IPv4
   spelling fails), IPv6 literal, forbidden host code points
   fail to empty, else the lowercased domain. *)
let parse_domain_for_constraints domain =
  let domain = trim_trailing_dots (E.trim domain) in
  if domain = "" then ""
  else
    let host =
      if
        String.length domain >= 2
        && domain.[0] = '['
        && domain.[String.length domain - 1] = ']'
      then String.sub domain 1 (String.length domain - 2)
      else domain
    in
    if
      String.contains host '*' || String.contains host '?'
      || String.contains host '%'
    then domain
    else
      match parse_whatwg_ipv4 host with
      | Some (a, b, c, d) -> Printf.sprintf "%d.%d.%d.%d" a b c d
      | None -> (
          match D.parse_ip_addr host with
          (* UrlHost Display brackets IPv6 literals. *)
          | Some (D.Ipv6_addr segs) ->
              "[" ^ D.ipv6_to_string segs ^ "]"
          | Some ip -> D.ip_to_string ip
          | None ->
              let last_label =
                match List.rev (String.split_on_char '.' host) with
                | last :: _ -> last
                | [] -> ""
              in
              let ends_in_number =
                last_label <> ""
                && (String.for_all
                      (fun ch -> ch >= '0' && ch <= '9')
                      last_label
                    || (String.length last_label >= 2
                        && last_label.[0] = '0'
                        && (last_label.[1] = 'x' || last_label.[1] = 'X')
                        && String.for_all
                             (fun ch ->
                               (ch >= '0' && ch <= '9')
                               || (ch >= 'a' && ch <= 'f')
                               || (ch >= 'A' && ch <= 'F'))
                             (String.sub last_label 2
                                (String.length last_label - 2))))
              in
              if
                ends_in_number
                || String.exists
                     (fun ch ->
                       List.mem ch
                         [ '\000'; '\t'; '\n'; '\r'; ' '; '#'; '/';
                           ':'; '<'; '>'; '?'; '@'; '['; '\\'; ']';
                           '^'; '|' ])
                     host
              then ""
              else String.lowercase_ascii host)

let parse_domain_pattern_for_constraints input =
  let input = E.trim input in
  if input = "" then Exact_domain ""
  else if String.length input >= 3 && String.sub input 0 3 = "**." then
    Apex_and_subdomains
      (parse_domain_for_constraints
         (String.sub input 3 (String.length input - 3)))
  else if String.length input >= 2 && String.sub input 0 2 = "*." then
    Subdomains_only
      (parse_domain_for_constraints
         (String.sub input 2 (String.length input - 2)))
  else Exact_domain (parse_domain_for_constraints input)

let domain_pattern_allows pattern candidate =
  match (pattern, candidate) with
  | Exact_domain domain, Exact_domain candidate ->
      domain_eq candidate domain
  | Exact_domain _, _ -> false
  | Subdomains_only domain, Exact_domain candidate ->
      is_strict_subdomain candidate domain
  | Subdomains_only domain, Subdomains_only candidate ->
      is_subdomain_or_equal candidate domain
  | Subdomains_only domain, Apex_and_subdomains candidate ->
      is_strict_subdomain candidate domain
  | Apex_and_subdomains domain, Exact_domain candidate ->
      is_subdomain_or_equal candidate domain
  | Apex_and_subdomains domain, Subdomains_only candidate ->
      is_subdomain_or_equal candidate domain
  | Apex_and_subdomains domain, Apex_and_subdomains candidate ->
      is_subdomain_or_equal candidate domain

(* connect_policy.rs DialPolicy::for_target: port must match;
   names compare case-insensitively ignoring the DNS root dot
   (MITM may drop it); a SOCKS5 name that is an IPv4 literal
   matches the rebuilt IP authority, never a DNS answer. *)
type dial_host = Dial_name of string | Dial_address of ip_addr
type dial_protocol = Dial_http | Dial_https | Dial_socks5_tcp | Dial_socks5_udp

let dial_policy_matches ~policy_host ~policy_port ~protocol ~target_host
    ~target_port =
  policy_port = target_port
  &&
  match (policy_host, target_host) with
  | Dial_name a, Dial_name b ->
      String.lowercase_ascii (trim_trailing_dots a)
      = String.lowercase_ascii (trim_trailing_dots b)
  | Dial_name name, Dial_address (Ipv4 v4)
    when protocol = Dial_socks5_tcp -> (
      match D.parse_ipv4 (trim_trailing_dots name) with
      | Some literal -> literal = v4
      | None -> false)
  | a, b -> a = b

(* is_non_public_target / target_matches_non_public_addr *)
let is_non_public_target = function
  | Dial_address ip -> is_non_public_ip ip
  | Dial_name name ->
      String.lowercase_ascii (trim_trailing_dots name) = "localhost"

let target_matches_non_public_addr host addr =
  match host with
  | Dial_address ip -> ip = addr
  | Dial_name name ->
      String.lowercase_ascii (trim_trailing_dots name) = "localhost"
      && ip_is_loopback addr

(* allows_non_public_target decision: local binding enabled ->
   allow; else the dialed address must be the literal/localhost
   target itself AND host policy must allow it. A hostname that
   merely resolves to a private address is never allowed here. *)
let allows_non_public_target ~allow_local_binding ~target_host ~addr
    ~host_policy_allows =
  if allow_local_binding then true
  else if not (target_matches_non_public_addr target_host addr) then false
  else host_policy_allows

(* TargetCheckedStreamConnector::connect gate + attempts bits:
   BLOCKED=1, DIALED=2; the audit/ResolvedTargetsDenied arm fires
   only when every attempt was blocked (attempts == BLOCKED) and
   a dial policy was present. *)
let attempts_blocked = 1
let attempts_dialed = 2

let dial_attempt_blocked ~resolved_target_blocked ~addr
    ~allows_non_public =
  resolved_target_blocked
  || (is_non_public_ip addr && not allows_non_public)

let resolved_targets_denied ~attempts ~has_dial_policy ~connect_failed =
  connect_failed && attempts = attempts_blocked && has_dial_policy

let resolved_targets_denied_message =
  "all resolved addresses were blocked by network policy"

let network_target_rejected_message = "network target rejected by policy"

(* ================= execpolicy managed-requirement edges ================= *)

(* Decision Ord upstream: Allow < Prompt < PromptUser < Forbidden
   (derived order in decision.rs); can_weaken compares >=. *)
let decision_rank = function
  | E.Allow -> 0
  | E.Prompt -> 1
  | E.Prompt_user -> 2
  | E.Forbidden -> 3

let contains_prefix_rule (policy : E.policy) program (rule : E.prefix_rule) =
  List.exists
    (fun (candidate : E.prefix_rule) ->
      candidate.pattern.first = program && candidate = rule)
    policy.E.rules

(* can_weaken_fallback: an exact-path rule weaker than a managed
   basename fallback weakens it iff their argument constraints
   overlap at every position and no protecting path rule covers
   every spelling in the overlap. Where both constrain an
   argument, case-sensitive spellings are the overlap source when
   available; a missing token leaves the other unrestricted. For
   a folded (canonical) overlap, an exact spelling proves
   coverage only for ASCII tokens without letters. *)
let can_weaken_fallback (exact : E.prefix_rule) (fallback : E.prefix_rule)
    path_rules =
  if decision_rank exact.decision >= decision_rank fallback.decision then
    false
  else
    let exact_pat = exact.pattern and fallback_pat = fallback.pattern in
    let length =
      max (List.length exact_pat.rest) (List.length fallback_pat.rest)
    in
    let overlap_at i =
      let source, filter =
        if
          i >= List.length exact_pat.rest
          || (i < List.length fallback_pat.rest
              && exact_pat.canonical_matching
              && not fallback_pat.canonical_matching)
        then (fallback_pat, exact_pat)
        else (exact_pat, fallback_pat)
      in
      match List.nth_opt source.rest i with
      | None -> []
      | Some token ->
          E.pattern_token_alternatives token
          |> List.filter_map (fun arg ->
                 let matches =
                   match List.nth_opt filter.rest i with
                   | None -> true
                   | Some filter_token ->
                       List.exists
                         (fun alt -> E.tokens_equal filter alt arg)
                         (E.pattern_token_alternatives filter_token)
                 in
                 if matches then
                   Some (arg, source.canonical_matching)
                 else None)
    in
    let rec any_empty i =
      i < length && (overlap_at i = [] || any_empty (i + 1))
    in
    if any_empty 0 then false
    else
      not
        (List.exists
           (fun (rule : E.prefix_rule) ->
             decision_rank rule.decision
             >= decision_rank fallback.decision
             && ((not exact_pat.canonical_matching)
                 || rule.pattern.canonical_matching)
             && List.length rule.pattern.rest <= length
             && List.for_all
                  (fun (i, token) ->
                    List.for_all
                      (fun (arg, insensitive) ->
                        let needs_fold =
                          insensitive
                          && ((not
                                 (String.for_all
                                    (fun c -> Char.code c < 0x80)
                                    arg))
                              || String.exists
                                   (fun c ->
                                     (c >= 'a' && c <= 'z')
                                     || (c >= 'A' && c <= 'Z'))
                                   arg)
                        in
                        ((not needs_fold)
                         || rule.pattern.canonical_matching)
                        && List.exists
                             (fun alt ->
                               E.tokens_equal rule.pattern alt arg)
                             (E.pattern_token_alternatives token))
                      (overlap_at i))
                  (List.mapi (fun i t -> (i, t)) rule.pattern.rest))
           path_rules)

(* preserves_managed_requirements: host-executable declarations
   identical; every managed prefix rule present; no exact-path
   rule (including differently-cased canonical spellings) can
   weaken a managed basename fallback; every managed network
   denial still denied after compiled-domain folding. *)
let preserves_managed_requirements (snapshot : E.policy) (managed : E.policy) =
  let host_executables_equal =
    List.sort compare snapshot.E.host_executables_by_name
    = List.sort compare managed.E.host_executables_by_name
  in
  if not host_executables_equal then false
  else if
    List.exists
      (fun (rule : E.prefix_rule) ->
        not (contains_prefix_rule snapshot rule.pattern.first rule))
      managed.rules
  then false
  else
    let programs =
      snapshot.rules
      |> List.map (fun (r : E.prefix_rule) -> r.pattern.first)
      |> List.sort_uniq String.compare
    in
    let weakens =
      List.exists
        (fun program ->
          (* Upstream passes the snapshot program key through
             AbsolutePathBuf::try_from, which absolutizes
             relative and home-relative spellings against the
             cwd; only an unreadable cwd skips the key.  A
             relative spelling such as "bin/git" therefore
             still shadows the managed basename fallback. *)
          match E.absolutize_path_opt program with
          | None -> false
          | Some path ->
            let path_rules =
              List.filter
                (fun (r : E.prefix_rule) -> r.pattern.first = program)
                snapshot.rules
            in
            (* Differently-cased canonical path shadowing a managed
               basename. *)
            let canonical_shadow =
              List.exists
                (fun (r : E.prefix_rule) -> r.pattern.canonical_matching)
                path_rules
              &&
              match E.executable_path_lookup_key path with
              | None -> false
              | Some name ->
                  List.exists
                    (fun (fallback : E.prefix_rule) ->
                      E.canonical_key fallback.pattern.first
                      = E.canonical_key name
                      && List.exists
                           (fun (rule : E.prefix_rule) ->
                             rule.pattern.canonical_matching
                             && (not
                                   (contains_prefix_rule managed
                                      rule.pattern.first rule))
                             && can_weaken_fallback rule fallback
                                  path_rules)
                           path_rules)
                    managed.rules
            in
            let host_fallback =
              match E.executable_path_lookup_key path with
              | None -> false
              | Some basename -> (
                  match
                    List.assoc_opt basename
                      managed.host_executables_by_name
                  with
                  | Some paths
                    when not
                           (List.mem path
                              (List.filter_map E.absolutize_path_opt
                                 paths)) ->
                      false
                  | _ ->
                      (* host_executable_rules retain: canonical
                         rules under a different name keep their
                         own declaration restriction. *)
                      let fallbacks =
                        List.filter
                          (fun (rule : E.prefix_rule) ->
                            rule.pattern.first = basename
                            ||
                            match
                              List.assoc_opt
                                (E.executable_lookup_key
                                   rule.pattern.first)
                                managed.host_executables_by_name
                            with
                            | None -> true
                            | Some paths ->
                                List.mem path
                                  (List.filter_map E.absolutize_path_opt
                                     paths))
                          (E.candidates managed basename)
                      in
                      List.exists
                        (fun (rule : E.prefix_rule) ->
                          (not
                             (contains_prefix_rule managed program rule))
                          && List.exists
                               (fun fallback ->
                                 can_weaken_fallback rule fallback
                                   path_rules)
                               fallbacks)
                        path_rules)
            in
            canonical_shadow || host_fallback)
        programs
    in
    if weakens then false
    else
      let _, required_denials = E.compiled_network_domains managed in
      let _, snapshot_denials = E.compiled_network_domains snapshot in
      List.for_all (fun host -> List.mem host snapshot_denials)
        required_denials

(* shlex split exactness: comments are not special; inside double
   quotes only quote/backslash escapes are processed, other
   backslashes stay literal. Byte-exact variant for examples. *)
let shlex_split_exact raw =
  let words = ref [] in
  let word = Buffer.create 16 in
  let in_word = ref false in
  let flush () =
    if !in_word then begin
      words := !words @ [ Buffer.contents word ];
      Buffer.clear word;
      in_word := false
    end
  in
  let n = String.length raw in
  let i = ref 0 in
  let ok = ref true in
  while !i < n && !ok do
    match raw.[!i] with
    | ' ' | '\t' | '\n' | '\r' ->
        flush ();
        incr i
    | '\'' ->
        in_word := true;
        incr i;
        while !i < n && raw.[!i] <> '\'' do
          Buffer.add_char word raw.[!i];
          incr i
        done;
        if !i >= n then ok := false else incr i
    | '"' ->
        in_word := true;
        incr i;
        while !i < n && raw.[!i] <> '"' do
          if
            raw.[!i] = '\\' && !i + 1 < n
            && (raw.[!i + 1] = '"' || raw.[!i + 1] = '\\')
          then incr i;
          Buffer.add_char word raw.[!i];
          incr i
        done;
        if !i >= n then ok := false else incr i
    | '\\' ->
        if !i + 1 >= n then ok := false
        else begin
          in_word := true;
          Buffer.add_char word raw.[!i + 1];
          i := !i + 2
        end
    | c ->
        in_word := true;
        Buffer.add_char word c;
        incr i
  done;
  flush ();
  if !ok then Some !words else None

(* ================= dangerous-command precision ================= *)

(* is_dangerous_command.rs test table as classification data:
   forced-rm spellings, wrapper depth boundary (8 nested env
   wrappers still classify, 9 fail closed as Other), and the
   non-literal negatives. The classifier itself lives in
   Codex_dangerous_command; this table pins the precision
   contract for the integrator's differential run. *)
module Dc = Codex_dangerous_command

let dangerous_precision_cases :
    (string list * Dc.dangerous_command_match option) list =
  [ ([ "rm"; "-rf"; "/" ], Some Dc.Forced_rm);
    ([ "rm"; "-f"; "/" ], Some Dc.Forced_rm);
    ([ "/bin/rm"; "-fr"; "/tmp/example" ], Some Dc.Forced_rm);
    ([ "rm"; "-r"; "-f"; "/tmp/example" ], Some Dc.Forced_rm);
    ([ "rm"; "--force"; "/tmp/example" ], Some Dc.Forced_rm);
    ([ "rm"; "/tmp/example"; "-f" ], Some Dc.Forced_rm);
    ([ "sudo"; "rm"; "-rf"; "/tmp/example" ], Some Dc.Forced_rm);
    ( [ "env"; "TARGET=/tmp/example"; "rm"; "-rf"; "/tmp/example" ],
      Some Dc.Forced_rm );
    ([ "rm"; "-r"; "/tmp/example" ], None);
    ([ "rm"; "--"; "-f" ], None);
    ([ "env"; "TARGET=/tmp/example"; "rm"; "-r"; "/tmp/example" ], None);
    ( [ "bash"; "-lc"; "printf x | rm -rf /tmp/example" ],
      Some Dc.Forced_rm );
    ( [ "bash"; "-lc"; "echo 'rm -rf /tmp/example'" ], None );
    ( [ "bash"; "-lc"; "cmd=rm; $cmd -rf /tmp/example" ], None );
    ( [ "bash"; "-lc"; "trap 'rm -rf /tmp/example' EXIT" ],
      Some Dc.Forced_rm );
    ( [ "bash"; "-lc"; "trap 'echo rm -rf /tmp/example' EXIT" ], None ) ]

let dangerous_wrapper_depth_case depth =
  List.init depth (fun _ -> "env") @ [ "rm"; "-rf"; "/tmp/example" ]

(* rm force detection boundary: -- stops option scanning; a long
   flag merely containing f (--force-with-...) is not force; a
   short cluster containing f is. *)
let rm_force_boundary_cases =
  [ ([ "--force" ], true);
    ([ "--force-with-lease" ], false);
    ([ "-rf" ], true);
    ([ "--"; "-f" ], false);
    ([ "-f"; "--" ], true);
    ([ "file-f" ], false);
    ([ "-" ], false) ]

(* ================= platform spawn argv0 / fd protocol ================= *)

(* linux_pid_namespace.rs: isolate (default) vs inherit. *)
type linux_pid_namespace = Pid_isolate | Pid_inherit

let linux_pid_namespace_of_string = function
  | "isolate" -> Ok Pid_isolate
  | "inherit" -> Ok Pid_inherit
  | _ -> Error "expected 'isolate' or 'inherit'"

let linux_pid_namespace_inherit = function
  | Pid_isolate -> false
  | Pid_inherit -> true

(* fd_mount.rs verify_fd_mounts: each FD:DEST marker is claimed
   exactly once, descriptor must be > STDERR, destination
   absolute, and the descriptor identity must equal the
   destination's symlink_metadata identity; the descriptor is
   closed immediately after verification. Error wording verbatim
   with io error kinds. *)
type fd_mount_error_kind = Fd_invalid_input | Fd_permission_denied

let parse_fd_mount_marker marker =
  match String.index_opt marker ':' with
  | None ->
      Error
        ( Fd_invalid_input,
          Printf.sprintf
            "descriptor-backed mount must contain FD:DEST: %S" marker )
  | Some colon ->
      let descriptor_text = String.sub marker 0 colon in
      let destination =
        String.sub marker (colon + 1) (String.length marker - colon - 1)
      in
      (match int_of_string_opt descriptor_text with
       | None ->
           Error
             ( Fd_invalid_input,
               Printf.sprintf
                 "descriptor-backed mount has an invalid descriptor: %S"
                 marker )
       | Some descriptor ->
           if descriptor <= 2 then
             Error
               ( Fd_invalid_input,
                 Printf.sprintf
                   "descriptor-backed mount cannot use a standard \
                    descriptor: %d"
                   descriptor )
           else if not (Codex_sandbox_policy.is_absolute destination)
           then
             Error
               ( Fd_invalid_input,
                 Printf.sprintf
                   "descriptor-backed mount destination must be \
                    absolute: %s"
                   destination )
           else Ok (descriptor, destination))

let verify_fd_mount_markers markers ~identity_of_fd ~identity_of_dest =
  let claimed = ref [] in
  let rec go = function
    | [] -> Ok ()
    | marker :: rest -> (
        match parse_fd_mount_marker marker with
        | Error _ as e -> e
        | Ok (descriptor, destination) ->
            if List.mem descriptor !claimed then
              Error
                ( Fd_invalid_input,
                  Printf.sprintf
                    "descriptor-backed mount reuses descriptor %d"
                    descriptor )
            else begin
              claimed := descriptor :: !claimed;
              match
                (identity_of_fd descriptor, identity_of_dest destination)
              with
              | Some a, Some b when a = b -> go rest
              | _ ->
                  Error
                    ( Fd_permission_denied,
                      Printf.sprintf
                        "descriptor-backed mount does not match its \
                         destination: %s"
                        destination )
            end)
  in
  go markers

(* exec_util.rs: argv_to_cstrings panics on an interior NUL with
   the CString error; make_files_inheritable clears FD_CLOEXEC
   per preserved file, panicking with the fd number on fcntl
   failure. Decision shapes: *)
let argv_cstring_error argv =
  List.find_map
    (fun arg ->
      if String.contains arg '\000' then
        Some
          (Printf.sprintf
             "failed to convert argv to CString: nul byte found in \
              provided data at position: %d"
             (String.index arg '\000'))
      else None)
    argv

let clear_cloexec_error ~fd ~stage ~message =
  Printf.sprintf
    "failed to %s fd flags for preserved bubblewrap file descriptor \
     %d: %s"
    stage fd message

(* inner_exe.rs pin_if_visible: Hidden proc access never pins;
   Fresh always uses /proc/self/fd/<fd>; Inherited only when the
   fd path and the opened exe share identity. The splice rewrites
   argv[separator+1] and inserts --inner-exe-fd=<fd> after it; a
   missing "--" separator is "missing inner command". *)
type pin_decision = Pin_use_fd | Pin_keep_path

let pin_if_visible_decision proc_access ~fd_path_identity ~exe_identity =
  match proc_access with
  | Codex_mount_planner.Proc_hidden -> Pin_keep_path
  | Codex_mount_planner.Proc_fresh -> Pin_use_fd
  | Codex_mount_planner.Proc_inherited ->
      if
        fd_path_identity <> None && fd_path_identity = exe_identity
      then Pin_use_fd
      else Pin_keep_path

let splice_inner_exe_fd argv fd =
  let rec find_separator i = function
    | [] -> None
    | "--" :: _ -> Some i
    | _ :: rest -> find_separator (i + 1) rest
  in
  match find_separator 0 argv with
  | None -> Error "missing inner command"
  | Some separator ->
      if separator + 1 >= List.length argv then
        Error "missing inner command"
      else
        Ok
          (List.mapi
             (fun i arg ->
               if i = separator + 1 then
                 Printf.sprintf "/proc/self/fd/%d" fd
               else arg)
             argv
          |> fun argv ->
          List.filteri (fun i _ -> i <= separator + 1) argv
          @ [ Printf.sprintf "--inner-exe-fd=%d" fd ]
          @ List.filteri (fun i _ -> i > separator + 1) argv)

(* argv0 helper protocol registration (linux_run_main dispatch):
   the helper is entered when argv0 basename is
   codex-linux-sandbox, or argv0 is /proc/self/fd/<fd> with a
   matching --inner-exe-fd=<fd> before "--". Predicates live in
   Codex_linux_sandbox; the protocol constants are pinned here. *)
let linux_sandbox_argv0 = "codex-linux-sandbox"
let inner_exe_fd_flag_prefix = "--inner-exe-fd="
let verify_fd_mount_flag = "--verify-fd-mount"

(* ================= seatbelt / windows P2 registration ================= *)

(* seatbelt_daemon.rs protection_policy: literal+subpath deny for
   the daemon directory (file read/write + unix-socket outbound),
   then file-write-unlink deny for every ancestor directory so
   the subtree cannot be relocated. JSON-quoted paths. Emitted
   after all grants. (P2 OCCX-057; wording/shape only on Linux.) *)
let json_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let seatbelt_daemon_protection_policy directory =
  let quoted = json_quote directory in
  let head =
    Printf.sprintf
      "(deny file-read* file-write* (literal %s) (subpath %s))\n\
       (deny network-outbound (remote unix-socket (subpath %s)))"
      quoted quoted quoted
  in
  let ancestors =
    Codex_mount_planner.ancestors directory |> List.tl
  in
  head
  :: List.map
       (fun ancestor ->
         Printf.sprintf
           "(deny file-write-unlink (require-all (vnode-type \
            DIRECTORY) (literal %s)))"
           (json_quote ancestor))
       ancestors
  |> String.concat "\n"

(* seatbelt_scratch.rs: physical scratch paths (trusted system
   aliases resolved) and read roots excluding every unreadable
   root, no protected metadata names. *)
let seatbelt_scratch_paths = [ "/private/tmp"; "/private/var/tmp" ]

let seatbelt_scratch_read_roots ~unreadable_roots =
  List.map
    (fun root -> (root, unreadable_roots, ([] : string list)))
    seatbelt_scratch_paths

(* windows_mxc.rs registration: report bits Availability=1,
   Used=2, Changed=4, each reported once per process; metric
   names/outcomes and the missing-executable wording. Session
   spawn stays P2 (OCCX-058). *)
type mxc_report = Mxc_availability | Mxc_used | Mxc_changed

let mxc_report_bit = function
  | Mxc_availability -> 1
  | Mxc_used -> 2
  | Mxc_changed -> 4

let mxc_metric_name = function
  | Mxc_availability -> "codex.windows_mxc.available"
  | Mxc_used -> "codex.windows_mxc.parents"
  | Mxc_changed -> "codex.windows_mxc.parents_changed"

let mxc_helper_metadata_metric = "codex.windows_mxc.helper_metadata"

let mxc_helper_metadata_outcome = function
  | Some true -> "same"
  | Some false -> "changed"
  | None -> "unknown"

let mxc_missing_executable_error = "missing Codex executable path"

(* P2 platform registry: what remains platform execution, not
   semantics, after this round. *)
let p2_platform_registry =
  [ ("seatbelt session spawn (/usr/bin/sandbox-exec)", "OCCX-057");
    ("windows restricted-token/elevated session spawn", "OCCX-058");
    ("MXC native PSEC create/close probe + session", "OCCX-058");
    ("tree-sitter grammar binding (bash/PowerShell CST)", "registered");
    ("network-proxy listener/TLS/MITM executor", "OCCX-054/067") ]
