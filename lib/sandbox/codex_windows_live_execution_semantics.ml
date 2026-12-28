(* Completeness deepening round 4b: windows-sandbox-rs
   live execution (2026-12-24).

   Rounds 1-3 deepened 150 of the 245 registered
   live/platform plan bodies, leaving 95 plan-only: 23
   network-proxy bodies in
   codex_proxy_stream_execution_semantics plus the 72
   windows-sandbox-rs bodies deepened here against
   upstream openai/codex 52baeae: acl, desktop, lib
   capture/preflight/wait, no-reparse dir, proc-thread
   attr, stdio ensure/bridge, resolved permissions,
   setup refresh, spawn prep, provisioning firewall,
   token, uninstall, wfp, winutil, wrapper, cwd junction,
   managed-deny probe, conpty, runner client, unified
   exec elevated/legacy/common, uninstall firewall.

   Win32/COM/registry/pipe/process effects enter as
   injected inputs exactly at the upstream call boundary,
   so guard order, constants, cleanup-on-error, retry/
   timeout bounds and wording are the upstream ones; the
   effect itself is NOT claimed executed or verified on
   this Linux host (platform_verified = false).
   [deepened] lists every body deepened here by
   (upstream, fn); the selftest checks uniqueness, subset
   of the 245 plans, disjointness from rounds 1-3 and
   round 4a, and that rounds 1-4 cover all 245. *)

let platform_verified = false

type 'a outcome = ('a, string) result

let ( let* ) = Result.bind

let context ctx = function
  | Ok _ as ok -> ok
  | Error inner -> Error (ctx ^ ": " ^ inner)

let ensure cond msg = if cond then Ok () else Error msg

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let path_join base rest =
  if base = "" then rest
  else if ends_with base "/" || ends_with base "\\" then base ^ rest
  else base ^ "/" ^ rest

let path_parent p =
  let rec find i =
    if i < 0 then None
    else if p.[i] = '/' || p.[i] = '\\' then Some i
    else find (i - 1)
  in
  match find (String.length p - 1) with
  | None -> None
  | Some 0 -> Some (String.sub p 0 1)
  | Some i -> Some (String.sub p 0 i)

(* Win32 constants used below (windows-sys values). *)
let error_success = 0
let se_file_object = 1
let se_kernel_object = 6
let se_window_object = 7
let dacl_security_information = 0x4
let file_read_attributes = 0x80
let file_list_directory = 0x1
let synchronize = 0x0010_0000
let profile_lookup = file_read_attributes lor file_list_directory lor synchronize
let access_allowed_ace_type = 0
let grant_access = 1
let maximum_allowed = 0x0200_0000
let read_control = 0x0002_0000
let write_dac = 0x0004_0000
let file_generic_read = 0x0012_0089
let file_generic_execute = 0x0012_00A0
let generic_read_mask = 0x8000_0000
let generic_write_mask = 0x4000_0000
let generic_execute_mask = 0x2000_0000
let generic_all_mask = 0x1000_0000
let wait_timeout = 0x0000_0102
let wait_object_0 = 0
let infinite = 0xFFFF_FFFF
let invalid_handle = -1
let file_attribute_reparse_point = 0x400
let ipc_protocol_version = 6
let runner_spawn_ready_timeout_ms = 15_000
let runner_pipe_connect_timeout_ms = 15_000
let runner_error_mode_flags = 0x0001 lor 0x0002
let launch_payload_env_arg = "--launch-payload-env"

(* ---------- acl.rs ---------- *)

(* fetch_dacl_from_handle: GetSecurityInfo(SE_FILE_OBJECT,
   DACL) ; non-success is the only error arm. *)
let fetch_dacl_from_handle ~get_security_info ~path =
  let code, dacl, sd =
    get_security_info se_file_object dacl_security_information
  in
  if code <> error_success then
    Error (Printf.sprintf "GetSecurityInfo failed for %s: %d" path code)
  else Ok (dacl, sd)

(* set_handle_dacl: SetSecurityInfo(kind, DACL). *)
let set_handle_dacl ~set_security_info ~kind acl =
  let code = set_security_info kind dacl_security_information acl in
  ensure (code = error_success)
    (Printf.sprintf "SetSecurityInfo failed: %d" code)

type ace = {
  mutable ace_type : int;
  mutable ace_flags : int;
  mutable ace_mask : int;
  ace_sid : string;
}

(* ProfileDir::set_listing: listing only when requested,
   not filesystem root, and no deny ACE of any mask;
   rewrite matching allow ACEs (type 0, flags 0, exact
   from-mask, EqualSid) between FILE_READ_ATTRIBUTES and
   PROFILE_LOOKUP; write back (SE_KERNEL_OBJECT) only
   when changed.  GetAce failure ensures "read profile
   ACE". *)
let set_listing ~fetch_dacl ~ensure_not_root ~dacl_has_deny_any ~get_ace
    ~equal_sid ~set_dacl ~sid ~list =
  let* acl, _sd = fetch_dacl () in
  let list =
    list && ensure_not_root () && not (dacl_has_deny_any acl)
  in
  let from_mask, to_mask =
    if list then (file_read_attributes, profile_lookup)
    else (profile_lookup, file_read_attributes)
  in
  let changed = ref false in
  let rec loop i =
    if i >= List.length acl then Ok ()
    else
      match get_ace acl i with
      | None -> Error "read profile ACE"
      | Some ace ->
          if
            ace.ace_type = access_allowed_ace_type && ace.ace_flags = 0
            && ace.ace_mask = from_mask && equal_sid ace.ace_sid sid
          then begin
            ace.ace_mask <- to_mask;
            changed := true
          end;
          loop (i + 1)
  in
  let* () = loop 0 in
  if !changed then set_dacl se_kernel_object acl else Ok ()

type explicit_access = {
  ea_permissions : int;
  ea_mode : int;
  ea_inheritance : int;
  ea_trustee_sid : string;
}

(* ensure_allow_mask_aces_with_inheritance_impl: root-only
   (inheritance 0, no profile, directory) opens
   MAXIMUM_ALLOWED; inheritance 0 forces GRANT_ACCESS;
   GRANT skips SIDs when any deny overlaps allow|generic
   masks; skip when no refresh needed or root-only with
   null DACL; empty entries -> Ok false; SetEntriesInAclW,
   write handle (READ_CONTROL|WRITE_DAC) only when
   updating, kind SE_KERNEL_OBJECT for profile else
   SE_FILE_OBJECT; both allocations freed on every path. *)
let ensure_allow_mask_aces_with_inheritance_impl ~is_dir ~open_maximum_allowed
    ~fetch_dacl_for_directory ~fetch_dacl_for_path ~dacl_has_deny_mask
    ~needs_refresh ~set_entries_in_acl ~open_for_update ~set_dacl ~local_free
    ~path ~sids ~allow_mask ~disallow_mask ~access_mode ~inheritance ~profile
    =
  let directory_result =
    if inheritance = 0 && profile = None then
      match is_dir path with
      | Error err ->
          Error (Printf.sprintf "inspect ACL target %s: %s" path err)
      | Ok true ->
          (match open_maximum_allowed path with
           | Ok handle -> Ok (Some handle)
           | Error err ->
               Error
                 ("open ACL target for root-only update \
                   (MAXIMUM_ALLOWED): " ^ err))
      | Ok false -> Ok None
    else Ok None
  in
  let* opened = directory_result in
  let directory =
    match profile with Some _ as p -> p | None -> opened
  in
  let access_mode = if inheritance = 0 then grant_access else access_mode in
  let* dacl, sd =
    match directory with
    | Some handle -> fetch_dacl_for_directory handle path
    | None -> fetch_dacl_for_path path
  in
  let deny_overlap_mask =
    allow_mask lor generic_read_mask lor generic_write_mask
    lor generic_execute_mask lor generic_all_mask
  in
  let entries =
    List.filter_map
      (fun sid ->
        if
          access_mode = grant_access
          && dacl_has_deny_mask dacl deny_overlap_mask
        then None
        else if
          (not (needs_refresh dacl sid allow_mask disallow_mask))
          || (inheritance = 0 && dacl = None)
        then None
        else
          Some
            { ea_permissions = allow_mask; ea_mode = access_mode;
              ea_inheritance = inheritance; ea_trustee_sid = sid })
      sids
  in
  let new_dacl = ref None in
  let result =
    if entries = [] then Ok false
    else
      let code, built = set_entries_in_acl entries dacl in
      new_dacl := built;
      if code <> error_success then
        Error (Printf.sprintf "SetEntriesInAclW failed: %d" code)
      else
        let handle_result =
          match directory with
          | Some handle -> Ok handle
          | None ->
              (match open_for_update path with
               | Ok handle -> Ok handle
               | Error err ->
                   Error
                     ("open ACL target for update (READ_CONTROL | \
                       WRITE_DAC): " ^ err))
        in
        (match handle_result with
         | Error _ as err -> err
         | Ok handle ->
             let kind =
               match profile with
               | Some _ -> se_kernel_object
               | None -> se_file_object
             in
             (match set_dacl handle kind !new_dacl with
              | Ok () -> Ok true
              | Error _ as err -> err))
  in
  (match !new_dacl with Some acl -> local_free acl | None -> ());
  (match sd with Some sd -> local_free sd | None -> ());
  result

(* grant_read_execute_aces: fixed mask/mode/profile. *)
let grant_read_execute_aces ~ensure_impl ~path ~sids ~inheritance =
  ensure_impl ~path ~sids
    ~allow_mask:(file_generic_read lor file_generic_execute)
    ~disallow_mask:0 ~access_mode:grant_access ~inheritance ~profile:None

(* ---------- desktop.rs ---------- *)

let private_desktop_prefix = "CodexSandboxDesktop-"
(* DESKTOP_* bits: READOBJECTS 1, CREATEWINDOW 2,
   CREATEMENU 4, HOOKCONTROL 8, JOURNALRECORD 0x10,
   JOURNALPLAYBACK 0x20, ENUMERATE 0x40, WRITEOBJECTS
   0x80, SWITCHDESKTOP 0x100, DELETE 0x10000,
   READ_CONTROL 0x20000, WRITE_DAC 0x40000,
   WRITE_OWNER 0x80000. *)
let desktop_all_access =
  0x1 lor 0x2 lor 0x4 lor 0x8 lor 0x10 lor 0x20 lor 0x40 lor 0x80 lor 0x100
  lor 0x10000 lor 0x20000 lor 0x40000 lor 0x80000

let desktop_participant_access =
  desktop_all_access land lnot (0x40000 lor 0x80000 lor 0x10000)

type desktop_policy = {
  uses_write_capabilities : bool;
  capability_sids : string list;
  network_enabled : bool;
  network_proxy_restricting_sid : string option;
  read_roots : string list option;
  write_roots : string list;
  deny_read_paths : string list;
  deny_write_paths : string list;
}

(* LaunchDesktop::shared_legacy_name policy construction:
   write capabilities iff no readonly SID; capability SIDs
   readonly-then-write-roots; write roots = allow paths;
   deny-write = deny + additional, canonicalized;
   deny-read empty, read-roots None, proxy SID None.
   Cache keyed (sandbox SID, policy); poisoned cache and
   SID conversion errors propagate in upstream order. *)
let shared_legacy_name ~get_user_sid ~string_from_sid ~compute_allow_paths
    ~sid_bytes_from_string ~canonicalize ~cache_lock ~cache_get_or_create
    ~readonly_sid ~readonly_sid_str ~write_root_sid_strs ~network_enabled
    ~additional_deny_write_paths ~logs_base_dir =
  let* sandbox_sid_bytes = get_user_sid () in
  let* sandbox_sid = string_from_sid sandbox_sid_bytes in
  let allow, deny = compute_allow_paths () in
  let capability_sid_strs =
    (match readonly_sid_str with Some s -> [ s ] | None -> [])
    @ write_root_sid_strs
  in
  let rec convert acc = function
    | [] -> Ok (List.rev acc)
    | s :: rest -> (
        match sid_bytes_from_string s with
        | Ok bytes -> convert (bytes :: acc) rest
        | Error _ as err -> err)
  in
  let* capability_sids = convert [] capability_sid_strs in
  let policy =
    { uses_write_capabilities = readonly_sid = None; capability_sids;
      network_enabled; network_proxy_restricting_sid = None; read_roots = None;
      write_roots = allow; deny_read_paths = [];
      deny_write_paths =
        List.map canonicalize (deny @ additional_deny_write_paths) }
  in
  match cache_lock () with
  | Error () -> Error "shared private desktop cache was poisoned"
  | Ok cache -> cache_get_or_create cache (sandbox_sid, policy) logs_base_dir

(* shared_private_desktop_for_user: resolve SID, lock,
   ensure ssh runner access, cache hit returns; else
   owner SID from current token (closed before convert),
   SDDL D:P owner ALL / sandbox PARTICIPANT, convert SD
   (revision 1), random 128-bit hex name, CreateDesktopW
   flags 0 ALL_ACCESS; SD freed before null check; insert
   and return name. *)
let shared_private_desktop_for_user ~resolve_sid ~string_from_sid ~cache_lock
    ~ensure_ssh_runner_access ~cache_get ~cache_insert ~owner_sid
    ~convert_sddl ~random_u128_hex ~create_desktop ~local_free ~log
    ~sandbox_username ~policy ~logs_base_dir =
  let* sandbox_sid_bytes = resolve_sid sandbox_username in
  let* sandbox_sid = string_from_sid sandbox_sid_bytes in
  match cache_lock () with
  | Error () -> Error "shared private desktop cache was poisoned"
  | Ok cache -> (
      let* () = ensure_ssh_runner_access () in
      let key = (sandbox_sid, policy) in
      match cache_get cache key with
      | Some name -> Ok name
      | None -> (
          let* owner_bytes = owner_sid () in
          let* owner_user_sid = string_from_sid owner_bytes in
          let sddl =
            Printf.sprintf "D:P(A;;0x%x;;;%s)(A;;0x%x;;;%s)"
              desktop_all_access owner_user_sid desktop_participant_access
              sandbox_sid
          in
          match convert_sddl sddl 1 with
          | Error last_error ->
              Error
                (Printf.sprintf
                   "ConvertStringSecurityDescriptorToSecurityDescriptorW \
                    failed: %d"
                   last_error)
          | Ok security_descriptor ->
              let name = private_desktop_prefix ^ random_u128_hex () in
              let handle, error = create_desktop name desktop_all_access in
              local_free security_descriptor;
              if handle = None then begin
                log
                  (Printf.sprintf
                     "CreateDesktopW failed for shared private desktop: %d"
                     error)
                  logs_base_dir;
                Error
                  (Printf.sprintf
                     "CreateDesktopW failed for shared private desktop: %d"
                     error)
              end
              else begin
                cache_insert cache key name;
                Ok name
              end))

(* current_logon_sid: token, logon SID bytes, close token
   unconditionally, propagate SID result. *)
let current_logon_sid ~get_current_token ~get_logon_sid_bytes ~close_handle =
  let* token = get_current_token () in
  let sid = get_logon_sid_bytes token in
  close_handle token;
  sid

(* grant_window_access: one GRANT_ACCESS entry, no
   inheritance; SetEntriesInAclW then SetSecurityInfo
   SE_WINDOW_OBJECT; updated DACL freed before the
   set-security ensure. *)
let grant_window_access ~set_entries_in_acl ~set_security_info ~local_free
    ~handle ~existing ~logon_sid ~access =
  let entry =
    { ea_permissions = access; ea_mode = grant_access; ea_inheritance = 0;
      ea_trustee_sid = logon_sid }
  in
  let code, updated = set_entries_in_acl [ entry ] existing in
  if code <> error_success then
    Error (Printf.sprintf "SetEntriesInAclW failed: %d" code)
  else
    let set_code =
      set_security_info handle se_window_object dacl_security_information
        updated
    in
    (match updated with Some acl -> local_free acl | None -> ());
    ensure (set_code = error_success)
      (Printf.sprintf "SetSecurityInfo failed: %d" set_code)
(* ---------- lib.rs ---------- *)

type wait_outcome = Exited | Timed_out | Cancelled

(* wait_for_process: no cancellation waits once (timeout
   truncated to u32, INFINITE default); with cancellation
   polls: cancelled check first, deadline remaining
   capped at 50ms slices, WAIT_TIMEOUT loops. *)
let wait_for_process ~wait_single ~is_cancelled ~now_ms ~timeout_ms
    ~cancellation =
  match cancellation with
  | None ->
      let timeout = match timeout_ms with Some ms -> ms | None -> infinite in
      if wait_single timeout = wait_timeout then Timed_out else Exited
  | Some () ->
      let deadline =
        match timeout_ms with Some ms -> Some (now_ms () + ms) | None -> None
      in
      let rec loop () =
        if is_cancelled () then Cancelled
        else
          let wait_ms =
            match deadline with
            | Some deadline ->
                let remaining = deadline - now_ms () in
                if remaining <= 0 then None else Some (min remaining 50)
            | None -> Some 50
          in
          match wait_ms with
          | None -> Timed_out
          | Some wait_ms ->
              if wait_single wait_ms = wait_timeout then loop () else Exited
      in
      loop ()

type capture_result = {
  exit_code : int;
  stdout : string;
  stderr : string;
  timed_out : bool;
}

(* run_windows_sandbox_capture_with_filesystem_overrides:
   prepare context (inherit_path/add_git_safe false),
   full-disk-read and deny-read gates, capability roots,
   session security, null-device allow, ACL rules, stdio
   pipes, desktop+create (all six pipe ends + token
   closed on spawn error), parent ends closed (stdin EOF),
   8192-byte reader threads, wait, exit code (1 default,
   untouched on timeout/cancel), job terminate with root
   TerminateProcess(1) fallback vs preserve-descendants,
   handles closed, readers joined, timeout exit 128+64,
   success/failure log. *)
let run_windows_sandbox_capture_with_filesystem_overrides ~prepare_context
    ~has_full_disk_read ~additional_deny_read_paths ~capability_roots
    ~prepare_security ~allow_null_device ~apply_acl_rules ~setup_stdio_pipes
    ~prepare_desktop ~create_process ~close_handle ~read_pipe ~wait
    ~get_exit_code ~job_terminate ~terminate_process ~job_preserve ~log_note
    ~log_success ~log_failure ~command =
  let* context = prepare_context () in
  if not (has_full_disk_read context) then
    Error
      "Restricted read-only access requires the elevated Windows sandbox \
       backend"
  else if additional_deny_read_paths <> [] then
    Error "deny-read overrides require the elevated Windows sandbox backend"
  else
    let roots = capability_roots context in
    let* security = prepare_security context roots in
    allow_null_device context;
    let* () = apply_acl_rules context security in
    let* (in_r, in_w), (out_r, out_w), (err_r, err_w) = setup_stdio_pipes () in
    let spawn_res =
      match prepare_desktop context security with
      | Error _ as err -> err
      | Ok desktop ->
          create_process security (in_r, out_w, err_w) desktop
    in
    match spawn_res with
    | Error _ as err ->
        List.iter close_handle [ in_r; in_w; out_r; out_w; err_r; err_w ];
        close_handle security;
        err
    | Ok (process, thread, job) ->
        List.iter close_handle [ in_r; in_w; out_w; err_w ];
        let stdout = read_pipe out_r 8192 in
        let stderr = read_pipe err_r 8192 in
        let outcome = wait process in
        let timed_out = outcome = Timed_out in
        let cancelled = outcome = Cancelled in
        let exit_code_u32 =
          if (not timed_out) && not cancelled then get_exit_code process
          else 1
        in
        if timed_out || cancelled then begin
          match job_terminate job with
          | Ok () -> ()
          | Error job_err ->
              log_note
                (Printf.sprintf
                   "capture failed to terminate process tree: %s" job_err);
              if terminate_process process 1 = 0 then
                log_note "capture failed to terminate root process"
        end
        else
          (match job_preserve job with
           | Ok () -> ()
           | Error err ->
               log_note
                 (Printf.sprintf
                    "capture failed to preserve descendants after root exit: %s"
                    err));
        if thread <> "" then close_handle thread;
        if process <> "" then close_handle process;
        close_handle security;
        let exit_code = if timed_out then 128 + 64 else exit_code_u32 in
        if exit_code = 0 then log_success command
        else log_failure command (Printf.sprintf "exit code %d" exit_code);
        Ok { exit_code; stdout; stderr; timed_out }

(* run_windows_sandbox_legacy_preflight: unresolvable
   profile or no write capabilities is Ok no-op; else
   ensure home, capability roots/SIDs, ACL rules with no
   additional deny paths and no readonly SID. *)
let run_windows_sandbox_legacy_preflight ~resolve_permissions
    ~uses_write_capabilities ~ensure_codex_home ~capability_roots
    ~write_root_sids ~apply_acl_rules =
  match resolve_permissions () with
  | Error _ -> Ok ()
  | Ok permissions ->
      if not (uses_write_capabilities permissions) then Ok ()
      else
        let* () = ensure_codex_home () in
        let roots = capability_roots permissions in
        let* sids = write_root_sids roots in
        apply_acl_rules permissions sids

(* ---------- no_reparse_dir.rs ---------- *)

(* create_directory_guard: 8 random bytes, LE u64,
   ".codex-provisioning-{id:016x}.guard", FILE_READ_DATA|
   DELETE, share read|write, FILE_CREATE, non-directory|
   delete-on-close. *)
let file_read_data = 0x1
let delete_access = 0x0001_0000
let file_share_read = 0x1
let file_share_write = 0x2
let file_create = 2
let file_non_directory_file = 0x40
let file_delete_on_close = 0x1000

let create_directory_guard ~fill_random ~open_no_reparse =
  match fill_random 8 with
  | Error err -> Error ("generate sandbox directory guard name: " ^ err)
  | Ok bytes ->
      let id = ref 0 in
      List.iteri
        (fun i b -> if i < 7 then id := !id lor (b lsl (8 * i)))
        bytes;
      let name =
        Printf.sprintf ".codex-provisioning-%016x.guard" !id
      in
      context "create sandbox directory guard"
        (open_no_reparse name (file_read_data lor delete_access)
           (file_share_read lor file_share_write) file_create
           (file_non_directory_file lor file_delete_on_close))

(* open_no_reparse: UNICODE_STRING length checks (u16
   bytes, name excludes NUL / maximum includes it),
   OBJ_CASE_INSENSITIVE|OBJ_DONT_REPARSE, NtCreateFile;
   reparse status special-cased, other negative status
   via RtlNtStatusToDosError with "NtCreateFile" context;
   null/invalid handle rejected. *)
let obj_case_insensitive = 0x40
let obj_dont_reparse = 0x2000
let status_reparse_point_encountered = -1073740533 (* 0xC000050B signed *)

let open_no_reparse ~nt_create_file ~status_to_dos_error ~name_units
    ~desired_access ~share_access ~disposition ~create_options =
  let name_len_bytes = (name_units - 1) * 2 in
  let max_len_bytes = name_units * 2 in
  if name_len_bytes > 0xFFFF || max_len_bytes > 0xFFFF then
    Error "no-reparse path is too long"
  else
    let status, handle =
      nt_create_file ~desired_access
        ~attributes:(obj_case_insensitive lor obj_dont_reparse)
        ~name_length:name_len_bytes ~maximum_length:max_len_bytes
        ~share_access ~disposition ~create_options
    in
    if status < 0 then
      if status = status_reparse_point_encountered then
        Error "path contains a reparse point"
      else
        Error
          (Printf.sprintf "NtCreateFile: os error %d"
             (status_to_dos_error status))
    else if handle = None || handle = Some invalid_handle then
      Error "NtCreateFile returned an invalid handle"
    else Ok handle

(* ---------- proc_thread_attr / process / resolved ---------- *)

(* ProcThreadAttributeList::as_mut_ptr: buffer pointer. *)
let proc_thread_attr_as_mut_ptr buffer = buffer

(* ensure_inheritable_stdio: stdin/stdout/stderr in order,
   null/invalid and SetHandleInformation failures carry
   last error; STARTF_USESTDHANDLES set only after loop,
   handles re-read into STARTUPINFOW. *)
let startf_use_std_handles = 0x100

let ensure_inheritable_stdio ~get_std_handle ~set_handle_information
    ~last_error =
  let kinds = [ -10; -11; -12 ] in
  let rec loop = function
    | [] -> Ok ()
    | kind :: rest ->
        let h = get_std_handle kind in
        if h = None || h = Some invalid_handle then
          Error (Printf.sprintf "GetStdHandle failed: %d" (last_error ()))
        else if set_handle_information h 1 1 = 0 then
          Error
            (Printf.sprintf "SetHandleInformation failed: %d" (last_error ()))
        else loop rest
  in
  let* () = loop kinds in
  Ok
    ( startf_use_std_handles, get_std_handle (-10), get_std_handle (-11),
      get_std_handle (-12) )

(* try_from_permission_profile_for_workspace_roots:
   resolve, then materialize project roots with the
   workspace roots. *)
let try_from_permission_profile_for_workspace_roots ~try_from_profile
    ~materialize ~workspace_roots =
  let* permissions = try_from_profile () in
  Ok (materialize permissions workspace_roots)

(* ---------- setup.rs ---------- *)

let setup_version = 5
let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"
let setup_exe_filename = "codex-windows-sandbox-setup.exe"

(* run_setup_refresh_with_extra_read_roots: unresolvable
   profile Ok no-op; validate, deny-read paths, gather
   read roots + extras appended, inner with read roots
   Some (no platform defaults), write roots Some empty,
   deny-write None, no proxy override. *)
let run_setup_refresh_with_extra_read_roots ~resolve_permissions ~validate
    ~deny_read_paths ~current_runtime ~gather_read_roots ~run_inner
    ~extra_read_roots =
  match resolve_permissions () with
  | Error _ -> Ok ()
  | Ok permissions ->
      let* () = validate permissions in
      let* deny_read = deny_read_paths permissions in
      let runtime = current_runtime () in
      let read_roots = gather_read_roots permissions runtime @ extra_read_roots in
      run_inner permissions
        ~read_roots:(Some read_roots) ~include_platform_defaults:false
        ~write_roots:(Some []) ~deny_read_paths:(Some deny_read)
        ~deny_write_paths:None ~requested_read_roots:extra_read_roots
        ~proxy_override:None ~runtime

type elevation_payload = {
  version : int;
  offline_username : string;
  online_username : string;
  codex_home : string;
  command_cwd : string;
  read_roots : string list;
  write_roots : string list;
  allow_profile_listing : bool;
  deny_read_paths : string list;
  deny_write_paths : string list;
  proxy_ports : int list;
  allow_local_binding : bool;
  otel : string option;
  real_user : string;
  user_profile : string option;
  mode_full : bool;
  refresh_only : bool;
}

(* run_setup_refresh_inner: validate, build roots,
   partition launch reads (requested readable roots +
   requested + cwd, plus children of a requested
   USERPROFILE) from deferred roots, payload (version 5,
   profile listing only full-disk-read with no read-root
   override, otel None, mode Full, refresh_only true,
   non-empty USERPROFILE), base64 JSON singleflight, then
   best-effort launch-read ACL grants (fail_on_error
   false) only when launch reads non-empty. *)
let run_setup_refresh_inner ~validate ~build_roots ~readable_roots
    ~canonical_key ~userprofile_env ~deny_read_paths ~deny_write_paths
    ~offline_proxy_settings ~has_full_disk_read ~read_roots_override
    ~current_setup_user ~serialize_payload ~base64_encode ~run_singleflight
    ~open_log ~grant_read_acls ~codex_home ~command_cwd ~requested_read_roots
    =
  let* () = validate () in
  let read_roots, write_roots = build_roots () in
  let requested =
    List.map canonical_key
      (readable_roots () @ requested_read_roots @ [ command_cwd ])
  in
  let requested_profile =
    match userprofile_env with
    | Some profile when List.mem (canonical_key profile) requested ->
        Some profile
    | _ -> None
  in
  let is_launch root =
    (match requested_profile with
     | Some profile -> path_parent root = Some profile
     | None -> false)
    || List.mem (canonical_key root) requested
  in
  let launch_reads, deferred = List.partition is_launch read_roots in
  let proxy_ports, allow_local_binding = offline_proxy_settings () in
  let* real_user = current_setup_user () in
  let payload =
    { version = setup_version; offline_username; online_username; codex_home;
      command_cwd; read_roots = deferred; write_roots;
      allow_profile_listing =
        has_full_disk_read () && read_roots_override = None;
      deny_read_paths = deny_read_paths (); deny_write_paths = deny_write_paths ();
      proxy_ports; allow_local_binding; otel = None; real_user;
      user_profile =
        (match userprofile_env with
         | Some value when value <> "" -> Some value
         | _ -> None);
      mode_full = true; refresh_only = true }
  in
  let* json = serialize_payload payload in
  let b64 = base64_encode json in
  let* () = run_singleflight b64 in
  if launch_reads = [] then Ok ()
  else
    match open_log codex_home with
    | None -> Error "open daily sandbox log"
    | Some log -> grant_read_acls launch_reads log false

(* run_setup_refresh_payload: clear report (failure logged,
   cleared=false), configure launch env, null stdio, cwd
   fallback codex_home, spawn log, launch failure is
   OrchestratorHelperLaunchFailed with helper/cwd/log,
   non-success reports helper failure, success re-clears
   report best-effort. *)
let run_setup_refresh_payload ~find_setup_exe ~sandbox_dir ~log_path
    ~clear_report ~configure_command ~current_dir ~log_note ~run_status
    ~report_helper_failure ~b64 ~codex_home =
  let exe = find_setup_exe () in
  let sbx_dir = sandbox_dir codex_home in
  let log_file = log_path sbx_dir in
  let cleared_report =
    match clear_report codex_home with
    | Ok () -> true
    | Error err ->
        log_note
          (Printf.sprintf
             "setup refresh: failed to clear setup_error.json before launch: %s"
             err)
          sbx_dir;
        false
  in
  let* () = configure_command exe b64 in
  let cwd = match current_dir () with Ok dir -> dir | Error _ -> codex_home in
  log_note
    (Printf.sprintf "setup refresh: spawning %s (cwd=%s, payload_len=%d)" exe
       cwd (String.length b64))
    sbx_dir;
  match run_status exe cwd with
  | Error err ->
      let message =
        Printf.sprintf
          "setup refresh failed to launch helper: helper=%s, cwd=%s, log=%s, \
           error=%s"
          exe cwd log_file err
      in
      log_note ("setup refresh: " ^ message) sbx_dir;
      Error ("OrchestratorHelperLaunchFailed: " ^ message)
  | Ok (success, code) ->
      if not success then begin
        log_note "setup refresh: exited with status" sbx_dir;
        report_helper_failure codex_home cleared_report code
      end
      else begin
        (match clear_report codex_home with
         | Ok () -> ()
         | Error err ->
             log_note
               (Printf.sprintf
                  "setup refresh: failed to clear setup_error.json after \
                   success: %s"
                  err)
               sbx_dir);
        Ok ()
      end

(* SandboxUser::from_permissions: proxy enforced or
   network disabled -> Offline, else Online. *)
let setup_from_permissions ~proxy_enforced ~network_enabled =
  if proxy_enforced || not network_enabled then `Offline else `Online

(* find_setup_exe_for_current_exe: bundled sibling lookup
   for the setup exe filename. *)
let find_setup_exe_for_current_exe ~bundled_executable_path exe =
  bundled_executable_path exe setup_exe_filename

(* ---------- spawn_prep.rs ---------- *)

(* prepare_legacy_spawn_context: common context, then
   no-network env when the policy blocks network. *)
let prepare_legacy_spawn_context ~prepare_common ~should_apply_network_block
    ~apply_no_network_to_env =
  let* common = prepare_common () in
  if should_apply_network_block common then
    let* () = apply_no_network_to_env () in
    Ok common
  else Ok common

(* prepare_legacy_session_security: cap SIDs loaded first;
   write-capability arm requires non-empty root SIDs,
   base token closed after restricted-token creation;
   readonly arm builds LocalSid from caps.readonly. *)
let prepare_legacy_session_security ~load_or_create_cap_sids
    ~root_capability_sids ~get_current_token ~create_token_with_caps
    ~close_handle ~local_sid_from_string ~create_readonly_token
    ~uses_write_capabilities =
  let* readonly_cap = load_or_create_cap_sids () in
  if uses_write_capabilities then
    let* write_root_sids = root_capability_sids () in
    if write_root_sids = [] then
      Error "workspace-write sandbox has no writable root capability SIDs"
    else
      let* base = get_current_token () in
      let token = create_token_with_caps base write_root_sids in
      close_handle base;
      let* h_token = token in
      Ok (h_token, None, None, write_root_sids)
  else
    let* psid = local_sid_from_string readonly_cap in
    let* h_token, _psid = create_readonly_token psid in
    Ok (h_token, Some psid, Some readonly_cap, [])

(* apply_legacy_session_acl_rules: additional deny-write
   paths created if missing (context) and added to deny
   set; allow ACEs (readonly SID, or matching root SID,
   failures ignored); deny-write ACEs per deny root
   capability; persistent deny-read sync (readonly needs
   SID string, else per write root); null device for all
   SIDs; workspace .codex/.agents protection only when
   cwd is the matching root. *)
let apply_legacy_session_acl_rules ~compute_allow_paths
    ~additional_deny_write_paths ~path_exists ~create_dir_all ~readonly_sid
    ~readonly_sid_str ~write_root_sids ~add_allow_ace ~matching_root
    ~ensure_allow_write_aces ~deny_root_capabilities ~add_deny_write_ace
    ~additional_deny_read_paths ~sync_deny_read ~allow_null_device
    ~current_dir ~canonicalize ~is_command_cwd_root ~protect_codex_dir
    ~protect_agents_dir =
  let allow, deny = compute_allow_paths () in
  let deny = ref deny in
  let rec create_missing = function
    | [] -> Ok ()
    | path :: rest ->
        if not (path_exists path) then
          match create_dir_all path with
          | Error err ->
              Error (Printf.sprintf "create deny-write path %s: %s" path err)
          | Ok () ->
              deny := path :: !deny;
              create_missing rest
        else begin
          deny := path :: !deny;
          create_missing rest
        end
  in
  let* () = create_missing additional_deny_write_paths in
  (match readonly_sid with
   | Some sid -> List.iter (fun p -> ignore (add_allow_ace p sid)) allow
   | None ->
       List.iter
         (fun p ->
           match matching_root p write_root_sids with
           | Some root -> ignore (ensure_allow_write_aces p root)
           | None -> ())
         allow);
  List.iter
    (fun p ->
      List.iter
        (fun root -> ignore (add_deny_write_ace p root))
        (deny_root_capabilities p write_root_sids))
    !deny;
  let* () =
    if additional_deny_read_paths = [] then Ok ()
    else
      match readonly_sid with
      | Some sid -> (
          match readonly_sid_str with
          | None -> Error "readonly capability SID string missing"
          | Some sid_str ->
              sync_deny_read sid_str additional_deny_read_paths sid)
      | None ->
          let rec sync_all = function
            | [] -> Ok ()
            | (root, sid_str) :: rest ->
                let* () = sync_deny_read sid_str additional_deny_read_paths root in
                sync_all rest
          in
          sync_all write_root_sids
  in
  List.iter (fun (root, _) -> allow_null_device root) write_root_sids;
  (match readonly_sid with
   | Some sid -> allow_null_device sid
   | None -> ());
  if write_root_sids <> [] then
    (match matching_root current_dir write_root_sids with
     | Some (root_sid, root_path) ->
         if is_command_cwd_root root_path (canonicalize current_dir) then begin
           ignore (protect_codex_dir current_dir root_sid);
           ignore (protect_agents_dir current_dir root_sid)
         end
     | None -> ());
  Ok ()

(* ---------- setup_provisioning/firewall.rs ---------- *)

let offline_block_rule_name = "codex_sandbox_offline_block_outbound"
let offline_block_inbound_rule_name = "codex_sandbox_offline_block_inbound"
let offline_block_loopback_tcp_rule_name =
  "codex_sandbox_offline_block_loopback_tcp"
let offline_block_loopback_udp_rule_name =
  "codex_sandbox_offline_block_loopback_udp"
let offline_proxy_allow_rule_name = "codex_sandbox_offline_allow_loopback_proxy"
let loopback_remote_addresses = "127.0.0.0/8,::/127"

let non_loopback_remote_addresses =
  "0.0.0.0-126.255.255.255,128.0.0.0-255.255.255.255,::,\
   ::2-ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff"

let net_fw_rule_dir_out = 2
let net_fw_rule_dir_in = 1
let net_fw_ip_protocol_tcp = 6
let net_fw_ip_protocol_udp = 17
let net_fw_ip_protocol_any = 256

type block_rule_spec = {
  rule_name : string;
  rule_direction : int;
  rule_protocol : int;
  rule_local_user_spec : string;
  rule_offline_sid : string;
  rule_remote_addresses : string option;
  rule_remote_ports : string option;
}

(* Common firewall policy open: COM apartment, policy
   create + Rules access, both HelperFirewallPolicyAccess
   Failed with upstream wording. *)
let with_firewall_rules ~initialize_apartment ~create_policy ~policy_rules
    ~ensure_local_policy f =
  let* _apartment = initialize_apartment () in
  let* policy =
    match create_policy () with
    | Ok policy -> Ok policy
    | Error err ->
        Error
          (Printf.sprintf
             "HelperFirewallPolicyAccessFailed: CoCreateInstance NetFwPolicy2 \
              failed: %s"
             err)
  in
  let* () = ensure_local_policy policy in
  let* rules =
    match policy_rules policy with
    | Ok rules -> Ok rules
    | Error err ->
        Error
          (Printf.sprintf
             "HelperFirewallPolicyAccessFailed: INetFwPolicy2::Rules failed: %s"
             err)
  in
  f rules

(* ensure_offline_proxy_allowlist: no blocked ranges
   removes allow + loopback UDP + loopback TCP rules;
   otherwise UDP block, broad TCP block, legacy allow
   removal, then narrowed TCP block when a port complement
   exists (fail-closed ordering). *)
let ensure_offline_proxy_allowlist ~initialize_apartment ~create_policy
    ~policy_rules ~ensure_local_policy ~remove_rule ~ensure_block_rule
    ~blocked_remote_ports ~offline_sid ~blocked_tcp =
  let local_user_spec = Printf.sprintf "O:LSD:(A;;CC;;;%s)" offline_sid in
  with_firewall_rules ~initialize_apartment ~create_policy ~policy_rules
    ~ensure_local_policy (fun rules ->
      match blocked_tcp with
      | None ->
          let* () = remove_rule rules offline_proxy_allow_rule_name in
          let* () = remove_rule rules offline_block_loopback_udp_rule_name in
          remove_rule rules offline_block_loopback_tcp_rule_name
      | Some blocked ->
          let spec name protocol ports =
            { rule_name = name; rule_direction = net_fw_rule_dir_out;
              rule_protocol = protocol; rule_local_user_spec = local_user_spec;
              rule_offline_sid = offline_sid;
              rule_remote_addresses = Some loopback_remote_addresses;
              rule_remote_ports = ports }
          in
          let* () =
            ensure_block_rule rules
              (spec offline_block_loopback_udp_rule_name
                 net_fw_ip_protocol_udp None)
          in
          let* () =
            ensure_block_rule rules
              (spec offline_block_loopback_tcp_rule_name
                 net_fw_ip_protocol_tcp None)
          in
          let* () = remove_rule rules offline_proxy_allow_rule_name in
          (match blocked_remote_ports blocked with
           | None -> Ok ()
           | Some ports ->
               ensure_block_rule rules
                 (spec offline_block_loopback_tcp_rule_name
                    net_fw_ip_protocol_tcp (Some ports))))

(* ensure_offline_network_blocks: outbound then inbound
   any-protocol non-loopback blocks. *)
let ensure_offline_network_blocks ~initialize_apartment ~create_policy
    ~policy_rules ~ensure_local_policy ~ensure_block_rule ~offline_sid =
  let local_user_spec = Printf.sprintf "O:LSD:(A;;CC;;;%s)" offline_sid in
  with_firewall_rules ~initialize_apartment ~create_policy ~policy_rules
    ~ensure_local_policy (fun rules ->
      let spec name direction =
        { rule_name = name; rule_direction = direction;
          rule_protocol = net_fw_ip_protocol_any;
          rule_local_user_spec = local_user_spec;
          rule_offline_sid = offline_sid;
          rule_remote_addresses = Some non_loopback_remote_addresses;
          rule_remote_ports = None }
      in
      let* () =
        ensure_block_rule rules (spec offline_block_rule_name net_fw_rule_dir_out)
      in
      ensure_block_rule rules
        (spec offline_block_inbound_rule_name net_fw_rule_dir_in))

(* ensure_local_policy_rules_take_effect: vtable
   LocalPolicyModifyState, validated by the shared
   result checker. *)
let ensure_local_policy_rules_take_effect ~local_policy_modify_state
    ~validate policy =
  let result, modify_state = local_policy_modify_state policy in
  validate result modify_state

(* ---------- stdio_bridge.rs ---------- *)

(* spawn_input_forwarder loop: 8KiB chunks; Ok 0 EOF
   breaks, send failure breaks, Interrupted retries,
   other errors print and break; EOF signalled on every
   exit path. *)
let spawn_input_forwarder ~read ~send ~send_eof ~eprintln =
  let rec loop () =
    match read 8192 with
    | Ok "" -> ()
    | Ok chunk -> if send chunk then loop () else ()
    | Error `Interrupted -> loop ()
    | Error (`Other err) ->
        eprintln ("windows sandbox stdin forwarder failed: " ^ err)
  in
  loop ();
  send_eof ()

(* spawn_output_forwarder loop: recv until channel close;
   write then flush per chunk, either failure prints its
   wording and breaks; done signalled on exit. *)
let spawn_output_forwarder ~recv ~write_all ~flush ~send_done ~eprintln =
  let rec loop () =
    match recv () with
    | None -> ()
    | Some chunk -> (
        match write_all chunk with
        | Error err ->
            eprintln ("windows sandbox output forwarder failed to write: " ^ err)
        | Ok () -> (
            match flush () with
            | Error err ->
                eprintln
                  ("windows sandbox output forwarder failed to flush: " ^ err)
            | Ok () -> loop ()))
  in
  loop ();
  send_done ()

(* ---------- token.rs ---------- *)

(* LocalSid::as_ptr. *)
let token_as_ptr psid = psid

(* create_token_with_caps_user_and_additional_restrictions
   _from: user SID first, then additional restricting
   SIDs, delegated to create_token_with_caps_from. *)
let create_token_with_caps_user_and_additional_restrictions_from
    ~get_user_sid_bytes ~create_token_with_caps_from ~base_token
    ~psid_capabilities ~additional_restricting_sids =
  let* user_sid = get_user_sid_bytes base_token in
  create_token_with_caps_from base_token psid_capabilities
    (user_sid :: additional_restricting_sids)

(* create_token_with_caps_from: empty capabilities
   rejected before any SID read; entry order capabilities,
   extras, logon, everyone, all attributes 0; flags
   DISABLE_MAX_PRIVILEGE|LUA_TOKEN|WRITE_RESTRICTED, no
   disabled SIDs/privileges; default DACL then
   SeChangeNotifyPrivilege, token closed on either
   failure. *)
let disable_max_privilege = 0x1
let lua_token = 0x4
let write_restricted = 0x8

let create_token_with_caps_from ~get_logon_sid_bytes ~world_sid
    ~create_restricted_token ~last_error ~set_default_dacl
    ~enable_single_privilege ~close_handle ~base_token ~psid_capabilities
    ~extra_restricting_sids =
  if psid_capabilities = [] then Error "no capability SIDs provided"
  else
    let* logon_sid = get_logon_sid_bytes base_token in
    let* everyone = world_sid () in
    let entries =
      List.map (fun sid -> (sid, 0))
        (psid_capabilities @ extra_restricting_sids @ [ logon_sid; everyone ])
    in
    let flags = disable_max_privilege lor lua_token lor write_restricted in
    let ok, new_token =
      create_restricted_token base_token flags entries
    in
    if ok = 0 then
      Error (Printf.sprintf "CreateRestrictedToken failed: %d" (last_error ()))
    else
      match
        match set_default_dacl new_token logon_sid with
        | Error _ as err -> err
        | Ok () -> enable_single_privilege new_token "SeChangeNotifyPrivilege"
      with
      | Ok () -> Ok new_token
      | Error _ as err ->
          close_handle new_token;
          err

(* ---------- uninstall_windows.rs ---------- *)

(* clean_up_legacy_windows_sandbox: elevation required,
   5s setup lock, remove installation, COM multithreaded
   init, packaged cleanup with no home (files retained),
   eprintln report, no-op desktop cleanup, CoUninitialize
   before propagating the result. *)
let clean_up_legacy_windows_sandbox ~is_elevated ~acquire_setup_lock
    ~remove_installation ~co_initialize ~clean_up_packaged ~co_uninitialize
    ~eprintln =
  let* elevated = is_elevated () in
  if not elevated then
    Error "sandbox cleanup requires administrator privileges"
  else
    let* _lock = acquire_setup_lock 5_000 in
    let* () = remove_installation () in
    let* () = co_initialize `Multithreaded in
    let result =
      clean_up_packaged None eprintln (fun () -> Ok ())
    in
    co_uninitialize ();
    result

(* clean_up_packaged_windows_sandbox: prepare then finish. *)
let clean_up_packaged_windows_sandbox ~prepare ~codex_home ~report
    ~clean_up_desktop =
  let* prepared = prepare () in
  prepared codex_home report clean_up_desktop

(* prepare_packaged..._with_retained_tokens: 5s lock,
   disable users -> capture retained logons -> stop
   processes; on failure collect error, restore user
   flags, join errors with "; ". *)
let prepare_packaged_windows_sandbox_cleanup_with_retained_tokens
    ~acquire_setup_lock ~disable_users ~capture_retained ~stop_processes
    ~restore_users ~tokens =
  let* setup_lock = acquire_setup_lock 5_000 in
  let prepared =
    match disable_users () with
    | Error _ as err -> err
    | Ok users -> (
        match capture_retained tokens users with
        | Error _ as err -> err
        | Ok retained -> (
            match stop_processes users retained with
            | Error _ as err -> err
            | Ok () -> Ok (users, retained)))
  in
  match prepared with
  | Ok (users, retained) -> Ok (setup_lock, users, retained)
  | Error error ->
      let errors = ref [ error ] in
      (match restore_users () with
       | Ok () -> ()
       | Error restore_error -> errors := !errors @ [ restore_error ]);
      Error (String.concat "; " !errors)

(* ---------- wfp.rs ---------- *)

(* ensure_success_or: success or an allowed code. *)
let wfp_ensure_success_or result operation allowed =
  if result = 0 || List.mem result allowed then Ok ()
  else Error (Printf.sprintf "%s failed: %d" operation result)

let wfp_ensure_success result operation =
  wfp_ensure_success_or result operation []

(* FWP error codes: windows-sys symbolic values, carried
   as u32 exactly where upstream casts them; numeric
   values are platform constants, unverified here. *)
let fwp_e_already_exists = 0x8032_0009
let fwp_e_not_found = 0x8032_0008
let fwp_e_filter_not_found = 0x8032_0003
let fwp_e_provider_not_found = 0x8032_0005
let fwp_e_sublayer_not_found = 0x8032_0007
let fwp_action_block = 0x1001
let fwpm_provider_flag_persistent = 0x1
let fwpm_sublayer_flag_persistent = 0x1
let fwpm_filter_flag_persistent = 0x1
let sublayer_weight = 0x8000

(* install_wfp_filters_for_account: engine INFINITE wait,
   transaction, provider, sublayer, delete existing,
   user condition, base filters (provider key), loopback,
   commit; count = base + loopback. *)
let install_wfp_filters_for_account ~open_engine ~begin_transaction
    ~ensure_provider ~ensure_sublayer ~delete_filters ~user_condition
    ~base_filters ~add_filter ~install_loopback ~commit ~account ~blocked_tcp
    =
  let* engine = open_engine infinite in
  let* transaction = begin_transaction engine in
  let* () = ensure_provider engine in
  let* () = ensure_sublayer engine in
  let* () = delete_filters engine in
  let* user = user_condition account in
  let rec add_all = function
    | [] -> Ok ()
    | spec :: rest ->
        let* () = add_filter engine spec user (Some "PROVIDER_KEY") [] in
        add_all rest
  in
  let* () = add_all base_filters in
  let* loopback_count = install_loopback engine user blocked_tcp in
  let* () = commit transaction in
  Ok (List.length base_filters + loopback_count)

(* delete_filters: every known filter, try_for_each. *)
let delete_filters ~all_filters ~delete_filter_if_present engine =
  let rec loop = function
    | [] -> Ok ()
    | key :: rest ->
        let* () = delete_filter_if_present engine key in
        loop rest
  in
  loop (all_filters ())

(* remove_wfp_filters: 1s engine wait, transaction,
   delete filters, sublayer then provider (not-found
   tolerated), commit. *)
let remove_wfp_filters ~open_engine ~begin_transaction ~delete_filters
    ~delete_sublayer ~delete_provider ~commit =
  let* engine = open_engine 1_000 in
  let* transaction = begin_transaction engine in
  let* () = delete_filters engine in
  let* () =
    wfp_ensure_success_or (delete_sublayer engine) "FwpmSubLayerDeleteByKey0"
      [ fwp_e_sublayer_not_found; fwp_e_not_found ]
  in
  let* () =
    wfp_ensure_success_or (delete_provider engine) "FwpmProviderDeleteByKey0"
      [ fwp_e_provider_not_found; fwp_e_not_found ]
  in
  commit transaction

(* Engine::begin_transaction: flags 0, uncommitted. *)
let wfp_begin_transaction ~fwpm_transaction_begin engine =
  let* () =
    wfp_ensure_success (fwpm_transaction_begin engine 0)
      "FwpmTransactionBegin0"
  in
  Ok (engine, false)

(* UserMatchCondition::for_account: explicit access
   FWP_ACTRL_MATCH_FILTER GRANT_ACCESS no inheritance,
   BuildSecurityDescriptorW with one access entry. *)
let fwp_actrl_match_filter = 0x2

let wfp_user_match_condition_for_account ~build_explicit_access
    ~build_security_descriptor account =
  let access =
    build_explicit_access account fwp_actrl_match_filter grant_access 0
  in
  let result, descriptor, length = build_security_descriptor [ access ] in
  let* () = wfp_ensure_success result "BuildSecurityDescriptorW" in
  Ok (descriptor, length)

(* ensure_provider / ensure_sublayer: persistent flags,
   already-exists tolerated; sublayer weight 0x8000 and
   provider key set. *)
let wfp_ensure_provider ~fwpm_provider_add engine =
  wfp_ensure_success_or
    (fwpm_provider_add engine fwpm_provider_flag_persistent)
    "FwpmProviderAdd0" [ fwp_e_already_exists ]

let wfp_ensure_sublayer ~fwpm_sublayer_add engine =
  wfp_ensure_success_or
    (fwpm_sublayer_add engine fwpm_sublayer_flag_persistent sublayer_weight)
    "FwpmSubLayerAdd0" [ fwp_e_already_exists ]

(* add_filter: conditions = built + extra, persistent,
   sublayer key, empty weight, BLOCK action, raw context
   0; error names the filter. *)
let wfp_add_filter ~build_conditions ~fwpm_filter_add ~engine ~spec_name
    ~spec_conditions ~user_condition ~provider ~extra_conditions =
  let conditions = build_conditions spec_conditions user_condition @ extra_conditions in
  let result, _filter_id =
    fwpm_filter_add engine ~name:spec_name ~flags:fwpm_filter_flag_persistent
      ~provider ~conditions ~action:fwp_action_block
  in
  wfp_ensure_success result (Printf.sprintf "FwpmFilterAdd0(%s)" spec_name)

(* delete_filter_if_present: filter/not-found tolerated. *)
let wfp_delete_filter_if_present ~fwpm_filter_delete engine key =
  wfp_ensure_success_or (fwpm_filter_delete engine key)
    "FwpmFilterDeleteByKey0" [ fwp_e_filter_not_found; fwp_e_not_found ]

(* ---------- winutil / wrapper ---------- *)

(* set_local_user_flags: NetUserSetInfo level 1008,
   non-success wraps os error with context. *)
let set_local_user_flags ~net_user_set_info ~name ~flags =
  let status = net_user_set_info name 1008 flags in
  if status <> 0 then
    Error
      (Printf.sprintf "set local sandbox user %s flags: os error %d" name
         status)
  else Ok ()

(* run_windows_sandbox_wrapper_args: exact single
   --launch-payload-env arg decodes env transport JSON;
   parse then run request. *)
let run_windows_sandbox_wrapper_args ~decode_env ~parse_json ~parse_args
    ~run_request args =
  let* args =
    if args = [ launch_payload_env_arg ] then
      let* decoded = decode_env () in
      context "failed to parse Windows sandbox launch arguments"
        (parse_json decoded)
    else Ok args
  in
  let* request = parse_args args in
  run_request request

(* run_windows_sandbox_wrapper_request: empty command
   bails; spawn with timeout None, tty false, stdin_open
   true, private desktop Some; forward stdio exit code. *)
let run_windows_sandbox_wrapper_request ~spawn_session ~forward_stdio
    ~command ~private_desktop_name =
  if command = [] then
    Error "missing sandboxed command in windows sandbox wrapper request"
  else
    let* spawned =
      spawn_session ~timeout_ms:None ~tty:false ~stdin_open:true
        ~private_desktop_name:(Some private_desktop_name)
    in
    Ok (forward_stdio spawned)

(* ---------- cwd_junction / managed_deny_probe / conpty ---------- *)

(* create_cwd_junction: USERPROFILE required;
   {profile}/.codex/.sandbox/cwd created; existing
   reparse point reused, existing non-reparse removed
   (stat/remove failure -> None), mklink via cmd /c raw
   args with quoted link/target; success requires status
   success AND junction exists; every failure logs and
   returns None. *)
let create_cwd_junction ~userprofile ~create_dir_all ~junction_name ~exists
    ~symlink_metadata ~remove_dir ~run_mklink ~log_note ~requested_cwd =
  match userprofile with
  | None -> None
  | Some profile ->
      let junction_root =
        path_join (path_join (path_join profile ".codex") ".sandbox") "cwd"
      in
      (match create_dir_all junction_root with
       | Error err ->
           log_note
             (Printf.sprintf "junction: failed to create %s: %s" junction_root
                err);
           None
       | Ok () ->
           let junction_path =
             path_join junction_root (junction_name requested_cwd)
           in
           let proceed =
             if not (exists junction_path) then true
             else
               match symlink_metadata junction_path with
               | Ok attributes
                 when attributes land file_attribute_reparse_point <> 0 ->
                   log_note
                     (Printf.sprintf "junction: reusing existing %s"
                        junction_path);
                   false
               | Ok _ ->
                   log_note
                     (Printf.sprintf
                        "junction: existing path is not a reparse point, \
                         recreating %s"
                        junction_path);
                   (match remove_dir junction_path with
                    | Ok () -> true
                    | Error err ->
                        log_note
                          (Printf.sprintf
                             "junction: failed to remove existing %s: %s"
                             junction_path err);
                        false)
               | Error err ->
                   log_note
                     (Printf.sprintf "junction: failed to stat existing %s: %s"
                        junction_path err);
                   false
           in
           if not proceed then
             if exists junction_path
                && (match symlink_metadata junction_path with
                    | Ok attributes ->
                        attributes land file_attribute_reparse_point <> 0
                    | Error _ -> false)
             then Some junction_path
             else None
           else
             let link_quoted = Printf.sprintf "\"%s\"" junction_path in
             let target_quoted = Printf.sprintf "\"%s\"" requested_cwd in
             log_note
               (Printf.sprintf "junction: creating via cmd /c mklink /J %s %s"
                  link_quoted target_quoted);
             (match
                run_mklink [ "/c"; "mklink"; "/J"; link_quoted; target_quoted ]
              with
              | Error err ->
                  log_note ("junction: mklink failed to run: " ^ err);
                  None
              | Ok (success, status, stdout, stderr) ->
                  if success && exists junction_path then begin
                    log_note
                      (Printf.sprintf "junction: created %s -> %s" junction_path
                         requested_cwd);
                    Some junction_path
                  end
                  else begin
                    log_note
                      (Printf.sprintf
                         "junction: mklink failed status=%s stdout=%s \
                          stderr=%s"
                         status (String.trim stdout) (String.trim stderr));
                    None
                  end))

(* managed_deny_probe externs: LoadLibraryW / FreeLibrary
   call-site semantics -- wide NUL-terminated path in,
   module handle / BOOL out. *)
let probe_load_library_w ~load_library_w wide_path = load_library_w wide_path
let probe_free_library ~free_library module_handle = free_library module_handle

(* load_library: wide path + NUL, null module is last OS
   error, FreeLibrary 0 is last OS error. *)
let probe_load_library ~encode_wide ~load_library_w ~free_library
    ~last_os_error path =
  let wide_path = encode_wide path @ [ 0 ] in
  let module_handle = load_library_w wide_path in
  if module_handle = None then Error (last_os_error ())
  else if free_library module_handle = 0 then Error (last_os_error ())
  else Ok ()

(* probe_path: env var required, else eprintln + exit 21. *)
let probe_path ~env_var ~eprintln ~probe_exit key =
  match env_var key with
  | Some value -> value
  | None ->
      eprintln (Printf.sprintf "managed deny probe is missing %s" key);
      probe_exit 21

(* create_conpty: RawConPty::new, into_handles, owned
   input/output, job/desktop None. *)
let create_conpty ~raw_new ~cols ~rows =
  let* pseudoconsole, input_write, output_read = raw_new cols rows in
  Ok (Some pseudoconsole, Some input_write, Some output_read, None, None)

(* ---------- elevated/runner_client.rs ---------- *)

(* RunnerTransport::send_spawn_request: framed SpawnRequest
   at IPC_PROTOCOL_VERSION. *)
let runner_send_spawn_request ~write_frame request =
  write_frame ipc_protocol_version (`Spawn_request request)

(* read_spawn_ready: wait complete frame (15s deadline)
   with context, read frame, closed pipe / Error payload /
   unexpected message arms. *)
let runner_read_spawn_ready ~wait_for_complete_frame ~read_frame =
  let* () =
    context "wait for runner spawn_ready"
      (wait_for_complete_frame runner_spawn_ready_timeout_ms)
  in
  match read_frame () with
  | Error _ as err -> err
  | Ok None -> Error "runner pipe closed before spawn_ready"
  | Ok (Some `Spawn_ready) -> Ok ()
  | Ok (Some (`Error payload)) -> Error ("RunnerStartupError: " ^ payload)
  | Ok (Some (`Other other)) ->
      Error (Printf.sprintf "expected spawn_ready from runner, got %s" other)

(* RunnerTransport::into_files: (pipe_write, pipe_read). *)
let runner_into_files (pipe_write, pipe_read) = (pipe_write, pipe_read)

(* try_take_completed_connect_result: thread not signalled
   -> None; join, then recv or the exited-before-reporting
   error naming the pipe label. *)
let try_take_completed_connect_result ~wait_thread ~join_thread ~recv_result
    ~pipe_label =
  if wait_thread 0 <> wait_object_0 then Ok None
  else begin
    join_thread ();
    match recv_result () with
    | Some result -> Ok (Some result)
    | None ->
        Error
          (Printf.sprintf
             "runner %s connect thread exited before reporting its result"
             pipe_label)
  end

(* connect_pipe_with_timeout: helper thread duplicates its
   handle (failure reported through the handle channel),
   publishes it before blocking connect, result channel;
   15s recv: success joins, timeout first re-checks
   completion, CancelSynchronousIo (ERROR_NOT_FOUND
   re-checks, other errors named), cancelled path does
   NOT join; disconnected joins; thread handle always
   closed.  ERROR_NOT_FOUND = 1168. *)
let error_not_found = 1168

let connect_pipe_with_timeout ~spawn_connect_thread ~recv_thread_handle
    ~recv_timeout ~try_take_completed ~cancel_synchronous_io ~last_error
    ~join_thread ~close_thread_handle ~pipe_label =
  let* _spawned = spawn_connect_thread pipe_label in
  let* thread_handle =
    match recv_thread_handle () with
    | None ->
        Error
          (Printf.sprintf
             "runner %s connect thread exited before publishing its handle"
             pipe_label)
    | Some result -> result
  in
  ignore thread_handle;
  let timeout_msg =
    Printf.sprintf "timed out after %dms connecting runner %s"
      runner_pipe_connect_timeout_ms pipe_label
  in
  let result =
    match recv_timeout runner_pipe_connect_timeout_ms with
    | `Ok result ->
        join_thread ();
        result
    | `Disconnected ->
        join_thread ();
        Error
          (Printf.sprintf
             "runner %s connect thread exited before reporting its result"
             pipe_label)
    | `Timeout -> (
        match try_take_completed () with
        | Error _ as err -> err
        | Ok (Some result) -> result
        | Ok None ->
            if cancel_synchronous_io () = 0 then
              let err = last_error () in
              if err <> error_not_found then
                Error
                  (Printf.sprintf
                     "CancelSynchronousIo failed for runner %s connect \
                      thread: %d"
                     pipe_label err)
              else
                (match try_take_completed () with
                 | Error _ as err -> err
                 | Ok (Some result) -> result
                 | Ok None -> Error timeout_msg)
            else Error timeout_msg)
  in
  close_thread_handle ();
  result

(* spawn_runner_transport: runner exe, registered alias
   when requested, private desktop name into the request,
   pipe pair (outbound in / inbound out), cmdline quoting
   with exe fallback name, STARTF_FORCEOFFFEEDBACK,
   error-mode save/restore around CreateProcessWithLogonW
   (domain ".", LOGON_WITH_PROFILE only for alias,
   CREATE_NO_WINDOW|CREATE_UNICODE_ENVIRONMENT), logon
   error preserved, startup: verify alias image, connect
   pipe-in then pipe-out, send request, read ready;
   startup failure terminates runner (exit 1). *)
let startf_force_off_feedback = 0x80
let logon_with_profile = 0x1
let create_no_window = 0x0800_0000
let create_unicode_environment = 0x400

let spawn_runner_transport ~find_runner_exe ~registered_core_requested
    ~registered_runner_alias ~shared_private_desktop ~pipe_pair
    ~create_named_pipe ~quote_windows_arg ~set_error_mode
    ~create_process_with_logon ~last_error ~verify_registered_runner
    ~connect_pipe ~send_spawn_request ~read_spawn_ready ~terminate_process
    ~log ~username ~cwd ~desktop_policy =
  let* runner_exe = find_runner_exe () in
  let* registered_alias =
    if registered_core_requested () then
      match registered_runner_alias username with
      | Ok alias -> Ok (Some alias)
      | Error _ as err -> err
    else Ok None
  in
  let* private_desktop_name =
    match desktop_policy with
    | None -> Ok None
    | Some policy -> (
        match shared_private_desktop username policy with
        | Ok name -> Ok (Some name)
        | Error _ as err -> err)
  in
  let pipe_in_name, pipe_out_name = pipe_pair () in
  let* pipe_write = create_named_pipe pipe_in_name `Outbound username in
  let* pipe_read = create_named_pipe pipe_out_name `Inbound username in
  let runner_cmdline =
    match registered_alias with
    | Some alias -> alias
    | None -> if runner_exe = "" then "codex-command-runner.exe" else runner_exe
  in
  let runner_full_cmd =
    Printf.sprintf "%s %s %s" (quote_windows_arg runner_cmdline)
      (quote_windows_arg ("--pipe-in=" ^ pipe_in_name))
      (quote_windows_arg ("--pipe-out=" ^ pipe_out_name))
  in
  let previous_error_mode = set_error_mode runner_error_mode_flags in
  let spawn_res, pid =
    create_process_with_logon ~username ~domain:"." ~logon_flags:
      (if registered_alias <> None then logon_with_profile else 0)
      ~exe:runner_cmdline ~cmdline:runner_full_cmd
      ~creation_flags:(create_no_window lor create_unicode_environment)
      ~cwd ~startup_flags:startf_force_off_feedback
  in
  let spawn_error = if spawn_res = 0 then Some (last_error ()) else None in
  ignore (set_error_mode previous_error_mode);
  match spawn_error with
  | Some code -> Error (Printf.sprintf "RunnerLogonError: %d" code)
  | None ->
      let startup_result =
        let* () =
          if registered_alias <> None then verify_registered_runner pid runner_exe
          else Ok ()
        in
        let* () = connect_pipe pipe_write pid "pipe-in" in
        let* () = connect_pipe pipe_read pid "pipe-out" in
        let* () = send_spawn_request private_desktop_name in
        read_spawn_ready ()
      in
      (match startup_result with
       | Error _ as err ->
           ignore (terminate_process pid 1);
           err
       | Ok () ->
           if registered_alias <> None then
             log
               (Printf.sprintf
                  "registered_core_runner_ready pid=%d \
                   package_verified=true pipes_authenticated=true"
                  pid);
           Ok (pipe_write, pipe_read))

(* ---------- unified_exec ---------- *)

(* mod.rs elevated entry: backend delegation with
   proxy-settings Reconcile and no private desktop. *)
let spawn_session_elevated_mod ~backend_spawn =
  backend_spawn ~proxy_settings_mode:`Reconcile ~private_desktop_name:None

(* spawn_runner_transport_with_retry: retry_runner_spawn_
   once wiring -- spawn clones the request, refresh
   receives the full request field set in upstream order. *)
let spawn_runner_transport_with_retry ~retry_once ~spawn ~refresh ~command =
  retry_once command spawn refresh

(* spawn_runner_transport_task: spawn_blocking; desktop
   policy only when no private desktop name (elevated
   policy from setup request/overrides/cap SIDs/proxy
   SID); join error wording. *)
let spawn_runner_transport_task ~spawn_blocking ~private_desktop_name
    ~desktop_policy_elevated ~spawn_with_retry =
  match
    spawn_blocking (fun () ->
        let* desktop_policy =
          if private_desktop_name = None then
            match desktop_policy_elevated () with
            | Ok policy -> Ok (Some policy)
            | Error _ as err -> err
          else Ok None
        in
        spawn_with_retry desktop_policy)
  with
  | Ok result -> result
  | Error err -> Error ("runner handshake task failed: " ^ err)

type spawned_driver = {
  writer_capacity : int;
  stdout_capacity : int;
  stderr_capacity : int option;
  terminator_version : int;
  resizer : bool;
  tty : bool;
  stdin_open : bool;
}

(* backends/elevated spawn session: resolve permissions,
   prepare elevated context, transport task, into_files,
   channels (writer 128, stdout broadcast 256, stderr
   broadcast 256 unless tty), pipe writer, stdin writer,
   Terminate terminator at IPC version, stdout reader,
   resizer only for tty, finish_driver_spawn. *)
let spawn_session_elevated_backend ~resolve_permissions ~prepare_elevated
    ~spawn_transport_task ~into_files ~start_pipe_writer ~start_stdin_writer
    ~start_stdout_reader ~make_resizer ~finish_driver_spawn ~tty ~stdin_open =
  let* permissions = resolve_permissions () in
  let* elevated = prepare_elevated permissions in
  let* transport = spawn_transport_task elevated in
  let pipe_write, pipe_read = into_files transport in
  let outbound = start_pipe_writer pipe_write in
  let _writer_handle = start_stdin_writer outbound tty stdin_open in
  start_stdout_reader pipe_read (not tty);
  let driver =
    { writer_capacity = 128; stdout_capacity = 256;
      stderr_capacity = (if tty then None else Some 256);
      terminator_version = ipc_protocol_version;
      resizer = (if tty then make_resizer outbound else false); tty;
      stdin_open }
  in
  Ok (finish_driver_spawn driver stdin_open)

(* legacy spawn_output_reader: read loop forwarding each
   chunk to broadcast, send result ignored. *)
let legacy_spawn_output_reader ~read_handle_loop ~send_chunk =
  read_handle_loop (fun chunk -> ignore (send_chunk chunk))

(* legacy spawn_input_writer: blocking recv loop; no
   handle discards chunks; newline normalization only
   when requested; write failure breaks. *)
let legacy_spawn_input_writer ~recv ~has_handle ~normalize ~write_all
    ~normalize_newlines =
  let rec loop () =
    match recv () with
    | None -> ()
    | Some bytes ->
        if not (has_handle ()) then loop ()
        else
          let bytes = if normalize_newlines then normalize bytes else bytes in
          if write_all bytes then loop () else ()
  in
  loop ()

(* start_runner_pipe_writer: framed-message channel,
   write failure breaks the blocking loop. *)
let start_runner_pipe_writer ~recv_message ~write_frame =
  let rec loop () =
    match recv_message () with
    | None -> ()
    | Some msg -> if write_frame msg then loop () else ()
  in
  loop ()

(* start_runner_stdin_writer: normalize (tty) then Stdin
   frame (base64 payload, IPC version); send failure
   breaks; CloseStdin after loop only when stdin_open. *)
let start_runner_stdin_writer ~recv ~normalize ~encode_bytes ~send_message
    ~normalize_newlines ~stdin_open =
  let rec loop () =
    match recv () with
    | None -> ()
    | Some bytes ->
        let bytes = if normalize_newlines then normalize bytes else bytes in
        if
          send_message
            (ipc_protocol_version, `Stdin (encode_bytes bytes))
        then loop ()
        else ()
  in
  loop ();
  if stdin_open then
    ignore (send_message (ipc_protocol_version, `Close_stdin))

(* send_runner_error: "runner error: {message}\n" to
   stderr when present else stdout. *)
let send_runner_error ~send_stdout ~send_stderr ~has_stderr message =
  let formatted = Printf.sprintf "runner error: %s\n" message in
  if has_stderr then ignore (send_stderr formatted)
  else ignore (send_stdout formatted)

(* start_runner_stdout_reader loop: closed pipe / read
   error report and exit None; Output decodes (bad base64
   dropped), stderr falls back to stdout without stderr
   channel; Exit breaks with (code, timed_out); Error
   reports; other messages ignored; metrics recorded,
   exit code defaults -1. *)
let start_runner_stdout_reader ~read_frame ~decode_bytes ~send_stdout
    ~send_stderr ~has_stderr ~record_command ~send_exit =
  let report message =
    send_runner_error ~send_stdout ~send_stderr ~has_stderr message
  in
  let rec loop () =
    match read_frame () with
    | Ok None ->
        report "runner pipe closed before exit";
        None
    | Error err ->
        report ("runner read failed: " ^ err);
        None
    | Ok (Some (`Output (stream, data_b64))) ->
        (match decode_bytes data_b64 with
         | Ok data ->
             (match stream with
              | `Stdout -> ignore (send_stdout data)
              | `Stderr ->
                  if has_stderr then ignore (send_stderr data)
                  else ignore (send_stdout data))
         | Error _ -> ());
        loop ()
    | Ok (Some (`Exit (code, timed_out))) -> Some (code, timed_out)
    | Ok (Some (`Error message)) ->
        report message;
        None
    | Ok (Some `Other) -> loop ()
  in
  let exit = loop () in
  record_command exit;
  send_exit (match exit with Some (code, _) -> code | None -> -1)

(* make_runner_resizer: Resize frame rows/cols at IPC
   version, closed pipe wording. *)
let make_runner_resizer ~send_message ~rows ~cols =
  if send_message (ipc_protocol_version, `Resize (rows, cols)) then Ok ()
  else Error "runner resize pipe closed"

(* uninstall firewall cleanup_firewall_rules: policy +
   rules contexts, remove all five rules collecting
   errors, join with "; ". *)
let cleanup_firewall_rules ~create_policy ~policy_rules ~remove_rule =
  let* policy =
    context "access firewall policy for sandbox uninstall" (create_policy ())
  in
  let* rules = context "access sandbox firewall rules" (policy_rules policy) in
  let errors = ref [] in
  List.iter
    (fun name ->
      match remove_rule rules name with
      | Ok () -> ()
      | Error err ->
          errors :=
            !errors
            @ [ Printf.sprintf "remove sandbox firewall rule %s: %s" name err ])
    [ offline_block_rule_name; offline_block_inbound_rule_name;
      offline_block_loopback_tcp_rule_name;
      offline_block_loopback_udp_rule_name; offline_proxy_allow_rule_name ];
  if !errors = [] then Ok () else Error (String.concat "; " !errors)

(* ---------- deepened registry ---------- *)

let deepened =
  [ ("windows-sandbox-rs/src/acl.rs", "fetch_dacl_from_handle");
    ("windows-sandbox-rs/src/acl.rs", "set_listing");
    ("windows-sandbox-rs/src/acl.rs", "set_handle_dacl");
    ("windows-sandbox-rs/src/acl.rs", "ensure_allow_mask_aces_with_inheritance_impl");
    ("windows-sandbox-rs/src/acl.rs", "grant_read_execute_aces");
    ("windows-sandbox-rs/src/desktop.rs", "shared_legacy_name");
    ("windows-sandbox-rs/src/desktop.rs", "shared_private_desktop_for_user");
    ("windows-sandbox-rs/src/desktop.rs", "current_logon_sid");
    ("windows-sandbox-rs/src/desktop.rs", "grant_window_access");
    ("windows-sandbox-rs/src/lib.rs", "wait_for_process");
    ("windows-sandbox-rs/src/lib.rs", "run_windows_sandbox_capture_with_filesystem_overrides");
    ("windows-sandbox-rs/src/lib.rs", "run_windows_sandbox_legacy_preflight");
    ("windows-sandbox-rs/src/no_reparse_dir.rs", "create_directory_guard");
    ("windows-sandbox-rs/src/no_reparse_dir.rs", "open_no_reparse");
    ("windows-sandbox-rs/src/proc_thread_attr.rs", "as_mut_ptr");
    ("windows-sandbox-rs/src/process.rs", "ensure_inheritable_stdio");
    ("windows-sandbox-rs/src/resolved_permissions.rs", "try_from_permission_profile_for_workspace_roots");
    ("windows-sandbox-rs/src/setup.rs", "run_setup_refresh_with_extra_read_roots");
    ("windows-sandbox-rs/src/setup.rs", "run_setup_refresh_inner");
    ("windows-sandbox-rs/src/setup.rs", "run_setup_refresh_payload");
    ("windows-sandbox-rs/src/setup.rs", "from_permissions");
    ("windows-sandbox-rs/src/setup.rs", "find_setup_exe_for_current_exe");
    ("windows-sandbox-rs/src/spawn_prep.rs", "prepare_legacy_spawn_context");
    ("windows-sandbox-rs/src/spawn_prep.rs", "prepare_legacy_session_security");
    ("windows-sandbox-rs/src/spawn_prep.rs", "apply_legacy_session_acl_rules");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "ensure_offline_proxy_allowlist");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "ensure_offline_network_blocks");
    ("windows-sandbox-rs/src/setup_provisioning/firewall.rs", "ensure_local_policy_rules_take_effect");
    ("windows-sandbox-rs/src/stdio_bridge.rs", "spawn_input_forwarder");
    ("windows-sandbox-rs/src/stdio_bridge.rs", "spawn_output_forwarder");
    ("windows-sandbox-rs/src/token.rs", "as_ptr");
    ("windows-sandbox-rs/src/token.rs", "create_token_with_caps_user_and_additional_restrictions_from");
    ("windows-sandbox-rs/src/token.rs", "create_token_with_caps_from");
    ("windows-sandbox-rs/src/uninstall_windows.rs", "clean_up_legacy_windows_sandbox");
    ("windows-sandbox-rs/src/uninstall_windows.rs", "clean_up_packaged_windows_sandbox");
    ("windows-sandbox-rs/src/uninstall_windows.rs", "prepare_packaged_windows_sandbox_cleanup_with_retained_tokens");
    ("windows-sandbox-rs/src/wfp.rs", "install_wfp_filters_for_account");
    ("windows-sandbox-rs/src/wfp.rs", "delete_filters");
    ("windows-sandbox-rs/src/wfp.rs", "remove_wfp_filters");
    ("windows-sandbox-rs/src/wfp.rs", "begin_transaction");
    ("windows-sandbox-rs/src/wfp.rs", "for_account");
    ("windows-sandbox-rs/src/wfp.rs", "ensure_provider");
    ("windows-sandbox-rs/src/wfp.rs", "ensure_sublayer");
    ("windows-sandbox-rs/src/wfp.rs", "add_filter");
    ("windows-sandbox-rs/src/wfp.rs", "delete_filter_if_present");
    ("windows-sandbox-rs/src/winutil.rs", "set_local_user_flags");
    ("windows-sandbox-rs/src/wrapper.rs", "run_windows_sandbox_wrapper_args");
    ("windows-sandbox-rs/src/wrapper.rs", "run_windows_sandbox_wrapper_request");
    ("windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs", "create_cwd_junction");
    ("windows-sandbox-rs/src/bin/managed_deny_probe/win.rs", "load_library_w");
    ("windows-sandbox-rs/src/bin/managed_deny_probe/win.rs", "free_library");
    ("windows-sandbox-rs/src/bin/managed_deny_probe/win.rs", "load_library");
    ("windows-sandbox-rs/src/bin/managed_deny_probe/win.rs", "probe_path");
    ("windows-sandbox-rs/src/conpty/mod.rs", "create_conpty");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "send_spawn_request");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "read_spawn_ready");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "into_files");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "try_take_completed_connect_result");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "connect_pipe_with_timeout");
    ("windows-sandbox-rs/src/elevated/runner_client.rs", "spawn_runner_transport");
    ("windows-sandbox-rs/src/unified_exec/mod.rs", "spawn_windows_sandbox_session_elevated_for_permission_profile");
    ("windows-sandbox-rs/src/unified_exec/backends/elevated.rs", "spawn_runner_transport_with_retry");
    ("windows-sandbox-rs/src/unified_exec/backends/elevated.rs", "spawn_runner_transport_task");
    ("windows-sandbox-rs/src/unified_exec/backends/elevated.rs", "spawn_windows_sandbox_session_elevated_for_permission_profile");
    ("windows-sandbox-rs/src/unified_exec/backends/legacy.rs", "spawn_output_reader");
    ("windows-sandbox-rs/src/unified_exec/backends/legacy.rs", "spawn_input_writer");
    ("windows-sandbox-rs/src/unified_exec/backends/windows_common.rs", "start_runner_pipe_writer");
    ("windows-sandbox-rs/src/unified_exec/backends/windows_common.rs", "start_runner_stdin_writer");
    ("windows-sandbox-rs/src/unified_exec/backends/windows_common.rs", "start_runner_stdout_reader");
    ("windows-sandbox-rs/src/unified_exec/backends/windows_common.rs", "make_runner_resizer");
    ("windows-sandbox-rs/src/unified_exec/backends/windows_common.rs", "send_runner_error");
    ("windows-sandbox-rs/src/uninstall_windows/firewall.rs", "cleanup_firewall_rules") ]

let deepened_count = List.length deepened
