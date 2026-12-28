(* Daemon socket mount-alias discovery, live layer.

   Upstream: codex-rs/linux-sandbox/src/daemon_mounts.rs
   (DaemonMasks::inspect, MountInputs::read, check_mounts,
   mount_path, has_single_mount_path). Baseline: openai/codex
   HEAD 52baeae.

   Split out of Codex_linux_helper_mounts in differential fix
   round 3 so Codex_bwrap can run the live inspect on every plan
   (helper_mounts depends on bwrap, so the walk cannot live
   there and still be called from the planner). The pure
   check_mounts walk below is the round-6 transcription moved
   verbatim; Codex_linux_helper_mounts re-exports it unchanged
   for its existing consumers. The live layer opens the prepared
   daemon directory, reads device/filesystem/mount-id from the
   descriptor (fdinfo mnt_id first, statx MNT_ID fallback, as
   upstream), snapshots /proc/self/mountinfo, and runs the walk:
   ancestor bind-mount aliases join the mask set, direct
   directory/socket aliases and nested mounts reject startup
   with the upstream unsupported-host-mount wording.

   Residuals: DaemonMasks::inspect's previous-inputs cache reuse
   (MountPlanning::Reuse) is not threaded through the planner,
   so paths are recomputed per plan -- same result, no cache;
   io error rendering is the plain OS message, without Rust's
   " (os error N)" suffix. ococ has no mountinfo/alias code to
   reuse. *)

open Codex_sandbox_policy

(* Chunked read: /proc files report size 0, so in_channel_length
   cannot size the buffer (fdinfo/mountinfo). *)
let read_file_string path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    let n = input ic chunk 0 (Bytes.length chunk) in
    if n > 0 then begin
      Buffer.add_subbytes buf chunk 0 n;
      go ()
    end
  in
  go ();
  close_in ic;
  Buffer.contents buf

(* ---- daemon_mounts.rs: check_mounts (pure mount-table walk) ---- *)

type socket_filesystem = Btrfs | Other_filesystem

let daemon_mounts_invalid =
  "cannot establish app-server socket mount isolation"

(* mount_path: decode mountinfo octal escapes; must be absolute. *)
let mount_path encoded =
  let buf = Buffer.create (String.length encoded) in
  let rec go i =
    if i >= String.length encoded then Ok (Buffer.contents buf)
    else if encoded.[i] = '\\' then
      if i + 3 >= String.length encoded then
        Error "invalid mountinfo path escape"
      else
        match String.sub encoded (i + 1) 3 with
        | "040" -> Buffer.add_char buf ' '; go (i + 4)
        | "011" -> Buffer.add_char buf '\t'; go (i + 4)
        | "012" -> Buffer.add_char buf '\n'; go (i + 4)
        | "134" -> Buffer.add_char buf '\\'; go (i + 4)
        | _ -> Error "invalid mountinfo path escape"
    else begin
      Buffer.add_char buf encoded.[i];
      go (i + 1)
    end
  in
  match go 0 with
  | Error e -> Error e
  | Ok path ->
      if is_absolute path then Ok path
      else Error "mountinfo path is not absolute"

type mount_entry = {
  id : string;
  parent : string;
  device : string;
  root : string option; (* decoded, only on the socket filesystem *)
  destination : string;
}

(* Rust Path::strip_prefix is component-wise: "/a//b" under "/a"
   strips to "b", never "/b" (which Path::join would treat as an
   absolute replacement and lose the backing root), and "/a/b"
   under "/a/" strips to "b", never "".  Repeated separators and
   "." components in either spelling are normalized away, as
   Path::components does; ".." stays a literal component. *)
let strip_prefix path prefix =
  let path_abs, path_parts = path_components path in
  let prefix_abs, prefix_parts = path_components prefix in
  if path_abs <> prefix_abs then None
  else
    let rec go parts prefix =
      match (parts, prefix) with
      | rest, [] -> Some (String.concat "/" rest)
      | part :: parts, pre :: prefix when part = pre -> go parts prefix
      | _ -> None
    in
    go path_parts prefix_parts

(* PathBuf equality and BTreeSet<PathBuf> order are component-wise,
   not raw-string: "/a//b" = "/a/b", and "/a/b" sorts before
   "/a-b" because component "a" < "a-b". *)
let path_equal a b = path_components a = path_components b

let path_compare a b =
  let a_abs, a_parts = path_components a in
  let b_abs, b_parts = path_components b in
  match Bool.compare a_abs b_abs with
  | 0 -> List.compare String.compare a_parts b_parts
  | n -> n

let sort_uniq_paths paths =
  List.fold_left
    (fun acc path ->
      if List.exists (path_equal path) acc then acc else path :: acc)
    [] paths
  |> List.sort path_compare

let join_relative root relative =
  if relative = "" then root else join root relative

(* check_mounts: complete alias discovery over a mountinfo
   snapshot. Only the pure mount-table walk can be reused. *)
let daemon_check_mounts ~directory ~device ~filesystem ~mount_id ~mountinfo
    ~masked_root =
  let parse_lines =
    String.split_on_char '\n' mountinfo
    |> List.filter (fun line -> line <> "")
    |> List.fold_left
         (fun acc line ->
           match acc with
           | Error e -> Error e
           | Ok entries -> (
               let fields = String.split_on_char ' ' line in
               match fields with
               | id :: parent :: mount_device :: root :: destination :: rest ->
                   let rec fs_type = function
                     | "-" :: ty :: _ -> Some ty
                     | _ :: tl -> fs_type tl
                     | [] -> None
                   in
                   (* Upstream decodes the destination before looking
                     up the filesystem type, so its specific escape /
                     not-absolute wording wins over the generic
                     invalid wording. *)
                  (match mount_path destination with
                    | Error e -> Error e
                    | Ok destination -> (
                        match fs_type rest with
                        | Some ty ->
                            Ok
                              ((id, parent, mount_device, root, destination,
                                ty)
                               :: entries)
                        | None -> Error daemon_mounts_invalid))
               | _ -> Error daemon_mounts_invalid))
         (Ok [])
  in
  match parse_lines with
  | Error e -> Error e
  | Ok raw_rev -> (
      let raw = List.rev raw_rev in
      let selected =
        match mount_id with
        | None -> Ok None
        | Some wanted -> (
            let matching =
              List.filter (fun (id, _, _, _, _, _) -> id = wanted) raw
            in
            match matching with
            | [ ((_, _, mount_device, _, _, mount_fs) as entry) ] ->
                if
                  mount_device <> device
                  && not (filesystem = Btrfs && mount_fs = "btrfs")
                then Error daemon_mounts_invalid
                else Ok (Some entry)
            | _ -> Error daemon_mounts_invalid)
      in
      match selected with
      | Error e -> Error e
      | Ok selected_entry -> (
          (* Btrfs reports a per-subvolume st_dev, while mountinfo
             uses the superblock device. Only the verified
             descriptor's mount ID can authorize that mismatch.
             Retain both device identities when looking for
             aliases. *)
          let mount_device =
            match selected_entry with
            | Some (_, _, d, _, _, _) -> d
            | None -> device
          in
          let mounts_result =
            List.fold_left
              (fun acc (id, parent, candidate_device, root, destination, _) ->
                match acc with
                | Error e -> Error e
                | Ok entries ->
                    if candidate_device = device
                       || candidate_device = mount_device
                    then
                      match mount_path root with
                      | Ok root ->
                          Ok
                            ({ id; parent; device = candidate_device;
                               root = Some root; destination }
                             :: entries)
                      | Error e -> Error e
                    else
                      Ok
                        ({ id; parent; device = candidate_device;
                           root = None; destination }
                         :: entries))
              (Ok []) raw
          in
          match mounts_result with
          | Error e -> Error e
          | Ok mounts_rev -> (
              let mounts = List.rev mounts_rev in
              let location_result =
                match (mount_id, selected_entry) with
                | Some wanted, Some (sid, _, _, _, sdestination, _) -> (
                    let selected_mount =
                      List.find (fun m -> m.id = sid) mounts
                    in
                    match
                      ( selected_mount.root,
                        strip_prefix directory sdestination )
                    with
                    | Some root, Some relative ->
                        (* Follow the selected branch towards the
                           namespace root. Sibling mounts below this
                           branch are hidden; mounts above it cover
                           it. *)
                        let rec walk current visible_child visited =
                          match current with
                          | None -> Ok ()
                          | Some m ->
                              if List.mem m.id visited then
                                Error daemon_mounts_invalid
                              else if
                                List.exists
                                  (fun child ->
                                    child.id <> m.id
                                    && child.parent = m.id
                                    && path_starts_with directory
                                         child.destination
                                    && not
                                         (match visible_child with
                                          | Some visible ->
                                              path_starts_with
                                                child.destination visible
                                          | None -> false))
                                  mounts
                              then Error daemon_mounts_invalid
                              else if m.id = m.parent then Ok ()
                              else
                                walk
                                  (List.find_opt
                                     (fun p -> p.id = m.parent)
                                     mounts)
                                  (Some m.destination) (m.id :: visited)
                        in
                        (match walk (Some selected_mount) None [] with
                         | Error e -> Error e
                         | Ok () ->
                             Ok
                               ( join_relative root relative,
                                 Some (wanted, sdestination) ))
                    | _ -> Error daemon_mounts_invalid)
                | _ ->
                    (* Without a mount ID, require every possible
                       containing mount to agree on the backing
                       location, and do not assume any aliases are
                       hidden. *)
                    let locations =
                      List.filter_map
                        (fun m ->
                          match (m.root, strip_prefix directory m.destination)
                          with
                          | Some root, Some relative ->
                              Some (join_relative root relative)
                          | _ -> None)
                        mounts
                      |> sort_uniq_paths
                    in
                    (match locations with
                     | [ location ] -> Ok (location, None)
                     | _ -> Error daemon_mounts_invalid)
              in
              match location_result with
              | Error e -> Error e
              | Ok (location, containing_mount) ->
                  let mask_paths = ref [ directory ] in
                  let rec scan = function
                    | [] -> Ok (sort_uniq_paths (List.rev !mask_paths))
                    | m :: rest ->
                        (* Nested mounts can introduce another
                           filesystem (or an individual socket)
                           under the mask. *)
                        let nested =
                          (not (path_equal m.destination directory))
                          && path_starts_with m.destination directory
                        in
                        let alias =
                          match m.root with
                          | None -> None
                          | Some root -> (
                              match strip_prefix location root with
                              | Some relative ->
                                  Some
                                    ( join_relative m.destination relative,
                                      relative <> "" )
                              | None ->
                                  if path_starts_with root location then
                                    Some (m.destination, false)
                                  else None)
                        in
                        let exposed_alias =
                          match alias with
                          | None -> None
                          | Some (path, can_mask) ->
                              (* An ancestor's path beneath this
                                 mount is hidden by it. *)
                              let hidden =
                                match containing_mount with
                                | Some (cm_id, cm_dest) ->
                                    m.id <> cm_id
                                    && path_starts_with cm_dest m.destination
                                    && path_starts_with path cm_dest
                                | None -> false
                              in
                              if
                                path_starts_with path directory
                                || (match masked_root with
                                    | Some root ->
                                        path_starts_with path root
                                    | None -> false)
                                || hidden
                              then None
                              else Some (path, can_mask)
                        in
                        if
                          nested
                          || (match exposed_alias with
                              | Some (_, can_mask) -> not can_mask
                              | None -> false)
                        then
                          Error
                            (Printf.sprintf
                               "app-server socket directory has an unsupported host mount at %s; remove the bind-mount alias or nested mount before starting the sandbox"
                               m.destination)
                        else begin
                          (match exposed_alias with
                           | Some (path, _) ->
                               (* An alias of an ancestor exposes
                                  the whole directory, so apply the
                                  same mask there. *)
                               mask_paths := path :: !mask_paths
                           | None -> ());
                          scan rest
                        end
                  in
                  scan mounts)))

(* has_single_mount_path: use the file's mount identity for its own
   path or a missing child of a pinned directory. [mount_id] is
   read from /proc/self/fdinfo/<fd> (mnt_id:) upstream, falling
   back to statx MNT_ID. *)
(* Rust u64::from_str after str::trim: an optional leading '+',
   then ASCII digits only, no hex/underscore/negative spellings
   (OCaml int_of_string accepts all three, which would invent a
   mount id upstream never selects), overflow past u64 rejected.
   Trim covers the ASCII Pattern_White_Space fdinfo can carry. *)
let parse_mount_id text =
  let is_ws = function
    | ' ' | '\t' | '\n' | '\r' | '\011' | '\012' -> true
    | _ -> false
  in
  let n = String.length text in
  let lo = ref 0 and hi = ref (n - 1) in
  while !lo < n && is_ws text.[!lo] do
    incr lo
  done;
  while !hi >= !lo && is_ws text.[!hi] do
    decr hi
  done;
  let start = if !lo <= !hi && text.[!lo] = '+' then !lo + 1 else !lo in
  if start > !hi then None
  else
    let digits = String.sub text start (!hi - start + 1) in
    let rec all_digits i =
      i >= String.length digits
      || (digits.[i] >= '0' && digits.[i] <= '9' && all_digits (i + 1))
    in
    if not (all_digits 0) then None
    else
      (* Canonical decimal spelling, as u64 to_string renders it;
         leading zeros collapse, overflow past 2^64-1 rejects. *)
      let stripped =
        let rec skip i =
          if i < String.length digits - 1 && digits.[i] = '0' then
            skip (i + 1)
          else i
        in
        String.sub digits (skip 0) (String.length digits - skip 0)
      in
      if
        String.length stripped > 20
        || (String.length stripped = 20
            && stripped > "18446744073709551615")
      then None
      else Some stripped

let fdinfo_mount_id_of_text text =
  String.split_on_char '\n' text
  |> List.find_map (fun line ->
         (* Rust lines() strips a trailing CR. *)
         let line =
           let n = String.length line in
           if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
           else line
         in
         let prefix = "mnt_id:" in
         if
           String.length line >= String.length prefix
           && String.sub line 0 (String.length prefix) = prefix
         then
           (* find_map: an unparseable mnt_id line is skipped, the
              search continues with later lines. *)
           parse_mount_id
             (String.sub line (String.length prefix)
                (String.length line - String.length prefix))
         else None)

let fdinfo_mount_id fd =
  try
    fdinfo_mount_id_of_text
      (read_file_string (Printf.sprintf "/proc/self/fdinfo/%d" fd))
  with Sys_error _ -> None

(* ---- daemon_mounts.rs: MountInputs::read + inspect (live) ---- *)

(* Descriptor mount identity from sandbox_stubs.c:
   "major minor fstype statx_mnt_id" (fstype -1 when fstatfs
   fails, statx_mnt_id -1 when statx succeeds without the
   MNT_ID field or fails). *)
external fd_mount_identity : int -> string
  = "caml_codex_fd_mount_identity"

let btrfs_super_magic = 0x9123683e

type mount_inputs = {
  mi_path : string;
  mi_device : string; (* "major:minor" *)
  mi_filesystem : socket_filesystem;
  mi_mount_id : string option;
  mi_mountinfo : string;
  mi_masked_root : string option;
}

(* MountInputs::read: device + filesystem + mount id come from
   the opened descriptor, never from a path lookup that could
   race a remount; mountinfo is the current namespace table. *)
let read_mount_inputs ~fd ~path ~masked_root =
  try
    let identity = fd_mount_identity (Obj.magic fd : int) in
    match String.split_on_char ' ' identity with
    | [ major; minor; fstype; statx_mnt_id ] ->
        let filesystem =
          if int_of_string fstype = btrfs_super_magic then Btrfs
          else Other_filesystem
        in
        let mount_id =
          match fdinfo_mount_id (Obj.magic fd : int) with
          | Some id -> Some id
          | None ->
              if statx_mnt_id = "-1" then None else Some statx_mnt_id
        in
        Ok
          { mi_path = path;
            mi_device = major ^ ":" ^ minor;
            mi_filesystem = filesystem;
            mi_mount_id = mount_id;
            mi_mountinfo = read_file_string "/proc/self/mountinfo";
            mi_masked_root = masked_root }
    | _ -> Error daemon_mounts_invalid
  with
  | Unix.Unix_error (error, _, _) -> Error (Unix.error_message error)
  | Sys_error msg -> Error msg
  | Failure msg -> Error msg

let mount_inputs_paths inputs =
  daemon_check_mounts ~directory:inputs.mi_path
    ~device:inputs.mi_device ~filesystem:inputs.mi_filesystem
    ~mount_id:inputs.mi_mount_id ~mountinfo:inputs.mi_mountinfo
    ~masked_root:inputs.mi_masked_root

(* DaemonMasks::inspect over an already-prepared directory
   (prepare_shared_daemon_socket_directory is
   Codex_bwrap.prepare_daemon_socket_directory; it cannot be
   called from here without a module cycle). Returns the sorted
   mask path set: the directory plus every exposed ancestor
   alias. Unsupported host mounts are the upstream
   PermissionDenied wording from check_mounts. *)
let inspect_daemon_masks ~directory ~masked_root =
  match
    (try Ok (Unix.openfile directory [ Unix.O_RDONLY ] 0)
     with Unix.Unix_error (error, _, _) ->
       Error (Unix.error_message error))
  with
  | Error _ as e -> e
  | Ok fd ->
      let result =
        match read_mount_inputs ~fd ~path:directory ~masked_root with
        | Error _ as e -> e
        | Ok inputs -> mount_inputs_paths inputs
      in
      Unix.close fd;
      result

(* has_single_mount_path: use the file's mount identity for its
   own path or a missing child of a pinned directory. *)
let has_single_mount_path ~fd ~path =
  match read_mount_inputs ~fd ~path ~masked_root:None with
  | Error _ as e -> e
  | Ok inputs -> (
      match inputs.mi_mount_id with
      | None -> Error "cannot identify file mount"
      | Some _ -> (
          match mount_inputs_paths inputs with
          | Error _ as e -> e
          | Ok paths -> Ok (List.length paths = 1)))
