(* Completeness round 28 (2026-12-25), protocol line: private
   declaration layer, rollout (43 occurrences incl. two
   cfg(test)/cfg(not(test)) constant pairs) + state (27) crates.
   See Codex_private_variant_derive_cfg_census for the census.
   Durations are seconds/millis as upstream Duration values;
   async channels are synchronous callback bodies, as in prior
   rounds.  ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Db = Codex_state_db
module Filesystem = Codex_rollout_filesystem
module Wrapper = Codex_rollout_state_wrapper_surface

(* ---- rollout/compression.rs ---- *)
let open_rollout_line_reader_retry_delay_ms = 50

(* BlockingLineReader = Lines<BufReader<Box<dyn Read + Send>>> *)
type blocking_line_reader = {
  blocking_next_line : unit -> (string option, string) result;
}

type rollout_line_reader_inner =
  | Rollout_line_reader_plain of blocking_line_reader
  | Rollout_line_reader_blocking of blocking_line_reader option

let rollout_line_reader_inner_take = function
  | Rollout_line_reader_plain lines -> Ok lines
  | Rollout_line_reader_blocking (Some lines) -> Ok lines
  | Rollout_line_reader_blocking None ->
      Error "compressed rollout reader is busy"

let min_rollout_age_secs = 7 * 24 * 60 * 60
let run_marker_stale_after_secs = 6 * 60 * 60
let worker_max_runtime_secs = 5 * 60 * 60

type compression_pass = {
  compression_maintenance : Wrapper.rollout_maintenance_guard;
  compression_writer_locks : string list ref;
}

type compression_outcome =
  | Compression_compressed
  | Compression_skipped_not_cold
  | Compression_skipped_busy
  | Compression_skipped_changed
  | Compression_skipped_already_compressed

let compression_outcome_tag = function
  | Compression_compressed -> "compressed"
  | Compression_skipped_not_cold -> "skipped_not_cold"
  | Compression_skipped_busy -> "skipped_busy"
  | Compression_skipped_changed -> "skipped_changed"
  | Compression_skipped_already_compressed ->
      "skipped_already_compressed"

type compression_measurement = {
  measurement_outcome : compression_outcome;
  measurement_source_bytes : int64 option;
  measurement_compressed_bytes : int64 option;
}

let compression_measurement_new outcome source_bytes compressed_bytes =
  {
    measurement_outcome = outcome;
    measurement_source_bytes = source_bytes;
    measurement_compressed_bytes = compressed_bytes;
  }

type compression_job_result =
  string * float * (compression_measurement, string) result

type file_state = {
  file_state_len : int64;
  file_state_modified : float;
  file_state_permissions : int;
  (* #[cfg(unix)] change_time: (i64, i64) *)
  file_state_change_time : (int64 * int64) option;
}

type cold_file_state =
  | Cold_file_cold of file_state
  | Cold_file_not_cold of file_state option

let file_compressed_bytes_histogram =
  "codex.rollout_compression.file.compressed_bytes"

let file_duration_histogram =
  "codex.rollout_compression.file.duration_ms"

let file_source_bytes_histogram =
  "codex.rollout_compression.file.source_bytes"

let file_compression_ratio_histogram =
  "codex.rollout_compression.file.compression_ratio"

let ratio_basis_points = 10_000

(* compression ratio in basis points, integer arithmetic *)
let compression_ratio_basis_points ~source_bytes ~compressed_bytes =
  if source_bytes <= 0L then None
  else
    Some
      (Int64.div
         (Int64.mul compressed_bytes (Int64.of_int ratio_basis_points))
         source_bytes)

(* ---- rollout/image_envelope.rs: UNAVAILABLE_DATA_URL ---- *)
let unavailable_data_url = Filesystem.unavailable_image_data_url

(* ---- rollout/list.rs: EVENT_MSG_MARKERS + RolloutFileVisitor ---- *)
let event_msg_markers = [ "\"event_msg\""; "\\u" ]

let contains_substring hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let event_msg_marker_present bytes =
  List.exists (contains_substring bytes) event_msg_markers

module type Rollout_file_visitor = sig
  type t

  val visit :
    t ->
    ts:float ->
    id:string ->
    path:string ->
    scanned:int ->
    [ `Continue | `Break ]
end

(* ---- rollout/maintenance.rs: ROLLOUT_MAINTENANCE_LOCK ---- *)
let rollout_maintenance_lock = "rollout-maintenance.lock"

(* ---- rollout/metadata.rs: BackfillRolloutPath +
   FILENAME_TS_FORMAT ---- *)
type backfill_rollout_path = {
  backfill_watermark : string;
  backfill_path : string;
  backfill_archived : bool;
}

let filename_ts_format = "%Y-%m-%dT%H-%M-%S"

(* ---- rollout/persistence_metrics.rs ---- *)
let item_bytes_metric = "codex.rollout.persistence.item_bytes_v2"
let bytes_removed_metric = "codex.rollout.persistence.bytes_removed"
let append_metric = "codex.rollout.persistence.append"
let turn_bytes_metric = "codex.rollout.persistence.turn_bytes_v2"

let measurement_error_metric =
  "codex.rollout.persistence.measurement_error"

let sample_denominator = 100
let sample_rate_label = "0.01"

type rollout_size_totals = {
  totals_items : int64;
  totals_payload_bytes : int64;
}

let rollout_size_totals_empty =
  { totals_items = 0L; totals_payload_bytes = 0L }

type turn_size_totals = {
  turn_pre_filter : rollout_size_totals;
  turn_post_filter : rollout_size_totals;
}

let turn_size_totals_empty =
  {
    turn_pre_filter = rollout_size_totals_empty;
    turn_post_filter = rollout_size_totals_empty;
  }

type turn_outcome = Turn_completed | Turn_aborted

let turn_outcome_as_str = function
  | Turn_completed -> "completed"
  | Turn_aborted -> "aborted"

type completed_turn_measurement = {
  completed_totals : turn_size_totals;
  completed_outcome : turn_outcome;
}

type turn_measurement_update = {
  update_completed : completed_turn_measurement list;
  update_boundary_errors : string list;
}

let turn_measurement_update_empty =
  { update_completed = []; update_boundary_errors = [] }

type counting_writer = { mutable counting_bytes : int64 }

let counting_writer_create () = { counting_bytes = 0L }

let counting_writer_write writer bytes =
  writer.counting_bytes <-
    Int64.add writer.counting_bytes (Int64.of_int (String.length bytes));
  String.length bytes

(* ---- rollout/recorder.rs: RolloutCmd / RolloutWriterTask /
   ThreadListArchiveFilter / ThreadListRepairMode /
   RolloutLineRef ---- *)
type 'item rollout_cmd =
  | Rollout_cmd_add_items of 'item list
  | Rollout_cmd_read_unpersisted_session_meta of
      (J.t option -> unit)
  | Rollout_cmd_persist of ((unit, string) result -> unit)
  | Rollout_cmd_flush of ((unit, string) result -> unit)
  | Rollout_cmd_shutdown of ((unit, string) result -> unit)
  | Rollout_cmd_discard of (unit -> unit)

type rollout_writer_task = {
  mutable writer_task_lock_held : bool;
  mutable writer_task_creation_meta_flushed : bool option;
  mutable writer_task_handle_present : bool;
  mutable writer_task_terminal_failure : string option;
}

let rollout_writer_task_default () =
  {
    writer_task_lock_held = false;
    writer_task_creation_meta_flushed = None;
    writer_task_handle_present = false;
    writer_task_terminal_failure = None;
  }

type thread_list_archive_filter =
  | Thread_list_active
  | Thread_list_archived

type thread_list_repair_mode =
  | Thread_list_scan_and_repair
  | Thread_list_state_db_only

type rollout_line_ref = {
  line_ref_timestamp : string;
  line_ref_ordinal : int64 option;
  line_ref_item : J.t;
}

let rollout_line_ref_to_json line =
  match line.line_ref_item with
  | J.Object fields ->
      J.obj
        ([
           ("timestamp", J.some (J.String line.line_ref_timestamp));
           ("ordinal", J.opt J.int64 line.line_ref_ordinal);
         ]
        @ List.map (fun (k, v) -> (k, J.some v)) fields)
  | other -> other

(* ---- rollout/sqlite_metrics.rs: OtelDbTelemetry ---- *)
type otel_db_telemetry = {
  otel_originator : string;
  otel_counter :
    name:string -> inc:int64 -> tags:(string * string) list -> unit;
  otel_histogram :
    name:string -> value:int64 -> tags:(string * string) list -> unit;
  otel_record_duration :
    name:string -> duration_secs:float -> tags:(string * string) list -> unit;
}

let otel_db_telemetry_with_originator telemetry tags =
  tags @ [ ("originator", telemetry.otel_originator) ]

(* ---- rollout/state_db.rs: STARTUP_BACKFILL_* ----
   cfg(not(test)) / cfg(test) pairs *)
let startup_backfill_poll_interval_secs = 1.0
let startup_backfill_poll_interval_test_secs = 0.010
let startup_backfill_wait_timeout_secs = 30.0
let startup_backfill_wait_timeout_test_secs = 2.0

(* ---- rollout/compression/blocking_reader.rs: MeasuredLines ---- *)
type read_metrics = {
  mutable metrics_duration_secs : float;
  mutable metrics_reached_eof : bool;
  mutable metrics_read_any_line : bool;
  mutable metrics_failure : (string * string) option;
}

let read_metrics_create () =
  {
    metrics_duration_secs = 0.0;
    metrics_reached_eof = false;
    metrics_read_any_line = false;
    metrics_failure = None;
  }

type measured_lines = {
  measured_lines_reader : blocking_line_reader;
  measured_metrics : read_metrics;
  measured_stop_closed : unit -> bool;
  mutable measured_queue_duration_secs : float;
}

(* Iterator::next: stop check before and after the read; queue
   duration is charged once, consumer work excluded; a canceled
   read contributes no EOF/failure/duration. *)
let measured_lines_next measured =
  if measured.measured_stop_closed () then None
  else
    let started = Unix.gettimeofday () in
    let line = measured.measured_lines_reader.blocking_next_line () in
    if measured.measured_stop_closed () then None
    else begin
      let metrics = measured.measured_metrics in
      metrics.metrics_duration_secs <-
        metrics.metrics_duration_secs
        +. measured.measured_queue_duration_secs
        +. (Unix.gettimeofday () -. started);
      measured.measured_queue_duration_secs <- 0.0;
      metrics.metrics_reached_eof <- line = Ok None;
      (match line with
       | Ok (Some _) -> metrics.metrics_read_any_line <- true
       | Error err ->
           metrics.metrics_failure <- Some ("read", err)
       | Ok None -> ());
      Some line
    end

(* ---- state/log_db.rs ---- *)
let log_queue_capacity = 2048
let log_batch_size = 512
let log_flush_interval_secs = 10.0

type log_entry = {
  log_ts : int64;
  log_ts_nanos : int64;
  log_level : string;
  log_target : string;
  log_message : string option;
  log_feedback_log_body : string option;
  log_thread_id : string option;
  log_process_uuid : string option;
  log_module_path : string option;
  log_file : string option;
  log_line : int64 option;
}

type log_db_command =
  | Log_db_entry of log_entry
  | Log_db_flush of (unit -> unit)

type span_log_context = {
  span_name : string;
  mutable span_formatted_fields : string;
  mutable span_thread_id : string option;
}

type span_field_visitor = { mutable visitor_thread_id : string option }

let span_field_visitor_default () = { visitor_thread_id = None }

(* first thread_id wins *)
let span_field_visitor_record visitor field_name value =
  if field_name = "thread_id" && visitor.visitor_thread_id = None then
    visitor.visitor_thread_id <- Some value

type message_visitor = {
  mutable message_visitor_message : string option;
  mutable message_visitor_thread_id : string option;
}

let message_visitor_default () =
  { message_visitor_message = None; message_visitor_thread_id = None }

let message_visitor_record visitor field_name value =
  if field_name = "message" && visitor.message_visitor_message = None
  then visitor.message_visitor_message <- Some value;
  if
    field_name = "thread_id"
    && visitor.message_visitor_thread_id = None
  then visitor.message_visitor_thread_id <- Some value

(* PROCESS_LOG_UUID: OnceLock "pid:{pid}:{uuid-v4}" *)
let process_log_uuid_cell : string option ref = ref None

let process_log_uuid make_uuid =
  match !process_log_uuid_cell with
  | Some value -> value
  | None ->
      let value =
        Printf.sprintf "pid:%d:%s" (Unix.getpid ()) (make_uuid ())
      in
      process_log_uuid_cell := Some value;
      value

(* ---- state/sqlite.rs: DEFAULT_BUSY_TIMEOUT, GOALS_DB,
   QUEUE_DB (RuntimeDbSpec table is Codex_state_db's) ---- *)
let default_busy_timeout_secs = 5

let goals_db =
  List.find
    (fun spec -> spec.Db.rds_label = "goals DB")
    Db.runtime_db_specs

let queue_db =
  List.find
    (fun spec -> spec.Db.rds_label = "queue DB")
    Db.runtime_db_specs

(* ---- state/runtime/logs.rs: FeedbackLogRow ---- *)
type feedback_log_row = {
  feedback_ts : int64;
  feedback_ts_nanos : int64;
  feedback_level : string;
  feedback_log_body : string;
}

(* newest-first rows, byte-budgeted, emitted oldest-first *)
let feedback_log_rows_within_budget ~max_bytes ~format_line rows =
  (* rows arrive newest-first; prepending yields the
     oldest-first emission order upstream gets from rev() *)
  let rec go total acc = function
    | [] -> acc
    | row :: rest ->
        let line = format_line row in
        if total + String.length line > max_bytes then acc
        else go (total + String.length line) (line :: acc) rest
  in
  go 0 [] rows

(* ---- state/runtime/reclamation.rs ---- *)
let idle_interval_secs = 60.0
let active_interval_ms = 50
let contention_interval_ms = 500
let pass_duration_ms = 100
let reserve_bytes = 16 * 1024 * 1024
let pass_pages = 1024

type pass_outcome =
  | Pass_idle
  | Pass_active
  | Pass_contended
  | Pass_interrupted
  | Pass_shutdown

(* worker sleep after a pass, by outcome *)
let pass_outcome_interval_ms = function
  | Pass_idle | Pass_shutdown -> int_of_float (idle_interval_secs *. 1000.0)
  | Pass_active | Pass_interrupted -> active_interval_ms
  | Pass_contended -> contention_interval_ms

type reclamation_budget = {
  budget_deadline : float option;
  budget_pages : int;
}

type reclamation_options = {
  reclamation_budget : reclamation_budget;
  reclamation_batch_pages : int;
}

let reclamation_options_of_budget budget =
  { reclamation_budget = budget; reclamation_batch_pages = pass_pages }

(* ---- state/runtime/recovery.rs: BACKUP_DIR_NAME,
   RECOVERY_BACKUPS (task_local) ---- *)
let backup_dir_name = "db-backups"

type runtime_db_backup = {
  backup_original_path : string;
  backup_backup_path : string;
}

let recovery_backups_cell : runtime_db_backup list ref option ref =
  ref None

let collect_runtime_db_backups startup =
  let cell = ref [] in
  recovery_backups_cell := Some cell;
  let result = startup () in
  recovery_backups_cell := None;
  (result, !cell)

let report_recovery_backups backups =
  match !recovery_backups_cell with
  | Some cell -> cell := !cell @ backups
  | None -> ()

(* ---- state/sqlite/connection.rs ---- *)
let rollback_journal_busy_timeout_secs = 60
let rollback_journal_acquire_timeout_secs = 120

(* ---- state/sqlite/private.rs: macOS ACL constants ---- *)
let acl_type_extended = 0x100
let acl_extended_deny = 2

(* ---- state/sqlite/rollout_images.rs: IMAGE_DIRECTORY ---- *)
let image_directory = "rollout-images"

let checks =
  [
    ( "compression_private_constants_and_ratio",
      open_rollout_line_reader_retry_delay_ms = 50
      && min_rollout_age_secs = 604_800
      && run_marker_stale_after_secs = 21_600
      && worker_max_runtime_secs = 18_000
      && ratio_basis_points = 10_000
      && compression_ratio_basis_points ~source_bytes:200L
           ~compressed_bytes:50L
         = Some 2_500L
      && file_duration_histogram
         = "codex.rollout_compression.file.duration_ms"
      && compression_outcome_tag Compression_skipped_already_compressed
         = "skipped_already_compressed" );
    ( "rollout_line_reader_inner_busy_and_cold_state",
      (match rollout_line_reader_inner_take
               (Rollout_line_reader_blocking None)
       with
       | Error "compressed rollout reader is busy" -> true
       | _ -> false)
      && (match
            Cold_file_not_cold None
          with
          | Cold_file_not_cold None -> true
          | _ -> false)
      && unavailable_data_url = Filesystem.unavailable_image_data_url );
    ( "event_msg_markers_and_maintenance_lock_name",
      event_msg_markers = [ "\"event_msg\""; "\\u" ]
      && event_msg_marker_present "{\"type\":\"event_msg\"}"
      && event_msg_marker_present "escaped \\u0041"
      && not (event_msg_marker_present "plain")
      && rollout_maintenance_lock = "rollout-maintenance.lock"
      && filename_ts_format = "%Y-%m-%dT%H-%M-%S" );
    ( "persistence_metrics_private_surface",
      item_bytes_metric = "codex.rollout.persistence.item_bytes_v2"
      && bytes_removed_metric = "codex.rollout.persistence.bytes_removed"
      && append_metric = "codex.rollout.persistence.append"
      && turn_bytes_metric = "codex.rollout.persistence.turn_bytes_v2"
      && measurement_error_metric
         = "codex.rollout.persistence.measurement_error"
      && sample_denominator = 100
      && sample_rate_label = "0.01"
      && turn_outcome_as_str Turn_aborted = "aborted"
      && (let writer = counting_writer_create () in
          counting_writer_write writer "abc" = 3
          && writer.counting_bytes = 3L)
      && turn_measurement_update_empty.update_completed = [] );
    ( "rollout_cmd_writer_task_and_line_ref",
      (let flushed = ref false in
       match
         Rollout_cmd_flush (fun result ->
             flushed := result = Ok ())
       with
       | Rollout_cmd_flush ack ->
           ack (Ok ());
           !flushed
       | _ -> false)
      && (rollout_writer_task_default ()).writer_task_terminal_failure
         = None
      && rollout_line_ref_to_json
           {
             line_ref_timestamp = "2026-12-25T00:00:00.000Z";
             line_ref_ordinal = None;
             line_ref_item =
               J.obj [ ("type", J.some (J.String "session_meta")) ];
           }
         = J.obj
             [
               ("timestamp", J.some (J.String "2026-12-25T00:00:00.000Z"));
               ("type", J.some (J.String "session_meta"));
             ] );
    ( "startup_backfill_cfg_pairs_and_measured_lines",
      startup_backfill_poll_interval_secs = 1.0
      && startup_backfill_poll_interval_test_secs = 0.010
      && startup_backfill_wait_timeout_secs = 30.0
      && startup_backfill_wait_timeout_test_secs = 2.0
      && (let metrics = read_metrics_create () in
          let measured =
            {
              measured_lines_reader =
                { blocking_next_line = (fun () -> Ok (Some "line")) };
              measured_metrics = metrics;
              measured_stop_closed = (fun () -> false);
              measured_queue_duration_secs = 0.5;
            }
          in
          measured_lines_next measured = Some (Ok (Some "line"))
          && metrics.metrics_read_any_line
          && metrics.metrics_duration_secs >= 0.5) );
    ( "log_db_private_constants_and_visitors_first_wins",
      log_queue_capacity = 2048
      && log_batch_size = 512
      && log_flush_interval_secs = 10.0
      && (let visitor = span_field_visitor_default () in
          span_field_visitor_record visitor "thread_id" "t1";
          span_field_visitor_record visitor "thread_id" "t2";
          visitor.visitor_thread_id = Some "t1")
      && (let visitor = message_visitor_default () in
          message_visitor_record visitor "message" "hello";
          message_visitor_record visitor "thread_id" "t1";
          visitor.message_visitor_message = Some "hello"
          && visitor.message_visitor_thread_id = Some "t1")
      && (let uuid = process_log_uuid (fun () -> "uuid-1") in
          process_log_uuid (fun () -> "uuid-2") = uuid
          && contains_substring uuid ":uuid-1") );
    ( "sqlite_specs_goals_queue_and_busy_timeouts",
      default_busy_timeout_secs = 5
      && goals_db.Db.rds_filename = "goals_1.sqlite"
      && goals_db.Db.rds_open_phase = "open_goals"
      && queue_db.Db.rds_filename = "queue_1.sqlite"
      && queue_db.Db.rds_migrate_phase = "migrate_queue"
      && not goals_db.Db.rds_background_reclamation
      && rollback_journal_busy_timeout_secs = 60
      && rollback_journal_acquire_timeout_secs = 120 );
    ( "feedback_log_row_budget_oldest_first",
      feedback_log_rows_within_budget ~max_bytes:6
        ~format_line:(fun row -> row.feedback_log_body)
        [
          {
            feedback_ts = 2L;
            feedback_ts_nanos = 0L;
            feedback_level = "INFO";
            feedback_log_body = "new";
          };
          {
            feedback_ts = 1L;
            feedback_ts_nanos = 0L;
            feedback_level = "INFO";
            feedback_log_body = "old";
          };
          {
            feedback_ts = 0L;
            feedback_ts_nanos = 0L;
            feedback_level = "INFO";
            feedback_log_body = "older";
          };
        ]
      = [ "old"; "new" ] );
    ( "reclamation_private_constants_and_outcome_intervals",
      idle_interval_secs = 60.0
      && active_interval_ms = 50
      && contention_interval_ms = 500
      && pass_duration_ms = 100
      && reserve_bytes = 16_777_216
      && pass_pages = 1024
      && pass_outcome_interval_ms Pass_contended = 500
      && pass_outcome_interval_ms Pass_active = 50
      && pass_outcome_interval_ms Pass_idle = 60_000
      && (reclamation_options_of_budget
            { budget_deadline = None; budget_pages = 8 })
           .reclamation_batch_pages
         = 1024 );
    ( "recovery_backup_dir_and_task_local_collect",
      backup_dir_name = "db-backups"
      && image_directory = "rollout-images"
      && acl_type_extended = 0x100
      && acl_extended_deny = 2
      && (let result, backups =
            collect_runtime_db_backups (fun () ->
                report_recovery_backups
                  [
                    {
                      backup_original_path = "/tmp/state.sqlite";
                      backup_backup_path =
                        "/tmp/db-backups/state.sqlite";
                    };
                  ];
                42)
          in
          result = 42 && List.length backups = 1) );
    ( "backfill_rollout_path_and_otel_originator_tag",
      (let path =
         {
           backfill_watermark = "2026-12-25";
           backfill_path = "/tmp/rollout.jsonl";
           backfill_archived = true;
         }
       in
       path.backfill_archived)
      && otel_db_telemetry_with_originator
           {
             otel_originator = "codex_cli";
             otel_counter = (fun ~name:_ ~inc:_ ~tags:_ -> ());
             otel_histogram = (fun ~name:_ ~value:_ ~tags:_ -> ());
             otel_record_duration =
               (fun ~name:_ ~duration_secs:_ ~tags:_ -> ());
           }
           [ ("kind", "state") ]
         = [ ("kind", "state"); ("originator", "codex_cli") ] );
  ]

let check_count = List.length checks
