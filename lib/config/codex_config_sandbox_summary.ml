(* Permission-profile summary wording: the
   utils/sandbox-summary crate body, which earlier config
   rounds only met through permission config tables and
   approval presets.

   Upstream correspondence (baseline 52baeae):
   - utils/sandbox-summary/src/lib.rs (4 lines): re-exports.
   - utils/sandbox-summary/src/sandbox_summary.rs (326 lines
     incl. tests): summarize_permission_profile and
     summarize_permission_profile_category over
     PermissionProfile, PathUri cwd and workspace roots.

   The protocol-side policy evaluation (full-disk-write
   check, can_write_path over the sandbox policy context,
   PathUri opacity/convention/native spelling) is injected
   as facts, exactly as upstream splits codex-protocol and
   utils/path-uri from the summary wording; the entry scan,
   category selection, writable-root listing and network
   suffix below are the transcribed body.  Nothing here
   executes a sandbox (transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): permission vocabulary follows
   Codex_config_permissions; no ococ module renders this
   summary.  照抄登记: category spellings, the workdir /
   tmp / TMPDIR listing entries and the network-access
   suffix live in code only. *)

let sandbox_summary_coverage =
  [ ("summarize_permission_profile",
     "category plus writable roots listing");
    ("summarize_permission_profile_category",
     "category and network only, no roots");
    ("disabled / external arms",
     "danger-full-access early return, external-sandbox");
    ("managed full-disk arm",
     "network decides danger-full-access vs external-sandbox");
    ("workspace-write listing",
     "workdir, slash-tmp, TMPDIR, extra writable roots");
    ("custom / read-only arms",
     "write flags and POSIX slash-tmp condition");
    ("network suffix",
     "appended except on the early-return arms") ]

(* ---------- protocol shapes at the summary boundary ---------- *)

type network_sandbox_policy =
  | Network_restricted
  | Network_enabled

let network_is_enabled = function
  | Network_enabled -> true
  | Network_restricted -> false

(* FileSystemAccessMode (protocol permissions.rs): only
   Write can_write; Read and Write can_read, Deny cannot. *)
type file_system_access_mode =
  | Access_read
  | Access_write
  | Access_deny

let access_can_write = function
  | Access_write -> true
  | Access_read | Access_deny -> false

let access_can_read = function
  | Access_deny -> false
  | Access_read | Access_write -> true

(* FileSystemSpecialPath arms the summary distinguishes.
   InheritedMetadata and Unknown payloads are carried as
   opaque spellings; both are ignored by the scan. *)
type file_system_special_path =
  | Special_root
  | Special_minimal
  | Special_project_roots of string option
  | Special_tmpdir
  | Special_slash_tmp
  | Special_inherited_metadata of string
  | Special_unknown of string * string option

type file_system_path =
  | Path_concrete of string
  | Path_special of file_system_special_path
  | Path_glob_pattern of string

type file_system_sandbox_entry = {
  entry_path : file_system_path;
  entry_access : file_system_access_mode;
}

let sandbox_entry path access =
  { entry_path = path; entry_access = access }

(* PermissionProfile arms: Disabled, External { network },
   Managed { file_system, network }. *)
type permission_profile =
  | Profile_disabled
  | Profile_external of network_sandbox_policy
  | Profile_managed of {
      managed_entries : file_system_sandbox_entry list;
      managed_network : network_sandbox_policy;
    }

let profile_network_policy = function
  | Profile_disabled -> Network_enabled
  | Profile_external network -> network
  | Profile_managed { managed_network; _ } -> managed_network

type path_convention =
  | Convention_posix
  | Convention_windows

(* Injected protocol/path-uri evaluation.  The context
   upstream builds carries cwd and workspace roots with no
   user home directory and no temporary directories. *)
type summary_facts = {
  has_full_disk_write_access : bool;
  can_write_path : string -> bool;
  cwd_is_opaque : bool;
  cwd_convention : path_convention option;
  inferred_native_path_string : string -> string;
}

type summary_detail =
  | Detail_category_only
  | Detail_include_writable_roots

(* ---------- sandbox_summary.rs body ---------- *)

let summarize_with_detail facts profile cwd workspace_roots detail =
  let network_access =
    network_is_enabled (profile_network_policy profile)
  in
  (* The Disabled arm and the managed full-disk arm return
     before the network suffix is appended; every other arm
     falls through to it. *)
  let early_or_summary =
    match profile with
    | Profile_disabled -> `Early "danger-full-access"
    | Profile_external _ -> `Summary "external-sandbox"
    | Profile_managed { managed_entries; _ } ->
        if facts.has_full_disk_write_access then
          `Early
            (if network_access then "danger-full-access"
             else "external-sandbox")
        else
          (* Keep the legacy summary categories without
             projecting executor paths into the controller's
             filesystem namespace. *)
          let workspace_writable = ref false in
          let other_writes = ref false in
          let tmpdir_writable = ref false in
          let slash_tmp_writable = ref false in
          List.iter
            (fun entry ->
              if access_can_write entry.entry_access then
                match entry.entry_path with
                | Path_concrete path ->
                    if path = cwd then workspace_writable := true
                    else other_writes := true
                | Path_special special -> (
                    match special with
                    | Special_project_roots None ->
                        workspace_writable := true
                    | Special_project_roots (Some _) ->
                        other_writes := true
                    | Special_root -> other_writes := true
                    | Special_tmpdir -> tmpdir_writable := true
                    | Special_slash_tmp ->
                        slash_tmp_writable := true
                    | Special_minimal
                    | Special_inherited_metadata _
                    | Special_unknown _ ->
                        ())
                | Path_glob_pattern _ -> ())
            managed_entries;
          if
            !workspace_writable
            && (facts.cwd_is_opaque || facts.can_write_path cwd)
          then
            match detail with
            | Detail_category_only -> `Summary "workspace-write"
            | Detail_include_writable_roots ->
                let writable_entries = ref [ "workdir" ] in
                if !slash_tmp_writable then
                  writable_entries :=
                    !writable_entries @ [ "/tmp" ];
                if !tmpdir_writable then
                  writable_entries :=
                    !writable_entries @ [ "$TMPDIR" ];
                let extra_roots =
                  workspace_roots
                  |> List.filter (fun root -> root <> cwd)
                  |> List.filter facts.can_write_path
                  |> List.map facts.inferred_native_path_string
                in
                `Summary
                  (Printf.sprintf "workspace-write [%s]"
                     (String.concat ", "
                        (!writable_entries @ extra_roots)))
          else if
            !workspace_writable || !other_writes
            || !tmpdir_writable
            || (facts.cwd_convention = Some Convention_posix
               && !slash_tmp_writable)
          then `Summary "custom permissions"
          else `Summary "read-only"
  in
  match early_or_summary with
  | `Early summary -> summary
  | `Summary summary ->
      if network_access then
        summary ^ " (network access enabled)"
      else summary

let summarize_permission_profile facts profile cwd workspace_roots =
  summarize_with_detail facts profile cwd workspace_roots
    Detail_include_writable_roots

(* Summarizes the permission category and network access
   without listing writable roots. *)
let summarize_permission_profile_category facts profile cwd
    workspace_roots =
  summarize_with_detail facts profile cwd workspace_roots
    Detail_category_only

(* Convenience constructors mirroring the upstream test
   profiles: read-only managed policy and workspace-write
   with the tmp exclusions deciding the special entries. *)
let managed_profile entries network =
  Profile_managed
    { managed_entries = entries; managed_network = network }

let read_only_profile network =
  Profile_managed
    { managed_entries =
        [ sandbox_entry (Path_special Special_root) Access_read ];
      managed_network = network }

let workspace_write_profile ~exclude_tmpdir_env_var ~exclude_slash_tmp
    network =
  let entries =
    [ sandbox_entry (Path_special Special_root) Access_read;
      sandbox_entry
        (Path_special (Special_project_roots None))
        Access_write ]
  in
  let entries =
    if exclude_slash_tmp then entries
    else
      entries
      @ [ sandbox_entry (Path_special Special_slash_tmp) Access_write ]
  in
  let entries =
    if exclude_tmpdir_env_var then entries
    else
      entries
      @ [ sandbox_entry (Path_special Special_tmpdir) Access_write ]
  in
  (* workspace_write_template appends the protected project
     subpaths as Read entries; no earlier entry shares their
     target, so the if-no-explicit-rule guard always fires. *)
  let entries =
    entries
    @ List.map
        (fun subpath ->
          sandbox_entry
            (Path_special (Special_project_roots (Some subpath)))
            Access_read)
        [ ".git"; ".agents"; ".codex"; ".aws" ]
  in
  Profile_managed
    { managed_entries = entries; managed_network = network }

let sandbox_summary_remaining_long_tail =
  [ "PermissionProfile policy evaluation (full-disk and \
     can_write_path) behind the injected facts (protocol \
     track)";
    "PathUri inferred native spelling for executor roots \
     (protocol track, platform capture)";
    "summary rendering in TUI/approval surfaces (PTY capture)" ]
