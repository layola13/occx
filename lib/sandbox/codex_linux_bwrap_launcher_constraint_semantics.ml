(* Completeness deepening round 44 (sandbox): linux-sandbox +
   sandboxing bwrap launcher constraint cluster (2026-12-25).

   Census at ad54aa69 vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  Rounds 22-43 deepened every guardian
   production surface; round 43 left the linux-sandbox + sandboxing
   cluster as the next sweep.  A no-definition sweep (upstream
   non-test fn names with no same-name let in occx/lib/sandbox)
   found the launcher/constraint bodies concentrated in
   linux-sandbox/{bundled_bwrap,launcher,inner_exe,mounts,seccomp}
   and sandboxing/bwrap.rs, earlier rounds transcribed under
   renamed forms or as plans.  This module deepens that cluster,
   57 bodies semantic 1:1 under upstream names:
   bundled_bwrap.rs 16 (prepare_bundled_bwrap, seal_bundled_bwrap,
   launcher, running_installation_bwrap, find_bundled_bwrap_for_exe,
   find_program, BundledBwrapLauncher::exec, exec_file,
   find_for_install_context, find_legacy_for_exe,
   legacy_candidates_for_exe, is_executable_file, expected_sha256,
   verify_digest, parse_sha256_hex, bytes_to_hex),
   inner_exe.rs 1 (pin_if_visible), mounts.rs 3 (Op::mode, Op::at,
   BwrapArgs::render_argv), launcher.rs 10 (exec_bwrap,
   insert_mount_verification, initialize_bwrap_launcher,
   preferred_bwrap_launcher, system_bwrap_launcher_for_path,
   system_bwrap_launcher_for_path_with_probe,
   preferred_bwrap_supports_argv0, system_bwrap_capabilities,
   exec_system_bwrap, plus the factored --as-pid-1 insertion),
   seccomp.rs 7 (apply_seccomp_to_current_thread,
   should_install_network_seccomp, network_seccomp_mode,
   set_no_new_privs, install_network_seccomp_filter_on_current_thread,
   deny_syscall, add_syscall_rules), sandboxing/bwrap.rs 20
   (system_bwrap_warning, should_warn_about_system_bwrap,
   system_bwrap_warning_for_path,
   system_bwrap_has_user_namespace_access, is_wsl1,
   proc_version_indicates_wsl1, is_user_namespace_failure,
   find_system_bwrap_in_path, find_pre_sandbox_executable_in_path,
   ExecutableCandidate::system_bwrap, ExecutableCandidate::program,
   ExecutableCandidate::host_modifiable, host_writable,
   host_can_replace_entry, find_executable_candidate_in_path,
   find_executable_in_search_paths, find_candidate_in_search_paths,
   current_user_can_replace_child, sticky_directory_allows_replacement,
   current_user_can_modify).

   Constraint-type surface, so the selftest carries negative probes
   (system-interception assertions), not only positive shapes:
   digest mismatch / oversized / non-executable bundle rejected,
   relative mount destination and stdio mount fd rejected,
   mount-verification flags refused without the trusted inner stage,
   Hidden proc access never pins the inner exe, require_system /
   sealed-bundle / native-fd-mount launcher gates panic or exit 8
   instead of falling back, seccomp Restricted denies connect and
   AF_INET socket while allowing AF_UNIX, VmSocketRestricted denies
   AF_VSOCK only, agent-modifiable / under-cwd / checkout bwrap
   candidates are skipped, failed policy resolution disqualifies the
   whole lookup, WSL1 and user-namespace failures warn.

   Production deviations fixed in codex_bwrap.ml:
   (1) bundled_bwrap_candidates duplicated /codex-resources/bwrap
   for an exe directly under / (parent of / is None upstream, not /)
   and prefixed ./ for a bare exe name (Path::parent("codex") is
   Some(""), joins stay relative without ./); it now follows Rust
   Path::parent/join semantics via legacy_candidates_for_exe here.
   (2) probe_system_bwrap_capabilities read only stdout, but
   launcher.rs system_bwrap_capabilities checks stdout OR stderr for
   --as-pid-1/--argv0/--perms/--bind-fd/--ro-bind-fd, so a bwrap
   printing help to stderr was rejected as unsupported; the probe
   now captures both streams merged.

   Host effects (file open/metadata, memfd sealing, execv, process
   spawn/probe, statx attributes, faccessat2, policy resolution,
   SHA-256 hashing, prctl/seccomp install) enter as injected
   fields/callbacks invoked in upstream order; candidate order,
   digest/hex parsing, argv splicing, launcher selection gates,
   seccomp rule construction (reused from Codex_seccomp, evaluated
   through Codex_seccomp_domain_policy.simulate_filter), warning
   selection and candidate rejection execute for real.  Mount
   rendering reuses Codex_bwrap.render_mounts_preserved; capability
   parsing reuses Codex_bwrap.capabilities_of_help_text.
   No platform arms; platform_verified = false.
   Approximations: paths are plain strings with Rust parent/join
   semantics for the shapes upstream constructs (no normalization of
   . or .. components, matching PathBuf::join); io errors are
   (kind, message) pairs; OCaml int stands in for u64/usize.
   ococ overlap registered only: ococ platform.ml which-shape was
   already noted in codex_bwrap.ml; no ococ bwrap launcher code. *)

let platform_verified = false
let deepened_count = 57

module B = Codex_bwrap
module S = Codex_seccomp
module D = Codex_seccomp_domain_policy

(* ---- Rust Path::parent / PathBuf::join, constructed shapes ---- *)

let path_parent path =
  let n = String.length path in
  if n = 0 then None
  else if path = "/" then None
  else
    (* Trailing slashes are not a component (except root). *)
    let rec trim i =
      if i > 1 && path.[i - 1] = '/' then trim (i - 1) else i
    in
    let m = trim n in
    match String.rindex_from_opt path (m - 1) '/' with
    | None -> Some ""
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)

let path_join dir name =
  if String.length name > 0 && name.[0] = '/' then name
  else if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

let path_file_name path =
  let n = String.length path in
  if n = 0 || path = "/" then None
  else
    let rec trim i =
      if i > 1 && path.[i - 1] = '/' then trim (i - 1) else i
    in
    let m = trim n in
    match String.rindex_from_opt path (m - 1) '/' with
    | None -> Some (String.sub path 0 m)
    | Some i -> Some (String.sub path (i + 1) (m - i - 1))

let path_ancestors path =
  let rec go acc p =
    match path_parent p with
    | None -> List.rev (p :: acc)
    | Some parent -> if parent = p then List.rev (p :: acc) else go (p :: acc) parent
  in
  go [] path

let contains = B.contains

(* ================= bundled_bwrap.rs ================= *)

let sha256_hex_len = 64
let null_sha256_digest = String.make 32 '\000'
let bundled_bwrap_max_bytes = 8 * 1024 * 1024
let bundled_bwrap_digest_verification_failure_exit_code = 8

type io_error = { kind : string; message : string }

let io_other message = { kind = "Other"; message }

(* bytes_to_hex: lowercase hex, high nibble first. *)
let bytes_to_hex bytes =
  let hex = "0123456789abcdef" in
  let buf = Buffer.create (2 * String.length bytes) in
  String.iter
    (fun c ->
      let b = Char.code c in
      Buffer.add_char buf hex.[b lsr 4];
      Buffer.add_char buf hex.[b land 0x0f])
    bytes;
  Buffer.contents buf

(* parse_sha256_hex: exactly 64 hex chars; per-byte radix error
   wording is Rust u8::from_str_radix's. *)
let parse_sha256_hex raw =
  if String.length raw <> sha256_hex_len then
    Error
      (Printf.sprintf "expected %d hex characters, got %d" sha256_hex_len
         (String.length raw))
  else
    let digit c =
      match c with
      | '0' .. '9' -> Some (Char.code c - Char.code '0')
      | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
      | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
      | _ -> None
    in
    let out = Bytes.make 32 '\000' in
    let rec go index =
      if index = 32 then Ok (Bytes.to_string out)
      else
        let start = index * 2 in
        match (digit raw.[start], digit raw.[start + 1]) with
        | Some hi, Some lo ->
            Bytes.set out index (Char.chr ((hi lsl 4) lor lo));
            go (index + 1)
        | _ ->
            Error
              (Printf.sprintf
                 "invalid hex byte at offset %d: invalid digit found in \
                  string"
                 start)
    in
    go 0

(* expected_sha256: compile-time CODEX_BWRAP_SHA256; absent or the
   null digest means no expected digest; malformed panics.  The
   OnceLock cache is the caller's ref. *)
let expected_sha256 ~cache raw_digest =
  match !cache with
  | Some value -> value
  | None ->
      let value =
        match raw_digest with
        | None -> None
        | Some raw -> (
            match parse_sha256_hex raw with
            | Error err ->
                failwith
                  (Printf.sprintf "invalid CODEX_BWRAP_SHA256 value: %s" err)
            | Ok digest ->
                if digest = null_sha256_digest then None else Some digest)
      in
      cache := Some value;
      value

(* verify_digest: no expected digest is Ok without reading; read
   errors and mismatch carry upstream wording.  [read_chunk]
   returns the next chunk ("" at EOF) or an error message;
   [sha256] hashes the concatenated bytes (host effect). *)
let verify_digest ~read_chunk ~sha256 expected path =
  match expected with
  | None -> Ok ()
  | Some expected ->
      let buf = Buffer.create 8192 in
      let rec loop () =
        match read_chunk () with
        | Error err ->
            Error
              (Printf.sprintf
                 "failed to read bundled bubblewrap %s for digest \
                  verification: %s"
                 path err)
        | Ok "" -> Ok ()
        | Ok chunk ->
            Buffer.add_string buf chunk;
            loop ()
      in
      (match loop () with
       | Error _ as e -> e
       | Ok () ->
           let actual = sha256 (Buffer.contents buf) in
           if actual = expected then Ok ()
           else
             Error
               (Printf.sprintf
                  "bundled bubblewrap digest mismatch for %s: expected \
                   sha256:%s, got sha256:%s"
                  path (bytes_to_hex expected) (bytes_to_hex actual)))

(* is_executable_file: regular file with any execute bit; metadata
   failure is false. *)
let is_executable_file ~metadata path =
  match metadata path with
  | None -> false
  | Some (is_file, mode) -> is_file && mode land 0o111 <> 0

(* legacy_candidates_for_exe: exe_dir/codex-resources/bwrap,
   parent/codex-resources/bwrap, exe_dir/bwrap, bazel candidate.
   No parent for the exe at all means no candidates. *)
let legacy_candidates_for_exe exe bazel_candidate =
  match path_parent exe with
  | None -> []
  | Some exe_dir ->
      [ path_join (path_join exe_dir "codex-resources") "bwrap" ]
      @ (match path_parent exe_dir with
         | Some package_target_dir ->
             [ path_join (path_join package_target_dir "codex-resources") "bwrap" ]
         | None -> [])
      @ [ path_join exe_dir "bwrap" ]
      @ (match bazel_candidate with Some p -> [ p ] | None -> [])

(* find_legacy_for_exe: first executable candidate, normalized to an
   absolute path; a relative winner panics upstream. *)
let find_legacy_for_exe ~metadata exe bazel_candidate =
  match
    List.find_opt
      (is_executable_file ~metadata)
      (legacy_candidates_for_exe exe bazel_candidate)
  with
  | None -> None
  | Some path ->
      if String.length path > 0 && path.[0] = '/' then Some path
      else
        failwith
          (Printf.sprintf
             "failed to normalize bundled bubblewrap path %s: path is not \
              absolute"
             path)

(* find_for_install_context: bundled_resource("bwrap") filtered by
   is_executable_file. *)
let find_for_install_context ~metadata bundled_resource =
  match bundled_resource with
  | Some path when is_executable_file ~metadata path -> Some path
  | _ -> None

(* find_program: install context first, legacy/bazel fallback. *)
let find_program ~metadata ~bundled_resource ~exe ~bazel_candidate =
  match find_for_install_context ~metadata bundled_resource with
  | Some _ as found -> found
  | None -> find_legacy_for_exe ~metadata exe bazel_candidate

(* running_installation_bwrap: current install context, exe as
   given, cwd "." for the bazel candidate. *)
let running_installation_bwrap ~metadata ~bundled_resource ~exe
    ~bazel_candidate =
  find_program ~metadata ~bundled_resource ~exe ~bazel_candidate

(* launcher(): running installation bwrap for current_exe. *)
let launcher ~metadata ~bundled_resource ~current_exe ~bazel_candidate =
  match current_exe with
  | None -> None
  | Some exe ->
      running_installation_bwrap ~metadata ~bundled_resource ~exe
        ~bazel_candidate

(* find_bundled_bwrap_for_exe: canonicalize the exe first (failure
   is None), then find_program for its install context. *)
let find_bundled_bwrap_for_exe ~metadata ~canonicalize ~bundled_resource
    ~bazel_candidate exe =
  match canonicalize exe with
  | None -> None
  | Some exe -> find_program ~metadata ~bundled_resource ~exe ~bazel_candidate

type prepared_bundled_bwrap =
  | Prepared_none
  | Prepared_error of io_error
  | Prepared_source of { program : string; fd : int }

(* prepare_bundled_bwrap: resolve + open the running installation
   bwrap once (O_NONBLOCK, must be a regular file, fd moved above
   stdio); the returned initializer seals on each call, replaying
   the captured error kind/message.  Host effects injected. *)
let prepare_bundled_bwrap ~find ~open_nonblock ~is_regular_file
    ~move_fd_above_stdio ~seal exe =
  let source =
    match find exe with
    | None -> Prepared_none
    | Some program -> (
        match open_nonblock program with
        | Error err -> Prepared_error err
        | Ok fd ->
            if not (is_regular_file fd) then
              Prepared_error (io_other "invalid bundled bubblewrap file")
            else
              match move_fd_above_stdio fd with
              | Error err -> Prepared_error err
              | Ok fd -> Prepared_source { program; fd })
  in
  fun () ->
    match source with
    | Prepared_none -> Ok None
    | Prepared_error err -> Error { kind = err.kind; message = err.message }
    | Prepared_source { program; fd } -> (
        match seal ~fd ~path:program with
        | Ok sealed -> Ok (Some sealed)
        | Error _ as e -> e)

type seal_outcome =
  | Seal_ok of int (* sealed memfd, moved above stdio *)
  | Seal_error of io_error

(* seal_bundled_bwrap decision stages, host effects injected:
   expected digest required (Unsupported without one); size cap
   8 MiB; exec permission on the same inode; reads bounded to the
   inspected size; RLIMIT_FSIZE failure authenticates first, then
   Unsupported (short read is UnexpectedEof); memfd
   CLOEXEC|ALLOW_SEALING|EXEC with INVAL retry without EXEC,
   NOSYS/ACCESS/PERM map to Unsupported; copy, seal
   WRITE|GROW|SHRINK|SEAL, rewind, verify (InvalidData on
   mismatch), reopen read-only, move above stdio. *)
let seal_bundled_bwrap ~expected ~size ~access_exec ~rlimit_fsize
    ~verify_bounded ~memfd_create ~copy_and_seal ~verify_image ~reopen
    ~move_fd_above_stdio ~path =
  let unsupported = { kind = "Unsupported"; message = "unsupported" } in
  match expected with
  | None -> Seal_error unsupported
  | Some expected ->
      if size > bundled_bwrap_max_bytes then
        Seal_error (io_other "bundled bwrap exceeds 8 MiB")
      else
        match access_exec () with
        | Error err -> Seal_error err
        | Ok () -> (
            match rlimit_fsize () with
            | Error _ -> (
                match verify_bounded expected path with
                | Error message ->
                    Seal_error { kind = "InvalidData"; message }
                | Ok remaining ->
                    if remaining <> 0 then
                      Seal_error
                        { kind = "UnexpectedEof";
                          message = "failed to fill whole buffer" }
                    else Seal_error unsupported)
            | Ok limit when size > limit -> (
                (* Authenticate before treating the limit as
                   unsupported. *)
                match verify_bounded expected path with
                | Error message ->
                    Seal_error { kind = "InvalidData"; message }
                | Ok remaining ->
                    if remaining <> 0 then
                      Seal_error
                        { kind = "UnexpectedEof";
                          message = "failed to fill whole buffer" }
                    else Seal_error unsupported)
            | Ok _ -> (
                let memfd_error errno =
                  match errno with
                  | "ENOSYS" | "EACCES" | "EPERM" ->
                      { kind = "Unsupported"; message = errno }
                  | _ -> io_other errno
                in
                let created =
                  match memfd_create ~exec:true with
                  | Error "EINVAL" -> memfd_create ~exec:false
                  | result -> result
                in
                match created with
                | Error errno -> Seal_error (memfd_error errno)
                | Ok image_fd -> (
                    match copy_and_seal image_fd with
                    | Error errno -> Seal_error (memfd_error errno)
                    | Ok () -> (
                        match verify_image expected path with
                        | Error message ->
                            Seal_error { kind = "InvalidData"; message }
                        | Ok () -> (
                            match reopen image_fd with
                            | Error err -> Seal_error err
                            | Ok fd -> (
                                match move_fd_above_stdio fd with
                                | Error err -> Seal_error err
                                | Ok fd -> Seal_ok fd))))))

(* exec_file: preserved files inheritable, execv /proc/self/fd/<fd>;
   failure panics with upstream wording.  Returns the plan the host
   executes. *)
let exec_file ~fd ~argv ~preserved_files =
  let fd_path = Printf.sprintf "/proc/self/fd/%d" fd in
  (fd_path, argv, preserved_files)

let exec_file_failure_message ~fd err =
  Printf.sprintf "failed to exec bundled bubblewrap via /proc/self/fd/%d: %s"
    fd err

type bundled_exec_outcome =
  | Bundled_exec of string * string list * int list
  | Bundled_exec_exit of int * string (* exit code, stderr line *)

(* BundledBwrapLauncher::exec: open (panic on failure), verify
   digest (mismatch prints and exits 8), then exec_file. *)
let bundled_launcher_exec ~open_file ~verify ~expected ~program ~argv
    ~preserved_files =
  match open_file program with
  | Error err ->
      failwith
        (Printf.sprintf "failed to open bundled bubblewrap %s: %s" program err)
  | Ok fd -> (
      match verify fd expected program with
      | Error message ->
          Bundled_exec_exit
            (bundled_bwrap_digest_verification_failure_exit_code, message)
      | Ok () -> (let a,b,c = exec_file ~fd ~argv ~preserved_files in Bundled_exec (a,b,c)))

(* ================= inner_exe.rs ================= *)

type proc_access = Proc_fresh | Proc_hidden | Proc_inherited

(* pin_if_visible: Hidden never pins; Fresh always; Inherited only
   when /proc/self/fd/<fd> and the exe share (dev, ino).  Pinning
   rewrites argv[separator+1] to the fd path and inserts
   --inner-exe-fd=<fd> right after it.  Missing separator errors. *)
let pin_if_visible ~proc_access ~fd ~fd_identity ~exe_identity argv =
  if proc_access = Proc_hidden then Ok (false, argv)
  else
    let rec find_separator index = function
      | [] -> None
      | "--" :: _ -> Some index
      | _ :: rest -> find_separator (index + 1) rest
    in
    match find_separator 0 argv with
    | None -> Error (io_other "missing inner command")
    | Some separator ->
        let fd_path = Printf.sprintf "/proc/self/fd/%d" fd in
        let use_fd =
          match proc_access with
          | Proc_fresh -> true
          | Proc_hidden -> false
          | Proc_inherited -> (
              match (fd_identity, exe_identity) with
              | Some a, Some b -> a = b
              | _ -> false)
        in
        if not use_fd then Ok (false, argv)
        else
          let argv =
            List.mapi
              (fun i arg -> if i = separator + 1 then fd_path else arg)
              argv
          in
          let rec insert index = function
            | [] -> [ Printf.sprintf "--inner-exe-fd=%d" fd ]
            | arg :: rest ->
                if index = separator + 2 then
                  Printf.sprintf "--inner-exe-fd=%d" fd :: arg :: rest
                else arg :: insert (index + 1) rest
          in
          Ok (true, insert 0 argv)

(* ================= mounts.rs ================= *)

(* Op::mode / Op::at reuse the verified Codex_bwrap mount algebra. *)
let op_mode = B.op_mode
let op_at = B.at

(* BwrapArgs::render_argv: render mounts (relative destination and
   stdio fd rejected inside render_mounts_preserved), insert mount
   verification into the trusted stage when present, splice mount
   args after --die-with-parent (or at the front). *)
let render_argv ~fd_binds ~mounts ~args ~insert_verification =
  match B.render_mounts_preserved ~fd_binds mounts with
  | Error message -> Error (io_other message)
  | Ok (mount_args, verify, preserved) -> (
      let argv_result =
        if verify = [] then Ok args
        else insert_verification args verify
      in
      match argv_result with
      | Error message -> Error (io_other message)
      | Ok argv ->
          let rec splice index = function
            | [] -> mount_args
            | "--die-with-parent" :: rest ->
                "--die-with-parent" :: (mount_args @ rest)
            | arg :: rest -> arg :: splice (index + 1) rest
          in
          let has_die_with_parent = List.mem "--die-with-parent" argv in
          let argv =
            if has_die_with_parent then splice 0 argv else mount_args @ argv
          in
          Ok (argv, preserved))

(* ================= launcher.rs ================= *)

type system_bwrap_launcher = {
  program : string;
  supports_argv0 : bool;
  supports_fd_binds : bool;
}

type bubblewrap_launcher =
  | Launcher_system of system_bwrap_launcher * string (* candidate *)
  | Launcher_bundled of string
  | Launcher_sealed of int
  | Launcher_unavailable

(* insert_mount_verification: verification flags belong to the
   trusted Codex stage, never the user command: splice them right
   after the inner command, only when --apply-seccomp-then-exec
   appears before the next separator. *)
let insert_mount_verification argv verification_args =
  let rec find_separator index = function
    | [] -> None
    | "--" :: _ -> Some index
    | _ :: rest -> find_separator (index + 1) rest
  in
  match find_separator 0 argv with
  | None -> Error "bubblewrap argv is missing the command separator '--'"
  | Some separator ->
      let inner = separator + 1 in
      if inner >= List.length argv then
        Error "bubblewrap argv is missing the inner command after '--'"
      else
        let after_inner =
          List.filteri (fun i _ -> i > inner) argv
        in
        let rec trusted = function
          | [] -> false
          | "--" :: _ -> false
          | "--apply-seccomp-then-exec" :: _ -> true
          | _ :: rest -> trusted rest
        in
        if not (trusted after_inner) then
          Error "descriptor-backed mounts require the trusted inner sandbox stage"
        else
          let rec splice index = function
            | [] -> verification_args
            | arg :: rest ->
                if index = inner + 1 then verification_args @ (arg :: rest)
                else arg :: splice (index + 1) rest
          in
          Ok (splice 0 argv)

type exec_bwrap_outcome =
  | Exec_system of { program : string; argv : string list; transparent_tcp : bool }
  | Exec_bundled of string * string list
  | Exec_sealed of int * string list
  | Exec_unavailable_panic of string

(* exec_bwrap: native fd binds unless a system bwrap lacks them;
   --as-pid-1 inserted at argv[1] when --unshare-pid precedes the
   separator; transparent TCP only on the system arm; unavailable
   panics verbatim.  [render] is BwrapArgs::render_argv. *)
let exec_bwrap ~launcher ~transparent_tcp ~render =
  let native_fd_binds =
    match launcher with
    | Launcher_system (system, _) -> system.supports_fd_binds
    | _ -> true
  in
  match render native_fd_binds with
  | Error message -> failwith message
  | Ok argv ->
      let rec unshare_pid = function
        | [] -> false
        | "--" :: _ -> false
        | "--unshare-pid" :: _ -> true
        | _ :: rest -> unshare_pid rest
      in
      let argv =
        if unshare_pid argv then
          match argv with
          | prog :: rest -> prog :: "--as-pid-1" :: rest
          | [] -> argv
        else argv
      in
      (match launcher with
       | Launcher_system (system, _) ->
           Exec_system
             { program = system.program; argv; transparent_tcp }
       | Launcher_bundled program -> Exec_bundled (program, argv)
       | Launcher_sealed fd -> Exec_sealed (fd, argv)
       | Launcher_unavailable ->
           Exec_unavailable_panic B.bubblewrap_unavailable_message)

type fd_mount_support = Allow_legacy | Require_native

type initialize_outcome =
  | Initialize_launcher of bubblewrap_launcher
  | Initialize_panic of string
  | Initialize_exit of int * string

(* initialize_bwrap_launcher selection order: supported system
   bwrap first (fd binds required under Require_native); then
   require_system panic; then sealed-bundle gate (rejected digest
   exits 8, missing sealed copy panics); then bundled; native-fd
   requirement panics without bundled; else unavailable. *)
let initialize_bwrap_launcher_decision ~system_candidate ~require_system
    ~bundled_sealed ~require_sealed_bundle ~bundled_bwrap_rejected
    ~fd_mounts ~bundled_program =
  match system_candidate with
  | Some (system, candidate)
    when system.supports_fd_binds || fd_mounts = Allow_legacy ->
      Initialize_launcher (Launcher_system (system, candidate))
  | _ ->
      if require_system then
        Initialize_panic
          "transparent TCP requires a supported distro bubblewrap on PATH"
      else if require_sealed_bundle then
        match bundled_sealed with
        | Some fd -> Initialize_launcher (Launcher_sealed fd)
        | None ->
            if bundled_bwrap_rejected then
              Initialize_exit
                ( bundled_bwrap_digest_verification_failure_exit_code,
                  "bundled bubblewrap digest mismatch" )
            else
              Initialize_panic
                "no supported system bubblewrap and no verified sealed copy \
                 of bundled bubblewrap"
      else
        match bundled_program with
        | Some program -> Initialize_launcher (Launcher_bundled program)
        | None ->
            if fd_mounts = Require_native then
              Initialize_panic
                "credential projection requires bubblewrap with native \
                 descriptor mounts"
            else Initialize_launcher Launcher_unavailable

(* initialize_bwrap_launcher OnceLock shape: the initializer runs
   once; later calls return the stored system candidate (or None)
   without re-running gates. *)
let initialize_bwrap_launcher ~cell decide =
  let launcher =
    match !cell with
    | Some launcher -> launcher
    | None -> (
        match decide () with
        | Initialize_launcher launcher ->
            cell := Some launcher;
            launcher
        | Initialize_panic message -> failwith message
        | Initialize_exit (code, _message) -> exit code)
  in
  match launcher with
  | Launcher_system (_, candidate) -> Some candidate
  | Launcher_bundled _ | Launcher_sealed _ | Launcher_unavailable -> None

(* preferred_bwrap_launcher: panics before initialization. *)
let preferred_bwrap_launcher cell =
  match !cell with
  | Some launcher -> launcher
  | None ->
      failwith "bubblewrap launcher must be initialized with the command's permissions"

(* system_bwrap_capabilities: --help stdout OR stderr must mention
   --as-pid-1; argv0/perms/fd-binds (both flags) likewise. *)
let system_bwrap_capabilities ~stdout ~stderr =
  let either flag = contains stdout flag || contains stderr flag in
  if not (either "--as-pid-1") then None
  else
    Some
      { B.supports_argv0 = either "--argv0";
        supports_perms = either "--perms";
        supports_fd_binds = either "--bind-fd" && either "--ro-bind-fd" }

(* system_bwrap_launcher_for_path_with_probe: regular file, probe
   succeeds, --perms required; relative program panics on
   normalization. *)
let system_bwrap_launcher_for_path_with_probe ~is_file ~probe path =
  if not (is_file path) then None
  else
    match probe path with
    | Some ({ B.supports_perms = true; _ } as caps) ->
        if String.length path = 0 || path.[0] <> '/' then
          failwith
            (Printf.sprintf
               "failed to normalize system bubblewrap path %s: path is not \
                absolute"
               path)
        else
          Some
            { program = path;
              supports_argv0 = caps.B.supports_argv0;
              supports_fd_binds = caps.B.supports_fd_binds }
    | _ -> None

let system_bwrap_launcher_for_path ~is_file ~probe path =
  system_bwrap_launcher_for_path_with_probe ~is_file ~probe path

(* preferred_bwrap_supports_argv0: bundled/sealed/unavailable count
   as supporting argv0. *)
let preferred_bwrap_supports_argv0 = function
  | Launcher_system (system, _) -> system.supports_argv0
  | Launcher_bundled _ | Launcher_sealed _ | Launcher_unavailable -> true

(* exec_system_bwrap plan + failure wording. *)
let exec_system_bwrap ~program ~argv = (program, argv)

let exec_system_bwrap_failure_message ~program err =
  Printf.sprintf "failed to exec system bubblewrap %s: %s" program err

(* ================= seccomp.rs ================= *)

type proxy_routing = S.proxy_routing =
  | Explicit
  | Transparent_tcp

type network_seccomp_mode = S.network_seccomp_mode =
  | Restricted
  | Proxy_routed of proxy_routing
  | Vm_socket_restricted

(* should_install_network_seccomp: managed-network sessions stay
   fail-closed even for full-network policies. *)
let should_install_network_seccomp = S.should_install_network_seccomp

let network_seccomp_mode = S.network_seccomp_mode

(* set_no_new_privs decision: prctl result 0 is Ok, else the OS
   error.  The syscall itself is the host effect. *)
let set_no_new_privs ~prctl =
  match prctl () with
  | 0 -> Ok ()
  | _ -> Error "prctl(PR_SET_NO_NEW_PRIVS) failed"

(* deny_syscall / add_syscall_rules over the verified rule table:
   empty rule vec is an unconditional deny; x32 expansion adds the
   flagged native number and separate x32 numbers flagged and
   unflagged. *)
let deny_syscall nr name =
  { S.nr; name; rules = [ [] ] }

let add_syscall_rules entries = S.expand_x32 entries

(* install_network_seccomp_filter_on_current_thread: rule map for
   the mode (Codex_seccomp.rules_for_mode), Errno(EPERM) on match,
   Allow by default; unsupported arch is unimplemented upstream. *)
let install_network_seccomp_filter_on_current_thread ~arch
    ?dangerously_allow_all_unix_sockets mode =
  D.filter_for_arch arch ?dangerously_allow_all_unix_sockets mode

(* apply_seccomp_to_current_thread: mode selection incl. the
   VmSocketRestricted fallback for filesystem-restricted policies,
   then no_new_privs before installing the filter.  Returns the
   installed mode (None = nothing installed). *)
let apply_seccomp_to_current_thread ~network_enabled ~managed_network
    ~proxy_routing ~has_full_disk_write_access ~set_no_new_privs:install_nnp
    ~install_filter =
  let mode =
    match
      network_seccomp_mode ~network_enabled
        ~allow_network_for_proxy:managed_network ~proxy_routing
    with
    | Some _ as mode -> mode
    | None ->
        if has_full_disk_write_access then None
        else Some Vm_socket_restricted
  in
  match mode with
  | None -> Ok None
  | Some mode -> (
      match install_nnp () with
      | Error _ as e -> e
      | Ok () -> (
          match install_filter mode with
          | Ok () -> Ok (Some mode)
          | Error _ as e -> e))

(* Negative-probe evaluation: would the installed filter deny this
   syscall (nr, args) with EPERM on x86_64? *)
let seccomp_denies mode ~nr ~args =
  let entries = add_syscall_rules (S.rules_for_mode mode) in
  D.simulate_filter ~arch:D.Arch_x86_64
    ~call_arch:S.audit_arch_x86_64 entries ~nr ~args
  = D.Seccomp_errno S.eperm

(* ================= sandboxing/bwrap.rs ================= *)

let system_bwrap_program = B.system_bwrap_program
let missing_bwrap_warning = B.missing_bwrap_warning
let user_namespace_warning = B.user_namespace_warning
let wsl1_bwrap_warning = B.wsl1_bwrap_warning
let user_namespace_failures = B.user_namespace_failures
let system_bwrap_probe_timeout_ms = B.system_bwrap_probe_timeout_ms
let system_bwrap_probe_poll_interval_ms =
  B.system_bwrap_probe_poll_interval_ms
let system_bwrap_probe_stderr_limit_bytes =
  B.system_bwrap_probe_stderr_limit_bytes

(* proc_version_indicates_wsl1: first wsl<digits> marker decides
   (version == 1); unparseable markers are skipped; fallback is
   microsoft without microsoft-standard. *)
let proc_version_indicates_wsl1 proc_version =
  let lower = String.lowercase_ascii proc_version in
  let n = String.length lower in
  let rec search from =
    if from + 3 > n then None
    else if String.sub lower from 3 = "wsl" then
      let start = from + 3 in
      let rec digits i =
        if i < n && lower.[i] >= '0' && lower.[i] <= '9' then digits (i + 1)
        else i
      in
      let stop = digits start in
      if stop = start then search start
      else
        match int_of_string_opt (String.sub lower start (stop - start)) with
        | Some version -> Some (version = 1)
        | None -> search start
    else search (from + 1)
  in
  match search 0 with
  | Some result -> result
  | None ->
      contains lower "microsoft"
      && not (contains lower "microsoft-standard")

(* is_wsl1: /proc/version read failure is false. *)
let is_wsl1 ~read_proc_version =
  match read_proc_version () with
  | None -> false
  | Some contents -> proc_version_indicates_wsl1 contents

(* is_user_namespace_failure: any known failure substring in the
   probe stderr. *)
let is_user_namespace_failure stderr =
  List.exists (contains stderr) user_namespace_failures

type user_namespace_probe_outcome =
  | Probe_spawn_error (* treated as access *)
  | Probe_exited of { success : bool; stderr : string }
  | Probe_timeout (* killed; treated as access *)
  | Probe_wait_error (* killed; treated as access *)

(* system_bwrap_has_user_namespace_access decision over the probe
   outcome (spawn --unshare-user --unshare-net --ro-bind / /
   /bin/true, bounded stderr, deadline kill): only an exited probe
   with a known failure substring reports no access. *)
let system_bwrap_has_user_namespace_access = function
  | Probe_spawn_error | Probe_timeout | Probe_wait_error -> true
  | Probe_exited { success; stderr } ->
      success || not (is_user_namespace_failure stderr)

(* system_bwrap_warning_for_path: WSL1 first, then missing, then
   user-namespace access. *)
let system_bwrap_warning_for_path ~wsl1 ~has_user_namespace_access path =
  if wsl1 then Some wsl1_bwrap_warning
  else
    match path with
    | None -> Some missing_bwrap_warning
    | Some path ->
        if not (has_user_namespace_access path) then
          Some user_namespace_warning
        else None

(* should_warn_about_system_bwrap: platform sandbox required for
   the runtime permissions, no managed-network requirements. *)
let should_warn_about_system_bwrap ~requires_platform_sandbox =
  requires_platform_sandbox

(* system_bwrap_warning: no warning when no platform sandbox is
   required; otherwise resolve the system bwrap and warn by path. *)
let system_bwrap_warning ~requires_platform_sandbox ~find_system_bwrap
    ~wsl1 ~has_user_namespace_access =
  if not (should_warn_about_system_bwrap ~requires_platform_sandbox) then None
  else
    system_bwrap_warning_for_path ~wsl1 ~has_user_namespace_access
      (find_system_bwrap ())

type executable_candidate = {
  lookup : string;
  resolved_alias : string;
  program : string;
}

(* ExecutableCandidate::program *)
let candidate_program candidate = candidate.program

(* host_writable: not host-modifiable or read-only mount is false;
   immutable/append/verity attributes are Unsupported. *)
let host_writable ~can_modify ~readonly_mount ~attributes =
  match can_modify with
  | Error _ as e -> e
  | Ok false -> Ok false
  | Ok true ->
      if readonly_mount then Ok false
      else if
        List.exists
          (fun attr -> List.mem attr attributes)
          [ "immutable"; "append"; "verity" ]
      then Error "Unsupported"
      else Ok true

(* host_can_replace_entry: no parent, unwritable parent, or sticky
   protection is false; immutable/append Unsupported; symlink
   replaceable; mount root not replaceable; unknown mount-root
   attribute Unsupported. *)
let host_can_replace_entry ~parent_writable ~sticky_allows ~attributes
    ~is_symlink ~mount_root_known ~is_mount_root child =
  match path_parent child with
  | None -> Ok false
  | Some _ -> (
      match parent_writable with
      | Error _ as e -> e
      | Ok false -> Ok false
      | Ok true -> (
          match sticky_allows with
          | Error _ as e -> e
          | Ok false -> Ok false
          | Ok true ->
              if
                List.exists
                  (fun attr -> List.mem attr attributes)
                  [ "immutable"; "append" ]
              then Error "Unsupported"
              else if is_symlink then Ok true
              else if not mount_root_known then Error "Unsupported"
              else Ok (not is_mount_root)))

(* ExecutableCandidate::host_modifiable: program writability plus
   replacement checks over lookup/alias/program ancestors with a
   file name, deduplicated; first true wins, errors remembered
   and only surfaced when nothing is modifiable. *)
let candidate_host_modifiable ~check_program ~check_replace candidate =
  let seen = ref [] in
  let ancestors =
    [ candidate.lookup; candidate.resolved_alias; candidate.program ]
    |> List.concat_map path_ancestors
    |> List.filter (fun child ->
           path_file_name child <> None
           && not (List.mem child !seen)
           && (seen := child :: !seen; true))
  in
  let checks =
    (fun () -> check_program candidate.program)
    :: List.map (fun child () -> check_replace child) ancestors
  in
  let rec go unknown = function
    | [] -> (match unknown with Some err -> Error err | None -> Ok false)
    | check :: rest -> (
        match check () with
        | Ok true -> Ok true
        | Ok false -> go unknown rest
        | Error err -> go (Some err) rest)
  in
  go None checks

(* sticky_directory_allows_replacement: root always; non-sticky or
   parent owned by euid always; else child must be owned by euid. *)
let sticky_directory_allows_replacement ~euid ~parent_mode ~parent_uid
    ~child_uid =
  if euid = 0 then Ok true
  else if parent_mode land 0o1000 = 0 || parent_uid = euid then Ok true
  else Ok (child_uid = euid)

(* current_user_can_replace_child: parent modifiable and sticky
   allows; unknown counts as replaceable (unwrap_or(true)). *)
let current_user_can_replace_child ~can_modify_parent ~sticky_allows =
  (match can_modify_parent with Ok value -> value | Error _ -> true)
  && (match sticky_allows with Ok value -> value | Error _ -> true)

(* current_user_can_modify: owner can always modify (chmod);
   otherwise faccessat2 W_OK; EACCES/EROFS false, other errors
   propagate. *)
let current_user_can_modify ~owner_uid ~euid ~faccessat2 =
  if owner_uid = euid then Ok true
  else
    match faccessat2 () with
    | Ok () -> Ok true
    | Error ("EACCES" | "EROFS") -> Ok false
    | Error errno -> Error errno

(* find_candidate_in_search_paths rejection core.  Each PATH hit
   carries the host/policy facts upstream computes; a hit is
   skipped when relative, replaceable through an ancestor, under a
   non-root cwd (alias or program), policy+host writable (alias or
   program), or a modifiable checkout bwrap (program == "bwrap",
   host-modifiable, .git in an ancestor above the program).
   Failed policy resolution disqualifies the entire lookup. *)
type candidate_facts = {
  facts_candidate : executable_candidate;
  lookup_replaceable : bool;
  alias_under_cwd : bool;
  alias_writable : bool;
  alias_replaceable : bool;
  program_under_cwd : bool;
  program_writable : bool;
  program_replaceable : bool;
  program_host_modifiable : bool;
  checkout_ancestor : bool;
}

let find_candidate_in_search_paths ~program ~cwd_is_root
    ~policy_resolution_failed hits =
  let accepted hit =
    let candidate = hit.facts_candidate in
    let absolute =
      String.length candidate.lookup > 0 && candidate.lookup.[0] = '/'
    in
    absolute
    && not hit.lookup_replaceable
    && not ((not cwd_is_root) && hit.alias_under_cwd)
    && not hit.alias_writable
    && not hit.alias_replaceable
    && not
         (program = system_bwrap_program
         && hit.program_host_modifiable && hit.checkout_ancestor)
    && not ((not cwd_is_root) && hit.program_under_cwd)
    && not hit.program_writable
    && not hit.program_replaceable
  in
  let candidate = List.find_opt accepted hits in
  if policy_resolution_failed then None
  else Option.map (fun hit -> hit.facts_candidate) candidate

(* find_executable_in_search_paths / find_executable_candidate_in_path
   / find_pre_sandbox_executable_in_path / find_system_bwrap_in_path
   / ExecutableCandidate::system_bwrap: program projections over
   the candidate search. *)
let find_executable_in_search_paths ~program ~cwd_is_root
    ~policy_resolution_failed hits =
  Option.map candidate_program
    (find_candidate_in_search_paths ~program ~cwd_is_root
       ~policy_resolution_failed hits)

let find_executable_candidate_in_path ~program ~cwd_is_root
    ~policy_resolution_failed hits =
  find_candidate_in_search_paths ~program ~cwd_is_root
    ~policy_resolution_failed hits

let find_pre_sandbox_executable_in_path ~cwd_is_root
    ~policy_resolution_failed ~program hits =
  find_executable_in_search_paths ~program ~cwd_is_root
    ~policy_resolution_failed hits

let executable_candidate_system_bwrap ~cwd_is_root ~policy_resolution_failed
    hits =
  find_executable_candidate_in_path ~program:system_bwrap_program ~cwd_is_root
    ~policy_resolution_failed hits

let find_system_bwrap_in_path ~cwd_is_root ~policy_resolution_failed hits =
  Option.map candidate_program
    (executable_candidate_system_bwrap ~cwd_is_root ~policy_resolution_failed
       hits)
