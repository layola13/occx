(* Bubblewrap command construction and external bwrap probing.

   Upstream: codex-rs/linux-sandbox/src/bwrap.rs
   (create_bwrap_command_args / create_filesystem_args mount order,
   BwrapOptions, BwrapNetworkMode, LINUX_PLATFORM_DEFAULT_READ_ROOTS),
   codex-rs/linux-sandbox/src/mounts.rs (Op/Mount/render_argv),
   codex-rs/linux-sandbox/src/launcher.rs (system bwrap capability
   probe, --as-pid-1 insertion, unavailable wording),
   codex-rs/linux-sandbox/src/bundled_bwrap.rs (bundled candidate
   paths, is_executable_file, digest wording),
   codex-rs/sandboxing/src/bwrap.rs (SYSTEM_BWRAP_PROGRAM, warning
   strings, PATH candidate search, user-namespace probe argv).
   Baseline: openai/codex HEAD 52baeae. Decision 8-5: probe external
   bwrap first.

   STUB(codex-rs/linux-sandbox/src/bwrap.rs): the full mount planner
   (fd-pinned sources via --bind-fd/--ro-bind-fd, unreadable glob
   expansion/masking, restricted-read tmpfs root with scoped
   --ro-bind, daemon/credential/helper mounts, synthetic mount
   registry, WSLg masking) is not transcribed in this pass. What is
   transcribed is the SandboxPolicy-level plan upstream produces for
   full-read policies (danger-full-access / external-sandbox /
   read-only / workspace-write): --ro-bind / /, --dev /dev, sorted
   --bind writable roots, --ro-bind protected subpaths, --proc /proc,
   spliced after --die-with-parent, then the namespace/capability
   tail. Missing protected subpaths (e.g. a not-yet-created .codex)
   are masked upstream with synthetic empty mounts; here they are
   skipped when absent on disk (STUB, same file). *)

open Codex_sandbox_policy

(* bwrap.rs: Linux "platform defaults" for `:minimal` split policies. *)
let linux_platform_default_read_roots =
  [ "/bin"; "/sbin"; "/usr"; "/etc"; "/lib"; "/lib64"; "/nix/store";
    "/run/current-system/sw" ]

let max_unreadable_glob_matches = 8192
let wsl_interop_dir = "/run/WSL"
let wslg_distro_root = "/mnt/wslg/distro"

(* ---- mounts.rs: Op / Mount ---- *)

type source = Path of string | Fd of Unix.file_descr

type op =
  | Read of source
  | Write of source
  | Shared_memory
  | File_mask
  | Empty_file
  | Read_only_bytes of string
  | Data of Unix.file_descr * int
  | Tmpfs of int option
  | Dir of int option
  | Remount_read_only
  | Symlink of string
  | Dev
  | Proc

type mount = { dest : string; op : op }

let at op dest = { dest; op }

let op_mode = function
  | Tmpfs mode | Dir mode -> mode
  | Data (_, mode) -> Some mode
  | Read_only_bytes _ -> Some 0o444
  | File_mask -> Some 0
  | _ -> None

(* mounts.rs::render_argv, path-source subset. Fd sources render as
   --bind-fd/--ro-bind-fd when [fd_binds], else /proc/self/fd/<fd>
   plus a --verify-fd-mount marker collected for the launcher. *)
let render_mounts ~fd_binds mounts =
  let args = ref [] in
  let verify = ref [] in
  let push xs = args := !args @ xs in
  let error = ref None in
  List.iter
    (fun { dest; op } ->
      if !error = None then begin
        if not (is_absolute dest) then
          error := Some "relative sandbox mount destination"
        else begin
          (match op_mode op with
           | Some mode -> push [ "--perms"; Printf.sprintf "%03o" mode ]
           | None -> ());
          (match op with
           | Read source | Write source ->
               let writable = match op with Write _ -> true | _ -> false in
               let flag = if writable then "--bind" else "--ro-bind" in
               (match source with
                | Path path -> push [ flag; path ]
                | Fd fd ->
                    let n = Obj.magic fd in
                    if n <= 2 then
                      error := Some "invalid sandbox mount descriptor"
                    else if fd_binds then
                      push [ flag ^ "-fd"; string_of_int n ]
                    else begin
                      verify :=
                        !verify
                        @ [ "--verify-fd-mount";
                            Printf.sprintf "%d:%s" n dest ];
                      push [ flag; Printf.sprintf "/proc/self/fd/%d" n ]
                    end)
           | Shared_memory -> push [ "--bind-try"; "/dev/shm" ]
           | Read_only_bytes _ | Data _ | File_mask | Empty_file ->
               (* STUB(mounts.rs): memfd//dev/null backing file is
                  opened at render time upstream; the fd number is
                  only known then. Render the flag shape with the
                  Data fd when present, else -1 placeholder. *)
               let n =
                 match op with Data (fd, _) -> Obj.magic fd | _ -> -1
               in
               push [ "--ro-bind-data"; string_of_int n ]
           | Tmpfs _ -> push [ "--tmpfs" ]
           | Dir _ -> push [ "--dir" ]
           | Remount_read_only -> push [ "--remount-ro" ]
           | Symlink link -> push [ "--symlink"; link ]
           | Dev -> push [ "--dev" ]
           | Proc -> push [ "--proc" ]);
          push [ dest ]
        end
      end)
    mounts;
  match !error with
  | Some e -> Error e
  | None -> Ok (!args, !verify)

(* ---- bwrap.rs: options / network mode ---- *)

type bwrap_network_mode =
  | Full_access (* keep access to the host network namespace *)
  | Isolated (* remove access to the host network namespace *)
  | Proxy_only (* unshare net; proxy bridge established by helper *)
  | Prepared_proxy (* transparent TCP already isolated the namespace *)

let should_unshare_network = function
  | Isolated | Proxy_only -> true
  | Full_access | Prepared_proxy -> false

type bwrap_options = {
  mount_proc : bool;
  require_command_cwd : bool;
  inherit_pid_namespace : bool;
  network_mode : bwrap_network_mode;
  mask_wsl_interop : bool;
  mask_wslg_distro : bool;
}

let default_bwrap_options =
  { mount_proc = true;
    require_command_cwd = false;
    inherit_pid_namespace = false;
    network_mode = Full_access;
    mask_wsl_interop = false;
    mask_wslg_distro = false }

(* Network mode the linux sandbox helper derives from a policy:
   restricted network is isolated unless a managed proxy routes it. *)
let network_mode_for_policy policy =
  if has_full_network_access policy then Full_access else Isolated

(* create_full_filesystem_args (bwrap.rs): full disk write but network
   isolation still needs bubblewrap. *)
let full_filesystem_mounts options =
  [ at (Write (Path "/")) "/"; at Dev "/dev"; at Shared_memory "/dev/shm" ]
  @ if options.mount_proc then [ at Proc "/proc" ] else []

(* create_filesystem_args for full-read policies (bwrap.rs mount
   order): 1. --ro-bind / /  2. --dev /dev  4. --bind writable roots
   (BTreeMap order: sorted by mount root)  5. --ro-bind protected
   subpaths under each root  then --proc /proc last. *)
let filesystem_mounts policy ~cwd options =
  let writable = get_writable_roots_with_cwd policy ~cwd in
  let writable =
    List.sort (fun a b -> String.compare a.root b.root) writable
  in
  let mounts = ref [ at (Read (Path "/")) "/"; at Dev "/dev" ] in
  List.iter
    (fun wr ->
      mounts := !mounts @ [ at (Write (Path wr.root)) wr.root ];
      if wr.root = "/" then
        (* The root bind shadows the earlier device tree; recreate it. *)
        mounts :=
          !mounts @ [ at Dev "/dev"; at Shared_memory "/dev/shm" ];
      List.iter
        (fun sub ->
          (* STUB(bwrap.rs append_read_only_subpath_args): missing
             subpaths get synthetic empty-file/dir masks upstream;
             skipped here when absent. *)
          if path_exists sub then
            mounts := !mounts @ [ at (Read (Path sub)) sub ])
        wr.read_only_subpaths)
    writable;
  if options.mask_wsl_interop then
    mounts := !mounts @ [ at (Tmpfs None) wsl_interop_dir ];
  if options.mount_proc then mounts := !mounts @ [ at Proc "/proc" ];
  !mounts

(* create_bwrap_command_args (bwrap.rs). Returns the argv after the
   program name, or the command unchanged when both filesystem and
   network are unrestricted. Mounts are spliced in right after
   --die-with-parent (mounts.rs::render_argv). *)
let create_bwrap_command_args ~command ~policy ~sandbox_policy_cwd
    ~command_cwd options =
  let full_filesystem = has_full_disk_write_access policy in
  if full_filesystem && options.network_mode = Full_access then Ok command
  else
    let mounts =
      if full_filesystem then full_filesystem_mounts options
      else filesystem_mounts policy ~cwd:sandbox_policy_cwd options
    in
    match render_mounts ~fd_binds:true mounts with
    | Error e -> Error e
    | Ok (mount_args, _verify) ->
        let args =
          [ "--new-session"; "--die-with-parent" ] @ mount_args
          @ [ "--unshare-user"; "--unshare-ipc" ]
          @ (if options.inherit_pid_namespace then [] else [ "--unshare-pid" ])
          @ (if should_unshare_network options.network_mode then
               [ "--unshare-net" ]
             else [])
        in
        (* Restricted mounts can hide a symlink alias for the command
           cwd; enter the canonical path unless the helper requires
           the exact cwd it checked. *)
        let chdir =
          if full_filesystem then None
          else if options.require_command_cwd then Some command_cwd
          else
            try
              let canonical = Unix.realpath command_cwd in
              if canonical <> command_cwd then Some canonical else None
            with _ -> None
        in
        let args =
          args
          @ (match chdir with Some cwd -> [ "--chdir"; cwd ] | None -> [])
          @ [ "--cap-drop"; "ALL"; "--" ] @ command
        in
        Ok args

(* launcher.rs::exec_bwrap: insert --as-pid-1 at argv[1] when the
   plan unshares the pid namespace. [argv] includes "bwrap" at 0. *)
let insert_as_pid_1 argv =
  let rec before_separator = function
    | [] -> false
    | "--" :: _ -> false
    | "--unshare-pid" :: _ -> true
    | _ :: rest -> before_separator rest
  in
  if before_separator argv then
    match argv with
    | prog :: rest -> prog :: "--as-pid-1" :: rest
    | [] -> argv
  else argv

(* ---- external bwrap probing ---- *)

(* sandboxing/src/bwrap.rs constants, verbatim. *)
let system_bwrap_program = "bwrap"

let missing_bwrap_warning =
  "Codex could not find bubblewrap on PATH. "
  ^ "Install bubblewrap with your OS package manager. "
  ^ "See the sandbox prerequisites: "
  ^ "https://developers.openai.com/codex/concepts/sandboxing#prerequisites. "
  ^ "Codex will use the bundled bubblewrap in the meantime."

let user_namespace_warning =
  "Codex's Linux sandbox uses bubblewrap and needs access to create user \
   namespaces."

let wsl1_bwrap_warning =
  "Codex's Linux sandbox uses bubblewrap, which is not supported on WSL1 "
  ^ "because WSL1 cannot create the required user namespaces. "
  ^ "Use WSL2 for sandboxed shell commands."

let user_namespace_failures =
  [ "loopback: Failed RTM_NEWADDR";
    "loopback: Failed RTM_NEWLINK";
    "setting up uid map: Permission denied";
    "No permissions to create a new namespace" ]

let system_bwrap_probe_timeout_ms = 500
let system_bwrap_probe_poll_interval_ms = 50
let system_bwrap_probe_stderr_limit_bytes = 64 * 1024

(* launcher.rs Unavailable panic, verbatim. *)
let bubblewrap_unavailable_message =
  "bubblewrap is unavailable: no system bwrap was found on PATH and no \
   bundled codex-resources/bwrap binary was found next to the Codex \
   executable"

(* bundled_bwrap.rs::is_executable_file *)
let is_executable_file path =
  try
    let st = Unix.stat path in
    st.Unix.st_kind = Unix.S_REG && st.Unix.st_perm land 0o111 <> 0
  with _ -> false

(* sandboxing/src/bwrap.rs::find_executable_candidate_in_path, core
   selection: first canonical PATH executable. STUB(sandboxing/
   src/bwrap.rs): upstream additionally skips candidates under a
   non-root process cwd and candidates the filesystem policy lets the
   agent modify/replace (host_modifiable checks); those need the
   resolved FileSystemSandboxPolicy from the protocol line. *)
let find_system_bwrap_in_path ?path_env () =
  let path_env =
    match path_env with
    | Some p -> p
    | None -> ( try Sys.getenv "PATH" with Not_found -> "" )
  in
  let dirs = String.split_on_char ':' path_env in
  let rec search = function
    | [] -> None
    | dir :: rest ->
        let dir = if dir = "" then "." else dir in
        let candidate = join dir system_bwrap_program in
        if is_executable_file candidate then
          Some (try Unix.realpath candidate with _ -> candidate)
        else search rest
  in
  search dirs

(* bundled_bwrap.rs::legacy_candidates_for_exe *)
let bundled_bwrap_candidates ~exe =
  let exe_dir =
    match String.rindex_opt exe '/' with
    | Some 0 -> "/"
    | Some i -> String.sub exe 0 i
    | None -> "."
  in
  let parent =
    match String.rindex_opt exe_dir '/' with
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub exe_dir 0 i)
    | None -> None
  in
  [ join (join exe_dir "codex-resources") "bwrap" ]
  @ (match parent with
     | Some p -> [ join (join p "codex-resources") "bwrap" ]
     | None -> [])
  @ [ join exe_dir "bwrap" ]

let find_bundled_bwrap_for_exe ~exe =
  List.find_opt is_executable_file (bundled_bwrap_candidates ~exe)

type bwrap_launcher =
  | System of string
  | Bundled of string
  | Unavailable

(* launcher.rs selection order: system bwrap on PATH first, then the
   bundled codex-resources/bwrap next to the executable (decision
   8-5: probe external first). *)
let preferred_bwrap_launcher ?path_env ~exe () =
  match find_system_bwrap_in_path ?path_env () with
  | Some program -> System program
  | None -> (
      match find_bundled_bwrap_for_exe ~exe with
      | Some program -> Bundled program
      | None -> Unavailable)

(* launcher.rs::system_bwrap_capabilities: parse `bwrap --help`.
   Returns None when --as-pid-1 is absent (unsupported build);
   supports_perms must hold for the launcher to accept the binary. *)
type system_bwrap_capabilities = {
  supports_argv0 : bool;
  supports_perms : bool;
  supports_fd_binds : bool;
}

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub haystack i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let capabilities_of_help_text text =
  if not (contains text "--as-pid-1") then None
  else
    Some
      { supports_argv0 = contains text "--argv0";
        supports_perms = contains text "--perms";
        supports_fd_binds =
          contains text "--bind-fd" && contains text "--ro-bind-fd" }

let probe_system_bwrap_capabilities program =
  (* Probe-binary capture without a shell; PATH-search shape follows
     ococ lib/platform.ml [which] (util/which.ts transcription). *)
  try
    let ic =
      Unix.open_process_args_in program [| program; "--help" |]
    in
    let buf = Buffer.create 4096 in
    (try
       while true do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    ignore (Unix.close_process_in ic);
    capabilities_of_help_text (Buffer.contents buf)
  with _ -> None

let system_bwrap_launcher_for_path program =
  if not (is_file program) then None
  else
    match probe_system_bwrap_capabilities program with
    | Some ({ supports_perms = true; _ } as caps) -> Some (program, caps)
    | _ -> None

(* sandboxing/src/bwrap.rs user-namespace probe argv. *)
let user_namespace_probe_args =
  [ "--unshare-user"; "--unshare-net"; "--ro-bind"; "/"; "/"; "/bin/true" ]

let is_user_namespace_failure stderr =
  List.exists (contains stderr) user_namespace_failures

(* bundled_bwrap.rs digest wording + exit code (lib.rs). *)
let bundled_bwrap_digest_verification_failure_exit_code = 8
let sha256_hex_len = 64

let bundled_bwrap_digest_mismatch_message ~path ~expected_hex ~actual_hex =
  Printf.sprintf
    "bundled bubblewrap digest mismatch for %s: expected sha256:%s, got \
     sha256:%s"
    path expected_hex actual_hex
