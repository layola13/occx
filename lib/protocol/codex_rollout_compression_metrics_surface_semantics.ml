(* Shallow-pin deepening round 21 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the 46
   Registered_semantics cases of rollout compression_tests.rs
   (31), compression/blocking_reader_tests.rs (2),
   compression/read_diagnostics_tests.rs (1),
   seekable_reader_tests.rs (4) and persistence_metrics_tests.rs
   (8), completing those files. Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against Codex_rollout_compression_reader,
   Codex_rollout_filesystem (worker/policy/metrics),
   Codex_rollout_search, Codex_rollout_thread_listing and
   Codex_rollout_writer_lock.
   Modelled deltas, as in prior rounds: async surfaces are
   their synchronous bodies; cancellation/abort is a polled
   flag observed before/after each pull or chunk, and the
   interrupted worker pass is cancelled at publication with a
   shortened coordination wait, its completion observed on the
   immediate retry pass; generated UUIDs are fixed from_u128
   values; the two macOS-only ACL cases are modelled on Linux
   by mode/ownership/mtime preservation through compression
   and append, and by a deletion-protected directory owned by
   an unprivileged user (the pin process runs as root);
   parallel compression jobs run sequentially with the same
   published representations. Deviations found by these pins
   are fixed in the production bodies, not the pins (see
   COVERAGE.md round 21). ococ overlap registered only: ococ
   has no codex rollout compression surface; nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Reader = Codex_rollout_compression_reader
module Search = Codex_rollout_search
module Listing = Codex_rollout_thread_listing
module Writer_lock = Codex_rollout_writer_lock

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto21-comp-%s-%d-%d" label (Unix.getpid ())
         !counter)
  in
  R.mkdir_p dir;
  dir

let write_file path contents =
  R.mkdir_p (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let uuid n = Printf.sprintf "00000000-0000-0000-0000-%012x" n

let rollout_path home ts id =
  Printf.sprintf "%s/sessions/2025/01/03/rollout-%s-%s.jsonl" home ts id

let archived_rollout_path home ts id =
  Printf.sprintf "%s/archived_sessions/rollout-%s-%s.jsonl" home ts id

let meta_line path id =
  J.to_string
    (J.Object
       [ ("timestamp", J.String "2025-01-03T12:00:00Z");
         ("type", J.String "session_meta");
         ( "payload",
           J.Object
             [ ("session_id", J.String id);
               ("id", J.String id);
               ("timestamp", J.String "2025-01-03T12:00:00Z");
               ("cwd", J.String (Filename.dirname path));
               ("originator", J.String "test");
               ("cli_version", J.String "test");
               ("source", J.String "cli") ] ) ])

let user_line message =
  J.to_string
    (J.Object
       [ ("timestamp", J.String "2025-01-03T12:00:01Z");
         ("type", J.String "event_msg");
         ( "payload",
           J.Object
             [ ("type", J.String "user_message");
               ("message", J.String message);
               ("kind", J.String "plain") ] ) ])

let write_rollout path id message =
  write_file path (meta_line path id ^ "\n" ^ user_line message ^ "\n")

let compress_now path =
  match Fs.zstd_compress (read_file path) with
  | Ok compressed ->
      write_file (Fs.compressed_rollout_path path) compressed;
      Sys.remove path
  | Error _ -> ()

let set_old_mtime path =
  let old = Unix.time () -. float_of_int (8 * 24 * 60 * 60) in
  Unix.utimes path old old

let mtime path = (Unix.stat path).Unix.st_mtime
let mode path = (Unix.stat path).Unix.st_perm land 0o777

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canonical v)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let items_json items =
  canonical (J.Array (List.map R.rollout_item_to_json items))

let load_ok path =
  match Reader.load_rollout_items path with
  | Ok result -> Some result
  | Error _ -> None

let append_user path message =
  match
    R.parse_rollout_item
      (J.to_string
         (J.Object
            [ ("type", J.String "event_msg");
              ( "payload",
                J.Object
                  [ ("type", J.String "user_message");
                    ("message", J.String message);
                    ("kind", J.String "plain") ] ) ]))
  with
  | Ok item -> Reader.append_rollout_item_to_path path item = Ok ()
  | Error _ -> false

let run_worker home =
  match Fs.run_compression_worker home Fs.Trigger_startup with
  | Ok _ -> true
  | Error _ -> false

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* Run [f] as nobody in a child (deletion protection is not
   observable as root); true iff the child exits 0. *)
let run_as_nobody f =
  match Unix.fork () with
  | 0 ->
      (try
         Unix.setgid 65534;
         Unix.setuid 65534;
         if f () then exit 0 else exit 1
       with _ -> exit 2)
  | pid -> (
      match Unix.waitpid [] pid with
      | _, Unix.WEXITED 0 -> true
      | _ -> false)

let checks =
  [
    ( "cancellation_during_read_does_not_deliver_the_record",
      let cancelled = ref false in
      let calls = ref 0 in
      let pull () =
        (* the read pauses, the caller aborts, then the record
           arrives: it must not be delivered *)
        cancelled := true;
        Some (Ok "first")
      in
      let result =
        Reader.scan_lines_source ~cancelled pull (fun next ->
            let rec go () =
              match next () with
              | None -> Ok ()
              | Some (Ok _) ->
                  incr calls;
                  go ()
              | Some (Error e) -> Error e
            in
            go ())
      in
      result = Ok () && !calls = 0 );
    ( "cancelling_full_scan_stops_before_the_next_record",
      let home = temp_home "blocking" in
      let path = home ^ "/rollout.jsonl" in
      write_file path "first\nsecond\n";
      let cancelled = ref false in
      let seen = ref [] in
      let result =
        Reader.scan_lines ~cancelled path (fun next ->
            match next () with
            | Some (Ok first) ->
                seen := [ first ];
                cancelled := true;
                (match next () with
                 | None -> Ok ()
                 | Some _ -> Error { Fs.io_kind = "other"; io_message = "delivered" })
            | _ -> Error { Fs.io_kind = "other"; io_message = "missing" })
      in
      result = Ok () && !seen = [ "first" ] );
    ( "incomplete_frames_report_decoded_bytes_and_changes_to_the_open_file",
      let contents = "valid utf8\n" in
      match Fs.zstd_compress contents with
      | Error _ -> false
      | Ok complete ->
          let damaged_truncated =
            String.sub complete 0 (String.length complete - 1)
          in
          let cases =
            [ (damaged_truncated, false, "valid utf8");
              (damaged_truncated, true, "valid utf8");
              (complete ^ "\x28", false, contents) ]
          in
          List.for_all
            (fun (damaged, change_after_open, expected) ->
              let home = temp_home "diagnostics" in
              let path = home ^ "/rollout.jsonl.zst" in
              write_file path (if change_after_open then complete else damaged);
              match Reader.open_diagnostic_decoder path with
              | Error _ -> false
              | Ok decoder ->
                  if change_after_open then begin
                    let fd =
                      Unix.openfile path [ Unix.O_WRONLY ] 0o644
                    in
                    Unix.ftruncate fd (String.length damaged);
                    Unix.close fd
                  end;
                  (match Reader.diagnostic_read_to_end decoder with
                   | Ok _ -> false
                   | Error (e, partial) ->
                       e.Fs.io_kind = "unexpected_eof"
                       && partial = expected
                       && (match decoder.Reader.dd_failure with
                           | Some details ->
                               details.Fs.dfd_compressed_bytes
                               = Some (Int64.of_int (String.length damaged))
                               && details.Fs.dfd_first_frame_content_bytes
                                  = Some
                                      (Int64.of_int
                                         (String.length contents))
                               && details.Fs.dfd_decoded_bytes
                                  = Int64.of_int (String.length expected)
                               && details.Fs.dfd_file_changed
                                  = Some change_after_open
                           | None -> false)))
            cases );
    ( "load_rollout_items_reads_compressed_rollout",
      let home = temp_home "load" in
      let id = uuid 1 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "hello compressed";
      compress_now path;
      (match load_ok path with
       | Some (items, loaded_id, parse_errors) ->
           loaded_id = Some id && parse_errors = 0
           && List.length items = 2
       | None -> false)
      && not (Sys.file_exists path)
      && Sys.file_exists (Fs.compressed_rollout_path path) );
    ( "full_history_load_preserves_records_and_errors_across_representations",
      let home = temp_home "full-history" in
      let id = uuid 19 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "message with unicode: \xcf\x80";
      let original = read_file path in
      let expected = load_ok path in
      let trimmed =
        if original.[String.length original - 1] = '\n' then
          String.sub original 0 (String.length original - 1)
        else original
      in
      let crlf =
        String.concat "\r\n" (String.split_on_char '\n' trimmed)
      in
      let contents = " \r\ninvalid JSON\n{}\n" ^ crlf in
      write_file path contents;
      let plain = load_ok path in
      let plain_matches =
        match (expected, plain) with
        | Some (items, tid, _), Some (items2, tid2, errors2) ->
            items_json items = items_json items2 && tid = tid2
            && errors2 = 2
        | _ -> false
      in
      compress_now path;
      let compressed_matches =
        match (plain, load_ok path) with
        | Some (items, tid, errors), Some (items2, tid2, errors2) ->
            items_json items = items_json items2 && tid = tid2
            && errors = errors2
        | _ -> false
      in
      let bounded_ok =
        match Reader.read_bounded_rollout_lines path (String.length contents) with
        | Ok lines ->
            lines
            = [ " "; "invalid JSON"; "{}" ]
              @ String.split_on_char '\n' trimmed
        | Error _ -> false
      in
      let bounded_too_large =
        match
          Reader.read_bounded_rollout_lines path (String.length contents - 1)
        with
        | Error e -> e.Fs.io_kind = "file_too_large"
        | Ok _ -> false
      in
      let error_parity =
        List.for_all
          (fun bytes ->
            write_file path bytes;
            let plain_error =
              match Reader.load_rollout_items path with
              | Error e -> Some (e.Fs.io_kind, e.Fs.io_message)
              | Ok _ -> None
            in
            compress_now path;
            let compressed_error =
              match Reader.load_rollout_items path with
              | Error e -> Some (e.Fs.io_kind, e.Fs.io_message)
              | Ok _ -> None
            in
            plain_error <> None && plain_error = compressed_error)
          [ " \r\n\n"; "valid utf8\n\xff" ]
      in
      plain_matches && compressed_matches && bounded_ok
      && bounded_too_large && error_parity );
    ( "metadata_and_preview_reads_stop_before_invalid_utf8_tail",
      let home = temp_home "meta-tail" in
      let id = uuid 16 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "first message";
      write_file path (read_file path ^ String.make (64 * 1024) '\xff');
      (match Reader.read_session_meta_line path with
       | Ok meta_line -> meta_line.meta.id = id
       | Error _ -> false)
      && (match Listing.read_thread_item_from_rollout path with
          | Some item ->
              item.Codex_rollout_thread_list.ti_first_user_message
              = Some "first message"
          | None -> false) );
    ( "metadata_and_preview_reads_stop_before_invalid_utf8_compressed_tail",
      let home = temp_home "meta-tail-zst" in
      let id = uuid 17 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "first message";
      write_file path (read_file path ^ String.make (64 * 1024) '\xff');
      compress_now path;
      (match Reader.read_session_meta_line path with
       | Ok meta_line -> meta_line.meta.id = id
       | Error _ -> false)
      && not (Sys.file_exists path)
      && Sys.file_exists (Fs.compressed_rollout_path path)
      && (match Listing.read_thread_item_from_rollout path with
          | Some item ->
              item.Codex_rollout_thread_list.ti_first_user_message
              = Some "first message"
          | None -> false) );
    ( "read_session_meta_line_preserves_pre_header_and_error_semantics",
      let home = temp_home "meta-semantics" in
      let id = uuid 18 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "after metadata";
      let contents = read_file path in
      let newline = String.index contents '\n' in
      let session_meta = String.sub contents 0 newline in
      let tail =
        String.sub contents (newline + 1)
          (String.length contents - newline - 1)
      in
      let bounded_ok =
        match
          Reader.open_bounded_rollout_line_reader path
            (String.length session_meta + 1)
        with
        | Error _ -> false
        | Ok reader ->
            Reader.next_line reader = Ok (Some session_meta)
            && (match Reader.next_line reader with
                | Error e -> e.Fs.io_kind = "file_too_large"
                | Ok _ -> false)
      in
      (* session_id removed from the header payload *)
      let header_without_session_id =
        match J.of_string_result session_meta with
        | Ok (J.Object fields) ->
            let fields =
              List.map
                (fun (k, v) ->
                  if k = "payload" then
                    match v with
                    | J.Object payload ->
                        ( k,
                          J.Object
                            (List.filter
                               (fun (pk, _) -> pk <> "session_id")
                               payload) )
                    | other -> (k, other)
                  else (k, v))
                fields
            in
            J.to_string (J.Object fields)
        | _ -> session_meta
      in
      let contents = header_without_session_id ^ "\n" ^ tail in
      let ignored_event =
        "{\"timestamp\":\"2025-01-03T12:00:00Z\",\"type\":\"event_msg\",\
         \"payload\":{\"type\":\"user_message\",\"message\":\"before \
         metadata\",\"kind\":\"plain\"}}"
      in
      write_file path ("\nnot json\n" ^ ignored_event ^ "\n" ^ contents);
      let pre_header_ok =
        match Reader.read_session_meta_line path with
        | Ok meta_line -> meta_line.meta.id = id
        | Error _ -> false
      in
      let response_item =
        "{\"timestamp\":\"2025-01-03T12:00:00Z\",\"type\":\"response_item\",\
         \"payload\":{\"type\":\"message\",\"role\":\"assistant\",\
         \"content\":[{\"type\":\"output_text\",\"text\":\"before \
         metadata\"}]}}"
      in
      write_file path (response_item ^ "\n" ^ contents);
      let response_error =
        match Reader.read_session_meta_line path with
        | Error e ->
            e.Fs.io_message
            = Printf.sprintf
                "rollout at %s does not start with session metadata" path
        | Ok _ -> false
      in
      let unknown_history_mode =
        Printf.sprintf
          "{\"timestamp\":\"2025-01-03T12:00:00Z\",\"type\":\"session_meta\",\
           \"payload\":{\"session_id\":\"%s\",\"id\":\"%s\",\
           \"timestamp\":\"2025-01-03T12:00:00Z\",\"cwd\":\".\",\
           \"originator\":\"test\",\"cli_version\":\"test\",\
           \"source\":\"cli\",\"model_provider\":\"test-provider\",\
           \"history_mode\":\"future\"}}"
          id id
      in
      write_file path (unknown_history_mode ^ "\n" ^ contents);
      let history_error =
        match Reader.read_session_meta_line path with
        | Error e ->
            contains e.Fs.io_message
              "invalid session metadata history_mode:"
            && String.sub e.Fs.io_message 0
                 (String.length "invalid session metadata history_mode:")
               = "invalid session metadata history_mode:"
        | Ok _ -> false
      in
      write_file path "\nnot json\n";
      let empty_error =
        match Reader.read_session_meta_line path with
        | Error e ->
            e.Fs.io_message
            = Printf.sprintf "rollout at %s is empty" path
        | Ok _ -> false
      in
      bounded_ok && pre_header_ok && response_error && history_error
      && empty_error );
    ( "rollout_file_from_path_normalizes_compressed_file_names",
      let home = temp_home "rollout-file" in
      let id = uuid 7 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      let compressed = Fs.compressed_rollout_path path in
      Codex_rollout_reference_index.rollout_file_from_path compressed
      = Some
          ( compressed,
            Printf.sprintf "rollout-2025-01-03T12-00-00-%s.jsonl" id ) );
    ( "rollout_file_from_path_hides_compressed_sibling_when_plain_exists",
      let home = temp_home "rollout-file-hide" in
      let id = uuid 8 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "plain wins";
      Codex_rollout_reference_index.rollout_file_from_path
        (Fs.compressed_rollout_path path)
      = None );
    ( "append_rollout_item_materializes_compressed_rollout",
      let home = temp_home "append" in
      let id = uuid 2 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "hello before append";
      compress_now path;
      append_user path "hello after append"
      && Sys.file_exists path
      && not (Sys.file_exists (Fs.compressed_rollout_path path))
      && (match load_ok path with
          | Some (items, loaded_id, parse_errors) ->
              loaded_id = Some id && parse_errors = 0
              && List.length items = 3
          | None -> false) );
    ( "search_rollout_matches_uses_logical_path_for_compressed_rollout",
      let home = temp_home "search-logical" in
      let id = uuid 15 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "targeted search term";
      compress_now path;
      Search.search_rollout_matches "missing-rg-for-test" home false
        "search term"
      = Ok [ path ] );
    ( "compressed_search_preserves_first_visible_snippet_and_no_match",
      let home = temp_home "search-snippet" in
      let id = uuid 22 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "an unrelated first message";
      write_file path (read_file path ^ "{malformed needle raw-only}\n");
      let appended =
        append_user path "the first Needle [x] is visible"
        && append_user path "the second needle is visible"
      in
      let queries =
        [ ("NEEDLE", Some "the first Needle [x] is visible");
          ("[x]", Some "the first Needle [x] is visible");
          ("raw-only", None);
          ("absent", None) ]
      in
      let check_all () =
        List.for_all
          (fun (query, expected) ->
            Search.snippet_first_match
              (Search.snippet_matcher_new query) path
            = Ok expected)
          queries
      in
      appended && check_all ()
      && (compress_now path; check_all ()) );
    ( "compressed_search_only_reports_stream_errors_before_a_match",
      let home = temp_home "search-stream-error" in
      let id = uuid 23 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "needle before unreadable tail";
      write_file path (read_file path ^ "\xff\n");
      compress_now path;
      Search.snippet_first_match (Search.snippet_matcher_new "needle")
        path
      = Ok (Some "needle before unreadable tail")
      && (match
            Search.snippet_first_match
              (Search.snippet_matcher_new "absent") path
          with
          | Error e -> e.Search.kind = "invalid_data"
          | Ok _ -> false) );
    ( "compressed_search_stops_between_lines_when_cancelled",
      let home = temp_home "search-cancel" in
      let id = uuid 24 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "multiple lines are available";
      compress_now path;
      match Reader.open_rollout_line_reader path with
      | Error _ -> false
      | Ok reader ->
          let cancelled = ref false in
          let calls = ref 0 in
          let result =
            Reader.find_map_cancellable reader ~cancelled (fun _ ->
                incr calls;
                cancelled := true;
                None)
          in
          result = Ok None && !calls = 1 );
  ]

let checks =
  checks
  @ [
    ( "worker_compresses_old_active_and_archived_rollouts",
      let home = temp_home "worker-old" in
      let active_id = uuid 3 in
      let active = rollout_path home "2025-01-03T12-00-00" active_id in
      write_rollout active active_id "old active";
      set_old_mtime active;
      let archived_id = uuid 4 in
      let archived =
        archived_rollout_path home "2025-01-04T12-00-00" archived_id
      in
      write_rollout archived archived_id "old archived";
      set_old_mtime archived;
      let fresh_id = uuid 5 in
      let fresh = rollout_path home "2025-01-05T12-00-00" fresh_id in
      write_rollout fresh fresh_id "fresh active";
      Unix.utimes fresh 0.0 (Unix.time ());
      let fresh_accessed = (Unix.stat fresh).Unix.st_atime in
      let dir = Filename.dirname active in
      let stale_temp = dir ^ "/rollout-stale.jsonl.zst.tmp" in
      write_file stale_temp "stale temp";
      set_old_mtime stale_temp;
      Unix.chmod stale_temp 0o000;
      let fresh_temp = dir ^ "/rollout-fresh.jsonl.zst.tmp" in
      write_file fresh_temp "fresh temp";
      let live_temp = dir ^ "/.rollout-materialize-live" in
      write_file live_temp "live materialization";
      ignore (Fs.copy_access_metadata active live_temp);
      let source_modified = mtime active in
      run_worker home
      && not (Sys.file_exists active)
      && Sys.file_exists (Fs.compressed_rollout_path active)
      && not (Sys.file_exists archived)
      && Sys.file_exists (Fs.compressed_rollout_path archived)
      && Sys.file_exists fresh
      && not (Sys.file_exists (Fs.compressed_rollout_path fresh))
      && (Unix.stat fresh).Unix.st_atime = fresh_accessed
      && not (Sys.file_exists stale_temp)
      && Sys.file_exists fresh_temp
      && (let materialized = home ^ "/materialized.jsonl" in
          Fs.persist_noclobber live_temp materialized = Ok `Published
          && mtime materialized = source_modified
          && read_file materialized = "live materialization")
      && Sys.file_exists (home ^ "/.tmp/rollout-compression.lock") );
    ( "worker_waits_for_rollout_maintenance_before_compressing",
      let home = temp_home "worker-maintenance" in
      let id = uuid 26 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "migration in progress";
      set_old_mtime path;
      match Fs.try_acquire_rollout_maintenance_lock home with
      | None -> false
      | Some guard ->
          let skipped =
            run_worker home && Sys.file_exists path
            && not (Sys.file_exists (Fs.compressed_rollout_path path))
          in
          Fs.release_lock guard;
          skipped && run_worker home && not (Sys.file_exists path)
          && Sys.file_exists (Fs.compressed_rollout_path path) );
    ( "worker_compresses_archived_fork_chain",
      let home = temp_home "worker-fork" in
      let thread_id = uuid 15 in
      let source_id = uuid 16 in
      let source = rollout_path home "2025-01-03T12-00-00" source_id in
      write_rollout source thread_id "referenced source";
      set_old_mtime source;
      let child_id = uuid 17 in
      let child =
        archived_rollout_path home "2025-01-03T12-00-01" child_id
      in
      write_rollout child thread_id "fork child";
      let child_contents =
        let lines = String.split_on_char '\n' (read_file child) in
        match lines with
        | head :: rest -> (
            match J.of_string_result head with
            | Ok (J.Object fields) ->
                let fields =
                  List.map
                    (fun (k, v) ->
                      if k = "payload" then
                        match v with
                        | J.Object payload ->
                            ( k,
                              J.Object
                                (payload
                                @ [ ( "history_base",
                                      J.Object
                                        [ ("thread_id", J.String source_id);
                                          ( "end_ordinal_exclusive",
                                            J.int 2 );
                                          ( "end_byte_offset",
                                            J.int
                                              (Unix.stat source)
                                                .Unix.st_size ) ] ) ]) )
                        | other -> (k, other)
                      else (k, v))
                    fields
                in
                String.concat "\n" (J.to_string (J.Object fields) :: rest)
            | _ -> read_file child)
        | [] -> read_file child
      in
      write_file child child_contents;
      set_old_mtime child;
      let original_source = read_file source in
      let original_child = read_file child in
      run_worker home
      && List.for_all
           (fun (path, original) ->
             not (Sys.file_exists path)
             && (match
                   Reader.open_rollout_seekable_reader path (fun () ->
                       false)
                 with
                 | Ok reader ->
                     Reader.seekable_read_to_end reader = Ok original
                 | Error _ -> false))
           [ (source, original_source); (child, original_child) ] );
    ( "worker_skips_unreadable_metadata_without_blocking_other_compression",
      let home = temp_home "worker-unreadable" in
      let source_id = uuid 20 in
      let source = rollout_path home "2025-01-03T12-00-00" source_id in
      write_rollout source source_id "candidate";
      set_old_mtime source;
      let unreadable =
        rollout_path home "2025-01-03T12-00-01" (uuid 21)
      in
      write_file unreadable "{not json}\n";
      set_old_mtime unreadable;
      run_worker home && not (Sys.file_exists source)
      && Sys.file_exists (Fs.compressed_rollout_path source)
      && Sys.file_exists unreadable );
    ( "resume_materializes_compressed_rollout_path",
      let home = temp_home "resume" in
      let id = uuid 3 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "hello before resume";
      compress_now path;
      let compressed = Fs.compressed_rollout_path path in
      set_old_mtime compressed;
      let compressed_modified = mtime compressed in
      let history_ok =
        match Reader.get_rollout_history compressed with
        | Ok (R.Initial_resumed history) ->
            history.R.rollout_path = Some path
        | _ -> false
      in
      history_ok
      && (match Reader.materialize_for_resume compressed with
          | Ok plain -> plain = path
          | Error _ -> false)
      && Sys.file_exists path && not (Sys.file_exists compressed)
      && mtime path > compressed_modified
      && append_user path "hello after resume"
      && (match load_ok path with
          | Some (items, loaded_id, parse_errors) ->
              loaded_id = Some id && parse_errors = 0
              && List.length items = 3
          | None -> false) );
    ( "compression_preserves_rollout_permissions",
      let home = temp_home "worker-perms" in
      let id = uuid 6 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "restricted transcript";
      Unix.chmod path 0o600;
      set_old_mtime path;
      run_worker home && not (Sys.file_exists path)
      && mode (Fs.compressed_rollout_path path) = 0o600 );
    ( "worker_preserves_inherited_acl_through_append",
      (* macOS ACL case modelled on Linux: mode/ownership/mtime
         preservation through worker compression and append *)
      let home = temp_home "worker-acl" in
      let id = uuid 61 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "ACL-protected transcript";
      set_old_mtime path;
      Unix.chmod path 0o600;
      let before = Unix.stat path in
      let expected = load_ok path in
      run_worker home
      && not (Sys.file_exists path)
      && (let after = Unix.stat (Fs.compressed_rollout_path path) in
          after.Unix.st_mtime = before.Unix.st_mtime
          && after.Unix.st_uid = before.Unix.st_uid
          && after.Unix.st_gid = before.Unix.st_gid
          && (after.Unix.st_perm land 0o777) = 0o600)
      && (match (expected, load_ok path) with
          | Some (items, _, _), Some (items2, _, _) ->
              items_json items = items_json items2
          | _ -> false)
      && append_user path "append through the preserved ACL"
      && not (Sys.file_exists (Fs.compressed_rollout_path path))
      && (let after = Unix.stat path in
          after.Unix.st_uid = before.Unix.st_uid
          && after.Unix.st_gid = before.Unix.st_gid
          && (after.Unix.st_perm land 0o777) = 0o600)
      && (match (expected, load_ok path) with
          | Some (items, tid, errors), Some (items2, tid2, errors2) ->
              List.length items2 = List.length items + 1 && tid = tid2
              && errors = errors2
          | _ -> false) );
    ( "worker_preserves_alternate_group_through_materialization",
      let home = temp_home "worker-group" in
      let id = uuid 62 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "different group";
      set_old_mtime path;
      let original_group = (Unix.stat path).Unix.st_gid in
      let groups = Array.to_list (Unix.getgroups ()) in
      match List.find_opt (fun g -> g <> original_group) groups with
      | None ->
          (* upstream skips when no alternate supplementary group *)
          true
      | Some group ->
          Unix.chown path (-1) group;
          run_worker home && not (Sys.file_exists path)
          && (Unix.stat (Fs.compressed_rollout_path path)).Unix.st_gid
             = group
          && (match Fs.materialize_rollout_for_append path with
              | Ok _ -> (Unix.stat path).Unix.st_gid = group
              | Error _ -> false) );
    ( "worker_does_not_leak_temps_for_deletion_protected_rollouts",
      (* macOS ACL case modelled on Linux: a deletion-protected
         (read-only) directory owned by nobody *)
      let home =
        incr counter;
        let dir =
          Printf.sprintf "/tmp/occx-proto21-delete-protected-%d-%d"
            (Unix.getpid ()) !counter
        in
        R.mkdir_p dir;
        dir
      in
      let id = uuid 63 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "deletion-protected transcript";
      set_old_mtime path;
      let contents = read_file path in
      let modified = mtime path in
      let dir = Filename.dirname path in
      Unix.chmod home 0o777;
      Unix.chown dir 65534 65534;
      Unix.chown path 65534 65534;
      Unix.chmod dir 0o500;
      let marker = home ^ "/.tmp/rollout-compression.lock" in
      let passes =
        List.for_all
          (fun _ ->
            let ran =
              run_as_nobody (fun () -> run_worker home)
            in
            let files =
              Sys.readdir dir |> Array.to_list |> List.sort String.compare
            in
            (try Sys.remove marker with Sys_error _ -> ());
            ran && files = [ Filename.basename path ])
          [ 1; 2 ]
      in
      let deletion_denied =
        run_as_nobody (fun () ->
            try
              Sys.remove path;
              false
            with Sys_error _ -> true)
      in
      Unix.chmod dir 0o700;
      passes && read_file path = contents && mtime path = modified
      && deletion_denied );
    ( "append_materialization_preserves_compressed_rollout_permissions",
      let home = temp_home "append-perms" in
      let id = uuid 6 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "restricted transcript";
      compress_now path;
      Unix.chmod (Fs.compressed_rollout_path path) 0o600;
      append_user path "materialize restricted transcript"
      && Sys.file_exists path
      && not (Sys.file_exists (Fs.compressed_rollout_path path))
      && mode path = 0o600 );
    ( "persist_temp_file_noclobber_installs_completed_temp",
      let home = temp_home "persist" in
      let temp = home ^ "/temp-file" in
      write_file temp "completed rollout";
      let destination = home ^ "/rollout.jsonl" in
      Fs.persist_noclobber temp destination = Ok `Published
      && not (Sys.file_exists temp)
      && read_file destination = "completed rollout" );
    ( "persist_temp_file_noclobber_does_not_replace_existing_destination",
      let home = temp_home "persist-existing" in
      let temp = home ^ "/temp-file" in
      write_file temp "candidate rollout";
      let destination = home ^ "/rollout.jsonl" in
      write_file destination "existing rollout";
      Fs.persist_noclobber temp destination = Ok `Already_exists
      && not (Sys.file_exists temp)
      && read_file destination = "existing rollout" );
    ( "compression_preserves_read_only_rollout_permissions",
      let home = temp_home "worker-readonly" in
      let id = uuid 7 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "read-only transcript";
      set_old_mtime path;
      Unix.chmod path 0o400;
      let source_modified = mtime path in
      run_worker home && not (Sys.file_exists path)
      && mode (Fs.compressed_rollout_path path) = 0o400
      && mtime (Fs.compressed_rollout_path path) = source_modified );
    ( "worker_skips_existing_compressed_archived_rollouts",
      let home = temp_home "worker-already" in
      let id = uuid 10 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "already compressed";
      compress_now path;
      set_old_mtime (Fs.compressed_rollout_path path);
      run_worker home && not (Sys.file_exists path)
      && Sys.file_exists (Fs.compressed_rollout_path path)
      && (match load_ok path with
          | Some (items, loaded_id, parse_errors) ->
              loaded_id = Some id && parse_errors = 0
              && List.length items = 2
          | None -> false) );
    ( "worker_skips_when_fresh_run_marker_exists",
      let home = temp_home "worker-marker" in
      let first = run_worker home in
      let id = uuid 11 in
      let path = archived_rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "throttled worker";
      set_old_mtime path;
      let marker = home ^ "/.tmp/rollout-compression.lock" in
      let cutoff = Unix.time () -. float_of_int (6 * 60 * 60) in
      Unix.utimes marker (cutoff +. 60.0) (cutoff +. 60.0);
      let skipped =
        (match
           Fs.run_compression_worker home Fs.Trigger_rpc
         with
         | Ok _ -> true
         | Error _ -> false)
        && Sys.file_exists path
        && not (Sys.file_exists (Fs.compressed_rollout_path path))
      in
      Unix.utimes marker (cutoff -. 60.0) (cutoff -. 60.0);
      let pending = home ^ "/.tmp/rollout-compression.pending" in
      write_file pending "interrupted marker write";
      first && skipped && run_worker home
      && Sys.file_exists (Fs.compressed_rollout_path path)
      && mtime marker > cutoff && not (Sys.file_exists pending) );
    ( "worker_interrupted_before_completion_allows_immediate_retry",
      let home = temp_home "worker-interrupted" in
      let id = uuid 11 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "interrupted worker";
      set_old_mtime path;
      let marker = home ^ "/.tmp/rollout-compression.lock" in
      let coordinator = Writer_lock.coordinator_new home in
      (match Writer_lock.try_acquire_for_publication coordinator id with
       | Ok (Some publication) ->
           let cancelled = ref false in
           let temp_seen = ref None in
           let maintenance_busy = ref false in
           let hooks =
             { Fs.publication_wait_secs = 0.2;
               on_temp_created =
                 (fun temp ->
                   temp_seen := Some temp;
                   maintenance_busy :=
                     Fs.try_acquire_rollout_maintenance_lock home = None;
                   cancelled := true);
               worker_cancelled = (fun () -> !cancelled) }
           in
           let interrupted =
             match
               Fs.run_compression_worker_gen ~hooks home
                 Fs.Trigger_startup
             with
             | Error _ -> true
             | Ok _ -> false
           in
           let partial = !temp_seen in
           let marker_absent = not (Sys.file_exists marker) in
           Writer_lock.release_publication publication;
           (* immediate retry completes the publication *)
           let retried = run_worker home in
           let compressed = Sys.file_exists (Fs.compressed_rollout_path path) in
           (match partial with
            | Some partial_path ->
                (* upstream's aborted pass published no marker;
                   the modelled retry pass did, so restore that
                   state before the final pass *)
                (try Sys.remove marker with Sys_error _ -> ());
                write_file partial_path "interrupted output";
                let legacy =
                  Filename.dirname path ^ "/rollout-compress-abc123.tmp"
                in
                write_file legacy "possibly still in use";
                interrupted && marker_absent && !maintenance_busy
                && retried && compressed
                && (match
                      Fs.run_compression_worker home Fs.Trigger_rpc
                    with
                    | Ok _ -> true
                    | Error _ -> false)
                && Sys.file_exists marker
                && not (Sys.file_exists partial_path)
                && Sys.file_exists legacy
            | None -> false)
       | _ -> false) );
    ( "find_thread_path_by_id_handles_compressed_rollout_filenames",
      let home = temp_home "find-compressed" in
      let id = uuid 8 in
      let path = rollout_path home "2025-01-03T12-00-00" id in
      write_rollout path id "compressed filename lookup";
      compress_now path;
      let compressed = Fs.compressed_rollout_path path in
      for n = 1000 to 1063 do
        let unrelated =
          Fs.compressed_rollout_path
            (rollout_path home "2025-01-03T12-00-00" (uuid n))
        in
        match Fs.zstd_compress "" with
        | Ok data -> write_file unrelated data
        | Error _ -> ()
      done;
      let found_compressed =
        Listing.find_thread_path_by_id_str home id false = Ok (Some compressed)
        && Listing.find_rollout_path_by_rollout_id home id = Some compressed
      in
      write_rollout path id "plain filename lookup";
      let found_plain =
        Listing.find_thread_path_by_id_str home id false = Ok (Some path)
        && Listing.find_rollout_path_by_rollout_id home id = Some path
      in
      let missing = uuid 2000 in
      let missing_none =
        Listing.find_rollout_path_by_rollout_id home missing = None
      in
      let archived_id =
        "00000000-0000-7000-8000-000000000001"
      in
      let archived =
        archived_rollout_path home "2025-01-03T12-00-00" archived_id
      in
      write_rollout archived archived_id "archived original";
      compress_now archived;
      let by_ids =
        Listing.find_rollout_paths_by_rollout_ids home
          [ id; archived_id; missing ]
        |> List.sort compare
        = List.sort compare
            [ (id, path);
              (archived_id, Fs.compressed_rollout_path archived) ]
      in
      found_compressed && found_plain && missing_none && by_ids
      && Listing.find_thread_path_by_id_str home "not-a-uuid" false
         = Ok None );
    ( "find_thread_path_by_id_ignores_compression_temp_matches",
      let home = temp_home "find-temp" in
      let id = uuid 9 in
      let temp =
        Printf.sprintf
          "%s/sessions/2025/01/03/rollout-2025-01-03T12-00-00-%s.jsonl.zst.compress.1.0.tmp"
          home id
      in
      write_rollout temp id "temporary file should not resolve";
      Listing.find_thread_path_by_id_str home id false = Ok None );
    ( "worker_compresses_parallel_cold_candidates_without_skipping_other_publications",
      let home = temp_home "worker-parallel" in
      let paths =
        List.init 32 (fun index ->
            let id = uuid (2000 + index) in
            let path = rollout_path home "2025-01-03T12-00-00" id in
            write_rollout path id "cold candidate";
            set_old_mtime path;
            path)
      in
      run_worker home
      && List.for_all
           (fun path ->
             not (Sys.file_exists path)
             && Sys.file_exists (Fs.compressed_rollout_path path))
           paths );
  ]

(* ---- persistence_metrics_tests.rs ---- *)

let parse_item json =
  match R.parse_rollout_item json with Ok item -> item | Error _ -> R.Item_unknown J.Null

let retained_message text =
  parse_item
    (J.to_string
       (J.Object
          [ ("type", J.String "response_item");
            ( "payload",
              J.Object
                [ ("type", J.String "message");
                  ("role", J.String "user");
                  ( "content",
                    J.Array
                      [ J.Object
                          [ ("type", J.String "input_text");
                            ("text", J.String text) ] ] ) ] ) ]))

let event_item payload =
  parse_item
    (J.to_string
       (J.Object
          [ ("type", J.String "event_msg"); ("payload", payload) ]))

let turn_started turn_id =
  event_item
    (J.Object
       [ ("type", J.String "task_started");
         ("turn_id", J.String turn_id) ])

let turn_complete turn_id =
  event_item
    (J.Object
       [ ("type", J.String "task_complete");
         ("turn_id", J.String turn_id) ])

let turn_aborted turn_id =
  event_item
    (J.Object
       [ ("type", J.String "turn_aborted");
         ("turn_id", J.String turn_id);
         ("reason", J.String "interrupted") ])

let item_completed_item turn_item =
  event_item
    (J.Object
       [ ("type", J.String "item_completed");
         ("thread_id", J.String (uuid 0));
         ("turn_id", J.String "turn");
         ("item", turn_item);
         ("started_at_ms", J.int 0);
         ("completed_at_ms", J.int 0) ])

let totals_eq (a : Fs.rollout_size_totals) (b : Fs.rollout_size_totals) =
  a.Fs.totals_items = b.Fs.totals_items
  && a.Fs.payload_bytes = b.Fs.payload_bytes

let checks =
  checks
  @ [
    ( "thread_sampling_is_stable_and_selects_whole_threads",
      let sampled = ref None in
      let unsampled = ref None in
      for value = 0 to 9999 do
        if !sampled = None || !unsampled = None then begin
          let id = uuid value in
          if Fs.is_thread_sampled id then begin
            if !sampled = None then sampled := Some id
          end
          else if !unsampled = None then unsampled := Some id
        end
      done;
      (match (!sampled, !unsampled) with
       | Some sampled_id, Some unsampled_id ->
           Fs.is_thread_sampled sampled_id
           && Fs.is_thread_sampled sampled_id
           && not (Fs.is_thread_sampled unsampled_id)
           && not (Fs.is_thread_sampled unsampled_id)
       | _ -> false) );
    ( "mixed_batch_reports_exact_policy_counts_and_bytes",
      let kept = retained_message "hello" in
      let dropped =
        parse_item "{\"type\":\"response_item\",\"payload\":{\"type\":\"other\"}}"
      in
      let persisted, measurement =
        Fs.measure_and_filter_rollout_items ~paginated:false [ kept; dropped ]
      in
      let kept_bytes =
        Int64.of_int (Fs.serialized_rollout_item_len kept)
      in
      let dropped_bytes =
        Int64.of_int (Fs.serialized_rollout_item_len dropped)
      in
      items_json persisted = items_json [ kept ]
      && measurement.Fs.pre_filter.Fs.totals_items = 2L
      && measurement.Fs.pre_filter.Fs.payload_bytes
         = Int64.add kept_bytes dropped_bytes
      && measurement.Fs.post_filter.Fs.totals_items = 1L
      && measurement.Fs.post_filter.Fs.payload_bytes = kept_bytes
      && (match measurement.Fs.measurements with
          | [ first; second ] ->
              first.Fs.measured_payload_bytes = Some kept_bytes
              && second.Fs.measured_payload_bytes = Some dropped_bytes
              && first.Fs.rollout_item_type = "response.message"
              && second.Fs.rollout_item_type = "response.other"
          | _ -> false) );
    ( "retained_items_are_byte_identical",
      let item = retained_message "a moderately sized payload" in
      let persisted, measurement =
        Fs.measure_and_filter_rollout_items ~paginated:false [ item ]
      in
      (match persisted with
       | [ persisted_item ] ->
           J.to_string (R.rollout_item_to_json persisted_item)
           = J.to_string (R.rollout_item_to_json item)
       | _ -> false)
      && (match measurement.Fs.measurements with
          | [ m ] ->
              measurement.Fs.post_filter.Fs.payload_bytes
              = Option.value m.Fs.measured_payload_bytes ~default:(-1L)
          | _ -> false) );
    ( "turn_measurements_span_batches_and_include_items_before_start",
      let dropped =
        parse_item "{\"type\":\"response_item\",\"payload\":{\"type\":\"other\"}}"
      in
      let first_turn =
        [ retained_message "first prompt";
          turn_started "turn-1";
          retained_message "first response";
          dropped;
          turn_complete "turn-1" ]
      in
      let second_turn =
        [ retained_message "second prompt";
          turn_started "turn-2";
          retained_message "second response";
          turn_aborted "turn-2" ]
      in
      let _, first_expected =
        Fs.measure_and_filter_rollout_items ~paginated:false first_turn
      in
      let _, second_expected =
        Fs.measure_and_filter_rollout_items ~paginated:false second_turn
      in
      let batches =
        [ [ List.nth first_turn 0 ];
          [ List.nth first_turn 1; List.nth first_turn 2 ];
          [ List.nth first_turn 3; List.nth first_turn 4;
            List.nth second_turn 0 ];
          [ List.nth second_turn 1; List.nth second_turn 2;
            List.nth second_turn 3 ] ]
      in
      let state = ref Fs.turn_measurement_state_empty in
      let completed = ref [] in
      let boundary_errors = ref [] in
      List.iter
        (fun batch ->
          let _, measurement =
            Fs.measure_and_filter_rollout_items ~paginated:false batch
          in
          let next_state, done_turns, errors =
            Fs.update_turn_measurements !state batch measurement
          in
          state := next_state;
          completed := !completed @ done_turns;
          boundary_errors := !boundary_errors @ errors)
        batches;
      (match !completed with
       | [ (outcome1, pre1, post1); (outcome2, pre2, post2) ] ->
           outcome1 = Fs.Turn_completed && outcome2 = Fs.Turn_aborted
           && totals_eq pre1 first_expected.Fs.pre_filter
           && totals_eq post1 first_expected.Fs.post_filter
           && totals_eq pre2 second_expected.Fs.pre_filter
           && totals_eq post2 second_expected.Fs.post_filter
       | _ -> false)
      && !boundary_errors = []
      && !state = Fs.turn_measurement_state_empty );
    ( "invalid_turn_boundaries_reset_partial_measurements",
      let state = ref Fs.turn_measurement_state_empty in
      let update batch =
        let _, measurement =
          Fs.measure_and_filter_rollout_items ~paginated:false batch
        in
        let next_state, completed, errors =
          Fs.update_turn_measurements !state batch measurement
        in
        state := next_state;
        (completed, errors)
      in
      let completed, errors =
        update [ retained_message "orphan"; turn_complete "turn-1" ]
      in
      let first_ok =
        completed = [] && errors = [ "event.turn_complete" ]
        && !state = Fs.turn_measurement_state_empty
      in
      let replacement =
        [ turn_started "turn-1";
          retained_message "discarded partial turn";
          turn_started "turn-2";
          retained_message "retained turn";
          turn_complete "turn-2" ]
      in
      let _, expected =
        Fs.measure_and_filter_rollout_items ~paginated:false
          [ List.nth replacement 2; List.nth replacement 3;
            List.nth replacement 4 ]
      in
      let completed, errors = update replacement in
      first_ok
      && (match completed with
          | [ (outcome, pre, post) ] ->
              outcome = Fs.Turn_completed
              && totals_eq pre expected.Fs.pre_filter
              && totals_eq post expected.Fs.post_filter
          | _ -> false)
      && errors = [ "event.turn_started" ]
      && !state = Fs.turn_measurement_state_empty );
    ( "item_completion_persistence_depends_on_history_mode",
      let item =
        item_completed_item
          (J.Object
             [ ("type", J.String "UserMessage");
               ("id", J.String "item");
               ("content", J.Array []) ])
      in
      let _, legacy =
        Fs.measure_and_filter_rollout_items ~paginated:false [ item ]
      in
      let persisted, paginated =
        Fs.measure_and_filter_rollout_items ~paginated:true [ item ]
      in
      (match legacy.Fs.measurements with
       | [ m ] ->
           m.Fs.rollout_item_type = "event.item_completed.user_message"
           && m.Fs.decision = Fs.Decision_dropped
       | _ -> false)
      && items_json persisted = items_json [ item ]
      && (match paginated.Fs.measurements with
          | [ m ] -> m.Fs.decision = Fs.Decision_kept
          | _ -> false) );
    ( "projected_items_report_post_projection_bytes",
      let original_output =
        String.make (Fs.persisted_command_output_max_bytes * 2) 'x'
      in
      let item =
        item_completed_item
          (J.Object
             [ ("type", J.String "CommandExecution");
               ("id", J.String "exec");
               ("command", J.Array [ J.String "echo" ]);
               ("cwd", J.String "file:///tmp");
               ( "parsed_cmd",
                 J.Array
                   [ J.Object
                       [ ("type", J.String "unknown");
                         ("cmd", J.String "echo") ] ] );
               ("source", J.String "agent");
               ("status", J.String "completed");
               ("aggregated_output", J.String original_output);
               ("exit_code", J.int 0) ])
      in
      let original_bytes =
        Int64.of_int (Fs.serialized_rollout_item_len item)
      in
      let persisted, measurement =
        Fs.measure_and_filter_rollout_items ~paginated:true [ item ]
      in
      (match persisted with
       | [ persisted_item ] ->
           let persisted_bytes =
             Int64.of_int (Fs.serialized_rollout_item_len persisted_item)
           in
           totals_eq measurement.Fs.pre_filter
             { Fs.totals_items = 1L; payload_bytes = original_bytes }
           && totals_eq measurement.Fs.post_filter
                { Fs.totals_items = 1L; payload_bytes = persisted_bytes }
           && persisted_bytes < original_bytes
       | _ -> false) );
    ( "review_mode_persistence_depends_on_history_mode",
      let completed_items =
        [ item_completed_item
            (J.Object
               [ ("type", J.String "EnteredReviewMode");
                 ("id", J.String "entered-review");
                 ( "target",
                   J.Object
                     [ ("type", J.String "custom");
                       ("instructions", J.String "review this") ] );
                 ("user_facing_hint", J.String "Review requested.") ]);
          item_completed_item
            (J.Object
               [ ("type", J.String "ExitedReviewMode");
                 ("id", J.String "exited-review") ]) ]
      in
      let legacy_events =
        [ event_item
            (J.Object
               [ ("type", J.String "entered_review_mode");
                 ( "target",
                   J.Object
                     [ ("type", J.String "custom");
                       ("instructions", J.String "review this") ] );
                 ("user_facing_hint", J.String "Review requested.");
                 ("turn_id", J.String "turn");
                 ("item_id", J.String "entered-review") ]);
          event_item
            (J.Object
               [ ("type", J.String "exited_review_mode");
                 ("turn_id", J.String "turn");
                 ("item_id", J.String "exited-review") ]) ]
      in
      let items = completed_items @ legacy_events in
      let persisted_legacy, _ =
        Fs.measure_and_filter_rollout_items ~paginated:false items
      in
      let persisted_paginated, _ =
        Fs.measure_and_filter_rollout_items ~paginated:true items
      in
      items_json persisted_legacy = items_json legacy_events
      && items_json persisted_paginated = items_json completed_items );
  ]

(* ---- seekable_reader_tests.rs ---- *)

let zstd_encode_unsized data =
  match
    Fs.run_capture
      [| Fs.zstd_bin (); "-q"; "-c"; "--no-check"; "-3" |]
      (Some data)
  with
  | Ok compressed -> compressed
  | Error _ -> ""

let checks =
  checks
  @ [
    ( "dropping_the_caller_stops_compressed_materialization",
      let home = temp_home "seekable-drop" in
      let path = home ^ "/rollout.jsonl.zst" in
      let original = String.make (1024 * 1024) 'x' in
      let compressed = zstd_encode_unsized original in
      write_file path compressed;
      let checks_made = ref 0 in
      let is_cancelled () =
        incr checks_made;
        (* pause point after the first decoded chunk upstream;
           here the caller is dropped once checks pass it *)
        !checks_made >= 5
      in
      (match Reader.open_rollout_seekable_reader path is_cancelled with
       | Error e -> e.Fs.io_kind = "other"
       | Ok _ -> false)
      && read_file path = compressed
      && not (Sys.file_exists (home ^ "/rollout.jsonl")) );
    ( "cancellation_stops_compressed_input_and_output",
      let home = temp_home "seekable-cancel" in
      let path = home ^ "/rollout.jsonl.zst" in
      let original = String.make (1024 * 1024) 'x' in
      let skippable =
        let header = Bytes.create 8 in
        Bytes.set header 0 '\x50';
        Bytes.set header 1 '\x2a';
        Bytes.set header 2 '\x4d';
        Bytes.set header 3 '\x18';
        let len = String.length original in
        for i = 0 to 3 do
          Bytes.set header (4 + i)
            (Char.chr ((len lsr (8 * i)) land 0xff))
        done;
        Bytes.to_string header ^ original
      in
      List.for_all
        (fun bytes ->
          write_file path bytes;
          let uncancelled_ok =
            match
              Reader.open_rollout_seekable_reader path (fun () -> false)
            with
            | Ok _ -> true
            | Error _ -> false
          in
          let checks_made = ref 0 in
          let cancelled () =
            let current = !checks_made in
            checks_made := current + 1;
            current >= 10
          in
          let open_cancelled =
            match Reader.open_rollout_seekable_reader path cancelled with
            | Error _ -> true
            | Ok _ -> false
          in
          checks_made := 0;
          let prefix_cancelled =
            match
              Reader.rollout_contains_prefix path
                (Int64.of_int (String.length original)) cancelled
            with
            | Error _ -> true
            | Ok _ -> false
          in
          uncancelled_ok && open_cancelled && prefix_cancelled)
        [ skippable; zstd_encode_unsized original ] );
    ( "read_snapshots_preserve_bytes_and_report_cancellation",
      let home = temp_home "seekable-snapshot" in
      let path = home ^ "/rollout.jsonl" in
      let compressed = path ^ ".zst" in
      let original = "first\r\nsecond \xf0\x9f\xa6\x80\nthird\n" in
      write_file compressed (zstd_encode_unsized original);
      let cancelled = ref false in
      let is_cancelled () = !cancelled in
      match Reader.open_rollout_seekable_reader path is_cancelled with
      | Error _ -> false
      | Ok reader ->
          write_file path "replacement\n";
          Sys.remove compressed;
          let suffix_ok =
            Reader.seekable_seek reader 7 = Ok 7
            && Reader.seekable_read_to_end reader
               = Ok
                   (String.sub original 7
                      (String.length original - 7))
          in
          let current_ok =
            match
              Reader.open_rollout_seekable_reader compressed (fun () ->
                  false)
            with
            | Ok current ->
                Reader.seekable_read_to_end current = Ok "replacement\n"
            | Error _ -> false
          in
          (match Reader.open_rollout_seekable_reader path is_cancelled with
           | Error _ -> false
           | Ok plain_snapshot ->
               write_file compressed
                 (zstd_encode_unsized "replacement\n");
               Sys.remove path;
               let retained_ok =
                 Reader.seekable_read_to_end plain_snapshot
                 = Ok "replacement\n"
               in
               let rewound =
                 Reader.seekable_rewind reader = Ok 0
                 && Reader.seekable_rewind plain_snapshot = Ok 0
               in
               cancelled := true;
               suffix_ok && current_ok && retained_ok && rewound
               && List.for_all
                    (fun snapshot ->
                      (match Reader.seekable_read_to_end snapshot with
                       | Error e -> e.Fs.io_kind = "other"
                       | Ok _ -> false)
                      && (match Reader.seekable_rewind snapshot with
                          | Error e -> e.Fs.io_kind = "other"
                          | Ok _ -> false))
                    [ reader; plain_snapshot ]) );
    ( "prefix_bounds_support_sized_unsized_and_concatenated_frames",
      let home = temp_home "seekable-prefix" in
      let path = home ^ "/rollout.jsonl.zst" in
      let first = "first \xf0\x9f\xa6\x80\n" in
      let second = "second\n" in
      let sized =
        match Fs.zstd_compress first with Ok data -> data | Error _ -> ""
      in
      let without_size = zstd_encode_unsized first in
      let concatenated = sized ^ zstd_encode_unsized second in
      List.for_all
        (fun (compressed, expected) ->
          write_file path compressed;
          let contains end_offset =
            Reader.rollout_contains_prefix path end_offset (fun () ->
                false)
          in
          contains (Int64.of_int (String.length first)) = Ok true
          && contains (Int64.of_int (String.length expected)) = Ok true
          && contains
               (Int64.of_int (String.length expected + 1))
             = Ok false
          && (match
                Reader.open_rollout_seekable_reader path (fun () ->
                    false)
              with
              | Ok reader ->
                  Reader.seekable_read_to_end reader = Ok expected
              | Error _ -> false)
          && not (Sys.file_exists (home ^ "/rollout.jsonl")))
        [ (sized, first); (without_size, first);
          (concatenated, first ^ second) ] );
  ]

let check_count = List.length checks
