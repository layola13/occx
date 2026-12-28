(* Linux credential-file projection / command-env carrier /
   fd-mount / inner-exe / WSLg boundary semantics, completeness
   deepening round 84 (sandbox line).

   Upstream: sandboxing/src/linux_credential_files.rs,
   linux-sandbox/src/credential_file.rs, credential_file_env.rs,
   fd_mount.rs, inner_exe.rs and wslg.rs at 52baeae.  Earlier
   rounds transcribed these into Codex_linux_helper_mounts,
   Codex_mount_projection_policy, Codex_linux_helper_boundary_
   semantics and Codex_linux_bwrap_launcher_constraint_semantics;
   this round re-embodies the boundary algebra under upstream
   names, cross-checking the production copies.  No credential
   is read, no mount is made and no descriptor is inherited.
   platform_verified = false.

   52 bodies: linux_credential_files 10, credential_file 16,
   credential_file_env 8, fd_mount 8, inner_exe 4, wslg 6.

   Production fail-open deviations fixed this round:
   (1) credential_stderr_matches lstat'ed /proc/self/fd/2 and
   the candidate path: both name symlinks, kind 'l', so the
   stderr-alias check could never fire and launch diagnostics
   could write into the credential file.  Upstream metadata()
   is fstat for stderr and stat (follow) for the path; a new
   stat_identity stub carries the follow side.
   (2) credential_stdio_supported and credential_masked_valid
   lstat'ed /proc/self/fd/<fd> the same way, refusing every
   supported fifo/null/tty and every sealed replacement
   (fail-closed, but the projection could never run); both now
   fstat the descriptor.  Seal/flag query errors propagate as
   OS errors upstream, not as the refusal wording.
   (3) credential_projection_apply masked the credential with
   Data mode 0o444; upstream Op::Data(masked, 0o400) is
   owner-read only.
   (4) credential_env_validate_entries validated every JSON
   entry including duplicates serde_json collapses into the
   HashMap (last wins), and credential_env_exec_env kept
   duplicate keys where Command::envs replaces by key; both
   now collapse last-wins.  credential_env_claim mapped a
   seal-query OS error to "unsealed command environment".

   Upstream allowances kept exactly, never tightened: a
   /procfoo or /devnull-ish sibling spelling is not under
   /proc or /dev (component-wise starts_with), /mnt/wslg/
   distro2 is not the WSLg alias, "+7" and "007" parse as
   descriptor 7, an empty command environment is valid, a
   duplicate JSON key whose last value is clean is valid,
   duplicate restricting identities at two credential paths
   are not refused by prepare shape, a completed fd-mount
   list may be empty, Hidden proc access never pins and never
   errors on a missing separator, and a missing WSLg path is
   not a duplicate root.  Registered subset: openat2 pinning,
   memfd sealing, mountinfo contents, token/policy resolution
   and bwrap execution enter as host inputs.  ococ overlap
   registered only: ococ has no credential projection, fd
   mount authentication or WSLg duplicate-root code. *)

let platform_verified = false

module Hm = Codex_linux_helper_mounts
module Mp = Codex_mount_projection_policy
module Pol = Codex_sandbox_policy
module Routing = Codex_linux_managed_proxy_routing

let starts_with = Pol.path_starts_with

(* ---- linux_credential_files.rs (10 bodies) ---- *)

let max_file_bytes = 1024 * 1024
let max_credential_files = 64

(* path_allowed: absolute, not under /proc or /dev component-
   wise, canonical spelling identical, access exactly Read, no
   writable ancestor (the path itself included), not glob
   read-denied.  Canonicalize failure is an io error upstream,
   modelled here as the [canonical] host input being None. *)
let path_allowed_decision ~path ~canonical ~access_is_read
    ~writable_ancestors ~read_denied =
  Pol.is_absolute path
  && not (starts_with path "/proc")
  && not (starts_with path "/dev")
  && canonical = Some path
  && access_is_read
  && writable_ancestors = []
  && not read_denied

(* valid_source: regular file, singly linked. *)
let valid_source_decision ~is_file ~nlink = is_file && nlink = 1

(* sealed_file shape: memfd "codex-sandbox", CLOEXEC |
   ALLOW_SEALING, seals WRITE|GROW|SHRINK|SEAL, reopened
   read-only for an independent offset. *)
let sealed_file_shape =
  ("codex-sandbox", [ "CLOEXEC"; "ALLOW_SEALING" ],
   [ "WRITE"; "GROW"; "SHRINK"; "SEAL" ], "reopen:/proc/self/fd")

(* same_file: (dev, ino) identity, never the spelling. *)
let same_file_decision a b = a = b

(* stderr_matches: stderr must be a regular file and some
   configured path must stat (follow) to the same object. *)
let stderr_matches_decision ~stderr_is_file ~stderr_identity
    ~path_identities =
  stderr_is_file
  && List.exists
       (fun identity -> identity = Some stderr_identity)
       path_identities

type prepare_gate =
  | Prepare_ok
  | Prepare_refused of string
  | Prepare_silent_none (* stderr aliases a credential *)

(* prepare gates in upstream order: helper, count, managed
   network, then per rule destination, canonical path, valid
   source, stderr alias (silent None), stdout alias, size,
   extraction selected bytes. *)
let prepare_gate_decision ~sandbox_is_linux_seccomp ~arg0_present
    ~rule_count ~has_managed_network ~url_prefixes_empty
    ~path_allowed ~source_valid ~stderr_alias ~stdout_alias
    ~file_bytes ~extraction_selected =
  if not (sandbox_is_linux_seccomp && arg0_present) then
    Prepare_refused "missing Linux helper"
  else if rule_count > max_credential_files then
    Prepare_refused "too many credential files"
  else if not has_managed_network then
    Prepare_refused "credential files require a managed network proxy"
  else if url_prefixes_empty then
    Prepare_refused "credential files require an HTTPS destination"
  else if not path_allowed then
    Prepare_refused "credential file requires a canonical read-only path"
  else if not source_valid then
    Prepare_refused "invalid credential source"
  else if stderr_alias then Prepare_silent_none
  else if stdout_alias then
    Prepare_refused "cannot redirect output to a credential file"
  else if file_bytes > max_file_bytes then
    Prepare_refused "credential file exceeds size limit"
  else if not extraction_selected then
    Prepare_refused "credential file extraction selected no bytes"
  else Prepare_ok

(* Per-file helper args triple, in rule order. *)
let prepare_args_decision files =
  List.concat_map
    (fun (path, source_fd, masked_fd) ->
      [ "--credential-file-path"; path;
        "--credential-file-source-fd"; string_of_int source_fd;
        "--credential-file-masked-fd"; string_of_int masked_fd ])
    files

(* stdin aliasing: a regular-file stdin is only allowed from a
   configured credential file, replaced by its masked clone;
   any other regular-file stdin refuses. *)
let stdin_decision ~stdin_is_file ~stdin_is_credential =
  if not stdin_is_file then Ok "inherit"
  else if stdin_is_credential then Ok "masked-clone-pipe"
  else
    Error
      "file masking only allows regular-file stdin from a \
       configured credential file"

(* Helper environment split: only PATH=/usr/bin:/bin plus the
   proxy keys stay in the helper env; everything else rides
   the sealed carrier, spliced after argv[0]. *)
let helper_env_decision env =
  let kept =
    List.filter (fun (key, _) -> List.mem key Routing.proxy_env_keys) env
  in
  let carried =
    List.filter
      (fun (key, _) -> not (List.mem key Routing.proxy_env_keys))
      env
  in
  (("PATH", "/usr/bin:/bin") :: kept, carried)

(* Output relay shape: regular-file stdout gets one pipe,
   shared with stderr iff same file; a distinct regular-file
   stderr is piped separately; terminals/pipes keep behavior. *)
let output_relay_decision ~stdout_is_file ~stderr_is_file
    ~same_stdout_stderr =
  match (stdout_is_file, stderr_is_file, same_stdout_stderr) with
  | true, true, true -> "one-pipe-shared"
  | true, true, false -> "stdout-pipe+stderr-pipe"
  | true, false, _ -> "stdout-pipe"
  | false, true, _ -> "stderr-pipe"
  | false, false, _ -> "inherit"

(* ---- credential_file.rs (16 bodies) ---- *)

let max_entries = 512

(* Projection::prepare shape: non-empty, equal lengths, at
   most 512, 2n distinct descriptors, all above stdio and
   live. *)
let projection_shape_decision ~paths ~sources ~replacements
    ~live_descriptors =
  let descriptors = sources @ replacements in
  let distinct = List.sort_uniq compare descriptors in
  if
    paths = []
    || List.length paths <> List.length sources
    || List.length paths <> List.length replacements
    || List.length paths > max_entries
    || List.length distinct <> List.length paths * 2
    || List.exists
         (fun fd -> fd <= 2 || not (List.mem fd live_descriptors))
         descriptors
  then Error "invalid credential file descriptors"
  else Ok ()

(* Standard descriptors: fifo, /dev/null (char 1:3) or tty
   only; a regular file or socket refuses. *)
let stdio_supported_decision kinds =
  List.for_all
    (fun (kind, rdev, is_tty) ->
      kind = 'p' || (kind = 'c' && (rdev = (1, 3) || is_tty)))
    kinds

(* Per-file prepare identity: valid source, current path is a
   file with the opened identity, path_allowed, single mount
   path. *)
let projection_file_decision ~source_valid ~current_is_file
    ~identity_matches ~path_allowed ~single_mount_path =
  if
    not
      (source_valid && current_is_file && identity_matches
       && path_allowed)
  then
    Error
      "credential requires a canonical, singly linked file with \
       read-only ancestors"
  else if not single_mount_path then
    Error "credential file has an alternate host mount"
  else Ok ()

(* Sealed replacement: regular file, seals WRITE|SHRINK|GROW
   (SEAL itself not required here), read-only access mode,
   distinct identity from the source. *)
let masked_valid_decision ~is_file ~seals ~accmode_readonly
    ~same_as_source =
  let required = [ "WRITE"; "SHRINK"; "GROW" ] in
  is_file
  && List.for_all (fun seal -> List.mem seal seals) required
  && accmode_readonly && not same_as_source

(* Duplicate projected path refuses; the same identity at two
   distinct paths is not refused by shape. *)
let duplicate_path_decision paths =
  if List.length (List.sort_uniq String.compare paths)
     <> List.length paths
  then Error "duplicate projected credential path"
  else Ok ()

(* apply: a "--" separator and a read-only root bind must
   already exist; neither is invented. *)
let apply_precondition_decision ~has_separator ~has_readonly_root =
  if not has_separator then
    Error "missing bubblewrap command separator"
  else if not has_readonly_root then
    Error "credential projection requires a read-only root bind"
  else Ok ()

type bind_op =
  | Bind_read
  | Bind_write
  | Bind_shared_memory
  | Bind_symlink
  | Bind_inert (* tmpfs/dir/remount/dev/proc/mask/empty/data *)

(* Later mounts: shared-memory and symlink binds are
   unsupported in the projection; inert ops pass. *)
let bind_op_decision = function
  | Bind_shared_memory | Bind_symlink ->
      Error "unsupported bind in credential projection"
  | Bind_read | Bind_write | Bind_inert -> Ok ()

(* No later host bind may reopen a protected subtree: identity
   match, or a credential path under the resolved source or
   under the destination, component-wise. *)
let overlapping_bind_decision ~identity_is_credential
    ~credential_paths ~resolved ~dest =
  if
    identity_is_credential
    || List.exists
         (fun path -> starts_with path resolved || starts_with path dest)
         credential_paths
  then Error "overlapping bind exposes a projected credential path"
  else Ok ()

(* Trusted-stage splice after the inner command:
   --verify-credential-procfs then the command-env fd. *)
let apply_splice_decision ~separator_index ~command_env_fd argv =
  let flags =
    [ "--verify-credential-procfs";
      "--credential-file-command-env-fd";
      string_of_int command_env_fd ]
  in
  List.concat
    (List.mapi
       (fun i arg ->
         if i = separator_index + 1 then arg :: flags else [ arg ])
       argv)

(* Tree walk entry classification, upstream order: /dev and
   /proc are fresh dirs, a credential path is Data 0o400, a
   credential identity elsewhere refuses, an ancestor dir is
   recreated with its mode, a symlink is recreated (target
   starting "--" refuses as ambiguous), anything else is a
   read-only fd bind. *)
type tree_entry =
  | Tree_fresh_dir
  | Tree_credential_data of int
  | Tree_ancestor_dir of int
  | Tree_symlink of string
  | Tree_read_bind

let tree_entry_decision ~path ~is_credential_path
    ~identity_is_credential ~is_parent ~is_dir ~mode ~is_symlink
    ~symlink_target =
  if path = "/dev" || path = "/proc" then Ok Tree_fresh_dir
  else if is_credential_path then Ok (Tree_credential_data 0o400)
  else if identity_is_credential then
    Error "credential file is visible at another installed path"
  else if is_parent then
    if not is_dir then
      Error "credential ancestor changed before projection"
    else Ok (Tree_ancestor_dir (mode land 0o777))
  else if is_symlink then
    if
      String.length symlink_target >= 2
      && String.sub symlink_target 0 2 = "--"
    then Error "ambiguous sibling symlink target"
    else Ok (Tree_symlink symlink_target)
  else Ok Tree_read_bind

(* Credential changed / disappeared between prepare and the
   tree walk refuses; the walk is capped at 512 entries and
   non-UTF-8 sibling names refuse. *)
let tree_walk_guard_decision ~count ~name_is_utf8
    ~credential_identity_matches ~credential_nlink
    ~remaining_files =
  if count > max_entries then
    Error "too many entries along credential paths"
  else if not name_is_utf8 then Error "non-UTF-8 sibling path"
  else if not credential_identity_matches || credential_nlink <> 1
  then Error "credential file changed before projection"
  else if remaining_files > 0 then
    Error "credential file disappeared before projection"
  else Ok ()

(* Tree splice: tmpfs root, walked entries, remount-read-only
   root replaces the read-only root bind in place. *)
let tree_splice_shape =
  [ "Tmpfs(None)@/"; "walked-entries"; "RemountReadOnly@/" ]

(* verify_procfs: pid 1, /proc/self -> "1", and every proc
   mount in mountinfo carries /proc's own device. *)
let verify_procfs_decision ~pid ~proc_self_target ~proc_device
    ~mountinfo =
  Hm.credential_verify_procfs_text ~pid ~proc_self_target
    ~proc_device ~mountinfo

(* restrict_descriptors: dumpable off, then close_range
   CLOEXEC from 3 to UINT_MAX; stdio untouched. *)
let restrict_descriptors_shape =
  [ "disable_process_dumping"; "close_range(3,UINT_MAX,CLOEXEC)" ]

(* refuse(): PermissionDenied with the verbatim reason. *)
let refuse_shape reason = ("PermissionDenied", reason)

(* Ancestors of credential paths (skip the path itself) are
   the recreated parent set. *)
let projection_parents paths =
  List.sort_uniq String.compare
    (List.concat_map
       (fun path ->
         let rec go acc p =
           let parent = Filename.dirname p in
           if parent = p then parent :: acc else go (parent :: acc) parent
         in
         match go [] path with _ :: rest -> rest | [] -> [])
       paths)

(* ---- credential_file_env.rs (8 bodies) ---- *)

let max_environment_bytes = 2 * 1024 * 1024

(* claim: fd above stdio, live, seals WRITE|GROW|SHRINK|SEAL,
   then CLOEXEC. *)
let env_claim_decision ~fd ~live ~seals =
  if fd <= 2 then Error "invalid command environment descriptor"
  else if not live then Error "Bad file descriptor (os error 9)"
  else if
    not
      (List.for_all
         (fun seal -> List.mem seal seals)
         [ "WRITE"; "GROW"; "SHRINK"; "SEAL" ])
  then Error "unsealed command environment"
  else Ok "cloexec"

(* read size cap: exactly 2 MiB passes, one byte over refuses. *)
let env_size_decision len =
  if len > max_environment_bytes then
    Error "protected command environment exceeds limit"
  else Ok ()

(* read JSON: an object of strings only. *)
let env_json_decision ~is_object_of_strings =
  if is_object_of_strings then Ok ()
  else Error "invalid protected command environment"

(* Entry validation over the collapsed map: no empty, '=' or
   NUL keys, no NUL values, no proxy env keys. *)
let env_entry_decision entries =
  Hm.credential_env_validate_entries
    ~proxy_env_keys:Routing.proxy_env_keys entries

(* Duplicate keys collapse last-wins before validation. *)
let env_collapse_decision entries = Hm.credential_env_collapse entries

(* exec merge: command env, then current proxy keys override;
   the attribution token is never restored from either side
   (carrier validation already refused it). *)
let env_exec_decision ~command_env ~current_env =
  Hm.credential_env_exec_env ~command_env ~current_env
    ~proxy_env_keys:Routing.proxy_env_keys

(* exec is env_clear first: nothing unlisted survives. *)
let env_exec_shape =
  [ "env_clear"; "envs(command)"; "envs(current-proxy-only)" ]

(* exec failure panic wording. *)
let env_exec_panic_decision error =
  Hm.credential_env_exec_panic error

(* ---- fd_mount.rs (8 bodies) ---- *)

(* Split at the first ':' only; the destination may contain
   further colons. *)
let fd_mount_split mount =
  match String.index_opt mount ':' with
  | None ->
      Error
        (Printf.sprintf
           "descriptor-backed mount must contain FD:DEST: %S" mount)
  | Some i ->
      Ok
        ( String.sub mount 0 i,
          String.sub mount (i + 1) (String.length mount - i - 1) )

(* Descriptor parse: Rust i32, optional sign, ASCII digits,
   range-checked; hex/underscore/space spellings refuse. *)
let fd_mount_descriptor_decision text =
  Hm.parse_mount_descriptor text

(* Standard descriptors refuse, naming the number. *)
let fd_mount_stdio_decision descriptor =
  if descriptor <= 2 then
    Error
      (Printf.sprintf
         "descriptor-backed mount cannot use a standard descriptor: %d"
         descriptor)
  else Ok ()

(* Each descriptor claimed once across the list. *)
let fd_mount_reuse_decision ~claimed descriptor =
  if List.mem descriptor claimed then
    Error
      (Printf.sprintf "descriptor-backed mount reuses descriptor %d"
         descriptor)
  else Ok ()

(* take_attachment: live check, ownership, CLOEXEC set. *)
let take_attachment_shape =
  [ "fcntl(F_GETFD)"; "from_raw_fd"; "fcntl(F_SETFD,CLOEXEC)" ]

(* Destination must be absolute (checked after claiming). *)
let fd_mount_destination_decision destination =
  if Pol.is_absolute destination then Ok ()
  else
    Error
      (Printf.sprintf
         "descriptor-backed mount destination must be absolute: %s"
         destination)

(* Descriptor identity must equal destination symlink_metadata
   identity; a symlink destination names itself, not its
   target. *)
let fd_mount_identity_decision ~descriptor_identity
    ~destination_identity ~destination =
  if descriptor_identity = destination_identity then Ok ()
  else
    Error
      (Printf.sprintf
         "descriptor-backed mount does not match its destination: %s"
         destination)

(* The claimed descriptor is closed immediately after
   verification, on success and on refusal alike. *)
let fd_mount_close_shape = "drop(file) after verify, always"

(* ---- inner_exe.rs (4 bodies) ---- *)

(* Hidden: never pin, never look for the separator. *)
let inner_exe_hidden_decision argv =
  Hm.inner_exe_pin_args ~proc_access:Hm.Proc_hidden ~fd:7
    ~fd_path_identity:None ~exe_identity:None argv

(* Fresh: pin unconditionally, replacing argv[separator+1]
   and inserting --inner-exe-fd after it. *)
let inner_exe_fresh_decision ~fd argv =
  Hm.inner_exe_pin_args ~proc_access:Hm.Proc_fresh ~fd
    ~fd_path_identity:None ~exe_identity:None argv

(* Inherited: pin only when the fd path resolves to the same
   object as the exe; an unresolvable side never pins. *)
let inner_exe_inherited_decision ~fd ~fd_path_identity ~exe_identity
    argv =
  Hm.inner_exe_pin_args ~proc_access:Hm.Proc_inherited ~fd
    ~fd_path_identity ~exe_identity argv

(* Missing separator (Fresh/Inherited) refuses; a separator
   with no inner command is the upstream index panic shape. *)
let inner_exe_separator_decision argv =
  Hm.inner_exe_pin_args ~proc_access:Hm.Proc_fresh ~fd:7
    ~fd_path_identity:None ~exe_identity:None argv

(* ---- wslg.rs (6 bodies) ---- *)

let wslg_alias = Codex_bwrap.wslg_distro_root

(* is_duplicate_root: a directory whose identity equals /
   is the duplicate; a non-directory or different identity
   is left untouched. *)
let duplicate_root_decision ~is_dir ~identity ~root_identity =
  is_dir && identity = root_identity

(* Missing path (NotFound/NotADirectory) is not a duplicate. *)
let duplicate_root_missing_decision = false

(* Other stat errors fall back to mountinfo identity; a
   missing root identity refuses rather than guessing. *)
let duplicate_root_mountinfo_decision ~mountinfo ~path =
  match Hm.mount_identity mountinfo "/" with
  | Error e -> Error e
  | Ok None -> Error "root mount identity is unavailable"
  | Ok (Some root) -> (
      match Hm.mount_identity mountinfo path with
      | Error e -> Error e
      | Ok identity -> Ok (identity = Some root))

(* Ambiguous mountinfo identity (differing duplicates)
   refuses; identical duplicates agree. *)
let mount_identity_decision mountinfo path =
  Hm.mount_identity mountinfo path

(* ensure_supported_path: the alias itself or anything under
   it refuses, component-wise; distro2 is a different tree. *)
let ensure_supported_decision ~path ~canonical =
  if
    starts_with path wslg_alias
    || (match canonical with
        | Some resolved -> starts_with resolved wslg_alias
        | None -> false)
  then
    Error
      (Printf.sprintf
         "restricted sandboxes do not support paths under %s: %s; \
          use the corresponding path under the primary filesystem \
          root instead"
         wslg_alias path)
  else Ok ()

(* A symlink spelling resolving under the alias refuses even
   when its own spelling is outside. *)
let ensure_supported_symlink_decision ~path ~canonical =
  ensure_supported_decision ~path ~canonical

(* ---- negative / constraint probes (52) ---- *)

type probe = { probe_name : string; probe_passed : bool }

let probe name passed = { probe_name = name; probe_passed = passed }

let prepare_ok_args =
  prepare_gate_decision ~sandbox_is_linux_seccomp:true
    ~arg0_present:true ~rule_count:1 ~has_managed_network:true
    ~url_prefixes_empty:false ~path_allowed:true ~source_valid:true
    ~stderr_alias:false ~stdout_alias:false ~file_bytes:10
    ~extraction_selected:true

let negative_probes =
  [ probe "credential path under proc refused"
      (not
         (path_allowed_decision ~path:"/proc/self/fd/9"
            ~canonical:(Some "/proc/self/fd/9") ~access_is_read:true
            ~writable_ancestors:[] ~read_denied:false));
    probe "credential path procfoo sibling allowed spelling"
      (path_allowed_decision ~path:"/procfoo/cred"
         ~canonical:(Some "/procfoo/cred") ~access_is_read:true
         ~writable_ancestors:[] ~read_denied:false);
    probe "credential path under dev refused"
      (not
         (path_allowed_decision ~path:"/dev/shm/cred"
            ~canonical:(Some "/dev/shm/cred") ~access_is_read:true
            ~writable_ancestors:[] ~read_denied:false));
    probe "credential path noncanonical spelling refused"
      (not
         (path_allowed_decision ~path:"/home/u//cred"
            ~canonical:(Some "/home/u/cred") ~access_is_read:true
            ~writable_ancestors:[] ~read_denied:false));
    probe "credential path writable ancestor refused"
      (not
         (path_allowed_decision ~path:"/home/u/cred"
            ~canonical:(Some "/home/u/cred") ~access_is_read:true
            ~writable_ancestors:[ "/home/u" ] ~read_denied:false));
    probe "credential path read denied refused"
      (not
         (path_allowed_decision ~path:"/home/u/cred"
            ~canonical:(Some "/home/u/cred") ~access_is_read:true
            ~writable_ancestors:[] ~read_denied:true));
    probe "credential source hardlink refused"
      (not (valid_source_decision ~is_file:true ~nlink:2)
       && valid_source_decision ~is_file:true ~nlink:1
       && not (valid_source_decision ~is_file:false ~nlink:1));
    probe "stderr alias identity matches"
      (stderr_matches_decision ~stderr_is_file:true
         ~stderr_identity:(8, 42) ~path_identities:[ Some (8, 42) ]
       && not
            (stderr_matches_decision ~stderr_is_file:false
               ~stderr_identity:(8, 42)
               ~path_identities:[ Some (8, 42) ]));
    probe "prepare stderr alias silent none"
      (prepare_gate_decision ~sandbox_is_linux_seccomp:true
         ~arg0_present:true ~rule_count:1 ~has_managed_network:true
         ~url_prefixes_empty:false ~path_allowed:true
         ~source_valid:true ~stderr_alias:true ~stdout_alias:false
         ~file_bytes:10 ~extraction_selected:true
       = Prepare_silent_none
       && prepare_ok_args = Prepare_ok);
    probe "prepare stdout alias refused"
      (prepare_gate_decision ~sandbox_is_linux_seccomp:true
         ~arg0_present:true ~rule_count:1 ~has_managed_network:true
         ~url_prefixes_empty:false ~path_allowed:true
         ~source_valid:true ~stderr_alias:false ~stdout_alias:true
         ~file_bytes:10 ~extraction_selected:true
       = Prepare_refused
           "cannot redirect output to a credential file");
    probe "prepare oversize and count refused"
      (prepare_gate_decision ~sandbox_is_linux_seccomp:true
         ~arg0_present:true ~rule_count:65 ~has_managed_network:true
         ~url_prefixes_empty:false ~path_allowed:true
         ~source_valid:true ~stderr_alias:false ~stdout_alias:false
         ~file_bytes:10 ~extraction_selected:true
       = Prepare_refused "too many credential files"
       && prepare_gate_decision ~sandbox_is_linux_seccomp:true
            ~arg0_present:true ~rule_count:1 ~has_managed_network:true
            ~url_prefixes_empty:false ~path_allowed:true
            ~source_valid:true ~stderr_alias:false
            ~stdout_alias:false ~file_bytes:(max_file_bytes + 1)
            ~extraction_selected:true
          = Prepare_refused "credential file exceeds size limit");
    probe "stdin regular file noncredential refused"
      (match
         stdin_decision ~stdin_is_file:true ~stdin_is_credential:false
       with Error _ -> true | Ok _ -> false);
    probe "helper env keeps proxy only"
      (let kept, carried =
         helper_env_decision
           [ ("HTTP_PROXY", "http://127.0.0.1:9"); ("SECRET", "x") ]
       in
       kept
       = [ ("PATH", "/usr/bin:/bin");
           ("HTTP_PROXY", "http://127.0.0.1:9") ]
       && carried = [ ("SECRET", "x") ]);
    probe "projection shape empty refused"
      (projection_shape_decision ~paths:[] ~sources:[]
         ~replacements:[] ~live_descriptors:[]
       = Error "invalid credential file descriptors");
    probe "projection shape stdio descriptor refused"
      (match
         projection_shape_decision ~paths:[ "/a/cred" ] ~sources:[ 2 ]
           ~replacements:[ 9 ] ~live_descriptors:[ 2; 9 ]
       with Error _ -> true | Ok () -> false);
    probe "projection shape duplicate descriptor refused"
      (match
         projection_shape_decision ~paths:[ "/a/cred" ] ~sources:[ 9 ]
           ~replacements:[ 9 ] ~live_descriptors:[ 9 ]
       with Error _ -> true | Ok () -> false);
    probe "projection shape over 512 refused"
      (let paths = List.init 513 (fun i -> "/a/" ^ string_of_int i) in
       let fds = List.init 513 (fun i -> i + 3) in
       let fds2 = List.init 513 (fun i -> i + 1000) in
       match
         projection_shape_decision ~paths ~sources:fds
           ~replacements:fds2 ~live_descriptors:(fds @ fds2)
       with Error _ -> true | Ok () -> false);
    probe "stdio regular file refused fifo null tty allowed"
      (stdio_supported_decision
         [ ('p', (0, 0), false); ('c', (1, 3), false);
           ('c', (5, 0), true) ]
       && not
            (stdio_supported_decision
               [ ('f', (0, 0), false); ('p', (0, 0), false);
                 ('p', (0, 0), false) ]));
    probe "projection alternate mount refused"
      (projection_file_decision ~source_valid:true
         ~current_is_file:true ~identity_matches:true
         ~path_allowed:true ~single_mount_path:false
       = Error "credential file has an alternate host mount");
    probe "masked unsealed or writable refused"
      (masked_valid_decision ~is_file:true
         ~seals:[ "WRITE"; "SHRINK"; "GROW" ] ~accmode_readonly:true
         ~same_as_source:false
       && not
            (masked_valid_decision ~is_file:true
               ~seals:[ "WRITE"; "SHRINK" ] ~accmode_readonly:true
               ~same_as_source:false)
       && not
            (masked_valid_decision ~is_file:true
               ~seals:[ "WRITE"; "SHRINK"; "GROW" ]
               ~accmode_readonly:false ~same_as_source:false)
       && not
            (masked_valid_decision ~is_file:true
               ~seals:[ "WRITE"; "SHRINK"; "GROW" ]
               ~accmode_readonly:true ~same_as_source:true));
    probe "duplicate projected path refused"
      (duplicate_path_decision [ "/a/cred"; "/a/cred" ]
       = Error "duplicate projected credential path"
       && duplicate_path_decision [ "/a/cred"; "/b/cred" ] = Ok ());
    probe "apply missing separator or root refused"
      (apply_precondition_decision ~has_separator:false
         ~has_readonly_root:true
       = Error "missing bubblewrap command separator"
       && apply_precondition_decision ~has_separator:true
            ~has_readonly_root:false
          = Error "credential projection requires a read-only root bind");
    probe "apply symlink and shm binds refused"
      (bind_op_decision Bind_symlink
       = Error "unsupported bind in credential projection"
       && bind_op_decision Bind_shared_memory
          = Error "unsupported bind in credential projection"
       && bind_op_decision Bind_inert = Ok ());
    probe "overlapping bind resolved prefix refused"
      (overlapping_bind_decision ~identity_is_credential:false
         ~credential_paths:[ "/home/u/cred" ] ~resolved:"/home/u"
         ~dest:"/elsewhere"
       = Error "overlapping bind exposes a projected credential path");
    probe "overlapping bind dest prefix refused"
      (overlapping_bind_decision ~identity_is_credential:false
         ~credential_paths:[ "/home/u/cred" ] ~resolved:"/elsewhere"
         ~dest:"/home"
       = Error "overlapping bind exposes a projected credential path"
       && overlapping_bind_decision ~identity_is_credential:false
            ~credential_paths:[ "/home/u/cred" ]
            ~resolved:"/home/u2" ~dest:"/home/u2"
          = Ok ());
    probe "tree credential data mode 0400"
      (tree_entry_decision ~path:"/home/u/cred"
         ~is_credential_path:true ~identity_is_credential:true
         ~is_parent:false ~is_dir:false ~mode:0o600 ~is_symlink:false
         ~symlink_target:""
       = Ok (Tree_credential_data 0o400));
    probe "tree credential identity elsewhere refused"
      (tree_entry_decision ~path:"/home/u/alias"
         ~is_credential_path:false ~identity_is_credential:true
         ~is_parent:false ~is_dir:false ~mode:0o600 ~is_symlink:false
         ~symlink_target:""
       = Error "credential file is visible at another installed path");
    probe "tree symlink dashdash target refused"
      (tree_entry_decision ~path:"/home/u/link"
         ~is_credential_path:false ~identity_is_credential:false
         ~is_parent:false ~is_dir:false ~mode:0o777 ~is_symlink:true
         ~symlink_target:"--bind"
       = Error "ambiguous sibling symlink target");
    probe "tree walk count and disappeared refused"
      (tree_walk_guard_decision ~count:513 ~name_is_utf8:true
         ~credential_identity_matches:true ~credential_nlink:1
         ~remaining_files:0
       = Error "too many entries along credential paths"
       && tree_walk_guard_decision ~count:3 ~name_is_utf8:true
            ~credential_identity_matches:true ~credential_nlink:1
            ~remaining_files:1
          = Error "credential file disappeared before projection");
    probe "verify procfs foreign proc refused"
      (match
         verify_procfs_decision ~pid:1 ~proc_self_target:"1"
           ~proc_device:"0:20"
           ~mountinfo:
             "1 0 0:20 / /proc rw - proc proc rw\n\
              2 0 0:99 / /hostproc rw - proc proc rw\n"
       with Error _ -> true | Ok () -> false);
    probe "verify procfs non pid1 refused"
      (verify_procfs_decision ~pid:42 ~proc_self_target:"42"
         ~proc_device:"0:20" ~mountinfo:""
       = Error "credential files require fresh PID and proc namespaces"
       && verify_procfs_decision ~pid:1 ~proc_self_target:"1"
            ~proc_device:"0:20"
            ~mountinfo:"1 0 0:20 / /proc rw - proc proc rw\n"
          = Ok ());
    probe "env claim stdio and unsealed refused"
      (env_claim_decision ~fd:2 ~live:true
         ~seals:[ "WRITE"; "GROW"; "SHRINK"; "SEAL" ]
       = Error "invalid command environment descriptor"
       && env_claim_decision ~fd:9 ~live:true
            ~seals:[ "WRITE"; "GROW"; "SHRINK" ]
          = Error "unsealed command environment");
    probe "env size cap boundary"
      (env_size_decision max_environment_bytes = Ok ()
       && env_size_decision (max_environment_bytes + 1)
          = Error "protected command environment exceeds limit");
    probe "env proxy and attribution keys smuggled refused"
      (List.for_all
         (fun entries ->
           match env_entry_decision entries with
           | Error _ -> true
           | Ok _ -> false)
         [ [ ("HTTP_PROXY", "http://x") ];
           [ (Hm.proxy_attribution_token_env_key, "tok") ] ]);
    probe "env empty equals nul keys refused"
      (List.for_all
         (fun entries ->
           match env_entry_decision entries with
           | Error _ -> true
           | Ok _ -> false)
         [ [ ("", "v") ]; [ ("A=B", "v") ]; [ ("A\000B", "v") ];
           [ ("A", "v\000") ] ]
       && env_entry_decision [] = Ok []);
    probe "env duplicate last clean allowed"
      (env_entry_decision [ ("A", "bad\000"); ("A", "clean") ]
       = Ok [ ("A", "clean") ]);
    probe "env exec proxy overrides attribution dropped"
      (env_exec_decision
         ~command_env:[ ("HTTP_PROXY", "old"); ("A", "1") ]
         ~current_env:
           [ ("HTTP_PROXY", "new");
             (Hm.proxy_attribution_token_env_key, "tok");
             ("UNLISTED", "x") ]
       = [ ("A", "1"); ("HTTP_PROXY", "new") ]);
    probe "fd mount missing colon refused"
      (match fd_mount_split "7/tmp" with
       | Error _ -> true
       | Ok _ -> false);
    probe "fd mount descriptor spellings"
      (fd_mount_descriptor_decision "+7" = Some 7
       && fd_mount_descriptor_decision "007" = Some 7
       && fd_mount_descriptor_decision "0x7" = None
       && fd_mount_descriptor_decision "7 " = None
       && fd_mount_descriptor_decision " 7" = None
       && fd_mount_descriptor_decision "7_0" = None
       && fd_mount_descriptor_decision "2147483648" = None
       && fd_mount_descriptor_decision "" = None);
    probe "fd mount stdio and reuse refused"
      ((match fd_mount_stdio_decision 2 with
        | Error _ -> true
        | Ok () -> false)
       && (match fd_mount_reuse_decision ~claimed:[ 7 ] 7 with
           | Error _ -> true
           | Ok () -> false));
    probe "fd mount relative destination refused"
      (match fd_mount_destination_decision "relative/path" with
       | Error _ -> true
       | Ok () -> false);
    probe "fd mount identity mismatch refused"
      (match
         fd_mount_identity_decision ~descriptor_identity:(8, 1)
           ~destination_identity:(8, 2) ~destination:"/tmp/x"
       with Error _ -> true | Ok () -> false);
    probe "production verify fd mounts bad spellings refused"
      (List.for_all
         (fun mount ->
           match Hm.verify_fd_mounts [ mount ] with
           | Error _ -> true
           | Ok () -> false)
         [ "x:/tmp"; "2:/tmp"; "+2:/tmp"; "0x7:/tmp";
           "2147483648:/tmp"; "7tmp"; ":/tmp" ]
       && Hm.verify_fd_mounts [] = Ok ());
    probe "inner exe hidden never pins"
      (inner_exe_hidden_decision [ "bwrap"; "cmd" ]
       = Ok ([ "bwrap"; "cmd" ], false));
    probe "inner exe fresh pins"
      (inner_exe_fresh_decision ~fd:9 [ "bwrap"; "--"; "cmd"; "arg" ]
       = Ok
           ( [ "bwrap"; "--"; "/proc/self/fd/9"; "--inner-exe-fd=9";
               "arg" ],
             true ));
    probe "inner exe inherited mismatch no pin"
      (let identity ino =
         { Hm.dev_major = 8; dev_minor = 1; rdev_major = 0;
           rdev_minor = 0; kind = 'f'; nlink = 1; mode = 0o100755;
           size = 1; ctime = 0; ctime_nsec = 0; ino }
       in
       inner_exe_inherited_decision ~fd:9
         ~fd_path_identity:(Some (identity 1L))
         ~exe_identity:(Some (identity 2L))
         [ "bwrap"; "--"; "cmd" ]
       = Ok ([ "bwrap"; "--"; "cmd" ], false)
       && inner_exe_inherited_decision ~fd:9
            ~fd_path_identity:(Some (identity 1L))
            ~exe_identity:(Some (identity 1L))
            [ "bwrap"; "--"; "cmd" ]
          |> (function Ok (_, true) -> true | _ -> false));
    probe "inner exe missing separator refused"
      (inner_exe_separator_decision [ "bwrap"; "cmd" ]
       = Error "missing inner command");
    probe "wslg duplicate root identity"
      (duplicate_root_decision ~is_dir:true ~identity:(8, 2)
         ~root_identity:(8, 2)
       && not
            (duplicate_root_decision ~is_dir:false ~identity:(8, 2)
               ~root_identity:(8, 2))
       && not duplicate_root_missing_decision);
    probe "wslg mountinfo ambiguous refused"
      (match
         mount_identity_decision
           "1 0 8:1 / / rw - ext4 /dev/sda rw\n\
            2 0 8:2 / / rw - ext4 /dev/sdb rw\n"
           "/"
       with Error _ -> true | Ok _ -> false);
    probe "wslg alias path refused distro2 allowed"
      ((match
          ensure_supported_decision ~path:"/mnt/wslg/distro/home"
            ~canonical:None
        with Error _ -> true | Ok () -> false)
       && ensure_supported_decision ~path:"/mnt/wslg/distro2/home"
            ~canonical:None
          = Ok ()
       && (match
             ensure_supported_symlink_decision ~path:"/home/u/link"
               ~canonical:(Some "/mnt/wslg/distro/home")
           with Error _ -> true | Ok () -> false));
    probe "production masked sealed replacement accepted"
      (let fd = Hm.sealed_file "masked" in
       let dummy =
         { Hm.dev_major = -1; dev_minor = -1; rdev_major = 0;
           rdev_minor = 0; kind = 'f'; nlink = 1; mode = 0o100600;
           size = 1; ctime = 0; ctime_nsec = 0; ino = -1L }
       in
       let accepted =
         Hm.credential_masked_valid ~masked_fd:fd
           ~source_identity:dummy
         = Ok true
       in
       let same_refused =
         Hm.credential_masked_valid ~masked_fd:fd
           ~source_identity:(Hm.identity_of_fd fd)
         = Ok false
       in
       Unix.close (Obj.magic fd : Unix.file_descr);
       accepted && same_refused);
    probe "production projection data mode 0400"
      (let mounts =
         Mp.credential_projection_apply []
           ~credential_files:[ ("/home/u/cred", 9) ]
       in
       List.exists
         (fun (mount : Codex_bwrap.mount) ->
           match mount.Codex_bwrap.op with
           | Codex_bwrap.Data (_, mode) -> mode = 0o400
           | _ -> false)
         mounts) ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes

let deepened_bodies =
  [ (* linux_credential_files.rs *)
    "path_allowed"; "valid_source"; "sealed_file"; "same_file";
    "stderr_matches"; "prepare_gates"; "prepare_args";
    "stdin_alias"; "helper_env_split"; "output_relay";
    (* credential_file.rs *)
    "projection_prepare_shape"; "stdio_supported";
    "projection_file_identity"; "masked_sealed_valid";
    "duplicate_projected_path"; "apply_preconditions";
    "apply_bind_op_gate"; "apply_overlapping_bind";
    "apply_trusted_splice"; "tree_entry_classify";
    "tree_walk_guards"; "tree_splice"; "verify_procfs";
    "restrict_descriptors"; "refuse_permission_denied";
    "projection_parents";
    (* credential_file_env.rs *)
    "env_claim"; "env_read_size"; "env_read_json";
    "env_entry_validation"; "env_collapse_last_wins";
    "env_exec_merge"; "env_exec_clear_shape"; "env_exec_panic";
    (* fd_mount.rs *)
    "fd_mount_split"; "fd_mount_descriptor_parse";
    "fd_mount_stdio_gate"; "fd_mount_reuse_gate";
    "take_attachment"; "fd_mount_destination_gate";
    "fd_mount_identity_gate"; "fd_mount_close_after_verify";
    (* inner_exe.rs *)
    "pin_if_visible_hidden"; "pin_if_visible_fresh";
    "pin_if_visible_inherited"; "pin_if_visible_separator";
    (* wslg.rs *)
    "is_duplicate_root"; "is_duplicate_root_missing";
    "is_duplicate_root_mountinfo"; "mount_identity";
    "ensure_supported_path"; "ensure_supported_path_symlink" ]

let deepened_count = List.length deepened_bodies
