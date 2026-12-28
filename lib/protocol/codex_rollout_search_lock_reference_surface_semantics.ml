(* Shallow-pin deepening round 19 (2026-12-25), protocol
   line: executable semantic 1:1 pins for 18
   Registered_semantics cases completing three rollout
   files: search_tests.rs 7, writer_lock_tests.rs 3 and
   rollout_reference_index_tests.rs 8. Each check is named
   by its upstream test fn and transcribes that test's
   assertion semantics against Codex_rollout_search,
   Codex_rollout_writer_lock and
   Codex_rollout_reference_index. Modelled deltas, as in
   prior rounds: async surfaces are their synchronous
   bodies (streaming interleavings are observed through
   the progress observer, which runs as each candidate is
   reported while ripgrep is still running; cancellation
   is a flag the reader polls, then kills and reaps the
   child), flock is the in-process registry plus lockf,
   guard drop is explicit release, and the 30s
   coordination wait is exercised at a shortened bound.
   ococ overlap registered only: ococ has no codex rollout
   search/writer-lock/reference-index surface; nothing
   reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Search = Codex_rollout_search
module Lock = Codex_rollout_writer_lock
module Ref_index = Codex_rollout_reference_index

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto19-slr-%s-%d-%d" label
         (Unix.getpid ()) !counter)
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

let write_executable path contents =
  write_file path contents;
  Unix.chmod path 0o755

let needle_line =
  "{\"timestamp\":\"2025-01-01T00:00:00Z\",\"type\":\"event_msg\",\"payload\":{\"type\":\"agent_message\",\"message\":\"needle\"}}"

let compress_now path =
  match Fs.zstd_compress (read_file path) with
  | Ok compressed ->
      write_file (path ^ ".zst") compressed;
      Unix.unlink path
  | Error _ -> ()

let sorted_set values = List.sort_uniq String.compare values

(* ---- search_tests.rs ---- *)

let gated_rg home =
  let root = home ^ "/sessions" in
  R.mkdir_p root;
  let rg = home ^ "/gated-rg" in
  write_executable rg
    "#!/bin/sh\n\
     for root do :; done\n\
     printf '%s\\n' \"$$\" > \"$root/rg.pid\"\n\
     printf '%s\\0001\\n' \"$root/first\n\
     file.jsonl\"\n\
     while ! test -f \"$root/release\"; do sleep 0.02; done\n\
     printf '%s\\0001\\n' \"$root/second.jsonl\"\n";
  rg

let search_checks =
  [
    ( "plain_snippets_compile_once_and_match_decoded_text_across_files",
      let root = temp_home "snippets" in
      Search.regex_compilations := 0;
      let matcher = Search.snippet_matcher_new "\xc3\xa9\"\n[" in
      let other = Search.snippet_matcher_new "unrelated" in
      let before = !(Search.regex_compilations) = 0 in
      let messages =
        [ "unrelated"; "first \xc3\x89\"\n[hit]";
          "next \xc3\xa9\"\n[hit]" ]
      in
      let results =
        List.mapi
          (fun index message ->
            let path =
              Printf.sprintf "%s/%d.jsonl" root index
            in
            let line =
              J.Object
                [ ("timestamp", J.String "2025-01-01T00:00:00Z");
                  ("type", J.String "event_msg");
                  ( "payload",
                    J.Object
                      [ ("type", J.String "agent_message");
                        ("message", J.String message) ] ) ]
            in
            write_file path (J.to_string line);
            let expected =
              if index = 0 then None
              else
                Some
                  (String.map
                     (fun c -> if c = '\n' then ' ' else c)
                     message)
            in
            Search.snippet_first_match matcher path = Ok expected
            && !(Search.regex_compilations) = 2)
          messages
      in
      before && List.for_all (fun ok -> ok) results
      && Search.snippet_first_match other (root ^ "/0.jsonl")
         = Ok (Some "unrelated")
      && !(Search.regex_compilations) = 4 );
    ( "compressed_search_preserves_error_handling",
      let root = temp_home "compressed-search" in
      let expected = ref [] in
      for index = 0 to 6 do
        let path = Printf.sprintf "%s/rollout-%04d.jsonl" root index in
        (match Fs.zstd_compress needle_line with
         | Ok compressed -> write_file (path ^ ".zst") compressed
         | Error _ -> ());
        expected := path :: !expected
      done;
      write_file (root ^ "/rollout-broken.jsonl.zst") "not zstd";
      let query = String.make 500000 'a' in
      Search.scan_compressed_rollout_matches root "needle" None
      = Ok (sorted_set !expected)
      && (match Search.case_insensitive_literal_regex query with
          | Error _ -> true
          | Ok _ -> false)
      && Search.scan_compressed_rollout_matches root query None
         = Ok []
      && (match
            Search.snippet_first_match
              (Search.snippet_matcher_new query)
              (root ^ "/missing.jsonl")
          with
          | Error e -> e.Search.kind = "not_found"
          | Ok _ -> false) );
    ( "fallback_reports_plain_and_compressed_candidates",
      let home = temp_home "fallback" in
      let root = home ^ "/sessions" in
      R.mkdir_p root;
      let plain = root ^ "/rollout-plain.jsonl" in
      let compressed = root ^ "/rollout-compressed.jsonl" in
      write_file plain needle_line;
      (match Fs.zstd_compress needle_line with
       | Ok data -> write_file (compressed ^ ".zst") data
       | Error _ -> ());
      let progress = Search.progress_new 4 None in
      let matches =
        Search.search_rollout_matches_with_progress
          (home ^ "/missing-rg") home false "needle" (Some progress)
          (ref false)
      in
      let reported = ref [] in
      let rec drain () =
        match Search.progress_recv progress with
        | Some path ->
            reported := path :: !reported;
            drain ()
        | None -> ()
      in
      drain ();
      matches = Ok (sorted_set [ plain; compressed ])
      && sorted_set !reported = sorted_set [ plain; compressed ] );
    ( "reports_paths_before_ripgrep_exits",
      let home = temp_home "streaming" in
      let rg = gated_rg home in
      let root = home ^ "/sessions" in
      let observed = ref [] in
      let search_finished = ref false in
      let progress =
        Search.progress_new 2
          (Some
             (fun path ->
               observed :=
                 (path, !search_finished) :: !observed;
               if path = root ^ "/first\nfile.jsonl" then
                 write_file (root ^ "/release") ""))
      in
      let matches =
        Search.search_rollout_matches_with_progress rg home false
          "needle" (Some progress) (ref false)
      in
      search_finished := true;
      List.rev !observed
      = [ (root ^ "/first\nfile.jsonl", false);
          (root ^ "/second.jsonl", false) ]
      && matches
         = Ok
             (sorted_set
                [ root ^ "/first\nfile.jsonl"; root ^ "/second.jsonl" ])
      && Search.progress_recv progress
         = Some (root ^ "/first\nfile.jsonl") );
    ( "full_progress_queue_does_not_stall_search",
      let home = temp_home "full-queue" in
      let rg = gated_rg home in
      let root = home ^ "/sessions" in
      write_file (root ^ "/release") "";
      let progress = Search.progress_new 1 None in
      let matches =
        Search.search_rollout_matches_with_progress rg home false
          "needle" (Some progress) (ref false)
      in
      matches
      = Ok
          (sorted_set
             [ root ^ "/first\nfile.jsonl"; root ^ "/second.jsonl" ])
      && Search.progress_recv progress
         = Some (root ^ "/first\nfile.jsonl")
      && Search.progress_recv progress = None );
    ( "cancellation_reaps_ripgrep",
      let home = temp_home "cancel" in
      let rg = gated_rg home in
      let root = home ^ "/sessions" in
      let cancelled = ref false in
      let observed = ref [] in
      let pid_alive_at_cancel = ref false in
      let progress =
        Search.progress_new 2
          (Some
             (fun path ->
               observed := path :: !observed;
               let pid =
                 String.trim (read_file (root ^ "/rg.pid"))
               in
               pid_alive_at_cancel :=
                 Fs.file_exists ("/proc/" ^ pid);
               cancelled := true))
      in
      let result =
        Search.search_rollout_matches_with_progress rg home false
          "needle" (Some progress) cancelled
      in
      let pid = String.trim (read_file (root ^ "/rg.pid")) in
      List.rev !observed = [ root ^ "/first\nfile.jsonl" ]
      && !pid_alive_at_cancel
      && (match result with
          | Error e -> e.Search.kind = "interrupted"
          | Ok _ -> false)
      && not (Fs.file_exists ("/proc/" ^ pid)) );
    ( "search_finds_archive_published_while_ripgrep_is_running",
      let home = temp_home "archive-race" in
      let root = home ^ "/sessions" in
      R.mkdir_p root;
      let target = root ^ "/rollout-target.jsonl" in
      write_file target needle_line;
      let rg = home ^ "/rg" in
      write_executable rg
        "#!/bin/sh\n\
         for root do :; done\n\
         printf '%s\\0001\\n' \"$root/ready\"\n\
         read release < \"$root/release\"\n\
         exit 1\n";
      let fifo = root ^ "/release" in
      Unix.mkfifo fifo 0o644;
      let observed = ref [] in
      let progress =
        Search.progress_new 4
          (Some
             (fun path ->
               observed := path :: !observed;
               if path = root ^ "/ready" then begin
                 compress_now target;
                 write_file fifo "release\n"
               end))
      in
      let matches =
        Search.search_rollout_matches_with_progress rg home false
          "needle" (Some progress) (ref false)
      in
      List.rev !observed = [ root ^ "/ready"; target ]
      && (match matches with
          | Ok paths -> List.mem target paths
          | Error _ -> false) );
  ]

(* ---- writer_lock_tests.rs ---- *)

let writer_lock_checks =
  [
    ( "writer_locks_reject_competing_owners_and_release_their_files",
      let home = temp_home "writer-locks" in
      let primary = Lock.coordinator_new home in
      let secondary = Lock.coordinator_new home in
      let thread_id = uuid 601 in
      let other_thread_id = uuid 602 in
      match Lock.acquire primary thread_id with
      | Error _ -> false
      | Ok owner ->
          let lock_path =
            Printf.sprintf "%s/%s/%s.lock" home Lock.writer_lock_dir
              thread_id
          in
          let exists = Fs.file_exists lock_path in
          (* Another process is opening a writer: shared
             coordination is held while owners come and go. *)
          let opening =
            match Lock.open_coordination secondary with
            | Ok fd ->
                ignore (Lock.try_lock_shared secondary fd);
                Some fd
            | Error _ -> None
          in
          let competing =
            match Lock.acquire secondary thread_id with
            | Error e -> e.Lock.kind = Lock.Would_block
            | Ok guard ->
                Lock.release_guard guard;
                false
          in
          let other_owner = Lock.acquire secondary other_thread_id in
          (* The owner closes while another writer is opening;
             its file stays for the next owner. *)
          Lock.release_guard owner;
          let still_exists = Fs.file_exists lock_path in
          let next_owner = Lock.acquire secondary thread_id in
          (match opening with
           | Some fd -> Lock.unlock_coordination secondary fd
           | None -> ());
          (match next_owner with
           | Ok guard -> Lock.release_guard guard
           | Error _ -> ());
          (match other_owner with
           | Ok guard -> Lock.release_guard guard
           | Error _ -> ());
          let entries =
            Sys.readdir (home ^ "/" ^ Lock.writer_lock_dir)
            |> Array.to_list |> List.sort String.compare
          in
          exists && competing
          && (match other_owner with Ok _ -> true | Error _ -> false)
          && still_exists
          && (match next_owner with Ok _ -> true | Error _ -> false)
          && entries = [ Lock.coordination_lock_file ] );
    ( "first_acquisition_removes_stale_locks_without_removing_active_locks",
      let home = temp_home "stale-locks" in
      let primary = Lock.coordinator_new home in
      let active_thread_id = uuid 611 in
      match Lock.acquire primary active_thread_id with
      | Error _ -> false
      | Ok active_owner ->
          let stale_path =
            Printf.sprintf "%s/%s/%s.lock" home Lock.writer_lock_dir
              (uuid 612)
          in
          write_file stale_path "";
          let secondary = Lock.coordinator_new home in
          let secondary_owner = Lock.acquire secondary (uuid 613) in
          let stale_removed = not (Fs.file_exists stale_path) in
          let active_survives =
            match Lock.acquire secondary active_thread_id with
            | Error e -> e.Lock.kind = Lock.Would_block
            | Ok guard ->
                Lock.release_guard guard;
                false
          in
          (match secondary_owner with
           | Ok guard -> Lock.release_guard guard
           | Error _ -> ());
          Lock.release_guard active_owner;
          (match secondary_owner with Ok _ -> true | Error _ -> false)
          && stale_removed && active_survives );
    ( "publication_skips_live_writers_and_keeps_coordination_locked",
      let home = temp_home "publication" in
      let publisher = Lock.coordinator_new home in
      let writer = Lock.coordinator_new home in
      writer.Lock.wait_secs <- 0.2;
      let thread_id = uuid 621 in
      match Lock.acquire writer thread_id with
      | Error _ -> false
      | Ok owner ->
          let skipped =
            Lock.try_acquire_for_publication publisher thread_id
            = Ok None
          in
          Lock.release_guard owner;
          (match
             Lock.try_acquire_for_publication publisher thread_id
           with
           | Ok (Some publication) ->
               let coordination_blocked =
                 match Lock.open_coordination writer with
                 | Ok fd ->
                     let blocked =
                       match Lock.try_lock_exclusive writer fd with
                       | Error e -> e.Lock.kind = Lock.Would_block
                       | Ok () ->
                           Lock.unlock_coordination writer fd;
                           false
                     in
                     if blocked then Unix.close fd;
                     blocked
                 | Error _ -> false
               in
               let timed_out =
                 match Lock.acquire writer (uuid 622) with
                 | Error e -> e.Lock.kind = Lock.Timed_out
                 | Ok guard ->
                     Lock.release_guard guard;
                     false
               in
               Lock.release_publication publication;
               let coordination_free =
                 match Lock.open_coordination writer with
                 | Ok fd -> (
                     match Lock.try_lock_exclusive writer fd with
                     | Ok () ->
                         Lock.unlock_coordination writer fd;
                         true
                     | Error _ ->
                         Unix.close fd;
                         false)
                 | Error _ -> false
               in
               (* An existing but unlocked file is also idle. *)
               write_file
                 (Printf.sprintf "%s/%s/%s.lock" home
                    Lock.writer_lock_dir thread_id)
                 "";
               let stale_idle =
                 match
                   Lock.try_acquire_for_publication publisher thread_id
                 with
                 | Ok (Some publication) ->
                     Lock.release_publication publication;
                     true
                 | _ -> false
               in
               let reacquired =
                 match Lock.acquire writer thread_id with
                 | Ok guard ->
                     Lock.release_guard guard;
                     true
                 | Error _ -> false
               in
               skipped && coordination_blocked && timed_out
               && coordination_free && stale_idle && reacquired
           | _ -> false) );
  ]

(* ---- rollout_reference_index_tests.rs ---- *)

let active_rollout_path home n =
  Printf.sprintf "%s/sessions/2025/01/03/rollout-2025-01-03T12-00-00-%s.jsonl"
    home (uuid n)

let archived_rollout_path home n =
  Printf.sprintf "%s/archived_sessions/rollout-2025-01-03T12-00-00-%s.jsonl"
    home (uuid n)

let history_position rollout_id =
  { Ref_index.hp_thread_id = rollout_id;
    hp_end_ordinal_exclusive = 2L;
    hp_end_byte_offset = 100L }

let write_rollout path thread_id history_base =
  let payload =
    [ ("id", J.String thread_id);
      ("timestamp", J.String "2025-01-03T12:00:00Z");
      ("cwd", J.String (Filename.dirname path));
      ("originator", J.String "test");
      ("cli_version", J.String "test");
      ("source", J.String "cli");
      ("model_provider", J.String "test-provider");
      ("history_mode", J.String "paginated");
      ( "history_base",
        match history_base with
        | None -> J.Null
        | Some base ->
            J.Object
              [ ("thread_id", J.String base.Ref_index.hp_thread_id);
                ( "end_ordinal_exclusive",
                  J.int64 base.Ref_index.hp_end_ordinal_exclusive );
                ( "end_byte_offset",
                  J.int64 base.Ref_index.hp_end_byte_offset ) ] ) ]
  in
  write_file path
    (J.to_string
       (J.Object
          [ ("timestamp", J.String "2025-01-03T12:00:00Z");
            ("type", J.String "session_meta");
            ("payload", J.Object payload) ])
     ^ "\n")

let reference_checks =
  [
    ( "scans_active_archived_and_compressed_history_bases",
      let home = temp_home "ref-scan" in
      let source_id = uuid 1 in
      let base = history_position source_id in
      write_rollout (active_rollout_path home 2) (uuid 2) (Some base);
      write_rollout (archived_rollout_path home 3) (uuid 3) (Some base);
      let compressed_path = archived_rollout_path home 4 in
      write_rollout compressed_path (uuid 4) (Some base);
      compress_now compressed_path;
      let index = Ref_index.scan home in
      Ref_index.reference_count index source_id = 3
      && Ref_index.history_base index (uuid 2) = Some base
      && Ref_index.history_base index (uuid 3) = Some base
      && Ref_index.history_base index (uuid 4) = Some base );
    ( "active_duplicate_wins_without_double_counting",
      let home = temp_home "ref-duplicate" in
      let active_base = history_position (uuid 8) in
      write_rollout (active_rollout_path home 10) (uuid 10)
        (Some active_base);
      write_rollout (archived_rollout_path home 10) (uuid 10)
        (Some (history_position (uuid 9)));
      let index = Ref_index.scan home in
      Ref_index.history_base index (uuid 10) = Some active_base
      && Ref_index.reference_count index (uuid 8) = 1
      && Ref_index.reference_count index (uuid 9) = 0 );
    ( "indexes_multiple_rollouts_for_the_same_thread",
      let home = temp_home "ref-multiple" in
      let base = history_position (uuid 21) in
      write_rollout (active_rollout_path home 21) (uuid 20) (Some base);
      write_rollout (active_rollout_path home 22) (uuid 20) (Some base);
      let index = Ref_index.scan home in
      Ref_index.history_base index (uuid 21) = Some base
      && Ref_index.history_base index (uuid 22) = Some base
      && Ref_index.reference_count index (uuid 21) = 1 );
    ( "unarchived_scan_finds_all_active_rollouts_owned_by_a_thread",
      let home = temp_home "ref-unarchived" in
      let owner_id = uuid 30 in
      let original_path = active_rollout_path home 31 in
      let replacement_path = active_rollout_path home 32 in
      write_rollout original_path owner_id None;
      compress_now original_path;
      write_rollout replacement_path owner_id None;
      write_rollout (archived_rollout_path home 33) owner_id None;
      write_rollout (active_rollout_path home 34) (uuid 34) None;
      let index = Ref_index.scan_unarchived home in
      let owned =
        Ref_index.rollouts_for_thread index owner_id
        |> List.sort (fun (_, a) (_, b) -> String.compare a b)
      in
      owned
      = [ (uuid 31, original_path ^ ".zst");
          (uuid 32, replacement_path) ] );
    ( "filtered_unarchived_scan_includes_reverts_and_requested_descendants",
      let home = temp_home "ref-filtered" in
      let owner_id = uuid 40 in
      let replacement_id = uuid 41 in
      let descendant_id = uuid 42 in
      let original_path = active_rollout_path home 40 in
      let replacement_path =
        Printf.sprintf
          "%s/sessions/2025/01/03/rollout-2025-01-03T12-00-00-%s_%s.jsonl"
          home owner_id replacement_id
      in
      let descendant_path = active_rollout_path home 42 in
      write_rollout original_path owner_id None;
      compress_now original_path;
      write_rollout replacement_path owner_id None;
      (* A leftover compressed sibling must not supersede plain. *)
      (match Fs.zstd_compress (read_file replacement_path) with
       | Ok data -> write_file (replacement_path ^ ".zst") data
       | Error _ -> ());
      write_rollout replacement_path owner_id None;
      write_rollout descendant_path descendant_id
        (Some (history_position owner_id));
      write_rollout (archived_rollout_path home 40) owner_id None;
      let unrelated_path = active_rollout_path home 43 in
      write_rollout unrelated_path (uuid 43) None;
      compress_now unrelated_path;
      let index =
        Ref_index.scan_unarchived_threads home
          [ owner_id; descendant_id ]
      in
      let owned =
        Ref_index.rollouts_for_thread index owner_id
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
      in
      owned
      = [ (owner_id, original_path ^ ".zst");
          (replacement_id, replacement_path) ]
      && Ref_index.rollouts_for_thread index descendant_id
         = [ (descendant_id, descendant_path) ]
      && Ref_index.rollouts_for_thread index (uuid 43) = [] );
    ( "filtered_unarchived_scan_validates_candidate_ownership",
      let home = temp_home "ref-ownership" in
      write_rollout (active_rollout_path home 50) (uuid 51) None;
      let index =
        Ref_index.scan_unarchived_threads home [ uuid 50 ]
      in
      Ref_index.rollouts_for_thread index (uuid 50) = [] );
    ( "filtered_archived_scan_includes_only_owned_archived_candidates",
      let home = temp_home "ref-archived" in
      let owner_id = uuid 60 in
      let replacement_id = uuid 61 in
      let original_path = archived_rollout_path home 60 in
      let replacement_path =
        Printf.sprintf
          "%s/archived_sessions/rollout-2025-01-03T12-00-00-%s_%s.jsonl"
          home owner_id replacement_id
      in
      write_rollout original_path owner_id None;
      compress_now original_path;
      write_rollout replacement_path owner_id
        (Some (history_position owner_id));
      let mismatched_path =
        Printf.sprintf
          "%s/archived_sessions/rollout-2025-01-03T12-00-00-%s_%s.jsonl"
          home owner_id (uuid 63)
      in
      write_rollout mismatched_path (uuid 62) None;
      write_rollout (archived_rollout_path home 62) owner_id None;
      write_rollout (active_rollout_path home 60) owner_id None;
      let index =
        Ref_index.scan_archived_threads home [ owner_id ]
      in
      let owned =
        Ref_index.rollouts_for_thread index owner_id
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
      in
      owned
      = [ (owner_id, original_path ^ ".zst");
          (replacement_id, replacement_path) ] );
    ( "self_history_base_does_not_count_as_reference",
      let home = temp_home "ref-self" in
      let base = history_position (uuid 11) in
      write_rollout (active_rollout_path home 11) (uuid 11) (Some base);
      let index = Ref_index.scan home in
      Ref_index.history_base index (uuid 11) = Some base
      && Ref_index.reference_count index (uuid 11) = 0 );
  ]

let checks = search_checks @ writer_lock_checks @ reference_checks
let check_count = List.length checks
