(* macOS Seatbelt + Windows sandbox backends: types and policy
   shapes (P2 platform-deferred, PLAN 8-7 / OCCX-057 / OCCX-058).

   Upstream: codex-rs/sandboxing/src/{seatbelt.rs,
   seatbelt_credential_files.rs, seatbelt_daemon.rs,
   seatbelt_scratch.rs, seatbelt_base_policy.sbpl,
   seatbelt_network_policy.sbpl,
   seatbelt_preferences_policy.sbpl,
   seatbelt_read_only_platform_defaults.sbpl, windows.rs,
   windows_mxc.rs}. Baseline: openai/codex HEAD 52baeae.

   Per the P2 registration rule this module transcribes the
   semantic surface only: profile/policy types, the SBPL policy
   templates verbatim, the pure policy-text builders (network,
   unix-socket, access roots, unreadable-glob regex translation,
   daemon protection, credential-file protection) and the
   Windows filesystem-overrides decision logic over the resolved
   -permissions projection. Actually spawning sandbox-exec /
   restricted-token / MXC sessions is platform execution and
   stays registered for the P2 platform pass; nothing here runs
   on Linux. ResolvedFileSystemPermissions / PermissionProfile
   typed forms are the protocol line's (CONTRACT section 1);
   [resolved_permissions] below is the projection consumed.

   ococ reuse: none applicable -- ococ has no Seatbelt/Windows
   sandbox (permission.ml is the approval popup). *)

(* ---- seatbelt.rs constants + SBPL templates (verbatim) ---- *)

let macos_path_to_seatbelt_executable = "/usr/bin/sandbox-exec"

let macos_seatbelt_tls_trust_policy =
  "(allow mach-lookup (global-name \"com.apple.TrustEvaluationAgent\"))\n"

let macos_seatbelt_base_policy = {|(version 1)

; inspired by Chrome's sandbox policy:
; https://source.chromium.org/chromium/chromium/src/+/main:sandbox/policy/mac/common.sb;l=273-319;drc=7b3962fe2e5fc9e2ee58000dc8fbf3429d84d3bd
; https://source.chromium.org/chromium/chromium/src/+/main:sandbox/policy/mac/renderer.sb;l=64;drc=7b3962fe2e5fc9e2ee58000dc8fbf3429d84d3bd

; start with closed-by-default
(deny default)

; child processes inherit the policy of their parent
(allow process-exec)
(allow process-fork)
(allow signal (target same-sandbox))

; process-info
(allow process-info* (target same-sandbox))

(allow file-write-data
  (require-all
    (path "/dev/null")
    (vnode-type CHARACTER-DEVICE)))

; sysctls permitted.
(allow sysctl-read
  (sysctl-name "hw.activecpu")
  (sysctl-name "hw.busfrequency_compat")
  (sysctl-name "hw.byteorder")
  (sysctl-name "hw.cacheconfig")
  (sysctl-name "hw.cachelinesize_compat")
  (sysctl-name "hw.cpufamily")
  (sysctl-name "hw.cpufrequency_compat")
  (sysctl-name "hw.cputype")
  (sysctl-name "hw.l1dcachesize_compat")
  (sysctl-name "hw.l1icachesize_compat")
  (sysctl-name "hw.l2cachesize_compat")
  (sysctl-name "hw.l3cachesize_compat")
  (sysctl-name "hw.logicalcpu_max")
  (sysctl-name "hw.machine")
  (sysctl-name "hw.model")
  (sysctl-name "hw.memsize")
  (sysctl-name "hw.ncpu")
  (sysctl-name "hw.nperflevels")
  ; Chrome locks these CPU feature detection down a bit more tightly,
  ; but mostly for fingerprinting concerns which isn't an issue for codex.
  (sysctl-name-prefix "hw.optional.arm.")
  (sysctl-name-prefix "hw.optional.armv8_")
  (sysctl-name "hw.packages")
  (sysctl-name "hw.pagesize_compat")
  (sysctl-name "hw.pagesize")
  (sysctl-name "hw.physicalcpu")
  (sysctl-name "hw.physicalcpu_max")
  (sysctl-name "hw.logicalcpu")
  (sysctl-name "hw.cpufrequency")
  (sysctl-name "hw.tbfrequency_compat")
  (sysctl-name "hw.vectorunit")
  (sysctl-name "machdep.cpu.brand_string")
  (sysctl-name "kern.argmax")
  (sysctl-name "kern.hostname")
  (sysctl-name "kern.maxfilesperproc")
  (sysctl-name "kern.maxproc")
  (sysctl-name "kern.osproductversion")
  (sysctl-name "kern.osrelease")
  (sysctl-name "kern.ostype")
  (sysctl-name "kern.osvariant_status")
  (sysctl-name "kern.osversion")
  (sysctl-name "kern.secure_kernel")
  ; Python's ProcessPoolExecutor queries this through sysconf(_SC_SEM_NSEMS_MAX).
  (sysctl-name "kern.sysv.semmns")
  (sysctl-name "kern.usrstack64")
  (sysctl-name "kern.version")
  (sysctl-name "sysctl.proc_cputype")
  (sysctl-name "vm.loadavg")
  (sysctl-name-prefix "hw.perflevel")
  (sysctl-name-prefix "kern.proc.pgrp.")
  (sysctl-name-prefix "kern.proc.pid.")
  (sysctl-name-prefix "net.routetable.")
)

; Allow Java to read some CPU info. This is misclassified as a "write" because
; userspace passes a memory buffer to the sysctl, but conceptually it is a read.
(allow sysctl-write
  (sysctl-name "kern.grade_cputype"))

; IOKit
(allow iokit-open
  (iokit-registry-entry-class "RootDomainUserClient")
)

; needed to look up user info, see https://crbug.com/792228
(allow mach-lookup
  (global-name "com.apple.system.opendirectoryd.libinfo")
)

; Needed for python multiprocessing on MacOS for the SemLock
(allow ipc-posix-sem)

; Needed for PyTorch/libomp on macOS to register OpenMP runtimes.
(allow ipc-posix-shm-read-data
  ipc-posix-shm-write-create
  ipc-posix-shm-write-unlink
  (ipc-posix-name-regex #"^/__KMP_REGISTERED_LIB_[0-9]+$"))

(allow mach-lookup
  (global-name "com.apple.PowerManagement.control")
)

; allow openpty()
(allow pseudo-tty)
(allow file-read* file-write* file-ioctl (literal "/dev/ptmx"))
(allow file-read* file-write*
  (require-all
    (regex #"^/dev/ttys[0-9]+")
    (extension "com.apple.sandbox.pty")))
; PTYs created before entering seatbelt may lack the extension; allow ioctl
; on those slave ttys so interactive shells detect a TTY and remain functional.
(allow file-ioctl (regex #"^/dev/ttys[0-9]+"))
|}

let macos_seatbelt_network_policy = {|; when network access is enabled, these policies are added after those in seatbelt_base_policy.sbpl
; proxy-specific allow rules are injected by codex-core based on environment.
; Ref https://source.chromium.org/chromium/chromium/src/+/main:sandbox/policy/mac/network.sb;drc=f8f264d5e4e7509c913f4c60c2639d15905a07e4

; allow only safe AF_SYSTEM sockets used for local platform services.
(allow system-socket
  (require-all
    (socket-domain AF_SYSTEM)
    (socket-protocol 2)
  )
)

(allow mach-lookup
    ; Used by platform helpers that resolve user directory locations.
    (global-name "com.apple.bsd.dirhelper")
    (global-name "com.apple.system.opendirectoryd.membership")

    ; Communicate with the security server for TLS certificate information.
    (global-name "com.apple.SecurityServer")
    (global-name "com.apple.networkd")
    (global-name "com.apple.ocspd")
    (global-name "com.apple.trustd.agent")

    ; Read network configuration.
    (global-name "com.apple.SystemConfiguration.DNSConfiguration")
    (global-name "com.apple.SystemConfiguration.configd")
)

(allow sysctl-read
  (sysctl-name-regex #"^net.routetable")
)
|}

let macos_seatbelt_preferences_policy = {|; Preferences IPC can expose data outside the filesystem read roots.
; Include this policy only when filesystem reads are unrestricted.
(allow ipc-posix-shm-read* (ipc-posix-name-prefix "apple.cfprefs."))
(allow mach-lookup
  (global-name "com.apple.cfprefsd.daemon")
  (global-name "com.apple.cfprefsd.agent")
  (local-name "com.apple.cfprefsd.agent"))
(allow user-preference-read)
|}

let macos_restricted_read_only_platform_defaults = {|; macOS platform defaults included when a split filesystem policy requests `:minimal`.

; Read access to standard system paths
(allow file-read* file-test-existence
  (subpath "/Library/Apple")
  (subpath "/Library/Filesystems/NetFSPlugins")
  (subpath "/Library/Preferences/Logging")
  (subpath "/private/var/db/DarwinDirectory/local/recordStore.data")
  (subpath "/private/var/db/timezone")
  (subpath "/usr/lib")
  (subpath "/usr/share")
  (subpath "/Library/Preferences")
  (subpath "/var/db")
  (subpath "/private/var/db"))

; Map system frameworks + dylibs for loader.
(allow file-map-executable
  (subpath "/Library/Apple/System/Library/Frameworks")
  (subpath "/Library/Apple/System/Library/PrivateFrameworks")
  (subpath "/Library/Apple/usr/lib")
  (subpath "/System/Library/Extensions")
  (subpath "/System/Library/Frameworks")
  (subpath "/System/Library/PrivateFrameworks")
  (subpath "/System/Library/SubFrameworks")
  (subpath "/System/iOSSupport/System/Library/Frameworks")
  (subpath "/System/iOSSupport/System/Library/PrivateFrameworks")
  (subpath "/System/iOSSupport/System/Library/SubFrameworks")
  (subpath "/usr/lib"))

; System Framework and AppKit resources
(allow file-read* file-test-existence
  (subpath "/Library/Apple/System/Library/Frameworks")
  (subpath "/Library/Apple/System/Library/PrivateFrameworks")
  (subpath "/Library/Apple/usr/lib")
  (subpath "/System/Library/Frameworks")
  (subpath "/System/Library/PrivateFrameworks")
  (subpath "/System/Library/SubFrameworks")
  (subpath "/System/iOSSupport/System/Library/Frameworks")
  (subpath "/System/iOSSupport/System/Library/PrivateFrameworks")
  (subpath "/System/iOSSupport/System/Library/SubFrameworks")
  (subpath "/usr/lib"))

; Allow guarded vnodes.
(allow system-mac-syscall (mac-policy-name "vnguard"))

; Determine whether a container is expected.
(allow system-mac-syscall
  (require-all
    (mac-policy-name "Sandbox")
    (mac-syscall-number 67)))

; Allow resolution of standard system symlinks.
(allow file-read-metadata file-test-existence
  (literal "/etc")
  (literal "/tmp")
  (literal "/var")
  (literal "/private/etc/localtime"))

; Allow stat'ing of firmlink parent path components.
(allow file-read-metadata file-test-existence
  (path-ancestors "/System/Volumes/Data/private"))

; Allow processes to get their current working directory.
(allow file-read* file-test-existence
  (literal "/"))

; Allow FSIOC_CAS_BSDFLAGS as alternate chflags.
(allow system-fsctl (fsctl-command FSIOC_CAS_BSDFLAGS))

; Allow access to standard special files.
(allow file-read* file-test-existence
  (literal "/dev/autofs_nowait")
  (literal "/dev/random")
  (literal "/dev/urandom")
  (literal "/private/etc/master.passwd")
  (literal "/private/etc/passwd")
  (literal "/private/etc/protocols")
  (literal "/private/etc/services"))

; Allow null/zero read/write.
(allow file-read* file-test-existence file-write-data
  (literal "/dev/null")
  (literal "/dev/zero"))

; Allow read/write access to the file descriptors.
(allow file-read-data file-test-existence file-write-data
  (subpath "/dev/fd"))

; Provide access to debugger helpers.
(allow file-read* file-test-existence file-write-data file-ioctl
  (literal "/dev/dtracehelper"))

; Allow reading standard config directories.
(allow file-read* (subpath "/etc"))
(allow file-read* (subpath "/private/etc"))

(allow file-read* file-test-existence
  (literal "/System/Library/CoreServices")
  (literal "/System/Library/CoreServices/.SystemVersionPlatform.plist")
  (literal "/System/Library/CoreServices/SystemVersion.plist"))

; Some processes read /var metadata during startup.
(allow file-read-metadata (subpath "/var"))
(allow file-read-metadata (subpath "/private/var"))

; IOKit access for root domain services.
(allow iokit-open
  (iokit-registry-entry-class "RootDomainUserClient"))

; macOS Standard library queries opendirectoryd at startup
(allow mach-lookup (global-name "com.apple.system.opendirectoryd.libinfo"))

; Allow IPC to analytics, logging, trust, and other system agents.
(allow mach-lookup
  (global-name "com.apple.analyticsd")
  (global-name "com.apple.analyticsd.messagetracer")
  (global-name "com.apple.appsleep")
  (global-name "com.apple.bsd.dirhelper")
  (global-name "com.apple.diagnosticd")
  (global-name "com.apple.dt.automationmode.reader")
  (global-name "com.apple.espd")
  (global-name "com.apple.logd")
  (global-name "com.apple.logd.events")
  (global-name "com.apple.secinitd")
  (global-name "com.apple.system.DirectoryService.libinfo_v1")
  (global-name "com.apple.system.logger")
  (global-name "com.apple.system.notification_center")
  (global-name "com.apple.system.opendirectoryd.membership")
  (global-name "com.apple.trustd")
  (global-name "com.apple.trustd.agent")
  (global-name "com.apple.xpc.activity.unmanaged"))

; Allow IPC to the syslog socket for logging.
(allow network-outbound (literal "/private/var/run/syslog"))

; macOS Notifications
(allow ipc-posix-shm-read*
  (ipc-posix-name "apple.shm.notification_center"))

; Regulatory domain support.
(allow file-read*
  (literal "/private/var/db/eligibilityd/eligibility.plist"))

; Audio and power management services.
(allow mach-lookup (global-name "com.apple.audio.audiohald"))
(allow mach-lookup (global-name "com.apple.audio.AudioComponentRegistrar"))
(allow mach-lookup (global-name "com.apple.PowerManagement.control"))

; Allow reading the minimum system runtime so exec works.
(allow file-read-data (subpath "/bin"))
(allow file-read-metadata (subpath "/bin"))
(allow file-read-data (subpath "/sbin"))
(allow file-read-metadata (subpath "/sbin"))
(allow file-read-data (subpath "/usr/bin"))
(allow file-read-metadata (subpath "/usr/bin"))
(allow file-read-data (subpath "/usr/sbin"))
(allow file-read-metadata (subpath "/usr/sbin"))
(allow file-read-data (subpath "/usr/libexec"))
(allow file-read-metadata (subpath "/usr/libexec"))

(allow file-read* (subpath "/Library/Preferences"))
(allow file-read* (subpath "/opt/homebrew/lib"))
(allow file-read* (subpath "/usr/local/lib"))

; Terminal basics and device handles.
(allow file-read* (regex "^/dev/fd/(0|1|2)$"))
(allow file-write* (regex "^/dev/fd/(1|2)$"))
(allow file-read* file-write* (literal "/dev/null"))
(allow file-read* file-write* (literal "/dev/tty"))
(allow file-read-metadata (literal "/dev"))
(allow file-read-metadata (regex "^/dev/.*$"))
(allow file-read-metadata (literal "/dev/stdin"))
(allow file-read-metadata (literal "/dev/stdout"))
(allow file-read-metadata (literal "/dev/stderr"))
(allow file-read-metadata (regex "^/dev/tty[^/]*$"))
(allow file-read-metadata (regex "^/dev/pty[^/]*$"))
(allow file-read* file-write* (regex "^/dev/ttys[0-9]+$"))
(allow file-read* file-write* (literal "/dev/ptmx"))
(allow file-ioctl (regex "^/dev/ttys[0-9]+$"))

; Allow metadata traversal for firmlink parents.
(allow file-read-metadata (literal "/System/Volumes") (vnode-type DIRECTORY))
(allow file-read-metadata (literal "/System/Volumes/Data") (vnode-type DIRECTORY))
(allow file-read-metadata (literal "/System/Volumes/Data/Users") (vnode-type DIRECTORY))

; App sandbox extensions
(allow file-read* (extension "com.apple.app-sandbox.read"))
(allow file-read* file-write* (extension "com.apple.app-sandbox.read-write"))
|}



(* ---- seatbelt.rs types ---- *)

type macos_seatbelt_profile =
  | Process (* default *)
  | Process_with_inherited_terminal
  | File_system_helper

type seatbelt_preparation_error = File_system of string

let seatbelt_preparation_error_to_string = function
  | File_system message -> message

type seatbelt_path_parameter = { name : string; path : string }

type seatbelt_policy = {
  rules : string;
  path_parameters : seatbelt_path_parameter list;
}

let seatbelt_policy_default = { rules = ""; path_parameters = [] }

(* Keep allow-all and allowlist modes disjoint so we don't carry
   ignored state. *)
type unix_domain_socket_policy =
  | Allow_all
  | Restricted of string list

let unix_domain_socket_policy_default = Restricted []

type proxy_policy_inputs = {
  ports : int list;
  has_proxy_config : bool;
  allow_local_binding : bool;
  unix_domain_socket_policy : unix_domain_socket_policy;
}

type managed_network_context = {
  loopback_ports : int list;
  allow_local_binding : bool;
  dangerously_allow_all_unix_sockets : bool;
  allow_unix_sockets : string list;
}

type seatbelt_access_kind = Read | Write
type seatbelt_path_match = Literal | Subpath

type seatbelt_access_root = {
  path_match : seatbelt_path_match;
  root : string;
  excluded_subpaths : string list;
  protected_metadata_names : string list;
}

(* ---- path helpers (AbsolutePathBuf projection) ---- *)

let is_absolute path = String.length path > 0 && path.[0] = '/'

let starts_with path prefix =
  Codex_sandbox_policy.path_starts_with path prefix

let parent_of path =
  (* Path::parent ignores trailing separators: parent of
     /a/b/ is /a, never /a/b itself. *)
  let trimmed =
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  match String.rindex_opt trimmed '/' with
  | None -> None
  | Some 0 -> if trimmed = "/" then None else Some "/"
  | Some i -> Some (String.sub trimmed 0 i)

let ancestors_of path =
  (* Path::ancestors yields the trimmed leaf: /a/b/ has
     ancestors /a/b, /a, / -- the trailing-slash spelling
     would make lstat follow a leaf symlink to its target. *)
  let trimmed =
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    strip path
  in
  let rec go acc p =
    let acc = p :: acc in
    match parent_of p with None -> acc | Some parent -> go acc parent
  in
  List.rev (go [] trimmed)

let join_path dir name =
  (* Path::join: an absolute name replaces dir entirely;
     joining onto the empty path yields name unchanged. *)
  if is_absolute name then name
  else if name = "" then dir
  else if dir = "/" then "/" ^ name
  else if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

(* absolutize::normalize_path: drop CurDir, pop on ParentDir
   (popping the root is a no-op), collapse separators. *)
let absolutize_lexical path =
  let absolute = is_absolute path in
  let stack =
    List.fold_left
      (fun stack component ->
        match component with
        | "." -> stack
        | ".." -> ( match stack with [] -> [] | _ :: rest -> rest)
        | normal -> normal :: stack)
      []
      (String.split_on_char '/' path |> List.filter (fun c -> c <> ""))
  in
  let joined = String.concat "/" (List.rev stack) in
  if absolute then "/" ^ joined else if joined = "" then "." else joined

(* Path::strip_prefix: relative remainder, "" for equal paths. *)
let strip_prefix_path path prefix =
  (* Component-wise remainder: spellings such as /a//b under
     /a or /a/b under /a/ strip to "b", never "/b" or "". *)
  if not (starts_with path prefix) then None
  else
    let components p =
      String.split_on_char '/' p
      |> List.filter (fun part -> part <> "" && part <> ".")
    in
    let rec drop parts prefix =
      match (parts, prefix) with
      | rest, [] -> rest
      | _ :: rest, _ :: prefix -> drop rest prefix
      | [], _ :: _ -> []
    in
    Some (String.concat "/" (drop (components path) (components prefix)))

(* BTreeSet<PathBuf> order: component-wise lexicographic. *)
let compare_path_components a b =
  let components path =
    String.split_on_char '/' path |> List.filter (fun c -> c <> "")
  in
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | [], _ -> -1
    | _, [] -> 1
    | x :: xs, y :: ys ->
        let c = String.compare x y in
        if c <> 0 then c else go xs ys
  in
  go (components a) (components b)

(* normalize_path_for_sandbox: relative entries are refused
   outright (AbsolutePathBuf would silently resolve them against
   cwd); the absolutized form is canonicalized when possible and
   kept logical otherwise. *)
let normalize_path_for_sandbox path =
  if not (is_absolute path) then None
  else
    let absolute = absolutize_lexical path in
    match
      (try Some (Unix.realpath absolute) with Unix.Unix_error _ -> None)
    with
    | Some canonical -> Some canonical
    | None -> Some absolute

(* normalize_system_aliases: only a top-level component that is
   actually a symlink on the host rewrites, to its canonical
   target (macOS /tmp -> /private/tmp); remaining components keep
   their logical spelling.  NotFound and non-symlink top-level
   components keep the path; other metadata errors propagate. *)
let normalize_top_level_alias path =
  let top_level =
    List.find_opt
      (fun ancestor ->
        match parent_of ancestor with
        | Some parent -> parent_of parent = None
        | None -> false)
      (ancestors_of path)
  in
  match top_level with
  | None -> Ok path
  | Some top -> (
      match
        (try Ok (Unix.lstat top) with
         | Unix.Unix_error (Unix.ENOENT, _, _) -> Error `Not_found
         | Unix.Unix_error (e, _, _) ->
             Error (`Io (Unix.error_message e)))
      with
      | Error `Not_found -> Ok path
      | Error (`Io message) -> Error message
      | Ok st when st.Unix.st_kind <> Unix.S_LNK -> Ok path
      | Ok _ -> (
          match
            (try Ok (Unix.realpath top)
             with Unix.Unix_error (e, _, _) ->
               Error (Unix.error_message e))
          with
          | Error message -> Error message
          | Ok canonical ->
              let suffix =
                match strip_prefix_path path top with
                | Some suffix -> suffix
                | None -> ""
              in
              Ok (absolutize_lexical (join_path canonical suffix))))

let normalize_top_level_alias_for_sandbox path =
  match normalize_top_level_alias path with
  | Ok normalized -> Ok normalized
  | Error err ->
      Error
        (File_system
           (Printf.sprintf
              "failed to normalize top-level alias for path %s: %s" path
              err))

(* nested_symlink_component: keep top-level macOS aliases such as
   /tmp -> /private/tmp compatible, but reject symlinks in
   user-controlled path components (ancestor with a grandparent). *)
let nested_symlink_component path =
  List.find_opt
    (fun ancestor ->
      let is_symlink =
        try (Unix.lstat ancestor).Unix.st_kind = Unix.S_LNK
        with Unix.Unix_error _ -> false
      in
      is_symlink
      &&
      match parent_of ancestor with
      | Some parent -> parent_of parent <> None
      | None -> false)
    (ancestors_of path)

(* ---- proxy_policy_inputs / unix_socket_policy ---- *)

let unix_socket_policy_of_allowlist paths extra_allowed =
  let allowed =
    List.filter_map
      (fun socket_path ->
        (* Upstream warns and drops entries that cannot be
           normalized. *)
        normalize_path_for_sandbox socket_path)
      paths
  in
  Restricted (allowed @ extra_allowed)

let proxy_policy_inputs managed_network extra_allow_unix_sockets =
  let extra_allowed =
    List.filter_map normalize_path_for_sandbox extra_allow_unix_sockets
  in
  match managed_network with
  | None ->
      { ports = [];
        has_proxy_config = false;
        allow_local_binding = false;
        unix_domain_socket_policy = Restricted extra_allowed
      }
  | Some context ->
      let unix_domain_socket_policy =
        if context.dangerously_allow_all_unix_sockets then Allow_all
        else
          unix_socket_policy_of_allowlist context.allow_unix_sockets
            extra_allowed
      in
      { ports = context.loopback_ports;
        has_proxy_config = true;
        allow_local_binding = context.allow_local_binding;
        unix_domain_socket_policy
      }

(* Emit each socket rule and its sandbox-exec binding under the
   same parameter name. *)
let unix_socket_policy sockets =
  match sockets with
  | Restricted [] -> seatbelt_policy_default
  | _ ->
      let rules =
        Buffer.create 256
      in
      Buffer.add_string rules "; allow unix domain sockets for local IPC\n";
      Buffer.add_string rules "(allow system-socket (socket-domain AF_UNIX))\n";
      (match sockets with
       | Allow_all ->
           Buffer.add_string rules "(allow network-bind (local unix-socket))\n";
           Buffer.add_string rules
             "(allow network-outbound (remote unix-socket))\n";
           { rules = Buffer.contents rules; path_parameters = [] }
       | Restricted allowed ->
           (* Sort and deduplicate by the path text passed to
              sandbox-exec. Use subpath so allowlists cover
              sockets created beneath approved directories. *)
           let paths = List.sort_uniq String.compare allowed in
           let path_parameters =
             List.mapi
               (fun index path ->
                 let name =
                   Printf.sprintf "UNIX_SOCKET_PATH_%d" index
                 in
                 Buffer.add_string rules
                   (Printf.sprintf
                      "(allow network-bind (local unix-socket \
                       (subpath (param \"%s\"))))\n"
                      name);
                 Buffer.add_string rules
                   (Printf.sprintf
                      "(allow network-outbound (remote unix-socket \
                       (subpath (param \"%s\"))))\n"
                      name);
                 { name; path })
               paths
           in
           { rules = Buffer.contents rules; path_parameters })

(* ---- build_seatbelt_network_policy ---- *)

let build_seatbelt_network_policy ~network_enabled
    ~enforce_managed_network proxy =
  let socket_policy = unix_socket_policy proxy.unix_domain_socket_policy in
  let should_use_restricted_network_policy =
    proxy.ports <> [] || proxy.has_proxy_config
    || enforce_managed_network
    || ((not network_enabled) && socket_policy.rules <> "")
  in
  let rules = Buffer.create 256 in
  if should_use_restricted_network_policy then begin
    if proxy.allow_local_binding then begin
      Buffer.add_string rules "; allow local binding and loopback traffic\n";
      Buffer.add_string rules "(allow network-bind (local ip \"*:*\"))\n";
      Buffer.add_string rules
        "(allow network-inbound (local ip \"localhost:*\"))\n";
      Buffer.add_string rules
        "(allow network-outbound (remote ip \"localhost:*\"))\n"
    end;
    List.iter
      (fun port ->
        Buffer.add_string rules
          (Printf.sprintf
             "(allow network-outbound (remote ip \"localhost:%d\"))\n"
             port))
      proxy.ports;
    if proxy.allow_local_binding || proxy.ports <> [] then
      Buffer.add_string rules macos_seatbelt_tls_trust_policy
  end
  else if network_enabled then
    (* No proxy env is configured: retain the existing
       full-network behavior. *)
    Buffer.add_string rules
      "(allow network-outbound)\n(allow network-inbound)\n"
  else Buffer.add_string rules "";
  if (not should_use_restricted_network_policy)
     && not network_enabled
  then seatbelt_policy_default
  else begin
    Buffer.add_string rules socket_policy.rules;
    Buffer.add_string rules macos_seatbelt_network_policy;
    if not should_use_restricted_network_policy then
      Buffer.add_string rules macos_seatbelt_tls_trust_policy;
    { rules = Buffer.contents rules;
      path_parameters = socket_policy.path_parameters
    }
  end

(* ---- build_seatbelt_access_policy ---- *)

let regex_escape text =
  let buf = Buffer.create (String.length text * 2) in
  String.iter
    (fun c ->
      (match c with
       | '.' | '+' | '*' | '?' | '(' | ')' | '|' | '[' | ']' | '{'
       | '}' | '^' | '$' | '#' | '&' | '-' | '~' | '\\' ->
           Buffer.add_char buf '\\'
       | _ -> ());
      Buffer.add_char buf c)
    text;
  Buffer.contents buf

let seatbelt_protected_metadata_name_regex root name =
  let root =
    let rec trim s =
      if String.length s > 1 && s.[String.length s - 1] = '/' then
        trim (String.sub s 0 (String.length s - 1))
      else s
    in
    regex_escape (trim root)
  in
  let name = regex_escape name in
  if root = "/" then Printf.sprintf "^/%s(/.*)?$" name
  else Printf.sprintf "^%s/%s(/.*)?$" root name

let escape_quotes text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if c = '"' then Buffer.add_string buf "\\\""
      else Buffer.add_char buf c)
    text;
  Buffer.contents buf

let build_seatbelt_access_policy access_kind roots =
  let action, param_prefix =
    match access_kind with
    | Read -> ("file-read*", "READABLE_ROOT")
    | Write -> ("file-write*", "WRITABLE_ROOT")
  in
  let policy_components = ref [] in
  let root_anchor_denies = ref [] in
  let path_parameters = ref [] in
  List.iteri
    (fun index access_root ->
      let root_param = Printf.sprintf "%s_%d" param_prefix index in
      if access_kind = Write then
        (* A sandboxed process must not be able to replace an
           authority boundary that will be reused to build the
           next sandbox policy. *)
        root_anchor_denies :=
          Printf.sprintf
            "(deny file-write-unlink (require-all (literal (param \
             \"%s\")) (vnode-type DIRECTORY)))"
            root_param
          :: !root_anchor_denies;
      let root_filter =
        match access_root.path_match with
        | Literal -> Printf.sprintf "(literal (param \"%s\"))" root_param
        | Subpath -> Printf.sprintf "(subpath (param \"%s\"))" root_param
      in
      path_parameters :=
        { name = root_param; path = access_root.root }
        :: !path_parameters;
      if access_root.excluded_subpaths = []
         && access_root.protected_metadata_names = []
      then policy_components := root_filter :: !policy_components
      else begin
        let require_parts = ref [ root_filter ] in
        List.iteri
          (fun excluded_index excluded_subpath ->
            let excluded_param =
              Printf.sprintf "%s_%d_EXCLUDED_%d" param_prefix index
                excluded_index
            in
            (* Exclude both the exact protected path and anything
               beneath it. subpath alone leaves a gap for
               first-time creation of the protected directory
               itself, such as mkdir .codex. *)
            require_parts :=
              Printf.sprintf "(require-not (literal (param \"%s\")))"
                excluded_param
              :: !require_parts;
            require_parts :=
              Printf.sprintf "(require-not (subpath (param \"%s\")))"
                excluded_param
              :: !require_parts;
            path_parameters :=
              { name = excluded_param; path = excluded_subpath }
              :: !path_parameters)
          access_root.excluded_subpaths;
        List.iter
          (fun metadata_name ->
            let regex =
              escape_quotes
                (seatbelt_protected_metadata_name_regex access_root.root
                   metadata_name)
            in
            require_parts :=
              Printf.sprintf "(require-not (regex #\"%s\"))" regex
              :: !require_parts)
          access_root.protected_metadata_names;
        policy_components :=
          Printf.sprintf "(require-all %s )"
            (String.concat " " (List.rev !require_parts))
          :: !policy_components
      end)
    roots;
  match List.rev !policy_components with
  | [] -> seatbelt_policy_default
  | components ->
      let policies =
        Printf.sprintf "(allow %s\n%s\n)" action
          (String.concat " " components)
        :: List.rev !root_anchor_denies
      in
      { rules = String.concat "\n" policies;
        path_parameters = List.rev !path_parameters
      }

(* ---- unreadable-glob policy (glob -> Seatbelt regex) ---- *)

type glob_match = Exact | Subtree

let is_literal_basename name =
  name <> "" && name <> "." && name <> ".."
  && not
       (String.exists
          (fun c ->
            List.mem c [ '/'; '*'; '?'; '['; ']'; '{'; '}'; '\\' ])
          name)

(* Translate the supported git-style glob subset into a Seatbelt
   regex: * and ? stay within one path component, **/ can consume
   zero or more components, closed character classes remain
   character classes, brace groups become alternations, and
   backslashes escape metacharacters. Literal patterns also match
   descendants unless exact matching is requested. *)
let seatbelt_regex_for_glob pattern glob_match =
  if pattern = "" then None
  else
    let chars = ref (List.init (String.length pattern) (String.get pattern)) in
    let pop () =
      match !chars with
      | [] -> None
      | c :: rest ->
          chars := rest;
          Some c
    in
    let peek () = match !chars with [] -> None | c :: _ -> Some c in
    let regex = Buffer.create 64 in
    Buffer.add_char regex '^';
    let saw_glob = ref false in
    let alternate_depth = ref 0 in
    let rec go () =
      match pop () with
      | None -> ()
      | Some '*' ->
          saw_glob := true;
          if peek () = Some '*' then begin
            ignore (pop ());
            if peek () = Some '/' then begin
              ignore (pop ());
              Buffer.add_string regex "(.*/)?"
            end
            else Buffer.add_string regex ".*"
          end
          else Buffer.add_string regex "[^/]*";
          go ()
      | Some '?' ->
          saw_glob := true;
          Buffer.add_string regex "[^/]";
          go ()
      | Some '\\' -> (
          match pop () with
          | Some escaped ->
              Buffer.add_string regex
                (regex_escape (String.make 1 escaped))
          | None -> Buffer.add_string regex "\\\\");
          go ()
      | Some '{' ->
          saw_glob := true;
          incr alternate_depth;
          Buffer.add_char regex '(';
          go ()
      | Some '}' when !alternate_depth > 0 ->
          decr alternate_depth;
          Buffer.add_char regex ')';
          go ()
      | Some ',' when !alternate_depth > 0 ->
          Buffer.add_char regex '|';
          go ()
      | Some '[' ->
          saw_glob := true;
          let klass = ref [] in
          let closed = ref false in
          let rec collect () =
            match pop () with
            | None -> ()
            | Some ']' -> closed := true
            | Some c ->
                klass := c :: !klass;
                collect ()
          in
          collect ();
          let klass = List.rev !klass in
          if not !closed then begin
            Buffer.add_string regex "\\[";
            chars := klass @ !chars
          end
          else begin
            Buffer.add_char regex '[';
            (match klass with
             | [] -> ()
             | first :: rest ->
                 (match first with
                  | '!' -> Buffer.add_char regex '^'
                  | '^' -> Buffer.add_string regex "\\^"
                  | c -> Buffer.add_char regex c);
                 List.iter
                   (fun c ->
                     if c = '\\' then Buffer.add_string regex "\\\\"
                     else Buffer.add_char regex c)
                   rest);
            Buffer.add_char regex ']'
          end;
          go ()
      | Some ']' ->
          saw_glob := true;
          Buffer.add_string regex "\\]";
          go ()
      | Some c ->
          Buffer.add_string regex (regex_escape (String.make 1 c));
          go ()
    in
    go ();
    (* Path ancestors can end inside a brace alternative when a
       branch contains a separator. Close those partial groups so
       their directory prefixes remain protected. *)
    for _ = 1 to !alternate_depth do
      Buffer.add_char regex ')'
    done;
    (* A literal basename can name a directory even when its
       parents are globbed. *)
    let basename =
      match String.rindex_opt pattern '/' with
      | Some i ->
          String.sub pattern (i + 1) (String.length pattern - i - 1)
      | None -> pattern
    in
    if glob_match = Subtree
       && ((not !saw_glob) || is_literal_basename basename)
    then Buffer.add_string regex "(/.*)?";
    Buffer.add_char regex '$';
    Some (Buffer.contents regex)

let seatbelt_regex_for_unreadable_glob pattern =
  seatbelt_regex_for_glob pattern Subtree

let canonicalize_glob_static_prefix pattern =
  let first_glob =
    let rec find i =
      if i >= String.length pattern then None
      else if List.mem pattern.[i] [ '*'; '?'; '['; ']'; '{'; '\\' ]
      then Some i
      else find (i + 1)
    in
    find 0
  in
  match first_glob with
  | None -> normalize_path_for_sandbox pattern
  | Some index ->
      let static_prefix = String.sub pattern 0 index in
      let prefix_end =
        if String.length static_prefix > 0
           && static_prefix.[String.length static_prefix - 1] = '/'
        then String.length static_prefix - 1
        else
          match String.rindex_opt static_prefix '/' with
          | Some i -> i
          | None -> 0
      in
      if prefix_end = 0 then None
      else
        match
          normalize_path_for_sandbox (String.sub pattern 0 prefix_end)
        with
        | None -> None
        | Some root ->
            let suffix =
              String.sub pattern prefix_end
                (String.length pattern - prefix_end)
            in
            let normalized = root ^ suffix in
            if normalized <> pattern then Some normalized else None

(* Seatbelt does not understand the filesystem policy's glob
   syntax directly. Convert each unreadable pattern into anchored
   read/write denies. Also deny renaming directories that could
   contain matches so the protected files cannot be moved beyond
   the path where the glob applies. *)
let build_seatbelt_unreadable_glob_policy unreadable_globs =
  if unreadable_globs = [] then ""
  else
    let components = ref [] in
    List.iter
      (fun pattern ->
        let patterns =
          List.sort_uniq String.compare
            (pattern
            ::
            (match canonicalize_glob_static_prefix pattern with
             | Some canonical -> [ canonical ]
             | None -> []))
        in
        List.iter
          (fun pattern ->
            (* A root-anchored recursive literal basename remains
               denied after any ancestor move, including for files
               created after policy generation. *)
            let global_literal_basename =
              String.length pattern > 3
              && String.sub pattern 0 3 = "/**"
              && pattern.[3] = '/'
              && is_literal_basename
                   (String.sub pattern 4 (String.length pattern - 4))
            in
            match seatbelt_regex_for_unreadable_glob pattern with
            | None -> ()
            | Some regex ->
                let regex = escape_quotes regex in
                components :=
                  Printf.sprintf "(deny file-read* (regex #\"%s\"))" regex
                  :: !components;
                components :=
                  Printf.sprintf "(deny file-write* (regex #\"%s\"))"
                    regex
                  :: !components;
                if not global_literal_basename then
                  List.iter
                    (fun ancestor ->
                      match seatbelt_regex_for_glob ancestor Exact with
                      | None -> ()
                      | Some regex ->
                          components :=
                            Printf.sprintf
                              "(deny file-write-unlink (require-all \
                               (vnode-type DIRECTORY) (regex #\"%s\")))"
                              (escape_quotes regex)
                            :: !components)
                    (match ancestors_of pattern with
                     | _ :: rest -> rest
                     | [] -> []))
          patterns)
      unreadable_globs;
    String.concat "\n" (List.rev !components)

(* ---- seatbelt_daemon.rs protection_policy ---- *)

let json_quote text =
  let buf = Buffer.create (String.length text + 2) in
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
    text;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* Mandatory pathname and network protections for privileged
   daemon sockets. Emit after all grants, including implicit
   platform access. Moving an ancestor would relocate the entire
   protected subtree beyond both pathname rules; only unlink is
   denied, sibling writes still work. *)
let daemon_protection_policy directory =
  let quoted = json_quote directory in
  let rules =
    ref
      [ Printf.sprintf
          "(deny file-read* file-write* (literal %s) (subpath %s))\n\
           (deny network-outbound (remote unix-socket (subpath %s)))"
          quoted quoted quoted ]
  in
  List.iter
    (fun ancestor ->
      rules :=
        Printf.sprintf
          "(deny file-write-unlink (require-all (vnode-type \
           DIRECTORY) (literal %s)))"
          (json_quote ancestor)
        :: !rules)
    (match ancestors_of directory with _ :: rest -> rest | [] -> []);
  Ok (String.concat "\n" (List.rev !rules))

(* ---- seatbelt_scratch.rs ---- *)

(* Use the physical paths: /tmp and /var are trusted system
   aliases, and the normal lowerer binds both roots and
   exclusions in that namespace. *)
let scratch_paths () = Ok [ "/private/tmp"; "/private/var/tmp" ]

let scratch_read_roots scratch_paths unreadable_roots =
  List.map
    (fun root ->
      { path_match = Subpath;
        root;
        excluded_subpaths = unreadable_roots;
        protected_metadata_names = []
      })
    scratch_paths

(* ---- writable-root normalization ---- *)

(* Resolve the target in the granting root's context. Following a
   copied temp link again in a covering root could exclude that
   entire root. *)
let write_exclusions paths =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | path :: rest -> (
        match normalize_top_level_alias_for_sandbox path with
        | Error e -> Error e
        | Ok logical ->
            let resolved =
              match normalize_path_for_sandbox logical with
              | Some resolved when resolved <> logical -> [ resolved ]
              | _ -> []
            in
            go (List.rev_append (logical :: resolved) acc) rest)
  in
  go [] paths

let normalize_writable_root_for_sandbox ~root ~physical
    ~allowed_symlinked_codex_home =
  let allow_symlinks =
    match allowed_symlinked_codex_home with
    | None -> false
    | Some home ->
        starts_with root home
        ||
        match normalize_path_for_sandbox home with
        | Some target -> starts_with root target
        | None -> false
  in
  let symlink_check =
    if not allow_symlinks then
      match nested_symlink_component root with
      | Some symlink ->
        Error
          (File_system
             (Printf.sprintf
                "writable root %s contains symlink component %s; \
                 symlinked writable roots are not supported.\n\
                 If this writable root is at or beneath CODEX_HOME \
                 and you trust its symlink targets, set \
                 `allow_symlinked_codex_home = true` at the top \
                 level of `$CODEX_HOME/config.toml` (normally \
                 `~/.codex/config.toml`) on the execution host, \
                 then restart Codex or its executor. This opt-out \
                 trusts targets outside CODEX_HOME and targets \
                 changed between commands. It does not apply to \
                 other writable roots."
                  root symlink))
      | None -> Ok ()
    else Ok ()
  in
  match symlink_check with
  | Error e -> Error e
  | Ok () ->
      (* Compare physical paths across grants, but only an
         explicit opt-out authorizes granting a mutable
         symlink's target. *)
      let normalized = if allow_symlinks then physical else root in
      (try
         let st = Unix.lstat normalized in
         if st.Unix.st_kind = Unix.S_DIR then Ok (normalized, Subpath)
         else Ok (normalized, Literal)
       with
       | Unix.Unix_error (Unix.ENOENT, _, _) ->
           Ok (normalized, Subpath)
       | Unix.Unix_error (e, _, _) ->
           Error
             (File_system
                (Printf.sprintf
                   "failed to inspect Seatbelt writable root %s: %s"
                   normalized (Unix.error_message e))))

(* ---- create_seatbelt_command_args_with_profile (assembly) ---- *)

type writable_root = {
  root : string;
  read_only_subpaths : string list;
  protected_metadata_names : string list;
  protected_entries : string list;
}

(* ResolvedFileSystemPermissions projection + seatbelt entry
   resolution outputs. *)
type resolved_permissions = {
  has_full_disk_read_access : bool;
  has_full_disk_write_access : bool;
  include_platform_defaults : bool;
  readable_roots : string list;
  writable_roots : writable_root list;
  unreadable_roots : string list;
  unreadable_globs : string list;
  protected_entries : string list;
  allows_grant : string -> string -> bool;
    (* entries.allows_grant(logical, physical) *)
}

type create_seatbelt_command_args_params = {
  command : string list;
  resolved : resolved_permissions;
  network_enabled : bool;
  enforce_managed_network : bool;
  managed_network : managed_network_context option;
  extra_allow_unix_sockets : string list;
  daemon_socket_directory : string option;
    (* codex_uds::shared_daemon_socket_directory; None surfaces
       the upstream preparation error wording via [daemon_error] *)
  daemon_error : string option;
}

(* Policy section order is load-bearing: base, read, write,
   network, preferences (full read), platform defaults,
   /Applications (process defaults), daemon protection, mach
   deny, unreadable-glob denies, protected-ancestor unlink
   denies, protected-entry unlink denies, fcntl deny (80/110:
   F_MAKECOMPRESSED/F_TRANSFEREXTENTS mutate through read-only
   descriptors), TIOCSTI deny last for inherited terminals.
   Args: -p <policy> -D<NAME>=<path>... -- <command>. *)
let create_seatbelt_command_args_with_profile params profile
    allowed_symlinked_codex_home =
  let resolved = params.resolved in
  let include_process_defaults =
    resolved.include_platform_defaults
    && (profile = Process || profile = Process_with_inherited_terminal)
  in
  let scratch =
    if include_process_defaults then
      match scratch_paths () with Ok paths -> paths | Error _ -> []
    else []
  in
  let scratch_reads = scratch_read_roots scratch resolved.unreadable_roots in
  let allowed_home =
    match allowed_symlinked_codex_home with
    | None -> Ok None
    | Some home -> (
        match normalize_top_level_alias_for_sandbox home with
        | Ok normalized -> Ok (Some normalized)
        | Error e -> Error e)
  in
  match allowed_home with
  | Error e -> Error e
  | Ok allowed_home -> (
      (* Protect ancestors of read-only paths so renaming a
         writable directory cannot move its descendants outside
         their policy carveouts. *)
      let protected_entries = ref resolved.protected_entries in
      let protected_ancestors =
        ref
          (List.concat_map
             (fun entry ->
               match ancestors_of entry with _ :: rest -> rest | [] -> [])
             resolved.protected_entries)
      in
      let add_ancestors_under root entry =
        protected_ancestors :=
          List.filter (fun p -> starts_with p root)
            (match ancestors_of entry with _ :: rest -> rest | [] -> [])
          @ !protected_ancestors
      in
      let write_roots = ref [] in
      let error = ref None in
      List.iter
        (fun (writable_root : writable_root) ->
          if !error = None then
            (* Validate even a root that a denial will revoke.
               Render the same checked target. *)
            match
              normalize_top_level_alias_for_sandbox writable_root.root
            with
            | Error e -> error := Some e
            | Ok name -> (
                let root =
                  match normalize_path_for_sandbox name with
                  | Some canonical -> canonical
                  | None -> name
                in
                match
                  normalize_writable_root_for_sandbox ~root:name
                    ~physical:root
                    ~allowed_symlinked_codex_home:allowed_home
                with
                | Error e -> error := Some e
                | Ok validated ->
                    if resolved.allows_grant name root then begin
                      let read_only_subpaths =
                        ref writable_root.read_only_subpaths
                      in
                      (* A physical denial can reach a different
                         writable root through a link. *)
                      List.iter
                        (fun denied ->
                          if starts_with denied root
                             && not (List.mem denied !read_only_subpaths)
                          then
                            read_only_subpaths :=
                              !read_only_subpaths @ [ denied ])
                        resolved.unreadable_roots;
                      List.iter
                        (fun entry ->
                          if starts_with entry root then begin
                            add_ancestors_under root entry;
                            if not (List.mem entry !protected_entries)
                            then
                              protected_entries :=
                                entry :: !protected_entries
                          end)
                        writable_root.protected_entries;
                      match write_exclusions !read_only_subpaths with
                      | Error e -> error := Some e
                      | Ok exclusions ->
                          List.iter (add_ancestors_under root) exclusions;
                          write_roots :=
                            ( { writable_root with
                                read_only_subpaths = exclusions
                              },
                              root,
                              validated )
                            :: !write_roots
                    end))
        resolved.writable_roots;
      match !error with
      | Some e -> Error e
      | None -> (
          let write_roots = List.rev !write_roots in
          let file_write_policy_result =
            if resolved.has_full_disk_write_access then
              if resolved.unreadable_roots = [] then
                (* Allegedly more permissive than a plain file-write allow. *)
                Ok
                  { rules = "(allow file-write* (regex #\"^/\"))";
                    path_parameters = []
                  }
              else
                match write_exclusions resolved.unreadable_roots with
                | Error e -> Error e
                | Ok exclusions ->
                    Ok
                      (build_seatbelt_access_policy Write
                         [ { path_match = Subpath;
                             root = "/";
                             excluded_subpaths = exclusions;
                             protected_metadata_names = []
                           } ])
            else
              (* Seatbelt unions write grants. Every covering
                 grant must preserve a nested root's restrictions,
                 irrespective of which one is scratch. *)
              let roots =
                List.map
                  (fun (grant, covering, (validated, path_match)) ->
                    let names = ref grant.protected_metadata_names in
                    let exclusions = ref [] in
                    List.iter
                      (fun (nested, physical, _) ->
                        if physical <> covering
                           && starts_with physical covering
                        then begin
                          let relative =
                            match strip_prefix_path physical covering with
                            | Some relative -> relative
                            | None -> ""
                          in
                          add_ancestors_under covering physical;
                          List.iter
                            (fun path ->
                              (* Keep an already physical exclusion
                                 as-is. Only rebase literal
                                 descendants of the nested grant. *)
                              if starts_with path physical then
                                exclusions := path :: !exclusions
                              else
                                match
                                  strip_prefix_path path nested.root
                                with
                                | Some suffix ->
                                    exclusions :=
                                      join_path physical suffix
                                      :: !exclusions
                                | None -> ())
                            nested.read_only_subpaths;
                          names :=
                            !names
                            @ List.map
                                (fun name -> join_path relative name)
                                nested.protected_metadata_names
                        end)
                      write_roots;
                    let exclusions =
                      List.filter
                        (fun path ->
                          not (List.mem path grant.read_only_subpaths))
                        !exclusions
                    in
                    { path_match;
                      root = validated;
                      excluded_subpaths =
                        grant.read_only_subpaths @ exclusions;
                      protected_metadata_names = !names
                    })
                  write_roots
              in
              Ok (build_seatbelt_access_policy Write roots)
          in
          match file_write_policy_result with
          | Error e -> Error e
          | Ok file_write_policy ->
              let file_read_policy =
                if resolved.has_full_disk_read_access then
                  if resolved.unreadable_roots = [] then
                    { rules = "(allow file-read*)";
                      path_parameters = []
                    }
                  else
                    build_seatbelt_access_policy Read
                      [ { path_match = Subpath;
                          root = "/";
                          excluded_subpaths = resolved.unreadable_roots;
                          protected_metadata_names = []
                        } ]
                else
                  build_seatbelt_access_policy Read
                    (List.map
                       (fun root ->
                         { path_match = Subpath;
                           root;
                           excluded_subpaths =
                             List.filter
                               (fun path -> starts_with path root)
                               resolved.unreadable_roots;
                           protected_metadata_names = []
                         })
                       resolved.readable_roots
                    @ scratch_reads)
              in
              let file_read_policy =
                if file_read_policy.rules <> "" then
                  { file_read_policy with
                    rules =
                      "; allow read-only file operations\n"
                      ^ file_read_policy.rules
                  }
                else file_read_policy
              in
              let protected_ancestor_params =
                ref
                  (List.mapi
                     (fun index path ->
                       { name =
                           Printf.sprintf "PROTECTED_ANCESTOR_%d" index;
                         path
                       })
                     (List.sort_uniq compare_path_components
                        !protected_ancestors))
              in
              let proxy =
                proxy_policy_inputs params.managed_network
                  params.extra_allow_unix_sockets
              in
              let network_policy =
                build_seatbelt_network_policy
                  ~network_enabled:params.network_enabled
                  ~enforce_managed_network:
                    params.enforce_managed_network proxy
              in
              let deny_read_policy =
                build_seatbelt_unreadable_glob_policy
                  resolved.unreadable_globs
              in
              let sections =
                ref
                  [ macos_seatbelt_base_policy;
                    file_read_policy.rules;
                    file_write_policy.rules;
                    network_policy.rules
                  ]
              in
              let add section = sections := !sections @ [ section ] in
              if resolved.has_full_disk_read_access then
                add macos_seatbelt_preferences_policy;
              if resolved.include_platform_defaults then
                add macos_restricted_read_only_platform_defaults;
              if include_process_defaults then
                add "(allow file-read* (subpath \"/Applications\"))";
              (* Network grants and Unix-socket allowlists must
                 never reopen the privileged app-server RPC
                 transport to filesystem-restricted commands. *)
              let daemon_result =
                if resolved.has_full_disk_write_access then Ok ()
                else
                  match
                    (params.daemon_socket_directory, params.daemon_error)
                  with
                  | _, Some err -> Error (File_system err)
                  | Some directory, None -> (
                      match daemon_protection_policy directory with
                      | Ok policy ->
                          add policy;
                          Ok ()
                      | Error e -> Error e)
                  | None, None ->
                      (* Upstream always resolves the daemon
                         directory or propagates the error;
                         omitting the protection section would
                         reopen the app-server RPC transport. *)
                      Error
                        (File_system
                           "cannot resolve shared daemon socket \
                            directory")
              in
              (match daemon_result with
               | Error e -> Error e
               | Ok () ->
                   add "(deny mach-lookup (xpc-service-name-prefix \"\"))";
                   add deny_read_policy;
                   (* Renaming an allowed ancestor relocates its
                      protected descendants past their pathname
                      carveouts. Keep these denies last. *)
                   List.iter
                     (fun param ->
                       add
                         (Printf.sprintf
                            "(deny file-write-unlink (require-all \
                             (vnode-type DIRECTORY) (literal (param \
                             \"%s\"))))"
                            param.name))
                     !protected_ancestor_params;
                   List.iteri
                     (fun index path ->
                       let name =
                         Printf.sprintf "PROTECTED_ENTRY_%d" index
                       in
                       add
                         (Printf.sprintf
                            "(deny file-write-unlink (literal (param \
                             \"%s\")))"
                            name);
                       protected_ancestor_params :=
                         !protected_ancestor_params
                         @ [ { name; path } ])
                     (List.sort_uniq compare_path_components
                        !protected_entries);
                   (* These fcntls mutate files through read-only
                      descriptors, bypassing file-write* and
                      file-ioctl. F_MAKECOMPRESSED = 80,
                      F_TRANSFEREXTENTS = 110. *)
                   if not resolved.has_full_disk_write_access then
                     add "(deny system-fcntl (fcntl-command 80 110))";
                   (* Deny injecting input into the shell that
                      resumes after this child. Keep the deny
                      last. TIOCSTI = 0x80045472 on macOS. *)
                   if profile = Process_with_inherited_terminal then
                     add
                       (Printf.sprintf
                          "(deny file-ioctl (ioctl-command %d))"
                          0x80045472);
                   let full_policy = String.concat "\n" !sections in
                   let path_parameters =
                     file_read_policy.path_parameters
                     @ file_write_policy.path_parameters
                     @ !protected_ancestor_params
                     @ network_policy.path_parameters
                   in
                   Ok
                     ([ "-p"; full_policy ]
                     @ List.map
                         (fun param ->
                           Printf.sprintf "-D%s=%s" param.name param.path)
                         path_parameters
                     @ [ "--" ] @ params.command))))

(* Seatbelt backend prepare: operation selects the profile and
   inherited-terminal socket allowlist; the executable is
   prepended. Spawn itself is platform execution (P2). *)
type sandbox_operation =
  | Command
  | Inherited_terminal of string list (* allow_unix_sockets *)
  | File_system_helper

let seatbelt_prepare ~operation ~allowed_symlinked_codex_home params =
  let profile, sockets =
    match operation with
    | Command -> (Process, [])
    | Inherited_terminal sockets ->
        (Process_with_inherited_terminal, sockets)
    | File_system_helper -> (File_system_helper, [])
  in
  match
    create_seatbelt_command_args_with_profile
      { params with extra_allow_unix_sockets = sockets }
      profile allowed_symlinked_codex_home
  with
  | Ok args -> Ok (macos_path_to_seatbelt_executable :: args)
  | Error e -> Error e

(* ---- seatbelt_credential_files.rs protect_credential_files ---- *)

(* Adds late pathname restrictions to a generated sandbox-exec
   command. Existing files must be regular files with a single
   hardlink. Protected sessions also deny all file-link and
   file-clone. Non-system symlink ancestors are rejected. This
   does not close inherited descriptors; the caller must use a
   launch path that guarantees those properties. *)
let protect_credential_files command paths =
  if paths = [] then Ok command
  else
    match command with
    | exe :: "-p" :: _policy :: _
      when exe = macos_path_to_seatbelt_executable -> (
        let separator =
          let rec find i = function
            | [] -> None
            | "--" :: _ -> Some i
            | _ :: rest -> find (i + 1) rest
          in
          find 0 command
        in
        match separator with
        | Some separator when separator > 2 ->
            if List.length paths > 16 then
              Error "too many protected credential files"
            else
              let params = ref [] in
              let policy = Buffer.create 256 in
              Buffer.add_string policy "\n(deny file-link file-clone)\n";
              let error = ref None in
              List.iter
                (fun path ->
                  if !error = None then
                    if (not (is_absolute path))
                       || List.mem ".."
                            (String.split_on_char '/' path)
                    then
                      error :=
                        Some
                          "credential file path must be absolute \
                           without parent components"
                    else
                      match
                        (try Some (Unix.realpath path)
                         with Unix.Unix_error _ -> None)
                      with
                      | None ->
                          error :=
                            Some "cannot resolve credential file path"
                      | Some canonical -> (
                          let metadata =
                            try Some (Unix.stat canonical)
                            with Unix.Unix_error _ -> None
                          in
                          match metadata with
                          | None ->
                              error :=
                                Some "cannot inspect credential file"
                          | Some st
                            when st.Unix.st_kind <> Unix.S_REG
                                 || st.Unix.st_nlink <> 1 ->
                              error :=
                                Some
                                  "credential file must be a regular \
                                   file with one hardlink"
                          | Some _ -> (
                              match normalize_top_level_alias path with
                              | Error _ ->
                                  error :=
                                    Some
                                      "cannot normalize credential \
                                       file path"
                              | Ok logical ->
                                  let spellings =
                                    List.sort_uniq
                                      compare_path_components
                                      [ path; logical; canonical ]
                                  in
                                  List.iter
                                    (fun spelling ->
                                      List.iteri
                                        (fun index ancestor ->
                                          if !error = None then
                                            if index > 256 then
                                              error :=
                                                Some
                                                  "credential file \
                                                   path has too many \
                                                   components"
                                            else
                                              match
                                                (try
                                                   Some
                                                     (Unix.lstat
                                                        ancestor)
                                                 with
                                                 | Unix.Unix_error _ ->
                                                     None)
                                              with
                                              | None ->
                                                  error :=
                                                    Some
                                                      "cannot inspect \
                                                       credential file \
                                                       ancestor"
                                              | Some ast ->
                                                  let standard_alias =
                                                    if index > 0
                                                       && ast.Unix.st_kind
                                                          = Unix.S_LNK
                                                    then
                                                      let target =
                                                        match ancestor with
                                                        | "/var" ->
                                                            Some
                                                              "/private/var"
                                                        | "/tmp" ->
                                                            Some
                                                              "/private/tmp"
                                                        | "/etc" ->
                                                            Some
                                                              "/private/etc"
                                                        | _ -> None
                                                      in
                                                      let ok =
                                                        ast.Unix.st_uid
                                                        = 0
                                                        &&
                                                        match target with
                                                        | Some target ->
                                                            (try
                                                               Unix.realpath
                                                                 ancestor
                                                               = target
                                                             with
                                                             | Unix.Unix_error
                                                                 _ ->
                                                                 false)
                                                        | None -> false
                                                      in
                                                      if not ok then
                                                        error :=
                                                          Some
                                                            "credential \
                                                             file has a \
                                                             symlink \
                                                             ancestor";
                                                      true
                                                    else false
                                                  in
                                                  if !error = None then begin
                                                    let name =
                                                      Printf.sprintf
                                                        "CODEX_CREDENTIAL_FILE_%d"
                                                        (List.length
                                                           !params)
                                                    in
                                                    let prefix =
                                                      "-D" ^ name ^ "="
                                                    in
                                                    let exists =
                                                      List.exists
                                                        (fun arg ->
                                                          String.length
                                                            arg
                                                          >= String.length
                                                               prefix
                                                          && String.sub
                                                               arg 0
                                                               (String
                                                                .length
                                                                  prefix)
                                                             = prefix)
                                                        (List.filteri
                                                           (fun i _ ->
                                                             i >= 3
                                                             && i
                                                                < separator)
                                                           command)
                                                    in
                                                    if exists then
                                                      error :=
                                                        Some
                                                          "credential \
                                                           file \
                                                           Seatbelt \
                                                           parameter \
                                                           already \
                                                           exists"
                                                    else begin
                                                      params :=
                                                        !params
                                                        @ [ Printf
                                                              .sprintf
                                                              "-D%s=%s"
                                                              name
                                                              ancestor ];
                                                      if not
                                                           standard_alias
                                                      then
                                                        Buffer.add_string
                                                          policy
                                                          (Printf.sprintf
                                                             "(deny \
                                                              file-read* \
                                                              (require-all \
                                                              (literal \
                                                              (param \
                                                              \"%s\")) \
                                                              (vnode-type \
                                                              SYMLINK)))\n"
                                                             name);
                                                      if index = 0 then
                                                        Buffer.add_string
                                                          policy
                                                          (Printf.sprintf
                                                             "(deny \
                                                              file-read* \
                                                              file-write* \
                                                              (literal \
                                                              (param \
                                                              \"%s\")))\n"
                                                             name)
                                                      else
                                                        Buffer.add_string
                                                          policy
                                                          (Printf.sprintf
                                                             "(deny \
                                                              file-write-unlink \
                                                              (literal \
                                                              (param \
                                                              \"%s\")))\n"
                                                             name)
                                                    end
                                                  end)
                                        (ancestors_of spelling))
                                    spellings)))
                paths;
              (match !error with
               | Some e -> Error e
               | None ->
                   let command =
                     List.mapi
                       (fun i arg ->
                         if i = 2 then arg ^ Buffer.contents policy
                         else arg)
                       command
                   in
                   let rec splice i = function
                     | [] -> !params
                     | arg :: rest ->
                         if i = separator then !params @ (arg :: rest)
                         else arg :: splice (i + 1) rest
                   in
                   Ok (splice 0 command))
        | _ -> Error "invalid Seatbelt command")
    | _ -> Error "credential file protection requires a Seatbelt command"

(* ---- windows.rs types + overrides decision ---- *)

type windows_sandbox_level = Disabled | Restricted_token | Elevated

type sandbox_type =
  | None_type
  | Macos_seatbelt
  | Linux_seccomp
  | Windows_restricted_token
  | Windows_mxc

type managed_proxy_routing = Shared_ingress | Dedicated_listeners

type windows_sandbox_proxy_settings_mode = string

type windows_session_policy = {
  workspace_roots : string list;
  filesystem_overrides : windows_sandbox_filesystem_overrides option;
  proxy_enforced : bool;
  restricting_sid : string option; (* cfg(windows) upstream *)
  proxy_settings_mode : windows_sandbox_proxy_settings_mode;
}

(* Resolved filesystem overrides for the Windows sandbox
   backends. The elevated backend consumes extra deny-read paths
   plus explicit read/write roots; the unelevated
   restricted-token backend derives writable roots from the
   permission profile and only consumes extra deny-write
   carveouts. *)
and windows_sandbox_filesystem_overrides = {
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  additional_deny_read_paths : string list;
  additional_deny_write_paths : string list;
}

let windows_overrides_default =
  { read_roots_override = None;
    read_roots_include_platform_defaults = false;
    write_roots_override = None;
    additional_deny_read_paths = [];
    additional_deny_write_paths = []
  }

let windows_sandbox_uses_elevated_backend = function
  | Elevated -> true
  | Disabled | Restricted_token -> false

(* MXC uses dedicated proxy listeners when the proxy runs on
   Windows. *)
let managed_proxy_routing_for_windows_sandbox ~on_windows = function
  | Windows_mxc when on_windows -> Dedicated_listeners
  | _ -> Shared_ingress

(* A native Windows process has no sandbox token SID for shared
   proxy ingress. An explicit sandbox context can request shared
   ingress even with Windows sandboxing disabled. *)
let executor_managed_proxy_routing ~on_windows = function
  | Some sandbox ->
      Some (managed_proxy_routing_for_windows_sandbox ~on_windows sandbox)
  | None -> if on_windows then None else Some Shared_ingress

type permission_profile_kind = Managed | Disabled_profile | External

let permission_profile_display_name = function
  | Managed -> "Managed"
  | Disabled_profile -> "Disabled"
  | External -> "External"

(* has_reopened_writable_descendant: a writable root beneath
   another root's read-only carveout. *)
let has_reopened_writable_descendant writable_roots =
  List.exists
    (fun (root : writable_root) ->
      List.exists
        (fun read_only_subpath ->
          List.exists
            (fun (candidate : writable_root) ->
              candidate.root <> root.root
              && starts_with candidate.root read_only_subpath)
            writable_roots)
        root.read_only_subpaths)
    writable_roots

(* normalize_windows_override_path: dunce::simplified (strip
   \\?\ verbatim prefix) then absolute. *)
let normalize_windows_override_path path =
  let simplified =
    if String.length path > 4 && String.sub path 0 4 = "\\\\?\\" then
      String.sub path 4 (String.length path - 4)
    else path
  in
  if is_absolute simplified
     || (String.length simplified >= 3
         && simplified.[1] = ':'
         && (simplified.[2] = '\\' || simplified.[2] = '/'))
  then Ok simplified
  else Error (Printf.sprintf "path is not absolute: %s" path)

let windows_root_of cwd =
  match ancestors_of cwd with
  | [] -> None
  | ancestors -> Some (List.nth ancestors (List.length ancestors - 1))

(* restricted_token_overrides: legacy and split writable-root
   sets must match exactly (cwd carve-out aside), no reopened
   descendants, extra deny-write carveouts are the only output. *)
let restricted_token_overrides ~sandbox_policy_cwd ~legacy_writable_roots
    ~split_writable_roots =
  let normalize_all roots =
    let rec go acc = function
      | [] -> Ok (List.sort_uniq String.compare acc)
      | (root : writable_root) :: rest -> (
          match normalize_windows_override_path root.root with
          | Ok path -> go (path :: acc) rest
          | Error e -> Error e)
    in
    go [] roots
  in
  match
    ( normalize_all legacy_writable_roots,
      normalize_all split_writable_roots,
      normalize_windows_override_path sandbox_policy_cwd )
  with
  | Ok legacy_paths, Ok split_paths, Ok cwd ->
      (* WorkspaceWrite always adds cwd. The restricted token
         gets its write capabilities from the actual roots, so
         cwd can be read-only or below a writable root. For a
         write grant at the filesystem root, the projected roots
         must still match exactly. *)
      let legacy_paths =
        if (not (List.mem cwd split_paths))
           && List.for_all
                (fun root -> parent_of root <> None)
                split_paths
        then List.filter (fun path -> path <> cwd) legacy_paths
        else legacy_paths
      in
      if legacy_paths <> split_paths then
        Error
          "windows unelevated restricted-token sandbox cannot \
           enforce split writable root sets directly; refusing to \
           run unsandboxed"
      else if has_reopened_writable_descendant split_writable_roots
      then
        Error
          "windows unelevated restricted-token sandbox cannot \
           reopen writable descendants under read-only carveouts \
           directly; refusing to run unsandboxed"
      else
        let deny_write = ref [] in
        let error = ref None in
        List.iter
          (fun (split_root : writable_root) ->
            if !error = None then
              match normalize_windows_override_path split_root.root with
              | Error e -> error := Some e
              | Ok split_path -> (
                  let legacy_root =
                    List.find_opt
                      (fun (candidate : writable_root) ->
                        normalize_windows_override_path candidate.root
                        = Ok split_path)
                      legacy_writable_roots
                  in
                  match legacy_root with
                  | None ->
                      error :=
                        Some
                          "windows unelevated restricted-token \
                           sandbox cannot enforce split writable root \
                           sets directly; refusing to run unsandboxed"
                  | Some legacy_root ->
                      List.iter
                        (fun subpath ->
                          if not
                               (List.mem subpath
                                  legacy_root.read_only_subpaths)
                          then
                            match
                              normalize_windows_override_path subpath
                            with
                            | Ok path ->
                                deny_write := path :: !deny_write
                            | Error e -> error := Some e)
                        split_root.read_only_subpaths))
          split_writable_roots;
        (match !error with
         | Some e -> Error e
         | None ->
             let deny_write = List.sort_uniq String.compare !deny_write in
             if deny_write = [] then Ok None
             else
               Ok
                 (Some
                    { windows_overrides_default with
                      additional_deny_write_paths = deny_write
                    }))
  | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e

(* elevated_overrides: read/write root overrides only when they
   differ from the legacy projection; deny-write paths when
   direct enforcement or explicit carveouts require them. *)
let elevated_overrides ~legacy_writable_roots ~resolved
    ~additional_deny_read_paths ~needs_direct_runtime_enforcement
    ~has_explicit_write_carveouts ~explicit_non_write_entry
    ~root_read_access =
  let split_writable_roots = resolved.writable_roots in
  if has_reopened_writable_descendant split_writable_roots then
    Error
      "windows elevated sandbox cannot reopen writable descendants \
       under read-only carveouts directly; refusing to run \
       unsandboxed"
  else
    let normalize path =
      try Unix.realpath path with Unix.Unix_error _ -> path
    in
    let legacy_root_paths =
      List.sort_uniq String.compare
        (List.map
           (fun (root : writable_root) -> normalize root.root)
           legacy_writable_roots)
    in
    let split_readable_roots = List.map normalize resolved.readable_roots in
    let split_root_paths =
      List.map
        (fun (root : writable_root) -> normalize root.root)
        split_writable_roots
    in
    (* has_full_disk_read_access is intentionally false when
       deny-read entries exist; what matters is whether the
       baseline still reads from the filesystem root. *)
    let read_roots_override =
      if root_read_access then None else Some split_readable_roots
    in
    let write_roots_override =
      if List.sort_uniq String.compare split_root_paths
         = legacy_root_paths
      then None
      else Some split_root_paths
    in
    let additional_deny_write_paths =
      if needs_direct_runtime_enforcement
         || has_explicit_write_carveouts
      then
        let deny = ref [] in
        List.iter
          (fun (root : writable_root) ->
            let root_path = normalize root.root in
            let legacy_root =
              List.find_opt
                (fun (candidate : writable_root) ->
                  normalize candidate.root = root_path)
                legacy_writable_roots
            in
            List.iter
              (fun subpath ->
                let suffix =
                  if starts_with subpath root.root then
                    Some
                      (String.sub subpath (String.length root.root)
                         (String.length subpath - String.length root.root))
                  else None
                in
                let already_denied =
                  match legacy_root with
                  | None -> false
                  | Some legacy_root ->
                      List.exists
                        (fun candidate ->
                          let candidate_suffix =
                            if starts_with candidate legacy_root.root
                            then
                              Some
                                (String.sub candidate
                                   (String.length legacy_root.root)
                                   (String.length candidate
                                    - String.length legacy_root.root))
                            else None
                          in
                          candidate_suffix = suffix)
                        legacy_root.read_only_subpaths
                in
                if explicit_non_write_entry subpath
                   || not already_denied
                then deny := normalize subpath :: !deny)
              root.read_only_subpaths)
          split_writable_roots;
        List.sort_uniq String.compare !deny
      else []
    in
    if read_roots_override = None && write_roots_override = None
       && additional_deny_read_paths = []
       && additional_deny_write_paths = []
    then Ok None
    else
      Ok
        (Some
           { read_roots_override;
             read_roots_include_platform_defaults =
               read_roots_override <> None
               && resolved.include_platform_defaults;
             write_roots_override;
             additional_deny_read_paths;
             additional_deny_write_paths
           })

(* WindowsSandboxFilesystemOverrides::resolve decision sequence
   over the projection: non-restricted-token backends get no
   overrides; non-Managed or full-write profiles are refused;
   unelevated profiles matching the legacy policy need nothing;
   unelevated split reads / deny-reads are refused; then the
   elevated or restricted-token override computation. *)
type windows_resolve_inputs = {
  sandbox : sandbox_type;
  profile_kind : permission_profile_kind;
  file_system_kind : string;
  network_enabled : bool;
  has_full_disk_write_access : bool;
  windows_sandbox_level : windows_sandbox_level;
  needs_direct_runtime_enforcement : bool;
  root_read_access : bool;
  additional_deny_read_paths : string list;
  legacy_writable_roots : writable_root list;
  resolved : resolved_permissions;
  sandbox_policy_cwd : string;
  has_explicit_write_carveouts : bool;
  explicit_non_write_entry : string -> bool;
}

let windows_filesystem_overrides_resolve inputs =
  if inputs.sandbox <> Windows_restricted_token then Ok None
  else if inputs.profile_kind <> Managed
          || inputs.has_full_disk_write_access
  then
    Error
      (Printf.sprintf
         "windows sandbox backend cannot enforce file_system=%s, \
          network=%s, permission_profile=%s; refusing to run \
          unsandboxed"
         inputs.file_system_kind
         (if inputs.network_enabled then "Enabled" else "Restricted")
         (permission_profile_display_name inputs.profile_kind))
  else
    let use_elevated =
      windows_sandbox_uses_elevated_backend inputs.windows_sandbox_level
    in
    (* The restricted token already enforces profiles that match
       the legacy policy. *)
    if (not use_elevated)
       && not inputs.needs_direct_runtime_enforcement
    then Ok None
    else if (not use_elevated) && not inputs.root_read_access then
      Error
        "windows unelevated restricted-token sandbox cannot enforce \
         split filesystem read restrictions directly; refusing to \
         run unsandboxed"
    else if use_elevated then
      elevated_overrides
        ~legacy_writable_roots:inputs.legacy_writable_roots
        ~resolved:inputs.resolved
        ~additional_deny_read_paths:inputs.additional_deny_read_paths
        ~needs_direct_runtime_enforcement:
          inputs.needs_direct_runtime_enforcement
        ~has_explicit_write_carveouts:
          inputs.has_explicit_write_carveouts
        ~explicit_non_write_entry:inputs.explicit_non_write_entry
        ~root_read_access:inputs.root_read_access
    else if inputs.additional_deny_read_paths <> [] then
      (* WRITE_RESTRICTED tokens do not check capability SID
         deny-read ACEs, even when the filesystem root remains
         readable. *)
      Error
        "windows unelevated restricted-token sandbox cannot enforce \
         deny-read restrictions directly; refusing to run \
         unsandboxed"
    else
      restricted_token_overrides
        ~sandbox_policy_cwd:inputs.sandbox_policy_cwd
        ~legacy_writable_roots:inputs.legacy_writable_roots
        ~split_writable_roots:inputs.resolved.writable_roots

(* ---- windows_mxc.rs ---- *)

type mxc_report = Availability | Used | Changed

let mxc_report_bit = function
  | Availability -> 1
  | Used -> 2
  | Changed -> 4

let mxc_recorded = ref 0

(* first_report: atomic fetch-or; true only for the first caller
   per report kind. *)
let mxc_first_report report =
  let bit = mxc_report_bit report in
  let previous = !mxc_recorded in
  mxc_recorded := previous lor bit;
  previous land bit = 0

let mxc_helper_metadata_outcome = function
  | Some true -> "same"
  | Some false -> "changed"
  | None -> "unknown"

let mxc_missing_executable_error = "missing Codex executable path"

(* Mxc prepare shape: missing sandbox exe is refused; otherwise
   the MXC command args (codex_mxc_sandbox::create_command_args,
   P2 platform crate) are prefixed with the exe path. *)
let mxc_prepare ~sandbox_exe ~create_command_args =
  match sandbox_exe with
  | None -> Error mxc_missing_executable_error
  | Some exe -> (
      match create_command_args () with
      | Error e -> Error e
      | Ok args -> Ok (exe :: args))

(* Platform registration (P2): session spawn for both backends
   is platform execution, registered in COVERAGE.md. *)
let seatbelt_platform_deferred = "macOS P2 (OCCX-057)"
let windows_platform_deferred = "Windows P2 (OCCX-058)"
