(* Completeness round (2026-12-24): Unmapped_name pub fns of
   rollout compression/list/list_files/reverse_jsonl_scanner/
   rollout_reference_index/search/session_index/state_db/
   writer_lock + lib/config entry points, semantic 1:1.
   Filesystem state enters as path lists / existence predicates;
   async scans are the same folds over the supplied inventory.
   Reuse: Codex_rollout_filesystem path rules, Codex_json. *)

open Codex_pubfn_residual_values
module J = Codex_json
module Fs = Codex_rollout_filesystem

let sessions_subdir = "sessions"
let archived_sessions_subdir = "archived_sessions"
let max_scan_files = 10000

(* compression/path_metadata.rs existing_rollout_with_metadata_sync:
   first of [plain, compressed] that is an existing file. *)
let existing_rollout_with_metadata_sync ~metadata_of path =
  let plain = Fs.plain_rollout_path path in
  let compressed = Fs.compressed_rollout_path plain in
  List.find_map
    (fun candidate ->
      match metadata_of candidate with
      | Some metadata when bool_field_or metadata "is_file" false ->
          Some (candidate, metadata)
      | _ -> None)
    [ plain; compressed ]

(* compression.rs existing_rollout_with_metadata (spawn_blocking
   wrapper; join failure flattens to None) *)
let existing_rollout_with_metadata ~metadata_of path =
  existing_rollout_with_metadata_sync ~metadata_of path

(* compression.rs file_modified_time *)
let file_modified_time ~metadata_of path =
  match existing_rollout_with_metadata ~metadata_of path with
  | Some (_, metadata) -> int_field metadata "modified_ms"
  | None -> None

(* compression.rs open_bounded_rollout_line_reader =
   open_line_reader(path, Some(max_bytes)) *)
let open_bounded_rollout_line_reader ~open_line_reader path max_bytes =
  open_line_reader path (Some max_bytes)

(* compression.rs materialize_rollout_for_append_blocking:
   plain exists -> plain_exists; compressed missing -> missing;
   else decode to temp, copy metadata, publish noclobber, remove
   source; stage names and metric outcomes verbatim.  The decode
   step is the caller's [decode] (zstd in production). *)
let materialize_rollout_for_append_blocking ~exists ~decode ~record_metric
    path =
  let plain_path = Fs.plain_rollout_path path in
  if exists plain_path then begin
    record_metric "materialize" "plain_exists";
    ok plain_path
  end
  else
    let compressed_path = Fs.compressed_rollout_path plain_path in
    if not (exists compressed_path) then begin
      record_metric "materialize" "missing";
      ok plain_path
    end
    else
      match decode ~stage:"decode_and_write" compressed_path plain_path with
      | Error e ->
          record_metric "materialize_duration" "failed";
          Error e
      | Ok () ->
          record_metric "materialize" "decompressed";
          record_metric "materialize_duration" "decompressed";
          ok plain_path

(* compression.rs RolloutFile accessors.  RolloutFile record:
   {path, plain_file_name}. *)
let plain_file_name file = str_field_or file "plain_file_name" ""

let is_compressed file =
  Fs.is_compressed_path (str_field_or file "path" "")

let into_path file = str_field_or file "path" ""

(* compression.rs metrics::{file_duration, materialize_duration,
   duration_histogram}; no global metrics client -> no-op. *)
let duration_histogram ~metrics name duration_ms tags =
  match metrics with
  | None -> ()
  | Some record -> record name duration_ms tags

let file_duration ~metrics trigger outcome duration_ms =
  duration_histogram ~metrics
    "codex.rollout_compression.file.duration_ms" duration_ms
    [ ("outcome", outcome); ("trigger", trigger) ]

let materialize_duration ~metrics outcome duration_ms =
  duration_histogram ~metrics
    "codex.rollout_compression.materialize.duration_ms" duration_ms
    [ ("outcome", outcome) ]

(* compression/path.rs should_skip_compressed_sibling *)
let should_skip_compressed_sibling ~exists path =
  Fs.is_compressed_path path && exists (Fs.plain_rollout_path path)

(* compression/blocking_reader.rs scan_lines: run the consumer
   over measured lines; a worker join failure is recorded as a
   read/TaskJoin failure and surfaced as io::Error::other. *)
let scan_lines ~run lines metrics scan =
  match run (fun () -> scan lines) with
  | Ok result -> result
  | Error join_error ->
      metrics "read" "task_join" join_error;
      Error join_error

(* config.rs RolloutConfig::from_view *)
let from_view view =
  vobj
    [ ("codex_home", vstr_opt (str_field view "codex_home"));
      ( "sqlite",
        match field view "sqlite" with Some s -> s | None -> vnull );
      ("cwd", vstr_opt (str_field view "cwd"));
      ("model_provider_id", vstr_opt (str_field view "model_provider_id"));
      ( "generate_memories",
        vb (bool_field_or view "generate_memories" false) ) ]

(* lib.rs parse_rollout_line_bytes: JSON value then
   decode_rollout_line (shape: {timestamp,type,payload} or a bare
   item); parse errors propagate. *)
let parse_rollout_line_bytes bytes =
  try
    let value = J.of_string bytes in
    match value with
    | J.Object _ -> ok value
    | _ -> Error "rollout line is not an object"
  with J.Parse_error msg -> Error msg

(* lib.rs materialize_rollout_for_reference =
   materialize_rollout_for_append(path, writer_lock=None) *)
let materialize_rollout_for_reference ~materialize path =
  materialize path None

(* list.rs read_thread_item_from_rollout: build_thread_item with
   empty allowed sources, attached threads included, preview
   required. *)
let read_thread_item_from_rollout ~build_thread_item path =
  build_thread_item path
    (vobj
       [ ("allowed_sources", vl []);
         ("provider_matcher", vnull);
         ("cwd_filters", vnull);
         ("include_attached_threads", vb true);
         ("updated_at", vnull);
         ("preview_filter", vs "require_preview") ])

(* list.rs read_session_meta_line *)
let read_session_meta_line ~open_line_reader ~read_session_meta_from_lines
    path =
  match open_line_reader path with
  | Error e -> Error e
  | Ok lines -> read_session_meta_from_lines path lines

(* list.rs find_rollout_path_by_rollout_id_excluding: sessions
   first, then archived_sessions. *)
let find_rollout_path_by_rollout_id_excluding
    ~find_from_filenames codex_home rollout_id excluded_canonical_path =
  let rec go = function
    | [] -> ok None
    | subdir :: rest -> (
        match
          find_from_filenames (join_path codex_home subdir) rollout_id
            excluded_canonical_path
        with
        | Error e -> Error e
        | Ok (Some _ as found) -> ok found
        | Ok None -> go rest)
  in
  go [ sessions_subdir; archived_sessions_subdir ]

(* list_files.rs collect_dirs_desc / collect_rollout_day_files:
   async wrappers over the sync scans (cancellation checked by
   the scan).  Inventory entries are (name, path); parse maps a
   directory name to its sort key. *)
let collect_dirs_desc ~entries_of ~cancelled parent parse =
  if cancelled () then Error "rollout scan cancelled"
  else
    let dirs =
      List.filter_map
        (fun (name, path) ->
          match parse name with
          | Some key -> Some (key, path)
          | None -> None)
        (entries_of parent)
    in
    ok
      (List.sort (fun (a, _) (b, _) -> compare b a) dirs)

let rollout_file_key name =
  (* rollout-<timestamp>-<uuid>.jsonl[.zst] -> (timestamp, uuid) *)
  let plain =
    match strip_suffix name ".zst" with Some p -> p | None -> name
  in
  if starts_with plain "rollout-" && ends_with plain ".jsonl" then
    let stem =
      String.sub plain 8 (String.length plain - 8 - 6)
    in
    if String.length stem > 37 then
      Some
        ( String.sub stem 0 (String.length stem - 37),
          String.sub stem (String.length stem - 36) 36 )
    else None
  else None

let collect_rollout_day_files ~entries_of ~cancelled day_path =
  if cancelled () then Error "rollout scan cancelled"
  else
    ok
      (List.filter_map
         (fun (name, path) ->
           match rollout_file_key name with
           | Some (ts, uuid) -> Some (ts, uuid, path)
           | None -> None)
         (entries_of day_path))

(* list_files.rs collect_flat_rollout_files: sync scan, cancel
   check, sort by (timestamp, id) descending. *)
let collect_flat_rollout_files ~collect_sync ~cancelled root
    scanned_files =
  let result, scanned = collect_sync root scanned_files in
  match result with
  | Error e -> (Error e, scanned)
  | Ok files ->
      if cancelled () then (Error "rollout scan cancelled", scanned)
      else
        ( ok
            (List.sort
               (fun (ts_a, id_a, _) (ts_b, id_b, _) ->
                 compare (ts_b, id_b) (ts_a, id_a))
               files),
          scanned )

(* list_files.rs collect_files_by_updated_at: year/month/day
   descending walk, MAX_SCAN_FILES cap, candidate per file. *)
let collect_files_by_updated_at ~entries_of ~cancelled
    ~thread_candidate root scanned_files =
  let scanned = ref scanned_files in
  let candidates = ref [] in
  let parse_int s = int_of_string_opt s in
  let dirs parent =
    match collect_dirs_desc ~entries_of ~cancelled parent parse_int with
    | Ok ds -> ds
    | Error _ -> []
  in
  let stop = ref false in
  List.iter
    (fun (_, year_path) ->
      if not !stop then
        if !scanned >= max_scan_files then stop := true
        else
          List.iter
            (fun (_, month_path) ->
              if not !stop then
                if !scanned >= max_scan_files then stop := true
                else
                  List.iter
                    (fun (_, day_path) ->
                      if not !stop then
                        if !scanned >= max_scan_files then stop := true
                        else
                          match
                            collect_rollout_day_files ~entries_of
                              ~cancelled day_path
                          with
                          | Error _ -> stop := true
                          | Ok files ->
                              List.iter
                                (fun (_, id, path) ->
                                  if not !stop then begin
                                    incr scanned;
                                    if !scanned > max_scan_files then
                                      stop := true
                                    else
                                      candidates :=
                                        thread_candidate path id
                                        :: !candidates
                                  end)
                                files)
                    (dirs month_path))
            (dirs year_path))
    (dirs root);
  if cancelled () then (Error "rollout scan cancelled", !scanned)
  else (ok (List.rev !candidates), !scanned)

(* list_files.rs collect_flat_files_by_updated_at *)
let collect_flat_files_by_updated_at ~collect_sync ~cancelled
    ~thread_candidate root scanned_files =
  let result, scanned = collect_sync root scanned_files in
  match result with
  | Error e -> (Error e, scanned)
  | Ok files ->
      if cancelled () then (Error "rollout scan cancelled", scanned)
      else
        ( ok
            (List.map
               (fun (_, id, path) -> thread_candidate path id)
               files),
          scanned )

(* reverse_jsonl_scanner.rs ReverseJsonlScanner::new_at /
   scan_next / scan_next_rollout_line / scan_next_model_context_item.
   Scanner record: {content, next_chunk_end, chunk_position,
   max_record_bytes, discarding_oversized_record}. *)
let new_at content end_byte_offset =
  let file_len = String.length content in
  if end_byte_offset > file_len then
    Error "reverse JSONL scan end is past the file"
  else
    ok
      (vobj
         [ ("content", vs content);
           ("next_chunk_end", vi end_byte_offset);
           ("chunk_position", vi 0);
           ("record_reversed", vs "");
           ("max_record_bytes", vnull);
           ("discarding_oversized_record", vb false) ])

(* scan_next_with core: previous non-empty line before
   next_chunk_end, parsed by [parse]; outcome is
   {kind:parsed,value} | {kind:skipped} | None at start. *)
let scan_next_with scanner parse =
  let content = str_field_or scanner "content" "" in
  let end_offset =
    min (int_field_or scanner "next_chunk_end" 0) (String.length content)
  in
  let rec find_line_end i =
    if i <= 0 then 0
    else if content.[i - 1] = '\n' then i - 1
    else find_line_end (i - 1)
  in
  let rec previous e =
    if e <= 0 then None
    else
      let start =
        let rec back i =
          if i <= 0 then 0
          else if content.[i - 1] = '\n' then i
          else back (i - 1)
        in
        back e
      in
      let line = String.sub content start (e - start) in
      if trim line = "" then previous (find_line_end start)
      else Some (start, line)
  in
  match previous end_offset with
  | None -> (scanner, ok None)
  | Some (start, line) ->
      let scanner = set_field scanner "next_chunk_end" (vi start) in
      (match parse line with
       | Ok value ->
           ( scanner,
             ok (Some (vobj [ ("kind", vs "parsed"); ("value", value) ]))
           )
       | Error _ ->
           (scanner, ok (Some (vobj [ ("kind", vs "skipped") ]))))

let scan_next scanner =
  scan_next_with scanner (fun line ->
      try ok (J.of_string line)
      with J.Parse_error msg -> Error msg)

let scan_next_rollout_line scanner =
  scan_next_with scanner parse_rollout_line_bytes

let scan_next_model_context_item ~parse_model_context_line scanner =
  scan_next_with scanner parse_model_context_line

(* rollout_reference_index.rs scan_unarchived /
   scan_unarchived_threads / scan_archived_threads /
   reference_count / external_attached_child / rollouts_for_thread.
   Index record: {reference_counts_by_rollout:{id:count},
   rollouts_by_id:{rollout_id:{thread_id,path,
   attached_to_thread_id}}}. *)
let scan_unarchived ~scan_paths codex_home =
  scan_paths [ join_path codex_home sessions_subdir ] None

let scan_unarchived_threads ~scan_paths codex_home thread_ids =
  scan_paths [ join_path codex_home sessions_subdir ] (Some thread_ids)

let scan_archived_threads ~scan_paths codex_home thread_ids =
  scan_paths
    [ join_path codex_home archived_sessions_subdir ]
    (Some thread_ids)

let reference_count index rollout_id =
  match opt_field index "reference_counts_by_rollout" with
  | Some counts -> int_field_or counts rollout_id 0
  | None -> 0

let rollouts_by_id index =
  match opt_field index "rollouts_by_id" with
  | Some (J.Object entries) -> entries
  | _ -> []

let external_attached_child index thread_ids =
  List.find_map
    (fun (_, rollout) ->
      match str_field rollout "attached_to_thread_id" with
      | Some parent
        when List.mem parent thread_ids
             && not
                  (List.mem
                     (str_field_or rollout "thread_id" "")
                     thread_ids) ->
          str_field rollout "thread_id"
      | _ -> None)
    (rollouts_by_id index)

let rollouts_for_thread index thread_id =
  List.filter_map
    (fun (rollout_id, rollout) ->
      if str_field rollout "thread_id" = Some thread_id then
        Some (rollout_id, str_field_or rollout "path" "")
      else None)
    (rollouts_by_id index)

(* search.rs search_rollout_paths = search_rollout_matches *)
let search_rollout_paths ~search_rollout_matches rg_command codex_home
    archived search_term =
  search_rollout_matches rg_command codex_home archived search_term

(* search.rs search_rollout_matches_with_progress: ripgrep plain
   scan (fallback plain scan on None), then compressed scan,
   union; cancellation at each stage. *)
let search_rollout_matches_with_progress ~ripgrep ~scan_plain
    ~scan_compressed ~cancelled rg_command codex_home archived
    search_term progress =
  let root =
    join_path codex_home
      (if archived then archived_sessions_subdir else sessions_subdir)
  in
  let json_search_term = J.to_string (vs search_term) in
  let json_search_term =
    String.sub json_search_term 1 (String.length json_search_term - 2)
  in
  match ripgrep rg_command root json_search_term progress with
  | Error e -> Error e
  | Ok plain -> (
      let plain_result =
        match plain with
        | Some paths -> ok paths
        | None ->
            if cancelled () then Error "rollout search cancelled"
            else scan_plain root json_search_term progress
      in
      match plain_result with
      | Error e -> Error e
      | Ok matches ->
          if cancelled () then Error "rollout search cancelled"
          else
            (match scan_compressed root search_term progress with
             | Error e -> Error e
             | Ok compressed ->
                 ok (dedup_sorted (matches @ compressed))))

(* search/compressed.rs scan_compressed_rollout_matches: walk
   dirs, keep compressed rollout files, 4 workers over chunks,
   first_match per path, plain logical path reported. *)
let scan_compressed_rollout_matches ~entries_of ~first_match
    ~report_candidate root search_term progress =
  let rec walk dirs acc =
    match dirs with
    | [] -> acc
    | dir :: rest ->
        let entries = entries_of dir in
        let subdirs, files =
          List.partition
            (fun (_, _, is_dir) -> is_dir)
            entries
        in
        let compressed =
          List.filter_map
            (fun (_, path, _) ->
              if Fs.is_compressed_path path then Some path else None)
            files
        in
        walk
          (List.map (fun (_, p, _) -> p) subdirs @ rest)
          (acc @ compressed)
  in
  let paths = walk [ root ] [] in
  if paths = [] then ok []
  else
    let workers = 4 in
    let chunk_size =
      max 1 ((List.length paths + workers - 1) / workers)
    in
    let matches =
      List.concat_map
        (fun batch ->
          List.filter_map
            (fun path ->
              match first_match search_term path with
              | Ok (Some _) ->
                  let logical = Fs.plain_rollout_path path in
                  report_candidate progress logical;
                  Some logical
              | Ok None -> None
              | Error _ -> None)
            batch)
        (chunks chunk_size paths)
    in
    ok (dedup_sorted matches)

(* search/snippet_matcher.rs RolloutSnippetMatcher::first_match *)
let first_match ~open_line_reader ~content_match_snippet
    json_search_term search_term path =
  match open_line_reader path with
  | Error e -> Error e
  | Ok lines ->
      ok
        (List.find_map
           (fun line ->
             if contains_sub line json_search_term then
               content_match_snippet line search_term
             else None)
           lines)

(* session_index.rs find_thread_name_entries_by_ids: reverse
   scan, first nonempty name per id wins (latest usable). *)
let find_thread_name_entries_by_ids ~index_exists ~entries_reversed
    _codex_home thread_ids =
  if thread_ids = [] then ok []
  else if not (index_exists ()) then ok []
  else
    let remaining = ref thread_ids in
    let names = ref [] in
    List.iter
      (fun entry ->
        if !remaining <> [] then
          let name = trim (str_field_or entry "thread_name" "") in
          let id = str_field_or entry "id" "" in
          if name <> "" && List.mem id !remaining then begin
            remaining := List.filter (fun x -> x <> id) !remaining;
            names := (id, entry) :: !names
          end)
      (entries_reversed ());
    ok (List.rev !names)

(* session_index.rs find_thread_meta_candidates_by_name_str /
   find_thread_meta_by_name_str *)
let find_thread_meta_candidates_by_name_str ~index_exists
    ~stream_ids_by_name ~resolve_candidate _codex_home name
    allowed_sources allowed_model_providers =
  if trim name = "" then ok []
  else if not (index_exists ()) then ok []
  else
    let candidates =
      List.filter_map
        (fun thread_id ->
          match resolve_candidate thread_id with
          | Some (modified, path, session_meta) ->
              let meta =
                match opt_field session_meta "meta" with
                | Some m -> m
                | None -> session_meta
              in
              if bool_field_or meta "attached_thread" false then None
              else if
                allowed_sources <> []
                && not
                     (List.mem
                        (match field meta "source" with
                         | Some (J.String s) -> s
                         | _ -> "")
                        allowed_sources)
              then None
              else if
                match str_field meta "model_provider" with
                | Some provider ->
                    allowed_model_providers <> []
                    && not (List.mem provider allowed_model_providers)
                | None -> false
              then None
              else Some (modified, path, session_meta)
          | None -> None)
        (stream_ids_by_name name)
    in
    ok
      (List.map
         (fun (_, path, meta) -> (path, meta))
         (List.sort
            (fun (a, _, _) (b, _, _) -> compare b a)
            candidates))

let find_thread_meta_by_name_str ~find_candidates codex_home name
    state_db_ctx =
  match find_candidates codex_home name state_db_ctx [] [] with
  | Error e -> Error e
  | Ok [] -> ok None
  | Ok (first :: _) -> ok (Some first)

(* state_db.rs get_state_db / sqlite_telemetry_recorder /
   read_repair_rollout_path *)
let get_state_db ~state_db_path ~exists ~init ~require_backfill_complete
    ~record_fallback config =
  let state_path = state_db_path config in
  if not (exists state_path) then begin
    record_fallback "get_state_db" "db_unavailable";
    None
  end
  else
    match init config with
    | Error _ ->
        record_fallback "get_state_db" "db_error";
        None
    | Ok runtime -> require_backfill_complete runtime config

let sqlite_telemetry_recorder ~recorder metrics originator =
  recorder metrics originator

let read_repair_rollout_path ~get_thread ~repair_moved_archive
    ~normalize_cwd ~upsert_thread ~reconcile_rollout
    ~read_session_meta context thread_id archived_only rollout_path =
  match context with
  | None -> ()
  | Some ctx ->
      let fast_path_done =
        match thread_id with
        | Some id -> (
            match get_thread ctx id with
            | Ok (Some metadata) ->
                if str_field_or metadata "rollout_path" "" <> rollout_path
                then begin
                  if
                    archived_only = Some true
                    && not (is_some_field metadata "archived_at")
                  then
                    ignore
                      (repair_moved_archive ctx metadata rollout_path);
                  true
                end
                else
                  let cwd =
                    normalize_cwd (str_field_or metadata "cwd" "")
                  in
                  let archived_at =
                    match archived_only with
                    | Some true ->
                        Some
                          (match int_field metadata "archived_at" with
                           | Some v -> v
                           | None -> int_field_or metadata "updated_at" 0)
                    | Some false -> None
                    | None -> int_field metadata "archived_at"
                  in
                  if
                    cwd = str_field_or metadata "cwd" ""
                    && archived_at = int_field metadata "archived_at"
                  then true
                  else
                    let repaired =
                      metadata
                      |> fun m -> set_field m "rollout_path" (vs rollout_path)
                      |> fun m -> set_field m "cwd" (vs cwd)
                      |> fun m ->
                      set_field m "archived_at" (vint_opt archived_at)
                    in
                    (match upsert_thread ctx repaired with
                     | Ok () -> true
                     | Error _ -> false)
            | _ -> false)
        | None -> false
      in
      if not fast_path_done then
        let default_provider =
          match read_session_meta rollout_path with
          | Ok meta -> (
              match opt_field meta "meta" with
              | Some m -> str_field_or m "model_provider" ""
              | None -> "")
          | Error _ -> ""
        in
        reconcile_rollout (Some ctx) rollout_path default_provider
          archived_only

(* writer_lock.rs WriterLockCoordinator::try_acquire_for_repair /
   try_acquire_for_publication *)
let try_acquire_for_repair ~open_coordination ~try_lock_shared
    ~acquire_thread_lock thread_id =
  match open_coordination () with
  | Error e -> Error e
  | Ok file -> (
      match try_lock_shared file with
      | Error e -> Error e
      | Ok () -> acquire_thread_lock thread_id file)

let try_acquire_for_publication ~lock_coordination ~open_lock_file
    ~try_lock directory thread_id =
  match lock_coordination () with
  | Error e -> Error e
  | Ok coordination_lock -> (
      let path = join_path directory (thread_id ^ ".lock") in
      match open_lock_file path with
      | Ok file -> (
          match try_lock file with
          | Ok () -> ok (Some coordination_lock)
          | Error "would_block" -> ok None
          | Error e -> Error e)
      | Error "not_found" -> ok (Some coordination_lock)
      | Error e -> Error e)
