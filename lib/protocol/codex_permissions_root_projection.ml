(* Writable-root enforcement projection composition
   (completeness deepening round 3, protocol line,
   2026-12-24).

   Upstream: protocol/src/permissions.rs writable_roots /
   resolve_for_enforcement / resolve_for_linux_mounts and
   get_writable_roots_with_cwd_preserving_mutable_paths.
   The projection decision core lives in
   Codex_permissions_enforcement (roots, carveouts, metadata
   names) and the protected-metadata symlink fold in
   Codex_permissions_protected_targets behind the host probe
   in Codex_permissions_filesystem_facts; neither could call
   the other (module order), so protect_metadata_targets was
   never applied to a resolved root set. This module is the
   composition upstream performs inside writable_roots:
   ambient (non-metadata) roots get protect_ambient_metadata
   with nested-project exclusions retained, then
   protect_metadata_symlink_targets folds every source
   root's protected metadata link targets into all roots.
   Compatibility Native (get_writable_roots_with_cwd) does
   not protect metadata targets upstream and stays in
   Codex_permissions_policy_queries; PreserveMutableRoots
   compatibility and every enforcement projection do.

   Reuse (iron rule): all decision logic is the existing
   production modules unchanged; this file only wires them
   in upstream order. No ococ counterpart; no dune
   dependency on the ococ library. *)

module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types
module Policy = Codex_permissions_policy_queries
module Enforcement = Codex_permissions_enforcement
module Protected = Codex_permissions_protected_targets
module Facts = Codex_permissions_filesystem_facts

let ( >>= ) r f = match r with Ok v -> f v | Error e -> Error e

let protected_projection = function
  | Enforcement.Projection_preserve_mutable_roots ->
      Protected.Preserve_mutable_roots
  | Enforcement.Projection_linux_mounts -> Protected.Linux_mounts
  | Enforcement.Projection_native
  | Enforcement.Projection_pre_sandbox_executable ->
      Protected.Other_projection

(* metadata_roots: effective paths of writable entries that
   are not ambient temp roots. *)
let metadata_roots policy cwd projection =
  Policy.resolved_entries_with_cwd policy cwd
  |> List.filter (fun (entry : Policy.resolved_entry) ->
         Models.access_can_write entry.re_access
         && not entry.re_ambient_temp_root)
  |> List.map (fun (entry : Policy.resolved_entry) ->
         Enforcement.projection_resolve_writable_path projection
           entry.re_path)

let inherited_sources policy cwd is_source =
  let optional =
    Policy.resolved_entries_with_cwd policy cwd
    |> List.filter_map (fun (entry : Policy.resolved_entry) ->
           if
             entry.re_optional_read
             && List.mem (Aux.path_basename entry.re_path)
                  Aux.protected_metadata_path_names_full
             && not
                  (match Aux.path_parent entry.re_path with
                   | Some parent -> is_source parent
                   | None -> false)
           then Some entry.re_path
           else None)
  in
  let boundaries =
    List.filter_map Models.fs_entry_inherited_metadata_source
      policy.Models.fs_entries
  in
  optional @ boundaries

let physical path =
  match Enforcement.canonicalize_following_symlinks path with
  | Ok canonical -> canonical
  | Error _ -> path

(* Ambient roots: protect_ambient_metadata, then retain only
   exclusions outside nested projects (a temp metadata link
   cannot pin an independent project). *)
let protect_ambient_root root projection sources =
  let protected =
    Facts.protect_ambient_metadata_entry root
      (protected_projection projection)
  in
  let physical_root = physical root.Enforcement.wr_root in
  let nested_projects =
    sources
    |> List.map physical
    |> List.filter (fun project ->
           project <> physical_root
           && Aux.path_starts_with project physical_root)
  in
  if nested_projects = [] then protected
  else
    let outside_project path =
      let rebased =
        if Aux.path_starts_with path root.Enforcement.wr_root
           && path <> root.Enforcement.wr_root
        then
          let suffix =
            String.sub path
              (String.length root.Enforcement.wr_root + 1)
              (String.length path - String.length root.Enforcement.wr_root - 1)
          in
          Aux.path_join physical_root suffix
        else path
      in
      not
        (List.exists
           (fun project -> Aux.path_starts_with rebased project)
           nested_projects)
    in
    { protected with
      Enforcement.wr_protected_entries =
        List.filter outside_project protected.Enforcement.wr_protected_entries;
      wr_read_only_subpaths =
        List.filter
          (fun path ->
            outside_project path && outside_project (physical path))
          protected.Enforcement.wr_read_only_subpaths }

let apply_metadata_protection policy cwd projection roots =
  if projection = Enforcement.Projection_pre_sandbox_executable then Ok roots
  else
    let sources = metadata_roots policy cwd projection in
    let is_source root = List.mem root sources in
    let roots =
      List.map
        (fun root ->
          if is_source root.Enforcement.wr_root then root
          else protect_ambient_root root projection sources)
        roots
    in
    Facts.protect_metadata_symlink_targets_entry roots
      (protected_projection projection) is_source
      (inherited_sources policy cwd is_source)

let resolve_for_enforcement policy cwd projection =
  Enforcement.resolve_for_enforcement (Policy.ctx_of_cwd cwd) policy
    projection
  >>= fun resolved ->
  apply_metadata_protection policy cwd projection
    resolved.Enforcement.rfp_writable_roots
  |> Result.map (fun roots ->
         { resolved with Enforcement.rfp_writable_roots = roots })

(* Linux mounts: only existing writable roots can bind;
   missing configured roots stay in the enforcement view. *)
let resolve_for_linux_mounts policy cwd implicit_tmpdir_root =
  Enforcement.resolve_for_linux_mounts (Policy.ctx_of_cwd cwd) policy
    implicit_tmpdir_root
  >>= fun (resolved, unassigned) ->
  let existing =
    List.filter
      (fun (root : Enforcement.writable_root) ->
        Sys.file_exists root.Enforcement.wr_root)
      resolved.Enforcement.rfp_writable_roots
  in
  apply_metadata_protection policy cwd Enforcement.Projection_linux_mounts
    existing
  |> Result.map (fun roots ->
         ( { resolved with Enforcement.rfp_writable_roots = roots },
           unassigned ))

let get_writable_roots_with_cwd_preserving_mutable_paths policy cwd =
  if Policy.has_full_disk_write_access policy then []
  else
    match
      resolve_for_enforcement policy cwd
        Enforcement.Projection_preserve_mutable_roots
    with
    | Ok resolved -> resolved.Enforcement.rfp_writable_roots
    | Error _ -> []
