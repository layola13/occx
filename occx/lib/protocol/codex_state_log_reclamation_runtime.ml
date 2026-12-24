(* Shallow-pin deepening round 26 (2026-12-25), protocol line:
   StateRuntime::init, runtime/logs_maintenance.rs,
   runtime/reclamation.rs, log_db.rs sink and the busy-retry
   queue store, executable over Codex_state_sqlite_runtime.
   Modelled deltas as there: async is its synchronous body,
   periodic workers are explicit tick/visit calls (the startup
   logs sweep still runs inside init, as upstream's immediate
   first tick does), and release is explicit. ococ overlap
   registered only: ococ has no codex state log/reclamation
   surface; nothing reused. *)

module Db = Codex_state_db
module Sqlite = Codex_state_sqlite_runtime
module Telemetry = Codex_state_sqlite_telemetry
module Stores = Codex_state_runtime_record_stores
module Engine = Codex_state_goals_logs_queue_runtime
module Writer_lock = Codex_rollout_writer_lock

let ( let* ) result f =
  match result with Ok value -> f value | Error e -> Error e

let contains = Sqlite.contains

let uuid_counter = ref 0

let generate_uuid_v7 () =
  incr uuid_counter;
  let ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  Printf.sprintf "%08Lx-%04Lx-7%03x-%04x-%012x"
    (Int64.shift_right_logical ms 16)
    (Int64.logand ms 0xffffL)
    (!uuid_counter land 0xfff)
    (0x8000 lor ((Unix.getpid () lxor !uuid_counter) land 0x3fff))
    ((Unix.getpid () lsl 20) lor (!uuid_counter land 0xfffff))

(* ---------- StateRuntime::init ---------- *)

type state_runtime = {
  runtime_config : Sqlite.sqlite_config;
  runtime_provider : string;
  runtime_logs_available : bool;
  runtime_diagnostic_logs_error : string option;
  runtime_updated_mark : int64 ref;
  runtime_recency_mark : int64 ref;
  runtime_maintenance_first_sweep : bool ref;
  runtime_closed : bool ref;
}

let runtime_logs_home runtime =
  Sqlite.config_logs_home runtime.runtime_config

let runtime_home runtime = Sqlite.config_home runtime.runtime_config

let logs_maintenance_tick runtime =
  if !(runtime.runtime_closed) then Ok ()
  else
    let legacy_pool =
      match Sqlite.open_legacy_logs_for_cleanup runtime.runtime_config with
      | Ok pool -> pool
      | Error _ -> None
    in
    let pools =
      (if runtime.runtime_logs_available then
         [ (Sqlite.config_logs_db_path runtime.runtime_config, None) ]
       else [])
      @
      match legacy_pool with
      | Some pool -> [ (pool.Sqlite.pool_path, Some 0) ]
      | None -> []
    in
    let now = Db.now_secs () in
    List.iter
      (fun (path, busy_timeout_ms) ->
        ignore
          (Db.prune_logs_by_age_and_size ?busy_timeout_ms path ~now
             ~budget_bytes:Db.log_database_budget_bytes);
        if !(runtime.runtime_maintenance_first_sweep) then
          ignore
            (Db.exec_sql_raw path
               (Db.pragma_sql_for
                  ~busy_timeout_ms:(Option.value busy_timeout_ms ~default:5000)
                  ~synchronous:"NORMAL"
                ^ "PRAGMA wal_checkpoint(PASSIVE);")))
      pools;
    (match legacy_pool with
     | Some pool -> Sqlite.pool_close pool
     | None -> ());
    runtime.runtime_maintenance_first_sweep := false;
    Ok ()

let init_runtime config provider telemetry =
  let home = Sqlite.config_home config in
  match Sqlite.mkdir_p_mode 0o755 home with
  | Error e -> Error e
  | Ok () -> (
      let open_kind kind =
        Sqlite.open_db_kind config kind (Sqlite.runtime_migrator kind)
          telemetry
      in
      match open_kind Db.Db_state with
      | Error e -> Error e
      | Ok state_pool ->
          Sqlite.pool_close state_pool;
          let has_memories_v2 =
            Sys.file_exists (Sqlite.config_memories_v2_db_path config)
          in
          let logs_result = open_kind Db.Db_logs in
          let logs_available, diagnostic_error, logs_fatal =
            match logs_result with
            | Ok pool ->
                Sqlite.pool_close pool;
                (true, None, None)
            | Error error ->
                if Db.is_sqlite_corruption_error error then
                  (false, None, Some error)
                else
                  ( false,
                    Some
                      (Printf.sprintf "failed to open logs db at %s: %s"
                         (Sqlite.config_logs_db_path config) error),
                    None )
          in
          (match logs_fatal with
           | Some error -> Error error
           | None ->
               let rec open_rest = function
                 | [] -> Ok ()
                 | kind :: rest -> (
                     match open_kind kind with
                     | Ok pool ->
                         Sqlite.pool_close pool;
                         open_rest rest
                     | Error e -> Error e)
               in
               (match
                  open_rest [ Db.Db_goals; Db.Db_memories; Db.Db_queue ]
                with
                | Error e -> Error e
                | Ok () ->
                    let started = Unix.gettimeofday () in
                    let ensure_result =
                      match Db.get_backfill_state ~codex_home:home with
                      | Ok _ -> Ok ()
                      | Error e -> Error e
                    in
                    Sqlite.record_init telemetry Db.Db_state
                      "ensure_backfill_state" started ensure_result;
                    (match ensure_result with
                     | Error e -> Error e
                     | Ok () ->
                         let started = Unix.gettimeofday () in
                         let maxima_result =
                           match
                             Db.query
                               (Sqlite.config_state_db_path config)
                               [ "COALESCE(MAX(updated_at_ms), 0)";
                                 "COALESCE(MAX(recency_at_ms), 0)" ]
                               "FROM threads"
                           with
                           | Ok ([ updated; recency ] :: _) ->
                               Ok
                                 ( Db.cell_int64 updated,
                                   Db.cell_int64 recency )
                           | Ok _ -> Ok (0L, 0L)
                           | Error e -> Error e
                         in
                         Sqlite.record_init telemetry Db.Db_state
                           "post_init_query" started
                           (Result.map ignore maxima_result);
                         (match maxima_result with
                          | Error e -> Error e
                          | Ok (updated, recency) ->
                              let runtime =
                                { runtime_config = config;
                                  runtime_provider = provider;
                                  runtime_logs_available = logs_available;
                                  runtime_diagnostic_logs_error =
                                    diagnostic_error;
                                  runtime_updated_mark = ref updated;
                                  runtime_recency_mark = ref recency;
                                  runtime_maintenance_first_sweep = ref true;
                                  runtime_closed = ref false }
                              in
                              let v2_result =
                                if has_memories_v2 then
                                  match Sqlite.open_memories_v2_db config with
                                  | Ok pool ->
                                      Sqlite.pool_close pool;
                                      Ok ()
                                  | Error e -> Error e
                                else Ok ()
                              in
                              (match v2_result with
                               | Error e -> Error e
                               | Ok () ->
                                   ignore (logs_maintenance_tick runtime);
                                   Ok runtime))))))

let runtime_close runtime = runtime.runtime_closed := true

let runtime_diagnostic_logs_error runtime =
  runtime.runtime_diagnostic_logs_error

let runtime_max_log_id runtime query =
  if not runtime.runtime_logs_available then
    Error
      ("diagnostic database unavailable: "
       ^ Option.value runtime.runtime_diagnostic_logs_error
           ~default:"logs pool was not initialized")
  else Db.max_log_id ~codex_home:(runtime_logs_home runtime) query

let runtime_query_logs runtime query =
  if not runtime.runtime_logs_available then
    Error
      ("diagnostic database unavailable: "
       ^ Option.value runtime.runtime_diagnostic_logs_error
           ~default:"logs pool was not initialized")
  else Db.query_logs ~codex_home:(runtime_logs_home runtime) query

let runtime_insert_logs runtime entries =
  if not runtime.runtime_logs_available then
    Error
      ("diagnostic database unavailable: "
       ^ Option.value runtime.runtime_diagnostic_logs_error
           ~default:"logs pool was not initialized")
  else Db.insert_logs ~codex_home:(runtime_logs_home runtime) entries

let runtime_query_feedback_logs runtime thread_id =
  if not runtime.runtime_logs_available then
    Error "diagnostic database unavailable"
  else
    Db.query_feedback_logs ~codex_home:(runtime_logs_home runtime) thread_id

let runtime_get_backfill_state runtime =
  Db.get_backfill_state ~codex_home:(runtime_home runtime)

let runtime_checkpoint_backfill runtime watermark =
  Db.checkpoint_backfill ~codex_home:(runtime_home runtime)
    ~watermark

type logs_maintenance_worker = {
  maintenance_runtime : state_runtime;
  maintenance_period_ms : int;
}

let start_periodic_logs_maintenance runtime period_ms =
  { maintenance_runtime = runtime; maintenance_period_ms = period_ms }

let logs_maintenance_worker_tick worker =
  logs_maintenance_tick worker.maintenance_runtime

(* ---------- runtime/reclamation.rs ---------- *)

type reclamation_state = {
  mutable state_batch_pages : int;
  mutable state_stalled_passes : int;
}

let reclamation_state_default () =
  { state_batch_pages = Db.reclamation_batch_pages; state_stalled_passes = 0 }

let reclamation_retry_after_ms state result =
  match result with
  | Ok pass
    when pass.Db.reclaim_outcome = Db.Reclamation_interrupted
         && pass.Db.reclaim_pages = 0 ->
      state.state_stalled_passes <- state.state_stalled_passes + 1;
      state.state_batch_pages <- max 1 (state.state_batch_pages / 2);
      let shift = min 7 (state.state_stalled_passes - 1) in
      min (Db.reclamation_idle_interval_secs * 1000)
        (Db.reclamation_contention_interval_ms * (1 lsl shift))
  | _ ->
      state.state_stalled_passes <- 0;
      (match result with
       | Ok pass -> (
           match pass.Db.reclaim_outcome with
           | Db.Reclamation_idle | Db.Reclamation_shutdown ->
               Db.reclamation_idle_interval_secs * 1000
           | Db.Reclamation_active | Db.Reclamation_interrupted ->
               Db.reclamation_active_interval_ms
           | Db.Reclamation_contended -> Db.reclamation_contention_interval_ms)
       | Error _ -> Db.reclamation_idle_interval_secs * 1000)

let reclaim_path config path ?budget_pages ?batch_pages ?deadline ?shutdown
    ?on_commit () =
  let is_nfs_result =
    if path = Sqlite.config_logs_db_path config then
      Sqlite.config_logs_are_on_nfs config
    else Sqlite.config_is_nfs config
  in
  match is_nfs_result with
  | Error e -> Error e
  | Ok true ->
      Ok { Db.reclaim_pages = 0; Db.reclaim_outcome = Db.Reclamation_idle }
  | Ok false ->
      if not (Sys.file_exists path) then
        Ok { Db.reclaim_pages = 0; Db.reclaim_outcome = Db.Reclamation_idle }
      else
        Db.reclaim_db_pass ?budget_pages ?batch_pages ?deadline ?shutdown
          ?on_commit path

type reclamation_worker = {
  worker_config : Sqlite.sqlite_config;
  worker_scheduled :
    (Sqlite.runtime_db_path * float ref * reclamation_state) list;
  worker_owners : (string * Unix.file_descr) list ref;
  worker_shutdown : bool ref;
}

let reclamation_worker_spawn config =
  let now = Unix.gettimeofday () in
  { worker_config = config;
    worker_scheduled =
      List.map
        (fun db -> (db, ref now, reclamation_state_default ()))
        (Sqlite.config_reclamation_db_paths config);
    worker_owners = ref [];
    worker_shutdown = ref false }

let try_ownership home =
  let lock_path = Filename.concat home ".sqlite-maintenance.lock" in
  try
    let fd = Unix.openfile lock_path [ Unix.O_RDWR; Unix.O_CREAT ] 0o644 in
    match Writer_lock.try_lock_file lock_path fd Writer_lock.Exclusive with
    | Ok () -> Ok (Some fd)
    | Error _ ->
        Unix.close fd;
        Ok None
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

let unlock_ownership home fd =
  Writer_lock.close_locked_file
    (Filename.concat home ".sqlite-maintenance.lock") fd

let reclamation_worker_visit worker =
  let now = Unix.gettimeofday () in
  List.iter
    (fun (db, due, state) ->
      if not !(worker.worker_shutdown) && !due <= now then begin
        let home = Filename.dirname db.Sqlite.rdb_path in
        let owned =
          if List.mem_assoc home !(worker.worker_owners) then true
          else
            match try_ownership home with
            | Ok (Some fd) ->
                worker.worker_owners := (home, fd) :: !(worker.worker_owners);
                true
            | _ ->
                due :=
                  now +. float_of_int Db.reclamation_idle_interval_secs;
                false
        in
        if owned then begin
          let started = Unix.gettimeofday () in
          let result =
            reclaim_path worker.worker_config db.Sqlite.rdb_path
              ~budget_pages:Db.reclamation_pass_pages
              ~batch_pages:state.state_batch_pages
              ~deadline:
                (started
                 +. (float_of_int Db.reclamation_pass_duration_ms /. 1000.0))
              ~shutdown:worker.worker_shutdown ()
          in
          Telemetry.record_reclamation ~db:db.Sqlite.rdb_label
            (Unix.gettimeofday () -. started)
            (match result with
             | Ok pass -> Ok pass.Db.reclaim_pages
             | Error error ->
                 Error
                   [ Telemetry.Cause_sqlx_database_code
                       (Some
                          (match Sqlite.classify_error_string error with
                           | "busy" -> "5"
                           | "locked" -> "6"
                           | _ -> "0")) ]);
          let delay_ms = reclamation_retry_after_ms state result in
          due := Unix.gettimeofday () +. (float_of_int delay_ms /. 1000.0)
        end
      end)
    worker.worker_scheduled;
  match worker.worker_scheduled with
  | [] -> Db.reclamation_idle_interval_secs
  | scheduled ->
      let next_due =
        List.fold_left
          (fun acc (_, due, _) -> min acc !due)
          infinity scheduled
      in
      max 0 (int_of_float (next_due -. Unix.gettimeofday ()))

(* Upstream tests reset each scheduled due time to now before
   every visit; the worker's own retry delays are unchanged. *)
let reclamation_worker_make_all_due worker =
  let now = Unix.gettimeofday () in
  List.iter (fun (_, due, _) -> due := now) worker.worker_scheduled

let reclamation_worker_close worker =
  worker.worker_shutdown := true;
  List.iter
    (fun (home, fd) -> unlock_ownership home fd)
    !(worker.worker_owners);
  worker.worker_owners := []

(* ---------- log_db.rs sink ---------- *)

type log_sink_config = {
  sink_queue_capacity : int;
  sink_batch_size : int;
  sink_flush_interval_ms : int;
}

let log_sink_config_default =
  { sink_queue_capacity = 2048; sink_batch_size = 512;
    sink_flush_interval_ms = 10000 }

let log_sink_config_normalized config =
  { sink_queue_capacity = max 1 config.sink_queue_capacity;
    sink_batch_size = max 1 config.sink_batch_size;
    sink_flush_interval_ms =
      (if config.sink_flush_interval_ms = 0 then 10000
       else config.sink_flush_interval_ms) }

type log_command =
  | Command_entry of Db.log_entry
  | Command_flush of bool ref

type log_layer = {
  layer_runtime : state_runtime;
  layer_config : log_sink_config;
  layer_queue : log_command Queue.t;
  layer_buffer : Db.log_entry list ref;
  layer_reporter : (string -> unit) ref;
  layer_has_failure : bool ref;
  layer_process_uuid : string;
  layer_dropped : string list ref;
  layer_started : bool ref;
  layer_last_flush : float ref;
  layer_inserter_running : bool ref;
  layer_pending_flush : bool ref;
}

let log_layer_raw runtime config =
  let config = log_sink_config_normalized config in
  { layer_runtime = runtime;
    layer_config = config;
    layer_queue = Queue.create ();
    layer_buffer = ref [];
    layer_reporter = ref (fun _ -> ());
    layer_has_failure = ref false;
    layer_process_uuid = generate_uuid_v7 ();
    layer_dropped = ref [];
    layer_started = ref false;
    layer_last_flush = ref (Unix.gettimeofday ());
    layer_inserter_running = ref false;
    layer_pending_flush = ref false }

let log_layer_with_reporter layer reporter =
  layer.layer_reporter := reporter;
  layer

let rfc3339_millis_now () =
  let now = Unix.gettimeofday () in
  let tm = Unix.gmtime now in
  let millis = int_of_float ((now -. floor now) *. 1000.0) in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ" (tm.Unix.tm_year + 1900)
    (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
    tm.Unix.tm_sec millis

let flush_buffer layer =
  let entries = !(layer.layer_buffer) in
  if entries <> [] then begin
    layer.layer_buffer := [];
    layer.layer_inserter_running := true;
    let started = Unix.gettimeofday () in
    let result = runtime_insert_logs layer.layer_runtime entries in
    let duration = Unix.gettimeofday () -. started in
    let entry_bytes = List.map Db.log_entry_estimated_bytes entries in
    layer.layer_inserter_running := false;
    layer.layer_last_flush := Unix.gettimeofday ();
    (match result with
     | Ok () -> Telemetry.record_log_write None duration entry_bytes (Ok ())
     | Error error ->
         let bounded =
           match Sqlite.classify_error_string error with
           | "constraint" -> "constraint"
           | "pool_timeout" -> "pool timed out"
           | _ -> error
         in
         Telemetry.record_log_write None duration entry_bytes
           (Error
              (if bounded = "pool timed out" then
                 [ Telemetry.Cause_sqlx_pool_timed_out ]
               else
                 [ Telemetry.Cause_sqlx_database_code
                     (Some
                        (match bounded with
                         | "constraint" -> "19"
                         | _ -> "0")) ]));
         if not !(layer.layer_has_failure) then
           !(layer.layer_reporter)
             (Printf.sprintf
                "%s ERROR failed to flush logs to SQLite error=\"%s\" \
                 entries=%d\n"
                (rfc3339_millis_now ()) bounded
                (List.length entries));
         layer.layer_has_failure := true)
  end

let process_queue layer =
  while not (Queue.is_empty layer.layer_queue) do
    match Queue.pop layer.layer_queue with
    | Command_entry entry ->
        layer.layer_buffer := !(layer.layer_buffer) @ [ entry ];
        if List.length !(layer.layer_buffer) >= layer.layer_config.sink_batch_size
        then flush_buffer layer
    | Command_flush replied ->
        flush_buffer layer;
        replied := true
  done

let log_layer_start layer =
  layer.layer_started := true;
  process_queue layer;
  layer

let log_layer_new runtime config = log_layer_start (log_layer_raw runtime config)

let try_send_entry layer entry =
  if Queue.length layer.layer_queue >= layer.layer_config.sink_queue_capacity
  then begin
    layer.layer_dropped := "full" :: !(layer.layer_dropped);
    Telemetry.record_log_queue_drop ~reason:"full" None;
    false
  end
  else begin
    Queue.push (Command_entry entry) layer.layer_queue;
    if !(layer.layer_started) then process_queue layer;
    true
  end

let log_layer_flush layer =
  if !(layer.layer_started) then begin
    flush_buffer layer;
    true
  end
  else if Queue.length layer.layer_queue >= layer.layer_config.sink_queue_capacity
  then begin
    (* flush() waits for queue capacity before enqueueing its
       command; recv_command releases it once a slot frees. *)
    layer.layer_pending_flush := true;
    false
  end
  else begin
    let replied = ref false in
    Queue.push (Command_flush replied) layer.layer_queue;
    !replied
  end

let log_layer_tick layer =
  if !(layer.layer_started) then begin
    process_queue layer;
    let elapsed_ms =
      (Unix.gettimeofday () -. !(layer.layer_last_flush)) *. 1000.0
    in
    if elapsed_ms >= float_of_int layer.layer_config.sink_flush_interval_ms
    then flush_buffer layer
  end

let recv_command layer =
  if Queue.is_empty layer.layer_queue then None
  else begin
    let command = Queue.pop layer.layer_queue in
    if
      !(layer.layer_pending_flush)
      && Queue.length layer.layer_queue
         < layer.layer_config.sink_queue_capacity
    then begin
      layer.layer_pending_flush := false;
      Queue.push (Command_flush (ref false)) layer.layer_queue
    end;
    Some command
  end

let command_is_flush = function Command_flush _ -> true | _ -> false

let complete_flush = function
  | Command_flush replied -> replied := true
  | Command_entry _ -> ()

let log_layer_has_write_failure layer = !(layer.layer_has_failure)

type log_event = {
  event_level : string;
  event_target : string;
  event_message : string;
  event_fields : (string * string) list;
  event_thread_id : string option;
  event_spans : (string * (string * string) list * string option) list;
  event_module : string;
  event_file : string;
  event_line : int;
}

let log_event_default =
  { event_level = "INFO"; event_target = ""; event_message = "";
    event_fields = []; event_thread_id = None; event_spans = [];
    event_module = ""; event_file = ""; event_line = 0 }

let level_rank = function
  | "OFF" -> 0
  | "ERROR" -> 1
  | "WARN" -> 2
  | "INFO" -> 3
  | "DEBUG" -> 4
  | "TRACE" -> 5
  | _ -> 3

let sink_should_write level target message =
  let rank = level_rank level in
  ignore rank;
  (* on_event guard: first target segment in SQLX_LOG_TARGETS,
     bare "sqlx" included (round 29) *)
  if
    target = "sqlx" || Sqlite.starts_with "sqlx::" target
    || target = "sqlx_core" || Sqlite.starts_with "sqlx_core::" target
    || target = "sqlx_sqlite"
    || Sqlite.starts_with "sqlx_sqlite::" target
  then false
  else if
    (target = "tokio" || Sqlite.starts_with "tokio::" target
     || target = "runtime" || Sqlite.starts_with "runtime::" target)
    && level = "TRACE"
  then false
  (* on_event exact-target guard; the default filter table in
     Db.log_db_should_write carries the OFF prefixes, and only
     codex_otel.log_only / .trace_safe are OFF there (round 29:
     a codex_otel prefix arm dropped every codex_otel target) *)
  else if
    target = "log" || target = "opentelemetry-otlp"
    || target = "opentelemetry-http"
  then false
  else if
    target = "opentelemetry_sdk" && (level = "TRACE" || level = "DEBUG")
  then false
  else if
    target = "h2::proto::ping_pong"
    && Sqlite.starts_with "recv PING ack that we never sent: " message
  then false
  else Db.log_db_should_write ~target ~level

let format_field_value value =
  if String.length value > 0 && value.[0] = '"' then value else value

let feedback_body event =
  let span_prefix =
    match List.rev event.event_spans with
    | [] -> ""
    | (name, fields, _) :: _ ->
        let fields_text =
          String.concat " "
            (List.map
               (fun (key, value) -> key ^ "=" ^ format_field_value value)
               fields)
        in
        if fields_text = "" then name ^ ": "
        else name ^ "{" ^ fields_text ^ "}: "
  in
  let fields_text =
    String.concat " "
      (List.map
         (fun (key, value) ->
           if value = "true" then key else key ^ "=" ^ value)
         event.event_fields)
  in
  let body =
    if event.event_message = "" then fields_text
    else if fields_text = "" then event.event_message
    else event.event_message ^ " " ^ fields_text
  in
  if span_prefix = "" && body = "" then None else Some (span_prefix ^ body)

let log_layer_on_event layer event =
  if sink_should_write event.event_level event.event_target event.event_message
  then
    let thread_id =
      match event.event_thread_id with
      | Some _ as value -> value
      | None ->
          List.fold_left
            (fun acc (_, _, span_thread) ->
              match span_thread with Some _ -> span_thread | None -> acc)
            None event.event_spans
    in
    let entry : Db.log_entry =
      { Db.log_ts = Db.now_secs ();
        Db.log_ts_nanos = 0L;
        Db.log_level = event.event_level;
        Db.log_target = event.event_target;
        Db.log_message = Some event.event_message;
        Db.log_feedback_log_body = feedback_body event;
        Db.log_thread_id = thread_id;
        Db.log_process_uuid = Some layer.layer_process_uuid;
        Db.log_module_path = Some event.event_module;
        Db.log_file = Some event.event_file;
        Db.log_line = Some (Int64.of_int event.event_line) }
    in
    ignore (try_send_entry layer entry)

(* ---------- queue store with busy retry (sqlite/retry_tests) ---------- *)

type queue_store = {
  store_db_path : string;
  store_busy_timeout_ms : int;
  store_after_failed_attempt : (unit -> unit) ref;
}

let queue_store_new db_path busy_timeout_ms =
  { store_db_path = db_path;
    store_busy_timeout_ms = busy_timeout_ms;
    store_after_failed_attempt = ref (fun () -> ()) }

let queue_store_observer db_path = queue_store_new db_path 5000

let queue_run_plan store plan =
  let rec attempt delays =
    let sql =
      Db.pragma_sql_for ~busy_timeout_ms:store.store_busy_timeout_ms
        ~synchronous:"NORMAL"
      ^ ".mode quote\n" ^ Stores.render_plan plan
    in
    match Db.exec_sql_raw store.store_db_path sql with
    | Ok output -> Ok (Engine.parse_quote_rows output)
    | Error error when Db.sqlite_error_is_busy error -> (
        !(store.store_after_failed_attempt) ();
        match delays with
        | [] -> Error error
        | delay :: rest ->
            Unix.sleepf (float_of_int delay /. 1000.0);
            attempt rest)
    | Error error -> Error error
  in
  attempt [ 100; 200 ]

let queue_enqueue store ~thread_id ~payload_json =
  let id = generate_uuid_v7 () in
  let now_ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  match
    queue_run_plan store
      (Stores.enqueue_plan ~id ~thread_id ~payload_json ~now_ms)
  with
  | Ok ([ Some returned_id; _; _ ] :: _) -> Ok returned_id
  | Ok _ -> Error "queue is full"
  | Error e -> Error e

let queue_update store ~thread_id ~item_id ~payload_json =
  let now_ms = Int64.of_float (Unix.gettimeofday () *. 1000.0) in
  queue_run_plan store
    (Stores.queued_update_plan thread_id item_id payload_json now_ms)

let queue_delete store ~thread_id ~item_id =
  let plan = Stores.queued_delete_plan thread_id item_id in
  let sql =
    Db.pragma_sql_for ~busy_timeout_ms:store.store_busy_timeout_ms
      ~synchronous:"NORMAL"
    ^ Stores.render_plan plan ^ "SELECT changes();\n"
  in
  let rec attempt delays =
    match Db.exec_sql_raw store.store_db_path sql with
    | Ok output -> Ok (String.trim output <> "0" && String.trim output <> "")
    | Error error when Db.sqlite_error_is_busy error -> (
        !(store.store_after_failed_attempt) ();
        match delays with
        | [] -> Error error
        | delay :: rest ->
            Unix.sleepf (float_of_int delay /. 1000.0);
            attempt rest)
    | Error error -> Error error
  in
  attempt [ 100; 200 ]

let queue_list_page store ~thread_id ~offset ~limit =
  queue_run_plan store (Stores.queued_list_page_plan thread_id offset limit)

let queue_changes_since store ~revision ~thread_ids =
  match Stores.changes_since_plan revision thread_ids with
  | None -> Ok []
  | Some plan -> queue_run_plan store plan
