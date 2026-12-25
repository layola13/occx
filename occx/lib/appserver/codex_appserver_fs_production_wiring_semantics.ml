(* Completeness deepening round 67 (appserver line, dispatch
   round 66): blocked-arm re-audit plus the fs production-arm
   wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry): the 14 blocked census entries are
   unchanged -- 13 windows / 1 macOS native arms (daemon
   windows backend and prepare-install windows gated
   transitively through cfg(windows) parent modules, console
   exit / sandbox-log / permission-validation gated on the
   test fn, managed preferences gated cfg(target_os =
   "macos") on test and loader layer).  None is convertible
   on this host and none is fake-converted; rescan criteria
   stay registered per arm in the verdict registry and in
   codex_appserver_native_arm_wiring_semantics.

   Wiring layer: the fs/* production arms
   (request_processors/fs_processor.rs over the local
   ExecutorFileSystem in exec-server local_file_system.rs)
   answered several unconditional or fail-open successes
   while their decision cores sat unwired:
   - every AbsolutePathBuf path param (readFile, writeFile,
     createDirectory, getMetadata, readDirectory, remove,
     copy source/destination, watch) accepted relative and
     ~/... paths; upstream deserialization rejects them
     before the arm runs.  createUniqueDirectory is the
     exception: its path is a plain PathBuf with its own
     validation (deepening64) and is untouched here.
   - fs/createDirectory swallowed every mkdir error and
     treated absent recursive as false; upstream defaults
     recursive to true (create_dir_all) and propagates
     errors (existing file, non-recursive existing dir or
     missing parent).
   - fs/remove ignored recursive/force (both default true)
     and followed symlinks, deleting a linked directory
     tree; upstream removes the link itself, remove_dir
     when recursive is false, and only ignores a missing
     path when force is true.
   - fs/writeFile decoded base64 leniently, silently
     dropping invalid bytes; upstream STANDARD-decodes
     first and rejects with invalid_request before touching
     the file.
   - fs/getMetadata used lstat alone (broken symlink
     reported as success, no sizeBytes); upstream reports
     is_symlink from symlink_metadata but is_directory /
     is_file / size from the followed metadata, so a broken
     symlink errors and size_bytes is Some exactly for
     regular files.
   - fs/readDirectory reported is_file = not is_directory
     and kept broken symlinks; upstream resolves symlink
     entries, omits broken/inaccessible links, and reports
     the real file type.
   - fs/watch invented a watchId when absent, silently
     replaced a duplicate registration, and answered
     {watchId, path}; upstream requires watchId, rejects a
     duplicate with invalid_request "watchId already
     exists: {id}", and answers {path} only.  fs/unwatch
     requires watchId but stays idempotent for unknown ids.
   The fail-closed decisions are transcribed here and wired
   in codex_processors.ml; negative probes are resident in
   codex_selftest.ml.  Live filesystem watchers (fs/changed
   delivery) stay behind these decisions.  ococ overlap:
   none (no app-server fs/* surface in ococ); registered
   only. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/fs_processor.rs";
    "app-server/src/fs_watch.rs";
    "app-server-protocol/src/protocol/v2/fs.rs";
    "exec-server/src/local_file_system.rs";
  ]

(* ---- blocked-arm re-audit (unchanged, native hosts only) ---- *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

(* ---- AbsolutePathBuf params (protocol v2/fs.rs) ---- *)

(* Deserialized without a guard base: the base check runs
   before any home expansion, so "~/..." is rejected exactly
   like a plain relative path. *)
let absolute_path_error =
  "Invalid request: AbsolutePathBuf deserialized without a base path"

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

let absolute_path_decision path =
  if is_absolute_path path then Ok path else Error absolute_path_error

(* ---- option defaults (fs_processor.rs) ---- *)

(* recursive/force are Option<bool> defaulting to true via
   unwrap_or(true); an explicit false is the only opt-out. *)
let default_true = function Some value -> value | None -> true

(* ---- strict base64 (fs/writeFile STANDARD decode) ---- *)

let base64_value c =
  match c with
  | 'A' .. 'Z' -> Char.code c - Char.code 'A'
  | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
  | '0' .. '9' -> Char.code c - Char.code '0' + 52
  | '+' -> 62
  | '/' -> 63
  | _ -> -1

(* Mirrors the base64 crate STANDARD engine error Display:
   InvalidByte "Invalid byte {byte}, offset {index}.",
   InvalidLength "Encoded text cannot have a 6-bit
   remainder.", InvalidPadding "Invalid padding",
   InvalidLastSymbol "Invalid last symbol {byte}, offset
   {index}.".  Returns the decoded bytes on success. *)
let strict_base64_decode text =
  let length = String.length text in
  let padding =
    if length >= 2 && text.[length - 1] = '=' && text.[length - 2] = '='
    then 2
    else if length >= 1 && text.[length - 1] = '=' then 1
    else 0
  in
  let body = length - padding in
  let rec first_invalid index =
    if index >= body then None
    else if base64_value text.[index] < 0 then Some index
    else first_invalid (index + 1)
  in
  match first_invalid 0 with
  | Some index ->
      Error
        (Printf.sprintf "Invalid byte %d, offset %d."
           (Char.code text.[index]) index)
  | None ->
      if length mod 4 = 1 && padding = 0 then
        Error "Encoded text cannot have a 6-bit remainder."
      else if length mod 4 <> 0 then Error "Invalid padding"
      else if
        padding = 1 && body > 0
        && base64_value text.[body - 1] land 0x03 <> 0
      then
        Error
          (Printf.sprintf "Invalid last symbol %d, offset %d."
             (Char.code text.[body - 1]) (body - 1))
      else if
        padding = 2 && body > 0
        && base64_value text.[body - 1] land 0x0f <> 0
      then
        Error
          (Printf.sprintf "Invalid last symbol %d, offset %d."
             (Char.code text.[body - 1]) (body - 1))
      else
        let buf = Buffer.create (length * 3 / 4) in
        let acc = ref 0 and bits = ref 0 in
        for index = 0 to body - 1 do
          acc := (!acc lsl 6) lor base64_value text.[index];
          bits := !bits + 6;
          if !bits >= 8 then begin
            bits := !bits - 8;
            Buffer.add_char buf
              (Char.chr ((!acc lsr !bits) land 0xff))
          end
        done;
        Ok (Buffer.contents buf)

let write_file_base64_error detail =
  "fs/writeFile requires valid base64 dataBase64: " ^ detail

(* ---- watch registry (fs_watch.rs FsWatchManager) ---- *)

let watch_duplicate_error watch_id =
  Printf.sprintf "watchId already exists: %s" watch_id

(* watch requires an explicit connection-scoped watchId and
   rejects a duplicate registration; unwatch requires the id
   but removing an unknown id is still Ok upstream. *)
let watch_decision ~watch_id ~already_registered =
  match watch_id with
  | None -> Error "missing field `watchId`"
  | Some watch_id ->
      if already_registered then Error (watch_duplicate_error watch_id)
      else Ok watch_id

let unwatch_decision ~watch_id =
  match watch_id with
  | None -> Error "missing field `watchId`"
  | Some watch_id -> Ok watch_id

(* ---- metadata / directory entry projection ---- *)

(* size_bytes is Some exactly when the followed metadata is a
   regular file; directories, symlinks-to-directories and
   special files report null. *)
let size_bytes ~is_file ~size = if is_file then Some size else None
