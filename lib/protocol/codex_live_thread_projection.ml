(* Protocol round 21, part 4: live/thread-history
   projection + turn items view + mappers (T2 protocol,
   2026-12-23; transcription only, hard rule until
   2026-12-24 07:36 CST).

   Upstream: codex-rs/app-server-protocol/src/protocol/
   live_thread_projection.rs (455 lines) --
   CompletedAgentMessageRetention, LiveThreadProjection
  ::{all_items,in_progress_items_only,set_completed_
   agent_message_retention,reset,observe,start_turn,
   current_turn_id,current_turn_snapshot,evicted_agent_
   message_ids,in_progress_items,in_progress_started_
   at_ms,has_in_progress_item,release_saved_mcp_
   results,upsert_item,update_item}, LiveTurn::{new,
   item,item_mut,upsert_item}, snapshot, append_indexed_
   text, append_capped_command_output, excess_output_
   bytes, COMMAND_OUTPUT_CHAR_LIMIT/TRUNCATED_OUTPUT_
   PREFIX verbatim; thread_history_projection.rs (108)
   -- project_rollout_line; turn_items_view.rs (93) --
   TurnItemsView::{project_items,is_delivered_prompt};
   mappers.rs (24) -- ExecOneOffCommandParams ->
   CommandExecParams.

   Representation: notifications as (method, params
   JSON) as produced by part 2; Turn/ThreadItem as
   camelCase wire JSON with the payload flat (part 2
   thread_item_json). TurnItemIndex is modelled as a
   linear scan (same observable order/positions).

   Reuse (iron rule): part 2 payload conversion +
   camelizer, Codex_json (ococ lib/json.ml shape).
   ococ has no live thread projection; no dune
   dependency on the ococ library. *)

module J = Codex_json
module M = Codex_app_server_event_mapping

let command_output_char_limit = 20_000
let truncated_output_prefix = "[output truncated]\n"

let str_field j key = Option.value (J.opt_string j key) ~default:""
let opt_json = function None -> J.Null | Some v -> v
let set_field = M.set_field
let remove_field = M.remove_field

(* ---------- TurnItemsView::project_items ---------- *)

type turn_items_view = Not_loaded | Summary | Full

let turn_items_view_to_string = function
  | Not_loaded -> "notLoaded"
  | Summary -> "summary"
  | Full -> "full"

let turn_items_view_of_string = function
  | "notLoaded" -> Some Not_loaded
  | "summary" -> Some Summary
  | "full" -> Some Full
  | _ -> None

let item_type item = str_field item "type"
let item_id item = str_field item "id"

let split_once s needle =
  let ln = String.length needle and ls = String.length s in
  let rec go i =
    if i + ln > ls then None
    else if String.sub s i ln = needle then
      Some
        ( String.sub s 0 i,
          String.sub s (i + ln) (ls - i - ln) )
    else go (i + 1)
  in
  go 0

let contains s needle = split_once s needle <> None

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* FunctionCallOutputKind::is_prompt: prompt classifications *)
let function_call_output_kind_is_prompt kind =
  match kind with
  | Some ("automation" | "delegation") -> true
  | _ -> false

(* is_delivered_prompt *)
let is_delivered_prompt item =
  if item_type item <> "functionCallOutput" then false
  else
    let is_steer =
      match J.find "isSteer" item with
      | Some (J.Bool b) -> b
      | _ -> false
    in
    if is_steer then false
    else
      let text =
        match J.find "output" item with
        | Some (J.String s) -> Some s
        | Some obj -> J.opt_string obj "text"
        | None -> None
      in
      match text with
      | None -> false
      | Some text -> (
          match J.opt_string item "kind" with
          | Some kind ->
              function_call_output_kind_is_prompt (Some kind)
              && J.rust_trim text <> ""
          | None -> (
              match J.opt_string item "namespace" with
              | None -> false
              | Some namespace ->
                  let name = str_field item "name" in
                  let has_field open_ close =
                    match split_once text open_ with
                    | Some (_, rest) -> contains rest close
                    | None -> false
                  in
                  (match (namespace, name) with
                   | ( ("codex_app" | "codex_tui"),
                       ("create_thread" | "send_message_to_thread") )
                   | ("codex_app", "handoff_thread")
                   | ("cloud_threads", "send_message") ->
                       let trimmed = J.rust_trim text in
                       starts_with "<codex_delegation>" trimmed
                       && has_field "<source_thread_id>"
                            "</source_thread_id>"
                       && has_field "<input>" "</input>"
                       && ends_with "</codex_delegation>" trimmed
                   | ("agent", "automation_run") ->
                       J.rust_trim text <> ""
                   | ("codex_app", "automation_update") ->
                       let trimmed = J.rust_trim text in
                       (starts_with "Automation: " text
                        && contains text "\nAutomation ID: ")
                       || (starts_with "<heartbeat>" trimmed
                           && has_field "<current_time_iso>"
                                "</current_time_iso>"
                           && has_field "<instructions>"
                                "</instructions>"
                           && ends_with "</heartbeat>" trimmed)
                   | _ -> false)))

let project_items view items =
  match view with
  | Not_loaded -> []
  | Full -> items
  | Summary ->
      let opening =
        let first_non_compaction =
          List.find_opt
            (fun item -> item_type item <> "contextCompaction")
            items
        in
        match first_non_compaction with
        | Some item when is_delivered_prompt item -> Some item
        | _ ->
            List.find_opt
              (fun item -> item_type item = "userMessage")
              items
      in
      let final_agent_message =
        List.find_opt
          (fun item -> item_type item = "agentMessage")
          (List.rev items)
      in
      (match (opening, final_agent_message) with
       | Some prompt, Some agent
         when item_id prompt <> item_id agent ->
           [ prompt; agent ]
       | Some prompt, _ -> [ prompt ]
       | None, Some agent -> [ agent ]
       | None, None -> [])

(* ---------- snapshot ---------- *)

let snapshot turn view =
  let items = J.array_or turn "items" in
  turn
  |> (fun j -> set_field j "items" (J.Array (project_items view items)))
  |> fun j ->
  set_field j "itemsView" (J.String (turn_items_view_to_string view))

(* ---------- append helpers ---------- *)

(* append_indexed_text: negative or >=1024 index dropped *)
let append_indexed_text parts index delta =
  if index < 0L || index >= 1024L then parts
  else
    let index = Int64.to_int index in
    let parts =
      if List.length parts <= index then
        parts
        @ List.init (index + 1 - List.length parts) (fun _ -> "")
      else parts
    in
    List.mapi
      (fun i part -> if i = index then part ^ delta else part)
      parts

(* UTF-8 char boundaries *)
let utf8_char_starts s =
  let starts = ref [] in
  String.iteri
    (fun i c ->
      if Char.code c land 0xc0 <> 0x80 then starts := i :: !starts)
    s;
  List.rev !starts

(* excess_output_bytes: byte offset where the last
   COMMAND_OUTPUT_CHAR_LIMIT chars begin, when longer *)
let excess_output_bytes text =
  let starts = utf8_char_starts text in
  let count = List.length starts in
  if count <= command_output_char_limit then None
  else
    (* char_indices().rev().nth(LIMIT) = the (LIMIT+1)-th
       char from the end; keep everything after it *)
    let keep_from = count - command_output_char_limit in
    Some (List.nth starts keep_from)

let append_capped_command_output output delta =
  if delta = "" then output
  else
    let output = Option.value output ~default:"" in
    match excess_output_bytes delta with
    | Some start ->
        Some
          (truncated_output_prefix
           ^ String.sub delta start (String.length delta - start))
    | None ->
        let truncated = starts_with truncated_output_prefix output in
        let output = output ^ delta in
        let prefix_len =
          if truncated then String.length truncated_output_prefix
          else 0
        in
        let body =
          String.sub output prefix_len
            (String.length output - prefix_len)
        in
        (match excess_output_bytes body with
         | None -> Some output
         | Some start ->
             Some
               (truncated_output_prefix
                ^ String.sub body start
                    (String.length body - start)))

(* ---------- LiveThreadProjection ---------- *)

type completed_agent_message_retention = Keep_all | Keep_latest_text

type item_retention =
  | Retention_all of completed_agent_message_retention
  | Retention_in_progress_only

type live_turn = {
  lt_thread_id : string;
  lt_event_turn_id : string;
  mutable lt_turn : J.t;
  mutable lt_evictable_agent_message_id : string option;
  mutable lt_evicted_agent_message_ids : string list;
}

type live_thread_projection = {
  mutable ltp_current_turn : live_turn option;
  mutable ltp_retention : item_retention;
}

let live_projection_all_items () =
  { ltp_current_turn = None; ltp_retention = Retention_all Keep_all }

let live_projection_in_progress_items_only () =
  { ltp_current_turn = None;
    ltp_retention = Retention_in_progress_only }

let set_completed_agent_message_retention proj retention =
  match proj.ltp_retention with
  | Retention_all _ -> proj.ltp_retention <- Retention_all retention
  | Retention_in_progress_only -> ()

let live_reset proj = proj.ltp_current_turn <- None

let turn_items turn = J.array_or turn "items"

let with_turn_items turn items =
  set_field turn "items" (J.Array items)

let live_turn_item live id =
  List.find_opt (fun item -> item_id item = id) (turn_items live.lt_turn)

let live_turn_new notification event_turn_id keep_completed =
  let turn =
    Option.value (J.find "turn" notification) ~default:(J.Object [])
  in
  let turn =
    if keep_completed then snapshot turn Full
    else
      let base = snapshot turn Not_loaded in
      let in_progress =
        List.filter
          (fun item ->
            match J.find "completedAtMs" item with
            | None | Some J.Null -> true
            | Some _ -> false)
          (turn_items turn)
      in
      with_turn_items base in_progress
  in
  { lt_thread_id = str_field notification "threadId";
    lt_event_turn_id = event_turn_id;
    lt_turn = turn;
    lt_evictable_agent_message_id = None;
    lt_evicted_agent_message_ids = [] }

let start_turn proj notification event_turn_id =
  proj.ltp_current_turn <-
    Some
      (live_turn_new notification event_turn_id
         (proj.ltp_retention <> Retention_in_progress_only))

let current_turn_id proj =
  Option.map
    (fun live -> str_field live.lt_turn "id")
    proj.ltp_current_turn

let current_turn_snapshot proj items_view =
  Option.map
    (fun live ->
      let view =
        if proj.ltp_retention <> Retention_in_progress_only then
          items_view
        else Not_loaded
      in
      snapshot live.lt_turn view)
    proj.ltp_current_turn

let evicted_agent_message_ids proj =
  match proj.ltp_current_turn with
  | None -> []
  | Some live -> live.lt_evicted_agent_message_ids

let in_progress_items proj =
  match proj.ltp_current_turn with
  | None -> []
  | Some live ->
      List.filter_map
        (fun item ->
          match
            ( J.opt_int64 item "startedAtMs",
              J.find "completedAtMs" item )
          with
          | Some started_at_ms, (None | Some J.Null) ->
              Some
                (J.obj
                   [ ("item", J.some item);
                     ("threadId", J.some (J.String live.lt_thread_id));
                     ( "turnId",
                       J.some (J.String live.lt_event_turn_id) );
                     ("startedAtMs", J.some (J.int64 started_at_ms))
                   ])
          | _ -> None)
        (turn_items live.lt_turn)

let in_progress_started_at_ms proj turn_id target_id =
  match proj.ltp_current_turn with
  | Some live when live.lt_event_turn_id = turn_id -> (
      match live_turn_item live target_id with
      | Some item -> (
          match J.find "completedAtMs" item with
          | None | Some J.Null -> J.opt_int64 item "startedAtMs"
          | Some _ -> None)
      | None -> None)
  | _ -> None

let has_in_progress_item proj turn_id target_id =
  in_progress_started_at_ms proj turn_id target_id <> None

(* LiveTurn::upsert_item with KeepLatestText eviction *)
let live_turn_upsert_item live item retention =
  live.lt_evicted_agent_message_ids <-
    List.filter
      (fun id -> id <> item_id item)
      live.lt_evicted_agent_message_ids;
  let items = turn_items live.lt_turn in
  let existing_index =
    let rec find i = function
      | [] -> None
      | x :: rest ->
          if item_id x = item_id item then Some i else find (i + 1) rest
    in
    find 0 items
  in
  let completed =
    match J.find "completedAtMs" item with
    | None | Some J.Null -> false
    | Some _ -> true
  in
  if
    retention = Retention_all Keep_latest_text
    && completed
    && item_type item = "agentMessage"
  then begin
    let corrected =
      match existing_index with
      | Some index ->
          let previous = List.nth items index in
          (match J.find "completedAtMs" previous with
           | None | Some J.Null -> false
           | Some _ -> true)
          && item_type previous = "agentMessage"
      | None -> false
    in
    if corrected then begin
      if live.lt_evictable_agent_message_id = Some (item_id item) then
        live.lt_evictable_agent_message_id <- None
    end
    else begin
      let previous_id = live.lt_evictable_agent_message_id in
      live.lt_evictable_agent_message_id <- Some (item_id item);
      match previous_id with
      | Some previous_id -> (
          match live_turn_item live previous_id with
          | Some previous_item
            when item_type previous_item = "agentMessage"
                 && (str_field previous_item "text" <> ""
                     || (match J.find "intelligentUi" previous_item with
                         | None | Some J.Null -> false
                         | Some _ -> true)) ->
              let evicted =
                previous_item
                |> (fun j -> set_field j "text" (J.String ""))
                |> fun j -> remove_field j "intelligentUi"
              in
              live.lt_turn <-
                with_turn_items live.lt_turn
                  (List.map
                     (fun x ->
                       if item_id x = previous_id then evicted else x)
                     (turn_items live.lt_turn));
              if
                not
                  (List.mem previous_id
                     live.lt_evicted_agent_message_ids)
              then
                live.lt_evicted_agent_message_ids <-
                  previous_id :: live.lt_evicted_agent_message_ids
          | _ -> ())
      | None -> ()
    end
  end;
  let items = turn_items live.lt_turn in
  let items =
    match existing_index with
    | Some index ->
        List.mapi (fun i x -> if i = index then item else x) items
    | None -> items @ [ item ]
  in
  live.lt_turn <- with_turn_items live.lt_turn items

let upsert_item proj turn_id item completed =
  match proj.ltp_current_turn with
  | Some live when live.lt_event_turn_id = turn_id ->
      if completed && proj.ltp_retention = Retention_in_progress_only
      then
        live.lt_turn <-
          with_turn_items live.lt_turn
            (List.filter
               (fun x -> item_id x <> item_id item)
               (turn_items live.lt_turn))
      else live_turn_upsert_item live item proj.ltp_retention
  | _ -> ()

let update_item proj turn_id target_id update =
  match proj.ltp_current_turn with
  | Some live when live.lt_event_turn_id = turn_id ->
      live.lt_turn <-
        with_turn_items live.lt_turn
          (List.map
             (fun x -> if item_id x = target_id then update x else x)
             (turn_items live.lt_turn))
  | _ -> ()

let append_text_field item field delta =
  if item_type item = "agentMessage" && field = "text" then
    set_field item "text" (J.String (str_field item "text" ^ delta))
  else if item_type item = "plan" && field = "text" then
    set_field item "text" (J.String (str_field item "text" ^ delta))
  else item

(* observe: (method, params) notifications *)
let observe proj (method_, params) =
  match method_ with
  | "turn/started" ->
      let turn =
        Option.value (J.find "turn" params) ~default:(J.Object [])
      in
      start_turn proj params (str_field turn "id")
  | "turn/completed" ->
      let turn =
        Option.value (J.find "turn" params) ~default:(J.Object [])
      in
      (match proj.ltp_current_turn with
       | Some live when live.lt_event_turn_id = str_field turn "id" ->
           live_reset proj
       | _ -> ())
  | "item/started" ->
      upsert_item proj (str_field params "turnId")
        (Option.value (J.find "item" params) ~default:(J.Object []))
        false
  | "item/completed" ->
      upsert_item proj (str_field params "turnId")
        (Option.value (J.find "item" params) ~default:(J.Object []))
        true
  | "item/agentMessage/delta" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "agentMessage" then
            append_text_field item "text" (str_field params "delta")
          else item)
  | "item/plan/delta" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "plan" then
            append_text_field item "text" (str_field params "delta")
          else item)
  | "item/reasoning/summaryTextDelta" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "reasoning" then
            set_field item "summary"
              (J.Array
                 (List.map
                    (fun s -> J.String s)
                    (append_indexed_text
                       (J.string_list item "summary")
                       (J.int64_or params "summaryIndex" 0L)
                       (str_field params "delta"))))
          else item)
  | "item/reasoning/summaryPartAdded" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "reasoning" then
            set_field item "summary"
              (J.Array
                 (List.map
                    (fun s -> J.String s)
                    (append_indexed_text
                       (J.string_list item "summary")
                       (J.int64_or params "summaryIndex" 0L)
                       "")))
          else item)
  | "item/reasoning/textDelta" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "reasoning" then
            set_field item "content"
              (J.Array
                 (List.map
                    (fun s -> J.String s)
                    (append_indexed_text
                       (J.string_list item "content")
                       (J.int64_or params "contentIndex" 0L)
                       (str_field params "delta"))))
          else item)
  | "item/commandExecution/outputDelta" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "commandExecution" then
            set_field item "aggregatedOutput"
              (match
                 append_capped_command_output
                   (J.opt_string item "aggregatedOutput")
                   (str_field params "delta")
               with
               | None -> J.Null
               | Some s -> J.String s)
          else item)
  | "item/fileChange/patchUpdated" ->
      update_item proj (str_field params "turnId")
        (str_field params "itemId")
        (fun item ->
          if item_type item = "fileChange" then
            set_field item "changes"
              (opt_json (J.find "changes" params))
          else item)
  | "error" ->
      let will_retry =
        match J.find "willRetry" params with
        | Some (J.Bool b) -> b
        | _ -> false
      in
      if not will_retry then
        (match proj.ltp_current_turn with
         | Some live
           when live.lt_event_turn_id = str_field params "turnId" ->
             live.lt_turn <-
               live.lt_turn
               |> (fun j ->
                    set_field j "status" (J.String "failed"))
               |> fun j ->
               set_field j "error" (opt_json (J.find "error" params))
         | _ -> ())
  | _ -> ()

(* release_saved_mcp_results *)
let release_saved_mcp_results proj entries =
  match proj.ltp_current_turn with
  | None -> ()
  | Some live ->
      List.iter
        (fun entry ->
          if str_field entry "turnId" = str_field live.lt_turn "id" then
            let saved_item =
              Option.value (J.find "item" entry) ~default:(J.Object [])
            in
            if
              item_type saved_item = "mcpToolCall"
              && str_field saved_item "status" = "completed"
            then
              match J.find "result" saved_item with
              | None | Some J.Null -> ()
              | Some saved ->
                  live.lt_turn <-
                    with_turn_items live.lt_turn
                      (List.map
                         (fun item ->
                           if
                             item_id item = item_id saved_item
                             && item_type item = "mcpToolCall"
                             && str_field item "status" = "completed"
                             && J.find "result" item = Some saved
                           then set_field item "result" J.Null
                           else item)
                         (turn_items live.lt_turn)))
        entries

(* ---------- thread_history_projection ---------- *)

type thread_history_change_set = {
  changed_items : J.t list;
  changed_turns : J.t list;
  removed_turn_ids : string list;
}

let change_set_empty =
  { changed_items = []; changed_turns = []; removed_turn_ids = [] }

let change_set_is_empty cs =
  cs.changed_items = [] && cs.changed_turns = []
  && cs.removed_turn_ids = []

(* TurnError::from(ErrorEvent): additional_details None *)
let turn_error_of_error_event error =
  J.obj
    [ ("message", J.some (J.String (str_field error "message")));
      ( "codexErrorInfo",
        J.some
          (match J.find "codex_error_info" error with
           | None | Some J.Null -> J.Null
           | Some (J.String variant) -> J.String (M.camelize variant)
           | Some info -> M.camelize_json info) );
      ("additionalDetails", J.some J.Null);
      ( "misalignment",
        J.some
          (match J.find "misalignment" error with
           | None -> J.Null
           | Some m -> M.camelize_json m) ) ]

let turn_metadata event status =
  J.obj
    [ ("turnId", J.some (J.String (str_field event "turn_id")));
      ( "rootTurnId",
        J.some (opt_json (J.find "root_turn_id" event)) );
      ( "clientTurnId",
        J.some (opt_json (J.find "client_turn_id" event)) );
      ("status", J.some (J.String status));
      ( "error",
        J.some
          (match J.find "error" event with
           | None | Some J.Null -> J.Null
           | Some e -> turn_error_of_error_event e) );
      ("startedAt", J.some (opt_json (J.find "started_at" event)));
      ( "completedAt",
        J.some (opt_json (J.find "completed_at" event)) );
      ( "durationMs",
        J.some (opt_json (J.find "duration_ms" event)) ) ]

(* project_rollout_line: one durable line, no reconstruction *)
let project_rollout_line line =
  if str_field line "type" <> "event_msg" then change_set_empty
  else
    let event =
      Option.value (J.find "payload" line) ~default:(J.Object [])
    in
    match str_field event "type" with
    | "task_started" | "turn_started" ->
        { change_set_empty with
          changed_turns =
            [ turn_metadata event "inProgress"
              |> (fun j -> set_field j "error" J.Null)
              |> (fun j -> set_field j "completedAt" J.Null)
              |> fun j -> set_field j "durationMs" J.Null ] }
    | "task_complete" | "turn_complete" ->
        let status =
          match J.find "error" event with
          | None | Some J.Null -> "completed"
          | Some _ -> "failed"
        in
        { change_set_empty with
          changed_turns = [ turn_metadata event status ] }
    | "turn_aborted" -> (
        match J.opt_string event "turn_id" with
        | None -> change_set_empty
        | Some _ ->
            { change_set_empty with
              changed_turns = [ turn_metadata event "interrupted" ] })
    | "item_completed" -> (
        let item =
          Option.value (J.find "item" event) ~default:(J.Object [])
        in
        (* Typed decode upstream rejects unknown TurnItem tags
           before projection; the line then contributes no
           change (fix round 5, finding #342). *)
        match
          try Some (M.thread_item_payload_of_turn_item item)
          with M.Unsupported_item_event _ -> None
        with
        | None -> change_set_empty
        | Some payload ->
        let completed_at_ms = J.int64_or event "completed_at_ms" 0L in
        let thread_item =
          M.thread_item_json payload
            (J.opt_int64 event "started_at_ms")
            (if completed_at_ms = 0L then None
             else Some completed_at_ms)
        in
        { change_set_empty with
          changed_items =
            [ J.obj
                [ ( "turnId",
                    J.some (J.String (str_field event "turn_id")) );
                  ("item", J.some thread_item) ] ] })
    | _ -> change_set_empty

(* ---------- mappers.rs ---------- *)

(* ExecOneOffCommandParams -> CommandExecParams:
   timeout_ms u64 -> i64, overflow falls back to 60_000 *)
let command_exec_params_of_exec_one_off params =
  let timeout_ms =
    match J.opt_int64 params "timeout_ms" with
    | None -> J.Null
    | Some v -> if v < 0L then J.int64 60_000L else J.int64 v
  in
  J.obj
    [ ("command", J.some (opt_json (J.find "command" params)));
      ("processId", J.some J.Null);
      ("tty", J.some (J.Bool false));
      ("streamStdin", J.some (J.Bool false));
      ("streamStdoutStderr", J.some (J.Bool false));
      ("outputBytesCap", J.some J.Null);
      ("disableOutputCap", J.some (J.Bool false));
      ("disableTimeout", J.some (J.Bool false));
      ("timeoutMs", J.some timeout_ms);
      ("cwd", J.some (opt_json (J.find "cwd" params)));
      ("env", J.some J.Null);
      ("size", J.some J.Null);
      ( "sandboxPolicy",
        J.some (opt_json (J.find "sandbox_policy" params)) );
      ("permissionProfile", J.some J.Null) ]
