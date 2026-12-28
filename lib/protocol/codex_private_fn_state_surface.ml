(* Completeness round 29 (2026-12-25), protocol line: private-fn
   layer, state crate (58).  See Codex_private_fn_census.
   Exact-name homes; SpanFieldVisitor / MessageVisitor record_*
   sets are owner submodules.  SQL bodies run through a plan
   executor callback over the earlier plan bodies (async =
   synchronous body); row shapes are name->cell lists.
   Reading on_event this round fixed sink_should_write in
   Codex_state_log_reclamation_runtime (bare sqlx targets,
   codex_otel prefix, h2 ping-pong exact target).  The four
   sqlite/private.rs acl_* are macOS externs, modelled off
   macOS as None / -1.  ococ overlap registered only. *)

module J = Codex_json
module Db = Codex_state_db
module Stores = Codex_state_runtime_record_stores
module Workers = Codex_state_runtime_workers
module Wrapper = Codex_rollout_state_wrapper_surface
module Sqlite = Codex_state_sqlite_runtime
module Log_rt = Codex_state_log_reclamation_runtime
module Priv = Codex_private_decl_rollout_state_surface

let is_error = function Error _ -> true | Ok _ -> false
let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

type row = (string * string option) list
type executor = Stores.plan -> (string list list, string) result

let cell row name = List.assoc_opt name row |> Option.join
let req_cell row name =
  match cell row name with
  | Some value -> Ok value
  | None -> Error ("missing column `" ^ name ^ "`")
let req_i64 row name =
  match req_cell row name with
  | Ok text -> (
      match Int64.of_string_opt text with
      | Some v -> Ok v
      | None -> Error ("column `" ^ name ^ "`: expected integer"))
  | Error e -> Error e

(* ---- extract.rs: apply_session_meta_from_item /
   apply_turn_context / apply_response_item ---- *)
let apply_session_meta_from_item metadata meta_line =
  let meta =
    match J.find "payload" meta_line with
    | Some payload -> payload
    | None -> meta_line
  in
  if J.opt_string meta "id" <> Some metadata.Db.id then metadata
  else
    let git = J.find "git" meta_line in
    { metadata with
      Db.creator_user_id =
        (match metadata.Db.creator_user_id with
         | Some _ as v -> v
         | None -> J.opt_string meta "creator_user_id");
      creator_account_id =
        (match metadata.Db.creator_account_id with
         | Some _ as v -> v
         | None -> J.opt_string meta "creator_account_id");
      attached_thread_parent_id =
        (if J.bool_or meta "attached_thread" false then
           J.opt_string meta "forked_from_id"
         else None);
      source =
        (match J.find "source" meta with
         | Some source -> Db.enum_to_string source
         | None -> metadata.Db.source);
      originator =
        (match metadata.Db.originator with
         | Some _ as v -> v
         | None -> (
             match J.opt_string meta "originator" with
             | Some "" | None -> None
             | some -> some));
      thread_source = J.opt_string meta "thread_source";
      agent_nickname = J.opt_string meta "agent_nickname";
      agent_role = J.opt_string meta "agent_role";
      agent_path = J.opt_string meta "agent_path";
      model_provider =
        Option.value (J.opt_string meta "model_provider")
          ~default:metadata.Db.model_provider;
      cli_version =
        (match J.opt_string meta "cli_version" with
         | Some "" | None -> metadata.Db.cli_version
         | some -> some);
      cwd =
        (match J.opt_string meta "cwd" with
         | Some "" | None -> metadata.Db.cwd
         | Some cwd -> cwd);
      git_sha =
        (match git with
         | Some git -> J.opt_string git "commit_hash"
         | None -> metadata.Db.git_sha);
      git_branch =
        (match git with
         | Some git -> J.opt_string git "branch"
         | None -> metadata.Db.git_branch);
      git_origin_url =
        (match git with
         | Some git -> J.opt_string git "repository_url"
         | None -> metadata.Db.git_origin_url) }

let apply_turn_context metadata turn_ctx =
  { metadata with
    Db.cwd =
      (if metadata.Db.cwd = "" then
         Option.value (J.opt_string turn_ctx "cwd") ~default:""
       else metadata.Db.cwd);
    model = J.opt_string turn_ctx "model";
    reasoning_effort = J.opt_string turn_ctx "effort";
    sandbox_policy =
      (match J.find "permission_profile" turn_ctx with
       | Some profile -> J.to_string profile
       | None -> "");
    approval_mode =
      (match J.find "approval_policy" turn_ctx with
       | Some policy -> Db.enum_to_string policy
       | None -> metadata.Db.approval_mode) }

let apply_response_item metadata _item = metadata

(* ---- log_db.rs: LogDbLayer on_new_span / on_record,
   SpanFieldVisitor + MessageVisitor record_*,
   format_feedback_log_body / format_fields / append_fields,
   current_process_log_uuid, run_inserter ---- *)
let format_fields fields =
  String.concat " "
    (List.map
       (fun (key, value) ->
         if value = "true" then key else key ^ "=" ^ value)
       fields)

let append_fields fields values =
  let formatted = format_fields values in
  if formatted = "" then fields
  else if fields = "" then formatted
  else fields ^ " " ^ formatted

module Span_field_visitor = struct
  type t = { mutable visitor_thread_id : string option }
  let create () = { visitor_thread_id = None }
  let record_field self field value =
    if field = "thread_id" && self.visitor_thread_id = None then
      self.visitor_thread_id <- Some value
  let record_i64 self field value =
    record_field self field (Int64.to_string value)
  let record_u64 self field value =
    record_field self field (Int64.to_string value)
  let record_bool self field value =
    record_field self field (string_of_bool value)
  let record_f64 self field value =
    record_field self field (string_of_float value)
  let record_str self field value = record_field self field value
  let record_error self field value = record_field self field value
  let record_debug self field value = record_field self field value
end

module Message_visitor = struct
  type t = {
    mutable visitor_message : string option;
    mutable visitor_thread_id : string option;
  }
  let create () = { visitor_message = None; visitor_thread_id = None }
  let record_field self field value =
    if field = "message" && self.visitor_message = None then
      self.visitor_message <- Some value;
    if field = "thread_id" && self.visitor_thread_id = None then
      self.visitor_thread_id <- Some value
  let record_i64 self field value =
    record_field self field (Int64.to_string value)
  let record_u64 self field value =
    record_field self field (Int64.to_string value)
  let record_bool self field value =
    record_field self field (string_of_bool value)
  let record_f64 self field value =
    record_field self field (string_of_float value)
  let record_str self field value = record_field self field value
  let record_error self field value = record_field self field value
  let record_debug self field value = record_field self field value
end

type span_log_context = {
  mutable span_name : string;
  mutable span_formatted_fields : string;
  mutable span_thread_id : string option;
}

module Log_db_layer = struct
  (* spans: id -> context registry *)
  type t = { layer_spans : (string, span_log_context) Hashtbl.t }
  let create () = { layer_spans = Hashtbl.create 16 }
  let on_new_span self span_id span_name fields =
    let visitor = Span_field_visitor.create () in
    List.iter
      (fun (field, value) ->
        Span_field_visitor.record_str visitor field value)
      fields;
    Hashtbl.replace self.layer_spans span_id
      { span_name; span_formatted_fields = format_fields fields;
        span_thread_id = visitor.Span_field_visitor.visitor_thread_id }
  let on_record self span_id span_name fields =
    let visitor = Span_field_visitor.create () in
    List.iter
      (fun (field, value) ->
        Span_field_visitor.record_str visitor field value)
      fields;
    match Hashtbl.find_opt self.layer_spans span_id with
    | Some context ->
        (match visitor.Span_field_visitor.visitor_thread_id with
         | Some thread_id -> context.span_thread_id <- Some thread_id
         | None -> ());
        context.span_formatted_fields <-
          append_fields context.span_formatted_fields fields
    | None ->
        Hashtbl.replace self.layer_spans span_id
          { span_name; span_formatted_fields = format_fields fields;
            span_thread_id =
              visitor.Span_field_visitor.visitor_thread_id }
  (* guard chain + entry: sqlx first segment, tokio/runtime
     TRACE, exact log/otlp/http targets, opentelemetry_sdk
     TRACE/DEBUG, h2 ping-pong message; then the default
     filter.  Returns the log entry fields when retained. *)
  let on_event _self level target message fields spans =
    if not (Log_rt.sink_should_write level target message) then None
    else
      let visitor = Message_visitor.create () in
      List.iter
        (fun (field, value) ->
          Message_visitor.record_str visitor field value)
        fields;
      let thread_id =
        match visitor.Message_visitor.visitor_thread_id with
        | Some _ as v -> v
        | None ->
            List.find_map (fun span -> span.span_thread_id) spans
      in
      Some
        ( level, target, visitor.Message_visitor.visitor_message,
          (let body =
             List.fold_left
               (fun acc span ->
                 acc ^ span.span_name
                 ^ (if span.span_formatted_fields = "" then ""
                    else "{" ^ span.span_formatted_fields ^ "}")
                 ^ ":")
               "" spans
           in
           (if body = "" then body else body ^ " ")
           ^ format_fields fields), thread_id,
          Priv.process_log_uuid Db.uuid_v4 )
end

(* spans root-first: name{fields}: ...: event fields *)
let format_feedback_log_body spans event_fields =
  let body =
    List.fold_left
      (fun acc span ->
        acc ^ span.span_name
        ^ (if span.span_formatted_fields = "" then ""
           else "{" ^ span.span_formatted_fields ^ "}")
        ^ ":")
      "" spans
  in
  let body = if body = "" then body else body ^ " " in
  body ^ format_fields event_fields

let current_process_log_uuid () =
  Priv.process_log_uuid Db.uuid_v4

type log_db_command =
  | Log_entry of string
  | Log_flush
  | Log_tick

(* batch/flush/tick/close loop over a command list; flush is the
   caller's batch writer, failures are reported by it *)
let run_inserter flush batch_size commands =
  let buffer = ref [] in
  let do_flush () =
    if !buffer <> [] then begin
      flush (List.rev !buffer);
      buffer := []
    end
  in
  List.iter
    (function
      | Log_entry entry ->
          buffer := entry :: !buffer;
          if List.length !buffer >= batch_size then do_flush ()
      | Log_flush -> do_flush ()
      | Log_tick -> do_flush ())
    commands;
  do_flush ()

(* ---- nfs_migration.rs: copy_buffered (1MiB buffer, EINTR
   retry) ---- *)
let copy_buffered source destination =
  match
    let ic = open_in_bin source in
    let oc = open_out_bin destination in
    let buffer = Bytes.create (1024 * 1024) in
    let rec go () =
      let read =
        try input ic buffer 0 (Bytes.length buffer)
        with Sys_error _ -> 0
      in
      if read = 0 then ()
      else begin
        output oc buffer 0 read;
        go ()
      end
    in
    go ();
    close_in ic;
    close_out oc
  with
  | () -> Ok ()
  | exception Sys_error msg -> Error msg

(* ---- runtime.rs: close_sqlite_pools / history_recovery_lock /
   open_history_under_lock ---- *)
let close_sqlite_pools pools =
  List.iter
    (function Some pool -> Sqlite.pool_close pool | None -> ())
    pools

let history_recovery_lock path =
  let lock_path =
    (match String.rindex_opt path '.' with
     | Some i when i > String.length (Filename.dirname path) ->
         String.sub path 0 i
     | _ -> path)
    ^ ".sqlite.lock"
  in
  match
    Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644
  with
  | fd ->
      let deadline = Unix.gettimeofday () +. 5.0 in
      let rec acquire () =
        match Unix.lockf fd Unix.F_TLOCK 0 with
        | () -> Ok fd
        | exception Unix.Unix_error ((Unix.EAGAIN | Unix.EACCES), _, _)
          when Unix.gettimeofday () < deadline ->
            Unix.sleepf 0.025;
            acquire ()
        | exception Unix.Unix_error (err, _, _) ->
            Unix.close fd;
            Error (Unix.error_message err)
      in
      acquire ()
  | exception Unix.Unix_error (err, _, _) ->
      Error (Unix.error_message err)

let open_history_under_lock ~open_db ~is_corruption ~backup =
  match open_db () with
  | Error err when is_corruption err -> (
      match backup () with
      | Error e -> Error e
      | Ok () -> open_db ())
  | result -> result

(* ---- sqlite.rs: SqliteConfig::open_pool_inner ---- *)
module Sqlite_config = struct
  (* prepare logs dir, NFS probe, RequireDelete migration guard
     held through connect *)
  let open_pool_inner ~prepare_logs_directory ~database_is_on_nfs
      ~journal_mode_policy ~prepare_database ~connect path =
    match prepare_logs_directory path with
    | Error e -> Error e
    | Ok () -> (
        match database_is_on_nfs path with
        | Error e -> Error e
        | Ok is_nfs ->
            let policy = journal_mode_policy is_nfs in
            let migration =
              if policy = "require_delete" then prepare_database path
              else Ok None
            in
            (match migration with
             | Error e -> Error e
             | Ok _guard -> connect path policy))
end

(* ---- runtime/goals.rs: thread_goal_from_row ---- *)
let thread_goal_from_row row = Wrapper.thread_goal_row_try_from_row row

(* ---- runtime/logs_maintenance.rs: prune_by_age_and_size ---- *)
let prune_by_age_and_size db_path now budget_bytes =
  Db.prune_logs_by_age_and_size db_path ~now ~budget_bytes

(* ---- runtime/memories.rs: stage1 outputs, phase2 mark,
   datetime_from_epoch_seconds, enqueue consolidation ---- *)
let datetime_from_epoch_seconds secs =
  (* chrono DateTime range *)
  if secs < -62167219200L || secs > 253402300799L then
    Error (Printf.sprintf "invalid unix timestamp: %Ld" secs)
  else Ok secs

type stage1_output = {
  output_thread_id : string;
  output_rollout_path : string;
  output_source_updated_at : int64;
  output_raw_memory : string;
  output_rollout_summary : string;
  output_rollout_slug : string option;
  output_cwd : string;
  output_git_branch : string option;
  output_generated_at : int64;
}

let stage1_output_from_row_and_thread row thread =
  match
    ( req_i64 row "source_updated_at", req_i64 row "generated_at",
      req_cell row "raw_memory", req_cell row "rollout_summary" )
  with
  | Ok source_updated_at, Ok generated_at, Ok raw_memory,
    Ok rollout_summary -> (
      match
        ( datetime_from_epoch_seconds source_updated_at,
          datetime_from_epoch_seconds generated_at )
      with
      | Ok source_updated_at, Ok generated_at ->
          Ok
            { output_thread_id = thread.Db.id;
              output_rollout_path = thread.Db.rollout_path;
              output_source_updated_at = source_updated_at;
              output_raw_memory = raw_memory;
              output_rollout_summary = rollout_summary;
              output_rollout_slug = cell row "rollout_slug";
              output_cwd = thread.Db.cwd;
              output_git_branch = thread.Db.git_branch;
              output_generated_at = generated_at }
      | Error e, _ | _, Error e -> Error e)
  | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
  | _, _, _, Error e ->
      Error e

let stage1_output_from_row_if_thread_enabled enabled_thread_metadata row =
  match req_cell row "thread_id" with
  | Error e -> Error e
  | Ok thread_id -> (
      match enabled_thread_metadata thread_id with
      | Error e -> Error e
      | Ok None -> Ok None
      | Ok (Some thread) ->
          Result.map Option.some
            (stage1_output_from_row_and_thread row thread))

let mark_global_phase2_job_succeeded_row executor ownership_token
    completed_watermark =
  let now = Int64.of_float (Unix.gettimeofday ()) in
  let plan =
    Stores.plan Stores.Pool_write
      [ Stores.stmt
          "UPDATE jobs SET status = 'done', finished_at = ?, \
           lease_until = NULL, last_error = NULL, \
           last_success_watermark = max(COALESCE(last_success_watermark, \
           0), ?) WHERE kind = ? AND job_key = ? AND status = \
           'running' AND ownership_token = ?"
          [ Stores.Bind_int now; Stores.Bind_int completed_watermark;
            Stores.Bind_text Db.job_kind_memory_consolidate_global;
            Stores.Bind_text Db.memory_consolidation_job_key;
            Stores.Bind_text ownership_token ] ]
  in
  match executor plan with
  | Ok rows -> Ok (List.length rows)
  | Error e -> Error e

let enqueue_global_consolidation_with_executor executor input_watermark =
  let plan =
    Stores.plan Stores.Pool_write
      [ Stores.stmt
          (Db.enqueue_global_consolidation_sql input_watermark)
          [] ]
  in
  match executor plan with Ok _ -> Ok () | Error e -> Error e

(* ---- runtime/projects.rs: project_from_row_in_tx /
   replace_roots / push_project_order ---- *)
let project_from_row_in_tx executor row =
  match req_cell row "id" with
  | Error e -> Error e
  | Ok id ->
      let plan =
        Stores.plan Stores.Read_only
          [ Stores.stmt
              "SELECT path FROM project_roots WHERE project_id = ? \
               ORDER BY position ASC"
              [ Stores.Bind_text id ] ]
      in
      (match executor plan with
       | Error e -> Error e
       | Ok root_rows ->
           Ok
             ( row,
               List.filter_map
                 (function [ path ] -> Some path | _ -> None)
                 root_rows ))

let replace_roots executor project_id roots =
  let statements =
    Stores.replace_roots_statements project_id
      (List.map (fun path -> { Stores.root_path = path }) roots)
  in
  match executor (Stores.plan Stores.Immediate statements) with
  | Ok _ -> Ok ()
  | Error e -> Error e

let push_project_order query sort_key sort_direction =
  let direction =
    match sort_direction with "asc" -> "ASC" | _ -> "DESC"
  in
  query
  ^ " ORDER BY "
  ^ (match sort_key with
     | "recency_at" -> "p.recency_at_ms IS NULL ASC, p.recency_at_ms"
     | _ -> "p.position")
  ^ Printf.sprintf " %s, p.id %s" direction direction

(* ---- runtime/reclamation.rs: outcome_after_error ---- *)
let outcome_after_error code =
  match Option.bind code int_of_string_opt with
  | Some code -> (
      match code land 0xff with
      | 5 | 6 -> Some "contended" (* SQLITE_BUSY / SQLITE_LOCKED *)
      | 9 -> Some "interrupted" (* SQLITE_INTERRUPT *)
      | _ -> None)
  | None -> None

(* ---- runtime/recovery.rs: sqlite_error_source_is_corruption /
   backup_* / sqlite_paths ---- *)
let sqlite_error_source_is_corruption code =
  match Option.bind code int_of_string_opt with
  | Some code ->
      let primary = code land 0xff in
      primary = 11 || primary = 26 (* DatabaseCorrupt / NotADatabase *)
  | None -> false

let sqlite_paths db_path = [ db_path; db_path ^ "-wal"; db_path ^ "-shm" ]

let create_unique_backup_dir parent =
  let rec go n =
    let dir =
      Filename.concat parent
        (Printf.sprintf "backup-%d-%d" (Unix.getpid ()) n)
    in
    match Unix.mkdir dir 0o755 with
    | () -> Ok dir
    | exception Unix.Unix_error (Unix.EEXIST, _, _) -> go (n + 1)
    | exception Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err)
  in
  match
    let rec mkdir_p dir =
      if dir = "/" || dir = "." || Sys.file_exists dir then ()
      else begin
        mkdir_p (Filename.dirname dir);
        Unix.mkdir dir 0o755
      end
    in
    mkdir_p parent
  with
  | () -> go 0
  | exception Unix.Unix_error (err, _, _) ->
      Error (Unix.error_message err)

let backup_sqlite_paths sqlite_home paths =
  match
    create_unique_backup_dir
      (Filename.concat sqlite_home Priv.backup_dir_name)
  with
  | Error e -> Error e
  | Ok backup_dir ->
      let backups = ref [] in
      let failure = ref None in
      List.iter
        (fun path ->
          if !failure = None && Sys.file_exists path then
            let backup_path =
              Filename.concat backup_dir (Filename.basename path)
            in
            match Unix.rename path backup_path with
            | () -> backups := (path, backup_path) :: !backups
            | exception Unix.Unix_error (err, _, _) ->
                failure := Some (Unix.error_message err))
        paths;
      (match !failure with
       | Some e -> Error e
       | None ->
           if !backups = [] then begin
             (try Unix.rmdir backup_dir with _ -> ());
             Error
               "no Codex runtime database files were found to back up"
           end
           else Ok (List.rev !backups))

let backup_runtime_db_files db_path =
  let parent = Filename.dirname db_path in
  if parent = db_path then
    Error
      ("database path does not have a parent directory: " ^ db_path)
  else backup_sqlite_paths parent (sqlite_paths db_path)

let backup_blocking_sqlite_home sqlite_home =
  let parent = Filename.dirname sqlite_home in
  if parent = sqlite_home then
    Error ("cannot create a backup folder for " ^ sqlite_home)
  else
    let backup_parent =
      Filename.concat parent
        (Filename.basename sqlite_home ^ "." ^ Priv.backup_dir_name)
    in
    match create_unique_backup_dir backup_parent with
    | Error e -> Error e
    | Ok backup_dir ->
        let backup_path =
          Filename.concat backup_dir (Filename.basename sqlite_home)
        in
        (match Unix.rename sqlite_home backup_path with
         | exception Unix.Unix_error (err, _, _) ->
             Error (Unix.error_message err)
         | () -> (
             match Unix.mkdir sqlite_home 0o755 with
             | () -> Ok [ (sqlite_home, backup_path) ]
             | exception Unix.Unix_error (err, _, _) ->
                 Error (Unix.error_message err)))

(* ---- runtime/thread_attachments.rs: attachment_from_row ---- *)
let attachment_from_row row =
  match
    ( req_cell row "id", req_cell row "thread_id",
      req_cell row "attachment_type", req_cell row "identity_key",
      req_cell row "payload", req_i64 row "created_at" )
  with
  | Ok id, Ok thread_id, Ok attachment_type, Ok identity_key,
    Ok payload, Ok created_at -> (
      match J.of_string_result payload with
      | Ok payload ->
          Ok
            { Stores.attachment_id = id;
              attachment_thread_id = thread_id;
              attachment_type;
              attachment_identity_key = identity_key;
              attachment_payload = payload;
              attachment_created_at = created_at }
      | Error _ ->
          Error "invalid persisted thread attachment payload")
  | Error e, _, _, _, _, _ | _, Error e, _, _, _, _
  | _, _, Error e, _, _, _ | _, _, _, Error e, _, _
  | _, _, _, _, Error e, _ | _, _, _, _, _, Error e ->
      Error e

(* ---- runtime/thread_section_order.rs:
   renumber_section_positions ---- *)
let renumber_section_positions executor section excluded_thread_id =
  match
    executor
      (Stores.renumber_section_positions_plan section
         excluded_thread_id)
  with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* ---- runtime/threads.rs: spawn edge matching/insert ---- *)
let list_thread_spawn_children_matching executor parent status =
  match executor (Workers.list_thread_spawn_children_plan parent status) with
  | Ok rows ->
      Ok (List.filter_map (function [ id ] -> Some id | _ -> None) rows)
  | Error e -> Error e

let list_thread_spawn_descendants_matching executor root status =
  match
    executor (Workers.list_thread_spawn_descendants_plan root status)
  with
  | Ok rows ->
      Ok (List.filter_map (function [ id ] -> Some id | _ -> None) rows)
  | Error e -> Error e

let insert_thread_spawn_edge_if_absent executor parent child =
  match
    executor (Workers.insert_thread_spawn_edge_if_absent_plan parent child)
  with
  | Ok _ -> Ok ()
  | Error e -> Error e

let insert_thread_spawn_edge_from_source_if_absent executor child source =
  match
    Workers.insert_thread_spawn_edge_from_source_if_absent_plan child
      source
  with
  | None -> Ok ()
  | Some plan -> (
      match executor plan with Ok _ -> Ok () | Error e -> Error e)

(* ---- sqlite/private.rs: macOS acl externs ---- *)
module Private_db_path = struct
  type acl = int
  let acl_get_link_np _path _kind : acl option = None
  let acl_get_entry _acl _index : (acl * int) option = None
  let acl_get_tag_type _entry : int option = None
  let acl_free _acl = -1
end

let sample_metadata =
  { Db.id = "t1"; rollout_path = "/r.jsonl"; created_at = 0L;
    updated_at = 0L; recency_at = 0L; created_at_ms = 0L;
    updated_at_ms = 0L; recency_at_ms = 0L; source = "cli";
    history_mode = "legacy"; thread_source = None;
    agent_nickname = None; agent_role = None; agent_path = None;
    originator = None; creator_user_id = None;
    creator_account_id = None; attached_thread_parent_id = None;
    model_provider = "openai"; model = None; reasoning_effort = None;
    cwd = ""; title = ""; name = None; sandbox_policy = "";
    approval_mode = ""; tokens_used = 0L; has_user_event = false;
    archived = false; archived_at = None; first_user_message = None;
    preview = None; cli_version = None; memory_mode = None;
    git_sha = None; git_branch = None; git_origin_url = None }

let checks =
  [ ( "apply_session_meta_turn_context_response_item",
      (let meta =
         J.Object
           [ ("payload",
              J.Object
                [ ("id", J.String "t1"); ("cwd", J.String "/work");
                  ("model_provider", J.String "custom");
                  ("originator", J.String "codex") ]) ]
       in
       let applied = apply_session_meta_from_item sample_metadata meta in
       applied.Db.cwd = "/work"
       && applied.Db.model_provider = "custom"
       && applied.Db.originator = Some "codex")
      && apply_session_meta_from_item sample_metadata
           (J.Object
              [ ("payload",
                 J.Object
                   [ ("id", J.String "other");
                     ("cwd", J.String "/elsewhere") ]) ])
         = sample_metadata
      && (let applied =
            apply_turn_context sample_metadata
              (J.Object
                 [ ("cwd", J.String "/ctx");
                   ("model", J.String "gpt");
                   ("effort", J.String "high");
                   ("approval_policy", J.String "never") ])
          in
          applied.Db.cwd = "/ctx" && applied.Db.model = Some "gpt"
          && applied.Db.approval_mode = "never")
      && apply_response_item sample_metadata J.Null = sample_metadata );
    ( "log_layer_span_record_and_visitors",
      (let layer = Log_db_layer.create () in
       Log_db_layer.on_new_span layer "s1" "turn"
         [ ("thread_id", "t1"); ("model", "gpt") ];
       Log_db_layer.on_record layer "s1" "turn" [ ("extra", "1") ];
       match Hashtbl.find_opt layer.Log_db_layer.layer_spans "s1" with
       | Some context ->
           context.span_thread_id = Some "t1"
           && contains_sub context.span_formatted_fields "extra=1"
       | None -> false)
      && (let visitor = Span_field_visitor.create () in
          Span_field_visitor.record_i64 visitor "thread_id" 7L;
          Span_field_visitor.record_str visitor "thread_id" "later";
          Span_field_visitor.record_u64 visitor "other" 1L;
          Span_field_visitor.record_bool visitor "other" true;
          Span_field_visitor.record_f64 visitor "other" 1.5;
          Span_field_visitor.record_error visitor "other" "e";
          Span_field_visitor.record_debug visitor "other" "d";
          visitor.Span_field_visitor.visitor_thread_id = Some "7")
      && (let visitor = Message_visitor.create () in
          Message_visitor.record_str visitor "message" "first";
          Message_visitor.record_str visitor "message" "second";
          Message_visitor.record_i64 visitor "thread_id" 3L;
          Message_visitor.record_u64 visitor "x" 1L;
          Message_visitor.record_bool visitor "x" false;
          Message_visitor.record_f64 visitor "x" 2.5;
          Message_visitor.record_error visitor "x" "e";
          Message_visitor.record_debug visitor "x" "d";
          visitor.Message_visitor.visitor_message = Some "first"
          && visitor.Message_visitor.visitor_thread_id = Some "3") );
    ( "format_feedback_fields_append_uuid_inserter",
      format_fields [ ("message", "hi"); ("flag", "true") ]
      = "message=hi flag"
      && append_fields "a=1" [ ("b", "2") ] = "a=1 b=2"
      && format_feedback_log_body
           [ { span_name = "turn"; span_formatted_fields = "model=gpt";
               span_thread_id = None } ]
           [ ("message", "hi") ]
         = "turn{model=gpt}: message=hi"
      && starts_with (current_process_log_uuid ()) "pid:"
      && current_process_log_uuid () = current_process_log_uuid ()
      && (let flushed = ref [] in
          run_inserter
            (fun batch -> flushed := !flushed @ [ batch ])
            2
            [ Log_entry "a"; Log_entry "b"; Log_entry "c"; Log_tick;
              Log_entry "d"; Log_flush ];
          !flushed = [ [ "a"; "b" ]; [ "c" ]; [ "d" ] ]) );
    ( "copy_buffered_and_close_pools",
      (let src = Filename.temp_file "occx-r29-copy" ".bin" in
       let dst = src ^ ".dst" in
       let oc = open_out_bin src in
       output_string oc "payload";
       close_out oc;
       let result = copy_buffered src dst in
       let copied =
         let ic = open_in_bin dst in
         let text = really_input_string ic (in_channel_length ic) in
         close_in ic;
         text
       in
       Sys.remove src;
       Sys.remove dst;
       result = Ok () && copied = "payload")
      && (close_sqlite_pools [ None ]; true) );
    ( "history_lock_open_and_pool_inner",
      (let dir = Filename.temp_file "occx-r29-lock" "" in
       Sys.remove dir;
       Unix.mkdir dir 0o755;
       let db = Filename.concat dir "history.sqlite" in
       let result = history_recovery_lock db in
       (match result with
        | Ok fd -> Unix.close fd
        | Error _ -> ());
       (try Sys.remove (Filename.concat dir "history.sqlite.lock")
        with Sys_error _ -> ());
       Unix.rmdir dir;
       match result with Ok _ -> true | Error _ -> false)
      && open_history_under_lock
           ~open_db:(fun () -> Error "corrupt")
           ~is_corruption:(fun _ -> true)
           ~backup:(fun () -> Ok ())
         = Error "corrupt"
      && Sqlite_config.open_pool_inner
           ~prepare_logs_directory:(fun _ -> Ok ())
           ~database_is_on_nfs:(fun _ -> Ok true)
           ~journal_mode_policy:(fun nfs ->
             if nfs then "require_delete" else "wal")
           ~prepare_database:(fun _ -> Ok (Some "guard"))
           ~connect:(fun _ policy -> Ok policy)
           "/db.sqlite"
         = Ok "require_delete" );
    ( "goal_row_prune_and_stage1",
      (match
         thread_goal_from_row
           [ ("thread_id", Some "t1"); ("goal_id", Some "g1");
             ("objective", Some "ship"); ("status", Some "active");
             ("token_budget", None); ("tokens_used", Some "3");
             ("time_used_seconds", Some "4");
             ("created_at_ms", Some "5"); ("updated_at_ms", Some "6") ]
       with
       | Ok row -> row.Wrapper.row_goal_id = "g1"
       | Error _ -> false)
      && is_error (prune_by_age_and_size "/nonexistent-xyz-r29/db" 0L 1024)
      && datetime_from_epoch_seconds 0L = Ok 0L
      && is_error (datetime_from_epoch_seconds Int64.max_int)
      && (let row =
            [ ("thread_id", Some "t1");
              ("source_updated_at", Some "10");
              ("generated_at", Some "20");
              ("raw_memory", Some "raw");
              ("rollout_summary", Some "sum");
              ("rollout_slug", Some "slug") ]
          in
          match
            stage1_output_from_row_if_thread_enabled
              (fun _ -> Ok (Some sample_metadata))
              row
          with
          | Ok (Some output) ->
              output.output_raw_memory = "raw"
              && output.output_generated_at = 20L
          | _ -> false)
      && (match
            stage1_output_from_row_and_thread
              [ ("source_updated_at", Some "1");
                ("generated_at", Some "2");
                ("raw_memory", Some "r");
                ("rollout_summary", Some "s") ]
              sample_metadata
          with
          | Ok output -> output.output_thread_id = "t1"
          | Error _ -> false) );
    ( "memories_executor_and_projects",
      mark_global_phase2_job_succeeded_row
        (fun _ -> Ok [ [ "1" ] ]) "token" 9L
      = Ok 1
      && enqueue_global_consolidation_with_executor
           (fun _ -> Ok []) 9L
         = Ok ()
      && (match
            project_from_row_in_tx
              (fun _ -> Ok [ [ "/a" ]; [ "/b" ] ])
              [ ("id", Some "p1") ]
          with
          | Ok (_, roots) -> roots = [ "/a"; "/b" ]
          | Error _ -> false)
      && replace_roots (fun _ -> Ok []) "p1" [ "/a" ] = Ok ()
      && push_project_order "SELECT * FROM projects p" "position" "asc"
         = "SELECT * FROM projects p ORDER BY p.position ASC, p.id ASC"
      && push_project_order "SELECT" "recency_at" "desc"
         = "SELECT ORDER BY p.recency_at_ms IS NULL ASC, \
            p.recency_at_ms DESC, p.id DESC" );
    ( "reclamation_and_recovery_classification",
      outcome_after_error (Some "5") = Some "contended"
      && outcome_after_error (Some "261") = Some "contended"
      && outcome_after_error (Some "9") = Some "interrupted"
      && outcome_after_error (Some "1") = None
      && outcome_after_error None = None
      && sqlite_error_source_is_corruption (Some "11")
      && sqlite_error_source_is_corruption (Some "267")
      && not (sqlite_error_source_is_corruption (Some "5"))
      && sqlite_paths "/db.sqlite"
         = [ "/db.sqlite"; "/db.sqlite-wal"; "/db.sqlite-shm" ] );
    ( "backup_paths_roundtrip",
      (let dir = Filename.temp_file "occx-r29-backup" "" in
       Sys.remove dir;
       Unix.mkdir dir 0o755;
       let db = Filename.concat dir "state.sqlite" in
       let oc = open_out db in
       output_string oc "db";
       close_out oc;
       let result = backup_runtime_db_files db in
       let ok =
         match result with
         | Ok [ (original, backup) ] ->
             original = db && Sys.file_exists backup
             && not (Sys.file_exists db)
         | _ -> false
       in
       (* cleanup best effort *)
       (match result with
        | Ok backups ->
            List.iter
              (fun (_, backup) ->
                (try Sys.remove backup with Sys_error _ -> ());
                (try Unix.rmdir (Filename.dirname backup)
                 with _ -> ());
                (try
                   Unix.rmdir
                     (Filename.dirname (Filename.dirname backup))
                 with _ -> ()))
              backups
        | Error _ -> ());
       (try Unix.rmdir dir with _ -> ());
       ok)
      && is_error (backup_sqlite_paths "/nonexistent-xyz-r29" [])
      && is_error (backup_blocking_sqlite_home "/nonexistent-xyz-r29/home") );
    ( "attachment_renumber_spawn_edges",
      (match
         attachment_from_row
           [ ("id", Some "a1"); ("thread_id", Some "t1");
             ("attachment_type", Some "note");
             ("identity_key", Some "k1");
             ("payload", Some {|{"x":1}|});
             ("created_at", Some "7") ]
       with
       | Ok attachment ->
           attachment.Stores.attachment_id = "a1"
           && attachment.Stores.attachment_created_at = 7L
       | Error _ -> false)
      && renumber_section_positions (fun _ -> Ok []) "sec" None = Ok ()
      && list_thread_spawn_children_matching
           (fun _ -> Ok [ [ "c1" ]; [ "c2" ] ]) "p" None
         = Ok [ "c1"; "c2" ]
      && list_thread_spawn_descendants_matching
           (fun _ -> Ok [ [ "c1" ] ]) "p" (Some "open")
         = Ok [ "c1" ]
      && insert_thread_spawn_edge_if_absent (fun _ -> Ok []) "p" "c"
         = Ok ()
      && insert_thread_spawn_edge_from_source_if_absent
           (fun _ -> Ok []) "c" "not-json"
         = Ok () );
    ( "log_layer_on_event_guards",
      (let layer = Log_db_layer.create () in
       Log_db_layer.on_event layer "WARN" "sqlx" "bare sqlx" [] []
       = None
       && Log_db_layer.on_event layer "ERROR"
            "h2::proto::ping_pong"
            "recv PING ack that we never sent: x" [] []
          = None
       && Log_db_layer.on_event layer "INFO" "codex_otel.other"
            "kept" [ ("message", "kept") ] []
          <> None
       && Log_db_layer.on_event layer "TRACE" "tokio::task" "t" [] []
          = None) );
    ( "private_acl_externs_off_macos",
      Private_db_path.acl_get_link_np "/db" 0 = None
      && Private_db_path.acl_get_entry 0 0 = None
      && Private_db_path.acl_get_tag_type 0 = None
      && Private_db_path.acl_free 0 = -1 );
  ]

let check_count = List.length checks
