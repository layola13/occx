(* Rollout persistence root wiring (differential fix round 2).

   Drives the protocol track's binary entry
   (Codex_binary_protocol_entry): recorder_create writes the
   session_meta record under the writer lock with ordinal
   state (paginated history for new threads), record_turn
   persists one turn in upstream order (task_started,
   initial response items, world_state, turn_context,
   thread_settings_applied, turn items, token_usage_record,
   token_count, task_complete), recorder_resume continues
   ordinals on resume/fork.  Startup also opens the state
   databases (state_databases_entry) once per process, and
   login status wording comes from login_status_entry.

   The root supplies only configuration values (cwd, model,
   approval policy, usage); ordering/serialization stay in
   the protocol track.  session_index.jsonl / history.jsonl
   appends keep the transcribed Rollout helpers. *)

module Rollout = Codex_protocol.Codex_rollout
module Proto = Codex_protocol.Codex_protocol_types
module Proto_cfg = Codex_protocol.Codex_config_types
module Models = Codex_protocol.Codex_models
module PJ = Codex_protocol.Codex_json
module Entry = Codex_protocol.Codex_binary_protocol_entry

type session = {
  thread_id : string;
  path : string;
  codex_home : string;
  ephemeral : bool;
  recorder : Entry.recorder;
  mutable turn_count : int;
}

let response_item_of_provider_json (j : Codex_provider.Codex_json.t) =
  let text = Codex_provider.Codex_json.to_string j in
  match PJ.of_string_result text with
  | Error e -> Error e
  | Ok pj -> Models.response_item_of_json pj

let provider_json_of_response_item item =
  let text = PJ.to_string (Models.response_item_to_json item) in
  match Codex_provider.Codex_json.of_string text with
  | Ok j -> Some j
  | Error _ -> None

let response_items_of_provider_json items =
  List.fold_left
    (fun acc j ->
      match acc with
      | Error _ -> acc
      | Ok items -> (
          match response_item_of_provider_json j with
          | Error e -> Error e
          | Ok item -> Ok (items @ [ item ])))
    (Ok []) items

(* Startup: create/migrate the six state databases upstream
   opens (state, logs, goals, memories, queue,
   thread_history).  Idempotent per process; failures are
   reported, not fatal to read-only surfaces. *)
let state_databases_started = ref false

let start_state_databases ~codex_home =
  if !state_databases_started then Ok []
  else
    match Entry.state_databases_entry ~codex_home with
    | Ok paths ->
        state_databases_started := true;
        Ok paths
    | Error e -> Error e

let create ~codex_home ~thread_id ~cwd ~model_provider ~originator
    ~source ~ephemeral =
  let meta =
    {
      (Proto.session_meta_default ()) with
      Proto.id = thread_id;
      session_id = thread_id;
      timestamp = Rollout.now_timestamp ();
      cwd;
      originator;
      cli_version = Codex_version.occx_version;
      source;
      model_provider = Some model_provider;
    }
  in
  match
    Entry.recorder_create ~codex_home ~thread_id
      ~meta_line:{ Proto.meta; git = None } ~ephemeral ()
  with
  | Error e -> Error e
  | Ok recorder ->
      Ok
        {
          thread_id;
          path = Entry.recorder_path recorder;
          codex_home;
          ephemeral;
          recorder;
          turn_count = 0;
        }

let close session = Entry.recorder_close session.recorder

let record_user_prompt session prompt =
  if not session.ephemeral then
    Rollout.append_history_entry session.codex_home session.thread_id
      prompt;
  Entry.recorder_record_event session.recorder
    (Proto.User_message_event
       { Proto.user_message_event_default with message = prompt })

let record_response_items session items =
  match response_items_of_provider_json items with
  | Error e -> Error e
  | Ok items ->
      List.fold_left
        (fun acc item ->
          match acc with
          | Error _ -> acc
          | Ok () -> Entry.recorder_record_response_item session.recorder item)
        (Ok ()) items

let record_agent_message session text =
  Entry.recorder_record_event session.recorder
    (Proto.Agent_message_event
       {
         Proto.agent_message_event_default with
         message = text;
         phase = Some Models.Phase_final_answer;
       })

let record_thread_name session name =
  if not session.ephemeral then
    Rollout.append_thread_name session.codex_home session.thread_id name

(* One full turn through record_turn: task_started, the user
   response items, turn_context, output items paired with
   the final agent_message event, token usage record +
   token_count, task_complete.  [usage] is the provider
   token usage for the turn (None when the stream carried
   none); [response_id] pairs it into the usage record. *)
type turn_record = {
  turn_id : string;
  prompt : string;
  cwd : string;
  model : string;
  approval_policy : Proto_cfg.ask_for_approval;
  user_items : Codex_provider.Codex_json.t list;
  output_items : Codex_provider.Codex_json.t list;
  agent_text : string;
  usage : Proto.token_usage option;
  response_id : string option;
  started_at_ms : int64;
  completed_at_ms : int64;
}

(* Incremental turn persistence: upstream records the user
   item at turn start and each completed response item as
   it occurs (record_conversation_items), flushing the
   rollout writer per item.  Batching the whole turn at
   turn end lost the entire in-flight turn -- prompt,
   tool calls and outputs -- when the window was closed
   mid-turn (user report 2026-12-28), and lost it all on
   a provider error too.  begin_turn persists
   task_started + turn_context + user items immediately;
   record_turn_item appends each completed item as it
   arrives (deduplicated by serialized form, so stream
   retries and the finish pass cannot double-write);
   finish_turn persists any remainder plus usage and
   task_complete, including on error/interrupt. *)
type turn_recorder = {
  tr_session : session;
  tr_turn_id : string;
  tr_model : string;
  tr_started_at_ms : int64;
  tr_persisted : (string, unit) Hashtbl.t;
  mutable tr_finished : bool;
}

let begin_turn session ~turn_id ~prompt ~cwd ~model
    ~approval_policy ~user_items ~started_at_ms =
  session.turn_count <- session.turn_count + 1;
  if not session.ephemeral then
    Rollout.append_history_entry session.codex_home session.thread_id
      prompt;
  match response_items_of_provider_json user_items with
  | Error e -> Error e
  | Ok user_items -> (
      match
        Entry.record_turn session.recorder
          {
            Entry.turn_record_inputs_empty with
            Entry.turn_started =
              Some
                {
                  Proto.turn_id;
                  client_turn_id = None;
                  root_turn_id = Some turn_id;
                  trace_id = None;
                  started_at = Some (Int64.div started_at_ms 1000L);
                  model_context_window = None;
                  collaboration_mode_kind = Proto_cfg.Mode_default;
                  turn_attribution = None;
                };
            initial_response_items =
              List.map (fun item -> (item, None)) user_items;
            turn_context =
              Some
                {
                  Proto.turn_id = Some turn_id;
                  root_turn_id = Some turn_id;
                  direct_only_tool_namespaces = None;
                  disabled_plugin_ids = None;
                  cwd;
                  approval_policy;
                  approvals_reviewer = None;
                  permission_profile = None;
                  legacy_sandbox_policy = None;
                  active_permission_profile = None;
                  model;
                  comp_hash = None;
                  collaboration_mode = None;
                  multi_agent_version = None;
                  realtime_active = None;
                  cyber_access_program = None;
                  effort = None;
                  summary = None;
                };
          }
      with
      | Error e -> Error e
      | Ok () ->
          Ok
            {
              tr_session = session;
              tr_turn_id = turn_id;
              tr_model = model;
              tr_started_at_ms = started_at_ms;
              tr_persisted = Hashtbl.create 32;
              tr_finished = false;
            })

(* Persist one completed output item now.  A conversion
   failure is reported for this item only and does not
   poison the rest of the turn (the old all-or-nothing
   conversion dropped the whole turn silently). *)
let record_turn_item tr item_json =
  let key = Codex_provider.Codex_json.to_string item_json in
  if Hashtbl.mem tr.tr_persisted key then Ok ()
  else (
    Hashtbl.replace tr.tr_persisted key ();
    match response_item_of_provider_json item_json with
    | Error e -> Error e
    | Ok item ->
        Entry.record_turn_items tr.tr_session.recorder
          ~turn_id:tr.tr_turn_id [ item ])

let finish_turn tr ~output_items ~agent_text ~usage ~response_id
    ~completed_at_ms ?error_message () =
  if tr.tr_finished then Ok ()
  else (
    tr.tr_finished <- true;
    let session = tr.tr_session in
    (* remainder items, one by one: a single bad item must
       not drop usage/task_complete or its neighbours *)
    let first_error = ref None in
    List.iter
      (fun item ->
        match record_turn_item tr item with
        | Ok () -> ()
        | Error e ->
            if !first_error = None then first_error := Some e)
      output_items;
    let usage_record =
      match (usage, response_id) with
      | Some usage, Some response_id ->
          Some
            {
              Proto.thread_id = session.thread_id;
              turn_id = tr.tr_turn_id;
              session_id = session.thread_id;
              root_turn_id = tr.tr_turn_id;
              response_id;
              model = Some tr.tr_model;
              usage;
              turn_token_usage = usage;
              thread_token_usage = usage;
            }
      | _ -> None
    in
    let token_count =
      match usage with
      | Some usage ->
          Some
            ( Some
                {
                  Proto.total_token_usage = usage;
                  last_token_usage = usage;
                  last_usage_includes_reasoning = None;
                  model_context_window = None;
                },
              None )
      | None -> None
    in
    match
      Entry.record_turn session.recorder
        {
          Entry.turn_record_inputs_empty with
          Entry.token_usage_record = usage_record;
          token_count;
          turn_complete =
            Some
              {
                Proto.root_turn_id = Some tr.tr_turn_id;
                turn_id = tr.tr_turn_id;
                client_turn_id = None;
                last_agent_message =
                  (if agent_text = "" then None else Some agent_text);
                error =
                  Option.map
                    (fun message ->
                      {
                        Proto.message;
                        codex_error_info = None;
                        misalignment = None;
                      })
                    error_message;
                started_at =
                  Some (Int64.div tr.tr_started_at_ms 1000L);
                completed_at = Some (Int64.div completed_at_ms 1000L);
                duration_ms =
                  Some (Int64.sub completed_at_ms tr.tr_started_at_ms);
                time_to_first_token_ms = None;
              };
        }
    with
    | Error e -> Error e
    | Ok () -> (
        match !first_error with
        | Some e -> Error e
        | None -> Ok ()))

(* Whole-turn wrapper kept for callers that already have
   the completed turn; same on-disk sequence as the
   incremental path. *)
let record_turn session (turn : turn_record) =
  match
    begin_turn session ~turn_id:turn.turn_id ~prompt:turn.prompt
      ~cwd:turn.cwd ~model:turn.model
      ~approval_policy:turn.approval_policy
      ~user_items:turn.user_items
      ~started_at_ms:turn.started_at_ms
  with
  | Error e -> Error e
  | Ok tr ->
      finish_turn tr ~output_items:turn.output_items
        ~agent_text:turn.agent_text ~usage:turn.usage
        ~response_id:turn.response_id
        ~completed_at_ms:turn.completed_at_ms ()

(* Find a rollout file by thread id (filename contains it) or the
   most recent one, scanning sessions/YYYY/MM/DD. *)
let list_rollout_files_in root =
  let rec walk dir depth acc =
    if depth > 4 || not (Sys.file_exists dir) then acc
    else
      Array.fold_left
        (fun acc name ->
          let path = Filename.concat dir name in
          if Sys.is_directory path then walk path (depth + 1) acc
          else if
            Filename.check_suffix name ".jsonl"
            && String.length name > 8
            && String.sub name 0 8 = "rollout-"
          then path :: acc
          else acc)
        acc (Sys.readdir dir)
  in
  walk root 0 [] |> List.sort String.compare

let list_rollout_files codex_home =
  list_rollout_files_in (Rollout.sessions_dir codex_home)

let archived_sessions_dir codex_home =
  Filename.concat codex_home "archived_sessions"

let list_archived_rollout_files codex_home =
  list_rollout_files_in (archived_sessions_dir codex_home)

let filename_contains_id path thread_id =
  let name = Filename.basename path in
  let rec contains i =
    i + String.length thread_id <= String.length name
    && (String.sub name i (String.length thread_id) = thread_id
       || contains (i + 1))
  in
  thread_id <> "" && contains 0

let find_rollout_in files ~thread_id =
  List.find_opt (fun path -> filename_contains_id path thread_id) files

let find_rollout ~codex_home ~thread_id =
  find_rollout_in (list_rollout_files codex_home) ~thread_id

let find_archived_rollout ~codex_home ~thread_id =
  find_rollout_in (list_archived_rollout_files codex_home) ~thread_id

(* Most recent rollout with actual conversation content.
   Startup creates a session_meta-only file before the
   first turn; picking that for --last resumed an empty
   session and made real history look lost. *)
let rollout_has_content path =
  try
    let ic = open_in_bin path in
    let rec go () =
      match input_line ic with
      | line ->
          if
            String.length line > 0
            && (let contains needle =
                  let n = String.length line
                  and m = String.length needle in
                  let rec find i =
                    i + m <= n
                    && (String.sub line i m = needle || find (i + 1))
                  in
                  find 0
                in
                contains "\"role\":\"user\""
                || contains "\"role\": \"user\""
                || contains "\"user_message\"")
          then true
          else go ()
      | exception End_of_file -> false
    in
    let result = go () in
    close_in ic;
    result
  with _ -> false

let latest_rollout ~codex_home =
  match
    List.filter rollout_has_content (list_rollout_files codex_home)
  with
  | [] -> None
  | files -> Some (List.nth files (List.length files - 1))

(* Session name lookup via session_index.jsonl (thread_name
   appends); the latest name for a thread wins upstream. *)
let thread_id_of_name ~codex_home name =
  let path = Filename.concat codex_home "session_index.jsonl" in
  if not (Sys.file_exists path) then None
  else
    let ic = open_in_bin path in
    let found = ref None in
    (try
       while true do
         let line = input_line ic in
         match PJ.of_string_result line with
         | Ok j ->
             if PJ.opt_string j "thread_name" = Some name then
               (match PJ.opt_string j "id" with
               | Some id -> found := Some id
               | None -> ())
         | Error _ -> ()
       done
     with End_of_file -> ());
    close_in ic;
    !found

(* Resolve a session target (UUID or exact name) to a rollout
   path in the active or archived tree. *)
let resolve_session ~codex_home ~archived target =
  let files =
    if archived then list_archived_rollout_files codex_home
    else list_rollout_files codex_home
  in
  match find_rollout_in files ~thread_id:target with
  | Some path -> Some path
  | None -> (
      match thread_id_of_name ~codex_home target with
      | Some id -> find_rollout_in files ~thread_id:id
      | None -> None)

type resumed = {
  session : session;
  input : Codex_provider.Codex_json.t list;
  item_count : int;
}

let resume ~codex_home ~path =
  match Rollout.resume_rollout path with
  | Error e -> Error e
  | Ok (initial, _errs) -> (
      let items = Rollout.initial_history_items initial in
      let thread_id =
        match initial with
        | Rollout.Initial_resumed r -> r.conversation_id
        | _ -> ""
      in
      let input =
        Rollout.replay_response_items items
        |> List.filter_map provider_json_of_response_item
      in
      match Entry.recorder_resume ~path ~ephemeral:false with
      | Error e -> Error e
      | Ok recorder ->
          Ok
            {
              session =
                {
                  thread_id;
                  path;
                  codex_home;
                  ephemeral = false;
                  recorder;
                  turn_count = 0;
                };
              input;
              item_count = List.length items;
            })

(* thread/list readStates for the app-server surface: the
   protocol entry shapes {threadId: {firstUnreadTurn,
   revision}} from the state database.  Returns the JSON
   text (appserver JSON is a sibling copy). *)
let thread_read_states_json ~codex_home thread_ids =
  match Entry.thread_read_states_entry ~codex_home thread_ids with
  | Ok j -> Ok (PJ.to_string j)
  | Error e -> Error e
