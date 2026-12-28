(* Synthetic-mount registry: concurrent-launch ownership of the
   empty placeholder files/directories bubblewrap masks over
   missing protected paths, so a peer launch neither deletes a
   live peer's mount point nor mistakes a stale placeholder for a
   real pre-existing path.

   Upstream: codex-rs/linux-sandbox/src/linux_run_main.rs
   (SyntheticMountTargetRegistration, Placeholder, object_registry,
   register_mounts, mount_parent, write_marker,
   active_synthetic_target, has_legacy_owner,
   synthetic_mount_marker_dir_has_active_process,
   find_active_marker, cleanup_synthetic_mount_targets,
   release_targets, process_is_active, ensure_registry,
   lock_registry, synthetic_mount_marker_dir,
   synthetic_mount_registry_root, hash_path) and
   codex-rs/linux-sandbox/src/bwrap.rs (SyntheticMountTarget /
   SyntheticMountTargetKind / FileIdentity, registry acquisition
   in create_filesystem_args, registry read-only protection bind,
   peer-ancestor lifetime sharing, mask_empty shared-target
   adoption). Baseline: openai/codex HEAD 52baeae.

   Registry layout under the canonical /tmp (command-local TMPDIRs
   can share the very same mount point, so the root is fixed):
     codex-bwrap-synthetic-mount-targets-<euid>/
       lock                          flock serialising planning,
                                     acquisition and cleanup
       <016x FNV-1a(path)>/<pid>     path marker: "synthetic\n" for
                                     an owned placeholder,
                                     "existing\n" for a borrowed
                                     pre-existing path; legacy
                                     readers also accept
                                     "directory\n"
       object-<pdev>-<pino>-<ldev>-<lino>/
         name                        original leaf name
         <pid>                       hard link to the path marker;
                                     the lease flock on it proves
                                     a live owner of this object
   Identity is (parent dev/ino, leaf dev/ino), so ownership
   survives a rename of the containing directory and a reused
   inode number alone is never proof of ownership: both inodes
   are kept open for the registration's lifetime.

   ococ reuse: C stub shape from ococ lib/spawn_stubs.c
   (sandbox_stubs.c openat/mkdirat/unlinkat/flock/fstatat batch);
   no ococ mount registry exists to reuse. *)

external openat_flags : int -> string -> int -> int -> int
  = "caml_codex_openat_flags"

external mkdirat : int -> string -> int -> unit = "caml_codex_mkdirat"
external unlinkat : int -> string -> int -> unit = "caml_codex_unlinkat"
external flock_excl : int -> bool -> int = "caml_codex_flock_excl"
external fchmod_fd : int -> int -> unit = "caml_codex_fchmod_fd"

external statat_identity : int -> string -> string
  = "caml_codex_statat_identity"

external process_is_active : int -> bool = "caml_codex_process_is_active"

(* Linux O_* bits (asm-generic) composed for openat_flags. *)
let o_rdonly = 0
let o_wronly = 1
let o_rdwr = 2
let o_creat = 0o100
let o_excl = 0o200
let o_nonblock = 0o4000
let o_directory = 0o200000
let o_nofollow = 0o400000
let o_cloexec = 0o2000000
let o_path = 0o10000000
let at_removedir = 0x200

let marker_synthetic = "synthetic\n"
let marker_directory = "directory\n"
let marker_existing = "existing\n"

(* ---- bwrap.rs SyntheticMountTarget ---- *)

type file_identity = { dev : int; ino : int }

type synthetic_mount_target_kind = Empty_file | Empty_directory

type synthetic_mount_target = {
  path : string;
  kind : synthetic_mount_target_kind;
  (* If an empty metadata path was already present, remember its
     inode so cleanup does not delete a real pre-existing file or
     directory. *)
  pre_existing_path : file_identity option;
}

let identity_of_stat (st : Unix.stats) =
  { dev = st.Unix.st_dev; ino = st.Unix.st_ino }

let target_missing path =
  { path; kind = Empty_file; pre_existing_path = None }

let target_missing_empty_directory path =
  { path; kind = Empty_directory; pre_existing_path = None }

let target_existing_empty_file path st =
  { path;
    kind = Empty_file;
    pre_existing_path = Some (identity_of_stat st)
  }

let target_existing_empty_directory path st =
  { path;
    kind = Empty_directory;
    pre_existing_path = Some (identity_of_stat st)
  }

let target_preserves_pre_existing_path t = t.pre_existing_path <> None

(* matches(): same inode and the kind still agrees with the live
   metadata. *)
let target_matches t (st : Unix.stats) =
  t.pre_existing_path = Some (identity_of_stat st)
  &&
  match t.kind with
  | Empty_file -> st.Unix.st_kind = Unix.S_REG
  | Empty_directory -> st.Unix.st_kind = Unix.S_DIR

(* ---- path helpers (std::path semantics for absolute paths) ---- *)

let parent_of path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> if path = "/" then None else Some "/"
  | Some i -> Some (String.sub path 0 i)

let file_name_of path =
  match String.rindex_opt path '/' with
  | Some i when i + 1 < String.length path ->
      Some (String.sub path (i + 1) (String.length path - i - 1))
  | _ -> None

let ancestors_of path =
  let rec go acc p =
    let acc = p :: acc in
    match parent_of p with None -> acc | Some parent -> go acc parent
  in
  List.rev (go [] path)

let join dir name =
  if dir = "/" then "/" ^ name
  else if String.length dir > 0 && dir.[String.length dir - 1] = '/' then
    dir ^ name
  else dir ^ "/" ^ name

let starts_with path prefix =
  Codex_sandbox_policy.path_starts_with path prefix

let strip_prefix path prefix =
  if path = prefix then Some ""
  else if prefix = "/" then
    if String.length path > 1 && path.[0] = '/' then
      Some (String.sub path 1 (String.length path - 1))
    else None
  else if starts_with path prefix then
    Some
      (String.sub path (String.length prefix + 1)
         (String.length path - String.length prefix - 1))
  else None

(* ---- hash_path: FNV-1a 64 over the raw path bytes ---- *)

let hash_path path =
  let hash = ref 0xcbf29ce484222325L in
  String.iter
    (fun c ->
      hash := Int64.logxor !hash (Int64.of_int (Char.code c));
      hash := Int64.mul !hash 0x100000001b3L)
    path;
  !hash

let marker_dir_name path = Printf.sprintf "%016Lx" (hash_path path)

(* ---- synthetic_mount_registry_root (OnceLock) ---- *)

let registry_root_cache : string option ref = ref None

let synthetic_mount_registry_root () =
  match !registry_root_cache with
  | Some root -> root
  | None ->
      let effective_uid = Unix.geteuid () in
      (* Command-local TMPDIRs can share the very same mount
         point: the registry always lives under canonical /tmp. *)
      let temp_dir =
        try Unix.realpath "/tmp"
        with Unix.Unix_error (e, _, _) ->
          failwith
            (Printf.sprintf
               "failed to resolve synthetic mount registry temp \
                directory /tmp: %s"
               (Unix.error_message e))
      in
      let root =
        join temp_dir
          (Printf.sprintf "codex-bwrap-synthetic-mount-targets-%d"
             effective_uid)
      in
      (* A registry symlink can redirect bookkeeping into a
         writable root that does not overlap TMPDIR, bypassing
         its read-only mount. *)
      let is_symlink =
        try (Unix.lstat root).Unix.st_kind = Unix.S_LNK
        with Unix.Unix_error _ -> false
      in
      if is_symlink then
        failwith
          (Printf.sprintf
             "synthetic mount registry must not be a symlink: %s" root);
      registry_root_cache := Some root;
      root

let synthetic_mount_marker_dir path =
  join (synthetic_mount_registry_root ()) (marker_dir_name path)

(* Keep the same identity across a rename of the containing
   directory. *)
let object_registry (parent : Unix.stats) (leaf : Unix.stats) =
  join (synthetic_mount_registry_root ())
    (Printf.sprintf "object-%d-%d-%d-%d" parent.Unix.st_dev
       parent.Unix.st_ino leaf.Unix.st_dev leaf.Unix.st_ino)

(* ---- ensure_registry / lock_registry ---- *)

let error_of_unix e = Error (Unix.error_message e)

(* ensure_registry: create 0o700; an existing directory must be
   owned by the euid and not world-writable, and is tightened to
   0o700 when an older launcher left umask permissions. *)
let ensure_registry path =
  try
    Unix.mkdir path 0o700;
    Ok ()
  with
  | Unix.Unix_error (Unix.EEXIST, _, _) -> (
      try
        let fd =
          openat_flags (-100) path
            (o_rdonly lor o_directory lor o_nofollow lor o_cloexec)
            0
        in
        let st = Unix.fstat (Obj.magic fd : Unix.file_descr) in
        let result =
          if st.Unix.st_uid <> Unix.geteuid ()
             || st.Unix.st_perm land 0o002 <> 0
          then Error "untrusted sandbox mount registry"
          else begin
            if st.Unix.st_perm land 0o077 <> 0 then fchmod_fd fd 0o700;
            Ok ()
          end
        in
        Unix.close (Obj.magic fd : Unix.file_descr);
        result
      with Unix.Unix_error (e, _, _) -> error_of_unix e)
  | Unix.Unix_error (e, _, _) -> error_of_unix e

(* lock_registry: planning, acquisition and cleanup share the
   same lock. The lock file must be a regular file owned by the
   euid with a single hard link (a linked lock would let a peer
   substitute the inode being flocked). Returns the locked fd;
   dropping/closing it releases the lock. *)
let lock_registry () =
  let root = synthetic_mount_registry_root () in
  match ensure_registry root with
  | Error e -> Error e
  | Ok () -> (
      try
        let fd =
          openat_flags (-100) (join root "lock")
            (o_rdwr lor o_creat lor o_nofollow lor o_nonblock lor o_cloexec)
            0o600
        in
        let st = Unix.fstat (Obj.magic fd : Unix.file_descr) in
        if st.Unix.st_kind <> Unix.S_REG
           || st.Unix.st_uid <> Unix.geteuid ()
           || st.Unix.st_nlink <> 1
        then begin
          Unix.close (Obj.magic fd : Unix.file_descr);
          Error "invalid sandbox registry lock"
        end
        else begin
          ignore (flock_excl fd false);
          Ok fd
        end
      with Unix.Unix_error (e, _, _) -> error_of_unix e)

(* bwrap.rs create_filesystem_args registry acquisition: only a
   launch that may mask (writable or unreadable roots) and was
   asked to register targets takes the lock. A read-only
   temporary volume with no registry cannot host a peer, so
   EROFS with no registry root proceeds unlocked. *)
let acquire_planning_registry ~register_targets ~may_mask =
  if not (register_targets && may_mask) then Ok None
  else
    match lock_registry () with
    | Ok fd -> Ok (Some fd)
    | Error e ->
        let root_exists =
          try
            ignore (Unix.lstat (synthetic_mount_registry_root ()));
            true
          with Unix.Unix_error _ -> false
        in
        if e = Unix.error_message Unix.EROFS && not root_exists then
          Ok None
        else Error e

(* An older launcher can still use the command-local temp
   directory: the legacy registry is $TMPDIR/<shared name> when it
   differs from the shared root and exists; a symlinked legacy
   registry is fatal with upstream wording. *)
let legacy_registry_root () =
  let shared = synthetic_mount_registry_root () in
  match file_name_of shared with
  | None -> Ok None
  | Some name -> (
      let temp_dir =
        try Some (Unix.realpath (Filename.get_temp_dir_name ()))
        with Unix.Unix_error _ -> None
      in
      match temp_dir with
      | None -> Ok None
      | Some dir ->
          let path = join dir name in
          let exists =
            try
              ignore (Unix.lstat path);
              true
            with Unix.Unix_error _ -> false
          in
          if path = shared || not exists then Ok None
          else if (Unix.lstat path).Unix.st_kind = Unix.S_LNK then
            Error
              (Printf.sprintf
                 "synthetic mount registry must not be a symlink: %S"
                 path)
          else Ok (Some path))

(* bwrap.rs registry protection: protect the registry only where
   a writable bind exposes it, before deny masks so a denied
   parent stays hidden rather than recreating the registry
   beneath an already read-only tmpfs. Returns the read-only
   bind mounts to splice in for [mount_root]. *)
let registry_protection_mounts ~mount_root ~legacy =
  let roots =
    synthetic_mount_registry_root ()
    :: (match legacy with Some p -> [ p ] | None -> [])
  in
  List.filter_map
    (fun registry_root ->
      let registry_mount =
        if starts_with registry_root mount_root then Some registry_root
        else if starts_with mount_root registry_root then Some mount_root
        else None
      in
      match registry_mount with
      | None -> None
      | Some mount -> (
          match ensure_registry registry_root with
          | Error e -> Some (Error e)
          | Ok () ->
              Some
                (Ok
                   (Codex_bwrap.at
                      (Codex_bwrap.Read (Codex_bwrap.Path mount))
                      mount))))
    roots

(* ---- find_active_marker / active process scan ---- *)

(* find_active_marker: scan a marker directory for <pid> files
   owned by the euid whose process is still active; the first
   marker [read_marker] accepts wins. A marker directory that is
   not a directory or not euid-owned is a hard panic upstream
   (invalid sandbox marker directory); a missing directory has
   no active marker. *)
let find_active_marker marker_dir read_marker =
  let dir_invalid =
    try
      let st = Unix.lstat marker_dir in
      st.Unix.st_kind <> Unix.S_DIR || st.Unix.st_uid <> Unix.geteuid ()
    with Unix.Unix_error _ -> false
  in
  if dir_invalid then failwith "invalid sandbox marker directory";
  let entries =
    try Ok (Sys.readdir marker_dir)
    with
    | Sys_error _ -> (
        try
          ignore (Unix.lstat marker_dir);
          Error ()
        with Unix.Unix_error (Unix.ENOENT, _, _) -> Ok [||]
             | Unix.Unix_error _ -> Error ())
  in
  match entries with
  | Error () ->
      failwith
        (Printf.sprintf
           "failed to read synthetic bubblewrap mount marker \
            directory %s"
           marker_dir)
  | Ok names ->
      let rec scan i =
        if i >= Array.length names then None
        else
          let name = names.(i) in
          let path = join marker_dir name in
          match int_of_string_opt name with
          | Some pid when pid > 0 && process_is_active pid -> (
              let marker_ok =
                try
                  let st = Unix.lstat path in
                  st.Unix.st_kind = Unix.S_REG
                  && st.Unix.st_uid = Unix.geteuid ()
                with Unix.Unix_error _ -> false
              in
              if not marker_ok then scan (i + 1)
              else
                match read_marker path with
                | Some _ as hit -> hit
                | None -> scan (i + 1))
          | _ -> scan (i + 1)
      in
      scan 0

let marker_dir_has_active_process marker_dir =
  find_active_marker marker_dir (fun _ -> Some ()) <> None

let read_file path =
  try
    let ic = open_in_bin path in
    let contents = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some contents
  with Sys_error _ | End_of_file -> None

(* active_synthetic_target: legacy markers lack identity; borrow
   their lifetime without taking responsibility for deleting an
   object we cannot authenticate. A live object-registry owner
   authenticates the exact inode; otherwise a legacy path marker
   counts only when it is not hard-linked (a new reader's marker
   belongs to a different object) and its contents match the
   live kind. *)
let active_synthetic_target path =
  try
    let st = Unix.lstat path in
    match parent_of path with
    | None -> None
    | Some parent -> (
        let parent_st = Unix.stat parent in
        let object_dir = object_registry parent_st st in
        if marker_dir_has_active_process object_dir then
          if st.Unix.st_kind = Unix.S_DIR then
            Some (target_existing_empty_directory path st)
          else if st.Unix.st_kind = Unix.S_REG then
            Some (target_existing_empty_file path st)
          else None
        else
          find_active_marker (synthetic_mount_marker_dir path)
            (fun owner ->
              let nlink =
                try (Unix.lstat owner).Unix.st_nlink
                with Unix.Unix_error _ -> 0
              in
              if nlink <> 1 then None
              else
                match read_file owner with
                | Some contents
                  when contents = marker_synthetic
                       && st.Unix.st_kind = Unix.S_REG ->
                    Some (target_existing_empty_file path st)
                | Some contents
                  when (contents = marker_synthetic
                        || contents = marker_directory)
                       && st.Unix.st_kind = Unix.S_DIR ->
                    Some (target_existing_empty_directory path st)
                | _ -> None))
  with Unix.Unix_error _ -> None

let has_legacy_owner registry path =
  marker_dir_has_active_process (join registry (marker_dir_name path))

(* bwrap.rs peer-ancestor lifetime sharing: a peer may own a
   mount point or its ancestor, even for a read-only bind. Share
   that lifetime (and never cache a helper with a lease). Walks
   mount destinations' ancestors once each, in mount order;
   a legacy-registry owner is fatal upstream. *)
let share_peer_ancestor_lifetimes ~may_mask ~legacy mounts =
  if not may_mask then Ok []
  else
    let seen = Hashtbl.create 64 in
    let targets = ref [] in
    let error = ref None in
    List.iter
      (fun (mount : Codex_bwrap.mount) ->
        if !error = None then
          let rec walk = function
            | [] -> ()
            | path :: rest ->
                if Hashtbl.mem seen path then ()
                else begin
                  Hashtbl.add seen path ();
                  (match legacy with
                   | Some dir when has_legacy_owner dir path ->
                       error :=
                         Some
                           (Printf.sprintf
                              "older sandbox still owns mount point \
                               %S in a separate registry"
                              path)
                   | _ -> (
                       match active_synthetic_target path with
                       | Some target -> targets := target :: !targets
                       | None -> ()));
                  if !error = None then walk rest
                end
          in
          walk (ancestors_of mount.Codex_bwrap.dest))
      mounts;
    match !error with
    | Some e -> Error e
    | None -> Ok (List.rev !targets)

(* mask_empty shared-target adoption: a missing target a peer
   already owns becomes the peer's existing target, so this
   launch borrows rather than recreates it. *)
let adopt_shared_target target =
  if target_preserves_pre_existing_path target then target
  else
    match active_synthetic_target target.path with
    | Some shared -> shared
    | None -> target

(* ---- mount_parent ---- *)

(* Walk relative to the covering directory descriptor when there
   is one. Never follow a substituted symlink in a writable
   parent: every component is opened O_PATH|O_DIRECTORY|
   O_NOFOLLOW relative to the previous descriptor. The covering
   mount is the last Read/Write/SharedMemory mount whose dest
   covers [path]; only an fd source pins the walk, anything else
   walks from /. *)
let mount_parent path mounts =
  let flags = o_path lor o_directory lor o_nofollow lor o_cloexec in
  let covering =
    List.fold_left
      (fun acc (mount : Codex_bwrap.mount) ->
        if starts_with path mount.Codex_bwrap.dest then
          match mount.Codex_bwrap.op with
          | Codex_bwrap.Read _ | Codex_bwrap.Write _
          | Codex_bwrap.Shared_memory ->
              Some mount
          | _ -> acc
        else acc)
      None mounts
  in
  try
    let start_fd, suffix =
      match covering with
      | Some
          { Codex_bwrap.op =
              ( Codex_bwrap.Read (Codex_bwrap.Fd fd)
              | Codex_bwrap.Write (Codex_bwrap.Fd fd) );
            dest
          } -> (
          match strip_prefix path dest with
          | Some suffix ->
              ( Unix.dup fd |> fun d -> (Obj.magic d : int), suffix)
          | None -> raise (Failure "invalid mount parent"))
      | _ -> (
          match strip_prefix path "/" with
          | Some suffix -> (openat_flags (-100) "/" flags 0, suffix)
          | None -> raise (Failure "invalid mount parent"))
    in
    let components =
      if suffix = "" then [] else String.split_on_char '/' suffix
    in
    let rec walk fd = function
      | [] -> fd
      | name :: rest ->
          if name = "" || name = "." || name = ".." then begin
            Unix.close (Obj.magic fd : Unix.file_descr);
            raise (Failure "invalid mount parent")
          end
          else
            let next = openat_flags fd name flags 0 in
            Unix.close (Obj.magic fd : Unix.file_descr);
            walk next rest
    in
    Ok (walk start_fd components)
  with
  | Failure msg -> Error msg
  | Unix.Unix_error (e, _, _) -> error_of_unix e

(* ---- write_marker ---- *)

(* PID reuse can leave stale markers. Never truncate a linked
   file: unlink first, then create-new. Returns the open fd
   (the lease holder flocks it). *)
let write_marker path bytes =
  (try Unix.unlink path with Unix.Unix_error _ -> ());
  try
    let fd =
      openat_flags (-100) path
        (o_wronly lor o_creat lor o_excl lor o_nofollow lor o_cloexec)
        0o600
    in
    let written =
      Unix.write (Obj.magic fd : Unix.file_descr)
        (Bytes.of_string bytes) 0 (String.length bytes)
    in
    if written <> String.length bytes then begin
      Unix.close (Obj.magic fd : Unix.file_descr);
      Error "short write on synthetic mount marker"
    end
    else Ok fd
  with Unix.Unix_error (e, _, _) -> error_of_unix e

(* ---- register_mounts / release_targets ---- *)

type placeholder = {
  name : string;
  parent_fd : int;
  leaf_fd : int;
  mutable lease_fd : int option;
  object_dir : string;
}

type registration = {
  pid : string;
  owned : placeholder option;
  marker_file : string;
  marker_dir : string;
}

let close_fd fd =
  try Unix.close (Obj.magic fd : Unix.file_descr)
  with Unix.Unix_error _ -> ()

(* Release in reverse registration order: parents sort before
   their children at registration, so the last child's mount
   point goes before rmdir on a borrowed ancestor. A placeholder
   is removed only when no active marker remains in either the
   path registry or the object registry, the recorded name is a
   plain file name, the leaf is still an empty file with one
   link (or a directory), and statat through the pinned parent
   still names the same inode -- never follow the old absolute
   path through a replaced ancestor. *)
let release_targets registrations =
  List.iter
    (fun registration ->
      (match registration.owned with
       | Some placeholder ->
           (try
              Unix.unlink
                (join placeholder.object_dir registration.pid)
            with Unix.Unix_error _ -> ())
       | None -> ());
      (try Unix.unlink registration.marker_file
       with Unix.Unix_error _ -> ());
      if not (marker_dir_has_active_process registration.marker_dir)
      then begin
        (try Unix.rmdir registration.marker_dir
         with Unix.Unix_error _ -> ());
        match registration.owned with
        | None -> ()
        | Some placeholder ->
            if marker_dir_has_active_process placeholder.object_dir
            then ()
            else begin
              (try Unix.unlink (join placeholder.object_dir "name")
               with Unix.Unix_error _ -> ());
              (try Unix.rmdir placeholder.object_dir
               with Unix.Unix_error _ -> ());
              (* Case variants and hard links share a lease. Only
                 the original directory entry can be removed,
                 never a newly named file. *)
              if file_name_of ("/" ^ placeholder.name)
                 <> Some placeholder.name
                 || String.contains placeholder.name '/'
              then ()
              else
                try
                  let leaf_st =
                    Unix.fstat
                      (Obj.magic placeholder.leaf_fd : Unix.file_descr)
                  in
                  let flags =
                    if leaf_st.Unix.st_kind = Unix.S_DIR then
                      Some at_removedir
                    else if leaf_st.Unix.st_kind = Unix.S_REG
                            && leaf_st.Unix.st_size = 0
                            && leaf_st.Unix.st_nlink = 1
                    then Some 0
                    else None
                  in
                  match flags with
                  | None -> ()
                  | Some flags -> (
                      match
                        (try
                           Some
                             (statat_identity placeholder.parent_fd
                                placeholder.name)
                         with Unix.Unix_error _ -> None)
                      with
                      | Some identity -> (
                          match
                            String.split_on_char ' ' identity
                          with
                          | dev :: ino :: _ ->
                              if int_of_string_opt dev
                                 = Some leaf_st.Unix.st_dev
                                 && int_of_string_opt ino
                                    = Some leaf_st.Unix.st_ino
                              then
                                (try
                                   unlinkat placeholder.parent_fd
                                     placeholder.name flags
                                 with Unix.Unix_error _ -> ())
                          | _ -> ())
                      | None -> ())
                with Unix.Unix_error _ -> ()
            end
      end)
    (List.rev registrations)

(* cleanup_synthetic_mount_targets: without the registry lock
   cleanup is refused outright (a peer could be mid-acquisition). *)
let cleanup_synthetic_mount_targets registrations =
  if registrations <> [] then
    match lock_registry () with
    | Error _ ->
        prerr_endline
          "cannot safely clean up sandbox mount points without \
           the registry lock"
    | Ok lock_fd ->
        release_targets registrations;
        close_fd lock_fd

(* register_mounts: targets are planned in path order (BTreeMap
   upstream, parents before children). A rollback fd on /dev/null
   is held so peer markers stay readable even after EMFILE.
   Existing targets must still match their recorded inode;
   missing targets are created exclusively (file 0o600, directory
   0o700 after a free-slot probe). Ownership of a pre-existing
   placeholder is adopted only when a live lease flock on the
   object registry proves a peer created it; the original leaf
   name is then read back from the object registry. Owned
   placeholders write the "synthetic" path marker, flock it as
   the lease, and hard-link it into the object registry;
   borrowed paths write "existing". Any failure releases every
   registration made so far. *)
let register_mounts targets mounts =
  let planned =
    List.sort_uniq
      (fun a b -> String.compare a.path b.path)
      targets
  in
  if planned = [] then Ok []
  else
    let rollback_fd =
      try Some (Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0)
      with Unix.Unix_error _ -> None
    in
    match rollback_fd with
    | None -> Error (Unix.error_message Unix.EMFILE)
    | Some rollback_fd ->
        let registrations = ref [] in
        let parents : (string, int) Hashtbl.t = Hashtbl.create 16 in
        let parent_fd dir =
          match Hashtbl.find_opt parents dir with
          | Some fd -> Ok fd
          | None -> (
              match mount_parent dir mounts with
              | Ok fd ->
                  Hashtbl.add parents dir fd;
                  Ok fd
              | Error e -> Error e)
        in
        let acquire_one target =
          let marker_dir = synthetic_mount_marker_dir target.path in
          match ensure_registry marker_dir with
          | Error e -> Error e
          | Ok () -> (
              match (file_name_of target.path, parent_of target.path) with
              | None, _ -> Error "invalid mount point"
              | _, None -> Error "invalid mount parent"
              | Some name, Some dir -> (
                  match parent_fd dir with
                  | Error e -> Error e
                  | Ok parent -> (
                      let open_flags =
                        o_path lor o_nofollow lor o_cloexec
                        lor
                        if target.kind = Empty_directory then
                          o_directory
                        else 0
                      in
                      let open_leaf () =
                        openat_flags parent name open_flags 0
                      in
                      let created_or_existing =
                        try
                          if target_preserves_pre_existing_path target
                          then
                            let fd = open_leaf () in
                            let st =
                              Unix.fstat
                                (Obj.magic fd : Unix.file_descr)
                            in
                            if not (target_matches target st) then begin
                              close_fd fd;
                              Error
                                (Printf.sprintf "mount point changed: %S"
                                   target.path)
                            end
                            else Ok (fd, false)
                          else
                            let fd =
                              match target.kind with
                              | Empty_file ->
                                  openat_flags parent name
                                    (o_wronly lor o_creat lor o_excl
                                     lor o_nofollow lor o_cloexec)
                                    0o600
                              | Empty_directory ->
                                  (* Check for a free slot before
                                     creating a directory. *)
                                  let probe = Unix.dup
                                      (Obj.magic parent
                                       : Unix.file_descr) in
                                  Unix.close probe;
                                  mkdirat parent name 0o700;
                                  open_leaf ()
                            in
                            Ok (fd, true)
                        with Unix.Unix_error (e, _, _) ->
                          error_of_unix e
                      in
                      match created_or_existing with
                      | Error e -> Error e
                      | Ok (leaf_fd, created) -> (
                          try
                            let leaf_st =
                              Unix.fstat
                                (Obj.magic leaf_fd : Unix.file_descr)
                            in
                            let parent_st =
                              Unix.fstat
                                (Obj.magic parent : Unix.file_descr)
                            in
                            let object_dir =
                              object_registry parent_st leaf_st
                            in
                            (* Adopt ownership only on a live
                               lease: try-locking a peer marker
                               succeeds on a stale PID, blocks on
                               a live owner. *)
                            let owned =
                              created
                              ||
                              match
                                find_active_marker object_dir
                                  (fun owner ->
                                    try
                                      let fd =
                                        openat_flags (-100) owner
                                          (o_rdonly lor o_nofollow
                                           lor o_cloexec)
                                          0
                                      in
                                      let blocked =
                                        flock_excl fd true
                                      in
                                      close_fd fd;
                                      if blocked = 0 then None
                                      else Some (Ok ())
                                    with Unix.Unix_error (e, _, _) ->
                                      Some (Error e))
                              with
                              | Some (Ok ()) -> true
                              | Some (Error e) ->
                                  raise (Unix.Unix_error (e, "", ""))
                              | None -> false
                            in
                            let original_name =
                              if owned && not created then
                                match
                                  read_file (join object_dir "name")
                                with
                                | Some contents -> contents
                                | None ->
                                    raise
                                      (Unix.Unix_error
                                         (Unix.ENOENT, "", ""))
                              else name
                            in
                            let pid =
                              string_of_int (Unix.getpid ())
                            in
                            let marker_file = join marker_dir pid in
                            let placeholder =
                              if owned then
                                Some
                                  { name = original_name;
                                    parent_fd = parent;
                                    leaf_fd;
                                    lease_fd = None;
                                    object_dir
                                  }
                              else None
                            in
                            let registration =
                              { pid;
                                owned = placeholder;
                                marker_file;
                                marker_dir
                              }
                            in
                            registrations :=
                              registration :: !registrations;
                            (* Legacy readers look up the exact
                               "synthetic" marker by path. New
                               readers also require a live owner
                               of this specific object. *)
                            match placeholder with
                            | Some placeholder -> (
                                match ensure_registry object_dir with
                                | Error e -> Error e
                                | Ok () -> (
                                    let name_result =
                                      if created then
                                        match
                                          write_marker
                                            (join object_dir "name")
                                            name
                                        with
                                        | Ok fd ->
                                            close_fd fd;
                                            Ok ()
                                        | Error e -> Error e
                                      else Ok ()
                                    in
                                    match name_result with
                                    | Error e -> Error e
                                    | Ok () -> (
                                        match
                                          write_marker marker_file
                                            marker_synthetic
                                        with
                                        | Error e -> Error e
                                        | Ok lease ->
                                            ignore
                                              (flock_excl lease false);
                                            placeholder.lease_fd <-
                                              Some lease;
                                            let owner =
                                              join object_dir pid
                                            in
                                            (try Unix.unlink owner
                                             with
                                             | Unix.Unix_error _ ->
                                                 ());
                                            (try
                                               Unix.link marker_file
                                                 owner;
                                               Ok ()
                                             with
                                             | Unix.Unix_error
                                                 (e, _, _) ->
                                                 error_of_unix e))))
                            | None -> (
                                close_fd leaf_fd;
                                match
                                  write_marker marker_file
                                    marker_existing
                                with
                                | Ok fd ->
                                    close_fd fd;
                                    Ok ()
                                | Error e -> Error e)
                          with Unix.Unix_error (e, _, _) ->
                            error_of_unix e))))
        in
        let rec acquire = function
          | [] -> Ok (List.rev !registrations)
          | target :: rest -> (
              match acquire_one target with
              | Ok () -> acquire rest
              | Error e ->
                  Unix.close rollback_fd;
                  release_targets (List.rev !registrations);
                  Error e)
        in
        let result = acquire planned in
        (match result with
         | Ok _ -> Unix.close rollback_fd
         | Error _ -> ());
        result

(* linux_run_main.rs outer-stage sequence: register under the
   planning lock, then drop the lock before exec; cleanup after
   the child exits re-acquires it. [with_registrations] is that
   bracket for in-process callers. *)
let with_registrations ~registry_lock targets mounts f =
  match registry_lock with
  | None -> f []
  | Some lock_fd -> (
      match register_mounts targets mounts with
      | Error e ->
          close_fd lock_fd;
          Error e
      | Ok registrations ->
          close_fd lock_fd;
          let result = f registrations in
          cleanup_synthetic_mount_targets registrations;
          result)
