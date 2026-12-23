(* Vertical-slice step 4: rollout persistence in the loop.
   A turn writes session_meta + response_item + event_msg lines
   to $CODEX_HOME/sessions/YYYY/MM/DD/rollout-*.jsonl (canonical
   history, CONTRACT.md section 5), appends session_index.jsonl
   and history.jsonl, and `exec resume` reads it back and replays
   response items as model input.  Old CODEX_HOME / old sessions:
   resume tolerates unknown rollout item types (preserved raw by
   the protocol decoder) and legacy lines without ordinal.
   Still STUB: SQLite projections (OCCX-009, explicit stub in
   Codex_rollout), turn_context/world_state lines, compaction. *)

module Rollout = Codex_protocol.Codex_rollout
module Proto = Codex_protocol.Codex_protocol_types
module Models = Codex_protocol.Codex_models
module PJ = Codex_protocol.Codex_json
module Ids = Codex_protocol.Codex_ids

type session = {
  thread_id : string;
  path : string;
  codex_home : string;
  ephemeral : bool;
}

let append session item =
  if session.ephemeral then Ok ()
  else Rollout.append_rollout_item_to_path session.path item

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

let create ~codex_home ~thread_id ~cwd ~model_provider ~ephemeral =
  let path =
    Rollout.rollout_path_for codex_home (Unix.gettimeofday ()) thread_id
  in
  let session = { thread_id; path; codex_home; ephemeral } in
  if ephemeral then Ok session
  else
    let meta =
      {
        (Proto.session_meta_default ()) with
        Proto.id = thread_id;
        session_id = thread_id;
        timestamp = Rollout.now_timestamp ();
        cwd;
        originator = "codex_cli_rs";
        cli_version = Codex_version.occx_version;
        source = Proto.Source_exec;
        model_provider = Some model_provider;
      }
    in
    Rollout.mkdir_p (Filename.dirname path);
    Rollout.append_rollout_item ~path ~ordinal:None
      (Rollout.Item_session_meta { Proto.meta; git = None });
    Ok session

let record_user_prompt session prompt =
  if not session.ephemeral then
    Rollout.append_history_entry session.codex_home session.thread_id
      prompt;
  append session
    (Rollout.Item_event_msg
       {
         event =
           Proto.User_message_event
             {
               client_id = None;
               message = prompt;
               images = None;
               local_images = [];
               text_elements = [];
               extra = [];
             };
         rejected_audio_file_ids = [];
       })

let record_response_items session items =
  List.fold_left
    (fun acc j ->
      match acc with
      | Error _ -> acc
      | Ok () -> (
          match response_item_of_provider_json j with
          | Error e -> Error e
          | Ok item ->
              append session
                (Rollout.Item_response_item { item; metadata = None })))
    (Ok ()) items

let record_agent_message session text =
  append session
    (Rollout.Item_event_msg
       {
         event =
           Proto.Agent_message_event
             {
               message = text;
               phase = Some Models.Phase_final_answer;
               memory_citation = None;
               extra = [];
             };
         rejected_audio_file_ids = [];
       })

let record_thread_name session name =
  if not session.ephemeral then
    Rollout.append_thread_name session.codex_home session.thread_id name

(* Find a rollout file by thread id (filename contains it) or the
   most recent one, scanning sessions/YYYY/MM/DD. *)
let list_rollout_files codex_home =
  let root = Rollout.sessions_dir codex_home in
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

let find_rollout ~codex_home ~thread_id =
  list_rollout_files codex_home
  |> List.find_opt (fun path ->
         let name = Filename.basename path in
         let rec contains i =
           i + String.length thread_id <= String.length name
           && (String.sub name i (String.length thread_id) = thread_id
              || contains (i + 1))
         in
         contains 0)

let latest_rollout ~codex_home =
  match list_rollout_files codex_home with
  | [] -> None
  | files -> Some (List.nth files (List.length files - 1))

type resumed = {
  session : session;
  input : Codex_provider.Codex_json.t list;
  item_count : int;
}

let resume ~codex_home ~path =
  match Rollout.resume_rollout path with
  | Error e -> Error e
  | Ok (initial, _errs) ->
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
      Ok
        {
          session =
            { thread_id; path; codex_home; ephemeral = false };
          input;
          item_count = List.length items;
        }
