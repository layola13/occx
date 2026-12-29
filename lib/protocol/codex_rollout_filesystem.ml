(* Rollout filesystem layer (round 2): compression, listing, search,
   session_index locking, policy, images references, locks.
   Upstream: codex-rs/rollout/src/{compression,config,image_envelope,
   image_fields,images,list,list_files,maintenance,metadata,
   model_context,ordinal,persistence_metrics,policy,recorder,
   reverse_jsonl_scanner,rollout_file_name,rollout_reference_index,
   search,seekable_reader,session_index,sqlite_metrics,state_db,
   writer_lock}.rs (+ compression/*, search/* submodules).
   Reuse: zstd via system zstd CLI child process, same engine pattern
   as ococ lib/sqlite_store.ml (system CLI child, no new dependency;
   no zstd headers/bindings on this machine, libzstd.so.1 present but
   no .h). Why not ococ code directly: ococ has no zstd/rollout code;
   opencode session storage semantics must not be fitted (CONTRACT 6).
   Depth: atomic compress/materialize with mtime preservation,
   append-through-materialize, deadlock-free subprocess capture.
   Depth: compression worker pass + persistence/sqlite/read metrics
   at end of file (synchronous, metrics as data records). Image DB
   externalize/hydrate in Codex_state_db. *)

module J = Codex_json
module R = Codex_rollout

(* compression.rs constants verbatim *)
let compressed_suffix = ".zst"
let max_not_found_retries = 3
let open_rollout_line_reader_retry_delay_ms = 50
let compression_level = 3
let min_rollout_age_secs = 7 * 24 * 60 * 60
let run_marker_stale_after_secs = 6 * 60 * 60
let worker_max_runtime_secs = 5 * 60 * 60
let run_marker_file_name = "rollout-compression.lock"
let max_concurrent_compression_jobs = 2
let locked_temp_prefix = "rollout-compress-locked-"

(* RolloutCompressionTrigger (compression.rs): Startup | Rpc only;
   round 27 removed invented Shutdown/Manual variants. *)
type compression_trigger = Trigger_startup | Trigger_rpc

let compression_trigger_tag = function
  | Trigger_startup -> "startup"
  | Trigger_rpc -> "rpc"

let is_compressed_path p =
  (* compression.rs path::is_compressed_rollout_path: file *name*
     ends with .jsonl.zst (a directory component never counts). *)
  Filename.check_suffix (Filename.basename p) ".jsonl.zst"

let compressed_rollout_path p =
  (* path::compressed_rollout_path: append .zst to the file name;
     a path with no file name falls back to rollout.jsonl.zst. *)
  if is_compressed_path p then p
  else if Filename.basename p = "" || Filename.basename p = "." then
    Filename.concat (Filename.dirname p) "rollout.jsonl.zst"
  else p ^ compressed_suffix

let plain_rollout_path p =
  (* path::plain_rollout_path strips one .zst suffix from the file
     name regardless of .jsonl (custom attachments included). *)
  let name = Filename.basename p in
  if Filename.check_suffix name compressed_suffix then
    Filename.concat (Filename.dirname p)
      (String.sub name 0 (String.length name - String.length compressed_suffix))
  else p

(* file_name::parse_rollout_file_name *)
let parse_rollout_file_name name =
  let plain =
    if Filename.check_suffix name compressed_suffix then
      String.sub name 0 (String.length name - String.length compressed_suffix)
    else name
  in
  if
    String.length plain >= 8
    && String.sub plain 0 8 = "rollout-"
    && Filename.check_suffix plain ".jsonl"
  then Some plain
  else None

let file_exists p = try Sys.file_exists p with _ -> false

(* existing_rollout_path: plain wins, else compressed sibling *)
let existing_rollout_path p =
  (* path_metadata.rs: plain before compressed, regular files only;
     a directory at the plain path does not hide the .zst sibling. *)
  let regular q =
    try (Unix.stat q).Unix.st_kind = Unix.S_REG with _ -> false
  in
  let plain = plain_rollout_path p in
  if regular plain then Some plain
  else
    let comp = compressed_rollout_path plain in
    if regular comp then Some comp else None

(* ---- subprocess helper (ococ sqlite_store CLI-child pattern) ----
   stdin/stdout/stderr go through temp files, never pipes: writing a
   multi-MB rollout to a pipe before draining stdout deadlocks once
   both pipe buffers fill (zstd/sqlite3 on real rollouts). Temp files
   are unlinked on every exit path; spawn failure is an Error, not an
   exception (missing zstd/sqlite3 must not crash a read path). *)
let run_capture_status argv stdin_data =
  let tmp_files = ref [] in
  let make_tmp () =
    let path, oc =
      Filename.open_temp_file ~mode:[ Open_binary ] "occx-run-" ".tmp"
    in
    tmp_files := path :: !tmp_files;
    (path, oc)
  in
  let read_tmp path =
    try
      let ic = open_in_bin path in
      let buf = Buffer.create 8192 in
      (try
         while true do
           Buffer.add_channel buf ic 8192
         done
       with End_of_file -> ());
      close_in ic;
      Buffer.contents buf
    with _ -> ""
  in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ()) !tmp_files)
    (fun () ->
      try
        let in_path, in_oc = make_tmp () in
        (match stdin_data with
         | Some data -> output_string in_oc data
         | None -> ());
        close_out in_oc;
        let out_path, out_oc = make_tmp () in
        close_out out_oc;
        let err_path, err_oc = make_tmp () in
        close_out err_oc;
        let in_fd = Unix.openfile in_path [ Unix.O_RDONLY ] 0 in
        let out_fd = Unix.openfile out_path [ Unix.O_WRONLY ] 0 in
        let err_fd = Unix.openfile err_path [ Unix.O_WRONLY ] 0 in
        let pid =
          Unix.create_process_env argv.(0) argv (Unix.environment ()) in_fd
            out_fd err_fd
        in
        Unix.close in_fd;
        Unix.close out_fd;
        Unix.close err_fd;
        let _, status = Unix.waitpid [] pid in
        let stdout = read_tmp out_path in
        match status with
        | Unix.WEXITED 0 -> (Ok stdout, stdout)
        | Unix.WEXITED n ->
            ( Error
                (Printf.sprintf "%s exited %d: %s" argv.(0) n
                   (String.trim (read_tmp err_path))),
              stdout )
        | Unix.WSIGNALED s ->
            ( Error
                (Printf.sprintf "%s terminated by signal %d" argv.(0) s),
              stdout )
        | Unix.WSTOPPED s ->
            ( Error
                (Printf.sprintf "%s stopped by signal %d" argv.(0) s),
              stdout )
      with
      | Unix.Unix_error (e, _, _) ->
          ( Error
              (Printf.sprintf "%s: %s" argv.(0) (Unix.error_message e)),
            "" )
      (* Temp-file creation under a read-only TMPDIR (read-only
         sandbox arm) raised Sys_error out of make_tmp and
         crashed the whole process with Fatal error; the
         documented contract is Error, never an exception. *)
      | Sys_error msg -> (Error (Printf.sprintf "%s: %s" argv.(0) msg), ""))

let run_capture argv stdin_data = fst (run_capture_status argv stdin_data)

let zstd_bin () =
  match Sys.getenv_opt "OCCX_ZSTD_PATH" with Some p -> p | None -> "zstd"

(* zstd frame read/write at upstream COMPRESSION_LEVEL=3.
   Frame semantics match compression.rs encode_zstd_to_writer:
   Encoder::new(level) + set_pledged_src_size(len) -- the frame header
   carries Frame_Content_Size (seekable_reader/read_diagnostics read
   it back), and no XXH64 content checksum (zstd default
   checksumFlag=0; the CLI defaults to --check, hence --no-check).
   --stream-size supplies the pledged size for stdin input. *)
let zstd_compress data =
  run_capture
    [|
      zstd_bin ();
      "-q";
      "-c";
      "--no-check";
      "--stream-size=" ^ string_of_int (String.length data);
      "-" ^ string_of_int compression_level;
    |]
    (Some data)

let zstd_decompress data =
  run_capture [| zstd_bin (); "-q"; "-d"; "-c" |] (Some data)

(* DiagnosticDecoder partial output: bytes decoded before the
   stream failure are delivered, then the error (read_diagnostics.rs
   counts them as decoded_bytes). *)
let zstd_decompress_partial data =
  let result, stdout =
    run_capture_status [| zstd_bin (); "-q"; "-d"; "-c" |] (Some data)
  in
  match result with Ok _ -> (stdout, None) | Error e -> (stdout, Some e)

let read_file_bytes path =
  let ic = open_in_bin path in
  let buf = Buffer.create 8192 in
  (try
     while true do
       Buffer.add_channel buf ic 8192
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file_bytes path data =
  let oc = open_out_bin path in
  output_string oc data;
  close_out oc

(* Rust io::Lines: split on \n, strip a trailing \r, keep empty
   lines, a final unterminated line still counts, and invalid UTF-8
   is an error (InvalidData "stream did not contain valid UTF-8"),
   never lossy. Returns lines or the io error wording. *)
let utf8_valid s =
  let valid_utf8 =
    let n = String.length s in
    let rec go i =
      if i >= n then true
      else
        let b = Char.code s.[i] in
        let len, min_cp =
          if b < 0x80 then (1, 0)
          else if b >= 0xC2 && b <= 0xDF then (2, 0x80)
          else if b >= 0xE0 && b <= 0xEF then (3, 0x800)
          else if b >= 0xF0 && b <= 0xF4 then (4, 0x10000)
          else (0, 0)
        in
        if len = 0 || i + len > n then false
        else begin
          let cp = ref (b land (0x7F lsr len)) in
          let ok = ref true in
          for k = 1 to len - 1 do
            let cb = Char.code s.[i + k] in
            if cb land 0xC0 <> 0x80 then ok := false;
            cp := (!cp lsl 6) lor (cb land 0x3F)
          done;
          !ok && !cp >= min_cp && !cp <= 0x10FFFF
          && not (!cp >= 0xD800 && !cp <= 0xDFFF)
          && go (i + len)
        end
    in
    go 0
  in
  valid_utf8

let split_lines_result s =
  if not (utf8_valid s) then Error "stream did not contain valid UTF-8"
  else if s = "" then Ok []
  else begin
    let parts = String.split_on_char '\n' s in
    let parts =
      match List.rev parts with
      | "" :: rest when s.[String.length s - 1] = '\n' -> List.rev rest
      | _ -> parts
    in
    Ok
      (List.map
         (fun l ->
           let n = String.length l in
           if n > 0 && l.[n - 1] = '\r' then String.sub l 0 (n - 1) else l)
         parts)
  end

let split_lines s =
  match split_lines_result s with Ok lines -> lines | Error _ -> []

(* read_rollout_lines / open_rollout_line_reader: transparent
   plain/zst. NotFound during a representation transition retries
   resolution MAX_NOT_FOUND_RETRIES times, 50ms apart, then one
   final attempt (compression.rs open_line_reader: 4 opens total).
   Only canonical rollouts (rollout_id_from_path) may switch
   representations under a byte bound; a custom attachment names
   exactly one file (reader::open_once). *)
let rollout_id_from_path path =
  match parse_rollout_file_name (Filename.basename path) with
  | None -> None
  | Some name ->
      (* rollout-<timestamp>-<uuid>.jsonl: id is the trailing UUID *)
      let stem = String.sub name 0 (String.length name - 6) in
      let n = String.length stem in
      if n >= 36 then Some (String.sub stem (n - 36) 36) else None

let read_decoded_rollout_bytes ?max_bytes path =
  let resolve () =
    match max_bytes with
    | Some _ when rollout_id_from_path path = None ->
        if file_exists path then Some path else None
    | _ -> existing_rollout_path path
  in
  let rec attempt retries_left =
    match resolve () with
    | Some p -> (
        try
          let data = read_file_bytes p in
          if is_compressed_path p then zstd_decompress data else Ok data
        with Sys_error msg -> Error msg)
    | None ->
        if retries_left > 0 then begin
          Unix.sleepf
            (float_of_int open_rollout_line_reader_retry_delay_ms /. 1000.0);
          attempt (retries_left - 1)
        end
        else Error ("rollout not found: " ^ path)
  in
  match attempt max_not_found_retries with
  | Error e -> Error e
  | Ok data -> (
      match max_bytes with
      | Some bound when String.length data > bound ->
          (* LimitedRead: every byte in budget is yielded first; the
             FileTooLarge error surfaces only when probing past it,
             even if the last record has no newline. The line reader
             therefore errors instead of returning a truncated tail. *)
          Error "decoded rollout exceeds the size limit"
      | _ -> Ok data)

let read_rollout_lines path =
  match read_decoded_rollout_bytes path with
  | Error e -> Error e
  | Ok data -> split_lines_result data

(* read_bounded_rollout_lines: bound is decoded BYTES including
   delimiters, not lines (blocking_reader.rs). *)
let read_bounded_rollout_lines path max_bytes =
  match read_decoded_rollout_bytes ~max_bytes path with
  | Error e -> Error e
  | Ok data -> split_lines_result data

(* Atomic replace via temp file in the same directory + rename, so a
   crash mid-compress/materialize never leaves a torn rollout at the
   canonical path (compression.rs persist_temp_file_noclobber shape).
   mtime is carried over: recency/cold-age decisions key off it, and
   compression must not make an old rollout look freshly updated. *)
let write_file_bytes_atomic path data =
  let dir = Filename.dirname path in
  R.mkdir_p dir;
  let tmp, oc =
    Filename.open_temp_file ~mode:[ Open_binary ] ~temp_dir:dir
      "rollout-write-" ".tmp"
  in
  (try
     output_string oc data;
     flush oc;
     close_out oc;
     Unix.rename tmp path
   with e ->
     (try close_out oc with _ -> ());
     (try Sys.remove tmp with _ -> ());
     raise e)

let preserve_mtime src dst =
  try
    let st = Unix.stat src in
    Unix.utimes dst st.Unix.st_atime st.Unix.st_mtime
  with _ -> ()

(* compression/access_metadata.rs copy (Unix): ownership first
   (chown can clear mode bits), then permissions, then mtime only
   (atime is not copied). Failure aborts publication; the source
   stays intact. macOS ACL replacement is not applicable on Linux. *)
let copy_access_metadata src dst =
  try
    let st = Unix.stat src in
    let dst_st = Unix.stat dst in
    if (dst_st.Unix.st_uid, dst_st.Unix.st_gid) <> (st.Unix.st_uid, st.Unix.st_gid)
    then Unix.chown dst st.Unix.st_uid st.Unix.st_gid;
    Unix.chmod dst st.Unix.st_perm;
    Unix.utimes dst (Unix.stat dst).Unix.st_atime st.Unix.st_mtime;
    Ok ()
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* persist_temp_file_noclobber: hard-link publish, AlreadyExists is
   success (another representation won), rename fallback. *)
let persist_noclobber tmp dest =
  try
    Unix.link tmp dest;
    (try Sys.remove tmp with _ -> ());
    Ok `Published
  with
  | Unix.Unix_error (Unix.EEXIST, _, _) ->
      (try Sys.remove tmp with _ -> ());
      Ok `Already_exists
  | Unix.Unix_error _ -> (
      try
        if file_exists dest then begin
          (try Sys.remove tmp with _ -> ());
          Ok `Already_exists
        end
        else begin
          Unix.rename tmp dest;
          Ok `Published
        end
      with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e))

let sync_file path =
  let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
  Fun.protect ~finally:(fun () -> Unix.close fd) (fun () -> Unix.fsync fd)

(* FileState (worker): len + mtime + permissions + ctime; ownership
   or ACL edits change ctime even when the rest is unchanged. *)
type rollout_file_state = {
  rfs_len : int;
  rfs_mtime : float;
  rfs_perm : int;
  rfs_ctime : float;
}

let rollout_file_state path =
  try
    let st = Unix.stat path in
    if st.Unix.st_kind <> Unix.S_REG then None
    else
      Some
        {
          rfs_len = st.Unix.st_size;
          rfs_mtime = st.Unix.st_mtime;
          rfs_perm = st.Unix.st_perm;
          rfs_ctime = st.Unix.st_ctime;
        }
  with _ -> None

let same_rollout_file_state path expected =
  match rollout_file_state path with
  | None -> false
  | Some st -> st = expected

let is_cold_rollout ~now mtime =
  now -. mtime >= float_of_int min_rollout_age_secs

(* compress one rollout file in place: encode, verify by decoding and
   byte-comparing (compression.rs verify_zstd), atomically persist
   .zst, then remove plain. Plain is removed only after the .zst is
   durable at its final name. *)
(* before_publish runs after encode/verify/metadata/sync, while
   the locked temp exists: the worker takes writer publication
   coordination there (compress_rollout_if_cold_blocking), so a
   busy/cancelled publication leaves the plain file intact and
   drops the temp. *)
type publish_decision = Publish_now | Publish_busy | Publish_cancelled

let compress_rollout_file_gen_inner ~before_publish path =
  let plain = plain_rollout_path path in
  let dest = compressed_rollout_path plain in
  if not (file_exists plain) then Error ("rollout not found: " ^ plain)
  else if file_exists dest then
    (* SkippedAlreadyCompressed: never clobber an existing .zst *)
    Ok (`Already_compressed, dest)
  else
    match rollout_file_state plain with
    | None -> Error ("rollout not found: " ^ plain)
    | Some before -> (
        let original = read_file_bytes plain in
        (* Our own read can bump ctime alone (relatime atime
           update / overlay metacopy); that is not a writer
           changing the rollout. Re-baseline on a ctime-only
           delta, keep detecting len/mtime/perm changes. *)
        let before = ref before in
        let unchanged () =
          if same_rollout_file_state plain !before then true
          else
          match rollout_file_state plain with
          | Some after
            when after.rfs_len = !before.rfs_len
                 && after.rfs_mtime = !before.rfs_mtime
                 && after.rfs_perm = !before.rfs_perm ->
              before := after;
              true
          | _ -> false
        in
        match zstd_compress original with
        | Error e -> Error e
        | Ok comp -> (
            match zstd_decompress comp with
            | Error e -> Error ("zstd verify failed: " ^ e)
            | Ok roundtrip when roundtrip <> original ->
                Error "zstd verify failed: decoded bytes differ from rollout"
            | Ok _ ->
                if not (unchanged ()) then
                  Error "rollout changed during compression"
                else begin
                  let dir = Filename.dirname dest in
                  R.mkdir_p dir;
                  let tmp, oc =
                    Filename.open_temp_file ~mode:[ Open_binary ]
                      ~temp_dir:dir locked_temp_prefix ".tmp"
                  in
                  output_string oc comp;
                  flush oc;
                  close_out oc;
                  match copy_access_metadata plain tmp with
                  | Error e ->
                      (try Sys.remove tmp with _ -> ());
                      Error e
                  | Ok () -> (
                      sync_file tmp;
                      (match before_publish tmp with
                       | Publish_busy ->
                           (try Sys.remove tmp with _ -> ());
                           Ok (`Skipped_busy, dest)
                       | Publish_cancelled ->
                           (* interrupted pass: the locked temp is
                              left for the next pass's stale-temp
                              cleanup, plain stays authoritative *)
                           Ok (`Cancelled, dest)
                       | Publish_now -> (
                           match persist_noclobber tmp dest with
                           | Error e -> Error e
                           | Ok `Already_exists ->
                               Ok (`Already_compressed, dest)
                           | Ok `Published ->
                               if not (unchanged ()) then begin
                                 (try Sys.remove dest with _ -> ());
                                 Error
                                   "rollout changed during compression"
                               end
                               else begin
                                 Sys.remove plain;
                                 Ok (`Compressed, dest)
                               end)))
                end))

(* create_temp / encode IO failures are a failed outcome, not
   an exception escaping the worker pass *)
let compress_rollout_file_gen ~before_publish path =
  try compress_rollout_file_gen_inner ~before_publish path
  with
  | Sys_error message -> Error message
  | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let compress_rollout_file path =
  match
    compress_rollout_file_gen ~before_publish:(fun _ -> Publish_now) path
  with
  | Ok (_, dest) -> Ok dest
  | Error e -> Error e

(* materialize_rollout_for_append: compressed -> plain before append.
   A corrupt .zst is an explicit Error and the .zst is left in place;
   never silently start an empty plain file over it. *)
let materialize_rollout_for_append_inner path =
  let plain = plain_rollout_path path in
  if file_exists plain then Ok plain
  else
    let comp = compressed_rollout_path plain in
    if not (file_exists comp) then Ok plain
    else
      match zstd_decompress (read_file_bytes comp) with
      | Error e -> Error e
      | Ok data -> (
          let dir = Filename.dirname plain in
          R.mkdir_p dir;
          (* temp prefix .rollout-materialize-, mode 0600 until the
             source access metadata is copied over *)
          let tmp, oc =
            Filename.open_temp_file ~mode:[ Open_binary ] ~temp_dir:dir
              ".rollout-materialize-" ".tmp"
          in
          Unix.chmod tmp 0o600;
          output_string oc data;
          flush oc;
          close_out oc;
          match copy_access_metadata comp tmp with
          | Error e ->
              (try Sys.remove tmp with _ -> ());
              Error e
          | Ok () -> (
              sync_file tmp;
              match persist_noclobber tmp plain with
              | Error e -> Error e
              | Ok _ ->
                  (try Sys.remove comp with Sys_error _ -> ());
                  Ok plain))

let materialize_rollout_for_append path =
  try materialize_rollout_for_append_inner path
  with
  | Sys_error message -> Error message
  | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* Append one item to a possibly-compressed rollout: materialize
   first (upstream recorder never appends into a .zst frame), then
   the ordinal-aware plain append. *)
let append_rollout_item path item =
  match materialize_rollout_for_append path with
  | Error e -> Error e
  | Ok plain -> R.append_rollout_item_to_path plain item

let rollout_age_secs path =
  try Unix.time () -. (Unix.stat path).Unix.st_mtime with _ -> 0.

let eligible_for_compression path =
  (not (is_compressed_path path))
  && rollout_age_secs path >= float_of_int min_rollout_age_secs

(* seekable_reader.rs: offsets address original JSONL bytes.
   read_rollout_prefix returns None for nonregular files; plain wins
   over .zst sibling for canonical rollout paths (RolloutReader::open
   retries NotFound 4 attempts, 50ms apart). *)
let is_regular_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false

let read_rollout_bytes path =
  match existing_rollout_path path with
  | None -> Error ("rollout not found: " ^ path)
  | Some p ->
      if not (is_regular_file p) then Ok None
      else
        let data = read_file_bytes p in
        if is_compressed_path p then
          match zstd_decompress data with
          | Ok plain -> Ok (Some plain)
          | Error e -> Error e
        else Ok (Some data)

let read_rollout_prefix path max_bytes =
  match read_rollout_bytes path with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some s) -> Ok (Some (String.sub s 0 (min max_bytes (String.length s))))

let rollout_contains_prefix path prefix =
  match read_rollout_prefix path (String.length prefix) with
  | Ok (Some p) -> p = prefix
  | _ -> false

(* open_rollout_seekable_reader: decoded snapshot + cancellation.
   Cancellation is an error, never EOF ("rollout read cancelled"). *)
type seekable_reader = {
  sr_bytes : string;
  mutable sr_pos : int;
  sr_is_cancelled : unit -> bool;
}

let rollout_read_cancelled_msg = "rollout read cancelled"

let open_rollout_seekable_reader path is_cancelled =
  if is_cancelled () then Error rollout_read_cancelled_msg
  else
    match read_rollout_bytes path with
    | Error e -> Error e
    | Ok None -> Error ("rollout not found: " ^ path)
    | Ok (Some bytes) ->
        if is_cancelled () then Error rollout_read_cancelled_msg
        else Ok { sr_bytes = bytes; sr_pos = 0; sr_is_cancelled = is_cancelled }

(* CancellableReader::read: at most 64KiB per call, checked both sides *)
let seekable_reader_read reader max_bytes =
  if reader.sr_is_cancelled () then Error rollout_read_cancelled_msg
  else
    let limit = min max_bytes (64 * 1024) in
    let available = String.length reader.sr_bytes - reader.sr_pos in
    let n = max 0 (min limit available) in
    let chunk = String.sub reader.sr_bytes reader.sr_pos n in
    reader.sr_pos <- reader.sr_pos + n;
    if reader.sr_is_cancelled () then Error rollout_read_cancelled_msg
    else Ok chunk

let seekable_reader_seek reader pos =
  if reader.sr_is_cancelled () then Error rollout_read_cancelled_msg
  else begin
    reader.sr_pos <- max 0 (min pos (String.length reader.sr_bytes));
    Ok reader.sr_pos
  end

(* reverse_jsonl_scanner.rs: scan from end, newest first *)
type scan_outcome = Scan_found of string | Scan_exhausted | Scan_error of string

let reverse_scan path pred =
  match read_rollout_lines path with
  | Error e -> Scan_error e
  | Ok lines -> (
      match List.find_opt pred (List.rev lines) with
      | Some l -> Scan_found l
      | None -> Scan_exhausted)

(* ---- session_index.rs locking protocol ----
   Lock file kept in place; flock with deadline; timeout wording verbatim. *)
let session_index_lock_timeout_msg =
  "timed out waiting for the session index lock; another Codex process may be suspended on this or another host"

let with_file_lock lock_path timeout_secs f =
  R.mkdir_p (Filename.dirname lock_path);
  let fd = Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644 in
  let deadline = Unix.gettimeofday () +. timeout_secs in
  let rec acquire () =
    try Unix.lockf fd Unix.F_TLOCK 0
    with Unix.Unix_error (Unix.EAGAIN, _, _)
       | Unix.Unix_error (Unix.EACCES, _, _) ->
      if Unix.gettimeofday () >= deadline then
        raise (Failure session_index_lock_timeout_msg)
      else begin
        Unix.sleepf 0.05;
        acquire ()
      end
  in
  acquire ();
  Fun.protect
    ~finally:(fun () ->
      (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
      Unix.close fd)
    f

(* upstream deadline is 30s (round 18: was 10s); the lock file is
   kept in place, never replaced, so another process cannot lock a
   fresh file while an update holds the old file's lock. The
   blocking worker owns the lock: cancelling the awaiting caller
   does not release it (modelled delta: synchronous body). *)
let session_index_lock_timeout_secs = 30.0

let with_session_index_lock codex_home f =
  with_file_lock
    (Filename.concat codex_home R.session_index_lock_file)
    session_index_lock_timeout_secs f

(* append_session_index_entry / append_thread_name under lock.
   Upstream creates neither codex_home nor parents: the lock-file
   open fails first when the home is missing. *)
let append_session_index_entry_locked codex_home entry =
  with_session_index_lock codex_home (fun () ->
      let path = R.session_index_path codex_home in
      let oc =
        open_out_gen [ Open_append; Open_creat; Open_binary ] 0o644 path
      in
      output_string oc (J.to_string (R.session_index_entry_to_json entry));
      output_char oc '\n';
      flush oc;
      close_out oc)

let append_thread_name_locked codex_home thread_id name =
  append_session_index_entry_locked codex_home
    {
      R.id = thread_id;
      thread_name = name;
      updated_at = R.format_rfc3339 (Unix.gettimeofday ());
    }

(* Queued index update (round 18 modelled delta for the async
   spawn_blocking queue): an update cancelled while still queued
   never runs and never takes the lock, so the next write is
   preserved exactly; a running update is not cancellable here
   because the blocking worker owns it to completion. *)
let run_queued_session_index_update ~cancelled codex_home update =
  if cancelled then ()
  else with_session_index_lock codex_home update

(* SessionIndexEntry serde shape: all three fields required with
   string types (id a UUID); unknown fields ignored. A line that
   merely carries a matching "id" is malformed and is preserved
   by removal / skipped by scans, never treated as an entry. *)
let session_index_entry_of_line line =
  match J.of_string_result (String.trim line) with
  | Ok j -> (
      match R.session_index_entry_of_json j with
      | Ok entry
        when String.length entry.R.id = 36
             && entry.R.id.[8] = '-' && entry.R.id.[13] = '-'
             && entry.R.id.[18] = '-' && entry.R.id.[23] = '-' ->
          Some entry
      | _ -> None)
  | Error _ -> None

(* ReverseJsonlScanner over the index: newest first, blank and
   rejected records skipped, a valid unterminated EOF record is
   still delivered (round 18). *)
let session_index_entries_reversed path =
  if not (file_exists path) then []
  else
    split_lines (read_file_bytes path)
    |> List.rev
    |> List.filter_map session_index_entry_of_line

let scan_index_from_end path predicate =
  List.find_opt predicate (session_index_entries_reversed path)

let scan_index_from_end_by_id path thread_id =
  scan_index_from_end path (fun entry -> entry.R.id = thread_id)

(* stream_thread_ids_from_end_by_name: the first row seen for an
   id is its latest name; older rows for that id are ignored, so
   a historical name cannot shadow the current one after rename. *)
let stream_thread_ids_from_end_by_name path name =
  let seen = ref [] in
  List.filter_map
    (fun entry ->
      if List.mem entry.R.id !seen then None
      else begin
        seen := entry.R.id :: !seen;
        if entry.R.thread_name = name then Some entry.R.id else None
      end)
    (session_index_entries_reversed path)

(* remove_thread_name_entries: absent index (or absent home) is
   Ok without creating anything; otherwise rewrite under lock
   only when a row actually matches, preserving every other line
   verbatim (malformed lines included), via a same-directory
   temp file persisted over the index with its permissions. *)
let remove_thread_name_entries codex_home thread_id =
  let path = R.session_index_path codex_home in
  if not (file_exists path) then ()
  else
    with_session_index_lock codex_home (fun () ->
        if file_exists path then begin
          let contents = read_file_bytes path in
          let removed = ref false in
          let remaining = Buffer.create (String.length contents) in
          List.iter
            (fun line ->
              match session_index_entry_of_line line with
              | Some entry when entry.R.id = thread_id -> removed := true
              | _ ->
                  Buffer.add_string remaining line;
                  Buffer.add_char remaining '\n')
            (split_lines contents);
          if !removed then begin
            let perm = (Unix.stat path).Unix.st_perm in
            let dir = Filename.dirname path in
            let tmp, oc =
              Filename.open_temp_file ~mode:[ Open_binary ] ~temp_dir:dir
                "session-index-" ".tmp"
            in
            (try
               Unix.chmod tmp perm;
               output_string oc (Buffer.contents remaining);
               flush oc;
               close_out oc;
               Unix.rename tmp path
             with e ->
               (try close_out oc with _ -> ());
               (try Sys.remove tmp with _ -> ());
               raise e)
          end
        end)

(* find_thread_name_entries_by_ids: reverse scan, the first
   nonempty (trimmed) name per id is its latest usable name;
   blank latest rows do not hide an older usable name. Empty id
   set / absent index is the empty map. *)
let find_thread_name_entries_by_ids codex_home ids =
  if ids = [] then []
  else
    let remaining = ref ids in
    let found = ref [] in
    List.iter
      (fun entry ->
        if !remaining <> [] then begin
          let name = String.trim entry.R.thread_name in
          if name <> "" && List.mem entry.R.id !remaining then begin
            remaining :=
              List.filter (fun id -> id <> entry.R.id) !remaining;
            found := (entry.R.id, entry) :: !found
          end
        end)
      (session_index_entries_reversed (R.session_index_path codex_home));
    List.rev !found

(* find_thread_names_by_ids: latest usable name, trimmed. *)
let find_thread_names_by_ids codex_home ids =
  List.map
    (fun (id, entry) -> (id, String.trim entry.R.thread_name))
    (find_thread_name_entries_by_ids codex_home ids)

(* ---- list.rs / list_files.rs ---- *)
let max_scan_files = 10000
let head_record_limit = 10
let user_event_scan_limit = 200

type thread_sort_key = Sort_created_at | Sort_updated_at | Sort_recency_at
type sort_direction = Dir_asc | Dir_desc

let rec collect_rollout_files dir acc =
  if List.length acc >= max_scan_files then acc
  else
    match Sys.readdir dir with
    | exception _ -> acc
    | entries ->
        Array.fold_left
          (fun acc name ->
            let p = Filename.concat dir name in
            if Sys.is_directory p then collect_rollout_files p acc
            else if
              Filename.check_suffix name ".jsonl"
              || Filename.check_suffix name ".jsonl.zst"
            then p :: acc
            else acc)
          acc entries

let list_rollout_files codex_home ~archived =
  let root =
    Filename.concat codex_home
      (if archived then R.archived_sessions_subdir else R.sessions_subdir)
  in
  List.sort compare (collect_rollout_files root [])

(* find_thread_path_by_id_str: filename contains thread id *)
let find_thread_path_by_id_str codex_home id =
  let matches archived =
    List.find_opt
      (fun p ->
        let base = Filename.basename (plain_rollout_path p) in
        let rec contains i =
          i + String.length id <= String.length base
          && (String.sub base i (String.length id) = id || contains (i + 1))
        in
        contains 0)
      (list_rollout_files codex_home ~archived)
  in
  match matches false with Some _ as v -> v | None -> matches true

let find_archived_thread_path_by_id_str codex_home id =
  List.find_opt
    (fun p -> Filename.basename p |> fun b -> String.length b >= String.length id)
    (list_rollout_files codex_home ~archived:true)
  |> Option.map (fun _ -> id)
  |> ignore;
  find_thread_path_by_id_str codex_home id

(* session_index.rs find_thread_meta_candidates_by_name_str /
   find_thread_meta_by_name_str (round 18, executable): stream
   matching ids newest-first (latest name per id only), resolve
   each to a readable rollout, drop attached threads, apply the
   source/provider filters BEFORE ranking (empty filter disables
   it; provider filtering only rejects explicit mismatches), then
   rank by modification time descending. A newer unsaved or
   partial entry therefore never shadows an older persisted
   rollout with the same name. Allowed sources are the wire
   source strings (SessionSource serde names). *)
type io_error = { io_kind : string; io_message : string }

let io_error kind message = Error { io_kind = kind; io_message = message }

(* list.rs read_session_meta_line / session_meta_from_head_line:
   lines are consumed one at a time (an invalid-UTF8 tail past the
   header is never read); blank/malformed lines and non-record
   events before the header are skipped, a response item,
   inter-agent communication or image reference before the header
   is a hard error, an unknown history_mode on a session_meta
   line is a hard error, and no selected record at all is the
   "is empty" error. *)
let session_meta_from_head_line path line =
  match J.of_string_result (String.trim line) with
  | Error _ -> Ok None
  | Ok value -> (
      match R.reject_unknown_history_mode value with
      | Error e -> io_error "other" e
      | Ok () -> (
          match R.decode_rollout_line value with
          | Error _ -> Ok None
          | Ok { R.item = R.Item_session_meta meta_line; _ } ->
              Ok (Some meta_line)
          | Ok { R.item; _ } ->
              let before_header () =
                io_error "other"
                  (Printf.sprintf
                     "rollout at %s does not start with session metadata"
                     path)
              in
              (match item with
               | R.Item_response_item _
               | R.Item_inter_agent_communication _ ->
                   before_header ()
               | _ ->
                   (* decode_rollout_line discards untrusted
                      in-payload references; only envelope
                      [images] entries restore typed references
                      (image_envelope.rs decode), so a reference
                      before the header exists exactly when a
                      valid envelope entry points at a string
                      slot in the record. *)
                   let valid_digest d =
                     String.length d = 64
                     && String.for_all
                          (fun c ->
                            (c >= '0' && c <= '9')
                            || (c >= 'a' && c <= 'f'))
                          d
                   in
                   let resolve pointer =
                     match String.split_on_char '/' pointer with
                     | "" :: segments ->
                         List.fold_left
                           (fun acc segment ->
                             match acc with
                             | Some (J.Object fields) ->
                                 List.assoc_opt segment fields
                             | Some (J.Array xs) -> (
                                 match int_of_string_opt segment with
                                 | Some i
                                   when i >= 0 && i < List.length xs ->
                                     Some (List.nth xs i)
                                 | _ -> None)
                             | _ -> None)
                           (Some value) segments
                     | _ -> None
                   in
                   let has_reference =
                     match J.find "images" value with
                     | Some (J.Array entries) ->
                         List.exists
                           (fun entry ->
                             match
                               ( J.opt_string entry "pointer",
                                 J.opt_string entry "digest",
                                 J.opt_string entry "prefix" )
                             with
                             | Some pointer, Some digest, Some _ ->
                                 valid_digest digest
                                 && (match resolve pointer with
                                     | Some (J.String _) -> true
                                     | _ -> false)
                             | _ -> false)
                           entries
                     | _ -> false
                   in
                   if has_reference then before_header ()
                   else Ok None)))

let read_session_meta_line_result path =
  match read_decoded_rollout_bytes path with
  | Error e -> io_error "other" e
  | Ok data ->
      let raw_lines = String.split_on_char '\n' data in
      let raw_lines =
        match List.rev raw_lines with
        | "" :: rest when data <> "" && data.[String.length data - 1] = '\n' ->
            List.rev rest
        | _ -> raw_lines
      in
      let rec go = function
        | [] ->
            io_error "other"
              (Printf.sprintf "rollout at %s is empty" path)
        | raw :: rest ->
            let line =
              let n = String.length raw in
              if n > 0 && raw.[n - 1] = '\r' then String.sub raw 0 (n - 1)
              else raw
            in
            if not (utf8_valid line) then
              io_error "invalid_data" "stream did not contain valid UTF-8"
            else
              (match session_meta_from_head_line path line with
               | Ok (Some meta_line) -> Ok meta_line
               | Ok None -> go rest
               | Error e -> Error e)
      in
      go raw_lines

let read_session_meta_line path =
  match read_session_meta_line_result path with
  | Ok meta_line -> Some meta_line
  | Error _ -> None

let find_thread_meta_candidates_by_name_str codex_home name
    allowed_sources allowed_model_providers =
  if String.trim name = "" then []
  else
    let index_path = R.session_index_path codex_home in
    if not (file_exists index_path) then []
    else
      let candidates =
        List.filter_map
          (fun thread_id ->
            match find_thread_path_by_id_str codex_home thread_id with
            | None -> None
            | Some path -> (
                match read_session_meta_line path with
                | None -> None
                | Some meta_line ->
                    let meta = meta_line.Codex_protocol_types.meta in
                    if meta.Codex_protocol_types.attached_thread then None
                    else if
                      allowed_sources <> []
                      && not
                           (List.mem
                              (Codex_protocol_types
                               .session_source_to_string meta.source)
                              allowed_sources)
                    then None
                    else if
                      match meta.model_provider with
                      | Some provider ->
                          allowed_model_providers <> []
                          && not (List.mem provider allowed_model_providers)
                      | None -> false
                    then None
                    else
                      let modified =
                        try (Unix.stat path).Unix.st_mtime with _ -> 0.0
                      in
                      Some (modified, path, meta_line)))
          (stream_thread_ids_from_end_by_name index_path name)
      in
      candidates
      |> List.stable_sort (fun (a, _, _) (b, _, _) -> compare b a)
      |> List.map (fun (_, path, meta_line) -> (path, meta_line))

let find_thread_meta_by_name_str codex_home name =
  match find_thread_meta_candidates_by_name_str codex_home name [] [] with
  | first :: _ -> Some first
  | [] -> None

(* metadata.rs: summary from head lines *)
type thread_summary = {
  thread_id : string option;
  cwd : string option;
  first_user_message : string option;
  item_count : int;
}

let extract_metadata_from_rollout path =
  match read_rollout_lines path with
  | Error e -> Error e
  | Ok lines ->
      let items =
        List.filter_map
          (fun l ->
            match R.parse_rollout_line l with Ok rl -> Some rl.item | Error _ -> None)
          lines
      in
      let meta = R.session_meta_of_items items in
      let first_user =
        List.find_map
          (function
            | R.Item_event_msg { event; _ } ->
                let j = Codex_protocol_types.event_msg_to_json event in
                if J.opt_string j "type" = Some "user_message" then
                  J.opt_string j "message"
                else None
            | _ -> None)
          items
      in
      Ok
        {
          thread_id =
            Option.map
              (fun (m : Codex_protocol_types.session_meta_line) -> m.meta.id)
              meta;
          cwd =
            Option.map
              (fun (m : Codex_protocol_types.session_meta_line) -> m.meta.cwd)
              meta;
          first_user_message = first_user;
          item_count = List.length items;
        }

(* search.rs + snippet_matcher.rs *)
type search_match = { path : string; line_no : int; snippet : string }

let search_rollout_matches codex_home query =
  let q = String.lowercase_ascii query in
  let contains_ci hay =
    let h = String.lowercase_ascii hay in
    let rec go i =
      i + String.length q <= String.length h
      && (String.sub h i (String.length q) = q || go (i + 1))
    in
    q = "" || go 0
  in
  list_rollout_files codex_home ~archived:false
  |> List.concat_map (fun path ->
         match read_rollout_lines path with
         | Error _ -> []
         | Ok lines ->
             lines
             |> List.mapi (fun i l -> (i + 1, l))
             |> List.filter (fun (_, l) -> contains_ci l)
             |> List.map (fun (line_no, l) ->
                    {
                      path;
                      line_no;
                      snippet =
                        String.sub l 0 (min 200 (String.length l));
                    }))

(* rollout_reference_index.rs: thread_id -> path index *)
let build_reference_index codex_home =
  list_rollout_files codex_home ~archived:false
  |> List.filter_map (fun p ->
         match R.parse_rollout_file_name (Filename.basename (plain_rollout_path p)) with
         | Some f -> Some (f.thread_id, p)
         | None -> None)

(* ---- policy.rs ---- *)
let persisted_mcp_result_max_bytes = 64 * 1024
let persisted_mcp_arguments_max_bytes = 256 * 1024
let persisted_mcp_error_max_bytes = 64 * 1024
let persisted_command_output_max_bytes = 64 * 1024
let persisted_mcp_error_truncation_marker =
  "\n... MCP error truncated for persistence ...\n"
let persisted_command_output_truncation_marker =
  "\n... command output truncated for persistence ...\n"

(* should_persist_response_item by wire type (policy.rs match verbatim) *)
let should_persist_response_item_type = function
  | "additional_tools" | "message" | "agent_message" | "reasoning"
  | "local_shell_call" | "function_call" | "tool_search_call"
  | "function_call_output" | "tool_search_output" | "custom_tool_call"
  | "custom_tool_call_output" | "web_search_call" | "image_generation_call"
  | "configuration_update" | "compaction" | "context_compaction" ->
      true
  | _ -> false (* compaction_trigger / other *)

(* policy.rs persisted_event_msg decision table, by wire type *)
let should_persist_event_msg ~paginated event =
  let j = Codex_protocol_types.event_msg_to_json event in
  match Option.value (J.opt_string j "type") ~default:"" with
  | "raw_response_completed" ->
      (match J.find "guardian" j with
       | Some J.Null | None -> false
       | Some _ -> true)
  | "item_completed" ->
      if paginated then true
      else
        (* legacy keeps only items with no lossless raw/legacy
           equivalent *)
        let item =
          Option.value (J.find "item" j) ~default:(J.Object [])
        in
        (match J.opt_string item "type" with
         | Some ("FunctionCallOutput" | "Plan") -> true
         | Some "Extension" ->
             (match J.find "item" item with
              | Some inner -> J.opt_string inner "type" = Some "Sleep"
              | None -> false)
         | Some "ImageView" -> J.opt_string item "environment_id" <> None
         | Some "SubAgentActivity" ->
             J.opt_string item "kind" = Some "completed"
         | _ -> false)
  | "token_count" | "thread_goal_updated" | "thread_rolled_back"
  | "turn_aborted" | "task_started" | "task_complete"
  | "thread_settings_applied" ->
      true
  | "mcp_tool_call_end" | "user_message" | "agent_message"
  | "agent_reasoning" | "agent_reasoning_raw_content"
  | "entered_review_mode" | "exited_review_mode" | "patch_apply_end"
  | "context_compacted" | "web_search_end" | "image_generation_end" ->
      not paginated
  | "sub_agent_activity" ->
      (not paginated) && J.opt_string j "kind" <> Some "completed"
  | _ -> false (* transient, non-durable events *)

let should_persist_rollout_item ~paginated = function
  | R.Item_response_item { item; _ } ->
      let j = Codex_models.response_item_to_json item in
      should_persist_response_item_type
        (Option.value (J.opt_string j "type") ~default:"")
  | R.Item_event_msg { event; _ } ->
      should_persist_event_msg ~paginated event
  | R.Item_realtime_item _ -> paginated
  | R.Item_unknown _ -> false
  | _ -> true

let truncate_middle_with_marker s max_bytes marker =
  if String.length s <= max_bytes then s
  else
    let keep = max 0 (max_bytes - String.length marker) in
    let head = keep / 2 and tail = keep - (keep / 2) in
    String.sub s 0 head ^ marker
    ^ String.sub s (String.length s - tail) tail

(* ---- images.rs / image_envelope.rs ---- *)
let image_reference_prefix = "@codex-rollout-image:"
let image_write_batch_bytes = 16 * 1024 * 1024
let max_record_image_bytes = 64 * 1024 * 1024
let unavailable_image_text = "[image unavailable]"

let is_rollout_image_reference s =
  String.length s > String.length image_reference_prefix
  && String.sub s 0 (String.length image_reference_prefix)
     = image_reference_prefix

let parse_image_reference s =
  if is_rollout_image_reference s then
    J.of_string_result
      (String.sub s (String.length image_reference_prefix)
         (String.length s - String.length image_reference_prefix))
  else Error "not a rollout image reference"

(* ---- maintenance.rs / writer_lock.rs ---- *)
(* maintenance.rs: <codex_home>/.tmp/rollout-maintenance.lock,
   nonblocking exclusive file lock (flock semantics upstream:
   separate opens conflict even within one process, a duplicated
   handle shares the guard's lock, and dropping the guard unlocks
   explicitly even if a duplicate survives). POSIX lockf alone
   gives none of the in-process behaviour, so held paths are
   registered in-process (round 12 pin); lockf still excludes
   other processes. *)
let rollout_maintenance_lock_file = "rollout-maintenance.lock"

let held_maintenance_locks : (string * Unix.file_descr) list ref = ref []

let try_acquire_rollout_maintenance_lock codex_home =
  let directory = Filename.concat codex_home ".tmp" in
  let lock_path = Filename.concat directory rollout_maintenance_lock_file in
  R.mkdir_p directory;
  if List.mem_assoc lock_path !held_maintenance_locks then None
  else begin
    let fd = Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644 in
    try
      Unix.lockf fd Unix.F_TLOCK 0;
      held_maintenance_locks :=
        (lock_path, fd) :: !held_maintenance_locks;
      Some fd
    with Unix.Unix_error _ ->
      Unix.close fd;
      None
  end

let release_lock fd =
  held_maintenance_locks :=
    List.filter (fun (_, held) -> held <> fd) !held_maintenance_locks;
  (try Unix.lockf fd Unix.F_ULOCK 0 with _ -> ());
  Unix.close fd

(* writer lock: one writer per rollout path (sidecar .lock) *)
let writer_lock_path rollout_path = plain_rollout_path rollout_path ^ ".lock"

(* config.rs RolloutConfig view *)
type rollout_config = {
  codex_home : string;
  sqlite_home : string option;
  ephemeral : bool;
}

(* model_context.rs: last turn_context in file *)
let parse_model_context path =
  match read_rollout_lines path with
  | Error e -> Error e
  | Ok lines ->
      Ok
        (List.fold_left
           (fun acc l ->
             match R.parse_rollout_line l with
             | Ok { item = R.Item_turn_context t; _ } -> Some t
             | _ -> acc)
           None lines)

(* ordinal.rs re-export surface *)
let ordinal_state_for_rollout = R.ordinal_state_for_rollout

(* ---- Depth: compression worker scheduling + metrics
   (compression.rs worker/metrics, compression/{error_metrics,
   read_metrics,read_diagnostics,access_metadata,path_metadata}.rs,
   persistence_metrics.rs, sqlite_metrics.rs).
   Synchronous transcription of the async worker: same lock/marker/
   eligibility/stats/outcome semantics; jobs run in batches of
   MAX_CONCURRENT_COMPRESSION_JOBS=2 (sequential within batch here).
   Metrics are recorded as data (name, tags, value) for the otel
   sink the integrator wires; no network. ---- *)
type metric_record = {
  metric_name : string;
  metric_tags : (string * string) list;
  metric_value : int64;
}

let metric_file_counter = "codex.rollout_compression.file"
let metric_run_counter = "codex.rollout_compression.run"
let metric_run_duration = "codex.rollout_compression.run.duration_ms"
let metric_materialize_counter = "codex.rollout_compression.materialize"
let metric_temp_cleanup_counter = "codex.rollout_compression.temp_cleanup"
let metric_scan_counter = "codex.rollout_compression.scan"
let temp_suffix = ".tmp"
let temp_file_stale_after_secs = run_marker_stale_after_secs
let max_metadata_warnings_per_run = 5

type compression_outcome =
  | Outcome_compressed
  | Outcome_skipped_not_cold
  | Outcome_skipped_busy
  | Outcome_skipped_changed
  | Outcome_skipped_already_compressed
  | Outcome_failed

let compression_outcome_tag = function
  | Outcome_compressed -> "compressed"
  | Outcome_skipped_not_cold -> "skipped_not_cold"
  | Outcome_skipped_busy -> "skipped_busy"
  | Outcome_skipped_changed -> "skipped_changed"
  | Outcome_skipped_already_compressed -> "skipped_already_compressed"
  | Outcome_failed -> "failed"

type compression_stats = {
  mutable scanned : int;
  mutable compressed : int;
  mutable skipped : int;
  mutable failed : int;
  mutable scan_errors : bool;
  mutable metadata_read_failures : int;
  mutable cleanup_errors : bool;
  mutable time_budget_exhausted : bool;
  mutable metrics : metric_record list;
}

let compression_stats_empty () =
  { scanned = 0; compressed = 0; skipped = 0; failed = 0;
    scan_errors = false; metadata_read_failures = 0;
    cleanup_errors = false; time_budget_exhausted = false; metrics = [] }

let record_metric stats name tags value =
  stats.metrics <-
    { metric_name = name; metric_tags = tags; metric_value = value }
    :: stats.metrics

let io_error_kind_tag = function
  | Unix.ENOENT -> "not_found"
  | Unix.EACCES | Unix.EPERM -> "permission_denied"
  | Unix.EEXIST -> "already_exists"
  | Unix.EINVAL -> "invalid_input"
  | Unix.ETIMEDOUT -> "timed_out"
  | Unix.EINTR -> "interrupted"
  | Unix.ENOSPC -> "storage_full"
  | Unix.EROFS -> "read_only_filesystem"
  | Unix.ENOTDIR -> "not_a_directory"
  | Unix.EISDIR -> "is_a_directory"
  | _ -> "other"

let record_failure_metric stats ~name ~outcome_key ~stage ~error_kind ~trigger =
  record_metric stats name
    ([ (outcome_key, "failed"); ("stage", stage);
       ("error_kind", error_kind) ]
     @ (match trigger with
        | Some t -> [ ("trigger", compression_trigger_tag t) ]
        | None -> []))
    1L

let stats_scanned_file stats trigger =
  stats.scanned <- stats.scanned + 1;
  record_metric stats metric_file_counter
    [ ("outcome", "scanned"); ("trigger", compression_trigger_tag trigger) ]
    1L

let stats_measured_file stats trigger ~duration_ms ~outcome ~source_bytes
    ~compressed_bytes =
  (match outcome with
   | Outcome_compressed -> stats.compressed <- stats.compressed + 1
   | Outcome_failed -> stats.failed <- stats.failed + 1
   | _ -> stats.skipped <- stats.skipped + 1);
  let tag = compression_outcome_tag outcome in
  let tags = [ ("outcome", tag); ("trigger", compression_trigger_tag trigger) ] in
  record_metric stats metric_file_counter tags 1L;
  record_metric stats "codex.rollout_compression.file.duration_ms" tags
    (Int64.of_int duration_ms);
  (match source_bytes with
   | Some bytes ->
       record_metric stats "codex.rollout_compression.file.source_bytes" tags
         (Int64.of_int bytes)
   | None -> ());
  (match compressed_bytes with
   | Some bytes ->
       record_metric stats "codex.rollout_compression.file.compressed_bytes"
         tags (Int64.of_int bytes);
       (match source_bytes with
        | Some source when source > 0 ->
            record_metric stats
              "codex.rollout_compression.file.compression_ratio" tags
              (Int64.of_int (bytes * 10_000 / source))
        | _ -> ())
   | None -> ())

let file_mtime path =
  try Some (Unix.stat path).Unix.st_mtime with Unix.Unix_error _ -> None

let file_size path =
  try Some (Unix.stat path).Unix.st_size with Unix.Unix_error _ -> None

(* cleanup_stale_temps: locked-prefix temps older than 6h under
   sessions/archived_sessions trees *)
let cleanup_stale_temps codex_home trigger stats =
  let now = Unix.time () in
  let rec walk dir =
    match Sys.readdir dir with
    | exception Sys_error _ -> ()
    | entries ->
        Array.iter
          (fun name ->
            let path = Filename.concat dir name in
            if Sys.is_directory path then walk path
            else if Filename.check_suffix name temp_suffix then
              (* worker cleanup_stale_temps_in_root: a locked-prefix
                 temp is stale at any age (only jobs holding the
                 maintenance lock through publication use it, and
                 cleanup runs under that lock); any other *.tmp is
                 stale only after TEMP_FILE_STALE_AFTER (6h), so a
                 live materialization temp survives. *)
              let locked =
                String.length name >= String.length locked_temp_prefix
                && String.sub name 0 (String.length locked_temp_prefix)
                   = locked_temp_prefix
              in
              match file_mtime path with
              | Some mtime
                when locked
                     || now -. mtime
                        >= float_of_int temp_file_stale_after_secs ->
                  (match Sys.remove path with
                   | () ->
                       record_metric stats metric_temp_cleanup_counter
                         [ ("outcome", "removed");
                           ("trigger", compression_trigger_tag trigger) ]
                         1L
                   | exception Sys_error _ ->
                       stats.cleanup_errors <- true;
                       record_failure_metric stats
                         ~name:metric_temp_cleanup_counter
                         ~outcome_key:"outcome" ~stage:"remove_temp"
                         ~error_kind:"other" ~trigger:(Some trigger))
              | _ -> ())
          entries
  in
  List.iter
    (fun sub ->
      let root = Filename.concat codex_home sub in
      if file_exists root then walk root)
    [ R.archived_sessions_subdir; R.sessions_subdir ];
  stats.cleanup_errors

let collect_rollout_candidates root =
  let rec walk dir acc =
    match Sys.readdir dir with
    | exception Sys_error _ -> acc
    | entries ->
        Array.fold_left
          (fun acc name ->
            let path = Filename.concat dir name in
            if Sys.is_directory path then walk path acc
            else if Filename.check_suffix name ".jsonl"
                    || Filename.check_suffix name ".jsonl.zst"
            then
              match
                R.parse_rollout_file_name
                  (Filename.basename (plain_rollout_path path))
              with
              | Some _ ->
                  (* skip compressed sibling when plain exists *)
                  if is_compressed_path path && file_exists (plain_rollout_path path)
                  then acc
                  else path :: acc
              | None -> acc
            else acc)
          acc entries
  in
  if file_exists root then List.sort String.compare (walk root []) else []

(* One compression pass (worker::run): maintenance lock, run-marker
   cooldown (6h), stale-temp cleanup, archived then sessions roots,
   5h time budget, marker published only on completed pass with
   mtime = run start. Returns stats or Error stage wording. *)
(* Modelled async/cancellation surface (prior-round precedent):
   the publication coordination wait bound and a polled
   cancellation flag, exercised by pins at a shortened bound;
   production defaults are the upstream constants. *)
type compression_worker_hooks = {
  publication_wait_secs : float;
  on_temp_created : string -> unit;
  worker_cancelled : unit -> bool;
}

let compression_worker_hooks_default =
  { publication_wait_secs =
      Codex_rollout_writer_lock.coordination_wait_secs;
    on_temp_created = (fun _ -> ());
    worker_cancelled = (fun () -> false) }

let run_compression_worker_gen ~hooks codex_home trigger =
  let stats = compression_stats_empty () in
  match try_acquire_rollout_maintenance_lock codex_home with
  | None ->
      record_metric stats metric_run_counter
        [ ("status", "skipped_maintenance");
          ("trigger", compression_trigger_tag trigger) ]
        1L;
      Ok stats
  | Some lock_fd ->
      let finish result =
        release_lock lock_fd;
        result
      in
      let marker_path =
        Filename.concat (Filename.concat codex_home ".tmp")
          run_marker_file_name
      in
      let recently_ran =
        match file_mtime marker_path with
        | Some mtime ->
            Unix.time () -. mtime < float_of_int run_marker_stale_after_secs
        | None -> false
      in
      if recently_ran then begin
        record_metric stats metric_run_counter
          [ ("status", "skipped_already_running");
            ("trigger", compression_trigger_tag trigger) ]
          1L;
        finish (Ok stats)
      end
      else begin
        record_metric stats metric_run_counter
          [ ("status", "started");
            ("trigger", compression_trigger_tag trigger) ]
          1L;
        let run_started_at = Unix.time () in
        let started = Unix.gettimeofday () in
        let _ = cleanup_stale_temps codex_home trigger stats in
        let pass_cancelled = ref false in
        let process_file path =
          let t0 = Unix.gettimeofday () in
          let duration_ms () =
            int_of_float ((Unix.gettimeofday () -. t0) *. 1000.0)
          in
          (* compress_rollouts_in_root: compressed representations
             are not candidates and are not scanned/measured *)
          if is_compressed_path path then ()
          else
            match file_mtime path with
            | None ->
                stats.scan_errors <- true;
                stats.metadata_read_failures <-
                  stats.metadata_read_failures + 1;
                stats.skipped <- stats.skipped + 1;
                record_metric stats metric_file_counter
                  [ ("outcome", "skipped_unreadable_meta");
                    ("trigger", compression_trigger_tag trigger) ]
                  1L
            | Some mtime
              when Unix.time () -. mtime
                   < float_of_int min_rollout_age_secs ->
                (* recent files are never opened: only the header
                   of a possible (cold) candidate is read, so a
                   fresh file's atime is untouched *)
                stats_scanned_file stats trigger;
                stats_measured_file stats trigger
                  ~duration_ms:(duration_ms ())
                  ~outcome:Outcome_skipped_not_cold
                  ~source_bytes:(file_size path) ~compressed_bytes:None
            | Some _mtime_before -> (
                match read_session_meta_line_result path with
                | Error _ ->
                    (* unreadable metadata skips this rollout
                       without blocking other compression *)
                    stats.scan_errors <- true;
                    stats.metadata_read_failures <-
                      stats.metadata_read_failures + 1;
                    stats.skipped <- stats.skipped + 1;
                    record_metric stats metric_scan_counter
                      [ ("outcome", "failed");
                        ("stage", "read_metadata");
                        ("trigger", compression_trigger_tag trigger) ]
                      1L;
                    record_metric stats metric_file_counter
                      [ ("outcome", "skipped_unreadable_meta");
                        ("trigger", compression_trigger_tag trigger) ]
                      1L
                | Ok meta_line ->
                    stats_scanned_file stats trigger;
                    let source_bytes = file_size path in
                    let thread_id =
                      meta_line.Codex_protocol_types.meta.id
                    in
                    let publication_guard = ref None in
                    let before_publish tmp =
                      hooks.on_temp_created tmp;
                      if hooks.worker_cancelled () then begin
                        pass_cancelled := true;
                        Publish_cancelled
                      end
                      else begin
                        let coordinator =
                          Codex_rollout_writer_lock.coordinator_new
                            codex_home
                        in
                        coordinator
                          .Codex_rollout_writer_lock.wait_secs <-
                          hooks.publication_wait_secs;
                        match
                          Codex_rollout_writer_lock
                          .try_acquire_for_publication coordinator
                            thread_id
                        with
                        | Ok (Some guard) ->
                            publication_guard := Some guard;
                            Publish_now
                        | Ok None -> Publish_busy
                        | Error e ->
                            if hooks.worker_cancelled () then begin
                              pass_cancelled := true;
                              Publish_cancelled
                            end
                            else begin
                              record_failure_metric stats
                                ~name:metric_file_counter
                                ~outcome_key:"outcome"
                                ~stage:"writer_lock"
                                ~error_kind:"other"
                                ~trigger:(Some trigger);
                              ignore e;
                              Publish_busy
                            end
                      end
                    in
                    let result =
                      compress_rollout_file_gen ~before_publish path
                    in
                    (match !publication_guard with
                     | Some guard ->
                         Codex_rollout_writer_lock.release_publication
                           guard
                     | None -> ());
                    (match result with
                     | Ok (`Compressed, compressed_path) ->
                         stats_measured_file stats trigger
                           ~duration_ms:(duration_ms ())
                           ~outcome:Outcome_compressed ~source_bytes
                           ~compressed_bytes:(file_size compressed_path)
                     | Ok (`Already_compressed, _) ->
                         stats_measured_file stats trigger
                           ~duration_ms:(duration_ms ())
                           ~outcome:Outcome_skipped_already_compressed
                           ~source_bytes ~compressed_bytes:None
                     | Ok (`Skipped_busy, _) ->
                         stats_measured_file stats trigger
                           ~duration_ms:(duration_ms ())
                           ~outcome:Outcome_skipped_busy ~source_bytes
                           ~compressed_bytes:None
                     | Ok (`Cancelled, _) ->
                         stats_measured_file stats trigger
                           ~duration_ms:(duration_ms ())
                           ~outcome:Outcome_skipped_busy ~source_bytes
                           ~compressed_bytes:None
                     | Error _ ->
                         record_failure_metric stats
                           ~name:metric_file_counter
                           ~outcome_key:"outcome" ~stage:"compress"
                           ~error_kind:"other" ~trigger:(Some trigger);
                         stats_measured_file stats trigger
                           ~duration_ms:(duration_ms ())
                           ~outcome:Outcome_failed ~source_bytes
                           ~compressed_bytes:None))
        in
        List.iter
          (fun sub ->
            if Unix.gettimeofday () -. started
               >= float_of_int worker_max_runtime_secs
            then stats.time_budget_exhausted <- true
            else
              let root = Filename.concat codex_home sub in
              if file_exists root then
                List.iter process_file (collect_rollout_candidates root))
          [ R.archived_sessions_subdir; R.sessions_subdir ];
        (* publish run marker only on a completed pass: an
           interrupted pass leaves no marker, so an immediate
           retry is allowed *)
        if !pass_cancelled then
          finish (Error "rollout compression worker cancelled")
        else
        let marker_result =
          try
            R.mkdir_p (Filename.dirname marker_path);
            let pending =
              Filename.chop_extension marker_path ^ ".pending"
            in
            (try Sys.remove pending with Sys_error _ -> ());
            let oc = open_out pending in
            Printf.fprintf oc "pid=%d started_at=%f\n" (Unix.getpid ())
              run_started_at;
            close_out oc;
            Unix.utimes pending run_started_at run_started_at;
            Sys.rename pending marker_path;
            Ok ()
          with Sys_error msg -> Error msg
        in
        match marker_result with
        | Error msg ->
            record_failure_metric stats ~name:metric_run_counter
              ~outcome_key:"status" ~stage:"run_marker" ~error_kind:"other"
              ~trigger:(Some trigger);
            finish (Error msg)
        | Ok () ->
            let completion =
              if stats.time_budget_exhausted then "time_budget"
              else "scan_finished"
            in
            let tags =
              [ ("status", "completed");
                ("trigger", compression_trigger_tag trigger);
                ("completion_reason", completion);
                ("file_errors", if stats.failed > 0 then "true" else "false");
                ("scan_errors", if stats.scan_errors then "true" else "false");
                ("cleanup_errors",
                 if stats.cleanup_errors then "true" else "false") ]
            in
            record_metric stats metric_run_counter tags 1L;
            record_metric stats metric_run_duration tags
              (Int64.of_float
                 ((Unix.gettimeofday () -. started) *. 1000.0));
            stats.metrics <- List.rev stats.metrics;
            finish (Ok stats)
      end

(* spawn: no async runtime in occx; synchronous pass is the worker.
   Kept as entry point with upstream name/semantics. *)
let run_compression_worker codex_home trigger =
  run_compression_worker_gen ~hooks:compression_worker_hooks_default
    codex_home trigger

let spawn_rollout_compression_worker codex_home trigger =
  run_compression_worker codex_home trigger

(* ---- persistence_metrics.rs ---- *)
let persistence_item_bytes_metric = "codex.rollout.persistence.item_bytes_v2"
let persistence_bytes_removed_metric = "codex.rollout.persistence.bytes_removed"
let persistence_append_metric = "codex.rollout.persistence.append"
let persistence_turn_bytes_metric = "codex.rollout.persistence.turn_bytes_v2"
let persistence_measurement_error_metric =
  "codex.rollout.persistence.measurement_error"

let persistence_sample_denominator = 100
let persistence_sample_rate_label = "0.01"

let rollout_bytes_boundaries =
  let kib = 1024.0 in
  let mib = 1024.0 *. kib in
  [ kib; 4.0 *. kib; 16.0 *. kib; 64.0 *. kib; 256.0 *. kib; mib;
    1.5 *. mib; 3.0 *. mib; 4.0 *. mib; 5.0 *. mib; 16.0 *. mib;
    64.0 *. mib ]

type persistence_decision = Decision_kept | Decision_dropped

let persistence_decision_tag = function
  | Decision_kept -> "kept" | Decision_dropped -> "dropped"

type rollout_size_totals = { totals_items : int64; payload_bytes : int64 }

type rollout_item_measurement = {
  decision : persistence_decision;
  rollout_item_type : string;
  measured_payload_bytes : int64 option;
  persisted_payload_bytes : int64 option;
}

type rollout_persistence_batch_measurement = {
  pre_filter : rollout_size_totals;
  post_filter : rollout_size_totals;
  measurements : rollout_item_measurement list;
}

(* persistence_metrics.rs rollout_item_type: bounded labels *)
let turn_item_type_name = function
  | "UserMessage" -> "user_message"
  | "FunctionCallOutput" -> "function_call_output"
  | "HookPrompt" -> "hook_prompt"
  | "AgentMessage" -> "agent_message"
  | "Plan" -> "plan"
  | "Reasoning" -> "reasoning"
  | "CommandExecution" -> "command_execution"
  | "DynamicToolCall" -> "dynamic_tool_call"
  | "CollabAgentToolCall" -> "collab_agent_tool_call"
  | "SubAgentActivity" -> "sub_agent_activity"
  | "WebSearch" -> "web_search"
  | "ImageView" -> "image_view"
  | "Extension" -> "extension"
  | "ImageGeneration" -> "image_generation"
  | "EnteredReviewMode" -> "entered_review_mode"
  | "ExitedReviewMode" -> "exited_review_mode"
  | "FileChange" -> "file_change"
  | "McpToolCall" -> "mcp_tool_call"
  | "ContextCompaction" -> "context_compaction"
  | other -> other

let rollout_item_type_name item =
  let j = R.rollout_item_to_json item in
  let payload = Option.value (J.find "payload" j) ~default:(J.Object []) in
  match item with
  | R.Item_response_item _ ->
      "response."
      ^ Option.value (J.opt_string payload "type") ~default:"other"
  | R.Item_event_msg { event; _ } -> (
      let event_json = Codex_protocol_types.event_msg_to_json event in
      match J.opt_string event_json "type" with
      | Some "item_completed" ->
          let turn_item =
            Option.value (J.find "item" event_json) ~default:(J.Object [])
          in
          "event.item_completed."
          ^ turn_item_type_name
              (Option.value (J.opt_string turn_item "type") ~default:"")
      | Some "task_started" -> "event.turn_started"
      | Some "task_complete" -> "event.turn_complete"
      | Some tag -> "event." ^ tag
      | None -> "event.unknown")
  | R.Item_realtime_item _ -> (
      match J.opt_string payload "type" with
      | Some tag -> "realtime." ^ tag
      | None -> "realtime_item")
  | _ -> R.rollout_item_type item

let serialized_rollout_item_len item =
  (* envelope payload serialization length, as upstream serialized_len *)
  String.length (J.to_string (R.rollout_item_to_json item))

(* policy.rs persisted_rollout_item projection: paginated
   item_completed command output / MCP call fields are truncated
   to the persistence caps; everything else is borrowed. The
   projection is applied over the wire JSON and decoded back, so
   retained items stay byte-identical when unprojected. *)
let persisted_rollout_item ~paginated item =
  if not (should_persist_rollout_item ~paginated item) then None
  else if not paginated then Some item
  else
    match item with
    | R.Item_event_msg { event; _ } -> (
        let event_json = Codex_protocol_types.event_msg_to_json event in
        if J.opt_string event_json "type" <> Some "item_completed" then
          Some item
        else
          let turn_item =
            Option.value (J.find "item" event_json) ~default:(J.Object [])
          in
          let projected_turn_item =
            match J.opt_string turn_item "type" with
            | Some "CommandExecution" -> (
                match J.opt_string turn_item "aggregated_output" with
                | Some output
                  when String.length output
                       > persisted_command_output_max_bytes ->
                    Some
                      (J.Object
                         (List.map
                            (fun (k, v) ->
                              if k = "aggregated_output" then
                                ( k,
                                  J.String
                                    (truncate_middle_with_marker output
                                       persisted_command_output_max_bytes
                                       persisted_command_output_truncation_marker) )
                              else (k, v))
                            (match turn_item with
                             | J.Object fields -> fields
                             | _ -> [])))
                | _ -> None)
            | Some "McpToolCall" ->
                let fields =
                  match turn_item with J.Object f -> f | _ -> []
                in
                let changed = ref false in
                let fields =
                  List.map
                    (fun (k, v) ->
                      match k with
                      | "arguments"
                        when String.length (J.to_string v)
                             > persisted_mcp_arguments_max_bytes ->
                          changed := true;
                          (k, J.Null)
                      | "error" -> (
                          match J.opt_string v "message" with
                          | Some message
                            when String.length message
                                 > persisted_mcp_error_max_bytes ->
                              changed := true;
                              ( k,
                                J.Object
                                  [ ( "message",
                                      J.String
                                        (truncate_middle_with_marker
                                           message
                                           persisted_mcp_error_max_bytes
                                           persisted_mcp_error_truncation_marker) ) ] )
                          | _ -> (k, v))
                      | _ -> (k, v))
                    fields
                in
                if !changed then Some (J.Object fields) else None
            | _ -> None
          in
          match projected_turn_item with
          | None -> Some item
          | Some projected ->
              let event_json =
                match event_json with
                | J.Object fields ->
                    J.Object
                      (List.map
                         (fun (k, v) ->
                           if k = "item" then (k, projected) else (k, v))
                         fields)
                | other -> other
              in
              let item_json =
                match R.rollout_item_to_json item with
                | J.Object fields ->
                    J.Object
                      (List.map
                         (fun (k, v) ->
                           if k = "payload" then (k, event_json)
                           else (k, v))
                         fields)
                | other -> other
              in
              (match R.rollout_item_of_json item_json with
               | Ok projected_item -> Some projected_item
               | Error _ -> Some item))
    | _ -> Some item

let measure_and_filter_rollout_items ~paginated items =
  let add totals bytes =
    { totals_items = Int64.succ totals.totals_items;
      payload_bytes =
        Int64.add totals.payload_bytes (Option.value bytes ~default:0L) }
  in
  let persisted, pre, post, measurements =
    List.fold_left
      (fun (persisted, pre, post, measurements) item ->
        let projected = persisted_rollout_item ~paginated item in
        let decision =
          if projected <> None then Decision_kept else Decision_dropped
        in
        let payload = Some (Int64.of_int (serialized_rollout_item_len item)) in
        let persisted_bytes =
          match projected with
          | None -> None
          | Some projected_item ->
              if projected_item == item then payload
              else
                Some
                  (Int64.of_int (serialized_rollout_item_len projected_item))
        in
        ( (match projected with
           | Some projected_item -> projected_item :: persisted
           | None -> persisted),
          add pre payload,
          (if projected <> None then add post persisted_bytes else post),
          { decision;
            rollout_item_type = rollout_item_type_name item;
            measured_payload_bytes = payload;
            persisted_payload_bytes = persisted_bytes }
          :: measurements ))
      ([], { totals_items = 0L; payload_bytes = 0L },
       { totals_items = 0L; payload_bytes = 0L }, [])
      items
  in
  ( List.rev persisted,
    { pre_filter = pre; post_filter = post;
      measurements = List.rev measurements } )

(* turn measurement state machine (update_turn_measurements) *)
type turn_outcome = Turn_completed | Turn_aborted

type turn_measurement_state = {
  pending_pre : rollout_size_totals;
  pending_post : rollout_size_totals;
  active : (rollout_size_totals * rollout_size_totals) option;
}

let turn_measurement_state_empty =
  let zero = { totals_items = 0L; payload_bytes = 0L } in
  { pending_pre = zero; pending_post = zero; active = None }

let add_measurement totals bytes =
  { totals_items = Int64.succ totals.totals_items;
    payload_bytes =
      Int64.add totals.payload_bytes (Option.value bytes ~default:0L) }

let update_turn_measurements state items measurement =
  let completed = ref [] and boundary_errors = ref [] in
  let state = ref state in
  (* add_item_to_turn: post_filter counts kept items only *)
  let add_post totals m =
    if m.decision = Decision_kept then
      add_measurement totals m.persisted_payload_bytes
    else totals
  in
  let add_to_active_or_pending m =
    match !state.active with
    | Some (pre, post) ->
        state :=
          { !state with
            active =
              Some
                ( add_measurement pre m.measured_payload_bytes,
                  add_post post m ) }
    | None ->
        state :=
          { !state with
            pending_pre =
              add_measurement !state.pending_pre m.measured_payload_bytes;
            pending_post =
              add_post !state.pending_post m }
  in
  let finish m outcome boundary =
    match !state.active with
    | None ->
        state :=
          { !state with
            pending_pre = { totals_items = 0L; payload_bytes = 0L };
            pending_post = { totals_items = 0L; payload_bytes = 0L } };
        boundary_errors := boundary :: !boundary_errors
    | Some (pre, post) ->
        let pre = add_measurement pre m.measured_payload_bytes in
        let post = add_post post m in
        completed := (outcome, pre, post) :: !completed;
        state := { !state with active = None }
  in
  List.iter2
    (fun item m ->
      let event_type =
        match item with
        | R.Item_event_msg { event; _ } ->
            J.opt_string (Codex_protocol_types.event_msg_to_json event) "type"
        | _ -> None
      in
      match event_type with
      | Some "task_started" ->
          if !state.active <> None then
            boundary_errors := "event.turn_started" :: !boundary_errors;
          let pre =
            add_measurement !state.pending_pre m.measured_payload_bytes
          in
          let post =
            add_post !state.pending_post m
          in
          state :=
            { pending_pre = { totals_items = 0L; payload_bytes = 0L };
              pending_post = { totals_items = 0L; payload_bytes = 0L };
              active = Some (pre, post) }
      | Some "task_complete" -> finish m Turn_completed "event.turn_complete"
      | Some "turn_aborted" -> finish m Turn_aborted "event.turn_aborted"
      | _ -> add_to_active_or_pending m)
    items measurement.measurements;
  (!state, List.rev !completed, List.rev !boundary_errors)

(* is_thread_sampled: FNV-1a 64 over thread id string, % 100 == 0 *)
let is_thread_sampled thread_id =
  let hash = ref 0xcbf29ce484222325L in
  String.iter
    (fun c ->
      hash :=
        Int64.mul
          (Int64.logxor !hash (Int64.of_int (Char.code c)))
          0x100000001b3L)
    thread_id;
  Int64.rem !hash (Int64.of_int persistence_sample_denominator) = 0L

let persistence_telemetry_records ~thread_id items measurement =
  if not (is_thread_sampled thread_id) then []
  else
    let records = ref [] in
    let push name tags value =
      records :=
        { metric_name = name; metric_tags = tags; metric_value = value }
        :: !records
    in
    List.iter
      (fun m ->
        match m.measured_payload_bytes with
        | None ->
            push persistence_measurement_error_metric
              [ ("rollout_item_type", m.rollout_item_type);
                ("phase", "serialize") ]
              1L
        | Some payload ->
            push persistence_item_bytes_metric
              [ ("stage", "before_projection");
                ("decision", persistence_decision_tag m.decision);
                ("rollout_item_type", m.rollout_item_type);
                ("encoding", "rollout_item_json_v1");
                ("sample_rate", persistence_sample_rate_label) ]
              payload;
            let persisted =
              match m.persisted_payload_bytes with
              | Some p -> p
              | None -> 0L
            in
            if m.decision = Decision_kept then
              push persistence_item_bytes_metric
                [ ("stage", "after_projection");
                  ("decision", persistence_decision_tag m.decision);
                  ("rollout_item_type", m.rollout_item_type);
                  ("encoding", "rollout_item_json_v1");
                  ("sample_rate", persistence_sample_rate_label) ]
                persisted;
            let removed = Int64.sub payload persisted in
            if removed > 0L then
              push persistence_bytes_removed_metric
                [ ("decision", persistence_decision_tag m.decision);
                  ("rollout_item_type", m.rollout_item_type);
                  ("encoding", "rollout_item_json_v1");
                  ("sample_rate", persistence_sample_rate_label) ]
                removed)
      measurement.measurements;
    push persistence_append_metric
      [ ("stage", "pre_filter");
        ("sample_rate", persistence_sample_rate_label) ]
      1L;
    if measurement.post_filter.totals_items > 0L then
      push persistence_append_metric
        [ ("stage", "post_filter");
          ("sample_rate", persistence_sample_rate_label) ]
        1L;
    let _, completed, boundary_errors =
      update_turn_measurements turn_measurement_state_empty items measurement
    in
    List.iter
      (fun boundary ->
        push persistence_measurement_error_metric
          [ ("rollout_item_type", boundary); ("phase", "turn_boundary") ] 1L)
      boundary_errors;
    List.iter
      (fun (outcome, pre, post) ->
        let outcome_tag =
          match outcome with
          | Turn_completed -> "completed"
          | Turn_aborted -> "aborted"
        in
        List.iter
          (fun (stage, totals) ->
            push persistence_turn_bytes_metric
              [ ("stage", stage); ("outcome", outcome_tag);
                ("encoding", "rollout_item_json_v1");
                ("sample_rate", persistence_sample_rate_label) ]
              totals.payload_bytes)
          [ ("before_projection", pre); ("after_projection", post) ])
      completed;
    List.rev !records

(* ---- sqlite_metrics.rs ---- *)
let log_write_bytes_boundaries =
  [ 128.0; 256.0; 512.0; 1024.0; 2048.0; 4096.0; 8192.0; 16384.0;
    32768.0; 65536.0; 131072.0; 262144.0; 524288.0; 1048576.0;
    2097152.0; 4194304.0; 8388608.0; 16777216.0 ]

let db_telemetry_record ~originator ~name ~value ~tags =
  { metric_name = name;
    metric_tags = tags @ [ ("originator", originator) ];
    metric_value = value }

(* read_metrics.rs failure classification *)
let read_failure_reason ~format ~error_message =
  if format = "zstd" then
    match error_message with
    | "Unknown frame descriptor" -> "zstd_invalid_frame"
    | "Data corruption detected"
    | "Header of Literals' block doesn't respect format specification" ->
        "zstd_corrupt_block"
    | "Restored data doesn't match checksum" -> "zstd_checksum"
    | "Frame requires too much memory for decoding"
    | "Allocation error : not enough memory" -> "zstd_resource_limit"
    | "Version not supported" | "Unsupported frame parameter" ->
        "zstd_unsupported_frame"
    | "Dictionary is corrupted" | "Dictionary mismatch" -> "zstd_dictionary"
    | _ -> "stream_error"
  else "stream_error"

(* ---- Precision round (T2 long tail): image_envelope.rs + image_fields.rs
   + images.rs representation rules, transcribed over the rollout item
   JSON shape (typed-slot traversal by shape, mirroring the upstream
   visitor: only the slots below are ever treated as images, never
   arbitrary JSON text). Pointers are JSON pointers into the whole
   rollout-line object, ~0/~1 escaped, as upstream [visit] builds them.
   Reuse: none in ococ (no rollout image code); JSON via Codex_json. ---- *)

type image_representation = Repr_data_url | Repr_replay_source | Repr_base64

let unavailable_image_data_url =
  "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAHgAAAAYAQAAAAAZ6wQlAAAAiElEQVR42r2QKw7CQBiEv/2rScDVsSeAHoEbcBdM7QbB4zYcoQ5biaxAYBqWYEjIMojyPACMmsk3YjJOfMn4d749nJrYfHL37K/3K18Ox9s0SwGD0eVYMw1RPU0wIMczXxYZHWdHJIXNlazCgD4xOrxBlw+DwmtRt+dTBZJU6iUDyN/73I//uQNz3zV8D3vRdAAAAABJRU5ErkJggg=="

let image_representation_fallback = function
  | Repr_base64 ->
      String.sub unavailable_image_data_url 22
        (String.length unavailable_image_data_url - 22)
  | Repr_data_url | Repr_replay_source -> unavailable_image_data_url

let valid_image_digest value =
  String.length value = 64
  && String.for_all
       (fun c -> (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
       value

let valid_image_mime value =
  let token s =
    s <> ""
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '.' || c = '+' || c = '-')
         s
  in
  if String.length value < 6 || String.sub value 0 6 <> "image/" then false
  else
    let media = String.sub value 6 (String.length value - 6) in
    match String.split_on_char ';' media with
    | [] -> false
    | subtype :: params ->
        token subtype
        && List.for_all
             (fun p ->
               match String.index_opt p '=' with
               | Some i ->
                   token (String.sub p 0 i)
                   && token (String.sub p (i + 1) (String.length p - i - 1))
               | None -> false)
             params

let image_representation_accepts repr prefix =
  match repr with
  | Repr_base64 -> prefix = ""
  | Repr_replay_source -> prefix = "data:application/octet-stream;base64,"
  | Repr_data_url ->
      let n = String.length prefix in
      n >= 13
      && String.sub prefix 0 5 = "data:"
      && String.sub prefix (n - 8) 8 = ";base64,"
      && valid_image_mime (String.sub prefix 5 (n - 13))

(* inline_parts: (prefix, encoded) when the value is inline image data. *)
let image_inline_parts repr value =
  match repr with
  | Repr_base64 ->
      if value <> "" && not (String.contains value ':') then Some ("", value)
      else None
  | Repr_data_url | Repr_replay_source -> (
      match String.index_opt value ',' with
      | None -> None
      | Some i ->
          let prefix = String.sub value 0 (i + 1) in
          if image_representation_accepts repr prefix then
            Some (prefix, String.sub value (i + 1) (String.length value - i - 1))
          else None)

(* Image envelope entry {pointer? (skip empty), digest, prefix,
   dimensions? [w,h]}; token = prefix + JSON with pointer="". *)
type rollout_image_ref = {
  ref_pointer : string;
  ref_digest : string;
  ref_prefix : string;
  ref_dimensions : (int * int) option;
}

let rollout_image_ref_to_json r =
  J.obj
    [ ("pointer", if r.ref_pointer = "" then None else J.some (J.String r.ref_pointer));
      ("digest", J.some (J.String r.ref_digest));
      ("prefix", J.some (J.String r.ref_prefix));
      ( "dimensions",
        J.opt (fun (w, h) -> J.Array [ J.int w; J.int h ]) r.ref_dimensions ) ]

let rollout_image_ref_of_json j =
  match (J.opt_string j "digest", J.opt_string j "prefix") with
  | Some digest, Some prefix ->
      Some
        { ref_pointer = Option.value (J.opt_string j "pointer") ~default:"";
          ref_digest = digest;
          ref_prefix = prefix;
          ref_dimensions =
            (match J.find "dimensions" j with
             | Some (J.Array [ w; h ]) -> (
                 match (J.as_int w, J.as_int h) with
                 | Some w, Some h -> Some (w, h)
                 | _ -> None)
             | _ -> None) }
  | _ -> None

let rollout_image_ref_token r =
  image_reference_prefix
  ^ J.to_string (rollout_image_ref_to_json { r with ref_pointer = "" })

(* Image::parse: Ok None = not a reference; Error wording verbatim. *)
let rollout_image_ref_parse value repr =
  if not (is_rollout_image_reference value) then Ok None
  else
    match parse_image_reference value with
    | Error e -> Error e
    | Ok j -> (
        match rollout_image_ref_of_json j with
        | Some r
          when valid_image_digest r.ref_digest
               && image_representation_accepts repr r.ref_prefix ->
            Ok (Some r)
        | _ -> Error "invalid rollout image reference")

(* ---- typed image slots over rollout item JSON (image_fields.rs) ---- *)
type image_slot = {
  slot_pointer : string;
  slot_representation : image_representation;
  slot_value : string;
}

let pointer_escape key =
  let buf = Buffer.create (String.length key) in
  String.iter
    (fun c ->
      if c = '~' then Buffer.add_string buf "~0"
      else if c = '/' then Buffer.add_string buf "~1"
      else Buffer.add_char buf c)
    key;
  Buffer.contents buf

let pointer_unescape segment =
  let buf = Buffer.create (String.length segment) in
  let rec go i =
    if i < String.length segment then begin
      if segment.[i] = '~' && i + 1 < String.length segment then begin
        (match segment.[i + 1] with
         | '0' -> Buffer.add_char buf '~'
         | '1' -> Buffer.add_char buf '/'
         | c -> Buffer.add_char buf c);
        go (i + 2)
      end
      else begin
        Buffer.add_char buf segment.[i];
        go (i + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

let json_pointer_get root pointer =
  if pointer = "" then Some root
  else
    let segments =
      match String.split_on_char '/' pointer with
      | "" :: rest -> rest
      | _ -> []
    in
    List.fold_left
      (fun acc segment ->
        match acc with
        | Some (J.Object fields) -> List.assoc_opt (pointer_unescape segment) fields
        | Some (J.Array xs) -> (
            match int_of_string_opt segment with
            | Some i when i >= 0 && i < List.length xs -> Some (List.nth xs i)
            | _ -> None)
        | _ -> None)
      (Some root) segments

let json_pointer_set root pointer value =
  if pointer = "" then value
  else
    let segments =
      match String.split_on_char '/' pointer with "" :: rest -> rest | _ -> []
    in
    let rec set node = function
      | [] -> value
      | [ segment ] -> (
          match node with
          | J.Object fields ->
              let key = pointer_unescape segment in
              if List.mem_assoc key fields then
                J.Object
                  (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)
              else node
          | J.Array xs -> (
              match int_of_string_opt segment with
              | Some i when i >= 0 && i < List.length xs ->
                  J.Array (List.mapi (fun j x -> if j = i then value else x) xs)
              | _ -> node)
          | other -> other)
      | segment :: rest -> (
          match node with
          | J.Object fields ->
              let key = pointer_unescape segment in
              J.Object
                (List.map
                   (fun (k, v) -> if k = key then (k, set v rest) else (k, v))
                   fields)
          | J.Array xs -> (
              match int_of_string_opt segment with
              | Some i when i >= 0 && i < List.length xs ->
                  J.Array (List.mapi (fun j x -> if j = i then set x rest else x) xs)
              | _ -> node)
          | other -> other)
    in
    set root segments

(* slot collectors; [base] is the JSON pointer of the enclosing node *)
let slot_at base key repr j =
  match J.find key j with
  | Some (J.String value) ->
      [ { slot_pointer = base ^ "/" ^ pointer_escape key;
          slot_representation = repr;
          slot_value = value } ]
  | _ -> []

let data_url_slots_in_parts base parts =
  List.concat
    (List.mapi
       (fun i part ->
         if J.opt_string part "type" = Some "input_image" then
           slot_at (base ^ "/" ^ string_of_int i) "image_url" Repr_data_url part
         else [])
       parts)

let function_output_slots base output =
  match output with
  | J.Array parts -> data_url_slots_in_parts base parts
  | _ -> []

let response_item_image_slots base item =
  match J.opt_string item "type" with
  | Some "message" when J.opt_string item "role" = Some "user" ->
      data_url_slots_in_parts (base ^ "/content") (J.array_or item "content")
  | Some ("function_call_output" | "custom_tool_call_output") ->
      (match J.find "output" item with
       | Some output -> function_output_slots (base ^ "/output") output
       | None -> [])
  | Some "image_generation_call" -> slot_at base "result" Repr_base64 item
  | _ -> []

(* envelope: response item + metadata.image_replay_sources (ReplaySource) *)
let envelope_image_slots_at item_base item metadata_base metadata =
  response_item_image_slots item_base item
  @ (match metadata with
     | Some meta ->
         List.concat
           (List.mapi
              (fun i source ->
                slot_at
                  (metadata_base ^ "/image_replay_sources/" ^ string_of_int i)
                  "original_data_url" Repr_replay_source source)
              (J.array_or meta "image_replay_sources"))
     | None -> [])

let turn_item_image_slots base item =
  match J.opt_string item "type" with
  | Some "UserMessage" ->
      List.concat
        (List.mapi
           (fun i part ->
             if J.opt_string part "type" = Some "image" then
               slot_at (base ^ "/content/" ^ string_of_int i) "image_url"
                 Repr_data_url part
             else [])
           (J.array_or item "content"))
  | Some "FunctionCallOutput" ->
      (match J.find "output" item with
       | Some output -> function_output_slots (base ^ "/output") output
       | None -> [])
  | Some "DynamicToolCall" ->
      List.concat
        (List.mapi
           (fun i part ->
             if J.opt_string part "type" = Some "inputImage" then
               slot_at (base ^ "/content_items/" ^ string_of_int i) "imageUrl"
                 Repr_data_url part
             else [])
           (J.array_or item "content_items"))
  | Some "ImageGeneration" -> slot_at base "result" Repr_base64 item
  | Some "Extension" when J.opt_string item "kind" = Some "image_gen.generation" ->
      slot_at base "result" Repr_base64 item
  | _ -> []

let event_image_slots base event =
  match J.opt_string event "type" with
  | Some "user_message" ->
      List.concat
        (List.mapi
           (fun i image ->
             match image with
             | J.String value ->
                 [ { slot_pointer = base ^ "/images/" ^ string_of_int i;
                     slot_representation = Repr_data_url;
                     slot_value = value } ]
             | _ -> [])
           (J.array_or event "images"))
  | Some "image_generation_end" ->
      (* GeneratedImageRef flattened: Inline {result} | File {fileId} *)
      slot_at base "result" Repr_base64 event
  | Some ("item_started" | "item_completed") ->
      (match J.find "item" event with
       | Some item -> turn_item_image_slots (base ^ "/item") item
       | None -> [])
  | Some "raw_response_item" ->
      (match J.find "item" event with
       | Some item -> response_item_image_slots (base ^ "/item") item
       | None -> [])
  | _ -> []

(* rollout_images over one rollout item JSON ({type,payload,metadata?}) *)
let rollout_item_image_slots item_json =
  match (J.opt_string item_json "type", J.find "payload" item_json) with
  | Some "response_item", Some payload ->
      envelope_image_slots_at "/payload" payload "/metadata"
        (J.find "metadata" item_json)
  | Some "compacted", Some payload ->
      let replacement = J.array_or payload "replacement_history" in
      let metadata = J.array_or payload "replacement_history_metadata" in
      let replacement_slots =
        List.concat
          (List.mapi
             (fun i entry ->
               envelope_image_slots_at
                 ("/payload/replacement_history/" ^ string_of_int i)
                 entry
                 ("/payload/replacement_history_metadata/" ^ string_of_int i)
                 (if i < List.length metadata then Some (List.nth metadata i)
                  else None))
             replacement)
      in
      let guardian_slots =
        List.concat
          (List.mapi
             (fun i entry ->
               envelope_image_slots_at
                 ("/payload/guardian_history/" ^ string_of_int i)
                 entry
                 ("/payload/guardian_history/" ^ string_of_int i
                  ^ "/guardian_metadata")
                 (J.find "guardian_metadata" entry))
             (J.array_or payload "guardian_history"))
      in
      replacement_slots @ guardian_slots
  | Some "event_msg", Some payload -> event_image_slots "/payload" payload
  | _ -> []

let rollout_items_contain_externalizable_images item_jsons =
  List.exists
    (fun item_json ->
      List.exists
        (fun slot ->
          image_inline_parts slot.slot_representation slot.slot_value <> None)
        (rollout_item_image_slots item_json))
    item_jsons

let rollout_image_reference_slots item_json =
  List.filter
    (fun slot -> is_rollout_image_reference slot.slot_value)
    (rollout_item_image_slots item_json)

(* image_envelope encode: reference/fallback slots become envelope
   entries {pointer,...} and the slot is replaced by the fallback, so
   older readers see ordinary inline images. A slot whose reference
   fails to parse keeps its original value (never clobbered).
   Returns (line_json_without_images, images option). *)
let encode_rollout_line_images item_json =
  let slots = rollout_item_image_slots item_json in
  let images = ref [] in
  let out =
    List.fold_left
      (fun acc slot ->
        if
          is_rollout_image_reference slot.slot_value
          || slot.slot_value = image_representation_fallback slot.slot_representation
        then
          match rollout_image_ref_parse slot.slot_value slot.slot_representation with
          | Ok (Some r) ->
              images :=
                rollout_image_ref_to_json { r with ref_pointer = slot.slot_pointer }
                :: !images;
              json_pointer_set acc slot.slot_pointer
                (J.String (image_representation_fallback slot.slot_representation))
          | _ -> acc
        else acc)
      item_json slots
  in
  ( out,
    match List.rev !images with [] -> None | xs -> Some (J.Array xs) )

(* discard_untrusted_references: caller-supplied references are never
   interpreted as lookups, even in a mixed record. *)
let discard_untrusted_references item_json =
  List.fold_left
    (fun acc slot ->
      if is_rollout_image_reference slot.slot_value then
        json_pointer_set acc slot.slot_pointer
          (J.String (image_representation_fallback slot.slot_representation))
      else acc)
    item_json (rollout_item_image_slots item_json)

(* image_envelope decode: discard untrusted first, then resolve each
   envelope pointer ONLY against typed slots (pointer must name a slot
   whose current value is reference/fallback, digest valid, prefix
   accepted by the slot representation); the slot becomes the token.
   Invalid entries are ignored, never assigned into arbitrary JSON. *)
let decode_rollout_line_images item_json images =
  let item_json = discard_untrusted_references item_json in
  match images with
  | Some (J.Array entries) ->
      let slots = rollout_item_image_slots item_json in
      List.fold_left
        (fun acc entry ->
          match rollout_image_ref_of_json entry with
          | Some r when valid_image_digest r.ref_digest -> (
              match
                List.find_opt (fun s -> s.slot_pointer = r.ref_pointer) slots
              with
              | Some slot
                when image_representation_accepts slot.slot_representation
                       r.ref_prefix
                     && (is_rollout_image_reference slot.slot_value
                         || slot.slot_value
                            = image_representation_fallback
                                slot.slot_representation) ->
                  json_pointer_set acc slot.slot_pointer
                    (J.String (rollout_image_ref_token r))
              | _ -> acc)
          | _ -> acc)
        item_json entries
  | _ -> item_json

(* images.rs rollout_image_dimensions: display hints from the
   token itself, no byte read; a zero dimension is broken and
   reports None. RolloutImage::digest parses per representation. *)
let rollout_image_dimensions value =
  if not (is_rollout_image_reference value) then None
  else
    match parse_image_reference value with
    | Ok j -> (
        match rollout_image_ref_of_json j with
        | Some { ref_dimensions = Some (w, h); _ } when w > 0 && h > 0 ->
            Some (w, h)
        | _ -> None)
    | Error _ -> None

let rollout_image_slot_digest slot =
  match rollout_image_ref_parse slot.slot_value slot.slot_representation with
  | Ok (Some r) -> Ok (Some r.ref_digest)
  | Ok None -> Ok None
  | Error e -> Error e

(* image_envelope encode/decode over a whole rollout-line JSON
   object (round 18): encode replaces reference slots with the
   fallback and attaches the images envelope; decode discards
   untrusted in-payload references first, then resolves envelope
   pointers only against typed slots. Item JSON is the line
   minus timestamp/ordinal/images; pointers are line-relative,
   matching the slot pointers above. *)
let encode_rollout_line_json line_json =
  let item_json =
    match line_json with
    | J.Object fields ->
        J.Object
          (List.filter
             (fun (k, _) -> k <> "timestamp" && k <> "ordinal" && k <> "images")
             fields)
    | other -> other
  in
  let encoded_item, images = encode_rollout_line_images item_json in
  match (line_json, encoded_item) with
  | J.Object line_fields, J.Object item_fields ->
      let head =
        List.filter
          (fun (k, _) -> k = "timestamp" || k = "ordinal")
          line_fields
      in
      J.Object
        (head
        @ (match images with Some img -> [ ("images", img) ] | None -> [])
        @ item_fields)
  | _ -> encoded_item

let decode_rollout_line_json line_json =
  match line_json with
  | J.Object fields ->
      let images = List.assoc_opt "images" fields in
      let item_json =
        J.Object
          (List.filter
             (fun (k, _) ->
               k <> "timestamp" && k <> "ordinal" && k <> "images")
             fields)
      in
      decode_rollout_line_images item_json images
  | other -> other

(* UnavailableRolloutImages: missing digests + invalid replay count.
   contains() parses the slot reference and checks digest membership;
   a broken replay entry never masks a required image (counted apart). *)
type unavailable_rollout_images = {
  unavailable_digests : string list;
  unavailable_invalid_replay_sources : int;
}

let unavailable_images_empty u =
  u.unavailable_digests = [] && u.unavailable_invalid_replay_sources = 0

let unavailable_images_contains u value =
  if not (is_rollout_image_reference value) then false
  else
    match parse_image_reference value with
    | Ok j -> (
        match rollout_image_ref_of_json j with
        | Some r -> List.mem r.ref_digest u.unavailable_digests
        | None -> false)
    | Error _ -> false

(* replace_in_rollout over item JSON: unavailable parts become their
   enclosing type's missing representation, positions preserved. *)
let replace_unavailable_in_response_item u base item =
  match J.opt_string item "type" with
  | Some "message" when J.opt_string item "role" = Some "user" ->
      let content = J.array_or item "content" in
      let missing part =
        J.opt_string part "type" = Some "input_image"
        && (match J.opt_string part "image_url" with
            | Some url -> unavailable_images_contains u url
            | None -> false)
      in
      if not (List.exists missing content) then item
      else
        (* annotated-content rewrite: kinds/metadata zip with content,
           missing parts become harness "[image unavailable]" text *)
        let passthrough =
          match J.find "internal_chat_message_metadata_passthrough" item with
          | Some (J.Object _ as p) -> p
          | _ -> J.Object []
        in
        let kinds = J.string_list passthrough "content_item_kinds" in
        let metas = J.array_or passthrough "content_item_metadata" in
        let pad n xs fill =
          xs @ List.init (max 0 (n - List.length xs)) (fun _ -> fill)
        in
        let kinds = pad (List.length content) kinds "unknown" in
        let metas =
          pad (List.length content) metas
            (J.obj
               [ ( "provenance",
                   J.some
                     (J.obj [ ("type", J.some (J.String "unknown")) ]) ) ])
        in
        let triples =
          List.map2
            (fun part (kind, meta) -> (part, kind, meta))
            content (List.combine kinds metas)
        in
        let triples =
          List.map
            (fun (part, kind, meta) ->
              if missing part then
                ( J.obj
                    [ ("type", J.some (J.String "input_text"));
                      ("text", J.some (J.String unavailable_image_text)) ],
                  "images.unavailable",
                  J.obj
                    [ ( "provenance",
                        J.some
                          (J.obj
                             [ ("type", J.some (J.String "harness"));
                               ("hook", J.some (J.Bool false)) ]) ) ] )
              else (part, kind, meta))
            triples
        in
        let new_content = List.map (fun (p, _, _) -> p) triples in
        let new_kinds = List.map (fun (_, k, _) -> k) triples in
        let new_metas = List.map (fun (_, _, m) -> m) triples in
        let passthrough_fields =
          match passthrough with
          | J.Object fields ->
              List.filter
                (fun (k, _) ->
                  k <> "content_item_kinds" && k <> "content_item_metadata")
                fields
          | _ -> []
        in
        let passthrough =
          J.Object
            (passthrough_fields
            @ [ ( "content_item_kinds",
                  J.Array (List.map (fun s -> J.String s) new_kinds) );
                ("content_item_metadata", J.Array new_metas) ])
        in
        let _ = base in
        (match item with
         | J.Object fields ->
             J.Object
               (List.map
                  (fun (k, v) ->
                    if k = "content" then (k, J.Array new_content)
                    else if k = "internal_chat_message_metadata_passthrough" then
                      (k, passthrough)
                    else (k, v))
                  fields
               @
               if
                 List.mem_assoc "internal_chat_message_metadata_passthrough" fields
               then []
               else
                 [ ("internal_chat_message_metadata_passthrough", passthrough) ])
         | other -> other)
  | Some ("function_call_output" | "custom_tool_call_output") -> (
      match J.find "output" item with
      | Some (J.Array parts) ->
          let parts =
            List.map
              (fun part ->
                if
                  J.opt_string part "type" = Some "input_image"
                  && (match J.opt_string part "image_url" with
                      | Some url -> unavailable_images_contains u url
                      | None -> false)
                then
                  J.obj
                    [ ("type", J.some (J.String "input_text"));
                      ("text", J.some (J.String unavailable_image_text)) ]
                else part)
              parts
          in
          json_pointer_set item "/output" (J.Array parts)
      | _ -> item)
  | Some "image_generation_call" ->
      (match J.opt_string item "result" with
       | Some result when unavailable_images_contains u result ->
           json_pointer_set item "/result" (J.String "")
       | _ -> item)
  | _ -> item

let replace_unavailable_in_envelope u item metadata =
  let item = replace_unavailable_in_response_item u "" item in
  let metadata =
    Option.map
      (fun meta ->
        (* replay originals: drop still-reference entries, keep hydrated *)
        match J.find "image_replay_sources" meta with
        | Some (J.Array sources) ->
            let kept =
              List.filter
                (fun source ->
                  match J.opt_string source "original_data_url" with
                  | Some url -> not (is_rollout_image_reference url)
                  | None -> true)
                sources
            in
            json_pointer_set meta "/image_replay_sources" (J.Array kept)
        | _ -> meta)
      metadata
  in
  (item, metadata)

let replace_unavailable_in_user_event u event =
  match J.find "images" event with
  | Some (J.Array urls) ->
      let keep =
        List.map
          (function
            | J.String url -> not (unavailable_images_contains u url)
            | _ -> true)
          urls
      in
      if List.for_all (fun k -> k) keep then event
      else
        let retain_by_keep xs =
          List.filter_map
            (fun (k, x) -> if k then Some x else None)
            (List.combine
               (keep
               @ List.init (max 0 (List.length xs - List.length keep)) (fun _ -> true))
               xs)
        in
        let event =
          json_pointer_set event "/images" (J.Array (retain_by_keep urls))
        in
        let event =
          match J.find "image_details" event with
          | Some (J.Array details) ->
              json_pointer_set event "/image_details"
                (J.Array (retain_by_keep details))
          | _ -> event
        in
        let event =
          match J.find "image_order" event with
          | Some (J.Array order) ->
              (* only Inline entries consume a keep slot *)
              let keep_ref = ref keep in
              let order =
                List.filter
                  (fun kind ->
                    if kind = J.String "inline" then
                      match !keep_ref with
                      | k :: rest ->
                          keep_ref := rest;
                          k
                      | [] -> true
                    else true)
                  order
              in
              json_pointer_set event "/image_order" (J.Array order)
          | _ -> event
        in
        let message = Option.value (J.opt_string event "message") ~default:"" in
        let message =
          (if message = "" then "" else message ^ "\n") ^ unavailable_image_text
        in
        json_pointer_set event "/message" (J.String message)
  | _ -> event

let replace_unavailable_in_turn_item u item =
  match J.opt_string item "type" with
  | Some "UserMessage" ->
      let content =
        List.map
          (fun part ->
            if
              J.opt_string part "type" = Some "image"
              && (match J.opt_string part "image_url" with
                  | Some url -> unavailable_images_contains u url
                  | None -> false)
            then
              J.obj
                [ ("type", J.some (J.String "text"));
                  ("text", J.some (J.String unavailable_image_text));
                  ("text_elements", J.some (J.Array [])) ]
            else part)
          (J.array_or item "content")
      in
      json_pointer_set item "/content" (J.Array content)
  | Some "FunctionCallOutput" -> (
      match J.find "output" item with
      | Some (J.Array parts) ->
          let parts =
            List.map
              (fun part ->
                if
                  J.opt_string part "type" = Some "input_image"
                  && (match J.opt_string part "image_url" with
                      | Some url -> unavailable_images_contains u url
                      | None -> false)
                then
                  J.obj
                    [ ("type", J.some (J.String "input_text"));
                      ("text", J.some (J.String unavailable_image_text)) ]
                else part)
              parts
          in
          json_pointer_set item "/output" (J.Array parts)
      | _ -> item)
  | Some "DynamicToolCall" ->
      let parts =
        List.map
          (fun part ->
            if
              J.opt_string part "type" = Some "inputImage"
              && (match J.opt_string part "imageUrl" with
                  | Some url -> unavailable_images_contains u url
                  | None -> false)
            then
              J.obj
                [ ("type", J.some (J.String "inputText"));
                  ("text", J.some (J.String unavailable_image_text)) ]
            else part)
          (J.array_or item "content_items")
      in
      json_pointer_set item "/content_items" (J.Array parts)
  | Some "ImageGeneration" ->
      (match J.opt_string item "result" with
       | Some result when unavailable_images_contains u result ->
           json_pointer_set item "/result" (J.String "")
       | _ -> item)
  | Some "Extension" when J.opt_string item "kind" = Some "image_gen.generation" ->
      (match J.opt_string item "result" with
       | Some result when unavailable_images_contains u result ->
           json_pointer_set item "/result" (J.String "")
       | _ -> item)
  | _ -> item

let replace_unavailable_in_event u event =
  match J.opt_string event "type" with
  | Some "user_message" -> replace_unavailable_in_user_event u event
  | Some "image_generation_end" ->
      (match J.opt_string event "result" with
       | Some result when unavailable_images_contains u result ->
           json_pointer_set event "/result" (J.String "")
       | _ -> event)
  | Some ("item_started" | "item_completed") -> (
      match J.find "item" event with
      | Some item ->
          json_pointer_set event "/item" (replace_unavailable_in_turn_item u item)
      | None -> event)
  | Some "raw_response_item" -> (
      match J.find "item" event with
      | Some item ->
          json_pointer_set event "/item"
            (replace_unavailable_in_response_item u "" item)
      | None -> event)
  | _ -> event

let replace_unavailable_in_rollout_item u item_json =
  if unavailable_images_empty u then item_json
  else
    match (J.opt_string item_json "type", J.find "payload" item_json) with
    | Some "response_item", Some payload ->
        let payload, metadata =
          replace_unavailable_in_envelope u payload
            (J.find "metadata" item_json)
        in
        let out = json_pointer_set item_json "/payload" payload in
        (match metadata with
         | Some meta -> json_pointer_set out "/metadata" meta
         | None -> out)
    | Some "compacted", Some payload ->
        let replacement = J.array_or payload "replacement_history" in
        let metadata = J.array_or payload "replacement_history_metadata" in
        let pairs =
          List.mapi
            (fun i entry ->
              replace_unavailable_in_envelope u entry
                (if i < List.length metadata then Some (List.nth metadata i)
                 else None))
            replacement
        in
        let payload =
          json_pointer_set payload "/replacement_history"
            (J.Array (List.map fst pairs))
        in
        let payload =
          if metadata = [] then payload
          else
            json_pointer_set payload "/replacement_history_metadata"
              (J.Array
                 (List.map
                    (fun (_, m) -> Option.value m ~default:J.Null)
                    pairs))
        in
        let guardian =
          List.map
            (fun entry ->
              let item, meta =
                replace_unavailable_in_envelope u entry
                  (J.find "guardian_metadata" entry)
              in
              match meta with
              | Some m -> json_pointer_set item "/guardian_metadata" m
              | None -> item)
            (J.array_or payload "guardian_history")
        in
        let payload =
          if guardian = [] then payload
          else json_pointer_set payload "/guardian_history" (J.Array guardian)
        in
        json_pointer_set item_json "/payload" payload
    | Some "event_msg", Some payload ->
        json_pointer_set item_json "/payload"
          (replace_unavailable_in_event u payload)
    | _ -> item_json

(* ---- zstd frame semantics (round 4) --------------------------------
   Upstream: compression.rs encode_zstd_to_writer/verify_zstd,
   seekable_reader.rs rollout_contains_prefix (first-frame content
   size is a lower bound; header at most 18 bytes),
   compression/read_diagnostics.rs (first 18 header bytes retained,
   first_frame_content_bytes, one failure report per minute),
   compression/read_metrics.rs + error_metrics.rs (bounded failure
   labels, exact zstd message classification).
   Frame format: zstd frame header (magic 0xFD2FB528, skippable
   0x184D2A50-5F), Frame_Header_Descriptor FCS flag / single-segment /
   checksum / dictID fields, Window_Descriptor. This is the
   get_frame_content_size surface; block decoding stays with the
   system zstd child (no ococ zstd code to reuse). *)

let zstd_magic = "\x28\xb5\x2f\xfd"
let zstd_frame_header_max_bytes = 18

type zstd_frame_header = {
  zfh_skippable : bool;
  zfh_frame_content_size : int64 option;
  zfh_window_size : int64 option;
  zfh_dictionary_id : int64;
  zfh_content_checksum : bool;
  zfh_single_segment : bool;
  zfh_header_len : int;
}

let zstd_le_int data offset len =
  let acc = ref 0L in
  for i = len - 1 downto 0 do
    acc :=
      Int64.logor (Int64.shift_left !acc 8)
        (Int64.of_int (Char.code data.[offset + i]))
  done;
  !acc

(* ZSTD_getFrameContentSize: Ok (Some n) known, Ok None unknown,
   Error msg for invalid/truncated header *)
let zstd_parse_frame_header data =
  let n = String.length data in
  if n < 4 then Error "Unknown frame descriptor"
  else
    let magic = zstd_le_int data 0 4 in
    if magic >= 0x184D2A50L && magic <= 0x184D2A5FL then begin
      if n < 8 then Error "Unknown frame descriptor"
      else
        Ok
          {
            zfh_skippable = true;
            zfh_frame_content_size = Some 0L;
            zfh_window_size = None;
            zfh_dictionary_id = 0L;
            zfh_content_checksum = false;
            zfh_single_segment = false;
            zfh_header_len = 8;
          }
    end
    else if magic <> 0xFD2FB528L then Error "Unknown frame descriptor"
    else if n < 5 then Error "Unknown frame descriptor"
    else begin
      let descriptor = Char.code data.[4] in
      if descriptor land 0x08 <> 0 then
        (* Frame_Header_Descriptor reserved bit must be zero *)
        Error "Unknown frame descriptor"
      else
      let fcs_flag = descriptor lsr 6 in
      let single_segment = descriptor land 0x20 <> 0 in
      let checksum = descriptor land 0x04 <> 0 in
      let dict_id_flag = descriptor land 0x03 in
      let dict_id_len = match dict_id_flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4 in
      let fcs_len =
        match fcs_flag with
        | 0 -> if single_segment then 1 else 0
        | 1 -> 2
        | 2 -> 4
        | _ -> 8
      in
      let window_len = if single_segment then 0 else 1 in
      let header_len = 5 + window_len + dict_id_len + fcs_len in
      if n < header_len then Error "Unknown frame descriptor"
      else begin
        let window_size =
          if single_segment then None
          else begin
            let wd = Char.code data.[5] in
            let exponent = wd lsr 3 and mantissa = wd land 7 in
            let window_log = 10 + exponent in
            let window_base = Int64.shift_left 1L window_log in
            let window_add =
              Int64.shift_right
                (Int64.mul window_base (Int64.of_int mantissa)) 3
            in
            Some (Int64.add window_base window_add)
          end
        in
        let dict_offset = 5 + window_len in
        let dictionary_id = zstd_le_int data dict_offset dict_id_len in
        let fcs_offset = dict_offset + dict_id_len in
        let frame_content_size =
          if fcs_len = 0 then None
          else
            let raw = zstd_le_int data fcs_offset fcs_len in
            (* FCS_Field_Size=2 stores size-256 *)
            Some (if fcs_len = 2 then Int64.add raw 256L else raw)
        in
        let window_size =
          match (window_size, frame_content_size) with
          | None, Some size -> Some size (* single segment: window = FCS *)
          | w, _ -> w
        in
        Ok
          {
            zfh_skippable = false;
            zfh_frame_content_size = frame_content_size;
            zfh_window_size = window_size;
            zfh_dictionary_id = dictionary_id;
            zfh_content_checksum = checksum;
            zfh_single_segment = single_segment;
            zfh_header_len = header_len;
          }
      end
    end

let zstd_get_frame_content_size data =
  match zstd_parse_frame_header data with
  | Ok header -> Ok header.zfh_frame_content_size
  | Error e -> Error e

(* seekable_reader rollout_contains_prefix(path, end_byte_offset):
   known first-frame size is a lower bound even for concatenated
   frames; otherwise decode up to the bound *)
let rollout_contains_prefix_bytes path end_byte_offset is_cancelled =
  if is_cancelled () then Error rollout_read_cancelled_msg
  else
    match existing_rollout_path path with
    | None -> Error ("rollout not found: " ^ path)
    | Some p ->
        if not (is_compressed_path p) then
          Ok (end_byte_offset <= Int64.of_int (String.length (read_file_bytes p)))
        else begin
          let data = read_file_bytes p in
          let header =
            String.sub data 0 (min zstd_frame_header_max_bytes (String.length data))
          in
          match zstd_get_frame_content_size header with
          | Ok (Some size) when end_byte_offset <= size -> Ok true
          | _ -> (
              match zstd_decompress data with
              | Error e -> Error e
              | Ok plain ->
                  if is_cancelled () then Error rollout_read_cancelled_msg
                  else Ok (end_byte_offset <= Int64.of_int (String.length plain)))
        end

(* read_metrics.rs zstd message classification, verbatim table *)
let zstd_failure_reason message =
  match message with
  | "Unknown frame descriptor" -> "zstd_invalid_frame"
  | "Data corruption detected"
  | "Header of Literals' block doesn't respect format specification" ->
      "zstd_corrupt_block"
  | "Restored data doesn't match checksum" -> "zstd_checksum"
  | "Frame requires too much memory for decoding"
  | "Allocation error : not enough memory" -> "zstd_resource_limit"
  | "Version not supported" | "Unsupported frame parameter" ->
      "zstd_unsupported_frame"
  | "Dictionary is corrupted" | "Dictionary mismatch" -> "zstd_dictionary"
  | _ -> "stream_error"

(* error_metrics.rs error_kind labels *)
let io_error_kind_label = function
  | Unix.ENOENT -> "not_found"
  | Unix.EACCES | Unix.EPERM -> "permission_denied"
  | Unix.EEXIST -> "already_exists"
  | Unix.EINVAL -> "invalid_input"
  | Unix.ETIMEDOUT -> "timed_out"
  | Unix.EINTR -> "interrupted"
  | Unix.ENOSPC -> "storage_full"
  | Unix.EROFS -> "read_only_filesystem"
  | Unix.ENOTDIR -> "not_a_directory"
  | Unix.EISDIR -> "is_a_directory"
  | _ -> "other"

type read_failure_source = Read_stream | Read_reader_busy | Read_task_join

type read_failure = {
  rf_stage : string;
  rf_error_kind : string;
  rf_reason : string;
  rf_read_progress : string;
}

type read_metrics = {
  rm_format : string;
  rm_reached_eof : bool;
  rm_duration_ms : int64;
  rm_read_any_line : bool;
  rm_failure : read_failure option;
}

let read_metrics_default =
  {
    rm_format = "unknown";
    rm_reached_eof = false;
    rm_duration_ms = 0L;
    rm_read_any_line = false;
    rm_failure = None;
  }

(* first failure wins; zstd classification only for Other-kind stream
   errors on zstd format, exact messages only *)
let read_metrics_failed metrics ~stage ~source ~error_kind ~os_error ~message =
  match metrics.rm_failure with
  | Some _ -> metrics
  | None ->
      let reason =
        match source with
        | Read_reader_busy -> "reader_busy"
        | Read_task_join -> "task_join"
        | Read_stream when os_error -> "os_error"
        | Read_stream when metrics.rm_format = "zstd" && error_kind = "other" ->
            zstd_failure_reason message
        | Read_stream -> "stream_error"
      in
      {
        metrics with
        rm_failure =
          Some
            {
              rf_stage = stage;
              rf_error_kind = error_kind;
              rf_reason = reason;
              rf_read_progress =
                (if metrics.rm_read_any_line then "after_first_line"
                 else "before_first_line");
            };
      }

let read_metrics_outcome_tags metrics =
  match metrics.rm_failure with
  | Some f -> ("failed", f.rf_stage, f.rf_error_kind, f.rf_reason, f.rf_read_progress)
  | None when metrics.rm_reached_eof -> ("eof", "none", "none", "none", "none")
  | None -> ("partial", "none", "none", "none", "none")

let read_metric_counter = "codex.rollout_compression.read"
let read_metric_duration = "codex.rollout_compression.read.io_duration_ms"

(* read_diagnostics.rs FailureDetails + one report per minute *)
type diagnostic_failure_details = {
  dfd_compressed_bytes : int64 option;
  dfd_first_frame_content_bytes : int64 option;
  dfd_decoded_bytes : int64;
  dfd_file_changed : bool option;
}

let diagnostic_failure_details ~header ~compressed_bytes ~decoded_bytes
    ~opened_len_mtime ~current_len_mtime =
  {
    dfd_compressed_bytes = compressed_bytes;
    dfd_first_frame_content_bytes =
      (match zstd_get_frame_content_size header with
       | Ok size -> size
       | Error _ -> None);
    dfd_decoded_bytes = decoded_bytes;
    dfd_file_changed =
      (match (opened_len_mtime, current_len_mtime) with
       | Some (len_before, mtime_before), Some (len_after, mtime_after) ->
           Some (len_before <> len_after || mtime_before <> mtime_after)
       | _ -> None);
  }

let diagnostic_report_interval_secs = 60.0
let diagnostic_last_report : float option ref = ref None

let diagnostic_should_report now =
  match !diagnostic_last_report with
  | Some last when now -. last < diagnostic_report_interval_secs -> false
  | _ ->
      diagnostic_last_report := Some now;
      true
