(* State record-store runtime bodies (completeness round 25,
   2026-12-25). Upstream: codex-rs/state/src/runtime/
   {thread_attachments,thread_sections,thread_section_order,
   thread_read_state,remote_control,external_agent_config_
   imports,guardian_feedback,model_ids,thread_metadata,
   backfill,recovery}.rs plus utils/model-facing-id.

   Earlier rounds transcribed these surfaces as exact SQL plans
   (Codex_state_runtime_record_stores, Codex_state_runtime_
   workers model_ids) and simplified bodies in Codex_state_db.
   This module is the executable runtime over the round-24
   StateRuntime handle: it runs those plans verbatim against
   the real state SQLite database through the Codex_state_db
   sqlite3-CLI engine (hex CAST literals, foreign_keys on), so
   conflict arms, keyset pagination, retention deletes and
   foreign-key rejection/cascade are the database's own
   semantics. Check-then-write methods run their checks and
   writes in upstream order; multi-statement Immediate plans
   (attachment copy, guardian retention, model-id initialize)
   run as one BEGIN IMMEDIATE script, so a failing insert
   rolls the whole plan back.

   Modelled deltas (engine, not semantics): async is its
   synchronous body -- concurrent upstream calls are sequential
   here, each statement still atomic in SQLite; the recovery
   backup report is a process-local scope ref instead of a
   tokio task-local (nested scopes restore the outer report);
   UUID/clock minting matches upstream call sites (attachment/
   section/guardian Uuid::now_v7, read-state revision
   Uuid::new_v4, model-id seed rand::random).

   ococ overlap registered only: ococ has no codex state
   record-store surface; the sqlite3-CLI child and hex-literal
   patterns are Codex_state_db's (ococ sqlite_store engine
   pattern), nothing else reused. *)

module Db = Codex_state_db
module Stores = Codex_state_runtime_record_stores
module Workers = Codex_state_runtime_workers
module Engine = Codex_state_goals_logs_queue_runtime
module Rt = Codex_state_threads_projects_runtime
module J = Codex_json

type runtime = Rt.runtime

let ( let* ) result f =
  match result with Ok value -> f value | Error e -> Error e

let home runtime = runtime.Rt.rt_home

let state_db runtime = Db.init_db ~codex_home:(home runtime) Db.Db_state

let with_state runtime f =
  match state_db runtime with Error e -> Error e | Ok db -> f db

let run_statement runtime statement =
  with_state runtime (fun db -> Engine.run_statement_rows db statement)

let run_plan runtime plan =
  with_state runtime (fun db -> Engine.run_plan_rows db plan)

let run_changes runtime statement =
  with_state runtime (fun db -> Engine.run_statement_changes db statement)

let run_unit runtime plan = run_plan runtime plan |> Result.map ignore

let stmt sql binds = Stores.stmt sql binds
let text s = Stores.Bind_text s
let cell = Db.cell_string
let cell_i64 = Db.cell_int64
let cell_i64_opt = Db.cell_int64_opt

let scalar_opt runtime sql binds =
  match run_statement runtime (stmt sql binds) with
  | Ok ([ value ] :: _) -> Ok value
  | Ok _ -> Ok None
  | Error e -> Error e

let exists runtime sql binds =
  match run_statement runtime (stmt sql binds) with
  | Ok (_ :: _) -> Ok true
  | Ok [] -> Ok false
  | Error e -> Error e

(* ---------- thread_attachments.rs ---------- *)

type thread_attachment = Stores.thread_attachment
type add_thread_attachment_outcome = Stores.add_thread_attachment_outcome
type remove_thread_attachment_outcome =
  Stores.remove_thread_attachment_outcome
type thread_attachment_archive_filter =
  Stores.thread_attachment_archive_filter

type thread_attachment_page = {
  page_attachments : thread_attachment list;
  page_next_cursor : string option;
}

type thread_attachment_owner = { owner_thread_id : string; owner_archived : bool }

type thread_attachment_owner_page = {
  owner_threads : thread_attachment_owner list;
  owner_next_cursor : string option;
}

let attachment_of_row row =
  match row with
  | [ id; thread_id; attachment_type; identity_key; payload; created_at ] -> (
      match J.of_string_result (cell payload) with
      | Ok payload ->
          Ok
            { Stores.attachment_id = cell id;
              Stores.attachment_thread_id = cell thread_id;
              Stores.attachment_type = cell attachment_type;
              Stores.attachment_identity_key = cell identity_key;
              Stores.attachment_payload = payload;
              Stores.attachment_created_at = cell_i64 created_at }
      | Error _ ->
          Error "invalid persisted thread attachment payload")
  | _ -> Error "invalid persisted thread attachment row"

let attachments_of_rows rows =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | row :: rest -> (
        match attachment_of_row row with
        | Ok attachment -> go (attachment :: acc) rest
        | Error e -> Error e)
  in
  go [] rows

let thread_exists runtime thread_id =
  exists runtime "SELECT 1 FROM threads WHERE id = ?" [ text thread_id ]

let require_thread runtime thread_id =
  let* found = thread_exists runtime thread_id in
  if found then Ok () else Error ("thread not found: " ^ thread_id)

(* copy_thread_attachments: destination must exist; the copy is
   one immediate transaction, so a failing insert (trigger,
   identity conflict) leaves the destination untouched. *)
let copy_thread_attachments runtime source_thread_id destination_thread_id =
  let* () = require_thread runtime destination_thread_id in
  let* rows =
    run_statement runtime
      (stmt
         "SELECT attachment_type, identity_key, payload FROM \
          thread_attachments WHERE thread_id = ? ORDER BY created_at, id"
         [ text source_thread_id ])
  in
  let copied_rows =
    List.map
      (function
        | [ attachment_type; identity_key; payload ] ->
            (cell attachment_type, cell identity_key, cell payload)
        | _ -> ("", "", ""))
      rows
  in
  let new_ids =
    List.map (fun _ -> Codex_ids.new_uuid_v7 ()) copied_rows
  in
  run_unit runtime
    (Stores.copy_thread_attachments_plan source_thread_id
       destination_thread_id copied_rows new_ids (Db.now_secs ()))

let add_thread_attachment runtime thread_id attachment_type identity_key
    payload =
  let* () = Stores.validate_attachment_identity attachment_type identity_key in
  let* serialized = Stores.validate_attachment_payload payload in
  let checks =
    Stores.add_thread_attachment_checks_plan thread_id attachment_type
      identity_key
  in
  match checks.Stores.statements with
  | [ exists_stmt; existing_stmt; count_stmt ] ->
      let* found_rows = run_statement runtime exists_stmt in
      if found_rows = [] then Error ("thread not found: " ^ thread_id)
      else
        let* existing_rows = run_statement runtime existing_stmt in
        (match existing_rows with
         | row :: _ ->
             let* attachment = attachment_of_row row in
             Ok (Stores.Attachment_existing attachment)
         | [] ->
             let* count_rows = run_statement runtime count_stmt in
             let identity_count =
               match count_rows with
               | [ value ] :: _ -> Int64.to_int (cell_i64 value)
               | _ -> 0
             in
             let* () =
               Stores.add_thread_attachment_capacity_decision identity_count
             in
             let attachment =
               { Stores.attachment_id = Codex_ids.new_uuid_v7 ();
                 Stores.attachment_thread_id = thread_id;
                 Stores.attachment_type = attachment_type;
                 Stores.attachment_identity_key = identity_key;
                 Stores.attachment_payload = payload;
                 Stores.attachment_created_at = Db.now_secs () }
             in
             let* _ =
               run_statement runtime
                 (Stores.attachment_insert_statement attachment serialized)
             in
             Ok (Stores.Attachment_created attachment))
  | _ -> Error "add_thread_attachment: malformed checks plan"

let remove_thread_attachment runtime thread_id attachment_type identity_key =
  let* () = Stores.validate_attachment_identity attachment_type identity_key in
  let plan =
    Stores.remove_thread_attachment_plan thread_id attachment_type
      identity_key
  in
  match plan.Stores.statements with
  | [ exists_stmt; delete_stmt ] ->
      let* found_rows = run_statement runtime exists_stmt in
      if found_rows = [] then Error ("thread not found: " ^ thread_id)
      else
        let* removed_rows = run_statement runtime delete_stmt in
        (match removed_rows with
         | row :: _ ->
             let* attachment = attachment_of_row row in
             Ok (Stores.Attachment_removed attachment)
         | [] -> Ok Stores.Attachment_not_found)
  | _ -> Error "remove_thread_attachment: malformed plan"

let list_thread_attachments runtime thread_id cursor limit =
  let* plan = Stores.list_thread_attachments_plan thread_id cursor limit in
  let* rows = run_plan runtime plan in
  let* attachments = attachments_of_rows rows in
  let kept, next_cursor =
    Stores.attachment_page_next_cursor attachments limit
  in
  Ok { page_attachments = kept; page_next_cursor = next_cursor }

let list_thread_attachment_threads runtime attachment_type identity_key
    archive_filter cursor limit =
  let* plan =
    Stores.list_thread_attachment_threads_plan attachment_type identity_key
      archive_filter cursor limit
  in
  let* rows = run_plan runtime plan in
  let owners =
    List.map
      (function
        | [ thread_id; archived ] ->
            { owner_thread_id = cell thread_id;
              owner_archived = cell archived = "1" }
        | _ -> { owner_thread_id = ""; owner_archived = false })
      rows
  in
  if List.length owners > limit then
    let kept = List.filteri (fun i _ -> i < limit) owners in
    let next_cursor =
      match List.rev kept with
      | last :: _ ->
          Some
            (Stores.attachment_threads_cursor_to_json
               { Stores.cursor_attachment_type = attachment_type;
                 Stores.cursor_identity_key = identity_key;
                 Stores.cursor_archived =
                   Stores.archive_filter_value archive_filter;
                 Stores.cursor_thread_id = last.owner_thread_id })
      | [] -> None
    in
    Ok { owner_threads = kept; owner_next_cursor = next_cursor }
  else Ok { owner_threads = owners; owner_next_cursor = None }

(* ---------- thread_sections.rs / thread_section_order.rs ---------- *)

type thread_section = Stores.thread_section

type thread_sections_page = {
  sections_page_sections : thread_section list;
  sections_page_next_cursor : string option;
}

let section_of_row row =
  match row with
  | [ id; name; appearance ] ->
      let appearance =
        match appearance with
        | None -> Ok None
        | Some text -> (
            match J.of_string_result text with
            | Ok value -> Ok (Some value)
            | Error e -> Error e)
      in
      let* appearance = appearance in
      Ok
        { Stores.section_id = cell id;
          Stores.section_name = cell name;
          Stores.section_appearance = appearance }
  | _ -> Error "invalid persisted thread section row"

let create_thread_section runtime name appearance =
  let section =
    { Stores.section_id = Codex_ids.new_uuid_v7 ();
      Stores.section_name = name;
      Stores.section_appearance = appearance }
  in
  let* () = run_unit runtime (Stores.create_thread_section_plan section) in
  Ok section

let rename_thread_section runtime id name appearance =
  let* plan = Stores.rename_thread_section_plan id name appearance in
  let* rows = run_plan runtime plan in
  match rows with
  | row :: _ ->
      let* section = section_of_row row in
      Ok (Some section)
  | [] -> Ok None

(* Delete clears member ordering first, then deletes the section
   row; the threads.thread_section_id foreign key (ON DELETE
   SET NULL) returns members to the unsectioned list. *)
let delete_thread_section runtime id =
  let* plan = Stores.delete_thread_section_plan id in
  match plan.Stores.statements with
  | [ clear_stmt; delete_stmt ] ->
      let* _ = run_statement runtime clear_stmt in
      let* changes = run_changes runtime delete_stmt in
      Ok (changes > 0)
  | _ -> Error "delete_thread_section: malformed plan"

let get_thread_section runtime id =
  let* rows = run_plan runtime (Stores.get_thread_section_plan id) in
  match rows with
  | row :: _ ->
      let* section = section_of_row row in
      Ok (Some section)
  | [] -> Ok None

let list_thread_sections runtime cursor limit =
  let page_size, plan = Stores.list_thread_sections_plan cursor limit in
  let* rows = run_plan runtime plan in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | row :: rest -> (
        match section_of_row row with
        | Ok section -> go (section :: acc) rest
        | Error e -> Error e)
  in
  let* sections = go [] rows in
  let kept, next_cursor =
    Stores.section_page_next_cursor sections page_size
  in
  Ok
    { sections_page_sections = kept;
      sections_page_next_cursor = next_cursor }

(* Persisted (section_position, section_entered_at_ms) per
   existing thread; missing ids are absent, duplicates collapse. *)
let get_thread_section_ordering runtime thread_ids =
  match Stores.get_thread_section_ordering_plan thread_ids with
  | None -> Ok []
  | Some plan ->
      let* rows = run_plan runtime plan in
      Ok
        (List.map
           (function
             | [ id; position; entered_at ] ->
                 (cell id, (cell_i64_opt position, cell_i64_opt entered_at))
             | _ -> ("", (None, None)))
           rows)

let section_move_position runtime section thread_id before_thread_id =
  let rec attempt renumbered =
    let* position =
      match before_thread_id with
      | Some before ->
          let* upper =
            scalar_opt runtime
              "SELECT section_position FROM threads WHERE id = ? AND \
               thread_section_id = ?"
              [ text before; text section ]
          in
          (match cell_i64_opt upper with
           | None ->
               Error
                 (Printf.sprintf "before thread %s is not in section %s"
                    before section)
           | Some upper ->
               let* lower =
                 scalar_opt runtime
                   "SELECT MAX(section_position) FROM threads WHERE \
                    thread_section_id = ? AND section_position < ? AND \
                    id <> ?"
                   [ text section; Stores.Bind_int upper; text thread_id ]
               in
               Ok
                 (Stores.section_move_position_decision
                    ~before_position:(Some upper)
                    ~lower_position:(cell_i64_opt lower) ~max_position:None))
      | None ->
          let* max_position =
            scalar_opt runtime
              "SELECT MAX(section_position) FROM threads WHERE \
               thread_section_id = ? AND id <> ?"
              [ text section; text thread_id ]
          in
          Ok
            (Stores.section_move_position_decision ~before_position:None
               ~lower_position:None
               ~max_position:(cell_i64_opt max_position))
    in
    match position with
    | Some position -> Ok position
    | None ->
        if renumbered then
          Error
            (Printf.sprintf "section %s has no remaining thread positions"
               section)
        else
          let* () =
            run_unit runtime
              (Stores.renumber_section_positions_plan section
                 (Some thread_id))
          in
          attempt true
  in
  attempt false

(* move_thread_to_section, upstream check order: section-less
   anchor, thread existence (missing is Ok false, not an error),
   section registration, self-move, anchor membership, then the
   position arithmetic. Same-section moves keep the entry time. *)
let move_thread_to_section runtime thread_id section before_thread_id =
  let* () =
    Stores.move_thread_to_section_validation thread_id section
      before_thread_id
  in
  let* current_rows =
    run_statement runtime
      (stmt "SELECT thread_section_id FROM threads WHERE id = ?"
         [ text thread_id ])
  in
  match current_rows with
  | [] -> Ok false
  | [ current_section ] :: _ -> (
      match section with
      | None ->
          let* () =
            run_unit runtime
              (Stores.move_thread_to_section_plan thread_id None 0L 0L
                 ~same_section:false)
          in
          Ok true
      | Some section ->
          let* registered =
            exists runtime "SELECT 1 FROM thread_sections WHERE id = ?"
              [ text section ]
          in
          if not registered then
            Error (Printf.sprintf "section %s does not exist" section)
          else if before_thread_id = Some thread_id then
            Error
              (Printf.sprintf "thread %s cannot be moved before itself"
                 thread_id)
          else
            let* () =
              match before_thread_id with
              | None -> Ok ()
              | Some before ->
                  let* before_section =
                    scalar_opt runtime
                      "SELECT thread_section_id FROM threads WHERE id = ?"
                      [ text before ]
                  in
                  if before_section = Some section then Ok ()
                  else
                    Error
                      (Printf.sprintf
                         "before thread %s is not in section %s" before
                         section)
            in
            let* position =
              section_move_position runtime section thread_id
                before_thread_id
            in
            let* () =
              run_unit runtime
                (Stores.move_thread_to_section_plan thread_id (Some section)
                   position (Db.now_ms ())
                   ~same_section:(current_section = Some section))
            in
            Ok true)
  | _ -> Error "move_thread_to_section: malformed current-section row"

(* ---------- thread_read_state.rs ---------- *)

type thread_read_state = Stores.thread_read_state
type read_state_operation = Stores.read_state_operation
type read_state_update = Stores.read_state_update

let thread_read_states runtime ids =
  let plans = Stores.thread_read_states_plans ids in
  let rec go acc = function
    | [] -> Ok acc
    | plan :: rest -> (
        match run_plan runtime plan with
        | Error e -> Error e
        | Ok rows ->
            let entries =
              List.map
                (function
                  | [ id; first_unread_turn; revision ] ->
                      let id = cell id in
                      ( id,
                        Stores.read_state_of_row id first_unread_turn
                          revision )
                  | _ -> ("", Stores.read_state_of_row "" None None))
                rows
            in
            go (acc @ entries) rest)
  in
  go [] plans

let publish_thread_attention runtime thread_id turn_id =
  let plan =
    Stores.publish_thread_attention_plan thread_id turn_id (Db.uuid_v4 ())
  in
  match plan.Stores.statements with
  | [ statement ] ->
      let* changes = run_changes runtime statement in
      Ok (changes <> 0)
  | _ -> Error "publish_thread_attention: malformed plan"

let update_thread_read_state runtime thread_id expected_revision operation =
  let* states = thread_read_states runtime [ thread_id ] in
  let before = List.assoc_opt thread_id states in
  let decision =
    Stores.update_thread_read_state_decision before expected_revision
      operation (Db.uuid_v4 ())
  in
  match decision with
  | Stores.Read_state_applied applied ->
      let* () =
        run_unit runtime
          (Stores.update_thread_read_state_plan thread_id
             applied.Stores.first_unread_turn applied.Stores.read_revision)
      in
      Ok decision
  | Stores.Read_state_conflict _ | Stores.Read_state_unavailable ->
      Ok decision

(* ---------- remote_control.rs ---------- *)

type remote_control_enrollment_record =
  Stores.remote_control_enrollment_record

let get_remote_control_enrollment runtime websocket_url account_id
    app_server_client_name =
  let* rows =
    run_plan runtime
      (Stores.get_remote_control_enrollment_plan websocket_url account_id
         app_server_client_name)
  in
  match rows with
  | [ url; account; client_name; server_id; environment_id; server_name;
      enabled ] :: _ ->
      Ok
        (Some
           { Stores.enrollment_websocket_url = cell url;
             Stores.enrollment_account_id = cell account;
             Stores.enrollment_app_server_client_name =
               Stores.app_server_client_name_from_key (cell client_name);
             Stores.enrollment_server_id = cell server_id;
             Stores.enrollment_environment_id = cell environment_id;
             Stores.enrollment_server_name = cell server_name;
             Stores.enrollment_remote_control_enabled =
               Option.map (fun value -> value <> 0L) (cell_i64_opt enabled) })
  | _ -> Ok None

let upsert_remote_control_enrollment runtime enrollment =
  run_unit runtime
    (Stores.upsert_remote_control_enrollment_plan enrollment (Db.now_secs ()))

let set_remote_control_enabled runtime websocket_url account_id
    app_server_client_name enabled =
  let plan =
    Stores.set_remote_control_enabled_plan websocket_url account_id
      app_server_client_name enabled (Db.now_secs ())
  in
  match plan.Stores.statements with
  | [ statement ] -> run_changes runtime statement
  | _ -> Error "set_remote_control_enabled: malformed plan"

let delete_remote_control_enrollment runtime websocket_url account_id
    app_server_client_name =
  let plan =
    Stores.delete_remote_control_enrollment_plan websocket_url account_id
      app_server_client_name
  in
  match plan.Stores.statements with
  | [ statement ] -> run_changes runtime statement
  | _ -> Error "delete_remote_control_enrollment: malformed plan"

(* ---------- external_agent_config_imports.rs ---------- *)

type external_agent_config_import_success_record =
  Stores.external_agent_config_import_success_record
type external_agent_config_import_failure_record =
  Stores.external_agent_config_import_failure_record
type external_agent_config_import_details_record =
  Stores.external_agent_config_import_details_record
type external_agent_config_import_history_record =
  Stores.external_agent_config_import_history_record

let record_external_agent_config_import_completed runtime import_id
    provider_id successes failures =
  run_unit runtime
    (Stores.record_external_agent_config_import_completed_plan import_id
       provider_id successes failures (Db.now_ms ()))

let external_agent_config_import_details_record runtime import_id =
  let* rows =
    run_plan runtime
      (Stores.external_agent_config_import_details_record_plan import_id)
  in
  match rows with
  | [ successes; failures ] :: _ ->
      let* successes =
        Stores.import_records_of_json_text (cell successes)
          Stores.import_success_of_json
      in
      let* failures =
        Stores.import_records_of_json_text (cell failures)
          Stores.import_failure_of_json
      in
      Ok
        (Some
           { Stores.details_successes = successes;
             Stores.details_failures = failures })
  | _ -> Ok None

let external_agent_config_import_history_records runtime =
  let* rows =
    run_plan runtime Stores.external_agent_config_import_history_records_plan
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | [ import_id; provider_id; completed_at_ms; successes; failures ]
      :: rest -> (
        match
          Stores.import_records_of_json_text (cell successes)
            Stores.import_success_of_json
        with
        | Error e -> Error e
        | Ok successes -> (
            match
              Stores.import_records_of_json_text (cell failures)
                Stores.import_failure_of_json
            with
            | Error e -> Error e
            | Ok failures ->
                go
                  ({ Stores.history_import_id = cell import_id;
                     Stores.history_provider_id = provider_id;
                     Stores.history_completed_at_ms =
                       cell_i64 completed_at_ms;
                     Stores.history_successes = successes;
                     Stores.history_failures = failures }
                   :: acc)
                  rest))
    | _ :: rest -> go acc rest
  in
  go [] rows

(* ---------- guardian_feedback.rs ---------- *)

type guardian_review_record = Stores.guardian_review_record

let guardian_review_record_new thread_id record =
  { Stores.guardian_record_id = Codex_ids.new_uuid_v7 ();
    Stores.guardian_thread_id = thread_id;
    Stores.guardian_record = record }

let record_guardian_review_failure runtime record =
  if not (Stores.guardian_record_fits record) then
    Error "Guardian feedback record exceeds its size limit"
  else run_unit runtime (Stores.record_guardian_review_failure_plan record)

(* .mode quote renders a BLOB cell as X'<hex>'; a legacy TEXT
   cell arrives already unquoted by the row parser. *)
let blob_cell = function
  | None -> ""
  | Some value ->
      let n = String.length value in
      if n >= 3 && value.[0] = 'X' && value.[1] = '\'' && value.[n - 1] = '\''
      then Db.hex_decode (String.sub value 2 (n - 3))
      else value

let list_guardian_review_records runtime =
  let* rows = run_plan runtime Stores.list_guardian_review_records_plan in
  Ok
    (List.map
       (function
         | [ id; thread_id; record ] ->
             { Stores.guardian_record_id = cell id;
               Stores.guardian_thread_id = cell thread_id;
               Stores.guardian_record = blob_cell record }
         | _ ->
             { Stores.guardian_record_id = "";
               Stores.guardian_thread_id = "";
               Stores.guardian_record = "" })
       rows)

(* ---------- utils/model-facing-id + runtime/model_ids.rs ---------- *)

(* Generator state: version 1, derived seed and next ordinal as
   u64 bit patterns in int64, salt = namespace prefix. *)
type model_id_generator_state = {
  generator_version : int;
  generator_seed : int64;
  generator_salt : string;
  generator_next_ordinal : int64;
}

type model_facing_id = {
  facing_salt : string;
  facing_ordinal : int64;
  facing_value : int64;
}

type model_id_key = { key_kind : string; key_key : string }
type model_id_map = { map_initial : model_id_generator_state; map_keys : string list }

let le_bytes_of_int64 value =
  String.init 8 (fun i ->
      Char.chr
        (Int64.to_int
           (Int64.logand (Int64.shift_right_logical value (8 * i)) 0xffL)))

let int64_of_le_bytes bytes offset =
  let value = ref 0L in
  for i = 7 downto 0 do
    value :=
      Int64.logor (Int64.shift_left !value 8)
        (Int64.of_int (Char.code bytes.[offset + i]))
  done;
  !value

let blake3_first8 input =
  let hex = Db.Blake3.hash_hex input in
  int64_of_le_bytes (Db.hex_decode (String.sub hex 0 16)) 0

let model_id_generator_new seed salt =
  if salt = "" then invalid_arg "a model ID salt must be nonempty";
  { generator_version = 1;
    generator_seed = blake3_first8 (le_bytes_of_int64 seed ^ salt);
    generator_salt = salt;
    generator_next_ordinal = 0L }

let u64_decimal value =
  if value = 0L then "0"
  else
    let digits = ref [] in
    let remaining = ref value in
    while !remaining <> 0L do
      let digit = Int64.unsigned_rem !remaining 10L in
      digits := Char.chr (Char.code '0' + Int64.to_int digit) :: !digits;
      remaining := Int64.unsigned_div !remaining 10L
    done;
    String.of_seq (List.to_seq !digits)

let u64_of_decimal text =
  let value = ref 0L in
  String.iter
    (fun c ->
      if c >= '0' && c <= '9' then
        value :=
          Int64.add (Int64.mul !value 10L)
            (Int64.of_int (Char.code c - Char.code '0')))
    text;
  !value

let generator_state_to_json state =
  J.Object
    [ ("version", J.Number (string_of_int state.generator_version));
      ("seed", J.Number (u64_decimal state.generator_seed));
      ("salt", J.String state.generator_salt);
      ("next_ordinal", J.Number (u64_decimal state.generator_next_ordinal)) ]

let generator_state_of_json json =
  match
    J.find "version" json, J.find "seed" json, J.opt_string json "salt",
    J.find "next_ordinal" json
  with
  | Some (J.Number version), Some (J.Number seed), Some salt,
    Some (J.Number next_ordinal) -> (
      match int_of_string_opt version with
      | Some version ->
          Ok
            { generator_version = version;
              generator_seed = u64_of_decimal seed;
              generator_salt = salt;
              generator_next_ordinal = u64_of_decimal next_ordinal }
      | None -> Error "invalid model-facing ID generator state")
  | _ -> Error "invalid model-facing ID generator state"

let model_id_map_to_json map =
  J.Object
    [ ("initial", generator_state_to_json map.map_initial);
      ("keys", J.Array (List.map (fun key -> J.String key) map.map_keys)) ]

let model_id_map_of_json json =
  match J.find "initial" json, J.find "keys" json with
  | Some initial, Some (J.Array keys) ->
      let* initial = generator_state_of_json initial in
      let keys =
        List.filter_map (function J.String key -> Some key | _ -> None) keys
      in
      Ok { map_initial = initial; map_keys = keys }
  | _ -> Error "invalid model ID map"

(* Four-round Feistel permutation over the smallest balanced
   domain covering the pool, cycle-walking back into the pool;
   round input is seed || pool-index || round || right-half,
   truncated to 17 + ceil(half_bits/8) bytes, BLAKE3. *)
let model_id_permute seed pool_start pool_end ordinal =
  let size = Int64.add (Int64.sub pool_end pool_start) 1L in
  let bits =
    let value = Int64.sub size 1L in
    let rec go bits =
      if bits >= 64 || Int64.shift_right_logical value bits = 0L then bits
      else go (bits + 1)
    in
    go 0
  in
  let half_bits = (bits + 1) / 2 in
  let half_mask =
    if half_bits >= 64 then -1L
    else Int64.sub (Int64.shift_left 1L half_bits) 1L
  in
  let input_len = 17 + ((half_bits + 7) / 8) in
  let pool_index = Int64.unsigned_div pool_start 1000L in
  let rec walk slot =
    let left = ref (Int64.shift_right_logical slot half_bits) in
    let right = ref (Int64.logand slot half_mask) in
    for round = 0 to 3 do
      let input =
        le_bytes_of_int64 seed ^ le_bytes_of_int64 pool_index
        ^ String.make 1 (Char.chr round)
        ^ le_bytes_of_int64 !right
      in
      let f =
        Int64.logand (blake3_first8 (String.sub input 0 input_len)) half_mask
      in
      let next_left = !right in
      let next_right = Int64.logxor !left f in
      left := next_left;
      right := next_right
    done;
    let slot = Int64.logor (Int64.shift_left !left half_bits) !right in
    if Int64.unsigned_compare slot size < 0 then Int64.add pool_start slot
    else walk slot
  in
  walk (Int64.sub ordinal pool_start)

let model_id_at state ordinal =
  if state.generator_version <> 1 then
    Error
      (Printf.sprintf "unsupported model-facing ID generator version %d"
         state.generator_version)
  else if state.generator_salt = "" then
    Error "a model ID salt must be nonempty"
  else
    let rec pool start pool_end =
      if Int64.unsigned_compare ordinal pool_end <= 0 then (start, pool_end)
      else
        let start = Int64.add pool_end 1L in
        let last =
          if
            Int64.unsigned_compare start
              (Int64.unsigned_div (-1L) 1000L)
            > 0
          then -1L
          else Int64.sub (Int64.mul start 1000L) 1L
        in
        pool start last
    in
    let pool_start, pool_end = pool 0L 999L in
    Ok
      { facing_salt = state.generator_salt;
        facing_ordinal = ordinal;
        facing_value =
          model_id_permute state.generator_seed pool_start pool_end ordinal }

let model_facing_id_digits id =
  let digits = u64_decimal id.facing_value in
  let width = ((String.length digits + 2) / 3) * 3 in
  String.make (width - String.length digits) '0' ^ digits

let model_facing_id_to_string id =
  id.facing_salt ^ model_facing_id_digits id

let rec sort_json_objects = function
  | J.Object fields ->
      J.Object
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, sort_json_objects v)) fields))
  | J.Array values -> J.Array (List.map sort_json_objects values)
  | value -> value

let model_id_key_of_json kind key =
  { key_kind = kind; key_key = J.to_string (sort_json_objects key) }

let model_id_map_lookup map key =
  let rec find ordinal = function
    | [] -> Ok None
    | bound :: rest ->
        if bound = key then
          match model_id_at map.map_initial (Int64.of_int ordinal) with
          | Ok id -> Ok (Some id)
          | Error e -> Error e
        else find (ordinal + 1) rest
  in
  find 0 map.map_keys

(* MemoryModelIdStore: session -> namespaces in insertion order. *)
type memory_model_id_store = (string * model_id_map list) list ref

let memory_model_id_store_new () = ref []

let memory_model_id_remove store session =
  store := List.filter (fun (id, _) -> id <> session) !store

let memory_model_id_snapshot store session =
  match List.assoc_opt session !store with Some maps -> maps | None -> []

let memory_model_id_initialize store session maps =
  store :=
    (session, maps)
    :: List.filter (fun (id, _) -> id <> session) !store;
  Ok ()

let memory_model_id_lookup store session key =
  match
    List.find_opt
      (fun map -> map.map_initial.generator_salt = key.key_kind)
      (memory_model_id_snapshot store session)
  with
  | None -> Ok None
  | Some map -> model_id_map_lookup map key.key_key

let random_u64 () =
  let bytes = Codex_ids.random_bytes 8 in
  int64_of_le_bytes (Bytes.to_string bytes) 0

let memory_model_id_get_or_assign store session key =
  let maps = memory_model_id_snapshot store session in
  let maps =
    if
      List.exists
        (fun map -> map.map_initial.generator_salt = key.key_kind)
        maps
    then maps
    else
      maps
      @ [ { map_initial = model_id_generator_new (random_u64 ()) key.key_kind;
            map_keys = [] } ]
  in
  let index =
    let rec find i = function
      | [] -> 0
      | map :: rest ->
          if map.map_initial.generator_salt = key.key_kind then i
          else find (i + 1) rest
    in
    find 0 maps
  in
  let map = List.nth maps index in
  match model_id_map_lookup map key.key_key with
  | Error e -> Error e
  | Ok (Some id) -> Ok id
  | Ok None -> (
      match
        model_id_at map.map_initial (Int64.of_int (List.length map.map_keys))
      with
      | Error e -> Error e
      | Ok id ->
          let maps =
            List.mapi
              (fun i map ->
                if i = index then
                  { map with map_keys = map.map_keys @ [ key.key_key ] }
                else map)
              maps
          in
          let* () = memory_model_id_initialize store session maps in
          Ok id)

(* SQLite SessionModelIdStore over the state database. *)
let sqlite_model_id_lookup runtime session key =
  let* rows =
    run_plan runtime
      (Workers.model_id_lookup_plan ~session_id:session ~kind:key.key_kind
         ~external_key:key.key_key)
  in
  match rows with
  | [ initial_state; ordinal ] :: _ -> (
      match J.of_string_result (cell initial_state) with
      | Error e -> Error e
      | Ok json -> (
          match generator_state_of_json json with
          | Error e -> Error e
          | Ok state -> (
              match model_id_at state (cell_i64 ordinal) with
              | Ok id -> Ok (Some id)
              | Error e -> Error e)))
  | _ -> Ok None

let sqlite_model_id_get_or_assign runtime session key =
  let* existing = sqlite_model_id_lookup runtime session key in
  match existing with
  | Some id -> Ok id
  | None ->
      (* Re-lookup under the write lock upstream; sequential here,
         the insert's ordinal allocation is the atomic step. *)
      let* existing = sqlite_model_id_lookup runtime session key in
      (match existing with
       | Some id -> Ok id
       | None ->
           let* initial_rows =
             run_plan runtime
               (Workers.model_id_initial_state_plan ~session_id:session
                  ~kind:key.key_kind)
           in
           let first, initial =
             match initial_rows with
             | [ initial_state ] :: _ -> (
                 match J.of_string_result (cell initial_state) with
                 | Ok json -> (
                     match generator_state_of_json json with
                     | Ok state -> (false, state)
                     | Error _ ->
                         ( true,
                           model_id_generator_new (random_u64 ())
                             key.key_kind ))
                 | Error _ ->
                     ( true,
                       model_id_generator_new (random_u64 ()) key.key_kind ))
             | _ ->
                 (true, model_id_generator_new (random_u64 ()) key.key_kind)
           in
           let initial_state_json =
             if first then
               Some (J.to_string (generator_state_to_json initial))
             else None
           in
           let* rows =
             run_plan runtime
               (Workers.model_id_insert_plan ~session_id:session
                  ~kind:key.key_kind ~external_key:key.key_key
                  ~initial_state_json)
           in
           (match rows with
            | [ ordinal ] :: _ -> model_id_at initial (cell_i64 ordinal)
            | _ -> Error "model ID insert returned no ordinal"))

let sqlite_model_id_snapshot runtime session =
  let* rows = run_plan runtime (Workers.model_id_snapshot_plan session) in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | [ initial_state; keys ] :: rest -> (
        match
          J.of_string_result (cell initial_state), J.of_string_result (cell keys)
        with
        | Ok initial_json, Ok (J.Array key_values) -> (
            match generator_state_of_json initial_json with
            | Error e -> Error e
            | Ok initial ->
                go
                  ({ map_initial = initial;
                     map_keys =
                       List.filter_map
                         (function J.String key -> Some key | _ -> None)
                         key_values }
                   :: acc)
                  rest)
        | Error e, _ -> Error e
        | _, Error e -> Error e
        | _ -> Error "invalid model ID snapshot row")
    | _ :: rest -> go acc rest
  in
  go [] rows

let sqlite_model_id_initialize runtime session maps =
  let plan_maps =
    List.map
      (fun map ->
        ( map.map_initial.generator_salt,
          J.to_string (generator_state_to_json map.map_initial),
          J.to_string
            (J.Array (List.map (fun key -> J.String key) map.map_keys)) ))
      maps
  in
  run_unit runtime
    (Workers.model_id_initialize_plan ~session_id:session plan_maps)

type model_id_store =
  | Model_id_memory_store of memory_model_id_store
  | Model_id_sqlite_store of runtime

let model_id_store_lookup store session key =
  match store with
  | Model_id_memory_store memory -> memory_model_id_lookup memory session key
  | Model_id_sqlite_store runtime ->
      sqlite_model_id_lookup runtime session key

let model_id_store_get_or_assign store session key =
  match store with
  | Model_id_memory_store memory ->
      memory_model_id_get_or_assign memory session key
  | Model_id_sqlite_store runtime ->
      sqlite_model_id_get_or_assign runtime session key

let model_id_store_snapshot store session =
  match store with
  | Model_id_memory_store memory -> Ok (memory_model_id_snapshot memory session)
  | Model_id_sqlite_store runtime -> sqlite_model_id_snapshot runtime session

let model_id_store_initialize store session maps =
  match store with
  | Model_id_memory_store memory ->
      memory_model_id_initialize memory session maps
  | Model_id_sqlite_store runtime ->
      sqlite_model_id_initialize runtime session maps

(* SessionModelIdMapping: store errors defer until first use. *)
type session_model_id_mapping = {
  mapping_session_id : string;
  mapping_store : (model_id_store, string) result;
}

let session_model_id_mapping_new session_id store =
  { mapping_session_id = session_id; mapping_store = store }

let session_model_id_mapping_get_or_assign mapping key =
  match mapping.mapping_store with
  | Error e -> Error ("session model ID store: " ^ e)
  | Ok store ->
      model_id_store_get_or_assign store mapping.mapping_session_id key

(* fork: snapshot the source once, install into the destination
   session before it issues aliases of its own; an empty source
   installs nothing. *)
let session_model_id_mapping_fork mapping session_id store =
  match mapping.mapping_store with
  | Error e -> Error e
  | Ok source ->
      let* maps =
        model_id_store_snapshot source mapping.mapping_session_id
      in
      let* () =
        if maps = [] then Ok ()
        else model_id_store_initialize store session_id maps
      in
      Ok { mapping_session_id = session_id; mapping_store = Ok store }

(* ---------- thread_metadata.rs get_threads ---------- *)

let thread_metadata_batch_size = 999

(* Batched metadata reads: missing or invalid rows are skipped
   independently, duplicates collapse, empty input is empty. *)
let get_threads runtime thread_ids =
  let rec chunks acc ids =
    match ids with
    | [] -> List.rev acc
    | _ ->
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | x :: rest ->
              if n = 0 then (List.rev acc, x :: rest)
              else take (n - 1) (x :: acc) rest
        in
        let chunk, rest = take thread_metadata_batch_size [] ids in
        chunks (chunk :: acc) rest
  in
  let rec go acc = function
    | [] -> Ok acc
    | chunk :: rest -> (
        let statement =
          stmt
            ("SELECT " ^ Workers.thread_select_columns
             ^ " FROM threads WHERE threads.id IN ("
             ^ Stores.in_placeholders (List.length chunk)
             ^ ")")
            (List.map text chunk)
        in
        match run_statement runtime statement with
        | Error e -> Error e
        | Ok rows ->
            let acc =
              List.fold_left
                (fun acc row ->
                  match Rt.row_timestamp_error row with
                  | Some _ -> acc
                  | None ->
                      let metadata = Rt.metadata_of_row row in
                      (metadata.Rt.base.Db.id, metadata)
                      :: List.remove_assoc metadata.Rt.base.Db.id acc)
                acc rows
            in
            go acc rest)
  in
  go [] (chunks [] thread_ids)

(* ---------- backfill.rs (bodies in Codex_state_db) ---------- *)

let get_backfill_state runtime = Db.get_backfill_state ~codex_home:(home runtime)

let try_claim_backfill runtime lease_seconds =
  Db.try_claim_backfill ~codex_home:(home runtime) ~lease_seconds

let mark_backfill_running runtime =
  Db.mark_backfill_running ~codex_home:(home runtime)

let checkpoint_backfill runtime watermark =
  Db.checkpoint_backfill ~codex_home:(home runtime) ~watermark

let mark_backfill_complete runtime last_watermark =
  Db.mark_backfill_complete ~codex_home:(home runtime) ~last_watermark

(* ---------- recovery.rs ---------- *)

type runtime_db_backup = Db.runtime_db_backup

type runtime_db_path = { rdb_label : string; rdb_path : string }

let runtime_db_specs =
  [ ("state DB", Db.Db_state);
    ("log DB", Db.Db_logs);
    ("goals DB", Db.Db_goals);
    ("memories DB", Db.Db_memories);
    ("memories v2 DB", Db.Db_memories_v2);
    ("queue DB", Db.Db_queue);
    ("thread history DB", Db.Db_thread_history) ]

let runtime_db_paths codex_home =
  List.map
    (fun (label, kind) ->
      { rdb_label = label; rdb_path = Db.db_path ~codex_home kind })
    runtime_db_specs

(* Task-local upstream; a process-local scope ref here, nested
   scopes restore the outer report. *)
let recovery_backups_scope : runtime_db_backup list ref option ref = ref None

let collect_runtime_db_backups startup =
  let previous = !recovery_backups_scope in
  let report = ref [] in
  recovery_backups_scope := Some report;
  let result =
    try startup ()
    with exn ->
      recovery_backups_scope := previous;
      raise exn
  in
  recovery_backups_scope := previous;
  (result, !report)

let backup_runtime_db_for_fresh_start db_path =
  match Db.backup_runtime_db_for_fresh_start db_path with
  | Error e -> Error e
  | Ok backups ->
      (match !recovery_backups_scope with
       | Some report -> report := !report @ backups
       | None -> ());
      Ok backups

type runtime_db_init_error = {
  init_error_label : string;
  init_error_operation : string;
  init_error_path : string;
  init_error_source : string;
}

let runtime_db_init_error_to_string error =
  Printf.sprintf "failed to %s %s at %s: %s" error.init_error_operation
    error.init_error_label error.init_error_path error.init_error_source

(* Corruption is a property of the source error, never of the
   path text: a corrupt-looking path with a permission error
   does not classify. *)
let is_sqlite_corruption_error error =
  Db.is_sqlite_corruption_error error.init_error_source

let runtime_db_path_for_corruption_error error =
  if is_sqlite_corruption_error error then Some error.init_error_path
  else None

(* StateRuntime::init open order (state, logs, goals, memories,
   queue), each failure carrying its label/path; then the
   round-24 handle with its timestamp high-water marks. *)
let init_runtime ~codex_home ~provider =
  let specs =
    [ ("state DB", Db.Db_state);
      ("log DB", Db.Db_logs);
      ("goals DB", Db.Db_goals);
      ("memories DB", Db.Db_memories);
      ("queue DB", Db.Db_queue) ]
  in
  let rec open_all = function
    | [] -> (
        match Rt.init ~codex_home ~provider with
        | Ok runtime -> Ok runtime
        | Error source ->
            Error
              { init_error_label = "state DB";
                init_error_operation = "open";
                init_error_path = Db.db_path ~codex_home Db.Db_state;
                init_error_source = source })
    | (label, kind) :: rest -> (
        match Db.init_db ~codex_home kind with
        | Ok _ -> open_all rest
        | Error source ->
            Error
              { init_error_label = label;
                init_error_operation = "open";
                init_error_path = Db.db_path ~codex_home kind;
                init_error_source = source })
  in
  open_all specs
