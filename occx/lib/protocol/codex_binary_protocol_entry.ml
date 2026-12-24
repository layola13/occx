(* Binary protocol entry points (T2 protocol, differential
   fix round 2). The dominant true-difference cluster in
   pass 1/2 is binary wiring: transcribed protocol semantics
   that bin/main never drives (rollout envelope without
   ordinal/world_state/turn_context/token_usage_record,
   no state sqlite, generate-ts/json-schema stubs, thread
   list without readStates, login status stub wording).
   This module is the direct-call surface the integrator
   root wires to: every function here executes the already
   transcribed semantics end to end (file IO, sqlite plans,
   event ordering, serialization) so root code supplies
   only configuration values, never re-derived protocol
   rules. No new semantics are invented: ordering follows
   the oracle exec rollout (0.164.0-alpha.9 capture:
   session_meta, task_started, initial response items,
   world_state, turn_context, thread_settings_applied,
   turn items with item_completed, token_usage_record,
   token_count, task_complete; ordinals 0..n in paginated
   mode) and upstream 52baeae recorder/state_db/export
   bodies transcribed in the sibling modules.

   Reuse (iron rule): Codex_rollout recorder/ordinal,
   Codex_rollout_filesystem writer lock, Codex_state_db
   init_all/exec engine, Codex_state_runtime_record_stores
   read-state plans + renderer, Codex_permissions_
   filesystem_facts host probes, Codex_rollout_thread_list
   page shape. ococ has no codex binary-entry surface. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Models = Codex_models
module Rollout = Codex_rollout
module Rollout_fs = Codex_rollout_filesystem
module Db = Codex_state_db
module Stores = Codex_state_runtime_record_stores
module Thread_list = Codex_rollout_thread_list
module Fs_facts = Codex_permissions_filesystem_facts
module Items = Codex_items
module Policy = Codex_rollout_persistence_policy

(* ================= rollout recorder ================= *)

(* One writer per rollout path: sidecar .lock held with
   lockf for the recorder lifetime (writer_lock.rs), ordinal
   state advanced per record (ordinal.rs). Ephemeral
   recorders write nothing and take no lock, matching
   upstream ephemeral threads. *)
type recorder = {
  recorder_path : string;
  recorder_ephemeral : bool;
  mutable recorder_ordinal : Rollout.ordinal_state;
  recorder_lock_fd : Unix.file_descr option;
  (* State projection target (fix round 3): upstream the
     recorder's writes are folded into the state sqlite
     threads row (rollout/state_db.rs apply_rollout_items,
     warn-and-continue on failure). Root wiring drove the
     recorder + init_all but nothing projected, so
     threads stayed empty and thread/list returned no
     data after a completed exec turn (pass 4 probe).
     The recorder now reconciles its rollout file into
     the state db after create / each turn / close;
     reconcile_rollout is the same metadata fold
     (metadata_from_items + upsert with steal guard),
     so the observable row matches the incremental
     upstream projection. *)
  recorder_codex_home : string option;
  recorder_default_provider : string;
  (* Fix round 6: the recorder owns the persistence policy
     (rollout/src/policy.rs persisted_rollout_item) and the
     item_completed synthesis, both keyed on the thread's
     history mode; thread_id stamps synthesized
     ItemCompletedEvents. Root supplies neither. *)
  recorder_history_mode : Proto.thread_history_mode;
  recorder_thread_id : string;
}

let project_recorder recorder =
  if not recorder.recorder_ephemeral then
    match recorder.recorder_codex_home with
    | None -> ()
    | Some codex_home ->
        (* upstream warns and continues on projection
           failure; the rollout line is already durable *)
        ignore
          (Db.reconcile_rollout ~codex_home
             ~default_provider:recorder.recorder_default_provider
             recorder.recorder_path);
        (* fix round 4: the same durable lines also project
           into thread_history (thread_turns/thread_items/
           checkpoint); pass 4 found those tables empty after
           a completed turn because only the state-db fold ran *)
        ignore
          (Codex_thread_history_projection.project_rollout_file ~codex_home
             recorder.recorder_path)

(* Resume/fork only hands us the rollout path; recover
   CODEX_HOME from the canonical sessions/YYYY/MM/DD or
   archived_sessions layout. *)
let codex_home_of_rollout_path path =
  let dir = Filename.dirname path in
  let parent = Filename.dirname dir in
  let grandparent = Filename.dirname parent in
  let great = Filename.dirname grandparent in
  if Filename.basename great = "sessions" then
    Some (Filename.dirname great)
  else if Filename.basename dir = "archived_sessions" then
    Some (Filename.dirname dir)
  else if Filename.basename parent = "archived_sessions" then
    Some (Filename.dirname parent)
  else None

let acquire_writer_lock path =
  Rollout.mkdir_p (Filename.dirname path);
  let lock_path = Rollout_fs.writer_lock_path path in
  let fd = Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644 in
  try
    Unix.lockf fd Unix.F_TLOCK 0;
    Ok fd
  with Unix.Unix_error _ ->
    Unix.close fd;
    Error
      (Printf.sprintf "rollout at %s is already open by another writer"
         path)

(* Append one already-projected envelope ({type,payload}
   plus optional metadata) as a rollout line: timestamp,
   ordinal, then the envelope fields in order, exactly the
   RolloutLine serialization. *)
let append_envelope ~path ~ordinal envelope =
  Rollout.mkdir_p (Filename.dirname path);
  Rollout.ensure_newline_terminated path;
  let line =
    match envelope with
    | J.Object fields ->
        J.Object
          (( "timestamp", J.String (Rollout.now_timestamp ()) )
           :: (match ordinal with
               | Some o -> [ ("ordinal", J.int64 o) ]
               | None -> [])
           @ fields)
    | other -> other
  in
  let oc =
    open_out_gen [ Open_append; Open_creat; Open_binary ] 0o644 path
  in
  output_string oc (J.to_string line);
  output_char oc '\n';
  flush oc;
  close_out oc

(* Fix round 6: every record passes the upstream
   persistence policy (policy.rs persisted_rollout_item)
   before it is durable. Pass 7 probe: the paginated
   rollout carried a legacy agent_message event_msg the
   oracle never persists (legacy events are Legacy-mode
   only; paginated threads persist ItemCompleted), and
   transient events / compaction_trigger response items
   were likewise written raw. Dropped items consume no
   ordinal; projected items (MCP/command truncation) are
   written in their projected form. *)
let recorder_record recorder item =
  if recorder.recorder_ephemeral then Ok ()
  else
    let history_mode =
      match recorder.recorder_history_mode with
      | Proto.History_paginated -> Policy.Paginated
      | Proto.History_legacy -> Policy.Legacy
    in
    match
      Policy.persisted_rollout_item
        (Rollout.rollout_item_to_json item)
        history_mode
    with
    | None -> Ok ()
    | Some envelope -> (
        match Rollout.ordinal_current recorder.recorder_ordinal with
        | Error e -> Error e
        | Ok ordinal ->
            append_envelope ~path:recorder.recorder_path ~ordinal
              envelope;
            recorder.recorder_ordinal <-
              Rollout.ordinal_advance recorder.recorder_ordinal;
            Ok ())

let recorder_record_event recorder event =
  recorder_record recorder
    (Rollout.Item_event_msg { event; rejected_audio_file_ids = [] })

let recorder_record_response_item recorder ?metadata item =
  recorder_record recorder (Rollout.Item_response_item { item; metadata })

let recorder_close recorder =
  project_recorder recorder;
  match recorder.recorder_lock_fd with
  | Some fd -> Rollout_fs.release_lock fd
  | None -> ()

(* New thread: session_meta is record 0. Core requests
   paginated history for new sessions (core session mod:
   requested_history_mode Paginated), so callers that pass
   the default session_meta (legacy) get paginated unless
   they explicitly keep legacy via [keep_history_mode]. *)
let recorder_create ~codex_home ~thread_id ~meta_line ~ephemeral
    ?(keep_history_mode = false) () =
  let meta_line =
    if keep_history_mode || ephemeral then meta_line
    else
      { meta_line with
        Proto.meta =
          { meta_line.Proto.meta with
            Proto.history_mode = Proto.History_paginated } }
  in
  let path =
    Rollout.rollout_path_for codex_home (Unix.gettimeofday ()) thread_id
  in
  let default_provider =
    Option.value meta_line.Proto.meta.Proto.model_provider
      ~default:"openai"
  in
  if ephemeral then
    Ok
      { recorder_path = path;
        recorder_ephemeral = true;
        recorder_ordinal = Rollout.Legacy;
        recorder_lock_fd = None;
        recorder_codex_home = None;
        recorder_default_provider = default_provider;
        recorder_history_mode = meta_line.Proto.meta.Proto.history_mode;
        recorder_thread_id = thread_id }
  else
    match acquire_writer_lock path with
    | Error e -> Error e
    | Ok fd ->
        let recorder =
          { recorder_path = path;
            recorder_ephemeral = false;
            recorder_ordinal =
              Rollout.ordinal_state_for_new_rollout
                meta_line.Proto.meta.Proto.history_mode None;
            recorder_lock_fd = Some fd;
            recorder_codex_home = Some codex_home;
            recorder_default_provider = default_provider;
            recorder_history_mode =
              meta_line.Proto.meta.Proto.history_mode;
            recorder_thread_id = thread_id }
        in
        (match
           recorder_record recorder (Rollout.Item_session_meta meta_line)
         with
         | Ok () ->
             project_recorder recorder;
             Ok recorder
         | Error e ->
             recorder_close recorder;
             Error e)

(* Resume/fork append: ordinal continues after the final
   record; a paginated file whose last record lost its
   ordinal is the upstream hard error, surfaced verbatim. *)
let recorder_resume ~path ~ephemeral =
  (* History mode / thread id / provider come from the
     file's session_meta, as upstream resume derives them;
     a missing or unreadable head falls back to legacy. *)
  let history_mode, thread_id, default_provider =
    match Rollout.read_rollout_lines path with
    | { Rollout.item = Rollout.Item_session_meta line; _ } :: _, _ ->
        ( line.Proto.meta.Proto.history_mode,
          line.Proto.meta.Proto.id,
          Option.value line.Proto.meta.Proto.model_provider
            ~default:"openai" )
    | _ -> (Proto.History_legacy, "", "openai")
  in
  if ephemeral then
    Ok
      { recorder_path = path;
        recorder_ephemeral = true;
        recorder_ordinal = Rollout.Legacy;
        recorder_lock_fd = None;
        recorder_codex_home = None;
        recorder_default_provider = default_provider;
        recorder_history_mode = history_mode;
        recorder_thread_id = thread_id }
  else
    match Rollout.ordinal_state_for_rollout path with
    | Error e -> Error e
    | Ok ordinal -> (
        match acquire_writer_lock path with
        | Error e -> Error e
        | Ok fd ->
            Ok
              { recorder_path = path;
                recorder_ephemeral = false;
                recorder_ordinal = ordinal;
                recorder_lock_fd = Some fd;
                recorder_codex_home = codex_home_of_rollout_path path;
                recorder_default_provider = default_provider;
                recorder_history_mode = history_mode;
                recorder_thread_id = thread_id })

let recorder_path recorder = recorder.recorder_path

let recorder_next_ordinal recorder =
  Rollout.ordinal_current recorder.recorder_ordinal

(* ================= turn event sequence ================= *)

(* Inputs root supplies per turn; absent pieces are skipped,
   present pieces are emitted in upstream persistence order.
   [turn_items] are already-paired (response item, optional
   item_completed event) in completion order. *)
type turn_record_inputs = {
  turn_started : Proto.turn_started_event option;
  initial_response_items : (Models.response_item * J.t option) list;
  world_state : Proto.world_state_item option;
  turn_context : Proto.turn_context_item option;
  thread_settings_applied : Proto.thread_settings_applied_event option;
  turn_items :
    (Models.response_item * J.t option * Proto.event_msg option) list;
  token_usage_record : Proto.token_usage_record option;
  token_count :
    (Proto.token_usage_info option * Proto.rate_limit_snapshot option)
    option;
  turn_complete : Proto.turn_complete_event option;
}

let turn_record_inputs_empty =
  { turn_started = None;
    initial_response_items = [];
    world_state = None;
    turn_context = None;
    thread_settings_applied = None;
    turn_items = [];
    token_usage_record = None;
    token_count = None;
    turn_complete = None }

let event_item event =
  Rollout.Item_event_msg { event; rejected_audio_file_ids = [] }

let turn_rollout_sequence inputs =
  let started =
    match inputs.turn_started with
    | Some e -> [ event_item (Proto.Turn_started_event e) ]
    | None -> []
  in
  let initial =
    List.map
      (fun (item, metadata) -> Rollout.Item_response_item { item; metadata })
      inputs.initial_response_items
  in
  let world =
    match inputs.world_state with
    | Some w -> [ Rollout.Item_world_state w ]
    | None -> []
  in
  let context =
    match inputs.turn_context with
    | Some t -> [ Rollout.Item_turn_context t ]
    | None -> []
  in
  let settings =
    match inputs.thread_settings_applied with
    | Some e -> [ event_item (Proto.ThreadSettingsApplied_event e) ]
    | None -> []
  in
  let items =
    List.concat_map
      (fun (item, metadata, completed) ->
        let response = Rollout.Item_response_item { item; metadata } in
        match completed with
        | None -> [ response ]
        | Some
            (Proto.ItemCompleted_event
               { Proto.item = Items.Item_agent_message _; _ } as e) ->
            (* upstream persists the agent completion ahead
               of its response item (pass 7 oracle ordinals
               9 then 10); the user completion follows its
               response item (7 then 8) *)
            [ event_item e; response ]
        | Some e -> [ response; event_item e ])
      inputs.turn_items
  in
  let usage_record =
    match inputs.token_usage_record with
    | Some r -> [ Rollout.Item_token_usage_record r ]
    | None -> []
  in
  let token_count =
    match inputs.token_count with
    | Some (info, rate_limits) ->
        [ event_item (Proto.Token_count_event { info; rate_limits }) ]
    | None -> []
  in
  let complete =
    match inputs.turn_complete with
    | Some e -> [ event_item (Proto.Turn_complete_event e) ]
    | None -> []
  in
  started @ initial @ world @ context @ settings @ items @ usage_record
  @ token_count @ complete

(* Fix round 6 item_completed synthesis. Upstream core
   emits ItemCompleted events for the user prompt and each
   agent message and the paginated recorder persists them
   (policy.rs); root supplies only response items plus a
   legacy agent_message event, so pass 7 rollouts had no
   item_completed at all -- thread_history items stayed 0
   and the state fold never saw a UserMessage completion,
   leaving title/preview/first_user_message empty (extract
   .rs sets them from item_completed, never from a bare
   user response item). The entry now derives the missing
   completions from the response items root already
   supplies, in oracle order: prompt response item,
   item_completed UserMessage, item_completed
   AgentMessage, assistant response item. Only paginated
   recorders synthesize; legacy threads keep the legacy
   events the policy retains. Explicitly supplied
   item_completed events are never duplicated. *)
let turn_id_of_inputs inputs =
  match inputs.turn_started with
  | Some e -> e.Proto.turn_id
  | None -> (
      match inputs.turn_complete with
      | Some e -> e.Proto.turn_id
      | None -> (
          match inputs.turn_context with
          | Some t -> Option.value t.Proto.turn_id ~default:""
          | None -> ""))

let now_ms () =
  Int64.of_float (Unix.gettimeofday () *. 1000.0)

let item_completed_event recorder inputs item started_ms completed_ms =
  Proto.ItemCompleted_event
    { Proto.thread_id = recorder.recorder_thread_id;
      turn_id = turn_id_of_inputs inputs;
      item;
      content_token_count = None;
      started_at_ms = Some started_ms;
      completed_at_ms = completed_ms;
      extra = [] }

let user_input_of_content = function
  | Models.Input_text { text } ->
      Some (Models.User_text { text; text_elements = [] })
  | Models.Input_image { image; detail } ->
      Some (Models.User_image { image; detail })
  | Models.Input_audio { audio } -> Some (Models.User_audio { audio })
  | Models.Output_text _ -> None

(* A prompt is a user-role message whose content kinds are
   absent or user-authored; harness context messages
   (environment_context and friends) stay initial items. *)
let is_prompt_item = function
  | Models.Message { role = "user"; passthrough; _ } -> (
      match passthrough with
      | None -> true
      | Some pt -> (
          match pt.Models.pt_content_item_kinds with
          | None -> true
          | Some kinds ->
              List.exists
                (fun kind ->
                  String.length kind >= 5
                  && String.sub kind 0 5 = "user.")
                kinds))
  | _ -> false

let with_message_id item =
  match item with
  | Models.Message ({ id = None; _ } as m) ->
      Models.Message
        { m with id = Some ("msg_" ^ Codex_ids.new_uuid_v7 ()) }
  | other -> other

let synthesize_turn_inputs recorder inputs =
  if recorder.recorder_history_mode <> Proto.History_paginated then
    inputs
  else
    let started_ms =
      match inputs.turn_started with
      | Some { Proto.started_at = Some secs; _ } ->
          Int64.mul secs 1000L
      | _ -> now_ms ()
    in
    let completed_ms =
      match inputs.turn_complete with
      | Some { Proto.completed_at = Some secs; _ } ->
          Int64.mul secs 1000L
      | _ -> now_ms ()
    in
    (* Prompt items move out of the initial block (oracle
       persists them after thread_settings_applied) and
       gain their UserMessage completion. *)
    let initial, prompts =
      List.partition
        (fun (item, _) -> not (is_prompt_item item))
        inputs.initial_response_items
    in
    let prompt_items =
      List.map
        (fun (item, metadata) ->
          let item = with_message_id item in
          let content =
            match item with
            | Models.Message { content; _ } ->
                List.filter_map user_input_of_content content
            | _ -> []
          in
          let completed =
            item_completed_event recorder inputs
              (Items.Item_user_message
                 { Items.umi_id = Codex_ids.new_uuid_v7 ();
                   umi_client_id = None;
                   umi_content = content })
              started_ms started_ms
          in
          (item, metadata, Some completed))
        prompts
    in
    (* Assistant messages: a paired legacy agent_message
       event (or none) becomes the AgentMessage completion,
       emitted before the response item as upstream does;
       other paired events keep their position. *)
    let turn_items =
      List.concat_map
        (fun (item, metadata, completed) ->
          match (item, completed) with
          | Models.Message { role = "assistant"; id; content; phase; _ },
            (None | Some (Proto.Agent_message_event _)) ->
              let item_id =
                Option.value id
                  ~default:("msg_" ^ Codex_ids.new_uuid_v7 ())
              in
              let item =
                match item with
                | Models.Message m ->
                    Models.Message { m with id = Some item_id }
                | other -> other
              in
              let text_content =
                List.filter_map
                  (function
                    | Models.Output_text { text; _ }
                    | Models.Input_text { text } ->
                        Some (Items.Agent_content_text { text })
                    | _ -> None)
                  content
              in
              let phase =
                match completed with
                | Some (Proto.Agent_message_event e) ->
                    (match e.Proto.phase with
                     | Some _ as p -> p
                     | None -> phase)
                | _ -> phase
              in
              let memory_citation =
                match completed with
                | Some (Proto.Agent_message_event e) ->
                    e.Proto.memory_citation
                | _ -> None
              in
              let completion =
                item_completed_event recorder inputs
                  (Items.Item_agent_message
                     { Items.ami_moderation = None;
                       ami_id = item_id;
                       ami_content = text_content;
                       ami_phase = phase;
                       ami_memory_citation = memory_citation;
                       ami_delivery = None;
                       ami_questions = None;
                       ami_file_environment = None;
                       ami_content_format = None;
                       ami_rendering = None })
                  completed_ms completed_ms
              in
              [ (item, metadata, Some completion) ]
          | _ -> [ (item, metadata, completed) ])
        inputs.turn_items
    in
    { inputs with
      initial_response_items = initial;
      turn_items = prompt_items @ turn_items }

let record_turn recorder inputs =
  let inputs = synthesize_turn_inputs recorder inputs in
  match
    List.fold_left
      (fun acc item ->
        match acc with
        | Error _ -> acc
        | Ok () -> recorder_record recorder item)
      (Ok ()) (turn_rollout_sequence inputs)
  with
  | Ok () ->
      project_recorder recorder;
      Ok ()
  | Error _ as e -> e

(* Serialization entry: one JSONL line exactly as persisted
   (timestamp, ordinal, type, payload, metadata order). *)
let rollout_line_string ~timestamp ~ordinal item =
  Rollout.rollout_line_to_string
    { Rollout.timestamp; ordinal; images = None; item }

(* ================= state databases ================= *)

(* Startup entry: create/migrate the six runtime databases
   upstream opens (state, logs, goals, memories, queue,
   thread_history). Returns their paths in init order.
   Root calls this once per process before thread/list,
   exec, or app-server dispatch. *)
let state_databases_entry ~codex_home = Db.init_all ~codex_home

let state_database_paths ~codex_home =
  List.map (Db.db_path ~codex_home)
    [ Db.Db_state; Db.Db_logs; Db.Db_goals; Db.Db_memories; Db.Db_queue;
      Db.Db_thread_history ]

(* Execute a record-stores plan against the state database
   through the transcribed sqlite engine (hex-literal
   rendering, numbered placeholders included). *)
let execute_state_plan ~codex_home plan =
  Db.exec_sql
    (Db.db_path ~codex_home Db.Db_state)
    (Stores.render_plan plan)

(* thread/list readStates: run the chunked read-state plans
   and shape the wire map {threadId: {firstUnread,
   revision}}; receipt-less threads carry the initial
   revision bound to their id (thread_read_state.rs). *)
let thread_read_states_entry ~codex_home thread_ids =
  let db = Db.db_path ~codex_home Db.Db_state in
  let rec query_chunks acc = function
    | [] -> Ok (List.rev acc)
    | ids ->
        let chunk, rest =
          let rec take n acc = function
            | [] -> (List.rev acc, [])
            | x :: xs ->
                if n = 0 then (List.rev acc, x :: xs)
                else take (n - 1) (x :: acc) xs
          in
          take Stores.read_states_chunk_size [] ids
        in
        let placeholders =
          String.concat ", "
            (List.map (fun id -> Db.sql_text id) chunk)
        in
        (match
           Db.query db
             [ "t.id"; "r.first_unread_turn"; "r.revision" ]
             (Printf.sprintf
                "FROM threads t LEFT JOIN thread_read_receipts r \
                 ON r.thread_id = t.id WHERE t.id IN (%s)"
                placeholders)
         with
         | Error e -> Error e
         | Ok rows ->
             let entries =
               List.filter_map
                 (function
                   | [ Some id; first_unread; revision ] ->
                       let state =
                         Stores.read_state_of_row id first_unread revision
                       in
                       Some
                         ( id,
                           (* ThreadReadState wire shape
                              (v2/thread.rs + thread_read_
                              state.rs to_api): firstUnread
                              is null when read,
                              {type:"threadStart"} for the
                              empty-string whole-thread mark,
                              {type:"turn",turnId} otherwise.
                              Fix round 6: this entry emitted
                              a firstUnreadTurn string field
                              no upstream client accepts. *)
                           J.obj
                             [ ( "firstUnread",
                                 J.some
                                   (match
                                      state.Stores.first_unread_turn
                                    with
                                    | None -> J.Null
                                    | Some "" ->
                                        J.obj
                                          [ ( "type",
                                              J.some
                                                (J.String
                                                   "threadStart") ) ]
                                    | Some turn_id ->
                                        J.obj
                                          [ ( "type",
                                              J.some
                                                (J.String "turn") );
                                            ( "turnId",
                                              J.some
                                                (J.String turn_id) )
                                          ]) );
                               ( "revision",
                                 J.some (J.String state.Stores.read_revision)
                               ) ] )
                   | _ -> None)
                 rows
             in
             query_chunks (List.rev_append entries acc) rest)
  in
  match query_chunks [] thread_ids with
  | Error e -> Error e
  | Ok entries -> Ok (J.Object entries)

(* ThreadListResponse wire shape: data + readStates +
   nextCursor + backwardsCursor (experimental readStates
   field included unconditionally, as the oracle emits
   it). [data] rows are shaped by the app-server track;
   this entry owns the envelope and the readStates map. *)
let thread_list_response_entry ~codex_home ~data ~thread_ids ~next_cursor
    ~backwards_cursor =
  match thread_read_states_entry ~codex_home thread_ids with
  | Error e -> Error e
  | Ok read_states ->
      Ok
        (J.obj
           [ ("data", J.some (J.Array data));
             ("readStates", J.some read_states);
             ( "nextCursor",
               J.some
                 (match next_cursor with
                  | Some c -> J.String c
                  | None -> J.Null) );
             ( "backwardsCursor",
               J.some
                 (match backwards_cursor with
                  | Some c -> J.String c
                  | None -> J.Null) ) ])

(* ================= schema generation ================= *)

(* generate-ts / generate-json-schema entry shape: write a
   (path, contents) tree under [out_dir], creating parent
   directories, refusing paths that escape the tree.
   Returns the file count. The tree itself comes from the
   transcribed export generator / precomputed registry;
   root passes it in, this entry owns the filesystem
   contract (upstream export.rs write behaviour). *)
let write_export_tree_entry ~out_dir files =
  let escapes path =
    String.length path = 0 || path.[0] = '/'
    || List.mem ".." (String.split_on_char '/' path)
  in
  match List.find_opt (fun (path, _) -> escapes path) files with
  | Some (path, _) ->
      Error (Printf.sprintf "export path escapes output directory: %s" path)
  | None ->
      Rollout.mkdir_p out_dir;
      List.iter
        (fun (path, contents) ->
          let full = Filename.concat out_dir path in
          Rollout.mkdir_p (Filename.dirname full);
          let oc = open_out_bin full in
          output_string oc contents;
          close_out oc)
        files;
      Ok (List.length files)

(* Stable generate trees (fix round 5): protocol embeds the
   source-baseline stable JSON schema documents verbatim
   (Codex_json_schema.documents, 335 docs) and the stable TS
   type registry (Codex_generated_schema.type_mappings, 849
   types + the two index.ts barrels = 851 files). Root /
   appserver write these instead of their experimental-
   inclusive generator tree for the default (non-
   --experimental) generate-ts / generate-json-schema runs;
   --experimental keeps the generator tree. JSON contents
   are serde_json pretty form (2-space indent, no trailing
   newline), byte-identical to the source schema tree. *)
let json_pretty value =
  let buf = Buffer.create 4096 in
  let indent depth =
    Buffer.add_string buf (String.make (depth * 2) ' ')
  in
  let rec go depth = function
    | J.Object [] -> Buffer.add_string buf "{}"
    | J.Array [] -> Buffer.add_string buf "[]"
    | J.Object fields ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (key, field_value) ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (depth + 1);
            Buffer.add_string buf (J.to_string (J.String key));
            Buffer.add_string buf ": ";
            go (depth + 1) field_value)
          fields;
        Buffer.add_char buf '\n';
        indent depth;
        Buffer.add_char buf '}'
    | J.Array items ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i item ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (depth + 1);
            go (depth + 1) item)
          items;
        Buffer.add_char buf '\n';
        indent depth;
        Buffer.add_char buf ']'
    | scalar -> Buffer.add_string buf (J.to_string scalar)
  in
  go 0 value;
  Buffer.contents buf

let strip_prefix prefix path =
  let n = String.length prefix in
  if String.length path > n && String.sub path 0 n = prefix then
    String.sub path n (String.length path - n)
  else path

let stable_json_schema_tree_entry () =
  List.map
    (fun doc ->
      ( strip_prefix "schema/json/"
          doc.Codex_json_schema.doc_path,
        json_pretty (J.of_string doc.Codex_json_schema.doc_json) ))
    Codex_json_schema.documents

let stable_typescript_paths_entry () =
  let prefix = "codex-rs/app-server-protocol/schema/typescript/" in
  List.map
    (fun mapping ->
      strip_prefix prefix mapping.Codex_generated_schema.ts_path)
    Codex_generated_schema.type_mappings
  @ [ "index.ts"; "v2/index.ts" ]

(* Precomputed export trees (fix round 6): the embedded
   stable/experimental archives (precomputed_exports.rs
   include_bytes!) decoded exactly as load_exports does --
   zstd decode, then PrecomputedExports {typescript,
   json_schema, internal_json_schema} BTreeMaps (sorted
   path order). Pass 7 probe: generate-ts still emitted
   994 files for both default and --experimental and
   generate-json-schema 333/498, because protocol supplied
   only stable paths + the stable JSON tree; the full
   contents for both sets (stable TS 851 / JSON 335 /
   internal 1, experimental TS 1041 / JSON 501) are now
   supplied here for root/appserver to write verbatim
   instead of their generator tree. Error contexts are
   upstream's verbatim. *)
let base64_decode text =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length text in
  let buf = Buffer.create (n / 4 * 3) in
  let rec go i =
    if i + 4 <= n then begin
      let a = value text.[i] in
      let b = value text.[i + 1] in
      let c = if text.[i + 2] = '=' then 0 else value text.[i + 2] in
      let d = if text.[i + 3] = '=' then 0 else value text.[i + 3] in
      Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
      if text.[i + 2] <> '=' then
        Buffer.add_char buf
          (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
      if text.[i + 3] <> '=' then
        Buffer.add_char buf
          (Char.chr (((c land 3) lsl 6) lor d));
      go (i + 4)
    end
  in
  go 0;
  Buffer.contents buf

type precomputed_exports = {
  exports_typescript : (string * string) list;
  exports_json_schema : (string * string) list;
  exports_internal_json_schema : (string * string) list;
}

let string_map_of_json = function
  | J.Object fields ->
      List.filter_map
        (function
          | path, J.String contents -> Some (path, contents)
          | _ -> None)
        fields
      |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  | _ -> []

let load_precomputed_exports archive_base64 =
  match
    Rollout_fs.zstd_decompress (base64_decode archive_base64)
  with
  | Error _ ->
      Error "decompress precomputed app-server protocol exports"
  | Ok bytes -> (
      match J.of_string_result bytes with
      | Error _ ->
          Error "decode precomputed app-server protocol exports"
      | Ok json ->
          let map key =
            string_map_of_json
              (Option.value (J.find key json) ~default:(J.Object []))
          in
          Ok
            { exports_typescript = map "typescript";
              exports_json_schema = map "json_schema";
              exports_internal_json_schema =
                map "internal_json_schema" })

let stable_exports_cache = ref None
let experimental_exports_cache = ref None

let precomputed_exports_entry ~experimental =
  let cache =
    if experimental then experimental_exports_cache
    else stable_exports_cache
  in
  match !cache with
  | Some exports -> Ok exports
  | None -> (
      let archive =
        if experimental then
          Codex_precomputed_experimental_archive.archive_base64 ()
        else Codex_precomputed_stable_archive.archive_base64 ()
      in
      match load_precomputed_exports archive with
      | Ok exports ->
          cache := Some exports;
          Ok exports
      | Error _ as e -> e)

let stable_typescript_tree_entry () =
  Result.map
    (fun exports -> exports.exports_typescript)
    (precomputed_exports_entry ~experimental:false)

let experimental_typescript_tree_entry () =
  Result.map
    (fun exports -> exports.exports_typescript)
    (precomputed_exports_entry ~experimental:true)

let experimental_json_schema_tree_entry () =
  Result.map
    (fun exports -> exports.exports_json_schema)
    (precomputed_exports_entry ~experimental:true)

let internal_json_schema_tree_entry () =
  Result.map
    (fun exports -> exports.exports_internal_json_schema)
    (precomputed_exports_entry ~experimental:false)

(* generate-ts / generate-json-schema /
   generate-internal-json-schema write contract
   (precomputed_exports.rs): validated relative paths
   (empty or any non-Normal component is the verbatim
   error), parent creation, index/header rules for TS,
   optional prettier, trailing-whitespace trim. Returns
   the written file count. *)
let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

let validated_export_path path =
  let components = String.split_on_char '/' path in
  if
    path = ""
    || List.exists
         (fun component ->
           component = "" || component = "." || component = "..")
         components
  then Error ("invalid precomputed export path: " ^ path)
  else Ok path

let write_precomputed_export ~out_dir (path, contents) =
  match validated_export_path path with
  | Error _ as e -> e
  | Ok relative ->
      let full = Filename.concat out_dir relative in
      (try
         Rollout.mkdir_p (Filename.dirname full);
         let oc = open_out_bin full in
         output_string oc contents;
         close_out oc;
         Ok full
       with Sys_error message ->
         Error
           (Printf.sprintf "Failed to write %s: %s" full message))

let write_precomputed_tree ~out_dir files =
  let rec go written = function
    | [] -> Ok (List.rev written)
    | file :: rest -> (
        match write_precomputed_export ~out_dir file with
        | Ok full -> go (full :: written) rest
        | Error _ as e -> e)
  in
  go [] files

let trim_trailing_line_whitespace content =
  let buf = Buffer.create (String.length content) in
  let rec go start =
    if start < String.length content then begin
      let stop =
        match String.index_from_opt content start '\n' with
        | Some i -> i
        | None -> String.length content
      in
      let line_end = ref stop in
      while
        !line_end > start
        && (content.[!line_end - 1] = ' '
            || content.[!line_end - 1] = '\t')
      do
        decr line_end
      done;
      Buffer.add_substring buf content start (!line_end - start);
      if stop < String.length content then begin
        Buffer.add_char buf '\n';
        go (stop + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

let shell_quote text =
  "'" ^ String.concat "'\\''" (String.split_on_char '\'' text) ^ "'"

let generate_ts_entry ~out_dir ~experimental ~generate_indices
    ~ensure_headers ~prettier =
  match precomputed_exports_entry ~experimental with
  | Error _ as e -> e
  | Ok exports ->
      let files =
        List.filter_map
          (fun (path, contents) ->
            let is_index = Filename.basename path = "index.ts" in
            if is_index && not generate_indices then None
            else
              let contents =
                if ensure_headers || is_index then contents
                else if
                  String.length contents
                  >= String.length generated_ts_header
                  && String.sub contents 0
                       (String.length generated_ts_header)
                     = generated_ts_header
                then
                  String.sub contents
                    (String.length generated_ts_header)
                    (String.length contents
                     - String.length generated_ts_header)
                else contents
              in
              Some (path, contents))
          exports.exports_typescript
      in
      (match write_precomputed_tree ~out_dir files with
       | Error _ as e -> e
       | Ok written ->
           let prettier_result =
             match prettier with
             | Some prettier_bin when written <> [] ->
                 let command =
                   String.concat " "
                     (shell_quote prettier_bin
                      :: "--write" :: "--log-level" :: "warn"
                      :: List.map shell_quote written)
                 in
                 let status = Sys.command command in
                 if status = 0 then Ok ()
                 else
                   Error
                     (Printf.sprintf
                        "Prettier failed with status exit status: %d"
                        status)
             | _ -> Ok ()
           in
           (match prettier_result with
            | Error _ as e -> e
            | Ok () ->
                List.iter
                  (fun full ->
                    let contents = Rollout_fs.read_file_bytes full in
                    let trimmed =
                      trim_trailing_line_whitespace contents
                    in
                    if trimmed <> contents then
                      Rollout_fs.write_file_bytes full trimmed)
                  written;
                Ok (List.length written)))

let generate_json_entry ~out_dir ~experimental =
  match precomputed_exports_entry ~experimental with
  | Error _ as e -> e
  | Ok exports -> (
      match
        write_precomputed_tree ~out_dir exports.exports_json_schema
      with
      | Ok written -> Ok (List.length written)
      | Error _ as e -> e)

let generate_internal_json_entry ~out_dir =
  match precomputed_exports_entry ~experimental:false with
  | Error _ as e -> e
  | Ok exports -> (
      match
        write_precomputed_tree ~out_dir
          exports.exports_internal_json_schema
      with
      | Ok written -> Ok (List.length written)
      | Error _ as e -> e)

(* ================= login status ================= *)

(* `codex login status` decision (cli login.rs): no stored
   auth prints "Not logged in" and exits 1; stored auth
   prints the mode line and exits 0. Root supplies the
   stored mode (provider track owns auth.json); protocol
   owns the wording/exit contract. *)
type login_status = {
  login_lines : string list; (* stderr, in order *)
  login_exit_code : int;
}

(* [masked_api_key] is root/provider's safe_format_key
   output; the raw key never enters protocol. Headers auth
   cannot be loaded from storage upstream (unreachable). *)
let login_status_entry ?masked_api_key ?api_key_notice stored_mode =
  let ok lines = { login_lines = lines; login_exit_code = 0 } in
  match stored_mode with
  | None -> { login_lines = [ "Not logged in" ]; login_exit_code = 1 }
  | Some Codex_auth_account_plan_types.Auth_api_key ->
      ok
        (("API key configured - "
          ^ Option.value masked_api_key ~default:"")
         ::
         (match api_key_notice with Some n -> [ n ] | None -> []))
  | Some
      ( Codex_auth_account_plan_types.Auth_chatgpt
      | Codex_auth_account_plan_types.Auth_chatgpt_auth_tokens ) ->
      ok [ "Logged in using ChatGPT" ]
  | Some Codex_auth_account_plan_types.Auth_agent_identity ->
      ok [ "Logged in using access token" ]
  | Some Codex_auth_account_plan_types.Auth_personal_access_token ->
      ok [ "Logged in using personal access token" ]
  | Some Codex_auth_account_plan_types.Auth_bedrock_api_key ->
      ok [ "Logged in using Amazon Bedrock API key" ]
  | Some Codex_auth_account_plan_types.Auth_bedrock_access_keys ->
      ok [ "Logged in using Amazon Bedrock AWS access keys" ]
  | Some Codex_auth_account_plan_types.Auth_headers ->
      { login_lines =
          [ "Error checking login status: header auth cannot be loaded \
             from auth storage" ];
        login_exit_code = 1 }

(* ================= host probes ================= *)

(* Default host wiring for the injected-probe permission
   modules: root/sandbox call these instead of test
   doubles (filesystem facts transcribed 1:1 from
   protocol/src/permissions.rs std::fs calls). *)
let host_fs_probe = Fs_facts.host_fs_probe
let host_metadata_probe = Fs_facts.host_metadata_probe

(* Composed host facts (fix round 6 supply): sandbox/root
   call these instead of re-deriving the permission fact
   gathering -- tmpdir/slash-tmp special paths, the
   PrepareLinuxMounts/ELOOP prepared-entry filter,
   default read-only subpaths (gitdir pointer included),
   and ambient nested-project retention. All execute the
   real filesystem facts transcribed in
   Codex_permissions_filesystem_facts. *)
let resolve_tmpdir_entry = Fs_facts.resolve_tmpdir_special_path
let resolve_slash_tmp_entry = Fs_facts.resolve_slash_tmp_special_path

let prepared_entry_kept_entry = Fs_facts.prepared_entry_kept

let default_read_only_subpaths_entry =
  Fs_facts.default_read_only_subpaths_for_writable_root

let ambient_nested_projects_entry = Fs_facts.ambient_nested_projects

let ambient_read_only_subpath_kept_entry =
  Fs_facts.ambient_read_only_subpath_kept

let gitdir_effective_path_entry = Fs_facts.gitdir_effective_path

(* ================= model catalog ================= *)

(* model/list entry (fix round 4): root/provider supply the
   catalog snapshot + auth mode; protocol owns priority
   order, auth filter, default marking, v2 Model wire shape
   and catalog_processor pagination. Pass 4 model/list was
   empty data for lack of this surface. *)
let model_presets_entry = Codex_model_catalog_entry.presets_of_catalog
let model_list_response_entry =
  Codex_model_catalog_entry.model_list_response_entry

(* ================= thread history ================= *)

(* Read-path catch-up / delete for the thread_history db;
   the recorder already projects on create/turn/close. *)
let project_thread_history_entry =
  Codex_thread_history_projection.project_rollout_file

let delete_thread_history_entry =
  Codex_thread_history_projection.delete_thread_history
