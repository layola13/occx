(* Completeness deepening round 19 (appserver line): executable
   1:1 transcription of the ThreadHistoryBuilder state machine in
   app-server-protocol/src/protocol/thread_history.rs (1,974 lines,
   openai/codex 52baeae), which round 15 covered only as decision
   predicates.  Here the builder itself runs: pending/finished
   turns, item upsert with the lazy TurnItemIndex, first-wins item
   times, change-set recording and batch coalescing, every legacy
   event handler's routing/status/time rules, rollback reseeding,
   and build_user_inputs ordering.  Item payloads are carried as
   (id, kind, text, status, fields) so the state transitions are
   exact without re-transcribing the v2 item types.  ococ overlap
   registered only; no ococ code linked. *)

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/thread_history.rs", 1974) ]

(* ---------- item payloads ---------- *)

type item = {
  id : string;
  kind : string;
  text : string;
  status : string;
  summary : string list;
  content : string list;
  fields : (string * string) list;
}

let make_item ~id ~kind ?(text = "") ?(status = "") ?(summary = [])
    ?(content = []) ?(fields = []) () =
  { id; kind; text; status; summary; content; fields }

let field item name = List.assoc_opt name item.fields

(* ---------- item times ---------- *)

type item_times = { started_at_ms : int option; completed_at_ms : int option }

let no_times = { started_at_ms = None; completed_at_ms = None }

(* Legacy events deserialize an omitted timestamp as zero; leave the
   item untimed rather than showing 1970. *)
let legacy_start started_at_ms =
  { no_times with
    started_at_ms = (if started_at_ms <> 0 then Some started_at_ms else None) }

let legacy_completion completed_at_ms =
  { no_times with
    completed_at_ms =
      (if completed_at_ms <> 0 then Some completed_at_ms else None) }

type timed_item = {
  payload : item;
  started_at_ms : int option;
  completed_at_ms : int option;
}

(* ---------- change sets ---------- *)

type turn_metadata = {
  turn_id : string;
  root_turn_id : string option;
  client_turn_id : string option;
  status : string;
  error : string option;
  started_at : int option;
  completed_at : int option;
  duration_ms : int option;
}

type item_change = { change_turn_id : string; change_item : timed_item }

type change_set = {
  changed_items : item_change list;
  changed_turns : turn_metadata list;
  removed_turn_ids : string list;
}

let empty_change_set =
  { changed_items = []; changed_turns = []; removed_turn_ids = [] }

let change_set_is_empty cs =
  cs.changed_items = [] && cs.changed_turns = [] && cs.removed_turn_ids = []

(* Metadata -> wire turn: items not loaded, view NotLoaded. *)
let metadata_items_view = "notLoaded"
let pending_turn_items_view = "full"

(* ---------- TurnItemIndex ---------- *)

let turn_item_index_threshold = 32

(* Lazily indexes a turn's items at >= 32 items.  Replacements keep
   id and position; duplicate ids resolve to their first occurrence;
   the index stays with its turn across completion and rollback. *)
type item_index = { mutable positions : (string, int) Hashtbl.t option }

let item_index_new () = { positions = None }

let index_push index items item =
  (match index.positions with
   | Some positions ->
       if not (Hashtbl.mem positions item.id) then
         Hashtbl.replace positions item.id (List.length items)
   | None -> ());
  items @ [ item ]

let index_lookup index items id =
  match index.positions with
  | Some positions -> Hashtbl.find_opt positions id
  | None ->
      let rec loop i = function
        | [] -> None
        | item :: rest -> if item.id = id then Some i else loop (i + 1) rest
      in
      loop 0 items

let index_position index items id =
  (if index.positions = None && List.length items >= turn_item_index_threshold
   then
     let positions = Hashtbl.create (List.length items) in
     List.iteri
       (fun i item ->
         if not (Hashtbl.mem positions item.id) then
           Hashtbl.replace positions item.id i)
       items;
     index.positions <- Some positions);
  index_lookup index items id

(* Removing shifts later positions; rebuild only on the next lookup,
   and only when something was actually removed. *)
let index_remove index items id =
  let kept = List.filter (fun item -> item.id <> id) items in
  if List.length kept <> List.length items then index.positions <- None;
  kept

let index_upsert index items item =
  match index_position index items item.id with
  | Some pos ->
      ( List.mapi (fun i existing -> if i = pos then item else existing) items,
        item )
  | None -> (index_push index items item, item)

(* ---------- pending turns / builder ---------- *)

type pending_turn = {
  turn_id : string;
  has_generated_id : bool;
  mutable root_turn_id : string option;
  mutable client_turn_id : string option;
  mutable items : item list;
  item_index : item_index;
  item_times : (string, item_times) Hashtbl.t;
  mutable error : string option;
  mutable status : string;
  mutable started_at : int option;
  mutable completed_at : int option;
  mutable duration_ms : int option;
  mutable opened_explicitly : bool;
  mutable saw_compaction : bool;
  rollout_start_index : int;
}

type builder = {
  mutable turns : pending_turn list;
  mutable current_turn : pending_turn option;
  mutable next_item_index : int;
  mutable current_rollout_index : int;
  mutable next_rollout_index : int;
  mutable active_change_set : change_set option;
  mutable warnings : string list;
  uuid_gen : unit -> string;
}

let builder_new ?(uuid_gen = fun () -> "uuid-v7") () =
  {
    turns = [];
    current_turn = None;
    next_item_index = 1;
    current_rollout_index = 0;
    next_rollout_index = 0;
    active_change_set = None;
    warnings = [];
    uuid_gen;
  }

let builder_reset builder =
  let fresh = builder_new ~uuid_gen:builder.uuid_gen () in
  builder.turns <- fresh.turns;
  builder.current_turn <- None;
  builder.next_item_index <- 1;
  builder.current_rollout_index <- 0;
  builder.next_rollout_index <- 0;
  builder.active_change_set <- None;
  builder.warnings <- []

let metadata_of_pending (turn : pending_turn) : turn_metadata =
  {
    turn_id = turn.turn_id;
    root_turn_id = turn.root_turn_id;
    client_turn_id = turn.client_turn_id;
    status = turn.status;
    error = turn.error;
    started_at = turn.started_at;
    completed_at = turn.completed_at;
    duration_ms = turn.duration_ms;
  }

let history_items_with_times (turn : pending_turn) : timed_item list =
  List.map
    (fun payload ->
      let times = Hashtbl.find_opt turn.item_times payload.id in
      {
        payload;
        started_at_ms =
          Option.bind times (fun t -> t.started_at_ms);
        completed_at_ms =
          Option.bind times (fun t -> t.completed_at_ms);
      })
    turn.items

type finished_turn = { metadata : turn_metadata; items : timed_item list }

let turn_of_pending turn =
  { metadata = metadata_of_pending turn; items = history_items_with_times turn }

(* Each lifecycle part fills in only what has not been observed yet;
   an all-None record is not stored at all. *)
let record_item_times_on_turn turn item_id (times : item_times) =
  if times.started_at_ms <> None || times.completed_at_ms <> None then
    let recorded =
      Option.value (Hashtbl.find_opt turn.item_times item_id) ~default:no_times
    in
    Hashtbl.replace turn.item_times item_id
      {
        started_at_ms =
          (match recorded.started_at_ms with
           | Some _ as kept -> kept
           | None -> times.started_at_ms);
        completed_at_ms =
          (match recorded.completed_at_ms with
           | Some _ as kept -> kept
           | None -> times.completed_at_ms);
      }

let is_tracking_changes builder = builder.active_change_set <> None

let record_changed_item builder turn_id payload =
  match builder.active_change_set with
  | Some cs ->
      builder.active_change_set <-
        Some
          {
            cs with
            changed_items =
              cs.changed_items
              @ [
                  {
                    change_turn_id = turn_id;
                    change_item =
                      { payload; started_at_ms = None; completed_at_ms = None };
                  };
                ];
          }
  | None -> ()

let record_changed_turn builder metadata =
  match builder.active_change_set with
  | Some cs ->
      builder.active_change_set <-
        Some { cs with changed_turns = cs.changed_turns @ [ metadata ] }
  | None -> ()

let record_changed_pending_turn builder turn =
  if is_tracking_changes builder then
    record_changed_turn builder (metadata_of_pending turn)

let record_removed_turn_ids builder removed =
  match builder.active_change_set with
  | Some cs ->
      builder.active_change_set <-
        Some { cs with removed_turn_ids = cs.removed_turn_ids @ removed }
  | None -> ()

let finish_current_turn builder =
  match builder.current_turn with
  | None -> ()
  | Some turn ->
      builder.current_turn <- None;
      (* Empty implicit turns drop unless a compaction marker kept
         them renderable. *)
      if turn.items = [] && not turn.opened_explicitly && not turn.saw_compaction
      then ()
      else builder.turns <- builder.turns @ [ turn ]

let builder_finish builder =
  finish_current_turn builder;
  List.map turn_of_pending builder.turns

let last_finished builder =
  match List.rev builder.turns with turn :: _ -> Some turn | [] -> None

let active_turn_metadata_snapshot builder =
  Option.map metadata_of_pending
    (match builder.current_turn with
     | Some _ as current -> current
     | None -> last_finished builder)

let active_turn_id builder =
  Option.map
    (fun turn -> turn.turn_id)
    (match builder.current_turn with
     | Some _ as current -> current
     | None -> last_finished builder)

(* Current turn wins over a finished turn with the same id. *)
let turn_snapshot builder turn_id =
  let current =
    Option.bind builder.current_turn (fun turn ->
        if turn.turn_id = turn_id then Some turn else None)
  in
  Option.map turn_of_pending
    (match current with
     | Some _ -> current
     | None -> List.find_opt (fun turn -> turn.turn_id = turn_id) builder.turns)

let active_turn_position builder =
  if builder.current_turn <> None then Some (List.length builder.turns)
  else if builder.turns = [] then None
  else Some (List.length builder.turns - 1)

let active_turn_id_if_explicit builder =
  Option.bind builder.current_turn (fun turn ->
      if turn.opened_explicitly then Some turn.turn_id else None)

let active_turn_start_index builder =
  Option.map (fun turn -> turn.rollout_start_index) builder.current_turn

let new_turn builder id =
  let has_generated_id = id = None in
  let turn_id =
    match id with
    | Some id -> id
    | None ->
        if builder.next_rollout_index = 0 then builder.uuid_gen ()
        else Printf.sprintf "rollout-%d" builder.current_rollout_index
  in
  {
    turn_id;
    has_generated_id;
    root_turn_id = None;
    client_turn_id = None;
    items = [];
    item_index = item_index_new ();
    item_times = Hashtbl.create 8;
    error = None;
    status = "completed";
    started_at = None;
    completed_at = None;
    duration_ms = None;
    opened_explicitly = false;
    saw_compaction = false;
    rollout_start_index = builder.current_rollout_index;
  }

let ensure_turn builder =
  match builder.current_turn with
  | Some turn -> turn
  | None ->
      let turn = new_turn builder None in
      record_changed_pending_turn builder turn;
      builder.current_turn <- Some turn;
      turn

let next_item_id builder =
  let id = Printf.sprintf "item-%d" builder.next_item_index in
  builder.next_item_index <- builder.next_item_index + 1;
  id

let push_item_in_current_turn builder item =
  let tracking = is_tracking_changes builder in
  let turn = ensure_turn builder in
  let changed = if tracking then Some (turn.turn_id, item) else None in
  turn.items <- index_push turn.item_index turn.items item;
  Option.iter (fun (turn_id, item) -> record_changed_item builder turn_id item)
    changed

let turn_mut builder turn_id =
  let current =
    Option.bind builder.current_turn (fun turn ->
        if turn.turn_id = turn_id then Some turn else None)
  in
  match current with
  | Some _ -> current
  | None -> List.find_opt (fun turn -> turn.turn_id = turn_id) builder.turns

(* Turn-scoped items for an unknown turn are dropped with a warning;
   unscoped items ensure a current turn.  Times record before the
   upsert, and the changed item is the post-upsert snapshot. *)
let upsert_item builder turn_id item (times : item_times) =
  let tracking = is_tracking_changes builder in
  let turn =
    match turn_id with
    | Some turn_id -> (
        match turn_mut builder turn_id with
        | Some turn -> Some turn
        | None ->
            builder.warnings <-
              builder.warnings
              @ [
                  Printf.sprintf
                    "dropping turn-scoped item for unknown turn id `%s`"
                    turn_id;
                ];
            None)
    | None -> Some (ensure_turn builder)
  in
  Option.iter
    (fun turn ->
      record_item_times_on_turn turn item.id times;
      let items, stored = index_upsert turn.item_index turn.items item in
      turn.items <- items;
      if tracking then record_changed_item builder turn.turn_id stored)
    turn

let upsert_item_in_turn_id builder turn_id item =
  upsert_item builder (Some turn_id) item no_times

let upsert_item_in_current_turn builder item =
  upsert_item builder None item no_times

let scoped_turn_id = function "" -> None | id -> Some id

(* ---------- change collection / coalescing ---------- *)

(* Canonical events can record times after updating the payload;
   publish the lifecycle times a snapshot would return.  A changed
   item whose turn no longer resolves keeps its untimed shape. *)
let collect_changes builder handle =
  builder.active_change_set <- Some empty_change_set;
  handle builder;
  let changes = Option.value builder.active_change_set ~default:empty_change_set in
  builder.active_change_set <- None;
  {
    changes with
    changed_items =
      List.map
        (fun change ->
          match turn_mut builder change.change_turn_id with
          | Some turn -> (
              match
                Hashtbl.find_opt turn.item_times change.change_item.payload.id
              with
              | Some times ->
                  {
                    change with
                    change_item =
                      {
                        change.change_item with
                        started_at_ms = times.started_at_ms;
                        completed_at_ms = times.completed_at_ms;
                      };
                  }
              | None -> change)
          | None -> change)
        changes.changed_items;
  }

(* Coalesces per-item changes into an end-of-batch view: first-change
   order, latest snapshot per (turn, item) / turn, and accumulated
   changes for rollback-removed turns drop.  Within one push,
   removals apply before item and turn changes, so a change in the
   same set as its removal survives the removal. *)
type change_accumulator = {
  mutable acc_items : item_change option list;
  mutable acc_turns : turn_metadata option list;
  mutable acc_removed : string list;
}

let accumulator_new () = { acc_items = []; acc_turns = []; acc_removed = [] }

let replace_at index value list =
  List.mapi (fun i existing -> if i = index then value else existing) list

let accumulator_push_item_change acc change =
  let key = (change.change_turn_id, change.change_item.payload.id) in
  let rec find i = function
    | [] -> None
    | Some existing :: _
      when (existing.change_turn_id, existing.change_item.payload.id) = key ->
        Some i
    | _ :: rest -> find (i + 1) rest
  in
  match find 0 acc.acc_items with
  | Some index -> acc.acc_items <- replace_at index (Some change) acc.acc_items
  | None -> acc.acc_items <- acc.acc_items @ [ Some change ]

let accumulator_push_turn_change acc (change : turn_metadata) =
  let rec find i = function
    | [] -> None
    | Some (existing : turn_metadata) :: _ when existing.turn_id = change.turn_id -> Some i
    | _ :: rest -> find (i + 1) rest
  in
  match find 0 acc.acc_turns with
  | Some index -> acc.acc_turns <- replace_at index (Some change) acc.acc_turns
  | None -> acc.acc_turns <- acc.acc_turns @ [ Some change ]

let accumulator_push_removed_turn_id acc turn_id =
  if not (List.mem turn_id acc.acc_removed) then
    acc.acc_removed <- acc.acc_removed @ [ turn_id ];
  acc.acc_turns <-
    List.map
      (function
        | Some (existing : turn_metadata) when existing.turn_id = turn_id -> None
        | other -> other)
      acc.acc_turns;
  acc.acc_items <-
    List.map
      (function
        | Some existing when existing.change_turn_id = turn_id -> None
        | other -> other)
      acc.acc_items

let accumulator_push acc changes =
  List.iter (accumulator_push_removed_turn_id acc) changes.removed_turn_ids;
  List.iter (accumulator_push_item_change acc) changes.changed_items;
  List.iter (accumulator_push_turn_change acc) changes.changed_turns

let accumulator_finish acc =
  {
    changed_items = List.filter_map Fun.id acc.acc_items;
    changed_turns = List.filter_map Fun.id acc.acc_turns;
    removed_turn_ids = acc.acc_removed;
  }

(* ---------- build_user_inputs ---------- *)

type user_input =
  | Text_input of string
  | Image_input of string * string option (* reference, detail *)
  | Local_image_input of string * string option
  | Audio_input of string
  | Local_audio_input of string

type user_message_payload = {
  message : string;
  text_elements : string list;
  client_id : string option;
  image_order : string list; (* "inline" | "file" *)
  images : string list option;
  image_details : string option list;
  file_ids : string list option;
  file_id_details : string option list;
  local_images : string list;
  local_image_details : string option list;
  audio_order : string list;
  audio : string list option;
  audio_references : string list option;
  local_audio : string list;
  has_complete_image_order : bool;
  has_complete_audio_order : bool;
}

let detail_at details index =
  match List.nth_opt details index with Some detail -> detail | None -> None

(* Text first (non-blank message or any text elements), then images
   in declared order when the order is complete — a missing entry
   skips without advancing its counter, so later same-kind entries
   retry the same slot — else inline images then file images; local
   images always follow; audio mirrors images except the incomplete
   fallback prefers references over inline urls; local audio last. *)
let build_user_inputs payload =
  let content = ref [] in
  let push input = content := !content @ [ input ] in
  if payload.text_elements <> [] || String.trim payload.message <> "" then
    push (Text_input payload.message);
  if payload.has_complete_image_order then (
    let inline_index = ref 0 and file_index = ref 0 in
    List.iter
      (fun kind ->
        if kind = "inline" then
          match
            Option.bind payload.images (fun images ->
                List.nth_opt images !inline_index)
          with
          | Some image ->
              let detail = detail_at payload.image_details !inline_index in
              incr inline_index;
              push (Image_input ("inline:" ^ image, detail))
          | None -> ()
        else
          match
            Option.bind payload.file_ids (fun ids ->
                List.nth_opt ids !file_index)
          with
          | Some file_id ->
              let detail = detail_at payload.file_id_details !file_index in
              incr file_index;
              push (Image_input ("file:" ^ file_id, detail))
          | None -> ())
      payload.image_order)
  else (
    Option.iter
      (fun images ->
        List.iteri
          (fun idx image ->
            push
              (Image_input ("inline:" ^ image, detail_at payload.image_details idx)))
          images)
      payload.images;
    Option.iter
      (fun file_ids ->
        List.iteri
          (fun idx file_id ->
            push
              (Image_input
                 ("file:" ^ file_id, detail_at payload.file_id_details idx)))
          file_ids)
      payload.file_ids);
  List.iteri
    (fun idx path ->
      push (Local_image_input (path, detail_at payload.local_image_details idx)))
    payload.local_images;
  if payload.has_complete_audio_order then (
    let inline_index = ref 0 and file_index = ref 0 in
    List.iter
      (fun kind ->
        if kind = "inline" then
          match
            Option.bind payload.audio (fun audio ->
                List.nth_opt audio !inline_index)
          with
          | Some url ->
              incr inline_index;
              push (Audio_input ("inline:" ^ url))
          | None -> ()
        else
          match
            Option.bind payload.audio_references (fun refs ->
                List.nth_opt refs !file_index)
          with
          | Some reference ->
              incr file_index;
              push (Audio_input reference)
          | None -> ())
      payload.audio_order)
  else (
    match payload.audio_references with
    | Some references -> List.iter (fun r -> push (Audio_input r)) references
    | None ->
        Option.iter
          (fun urls ->
            List.iter (fun url -> push (Audio_input ("inline:" ^ url))) urls)
          payload.audio);
  List.iter (fun path -> push (Local_audio_input path)) payload.local_audio;
  !content

(* ---------- legacy event handlers ---------- *)

(* Response items rebuild only user hook prompts. *)
let handle_response_item builder ~role ~hook_prompt =
  if role <> "user" then ()
  else
    Option.iter
      (fun (id, fragments) ->
        push_item_in_current_turn builder
          (make_item ~id ~kind:"hookPrompt" ~content:fragments ()))
      hook_prompt

let handle_user_message builder payload =
  (* Stay in explicitly opened turns; close an implicit turn first,
     unless it is an empty compaction-only turn. *)
  (match builder.current_turn with
   | Some turn
     when (not turn.opened_explicitly)
          && not (turn.saw_compaction && turn.items = []) ->
       finish_current_turn builder
   | _ -> ());
  let id = next_item_id builder in
  let content = build_user_inputs payload in
  push_item_in_current_turn builder
    (make_item ~id ~kind:"userMessage" ~text:payload.message
       ~fields:
         (("clientId", Option.value payload.client_id ~default:"")
          :: [ ("contentCount", string_of_int (List.length content)) ])
       ())

(* Empty agent messages record nothing and consume no id; a
   moderation decision replaces the id but the legacy id is still
   consumed. *)
let handle_agent_message builder ~message ~moderation_item_id ~phase =
  if message = "" then ()
  else
    let legacy_id = next_item_id builder in
    let id = Option.value moderation_item_id ~default:legacy_id in
    push_item_in_current_turn builder
      (make_item ~id ~kind:"agentMessage" ~text:message
         ~fields:[ ("phase", Option.value phase ~default:"") ]
         ())

(* Reasoning appends to the last item when it is a reasoning item
   (summary for AgentReasoning, content for raw), recording the
   changed snapshot only while tracking; otherwise a fresh item. *)
let handle_reasoning builder ~text ~raw =
  if text = "" then ()
  else
    let tracking = is_tracking_changes builder in
    let turn = ensure_turn builder in
    match List.rev turn.items with
    | last :: _ when last.kind = "reasoning" ->
        let updated =
          if raw then { last with content = last.content @ [ text ] }
          else { last with summary = last.summary @ [ text ] }
        in
        turn.items <-
          List.mapi
            (fun i item ->
              if i = List.length turn.items - 1 then updated else item)
            turn.items;
        if tracking then record_changed_item builder turn.turn_id updated
    | _ ->
        let id = next_item_id builder in
        push_item_in_current_turn builder
          (make_item ~id ~kind:"reasoning"
             ~summary:(if raw then [] else [ text ])
             ~content:(if raw then [ text ] else [])
             ())

let handle_agent_reasoning builder text = handle_reasoning builder ~text ~raw:false

let handle_agent_reasoning_raw_content builder text =
  handle_reasoning builder ~text ~raw:true

(* Materialized lifecycle admission: plan only with text, imageView
   only with an environment, the compatibility-rebuilt kinds never. *)
let materialized_should_upsert ~kind ~plan_text_empty ~has_environment_id =
  match kind with
  | "plan" -> not plan_text_empty
  | "hookPrompt" | "functionCallOutput" | "fileChange" | "commandExecution"
  | "dynamicToolCall" | "collabAgentToolCall" | "subAgentActivity"
  | "extension" | "enteredReviewMode" | "exitedReviewMode" ->
      true
  | "imageView" -> has_environment_id
  | _ -> false

let is_review_mode_kind kind =
  kind = "enteredReviewMode" || kind = "exitedReviewMode"

(* Synthetic-id kinds cannot claim canonical lifecycle times. *)
let has_idless_legacy_copy kind =
  List.mem kind [ "userMessage"; "agentMessage"; "reasoning"; "contextCompaction" ]

let upsert_review_mode_item builder turn_id item =
  match turn_id with
  | None -> upsert_item_in_current_turn builder item
  | Some turn_id ->
      let current_matches =
        Option.is_some
          (Option.bind builder.current_turn (fun turn ->
               if turn.turn_id = turn_id then Some turn else None))
      in
      let known =
        List.exists (fun turn -> turn.turn_id = turn_id) builder.turns
      in
      if (not current_matches) && not known then (
        finish_current_turn builder;
        let turn = new_turn builder (Some turn_id) in
        record_changed_pending_turn builder turn;
        builder.current_turn <- Some turn);
      upsert_item_in_turn_id builder turn_id item

let handle_materialized_item_lifecycle builder ~turn_id item ~plan_text_empty
    ~has_environment_id =
  if
    materialized_should_upsert ~kind:item.kind ~plan_text_empty
      ~has_environment_id
  then
    if is_review_mode_kind item.kind then
      upsert_review_mode_item builder (Some turn_id) item
    else upsert_item_in_turn_id builder turn_id item

let record_canonical_item_times builder ~turn_id item ~started_at_ms
    ~completed_at_ms =
  if not (has_idless_legacy_copy item.kind) then
    Option.iter
      (fun turn ->
        record_item_times_on_turn turn item.id { started_at_ms; completed_at_ms })
      (turn_mut builder turn_id)

(* Started records Some(started_at_ms) verbatim (zero included);
   completed keeps its optional start and drops a zero completion. *)
let handle_item_started builder ~turn_id item ~started_at_ms ~plan_text_empty
    ~has_environment_id =
  handle_materialized_item_lifecycle builder ~turn_id item ~plan_text_empty
    ~has_environment_id;
  record_canonical_item_times builder ~turn_id item
    ~started_at_ms:(Some started_at_ms) ~completed_at_ms:None

let handle_item_completed builder ~turn_id item ~started_at_ms ~completed_at_ms
    ~plan_text_empty ~has_environment_id =
  handle_materialized_item_lifecycle builder ~turn_id item ~plan_text_empty
    ~has_environment_id;
  record_canonical_item_times builder ~turn_id item ~started_at_ms
    ~completed_at_ms:
      (if completed_at_ms <> 0 then Some completed_at_ms else None)

let handle_web_search_begin builder ~call_id =
  upsert_item_in_current_turn builder
    (make_item ~id:call_id ~kind:"webSearch" ~text:""
       ~fields:[ ("action", ""); ("results", "") ] ())

let handle_web_search_end builder ~call_id ~query ~action ~has_results =
  upsert_item_in_current_turn builder
    (make_item ~id:call_id ~kind:"webSearch" ~text:query
       ~fields:
         [ ("action", action); ("results", if has_results then "some" else "") ]
       ())

(* Exec begin/end route by event turn id (completions can arrive
   after a newer turn started) with legacy times. *)
let handle_exec_command_begin builder ~turn_id item ~started_at_ms =
  upsert_item builder (Some turn_id) item (legacy_start started_at_ms)

let handle_exec_command_end builder ~turn_id item ~completed_at_ms =
  upsert_item builder (Some turn_id) item (legacy_completion completed_at_ms)

(* Guardian: approved hands the command back (no item); denied /
   aborted decline, timed out fails; an unbuildable item drops;
   times keep the optional completion over the legacy start. *)
let handle_guardian_assessment builder ~turn_id ~status ~item ~started_at_ms
    ~completed_at_ms =
  let mapped =
    match status with
    | "inProgress" -> Some "inProgress"
    | "denied" | "aborted" -> Some "declined"
    | "timedOut" -> Some "failed"
    | _ -> None (* approved *)
  in
  match (mapped, item) with
  | Some status, Some item ->
      upsert_item builder (scoped_turn_id turn_id)
        { item with status }
        { (legacy_start started_at_ms) with completed_at_ms }
  | _ -> ()

(* An approval can be the first event for the file change; its start
   time is recorded verbatim. *)
let handle_apply_patch_approval_request builder ~turn_id item ~started_at_ms =
  upsert_item builder (scoped_turn_id turn_id) item
    { started_at_ms = Some started_at_ms; completed_at_ms = None }

(* Patch and MCP legacy handlers route empty turn ids to the current
   turn and record no times. *)
let route_empty_to_current builder ~turn_id item =
  if turn_id = "" then upsert_item_in_current_turn builder item
  else upsert_item_in_turn_id builder turn_id item

let handle_patch_apply_begin = route_empty_to_current
let handle_patch_apply_end = route_empty_to_current

let duration_ms_of_millis millis = if millis < 0 then None else Some millis

let handle_dynamic_tool_call_request builder ~turn_id ~call_id ~namespace ~tool
    ~started_at_ms =
  upsert_item builder (scoped_turn_id turn_id)
    (make_item ~id:call_id ~kind:"dynamicToolCall" ~status:"inProgress"
       ~fields:
         [
           ("namespace", Option.value namespace ~default:"");
           ("tool", tool);
           ("contentItems", "");
           ("success", "");
           ("durationMs", "");
         ]
       ())
    (legacy_start started_at_ms)

let convert_dynamic_tool_content_items items =
  List.map
    (function
      | `Input_text text -> ("inputText", text)
      | `Input_image url -> ("inputImage", url)
      | `Input_audio url -> ("inputAudio", url))
    items

let handle_dynamic_tool_call_response builder ~turn_id ~call_id ~namespace
    ~tool ~success ~duration_millis ~content_items ~completed_at_ms =
  upsert_item builder (scoped_turn_id turn_id)
    (make_item ~id:call_id ~kind:"dynamicToolCall"
       ~status:(if success then "completed" else "failed")
       ~content:
         (List.map
            (fun (kind, value) -> kind ^ ":" ^ value)
            (convert_dynamic_tool_content_items content_items))
       ~fields:
         [
           ("namespace", Option.value namespace ~default:"");
           ("tool", tool);
           ("success", string_of_bool success);
           ( "durationMs",
             match duration_ms_of_millis duration_millis with
             | Some ms -> string_of_int ms
             | None -> "" );
         ]
       ())
    (legacy_completion completed_at_ms)

(* MCP arguments default to JSON null; app context exists only with
   a connector id; result and error are exclusive. *)
let mcp_item ~call_id ~server ~environment_id ~tool ~status ~arguments
    ~connector_id ~result ~error ~duration_millis =
  make_item ~id:call_id ~kind:"mcpToolCall" ~status
    ~fields:
      [
        ("server", server);
        ("environmentId", Option.value environment_id ~default:"");
        ("tool", tool);
        ("arguments", Option.value arguments ~default:"null");
        ("appContext", Option.value connector_id ~default:"");
        ("result", Option.value result ~default:"");
        ("error", Option.value error ~default:"");
        ( "durationMs",
          match duration_millis with
          | Some ms -> (
              match duration_ms_of_millis ms with
              | Some ms -> string_of_int ms
              | None -> "")
          | None -> "" );
      ]
    ()

let handle_mcp_tool_call_begin builder ~turn_id item =
  route_empty_to_current builder ~turn_id item

let handle_mcp_tool_call_end builder ~turn_id item =
  route_empty_to_current builder ~turn_id item

let mcp_end_status ~is_success = if is_success then "completed" else "failed"

let handle_view_image_tool_call builder ~call_id ~path ~environment_id =
  upsert_item_in_current_turn builder
    (make_item ~id:call_id ~kind:"imageView" ~text:path
       ~fields:[ ("environmentId", Option.value environment_id ~default:"") ]
       ())

(* Begin carries an empty status and empty inline image; end forces
   saved_path_display and imagegen_request_id back to None. *)
let handle_image_generation_begin builder ~call_id =
  upsert_item_in_current_turn builder
    (make_item ~id:call_id ~kind:"imageGeneration" ~status:""
       ~fields:
         [
           ("revisedPrompt", "");
           ("image", "inline:");
           ("savedPath", "");
           ("savedPathDisplay", "");
           ("imagegenRequestId", "");
           ("generationId", "");
         ]
       ())

let handle_image_generation_end builder ~call_id ~status ~revised_prompt
    ~saved_path ~saved_path_uri ~generation_id =
  upsert_item_in_current_turn builder
    (make_item ~id:call_id ~kind:"imageGeneration" ~status
       ~fields:
         [
           ("revisedPrompt", Option.value revised_prompt ~default:"");
           ("savedPath", Option.value saved_path ~default:"");
           ("savedPathDisplay", "");
           ("savedPathUri", Option.value saved_path_uri ~default:"");
           ("imagegenRequestId", "");
           ("generationId", Option.value generation_id ~default:"");
         ]
       ())

(* ---------- collab handlers (current turn, legacy times) ---------- *)

let collab_item ~call_id ~tool ~status ~sender ~receivers ~prompt ~model
    ~reasoning_effort ~agents_states =
  make_item ~id:call_id ~kind:"collabAgentToolCall" ~status
    ~content:receivers
    ~fields:
      [
        ("tool", tool);
        ("senderThreadId", sender);
        ("prompt", Option.value prompt ~default:"");
        ("model", Option.value model ~default:"");
        ("reasoningEffort", Option.value reasoning_effort ~default:"");
        ("agentsStates", String.concat "," agents_states);
      ]
    ()

let collab_end_status agent_status =
  match agent_status with "errored" | "notFound" -> "failed" | _ -> "completed"

let handle_collab_agent_spawn_begin builder ~call_id ~sender ~prompt ~model
    ~reasoning_effort ~started_at_ms =
  upsert_item builder None
    (collab_item ~call_id ~tool:"spawnAgent" ~status:"inProgress" ~sender
       ~receivers:[] ~prompt:(Some prompt) ~model:(Some model)
       ~reasoning_effort:(Some reasoning_effort) ~agents_states:[])
    (legacy_start started_at_ms)

(* Spawn end fails on errored/notFound, completes only with a
   receiver, and fails receiver-less otherwise. *)
let handle_collab_agent_spawn_end builder ~call_id ~sender ~prompt ~model
    ~reasoning_effort ~agent_status ~new_thread_id ~completed_at_ms =
  let status =
    match agent_status with
    | "errored" | "notFound" -> "failed"
    | _ when new_thread_id <> None -> "completed"
    | _ -> "failed"
  in
  let receivers, states =
    match new_thread_id with
    | Some id -> ([ id ], [ id ^ "=" ^ agent_status ])
    | None -> ([], [])
  in
  upsert_item builder None
    (collab_item ~call_id ~tool:"spawnAgent" ~status ~sender ~receivers
       ~prompt:(Some prompt) ~model:(Some model)
       ~reasoning_effort:(Some reasoning_effort) ~agents_states:states)
    (legacy_completion completed_at_ms)

let handle_collab_agent_interaction_begin builder ~call_id ~sender ~receiver
    ~prompt ~started_at_ms =
  upsert_item builder None
    (collab_item ~call_id ~tool:"sendInput" ~status:"inProgress" ~sender
       ~receivers:[ receiver ] ~prompt:(Some prompt) ~model:None
       ~reasoning_effort:None ~agents_states:[])
    (legacy_start started_at_ms)

let handle_collab_agent_interaction_end builder ~call_id ~sender ~receiver
    ~prompt ~agent_status ~completed_at_ms =
  upsert_item builder None
    (collab_item ~call_id ~tool:"sendInput"
       ~status:(collab_end_status agent_status) ~sender ~receivers:[ receiver ]
       ~prompt:(Some prompt) ~model:None ~reasoning_effort:None
       ~agents_states:[ receiver ^ "=" ^ agent_status ])
    (legacy_completion completed_at_ms)

let handle_sub_agent_activity builder ~event_id ~kind ~agent_thread_id
    ~agent_path ~model ~reasoning_effort ~occurred_at_ms =
  upsert_item builder None
    (make_item ~id:event_id ~kind:"subAgentActivity"
       ~fields:
         [
           ("activityKind", kind);
           ("agentThreadId", agent_thread_id);
           ("agentPath", agent_path);
           ("model", Option.value model ~default:"");
           ("reasoningEffort", Option.value reasoning_effort ~default:"");
         ]
       ())
    (legacy_completion occurred_at_ms)

let handle_collab_waiting_begin builder ~call_id ~sender ~receivers
    ~started_at_ms =
  upsert_item builder None
    (collab_item ~call_id ~tool:"wait" ~status:"inProgress" ~sender ~receivers
       ~prompt:None ~model:None ~reasoning_effort:None ~agents_states:[])
    (legacy_start started_at_ms)

(* The compatibility wait-end can omit rejected targets: when the
   current turn already holds a terminal wait item it is ignored
   entirely.  Otherwise any errored/notFound status fails, and
   receiver ids sort. *)
let handle_collab_waiting_end builder ~call_id ~sender ~statuses
    ~completed_at_ms =
  let already_terminal =
    match builder.current_turn with
    | Some turn -> (
        match index_position turn.item_index turn.items call_id with
        | Some pos ->
            let existing = List.nth turn.items pos in
            existing.kind = "collabAgentToolCall"
            && field existing "tool" = Some "wait"
            && (existing.status = "completed" || existing.status = "failed")
        | None -> false)
    | None -> false
  in
  if already_terminal then ()
  else
    let status =
      if
        List.exists
          (fun (_, s) -> s = "errored" || s = "notFound")
          statuses
      then "failed"
      else "completed"
    in
    let receivers = List.sort String.compare (List.map fst statuses) in
    upsert_item builder None
      (collab_item ~call_id ~tool:"wait" ~status ~sender ~receivers
         ~prompt:None ~model:None ~reasoning_effort:None
         ~agents_states:(List.map (fun (id, s) -> id ^ "=" ^ s) statuses))
      (legacy_completion completed_at_ms)

let collab_simple_begin builder ~call_id ~tool ~sender ~receiver ~started_at_ms =
  upsert_item builder None
    (collab_item ~call_id ~tool ~status:"inProgress" ~sender
       ~receivers:[ receiver ] ~prompt:None ~model:None ~reasoning_effort:None
       ~agents_states:[])
    (legacy_start started_at_ms)

let collab_simple_end builder ~call_id ~tool ~sender ~receiver ~agent_status
    ~completed_at_ms =
  upsert_item builder None
    (collab_item ~call_id ~tool ~status:(collab_end_status agent_status)
       ~sender ~receivers:[ receiver ] ~prompt:None ~model:None
       ~reasoning_effort:None ~agents_states:[ receiver ^ "=" ^ agent_status ])
    (legacy_completion completed_at_ms)

let handle_collab_close_begin builder =
  collab_simple_begin builder ~tool:"closeAgent"

let handle_collab_close_end builder = collab_simple_end builder ~tool:"closeAgent"

let handle_collab_resume_begin builder =
  collab_simple_begin builder ~tool:"resumeAgent"

let handle_collab_resume_end builder =
  collab_simple_end builder ~tool:"resumeAgent"

(* ---------- review / error / terminal handlers ---------- *)

(* ContextCompacted pushes an item; only RolloutItem::Compacted
   marks saw_compaction. *)
let handle_context_compacted builder =
  let id = next_item_id builder in
  push_item_in_current_turn builder
    (make_item ~id ~kind:"contextCompaction" ())

let review_fallback_message = "Reviewer failed to output a response."

let handle_entered_review_mode builder ~turn_id ~item_id ~user_facing_hint =
  let review = Option.value user_facing_hint ~default:"Review requested." in
  let id = match item_id with Some id -> id | None -> next_item_id builder in
  upsert_review_mode_item builder turn_id
    (make_item ~id ~kind:"enteredReviewMode" ~text:review ())

let handle_exited_review_mode builder ~turn_id ~item_id ~review_output =
  let review = Option.value review_output ~default:review_fallback_message in
  let id = match item_id with Some id -> id | None -> next_item_id builder in
  upsert_review_mode_item builder turn_id
    (make_item ~id ~kind:"exitedReviewMode" ~text:review ())

(* Only status-affecting errors fail the current turn; with no
   current turn nothing is recorded. *)
let handle_error builder ~affects_turn_status ~error =
  if not affects_turn_status then ()
  else
    match builder.current_turn with
    | Some turn ->
        turn.status <- "failed";
        turn.error <- Some error;
        if is_tracking_changes builder then
          record_changed_turn builder (metadata_of_pending turn)
    | None -> ()

(* Abort prefers an exact id (current first, closing it; then
   finished), and falls back only when the abort or the active turn
   lacks an explicit id.  A missing terminal error keeps the old. *)
let handle_turn_aborted builder ~turn_id ~error ~completed_at ~duration_ms =
  let apply_abort turn =
    turn.status <- "interrupted";
    Option.iter (fun e -> turn.error <- Some e) error;
    turn.completed_at <- completed_at;
    turn.duration_ms <- duration_ms;
    record_changed_turn builder (metadata_of_pending turn)
  in
  let exact_current =
    Option.bind turn_id (fun id ->
        Option.bind builder.current_turn (fun turn ->
            if turn.turn_id = id then Some turn else None))
  in
  match exact_current with
  | Some turn ->
      apply_abort turn;
      finish_current_turn builder
  | None -> (
      let exact_finished =
        Option.bind turn_id (fun id ->
            List.find_opt (fun turn -> turn.turn_id = id) builder.turns)
      in
      match exact_finished with
      | Some turn -> apply_abort turn
      | None -> (
          match builder.current_turn with
          | Some turn when turn_id = None || turn.has_generated_id ->
              apply_abort turn;
              finish_current_turn builder
          | _ -> ()))

let handle_turn_started builder ~turn_id ~root_turn_id ~client_turn_id
    ~started_at =
  finish_current_turn builder;
  let turn = new_turn builder (Some turn_id) in
  turn.status <- "inProgress";
  turn.started_at <- started_at;
  turn.opened_explicitly <- true;
  turn.root_turn_id <- root_turn_id;
  turn.client_turn_id <- client_turn_id;
  record_changed_pending_turn builder turn;
  builder.current_turn <- Some turn

(* Complete: error fails; otherwise only completed/inProgress move
   to completed (interrupted/failed keep status).  Exact current
   closes, exact finished updates in place, unmatched falls back to
   the active turn unconditionally. *)
let handle_turn_complete builder ~turn_id ~error ~completed_at ~duration_ms =
  let apply_completion turn =
    (match error with
     | Some e ->
         turn.status <- "failed";
         turn.error <- Some e
     | None ->
         if turn.status = "completed" || turn.status = "inProgress" then
           turn.status <- "completed");
    turn.completed_at <- completed_at;
    turn.duration_ms <- duration_ms;
    record_changed_turn builder (metadata_of_pending turn)
  in
  let exact_current =
    Option.bind builder.current_turn (fun turn ->
        if turn.turn_id = turn_id then Some turn else None)
  in
  match exact_current with
  | Some turn ->
      apply_completion turn;
      finish_current_turn builder
  | None -> (
      match List.find_opt (fun turn -> turn.turn_id = turn_id) builder.turns with
      | Some turn -> apply_completion turn
      | None -> (
          match builder.current_turn with
          | Some turn ->
              apply_completion turn;
              finish_current_turn builder
          | None -> ()))

let handle_compacted builder =
  let turn = ensure_turn builder in
  turn.saw_compaction <- true

(* Rollback finishes the current turn first, removes the last n
   finished turns (negative counts saturate to removing all via
   usize::MAX), records removed ids before truncating, and reseeds
   the item counter from the remaining item count + 1. *)
let handle_thread_rollback builder ~num_turns =
  finish_current_turn builder;
  let total = List.length builder.turns in
  let n = if num_turns < 0 then max_int else num_turns in
  let removed =
    if n >= total then List.map (fun turn -> turn.turn_id) builder.turns
    else if n = 0 then []
    else
      List.filteri (fun i _ -> i >= total - n) builder.turns
      |> List.map (fun turn -> turn.turn_id)
  in
  record_removed_turn_ids builder removed;
  builder.turns <-
    (if n >= total then []
     else List.filteri (fun i _ -> i < total - n) builder.turns);
  let item_count =
    List.fold_left (fun acc (turn : pending_turn) -> acc + List.length turn.items) 0 builder.turns
  in
  builder.next_item_index <- item_count + 1

(* ---------- dispatch tables ---------- *)

(* handle_event: HookStarted/HookCompleted/TokenCount and every
   unlisted variant are no-ops. *)
let handled_events =
  [
    "userMessage"; "agentMessage"; "agentReasoning";
    "agentReasoningRawContent"; "webSearchBegin"; "webSearchEnd";
    "execCommandBegin"; "execCommandEnd"; "guardianAssessment";
    "applyPatchApprovalRequest"; "patchApplyBegin"; "patchApplyEnd";
    "dynamicToolCallRequest"; "dynamicToolCallResponse";
    "mcpToolCallBegin"; "mcpToolCallEnd"; "viewImageToolCall";
    "imageGenerationBegin"; "imageGenerationEnd"; "collabAgentSpawnBegin";
    "collabAgentSpawnEnd"; "collabAgentInteractionBegin";
    "collabAgentInteractionEnd"; "subAgentActivity"; "collabWaitingBegin";
    "collabWaitingEnd"; "collabCloseBegin"; "collabCloseEnd";
    "collabResumeBegin"; "collabResumeEnd"; "contextCompacted";
    "enteredReviewMode"; "exitedReviewMode"; "itemStarted";
    "itemCompleted"; "error"; "threadRolledBack"; "turnAborted";
    "turnStarted"; "turnComplete";
  ]

let event_handled event = List.mem event handled_events
let noop_events = [ "hookStarted"; "hookCompleted"; "tokenCount" ]

(* handle_rollout_item advances the rollout index for every item,
   handled or not; only EventMsg / Compacted / ResponseItem act. *)
let rollout_item_acts = function
  | "eventMsg" | "compacted" | "responseItem" -> true
  | _ -> false

let ignored_rollout_items =
  [
    "interAgentCommunication"; "interAgentCommunicationMetadata";
    "turnContext"; "tokenUsageRecord"; "worldState"; "realtimeItem";
    "retainedContext"; "securityRiskScore"; "dynamicToolsUpdated";
    "sessionMeta";
  ]

let advance_rollout_index builder =
  builder.current_rollout_index <- builder.next_rollout_index;
  builder.next_rollout_index <- builder.next_rollout_index + 1

let handle_rollout_items_with_changes builder handlers =
  let acc = accumulator_new () in
  List.iter
    (fun handle ->
      accumulator_push acc (collect_changes builder handle))
    handlers;
  accumulator_finish acc
