(* State threads/projects runtime bodies (completeness round 24,
   2026-12-25). Upstream: codex-rs/state/src/runtime/threads.rs
   and runtime/projects.rs.

   Earlier rounds transcribed these surfaces as exact SQL plans
   (Codex_state_runtime_workers threads, Codex_state_runtime_
   record_stores projects) and as simplified bodies in
   Codex_state_db (whose upsert_thread is the projection writer,
   not the runtime upsert: it preserves title/name and overwrites
   recency/history_mode, where upstream runtime upsert is
   one-way paginated, recency-preserving and git/originator
   COALESCE). This module is the executable runtime: it runs
   those plans verbatim against the real state SQLite database
   through the Codex_state_db sqlite3-CLI engine (hex CAST
   literals, busy retry, foreign_keys on), so conflict arms,
   keyset pagination, index choice (EXPLAIN QUERY PLAN) and
   foreign-key rejection are the database's own semantics.

   The runtime handle carries upstream StateRuntime's two
   process-local timestamp high-water marks (updated_at /
   recency_at), restored from the stored maxima at init;
   allocation is Workers.allocate_thread_timestamp. Metadata is
   Db.thread_metadata plus the insert-only columns the Db record
   does not carry (section, section_position,
   section_entered_at, project_id, daybreak_enabled).

   Modelled deltas (engine, not semantics): async is its
   synchronous body -- concurrent upstream calls are sequential
   here, each statement still atomic in SQLite and multi-
   statement plans still one BEGIN IMMEDIATE script where the
   plan says so; check-then-write project methods run their
   checks and writes as separate statements in upstream order
   (only interleaving is not observed). A closed diagnostic-logs
   pool is a flag on the handle: delete fails before touching
   any state, preserving the retry graph, as upstream's closed
   pool does. UUID/clock minting matches upstream call sites
   (project id Uuid::now_v7, now_ms).

   ococ overlap registered only: ococ has no codex state
   threads/projects surface; the sqlite3-CLI child and
   hex-literal patterns are Codex_state_db's (ococ sqlite_store
   engine pattern), nothing else reused. *)

module Db = Codex_state_db
module Workers = Codex_state_runtime_workers
module Stores = Codex_state_runtime_record_stores
module Engine = Codex_state_goals_logs_queue_runtime
module J = Codex_json

type runtime = {
  rt_home : string;
  rt_provider : string;
  rt_updated_mark : int64 ref;
  rt_recency_mark : int64 ref;
  rt_logs_closed : bool ref;
}

type thread_section = {
  section_id : string;
  section_name : string option;
  section_appearance : string option;
}

type thread_metadata = {
  base : Db.thread_metadata;
  section : thread_section option;
  section_position : int64 option;
  section_entered_at_ms : int64 option;
  project_id : string option;
  daybreak_enabled : bool option;
}

let metadata_of_base base =
  {
    base;
    section = None;
    section_position = None;
    section_entered_at_ms = None;
    project_id = None;
    daybreak_enabled = None;
  }

let pinned_thread_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let pinned_thread_section_name = "Pinned"

let state_db runtime = Db.init_db ~codex_home:runtime.rt_home Db.Db_state

let with_state runtime f =
  match state_db runtime with Error e -> Error e | Ok db -> f db

let run_plan runtime plan =
  with_state runtime (fun db -> Engine.run_plan_rows db plan)

let run_statement runtime statement =
  with_state runtime (fun db -> Engine.run_statement_rows db statement)

let run_changes runtime plan =
  match plan.Stores.statements with
  | [ statement ] ->
      with_state runtime (fun db ->
          Engine.run_statement_changes db statement)
  | _ -> Error "run_changes: plan is not a single statement"

let run_unit runtime plan = run_plan runtime plan |> Result.map ignore

let run_bool runtime plan =
  run_changes runtime plan |> Result.map (fun n -> n > 0)

let cell = Db.cell_string
let cell_i64 = Db.cell_int64
let cell_i64_opt = Db.cell_int64_opt

let scalar_int runtime sql binds =
  match run_statement runtime (Stores.stmt sql binds) with
  | Ok ([ value ] :: _) -> Ok (cell_i64 value)
  | Ok _ -> Ok 0L
  | Error e -> Error e

(* StateRuntime::init: state/logs/goals/queue databases, then the
   independent updated/recency timestamp maxima seed the
   allocation high-water marks (0 when no rows). *)
let init ~codex_home ~provider =
  let kinds = [ Db.Db_state; Db.Db_logs; Db.Db_goals; Db.Db_queue ] in
  let rec init_all = function
    | [] -> Ok ()
    | kind :: rest -> (
        match Db.init_db ~codex_home kind with
        | Ok _ -> init_all rest
        | Error e -> Error e)
  in
  match init_all kinds with
  | Error e -> Error e
  | Ok () ->
      let runtime =
        {
          rt_home = codex_home;
          rt_provider = provider;
          rt_updated_mark = ref 0L;
          rt_recency_mark = ref 0L;
          rt_logs_closed = ref false;
        }
      in
      let maxima =
        run_statement runtime
          (Stores.stmt
             "SELECT COALESCE(MAX(updated_at_ms), 0), \
              COALESCE(MAX(recency_at_ms), 0) FROM threads"
             [])
      in
      (match maxima with
       | Ok ([ updated; recency ] :: _) ->
           runtime.rt_updated_mark := cell_i64 updated;
           runtime.rt_recency_mark := cell_i64 recency
       | _ -> ());
      Ok runtime

let close_diagnostic_logs runtime = runtime.rt_logs_closed := true

(* allocate_thread_timestamp over the handle's marks. *)
let allocate mark candidate_ms =
  let allocated, new_mark =
    Workers.allocate_thread_timestamp !mark candidate_ms
  in
  mark := new_mark;
  allocated

let allocate_thread_updated_at runtime candidate_ms =
  allocate runtime.rt_updated_mark candidate_ms

let allocate_thread_recency_at runtime candidate_ms =
  allocate runtime.rt_recency_mark candidate_ms

let secs_of_ms ms = Int64.div ms 1000L

(* epoch_millis_to_datetime: values older than 2020 read as
   milliseconds are legacy second-precision rows (saturating
   multiply upstream); the result must land inside chrono's
   DateTime range or row decoding fails. *)
let legacy_millis value =
  if value < 1_577_836_800_000L then
    if value > Int64.div Int64.max_int 1000L then Int64.max_int
    else if value < Int64.div Int64.min_int 1000L then Int64.min_int
    else Int64.mul value 1000L
  else value

let millis_in_chrono_range millis =
  millis >= -8_334_601_228_800_000L && millis <= 8_210_266_876_799_999L

let epoch_millis_error value =
  if millis_in_chrono_range (legacy_millis value) then None
  else Some (Printf.sprintf "invalid unix timestamp millis: %Ld" value)

(* ThreadRow -> ThreadMetadata timestamp decoding (created /
   updated / recency millis, archived_at seconds, section entry
   millis): the first out-of-range value is the decode error. *)
let row_timestamp_error row =
  let get index =
    match List.nth_opt row index with Some value -> value | None -> None
  in
  let millis_error index =
    match get index with
    | Some _ -> epoch_millis_error (cell_i64 (get index))
    | None -> None
  in
  let archived_error =
    match cell_i64_opt (get 27) with
    | Some seconds
      when seconds < -8_334_601_228_800L
           || seconds > 8_210_266_876_799L ->
        Some (Printf.sprintf "invalid unix timestamp seconds: %Ld" seconds)
    | _ -> None
  in
  List.find_map
    (fun error -> error)
    [ millis_error 3; millis_error 4; millis_error 5; archived_error;
      millis_error 32 ]

(* ---------- metadata binds / row decoding ---------- *)

let metadata_preview (base : Db.thread_metadata) =
  match base.preview with
  | Some preview -> preview
  | None -> Option.value base.first_user_message ~default:""

(* Binds in Workers.thread_insert_columns order; updated/recency
   pre-allocated by the caller, memory_mode is the creation mode
   (insert-if-absent pins 'enabled' upstream). *)
let metadata_binds metadata ~updated_at_ms ~recency_at_ms ~memory_mode :
    Workers.thread_metadata_binds =
  let base = metadata.base in
  let text s = Stores.Bind_text s in
  let text_opt s = Stores.Bind_text_opt s in
  let int n = Stores.Bind_int n in
  let int_opt n = Stores.Bind_int_opt n in
  {
    Workers.id = base.id;
    Workers.source = base.source;
    Workers.binds =
      [
        text base.id;
        text base.rollout_path;
        int base.created_at;
        int (secs_of_ms updated_at_ms);
        int (secs_of_ms recency_at_ms);
        int base.created_at_ms;
        int updated_at_ms;
        int recency_at_ms;
        text base.source;
        text_opt base.originator;
        text_opt base.creator_user_id;
        text_opt base.creator_account_id;
        text base.history_mode;
        text_opt base.thread_source;
        text_opt base.agent_nickname;
        text_opt base.agent_role;
        text_opt base.agent_path;
        text base.model_provider;
        text_opt base.model;
        text_opt base.reasoning_effort;
        text base.cwd;
        text (Option.value base.cli_version ~default:"");
        text base.title;
        text_opt base.name;
        text (metadata_preview base);
        text base.sandbox_policy;
        text base.approval_mode;
        int base.tokens_used;
        text (Option.value base.first_user_message ~default:"");
        Stores.Bind_bool (base.archived_at <> None);
        int_opt base.archived_at;
        text_opt
          (Option.map (fun section -> section.section_id) metadata.section);
        int_opt metadata.section_position;
        int_opt metadata.section_entered_at_ms;
        text_opt base.git_sha;
        text_opt base.git_branch;
        text_opt base.git_origin_url;
        text memory_mode;
        text_opt metadata.project_id;
        int_opt
          (Option.map (fun enabled -> if enabled then 1L else 0L)
             metadata.daybreak_enabled);
        text_opt base.attached_thread_parent_id;
      ];
  }

(* ThreadRow column order is Workers.thread_select_columns (38),
   plus parent_thread_id on relation listings. *)
let metadata_of_row row =
  let get index =
    match List.nth_opt row index with Some value -> value | None -> None
  in
  let get_str index = Option.value (get index) ~default:"" in
  let empty_none = function Some "" | None -> None | value -> value in
  let created_ms = legacy_millis (cell_i64 (get 3)) in
  let updated_ms = legacy_millis (cell_i64 (get 4)) in
  let recency_ms = legacy_millis (cell_i64 (get 5)) in
  let archived_at = cell_i64_opt (get 27) in
  {
    base =
      {
        Db.id = get_str 0;
        Db.rollout_path = get_str 2;
        Db.created_at = secs_of_ms created_ms;
        Db.updated_at = secs_of_ms updated_ms;
        Db.recency_at = secs_of_ms recency_ms;
        Db.created_at_ms = created_ms;
        Db.updated_at_ms = updated_ms;
        Db.recency_at_ms = recency_ms;
        Db.source = get_str 6;
        Db.history_mode =
          (match get 10 with Some mode when mode <> "" -> mode | _ -> "legacy");
        Db.thread_source = empty_none (get 11);
        Db.agent_nickname = get 12;
        Db.agent_role = get 13;
        Db.agent_path = get 14;
        Db.originator = get 7;
        Db.creator_user_id = get 8;
        Db.creator_account_id = get 9;
        Db.attached_thread_parent_id = get 1;
        Db.model_provider = get_str 15;
        Db.model = get 16;
        Db.reasoning_effort = get 17;
        Db.cwd = get_str 18;
        Db.title = get_str 20;
        Db.name = get 21;
        Db.sandbox_policy = get_str 23;
        Db.approval_mode = get_str 24;
        Db.tokens_used = cell_i64 (get 25);
        Db.has_user_event = get_str 26 <> "";
        Db.archived = archived_at <> None;
        Db.archived_at = archived_at;
        Db.first_user_message = empty_none (get 26);
        Db.preview = empty_none (get 22);
        Db.cli_version = empty_none (get 19);
        Db.memory_mode = None;
        Db.git_sha = get 35;
        Db.git_branch = get 36;
        Db.git_origin_url = get 37;
      };
    section =
      (match get 28 with
       | None -> None
       | Some id ->
           Some
             {
               section_id = id;
               section_name = get 29;
               section_appearance = get 30;
             });
    section_position = cell_i64_opt (get 31);
    section_entered_at_ms = cell_i64_opt (get 32);
    project_id = get 33;
    daybreak_enabled =
      (match get 34 with
       | Some "1" -> Some true
       | Some _ -> Some false
       | None -> None);
  }

let get_thread runtime id =
  match run_plan runtime (Workers.get_thread_plan id) with
  | Ok (row :: _) -> (
      match row_timestamp_error row with
      | Some e -> Error e
      | None -> Ok (Some (metadata_of_row row)))
  | Ok [] -> Ok None
  | Error e -> Error e

let mark_thread_paginated runtime thread_id legacy_name =
  run_bool runtime (Workers.mark_thread_paginated_plan thread_id legacy_name)

let get_thread_memory_mode runtime id =
  match run_plan runtime (Workers.get_thread_memory_mode_plan id) with
  | Ok ([ mode ] :: _) -> Ok mode
  | Ok _ -> Ok None
  | Error e -> Error e

let set_thread_memory_mode runtime thread_id memory_mode =
  run_bool runtime
    (Workers.set_thread_memory_mode_plan thread_id memory_mode)

let set_thread_preview_if_empty runtime thread_id preview =
  match Workers.set_thread_preview_if_empty_plan thread_id preview with
  | None -> Ok false
  | Some plan -> run_bool runtime plan

let list_attached_thread_ids runtime parent =
  match run_plan runtime (Workers.list_attached_thread_ids_plan parent) with
  | Ok rows ->
      Ok
        (List.filter_map
           (function [ Some id ] -> Some id | _ -> None)
           rows)
  | Error e -> Error e

(* ---------- spawn edges ---------- *)

let upsert_thread_spawn_edge runtime ~parent_thread_id ~child_thread_id
    ~status =
  run_unit runtime
    (Workers.upsert_thread_spawn_edge_plan parent_thread_id child_thread_id
       status)

let set_thread_spawn_edge_status runtime child_thread_id status =
  run_unit runtime
    (Workers.set_thread_spawn_edge_status_plan child_thread_id status)

let spawn_ids runtime plan =
  match run_plan runtime plan with
  | Ok rows ->
      Ok
        (List.filter_map
           (function [ Some id ] -> Some id | _ -> None)
           rows)
  | Error e -> Error e

let list_thread_spawn_children runtime parent =
  spawn_ids runtime (Workers.list_thread_spawn_children_plan parent None)

let list_thread_spawn_children_with_status runtime parent status =
  spawn_ids runtime
    (Workers.list_thread_spawn_children_with_status_plan parent status)

let list_thread_spawn_descendants runtime root =
  spawn_ids runtime (Workers.list_thread_spawn_descendants_plan root None)

let list_thread_spawn_descendants_with_status runtime root status =
  spawn_ids runtime
    (Workers.list_thread_spawn_descendants_with_status_plan root status)

let insert_spawn_edge_from_source runtime metadata =
  match
    Workers.insert_thread_spawn_edge_from_source_if_absent_plan
      metadata.base.id metadata.base.source
  with
  | None -> Ok ()
  | Some plan -> run_unit runtime plan

let find_rollout_path_by_id runtime id archived_only =
  match run_plan runtime (Workers.find_rollout_path_by_id_plan id archived_only) with
  | Ok ([ path ] :: _) -> Ok path
  | Ok _ -> Ok None
  | Error e -> Error e

let replace_rollout_path_if_current runtime id ~expected ~replacement =
  run_changes runtime
    (Workers.replace_rollout_path_if_current_plan id expected replacement)
  |> Result.map (fun n -> n = 1)

(* ---------- listing ---------- *)

type thread_filter_options = Workers.thread_filter_options
type thread_relation_filter = Workers.thread_relation_filter
type thread_anchor = Workers.thread_anchor

type threads_page = {
  page_items : thread_metadata list;
  page_parent_thread_ids : (string * string) list;
  page_next_anchor : thread_anchor option;
  page_num_scanned_rows : int;
}

let default_filter_options =
  {
    Workers.included_thread_ids = None;
    Workers.archived_only = false;
    Workers.allowed_sources = [];
    Workers.model_providers = None;
    Workers.cwd_filters = None;
    Workers.section = None;
    Workers.project_id = None;
    Workers.anchor = None;
    Workers.sort_key = Workers.Sort_updated_at;
    Workers.sort_direction = Workers.Sort_desc;
    Workers.search_term = None;
  }

let anchor_from_item metadata sort_key =
  let base = metadata.base in
  let ts =
    match sort_key with
    | Workers.Sort_created_at -> Some base.created_at_ms
    | Workers.Sort_updated_at -> Some base.updated_at_ms
    | Workers.Sort_recency_at -> Some base.recency_at_ms
    | Workers.Sort_section_position -> metadata.section_position
  in
  Option.map
    (fun ts ->
      { Workers.anchor_ts_millis = ts; Workers.anchor_id = Some base.id })
    ts

let list_threads_matching runtime ~page_size options relation_filter =
  let statement =
    Workers.push_list_threads_query options relation_filter (page_size + 1)
  in
  match run_statement runtime statement with
  | Error e -> Error e
  | Ok rows -> (
      match List.find_map row_timestamp_error rows with
      | Some e -> Error e
      | None ->
      let items =
        List.map
          (fun row ->
            let parent =
              if relation_filter = None then None
              else
                match List.nth_opt row 38 with
                | Some parent -> parent
                | None -> None
            in
            (metadata_of_row row, parent))
          rows
      in
      let kept, scanned, overflow =
        Workers.fold_threads_page ~page_size items
      in
      let next_anchor =
        if overflow then
          match List.rev kept with
          | (last, _) :: _ -> anchor_from_item last options.Workers.sort_key
          | [] -> None
        else None
      in
      Ok
        {
          page_items = List.map fst kept;
          page_parent_thread_ids =
            (if relation_filter = None then []
             else
               List.filter_map
                 (fun (metadata, parent) ->
                   Option.map (fun parent -> (metadata.base.id, parent)) parent)
                 kept);
          page_next_anchor = next_anchor;
          page_num_scanned_rows = scanned;
        })

let list_threads runtime ~page_size options =
  list_threads_matching runtime ~page_size options None

let list_threads_by_relation runtime ~page_size relation_filter options =
  list_threads_matching runtime ~page_size options (Some relation_filter)

let list_threads_by_parent runtime ~page_size parent options =
  list_threads_by_relation runtime ~page_size
    (Workers.Direct_children_of parent) options

let find_thread_by_exact_title runtime ~title ~allowed_sources
    ~model_providers ~archived_only ~cwd =
  match
    run_plan runtime
      (Workers.find_thread_by_exact_title_plan ~title ~allowed_sources
         ~model_providers ~archived_only ~cwd)
  with
  | Ok (row :: _) -> (
      match row_timestamp_error row with
      | Some e -> Error e
      | None -> Ok (Some (metadata_of_row row)))
  | Ok [] -> Ok None
  | Error e -> Error e

let list_thread_ids runtime ~limit ~anchor ~sort_key ~allowed_sources
    ~model_providers ~archived_only =
  spawn_ids runtime
    (Workers.list_thread_ids_plan ~limit ~anchor ~sort_key ~allowed_sources
       ~model_providers ~archived_only)

(* EXPLAIN QUERY PLAN through the CLI engine: .explain off
   disables the CLI's tree formatting so rows arrive in quote
   mode like any other query (detail is column 3). *)
let run_explain runtime statement =
  let explain =
    {
      statement with
      Stores.sql = "EXPLAIN QUERY PLAN " ^ statement.Stores.sql;
    }
  in
  with_state runtime (fun db ->
      match
        Engine.run_script_rows db
          (".explain off\n.mode quote\n"
           ^ Stores.render_statement explain
           ^ ";\n")
      with
      | Ok rows ->
          Ok
            (List.filter_map
               (fun row ->
                 match List.nth_opt row 3 with
                 | Some (Some detail) -> Some detail
                 | _ -> None)
               rows)
      | Error e -> Error e)

(* EXPLAIN QUERY PLAN detail column for the exact list statement
   (the index-choice assertions upstream makes). *)
let explain_list_threads runtime options relation_filter limit =
  run_explain runtime
    (Workers.push_list_threads_query options relation_filter limit)

(* ---------- upsert / insert / touches ---------- *)

(* upsert_thread_metadata: observed recency allocated first, then
   updated, then the insert recency; spawn edge from source
   inserted if absent after the upsert. *)
let upsert_thread_metadata runtime metadata ~creation_memory_mode
    ~memory_mode ~recency_at_ms =
  let recency_at_ms =
    Option.map (allocate_thread_recency_at runtime) recency_at_ms
  in
  let updated_at_ms =
    allocate_thread_updated_at runtime metadata.base.updated_at_ms
  in
  let insert_recency_at_ms =
    allocate_thread_recency_at runtime metadata.base.recency_at_ms
  in
  let binds =
    metadata_binds metadata ~updated_at_ms
      ~recency_at_ms:insert_recency_at_ms
      ~memory_mode:(Option.value creation_memory_mode ~default:"enabled")
  in
  let plan =
    Workers.upsert_thread_metadata_plan binds
      ~recency_at_seconds:(Option.map secs_of_ms recency_at_ms)
      ~recency_at_millis:recency_at_ms ~memory_mode
  in
  match run_unit runtime plan with
  | Error e -> Error e
  | Ok () -> insert_spawn_edge_from_source runtime metadata

let upsert_thread runtime metadata =
  upsert_thread_metadata runtime metadata ~creation_memory_mode:None
    ~memory_mode:None ~recency_at_ms:None

let upsert_thread_with_creation_memory_mode runtime metadata
    creation_memory_mode =
  upsert_thread_metadata runtime metadata ~creation_memory_mode
    ~memory_mode:None ~recency_at_ms:None

let upsert_thread_with_observed_metadata runtime metadata ~memory_mode
    ~recency_at_ms =
  upsert_thread_metadata runtime metadata
    ~creation_memory_mode:memory_mode ~memory_mode ~recency_at_ms

let insert_thread_if_absent runtime metadata =
  let updated_at_ms =
    allocate_thread_updated_at runtime metadata.base.updated_at_ms
  in
  let recency_at_ms =
    allocate_thread_recency_at runtime metadata.base.recency_at_ms
  in
  let binds =
    metadata_binds metadata ~updated_at_ms ~recency_at_ms
      ~memory_mode:"enabled"
  in
  match run_bool runtime (Workers.insert_thread_if_absent_plan binds) with
  | Error e -> Error e
  | Ok inserted -> (
      match insert_spawn_edge_from_source runtime metadata with
      | Ok () -> Ok inserted
      | Error e -> Error e)

let set_thread_daybreak_enabled runtime thread_id enabled =
  run_bool runtime
    (Workers.set_thread_daybreak_enabled_plan thread_id enabled)

let update_thread_title runtime thread_id title =
  run_bool runtime (Workers.update_thread_title_plan thread_id title)

let update_thread_name runtime thread_id name =
  run_bool runtime (Workers.update_thread_name_plan thread_id name)

let touch_thread_updated_at runtime thread_id updated_at_ms =
  let updated_at_ms = allocate_thread_updated_at runtime updated_at_ms in
  run_bool runtime
    (Workers.touch_thread_updated_at_plan thread_id
       ~updated_at_seconds:(secs_of_ms updated_at_ms)
       ~updated_at_millis:updated_at_ms)

let update_thread_token_usage runtime metadata ~updated_at_ms ~total_tokens =
  let updated_at_ms = allocate_thread_updated_at runtime updated_at_ms in
  run_bool runtime
    (Workers.update_thread_token_usage_plan ~thread_id:metadata.base.id
       ~source:metadata.base.source
       ~updated_at_seconds:(secs_of_ms updated_at_ms)
       ~updated_at_millis:updated_at_ms total_tokens)

let touch_thread_recency_at runtime thread_id recency_at_ms =
  let recency_at_ms = allocate_thread_recency_at runtime recency_at_ms in
  run_bool runtime
    (Workers.touch_thread_recency_at_plan thread_id
       ~recency_at_seconds:(secs_of_ms recency_at_ms)
       ~recency_at_millis:recency_at_ms)

let apply_allocated_thread_recency_at runtime thread_id recency_at_ms =
  run_bool runtime
    (Workers.apply_allocated_thread_recency_at_plan thread_id
       ~recency_at_seconds:(secs_of_ms recency_at_ms)
       ~recency_at_millis:recency_at_ms)

let update_thread_git_info runtime thread_id ~git_sha ~git_branch
    ~git_origin_url =
  run_bool runtime
    (Workers.update_thread_git_info_plan thread_id git_sha git_branch
       git_origin_url)

(* apply_rollout_items: existing row is the fold base (seed keeps
   only its rollout path), git info prefers existing, updated_at
   from the override or the rollout file mtime, creation memory
   mode only for a new row, then the session_meta memory mode
   (latest wins) is written through its setter. *)
let extract_memory_mode items =
  List.rev items
  |> List.find_map (function
       | Codex_rollout.Item_session_meta line -> line.meta.memory_mode
       | _ -> None)

let file_mtime_ms path =
  try
    Some
      (Int64.of_float ((Unix.stat path).Unix.st_mtime *. 1000.0))
  with _ -> None

let apply_rollout_items runtime seed items ~new_thread_memory_mode
    ~updated_at_override_ms =
  if items = [] then Ok ()
  else
    match get_thread runtime seed.base.id with
    | Error e -> Error e
    | Ok existing ->
        let base_metadata =
          match existing with
          | Some existing ->
              {
                existing with
                base =
                  { existing.base with rollout_path = seed.base.rollout_path };
              }
          | None -> seed
        in
        let folded_base =
          List.fold_left
            (Db.apply_rollout_item ~default_provider:runtime.rt_provider)
            base_metadata.base items
        in
        let folded_base =
          match existing with
          | Some existing ->
              Db.prefer_existing_git_info folded_base existing.base
          | None -> folded_base
        in
        let updated_at_ms =
          match updated_at_override_ms with
          | Some _ as override -> override
          | None -> file_mtime_ms folded_base.rollout_path
        in
        let folded_base =
          match updated_at_ms with
          | Some ms ->
              {
                folded_base with
                updated_at = secs_of_ms ms;
                updated_at_ms = ms;
              }
          | None -> folded_base
        in
        let metadata = { base_metadata with base = folded_base } in
        let upsert_result =
          if existing = None then
            upsert_thread_with_creation_memory_mode runtime metadata
              new_thread_memory_mode
          else upsert_thread runtime metadata
        in
        (match upsert_result with
         | Error e -> Error e
         | Ok () -> (
             match extract_memory_mode items with
             | None -> Ok ()
             | Some memory_mode ->
                 set_thread_memory_mode runtime seed.base.id memory_mode
                 |> Result.map ignore))

let repair_archived_rollout runtime selected ~archived_path =
  run_unit runtime
    (Workers.repair_archived_rollout_plan ~thread_id:selected.base.id
       ~rollout_path:selected.base.rollout_path ~archived_path)

let mark_archived runtime thread_id ~rollout_path ~archived_at =
  match get_thread runtime thread_id with
  | Error e -> Error e
  | Ok None -> Ok ()
  | Ok (Some metadata) ->
      let base =
        {
          metadata.base with
          archived = true;
          archived_at = Some archived_at;
          rollout_path;
        }
      in
      let base =
        match file_mtime_ms rollout_path with
        | Some ms ->
            { base with updated_at = secs_of_ms ms; updated_at_ms = ms }
        | None -> base
      in
      upsert_thread runtime { metadata with base }

let mark_unarchived runtime thread_id ~rollout_path =
  match get_thread runtime thread_id with
  | Error e -> Error e
  | Ok None -> Ok ()
  | Ok (Some metadata) ->
      let base =
        {
          metadata.base with
          archived = false;
          archived_at = None;
          rollout_path;
        }
      in
      let base =
        match file_mtime_ms rollout_path with
        | Some ms ->
            { base with updated_at = secs_of_ms ms; updated_at_ms = ms }
        | None -> base
      in
      upsert_thread runtime { metadata with base }

let has_thread_deletion_state runtime id =
  match run_plan runtime (Workers.has_thread_deletion_state_plan id) with
  | Ok ([ value ] :: _) -> Ok (cell value = "1")
  | Ok _ -> Ok false
  | Error e -> Error e

(* delete_threads_strict ordering lives in the goals/logs/queue
   runtime; a closed diagnostic-logs pool fails first, before
   any associated state is touched. *)
let delete_threads_strict runtime thread_ids =
  if thread_ids <> [] && !(runtime.rt_logs_closed) then
    Error "pool closed"
  else
    Engine.delete_threads_strict ~codex_home:runtime.rt_home thread_ids

let delete_thread runtime thread_id =
  delete_threads_strict runtime [ thread_id ]

(* ---------- projects (runtime/projects.rs) ---------- *)

type project = Stores.project
type project_sort_key = Stores.project_sort_key
type sort_direction = Stores.sort_direction

type projects_page = {
  projects : project list;
  next_cursor : string option;
}

type created_project = { created_project : project; created : bool }

let project_of_row row roots =
  let get index =
    match List.nth_opt row index with Some value -> value | None -> None
  in
  let metadata =
    match get 2 with
    | Some json -> (
        match J.of_string_result json with
        | Ok (J.Object fields) ->
            List.filter_map
              (function
                | key, J.String value -> Some (key, value) | _ -> None)
              fields
            |> List.sort (fun (a, _) (b, _) -> String.compare a b)
        | _ -> [])
    | None -> []
  in
  {
    Stores.project_id = cell (get 0);
    Stores.project_name = cell (get 1);
    Stores.project_roots = roots;
    Stores.project_metadata = metadata;
    Stores.project_position = cell_i64 (get 3);
    Stores.project_created_at_ms = cell_i64 (get 4);
    Stores.project_updated_at_ms = cell_i64 (get 5);
    Stores.project_recency_at_ms = cell_i64_opt (get 6);
  }

let project_roots runtime project_id =
  match
    run_statement runtime
      (Stores.stmt
         "SELECT path FROM project_roots WHERE project_id = ? ORDER BY \
          position ASC"
         [ Stores.Bind_text project_id ])
  with
  | Ok rows ->
      Ok
        (List.filter_map
           (function
             | [ Some path ] -> Some { Stores.root_path = path } | _ -> None)
           rows)
  | Error e -> Error e

let project_row runtime project_id =
  match
    run_statement runtime
      (Stores.stmt (Stores.project_select ^ " WHERE id = ?")
         [ Stores.Bind_text project_id ])
  with
  | Ok (row :: _) -> Ok (Some row)
  | Ok [] -> Ok None
  | Error e -> Error e

let get_project runtime id =
  match project_row runtime id with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some row) -> (
      match project_roots runtime id with
      | Ok roots -> Ok (Some (project_of_row row roots))
      | Error e -> Error e)

let thread_has_project runtime thread_id staged_project_id =
  match run_plan runtime (Stores.thread_has_project_plan thread_id staged_project_id) with
  | Ok ([ value ] :: _) -> Ok (cell value = "1")
  | Ok _ -> Ok false
  | Error e -> Error e

let set_thread_project runtime thread_id project_id =
  let project_exists =
    match project_id with
    | None -> Ok true
    | Some id ->
        scalar_int runtime "SELECT COUNT(*) FROM projects WHERE id = ?"
          [ Stores.Bind_text id ]
        |> Result.map (fun count -> count > 0L)
  in
  match project_exists with
  | Error e -> Error e
  | Ok project_exists -> (
      match
        run_statement runtime
          (Stores.stmt "SELECT project_id FROM threads WHERE id = ?"
             [ Stores.Bind_text thread_id ])
      with
      | Error e -> Error e
      | Ok rows ->
          let previous =
            match rows with [ previous ] :: _ -> Some previous | _ -> None
          in
          (match
             Stores.set_thread_project_decision ~project_exists ~previous
               ~project_id
           with
           | Stores.Set_project_missing_project id ->
               Error ("project not found: " ^ id)
           | Stores.Set_project_missing_thread -> Ok None
           | Stores.Set_project_previous previous ->
               if previous = project_id then Ok (Some previous)
               else
                 run_unit runtime
                   (Stores.plan Stores.Immediate
                      [
                        Stores.stmt
                          "UPDATE threads SET project_id = ? WHERE id = ?"
                          [
                            Stores.Bind_text_opt project_id;
                            Stores.Bind_text thread_id;
                          ];
                      ])
                 |> Result.map (fun () -> Some previous)))

let list_projects runtime ~cursor ~limit ~sort_key ~sort_direction =
  match Stores.project_list_query cursor limit sort_key sort_direction with
  | Error e -> Error e
  | Ok plan -> (
      match run_plan runtime plan with
      | Error e -> Error e
      | Ok rows ->
          let folded_input =
            List.map
              (fun row ->
                let root_path =
                  match List.nth_opt row 7 with
                  | Some root -> root
                  | None -> None
                in
                (project_of_row row [], root_path))
              rows
          in
          let projects, next_cursor =
            Stores.fold_project_rows folded_input limit sort_key
              sort_direction
          in
          Ok { projects; next_cursor })

let explain_project_list runtime ~cursor ~limit ~sort_key ~sort_direction =
  match Stores.project_list_query cursor limit sort_key sort_direction with
  | Error e -> Error e
  | Ok plan -> (
      match plan.Stores.statements with
      | [ statement ] -> run_explain runtime statement
      | _ -> Error "explain_project_list: plan is not a single statement")

let project_id_for_idempotency_key runtime idempotency_key =
  match
    run_statement runtime
      (Stores.stmt
         "SELECT project_id FROM project_idempotency_keys WHERE key = ?"
         [ Stores.Bind_text idempotency_key ])
  with
  | Ok ([ Some project_id ] :: _) -> Ok (Some project_id)
  | Ok _ -> Ok None
  | Error e -> Error e

let get_project_by_idempotency_key runtime idempotency_key =
  match project_id_for_idempotency_key runtime idempotency_key with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some project_id) -> (
      match get_project runtime project_id with
      | Ok (Some project) -> Ok (Some project)
      | Ok None ->
          Error (Stores.project_idempotency_deleted_error idempotency_key)
      | Error e -> Error e)

let create_project runtime ~name ~roots ~metadata ~thread_ids
    ~idempotency_key =
  match project_id_for_idempotency_key runtime idempotency_key with
  | Error e -> Error e
  | Ok (Some existing_id) -> (
      match get_project runtime existing_id with
      | Ok (Some project) -> Ok { created_project = project; created = false }
      | Ok None ->
          Error (Stores.project_idempotency_deleted_error idempotency_key)
      | Error e -> Error e)
  | Ok None -> (
      let rec check_threads = function
        | [] -> Ok ()
        | thread_id :: rest -> (
            match
              scalar_int runtime "SELECT COUNT(*) FROM threads WHERE id = ?"
                [ Stores.Bind_text thread_id ]
            with
            | Ok 0L -> Error ("thread not found: " ^ thread_id)
            | Ok _ -> check_threads rest
            | Error e -> Error e)
      in
      match check_threads thread_ids with
      | Error e -> Error e
      | Ok () -> (
          match
            run_statement runtime
              (Stores.stmt "SELECT MAX(position) FROM projects" [])
          with
          | Error e -> Error e
          | Ok rows ->
              let max_position =
                match rows with
                | [ value ] :: _ -> cell_i64_opt value
                | _ -> None
              in
              (match Stores.create_project_position max_position with
               | Error e -> Error e
               | Ok position ->
                   let id = Codex_ids.new_uuid_v7 () in
                   let now_ms = Db.now_ms () in
                   let plan =
                     Stores.create_project_plan ~id ~name ~roots ~metadata
                       ~thread_ids ~idempotency_key ~position ~now_ms
                   in
                   (match run_unit runtime plan with
                    | Error e -> Error e
                    | Ok () -> (
                        match project_row runtime id with
                        | Ok (Some row) ->
                            Ok
                              {
                                created_project = project_of_row row roots;
                                created = true;
                              }
                        | Ok None -> Error "project missing after create"
                        | Error e -> Error e)))))

let update_project runtime id ~name ~roots ~metadata =
  match get_project runtime id with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some current) -> (
      match Stores.update_project_decision current name roots metadata with
      | None -> Ok (Some (current, false))
      | Some (next_name, next_roots, next_metadata) ->
          let now_ms = Db.now_ms () in
          let plan =
            Stores.update_project_plan current next_name next_roots
              next_metadata now_ms
          in
          (match run_unit runtime plan with
           | Error e -> Error e
           | Ok () ->
               Ok
                 (Some
                    ( {
                        current with
                        Stores.project_name = next_name;
                        Stores.project_roots = next_roots;
                        Stores.project_metadata = next_metadata;
                        Stores.project_updated_at_ms = now_ms;
                      },
                      true ))))

let move_project runtime project_id before_project_id =
  match
    run_statement runtime
      (Stores.stmt
         "SELECT id FROM projects ORDER BY position ASC, id ASC" [])
  with
  | Error e -> Error e
  | Ok rows -> (
      let project_ids =
        List.filter_map (function [ Some id ] -> Some id | _ -> None) rows
      in
      match Stores.move_project_order project_ids project_id before_project_id with
      | Error e -> Error e
      | Ok None -> Ok None
      | Ok (Some (false, _)) -> Ok (Some false)
      | Ok (Some (true, reordered)) ->
          run_unit runtime
            (Stores.move_project_plan reordered project_id (Db.now_ms ()))
          |> Result.map (fun () -> Some true))

let delete_project runtime id =
  match
    scalar_int runtime "SELECT COUNT(*) FROM projects WHERE id = ?"
      [ Stores.Bind_text id ]
  with
  | Error e -> Error e
  | Ok 0L -> Ok None
  | Ok _ -> (
      let thread_ids archived =
        run_statement runtime
          (Stores.stmt
             (Printf.sprintf
                "SELECT id FROM threads WHERE project_id = ? AND archived \
                 = %d ORDER BY id ASC"
                archived)
             [ Stores.Bind_text id ])
        |> Result.map (fun rows ->
               List.filter_map
                 (function [ Some id ] -> Some id | _ -> None)
                 rows)
      in
      match (thread_ids 0, thread_ids 1) with
      | Ok active, Ok archived -> (
          let plan =
            Stores.plan Stores.Immediate
              [
                Stores.stmt
                  "UPDATE threads SET project_id = NULL WHERE project_id \
                   = ?"
                  [ Stores.Bind_text id ];
                Stores.stmt "DELETE FROM projects WHERE id = ?"
                  [ Stores.Bind_text id ];
              ]
          in
          match run_unit runtime plan with
          | Ok () -> Ok (Some (active, archived))
          | Error e -> Error e)
      | Error e, _ | _, Error e -> Error e)
