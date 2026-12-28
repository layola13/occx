(* Shallow-pin deepening round 22 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the list_threads
   orchestration cases of recorder_tests.rs and the 8
   state_db_tests.rs cases, completing the rollout crate
   with Codex_rollout_recorder_surface_semantics (writer /
   load / image cases and the shared fixtures). Modelled
   deltas as there: async is its synchronous body, fixed
   from_u128 UUIDs, cfg(test) backfill poll with a shortened
   timeout, closed handle for a closed pool. ococ overlap
   registered only; nothing reused. *)
module H = Codex_rollout_recorder_surface_semantics
open H
let checks =
  [
    check "discovery_without_database_skips_attached_threads_before_pagination"
      (fun () ->
        let home = temp_home "discovery" in
        let newest = write_session_file home "2025-01-03T12-00-00" (uuid 9001) in
        let middle = write_session_file home "2025-01-02T12-00-00" (uuid 9002) in
        ignore (write_session_file home "2025-01-01T12-00-00" (uuid 9003));
        let parent = uuid 9001 in
        ignore (Fs.append_thread_name_locked home parent "shared title");
        let attached_ok =
          List.for_all
            (fun (ts, child, mode) ->
              let path = write_session_file home ts child in
              let meta =
                line_json "session_meta"
                  (J.Object
                     [
                       ("session_id", J.String child);
                       ("id", J.String child);
                       ("timestamp", J.String ts);
                       ("cwd", J.String ".");
                       ("originator", J.String "test_originator");
                       ("cli_version", J.String "test_version");
                       ("source", J.String "cli");
                       ("model_provider", J.String "test-provider");
                       ("attached_thread", J.Bool true);
                       ("forked_from_id", J.String parent);
                       ("history_mode", J.String mode);
                     ])
              in
              let user =
                J.Object
                  [
                    ("timestamp", J.String ts);
                    ("type", J.String "event_msg");
                    ("payload", user_payload "Hello from user");
                  ]
              in
              write_file path
                (J.to_string meta ^ "\n" ^ J.to_string user ^ "\n");
              ignore (Fs.append_thread_name_locked home child "shared title");
              match Listing.read_thread_item_from_rollout path with
              | Some item -> item.List_core.ti_thread_id = Some child
              | None -> false)
            [
              ("2025-01-04T12-00-00", uuid 9004, "legacy");
              ("2025-01-03T06-00-00", uuid 9005, "paginated");
            ]
        in
        let named_ok =
          match Fs.find_thread_meta_by_name_str home "shared title" with
          | Some (_, meta_line) -> meta_line.Proto.meta.Proto.id = parent
          | None -> false
        in
        let page1 = list_page None home ~page_size:1 ~cursor:None () in
        let page1_ok, cursor =
          match page1 with
          | Ok page ->
              ( List.length page.List_core.page_items = 1
                && (List.hd page.List_core.page_items).List_core.ti_path
                   = newest
                && page.List_core.page_next_cursor <> None,
                page.List_core.page_next_cursor )
          | Error _ -> (false, None)
        in
        let page2_ok =
          match list_page None home ~page_size:1 ~cursor () with
          | Ok page ->
              List.length page.List_core.page_items = 1
              && (List.hd page.List_core.page_items).List_core.ti_path
                 = middle
          | Error _ -> false
        in
        attached_ok && named_ok && page1_ok && page2_ok);
    check "list_archived_threads_without_db_keeps_threads_without_previews"
      (fun () ->
        let home = temp_home "archived" in
        let archive = Filename.concat home "archived_sessions" in
        R.mkdir_p archive;
        let older = uuid 130 in
        let newer = uuid 131 in
        List.iter
          (fun (ts, id) ->
            write_paginated_rollout
              (Printf.sprintf "%s/rollout-%s-%s.jsonl" archive ts id)
              id [])
          [ ("2026-07-09T00-00-00", older); ("2026-07-09T00-01-00", newer) ];
        let found = ref [] in
        let rec go cursor = function
          | [] -> true
          | more :: rest -> (
              match
                Rec.list_archived_threads None (config home) ~page_size:1
                  ~cursor ~sort_key:List_core.Created_at
                  ~sort_direction:List_core.Desc ~allowed_sources:[]
                  ~model_providers:None ~cwd_filters:None
                  ~default_provider:"test-provider" ~search_term:None
                  ~include_attached_threads:false
              with
              | Ok page ->
                  found :=
                    !found
                    @ List.map
                        (fun item ->
                          ( item.List_core.ti_thread_id,
                            item.List_core.ti_preview ))
                        page.List_core.page_items;
                  List.length page.List_core.page_items = 1
                  && (page.List_core.page_next_cursor <> None) = more
                  && go page.List_core.page_next_cursor rest
              | Error _ -> false)
        in
        go None [ true; false ]
        && !found = [ (Some newer, None); (Some older, None) ]);
    check "list_threads_db_enabled_preserves_metadata_for_missing_rollout_paths"
      (fun () ->
        let home = temp_home "missing-path" in
        let id = uuid 9010 in
        let stale_path =
          Printf.sprintf
            "%s/sessions/2099/01/01/rollout-2099-01-01T00-00-00-%s.jsonl"
            home id
        in
        let runtime = runtime_of home in
        mark_complete runtime;
        let created_ms = 1735909200000L in
        let metadata =
          builder_metadata ~id ~rollout_path:stale_path ~created_ms
            ~cwd:home
        in
        (match runtime with
         | Some runtime -> ignore (Rec.runtime_upsert_thread runtime metadata)
         | None -> ());
        let valid_id = uuid 9011 in
        let valid_path =
          write_session_file home "2025-01-02T13-00-00" valid_id
        in
        let valid_metadata =
          {
            (builder_metadata ~id:valid_id ~rollout_path:valid_path
               ~created_ms:1735822800000L ~cwd:home)
            with
            Db.first_user_message = Some "Older valid thread";
            Db.preview = Some "Older valid thread";
          }
        in
        (match runtime with
         | Some runtime ->
             ignore (Rec.runtime_upsert_thread runtime valid_metadata)
         | None -> ());
        let older_path =
          write_session_file home "2025-01-01T13-00-00" (uuid 9014)
        in
        let page = list_page runtime home ~page_size:1 ~cursor:None () in
        let page_ok, cursor =
          match page with
          | Ok page ->
              ( List.length page.List_core.page_items = 1
                && (List.hd page.List_core.page_items).List_core.ti_path
                   = valid_path,
                page.List_core.page_next_cursor )
          | Error _ -> (false, None)
        in
        let stored_ok =
          match runtime with
          | Some runtime ->
              Rec.runtime_find_rollout_path_by_id runtime id (Some false)
              = Some stale_path
              && (match Rec.runtime_get_thread runtime id with
                  | Ok (Some stored) ->
                      stored.Db.rollout_path = metadata.Db.rollout_path
                      && stored.Db.preview = metadata.Db.preview
                      && stored.Db.first_user_message
                         = metadata.Db.first_user_message
                  | _ -> false)
          | None -> false
        in
        let cursor_ok =
          match cursor with
          | Some cursor -> cursor.List_core.cursor_id = Some valid_id
          | None -> false
        in
        (match runtime with
         | Some runtime -> Rec.runtime_close runtime
         | None -> ());
        let fallback_ok =
          match list_page runtime home ~page_size:1 ~cursor () with
          | Ok page ->
              List.length page.List_core.page_items = 1
              && (List.hd page.List_core.page_items).List_core.ti_path
                 = older_path
          | Error _ -> false
        in
        page_ok && stored_ok && cursor_ok && fallback_ok);
    check "list_threads_state_db_only_skips_jsonl_repair_scan" (fun () ->
        let home = temp_home "db-only" in
        let runtime = runtime_of home in
        mark_complete runtime;
        let id = uuid 9012 in
        let ts = "2025-01-03T14-00-00" in
        let path =
          Printf.sprintf "%s/sessions/2025/01/03/rollout-%s-%s.jsonl" home
            ts id
        in
        let meta =
          J.Object
            [
              ("timestamp", J.String ts);
              ("type", J.String "session_meta");
              ( "payload",
                J.Object
                  [
                    ("session_id", J.String id);
                    ("id", J.String id);
                    ("timestamp", J.String ts);
                    ("cwd", J.String home);
                    ("originator", J.String "test_originator");
                    ("cli_version", J.String "test_version");
                    ("source", J.String "cli");
                    ("model_provider", J.String "test-provider");
                  ] );
            ]
        in
        let user =
          J.Object
            [
              ("timestamp", J.String ts);
              ("type", J.String "event_msg");
              ("payload", user_payload "Hello from user");
            ]
        in
        write_file path (J.to_string meta ^ "\n" ^ J.to_string user ^ "\n");
        let cwd_filters = Some [ home ] in
        let before =
          match list_db_only runtime home ~page_size:10 ?cwd_filters () with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false
        in
        let repaired =
          match
            list_page runtime home ~page_size:10 ~cursor:None ?cwd_filters
              ()
          with
          | Ok page -> List.length page.List_core.page_items = 1
          | Error _ -> false
        in
        let after =
          match list_db_only runtime home ~page_size:10 ?cwd_filters () with
          | Ok page -> List.length page.List_core.page_items = 1
          | Error _ -> false
        in
        (match runtime with
         | Some runtime -> Rec.runtime_close runtime
         | None -> ());
        let closed_error =
          match list_db_only runtime home ~page_size:10 ?cwd_filters () with
          | Error e -> e.Fs.io_kind = "other"
          | Ok _ -> false
        in
        before && repaired && after && closed_error);
    check "list_threads_default_filter_returns_filesystem_scan_results"
      (fun () ->
        let home = temp_home "default-filter" in
        let id = uuid 9013 in
        let real_path = write_session_file home "2025-01-03T13-00-00" id in
        let stale_cwd = Filename.concat home "stale-cwd" in
        let runtime = runtime_of home in
        mark_complete runtime;
        let metadata =
          builder_metadata ~id ~rollout_path:real_path
            ~created_ms:1735909200000L ~cwd:stale_cwd
        in
        (match runtime with
         | Some runtime -> ignore (Rec.runtime_upsert_thread runtime metadata)
         | None -> ());
        let cwd_filters = Some [ stale_cwd ] in
        let db_only =
          match list_db_only runtime home ~page_size:10 ?cwd_filters () with
          | Ok page -> List.length page.List_core.page_items = 1
          | Error _ -> false
        in
        let scanned =
          match
            list_page runtime home ~page_size:10 ~cursor:None ?cwd_filters
              ()
          with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false
        in
        let repaired_db_only =
          match list_db_only runtime home ~page_size:10 ?cwd_filters () with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false
        in
        db_only && scanned && repaired_db_only);
    check "list_threads_metadata_filter_overlays_state_db_list_metadata"
      (fun () ->
        let home = temp_home "overlay" in
        let id = uuid 9015 in
        let path = write_session_file home "2025-01-03T16-00-00" id in
        let runtime = runtime_of home in
        mark_complete runtime;
        let metadata =
          {
            (builder_metadata ~id ~rollout_path:path
               ~created_ms:1735920000000L ~cwd:home)
            with
            Db.git_branch = Some "sqlite-branch";
            Db.git_sha = Some "sqlite-sha";
            Db.git_origin_url = Some "https://example.com/repo.git";
          }
        in
        (match runtime with
         | Some runtime -> ignore (Rec.runtime_upsert_thread runtime metadata)
         | None -> ());
        match
          list_page runtime home ~page_size:10 ~cursor:None
            ~allowed_sources:[ J.String "cli" ] ()
        with
        | Ok page -> (
            match page.List_core.page_items with
            | [ item ] ->
                item.List_core.ti_git_branch = Some "sqlite-branch"
                && item.List_core.ti_git_sha = Some "sqlite-sha"
                && item.List_core.ti_git_origin_url
                   = Some "https://example.com/repo.git"
            | _ -> false)
        | Error _ -> false);
    check "fill_missing_thread_item_metadata_preserves_identity_and_prefers_state_git_fields"
      (fun () ->
        let filesystem_id = uuid 140 in
        let state_id = uuid 141 in
        let section =
          J.Object
            [
              ("id", J.String "pinned");
              ("name", J.String "Pinned");
              ("appearance", J.Null);
            ]
        in
        let blank =
          {
            List_core.ti_originator = None;
            List_core.ti_path = "/tmp/filesystem-rollout.jsonl";
            List_core.ti_thread_id = Some filesystem_id;
            List_core.ti_first_user_message = Some "filesystem message";
            List_core.ti_preview = Some "filesystem preview";
            List_core.ti_section = None;
            List_core.ti_project_id = None;
            List_core.ti_daybreak_enabled = None;
            List_core.ti_cwd = None;
            List_core.ti_git_branch = Some "filesystem-branch";
            List_core.ti_git_sha = Some "filesystem-sha";
            List_core.ti_git_origin_url =
              Some "https://example.com/filesystem.git";
            List_core.ti_source = None;
            List_core.ti_history_mode = "legacy";
            List_core.ti_attached_to_thread_id = None;
            List_core.ti_parent_thread_id = None;
            List_core.ti_agent_nickname = None;
            List_core.ti_agent_role = None;
            List_core.ti_model_provider = None;
            List_core.ti_model = None;
            List_core.ti_reasoning_effort = None;
            List_core.ti_cli_version = None;
            List_core.ti_created_at = None;
            List_core.ti_updated_at = None;
            List_core.ti_recency_at = Some "2025-01-03T15:59:00.000Z";
          }
        in
        let state_item =
          {
            blank with
            List_core.ti_path = "/tmp/state-rollout.jsonl";
            List_core.ti_thread_id = Some state_id;
            List_core.ti_first_user_message = Some "state message";
            List_core.ti_preview = Some "state preview";
            List_core.ti_section = Some section;
            List_core.ti_daybreak_enabled = Some true;
            List_core.ti_cwd = Some "/tmp/state-cwd";
            List_core.ti_git_branch = Some "state-branch";
            List_core.ti_git_sha = Some "state-sha";
            List_core.ti_git_origin_url =
              Some "https://example.com/state.git";
            List_core.ti_source = Some (J.String "exec");
            List_core.ti_agent_nickname = Some "state-agent";
            List_core.ti_agent_role = Some "state-role";
            List_core.ti_model_provider = Some "state-provider";
            List_core.ti_cli_version = Some "state-version";
            List_core.ti_created_at = Some "2025-01-03T16:00:00Z";
            List_core.ti_recency_at = Some "2025-01-03T16:00:30.001Z";
            List_core.ti_updated_at = Some "2025-01-03T16:01:02.003Z";
          }
        in
        let item = Rec.fill_missing_thread_item_metadata blank state_item in
        item.List_core.ti_path = "/tmp/filesystem-rollout.jsonl"
        && item.List_core.ti_thread_id = Some filesystem_id
        && item.List_core.ti_daybreak_enabled = Some true
        && item.List_core.ti_section = Some section
        && item.List_core.ti_first_user_message = Some "filesystem message"
        && item.List_core.ti_preview = Some "filesystem preview"
        && item.List_core.ti_cwd = Some "/tmp/state-cwd"
        && item.List_core.ti_git_branch = Some "state-branch"
        && item.List_core.ti_git_sha = Some "state-sha"
        && item.List_core.ti_git_origin_url
           = Some "https://example.com/state.git"
        && item.List_core.ti_source = Some (J.String "exec")
        && item.List_core.ti_agent_nickname = Some "state-agent"
        && item.List_core.ti_agent_role = Some "state-role"
        && item.List_core.ti_model_provider = Some "state-provider"
        && item.List_core.ti_cli_version = Some "state-version"
        && item.List_core.ti_created_at = Some "2025-01-03T16:00:00Z"
        && item.List_core.ti_recency_at = Some "2025-01-03T16:00:30.001Z"
        && item.List_core.ti_updated_at = Some "2025-01-03T16:01:02.003Z");
    check "list_threads_search_repairs_stale_state_db_hits_before_returning"
      (fun () ->
        let home = temp_home "search-repair" in
        let id = uuid 9014 in
        let real_path = write_session_file home "2025-01-03T15-00-00" id in
        let runtime = runtime_of home in
        mark_complete runtime;
        let metadata =
          {
            (builder_metadata ~id ~rollout_path:real_path
               ~created_ms:1735916400000L ~cwd:home)
            with
            Db.title = "needle stale first user";
            Db.first_user_message = Some "needle stale first user";
            Db.preview = Some "needle stale first user";
          }
        in
        (match runtime with
         | Some runtime -> ignore (Rec.runtime_upsert_thread runtime metadata)
         | None -> ());
        let search_term = Some "needle" in
        let stale =
          match list_db_only runtime home ~page_size:10 ?search_term () with
          | Ok page -> List.length page.List_core.page_items = 1
          | Error _ -> false
        in
        let scanned =
          match
            list_page runtime home ~page_size:10 ~cursor:None ?search_term
              ()
          with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false
        in
        let repaired =
          match list_db_only runtime home ~page_size:10 ?search_term () with
          | Ok page -> page.List_core.page_items = []
          | Error _ -> false
        in
        stale && scanned && repaired);
    check "resume_candidate_matches_cwd_reads_latest_turn_context" (fun () ->
        let home = temp_home "resume-cwd" in
        let stale_cwd = Filename.concat home "stale" in
        let latest_cwd = Filename.concat home "latest" in
        R.mkdir_p stale_cwd;
        R.mkdir_p latest_cwd;
        let path = write_session_file home "2025-01-03T13-00-00" (uuid 9012) in
        let turn_context =
          J.Object
            [
              ("timestamp", J.String "2025-01-03T13:00:01Z");
              ("type", J.String "turn_context");
              ( "payload",
                J.Object
                  [
                    ("turn_id", J.String "turn-1");
                    ("cwd", J.String latest_cwd);
                    ("approval_policy", J.String "never");
                    ( "sandbox_policy",
                      J.Object [ ("type", J.String "read-only") ] );
                    ("model", J.String "test-model");
                    ("summary", J.String "auto");
                  ] );
            ]
        in
        append_file path (J.to_string turn_context ^ "\n");
        Rec.resume_candidate_matches_cwd path (Some stale_cwd) latest_cwd
          "test-provider");
    check "compacted_images_round_trip_with_one_blocking_thread" (fun () ->
        (* one blocking thread upstream; the synchronous body
           is that thread *)
        let home = temp_home "compacted-images" in
        let id = uuid 150 in
        let dir = Printf.sprintf "%s/sessions/2026/07/09" home in
        let path =
          Printf.sprintf "%s/rollout-2026-07-09T00-00-00-%s.jsonl" dir id
        in
        write_paginated_rollout path id [];
        let data =
          String.concat "" (List.init 32768 (fun _ -> "QUFB"))
        in
        let url = "data:image/jpeg;name=original;base64," ^ data in
        let item =
          item_of_json
            (J.Object
               [
                 ("type", J.String "compacted");
                 ( "payload",
                   J.Object
                     [
                       ("message", J.String "summary");
                       ( "replacement_history",
                         J.Array
                           [
                             J.Object
                               [
                                 ("type", J.String "message");
                                 ("role", J.String "user");
                                 ( "content",
                                   J.Array
                                     [
                                       J.Object
                                         [
                                           ("type", J.String "input_image");
                                           ("image_url", J.String url);
                                           ("detail", J.String "high");
                                         ];
                                       J.Object
                                         [
                                           ("type", J.String "input_text");
                                           ("text", J.String url);
                                         ];
                                     ] );
                               ];
                             J.Object
                               [
                                 ("type", J.String "image_generation_call");
                                 ("result", J.String data);
                                 ("status", J.String "completed");
                               ];
                           ] );
                       ( "replacement_history_metadata",
                         J.Array
                           [
                             J.Object
                               [
                                 ( "image_replay_sources",
                                   J.Array
                                     [
                                       J.Object
                                         [
                                           ( "prepared_url_digest",
                                             J.Array
                                               [
                                                 J.Number "1";
                                                 J.Number "2";
                                                 J.Number "3";
                                               ] );
                                           ( "original_data_url",
                                             J.String
                                               ("data:application/octet-stream;base64,"
                                                ^ data) );
                                         ];
                                     ] );
                               ];
                             J.Object [];
                           ] );
                     ] );
               ])
        in
        let db_blocker = Filename.concat home "rollout-images" in
        write_file db_blocker "unavailable";
        match resume_recorder home path Rec.Image_blob_references with
        | Error _ -> false
        | Ok recorder ->
            ignore (Rec.recorder_record_items recorder [ item ]);
            ignore (Rec.recorder_flush recorder);
            Sys.remove db_blocker;
            ignore (Rec.recorder_record_items recorder [ item ]);
            ignore (Rec.recorder_shutdown recorder);
            let lines = lines_of_file path in
            let counts_ok =
              match lines with
              | _ :: first :: second :: _ ->
                  count_occurrences first data = 4
                  && count_occurrences second data = 1
                  && (not (contains second "@codex-rollout-image:"))
                  && count_occurrences second "\"pointer\":" = 3
              | _ -> false
            in
            let round_trip =
              match Rec.load_rollout_items path with
              | Ok (items, _, 0) ->
                  items_json [ List.nth items 1 ]
                  = items_json [ List.nth items 2 ]
              | _ -> false
            in
            counts_ok && round_trip);
    check "cursor_to_anchor_normalizes_timestamp_format" (fun () ->
        match List_core.parse_cursor "2026-01-27T12-34-56" with
        | None -> false
        | Some cursor -> (
            match Rec.cursor_to_anchor (Some cursor) with
            | Some anchor ->
                anchor.Rec.anchor_id = None
                && Rec.format_millis_rfc3339 anchor.Rec.anchor_ts_millis
                   = "2026-01-27T12:34:56.000Z"
            | None -> false));
    check "cursor_to_anchor_preserves_recency_tie_breaker" (fun () ->
        let id = "00000000-0000-0000-0000-000000000123" in
        let token = "2026-01-27T12:34:56Z|" ^ id in
        match List_core.parse_cursor token with
        | None -> false
        | Some cursor -> (
            match Rec.cursor_to_anchor (Some cursor) with
            | Some anchor ->
                anchor.Rec.anchor_id = Some id
                && J.to_string (J.String (List_core.cursor_to_string cursor))
                   = "\"" ^ token ^ "\""
            | None -> false));
    check "list_threads_db_rejects_mismatched_sqlite_config_without_cleanup"
      (fun () ->
        let root = temp_home "mismatch" in
        let runtime_home = Filename.concat root "runtime-sqlite" in
        let requested_home = Filename.concat root "requested-sqlite" in
        R.mkdir_p runtime_home;
        R.mkdir_p requested_home;
        match
          Rec.runtime_init ~sqlite_home:runtime_home
            ~provider:"test-provider"
        with
        | Error _ -> false
        | Ok runtime ->
            let id = uuid 160 in
            let metadata =
              builder_metadata ~id
                ~rollout_path:(Filename.concat root "missing-rollout.jsonl")
                ~created_ms:1735689600000L ~cwd:root
            in
            ignore (Rec.runtime_upsert_thread runtime metadata);
            let page =
              Rec.list_threads_db (Some runtime) ~sqlite_home:requested_home
                ~page_size:10 ~cursor:None ~sort_key:List_core.Created_at
                ~sort_direction:List_core.Desc ~allowed_sources:[]
                ~model_providers:None ~cwd_filters:None
                ~include_attached_threads:false ~archived:false
                ~search_term:None
            in
            page = None
            && (match Rec.runtime_get_thread runtime id with
                | Ok (Some stored) ->
                    stored.Db.rollout_path = metadata.Db.rollout_path
                    && stored.Db.id = id
                | _ -> false));
    check "try_init_waits_for_concurrent_startup_backfill" (fun () ->
        let home = temp_home "wait-backfill" in
        match runtime_of home with
        | None -> false
        | Some runtime ->
            let claimed =
              Rec.runtime_try_claim_backfill runtime ~lease_seconds:60
              = Ok true
            in
            let completer =
              match Unix.fork () with
              | 0 ->
                  Unix.sleepf 0.025;
                  ignore
                    (Db.mark_backfill_complete ~codex_home:home
                       ~last_watermark:None);
                  exit 0
              | pid -> pid
            in
            let initialized =
              Rec.try_init_with_lease (config home)
                ~backfill_lease_seconds:(Some 60) ~poll_ms:10
                ~timeout_ms:2000
            in
            ignore (Unix.waitpid [] completer);
            claimed
            && (match initialized with
                | Ok runtime -> (
                    match Rec.runtime_get_backfill_state runtime with
                    | Ok state -> state.Db.backfill_status = "complete"
                    | Error _ -> false)
                | Error _ -> false));
    check "try_init_times_out_waiting_for_stuck_startup_backfill" (fun () ->
        let home = temp_home "stuck-backfill" in
        match runtime_of home with
        | None -> false
        | Some runtime ->
            let claimed =
              Rec.runtime_try_claim_backfill runtime ~lease_seconds:60
              = Ok true
            in
            let result =
              Rec.try_init_with_lease (config home)
                ~backfill_lease_seconds:(Some 60) ~poll_ms:10
                ~timeout_ms:300
            in
            claimed
            && (match result with
                | Error message ->
                    contains message "timed out waiting for state db backfill"
                | Ok _ -> false));
    check "reconcile_rollout_preserves_existing_explicit_title" (fun () ->
        let home = temp_home "reconcile-title" in
        let id = uuid 170 in
        let path =
          Printf.sprintf "%s/sessions/2026/06/01/rollout-2026-06-01T14-26-25-%s.jsonl"
            home id
        in
        let meta =
          line_json "session_meta"
            (J.Object
               [
                 ("session_id", J.String id);
                 ("id", J.String id);
                 ("timestamp", J.String "2026-06-01T14:26:25Z");
                 ("cwd", J.String home);
                 ("originator", J.String "test");
                 ("cli_version", J.String "test");
                 ("source", J.String "cli");
                 ("model_provider", J.String "test-provider");
               ])
        in
        let user = line_json "event_msg" (user_payload "Hey") in
        write_file path (J.to_string meta ^ "\n" ^ J.to_string user ^ "\n");
        let runtime = runtime_of home in
        match
          Db.extract_metadata_from_rollout_outcome ~rollout_path:path
            ~default_provider:"test-provider" ()
        with
        | Error _ -> false
        | Ok outcome ->
            let metadata = outcome.Db.outcome_metadata in
            let extracted_ok =
              metadata.Db.title = "Hey"
              && metadata.Db.first_user_message = Some "Hey"
            in
            (match runtime with
             | Some runtime ->
                 ignore
                   (Rec.runtime_upsert_thread runtime
                      { metadata with Db.title = "math" })
             | None -> ());
            Rec.reconcile_rollout runtime ~codex_home:home
              ~default_provider:"test-provider" ~archived_only:false path;
            extracted_ok
            && (match runtime with
                | Some runtime -> (
                    match Rec.runtime_get_thread runtime id with
                    | Ok (Some stored) ->
                        stored.Db.title = "math"
                        && stored.Db.first_user_message = Some "Hey"
                    | _ -> false)
                | None -> false));
    check "filesystem_repair_preserves_existing_rollout_path" (fun () ->
        let home = temp_home "repair-path" in
        let id = uuid 180 in
        let write_rollout message =
          let path =
            Printf.sprintf
              "%s/sessions/2026/06/01/rollout-2026-06-01T14-26-25-%s.jsonl"
              home id
          in
          let meta =
            line_json "session_meta"
              (J.Object
                 [
                   ("session_id", J.String id);
                   ("id", J.String id);
                   ("timestamp", J.String "2026-06-01T14:26:25Z");
                   ("cwd", J.String home);
                   ("originator", J.String "test");
                   ("cli_version", J.String "test");
                   ("source", J.String "cli");
                   ("model_provider", J.String "test-provider");
                   ("history_mode", J.String "paginated");
                 ])
          in
          let user = line_json "event_msg" (user_payload message) in
          write_file path (J.to_string meta ^ "\n" ^ J.to_string user ^ "\n");
          path
        in
        let initial = write_rollout "Old" in
        let old_rollout_id = uuid 181 in
        let old_path =
          Filename.concat (Filename.dirname initial)
            (Printf.sprintf "rollout-2026-06-01T14-26-25-%s_%s.jsonl" id
               old_rollout_id)
        in
        Unix.rename initial old_path;
        let active = write_rollout "Current" in
        let runtime = runtime_of home in
        (match
           Db.extract_metadata_from_rollout_outcome ~rollout_path:active
             ~default_provider:"test-provider" ()
         with
         | Ok outcome -> (
             match runtime with
             | Some runtime ->
                 ignore
                   (Rec.runtime_upsert_thread runtime
                      outcome.Db.outcome_metadata)
             | None -> ())
         | Error _ -> ());
        let unchanged () =
          match runtime with
          | Some runtime -> (
              match Rec.runtime_get_thread runtime id with
              | Ok (Some stored) ->
                  stored.Db.rollout_path = active
                  && stored.Db.archived_at = None
              | _ -> false)
          | None -> false
        in
        Rec.read_repair_rollout_path runtime ~codex_home:home (Some id) None
          old_path;
        let after_read_repair = unchanged () in
        Rec.reconcile_rollout runtime ~codex_home:home
          ~default_provider:"test-provider" old_path;
        let after_reconcile = unchanged () in
        let archive = Filename.concat home "archived_sessions" in
        R.mkdir_p archive;
        let archived =
          Fs.compressed_rollout_path
            (Filename.concat archive (Filename.basename active))
        in
        (match Fs.zstd_compress (read_file active) with
         | Ok data -> write_file archived data
         | Error _ -> ());
        let repair path =
          Rec.read_repair_rollout_path runtime ~codex_home:home (Some id)
            (Some true) path
        in
        repair archived;
        let archive_copy_keeps = unchanged () in
        Sys.remove active;
        let compressed_active = Fs.compressed_rollout_path active in
        write_file compressed_active (read_file archived);
        repair archived;
        let compressed_active_keeps = unchanged () in
        Sys.remove compressed_active;
        let other = Filename.concat archive (Filename.basename old_path) in
        Unix.rename old_path other;
        repair other;
        let other_revision_keeps = unchanged () in
        repair archived;
        let moved_ok =
          match runtime with
          | Some runtime -> (
              match Rec.runtime_get_thread runtime id with
              | Ok (Some stored) ->
                  stored.Db.rollout_path = archived
                  && stored.Db.archived_at = Some stored.Db.updated_at
              | _ -> false)
          | None -> false
        in
        after_read_repair && after_reconcile && archive_copy_keeps
        && compressed_active_keeps && other_revision_keeps && moved_ok);
    check "reconcile_rollout_preserves_existing_paginated_memory_mode"
      (fun () ->
        let home = temp_home "reconcile-memory" in
        let id = uuid 190 in
        let path =
          Printf.sprintf "%s/sessions/2026/06/01/rollout-2026-06-01T14-26-25-%s.jsonl"
            home id
        in
        let meta =
          line_json "session_meta"
            (J.Object
               [
                 ("session_id", J.String id);
                 ("id", J.String id);
                 ("timestamp", J.String "2026-06-01T14:26:25Z");
                 ("cwd", J.String home);
                 ("originator", J.String "test");
                 ("cli_version", J.String "test");
                 ("source", J.String "cli");
                 ("model_provider", J.String "test-provider");
                 ("history_mode", J.String "paginated");
               ])
        in
        let user = line_json "event_msg" (user_payload "Hey") in
        write_file path (J.to_string meta ^ "\n" ^ J.to_string user ^ "\n");
        let runtime = runtime_of home in
        Rec.reconcile_rollout runtime ~codex_home:home
          ~default_provider:"test-provider" path;
        let set_ok =
          match runtime with
          | Some runtime ->
              Rec.runtime_set_thread_memory_mode runtime id "disabled"
              = Ok true
          | None -> false
        in
        Rec.reconcile_rollout runtime ~codex_home:home
          ~default_provider:"test-provider" path;
        set_ok
        && (match runtime with
            | Some runtime ->
                Rec.runtime_get_thread_memory_mode runtime id
                = Ok (Some "disabled")
            | None -> false));
  ]
let check_count = List.length checks
