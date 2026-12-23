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
   STUB: compression worker scheduling/metrics (compression.rs worker,
   persistence_metrics.rs, sqlite_metrics.rs, read/error metrics) -
   synchronous compress/materialize implemented, background worker +
   telemetry deferred. Image DB externalize/hydrate in
   Codex_state_db. *)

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

type compression_trigger = Trigger_startup | Trigger_shutdown | Trigger_manual

let compression_trigger_tag = function
  | Trigger_startup -> "startup"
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
