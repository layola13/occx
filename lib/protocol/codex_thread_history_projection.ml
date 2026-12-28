(* Thread-history projection writer (T2 protocol,
   differential fix round 4). Pass 4 probe: after a completed
   exec turn the oracle thread_history db held 1 turn row
   while occx held 0 -- the stateless per-line projection
   (Codex_live_thread_projection.project_rollout_line) was
   transcribed but nothing applied its change sets to the
   thread_history sqlite db or advanced the projection
   checkpoint, so thread_turns/thread_items/
   thread_history_projection_state stayed empty.

   Upstream (52baeae): app-server-protocol/src/protocol/
   thread_history_projection.rs (project_rollout_line, already
   in Codex_live_thread_projection), thread-store/src/local/
   thread_history.rs (projection_state, apply_projection,
   apply_change_set, delete_thread; SQL below is verbatim
   with bound parameters rendered as hex literals through
   the transcribed sqlite engine), thread-store/src/local/
   thread_history_materialization.rs (durable-prefix scan:
   complete lines only, ordinal gap/duplicate/missing/
   unknown-line handling, fallback timestamp rule).

   The recorder entry (Codex_binary_protocol_entry) calls
   [project_rollout_file] wherever it already reconciles the
   state-db threads row, warn-and-continue like upstream.
   Root/app-server may also call it directly for read-path
   catch-up. Subscriber turn-change notifications are the
   app-server track's surface and are not emitted here.

   Reuse (iron rule): change sets from
   Codex_live_thread_projection, sqlite engine + migrations
   from Codex_state_db, RFC3339 parsing from
   Codex_rollout_thread_list, JSON from Codex_json. ococ has
   no thread-history projection. *)

module J = Codex_json
module Db = Codex_state_db
module Live = Codex_live_thread_projection

let str_field j key = Option.value (J.opt_string j key) ~default:""

(* ---------- durable rollout scan ---------- *)

type rollout_line_span = {
  line_start : int;
  line_end : int; (* includes the terminating newline *)
  line_text : string;
}

(* Complete lines of the durable prefix: a trailing partial
   line (writer mid-append) is not projected and does not
   advance the checkpoint. *)
let complete_lines contents =
  let len = String.length contents in
  let rec scan start acc =
    if start >= len then List.rev acc
    else
      match String.index_from_opt contents start '\n' with
      | None -> List.rev acc
      | Some newline ->
          let line_end = newline + 1 in
          scan line_end
            ({ line_start = start;
               line_end;
               line_text = String.sub contents start (newline - start) }
             :: acc)
  in
  scan 0 []

let read_file path =
  try
    let ic = open_in_bin path in
    let contents = In_channel.input_all ic in
    close_in ic;
    Ok contents
  with Sys_error message -> Error message

(* Thread id from the session_meta record (payload.id);
   resume/fork files keep it as the first durable line. *)
let thread_id_of_lines lines =
  let rec find = function
    | [] -> None
    | span :: rest -> (
        match J.of_string_result span.line_text with
        | Ok line when str_field line "type" = "session_meta" -> (
            match J.find "payload" line with
            | Some payload -> J.opt_string payload "id"
            | None -> None)
        | _ -> find rest)
  in
  find lines

(* ---------- checkpoint ---------- *)

type projection_state = { next_byte_offset : int; next_ordinal : int }

let projection_state ~codex_home thread_id =
  let db = Db.db_path ~codex_home Db.Db_thread_history in
  if not (Sys.file_exists db) then Ok None
  else
    match
      Db.query db
        [ "next_rollout_byte_offset"; "next_rollout_ordinal" ]
        (Printf.sprintf
           "FROM thread_history_projection_state WHERE thread_id = %s"
           (Db.sql_text thread_id))
    with
    | Error e -> Error e
    | Ok [] -> Ok None
    | Ok ([ Some offset; Some ordinal ] :: _) -> (
        match (int_of_string_opt offset, int_of_string_opt ordinal) with
        | Some next_byte_offset, Some next_ordinal ->
            if next_byte_offset < 0 then
              Error
                (Printf.sprintf
                   "thread history projection for %s has a negative byte \
                    offset"
                   thread_id)
            else if next_ordinal < 0 then
              Error
                (Printf.sprintf
                   "thread history projection for %s has a negative ordinal"
                   thread_id)
            else Ok (Some { next_byte_offset; next_ordinal })
        | _ -> Error "thread history projection checkpoint is not numeric")
    | Ok _ -> Error "thread history projection checkpoint row is malformed"

(* ---------- SQL rendering (thread_history.rs verbatim) ---------- *)

let sql_opt_text = Db.sql_text_opt
let sql_opt_int64 = function None -> "NULL" | Some n -> Int64.to_string n
let sql_opt_int = function None -> "NULL" | Some n -> string_of_int n

let turn_statements ~thread_id ~ordinal ~line_start ~line_end turn =
  let turn_id = str_field turn "turnId" in
  let status = str_field turn "status" in
  let terminal =
    match status with
    | "completed" | "interrupted" | "failed" -> true
    | _ -> false
  in
  let error_json =
    match J.find "error" turn with
    | None | Some J.Null -> None
    | Some error -> Some (J.to_string error)
  in
  [ Printf.sprintf
      "INSERT INTO thread_turns (thread_id, turn_id, client_turn_id, \
       root_turn_id, rollout_ordinal, rollout_byte_offset, \
       rollout_end_ordinal, rollout_end_byte_offset, status, error_json, \
       started_at, completed_at, duration_ms) VALUES (%s, %s, %s, %s, %d, \
       %d, %s, %s, %s, %s, %s, %s, %s) ON CONFLICT(thread_id, turn_id) DO \
       UPDATE SET root_turn_id = COALESCE(thread_turns.root_turn_id, \
       excluded.root_turn_id), rollout_end_ordinal = \
       excluded.rollout_end_ordinal, rollout_end_byte_offset = \
       excluded.rollout_end_byte_offset, status = excluded.status, \
       error_json = excluded.error_json, started_at = excluded.started_at, \
       completed_at = excluded.completed_at, duration_ms = \
       excluded.duration_ms WHERE thread_turns.rollout_end_ordinal IS NULL \
       AND thread_turns.status = 'inProgress';"
      (Db.sql_text thread_id) (Db.sql_text turn_id)
      (sql_opt_text (J.opt_string turn "clientTurnId"))
      (sql_opt_text (J.opt_string turn "rootTurnId"))
      ordinal line_start
      (sql_opt_int (if terminal then Some ordinal else None))
      (sql_opt_int (if terminal then Some line_end else None))
      (Db.sql_text status) (sql_opt_text error_json)
      (sql_opt_int64 (J.opt_int64 turn "startedAt"))
      (sql_opt_int64 (J.opt_int64 turn "completedAt"))
      (sql_opt_int64 (J.opt_int64 turn "durationMs"));
    (* Review turns can persist completed items before their
       turn lifecycle record; fill summary ids from item rows. *)
    Printf.sprintf
      "UPDATE thread_turns SET first_user_item_id = \
       COALESCE(first_user_item_id, (SELECT item_id FROM thread_items WHERE \
       thread_id = %s AND turn_id = %s AND (item_type = 'userMessage' OR \
       (item_type = '' AND json_extract(item_json, '$.type') = \
       'userMessage')) ORDER BY rollout_ordinal LIMIT 1)), \
       final_agent_item_id = COALESCE((SELECT item_id FROM thread_items \
       WHERE thread_id = %s AND turn_id = %s AND (item_type = \
       'agentMessage' OR (item_type = '' AND json_extract(item_json, \
       '$.type') = 'agentMessage')) AND json_extract(item_json, '$.phase') \
       = 'final_answer' ORDER BY rollout_ordinal DESC LIMIT 1), CASE WHEN \
       status IN ('completed', 'interrupted', 'failed') THEN (SELECT \
       item_id FROM thread_items WHERE thread_id = %s AND turn_id = %s AND \
       (item_type = 'agentMessage' OR (item_type = '' AND \
       json_extract(item_json, '$.type') = 'agentMessage')) AND \
       json_extract(item_json, '$.phase') IS NULL ORDER BY rollout_ordinal \
       DESC LIMIT 1) END, final_agent_item_id) WHERE thread_id = %s AND \
       turn_id = %s AND (rollout_end_ordinal = %d OR status = \
       'inProgress');"
      (Db.sql_text thread_id) (Db.sql_text turn_id) (Db.sql_text thread_id)
      (Db.sql_text turn_id) (Db.sql_text thread_id) (Db.sql_text turn_id)
      (Db.sql_text thread_id) (Db.sql_text turn_id) ordinal ]

let strip_item_times item =
  match item with
  | J.Object fields ->
      J.Object
        (List.filter
           (fun (key, _) -> key <> "startedAtMs" && key <> "completedAtMs")
           fields)
  | other -> other

let item_statements ~thread_id ~ordinal ~fallback_created_at_ms change =
  let turn_id = str_field change "turnId" in
  let item =
    Option.value (J.find "item" change) ~default:(J.Object [])
  in
  let started_at_ms = J.opt_int64 item "startedAtMs" in
  let completed_at_ms = J.opt_int64 item "completedAtMs" in
  match
    match started_at_ms with
    | Some _ as started -> started
    | None -> fallback_created_at_ms
  with
  | None ->
      Error
        (Printf.sprintf
           "thread history projection for %s is missing an item creation \
            timestamp"
           thread_id)
  | Some created_at_ms ->
      let item_id = str_field item "id" in
      let item_json = J.to_string (strip_item_times item) in
      let insert =
        Printf.sprintf
          "INSERT INTO thread_items (thread_id, turn_id, item_id, \
           rollout_ordinal, updated_at_ordinal, created_at_ms, \
           started_at_ms, completed_at_ms, item_type, item_json) VALUES \
           (%s, %s, %s, %d, %d, %Ld, %s, %s, json_extract(%s, '$.type'), \
           %s) ON CONFLICT(thread_id, turn_id, item_id) DO UPDATE SET \
           updated_at_ordinal = excluded.updated_at_ordinal, started_at_ms \
           = COALESCE(thread_items.started_at_ms, excluded.started_at_ms), \
           completed_at_ms = COALESCE(thread_items.completed_at_ms, \
           excluded.completed_at_ms), item_type = excluded.item_type, \
           item_json = excluded.item_json;"
          (Db.sql_text thread_id) (Db.sql_text turn_id)
          (Db.sql_text item_id) ordinal ordinal created_at_ms
          (sql_opt_int64 started_at_ms) (sql_opt_int64 completed_at_ms)
          (Db.sql_text item_json) (Db.sql_text item_json)
      in
      let payload = strip_item_times item in
      let summary =
        match str_field payload "type" with
        | "userMessage" ->
            [ Printf.sprintf
                "UPDATE thread_turns SET first_user_item_id = %s WHERE \
                 thread_id = %s AND turn_id = %s AND first_user_item_id IS \
                 NULL AND rollout_end_ordinal IS NULL AND status = \
                 'inProgress' AND (1 OR NOT EXISTS (SELECT 1 FROM \
                 thread_items WHERE thread_id = %s AND turn_id = %s AND \
                 rollout_ordinal < %d AND item_type <> \
                 'contextCompaction'));"
                (Db.sql_text item_id) (Db.sql_text thread_id)
                (Db.sql_text turn_id) (Db.sql_text thread_id)
                (Db.sql_text turn_id) ordinal ]
        | "functionCallOutput" when Live.is_delivered_prompt payload ->
            [ Printf.sprintf
                "UPDATE thread_turns SET first_user_item_id = %s WHERE \
                 thread_id = %s AND turn_id = %s AND first_user_item_id IS \
                 NULL AND rollout_end_ordinal IS NULL AND status = \
                 'inProgress' AND (0 OR NOT EXISTS (SELECT 1 FROM \
                 thread_items WHERE thread_id = %s AND turn_id = %s AND \
                 rollout_ordinal < %d AND item_type <> \
                 'contextCompaction'));"
                (Db.sql_text item_id) (Db.sql_text thread_id)
                (Db.sql_text turn_id) (Db.sql_text thread_id)
                (Db.sql_text turn_id) ordinal ]
        | "agentMessage"
          when J.opt_string payload "phase" = Some "final_answer" ->
            [ Printf.sprintf
                "UPDATE thread_turns SET final_agent_item_id = %s WHERE \
                 thread_id = %s AND turn_id = %s AND rollout_end_ordinal \
                 IS NULL AND status = 'inProgress';"
                (Db.sql_text item_id) (Db.sql_text thread_id)
                (Db.sql_text turn_id) ]
        | _ -> []
      in
      Ok (insert :: summary)

let realtime_statement ~thread_id ~ordinal ~fallback_created_at_ms payload =
  match fallback_created_at_ms with
  | None -> Error "realtime rollout item is missing its timestamp"
  | Some created_at_ms ->
      let item_json = J.to_string payload in
      Ok
        (Printf.sprintf
           "INSERT INTO thread_realtime_items (thread_id, item_id, \
            rollout_ordinal, created_at_ms, item_type, item_json) VALUES \
            (%s, %s, %d, %Ld, json_extract(%s, '$.type'), %s) ON \
            CONFLICT(thread_id, item_id) DO NOTHING;"
           (Db.sql_text thread_id)
           (Db.sql_text (str_field payload "id"))
           ordinal created_at_ms (Db.sql_text item_json)
           (Db.sql_text item_json))

let checkpoint_statement ~thread_id ~next_offset ~next_ordinal
    ~items_changed =
  Printf.sprintf
    "INSERT INTO thread_history_projection_state (thread_id, \
     next_rollout_byte_offset, next_rollout_ordinal, items_revision, \
     items_revision_byte_offset) VALUES (%s, %d, %d, hex(randomblob(16)), \
     %d) ON CONFLICT(thread_id) DO UPDATE SET items_revision = CASE WHEN \
     %d OR items_revision_byte_offset IS NOT next_rollout_byte_offset THEN \
     excluded.items_revision ELSE items_revision END, \
     items_revision_byte_offset = excluded.next_rollout_byte_offset, \
     next_rollout_byte_offset = excluded.next_rollout_byte_offset, \
     next_rollout_ordinal = excluded.next_rollout_ordinal;"
    (Db.sql_text thread_id) next_offset next_ordinal next_offset
    (if items_changed then 1 else 0)

(* ---------- materialization ---------- *)

let fallback_ms_of_line line =
  match J.opt_string line "timestamp" with
  | None -> None
  | Some timestamp -> (
      match Codex_rollout_thread_list.parse_rfc3339 timestamp with
      | None -> None
      | Some ts ->
          Some
            (Int64.add
               (Int64.mul ts.Codex_rollout_thread_list.ts_secs 1000L)
               (Int64.of_int
                  (ts.Codex_rollout_thread_list.ts_nanos / 1_000_000))))

(* Project every complete durable line at or after the
   checkpoint into the thread_history db in one transaction.
   Ordinal anomalies mirror materialization.rs: unknown or
   ordinal-less lines advance only the byte checkpoint,
   duplicate/regressed ordinals are skipped, forward gaps
   become skipped ranges, and a line needing a fallback
   timestamp it does not parse as skips its ordinal. *)
let project_rollout_file ~codex_home ?thread_id rollout_path =
  match read_file rollout_path with
  | Error _ as error -> error
  | Ok contents -> (
      let lines = complete_lines contents in
      let thread_id =
        match thread_id with
        | Some id -> Some id
        | None -> thread_id_of_lines lines
      in
      match thread_id with
      | None -> Ok ()
      | Some thread_id -> (
          match Db.init_db ~codex_home Db.Db_thread_history with
          | Error e -> Error e
          | Ok db -> (
              match projection_state ~codex_home thread_id with
              | Error e -> Error e
              | Ok checkpoint ->
                  let expected_offset, initial_ordinal =
                    match checkpoint with
                    | Some state ->
                        (state.next_byte_offset, state.next_ordinal)
                    | None -> (0, 0)
                  in
                  let durable_end =
                    match List.rev lines with
                    | [] -> 0
                    | last :: _ -> last.line_end
                  in
                  if durable_end < expected_offset then
                    Error "durable rollout shrank during projection"
                  else if durable_end = expected_offset then Ok ()
                  else
                    let statements = ref [] in
                    let items_changed = ref false in
                    let next_ordinal = ref initial_ordinal in
                    let failure = ref None in
                    let push statement =
                      statements := statement :: !statements
                    in
                    List.iter
                      (fun span ->
                        if
                          !failure = None
                          && span.line_end > expected_offset
                        then
                          match J.of_string_result span.line_text with
                          | Error _ ->
                              (* malformed/unknown line: byte
                                 checkpoint only *)
                              ()
                          | Ok line -> (
                              match J.opt_int64 line "ordinal" with
                              | None -> ()
                              | Some ordinal64 ->
                                  let ordinal = Int64.to_int ordinal64 in
                                  if ordinal < !next_ordinal then ()
                                  else
                                    let changes =
                                      Live.project_rollout_line line
                                    in
                                    let realtime_payload =
                                      if str_field line "type"
                                         = "realtime_item"
                                      then J.find "payload" line
                                      else None
                                    in
                                    let needs_fallback =
                                      List.exists
                                        (fun change ->
                                          let item =
                                            Option.value
                                              (J.find "item" change)
                                              ~default:(J.Object [])
                                          in
                                          J.opt_int64 item "startedAtMs"
                                          = None)
                                        changes.Live.changed_items
                                      || realtime_payload <> None
                                    in
                                    let fallback =
                                      if needs_fallback then
                                        fallback_ms_of_line line
                                      else None
                                    in
                                    if needs_fallback && fallback = None
                                    then
                                      (* invalid timestamp: skip
                                         this ordinal range *)
                                      next_ordinal := ordinal + 1
                                    else begin
                                      next_ordinal := ordinal + 1;
                                      if changes.Live.changed_items <> []
                                      then items_changed := true;
                                      List.iter
                                        (fun turn ->
                                          List.iter push
                                            (turn_statements ~thread_id
                                               ~ordinal
                                               ~line_start:span.line_start
                                               ~line_end:span.line_end turn))
                                        changes.Live.changed_turns;
                                      List.iter
                                        (fun change ->
                                          match
                                            item_statements ~thread_id
                                              ~ordinal
                                              ~fallback_created_at_ms:fallback
                                              change
                                          with
                                          | Ok sql -> List.iter push sql
                                          | Error e -> failure := Some e)
                                        changes.Live.changed_items;
                                      match realtime_payload with
                                      | None -> ()
                                      | Some payload -> (
                                          match
                                            realtime_statement ~thread_id
                                              ~ordinal
                                              ~fallback_created_at_ms:fallback
                                              payload
                                          with
                                          | Ok sql -> push sql
                                          | Error e -> failure := Some e)
                                    end))
                      lines;
                    match !failure with
                    | Some e -> Error e
                    | None ->
                        let script =
                          String.concat "\n"
                            ("BEGIN IMMEDIATE;"
                             :: List.rev !statements
                             @ [ checkpoint_statement ~thread_id
                                   ~next_offset:durable_end
                                   ~next_ordinal:!next_ordinal
                                   ~items_changed:!items_changed;
                                 "COMMIT;" ])
                        in
                        (match Db.exec_sql db script with
                         | Ok _ -> Ok ()
                         | Error e -> Error e))))

(* delete_thread (thread_history.rs): history rows go in one
   transaction; absent db is a no-op. *)
let delete_thread_history ~codex_home thread_id =
  let db = Db.db_path ~codex_home Db.Db_thread_history in
  if not (Sys.file_exists db) then Ok ()
  else
    let script =
      String.concat "\n"
        [ "BEGIN IMMEDIATE;";
          Printf.sprintf "DELETE FROM thread_items WHERE thread_id = %s;"
            (Db.sql_text thread_id);
          Printf.sprintf
            "DELETE FROM thread_realtime_items WHERE thread_id = %s;"
            (Db.sql_text thread_id);
          Printf.sprintf "DELETE FROM thread_turns WHERE thread_id = %s;"
            (Db.sql_text thread_id);
          Printf.sprintf
            "DELETE FROM thread_history_projection_state WHERE thread_id = \
             %s;"
            (Db.sql_text thread_id);
          "COMMIT;" ]
    in
    match Db.exec_sql db script with Ok _ -> Ok () | Error e -> Error e
