(* list.rs + list_files.rs filesystem/DB bodies (round 19),
   executable: get_threads[_in_root] over the nested
   YYYY/MM/DD layout (created visitor walks reverse
   chronological with early stop; updated/recency collects
   then sorts by mtime), read_thread_item_from_rollout,
   read_head_for_summary over a path (base_instructions
   defaults to null, harness metadata omitted),
   find_thread_path_by_id_str[_in_subdir] with the DB-first
   decision flow and read-repair, find_rollout_path_by_
   rollout_id[_excluding], find_rollout_paths_by_rollout_ids
   and prefetch_sibling_rollout_paths. The pure decision
   core stays in Codex_rollout_thread_list; this module is
   the IO body it was transcribed against. Async is its
   synchronous body; the file-search fallback is a plain
   content scan for the thread id. ococ overlap registered
   only: ococ has no codex thread listing; nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module List_core = Codex_rollout_thread_list
module State = Codex_state_db
module Ref_index = Codex_rollout_reference_index
module Reader = Codex_rollout_compression_reader

let interactive_session_sources =
  [ J.String "cli"; J.String "vscode";
    J.Object [ ("custom", J.String "atlas") ];
    J.Object [ ("custom", J.String "chatgpt") ] ]

let file_modified_rfc3339 path =
  match Fs.existing_rollout_path path with
  | None -> None
  | Some existing -> (
      try
        let mtime = (Unix.stat existing).Unix.st_mtime in
        let secs = Int64.of_float mtime in
        let nanos =
          int_of_float ((mtime -. Int64.to_float secs) *. 1e9)
        in
        let ts =
          List_core.truncate_to_millis
            { List_core.ts_secs = secs; ts_nanos = nanos }
        in
        Some (List_core.format_rfc3339 ts)
      with Unix.Unix_error _ -> None)

let build_thread_item_from_path path filters updated_at preview_filter =
  (* build_thread_item streams the head and stops once the
     summary is complete: an invalid tail past the preview is
     never read *)
  match Reader.open_rollout_line_reader path with
  | Error _ -> None
  | Ok reader ->
      let lines = ref [] in
      let summary = ref None in
      let stop = ref false in
      while not !stop do
        match Reader.next_line reader with
        | Ok (Some line) ->
            lines := !lines @ [ line ];
            (match List_core.read_head_summary !lines filters with
             | Ok (Some found) ->
                 summary := Some found;
                 if
                   found.List_core.hs_preview <> None
                   && found.List_core.hs_first_user_message <> None
                 then stop := true
             | Ok None -> stop := true
             | Error _ -> stop := true)
        | Ok None | Error _ -> stop := true
      done;
      (match !summary with
       | None -> None
       | Some summary ->
           List_core.build_thread_item path (Some summary) updated_at
             preview_filter)

let read_thread_item_from_rollout path =
  build_thread_item_from_path path
    { List_core.sf_allowed_sources = [];
      sf_provider_matcher = None;
      sf_cwd_filters = None;
      sf_include_attached_threads = true }
    None List_core.Require_preview

(* read_head_for_summary(path): first HEAD_RECORD_LIMIT
   records; session_meta payloads carry base_instructions
   defaulted to null, response_item payloads drop the
   envelope harness metadata. *)
let read_head_for_summary path =
  match Reader.open_rollout_line_reader path with
  | Error _ -> None
  | Ok reader -> (
      let lines = ref [] in
      let stop = ref false in
      while not !stop && List.length !lines < 210 do
        match Reader.next_line reader with
        | Ok (Some line) -> lines := !lines @ [ line ]
        | Ok None | Error _ -> stop := true
      done;
      let lines = !lines in
      let head = List_core.read_head_for_summary lines in
      Some
        (List.map
           (fun payload ->
             match payload with
             | J.Object fields
               when J.opt_string payload "id" <> None
                    && List.mem_assoc "originator" fields ->
                 if List.mem_assoc "base_instructions" fields then
                   payload
                 else
                   J.Object (fields @ [ ("base_instructions", J.Null) ])
             | _ -> payload)
           head))

(* ---- candidate collection (list_files.rs) ---- *)

let collect_dirs_desc parent =
  match Sys.readdir parent with
  | exception Sys_error _ -> []
  | entries ->
      Array.to_list entries
      |> List.filter_map (fun name ->
             let path = Filename.concat parent name in
             let is_dir =
               try Sys.is_directory path with Sys_error _ -> false
             in
             match int_of_string_opt name with
             | Some value when is_dir -> Some (value, path)
             | _ -> None)
      |> List.sort (fun (a, _) (b, _) -> compare b a)

let collect_rollout_day_files day_path =
  match Sys.readdir day_path with
  | exception Sys_error _ -> []
  | entries ->
      Array.to_list entries
      |> List.filter_map (fun name ->
             let path = Filename.concat day_path name in
             let is_file =
               try (Unix.stat path).Unix.st_kind = Unix.S_REG
               with Unix.Unix_error _ -> false
             in
             if not is_file then None
             else
               match Ref_index.rollout_file_from_path path with
               | None -> None
               | Some (physical, plain_name) -> (
                   match
                     List_core.parse_timestamp_uuid_from_filename
                       plain_name
                   with
                   | Some (ts, id) -> Some (ts, id, physical)
                   | None -> None))
      |> List.sort (fun (ts_a, id_a, _) (ts_b, id_b, _) ->
             match List_core.compare_timestamp ts_b ts_a with
             | 0 -> String.compare id_b id_a
             | c -> c)

(* Walk year/month/day descending, counting scanned files;
   the visitor returns false to break. *)
let walk_rollout_files root scanned visitor =
  let stop = ref false in
  List.iter
    (fun (_, year_path) ->
      if (not !stop) && !scanned < List_core.max_scan_files then
        List.iter
          (fun (_, month_path) ->
            if (not !stop) && !scanned < List_core.max_scan_files then
              List.iter
                (fun (_, day_path) ->
                  if (not !stop) && !scanned < List_core.max_scan_files
                  then
                    List.iter
                      (fun (ts, id, path) ->
                        if not !stop then begin
                          incr scanned;
                          if !scanned > List_core.max_scan_files then
                            stop := true
                          else if not (visitor ts id path !scanned)
                          then stop := true
                        end)
                      (collect_rollout_day_files day_path))
                (collect_dirs_desc month_path))
          (collect_dirs_desc year_path))
    (collect_dirs_desc root)

let finish_page items scanned more_matches sort_key =
  let reached_scan_cap = scanned >= List_core.max_scan_files in
  let more_matches =
    more_matches || (reached_scan_cap && items <> [])
  in
  let next_cursor =
    if more_matches then
      match List.rev items with
      | last :: _ -> List_core.filesystem_cursor last sort_key
      | [] -> None
    else None
  in
  { List_core.page_items = items;
    page_next_cursor = next_cursor;
    page_num_scanned_files = scanned;
    page_reached_scan_cap = reached_scan_cap }

let get_threads_in_root root page_size cursor sort_key config =
  if not (Fs.file_exists root) then List_core.threads_page_empty
  else begin
    let filters = List_core.summary_filters_of_config config in
    (* list.rs: flat (archived) layout keeps preview-less
       threads; nested requires a preview *)
    let preview_filter =
      match config.List_core.tlc_layout with
      | List_core.Flat -> List_core.Include_empty
      | List_core.Nested_by_date -> List_core.Require_preview
    in
    let iter_candidates scanned visitor =
      match config.List_core.tlc_layout with
      | List_core.Nested_by_date -> walk_rollout_files root scanned visitor
      | List_core.Flat ->
          let stop = ref false in
          List.iter
            (fun (ts, id, path) ->
              if not !stop then begin
                incr scanned;
                if not (visitor ts id path !scanned) then stop := true
              end)
            (collect_rollout_day_files root)
    in
    match sort_key with
    | List_core.Created_at ->
        let items = ref [] in
        let scanned = ref 0 in
        let more_matches = ref false in
        let anchor_state = List_core.anchor_state_new cursor in
        iter_candidates scanned (fun ts id path scanned_now ->
            if
              scanned_now >= List_core.max_scan_files
              && List.length !items >= page_size
            then begin
              more_matches := true;
              false
            end
            else if List_core.anchor_should_skip anchor_state ts id then
              true
            else if List.length !items = page_size then begin
              more_matches := true;
              false
            end
            else begin
              (match
                 build_thread_item_from_path path filters
                   (file_modified_rfc3339 path)
                   preview_filter
               with
               | Some item -> items := item :: !items
               | None -> ());
              true
            end);
        finish_page (List.rev !items) !scanned !more_matches sort_key
    | List_core.Updated_at | List_core.Recency_at ->
        let candidates = ref [] in
        let scanned = ref 0 in
        iter_candidates scanned (fun _ts id path _scanned_now ->
            let updated_at =
              match file_modified_rfc3339 path with
              | Some text -> List_core.parse_rfc3339 text
              | None -> None
            in
            candidates :=
              { List_core.cand_ts = List_core.timestamp_epoch;
                cand_id = id;
                cand_path = path;
                cand_updated_at = updated_at }
              :: !candidates;
            true);
        let candidates =
          List_core.sort_candidates_by_updated !candidates
        in
        let items = ref [] in
        let more_matches = ref false in
        let anchor_state = List_core.anchor_state_new cursor in
        let stop = ref false in
        List.iter
          (fun candidate ->
            if not !stop then begin
              let ts =
                Option.value candidate.List_core.cand_updated_at
                  ~default:List_core.timestamp_epoch
              in
              if
                List_core.anchor_should_skip anchor_state ts
                  candidate.List_core.cand_id
              then ()
              else if List.length !items = page_size then begin
                more_matches := true;
                stop := true
              end
              else
                match
                  build_thread_item_from_path
                    candidate.List_core.cand_path filters
                    (Some (List_core.format_rfc3339 ts))
                    preview_filter
                with
                | Some item -> items := item :: !items
                | None -> ()
            end)
          candidates;
        finish_page (List.rev !items) !scanned !more_matches sort_key
  end

let get_threads codex_home page_size cursor sort_key allowed_sources
    model_providers cwd_filters default_provider =
  get_threads_in_root
    (Filename.concat codex_home R.sessions_subdir)
    page_size cursor sort_key
    (List_core.get_threads_config allowed_sources model_providers
       cwd_filters default_provider)

(* ---- find_* (list.rs) ---- *)

(* visit_rollout_filenames: stack walk, filename match first,
   then RolloutFile::from_path; visitor false breaks. *)
let visit_rollout_filenames root matches visitor =
  let stack = ref [ root ] in
  let stop = ref false in
  while !stack <> [] && not !stop do
    match !stack with
    | [] -> ()
    | directory :: rest ->
        stack := rest;
        (match Sys.readdir directory with
         | exception Sys_error _ -> ()
         | entries ->
             Array.iter
               (fun name ->
                 if not !stop then begin
                   let path = Filename.concat directory name in
                   let is_dir =
                     try Sys.is_directory path
                     with Sys_error _ -> false
                   in
                   if is_dir then stack := path :: !stack
                   else
                     match R.parse_rollout_file_name name with
                     | Some file_name when matches file_name -> (
                         match Ref_index.rollout_file_from_path path with
                         | Some (physical, _) ->
                             if not (visitor file_name physical) then
                               stop := true
                         | None -> ())
                     | _ -> ()
                 end)
               entries)
  done

let find_thread_path_by_id_from_filenames root id_str =
  let candidates = ref [] in
  visit_rollout_filenames root
    (fun file_name -> file_name.R.thread_id = id_str)
    (fun _file_name path ->
      candidates := path :: !candidates;
      true);
  List_core.newest_thread_path !candidates id_str

let find_rollout_path_by_rollout_id_from_filenames root rollout_id
    excluded_canonical_path =
  let found = ref None in
  visit_rollout_filenames root
    (fun file_name -> file_name.R.rollout_id = rollout_id)
    (fun _file_name path ->
      let excluded =
        match excluded_canonical_path with
        | None -> false
        | Some excluded ->
            path = excluded
            ||
            (match Unix.realpath path with
             | canonical -> canonical = excluded
             | exception Unix.Unix_error _ -> true)
      in
      if excluded then true
      else begin
        found := Some path;
        false
      end);
  !found

let find_rollout_path_by_rollout_id_excluding codex_home rollout_id
    excluded_canonical_path =
  let rec go = function
    | [] -> None
    | subdir :: rest -> (
        match
          find_rollout_path_by_rollout_id_from_filenames
            (Filename.concat codex_home subdir)
            rollout_id excluded_canonical_path
        with
        | Some _ as found -> found
        | None -> go rest)
  in
  go [ R.sessions_subdir; R.archived_sessions_subdir ]

let find_rollout_path_by_rollout_id codex_home rollout_id =
  find_rollout_path_by_rollout_id_excluding codex_home rollout_id None

let find_rollout_paths_by_rollout_ids codex_home rollout_ids =
  let wanted = List.sort_uniq String.compare rollout_ids in
  let paths = ref [] in
  List.iter
    (fun subdir ->
      if List.length !paths < List.length wanted then
        visit_rollout_filenames
          (Filename.concat codex_home subdir)
          (fun file_name -> List.mem file_name.R.rollout_id wanted)
          (fun file_name path ->
            if not (List.mem_assoc file_name.R.rollout_id !paths) then
              paths := (file_name.R.rollout_id, path) :: !paths;
            List.length !paths < List.length wanted))
    [ R.sessions_subdir; R.archived_sessions_subdir ];
  List.rev !paths

let max_sibling_rollout_ids = 64

let collect_sibling_rollout_ids directory thread_id child_rollout_id
    first_ancestor_id =
  match Sys.readdir directory with
  | exception Sys_error _ -> []
  | entries ->
      let ids = ref [] in
      Array.iter
        (fun name ->
          if List.length !ids < max_sibling_rollout_ids then
            match R.parse_rollout_file_name name with
            | Some file_name
              when file_name.R.thread_id = thread_id
                   && file_name.R.rollout_id <> child_rollout_id ->
                if
                  List.length !ids = max_sibling_rollout_ids - 1
                  && file_name.R.rollout_id <> first_ancestor_id
                  && not (List.mem first_ancestor_id !ids)
                then ()
                else if not (List.mem file_name.R.rollout_id !ids) then
                  ids := file_name.R.rollout_id :: !ids
            | _ -> ())
        entries;
      !ids

let prefetch_sibling_rollout_paths codex_home child_path
    first_ancestor_id =
  match R.parse_rollout_file_name (Filename.basename child_path) with
  | None -> []
  | Some child ->
      if
        child.R.thread_id = child.R.rollout_id
        || first_ancestor_id = child.R.thread_id
      then []
      else begin
        let active_root = Filename.concat codex_home R.sessions_subdir in
        let canonical_root =
          try Unix.realpath active_root
          with Unix.Unix_error _ -> active_root
        in
        let canonical_child =
          try Unix.realpath child_path
          with Unix.Unix_error _ -> child_path
        in
        let directory = Filename.dirname canonical_child in
        let under_root =
          directory = canonical_root
          || (String.length directory > String.length canonical_root
              && String.sub directory 0
                   (String.length canonical_root + 1)
                 = canonical_root ^ "/")
        in
        if not under_root then []
        else begin
          let ids =
            collect_sibling_rollout_ids directory child.R.thread_id
              child.R.rollout_id first_ancestor_id
          in
          if List.length ids < 2 || not (List.mem first_ancestor_id ids)
          then []
          else begin
            let paths = ref [] in
            visit_rollout_filenames active_root
              (fun file_name -> List.mem file_name.R.rollout_id ids)
              (fun file_name path ->
                if not (List.mem_assoc file_name.R.rollout_id !paths)
                then
                  paths := (file_name.R.rollout_id, path) :: !paths;
                List.length !paths < List.length ids);
            List.rev !paths
          end
        end
      end

(* read_session_meta_line(path): canonical meta id, Error when
   the file cannot be verified. *)
let read_session_meta_id path =
  match Ref_index.read_session_meta_payload path with
  | Some payload -> J.opt_string payload "id"
  | None -> None

(* repair_moved_archive (state_db.rs): archiving moves the
   selected file; reverting keeps the thread id but changes
   the filename, so only the exact archived sibling of the
   selected active rollout may supersede it, and only once
   the active representation is gone. *)
let repair_moved_archive ~sqlite_home selected archived =
  let active = Fs.plain_rollout_path selected.State.rollout_path in
  let home = Filename.dirname (Filename.dirname archived) in
  let name = Filename.basename active in
  let is_prefix prefix path =
    let lp = String.length prefix in
    String.length path > lp && String.sub path 0 lp = prefix
  in
  if
    (not (is_prefix (Filename.concat home R.sessions_subdir ^ "/") active))
    || Fs.plain_rollout_path archived
       <> Filename.concat
            (Filename.concat home R.archived_sessions_subdir)
            name
    || (match R.parse_rollout_file_name (Filename.basename archived) with
        | Some parsed -> parsed.R.thread_id <> selected.State.id
        | None -> true)
  then ()
  else
    let coordinator = Codex_rollout_writer_lock.coordinator_new home in
    match
      Codex_rollout_writer_lock.try_acquire_for_repair coordinator
        selected.State.id
    with
    | Error _ -> ()
    | Ok guard ->
        let proceed =
          (not (Fs.file_exists active))
          && (not (Fs.file_exists (Fs.compressed_rollout_path active)))
          && read_session_meta_id archived = Some selected.State.id
        in
        if proceed then
          ignore
            (State.exec_sql_ok
               (State.db_path ~codex_home:sqlite_home State.Db_state)
               (Printf.sprintf
                  "UPDATE threads SET rollout_path=%s, archived=1, \
                   archived_at=updated_at WHERE id=%s AND \
                   rollout_path=%s AND archived=0;"
                  (State.sql_text archived) (State.sql_text selected.State.id)
                  (State.sql_text selected.State.rollout_path)));
        Codex_rollout_writer_lock.release_guard guard

(* read_repair_rollout_path (state_db.rs): an existing row
   pointing elsewhere is left alone (except a moved
   archive); a missing row is rebuilt from the rollout. *)
let read_repair_rollout_path ?sqlite_home codex_home thread_id
    archived_only rollout_path =
  let sqlite_home = Option.value sqlite_home ~default:codex_home in
  let existing =
    match thread_id with
    | Some id -> State.get_thread ~codex_home:sqlite_home id
    | None -> Ok None
  in
  match existing with
  | Ok (Some metadata) ->
      if metadata.State.rollout_path <> rollout_path then begin
        if archived_only = Some true && metadata.State.archived_at = None
        then repair_moved_archive ~sqlite_home metadata rollout_path
      end
      else begin
        let cwd = State.normalize_cwd_for_state_db metadata.State.cwd in
        let archived_at =
          match archived_only with
          | Some true ->
              Some
                (Option.value metadata.State.archived_at
                   ~default:metadata.State.updated_at)
          | Some false -> None
          | None -> metadata.State.archived_at
        in
        if cwd <> metadata.State.cwd
           || archived_at <> metadata.State.archived_at
        then
          ignore
            (State.upsert_thread
               (State.db_path ~codex_home:sqlite_home State.Db_state)
               { metadata with
                 State.rollout_path;
                 cwd;
                 archived_at;
                 State.archived = archived_at <> None })
      end
  | _ ->
      let default_provider =
        match Ref_index.read_session_meta_payload rollout_path with
        | Some payload ->
            Option.value (J.opt_string payload "model_provider")
              ~default:""
        | None -> ""
      in
      ignore
        (State.reconcile_rollout ~codex_home ~sqlite_home
           ~default_provider ?archived_only rollout_path)

let find_thread_path_by_id_str_in_subdir codex_home subdir id_str
    use_state_db =
  match Codex_ids.Thread_id.from_string id_str with
  | Error _ -> Ok None
  | Ok _ -> begin
      let archived_only = List_core.archived_only_of_subdir subdir in
      let unverified = ref None in
      let fallback_reason =
        ref (if use_state_db then None else Some "db_unavailable")
      in
      let verified = ref None in
      if use_state_db then begin
        match State.find_rollout_path_by_id ~codex_home id_str with
        | Ok (Some db_path) -> (
            match Fs.existing_rollout_path db_path with
            | Some existing -> (
                match read_session_meta_id existing with
                | Some meta_id when meta_id = id_str ->
                    verified := Some existing
                | Some _ -> fallback_reason := Some "mismatch"
                | None -> unverified := Some existing)
            | None -> fallback_reason := Some "stale_path")
        | Ok None -> fallback_reason := Some "missing_row"
        | Error _ -> fallback_reason := Some "db_error"
      end;
      match !verified with
      | Some path -> Ok (Some path)
      | None ->
          let root = Filename.concat codex_home subdir in
          if not (Fs.file_exists root) then Ok !unverified
          else begin
            let found =
              match find_thread_path_by_id_from_filenames root id_str with
              | Some _ as found -> found
              | None ->
                  (* file-search fallback: first rollout whose
                     contents mention the thread id *)
                  let matches = ref None in
                  visit_rollout_filenames root
                    (fun _ -> true)
                    (fun _file_name path ->
                      match Fs.read_rollout_lines path with
                      | Ok lines
                        when List.exists
                               (fun line ->
                                 List_core.contains_substring line id_str)
                               lines ->
                          matches := Some path;
                          false
                      | _ -> true);
                  !matches
            in
            (match found with
             | Some found_path ->
                 if use_state_db then
                   read_repair_rollout_path codex_home (Some id_str)
                     archived_only found_path
             | None -> ());
            Ok (match found with Some _ as f -> f | None -> !unverified)
          end
    end

let find_thread_path_by_id_str codex_home id_str use_state_db =
  find_thread_path_by_id_str_in_subdir codex_home R.sessions_subdir
    id_str use_state_db

let find_archived_thread_path_by_id_str codex_home id_str use_state_db =
  find_thread_path_by_id_str_in_subdir codex_home
    R.archived_sessions_subdir id_str use_state_db
