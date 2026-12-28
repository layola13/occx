(* Daemon / remote-control sandbox semantics + live spawn body
   deepening, round 13 (sandbox side): the privileged app-server
   daemon socket directory and its mount-alias masking cache
   (uds daemon_directory + linux-sandbox daemon_mounts inspect
   layer above the round-6 pure check_mounts walk), the seatbelt
   daemon protection policy as an exact executable (serde_json
   quoting, lossy UTF-8, ancestor unlink denies, emission after
   every grant), the exec-server remote-executor sandbox prepare
   pipeline (process_sandbox.rs + sandbox_selection.rs: the
   remote-control surface that decides, on the executor host,
   whether a controller-requested process runs native, seatbelt,
   linux-seccomp, windows restricted-token or MXC, and how its
   managed-network proxy is wired), the arg0 exec-helper body
   that section-1 dispatch lands in, the platform spawn body
   field assembly behind spawn.rs, the crate-goldens registry
   for the sandbox-adjacent crates, and numeric precision
   corners (u64 mount ids, dev_t major/minor, mode masking,
   JSON-RPC codes, Rust Path file_stem / ancestors edges).

   Nothing here forks, execs, spawns, binds a socket, opens a
   token/ACL/desktop, installs a WFP filter, or calls a
   platform/SDK API: 12h hard rule to 2026-12-24 07:36 CST,
   transcription only, no network/login/dialogue testing, no
   debugging, P2 arms never execute on this Linux host. Host
   effects arrive as named step outcomes; this module owns
   order, first-failure short-circuit, wording and the exact
   decision tables.

   Upstream (openai/codex 52baeae):
   - codex-rs/uds/src/daemon_directory.rs (shared daemon socket
     directory: canonical /tmp + codex-daemon-<euid>, 0o700
     create-or-AlreadyExists, symlink/owner/mode rejection)
   - codex-rs/linux-sandbox/src/daemon_mounts.rs (DaemonMasks::
     inspect cache, MountInputs::read fdinfo->statx mount-id
     fallback, has_single_mount_path; check_mounts itself is
     transcribed in Codex_linux_helper_mounts)
   - codex-rs/sandboxing/src/seatbelt_daemon.rs +
     seatbelt_daemon_socket_tests.rs (protection policy emitted
     after all grants incl. extra_allow_unix_sockets)
   - codex-rs/exec-server/src/process_sandbox.rs +
     sandbox_selection.rs + arg0_exec_helper.rs, rpc.rs error
     constructors, exec-server-protocol ProcessStartErrorData /
     ProcessSandboxType wire shapes
   - codex-rs/sandboxing/src/spawn.rs + windows.rs
     executor_managed_proxy_routing; utils/pty TerminalSize
   - arg0/src/lib.rs section-1 arm order (exec-helper arm
     placement); the one insta inline snapshot in the
     sandbox-adjacent crates lives in arg0 (round 12).

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): daemon_check_mounts / mount_path /
   socket_filesystem from Codex_linux_helper_mounts unchanged,
   host_platform / first_failure from Codex_platform_host,
   helper_arm from Codex_platform_spawn_pipeline, golden_compare /
   arg0_temp_home_golden from Codex_sandbox_effect_interpreter,
   managed_proxy_routing_for_windows_sandbox /
   executor_managed_proxy_routing from Codex_seatbelt_windows,
   hash_path (FNV-1a 64) from Codex_synthetic_registry.
   ococ check: ococ has no daemon-socket-directory, mountinfo
   alias, seatbelt, exec-server, arg0-helper or MXC code
   (pty.ml/tool_bash.ml carry opencode semantics, CONTRACT
   section 6); no ococ body is carried over, and no physical
   ococ equivalent exists for these surfaces. *)

module M = Codex_linux_helper_mounts
module H = Codex_platform_host
module L = Codex_platform_spawn_pipeline
module I = Codex_sandbox_effect_interpreter
module W = Codex_seatbelt_windows
module R = Codex_synthetic_registry

type host_platform = H.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

(* ================================================================= *)
(* 1. Shared daemon socket directory (uds/src/daemon_directory.rs)   *)
(* ================================================================= *)

(* The host-local rendezvous root for privileged app-server RPC
   sockets. Every listener uses this root, which sandboxes hide
   even before a daemon starts. It must not depend on HOME,
   TMPDIR, CODEX_HOME, or command settings: the only inputs are
   the canonicalized system /tmp (resolving the macOS alias
   /tmp -> /private/tmp) and the effective uid. *)

let daemon_tmp_source = "/tmp"
let daemon_directory_prefix = "codex-daemon-"
let daemon_directory_mode = 0o700

(* shared_daemon_socket_directory: canonicalize("/tmp")? then
   join(format!("codex-daemon-{uid}")) with uid = geteuid().
   A canonicalize failure propagates as the raw io::Error
   (no context wording is added upstream). *)
let shared_daemon_socket_directory ~canonical_tmp ~euid =
  let name = Printf.sprintf "%s%d" daemon_directory_prefix euid in
  if canonical_tmp = "/" then "/" ^ name
  else canonical_tmp ^ "/" ^ name

(* Precision: uid_t is u32; the format is plain decimal, no
   padding, no sign. euid 0 yields "codex-daemon-0" (root's
   daemon directory is a distinct directory from any user's,
   which is what makes the owner check below meaningful). *)
let daemon_directory_name euid =
  Printf.sprintf "%s%d" daemon_directory_prefix euid

type daemon_prepare_error =
  | Daemon_create_error of string
      (* DirBuilder::mode(0o700).create error other than
         AlreadyExists, propagated raw *)
  | Daemon_metadata_error of string
      (* symlink_metadata error, propagated raw *)
  | Daemon_unsafe_directory
      (* PermissionDenied with the verbatim wording below *)

let daemon_unsafe_wording =
  "app-server socket directory must be a user-owned directory \
   with mode 0700"

let daemon_prepare_error_kind = function
  | Daemon_create_error _ | Daemon_metadata_error _ -> "io"
  | Daemon_unsafe_directory -> "PermissionDenied"

let daemon_prepare_error_wording = function
  | Daemon_create_error msg | Daemon_metadata_error msg -> msg
  | Daemon_unsafe_directory -> daemon_unsafe_wording

(* prepare_shared_daemon_socket_directory decision, in order:
   1. shared_daemon_socket_directory() (canonicalize /tmp).
   2. DirBuilder::new().mode(0o700).create(&directory):
      Ok -> proceed; AlreadyExists -> proceed (the checks below
      decide safety, creation is not proof); any other error ->
      return it raw. Note mode(0o700) is still subject to umask
      on creation, so a restrictive umask can create a directory
      that step 3 then rejects -- there is no chmod repair.
   3. symlink_metadata (NOT metadata: a symlink to a safe
      directory is rejected because symlink_metadata reports the
      link itself, is_dir() = false).
   4. Reject unless is_dir && uid == geteuid() &&
      mode & 0o777 == 0o700. The mask is exactly 0o777: file
      type bits and setuid/setgid/sticky bits (0o7000) are
      masked OUT, so a 0o4700 user-owned directory passes;
      group/other permission bits of any kind fail. *)
type daemon_dir_facts = {
  ddf_create : [ `Created | `Already_exists | `Create_error of string ];
  ddf_metadata : (bool * int * int, string) result;
      (* Ok (is_dir, uid, mode) from symlink_metadata; mode is
         the raw st_mode including file-type bits *)
  ddf_euid : int;
}

let prepare_daemon_directory_decision facts =
  match facts.ddf_create with
  | `Create_error msg -> Error (Daemon_create_error msg)
  | `Created | `Already_exists -> (
      match facts.ddf_metadata with
      | Error msg -> Error (Daemon_metadata_error msg)
      | Ok (is_dir, uid, mode) ->
          if
            (not is_dir) || uid <> facts.ddf_euid
            || mode land 0o777 <> daemon_directory_mode
          then Error Daemon_unsafe_directory
          else Ok ())

(* The directory is hidden by sandboxes even before a daemon
   starts: both the linux mask planner and the seatbelt policy
   take the directory as an input computed host-side, never
   from the sandboxed command's environment. Registration of
   the two consumers (section 2 linux, section 3 seatbelt). *)
type daemon_consumer = {
  dc_crate : string;
  dc_site : string;
  dc_mechanism : string;
}

let daemon_consumers =
  [ { dc_crate = "linux-sandbox";
      dc_site = "daemon_mounts::DaemonMasks::inspect";
      dc_mechanism =
        "prepare dir, open it, discover mount aliases, mask \
         every alias path in the bwrap plan" };
    { dc_crate = "sandboxing";
      dc_site = "seatbelt_daemon::protection_policy";
      dc_mechanism =
        "deny file-read*/file-write* + unix-socket outbound on \
         literal+subpath, deny unlink on ancestors, emitted \
         after all grants" } ]

(* ================================================================= *)
(* 2. DaemonMasks inspect cache + MountInputs::read                  *)
(*    (linux-sandbox/src/daemon_mounts.rs)                           *)
(* ================================================================= *)

(* Complete inputs to alias discovery. Only the pure mount-table
   walk can be reused (check_mounts, Codex_linux_helper_mounts).
   MountInputs derives PartialEq over ALL fields, mountinfo raw
   bytes included: any mount anywhere on the host changes the
   bytes and therefore busts the cache, even if the alias set
   would be identical. That is deliberate fail-closed freshness,
   not an optimization bug. *)
type mount_inputs = {
  mi_path : string;
  mi_device : string; (* "major:minor" decimal *)
  mi_filesystem : M.socket_filesystem;
  mi_mount_id : string option; (* decimal u64 rendered *)
  mi_mountinfo : string; (* raw /proc/self/mountinfo bytes *)
  mi_masked_root : string option;
}

let mount_inputs_equal a b =
  a.mi_path = b.mi_path && a.mi_device = b.mi_device
  && a.mi_filesystem = b.mi_filesystem
  && a.mi_mount_id = b.mi_mount_id
  && a.mi_mountinfo = b.mi_mountinfo
  && a.mi_masked_root = b.mi_masked_root

(* DaemonMasks { inputs, paths: BTreeSet<PathBuf> }.
   mountinfo() exposes the raw bytes the paths were derived
   from (the helper-mount snapshot digest binds to them). *)
type daemon_masks = { dm_inputs : mount_inputs; dm_paths : string list }

let daemon_masks_mountinfo masks = masks.dm_inputs.mi_mountinfo

(* DaemonMasks::inspect(masked_root, previous):
   1. directory = prepare_shared_daemon_socket_directory()?
   2. directory_file = File::open(&directory)?  (a plain open,
      no O_PATH/O_NOFOLLOW flags upstream; the prepare step's
      symlink rejection is what pins identity)
   3. inputs = MountInputs::read(&directory_file, directory,
      masked_root)?
   4. if previous is Some and previous.inputs == inputs:
      return Arc::clone(previous) -- identity reuse, paths are
      NOT recomputed and check_mounts does not run again.
   5. paths = inputs.paths()? (check_mounts); wrap in Arc.
   Errors at every step propagate raw except check_mounts'
   own wordings. *)
type inspect_outcome =
  | Inspect_reused_previous (* Arc::clone, same allocation *)
  | Inspect_computed of daemon_masks
  | Inspect_error of string

let daemon_masks_inspect ~previous ~inputs =
  match previous with
  | Some prev when mount_inputs_equal prev.dm_inputs inputs ->
      Inspect_reused_previous
  | _ -> (
      match
        M.daemon_check_mounts ~directory:inputs.mi_path
          ~device:inputs.mi_device ~filesystem:inputs.mi_filesystem
          ~mount_id:inputs.mi_mount_id ~mountinfo:inputs.mi_mountinfo
          ~masked_root:inputs.mi_masked_root
      with
      | Ok paths -> Inspect_computed { dm_inputs = inputs; dm_paths = paths }
      | Error msg -> Inspect_error msg)

let daemon_inspect_step_order =
  [ "prepare_shared_daemon_socket_directory()?";
    "File::open(&directory)?";
    "MountInputs::read(&directory_file, directory, masked_root)?";
    "previous.inputs == inputs -> Arc::clone(previous)";
    "inputs.paths()? = check_mounts(...)";
    "Arc::new(DaemonMasks { inputs, paths })" ]

(* MountInputs::read(file, path, masked_root), field order:
   - device: file.metadata()?.dev() rendered major:minor.
     metadata() is fstat on the open descriptor, so it names
     the opened object even if the path was since rebound.
   - filesystem: fstatfs(file).is_ok_and(|s| s.f_type ==
     BTRFS_SUPER_MAGIC) -> Btrfs, else Other. An fstatfs ERROR
     is not propagated: is_ok_and collapses it to Other.
   - mount_id: fdinfo first, statx fallback (below).
   - mountinfo: fs::read("/proc/self/mountinfo")? -- read AFTER
     the fd identity queries, so the snapshot can in principle
     postdate a cover mount; check_mounts' branch walk is what
     detects that (round-6 walk).
   - masked_root: cloned Option<PathBuf>. *)
let btrfs_super_magic = 0x9123683eL

let socket_filesystem_of_fstatfs = function
  | None -> M.Other_filesystem (* fstatfs error collapses *)
  | Some f_type ->
      if f_type = btrfs_super_magic then M.Btrfs else M.Other_filesystem

(* glibc major/minor over dev_t (unsigned long, 64-bit):
   major = ((dev >> 8) & 0xfff) | ((dev >> 32) & ~0xfff)
   minor = (dev & 0xff) | ((dev >> 12) & ~0xff)
   The device string is format!("{}:{}", major, minor), the
   same spelling mountinfo uses in field 3, which is what
   check_mounts compares byte-wise. *)
let dev_major dev =
  Int64.logor
    (Int64.logand (Int64.shift_right_logical dev 8) 4095L)
    (Int64.logand (Int64.shift_right_logical dev 32)
       (Int64.lognot 4095L))

let dev_minor dev =
  Int64.logor (Int64.logand dev 255L)
    (Int64.logand (Int64.shift_right_logical dev 12)
       (Int64.lognot 255L))

let device_string_of_dev dev =
  Printf.sprintf "%Ld:%Ld" (dev_major dev) (dev_minor dev)

(* Mount-id discovery, exact fallback chain:
   fs::read_to_string("/proc/self/fdinfo/{fd}").ok()
     .and_then(|fdinfo| fdinfo.lines().find_map(|line|
        line.strip_prefix("mnt_id:")
          .and_then(|id| id.trim().parse::<u64>().ok())))
     .or_else(|| statx(file, "", AT_EMPTY_PATH, STATX_MNT_ID)
        .ok()
        .filter(|s| s.stx_mask & STATX_MNT_ID.bits() != 0)
        .map(|s| s.stx_mnt_id))
     .map(|id| id.to_string())

   Precision corners, all load-bearing:
   - read_to_string fails on invalid UTF-8 as well as IO error;
     both collapse to None and fall through to statx.
   - find_map SKIPS a "mnt_id:" line whose value does not parse
     (closure returns None) and keeps scanning later lines; it
     does not stop at the first prefix line.
   - trim() is Unicode Pattern_White_Space trim, then u64 parse:
     leading '+' is accepted by Rust u64 FromStr, leading '-'
     and internal spaces are not, overflow beyond 2^64-1 fails
     (and therefore also skips to the next line / statx).
   - statx success without the MNT_ID mask bit (older kernels)
     is discarded by the filter, yielding None overall.
   - The rendered id is decimal u64 to_string, compared
     byte-wise against mountinfo field 1 in check_mounts. *)

let parse_u64_rust s =
  (* Rust u64::from_str: optional leading '+', then 1+ ASCII
     digits, value <= 18446744073709551615. *)
  let n = String.length s in
  let start = if n > 0 && s.[0] = '+' then 1 else 0 in
  if start >= n then None
  else begin
    let acc = ref 0L in
    let ok = ref true in
    for i = start to n - 1 do
      let c = s.[i] in
      if c < '0' || c > '9' then ok := false
      else if !ok then begin
        let digit = Int64.of_int (Char.code c - Char.code '0') in
        (* overflow check: acc*10+digit <= 2^64-1, unsigned *)
        if
          Int64.unsigned_compare !acc 1844674407370955161L > 0
          || (!acc = 1844674407370955161L && digit > 5L)
        then ok := false
        else acc := Int64.add (Int64.mul !acc 10L) digit
      end
    done;
    if !ok then Some !acc else None
  end

let trim_rust s =
  (* ASCII subset of Pattern_White_Space that fdinfo can carry:
     space, tab, LF, CR, VT, FF. *)
  let is_ws = function ' ' | '\t' | '\n' | '\r' | '\011' | '\012' -> true
    | _ -> false in
  let n = String.length s in
  let lo = ref 0 and hi = ref (n - 1) in
  while !lo < n && is_ws s.[!lo] do incr lo done;
  while !hi >= !lo && is_ws s.[!hi] do decr hi done;
  if !hi < !lo then "" else String.sub s !lo (!hi - !lo + 1)

let fdinfo_mount_id_of_text text =
  (* lines(): split on \n, a trailing \r is stripped by Rust
     Lines; find_map with parse-failure skip. *)
  let lines = String.split_on_char '\n' text in
  let prefix = "mnt_id:" in
  let plen = String.length prefix in
  let rec go = function
    | [] -> None
    | line :: rest ->
        let line =
          let n = String.length line in
          if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
          else line
        in
        if String.length line >= plen
           && String.sub line 0 plen = prefix
        then
          let raw = String.sub line plen (String.length line - plen) in
          match parse_u64_rust (trim_rust raw) with
          | Some id -> Some id
          | None -> go rest (* find_map skips, does not stop *)
        else go rest
  in
  go lines

(* STATX_MNT_ID mask bit (linux/stat.h): 0x00001000. *)
let statx_mnt_id_bit = 0x1000

type mount_id_sources = {
  mis_fdinfo : string option; (* None = read_to_string failed *)
  mis_statx : (int * int64) option;
      (* Some (stx_mask, stx_mnt_id); None = statx error *)
}

let mount_id_of_sources sources =
  let from_fdinfo =
    match sources.mis_fdinfo with
    | None -> None
    | Some text -> fdinfo_mount_id_of_text text
  in
  let id =
    match from_fdinfo with
    | Some _ as some -> some
    | None -> (
        match sources.mis_statx with
        | Some (mask, mnt_id) when mask land statx_mnt_id_bit <> 0 ->
            Some mnt_id
        | _ -> None)
  in
  Option.map (Printf.sprintf "%Lu") id

(* has_single_mount_path(file, path): use the file's mount
   identity for its own path or a missing child of a pinned
   directory. masked_root is always None here. A missing mount
   id is a hard error with its own wording (unlike inspect,
   where check_mounts tolerates None by requiring all
   containing mounts to agree): without an id the single-path
   claim cannot be established. Ok(paths.len() == 1); the
   directory itself is always in the set, so len >= 1 and
   false means at least one exposed alias exists. *)
let cannot_identify_file_mount = "cannot identify file mount"

let has_single_mount_path_decision ~inputs =
  match inputs.mi_mount_id with
  | None -> Error cannot_identify_file_mount
  | Some _ -> (
      match
        M.daemon_check_mounts ~directory:inputs.mi_path
          ~device:inputs.mi_device ~filesystem:inputs.mi_filesystem
          ~mount_id:inputs.mi_mount_id ~mountinfo:inputs.mi_mountinfo
          ~masked_root:None
      with
      | Ok paths -> Ok (List.length paths = 1)
      | Error msg -> Error msg)

(* check_mounts error taxonomy recap (body in
   Codex_linux_helper_mounts): the generic invalid wording is
   io::Error::other (kind Other); the unsupported-alias wording
   is PermissionDenied and names the destination. Both are
   fail-closed: no mask set is returned on either. *)
let daemon_mounts_error_kinds =
  [ (M.daemon_mounts_invalid, "Other");
    ( "app-server socket directory has an unsupported host mount at \
       {destination}; remove the bind-mount alias or nested mount \
       before starting the sandbox",
      "PermissionDenied" ) ]

(* ================================================================= *)
(* 3. Seatbelt daemon protection policy, exact executable            *)
(*    (sandboxing/src/seatbelt_daemon.rs)                            *)
(* ================================================================= *)

(* Mandatory pathname and network protections for privileged
   daemon sockets. Emit these after all grants, including
   implicit platform access. The round-10 transcription in
   Codex_platform_exec renders the same shape with a naive
   quote; this section is the byte-exact version: the directory
   is quoted with serde_json::to_string(&directory
   .to_string_lossy()), ancestors come from Path::ancestors()
   .skip(1), rules join with "\n" and carry no trailing
   newline. A serde_json failure (unreachable for a string in
   practice) maps to SeatbeltPreparationError::FileSystem. *)

(* String::from_utf8_lossy semantics: each maximal invalid
   subsequence is replaced by one U+FFFD, following the WHATWG
   substitution-of-maximal-subpart rule Rust implements. Valid
   UTF-8 passes through byte-identical. *)
let utf8_lossy s =
  let n = String.length s in
  let buf = Buffer.create n in
  let replacement = "\239\191\189" in
  let cont i = i < n && Char.code s.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i < n then begin
      let b = Char.code s.[i] in
      if b < 0x80 then begin Buffer.add_char buf s.[i]; go (i + 1) end
      else if b >= 0xc2 && b <= 0xdf && cont (i + 1) then begin
        Buffer.add_substring buf s i 2; go (i + 2)
      end
      else if b >= 0xe0 && b <= 0xef && cont (i + 1) && cont (i + 2)
              && not (b = 0xe0 && Char.code s.[i + 1] < 0xa0)
              && not (b = 0xed && Char.code s.[i + 1] > 0x9f)
      then begin Buffer.add_substring buf s i 3; go (i + 3) end
      else if b >= 0xf0 && b <= 0xf4 && cont (i + 1) && cont (i + 2)
              && cont (i + 3)
              && not (b = 0xf0 && Char.code s.[i + 1] < 0x90)
              && not (b = 0xf4 && Char.code s.[i + 1] > 0x8f)
      then begin Buffer.add_substring buf s i 4; go (i + 4) end
      else begin
        (* maximal subpart: consume the longest valid prefix of
           a would-be sequence, at least one byte *)
        let consumed =
          if b >= 0xe0 && b <= 0xef && cont (i + 1)
             && not (b = 0xe0 && Char.code s.[i + 1] < 0xa0)
             && not (b = 0xed && Char.code s.[i + 1] > 0x9f)
          then 2
          else if b >= 0xf0 && b <= 0xf4 && cont (i + 1) && cont (i + 2)
                  && not (b = 0xf0 && Char.code s.[i + 1] < 0x90)
                  && not (b = 0xf4 && Char.code s.[i + 1] > 0x8f)
          then 3
          else if b >= 0xf0 && b <= 0xf4 && cont (i + 1)
                  && not (b = 0xf0 && Char.code s.[i + 1] < 0x90)
                  && not (b = 0xf4 && Char.code s.[i + 1] > 0x8f)
          then 2
          else 1
        in
        Buffer.add_string buf replacement;
        go (i + consumed)
      end
    end
  in
  go 0;
  Buffer.contents buf

(* serde_json::to_string for a string: double-quoted, escapes
   quote, backslash and control chars (b/t/n/f/r named, other
   C0 as unicode escapes, lowercase hex, zero-padded to 4).
   DEL 0x7f and non-ASCII pass through unescaped (serde_json
   does not escape forward slash or non-ASCII by default). *)
let serde_json_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\008' -> Buffer.add_string buf "\\b"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\012' -> Buffer.add_string buf "\\f"
      | '\r' -> Buffer.add_string buf "\\r"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* Path::ancestors(): the path itself, then each parent up to
   the root. For an absolute path the last ancestor is "/".
   Trailing slashes are normalized away by Path components
   ("/a/b/" ancestors = ["/a/b"; "/a"; "/"]); a relative path
   ends at "" (ancestors of "a/b" = ["a/b"; "a"; ""]). The
   daemon directory is always absolute (canonical /tmp join),
   but the executable keeps the relative corner exact. *)
let path_ancestors path =
  let strip_trailing p =
    let n = ref (String.length p) in
    while !n > 1 && p.[!n - 1] = '/' do decr n done;
    String.sub p 0 !n
  in
  let rec go p acc =
    let acc = p :: acc in
    match String.rindex_opt p '/' with
    | None -> if p = "" then acc else go "" acc
    | Some 0 -> if p = "/" then acc else go "/" acc
    | Some i -> go (String.sub p 0 i) acc
  in
  List.rev (go (strip_trailing path) [])

(* protection_policy(directory) -> Result<String,
   SeatbeltPreparationError>:
   rules = [ head ]; for ancestor in directory.ancestors()
   .skip(1): rules.push(unlink-deny); Ok(rules.join("\n")).
   Head denies read/write on literal+subpath and outbound
   unix-socket connections to the subpath. Moving an ancestor
   would relocate the entire protected subtree beyond both
   pathname rules, so unlink is denied on every ancestor
   directory (vnode-type DIRECTORY guard: unlinking a regular
   file that happens to share an ancestor spelling is not the
   threat); sibling writes still work. *)
let seatbelt_daemon_protection_policy_exact ~directory =
  let quoted = serde_json_quote (utf8_lossy directory) in
  let head =
    Printf.sprintf
      "(deny file-read* file-write* (literal %s) (subpath %s))\n\
       (deny network-outbound (remote unix-socket (subpath %s)))"
      quoted quoted quoted
  in
  let ancestors =
    match path_ancestors directory with _ :: rest -> rest | [] -> []
  in
  let unlink_rules =
    List.map
      (fun ancestor ->
        Printf.sprintf
          "(deny file-write-unlink (require-all (vnode-type \
           DIRECTORY) (literal %s)))"
          (serde_json_quote (utf8_lossy ancestor)))
      ancestors
  in
  String.concat "\n" (head :: unlink_rules)

(* Emission position is the security property: the policy is
   appended after every grant, including implicit platform
   access and extra_allow_unix_sockets naming the daemon root
   itself. seatbelt_daemon_socket_tests.rs pins this: with
   network Enabled, workspace-write including /tmp, and
   extra_allow_unix_sockets = [daemon root], a sandboxed
   python still cannot connect to the daemon socket directly
   or through a workspace symlink alias, cannot hardlink it,
   yet can connect to an unrelated workspace socket and bind
   its own. Deny-after-allow in seatbelt profile order is
   what makes the explicit allow lose. *)
let seatbelt_daemon_emission =
  [ "base policy grants";
    "network policy grants (incl. extra_allow_unix_sockets)";
    "platform-default / scratch / credential grants";
    "seatbelt_daemon::protection_policy (LAST, deny wins)" ]

let seatbelt_daemon_test_golden =
  "daemon_sockets_are_denied_despite_network_and_tmp_write_grants: \
   exit code Some(0) from /usr/bin/python3 under \
   /usr/bin/sandbox-exec; daemon connect via direct path and \
   via symlink alias both raise OSError, hardlink raises \
   OSError, unrelated socket connect and own bind/listen/accept \
   succeed"

(* ================================================================= *)
(* 4. Exec-server remote sandbox prepare                             *)
(*    (exec-server/src/process_sandbox.rs + sandbox_selection.rs)    *)
(* ================================================================= *)

(* The remote-control surface: a controller sends ExecParams to
   an executor (possibly another machine); the executor decides
   locally how the process is sandboxed. Controller-supplied
   sandbox context is never trusted for host facts: MXC
   availability, runtime paths, proxy routing and the pwsh
   fallback are all resolved on the executor. Every refusal is
   a JSONRPCErrorError; sandbox-availability refusals carry
   ProcessStartErrorData in the error data field so the
   controller can distinguish "update/retry elsewhere" from a
   plain bad request. *)

type jsonrpc_error = {
  je_code : int;
  je_message : string;
  je_data_kind : string option;
      (* ProcessStartErrorData kind tag, camelCase wire *)
}

(* rpc.rs constructors: invalid_request -32600, method_not_found
   -32601, invalid_params -32602, not_found -32004,
   internal_error -32603; data starts None in all of them. *)
let rpc_invalid_request message =
  { je_code = -32600; je_message = message; je_data_kind = None }

let rpc_method_not_found message =
  { je_code = -32601; je_message = message; je_data_kind = None }

let rpc_invalid_params message =
  { je_code = -32602; je_message = message; je_data_kind = None }

let rpc_not_found message =
  { je_code = -32004; je_message = message; je_data_kind = None }

let rpc_internal_error message =
  { je_code = -32603; je_message = message; je_data_kind = None }

(* ProcessStartErrorData: serde(tag = "kind", rename_all =
   "camelCase") unit variants, attach_to overwrites error.data
   with json!(self), i.e. {"kind":"sandboxUnavailable"} etc.
   The code/message of the underlying error are untouched. *)
type process_start_error_data =
  | Psd_spawn_not_found
  | Psd_spawn_permission_denied
  | Psd_spawn_failed
  | Psd_sandbox_unavailable
  | Psd_sandbox_preparation

let process_start_error_kind = function
  | Psd_spawn_not_found -> "spawnNotFound"
  | Psd_spawn_permission_denied -> "spawnPermissionDenied"
  | Psd_spawn_failed -> "spawnFailed"
  | Psd_sandbox_unavailable -> "sandboxUnavailable"
  | Psd_sandbox_preparation -> "sandboxPreparation"

let attach_process_start_error data error =
  { error with je_data_kind = Some (process_start_error_kind data) }

let process_start_error_data_json data =
  Printf.sprintf "{\"kind\":\"%s\"}" (process_start_error_kind data)

(* ProcessSandboxType wire (ExecResponse.sandbox_type, camelCase,
   None from an old peer means "not reported", distinct from
   the reported None variant "explicitly unsandboxed"). *)
type process_sandbox_type =
  | Pst_none
  | Pst_macos_seatbelt
  | Pst_linux_seccomp
  | Pst_windows_restricted_token
  | Pst_windows_mxc

let process_sandbox_type_wire = function
  | Pst_none -> "none"
  | Pst_macos_seatbelt -> "macosSeatbelt"
  | Pst_linux_seccomp -> "linuxSeccomp"
  | Pst_windows_restricted_token -> "windowsRestrictedToken"
  | Pst_windows_mxc -> "windowsMxc"

(* sandbox_selection.rs: translates the controller's
   WindowsSandboxSelection into (SandboxSelection,
   WindowsSandboxLevel). MXC is the odd one out: Explicit
   selection (no platform fallback, fail closed) with level
   Disabled, because MXC is not a token level. Every other
   selection is Platform { preference: Require, windows_sandbox }
   -- Require means a platform sandbox must be applied or the
   launch fails; there is no silent native downgrade. *)
type windows_sandbox_selection =
  | Wss_disabled
  | Wss_restricted_token
  | Wss_elevated
  | Wss_mxc

type sandbox_type =
  | St_none
  | St_macos_seatbelt
  | St_linux_seccomp
  | St_windows_restricted_token
  | St_windows_mxc

let sandbox_type_name = function
  | St_none -> "None"
  | St_macos_seatbelt -> "MacosSeatbelt"
  | St_linux_seccomp -> "LinuxSeccomp"
  | St_windows_restricted_token -> "WindowsRestrictedToken"
  | St_windows_mxc -> "WindowsMxc"

let windows_sandbox_backend = function
  | Wss_disabled -> St_none
  | Wss_restricted_token | Wss_elevated -> St_windows_restricted_token
  | Wss_mxc -> St_windows_mxc

type windows_sandbox_level =
  | Wsl_disabled
  | Wsl_restricted_token
  | Wsl_elevated

type sandbox_selection =
  | Sel_explicit of sandbox_type
  | Sel_platform_require of sandbox_type (* windows_sandbox field *)

let sandbox_selection_of context_selection =
  let backend = windows_sandbox_backend context_selection in
  match context_selection with
  | Wss_mxc -> (Sel_explicit backend, Wsl_disabled)
  | Wss_disabled -> (Sel_platform_require backend, Wsl_disabled)
  | Wss_restricted_token ->
      (Sel_platform_require backend, Wsl_restricted_token)
  | Wss_elevated -> (Sel_platform_require backend, Wsl_elevated)

(* validate_remote_mxc(info): capability gate checked before a
   session accepts an explicit MXC request; io::ErrorKind::
   Unsupported with update-the-executor wording. *)
let validate_remote_mxc ~capability_windows_mxc =
  if capability_windows_mxc then Ok ()
  else
    Error
      ( "Unsupported",
        "exec-server does not support the requested MXC Windows \
         sandbox; update the executor" )

(* prepare_exec_request_with_telemetry step order. The tracing
   span is "codex.exec_server.process_prepare_sandbox" with a
   single field process.id = trace_process_id(params.process_id);
   params themselves are skip_all (never logged). *)
let prepare_span_name = "codex.exec_server.process_prepare_sandbox"

type prepare_inputs = {
  pi_platform : host_platform;
  pi_requests_transparent_tcp : bool;
  pi_has_sandbox_context : bool;
  pi_windows_selection : windows_sandbox_selection;
  pi_arg0 : string option;
  pi_mxc_available : bool;
  pi_has_network_proxy_launch : bool;
  pi_enforce_managed_network : bool;
  pi_has_managed_network_context : bool;
  pi_runtime_paths_configured : bool;
  pi_tcp_upstream_proxy_configured : bool;
  pi_argv : string list;
  pi_native_cwd_valid : bool;
  pi_native_wrap_error : string option;
  pi_transform_error : [ `Sandbox_unavailable of string
                        | `Other of string ] option;
}

type prepare_outcome =
  | Prepare_error of jsonrpc_error
  | Prepare_native (* WrappedSandboxCommand::native *)
  | Prepare_sandboxed of {
      program : string;
      args : string list;
      selection : sandbox_selection;
      level : windows_sandbox_level;
      enforce_managed_network : bool;
      arg0_helper_spliced : bool;
    }

(* Gate order, first failure wins, exactly as upstream:
   1. transparent TCP requires Linux AND a sandbox context.
   2. MXC context: custom arg0 refused BEFORE availability is
      probed; unavailable MXC is SandboxUnavailable-tagged.
   3. prepare_managed_network (section 5) -- runs even for a
      native launch, and its failures precede native wrapping.
   4. No sandbox context: validate_native_cwd, then
      WrappedSandboxCommand::native(argv, cwd, env, arg0);
      wrap errors are plain invalid_params.
   5. Sandbox context but no runtime paths:
      SandboxUnavailable-tagged invalid_params.
   6. Manager construction with per-cfg builders, selection
      translation, argv split (empty argv refused only here:
      a native empty argv reaches the native wrapper instead).
   7. Unix arg0 helper splice / Windows pwsh fallback.
   8. transform; SandboxUnavailable keeps its tag, every other
      transform error becomes SandboxPreparation-tagged with
      "failed to prepare process sandbox: {err}".
   9. run_integrity_checks(prepared.integrity_request(
      sandbox_override)).await -- after transform, before the
      prepared command is returned; its outcome is recorded,
      not a launch gate in this function. *)
let transparent_tcp_refusal =
  "transparent TCP requires a managed Linux sandbox"

let mxc_arg0_refusal = "MXC custom argv0 is not supported"
let mxc_unavailable_refusal = "native MXC is unavailable on this executor"
let runtime_paths_refusal = "sandbox runtime paths are not configured"
let empty_argv_refusal = "argv must not be empty"

let arg0_exec_helper_arg1 = "--codex-run-as-arg0-exec-helper"

let prepare_decision inputs =
  if
    inputs.pi_requests_transparent_tcp
    && (inputs.pi_platform <> Host_linux
        || not inputs.pi_has_sandbox_context)
  then Prepare_error (rpc_invalid_params transparent_tcp_refusal)
  else if
    inputs.pi_has_sandbox_context
    && inputs.pi_windows_selection = Wss_mxc
    && inputs.pi_arg0 <> None
  then Prepare_error (rpc_invalid_params mxc_arg0_refusal)
  else if
    inputs.pi_has_sandbox_context
    && inputs.pi_windows_selection = Wss_mxc
    && not inputs.pi_mxc_available
  then
    Prepare_error
      (attach_process_start_error Psd_sandbox_unavailable
         (rpc_invalid_params mxc_unavailable_refusal))
  else if not inputs.pi_has_sandbox_context then
    if not inputs.pi_native_cwd_valid then
      (* validate_native_cwd wording is built by the caller with
         the cwd URI; see validate_native_cwd_wording *)
      Prepare_error (rpc_invalid_params "cwd URI is not valid")
    else
      match inputs.pi_native_wrap_error with
      | Some msg -> Prepare_error (rpc_invalid_params msg)
      | None -> Prepare_native
  else if not inputs.pi_runtime_paths_configured then
    Prepare_error
      (attach_process_start_error Psd_sandbox_unavailable
         (rpc_invalid_params runtime_paths_refusal))
  else
    match inputs.pi_argv with
    | [] -> Prepare_error (rpc_invalid_params empty_argv_refusal)
    | program :: args -> (
        match inputs.pi_transform_error with
        | Some (`Sandbox_unavailable msg) ->
            Prepare_error
              (attach_process_start_error Psd_sandbox_unavailable
                 (rpc_invalid_params msg))
        | Some (`Other msg) ->
            Prepare_error
              (attach_process_start_error Psd_sandbox_preparation
                 (rpc_invalid_params
                    ("failed to prepare process sandbox: " ^ msg)))
        | None ->
            let selection, level =
              sandbox_selection_of inputs.pi_windows_selection
            in
            let spliced =
              inputs.pi_platform <> Host_windows
              && inputs.pi_arg0 <> None
            in
            let program, args =
              if spliced then
                ( "<codex_self_exe>",
                  arg0_exec_helper_arg1
                  :: Option.get inputs.pi_arg0
                  :: inputs.pi_argv )
              else (program, args)
            in
            Prepare_sandboxed
              { program;
                args;
                selection;
                level;
                enforce_managed_network =
                  inputs.pi_enforce_managed_network
                  || inputs.pi_requests_transparent_tcp;
                arg0_helper_spliced = spliced })

(* validate_native_cwd: cwd.to_abs_path() must succeed on THIS
   host; a controller-side path URI that is not valid on the
   executor is invalid_params naming both the URI and the
   conversion error. Only the native path validates this way;
   the sandboxed path carries cwd into the transform. *)
let validate_native_cwd_wording ~cwd_uri ~error =
  Printf.sprintf
    "cwd URI `%s` is not valid on this exec-server host: %s" cwd_uri
    error

(* Manager construction, per-cfg builder order:
   SandboxManager::new()
     .with_linux_sandbox_pid_namespace(runtime_paths...)
     .with_linux_sandbox_transparent_tcp(runtime_paths...)
     [windows] .with_windows_token_session(
        context.windows_sandbox_proxy_settings_mode
          .unwrap_or_default())
     [macos] .with_allowed_symlinked_codex_home(
        runtime_paths.allowed_symlinked_codex_home.clone())
   The pid-namespace / transparent-tcp switches come from
   executor runtime options, never from the controller. *)
let manager_builder_steps platform =
  [ "SandboxManager::new()";
    "with_linux_sandbox_pid_namespace(runtime_paths)";
    "with_linux_sandbox_transparent_tcp(runtime_paths)" ]
  @ (match platform with
     | Host_windows ->
         [ "with_windows_token_session(proxy_settings_mode \
            .unwrap_or_default())" ]
     | Host_macos ->
         [ "with_allowed_symlinked_codex_home(runtime_paths.clone())" ]
     | Host_linux -> [])

(* Transform request assembly (field order as constructed):
   command { program, args, cwd, env, managed_network,
   additional_permissions: None } -- remote requests never carry
   additional permissions; permissions/workspace_roots/
   sandbox_policy_cwd/use_legacy_landlock come from the sandbox
   context; network = SandboxNetwork::new(enforce, proxy,
   environment_id: None); executables = Executor { codex:
   codex_self_exe, linux_sandbox: codex_linux_sandbox_exe,
   arg0: params.arg0 } -- note arg0 is ALSO passed here even
   when the unix splice already encoded it in argv, so the
   linux helper can pin the inner argv0. *)
let transform_request_fields =
  [ "command.program"; "command.args"; "command.cwd"; "command.env";
    "command.managed_network"; "command.additional_permissions=None";
    "permissions=&context.permissions";
    "workspace_roots=Some(&context.workspace_roots)"; "selection";
    "network=SandboxNetwork::new(enforce_managed_network, proxy, \
     environment_id=None)";
    "sandbox_policy_cwd=&context.cwd";
    "executables=Executor{codex, linux_sandbox, arg0}";
    "use_legacy_landlock=context.use_legacy_landlock";
    "windows_sandbox_level" ]

(* Unix arg0 splice: helper_args capacity is argv.len() + 2
   exactly; program becomes codex_self_exe, args become
   [CODEX_ARG0_EXEC_HELPER_ARG1, arg0, argv...]. On non-unix
   the splice does not exist (cfg), and arg0 is dropped from
   program/args (it still rides in executables.arg0).
   The splice happens INSIDE the sandbox wrap: the helper runs
   sandboxed and execs the real program with the custom argv0,
   which process_sandbox_tests pins as
   sandbox_request_routes_custom_arg0_to_inner_helper. *)
let arg0_splice_capacity argv_len = argv_len + 2

let arg0_splice ~self_exe ~arg0 ~argv =
  (self_exe, arg0_exec_helper_arg1 :: arg0 :: argv)

(* Windows pwsh fallback: only for Elevated or MXC selection,
   only when the program file_stem is pwsh/powershell under
   ASCII case-insensitive comparison, and only when
   fallback_powershell_shell_for_windows_sandbox finds a
   sandbox-compatible shell; otherwise the program is
   unchanged. Remote controllers cannot resolve a
   sandbox-compatible shell on this host, so the executor
   rewrites it. RestrictedToken does NOT get the fallback. *)
let ascii_eq_ignore_case a b =
  String.length a = String.length b
  && String.lowercase_ascii a = String.lowercase_ascii b

(* Rust Path::file_stem: file_name up to the last '.'; a leading
   dot file (".pwsh") has stem ".pwsh" (no extension), "pwsh."
   has stem "pwsh", "pwsh.exe" stem "pwsh", ".." / "." have no
   file_name and therefore no stem. *)
let path_file_name path =
  let n = String.length path in
  let trimmed =
    let i = ref n in
    while !i > 0 && (path.[!i - 1] = '/' || path.[!i - 1] = '\\') do
      decr i
    done;
    String.sub path 0 !i
  in
  match
    max (Option.value (String.rindex_opt trimmed '/') ~default:(-1))
      (Option.value (String.rindex_opt trimmed '\\') ~default:(-1))
  with
  | -1 -> if trimmed = "" then None else Some trimmed
  | i ->
      let name = String.sub trimmed (i + 1) (String.length trimmed - i - 1) in
      if name = "" || name = "." || name = ".." then None else Some name

let path_file_stem path =
  match path_file_name path with
  | None -> None
  | Some name -> (
      match String.rindex_opt name '.' with
      | None | Some 0 -> Some name
      | Some i -> Some (String.sub name 0 i))

let pwsh_fallback_applies ~selection ~program ~fallback_found =
  (selection = Wss_elevated || selection = Wss_mxc)
  && fallback_found
  &&
  match path_file_stem program with
  | Some stem ->
      ascii_eq_ignore_case stem "pwsh"
      || ascii_eq_ignore_case stem "powershell"
  | None -> false

(* ================================================================= *)
(* 5. Executor managed-network prepare                               *)
(*    (process_sandbox.rs prepare_managed_network)                   *)
(* ================================================================= *)

(* Returns (env, Option<PreparedNetworkRoute>,
   Option<NetworkProxyHandle>). Two disjoint shapes: with an
   executor-local proxy (launch config present and routing
   exists) the route is the proxy's sandbox_context and the
   handle keeps the proxy alive; without one the route is the
   controller's portable managed_network context rehydrated
   via PreparedNetworkRoute::from_portable_context and there
   is no handle. *)

let mandatory_tcp_upstream_refusal =
  "a mandatory TCP upstream requires an executor-local managed proxy"

(* without_executor_proxy(env) closure, shared by three exits:
   if (enforce_managed_network || managed_network.is_some())
   && runtime_paths.tcp_upstream_proxy.is_some(), refuse --
   a mandatory TCP upstream cannot be honored without the
   executor-local proxy, and silently dropping it would break
   the network policy. Otherwise route = portable context. *)
let without_executor_proxy_decision ~enforce_managed_network
    ~has_managed_network ~tcp_upstream_configured =
  if
    (enforce_managed_network || has_managed_network)
    && tcp_upstream_configured
  then Error (rpc_invalid_params mandatory_tcp_upstream_refusal)
  else Ok has_managed_network (* route present iff context present *)

type managed_network_inputs = {
  mn_platform : host_platform;
  mn_has_launch_config : bool;
  mn_has_sandbox_context : bool;
  mn_windows_selection : windows_sandbox_selection;
  mn_enforce_managed_network : bool;
  mn_has_managed_network : bool;
  mn_tcp_upstream_configured : bool;
  mn_remote_launch_config_valid : bool;
  mn_proxy_config_readable : bool;
  mn_start_managed_ok : bool;
  mn_prepare_for_environment_ok : bool;
  mn_credential_masking_enabled : bool;
  mn_credentials_unmasked : bool;
  mn_credentials_apply_ok : bool;
}

type managed_network_outcome =
  | Mn_error of jsonrpc_error
  | Mn_without_executor_proxy of { route_present : bool;
                                   env_stripped : bool }
  | Mn_with_executor_proxy of { warn_unmasked_credentials : bool }

(* Step order:
   1. No network_proxy launch config -> without_executor_proxy
      (env untouched, NOT stripped).
   2. routing = executor_managed_proxy_routing(sandbox.map(
      windows_sandbox_backend)): Some context always routes
      (MXC on Windows = DedicatedListeners, else SharedIngress);
      no context on Windows -> None (a native Windows process
      has no sandbox token SID for shared proxy ingress); no
      context off Windows -> SharedIngress.
   3. routing None -> strip_managed_proxy_env(env) THEN
      without_executor_proxy(stripped): the controller's proxy
      env must not leak into a native Windows launch.
   4. NetworkProxyState::from_remote_launch_config(launch,
      Platform::native(), credential_brokers, &env):
      invalid_params "invalid network proxy config: {err}".
   5. credential_masking = state.current_cfg().await
      .credential_broker; read failure is INTERNAL error
      "failed to read executor network proxy config: {err}"
      (executor fault, not controller fault -- the code split
      is deliberate).
   6. Runtime-path wiring: set_proxy_private_ips_via_upstream,
      set_tcp_upstream_proxy if configured; policy audit
      observer; telemetry launch span context; process log
      metadata (thread_id, tool_call_id, executor identity
      from registration). All before start.
   7. NetworkProxy::start_managed(ManagedProxyLaunch::from
      (state), routing, decider, blocked_request_observer:
      None): internal_error(err.to_string()) on failure.
   8. credentials = credential_masking.then(ShellStartup
      Credentials::for_command(argv, arg0, shell_snapshot
      (name, path), &env)) -- computed from the ORIGINAL env,
      before prepare_for_optional_environment rewrites it.
   9. prepared = proxy.prepare_for_optional_environment(env,
      environment_id: None): internal_error "failed to prepare
      executor network proxy: {err}".
  10. credentials.apply(&proxy, &mut prepared.env):
      invalid_params(err.to_string()); an UnmaskedCommand
      credential set first logs the verbatim warn below and
      proceeds unmasked (availability over masking, but never
      silently). *)
let unmasked_credentials_warn =
  "Credential masking is unavailable for this shell startup; \
   preserving shell profiles and snapshots and running with \
   unmasked credentials."

let managed_network_decision inputs =
  if not inputs.mn_has_launch_config then
    match
      without_executor_proxy_decision
        ~enforce_managed_network:inputs.mn_enforce_managed_network
        ~has_managed_network:inputs.mn_has_managed_network
        ~tcp_upstream_configured:inputs.mn_tcp_upstream_configured
    with
    | Error e -> Mn_error e
    | Ok route_present ->
        Mn_without_executor_proxy { route_present; env_stripped = false }
  else
    let routing =
      W.executor_managed_proxy_routing
        ~on_windows:(inputs.mn_platform = Host_windows)
        (if inputs.mn_has_sandbox_context then
           Some
             (match windows_sandbox_backend inputs.mn_windows_selection with
              | St_none -> W.None_type
              | St_macos_seatbelt -> W.Macos_seatbelt
              | St_linux_seccomp -> W.Linux_seccomp
              | St_windows_restricted_token -> W.Windows_restricted_token
              | St_windows_mxc -> W.Windows_mxc)
         else None)
    in
    match routing with
    | None -> (
        match
          without_executor_proxy_decision
            ~enforce_managed_network:inputs.mn_enforce_managed_network
            ~has_managed_network:inputs.mn_has_managed_network
            ~tcp_upstream_configured:inputs.mn_tcp_upstream_configured
        with
        | Error e -> Mn_error e
        | Ok route_present ->
            Mn_without_executor_proxy { route_present; env_stripped = true })
    | Some _ ->
        if not inputs.mn_remote_launch_config_valid then
          Mn_error
            (rpc_invalid_params "invalid network proxy config: {err}")
        else if not inputs.mn_proxy_config_readable then
          Mn_error
            (rpc_internal_error
               "failed to read executor network proxy config: {err}")
        else if not inputs.mn_start_managed_ok then
          Mn_error (rpc_internal_error "{err}")
        else if not inputs.mn_prepare_for_environment_ok then
          Mn_error
            (rpc_internal_error
               "failed to prepare executor network proxy: {err}")
        else if
          inputs.mn_credential_masking_enabled
          && not inputs.mn_credentials_apply_ok
        then Mn_error (rpc_invalid_params "{err}")
        else
          Mn_with_executor_proxy
            { warn_unmasked_credentials =
                inputs.mn_credential_masking_enabled
                && inputs.mn_credentials_unmasked }

(* Error-code split registry for the whole prepare pipeline:
   controller faults are invalid_params (-32602), executor
   faults internal_error (-32603); the tag in data, when
   present, is orthogonal to the code. *)
let prepare_error_code_registry =
  [ ("transparent TCP requires a managed Linux sandbox", -32602, None);
    ("MXC custom argv0 is not supported", -32602, None);
    (mxc_unavailable_refusal, -32602, Some "sandboxUnavailable");
    (runtime_paths_refusal, -32602, Some "sandboxUnavailable");
    ("argv must not be empty", -32602, None);
    (mandatory_tcp_upstream_refusal, -32602, None);
    ("invalid network proxy config: {err}", -32602, None);
    ("failed to read executor network proxy config: {err}", -32603, None);
    ("failed to prepare executor network proxy: {err}", -32603, None);
    ("failed to prepare process sandbox: {err}", -32602,
     Some "sandboxPreparation") ]

(* ================================================================= *)
(* 6. Arg0 exec-helper body + section-1 placement                    *)
(*    (exec-server/src/arg0_exec_helper.rs, arg0/src/lib.rs)         *)
(* ================================================================= *)

(* CODEX_ARG0_EXEC_HELPER_ARG1 = "--codex-run-as-arg0-exec-helper"
   (exec-server re-exports it; arg0 imports it cfg(unix) only).
   Section-1 order around it: argv0 arms (linux-sandbox,
   apply_patch) first, then argv1 arms in the order MXC
   (compiled everywhere), arg0-exec-helper (unix only),
   fs-helper (everywhere), windows wrapper (windows only),
   core apply-patch. On Windows the exec-helper spelling falls
   through to the fs-helper check and then to a regular CLI
   invocation -- it is not an error there. *)
let section1_argv1_arm_order =
  [ ("CODEX_WINDOWS_MXC_ARG1", "everywhere", "run_windows_mxc_main");
    (arg0_exec_helper_arg1, "unix", "run_arg0_exec_helper_main");
    ("CODEX_FS_HELPER_ARG1", "everywhere", "run_fs_helper_main");
    ("CODEX_WINDOWS_SANDBOX_ARG1", "windows",
     "run_windows_sandbox_wrapper_main");
    ("CODEX_CORE_APPLY_PATCH_ARG1", "everywhere",
     "apply_patch exit 0/1") ]

type arg0_helper_outcome =
  | Helper_missing_arg0 (* eprintln + exit 1 *)
  | Helper_missing_program (* eprintln + exit 1 *)
  | Helper_exec of { arg0 : string; program : string; args : string list }
  | Helper_exec_failed of string (* eprintln wording, exit 1 *)
  | Helper_unsupported_platform (* non-unix body *)

(* Unix body: consume program name and helper mode blindly
   (args.next() twice, results discarded -- dispatch already
   matched argv1), then arg0, then program, then the rest are
   the program's args. Command::new(&program).arg0(arg0)
   .args(args).exec() replaces the process image; it only
   returns on failure, which prints
   "failed to exec {program:?}: {error}" (Debug formatting of
   the OsString: quoted, escapes applied) and exits 1. There
   is no PATH-search nuance beyond Command::new's own: a
   program containing a slash execs directly, a bare name
   searches PATH in the child env (inherited unchanged). *)
let arg0_helper_decision ~platform argv =
  if platform = Host_windows then Helper_unsupported_platform
  else
    match argv with
    | _program_name :: _helper_mode :: arg0 :: program :: args ->
        Helper_exec { arg0; program; args }
    | _ :: _ :: [ _arg0 ] -> Helper_missing_program
    | _ -> Helper_missing_arg0

let arg0_helper_wording = function
  | Helper_missing_arg0 -> "missing arg0 for exec helper"
  | Helper_missing_program -> "missing program for exec helper"
  | Helper_unsupported_platform ->
      "arg0 exec helper is only supported on Unix"
  | Helper_exec_failed msg -> msg
  | Helper_exec _ -> ""

let arg0_helper_exit_code = function
  | Helper_exec _ -> None (* exec replaces image, never returns *)
  | _ -> Some 1

(* Rust Debug for OsString/Path in the failure line: double
   quotes, backslash escapes for quote/backslash/control,
   non-UTF8 bytes as \xNN. This is the one place a
   controller-chosen program name is echoed by the helper. *)
let rust_debug_os_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 || Char.code c >= 0x7f ->
          (* byte-wise approximation: valid UTF-8 sequences are
             printed as-is by Rust Debug; only invalid bytes
             become \xNN. utf8_lossy first keeps this honest
             for the common case. *)
          Buffer.add_char buf c
      | c -> Buffer.add_char buf c)
    (utf8_lossy s);
  Buffer.add_char buf '"';
  Buffer.contents buf

let arg0_helper_exec_failure_wording ~program ~error =
  Printf.sprintf "failed to exec %s: %s"
    (rust_debug_os_string program) error

(* ================================================================= *)
(* 7. Platform spawn body field assembly (sandboxing/src/spawn.rs)   *)
(* ================================================================= *)

(* SpawnRequest is the executor-native launch request shared by
   local and exec-server execution. spawn_process arm order was
   transcribed in rounds 11/12; this section pins the field
   assembly of the Windows session request and the plain arms'
   constants, which are the remaining spawn-body semantics. *)

let terminal_size_default_rows = 24
let terminal_size_default_cols = 80
(* TerminalSize::default() = { rows: 24, cols: 80 }; the tty arm
   always spawns at this size, resize is a later pty operation,
   never a spawn parameter. *)

type windows_session_fields = {
  wsf_command : string list;
  wsf_timeout_ms : int option;
  wsf_read_roots_override_present : bool;
  wsf_read_roots_include_platform_defaults : bool;
  wsf_write_roots_override_present : bool;
  wsf_deny_read_paths : string list;
  wsf_deny_write_paths : string list;
  wsf_tty : bool;
  wsf_stdin_open : bool;
}

(* Windows arm assembly, in field order: permission_profile,
   workspace_roots, codex_home (find_codex_home, context
   "windows sandbox: failed to resolve codex_home"), command =
   once(program.to_str().context("Windows sandbox program path
   is not UTF-8")?.to_owned()).chain(args.cloned()), cwd,
   env_map = env.clone(), windows_sandbox_level, proxy_enforced,
   network_proxy_restricting_sid cloned, proxy_settings_mode,
   timeout_ms: None (spawn never times out; timeouts live in
   the exec layer above), overrides: read/write roots override
   pass through as Option<&[_]>, read_roots_include_platform_
   defaults defaults false when overrides absent, deny read/
   write additional paths default to a shared empty slice
   (empty_paths) when overrides absent. tty/stdin_open pass
   through verbatim. The whole call is .map(finish_spawn), so
   terminal-query answering wraps the Windows session exactly
   like the plain arms when tty. *)
let windows_session_assembly ~program ~program_utf8 ~args ~has_overrides
    ~read_roots_override ~include_platform_defaults ~write_roots_override
    ~additional_deny_read ~additional_deny_write ~tty ~stdin_open =
  if not program_utf8 then
    Error "Windows sandbox program path is not UTF-8"
  else
    Ok
      { wsf_command = program :: args;
        wsf_timeout_ms = None;
        wsf_read_roots_override_present =
          has_overrides && read_roots_override <> None;
        wsf_read_roots_include_platform_defaults =
          has_overrides && include_platform_defaults;
        wsf_write_roots_override_present =
          has_overrides && write_roots_override <> None;
        wsf_deny_read_paths =
          (if has_overrides then additional_deny_read else []);
        wsf_deny_write_paths =
          (if has_overrides then additional_deny_write else []);
        wsf_tty = tty;
        wsf_stdin_open = stdin_open }

let windows_spawn_context_wordings =
  [ "missing Windows sandbox spawn request";
    "windows sandbox: failed to resolve codex_home";
    "Windows sandbox program path is not UTF-8";
    "Windows sandbox process spawn is unavailable on this platform" ]

(* Plain arms: tty -> pty::spawn_process(program, args, cwd,
   env, arg0, TerminalSize::default(), inherited_fds);
   stdin_open -> pipe::spawn_process(..., inherited_fds
   .as_slice()); else pipe::spawn_process_no_stdin(..., 
   as_slice()). Note the tty arm takes ChildFds by value, the
   pipe arms take a slice; arg0 is forwarded to all three
   (this is where a native custom argv0 lands, as opposed to
   the sandboxed splice in section 4). finish_spawn wraps iff
   tty, on success only (map, not map_err): a failed spawn
   never starts the terminal-query responder. *)
type plain_spawn_arm = Arm_pty | Arm_pipe | Arm_pipe_no_stdin

let plain_spawn_arm ~tty ~stdin_open =
  if tty then Arm_pty else if stdin_open then Arm_pipe else Arm_pipe_no_stdin

let finish_spawn_wraps ~tty ~spawn_ok = tty && spawn_ok

(* TODO(anp) upstream, registered verbatim: reconcile the
   Windows backend copy with the supplied sandbox context
   (TurnEnvironment::sandbox_context for turns), preserving
   this launch snapshot. Until then WindowsSandboxSpawnRequest
   is a snapshot copy, and divergence between the turn context
   and the snapshot is a known upstream gap, not occx drift. *)
let windows_spawn_snapshot_todo =
  "TODO(anp): Reconcile the Windows backend copy with the supplied \
   sandbox context (TurnEnvironment::sandbox_context for turns), \
   preserving this launch snapshot."

(* ================================================================= *)
(* 8. Crate goldens registry (sandbox-adjacent crates)               *)
(* ================================================================= *)

(* Golden-bearing surfaces in the sandbox-adjacent crates at
   52baeae, surveyed file-wise: insta appears in exactly one
   file (arg0/src/lib.rs, the inline temporary-home snapshot
   transcribed in round 12); there are no .snap files in
   sandboxing, linux-sandbox, windows-sandbox-rs, mxc-sandbox,
   execpolicy, arg0 or exec-server. Everything else is
   pretty_assertions::assert_eq (structural equality with a
   diff on failure, no stored golden) or plain assert!. The
   four seatbelt .sbpl policy files are the closest thing to
   stored goldens: include_str! templates whose bytes are part
   of the profile semantics, registered below with exact
   sizes so a pin bump is a visible registry change. *)

type golden_surface = {
  gs_crate : string;
  gs_mechanism : string;
  gs_files : int;
  gs_note : string;
}

let golden_surfaces =
  [ { gs_crate = "arg0"; gs_mechanism = "insta inline snapshot";
      gs_files = 1;
      gs_note = "temporary-home wording, round-12 golden_compare" };
    { gs_crate = "sandboxing"; gs_mechanism = "pretty_assertions";
      gs_files = 14; gs_note = "no insta, no .snap" };
    { gs_crate = "linux-sandbox"; gs_mechanism = "pretty_assertions";
      gs_files = 27; gs_note = "no insta, no .snap" };
    { gs_crate = "windows-sandbox-rs";
      gs_mechanism = "pretty_assertions"; gs_files = 53;
      gs_note = "no insta, no .snap" };
    { gs_crate = "mxc-sandbox"; gs_mechanism = "pretty_assertions";
      gs_files = 2; gs_note = "no insta, no .snap" };
    { gs_crate = "execpolicy"; gs_mechanism = "pretty_assertions";
      gs_files = 3; gs_note = "no insta, no .snap" };
    { gs_crate = "arg0"; gs_mechanism = "pretty_assertions";
      gs_files = 2; gs_note = "plus the one insta file above" };
    { gs_crate = "exec-server"; gs_mechanism = "pretty_assertions";
      gs_files = 99; gs_note = "no insta, no .snap" } ]

type sbpl_template = {
  sbpl_path : string;
  sbpl_lines : int;
  sbpl_bytes : int;
}

let seatbelt_sbpl_templates =
  [ { sbpl_path = "sandboxing/src/seatbelt_base_policy.sbpl";
      sbpl_lines = 116; sbpl_bytes = 3910 };
    { sbpl_path = "sandboxing/src/seatbelt_network_policy.sbpl";
      sbpl_lines = 31; sbpl_bytes = 1145 };
    { sbpl_path = "sandboxing/src/seatbelt_preferences_policy.sbpl";
      sbpl_lines = 8; sbpl_bytes = 383 };
    { sbpl_path =
        "sandboxing/src/seatbelt_read_only_platform_defaults.sbpl";
      sbpl_lines = 188; sbpl_bytes = 7255 } ]

(* pretty_assertions assert_eq semantics vs insta: both sides
   are computed at test time, equality is structural (Debug
   rendering only formats the failure diff), there is no
   update mode and no stored file; a wording change fails the
   test until the expectation literal is edited in the same
   commit. The occx analogue is the selftest check registry:
   expectations are literals in code, compared exactly. *)
let pretty_assertions_semantics =
  [ "structural equality, Debug only for failure diff";
    "no stored golden file, no INSTA_UPDATE analogue";
    "expectation literal edited in the same commit as wording" ]

(* Golden wordings pinned by the daemon/remote test suites
   (expectation literals, transcribed for byte comparison via
   Codex_sandbox_effect_interpreter.golden_compare): *)
let daemon_remote_golden_wordings =
  [ daemon_unsafe_wording;
    M.daemon_mounts_invalid;
    cannot_identify_file_mount;
    transparent_tcp_refusal;
    mxc_arg0_refusal;
    mxc_unavailable_refusal;
    runtime_paths_refusal;
    empty_argv_refusal;
    mandatory_tcp_upstream_refusal;
    unmasked_credentials_warn;
    "missing arg0 for exec helper";
    "missing program for exec helper";
    "arg0 exec helper is only supported on Unix";
    "exec-server does not support the requested MXC Windows \
     sandbox; update the executor" ]

let golden_wordings_hash =
  R.hash_path (String.concat "\n" daemon_remote_golden_wordings)

(* Test-suite expectation registry (what the upstream tests
   pin, so a transcription drift is visible without running
   them under the hard rule): *)
let daemon_remote_test_expectations =
  [ ("linux-sandbox daemon_mounts_tests (324 lines)",
     "alias discovery: bind-mount alias masked, nested mount \
      and direct alias PermissionDenied, btrfs device mismatch \
      authorized only by mount id, covered-mount branch walk");
    ("linux-sandbox suite daemon_sockets_tests (380 lines)",
     "sandboxed process cannot reach daemon socket through \
      masked aliases; unrelated sockets unaffected");
    ("sandboxing seatbelt_daemon_socket_tests (84 lines)",
     seatbelt_daemon_test_golden);
    ("exec-server process_sandbox_tests (860 lines)",
     "native argv wrapped on executor, custom arg0 routed to \
      inner helper, transparent-TCP proxy config selection, \
      managed-network policy preserved, unix-socket allowlist \
      only when configured, native fields preserved, disabled \
      remote proxy config rejected before exporting ports, \
      unsupported MXC fails closed") ]

(* ================================================================= *)
(* 9. Precision corners                                              *)
(* ================================================================= *)

(* - Mount id: u64 decimal; "0" is a valid id spelling and is
     distinct from None. check_mounts compares spellings
     byte-wise, so a fdinfo id with a leading '+' parses to the
     same u64 and renders canonical decimal before comparison.
   - dev_t: major/minor extraction above is the glibc formula;
     makedev is its inverse only for values in range (major
     12+32 bits, minor 8+20 bits in the encoding).
   - Daemon dir mode: mode & 0o777 == 0o700 admits 0o4700 /
     0o2700 / 0o1700 (setuid/setgid/sticky masked out) and
     rejects 0o701 / 0o750 / 0o600. Creation mode 0o700 is
     umask-filtered: umask 0o077 still yields 0o700, umask
     0o777 yields 0o000 and prepare then rejects its own
     freshly created directory (no chmod repair upstream).
   - euid in the directory name is decimal u32; uid comparison
     in prepare is exact equality, root (0) is not special.
   - JSON-RPC codes are i64 on the wire; the five constructors
     here are the reserved -326xx/-320xx block, data tag is
     orthogonal.
   - argv splice capacity argv.len()+2 is exact: helper token,
     arg0, then the original argv (program included).
   - file_stem edges: "pwsh.exe" -> "pwsh", "PWSH.EXE" matches
     (stem fold), ".pwsh" -> ".pwsh" (no match), "pwsh." ->
     "pwsh" (match), "pwsh.tar.gz" -> "pwsh.tar" (no match),
     "a/b/pwsh" -> "pwsh", "a\\pwsh.exe" -> "pwsh" on Windows
     path parsing.
   - ancestors of "/tmp/codex-daemon-1000" skip(1) =
     ["/tmp"; "/"]: the root itself gets an unlink deny.
   - serde_json quoting: DEL and non-ASCII unescaped, C0
     controls \u00XX lowercase; lossy replacement is one
     U+FFFD per maximal invalid subsequence, so two adjacent
     invalid bytes can collapse to a single replacement. *)

let daemon_mode_accepted mode = mode land 0o777 = daemon_directory_mode

let daemon_create_mode_with_umask umask =
  daemon_directory_mode land lnot umask land 0o777

let mount_id_spelling_canonical raw =
  match parse_u64_rust (trim_rust raw) with
  | Some id -> Some (Printf.sprintf "%Lu" id)
  | None -> None

(* ================================================================= *)
(* 10. Per-upstream-module tick list (round 13)                      *)
(* ================================================================= *)

type tick = { tick_module : string; tick_where : string }

let round13_ticks =
  [ { tick_module = "uds/src/daemon_directory.rs";
      tick_where = "section 1: directory naming + prepare decision" };
    { tick_module = "linux-sandbox/src/daemon_mounts.rs (inspect layer)";
      tick_where =
        "section 2: cache identity, MountInputs::read, fdinfo/\
         statx fallback, has_single_mount_path" };
    { tick_module = "sandboxing/src/seatbelt_daemon.rs";
      tick_where = "section 3: byte-exact policy + emission order" };
    { tick_module = "exec-server/src/process_sandbox.rs";
      tick_where = "sections 4-5: remote prepare + managed network" };
    { tick_module = "exec-server/src/sandbox_selection.rs";
      tick_where = "section 4: selection/level translation, MXC gate" };
    { tick_module = "exec-server/src/arg0_exec_helper.rs";
      tick_where = "section 6: helper body + section-1 placement" };
    { tick_module = "exec-server/src/rpc.rs (error constructors)";
      tick_where = "section 4: codes + ProcessStartErrorData attach" };
    { tick_module = "sandboxing/src/spawn.rs (field assembly)";
      tick_where = "section 7: windows session fields, plain arms" };
    { tick_module = "sandbox-adjacent crate goldens";
      tick_where = "section 8: insta/pretty_assertions/.sbpl registry" } ]

(* Remaining registered wiring (not sandbox transcription):
   host execution of prepare/inspect/spawn on the executor
   (fork/exec, proxy start, socket bind), bin/main section-1
   wiring execution (integrator; arm order in section 6),
   macOS seatbelt + Windows/MXC platform execution
   (OCCX-057/058), daemon listener lifecycle itself
   (app-server-daemon crate, appserver line), remote-control
   transport enrollment/pairing (app-server-transport line;
   only its sandbox-decision surface is transcribed here). *)
