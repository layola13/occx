(* State runtime worker bodies (T2 protocol; transcription only).
   Upstream: codex-rs/state/src/runtime/{goals,logs,threads,
   memories}.rs worker methods earlier rounds named/registered or
   approximated live in Codex_state_db, here given exact plan bodies
   under upstream names: goals get/replace-snapshot/deferral
   has+clear/replace/insert/update (all four status/budget arms)/
   pause/usage-limit/update-active-status/delete/account usage
   (four GoalAccountingMode filters) + status_after_budget_limit;
   logs insert batch + prune_logs_after_insert (thread, threadless
   process, threadless null-process partitions, caps 10MiB/1000) +
   query_logs/max_log_id push_log_filters/push_like_filters +
   feedback logs CTE + format_feedback_log_line; threads get_thread,
   mark_thread_paginated, memory-mode get/set, preview-if-empty,
   attached ids, spawn edge upsert/status/children/descendants
   (recursive CTE)/insert-if-absent (+from-source), rollout path
   find/replace-if-current, insert_thread_if_absent, daybreak/title/
   name setters, touch updated/recency, apply allocated recency,
   token usage guard, allocate_thread_timestamp high-water
   arithmetic, git info CASE update, upsert_thread_metadata
   conflict arms, repair_archived_rollout, mark archived/unarchived
   decisions, has_thread_deletion_state, delete_threads_strict
   ordering; memories clear/usage/source-needs-update/startup claim
   scan bounds + constants (claim/mark/selection live bodies remain
   Codex_state_db, referenced not duplicated).
   Representation: Codex_state_runtime_record_stores plan/statement/
   bind shapes; exact SQL + ordered binds + decision arithmetic,
   transaction kind recorded, UUID/clock injected. Reuse (copy-style,
   no ocaml_opencode_lib dependency): record-stores plan rendering,
   Codex_state_db goal status spellings/guardian title/memory
   constants, Codex_json shape (ococ lib/json.ml). Copy-first: SQL,
   caps, filters, status spellings verbatim (values in code only). *)
module Db = Codex_state_db
module Stores = Codex_state_runtime_record_stores
type bind = Stores.bind
type statement = Stores.statement
type plan = Stores.plan
let stmt = Stores.stmt
let plan = Stores.plan
let text s = Stores.Bind_text s
let text_opt s = Stores.Bind_text_opt s
let int n = Stores.Bind_int n
let int_opt n = Stores.Bind_int_opt n
let bool b = Stores.Bind_bool b
let in_placeholders = Stores.in_placeholders
let trim s =
  let n = String.length s in
  let sp c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let i = ref 0 in
  while !i < n && sp s.[!i] do incr i done;
  let j = ref (n - 1) in
  while !j >= !i && sp s.[!j] do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* ---------- goals (runtime/goals.rs) ---------- *)
let goal_columns =
  "thread_id, goal_id, objective, status, token_budget, tokens_used, \
   time_used_seconds, created_at_ms, updated_at_ms"
let status_after_budget_limit status tokens_used token_budget =
  if
    status = "active"
    && (match token_budget with
        | Some budget -> tokens_used >= budget
        | None -> false)
  then "budget_limited"
  else status
let get_thread_goal_plan thread_id =
  plan Stores.Read_only
    [ stmt
        ("SELECT " ^ goal_columns
         ^ " FROM thread_goals WHERE thread_id = ?")
        [ text thread_id ] ]
let replace_thread_goal_snapshot_plan ~thread_id ~goal_id ~objective
    ~status ~token_budget ~tokens_used ~time_used_seconds ~created_at_ms
    ~updated_at_ms =
  plan Stores.Immediate
    [ stmt
        ("INSERT INTO thread_goals (" ^ goal_columns
         ^ ") VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(thread_id) \
            DO UPDATE SET goal_id = excluded.goal_id, objective = \
            excluded.objective, status = excluded.status, token_budget \
            = excluded.token_budget, tokens_used = \
            excluded.tokens_used, time_used_seconds = \
            excluded.time_used_seconds, created_at_ms = \
            excluded.created_at_ms, updated_at_ms = \
            excluded.updated_at_ms")
        [ text thread_id; text goal_id; text objective; text status;
          int_opt token_budget; int tokens_used; int time_used_seconds;
          int created_at_ms; int updated_at_ms ];
      stmt
        "INSERT INTO thread_goal_continuation_deferrals (thread_id) \
         VALUES (?) ON CONFLICT(thread_id) DO NOTHING"
        [ text thread_id ] ]
let has_thread_goal_continuation_deferral_plan thread_id =
  plan Stores.Read_only
    [ stmt
        "SELECT EXISTS( SELECT 1 FROM \
         thread_goal_continuation_deferrals WHERE thread_id = ? )"
        [ text thread_id ] ]
let clear_thread_goal_continuation_deferral_plan thread_id =
  plan Stores.Pool_write
    [ stmt
        "DELETE FROM thread_goal_continuation_deferrals WHERE \
         thread_id = ?"
        [ text thread_id ] ]
(* replace (unconditional) vs insert (only over a complete goal);
   both mint goal_id/now injected and apply the budget limit at
   zero usage. *)
let replace_or_insert_thread_goal_plan ~insert_only ~goal_id ~now_ms
    thread_id objective status token_budget =
  let status = status_after_budget_limit status 0L token_budget in
  let conflict_guard =
    if insert_only then " WHERE thread_goals.status = 'complete'" else ""
  in
  plan Stores.Pool_write
    [ stmt
        ("INSERT INTO thread_goals (" ^ goal_columns
         ^ ") VALUES (?, ?, ?, ?, ?, 0, 0, ?, ?) ON \
            CONFLICT(thread_id) DO UPDATE SET goal_id = \
            excluded.goal_id, objective = excluded.objective, status = \
            excluded.status, token_budget = excluded.token_budget, \
            tokens_used = 0, time_used_seconds = 0, created_at_ms = \
            excluded.created_at_ms, updated_at_ms = \
            excluded.updated_at_ms" ^ conflict_guard ^ " RETURNING "
         ^ goal_columns)
        [ text thread_id; text goal_id; text objective; text status;
          int_opt token_budget; int now_ms; int now_ms ] ]
let replace_thread_goal_plan = replace_or_insert_thread_goal_plan ~insert_only:false
let insert_thread_goal_plan = replace_or_insert_thread_goal_plan ~insert_only:true
type goal_update = {
  objective : string option;
  status : string option;
  token_budget : int64 option option;
  expected_goal_id : string option;
}
(* update_thread_goal: four (status, token_budget) arms; the
   (None,None) arm with no objective is a read guarded by
   expected_goal_id, modelled as [goal_update_read]. Rows-affected
   zero means None upstream, else re-read. *)
type goal_update_plan =
  | Goal_update_write of plan
  | Goal_update_read of string option
let update_thread_goal_plan ~now_ms thread_id update =
  let objective = update.objective in
  let expected = update.expected_goal_id in
  match (update.status, update.token_budget) with
  | Some status, Some token_budget ->
      Goal_update_write
        (plan Stores.Pool_write
           [ stmt
               "UPDATE thread_goals SET objective = COALESCE(?, \
                objective), status = CASE WHEN status = ? AND ? IN \
                (?, ?) THEN status WHEN ? = 'active' AND ? IS NOT \
                NULL AND tokens_used >= ? THEN ? ELSE ? END, \
                token_budget = ?, updated_at_ms = ? WHERE thread_id = \
                ? AND (? IS NULL OR goal_id = ?)"
               [ text_opt objective; text "budget_limited"; text status;
                 text "paused"; text "blocked"; text status;
                 int_opt token_budget; int_opt token_budget;
                 text "budget_limited"; text status;
                 int_opt token_budget; int now_ms; text thread_id;
                 text_opt expected; text_opt expected ] ])
  | Some status, None ->
      Goal_update_write
        (plan Stores.Pool_write
           [ stmt
               "UPDATE thread_goals SET objective = COALESCE(?, \
                objective), status = CASE WHEN status = ? AND ? IN \
                (?, ?) THEN status WHEN ? = 'active' AND token_budget \
                IS NOT NULL AND tokens_used >= token_budget THEN ? \
                ELSE ? END, updated_at_ms = ? WHERE thread_id = ? AND \
                (? IS NULL OR goal_id = ?)"
               [ text_opt objective; text "budget_limited"; text status;
                 text "paused"; text "blocked"; text status;
                 text "budget_limited"; text status; int now_ms;
                 text thread_id; text_opt expected; text_opt expected ] ])
  | None, Some token_budget ->
      Goal_update_write
        (plan Stores.Pool_write
           [ stmt
               "UPDATE thread_goals SET objective = COALESCE(?, \
                objective), token_budget = ?, status = CASE WHEN \
                status = 'active' AND ? IS NOT NULL AND tokens_used \
                >= ? THEN ? ELSE status END, updated_at_ms = ? WHERE \
                thread_id = ? AND (? IS NULL OR goal_id = ?)"
               [ text_opt objective; int_opt token_budget;
                 int_opt token_budget; int_opt token_budget;
                 text "budget_limited"; int now_ms; text thread_id;
                 text_opt expected; text_opt expected ] ])
  | None, None -> (
      match objective with
      | Some objective ->
          Goal_update_write
            (plan Stores.Pool_write
               [ stmt
                   "UPDATE thread_goals SET objective = ?, \
                    updated_at_ms = ? WHERE thread_id = ? AND (? IS \
                    NULL OR goal_id = ?)"
                   [ text objective; int now_ms; text thread_id;
                     text_opt expected; text_opt expected ] ])
      | None -> Goal_update_read expected)
let update_active_thread_goal_status_plan ~now_ms thread_id status =
  plan Stores.Pool_write
    [ stmt
        "UPDATE thread_goals SET status = ?, updated_at_ms = ? WHERE \
         thread_id = ? AND ( status = 'active' OR ( ? = \
         'usage_limited' AND status = 'budget_limited' ) )"
        [ text status; int now_ms; text thread_id; text status ] ]
let pause_active_thread_goal_plan ~now_ms thread_id =
  update_active_thread_goal_status_plan ~now_ms thread_id "paused"
let usage_limit_active_thread_goal_plan ~now_ms thread_id =
  update_active_thread_goal_status_plan ~now_ms thread_id "usage_limited"
let delete_thread_goal_plan thread_id =
  plan Stores.Pool_write
    [ stmt
        ("DELETE FROM thread_goals WHERE thread_id = ? RETURNING "
         ^ goal_columns)
        [ text thread_id ] ]
type goal_accounting_mode =
  | Active_status_only
  | Active_only
  | Active_or_complete
  | Active_or_stopped
(* account_thread_goal_usage: deltas clamp at zero; both zero is
   Unchanged(get). The QueryBuilder assembly is reproduced as one
   statement with binds in builder order. *)
type goal_accounting_plan =
  | Goal_accounting_unchanged
  | Goal_accounting_write of plan
let account_thread_goal_usage_plan ~now_ms thread_id ~time_delta_seconds
    ~token_delta mode expected_goal_id =
  let time_delta_seconds = max 0L time_delta_seconds in
  let token_delta = max 0L token_delta in
  if time_delta_seconds = 0L && token_delta = 0L then
    Goal_accounting_unchanged
  else
    let active_or_stopped =
      "status IN ('active', 'paused', 'blocked', 'usage_limited', \
       'budget_limited')"
    in
    let status_filter =
      match mode with
      | Active_status_only -> "status = 'active'"
      | Active_only -> "status IN ('active', 'budget_limited')"
      | Active_or_complete ->
          "status IN ('active', 'budget_limited', 'complete')"
      | Active_or_stopped -> active_or_stopped
    in
    let budget_limit_status_filter =
      match mode with
      | Active_status_only | Active_only | Active_or_complete ->
          "status = 'active'"
      | Active_or_stopped -> active_or_stopped
    in
    let sql =
      "UPDATE thread_goals SET time_used_seconds = time_used_seconds \
       + ?, tokens_used = tokens_used + ?, status = CASE WHEN "
      ^ budget_limit_status_filter
      ^ " AND token_budget IS NOT NULL AND tokens_used + ? >= \
         token_budget THEN ? ELSE status END, updated_at_ms = ? WHERE \
         thread_id = ? AND " ^ status_filter
      ^ (match expected_goal_id with
         | Some _ -> " AND goal_id = ?"
         | None -> "")
      ^ " RETURNING " ^ goal_columns
    in
    let binds =
      [ int time_delta_seconds; int token_delta; int token_delta;
        text "budget_limited"; int now_ms; text thread_id ]
      @ (match expected_goal_id with
         | Some goal_id -> [ text goal_id ]
         | None -> [])
    in
    Goal_accounting_write (plan Stores.Pool_write [ stmt sql binds ])

(* ---------- logs (runtime/logs.rs) ---------- *)
let log_partition_size_limit_bytes = 10_485_760L (* 10 * 1024 * 1024 *)
let log_partition_row_limit = 1_000L
let hook_timing_target = "codex_hook_timing"
type log_entry = {
  ts : int64;
  ts_nanos : int64;
  level : string;
  target : string;
  feedback_log_body : string option;
  message : string option;
  thread_id : string option;
  process_uuid : string option;
  module_path : string option;
  file : string option;
  line : int64 option;
  estimated_bytes : int64;
}
(* insert_logs: empty batch is a no-op; otherwise one multi-row
   INSERT in a transaction with the prune. feedback_log_body falls
   back to message at write time. *)
let insert_logs_statement entries =
  let row_placeholders =
    String.concat ", "
      (List.map (fun _ -> "(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)") entries)
  in
  let binds =
    List.concat_map
      (fun entry ->
        let feedback_log_body =
          match entry.feedback_log_body with
          | Some _ as body -> body
          | None -> entry.message
        in
        [ int entry.ts; int entry.ts_nanos; text entry.level;
          text entry.target; text_opt feedback_log_body;
          text_opt entry.thread_id; text_opt entry.process_uuid;
          text_opt entry.module_path; text_opt entry.file;
          int_opt entry.line; int entry.estimated_bytes ])
      entries
  in
  stmt
    ("INSERT INTO logs (ts, ts_nanos, level, target, \
      feedback_log_body, thread_id, process_uuid, module_path, file, \
      line, estimated_bytes) VALUES " ^ row_placeholders)
    binds
let sorted_unique values =
  List.sort_uniq String.compare values
(* prune_logs_after_insert partition discovery: BTreeSet thread ids,
   threadless process uuids, null-process flag. *)
let prune_partitions entries =
  let thread_ids =
    sorted_unique
      (List.filter_map (fun e -> e.thread_id) entries)
  in
  let threadless_process_uuids =
    sorted_unique
      (List.filter_map
         (fun e ->
           if e.thread_id = None then e.process_uuid else None)
         entries)
  in
  let has_threadless_null_process_uuid =
    List.exists
      (fun e -> e.thread_id = None && e.process_uuid = None)
      entries
  in
  (thread_ids, threadless_process_uuids, has_threadless_null_process_uuid)
let over_limit_threads_query thread_ids =
  stmt
    ("SELECT thread_id FROM logs WHERE thread_id IN ("
     ^ in_placeholders (List.length thread_ids)
     ^ ") GROUP BY thread_id HAVING SUM(estimated_bytes) > ? OR \
        COUNT(*) > ?")
    (List.map text thread_ids
     @ [ int log_partition_size_limit_bytes; int log_partition_row_limit ])
let over_limit_processes_query process_uuids =
  stmt
    ("SELECT process_uuid FROM logs WHERE thread_id IS NULL AND \
      process_uuid IN (" ^ in_placeholders (List.length process_uuids)
     ^ ") GROUP BY process_uuid HAVING SUM(estimated_bytes) > ? OR \
        COUNT(*) > ?")
    (List.map text process_uuids
     @ [ int log_partition_size_limit_bytes; int log_partition_row_limit ])
let null_process_usage_query =
  stmt
    "SELECT SUM(estimated_bytes) AS total_bytes, COUNT(*) AS \
     row_count FROM logs WHERE thread_id IS NULL AND process_uuid IS \
     NULL"
    []
let null_process_over_limit total_bytes row_count =
  Option.value total_bytes ~default:0L > log_partition_size_limit_bytes
  || row_count > log_partition_row_limit
(* The three window-function prunes share one shape; partition and
   scope differ. Cumulative byte and row limits use the same frame
   so SQLite computes both in one pass; id breaks timestamp ties. *)
let prune_logs_statement ~partition ~scope_sql scope_binds =
  stmt
    ("DELETE FROM logs WHERE id IN ( SELECT id FROM ( SELECT id, \
      SUM(estimated_bytes) OVER ( PARTITION BY " ^ partition
     ^ " ORDER BY ts DESC, ts_nanos DESC, id DESC ROWS UNBOUNDED \
        PRECEDING ) AS cumulative_bytes, ROW_NUMBER() OVER ( \
        PARTITION BY " ^ partition
     ^ " ORDER BY ts DESC, ts_nanos DESC, id DESC ) AS row_number \
        FROM logs WHERE " ^ scope_sql
     ^ " ) WHERE cumulative_bytes > ? OR row_number > ?\n)")
    (scope_binds
     @ [ int log_partition_size_limit_bytes; int log_partition_row_limit ])
let prune_threads_statement over_limit_thread_ids =
  prune_logs_statement ~partition:"thread_id"
    ~scope_sql:
      ("thread_id IN ("
       ^ in_placeholders (List.length over_limit_thread_ids) ^ ")")
    (List.map text over_limit_thread_ids)
let prune_threadless_process_statement over_limit_process_uuids =
  prune_logs_statement ~partition:"process_uuid"
    ~scope_sql:
      ("thread_id IS NULL AND process_uuid IN ("
       ^ in_placeholders (List.length over_limit_process_uuids) ^ ")")
    (List.map text over_limit_process_uuids)
let prune_threadless_null_process_statement =
  prune_logs_statement ~partition:"process_uuid"
    ~scope_sql:"thread_id IS NULL AND process_uuid IS NULL" []
type log_query = {
  levels_upper : string list;
  from_ts : int64 option;
  to_ts : int64 option;
  module_like : string list;
  file_like : string list;
  thread_ids : string list;
  include_threadless : bool;
  after_id : int64 option;
  search : string option;
  descending : bool;
  limit : int64 option;
}
(* push_like_filters *)
let like_filters_sql column filters =
  if filters = [] then ("", [])
  else
    ( " AND ("
      ^ String.concat " OR "
          (List.map (fun _ -> column ^ " LIKE '%' || ? || '%'") filters)
      ^ ")",
      List.map text filters )
(* push_log_filters, in upstream order. *)
let log_filters_sql query =
  let parts = ref [] in
  let binds = ref [] in
  let push sql new_binds =
    parts := !parts @ [ sql ];
    binds := !binds @ new_binds
  in
  if query.levels_upper <> [] then
    push
      (" AND UPPER(level) IN ("
       ^ in_placeholders (List.length query.levels_upper) ^ ")")
      (List.map text query.levels_upper);
  (match query.from_ts with
   | Some from_ts -> push " AND ts >= ?" [ int from_ts ]
   | None -> ());
  (match query.to_ts with
   | Some to_ts -> push " AND ts <= ?" [ int to_ts ]
   | None -> ());
  let sql, new_binds = like_filters_sql "module_path" query.module_like in
  if sql <> "" then push sql new_binds;
  let sql, new_binds = like_filters_sql "file" query.file_like in
  if sql <> "" then push sql new_binds;
  if query.thread_ids <> [] || query.include_threadless then begin
    let arms =
      List.map (fun _ -> "thread_id = ?") query.thread_ids
      @ (if query.include_threadless then [ "thread_id IS NULL" ] else [])
    in
    push
      (" AND (" ^ String.concat " OR " arms ^ ")")
      (List.map text query.thread_ids)
  end;
  (match query.after_id with
   | Some after_id -> push " AND id > ?" [ int after_id ]
   | None -> ());
  (match query.search with
   | Some search ->
       push " AND INSTR(COALESCE(feedback_log_body, ''), ?) > 0"
         [ text search ]
   | None -> ());
  (String.concat "" !parts, !binds)
let query_logs_plan query =
  let filters_sql, binds = log_filters_sql query in
  let order = if query.descending then " ORDER BY id DESC" else " ORDER BY id ASC" in
  let limit_sql, limit_binds =
    match query.limit with
    | Some limit -> (" LIMIT ?", [ int limit ])
    | None -> ("", [])
  in
  plan Stores.Read_only
    [ stmt
        ("SELECT id, ts, ts_nanos, level, target, feedback_log_body AS \
          message, thread_id, process_uuid, file, line FROM logs \
          WHERE 1 = 1" ^ filters_sql ^ order ^ limit_sql)
        (binds @ limit_binds) ]
let max_log_id_plan query =
  let filters_sql, binds = log_filters_sql query in
  plan Stores.Read_only
    [ stmt
        ("SELECT MAX(id) AS max_id FROM logs WHERE 1 = 1" ^ filters_sql)
        binds ]
let max_log_id_value = function None -> 0L | Some max_id -> max_id
(* query_feedback_logs_from_pool: reported thread first; only its
   hook timings (last day) are included. Empty thread list is the
   empty byte string upstream. *)
let query_feedback_logs_plan thread_ids =
  match thread_ids with
  | [] -> None
  | reported_thread :: _ ->
      let values =
        String.concat ", " (List.map (fun _ -> "(?)") thread_ids)
      in
      Some
        (plan Stores.Read_only
           [ stmt
               ("WITH requested_threads(thread_id) AS ( VALUES "
                ^ values
                ^ " ), latest_processes AS ( SELECT ( SELECT \
                   process_uuid FROM logs WHERE logs.thread_id = \
                   requested_threads.thread_id AND process_uuid IS \
                   NOT NULL ORDER BY ts DESC, ts_nanos DESC, id DESC \
                   LIMIT 1 ) AS process_uuid FROM requested_threads \
                   ), feedback_logs AS ( SELECT ts, ts_nanos, level, \
                   feedback_log_body, estimated_bytes, id FROM logs \
                   WHERE feedback_log_body IS NOT NULL AND (target != \
                   ? OR (thread_id = ? AND ts >= unixepoch('now', '-1 \
                   day'))) AND ( thread_id IN (SELECT thread_id FROM \
                   requested_threads) OR ( thread_id IS NULL AND \
                   process_uuid IN ( SELECT process_uuid FROM \
                   latest_processes WHERE process_uuid IS NOT NULL ) \
                   ) ) ), bounded_feedback_logs AS ( SELECT ts, \
                   ts_nanos, level, feedback_log_body, id, \
                   SUM(estimated_bytes) OVER ( ORDER BY ts DESC, \
                   ts_nanos DESC, id DESC ) AS \
                   cumulative_estimated_bytes FROM feedback_logs ) \
                   SELECT ts, ts_nanos, level, feedback_log_body FROM \
                   bounded_feedback_logs WHERE \
                   cumulative_estimated_bytes <= ? ORDER BY ts DESC, \
                   ts_nanos DESC, id DESC")
               (List.map text thread_ids
                @ [ text hook_timing_target; text reported_thread;
                    int log_partition_size_limit_bytes ]) ])
(* format_feedback_log_line: RFC3339 micros UTC (timestamp rendering
   injected), level right-aligned width 5, trailing newline ensured.
   Fallback timestamp spelling when out of range. *)
let format_feedback_log_line ~render_timestamp ts ts_nanos level body =
  let timestamp =
    match render_timestamp ts ts_nanos with
    | Some rendered -> rendered
    | None -> Printf.sprintf "%Ld.%09LdZ" ts ts_nanos
  in
  let line = Printf.sprintf "%s %5s %s" timestamp level body in
  if String.length line > 0 && line.[String.length line - 1] = '\n' then
    line
  else line ^ "\n"
(* Feedback byte cap: newest-first lines until the whole-line cap,
   then reversed into chronological order. *)
let assemble_feedback_logs lines_newest_first =
  let max_bytes = Int64.to_int log_partition_size_limit_bytes in
  let rec take total acc = function
    | [] -> acc
    | line :: rest ->
        if total + String.length line > max_bytes then acc
        else take (total + String.length line) (line :: acc) rest
  in
  String.concat "" (take 0 [] lines_newest_first)

(* ---------- threads (runtime/threads.rs) ---------- *)
let exclude_attached_threads = " AND threads.attached_thread_parent_id IS NULL"
let thread_select_columns =
  "threads.id, threads.attached_thread_parent_id, \
   threads.rollout_path, threads.created_at_ms AS created_at, \
   threads.updated_at_ms AS updated_at, threads.recency_at_ms AS \
   recency_at, threads.source, threads.originator, \
   threads.creator_user_id, threads.creator_account_id, \
   threads.history_mode, threads.thread_source, \
   threads.agent_nickname, threads.agent_role, threads.agent_path, \
   threads.model_provider, threads.model, threads.reasoning_effort, \
   threads.cwd, threads.cli_version, threads.title, threads.name, \
   threads.preview, threads.sandbox_policy, threads.approval_mode, \
   threads.tokens_used, threads.first_user_message, \
   threads.archived_at, threads.thread_section_id AS section, ( \
   SELECT thread_sections.name FROM thread_sections WHERE \
   thread_sections.id = threads.thread_section_id ) AS section_name, \
   ( SELECT thread_sections.appearance FROM thread_sections WHERE \
   thread_sections.id = threads.thread_section_id ) AS \
   section_appearance, threads.section_position, \
   threads.section_entered_at_ms, threads.project_id, \
   threads.daybreak_enabled, threads.git_sha, threads.git_branch, \
   threads.git_origin_url"
let get_thread_plan id =
  plan Stores.Read_only
    [ stmt
        ("SELECT " ^ thread_select_columns
         ^ " FROM threads WHERE threads.id = ?")
        [ text id ] ]
(* Permanently promote a thread, preserving its canonical name or a
   legacy-visible fallback. Legacy threads display title, then fall
   back to the name index. Paginated threads display name; title
   remains derived metadata used for search. Preserve an existing
   name, unless it is the Guardian default seeded by metadata
   cleanup. *)
let mark_thread_paginated_plan thread_id legacy_name =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET history_mode = 'paginated', name = CASE \
         WHEN name IS NULL OR trim(name) = '' THEN ? WHEN \
         history_mode = 'legacy' AND source = \
         '{\"subagent\":{\"other\":\"guardian\"}}' AND name = ? THEN \
         COALESCE(?, name) ELSE name END WHERE id = ?"
        [ text_opt legacy_name; text Db.guardian_thread_title;
          text_opt legacy_name; text thread_id ] ]
let get_thread_memory_mode_plan id =
  plan Stores.Read_only
    [ stmt "SELECT memory_mode FROM threads WHERE id = ?" [ text id ] ]
(* set_thread_preview_if_empty: blank preview is a no-op false. *)
let set_thread_preview_if_empty_plan thread_id preview =
  let preview = trim preview in
  if preview = "" then None
  else
    Some
      (plan Stores.Pool_write
         [ stmt "UPDATE threads SET preview = ? WHERE id = ? AND preview = ''"
             [ text preview; text thread_id ] ])
(* List saved threads attached directly to the given parent,
   including archived threads. *)
let list_attached_thread_ids_plan parent =
  plan Stores.Read_only
    [ stmt "SELECT id FROM threads WHERE attached_thread_parent_id = ?"
        [ text parent ] ]
let upsert_thread_spawn_edge_plan parent child status =
  plan Stores.Pool_write
    [ stmt
        "INSERT INTO thread_spawn_edges ( parent_thread_id, \
         child_thread_id, status ) VALUES (?, ?, ?) ON \
         CONFLICT(child_thread_id) DO UPDATE SET parent_thread_id = \
         excluded.parent_thread_id, status = excluded.status"
        [ text parent; text child; text status ] ]
let set_thread_spawn_edge_status_plan child status =
  plan Stores.Pool_write
    [ stmt
        "UPDATE thread_spawn_edges SET status = ? WHERE \
         child_thread_id = ?"
        [ text status; text child ] ]
let list_thread_spawn_children_plan parent status =
  let sql, binds =
    match status with
    | Some status ->
        ( "SELECT child_thread_id FROM thread_spawn_edges WHERE \
           parent_thread_id = ? AND status = ? ORDER BY child_thread_id",
          [ text parent; text status ] )
    | None ->
        ( "SELECT child_thread_id FROM thread_spawn_edges WHERE \
           parent_thread_id = ? ORDER BY child_thread_id",
          [ text parent ] )
  in
  plan Stores.Read_only [ stmt sql binds ]
(* Descendants breadth-first by depth, then thread id. *)
let list_thread_spawn_descendants_plan root status =
  let sql, binds =
    match status with
    | Some status ->
        ( "WITH RECURSIVE subtree(child_thread_id, depth) AS ( SELECT \
           child_thread_id, 1 FROM thread_spawn_edges WHERE \
           parent_thread_id = ? AND status = ? UNION ALL SELECT \
           edge.child_thread_id, subtree.depth + 1 FROM \
           thread_spawn_edges AS edge JOIN subtree ON \
           edge.parent_thread_id = subtree.child_thread_id WHERE \
           status = ? ) SELECT child_thread_id FROM subtree ORDER BY \
           depth ASC, child_thread_id ASC",
          [ text root; text status; text status ] )
    | None ->
        ( "WITH RECURSIVE subtree(child_thread_id, depth) AS ( SELECT \
           child_thread_id, 1 FROM thread_spawn_edges WHERE \
           parent_thread_id = ? UNION ALL SELECT edge.child_thread_id, \
           subtree.depth + 1 FROM thread_spawn_edges AS edge JOIN \
           subtree ON edge.parent_thread_id = subtree.child_thread_id \
           ) SELECT child_thread_id FROM subtree ORDER BY depth ASC, \
           child_thread_id ASC",
          [ text root ] )
  in
  plan Stores.Read_only [ stmt sql binds ]
let insert_thread_spawn_edge_if_absent_plan parent child =
  plan Stores.Pool_write
    [ stmt
        "INSERT INTO thread_spawn_edges ( parent_thread_id, \
         child_thread_id, status ) VALUES (?, ?, ?) ON \
         CONFLICT(child_thread_id) DO NOTHING"
        [ text parent; text child; text "open" ] ]
(* thread_spawn_parent_thread_id_from_source_str: subagent
   thread_spawn parent id inside the source JSON (modelled on the
   stored source spelling). *)
let thread_spawn_parent_from_source source =
  match Codex_json.of_string_result source with
  | Ok json -> (
      match Codex_json.find "subagent" json with
      | Some subagent -> (
          match Codex_json.find "thread_spawn" subagent with
          | Some spawn -> Codex_json.opt_string spawn "parent_thread_id"
          | None -> None)
      | None -> None)
  | Error _ -> None
let insert_thread_spawn_edge_from_source_if_absent_plan child source =
  Option.map
    (fun parent -> insert_thread_spawn_edge_if_absent_plan parent child)
    (thread_spawn_parent_from_source source)
let find_rollout_path_by_id_plan id archived_only =
  let suffix =
    match archived_only with
    | Some true -> " AND archived = 1"
    | Some false -> " AND archived = 0"
    | None -> ""
  in
  plan Stores.Read_only
    [ stmt
        ("SELECT rollout_path FROM threads WHERE id = ?" ^ suffix)
        [ text id ] ]
(* Swap one thread's rollout path only when it still matches the
   expected path; rows-affected == 1 is the success signal. *)
let replace_rollout_path_if_current_plan id expected replacement =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET rollout_path = ? WHERE id = ? AND \
         rollout_path = ?"
        [ text replacement; text id; text expected ] ]
let thread_insert_columns =
  "id, rollout_path, created_at, updated_at, recency_at, \
   created_at_ms, updated_at_ms, recency_at_ms, source, originator, \
   creator_user_id, creator_account_id, history_mode, thread_source, \
   agent_nickname, agent_role, agent_path, model_provider, model, \
   reasoning_effort, cwd, cli_version, title, name, preview, \
   sandbox_policy, approval_mode, tokens_used, first_user_message, \
   archived, archived_at, thread_section_id, section_position, \
   section_entered_at_ms, git_sha, git_branch, git_origin_url, \
   memory_mode, project_id, daybreak_enabled, \
   attached_thread_parent_id"
let thread_insert_placeholders =
  "("
  ^ String.concat ", " (List.init 41 (fun _ -> "?"))
  ^ ")"
(* Metadata binds in column order; timestamps pre-allocated by the
   caller through allocate_thread_timestamp. memory_mode is the
   creation mode (insert-if-absent pins 'enabled'). *)
type thread_metadata_binds = { binds : bind list; source : string; id : string }
let insert_thread_if_absent_plan metadata =
  plan Stores.Pool_write
    [ stmt
        ("INSERT INTO threads (" ^ thread_insert_columns ^ ") VALUES "
         ^ thread_insert_placeholders
         ^ " ON CONFLICT(id) DO NOTHING")
        metadata.binds ]
(* upsert_thread_metadata conflict arms verbatim; trailing binds are
   recency seconds x2, recency millis x3, memory_mode. Daybreak and
   project choices are insert-only; explicit changes use setters.
   Paginated history is one-way; git fields preserve non-null
   SQLite values; preview preserves non-empty. *)
let upsert_thread_metadata_plan metadata ~recency_at_seconds
    ~recency_at_millis ~memory_mode =
  plan Stores.Pool_write
    [ stmt
        ("INSERT INTO threads (" ^ thread_insert_columns ^ ") VALUES "
         ^ thread_insert_placeholders
         ^ " ON CONFLICT(id) DO UPDATE SET attached_thread_parent_id \
            = COALESCE(excluded.attached_thread_parent_id, \
            threads.attached_thread_parent_id), rollout_path = \
            excluded.rollout_path, created_at = excluded.created_at, \
            updated_at = excluded.updated_at, recency_at = CASE WHEN \
            ? IS NULL THEN threads.recency_at ELSE MAX(?, MAX(?, \
            threads.recency_at_ms + 1) / 1000) END, created_at_ms = \
            excluded.created_at_ms, updated_at_ms = \
            excluded.updated_at_ms, recency_at_ms = CASE WHEN ? IS \
            NULL THEN threads.recency_at_ms ELSE MAX(?, \
            threads.recency_at_ms + 1) END, source = excluded.source, \
            originator = COALESCE(threads.originator, \
            excluded.originator), creator_user_id = \
            COALESCE(threads.creator_user_id, \
            excluded.creator_user_id), creator_account_id = \
            COALESCE(threads.creator_account_id, \
            excluded.creator_account_id), history_mode = CASE WHEN \
            threads.history_mode = 'paginated' THEN \
            threads.history_mode ELSE excluded.history_mode END, \
            thread_source = excluded.thread_source, agent_nickname = \
            excluded.agent_nickname, agent_role = \
            excluded.agent_role, agent_path = excluded.agent_path, \
            model_provider = excluded.model_provider, model = \
            excluded.model, reasoning_effort = \
            excluded.reasoning_effort, cwd = excluded.cwd, \
            cli_version = excluded.cli_version, title = \
            excluded.title, preview = COALESCE(NULLIF(excluded.preview, \
            ''), threads.preview), sandbox_policy = \
            excluded.sandbox_policy, approval_mode = \
            excluded.approval_mode, tokens_used = excluded.tokens_used, \
            first_user_message = excluded.first_user_message, archived \
            = excluded.archived, archived_at = excluded.archived_at, \
            git_sha = COALESCE(threads.git_sha, excluded.git_sha), \
            git_branch = COALESCE(threads.git_branch, \
            excluded.git_branch), git_origin_url = \
            COALESCE(threads.git_origin_url, excluded.git_origin_url), \
            memory_mode = COALESCE(?, threads.memory_mode)")
        (metadata.binds
         @ [ int_opt recency_at_seconds; int_opt recency_at_seconds;
             int_opt recency_at_millis; int_opt recency_at_millis;
             int_opt recency_at_millis; text_opt memory_mode ]) ]
let set_thread_daybreak_enabled_plan thread_id enabled =
  plan Stores.Pool_write
    [ stmt "UPDATE threads SET daybreak_enabled = ? WHERE id = ?"
        [ bool enabled; text thread_id ] ]
let set_thread_memory_mode_plan thread_id memory_mode =
  plan Stores.Pool_write
    [ stmt "UPDATE threads SET memory_mode = ? WHERE id = ?"
        [ text memory_mode; text thread_id ] ]
let update_thread_title_plan thread_id title =
  plan Stores.Pool_write
    [ stmt "UPDATE threads SET title = ? WHERE id = ?"
        [ text title; text thread_id ] ]
let update_thread_name_plan thread_id name =
  plan Stores.Pool_write
    [ stmt "UPDATE threads SET name = ? WHERE id = ?"
        [ text_opt name; text thread_id ] ]
let touch_thread_updated_at_plan thread_id ~updated_at_seconds
    ~updated_at_millis =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET updated_at = ?, updated_at_ms = ? WHERE id \
         = ?"
        [ int updated_at_seconds; int updated_at_millis; text thread_id ] ]
(* Record a token count when the thread still matches its observed
   source and any required spawn edge exists. *)
let update_thread_token_usage_plan ~thread_id ~source ~updated_at_seconds
    ~updated_at_millis total_tokens =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET updated_at = ?, updated_at_ms = ?, \
         tokens_used = ? WHERE id = ? AND source = ? AND (? OR EXISTS \
         (SELECT 1 FROM thread_spawn_edges WHERE child_thread_id = \
         threads.id))"
        [ int updated_at_seconds; int updated_at_millis;
          int (max 0L total_tokens); text thread_id; text source;
          bool (thread_spawn_parent_from_source source = None) ] ]
let touch_thread_recency_at_plan thread_id ~recency_at_seconds
    ~recency_at_millis =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET recency_at = MAX(?, MAX(?, recency_at_ms \
         + 1) / 1000), recency_at_ms = MAX(?, recency_at_ms + 1) \
         WHERE id = ?"
        [ int recency_at_seconds; int recency_at_millis;
          int recency_at_millis; text thread_id ] ]
(* Save an already allocated timestamp. A delayed write or retry
   must never advance the thread past a newer action. *)
let apply_allocated_thread_recency_at_plan thread_id ~recency_at_seconds
    ~recency_at_millis =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET recency_at = MAX(recency_at, ?), \
         recency_at_ms = MAX(recency_at_ms, ?) WHERE id = ?"
        [ int recency_at_seconds; int recency_at_millis; text thread_id ] ]
(* allocate_thread_timestamp: process-local high-water mark.
   New wall-clock advances and is used as-is; older than one second
   behind the mark passes unchanged (backfill/repair mtimes); same
   hot bucket allocates mark+1. Returns (allocated, new_mark). *)
let allocate_thread_timestamp high_water_mark candidate_millis =
  if candidate_millis > high_water_mark then
    (candidate_millis, candidate_millis)
  else if Int64.add candidate_millis 1000L <= high_water_mark then
    (candidate_millis, high_water_mark)
  else
    let bumped = Int64.succ high_water_mark in
    (bumped, bumped)
let update_thread_git_info_plan thread_id git_sha git_branch
    git_origin_url =
  let arm = function
    | None -> (bool false, text_opt None)
    | Some value -> (bool true, text_opt value)
  in
  let sha_flag, sha_value = arm git_sha in
  let branch_flag, branch_value = arm git_branch in
  let url_flag, url_value = arm git_origin_url in
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET git_sha = CASE WHEN ? THEN ? ELSE git_sha \
         END, git_branch = CASE WHEN ? THEN ? ELSE git_branch END, \
         git_origin_url = CASE WHEN ? THEN ? ELSE git_origin_url END \
         WHERE id = ?"
        [ sha_flag; sha_value; branch_flag; branch_value; url_flag;
          url_value; text thread_id ] ]
let repair_archived_rollout_plan ~thread_id ~rollout_path ~archived_path =
  plan Stores.Pool_write
    [ stmt
        "UPDATE threads SET rollout_path = ?, archived = 1, \
         archived_at = updated_at WHERE id = ? AND rollout_path = ? \
         AND archived = 0"
        [ text archived_path; text thread_id; text rollout_path ] ]
(* mark_archived/mark_unarchived decisions: missing row is Ok;
   archived_at/path replaced, updated_at from file mtime when
   present, id mismatch warns (wording verbatim), then upsert. *)
type mark_archive_decision =
  | Mark_archive_missing
  | Mark_archive_upsert of { warn : string option }
let mark_archive_decision ~expected_id ~found_id =
  match found_id with
  | None -> Mark_archive_missing
  | Some found_id ->
      Mark_archive_upsert
        { warn =
            (if found_id <> expected_id then
               Some
                 (Printf.sprintf
                    "thread id mismatch during archive: expected %s, \
                     got %s"
                    expected_id found_id)
             else None) }
let mark_unarchive_decision ~expected_id ~found_id =
  match found_id with
  | None -> Mark_archive_missing
  | Some found_id ->
      Mark_archive_upsert
        { warn =
            (if found_id <> expected_id then
               Some
                 (Printf.sprintf
                    "thread id mismatch during unarchive: expected %s, \
                     got %s"
                    expected_id found_id)
             else None) }
(* A saved row or incoming spawn edge lets a failed deletion be
   retried by ID or parent. *)
let has_thread_deletion_state_plan id =
  plan Stores.Read_only
    [ stmt
        "SELECT EXISTS(SELECT 1 FROM threads WHERE id = ?1) OR \
         EXISTS(SELECT 1 FROM thread_spawn_edges WHERE \
         child_thread_id = ?1)"
        [ text id ] ]
(* delete_threads_strict ordering: per-thread logs/queue/memory/
   goal first (separate pools), then one immediate transaction:
   dynamic tools, spawn edges, then model-id session + read
   receipts + thread rows last so a failed delete can be retried
   with enough state to rediscover the spawned subtree. Empty set
   deletes nothing. The queue/memory/goal/model-id steps are the
   named sub-plans of their owning stores. *)
type delete_threads_step =
  | Delete_thread_logs of string
  | Delete_thread_queue of string
  | Delete_thread_memory of string
  | Delete_thread_goal of string
  | Delete_thread_dynamic_tools of string
  | Delete_thread_spawn_edges of string
  | Delete_thread_model_session of string
  | Delete_thread_read_receipts of string
  | Delete_thread_row of string
let delete_threads_steps thread_ids =
  if thread_ids = [] then []
  else
    List.concat_map
      (fun id ->
        [ Delete_thread_logs id; Delete_thread_queue id;
          Delete_thread_memory id; Delete_thread_goal id ])
      thread_ids
    @ List.map (fun id -> Delete_thread_dynamic_tools id) thread_ids
    @ List.map (fun id -> Delete_thread_spawn_edges id) thread_ids
    @ List.concat_map
        (fun id ->
          [ Delete_thread_model_session id;
            Delete_thread_read_receipts id; Delete_thread_row id ])
        thread_ids
let delete_thread_step_statement = function
  | Delete_thread_logs id ->
      Some (stmt "DELETE FROM logs WHERE thread_id = ?" [ text id ])
  | Delete_thread_dynamic_tools id ->
      Some
        (stmt "DELETE FROM thread_dynamic_tools WHERE thread_id = ?"
           [ text id ])
  | Delete_thread_spawn_edges id ->
      Some
        (stmt
           "DELETE FROM thread_spawn_edges WHERE parent_thread_id = ? \
            OR child_thread_id = ?"
           [ text id; text id ])
  | Delete_thread_read_receipts id ->
      Some
        (stmt "DELETE FROM thread_read_receipts WHERE thread_id = ?"
           [ text id ])
  | Delete_thread_row id ->
      Some (stmt "DELETE FROM threads WHERE id = ?" [ text id ])
  | Delete_thread_queue _ | Delete_thread_memory _
  | Delete_thread_goal _ | Delete_thread_model_session _ ->
      None
(* list_threads_matching page folding: fetch page_size+1, overflow
   item pops (and its parent mapping), next anchor from the last
   kept item, scanned rows counted before the pop. *)
let fold_threads_page ~page_size items =
  let num_scanned_rows = List.length items in
  if List.length items > page_size then
    let kept = List.filteri (fun i _ -> i < page_size) items in
    (kept, num_scanned_rows, true)
  else (items, num_scanned_rows, false)

(* ---------- memories (runtime/memories.rs) ---------- *)
let job_kind_memory_stage1 = Db.job_kind_memory_stage1
let job_kind_memory_consolidate_global =
  Db.job_kind_memory_consolidate_global
let memory_consolidation_job_key = Db.memory_consolidation_job_key
let phase2_success_cooldown_seconds = Db.phase2_success_cooldown_seconds
let phase2_input_selection_page_size = Db.phase2_input_selection_page_size
let default_retry_remaining = Db.memories_default_retry_remaining
(* record_stage1_output_usage: empty is 0; one immediate
   transaction, per-id increment, missing rows ignored. *)
let record_stage1_output_usage_plan ~now_seconds thread_ids =
  if thread_ids = [] then None
  else
    Some
      (plan Stores.Immediate
         (List.map
            (fun thread_id ->
              stmt
                "UPDATE stage1_outputs SET usage_count = \
                 COALESCE(usage_count, 0) + 1, last_usage = ? WHERE \
                 thread_id = ?"
                [ int now_seconds; text thread_id ])
            thread_ids))
let stage1_output_source_plan thread_id =
  plan Stores.Read_only
    [ stmt
        "SELECT source_updated_at FROM stage1_outputs WHERE thread_id \
         = ?"
        [ text thread_id ] ]
let stage1_job_watermark_plan thread_id =
  plan Stores.Read_only
    [ stmt
        "SELECT last_success_watermark FROM jobs WHERE kind = ? AND \
         job_key = ?"
        [ text job_kind_memory_stage1; text thread_id ] ]
(* stage1_source_needs_update decision over the two probes. *)
let stage1_source_needs_update ~existing_source_updated_at
    ~last_success_watermark source_updated_at =
  let output_current =
    match existing_source_updated_at with
    | Some existing -> existing >= source_updated_at
    | None -> false
  in
  let watermark_current =
    match last_success_watermark with
    | Some watermark -> watermark >= source_updated_at
    | None -> false
  in
  not (output_current || watermark_current)
(* claim_stage1_jobs_for_startup scan: zero scan/claim bounds are
   empty; age/idle cutoffs clamp at zero days/hours; enabled
   memory mode, current thread excluded, updated_at_ms window,
   newest first, scan_limit bounds state-DB work before probing
   the memories DB. Thread filters/order arms are the shared
   push_thread_filters surface (record stores / state_db). *)
let stage1_startup_cutoffs ~now_millis ~max_age_days
    ~min_rollout_idle_hours =
  let day_millis = 86_400_000L in
  let hour_millis = 3_600_000L in
  ( Int64.sub now_millis
      (Int64.mul (Int64.of_int (max 0 max_age_days)) day_millis),
    Int64.sub now_millis
      (Int64.mul (Int64.of_int (max 0 min_rollout_idle_hours)) hour_millis)
  )
let stage1_startup_scan_suffix ~current_thread_id ~max_age_cutoff
    ~idle_cutoff ~scan_limit =
  ( " AND threads.memory_mode = 'enabled' AND threads.id != ? AND \
     threads.updated_at_ms >= ? AND threads.updated_at_ms <= ? ORDER \
     BY threads.updated_at_ms DESC LIMIT ?",
    [ text current_thread_id; int max_age_cutoff; int idle_cutoff;
      int (Int64.of_int scan_limit) ] )
let stage1_startup_claim_decision ~scan_limit ~max_claimed ~claimed_so_far
    ~needs_update ~claim_outcome_claimed =
  scan_limit > 0 && max_claimed > 0 && claimed_so_far < max_claimed
  && needs_update && claim_outcome_claimed
