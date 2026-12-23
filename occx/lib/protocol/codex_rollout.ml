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
   field; preserved raw here. STUB: image externalization/hydration +
   SQLite projection (rollout/src/state_db.rs, OCCX-009) + zstd
   compression (rollout/src/compression.rs, OCCX-043). *)

module J = Codex_json
module Ids = Codex_ids
module Models = Codex_models
module Proto = Codex_protocol_types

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
  first_window_id : string option;
  previous_window_id : string option;
  window_id : string option;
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
      ("first_window_id", J.opt (fun s -> J.String s) c.first_window_id);
      ("previous_window_id", J.opt (fun s -> J.String s) c.previous_window_id);
      ("window_id", J.opt (fun s -> J.String s) c.window_id);
      ( "compaction_response_id",
        J.some (Proto.opt_or_null (fun s -> J.String s) c.compaction_response_id) );
      ( "latest_token_usage_record",
        J.some
          (Proto.opt_or_null Proto.token_usage_record_to_json c.latest_token_usage_record) );
      ("resume_metadata", J.opt (fun v -> v) c.resume_metadata);
    ]

let compacted_item_of_json j =
  let replacement_history =
    match J.opt_array j "replacement_history" with
    | None -> Ok None
    | Some xs -> (
        match Models.map_result Models.response_item_of_json xs with
        | Ok items -> Ok (Some items)
        | Error e -> Error e)
  in
  match replacement_history with
  | Error e -> Error e
  | Ok replacement_history ->
      let metadata = J.opt_array j "replacement_history_metadata" in
      (match (replacement_history, metadata) with
       | Some items, Some meta when List.length items <> List.length meta ->
           Error
             (Printf.sprintf
                "replacement_history_metadata has %d entries for %d history items"
                (List.length meta) (List.length items))
       | None, Some _ ->
           Error "replacement_history_metadata requires replacement_history"
       | _ ->
           Ok
             {
               message = Option.value (J.opt_string j "message") ~default:"";
               replacement_history;
               replacement_history_metadata = metadata;
               guardian_history =
                 (match J.find "guardian_history" j with
                  | Some J.Null | None -> None
                  | some -> some);
               retained_context =
                 (match J.find "retained_context" j with
                  | Some J.Null | None -> None
                  | some -> some);
               mcp_resource_origins =
                 (match J.find "mcp_resource_origins" j with
                  | Some J.Null | None -> None
                  | some -> some);
               window_number = J.opt_int64 j "window_number";
               first_window_id = J.opt_string j "first_window_id";
               previous_window_id = J.opt_string j "previous_window_id";
               window_id = J.opt_string j "window_id";
               compaction_response_id = J.opt_string j "compaction_response_id";
               latest_token_usage_record =
                 (match J.find "latest_token_usage_record" j with
                  | Some (J.Object _ as r) -> (
                      match Proto.token_usage_record_of_json r with
                      | Ok v -> Some v
                      | Error _ -> None)
                  | _ -> None);
               resume_metadata =
                 (match J.find "resume_metadata" j with
                  | Some J.Null | None -> None
                  | some -> some);
             })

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

let rollout_item_of_json j =
  let payload = J.find "payload" j in
  match (J.opt_string j "type", payload) with
  | Some "session_meta", Some p -> (
      match Proto.session_meta_line_of_json p with
      | Ok line -> Ok (Item_session_meta line)
      | Error e -> Error e)
  | Some "dynamic_tools_updated", Some p ->
      Ok
        (Item_dynamic_tools_updated
           {
             thread_id = Option.value (J.opt_string p "thread_id") ~default:"";
             tools =
               List.filter_map
                 (fun x ->
                   match Proto.dynamic_tool_spec_of_json x with
                   | Ok v -> Some v
                   | Error _ -> None)
                 (J.array_or p "tools");
           })
  | Some "response_item", Some p -> (
      match Models.response_item_of_json p with
      | Ok item ->
          Ok
            (Item_response_item
               {
                 item;
                 metadata =
                   (match J.find "metadata" j with
                    | Some J.Null | None -> None
                    | some -> some);
               })
      | Error e -> Error e)
  | Some "inter_agent_communication", Some p -> (
      match Proto.inter_agent_communication_of_json p with
      | Ok c -> Ok (Item_inter_agent_communication c)
      | Error e -> Error e)
  | Some "inter_agent_communication_metadata", Some p ->
      Ok
        (Item_inter_agent_communication_metadata
           { trigger_turn = J.bool_or p "trigger_turn" false })
  | Some "compacted", Some p -> (
      match compacted_item_of_json p with
      | Ok c -> Ok (Item_compacted c)
      | Error e -> Error e)
  | Some "turn_context", Some p -> (
      match Proto.turn_context_item_of_json p with
      | Ok t -> Ok (Item_turn_context t)
      | Error e -> Error e)
  | Some "token_usage_record", Some p -> (
      match Proto.token_usage_record_of_json p with
      | Ok r -> Ok (Item_token_usage_record r)
      | Error e -> Error e)
  | Some "world_state", Some p -> (
      match Proto.world_state_item_of_json p with
      | Ok w -> Ok (Item_world_state w)
      | Error e -> Error e)
  | Some "security_risk_score", Some p -> Ok (Item_security_risk_score p)
  | Some "retained_context", Some p -> Ok (Item_retained_context p)
  | Some "event_msg", Some p -> (
      (* extract rejected_audio_file_ids from payload.error if present *)
      let rejected, p =
        match p with
        | J.Object fields -> (
            match List.assoc_opt "error" fields with
            | Some (J.Object err_fields) -> (
                match List.assoc_opt "rejected_audio_file_ids" err_fields with
                | Some (J.Array xs) ->
                    let ids = List.filter_map J.as_string xs in
                    let err =
                      J.Object
                        (List.filter
                           (fun (k, _) -> k <> "rejected_audio_file_ids")
                           err_fields)
                    in
                    ( ids,
                      J.Object
                        (List.map
                           (fun (k, v) -> if k = "error" then (k, err) else (k, v))
                           fields) )
                | _ -> ([], p))
            | _ -> ([], p))
        | _ -> ([], p)
      in
      match Proto.event_msg_of_json p with
      | Ok event -> Ok (Item_event_msg { event; rejected_audio_file_ids = rejected })
      | Error e -> Error e)
  | Some "realtime_item", Some p -> Ok (Item_realtime_item p)
  | Some _, _ -> Ok (Item_unknown j)
  | None, _ -> Error "rollout item: missing type"

(* parse_rollout_item (rollout/src/lib.rs): item without line envelope *)
let parse_rollout_item json =
  match J.of_string_result json with
  | Ok v -> rollout_item_of_json v
  | Error e -> Error e

(* ---------- RolloutLine (history/src/lib.rs; decode in rollout lib) ---------- *)
type rollout_line = {
  timestamp : string;
  ordinal : int64 option;
  images : J.t option; (* envelope raw; STUB hydration *)
  item : rollout_item;
}

let rollout_line_to_json line =
  match rollout_item_to_json line.item with
  | J.Object item_fields ->
      J.Object
        (( "timestamp", J.String line.timestamp )
         :: (match line.ordinal with
             | Some o -> [ ("ordinal", J.int64 o) ]
             | None -> [])
         @ (match line.images with Some img -> [ ("images", img) ] | None -> [])
         @ item_fields)
  | other -> other

let rollout_line_to_string line = J.to_string (rollout_line_to_json line)

(* upstream decode_rollout_line error wording *)
let decode_rollout_line = function
  | J.Object fields -> (
      let get k = List.assoc_opt k fields in
      match get "timestamp" with
      | None -> Error "missing field `timestamp`"
      | Some (J.String timestamp) ->
          let ordinal =
            match get "ordinal" with
            | None | Some J.Null -> None
            | Some v -> J.as_int64 v
          in
          let images = get "images" in
          let item_fields =
            List.filter
              (fun (k, _) -> k <> "timestamp" && k <> "ordinal" && k <> "images")
              fields
          in
          (match rollout_item_of_json (J.Object item_fields) with
           | Ok item -> Ok { timestamp; ordinal; images; item }
           | Error e -> Error e)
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
      Paginated (if o = Int64.max_int then None else Some (Int64.succ o))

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

(* read_rollout_lines: parse each non-empty line; collect errors *)
let read_rollout_lines path =
  let lines = read_lines path in
  let rec go acc errs = function
    | [] -> (List.rev acc, List.rev errs)
    | line :: rest ->
        if String.trim line = "" then go acc errs rest
        else
          (match parse_rollout_line line with
           | Ok parsed -> go (parsed :: acc) errs rest
           | Error e -> go acc (e :: errs) rest)
  in
  go [] [] lines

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
    let lines, _ = read_rollout_lines path in
    match lines with
    | [] -> Ok Legacy
    | first :: _ -> (
        match first.item with
        | Item_session_meta line ->
            if line.meta.history_mode = Proto.History_legacy then Ok Legacy
            else
              (match List.rev lines with
               | last :: _ -> (
                   match last.ordinal with
                   | Some o ->
                       Ok
                         (Paginated
                            (if o = Int64.max_int then None else Some (Int64.succ o)))
                   | None ->
                       Error
                         (Printf.sprintf
                            "final paginated rollout record at %s is missing an ordinal"
                            path))
               | [] ->
                   Error
                     (Printf.sprintf "rollout at %s contains no valid records" path))
        | _ ->
            Error
              (Printf.sprintf "rollout at %s does not start with session metadata" path))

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

(* STUB: cross-process lock file protocol (session_index.rs
   with_session_index_lock) - append is single write+flush here. *)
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

(* ---------- SQLite projection stub (OCCX-009) ---------- *)
(* STUB: SQLite state projection (rollout/src/state_db.rs +
   state crate state_5 schema/migrations/backfill). First pass is
   JSONL-only; projection lands with OCCX-009. *)
let sqlite_projection_stub () =
  Error "STUB: sqlite projection not implemented (OCCX-009, rollout/src/state_db.rs)"
