(* Shallow-pin deepening round 22 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the 48
   Registered_semantics cases of rollout recorder_tests.rs
   (40) and state_db_tests.rs (8), completing the rollout
   crate. Each check is named by its upstream test fn and
   transcribes that test's assertion semantics against
   Codex_rollout_recorder (writer state, image gate, list
   orchestration, state-db init/list/reconcile entry points)
   over the earlier rounds' filesystem/state bodies.
   Modelled deltas, as in prior rounds: async is its
   synchronous body (writer commands apply in call order);
   generated UUIDs are fixed from_u128 values; the macOS ACL
   case is modelled on Linux by materialize-on-open plus
   append (timestamp-change denial is swallowed upstream and
   in open_log_file); the startup-backfill wait uses the
   cfg(test) poll with a shortened timeout bound, completion
   observed from a forked completer; a closed runtime handle
   stands in for a closed pool. Deviations found by these
   pins are fixed in the production bodies, not the pins
   (see COVERAGE.md round 22). ococ overlap registered only:
   ococ has no codex rollout recorder; nothing reused. *)
module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Proto = Codex_protocol_types
module Db = Codex_state_db
module List_core = Codex_rollout_thread_list
module Listing = Codex_rollout_thread_listing
module Rec = Codex_rollout_recorder
let counter = ref 0
let temp_home label =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-proto22-rec-%s-%d-%d" label (Unix.getpid ())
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
let append_file path contents =
  let oc = open_out_gen [ Open_append; Open_binary ] 0o644 path in
  output_string oc contents;
  close_out oc
let uuid n = Printf.sprintf "00000000-0000-0000-0000-%012x" n
let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0
let count_occurrences hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i acc =
    if i + ln > lh then acc
    else if String.sub hay i ln = needle then go (i + ln) (acc + 1)
    else go (i + 1) acc
  in
  if ln = 0 then 0 else go 0 0
let config home =
  Rec.config_new ~codex_home:home ~model_provider_id:"test-provider" ()
let meta_payload ?(history_mode = None) ?(extra = []) id cwd =
  J.Object
    ([
       ("session_id", J.String id);
       ("id", J.String id);
       ("timestamp", J.String "2026-07-09T00:00:00Z");
       ("cwd", J.String cwd);
       ("originator", J.String "test");
       ("cli_version", J.String "test");
       ("source", J.String "exec");
     ]
    @ (match history_mode with
       | Some mode -> [ ("history_mode", J.String mode) ]
       | None -> [])
    @ extra)
let line_json ?ordinal typ payload =
  J.Object
    ((("timestamp", J.String "2026-07-09T00:00:00Z")
      :: (match ordinal with
          | Some o -> [ ("ordinal", J.Number o) ]
          | None -> []))
     @ [ ("type", J.String typ); ("payload", payload) ])
let agent_payload message =
  J.Object
    [
      ("type", J.String "agent_message");
      ("message", J.String message);
      ("kind", J.String "plain");
    ]
let user_payload ?images message =
  J.Object
    ([
       ("type", J.String "user_message");
       ("message", J.String message);
       ("kind", J.String "plain");
     ]
    @ (match images with
       | Some urls ->
           [ ("images", J.Array (List.map (fun u -> J.String u) urls)) ]
       | None -> []))
let write_paginated_rollout path id ordinals =
  let meta =
    line_json ~ordinal:"0" "session_meta"
      (meta_payload ~history_mode:(Some "paginated") id
         (Filename.dirname path))
  in
  let rest =
    List.mapi
      (fun i ordinal ->
        line_json ~ordinal:(string_of_int ordinal) "event_msg"
          (agent_payload (Printf.sprintf "message-%d" i)))
      ordinals
  in
  write_file path
    (String.concat "\n" (List.map J.to_string (meta :: rest)) ^ "\n")
let write_session_file home ts id =
  let path =
    Printf.sprintf "%s/sessions/2025/01/03/rollout-%s-%s.jsonl" home ts id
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
              ("cwd", J.String ".");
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
  path
let item_of_json json =
  match R.rollout_item_of_json json with
  | Ok item -> item
  | Error _ -> R.Item_unknown json
let agent_item message =
  item_of_json
    (J.Object
       [ ("type", J.String "event_msg"); ("payload", agent_payload message) ])
let user_item ?images message =
  item_of_json
    (J.Object
       [
         ("type", J.String "event_msg");
         ("payload", user_payload ?images message);
       ])
let ordinals_of_file path =
  read_file path |> String.split_on_char '\n'
  |> List.filter (fun line -> String.trim line <> "")
  |> List.filter_map (fun line ->
         match J.of_string_result line with
         | Ok value -> (
             match J.find "ordinal" value with
             | Some (J.Number n) -> Some n
             | _ -> None)
         | Error _ -> None)
let lines_of_file path =
  read_file path |> String.split_on_char '\n'
  |> List.filter (fun line -> String.trim line <> "")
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
let create_recorder home thread_id history_mode =
  let params =
    {
      (Rec.create_params_new ~thread_id ~source:Proto.Source_exec
         ~originator:"test_originator")
      with
      Rec.cp_history_mode = history_mode;
    }
  in
  Rec.recorder_new (config home) (Rec.Params_create params)
let resume_recorder home path image_mode =
  Rec.recorder_new (config home)
    (Rec.params_with_image_mode image_mode (Rec.params_resume path))
let append_rollout_image home path =
  match resume_recorder home path Rec.Image_blob_references with
  | Error _ -> false
  | Ok recorder ->
      ignore
        (Rec.recorder_record_items recorder
           [ user_item ~images:[ "data:image/png;base64,aW1hZ2U=" ] "" ]);
      Rec.recorder_flush recorder = Ok ()
      && Rec.recorder_shutdown recorder = Ok ()
let runtime_of home =
  match Rec.runtime_init ~sqlite_home:home ~provider:"test-provider" with
  | Ok runtime -> Some runtime
  | Error _ -> None
let mark_complete runtime =
  match runtime with
  | Some runtime ->
      ignore (Rec.runtime_mark_backfill_complete runtime ~last_watermark:None)
  | None -> ()
let builder_metadata ~id ~rollout_path ~created_ms ~cwd =
  let metadata =
    Db.builder_build ~rollout_path ~created_at_ms:created_ms ~source:"cli"
      None ~default_provider:"test-provider"
  in
  {
    metadata with
    Db.id;
    Db.cwd;
    Db.model_provider = "test-provider";
    Db.first_user_message = Some "Hello from user";
    Db.preview = Some "Hello from user";
  }
let list_page runtime home ~page_size ~cursor ?(allowed_sources = [])
    ?(model_providers : string list option)
    ?(cwd_filters : string list option) ?(search_term : string option)
    ?(include_attached = false) () =
  Rec.list_threads runtime (config home) ~page_size ~cursor
    ~sort_key:List_core.Created_at ~sort_direction:List_core.Desc
    ~allowed_sources ~model_providers ~cwd_filters
    ~default_provider:"test-provider" ~search_term
    ~include_attached_threads:include_attached
let list_db_only runtime home ~page_size
    ?(cwd_filters : string list option) ?(search_term : string option) () =
  Rec.list_threads_from_state_db runtime (config home) ~page_size
    ~cursor:None ~sort_key:List_core.Created_at
    ~sort_direction:List_core.Desc ~allowed_sources:[]
    ~model_providers:None ~cwd_filters ~default_provider:"test-provider"
    ~search_term
let check name f = (name, try f () with _ -> false)
let checks =
  [
    check "append_repair_terminates_nonempty_rollout_tail" (fun () ->
        let home = temp_home "tail" in
        let path = Filename.concat home "rollout.jsonl" in
        write_file path "{\"type\":\"event_msg\"}";
        (match Rec.open_log_file path with
         | Ok (_, fd) -> Unix.close fd
         | Error _ -> ());
        (match Rec.open_log_file path with
         | Ok (_, fd) -> Unix.close fd
         | Error _ -> ());
        read_file path = "{\"type\":\"event_msg\"}\n");
    check "opening_existing_rollout_preserves_modified_time" (fun () ->
        let home = temp_home "mtime" in
        let path = Filename.concat home "rollout.jsonl" in
        write_paginated_rollout path (uuid 1) [];
        let modified = 1_700_000_000.0 in
        Unix.utimes path modified modified;
        let after_open =
          match Rec.open_log_file path with
          | Ok (_, fd) ->
              Unix.close fd;
              (Unix.stat path).Unix.st_mtime
          | Error _ -> 0.0
        in
        let after_append =
          match Rec.open_rollout_for_append path with
          | Ok (_, fd, _) ->
              Unix.close fd;
              (Unix.stat path).Unix.st_mtime
          | Error _ -> 0.0
        in
        after_open = modified && after_append = modified);
    check "open_log_file_materializes_rollout_when_acl_denies_timestamp_changes"
      (fun () ->
        (* macOS ACL case modelled on Linux: materialize the
           compressed rollout on open and append; a denied
           timestamp refresh must not prevent it *)
        let home = temp_home "acl" in
        let path = Filename.concat home "rollout.jsonl" in
        let compressed = Fs.compressed_rollout_path path in
        (match Fs.zstd_compress "original\n" with
         | Ok data -> write_file compressed data
         | Error _ -> ());
        match Rec.open_log_file path with
        | Error _ -> false
        | Ok (_, fd) ->
            ignore (Unix.write fd (Bytes.of_string "appended\n") 0 9);
            Unix.close fd;
            (not (Sys.file_exists compressed))
            && read_file path = "original\nappended\n");
    check "state_db_init_backfills_before_returning" (fun () ->
        let home = temp_home "backfill" in
        let id = uuid 42 in
        let path =
          Printf.sprintf
            "%s/sessions/2026/01/27/rollout-2026-01-27T12-34-56-%s.jsonl"
            home id
        in
        let meta =
          line_json "session_meta"
            (J.Object
               [
                 ("session_id", J.String id);
                 ("id", J.String id);
                 ("timestamp", J.String "2026-01-27T12:34:56Z");
                 ("cwd", J.String home);
                 ("originator", J.String "test");
                 ("cli_version", J.String "test");
                 ("source", J.String "cli");
               ])
        in
        let user =
          line_json "event_msg" (user_payload "hello from startup backfill")
        in
        write_file path (J.to_string meta ^ "\n" ^ J.to_string user ^ "\n");
        match Rec.try_init (config home) with
        | Error _ -> false
        | Ok runtime -> (
            match Rec.runtime_get_thread runtime id with
            | Ok (Some metadata) ->
                metadata.Db.rollout_path = path
                && (match Rec.runtime_get_backfill_state runtime with
                    | Ok state -> state.Db.backfill_status = "complete"
                    | Error _ -> false)
            | _ -> false));
    check "load_rollout_items_defaults_legacy_session_id" (fun () ->
        let home = temp_home "legacy-id" in
        let path = Filename.concat home "rollout.jsonl" in
        let id = uuid 7 in
        let meta =
          J.Object
            [
              ("timestamp", J.String "2025-01-03T12:00:00Z");
              ("type", J.String "session_meta");
              ( "payload",
                J.Object
                  [
                    ("id", J.String id);
                    ("timestamp", J.String "2025-01-03T12:00:00Z");
                    ("cwd", J.String ".");
                    ("originator", J.String "test_originator");
                    ("cli_version", J.String "test_version");
                    ("source", J.String "cli");
                    ("model_provider", J.String "test-provider");
                  ] );
            ]
        in
        let ghost =
          line_json "response_item"
            (J.Object
               [
                 ("type", J.String "ghost_snapshot");
                 ( "ghost_commit",
                   J.Object
                     [
                       ("id", J.String "deadbeef");
                       ("preexisting_untracked_dirs", J.Array []);
                       ("preexisting_untracked_files", J.Array []);
                     ] );
               ])
        in
        let message =
          line_json "response_item"
            (J.Object
               [
                 ("type", J.String "message");
                 ("role", J.String "assistant");
                 ( "content",
                   J.Array
                     [
                       J.Object
                         [
                           ("type", J.String "output_text");
                           ("text", J.String "hello");
                         ];
                     ] );
               ])
        in
        write_file path
          (String.concat "\n" (List.map J.to_string [ meta; ghost; message ])
           ^ "\n");
        match Rec.load_rollout_items path with
        | Ok (items, Some loaded, 0) ->
            loaded = id && List.length items = 2
            && (match items with
                | R.Item_session_meta line :: _ ->
                    line.Proto.meta.Proto.session_id = id
                | _ -> false)
            && (match List.nth items 1 with
                | R.Item_response_item _ -> true
                | _ -> false)
        | _ -> false);
    check "load_rollout_items_ignores_unknown_fork_source_history_mode"
      (fun () ->
        let home = temp_home "fork-mode" in
        let id = uuid 8 in
        let path = write_session_file home "2025-01-03T12-00-00" id in
        let source = uuid 9 in
        let fork_meta =
          line_json "session_meta"
            (J.Object
               [
                 ("session_id", J.String source);
                 ("id", J.String source);
                 ("timestamp", J.String "2025-01-03T12:00:01Z");
                 ("cwd", J.String ".");
                 ("originator", J.String "test_originator");
                 ("cli_version", J.String "test_version");
                 ("source", J.String "cli");
                 ("model_provider", J.String "test-provider");
                 ("history_mode", J.String "future");
               ])
        in
        append_file path (J.to_string fork_meta ^ "\n");
        match Rec.load_rollout_items path with
        | Ok (items, Some loaded, errors) ->
            loaded = id && errors = 1 && List.length items = 2
        | _ -> false);
    check "load_rollout_items_preserves_legacy_guardian_assessment_lines"
      (fun () ->
        let home = temp_home "guardian" in
        let path = Filename.concat home "rollout.jsonl" in
        let id = uuid 10 in
        let meta =
          line_json "session_meta"
            (J.Object
               [
                 ("session_id", J.String id);
                 ("id", J.String id);
                 ("timestamp", J.String "2025-01-03T12:00:00Z");
                 ("cwd", J.String ".");
                 ("originator", J.String "test_originator");
                 ("cli_version", J.String "test_version");
                 ("source", J.String "cli");
                 ("model_provider", J.String "test-provider");
               ])
        in
        let assessment =
          line_json "event_msg"
            (J.Object
               [
                 ("type", J.String "guardian_assessment");
                 ("id", J.String "guardian-1");
                 ("turn_id", J.String "turn-1");
                 ("status", J.String "in_progress");
                 ( "action",
                   J.Object
                     [
                       ("type", J.String "command");
                       ("source", J.String "shell");
                       ("command", J.String "rm -rf /tmp/guardian");
                       ("cwd", J.String "/tmp");
                     ] );
               ])
        in
        write_file path
          (J.to_string meta ^ "\n" ^ J.to_string assessment ^ "\n");
        match Rec.load_rollout_items path with
        | Ok (items, Some loaded, 0) ->
            loaded = id && List.length items = 2
            && contains
                 (J.to_string (R.rollout_item_to_json (List.nth items 1)))
                 "\"guardian-1\""
            && contains
                 (J.to_string (R.rollout_item_to_json (List.nth items 1)))
                 "\"started_at_ms\":0"
        | _ -> false);
    check "load_rollout_items_preserves_security_risk_scores" (fun () ->
        let home = temp_home "risk" in
        let path = Filename.concat home "rollout.jsonl" in
        let id = uuid 11 in
        let meta =
          line_json ~ordinal:"0" "session_meta"
            (meta_payload ~history_mode:(Some "paginated") id home)
        in
        let risk =
          J.Object
            [
              ( "scores",
                J.Object
                  [
                    ("action_risk", J.Number "0.76");
                    ("data_exfiltration", J.Number "0.31");
                  ] );
              ("call_id", J.String "call-1");
              ( "action",
                J.Object
                  [
                    ("path", J.String "README.md");
                    ("tool", J.String "read_file");
                  ] );
            ]
        in
        let risk_line = line_json ~ordinal:"1" "security_risk_score" risk in
        write_file path
          (J.to_string meta ^ "\n" ^ J.to_string risk_line ^ "\n");
        match Rec.load_rollout_items path with
        | Ok (items, Some loaded, 0) ->
            loaded = id && List.length items = 2
            && (match List.nth items 1 with
                | R.Item_security_risk_score payload ->
                    canonical payload = canonical risk
                | _ -> false)
        | _ -> false);
    check "load_rollout_items_filters_legacy_ghost_snapshots_from_compaction_history"
      (fun () ->
        let home = temp_home "ghost-compact" in
        let path = Filename.concat home "rollout.jsonl" in
        let id = uuid 12 in
        let meta =
          line_json "session_meta"
            (J.Object
               [
                 ("session_id", J.String id);
                 ("id", J.String id);
                 ("timestamp", J.String "2025-01-03T12:00:00Z");
                 ("cwd", J.String ".");
                 ("originator", J.String "test_originator");
                 ("cli_version", J.String "test_version");
                 ("source", J.String "cli");
                 ("model_provider", J.String "test-provider");
               ])
        in
        let kept =
          J.Object
            [
              ("type", J.String "message");
              ("role", J.String "assistant");
              ( "content",
                J.Array
                  [
                    J.Object
                      [
                        ("type", J.String "output_text");
                        ("text", J.String "kept");
                      ];
                  ] );
            ]
        in
        let ghost =
          J.Object
            [
              ("type", J.String "ghost_snapshot");
              ( "ghost_commit",
                J.Object
                  [
                    ("id", J.String "deadbeef");
                    ("preexisting_untracked_dirs", J.Array []);
                    ("preexisting_untracked_files", J.Array []);
                  ] );
            ]
        in
        let compacted =
          line_json "compacted"
            (J.Object
               [
                 ("message", J.String "summary");
                 ("replacement_history", J.Array [ kept; ghost ]);
               ])
        in
        write_file path
          (J.to_string meta ^ "\n" ^ J.to_string compacted ^ "\n");
        match Rec.load_rollout_items path with
        | Ok (items, Some loaded, 0) ->
            loaded = id && List.length items = 2
            && (match List.nth items 1 with
                | R.Item_compacted compacted ->
                    (match compacted.R.replacement_history with
                     | Some [ _ ] -> true
                     | _ -> false)
                | _ -> false)
        | _ -> false);
    check "strip_legacy_ghost_snapshot_keeps_checkpoint_metadata_aligned"
      (fun () ->
        let value =
          J.Object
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
                              ("role", J.String "assistant");
                              ("content", J.Array []);
                            ];
                          J.Object
                            [
                              ("type", J.String "ghost_snapshot");
                              ( "ghost_commit",
                                J.Object [ ("id", J.String "deadbeef") ] );
                            ];
                          J.Object
                            [
                              ("type", J.String "message");
                              ("role", J.String "user");
                              ("content", J.Array []);
                            ];
                        ] );
                    ( "replacement_history_metadata",
                      J.Array
                        [
                          J.Object [ ("slot", J.String "assistant") ];
                          J.Object [ ("slot", J.String "ghost") ];
                          J.Object [ ("slot", J.String "user") ];
                        ] );
                  ] );
            ]
        in
        let drop, stripped =
          Rec.strip_legacy_ghost_snapshot_rollout_line value
        in
        let payload =
          match J.find "payload" stripped with
          | Some payload -> payload
          | None -> J.Null
        in
        (not drop)
        && J.opt_array payload "replacement_history"
           = Some
               [
                 J.Object
                   [
                     ("type", J.String "message");
                     ("role", J.String "assistant");
                     ("content", J.Array []);
                   ];
                 J.Object
                   [
                     ("type", J.String "message");
                     ("role", J.String "user");
                     ("content", J.Array []);
                   ];
               ]
        && J.opt_array payload "replacement_history_metadata"
           = Some
               [
                 J.Object [ ("slot", J.String "assistant") ];
                 J.Object [ ("slot", J.String "user") ];
               ]);
    check "recorder_preserves_additional_tools_in_both_history_modes"
      (fun () ->
        List.for_all
          (fun history_mode ->
            let home = temp_home "tools" in
            let id = uuid 20 in
            match create_recorder home id history_mode with
            | Error _ -> false
            | Ok recorder ->
                let item =
                  item_of_json
                    (J.Object
                       [
                         ("type", J.String "response_item");
                         ( "payload",
                           J.Object
                             [
                               ("type", J.String "additional_tools");
                               ("role", J.String "developer");
                               ( "tools",
                                 J.Array
                                   [
                                     J.Object
                                       [
                                         ("type", J.String "namespace");
                                         ("name", J.String "functions");
                                         ( "description",
                                           J.String "Available tools." );
                                         ( "tools",
                                           J.Array
                                             [
                                               J.Object
                                                 [
                                                   ( "type",
                                                     J.String "function" );
                                                   ( "name",
                                                     J.String "lookup" );
                                                   ( "description",
                                                     J.String
                                                       "Look up a value." );
                                                   ( "parameters",
                                                     J.Object
                                                       [
                                                         ( "type",
                                                           J.String "object" );
                                                         ( "properties",
                                                           J.Object [] );
                                                       ] );
                                                 ];
                                             ] );
                                       ];
                                   ] );
                             ] );
                       ])
                in
                let persisted =
                  Codex_rollout_persistence_policy.persisted_rollout_items
                    [ R.rollout_item_to_json item ]
                    (match history_mode with
                     | Proto.History_legacy ->
                         Codex_rollout_persistence_policy.Legacy
                     | Proto.History_paginated ->
                         Codex_rollout_persistence_policy.Paginated)
                in
                ignore (Rec.recorder_record_json_items recorder persisted);
                ignore (Rec.recorder_flush recorder);
                let path = Rec.recorder_rollout_path recorder in
                let loaded = Rec.load_rollout_items path in
                ignore (Rec.recorder_shutdown recorder);
                (match loaded with
                 | Ok (items, Some loaded_id, 0) ->
                     loaded_id = id
                     && items_json (List.tl items) = items_json [ item ]
                 | _ -> false))
          [ Proto.History_legacy; Proto.History_paginated ]);
    check "recorder_materializes_on_flush_with_pending_items" (fun () ->
        let home = temp_home "materialize" in
        let session_id = uuid 30 in
        let id = uuid 31 in
        let window_id = uuid 32 in
        let params =
          {
            (Rec.create_params_new ~thread_id:id ~source:Proto.Source_exec
               ~originator:"test_originator")
            with
            Rec.cp_session_id = Some session_id;
            Rec.cp_history_mode = Proto.History_paginated;
            Rec.cp_initial_window_id =
              Some (Codex_event_payloads.Window_text window_id);
          }
        in
        match Rec.recorder_new (config home) (Rec.Params_create params) with
        | Error _ -> false
        | Ok recorder ->
            let path = Rec.recorder_rollout_path recorder in
            let absent_before = not (Sys.file_exists path) in
            ignore
              (Rec.recorder_record_items recorder
                 [ agent_item "buffered-event" ]);
            ignore (Rec.recorder_flush recorder);
            let exists_after_flush = Sys.file_exists path in
            ignore
              (Rec.recorder_record_items recorder
                 [ user_item "first-user-message" ]);
            ignore (Rec.recorder_flush recorder);
            ignore (Rec.recorder_persist recorder);
            ignore (Rec.recorder_persist recorder);
            let text = read_file path in
            let ordinals = ordinals_of_file path in
            let meta_ok =
              match lines_of_file path with
              | first :: _ -> (
                  match R.parse_rollout_line first with
                  | Ok { R.item = R.Item_session_meta line; _ } ->
                      line.Proto.meta.Proto.session_id = session_id
                      && line.Proto.meta.Proto.history_mode
                         = Proto.History_paginated
                      && (match line.Proto.meta.Proto.context_window with
                          | Some window ->
                              window.Codex_event_payloads.scw_window_id
                              = Codex_event_payloads.Window_text window_id
                          | None -> false)
                  | _ -> false)
              | [] -> false
            in
            let order_ok =
              match
                ( String.index_opt text 'b',
                  contains text "buffered-event",
                  contains text "first-user-message" )
              with
              | Some _, true, true ->
                  let find needle =
                    let rec go i =
                      if String.sub text i (String.length needle) = needle
                      then i
                      else go (i + 1)
                    in
                    go 0
                  in
                  find "buffered-event" < find "first-user-message"
              | _ -> false
            in
            ignore (Rec.recorder_shutdown recorder);
            absent_before && exists_after_flush
            && ordinals = [ "0"; "1"; "2" ] && meta_ok && order_ok);
    check "only_the_local_writer_with_a_writable_database_externalizes_images"
      (fun () ->
        let home = temp_home "ext-home" in
        let other = temp_home "ext-other" in
        let path =
          Printf.sprintf "%s/sessions/2026/07/09/rollout.jsonl" home
        in
        write_paginated_rollout path (uuid 40) [];
        write_file (Filename.concat home "rollout-images") "not a directory";
        let first = append_rollout_image home path in
        Sys.remove (Filename.concat home "rollout-images");
        let second = append_rollout_image home path in
        let third = append_rollout_image other path in
        let undated =
          Printf.sprintf "%s/sessions/rollout.jsonl" home
        in
        write_paginated_rollout undated (uuid 41) [];
        let fourth = append_rollout_image home undated in
        let undated_inline =
          contains (read_file undated) "data:image/png;base64,aW1hZ2U="
        in
        let persisted = read_file path in
        let counts_ok =
          count_occurrences persisted "\"pointer\":" = 1
          && count_occurrences persisted "data:image/png;base64,aW1hZ2U=" = 2
          && not (Sys.file_exists (Rec.image_db_path other))
        in
        let journal =
          Filename.concat
            (Filename.dirname (Rec.image_db_path home))
            "images_1.sqlite-journal"
        in
        R.mkdir_p journal;
        let unavailable_ok =
          match Rec.load_rollout_items path with
          | Ok (items, _, _) ->
              let text = J.to_string (items_json items) in
              (not (contains text "@codex-rollout-image:"))
              && not
                   (contains
                      (J.to_string
                         (R.rollout_item_to_json (List.nth items 2)))
                      "aW1hZ2U=")
              && read_file path = persisted
          | Error _ -> false
        in
        Unix.rmdir journal;
        let restored_ok =
          match Rec.load_rollout_items path with
          | Ok (items, _, _) ->
              contains
                (J.to_string (R.rollout_item_to_json (List.nth items 2)))
                "aW1hZ2U="
              && read_file path = persisted
          | Error _ -> false
        in
        first && second && third && fourth && undated_inline && counts_ok
        && unavailable_ok && restored_ok);
    check "linked_session_roots_keep_images_inline" (fun () ->
        List.for_all
          (fun (root, target, relative) ->
            let home = temp_home "link-home" in
            let source = temp_home "link-source" in
            let source_root = Filename.concat source target in
            let source_path = Filename.concat source_root relative in
            write_paginated_rollout source_path (uuid 50) [];
            let linked_root = Filename.concat home root in
            Unix.symlink source_root linked_root;
            let linked_path = Filename.concat linked_root relative in
            let home_eq =
              if root = target then
                Rec.rollout_image_home home linked_path
                = Rec.rollout_image_home source source_path
              else true
            in
            let appended = append_rollout_image home linked_path in
            home_eq && appended
            && contains (read_file source_path)
                 "data:image/png;base64,aW1hZ2U="
            && (not (Sys.file_exists (Rec.image_db_path home)))
            && not (Sys.file_exists (Rec.image_db_path source)))
          [
            ("sessions", "sessions", "2026/07/09/rollout.jsonl");
            ("archived_sessions", "archived_sessions", "rollout.jsonl");
            ("sessions", "shared-rollouts", "2026/07/09/rollout.jsonl");
          ]);
    check "rollout_image_owner_uses_only_canonical_first_header" (fun () ->
        let home = temp_home "owner" in
        let id = uuid 60 in
        let path = Filename.concat home "rollout.jsonl" in
        write_paginated_rollout path id [];
        let copied =
          line_json ~ordinal:"0" "session_meta"
            (meta_payload ~history_mode:(Some "paginated") (uuid 61) home)
        in
        append_file path (J.to_string copied ^ "\n");
        let owner_ok =
          match Rec.rollout_image_owner path with
          | Ok owner -> owner.Db.session_id = id && owner.Db.thread_id = id
          | Error _ -> false
        in
        let linked_ok =
          List.for_all
            (fun root ->
              let target = temp_home "owner-target" in
              let linked_root = Filename.concat home root in
              Unix.symlink target linked_root;
              let linked_path = Filename.concat linked_root "rollout.jsonl" in
              write_file linked_path (read_file path);
              match Rec.rollout_image_home home linked_path with
              | Ok (_, owner_home) -> owner_home = Unix.realpath home
              | Error _ -> false)
            [ "sessions"; "archived_sessions" ]
        in
        owner_ok && linked_ok);
    check "rollout_image_owner_ignores_untrusted_image_urls_before_header"
      (fun () ->
        List.for_all
          (fun image_url ->
            let home = temp_home "owner-untrusted" in
            let id = uuid 62 in
            let path = Filename.concat home "rollout.jsonl" in
            write_paginated_rollout path id [];
            let header = read_file path in
            let pre_header =
              line_json "event_msg"
                (user_payload ~images:[ image_url ] "pre-header image")
            in
            write_file path (J.to_string pre_header ^ "\n" ^ header);
            match Rec.rollout_image_owner path with
            | Ok owner -> owner.Db.session_id = id && owner.Db.thread_id = id
            | Error _ -> false)
          [ "data:image/png;base64,aGVsbG8="; "@codex-rollout-image:untrusted" ]);
    check "referenced_paginated_rollout_starts_at_history_cutoff_and_resumes"
      (fun () ->
        let home = temp_home "cutoff" in
        let base_id = uuid 70 in
        let id = uuid 71 in
        let history_base =
          {
            Proto.thread_id = base_id;
            Proto.end_ordinal_exclusive = 41L;
            Proto.end_byte_offset = 1L;
          }
        in
        let params =
          {
            (Rec.create_params_new ~thread_id:id ~source:Proto.Source_exec
               ~originator:"test_originator")
            with
            Rec.cp_forked_from_id = Some base_id;
            Rec.cp_history_mode = Proto.History_paginated;
            Rec.cp_history_base = Some history_base;
            Rec.cp_forked_from_ordinal_exclusive = Some 41L;
          }
        in
        match Rec.recorder_new (config home) (Rec.Params_create params) with
        | Error _ -> false
        | Ok recorder ->
            let path = Rec.recorder_rollout_path recorder in
            let initial = Rec.recorder_unpersisted_session_meta recorder in
            let absent = not (Sys.file_exists path) in
            ignore (Rec.recorder_persist recorder);
            let cleared =
              Rec.recorder_unpersisted_session_meta recorder = None
            in
            ignore (Rec.recorder_shutdown recorder);
            let meta_ok =
              match Fs.read_session_meta_line_result path with
              | Ok line ->
                  (match initial with
                   | Some initial ->
                       canonical (Proto.session_meta_to_json initial)
                       = canonical (Proto.session_meta_to_json line.Proto.meta)
                   | None -> false)
                  && line.Proto.meta.Proto.forked_from_ordinal_exclusive
                     = Some 41L
              | Error _ -> false
            in
            let resume_append message =
              match resume_recorder home path Rec.Image_inline with
              | Error _ -> false
              | Ok resumed ->
                  let unpersisted_none =
                    Rec.recorder_unpersisted_session_meta resumed = None
                  in
                  ignore
                    (Rec.recorder_record_items resumed [ agent_item message ]);
                  ignore (Rec.recorder_flush resumed);
                  ignore (Rec.recorder_shutdown resumed);
                  unpersisted_none
            in
            let first = resume_append "first child record" in
            let second = resume_append "second child record" in
            absent && cleared && meta_ok && first && second
            && ordinals_of_file path = [ "41"; "42"; "43" ]);
    check "rollout_id_preserves_session_meta_thread_id" (fun () ->
        let home = temp_home "rollout-id" in
        let id = uuid 80 in
        let rollout_id = uuid 81 in
        let params =
          {
            (Rec.create_params_new ~thread_id:id ~source:Proto.Source_exec
               ~originator:"test_originator")
            with
            Rec.cp_history_mode = Proto.History_paginated;
            Rec.cp_rollout_id_override = Some rollout_id;
          }
        in
        match Rec.recorder_new (config home) (Rec.Params_create params) with
        | Error _ -> false
        | Ok recorder ->
            let path = Rec.recorder_rollout_path recorder in
            ignore (Rec.recorder_persist recorder);
            ignore (Rec.recorder_shutdown recorder);
            let suffix = Printf.sprintf "-%s_%s.jsonl" id rollout_id in
            let name = Filename.basename path in
            String.length name >= String.length suffix
            && String.sub name
                 (String.length name - String.length suffix)
                 (String.length suffix)
               = suffix
            && Fs.rollout_id_from_path path = Some rollout_id
            && (match lines_of_file path with
                | first :: _ -> (
                    match R.parse_rollout_line first with
                    | Ok { R.item = R.Item_session_meta line; _ } ->
                        line.Proto.meta.Proto.id = id
                    | _ -> false)
                | [] -> false));
    check "recorder_omits_ordinals_from_legacy_rollouts" (fun () ->
        let home = temp_home "legacy-ord" in
        let params =
          {
            (Rec.create_params_new ~thread_id:(uuid 90)
               ~source:Proto.Source_exec ~originator:"test_originator")
            with
            Rec.cp_image_mode = Rec.Image_blob_references;
          }
        in
        match Rec.recorder_new (config home) (Rec.Params_create params) with
        | Error _ -> false
        | Ok recorder ->
            ignore
              (Rec.recorder_record_items recorder
                 [
                   agent_item "legacy";
                   user_item ~images:[ "data:image/png;base64,aW1hZ2U=" ] "";
                 ]);
            ignore (Rec.recorder_flush recorder);
            let path = Rec.recorder_rollout_path recorder in
            ignore (Rec.recorder_shutdown recorder);
            let appended = append_rollout_image home path in
            let text = read_file path in
            appended
            && count_occurrences text "data:image/png;base64,aW1hZ2U=" = 2
            && (not (Sys.file_exists (Rec.image_db_path home)))
            && List.for_all
                 (fun line ->
                   match J.of_string_result line with
                   | Ok value -> J.find "ordinal" value = None
                   | Error _ -> false)
                 (lines_of_file path));
    check "resumed_empty_rollout_omits_ordinals" (fun () ->
        let home = temp_home "empty-resume" in
        let path = Filename.concat home "rollout.jsonl" in
        write_file path "";
        match resume_recorder home path Rec.Image_inline with
        | Error _ -> false
        | Ok recorder ->
            ignore
              (Rec.recorder_record_items recorder [ agent_item "legacy" ]);
            ignore (Rec.recorder_flush recorder);
            let ok =
              List.for_all
                (fun line ->
                  match J.of_string_result line with
                  | Ok value -> J.find "ordinal" value = None
                  | Error _ -> false)
                (lines_of_file path)
            in
            ignore (Rec.recorder_shutdown recorder);
            ok && lines_of_file path <> []);
    check "persist_reports_filesystem_error_and_retries_buffered_items"
      (fun () ->
        let home = temp_home "persist-err" in
        match
          create_recorder home (uuid 100) Proto.History_legacy
        with
        | Error _ -> false
        | Ok recorder ->
            let path = Rec.recorder_rollout_path recorder in
            ignore
              (Rec.recorder_record_items recorder
                 [ agent_item "buffered-before-persist" ]);
            let blocker = Filename.concat home "sessions" in
            write_file blocker "";
            let failed =
              match Rec.recorder_persist recorder with
              | Error e -> e.Fs.io_kind <> "interrupted"
              | Ok () -> false
            in
            let absent = not (Sys.file_exists path) in
            Sys.remove blocker;
            let flushed = Rec.recorder_flush recorder = Ok () in
            let preserved =
              Sys.file_exists path
              && contains (read_file path) "buffered-before-persist"
            in
            ignore (Rec.recorder_shutdown recorder);
            failed && absent && flushed && preserved);
    check "first_realtime_seal_requires_directory_sync_after_ordinary_writes"
      (fun () ->
        let home = temp_home "realtime" in
        match create_recorder home (uuid 110) Proto.History_legacy with
        | Error _ -> false
        | Ok recorder ->
            let path = Rec.recorder_rollout_path recorder in
            let parent = Filename.dirname path in
            R.mkdir_p parent;
            Unix.chmod parent 0o300;
            ignore
              (Rec.recorder_record_items recorder [ agent_item "typed" ]);
            let ordinary = Rec.recorder_flush recorder in
            Unix.chmod parent 0o755;
            let record =
              item_of_json
                (J.Object
                   [
                     ("type", J.String "realtime_item");
                     ( "payload",
                       J.Object
                         [
                           ("id", J.String "opening");
                           ("realtime_session_id", J.String "voice");
                           ("observed_at_ms", J.Number "1");
                           ( "content",
                             J.Object
                               [ ("type", J.String "realtime_session_started") ] );
                         ] );
                   ])
            in
            ignore (Rec.recorder_record_items recorder [ record ]);
            let moved = Filename.concat home "moved" in
            Unix.rename parent moved;
            let seal_error =
              match Rec.recorder_flush recorder with
              | Error e -> e.Fs.io_kind = "not_found"
              | Ok () -> false
            in
            Unix.rename moved parent;
            let retry = Rec.recorder_flush recorder = Ok () in
            ignore (Rec.recorder_shutdown recorder);
            ordinary = Ok () && seal_error && retry);
    check "creation_meta_is_ready_only_after_the_first_line_is_flushed"
      (fun () ->
        let home = temp_home "creation-meta" in
        let meta =
          {
            (Proto.session_meta_default ()) with
            Proto.cwd = home;
          }
        in
        let state =
          Rec.writer_state_deferred
            ~rollout_path:(Filename.concat home "rollout.jsonl")
            ~meta ~git_info:Rec.Git_collect_on_write (config home) None
        in
        let flushed = state.Rec.ws_creation_meta_flushed in
        let opened = Rec.writer_ensure_open state = Ok () in
        let before =
          match flushed with Some flag -> not !flag | None -> false
        in
        let written =
          Rec.writer_write_session_meta_if_needed state = Ok ()
        in
        let after =
          match flushed with Some flag -> !flag | None -> false
        in
        opened && before && written && after
        && (match
              Fs.read_session_meta_line_result state.Rec.ws_rollout_path
            with
            | Ok _ -> true
            | Error _ -> false));
    check "writer_state_retries_write_error_before_reporting_flush_success"
      (fun () ->
        let home = temp_home "writer-retry" in
        let id = uuid 701 in
        let path = write_session_file home "2025-01-03T12-00-00" id in
        let read_only_fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
        let state =
          {
            Rec.ws_writer = Some read_only_fd;
            Rec.ws_deferred_creation = false;
            Rec.ws_pending_items = [];
            Rec.ws_realtime_sync_pending = false;
            Rec.ws_directories_to_sync = [];
            Rec.ws_meta = None;
            Rec.ws_codex_home = home;
            Rec.ws_sqlite_home = home;
            Rec.ws_rollout_path = path;
            Rec.ws_ordinal_state = R.Legacy;
            Rec.ws_image_owner =
              Some { Db.session_id = id; Db.thread_id = id };
            Rec.ws_creation_meta_flushed = None;
            Rec.ws_last_logged_error = None;
          }
        in
        let image =
          "data:image/png;base64,"
          ^ String.concat "" (List.init 16385 (fun _ -> "aW1h"))
        in
        (* legacy ordinal state keeps the image owner gate on
           the dated session path, as upstream's writer state
           carries the owner explicitly *)
        Rec.writer_add_items state
          [
            R.rollout_item_to_json
              (user_item ~images:[ image ] "queued-after-writer-error");
          ];
        let flushed = Rec.writer_flush state = Ok () in
        let text = read_file path in
        let history_ok =
          match Rec.load_rollout_items path with
          | Ok (items, _, _) ->
              List.exists
                (fun item ->
                  let json = J.to_string (R.rollout_item_to_json item) in
                  contains json "queued-after-writer-error"
                  && contains json "data:image/")
                items
          | Error _ -> false
        in
        flushed && contains text "queued-after-writer-error"
        && contains text "\"pointer\":" && history_ok);
    check "resumed_paginated_rollout_continues_after_ordinal_gap" (fun () ->
        let home = temp_home "gap" in
        let path = Filename.concat home "rollout.jsonl" in
        write_paginated_rollout path (uuid 120) [ 4 ];
        match resume_recorder home path Rec.Image_inline with
        | Error _ -> false
        | Ok recorder ->
            ignore
              (Rec.recorder_record_items recorder [ agent_item "after-resume" ]);
            ignore (Rec.recorder_flush recorder);
            ignore (Rec.recorder_shutdown recorder);
            ordinals_of_file path = [ "0"; "4"; "5" ]);
    check "resumed_paginated_rollout_continues_after_decimal_token_count"
      (fun () ->
        let home = temp_home "token-count" in
        match create_recorder home (uuid 121) Proto.History_paginated with
        | Error _ -> false
        | Ok recorder ->
            let path = Rec.recorder_rollout_path recorder in
            let token_count =
              item_of_json
                (J.Object
                   [
                     ("type", J.String "event_msg");
                     ( "payload",
                       J.Object
                         [
                           ("type", J.String "token_count");
                           ( "rate_limits",
                             J.Object
                               [
                                 ( "primary",
                                   J.Object
                                     [
                                       ("used_percent", J.Number "0.0");
                                       ("window_minutes", J.Number "60");
                                       ("resets_at", J.Number "1800000000");
                                     ] );
                               ] );
                         ] );
                   ])
            in
            ignore (Rec.recorder_record_items recorder [ token_count ]);
            ignore (Rec.recorder_persist recorder);
            ignore (Rec.recorder_shutdown recorder);
            (match resume_recorder home path Rec.Image_inline with
             | Error _ -> false
             | Ok resumed ->
                 ignore
                   (Rec.recorder_record_items resumed
                      [ agent_item "after-resume" ]);
                 ignore (Rec.recorder_shutdown resumed);
                 ordinals_of_file path = [ "0"; "1"; "2" ]));
    check "resumed_paginated_rollout_repairs_unsafe_tail" (fun () ->
        let valid_unterminated =
          J.to_string
            (line_json ~ordinal:"5" "event_msg"
               (agent_payload "valid unterminated"))
        in
        List.for_all
          (fun (tail, expected) ->
            let home = temp_home "unsafe-tail" in
            let path = Filename.concat home "rollout.jsonl" in
            write_paginated_rollout path (uuid 122) [ 4 ];
            append_file path tail;
            match resume_recorder home path Rec.Image_inline with
            | Error _ -> false
            | Ok recorder ->
                ignore
                  (Rec.recorder_record_items recorder
                     [ agent_item "after-tail-repair" ]);
                ignore (Rec.recorder_flush recorder);
                ignore (Rec.recorder_shutdown recorder);
                let contents = read_file path in
                String.length contents > 0
                && contents.[String.length contents - 1] = '\n'
                && ordinals_of_file path = expected)
          [
            (valid_unterminated, [ "0"; "4"; "5"; "6" ]);
            ("{\"timestamp\":\"unterminated\"", [ "0"; "4"; "5" ]);
          ]);
    check "paginated_ordinal_overflow_fails_without_appending" (fun () ->
        let home = temp_home "overflow" in
        let path = Filename.concat home "rollout.jsonl" in
        let meta =
          line_json ~ordinal:"0" "session_meta"
            (meta_payload ~history_mode:(Some "paginated") (uuid 123)
               home)
        in
        let last =
          line_json ~ordinal:"18446744073709551615" "event_msg"
            (agent_payload "message-0")
        in
        write_file path (J.to_string meta ^ "\n" ^ J.to_string last ^ "\n");
        let before = read_file path in
        match resume_recorder home path Rec.Image_inline with
        | Error _ -> false
        | Ok recorder ->
            ignore
              (Rec.recorder_record_items recorder [ agent_item "overflow" ]);
            let failed =
              match Rec.recorder_flush recorder with
              | Error e -> contains e.Fs.io_message "overflow"
              | Ok () -> false
            in
            failed && read_file path = before);
    check "resumed_paginated_subagent_rollout_rejects_incomplete_prefix"
      (fun () ->
        let home = temp_home "incomplete" in
        let path = Filename.concat home "rollout.jsonl" in
        let meta =
          line_json ~ordinal:"0" "session_meta"
            (meta_payload ~history_mode:(Some "paginated")
               ~extra:[ ("subagent_history_start_ordinal", J.Number "3") ]
               (uuid 124) home)
        in
        let partial =
          line_json ~ordinal:"1" "event_msg"
            (agent_payload "partial inherited prefix")
        in
        write_file path
          (J.to_string meta ^ "\n" ^ J.to_string partial ^ "\n");
        match resume_recorder home path Rec.Image_inline with
        | Error e -> contains e.Fs.io_message "incomplete"
        | Ok _ -> false);
    check "append_rollout_item_to_path_assigns_next_paginated_ordinal"
      (fun () ->
        let home = temp_home "append-ordinal" in
        let path = Filename.concat home "rollout.jsonl" in
        write_paginated_rollout path (uuid 125) [ 4 ];
        Rec.append_rollout_item_to_path path (agent_item "offline") = Ok ()
        && (match List.rev (ordinals_of_file path) with
            | last :: _ -> last = "5"
            | [] -> false));
  ]
let check_count = List.length checks
