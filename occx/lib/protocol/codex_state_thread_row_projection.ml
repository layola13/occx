(* Completeness deepening round 12 (2026-12-24), protocol line:
   state/src/model/thread_metadata.rs ThreadRow -> ThreadMetadata
   (TryFrom) plus prefer_existing_git_info, transcribed 1:1 as a
   typed record. Datetimes are epoch millis (the layer's modelled
   delta, as in Codex_pubfn_residual_state_store); the legacy
   seconds-vs-millis disambiguation and range errors are upstream's.
   ococ overlap registered only: ococ has no codex state thread
   row; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Cfg = Codex_config_types
module Ids = Codex_ids

type thread_section_appearance = {
  icon : string option;
  color : string option;
}

type thread_section = {
  section_id : string;
  section_name : string;
  appearance : thread_section_appearance option;
}

(* ThreadSection::from_row: appearance is camelCase JSON. *)
let thread_section_from_row (id, name, appearance) =
  match appearance with
  | None -> Ok { section_id = id; section_name = name; appearance = None }
  | Some text -> (
      match J.of_string_result text with
      | Ok j ->
          Ok
            {
              section_id = id;
              section_name = name;
              appearance =
                Some
                  {
                    icon = J.opt_string j "icon";
                    color = J.opt_string j "color";
                  };
            }
      | Error e -> Error e)

(* model/thread_metadata.rs ThreadRow (SQLite row shape). *)
type thread_row = {
  row_attached_thread_parent_id : string option;
  row_originator : string option;
  row_creator_user_id : string option;
  row_creator_account_id : string option;
  row_id : string;
  row_rollout_path : string;
  row_created_at : int64;
  row_updated_at : int64;
  row_recency_at : int64;
  row_source : string;
  row_history_mode : string;
  row_thread_source : string option;
  row_agent_nickname : string option;
  row_agent_role : string option;
  row_agent_path : string option;
  row_model_provider : string;
  row_model : string option;
  row_reasoning_effort : string option;
  row_cwd : string;
  row_cli_version : string;
  row_title : string;
  row_name : string option;
  row_preview : string;
  row_sandbox_policy : string;
  row_approval_mode : string;
  row_tokens_used : int64;
  row_first_user_message : string;
  row_archived_at : int64 option;
  row_section : string option;
  row_section_name : string option;
  row_section_appearance : string option;
  row_section_position : int64 option;
  row_section_entered_at_ms : int64 option;
  row_project_id : string option;
  row_daybreak_enabled : bool option;
  row_git_sha : string option;
  row_git_branch : string option;
  row_git_origin_url : string option;
}

(* model/thread_metadata.rs ThreadMetadata. *)
type thread_metadata = {
  attached_thread_parent_id : Ids.Thread_id.t option;
  originator : string option;
  creator_user_id : string option;
  creator_account_id : string option;
  id : Ids.Thread_id.t;
  rollout_path : string;
  created_at_ms : int64;
  updated_at_ms : int64;
  recency_at_ms : int64;
  source : string;
  history_mode : Proto.thread_history_mode;
  thread_source : Proto.thread_source option;
  agent_nickname : string option;
  agent_role : string option;
  agent_path : string option;
  model_provider : string;
  model : string option;
  reasoning_effort : Cfg.reasoning_effort option;
  cwd : string;
  cli_version : string;
  title : string;
  name : string option;
  preview : string option;
  sandbox_policy : string;
  approval_mode : string;
  tokens_used : int64;
  first_user_message : string option;
  archived_at_ms : int64 option;
  section : thread_section option;
  section_position : int64 option;
  section_entered_at_ms : int64 option;
  project_id : string option;
  daybreak_enabled : bool option;
  git_sha : string option;
  git_branch : string option;
  git_origin_url : string option;
}

let saturating_mul_1000 value =
  if value > Int64.div Int64.max_int 1000L then Int64.max_int
  else if value < Int64.div Int64.min_int 1000L then Int64.min_int
  else Int64.mul value 1000L

(* epoch_millis_to_datetime: values older than 2020 as millis are
   legacy second-precision rows. DateTime range in millis:
   -62167219200000 .. 253402300799999. *)
let epoch_millis_to_datetime_ms value =
  let min_epoch_millis = 1_577_836_800_000L in
  let millis =
    if value < min_epoch_millis then saturating_mul_1000 value else value
  in
  if millis < -62_167_219_200_000L || millis > 253_402_300_799_999L then
    Error (Printf.sprintf "invalid unix timestamp millis: %Ld" value)
  else Ok millis

let epoch_seconds_to_datetime_ms value =
  if value < -62_167_219_200L || value > 253_402_300_799L then
    Error (Printf.sprintf "invalid unix timestamp seconds: %Ld" value)
  else Ok (Int64.mul value 1000L)

let ( let* ) = Result.bind

let opt_transpose f = function
  | None -> Ok None
  | Some value -> Result.map Option.some (f value)

(* TryFrom<ThreadRow> for ThreadMetadata. *)
let thread_metadata_of_row row =
  let thread_source =
    Option.map Proto.thread_source_of_string row.row_thread_source
  in
  let* history_mode =
    Proto.thread_history_mode_of_string row.row_history_mode
  in
  let* section =
    match (row.row_section, row.row_section_name) with
    | Some id, Some name ->
        Result.map Option.some
          (thread_section_from_row (id, name, row.row_section_appearance))
    | None, None -> Ok None
    | Some id, None ->
        Error
          (Printf.sprintf "thread references an unknown section: %s" id)
    | None, Some name ->
        Error
          (Printf.sprintf
             "thread has a section name without a section id: %s" name)
  in
  let* id = Ids.Thread_id.from_string row.row_id in
  let* attached_thread_parent_id =
    opt_transpose Ids.Thread_id.from_string
      row.row_attached_thread_parent_id
  in
  let* created_at_ms = epoch_millis_to_datetime_ms row.row_created_at in
  let* updated_at_ms = epoch_millis_to_datetime_ms row.row_updated_at in
  let* recency_at_ms = epoch_millis_to_datetime_ms row.row_recency_at in
  let* archived_at_ms =
    opt_transpose epoch_seconds_to_datetime_ms row.row_archived_at
  in
  let* section_entered_at_ms =
    opt_transpose epoch_millis_to_datetime_ms
      row.row_section_entered_at_ms
  in
  Ok
    {
      attached_thread_parent_id;
      originator = row.row_originator;
      creator_user_id = row.row_creator_user_id;
      creator_account_id = row.row_creator_account_id;
      id;
      rollout_path = row.row_rollout_path;
      created_at_ms;
      updated_at_ms;
      recency_at_ms;
      source = row.row_source;
      history_mode;
      thread_source;
      agent_nickname = row.row_agent_nickname;
      agent_role = row.row_agent_role;
      agent_path = row.row_agent_path;
      model_provider = row.row_model_provider;
      model = row.row_model;
      (* reasoning_effort.and_then(|v| v.parse().ok()): an empty
         stored value degrades to None, custom values pass through. *)
      reasoning_effort =
        Option.bind row.row_reasoning_effort (fun value ->
            match Cfg.reasoning_effort_of_string value with
            | Ok effort -> Some effort
            | Error _ -> None);
      cwd = row.row_cwd;
      cli_version = row.row_cli_version;
      title = row.row_title;
      name = row.row_name;
      preview =
        (if row.row_preview = "" then None else Some row.row_preview);
      sandbox_policy = row.row_sandbox_policy;
      approval_mode = row.row_approval_mode;
      tokens_used = row.row_tokens_used;
      first_user_message =
        (if row.row_first_user_message = "" then None
         else Some row.row_first_user_message);
      archived_at_ms;
      section;
      section_position = row.row_section_position;
      section_entered_at_ms;
      project_id = row.row_project_id;
      daybreak_enabled = row.row_daybreak_enabled;
      git_sha = row.row_git_sha;
      git_branch = row.row_git_branch;
      git_origin_url =
        Option.bind row.row_git_origin_url (fun origin_url ->
            match Proto.sanitize_git_url origin_url with
            | Ok url -> Some url
            | Error _ -> None);
    }

(* ThreadMetadata::prefer_existing_git_info. *)
let prefer_existing_git_info metadata existing =
  if
    metadata.history_mode = Proto.History_paginated
    && existing.history_mode = Proto.History_paginated
  then
    (* Once the SQLite row says paginated, metadata updates are
       SQLite-only, so a NULL is an explicit clear: copy the whole
       tuple or the stale rollout value would be written back. *)
    {
      metadata with
      git_sha = existing.git_sha;
      git_branch = existing.git_branch;
      git_origin_url = existing.git_origin_url;
    }
  else
    {
      metadata with
      git_sha =
        (match existing.git_sha with
         | Some _ as value -> value
         | None -> metadata.git_sha);
      git_branch =
        (match existing.git_branch with
         | Some _ as value -> value
         | None -> metadata.git_branch);
      git_origin_url =
        (match existing.git_origin_url with
         | Some _ as value -> value
         | None -> metadata.git_origin_url);
    }
