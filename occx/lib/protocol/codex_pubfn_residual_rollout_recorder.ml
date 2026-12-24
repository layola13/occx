(* Completeness round (2026-12-24): Unmapped_name pub fns of
   rollout metadata/model_context/persistence_metrics/recorder,
   semantic 1:1.  DB/file backends enter as callbacks; the
   decision logic, constants, metric names/tags and error
   strings are upstream-verbatim. *)

open Codex_pubfn_residual_values
module J = Codex_json
module Fs = Codex_rollout_filesystem

let backfill_batch_size = 200
let backfill_lease_seconds = 900

(* metadata.rs builder_from_session_meta *)
let builder_from_session_meta ~parse_timestamp_to_utc session_meta
    rollout_path =
  let meta =
    match opt_field session_meta "meta" with
    | Some m -> m
    | None -> session_meta
  in
  match parse_timestamp_to_utc (str_field_or meta "timestamp" "") with
  | None -> None
  | Some created_at ->
      let originator =
        match str_field meta "originator" with
        | Some o when o <> "" -> Some o
        | _ -> None
      in
      let builder =
        vobj
          [ ("id", vstr_opt (str_field meta "id"));
            ("rollout_path", vs rollout_path);
            ("created_at", vi created_at);
            ( "source",
              match field meta "source" with
              | Some s -> s
              | None -> vnull );
            ("creator_user_id", vstr_opt (str_field meta "creator_user_id"));
            ( "creator_account_id",
              vstr_opt (str_field meta "creator_account_id") );
            ("history_mode", vstr_opt (str_field meta "history_mode"));
            ("originator", vstr_opt originator);
            ("model_provider", vstr_opt (str_field meta "model_provider"));
            ("agent_nickname", vstr_opt (str_field meta "agent_nickname"));
            ("agent_role", vstr_opt (str_field meta "agent_role"));
            ("agent_path", vstr_opt (str_field meta "agent_path"));
            ("cwd", vstr_opt (str_field meta "cwd"));
            ("cli_version", vstr_opt (str_field meta "cli_version")) ]
      in
      let builder =
        match opt_field session_meta "git" with
        | Some git ->
            builder
            |> fun b ->
            set_field b "git_sha"
              (vstr_opt
                 (match opt_field git "commit_hash" with
                  | Some (J.String s) -> Some s
                  | Some hash -> str_field hash "0"
                  | None -> None))
            |> fun b ->
            set_field b "git_branch" (vstr_opt (str_field git "branch"))
            |> fun b ->
            set_field b "git_origin_url"
              (vstr_opt (str_field git "repository_url"))
        | None -> builder
      in
      Some builder

(* metadata.rs thread_id_from_rollout_path:
   RolloutFileName::parse(file_name).thread_id() *)
let thread_id_from_rollout_path path =
  let name = basename path in
  let plain =
    match strip_suffix name ".zst" with Some p -> p | None -> name
  in
  if starts_with plain "rollout-" && ends_with plain ".jsonl" then
    let stem = String.sub plain 8 (String.length plain - 8 - 6) in
    if String.length stem > 37 then
      Some (String.sub stem (String.length stem - 36) 36)
    else None
  else None

(* metadata.rs backfill_sessions_with_lease: claim lease, collect
   sessions+archived paths sorted by watermark, retain past last
   watermark, batches of 200, extract/upsert with memory-mode
   restore rules, checkpoint per batch, mark complete, stats.
   Runtime operations are callbacks returning outcomes. *)
let backfill_sessions_with_lease ~get_backfill_state ~try_claim_backfill
    ~mark_backfill_running ~collect_rollout_paths ~watermark_for_path
    ~root_exists ~extract_metadata ~normalize_cwd ~get_thread
    ~prefer_existing_git_info ~prefer_existing_explicit_title
    ~file_modified_time_utc ~upsert_thread ~set_thread_memory_mode
    ~checkpoint_backfill ~mark_backfill_complete ~record_counter
    runtime codex_home default_provider lease_seconds =
  let initial_state =
    match get_backfill_state runtime with
    | Ok state -> state
    | Error _ -> vobj [ ("status", vs "pending") ]
  in
  if str_field_or initial_state "status" "" = "complete" then
    vobj [ ("scanned", vi 0); ("upserted", vi 0); ("failed", vi 0) ]
  else
    match try_claim_backfill runtime lease_seconds with
    | Error _ ->
        vobj [ ("scanned", vi 0); ("upserted", vi 0); ("failed", vi 0) ]
    | Ok false ->
        vobj [ ("scanned", vi 0); ("upserted", vi 0); ("failed", vi 0) ]
    | Ok true ->
        let state =
          match get_backfill_state runtime with
          | Ok state -> state
          | Error _ -> vobj [ ("status", vs "running") ]
        in
        if str_field_or state "status" "" <> "running" then
          ignore (mark_backfill_running runtime);
        let rollout_paths =
          List.concat_map
            (fun (subdir, archived) ->
              let root = join_path codex_home subdir in
              if not (root_exists root) then []
              else
                match collect_rollout_paths root with
                | Error _ -> []
                | Ok paths ->
                    List.map
                      (fun path ->
                        vobj
                          [ ("path", vs path);
                            ("archived", vb archived);
                            ( "watermark",
                              vs (watermark_for_path codex_home path) ) ])
                      paths)
            [ ("sessions", false); ("archived_sessions", true) ]
        in
        let rollout_paths =
          sort_by_str "watermark" rollout_paths
        in
        let rollout_paths =
          match str_field state "last_watermark" with
          | Some last ->
              List.filter
                (fun e -> str_field_or e "watermark" "" > last)
                rollout_paths
          | None -> rollout_paths
        in
        let scanned = ref 0 and upserted = ref 0 and failed = ref 0 in
        let last_watermark = ref (str_field state "last_watermark") in
        List.iter
          (fun batch ->
            List.iter
              (fun rollout ->
                incr scanned;
                let path = str_field_or rollout "path" "" in
                match extract_metadata path default_provider with
                | Error _ -> incr failed
                | Ok outcome ->
                    let parse_errors =
                      int_field_or outcome "parse_errors" 0
                    in
                    if parse_errors > 0 then
                      record_counter "db_error" parse_errors
                        [ ("stage", "backfill_sessions") ];
                    let metadata =
                      match opt_field outcome "metadata" with
                      | Some m -> m
                      | None -> vobj []
                    in
                    let metadata =
                      set_field metadata "cwd"
                        (vs
                           (normalize_cwd
                              (str_field_or metadata "cwd" "")))
                    in
                    let memory_mode =
                      match str_field outcome "memory_mode" with
                      | Some m -> m
                      | None -> "enabled"
                    in
                    let existing =
                      match
                        get_thread runtime
                          (str_field_or metadata "id" "")
                      with
                      | Ok existing -> existing
                      | Error _ -> None
                    in
                    let restore_memory_mode =
                      existing = None
                      || str_field_or metadata "history_mode" ""
                         = "legacy"
                    in
                    let metadata =
                      match existing with
                      | Some existing ->
                          metadata
                          |> fun m -> prefer_existing_git_info m existing
                          |> fun m ->
                          prefer_existing_explicit_title m existing
                      | None -> metadata
                    in
                    let metadata =
                      if
                        bool_field_or rollout "archived" false
                        && not (is_some_field metadata "archived_at")
                      then
                        set_field metadata "archived_at"
                          (vint_opt
                             (match file_modified_time_utc path with
                              | Some _ as v -> v
                              | None ->
                                  int_field metadata "updated_at"))
                      else metadata
                    in
                    (match upsert_thread runtime metadata with
                     | Error _ -> incr failed
                     | Ok () ->
                         if restore_memory_mode then
                           match
                             set_thread_memory_mode runtime
                               (str_field_or metadata "id" "")
                               memory_mode
                           with
                           | Error _ -> incr failed
                           | Ok () -> incr upserted
                         else incr upserted))
              batch;
            match last_opt batch with
            | Some last_entry -> (
                match
                  checkpoint_backfill runtime
                    (str_field_or last_entry "watermark" "")
                with
                | Ok () ->
                    last_watermark :=
                      str_field last_entry "watermark"
                | Error _ -> ())
            | None -> ())
          (chunks backfill_batch_size rollout_paths);
        ignore (mark_backfill_complete runtime !last_watermark);
        record_counter "db_backfill" !upserted [ ("status", "upserted") ];
        record_counter "db_backfill" !failed [ ("status", "failed") ];
        vobj
          [ ("scanned", vi !scanned);
            ("upserted", vi !upserted);
            ("failed", vi !failed);
            ( "timer_status",
              vs
                (if !failed = 0 then "success"
                 else if !upserted = 0 then "failed"
                 else "partial_failure") ) ]

(* metadata.rs backfill_sessions = with_lease(BACKFILL_LEASE_SECONDS) *)
let backfill_sessions ~backfill_with_lease runtime codex_home
    default_provider =
  backfill_with_lease runtime codex_home default_provider
    backfill_lease_seconds

(* model_context.rs parse_model_context_item /
   parse_model_context_line: MCP completion projection first,
   then parse, then project_for_model_context. *)
let parse_model_context_item ~project_mcp_completion
    ~parse_rollout_item ~project_for_model_context json =
  let parsed =
    match project_mcp_completion json with
    | Some value -> ok value
    | None -> parse_rollout_item json
  in
  match parsed with
  | Error e -> Error e
  | Ok item -> ok (project_for_model_context item)

let parse_model_context_line ~project_mcp_completion
    ~decode_rollout_line ~parse_rollout_line_bytes
    ~project_for_model_context bytes =
  let parsed =
    match project_mcp_completion bytes with
    | Some value -> decode_rollout_line value
    | None -> parse_rollout_line_bytes bytes
  in
  match parsed with
  | Error e -> Error e
  | Ok line ->
      let item =
        match opt_field line "item" with Some i -> i | None -> line
      in
      ok (project_for_model_context item)

(* persistence_metrics.rs record_batch: per-item byte metrics,
   dropped=0 persisted, missing persisted = measurement error
   (serialize_projection) and skip; append counters pre/post
   filter; turn boundary errors and completed turn byte
   histograms.  Returns the metric events in upstream order. *)
let record_batch ~enabled ~update_turn_measurements items measurement =
  if not enabled then []
  else
    let events = ref [] in
    let emit e = events := e :: !events in
    List.iter
      (fun item ->
        let item_type = str_field_or item "rollout_item_type" "" in
        match int_field item "payload_bytes" with
        | None ->
            emit
              (vobj
                 [ ("metric", vs "codex.rollout.persistence.measurement_error");
                   ("inc", vi 1);
                   ("rollout_item_type", vs item_type);
                   ("phase", vs "serialize") ])
        | Some payload_bytes ->
            emit
              (vobj
                 [ ("metric", vs "item_bytes");
                   ("phase", vs "before_projection");
                   ("rollout_item_type", vs item_type);
                   ("bytes", vi payload_bytes) ]);
            let persisted =
              match int_field item "persisted_payload_bytes" with
              | Some persisted ->
                  emit
                    (vobj
                       [ ("metric", vs "item_bytes");
                         ("phase", vs "after_projection");
                         ("rollout_item_type", vs item_type);
                         ("bytes", vi persisted) ]);
                  Some persisted
              | None
                when str_field_or item "decision" "" = "dropped" ->
                  Some 0
              | None ->
                  emit
                    (vobj
                       [ ( "metric",
                           vs
                             "codex.rollout.persistence.measurement_error"
                         );
                         ("inc", vi 1);
                         ("rollout_item_type", vs item_type);
                         ("phase", vs "serialize_projection") ]);
                  None
            in
            (match persisted with
             | None -> ()
             | Some persisted ->
                 let bytes_removed = max 0 (payload_bytes - persisted) in
                 if bytes_removed > 0 then
                   emit
                     (vobj
                        [ ( "metric",
                            vs "codex.rollout.persistence.bytes_removed" );
                          ("bytes", vi bytes_removed);
                          ( "decision",
                            vs (str_field_or item "decision" "") );
                          ("rollout_item_type", vs item_type);
                          ("encoding", vs "rollout_item_json_v1");
                          ("sample_rate", vs "0.01") ])))
      (list_field measurement "items");
    emit
      (vobj
         [ ("metric", vs "codex.rollout.persistence.append");
           ("inc", vi 1);
           ("stage", vs "pre_filter");
           ("sample_rate", vs "0.01") ]);
    let post_filter_items =
      match opt_field measurement "post_filter" with
      | Some pf -> int_field_or pf "items" 0
      | None -> 0
    in
    if post_filter_items > 0 then
      emit
        (vobj
           [ ("metric", vs "codex.rollout.persistence.append");
             ("inc", vi 1);
             ("stage", vs "post_filter");
             ("sample_rate", vs "0.01") ]);
    (match update_turn_measurements items measurement with
     | None -> ()
     | Some turn_update ->
         List.iter
           (fun boundary_type ->
             emit
               (vobj
                  [ ( "metric",
                      vs "codex.rollout.persistence.measurement_error" );
                    ("inc", vi 1);
                    ("rollout_item_type", vs boundary_type);
                    ("phase", vs "turn_boundary") ]))
           (str_list_field turn_update "boundary_errors");
         List.iter
           (fun turn ->
             let totals =
               match opt_field turn "totals" with
               | Some t -> t
               | None -> vobj []
             in
             List.iter
               (fun (stage, key) ->
                 let stage_totals =
                   match opt_field totals key with
                   | Some t -> t
                   | None -> vobj []
                 in
                 emit
                   (vobj
                      [ ( "metric",
                          vs "codex.rollout.persistence.turn_bytes_v2" );
                        ( "bytes",
                          vi (int_field_or stage_totals "payload_bytes" 0)
                        );
                        ("stage", vs stage);
                        ("outcome", vs (str_field_or turn "outcome" ""));
                        ("encoding", vs "rollout_item_json_v1");
                        ("sample_rate", vs "0.01") ]))
               [ ("before_projection", "pre_filter");
                 ("after_projection", "post_filter") ])
           (list_field turn_update "completed"));
    List.rev !events

(* recorder.rs RolloutImageMode::is_inline *)
let is_inline mode = mode = "inline"

(* recorder.rs list_threads_from_state_db / list_archived_threads:
   list_threads_with_db_fallback with fixed archive filter /
   repair mode / attached flag. *)
let list_threads_from_state_db ~list_threads_with_db_fallback state_db_ctx
    config page_size cursor sort_key sort_direction allowed_sources
    model_providers cwd_filters default_provider search_term =
  list_threads_with_db_fallback state_db_ctx config page_size cursor
    sort_key sort_direction allowed_sources model_providers cwd_filters
    default_provider "active" "state_db_only" search_term false

let list_archived_threads ~list_threads_with_db_fallback state_db_ctx
    config page_size cursor sort_key sort_direction allowed_sources
    model_providers cwd_filters default_provider search_term
    include_attached_threads =
  list_threads_with_db_fallback state_db_ctx config page_size cursor
    sort_key sort_direction allowed_sources model_providers cwd_filters
    default_provider "archived" "scan_and_repair" search_term
    include_attached_threads

(* recorder.rs find_latest_thread_path: DB pages first (Desc),
   fallback reasons db_unavailable/db_error/missing_row recorded,
   then filesystem pages. *)
let find_latest_thread_path ~list_threads_db ~select_resume_path_from_db_page
    ~record_fallback ~get_threads ~select_resume_path state_db_ctx
    config page_size cursor sort_key allowed_sources model_providers
    default_provider filter_cwd =
  let fallback_reason = ref None in
  let db_result =
    match state_db_ctx with
    | None ->
        fallback_reason := Some "db_unavailable";
        None
    | Some ctx ->
        let rec loop db_cursor =
          match
            list_threads_db ctx config page_size db_cursor sort_key
              "desc" allowed_sources model_providers filter_cwd
          with
          | None ->
              fallback_reason := Some "db_error";
              None
          | Some page -> (
              match
                select_resume_path_from_db_page page filter_cwd
                  default_provider
              with
              | Some path -> Some path
              | None -> (
                  match str_field page "next_anchor" with
                  | None ->
                      fallback_reason := Some "missing_row";
                      None
                  | Some next -> loop (Some next)))
        in
        loop cursor
  in
  match db_result with
  | Some path -> ok (Some path)
  | None ->
      (match !fallback_reason with
       | Some reason -> record_fallback "find_latest_thread_path" reason
       | None -> ());
      let rec loop cursor =
        match
          get_threads config page_size cursor sort_key allowed_sources
            model_providers filter_cwd default_provider
        with
        | Error e -> Error e
        | Ok page -> (
            match select_resume_path page filter_cwd default_provider with
            | Some path -> ok (Some path)
            | None -> (
                match str_field page "next_cursor" with
                | None -> ok None
                | Some next -> loop (Some next)))
      in
      loop cursor

(* recorder.rs new_with_writer_lock = new_inner(Some(lock)) *)
let new_with_writer_lock ~new_inner config params writer_lock =
  new_inner config params (Some writer_lock)

(* recorder.rs has_flushed_creation_meta *)
let has_flushed_creation_meta recorder =
  match opt_field recorder "writer_task" with
  | Some task -> (
      match opt_field task "creation_meta_flushed" with
      | Some (J.Bool flushed) -> flushed
      | Some cell -> bool_field_or cell "value" false
      | None -> false)
  | None -> false

(* recorder.rs unpersisted_session_meta *)
let unpersisted_session_meta ~send_read_command recorder =
  let flushed_cell =
    match opt_field recorder "writer_task" with
    | Some task -> opt_field task "creation_meta_flushed"
    | None -> None
  in
  if flushed_cell = None || has_flushed_creation_meta recorder then
    ok None
  else send_read_command recorder

(* recorder.rs record_canonical_items *)
let record_canonical_items ~send_add_items ~terminal_failure recorder
    items =
  if items = [] then ok ()
  else
    match send_add_items recorder items with
    | Ok () -> ok ()
    | Error e -> (
        match terminal_failure recorder with
        | Some failure -> Error failure
        | None ->
            Error (Printf.sprintf "failed to queue rollout items: %s" e))

(* recorder.rs load_rollout_items / hydrate_recorded_images *)
let hydrate_recorded_images ~rollout_image_references
    ~canonical_rollout_path ~rollout_image_owner ~restore_fields
    ~replace_in_rollout path items =
  let images = rollout_image_references items in
  if images = [] then ok items
  else
    match canonical_rollout_path path with
    | Error e -> Error e
    | Ok canonical -> (
        match rollout_image_owner canonical with
        | Error e -> Error e
        | Ok owner -> (
            match restore_fields canonical owner images with
            | Error e -> Error e
            | Ok unavailable -> ok (replace_in_rollout unavailable items)))

let load_rollout_items ~load_stored_items ~hydrate path =
  match load_stored_items path with
  | Error e -> Error e
  | Ok (items, thread_id, errors) -> (
      match hydrate path items with
      | Error e -> Error e
      | Ok items -> ok (items, thread_id, errors))

(* recorder.rs get_rollout_history *)
let get_rollout_history ~load_rollout_items path =
  match load_rollout_items path with
  | Error e -> Error e
  | Ok (items, thread_id, _parse_errors) -> (
      match thread_id with
      | None ->
          Error "failed to parse thread ID from rollout file"
      | Some conversation_id ->
          if items = [] then
            ok (vobj [ ("type", vs "new") ])
          else
            ok
              (vobj
                 [ ("type", vs "resumed");
                   ("history_revision", vnull);
                   ("conversation_id", vs conversation_id);
                   ("history", vl items);
                   ("rollout_path", vs (Fs.plain_rollout_path path)) ]))

(* recorder.rs rollout_image_home (spawn_blocking wrapper) *)
let rollout_image_home ~rollout_image_home_blocking codex_home
    rollout_path =
  rollout_image_home_blocking codex_home rollout_path

(* recorder.rs collect_session_git_info *)
let collect_session_git_info ~get_git_repo_root ~collect_git_info cwd =
  match get_git_repo_root cwd with
  | None -> None
  | Some _ -> (
      match collect_git_info cwd with
      | None -> None
      | Some info ->
          Some
            (vobj
               [ ("commit_hash", vstr_opt (str_field info "commit_hash"));
                 ("branch", vstr_opt (str_field info "branch"));
                 ( "repository_url",
                   vstr_opt (str_field info "repository_url") ) ]))

(* recorder.rs thread_item_from_state_metadata: source parsed as
   JSON, falling back to a JSON string value, then Unknown;
   timestamps RFC3339 secs/millis/millis (carried as epoch ms
   fields created_at_ms etc. plus formatted strings supplied by
   the row when present). *)
let thread_item_from_state_metadata item parent_thread_id =
  let source =
    match str_field item "source" with
    | Some raw -> (
        try J.of_string raw with _ -> vs raw)
    | None -> vs "unknown"
  in
  let opt key = vstr_opt (str_field item key) in
  vobj
    [ ("originator", opt "originator");
      ("path", opt "rollout_path");
      ("thread_id", opt "id");
      ("first_user_message", opt "first_user_message");
      ("preview", opt "preview");
      ( "section",
        match field item "section" with Some s -> s | None -> vnull );
      ("project_id", opt "project_id");
      ( "daybreak_enabled",
        match field item "daybreak_enabled" with
        | Some v -> v
        | None -> vnull );
      ("cwd", opt "cwd");
      ("git_branch", opt "git_branch");
      ("git_sha", opt "git_sha");
      ("git_origin_url", opt "git_origin_url");
      ("source", source);
      ("history_mode", opt "history_mode");
      ("attached_to_thread_id", opt "attached_thread_parent_id");
      ("parent_thread_id", vstr_opt parent_thread_id);
      ("agent_nickname", opt "agent_nickname");
      ("agent_role", opt "agent_role");
      ("model_provider", opt "model_provider");
      ("model", opt "model");
      ("reasoning_effort", opt "reasoning_effort");
      ("cli_version", opt "cli_version");
      ("created_at", opt "created_at_rfc3339_secs");
      ("updated_at", opt "updated_at_rfc3339_millis");
      ("recency_at", opt "recency_at_rfc3339_millis") ]
