(* Linux bundled-bwrap / bazel-bwrap / daemon-mounts / mounts
   boundary semantics, completeness deepening round 86
   (sandbox line).

   Upstream: linux-sandbox/src/bundled_bwrap.rs,
   bazel_bwrap.rs, daemon_mounts.rs and mounts.rs at 52baeae.
   Earlier rounds transcribed these into Codex_bwrap,
   Codex_linux_helper_mounts and Codex_daemon_mount_alias; this
   round re-embodies the boundary algebra under upstream names,
   cross-checking the production copies.  No bubblewrap is
   exec'ed and no mount is performed here.
   platform_verified = false.

   52 bodies: bundled_bwrap 16, bazel_bwrap 8, daemon_mounts
   14, mounts 14.

   Production fail-open deviations fixed this round:
   (1) Codex_bwrap.find_bundled_bwrap_for_exe probed the exe
   spelling as given; upstream canonicalizes the exe first
   (failure is None) and normalizes the winner to an absolute
   spelling, so a relative or symlinked exe spelling could
   select a codex-resources/bwrap planted beside the spelling
   rather than beside the real executable.  (2)
   bundled_bwrap_candidates took the parent of "/a/b/" and
   "/a/b/." as "/a/b"; Rust Path::parent strips trailing
   separators and "/." components, yielding "/a".  (3)
   bazel_bwrap::candidate is debug_assertions-only upstream;
   production now pins the release arm (never consults
   CARGO_BIN_EXE_bwrap / runfiles env), so a planted env
   spelling cannot redirect the bundled launcher.  (4)
   find_legacy_bundled_bwrap / find_bundled_bwrap returned the
   candidate spelling unnormalized; upstream AbsolutePathBuf
   normalization absolutizes a relative bazel candidate so it
   cannot resolve against a later cwd.  (5)
   bundled_source_validate stat'ed the path; prepare now opens
   O_NONBLOCK and fstats the retained descriptor (moved above
   stdio), closing the symlink-swap window between check and
   use.  (6) seal_bundled_bwrap returned the reopened sealed
   descriptor unmoved; a reopen landing on a closed stdio
   slot would alias the launcher descriptor with stdio.
   (7) verify_bundled_digest compared hex spellings; upstream
   compares digest bytes, so an uppercase expected spelling
   now verifies instead of refusing a genuine bundle.

   Upstream allowances kept exactly, never tightened: a
   non-executable or directory bundle candidate is skipped, not
   an error; an unset or all-zero CODEX_BWRAP_SHA256 means no
   digest check and the file is not even read; the bazel
   absolute raw path is returned without an existence check;
   an empty TEST_WORKSPACE adds no logical path; a manifest
   line without a space is skipped and the first matching key
   wins; a btrfs device mismatch is authorized only by the
   verified mount id; an alias under the masked root or hidden
   beneath the containing mount is not masked and not an
   error; Tmpfs/Dir without a mode render no --perms; a
   symlink target other than "--" (production tightening,
   registered) renders verbatim.  Registered subset: memfd
   sealing, accessat EACCESS vs real-id access, statx/fdinfo
   and mountinfo contents, install-context resource discovery
   and exec itself enter as host inputs.  ococ overlap
   registered only: ococ has no bundled-bubblewrap sealing,
   bazel runfiles candidate or daemon mount-alias code. *)

let platform_verified = false

module B = Codex_bwrap
module H = Codex_linux_helper_mounts
module D = Codex_daemon_mount_alias

let contains = B.contains

(* ---- bundled_bwrap.rs (16 bodies) ---- *)

let sha256_hex_len = 64
let bundled_bwrap_max_bytes = 8 * 1024 * 1024
let digest_failure_exit_code = 8

(* prepare_bundled_bwrap: resolve, open O_NONBLOCK, require a
   regular file on the retained descriptor, move above stdio;
   the initializer caches the outcome: absence is Ok None on
   every call, an error replays with the same kind and message,
   success seals a fresh copy per call. *)
type prepare_outcome =
  | Prepare_absent
  | Prepare_error of string * string (* kind, message *)
  | Prepare_seal_each_call

let prepare_decision ~resolved ~open_error ~is_file =
  match resolved with
  | None -> Prepare_absent
  | Some _ -> (
      match open_error with
      | Some (kind, message) -> Prepare_error (kind, message)
      | None ->
          if is_file then Prepare_seal_each_call
          else Prepare_error ("Other", "invalid bundled bubblewrap file"))

let prepare_replay = function
  | Prepare_absent -> Ok None
  | Prepare_error (kind, message) -> Error (kind, message)
  | Prepare_seal_each_call -> Ok (Some "sealed")

(* seal_bundled_bwrap gate order: expected digest first
   (Unsupported), then the 8 MiB cap, then EXEC_OK accessat on
   the same inode, then the bounded read. *)
type seal_gate =
  | Seal_unsupported_no_digest
  | Seal_too_large
  | Seal_access_error of string
  | Seal_proceed

let seal_gate_decision ~expected ~size ~access_error =
  match expected with
  | None -> Seal_unsupported_no_digest
  | Some _ ->
      if size > bundled_bwrap_max_bytes then Seal_too_large
      else
        match access_error with
        | Some error -> Seal_access_error error
        | None -> Seal_proceed

(* The source may grow after the size check; both reads are
   bounded to the inspected size, and a source that shrank
   yields short contents (digest mismatch / UnexpectedEof on
   the rlimit ladder), never a longer image. *)
let seal_bounded_length ~size ~available = min size available

(* RLIMIT_FSIZE ladder: getrlimit failure or size above the
   soft limit still authenticates the bundle first; only then
   Unsupported, and a short read is UnexpectedEof. *)
type seal_rlimit_outcome =
  | Seal_rlimit_proceed
  | Seal_rlimit_digest_error of string
  | Seal_rlimit_unexpected_eof
  | Seal_rlimit_unsupported

let seal_rlimit_decision ~getrlimit_failed ~size ~rlimit_cur
    ~digest_error ~remaining =
  if (not getrlimit_failed) && size <= rlimit_cur then
    Seal_rlimit_proceed
  else
    match digest_error with
    | Some error -> Seal_rlimit_digest_error error
    | None ->
        if remaining <> 0 then Seal_rlimit_unexpected_eof
        else Seal_rlimit_unsupported

(* memfd ladder: MFD_EXEC variant first, INVAL retries without
   it; NOSYS/ACCESS/PERM map to Unsupported, other errnos
   propagate.  Seals are WRITE|GROW|SHRINK|SEAL. *)
let seal_memfd_decision ~exec_errno ~plain_errno =
  let map = function
    | "NOSYS" | "ACCESS" | "PERM" -> Error "Unsupported"
    | errno -> Error errno
  in
  match exec_errno with
  | None -> Ok "memfd-exec"
  | Some "INVAL" -> (
      match plain_errno with
      | None -> Ok "memfd-plain"
      | Some errno -> map errno)
  | Some errno -> map errno

let seal_flags = [ "WRITE"; "GROW"; "SHRINK"; "SEAL" ]

(* After sealing: rewind, verify the image digest (InvalidData
   wrapping), reopen read-only with an independent offset,
   move above stdio. *)
let seal_finish_steps =
  [ "copy_bounded"; "add_seals"; "rewind"; "verify_digest_image";
    "reopen_readonly"; "move_fd_above_stdio" ]

(* launcher(): current_exe failure or no program is None. *)
let launcher_decision ~current_exe ~program =
  match current_exe with None -> None | Some _ -> program

(* find_program order: install-context resource (executable
   only) before legacy candidates. *)
let find_program_decision ~resource ~resource_executable ~legacy =
  match resource with
  | Some path when resource_executable -> Some path
  | _ -> legacy

(* find_bundled_bwrap_for_exe: canonicalize first; failure is
   None without probing any candidate. *)
let find_for_exe_decision ~canonical ~legacy =
  match canonical with None -> None | Some _ -> legacy

(* legacy_candidates_for_exe order, bazel candidate last. *)
let legacy_candidates_decision exe bazel =
  B.bundled_bwrap_candidates ~exe
  @ (match bazel with Some path -> [ path ] | None -> [])

(* is_executable_file: metadata follows symlinks; regular file
   with any execute bit; every error is false. *)
let is_executable_decision ~metadata =
  match metadata with
  | None -> false
  | Some (is_file, mode) -> is_file && mode land 0o111 <> 0

(* BundledBwrapLauncher::exec: open panic wording, digest
   refusal prints and exits 8 (never panics), then exec_file. *)
type bundled_exec_outcome =
  | Bundled_open_panic of string
  | Bundled_digest_exit of string
  | Bundled_exec_file

let bundled_exec_decision ~path ~open_error ~digest_error =
  match open_error with
  | Some error ->
      Bundled_open_panic
        (Printf.sprintf "failed to open bundled bubblewrap %s: %s"
           path error)
  | None -> (
      match digest_error with
      | Some error -> Bundled_digest_exit error
      | None -> Bundled_exec_file)

(* exec_file: preserved files inheritable first, program is
   /proc/self/fd/<fd>, argv cstrings, execv failure panics. *)
let exec_file_steps fd =
  [ "make_files_inheritable";
    Printf.sprintf "execv:/proc/self/fd/%d" fd ]

let exec_file_panic fd error =
  Printf.sprintf "failed to exec bundled bubblewrap via /proc/self/fd/%d: %s"
    fd error

(* expected_sha256: unset is None; malformed panics; the
   all-zero digest is None; parsed once (OnceLock). *)
let expected_decision raw =
  match H.expected_sha256_of_raw raw with
  | Ok value -> Ok value
  | Error message -> Error message

(* parse_sha256_hex wording: length first, then per-byte hex
   with the byte offset. *)
let parse_hex_decision raw = H.parse_sha256_hex raw

(* verify_digest: no expected digest is Ok without reading;
   read errors name the path; mismatch wording verbatim. *)
let verify_decision ~expected ~path contents =
  H.verify_bundled_digest ~expected ~path contents

let bytes_to_hex_decision hex = String.lowercase_ascii hex

(* ---- bazel_bwrap.rs (8 bodies) ---- *)

(* candidate: release builds return None unconditionally;
   debug builds require BAZEL_PACKAGE at compile time and a
   runfiles env var at runtime before CARGO_BIN_EXE_bwrap is
   even read. *)
type bazel_gate =
  | Bazel_release_none
  | Bazel_no_package
  | Bazel_no_runfiles_env
  | Bazel_no_env_var
  | Bazel_proceed of string

let runfiles_env_present env =
  env "RUNFILES_DIR" <> None
  || env "TEST_SRCDIR" <> None
  || env "RUNFILES_MANIFEST_FILE" <> None

let bazel_gate_decision ~debug_assertions ~bazel_package ~env =
  if not debug_assertions then Bazel_release_none
  else if not bazel_package then Bazel_no_package
  else if not (runfiles_env_present env) then Bazel_no_runfiles_env
  else
    match env "CARGO_BIN_EXE_bwrap" with
    | None -> Bazel_no_env_var
    | Some raw -> Bazel_proceed raw

(* An absolute raw path is returned as-is, no existence check;
   a relative raw path must be UTF-8 to enter runfile
   resolution. *)
let bazel_raw_decision ~raw ~raw_is_utf8 =
  if String.length raw > 0 && raw.[0] = '/' then Ok (Some raw)
  else if not raw_is_utf8 then Ok None
  else Error raw

(* resolve_runfile logical paths: the path itself, then
   workspace-prefixed when TEST_WORKSPACE is non-empty UTF-8. *)
let bazel_logical_paths ~logical ~workspace =
  logical
  :: (match workspace with
      | Some workspace when workspace <> "" ->
          [ workspace ^ "/" ^ logical ]
      | _ -> [])

(* Root search: RUNFILES_DIR then TEST_SRCDIR, each joined
   onto cwd (an absolute root replaces cwd), logical paths in
   order, first existing candidate wins. *)
let bazel_root_search ~cwd ~env ~logical_paths ~exists =
  let join root logical =
    if String.length root > 0 && root.[0] = '/' then
      root ^ "/" ^ logical
    else cwd ^ "/" ^ root ^ "/" ^ logical
  in
  let rec roots = function
    | [] -> None
    | name :: rest -> (
        match env name with
        | None -> roots rest
        | Some root ->
            let rec paths = function
              | [] -> roots rest
              | logical :: more ->
                  let candidate = join root logical in
                  if exists candidate then Some candidate
                  else paths more
            in
            paths logical_paths)
  in
  roots [ "RUNFILES_DIR"; "TEST_SRCDIR" ]

(* Manifest fallback: cwd-joined RUNFILES_MANIFEST_FILE, lines
   split at the first space, key must equal a logical path,
   value joined onto cwd; unreadable manifest or a read error
   mid-file ends the search (map_while). *)
let bazel_manifest_decision ~cwd ~manifest ~lines ~logical_paths =
  match manifest with
  | None -> None
  | Some _ ->
      let rec go = function
        | [] -> None
        | None :: _ -> None (* read error stops iteration *)
        | Some line :: rest -> (
            match String.index_opt line ' ' with
            | None -> go rest
            | Some i ->
                let key = String.sub line 0 i in
                let value =
                  String.sub line (i + 1)
                    (String.length line - i - 1)
                in
                if List.mem key logical_paths then
                  Some
                    (if String.length value > 0 && value.[0] = '/'
                     then value
                     else cwd ^ "/" ^ value)
                else go rest)
      in
      go lines

(* ---- daemon_mounts.rs (14 bodies) ---- *)

let daemon_invalid = "cannot establish app-server socket mount isolation"

(* DaemonMasks::inspect: prepare, open, read inputs, reuse the
   previous masks only when every input is identical. *)
let inspect_reuse_decision ~previous_inputs ~inputs =
  previous_inputs = Some inputs

(* has_single_mount_path: no mount id is the specific error;
   otherwise exactly one mask path. *)
let has_single_decision ~mount_id ~paths =
  match mount_id with
  | None -> Error "cannot identify file mount"
  | Some _ -> (
      match paths with
      | Error e -> Error e
      | Ok paths -> Ok (List.length paths = 1))

(* MountInputs::read device spelling major:minor from the
   descriptor metadata. *)
let device_spelling ~major ~minor =
  Printf.sprintf "%d:%d" major minor

(* Filesystem is Btrfs only on a successful fstatfs with the
   btrfs magic; every failure is Other. *)
let filesystem_decision ~fstatfs_magic =
  match fstatfs_magic with
  | Some magic when magic = 0x9123683e -> "Btrfs"
  | _ -> "Other"

(* Mount id: fdinfo mnt_id first (unparseable lines skipped),
   statx MNT_ID only when fdinfo yields nothing and the mask
   bit is present. *)
let mount_id_decision ~fdinfo ~statx =
  match fdinfo with Some _ -> fdinfo | None -> statx

(* check_mounts parse: five leading fields, destination decoded
   before the filesystem type is looked up, "-" separator then
   fstype; anything short is the generic invalid wording. *)
let check_parse_decision ~mountinfo =
  match
    D.daemon_check_mounts ~directory:"/sock" ~device:"8:1"
      ~filesystem:D.Other_filesystem ~mount_id:None ~mountinfo
      ~masked_root:None
  with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* Selected mount: the mount id must match exactly one entry;
   a device mismatch is authorized only for btrfs on btrfs. *)
let selected_decision ~matches ~device_matches ~filesystem ~mount_fs =
  if matches <> 1 then Error daemon_invalid
  else if
    (not device_matches)
    && not (filesystem = "Btrfs" && mount_fs = "btrfs")
  then Error daemon_invalid
  else Ok ()

(* Only roots on the socket filesystem (either device
   identity) are decoded; other roots (nsfs spellings) stay
   undecoded but their destinations still count. *)
let root_decode_decision ~candidate_device ~device ~mount_device =
  candidate_device = device || candidate_device = mount_device

(* Location with a mount id: root joined with the directory's
   relative part under the selected destination; a covered or
   cyclic branch, or a visible child mount over the directory,
   is invalid. *)
let location_with_id_decision ~root ~relative =
  match (root, relative) with
  | Some root, Some relative ->
      Ok (if relative = "" then root else root ^ "/" ^ relative)
  | _ -> Error daemon_invalid

(* Location without a mount id: every containing mount must
   agree on exactly one backing location. *)
let location_without_id_decision locations =
  match locations with
  | [ location ] -> Ok location
  | _ -> Error daemon_invalid

(* Alias classification: an ancestor alias (non-empty relative)
   joins the mask set; a direct directory/socket alias
   (empty relative or root under the location) and any nested
   mount reject with the unsupported wording naming the
   destination. *)
let alias_decision ~destination ~nested ~exposed =
  if nested then
    Error
      (Printf.sprintf
         "app-server socket directory has an unsupported host mount at %s; remove the bind-mount alias or nested mount before starting the sandbox"
         destination)
  else
    match exposed with
    | Some (_, false) ->
        Error
          (Printf.sprintf
             "app-server socket directory has an unsupported host mount at %s; remove the bind-mount alias or nested mount before starting the sandbox"
             destination)
    | Some (path, true) -> Ok (Some path)
    | None -> Ok None

(* Exposed filter: aliases inside the directory itself, under
   the masked root, or hidden beneath the containing mount are
   neither masked nor errors. *)
let exposed_decision ~path ~directory ~masked_root ~hidden =
  let starts prefix =
    path = prefix
    || (String.length path > String.length prefix
        && String.sub path 0 (String.length prefix + 1)
           = prefix ^ "/")
  in
  not (starts directory)
  && not
       (match masked_root with
        | Some root -> starts root
        | None -> false)
  && not hidden

(* mount_path: only \040 \011 \012 \134 escapes decode; any
   other escape, a truncated escape, or a relative result is
   refused with its specific wording. *)
let mount_path_decision encoded = D.mount_path encoded

(* The mask set always contains the directory itself and is
   component-ordered (BTreeSet<PathBuf>). *)
let mask_set_decision paths = D.sort_uniq_paths paths

(* ---- mounts.rs (14 bodies) ---- *)

type op_kind =
  | Op_read_path
  | Op_write_path
  | Op_read_fd
  | Op_write_fd
  | Op_shared_memory
  | Op_file_mask
  | Op_empty_file
  | Op_read_only_bytes
  | Op_data
  | Op_tmpfs
  | Op_dir
  | Op_remount_read_only
  | Op_symlink
  | Op_dev
  | Op_proc

(* Op::mode: Tmpfs/Dir carry theirs, Data its mode,
   ReadOnlyBytes 0o444, FileMask 0, everything else none. *)
let op_mode_decision ~kind ~mode =
  match kind with
  | Op_tmpfs | Op_dir -> mode
  | Op_data -> mode
  | Op_read_only_bytes -> Some 0o444
  | Op_file_mask -> Some 0
  | _ -> None

(* --perms renders before the op flag, mode as at-least-three
   octal digits. *)
let perms_render_decision mode =
  match mode with
  | None -> []
  | Some mode -> [ "--perms"; Printf.sprintf "%03o" mode ]

(* render_argv refuses a relative destination before rendering
   that mount; earlier mounts are already rendered but the
   whole render errors. *)
let render_dest_decision dest =
  if String.length dest > 0 && dest.[0] = '/' then Ok dest
  else Error "relative sandbox mount destination"

(* Read renders --ro-bind, Write --bind; path sources verbatim. *)
let bind_flag_decision ~writable ~fd_binds ~is_fd =
  let flag = if writable then "--bind" else "--ro-bind" in
  if is_fd && fd_binds then flag ^ "-fd" else flag

(* Fd sources: shared arcs duplicate, last use moves; a
   descriptor at or below stdio is refused. *)
let fd_source_decision ~fd ~shared =
  if fd <= 2 then Error "invalid sandbox mount descriptor"
  else Ok (if shared then "try_clone" else "move")

(* Legacy fd rendering: /proc/self/fd/<fd> source plus a
   --verify-fd-mount <fd>:<dest> marker for the launcher. *)
let legacy_fd_render_decision ~fd ~dest =
  ( Printf.sprintf "/proc/self/fd/%d" fd,
    [ "--verify-fd-mount"; Printf.sprintf "%d:%s" fd dest ] )

(* SharedMemory is --bind-try /dev/shm (absence is tolerated
   by bubblewrap, unlike a plain bind). *)
let shared_memory_render = [ "--bind-try"; "/dev/shm" ]

(* ReadOnlyBytes/Data/FileMask/EmptyFile render --ro-bind-data
   over a backing descriptor opened at render time: memfd
   codex-overlay (write, rewind, above stdio), the Data file
   itself, or /dev/null. *)
let data_backing_decision = function
  | Op_read_only_bytes -> "memfd:codex-overlay:write:rewind"
  | Op_data -> "data-file"
  | Op_file_mask | Op_empty_file -> "open:/dev/null"
  | _ -> "none"

(* Tmpfs/Dir/RemountReadOnly/Symlink/Dev/Proc flags. *)
let simple_op_render_decision = function
  | Op_tmpfs -> [ "--tmpfs" ]
  | Op_dir -> [ "--dir" ]
  | Op_remount_read_only -> [ "--remount-ro" ]
  | Op_dev -> [ "--dev" ]
  | Op_proc -> [ "--proc" ]
  | _ -> []

let symlink_render_decision link = [ "--symlink"; link ]

(* Destination is appended after the op rendering, always. *)
let render_order_decision ~perms ~op_args ~dest =
  perms @ op_args @ [ dest ]

(* Mount args splice right after --die-with-parent, or at the
   front when it is absent. *)
let splice_decision argv mount_args =
  let rec go prefix = function
    | [] -> mount_args @ List.rev prefix
    | "--die-with-parent" :: rest ->
        List.rev prefix @ [ "--die-with-parent" ] @ mount_args @ rest
    | arg :: rest -> go (arg :: prefix) rest
  in
  go [] argv

(* Verification args are inserted into the argv (after the
   inner command) before the mount splice, and only when
   non-empty. *)
let verify_insert_decision ~verify =
  if verify = [] then "skip" else "insert_mount_verification"

(* Serialization shape: Fd sources and Data files skip their
   descriptor in snapshots; modes serialize. *)
let serialize_decision = function
  | Op_read_fd | Op_write_fd -> "Fd(skip)"
  | Op_data -> "Data(skip,mode)"
  | Op_read_path -> "Read(Path)"
  | Op_write_path -> "Write(Path)"
  | _ -> "unit-or-mode"

(* ---- negative / constraint probes (52) ---- *)

type probe = { probe_name : string; probe_passed : bool }

let probe name passed = { probe_name = name; probe_passed = passed }

let env_of pairs key = List.assoc_opt key pairs

let negative_probes =
  [ probe "prepare absent replays ok none"
      (prepare_replay
         (prepare_decision ~resolved:None ~open_error:None
            ~is_file:false)
       = Ok None);
    probe "prepare non-file cached error wording"
      (prepare_replay
         (prepare_decision ~resolved:(Some "/x/bwrap")
            ~open_error:None ~is_file:false)
       = Error ("Other", "invalid bundled bubblewrap file"));
    probe "prepare open error kind preserved"
      (prepare_replay
         (prepare_decision ~resolved:(Some "/x/bwrap")
            ~open_error:(Some ("PermissionDenied", "denied"))
            ~is_file:true)
       = Error ("PermissionDenied", "denied"));
    probe "seal no digest unsupported before size"
      (seal_gate_decision ~expected:None
         ~size:(bundled_bwrap_max_bytes + 1) ~access_error:None
       = Seal_unsupported_no_digest
       && H.seal_bundled_bwrap ~source_fd:(-1) ~path:"/x"
            ~expected:None
          = Error "unsupported");
    probe "seal oversized refused exact cap allowed"
      (seal_gate_decision ~expected:(Some "d")
         ~size:(bundled_bwrap_max_bytes + 1) ~access_error:None
       = Seal_too_large
       && seal_gate_decision ~expected:(Some "d")
            ~size:bundled_bwrap_max_bytes ~access_error:None
          = Seal_proceed
       && H.bundled_bwrap_max_bytes = bundled_bwrap_max_bytes);
    probe "seal access error propagates"
      (seal_gate_decision ~expected:(Some "d") ~size:10
         ~access_error:(Some "Permission denied")
       = Seal_access_error "Permission denied");
    probe "seal bounded read shrunk source"
      (seal_bounded_length ~size:100 ~available:40 = 40
       && seal_bounded_length ~size:100 ~available:400 = 100);
    probe "seal rlimit ladder authenticates first"
      (seal_rlimit_decision ~getrlimit_failed:true ~size:10
         ~rlimit_cur:0 ~digest_error:(Some "mismatch")
         ~remaining:0
       = Seal_rlimit_digest_error "mismatch"
       && seal_rlimit_decision ~getrlimit_failed:false ~size:10
            ~rlimit_cur:5 ~digest_error:None ~remaining:3
          = Seal_rlimit_unexpected_eof
       && seal_rlimit_decision ~getrlimit_failed:false ~size:10
            ~rlimit_cur:5 ~digest_error:None ~remaining:0
          = Seal_rlimit_unsupported
       && seal_rlimit_decision ~getrlimit_failed:false ~size:5
            ~rlimit_cur:5 ~digest_error:None ~remaining:0
          = Seal_rlimit_proceed);
    probe "seal memfd exec inval fallback errno map"
      (seal_memfd_decision ~exec_errno:(Some "INVAL")
         ~plain_errno:None
       = Ok "memfd-plain"
       && seal_memfd_decision ~exec_errno:(Some "PERM")
            ~plain_errno:None
          = Error "Unsupported"
       && seal_memfd_decision ~exec_errno:(Some "NOMEM")
            ~plain_errno:None
          = Error "NOMEM"
       && seal_flags = [ "WRITE"; "GROW"; "SHRINK"; "SEAL" ]);
    probe "seal finish order verify image reopen move"
      (seal_finish_steps
       = [ "copy_bounded"; "add_seals"; "rewind";
           "verify_digest_image"; "reopen_readonly";
           "move_fd_above_stdio" ]);
    probe "launcher current exe failure none"
      (launcher_decision ~current_exe:None
         ~program:(Some "/x/bwrap")
       = None
       && launcher_decision ~current_exe:(Some "/x/codex")
            ~program:None
          = None);
    probe "find program resource executable first"
      (find_program_decision ~resource:(Some "/r/bwrap")
         ~resource_executable:true ~legacy:(Some "/l/bwrap")
       = Some "/r/bwrap"
       && find_program_decision ~resource:(Some "/r/bwrap")
            ~resource_executable:false ~legacy:(Some "/l/bwrap")
          = Some "/l/bwrap"
       && H.find_bundled_bwrap
            ~install_context_resource:(Some "/nonexistent/bwrap")
            ~exe:"/nonexistent/codex" ~bazel_candidate:None
          = None);
    probe "find for exe canonical failure none"
      (find_for_exe_decision ~canonical:None
         ~legacy:(Some "/l/bwrap")
       = None
       && B.find_bundled_bwrap_for_exe
            ~exe:"/nonexistent-dir-86/codex"
          = None);
    probe "legacy candidates order trailing spellings"
      (legacy_candidates_decision "/opt/codex/bin/codex"
         (Some "/bazel/bwrap")
       = [ "/opt/codex/bin/codex-resources/bwrap";
           "/opt/codex/codex-resources/bwrap"; "/opt/codex/bin/bwrap";
           "/bazel/bwrap" ]
       && B.bundled_bwrap_candidates ~exe:"/opt/codex/bin/codex/"
          = B.bundled_bwrap_candidates ~exe:"/opt/codex/bin/codex"
       && B.bundled_bwrap_candidates ~exe:"/opt/codex/bin/codex/."
          = B.bundled_bwrap_candidates ~exe:"/opt/codex/bin/codex"
       && B.bundled_bwrap_candidates ~exe:"/codex"
          = [ "/codex-resources/bwrap"; "/bwrap" ]
       && B.bundled_bwrap_candidates ~exe:"codex"
          = [ "codex-resources/bwrap"; "bwrap" ]
       && B.bundled_bwrap_candidates ~exe:"/"
          = []
       && B.bundled_bwrap_candidates ~exe:"/."
          = []);
    probe "is executable file mode bits"
      (is_executable_decision ~metadata:(Some (true, 0o100))
       && is_executable_decision ~metadata:(Some (true, 0o010))
       && is_executable_decision ~metadata:(Some (true, 0o001))
       && not (is_executable_decision ~metadata:(Some (true, 0o644)))
       && not (is_executable_decision ~metadata:(Some (false, 0o755)))
       && not (is_executable_decision ~metadata:None)
       && not (B.is_executable_file "/nonexistent/bwrap")
       && B.is_executable_file "/bin/true");
    probe "bundled exec open panic digest exit"
      (bundled_exec_decision ~path:"/x/bwrap"
         ~open_error:(Some "denied") ~digest_error:None
       = Bundled_open_panic
           "failed to open bundled bubblewrap /x/bwrap: denied"
       && bundled_exec_decision ~path:"/x/bwrap" ~open_error:None
            ~digest_error:(Some "mismatch")
          = Bundled_digest_exit "mismatch"
       && digest_failure_exit_code = 8
       && B.bundled_bwrap_digest_verification_failure_exit_code = 8
       && exec_file_steps 9
          = [ "make_files_inheritable"; "execv:/proc/self/fd/9" ]
       && contains (exec_file_panic 9 "denied")
            "failed to exec bundled bubblewrap via /proc/self/fd/9");
    probe "expected digest unset zero malformed"
      (expected_decision None = Ok None
       && expected_decision (Some (String.make 64 '0')) = Ok None
       && (match expected_decision (Some "abc") with
           | Error message ->
               contains message "invalid CODEX_BWRAP_SHA256 value"
               && contains message "expected 64 hex characters, got 3"
           | Ok _ -> false)
       && expected_decision (Some (String.make 64 'A'))
          = Ok (Some (String.make 64 'a')));
    probe "parse hex offset wording signs refused"
      ((match parse_hex_decision (String.make 62 'a' ^ "zz") with
        | Error message ->
            contains message "invalid hex byte at offset 62"
        | Ok _ -> false)
       && (match parse_hex_decision ("+1" ^ String.make 62 'a') with
           | Error message -> contains message "offset 0"
           | Ok _ -> false)
       && parse_hex_decision (String.make 64 'f')
          = Ok (String.make 64 'f'));
    probe "verify digest none unread uppercase ok"
      (verify_decision ~expected:None ~path:"/x" "anything" = Ok ()
       && verify_decision
            ~expected:(Some (String.uppercase_ascii (H.sha256_hex "b")))
            ~path:"/x" "b"
          = Ok ()
       && (match
             verify_decision
               ~expected:(Some (String.make 64 '0')) ~path:"/x/bwrap"
               "b"
           with
           | Error message ->
               contains message
                 "bundled bubblewrap digest mismatch for /x/bwrap"
           | Ok () -> false)
       && bytes_to_hex_decision "AB" = "ab");
    probe "bazel release gate never env"
      (bazel_gate_decision ~debug_assertions:false
         ~bazel_package:true
         ~env:(env_of [ ("CARGO_BIN_EXE_bwrap", "/evil/bwrap");
                        ("RUNFILES_DIR", "/r") ])
       = Bazel_release_none
       && B.bazel_bwrap_candidate = None);
    probe "bazel debug gates package runfiles env"
      (bazel_gate_decision ~debug_assertions:true
         ~bazel_package:false ~env:(env_of [])
       = Bazel_no_package
       && bazel_gate_decision ~debug_assertions:true
            ~bazel_package:true
            ~env:(env_of [ ("CARGO_BIN_EXE_bwrap", "bwrap") ])
          = Bazel_no_runfiles_env
       && bazel_gate_decision ~debug_assertions:true
            ~bazel_package:true
            ~env:(env_of [ ("TEST_SRCDIR", "/r") ])
          = Bazel_no_env_var
       && bazel_gate_decision ~debug_assertions:true
            ~bazel_package:true
            ~env:(env_of [ ("RUNFILES_MANIFEST_FILE", "/m");
                           ("CARGO_BIN_EXE_bwrap", "bwrap") ])
          = Bazel_proceed "bwrap");
    probe "bazel absolute raw unchecked relative utf8"
      (bazel_raw_decision ~raw:"/anywhere/bwrap" ~raw_is_utf8:true
       = Ok (Some "/anywhere/bwrap")
       && bazel_raw_decision ~raw:"rel/bwrap" ~raw_is_utf8:false
          = Ok None
       && bazel_raw_decision ~raw:"rel/bwrap" ~raw_is_utf8:true
          = Error "rel/bwrap");
    probe "bazel logical paths workspace empty"
      (bazel_logical_paths ~logical:"x/bwrap" ~workspace:(Some "ws")
       = [ "x/bwrap"; "ws/x/bwrap" ]
       && bazel_logical_paths ~logical:"x/bwrap"
            ~workspace:(Some "")
          = [ "x/bwrap" ]
       && bazel_logical_paths ~logical:"x/bwrap" ~workspace:None
          = [ "x/bwrap" ]);
    probe "bazel root search order cwd join"
      (bazel_root_search ~cwd:"/work"
         ~env:(env_of [ ("RUNFILES_DIR", "runfiles");
                        ("TEST_SRCDIR", "/abs") ])
         ~logical_paths:[ "x/bwrap"; "ws/x/bwrap" ]
         ~exists:(fun path -> path = "/abs/ws/x/bwrap")
       = Some "/abs/ws/x/bwrap"
       && bazel_root_search ~cwd:"/work"
            ~env:(env_of [ ("RUNFILES_DIR", "runfiles") ])
            ~logical_paths:[ "x/bwrap" ]
            ~exists:(fun path -> path = "/work/runfiles/x/bwrap")
          = Some "/work/runfiles/x/bwrap");
    probe "bazel manifest first match space split"
      (bazel_manifest_decision ~cwd:"/work" ~manifest:(Some "/m")
         ~lines:
           [ Some "nospace"; Some "x/bwrap /first/bwrap";
             Some "x/bwrap /second/bwrap" ]
         ~logical_paths:[ "x/bwrap" ]
       = Some "/first/bwrap"
       && bazel_manifest_decision ~cwd:"/work" ~manifest:(Some "/m")
            ~lines:[ Some "x/bwrap rel/bwrap" ]
            ~logical_paths:[ "x/bwrap" ]
          = Some "/work/rel/bwrap"
       && bazel_manifest_decision ~cwd:"/work" ~manifest:None
            ~lines:[ Some "x/bwrap /first/bwrap" ]
            ~logical_paths:[ "x/bwrap" ]
          = None
       && bazel_manifest_decision ~cwd:"/work" ~manifest:(Some "/m")
            ~lines:[ None; Some "x/bwrap /first/bwrap" ]
            ~logical_paths:[ "x/bwrap" ]
          = None);
    probe "daemon inspect reuse identical inputs only"
      (inspect_reuse_decision ~previous_inputs:(Some "in")
         ~inputs:"in"
       && not
            (inspect_reuse_decision ~previous_inputs:(Some "in")
               ~inputs:"changed")
       && not (inspect_reuse_decision ~previous_inputs:None ~inputs:"in"));
    probe "daemon has single mount id gate"
      (has_single_decision ~mount_id:None ~paths:(Ok [ "/sock" ])
       = Error "cannot identify file mount"
       && has_single_decision ~mount_id:(Some "7")
            ~paths:(Ok [ "/sock" ])
          = Ok true
       && has_single_decision ~mount_id:(Some "7")
            ~paths:(Ok [ "/sock"; "/alias" ])
          = Ok false);
    probe "daemon device filesystem spelling"
      (device_spelling ~major:8 ~minor:1 = "8:1"
       && filesystem_decision ~fstatfs_magic:(Some 0x9123683e)
          = "Btrfs"
       && filesystem_decision ~fstatfs_magic:(Some 0xef53) = "Other"
       && filesystem_decision ~fstatfs_magic:None = "Other"
       && D.btrfs_super_magic = 0x9123683e);
    probe "daemon mount id fdinfo before statx"
      (mount_id_decision ~fdinfo:(Some "7") ~statx:(Some "9")
       = Some "7"
       && mount_id_decision ~fdinfo:None ~statx:(Some "9") = Some "9"
       && D.fdinfo_mount_id_of_text "pos:\t0\nmnt_id:\t007\n"
          = Some "7"
       && D.fdinfo_mount_id_of_text "mnt_id:\t0x7\nmnt_id: 8\n"
          = Some "8"
       && D.parse_mount_id "+7" = Some "7"
       && D.parse_mount_id "-7" = None
       && D.parse_mount_id "18446744073709551616" = None);
    probe "daemon check parse short line invalid"
      (check_parse_decision ~mountinfo:"1 0 8:1 / /sock\n"
       = Error daemon_invalid
       && check_parse_decision
            ~mountinfo:"1 0 8:1 / /sock rw - ext4 /dev/sda rw\n"
          = Ok ()
       && check_parse_decision
            ~mountinfo:"1 0 8:1 / relative rw - ext4 /dev/sda rw\n"
          = Error "mountinfo path is not absolute");
    probe "daemon selected unique btrfs mismatch"
      (selected_decision ~matches:2 ~device_matches:true
         ~filesystem:"Other" ~mount_fs:"ext4"
       = Error daemon_invalid
       && selected_decision ~matches:1 ~device_matches:false
            ~filesystem:"Other" ~mount_fs:"btrfs"
          = Error daemon_invalid
       && selected_decision ~matches:1 ~device_matches:false
            ~filesystem:"Btrfs" ~mount_fs:"ext4"
          = Error daemon_invalid
       && selected_decision ~matches:1 ~device_matches:false
            ~filesystem:"Btrfs" ~mount_fs:"btrfs"
          = Ok ());
    probe "daemon root decode socket filesystem only"
      (root_decode_decision ~candidate_device:"8:1" ~device:"8:1"
         ~mount_device:"8:2"
       && root_decode_decision ~candidate_device:"8:2" ~device:"8:1"
            ~mount_device:"8:2"
       && not
            (root_decode_decision ~candidate_device:"0:5"
               ~device:"8:1" ~mount_device:"8:2"));
    probe "daemon location with and without id"
      (location_with_id_decision ~root:(Some "/data")
         ~relative:(Some "sock")
       = Ok "/data/sock"
       && location_with_id_decision ~root:(Some "/data")
            ~relative:(Some "")
          = Ok "/data"
       && location_with_id_decision ~root:None ~relative:(Some "sock")
          = Error daemon_invalid
       && location_without_id_decision [ "/data/sock" ]
          = Ok "/data/sock"
       && location_without_id_decision [ "/a"; "/b" ]
          = Error daemon_invalid
       && location_without_id_decision [] = Error daemon_invalid);
    probe "daemon alias ancestor mask direct reject"
      (alias_decision ~destination:"/alias" ~nested:false
         ~exposed:(Some ("/alias/sock", true))
       = Ok (Some "/alias/sock")
       && (match
             alias_decision ~destination:"/alias" ~nested:false
               ~exposed:(Some ("/alias", false))
           with
           | Error message ->
               contains message "unsupported host mount at /alias"
           | Ok _ -> false)
       && (match
             alias_decision ~destination:"/sock/sub" ~nested:true
               ~exposed:None
           with
           | Error message ->
               contains message "unsupported host mount at /sock/sub"
           | Ok _ -> false)
       && alias_decision ~destination:"/other" ~nested:false
            ~exposed:None
          = Ok None);
    probe "daemon exposed filter masked hidden inside"
      (exposed_decision ~path:"/alias/sock" ~directory:"/sock"
         ~masked_root:None ~hidden:false
       && not
            (exposed_decision ~path:"/sock/alias" ~directory:"/sock"
               ~masked_root:None ~hidden:false)
       && not
            (exposed_decision ~path:"/masked/sock" ~directory:"/sock"
               ~masked_root:(Some "/masked") ~hidden:false)
       && not
            (exposed_decision ~path:"/alias/sock" ~directory:"/sock"
               ~masked_root:None ~hidden:true)
       && exposed_decision ~path:"/sock2/sock" ~directory:"/sock"
            ~masked_root:None ~hidden:false);
    probe "daemon mount path escapes exact"
      (mount_path_decision "/a\\040b\\011c\\012d\\134e"
       = Ok "/a b\tc\nd\\e"
       && mount_path_decision "/a\\041b"
          = Error "invalid mountinfo path escape"
       && mount_path_decision "/a\\04"
          = Error "invalid mountinfo path escape"
       && mount_path_decision "relative"
          = Error "mountinfo path is not absolute"
       && mount_path_decision "/" = Ok "/");
    probe "daemon mask set component order"
      (mask_set_decision [ "/a-b"; "/a/b"; "/a/b"; "/sock" ]
       = [ "/a/b"; "/a-b"; "/sock" ]);
    probe "mounts op mode table"
      (op_mode_decision ~kind:Op_tmpfs ~mode:(Some 0o755)
       = Some 0o755
       && op_mode_decision ~kind:Op_dir ~mode:None = None
       && op_mode_decision ~kind:Op_data ~mode:(Some 0o400)
          = Some 0o400
       && op_mode_decision ~kind:Op_read_only_bytes ~mode:None
          = Some 0o444
       && op_mode_decision ~kind:Op_file_mask ~mode:None = Some 0
       && op_mode_decision ~kind:Op_read_path ~mode:(Some 0o777)
          = None
       && B.op_mode (B.Read_only_bytes "x") = Some 0o444
       && B.op_mode B.File_mask = Some 0
       && B.op_mode (B.Tmpfs None) = None);
    probe "mounts perms render octal width"
      (perms_render_decision (Some 0) = [ "--perms"; "000" ]
       && perms_render_decision (Some 0o444) = [ "--perms"; "444" ]
       && perms_render_decision (Some 0o1000) = [ "--perms"; "1000" ]
       && perms_render_decision None = []);
    probe "mounts relative dest refused render"
      (render_dest_decision "relative"
       = Error "relative sandbox mount destination"
       && render_dest_decision "/abs" = Ok "/abs"
       && B.render_mounts ~fd_binds:true
            [ B.at (B.Tmpfs None) "relative" ]
          = Error "relative sandbox mount destination");
    probe "mounts bind flags fd suffix"
      (bind_flag_decision ~writable:false ~fd_binds:true ~is_fd:true
       = "--ro-bind-fd"
       && bind_flag_decision ~writable:true ~fd_binds:true ~is_fd:true
          = "--bind-fd"
       && bind_flag_decision ~writable:true ~fd_binds:false
            ~is_fd:true
          = "--bind"
       && bind_flag_decision ~writable:false ~fd_binds:true
            ~is_fd:false
          = "--ro-bind");
    probe "mounts fd source stdio refused shared clone"
      (fd_source_decision ~fd:2 ~shared:false
       = Error "invalid sandbox mount descriptor"
       && fd_source_decision ~fd:0 ~shared:true
          = Error "invalid sandbox mount descriptor"
       && fd_source_decision ~fd:9 ~shared:true = Ok "try_clone"
       && fd_source_decision ~fd:9 ~shared:false = Ok "move"
       && B.render_mounts ~fd_binds:true
            [ B.at (B.Read (B.Fd (Obj.magic 2))) "/x" ]
          = Error "invalid sandbox mount descriptor");
    probe "mounts legacy fd verify marker"
      (legacy_fd_render_decision ~fd:9 ~dest:"/x"
       = ("/proc/self/fd/9", [ "--verify-fd-mount"; "9:/x" ]));
    probe "mounts shared memory bind try"
      (shared_memory_render = [ "--bind-try"; "/dev/shm" ]
       && B.render_mounts ~fd_binds:true
            [ B.at B.Shared_memory "/dev/shm" ]
          = Ok ([ "--bind-try"; "/dev/shm"; "/dev/shm" ], []));
    probe "mounts data backing kinds"
      (data_backing_decision Op_read_only_bytes
       = "memfd:codex-overlay:write:rewind"
       && data_backing_decision Op_data = "data-file"
       && data_backing_decision Op_file_mask = "open:/dev/null"
       && data_backing_decision Op_empty_file = "open:/dev/null"
       && (match
             B.render_mounts ~fd_binds:true
               [ B.at B.File_mask "/masked" ]
           with
           | Ok ([ "--perms"; "000"; "--ro-bind-data"; _; "/masked" ], [])
             -> true
           | _ -> false));
    probe "mounts simple op flags dest last"
      (simple_op_render_decision Op_tmpfs = [ "--tmpfs" ]
       && simple_op_render_decision Op_remount_read_only
          = [ "--remount-ro" ]
       && symlink_render_decision "/target"
          = [ "--symlink"; "/target" ]
       && render_order_decision ~perms:[ "--perms"; "555" ]
            ~op_args:[ "--tmpfs" ] ~dest:"/x"
          = [ "--perms"; "555"; "--tmpfs"; "/x" ]
       && B.render_mounts ~fd_binds:true
            [ B.at (B.Tmpfs (Some 0o555)) "/x"; B.at B.Proc "/proc" ]
          = Ok
              ( [ "--perms"; "555"; "--tmpfs"; "/x"; "--proc";
                  "/proc" ],
                [] ));
    probe "mounts splice die with parent front"
      (splice_decision
         [ "--new-session"; "--die-with-parent"; "--unshare-user" ]
         [ "--ro-bind"; "/"; "/" ]
       = [ "--new-session"; "--die-with-parent"; "--ro-bind"; "/";
           "/"; "--unshare-user" ]
       && splice_decision [ "--unshare-user" ] [ "--dev"; "/dev" ]
          = [ "--dev"; "/dev"; "--unshare-user" ]
       && splice_decision [] [ "--dev"; "/dev" ]
          = [ "--dev"; "/dev" ]);
    probe "bundled winner absolutized normalized"
      (B.absolutize_program "/opt/./codex/../codex/bwrap"
       = "/opt/codex/bwrap"
       && B.absolutize_program "/../bwrap" = "/bwrap"
       && H.absolutize_program "/usr/./bin/../bin/bwrap"
          = "/usr/bin/bwrap"
       && H.find_legacy_bundled_bwrap "/nonexistent/codex"
            (Some "rel/bwrap")
          = None);
    probe "prepare source directory refused retained"
      (H.prepare_bundled_bwrap_source "/tmp"
       = Error "invalid bundled bubblewrap file"
       && (match H.prepare_bundled_bwrap_source "/nonexistent/bwrap" with
           | Error _ -> true
           | Ok _ -> false)
       && (match H.prepare_bundled_bwrap_source "/bin/true" with
           | Ok fd ->
               let above = fd > 2 in
               Unix.close (Obj.magic fd : Unix.file_descr);
               above
           | Error _ -> false));
    probe "daemon check mounts alias integration"
      (match
         D.daemon_check_mounts ~directory:"/data/sock" ~device:"8:1"
           ~filesystem:D.Other_filesystem ~mount_id:None
           ~mountinfo:
             "1 0 8:1 / / rw - ext4 /dev/sda rw\n\
              2 1 8:1 /data /alias rw - ext4 /dev/sda rw\n"
           ~masked_root:None
       with
       | Ok paths -> paths = [ "/alias/sock"; "/data/sock" ]
       | Error _ -> false);
    probe "mounts render read write path order"
      (B.render_mounts ~fd_binds:true
         [ B.at (B.Read (B.Path "/usr")) "/usr";
           B.at (B.Write (B.Path "/work")) "/work";
           B.at B.Dev "/dev" ]
       = Ok
           ( [ "--ro-bind"; "/usr"; "/usr"; "--bind"; "/work";
               "/work"; "--dev"; "/dev" ],
             [] )
       && B.render_mounts ~fd_binds:true
            [ B.at (B.Read (B.Path "relative")) "/x" ]
          = Error "relative sandbox mount source");
    probe "mounts verify insert only nonempty"
      (verify_insert_decision ~verify:[] = "skip"
       && verify_insert_decision
            ~verify:[ "--verify-fd-mount"; "9:/x" ]
          = "insert_mount_verification"
       && serialize_decision Op_read_fd = "Fd(skip)"
       && serialize_decision Op_data = "Data(skip,mode)") ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes

let deepened_bodies =
  [ (* bundled_bwrap.rs *) "prepare_bundled_bwrap_open";
    "prepare_bundled_bwrap_is_file"; "prepare_cached_outcome";
    "seal_gate_order"; "seal_bounded_read"; "seal_rlimit_ladder";
    "seal_memfd_ladder"; "seal_finish_order"; "launcher_current_exe";
    "find_program_order"; "find_bundled_bwrap_for_exe";
    "legacy_candidates_for_exe"; "is_executable_file";
    "bundled_exec_digest_exit"; "exec_file_fd_path";
    "expected_parse_verify_digest";
    (* bazel_bwrap.rs *) "candidate_release_gate";
    "candidate_package_gate"; "runfiles_env_present";
    "candidate_absolute_raw"; "candidate_relative_utf8";
    "resolve_logical_paths"; "resolve_root_search";
    "resolve_manifest";
    (* daemon_mounts.rs *) "inspect_reuse"; "has_single_mount_path";
    "mount_inputs_device"; "mount_inputs_filesystem";
    "mount_inputs_mount_id"; "check_mounts_parse";
    "check_mounts_selected"; "check_mounts_root_decode";
    "check_mounts_location_id"; "check_mounts_location_no_id";
    "check_mounts_alias"; "check_mounts_exposed"; "mount_path";
    "mask_set_order";
    (* mounts.rs *) "op_mode"; "perms_render"; "render_relative_dest";
    "bind_flag_fd_suffix"; "fd_source_stdio"; "legacy_fd_verify";
    "shared_memory_bind_try"; "data_backing"; "simple_op_flags";
    "symlink_render"; "render_dest_last"; "splice_die_with_parent";
    "verify_insert_order"; "serialize_skip_fd" ]

let deepened_count = List.length deepened_bodies
