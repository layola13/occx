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

   Second pass: missing protected subpaths get synthetic empty
   masks (mask_empty: EmptyFile, or Tmpfs 0o555 + RemountReadOnly
   for metadata directories), ReadOnlyBytes/FileMask/EmptyFile
   render through real memfd//dev/null backing fds, unreadable
   globs expand + mask, and restricted-read plans (tmpfs root +
   scoped --ro-bind read roots) are transcribed. Depth round:
   resolved filesystem_plan mount planning and host-modifiable
   PATH candidate rejection. fd-pinned sources with verify_pin
   TOCTOU checks are in Codex_mount_projection_policy, daemon/
   credential/helper mounts in Codex_linux_helper_mounts, and
   the synthetic mount registry with concurrent cleanup in
   Codex_synthetic_registry -- see COVERAGE.md. ococ reuse: platform.ml [which]
   shape for probing; no ococ mount planner exists to reuse. *)

open Codex_sandbox_policy

(* bwrap.rs: Linux "platform defaults" for `:minimal` split policies. *)
let linux_platform_default_read_roots =
  [ "/bin"; "/sbin"; "/usr"; "/etc"; "/lib"; "/lib64"; "/nix/store";
    "/run/current-system/sw" ]

let max_unreadable_glob_matches = 8192
let wsl_interop_dir = "/run/WSL"
let wslg_distro_root = "/mnt/wslg/distro"

(* bwrap.rs WSLg mask: unreadable (perms 000), read-only tmpfs
   over the duplicate distro view, applied after every grant and
   denial.  Omitted when a denial already hides an ancestor of
   the distro root and no writable root reopens the path to it
   (an already hidden ancestor cannot accommodate a child mount). *)
let wslg_mask_omitted ~unreadable_paths ~writable_roots =
  List.exists
    (fun denied ->
      path_starts_with wslg_distro_root denied
      && not
           (List.exists
              (fun root ->
                path_starts_with root denied
                && (path_starts_with wslg_distro_root root
                    || path_starts_with root wslg_distro_root))
              writable_roots))
    unreadable_paths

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

(* PathBuf Ord is component-wise, not string order:
   /a/b sorts before /a-b (BTreeMap/BTreeSet<PathBuf>). *)
let compare_path a b =
  (* Component Ord is the derived enum order Prefix < RootDir <
     CurDir < ParentDir < Normal, not byte order: ".." sorts
     before "-x", a leading "./" is a CurDir component, and the
     root sorts before any relative component. *)
  let comps p =
    let absolute, parts = path_components p in
    (if absolute then [ (1, "") ] else [])
    @ List.map
        (fun c ->
          if c = "." then (2, c) else if c = ".." then (3, c) else (4, c))
        parts
  in
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | [], _ :: _ -> -1
    | _ :: _, [] -> 1
    | (rx, x) :: xs, (ry, y) :: ys ->
        if rx <> ry then compare rx ry
        else
          let c = String.compare x y in
          if c <> 0 then c else go xs ys
  in
  go (comps a) (comps b)

let op_mode = function
  | Tmpfs mode | Dir mode -> mode
  | Data (_, mode) -> Some mode
  | Read_only_bytes _ -> Some 0o444
  | File_mask -> Some 0
  | _ -> None

(* mounts.rs::render_argv, path-source subset. Fd sources render as
   --bind-fd/--ro-bind-fd when [fd_binds], else /proc/self/fd/<fd>
   plus a --verify-fd-mount marker collected for the launcher. *)
external memfd_overlay : string -> int = "caml_codex_memfd_overlay"
external move_fd_above_stdio : int -> int = "caml_codex_move_fd_above_stdio"
external clear_cloexec : int -> unit = "caml_codex_clear_cloexec"
external fd_is_open : int -> bool = "caml_codex_fd_is_open"

(* Backing fds opened at render time must stay open until bwrap
   consumes them (mounts.rs preserved_files). [render_mounts]
   keeps them in this registry; [render_mounts_preserved] returns
   them to the launcher instead. *)
let preserved_fds : Unix.file_descr list ref = ref []

let render_mounts_preserved ~fd_binds mounts =
  let args = ref [] in
  let verify = ref [] in
  (* mounts.rs preserved_files is per-render: descriptor sources
     and data backing files opened by this call only.  The global
     registry additionally retains them for [render_mounts]
     callers, but is never returned (round 62: it previously
     accumulated across renders and omitted fd sources). *)
  let preserved = ref [] in
  let preserve fd =
    preserved := fd :: !preserved;
    preserved_fds := fd :: !preserved_fds
  in
  let push xs = args := !args @ xs in
  let error = ref None in
  List.iter
    (fun { dest; op } ->
      if !error = None then begin
        if not (is_absolute dest) then
          error := Some "relative sandbox mount destination"
        else if
          match op_mode op with Some mode -> mode < 0 | None -> false
        then error := Some "invalid sandbox mount mode"
        else begin
          (match op_mode op with
           | Some mode -> push [ "--perms"; Printf.sprintf "%03o" mode ]
           | None -> ());
          (match op with
           | Read source | Write source ->
               let writable = match op with Write _ -> true | _ -> false in
               let flag = if writable then "--bind" else "--ro-bind" in
               (match source with
                | Path path ->
                    (* Planner sources are absolute (upstream
                       AbsolutePathBuf entries); a relative source
                       spelling like "--bind" or "--" would be
                       re-parsed by bubblewrap / separator scans
                       as an option or the command separator,
                       truncating the mount plan (round 67). *)
                    if is_absolute path then push [ flag; path ]
                    else error := Some "relative sandbox mount source"
                | Fd fd ->
                    let n = Obj.magic fd in
                    if n <= 2 then
                      error := Some "invalid sandbox mount descriptor"
                    else begin
                      preserve fd;
                      if fd_binds then
                      push [ flag ^ "-fd"; string_of_int n ]
                    else begin
                        verify :=
                          !verify
                          @ [ "--verify-fd-mount";
                              Printf.sprintf "%d:%s" n dest ];
                        push [ flag; Printf.sprintf "/proc/self/fd/%d" n ]
                      end
                    end)
           | Shared_memory -> push [ "--bind-try"; "/dev/shm" ]
           | Read_only_bytes _ | Data _ | File_mask | Empty_file ->
               (* mounts.rs: backing file opened at render time --
                  memfd "codex-overlay" for ReadOnlyBytes, the Data
                  fd itself, /dev/null for FileMask/EmptyFile.  A
                  descriptor at or below stdio is never a valid
                  backing file (bubblewrap would consume a stdio
                  descriptor); the /dev/null open is moved above
                  stdio like ReadOnlyBytes (round 67). *)
               let fd =
                 match op with
                 | Data (fd, _) -> fd
                 | Read_only_bytes bytes ->
                     Obj.magic (move_fd_above_stdio (memfd_overlay bytes))
                 | _ ->
                     Obj.magic
                       (move_fd_above_stdio
                          (Obj.magic
                             (Unix.openfile "/dev/null"
                                [ Unix.O_RDONLY ] 0)))
               in
               if (Obj.magic fd : int) <= 2 then
                 error := Some "invalid sandbox mount descriptor"
               else begin
                 preserve fd;
                 push [ "--ro-bind-data"; string_of_int (Obj.magic fd) ]
               end
           | Tmpfs _ -> push [ "--tmpfs" ]
           | Dir _ -> push [ "--dir" ]
           | Remount_read_only -> push [ "--remount-ro" ]
           | Symlink link ->
               (* A "--" link target would be mistaken for the
                  command separator by every downstream argv scan
                  (argv0/verify/as-pid-1 insertion), corrupting
                  the mount plan; refuse it fail-closed.  Other
                  dash spellings are consumed as the --symlink
                  value and stay legal (round 67). *)
               if link = "--" then
                 error :=
                   Some "sandbox mount symlink target is '--'"
               else push [ "--symlink"; link ]
           | Dev -> push [ "--dev" ]
           | Proc -> push [ "--proc" ]);
          (* render_argv returns Err at the failing mount; its
             destination is never appended. *)
          if !error = None then push [ dest ]
        end
      end)
    mounts;
  match !error with
  | Some e -> Error e
  | None -> Ok (!args, !verify, List.rev !preserved)

let render_mounts ~fd_binds mounts =
  match render_mounts_preserved ~fd_binds mounts with
  | Ok (args, verify, _preserved) -> Ok (args, verify)
  | Error e -> Error e

(* ---- bwrap.rs: options / network mode ---- *)

type bwrap_network_mode =
  | Full_access (* keep access to the host network namespace *)
  | Isolated (* remove access to the host network namespace *)
  | Proxy_only (* unshare net; proxy bridge established by helper *)
  | Prepared_proxy (* transparent TCP already isolated the namespace *)

let should_unshare_network = function
  | Isolated | Proxy_only -> true
  | Full_access | Prepared_proxy -> false

(* Resolved FileSystemSandboxPolicy plan (permissions.rs
   resolve_for_enforcement output shape): [read_roots = None] is the
   full-read planner (ro-bind / /); [Some roots] is the restricted
   planner (tmpfs root + scoped ro-binds, platform defaults already
   expanded by the caller for :minimal). Writable roots carry their
   protected read-only subpaths; unreadable paths are deny masks. *)
type filesystem_plan = {
  read_roots : string list option;
  writable_roots : writable_root list;
  unreadable_paths : string list;
}

type bwrap_options = {
  mount_proc : bool;
  require_command_cwd : bool;
  inherit_pid_namespace : bool;
  network_mode : bwrap_network_mode;
  mask_wsl_interop : bool;
  mask_wslg_distro : bool;
  (* When set, the mount plan comes from the resolved permission
     profile entries instead of the legacy SandboxPolicy shape. *)
  filesystem_plan : filesystem_plan option;
}

let default_bwrap_options =
  { mount_proc = true;
    require_command_cwd = false;
    inherit_pid_namespace = false;
    network_mode = Full_access;
    mask_wsl_interop = false;
    mask_wslg_distro = false;
    filesystem_plan = None }

(* Network mode the linux sandbox helper derives from a policy:
   restricted network is isolated unless a managed proxy routes it. *)
let network_mode_for_policy policy =
  if has_full_network_access policy then Full_access else Isolated

(* create_full_filesystem_args (bwrap.rs): full disk write but network
   isolation still needs bubblewrap. *)
let full_filesystem_mounts options =
  [ at (Write (Path "/")) "/"; at Dev "/dev"; at Shared_memory "/dev/shm" ]
  @ if options.mount_proc then [ at Proc "/proc" ] else []

(* Rust Path::file_name: the last Normal component, so a trailing
   slash or "/." spelling still names the protected directory
   ("/ws/.codex/" -> ".codex"); "/" and ".." have no file name. *)
let file_name_of_path path =
  let _, parts = path_components path in
  match List.rev parts with
  | last :: _ when last <> ".." && last <> "." -> Some last
  | _ -> None

(* Logical component walk shared by first_writable_symlink and
   find_first_non_existent_component (bwrap.rs): CurDir is skipped,
   ParentDir pops the accumulated path instead of being joined
   literally -- a literal ".." would let the kernel resolve it
   physically through a symlinked sibling and miss the writable
   symlink the logical path crosses (fail-open).  Returns every
   accumulated Normal-component path in walk order. *)
let logical_component_paths path =
  let absolute = is_absolute path in
  let raw =
    String.split_on_char '/' path |> List.filter (fun c -> c <> "")
  in
  let rec go current acc = function
    | [] -> List.rev acc
    | "." :: rest -> go current acc rest
    | ".." :: rest ->
        let popped =
          match List.rev current with
          | [] -> []
          | _ :: rev -> List.rev rev
        in
        go popped acc rest
    | part :: rest ->
        let current = current @ [ part ] in
        let rendered =
          (if absolute then "/" else "") ^ String.concat "/" current
        in
        go current (rendered :: acc) rest
  in
  go [] [] raw

(* create_filesystem_args for full-read policies (bwrap.rs mount
   order): 1. --ro-bind / /  2. --dev /dev  4. --bind writable roots
   (BTreeMap order: sorted by mount root)  5. --ro-bind protected
   subpaths under each root  then --proc /proc last. *)
let filesystem_mounts policy ~cwd options =
  let writable = get_writable_roots_with_cwd policy ~cwd in
  let writable =
    List.sort (fun a b -> compare_path a.root b.root) writable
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
          (* bwrap.rs append_read_only_subpath_args + mask_empty:
             existing subpath is ro-bound; a missing one (e.g.
             not-yet-created .codex) is masked with a synthetic
             empty mount so it cannot be created writable --
             Tmpfs 0o555 + remount-ro for protected metadata
             directory names, EmptyFile otherwise. *)
          if path_exists sub then
            mounts := !mounts @ [ at (Read (Path sub)) sub ]
          else
            let base =
              match file_name_of_path sub with Some b -> b | None -> ""
            in
            if is_protected_metadata_name base then
              mounts :=
                !mounts @ [ at (Tmpfs (Some 0o555)) sub; at Remount_read_only sub ]
            else mounts := !mounts @ [ at Empty_file sub ])
        wr.read_only_subpaths)
    writable;
  if options.mask_wsl_interop then
    mounts := !mounts @ [ at (Tmpfs None) wsl_interop_dir ];
  if options.mask_wslg_distro then
    mounts :=
      !mounts
      @ [ at (Tmpfs (Some 0)) wslg_distro_root;
          at Remount_read_only wslg_distro_root ];
  (* bwrap.rs mask_proc: without a fresh procfs the root bind
     retains host procfs; hide it when WSL views are masked so
     host process roots cannot restore them. *)
  if options.mount_proc then mounts := !mounts @ [ at Proc "/proc" ]
  else if options.mask_wsl_interop || options.mask_wslg_distro then
    mounts := !mounts @ [ at (Tmpfs None) "/proc" ];
  !mounts

(* append_existing_unreadable_path_args: an existing
   unreadable directory is hidden by a tmpfs sealed
   read-only, mode 0, or 0o111 (execute-only) when a
   writable descendant must stay traversable -- its parent
   --dirs are recreated inside the tmpfs before the seal.
   Files (and everything else) get a file mask. *)
let unreadable_mask_mounts ?(writable_roots = []) paths =
  (* Component starts_with (Path::starts_with): a trailing-slash or
     "/./" spelling of the mask path must still see its writable
     descendants, else the seal drops to mode 0 and the descendant
     bind becomes untraversable. *)
  let starts_with = path_starts_with in
  let parent_dirs descendant anchor =
    let dir =
      if is_dir descendant then descendant
      else
        match String.rindex_opt descendant '/' with
        | Some 0 -> "/"
        | Some i -> String.sub descendant 0 i
        | None -> descendant
    in
    let rec ancestors p acc =
      if p = anchor || p = "/" then p :: acc
      else
        match String.rindex_opt p '/' with
        | Some 0 -> ancestors "/" (p :: acc)
        | Some i -> ancestors (String.sub p 0 i) (p :: acc)
        | None -> p :: acc
    in
    ancestors dir []
    |> List.filter (fun p -> p <> anchor)
    |> List.map (fun p -> at (Dir None) p)
  in
  List.concat_map
    (fun path ->
      if is_dir path then
        let descendants =
          writable_roots
          |> List.filter (fun root ->
                 root <> path && starts_with root path)
          |> List.stable_sort (fun a b ->
                 compare
                   (List.length (String.split_on_char '/' a))
                   (List.length (String.split_on_char '/' b)))
        in
        let mode = if descendants = [] then 0 else 0o111 in
        [ at (Tmpfs (Some mode)) path ]
        @ List.concat_map (fun d -> parent_dirs d path) descendants
        @ [ at Remount_read_only path ]
      else [ at File_mask path ])
    paths

(* bwrap.rs find_first_non_existent_component / mask_denial
   missing arm: a denied path that does not exist yet still gets
   a synthetic mask at its first missing component when that
   component sits inside a writable root, so the sandboxed
   process cannot create the denied hierarchy. The denied path
   itself missing is an EmptyFile mask; a missing ancestor is an
   empty-directory mask (Tmpfs 0o555 + remount-ro). Outside every
   writable root the read-only baseline already prevents
   creation and no mask is emitted. *)
let first_missing_component path =
  (* find_first_non_existent_component: logical walk (ParentDir
     pops, CurDir skipped), Path::exists follows symlinks, so a
     broken symlink component is the first missing one. *)
  let rec go = function
    | [] -> None
    | current :: rest ->
        if path_exists current then go rest else Some current
  in
  go (logical_component_paths path)

let missing_unreadable_mask_mounts ~writable_roots paths =
  let masks = ref [] in
  List.iter
    (fun path ->
      if not (path_exists path) then
        match first_missing_component path with
        | Some missing
          when List.exists
                 (fun root -> path_starts_with missing root)
                 writable_roots ->
            let mask =
              if path_equal missing path then [ at Empty_file missing ]
              else
                [ at (Tmpfs (Some 0o555)) missing;
                  at Remount_read_only missing ]
            in
            if
              not
                (List.exists
                   (fun mount -> path_equal mount.dest missing)
                   !masks)
            then masks := !masks @ mask
        | _ -> ())
    paths;
  !masks

(* All deny masks for a plan: existing paths via
   append_existing_unreadable_path_args, missing paths via the
   synthetic first-missing-component mask above. *)
let unreadable_mounts_for_plan ~writable_roots paths =
  unreadable_mask_mounts ~writable_roots
    (List.filter path_exists paths)
  @ missing_unreadable_mask_mounts ~writable_roots paths

(* bwrap.rs validate_unreadable_root: a deny-read path crossing a
   symlink that remains writable inside the sandbox fails the
   whole plan closed -- masking the symlink's current target is a
   TOCTOU snapshot the process can retarget. Wording verbatim. *)
let validate_unreadable_paths ~writable_roots paths =
  let first_writable_symlink path =
    (* first_writable_symlink_component_in_path: logical walk --
       ParentDir pops, CurDir is skipped, a component whose
       symlink_metadata fails breaks the walk.  Joining ".."
       literally would resolve physically through a symlinked
       sibling and could step over the writable symlink the
       logical path crosses. *)
    let rec go = function
      | [] -> None
      | current :: rest -> (
          match
            (try Some (Unix.lstat current).Unix.st_kind with _ -> None)
          with
          | None -> None
          | Some Unix.S_LNK
            when List.exists
                   (fun root -> path_starts_with current root)
                   writable_roots ->
              Some current
          | Some _ -> go rest)
    in
    go (logical_component_paths path)
  in
  let rec check = function
    | [] -> Ok ()
    | path :: rest -> (
        match first_writable_symlink path with
        | Some symlink ->
            Error
              (Printf.sprintf
                 "cannot enforce sandbox deny-read path %s because it \
                  crosses writable symlink %s"
                 path symlink)
        | None -> check rest)
  in
  check paths

(* Mounts for a resolved [filesystem_plan]: full-read plans reuse
   the ro-bind / / shape with the plan's exact writable roots (no
   legacy cwd/tmp defaults are added); restricted plans are the
   tmpfs-root scoped planner (same order as
   [restricted_filesystem_mounts] below, which predates the plan
   option). Deny entries render as unreadable masks after writable
   binds, before --proc. *)
let filesystem_plan_mounts plan options =
  let writable =
    List.sort (fun a b -> compare_path a.root b.root) plan.writable_roots
  in
  let mounts =
    ref
      (match plan.read_roots with
       | None -> [ at (Read (Path "/")) "/"; at Dev "/dev" ]
       | Some _ -> [ at (Tmpfs None) "/"; at Dev "/dev" ])
  in
  (match plan.read_roots with
   | None -> ()
   | Some roots ->
       List.iter
         (fun root ->
           if path_exists root then
             mounts := !mounts @ [ at (Read (Path root)) root ])
         roots);
  List.iter
    (fun wr ->
      if path_exists wr.root then begin
        mounts := !mounts @ [ at (Write (Path wr.root)) wr.root ];
        if wr.root = "/" then
          mounts :=
            !mounts @ [ at Dev "/dev"; at Shared_memory "/dev/shm" ];
        List.iter
          (fun sub ->
            if path_exists sub then
              mounts := !mounts @ [ at (Read (Path sub)) sub ]
            else
              let base =
                match file_name_of_path sub with Some b -> b | None -> ""
              in
              if is_protected_metadata_name base then
                mounts :=
                  !mounts
                  @ [ at (Tmpfs (Some 0o555)) sub; at Remount_read_only sub ]
              else mounts := !mounts @ [ at Empty_file sub ])
          wr.read_only_subpaths
      end)
    writable;
  mounts :=
    !mounts
    @ unreadable_mounts_for_plan
        ~writable_roots:(List.map (fun wr -> wr.root) writable)
        plan.unreadable_paths;
  if options.mask_wsl_interop then
    mounts := !mounts @ [ at (Tmpfs None) wsl_interop_dir ];
  if
    options.mask_wslg_distro
    && not
         (wslg_mask_omitted ~unreadable_paths:plan.unreadable_paths
            ~writable_roots:(List.map (fun wr -> wr.root) writable))
  then
    mounts :=
      !mounts
      @ [ at (Tmpfs (Some 0)) wslg_distro_root;
          at Remount_read_only wslg_distro_root ];
  (* bwrap.rs mask_proc: without a fresh procfs the root bind
     retains host procfs; hide it when WSL views are masked so
     host process roots cannot restore them. *)
  if options.mount_proc then mounts := !mounts @ [ at Proc "/proc" ]
  else if options.mask_wsl_interop || options.mask_wslg_distro then
    mounts := !mounts @ [ at (Tmpfs None) "/proc" ];
  !mounts

(* Daemon socket masks (daemon_mounts.rs DaemonMasks::inspect +
   uds daemon_directory.rs): the shared app-server socket
   directory is canonical-/tmp/codex-daemon-<euid>, created 0700
   and validated user-owned 0700 (symlink_metadata: a symlink is
   rejected) on every plan, so sandboxes hide it even before a
   daemon starts. Mount-alias discovery through mountinfo runs
   live on every plan (Codex_daemon_mount_alias.inspect_daemon_
   masks, masked_root = WSLG_DISTRO_ROOT when mask_wslg_distro,
   as create_filesystem_plan): ancestor bind-mount aliases join
   the mask set, direct aliases and nested mounts reject the
   plan with the unsupported-host-mount wording. *)
let daemon_socket_directory () =
  let canonical_tmp = try Unix.realpath "/tmp" with _ -> "/tmp" in
  let name = Printf.sprintf "codex-daemon-%d" (Unix.geteuid ()) in
  if canonical_tmp = "/" then "/" ^ name else canonical_tmp ^ "/" ^ name

let prepare_daemon_socket_directory () =
  let directory = daemon_socket_directory () in
  let create_result =
    try
      Unix.mkdir directory 0o700;
      Ok ()
    with
    | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
    | Unix.Unix_error (error, _, _) -> Error (Unix.error_message error)
  in
  match create_result with
  | Error _ as e -> e
  | Ok () -> (
      try
        let st = Unix.lstat directory in
        if
          st.Unix.st_kind <> Unix.S_DIR
          || st.Unix.st_uid <> Unix.geteuid ()
          || st.Unix.st_perm land 0o777 <> 0o700
        then
          Error
            "app-server socket directory must be a user-owned \
             directory with mode 0700"
        else Ok directory
      with Unix.Unix_error (error, _, _) ->
        Error (Unix.error_message error))

(* finish_bind (bwrap.rs) over the full DaemonMasks path set:
   mask any daemon sockets a bind exposes before policy deny
   masks can hide their parents. A bind source at or under any
   daemon directory (primary or alias) is fatal; a daemon
   directory under the source gets Tmpfs 0 + remount-ro at the
   projected destination immediately after that bind, one pair
   per exposed directory in BTreeSet (sorted) order. *)
let apply_daemon_masks ~mask_wslg_distro mounts =
  match prepare_daemon_socket_directory () with
  | Error _ as e -> e
  | Ok daemon_directory -> (
      let masked_root =
        if mask_wslg_distro then Some wslg_distro_root else None
      in
      match
        Codex_daemon_mount_alias.inspect_daemon_masks
          ~directory:daemon_directory ~masked_root
      with
      | Error _ as e -> e
      | Ok daemon_directories ->
          (* finish_bind uses Path::starts_with / strip_prefix:
             component semantics, so "//", "/./" and trailing-slash
             spellings of the daemon directory cannot slip a bind
             source past the mount-root rejection or the mask
             projection. *)
          let path_at_or_under ~parent path =
            path_starts_with path parent
          in
          let relative_under ~parent path =
            if not (path_starts_with path parent) then None
            else
              let _, parent_parts = path_components parent in
              let _, path_parts = path_components path in
              let rec drop n parts =
                if n = 0 then parts
                else
                  match parts with
                  | [] -> []
                  | _ :: rest -> drop (n - 1) rest
              in
              match drop (List.length parent_parts) path_parts with
              | [] -> None
              | relative -> Some (String.concat "/" relative)
          in
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | ({ dest; op } as mount) :: rest -> (
                match op with
                | Read (Path source) | Write (Path source) ->
                    if
                      List.exists
                        (fun daemon_directory ->
                          path_at_or_under ~parent:daemon_directory
                            source)
                        daemon_directories
                    then
                      Error
                        "app-server socket directory cannot be a \
                         sandbox mount root"
                    else
                      let masks =
                        List.concat_map
                          (fun daemon_directory ->
                            match
                              relative_under ~parent:source
                                daemon_directory
                            with
                            | None -> []
                            | Some relative ->
                                (* Path::join: a trailing-slash
                                   destination spelling must not
                                   double the separator. *)
                                let destination = join dest relative in
                                [ at (Tmpfs (Some 0)) destination;
                                  at Remount_read_only destination ])
                          daemon_directories
                      in
                      go (List.rev_append masks (mount :: acc)) rest
                | _ -> go (mount :: acc) rest)
          in
          go [] mounts)

(* create_bwrap_command_args (bwrap.rs). Returns the argv after the
   program name, or the command unchanged when both filesystem and
   network are unrestricted. Mounts are spliced in right after
   --die-with-parent (mounts.rs::render_argv). *)
let create_bwrap_command_args ~command ~policy ~sandbox_policy_cwd
    ~command_cwd options =
  (* Upstream full_filesystem also requires no unreadable globs;
     here a resolved filesystem_plan carrying deny masks is the
     same signal, so a plan always means restricted mounts and
     the canonical-cwd --chdir below (round 67: previously a
     danger-full-access policy with a masking plan skipped
     --chdir even though the plan could hide the cwd alias). *)
  let full_filesystem =
    has_full_disk_write_access policy && options.filesystem_plan = None
  in
  if full_filesystem && options.network_mode = Full_access then
    Ok command
  else
    match
      (* bwrap.rs: explicit WSLg alias paths (grants, policy cwd,
         command cwd, executable) are rejected before mounts are
         built; wslg::ensure_supported_path wording verbatim,
         CodexErr::Fatal display prefix included.  Unrestricted
         filesystem preserves the alias view (no check). *)
      if options.mask_wslg_distro && not full_filesystem then
        let granted =
          match options.filesystem_plan with
          | Some plan ->
              (match plan.read_roots with
               | None -> []
               | Some roots -> roots)
              @ List.map (fun wr -> wr.root) plan.writable_roots
          | None ->
              List.map
                (fun wr -> wr.root)
                (get_writable_roots_with_cwd policy
                   ~cwd:sandbox_policy_cwd)
        in
        let executable =
          match command with
          | exe :: _ when String.contains exe '/' ->
              [ absolutize_normalize
                  (if is_absolute exe then exe
                   else join command_cwd exe) ]
          | _ -> []
        in
        let rec check = function
          | [] -> Ok ()
          | path :: rest ->
              let resolved_under_alias =
                try path_starts_with (Unix.realpath path) wslg_distro_root
                with _ -> false
              in
              if path_starts_with path wslg_distro_root
                 || resolved_under_alias
              then
                Error
                  (Printf.sprintf
                     "Fatal error: restricted sandboxes do not support \
                      paths under %s: %s; use the corresponding path \
                      under the primary filesystem root instead"
                     wslg_distro_root path)
              else check rest
        in
        check
          (granted @ [ sandbox_policy_cwd; command_cwd ] @ executable)
      else Ok ()
    with
    | Error _ as e -> e
    | Ok () ->
    match
      match options.filesystem_plan with
      | Some plan ->
          validate_unreadable_paths
            ~writable_roots:
              (List.map (fun wr -> wr.root) plan.writable_roots)
            plan.unreadable_paths
      | None -> Ok ()
    with
    | Error _ as e -> e
    | Ok () ->
    let mounts =
      match options.filesystem_plan with
      | Some plan -> filesystem_plan_mounts plan options
      | None ->
          if full_filesystem then full_filesystem_mounts options
          else filesystem_mounts policy ~cwd:sandbox_policy_cwd options
    in
    match
      apply_daemon_masks
        ~mask_wslg_distro:options.mask_wslg_distro mounts
    with
    | Error _ as e -> e
    | Ok mounts -> (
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
        (* A "--" chdir value would be mistaken for the command
           separator by downstream argv scans (round 67). *)
        if chdir = Some "--" then
          Error "sandbox command cwd is '--'"
        else
          let args =
            args
            @ (match chdir with
               | Some cwd -> [ "--chdir"; cwd ]
               | None -> [])
            @ [ "--cap-drop"; "ALL"; "--" ] @ command
          in
          Ok args)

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

(* sandboxing/src/bwrap.rs::find_executable_candidate_in_path:
   first canonical PATH executable, skipping candidates under a
   non-root process cwd and candidates the filesystem policy lets
   the agent modify or replace (policy-writable path, or a writable
   ancestor directory without the sticky bit protecting the entry).
   The policy input here is the resolved writable-root set (the
   protocol line's FileSystemSandboxPolicy resolve_for_enforcement
   output reduced to what selection consults); an unresolved policy
   (None) is treated conservatively as policy_can_write = true for
   host-writable candidates, matching upstream's is_none_or. *)
(* current_user_can_modify: owners can chmod a currently
   read-only file or directory before writing it, so ownership
   alone is modifiable; otherwise faccessat2(W_OK, AT_EACCESS)
   decides, EACCES/EROFS are a plain no, and any other error
   propagates upstream where callers unwrap_or(true) -- the
   conservative modifiable answer is returned here.  Unix.access
   checks real ids, so POSIX ACL / euid divergence from
   faccessat2 remains a registered residual. *)
let current_user_can_modify path =
  match (try Some (Unix.stat path) with _ -> None) with
  | None -> true
  | Some st ->
      if st.Unix.st_uid = Unix.geteuid () then true
      else
        (try
           Unix.access path [ Unix.W_OK ];
           true
         with
         | Unix.Unix_error ((Unix.EACCES | Unix.EROFS), _, _) -> false
         | _ -> true)

(* sticky_directory_allows_replacement: root always; a
   non-sticky parent or a parent owned by the effective user
   always; under a foreign sticky parent only the child's
   owner may replace it.  Errors propagate upstream and the
   candidate path unwrap_or(true)s them. *)
let sticky_directory_allows_replacement ~parent ~child =
  let euid = Unix.geteuid () in
  if euid = 0 then true
  else
    match (try Some (Unix.stat parent) with _ -> None) with
    | None -> true
    | Some parent_st ->
        if parent_st.Unix.st_perm land 0o1000 = 0 || parent_st.Unix.st_uid = euid
        then true
        else
          (match (try Some (Unix.lstat child) with _ -> None) with
           | None -> true
           | Some child_st -> child_st.Unix.st_uid = euid)

let policy_can_write_path ~writable_roots ~full_disk_write path =
  match writable_roots with
  | None -> true
  | Some roots ->
      full_disk_write
      || List.exists (fun wr -> writable_root_is_path_writable wr path) roots

(* path_is_replaceable: some ancestor component can be renamed
   or unlinked through a policy-writable, host-writable parent
   (sticky rule applied to that component).  Read-only
   carve-outs are bind mounts and cannot themselves be
   renamed; checking continues above them. *)
let path_is_replaceable_agent ~writable_roots ~full_disk_write path =
  let rec components prefix = function
    | [] -> []
    | part :: rest ->
        let child = join prefix part in
        (prefix, child) :: components child rest
  in
  let pairs =
    let _, parts = path_components path in
    components "/" parts
  in
  List.exists
    (fun (parent, child) ->
      policy_can_write_path ~writable_roots ~full_disk_write parent
      && not
           (match writable_roots with
            | None -> false
            | Some roots ->
                List.exists
                  (fun wr ->
                    List.exists (fun sub -> path_equal sub child)
                      wr.read_only_subpaths)
                  roots)
      && current_user_can_modify parent
      && sticky_directory_allows_replacement ~parent ~child)
    pairs

(* file_is_writable: a symlink itself is never the writable
   file (its target is checked at the resolved program); a
   missing metadata answer counts as writable upstream. *)
let file_is_writable_agent ~writable_roots ~full_disk_write path =
  policy_can_write_path ~writable_roots ~full_disk_write path
  && (match (try Some (Unix.lstat path) with _ -> None) with
      | None -> true
      | Some st -> st.Unix.st_kind <> Unix.S_LNK)
  && current_user_can_modify path

let candidate_agent_modifiable ~writable_roots ~full_disk_write candidate =
  let canonical = try Unix.realpath candidate with _ -> candidate in
  file_is_writable_agent ~writable_roots ~full_disk_write canonical
  || path_is_replaceable_agent ~writable_roots ~full_disk_write canonical

(* A user-modifiable resolved bwrap inside a checkout is not a
   system install: any ancestor directory (skip the program
   itself) carrying a .git file or .git/HEAD disqualifies it;
   a HEAD existence error counts as present upstream. *)
let bwrap_in_checkout canonical =
  let _, parts = path_components canonical in
  let rec ancestors prefix = function
    | [] -> [ prefix ]
    | [ _ ] -> [ prefix ]
    | part :: rest ->
        let dir = join prefix part in
        prefix :: ancestors dir rest
  in
  List.exists
    (fun dir ->
      let git = join dir ".git" in
      let git_is_file =
        match (try Some (Unix.stat git) with _ -> None) with
        | Some st -> st.Unix.st_kind = Unix.S_REG
        | None -> false
      in
      git_is_file
      ||
      match
        (try
           ignore (Unix.lstat (join git "HEAD"));
           `Exists
         with
         | Unix.Unix_error (Unix.ENOENT, _, _) -> `Missing
         | _ -> `Unknown)
      with
      | `Exists | `Unknown -> true
      | `Missing -> false)
    (ancestors "/" parts)

let find_executable_in_path_for_policy ?path_env ~program ~cwd
    ~writable_roots ~full_disk_write () =
  let path_env =
    match path_env with
    | Some p -> Some p
    | None -> Sys.getenv_opt "PATH"
  in
  match path_env with
  | None -> None
  | Some path_env ->
      let cwd_canonical = try Unix.realpath cwd with _ -> cwd in
      let cwd_is_root = cwd_canonical = "/" in
      let dirs = String.split_on_char ':' path_env in
      (* Let which resolve explicit program paths (more than one
         component) and expand ~/bin search entries. *)
      let program_is_explicit =
        let parts =
          String.split_on_char '/' program
          |> List.filter (fun part -> part <> "" && part <> ".")
        in
        is_absolute program || List.length parts > 1
        || (String.length program > 2 && String.sub program 0 2 = "./")
        || (String.length program > 3 && String.sub program 0 3 = "../")
      in
      let expand_search_dir dir =
        if dir = "~" || (String.length dir > 1 && dir.[0] = '~' && dir.[1] = '/')
        then maybe_expand_home_directory dir
        else dir
      in
      let rec search = function
        | [] -> None
        | dir :: rest ->
            let candidate =
              if program_is_explicit then
                if is_absolute program then program
                else join cwd_canonical program
              else
                let dir = if dir = "" then "." else expand_search_dir dir in
                let dir =
                  if is_absolute dir then dir else join cwd_canonical dir
                in
                join dir program
            in
            if not (is_executable_file candidate) then
              if program_is_explicit then None else search rest
            else if
              (not (is_absolute candidate))
              || path_is_replaceable_agent ~writable_roots ~full_disk_write
                   candidate
            then
              if program_is_explicit then None else search rest
            else
              let file_name =
                match List.rev (String.split_on_char '/' candidate) with
                | name :: _ -> name
                | [] -> candidate
              in
              let parent =
                match String.rindex_opt candidate '/' with
                | Some 0 -> "/"
                | Some i -> String.sub candidate 0 i
                | None -> "."
              in
              let resolved_parent =
                try Some (Unix.realpath parent) with _ -> None
              in
              (match resolved_parent with
               | None -> if program_is_explicit then None else search rest
               | Some resolved_parent ->
                   let resolved_alias = join resolved_parent file_name in
                   let canonical =
                     try Unix.realpath candidate with _ -> candidate
                   in
                   if
                     ((not cwd_is_root)
                      && path_starts_with resolved_alias cwd_canonical)
                     || file_is_writable_agent ~writable_roots
                          ~full_disk_write resolved_alias
                     || path_is_replaceable_agent ~writable_roots
                          ~full_disk_write resolved_alias
                     || ((not cwd_is_root)
                         && path_starts_with canonical cwd_canonical)
                     || file_is_writable_agent ~writable_roots
                          ~full_disk_write canonical
                     || path_is_replaceable_agent ~writable_roots
                          ~full_disk_write canonical
                     || (program = system_bwrap_program
                         && current_user_can_modify canonical
                         && bwrap_in_checkout canonical)
                   then
                     if program_is_explicit then None else search rest
                   else Some canonical)
      in
      search dirs

(* Unrestricted-policy convenience used before a policy is resolved
   (launcher probing): selection without agent-modifiable rejection
   beyond the cwd rule, as in the first pass. *)
let find_system_bwrap_in_path ?path_env () =
  find_executable_in_path_for_policy ?path_env
    ~program:system_bwrap_program ~cwd:"/"
    ~writable_roots:(Some []) ~full_disk_write:false ()

(* AbsolutePathBuf::from_absolute_path: expand a leading ~,
   absolutize against the current directory and lexically
   normalize (. dropped, .. pops, never above the root), so the
   exec spelling cannot resolve against a later cwd. *)
let absolutize_program program =
  let expanded =
    if program = "~" then
      match Sys.getenv_opt "HOME" with
      | Some home -> home
      | None -> program
    else if
      String.length program > 1 && program.[0] = '~' && program.[1] = '/'
    then
      match Sys.getenv_opt "HOME" with
      | Some home ->
          let rest = String.sub program 2 (String.length program - 2) in
          let rec trim text =
            if String.length text > 0 && text.[0] = '/' then
              trim (String.sub text 1 (String.length text - 1))
            else text
          in
          home ^ "/" ^ trim rest
      | None -> program
    else program
  in
  let absolute =
    if is_absolute expanded then expanded
    else
      let cwd = try Sys.getcwd () with _ -> "/" in
      cwd ^ "/" ^ expanded
  in
  let parts = String.split_on_char '/' absolute in
  let rec go acc = function
    | [] -> List.rev acc
    | ("" | ".") :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with [] -> go [] rest | _ :: acc' -> go acc' rest)
    | part :: rest -> go (part :: acc) rest
  in
  "/" ^ String.concat "/" (go [] parts)

(* bazel_bwrap.rs::candidate is #[cfg(debug_assertions)] only;
   the release transcription never consults CARGO_BIN_EXE_bwrap
   or the runfiles environment, so a planted env spelling
   cannot redirect the bundled launcher. *)
let bazel_bwrap_candidate = None

(* bundled_bwrap.rs::legacy_candidates_for_exe.  Rust Path::parent
   semantics: parent of "/" is None (no duplicate candidate for an
   exe directly under /), parent of a bare name is Some("") and
   joins stay relative without a ./ prefix.  Trailing separators
   and trailing "/." components name the same file, so they are
   stripped before the parent is taken (round 86: "/a/b/" and
   "/a/b/." previously yielded exe_dir "/a/b", probing a
   codex-resources tree one level too deep). *)
let bundled_bwrap_candidates ~exe =
  let path_parent path =
    let rec strip text =
      let n = String.length text in
      if n > 1 && text.[n - 1] = '/' then strip (String.sub text 0 (n - 1))
      else if n > 2 && String.sub text (n - 2) 2 = "/." then
        strip (String.sub text 0 (n - 2))
      else text
    in
    let path = strip path in
    if path = "" || path = "/" || path = "/." then None
    else if path = "." || path = ".." then Some ""
    else
      match String.rindex_opt path '/' with
      | None -> Some ""
      | Some 0 -> Some "/"
      | Some i -> Some (String.sub path 0 i)
  in
  let path_join dir name =
    if dir = "" then name else join dir name
  in
  match path_parent exe with
  | None -> []
  | Some exe_dir ->
      [ path_join (path_join exe_dir "codex-resources") "bwrap" ]
      @ (match path_parent exe_dir with
         | Some p -> [ path_join (path_join p "codex-resources") "bwrap" ]
         | None -> [])
      @ [ path_join exe_dir "bwrap" ]

(* bundled_bwrap.rs::find_bundled_bwrap_for_exe: canonicalize the
   exe first (failure is None, never a relative-spelling probe
   against the caller's cwd), then the legacy candidates of the
   canonical exe plus the bazel candidate (release: none), the
   winner normalized to an absolute spelling.  The install-
   context resource arm lives in Codex_linux_helper_mounts
   find_bundled_bwrap.  Round 86: the previous body probed the
   exe spelling as given, so a relative or symlinked exe
   spelling could select a codex-resources/bwrap planted beside
   the spelling rather than beside the real executable. *)
let find_bundled_bwrap_for_exe ~exe =
  match (try Some (Unix.realpath exe) with _ -> None) with
  | None -> None
  | Some exe ->
      let candidates =
        bundled_bwrap_candidates ~exe
        @ (match bazel_bwrap_candidate with
           | Some path -> [ path ]
           | None -> [])
      in
      (match List.find_opt is_executable_file candidates with
       | Some path -> Some (absolutize_program path)
       | None -> None)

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
     ococ lib/platform.ml [which] (util/which.ts transcription).
     launcher.rs checks stdout OR stderr for every capability flag,
     so both streams are captured merged: a bwrap printing --help
     to stderr is not unsupported. *)
  try
    let read_fd, write_fd = Unix.pipe () in
    let pid =
      Unix.create_process program [| program; "--help" |] Unix.stdin
        write_fd write_fd
    in
    Unix.close write_fd;
    let ic = Unix.in_channel_of_descr read_fd in
    let buf = Buffer.create 4096 in
    (try
       while true do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    close_in ic;
    ignore (Unix.waitpid [] pid);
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

(* ---- unreadable globs (bwrap.rs expand_unreadable_globs) ---- *)

(* Glob match with *, ?, [class], and ** as a full component.
   Upstream uses the ignore crate's Override matcher (gitignore
   glob over globset, literal_separator): * and ? do not cross
   '/', ** crosses only as a whole path component (other
   consecutive asterisks are regular asterisks, per gitignore),
   ? and character classes match one Unicode scalar, classes
   support [!...] negation, ranges, backslash escapes and
   POSIX classes [[:alpha:]] etc., and an unclosed '[' is a
   literal (allow_unclosed_class).  Round 66 correction: the
   previous matcher was byte-wise (? missed multibyte names, a
   deny-glob fail-open), let ** cross '/' inside a component
   (tightening beyond upstream), and had no POSIX classes. *)

(* Decode one UTF-8 scalar at [i]; invalid bytes are one unit. *)
let glob_scalar s i =
  let n = String.length s in
  let b = Char.code s.[i] in
  let cont k =
    i + k < n && Char.code s.[i + k] land 0xC0 = 0x80
  in
  let cp k = Char.code s.[i + k] land 0x3F in
  if b < 0x80 then (b, 1)
  else if b land 0xE0 = 0xC0 && b >= 0xC2 && cont 1 then
    ((b land 0x1F) lsl 6 lor cp 1, 2)
  else if b land 0xF0 = 0xE0 && cont 1 && cont 2 then
    ((b land 0x0F) lsl 12 lor (cp 1 lsl 6) lor cp 2, 3)
  else if b land 0xF8 = 0xF0 && b <= 0xF4 && cont 1 && cont 2 && cont 3
  then
    ((b land 0x07) lsl 18 lor (cp 1 lsl 12) lor (cp 2 lsl 6) lor cp 3, 4)
  else (b, 1)

let glob_posix_class name cp =
  let alpha = (65 <= cp && cp <= 90) || (97 <= cp && cp <= 122) in
  let digit = 48 <= cp && cp <= 57 in
  match name with
  | "alnum" -> alpha || digit
  | "alpha" -> alpha
  | "ascii" -> cp < 128
  | "blank" -> cp = 32 || cp = 9
  | "cntrl" -> cp < 32 || cp = 127
  | "digit" -> digit
  | "graph" -> 33 <= cp && cp <= 126
  | "lower" -> 97 <= cp && cp <= 122
  | "print" -> 32 <= cp && cp <= 126
  | "punct" ->
      (33 <= cp && cp <= 47) || (58 <= cp && cp <= 64)
      || (91 <= cp && cp <= 96) || (123 <= cp && cp <= 126)
  | "space" -> cp = 32 || (9 <= cp && cp <= 13)
  | "upper" -> 65 <= cp && cp <= 90
  | "word" -> alpha || digit || cp = 95
  | "xdigit" ->
      digit || (65 <= cp && cp <= 70) || (97 <= cp && cp <= 102)
  | _ -> false

let glob_posix_names =
  [ "alnum"; "alpha"; "ascii"; "blank"; "cntrl"; "digit"; "graph";
    "lower"; "print"; "punct"; "space"; "upper"; "word"; "xdigit" ]

type glob_class_item =
  | Glob_single of int
  | Glob_range of int * int
  | Glob_posix of string

(* Parse a character class at [pattern.[pi] = '[']; returns
   (negated, items, index just past the closing ']'), or None
   when the class is unclosed (literal '[' upstream). *)
let glob_parse_class pattern pi =
  let lp = String.length pattern in
  let neg, start =
    if pi + 1 < lp && pattern.[pi + 1] = '!' then (true, pi + 2)
    else (false, pi + 1)
  in
  let rec items acc j first =
    if j >= lp then None
    else if pattern.[j] = ']' && not first then
      Some (neg, List.rev acc, j + 1)
    else if
      pattern.[j] = '[' && j + 1 < lp && pattern.[j + 1] = ':'
    then
      (* POSIX class [:name:] inside the brackets. *)
      let rec find_close k =
        if k + 1 >= lp then None
        else if pattern.[k] = ':' && pattern.[k + 1] = ']' then Some k
        else find_close (k + 1)
      in
      match find_close (j + 2) with
      | Some k ->
          let name = String.sub pattern (j + 2) (k - j - 2) in
          items (Glob_posix name :: acc) (k + 2) false
      | None ->
          let cp, len = glob_scalar pattern j in
          items (Glob_single cp :: acc) (j + len) false
    else
      let lo, len =
        if pattern.[j] = '\\' && j + 1 < lp then
          glob_scalar pattern (j + 1) |> fun (cp, l) -> (cp, l + 1)
        else glob_scalar pattern j
      in
      let after = j + len in
      if
        after + 1 < lp && pattern.[after] = '-'
        && pattern.[after + 1] <> ']'
      then
        let hi, hlen =
          if pattern.[after + 1] = '\\' && after + 2 < lp then
            glob_scalar pattern (after + 2)
            |> fun (cp, l) -> (cp, l + 1)
          else glob_scalar pattern (after + 1)
        in
        items (Glob_range (lo, hi) :: acc) (after + 1 + hlen) false
      else items (Glob_single lo :: acc) after false
  in
  items [] start true

let glob_class_matches items cp =
  List.exists
    (function
      | Glob_single c -> c = cp
      | Glob_range (lo, hi) -> lo <= cp && cp <= hi
      | Glob_posix name -> glob_posix_class name cp)
    items

(* Pattern validity as globset's builder judges it: a dangling
   backslash, a reversed class range, or an unknown POSIX class
   is a build error upstream (Fatal in expand_globs), never a
   silent no-match.  Unclosed classes stay literal. *)
let glob_pattern_error pattern =
  let lp = String.length pattern in
  let rec go i =
    if i >= lp then None
    else
      match pattern.[i] with
      | '\\' ->
          if i + 1 >= lp then Some "dangling '\\' in glob pattern"
          else go (i + 2)
      | '[' -> (
          match glob_parse_class pattern i with
          | None -> go (i + 1)
          | Some (_, items, after) ->
              let bad =
                List.find_opt
                  (function
                    | Glob_range (lo, hi) -> lo > hi
                    | Glob_posix name ->
                        not (List.mem name glob_posix_names)
                    | Glob_single _ -> false)
                  items
              in
              (match bad with
               | Some (Glob_range _) ->
                   Some "invalid character range in glob pattern"
               | Some (Glob_posix name) ->
                   Some
                     (Printf.sprintf
                        "invalid POSIX character class [:%s:] in glob \
                         pattern"
                        name)
               | _ -> go after))
      | _ -> go (i + 1)
  in
  go 0

let glob_match pattern path =
  let lp = String.length pattern and ls = String.length path in
  let memo = Hashtbl.create 64 in
  let rec go pi si =
    match Hashtbl.find_opt memo (pi, si) with
    | Some r -> r
    | None ->
        let r =
          if pi >= lp then si >= ls
          else
            match pattern.[pi] with
            | '\\' ->
                pi + 1 < lp && si < ls
                && (let pcp, plen = glob_scalar pattern (pi + 1) in
                    let scp, slen = glob_scalar path si in
                    pcp = scp && go (pi + 1 + plen) (si + slen))
            | '*' ->
                let doublestar =
                  pi + 1 < lp && pattern.[pi + 1] = '*'
                  && (pi = 0 || pattern.[pi - 1] = '/')
                  && (pi + 2 >= lp || pattern.[pi + 2] = '/')
                in
                if doublestar then
                  if pi + 2 < lp then
                    (* '**/' also matches zero components. *)
                    go (pi + 3) si || (si < ls && go pi (si + 1))
                  else true
                else
                  go (pi + 1) si
                  || (si < ls && path.[si] <> '/' && go pi (si + 1))
            | '?' ->
                si < ls && path.[si] <> '/'
                && go (pi + 1) (si + snd (glob_scalar path si))
            | '[' -> (
                match glob_parse_class pattern pi with
                | None ->
                    si < ls && path.[si] = '[' && go (pi + 1) (si + 1)
                | Some (neg, items, after) ->
                    if si >= ls || path.[si] = '/' then false
                    else
                      let cp, len = glob_scalar path si in
                      (glob_class_matches items cp <> neg)
                      && go after (si + len))
            | _ ->
                si < ls
                && (let pcp, plen = glob_scalar pattern pi in
                    let scp, slen = glob_scalar path si in
                    pcp = scp && go (pi + plen) (si + slen))
        in
        Hashtbl.replace memo (pi, si) r;
        r
  in
  go 0 0

(* split_glob_pattern: static prefix before first metacharacter is
   the search root; root-level scans are rejected verbatim. *)
let split_glob_pattern pattern ~cwd =
  let absolute =
    (* AbsolutePathBuf::resolve_path_against_base absolutizes
       lexically: "." drops, ".." pops (capped at the root),
       duplicate separators collapse.  Round 66: the previous
       join kept "sub/../" spellings, so a symlinked [sub]
       redirected the scan (and the masks) to the target's
       parent instead of the lexical workspace.  A trailing
       slash is preserved (directory-only pattern). *)
    let joined =
      if is_absolute pattern then pattern else join cwd pattern
    in
    let trailing_slash =
      String.length joined > 1
      && joined.[String.length joined - 1] = '/'
    in
    let rec norm acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> norm acc rest
      | ".." :: rest -> (
          match acc with
          | _ :: tail -> norm tail rest
          | [] -> norm [] rest)
      | name :: rest -> norm (name :: acc) rest
    in
    let normalized =
      "/" ^ String.concat "/" (norm [] (String.split_on_char '/' joined))
    in
    if trailing_slash && normalized <> "/" then normalized ^ "/"
    else normalized
  in
  let n = String.length absolute in
  let rec first_glob i =
    if i >= n then None
    else
      match absolute.[i] with
      | '*' | '?' | '[' | ']' -> Some i
      | _ -> first_glob (i + 1)
  in
  match first_glob 0 with
  | None -> None
  | Some idx ->
      let static_prefix = String.sub absolute 0 idx in
      if static_prefix = "" || static_prefix = "/" then None
      else
        let search_root_end =
          if static_prefix.[String.length static_prefix - 1] = '/' then
            String.length static_prefix - 1
          else
            match String.rindex_opt static_prefix '/' with
            | Some i -> i
            | None -> 0
        in
        let search_root =
          if search_root_end = 0 then "/"
          else String.sub absolute 0 search_root_end
        in
        let glob =
          String.sub absolute (search_root_end + 1)
            (n - search_root_end - 1)
        in
        if glob = "" then None else Some (search_root, glob, absolute)

(* expand_unreadable_globs / expand_globs / glob_files:
   group patterns by search root, walk each root (hidden and
   ignored included, child symlinks not followed, regular
   files only), collect logical matches plus canonical
   symlink targets, component-order sorted, capped at
   MAX_UNREADABLE_GLOB_MATCHES naming the search root.
   Search-root inspection and walk errors are Fatal except
   absent / non-directory roots, which have no matches. *)
let expand_unreadable_globs ~patterns ~cwd ~max_depth =
  if patterns = [] || max_depth = Some 0 then Ok []
  else
    let by_root = ref [] in
    let error = ref None in
    List.iter
      (fun pattern ->
        if !error = None then
          match split_glob_pattern pattern ~cwd with
          | None ->
              error :=
                Some
                  (Printf.sprintf
                     "unreadable glob `%s` cannot be safely expanded; use a \
                      pattern with a non-root directory prefix"
                     pattern)
          | Some (root, _glob, absolute) -> (
              match
                (try Ok (Unix.stat root)
                 with Unix.Unix_error (e, _, _) -> Error e)
              with
              | Ok st when st.Unix.st_kind = Unix.S_DIR -> (
                  match glob_pattern_error absolute with
                  | Some reason ->
                      error :=
                        Some
                          (Printf.sprintf
                             "unreadable glob pattern is invalid for %s: \
                              %s"
                             root reason)
                  | None ->
                      (* Group by search root (BTreeMap upstream):
                         one walk per root, patterns deduplicated,
                         so identical patterns cannot double-count
                         against the match cap. *)
                      let existing =
                        match List.assoc_opt root !by_root with
                        | Some patterns -> patterns
                        | None -> []
                      in
                      if not (List.mem absolute existing) then
                        by_root :=
                          (root, absolute :: existing)
                          :: List.remove_assoc root !by_root)
              | Ok _ -> ()
              | Error (Unix.ENOENT | Unix.ENOTDIR) -> ()
              | Error e ->
                  error :=
                    Some
                      (Printf.sprintf
                         "failed to inspect unreadable glob search root %s: \
                          %s"
                         root (Unix.error_message e))))
      patterns;
    match !error with
    | Some e -> Error e
    | None ->
        let found = ref [] in
        let add root p =
          if not (List.mem p !found) then begin
            found := p :: !found;
            if List.length !found > max_unreadable_glob_matches then
              error :=
                Some
                  (Printf.sprintf
                     "unreadable glob expansion for %s matched more than %d \
                      paths"
                     root max_unreadable_glob_matches)
          end
        in
        let has_symlinked_component path =
          let rec go prefix = function
            | [] -> false
            | name :: rest ->
                let current = join prefix name in
                (try (Unix.lstat current).Unix.st_kind = Unix.S_LNK
                 with _ -> false)
                || go current rest
          in
          go "/"
            (String.split_on_char '/' path
             |> List.filter (fun c -> c <> "" && c <> "."))
        in
        List.iter
          (fun (root, absolute_patterns) ->
            let matches = ref 0 in
            let rec walk depth dir =
              if !error = None then
                match
                  (try Ok (Array.to_list (Sys.readdir dir))
                   with Sys_error msg -> Error msg)
                with
                | Error msg ->
                    error :=
                      Some
                        (Printf.sprintf
                           "failed to enumerate unreadable glob paths under \
                            %s: %s"
                           root msg)
                | Ok entries ->
                    List.iter
                      (fun name ->
                        if !error = None then begin
                          let path = join dir name in
                          let kind =
                            try
                              Some (Unix.lstat path).Unix.st_kind
                            with _ -> None
                          in
                          (match kind with
                           | Some Unix.S_REG ->
                               if
                                 List.exists
                                   (fun absolute_pattern ->
                                     glob_match absolute_pattern path)
                                   absolute_patterns
                               then begin
                                 if !matches = max_unreadable_glob_matches
                                 then
                                   error :=
                                     Some
                                       (Printf.sprintf
                                          "unreadable glob expansion for %s \
                                           matched more than %d paths"
                                          root
                                          max_unreadable_glob_matches)
                                 else begin
                                   incr matches;
                                   add root path;
                                   if has_symlinked_component path then
                                     try
                                       let canon = Unix.realpath path in
                                       if canon <> path then add root canon
                                     with _ -> ()
                                 end
                               end
                           | Some Unix.S_DIR ->
                               let depth_ok =
                                 match max_depth with
                                 | None -> true
                                 | Some d -> depth < d
                               in
                               if depth_ok then walk (depth + 1) path
                           | _ -> ())
                        end)
                      entries
            in
            walk 1 root)
          (List.sort
             (fun (a, _) (b, _) -> compare_path a b)
             !by_root);
        (match !error with
         | Some e -> Error e
         | None -> Ok (List.sort compare_path !found))

(* ---- restricted-read planner (bwrap.rs create_filesystem_args,
   restricted branch): tmpfs root, scoped --ro-bind read roots
   (platform defaults for :minimal), --dev, writable binds with
   protected-subpath carveouts, unreadable masks, --proc last. ---- *)
let restricted_filesystem_mounts ~read_roots ~writable_roots
    ~unreadable_paths options =
  let mounts = ref [ at (Tmpfs None) "/"; at Dev "/dev" ] in
  List.iter
    (fun root ->
      if path_exists root then
        mounts := !mounts @ [ at (Read (Path root)) root ])
    read_roots;
  let writable =
    List.sort (fun a b -> compare_path a.root b.root) writable_roots
  in
  List.iter
    (fun wr ->
      mounts := !mounts @ [ at (Write (Path wr.root)) wr.root ];
      List.iter
        (fun sub ->
          if path_exists sub then
            mounts := !mounts @ [ at (Read (Path sub)) sub ]
          else
            let base =
              match file_name_of_path sub with Some b -> b | None -> ""
            in
            if is_protected_metadata_name base then
              mounts :=
                !mounts
                @ [ at (Tmpfs (Some 0o555)) sub; at Remount_read_only sub ]
            else mounts := !mounts @ [ at Empty_file sub ])
        wr.read_only_subpaths)
    writable;
  mounts :=
    !mounts
    @ unreadable_mounts_for_plan
        ~writable_roots:(List.map (fun wr -> wr.root) writable)
        unreadable_paths;
  if options.mask_wsl_interop then
    mounts := !mounts @ [ at (Tmpfs None) wsl_interop_dir ];
  if
    options.mask_wslg_distro
    && not
         (wslg_mask_omitted ~unreadable_paths
            ~writable_roots:(List.map (fun wr -> wr.root) writable))
  then
    mounts :=
      !mounts
      @ [ at (Tmpfs (Some 0)) wslg_distro_root;
          at Remount_read_only wslg_distro_root ];
  (* bwrap.rs mask_proc: without a fresh procfs the root bind
     retains host procfs; hide it when WSL views are masked so
     host process roots cannot restore them. *)
  if options.mount_proc then mounts := !mounts @ [ at Proc "/proc" ]
  else if options.mask_wsl_interop || options.mask_wslg_distro then
    mounts := !mounts @ [ at (Tmpfs None) "/proc" ];
  !mounts

(* linux_run_main.rs is_proc_mount_failure / preflight: restrictive
   containers deny --proc /proc; the launcher retries mount_proc=false.
   Exact upstream matcher: a line containing "Can't mount proc on "
   (split_once, so a "bwrap: " prefix is fine) whose destination is
   /newroot/proc (bubblewrap < 0.12) or /proc and whose errno
   wording is one of the three handled spellings. *)
let is_proc_mount_failure stderr =
  let find_sub s sub =
    let ls = String.length s and lsub = String.length sub in
    let rec go i =
      if i + lsub > ls then None
      else if String.sub s i lsub = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  List.exists
    (fun line ->
      let prefix = "Can't mount proc on " in
      match find_sub line prefix with
      | None -> false
      | Some at ->
          let rest =
            String.sub line (at + String.length prefix)
              (String.length line - at - String.length prefix)
          in
          (match find_sub rest ": " with
           | None -> false
           | Some colon ->
               let dest = String.sub rest 0 colon in
               let diag =
                 String.sub rest (colon + 2)
                   (String.length rest - colon - 2)
               in
               (dest = "/newroot/proc" || dest = "/proc")
               && List.mem diag
                    [ "Invalid argument"; "Operation not permitted";
                      "Permission denied" ]))
    (List.map
       (fun line ->
         let n = String.length line in
         if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
         else line)
       (String.split_on_char '\n' stderr))
