(* Shallow-pin deepening round 19 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the 26
   Registered_semantics cases of rollout/src/tests.rs,
   completing that file. Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against Codex_rollout_thread_listing (the
   get_threads / find_thread_path / prefetch IO bodies),
   Codex_rollout_thread_list (summary/cursor core),
   Codex_rollout (line decoder) and Codex_state_db.
   Modelled deltas, as in prior rounds: async surfaces are
   their synchronous bodies, the state DB context is the
   codex_home SQLite store, generated UUIDs are fixed
   from_u128 values, and file mtimes are set explicitly
   where upstream sets them. Deviations found by these
   pins are fixed in the production bodies, not the pins
   (see COVERAGE.md round 19). ococ overlap registered
   only: ococ has no codex rollout listing surface;
   nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Core = Codex_rollout_thread_list
module Listing = Codex_rollout_thread_listing
module State = Codex_state_db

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

let counter = ref 0

let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto19-list-%s-%d-%d" label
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

(* Uuid::from_u128(n) *)
let uuid n = Printf.sprintf "00000000-0000-0000-0000-%012x" n

let test_provider = "test-provider"

let set_mtime_from_ts path ts =
  match Core.parse_legacy_timestamp ts with
  | Some parsed ->
      let epoch = Int64.to_float parsed.Core.ts_secs in
      Unix.utimes path epoch epoch
  | None -> ()

let session_path home ts id =
  let date = String.sub ts 0 10 in
  Printf.sprintf "%s/sessions/%s/%s/%s/rollout-%s-%s.jsonl" home
    (String.sub date 0 4) (String.sub date 5 2) (String.sub date 8 2)
    ts id

let meta_line ts id source provider =
  let payload =
    [ ("session_id", J.String id); ("id", J.String id);
      ("timestamp", J.String ts); ("cwd", J.String ".");
      ("originator", J.String "test_originator");
      ("cli_version", J.String "test_version");
      ("base_instructions", J.Null) ]
    @ (match source with
       | Some source -> [ ("source", source) ]
       | None -> [])
    @ (match provider with
       | Some provider -> [ ("model_provider", J.String provider) ]
       | None -> [])
  in
  J.to_string
    (J.Object
       [ ("timestamp", J.String ts); ("type", J.String "session_meta");
         ("payload", J.Object payload) ])

let user_event_line ts message =
  J.to_string
    (J.Object
       [ ("timestamp", J.String ts); ("type", J.String "event_msg");
         ( "payload",
           J.Object
             [ ("type", J.String "user_message");
               ("message", J.String message);
               ("kind", J.String "plain") ] ) ])

let write_session_file home ts id num_records source =
  let path = session_path home ts id in
  let records =
    List.init num_records (fun i ->
        J.to_string
          (J.Object
             [ ("record_type", J.String "response");
               ("index", J.int i) ]))
  in
  write_file path
    (String.concat "\n"
       ([ meta_line ts id source (Some test_provider);
          user_event_line ts "Hello from user" ]
        @ records)
     ^ "\n");
  set_mtime_from_ts path ts;
  path

let write_session_file_with_provider home ts id source provider =
  let path = session_path home ts id in
  write_file path
    (meta_line ts id source provider ^ "\n"
     ^ user_event_line ts "Hello from user"
     ^ "\n"
     ^ J.to_string
         (J.Object
            [ ("record_type", J.String "response"); ("index", J.int 0) ])
     ^ "\n");
  set_mtime_from_ts path ts;
  path

let get_threads home page_size cursor sort_key allowed_sources providers
    default_provider =
  Listing.get_threads home page_size cursor sort_key allowed_sources
    providers None default_provider

let interactive_page home page_size cursor =
  get_threads home page_size cursor Core.Created_at
    Listing.interactive_session_sources
    (Some [ test_provider ]) test_provider

let item_ids page =
  List.filter_map
    (fun item -> item.Core.ti_thread_id)
    page.Core.page_items

let expected_item path id ts source =
  { Core.ti_originator = Some "test_originator";
    ti_path = path;
    ti_thread_id = Some id;
    ti_first_user_message = Some "Hello from user";
    ti_preview = Some "Hello from user";
    ti_section = None;
    ti_project_id = None;
    ti_daybreak_enabled = None;
    ti_cwd = Some ".";
    ti_git_branch = None;
    ti_git_sha = None;
    ti_git_origin_url = None;
    ti_source = Some source;
    ti_history_mode = "legacy";
    ti_attached_to_thread_id = None;
    ti_parent_thread_id = None;
    ti_agent_nickname = None;
    ti_agent_role = None;
    ti_model_provider = Some test_provider;
    ti_model = None;
    ti_reasoning_effort = None;
    ti_cli_version = Some "test_version";
    ti_created_at = Some ts;
    ti_updated_at = None;
    ti_recency_at = None }

(* Page equality modulo updated/recency, which upstream
   copies from the actual page (mtime-derived). *)
let page_matches page expected_items expected_cursor expected_scanned =
  List.length page.Core.page_items = List.length expected_items
  && List.for_all2
       (fun item expected ->
         item.Core.ti_recency_at = item.Core.ti_updated_at
         && { item with
              Core.ti_updated_at = None;
              ti_recency_at = None }
            = expected)
       page.Core.page_items expected_items
  && (match (page.Core.page_next_cursor, expected_cursor) with
      | None, None -> true
      | Some actual, Some expected ->
          Core.cursor_to_string actual = Core.cursor_to_string expected
      | _ -> false)
  && page.Core.page_num_scanned_files = expected_scanned
  && not page.Core.page_reached_scan_cap

let insert_state_db_thread home id rollout_path archived =
  ignore (State.init_db ~codex_home:home State.Db_state);
  ignore (State.mark_backfill_complete ~codex_home:home ~last_watermark:None);
  let created_ms = 1735905600000L in
  (* 2025-01-03T12:00:00Z *)
  let metadata =
    { State.id;
      rollout_path;
      created_at = Int64.div created_ms 1000L;
      updated_at = Int64.div created_ms 1000L;
      recency_at = Int64.div created_ms 1000L;
      created_at_ms = created_ms;
      updated_at_ms = created_ms;
      recency_at_ms = created_ms;
      source = "\"cli\"";
      history_mode = "legacy";
      thread_source = None;
      agent_nickname = None;
      agent_role = None;
      agent_path = None;
      originator = Some "test_originator";
      creator_user_id = None;
      creator_account_id = None;
      attached_thread_parent_id = None;
      model_provider = test_provider;
      model = None;
      reasoning_effort = None;
      cwd = home;
      title = "";
      name = None;
      sandbox_policy = State.read_only_sandbox_policy_json;
      approval_mode = "on-request";
      tokens_used = 0L;
      has_user_event = true;
      archived;
      archived_at =
        (if archived then Some (Int64.div created_ms 1000L) else None);
      first_user_message = Some "Hello from user";
      preview = Some "Hello from user";
      cli_version = Some "test_version";
      memory_mode = None;
      git_sha = None;
      git_branch = None;
      git_origin_url = None }
  in
  ignore
    (State.upsert_thread
       (State.db_path ~codex_home:home State.Db_state)
       metadata)

let state_db_rollout_path home id =
  match State.find_rollout_path_by_id ~codex_home:home id with
  | Ok path -> path
  | Error _ -> None

let replace_once haystack needle replacement =
  let n = String.length needle and m = String.length haystack in
  let rec find i =
    if i + n > m then None
    else if String.sub haystack i n = needle then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> haystack
  | Some i ->
      String.sub haystack 0 i ^ replacement
      ^ String.sub haystack (i + n) (m - i - n)

let set_json_field value key replacement =
  match value with
  | J.Object fields ->
      J.Object
        ((key, replacement)
         :: List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

let checks =
  [
    ( "rollout_line_decoder_preserves_canonical_json_compatibility",
      let cases =
        [ "{\"timestamp\":\"2025-01-03T12:00:00.000Z\",\"ordinal\":7,\"type\":\"event_msg\",\"payload\":{\"type\":\"token_count\",\"info\":null,\"rate_limits\":{\"limit_id\":null,\"limit_name\":null,\"primary\":{\"used_percent\":0.0,\"window_minutes\":60,\"resets_at\":1800000000},\"secondary\":{\"used_percent\":12.5,\"window_minutes\":10080,\"resets_at\":1800100000},\"credits\":null,\"individual_limit\":null,\"spend_control_reached\":null,\"plan_type\":null,\"rate_limit_reached_type\":null}}}";
          "{\"metadata\":{\"client_authored\":true},\"payload\":{\"type\":\"message\",\"role\":\"developer\",\"content\":[{\"type\":\"input_text\",\"text\":\"hello\"}]},\"type\":\"response_item\",\"ordinal\":9,\"timestamp\":\"2025-01-03T12:00:00.000Z\"}";
          "{\"timestamp\":\"2025-01-03T12:00:00.000Z\",\"ordinal\":10,\"type\":\"event_msg\",\"payload\":{\"type\":\"warning\",\"message\":\"hello\"},\"metadata\":\"ignored\"}" ]
      in
      List.for_all
        (fun encoded ->
          let value = parse encoded in
          let expected =
            if J.opt_string value "type" = Some "response_item" then
              value
            else
              match value with
              | J.Object fields ->
                  J.Object
                    (List.filter (fun (k, _) -> k <> "metadata") fields)
              | other -> other
          in
          match R.parse_rollout_line encoded with
          | Ok decoded -> json_eq (R.rollout_line_to_json decoded) expected
          | Error _ -> false)
        cases );
    ( "rollout_line_decoder_preserves_terminal_records_with_unknown_errors",
      let expected =
        parse
          "{\"timestamp\":\"2025-01-03T12:00:00.000Z\",\"type\":\"event_msg\",\"payload\":{\"type\":\"task_complete\",\"turn_id\":\"turn-1\",\"last_agent_message\":null,\"error\":{\"message\":\"The request was blocked.\",\"codex_error_info\":\"other\"},\"started_at\":10,\"completed_at\":20,\"duration_ms\":10000}}"
      in
      let with_error_info info =
        match expected with
        | J.Object fields ->
            let payload =
              Option.value (J.find "payload" expected)
                ~default:(J.Object [])
            in
            let error =
              Option.value (J.find "error" payload) ~default:(J.Object [])
            in
            let payload =
              set_json_field payload "error"
                (set_json_field error "codex_error_info" info)
            in
            J.Object
              (List.map
                 (fun (k, v) -> if k = "payload" then (k, payload) else (k, v))
                 fields)
        | other -> other
      in
      List.for_all
        (fun info ->
          match R.decode_rollout_line (with_error_info info) with
          | Ok decoded ->
              json_eq (R.rollout_line_to_json decoded) expected
          | Error _ -> false)
        [ J.String "future_error";
          parse "{\"future_error\":{\"detail\":\"new payload\"}}" ]
      && (match
            R.decode_rollout_line
              (with_error_info
                 (parse
                    "{\"active_turn_not_steerable\":{\"turn_kind\":\"unknown\"}}"))
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "find_thread_path_falls_back_when_db_path_is_stale",
      let home = temp_home "stale" in
      let id = uuid 302 in
      let ts = "2025-01-03T13-00-00" in
      let fs_path =
        write_session_file home ts id 1 (Some (J.String "cli"))
      in
      let stale =
        Printf.sprintf
          "%s/sessions/2099/01/01/rollout-2099-01-01T00-00-00-%s.jsonl"
          home id
      in
      insert_state_db_thread home id stale false;
      Listing.find_thread_path_by_id_str home id true = Ok (Some fs_path)
      && state_db_rollout_path home id = Some stale );
    ( "filesystem_lookup_distinguishes_thread_ids_from_rollout_ids",
      let home = temp_home "distinguish" in
      let thread_id = uuid 401 in
      let rollout_id = uuid 402 in
      ignore
        (write_session_file home "2025-01-03T13-00-00" thread_id 1
           (Some (J.String "cli")));
      let reverted_source =
        write_session_file home "2025-01-04T13-00-00" thread_id 1
          (Some (J.String "cli"))
      in
      let reverted_path =
        Printf.sprintf "%s/sessions/2025/01/04/rollout-2025-01-04T13-00-00-%s_%s.jsonl"
          home thread_id rollout_id
      in
      Unix.rename reverted_source reverted_path;
      let subsequent_path =
        Printf.sprintf "%s/sessions/2025/01/04/rollout-2025-01-04T13-00-00-%s_%s.jsonl"
          home thread_id (uuid 403)
      in
      write_file subsequent_path (read_file reverted_path);
      Listing.find_thread_path_by_id_str home thread_id false
      = Ok (Some subsequent_path)
      && Listing.find_rollout_path_by_rollout_id home rollout_id
         = Some reverted_path );
    ( "sibling_rollout_prefetch_preserves_first_match_for_duplicate_ids",
      let home = temp_home "sibling" in
      let owner = uuid 501 in
      let child = uuid 502 in
      let first = uuid 503 in
      let second = uuid 504 in
      let directory = home ^ "/sessions/2025/01/03" in
      let child_path =
        Printf.sprintf "%s/rollout-2025-01-03T12-00-00-%s_%s.jsonl"
          directory owner child
      in
      let first_sibling =
        Printf.sprintf "%s/rollout-2025-01-03T12-00-00-%s_%s.jsonl"
          directory owner first
      in
      let second_sibling =
        Printf.sprintf "%s/rollout-2025-01-03T12-00-00-%s_%s.jsonl"
          directory owner second
      in
      let earlier_duplicate =
        Printf.sprintf "%s/sessions/rollout-2025-01-02T12-00-00-%s.jsonl"
          home first
      in
      List.iter
        (fun path -> write_file path "")
        [ child_path; first_sibling; second_sibling; earlier_duplicate ];
      let paths =
        Listing.prefetch_sibling_rollout_paths home child_path first
      in
      List.assoc_opt first paths = Some earlier_duplicate
      && List.assoc_opt second paths = Some second_sibling );
    ( "read_thread_item_from_rollout_rejects_unknown_canonical_history_mode",
      let home = temp_home "history-mode" in
      let id = uuid 303 in
      let ts = "2025-01-03T12-00-00" in
      let path =
        write_session_file home ts id 1 (Some (J.String "cli"))
      in
      let lines = String.split_on_char '\n' (read_file path) in
      let canonical_meta = parse (List.nth lines 0) in
      let user_event = List.nth lines 1 in
      let with_payload_field line key value =
        let payload =
          Option.value (J.find "payload" line) ~default:(J.Object [])
        in
        set_json_field line "payload" (set_json_field payload key value)
      in
      let canonical_meta =
        with_payload_field canonical_meta "history_mode"
          (J.String "future")
      in
      let source_meta =
        canonical_meta
        |> fun line ->
        with_payload_field line "session_id" (J.String (uuid 304))
        |> fun line ->
        with_payload_field line "id" (J.String (uuid 304))
        |> fun line ->
        with_payload_field line "history_mode" (J.String "legacy")
      in
      write_file path
        (J.to_string canonical_meta ^ "\n" ^ user_event ^ "\n"
         ^ J.to_string source_meta ^ "\n");
      Listing.read_thread_item_from_rollout path = None );
    ( "find_thread_path_falls_back_when_db_path_points_to_another_thread",
      let home = temp_home "another" in
      let id = uuid 304 in
      let fs_path =
        write_session_file home "2025-01-03T13-00-00" id 1
          (Some (J.String "cli"))
      in
      let other_path =
        write_session_file home "2025-01-04T13-00-00" (uuid 1304) 1
          (Some (J.String "cli"))
      in
      insert_state_db_thread home id other_path false;
      Listing.find_thread_path_by_id_str home id true = Ok (Some fs_path)
      && state_db_rollout_path home id = Some other_path );
    ( "find_thread_path_repairs_missing_db_row_after_filesystem_fallback",
      let home = temp_home "repair" in
      let id = uuid 303 in
      let fs_path =
        write_session_file home "2025-01-03T13-00-00" id 1
          (Some (J.String "cli"))
      in
      ignore (State.init_db ~codex_home:home State.Db_state);
      ignore
        (State.mark_backfill_complete ~codex_home:home
           ~last_watermark:None);
      Listing.find_thread_path_by_id_str home id true = Ok (Some fs_path)
      && state_db_rollout_path home id = Some fs_path );
    ( "find_thread_path_accepts_existing_state_db_path_without_canonical_filename",
      let home = temp_home "custom-name" in
      let id = uuid 305 in
      let db_path = home ^ "/sessions/2025/01/03/custom-rollout-name.jsonl" in
      write_file db_path "";
      insert_state_db_thread home id db_path false;
      Listing.find_thread_path_by_id_str home id true = Ok (Some db_path) );
    ( "rollout_date_parts_extracts_directory_components",
      Core.rollout_date_parts "rollout-2025-03-01T09-00-00-123.jsonl"
      = Some ("2025", "03", "01") );
    ( "test_list_conversations_latest_first",
      let home = temp_home "latest" in
      let paths =
        List.map
          (fun (ts, n) ->
            write_session_file home ts (uuid n) 3
              (Some (J.String "vscode")))
          [ ("2025-01-01T12-00-00", 1); ("2025-01-02T12-00-00", 2);
            ("2025-01-03T12-00-00", 3) ]
      in
      let page = interactive_page home 10 None in
      page_matches page
        [ expected_item (List.nth paths 2) (uuid 3)
            "2025-01-03T12-00-00" (J.String "vscode");
          expected_item (List.nth paths 1) (uuid 2)
            "2025-01-02T12-00-00" (J.String "vscode");
          expected_item (List.nth paths 0) (uuid 1)
            "2025-01-01T12-00-00" (J.String "vscode") ]
        None 3 );
    ( "test_pagination_cursor",
      let home = temp_home "pagination" in
      let specs =
        [ ("2025-03-01T09-00-00", 11); ("2025-03-02T09-00-00", 22);
          ("2025-03-03T09-00-00", 33); ("2025-03-04T09-00-00", 44);
          ("2025-03-05T09-00-00", 55) ]
      in
      let paths =
        List.map
          (fun (ts, n) ->
            write_session_file home ts (uuid n) 1
              (Some (J.String "vscode")))
          specs
      in
      let expected_at index =
        let ts, n = List.nth specs index in
        expected_item (List.nth paths index) (uuid n) ts
          (J.String "vscode")
      in
      let page1 = interactive_page home 2 None in
      let cursor1 =
        Core.parse_cursor ("2025-03-04T09:00:00Z|" ^ uuid 44)
      in
      let page2 = interactive_page home 2 page1.Core.page_next_cursor in
      let cursor2 =
        Core.parse_cursor ("2025-03-02T09:00:00Z|" ^ uuid 22)
      in
      let page3 = interactive_page home 2 page2.Core.page_next_cursor in
      page_matches page1 [ expected_at 4; expected_at 3 ] cursor1 3
      && page_matches page2 [ expected_at 2; expected_at 1 ] cursor2 5
      && page_matches page3 [ expected_at 0 ] None 5 );
    ( "test_list_threads_scans_past_head_for_user_event",
      let home = temp_home "delayed" in
      let id = uuid 99 in
      let ts = "2025-05-01T10-30-00" in
      let path = session_path home ts id in
      let meta_lines =
        List.init 12 (fun i ->
            let line_id = if i = 0 then id else uuid (100 + i) in
            J.to_string
              (J.Object
                 [ ("timestamp", J.String ts);
                   ("type", J.String "session_meta");
                   ( "payload",
                     J.Object
                       [ ("session_id", J.String id);
                         ("id", J.String line_id);
                         ("timestamp", J.String ts);
                         ("cwd", J.String ".");
                         ("originator", J.String "test_originator");
                         ("cli_version", J.String "test_version");
                         ("source", J.String "vscode");
                         ("model_provider", J.String test_provider) ] )
                 ]))
      in
      let user_event = user_event_line ts "Hello from user" in
      let headers = String.concat "\n" meta_lines in
      List.for_all
        (fun event ->
          write_file path
            (headers ^ "\ninvalid json\n{\"type\":\"event_msg\"}\n"
             ^ event ^ "\n");
          set_mtime_from_ts path ts;
          let page = interactive_page home 10 None in
          match page.Core.page_items with
          | [ item ] ->
              item.Core.ti_thread_id = Some id
              && item.Core.ti_first_user_message
                 = Some "Hello from user"
          | _ -> false)
        [ user_event;
          replace_once user_event "\"event_msg\"" "\"event\\u005fmsg\"";
          replace_once user_event "\"user_message\"" "20" ] );
    ( "test_list_threads_uses_goal_objective_as_preview",
      let home = temp_home "goal-preview" in
      let id = uuid 100 in
      let ts = "2025-05-02T10-30-00" in
      let path = session_path home ts id in
      let goal_event =
        J.to_string
          (J.Object
             [ ("timestamp", J.String ts);
               ("type", J.String "event_msg");
               ( "payload",
                 J.Object
                   [ ("type", J.String "thread_goal_updated");
                     ("thread_id", J.String id);
                     ("turn_id", J.Null);
                     ( "goal",
                       J.Object
                         [ ("thread_id", J.String id);
                           ( "objective",
                             J.String "optimize the benchmark" );
                           ("status", J.String "active");
                           ("token_budget", J.Null);
                           ("tokens_used", J.int 0);
                           ("time_used_seconds", J.int 0);
                           ("created_at", J.int 1);
                           ("updated_at", J.int 1) ] ) ] ) ])
      in
      write_file path
        (meta_line ts id (Some (J.String "vscode"))
           (Some test_provider)
         ^ "\n" ^ goal_event ^ "\n");
      set_mtime_from_ts path ts;
      let page = interactive_page home 10 None in
      match page.Core.page_items with
      | [ item ] ->
          item.Core.ti_thread_id = Some id
          && item.Core.ti_preview = Some "optimize the benchmark"
          && item.Core.ti_first_user_message = None
      | _ -> false );
    ( "test_guardian_rollout_uses_compact_preview",
      let home = temp_home "guardian" in
      let id = uuid 102 in
      let ts = "2025-05-03T10-30-00" in
      let source =
        J.Object
          [ ( "subagent",
              J.Object [ ("other", J.String "guardian") ] ) ]
      in
      let path = write_session_file home ts id 1 (Some source) in
      match Listing.read_thread_item_from_rollout path with
      | Some item ->
          item.Core.ti_preview = Some State.guardian_thread_preview
          && item.Core.ti_first_user_message = None
      | None -> false );
    ( "test_goal_first_thread_reads_later_user_message",
      let home = temp_home "goal-first" in
      let id = uuid 101 in
      let ts = "2025-05-02T10-30-00" in
      let path = session_path home ts id in
      let goal_event =
        J.to_string
          (J.Object
             [ ("timestamp", J.String ts);
               ("type", J.String "event_msg");
               ( "payload",
                 J.Object
                   [ ("type", J.String "thread_goal_updated");
                     ("thread_id", J.String id);
                     ("turn_id", J.Null);
                     ( "goal",
                       J.Object
                         [ ("thread_id", J.String id);
                           ( "objective",
                             J.String "optimize the benchmark" );
                           ("status", J.String "active");
                           ("token_budget", J.Null);
                           ("tokens_used", J.int 0);
                           ("time_used_seconds", J.int 0);
                           ("created_at", J.int 1);
                           ("updated_at", J.int 1) ] ) ] ) ])
      in
      write_file path
        (meta_line ts id (Some (J.String "vscode"))
           (Some test_provider)
         ^ "\n" ^ goal_event ^ "\n"
         ^ user_event_line ts "run the benchmark" ^ "\n");
      set_mtime_from_ts path ts;
      let page = interactive_page home 10 None in
      match page.Core.page_items with
      | [ item ] ->
          item.Core.ti_thread_id = Some id
          && item.Core.ti_preview = Some "optimize the benchmark"
          && item.Core.ti_first_user_message
             = Some "run the benchmark"
      | _ -> false );
    ( "test_get_thread_contents",
      let home = temp_home "contents" in
      let id = uuid 777 in
      let ts = "2025-04-01T10-30-00" in
      let path =
        write_session_file home ts id 2 (Some (J.String "vscode"))
      in
      let page = interactive_page home 1 None in
      let meta =
        parse
          (Printf.sprintf
             "{\"timestamp\":\"%s\",\"type\":\"session_meta\",\"payload\":{\"session_id\":\"%s\",\"id\":\"%s\",\"timestamp\":\"%s\",\"cwd\":\".\",\"originator\":\"test_originator\",\"cli_version\":\"test_version\",\"base_instructions\":null,\"source\":\"vscode\",\"model_provider\":\"test-provider\"}}"
             ts id id ts)
      in
      let expected_content =
        J.to_string meta ^ "\n" ^ user_event_line ts "Hello from user"
        ^ "\n{\"record_type\":\"response\",\"index\":0}\n"
        ^ "{\"record_type\":\"response\",\"index\":1}\n"
      in
      page_matches page
        [ expected_item path id ts (J.String "vscode") ]
        None 1
      && read_file path = expected_content );
    ( "test_base_instructions_missing_in_meta_defaults_to_null",
      let home = temp_home "base-missing" in
      let id = uuid 101 in
      let ts = "2025-04-02T10-30-00" in
      let path = session_path home ts id in
      let payload =
        J.Object
          [ ("session_id", J.String id); ("id", J.String id);
            ("timestamp", J.String ts); ("cwd", J.String ".");
            ("originator", J.String "test_originator");
            ("cli_version", J.String "test_version");
            ("source", J.String "vscode");
            ("model_provider", J.String test_provider) ]
      in
      write_file path
        (J.to_string
           (J.Object
              [ ("timestamp", J.String ts);
                ("type", J.String "session_meta");
                ("payload", payload) ])
         ^ "\n" ^ user_event_line ts "Hello from user" ^ "\n");
      set_mtime_from_ts path ts;
      let page = interactive_page home 1 None in
      match page.Core.page_items with
      | [ item ] -> (
          match Listing.read_head_for_summary item.Core.ti_path with
          | Some (first :: _) ->
              J.find "base_instructions" first = Some J.Null
          | _ -> false)
      | _ -> false );
    ( "test_base_instructions_present_in_meta_is_preserved",
      let home = temp_home "base-present" in
      let id = uuid 102 in
      let ts = "2025-04-03T10-30-00" in
      let path = session_path home ts id in
      let payload =
        J.Object
          [ ("session_id", J.String id); ("id", J.String id);
            ("timestamp", J.String ts); ("cwd", J.String ".");
            ("originator", J.String "test_originator");
            ("cli_version", J.String "test_version");
            ("source", J.String "vscode");
            ("model_provider", J.String test_provider);
            ( "base_instructions",
              J.Object
                [ ("text", J.String "Custom base instructions") ] ) ]
      in
      write_file path
        (J.to_string
           (J.Object
              [ ("timestamp", J.String ts);
                ("type", J.String "session_meta");
                ("payload", payload) ])
         ^ "\n" ^ user_event_line ts "Hello from user" ^ "\n");
      set_mtime_from_ts path ts;
      let page = interactive_page home 1 None in
      match page.Core.page_items with
      | [ item ] -> (
          match Listing.read_head_for_summary item.Core.ti_path with
          | Some (first :: _) -> (
              match J.find "base_instructions" first with
              | Some base ->
                  J.opt_string base "text"
                  = Some "Custom base instructions"
              | None -> false)
          | _ -> false)
      | _ -> false );
    ( "read_head_for_summary_omits_harness_metadata",
      let home = temp_home "head-metadata" in
      let path = home ^ "/rollout.jsonl" in
      let response_item =
        parse
          "{\"type\":\"message\",\"role\":\"user\",\"content\":[{\"type\":\"input_text\",\"text\":\"hello\"}]}"
      in
      let line =
        J.Object
          [ ("timestamp", J.String "2025-04-03T10:30:00Z");
            ("type", J.String "response_item");
            ("payload", response_item);
            ("metadata", J.Object []) ]
      in
      write_file path (J.to_string line ^ "\n");
      match Listing.read_head_for_summary path with
      | Some [ head ] ->
          json_eq head response_item
          && J.find "metadata" head = None
      | _ -> false );
    ( "test_created_at_sort_uses_file_mtime_for_updated_at",
      let home = temp_home "created-mtime" in
      let id = uuid 43 in
      let ts = "2025-06-01T08-00-00" in
      let path =
        write_session_file home ts id 0 (Some (J.String "vscode"))
      in
      (match Core.parse_legacy_timestamp ts with
       | Some parsed ->
           let updated =
             Int64.to_float parsed.Core.ts_secs +. 7200.0
           in
           Unix.utimes path updated updated
       | None -> ());
      let page = interactive_page home 1 None in
      match page.Core.page_items with
      | [ item ] ->
          item.Core.ti_created_at = Some ts
          && item.Core.ti_updated_at = Some "2025-06-01T10:00:00Z"
      | _ -> false );
    ( "test_updated_at_uses_file_mtime",
      let home = temp_home "updated-mtime" in
      let id = uuid 42 in
      let ts = "2025-06-01T08-00-00" in
      let path = session_path home ts id in
      let response_lines =
        List.init 12 (fun idx ->
            J.to_string
              (J.Object
                 [ ("timestamp", J.String (Printf.sprintf "%s-%02d" ts idx));
                   ("type", J.String "response_item");
                   ( "payload",
                     J.Object
                       [ ("type", J.String "message");
                         ("role", J.String "assistant");
                         ( "content",
                           J.Array
                             [ J.Object
                                 [ ("type", J.String "output_text");
                                   ( "text",
                                     J.String
                                       (Printf.sprintf "reply-%d" idx) )
                                 ] ] ) ] ) ]))
      in
      write_file path
        (String.concat "\n"
           (meta_line ts id (Some (J.String "vscode"))
              (Some test_provider)
            :: user_event_line ts "hello" :: response_lines)
         ^ "\n");
      let page =
        get_threads home 1 None Core.Updated_at
          Listing.interactive_session_sources
          (Some [ test_provider ]) test_provider
      in
      match page.Core.page_items with
      | [ item ] -> (
          item.Core.ti_created_at = Some ts
          &&
          match
            Option.bind item.Core.ti_updated_at Core.parse_rfc3339
          with
          | Some updated ->
              let age =
                Unix.gettimeofday () -. Int64.to_float updated.Core.ts_secs
              in
              abs_float age < 30.0
          | None -> false)
      | _ -> false );
    ( "test_filesystem_cursor_pages_through_same_timestamp_ties",
      let home = temp_home "ties" in
      let ts = "2025-07-01T00-00-00" in
      let paths =
        List.map
          (fun n ->
            write_session_file home ts (uuid n) 0
              (Some (J.String "vscode")))
          [ 1; 2; 3 ]
      in
      let page1 = interactive_page home 2 None in
      let cursor1 = Core.parse_cursor (ts ^ "|" ^ uuid 2) in
      let legacy_cursor = Core.parse_cursor ts in
      page_matches page1
        [ expected_item (List.nth paths 2) (uuid 3) ts
            (J.String "vscode");
          expected_item (List.nth paths 1) (uuid 2) ts
            (J.String "vscode") ]
        cursor1 3
      && List.for_all
           (fun (cursor, expected_ids) ->
             let page = interactive_page home 2 cursor in
             item_ids page = expected_ids
             && page.Core.page_next_cursor = None)
           [ (cursor1, [ uuid 1 ]); (legacy_cursor, []) ] );
    ( "test_source_filter_excludes_non_matching_sessions",
      let home = temp_home "source-filter" in
      ignore
        (write_session_file home "2025-08-02T10-00-00" (uuid 42) 2
           (Some (J.String "cli")));
      ignore
        (write_session_file home "2025-08-01T10-00-00" (uuid 77) 2
           (Some (J.String "exec")));
      let interactive_only = interactive_page home 10 None in
      let all_sessions =
        get_threads home 10 None Core.Created_at [] None test_provider
      in
      item_ids interactive_only = [ uuid 42 ]
      && List.length all_sessions.Core.page_items = 2
      && List.mem (uuid 42) (item_ids all_sessions)
      && List.mem (uuid 77) (item_ids all_sessions) );
    ( "test_listing_filters_use_canonical_session_metadata",
      let home = temp_home "canonical-filter" in
      let id = uuid 78 in
      let ts = "2025-08-03T10-00-00" in
      let path =
        write_session_file home ts id 0 (Some (J.String "exec"))
      in
      let lines = String.split_on_char '\n' (read_file path) in
      let canonical = List.nth lines 0 in
      let user = List.nth lines 1 in
      let copied =
        let value = parse canonical in
        let payload =
          Option.value (J.find "payload" value) ~default:(J.Object [])
        in
        set_json_field value "payload"
          (set_json_field payload "source" (J.String "cli"))
      in
      write_file path
        (canonical ^ "\n" ^ J.to_string copied ^ "\n" ^ user ^ "\n");
      set_mtime_from_ts path ts;
      let page =
        get_threads home 10 None Core.Created_at
          Listing.interactive_session_sources None test_provider
      in
      page.Core.page_items = [] );
    ( "test_model_provider_filter_selects_only_matching_sessions",
      let home = temp_home "provider-filter" in
      ignore
        (write_session_file_with_provider home "2025-09-01T12-00-00"
           (uuid 1) (Some (J.String "vscode")) (Some "openai"));
      ignore
        (write_session_file_with_provider home "2025-09-01T11-00-00"
           (uuid 2) (Some (J.String "vscode")) (Some "beta"));
      ignore
        (write_session_file_with_provider home "2025-09-01T10-00-00"
           (uuid 3) (Some (J.String "vscode")) None);
      let filtered providers =
        get_threads home 10 None Core.Created_at [] providers "openai"
      in
      let openai_sessions = filtered (Some [ "openai" ]) in
      let beta_sessions = filtered (Some [ "beta" ]) in
      let unknown_sessions = filtered (Some [ "unknown" ]) in
      let all_sessions = filtered None in
      List.length openai_sessions.Core.page_items = 2
      && List.mem (uuid 1) (item_ids openai_sessions)
      && List.mem (uuid 3) (item_ids openai_sessions)
      && item_ids beta_sessions = [ uuid 2 ]
      && unknown_sessions.Core.page_items = []
      && List.length all_sessions.Core.page_items = 3 );
  ]

let check_count = List.length checks
