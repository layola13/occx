(* Shallow-pin deepening round 18 (2026-12-25), protocol
   line: executable semantic 1:1 pins for 29
   Registered_semantics cases of the rollout crate
   (session_index_tests.rs 15, metadata_tests.rs 9,
   images_tests.rs 5), completing those three files. Each
   check is named by its upstream test fn and transcribes
   that test's assertion semantics against the production
   bodies in Codex_rollout_filesystem (session index,
   image envelope/slots), Codex_state_db (metadata builder,
   extract outcome, backfill, image store) and Codex_rollout.
   Modelled deltas pinned at their observable surface, as in
   prior rounds: async/tokio surfaces are their synchronous
   bodies (a running index mutation owns its lock to
   completion; a queued cancelled update never runs; the
   backfill lease is exercised at its expiry boundary rather
   than by sleeping), generated ThreadIds are fixed UUID
   strings, typed items are their rollout item JSON, shared
   Arc identity is shared string value, and the compacted
   replay sidecar keeps occx's replacement_history_metadata
   shape. Deviations found by these pins are fixed in the
   production bodies, not in the pins (see COVERAGE.md
   round 18). ococ overlap (registered only, per standing
   rule): ococ has no codex rollout session-index/metadata/
   image surface; nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module State = Codex_state_db
module Proto = Codex_protocol_types

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canonical v)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b

let contains haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    i + n <= m && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i acc =
    if i + n > m then acc
    else if String.sub haystack i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let replace_all haystack needle replacement =
  let n = String.length needle and m = String.length haystack in
  let buf = Buffer.create m in
  let rec go i =
    if i >= m then ()
    else if i + n <= m && String.sub haystack i n = needle then begin
      Buffer.add_string buf replacement;
      go (i + n)
    end
    else begin
      Buffer.add_char buf haystack.[i];
      go (i + 1)
    end
  in
  go 0;
  Buffer.contents buf

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto18-%s-%d-%d" label (Unix.getpid ())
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

let uuid n =
  Printf.sprintf "00000000-0000-7000-8000-%012d" n

let entry id name updated_at =
  { R.id = id; thread_name = name; updated_at }

let write_index home entries =
  write_file (R.session_index_path home)
    (String.concat ""
       (List.map
          (fun e -> J.to_string (R.session_index_entry_to_json e) ^ "\n")
          entries))

let session_meta_line_json ?(source = "cli")
    ?(provider = "test-provider") ?(cwd = ".") ?(history_mode = "legacy")
    ?memory_mode ?creator_user_id ?creator_account_id ?git id timestamp =
  let fields =
    [
      ("session_id", J.String id);
      ("id", J.String id);
      ("timestamp", J.String timestamp);
      ("cwd", J.String cwd);
      ("originator", J.String "test_originator");
      ("cli_version", J.String "test_version");
      ("source", J.String source);
      ("model_provider", J.String provider);
      ("history_mode", J.String history_mode);
    ]
    @ (match memory_mode with
       | Some mode -> [ ("memory_mode", J.String mode) ]
       | None -> [])
    @ (match creator_user_id with
       | Some user -> [ ("creator_user_id", J.String user) ]
       | None -> [])
    @ (match creator_account_id with
       | Some account -> [ ("creator_account_id", J.String account) ]
       | None -> [])
    @ (match git with Some git -> [ ("git", git) ] | None -> [])
  in
  J.to_string
    (J.Object
       [
         ("timestamp", J.String timestamp);
         ("type", J.String "session_meta");
         ("payload", J.Object fields);
       ])
  ^ "\n"

let write_rollout home relative id =
  let path = Filename.concat home relative in
  write_file path
    (session_meta_line_json id "2024-01-01T00-00-00Z");
  path

let rollout_rel id =
  Printf.sprintf "sessions/2024/01/01/rollout-2024-01-01T00-00-00-%s.jsonl"
    id

let sorted_map pairs =
  List.sort (fun (a, _) (b, _) -> String.compare a b) pairs

(* ---- session_index_tests.rs ---- *)

let session_index_checks =
  [
    ( "find_thread_id_by_name_prefers_latest_entry",
      let home = temp_home "idx-latest" in
      write_index home
        [
          entry (uuid 1) "same" "2024-01-01T00:00:00Z";
          entry (uuid 2) "same" "2024-01-02T00:00:00Z";
        ];
      match
        Fs.scan_index_from_end (R.session_index_path home) (fun e ->
            e.R.thread_name = "same")
      with
      | Some found -> found.R.id = uuid 2
      | None -> false );
    ( "find_thread_meta_by_name_str_skips_newest_entry_without_rollout",
      let home = temp_home "idx-unsaved" in
      let saved = write_rollout home (rollout_rel (uuid 1)) (uuid 1) in
      write_index home
        [
          entry (uuid 1) "same" "2024-01-01T00:00:00Z";
          entry (uuid 2) "same" "2024-01-02T00:00:00Z";
        ];
      match Fs.find_thread_meta_by_name_str home "same" with
      | Some (path, meta_line) ->
          path = saved && meta_line.Proto.meta.id = uuid 1
      | None -> false );
    ( "find_thread_meta_by_name_str_skips_partial_rollout",
      let home = temp_home "idx-partial" in
      let saved = write_rollout home (rollout_rel (uuid 1)) (uuid 1) in
      write_file
        (Filename.concat home
           (Printf.sprintf
              "sessions/2024/01/01/rollout-2024-01-01T00-00-01-%s.jsonl"
              (uuid 2)))
        "";
      write_index home
        [
          entry (uuid 1) "same" "2024-01-01T00:00:00Z";
          entry (uuid 2) "same" "2024-01-02T00:00:00Z";
        ];
      match Fs.find_thread_meta_by_name_str home "same" with
      | Some (path, _) -> path = saved
      | None -> false );
    ( "find_thread_meta_by_name_str_ignores_historical_name_after_rename",
      let home = temp_home "idx-rename" in
      let current = write_rollout home (rollout_rel (uuid 2)) (uuid 2) in
      write_index home
        [
          entry (uuid 1) "same" "2024-01-01T00:00:00Z";
          entry (uuid 2) "same" "2024-01-02T00:00:00Z";
          entry (uuid 1) "different" "2024-01-03T00:00:00Z";
        ];
      match Fs.find_thread_meta_by_name_str home "same" with
      | Some (path, _) -> path = current
      | None -> false );
    ( "find_thread_meta_candidates_filter_metadata_before_ranking",
      let home = temp_home "idx-filter" in
      let write id second source provider =
        let path =
          Filename.concat home
            (Printf.sprintf
               "sessions/2024/01/01/rollout-2024-01-01T00-00-%02d-%s.jsonl"
               second id)
        in
        write_file path
          (session_meta_line_json ~source ~provider id
             "2024-01-01T00-00-00Z");
        path
      in
      let allowed = write (uuid 1) 0 "cli" "test-provider" in
      ignore (write (uuid 2) 1 "cli" "other-provider");
      ignore (write (uuid 3) 2 "exec" "test-provider");
      write_index home
        [
          entry (uuid 1) "same" "2024-01-01T00:00:00Z";
          entry (uuid 2) "same" "2024-01-02T00:00:00Z";
          entry (uuid 3) "same" "2024-01-03T00:00:00Z";
        ];
      Unix.utimes allowed 0.0 0.0;
      Fs.find_thread_meta_candidates_by_name_str home "same" [ "cli" ]
        [ "test-provider" ]
      |> List.map (fun (path, meta_line) -> (path, meta_line.Proto.meta.id))
      = [ (allowed, uuid 1) ] );
    ( "find_thread_name_by_id_prefers_latest_entry",
      let home = temp_home "idx-name-latest" in
      write_index home
        [
          entry (uuid 1) "first" "2024-01-01T00:00:00Z";
          entry (uuid 1) "second" "2024-01-02T00:00:00Z";
        ];
      match
        Fs.scan_index_from_end_by_id (R.session_index_path home) (uuid 1)
      with
      | Some found -> found.R.thread_name = "second"
      | None -> false );
    ( "scan_index_returns_none_when_entry_missing",
      let home = temp_home "idx-missing" in
      write_index home [ entry (uuid 1) "present" "2024-01-01T00:00:00Z" ];
      Fs.scan_index_from_end (R.session_index_path home) (fun e ->
          e.R.thread_name = "missing")
      = None
      && Fs.scan_index_from_end_by_id (R.session_index_path home) (uuid 9)
         = None );
    ( "reverse_lookup_accepts_valid_eof_json_and_skips_invalid",
      let home = temp_home "idx-eof" in
      let expected = entry (uuid 1) "expected" "2024-01-01T00:00:00Z" in
      let unterminated =
        entry (uuid 2) "unterminated" "2024-01-02T00:00:00Z"
      in
      write_file (R.session_index_path home)
        (J.to_string (R.session_index_entry_to_json expected)
         ^ "\nnot-json\n"
         ^ J.to_string (R.session_index_entry_to_json unterminated));
      R.find_thread_name_by_id home (uuid 2) = Some "unterminated"
      && R.find_thread_name_by_id home (uuid 1) = Some "expected" );
    ( "append_and_remove_thread_names_preserves_other_entries",
      let home = temp_home "idx-append-remove" in
      let retained = entry (uuid 2) "retained" "2024-01-01T00:00:00Z" in
      List.iter
        (Fs.append_session_index_entry_locked home)
        [
          entry (uuid 1) "original" "2024-01-01T00:00:00Z";
          retained;
          entry (uuid 1) "renamed" "2024-01-01T00:00:00Z";
        ];
      R.find_thread_name_by_id home (uuid 1) = Some "renamed"
      &&
      (Fs.remove_thread_name_entries home (uuid 1);
       read_file (R.session_index_path home)
       = J.to_string (R.session_index_entry_to_json retained) ^ "\n") );
    ( "find_thread_names_by_ids_prefers_latest_entry",
      let home = temp_home "idx-names" in
      write_index home
        [
          entry (uuid 1) "first" "2024-01-01T00:00:00Z";
          entry (uuid 2) "other" "2024-01-01T00:00:00Z";
          entry (uuid 1) "latest" "2024-01-02T00:00:00Z";
        ];
      sorted_map (Fs.find_thread_names_by_ids home [ uuid 1; uuid 2 ])
      = [ (uuid 1, "latest"); (uuid 2, "other") ] );
    ( "find_thread_names_by_ids_skips_unusable_names_and_reads_across_chunks",
      let home = temp_home "idx-unusable" in
      let big = String.concat "" (List.init 10000 (fun _ -> "unrelated")) in
      let contents =
        List.map
          (fun (id, name) ->
            J.to_string
              (R.session_index_entry_to_json
                 (entry id name "2024-01-01T00:00:00Z"))
            ^ "\n\nnot json\n")
          [
            (uuid 1, "original");
            (uuid 2, "  older name  ");
            (uuid 3, big);
            (uuid 1, "  \xe6\x9c\x80\xe6\x96\xb0 caf\xc3\xa9  ");
            (uuid 1, " \t ");
          ]
        |> String.concat ""
      in
      write_file (R.session_index_path home) (contents ^ "{\"id\":");
      let latest = "\xe6\x9c\x80\xe6\x96\xb0 caf\xc3\xa9" in
      sorted_map (Fs.find_thread_names_by_ids home [ uuid 1 ])
      = [ (uuid 1, latest) ]
      && sorted_map (Fs.find_thread_names_by_ids home [ uuid 1; uuid 2 ])
         = [ (uuid 1, latest); (uuid 2, "older name") ]
      && sorted_map
           (Fs.find_thread_names_by_ids home [ uuid 1; uuid 2; uuid 9 ])
         = [ (uuid 1, latest); (uuid 2, "older name") ] );
    ( "removal_preserves_other_names_and_malformed_lines",
      let absent = temp_home "idx-absent" in
      let missing_home = Filename.concat absent "missing" in
      Fs.remove_thread_name_entries missing_home (uuid 9);
      let home = temp_home "idx-removal" in
      Fs.append_thread_name_locked home (uuid 1) "old";
      Fs.append_thread_name_locked home (uuid 1) "new";
      Fs.append_thread_name_locked home (uuid 2) "kept";
      let path = R.session_index_path home in
      write_file path (read_file path ^ "malformed\n");
      Fs.remove_thread_name_entries home (uuid 1);
      (not (Sys.file_exists missing_home))
      && sorted_map (Fs.find_thread_names_by_ids home [ uuid 1; uuid 2 ])
         = [ (uuid 2, "kept") ]
      && List.mem "malformed" (String.split_on_char '\n' (read_file path))
    );
    ( "index_lock_survives_cancellation_and_times_out_without_writing",
      let home = temp_home "idx-lock" in
      let lock_path = Filename.concat home R.session_index_lock_file in
      let ready = Filename.concat home "ready" in
      match Unix.fork () with
      | 0 ->
          (* blocking worker: holds the lock to completion even
             though the awaiting caller has gone away *)
          let fd =
            Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644
          in
          Unix.lockf fd Unix.F_LOCK 0;
          write_file ready "held";
          Unix.sleep 10;
          exit 0
      | pid ->
          let rec wait_ready n =
            if Sys.file_exists ready then true
            else if n = 0 then false
            else begin
              Unix.sleepf 0.05;
              wait_ready (n - 1)
            end
          in
          let held = wait_ready 100 in
          let timed_out =
            try
              Fs.with_file_lock lock_path 0.2 (fun () ->
                  Fs.append_thread_name_locked home (uuid 1) "blocked");
              false
            with Failure message ->
              message = Fs.session_index_lock_timeout_msg
          in
          let index_absent =
            not (Sys.file_exists (R.session_index_path home))
          in
          Unix.kill pid Sys.sigkill;
          ignore (Unix.waitpid [] pid);
          Fs.append_thread_name_locked home (uuid 1) "after contention";
          held && timed_out && index_absent
          && Fs.session_index_lock_timeout_secs = 30.0
          && Sys.file_exists (R.session_index_path home) );
    ( "cancelled_queued_index_update_preserves_the_next_write",
      let home = temp_home "idx-queued" in
      let path = Filename.concat home "thread-name" in
      Fs.run_queued_session_index_update ~cancelled:true home (fun () ->
          write_file path "obsolete");
      Fs.run_queued_session_index_update ~cancelled:false home (fun () ->
          write_file path "latest");
      read_file path = "latest" );
    ( "scan_index_finds_latest_match_among_mixed_entries",
      let home = temp_home "idx-mixed" in
      let expected = entry (uuid 1) "target" "2024-01-03T00:00:00Z" in
      let expected_other =
        entry (uuid 2) "target" "2024-01-02T00:00:00Z"
      in
      write_index home
        [
          entry (uuid 1) "target" "2024-01-01T00:00:00Z";
          expected_other;
          expected;
          entry (uuid 3) "another" "2024-01-04T00:00:00Z";
        ];
      let path = R.session_index_path home in
      Fs.scan_index_from_end path (fun e -> e.R.thread_name = "target")
      = Some expected
      && Fs.scan_index_from_end_by_id path (uuid 1) = Some expected
      && Fs.scan_index_from_end_by_id path (uuid 2) = Some expected_other
    );
  ]

(* ---- metadata_tests.rs ---- *)

let write_rollout_in_sessions home filename_ts event_ts id ?cwd ?git
    ?(history_mode = "legacy") () =
  let path =
    Filename.concat home
      (Printf.sprintf "sessions/rollout-%s-%s.jsonl" filename_ts id)
  in
  write_file path
    (session_meta_line_json ~cwd:(Option.value cwd ~default:home)
       ~provider:"test-provider" ~history_mode ?git id event_ts);
  path

let metadata_checks =
  [
    ( "fork_cutoff_distinguishes_logical_parent_from_reverted_rollout",
      let thread_id = uuid 1 in
      let parent_id = uuid 2 in
      let physical_id = uuid 3 in
      let replacement_id = uuid 4 in
      let original_path =
        Printf.sprintf "rollout-2026-01-27T12-34-56-%s.jsonl" thread_id
      in
      let reverted_path =
        Printf.sprintf "rollout-2026-01-27T12-34-56-%s_%s.jsonl" thread_id
          replacement_id
      in
      List.for_all
        (fun (parent, cutoff, base_id, path, expected) ->
          let meta =
            {
              (Proto.session_meta_default ()) with
              Proto.id = thread_id;
              forked_from_id = parent;
              forked_from_ordinal_exclusive = cutoff;
              history_base =
                Some
                  {
                    Proto.thread_id = base_id;
                    end_ordinal_exclusive = 40L;
                    end_byte_offset = 100L;
                  };
            }
          in
          State.forked_from_ordinal_exclusive meta path = expected)
        [
          (Some parent_id, Some 20L, thread_id, Some reverted_path, Some 20L);
          (Some parent_id, None, parent_id, None, Some 40L);
          (Some parent_id, None, physical_id, Some original_path, Some 40L);
          (Some parent_id, None, thread_id, Some reverted_path, None);
          (Some parent_id, None, physical_id, Some reverted_path, None);
          (None, Some 20L, parent_id, Some original_path, None);
        ] );
    ( "extract_metadata_from_rollout_uses_session_meta",
      let home = temp_home "meta-extract" in
      let id = uuid 1 in
      let path =
        Filename.concat home
          (Printf.sprintf "rollout-2026-01-27T12-34-56-%s.jsonl" id)
      in
      let first =
        session_meta_line_json ~cwd:home ~provider:"openai"
          ~history_mode:"paginated" ~creator_user_id:"creator-user"
          ~creator_account_id:"creator-account" id
          "2026-01-27T12:34:56Z"
      in
      let parent =
        session_meta_line_json ~cwd:home ~provider:"openai"
          ~history_mode:"paginated" ~creator_user_id:"parent-user"
          ~creator_account_id:"parent-account" (uuid 2)
          "2026-01-27T12:34:56Z"
      in
      write_file path (first ^ parent);
      match
        State.extract_metadata_from_rollout_outcome ~rollout_path:path
          ~default_provider:"openai" ()
      with
      | Ok outcome ->
          let metadata = outcome.State.outcome_metadata in
          metadata.State.id = id
          && metadata.creator_user_id = Some "creator-user"
          && metadata.creator_account_id = Some "creator-account"
          && metadata.history_mode = "paginated"
          && metadata.rollout_path = path
          && metadata.updated_at
             = Int64.of_float (Unix.stat path).Unix.st_mtime
          && metadata.recency_at = metadata.updated_at
          && outcome.outcome_memory_mode = None
          && outcome.outcome_parse_errors = 0
      | Error _ -> false );
    ( "extract_metadata_from_rollout_rejects_unknown_history_mode",
      let home = temp_home "meta-history" in
      let id = uuid 1 in
      let path =
        Filename.concat home
          (Printf.sprintf "rollout-2026-01-27T12-34-56-%s.jsonl" id)
      in
      write_file path
        (session_meta_line_json ~cwd:home ~history_mode:"future" id
           "2026-01-27T12:34:56Z");
      match
        State.extract_metadata_from_rollout_outcome ~rollout_path:path
          ~default_provider:"openai" ()
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "extract_metadata_from_rollout_returns_latest_memory_mode",
      let home = temp_home "meta-memory" in
      let id = uuid 1 in
      let path =
        Filename.concat home
          (Printf.sprintf "rollout-2026-01-27T12-34-56-%s.jsonl" id)
      in
      write_file path
        (session_meta_line_json ~cwd:home id "2026-01-27T12:34:56Z"
         ^ session_meta_line_json ~cwd:home ~memory_mode:"polluted" id
             "2026-01-27T12:35:00Z");
      match
        State.extract_metadata_from_rollout_outcome ~rollout_path:path
          ~default_provider:"openai" ()
      with
      | Ok outcome -> outcome.outcome_memory_mode = Some "polluted"
      | Error _ -> false );
    ( "builder_from_items_falls_back_to_filename",
      let home = temp_home "meta-builder" in
      let id = uuid 1 in
      let path =
        Filename.concat home
          (Printf.sprintf "rollout-2026-01-27T12-34-56-%s.jsonl" id)
      in
      match
        R.parse_rollout_item
          {|{"type":"compacted","payload":{"message":"noop"}}|}
      with
      | Error _ -> false
      | Ok item -> (
          match
            State.metadata_from_items ~rollout_path:path
              ~default_provider:"openai" [ item ]
          with
          | Some metadata ->
              metadata.State.id = id
              && metadata.rollout_path = path
              && metadata.source = "vscode"
              && Some metadata.created_at_ms
                 = R.parse_timestamp_ms "2026-01-27T12:34:56Z"
          | None -> false) );
    ( "backfill_sessions_resumes_from_watermark_and_marks_complete",
      let home = temp_home "meta-backfill" in
      let first =
        write_rollout_in_sessions home "2026-01-27T12-34-56"
          "2026-01-27T12:34:56Z" (uuid 1) ()
      in
      let second =
        write_rollout_in_sessions home "2026-01-27T12-35-56"
          "2026-01-27T12:35:56Z" (uuid 2) ()
      in
      ignore (State.get_backfill_state ~codex_home:home);
      ignore (State.mark_backfill_running ~codex_home:home);
      ignore
        (State.checkpoint_backfill ~codex_home:home
           ~watermark:(State.backfill_watermark_for_path home first));
      (* lease boundary: an expired lease claims again *)
      ignore
        (State.backfill_sessions_with_lease ~codex_home:home
           ~sqlite_home:home ~default_provider:"test-provider"
           ~lease_seconds:0);
      let first_absent =
        match State.get_thread ~codex_home:home (uuid 1) with
        | Ok None -> true
        | _ -> false
      in
      let second_present =
        match State.get_thread ~codex_home:home (uuid 2) with
        | Ok (Some _) -> true
        | _ -> false
      in
      match State.get_backfill_state ~codex_home:home with
      | Ok state ->
          first_absent && second_present
          && state.State.backfill_status = "complete"
          && state.last_watermark
             = Some (State.backfill_watermark_for_path home second)
          && state.last_success_at <> None
      | Error _ -> false );
    ( "backfill_sessions_preserves_existing_git_branch_and_fills_missing_git_fields",
      let home = temp_home "meta-backfill-git" in
      let git =
        parse
          {|{"commit_hash":"rollout-sha","branch":"rollout-branch","repository_url":"git@example.com:openai/codex.git"}|}
      in
      let path =
        write_rollout_in_sessions home "2026-01-27T12-34-56"
          "2026-01-27T12:34:56Z" (uuid 1) ~git ()
      in
      let existing =
        match
          State.extract_metadata_from_rollout_outcome ~rollout_path:path
            ~default_provider:"test-provider" ()
        with
        | Ok outcome ->
            {
              outcome.State.outcome_metadata with
              State.git_sha = None;
              git_branch = Some "sqlite-branch";
              git_origin_url = None;
            }
        | Error _ -> assert false
      in
      ignore (State.init_db ~codex_home:home State.Db_state);
      ignore
        (State.upsert_thread
           (State.db_path ~codex_home:home State.Db_state)
           existing);
      ignore
        (State.backfill_sessions ~codex_home:home
           ~default_provider:"test-provider");
      match State.get_thread ~codex_home:home (uuid 1) with
      | Ok (Some persisted) ->
          persisted.State.git_sha = Some "rollout-sha"
          && persisted.git_branch = Some "sqlite-branch"
          && persisted.git_origin_url
             = Some "git@example.com:openai/codex.git"
      | _ -> false );
    ( "backfill_sessions_preserves_existing_paginated_memory_mode",
      let home = temp_home "meta-backfill-memory" in
      let path =
        write_rollout_in_sessions home "2026-01-27T12-34-56"
          "2026-01-27T12:34:56Z" (uuid 1) ~history_mode:"paginated" ()
      in
      let existing =
        match
          State.extract_metadata_from_rollout_outcome ~rollout_path:path
            ~default_provider:"test-provider" ()
        with
        | Ok outcome -> outcome.State.outcome_metadata
        | Error _ -> assert false
      in
      ignore (State.init_db ~codex_home:home State.Db_state);
      ignore
        (State.upsert_thread
           (State.db_path ~codex_home:home State.Db_state)
           existing);
      let disabled =
        State.set_thread_memory_mode ~codex_home:home (uuid 1) "disabled"
        = Ok true
      in
      ignore
        (State.backfill_sessions ~codex_home:home
           ~default_provider:"test-provider");
      disabled
      && State.get_thread_memory_mode ~codex_home:home (uuid 1)
         = Ok (Some "disabled") );
    ( "backfill_sessions_normalizes_cwd_before_upsert",
      let home = temp_home "meta-backfill-cwd" in
      let session_cwd = Filename.concat home "." in
      let path =
        write_rollout_in_sessions home "2026-01-27T12-34-56"
          "2026-01-27T12:34:56Z" (uuid 1) ~cwd:session_cwd ()
      in
      ignore
        (State.backfill_sessions ~codex_home:home
           ~default_provider:"test-provider");
      match State.get_thread ~codex_home:home (uuid 1) with
      | Ok (Some stored) ->
          stored.State.rollout_path = path
          && stored.cwd = State.normalize_cwd_for_state_db session_cwd
          && stored.cwd = Unix.realpath home
      | _ -> false );
  ]

(* ---- images_tests.rs ---- *)

let owner = { State.thread_id = uuid 100; session_id = uuid 101 }

let user_image_item role url =
  parse
    (Printf.sprintf
       {|{"type":"response_item","payload":{"type":"message","role":%S,"content":[{"type":"input_image","image_url":%S}]}}|}
       role url)

let png_encoded =
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=="

let image_checks =
  [
    ( "identical_user_and_generated_images_share_one_owner_entry",
      let home = temp_home "img-identical" in
      let png = "data:image/png;base64," ^ png_encoded in
      let items =
        [
          user_image_item "user" png;
          parse
            (Printf.sprintf
               {|{"type":"response_item","payload":{"type":"image_generation_call","status":"completed","result":%S}}|}
               png_encoded);
          parse
            (Printf.sprintf
               {|{"type":"event_msg","payload":{"type":"user_message","message":"","images":[%S]}}|}
               png);
          parse
            (Printf.sprintf
               {|{"type":"event_msg","payload":{"type":"item_started","thread_id":%S,"turn_id":"turn","item":{"type":"FunctionCallOutput","id":"output","name":"screenshot","output":[{"type":"input_image","image_url":%S}]},"started_at_ms":0}}|}
               owner.State.thread_id png);
          parse
            (Printf.sprintf
               {|{"type":"event_msg","payload":{"type":"item_started","thread_id":%S,"turn_id":"turn","item":{"type":"DynamicToolCall","id":"dynamic","tool":"image","arguments":null,"status":"completed","content_items":[{"type":"inputImage","imageUrl":"data:image/webp;base64,%s"}]},"started_at_ms":0}}|}
               owner.State.thread_id png_encoded);
        ]
      in
      match State.externalize_rollout_images ~codex_home:home ~owner items with
      | Error _ -> false
      | Ok externalized ->
          let db_path = State.image_db_path ~codex_home:home in
          let db_files =
            Sys.readdir (Filename.dirname db_path) |> Array.to_list
            |> List.sort String.compare
          in
          let owner_rows =
            match
              State.query db_path [ "count(*)" ] "FROM image_owners"
            with
            | Ok ([ Some n ] :: _) -> n
            | _ -> "?"
          in
          let encoded_lines =
            List.map
              (fun item ->
                match item with
                | J.Object fields ->
                    Fs.encode_rollout_line_json
                      (J.Object
                         (("timestamp", J.String "2026-07-09T00:00:00Z")
                          :: ("ordinal", J.int 1) :: fields))
                | other -> other)
              externalized
          in
          let lines_clean =
            List.for_all
              (fun line ->
                let text = J.to_string line in
                (not (contains text Fs.image_reference_prefix))
                && not (contains text png_encoded))
              encoded_lines
          in
          let legacy_ok =
            List.for_all
              (fun line ->
                let item = Fs.decode_rollout_line_json line in
                let slots = Fs.rollout_item_image_slots item in
                List.length slots = 1
                &&
                match slots with
                | [ slot ] ->
                    Fs.rollout_image_dimensions slot.Fs.slot_value
                    = Some (1, 1)
                | _ -> false)
              encoded_lines
          in
          let decoded =
            List.map Fs.decode_rollout_line_json encoded_lines
          in
          let reference_slots =
            List.concat_map Fs.rollout_image_reference_slots decoded
          in
          let digests =
            List.map Fs.rollout_image_slot_digest reference_slots
          in
          let broken =
            match reference_slots with
            | first :: _ ->
                let value =
                  replace_all
                    (replace_all first.Fs.slot_value "[1,1]" "[0,1]")
                    "[1, 1]" "[0, 1]"
                in
                Fs.rollout_image_dimensions value = None
                &&
                (* broken display hints do not prevent the read *)
                let broken_items =
                  List.mapi
                    (fun i item ->
                      if i = 0 then
                        Fs.json_pointer_set item first.Fs.slot_pointer
                          (J.String value)
                      else item)
                    decoded
                in
                (match
                   State.hydrate_rollout_images ~codex_home:home ~owner
                     broken_items
                 with
                 | Ok (restored, _) -> List.for_all2 json_eq restored items
                 | Error _ -> false)
            | [] -> false
          in
          db_files = [ Filename.basename db_path ]
          && owner_rows = "1" && lines_clean && legacy_ok
          && List.length reference_slots = 5
          && List.for_all
               (fun slot ->
                 Fs.rollout_image_dimensions slot.Fs.slot_value
                 = Some (1, 1))
               reference_slots
          && (match digests with
              | Ok (Some first) :: rest ->
                  List.for_all (fun d -> d = Ok (Some first)) rest
              | _ -> false)
          && broken
          &&
          match
            State.hydrate_rollout_images ~codex_home:home ~owner decoded
          with
          | Ok (restored, unavailable) ->
              Fs.unavailable_images_empty unavailable
              && List.for_all2 json_eq restored items
          | Error _ -> false );
    ( "replay_originals_round_trip_in_regular_and_compacted_history",
      let home = temp_home "img-replay" in
      let prepared_payload =
        parse
          {|{"type":"message","role":"user","content":[{"type":"input_image","image_url":"data:image/jpeg;base64,YQ=="}]}|}
      in
      let original = "data:application/octet-stream;base64,Yg==" in
      let replay_metadata with_source =
        J.Object
          ([
             ("history_sequence", J.int 7);
             ( "image_replay_sources",
               J.Array
                 (if with_source then
                    [
                      J.Object
                        [
                          ( "prepared_url_digest",
                            J.Array (List.init 20 (fun _ -> J.int 1)) );
                          ("detail", J.Null);
                          ("original_data_url", J.String original);
                        ];
                    ]
                  else []) );
           ])
      in
      let history with_source =
        [
          J.Object
            [
              ("type", J.String "response_item");
              ("payload", prepared_payload);
              ("metadata", replay_metadata with_source);
            ];
          J.Object
            [
              ("type", J.String "compacted");
              ( "payload",
                J.Object
                  [
                    ("message", J.String "summary");
                    ("replacement_history", J.Array [ prepared_payload ]);
                    ( "replacement_history_metadata",
                      J.Array [ replay_metadata with_source ] );
                    ( "guardian_history",
                      J.Array
                        [
                          (match prepared_payload with
                           | J.Object fields ->
                               J.Object
                                 (fields
                                  @ [
                                      ( "guardian_metadata",
                                        replay_metadata with_source );
                                    ])
                           | other -> other);
                        ] );
                  ] );
            ];
        ]
      in
      let items = history true in
      let fallback = history false in
      match State.externalize_rollout_images ~codex_home:home ~owner items with
      | Error _ -> false
      | Ok externalized ->
          let persisted =
            J.to_string (J.Array externalized)
          in
          let restored_ok =
            match
              State.hydrate_rollout_images ~codex_home:home ~owner
                externalized
            with
            | Ok (restored, _) -> List.for_all2 json_eq restored items
            | Error _ -> false
          in
          let digest =
            State.Blake3.hash_hex "b"
          in
          let damaged_ok =
            List.for_all
              (fun damaged_text ->
                let damaged =
                  match parse damaged_text with
                  | J.Array xs -> xs
                  | _ -> []
                in
                match
                  State.hydrate_rollout_images ~codex_home:home ~owner
                    damaged
                with
                | Ok (restored, _) ->
                    List.for_all2 json_eq restored fallback
                | Error _ -> false)
              [
                replace_all persisted
                  "data:application/octet-stream;base64,"
                  "data:image/jpeg;base64,";
                replace_all persisted digest (String.make 64 '0');
              ]
          in
          (* corrupt the stored original bytes *)
          let db_path = State.image_db_path ~codex_home:home in
          ignore
            (State.exec_sql_ok db_path
               (Printf.sprintf
                  "UPDATE images SET bytes=x'%s' WHERE digest=%s;"
                  (State.hex_encode "corrupt")
                  (State.sql_text digest)));
          let corrupt_replay_ok =
            match
              State.hydrate_rollout_images ~codex_home:home ~owner
                externalized
            with
            | Ok (restored, _) -> List.for_all2 json_eq restored fallback
            | Error _ -> false
          in
          let required =
            externalized
            @ [
                user_image_item "user"
                  (State.image_reference_token ~digest
                     ~prefix:"data:image/jpeg;base64," ());
              ]
          in
          let required_fails =
            match
              State.hydrate_rollout_images ~codex_home:home ~owner
                required
            with
            | Error _ -> true
            | Ok _ -> false
          in
          (not (contains persisted original))
          && count_occurrences persisted
               "data:application/octet-stream;base64,"
             = 3
          && restored_ok && damaged_ok && corrupt_replay_ok
          && required_fails );
    ( "unsupported_images_and_non_user_messages_remain_unchanged",
      let home = temp_home "img-unsupported" in
      let items =
        [
          user_image_item "assistant" "data:image/png;base64,aGVsbG8=";
          user_image_item "user" "DATA:image/png;BASE64,aGVsbG8=";
          user_image_item "user" "https://example.com/image.png";
          user_image_item "user" "data:image/png;base64,not-base64";
          user_image_item "user"
            "data:application/octet-stream;base64,Yg==";
        ]
      in
      match State.externalize_rollout_images ~codex_home:home ~owner items with
      | Ok externalized ->
          List.for_all2 json_eq externalized items
          && not (Sys.file_exists (State.image_db_path ~codex_home:home))
      | Error _ -> false );
    ( "missing_images_become_text_and_malformed_references_still_fail",
      let home = temp_home "img-missing" in
      let digest = State.Blake3.hash_hex "missing" in
      let items =
        [
          user_image_item "user"
            (State.image_reference_token ~digest
               ~prefix:"data:image/png;base64," ());
        ]
      in
      let missing_ok =
        match State.hydrate_rollout_images ~codex_home:home ~owner items with
        | Ok ([ restored ], _) ->
            let payload =
              Option.value (J.find "payload" restored) ~default:J.Null
            in
            J.find "content" payload
            = Some
                (parse {|[{"type":"input_text","text":"[image unavailable]"}]|})
            &&
            let passthrough =
              Option.value
                (J.find "internal_chat_message_metadata_passthrough"
                   payload)
                ~default:J.Null
            in
            J.find "content_item_kinds" passthrough
            = Some (parse {|["images.unavailable"]|})
        | _ -> false
      in
      let malformed_fails =
        match
          State.hydrate_rollout_images ~codex_home:home ~owner
            [ user_image_item "user" "@codex-rollout-image:invalid" ]
        with
        | Error _ -> true
        | Ok _ -> false
      in
      missing_ok && malformed_fails );
    ( "envelope_only_authorizes_typed_image_slots",
      let home = temp_home "img-envelope" in
      let item =
        parse
          {|{"type":"event_msg","payload":{"type":"user_message","message":"","images":["data:image/png;base64,YQ=="]}}|}
      in
      match State.externalize_rollout_images ~codex_home:home ~owner [ item ] with
      | Error _ -> false
      | Ok [ externalized ] -> (
          let line =
            match externalized with
            | J.Object fields ->
                Fs.encode_rollout_line_json
                  (J.Object
                     (("timestamp", J.String "2026-07-09T00:00:00Z")
                      :: ("ordinal", J.int 1) :: fields))
            | other -> other
          in
          let fallback =
            match Fs.json_pointer_get line "/payload/images/0" with
            | Some (J.String value) -> value
            | _ -> ""
          in
          let with_message =
            Fs.json_pointer_set line "/payload/message"
              (J.String fallback)
          in
          let expected =
            match with_message with
            | J.Object fields ->
                J.Object
                  (List.filter
                     (fun (key, _) ->
                       not
                         (List.mem key
                            [ "timestamp"; "ordinal"; "images" ]))
                     fields)
            | other -> other
          in
          let set_envelope pointer prefix =
            match J.find "images" with_message with
            | Some (J.Array [ entry ]) ->
                let entry =
                  Fs.json_pointer_set entry "/pointer" (J.String pointer)
                in
                let entry =
                  match prefix with
                  | Some prefix ->
                      Fs.json_pointer_set entry "/prefix"
                        (J.String prefix)
                  | None -> entry
                in
                Fs.json_pointer_set with_message "/images"
                  (J.Array [ entry ])
            | _ -> with_message
          in
          let untrusted =
            match externalized with
            | J.Object fields ->
                Fs.decode_rollout_line_json
                  (J.Object
                     (("timestamp", J.String "2026-07-09T00:00:00Z")
                      :: ("ordinal", J.int 1) :: fields))
            | other -> other
          in
          fallback <> ""
          && json_eq
               (Fs.decode_rollout_line_json
                  (set_envelope "/payload/message" None))
               expected
          && json_eq
               (Fs.decode_rollout_line_json
                  (set_envelope "/payload/images/0"
                     (Some "data:text/plain;base64,")))
               expected
          && not (contains (J.to_string untrusted) Fs.image_reference_prefix)
          )
      | Ok _ -> false );
  ]

let checks = session_index_checks @ metadata_checks @ image_checks
let check_count = List.length checks
