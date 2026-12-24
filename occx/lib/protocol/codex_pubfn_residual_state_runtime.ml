(* Completeness round (2026-12-24): Unmapped_name pub fns of
   state runtime.rs + runtime/{external_agent_config_imports,
   goals,guardian_feedback,logs,logs_maintenance,memories,
   model_ids,projects,queued_items,recovery,remote_control,
   rollout_migration,test_support}, semantic 1:1 over row tables:
   each SQL statement is the corresponding table transform. *)

open Codex_pubfn_residual_values
module J = Codex_json

(* runtime.rs init_with_telemetry_for_tests / thread_queue /
   diagnostic_logs_error *)
let init_with_telemetry_for_tests ~init_inner sqlite default_provider
    telemetry_override =
  init_inner sqlite default_provider (Some telemetry_override)

let thread_queue runtime =
  match field runtime "thread_queue" with Some q -> q | None -> vnull

let diagnostic_logs_error runtime =
  str_field runtime "diagnostic_logs_error"

(* runtime.rs clear_memory_data_in_sqlite_home: V1 then V2,
   skip missing, clear each existing, report any cleared. *)
let clear_memory_data_in_sqlite_home ~memories_db_path
    ~memories_v2_db_path ~try_exists ~open_pool ~clear_memory_data_in_pool
    sqlite =
  let cleared = ref false in
  let rec go = function
    | [] -> ok !cleared
    | version :: rest ->
        let path =
          if version = "v1" then memories_db_path sqlite
          else memories_v2_db_path sqlite
        in
        (match try_exists path with
         | Error e -> Error e
         | Ok false -> go rest
         | Ok true -> (
             match open_pool sqlite version with
             | Error e -> Error e
             | Ok pool -> (
                 match clear_memory_data_in_pool pool with
                 | Error e -> Error e
                 | Ok () ->
                     cleared := true;
                     go rest)))
  in
  go [ "v1"; "v2" ]

(* runtime.rs ensure_backfill_state_row_in_pool: eager existence
   check, else INSERT id=1 pending ON CONFLICT DO NOTHING. *)
let ensure_backfill_state_row_in_pool rows now_seconds =
  if List.exists (fun r -> int_field r "id" = Some 1) rows then rows
  else
    rows
    @ [ vobj
          [ ("id", vi 1);
            ("status", vs "pending");
            ("last_watermark", vnull);
            ("last_success_at", vnull);
            ("updated_at", vi now_seconds) ] ]

(* runtime.rs sqlite_integrity_check: PRAGMA integrity_check rows
   kept even on interrupt; deadline + INTERRUPT/BUSY code
   (code & 0xff) -> TimedOut(rows), else error. *)
let sqlite_integrity_check ~open_read_only_pool ~integrity_rows sqlite
    path deadline =
  match open_read_only_pool sqlite path deadline with
  | Error e -> Error e
  | Ok pool -> (
      match integrity_rows pool deadline with
      | Ok rows -> ok (vobj [ ("outcome", vs "complete"); ("rows", vl (List.map vs rows)) ])
      | Error (rows, code) ->
          let masked =
            match int_of_string_opt code with
            | Some c -> Some (c land 0xff)
            | None -> None
          in
          if
            deadline <> None
            && (masked = Some 9 (* SQLITE_INTERRUPT *)
                || masked = Some 5 (* SQLITE_BUSY *))
          then
            ok
              (vobj
                 [ ("outcome", vs "timed_out");
                   ("rows", vl (List.map vs rows)) ])
          else Error code)

(* runtime/external_agent_config_imports.rs upsert + history *)
let record_external_agent_config_import_completed rows import_id
    provider_id successes failures now_ms =
  let row =
    vobj
      [ ("import_id", vs import_id);
        ("provider_id", vstr_opt provider_id);
        ("completed_at_ms", vi now_ms);
        ("successes", vs (J.to_string (vl successes)));
        ("failures", vs (J.to_string (vl failures))) ]
  in
  upsert_row rows "import_id" row
    [ "provider_id"; "completed_at_ms"; "successes"; "failures" ]

let external_agent_config_import_history_records rows =
  let sorted =
    List.sort
      (fun a b ->
        let by_time =
          compare
            (int_field_or b "completed_at_ms" 0)
            (int_field_or a "completed_at_ms" 0)
        in
        if by_time <> 0 then by_time
        else
          String.compare (str_field_or a "import_id" "")
            (str_field_or b "import_id" ""))
      rows
  in
  List.map
    (fun row ->
      let parse key =
        match str_field row key with
        | Some text -> (
            try J.of_string text with _ -> vl [])
        | None -> vl []
      in
      vobj
        [ ("import_id", vstr_opt (str_field row "import_id"));
          ("provider_id", vstr_opt (str_field row "provider_id"));
          ( "completed_at_ms",
            vi (int_field_or row "completed_at_ms" 0) );
          ("successes", parse "successes");
          ("failures", parse "failures") ])
    sorted

(* runtime/goals.rs replace_thread_goal_snapshot: upsert goal +
   INSERT deferral ON CONFLICT DO NOTHING, one transaction. *)
let replace_thread_goal_snapshot (goals, deferrals) goal =
  let row =
    vobj
      [ ("thread_id", vstr_opt (str_field goal "thread_id"));
        ("goal_id", vstr_opt (str_field goal "goal_id"));
        ("objective", vstr_opt (str_field goal "objective"));
        ("status", vstr_opt (str_field goal "status"));
        ( "token_budget",
          match field goal "token_budget" with
          | Some v -> v
          | None -> vnull );
        ("tokens_used", vi (int_field_or goal "tokens_used" 0));
        ( "time_used_seconds",
          vi (int_field_or goal "time_used_seconds" 0) );
        ("created_at_ms", vi (int_field_or goal "created_at_ms" 0));
        ("updated_at_ms", vi (int_field_or goal "updated_at_ms" 0)) ]
  in
  let goals =
    upsert_row goals "thread_id" row
      [ "goal_id";
        "objective";
        "status";
        "token_budget";
        "tokens_used";
        "time_used_seconds";
        "created_at_ms";
        "updated_at_ms" ]
  in
  let thread_id = str_field_or goal "thread_id" "" in
  let deferrals =
    if row_exists deferrals "thread_id" thread_id then deferrals
    else deferrals @ [ vobj [ ("thread_id", vs thread_id) ] ]
  in
  (goals, deferrals)

(* runtime/guardian_feedback.rs record/list.  Limits verbatim:
   64 records, 8 per thread, 8MiB total/record bound. *)
let max_guardian_review_records = 64
let max_guardian_review_records_per_thread = 8
let max_guardian_review_bytes = 8 * 1024 * 1024

let record_guardian_review_failure rows record =
  let record_text = str_field_or record "record" "" in
  if String.length record_text >= max_guardian_review_bytes then
    Error "Guardian feedback record exceeds its size limit"
  else
    let rows = rows @ [ record ] in
    let thread_id = str_field_or record "thread_id" "" in
    (* DELETE per-thread beyond newest 8 (ORDER BY id DESC
       LIMIT -1 OFFSET 8). *)
    let thread_rows =
      List.filter (fun r -> eq_str_field r "thread_id" thread_id) rows
      |> sort_by_str_desc "id"
    in
    let evict_thread =
      List.map
        (fun r -> str_field_or r "id" "")
        (drop max_guardian_review_records_per_thread thread_rows)
    in
    let rows =
      List.filter
        (fun r -> not (List.mem (str_field_or r "id" "") evict_thread))
        rows
    in
    (* DELETE global beyond newest 64 or cumulative bytes > 8MiB
       (window over ORDER BY id DESC). *)
    let sorted_desc = sort_by_str_desc "id" rows in
    let _, evict_global =
      List.fold_left
        (fun (n, bytes, evict) row ->
          let n = n + 1 in
          let bytes =
            bytes + String.length (str_field_or row "record" "") + 1
          in
          if n > max_guardian_review_records
             || bytes > max_guardian_review_bytes
          then (n, bytes, str_field_or row "id" "" :: evict)
          else (n, bytes, evict))
        (0, 0, []) sorted_desc
      |> fun (_, _, evict) -> ((), evict)
    in
    ok
      (List.filter
         (fun r -> not (List.mem (str_field_or r "id" "") evict_global))
         rows)

let list_guardian_review_records rows = sort_by_str "id" rows

(* runtime/logs.rs query_feedback_logs_for_threads *)
let query_feedback_logs_for_threads ~diagnostic_logs_pool
    ~query_feedback_logs_from_pool runtime thread_ids =
  match diagnostic_logs_pool runtime with
  | Error e -> Error e
  | Ok pool -> query_feedback_logs_from_pool pool thread_ids

(* runtime/logs_maintenance.rs start_periodic_logs_maintenance:
   interval ticks (missed = Skip), weak runtime upgrade or break,
   closed pools break, legacy pool best-effort, prune each pool
   (10d retention / 64MiB budget), first sweep passive WAL
   checkpoint.  Modelled as one sweep decision + constants. *)
let log_retention_seconds = 10 * 24 * 60 * 60
let log_database_budget_bytes = 64 * 1024 * 1024

let start_periodic_logs_maintenance ~runtime_alive ~pools_closed
    ~open_legacy_logs ~prune ~wal_checkpoint period_ms =
  if not (runtime_alive ()) then "stopped_runtime_gone"
  else if pools_closed () then "stopped_pools_closed"
  else
    let legacy = open_legacy_logs () in
    let pools =
      match legacy with Some pool -> [ "logs"; pool ] | None -> [ "logs" ]
    in
    List.iter
      (fun pool ->
        ignore
          (prune pool log_retention_seconds
             log_database_budget_bytes);
        ignore (wal_checkpoint pool))
      pools;
    ignore period_ms;
    "swept"

(* runtime/memories.rs clear_memory_data_in_pool *)
let clear_memory_data_in_pool (progress, stage1_outputs, jobs) =
  let progress =
    List.map
      (fun row -> set_field row "max_thread_count" (vi 0))
      progress
  in
  let jobs =
    List.filter
      (fun row ->
        let kind = str_field_or row "kind" "" in
        kind <> "memory_stage1"
        && kind <> "memory_consolidate_global")
      jobs
  in
  ignore stage1_outputs;
  (progress, [], jobs)

(* runtime/model_ids.rs delete_session *)
let delete_session rows session =
  fst (delete_rows rows (fun r -> eq_str_field r "session_id" session))

(* runtime/projects.rs thread_has_project / get_project /
   get_project_by_idempotency_key / delete_project *)
let thread_has_project threads projects thread_id staged_project_id =
  match find_row threads "id" thread_id with
  | Some thread -> is_some_field thread "project_id"
  | None -> (
      match staged_project_id with
      | Some id -> row_exists projects "id" id
      | None -> false)

let get_project ~project_from_row projects id =
  match find_row projects "id" id with
  | None -> ok None
  | Some row -> (
      match project_from_row row with
      | Ok project -> ok (Some project)
      | Error e -> Error e)

let get_project_by_idempotency_key ~project_from_row projects
    idempotency_keys idempotency_key =
  match find_row idempotency_keys "key" idempotency_key with
  | None -> ok None
  | Some key_row -> (
      let project_id = str_field_or key_row "project_id" "" in
      match find_row projects "id" project_id with
      | None ->
          Error
            (Printf.sprintf
               "idempotency key refers to deleted project: %s"
               idempotency_key)
      | Some row -> (
          match project_from_row row with
          | Ok project -> ok (Some project)
          | Error e -> Error e))

let delete_project (threads, projects) id =
  if not (row_exists projects "id" id) then
    ((threads, projects), None)
  else
    let ids archived =
      threads
      |> List.filter (fun t ->
             eq_str_field t "project_id" id
             && int_field_or t "archived" 0 = archived)
      |> sort_by_str "id"
      |> List.map (fun t -> str_field_or t "id" "")
    in
    let active = ids 0 and archived_ids = ids 1 in
    let threads, _ =
      update_rows threads
        (fun t -> eq_str_field t "project_id" id)
        (fun t -> set_field t "project_id" vnull)
    in
    let projects, _ =
      delete_rows projects (fun p -> eq_str_field p "id" id)
    in
    ((threads, projects), Some (active, archived_ids))

(* runtime/queued_items.rs change_version / changes_since /
   list_page / delete_thread_queue *)
let change_version ~data_version store = data_version store

let changes_since rows revision thread_ids =
  if thread_ids = [] then []
  else
    rows
    |> List.filter (fun r ->
           int_field_or r "revision" 0 > revision
           && List.mem (str_field_or r "thread_id" "") thread_ids)
    |> sort_by_int "revision"
    |> List.map (fun r ->
           ( str_field_or r "thread_id" "",
             int_field_or r "revision" 0 ))

let list_page rows thread_id offset limit =
  rows
  |> List.filter (fun r -> eq_str_field r "thread_id" thread_id)
  |> sort_by_int "queue_order"
  |> drop offset
  |> take limit

let delete_thread_queue rows thread_id =
  let rows, affected =
    delete_rows rows (fun r -> eq_str_field r "thread_id" thread_id)
  in
  (rows, affected > 0)

(* runtime/recovery.rs collect_runtime_db_backups /
   runtime_db_path_for_corruption_error *)
let collect_runtime_db_backups ~startup ~take_backups =
  let result = startup () in
  (result, take_backups ())

let runtime_db_path_for_corruption_error ~is_sqlite_corruption_error
    error_chain =
  if not (is_sqlite_corruption_error error_chain) then None
  else
    List.find_map
      (fun source ->
        if str_field_or source "type" "" = "runtime_db_init_error" then
          str_field source "path"
        else None)
      error_chain

(* runtime/remote_control.rs enrollment CRUD; client-name key
   is "" for None. *)
let remote_control_client_name_key = function
  | Some name -> name
  | None -> ""

let client_name_from_key key = if key = "" then None else Some key

let enrollment_matches row websocket_url account_id client_name =
  eq_str_field row "websocket_url" websocket_url
  && eq_str_field row "account_id" account_id
  && eq_str_field row "app_server_client_name"
       (remote_control_client_name_key client_name)

let get_remote_control_enrollment rows websocket_url account_id
    client_name =
  match
    List.find_opt
      (fun r -> enrollment_matches r websocket_url account_id client_name)
      rows
  with
  | None -> None
  | Some row ->
      Some
        (set_field row "app_server_client_name"
           (vstr_opt
              (client_name_from_key
                 (str_field_or row "app_server_client_name" ""))))

let upsert_remote_control_enrollment rows enrollment now_seconds =
  let key_row =
    enrollment
    |> fun r ->
    set_field r "app_server_client_name"
      (vs
         (remote_control_client_name_key
            (str_field enrollment "app_server_client_name")))
    |> fun r -> set_field r "updated_at" (vi now_seconds)
  in
  let matches r =
    enrollment_matches r
      (str_field_or enrollment "websocket_url" "")
      (str_field_or enrollment "account_id" "")
      (str_field enrollment "app_server_client_name")
  in
  if List.exists matches rows then
    List.map
      (fun r ->
        if matches r then
          List.fold_left
            (fun acc key ->
              set_field acc key
                (match field key_row key with
                 | Some v -> v
                 | None -> vnull))
            r
            [ "server_id"; "environment_id"; "server_name"; "updated_at" ]
        else r)
      rows
  else rows @ [ key_row ]

let set_remote_control_enabled rows websocket_url account_id client_name
    enabled now_seconds =
  update_rows rows
    (fun r -> enrollment_matches r websocket_url account_id client_name)
    (fun r ->
      r
      |> fun r -> set_field r "remote_control_enabled" (vb enabled)
      |> fun r -> set_field r "updated_at" (vi now_seconds))

let delete_remote_control_enrollment rows websocket_url account_id
    client_name =
  delete_rows rows (fun r ->
      enrollment_matches r websocket_url account_id client_name)

(* runtime/rollout_migration.rs state + skipped rollouts *)
let get_rollout_migration_state rows migration_id =
  find_row rows "migration_id" migration_id

let advance_rollout_migration_state rows migration_id cursor
    now_seconds =
  let created_at, thread_id =
    match cursor with
    | None -> (None, None)
    | Some cursor ->
        ( int_field cursor "thread_created_at",
          str_field cursor "thread_id" )
  in
  let new_row =
    vobj
      [ ("migration_id", vs migration_id);
        ("last_checked_thread_created_at", vint_opt created_at);
        ("last_checked_thread_id", vstr_opt thread_id);
        ("updated_at", vi now_seconds) ]
  in
  match find_row rows "migration_id" migration_id with
  | None -> rows @ [ new_row ]
  | Some existing ->
      let advance =
        match created_at with
        | None -> false
        | Some created -> (
            match int_field existing "last_checked_thread_created_at" with
            | None -> true
            | Some current ->
                created > current
                || (created = current
                    && (match
                          ( thread_id,
                            str_field existing
                              "last_checked_thread_id" )
                        with
                        | Some a, Some b -> a > b
                        | Some _, None -> true
                        | _ -> false)))
      in
      if not advance then rows
      else
        List.map
          (fun r ->
            if eq_str_field r "migration_id" migration_id then new_row
            else r)
          rows

let list_rollout_migration_skipped_rollouts rows migration_id =
  List.filter (fun r -> eq_str_field r "migration_id" migration_id) rows

let record_rollout_migration_skip rows migration_id skipped now_seconds =
  let row =
    vobj
      [ ("migration_id", vs migration_id);
        ("rollout_path", vstr_opt (str_field skipped "rollout_path"));
        ( "rollout_size_bytes",
          vi (int_field_or skipped "rollout_size_bytes" 0) );
        ( "rollout_modified_at_ns",
          vi (int_field_or skipped "rollout_modified_at_ns" 0) );
        ("skip_reason", vstr_opt (str_field skipped "skip_reason"));
        ("skipped_at", vi now_seconds) ]
  in
  let matches r =
    eq_str_field r "migration_id" migration_id
    && eq_str_field r "rollout_path"
         (str_field_or skipped "rollout_path" "")
  in
  if List.exists matches rows then
    List.map (fun r -> if matches r then row else r) rows
  else rows @ [ row ]

let remove_rollout_migration_skip rows migration_id rollout_path =
  fst
    (delete_rows rows (fun r ->
         eq_str_field r "migration_id" migration_id
         && eq_str_field r "rollout_path" rollout_path))

(* runtime/test_support.rs unique_temp_dir / test_thread_metadata *)
let unique_temp_dir ~temp_dir ~nanos ~uuid =
  join_path temp_dir
    (Printf.sprintf "codex-state-runtime-test-%d-%s" nanos uuid)

let test_thread_metadata codex_home thread_id cwd =
  let now_ms = 1_700_000_000_000 in
  vobj
    [ ("creator_user_id", vnull);
      ("attached_thread_parent_id", vnull);
      ("creator_account_id", vnull);
      ("originator", vnull);
      ("id", vs thread_id);
      ( "rollout_path",
        vs (join_path codex_home (Printf.sprintf "rollout-%s.jsonl" thread_id)) );
      ("created_at", vi now_ms);
      ("updated_at", vi now_ms);
      ("recency_at", vi now_ms);
      ("source", vs "cli");
      ("history_mode", vs "legacy");
      ("thread_source", vnull);
      ("agent_nickname", vnull);
      ("agent_role", vnull);
      ("agent_path", vnull);
      ("model_provider", vs "test-provider");
      ("model", vs "gpt-5");
      ("reasoning_effort", vs "medium");
      ("cwd", vs cwd);
      ("cli_version", vs "0.0.0");
      ("title", vs "");
      ("name", vnull);
      ("preview", vs "hello");
      ("sandbox_policy", vs "{\"type\":\"read_only\"}");
      ("approval_mode", vs "on_request");
      ("tokens_used", vi 0);
      ("first_user_message", vs "hello");
      ("archived_at", vnull);
      ("section", vnull);
      ("section_position", vnull);
      ("section_entered_at", vnull);
      ("project_id", vnull);
      ("daybreak_enabled", vnull);
      ("git_sha", vnull);
      ("git_branch", vnull);
      ("git_origin_url", vnull) ]
