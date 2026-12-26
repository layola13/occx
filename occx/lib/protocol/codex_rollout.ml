(* Rollout JSONL persistence (OCCX-008).
   Upstream: codex-rs/history/src/lib.rs (RolloutItem, RolloutLine,
   CompactedItem, InitialHistory/ResumedHistory),
   codex-rs/history/src/rollout_payload.rs (wire tag="type" snake_case,
   payload envelope), codex-rs/rollout/src/lib.rs (decode_rollout_line,
   SESSIONS_SUBDIR), rollout/src/recorder.rs (JsonlWriter timestamp
   format, append_rollout_item_to_path, newline termination),
   rollout/src/rollout_file_name.rs, rollout/src/ordinal.rs,
   rollout/src/session_index.rs, codex-rs/message-history/src/lib.rs
   (history.jsonl).
   Images envelope (rollout/src/images.rs): lines may carry an "images"
   field; preserved raw here, externalize/hydrate in Codex_state_db
   (BLAKE3 digest + rollout_images DB). Round 2: zstd in
   Codex_rollout_filesystem, SQLite projection in Codex_state_db. Depth:
   legacy ghost_snapshot strip + load_stored_items tolerance. *)

module J = Codex_json
module Ids = Codex_ids
module Models = Codex_models
module Proto = Codex_protocol_types
module P = Codex_event_payloads

let sessions_subdir = "sessions"
let archived_sessions_subdir = "archived_sessions"
let session_index_file = "session_index.jsonl"
let session_index_lock_file = "session_index.jsonl.lock"
let history_filename = "history.jsonl"

(* ---------- timestamps ---------- *)
(* recorder.rs: "[year]-[month]-[day]T[hour]:[minute]:[second].[subsecond digits:3]Z" *)
let format_timestamp_ms epoch =
  let tm = Unix.gmtime epoch in
  let ms = int_of_float ((epoch -. floor epoch) *. 1000.0) in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02d.%03dZ" (tm.Unix.tm_year + 1900)
    (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min tm.Unix.tm_sec ms

let now_timestamp () = format_timestamp_ms (Unix.gettimeofday ())

(* RFC3339 seconds, for session_index updated_at (upstream Rfc3339) *)
let format_rfc3339 epoch =
  let tm = Unix.gmtime epoch in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" (tm.Unix.tm_year + 1900)
    (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min tm.Unix.tm_sec

(* ---------- CompactedItem (history/src/lib.rs + rollout_payload wire) ---------- *)
type compacted_item = {
  message : string;
  replacement_history : Models.response_item list option;
  replacement_history_metadata : J.t list option;
  guardian_history : J.t option;
  retained_context : J.t option;
  mcp_resource_origins : J.t option;
  window_number : int64 option;
  first_window_id : P.context_window_id option;
  previous_window_id : P.context_window_id option;
  window_id : P.context_window_id option;
  compaction_response_id : string option;
  latest_token_usage_record : Proto.token_usage_record option;
  resume_metadata : J.t option;
}

let compacted_item_to_json c =
  J.obj
    [
      ("message", J.some (J.String c.message));
      ( "replacement_history",
        J.opt
          (fun xs -> J.Array (List.map Models.response_item_to_json xs))
          c.replacement_history );
      ( "replacement_history_metadata",
        J.opt (fun xs -> J.Array xs) c.replacement_history_metadata );
      ("guardian_history", J.opt (fun v -> v) c.guardian_history);
      ("retained_context", J.opt (fun v -> v) c.retained_context);
      ("mcp_resource_origins", J.opt (fun v -> v) c.mcp_resource_origins);
      ("window_number", J.opt (fun i -> J.int64 i) c.window_number);
      ("first_window_id", J.opt P.context_window_id_to_json c.first_window_id);
      ( "previous_window_id",
        J.opt P.context_window_id_to_json c.previous_window_id );
      ("window_id", J.opt P.context_window_id_to_json c.window_id);
      ( "compaction_response_id",
        J.some (Proto.opt_or_null (fun s -> J.String s) c.compaction_response_id) );
      ( "latest_token_usage_record",
        J.some
          (Proto.opt_or_null Proto.token_usage_record_to_json c.latest_token_usage_record) );
      ("resume_metadata", J.opt (fun v -> v) c.resume_metadata);
    ]

(* Round 62 strict validators for the rollout envelope:
   required fields are serde-strict on the main path,
   upstream serde(default) Option fields stay absent-or-null,
   and malformed payloads are Errors instead of fabricated /
   cleared / dropped values. *)
let ( let* ) = Result.bind

let no_duplicate_fields_r ctx j keys =
  match j with
  | J.Object fields ->
      let rec go = function
        | [] -> Ok ()
        | key :: rest ->
            if List.length (List.filter (fun (k, _) -> k = key) fields) > 1
            then Error (Printf.sprintf "%s: duplicate field `%s`" ctx key)
            else go rest
      in
      go keys
  | _ -> Error (Printf.sprintf "%s: expected object" ctx)

let req_string_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.String s) -> Ok s
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let default_opt_string_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let default_opt_object_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Object _ as v) -> Ok (Some v)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected object" ctx key)

let u64_of_json_r ctx = function
  | J.Number text
    when text <> ""
         && String.for_all (fun c -> c >= '0' && c <= '9') text -> (
      if String.length text > 20 || (String.length text = 20 && text > "18446744073709551615")
      then Error (Printf.sprintf "%s: expected u64" ctx)
      else
        Ok
          (String.fold_left
             (fun acc c ->
               Int64.add (Int64.mul acc 10L)
                 (Int64.of_int (Char.code c - Char.code '0')))
             0L text))
  | _ -> Error (Printf.sprintf "%s: expected u64" ctx)


(* Round 74 strict validators for the retained-context evidence
   wire (retained_context.rs RetainedContext checkpoint +
   RetainedContextEvent, retained_source.rs, sender_user_messages.rs,
   heartbeat.rs UserInputOrigin, GuardianRetentionPolicy): the
   compacted checkpoint's retained_context was only checked to be
   an object and the verified / delivered event arms only had
   acceptance_order validated, so forged host evidence was
   honoured on the main rollout path. Validate-only: the raw
   payload is preserved verbatim for replay. Unknown fields stay
   ignored (no deny_unknown_fields upstream); duplicate known
   fields are serde errors; Option fields absent-or-null are
   None; legacy defaults (user_messages_incomplete true, other
   families empty/false/0, origin user, phase none) stay. *)
let req_bool_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let default_bool_field_r ctx j key default =
  match J.find key j with
  | None -> Ok default
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let req_array_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Array xs) -> Ok xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_array_field_r ctx j key =
  match J.find key j with
  | None -> Ok []
  | Some (J.Array xs) -> Ok xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let each_r validate xs =
  let rec go = function
    | [] -> Ok ()
    | x :: rest -> (
        match validate x with Ok () -> go rest | Error e -> Error e)
  in
  go xs

let retained_question_r j =
  let ctx = "verified_question_answer" in
  let* () = no_duplicate_fields_r ctx j [ "question"; "answer" ] in
  let* _ = req_string_field_r ctx j "question" in
  let* _ = req_string_field_r ctx j "answer" in
  Ok ()

let retained_answer_r j =
  let ctx = "verified_answer" in
  let* () =
    no_duplicate_fields_r ctx j [ "turn_id"; "call_id"; "questions" ]
  in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = req_string_field_r ctx j "call_id" in
  let* questions = req_array_field_r ctx j "questions" in
  each_r retained_question_r questions

let retained_message_r j =
  let ctx = "retained_user_message" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "turn_id"; "message_id"; "text"; "complete"; "origin"; "phase" ]
  in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = default_opt_string_field_r ctx j "message_id" in
  let* _ = req_string_field_r ctx j "text" in
  let* _ = req_bool_field_r ctx j "complete" in
  let* () =
    match J.find "origin" j with
    | None | Some (J.String ("user" | "heartbeat")) -> Ok ()
    | Some (J.String other) ->
        Error
          (Printf.sprintf
             "retained_user_message.origin: unknown variant `%s`, expected               `user` or `heartbeat`"
             other)
    | Some _ -> Error "retained_user_message.origin: expected string"
  in
  match J.find "phase" j with
  | None | Some J.Null -> Ok ()
  | Some (J.String phase) -> (
      match Models.message_phase_of_string phase with
      | Some _ -> Ok ()
      | None ->
          Error
            (Printf.sprintf
               "retained_user_message.phase: unknown variant `%s`" phase))
  | Some _ -> Error "retained_user_message.phase: expected string"

let retained_ordered_r validate j =
  let ctx = "retained_context.ordered" in
  let* () =
    no_duplicate_fields_r ctx j [ "revision"; "inherited"; "order" ]
  in
  let* () =
    match J.find "revision" j with
    | None | Some J.Null -> Ok ()
    | Some v -> (
        match P.response_item_id_of_json v with
        | Some _ -> Ok ()
        | None -> Error "retained_context.ordered.revision: expected ResponseItemId")
  in
  let* _ = default_bool_field_r ctx j "inherited" false in
  let* () =
    match J.find "order" j with
    | None -> Ok ()
    | Some v ->
        let* _ = u64_of_json_r "retained_context.ordered.order" v in
        Ok ()
  in
  validate j

let retained_audio_r j =
  let ctx = "accepted_file_audio" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "turn_id"; "model"; "provider"; "file_ids" ]
  in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = req_string_field_r ctx j "model" in
  let* _ = req_string_field_r ctx j "provider" in
  let* file_ids = req_array_field_r ctx j "file_ids" in
  if List.for_all (function J.String _ -> true | _ -> false) file_ids then
    Ok ()
  else Error "accepted_file_audio.file_ids: expected string array"

let retained_retention_r j =
  let ctx = "message_retention" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "thread_id"; "assistant_record_bytes"; "user_record_bytes" ]
  in
  let* thread_id = req_string_field_r ctx j "thread_id" in
  let* () =
    match Ids.Thread_id.from_string thread_id with
    | Ok _ -> Ok ()
    | Error e -> Error (Printf.sprintf "message_retention.thread_id: %s" e)
  in
  let opt_usize key =
    match J.find key j with
    | None | Some J.Null -> Ok ()
    | Some v ->
        let* _ = u64_of_json_r (ctx ^ "." ^ key) v in
        Ok ()
  in
  let* () = opt_usize "assistant_record_bytes" in
  opt_usize "user_record_bytes"

let retained_sender_r j =
  let ctx = "sender_user_messages" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "receiver_turn_id"; "receiver_message_id"; "text" ]
  in
  let* _ = req_string_field_r ctx j "receiver_turn_id" in
  let* _ = req_string_field_r ctx j "receiver_message_id" in
  let* _ = req_string_field_r ctx j "text" in
  Ok ()

let retained_checkpoint_r j =
  let ctx = "retained_context" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "accepted_file_audio"; "verified_answers"; "incomplete";
        "user_messages"; "user_messages_incomplete"; "assistant_messages";
        "message_retention"; "assistant_messages_incomplete"; "next_order";
        "sender_deliveries";
      ]
  in
  let* () =
    match J.find "accepted_file_audio" j with
    | None | Some J.Null -> Ok ()
    | Some v -> retained_audio_r v
  in
  let* verified = req_array_field_r ctx j "verified_answers" in
  let* () = each_r (retained_ordered_r retained_answer_r) verified in
  let* _ = req_bool_field_r ctx j "incomplete" in
  let* user_messages = default_array_field_r ctx j "user_messages" in
  let* () = each_r (retained_ordered_r retained_message_r) user_messages in
  let* _ = default_bool_field_r ctx j "user_messages_incomplete" true in
  let* assistant_messages = default_array_field_r ctx j "assistant_messages" in
  let* () =
    each_r (retained_ordered_r retained_message_r) assistant_messages
  in
  let* () =
    match J.find "message_retention" j with
    | None | Some J.Null -> Ok ()
    | Some v -> retained_retention_r v
  in
  let* _ = default_bool_field_r ctx j "assistant_messages_incomplete" false in
  let* () =
    match J.find "next_order" j with
    | None -> Ok ()
    | Some v ->
        let* _ = u64_of_json_r "retained_context.next_order" v in
        Ok ()
  in
  let* sender_deliveries = default_array_field_r ctx j "sender_deliveries" in
  each_r (retained_ordered_r retained_sender_r) sender_deliveries

let retained_source_r j =
  let ctx = "retained_source" in
  let* () = no_duplicate_fields_r ctx j [ "id"; "revision"; "complete" ] in
  let* id =
    match J.find "id" j with
    | None -> Error "retained_source: missing field `id`"
    | Some (J.Object _ as v) -> Ok v
    | Some _ -> Error "retained_source.id: expected object"
  in
  let* () =
    no_duplicate_fields_r "retained_source.id" id
      [ "message_id"; "turn_id"; "role" ]
  in
  let* _ = req_string_field_r "retained_source.id" id "message_id" in
  let* _ = req_string_field_r "retained_source.id" id "turn_id" in
  let* () =
    match J.find "role" id with
    | Some (J.String ("user" | "assistant")) -> Ok ()
    | Some (J.String other) ->
        Error
          (Printf.sprintf
             "retained_source.id.role: unknown variant `%s`, expected `user`               or `assistant`"
             other)
    | None -> Error "retained_source.id: missing field `role`"
    | Some _ -> Error "retained_source.id.role: expected string"
  in
  let* () =
    match J.find "revision" j with
    | None -> Error "retained_source: missing field `revision`"
    | Some v -> (
        match P.response_item_id_of_json v with
        | Some _ -> Ok ()
        | None -> Error "retained_source.revision: expected ResponseItemId")
  in
  let* _ = req_bool_field_r ctx j "complete" in
  Ok ()

let compacted_item_of_json j =
  let ctx = "compacted" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "message"; "replacement_history"; "replacement_history_metadata";
        "guardian_history"; "retained_context"; "mcp_resource_origins";
        "window_number"; "first_window_id"; "previous_window_id"; "window_id";
        "compaction_response_id"; "latest_token_usage_record";
        "resume_metadata" ]
  in
  let* message = req_string_field_r ctx j "message" in
  let* replacement_history =
    match J.find "replacement_history" j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) -> (
        match Models.map_result Models.response_item_of_json xs with
        | Ok items -> Ok (Some items)
        | Error e -> Error e)
    | Some _ -> Error "compacted.replacement_history: expected array"
  in
  let* replacement_history_metadata =
    match J.find "replacement_history_metadata" j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) ->
        if List.for_all (function J.Object _ -> true | _ -> false) xs then
          Ok (Some xs)
        else Error "compacted.replacement_history_metadata: expected object array"
    | Some _ -> Error "compacted.replacement_history_metadata: expected array"
  in
  let* () =
    match (replacement_history, replacement_history_metadata) with
    | Some items, Some meta when List.length items <> List.length meta ->
        Error
          (Printf.sprintf
             "replacement_history_metadata has %d entries for %d history items"
             (List.length meta) (List.length items))
    | None, Some _ ->
        Error "replacement_history_metadata requires replacement_history"
    | _ -> Ok ()
  in
  let* guardian_history = default_opt_object_field_r ctx j "guardian_history" in
  let* retained_context =
    match J.find "retained_context" j with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as v) ->
        let* () = retained_checkpoint_r v in
        Ok (Some v)
    | Some _ -> Error "compacted.retained_context: expected object"
  in
  let* mcp_resource_origins =
    default_opt_object_field_r ctx j "mcp_resource_origins"
  in
  let* window_number =
    match J.find "window_number" j with
    | None | Some J.Null -> Ok None
    | Some v ->
        let* n = u64_of_json_r "compacted.window_number" v in
        Ok (Some n)
  in
  let window_id_field key =
    match J.find key j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.context_window_id_of_json v with
        | Some id -> Ok (Some id)
        | None -> Error (Printf.sprintf "compacted.%s: expected window id" key))
  in
  let* first_window_id = window_id_field "first_window_id" in
  let* previous_window_id = window_id_field "previous_window_id" in
  (* window_id is untagged upstream: a number is the legacy
     window number and fills window_number when absent. *)
  let* window_number, window_id =
    match J.find "window_id" j with
    | None | Some J.Null -> Ok (window_number, None)
    | Some (J.Number _ as v) ->
        let* legacy = u64_of_json_r "compacted.window_id" v in
        Ok
          ( (match window_number with Some _ -> window_number | None -> Some legacy),
            None )
    | Some v -> (
        match P.context_window_id_of_json v with
        | Some id -> Ok (window_number, Some id)
        | None -> Error "compacted.window_id: expected window id")
  in
  let* compaction_response_id =
    default_opt_string_field_r ctx j "compaction_response_id"
  in
  let* latest_token_usage_record =
    match J.find "latest_token_usage_record" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Proto.token_usage_record_of_json_result v with
        | Ok record -> Ok (Some record)
        | Error e -> Error e)
  in
  let* resume_metadata =
    match J.find "resume_metadata" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Proto.compaction_resume_metadata_validate_r v with
        | Ok () -> Ok (Some v)
        | Error e -> Error e)
  in
  Ok
    {
      message;
      replacement_history;
      replacement_history_metadata;
      guardian_history;
      retained_context;
      mcp_resource_origins;
      window_number;
      first_window_id;
      previous_window_id;
      window_id;
      compaction_response_id;
      latest_token_usage_record;
      resume_metadata;
    }

(* ---------- RolloutItem (history/src/lib.rs, 13 variants;
   wire: rollout_payload.rs RolloutItemWire tag="type" snake_case) ---------- *)
type rollout_item =
  | Item_session_meta of Proto.session_meta_line
  | Item_dynamic_tools_updated of {
      thread_id : Ids.Thread_id.t;
      tools : Proto.dynamic_tool_spec list;
    }
  | Item_response_item of {
      item : Models.response_item;
      metadata : J.t option; (* CodexHarnessMetadata raw *)
    }
  | Item_inter_agent_communication of Proto.inter_agent_communication
  | Item_inter_agent_communication_metadata of { trigger_turn : bool }
  | Item_compacted of compacted_item
  | Item_turn_context of Proto.turn_context_item
  | Item_token_usage_record of Proto.token_usage_record
  | Item_world_state of Proto.world_state_item
  | Item_security_risk_score of J.t (* raw; security_risk.rs *)
  | Item_retained_context of J.t (* raw; retained_context.rs *)
  | Item_event_msg of {
      event : Proto.event_msg;
      rejected_audio_file_ids : string list;
    }
  | Item_realtime_item of J.t (* raw; realtime.rs *)
  | Item_unknown of J.t (* forward-compat: preserve whole object *)

let rollout_item_type = function
  | Item_session_meta _ -> "session_meta"
  | Item_dynamic_tools_updated _ -> "dynamic_tools_updated"
  | Item_response_item _ -> "response_item"
  | Item_inter_agent_communication _ -> "inter_agent_communication"
  | Item_inter_agent_communication_metadata _ -> "inter_agent_communication_metadata"
  | Item_compacted _ -> "compacted"
  | Item_turn_context _ -> "turn_context"
  | Item_token_usage_record _ -> "token_usage_record"
  | Item_world_state _ -> "world_state"
  | Item_security_risk_score _ -> "security_risk_score"
  | Item_retained_context _ -> "retained_context"
  | Item_event_msg _ -> "event_msg"
  | Item_realtime_item _ -> "realtime_item"
  | Item_unknown j -> Option.value (J.opt_string j "type") ~default:"unknown"

let tagged tag payload_fields =
  J.obj (("type", J.some (J.String tag)) :: payload_fields)

let rollout_item_to_json = function
  | Item_session_meta line ->
      tagged "session_meta" [ ("payload", J.some (Proto.session_meta_line_to_json line)) ]
  | Item_dynamic_tools_updated { thread_id; tools } ->
      tagged "dynamic_tools_updated"
        [
          ( "payload",
            J.some
              (J.obj
                 [
                   ("thread_id", J.some (J.String thread_id));
                   ( "tools",
                     J.some
                       (J.Array (List.map Proto.dynamic_tool_spec_to_json tools)) );
                 ]) );
        ]
  | Item_response_item { item; metadata } ->
      tagged "response_item"
        [
          ("payload", J.some (Models.response_item_to_json item));
          ("metadata", J.opt (fun v -> v) metadata);
        ]
  | Item_inter_agent_communication c ->
      tagged "inter_agent_communication"
        [ ("payload", J.some (Proto.inter_agent_communication_to_json c)) ]
  | Item_inter_agent_communication_metadata { trigger_turn } ->
      tagged "inter_agent_communication_metadata"
        [
          ( "payload",
            J.some (J.obj [ ("trigger_turn", J.some (J.Bool trigger_turn)) ]) );
        ]
  | Item_compacted c ->
      tagged "compacted" [ ("payload", J.some (compacted_item_to_json c)) ]
  | Item_turn_context t ->
      tagged "turn_context" [ ("payload", J.some (Proto.turn_context_item_to_json t)) ]
  | Item_token_usage_record r ->
      tagged "token_usage_record"
        [ ("payload", J.some (Proto.token_usage_record_to_json r)) ]
  | Item_world_state w ->
      tagged "world_state" [ ("payload", J.some (Proto.world_state_item_to_json w)) ]
  | Item_security_risk_score payload ->
      tagged "security_risk_score" [ ("payload", J.some payload) ]
  | Item_retained_context payload ->
      tagged "retained_context" [ ("payload", J.some payload) ]
  | Item_event_msg { event; rejected_audio_file_ids } ->
      let payload = Proto.event_msg_to_json event in
      let payload =
        if rejected_audio_file_ids = [] then payload
        else
          (* upstream: inject into payload.error.rejected_audio_file_ids,
             only for failed TurnComplete *)
          match payload with
          | J.Object fields -> (
              match List.assoc_opt "error" fields with
              | Some (J.Object err_fields) ->
                  let err =
                    J.Object
                      (err_fields
                       @ [
                           ( "rejected_audio_file_ids",
                             J.Array
                               (List.map (fun s -> J.String s) rejected_audio_file_ids) );
                         ])
                  in
                  J.Object
                    (List.map
                       (fun (k, v) -> if k = "error" then (k, err) else (k, v))
                       fields)
              | _ -> payload)
          | other -> other
      in
      tagged "event_msg" [ ("payload", J.some payload) ]
  | Item_realtime_item payload -> tagged "realtime_item" [ ("payload", J.some payload) ]
  | Item_unknown raw -> raw

let known_rollout_tags =
  [
    "session_meta"; "dynamic_tools_updated"; "response_item";
    "inter_agent_communication"; "inter_agent_communication_metadata";
    "compacted"; "turn_context"; "token_usage_record"; "world_state";
    "security_risk_score"; "retained_context"; "event_msg"; "realtime_item";
  ]

(* SecurityRiskScore (security_risk.rs): scores is a required
   BTreeMap<String, f64>; call_id / sampled_at are serde
   defaults, sampled_at an RFC3339 timestamp. The payload
   stays raw in the envelope; only its shape is validated. *)
let security_risk_score_payload_r p =
  let ctx = "security_risk_score" in
  let* () =
    no_duplicate_fields_r ctx p [ "scores"; "call_id"; "action"; "sampled_at" ]
  in
  let* () =
    match J.find "scores" p with
    | None -> Error "security_risk_score: missing field `scores`"
    | Some (J.Object pairs) ->
        if
          List.for_all
            (fun (_, v) -> match v with J.Number _ -> true | _ -> false)
            pairs
        then Ok ()
        else Error "security_risk_score.scores: expected number map"
    | Some _ -> Error "security_risk_score.scores: expected object"
  in
  let* _ = default_opt_string_field_r ctx p "call_id" in
  let* sampled_at = default_opt_string_field_r ctx p "sampled_at" in
  match sampled_at with
  | None -> Ok ()
  | Some ts ->
      (* chrono DateTime<Utc> RFC 3339 (unit-test round 13):
         full calendar/clock validity and a mandatory
         timezone -- an impossible date (month 13, Feb 30,
         non-leap Feb 29), an out-of-range clock, a missing
         or malformed offset, or trailing junk never enters
         the rollout as a sampled_at. *)
      let n = String.length ts in
      let digit i = i < n && ts.[i] >= '0' && ts.[i] <= '9' in
      let num i len =
        let rec go k acc =
          if k = len then acc
          else go (k + 1) ((acc * 10) + (Char.code ts.[i + k] - 48))
        in
        go 0 0
      in
      let digits i len =
        let rec go k = k = len || (digit (i + k) && go (k + 1)) in
        go 0
      in
      let valid =
        n >= 20 && digits 0 4 && ts.[4] = '-' && digits 5 2 && ts.[7] = '-'
        && digits 8 2
        && (ts.[10] = 'T' || ts.[10] = 't')
        && digits 11 2 && ts.[13] = ':' && digits 14 2 && ts.[16] = ':'
        && digits 17 2
        &&
        let year = num 0 4 in
        let month = num 5 2 in
        let day = num 8 2 in
        let hour = num 11 2 in
        let minute = num 14 2 in
        let second = num 17 2 in
        let leap =
          year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
        in
        let days_in_month =
          match month with
          | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
          | 4 | 6 | 9 | 11 -> 30
          | 2 -> if leap then 29 else 28
          | _ -> 0
        in
        month >= 1 && month <= 12 && day >= 1 && day <= days_in_month
        && hour <= 23 && minute <= 59 && second <= 60
        &&
        let i =
          if 19 < n && ts.[19] = '.' then
            if digit 20 then
              let rec scan k = if digit k then scan (k + 1) else k in
              scan 20
            else -1
          else 19
        in
        i >= 0
        &&
        if i < n && (ts.[i] = 'Z' || ts.[i] = 'z') then i + 1 = n
        else if i < n && (ts.[i] = '+' || ts.[i] = '-') then
          digits (i + 1) 2 && i + 3 < n && ts.[i + 3] = ':'
          && digits (i + 4) 2
          && num (i + 1) 2 <= 23
          && num (i + 4) 2 <= 59
          &&
          let j = i + 6 in
          if j = n then true
          else
            j < n && ts.[j] = ':' && digits (j + 1) 2
            && num (j + 1) 2 <= 59 && j + 3 = n
        else false
      in
      if valid then Ok ()
      else
        Error
          (Printf.sprintf
             "invalid value: string \"%s\", expected RFC 3339 date-time" ts)

(* RetainedContextEvent (retained_context.rs): internally
   tagged; round 74 validates every arm in full on the main
   path (the verified / delivered arms previously only checked
   acceptance_order, so forged host evidence was honoured). *)
let retained_context_payload_r p =
  let ctx = "retained_context" in
  match J.find "type" p with
  | Some (J.String "accepted_file_audio") ->
      let* () = no_duplicate_fields_r ctx p [ "type"; "evidence" ] in
      let* evidence =
        match J.find "evidence" p with
        | None -> Error "retained_context: missing field `evidence`"
        | Some (J.Object _ as v) -> Ok v
        | Some _ -> Error "retained_context.evidence: expected object"
      in
      retained_audio_r evidence
  | Some (J.String "verified_answer") ->
      let* () =
        no_duplicate_fields_r ctx p [ "type"; "acceptance_order" ]
      in
      let* () = retained_answer_r p in
      (match J.find "acceptance_order" p with
       | None | Some J.Null -> Ok ()
       | Some v ->
           let* _ = u64_of_json_r "retained_context.acceptance_order" v in
           Ok ())
  | Some (J.String "delivered_assistant_message") ->
      let* () =
        no_duplicate_fields_r ctx p
          [ "type"; "acceptance_order"; "retained_source" ]
      in
      let* () = retained_message_r p in
      let* () =
        match J.find "acceptance_order" p with
        | None -> Error "retained_context: missing field `acceptance_order`"
        | Some v ->
            let* _ = u64_of_json_r "retained_context.acceptance_order" v in
            Ok ()
      in
      (match J.find "retained_source" p with
       | None | Some J.Null -> Ok ()
       | Some v -> retained_source_r v)
  | Some (J.String other) ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `accepted_file_audio`, \
            `verified_answer`, `delivered_assistant_message`"
           other)
  | Some _ -> Error "retained_context.type: expected string"
  | None -> Error "retained_context: missing field `type`"

let rollout_item_of_json j =
  match j with
  | J.Object _ -> (
      let* () =
        no_duplicate_fields_r "rollout_item" j [ "type"; "payload"; "metadata" ]
      in
      match J.find "type" j with
      | None -> Error "rollout item: missing type"
      | Some (J.String tag) when not (List.mem tag known_rollout_tags) ->
          (* forward-compat: preserve whole object *)
          Ok (Item_unknown j)
      | Some (J.String tag) -> (
          let* payload =
            match J.find "payload" j with
            | None ->
                Error (Printf.sprintf "rollout_item: missing field `payload`")
            | Some (J.Object _ as p) -> Ok p
            | Some _ -> Error "rollout_item.payload: expected object"
          in
          match tag with
          | "session_meta" -> (
              match Proto.session_meta_line_of_json payload with
              | Ok line -> Ok (Item_session_meta line)
              | Error e -> Error e)
          | "dynamic_tools_updated" ->
              let ctx = "dynamic_tools_updated" in
              let* () =
                no_duplicate_fields_r ctx payload [ "thread_id"; "tools" ]
              in
              let* thread_id = req_string_field_r ctx payload "thread_id" in
              let* tools =
                match J.find "tools" payload with
                | None -> Error "dynamic_tools_updated: missing field `tools`"
                | Some (J.Array xs) ->
                    Models.map_result Proto.dynamic_tool_spec_of_json_result xs
                | Some _ -> Error "dynamic_tools_updated.tools: expected array"
              in
              Ok (Item_dynamic_tools_updated { thread_id; tools })
          | "response_item" -> (
              let* metadata = default_opt_object_field_r "rollout_item" j "metadata" in
              match Models.response_item_of_json payload with
              | Ok item -> Ok (Item_response_item { item; metadata })
              | Error e -> Error e)
          | "inter_agent_communication" -> (
              match Proto.inter_agent_communication_of_json_result payload with
              | Ok c -> Ok (Item_inter_agent_communication c)
              | Error e -> Error e)
          | "inter_agent_communication_metadata" ->
              let ctx = "inter_agent_communication_metadata" in
              let* () = no_duplicate_fields_r ctx payload [ "trigger_turn" ] in
              (match J.find "trigger_turn" payload with
               | None ->
                   Error
                     "inter_agent_communication_metadata: missing field \
                      `trigger_turn`"
               | Some (J.Bool trigger_turn) ->
                   Ok (Item_inter_agent_communication_metadata { trigger_turn })
               | Some _ ->
                   Error
                     "inter_agent_communication_metadata.trigger_turn: \
                      expected bool")
          | "compacted" -> (
              match compacted_item_of_json payload with
              | Ok c -> Ok (Item_compacted c)
              | Error e -> Error e)
          | "turn_context" -> (
              match Proto.turn_context_item_of_json payload with
              | Ok t -> Ok (Item_turn_context t)
              | Error e -> Error e)
          | "token_usage_record" -> (
              match Proto.token_usage_record_of_json_result payload with
              | Ok r -> Ok (Item_token_usage_record r)
              | Error e -> Error e)
          | "world_state" -> (
              match Proto.world_state_item_of_json_result payload with
              | Ok w -> Ok (Item_world_state w)
              | Error e -> Error e)
          | "security_risk_score" ->
              let* () = security_risk_score_payload_r payload in
              Ok (Item_security_risk_score payload)
          | "retained_context" ->
              let* () = retained_context_payload_r payload in
              Ok (Item_retained_context payload)
          | "event_msg" -> (
              (* rejected_audio_file_ids is extracted (and typed)
                 only for a failed TurnComplete upstream; other
                 events forward the field into the error object. *)
              let is_turn_complete =
                match J.find "type" payload with
                | Some (J.String ("task_complete" | "turn_complete")) -> true
                | _ -> false
              in
              let* rejected, payload =
                if not is_turn_complete then Ok ([], payload)
                else
                  match payload with
                  | J.Object fields -> (
                      match List.assoc_opt "error" fields with
                      | Some (J.Object err_fields) -> (
                          match
                            List.assoc_opt "rejected_audio_file_ids" err_fields
                          with
                          | None -> Ok ([], payload)
                          | Some (J.Array xs) ->
                              if
                                List.for_all
                                  (function J.String _ -> true | _ -> false)
                                  xs
                              then
                                let ids = List.filter_map J.as_string xs in
                                let err =
                                  J.Object
                                    (List.filter
                                       (fun (k, _) ->
                                         k <> "rejected_audio_file_ids")
                                       err_fields)
                                in
                                Ok
                                  ( ids,
                                    J.Object
                                      (List.map
                                         (fun (k, v) ->
                                           if k = "error" then (k, err)
                                           else (k, v))
                                         fields) )
                              else
                                Error
                                  "event_msg.error.rejected_audio_file_ids: \
                                   expected string array"
                          | Some _ ->
                              Error
                                "event_msg.error.rejected_audio_file_ids: \
                                 expected array")
                      | _ -> Ok ([], payload))
                  | _ -> Ok ([], payload)
              in
              match Proto.event_msg_of_json payload with
              | Ok event ->
                  Ok (Item_event_msg { event; rejected_audio_file_ids = rejected })
              | Error e -> Error e)
          | "realtime_item" -> (
              match P.realtime_item_of_json payload with
              | Ok _ -> Ok (Item_realtime_item payload)
              | Error e -> Error e)
          | _ -> Error "unreachable rollout variant")
      | Some _ -> Error "rollout item: type expected string")
  | _ -> Error "rollout item must be a JSON object"

(* parse_rollout_item (rollout/src/lib.rs): item without line envelope *)
let parse_rollout_item json =
  match J.of_string_result json with
  | Ok v -> rollout_item_of_json v
  | Error e -> Error e

(* ---------- RolloutLine (history/src/lib.rs; decode in rollout lib) ---------- *)
type rollout_line = {
  timestamp : string;
  ordinal : int64 option;
  images : J.t option; (* envelope raw; hydrate via Codex_state_db *)
  item : rollout_item;
}

(* ordinal is u64 upstream, carried wrapping in int64
   (-1 = u64::MAX); parse/render unsigned so the overflow
   boundary round-trips instead of rejecting the line. *)
let ordinal_of_string text =
  let n = String.length text in
  let digits =
    n > 0
    && String.for_all (fun c -> c >= '0' && c <= '9') text
  in
  if not digits then None
  else if n > 20 || (n = 20 && text > "18446744073709551615") then None
  else
    Some
      (String.fold_left
         (fun acc c ->
           Int64.add (Int64.mul acc 10L)
             (Int64.of_int (Char.code c - Char.code '0')))
         0L text)

let ordinal_to_string ordinal =
  if ordinal >= 0L then Int64.to_string ordinal
  else
    let rec digits value acc =
      if value = 0L then acc
      else
        digits
          (Int64.unsigned_div value 10L)
          (Char.chr
             (Char.code '0' + Int64.to_int (Int64.unsigned_rem value 10L))
           :: acc)
    in
    String.of_seq (List.to_seq (digits ordinal []))

let ordinal_to_json ordinal = J.Number (ordinal_to_string ordinal)

let rollout_line_to_json line =
  match rollout_item_to_json line.item with
  | J.Object item_fields ->
      J.Object
        (( "timestamp", J.String line.timestamp )
         :: (match line.ordinal with
             | Some o -> [ ("ordinal", ordinal_to_json o) ]
             | None -> [])
         @ (match line.images with Some img -> [ ("images", img) ] | None -> [])
         @ item_fields)
  | other -> other

let rollout_line_to_string line = J.to_string (rollout_line_to_json line)

(* upstream decode_rollout_line error wording *)
let decode_rollout_line = function
  | J.Object fields -> (
      let duplicate key =
        List.length (List.filter (fun (k, _) -> k = key) fields) > 1
      in
      if duplicate "timestamp" || duplicate "ordinal" || duplicate "images"
      then Error "rollout line: duplicate field"
      else
      let get k = List.assoc_opt k fields in
      match get "timestamp" with
      | None -> Error "missing field `timestamp`"
      | Some (J.String timestamp) -> (
          (* ordinal: Option<u64> upstream; a present non-integer
             rejects the line (round 12 reverse model-context
             envelope pin), it does not degrade to None. *)
          let ordinal =
            match get "ordinal" with
            | None | Some J.Null -> Ok None
            | Some (J.Number text) -> (
                match ordinal_of_string text with
                | Some n -> Ok (Some n)
                | None -> Error "ordinal: expected u64")
            | Some _ -> Error "ordinal: expected u64"
          in
          match ordinal with
          | Error e -> Error e
          | Ok ordinal ->
              let images = get "images" in
              let item_fields =
                List.filter
                  (fun (k, _) ->
                    k <> "timestamp" && k <> "ordinal" && k <> "images")
                  fields
              in
              (match rollout_item_of_json (J.Object item_fields) with
               | Ok item -> Ok { timestamp; ordinal; images; item }
               | Error e -> Error e))
      | Some _ -> Error "timestamp: expected string")
  | _ -> Error "rollout line must be a JSON object"

let parse_rollout_line s =
  match J.of_string_result s with
  | Ok v -> decode_rollout_line v
  | Error e -> Error e

(* ---------- filename (rollout_file_name.rs) ---------- *)
type rollout_file_name = {
  timestamp : string; (* YYYY-MM-DDTHH-MM-SS *)
  thread_id : Ids.Thread_id.t;
  rollout_id : Ids.Thread_id.t;
}

let render_rollout_file_name f =
  if f.thread_id = f.rollout_id then
    Printf.sprintf "rollout-%s-%s.jsonl" f.timestamp f.thread_id
  else Printf.sprintf "rollout-%s-%s_%s.jsonl" f.timestamp f.thread_id f.rollout_id

let parse_rollout_file_name name =
  (* a compressed physical name parses to the same rollout file
     name as its plain representation *)
  let name =
    if Filename.check_suffix name ".zst" then
      String.sub name 0 (String.length name - 4)
    else name
  in
  let strip_prefix p s =
    let lp = String.length p in
    if String.length s >= lp && String.sub s 0 lp = p then
      Some (String.sub s lp (String.length s - lp))
    else None
  in
  let strip_suffix suf s =
    let ls = String.length suf in
    if String.length s >= ls && String.sub s (String.length s - ls) ls = suf then
      Some (String.sub s 0 (String.length s - ls))
    else None
  in
  match strip_prefix "rollout-" name with
  | None -> None
  | Some rest -> (
      match strip_suffix ".jsonl" rest with
      | None -> None
      | Some core ->
          if String.length core < 20 || core.[19] <> '-' then None
          else
            let timestamp = String.sub core 0 19 in
            let ids = String.sub core 20 (String.length core - 20) in
            let thread_id, rollout_id =
              match String.index_opt ids '_' with
              | Some i ->
                  ( String.sub ids 0 i,
                    String.sub ids (i + 1) (String.length ids - i - 1) )
              | None -> (ids, ids)
            in
            (match
               ( Ids.Thread_id.from_string thread_id,
                 Ids.Thread_id.from_string rollout_id )
             with
             | Ok thread_id, Ok rollout_id ->
                 Some { timestamp; thread_id; rollout_id }
             | _ -> None))

(* sessions/YYYY/MM/DD/rollout-... (recorder/list layout) *)
let sessions_dir codex_home = Filename.concat codex_home sessions_subdir

let rollout_path_for codex_home epoch thread_id =
  let tm = Unix.gmtime epoch in
  let dir =
    List.fold_left Filename.concat (sessions_dir codex_home)
      [
        Printf.sprintf "%04d" (tm.Unix.tm_year + 1900);
        Printf.sprintf "%02d" (tm.Unix.tm_mon + 1);
        Printf.sprintf "%02d" tm.Unix.tm_mday;
      ]
  in
  let timestamp =
    Printf.sprintf "%04d-%02d-%02dT%02d-%02d-%02d" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min tm.Unix.tm_sec
  in
  Filename.concat dir
    (render_rollout_file_name { timestamp; thread_id; rollout_id = thread_id })

(* ---------- ordinal state (ordinal.rs) ---------- *)
type ordinal_state = Legacy | Paginated of int64 option

let ordinal_state_for_new_rollout history_mode history_base =
  match history_mode with
  | Proto.History_legacy -> Legacy
  | Proto.History_paginated ->
      Paginated
        (Some
           (match history_base with
            | Some (h : Proto.history_position) -> h.end_ordinal_exclusive
            | None -> 0L))

let ordinal_current = function
  | Legacy -> Ok None
  | Paginated None -> Error "paginated rollout record ordinal overflow"
  | Paginated (Some o) -> Ok (Some o)

let ordinal_advance = function
  | Legacy -> Legacy
  | Paginated None -> Paginated None
  | Paginated (Some o) ->
      Paginated (if o = -1L then None else Some (Int64.succ o))

(* ---------- file IO ---------- *)
let mkdir_p dir =
  let rec go d =
    if d = "" || d = "." || Sys.file_exists d then ()
    else begin
      go (Filename.dirname d);
      try Unix.mkdir d 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go dir

let read_lines path =
  let ic = open_in_bin path in
  let rec go acc =
    match input_line ic with
    | line -> go (line :: acc)
    | exception End_of_file ->
        close_in ic;
        List.rev acc
  in
  go []

(* Legacy ghost_snapshot lines (recorder.rs
   strip_legacy_ghost_snapshot_rollout_line): a response_item whose
   payload type is ghost_snapshot is skipped whole; inside a
   compacted replacement_history such entries are filtered (with the
   metadata sidecar kept in lockstep, or left untouched when the
   sidecar shape is malformed). Returns None to skip the line. *)
let is_legacy_ghost_snapshot j = J.opt_string j "type" = Some "ghost_snapshot"

let strip_legacy_ghost_snapshot (j : J.t) : J.t option =
  match J.opt_string j "type" with
  | Some "response_item" -> (
      match J.find "payload" j with
      | Some p when is_legacy_ghost_snapshot p -> None
      | _ -> Some j)
  | Some "compacted" -> (
      match J.find "payload" j with
      | Some (J.Object payload_fields) -> (
          match List.assoc_opt "replacement_history" payload_fields with
          | Some (J.Array history) ->
              let remove = List.map is_legacy_ghost_snapshot history in
              if not (List.mem true remove) then Some j
              else
                let metadata = List.assoc_opt "replacement_history_metadata" payload_fields in
                let metadata_ok =
                  match metadata with
                  | None -> true
                  | Some (J.Array m) -> List.length m = List.length remove
                  | Some _ -> false
                in
                if not metadata_ok then Some j
                else
                  let retain xs =
                    List.filter_map
                      (fun (drop, x) -> if drop then None else Some x)
                      (List.combine remove xs)
                  in
                  let payload_fields =
                    List.map
                      (fun (k, v) ->
                        match (k, v) with
                        | "replacement_history", J.Array xs ->
                            (k, J.Array (retain xs))
                        | "replacement_history_metadata", J.Array xs ->
                            (k, J.Array (retain xs))
                        | _ -> (k, v))
                      payload_fields
                  in
                  (match j with
                   | J.Object fields ->
                       Some
                         (J.Object
                            (List.map
                               (fun (k, v) ->
                                 if k = "payload" then
                                   (k, J.Object payload_fields)
                                 else (k, v))
                               fields))
                   | other -> Some other)
          | _ -> Some j)
      | _ -> Some j)
  | _ -> Some j

(* Unknown history_mode on the rollout's own (first) session_meta is
   a hard error upstream, not a silent legacy downgrade: a newer
   binary's paginated contract must not be misread as legacy.
   (recorder.rs reject_unknown_thread_history_mode) *)
let reject_unknown_history_mode (j : J.t) : (unit, string) result =
  if J.opt_string j "type" <> Some "session_meta" then Ok ()
  else
    match J.find "payload" j with
    | Some payload -> (
        match J.find "history_mode" payload with
        | None -> Ok ()
        | Some (J.String s) -> (
            match Proto.thread_history_mode_of_string s with
            | Ok _ -> Ok ()
            | Error e ->
                Error ("invalid session metadata history_mode: " ^ e))
        | Some _ ->
            Error
              "invalid session metadata history_mode: expected string")
    | None -> Ok ()

(* load_stored_items (recorder.rs) over already-read lines: tolerant
   per-line (parse errors counted, unknown items preserved as
   Item_unknown, legacy ghost snapshots skipped, legacy lines
   without ordinal fine), hard error only on empty file / unknown
   history_mode. Returns (lines, canonical thread id, parse_errors). *)
let load_stored_items_of_lines lines =
  let rec go acc thread_id errors saw_non_empty = function
    | [] ->
        if not saw_non_empty then Error "empty session file"
        else Ok (List.rev acc, thread_id, errors)
    | line :: rest ->
        if String.trim line = "" then
          go acc thread_id errors saw_non_empty rest
        else
          (match J.of_string_result line with
           | Error _ -> go acc thread_id (errors + 1) true rest
           | Ok value -> (
               match strip_legacy_ghost_snapshot value with
               | None -> go acc thread_id errors true rest
               | Some value -> (
                   let history_check =
                     if thread_id = None then
                       reject_unknown_history_mode value
                     else Ok ()
                   in
                   match history_check with
                   | Error e -> Error e
                   | Ok () -> (
                       match decode_rollout_line value with
                       | Error _ -> go acc thread_id (errors + 1) true rest
                       | Ok parsed ->
                           let thread_id =
                             match (thread_id, parsed.item) with
                             | None, Item_session_meta line ->
                                 Some line.meta.id
                             | _ -> thread_id
                           in
                           go (parsed :: acc) thread_id errors true rest))))
  in
  go [] None 0 false lines

(* read_rollout_lines: parse each non-empty line; collect errors.
   Legacy ghost_snapshot lines are skipped, not errors. *)
let read_rollout_lines path =
  let lines = read_lines path in
  let rec go acc errs = function
    | [] -> (List.rev acc, List.rev errs)
    | line :: rest ->
        if String.trim line = "" then go acc errs rest
        else
          (match J.of_string_result line with
           | Error e -> go acc (e :: errs) rest
           | Ok value -> (
               match strip_legacy_ghost_snapshot value with
               | None -> go acc errs rest
               | Some value -> (
                   match decode_rollout_line value with
                   | Ok parsed -> go (parsed :: acc) errs rest
                   | Error e -> go acc (e :: errs) rest)))
  in
  go [] [] lines

(* RFC3339 / recorder timestamp -> epoch millis (metadata.rs
   parse_timestamp_to_utc). Accepts Z or +/-HH:MM offsets and any
   fractional-second width; None on malformed input, never raises.
   Civil-date conversion is Howard Hinnant's days_from_civil. *)
let parse_timestamp_ms s =
  let digits_from i n =
    if i + n > String.length s then None
    else
      let sub = String.sub s i n in
      if
        String.for_all (fun c -> c >= '0' && c <= '9') sub
      then int_of_string_opt sub
      else None
  in
  let char_at i = if i < String.length s then Some s.[i] else None in
  match
    ( digits_from 0 4,
      char_at 4,
      digits_from 5 2,
      char_at 7,
      digits_from 8 2,
      char_at 10,
      digits_from 11 2,
      char_at 13,
      digits_from 14 2,
      char_at 16,
      digits_from 17 2 )
  with
  | ( Some year,
      Some '-',
      Some month,
      Some '-',
      Some day,
      Some ('T' | ' '),
      Some hour,
      Some ':',
      Some minute,
      Some ':',
      Some second )
    when month >= 1 && month <= 12 && day >= 1 && day <= 31 && hour < 24
         && minute < 60 && second <= 60 ->
      let rest_start = 19 in
      let frac_ms, idx =
        if char_at rest_start = Some '.' then begin
          let rec scan i acc ndigits =
            match char_at i with
            | Some ('0' .. '9' as c) ->
                scan (i + 1)
                  (if ndigits < 3 then (acc * 10) + (Char.code c - 48)
                   else acc)
                  (ndigits + 1)
            | _ -> (acc, ndigits, i)
          in
          let acc, ndigits, i = scan (rest_start + 1) 0 0 in
          let scale =
            match ndigits with 0 -> 0 | 1 -> 100 | 2 -> 10 | _ -> 1
          in
          (acc * scale, i)
        end
        else (0, rest_start)
      in
      let offset_secs =
        match char_at idx with
        | None | Some 'Z' | Some 'z' -> Some 0
        | Some (('+' | '-') as sign) -> (
            match (digits_from (idx + 1) 2, digits_from (idx + 4) 2) with
            | Some oh, Some om when char_at (idx + 3) = Some ':' ->
                let v = (oh * 3600) + (om * 60) in
                Some (if sign = '-' then -v else v)
            | _ -> None)
        | Some _ -> None
      in
      (match offset_secs with
       | None -> None
       | Some offset ->
           let y = if month <= 2 then year - 1 else year in
           let era = (if y >= 0 then y else y - 399) / 400 in
           let yoe = y - (era * 400) in
           let mp = (month + 9) mod 12 in
           let doy = ((153 * mp) + 2) / 5 + day - 1 in
           let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
           let days = (era * 146097) + doe - 719468 in
           let secs =
             (days * 86400) + (hour * 3600) + (minute * 60) + second
             - offset
           in
           Some (Int64.add (Int64.mul (Int64.of_int secs) 1000L)
                   (Int64.of_int frac_ms)))
  | _ -> None

let ensure_newline_terminated path =
  if Sys.file_exists path then begin
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    if len > 0 then begin
      seek_in ic (len - 1);
      let last = input_char ic in
      close_in ic;
      if last <> '\n' then begin
        let oc = open_out_gen [ Open_append; Open_binary ] 0o644 path in
        output_char oc '\n';
        flush oc;
        close_out oc
      end
    end
    else close_in ic
  end

(* append one item with a fresh timestamp (recorder JsonlWriter) *)
let append_rollout_item ~path ~ordinal item =
  mkdir_p (Filename.dirname path);
  ensure_newline_terminated path;
  let line =
    rollout_line_to_string
      { timestamp = now_timestamp (); ordinal; images = None; item }
  in
  let oc = open_out_gen [ Open_append; Open_creat; Open_binary ] 0o644 path in
  output_string oc line;
  output_char oc '\n';
  flush oc;
  close_out oc

(* ordinal_state_for_rollout (ordinal.rs): derive from existing file *)
let ordinal_state_for_rollout path =
  if not (Sys.file_exists path) then Ok Legacy
  else
    (* ordinal.rs read_history_metadata: the first non-empty
       record must parse and be session metadata; an empty
       rollout is legacy. *)
    let raw_lines = read_lines path in
    match List.find_opt (fun line -> String.trim line <> "") raw_lines with
    | None -> Ok Legacy
    | Some first_line -> (
        match parse_rollout_line first_line with
        | Error e ->
            Error
              (Printf.sprintf
                 "failed to parse first rollout record at %s: %s" path e)
        | Ok first -> (
            match first.item with
            | Item_session_meta line ->
                if line.meta.history_mode = Proto.History_legacy then
                  Ok Legacy
                else
                  let lines, _ = read_rollout_lines path in
                  (match List.rev lines with
                   | [] ->
                       Error
                         (Printf.sprintf
                            "rollout at %s contains no valid records" path)
                   | last :: _ -> (
                       match last.ordinal with
                       | None ->
                           Error
                             (Printf.sprintf
                                "final paginated rollout record at %s is \
                                 missing an ordinal"
                                path)
                       | Some ordinal -> (
                           (* Child records start at
                              subagent_history_start_ordinal; a
                              shorter durable prefix is incomplete. *)
                           match line.meta.subagent_history_start_ordinal with
                           | Some start
                             when start > 0L
                                  && Int64.unsigned_compare ordinal
                                       (Int64.pred start)
                                     < 0 ->
                               Error
                                 (Printf.sprintf
                                    "paginated subagent rollout at %s is \
                                     incomplete: expected inherited \
                                     prefix through ordinal %s, found \
                                     final durable ordinal %s"
                                    path
                                    (ordinal_to_string (Int64.pred start))
                                    (ordinal_to_string ordinal))
                           | _ ->
                               Ok
                                 (Paginated
                                    (if ordinal = -1L then None
                                     else Some (Int64.succ ordinal))))))
            | _ ->
                Error
                  (Printf.sprintf
                     "rollout at %s does not start with session metadata"
                     path)))

(* append_rollout_item_to_path (recorder.rs) *)
let append_rollout_item_to_path path item =
  match ordinal_state_for_rollout path with
  | Error e -> Error e
  | Ok state -> (
      match ordinal_current state with
      | Error e -> Error e
      | Ok ordinal ->
          append_rollout_item ~path ~ordinal item;
          Ok ())

(* ---------- resume / fork (history InitialHistory) ---------- *)
type resumed_history = {
  conversation_id : Ids.Thread_id.t;
  history : rollout_item list;
  rollout_path : string option;
}

type initial_history =
  | Initial_new
  | Initial_cleared
  | Initial_resumed of resumed_history
  | Initial_forked of rollout_item list

let initial_history_items = function
  | Initial_new | Initial_cleared -> []
  | Initial_resumed r -> r.history
  | Initial_forked items -> items

(* upstream InitialHistory::forked_from_id *)
let initial_history_forked_from_id = function
  | Initial_new | Initial_cleared -> None
  | Initial_resumed r ->
      List.find_map
        (function
          | Item_session_meta line -> line.meta.forked_from_id | _ -> None)
        r.history
  | Initial_forked items ->
      List.find_map
        (function Item_session_meta line -> Some line.meta.id | _ -> None)
        items

let session_meta_of_items items =
  List.find_map (function Item_session_meta line -> Some line | _ -> None) items

(* resume: read file, require session_meta first (ordinal.rs wording) *)
let resume_rollout path =
  let lines, errs = read_rollout_lines path in
  match lines with
  | [] ->
      Error
        (Printf.sprintf "rollout at %s contains no valid records" path)
  | first :: _ -> (
      match first.item with
      | Item_session_meta line ->
          Ok
            ( Initial_resumed
                {
                  conversation_id = line.meta.id;
                  history = List.map (fun l -> l.item) lines;
                  rollout_path = Some path;
                },
              errs )
      | _ ->
          Error
            (Printf.sprintf "rollout at %s does not start with session metadata" path))

(* fork: new session_meta pointing at parent, history copied *)
let fork_items ~new_id ~timestamp items =
  match session_meta_of_items items with
  | None -> Error "fork: history has no session_meta"
  | Some parent ->
      let meta =
        {
          parent.meta with
          Proto.id = new_id;
          session_id = parent.meta.session_id;
          forked_from_id = Some parent.meta.id;
          timestamp;
        }
      in
      Ok
        (Item_session_meta { Proto.meta; git = parent.git }
         :: List.filter
              (function Item_session_meta _ -> false | _ -> true)
              items)

(* response items for model replay, honoring last compacted
   replacement_history when present *)
let replay_response_items items =
  let rec go acc = function
    | [] -> List.rev acc
    | Item_response_item { item; _ } :: rest -> go (item :: acc) rest
    | Item_compacted c :: rest -> (
        match c.replacement_history with
        | Some history -> go (List.rev history) rest
        | None -> go acc rest)
    | _ :: rest -> go acc rest
  in
  go [] items

(* ---------- session_index.jsonl (session_index.rs) ---------- *)
type session_index_entry = {
  id : Ids.Thread_id.t;
  thread_name : string;
  updated_at : string;
}

let session_index_path codex_home = Filename.concat codex_home session_index_file

let session_index_entry_to_json e =
  J.obj
    [
      ("id", J.some (J.String e.id));
      ("thread_name", J.some (J.String e.thread_name));
      ("updated_at", J.some (J.String e.updated_at));
    ]

let session_index_entry_of_json j =
  match (J.opt_string j "id", J.opt_string j "thread_name", J.opt_string j "updated_at") with
  | Some id, Some thread_name, Some updated_at -> Ok { id; thread_name; updated_at }
  | _ -> Error "session_index_entry: missing fields"

(* Locked append: Codex_rollout_filesystem.append_thread_name_locked
   (session_index.rs with_session_index_lock, round 2). This unlocked
   append remains for single-process callers. *)
let append_session_index_entry codex_home entry =
  mkdir_p codex_home;
  let path = session_index_path codex_home in
  let oc = open_out_gen [ Open_append; Open_creat; Open_binary ] 0o644 path in
  output_string oc (J.to_string (session_index_entry_to_json entry));
  output_char oc '\n';
  flush oc;
  close_out oc

let append_thread_name codex_home thread_id name =
  append_session_index_entry codex_home
    {
      id = thread_id;
      thread_name = name;
      updated_at = format_rfc3339 (Unix.gettimeofday ());
    }

let read_session_index codex_home =
  let path = session_index_path codex_home in
  if not (Sys.file_exists path) then []
  else
    List.filter_map
      (fun line ->
        match J.of_string_result (String.trim line) with
        | Ok v -> (
            match session_index_entry_of_json v with Ok e -> Some e | Error _ -> None)
        | Error _ -> None)
      (read_lines path)

(* most recent entry wins (scan from end) *)
let find_thread_name_by_id codex_home thread_id =
  List.rev (read_session_index codex_home)
  |> List.find_map (fun e -> if e.id = thread_id then Some e.thread_name else None)

let find_thread_meta_by_name codex_home name =
  List.rev (read_session_index codex_home)
  |> List.find_opt (fun e -> e.thread_name = name)

(* ---------- history.jsonl (message-history/src/lib.rs) ---------- *)
type history_entry = { session_id : string; ts : int64; text : string }

let history_entry_to_json e =
  J.obj
    [
      ("session_id", J.some (J.String e.session_id));
      ("ts", J.some (J.int64 e.ts));
      ("text", J.some (J.String e.text));
    ]

let history_entry_of_json j =
  match (J.opt_string j "session_id", J.opt_int64 j "ts", J.opt_string j "text") with
  | Some session_id, Some ts, Some text -> Ok { session_id; ts; text }
  | _ -> Error "history_entry: missing fields"

let append_history_entry codex_home session_id text =
  mkdir_p codex_home;
  let path = Filename.concat codex_home history_filename in
  let entry =
    {
      session_id;
      ts = Int64.of_float (Unix.gettimeofday ());
      text;
    }
  in
  let oc = open_out_gen [ Open_append; Open_creat; Open_binary ] 0o600 path in
  output_string oc (J.to_string (history_entry_to_json entry));
  output_char oc '\n';
  flush oc;
  close_out oc

(* SQLite projection: Codex_state_db.reconcile_rollout /
   apply_rollout_items / append_and_project (OCCX-009). *)
