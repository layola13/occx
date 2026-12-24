(* Additional dirs warning: body transcription.
   Upstream: codex-rs/tui/src/additional_dirs.rs at
   52baeae, whole file: add_dir_warning_message,
   format_warning, plus the 6 inline tests as executable
   bool functions.  PermissionProfile is represented by its
   file-system policy derivation (kind + entries): Disabled
   and External never warn; full-disk write never warns;
   a profile that can write the cwd never warns; otherwise
   the verbatim warning lists the --add-dir paths. *)

type file_system_access_mode = Read | Write | Deny

type file_system_path =
  | Special_root
  | Special_home
  | Special_tmpdir
  | Path of string

type file_system_sandbox_entry = {
  entry_path : file_system_path;
  access : file_system_access_mode;
}

type permission_profile =
  | Disabled
  | External
  | Managed of file_system_sandbox_entry list
  | Workspace_write_profile
  | Read_only_profile

let workspace_write () = Workspace_write_profile
let read_only () = Read_only_profile

let has_full_disk_write_access = function
  | Disabled -> true
  | Workspace_write_profile -> false
  | Read_only_profile -> false
  | External -> true
  | Managed entries ->
      List.exists
        (fun e -> e.entry_path = Special_root && e.access = Write)
        entries

let path_is_within ~parent path =
  parent = path
  || (String.length path > String.length parent
     && String.sub path 0 (String.length parent) = parent
     && (parent = "/" || path.[String.length parent] = '/'))

let can_write_local_path_with_cwd profile cwd path =
  ignore cwd;
  match profile with
  | Disabled | External -> true
  | Workspace_write_profile -> path_is_within ~parent:cwd path
  | Read_only_profile -> false
  | Managed entries ->
      List.exists
        (fun e ->
          e.access = Write
          &&
          match e.entry_path with
          | Special_root -> true
          | Path parent -> path_is_within ~parent path
          | Special_home | Special_tmpdir -> false)
        entries

let format_warning additional_dirs =
  let joined_paths = String.concat ", " additional_dirs in
  Printf.sprintf
    "Ignoring --add-dir (%s) because the effective permissions do not allow additional writable roots. Switch to workspace-write or danger-full-access to allow them."
    joined_paths

let add_dir_warning_message additional_dirs permission_profile cwd =
  if additional_dirs = [] then None
  else
    match permission_profile with
    | Disabled | External -> None
    | _ ->
        if has_full_disk_write_access permission_profile then None
        else if
          can_write_local_path_with_cwd permission_profile cwd cwd
        then None
        else Some (format_warning additional_dirs)

(* upstream inline tests *)
let returns_none_for_workspace_write () =
  add_dir_warning_message [ "/tmp/example" ] (workspace_write ())
    "/tmp/project"
  = None

let returns_none_for_danger_full_access () =
  add_dir_warning_message [ "/tmp/example" ] Disabled "/tmp/project"
  = None

let returns_none_for_external_sandbox () =
  add_dir_warning_message [ "/tmp/example" ] External "/tmp/project"
  = None

let warns_for_read_only () =
  add_dir_warning_message [ "relative"; "/abs" ] (read_only ())
    "/tmp/project"
  = Some
      "Ignoring --add-dir (relative, /abs) because the effective permissions do not allow additional writable roots. Switch to workspace-write or danger-full-access to allow them."

let warns_when_profile_can_write_elsewhere_but_not_cwd () =
  let profile =
    Managed
      [ { entry_path = Special_root; access = Read };
        { entry_path = Path "/tmp/writable"; access = Write } ]
  in
  add_dir_warning_message [ "/tmp/extra" ] profile "/tmp/project"
  = Some
      "Ignoring --add-dir (/tmp/extra) because the effective permissions do not allow additional writable roots. Switch to workspace-write or danger-full-access to allow them."

let returns_none_when_no_additional_dirs () =
  add_dir_warning_message [] (read_only ()) "/tmp/project" = None

let upstream_tests =
  [ ("returns_none_for_workspace_write", returns_none_for_workspace_write);
    ("returns_none_for_danger_full_access",
     returns_none_for_danger_full_access);
    ("returns_none_for_external_sandbox",
     returns_none_for_external_sandbox);
    ("warns_for_read_only", warns_for_read_only);
    ( "warns_when_profile_can_write_elsewhere_but_not_cwd",
      warns_when_profile_can_write_elsewhere_but_not_cwd );
    ("returns_none_when_no_additional_dirs",
     returns_none_when_no_additional_dirs) ]
