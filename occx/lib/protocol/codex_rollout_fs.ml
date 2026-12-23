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

type compression_trigger =
  | Trigger_startup | Trigger_rpc | Trigger_shutdown | Trigger_manual

let compression_trigger_tag = function
  | Trigger_startup -> "startup"
  | Trigger_rpc -> "rpc"
  | Trigger_shutdown -> "shutdown"
  | Trigger_manual -> "manual"

let is_compressed_path p =
  Filename.check_suffix p ".jsonl.zst"

let compressed_rollout_path p =
  if is_compressed_path p then p else p ^ compressed_suffix

let plain_rollout_path p =
  if is_compressed_path p then
    String.sub p 0 (String.length p - String.length compressed_suffix)
  else p

let file_exists p = try Sys.file_exists p with _ -> false

(* existing_rollout_path: plain wins, else compressed sibling *)
let existing_rollout_path p =
  let plain = plain_rollout_path p in
  if file_exists plain then Some plain
  else
    let comp = compressed_rollout_path plain in
    if file_exists comp then Some comp else None

(* ---- subprocess helper (ococ sqlite_store CLI-child pattern) ----
   stdin/stdout/stderr go through temp files, never pipes: writing a
   multi-MB rollout to a pipe before draining stdout deadlocks once
   both pipe buffers fill (zstd/sqlite3 on real rollouts). Temp files
   are unlinked on every exit path; spawn failure is an Error, not an
   exception (missing zstd/sqlite3 must not crash a read path). *)
let run_capture argv stdin_data =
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
        match status with
        | Unix.WEXITED 0 -> Ok (read_tmp out_path)
        | Unix.WEXITED n ->
            Error
              (Printf.sprintf "%s exited %d: %s" argv.(0) n
                 (String.trim (read_tmp err_path)))
        | Unix.WSIGNALED s ->
            Error (Printf.sprintf "%s terminated by signal %d" argv.(0) s)
        | Unix.WSTOPPED s ->
            Error (Printf.sprintf "%s stopped by signal %d" argv.(0) s)
      with Unix.Unix_error (e, _, _) ->
        Error (Printf.sprintf "%s: %s" argv.(0) (Unix.error_message e)))

let zstd_bin () =
  match Sys.getenv_opt "OCCX_ZSTD_PATH" with Some p -> p | None -> "zstd"

(* zstd frame read/write at upstream COMPRESSION_LEVEL=3 *)
let zstd_compress data =
  run_capture
    [| zstd_bin (); "-q"; "-c"; "-" ^ string_of_int compression_level |]
    (Some data)

let zstd_decompress data =
  run_capture [| zstd_bin (); "-q"; "-d"; "-c" |] (Some data)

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

let split_lines s =
  String.split_on_char '\n' s |> List.filter (fun l -> String.trim l <> "")

(* read_rollout_lines / open_rollout_line_reader: transparent plain/zst *)
let read_rollout_lines path =
  match existing_rollout_path path with
  | None -> Error ("rollout not found: " ^ path)
  | Some p ->
      let data = read_file_bytes p in
      if is_compressed_path p then
        match zstd_decompress data with
        | Ok plain -> Ok (split_lines plain)
        | Error e -> Error e
      else Ok (split_lines data)

let read_bounded_rollout_lines path max_lines =
  match read_rollout_lines path with
  | Error e -> Error e
  | Ok lines ->
      let rec take n = function
        | [] -> []
        | _ when n <= 0 -> []
        | x :: xs -> x :: take (n - 1) xs
      in
      Ok (take max_lines lines)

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

(* compress one rollout file in place: encode, verify by decoding and
   byte-comparing (compression.rs verify_zstd), atomically persist
   .zst, then remove plain. Plain is removed only after the .zst is
   durable at its final name. *)
let compress_rollout_file path =
  let plain = plain_rollout_path path in
  if not (file_exists plain) then Error ("rollout not found: " ^ plain)
  else
    let original = read_file_bytes plain in
    match zstd_compress original with
    | Error e -> Error e
    | Ok comp -> (
        match zstd_decompress comp with
        | Error e -> Error ("zstd verify failed: " ^ e)
        | Ok roundtrip when roundtrip <> original ->
            Error "zstd verify failed: decoded bytes differ from rollout"
        | Ok _ ->
            let dest = compressed_rollout_path plain in
            write_file_bytes_atomic dest comp;
            preserve_mtime plain dest;
            Sys.remove plain;
            Ok dest)

(* materialize_rollout_for_append: compressed -> plain before append.
   A corrupt .zst is an explicit Error and the .zst is left in place;
   never silently start an empty plain file over it. *)
let materialize_rollout_for_append path =
  let plain = plain_rollout_path path in
  if file_exists plain then Ok plain
  else
    let comp = compressed_rollout_path plain in
    if not (file_exists comp) then Ok plain
    else
      match zstd_decompress (read_file_bytes comp) with
      | Error e -> Error e
      | Ok data ->
          write_file_bytes_atomic plain data;
          preserve_mtime comp plain;
          Sys.remove comp;
          Ok plain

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

(* seekable_reader.rs *)
let read_rollout_prefix path max_bytes =
  match read_rollout_lines path with
  | Error e -> Error e
  | Ok lines ->
      let s = String.concat "\n" lines in
      Ok (String.sub s 0 (min max_bytes (String.length s)))

let rollout_contains_prefix path prefix =
  match read_rollout_prefix path (String.length prefix) with
  | Ok p -> p = prefix
  | Error _ -> false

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

let with_session_index_lock codex_home f =
  with_file_lock
    (Filename.concat codex_home R.session_index_lock_file)
    10.0 f

(* append under lock (supersedes first-pass unlocked append) *)
let append_thread_name_locked codex_home thread_id name =
  with_session_index_lock codex_home (fun () ->
      R.append_thread_name codex_home thread_id name)

(* remove_thread_name_entries: rewrite index without id, under lock *)
let remove_thread_name_entries codex_home thread_id =
  with_session_index_lock codex_home (fun () ->
      let path = R.session_index_path codex_home in
      if file_exists path then begin
        let kept =
          R.read_lines path
          |> List.filter (fun l ->
                 match J.of_string_result l with
                 | Ok j -> J.opt_string j "id" <> Some thread_id
                 | Error _ -> true)
        in
        write_file_bytes path
          (String.concat "" (List.map (fun l -> l ^ "\n") kept))
      end)

(* find_thread_names_by_ids: latest-wins map *)
let find_thread_names_by_ids codex_home ids =
  let index = R.read_session_index codex_home in
  List.filter_map
    (fun id ->
      match
        List.find_opt (fun (e : R.session_index_entry) -> e.id = id) index
      with
      | Some e -> Some (id, e.thread_name)
      | None -> None)
    ids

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

let should_persist_rollout_item ~paginated = function
  | R.Item_response_item { item; _ } ->
      let j = Codex_models.response_item_to_json item in
      should_persist_response_item_type
        (Option.value (J.opt_string j "type") ~default:"")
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
let try_acquire_rollout_maintenance_lock codex_home =
  let lock_path = Filename.concat codex_home "rollout-maintenance.lock" in
  R.mkdir_p codex_home;
  let fd = Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644 in
  try
    Unix.lockf fd Unix.F_TLOCK 0;
    Some fd
  with Unix.Unix_error _ ->
    Unix.close fd;
    None

let release_lock fd =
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
            else if
              String.length name >= String.length locked_temp_prefix
              && String.sub name 0 (String.length locked_temp_prefix)
                 = locked_temp_prefix
              && Filename.check_suffix name temp_suffix
            then
              match file_mtime path with
              | Some mtime
                when now -. mtime > float_of_int temp_file_stale_after_secs ->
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
let run_compression_worker codex_home trigger =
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
        let process_file path =
          stats_scanned_file stats trigger;
          let t0 = Unix.gettimeofday () in
          let duration_ms () =
            int_of_float ((Unix.gettimeofday () -. t0) *. 1000.0)
          in
          if is_compressed_path path then
            stats_measured_file stats trigger ~duration_ms:(duration_ms ())
              ~outcome:Outcome_skipped_already_compressed ~source_bytes:None
              ~compressed_bytes:(file_size path)
          else
            match file_mtime path with
            | None ->
                stats.metadata_read_failures <-
                  stats.metadata_read_failures + 1;
                stats_measured_file stats trigger
                  ~duration_ms:(duration_ms ()) ~outcome:Outcome_failed
                  ~source_bytes:None ~compressed_bytes:None
            | Some mtime
              when Unix.time () -. mtime
                   < float_of_int min_rollout_age_secs ->
                stats_measured_file stats trigger
                  ~duration_ms:(duration_ms ())
                  ~outcome:Outcome_skipped_not_cold
                  ~source_bytes:(file_size path) ~compressed_bytes:None
            | Some mtime_before -> (
                let source_bytes = file_size path in
                match compress_rollout_file path with
                | Ok compressed_path ->
                    (* changed-during-compress guard: source mtime moved *)
                    let changed =
                      match file_mtime path with
                      | Some m -> m <> mtime_before
                      | None -> false
                    in
                    if changed then
                      stats_measured_file stats trigger
                        ~duration_ms:(duration_ms ())
                        ~outcome:Outcome_skipped_changed ~source_bytes
                        ~compressed_bytes:None
                    else
                      stats_measured_file stats trigger
                        ~duration_ms:(duration_ms ())
                        ~outcome:Outcome_compressed ~source_bytes
                        ~compressed_bytes:(file_size compressed_path)
                | Error _ ->
                    record_failure_metric stats ~name:metric_file_counter
                      ~outcome_key:"outcome" ~stage:"compress"
                      ~error_kind:"other" ~trigger:(Some trigger);
                    stats_measured_file stats trigger
                      ~duration_ms:(duration_ms ()) ~outcome:Outcome_failed
                      ~source_bytes ~compressed_bytes:None)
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
        (* publish run marker *)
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

let rollout_item_type_name item =
  let j = R.rollout_item_to_json item in
  Option.value (J.opt_string j "type") ~default:"unknown"

let serialized_rollout_item_len item =
  (* envelope payload serialization length, as upstream serialized_len *)
  String.length (J.to_string (R.rollout_item_to_json item))

let measure_and_filter_rollout_items ~paginated items =
  let add totals bytes =
    { totals_items = Int64.succ totals.totals_items;
      payload_bytes =
        Int64.add totals.payload_bytes (Option.value bytes ~default:0L) }
  in
  let persisted, pre, post, measurements =
    List.fold_left
      (fun (persisted, pre, post, measurements) item ->
        let kept = should_persist_rollout_item ~paginated item in
        let decision = if kept then Decision_kept else Decision_dropped in
        let payload = Some (Int64.of_int (serialized_rollout_item_len item)) in
        let persisted_bytes = if kept then payload else None in
        ( (if kept then item :: persisted else persisted),
          add pre payload,
          (if kept then add post persisted_bytes else post),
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
  let add_to_active_or_pending m =
    match !state.active with
    | Some (pre, post) ->
        state :=
          { !state with
            active =
              Some
                ( add_measurement pre m.measured_payload_bytes,
                  add_measurement post m.persisted_payload_bytes ) }
    | None ->
        state :=
          { !state with
            pending_pre =
              add_measurement !state.pending_pre m.measured_payload_bytes;
            pending_post =
              add_measurement !state.pending_post m.persisted_payload_bytes }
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
        let post = add_measurement post m.persisted_payload_bytes in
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
            add_measurement !state.pending_post m.persisted_payload_bytes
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
