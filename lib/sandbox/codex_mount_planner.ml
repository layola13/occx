(* Mount planner long tail: symlink / bind-order / missing-path
   synthesis semantics of create_filesystem_plan.

   Upstream (openai/codex 52baeae):
   - codex-rs/linux-sandbox/src/bwrap.rs create_filesystem_plan
     (446-1240), MountSources (pin/finish_reads/last_covering/
     covering/file_type/mask_empty/bind/record/read_source/
     read_destination), verify_pin, check_restriction_case,
     validate_mount_source, finish_bind, expand_globs/
     split_glob_pattern, canonical_target_if_symlinked_path,
     append_mount_target_parent_dir_args, check_mask_ancestors,
     plan_read_only_mount, append_read_only_subpath_args,
     mask_denial, validate_unreadable_root,
     append_existing_unreadable_path_args,
     transient_empty_metadata_path,
     first_writable_symlink_component_in_path,
     find_first_non_existent_component, ProcAccess::mask,
     SyntheticMountTarget.
   - codex-rs/protocol/src/permissions/protected_targets.rs
     resolve_denied_path / protected_link_paths / physical_path /
     missing_prefix (the physical-denial resolution the planner
     consumes), path_access.rs allows_reopening decision shape,
     enforcement.rs resolve_for_linux_mounts result shape.

   Codex_bwrap.filesystem_plan_mounts is the earlier simplified
   planner (sorted writable roots, existence-checked masks). This
   module is the faithful ordering core: every filesystem question
   goes through an injected [probe] so the transcription is pure
   and testable without running bwrap (12h hard rule: no bwrap
   real-run, no debugging). A host probe backed by lstat/stat/
   realpath/readlink is provided ([host_probe]); fd pinning itself
   stays in Codex_mount_projection_policy / Codex_synthetic_registry --
   here a pinned bind is represented by its canonical source path
   plus the identity the probe reports, and [verify_pin_decision]
   carries the dev/ino comparison wording. That is the one
   deliberate representation change: ococ has no mount planner to
   reuse, and duplicating the fd registry here would fork the
   synthetic-mount lifetime rules already transcribed there.

   Errors are upstream wording verbatim, returned as [Error msg]
   (CodexErr::Fatal / io::Error display reduced to its message). *)

module B = Codex_bwrap
module P = Codex_sandbox_policy

(* ---- path algebra (Rust Path components/ancestors/starts_with) ---- *)

(* Components of an absolute path, root excluded: "/a/b" -> [a;b],
   "/" -> []. "." components are dropped (Rust Components
   normalizes them away except a leading "./"); ".." is kept as a
   component because Rust Path keeps ParentDir lexically. *)
let components path =
  String.split_on_char '/' path
  |> List.filter (fun c -> c <> "" && c <> ".")

let path_depth path = 1 + List.length (components path)
(* Rust: Path::components().count() includes RootDir. *)

let join_path root suffix =
  if suffix = "" then root
  else if root = "/" then "/" ^ suffix
  else root ^ "/" ^ suffix

let join_components root comps = List.fold_left join_path root comps

let parent_path path =
  match List.rev (components path) with
  | [] -> None
  | _ :: rest -> Some (join_components "/" (List.rev rest))

let file_name path =
  match List.rev (components path) with [] -> None | name :: _ -> Some name

(* Ancestors including self, deepest first, ending at "/". *)
let ancestors path =
  let comps = components path in
  let rec go n acc =
    if n < 0 then acc
    else
      go (n - 1)
        (join_components "/" (List.filteri (fun i _ -> i < n) comps) :: acc)
  in
  List.rev (go (List.length comps) [])

let starts_with path prefix =
  let pc = components path and qc = components prefix in
  let rec go a b =
    match (a, b) with
    | _, [] -> true
    | x :: xs, y :: ys -> x = y && go xs ys
    | [], _ :: _ -> false
  in
  go pc qc

let strip_prefix path prefix =
  if not (starts_with path prefix) then None
  else
    let pc = components path and qc = components prefix in
    let suffix = List.filteri (fun i _ -> i >= List.length qc) pc in
    Some (String.concat "/" suffix)

let is_within_allowed_write_paths path allowed =
  List.exists (starts_with path) allowed

(* PathBuf Ord is component-wise, not string order:
   /a/b sorts before /a-b. *)
let compare_path a b =
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | [], _ :: _ -> -1
    | _ :: _, [] -> 1
    | x :: xs, y :: ys ->
        let c = String.compare x y in
        if c <> 0 then c else go xs ys
  in
  go (components a) (components b)

let sort_dedup paths =
  let sorted = List.sort compare_path paths in
  let rec go = function
    | a :: (b :: _ as rest) -> if a = b then go rest else a :: go rest
    | l -> l
  in
  go sorted

(* Stable sort by depth (Rust sort_by_key is stable): parents
   before descendants, policy order preserved at equal depth. *)
let sort_by_depth paths =
  List.stable_sort
    (fun a b -> compare (path_depth a) (path_depth b))
    paths

let valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else
        let len, min_cp =
          if c >= 0xC2 && c <= 0xDF then (2, 0x80)
          else if c >= 0xE0 && c <= 0xEF then (3, 0x800)
          else if c >= 0xF0 && c <= 0xF4 then (4, 0x10000)
          else (0, 0)
        in
        if len = 0 || i + len > n then false
        else
          let cp = ref (c land (0x7F lsr len)) in
          let ok = ref true in
          for k = 1 to len - 1 do
            let cc = Char.code s.[i + k] in
            if cc land 0xC0 <> 0x80 then ok := false
            else cp := (!cp lsl 6) lor (cc land 0x3F)
          done;
          !ok && !cp >= min_cp && !cp <= 0x10FFFF
          && not (!cp >= 0xD800 && !cp <= 0xDFFF)
          && go (i + len)
  in
  go 0

(* Rust {:?} for a path: quoted, escapes as in Debug for OsStr on
   Unix (lossy for invalid UTF-8 in practice here). *)
let debug_path path = Printf.sprintf "%S" path

(* ---- probe: every host question the planner asks ---- *)

type file_kind = Kind_file | Kind_dir | Kind_symlink | Kind_other

type stat_info = {
  kind : file_kind;
  dev : int;
  ino : int;
  size : int;
  nlink : int;
  uid : int;
}

type synthetic_kind = Empty_file_kind | Empty_directory_kind

type synthetic_target = {
  target_path : string;
  target_kind : synthetic_kind;
  pre_existing : (int * int) option; (* (dev, ino) *)
}

let synthetic_missing path =
  { target_path = path; target_kind = Empty_file_kind; pre_existing = None }

let synthetic_missing_empty_directory path =
  { target_path = path;
    target_kind = Empty_directory_kind;
    pre_existing = None }

let synthetic_existing_empty_file path (st : stat_info) =
  { target_path = path;
    target_kind = Empty_file_kind;
    pre_existing = Some (st.dev, st.ino) }

let synthetic_existing_empty_directory path (st : stat_info) =
  { target_path = path;
    target_kind = Empty_directory_kind;
    pre_existing = Some (st.dev, st.ino) }

let synthetic_preserves_pre_existing t = t.pre_existing <> None

(* SyntheticMountTarget::matches: identity AND kind must match, so
   cleanup never deletes a real pre-existing file/dir that merely
   sits at the placeholder path. *)
let synthetic_matches t (st : stat_info) =
  t.pre_existing = Some (st.dev, st.ino)
  &&
  match t.target_kind with
  | Empty_file_kind -> st.kind = Kind_file
  | Empty_directory_kind -> st.kind = Kind_dir

type probe = {
  lstat : string -> stat_info option;
  (* symlink_metadata; None on any error *)
  stat_follow : string -> stat_info option;
  (* fs::metadata *)
  canonicalize : string -> string option;
  read_link : string -> string option;
  exists_follow : string -> bool;
  (* Path::exists (follows, false on error) *)
  try_exists : string -> (bool, string) result;
  directory_is_empty : string -> bool;
  active_synthetic_target : string -> synthetic_target option;
  has_legacy_owner : string -> bool;
  (* legacy registry dir -> path -> owned *)
  live_bind_exempt : string -> bool;
  (* mask_denial owner/access/single-mount exemption, host-decided *)
  opened_path : string -> string option;
  (* /proc/self/fd spelling of a pinned source *)
  mount_id : string -> int option;
}

let stat_info_of_unix (st : Unix.stats) =
  { kind =
      (match st.Unix.st_kind with
       | Unix.S_REG -> Kind_file
       | Unix.S_DIR -> Kind_dir
       | Unix.S_LNK -> Kind_symlink
       | _ -> Kind_other);
    dev = st.Unix.st_dev;
    ino = st.Unix.st_ino;
    size = st.Unix.st_size;
    nlink = st.Unix.st_nlink;
    uid = st.Unix.st_uid }

(* Host probe: plain lstat/stat/realpath/readlink. Registry and
   exemption questions default to "none" -- the registry module
   supplies those when the integrator wires a real launch. *)
let host_probe =
  { lstat =
      (fun path ->
        try Some (stat_info_of_unix (Unix.lstat path)) with _ -> None);
    stat_follow =
      (fun path ->
        try Some (stat_info_of_unix (Unix.stat path)) with _ -> None);
    canonicalize =
      (fun path -> try Some (Unix.realpath path) with _ -> None);
    read_link =
      (fun path -> try Some (Unix.readlink path) with _ -> None);
    exists_follow = (fun path -> try ignore (Unix.stat path); true with _ -> false);
    try_exists =
      (fun path ->
        try ignore (Unix.stat path); Ok true
        with
        | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
        | Unix.Unix_error (Unix.ENOTDIR, _, _) -> Ok false
        | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e));
    directory_is_empty =
      (fun path ->
        try
          let dh = Unix.opendir path in
          let rec go () =
            match Unix.readdir dh with
            | "." | ".." -> go ()
            | _ -> false
            | exception End_of_file -> true
          in
          let empty = go () in
          Unix.closedir dh;
          empty
        with _ -> false);
    active_synthetic_target = (fun _ -> None);
    has_legacy_owner = (fun _ -> false);
    live_bind_exempt = (fun _ -> false);
    opened_path = (fun path -> Some path);
    mount_id = (fun _ -> None) }

(* ---- ProcAccess (bwrap.rs) ---- *)

type proc_access = Proc_fresh | Proc_inherited | Proc_hidden

(* ProcAccess::mask: a mask at/above /proc, anywhere under /dev/fd,
   or covering /proc/{self,thread-self,<pid>}/fd... hides the
   descriptor view. A regular file directly beside fd (environ)
   cannot cover it; aliases/unknown targets stay conservative. *)
let proc_access_mask probe access path =
  let process_subpath =
    match strip_prefix path "/proc" with
    | None -> None
    | Some "" -> None
    | Some rel -> (
        match String.split_on_char '/' rel with
        | name :: rest
          when name = "self" || name = "thread-self"
               || (let digits =
                     if String.length name > 0 && name.[0] = '+' then
                       String.sub name 1 (String.length name - 1)
                     else name
                   in
                   digits <> ""
                   && String.for_all
                        (fun c -> c >= '0' && c <= '9')
                        digits
                   && (try int_of_string digits <= 4294967295
                       with _ -> false)) ->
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
        (match probe.lstat path with
         | Some st -> st.kind <> Kind_file
         | None -> true)
  in
  if hides then Proc_hidden else access

(* ---- small planner helpers ---- *)

(* canonical_target_if_symlinked_path: fully resolved target only
   when some component is a symlink and it differs from the path. *)
let canonical_target_if_symlinked_path probe path =
  let rec walk prefix comps =
    match comps with
    | [] -> None
    | ".." :: rest -> walk (Option.value (parent_path prefix) ~default:"/") rest
    | name :: rest -> (
        let current = join_path prefix name in
        match probe.lstat current with
        | None -> None
        | Some st ->
            if st.kind = Kind_symlink then
              match probe.canonicalize path with
              | Some target when target <> path -> Some target
              | _ -> None
            else walk current rest)
  in
  walk "/" (components path)

(* first_writable_symlink_component_in_path: first symlink component
   living under a writable root. Such a symlink is mutable from
   inside, so any mask based on its current target races. Walk
   stops at the first component that cannot be lstat'ed. *)
let first_writable_symlink_component probe target allowed_write_paths =
  let rec walk prefix comps =
    match comps with
    | [] -> None
    | ".." :: rest -> walk (Option.value (parent_path prefix) ~default:"/") rest
    | name :: rest -> (
        let current = join_path prefix name in
        match probe.lstat current with
        | None -> None
        | Some st ->
            if
              st.kind = Kind_symlink
              && is_within_allowed_write_paths current allowed_write_paths
            then Some current
            else walk current rest)
  in
  walk "/" (components target)

(* find_first_non_existent_component: Path::exists follows links,
   so a dangling symlink counts as missing. *)
let find_first_non_existent_component probe target =
  let rec walk prefix comps =
    match comps with
    | [] -> None
    | ".." :: rest -> walk (Option.value (parent_path prefix) ~default:"/") rest
    | name :: rest ->
        let current = join_path prefix name in
        if not (probe.exists_follow current) then Some current
        else walk current rest
  in
  walk "/" (components target)

(* append_mount_target_parent_dir_args: --dir for every ancestor of
   the target (or its parent, for a file target) strictly below
   [anchor], shallowest first, so bwrap can create mount points
   inside a masked tmpfs before it is sealed. *)
let mount_target_parent_dir_mounts probe mount_target anchor =
  let is_dir =
    match probe.stat_follow mount_target with
    | Some st -> st.kind = Kind_dir
    | None -> false
  in
  let dir =
    if is_dir then Some mount_target else parent_path mount_target
  in
  match dir with
  | None -> []
  | Some dir ->
      (* take_while (!= anchor): an anchor that is not an
         ancestor emits every ancestor up to the root. *)
      let rec take acc = function
        | [] -> acc
        | p :: _ when p = anchor -> acc
        | p :: rest -> take (p :: acc) rest
      in
      take [] (ancestors dir)
      |> List.map (fun p -> B.at (B.Dir None) p)

(* check_mask_ancestors: a missing parent needs a mask at or above
   it; a deeper mask means the directory reappeared after its bind
   was skipped and is movable -- fatal. *)
let check_mask_ancestors missing_parents masks =
  if missing_parents = [] then Ok ()
  else
    let rec go = function
      | [] -> Ok ()
      | (m : B.mount) :: rest -> (
          match m.op with
          | B.File_mask | B.Empty_file | B.Tmpfs _ -> (
              match
                ancestors m.dest
                |> List.tl
                |> List.find_opt (fun p -> List.mem p missing_parents)
              with
              | Some dir ->
                  Error
                    (Printf.sprintf "mount ancestor changed: %s"
                       (debug_path dir))
              | None -> go rest)
          | _ -> go rest)
    in
    go masks

type empty_metadata = Empty_file_meta of stat_info | Empty_dir_meta of stat_info

(* transient_empty_metadata_path: a protected metadata name that is
   currently an empty file or empty directory (symlink_metadata:
   a symlink to an empty file does NOT qualify). *)
let transient_empty_metadata_path probe path =
  match file_name path with
  | Some name when P.is_protected_metadata_name name -> (
      match probe.lstat path with
      | Some st when st.kind = Kind_file && st.size = 0 ->
          Some (Empty_file_meta st)
      | Some st when st.kind = Kind_dir && probe.directory_is_empty path ->
          Some (Empty_dir_meta st)
      | _ -> None)
  | _ -> None

let validate_unreadable_root probe unreadable_root allowed_write_paths =
  match
    first_writable_symlink_component probe unreadable_root
      allowed_write_paths
  with
  | Some symlink ->
      Error
        (Printf.sprintf
           "cannot enforce sandbox deny-read path %s because it crosses \
            writable symlink %s"
           unreadable_root symlink)
  | None -> Ok ()

(* verify_pin decision: pinned (dev,ino) vs named entry without
   following a replacement leaf symlink. *)
let verify_pin_decision ~label ~pinned ~named =
  if pinned = named then Ok ()
  else Error (Printf.sprintf "mount source changed: %s" (debug_path label))

(* check_restriction_case: if grant/restriction already nest, or
   some component pair is plain-ASCII and differs ignoring case,
   no ambiguity. Otherwise the kernel must compare the common
   depth prefixes; identical identity there is fatal unless the
   hard-link exception applies (ordinary file, nlink>1, different
   opened spellings, same mount id). *)
let check_restriction_case probe grant restriction =
  if starts_with grant restriction || starts_with restriction grant then
    Ok ()
  else
    let gc = components grant and rc = components restriction in
    let rec ascii_differs a b =
      match (a, b) with
      | x :: xs, y :: ys ->
          let ascii s =
            String.for_all (fun c -> Char.code c < 0x80) s
          in
          if
            ascii x && ascii y
            && String.lowercase_ascii x <> String.lowercase_ascii y
          then true
          else ascii_differs xs ys
      | _ -> false
    in
    if ascii_differs gc rc then Ok ()
    else
      let depth = min (List.length gc) (List.length rc) in
      let prefix comps =
        join_components "/" (List.filteri (fun i _ -> i < depth) comps)
      in
      let a = prefix gc and b = prefix rc in
      match (probe.lstat a, probe.lstat b) with
      | Some left, Some right ->
          if (left.dev, left.ino) <> (right.dev, right.ino) then Ok ()
          else if
            String.lowercase_ascii a <> String.lowercase_ascii b
            && left.kind = Kind_file && left.nlink > 1
            && probe.opened_path a <> probe.opened_path b
            && probe.mount_id a <> None
            && probe.mount_id a = probe.mount_id b
          then Ok ()
          else
            Error
              (Printf.sprintf
                 "sandbox restriction uses ambiguous path casing: %s"
                 (debug_path restriction))
      | _ -> Ok ()

(* ---- MountSources lookups over an emitted mount list ---- *)

(* mounts index: dest -> last index recorded (record overwrites). *)
let mount_index mounts =
  List.fold_left
    (fun acc (i, (m : B.mount)) ->
      (m.dest, i) :: List.remove_assoc m.dest acc)
    []
    (List.mapi (fun i m -> (i, m)) mounts)

(* last_covering: the last covering mount wins, including when a
   later parent hides a child. *)
let last_covering mounts path =
  let index = mount_index mounts in
  ancestors path
  |> List.filter_map (fun p -> List.assoc_opt p index)
  |> List.fold_left (fun acc i -> max acc i) (-1)
  |> fun best -> if best < 0 then None else Some best

let covering_mount mounts path =
  match last_covering mounts path with
  | None -> None
  | Some i -> Some (List.nth mounts i)

(* finish_reads: drop bootstrap read groups whose head is no longer
   the last covering mount at its destination (a later parent
   hides the whole group; a legacy verifier could never
   authenticate it in the final view). Groups are (start, len). *)
let finish_reads mounts groups =
  let rec go i ms acc =
    match ms with
    | [] -> List.rev acc
    | m :: rest -> (
        match List.find_opt (fun (start, _) -> start = i) groups with
        | Some (_, len) when last_covering mounts m.B.dest <> Some i ->
            let rec drop n l =
              if n <= 0 then l
              else match l with [] -> [] | _ :: t -> drop (n - 1) t
            in
            go (i + len) (drop (len - 1) rest) acc
        | _ -> go (i + 1) rest (m :: acc))
  in
  go 0 mounts []

let read_source mounts path =
  match covering_mount mounts path with
  | Some { B.op = B.Read (B.Path source); dest } -> (
      match strip_prefix path dest with
      | Some "" -> Some source
      | Some suffix -> Some (join_path source suffix)
      | None -> None)
  | Some { B.op = B.Read (B.Fd fd); dest } -> (
      let source = Printf.sprintf "/proc/self/fd/%d" (Obj.magic fd) in
      match strip_prefix path dest with
      | Some "" -> Some source
      | Some suffix -> Some (join_path source suffix)
      | None -> None)
  | _ -> None

(* read_destination: resolve inherited links against mounts already
   installed; at most 41 link expansions (0..=40) then ELOOP.
   /dev/ptmx is the relative symlink --dev creates in every
   bootstrap view. A component that is itself a mount dest is not
   link-resolved. *)
let read_destination probe mounts path =
  let rec links fuel dest pending =
    if fuel < 0 then Error "Too many levels of symbolic links (os error 40)"
    else
      let rec walk dest comps =
        match comps with
        | [] -> Ok dest
        | ".." :: rest ->
            walk (Option.value (parent_path dest) ~default:"/") rest
        | name :: rest -> (
            let dest' = join_path dest name in
            let is_mount_dest =
              match covering_mount mounts dest' with
              | Some m -> m.B.dest = dest'
              | None -> false
            in
            if is_mount_dest then walk dest' rest
            else
              let link =
                match read_source mounts dest' with
                | Some source -> probe.read_link source
                | None ->
                    if dest' = "/dev/ptmx" then Some "pts/ptmx" else None
              in
              match link with
              | Some target ->
                  let pending' =
                    if P.is_absolute target then
                      join_components target rest
                    else join_components (join_path dest target) rest
                  in
                  links (fuel - 1) "/" pending'
              | None -> walk dest' rest)
      in
      walk dest (components pending)
  in
  links 40 "/" path

(* file_type through the plan: covering fd/path bind suffix lookup,
   else host stat of the read source. NOENT/NOTDIR -> None;
   EACCES outside every bind of a tmpfs-root plan -> None. The
   probe collapses errors to None, so the EACCES arm is the
   [inaccessible] callback's job in a host binding. *)
let plan_file_type probe mounts path =
  let lookup_path =
    match covering_mount mounts path with
    | Some { B.op = B.Read (B.Path source) | B.Write (B.Path source); dest } -> (
        match strip_prefix path dest with
        | Some "" -> source
        | Some suffix -> join_path source suffix
        | None -> path)
    | _ -> Option.value (read_source mounts path) ~default:path
  in
  match probe.stat_follow lookup_path with
  | Some st -> Some st.kind
  | None -> None

(* ---- mask synthesis ---- *)

type plan_state = {
  mutable mounts : B.mount list;
  mutable proc_access : proc_access;
  mutable synthetic_targets : synthetic_target list;
}

let new_plan_state proc_access =
  { mounts = []; proc_access; synthetic_targets = [] }

let emit state mount = state.mounts <- state.mounts @ [ mount ]

(* MountSources::mask_empty: adopt a peer's shared target when this
   placeholder does not preserve a pre-existing path; EmptyFile ->
   EmptyFile mount, EmptyDirectory -> Tmpfs 0o555 + remount-ro.
   Either way the target is registered for cleanup/lifetime. *)
let mask_empty probe state target =
  let target =
    if
      (not (synthetic_preserves_pre_existing target))
      && probe.active_synthetic_target target.target_path <> None
    then Option.get (probe.active_synthetic_target target.target_path)
    else target
  in
  state.proc_access <-
    proc_access_mask probe state.proc_access target.target_path;
  (match target.target_kind with
   | Empty_file_kind -> emit state (B.at B.Empty_file target.target_path)
   | Empty_directory_kind ->
       emit state (B.at (B.Tmpfs (Some 0o555)) target.target_path);
       emit state (B.at B.Remount_read_only target.target_path));
  state.synthetic_targets <- state.synthetic_targets @ [ target ]

(* append_existing_unreadable_path_args: directory -> Tmpfs mode 0,
   or 0o111 (execute-only) when a writable descendant must stay
   traversable; parent --dir mounts for those descendants are
   recreated inside the tmpfs BEFORE the remount-ro seal. File (or
   other) -> FileMask. *)
let append_existing_unreadable probe state unreadable_root
    allowed_write_paths kind =
  state.proc_access <-
    proc_access_mask probe state.proc_access unreadable_root;
  if kind = Kind_dir then begin
    let writable_descendants =
      allowed_write_paths
      |> List.filter
           (fun p -> p <> unreadable_root && starts_with p unreadable_root)
      |> sort_by_depth
    in
    let mode = if writable_descendants = [] then 0 else 0o111 in
    emit state (B.at (B.Tmpfs (Some mode)) unreadable_root);
    List.iter
      (fun descendant ->
        List.iter (emit state)
          (mount_target_parent_dir_mounts probe descendant unreadable_root))
      writable_descendants;
    emit state (B.at B.Remount_read_only unreadable_root)
  end
  else emit state (B.at B.File_mask unreadable_root)

(* mask_denial: validate, then
   - already covered by a synthetic EmptyFile/Tmpfs ancestor: done
     (only synthetic mounts hide future children; a live ro bind
     can still gain host children, so it does not cover);
   - missing: walk to the first missing component; a peer's
     EmptyFile reservation on the parent is adopted; inside a
     writable root synthesize EmptyFile when the missing component
     IS the denied root, EmptyDirectory when it is an ancestor
     (a file there would break concurrent setup with ENOTDIR);
     outside writable roots nothing is synthesized;
   - existing: append_existing_unreadable_path_args. *)
let mask_denial probe state unreadable_root allowed_write_paths =
  match validate_unreadable_root probe unreadable_root allowed_write_paths with
  | Error _ as e -> e
  | Ok () -> (
      let covering = covering_mount state.mounts unreadable_root in
      let covered_by_synthetic =
        match covering with
        | Some m when m.B.dest <> unreadable_root -> (
            match m.op with B.Empty_file | B.Tmpfs _ -> true | _ -> false)
        | _ -> false
      in
      if covered_by_synthetic then Ok ()
      else
        match plan_file_type probe state.mounts unreadable_root with
        | Some kind ->
            append_existing_unreadable probe state unreadable_root
              allowed_write_paths kind;
            Ok ()
        | None ->
            let rec first_missing missing =
              match parent_path missing with
              | None -> `Missing missing
              | Some parent -> (
                  match plan_file_type probe state.mounts parent with
                  | Some _ -> (
                      match probe.active_synthetic_target parent with
                      | Some target
                        when target.target_kind = Empty_file_kind ->
                          `Adopt target
                      | _ -> `Missing missing)
                  | None -> first_missing parent)
            in
            (match first_missing unreadable_root with
             | `Adopt target ->
                 mask_empty probe state target;
                 Ok ()
             | `Missing missing ->
                 if
                   is_within_allowed_write_paths missing
                     allowed_write_paths
                 then
                   if not (valid_utf8 missing) then
                     Error "missing deny mount path must be valid UTF-8"
                   else if probe.live_bind_exempt missing then
                     (* Owner/access/single-mount exemption: this live
                        bind can still expose later host creations, so
                        no placeholder is synthesized. *)
                     Ok ()
                   else begin
                     let target =
                       if missing = unreadable_root then
                         synthetic_missing missing
                       else synthetic_missing_empty_directory missing
                     in
                     mask_empty probe state target;
                     Ok ()
                   end
                 else Ok ()))

(* plan_read_only_mount: project the logical carveout onto the
   physical mount root, find the first missing entry in the tree
   bwrap will mount (lookup through the plan, not host names),
   collect writable ancestor dirs that must be pinned, and return
   the mask target: the carveout itself, or its first missing
   ancestor (recorded in missing_parents). A non-directory ancestor
   is ENOTDIR unless a peer already reserved it synthetically. *)
let plan_read_only_mount probe mounts ~root ~mount_root ~path
    ~is_path_writable ~parents ~missing_parents =
  let target =
    match strip_prefix path root with
    | Some "" -> mount_root
    | Some suffix -> join_path mount_root suffix
    | None -> path
  in
  let suffix =
    Option.value (strip_prefix target mount_root) ~default:target
  in
  if not (valid_utf8 suffix) then
    Error "sandbox read-only mount path must be valid UTF-8"
  else
    (* Upstream overwrites [mask] at each missing ancestor
       while climbing, so a missing chain masks its first
       (shallowest) missing component. *)
    let rec find_mask mask = function
      | [] -> Ok mask
      | p :: rest -> (
          match plan_file_type probe mounts p with
          | None -> find_mask p rest
          | Some kind ->
              if p <> target && kind <> Kind_dir then
                if probe.active_synthetic_target p = None then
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
                  parents := sort_dedup (dir :: !parents)
            | _ -> ())
          (List.tl (ancestors mask));
        if mask = target then Ok target
        else begin
          missing_parents := mask :: !missing_parents;
          Ok mask
        end

(* finish_bind: record proc-fd visibility and mask daemon socket
   directories exposed by the bind, before policy deny masks can
   hide their parents. A source at/under a daemon directory is
   fatal; a daemon directory under the source gets Tmpfs 0 +
   remount-ro at the destination spelling (UTF-8 required: a lossy
   conversion could mask a different path). *)
let finish_bind probe state ~source ~mount_root ~daemon_directories =
  if mount_root = "/" || mount_root = "/proc" then
    state.proc_access <- Proc_inherited
  else begin
    state.proc_access <-
      proc_access_mask probe state.proc_access mount_root;
    state.proc_access <-
      proc_access_mask probe state.proc_access source
  end;
  let rec go = function
    | [] -> Ok ()
    | daemon :: rest ->
        if starts_with source daemon then
          Error "app-server socket directory cannot be a sandbox mount root"
        else
          (match strip_prefix daemon source with
           | None -> go rest
           | Some suffix ->
               let destination =
                 if suffix = "" then mount_root
                 else join_path mount_root suffix
               in
               state.proc_access <-
                 proc_access_mask probe state.proc_access destination;
               if not (valid_utf8 destination) then
                 Error "app-server socket mask path must be valid UTF-8"
               else begin
                 emit state (B.at (B.Tmpfs (Some 0)) destination);
                 emit state (B.at B.Remount_read_only destination);
                 go rest
               end)
  in
  go daemon_directories

(* validate_mount_source: non-UTF-8 source overlapping a physical
   denial in either direction is fatal; a source beneath a denied
   ancestor needs an independently granted, more specific rule
   (allows_reopening callback, path_access.rs). *)
let validate_mount_source ~physical_denials ~source ~access
    ~allows_reopening =
  if
    (not (valid_utf8 source))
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
      (* source.ancestors().find: the deepest denied ancestor. *)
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

(* allows_reopening decision (path_access.rs): target must be under
   the denied path, the matching rule must be strictly deeper than
   the denial, then Read needs can_read, Write needs no metadata
   denial and can_write, Deny never reopens. Entries are
   (root, access); matching is deepest-covering, and at equal
   depth upstream max() over (depth, access) with the derived Ord
   Read < Write < Deny picks the most restrictive. *)
type access_mode = Access_deny | Access_read | Access_write

let access_rank = function
  | Access_read -> 0
  | Access_write -> 1
  | Access_deny -> 2

let matching_rule entries path =
  entries
  |> List.filter_map (fun (root, access) ->
         if starts_with path root then
           Some (path_depth root, access)
         else None)
  |> List.fold_left
       (fun acc (depth, access) ->
         match acc with
         | None -> Some (depth, access)
         | Some (d, a) ->
             if
               depth > d
               || (depth = d && access_rank access > access_rank a)
             then Some (depth, access)
             else acc)
       None

let resolve_access entries path =
  match matching_rule entries path with
  | Some (_, access) -> access
  | None -> Access_deny

let metadata_write_denial entries path =
  let writable =
    List.filter_map
      (fun (root, access) ->
        if access = Access_write then Some root else None)
      entries
  in
  let protected =
    List.concat_map
      (fun root ->
        List.map (join_path root) P.protected_metadata_path_names)
      writable
  in
  match List.find_opt (starts_with path) protected with
  | None -> None
  | Some prot ->
      if
        List.exists
          (fun root -> starts_with path root && starts_with root prot)
          writable
      then None
      else file_name prot

let allows_reopening entries ~target ~denied ~requested =
  if not (starts_with target denied) then false
  else
    match matching_rule entries target with
    | Some (depth, _) when depth > path_depth denied -> (
        match requested with
        | Access_read -> resolve_access entries target <> Access_deny
        | Access_write ->
            metadata_write_denial entries target = None
            && resolve_access entries target = Access_write
        | Access_deny -> false)
    | _ -> false

(* append_read_only_subpath_args: transient empty metadata ->
   synthetic mask; missing -> mask first missing component when
   inside writable paths (metadata name -> empty directory, else
   empty file), unless a covering bind already sits at/below the
   missing component (source moved, fatal); existing inside
   writable paths -> pin + ro-bind, and a canonical spelling that
   moved is fatal. Existing empty non-symlink files are also
   registered as synthetic targets for concurrent cleanup. *)
let append_read_only_subpath probe state subpath allowed_write_paths
    daemon_directories =
  match transient_empty_metadata_path probe subpath with
  | Some meta
    when is_within_allowed_write_paths subpath allowed_write_paths ->
      let target =
        match meta with
        | Empty_file_meta st -> synthetic_existing_empty_file subpath st
        | Empty_dir_meta st ->
            synthetic_existing_empty_directory subpath st
      in
      mask_empty probe state target;
      Ok ()
  | _ -> (
      match probe.stat_follow subpath with
      | None -> (
          match find_first_non_existent_component probe subpath with
          | Some missing ->
              let moved =
                match covering_mount state.mounts subpath with
                | Some m -> starts_with m.B.dest missing
                | None -> false
              in
              if moved then
                Error
                  (Printf.sprintf "read-only mount source moved: %s"
                     (debug_path subpath))
              else begin
                if
                  is_within_allowed_write_paths missing
                    allowed_write_paths
                then begin
                  let target =
                    match file_name missing with
                    | Some name when P.is_protected_metadata_name name ->
                        synthetic_missing_empty_directory missing
                    | _ -> synthetic_missing missing
                  in
                  mask_empty probe state target
                end;
                Ok ()
              end
          | None ->
              (* Placeholder appeared during the walk; upstream
                 re-stats and propagates the error if it vanished
                 again. *)
              Error
                (Printf.sprintf
                   "failed to stat read-only mount source %s" subpath))
      | Some metadata ->
          if is_within_allowed_write_paths subpath allowed_write_paths
          then begin
            if
              metadata.kind = Kind_file && metadata.size = 0
              && (match probe.lstat subpath with
                  | Some st -> st.kind <> Kind_symlink
                  | None -> false)
            then
              state.synthetic_targets <-
                state.synthetic_targets
                @ [ synthetic_existing_empty_file subpath metadata ];
            match probe.canonicalize subpath with
            | Some physical when physical <> subpath ->
                Error
                  (Printf.sprintf "read-only mount source changed: %s"
                     (debug_path subpath))
            | _ ->
                emit state (B.at (B.Read (B.Path subpath)) subpath);
                finish_bind probe state ~source:subpath
                  ~mount_root:subpath ~daemon_directories
          end
          else Ok ())

(* ---- protected_targets.rs: resolve_denied_path ---- *)

type protection = Protect_subtree | Protect_entry

(* protected_link_paths: walk a denied (or metadata-link) path
   component by component. Each symlink in the chain is recorded
   as an Entry to protect from retargeting, resolution restarts
   at its target with the remaining suffix pending; re-entering a
   link being resolved is a cycle (no destination); more than 40
   links is fatal. A missing component keeps the resolved prefix
   plus the entire literal suffix (siblings stay readable); parent
   traversal below an unresolved suffix is fatal. A trailing slash
   or "/." requires a directory, demoting a file terminal to
   Entry. Directories traversed by ".." are Entry-protected. *)
let protected_link_paths probe target metadata_link =
  let literal_denial = metadata_link = None in
  let unresolved_suffix = ref [] in
  let active = ref [] in
  (* (link, pending suffix components) *)
  let paths = ref [] in
  let traversed_parents = ref [] in
  (match metadata_link with
   | Some link ->
       active := [ (link, []) ];
       paths := [ (link, Protect_subtree) ]
   | None -> ());
  let terminal = ref Protect_subtree in
  let destination = ref None in
  let error = ref None in
  let current_target = ref target in
  let path = ref "/" in
  let finished = ref false in
  while not !finished && !error = None do
    let spelling = !current_target in
    let requires_directory =
      (String.length spelling > 0
       && spelling.[String.length spelling - 1] = '/')
      || (String.length spelling >= 2
          && String.sub spelling (String.length spelling - 2) 2 = "/.")
    in
    let comps = components spelling in
    let rec walk comps =
      match comps with
      | [] ->
          (* Finish this link's target, then enclosing suffixes. *)
          (match !active with
           | [] ->
               destination := Some !path;
               finished := true
           | (_, remaining) :: rest ->
               active := rest;
               if remaining = [] then begin
                 if !active = [] then begin
                   destination := Some !path;
                   finished := true
                 end
                 else walk []
               end
               else begin
                 (* Remaining suffix is relative to resolved dir. *)
                 current_target := join_components !path remaining;
                 path := "/"
               end)
      | ".." :: rest ->
          (match probe.canonicalize !path with
           | Some dir -> traversed_parents := dir :: !traversed_parents
           | None -> ());
          path := Option.value (parent_path !path) ~default:"/";
          walk rest
      | name :: rest -> (
          path := join_path !path name;
          match probe.lstat !path with
          | Some st when st.kind = Kind_symlink -> (
              match probe.read_link !path with
              | None ->
                  error := Some "failed to read protected symlink"
              | Some next ->
                  let parent =
                    Option.value (parent_path !path) ~default:"/"
                  in
                  let directory =
                    Option.value (probe.canonicalize parent)
                      ~default:parent
                  in
                  let link = join_path directory name in
                  if List.exists (fun (l, _) -> l = link) !active then begin
                    destination := None;
                    finished := true
                  end
                  else if List.length !paths = 40 then
                    error :=
                      Some
                        (Printf.sprintf
                           "too many links in protected path %s" link)
                  else begin
                    let tail =
                      if requires_directory then rest @ [ "." ] else rest
                    in
                    active := (link, tail) :: !active;
                    paths := !paths @ [ (link, Protect_entry) ];
                    current_target :=
                      if P.is_absolute next then next
                      else join_path directory next;
                    path := "/"
                  end)
          | Some st when st.kind = Kind_dir -> walk rest
          | Some _ ->
              if
                requires_directory || rest <> []
                || List.exists (fun (_, tail) -> tail <> []) !active
              then terminal := Protect_entry;
              finish_literal rest
          | None -> finish_literal rest)
    and finish_literal rest =
      if literal_denial then begin
        let suffixes =
          rest :: List.map snd (List.rev !active)
        in
        if
          List.exists (List.mem "..") suffixes
        then
          error :=
            Some
              "cannot resolve parent traversal below an unresolved \
               deny-read target"
        else
          unresolved_suffix :=
            !unresolved_suffix @ List.concat suffixes
      end;
      destination := Some !path;
      finished := true
    in
    walk comps
  done;
  match !error with
  | Some e -> Error e
  | None ->
      let paths = ref !paths in
      (match !destination with
       | Some dest ->
           let physical =
             match probe.canonicalize dest with
             | Some p -> p
             | None ->
                 (* physical_path: canonicalize longest existing
                    ancestor, keep the missing suffix. *)
                 let rec go ancestor =
                   match probe.canonicalize ancestor with
                   | Some base -> (
                       match strip_prefix dest ancestor with
                       | Some "" -> base
                       | Some suffix -> join_path base suffix
                       | None -> dest)
                   | None -> (
                       match parent_path ancestor with
                       | Some parent -> go parent
                       | None -> dest)
                 in
                 go dest
           in
           if literal_denial then begin
             if !terminal = Protect_entry then
               paths := !paths @ [ (physical, Protect_entry) ];
             let denied =
               join_components physical !unresolved_suffix
             in
             paths := !paths @ [ (denied, Protect_subtree) ]
           end
           else paths := !paths @ [ (physical, !terminal) ]
       | None -> ());
      List.iter
        (fun dir ->
          if
            not
              (List.exists
                 (fun (p, _) -> starts_with p dir)
                 !paths)
          then paths := !paths @ [ (dir, Protect_entry) ])
        !traversed_parents;
      Ok !paths

(* resolve_denied_path: the Subtree destination, or cyclic fatal. *)
let resolve_denied_path probe path =
  match protected_link_paths probe path None with
  | Error _ as e -> e
  | Ok paths -> (
      match
        List.find_map
          (fun (p, protection) ->
            if protection = Protect_subtree then Some p else None)
          paths
      with
      | Some p -> Ok p
      | None -> Error (Printf.sprintf "cyclic denied path %s" path))

(* physical_path: existing-prefix canonicalization for comparison
   only; a missing writable root keeps its literal suffix. *)
let physical_path probe path =
  let rec go ancestor =
    match probe.canonicalize ancestor with
    | Some base -> (
        match strip_prefix path ancestor with
        | Some "" -> Some base
        | Some suffix -> Some (join_path base suffix)
        | None -> None)
    | None -> (
        match parent_path ancestor with
        | Some parent -> go parent
        | None -> None)
  in
  go path

(* ---- glob expansion edges (expand_globs / split_glob_pattern) ---- *)

(* split_glob_pattern: resolve relative to cwd, split at the first
   glob metacharacter; the static prefix's directory is the search
   root. Root-level scans (prefix "" or "/") are refused. *)
let split_glob_pattern pattern cwd =
  let absolute =
    (* AbsolutePathBuf::resolve_path_against_base absolutizes
       lexically: "." drops, ".." pops (capped at the root). *)
    let joined =
      if P.is_absolute pattern then pattern else join_path cwd pattern
    in
    let rec norm acc = function
      | [] -> List.rev acc
      | ".." :: rest -> (
          match acc with
          | _ :: tail -> norm tail rest
          | [] -> norm [] rest)
      | name :: rest -> norm (name :: acc) rest
    in
    join_components "/" (norm [] (components joined))
  in
  let n = String.length absolute in
  let rec find i =
    if i >= n then None
    else if String.contains "*?[]" absolute.[i] then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some idx ->
      let static_prefix = String.sub absolute 0 idx in
      if static_prefix = "" || static_prefix = "/" then None
      else
        let search_root_end =
          if
            String.length static_prefix > 0
            && static_prefix.[String.length static_prefix - 1] = '/'
          then String.length static_prefix - 1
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
        if glob = "" then None else Some (search_root, glob)

(* expand_globs result assembly: both the logical match and any
   canonical symlink target are recorded; exceeding 8192 expanded
   paths is fatal naming the search root. Empty patterns or
   max_depth 0 expand to nothing; an un-splittable pattern is
   fatal with the non-root-prefix wording. [matches] is the
   walker's per-root file list (regular files only, child symlinks
   skipped, hidden/ignored included -- walker policy). *)
let expand_globs_result probe ~patterns ~cwd ~max_depth ~matches =
  if patterns = [] || max_depth = Some 0 then Ok []
  else
    let rec check_patterns = function
      | [] -> Ok ()
      | pattern :: rest -> (
          match split_glob_pattern pattern cwd with
          | None ->
              Error
                (Printf.sprintf
                   "unreadable glob `%s` cannot be safely expanded; use \
                    a pattern with a non-root directory prefix"
                   pattern)
          | Some (search_root, _) -> (
              match probe.stat_follow search_root with
              | Some st when st.kind = Kind_dir -> check_patterns rest
              | Some _ -> check_patterns rest
              | None -> check_patterns rest))
    in
    match check_patterns patterns with
    | Error _ as e -> e
    | Ok () ->
        let expanded = ref [] in
        let error = ref None in
        List.iter
          (fun (search_root, paths) ->
            List.iter
              (fun path ->
                if !error = None then begin
                  (match
                     canonical_target_if_symlinked_path probe path
                   with
                   | Some target ->
                       expanded := sort_dedup (target :: !expanded)
                   | None -> ());
                  expanded := sort_dedup (path :: !expanded);
                  if List.length !expanded > B.max_unreadable_glob_matches
                  then
                    error :=
                      Some
                        (Printf.sprintf
                           "unreadable glob expansion for %s matched \
                            more than %d paths"
                           search_root B.max_unreadable_glob_matches)
                end)
              paths)
          matches;
        (match !error with
         | Some e -> Error e
         | None -> Ok !expanded)

(* glob_files override spelling: anchored "/<glob>" (leading #/!
   stay literal), a trailing unescaped space is escaped, unclosed
   character classes are allowed. *)
let glob_override_spelling glob =
  let anchored = "/" ^ glob in
  let n = String.length anchored in
  if
    n >= 1 && anchored.[n - 1] = ' '
    && not (n >= 2 && anchored.[n - 2] = '\\')
  then String.sub anchored 0 (n - 1) ^ "\\ "
  else anchored

(* ---- create_filesystem_plan ordering core ---- *)

type resolved_permissions = {
  has_full_disk_read_access : bool;
  has_full_disk_write_access : bool;
  include_platform_defaults : bool;
  readable_roots : string list;
  writable_roots : P.writable_root list;
  unreadable_roots : string list;
  unreadable_globs : string list;
  glob_scan_max_depth : int option;
}

type planner_options = {
  mount_proc : bool;
  inherit_pid_namespace : bool;
  mask_wsl_interop : bool;
  mask_wslg_distro : bool;
  file_overlay_dest : string option;
  daemon_directories : string list;
  registry_roots : string list;
  (* synthetic registry + legacy, in order *)
  missing_auto_metadata : string list;
  unassigned_read_only_paths : string list;
  allows_reopening : source:string -> denied:string -> access:string -> bool;
  is_path_writable : root:string -> string -> bool;
}

let default_planner_options =
  { mount_proc = true;
    inherit_pid_namespace = false;
    mask_wsl_interop = false;
    mask_wslg_distro = false;
    file_overlay_dest = None;
    daemon_directories = [];
    registry_roots = [];
    missing_auto_metadata = [];
    unassigned_read_only_paths = [];
    allows_reopening = (fun ~source:_ ~denied:_ ~access:_ -> false);
    is_path_writable = (fun ~root path -> starts_with path root) }

type filesystem_plan_result = {
  plan_mounts : B.mount list;
  plan_proc_access : proc_access;
  plan_synthetic_targets : synthetic_target list;
  plan_unreadable_roots : string list;
  plan_allowed_write_paths : string list;
}

(* The ordering contract (bwrap.rs create_filesystem_plan):
   1. physical denials (resolve_denied_path) join unreadable roots;
   2. writable roots pin to canonical mount roots, grouped by
      physical root (aliases share one bind), BTreeMap order;
   3. baseline: full-read ro-bind / / + dev, else tmpfs / + dev +
      restricted read binds (missing skipped, platform defaults,
      explicit "/" collapses to full-read baseline), finish_reads
      drops hidden bootstrap groups;
   4. unreadable ancestors of writable roots masked (depth order)
      before the writable binds reopen their descendants;
   5. per writable mount root (path order): parent --dirs under a
      masking ancestor, the write bind, root-bind dev/shm recreate,
      ancestor pin binds, read-only carveouts depth-sorted with
      nested-root deferral and writable-symlink fatal, registry
      protection, then deny masks under the root (covered masks
      skipped unless a writable descendant needs traversal);
   6. rootless deny masks depth-sorted (masked-ancestor skip);
   7. WSLg tmpfs+seal, WSL interop tmpfs, proc hide-or-fresh
      (fresh proc + deny under /proc is fatal), synthetic-root
      remount-ro seals last. *)
let create_filesystem_plan probe resolved options =
  let ( let* ) = Result.bind in
  let writable_roots =
    if
      resolved.writable_roots = []
      && resolved.has_full_disk_write_access
      && resolved.unreadable_globs <> []
    then
      [ { P.root = "/";
          read_only_subpaths = [];
          protected_entries = [];
          protected_metadata_names = [] } ]
    else resolved.writable_roots
  in
  let unreadable_roots = ref (sort_dedup resolved.unreadable_roots) in
  (* Physical denials: a grant can reach a denied subtree through
     a different name. *)
  let* physical_denials =
    List.fold_left
      (fun acc path ->
        let* acc = acc in
        let* physical = resolve_denied_path probe path in
        Ok (sort_dedup (physical :: acc)))
      (Ok []) !unreadable_roots
  in
  unreadable_roots :=
    !unreadable_roots
    @ List.filter
        (fun p -> not (List.mem p !unreadable_roots))
        physical_denials;
  let mask_proc = options.mask_wsl_interop || options.mask_wslg_distro in
  let replaced path =
    Some path = options.file_overlay_dest
    || ((options.mount_proc || mask_proc) && starts_with path "/proc")
    || (options.mask_wsl_interop && starts_with path B.wsl_interop_dir)
    || (options.mask_wslg_distro && starts_with path B.wslg_distro_root)
  in
  (* Pin writable roots to physical mount roots, grouped. *)
  let allowed_write_paths = ref [] in
  let writable_mounts = ref [] in
  (* (mount_root, aliases) BTreeMap order *)
  let* () =
    List.fold_left
      (fun acc (wr : P.writable_root) ->
        let* () = acc in
        let mount_root =
          Option.value (probe.canonicalize wr.root) ~default:wr.root
        in
        let* () =
          validate_mount_source ~physical_denials ~source:mount_root
            ~access:"write" ~allows_reopening:options.allows_reopening
        in
        allowed_write_paths := !allowed_write_paths @ [ wr.root ];
        if mount_root <> wr.root then
          allowed_write_paths := !allowed_write_paths @ [ mount_root ];
        writable_mounts :=
          (match List.assoc_opt mount_root !writable_mounts with
           | Some aliases ->
               (mount_root, aliases @ [ wr ])
               :: List.remove_assoc mount_root !writable_mounts
           | None -> (mount_root, [ wr ]) :: !writable_mounts)
          |> List.sort (fun (a, _) (b, _) -> String.compare a b);
        Ok ())
      (Ok ()) writable_roots
  in
  let state = new_plan_state Proc_inherited in
  let synthetic_roots = ref [] in
  let read_aliases = ref [] in
  let restricted_reads = ref false in
  let* () =
    if resolved.has_full_disk_read_access then begin
      emit state (B.at (B.Read (B.Path "/")) "/");
      emit state (B.at B.Dev "/dev");
      Ok ()
    end
    else begin
      let readable =
        List.map (fun r -> (r, true)) resolved.readable_roots
      in
      let readable =
        if resolved.include_platform_defaults then
          List.fold_left
            (fun acc root ->
              if
                probe.exists_follow root
                && not (List.mem_assoc root acc)
              then acc @ [ (root, false) ]
              else acc)
            readable B.linux_platform_default_read_roots
        else readable
      in
      let readable =
        if
          resolved.include_platform_defaults
          && options.inherit_pid_namespace
          && not (List.mem_assoc "/proc" readable)
        then readable @ [ ("/proc", false) ]
        else readable
      in
      let readable =
        List.sort (fun (a, _) (b, _) -> String.compare a b) readable
      in
      if List.mem_assoc "/" readable then begin
        emit state (B.at (B.Read (B.Path "/")) "/");
        emit state (B.at B.Dev "/dev");
        Ok ()
      end
      else begin
        restricted_reads := true;
        state.proc_access <- Proc_hidden;
        synthetic_roots := [ "/dev"; "/" ];
        emit state (B.at (B.Tmpfs None) "/");
        emit state (B.at B.Dev "/dev");
        let groups = ref [] in
        let* () =
          List.fold_left
            (fun acc (root, granted) ->
              let* () = acc in
              if not (probe.exists_follow root) then Ok ()
              else
                let writable =
                  List.exists
                    (fun (wr : P.writable_root) ->
                      starts_with root wr.root)
                    writable_roots
                in
                let explicit = writable || granted in
                let physical =
                  Option.value (probe.canonicalize root) ~default:root
                in
                let requested = if writable then physical else root in
                let* destination =
                  read_destination probe state.mounts requested
                in
                let mount_root = destination in
                let* () =
                  if
                    (not writable)
                    && (root <> physical || mount_root <> physical)
                  then
                    validate_mount_source ~physical_denials
                      ~source:physical ~access:"read"
                      ~allows_reopening:options.allows_reopening
                  else Ok ()
                in
                (* Symlink alias whose target keeps independent
                   grants: do not reopen the whole directory. *)
                let alias_keeps_grants =
                  mount_root <> requested
                  && (match probe.lstat root with
                      | Some st -> st.kind = Kind_symlink
                      | None -> false)
                  && List.exists
                       (fun (p, _) ->
                         (starts_with p mount_root
                          || (p <> physical && starts_with p physical))
                         && probe.exists_follow p)
                       readable
                in
                if alias_keeps_grants then Ok ()
                else begin
                  if mount_root <> physical then
                    List.iter
                      (fun denied ->
                        match strip_prefix denied physical with
                        | Some suffix when suffix <> "" ->
                            unreadable_roots :=
                              !unreadable_roots
                              @ [ join_path mount_root suffix ]
                        | _ -> ())
                      physical_denials;
                  if
                    List.exists
                      (fun deny -> starts_with mount_root deny)
                      !unreadable_roots
                  then Ok ()
                  else if
                    List.exists
                      (fun (mr, _) -> List.mem mr (ancestors mount_root))
                      !writable_mounts
                    && (match file_name mount_root with
                        | Some name ->
                            P.is_protected_metadata_name name
                        | None -> false)
                  then Ok ()
                  else if replaced mount_root then begin
                    if Some mount_root = options.file_overlay_dest then
                      emit state
                        (B.at (B.Read (B.Path "/dev/null")) mount_root);
                    Ok ()
                  end
                  else begin
                    if mount_root <> physical then
                      read_aliases := mount_root :: !read_aliases;
                    synthetic_roots :=
                      List.filter
                        (fun p -> not (starts_with p mount_root))
                        !synthetic_roots;
                    let start = List.length state.mounts in
                    emit state
                      (B.at (B.Read (B.Path physical)) mount_root);
                    let* () =
                      finish_bind probe state ~source:physical
                        ~mount_root
                        ~daemon_directories:options.daemon_directories
                    in
                    groups :=
                      !groups
                      @ [ (start, List.length state.mounts - start) ];
                    ignore explicit;
                    Ok ()
                  end
                end)
            (Ok ()) readable
        in
        state.mounts <- finish_reads state.mounts !groups;
        Ok ()
      end
    end
  in
  let* () =
    if not !restricted_reads then
      finish_bind probe state ~source:"/" ~mount_root:"/"
        ~daemon_directories:options.daemon_directories
    else Ok ()
  in
  (* Alias denials: masks under a logical root reappear under its
     physical mount root. *)
  List.iter
    (fun (mount_root, aliases) ->
      List.iter
        (fun (alias : P.writable_root) ->
          if mount_root <> alias.root then
            List.iter
              (fun path ->
                match strip_prefix path alias.root with
                | Some suffix when suffix <> "" ->
                    unreadable_roots :=
                      !unreadable_roots @ [ join_path mount_root suffix ]
                | _ -> ())
              !unreadable_roots)
        aliases)
    !writable_mounts;
  unreadable_roots := sort_dedup !unreadable_roots;
  let unreadable_paths = !unreadable_roots in
  (* Unreadable ancestors of writable roots first, depth order. *)
  let ancestors_of_writable =
    !unreadable_roots
    |> List.filter (fun path ->
           (not
              (List.exists
                 (fun (root, _) -> starts_with path root)
                 !writable_mounts))
           && List.exists
                (fun (root, _) -> starts_with root path)
                !writable_mounts)
    |> sort_by_depth
  in
  let* () =
    List.fold_left
      (fun acc root ->
        let* () = acc in
        mask_denial probe state root !allowed_write_paths)
      (Ok ()) ancestors_of_writable
  in
  let applied_read_only = ref [] in
  let* () =
    List.fold_left
      (fun acc (mount_root, aliases) ->
        let* () = acc in
        if replaced mount_root then Ok ()
        else begin
          (match
             !unreadable_roots
             |> List.filter (starts_with mount_root)
             |> sort_by_depth |> List.rev
           with
           | masking_root :: _ ->
               List.iter (emit state)
                 (mount_target_parent_dir_mounts probe mount_root
                    masking_root)
           | [] -> ());
          synthetic_roots :=
            List.filter
              (fun p -> not (starts_with p mount_root))
              !synthetic_roots;
          emit state (B.at (B.Write (B.Path mount_root)) mount_root);
          let parents = ref [] in
          let missing_parents = ref [] in
          let read_only_mounts = ref [] in
          let* () =
            List.fold_left
              (fun acc (wr : P.writable_root) ->
                let* () = acc in
                let subpaths =
                  wr.read_only_subpaths
                  @ List.filter
                      (fun path ->
                        wr.root <> mount_root && path <> mount_root
                        && starts_with path mount_root)
                      options.unassigned_read_only_paths
                in
                let deferred_by_path = ref [] in
                let* () =
                  List.fold_left
                    (fun acc path ->
                      let* () = acc in
                      let* target =
                        plan_read_only_mount probe state.mounts
                          ~root:wr.root ~mount_root ~path
                          ~is_path_writable:
                            (options.is_path_writable ~root:wr.root)
                          ~parents ~missing_parents
                      in
                      if
                        List.mem path unreadable_paths
                        || List.mem path options.missing_auto_metadata
                      then Ok ()
                      else begin
                        let deferred =
                          List.exists
                            (fun (nested : P.writable_root) ->
                              nested.root <> wr.root
                              && starts_with nested.root wr.root
                              && starts_with path nested.root
                              && List.mem path nested.read_only_subpaths)
                            writable_roots
                        in
                        let existing =
                          Option.value
                            (List.assoc_opt target !deferred_by_path)
                            ~default:false
                        in
                        deferred_by_path :=
                          (target, existing || deferred)
                          :: List.remove_assoc target !deferred_by_path;
                        Ok ()
                      end)
                    (Ok ()) subpaths
                in
                List.iter
                  (fun name ->
                    let target = join_path mount_root name in
                    if not (List.mem_assoc target !deferred_by_path)
                    then
                      deferred_by_path :=
                        (target, false) :: !deferred_by_path)
                  wr.protected_metadata_names;
                let ordered =
                  !deferred_by_path
                  |> List.stable_sort (fun (a, _) (b, _) ->
                         compare (path_depth a) (path_depth b))
                in
                List.fold_left
                  (fun acc (subpath, deferred) ->
                    let* () = acc in
                    match
                      first_writable_symlink_component probe subpath
                        !allowed_write_paths
                    with
                    | Some symlink ->
                        Error
                          (Printf.sprintf
                             "cannot enforce sandbox read-only path %s \
                              because it crosses writable symlink %s"
                             subpath symlink)
                    | None ->
                        if not deferred then
                          read_only_mounts :=
                            !read_only_mounts @ [ subpath ];
                        Ok ())
                  (Ok ()) ordered)
              (Ok ()) aliases
          in
          if mount_root = "/" then begin
            emit state (B.at B.Dev "/dev");
            emit state (B.at B.Shared_memory "/dev/shm")
          end;
          (* Ancestor pin binds (parents between nested mounts). *)
          let* () =
            List.fold_left
              (fun acc path ->
                let* () = acc in
                if
                  replaced path
                  || (mount_root = "/" && starts_with path "/dev"
                      && ((not (starts_with path "/dev/shm"))
                          || path = "/dev/shm"))
                then Ok ()
                else
                  match probe.active_synthetic_target path with
                  | Some target
                    when target.target_kind = Empty_directory_kind
                         && probe.directory_is_empty path
                         && List.exists
                              (fun deny -> starts_with deny path)
                              !unreadable_roots
                         && not
                              (List.exists
                                 (fun root -> starts_with root path)
                                 !allowed_write_paths)
                         && not
                              (List.exists
                                 (fun read -> starts_with read path)
                                 !read_only_mounts) ->
                      mask_empty probe state target;
                      Ok ()
                  | _ ->
                      let physical =
                        Option.value (probe.canonicalize path)
                          ~default:path
                      in
                      let is_dir =
                        match probe.stat_follow path with
                        | Some st -> st.kind = Kind_dir
                        | None -> false
                      in
                      if physical <> path || not is_dir then
                        Error
                          (Printf.sprintf "mount ancestor changed: %s"
                             (debug_path path))
                      else begin
                        emit state (B.at (B.Write (B.Path path)) path);
                        Ok ()
                      end)
              (Ok ()) (sort_dedup !parents)
          in
          let* () =
            finish_bind probe state ~source:mount_root ~mount_root
              ~daemon_directories:options.daemon_directories
          in
          read_only_mounts :=
            sort_by_depth
              (!read_only_mounts
              @ List.filter
                  (fun path ->
                    path <> mount_root && starts_with path mount_root)
                  !applied_read_only);
          let* () =
            List.fold_left
              (fun acc subpath ->
                let* () = acc in
                if
                  replaced subpath
                  || List.exists
                       (fun ancestor ->
                         starts_with ancestor mount_root
                         && List.mem ancestor unreadable_paths)
                       (ancestors subpath)
                then Ok ()
                else
                  append_read_only_subpath probe state subpath
                    !allowed_write_paths options.daemon_directories)
              (Ok ()) !read_only_mounts
          in
          applied_read_only :=
            sort_dedup (!applied_read_only @ !read_only_mounts);
          (* Registry protection before deny masks. *)
          let* () =
            List.fold_left
              (fun acc registry_root ->
                let* () = acc in
                let registry_mount =
                  if starts_with registry_root mount_root then
                    Some registry_root
                  else if starts_with mount_root registry_root then
                    Some mount_root
                  else None
                in
                match registry_mount with
                | None -> Ok ()
                | Some registry_mount ->
                    emit state
                      (B.at (B.Read (B.Path registry_mount))
                         registry_mount);
                    let source =
                      Option.value
                        (probe.canonicalize registry_mount)
                        ~default:registry_mount
                    in
                    finish_bind probe state ~source
                      ~mount_root:registry_mount
                      ~daemon_directories:options.daemon_directories)
              (Ok ()) options.registry_roots
          in
          let first_deny = List.length state.mounts in
          let* () =
            List.fold_left
              (fun acc unreadable_root ->
                let* () = acc in
                if not (starts_with unreadable_root mount_root) then
                  Ok ()
                else
                  let covered =
                    ancestors unreadable_root |> List.tl
                    |> List.exists (fun parent ->
                           starts_with parent mount_root
                           && List.mem parent unreadable_paths)
                  in
                  if
                    covered
                    && not
                         (List.exists
                            (fun writable ->
                              starts_with writable unreadable_root)
                            !allowed_write_paths)
                  then
                    validate_unreadable_root probe unreadable_root
                      !allowed_write_paths
                  else
                    mask_denial probe state unreadable_root
                      !allowed_write_paths)
              (Ok ()) !unreadable_roots
          in
          let deny_masks =
            List.filteri (fun i _ -> i >= first_deny) state.mounts
          in
          check_mask_ancestors !missing_parents deny_masks
        end)
      (Ok ()) !writable_mounts
  in
  (* Rootless deny masks. *)
  let rootless =
    !unreadable_roots
    |> List.filter (fun path ->
           not
             (List.exists
                (fun (root, _) ->
                  starts_with path root || starts_with root path)
                !writable_mounts))
    |> sort_by_depth
  in
  let* () =
    List.fold_left
      (fun acc unreadable_root ->
        let* () = acc in
        if
          is_within_allowed_write_paths unreadable_root
            !allowed_write_paths
          && not
               (List.exists
                  (fun p -> List.mem p !read_aliases)
                  (ancestors unreadable_root))
        then Ok ()
        else if
          ancestors unreadable_root |> List.tl
          |> List.exists (fun parent ->
                 List.mem parent unreadable_paths)
        then
          validate_unreadable_root probe unreadable_root
            !allowed_write_paths
        else mask_denial probe state unreadable_root !allowed_write_paths)
      (Ok ()) rootless
  in
  if
    options.mask_wslg_distro
    && not
         (List.exists
            (fun denied ->
              starts_with B.wslg_distro_root denied
              && not
                   (List.exists
                      (fun root ->
                        starts_with root denied
                        && (starts_with B.wslg_distro_root root
                            || starts_with root B.wslg_distro_root))
                      !allowed_write_paths))
            !unreadable_roots)
  then begin
    emit state (B.at (B.Tmpfs (Some 0)) B.wslg_distro_root);
    emit state (B.at B.Remount_read_only B.wslg_distro_root)
  end;
  synthetic_roots :=
    List.filter
      (fun path ->
        not
          (List.exists
             (fun denied -> starts_with path denied)
             !unreadable_roots))
      !synthetic_roots;
  if options.mask_wsl_interop then begin
    emit state (B.at (B.Tmpfs None) B.wsl_interop_dir);
    if !restricted_reads then
      synthetic_roots := !synthetic_roots @ [ B.wsl_interop_dir ]
  end;
  if mask_proc && not options.mount_proc then begin
    emit state (B.at (B.Tmpfs None) "/proc");
    state.proc_access <- Proc_hidden;
    if !restricted_reads then
      synthetic_roots := !synthetic_roots @ [ "/proc" ]
  end;
  let* () =
    if options.mount_proc then
      match
        List.find_opt
          (fun denied ->
            starts_with denied "/proc"
            || (starts_with "/proc" denied
                && not (List.mem_assoc "/proc" !writable_mounts)))
          !unreadable_roots
      with
      | Some denied ->
          Error
            (Printf.sprintf
               "cannot enforce sandbox deny-read path %s with a fresh \
                procfs"
               denied)
      | None ->
          emit state (B.at B.Proc "/proc");
          state.proc_access <- Proc_fresh;
          Ok ()
    else Ok ()
  in
  (* Seal synthetic roots last: --remount-ro is nonrecursive, so
     writable child mounts survive. *)
  List.iter
    (fun path -> emit state (B.at B.Remount_read_only path))
    !synthetic_roots;
  Ok
    { plan_mounts = state.mounts;
      plan_proc_access = state.proc_access;
      plan_synthetic_targets = state.synthetic_targets;
      plan_unreadable_roots = !unreadable_roots;
      plan_allowed_write_paths = !allowed_write_paths }
