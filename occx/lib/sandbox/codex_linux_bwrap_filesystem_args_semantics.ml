(* Linux bwrap filesystem-arg helpers, completeness deepening
   round 51 (sandbox line).  Census at e85d0619 vs upstream
   52baeae: plan-only 0, platform_verified = false, guardian
   absent-by-name 0 since round 43; the residual ledger's
   oldest entry is linux-sandbox bwrap.rs filesystem-arg
   helpers, previously only factored into Codex_bwrap /
   Codex_mount_planner.  Embodied semantic 1:1 under upstream
   names, 58 bodies: BwrapOptions::default,
   should_unshare_network, ProcAccess::mask,
   FileIdentity::from_metadata, SyntheticMountTarget
   missing/missing_empty_directory/existing_empty_file/
   existing_empty_directory/preserves_pre_existing_path/
   path/kind/matches, create_bwrap_command_args,
   create_full_filesystem_args, create_filesystem_args,
   MountPlanning::check_cancelled, verify_pin, opened_path,
   check_restriction_case, MountSources pin/finish_reads/
   last_covering/covering/file_type/mask_empty/bind/record/
   read_source/read_destination, validate_mount_source,
   finish_bind, expand_unreadable_globs, expand_globs,
   split_glob_pattern, glob_files, path_to_string,
   path_depth, canonical_target_if_symlinked_path,
   append_mount_target_parent_dir_args, check_mask_ancestors,
   plan_read_only_mount, append_read_only_subpath_args,
   mask_denial, validate_unreadable_root,
   append_existing_unreadable_path_args,
   is_within_allowed_write_paths,
   transient_empty_metadata_path, directory_is_empty,
   first_writable_symlink_component_in_path,
   find_first_non_existent_component, plus Rust path algebra
   (components/ancestors/starts_with/strip_prefix/Ord,
   absolutize) and the globset matcher glob_files compiles.
   Host effects enter through the injected [host] record;
   ordering, wording, mode bits and fail-closed decisions
   execute for real.  Mounts reuse Codex_bwrap Op/Mount.
   Production deviations fixed, found by probes below:
   plan_read_only_mount masked the carveout itself for a
   missing chain (upstream: first missing component);
   validate_mount_source picked the first sorted denial
   (upstream: deepest denied ancestor); ProcAccess::mask
   rejected /proc/+<pid>/fd and accepted overflowing pids;
   parent-dir args dropped ancestors when the anchor was
   not an ancestor (upstream take_while); path sorting was
   string order (PathBuf Ord is component order);
   unreadable directory masks used 0o555 (upstream 0, or
   0o111 with a writable descendant whose parent --dirs
   precede the seal); expand_unreadable_globs matched
   directories, followed child symlinks, swallowed
   search-root/walk errors and dropped the root from the
   cap wording; the managed-profile resolver dropped deny
   roots/globs under a root write grant and swallowed glob
   errors (fail-open; upstream synthesizes writable "/"
   and propagates).  ococ overlap registered only: no ococ
   bwrap mount planner exists. *)
let platform_verified = false
let deepened_count = 58
module B = Codex_bwrap
module Mp = Codex_mount_planner
module P = Codex_sandbox_policy
let linux_platform_default_read_roots = B.linux_platform_default_read_roots
let max_unreadable_glob_matches = 8192
let wsl_interop_dir = "/run/WSL"
let wslg_distro_root = "/mnt/wslg/distro"
type component = Root_dir | Cur_dir | Parent_dir | Normal of string
(* Path::components normalization: repeated separators and "."
   occurrences are removed, except a leading "./" is kept as
   CurDir; ".." is kept verbatim. *)
let components path =
  let parts = String.split_on_char '/' path in
  let absolute = String.length path > 0 && path.[0] = '/' in
  let rec go first acc = function
    | [] -> List.rev acc
    | "" :: rest -> go false acc rest
    | "." :: rest ->
        if first && not absolute then go false (Cur_dir :: acc) rest
        else go false acc rest
    | ".." :: rest -> go false (Parent_dir :: acc) rest
    | name :: rest -> go false (Normal name :: acc) rest
  in
  let comps = go true [] parts in
  if absolute then Root_dir :: comps else comps
let component_string = function
  | Root_dir -> "/"
  | Cur_dir -> "."
  | Parent_dir -> ".."
  | Normal name -> name
(* PathBuf::from components / push-join rendering. *)
let render_components comps =
  match comps with
  | [] -> ""
  | Root_dir :: rest ->
      "/" ^ String.concat "/" (List.map component_string rest)
  | _ -> String.concat "/" (List.map component_string comps)
let path_depth path = List.length (components path)
let parent_path path =
  match List.rev (components path) with
  | [] | [ Root_dir ] -> None
  | _ :: rest -> Some (render_components (List.rev rest))
let file_name path =
  match List.rev (components path) with
  | Normal name :: _ -> Some name
  | _ -> None
(* Ancestors including self, deepest first.  Rust: "/a/b" ->
   [/a/b; /a; /], "a/b" -> [a/b; a; ""], "/" -> [/]. *)
let ancestors path =
  let comps = components path in
  let floor = match comps with Root_dir :: _ -> 1 | _ -> 0 in
  let rec prefixes n acc =
    if n < floor then acc
    else
      prefixes (n - 1)
        (render_components (List.filteri (fun i _ -> i < n) comps) :: acc)
  in
  List.rev (prefixes (List.length comps) [])
let starts_with path prefix =
  let rec go a b =
    match (a, b) with
    | _, [] -> true
    | x :: xs, y :: ys -> x = y && go xs ys
    | [], _ :: _ -> false
  in
  go (components path) (components prefix)
let strip_prefix path prefix =
  let pc = components path and qc = components prefix in
  if not (starts_with path prefix) then None
  else
    Some
      (render_components
         (List.filteri (fun i _ -> i >= List.length qc) pc))
let join_path root suffix =
  if suffix = "" then root
  else if String.length suffix > 0 && suffix.[0] = '/' then suffix
  else if root = "" then suffix
  else if root = "/" then "/" ^ suffix
  else root ^ "/" ^ suffix
(* Path Ord: component-wise; Component's derived Ord orders
   Prefix < RootDir < CurDir < ParentDir < Normal, and Normal
   compares OsStr bytes. *)
let component_rank = function
  | Root_dir -> 1
  | Cur_dir -> 2
  | Parent_dir -> 3
  | Normal _ -> 4
let compare_component a b =
  match (a, b) with
  | Normal x, Normal y -> String.compare x y
  | _ -> compare (component_rank a) (component_rank b)
let compare_path a b =
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | [], _ :: _ -> -1
    | _ :: _, [] -> 1
    | x :: xs, y :: ys ->
        let c = compare_component x y in
        if c <> 0 then c else go xs ys
  in
  go (components a) (components b)
let sort_dedup_paths paths =
  let sorted = List.sort compare_path paths in
  let rec go = function
    | a :: (b :: _ as rest) -> if a = b then go rest else a :: go rest
    | l -> l
  in
  go sorted
let sort_by_depth paths =
  List.stable_sort (fun a b -> compare (path_depth a) (path_depth b)) paths
let is_absolute path = String.length path > 0 && path.[0] = '/'
(* absolutize: lexical "." / ".." resolution, ".." capped at
   the root for absolute paths, kept for relative ones. *)
let absolutize path =
  let absolute = is_absolute path in
  let rec go acc = function
    | [] -> List.rev acc
    | Root_dir :: rest -> go acc rest
    | Cur_dir :: rest -> go acc rest
    | Parent_dir :: rest -> (
        match acc with
        | Normal _ :: tail -> go tail rest
        | _ -> if absolute then go acc rest else go (Parent_dir :: acc) rest)
    | Normal name :: rest -> go (Normal name :: acc) rest
  in
  let comps = go [] (components path) in
  render_components (if absolute then Root_dir :: comps else comps)
let maybe_expand_home_directory ~home path =
  match home with
  | Some home when path = "~" -> home
  | Some home
    when String.length path > 2 && String.sub path 0 2 = "~/" ->
      join_path home (String.sub path 2 (String.length path - 2))
  | _ -> path
(* AbsolutePathBuf::resolve_path_against_base. *)
let resolve_path_against_base ~home path base =
  let expanded = maybe_expand_home_directory ~home path in
  if is_absolute expanded then absolutize expanded
  else absolutize (join_path (absolutize base) expanded)
(* Path::to_string_lossy: invalid UTF-8 sequences become
   U+FFFD, one per maximal invalid subsequence (Rust rules
   approximated per byte run). *)
let path_to_string path =
  if Mp.valid_utf8 path then path
  else
    let buf = Buffer.create (String.length path) in
    let n = String.length path in
    let rec go i =
      if i < n then
        let c = Char.code path.[i] in
        if c < 0x80 then begin
          Buffer.add_char buf path.[i];
          go (i + 1)
        end
        else
          let len =
            if c >= 0xC2 && c <= 0xDF then 2
            else if c >= 0xE0 && c <= 0xEF then 3
            else if c >= 0xF0 && c <= 0xF4 then 4
            else 0
          in
          if
            len > 0 && i + len <= n
            && Mp.valid_utf8 (String.sub path i len)
          then begin
            Buffer.add_substring buf path i len;
            go (i + len)
          end
          else begin
            Buffer.add_string buf "\xef\xbf\xbd";
            go (i + 1)
          end
    in
    go 0;
    Buffer.contents buf
let debug_path path = Printf.sprintf "%S" (path_to_string path)
type file_kind = File | Directory | Symlink | Other
type metadata = {
  kind : file_kind; dev : int;
  ino : int; size : int;
  nlink : int; uid : int;
}
type io_error = { err_kind : string; err_message : string; raw : int option }
let io_error kind message = { err_kind = kind; err_message = message; raw = None }
type host = {
  symlink_metadata : string -> (metadata, io_error) result;
  metadata : string -> (metadata, io_error) result;
  canonicalize : string -> (string, io_error) result;
  read_link : string -> (string, io_error) result; exists : string -> bool;
  try_exists : string -> (bool, io_error) result;
  read_dir : string -> (string list, io_error) result; is_symlink : string -> bool;
  home : string option; active_synthetic_target : string -> synthetic_target option;
  has_legacy_owner : string -> bool; live_bind_exempt : string -> bool;
  opened_path_of : string -> (string, io_error) result; mount_id_of : string -> int option;
  euid : int; }
and synthetic_kind = Empty_file | Empty_directory
and synthetic_target = {
  target_path : string; target_kind : synthetic_kind;
  pre_existing_path : (int * int) option; }
let metadata_of kind ?(dev = 1) ?(ino = 1) ?(size = 0) ?(nlink = 1)
    ?(uid = 1000) () = { kind; dev; ino; size; nlink; uid }
let empty_host =
  let missing _ =
    Error (io_error "NotFound" "No such file or directory (os error 2)")
  in
  { symlink_metadata = missing; metadata = missing;
    canonicalize = missing;
    read_link = (fun _ ->
        Error (io_error "InvalidInput" "Invalid argument (os error 22)"));
    exists = (fun _ -> false); try_exists = (fun _ -> Ok false);
    read_dir = missing; is_symlink = (fun _ -> false);
    home = None; active_synthetic_target = (fun _ -> None);
    has_legacy_owner = (fun _ -> false); live_bind_exempt = (fun _ -> false);
    opened_path_of = (fun path -> Ok path); mount_id_of = (fun _ -> None);
    euid = 1000 }
type bwrap_network_mode = Full_access | Isolated | Proxy_only | Prepared_proxy
let should_unshare_network = function
  | Isolated | Proxy_only -> true
  | Full_access | Prepared_proxy -> false
type bwrap_options = {
  register_targets : bool; implicit_tmpdir_root : string option;
  mount_proc : bool; require_command_cwd : bool;
  inherit_pid_namespace : bool; network_mode : bwrap_network_mode;
  file_overlay_dest : string option; reuse_fd_limit : int option;
  mask_wsl_interop : bool; mask_wslg_distro : bool;
  glob_scan_max_depth : int option; expected_helper_mounts : string option;
}
let bwrap_options_default =
  { register_targets = false; implicit_tmpdir_root = None;
    mount_proc = true; require_command_cwd = false;
    inherit_pid_namespace = false; network_mode = Full_access;
    file_overlay_dest = None; reuse_fd_limit = None;
    mask_wsl_interop = false; mask_wslg_distro = false;
    glob_scan_max_depth = None; expected_helper_mounts = None }
type proc_access = Fresh | Inherited | Hidden
(* Rust u32::from_str: optional leading '+', digits only, no
   overflow past 4294967295. *)
let parse_u32 s =
  let s =
    if String.length s > 0 && s.[0] = '+' then
      String.sub s 1 (String.length s - 1)
    else s
  in
  if s = "" || not (String.for_all (fun c -> c >= '0' && c <= '9') s) then
    None
  else
    let rec go i acc =
      if i >= String.length s then Some acc
      else
        let acc = (acc * 10) + (Char.code s.[i] - Char.code '0') in
        if acc > 4294967295 then None else go (i + 1) acc
    in
    go 0 0
let proc_access_mask host access path =
  let process_subpath =
    match strip_prefix path "/proc" with
    | None | Some "" -> None
    | Some rel -> (
        match String.split_on_char '/' rel with
        | name :: rest
          when name = "self" || name = "thread-self"
               || parse_u32 name <> None ->
            Some rest
        | _ -> None)
  in
  let hides =
    starts_with "/proc" path
    || starts_with path "/dev/fd"
    ||
    match process_subpath with
    | None -> false
    | Some sub ->
        (match sub with "fd" :: _ -> true | _ -> false)
        || List.length sub <> 1
        ||
        (match host.symlink_metadata path with
         | Ok entry -> entry.kind <> File
         | Error _ -> true)
  in
  if hides then Hidden else access
type file_identity = { fi_dev : int; fi_ino : int }
let file_identity_from_metadata (m : metadata) =
  { fi_dev = m.dev; fi_ino = m.ino }
let synthetic_missing path =
  { target_path = path; target_kind = Empty_file; pre_existing_path = None }
let synthetic_missing_empty_directory path =
  { target_path = path; target_kind = Empty_directory;
    pre_existing_path = None }
let synthetic_existing_empty_file path (m : metadata) =
  { target_path = path; target_kind = Empty_file;
    pre_existing_path = Some (m.dev, m.ino) }
let synthetic_existing_empty_directory path (m : metadata) =
  { target_path = path; target_kind = Empty_directory;
    pre_existing_path = Some (m.dev, m.ino) }
let synthetic_preserves_pre_existing_path t = t.pre_existing_path <> None
let synthetic_path t = t.target_path
let synthetic_kind t = t.target_kind
let synthetic_matches t (m : metadata) =
  t.pre_existing_path = Some (m.dev, m.ino)
  && match t.target_kind with
  | Empty_file -> m.kind = File
  | Empty_directory -> m.kind = Directory
type bwrap_args = {
  mutable args : string list; mutable mounts : B.mount list;
  mutable proc_self_fd_access : proc_access;
  mutable synthetic_mount_targets : synthetic_target list; }
let new_bwrap_args () =
  { args = []; mounts = [];
    proc_self_fd_access = Inherited; synthetic_mount_targets = [] }
let emit state mount = state.mounts <- state.mounts @ [ mount ]
type mount_planning = | Launch
  | Reuse of { cancelled : unit -> bool }
let check_cancelled = function
  | Launch -> Ok ()
  | Reuse { cancelled } ->
      if cancelled () then
        Error "Interrupted (os error 4)"
      else Ok ()
(* Compare the pin to a directory entry without following a
   replacement leaf symlink; identities enter as (dev, ino). *)
let verify_pin ~label ~pinned ~named =
  if pinned = named then Ok ()
  else Error (Printf.sprintf "mount source changed: %s" (debug_path label))
let opened_path fd = Printf.sprintf "/proc/self/fd/%d" fd
(* A synthetic root distinguishes names a host filesystem may
   fold together; let the kernel compare ambiguous prefixes.
   [open_path] is O_PATH|O_CLOEXEC (follows links): None on
   ENOENT/NOTDIR, Error otherwise. *)
let check_restriction_case host ~open_path grant restriction =
  if starts_with grant restriction || starts_with restriction grant then
    Ok ()
  else
    let gc = components grant and rc = components restriction in
    let rec ascii_differs a b =
      match (a, b) with
      | x :: xs, y :: ys ->
          let xs' = component_string x and ys' = component_string y in
          let ascii s = String.for_all (fun c -> Char.code c < 0x80) s in
          if
            ascii xs' && ascii ys'
            && String.lowercase_ascii xs' <> String.lowercase_ascii ys'
          then true
          else ascii_differs xs ys
      | _ -> false
    in
    if ascii_differs gc rc then Ok ()
    else
      let depth = min (List.length gc) (List.length rc) in
      let prefix comps =
        render_components (List.filteri (fun i _ -> i < depth) comps)
      in
      let a = prefix gc and b = prefix rc in
      match (open_path a, open_path b) with
      | Error e, _ | _, Error e -> Error e.err_message
      | Ok None, _ | _, Ok None -> Ok ()
      | Ok (Some left), Ok (Some right) ->
          if (left.dev, left.ino) <> (right.dev, right.ino) then Ok ()
          else if
            String.lowercase_ascii a <> String.lowercase_ascii b
            && left.kind = File && left.nlink > 1
            && host.opened_path_of a <> host.opened_path_of b
            && host.mount_id_of a <> None
            && host.mount_id_of a = host.mount_id_of b
          then Ok ()
          else
            Error
              (Printf.sprintf
                 "sandbox restriction uses ambiguous path casing: %s"
                 (debug_path restriction))
type pinned_mount_source = { pin_path : string; pin_fd : int }
type mount_sources = {
  fd_ceiling : int option; mutable grants : (string * pinned_mount_source) list;
  mutable mounts_index : (string * int) list; }
let new_mount_sources ?fd_ceiling () =
  { fd_ceiling; grants = []; mounts_index = [] }
(* pin: cache one open object per grant; fd ceiling and
   procfs-spelling acceptance as upstream. *)
let pin sources ~canonicalize ~open_pinned ~opened_spelling
    ~openat2_no_symlinks root =
  match List.assoc_opt root sources.grants with
  | Some pinned -> Ok pinned
  | None ->
      let ( let* ) = Result.bind in
      let* path =
        canonicalize root |> Result.map_error (fun e -> e.err_message)
      in
      let* fd, identity =
        open_pinned path |> Result.map_error (fun e -> e.err_message)
      in
      if
        match sources.fd_ceiling with
        | Some limit -> fd >= limit
        | None -> false
      then Error "too many open files to cache this filesystem helper"
      else
        let* spelling =
          opened_spelling fd |> Result.map_error (fun e -> e.err_message)
        in
        let insert () =
          let pinned = { pin_path = path; pin_fd = fd } in
          sources.grants <- sources.grants @ [ (root, pinned) ];
          Ok pinned
        in
        if spelling = path then insert ()
        else
          let* checked_fd, checked_identity =
            openat2_no_symlinks path
            |> Result.map_error (fun e -> e.err_message)
          in
          let* () =
            verify_pin ~label:root ~pinned:identity ~named:checked_identity
          in
          let* checked_spelling =
            opened_spelling checked_fd
            |> Result.map_error (fun e -> e.err_message)
          in
          if checked_spelling <> spelling then
            Error
              (Printf.sprintf "mount source changed: %s" (debug_path root))
          else insert ()
let record sources plan mount =
  sources.mounts_index <-
    (mount.B.dest, List.length !plan)
    :: List.remove_assoc mount.B.dest sources.mounts_index;
  plan := !plan @ [ mount ]
let last_covering sources path =
  ancestors path
  |> List.filter_map (fun p -> List.assoc_opt p sources.mounts_index)
  |> List.fold_left max (-1)
  |> fun best -> if best < 0 then None else Some best
let covering sources plan path =
  match last_covering sources path with
  | None -> None
  | Some i -> List.nth_opt plan i
(* finish_reads: drop bootstrap read groups a later parent
   hides; retained heads are re-indexed at their new plan
   position.  Groups are (start, len) ranges. *)
let finish_reads sources plan groups =
  let retained = ref [] in
  let out = ref [] in
  let rec go i = function
    | [] -> ()
    | mount :: rest -> (
        match List.find_opt (fun (start, _) -> start = i) groups with
        | Some (_, len) when last_covering sources mount.B.dest <> Some i ->
            let rec drop n l =
              if n <= 0 then l
              else match l with [] -> [] | _ :: t -> drop (n - 1) t
            in
            go (i + len) (drop (len - 1) rest)
        | Some _ ->
            retained := (mount.B.dest, List.length !out)
              :: List.remove_assoc mount.B.dest !retained; out := !out @ [ mount ];
            go (i + 1) rest
        | None ->
            out := !out @ [ mount ];
            go (i + 1) rest)
  in
  go 0 plan; sources.mounts_index <- !retained;
  !out
let read_source sources plan path =
  match covering sources plan path with
  | Some { B.op = B.Read (B.Path source); dest } -> (
      match strip_prefix path dest with
      | Some "" -> Some source
      | Some suffix -> Some (join_path source suffix)
      | None -> None)
  | Some { B.op = B.Read (B.Fd fd); dest } -> (
      let source = opened_path (Obj.magic fd) in
      match strip_prefix path dest with
      | Some "" -> Some source
      | Some suffix -> Some (join_path source suffix)
      | None -> None)
  | _ -> None
(* read_destination: resolve inherited links against
   installed mounts; 41 expansions then ELOOP. *)
let read_destination host sources plan path =
  let rec links fuel dest pending =
    if fuel < 0 then Error "Too many levels of symbolic links (os error 40)"
    else
      let rec walk dest = function
        | [] -> Ok dest
        | Root_dir :: rest -> walk "/" rest
        | Cur_dir :: rest -> walk dest rest
        | Parent_dir :: rest ->
            walk (Option.value (parent_path dest) ~default:"/") rest
        | Normal name :: rest -> (
            let dest' = join_path dest name in
            let is_mount_dest =
              match covering sources plan dest' with
              | Some m -> m.B.dest = dest'
              | None -> false
            in
            if is_mount_dest then walk dest' rest
            else
              let link =
                match read_source sources plan dest' with
                | Some source -> host.read_link source
                | None ->
                    if dest' = "/dev/ptmx" then Ok "pts/ptmx"
                    else
                      Error
                        { (io_error "InvalidInput" "not a link") with
                          raw = Some 22 }
              in
              match link with
              | Ok target ->
                  let pending' =
                    join_path target (render_components rest)
                  in
                  (* dest pops the link component, then the link
                     target's components walk from there (an
                     absolute target resets via Root_dir). *)
                  links (fuel - 1) dest pending'
              | Error e when e.raw = Some 22 || e.raw = Some 2 ->
                  walk dest' rest
              | Error e -> Error e.err_message)
      in
      walk dest (components pending)
  in
  links 40 "" path
(* file_type through the plan: covering fd bind suffix stat,
   else host stat of the read source.  NOENT/NOTDIR -> None;
   EACCES outside every bind of a tmpfs-root plan -> None. *)
let file_type host sources plan path =
  let lookup =
    match covering sources plan path with
    | Some { B.op = B.Read (B.Fd _) | B.Write (B.Fd _); dest } -> (
        match strip_prefix path dest with
        | Some suffix -> host.metadata (join_path dest suffix)
        | None -> host.metadata path)
    | _ ->
        host.metadata
          (Option.value (read_source sources plan path) ~default:path)
  in
  match lookup with
  | Ok m -> Ok (Some m.kind)
  | Error e when e.err_kind = "NotFound" || e.err_kind = "NotADirectory" ->
      Ok None
  | Error e
    when e.err_kind = "PermissionDenied"
         && (match plan with
          | { B.dest = "/"; op = B.Tmpfs _ } :: rest ->
              not
                (List.exists
                   (fun m ->
                     starts_with path m.B.dest || starts_with m.B.dest path)
                   rest)
          | _ -> false) ->
      Ok None
  | Error e -> Error e.err_message
(* mask_empty: adopt a peer's shared target when this
   placeholder does not preserve a pre-existing path. *)
let mask_empty host sources state target =
  let target =
    if
      (not (synthetic_preserves_pre_existing_path target))
      && host.active_synthetic_target target.target_path <> None
    then Option.get (host.active_synthetic_target target.target_path)
    else target
  in
  state.proc_self_fd_access <-
    proc_access_mask host state.proc_self_fd_access target.target_path;
  let plan = ref state.mounts in
  (match target.target_kind with
   | Empty_file -> record sources plan (B.at B.Empty_file target.target_path)
   | Empty_directory ->
       record sources plan
         (B.at (B.Tmpfs (Some 0o555)) target.target_path);
       plan := !plan @ [ B.at B.Remount_read_only target.target_path ]); state.mounts <- !plan;
  state.synthetic_mount_targets <- state.synthetic_mount_targets @ [ target ]
(* bind: a carveout under a covering writable fd bind must
   still name the pinned object (verify_pin on the suffix);
   then record.  Identities enter via [identity_of]. *)
let bind sources plan ~identity_of ~named_identity mount =
  let verify =
    match covering sources !plan mount.B.dest with
    | Some { B.op = B.Write (B.Fd parent); dest } -> (
        match mount.B.op with
        | B.Read (B.Fd file) | B.Write (B.Fd file) -> (
            match strip_prefix mount.B.dest dest with
            | Some suffix ->
                verify_pin ~label:mount.B.dest
                  ~pinned:(identity_of file)
                  ~named:(named_identity ~parent ~suffix)
                |> Result.map (fun () -> suffix)
            | None -> Error "strip_prefix failed")
        | _ -> Ok "")
    | _ -> Ok ""
  in
  match verify with
  | Error _ as e -> e
  | Ok _ ->
      record sources plan mount;
      Ok ()
(* Only an independently granted path below a physical denial
   can reopen it.  The denied ancestor is the deepest one
   (source.ancestors().find). *)
let validate_mount_source ~physical_denials ~source ~access
    ~allows_reopening = if
    (not (Mp.valid_utf8 source))
    && List.exists
         (fun denied ->
           starts_with denied source || starts_with source denied)
         physical_denials
  then
    Error
      (Printf.sprintf "mount source must be valid UTF-8: %s"
         (debug_path source))
  else
    match
      List.find_opt
        (fun ancestor -> List.mem ancestor physical_denials)
        (ancestors source)
    with
    | Some denied when not (allows_reopening ~source ~denied ~access) ->
        Error
          (Printf.sprintf
             "sandbox cannot mount %s with %s access beneath denied path %s"
             source access denied)
    | _ -> Ok ()
(* finish_bind: record proc-fd visibility and mask daemon
   socket directories the bind exposes, in BTreeSet order. *)
let finish_bind host state ~source ~mount_root ~daemon_directories =
  if mount_root = "/" || mount_root = "/proc" then
    state.proc_self_fd_access <- Inherited
  else begin
    state.proc_self_fd_access <-
      proc_access_mask host state.proc_self_fd_access mount_root;
    state.proc_self_fd_access <-
      proc_access_mask host state.proc_self_fd_access source
  end;
  let rec go = function
    | [] -> Ok ()
    | daemon :: rest ->
        if starts_with source daemon then
          Error "app-server socket directory cannot be a sandbox mount root"
        else
          match strip_prefix daemon source with
          | None -> go rest
          | Some suffix ->
              let destination =
                if suffix = "" then mount_root
                else join_path mount_root suffix
              in
              state.proc_self_fd_access <-
                proc_access_mask host state.proc_self_fd_access destination;
              if not (Mp.valid_utf8 destination) then
                Error "app-server socket mask path must be valid UTF-8"
              else begin
                emit state (B.at (B.Tmpfs (Some 0)) destination);
                emit state (B.at B.Remount_read_only destination);
                go rest
              end
  in
  go (sort_dedup_paths daemon_directories)
let is_within_allowed_write_paths path allowed =
  List.exists (starts_with path) allowed
let directory_is_empty host path =
  match host.read_dir path with Ok [] -> true | _ -> false
type empty_protected_metadata_path = | Empty_file_meta of metadata
  | Empty_dir_meta of metadata
let transient_empty_metadata_path host path =
  match file_name path with
  | Some name when P.is_protected_metadata_name name -> (
      match host.symlink_metadata path with
      | Ok m when m.kind = File && m.size = 0 -> Some (Empty_file_meta m)
      | Ok m when m.kind = Directory && directory_is_empty host path ->
          Some (Empty_dir_meta m)
      | _ -> None)
  | _ -> None
(* Walk the logical path component by component (Rust
   components, ".." pops); stop at the first component that
   cannot be lstat'ed. *)
let walk_components _host target visit =
  let rec go current = function
    | [] -> None
    | Root_dir :: rest -> go "/" rest
    | Cur_dir :: rest -> go current rest
    | Parent_dir :: rest ->
        go (Option.value (parent_path current) ~default:"") rest
    | Normal name :: rest -> (
        let current' = join_path current name in
        match visit current' with
        | `Stop result -> result
        | `Continue -> go current' rest)
  in
  go "" (components target)
let first_writable_symlink_component_in_path host target allowed =
  walk_components host target (fun current ->
      match host.symlink_metadata current with
      | Error _ -> `Stop None
      | Ok m ->
          if m.kind = Symlink && is_within_allowed_write_paths current allowed
          then `Stop (Some current)
          else `Continue)
let find_first_non_existent_component host target =
  walk_components host target (fun current ->
      if not (host.exists current) then `Stop (Some current) else `Continue)
let canonical_target_if_symlinked_path host path =
  let found =
    walk_components host path (fun current ->
        match host.symlink_metadata current with
        | Error _ -> `Stop (Some `Missing)
        | Ok m ->
            if m.kind = Symlink then `Stop (Some `Symlink) else `Continue)
  in
  match found with
  | Some `Symlink -> (
      match host.canonicalize path with
      | Ok target when target <> path -> Some target
      | _ -> None)
  | _ -> None
let validate_unreadable_root host unreadable_root allowed =
  match first_writable_symlink_component_in_path host unreadable_root allowed with
  | Some symlink ->
      Error
        (Printf.sprintf
           "cannot enforce sandbox deny-read path %s because it crosses \
            writable symlink %s"
           unreadable_root symlink)
  | None -> Ok ()
(* append_mount_target_parent_dir_args: --dir for ancestors
   of the target (or its parent for a file target) strictly
   below [anchor] in take_while order: stop at the anchor,
   emit shallowest first; an anchor that is not an ancestor
   emits every ancestor up to the root. *)
let append_mount_target_parent_dir_args host mounts mount_target anchor =
  let dir =
    if host.exists mount_target
       && (match host.metadata mount_target with
           | Ok m -> m.kind = Directory
           | Error _ -> false)
    then Some mount_target
    else parent_path mount_target
  in
  match dir with
  | None -> mounts
  | Some dir ->
      let rec take acc = function
        | [] -> acc
        | p :: _ when p = anchor -> acc
        | p :: rest -> take (p :: acc) rest
      in
      (* take conses deepest-first ancestors into
         shallowest-first order. *)
      let dirs = take [] (ancestors dir) in
      mounts @ List.map (fun p -> B.at (B.Dir None) p) dirs
let check_mask_ancestors missing masks =
  if missing = [] then Ok ()
  else
    let rec go = function
      | [] -> Ok ()
      | (m : B.mount) :: rest -> (
          match m.op with
          | B.File_mask | B.Empty_file | B.Tmpfs _ -> (
              match
                ancestors m.dest |> List.tl
                |> List.find_opt (fun p -> List.mem p missing)
              with
              | Some dir ->
                  Error
                    (Printf.sprintf "mount ancestor changed: %s"
                       (debug_path dir))
              | None -> go rest)
          | _ -> go rest)
    in
    go masks
(* Project the carveout onto the physical mount root, find
   the first missing entry in the tree bwrap will mount,
   collect writable ancestor dirs to pin, return the mask
   target.  The missing walk keeps overwriting [mask] as it
   climbs, so a missing chain masks its first (shallowest)
   missing component. *)
let plan_read_only_mount host ~root ~mount_root ~path ~lookup
    ~is_path_writable ~parents ~missing_parents = let target =
    match strip_prefix path root with
    | Some "" -> mount_root
    | Some suffix -> join_path mount_root suffix
    | None -> path
  in
  let suffix = Option.value (strip_prefix target mount_root) ~default:target in
  if not (Mp.valid_utf8 suffix) then
    Error "sandbox read-only mount path must be valid UTF-8"
  else
    let rec find_mask mask = function
      | [] -> Ok mask
      | p :: rest -> (
          match lookup p with
          | Error e -> Error e
          | Ok None -> find_mask p rest
          | Ok (Some kind) ->
              if p <> target && kind <> Directory then
                if host.active_synthetic_target p = None then
                  Error "Not a directory (os error 20)"
                else Ok p
              else Ok mask)
    in
    match find_mask target (ancestors target) with
    | Error _ as e -> e
    | Ok mask ->
        List.iter
          (fun dir ->
            match strip_prefix dir mount_root with
            | Some suffix when suffix <> "" ->
                if is_path_writable (join_path root suffix) then
                  parents := sort_dedup_paths (dir :: !parents)
            | _ -> ())
          (List.tl (ancestors mask));
        if mask = target then Ok target
        else begin
          missing_parents := mask :: !missing_parents;
          Ok mask
        end
let append_existing_unreadable_path_args host state unreadable_root allowed
    kind = state.proc_self_fd_access <-
    proc_access_mask host state.proc_self_fd_access unreadable_root;
  if kind = Directory then begin
    let writable_descendants =
      allowed
      |> List.filter (fun p -> p <> unreadable_root && starts_with p unreadable_root)
      |> sort_by_depth
    in
    let mode = if writable_descendants = [] then 0 else 0o111 in
    emit state (B.at (B.Tmpfs (Some mode)) unreadable_root);
    List.iter
      (fun descendant ->
        state.mounts <-
          append_mount_target_parent_dir_args host state.mounts descendant
            unreadable_root)
      writable_descendants;
    emit state (B.at B.Remount_read_only unreadable_root)
  end
  else emit state (B.at B.File_mask unreadable_root)
let mask_denial host sources state unreadable_root allowed =
  match validate_unreadable_root host unreadable_root allowed with
  | Error _ as e -> e
  | Ok () -> (
      let covering_mount = covering sources state.mounts unreadable_root in
      let covered_by_synthetic =
        match covering_mount with
        | Some m when m.B.dest <> unreadable_root -> (
            match m.op with B.Empty_file | B.Tmpfs _ -> true | _ -> false)
        | _ -> false
      in
      if covered_by_synthetic then Ok ()
      else
        match file_type host sources state.mounts unreadable_root with
        | Error e -> Error e
        | Ok (Some kind) ->
            append_existing_unreadable_path_args host state unreadable_root
              allowed kind;
            Ok ()
        | Ok None ->
            let rec first_missing missing =
              match parent_path missing with
              | None -> `Missing missing
              | Some parent -> (
                  match file_type host sources state.mounts parent with
                  | Error e -> `Error e
                  | Ok (Some _) -> (
                      match host.active_synthetic_target parent with
                      | Some target when target.target_kind = Empty_file ->
                          `Adopt target
                      | _ -> `Missing missing)
                  | Ok None -> first_missing parent)
            in
            match first_missing unreadable_root with
            | `Error e -> Error e
            | `Adopt target ->
                mask_empty host sources state target;
                Ok ()
            | `Missing missing ->
                if is_within_allowed_write_paths missing allowed then
                  if not (Mp.valid_utf8 missing) then
                    Error "missing deny mount path must be valid UTF-8"
                  else if host.live_bind_exempt missing then Ok ()
                  else begin
                    let target =
                      if missing = unreadable_root then
                        synthetic_missing missing
                      else synthetic_missing_empty_directory missing
                    in
                    mask_empty host sources state target;
                    Ok ()
                  end
                else Ok ())
let append_read_only_subpath_args host sources state subpath allowed
    daemon_directories = match transient_empty_metadata_path host subpath with
  | Some meta when is_within_allowed_write_paths subpath allowed ->
      let target =
        match meta with
        | Empty_file_meta m -> synthetic_existing_empty_file subpath m
        | Empty_dir_meta m -> synthetic_existing_empty_directory subpath m
      in
      mask_empty host sources state target;
      Ok ()
  | _ -> (
      match host.metadata subpath with
      | Error _ -> (
          match find_first_non_existent_component host subpath with
          | Some missing ->
              let moved =
                match covering sources state.mounts subpath with
                | Some m -> starts_with m.B.dest missing
                | None -> false
              in
              if moved then
                Error
                  (Printf.sprintf "read-only mount source moved: %s"
                     (debug_path subpath))
              else begin
                if is_within_allowed_write_paths missing allowed then begin
                  let target =
                    match file_name missing with
                    | Some name when P.is_protected_metadata_name name ->
                        synthetic_missing_empty_directory missing
                    | _ -> synthetic_missing missing
                  in
                  mask_empty host sources state target
                end;
                Ok ()
              end
          | None -> (
              (* Placeholder appeared during the walk; re-stat
                 and propagate the error if it vanished. *)
              match host.metadata subpath with
              | Ok _ -> Ok ()
              | Error e -> Error e.err_message))
      | Ok metadata ->
          if is_within_allowed_write_paths subpath allowed then begin
            if
              metadata.kind = File && metadata.size = 0
              && not (host.is_symlink subpath)
            then
              state.synthetic_mount_targets <-
                state.synthetic_mount_targets
                @ [ synthetic_existing_empty_file subpath metadata ];
            match host.canonicalize subpath with
            | Error e -> Error e.err_message
            | Ok physical when physical <> subpath ->
                Error
                  (Printf.sprintf "read-only mount source changed: %s"
                     (debug_path subpath))
            | Ok _ ->
                let plan = ref state.mounts in
                record sources plan (B.at (B.Read (B.Path subpath)) subpath);
                state.mounts <- !plan;
                finish_bind host state ~source:subpath ~mount_root:subpath
                  ~daemon_directories
          end
          else Ok ())
(* globset matcher: '*' and '?' do not cross '/', '**'
   crosses (a leading '**/' also matches empty), character
   classes with '!' negation and ranges, '\' escapes the
   next character, unclosed classes are literal '[' when
   allow_unclosed_class. *)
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
                pi + 1 < lp && si < ls && path.[si] = pattern.[pi + 1]
                && go (pi + 2) (si + 1)
            | '*' ->
                if pi + 1 < lp && pattern.[pi + 1] = '*' then
                  let rest = pi + 2 in
                  let rest =
                    if rest < lp && pattern.[rest] = '/' then rest + 1
                    else rest
                  in
                  go rest si || (si < ls && go pi (si + 1))
                else
                  go (pi + 1) si
                  || (si < ls && path.[si] <> '/' && go pi (si + 1))
            | '?' -> si < ls && path.[si] <> '/' && go (pi + 1) (si + 1)
            | '[' -> (
                let neg, start =
                  if pi + 1 < lp && pattern.[pi + 1] = '!' then
                    (true, pi + 2)
                  else (false, pi + 1)
                in
                (* A ']' immediately after '[' or '[!' is literal. *)
                let scan_from =
                  if start < lp && pattern.[start] = ']' then start + 1
                  else start
                in
                let rec scan j =
                  if j >= lp then None
                  else if pattern.[j] = ']' then Some j
                  else scan (j + 1)
                in
                match scan scan_from with
                | None -> si < ls && path.[si] = '[' && go (pi + 1) (si + 1)
                | Some close ->
                    if si >= ls || path.[si] = '/' then false
                    else
                      let c = path.[si] in
                      let rec mem j =
                        if j >= close then false
                        else if j + 2 < close && pattern.[j + 1] = '-' then
                          (pattern.[j] <= c && c <= pattern.[j + 2])
                          || mem (j + 3)
                        else pattern.[j] = c || mem (j + 1)
                      in
                      (mem start <> neg) && go (close + 1) (si + 1))
            | c -> si < ls && path.[si] = c && go (pi + 1) (si + 1)
        in
        Hashtbl.replace memo (pi, si) r;
        r
  in
  go 0 0
(* split_glob_pattern: resolve against cwd (absolutize),
   split at the first metacharacter; root-level scans are
   refused. *)
let split_glob_pattern host pattern cwd =
  let absolute =
    resolve_path_against_base ~home:host.home pattern cwd
  in
  let pattern = path_to_string absolute in
  let n = String.length pattern in
  let rec find i =
    if i >= n then None
    else if String.contains "*?[]" pattern.[i] then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some idx ->
      let static_prefix = String.sub pattern 0 idx in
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
          else String.sub pattern 0 search_root_end
        in
        let glob =
          String.sub pattern (search_root_end + 1) (n - search_root_end - 1)
        in
        if glob = "" then None else Some (search_root, glob)
(* glob_files override spelling: anchored "/<glob>", a
   trailing unescaped space is escaped. *)
let glob_override_spelling glob =
  let anchored = "/" ^ glob in
  let n = String.length anchored in
  if
    anchored.[n - 1] = ' '
    && not (n >= 2 && String.sub anchored (n - 2) 2 = "\\ ")
  then String.sub anchored 0 (n - 1) ^ "\\ "
  else anchored
(* glob_files: regular files only, child symlinks not
   followed, cap naming the root. *)
let glob_files host ~search_root ~globs ~max_depth planning =
  let overrides = List.map glob_override_spelling globs in
  let matched path =
    match strip_prefix path search_root with
    | Some suffix ->
        let anchored = "/" ^ suffix in
        List.exists (fun glob -> glob_match glob anchored) overrides
    | None -> false
  in
  let rechecking = match planning with Reuse _ -> true | Launch -> false in
  let _ = rechecking in
  let found = ref [] in
  let error = ref None in
  let rec walk depth dir =
    if !error = None then
      match check_cancelled planning with
      | Error e -> error := Some e
      | Ok () -> (
          match host.read_dir dir with
          | Error e ->
              error := Some
                  (Printf.sprintf
                     "failed to enumerate unreadable glob paths under %s: %s"
                     search_root e.err_message)
          | Ok names ->
              List.iter
                (fun name ->
                  if !error = None then begin
                    let path = join_path dir name in
                    match host.symlink_metadata path with
                    | Ok m when m.kind = File ->
                        if matched path then begin
                          if List.length !found = max_unreadable_glob_matches
                          then
                            error := Some
                                (Printf.sprintf
                                   "unreadable glob expansion for %s \
                                    matched more than %d paths"
                                   search_root max_unreadable_glob_matches)
                          else found := path :: !found
                        end
                    | Ok m when m.kind = Directory ->
                        let depth_ok =
                          match max_depth with
                          | None -> true
                          | Some d -> depth < d
                        in
                        if depth_ok then walk (depth + 1) path
                    | _ -> ()
                  end)
                names)
  in
  walk 1 search_root;
  match !error with Some e -> Error e | None -> Ok (List.rev !found)
let expand_globs host ~patterns ~cwd ~max_depth planning =
  if patterns = [] || max_depth = Some 0 then Ok []
  else
    let by_root = ref [] in
    let rec group = function
      | [] -> Ok ()
      | pattern :: rest -> (
          match check_cancelled planning with
          | Error e -> Error e
          | Ok () -> (
              match split_glob_pattern host pattern cwd with
              | None ->
                  Error
                    (Printf.sprintf
                       "unreadable glob `%s` cannot be safely expanded; \
                        use a pattern with a non-root directory prefix"
                       pattern)
              | Some (search_root, glob) -> (
                  match host.metadata search_root with
                  | Ok m when m.kind = Directory ->
                      let existing =
                        Option.value
                          (List.assoc_opt search_root !by_root)
                          ~default:[]
                      in
                      by_root := (search_root, existing @ [ glob ])
                        :: List.remove_assoc search_root !by_root;
                      group rest
                  | Ok _ -> group rest
                  | Error e
                    when e.err_kind = "NotFound"
                         || e.err_kind = "NotADirectory" ->
                      group rest
                  | Error e ->
                      Error
                        (Printf.sprintf
                           "failed to inspect unreadable glob search root \
                            %s: %s"
                           search_root e.err_message))))
    in
    match group patterns with
    | Error _ as e -> e
    | Ok () ->
        let expanded = ref [] in
        let error = ref None in
        List.iter
          (fun (search_root, globs) ->
            if !error = None then
              match glob_files host ~search_root ~globs ~max_depth planning with
              | Error e -> error := Some e
              | Ok paths ->
                  List.iter
                    (fun path ->
                      if !error = None then
                        match check_cancelled planning with
                        | Error e -> error := Some e
                        | Ok () ->
                            (match
                               canonical_target_if_symlinked_path host path
                             with
                             | Some target ->
                                 expanded := sort_dedup_paths (target :: !expanded)
                             | None -> ()); expanded := sort_dedup_paths (path :: !expanded);
                            if
                              List.length !expanded
                              > max_unreadable_glob_matches
                            then
                              error := Some
                                  (Printf.sprintf
                                     "unreadable glob expansion for %s \
                                      matched more than %d paths"
                                     search_root
                                     max_unreadable_glob_matches))
                    paths)
          (List.sort
             (fun (a, _) (b, _) -> compare_path a b)
             !by_root);
        (match !error with Some e -> Error e | None -> Ok !expanded)
let expand_unreadable_globs host ~patterns ~cwd ~max_depth =
  expand_globs host ~patterns ~cwd ~max_depth Launch
let create_full_filesystem_args options =
  let state = new_bwrap_args () in
  state.mounts <-
    [ B.at (B.Write (B.Path "/")) "/"; B.at B.Dev "/dev";
      B.at B.Shared_memory "/dev/shm" ];
  if options.mount_proc then begin
    state.mounts <- state.mounts @ [ B.at B.Proc "/proc" ];
    state.proc_self_fd_access <- Fresh
  end
  else state.proc_self_fd_access <- Inherited;
  state
(* create_filesystem_args is create_filesystem_plan at
   MountPlanning::Launch; the plan ordering core is
   Codex_mount_planner.create_filesystem_plan (round 5),
   injected here as [plan]. *)
let create_filesystem_args ~plan = plan Launch
(* create_bwrap_command_args: full write + no globs +
   full network returns the command unchanged. *)
let create_bwrap_command_args host ~command ~full_disk_write
    ~unreadable_globs ~sandbox_policy_cwd ~command_cwd ~options
    ~granted_paths ~ensure_supported_path ~filesystem_args
    ~render_mounts = let full_filesystem = full_disk_write && unreadable_globs = [] in
  if full_filesystem && options.network_mode = Full_access then
    Ok (command, new_bwrap_args ())
  else
    let filesystem =
      if full_filesystem then Ok (create_full_filesystem_args options)
      else
        let wslg_check =
          if not options.mask_wslg_distro then Ok ()
          else
            let executable =
              match command with
              | exe :: _ when String.contains exe '/' ->
                  [ resolve_path_against_base ~home:host.home exe
                      command_cwd ]
              | _ -> []
            in
            let paths =
              granted_paths
              @ [ sandbox_policy_cwd; command_cwd ] @ executable
            in
            let rec go = function
              | [] -> Ok ()
              | p :: rest -> (
                  match ensure_supported_path p with
                  | Ok () -> go rest
                  | Error _ as e -> e)
            in
            go paths
        in
        match wslg_check with
        | Error _ as e -> e
        | Ok () -> filesystem_args ()
    in
    match filesystem with
    | Error _ as e -> e
    | Ok filesystem -> (
        match render_mounts filesystem.mounts with
        | Error _ as e -> e
        | Ok mount_args ->
            let chdir =
              if full_filesystem then None
              else if options.require_command_cwd then
                Some (path_to_string command_cwd)
              else
                match host.canonicalize command_cwd with
                | Ok cwd when cwd <> command_cwd ->
                    Some (path_to_string cwd)
                | _ -> None
            in
            let args =
              [ "--new-session"; "--die-with-parent" ] @ mount_args
              @ [ "--unshare-user"; "--unshare-ipc" ]
              @ (if options.inherit_pid_namespace then []
                 else [ "--unshare-pid" ])
              @ (if should_unshare_network options.network_mode then
                   [ "--unshare-net" ]
                 else [])
              @ (match chdir with
                 | Some cwd -> [ "--chdir"; cwd ]
                 | None -> [])
              @ [ "--cap-drop"; "ALL"; "--" ] @ command
            in
            Ok (args, filesystem))
type probe = { probe_name : string; probe_passed : bool }
let probe name passed = { probe_name = name; probe_passed = passed }
let fixture_host ?(meta = []) ?(links = []) ?(canon = []) ?(dirs = [])
    ?(active = []) () = let lookup table path =
    match List.assoc_opt path table with
    | Some value -> Ok value
    | None ->
        Error (io_error "NotFound" "No such file or directory (os error 2)")
  in
  { empty_host with
    symlink_metadata = lookup meta;
    metadata = (fun path ->
        match lookup meta path with
        | Ok m when m.kind = Symlink -> (
            match List.assoc_opt path canon with
            | Some target -> lookup meta target
            | None -> Ok m)
        | other -> other); canonicalize = lookup canon;
    read_link = (fun path ->
        match List.assoc_opt path links with
        | Some target -> Ok target
        | None ->
            Error
              { (io_error "InvalidInput" "Invalid argument (os error 22)")
                with
                raw = Some 22 });
    exists = (fun path ->
        match List.assoc_opt path meta with
        | Some m -> m.kind <> Symlink || List.mem_assoc path canon
        | None -> false); read_dir = lookup dirs;
    is_symlink = (fun path ->
        match List.assoc_opt path meta with
        | Some m -> m.kind = Symlink
        | None -> false); active_synthetic_target = (fun path -> List.assoc_opt path active) }
let dir_meta ?ino () = metadata_of Directory ?ino ()
let file_meta ?ino ?size () = metadata_of File ?ino ?size ()
let link_meta () = metadata_of Symlink ()
let mount_dests mounts = List.map (fun (m : B.mount) -> m.dest) mounts
let negative_probes =
  [ probe "options-default-and-unshare"
      (bwrap_options_default.mount_proc
       && bwrap_options_default.network_mode = Full_access
       && should_unshare_network Isolated
       && should_unshare_network Proxy_only
       && not (should_unshare_network Prepared_proxy));
    probe "proc-mask-pid-spellings"
      (let host = fixture_host () in
       proc_access_mask host Inherited "/proc/+123/fd" = Hidden
       && proc_access_mask host Inherited "/proc/4294967296/fd" = Inherited
       && proc_access_mask host Inherited "/proc/self/fd/3" = Hidden
       && proc_access_mask host Inherited "/dev/fd" = Hidden
       && proc_access_mask host Inherited "/" = Hidden);
    probe "proc-mask-environ-file-beside-fd"
      (let host =
         fixture_host ~meta:[ ("/proc/self/environ", file_meta ()) ] ()
       in
       proc_access_mask host Inherited "/proc/self/environ" = Inherited
       && proc_access_mask host Inherited "/proc/self" = Hidden
       && proc_access_mask host Inherited "/proc/self/task" = Hidden);
    probe "synthetic-target-matches"
      (let t = synthetic_existing_empty_file "/w/.codex" (file_meta ~ino:7 ()) in
       synthetic_matches t (file_meta ~ino:7 ())
       && not (synthetic_matches t (dir_meta ~ino:7 ()))
       && not (synthetic_matches t (file_meta ~ino:8 ()))
       && synthetic_preserves_pre_existing_path t
       && not
            (synthetic_preserves_pre_existing_path (synthetic_missing "/x")));
    probe "path-ord-component-wise"
      (compare_path "/a/b" "/a-b" < 0
       && sort_dedup_paths [ "/a-b"; "/a/b"; "/a" ]
          = [ "/a"; "/a/b"; "/a-b" ]
       && Mp.sort_dedup [ "/a-b"; "/a/b"; "/a" ] = [ "/a"; "/a/b"; "/a-b" ]
       && B.compare_path "/a/b" "/a-b" < 0);
    probe "path-algebra-rust-components"
      (ancestors "/a/b" = [ "/a/b"; "/a"; "/" ]
       && path_depth "/a/b" = 3
       && starts_with "/a/b" "/a"
       && not (starts_with "/ab" "/a")
       && strip_prefix "/a/b" "/a" = Some "b"
       && strip_prefix "./a" "a" = None
       && file_name "/a/.git" = Some ".git");
    probe "absolutize-and-resolve"
      (absolutize "/a/b/../c" = "/a/c"
       && absolutize "/../a" = "/a"
       && resolve_path_against_base ~home:(Some "/home/u") "../x" "/a/b"
          = "/a/x"
       && resolve_path_against_base ~home:(Some "/home/u") "~/x" "/a"
          = "/home/u/x");
    probe "split-glob-pattern"
      (let host = fixture_host () in
       split_glob_pattern host "../ws/*.txt" "/a/b" = Some ("/a/ws", "*.txt")
       && split_glob_pattern host "/*.txt" "/a" = None
       && split_glob_pattern host "/a/b.txt" "/a" = None
       && split_glob_pattern host "/a/b/*.txt" "/a"
          = Some ("/a/b", "*.txt"));
    probe "glob-match-classes-and-escape"
      (glob_match "/a/[!b]c" "/a/dc"
       && not (glob_match "/a/[!b]c" "/a/bc")
       && glob_match "/a/[^b]c" "/a/^c"
       && glob_match "/a/[]]c" "/a/]c"
       && glob_match "/a/\\*c" "/a/*c"
       && glob_match "/a/**/b" "/a/b"
       && not (glob_match "/a/*/b" "/a/x/y/b")
       && B.glob_match "/a/[^b]c" "/a/^c");
    probe "glob-override-spelling"
      (glob_override_spelling "*.txt " = "/*.txt\\ "
       && glob_override_spelling "*.txt\\ " = "/*.txt\\ "
       && glob_override_spelling "#x" = "/#x");
    probe "expand-globs-files-only"
      (let host =
         fixture_host
           ~meta:
             [ ("/ws", dir_meta ()); ("/ws/a.txt", file_meta ());
               ("/ws/sub.txt", dir_meta ());
               ("/ws/link.txt", link_meta ()) ]
           ~dirs:[ ("/ws", [ "a.txt"; "sub.txt"; "link.txt" ]); ("/ws/sub.txt", []) ]
           ()
       in
       expand_unreadable_globs host ~patterns:[ "/ws/*.txt" ] ~cwd:"/ws"
         ~max_depth:None
       = Ok [ "/ws/a.txt" ]);
    probe "expand-globs-canonical-symlink-target"
      (let host =
         fixture_host
           ~meta:
             [ ("/ws", dir_meta ()); ("/ws/alias", link_meta ());
               ("/ws/alias/secret.txt", file_meta ());
               ("/real", dir_meta ()); ("/real/secret.txt", file_meta ()) ]
           ~dirs:[ ("/ws", [ "alias" ]); ("/ws/alias", [ "secret.txt" ]) ]
           ~canon:
             [ ("/ws/alias", "/real");
               ("/ws/alias/secret.txt", "/real/secret.txt") ]
           ()
       in
       (* The walk does not follow the child symlink, so the
          aliased file is not reached through it; a symlinked
          search root is followed and its matches record the
          canonical target too. *)
       expand_unreadable_globs host ~patterns:[ "/ws/**/*.txt" ] ~cwd:"/ws"
         ~max_depth:None
       = Ok []
       && expand_unreadable_globs host ~patterns:[ "/ws/alias/*.txt" ]
            ~cwd:"/ws" ~max_depth:None
          = Ok [ "/real/secret.txt"; "/ws/alias/secret.txt" ]);
    probe "expand-globs-search-root-error-fatal"
      (let host =
         { (fixture_host ()) with
           metadata = (fun _ ->
               Error (io_error "PermissionDenied" "Permission denied")) }
       in
       match
         expand_unreadable_globs host ~patterns:[ "/ws/*.txt" ] ~cwd:"/ws"
           ~max_depth:None
       with
       | Error msg ->
           String.length msg > 0
           && (let needle = "failed to inspect unreadable glob search root" in
               String.sub msg 0 (String.length needle) = needle)
       | Ok _ -> false);
    probe "expand-globs-max-depth-and-empty"
      (let host =
         fixture_host
           ~meta:
             [ ("/ws", dir_meta ()); ("/ws/a.txt", file_meta ());
               ("/ws/sub", dir_meta ());
               ("/ws/sub/b.txt", file_meta ()) ]
           ~dirs:[ ("/ws", [ "a.txt"; "sub" ]); ("/ws/sub", [ "b.txt" ]) ]
           ()
       in
       expand_unreadable_globs host ~patterns:[ "/ws/**/*.txt" ] ~cwd:"/ws"
         ~max_depth:(Some 1)
       = Ok [ "/ws/a.txt" ]
       && expand_unreadable_globs host ~patterns:[] ~cwd:"/ws"
            ~max_depth:None
          = Ok []
       && expand_unreadable_globs host ~patterns:[ "/ws/*.txt" ] ~cwd:"/ws"
            ~max_depth:(Some 0)
          = Ok []);
    probe "plan-read-only-missing-chain"
      (let host = fixture_host () in
       let parents = ref [] and missing = ref [] in
       let lookup p =
         Ok (if p = "/w" || p = "/" then Some Directory else None)
       in
       plan_read_only_mount host ~root:"/w" ~mount_root:"/w"
         ~path:"/w/a/b/.git" ~lookup
         ~is_path_writable:(fun _ -> true)
         ~parents ~missing_parents:missing
       = Ok "/w/a"
       && !missing = [ "/w/a" ]);
    probe "plan-read-only-missing-chain-production"
      (let parents = ref [] and missing = ref [] in
       let probe =
         { Mp.host_probe with
           Mp.stat_follow = (fun p ->
               if p = "/w" || p = "/" then
                 Some
                   { Mp.kind = Mp.Kind_dir; dev = 1; ino = 1; size = 0; nlink = 1; uid = 1000 }
               else None); Mp.lstat = (fun _ -> None);
           Mp.exists_follow = (fun p -> p = "/w" || p = "/") }
       in
       Mp.plan_read_only_mount probe [] ~root:"/w" ~mount_root:"/w"
         ~path:"/w/a/b/.git"
         ~is_path_writable:(fun _ -> true)
         ~parents ~missing_parents:missing
       = Ok "/w/a"
       && !missing = [ "/w/a" ]);
    probe "validate-mount-source-deepest-denial"
      (validate_mount_source
         ~physical_denials:[ "/a"; "/a/b" ]
         ~source:"/a/b/c" ~access:"read"
         ~allows_reopening:(fun ~source:_ ~denied ~access:_ ->
           denied = "/a")
       |> Result.is_error
       && Mp.validate_mount_source
            ~physical_denials:[ "/a"; "/a/b" ]
            ~source:"/a/b/c" ~access:"read"
            ~allows_reopening:(fun ~source:_ ~denied ~access:_ ->
              denied = "/a")
          |> Result.is_error);
    probe "parent-dir-args-anchor-not-ancestor"
      (let host =
         fixture_host ~meta:[ ("/x/y/z", dir_meta ()) ] ()
       in
       mount_dests
         (append_mount_target_parent_dir_args host [] "/x/y/z" "/elsewhere")
       = [ "/"; "/x"; "/x/y"; "/x/y/z" ]
       && mount_dests
            (append_mount_target_parent_dir_args host [] "/x/y/z" "/x")
          = [ "/x/y"; "/x/y/z" ]);
    probe "check-mask-ancestors"
      (check_mask_ancestors [ "/a/b" ]
         [ B.at (B.Tmpfs (Some 0)) "/a/b/c" ]
       |> Result.is_error
       && check_mask_ancestors [ "/a/b" ]
            [ B.at (B.Tmpfs (Some 0)) "/a/b" ]
          = Ok ()
       && check_mask_ancestors [] [ B.at B.File_mask "/a/b/c" ] = Ok ());
    probe "append-existing-unreadable-modes"
      (let host =
         fixture_host
           ~meta:
             [ ("/deny", dir_meta ()); ("/deny/sub", dir_meta ()) ]
           ()
       in
       let state = new_bwrap_args () in
       append_existing_unreadable_path_args host state "/deny" [] Directory;
       let plain = state.mounts in
       let state2 = new_bwrap_args () in
       append_existing_unreadable_path_args host state2 "/deny"
         [ "/deny/sub" ] Directory;
       (match plain with
        | [ { B.op = B.Tmpfs (Some 0); _ }; { B.op = B.Remount_read_only; _ } ]
          -> true
        | _ -> false)
       && match state2.mounts with
       | [ { B.op = B.Tmpfs (Some 0o111); _ }; { B.op = B.Dir None; dest = "/deny/sub" };
           { B.op = B.Remount_read_only; _ } ] -> true
       | _ -> false);
    probe "mask-denial-missing-shapes"
      (let host =
         fixture_host
           ~meta:[ ("/w", dir_meta ()); ("/w/a", dir_meta ()) ]
           ()
       in
       let sources = new_mount_sources () in
       let state = new_bwrap_args () in
       mask_denial host sources state "/w/a/b/c" [ "/w" ] = Ok ()
       && mount_dests state.mounts = [ "/w/a/b"; "/w/a/b" ]
       && (match state.mounts with
           | [ { B.op = B.Tmpfs (Some 0o555); _ }; _ ] -> true
           | _ -> false)
       && (let state2 = new_bwrap_args () in
           mask_denial host (new_mount_sources ()) state2 "/w/a/secret"
             [ "/w" ]
           = Ok ()
           && (match state2.mounts with
               | [ { B.op = B.Empty_file; dest = "/w/a/secret" } ] -> true
               | _ -> false))
       && (let state3 = new_bwrap_args () in
           mask_denial host (new_mount_sources ()) state3 "/elsewhere/x"
             [ "/w" ]
           = Ok ()
           && state3.mounts = []));
    probe "mask-denial-covered-by-synthetic"
      (let host = fixture_host () in
       let sources = new_mount_sources () in
       let state = new_bwrap_args () in
       let plan = ref [] in
       record sources plan (B.at (B.Tmpfs (Some 0)) "/deny"); state.mounts <- !plan;
       mask_denial host sources state "/deny/child" [ "/deny" ] = Ok ()
       && List.length state.mounts = 1);
    probe "validate-unreadable-writable-symlink"
      (let host =
         fixture_host
           ~meta:[ ("/w", dir_meta ()); ("/w/link", link_meta ()) ]
           ()
       in
       validate_unreadable_root host "/w/link/secret" [ "/w" ]
       |> Result.is_error
       && validate_unreadable_root host "/w/link/secret" [ "/other" ]
          = Ok ());
    probe "append-read-only-missing-metadata"
      (let host =
         fixture_host ~meta:[ ("/w", dir_meta ()) ] ()
       in
       let state = new_bwrap_args () in
       append_read_only_subpath_args host (new_mount_sources ()) state
         "/w/.codex" [ "/w" ] []
       = Ok ()
       && mount_dests state.mounts = [ "/w/.codex"; "/w/.codex" ]
       && (match state.mounts with
           | [ { B.op = B.Tmpfs (Some 0o555); _ }; _ ] -> true
           | _ -> false));
    probe "append-read-only-source-changed"
      (let host =
         fixture_host
           ~meta:[ ("/w/.git", dir_meta ()) ]
           ~canon:[ ("/w/.git", "/elsewhere/.git") ]
           ()
       in
       append_read_only_subpath_args host (new_mount_sources ())
         (new_bwrap_args ()) "/w/.git" [ "/w" ] []
       |> Result.is_error);
    probe "transient-empty-metadata"
      (let host =
         fixture_host
           ~meta:
             [ ("/w/.git", file_meta ~size:0 ()); ("/w/.codex", link_meta ());
               ("/w/.agents", dir_meta ()) ]
           ~dirs:[ ("/w/.agents", []) ]
           ()
       in
       transient_empty_metadata_path host "/w/.git" <> None
       && transient_empty_metadata_path host "/w/.codex" = None
       && transient_empty_metadata_path host "/w/.agents" <> None
       && transient_empty_metadata_path host "/w/other" = None);
    probe "finish-bind-daemon-mask"
      (let host = fixture_host () in
       let state = new_bwrap_args () in
       finish_bind host state ~source:"/tmp" ~mount_root:"/tmp"
         ~daemon_directories:[ "/tmp/codex-daemon-1000" ]
       = Ok ()
       && mount_dests state.mounts
          = [ "/tmp/codex-daemon-1000"; "/tmp/codex-daemon-1000" ]
       && finish_bind host (new_bwrap_args ())
            ~source:"/tmp/codex-daemon-1000/x"
            ~mount_root:"/tmp/codex-daemon-1000/x"
            ~daemon_directories:[ "/tmp/codex-daemon-1000" ]
          |> Result.is_error);
    probe "finish-reads-drops-hidden-group"
      (let sources = new_mount_sources () in
       let plan = ref [] in
       record sources plan (B.at (B.Read (B.Path "/a")) "/a");
       record sources plan (B.at (B.Tmpfs (Some 0)) "/a/daemon");
       record sources plan (B.at (B.Read (B.Path "/")) "/");
       let retained = finish_reads sources !plan [ (0, 2) ] in
       mount_dests retained = [ "/" ]);
    probe "covering-and-read-source"
      (let sources = new_mount_sources () in
       let plan = ref [] in
       record sources plan (B.at (B.Read (B.Path "/host")) "/view");
       record sources plan (B.at (B.Tmpfs (Some 0)) "/view/sub");
       read_source sources !plan "/view/file" = Some "/host/file"
       && read_source sources !plan "/view/sub/file" = None
       && last_covering sources "/view/sub/file" = Some 1);
    probe "read-destination-ptmx-and-loop"
      (let host = fixture_host () in
       let sources = new_mount_sources () in
       read_destination host sources [] "/dev/ptmx" = Ok "/dev/pts/ptmx"
       && (let host2 =
             fixture_host
               ~meta:[ ("/a", link_meta ()) ]
               ~links:[ ("/a", "a") ]
               ()
           in
           let sources2 = new_mount_sources () in
           let plan = ref [] in
           record sources2 plan (B.at (B.Read (B.Path "/")) "/");
           read_destination host2 sources2 !plan "/a" |> Result.is_error));
    probe "file-type-eacces-tmpfs-root"
      (let host =
         { (fixture_host ()) with
           metadata = (fun _ ->
               Error (io_error "PermissionDenied" "Permission denied")) }
       in
       let sources = new_mount_sources () in
       file_type host sources [ B.at (B.Tmpfs None) "/" ] "/secret" = Ok None
       && file_type host sources
            [ B.at (B.Tmpfs None) "/"; B.at (B.Read (B.Path "/s")) "/secret" ]
            "/secret"
          |> Result.is_error);
    probe "mask-empty-adopts-peer"
      (let peer = synthetic_existing_empty_directory "/w/.git" (dir_meta ~ino:9 ()) in
       let host = fixture_host ~active:[ ("/w/.git", peer) ] () in
       let state = new_bwrap_args () in
       mask_empty host (new_mount_sources ()) state
         (synthetic_missing_empty_directory "/w/.git");
       state.synthetic_mount_targets = [ peer ]);
    probe "bind-verify-pin-mismatch"
      (let sources = new_mount_sources () in
       let plan = ref [] in
       record sources plan (B.at (B.Write (B.Fd (Obj.magic 10))) "/w");
       bind sources plan
         ~identity_of:(fun fd -> (1, Obj.magic fd))
         ~named_identity:(fun ~parent:_ ~suffix:_ -> (1, 999))
         (B.at (B.Read (B.Fd (Obj.magic 11))) "/w/.git")
       |> Result.is_error
       && List.length !plan = 1);
    probe "pin-fd-ceiling-and-spelling"
      (let sources = new_mount_sources ~fd_ceiling:10 () in
       pin sources
         ~canonicalize:(fun p -> Ok p)
         ~open_pinned:(fun _ -> Ok (10, (1, 1)))
         ~opened_spelling:(fun _ -> Ok "/w")
         ~openat2_no_symlinks:(fun _ -> Ok (11, (1, 1)))
         "/w"
       |> Result.is_error);
    probe "check-restriction-case"
      (let host = fixture_host () in
       let open_path _ = Ok (Some (dir_meta ~ino:5 ())) in
       check_restriction_case host ~open_path "/Data/x" "/data/x"
       |> Result.is_error
       && check_restriction_case host ~open_path "/alpha/x" "/beta/y"
          = Ok ()
       && check_restriction_case host ~open_path "/a/b" "/a" = Ok ());
    probe "check-cancelled-reuse"
      (check_cancelled Launch = Ok ()
       && check_cancelled (Reuse { cancelled = (fun () -> true) })
          |> Result.is_error
       && check_cancelled (Reuse { cancelled = (fun () -> false) }) = Ok ());
    probe "create-full-filesystem-args"
      (let state = create_full_filesystem_args bwrap_options_default in
       mount_dests state.mounts = [ "/"; "/dev"; "/dev/shm"; "/proc" ]
       && state.proc_self_fd_access = Fresh
       && (let state2 =
             create_full_filesystem_args
               { bwrap_options_default with mount_proc = false }
           in
           state2.proc_self_fd_access = Inherited
           && mount_dests state2.mounts = [ "/"; "/dev"; "/dev/shm" ]));
    probe "create-bwrap-full-with-globs-not-unchanged"
      (let host = fixture_host () in
       let filesystem_args () =
         let state = new_bwrap_args () in
         state.mounts <- [ B.at (B.Write (B.Path "/")) "/" ];
         Ok state
       in
       match
         create_bwrap_command_args host ~command:[ "sh" ]
           ~full_disk_write:true ~unreadable_globs:[ "/w/*.key" ]
           ~sandbox_policy_cwd:"/w" ~command_cwd:"/w"
           ~options:bwrap_options_default ~granted_paths:[]
           ~ensure_supported_path:(fun _ -> Ok ())
           ~filesystem_args
           ~render_mounts:(fun mounts ->
             Ok (List.concat_map (fun m -> [ "--bind"; m.B.dest ]) mounts))
       with
       | Ok (args, _) -> List.mem "--bind" args && List.mem "--" args
       | Error _ -> false);
    probe "create-bwrap-full-unchanged-and-isolated"
      (let host = fixture_host () in
       let render mounts =
         Ok (List.concat_map (fun m -> [ "--mount"; m.B.dest ]) mounts)
       in
       (match
          create_bwrap_command_args host ~command:[ "sh"; "-c"; "true" ]
            ~full_disk_write:true ~unreadable_globs:[]
            ~sandbox_policy_cwd:"/w" ~command_cwd:"/w"
            ~options:bwrap_options_default ~granted_paths:[]
            ~ensure_supported_path:(fun _ -> Ok ())
            ~filesystem_args:(fun () -> Error "must not plan")
            ~render_mounts:render
        with
        | Ok (args, _) -> args = [ "sh"; "-c"; "true" ]
        | Error _ -> false)
       && match
         create_bwrap_command_args host ~command:[ "sh" ]
           ~full_disk_write:true ~unreadable_globs:[]
           ~sandbox_policy_cwd:"/w" ~command_cwd:"/w"
           ~options:{ bwrap_options_default with network_mode = Isolated }
           ~granted_paths:[]
           ~ensure_supported_path:(fun _ -> Ok ())
           ~filesystem_args:(fun () -> Error "must not plan")
           ~render_mounts:render
       with
       | Ok (args, _) ->
           List.mem "--unshare-net" args
           && (match args with
               | "--new-session" :: "--die-with-parent" :: "--mount" :: _ ->
                   true
               | _ -> false)
       | Error _ -> false);
    probe "create-bwrap-chdir-canonical"
      (let host =
         fixture_host ~canon:[ ("/alias", "/real") ] ()
       in
       match
         create_bwrap_command_args host ~command:[ "sh" ]
           ~full_disk_write:false ~unreadable_globs:[]
           ~sandbox_policy_cwd:"/alias" ~command_cwd:"/alias"
           ~options:bwrap_options_default ~granted_paths:[]
           ~ensure_supported_path:(fun _ -> Ok ())
           ~filesystem_args:(fun () -> Ok (new_bwrap_args ()))
           ~render_mounts:(fun _ -> Ok [])
       with
       | Ok (args, _) ->
           let rec has_chdir = function
             | "--chdir" :: "/real" :: _ -> true
             | _ :: rest -> has_chdir rest
             | [] -> false
           in
           has_chdir args
       | Error _ -> false);
    probe "find-first-non-existent-dangling"
      (let host =
         fixture_host
           ~meta:[ ("/w", dir_meta ()); ("/w/link", link_meta ()) ]
           ()
       in
       find_first_non_existent_component host "/w/link/x" = Some "/w/link"
       && first_writable_symlink_component_in_path host "/w/link/x" [ "/w" ]
          = Some "/w/link");
    probe "canonical-target-symlinked"
      (let host =
         fixture_host
           ~meta:[ ("/w", dir_meta ()); ("/w/link", link_meta ()) ]
           ~canon:[ ("/w/link/file", "/real/file") ]
           ()
       in
       canonical_target_if_symlinked_path host "/w/link/file"
       = Some "/real/file"
       && canonical_target_if_symlinked_path host "/w/file" = None) ]
let negative_probes_pass =
  negative_probes <> []
  && List.for_all (fun p -> p.probe_passed) negative_probes
  && not platform_verified
