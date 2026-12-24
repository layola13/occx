(* Thread history builder (T2 protocol; transcription only).
   Upstream: codex-rs/app-server-protocol/src/protocol/thread_history.rs
   (1,974 lines) in full: build_turns_from_rollout_items, ItemTimes,
   history_items_with_times, ThreadHistory{ItemChange,TurnMetadata,
   ChangeSet,ChangeAccumulator}, ThreadHistoryBuilder public surface
   (new/default/reset/finish/snapshots/positions/handle_event/
   handle_rollout_item{,_with_changes}/handle_rollout_items_with_changes/
   collect_changes) and every per-event handler (response-item hook
   prompt, user/agent message, reasoning + raw content, item
   started/completed + materialized lifecycle, web search, exec
   command, guardian, patch approval/begin/end, dynamic tool call,
   MCP tool call, view image, image generation, collab
   spawn/interaction/wait/close/resume, sub-agent activity, context
   compacted, review mode enter/exit, error, turn
   aborted/started/complete, compacted, rollback, routing/change
   recording/next_item_id/build_user_inputs), has_idless_legacy_copy,
   convert_dynamic_tool_content_items, TurnItemIndex
   (threshold/push/position/lookup/remove/upsert), PendingTurn and both
   From<PendingTurn> for Turn forms. Folded supporting semantics:
   protocol.rs UserMessageEvent::has_complete_{image,audio}_order,
   items.rs parse_hook_prompt_{message,fragment} + from_fragments/
   from_single_hook (hook_prompt XML, hook_run_id attribute).
   Representation: wire JSON as in neighbouring modules (snake_case
   event payloads with "type"; flat camelCase ThreadItemPayloads; v2
   Turn); mutable builder mirroring upstream &mut state machine,
   change-set tracking and accumulator order/latest/rollback rules.
   Uuid::now_v7 first-turn id and new_item_id hook-prompt id injected;
   other ids derived (item-N, rollout-N).
   Reuse (copy-style, no ocaml_opencode_lib dune dependency):
   Codex_app_server_item_builders command/file-change/guardian
   builders + review_output_text; Codex_app_server_event_mapping
   payload conversion/thread_item_json/collab_item/agent-state/
   camelize/duration; Codex_live_thread_projection
   turn_error_of_error_event; Codex_protocol_types
   error_event_affects_turn_status; Codex_event_payloads review
   output parsing; Codex_json shape (ococ lib/json.ml). ococ has no
   thread-history builder. Copy-first: spellings/fallbacks/warn
   wording/limits/id formats verbatim (values in code only). *)
module J = Codex_json
module B = Codex_app_server_item_builders
module M = Codex_app_server_event_mapping
module Live = Codex_live_thread_projection
module Payloads = Codex_event_payloads
module Types = Codex_protocol_types
let str_field j key = Option.value (J.opt_string j key) ~default:""
let opt_json = function None -> J.Null | Some v -> v
let set_field = M.set_field
let remove_field = M.remove_field
let trim s =
  let n = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let i = ref 0 in
  while !i < n && is_space s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_space s.[!j] do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)
let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix
let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix
type item_times = {
  started_at_ms : int64 option;
  completed_at_ms : int64 option;
}
let item_times_default = { started_at_ms = None; completed_at_ms = None }
(* Legacy events deserialize an omitted integer timestamp as zero.
   Leave the item untimed in that case so replay never shows a date
   in 1970. *)
let item_times_legacy_start started_at_ms =
  { started_at_ms =
      (if started_at_ms <> 0L then Some started_at_ms else None);
    completed_at_ms = None }
let item_times_legacy_completion completed_at_ms =
  { started_at_ms = None;
    completed_at_ms =
      (if completed_at_ms <> 0L then Some completed_at_ms else None) }
let turn_item_index_threshold = 32
(* Lazily indexes a turn's items. Replacements keep the same ID and
   position; duplicate IDs continue to resolve to their first
   occurrence. Keep this index with its turn, including after
   completion and across rollback. *)
type turn_item_index = {
  mutable positions : (string, int) Hashtbl.t option;
}
let turn_item_index_default () = { positions = None }
let payload_id payload = str_field payload "id"
let turn_item_index_push index items item =
  (match index.positions with
   | Some positions ->
       if not (Hashtbl.mem positions (payload_id item)) then
         Hashtbl.replace positions (payload_id item) (List.length items)
   | None -> ());
  items @ [ item ]
let turn_item_index_lookup index items id =
  match index.positions with
  | Some positions -> Hashtbl.find_opt positions id
  | None ->
      let rec go i = function
        | [] -> None
        | item :: rest ->
            if payload_id item = id then Some i else go (i + 1) rest
      in
      go 0 items
let turn_item_index_position index items id =
  (if index.positions = None && List.length items >= turn_item_index_threshold
   then
     let positions = Hashtbl.create (List.length items) in
     List.iteri
       (fun i existing ->
         if not (Hashtbl.mem positions (payload_id existing)) then
           Hashtbl.replace positions (payload_id existing) i)
       items;
     index.positions <- Some positions);
  turn_item_index_lookup index items id
let turn_item_index_remove index items id =
  let before = List.length items in
  let kept = List.filter (fun item -> payload_id item <> id) items in
  if List.length kept <> before then
    (* Removing an item shifts later positions. Rebuild only on the
       next lookup. *)
    index.positions <- None;
  kept
let turn_item_index_upsert index items item =
  match turn_item_index_position index items (payload_id item) with
  | Some position ->
      ( List.mapi (fun i old -> if i = position then item else old) items,
        item )
  | None -> (turn_item_index_push index items item, item)
type pending_turn = {
  id : string;
  has_generated_id : bool;
  mutable root_turn_id : string option;
  mutable client_turn_id : string option;
  mutable items : J.t list;
  item_index : turn_item_index;
  item_times : (string, item_times) Hashtbl.t;
  mutable error : J.t option;
  mutable status : string;
  mutable started_at : int64 option;
  mutable completed_at : int64 option;
  mutable duration_ms : int64 option;
  (* True when this turn originated from an explicit
     turn_started/turn_complete boundary, so we preserve it even if
     it has no renderable items. *)
  mutable opened_explicitly : bool;
  (* True when this turn includes a persisted RolloutItem::Compacted,
     which should keep the turn from being dropped even without
     normal items. *)
  mutable saw_compaction : bool;
  rollout_start_index : int;
}
(* PendingTurn::record_item_times: canonical and compatibility
   events can describe the same item; each fills in only the part
   of its lifecycle we have yet to observe. *)
let pending_turn_record_item_times turn item_id times =
  if times.started_at_ms <> None || times.completed_at_ms <> None then begin
    let recorded =
      match Hashtbl.find_opt turn.item_times item_id with
      | Some existing -> existing
      | None -> item_times_default
    in
    Hashtbl.replace turn.item_times item_id
      { started_at_ms =
          (match recorded.started_at_ms with
           | Some _ as kept -> kept
           | None -> times.started_at_ms);
        completed_at_ms =
          (match recorded.completed_at_ms with
           | Some _ as kept -> kept
           | None -> times.completed_at_ms) }
  end
let pending_turn_opened_explicitly turn =
  turn.opened_explicitly <- true;
  turn
let pending_turn_with_status turn status =
  turn.status <- status;
  turn
let pending_turn_with_started_at turn started_at =
  turn.started_at <- started_at;
  turn
type thread_history_turn_metadata = {
  turn_id : string;
  root_turn_id : string option;
  (* Opaque identifier supplied by the caller when starting this
     turn. *)
  client_turn_id : string option;
  status : string;
  error : J.t option;
  started_at : int64 option;
  completed_at : int64 option;
  duration_ms : int64 option;
}
let turn_metadata_of_pending_turn turn =
  { turn_id = turn.id;
    root_turn_id = turn.root_turn_id;
    client_turn_id = turn.client_turn_id;
    status = turn.status;
    error = turn.error;
    started_at = turn.started_at;
    completed_at = turn.completed_at;
    duration_ms = turn.duration_ms }
let opt_i64_json = function None -> J.Null | Some n -> J.int64 n
let opt_string_json = function None -> J.Null | Some s -> J.String s
let turn_metadata_json metadata =
  J.obj
    [ ("turnId", J.some (J.String metadata.turn_id));
      ("rootTurnId", J.some (opt_string_json metadata.root_turn_id));
      ("clientTurnId", J.some (opt_string_json metadata.client_turn_id));
      ("status", J.some (J.String metadata.status));
      ("error", J.some (opt_json metadata.error));
      ("startedAt", J.some (opt_i64_json metadata.started_at));
      ("completedAt", J.some (opt_i64_json metadata.completed_at));
      ("durationMs", J.some (opt_i64_json metadata.duration_ms)) ]
(* From<ThreadHistoryTurnMetadata> for Turn: a wire turn whose
   items have not been loaded. *)
let turn_of_turn_metadata metadata =
  J.obj
    [ ("id", J.some (J.String metadata.turn_id));
      ("clientTurnId", J.some (opt_string_json metadata.client_turn_id));
      ("rootTurnId", J.some (opt_string_json metadata.root_turn_id));
      ("items", J.some (J.Array []));
      ("itemsView", J.some (J.String "notLoaded"));
      ("error", J.some (opt_json metadata.error));
      ("status", J.some (J.String metadata.status));
      ("startedAt", J.some (opt_i64_json metadata.started_at));
      ("completedAt", J.some (opt_i64_json metadata.completed_at));
      ("durationMs", J.some (opt_i64_json metadata.duration_ms)) ]
let history_items_with_times items times =
  List.map
    (fun payload ->
      let item_times = Hashtbl.find_opt times (payload_id payload) in
      M.thread_item_json payload
        (Option.bind item_times (fun t -> t.started_at_ms))
        (Option.bind item_times (fun t -> t.completed_at_ms)))
    items
(* From<PendingTurn> for Turn and From<&PendingTurn> for Turn: the
   reference form spreads the metadata conversion and overrides
   items/itemsView; both land on the same wire object. *)
let turn_of_pending_turn turn =
  J.obj
    [ ("id", J.some (J.String turn.id));
      ("clientTurnId", J.some (opt_string_json turn.client_turn_id));
      ("rootTurnId", J.some (opt_string_json turn.root_turn_id));
      ( "items",
        J.some
          (J.Array (history_items_with_times turn.items turn.item_times)) );
      ("itemsView", J.some (J.String "full"));
      ("error", J.some (opt_json turn.error));
      ("status", J.some (J.String turn.status));
      ("startedAt", J.some (opt_i64_json turn.started_at));
      ("completedAt", J.some (opt_i64_json turn.completed_at));
      ("durationMs", J.some (opt_i64_json turn.duration_ms)) ]
(* A materialized ThreadItem snapshot that changed while handling
   one input. *)
type thread_history_item_change = { change_turn_id : string; item : J.t }
(* Incremental changes produced by opt-in ThreadHistoryBuilder
   handlers. *)
type thread_history_change_set = {
  changed_items : thread_history_item_change list;
  changed_turns : thread_history_turn_metadata list;
  removed_turn_ids : string list;
}
let change_set_default =
  { changed_items = []; changed_turns = []; removed_turn_ids = [] }
let change_set_is_empty change_set =
  change_set.changed_items = [] && change_set.changed_turns = []
  && change_set.removed_turn_ids = []
let change_set_json change_set =
  J.obj
    [ ( "changedItems",
        J.some
          (J.Array
             (List.map
                (fun change ->
                  J.obj
                    [ ("turnId", J.some (J.String change.change_turn_id));
                      ("item", J.some change.item) ])
                change_set.changed_items)) );
      ( "changedTurns",
        J.some
          (J.Array (List.map turn_metadata_json change_set.changed_turns))
      );
      ( "removedTurnIds",
        J.some
          (J.Array
             (List.map (fun id -> J.String id)
                change_set.removed_turn_ids)) ) ]
(* Coalesces per-rollout-item changes into an end-of-batch view. It
   preserves first-change order while replacing repeated item/turn
   snapshots with their latest value, and drops accumulated changes
   for turns removed by rollback. *)
type change_accumulator = {
  mutable acc_changed_items : thread_history_item_change option list;
  acc_changed_item_indexes : (string * string, int) Hashtbl.t;
  mutable acc_changed_turns : thread_history_turn_metadata option list;
  acc_changed_turn_indexes : (string, int) Hashtbl.t;
  mutable acc_removed_turn_ids : string list;
  acc_removed_turn_indexes : (string, int) Hashtbl.t;
}
let change_accumulator_default () =
  { acc_changed_items = [];
    acc_changed_item_indexes = Hashtbl.create 16;
    acc_changed_turns = [];
    acc_changed_turn_indexes = Hashtbl.create 16;
    acc_removed_turn_ids = [];
    acc_removed_turn_indexes = Hashtbl.create 16 }
let replace_at index value list =
  List.mapi (fun i old -> if i = index then value else old) list
let accumulator_push_item_change acc change =
  let key = (change.change_turn_id, payload_id change.item) in
  match Hashtbl.find_opt acc.acc_changed_item_indexes key with
  | Some index ->
      acc.acc_changed_items <-
        replace_at index (Some change) acc.acc_changed_items
  | None ->
      Hashtbl.replace acc.acc_changed_item_indexes key
        (List.length acc.acc_changed_items);
      acc.acc_changed_items <- acc.acc_changed_items @ [ Some change ]
let accumulator_push_turn_change acc change =
  match Hashtbl.find_opt acc.acc_changed_turn_indexes change.turn_id with
  | Some index ->
      acc.acc_changed_turns <-
        replace_at index (Some change) acc.acc_changed_turns
  | None ->
      Hashtbl.replace acc.acc_changed_turn_indexes change.turn_id
        (List.length acc.acc_changed_turns);
      acc.acc_changed_turns <- acc.acc_changed_turns @ [ Some change ]
let accumulator_push_removed_turn_id acc turn_id =
  if not (Hashtbl.mem acc.acc_removed_turn_indexes turn_id) then begin
    Hashtbl.replace acc.acc_removed_turn_indexes turn_id
      (List.length acc.acc_removed_turn_ids);
    acc.acc_removed_turn_ids <- acc.acc_removed_turn_ids @ [ turn_id ]
  end;
  (match Hashtbl.find_opt acc.acc_changed_turn_indexes turn_id with
   | Some index ->
       Hashtbl.remove acc.acc_changed_turn_indexes turn_id;
       acc.acc_changed_turns <-
         replace_at index None acc.acc_changed_turns
   | None -> ());
  let removed_item_keys =
    Hashtbl.fold
      (fun ((item_turn_id, _) as key) _ acc_keys ->
        if item_turn_id = turn_id then key :: acc_keys else acc_keys)
      acc.acc_changed_item_indexes []
  in
  List.iter
    (fun key ->
      match Hashtbl.find_opt acc.acc_changed_item_indexes key with
      | Some index ->
          Hashtbl.remove acc.acc_changed_item_indexes key;
          acc.acc_changed_items <-
            replace_at index None acc.acc_changed_items
      | None -> ())
    removed_item_keys
let accumulator_push acc changes =
  List.iter (accumulator_push_removed_turn_id acc) changes.removed_turn_ids;
  List.iter (accumulator_push_item_change acc) changes.changed_items;
  List.iter (accumulator_push_turn_change acc) changes.changed_turns
let accumulator_finish acc =
  { changed_items = List.filter_map Fun.id acc.acc_changed_items;
    changed_turns = List.filter_map Fun.id acc.acc_changed_turns;
    removed_turn_ids = acc.acc_removed_turn_ids }
let hook_prompt_fragment_json text hook_run_id =
  J.obj
    [ ("text", J.some (J.String text));
      ("hookRunId", J.some (J.String hook_run_id)) ]
(* parse_hook_prompt_fragment: the trimmed text is a hook_prompt
   XML element carrying the hook_run_id attribute; an empty
   (after trim) hook_run_id rejects. XML entity decoding of the
   inner text follows the serde quick-xml shape. *)
let xml_unescape s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '&' then
        let semi =
          let rec find j =
            if j >= n || j > i + 10 then None
            else if s.[j] = ';' then Some j
            else find (j + 1)
          in
          find (i + 1)
        in
        match semi with
        | Some j ->
            let entity = String.sub s (i + 1) (j - i - 1) in
            let decoded =
              match entity with
              | "amp" -> Some "&"
              | "lt" -> Some "<"
              | "gt" -> Some ">"
              | "quot" -> Some "\""
              | "apos" -> Some "'"
              | _ -> None
            in
            (match decoded with
             | Some text ->
                 Buffer.add_string buf text;
                 go (j + 1)
             | None ->
                 Buffer.add_char buf s.[i];
                 go (i + 1))
        | None ->
            Buffer.add_char buf s.[i];
            go (i + 1)
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf
let parse_hook_prompt_fragment text =
  let trimmed = trim text in
  let open_prefix = "<hook_prompt" in
  if not (starts_with open_prefix trimmed) then None
  else
    let rest =
      String.sub trimmed (String.length open_prefix)
        (String.length trimmed - String.length open_prefix)
    in
    match String.index_opt rest '>' with
    | None -> None
    | Some gt ->
        let attrs = String.sub rest 0 gt in
        let body =
          String.sub rest (gt + 1) (String.length rest - gt - 1)
        in
        let close_tag = "</hook_prompt>" in
        if not (ends_with close_tag body) then None
        else
          let inner =
            String.sub body 0 (String.length body - String.length close_tag)
          in
          let attr_name = "hook_run_id=\"" in
          let rec find_attr i =
            if i + String.length attr_name > String.length attrs then None
            else if
              String.sub attrs i (String.length attr_name) = attr_name
            then Some (i + String.length attr_name)
            else find_attr (i + 1)
          in
          (match find_attr 0 with
           | None -> None
           | Some start -> (
               match String.index_from_opt attrs start '"' with
               | None -> None
               | Some stop ->
                   let hook_run_id =
                     xml_unescape (String.sub attrs start (stop - start))
                   in
                   if trim hook_run_id = "" then None
                   else
                     Some
                       (hook_prompt_fragment_json (xml_unescape inner)
                          hook_run_id)))
(* parse_hook_prompt_message: every content item must be input text
   parsing as a hook prompt fragment, and at least one fragment
   must exist. HookPromptItem::from_fragments keeps the supplied
   id or mints a new item id (injected). *)
let parse_hook_prompt_message ~new_item_id id content =
  let fragments =
    List.fold_left
      (fun acc item ->
        match acc with
        | None -> None
        | Some fragments -> (
            match J.opt_string item "type" with
            | Some "input_text" -> (
                match
                  parse_hook_prompt_fragment (str_field item "text")
                with
                | Some fragment -> Some (fragments @ [ fragment ])
                | None -> None)
            | _ -> None))
      (Some []) content
  in
  match fragments with
  | None | Some [] -> None
  | Some fragments ->
      Some
        (J.obj
           [ ("type", J.some (J.String "hookPrompt"));
             ( "id",
               J.some
                 (J.String
                    (match id with
                     | Some id -> id
                     | None -> new_item_id ())) );
             ("fragments", J.some (J.Array fragments)) ])
(* These items get synthetic IDs when reconstructed from
   compatibility events. *)
let has_idless_legacy_copy item =
  match str_field item "type" with
  | "UserMessage" | "AgentMessage" | "Reasoning"
  | "ContextCompaction" ->
      true
  | _ -> false
let convert_dynamic_tool_content_items items =
  List.map
    (fun item ->
      match str_field item "type" with
      | "input_text" ->
          J.obj
            [ ("type", J.some (J.String "inputText"));
              ("text", J.some (J.String (str_field item "text"))) ]
      | "input_image" ->
          J.obj
            [ ("type", J.some (J.String "inputImage"));
              ( "imageUrl",
                J.some (J.String (str_field item "image_url")) ) ]
      | "input_audio" ->
          J.obj
            [ ("type", J.some (J.String "inputAudio"));
              ( "audioUrl",
                J.some (J.String (str_field item "audio_url")) ) ]
      | _ -> M.camelize_json item)
    items
type builder = {
  (* Retain the builder representation so late completions can
     reuse each finished turn's item index without adding it to the
     public Turn type. *)
  mutable turns : pending_turn list;
  mutable current_turn : pending_turn option;
  mutable next_item_index : int64;
  mutable current_rollout_index : int;
  mutable next_rollout_index : int;
  mutable active_change_set : thread_history_change_set option;
  new_turn_id : unit -> string;
  new_item_id : unit -> string;
  warn_dropped_item : item_id:string -> turn_id:string -> unit;
}
let builder_new ~new_turn_id ~new_item_id ~warn_dropped_item =
  { turns = [];
    current_turn = None;
    next_item_index = 1L;
    current_rollout_index = 0;
    next_rollout_index = 0;
    active_change_set = None;
    new_turn_id;
    new_item_id;
    warn_dropped_item }
let builder_default = builder_new
let builder_reset builder =
  builder.turns <- [];
  builder.current_turn <- None;
  builder.next_item_index <- 1L;
  builder.current_rollout_index <- 0;
  builder.next_rollout_index <- 0;
  builder.active_change_set <- None
let finish_current_turn builder =
  match builder.current_turn with
  | None -> ()
  | Some turn ->
      builder.current_turn <- None;
      if
        turn.items = [] && not turn.opened_explicitly
        && not turn.saw_compaction
      then ()
      else builder.turns <- builder.turns @ [ turn ]
let builder_finish builder =
  finish_current_turn builder;
  List.map turn_of_pending_turn builder.turns
(* Snapshots active turn metadata without cloning its items. Falls
   back to the last finished turn when no turn is open. *)
let last_turn builder =
  match List.rev builder.turns with turn :: _ -> Some turn | [] -> None
let active_turn_metadata_snapshot builder =
  let turn =
    match builder.current_turn with
    | Some _ as current -> current
    | None -> last_turn builder
  in
  Option.map turn_metadata_of_pending_turn turn
(* Returns the id of the active turn without materializing its
   items. *)
let active_turn_id builder =
  match builder.current_turn with
  | Some turn -> Some turn.id
  | None -> Option.map (fun turn -> turn.id) (last_turn builder)
let turn_snapshot builder turn_id =
  let current =
    match builder.current_turn with
    | Some turn when turn.id = turn_id -> Some turn
    | _ -> None
  in
  let found =
    match current with
    | Some _ as turn -> turn
    | None -> List.find_opt (fun turn -> turn.id = turn_id) builder.turns
  in
  Option.map turn_of_pending_turn found
(* Returns the index of the active turn snapshot within the
   finished turn list. When a turn is still open, this is the index
   it will occupy after finish. When no turn is open, it is the
   index of the last finished turn. *)
let active_turn_position builder =
  if builder.current_turn <> None then Some (List.length builder.turns)
  else if builder.turns = [] then None
  else Some (List.length builder.turns - 1)
let active_turn_id_if_explicit builder =
  match builder.current_turn with
  | Some turn when turn.opened_explicitly -> Some turn.id
  | _ -> None
let active_turn_start_index builder =
  Option.map (fun turn -> turn.rollout_start_index) builder.current_turn
let is_tracking_changes builder = builder.active_change_set <> None
let record_changed_item builder turn_id item =
  match builder.active_change_set with
  | Some change_set ->
      builder.active_change_set <-
        Some
          { change_set with
            changed_items =
              change_set.changed_items
              @ [ { change_turn_id = turn_id;
                    item = M.thread_item_json item None None } ] }
  | None -> ()
let record_changed_turn builder metadata =
  match builder.active_change_set with
  | Some change_set ->
      builder.active_change_set <-
        Some
          { change_set with
            changed_turns = change_set.changed_turns @ [ metadata ] }
  | None -> ()
let record_changed_pending_turn builder turn =
  if is_tracking_changes builder then
    record_changed_turn builder (turn_metadata_of_pending_turn turn)
let record_removed_turn_ids builder removed_turn_ids =
  match builder.active_change_set with
  | Some change_set ->
      builder.active_change_set <-
        Some
          { change_set with
            removed_turn_ids =
              change_set.removed_turn_ids @ removed_turn_ids }
  | None -> ()
let new_turn builder id =
  let has_generated_id = id = None in
  let id =
    match id with
    | Some id -> id
    | None ->
        if builder.next_rollout_index = 0 then builder.new_turn_id ()
        else Printf.sprintf "rollout-%d" builder.current_rollout_index
  in
  { id;
    has_generated_id;
    root_turn_id = None;
    client_turn_id = None;
    items = [];
    item_index = turn_item_index_default ();
    item_times = Hashtbl.create 16;
    error = None;
    status = "completed";
    started_at = None;
    completed_at = None;
    duration_ms = None;
    opened_explicitly = false;
    saw_compaction = false;
    rollout_start_index = builder.current_rollout_index }
let ensure_turn builder =
  (match builder.current_turn with
   | Some _ -> ()
   | None ->
       let turn = new_turn builder None in
       record_changed_pending_turn builder turn;
       builder.current_turn <- Some turn);
  match builder.current_turn with
  | Some turn -> turn
  | None -> failwith "current turn must exist after initialization"
let push_item_in_current_turn builder item =
  let tracking_changes = is_tracking_changes builder in
  let turn = ensure_turn builder in
  let changed_item =
    if tracking_changes then Some (turn.id, item) else None
  in
  turn.items <- turn_item_index_push turn.item_index turn.items item;
  match changed_item with
  | Some (turn_id, item) -> record_changed_item builder turn_id item
  | None -> ()
let turn_mut builder turn_id =
  match builder.current_turn with
  | Some turn when turn.id = turn_id -> Some turn
  | _ -> List.find_opt (fun turn -> turn.id = turn_id) builder.turns
let upsert_item builder turn_id item times =
  let tracking_changes = is_tracking_changes builder in
  let turn =
    match turn_id with
    | Some turn_id -> (
        match turn_mut builder turn_id with
        | Some turn -> Some turn
        | None ->
            builder.warn_dropped_item ~item_id:(payload_id item)
              ~turn_id;
            None)
    | None -> Some (ensure_turn builder)
  in
  match turn with
  | None -> ()
  | Some turn ->
      pending_turn_record_item_times turn (payload_id item) times;
      let items, item =
        turn_item_index_upsert turn.item_index turn.items item
      in
      turn.items <- items;
      if tracking_changes then record_changed_item builder turn.id item
let upsert_item_in_turn_id builder turn_id item =
  upsert_item builder (Some turn_id) item item_times_default
let upsert_item_in_current_turn builder item =
  upsert_item builder None item item_times_default
let next_item_id builder =
  let id = Printf.sprintf "item-%Ld" builder.next_item_index in
  builder.next_item_index <- Int64.succ builder.next_item_index;
  id
let collect_changes builder handle =
  builder.active_change_set <- Some change_set_default;
  handle builder;
  let changes =
    Option.value builder.active_change_set ~default:change_set_default
  in
  builder.active_change_set <- None;
  (* Canonical events can record times after updating the payload.
     Publish the same lifecycle times a turn snapshot would return
     after this event. *)
  let changed_items =
    List.map
      (fun change ->
        let times =
          Option.bind (turn_mut builder change.change_turn_id)
            (fun turn ->
              Hashtbl.find_opt turn.item_times (payload_id change.item))
        in
        match times with
        | Some times ->
            { change with
              item =
                M.thread_item_json
                  (change.item |> fun j -> remove_field j "startedAtMs"
                   |> fun j -> remove_field j "completedAtMs")
                  times.started_at_ms times.completed_at_ms }
        | None -> change)
      changes.changed_items
  in
  { changes with changed_items }
let opt_string_list payload key =
  match J.find key payload with
  | Some (J.Array xs) -> Some (List.filter_map J.as_string xs)
  | _ -> None
let opt_json_list payload key =
  match J.find key payload with
  | Some (J.Array xs) -> Some xs
  | _ -> None
let detail_at details index =
  match List.nth_opt details index with
  | Some (J.Null) | None -> None
  | Some detail -> Some detail
(* UserMessageEvent::has_complete_image_order: image_order accounts
   for every split image reference exactly once. *)
let has_complete_image_order payload =
  let order = J.string_list payload "image_order" in
  if order = [] then false
  else
    let inline_count =
      List.length (List.filter (fun kind -> kind = "inline") order)
    in
    let file_count =
      List.length (List.filter (fun kind -> kind = "file") order)
    in
    inline_count
    = (match opt_string_list payload "images" with
       | Some images -> List.length images
       | None -> 0)
    && file_count
       = (match opt_string_list payload "file_ids" with
          | Some file_ids -> List.length file_ids
          | None -> 0)
(* UserMessageEvent::has_complete_audio_order: as above, and every
   audio reference must be a file reference. *)
let has_complete_audio_order payload =
  let order = J.string_list payload "audio_order" in
  if order = [] then false
  else
    let inline_count =
      List.length (List.filter (fun kind -> kind = "inline") order)
    in
    let file_count =
      List.length (List.filter (fun kind -> kind = "file") order)
    in
    inline_count
    = (match opt_string_list payload "audio" with
       | Some audio -> List.length audio
       | None -> 0)
    && file_count
       = (match opt_json_list payload "audio_references" with
          | Some references -> List.length references
          | None -> 0)
    && (match opt_json_list payload "audio_references" with
        | None -> true
        | Some references ->
            (* AudioReference is untagged: File is {file_id}. *)
            List.for_all
              (fun reference -> J.find "file_id" reference <> None)
              references)
let user_input_text payload =
  J.obj
    [ ("type", J.some (J.String "text"));
      ("text", J.some (J.String (str_field payload "message")));
      ( "textElements",
        J.some
          (J.Array
             (List.map M.camelize_json
                (J.array_or payload "text_elements"))) ) ]
(* UserInput::Image/Audio flatten their untagged reference:
   {type:image,url|fileId,detail} / {type:audio,url|fileId}. *)
let user_input_image reference detail =
  J.obj
    ([ ("type", J.some (J.String "image")) ]
    @ reference
    @ [ ("detail", J.some (opt_json detail)) ])
let image_reference_inline url = [ ("url", J.some (J.String url)) ]
let image_reference_file file_id =
  [ ("fileId", J.some (J.String file_id)) ]
let user_input_audio_url url =
  J.obj
    [ ("type", J.some (J.String "audio"));
      ("url", J.some (J.String url)) ]
let user_input_audio_reference reference =
  match J.opt_string reference "file_id" with
  | Some file_id ->
      J.obj
        [ ("type", J.some (J.String "audio"));
          ("fileId", J.some (J.String file_id)) ]
  | None -> user_input_audio_url (str_field reference "audio_url")
let build_user_inputs payload =
  let content = ref [] in
  let push item = content := !content @ [ item ] in
  if
    J.array_or payload "text_elements" <> []
    || trim (str_field payload "message") <> ""
  then push (user_input_text payload);
  let complete_image_order = has_complete_image_order payload in
  if complete_image_order then begin
    let inline_index = ref 0 in
    let file_index = ref 0 in
    List.iter
      (fun image_kind ->
        match image_kind with
        | "inline" -> (
            match
              Option.bind (opt_string_list payload "images")
                (fun images -> List.nth_opt images !inline_index)
            with
            | None -> ()
            | Some image ->
                let detail =
                  detail_at (J.array_or payload "image_details")
                    !inline_index
                in
                incr inline_index;
                push
                  (user_input_image (image_reference_inline image) detail))
        | "file" -> (
            match
              Option.bind (opt_string_list payload "file_ids")
                (fun file_ids -> List.nth_opt file_ids !file_index)
            with
            | None -> ()
            | Some file_id ->
                let detail =
                  detail_at (J.array_or payload "file_id_details")
                    !file_index
                in
                incr file_index;
                push
                  (user_input_image (image_reference_file file_id) detail))
        | _ -> ())
      (J.string_list payload "image_order")
  end
  else
    (match opt_string_list payload "images" with
     | Some images ->
         List.iteri
           (fun idx image ->
             push
               (user_input_image (image_reference_inline image)
                  (detail_at (J.array_or payload "image_details") idx)))
           images
     | None -> ());
  if not complete_image_order then
    (match opt_string_list payload "file_ids" with
     | Some file_ids ->
         List.iteri
           (fun idx file_id ->
             push
               (user_input_image (image_reference_file file_id)
                  (detail_at (J.array_or payload "file_id_details") idx)))
           file_ids
     | None -> ());
  List.iteri
    (fun idx path ->
      push
        (J.obj
           [ ("type", J.some (J.String "localImage"));
             ("path", J.some (J.String path));
             ( "detail",
               J.some
                 (opt_json
                    (detail_at
                       (J.array_or payload "local_image_details")
                       idx)) ) ]))
    (J.string_list payload "local_images");
  if has_complete_audio_order payload then begin
    let inline_index = ref 0 in
    let file_index = ref 0 in
    List.iter
      (fun audio_kind ->
        match audio_kind with
        | "inline" -> (
            match
              Option.bind (opt_string_list payload "audio")
                (fun audio -> List.nth_opt audio !inline_index)
            with
            | None -> ()
            | Some url ->
                incr inline_index;
                push (user_input_audio_url url))
        | "file" -> (
            match
              Option.bind (opt_json_list payload "audio_references")
                (fun references -> List.nth_opt references !file_index)
            with
            | None -> ()
            | Some audio ->
                incr file_index;
                push (user_input_audio_reference audio))
        | _ -> ())
      (J.string_list payload "audio_order")
  end
  else
    (match opt_json_list payload "audio_references" with
     | Some references ->
         List.iter
           (fun audio -> push (user_input_audio_reference audio))
           references
     | None -> (
         match opt_string_list payload "audio" with
         | Some urls ->
             List.iter (fun url -> push (user_input_audio_url url)) urls
         | None -> ()));
  List.iter
    (fun path ->
      push
        (J.obj
           [ ("type", J.some (J.String "localAudio"));
             ("path", J.some (J.String path)) ]))
    (J.string_list payload "local_audio");
  !content
let handle_response_item builder item =
  if str_field item "type" <> "message" then ()
  else if str_field item "role" <> "user" then ()
  else
    match
      parse_hook_prompt_message ~new_item_id:builder.new_item_id
        (J.opt_string item "id")
        (J.array_or item "content")
    with
    | None -> ()
    | Some hook_prompt -> push_item_in_current_turn builder hook_prompt
let handle_user_message builder payload =
  (* User messages should stay in explicitly opened turns. For
     backward compatibility with older streams that did not open
     turns explicitly, close any implicit/inactive turn and start a
     fresh one for this input. *)
  (match builder.current_turn with
   | Some turn
     when (not turn.opened_explicitly)
          && not (turn.saw_compaction && turn.items = []) ->
       finish_current_turn builder
   | _ -> ());
  let id = next_item_id builder in
  let content = build_user_inputs payload in
  push_item_in_current_turn builder
    (J.obj
       [ ("type", J.some (J.String "userMessage"));
         ("id", J.some (J.String id));
         ("clientId", J.some (opt_json (J.find "client_id" payload)));
         ("content", J.some (J.Array content)) ])
let handle_agent_message builder payload =
  if str_field payload "message" = "" then ()
  else begin
    let legacy_id = next_item_id builder in
    let moderation =
      match J.find "moderation" payload with
      | None | Some J.Null -> None
      | Some decision -> Some decision
    in
    let id =
      match moderation with
      | Some decision -> str_field decision "item_id"
      | None -> legacy_id
    in
    push_item_in_current_turn builder
      (J.obj
         [ ("type", J.some (J.String "agentMessage"));
           ( "moderation",
             J.some
               (match moderation with
                | None -> J.Null
                | Some decision ->
                    J.obj
                      [ ( "promptWellbeingResults",
                          J.some
                            (opt_json
                               (J.find "prompt_wellbeing_results"
                                  decision)) );
                        ( "moderated",
                          J.some
                            (opt_json (J.find "moderated" decision)) );
                        ( "display",
                          J.some
                            (opt_json (J.find "display" decision)) ) ])
           );
           ("id", J.some (J.String id));
           ("text", J.some (J.String (str_field payload "message")));
           ("phase", J.some (opt_json (J.find "phase" payload)));
           ( "memoryCitation",
             J.some
               (match J.find "memory_citation" payload with
                | None | Some J.Null -> J.Null
                | Some citation -> M.camelize_json citation) );
           ("delivery", J.some (opt_json (J.find "delivery" payload)));
           ( "questions",
             J.some
               (match J.find "questions" payload with
                | None | Some J.Null -> J.Null
                | Some questions -> M.camelize_json questions) );
           ( "fileEnvironment",
             J.some
               (match J.find "file_environment" payload with
                | None | Some J.Null -> J.Null
                | Some environment -> M.camelize_json environment) )
         ])
  end
let append_to_last_reasoning builder field text =
  (* If the last item is a reasoning item, add the new text to the
     named list. Returns true when an existing item absorbed it. *)
  let tracking_changes = is_tracking_changes builder in
  let turn = ensure_turn builder in
  match List.rev turn.items with
  | last :: _ when str_field last "type" = "reasoning" ->
      let updated =
        set_field last field
          (J.Array (J.array_or last field @ [ J.String text ]))
      in
      turn.items <-
        List.mapi
          (fun i item ->
            if i = List.length turn.items - 1 then updated else item)
          turn.items;
      if tracking_changes then
        record_changed_item builder turn.id updated;
      true
  | _ -> false
let handle_agent_reasoning builder payload =
  if str_field payload "text" = "" then ()
  else if
    append_to_last_reasoning builder "summary" (str_field payload "text")
  then ()
  else begin
    let id = next_item_id builder in
    push_item_in_current_turn builder
      (J.obj
         [ ("type", J.some (J.String "reasoning"));
           ("id", J.some (J.String id));
           ( "summary",
             J.some (J.Array [ J.String (str_field payload "text") ]) );
           ("content", J.some (J.Array [])) ])
  end
let handle_agent_reasoning_raw_content builder payload =
  if str_field payload "text" = "" then ()
  else if
    append_to_last_reasoning builder "content" (str_field payload "text")
  then ()
  else begin
    let id = next_item_id builder in
    push_item_in_current_turn builder
      (J.obj
         [ ("type", J.some (J.String "reasoning"));
           ("id", J.some (J.String id));
           ("summary", J.some (J.Array []));
           ( "content",
             J.some (J.Array [ J.String (str_field payload "text") ]) ) ])
  end
let record_item_times builder turn_id item started_at_ms completed_at_ms =
  (* The compatibility events for these items assign synthetic IDs.
     A matching ID string alone cannot establish that a timestamp
     belongs to that item. *)
  if not (has_idless_legacy_copy item) then
    match turn_mut builder turn_id with
    | Some turn ->
        pending_turn_record_item_times turn (str_field item "id")
          { started_at_ms; completed_at_ms }
    | None -> ()
let upsert_review_mode_item builder turn_id item =
  match turn_id with
  | None -> upsert_item_in_current_turn builder item
  | Some turn_id ->
      let current_turn_matches =
        match builder.current_turn with
        | Some turn -> turn.id = turn_id
        | None -> false
      in
      if
        (not current_turn_matches)
        && not (List.exists (fun turn -> turn.id = turn_id) builder.turns)
      then begin
        finish_current_turn builder;
        let turn = new_turn builder (Some turn_id) in
        record_changed_pending_turn builder turn;
        builder.current_turn <- Some turn
      end;
      upsert_item_in_turn_id builder turn_id item
let handle_materialized_item_lifecycle builder turn_id item =
  let ty =
    match str_field item "type" with
    | "" -> (
        (* ExtensionItem canonical wire is the flattened
           kind-tagged envelope, with no type field. *)
        match J.opt_string item "kind" with
        | Some ("image_gen.generation" | "clock.sleep" | "web.search") ->
            "Extension"
        | _ -> "")
    | ty -> ty
  in
  let is_review_mode_item =
    ty = "EnteredReviewMode" || ty = "ExitedReviewMode"
  in
  let should_upsert =
    match ty with
    | "Plan" -> str_field item "text" <> ""
    | "HookPrompt" | "FunctionCallOutput" | "FileChange"
    | "CommandExecution" | "DynamicToolCall"
    | "CollabAgentToolCall" | "SubAgentActivity" | "Extension"
    | "EnteredReviewMode" | "ExitedReviewMode" ->
        true
    | "ImageView" -> J.find "environment_id" item <> None
    | "UserMessage" | "AgentMessage" | "Reasoning" | "WebSearch"
    | "ImageGeneration" | "McpToolCall" | "ContextCompaction" ->
        false
    | _ -> false
  in
  if should_upsert then begin
    let payload = M.thread_item_payload_of_turn_item item in
    if is_review_mode_item then
      upsert_review_mode_item builder (Some turn_id) payload
    else upsert_item_in_turn_id builder turn_id payload
  end
let handle_item_started builder payload =
  let item =
    Option.value (J.find "item" payload) ~default:(J.Object [])
  in
  handle_materialized_item_lifecycle builder (str_field payload "turn_id")
    item;
  record_item_times builder (str_field payload "turn_id") item
    (Some (J.int64_or payload "started_at_ms" 0L))
    None
let handle_item_completed builder payload =
  let item =
    Option.value (J.find "item" payload) ~default:(J.Object [])
  in
  handle_materialized_item_lifecycle builder (str_field payload "turn_id")
    item;
  let completed_at_ms = J.int64_or payload "completed_at_ms" 0L in
  record_item_times builder (str_field payload "turn_id") item
    (J.opt_int64 payload "started_at_ms")
    (if completed_at_ms <> 0L then Some completed_at_ms else None)
let web_search_item payload query action results =
  J.obj
    [ ("type", J.some (J.String "webSearch"));
      ("id", J.some (J.String (str_field payload "call_id")));
      ("query", J.some (J.String query));
      ("action", J.some action);
      ("results", J.some results) ]
let handle_web_search_begin builder payload =
  upsert_item_in_current_turn builder
    (web_search_item payload "" J.Null J.Null)
let handle_web_search_end builder payload =
  let action =
    match J.find "action" payload with
    | None | Some J.Null -> J.Null
    | Some action -> M.camelize_json action
  in
  upsert_item_in_current_turn builder
    (web_search_item payload (str_field payload "query") action
       (opt_json (J.find "results" payload)))
let nonempty_turn_id payload =
  let turn_id = str_field payload "turn_id" in
  if turn_id = "" then None else Some turn_id
let handle_exec_command_begin builder payload =
  let item = B.build_command_execution_begin_item payload in
  let times =
    item_times_legacy_start (J.int64_or payload "started_at_ms" 0L)
  in
  upsert_item builder (Some (str_field payload "turn_id")) item times
let handle_exec_command_end builder payload =
  let item = B.build_command_execution_end_item payload in
  (* Command completions can arrive out of order. Unified exec may
     return while a PTY is still running, then emit ExecCommandEnd
     later from a background exit watcher when that process finally
     exits. By then, a newer user turn may already have started.
     Route by event turn_id so replay preserves the original turn
     association. *)
  let times =
    item_times_legacy_completion (J.int64_or payload "completed_at_ms" 0L)
  in
  upsert_item builder (Some (str_field payload "turn_id")) item times
let handle_guardian_assessment builder payload =
  let status =
    match str_field payload "status" with
    | "in_progress" -> Some "inProgress"
    | "denied" | "aborted" -> Some "declined"
    | "timed_out" -> Some "failed"
    (* Approval hands the command back to execution, which supplies
       its completion time. *)
    | "approved" -> None
    | _ -> None
  in
  match status with
  | None -> ()
  | Some status -> (
      match B.build_item_from_guardian_event payload status with
      | None -> ()
      | Some item ->
          let legacy =
            item_times_legacy_start (J.int64_or payload "started_at_ms" 0L)
          in
          upsert_item builder (nonempty_turn_id payload) item
            { legacy with
              completed_at_ms = J.opt_int64 payload "completed_at_ms" })
let handle_apply_patch_approval_request builder payload =
  (* An approval can be the first event in the history for this
     file change. *)
  upsert_item builder (nonempty_turn_id payload)
    (B.build_file_change_approval_request_item payload)
    { started_at_ms = Some (J.int64_or payload "started_at_ms" 0L);
      completed_at_ms = None }
let handle_patch_apply_begin builder payload =
  let item = B.build_file_change_begin_item payload in
  if str_field payload "turn_id" = "" then
    upsert_item_in_current_turn builder item
  else upsert_item_in_turn_id builder (str_field payload "turn_id") item
let handle_patch_apply_end builder payload =
  let item = B.build_file_change_end_item payload in
  if str_field payload "turn_id" = "" then
    upsert_item_in_current_turn builder item
  else upsert_item_in_turn_id builder (str_field payload "turn_id") item
let dynamic_tool_call_item payload status content_items success duration_ms =
  J.obj
    [ ("type", J.some (J.String "dynamicToolCall"));
      ("id", J.some (J.String (str_field payload "call_id")));
      ("namespace", J.some (opt_json (J.find "namespace" payload)));
      ("tool", J.some (J.String (str_field payload "tool")));
      ("arguments", J.some (opt_json (J.find "arguments" payload)));
      ("status", J.some (J.String status));
      ("contentItems", J.some content_items);
      ("success", J.some success);
      ("durationMs", J.some duration_ms) ]
let handle_dynamic_tool_call_request builder payload =
  let item =
    dynamic_tool_call_item payload "inProgress" J.Null J.Null J.Null
  in
  upsert_item builder (nonempty_turn_id payload) item
    (item_times_legacy_start (J.int64_or payload "started_at_ms" 0L))
let handle_dynamic_tool_call_response builder payload =
  let success = J.bool_or payload "success" false in
  let status = if success then "completed" else "failed" in
  let duration_ms =
    match M.duration_ms_opt payload "duration" with
    | None -> J.Null
    | Some ms -> J.int64 ms
  in
  let item =
    dynamic_tool_call_item payload status
      (J.Array
         (convert_dynamic_tool_content_items
            (J.array_or payload "content_items")))
      (J.Bool success) duration_ms
  in
  upsert_item builder (nonempty_turn_id payload) item
    (item_times_legacy_completion (J.int64_or payload "completed_at_ms" 0L))
let mcp_tool_call_item payload status result error duration_ms =
  let invocation =
    Option.value (J.find "invocation" payload) ~default:(J.Object [])
  in
  let app_context =
    match J.opt_string payload "connector_id" with
    | None -> J.Null
    | Some connector_id ->
        J.obj
          [ ("connectorId", J.some (J.String connector_id));
            ("linkId", J.some (opt_json (J.find "link_id" payload)));
            ( "resourceUri",
              J.some (opt_json (J.find "mcp_app_resource_uri" payload)) );
            ("appName", J.some (opt_json (J.find "app_name" payload)));
            ( "actionName",
              J.some (opt_json (J.find "action_name" payload)) ) ]
  in
  J.obj
    [ ("type", J.some (J.String "mcpToolCall"));
      ("id", J.some (J.String (str_field payload "call_id")));
      ("server", J.some (J.String (str_field invocation "server")));
      ( "environmentId",
        J.some (opt_json (J.find "environment_id" invocation)) );
      ("tool", J.some (J.String (str_field invocation "tool")));
      ("status", J.some (J.String status));
      ( "arguments",
        J.some
          (match J.find "arguments" invocation with
           | None -> J.Null
           | Some arguments -> arguments) );
      ("appContext", J.some app_context);
      ( "mcpAppResourceUri",
        match J.find "mcp_app_resource_uri" payload with
        | None | Some J.Null -> None
        | Some uri -> Some uri );
      ("mcpAppUi", J.some (opt_json (J.find "mcp_app_ui" payload)));
      ("pluginId", J.some (opt_json (J.find "plugin_id" payload)));
      ( "readOnlyHint",
        J.some (opt_json (J.find "read_only_hint" payload)) );
      ("result", J.some result);
      ("error", J.some error);
      ("durationMs", J.some duration_ms) ]
let route_by_turn_id builder payload item =
  if str_field payload "turn_id" = "" then
    upsert_item_in_current_turn builder item
  else upsert_item_in_turn_id builder (str_field payload "turn_id") item
let handle_mcp_tool_call_begin builder payload =
  route_by_turn_id builder payload
    (mcp_tool_call_item payload "inProgress" J.Null J.Null J.Null)
let handle_mcp_tool_call_end builder payload =
  let result_json = J.find "result" payload in
  let is_success =
    match result_json with
    | Some (J.Object fields) -> List.mem_assoc "Ok" fields
    | _ -> false
  in
  let status = if is_success then "completed" else "failed" in
  let duration_ms =
    match M.duration_ms_opt payload "duration" with
    | None -> J.Null
    | Some ms -> J.int64 ms
  in
  let result, error =
    match result_json with
    | Some (J.Object [ ("Ok", value) ]) ->
        ( J.obj
            [ ("content", J.some (opt_json (J.find "content" value)));
              ( "structuredContent",
                J.some (opt_json (J.find "structured_content" value)) );
              ("meta", J.some (opt_json (J.find "meta" value))) ],
          J.Null )
    | Some (J.Object [ ("Err", J.String message) ]) ->
        ( J.Null,
          J.obj [ ("message", J.some (J.String message)) ] )
    | _ -> (J.Null, J.Null)
  in
  route_by_turn_id builder payload
    (mcp_tool_call_item payload status result error duration_ms)
let handle_view_image_tool_call builder payload =
  upsert_item_in_current_turn builder
    (M.image_view_payload (str_field payload "call_id")
       (str_field payload "path")
       (J.opt_string payload "environment_id"))
(* GeneratedImageRef is flattened untagged on the item wire
   (fileId | result); savedPath/inputImages/imageMetadata skip
   when absent/empty, savedPathDisplay only appears through
   ThreadItem::new foreign-path handling, and
   imagegenRequestId is serde(skip). *)
let image_generation_item payload status revised_prompt reference
    transparent_background failure saved_path saved_path_uri input_images
    generation_id image_metadata =
  J.obj
    ([ ("type", J.some (J.String "imageGeneration"));
       ("id", J.some (J.String (str_field payload "call_id")));
       ("status", J.some (J.String status));
       ("revisedPrompt", J.some revised_prompt) ]
    @ reference
    @ [ ("transparentBackground", J.some transparent_background);
        ("failure", J.some failure);
        ( "savedPath",
          match saved_path with J.Null -> None | path -> Some path );
        ("savedPathUri", J.some saved_path_uri);
        ( "inputImages",
          match input_images with
          | J.Array [] -> None
          | images -> Some images );
        ("generationId", J.some generation_id);
        ( "imageMetadata",
          match image_metadata with
          | J.Object [] -> None
          | metadata -> Some metadata ) ])
let handle_image_generation_begin builder payload =
  upsert_item_in_current_turn builder
    (image_generation_item payload "" J.Null
       [ ("result", J.some (J.String "")) ]
       J.Null J.Null J.Null J.Null (J.Array []) J.Null (J.Object []))
let handle_image_generation_end builder payload =
  upsert_item_in_current_turn builder
    (image_generation_item payload (str_field payload "status")
       (opt_json (J.find "revised_prompt" payload))
       (match J.find "fileId" payload with
        | Some file_id -> [ ("fileId", J.some file_id) ]
        | None ->
            [ ( "result",
                J.some (opt_json (J.find "result" payload)) ) ])
       (opt_json (J.find "transparent_background" payload))
       (opt_json (J.find "failure" payload))
       (opt_json (J.find "saved_path" payload))
       (opt_json (J.find "saved_path_uri" payload))
       (J.Array
          (List.map M.camelize_json (J.array_or payload "input_images")))
       (opt_json (J.find "generation_id" payload))
       (match J.find "image_metadata" payload with
        | Some metadata -> metadata
        | None -> J.Object []))
(* Collab handlers share Codex_app_server_event_mapping.collab_item;
   prompt/model/reasoningEffort presence follows each upstream arm. *)
let collab_upsert builder payload tool status receivers prompt model
    reasoning_effort agents_states times =
  upsert_item builder None
    (M.collab_item payload tool status receivers prompt model
       reasoning_effort agents_states)
    times
let single_agent_states receiver_id payload =
  J.Object
    [ ( receiver_id,
        M.collab_agent_state_of_core
          (opt_json (J.find "status" payload)) ) ]
let collab_end_status payload =
  if M.agent_status_is_failed (opt_json (J.find "status" payload)) then
    "failed"
  else "completed"
let handle_collab_agent_spawn_begin builder payload =
  collab_upsert builder payload "spawnAgent" "inProgress" []
    (J.find "prompt" payload) (J.find "model" payload)
    (J.find "reasoning_effort" payload) (J.Object [])
    (item_times_legacy_start (J.int64_or payload "started_at_ms" 0L))
let handle_collab_agent_spawn_end builder payload =
  let receiver = J.opt_string payload "new_thread_id" in
  let status =
    if M.agent_status_is_failed (opt_json (J.find "status" payload)) then
      "failed"
    else if receiver <> None then "completed"
    else "failed"
  in
  let receivers, agents_states =
    match receiver with
    | Some receiver_id ->
        ([ receiver_id ], single_agent_states receiver_id payload)
    | None -> ([], J.Object [])
  in
  collab_upsert builder payload "spawnAgent" status receivers
    (J.find "prompt" payload) (J.find "model" payload)
    (J.find "reasoning_effort" payload) agents_states
    (item_times_legacy_completion (J.int64_or payload "completed_at_ms" 0L))
let handle_collab_agent_interaction_begin builder payload =
  collab_upsert builder payload "sendInput" "inProgress"
    [ str_field payload "receiver_thread_id" ]
    (J.find "prompt" payload) None None (J.Object [])
    (item_times_legacy_start (J.int64_or payload "started_at_ms" 0L))
let handle_collab_agent_interaction_end builder payload =
  let receiver_id = str_field payload "receiver_thread_id" in
  collab_upsert builder payload "sendInput" (collab_end_status payload)
    [ receiver_id ] (J.find "prompt" payload) None None
    (single_agent_states receiver_id payload)
    (item_times_legacy_completion (J.int64_or payload "completed_at_ms" 0L))
let handle_sub_agent_activity builder payload =
  upsert_item builder None
    (J.obj
       [ ("type", J.some (J.String "subAgentActivity"));
         ("model", J.some (opt_json (J.find "model" payload)));
         ( "reasoningEffort",
           J.some (opt_json (J.find "reasoning_effort" payload)) );
         ("id", J.some (J.String (str_field payload "event_id")));
         ("kind", J.some (J.String (M.camelize (str_field payload "kind"))));
         ( "agentThreadId",
           J.some (J.String (str_field payload "agent_thread_id")) );
         ("agentPath", J.some (J.String (str_field payload "agent_path"))) ])
    (item_times_legacy_completion (J.int64_or payload "occurred_at_ms" 0L))
let handle_collab_waiting_begin builder payload =
  collab_upsert builder payload "wait" "inProgress"
    (J.string_list payload "receiver_thread_ids")
    None None None (J.Object [])
    (item_times_legacy_start (J.int64_or payload "started_at_ms" 0L))
let handle_collab_waiting_end builder payload =
  (* The compatibility event can omit rejected targets from the
     completed wait: an already-terminal wait item in the current
     turn wins. *)
  let already_terminal =
    match builder.current_turn with
    | None -> false
    | Some turn -> (
        match
          turn_item_index_position turn.item_index turn.items
            (str_field payload "call_id")
        with
        | Some index ->
            let item = List.nth turn.items index in
            str_field item "type" = "collabAgentToolCall"
            && str_field item "tool" = "wait"
            && (str_field item "status" = "completed"
               || str_field item "status" = "failed")
        | None -> false)
  in
  if already_terminal then ()
  else begin
    let statuses =
      match J.find "statuses" payload with
      | Some (J.Object pairs) -> pairs
      | _ -> []
    in
    let status =
      if
        List.exists
          (fun (_, agent_status) -> M.agent_status_is_failed agent_status)
          statuses
      then "failed"
      else "completed"
    in
    let receiver_thread_ids =
      List.sort String.compare (List.map fst statuses)
    in
    let agents_states =
      J.Object
        (List.map
           (fun (id, agent_status) ->
             (id, M.collab_agent_state_of_core agent_status))
           statuses)
    in
    collab_upsert builder payload "wait" status receiver_thread_ids None
      None None agents_states
      (item_times_legacy_completion
         (J.int64_or payload "completed_at_ms" 0L))
  end
let collab_receiver_begin builder payload tool =
  collab_upsert builder payload tool "inProgress"
    [ str_field payload "receiver_thread_id" ]
    None None None (J.Object [])
    (item_times_legacy_start (J.int64_or payload "started_at_ms" 0L))
let collab_receiver_end builder payload tool =
  let receiver_id = str_field payload "receiver_thread_id" in
  collab_upsert builder payload tool (collab_end_status payload)
    [ receiver_id ] None None None
    (single_agent_states receiver_id payload)
    (item_times_legacy_completion (J.int64_or payload "completed_at_ms" 0L))
let handle_collab_close_begin builder payload =
  collab_receiver_begin builder payload "closeAgent"
let handle_collab_close_end builder payload =
  collab_receiver_end builder payload "closeAgent"
let handle_collab_resume_begin builder payload =
  collab_receiver_begin builder payload "resumeAgent"
let handle_collab_resume_end builder payload =
  collab_receiver_end builder payload "resumeAgent"
let handle_context_compacted builder _payload =
  let id = next_item_id builder in
  push_item_in_current_turn builder
    (J.obj
       [ ("type", J.some (J.String "contextCompaction"));
         ("id", J.some (J.String id)) ])
let handle_entered_review_mode builder payload =
  let review =
    Option.value (J.opt_string payload "user_facing_hint")
      ~default:"Review requested."
  in
  let id =
    match J.opt_string payload "item_id" with
    | Some id -> id
    | None -> next_item_id builder
  in
  upsert_review_mode_item builder (J.opt_string payload "turn_id")
    (J.obj
       [ ("type", J.some (J.String "enteredReviewMode"));
         ("id", J.some (J.String id));
         ("review", J.some (J.String review)) ])
let handle_exited_review_mode builder payload =
  let review =
    B.review_output_text
      (match J.find "review_output" payload with
       | None | Some J.Null -> None
       | Some output -> (
           match Payloads.review_output_event_of_json output with
           | Ok event -> Some event
           | Error _ -> None))
  in
  let id =
    match J.opt_string payload "item_id" with
    | Some id -> id
    | None -> next_item_id builder
  in
  upsert_review_mode_item builder (J.opt_string payload "turn_id")
    (J.obj
       [ ("type", J.some (J.String "exitedReviewMode"));
         ("id", J.some (J.String id));
         ("review", J.some (J.String review)) ])
let handle_error builder payload =
  let error_event = Types.error_event_of_json payload in
  if not (Types.error_event_affects_turn_status error_event) then ()
  else begin
    let tracking_changes = is_tracking_changes builder in
    let changed_turn =
      match builder.current_turn with
      | Some turn ->
          turn.status <- "failed";
          turn.error <- Some (Live.turn_error_of_error_event payload);
          if tracking_changes then
            Some (turn_metadata_of_pending_turn turn)
          else None
      | None -> None
    in
    match changed_turn with
    | Some metadata -> record_changed_turn builder metadata
    | None -> ()
  end
let terminal_error payload =
  match J.find "error" payload with
  | None | Some J.Null -> None
  | Some error -> Some (Live.turn_error_of_error_event error)
let handle_turn_aborted builder payload =
  let error = terminal_error payload in
  let apply_abort (turn : pending_turn) =
    turn.status <- "interrupted";
    (match error with Some error -> turn.error <- Some error | None -> ());
    turn.completed_at <- J.opt_int64 payload "completed_at";
    turn.duration_ms <- J.opt_int64 payload "duration_ms";
    turn_metadata_of_pending_turn turn
  in
  let handled =
    match J.opt_string payload "turn_id" with
    | Some turn_id -> (
        (* Prefer an exact ID match so we interrupt the turn
           explicitly targeted by the event. *)
        match builder.current_turn with
        | Some turn when turn.id = turn_id ->
            record_changed_turn builder (apply_abort turn);
            finish_current_turn builder;
            true
        | _ -> (
            match
              List.find_opt (fun turn -> turn.id = turn_id) builder.turns
            with
            | Some turn ->
                record_changed_turn builder (apply_abort turn);
                true
            | None -> false))
    | None -> false
  in
  if not handled then
    (* Fall back only when the abort or the active turn lacks an
       explicit ID. *)
    match builder.current_turn with
    | Some turn
      when J.opt_string payload "turn_id" = None || turn.has_generated_id ->
        record_changed_turn builder (apply_abort turn);
        finish_current_turn builder
    | _ -> ()
let handle_turn_started builder payload =
  finish_current_turn builder;
  let turn =
    new_turn builder (Some (str_field payload "turn_id"))
    |> (fun turn -> pending_turn_with_status turn "inProgress")
    |> (fun turn ->
         pending_turn_with_started_at turn
           (J.opt_int64 payload "started_at"))
    |> pending_turn_opened_explicitly
  in
  turn.root_turn_id <- J.opt_string payload "root_turn_id";
  turn.client_turn_id <- J.opt_string payload "client_turn_id";
  record_changed_pending_turn builder turn;
  builder.current_turn <- Some turn
let handle_turn_complete builder payload =
  let error = terminal_error payload in
  let apply_completion (turn : pending_turn) =
    (match error with
     | Some error ->
         turn.status <- "failed";
         turn.error <- Some error
     | None ->
         if turn.status = "completed" || turn.status = "inProgress" then
           turn.status <- "completed");
    turn.completed_at <- J.opt_int64 payload "completed_at";
    turn.duration_ms <- J.opt_int64 payload "duration_ms";
    turn_metadata_of_pending_turn turn
  in
  let turn_id = str_field payload "turn_id" in
  (* Prefer an exact ID match from the active turn and then close
     it. *)
  match builder.current_turn with
  | Some turn when turn.id = turn_id ->
      record_changed_turn builder (apply_completion turn);
      finish_current_turn builder
  | _ -> (
      match List.find_opt (fun turn -> turn.id = turn_id) builder.turns with
      | Some turn -> record_changed_turn builder (apply_completion turn)
      | None -> (
          (* If the completion event cannot be matched, apply it to
             the active turn. *)
          match builder.current_turn with
          | Some turn ->
              record_changed_turn builder (apply_completion turn);
              finish_current_turn builder
          | None -> ()))
(* Marks the current turn as containing a persisted compaction
   marker. This keeps compaction-only legacy turns from being
   dropped by finish_current_turn when they have no renderable
   items and were not explicitly opened. *)
let handle_compacted builder _payload =
  (ensure_turn builder).saw_compaction <- true
let handle_thread_rollback builder payload =
  finish_current_turn builder;
  let num_turns = J.int64_or payload "num_turns" 0L in
  let total = List.length builder.turns in
  let n =
    if num_turns < 0L then max_int
    else if num_turns > Int64.of_int max_int then max_int
    else Int64.to_int num_turns
  in
  let removed_turn_ids =
    if n >= total then List.map (fun turn -> turn.id) builder.turns
    else if n = 0 then []
    else
      List.filteri (fun i _ -> i >= total - n) builder.turns
      |> List.map (fun turn -> turn.id)
  in
  record_removed_turn_ids builder removed_turn_ids;
  if n >= total then builder.turns <- []
  else
    builder.turns <-
      List.filteri (fun i _ -> i < total - n) builder.turns;
  let item_count =
    List.fold_left (fun acc turn -> acc + List.length turn.items) 0
      builder.turns
  in
  builder.next_item_index <- Int64.of_int (item_count + 1)
(* Handles all EventMsg variants that can be persisted in a legacy
   rollout file. See persisted_rollout_item in
   codex-rs/rollout/src/policy.rs. *)
let handle_event builder event =
  match str_field event "type" with
  | "user_message" -> handle_user_message builder event
  | "agent_message" -> handle_agent_message builder event
  | "agent_reasoning" -> handle_agent_reasoning builder event
  | "agent_reasoning_raw_content" ->
      handle_agent_reasoning_raw_content builder event
  | "web_search_begin" -> handle_web_search_begin builder event
  | "web_search_end" -> handle_web_search_end builder event
  | "exec_command_begin" -> handle_exec_command_begin builder event
  | "exec_command_end" -> handle_exec_command_end builder event
  | "guardian_assessment" -> handle_guardian_assessment builder event
  | "apply_patch_approval_request" ->
      handle_apply_patch_approval_request builder event
  | "patch_apply_begin" -> handle_patch_apply_begin builder event
  | "patch_apply_end" -> handle_patch_apply_end builder event
  | "dynamic_tool_call_request" ->
      handle_dynamic_tool_call_request builder event
  | "dynamic_tool_call_response" ->
      handle_dynamic_tool_call_response builder event
  | "mcp_tool_call_begin" -> handle_mcp_tool_call_begin builder event
  | "mcp_tool_call_end" -> handle_mcp_tool_call_end builder event
  | "view_image_tool_call" -> handle_view_image_tool_call builder event
  | "image_generation_begin" -> handle_image_generation_begin builder event
  | "image_generation_end" -> handle_image_generation_end builder event
  | "collab_agent_spawn_begin" ->
      handle_collab_agent_spawn_begin builder event
  | "collab_agent_spawn_end" -> handle_collab_agent_spawn_end builder event
  | "collab_agent_interaction_begin" ->
      handle_collab_agent_interaction_begin builder event
  | "collab_agent_interaction_end" ->
      handle_collab_agent_interaction_end builder event
  | "sub_agent_activity" -> handle_sub_agent_activity builder event
  | "collab_waiting_begin" -> handle_collab_waiting_begin builder event
  | "collab_waiting_end" -> handle_collab_waiting_end builder event
  | "collab_close_begin" -> handle_collab_close_begin builder event
  | "collab_close_end" -> handle_collab_close_end builder event
  | "collab_resume_begin" -> handle_collab_resume_begin builder event
  | "collab_resume_end" -> handle_collab_resume_end builder event
  | "context_compacted" -> handle_context_compacted builder event
  | "entered_review_mode" -> handle_entered_review_mode builder event
  | "exited_review_mode" -> handle_exited_review_mode builder event
  | "item_started" -> handle_item_started builder event
  | "item_completed" -> handle_item_completed builder event
  | "hook_started" | "hook_completed" -> ()
  | "error" -> handle_error builder event
  | "token_count" -> ()
  | "thread_rolled_back" -> handle_thread_rollback builder event
  | "turn_aborted" -> handle_turn_aborted builder event
  | "task_started" | "turn_started" -> handle_turn_started builder event
  | "task_complete" | "turn_complete" -> handle_turn_complete builder event
  | _ -> ()
let handle_rollout_item builder item =
  builder.current_rollout_index <- builder.next_rollout_index;
  builder.next_rollout_index <- builder.next_rollout_index + 1;
  let payload =
    Option.value (J.find "payload" item) ~default:(J.Object [])
  in
  match str_field item "type" with
  | "event_msg" -> handle_event builder payload
  | "compacted" -> handle_compacted builder payload
  | "response_item" -> handle_response_item builder payload
  | "inter_agent_communication" | "inter_agent_communication_metadata"
  | "turn_context" | "token_usage_record" | "world_state"
  | "realtime_item" | "retained_context" | "security_risk_score"
  | "dynamic_tools_updated" | "session_meta" ->
      ()
  | _ -> ()
(* Handles one event and returns the materialized items or turn
   metadata changed by that event. *)
let handle_event_with_changes builder event =
  collect_changes builder (fun builder -> handle_event builder event)
(* Handles a rollout item and returns the materialized items or
   turn metadata changed by that one append. *)
let handle_rollout_item_with_changes builder item =
  collect_changes builder (fun builder ->
      handle_rollout_item builder item)
(* Handles rollout items in order and returns a coalesced
   end-of-batch change set. Multiple changes to the same item or
   turn are deduplicated so only the latest snapshot is emitted. *)
let handle_rollout_items_with_changes builder items =
  let accumulator = change_accumulator_default () in
  List.iter
    (fun item ->
      accumulator_push accumulator
        (handle_rollout_item_with_changes builder item))
    items;
  accumulator_finish accumulator
(* Convert persisted RolloutItem entries into a sequence of Turn
   values. When available, this uses TurnContext.turn_id as the
   canonical turn id so resumed/rebuilt thread history preserves
   the original turn identifiers. *)
let build_turns_from_rollout_items ~new_turn_id ~new_item_id
    ~warn_dropped_item items =
  let builder =
    builder_new ~new_turn_id ~new_item_id ~warn_dropped_item
  in
  List.iter (handle_rollout_item builder) items;
  builder_finish builder

(* Fix round 4: production defaults for the injected id
   generators. Upstream mints Uuid::now_v7 for the first-turn
   id and hook-prompt item ids (thread_history.rs); the
   injected forms above stay for deterministic tests. *)
let build_turns_from_rollout_items_default items =
  build_turns_from_rollout_items
    ~new_turn_id:Codex_ids.new_uuid_v7
    ~new_item_id:Codex_ids.new_uuid_v7
    ~warn_dropped_item:(fun ~item_id:_ ~turn_id:_ -> ())
    items

let builder_new_default () =
  builder_new ~new_turn_id:Codex_ids.new_uuid_v7
    ~new_item_id:Codex_ids.new_uuid_v7
    ~warn_dropped_item:(fun ~item_id:_ ~turn_id:_ -> ())
