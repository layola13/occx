(* file-system crate body, round 19 (tools side).
   Semantic transcription of upstream codex-rs
   file-system/src/{lib,environment_accessor,find_up,
   local_logs,metadata_batch,nfs,
   exec_permission_profile_serde}.rs -- full body
   beyond the round-18 decision layer in
   Codex_timing_terminal_detection_body (walk caps /
   find-up / nfs / sandbox-context approximations
   there are superseded by the exact rules here;
   that module is left unchanged per stock rule).
   Pure shapes + decisions over injected filesystem
   results; no fs effect, spawn or network here
   (hard rule to 2026-12-24 07:36 CST).
   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_utils_path_body lexical helpers,
   Codex_json for serde field shapes, and the
   round-18 walk constants reused unchanged where
   identical.  Permission-profile inner types belong
   to the protocol line; here they are opaque tags
   with exact serde tagging/skip rules. *)
module Path_body = Codex_utils_path_body
module Adjacent = Codex_timing_terminal_detection_body
let starts_with = Path_body.starts_with
let ends_with = Path_body.ends_with

(* ============================================================ *)
(* lib.rs constants + option/metadata shapes                    *)
(* ============================================================ *)
let file_read_chunk_size = Adjacent.file_read_chunk_size
let file_write_chunk_size = Adjacent.file_write_chunk_size
let max_walk_depth = Adjacent.max_walk_depth
let max_walk_directories = Adjacent.max_walk_directories
let max_walk_entries = Adjacent.max_walk_entries
let max_walk_response_bytes = Adjacent.max_walk_response_bytes
let walk_response_item_overhead_bytes =
  Adjacent.walk_response_item_overhead_bytes
(* follow_symlinks defaults true for read/write/
   metadata options (derived Default would be false;
   each impl is explicit).  Create/remove/copy
   options have no Default impl upstream. *)
type read_file_options = { read_follow_symlinks : bool }
type write_file_options = { write_follow_symlinks : bool }
type get_metadata_options = { metadata_follow_symlinks : bool }
let default_read_file_options = { read_follow_symlinks = true }
let default_write_file_options = { write_follow_symlinks = true }
let default_get_metadata_options =
  { metadata_follow_symlinks = true }
type create_directory_options = {
  create_recursive : bool;
  create_follow_symlinks : bool;
}
type remove_options = {
  remove_recursive : bool;
  remove_force : bool;
  remove_follow_symlinks : bool;
}
type copy_options = { copy_recursive : bool }
(* FileMetadata serde camelCase, all fields always
   present: isDirectory isFile isSymlink size
   createdAtMs modifiedAtMs. *)
type file_metadata = {
  is_directory : bool;
  is_file : bool;
  is_symlink : bool;
  size : int64;
  created_at_ms : int64;
  modified_at_ms : int64;
}
let file_metadata_fields m =
  [ ("isDirectory", string_of_bool m.is_directory);
    ("isFile", string_of_bool m.is_file);
    ("isSymlink", string_of_bool m.is_symlink);
    ("size", Int64.to_string m.size);
    ("createdAtMs", Int64.to_string m.created_at_ms);
    ("modifiedAtMs", Int64.to_string m.modified_at_ms) ]
(* ReadDirectoryEntry has no serde derive upstream
   (internal only), unlike FileMetadata. *)
type read_directory_entry = {
  file_name : string;
  entry_is_directory : bool;
  entry_is_file : bool;
}
(* WalkOptions camelCase; pruneHiddenDirectories
   default false + skip when false.  Hidden dirs are
   returned but not traversed when pruning. *)
type walk_options = {
  walk_max_depth : int;
  walk_max_directories : int;
  walk_max_entries : int;
  follow_directory_symlinks : bool;
  prune_hidden_directories : bool;
}
let walk_options_fields o =
  [ ("maxDepth", string_of_int o.walk_max_depth);
    ("maxDirectories", string_of_int o.walk_max_directories);
    ("maxEntries", string_of_int o.walk_max_entries);
    ( "followDirectorySymlinks",
      string_of_bool o.follow_directory_symlinks ) ]
  @ (if o.prune_hidden_directories then
       [ ("pruneHiddenDirectories", "true") ]
     else [])
let is_hidden_dir_name name = starts_with name "."
let walk_traverse_dir ~name ~prune_hidden =
  not (prune_hidden && is_hidden_dir_name name)
(* WalkEntryKind is only Directory|File (symlinks
   resolve to their target kind / errors, no
   Symlink variant -- correcting round-18 shape);
   camelCase values "directory"/"file". *)
type walk_entry_kind = Walk_directory | Walk_file
let walk_entry_kind_name = function
  | Walk_directory -> "directory"
  | Walk_file -> "file"
type walk_entry = { entry_path : string; kind : walk_entry_kind }
type walk_error = { error_path : string; message : string }
type walk_outcome = {
  entries : walk_entry list;
  errors : walk_error list;
  truncated : bool;
}
let empty_walk_outcome =
  { entries = []; errors = []; truncated = false }

(* ============================================================ *)
(* Exec* permission shapes (serde tagging exact)                *)
(* ============================================================ *)
(* ExecFileSystemPath: tag=type snake_case:
   {"type":"path","path":<uri>} /
   {"type":"glob_pattern","pattern":...} /
   {"type":"special","value":<special>}.  Lossless
   From both ways with protocol FileSystemPath. *)
type exec_file_system_path =
  | Exec_path of string
  | Exec_glob_pattern of string
  | Exec_special of string (* special tag, protocol-owned *)
let exec_path_type_tag = function
  | Exec_path _ -> "path"
  | Exec_glob_pattern _ -> "glob_pattern"
  | Exec_special _ -> "special"
let exec_path_is_project_roots = function
  | Exec_special "project_roots" -> true
  | _ -> false
(* ExecFileSystemSandboxEntry: path/access always,
   missingPathBehavior skip when None. *)
type exec_sandbox_entry = {
  entry_path : exec_file_system_path;
  access : string; (* FileSystemAccessMode tag *)
  missing_path_behavior : string option;
}
let exec_entry_has_missing_behavior e =
  e.missing_path_behavior <> None
(* ExecManagedFileSystemPermissions tag=type:
   restricted{entries, globScanMaxDepth?} |
   unrestricted.  glob depth is NonZeroUsize: zero
   is unrepresentable / rejected on deserialize. *)
type exec_managed_permissions =
  | Exec_restricted of {
      entries : exec_sandbox_entry list;
      glob_scan_max_depth : int option;
    }
  | Exec_unrestricted
let glob_scan_max_depth_valid = function
  | None -> true
  | Some n -> n > 0
(* ExecPermissionProfile tag=type:
   managed{file_system, network} | disabled |
   external{network}.  Field names inside variants
   stay snake_case (no rename_all on the enum). *)
type exec_permission_profile =
  | Exec_managed of {
      file_system : exec_managed_permissions;
      network : string;
    }
  | Exec_disabled
  | Exec_external of { network : string }
let exec_profile_type_tag = function
  | Exec_managed _ -> "managed"
  | Exec_disabled -> "disabled"
  | Exec_external _ -> "external"
(* exec_permission_profile_serde: serialize =
   ExecPermissionProfile::from(clone), deserialize
   = map back; i.e. sandbox context permissions
   travel as executor file URIs, not legacy native
   paths.  Round trip is identity on the profile. *)
let exec_serde_is_uri_form = true
(* WindowsSandboxSelection kebab-case, default
   disabled; MXC has no WindowsSandboxLevel source
   (From level covers disabled/restricted-token/
   elevated only) -- selection is a superset. *)
type windows_sandbox_selection =
  | Selection_disabled
  | Selection_restricted_token
  | Selection_elevated
  | Selection_mxc
let windows_selection_name = function
  | Selection_disabled -> "disabled"
  | Selection_restricted_token -> "restricted-token"
  | Selection_elevated -> "elevated"
  | Selection_mxc -> "mxc"
let selection_of_level = function
  | "disabled" -> Some Selection_disabled
  | "restricted-token" -> Some Selection_restricted_token
  | "elevated" -> Some Selection_elevated
  | _ -> None

(* ============================================================ *)
(* FileSystemSandboxContext + wire form                         *)
(* ============================================================ *)
type fs_sandbox_context = {
  permissions : exec_permission_profile;
  sandbox_override : string; (* "no_override" = default *)
  cwd : string; (* PathUri *)
  workspace_roots : string list;
  user_home_dir : string option;
  temporary_directories : string list option;
  windows_sandbox_selection : windows_sandbox_selection;
  windows_sandbox_proxy_settings_mode : string option;
  use_legacy_landlock : bool;
}
(* from_permission_profile: workspace_roots=[cwd],
   no override, no home/tmp, windows disabled, no
   proxy mode, legacy landlock false. *)
let context_from_permission_profile ~permissions ~cwd =
  { permissions;
    sandbox_override = "no_override";
    cwd;
    workspace_roots = [ cwd ];
    user_home_dir = None;
    temporary_directories = None;
    windows_sandbox_selection = Selection_disabled;
    windows_sandbox_proxy_settings_mode = None;
    use_legacy_landlock = false }
(* Serde field order + skips (camelCase, legacy
   windowsSandboxLevel name retained):
   permissions, sandboxOverride? (skip no-override),
   cwd, workspaceRoots? (skip empty), userHomeDir?,
   temporaryDirectories?, windowsSandboxLevel
   (always), windowsSandboxProxySettingsMode?,
   useLegacyLandlock (default false, always sent). *)
let context_field_names ctx =
  [ "permissions" ]
  @ (if ctx.sandbox_override = "no_override" then []
     else [ "sandboxOverride" ])
  @ [ "cwd" ]
  @ (if ctx.workspace_roots = [] then []
     else [ "workspaceRoots" ])
  @ (match ctx.user_home_dir with
     | Some _ -> [ "userHomeDir" ]
     | None -> [])
  @ (match ctx.temporary_directories with
     | Some _ -> [ "temporaryDirectories" ]
     | None -> [])
  @ [ "windowsSandboxLevel" ]
  @ (match ctx.windows_sandbox_proxy_settings_mode with
     | Some _ -> [ "windowsSandboxProxySettingsMode" ]
     | None -> [])
  @ [ "useLegacyLandlock" ]
(* should_read/write: negation of full-disk access
   for the cwd's inferred path convention (policy
   evaluation itself is protocol-line; the
   convention comes from cwd, not host). *)
let should_read_from_sandbox ~has_full_disk_read = not has_full_disk_read
let should_write_into_sandbox ~has_full_disk_write =
  not has_full_disk_write
let windows_sandbox_is_requested ctx =
  ctx.windows_sandbox_selection <> Selection_disabled
(* validate_file_system_paths_for_current_host: only
   Managed+Restricted Path entries checked, in
   order, first failure wins; error kind preserved,
   message "invalid sandbox permission path URI:
   <error>".  Glob/special entries unchecked. *)
let invalid_sandbox_path_message error =
  "invalid sandbox permission path URI: " ^ error
let validate_paths_decision ~profile ~path_results =
  match profile with
  | Exec_managed { file_system = Exec_restricted _; _ } ->
      let rec go = function
        | [] -> Ok ()
        | Ok () :: rest -> go rest
        | Error e :: _ -> Error (invalid_sandbox_path_message e)
      in
      go path_results
  | _ -> Ok ()
(* policy_context borrows cwd/roots/home/tmp only. *)
type policy_context = {
  policy_cwd : string;
  policy_workspace_roots : string list;
  policy_user_home_dir : string option;
  policy_temporary_directories : string list option;
}
let policy_context_of ctx =
  { policy_cwd = ctx.cwd;
    policy_workspace_roots = ctx.workspace_roots;
    policy_user_home_dir = ctx.user_home_dir;
    policy_temporary_directories = ctx.temporary_directories }
(* Wire form: permissions in exec form; legacy cwd +
   workspaceRoots sent ONLY when legacy_needs_cwd;
   policyContext always sent by new clients with
   cwd=Some + roots.  legacy_needs_cwd: Managed
   Restricted with a glob that fails LegacyAppPath
   -> URI conversion under cwd convention (or no
   convention at all), or a project_roots special.
   Path/other-special entries never need it;
   unrestricted/disabled/external never. *)
type wire_context = {
  wire_permissions : exec_permission_profile;
  wire_sandbox_override : string;
  wire_cwd : string option;
  wire_policy_cwd : string option option;
    (* None = no policyContext; Some None = present, no cwd *)
  wire_policy_roots : string list;
  wire_workspace_roots : string list;
  wire_user_home_dir : string option;
  wire_temporary_directories : string list option;
  wire_windows_selection : windows_sandbox_selection;
  wire_proxy_mode : string option;
  wire_use_legacy_landlock : bool;
}
let legacy_needs_cwd ~profile ~glob_convertible =
  match profile with
  | Exec_managed
      { file_system = Exec_restricted { entries; _ }; _ } ->
      List.exists
        (fun e ->
          match e.entry_path with
          | Exec_glob_pattern pattern ->
              not (glob_convertible pattern)
          | Exec_special _ ->
              exec_path_is_project_roots e.entry_path
          | Exec_path _ -> false)
        entries
  | _ -> false
let wire_of_context ctx ~glob_convertible =
  let needs =
    legacy_needs_cwd ~profile:ctx.permissions
      ~glob_convertible
  in
  { wire_permissions = ctx.permissions;
    wire_sandbox_override = ctx.sandbox_override;
    wire_cwd = (if needs then Some ctx.cwd else None);
    wire_policy_cwd = Some (Some ctx.cwd);
    wire_policy_roots = ctx.workspace_roots;
    wire_workspace_roots =
      (if needs then ctx.workspace_roots else []);
    wire_user_home_dir = ctx.user_home_dir;
    wire_temporary_directories = ctx.temporary_directories;
    wire_windows_selection = ctx.windows_sandbox_selection;
    wire_proxy_mode =
      ctx.windows_sandbox_proxy_settings_mode;
    wire_use_legacy_landlock = ctx.use_legacy_landlock }
(* Wire cwd(): policyContext.cwd wins, falls back
   to legacy cwd (both when policyContext present
   but cwd None, and when absent). *)
let wire_cwd_of wire =
  match wire.wire_policy_cwd with
  | Some (Some cwd) -> Some cwd
  | Some None -> wire.wire_cwd
  | None -> wire.wire_cwd
(* requires_cwd (executor side, DIFFERENT rule from
   legacy_needs_cwd): relative glob pattern by host
   Path::is_absolute, or project_roots special.
   An absolute-but-unconvertible glob needs legacy
   cwd on send yet requires_cwd=false on receipt. *)
let wire_requires_cwd ~profile ~glob_is_absolute =
  match profile with
  | Exec_managed
      { file_system = Exec_restricted { entries; _ }; _ } ->
      List.exists
        (fun e ->
          match e.entry_path with
          | Exec_glob_pattern pattern ->
              not (glob_is_absolute pattern)
          | Exec_special _ ->
              exec_path_is_project_roots e.entry_path
          | Exec_path _ -> false)
        entries
  | _ -> false
(* into_context(cwd): roots from policyContext when
   present (even if empty), else legacy roots;
   cwd is the executor-resolved argument, not the
   wire cwd. *)
let context_of_wire wire ~cwd =
  { permissions = wire.wire_permissions;
    sandbox_override = wire.wire_sandbox_override;
    cwd;
    workspace_roots =
      (match wire.wire_policy_cwd with
       | Some _ -> wire.wire_policy_roots
       | None -> wire.wire_workspace_roots);
    user_home_dir = wire.wire_user_home_dir;
    temporary_directories = wire.wire_temporary_directories;
    windows_sandbox_selection = wire.wire_windows_selection;
    windows_sandbox_proxy_settings_mode = wire.wire_proxy_mode;
    use_legacy_landlock = wire.wire_use_legacy_landlock }

(* ============================================================ *)
(* ExecutorFileSystem trait surface + defaults                  *)
(* ============================================================ *)
(* Required ops (sandbox arg on every one):
   canonicalize, read_file, read_file_stream,
   write_file, create_directory, get_metadata,
   read_directory, walk, remove, copy.
   Defaulted: watch_missing -> Ok(None);
   write_file_stream -> Unsupported "filesystem does
   not support streaming writes" WITHOUT consuming
   input; read_file_text = read + UTF-8 (InvalidData
   on bad UTF-8); get_metadata_batch -> Unsupported
   (bare kind, no message). *)
let executor_required_ops =
  [ "canonicalize"; "read_file"; "read_file_stream";
    "write_file"; "create_directory"; "get_metadata";
    "read_directory"; "walk"; "remove"; "copy" ]
let executor_default_ops =
  [ "watch_missing"; "write_file_stream"; "read_file_text";
    "get_metadata_batch" ]
let streaming_write_unsupported_message =
  "filesystem does not support streaming writes"
(* write_file_stream contract: chunks nonempty and
   <= 1MiB; returns bytes written after close;
   parents must exist; failure/cancel may leave
   truncated/partial target; cancel is best-effort
   (in-flight write may still modify, drop does not
   wait); remote may buffer whole input for old
   executors. *)
let write_chunk_valid ~len =
  len > 0 && len <= file_write_chunk_size
let read_chunk_valid ~len = len <= file_read_chunk_size
(* watch_missing contract: unsandboxed observation,
   every missing absent + present (if given) exists;
   change/disconnect/supersession completes the
   receiver; unsupported/unverifiable -> None. *)
type watch_observation = {
  missing : string list;
  present : string option;
}
(* read_file_text error mapping. *)
let read_text_decision ~utf8_ok =
  if utf8_ok then `Ok else `Invalid_data

(* ============================================================ *)
(* find_up.rs                                                   *)
(* ============================================================ *)
let find_up_max_concurrent_probes = 256
type find_up_error_policy = Propagate | Ignore
(* Probe sequence is lexical: ancestor-major,
   marker-minor (all markers at start, then parent,
   ...), generated lazily; buffered(256) keeps
   results in probe order, so the FIRST success in
   lexical order wins even though probes run
   concurrently.  Marker path construction error
   (URI join) propagates as InvalidInput regardless
   of policy -- it is `?` before metadata. *)
let find_up_probe_order ~ancestors ~markers =
  List.concat
    (List.map
       (fun ancestor ->
         List.map (fun marker -> (ancestor, marker)) markers)
       ancestors)
type probe_result =
  | Probe_hit
  | Probe_not_found
  | Probe_error of string
  | Probe_marker_path_error of string
(* Per-probe: metadata Ok -> hit; NotFound -> miss;
   other error -> Propagate: Err, Ignore: miss.
   Stream consumption: first hit returns, first
   propagated error returns (later probes dropped). *)
let find_up_decision ~policy results =
  let rec go = function
    | [] -> Ok None
    | (ancestor, Probe_hit) :: _ -> Ok (Some ancestor)
    | (_, Probe_not_found) :: rest -> go rest
    | (_, Probe_marker_path_error e) :: _ -> Error e
    | (_, Probe_error e) :: rest ->
        (match policy with
         | Propagate -> Error e
         | Ignore -> go rest)
  in
  go results
(* Native variant: ancestors/markers stay native
   until each probe path converts via from_abs_path
   (opaque fallback preserved); URI variant joins
   on the URI (can fail InvalidInput).  Both use
   default GetMetadataOptions (follow symlinks). *)
let find_up_probe_options_follow_symlinks = true

(* ============================================================ *)
(* metadata_batch.rs                                            *)
(* ============================================================ *)
let metadata_max_concurrent_probes = 256
let max_metadata_batch_probes = 1024
let max_metadata_batch_bytes = 1024 * 1024
(* metadata_batch_fits: count <= 1024 AND sum of
   PathUri Display lengths <= 1MiB, checked_add
   overflow-safe, short-circuits past the cap. *)
let metadata_batch_fits ~path_display_lens =
  List.length path_display_lens <= max_metadata_batch_probes
  &&
  let rec go total = function
    | [] -> true
    | len :: rest ->
        let total = total + len in
        total <= max_metadata_batch_bytes && go total rest
  in
  go 0 path_display_lens
(* resolve_metadata_batch: individual get_metadata
   calls, buffered(256), results in input order,
   per-path errors preserved (outer io::Result is
   always Ok in this fallback). *)
let resolve_metadata_batch_order n =
  List.init n (fun i -> i)

(* ============================================================ *)
(* nfs.rs                                                       *)
(* ============================================================ *)
(* Linux: statfs f_type == NFS_SUPER_MAGIC.
   macOS: f_fstypename starts with "nfs\0" (fixed
   NUL-terminated field; "nfs4"-style names without
   the NUL do NOT match).  Other platforms: false.
   Never opens the file (POSIX lock release risk). *)
let nfs_super_magic_linux = 0x6969
let is_nfs_linux ~f_type = f_type = nfs_super_magic_linux
let is_nfs_macos ~fstypename =
  starts_with fstypename "nfs\000"
let is_nfs_other_platform = false

(* ============================================================ *)
(* local_logs.rs                                                *)
(* ============================================================ *)
(* LocalLogsDir: new() touches nothing; clones
   share OnceCell init; initialize creates
   recursively (unix mode 0700 at creation only,
   existing permissions preserved, never restored),
   then unix: open dir, try_lock_shared, verify
   locked (dev,ino) == current path (dev,ino) and
   is_dir, else NotFound "log directory changed
   during initialization".  Failed init stays
   retryable (get_or_try_init); spawn_blocking join
   error -> io::Error::other.  Guard must outlive
   log connections (must_use). *)
let local_logs_create_mode_unix = 0o700
let local_logs_changed_message =
  "log directory changed during initialization"
type local_logs_init_decision =
  | Logs_ready
  | Logs_retryable_error of string
  | Logs_changed_during_init
let local_logs_verify ~locked_is_dir ~locked_dev_ino
    ~current_dev_ino =
  if locked_is_dir && locked_dev_ino = current_dev_ino then
    Logs_ready
  else Logs_changed_during_init

(* ============================================================ *)
(* environment_accessor.rs                                      *)
(* ============================================================ *)
(* EnvironmentAccess: every ExecutorFileSystem op
   minus the sandbox argument (captured), plus
   cache_key and watch_missing (default Ok None).
   Callers cannot extract the fs or choose another
   sandbox; returned data/keys/streams/watches may
   outlive the accessor.  read_file_text via ext
   trait, InvalidData on bad UTF-8. *)
let environment_access_ops =
  "cache_key" :: executor_required_ops
  @ [ "watch_missing"; "write_file_stream";
      "get_metadata_batch" ]
(* EnvironmentAccessKey: Weak fs identity + shared
   Arc sandbox.  Eq = ptr_eq AND sandbox value eq;
   Hash = fs ptr + sandbox.is_some only (policy
   collisions harmless); Debug is opaque
   "EnvironmentAccessKey(..)"; same_file_system
   compares identity only.  Holding a key keeps
   neither fs nor accessor alive. *)
type environment_access_key = {
  fs_identity : int; (* pointer identity token *)
  key_sandbox : fs_sandbox_context option;
}
let key_same_file_system a b = a.fs_identity = b.fs_identity
let key_equal a b =
  key_same_file_system a b && a.key_sandbox = b.key_sandbox
let key_hash_components k =
  (k.fs_identity, k.key_sandbox <> None)
let key_debug = "EnvironmentAccessKey(..)"
(* FileSystemEnvironmentAccessor::new captures
   Some(sandbox); unrestricted captures None and is
   documented for tests / pending migration /
   model-unreachable internal ops only. *)
type accessor_kind = Accessor_captured | Accessor_unrestricted
let accessor_sandbox_present = function
  | Accessor_captured -> true
  | Accessor_unrestricted -> false
(* watch_missing forwarding gate: restricted reads
   (should_read_from_sandbox) -> Ok(None) live
   discovery, because executor watches observe
   unsandboxed; dead Weak (fs dropped) -> Ok(None);
   else forward with owned paths.  All other ops
   forward with captured sandbox as-is. *)
type watch_forward_decision =
  | Watch_none_restricted
  | Watch_none_fs_dropped
  | Watch_forward
let watch_forward_decision ~sandbox ~fs_alive
    ~has_full_disk_read =
  let restricted =
    match sandbox with
    | Some _ -> should_read_from_sandbox ~has_full_disk_read
    | None -> false
  in
  if restricted then Watch_none_restricted
  else if not fs_alive then Watch_none_fs_dropped
  else Watch_forward
