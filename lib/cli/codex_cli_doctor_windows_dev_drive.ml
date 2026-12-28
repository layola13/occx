(* Doctor Windows Dev Drive check (upstream
   cli/src/doctor/windows_dev_drive.rs; 52baeae).

   The native arm (GetVolumePathNameW / GetDriveTypeW /
   DeviceIoControl QUERY_PERSISTENT_VOLUME_STATE) is the
   classified platform seam: its raw outcomes enter here and
   every classification above them is production logic --
   unknown/no-root volumes are a NotFound inspection error,
   non-fixed drives and ERROR_INVALID_PARAMETER from the query
   mean "not a Dev Drive" (flags 0), any other query error
   propagates as an inspection warning, and the check verdicts
   (no worktree / old Windows / not a Dev Drive / untrusted /
   trusted / uninspectable) carry the upstream wording exactly.
   Fail-open guard: an uninspectable volume warns, it never
   reports trusted. *)

module Doc = Codex_doctor

let id = "git.worktree.dev_drive"
let dev_volume = 0x0000_2000
let trusted_volume = 0x0000_4000
let query_persistent_volume_state = 0x0009_023c
let error_invalid_parameter = 87
let min_windows_build = 22_621

(* GetDriveTypeW result codes. *)
type drive_type =
  | Drive_unknown (* DRIVE_UNKNOWN = 0 *)
  | Drive_no_root_dir (* DRIVE_NO_ROOT_DIR = 1 *)
  | Drive_removable (* DRIVE_REMOVABLE = 2 *)
  | Drive_fixed (* DRIVE_FIXED = 3 *)
  | Drive_remote (* DRIVE_REMOTE = 4 *)
  | Drive_cdrom (* DRIVE_CDROM = 5 *)
  | Drive_ramdisk (* DRIVE_RAMDISK = 6 *)

let drive_type_of_code = function
  | 0 -> Drive_unknown
  | 1 -> Drive_no_root_dir
  | 2 -> Drive_removable
  | 3 -> Drive_fixed
  | 4 -> Drive_remote
  | 5 -> Drive_cdrom
  | _ -> Drive_ramdisk

type volume_flags_error = {
  volume_error_kind : string; (* io::ErrorKind debug name *)
  volume_error_message : string;
}

(* volume_flags classification over the native outcomes:
   [drive_type] from GetDriveTypeW on the volume root and, for
   fixed drives only, [query] = the DeviceIoControl result
   (flags on success, raw OS error on failure). *)
let volume_flags ~drive_type ~query =
  match drive_type with
  | Drive_unknown | Drive_no_root_dir ->
      Error
        {
          volume_error_kind = "NotFound";
          volume_error_message =
            "the Windows storage volume could not be determined";
        }
  | Drive_fixed -> (
      match query with
      | Ok flags -> Ok flags
      | Error code when code = error_invalid_parameter -> Ok 0
      | Error code ->
          Error
            {
              volume_error_kind = "Other";
              volume_error_message =
                Printf.sprintf "DeviceIoControl failed (os error %d)" code;
            })
  | Drive_removable | Drive_remote | Drive_cdrom | Drive_ramdisk -> Ok 0

let is_dev_drive flags = flags land dev_volume <> 0
let is_trusted_dev_drive flags = flags land trusted_volume <> 0

(* check(): [worktree] is the git worktree root if any,
   [windows_build] the semantic-version build number when the
   OS reports one, [flags] the volume_flags outcome. *)
let check ~worktree ~windows_build ~flags =
  match worktree with
  | None ->
      Doc.check ~id ~category:"git" ~status:Doc.Ok_status
        ~summary:"no Git worktree is active"
  | Some _ when (match windows_build with
                 | Some build -> build < min_windows_build
                 | None -> false) ->
      Doc.check ~id ~category:"git" ~status:Doc.Ok_status
        ~summary:"Windows Dev Drives are unavailable on this Windows version"
  | Some _ -> (
      match flags with
      | Ok flags when not (is_dev_drive flags) ->
          Doc.check ~id ~category:"git" ~status:Doc.Warning
            ~summary:
              "this worktree is not on a Windows Dev Drive; moving it to a \
               trusted Dev Drive can significantly improve repository and \
               filesystem performance"
          |> fun c ->
          Doc.with_remediation c
            "create a trusted Windows Dev Drive for source repositories: \
             https://learn.microsoft.com/en-us/windows/dev-drive/"
      | Ok flags when not (is_trusted_dev_drive flags) ->
          Doc.check ~id ~category:"git" ~status:Doc.Warning
            ~summary:"the active Git worktree is on an untrusted Windows Dev Drive"
          |> fun c ->
          Doc.with_remediation c
            "ask your administrator to trust the Windows Dev Drive: \
             https://learn.microsoft.com/en-us/windows/dev-drive/#how-do-i-designate-a-dev-drive-as-trusted"
      | Ok _ ->
          Doc.check ~id ~category:"git" ~status:Doc.Ok_status
            ~summary:"the active Git worktree is on a trusted Windows Dev Drive"
      | Error err ->
          Doc.check ~id ~category:"git" ~status:Doc.Warning
            ~summary:
              "the active Git worktree's Windows Dev Drive state could not be \
               inspected"
          |> fun c ->
          Doc.with_details c
            [ Printf.sprintf "filesystem error: %s" err.volume_error_kind ]
          |> fun c ->
          Doc.with_remediation c
            "check access to the Git worktree and its Windows storage volume")
