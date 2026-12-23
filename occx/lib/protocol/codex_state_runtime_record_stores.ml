(* State runtime record stores (T2 protocol; transcription
   only, hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/state/src/runtime/{projects,queued_items,
   thread_attachments,thread_sections,thread_section_order,
   thread_read_state,remote_control,rollout_migration,
   external_agent_config_imports,guardian_feedback}.rs -- the
   record-store methods earlier rounds registered but did not
   give bodies under their upstream names (project assignment /
   listing cursor / create-update-move-delete, queue
   change-version/changes/enqueue/page/update/delete/reorder,
   attachment copy/add/remove/owner+attachment paging with
   identity validation and cursors, section create/rename/delete
   and ordering/move position arithmetic, read-state publish and
   compare-and-swap update, remote-control enrollment
   get/upsert/enable/delete, rollout-migration frontier and
   skipped-rollout records, external-agent import history, and
   guardian review feedback retention).

   Representation: each upstream method is transcribed as its
   exact SQL statement(s) with ordered bind values plus the
   pure decision/validation/cursor arithmetic around them, in
   execution order, so a caller can run the plan through the
   Codex_state_db sqlite3-CLI engine (hex CAST literals) or any
   bound-parameter executor without re-deriving semantics.
   Transaction boundaries upstream opens (begin_immediate vs
   read pool) are recorded on the plan. UUID/clock generation
   is injected by the caller, matching upstream's now_v7/now
   call sites.

   Reuse (iron rule): SQL literal encoding, db filenames and
   the queue cap are Codex_state_db unchanged; JSON values are
   Codex_json (ococ lib/json.ml shape). ococ's sqlite store
   carries opencode session/message semantics with no codex
   state-record surface, so nothing is copied from it and there
   is no dune dependency on the ococ library. *)

module J = Codex_json
module Db = Codex_state_db

type bind =
  | Bind_text of string
  | Bind_text_opt of string option
  | Bind_int of int64
  | Bind_int_opt of int64 option
  | Bind_bool of bool

type statement = { sql : string; binds : bind list }

type transaction_kind = Immediate | Read_only | Pool_write

type plan = { transaction : transaction_kind; statements : statement list }

let stmt sql binds = { sql; binds }
let plan transaction statements = { transaction; statements }

(* Render a plan through the state_db hex-literal engine:
   ? placeholders are replaced left-to-right, so quoting is
   impossible by construction (ococ sqlite_store pattern). *)
let render_bind = function
  | Bind_text s -> Db.sql_text s
  | Bind_text_opt s -> Db.sql_text_opt s
  | Bind_int n -> Int64.to_string n
  | Bind_int_opt None -> "NULL"
  | Bind_int_opt (Some n) -> Int64.to_string n
  | Bind_bool b -> if b then "1" else "0"

(* SQLite placeholder semantics: ?NNN binds parameter NNN
   (1-based, repeatable, any order -- upstream model_ids.rs
   ?1..?4 and threads.rs ?1 reuse); a bare ? takes the next
   index after the largest seen so far. Binds are indexed by
   parameter number, so a repeated ?1 renders the same bind
   twice instead of consuming the next one. A placeholder
   with no bind at its index is left literal. *)
let render_statement statement =
  let buf = Buffer.create (String.length statement.sql + 64) in
  let binds = Array.of_list statement.binds in
  let next_index = ref 1 in
  let emit index =
    if index >= 1 && index <= Array.length binds then
      Buffer.add_string buf (render_bind binds.(index - 1))
    else Buffer.add_string buf ("?" ^ string_of_int index)
  in
  let sql = statement.sql in
  let n = String.length sql in
  let i = ref 0 in
  while !i < n do
    if sql.[!i] = '?' then begin
      let j = ref (!i + 1) in
      while !j < n && sql.[!j] >= '0' && sql.[!j] <= '9' do
        incr j
      done;
      if !j > !i + 1 then begin
        let index =
          int_of_string (String.sub sql (!i + 1) (!j - !i - 1))
        in
        if index >= !next_index then next_index := index + 1;
        emit index;
        i := !j
      end
      else begin
        emit !next_index;
        incr next_index;
        incr i
      end
    end
    else begin
      Buffer.add_char buf sql.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let render_plan plan =
  String.concat ";\n" (List.map render_statement plan.statements) ^ ";"

let in_placeholders count =
  String.concat ", " (List.init count (fun _ -> "?"))

(* ================= projects.rs ================= *)

type project_sort_key = Project_position | Project_recency_at
type sort_direction = Sort_asc | Sort_desc

type project_root = { root_path : string }

type project = {
  project_id : string;
  project_name : string;
  project_roots : project_root list;
  project_metadata : (string * string) list;
  project_position : int64;
  project_created_at_ms : int64;
  project_updated_at_ms : int64;
  project_recency_at_ms : int64 option;
}

let project_select =
  "SELECT projects.*,\n    (SELECT MAX(recency_at_ms) FROM threads\n     \
   WHERE project_id = projects.id AND archived = 0) AS recency_at_ms\n    \
   FROM projects"

let thread_has_project_plan thread_id staged_project_id =
  plan Read_only
    [ stmt
        "SELECT COALESCE(\n                (SELECT project_id IS NOT NULL \
         FROM threads WHERE id = ?),\n                EXISTS (SELECT 1 FROM \
         projects WHERE id = ?)\n            )"
        [ Bind_text thread_id; Bind_text_opt staged_project_id ] ]

(* set_thread_project decision order: project existence first
   (bail), then thread existence (None), then update only on
   change; the previous value is the result. *)
type set_thread_project_outcome =
  | Set_project_missing_project of string
  | Set_project_missing_thread
  | Set_project_previous of string option

let set_thread_project_decision ~project_exists ~previous ~project_id =
  match project_id with
  | Some id when not project_exists -> Set_project_missing_project id
  | _ -> (
      match previous with
      | None -> Set_project_missing_thread
      | Some previous -> Set_project_previous previous)

let set_thread_project_plan thread_id project_id =
  let checks =
    (match project_id with
     | Some id ->
         [ stmt "SELECT COUNT(*) FROM projects WHERE id = ?"
             [ Bind_text id ] ]
     | None -> [])
    @ [ stmt "SELECT project_id FROM threads WHERE id = ?"
          [ Bind_text thread_id ] ]
  in
  plan Immediate
    (checks
     @ [ stmt "UPDATE threads SET project_id = ? WHERE id = ?"
           [ Bind_text_opt project_id; Bind_text thread_id ] ])

let project_cursor project sort_key direction =
  match sort_key, direction with
  | Project_position, Sort_asc ->
      (* Retain the existing format for older servers. *)
      Printf.sprintf "%Ld|%s" project.project_position project.project_id
  | _ ->
      let key, value =
        match sort_key with
        | Project_position ->
            ("position", Int64.to_string project.project_position)
        | Project_recency_at ->
            ( "recencyAt",
              match project.project_recency_at_ms with
              | None -> "null"
              | Some v -> Int64.to_string v )
      in
      let direction =
        match direction with Sort_asc -> "asc" | Sort_desc -> "desc"
      in
      Printf.sprintf "v1|%s|%s|%s|%s" key direction value project.project_id

let is_canonical_uuid s =
  String.length s = 36
  && List.for_all
       (fun i ->
         match s.[i] with
         | '-' -> List.mem i [ 8; 13; 18; 23 ]
         | '0' .. '9' | 'a' .. 'f' -> not (List.mem i [ 8; 13; 18; 23 ])
         | _ -> false)
       (List.init 36 Fun.id)

let parse_project_cursor cursor sort_key direction =
  let invalid =
    Error "invalid project cursor: malformed or mismatched sort anchor"
  in
  if String.length cursor > 128 then invalid
  else
    let key =
      match sort_key with
      | Project_position -> "position"
      | Project_recency_at -> "recencyAt"
    in
    let order =
      match direction with Sort_asc -> "asc" | Sort_desc -> "desc"
    in
    let parts = String.split_on_char '|' cursor in
    let value_id =
      match parts with
      | [ value; id ]
        when sort_key = Project_position && direction = Sort_asc ->
          Some (value, id)
      | [ "v1"; cursor_key; cursor_order; value; id ]
        when cursor_key = key && cursor_order = order ->
          Some (value, id)
      | _ -> None
    in
    match value_id with
    | None -> invalid
    | Some (value, id) ->
        let parsed_value =
          if value = "null" && sort_key = Project_recency_at then Ok None
          else
            match Int64.of_string_opt value with
            | Some parsed
              when Int64.to_string parsed = value
                   && not (sort_key = Project_position && parsed < 0L) ->
                Ok (Some parsed)
            | _ -> invalid
        in
        (match parsed_value with
         | Error e -> Error e
         | Ok v ->
             if is_canonical_uuid id then Ok (v, id) else invalid)

let project_order_clause sort_key direction =
  let direction_sql =
    match direction with Sort_asc -> "ASC" | Sort_desc -> "DESC"
  in
  let column =
    match sort_key with
    | Project_position -> "p.position"
    | Project_recency_at -> "p.recency_at_ms IS NULL ASC, p.recency_at_ms"
  in
  Printf.sprintf " ORDER BY %s %s, p.id %s" column direction_sql
    direction_sql

(* project_list_query: pagination precedes root hydration;
   limit+1 rows detect the next page. *)
let project_list_query cursor limit sort_key direction =
  if limit <= 0 then Error "project limit must be positive"
  else
    let column =
      match sort_key with
      | Project_position -> "p.position"
      | Project_recency_at -> "p.recency_at_ms"
    in
    let operator = match direction with Sort_asc -> ">" | Sort_desc -> "<" in
    let base =
      Printf.sprintf
        "WITH project_activity AS (%s), page AS (SELECT * FROM \
         project_activity p"
        project_select
    in
    let where_and_binds =
      match cursor with
      | None -> Ok ("", [])
      | Some cursor -> (
          match parse_project_cursor cursor sort_key direction with
          | Error e -> Error e
          | Ok (Some value, id) ->
              Ok
                ( Printf.sprintf
                    " WHERE (%s %s ? OR (%s = ? AND p.id %s ?)%s)" column
                    operator column operator
                    (if sort_key = Project_recency_at then
                       " OR p.recency_at_ms IS NULL"
                     else ""),
                  [ Bind_int value; Bind_int value; Bind_text id ] )
          | Ok (None, id) ->
              Ok
                ( Printf.sprintf
                    " WHERE p.recency_at_ms IS NULL AND p.id %s ?" operator,
                  [ Bind_text id ] ))
    in
    match where_and_binds with
    | Error e -> Error e
    | Ok (where_clause, binds) ->
        let sql =
          base ^ where_clause
          ^ project_order_clause sort_key direction
          ^ " LIMIT ?"
          ^ ") SELECT p.*, roots.path AS root_path FROM page p \
             LEFT JOIN project_roots roots ON roots.project_id = p.id"
          ^ project_order_clause sort_key direction
          ^ ", roots.position ASC"
        in
        Ok
          (plan Read_only
             [ stmt sql (binds @ [ Bind_int (Int64.of_int (limit + 1)) ]) ])

(* list_projects row folding: consecutive rows sharing an id
   fold roots into one project; overflow row yields cursor. *)
let fold_project_rows rows limit sort_key direction =
  let projects =
    List.fold_left
      (fun acc (project, root_path) ->
        match acc with
        | last :: rest when last.project_id = project.project_id ->
            let roots =
              match root_path with
              | Some path -> last.project_roots @ [ { root_path = path } ]
              | None -> last.project_roots
            in
            { last with project_roots = roots } :: rest
        | _ ->
            let roots =
              match root_path with
              | Some path -> [ { root_path = path } ]
              | None -> []
            in
            { project with project_roots = roots } :: acc)
      [] rows
    |> List.rev
  in
  if List.length projects > limit then
    let kept = List.filteri (fun i _ -> i < limit) projects in
    let anchor = List.nth kept (limit - 1) in
    (kept, Some (project_cursor anchor sort_key direction))
  else (projects, None)

let get_project_plan id =
  plan Read_only
    [ stmt (project_select ^ " WHERE id = ?") [ Bind_text id ];
      stmt
        "SELECT path FROM project_roots WHERE project_id = ? ORDER BY \
         position ASC"
        [ Bind_text id ] ]

let get_project_by_idempotency_key_plan idempotency_key =
  plan Read_only
    [ stmt "SELECT project_id FROM project_idempotency_keys WHERE key = ?"
        [ Bind_text idempotency_key ] ]

let project_idempotency_deleted_error idempotency_key =
  "idempotency key refers to deleted project: " ^ idempotency_key

let replace_roots_statements project_id roots =
  stmt "DELETE FROM project_roots WHERE project_id = ?"
    [ Bind_text project_id ]
  :: List.mapi
       (fun position root ->
         stmt
           "INSERT INTO project_roots (project_id, position, path) VALUES \
            (?, ?, ?)"
           [ Bind_text project_id;
             Bind_int (Int64.of_int position);
             Bind_text root.root_path ])
       roots

let metadata_json metadata =
  J.to_string
    (J.Object
       (List.sort (fun (a, _) (b, _) -> String.compare a b) metadata
        |> List.map (fun (k, v) -> (k, J.String v))))

(* create_project: idempotency replay first, thread existence,
   position = MAX+1 (overflow bails), then insert + roots +
   assignments + idempotency key in one immediate transaction. *)
let create_project_position max_position =
  let base = Option.value max_position ~default:(-1L) in
  if base = Int64.max_int then Error "project position overflow"
  else Ok (Int64.succ base)

let create_project_plan ~id ~name ~roots ~metadata ~thread_ids
    ~idempotency_key ~position ~now_ms =
  plan Immediate
    ([ stmt
         "INSERT INTO projects (id, name, metadata, position, \
          created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?)"
         [ Bind_text id; Bind_text name; Bind_text (metadata_json metadata);
           Bind_int position; Bind_int now_ms; Bind_int now_ms ] ]
     @ replace_roots_statements id roots
     @ List.map
         (fun thread_id ->
           stmt "UPDATE threads SET project_id = ? WHERE id = ?"
             [ Bind_text id; Bind_text thread_id ])
         thread_ids
     @ [ stmt
           "INSERT INTO project_idempotency_keys (key, project_id, \
            created_at_ms) VALUES (?, ?, ?)"
           [ Bind_text idempotency_key; Bind_text id; Bind_int now_ms ] ])

(* update_project: unchanged triple is a no-op (rollback,
   changed=false); roots replaced only when they differ. *)
let update_project_decision current name roots metadata =
  let next_name = Option.value name ~default:current.project_name in
  let next_roots = Option.value roots ~default:current.project_roots in
  let next_metadata =
    Option.value metadata ~default:current.project_metadata
  in
  if
    next_name = current.project_name
    && next_roots = current.project_roots
    && next_metadata = current.project_metadata
  then None
  else Some (next_name, next_roots, next_metadata)

let update_project_plan current next_name next_roots next_metadata now_ms =
  plan Immediate
    ([ stmt
         "UPDATE projects SET name = ?, metadata = ?, updated_at_ms = ? \
          WHERE id = ?"
         [ Bind_text next_name; Bind_text (metadata_json next_metadata);
           Bind_int now_ms; Bind_text current.project_id ] ]
     @
     if next_roots <> current.project_roots then
       replace_roots_statements current.project_id next_roots
     else [])

(* move_project: reorder ids, no-op detection, renumber all
   positions, stamp only the moved project's updated_at. *)
let move_project_order project_ids project_id before_project_id =
  if not (List.mem project_id project_ids) then Ok None
  else if before_project_id = Some project_id then
    Error
      (Printf.sprintf "project %s cannot be moved before itself" project_id)
  else
    let without = List.filter (fun id -> id <> project_id) project_ids in
    let insert_at =
      match before_project_id with
      | None -> Ok (List.length without)
      | Some before -> (
          let rec find i = function
            | [] -> Error ("before project not found: " ^ before)
            | id :: _ when id = before -> Ok i
            | _ :: rest -> find (i + 1) rest
          in
          find 0 without)
    in
    match insert_at with
    | Error e -> Error e
    | Ok index ->
        let rec insert i = function
          | [] -> [ project_id ]
          | x :: rest as xs ->
              if i = 0 then project_id :: xs else x :: insert (i - 1) rest
        in
        let reordered = insert index without in
        Ok (Some (reordered <> project_ids, reordered))

let move_project_plan reordered project_id now_ms =
  plan Immediate
    (List.mapi
       (fun position id ->
         stmt "UPDATE projects SET position = ? WHERE id = ?"
           [ Bind_int (Int64.of_int position); Bind_text id ])
       reordered
     @ [ stmt "UPDATE projects SET updated_at_ms = ? WHERE id = ?"
           [ Bind_int now_ms; Bind_text project_id ] ])

let delete_project_plan id =
  plan Immediate
    [ stmt "SELECT COUNT(*) FROM projects WHERE id = ?" [ Bind_text id ];
      stmt
        "SELECT id FROM threads WHERE project_id = ? AND archived = 0 \
         ORDER BY id ASC"
        [ Bind_text id ];
      stmt
        "SELECT id FROM threads WHERE project_id = ? AND archived = 1 \
         ORDER BY id ASC"
        [ Bind_text id ];
      stmt "UPDATE threads SET project_id = NULL WHERE project_id = ?"
        [ Bind_text id ];
      stmt "DELETE FROM projects WHERE id = ?" [ Bind_text id ] ]

(* ================= queued_items.rs ================= *)

let max_queue_items = Db.max_queue_items

type queued_user_submission_record = {
  queued_id : string;
  queued_thread_id : string;
  queued_payload_json : string;
}

let change_version_plan =
  plan Read_only [ stmt "PRAGMA data_version" [] ]

let changes_since_plan revision thread_ids =
  if thread_ids = [] then None
  else
    Some
      (plan Read_only
         [ stmt
             (Printf.sprintf
                "SELECT thread_id, revision FROM queued_thread_revisions \
                 WHERE revision > ? AND thread_id IN (%s) ORDER BY revision"
                (in_placeholders (List.length thread_ids)))
             (Bind_int revision
              :: List.map (fun id -> Bind_text id) thread_ids) ])

let enqueue_plan ~id ~thread_id ~payload_json ~now_ms =
  plan Pool_write
    [ stmt
        "INSERT INTO queued_items (\n                id, thread_id, \
         payload_json, queue_order,\n                created_at_ms, \
         updated_at_ms\n             )\n             SELECT ?, ?, ?,\n        \
         COALESCE((SELECT MAX(queue_order) FROM queued_items WHERE \
         thread_id = ?), -1) + 1,\n                    ?, ?\n             \
         WHERE (SELECT COUNT(*) FROM queued_items WHERE thread_id = ?) < ?\n \
         RETURNING id, thread_id, payload_json"
        [ Bind_text id; Bind_text thread_id; Bind_text payload_json;
          Bind_text thread_id; Bind_int now_ms; Bind_int now_ms;
          Bind_text thread_id; Bind_int (Int64.of_int max_queue_items) ] ]

let queued_list_page_plan thread_id offset limit =
  plan Read_only
    [ stmt
        "SELECT id, thread_id, payload_json\n             FROM queued_items\n \
         WHERE thread_id = ?\n             ORDER BY queue_order LIMIT ? \
         OFFSET ?"
        [ Bind_text thread_id; Bind_int (Int64.of_int limit);
          Bind_int (Int64.of_int offset) ] ]

let queued_update_plan thread_id item_id payload_json now_ms =
  plan Pool_write
    [ stmt
        "UPDATE queued_items\n             SET payload_json = ?, \
         updated_at_ms = ?\n             WHERE thread_id = ? AND id = ?\n \
         RETURNING id, thread_id, payload_json"
        [ Bind_text payload_json; Bind_int now_ms; Bind_text thread_id;
          Bind_text item_id ] ]

let queued_delete_plan thread_id item_id =
  plan Pool_write
    [ stmt "DELETE FROM queued_items WHERE thread_id = ? AND id = ?"
        [ Bind_text thread_id; Bind_text item_id ] ]

let delete_thread_queue_plan thread_id =
  plan Pool_write
    [ stmt "DELETE FROM queued_items WHERE thread_id = ?"
        [ Bind_text thread_id ] ]

(* reorder: requested ids must be exactly the queued set;
   new orders start above the current maximum so the unique
   order constraint never collides mid-transaction. *)
let queued_reorder_decision rows ordered_ids =
  let expected = List.sort String.compare (List.map fst rows) in
  let requested = List.sort String.compare ordered_ids in
  if expected <> requested then
    Error "queue reorder must include every queued submission exactly once"
  else
    let max_queue_order =
      match List.rev rows with (_, order) :: _ -> order | [] -> -1L
    in
    Ok
      (List.mapi
         (fun index item_id ->
           (item_id, Int64.add max_queue_order (Int64.of_int (index + 1))))
         ordered_ids)

let queued_reorder_plan thread_id assignments now_ms =
  plan Immediate
    (List.map
       (fun (item_id, queue_order) ->
         stmt
           "UPDATE queued_items SET queue_order = ?, updated_at_ms = ?\n \
            WHERE thread_id = ? AND id = ?"
           [ Bind_int queue_order; Bind_int now_ms; Bind_text thread_id;
             Bind_text item_id ])
       assignments)

(* ================= thread_attachments.rs ================= *)

let max_thread_attachment_payload_bytes = 64 * 1024
let max_thread_attachment_type_bytes = 256
let max_thread_attachment_identity_key_bytes = 256
let max_thread_attachment_list_page_size = 100
let max_thread_attachments_per_thread = 100

type thread_attachment = {
  attachment_id : string;
  attachment_thread_id : string;
  attachment_type : string;
  attachment_identity_key : string;
  attachment_payload : J.t;
  attachment_created_at : int64;
}

type add_thread_attachment_outcome =
  | Attachment_created of thread_attachment
  | Attachment_existing of thread_attachment

type remove_thread_attachment_outcome =
  | Attachment_removed of thread_attachment
  | Attachment_not_found

type thread_attachment_archive_filter =
  | Attachment_all
  | Attachment_non_archived
  | Attachment_archived

let validate_attachment_identity attachment_type identity_key =
  if String.trim attachment_type = "" then
    Error "invalid thread attachment request: attachment type must not be empty"
  else if String.length attachment_type > max_thread_attachment_type_bytes then
    Error
      (Printf.sprintf
         "invalid thread attachment request: attachment type exceeds %d \
          bytes"
         max_thread_attachment_type_bytes)
  else if String.trim identity_key = "" then
    Error
      "invalid thread attachment request: attachment identity key must not \
       be empty"
  else if
    String.length identity_key > max_thread_attachment_identity_key_bytes
  then
    Error
      (Printf.sprintf
         "invalid thread attachment request: attachment identity key \
          exceeds %d bytes"
         max_thread_attachment_identity_key_bytes)
  else Ok ()

let validate_attachment_payload payload =
  let serialized = J.to_string payload in
  if String.length serialized > max_thread_attachment_payload_bytes then
    Error
      (Printf.sprintf
         "invalid thread attachment request: attachment payload exceeds %d \
          bytes"
         max_thread_attachment_payload_bytes)
  else Ok serialized

let validate_attachment_page_limit limit =
  if limit < 1 || limit > max_thread_attachment_list_page_size then
    Error
      (Printf.sprintf
         "invalid thread attachment request: page limit must be between 1 \
          and %d"
         max_thread_attachment_list_page_size)
  else Ok ()

let attachment_insert_statement attachment serialized_payload =
  stmt
    "INSERT INTO thread_attachments (id, thread_id, attachment_type, \
     identity_key, payload, created_at) VALUES (?, ?, ?, ?, ?, ?)"
    [ Bind_text attachment.attachment_id;
      Bind_text attachment.attachment_thread_id;
      Bind_text attachment.attachment_type;
      Bind_text attachment.attachment_identity_key;
      Bind_text serialized_payload;
      Bind_int attachment.attachment_created_at ]

let copy_thread_attachments_plan source_thread_id destination_thread_id
    copied_rows new_ids created_at =
  plan Immediate
    ([ stmt "SELECT 1 FROM threads WHERE id = ?"
         [ Bind_text destination_thread_id ];
       stmt
         "SELECT attachment_type, identity_key, payload FROM \
          thread_attachments WHERE thread_id = ? ORDER BY created_at, id"
         [ Bind_text source_thread_id ] ]
     @ List.map2
         (fun (attachment_type, identity_key, payload) id ->
           stmt
             "INSERT INTO thread_attachments (id, thread_id, \
              attachment_type, identity_key, payload, created_at) VALUES \
              (?, ?, ?, ?, ?, ?)"
             [ Bind_text id; Bind_text destination_thread_id;
               Bind_text attachment_type; Bind_text identity_key;
               Bind_text payload; Bind_int created_at ])
         copied_rows new_ids)

let add_thread_attachment_checks_plan thread_id attachment_type identity_key =
  plan Immediate
    [ stmt "SELECT 1 FROM threads WHERE id = ?" [ Bind_text thread_id ];
      stmt
        "SELECT id, thread_id, attachment_type, identity_key, payload, \
         created_at FROM thread_attachments WHERE thread_id = ? AND \
         attachment_type = ? AND identity_key = ?"
        [ Bind_text thread_id; Bind_text attachment_type;
          Bind_text identity_key ];
      stmt "SELECT COUNT(*) FROM thread_attachments WHERE thread_id = ?"
        [ Bind_text thread_id ] ]

let add_thread_attachment_capacity_decision identity_count =
  if identity_count >= max_thread_attachments_per_thread then
    Error
      (Printf.sprintf
         "invalid thread attachment request: thread attachment identity \
          count exceeds %d"
         max_thread_attachments_per_thread)
  else Ok ()

let remove_thread_attachment_plan thread_id attachment_type identity_key =
  plan Immediate
    [ stmt "SELECT 1 FROM threads WHERE id = ?" [ Bind_text thread_id ];
      stmt
        "DELETE FROM thread_attachments WHERE thread_id = ? AND \
         attachment_type = ? AND identity_key = ? RETURNING id, thread_id, \
         attachment_type, identity_key, payload, created_at"
        [ Bind_text thread_id; Bind_text attachment_type;
          Bind_text identity_key ] ]

type attachment_threads_cursor = {
  cursor_attachment_type : string;
  cursor_identity_key : string;
  cursor_archived : bool option;
  cursor_thread_id : string;
}

let attachment_threads_cursor_to_json cursor =
  J.to_string
    (J.Object
       [ ("attachment_type", J.String cursor.cursor_attachment_type);
         ("identity_key", J.String cursor.cursor_identity_key);
         ( "archived",
           match cursor.cursor_archived with
           | None -> J.Null
           | Some b -> J.Bool b );
         ("thread_id", J.String cursor.cursor_thread_id) ])

let attachment_threads_cursor_of_json text =
  match J.of_string_result text with
  | Error _ ->
      Error "invalid thread attachment request: invalid pagination cursor"
  | Ok j -> (
      match
        J.opt_string j "attachment_type", J.opt_string j "identity_key",
        J.opt_string j "thread_id"
      with
      | Some attachment_type, Some identity_key, Some thread_id ->
          Ok
            { cursor_attachment_type = attachment_type;
              cursor_identity_key = identity_key;
              cursor_archived = J.opt_bool j "archived";
              cursor_thread_id = thread_id }
      | _ ->
          Error
            "invalid thread attachment request: invalid pagination cursor")

let archive_filter_value = function
  | Attachment_all -> None
  | Attachment_non_archived -> Some false
  | Attachment_archived -> Some true

let list_thread_attachment_threads_plan attachment_type identity_key
    archive_filter cursor limit =
  match validate_attachment_identity attachment_type identity_key with
  | Error e -> Error e
  | Ok () -> (
      match validate_attachment_page_limit limit with
      | Error e -> Error e
      | Ok () ->
          let archived = archive_filter_value archive_filter in
          let anchor =
            match cursor with
            | None -> Ok None
            | Some text -> (
                match attachment_threads_cursor_of_json text with
                | Error e -> Error e
                | Ok anchor ->
                    if
                      anchor.cursor_attachment_type <> attachment_type
                      || anchor.cursor_identity_key <> identity_key
                      || anchor.cursor_archived <> archived
                    then
                      Error
                        "invalid thread attachment request: invalid \
                         pagination cursor"
                    else Ok (Some anchor))
          in
          (match anchor with
           | Error e -> Error e
           | Ok anchor ->
               let sql = ref
                   "SELECT thread_attachments.thread_id, threads.archived \
                    FROM thread_attachments JOIN threads ON threads.id = \
                    thread_attachments.thread_id WHERE \
                    thread_attachments.attachment_type = ? AND \
                    thread_attachments.identity_key = ?"
               in
               let binds =
                 ref [ Bind_text attachment_type; Bind_text identity_key ]
               in
               (match archived with
                | Some archived ->
                    sql := !sql ^ " AND threads.archived = ?";
                    binds := !binds @ [ Bind_bool archived ]
                | None -> ());
               (match anchor with
                | Some anchor ->
                    sql := !sql ^ " AND thread_attachments.thread_id > ?";
                    binds := !binds @ [ Bind_text anchor.cursor_thread_id ]
                | None -> ());
               sql :=
                 !sql
                 ^ " ORDER BY thread_attachments.thread_id ASC LIMIT ?";
               binds := !binds @ [ Bind_int (Int64.of_int (limit + 1)) ];
               Ok (plan Read_only [ stmt !sql !binds ])))

let parse_attachment_cursor cursor =
  match String.split_on_char '|' cursor with
  | [ thread_id; created_at; attachment_id ] -> (
      match Int64.of_string_opt created_at with
      | Some created_at when is_canonical_uuid attachment_id ->
          Ok (thread_id, created_at, attachment_id)
      | _ ->
          Error
            "invalid thread attachment request: invalid pagination cursor")
  | _ -> Error "invalid thread attachment request: invalid pagination cursor"

let list_thread_attachments_plan thread_id cursor limit =
  match validate_attachment_page_limit limit with
  | Error e -> Error e
  | Ok () -> (
      let anchor =
        match cursor with
        | None -> Ok None
        | Some text -> (
            match parse_attachment_cursor text with
            | Error e -> Error e
            | Ok ((cursor_thread_id, _, _) as anchor) ->
                if cursor_thread_id <> thread_id then
                  Error
                    "invalid thread attachment request: invalid pagination \
                     cursor"
                else Ok (Some anchor))
      in
      match anchor with
      | Error e -> Error e
      | Ok anchor ->
          let sql =
            "SELECT id, thread_id, attachment_type, identity_key, payload, \
             created_at FROM thread_attachments WHERE thread_id = ?"
            ^ (match anchor with
               | Some _ -> " AND (created_at, id) > (?, ?)"
               | None -> "")
            ^ " ORDER BY created_at ASC, id ASC LIMIT ?"
          in
          let binds =
            [ Bind_text thread_id ]
            @ (match anchor with
               | Some (_, created_at, attachment_id) ->
                   [ Bind_int created_at; Bind_text attachment_id ]
               | None -> [])
            @ [ Bind_int (Int64.of_int (limit + 1)) ]
          in
          Ok (plan Read_only [ stmt sql binds ]))

let attachment_page_next_cursor attachments limit =
  if List.length attachments > limit then
    let kept = List.filteri (fun i _ -> i < limit) attachments in
    match List.rev kept with
    | last :: _ ->
        ( kept,
          Some
            (Printf.sprintf "%s|%Ld|%s" last.attachment_thread_id
               last.attachment_created_at last.attachment_id) )
    | [] -> (kept, None)
  else (attachments, None)

(* ================= thread_sections.rs / order ================= *)

let pinned_thread_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let pinned_thread_section_name = "Pinned"
let section_position_gap = 1_000_000L

type thread_section = {
  section_id : string;
  section_name : string;
  section_appearance : J.t option;
}

let create_thread_section_plan section =
  plan Pool_write
    [ stmt
        "INSERT INTO thread_sections (id, name, appearance) VALUES (?, ?, ?)"
        [ Bind_text section.section_id; Bind_text section.section_name;
          Bind_text_opt (Option.map J.to_string section.section_appearance) ] ]

let rename_thread_section_plan id name appearance =
  if id = pinned_thread_section_id then
    Error "built-in pinned thread section cannot be renamed"
  else
    let replace_appearance = appearance <> None in
    let appearance_value =
      match appearance with
      | Some (Some value) -> Some (J.to_string value)
      | _ -> None
    in
    Ok
      (plan Pool_write
         [ stmt
             "UPDATE thread_sections SET name = ?, appearance = CASE WHEN \
              ? THEN ? ELSE appearance END WHERE id = ? RETURNING id, \
              name, appearance"
             [ Bind_text name; Bind_bool replace_appearance;
               Bind_text_opt appearance_value; Bind_text id ] ])

let delete_thread_section_plan id =
  if id = pinned_thread_section_id then
    Error "built-in pinned thread section cannot be deleted"
  else
    Ok
      (plan Immediate
         [ stmt
             "UPDATE threads SET section_position = NULL, \
              section_entered_at_ms = NULL WHERE thread_section_id = ?"
             [ Bind_text id ];
           stmt "DELETE FROM thread_sections WHERE id = ?" [ Bind_text id ] ])

let get_thread_section_ordering_plan thread_ids =
  if thread_ids = [] then None
  else
    Some
      (plan Read_only
         [ stmt
             (Printf.sprintf
                "SELECT id, section_position, section_entered_at_ms FROM \
                 threads WHERE id IN (%s)"
                (in_placeholders (List.length thread_ids)))
             (List.map (fun id -> Bind_text id) thread_ids) ])

let get_thread_section_plan id =
  plan Read_only
    [ stmt "SELECT id, name, appearance FROM thread_sections WHERE id = ?"
        [ Bind_text id ] ]

let list_thread_sections_plan cursor limit =
  let page_size = max limit 1 in
  ( page_size,
    plan Read_only
      [ stmt
          "SELECT id, name, appearance\nFROM thread_sections\nWHERE (? IS \
           NULL OR id > ?)\nORDER BY id\nLIMIT ?"
          [ Bind_text_opt cursor; Bind_text_opt cursor;
            Bind_int (Int64.of_int (page_size + 1)) ] ] )

let section_page_next_cursor sections page_size =
  if List.length sections > page_size then
    let kept = List.filteri (fun i _ -> i < page_size) sections in
    ( kept,
      match List.rev kept with
      | last :: _ -> Some last.section_id
      | [] -> None )
  else (sections, None)

(* section_move_position arithmetic: midpoint of the gap before
   the anchor, half the anchor at the head, or max+gap when
   appending; None means renumber once and retry. *)
let section_move_position_decision ~before_position ~lower_position
    ~max_position =
  match before_position with
  | Some upper -> (
      match lower_position with
      | Some lower when Int64.sub upper lower > 1L ->
          Some (Int64.add lower (Int64.div (Int64.sub upper lower) 2L))
      | Some _ -> None
      | None when upper > 1L -> Some (Int64.div upper 2L)
      | None -> None)
  | None ->
      let base = Option.value max_position ~default:0L in
      if base > Int64.sub Int64.max_int section_position_gap then None
      else Some (Int64.add base section_position_gap)

let renumber_section_positions_plan section excluded_thread_id =
  plan Immediate
    [ stmt
        "UPDATE threads\nSET section_position = ranked.position\nFROM (\n \
         SELECT id,\n           ROW_NUMBER() OVER (ORDER BY \
         section_position ASC, id ASC) * ? AS position\n    FROM threads\n \
         WHERE thread_section_id = ? AND (? IS NULL OR id <> ?)\n) AS \
         ranked\nWHERE threads.id = ranked.id"
        [ Bind_int section_position_gap; Bind_text section;
          Bind_text_opt excluded_thread_id;
          Bind_text_opt excluded_thread_id ] ]

let move_thread_to_section_validation thread_id section before_thread_id =
  match section, before_thread_id with
  | None, Some _ ->
      Error "before thread cannot be specified without a section"
  | Some _, Some before when before = thread_id ->
      Error (Printf.sprintf "thread %s cannot be moved before itself" thread_id)
  | _ -> Ok ()

let move_thread_to_section_plan thread_id section position now_ms
    ~same_section =
  match section with
  | None ->
      plan Immediate
        [ stmt
            "UPDATE threads SET thread_section_id = NULL, section_position \
             = NULL, section_entered_at_ms = NULL WHERE id = ?"
            [ Bind_text thread_id ] ]
  | Some section ->
      if same_section then
        plan Immediate
          [ stmt "UPDATE threads SET section_position = ? WHERE id = ?"
              [ Bind_int position; Bind_text thread_id ] ]
      else
        plan Immediate
          [ stmt
              "UPDATE threads SET thread_section_id = ?, section_position \
               = ?, section_entered_at_ms = ? WHERE id = ?"
              [ Bind_text section; Bind_int position; Bind_int now_ms;
                Bind_text thread_id ] ]

(* ================= thread_read_state.rs ================= *)

type thread_read_state = {
  first_unread_turn : string option;
  read_revision : string;
}

type read_state_operation = Read_state_read | Read_state_unread

type read_state_update =
  | Read_state_applied of thread_read_state
  | Read_state_conflict of thread_read_state
  | Read_state_unavailable

let read_states_chunk_size = 998

let thread_read_states_plans ids =
  let rec chunks acc = function
    | [] -> List.rev acc
    | ids ->
        let chunk, rest =
          let rec take n acc = function
            | [] -> (List.rev acc, [])
            | x :: rest ->
                if n = 0 then (List.rev acc, x :: rest)
                else take (n - 1) (x :: acc) rest
          in
          take read_states_chunk_size [] ids
        in
        chunks (chunk :: acc) rest
  in
  List.map
    (fun chunk ->
      plan Read_only
        [ stmt
            (Printf.sprintf
               "SELECT t.id, r.first_unread_turn, r.revision FROM threads \
                t LEFT JOIN thread_read_receipts r ON r.thread_id=t.id \
                WHERE t.id IN (%s)"
               (in_placeholders (List.length chunk)))
            (List.map (fun id -> Bind_text id) chunk) ])
    (chunks [] ids)

(* No baseline write: the initial revision is bound to the
   thread id so it cannot edit another receipt-less thread. *)
let read_state_of_row thread_id first_unread_turn revision =
  { first_unread_turn;
    read_revision =
      Option.value revision ~default:("initial:" ^ thread_id) }

let publish_thread_attention_plan thread_id turn_id revision =
  plan Pool_write
    [ stmt
        "INSERT INTO thread_read_receipts(thread_id,first_unread_turn,\
         revision,last_published_turn) SELECT id, ?, ?, ? FROM threads \
         WHERE id=? ON CONFLICT(thread_id) DO UPDATE SET \
         first_unread_turn=COALESCE(thread_read_receipts.\
         first_unread_turn,excluded.first_unread_turn), \
         revision=excluded.revision, \
         last_published_turn=excluded.last_published_turn WHERE \
         thread_read_receipts.last_published_turn IS NOT \
         excluded.last_published_turn"
        [ Bind_text turn_id; Bind_text revision; Bind_text turn_id;
          Bind_text thread_id ] ]

let update_thread_read_state_decision before expected_revision operation
    new_revision =
  match before with
  | None -> Read_state_unavailable
  | Some before when before.read_revision <> expected_revision ->
      Read_state_conflict before
  | Some _ ->
      let first_unread_turn =
        match operation with
        | Read_state_read -> None
        | Read_state_unread -> Some ""
      in
      Read_state_applied
        { first_unread_turn; read_revision = new_revision }

let update_thread_read_state_plan thread_id first_unread_turn revision =
  plan Immediate
    [ stmt
        "INSERT INTO thread_read_receipts(thread_id,first_unread_turn,\
         revision) VALUES(?,?,?) ON CONFLICT(thread_id) DO UPDATE SET \
         first_unread_turn=excluded.first_unread_turn, \
         revision=excluded.revision"
        [ Bind_text thread_id; Bind_text_opt first_unread_turn;
          Bind_text revision ] ]

(* ================= remote_control.rs ================= *)

type remote_control_enrollment_record = {
  enrollment_websocket_url : string;
  enrollment_account_id : string;
  enrollment_app_server_client_name : string option;
  enrollment_server_id : string;
  enrollment_environment_id : string;
  enrollment_server_name : string;
  enrollment_remote_control_enabled : bool option;
}

let remote_control_app_server_client_name_none = ""

let remote_control_app_server_client_name_key = function
  | None -> remote_control_app_server_client_name_none
  | Some name -> name

let app_server_client_name_from_key name =
  if name = "" then None else Some name

let get_remote_control_enrollment_plan websocket_url account_id
    app_server_client_name =
  plan Read_only
    [ stmt
        "SELECT websocket_url, account_id, app_server_client_name, \
         server_id, environment_id, server_name, remote_control_enabled \
         FROM remote_control_enrollments WHERE websocket_url = ? AND \
         account_id = ? AND app_server_client_name = ?"
        [ Bind_text websocket_url; Bind_text account_id;
          Bind_text
            (remote_control_app_server_client_name_key
               app_server_client_name) ] ]

(* Upsert deliberately does not overwrite remote_control_enabled
   on conflict: the stored preference survives re-enrollment. *)
let upsert_remote_control_enrollment_plan enrollment updated_at =
  plan Pool_write
    [ stmt
        "INSERT INTO remote_control_enrollments (websocket_url, \
         account_id, app_server_client_name, server_id, environment_id, \
         server_name, remote_control_enabled, updated_at) VALUES (?, ?, \
         ?, ?, ?, ?, ?, ?) ON CONFLICT(websocket_url, account_id, \
         app_server_client_name) DO UPDATE SET server_id = \
         excluded.server_id, environment_id = excluded.environment_id, \
         server_name = excluded.server_name, updated_at = \
         excluded.updated_at"
        [ Bind_text enrollment.enrollment_websocket_url;
          Bind_text enrollment.enrollment_account_id;
          Bind_text
            (remote_control_app_server_client_name_key
               enrollment.enrollment_app_server_client_name);
          Bind_text enrollment.enrollment_server_id;
          Bind_text enrollment.enrollment_environment_id;
          Bind_text enrollment.enrollment_server_name;
          Bind_int_opt
            (Option.map
               (fun b -> if b then 1L else 0L)
               enrollment.enrollment_remote_control_enabled);
          Bind_int updated_at ] ]

let set_remote_control_enabled_plan websocket_url account_id
    app_server_client_name remote_control_enabled updated_at =
  plan Pool_write
    [ stmt
        "UPDATE remote_control_enrollments SET remote_control_enabled = ?, \
         updated_at = ? WHERE websocket_url = ? AND account_id = ? AND \
         app_server_client_name = ?"
        [ Bind_bool remote_control_enabled; Bind_int updated_at;
          Bind_text websocket_url; Bind_text account_id;
          Bind_text
            (remote_control_app_server_client_name_key
               app_server_client_name) ] ]

let delete_remote_control_enrollment_plan websocket_url account_id
    app_server_client_name =
  plan Pool_write
    [ stmt
        "DELETE FROM remote_control_enrollments WHERE websocket_url = ? AND \
         account_id = ? AND app_server_client_name = ?"
        [ Bind_text websocket_url; Bind_text account_id;
          Bind_text
            (remote_control_app_server_client_name_key
               app_server_client_name) ] ]

(* ================= rollout_migration.rs ================= *)

type rollout_migration_cursor = {
  cursor_thread_created_at : int64;
  cursor_thread_id : string;
}

type rollout_migration_state = {
  migration_last_checked_thread : rollout_migration_cursor option;
}

type rollout_migration_skipped_rollout = {
  skipped_rollout_path : string;
  skipped_rollout_size_bytes : int64;
  skipped_rollout_modified_at_ns : int64;
  skipped_skip_reason : string;
}

let get_rollout_migration_state_plan migration_id =
  plan Read_only
    [ stmt
        "SELECT last_checked_thread_created_at, last_checked_thread_id FROM \
         rollout_migration_state WHERE migration_id = ?"
        [ Bind_text migration_id ] ]

(* Monotonic frontier: the conflict update only fires when the
   excluded cursor is strictly ahead (created_at, then id). *)
let advance_rollout_migration_state_plan migration_id last_checked_thread
    updated_at =
  let created_at, thread_id =
    match last_checked_thread with
    | None -> (None, None)
    | Some cursor ->
        (Some cursor.cursor_thread_created_at, Some cursor.cursor_thread_id)
  in
  plan Pool_write
    [ stmt
        "INSERT INTO rollout_migration_state (migration_id, \
         last_checked_thread_created_at, last_checked_thread_id, \
         updated_at) VALUES (?, ?, ?, ?) ON CONFLICT(migration_id) DO \
         UPDATE SET last_checked_thread_created_at = \
         excluded.last_checked_thread_created_at, last_checked_thread_id = \
         excluded.last_checked_thread_id, updated_at = \
         excluded.updated_at WHERE \
         excluded.last_checked_thread_created_at IS NOT NULL AND \
         (rollout_migration_state.last_checked_thread_created_at IS NULL \
         OR excluded.last_checked_thread_created_at > \
         rollout_migration_state.last_checked_thread_created_at OR \
         (excluded.last_checked_thread_created_at = \
         rollout_migration_state.last_checked_thread_created_at AND \
         excluded.last_checked_thread_id > \
         rollout_migration_state.last_checked_thread_id))"
        [ Bind_text migration_id; Bind_int_opt created_at;
          Bind_text_opt thread_id; Bind_int updated_at ] ]

let rollout_migration_cursor_advances current next =
  match current, next with
  | _, None -> false
  | None, Some _ -> true
  | Some current, Some next ->
      next.cursor_thread_created_at > current.cursor_thread_created_at
      || (next.cursor_thread_created_at = current.cursor_thread_created_at
          && next.cursor_thread_id > current.cursor_thread_id)

let list_rollout_migration_skipped_rollouts_plan migration_id =
  plan Read_only
    [ stmt
        "SELECT rollout_path, rollout_size_bytes, \
         rollout_modified_at_ns, skip_reason FROM \
         rollout_migration_skipped_rollouts WHERE migration_id = ?"
        [ Bind_text migration_id ] ]

let record_rollout_migration_skip_plan migration_id skipped skipped_at =
  plan Pool_write
    [ stmt
        "INSERT INTO rollout_migration_skipped_rollouts (migration_id, \
         rollout_path, rollout_size_bytes, rollout_modified_at_ns, \
         skip_reason, skipped_at) VALUES (?, ?, ?, ?, ?, ?) ON \
         CONFLICT(migration_id, rollout_path) DO UPDATE SET \
         rollout_size_bytes = excluded.rollout_size_bytes, \
         rollout_modified_at_ns = excluded.rollout_modified_at_ns, \
         skip_reason = excluded.skip_reason, skipped_at = \
         excluded.skipped_at"
        [ Bind_text migration_id; Bind_text skipped.skipped_rollout_path;
          Bind_int skipped.skipped_rollout_size_bytes;
          Bind_int skipped.skipped_rollout_modified_at_ns;
          Bind_text skipped.skipped_skip_reason; Bind_int skipped_at ] ]

let remove_rollout_migration_skip_plan migration_id rollout_path =
  plan Pool_write
    [ stmt
        "DELETE FROM rollout_migration_skipped_rollouts WHERE migration_id \
         = ? AND rollout_path = ?"
        [ Bind_text migration_id; Bind_text rollout_path ] ]

(* ============ external_agent_config_imports.rs ============ *)

type external_agent_config_import_success_record = {
  success_item_type : string;
  success_cwd : string option;
  success_source : string option;
  success_target : string option;
  success_title : string option;
}

type external_agent_config_import_failure_record = {
  failure_item_type : string;
  failure_error_type : string option;
  failure_sub_error_type : string option;
  failure_stage : string;
  failure_message : string;
  failure_cwd : string option;
  failure_source : string option;
}

type external_agent_config_import_details_record = {
  details_successes : external_agent_config_import_success_record list;
  details_failures : external_agent_config_import_failure_record list;
}

type external_agent_config_import_history_record = {
  history_import_id : string;
  history_provider_id : string option;
  history_completed_at_ms : int64;
  history_successes : external_agent_config_import_success_record list;
  history_failures : external_agent_config_import_failure_record list;
}

let opt_string_json = function None -> J.Null | Some s -> J.String s

let import_success_to_json r =
  J.Object
    [ ("item_type", J.String r.success_item_type);
      ("cwd", opt_string_json r.success_cwd);
      ("source", opt_string_json r.success_source);
      ("target", opt_string_json r.success_target);
      ("title", opt_string_json r.success_title) ]

let import_success_of_json j =
  { success_item_type =
      Option.value (J.opt_string j "item_type") ~default:"";
    success_cwd = J.opt_string j "cwd";
    success_source = J.opt_string j "source";
    success_target = J.opt_string j "target";
    success_title = J.opt_string j "title" }

let import_failure_to_json r =
  J.Object
    [ ("item_type", J.String r.failure_item_type);
      ("error_type", opt_string_json r.failure_error_type);
      ("sub_error_type", opt_string_json r.failure_sub_error_type);
      ("failure_stage", J.String r.failure_stage);
      ("message", J.String r.failure_message);
      ("cwd", opt_string_json r.failure_cwd);
      ("source", opt_string_json r.failure_source) ]

let import_failure_of_json j =
  { failure_item_type =
      Option.value (J.opt_string j "item_type") ~default:"";
    failure_error_type = J.opt_string j "error_type";
    failure_sub_error_type = J.opt_string j "sub_error_type";
    failure_stage = Option.value (J.opt_string j "failure_stage") ~default:"";
    failure_message = Option.value (J.opt_string j "message") ~default:"";
    failure_cwd = J.opt_string j "cwd";
    failure_source = J.opt_string j "source" }

let import_records_of_json_text text of_json =
  match J.of_string_result text with
  | Ok (J.Array xs) -> Ok (List.map of_json xs)
  | Ok _ -> Error "expected JSON array"
  | Error e -> Error e

let record_external_agent_config_import_completed_plan import_id provider_id
    successes failures completed_at_ms =
  plan Pool_write
    [ stmt
        "INSERT INTO external_agent_config_imports (import_id, \
         provider_id, completed_at_ms, successes, failures) VALUES (?, ?, \
         ?, ?, ?) ON CONFLICT(import_id) DO UPDATE SET provider_id = \
         excluded.provider_id, completed_at_ms = \
         excluded.completed_at_ms, successes = excluded.successes, \
         failures = excluded.failures"
        [ Bind_text import_id; Bind_text_opt provider_id;
          Bind_int completed_at_ms;
          Bind_text
            (J.to_string (J.Array (List.map import_success_to_json successes)));
          Bind_text
            (J.to_string (J.Array (List.map import_failure_to_json failures)))
        ] ]

let external_agent_config_import_details_record_plan import_id =
  plan Read_only
    [ stmt
        "SELECT successes, failures FROM external_agent_config_imports \
         WHERE import_id = ?"
        [ Bind_text import_id ] ]

let external_agent_config_import_history_records_plan =
  plan Read_only
    [ stmt
        "SELECT import_id, provider_id, completed_at_ms, successes, \
         failures FROM external_agent_config_imports ORDER BY \
         completed_at_ms DESC, import_id ASC"
        [] ]

(* ================= guardian_feedback.rs ================= *)

let max_guardian_review_records = 64
let max_guardian_review_records_per_thread = 8
let max_guardian_review_bytes = 8 * 1024 * 1024

type guardian_review_record = {
  guardian_record_id : string;
  guardian_thread_id : string;
  guardian_record : string;
}

(* A single record must fit under the global byte cap before
   the retention deletes run (upstream ensure). *)
let guardian_record_fits record =
  String.length record.guardian_record < max_guardian_review_bytes

let record_guardian_review_failure_plan record =
  plan Immediate
    [ stmt
        "INSERT INTO guardian_review_feedback (id, thread_id, record) \
         VALUES (?, ?, ?)"
        [ Bind_text record.guardian_record_id;
          Bind_text record.guardian_thread_id;
          Bind_text record.guardian_record ];
      stmt
        "DELETE FROM guardian_review_feedback WHERE id IN (SELECT id FROM \
         guardian_review_feedback WHERE thread_id = ? ORDER BY id DESC \
         LIMIT -1 OFFSET ?)"
        [ Bind_text record.guardian_thread_id;
          Bind_int (Int64.of_int max_guardian_review_records_per_thread) ];
      stmt
        "DELETE FROM guardian_review_feedback WHERE id IN (SELECT id FROM \
         (SELECT id, ROW_NUMBER() OVER (ORDER BY id DESC) AS n, \
         SUM(length(record) + 1) OVER (ORDER BY id DESC) AS bytes FROM \
         guardian_review_feedback) WHERE n > ? OR bytes > ?)"
        [ Bind_int (Int64.of_int max_guardian_review_records);
          Bind_int (Int64.of_int max_guardian_review_bytes) ] ]

let list_guardian_review_records_plan =
  plan Read_only
    [ stmt
        "SELECT id, thread_id, record FROM guardian_review_feedback ORDER \
         BY id"
        [] ]

(* Pure retention mirror of the two deletes, for callers that
   hold records in memory: per-thread newest cap first, then
   global count/byte caps, oldest-first result. *)
let guardian_retention records =
  let by_id_desc =
    List.sort
      (fun a b -> String.compare b.guardian_record_id a.guardian_record_id)
      records
  in
  let per_thread_counts = Hashtbl.create 16 in
  let after_per_thread =
    List.filter
      (fun record ->
        let count =
          Option.value
            (Hashtbl.find_opt per_thread_counts record.guardian_thread_id)
            ~default:0
        in
        Hashtbl.replace per_thread_counts record.guardian_thread_id
          (count + 1);
        count < max_guardian_review_records_per_thread)
      by_id_desc
  in
  let kept = ref [] in
  let bytes = ref 0 in
  List.iteri
    (fun index record ->
      bytes := !bytes + String.length record.guardian_record + 1;
      if index < max_guardian_review_records && !bytes <= max_guardian_review_bytes
      then kept := record :: !kept)
    after_per_thread;
  List.sort
    (fun a b -> String.compare a.guardian_record_id b.guardian_record_id)
    !kept
