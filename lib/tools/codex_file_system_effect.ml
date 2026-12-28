(* Live file-system effects (differential fix round 10):
   executes the transcribed file-system bodies
   (Codex_file_system_body decisions reused unchanged)
   against the real filesystem.

   Upstream: file-system/src/find_up.rs (lexical
   ancestor-major/marker-minor probe order, buffered(256)
   result order = lexical order, NotFound miss, other
   errors per FindUpErrorPolicy, marker join error
   InvalidInput regardless of policy),
   file-system/src/nfs.rs (Linux statfs f_type ==
   NFS_SUPER_MAGIC, never opens the path),
   file-system/src/local_logs.rs (deferred OnceCell init:
   recursive create mode 0700 at creation only, open dir,
   try_lock_shared, dev/ino identity verify, failed init
   retryable, guard holds the lock fd),
   file-system/src/environment_accessor.rs (captured
   sandbox forwarding, cache key identity + sandbox value
   equality, watch_missing restricted/dead-weak gate).

   ococ reuse: copy-style only; Codex_file_system_body
   probe order/decision/verify/watch-gate functions and
   Codex_utils_path_body lexical helpers reused unchanged.
   No credential values anywhere. *)

module Body = Codex_file_system_body
module Path_body = Codex_utils_path_body

external statfs_type : string -> int64 = "codex_statfs_type"
external flock_shared_nb : Unix.file_descr -> bool
  = "codex_flock_shared_nb"

type io_error = { kind : string; message : string }

let io_error_of_unix (err, fn, arg) =
  let kind =
    match err with
    | Unix.ENOENT -> "NotFound"
    | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
    | Unix.EEXIST -> "AlreadyExists"
    | Unix.EINVAL -> "InvalidInput"
    | Unix.ENOTDIR -> "NotADirectory"
    | Unix.EISDIR -> "IsADirectory"
    | Unix.EWOULDBLOCK -> "WouldBlock"
    | _ -> "Other"
  in
  {
    kind;
    message =
      Printf.sprintf "%s%s: %s" fn
        (if arg = "" then "" else " " ^ arg)
        (Unix.error_message err);
  }

let protect f =
  try Ok (f ()) with
  | Unix.Unix_error (err, fn, arg) ->
      Error (io_error_of_unix (err, fn, arg))
  | Sys_error message -> Error { kind = "Other"; message }

(* ---- find_up.rs ---- *)

let ancestors_of start =
  let rec go path acc =
    let parent = Filename.dirname path in
    if parent = path then List.rev (path :: acc)
    else go parent (path :: acc)
  in
  go start []

(* Marker join: PathUri::join rejects absolute markers and
   markers escaping via .. as InvalidInput (the `?` before
   metadata, policy-independent).  Native join is lexical. *)
let marker_join ancestor marker =
  if Path_body.is_absolute_lexical marker then
    Error
      {
        kind = "InvalidInput";
        message =
          Printf.sprintf "marker path %s is absolute" marker;
      }
  else Ok (Filename.concat ancestor marker)

let find_nearest_ancestor_with_markers ~start ~markers ~policy =
  let ancestors = ancestors_of start in
  let probes = Body.find_up_probe_order ~ancestors ~markers in
  (* buffered(256) preserves lexical result order; a local
     sequential probe in the same order is observably
     identical (first hit / first propagated error wins). *)
  let results =
    List.map
      (fun (ancestor, marker) ->
        match marker_join ancestor marker with
        | Error e -> (ancestor, Body.Probe_marker_path_error e.message)
        | Ok path -> (
            match protect (fun () -> Unix.stat path) with
            | Ok _ -> (ancestor, Body.Probe_hit)
            | Error { kind = "NotFound"; _ } ->
                (ancestor, Body.Probe_not_found)
            | Error e -> (ancestor, Body.Probe_error e.message)))
      probes
  in
  match Body.find_up_decision ~policy results with
  | Ok found -> Ok found
  | Error message ->
      (* Marker-path errors are InvalidInput (the `?` before
         metadata); propagated metadata errors are Other. *)
      let kind =
        if
          List.exists
            (fun (_, result) ->
              match result with
              | Body.Probe_marker_path_error e -> e = message
              | _ -> false)
            results
        then "InvalidInput"
        else "Other"
      in
      Error { kind; message }

(* ---- nfs.rs ---- *)

let is_nfs path =
  protect (fun () ->
      Body.is_nfs_linux
        ~f_type:(Int64.to_int (statfs_type path)))

(* ---- local_logs.rs ---- *)

type local_logs_dir = {
  path : string;
  mutable lock_fd : Unix.file_descr option;
  mutable initialized : bool;
}

let local_logs_new path =
  { path; lock_fd = None; initialized = false }

let local_logs_path dir = dir.path

let mkdir_recursive_mode path mode =
  let rec go dir =
    if dir = "" || dir = "." then ()
    else if Sys.file_exists dir then ()
    else begin
      go (Filename.dirname dir);
      try Unix.mkdir dir mode
      with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go path

let local_logs_initialize dir =
  if dir.initialized then Ok ()
  else
    (* get_or_try_init: a failed attempt stays retryable,
       so [initialized] is set only on success. *)
    match
      protect (fun () ->
          mkdir_recursive_mode dir.path
            Body.local_logs_create_mode_unix;
          let fd =
            Unix.openfile dir.path [ Unix.O_RDONLY ] 0
          in
          (try
             if not (flock_shared_nb fd) then
               raise
                 (Unix.Unix_error
                    (Unix.EWOULDBLOCK, "flock", dir.path));
             let locked = Unix.fstat fd in
             let current = Unix.stat dir.path in
             let decision =
               Body.local_logs_verify
                 ~locked_is_dir:
                   (locked.Unix.st_kind = Unix.S_DIR)
                 ~locked_dev_ino:
                   (locked.Unix.st_dev, locked.Unix.st_ino)
                 ~current_dev_ino:
                   (current.Unix.st_dev, current.Unix.st_ino)
             in
             match decision with
             | Body.Logs_ready -> fd
             | _ ->
                 raise
                   (Unix.Unix_error
                      ( Unix.ENOENT,
                        Body.local_logs_changed_message,
                        "" ))
           with exn ->
             Unix.close fd;
             raise exn))
    with
    | Ok fd ->
        dir.lock_fd <- Some fd;
        dir.initialized <- true;
        Ok ()
    | Error e -> Error e

let local_logs_close dir =
  (match dir.lock_fd with
   | Some fd -> (try Unix.close fd with _ -> ())
   | None -> ());
  dir.lock_fd <- None;
  dir.initialized <- false

(* ---- environment_accessor.rs ---- *)

(* A local filesystem object: identity token stands in for
   the Arc<dyn ExecutorFileSystem> pointer; the weak flag
   models Weak upgrade failure after the fs is dropped. *)
type local_file_system = {
  fs_id : int;
  mutable alive : bool;
  watch_missing_fn :
    (string list -> string option -> (unit -> bool) option) option;
}

let next_fs_id = ref 0

let local_file_system ?watch_missing_fn () =
  incr next_fs_id;
  { fs_id = !next_fs_id; alive = true; watch_missing_fn }

let drop_file_system fs = fs.alive <- false

type environment_accessor = {
  fs : local_file_system;
  key : Body.environment_access_key;
  has_full_disk_read : bool;
}

let accessor_new fs ~sandbox ~has_full_disk_read =
  {
    fs;
    key =
      { Body.fs_identity = fs.fs_id; key_sandbox = Some sandbox };
    has_full_disk_read;
  }

let accessor_unrestricted fs =
  {
    fs;
    key = { Body.fs_identity = fs.fs_id; key_sandbox = None };
    has_full_disk_read = true;
  }

let accessor_cache_key accessor = accessor.key

let accessor_watch_missing accessor ~missing ~present =
  let decision =
    Body.watch_forward_decision ~sandbox:accessor.key.key_sandbox
      ~fs_alive:accessor.fs.alive
      ~has_full_disk_read:accessor.has_full_disk_read
  in
  match decision with
  | Body.Watch_none_restricted | Body.Watch_none_fs_dropped ->
      Ok None
  | Body.Watch_forward -> (
      match accessor.fs.watch_missing_fn with
      | None -> Ok None
      | Some watch -> Ok (watch missing present))

(* Forwarded operations: the captured sandbox travels with
   the accessor (key.key_sandbox); the local filesystem
   itself performs direct access, as upstream's
   LocalFileSystem does when no sandbox helper applies. *)

let accessor_canonicalize _accessor path =
  protect (fun () -> Unix.realpath path)

let read_file_bytes path =
  let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
  let buffer = Buffer.create 8192 in
  let chunk = Bytes.create 8192 in
  let rec go () =
    let read = Unix.read fd chunk 0 (Bytes.length chunk) in
    if read > 0 then begin
      Buffer.add_subbytes buffer chunk 0 read;
      go ()
    end
  in
  (try go ()
   with exn ->
     Unix.close fd;
     raise exn);
  Unix.close fd;
  Buffer.contents buffer

let accessor_read_file _accessor path =
  protect (fun () -> read_file_bytes path)

let accessor_read_file_text accessor path =
  match accessor_read_file accessor path with
  | Error e -> Error e
  | Ok bytes ->
      if Body.read_text_decision ~utf8_ok:(String.is_valid_utf_8 bytes)
         = `Ok
      then Ok bytes
      else
        Error
          {
            kind = "InvalidData";
            message = "stream did not contain valid UTF-8";
          }

let write_file_bytes path contents =
  let fd =
    Unix.openfile path
      [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
      0o644
  in
  let bytes = Bytes.of_string contents in
  let rec go offset =
    if offset < Bytes.length bytes then
      let written =
        Unix.write fd bytes offset (Bytes.length bytes - offset)
      in
      go (offset + written)
  in
  (try go 0
   with exn ->
     Unix.close fd;
     raise exn);
  Unix.close fd

let accessor_write_file _accessor path contents =
  protect (fun () -> write_file_bytes path contents)

let accessor_create_directory _accessor path ~recursive =
  protect (fun () ->
      if recursive then mkdir_recursive_mode path 0o777
      else Unix.mkdir path 0o777)

let metadata_of_stat (st : Unix.stats) : Body.file_metadata =
  {
    Body.is_directory = st.Unix.st_kind = Unix.S_DIR;
    is_file = st.Unix.st_kind = Unix.S_REG;
    is_symlink = st.Unix.st_kind = Unix.S_LNK;
    size = Int64.of_int st.Unix.st_size;
    (* st_ctime is inode-change time, not birth time;
       upstream fills created_at_ms from birthtime and
       falls back to 0 when unavailable. *)
    created_at_ms = 0L;
    modified_at_ms = Int64.of_float (st.Unix.st_mtime *. 1000.0);
  }

let accessor_get_metadata _accessor path ~follow_symlinks =
  protect (fun () ->
      metadata_of_stat
        (if follow_symlinks then Unix.stat path
         else Unix.lstat path))

let accessor_get_metadata_batch accessor paths ~follow_symlinks =
  (* metadata_batch fallback: individual calls, input
     order, per-path errors preserved, outer always Ok. *)
  Ok
    (List.map
       (fun path ->
         accessor_get_metadata accessor path ~follow_symlinks)
       paths)

let accessor_read_directory _accessor path =
  protect (fun () ->
      Sys.readdir path |> Array.to_list
      |> List.map (fun name ->
             let st = Unix.lstat (Filename.concat path name) in
             {
               Body.file_name = name;
               entry_is_directory = st.Unix.st_kind = Unix.S_DIR;
               entry_is_file = st.Unix.st_kind = Unix.S_REG;
             }))

let accessor_remove _accessor path ~recursive ~force =
  let rec remove path =
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        if recursive then begin
          Array.iter
            (fun name -> remove (Filename.concat path name))
            (Sys.readdir path);
          Unix.rmdir path
        end
        else Unix.rmdir path
    | _ -> Unix.unlink path
  in
  match protect (fun () -> remove path) with
  | Error { kind = "NotFound"; _ } when force -> Ok ()
  | result -> result

let accessor_copy _accessor ~source ~destination ~recursive =
  let rec copy source destination =
    match (Unix.lstat source).Unix.st_kind with
    | Unix.S_DIR when recursive ->
        (try Unix.mkdir destination 0o777
         with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
        Array.iter
          (fun name ->
            copy (Filename.concat source name)
              (Filename.concat destination name))
          (Sys.readdir source)
    | Unix.S_LNK ->
        let target = Unix.readlink source in
        (try Unix.unlink destination with _ -> ());
        Unix.symlink target destination
    | _ -> write_file_bytes destination (read_file_bytes source)
  in
  protect (fun () -> copy source destination)
