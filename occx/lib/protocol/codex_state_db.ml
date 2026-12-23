(* SQLite state projection (round 2; kills OCCX-009 stub).
   Upstream: codex-rs/state/src/{lib,migrations,sqlite,extract,paths,
   audit,delivered_prompt,log_db,nfs_migration,telemetry}.rs,
   state/src/model/*.rs, state/src/runtime/*.rs,
   state/src/sqlite/{busy_retry,connection,nfs,private,rollout_images,
   validation}.rs, rollout/src/state_db.rs. Migration SQL verbatim in
   Codex_state_migrations.
   Reuse: engine pattern from ococ lib/sqlite_store.ml - system sqlite3
   CLI as child process, hex CAST(x'..' AS TEXT) literals so quoting is
   impossible by construction, hex-encoded result columns. Why not the
   ococ module itself: its schema/API carry opencode semantics
   (session/message tables) and occx must not dune-depend on the ococ
   main library (CONTRACT 6); the engine layer is carried, surface
   re-transcribed. No OCaml sqlite3 bindings/headers on this machine.
   STUB: runtime/{memories,logs,goals,threads} full query surface,
   log_db writer, nfs_migration, reclamation/recovery workers,
   telemetry metrics - schema+migrations+thread projection+goals/
   queue/log row CRUD basics implemented; deep runtime deferred. *)

module J = Codex_json
module R = Codex_rollout
module M = Codex_state_migrations

(* sqlite.rs filenames + constants verbatim *)
let state_db_filename = "state_5.sqlite"
let logs_db_filename = "logs_2.sqlite"
let goals_db_filename = "goals_1.sqlite"
let memories_db_filename = "memories_1.sqlite"
let memories_v2_db_filename = "memories_v2_1.sqlite"
let queue_db_filename = "queue_1.sqlite"
let thread_history_db_filename = "thread_history_1.sqlite"
let rollout_images_db_filename = "rollout_images_1.sqlite"
let default_busy_timeout_secs = 5
let min_sqlite_version_number = 3_054_000
let sqlite_home_env = "CODEX_SQLITE_HOME"
let guardian_thread_title = "Guardian review"
let guardian_thread_preview = "Approval review"
let max_queue_items = 100 (* state/src/lib.rs MAX_QUEUE_ITEMS *)

type db_kind =
  | Db_state | Db_logs | Db_goals | Db_memories | Db_queue
  | Db_thread_history | Db_rollout_images

let db_filename = function
  | Db_state -> state_db_filename
  | Db_logs -> logs_db_filename
  | Db_goals -> goals_db_filename
  | Db_memories -> memories_db_filename
  | Db_queue -> queue_db_filename
  | Db_thread_history -> thread_history_db_filename
  | Db_rollout_images -> rollout_images_db_filename

let db_migrations = function
  | Db_state -> M.state_migrations
  | Db_logs -> M.logs_migrations
  | Db_goals -> M.goals_migrations
  | Db_memories -> M.memories_migrations
  | Db_queue -> M.queue_migrations
  | Db_thread_history -> M.thread_history_migrations
  | Db_rollout_images -> M.rollout_images_migrations

(* SqliteConfig: sqlite_home resolution (CODEX_SQLITE_HOME else codex_home) *)
let sqlite_home ~codex_home =
  match Sys.getenv_opt sqlite_home_env with
  | Some d when d <> "" -> d
  | _ -> codex_home

let db_path ~codex_home kind =
  Filename.concat (sqlite_home ~codex_home) (db_filename kind)

(* ---- engine (ococ sqlite_store.ml pattern) ---- *)
let hex_encode s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

let hex_decode s =
  let digit c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> invalid_arg "bad hex"
  in
  String.init (String.length s / 2) (fun i ->
      Char.chr ((digit s.[2 * i] * 16) + digit s.[(2 * i) + 1]))

let sql_text s = "CAST(x'" ^ hex_encode s ^ "' AS TEXT)"
let sql_text_opt = function None -> "NULL" | Some s -> sql_text s
let sql_int64 v = Int64.to_string v
let sql_bool v = if v then "1" else "0"

let sqlite_bin () =
  match Sys.getenv_opt "OCCX_SQLITE3_PATH" with Some p -> p | None -> "sqlite3"

(* connection.rs pragmas: WAL + synchronous NORMAL (local), busy 5s,
   auto_vacuum INCREMENTAL for runtime DBs, foreign_keys on. *)
let pragma_sql =
  ".output /dev/null\nPRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; \
   PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON; \
   PRAGMA auto_vacuum=INCREMENTAL;\n.output stdout\n"

let exec_sql db_path sql =
  let full = pragma_sql ^ "\n" ^ sql in
  Codex_rollout_fs.run_capture
    [| sqlite_bin (); "-batch"; "-noheader"; db_path |]
    (Some full)

let exec_sql_ok db_path sql =
  match exec_sql db_path sql with
  | Ok out -> Ok out
  | Error e -> Error e

(* encoded-column query: rows of string option list *)
let query db_path columns rest =
  let encoded =
    columns
    |> List.map (fun c ->
           "(CASE WHEN (" ^ c ^ ") IS NULL THEN 'N' ELSE 'V' || hex(CAST(("
           ^ c ^ ") AS TEXT)) END)")
    |> String.concat " || '|' || "
  in
  match exec_sql db_path ("SELECT " ^ encoded ^ " " ^ rest ^ ";") with
  | Error e -> Error e
  | Ok out ->
      Ok
        (String.split_on_char '\n' out
         |> List.filter (fun l -> l <> "")
         |> List.map (fun row ->
                String.split_on_char '|' row
                |> List.map (fun cell ->
                       if cell = "N" then None
                       else if String.length cell > 0 && cell.[0] = 'V' then
                         Some
                           (hex_decode
                              (String.sub cell 1 (String.length cell - 1)))
                       else Some cell)))

(* ---- migrations.rs runner (sqlx semantics) ----
   _sqlx_migrations table, ignore_missing (newer DB opens in older
   binary), checksum validation, 38->39 recency renumber fix. *)
let sqlx_migrations_ddl =
  "CREATE TABLE IF NOT EXISTS _sqlx_migrations (version BIGINT PRIMARY KEY, \
   description TEXT NOT NULL, installed_on TIMESTAMP NOT NULL DEFAULT \
   CURRENT_TIMESTAMP, success BOOLEAN NOT NULL, checksum BLOB NOT NULL, \
   execution_time BIGINT NOT NULL);"

let run_migrations db_path kind =
  R.mkdir_p (Filename.dirname db_path);
  match exec_sql_ok db_path sqlx_migrations_ddl with
  | Error e -> Error e
  | Ok _ -> (
      match
        query db_path [ "version"; "hex(checksum)"; "success" ]
          "FROM _sqlx_migrations ORDER BY version"
      with
      | Error e -> Error e
      | Ok applied_rows ->
          let applied =
            List.filter_map
              (function
                | [ Some v; Some chk; _ ] ->
                    Option.map (fun v -> (v, String.lowercase_ascii chk))
                      (int_of_string_opt v)
                | _ -> None)
              applied_rows
          in
          (* recency renumber: state DB recorded 39's checksum at 38 *)
          let applied =
            if kind = Db_state && not (List.mem_assoc 39 applied) then
              match
                ( List.assoc_opt 38 applied,
                  List.find_opt
                    (fun (m : M.migration) -> m.version = 39)
                    M.state_migrations )
              with
              | Some chk, Some m39 when chk = m39.checksum_hex ->
                  ignore
                    (exec_sql db_path
                       (Printf.sprintf
                          "UPDATE _sqlx_migrations SET version=39, \
                           description=%s WHERE version=38;"
                          (sql_text m39.description)));
                  (39, chk) :: List.remove_assoc 38 applied
              | _ -> applied
            else applied
          in
          let rec go = function
            | [] -> Ok ()
            | (m : M.migration) :: rest -> (
                match List.assoc_opt m.version applied with
                | Some chk when chk <> m.checksum_hex ->
                    Error
                      (Printf.sprintf
                         "migration %d was previously applied but has been modified"
                         m.version)
                | Some _ -> go rest
                | None ->
                    let script =
                      Printf.sprintf
                        "BEGIN;\n%s\nINSERT INTO _sqlx_migrations \
                         (version, description, success, checksum, \
                         execution_time) VALUES (%d, %s, 1, x'%s', 0);\n\
                         COMMIT;"
                        m.sql m.version (sql_text m.description)
                        m.checksum_hex
                    in
                    (match exec_sql db_path script with
                     | Ok _ -> go rest
                     | Error e ->
                         ignore (exec_sql db_path "ROLLBACK;");
                         Error
                           (Printf.sprintf "migration %d (%s) failed: %s"
                              m.version m.description e)))
          in
          go (db_migrations kind))

(* init / try_init (rollout/src/state_db.rs) *)
let init_db ~codex_home kind =
  let path = db_path ~codex_home kind in
  match run_migrations path kind with Ok () -> Ok path | Error e -> Error e

let init_all ~codex_home =
  let kinds =
    [ Db_state; Db_logs; Db_goals; Db_memories; Db_queue; Db_thread_history ]
  in
  List.fold_left
    (fun acc kind ->
      match (acc, init_db ~codex_home kind) with
      | Ok paths, Ok p -> Ok (p :: paths)
      | Error e, _ -> Error e
      | _, Error e -> Error e)
    (Ok []) kinds

(* ---- extract.rs + model/thread_metadata.rs projection ---- *)
type thread_metadata = {
  id : string;
  rollout_path : string;
  created_at : int64;
  updated_at : int64;
  source : string;
  model_provider : string;
  cwd : string;
  title : string;
  sandbox_policy : string;
  approval_mode : string;
  tokens_used : int64;
  has_user_event : bool;
  archived : bool;
  first_user_message : string option;
  preview : string option;
  cli_version : string option;
  git_sha : string option;
  git_branch : string option;
  git_origin_url : string option;
}

let is_guardian_review_source source = source = "guardian_review"

(* apply_rollout_item fold (extract.rs): session_meta seeds, turn_context
   updates cwd/policy, user_message sets title/preview/has_user_event. *)
let metadata_from_items ~rollout_path items =
  let acc = ref None in
  List.iter
    (function
      | R.Item_session_meta line ->
          let m = line.meta in
          acc :=
            Some
              {
                id = m.id;
                rollout_path;
                created_at = 0L;
                updated_at = 0L;
                source =
                  Codex_protocol_types.session_source_to_string m.source;
                model_provider = Option.value m.model_provider ~default:"openai";
                cwd = m.cwd;
                title = "";
                sandbox_policy = "";
                approval_mode = "";
                tokens_used = 0L;
                has_user_event = false;
                archived = false;
                first_user_message = None;
                preview = None;
                cli_version = Some m.cli_version;
                git_sha = Option.bind line.git (fun g -> g.commit_hash);
                git_branch = Option.bind line.git (fun g -> g.branch);
                git_origin_url =
                  Option.bind line.git (fun g -> g.repository_url);
              }
      | R.Item_event_msg { event; _ } -> (
          match !acc with
          | None -> ()
          | Some t ->
              let j = Codex_protocol_types.event_msg_to_json event in
              if J.opt_string j "type" = Some "user_message" then
                let msg = Option.value (J.opt_string j "message") ~default:"" in
                acc :=
                  Some
                    {
                      t with
                      has_user_event = true;
                      title = (if t.title = "" then msg else t.title);
                      first_user_message =
                        (match t.first_user_message with
                         | None -> Some msg
                         | v -> v);
                      preview =
                        (match t.preview with None -> Some msg | v -> v);
                    })
      | _ -> ())
    items;
  !acc

(* upsert into threads, only columns that exist (schema evolves) *)
let threads_columns db_path =
  match query db_path [ "name" ] "FROM pragma_table_info('threads')" with
  | Ok rows -> List.filter_map (function [ Some n ] -> Some n | _ -> None) rows
  | Error _ -> []

let upsert_thread db_path (t : thread_metadata) =
  let cols = threads_columns db_path in
  let fields =
    [
      ("id", sql_text t.id);
      ("rollout_path", sql_text t.rollout_path);
      ("created_at", sql_int64 t.created_at);
      ("updated_at", sql_int64 t.updated_at);
      ("source", sql_text t.source);
      ("model_provider", sql_text t.model_provider);
      ("cwd", sql_text t.cwd);
      ("title", sql_text t.title);
      ("sandbox_policy", sql_text t.sandbox_policy);
      ("approval_mode", sql_text t.approval_mode);
      ("tokens_used", sql_int64 t.tokens_used);
      ("has_user_event", sql_bool t.has_user_event);
      ("archived", sql_bool t.archived);
      ("first_user_message", sql_text (Option.value t.first_user_message ~default:""));
      ("preview", sql_text (Option.value t.preview ~default:""));
      ("cli_version", sql_text_opt t.cli_version);
      ("git_sha", sql_text_opt t.git_sha);
      ("git_branch", sql_text_opt t.git_branch);
      ("git_origin_url", sql_text_opt t.git_origin_url);
    ]
    |> List.filter (fun (k, _) -> List.mem k cols)
  in
  let names = fields |> List.map fst |> String.concat ", " in
  let values = fields |> List.map snd |> String.concat ", " in
  let updates =
    fields
    |> List.filter (fun (k, _) -> k <> "id")
    |> List.map (fun (k, _) -> k ^ "=excluded." ^ k)
    |> String.concat ", "
  in
  exec_sql_ok db_path
    (Printf.sprintf
       "INSERT INTO threads (%s) VALUES (%s) ON CONFLICT(id) DO UPDATE SET %s;"
       names values updates)
  |> Result.map ignore

(* apply_rollout_items / reconcile_rollout (state_db.rs) *)
let reconcile_rollout ~codex_home rollout_path =
  match init_db ~codex_home Db_state with
  | Error e -> Error e
  | Ok db -> (
      match Codex_rollout_fs.read_rollout_lines rollout_path with
      | Error e -> Error e
      | Ok lines ->
          let items =
            List.filter_map
              (fun l ->
                match R.parse_rollout_line l with
                | Ok rl -> Some rl.item
                | Error _ -> None)
              lines
          in
          (match metadata_from_items ~rollout_path items with
           | None -> Error "rollout has no session_meta"
           | Some t -> upsert_thread db t))

let list_threads_db ~codex_home ~archived ~limit =
  let db = db_path ~codex_home Db_state in
  query db
    [ "id"; "rollout_path"; "title"; "cwd"; "updated_at" ]
    (Printf.sprintf
       "FROM threads WHERE archived=%d ORDER BY updated_at DESC, id DESC LIMIT %d"
       (if archived then 1 else 0) limit)

let find_rollout_path_by_id ~codex_home id =
  let db = db_path ~codex_home Db_state in
  match
    query db [ "rollout_path" ]
      ("FROM threads WHERE id=" ^ sql_text id)
  with
  | Ok ([ Some p ] :: _) -> Ok (Some p)
  | Ok _ -> Ok None
  | Error e -> Error e

let touch_thread_updated_at ~codex_home id ts =
  exec_sql_ok (db_path ~codex_home Db_state)
    (Printf.sprintf "UPDATE threads SET updated_at=%Ld WHERE id=%s;" ts
       (sql_text id))
  |> Result.map ignore

let normalize_cwd_for_state_db cwd =
  if cwd <> "" && cwd.[String.length cwd - 1] = '/' && String.length cwd > 1
  then String.sub cwd 0 (String.length cwd - 1)
  else cwd

(* audit.rs *)
let read_thread_rollout_paths ~codex_home =
  query (db_path ~codex_home Db_state) [ "id"; "rollout_path" ]
    "FROM threads ORDER BY id"

(* delivered_prompt.rs previews *)
let delivered_prompt_preview text =
  let t = String.trim text in
  if String.length t <= 200 then t else String.sub t 0 200

(* model/thread_goal.rs status spellings *)
type thread_goal_status =
  | Goal_active | Goal_paused | Goal_blocked | Goal_usage_limited
  | Goal_budget_limited | Goal_complete

let thread_goal_status_to_string = function
  | Goal_active -> "active"
  | Goal_paused -> "paused"
  | Goal_blocked -> "blocked"
  | Goal_usage_limited -> "usageLimited"
  | Goal_budget_limited -> "budgetLimited"
  | Goal_complete -> "complete"

(* sqlite/rollout_images.rs *)
let image_db_path ~codex_home =
  Filename.concat (sqlite_home ~codex_home) rollout_images_db_filename

let has_thread_images ~codex_home thread_id =
  match
    query (image_db_path ~codex_home) [ "count(*)" ]
      ("FROM images WHERE thread_id=" ^ sql_text thread_id)
  with
  | Ok ([ Some n ] :: _) -> int_of_string_opt n |> Option.value ~default:0 > 0
  | _ -> false

(* validation.rs quick check *)
let sqlite_quick_check db_path =
  match query db_path [ "quick_check" ] "FROM pragma_quick_check" with
  | Ok ([ Some "ok" ] :: _) -> Ok true
  | Ok rows -> Ok (rows = [ [ Some "ok" ] ])
  | Error e -> Error e
