(* apply_patch sandbox FS semantics (tools side, round 9).
   Upstream: apply-patch/src/lib.rs (ApplyPatchOptions
   follow_symlinks default true; invocation.rs sets
   follow_symlinks=false for the verified-action path; every
   read/write/metadata/remove threads the flag through
   ReadFileOptions/WriteFileOptions/GetMetadataOptions),
   apply-patch/src/file_update.rs (derive_new_contents reads
   with follow_symlinks=true for the diff path),
   exec-server/src/sandboxed_file_system.rs (follow_symlinks
   false is forwarded as an explicit Some(false); true is
   omitted), exec-server/src/fs_sandbox.rs (sandboxed helper
   dispatch), exec-server/src/no_follow/{mod,unix,windows}.rs
   (BoundOutput: leaf validation, inherited stdout, multiple-
   link rejection, verify-before/after write, truncate only
   ordinary files), exec-server/src/local_file_system.rs.
   Parser/apply semantics stay in codex_apply_patch.ml; this
   module is the filesystem-object layer beneath them. No file
   is touched here: path classification and operation plans are
   transcribed over injected FS effects.
   ococ reuse: ococ apply_patch engine is reused unchanged in
   codex_apply_patch.ml; the no-follow sandbox FS layer has no
   ococ counterpart. *)

(* ---------- follow_symlinks plumbing ---------- *)

type apply_patch_options = { follow_symlinks : bool }

let default_options = { follow_symlinks = true }

(* invocation.rs verified action: the model-facing apply_patch
   path never follows symlinks. *)
let invocation_options = { follow_symlinks = false }

(* sandboxed_file_system.rs: only an explicit false is forwarded
   to the helper; true is the helper default and is omitted. *)
let forwarded_follow_symlinks options =
  if options.follow_symlinks then None else Some false

type fs_operation =
  | Fs_read_file_text
  | Fs_write_file
  | Fs_get_metadata
  | Fs_remove
  | Fs_create_directory

(* Every operation in lib.rs threads the same flag; there is no
   per-operation override. *)
let operation_follow_symlinks options _operation = options.follow_symlinks

(* file_update.rs derive_new_contents (unified-diff generation)
   always reads following symlinks, independent of the apply
   options. *)
let diff_read_follow_symlinks = true

(* ---------- path classification under no-follow ---------- *)

type path_kind =
  | Path_missing
  | Path_regular_file
  | Path_directory
  | Path_symlink_to_file
  | Path_symlink_to_directory
  | Path_symlink_dangling
  | Path_other

type access_decision =
  | Access_direct
  | Access_via_symlink_target
  | Access_rejected_symlink
  | Access_missing
  | Access_rejected_directory

(* With follow_symlinks=false a symlink leaf is never traversed:
   reads/writes/metadata see the link itself and patch targets
   that are symlinks are rejected rather than written through.
   Directories are rejected as patch file targets either way
   (ensure_not_directory). *)
let access_decision options kind =
  match kind with
  | Path_missing -> Access_missing
  | Path_directory -> Access_rejected_directory
  | Path_symlink_to_directory ->
      if options.follow_symlinks then Access_rejected_directory
      else Access_rejected_symlink
  | Path_symlink_to_file | Path_symlink_dangling ->
      if options.follow_symlinks then Access_via_symlink_target
      else Access_rejected_symlink
  | Path_regular_file | Path_other -> Access_direct

let ensure_not_directory options kind =
  match access_decision options kind with
  | Access_rejected_directory ->
      Error "path is a directory"
  | Access_rejected_symlink -> Error "path is a symlink"
  | Access_direct | Access_via_symlink_target | Access_missing -> Ok ()

(* Parent components: no-follow applies to the leaf; a symlinked
   parent directory is resolved by the sandbox helper's path
   containment check, not by the patch layer. *)
type containment_decision =
  | Contained
  | Escapes_workspace
  | Parent_symlink_escapes

let containment_decision ~normalized_inside ~parent_symlink_target_inside =
  if not normalized_inside then Escapes_workspace
  else if not parent_symlink_target_inside then Parent_symlink_escapes
  else Contained

(* ---------- per-hunk FS plan (lib.rs apply order) ---------- *)

type hunk_kind = Hunk_add | Hunk_delete | Hunk_update | Hunk_move

type fs_step =
  | Step_ensure_not_directory
  | Step_read_existing
  | Step_note_delta_support
  | Step_write_new_contents
  | Step_remove_source
  | Step_create_parent_directories

(* Add: parents created, target must not be a directory, then
   write. Delete: read (for the delta), then remove. Update:
   ensure, read, note delta exactness, write. Move: update at
   the destination, then remove the source. *)
let hunk_fs_steps = function
  | Hunk_add ->
      [
        Step_create_parent_directories;
        Step_ensure_not_directory;
        Step_write_new_contents;
      ]
  | Hunk_delete -> [ Step_read_existing; Step_remove_source ]
  | Hunk_update ->
      [
        Step_ensure_not_directory;
        Step_read_existing;
        Step_note_delta_support;
        Step_write_new_contents;
      ]
  | Hunk_move ->
      [
        Step_create_parent_directories;
        Step_ensure_not_directory;
        Step_read_existing;
        Step_write_new_contents;
        Step_remove_source;
      ]

(* Exactness/delta support is noted from the pre-write read;
   a missing or unreadable existing file makes the delta
   inexact rather than failing the patch. *)
let delta_exactness ~existing_readable = existing_readable

(* ---------- no_follow BoundOutput ---------- *)

(* Leaf validation happens on the raw path syntax before any
   normalization can discard directory markers. *)
let validate_output_leaf path =
  let leaf =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  if leaf = "" || leaf = "." || leaf = ".." then
    Error "output must name a file"
  else Ok leaf

type bound_destination =
  | Destination_path of string
  | Destination_stdout
  | Destination_stream

(* Inherited stdout (/dev/stdout and friends on unix) binds to
   the stream, not to a path that would be truncated. *)
let classify_output_destination path =
  match path with
  | "/dev/stdout" | "/proc/self/fd/1" -> Destination_stdout
  | "/dev/stderr" | "/proc/self/fd/2" | "/dev/null" -> Destination_stream
  | _ -> Destination_path path

(* Only ordinary path-based files are truncated, and only after
   re-verifying the bound file still matches the path and has a
   single link; the path is verified again after the write to
   detect a visible swap. *)
type bound_write_step =
  | Bound_verify_path
  | Bound_reject_multiple_links
  | Bound_truncate
  | Bound_write_all
  | Bound_verify_path_again

let bound_write_steps destination ~is_regular_file =
  match destination with
  | Destination_stdout | Destination_stream -> [ Bound_write_all ]
  | Destination_path _ ->
      [ Bound_verify_path ]
      @ (if is_regular_file then
           [ Bound_reject_multiple_links; Bound_truncate ]
         else [])
      @ [ Bound_write_all; Bound_verify_path_again ]

let reject_multiple_links ~link_count =
  if link_count > 1 then
    Error "output file has multiple hard links"
  else Ok ()

(* Windows metadata under no-follow reports is_symlink=false
   (the reparse point is resolved by the open itself); unix
   reports the lstat truth. *)
let metadata_is_symlink ~is_windows ~lstat_is_symlink =
  if is_windows then false else lstat_is_symlink

(* ---------- sandboxed helper dispatch ---------- *)

(* fs_sandbox.rs: when a sandbox context is present, FS
   operations route to the sandboxed helper process (pooled in
   codex_exec_server_transport.ml); without one they run against the
   local filesystem directly. A helper failure is an operation
   error, never a silent local fallback. *)
type fs_route = Route_local | Route_sandbox_helper

let fs_route ~has_sandbox_context =
  if has_sandbox_context then Route_sandbox_helper else Route_local

let helper_failure_is_error = true
