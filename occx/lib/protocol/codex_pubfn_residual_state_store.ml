(* Completeness round (2026-12-24): Unmapped_name pub fns of
   state audit/delivered_prompt/log_db/migrations/model/nfs/
   paths/sqlite, semantic 1:1 over row tables and path records.
   Pool opening is modelled as the connect-options record the
   upstream builders produce. *)

open Codex_pubfn_residual_values
module J = Codex_json

(* audit.rs read_thread_state_audit_rows:
   SELECT id, rollout_path, archived, source, model_provider
   FROM threads; archived i64 != 0. *)
let read_thread_state_audit_rows ~open_read_only_pool ~fetch_all sqlite =
  match open_read_only_pool sqlite with
  | Error e -> Error e
  | Ok pool -> (
      match
        fetch_all pool
          "SELECT id, rollout_path, archived, source, model_provider\n\
           FROM threads"
      with
      | Error e -> Error e
      | Ok rows ->
          ok
            (List.map
               (fun row ->
                 vobj
                   [ ("id", vstr_opt (str_field row "id"));
                     ( "rollout_path",
                       vstr_opt (str_field row "rollout_path") );
                     ( "archived",
                       vb (int_field_or row "archived" 0 <> 0) );
                     ("source", vstr_opt (str_field row "source"));
                     ( "model_provider",
                       vstr_opt (str_field row "model_provider") ) ])
               rows))

(* delivered_prompt.rs automation_instructions *)
let automation_instructions ~cron_instructions ~heartbeat_instructions
    kind namespace name output =
  if str_field_or output "type" "" <> "text" then None
  else
    let text = str_field_or output "text" "" in
    let is_automation =
      match kind with
      | Some "automation" -> true
      | Some ("delegation" | "tool_result") -> false
      | _ ->
          (namespace = Some "agent" && name = "automation_run")
          || (namespace = Some "codex_app"
              && name = "automation_update")
    in
    if not is_automation then None
    else
      let instructions =
        match cron_instructions text with
        | Some _ as v -> v
        | None -> heartbeat_instructions text
      in
      match instructions with
      | Some text when trim text <> "" -> Some text
      | _ -> None

(* log_db.rs default_filter: Targets default TRACE + overrides
   (SQLX_LOG_TARGETS = sqlx/sqlx_core/sqlx_sqlite, each "{t}::"). *)
let default_filter () =
  let target name level = (name, level) in
  ( "trace",
    [ target "h2" "warn";
      target "hyper_util" "warn";
      target "log" "off";
      target "sqlx::" "off";
      target "sqlx_core::" "off";
      target "sqlx_sqlite::" "off";
      target "codex_rmcp_client" "info";
      target "opentelemetry-otlp" "off";
      target "opentelemetry-http" "off";
      target "tonic::transport" "warn";
      target "tower::buffer" "warn";
      target "codex_otel.log_only" "off";
      target "codex_otel.trace_safe" "off";
      target "rmcp" "info";
      target "tokio::" "info";
      target "runtime::" "info";
      target "tokio_graceful::guard" "debug";
      target "tokio_graceful::trigger" "debug";
      target "codex_api::responses_websocket_timing" "off";
      target "codex_core::post_sampling_token_estimate" "off";
      target "codex_http_client::transport" "debug";
      target "codex_api::sse" "debug";
      target "codex_tui::streaming::controller" "debug";
      target "codex_tui::streaming::table_holdback" "debug" ] )

(* log_db.rs LogDbLayer::start_with_config / set_failure_reporter *)
let start_with_config ~normalized_config ~spawn_inserter
    ~process_uuid state_db failure_reporter config =
  let config = normalized_config config in
  let sender =
    spawn_inserter state_db config failure_reporter
  in
  vobj
    [ ("sender", sender);
      ("has_write_failure", vb false);
      ("failure_reporter", failure_reporter);
      ("process_uuid", vs process_uuid) ]

let set_failure_reporter layer reporter =
  set_field layer "failure_reporter" reporter

(* migrations.rs runtime_*_migrator = runtime_migrator(&X_MIGRATOR) *)
let runtime_state_migrator ~runtime_migrator =
  runtime_migrator "state"

let runtime_logs_migrator ~runtime_migrator = runtime_migrator "logs"

let runtime_goals_migrator ~runtime_migrator =
  runtime_migrator "goals"

let runtime_memories_migrator ~runtime_migrator =
  runtime_migrator "memories"

let runtime_queue_migrator ~runtime_migrator =
  runtime_migrator "queue"

let runtime_rollout_images_migrator ~runtime_migrator =
  runtime_migrator "rollout_images"

let runtime_thread_history_migrator ~runtime_migrator =
  runtime_migrator "thread_history"

(* model/thread_metadata.rs ThreadSection::from_row *)
let from_row (id, name, appearance) =
  match appearance with
  | None ->
      ok
        (vobj
           [ ("id", vs id); ("name", vs name); ("appearance", vnull) ])
  | Some text -> (
      try
        ok
          (vobj
             [ ("id", vs id);
               ("name", vs name);
               ("appearance", J.of_string text) ])
      with J.Parse_error msg -> Error msg)

(* model/thread_metadata.rs prefer_existing_git_info *)
let prefer_existing_git_info metadata existing =
  let paginated m = str_field_or m "history_mode" "" = "paginated" in
  if paginated metadata && paginated existing then
    List.fold_left
      (fun acc key ->
        set_field acc key
          (match field existing key with
           | Some v -> v
           | None -> vnull))
      metadata
      [ "git_sha"; "git_branch"; "git_origin_url" ]
  else
    List.fold_left
      (fun acc key ->
        match opt_field existing key with
        | Some v -> set_field acc key v
        | None -> acc)
      metadata
      [ "git_sha"; "git_branch"; "git_origin_url" ]

(* prefer_existing_explicit_title (GUARDIAN_THREAD_TITLE) *)
let guardian_thread_title = "Guardian review"

let prefer_existing_explicit_title ~metadata_is_guardian_review metadata
    existing =
  let existing_title = trim (str_field_or existing "title" "") in
  let trimmed_opt m key =
    match str_field m key with Some s -> Some (trim s) | None -> None
  in
  if
    existing_title = ""
    || trimmed_opt existing "first_user_message" = Some existing_title
  then metadata
  else
    let title = trim (str_field_or metadata "title" "") in
    if
      title = ""
      || trimmed_opt metadata "first_user_message" = Some title
      || (title = guardian_thread_title
          && metadata_is_guardian_review metadata)
    then
      set_field metadata "title"
        (vs (str_field_or existing "title" ""))
    else metadata

(* model/thread_metadata.rs diff_fields: field order verbatim. *)
let thread_metadata_diff_field_names =
  [ "id";
    "rollout_path";
    "created_at";
    "updated_at";
    "source";
    "creator_user_id";
    "creator_account_id";
    "originator";
    "agent_nickname";
    "agent_role";
    "agent_path";
    "model_provider";
    "model";
    "reasoning_effort";
    "cwd";
    "cli_version";
    "title";
    "name";
    "preview";
    "sandbox_policy";
    "approval_mode";
    "tokens_used";
    "first_user_message";
    "archived_at";
    "section";
    "section_position";
    "section_entered_at";
    "project_id";
    "daybreak_enabled";
    "git_sha";
    "git_branch";
    "git_origin_url" ]

let diff_fields metadata other =
  List.filter
    (fun key -> field metadata key <> field other key)
    thread_metadata_diff_field_names

(* model/thread_metadata.rs datetime conversions.  Datetimes are
   epoch millis in this layer. *)
let datetime_to_epoch_millis dt_ms = dt_ms
let datetime_to_epoch_seconds dt_ms = dt_ms / 1000

let epoch_millis_to_datetime value =
  (* Values older than 2020 as millis are legacy seconds. *)
  let min_epoch_millis = 1_577_836_800_000 in
  let millis =
    if value < min_epoch_millis then value * 1000 else value
  in
  if millis < -62_167_219_200_000 || millis > 253_402_300_799_999 then
    Error
      (Printf.sprintf "invalid unix timestamp millis: %d" value)
  else ok millis

let epoch_seconds_to_datetime value =
  if value < -62_167_219_200 || value > 253_402_300_799 then
    Error
      (Printf.sprintf "invalid unix timestamp seconds: %d" value)
  else ok (value * 1000)

let canonicalize_datetime dt_ms =
  match epoch_millis_to_datetime (datetime_to_epoch_millis dt_ms) with
  | Ok v -> v
  | Error _ -> dt_ms

(* anchor_from_item *)
let anchor_from_item item sort_key =
  let ts =
    match sort_key with
    | "created_at" -> int_field item "created_at"
    | "updated_at" -> int_field item "updated_at"
    | "recency_at" -> int_field item "recency_at"
    | "section_position" -> int_field item "section_position"
    | _ -> None
  in
  match ts with
  | None -> None
  | Some ts ->
      Some
        (vobj
           [ ("ts", vi ts); ("id", vstr_opt (str_field item "id")) ])

(* nfs_migration/replacement.rs Replacement paths + checks.
   Replacement record: {source, backup_database, backup_directory}. *)
let replacement_path replacement =
  join_path (str_field_or replacement "backup_directory" "")
    "delete.sqlite"

let regular_file_exists ~symlink_metadata path =
  match symlink_metadata path with
  | Error "not_found" -> ok false
  | Error e -> Error e
  | Ok metadata ->
      if bool_field_or metadata "is_file" false then ok true
      else
        Error
          (Printf.sprintf
             "path already exists and is not a regular file: %s" path)

let prepare_backup_directory ~try_exists ~regular_file_exists
    ~remove_file ~create_dir_mode_0700 ~create_marker ~sync_directories
    replacement =
  let backup_directory =
    str_field_or replacement "backup_directory" ""
  in
  let backup_database = str_field_or replacement "backup_database" "" in
  let step =
    if try_exists backup_directory then
      match regular_file_exists backup_database with
      | Error e -> Error e
      | Ok true -> Error "WAL backup already exists"
      | Ok false -> (
          match regular_file_exists (replacement_path replacement) with
          | Error e -> Error e
          | Ok true -> remove_file (replacement_path replacement)
          | Ok false -> ok ())
    else
      match create_dir_mode_0700 backup_directory with
      | Error e -> Error e
      | Ok () ->
          create_marker (join_path backup_directory "migration-v1")
  in
  match step with
  | Error e -> Error e
  | Ok () -> sync_directories replacement

let move_original_to_backup ~regular_file_exists ~rename
    ~sync_directories ~move_sidecars_to_backup replacement =
  match
    regular_file_exists (str_field_or replacement "backup_database" "")
  with
  | Error e -> Error e
  | Ok true -> Error "WAL backup already exists"
  | Ok false -> (
      match
        rename
          (str_field_or replacement "source" "")
          (str_field_or replacement "backup_database" "")
      with
      | Error e -> Error e
      | Ok () -> (
          match sync_directories replacement with
          | Error e -> Error e
          | Ok () -> move_sidecars_to_backup replacement))

(* nfs_migration.rs needs_permission_confirmation *)
let needs_permission_confirmation ~replacement_of ~regular_file_exists
    ~mode_of source =
  match replacement_of source with
  | Error e -> Error e
  | Ok replacement ->
      let paths =
        [ source;
          str_field_or replacement "backup_database" "";
          replacement_path replacement ]
      in
      let rec go = function
        | [] -> ok false
        | path :: rest -> (
            match regular_file_exists path with
            | Error e -> Error e
            | Ok false -> go rest
            | Ok true -> (
                match mode_of path with
                | Error e -> Error e
                | Ok mode ->
                    if mode land 0o777 <> 0o600 then ok true
                    else go rest))
      in
      go paths

(* nfs_migration.rs migrate_with_access_check: resume first;
   sidecar-without-database guard; missing -> Missing; journal
   mode delete -> AlreadyDelete (unfinished backup guard), wal
   required; exclusive lock, stage copy, convert+validate,
   prepare backup, persist replacement, move original, install
   -> Migrated{backup_directory}.  Live SQLite/fs steps are
   callbacks; every guard/error string is upstream's. *)
let migrate_with_access_check ~replacement_of ~resume
    ~regular_file_exists ~journal_mode ~convert_and_install source
    staging_dir check_access =
  match replacement_of source with
  | Error e -> Error e
  | Ok replacement -> (
      match resume replacement check_access with
      | Error e -> Error e
      | Ok true ->
          ok
            (vobj
               [ ("outcome", vs "migrated");
                 ( "backup_directory",
                   vs (str_field_or replacement "backup_directory" "") )
               ])
      | Ok false -> (
          match regular_file_exists source with
          | Error e -> Error e
          | Ok exists ->
              let sidecar_guard =
                List.fold_left
                  (fun acc suffix ->
                    match acc with
                    | Error _ -> acc
                    | Ok () -> (
                        match regular_file_exists (source ^ suffix) with
                        | Error e -> Error e
                        | Ok sidecar_exists ->
                            if exists || not sidecar_exists then ok ()
                            else
                              Error
                                "database is missing but a SQLite \
                                 sidecar exists"))
                  (ok ())
                  [ "-wal"; "-shm"; "-journal" ]
              in
              (match sidecar_guard with
               | Error e -> Error e
               | Ok () ->
                   if not exists then
                     ok (vobj [ ("outcome", vs "missing") ])
                   else
                     (match journal_mode source with
                      | Error _ ->
                          Error
                            "cannot open source database exclusively; \
                             close its SQLite clients on all hosts"
                      | Ok "delete" -> (
                          match
                            regular_file_exists
                              (replacement_path replacement)
                          with
                          | Error e -> Error e
                          | Ok true -> Error "unfinished backup exists"
                          | Ok false ->
                              ok
                                (vobj
                                   [ ("outcome", vs "already_delete") ]))
                      | Ok mode when mode <> "wal" ->
                          Error
                            (Printf.sprintf
                               "source database must be in WAL mode \
                                (found %s)"
                               mode)
                      | Ok _ -> (
                          match
                            convert_and_install replacement source
                              staging_dir check_access
                          with
                          | Error e -> Error e
                          | Ok () ->
                              ok
                                (vobj
                                   [ ("outcome", vs "migrated");
                                     ( "backup_directory",
                                       vs
                                         (str_field_or replacement
                                            "backup_directory" "") ) ]))))))

(* paths.rs file_modified_time_utc *)
let file_modified_time_utc ~metadata_of path =
  match metadata_of path with
  | Some metadata -> int_field metadata "modified_ms"
  | None -> None

(* sqlite.rs open_*_db = open_runtime_db(SPEC, migrator, telemetry);
   specs carry label+filename (memories_v2 filename verbatim). *)
let runtime_db_spec label filename =
  vobj [ ("label", vs label); ("filename", vs filename) ]

let open_memories_v2_db ~open_runtime_db ~runtime_memories_migrator
    sqlite =
  open_runtime_db sqlite
    (runtime_db_spec "memories_v2" "memories_v2_1.sqlite")
    (runtime_memories_migrator ()) None

let open_state_db ~open_runtime_db sqlite migrator telemetry_override =
  open_runtime_db sqlite (runtime_db_spec "state" "state_5.sqlite")
    migrator telemetry_override

let open_logs_db ~open_runtime_db sqlite migrator telemetry_override =
  open_runtime_db sqlite (runtime_db_spec "logs" "logs_2.sqlite")
    migrator telemetry_override

let open_goals_db ~open_runtime_db sqlite migrator telemetry_override =
  open_runtime_db sqlite (runtime_db_spec "goals" "goals_1.sqlite")
    migrator telemetry_override

let open_memories_db ~open_runtime_db sqlite migrator telemetry_override =
  open_runtime_db sqlite
    (runtime_db_spec "memories" "memories_1.sqlite")
    migrator telemetry_override

let open_queue_db ~open_runtime_db sqlite migrator telemetry_override =
  open_runtime_db sqlite (runtime_db_spec "queue" "queue_1.sqlite")
    migrator telemetry_override

(* sqlite.rs open_in_memory_pool options *)
let open_in_memory_pool ~connect_with =
  connect_with
    (vobj
       [ ("max_connections", vi 1);
         ("max_lifetime", vnull);
         ("idle_timeout", vnull);
         ("test_before_acquire", vb false);
         ("in_memory", vb true);
         ("pragma_temp_store", vs "MEMORY");
         ("log_statements", vs "off") ])

(* sqlite.rs open_read_write_pool = with_spec(None, None) *)
let open_read_write_pool ~open_read_write_pool_with_spec sqlite path =
  open_read_write_pool_with_spec sqlite path None None

(* sqlite.rs open_read_only_pool options *)
let open_read_only_pool ~prepare_logs_directory ~connect_with sqlite
    path busy_timeout_ms =
  match prepare_logs_directory sqlite path with
  | Error e -> Error e
  | Ok () ->
      connect_with
        (vobj
           [ ("filename", vs path);
             ("create_if_missing", vb false);
             ("read_only", vb true);
             ("log_statements", vs "off");
             ("busy_timeout_ms", vint_opt busy_timeout_ms);
             ("max_connections", vi 1) ])

(* sqlite.rs open_legacy_logs_for_cleanup *)
let open_legacy_logs_for_cleanup ~legacy_logs_db_path ~try_exists
    ~enforce_delete_on_nfs ~is_nfs ~connect_with sqlite =
  match legacy_logs_db_path sqlite with
  | None -> ok None
  | Some path ->
      if not (try_exists path) then ok None
      else if enforce_delete_on_nfs sqlite && is_nfs sqlite then
        ok None
      else
        (match
           connect_with
             (vobj
                [ ("filename", vs path);
                  ("create_if_missing", vb false);
                  ("busy_timeout_ms", vi 0);
                  ("log_statements", vs "off");
                  ("max_connections", vi 1) ])
         with
         | Error e -> Error e
         | Ok pool -> ok (Some pool))

(* sqlite/nfs.rs prepare_database: absolute path, parent home,
   lock with busy deadline, state path expands to same-home
   runtime DBs, migrate each with access check, error context
   with the logs-dir special case. *)
let prepare_database ~absolute_path ~lock_home ~state_db_path
    ~runtime_db_paths ~migrate ~local_logs_dir ~logs_db_path sqlite
    path =
  let path = absolute_path path in
  let home = dirname path in
  if home = "" then Error "database path has no parent directory"
  else
    match lock_home home with
    | Error e -> Error e
    | Ok migration ->
        let paths =
          if path = state_db_path sqlite then
            List.filter
              (fun p -> dirname p = home)
              (runtime_db_paths sqlite)
          else [ path ]
        in
        let rec go = function
          | [] -> ok migration
          | p :: rest -> (
              match migrate migration p with
              | Ok _ -> go rest
              | Error e ->
                  let action =
                    if
                      local_logs_dir sqlite <> None
                      && p = logs_db_path sqlite
                    then
                      "migrate the configured log directory \
                       separately. codex migrate-nfs-db skips \
                       log_dir overrides"
                    else "rerun codex migrate-nfs-db"
                  in
                  Error
                    (Printf.sprintf
                       "required NFS database migration failed for \
                        %s: %s. Stop Codex instances on all hosts \
                        and %s"
                       p e action))
        in
        go paths

(* sqlite/private.rs PrivateDbPath::open_pool *)
let open_pool ~database_is_on_nfs ~file_len ~needs_migration
    ~open_read_only_pool ~connect_read_write_pool private_path sqlite
    access =
  let policy_result =
    if access = "export" then ok "require_delete"
    else if database_is_on_nfs sqlite private_path then
      if file_len private_path <> 0 && needs_migration private_path
      then
        Error
          (Printf.sprintf
             "Private SQLite database %s requires DELETE journaling \
              on NFS. Close all clients and convert it to DELETE on \
              a local filesystem."
             private_path)
      else ok "require_delete"
    else ok "initialize_wal"
  in
  match policy_result with
  | Error e -> Error e
  | Ok policy ->
      if access = "read" then
        open_read_only_pool sqlite private_path
      else
        connect_read_write_pool sqlite private_path policy
          "private_images"

(* sqlite/private.rs check_acl (macOS extended ACL): ENOENT = no
   ACL = Ok; NoEntries rejects any entry; DenyOnly rejects any
   non-deny tag.  Entries are tag strings from the caller. *)
let check_acl ~acl_entries path policy =
  match acl_entries path with
  | Error "not_found" -> ok ()
  | Error e -> Error e
  | Ok entries ->
      if policy = "no_entries" && entries <> [] then
        Error
          "automatic migration cannot preserve extended ACLs. \
           Restrict access to the database directory before \
           explicit migration and restore the ACLs before reopening \
           access"
      else if
        List.exists (fun tag -> tag <> "extended_deny") entries
      then
        Error "private SQLite paths must not grant access through an ACL"
      else ok ()

(* sqlite/rollout_images.rs RolloutImageDb::open_read_only /
   start_write / open_for_deletion *)
let open_read_only ~standalone_config ~open_db ~journal_exists home =
  match standalone_config home with
  | Error e -> Error e
  | Ok sqlite -> (
      match open_db home sqlite "read" with
      | Ok _ as reader -> reader
      | Error e ->
          if journal_exists home then
            match open_db home sqlite "write" with
            | Error e -> Error e
            | Ok writer ->
                ignore writer;
                open_db home sqlite "read"
          else Error e)

let start_write ~begin_write_transaction pool owner =
  match begin_write_transaction pool with
  | Error e -> Error e
  | Ok transaction ->
      ok
        (vobj [ ("transaction", transaction); ("owner", owner) ])

let open_for_deletion ~has_thread_images ~open_db
    ~begin_write_transaction ~exercise_journal_write home sqlite
    threads =
  match has_thread_images home threads with
  | Error e -> Error e
  | Ok false -> ok None
  | Ok true -> (
      match open_db home sqlite "write" with
      | Error e -> Error e
      | Ok db -> (
          match begin_write_transaction db with
          | Error e -> Error e
          | Ok transaction -> (
              match exercise_journal_write transaction threads with
              | Error e -> Error e
              | Ok () -> ok (Some db))))
