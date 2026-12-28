(* Completeness round 29 (2026-12-25), protocol line: private-fn
   layer, rollout crate (68).  See Codex_private_fn_census.
   Exact-name homes, owner submodules where names repeat
   (saturating_i64, check_cancelled, path_from_rg_bytes cfg pair).
   Listing/search/recorder/compression bodies delegate to the
   earlier production bodies; the writer-state machine is an
   explicit record over appends (async = synchronous body,
   JoinSet = job list, mpsc = command list).  The seven
   access_metadata acl_* are macOS extern "C" declarations:
   modelled as the in-process ACL registry arm returning the
   C failure value off macOS.  ococ overlap registered only. *)

module J = Codex_json
module Fs = Codex_rollout_filesystem
module List_core = Codex_rollout_thread_list
module Listing = Codex_rollout_thread_listing
module Priv = Codex_private_decl_rollout_state_surface
module Db = Codex_state_db

let is_error = function Error _ -> true | Ok _ -> false
let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let max_scan_files = 10_000
let min_rollout_age_secs = 7 * 24 * 60 * 60

(* ---- compression.rs: CompressionStats scanned_file /
   measured_file (fn-local impl), drain/collect jobs, is_cold,
   same_file_state, saturating_i64 ---- *)
module Compression_stats = struct
  type t = Fs.compression_stats
  let scanned_file stats trigger = Fs.stats_scanned_file stats trigger
  let measured_file stats trigger duration_ms measurement =
    let outcome =
      match measurement.Priv.measurement_outcome with
      | Priv.Compression_compressed -> Fs.Outcome_compressed
      | Priv.Compression_skipped_not_cold -> Fs.Outcome_skipped_not_cold
      | Priv.Compression_skipped_busy -> Fs.Outcome_skipped_busy
      | Priv.Compression_skipped_changed -> Fs.Outcome_skipped_changed
      | Priv.Compression_skipped_already_compressed ->
          Fs.Outcome_skipped_already_compressed
    in
    Fs.stats_measured_file stats trigger ~duration_ms ~outcome
      ~source_bytes:
        (Option.map Int64.to_int measurement.Priv.measurement_source_bytes)
      ~compressed_bytes:
        (Option.map Int64.to_int
           measurement.Priv.measurement_compressed_bytes)
end

(* jobs are (path, duration_ms, result) already joined *)
let collect_next_compression_job jobs stats trigger =
  match !jobs with
  | [] -> ()
  | (_path, duration_ms, result) :: rest ->
      jobs := rest;
      (match result with
       | Ok measurement ->
           Compression_stats.measured_file stats trigger duration_ms
             measurement
       | Error _err ->
           stats.Fs.failed <- stats.Fs.failed + 1;
           Fs.record_metric stats
             "codex.rollout_compression.file.duration_ms"
             [ ("outcome", "failed");
               ("trigger", Fs.compression_trigger_tag trigger) ]
             (Int64.of_int duration_ms))

let drain_compression_jobs jobs stats trigger =
  while !jobs <> [] do
    collect_next_compression_job jobs stats trigger
  done

let is_cold modified =
  Unix.gettimeofday () -. modified >= float_of_int min_rollout_age_secs

let same_file_state path expected =
  match Unix.stat path with
  | st ->
      Ok
        (Int64.of_int st.Unix.st_size = expected.Priv.file_state_len
         && st.Unix.st_mtime = expected.Priv.file_state_modified
         && st.Unix.st_perm = expected.Priv.file_state_permissions
         &&
         match expected.Priv.file_state_change_time with
         | None -> true
         | Some (sec, _nsec) -> Int64.of_float st.Unix.st_ctime = sec)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
  | exception Unix.Unix_error (err, _, _) ->
      Error (Unix.error_message err)

module Compression = struct
  let saturating_i64 value =
    if value > Int64.max_int then Int64.max_int else value
end

(* ---- image_envelope.rs: mark_slots.  Reference/fallback slots
   are replaced by a fresh uuid key; returns key -> (kind,
   original).  The item is rollout wire JSON in a ref. ---- *)
let uuid_counter = ref 0

let mark_slots item =
  let slots = Fs.rollout_item_image_slots !item in
  List.fold_left
    (fun acc slot ->
      if
        Fs.is_rollout_image_reference slot.Fs.slot_value
        || slot.Fs.slot_value
           = Fs.image_representation_fallback slot.Fs.slot_representation
      then begin
        incr uuid_counter;
        let key =
          Printf.sprintf "00000000-0000-4000-8000-%012d" !uuid_counter
        in
        item :=
          Fs.json_pointer_set !item slot.Fs.slot_pointer (J.String key);
        (key, (slot.Fs.slot_representation, slot.Fs.slot_value)) :: acc
      end
      else acc)
    [] slots

(* ---- image_fields.rs: UnavailableRolloutImages::
   replace_in_user_event ---- *)
module Unavailable_rollout_images = struct
  type user_event = {
    mutable event_message : string;
    mutable event_images : string list option;
    mutable event_image_details : string list;
    mutable event_image_order : string list;
  }
  let replace_in_user_event contains event =
    match event.event_images with
    | None -> ()
    | Some urls ->
        let keep = List.map (fun url -> not (contains url)) urls in
        if List.for_all (fun k -> k) keep then ()
        else begin
          let retain_by_keep xs =
            List.filter_map
              (fun (k, x) -> if k then Some x else None)
              (List.combine
                 (keep
                  @ List.init
                      (max 0 (List.length xs - List.length keep))
                      (fun _ -> true))
                 xs)
          in
          event.event_images <- Some (retain_by_keep urls);
          event.event_image_details <-
            retain_by_keep event.event_image_details;
          let positions = ref keep in
          event.event_image_order <-
            List.filter
              (fun kind ->
                if kind <> "inline" then true
                else
                  match !positions with
                  | [] -> true
                  | k :: rest ->
                      positions := rest;
                      k)
              event.event_image_order;
          if event.event_message <> "" then
            event.event_message <- event.event_message ^ "\n";
          event.event_message <-
            event.event_message ^ Fs.unavailable_image_text
        end
end

(* ---- list.rs: traverse_* (dispatch on sort key, then the
   created/updated arms over get_threads_in_root) ---- *)
let traverse_directories_for_paths_created root page_size anchor config =
  Ok
    (Listing.get_threads_in_root root page_size anchor
       List_core.Created_at
       { config with List_core.tlc_layout = List_core.Nested_by_date })

let traverse_directories_for_paths_updated root page_size anchor config =
  Ok
    (Listing.get_threads_in_root root page_size anchor
       List_core.Updated_at
       { config with List_core.tlc_layout = List_core.Nested_by_date })

let traverse_flat_paths_created root page_size anchor config =
  Ok
    (Listing.get_threads_in_root root page_size anchor
       List_core.Created_at
       { config with List_core.tlc_layout = List_core.Flat })

let traverse_flat_paths_updated root page_size anchor config =
  Ok
    (Listing.get_threads_in_root root page_size anchor
       List_core.Updated_at
       { config with List_core.tlc_layout = List_core.Flat })

let traverse_directories_for_paths root page_size anchor sort_key config =
  match sort_key with
  | List_core.Created_at ->
      traverse_directories_for_paths_created root page_size anchor config
  | List_core.Updated_at | List_core.Recency_at ->
      traverse_directories_for_paths_updated root page_size anchor config

let traverse_flat_paths root page_size anchor sort_key config =
  match sort_key with
  | List_core.Created_at ->
      traverse_flat_paths_created root page_size anchor config
  | List_core.Updated_at | List_core.Recency_at ->
      traverse_flat_paths_updated root page_size anchor config

(* ---- list_files.rs: run_scan / Scan::check_cancelled /
   collect_dirs_desc_sync / collect_files /
   collect_flat_rollout_files_sync /
   collect_rollout_day_files_sync ---- *)
module Scan = struct
  type t = { scan_cancelled : bool ref }
  let check_cancelled self =
    if !(self.scan_cancelled) then
      Error "rollout scan cancelled"
    else Ok ()
end

let run_scan read =
  let scan = { Scan.scan_cancelled = ref false } in
  match Scan.check_cancelled scan with
  | Error e -> Error e
  | Ok () -> (
      match read scan with
      | Error e -> Error e
      | Ok result -> (
          match Scan.check_cancelled scan with
          | Error e -> Error e
          | Ok () -> Ok result))

let read_dir_entries parent =
  match Sys.readdir parent with
  | entries -> Ok (Array.to_list entries)
  | exception Sys_error msg -> Error msg

let collect_dirs_desc_sync parent parse scan =
  match Scan.check_cancelled scan with
  | Error e -> Error e
  | Ok () -> (
      match read_dir_entries parent with
      | Error e -> Error e
      | Ok names ->
          let dirs =
            List.filter_map
              (fun name ->
                let path = Filename.concat parent name in
                if
                  (try Sys.is_directory path with Sys_error _ -> false)
                then
                  Option.map (fun v -> (v, path)) (parse name)
                else None)
              names
          in
          (match Scan.check_cancelled scan with
           | Error e -> Error e
           | Ok () ->
               Ok
                 (List.sort
                    (fun (a, _) (b, _) -> compare b a)
                    dirs)))

let collect_files parent parse scan =
  match Scan.check_cancelled scan with
  | Error e -> Error e
  | Ok () -> (
      match read_dir_entries parent with
      | Error e -> Error e
      | Ok names ->
          Ok
            (List.filter_map
               (fun name ->
                 let path = Filename.concat parent name in
                 if
                   (try
                      not (Sys.is_directory path)
                    with Sys_error _ -> false)
                 then parse name path
                 else None)
               names))

let collect_flat_rollout_files_sync root scanned_files scan =
  match Scan.check_cancelled scan with
  | Error e -> Error e
  | Ok () -> (
      match read_dir_entries root with
      | Error e -> Error e
      | Ok names ->
          let collected = ref [] in
          let stop = ref false in
          List.iter
            (fun name ->
              if not !stop then
                if !scanned_files >= max_scan_files then stop := true
                else
                  let path = Filename.concat root name in
                  if
                    try not (Sys.is_directory path)
                    with Sys_error _ -> false
                  then
                    match
                      List_core.parse_timestamp_uuid_from_filename name
                    with
                    | None -> ()
                    | Some (ts, id) ->
                        incr scanned_files;
                        if !scanned_files > max_scan_files then
                          stop := true
                        else collected := (ts, id, path) :: !collected)
            names;
          Ok (List.rev !collected))

let collect_rollout_day_files_sync day_path scan =
  match
    collect_files day_path
      (fun name path ->
        Option.map
          (fun (ts, id) -> (ts, id, path))
          (List_core.parse_timestamp_uuid_from_filename name))
      scan
  with
  | Error e -> Error e
  | Ok files -> (
      match Scan.check_cancelled scan with
      | Error e -> Error e
      | Ok () ->
          Ok
            (List.sort
               (fun (ts1, id1, _) (ts2, id2, _) ->
                 match List_core.compare_timestamp ts2 ts1 with
                 | 0 -> String.compare id2 id1
                 | n -> n)
               files))

(* ---- persistence_metrics.rs: add_to_totals / finish_turn /
   response_item_type / record_item_bytes / enabled_metrics /
   saturating_i64 ---- *)
type rollout_size_totals = {
  mutable totals_items : int64;
  mutable totals_payload_bytes : int64;
}

let add_to_totals totals payload_bytes =
  totals.totals_items <- Int64.succ totals.totals_items;
  match payload_bytes with
  | Some bytes ->
      totals.totals_payload_bytes <-
        Int64.add totals.totals_payload_bytes bytes
  | None -> ()

type turn_measurement_state = {
  mutable active_totals : rollout_size_totals option;
  mutable pending_totals : rollout_size_totals;
}

type turn_measurement_update = {
  mutable completed_turns : (rollout_size_totals * string) list;
  mutable boundary_errors : string list;
}

(* add_item_to_turn is the item arm: payload bytes of the
   measurement join the active totals *)
let finish_turn state item_payload_bytes outcome boundary_type update =
  match state.active_totals with
  | None ->
      state.pending_totals <-
        { totals_items = 0L; totals_payload_bytes = 0L };
      update.boundary_errors <- update.boundary_errors @ [ boundary_type ]
  | Some totals ->
      state.active_totals <- None;
      add_to_totals totals item_payload_bytes;
      update.completed_turns <-
        update.completed_turns @ [ (totals, outcome) ]

let response_item_type item =
  match J.opt_string item "type" with
  | Some "message" -> "response.message"
  | Some "additional_tools" -> "response.additional_tools"
  | Some "agent_message" -> "response.agent_message"
  | Some "reasoning" -> "response.reasoning"
  | Some "local_shell_call" -> "response.local_shell_call"
  | Some "function_call" -> "response.function_call"
  | Some "tool_search_call" -> "response.tool_search_call"
  | Some "function_call_output" -> "response.function_call_output"
  | Some "tool_search_output" -> "response.tool_search_output"
  | Some "custom_tool_call" -> "response.custom_tool_call"
  | Some "custom_tool_call_output" ->
      "response.custom_tool_call_output"
  | Some "web_search_call" -> "response.web_search_call"
  | Some "image_generation_call" -> "response.image_generation_call"
  | Some "compaction" -> "response.compaction"
  | Some "configuration_update" -> "response.configuration_update"
  | Some "compaction_trigger" -> "response.compaction_trigger"
  | Some "context_compaction" -> "response.context_compaction"
  | _ -> "response.other"

module Persistence_metrics = struct
  let saturating_i64 value =
    if value < 0L then Int64.max_int else value
end

(* metrics sink is a record list: (name, value, tags) *)
let record_item_bytes sink stage decision rollout_item_type payload_bytes =
  sink :=
    ( "codex.rollout.persistence.item_bytes_v2",
      Persistence_metrics.saturating_i64 payload_bytes,
      [ ("stage", stage); ("decision", decision);
        ("rollout_item_type", rollout_item_type);
        ("encoding", "rollout_item_json_v1");
        ("sample_rate", "0.01") ] )
    :: !sink

module Rollout_persistence_telemetry = struct
  let enabled_metrics sampled metrics =
    if sampled then metrics else None
end

(* ---- recorder.rs: writer task / writer state / listing ---- *)
type io_error = { io_kind : string; io_message : string }

let clone_io_error err = { io_kind = err.io_kind; io_message = err.io_message }

module Rollout_writer_task = struct
  type t = {
    mutable task_handle : (unit -> (unit, io_error) result) option;
    mutable task_terminal_failure : io_error option;
  }
  let create () = { task_handle = None; task_terminal_failure = None }
  let set_handle self handle = self.task_handle <- Some handle
  let mark_failed self err =
    self.task_terminal_failure <- Some (clone_io_error err)
end

let wait_for_exit task =
  match task.Rollout_writer_task.task_handle with
  | None -> Ok ()
  | Some handle ->
      task.Rollout_writer_task.task_handle <- None;
      handle ()

let retain_entries_not_marked entries remove =
  List.filter_map
    (fun (marked, entry) -> if marked then None else Some entry)
    (List.combine
       (remove
        @ List.init
            (max 0 (List.length entries - List.length remove))
            (fun _ -> false))
       entries)

let is_legacy_ghost_snapshot_response_item value =
  J.opt_string value "type" = Some "ghost_snapshot"

(* state overlay: get_thread is the caller's lookup; missing
   fields of the filesystem item are filled from the state item *)
let fill_missing_thread_item_metadata_from_state_db get_thread page =
  match get_thread with
  | None -> page
  | Some lookup ->
      { page with
        List_core.page_items =
          List.map
            (fun (item : List_core.thread_item) ->
              match item.ti_thread_id with
              | None -> item
              | Some thread_id -> (
                  match lookup thread_id with
                  | None -> item
                  | Some state_item ->
                      Codex_rollout_recorder
                      .fill_missing_thread_item_metadata item
                        state_item))
            page.List_core.page_items }

let sessions_subdir = "sessions"
let archived_sessions_subdir = "archived_sessions"

let list_threads_from_files_desc_unfiltered codex_home page_size cursor
    sort_key config =
  let root =
    Filename.concat codex_home
      (match config.List_core.tlc_layout with
       | List_core.Flat -> archived_sessions_subdir
       | List_core.Nested_by_date -> sessions_subdir)
  in
  Ok (Listing.get_threads_in_root root page_size cursor sort_key config)

let filter_thread_items_by_search_term codex_home items search_term =
  match search_term with
  | None -> Ok items
  | Some term ->
      let ids =
        List.filter_map
          (fun (item : List_core.thread_item) -> item.ti_thread_id)
          items
      in
      let names = Fs.find_thread_names_by_ids codex_home ids in
      Ok
        (List.filter
           (fun (item : List_core.thread_item) ->
             match item.ti_thread_id with
             | None -> false
             | Some id -> (
                 match List.assoc_opt id names with
                 | Some title -> contains_sub title term
                 | None -> false))
           items)

let list_threads_from_files_desc codex_home page_size cursor sort_key
    config search_term =
  match search_term with
  | None ->
      list_threads_from_files_desc_unfiltered codex_home page_size
        cursor sort_key config
  | Some term ->
      let scan_page_size = max 256 (min 2048 (page_size * 8)) in
      let rec loop matching scanned reached_cap page_cursor =
        match
          list_threads_from_files_desc_unfiltered codex_home
            scan_page_size page_cursor sort_key config
        with
        | Error e -> Error e
        | Ok page -> (
            match
              filter_thread_items_by_search_term codex_home
                page.List_core.page_items (Some term)
            with
            | Error e -> Error e
            | Ok filtered ->
                let matching = matching @ filtered in
                let scanned =
                  scanned + page.List_core.page_num_scanned_files
                in
                let reached_cap =
                  reached_cap || page.List_core.page_reached_scan_cap
                in
                if
                  List.length matching > page_size
                  || page.List_core.page_next_cursor = None
                then
                  let more =
                    List.length matching > page_size
                    || page.List_core.page_next_cursor <> None
                    || reached_cap
                  in
                  let items =
                    List.filteri (fun i _ -> i < page_size) matching
                  in
                  Ok
                    { List_core.page_items = items;
                      page_next_cursor =
                        (if more then
                           match List.rev items with
                           | last :: _ ->
                               List_core.filesystem_cursor last sort_key
                           | [] -> None
                         else None);
                      page_num_scanned_files = scanned;
                      page_reached_scan_cap = reached_cap }
                else
                  loop matching scanned reached_cap
                    page.List_core.page_next_cursor)
      in
      loop [] 0 false cursor

let list_threads_from_files_asc codex_home page_size cursor sort_key
    config search_term =
  let scan_page_size = max 256 (min 2048 (page_size * 8)) in
  let rec collect all scanned reached_cap page_cursor =
    match
      list_threads_from_files_desc codex_home scan_page_size page_cursor
        sort_key config None
    with
    | Error e -> Error e
    | Ok page ->
        let all = all @ page.List_core.page_items in
        let scanned = scanned + page.List_core.page_num_scanned_files in
        let reached_cap =
          reached_cap || page.List_core.page_reached_scan_cap
        in
        (match page.List_core.page_next_cursor with
         | None -> Ok (all, scanned, reached_cap)
         | Some _ as next -> collect all scanned reached_cap next)
  in
  match collect [] 0 false None with
  | Error e -> Error e
  | Ok (all, scanned, reached_cap) -> (
      match filter_thread_items_by_search_term codex_home all search_term with
      | Error e -> Error e
      | Ok filtered ->
          let keyed =
            List.filter_map
              (fun item ->
                Option.map
                  (fun key -> (key, item))
                  (List_core.filesystem_sort_key item sort_key))
              filtered
          in
          let sorted =
            List.sort
              (fun ((ts1, id1), _) ((ts2, id2), _) ->
                match List_core.compare_timestamp ts1 ts2 with
                | 0 -> String.compare id1 id2
                | n -> n)
              keyed
          in
          let items = List.map snd sorted in
          let items =
            match cursor with
            | None -> items
            | Some cursor ->
                let anchor_ts = cursor.List_core.cursor_ts in
                let anchor_id = cursor.List_core.cursor_id in
                List.filter
                  (fun item ->
                    match List_core.filesystem_sort_key item sort_key with
                    | None -> false
                    | Some (ts, id) -> (
                        match anchor_id with
                        | Some aid ->
                            List_core.compare_timestamp ts anchor_ts > 0
                            || (List_core.compare_timestamp ts anchor_ts
                                = 0
                                && String.compare id aid > 0)
                        | None ->
                            List_core.compare_timestamp ts anchor_ts > 0))
                  items
          in
          let more = List.length items > page_size || reached_cap in
          let items = List.filteri (fun i _ -> i < page_size) items in
          Ok
            { List_core.page_items = items;
              page_next_cursor =
                (if more then
                   match List.rev items with
                   | last :: _ -> List_core.filesystem_cursor last sort_key
                   | [] -> None
                 else None);
              page_num_scanned_files = scanned;
              page_reached_scan_cap = reached_cap })

(* writer state machine *)
module Rollout_writer_state = struct
  type t = {
    writer_path : string;
    mutable writer_open : bool;
    mutable writer_deferred_creation : bool;
    mutable writer_meta : (J.t * J.t) option;
    mutable writer_pending : J.t list;
    mutable writer_ordinal : int64;
    mutable writer_last_logged_error : string option;
    mutable writer_realtime_sync_pending : bool;
    mutable writer_creation_meta_flushed : bool;
  }
  let create path meta deferred =
    { writer_path = path; writer_open = false;
      writer_deferred_creation = deferred; writer_meta = meta;
      writer_pending = []; writer_ordinal = 0L;
      writer_last_logged_error = None;
      writer_realtime_sync_pending = false;
      writer_creation_meta_flushed = false }
  let is_deferred self =
    (not self.writer_open) && self.writer_deferred_creation
  let add_items self items =
    let items = List.map Fs.discard_untrusted_references items in
    if
      List.exists
        (fun item -> J.find "realtime_observed_at_ms" item <> None)
        items
    then self.writer_realtime_sync_pending <- true;
    self.writer_pending <- self.writer_pending @ items
  let enter_recovery_mode self err =
    self.writer_last_logged_error <- Some err.io_message;
    self.writer_open <- false
  let append_line path line =
    match
      let oc =
        open_out_gen [ Open_append; Open_creat; Open_text ] 0o644 path
      in
      output_string oc (line ^ "\n");
      close_out oc
    with
    | () -> Ok ()
    | exception Sys_error msg ->
        Error { io_kind = "other"; io_message = msg }
  let ensure_writer_open self =
    if self.writer_open then Ok ()
    else
      (* open_log_file: create/append handle, no bytes written *)
      match
        Unix.close
          (Unix.openfile self.writer_path
             [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_APPEND ] 0o644)
      with
      | () ->
          self.writer_open <- true;
          self.writer_deferred_creation <- false;
          Ok ()
      | exception Unix.Unix_error (err, _, _) ->
          Error
            { io_kind = "other"; io_message = Unix.error_message err }
  let write_session_meta writer_open ordinal session_meta git_info path =
    ignore git_info;
    if not writer_open then Ok ()
    else
      let line =
        J.Object
          [ ("type", J.String "session_meta");
            ("payload", session_meta);
            ("ordinal", J.int64 !ordinal) ]
      in
      match append_line path (J.to_string line) with
      | Ok () ->
          ordinal := Int64.succ !ordinal;
          Ok ()
      | Error e -> Error e
  let write_session_meta_if_needed self =
    match self.writer_meta with
    | None -> Ok ()
    | Some (session_meta, git_info) ->
        let ordinal = ref self.writer_ordinal in
        (match
           write_session_meta self.writer_open ordinal session_meta
             git_info self.writer_path
         with
         | Ok () ->
             self.writer_ordinal <- !ordinal;
             self.writer_meta <- None;
             self.writer_creation_meta_flushed <- true;
             Ok ()
         | Error e -> Error e)
  let write_pending_once self =
    match ensure_writer_open self with
    | Error e -> Error e
    | Ok () -> (
        match write_session_meta_if_needed self with
        | Error e -> Error e
        | Ok () ->
            if not self.writer_open then
              Error
                { io_kind = "other";
                  io_message = "rollout writer is not open" }
            else
              let rec go = function
                | [] -> Ok ()
                | item :: rest -> (
                    match
                      append_line self.writer_path (J.to_string item)
                    with
                    | Ok () ->
                        self.writer_ordinal <-
                          Int64.succ self.writer_ordinal;
                        self.writer_pending <- rest;
                        go rest
                    | Error e -> Error e)
              in
              go self.writer_pending)
  let write_pending_with_recovery self _operation =
    match write_pending_once self with
    | Ok () ->
        self.writer_last_logged_error <- None;
        Ok ()
    | Error first_err -> (
        enter_recovery_mode self first_err;
        match write_pending_once self with
        | Ok () ->
            self.writer_last_logged_error <- None;
            Ok ()
        | Error second_err ->
            enter_recovery_mode self second_err;
            Error second_err)
end

let write_session_meta = Rollout_writer_state.write_session_meta

type rollout_cmd =
  | Cmd_read_unpersisted_session_meta
  | Cmd_add_items of J.t list
  | Cmd_persist
  | Cmd_flush
  | Cmd_discard
  | Cmd_shutdown

(* command loop: acks are the returned results in order;
   discard/shutdown break, shutdown error keeps looping *)
let rollout_writer state commands =
  let acks = ref [] in
  let rec go = function
    | [] -> Ok (List.rev !acks)
    | Cmd_read_unpersisted_session_meta :: rest ->
        acks :=
          (if Rollout_writer_state.is_deferred state then
             Option.map fst state.Rollout_writer_state.writer_meta
           else None)
          :: !acks;
        go rest
    | Cmd_add_items items :: rest ->
        Rollout_writer_state.add_items state items;
        if not (Rollout_writer_state.is_deferred state) then
          ignore
            (Rollout_writer_state.write_pending_with_recovery state
               "flush");
        go rest
    | Cmd_persist :: rest ->
        acks :=
          (match
             Rollout_writer_state.write_pending_with_recovery state
               "persist"
           with
           | Ok () -> Some (J.String "ok")
           | Error e -> Some (J.String e.io_message))
          :: !acks;
        go rest
    | Cmd_flush :: rest ->
        acks :=
          (match
             Rollout_writer_state.write_pending_with_recovery state
               "flush"
           with
           | Ok () -> Some (J.String "ok")
           | Error e -> Some (J.String e.io_message))
          :: !acks;
        go rest
    | Cmd_discard :: _ -> Ok (List.rev !acks)
    | Cmd_shutdown :: rest -> (
        match
          Rollout_writer_state.write_pending_with_recovery state
            "shutdown"
        with
        | Ok () -> Ok (List.rev !acks)
        | Error e ->
            acks := Some (J.String e.io_message) :: !acks;
            go rest)
  in
  go commands

let cwd_matches session_cwd cwd =
  List_core.paths_match_after_normalization session_cwd cwd

(* ---- search.rs: path_from_rg_bytes cfg pair, rollout_contains,
   conversation_text_from_item, content_item_text,
   char_start_before / char_end_after ---- *)
module Path_from_rg_bytes_unix = struct
  let path_from_rg_bytes bytes = bytes
end

module Path_from_rg_bytes_windows = struct
  let path_from_rg_bytes bytes = J.utf8_lossy bytes
end

let rollout_contains path matches =
  match Fs.read_rollout_lines path with
  | Error e -> Error e
  | Ok lines -> Ok (List.exists matches lines)

let content_item_text item =
  match J.opt_string item "type" with
  | Some "input_text" | Some "output_text" -> J.opt_string item "text"
  | _ -> None

let conversation_text_from_item item =
  let payload = J.find "payload" item in
  match J.opt_string item "type", payload with
  | Some "event_msg", Some payload -> (
      match J.opt_string payload "type" with
      | Some "user_message" ->
          let text =
            Db.strip_user_message_prefix
              (Option.value (J.opt_string payload "message") ~default:"")
          in
          if text = "" then None else Some text
      | Some "agent_message" ->
          let text =
            J.rust_trim
              (Option.value (J.opt_string payload "message") ~default:"")
          in
          if text = "" then None else Some text
      | Some "item_completed" -> (
          match J.find "item" payload with
          | Some completed
            when J.opt_string completed "type" = Some "agentMessage" -> (
              match J.find "rendering" completed with
              | Some rendering -> J.opt_string rendering "markdown"
              | None -> None)
          | _ -> None)
      | _ -> None)
  | Some "response_item", Some payload ->
      let metadata = J.find "metadata" item in
      if
        match metadata with
        | Some m -> J.find "content_format" m <> None
        | None -> false
      then None
      else if J.opt_string payload "type" <> Some "message" then None
      else
        let role = J.opt_string payload "role" in
        let text =
          String.concat " "
            (List.filter_map content_item_text
               (J.array_or payload "content"))
        in
        if
          J.rust_trim text = ""
          || (role <> Some "user" && role <> Some "assistant")
        then None
        else Some text
  | _ -> None

let utf8_char_starts text =
  let starts = ref [] in
  String.iteri
    (fun i c ->
      if Char.code c land 0xC0 <> 0x80 then starts := i :: !starts)
    text;
  List.rev !starts

let char_start_before text byte_index chars_before =
  let starts =
    List.filter (fun i -> i < byte_index) (utf8_char_starts text)
  in
  let rev = List.rev starts in
  match List.nth_opt rev chars_before with
  | Some idx -> idx
  | None -> 0

let char_end_after text byte_index chars_after =
  let starts =
    List.filter (fun i -> i >= byte_index) (utf8_char_starts text)
  in
  match List.nth_opt starts chars_after with
  | Some idx -> idx
  | None -> String.length text

(* ---- seekable_reader.rs: CancellableReader::check_cancelled ---- *)
module Cancellable_reader = struct
  let check_cancelled is_cancelled =
    if is_cancelled () then Error "rollout read cancelled" else Ok ()
end

(* ---- session_index.rs: scan_index_from_end_for_each ---- *)
let scan_index_from_end_for_each path visit_entry =
  match Fs.read_rollout_lines path with
  | Error e -> Error e
  | Ok lines ->
      let rec go = function
        | [] -> Ok None
        | line :: rest -> (
            match Fs.session_index_entry_of_line line with
            | None -> go rest
            | Some entry -> (
                match visit_entry entry with
                | Error e -> Error e
                | Ok (Some found) -> Ok (Some found)
                | Ok None -> go rest))
      in
      go (List.rev lines)

(* ---- state_db.rs: try_init_with_roots{,_and_backfill_lease,
   _inner}, emit_startup_warning.  init/gate are the caller's
   production bodies; a gate error closes the runtime. ---- *)
let try_init_with_roots_inner ~init ~wait_for_gate ~close codex_home
    sqlite_home default_model_provider_id backfill_lease_seconds =
  match init sqlite_home default_model_provider_id with
  | Error err ->
      Error
        (Printf.sprintf
           "failed to initialize state runtime at %s: %s" sqlite_home
           err)
  | Ok runtime -> (
      match
        wait_for_gate runtime codex_home default_model_provider_id
          backfill_lease_seconds
      with
      | Ok () -> Ok runtime
      | Error err ->
          close runtime;
          Error err)

let try_init_with_roots ~init ~wait_for_gate ~close codex_home
    sqlite_home default_model_provider_id =
  try_init_with_roots_inner ~init ~wait_for_gate ~close codex_home
    sqlite_home default_model_provider_id None

let try_init_with_roots_and_backfill_lease ~init ~wait_for_gate ~close
    codex_home sqlite_home default_model_provider_id
    backfill_lease_seconds =
  try_init_with_roots_inner ~init ~wait_for_gate ~close codex_home
    sqlite_home default_model_provider_id
    (Some backfill_lease_seconds)

let emit_startup_warning ?(dispatcher_set = true) message =
  if not dispatcher_set then prerr_endline message;
  message

(* ---- compression/access_metadata.rs: macOS acl_* externs.
   Off macOS there is no ACL object: pointers are None and the
   int-returning calls fail with -1, matching the C contract
   the callers check. ---- *)
module Access_metadata = struct
  type acl = int
  let acl_get_fd _fd : acl option = None
  let acl_get_entry _acl _entry_id : (acl * int) option = None
  let acl_get_tag_type _entry : int option = None
  let acl_get_permset_mask_np _entry : int64 option = None
  let acl_init _count : acl option = None
  let acl_set_fd _fd _acl = -1
  let acl_free _acl = -1
end

let checks =
  [ ( "compression_stats_scanned_measured_drain",
      (let stats = Fs.compression_stats_empty () in
       Compression_stats.scanned_file stats Fs.Trigger_startup;
       let jobs =
         ref
           [ ( "/tmp/a.jsonl", 5,
               Ok
                 (Priv.compression_measurement_new
                    Priv.Compression_compressed (Some 100L) (Some 40L)) );
             ("/tmp/b.jsonl", 3, Error "boom") ]
       in
       drain_compression_jobs jobs stats Fs.Trigger_startup;
       stats.Fs.scanned = 1 && stats.Fs.compressed = 1
       && stats.Fs.failed = 1 && !jobs = [])
      && Compression.saturating_i64 5L = 5L );
    ( "is_cold_and_same_file_state",
      is_cold (Unix.gettimeofday () -. float_of_int (min_rollout_age_secs + 1))
      && not (is_cold (Unix.gettimeofday ()))
      && same_file_state "/nonexistent-xyz-r29-rollout"
           { Priv.file_state_len = 0L; file_state_modified = 0.0;
             file_state_permissions = 0o644;
             file_state_change_time = None }
         = Ok false );
    ( "collect_next_compression_job_empty",
      (let stats = Fs.compression_stats_empty () in
       collect_next_compression_job (ref []) stats Fs.Trigger_rpc;
       stats.Fs.failed = 0) );
    ( "mark_slots_and_replace_in_user_event",
      (let item =
         ref
           (J.Object
              [ ("type", J.String "event_msg");
                ("payload", J.Object [ ("type", J.String "user_message") ]) ])
       in
       mark_slots item = [])
      && (let event =
            { Unavailable_rollout_images.event_message = "hi";
              event_images = Some [ "bad"; "good" ];
              event_image_details = [ "d1"; "d2" ];
              event_image_order = [ "inline"; "inline" ] }
          in
          Unavailable_rollout_images.replace_in_user_event
            (fun url -> url = "bad") event;
          event.event_images = Some [ "good" ]
          && event.event_image_details = [ "d2" ]
          && event.event_message = "hi\n" ^ Fs.unavailable_image_text) );
    ( "traverse_dispatch_missing_root_empty_page",
      (let config =
         List_core.get_threads_config [] None None "openai"
       in
       match
         traverse_directories_for_paths "/nonexistent-xyz-r29" 10 None
           List_core.Created_at config
       with
       | Ok page -> page.List_core.page_items = []
       | Error _ -> false)
      && (let config =
            List_core.get_threads_config [] None None "openai"
          in
          match
            traverse_flat_paths "/nonexistent-xyz-r29" 10 None
              List_core.Updated_at config
          with
          | Ok page -> page.List_core.page_num_scanned_files = 0
          | Error _ -> false) );
    ( "scan_collect_dirs_files_flat_day",
      (let scan = { Scan.scan_cancelled = ref false } in
       Scan.check_cancelled scan = Ok ()
       && run_scan (fun _ -> Ok 7) = Ok 7
       && collect_dirs_desc_sync "/nonexistent-r29-scan-9f3"
            (fun s -> int_of_string_opt s) scan
          |> is_error
       && collect_files "/nonexistent-r29-scan-9f3" (fun _ _ -> Some 1) scan
          |> is_error
       && (let scanned = ref 0 in
           is_error
             (collect_flat_rollout_files_sync "/nonexistent-r29-scan-9f3" scanned
                scan))
       && is_error (collect_rollout_day_files_sync "/nonexistent-r29-scan-9f3" scan))
      && Scan.check_cancelled { Scan.scan_cancelled = ref true }
         = Error "rollout scan cancelled" );
    ( "persistence_metrics_private_ops",
      (let totals = { totals_items = 0L; totals_payload_bytes = 0L } in
       add_to_totals totals (Some 10L);
       add_to_totals totals None;
       totals.totals_items = 2L && totals.totals_payload_bytes = 10L)
      && response_item_type (J.Object [ ("type", J.String "message") ])
         = "response.message"
      && response_item_type (J.Object []) = "response.other"
      && Persistence_metrics.saturating_i64 (-1L) = Int64.max_int
      && Rollout_persistence_telemetry.enabled_metrics true (Some "m")
         = Some "m"
      && Rollout_persistence_telemetry.enabled_metrics false (Some "m")
         = None
      && (let sink = ref [] in
          record_item_bytes sink "persist" "kept" "response_item" 42L;
          match !sink with
          | [ (name, 42L, tags) ] ->
              name = "codex.rollout.persistence.item_bytes_v2"
              && List.assoc_opt "sample_rate" tags = Some "0.01"
          | _ -> false) );
    ( "finish_turn_boundary_and_completed",
      (let state =
         { active_totals = None;
           pending_totals =
             { totals_items = 9L; totals_payload_bytes = 9L } }
       in
       let update = { completed_turns = []; boundary_errors = [] } in
       finish_turn state (Some 1L) "completed" "turn_complete" update;
       update.boundary_errors = [ "turn_complete" ]
       && state.pending_totals.totals_items = 0L)
      && (let totals =
            { totals_items = 1L; totals_payload_bytes = 2L }
          in
          let state =
            { active_totals = Some totals;
              pending_totals =
                { totals_items = 0L; totals_payload_bytes = 0L } }
          in
          let update = { completed_turns = []; boundary_errors = [] } in
          finish_turn state (Some 3L) "completed" "turn_complete" update;
          List.length update.completed_turns = 1
          && totals.totals_payload_bytes = 5L) );
    ( "recorder_task_and_retain_and_ghost",
      (let task = Rollout_writer_task.create () in
       Rollout_writer_task.set_handle task (fun () -> Ok ());
       Rollout_writer_task.mark_failed task
         { io_kind = "other"; io_message = "x" };
       wait_for_exit task = Ok ()
       && task.Rollout_writer_task.task_terminal_failure
          = Some { io_kind = "other"; io_message = "x" }
       && wait_for_exit task = Ok ())
      && clone_io_error { io_kind = "k"; io_message = "m" }
         = { io_kind = "k"; io_message = "m" }
      && retain_entries_not_marked [ 1; 2; 3 ] [ false; true; false ]
         = [ 1; 3 ]
      && is_legacy_ghost_snapshot_response_item
           (J.Object [ ("type", J.String "ghost_snapshot") ])
      && not
           (is_legacy_ghost_snapshot_response_item
              (J.Object [ ("type", J.String "message") ])) );
    ( "fill_missing_and_filter_and_list_from_files",
      fill_missing_thread_item_metadata_from_state_db None
        List_core.threads_page_empty
      = List_core.threads_page_empty
      && filter_thread_items_by_search_term "/nonexistent-xyz-r29" []
           (Some "x")
         = Ok []
      && filter_thread_items_by_search_term "/nonexistent-xyz-r29" [] None
         = Ok []
      && (let config =
            List_core.get_threads_config [] None None "openai"
          in
          match
            list_threads_from_files_desc "/nonexistent-xyz-r29" 10 None
              List_core.Created_at config None
          with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false)
      && (let config =
            List_core.get_threads_config [] None None "openai"
          in
          match
            list_threads_from_files_asc "/nonexistent-xyz-r29" 10 None
              List_core.Created_at config (Some "x")
          with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false)
      && (let config =
            List_core.get_threads_config [] None None "openai"
          in
          match
            list_threads_from_files_desc_unfiltered "/nonexistent-xyz-r29"
              10 None List_core.Created_at config
          with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false) );
    ( "writer_state_machine",
      (let path =
         Filename.temp_file "occx-r29-writer" ".jsonl"
       in
       Sys.remove path;
       let state =
         Rollout_writer_state.create path
           (Some (J.Object [ ("id", J.String "t1") ], J.Null))
           true
       in
       let deferred = Rollout_writer_state.is_deferred state in
       Rollout_writer_state.add_items state
         [ J.Object [ ("type", J.String "event_msg") ] ];
       let result =
         Rollout_writer_state.write_pending_with_recovery state "flush"
       in
       let lines =
         match Fs.read_rollout_lines path with
         | Ok lines -> lines
         | Error _ -> []
       in
       Sys.remove path;
       deferred && result = Ok () && List.length lines = 2
       && state.Rollout_writer_state.writer_pending = []
       && state.Rollout_writer_state.writer_creation_meta_flushed) );
    ( "rollout_writer_commands_and_cwd_matches",
      (let path = Filename.temp_file "occx-r29-cmd" ".jsonl" in
       Sys.remove path;
       let state =
         Rollout_writer_state.create path
           (Some (J.Object [ ("id", J.String "t1") ], J.Null))
           true
       in
       let result =
         rollout_writer state
           [ Cmd_read_unpersisted_session_meta;
             Cmd_add_items [ J.Object [ ("type", J.String "event_msg") ] ];
             Cmd_flush; Cmd_discard; Cmd_persist ]
       in
       (try Sys.remove path with Sys_error _ -> ());
       match result with
       | Ok acks -> List.length acks = 2
       | Error _ -> false)
      && cwd_matches "/tmp" "/tmp"
      && not (cwd_matches "/tmp" "/nonexistent-xyz-r29-abc") );
    ( "search_private_helpers",
      Path_from_rg_bytes_unix.path_from_rg_bytes "/a/b" = "/a/b"
      && Path_from_rg_bytes_windows.path_from_rg_bytes "/a/b" = "/a/b"
      && rollout_contains "/nonexistent-xyz-r29" (fun _ -> true) |> is_error
      && content_item_text
           (J.Object
              [ ("type", J.String "input_text");
                ("text", J.String "hi") ])
         = Some "hi"
      && content_item_text
           (J.Object [ ("type", J.String "input_image") ])
         = None
      && conversation_text_from_item
           (J.Object
              [ ("type", J.String "event_msg");
                ("payload",
                 J.Object
                   [ ("type", J.String "agent_message");
                     ("message", J.String "  hello  ") ]) ])
         = Some "hello"
      && conversation_text_from_item
           (J.Object [ ("type", J.String "session_meta") ])
         = None
      && char_start_before "a\xC3\xA9b" 3 1 = 0
      && char_start_before "a\xC3\xA9b" 3 0 = 1
      && char_end_after "a\xC3\xA9b" 1 1 = 3
      && char_end_after "ab" 0 5 = 2 );
    ( "cancellable_and_session_index_scan",
      Cancellable_reader.check_cancelled (fun () -> true)
      = Error "rollout read cancelled"
      && Cancellable_reader.check_cancelled (fun () -> false) = Ok ()
      && is_error
           (scan_index_from_end_for_each "/nonexistent-xyz-r29"
              (fun _ -> Ok None)) );
    ( "state_db_try_init_and_warning",
      try_init_with_roots
        ~init:(fun _ _ -> Ok "runtime")
        ~wait_for_gate:(fun _ _ _ lease ->
          if lease = None then Ok () else Error "lease")
        ~close:(fun _ -> ())
        "/home" "/home/sqlite" "openai"
      = Ok "runtime"
      && try_init_with_roots_and_backfill_lease
           ~init:(fun _ _ -> Ok "runtime")
           ~wait_for_gate:(fun _ _ _ lease ->
             if lease = Some 30L then Ok () else Error "lease")
           ~close:(fun _ -> ())
           "/home" "/home/sqlite" "openai" 30L
         = Ok "runtime"
      && (let closed = ref false in
          is_error
            (try_init_with_roots_inner
               ~init:(fun _ _ -> Ok "runtime")
               ~wait_for_gate:(fun _ _ _ _ -> Error "gate")
               ~close:(fun _ -> closed := true)
               "/home" "/home/sqlite" "openai" None)
          && !closed)
      && emit_startup_warning "careful" = "careful" );
    ( "access_metadata_externs_off_macos",
      Access_metadata.acl_get_fd 0 = None
      && Access_metadata.acl_get_entry 0 0 = None
      && Access_metadata.acl_get_tag_type 0 = None
      && Access_metadata.acl_get_permset_mask_np 0 = None
      && Access_metadata.acl_init 1 = None
      && Access_metadata.acl_set_fd 0 0 = -1
      && Access_metadata.acl_free 0 = -1 );
  ]

let check_count = List.length checks
