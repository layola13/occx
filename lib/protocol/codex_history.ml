(* History domain types beyond the rollout envelope (round 2).
   Upstream: codex-rs/history/src/{lib,heartbeat,initialization,
   compaction_checkpoint,compaction_resume_metadata,guardian_history,
   initial_context_ids,model_id_ordinals,reconciled_retained_context,
   retained_assistant_messages,retained_context,retained_source,
   rollout_payload,sender_user_messages}.rs.
   Reuse: no ococ equivalent (opencode session/message shapes carry
   opencode semantics; lion criterion => re-transcribe). JSON via
   Codex_json (ococ lib/json.ml value-shape reference, see its header).
   Depth: retained_context.rs full reconciliation/ordering/bounding
   state machine at the end of this file (functional transcription). *)

module J = Codex_json
module R = Codex_rollout
module P = Codex_event_payloads

(* heartbeat.rs *)
let heartbeat_content_kind = "user.heartbeat"

type user_input_origin = Origin_user | Origin_heartbeat

let user_input_origin_to_string = function
  | Origin_user -> "user"
  | Origin_heartbeat -> "heartbeat"

let user_input_origin_of_string = function
  | "user" -> Ok Origin_user
  | "heartbeat" -> Ok Origin_heartbeat
  | s -> Error ("unknown user_input_origin: " ^ s)

(* from_turn_trigger: scheduled heartbeat trigger tag *)
let user_input_origin_from_turn_trigger = function
  | Some "heartbeat" -> Origin_heartbeat
  | _ -> Origin_user

(* initialization.rs, snake_case *)
type history_initialization =
  | Init_new
  | Init_cleared
  | Init_cold_resume
  | Init_warm_fork
  | Init_cold_fork
  | Init_supplied_history

let history_initialization_to_string = function
  | Init_new -> "new"
  | Init_cleared -> "cleared"
  | Init_cold_resume -> "cold_resume"
  | Init_warm_fork -> "warm_fork"
  | Init_cold_fork -> "cold_fork"
  | Init_supplied_history -> "supplied_history"

let history_initialization_of_string = function
  | "new" -> Ok Init_new
  | "cleared" -> Ok Init_cleared
  | "cold_resume" -> Ok Init_cold_resume
  | "warm_fork" -> Ok Init_warm_fork
  | "cold_fork" -> Ok Init_cold_fork
  | "supplied_history" -> Ok Init_supplied_history
  | s -> Error ("unknown history_initialization: " ^ s)

(* compaction_resume_metadata.rs: typed view over raw resume_metadata *)
type compaction_resume_metadata = {
  next_item_ordinal : int64 option;
  multi_agent_version : string option;
  raw : J.t;
}

let compaction_resume_metadata_of_json j =
  {
    next_item_ordinal = J.opt_int64 j "next_item_ordinal";
    multi_agent_version = J.opt_string j "multi_agent_version";
    raw = j;
  }

(* resume_multi_agent_version: absent in legacy checkpoints -> None *)
let resume_multi_agent_version j =
  match j with
  | None -> None
  | Some v -> (compaction_resume_metadata_of_json v).multi_agent_version

(* retained_source.rs *)
type retained_source = { revision : string; role : string option; raw : J.t }

let retained_source_of_json j =
  (* wire shape {id:{message_id,turn_id,role}, revision, complete};
     revision may be a Generated object -- keep its id string here,
     typed form at retained_source_typed_of_json below. *)
  { revision =
      (match J.find "revision" j with
       | Some (J.String s) -> s
       | Some rev -> Option.value (J.opt_string rev "id") ~default:""
       | None -> "");
    role =
      (match J.find "id" j with
       | Some id -> J.opt_string id "role"
       | None -> J.opt_string j "role");
    raw = j }

(* retained_context.rs RetainedContextEvent: internally tagged by kind
   spellings accepted_file_audio / verified_answer /
   delivered_assistant_message (snake_case variants). *)
type retained_context_event =
  | Accepted_file_audio of J.t
  | Verified_answer of { acceptance_order : int64 option; raw : J.t }
  | Delivered_assistant_message of {
      acceptance_order : int64;
      retained_source : retained_source option;
      raw : J.t;
    }
  | Retained_unknown of J.t

let retained_context_event_of_json j =
  match J.opt_string j "type" with
  | Some "accepted_file_audio" -> Accepted_file_audio j
  | Some "verified_answer" ->
      Verified_answer { acceptance_order = J.opt_int64 j "acceptance_order"; raw = j }
  | Some "delivered_assistant_message" ->
      Delivered_assistant_message
        {
          acceptance_order =
            Option.value (J.opt_int64 j "acceptance_order") ~default:0L;
          retained_source =
            (match J.find "retained_source" j with
             | Some (J.Object _ as s) -> Some (retained_source_of_json s)
             | _ -> None);
          raw = j;
        }
  | _ -> Retained_unknown j

let retained_context_event_to_json = function
  | Accepted_file_audio j | Verified_answer { raw = j; _ }
  | Delivered_assistant_message { raw = j; _ } | Retained_unknown j ->
      j

let retained_acceptance_order = function
  | Verified_answer { acceptance_order; _ } -> acceptance_order
  | Delivered_assistant_message { acceptance_order; _ } -> Some acceptance_order
  | _ -> None

(* reconciled_retained_context.rs: stable sort by acceptance_order,
   legacy entries without order keep recorded position (sort is stable). *)
let reconcile_retained_context events =
  List.stable_sort
    (fun a b ->
      match (retained_acceptance_order a, retained_acceptance_order b) with
      | Some x, Some y -> Int64.compare x y
      | _ -> 0)
    events

(* model_id_ordinals.rs: allocation ordinal is the trailing integer of a
   model-facing id ("msg_12" style); legacy strings have no provenance. *)
let item_ordinal_of_id id =
  let n = String.length id in
  let rec start i =
    if i > 0 && id.[i - 1] >= '0' && id.[i - 1] <= '9' then start (i - 1) else i
  in
  let s = start n in
  if s = n || s = 0 || id.[s - 1] <> '_' then None
  else Int64.of_string_opt (String.sub id s (n - s))

let max_opt a b =
  match (a, b) with
  | Some x, Some y -> Some (max x y)
  | Some _ as v, None | None, (Some _ as v) -> v
  | None, None -> None

(* next_model_id_ordinals over parsed rollout items (item, window).
   Window id lives in session_meta context_window / compacted window_id;
   both raw-preserved in first pass, read defensively. *)
let next_model_id_ordinals (items : R.rollout_item list) =
  let item = ref None and window = ref None in
  let bump r v = r := max_opt !r v in
  List.iter
    (function
      | R.Item_compacted c ->
          (match c.resume_metadata with
           | Some m ->
               bump item
                 (match J.opt_int64 m "next_item_ordinal" with
                  | Some n when n > 0L -> Some (Int64.sub n 1L)
                  | _ -> None)
           | None -> ());
          bump window
            (Option.bind c.window_id (fun w ->
                 Option.map
                   (fun id -> id.P.mfi_ordinal)
                   (P.context_window_id_allocation w)))
      | R.Item_response_item { item = ri; _ } ->
          bump item
            (Option.bind (J.opt_string (Codex_models.response_item_to_json ri) "id") item_ordinal_of_id)
      | R.Item_retained_context payload -> (
          match retained_context_event_of_json payload with
          | Delivered_assistant_message { retained_source = Some src; _ } ->
              bump item (item_ordinal_of_id src.revision)
          | _ -> ())
      | _ -> ())
    items;
  let next = function None -> 0L | Some v -> Int64.add v 1L in
  (next !item, next !window)

(* stamp_item_ordinals: advance cursor in append order *)
let stamp_item_ordinals next items =
  List.fold_left
    (fun acc it -> max acc (fst (next_model_id_ordinals [ it ])))
    next items

(* initial_context_ids.rs: ids seeded by first session_meta/compacted *)
let context_ids_from_rollout items =
  List.filter_map
    (function
      | R.Item_response_item { item; _ } -> J.opt_string (Codex_models.response_item_to_json item) "id"
      | _ -> None)
    items

(* lib.rs latest_dynamic_tools / latest_disabled_plugin_ids *)
let latest_dynamic_tools items =
  List.fold_left
    (fun acc -> function
      | R.Item_dynamic_tools_updated { tools; _ } -> Some tools | _ -> acc)
    None items

let latest_disabled_plugin_ids items =
  List.fold_left
    (fun acc -> function
      | R.Item_world_state w -> (
          match J.find "disabled_plugin_ids" (Codex_protocol_types.world_state_item_to_json w) with
          | Some (J.Array xs) -> Some (List.filter_map J.as_string xs)
          | _ -> acc)
      | _ -> acc)
    None items

(* sender_user_messages.rs / guardian_history.rs / compaction_checkpoint.rs:
   raw-preserving typed wrappers *)
type sender_user_messages = { messages : J.t list }
type guardian_history_checkpoint = { entries : J.t list; omissions : J.t option }
type compaction_checkpoint = { raw : J.t }

let guardian_history_of_json j =
  match j with
  | J.Array xs -> { entries = xs; omissions = None }
  | _ ->
      {
        entries = J.array_or j "entries";
        omissions = J.find "omissions" j;
      }

(* retained_assistant_messages.rs: delivered assistant texts in order *)
let retained_assistant_texts events =
  List.filter_map
    (function
      | Delivered_assistant_message { raw; _ } -> J.opt_string raw "text"
      | _ -> None)
    events

(* ---- legacy / old-session compatibility (rollout_payload.rs +
   protocol legacy_events.rs) ----
   Old lines may lack ordinal (handled in Codex_rollout), carry unknown
   future item types (Item_unknown, preserved), or predate the tagged
   envelope entirely: a bare session_meta payload or bare response item.
   classify_legacy_line upgrades those to a rollout_item without loss. *)
type legacy_class =
  | Current of R.rollout_item
  | Legacy_bare_session_meta of J.t
  | Legacy_bare_response_item of J.t
  | Legacy_unparseable of string

let classify_legacy_line line =
  match J.of_string_result line with
  | Error e -> Legacy_unparseable e
  | Ok j -> (
      match J.opt_string j "type" with
      | Some _ -> (
          match R.decode_rollout_line j with
          | Ok l -> Current l.item
          | Error _ -> (
              match R.rollout_item_of_json j with
              | Ok it -> Current it
              | Error e -> Legacy_unparseable e))
      | None ->
          if J.find "id" j <> None && J.find "cwd" j <> None then
            Legacy_bare_session_meta j
          else Legacy_bare_response_item j)

(* Parse a whole rollout tolerantly: bad/legacy lines are reported, never
   silently dropped (CONTRACT section 5 version awareness). *)
let parse_rollout_tolerant lines =
  List.map
    (fun line ->
      match R.parse_rollout_line line with
      | Ok l -> Ok l
      | Error e -> Error (e, classify_legacy_line line))
    lines

(* ---- Depth: retained_context.rs full reconciliation (859L) +
   retained_source.rs + sender_user_messages.rs + heartbeat.rs parse.
   Bounded host-owned facts: MAX_FAMILY_RECORDS=8, MAX_RECORD_BYTES=
   16384, MAX_FAMILY_BYTES=65536; eviction by acceptance order,
   incomplete flags set on any eviction; inherited (adopted parent)
   entries precede local without sharing the local counter and make
   verified-answer authorization incomplete. Functional transcription:
   each mutating upstream method returns the new context (+ result). *)
let max_family_records = 8
let max_record_bytes = 16_384
let max_family_bytes = 65_536

type verified_question_answer = { question : string; answer : string }

type verified_answer = {
  va_turn_id : string;
  va_call_id : string;
  questions : verified_question_answer list;
}

type retained_user_message = {
  rum_turn_id : string;
  rum_message_id : string option;
  rum_text : string;
  rum_complete : bool;
  rum_origin : user_input_origin;
  rum_phase : Codex_models.message_phase option;
}

type retained_input_source =
  | Source_local of int64 option
  | Source_inherited

let retained_source_acceptance_order = function
  | Source_local order -> order
  | Source_inherited -> None

type 'a ordered = {
  ord_revision : P.response_item_id option; (* retained_context.rs Ordered.revision *)
  ord_inherited : bool;
  ord_order : int64;
  ord_value : 'a;
}

type retained_context_order = Order_inherited of int64 | Order_local of int64

let ordered_key e =
  if e.ord_inherited then Order_inherited e.ord_order
  else Order_local e.ord_order

let compare_retained_order a b =
  match (a, b) with
  | Order_inherited x, Order_inherited y -> Int64.compare x y
  | Order_local x, Order_local y -> Int64.compare x y
  | Order_inherited _, Order_local _ -> -1
  | Order_local _, Order_inherited _ -> 1

type accepted_file_audio = {
  afa_turn_id : string;
  afa_model : string;
  afa_provider : string;
  afa_file_ids : string list; (* BTreeSet: sorted, deduped *)
}

type guardian_retention_policy = {
  assistant_record_bytes : int option;
  user_record_bytes : int option;
}

type message_retention = {
  retention_thread_id : string;
  retention_policy : guardian_retention_policy;
}

type sender_user_messages_typed = {
  receiver_turn_id : string;
  receiver_message_id : string;
  sender_text : string;
}

type retained_context = {
  rc_accepted_file_audio : accepted_file_audio option;
  rc_verified_answers : verified_answer ordered list;
  rc_verified_answers_incomplete : bool;
  rc_user_messages : retained_user_message ordered list;
  rc_user_messages_incomplete : bool;
  rc_assistant_messages : retained_user_message ordered list;
  rc_message_retention : message_retention option;
  rc_assistant_messages_incomplete : bool;
  rc_next_order : int64;
  rc_sender_deliveries : sender_user_messages_typed ordered list;
}

let retained_context_default =
  { rc_accepted_file_audio = None;
    rc_verified_answers = [];
    rc_verified_answers_incomplete = false;
    rc_user_messages = [];
    (* Default derive: false in memory; missing_message_history=true
       is only the serde default for legacy checkpoints. *)
    rc_user_messages_incomplete = false;
    rc_assistant_messages = [];
    rc_message_retention = None;
    rc_assistant_messages_incomplete = false;
    rc_next_order = 0L;
    rc_sender_deliveries = [] }

let retained_context_new message_retention =
  { retained_context_default with
    rc_message_retention = message_retention;
    rc_user_messages_incomplete = false }

let truncate_floor_char_boundary s max_bytes =
  if String.length s <= max_bytes then s
  else
    let rec back i =
      if i <= 0 then 0
      else if Char.code s.[i] land 0xC0 <> 0x80 then i
      else back (i - 1)
    in
    String.sub s 0 (back max_bytes)

let verified_answer_to_json a =
  J.obj
    [ ("turn_id", J.some (J.String a.va_turn_id));
      ("call_id", J.some (J.String a.va_call_id));
      ("questions",
       J.some
         (J.Array
            (List.map
               (fun q ->
                 J.obj
                   [ ("question", J.some (J.String q.question));
                     ("answer", J.some (J.String q.answer)) ])
               a.questions))) ]

let retained_user_message_to_json m =
  J.obj
    [ ("turn_id", J.some (J.String m.rum_turn_id));
      ("message_id",
       J.some
         (match m.rum_message_id with None -> J.Null | Some s -> J.String s));
      ("text", J.some (J.String m.rum_text));
      ("complete", J.some (J.Bool m.rum_complete));
      ("origin",
       if m.rum_origin = Origin_user then None
       else J.some (J.String (user_input_origin_to_string m.rum_origin)));
      ("phase",
       J.opt
         (fun p -> J.String (Codex_models.message_phase_to_string p))
         m.rum_phase) ]

let accepted_file_audio_to_json a =
  J.obj
    [ ("turn_id", J.some (J.String a.afa_turn_id));
      ("model", J.some (J.String a.afa_model));
      ("provider", J.some (J.String a.afa_provider));
      ("file_ids",
       J.some (J.Array (List.map (fun s -> J.String s) a.afa_file_ids))) ]

let sender_messages_to_json m =
  J.obj
    [ ("receiver_turn_id", J.some (J.String m.receiver_turn_id));
      ("receiver_message_id", J.some (J.String m.receiver_message_id));
      ("text", J.some (J.String m.sender_text)) ]

let ordered_to_json value_to_json e =
  match value_to_json e.ord_value with
  | J.Object fields ->
      J.Object
        ((match e.ord_revision with
          | Some r -> [ ("revision", P.response_item_id_to_json r) ]
          | None -> [])
         @ (if e.ord_inherited then [ ("inherited", J.Bool true) ] else [])
         @ [ ("order", J.int64 e.ord_order) ]
         @ fields)
  | other -> other

let json_len j = String.length (J.to_string j)

(* bound_family_with_limit: sort by key, evict oldest by count then by
   serialized bytes keeping the newest fitting suffix. *)
let bound_family_with_limit value_to_json items incomplete ~max_records
    ~max_bytes =
  let items =
    List.stable_sort
      (fun a b -> compare_retained_order (ordered_key a) (ordered_key b))
      items
  in
  let drop n xs =
    let rec go n = function
      | [] -> []
      | _ :: rest when n > 0 -> go (n - 1) rest
      | xs -> xs
    in
    go n xs
  in
  let count_evicted = max 0 (List.length items - max_records) in
  let incomplete = incomplete || count_evicted <> 0 in
  let items = drop count_evicted items in
  let total =
    json_len (J.Array (List.map (ordered_to_json value_to_json) items))
  in
  if total <= max_bytes then (items, incomplete)
  else
    let rec keep_from_rev bytes keep = function
      | [] -> keep
      | e :: rest ->
          let bytes = bytes + json_len (ordered_to_json value_to_json e) + 1 in
          if bytes > max_bytes then keep else keep_from_rev bytes (keep + 1) rest
    in
    let keep = keep_from_rev 1 0 (List.rev items) in
    let evicted = List.length items - keep in
    (drop evicted items, incomplete || evicted <> 0)

let bound_family value_to_json items incomplete =
  bound_family_with_limit value_to_json items incomplete
    ~max_records:max_family_records ~max_bytes:max_family_bytes

let retained_message_bound max_bytes m =
  if String.length m.rum_text > max_bytes
     || json_len (retained_user_message_to_json m) > max_bytes
  then
    { m with
      rum_text = "";
      rum_complete = false;
      rum_turn_id = truncate_floor_char_boundary m.rum_turn_id 1024;
      rum_message_id =
        Option.map (fun id -> truncate_floor_char_boundary id 1024)
          m.rum_message_id }
  else m

let verified_answer_bound a =
  if json_len (verified_answer_to_json a) > max_record_bytes then
    { questions = [];
      va_turn_id = truncate_floor_char_boundary a.va_turn_id 1024;
      va_call_id = truncate_floor_char_boundary a.va_call_id 1024 }
  else a

let accepted_audio_fits a =
  json_len (accepted_file_audio_to_json a) <= max_record_bytes

let rc_retains_assistant ctx = ctx.rc_message_retention <> None

let rc_retains_user ctx =
  match ctx.rc_message_retention with
  | Some r -> r.retention_policy.user_record_bytes <> None
  | None -> false

let rc_user_record_bytes ctx =
  match ctx.rc_message_retention with
  | Some { retention_policy = { user_record_bytes = Some n; _ }; _ } -> n
  | _ -> max_record_bytes

let rc_elastic_assistant_record_bytes ctx =
  match ctx.rc_message_retention with
  | Some r -> r.retention_policy.assistant_record_bytes
  | None -> None

let rc_assistant_record_bytes ctx =
  Option.value (rc_elastic_assistant_record_bytes ctx)
    ~default:max_record_bytes

let rc_bound_assistant_family ctx =
  let max_records =
    if ctx.rc_message_retention = None then max_family_records else max_int
  in
  let items, incomplete =
    bound_family_with_limit retained_user_message_to_json
      ctx.rc_assistant_messages ctx.rc_assistant_messages_incomplete
      ~max_records ~max_bytes:max_family_bytes
  in
  { ctx with
    rc_assistant_messages = items;
    rc_assistant_messages_incomplete = incomplete }

let rc_bound_user_family ctx =
  let max_records =
    if rc_retains_user ctx then max_int else max_family_records
  in
  let items, incomplete =
    bound_family_with_limit retained_user_message_to_json ctx.rc_user_messages
      ctx.rc_user_messages_incomplete ~max_records ~max_bytes:max_family_bytes
  in
  { ctx with rc_user_messages = items; rc_user_messages_incomplete = incomplete }

let rc_bound_sender_deliveries ctx =
  let items, _ =
    bound_family_with_limit sender_messages_to_json ctx.rc_sender_deliveries
      false ~max_records:max_family_records
      ~max_bytes:(max_family_bytes * max_family_records)
  in
  { ctx with rc_sender_deliveries = items }

let rc_empty_with_same_limits ctx =
  retained_context_new ctx.rc_message_retention

let rc_fixed_message_view ctx =
  if List.length ctx.rc_assistant_messages <= max_family_records
     && List.length ctx.rc_user_messages <= max_family_records
     && rc_assistant_record_bytes ctx <= max_record_bytes
     && rc_user_record_bytes ctx <= max_record_bytes
  then ctx
  else
    let bound_entries entries =
      List.map
        (fun e ->
          { e with ord_value = retained_message_bound max_record_bytes e.ord_value })
        entries
    in
    { ctx with
      rc_message_retention = None;
      rc_assistant_messages = bound_entries ctx.rc_assistant_messages;
      rc_user_messages = bound_entries ctx.rc_user_messages }
    |> rc_bound_assistant_family |> rc_bound_user_family

let rc_accepted_file_audio ctx ~model ~provider =
  match ctx.rc_accepted_file_audio with
  | Some a when a.afa_model = model && a.afa_provider = provider -> Some a
  | _ -> None

let rc_sender_user_messages ctx =
  match List.rev ctx.rc_sender_deliveries with
  | e :: _ -> Some e.ord_value
  | [] -> None

let sender_messages_bound m =
  { m with
    receiver_turn_id = truncate_floor_char_boundary m.receiver_turn_id 128;
    receiver_message_id =
      truncate_floor_char_boundary m.receiver_message_id 128 }

let rc_record_order ctx acceptance_order =
  let order = Option.value acceptance_order ~default:ctx.rc_next_order in
  let next = max ctx.rc_next_order (Int64.succ order) in
  ({ ctx with rc_next_order = next }, order)

let rc_reserve_order ctx =
  let order = ctx.rc_next_order in
  ({ ctx with rc_next_order = Int64.succ order }, order)

let rc_record_sender_user_messages ctx ~user_input_order messages =
  match messages with
  | None -> (ctx, false)
  | Some messages ->
      if List.exists
           (fun e ->
             e.ord_value.receiver_message_id = messages.receiver_message_id)
           ctx.rc_sender_deliveries
      then (ctx, false)
      else
        let ctx, order = rc_record_order ctx user_input_order in
        let ctx =
          { ctx with
            rc_sender_deliveries =
              ctx.rc_sender_deliveries
              @ [ { ord_revision = None;
                    ord_inherited = false;
                    ord_order = order;
                    ord_value = sender_messages_bound messages } ] }
        in
        (rc_bound_sender_deliveries ctx, true)

let rc_verified_answers ctx =
  List.map (fun e -> e.ord_value) ctx.rc_verified_answers

let rc_verified_answers_complete ctx =
  (not ctx.rc_verified_answers_incomplete)
  && List.for_all
       (fun e -> e.ord_value.questions <> [])
       ctx.rc_verified_answers

let rc_has_missing_user_messages ctx = ctx.rc_user_messages_incomplete

let rc_user_messages_complete ctx =
  (not (rc_has_missing_user_messages ctx))
  && List.for_all (fun e -> e.ord_value.rum_complete) ctx.rc_user_messages

let rc_mark_user_messages_incomplete ctx =
  { ctx with rc_user_messages_incomplete = true }

let rc_has_inherited_user_messages ctx =
  List.exists (fun e -> e.ord_inherited) ctx.rc_user_messages

type retained_context_entry =
  | Entry_user_message of retained_user_message
  | Entry_assistant_message of retained_user_message
  | Entry_verified_answer of verified_answer

let rc_ordered_entries ctx =
  let entries =
    List.map
      (fun e -> (ordered_key e, Entry_verified_answer e.ord_value))
      ctx.rc_verified_answers
    @ List.map
        (fun e -> (ordered_key e, Entry_user_message e.ord_value))
        ctx.rc_user_messages
    @ List.map
        (fun e -> (ordered_key e, Entry_assistant_message e.ord_value))
        ctx.rc_assistant_messages
  in
  List.stable_sort
    (fun (a, _) (b, _) -> compare_retained_order a b)
    entries

(* heartbeat.rs Heartbeat::parse *)
type heartbeat = {
  automation_id : string;
  heartbeat_timestamp : string;
  instructions : string;
}

let heartbeat_parse text =
  let lines = List.length (String.split_on_char '\n' text) in
  if String.length text + (lines * 6) + 64 > 3600 then None
  else
    let strip_suffix suf s =
      let ls = String.length s and ln = String.length suf in
      if ls >= ln && String.sub s (ls - ln) ln = suf then
        Some (String.sub s 0 (ls - ln))
      else None
    in
    let strip_prefix pre s =
      let ls = String.length s and ln = String.length pre in
      if ls >= ln && String.sub s 0 ln = pre then
        Some (String.sub s ln (ls - ln))
      else None
    in
    let split_once sep s =
      let ls = String.length s and ln = String.length sep in
      let rec go i =
        if i + ln > ls then None
        else if String.sub s i ln = sep then
          Some (String.sub s 0 i, String.sub s (i + ln) (ls - i - ln))
        else go (i + 1)
      in
      go 0
    in
    let text =
      match strip_suffix "\n" text with Some t -> t | None -> text
    in
    match strip_prefix "<heartbeat>\n  <automation_id>" text with
    | None -> None
    | Some rest -> (
        match split_once "</automation_id>\n  <current_time_iso>" rest with
        | None -> None
        | Some (automation_id, rest) -> (
            match split_once "</current_time_iso>\n  <instructions>\n" rest with
            | None -> None
            | Some (timestamp, rest) -> (
                match strip_suffix "\n  </instructions>\n</heartbeat>" rest with
                | None -> None
                | Some instructions ->
                    let id_ok =
                      automation_id <> ""
                      && String.length automation_id <= 128
                      && String.for_all
                           (fun c ->
                             (c >= 'a' && c <= 'z')
                             || (c >= 'A' && c <= 'Z')
                             || (c >= '0' && c <= '9')
                             || c = '-' || c = '_')
                           automation_id
                    in
                    let ts_ok =
                      timestamp <> ""
                      && String.length timestamp <= 64
                      && String.for_all
                           (fun c ->
                             (c >= '0' && c <= '9')
                             || List.mem c [ 'T'; 'Z'; ':'; '.'; '+'; '-' ])
                           timestamp
                    in
                    if id_ok && ts_ok then
                      Some { automation_id; heartbeat_timestamp = timestamp;
                             instructions }
                    else None)))

(* retained_source.rs typed source *)
type retained_source_role = Role_user | Role_assistant

let retained_source_role_to_string = function
  | Role_user -> "user" | Role_assistant -> "assistant"

type retained_source_full = {
  source_message_id : string;
  source_turn_id : string;
  source_role : retained_source_role;
  source_revision : P.response_item_id; (* retained_source.rs revision *)
  source_complete : bool;
}

let ordered_source role (e : retained_user_message ordered) =
  match (e.ord_value.rum_message_id, e.ord_revision) with
  | Some message_id, Some revision ->
      Some
        { source_message_id = message_id;
          source_turn_id = e.ord_value.rum_turn_id;
          source_role = role;
          source_revision = revision;
          source_complete = e.ord_value.rum_complete }
  | _ -> None

let rc_next_inherited_order ctx =
  List.fold_left
    (fun acc e ->
      if e.ord_inherited then max acc (Int64.succ e.ord_order) else acc)
    0L (ctx.rc_user_messages @ ctx.rc_assistant_messages)

(* record_user_message; [next_revision] = ThreadContextIds::next_item
   ("retained") supplied by caller. Returns (ctx, source option). *)
let rc_record_user_message ctx ~next_revision message source =
  let message = retained_message_bound (rc_user_record_bytes ctx) message in
  let inherited = source = Source_inherited in
  let heartbeat_dup =
    if message.rum_complete && message.rum_origin = Origin_heartbeat then
      match heartbeat_parse message.rum_text with
      | None -> None
      | Some current ->
          let rec scan = function
            | [] -> None
            | e :: rest ->
                if e.ord_inherited = inherited
                   && e.ord_value.rum_origin = Origin_heartbeat
                then
                  match heartbeat_parse e.ord_value.rum_text with
                  | None -> None
                  | Some previous ->
                      if previous.automation_id = current.automation_id then
                        if e.ord_value.rum_complete
                           && previous.instructions = current.instructions
                        then Some e
                        else None
                      else scan rest
                else scan rest
          in
          scan (List.rev ctx.rc_user_messages)
    else None
  in
  match heartbeat_dup with
  | Some e ->
      let src =
        if e.ord_value.rum_message_id = message.rum_message_id
           && e.ord_value.rum_turn_id = message.rum_turn_id
        then ordered_source Role_user e
        else None
      in
      (ctx, src)
  | None ->
      let ctx =
        { ctx with
          rc_verified_answers_incomplete =
            ctx.rc_verified_answers_incomplete || inherited }
      in
      let existing =
        List.find_opt
          (fun e ->
            message.rum_message_id <> None
            && e.ord_value.rum_message_id = message.rum_message_id)
          ctx.rc_user_messages
      in
      (match existing with
       | Some e when e.ord_value = message && e.ord_inherited = inherited ->
           (ctx, ordered_source Role_user e)
       | _ ->
           let ctx =
             match existing with
             | None -> ctx
             | Some e ->
                 { ctx with
                   rc_user_messages =
                     List.filter (fun x -> x != e) ctx.rc_user_messages }
           in
           let ctx, order =
             if inherited then (ctx, rc_next_inherited_order ctx)
             else rc_record_order ctx (retained_source_acceptance_order source)
           in
           let revision =
             match message.rum_message_id with
             | Some _ -> Some (next_revision ())
             | None -> None
           in
           let entry =
             { ord_revision = revision;
               ord_inherited = inherited;
               ord_order = order;
               ord_value = message }
           in
           let ctx =
             { ctx with rc_user_messages = ctx.rc_user_messages @ [ entry ] }
           in
           (rc_bound_user_family ctx, ordered_source Role_user entry))

let rc_recover_user_message_excerpts ctx excerpt_for_id =
  let max_bytes = rc_user_record_bytes ctx in
  let ctx =
    { ctx with
      rc_user_messages =
        List.map
          (fun e ->
            let m = e.ord_value in
            if m.rum_text = "" && not m.rum_complete then
              match
                Option.bind m.rum_message_id excerpt_for_id
              with
              | Some text ->
                  { e with
                    ord_value =
                      retained_message_bound max_bytes { m with rum_text = text } }
              | None -> e
            else e)
          ctx.rc_user_messages }
  in
  rc_bound_user_family ctx

type retained_event_typed =
  | Event_accepted_file_audio of accepted_file_audio
  | Event_verified_answer of {
      answer : verified_answer;
      acceptance_order : int64 option;
    }
  | Event_delivered_assistant_message of {
      message : retained_user_message;
      acceptance_order : int64;
      retained_source : retained_source_full option;
    }

(* record_and_capture; returns (ctx, recorded, captured_source) *)
let rc_record_event ctx ~next_revision event =
  match event with
  | Event_accepted_file_audio evidence ->
      if (not (accepted_audio_fits evidence))
         || ctx.rc_accepted_file_audio = Some evidence
      then (ctx, false, None)
      else
        ( { ctx with rc_accepted_file_audio = Some evidence }, true, None )
  | Event_verified_answer { answer; acceptance_order } ->
      let answer = verified_answer_bound answer in
      let existing =
        List.find_opt
          (fun e ->
            e.ord_value.va_turn_id = answer.va_turn_id
            && e.ord_value.va_call_id = answer.va_call_id)
          ctx.rc_verified_answers
      in
      (match existing with
       | Some e when e.ord_value = answer -> (ctx, false, None)
       | _ ->
           let ctx =
             match existing with
             | None -> ctx
             | Some e ->
                 { ctx with
                   rc_verified_answers =
                     List.filter (fun x -> x != e) ctx.rc_verified_answers }
           in
           let ctx, order = rc_record_order ctx acceptance_order in
           let items, incomplete =
             bound_family verified_answer_to_json
               (ctx.rc_verified_answers
                @ [ { ord_revision = None;
                      ord_inherited = false;
                      ord_order = order;
                      ord_value = answer } ])
               ctx.rc_verified_answers_incomplete
           in
           ( { ctx with
               rc_verified_answers = items;
               rc_verified_answers_incomplete = incomplete },
             true, None ))
  | Event_delivered_assistant_message
      { message; acceptance_order; retained_source } ->
      let message =
        retained_message_bound (rc_assistant_record_bytes ctx) message
      in
      let existing =
        List.find_opt
          (fun e ->
            message.rum_message_id <> None && e.ord_value = message
            && not e.ord_inherited)
          ctx.rc_assistant_messages
      in
      (match existing with
       | Some e -> (ctx, false, ordered_source Role_assistant e)
       | None ->
           let ctx, order = rc_record_order ctx (Some acceptance_order) in
           (* record_assistant_message_with_revision: a host-captured
              source revision is reused on replay, never re-minted. *)
           let revision =
             match (message.rum_message_id, retained_source) with
             | Some _, Some source -> Some source.source_revision
             | Some _, None -> Some (next_revision ())
             | None, _ -> None
           in
           let entry =
             { ord_revision = revision;
               ord_inherited = false;
               ord_order = order;
               ord_value = message }
           in
           let ctx =
             { ctx with
               rc_assistant_messages = ctx.rc_assistant_messages @ [ entry ] }
           in
           ( rc_bound_assistant_family ctx, true,
             ordered_source Role_assistant entry ))

let rc_retain_answers ctx keep =
  { ctx with
    rc_verified_answers =
      List.filter (fun e -> keep e.ord_value) ctx.rc_verified_answers }

(* rollback: boundary by acceptance order or first removed message id;
   otherwise turn-id filtering with inherited preservation rules. *)
let rc_rollback ctx ~turn_ids ~first_removed_message_id ~source =
  let ctx =
    { ctx with
      rc_accepted_file_audio =
        (match ctx.rc_accepted_file_audio with
         | Some a when List.mem a.afa_turn_id turn_ids -> None
         | other -> other) }
  in
  let boundary =
    match retained_source_acceptance_order source with
    | Some order -> Some (Order_local order)
    | None ->
        Option.bind first_removed_message_id (fun id ->
            Option.map ordered_key
              (List.find_opt
                 (fun e -> e.ord_value.rum_message_id = Some id)
                 ctx.rc_user_messages))
  in
  match boundary with
  | Some boundary ->
      let before e = compare_retained_order (ordered_key e) boundary < 0 in
      { ctx with
        rc_sender_deliveries = List.filter before ctx.rc_sender_deliveries;
        rc_verified_answers = List.filter before ctx.rc_verified_answers;
        rc_user_messages = List.filter before ctx.rc_user_messages;
        rc_assistant_messages = List.filter before ctx.rc_assistant_messages }
  | None ->
      let inherited_source = source = Source_inherited in
      { ctx with
        rc_user_messages_incomplete =
          ctx.rc_user_messages_incomplete
          || first_removed_message_id <> None
          || List.exists
               (fun e -> List.mem e.ord_value.rum_turn_id turn_ids)
               ctx.rc_user_messages;
        rc_verified_answers =
          List.filter
            (fun e ->
              (not inherited_source)
              && not (List.mem e.ord_value.va_turn_id turn_ids))
            ctx.rc_verified_answers;
        rc_sender_deliveries =
          List.filter
            (fun e ->
              (not inherited_source)
              && not (List.mem e.ord_value.receiver_turn_id turn_ids))
            ctx.rc_sender_deliveries;
        rc_assistant_messages =
          List.filter
            (fun e ->
              ((not inherited_source) || e.ord_inherited)
              && not (List.mem e.ord_value.rum_turn_id turn_ids))
            ctx.rc_assistant_messages;
        rc_user_messages =
          List.filter
            (fun e ->
              ((not inherited_source) || e.ord_inherited)
              && not (List.mem e.ord_value.rum_turn_id turn_ids))
            ctx.rc_user_messages }

(* restore: checkpoint (or empty+incomplete) re-bounded under current
   retention limits; next_order repaired from surviving entries and
   surviving-item metadata orders supplied by caller. *)
let rc_restore ctx ~checkpoint ~surviving_sender_messages
    ~surviving_user_input_orders =
  let retention = ctx.rc_message_retention in
  let base =
    match checkpoint with
    | Some c -> c
    | None ->
        { retained_context_default with rc_user_messages_incomplete = true }
  in
  let ctx = { base with rc_message_retention = retention } in
  let ctx =
    { ctx with
      rc_accepted_file_audio =
        (match ctx.rc_accepted_file_audio with
         | Some a when not (accepted_audio_fits a) -> None
         | other -> other) }
  in
  let bump ctx order =
    { ctx with rc_next_order = max ctx.rc_next_order (Int64.succ order) }
  in
  let ctx =
    List.fold_left
      (fun ctx e -> bump ctx e.ord_order)
      { ctx with
        rc_verified_answers =
          List.map
            (fun e -> { e with ord_value = verified_answer_bound e.ord_value })
            ctx.rc_verified_answers }
      ctx.rc_verified_answers
  in
  let repair entries max_bytes ctx =
    List.fold_left
      (fun ctx e ->
        let ctx =
          { ctx with
            rc_verified_answers_incomplete =
              ctx.rc_verified_answers_incomplete || e.ord_inherited }
        in
        if e.ord_inherited then ctx else bump ctx e.ord_order)
      { ctx with
        rc_user_messages =
          (if entries = `User then
             List.map
               (fun e ->
                 { e with
                   ord_value = retained_message_bound max_bytes e.ord_value })
               ctx.rc_user_messages
           else ctx.rc_user_messages);
        rc_assistant_messages =
          (if entries = `Assistant then
             List.map
               (fun e ->
                 { e with
                   ord_value = retained_message_bound max_bytes e.ord_value })
               ctx.rc_assistant_messages
           else ctx.rc_assistant_messages) }
      (match entries with
       | `User -> ctx.rc_user_messages
       | `Assistant -> ctx.rc_assistant_messages)
  in
  let ctx = repair `User (rc_user_record_bytes ctx) ctx in
  let ctx = repair `Assistant (rc_assistant_record_bytes ctx) ctx in
  let ctx =
    List.fold_left
      (fun ctx e -> bump ctx e.ord_order)
      { ctx with
        rc_sender_deliveries =
          List.map
            (fun e -> { e with ord_value = sender_messages_bound e.ord_value })
            ctx.rc_sender_deliveries }
      ctx.rc_sender_deliveries
  in
  let ctx = rc_bound_sender_deliveries ctx in
  let ctx =
    List.fold_left
      (fun ctx (order, messages) ->
        fst (rc_record_sender_user_messages ctx ~user_input_order:order
               (Some messages)))
      ctx surviving_sender_messages
  in
  let ctx =
    List.fold_left (fun ctx order -> bump ctx order) ctx
      surviving_user_input_orders
  in
  let items, incomplete =
    bound_family verified_answer_to_json ctx.rc_verified_answers
      ctx.rc_verified_answers_incomplete
  in
  { ctx with
    rc_verified_answers = items;
    rc_verified_answers_incomplete = incomplete }
  |> rc_bound_user_family |> rc_bound_assistant_family

let rc_restore_source_revision ctx (source : retained_source_full) =
  let update entries =
    let found = ref false in
    let entries =
      List.map
        (fun e ->
          if (not !found)
             && e.ord_value.rum_message_id = Some source.source_message_id
             && e.ord_value.rum_turn_id = source.source_turn_id
             && e.ord_value.rum_complete = source.source_complete
          then begin
            found := true;
            { e with ord_revision = Some source.source_revision }
          end
          else e)
        entries
    in
    (entries, !found)
  in
  match source.source_role with
  | Role_user ->
      let entries, found = update ctx.rc_user_messages in
      ({ ctx with rc_user_messages = entries }, found)
  | Role_assistant ->
      let entries, found = update ctx.rc_assistant_messages in
      ({ ctx with rc_assistant_messages = entries }, found)

(* RetainedContext checkpoint JSON (serde field names verbatim;
   verified_answers_incomplete serializes as "incomplete") *)
let retained_context_to_json ctx =
  J.obj
    [ ("accepted_file_audio",
       J.opt accepted_file_audio_to_json ctx.rc_accepted_file_audio);
      ("verified_answers",
       J.some
         (J.Array
            (List.map (ordered_to_json verified_answer_to_json)
               ctx.rc_verified_answers)));
      ("incomplete", J.some (J.Bool ctx.rc_verified_answers_incomplete));
      ("user_messages",
       J.some
         (J.Array
            (List.map (ordered_to_json retained_user_message_to_json)
               ctx.rc_user_messages)));
      ("user_messages_incomplete",
       J.some (J.Bool ctx.rc_user_messages_incomplete));
      ("assistant_messages",
       J.some
         (J.Array
            (List.map (ordered_to_json retained_user_message_to_json)
               ctx.rc_assistant_messages)));
      ("message_retention",
       J.opt
         (fun r ->
           J.obj
             [ ("thread_id", J.some (J.String r.retention_thread_id));
               ("assistant_record_bytes",
                J.opt J.int r.retention_policy.assistant_record_bytes);
               ("user_record_bytes",
                J.opt J.int r.retention_policy.user_record_bytes) ])
         ctx.rc_message_retention);
      ("assistant_messages_incomplete",
       J.some (J.Bool ctx.rc_assistant_messages_incomplete));
      ("next_order", J.some (J.int64 ctx.rc_next_order));
      ("sender_deliveries",
       if ctx.rc_sender_deliveries = [] then None
       else
         J.some
           (J.Array
              (List.map (ordered_to_json sender_messages_to_json)
                 ctx.rc_sender_deliveries))) ]

let retained_user_message_of_json j =
  { rum_turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
    rum_message_id = J.opt_string j "message_id";
    rum_text = Option.value (J.opt_string j "text") ~default:"";
    rum_complete = J.bool_or j "complete" false;
    rum_origin =
      (match J.opt_string j "origin" with
       | Some "heartbeat" -> Origin_heartbeat
       | _ -> Origin_user);
    rum_phase =
      Option.bind (J.opt_string j "phase")
        Codex_models.message_phase_of_string }

let verified_answer_of_json j =
  { va_turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
    va_call_id = Option.value (J.opt_string j "call_id") ~default:"";
    questions =
      List.map
        (fun q ->
          { question = Option.value (J.opt_string q "question") ~default:"";
            answer = Option.value (J.opt_string q "answer") ~default:"" })
        (J.array_or j "questions") }

let ordered_of_json value_of_json j =
  { ord_revision =
      Option.bind (J.find "revision" j) P.response_item_id_of_json;
    ord_inherited = J.bool_or j "inherited" false;
    ord_order = J.int64_or j "order" 0L;
    ord_value = value_of_json j }

let retained_context_of_json j =
  { rc_accepted_file_audio =
      (match J.find "accepted_file_audio" j with
       | Some (J.Object _ as a) ->
           Some
             { afa_turn_id = Option.value (J.opt_string a "turn_id") ~default:"";
               afa_model = Option.value (J.opt_string a "model") ~default:"";
               afa_provider =
                 Option.value (J.opt_string a "provider") ~default:"";
               afa_file_ids =
                 List.sort_uniq String.compare (J.string_list a "file_ids") }
       | _ -> None);
    rc_verified_answers =
      List.map (ordered_of_json verified_answer_of_json)
        (J.array_or j "verified_answers");
    rc_verified_answers_incomplete = J.bool_or j "incomplete" false;
    rc_user_messages =
      List.map (ordered_of_json retained_user_message_of_json)
        (J.array_or j "user_messages");
    rc_user_messages_incomplete =
      J.bool_or j "user_messages_incomplete" true;
    rc_assistant_messages =
      List.map (ordered_of_json retained_user_message_of_json)
        (J.array_or j "assistant_messages");
    rc_message_retention =
      (match J.find "message_retention" j with
       | Some (J.Object _ as r) ->
           Some
             { retention_thread_id =
                 Option.value (J.opt_string r "thread_id") ~default:"";
               retention_policy =
                 { assistant_record_bytes =
                     Option.map Int64.to_int
                       (J.opt_int64 r "assistant_record_bytes");
                   user_record_bytes =
                     Option.map Int64.to_int
                       (J.opt_int64 r "user_record_bytes") } }
       | _ -> None);
    rc_assistant_messages_incomplete =
      J.bool_or j "assistant_messages_incomplete" false;
    rc_next_order = J.int64_or j "next_order" 0L;
    rc_sender_deliveries =
      List.map
        (ordered_of_json (fun m ->
             { receiver_turn_id =
                 Option.value (J.opt_string m "receiver_turn_id") ~default:"";
               receiver_message_id =
                 Option.value (J.opt_string m "receiver_message_id")
                   ~default:"";
               sender_text =
                 Option.value (J.opt_string m "text") ~default:"" }))
        (J.array_or j "sender_deliveries") }

(* ---- Precision round (T2 long tail, 2026-12-23): history/rollout/state
   registered precision items transcribed as real semantics.
   Upstream: protocol/src/{response_item_id,context_window_id}.rs,
   utils/model-facing-id/src/lib.rs, thread-context-ids/src/lib.rs,
   history/src/{compaction_checkpoint,compaction_resume_metadata,
   guardian_history,initial_context_ids,model_id_ordinals,
   reconciled_retained_context,retained_assistant_messages,
   retained_source,sender_user_messages,rollout_payload}.rs,
   history/src/lib.rs (latest_dynamic_tools/latest_disabled_plugin_ids/
   multi_agent_version_from_items).
   Reuse: UUIDv7 engine from Codex_ids (ococ-pattern random_bytes);
   no ococ surface fits (opencode ids carry opencode semantics). ---- *)

module Proto = Codex_protocol_types
module Models = Codex_models

(* model-facing-id: canonical definition in Codex_event_payloads
   (round 3, so session_meta/compacted window ids share the type);
   aliased here for existing callers. *)
type model_facing_id = P.model_facing_id = {
  mfi_salt : string;
  mfi_ordinal : int64;
  mfi_value : int64;
}

let model_facing_id_to_json = P.model_facing_id_to_json
let model_facing_id_of_json = P.model_facing_id_of_json
let model_facing_id_digits = P.model_facing_id_digits
let model_facing_id_to_string = P.model_facing_id_to_string

(* ResponseItemId: canonical in Codex_event_payloads (round 4);
   aliased here for existing callers. *)
type response_item_id_allocation = P.response_item_id_allocation = {
  alloc_prefix : string option;
  alloc_model_id : model_facing_id;
  alloc_suffix : string option;
}

type response_item_id = P.response_item_id =
  | Item_id_text of string
  | Item_id_generated of {
      gen_id : string;
      gen_allocation : response_item_id_allocation;
    }

let allocation_to_json = P.allocation_to_json
let allocation_of_json = P.allocation_of_json
let response_item_id_to_json = P.response_item_id_to_json
let response_item_id_of_json = P.response_item_id_of_json
let response_item_id_as_str = P.response_item_id_as_str
let response_item_id_allocation = P.response_item_id_allocation
let item_ordinal = P.item_ordinal
let response_item_id_with_suffix = P.response_item_id_with_suffix
let response_item_id_generated = P.response_item_id_generated
let response_item_id_with_allocation = P.response_item_id_with_allocation
let response_item_id_with_generation_prefix =
  P.response_item_id_with_generation_prefix

let response_item_id_for_admitted_user_input =
  P.response_item_id_for_admitted_user_input

let response_item_id_user_message_item_id =
  P.response_item_id_user_message_item_id

let response_item_id_is_admitted_user_input =
  P.response_item_id_is_admitted_user_input

let response_item_id_is_prefixed = P.response_item_id_is_prefixed

(* ContextWindowId: canonical definition in Codex_event_payloads
   (round 3); aliased here. allocation() only when salt = "window";
   validated() re-parses Text as UUIDv7 and drops Generated with a
   foreign salt. *)
type context_window_id = P.context_window_id =
  | Window_text of string
  | Window_generated of model_facing_id

let context_window_id_to_json = P.context_window_id_to_json
let context_window_id_of_json = P.context_window_id_of_json
let context_window_id_allocation = P.context_window_id_allocation
let context_window_id_parse = P.context_window_id_parse
let context_window_id_validated = P.context_window_id_validated
let context_window_id_to_string = P.context_window_id_to_string
let context_window_id_new_uuid_v7 = P.context_window_id_new_uuid_v7

(* thread-context-ids Allocator::Uuid: next_item = kind_uuidv7,
   next_window = UUIDv7, user_input_response_id = msg_input_uuid.
   request_ids (UUIDv5) needs SHA-1; see uuid_v5 below. *)
let thread_context_ids_next_item kind =
  response_item_id_with_suffix kind (Codex_ids.new_uuid_v7 ())

let thread_context_ids_next_window () = context_window_id_new_uuid_v7 ()
let thread_context_ids_next_turn_item_id () = Codex_ids.new_uuid_v7 ()

let thread_context_ids_user_input_response_id uuid =
  Some (response_item_id_for_admitted_user_input uuid)

(* SHA-1 engine carried from ococ lib/project_id.ml sha1_hex (no
   opencode semantics; CONTRACT 6 forbids a dune dep on ococ lib).
   Needed for Uuid::new_v5 in thread-context-ids request_ids. *)
let sha1_bytes text =
  let module I = Int32 in
  let ( +: ) = I.add in
  let ( ^: ) = I.logxor in
  let ( &: ) = I.logand in
  let ( |: ) = I.logor in
  let ( ~: ) = I.lognot in
  let rol x n = I.logor (I.shift_left x n) (I.shift_right_logical x (32 - n)) in
  let len = String.length text in
  let bitlen = Int64.mul (Int64.of_int len) 8L in
  let pad_len = (56 - ((len + 1) mod 64) + 64) mod 64 in
  let total = len + 1 + pad_len + 8 in
  let msg = Bytes.make total '\x00' in
  Bytes.blit_string text 0 msg 0 len;
  Bytes.set msg len '\x80';
  for i = 0 to 7 do
    Bytes.set msg (total - 1 - i)
      (Char.chr
         (Int64.to_int (Int64.logand (Int64.shift_right_logical bitlen (8 * i)) 0xffL)))
  done;
  let h = [| 0x67452301l; 0xefcdab89l; 0x98badcfel; 0x10325476l; 0xc3d2e1f0l |] in
  let w = Array.make 80 0l in
  for block = 0 to total / 64 - 1 do
    for i = 0 to 15 do
      let o = block * 64 + i * 4 in
      w.(i) <-
        I.logor
          (I.shift_left (I.of_int (Char.code (Bytes.get msg o))) 24)
          (I.logor
             (I.shift_left (I.of_int (Char.code (Bytes.get msg (o + 1)))) 16)
             (I.logor
                (I.shift_left (I.of_int (Char.code (Bytes.get msg (o + 2)))) 8)
                (I.of_int (Char.code (Bytes.get msg (o + 3))))))
    done;
    for i = 16 to 79 do
      w.(i) <- rol (w.(i - 3) ^: w.(i - 8) ^: w.(i - 14) ^: w.(i - 16)) 1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) in
    for i = 0 to 79 do
      let f, k =
        if i < 20 then ((!b &: !c) |: (~: !b &: !d), 0x5a827999l)
        else if i < 40 then (!b ^: !c ^: !d, 0x6ed9eba1l)
        else if i < 60 then ((!b &: !c) |: (!b &: !d) |: (!c &: !d), 0x8f1bbcdcl)
        else (!b ^: !c ^: !d, 0xca62c1d6l)
      in
      let tmp = rol !a 5 +: f +: !e +: k +: w.(i) in
      e := !d;
      d := !c;
      c := rol !b 30;
      b := !a;
      a := tmp
    done;
    h.(0) <- h.(0) +: !a;
    h.(1) <- h.(1) +: !b;
    h.(2) <- h.(2) +: !c;
    h.(3) <- h.(3) +: !d;
    h.(4) <- h.(4) +: !e
  done;
  let out = Bytes.create 20 in
  Array.iteri
    (fun i v ->
      for j = 0 to 3 do
        Bytes.set out (i * 4 + j)
          (Char.chr
             (Int32.to_int
                (I.logand (I.shift_right_logical v (24 - 8 * j)) 0xffl)))
      done)
    h;
  Bytes.to_string out

let uuid_bytes_of_string s =
  match Codex_ids.normalize_uuid s with
  | Error _ -> None
  | Ok uuid ->
      let hex = String.concat "" (String.split_on_char '-' uuid) in
      let digit c =
        if c >= '0' && c <= '9' then Char.code c - Char.code '0'
        else Char.code c - Char.code 'a' + 10
      in
      Some
        (String.init 16 (fun i ->
             Char.chr ((digit hex.[2 * i] * 16) + digit hex.[2 * i + 1])))

(* Uuid::new_v5(namespace, name): SHA-1, version 5, variant 10xx. *)
let uuid_v5 namespace_uuid name =
  match uuid_bytes_of_string namespace_uuid with
  | None -> None
  | Some ns ->
      let digest = sha1_bytes (ns ^ name) in
      let b = Bytes.of_string (String.sub digest 0 16) in
      Bytes.set b 6 (Char.chr ((Char.code (Bytes.get b 6) land 0x0f) lor 0x50));
      Bytes.set b 8 (Char.chr ((Char.code (Bytes.get b 8) land 0x3f) lor 0x80));
      let hex =
        String.concat ""
          (List.init 16 (fun i -> Printf.sprintf "%02x" (Char.code (Bytes.get b i))))
      in
      Some
        (Printf.sprintf "%s-%s-%s-%s-%s" (String.sub hex 0 8) (String.sub hex 8 4)
           (String.sub hex 12 4) (String.sub hex 16 4) (String.sub hex 20 12))

let uuid_namespace_oid = "6ba7b810-9dad-11d1-80b4-00c04fd430c8"

(* request_ids(thread): namespace = v5(OID, thread string);
   id_by_content(kind, content) = kind_v5(namespace, content). *)
let thread_context_ids_request_namespace thread_id =
  uuid_v5 uuid_namespace_oid thread_id

let request_id_by_content namespace kind content =
  Option.map
    (fun uuid -> response_item_id_with_suffix kind uuid)
    (Option.bind namespace (fun ns -> uuid_v5 ns content))

(* compaction_resume_metadata.rs full typed shape. Skip rules:
   next_item_ordinal/rejected_audio_file_ids(empty)/spawn_environment_grant/
   dynamic_tools/observation_clock_floor_ms/turn_attribution skip when
   absent; multi_agent_version/last_started_turn_id/previous_turn_settings
   always serialize (null when None). Field order = declaration. *)
type spawn_environment_grant = {
  grant_thread_id : string;
  grant_environment_ids : string list;
}

type dynamic_tools_snapshot = {
  snapshot_thread_id : string;
  snapshot_tools : Proto.dynamic_tool_spec list;
}

type previous_turn_settings = {
  prev_model : string;
  prev_cyber_access_program : Proto.cyber_access_program option;
  prev_comp_hash : string option;
  prev_realtime_active : bool option;
}

type compaction_resume_metadata_full = {
  crm_next_item_ordinal : int64 option;
  crm_rejected_audio_file_ids : string list; (* BTreeSet: sorted, deduped *)
  crm_spawn_environment_grant : spawn_environment_grant option;
  crm_dynamic_tools : dynamic_tools_snapshot option;
  crm_observation_clock_floor_ms : int64 option;
  crm_multi_agent_version : Proto.multi_agent_version option;
  crm_last_started_turn_id : string option;
  crm_turn_attribution : Proto.turn_attribution option;
  crm_previous_turn_settings : previous_turn_settings option;
}

let compaction_resume_metadata_full_of_json j =
  { crm_next_item_ordinal = J.opt_int64 j "next_item_ordinal";
    crm_rejected_audio_file_ids =
      List.sort_uniq String.compare (J.string_list j "rejected_audio_file_ids");
    crm_spawn_environment_grant =
      (match J.find "spawn_environment_grant" j with
       | Some (J.Object _ as g) ->
           Some
             { grant_thread_id = Option.value (J.opt_string g "thread_id") ~default:"";
               grant_environment_ids = J.string_list g "environment_ids" }
       | _ -> None);
    crm_dynamic_tools =
      (match J.find "dynamic_tools" j with
       | Some (J.Object _ as d) ->
           Some
             { snapshot_thread_id =
                 Option.value (J.opt_string d "thread_id") ~default:"";
               snapshot_tools =
                 List.filter_map
                   (fun x ->
                     match Proto.dynamic_tool_spec_of_json x with
                     | Ok v -> Some v
                     | Error _ -> None)
                   (J.array_or d "tools") }
       | _ -> None);
    crm_observation_clock_floor_ms = J.opt_int64 j "observation_clock_floor_ms";
    crm_multi_agent_version =
      Option.bind (J.opt_string j "multi_agent_version")
        Proto.multi_agent_version_of_string;
    crm_last_started_turn_id = J.opt_string j "last_started_turn_id";
    crm_turn_attribution =
      (match J.find "turn_attribution" j with
       | Some (J.Object _ as a) -> Some (Proto.turn_attribution_of_json a)
       | _ -> None);
    crm_previous_turn_settings =
      (match J.find "previous_turn_settings" j with
       | Some (J.Object _ as p) ->
           Some
             { prev_model = Option.value (J.opt_string p "model") ~default:"";
               prev_cyber_access_program =
                 Option.bind (J.opt_string p "cyber_access_program") (fun s ->
                     match Proto.cyber_access_program_of_string s with
                     | Ok v -> Some v
                     | Error _ -> None);
               prev_comp_hash = J.opt_string p "comp_hash";
               prev_realtime_active = J.opt_bool p "realtime_active" }
       | _ -> None) }

(* Strict serde form (round 85): validate first (see
   Codex_protocol_types.compaction_resume_metadata_validate_r),
   then the total fill above preserves every validated
   field; a forged grant / catalog / previous-settings
   payload is an Error, never fabricated or dropped. *)
let compaction_resume_metadata_full_of_json_result j =
  match Proto.compaction_resume_metadata_validate_r j with
  | Ok () -> Ok (compaction_resume_metadata_full_of_json j)
  | Error e -> Error e

let compaction_resume_metadata_full_to_json m =
  J.obj
    [ ("next_item_ordinal", J.opt J.int64 m.crm_next_item_ordinal);
      ( "rejected_audio_file_ids",
        if m.crm_rejected_audio_file_ids = [] then None
        else
          J.some
            (J.Array
               (List.map (fun s -> J.String s)
                  (List.sort_uniq String.compare m.crm_rejected_audio_file_ids))) );
      ( "spawn_environment_grant",
        J.opt
          (fun g ->
            J.obj
              [ ("thread_id", J.some (J.String g.grant_thread_id));
                ( "environment_ids",
                  J.some (J.Array (List.map (fun s -> J.String s) g.grant_environment_ids)) )
              ])
          m.crm_spawn_environment_grant );
      ( "dynamic_tools",
        J.opt
          (fun d ->
            J.obj
              [ ("thread_id", J.some (J.String d.snapshot_thread_id));
                ( "tools",
                  J.some (J.Array (List.map Proto.dynamic_tool_spec_to_json d.snapshot_tools)) )
              ])
          m.crm_dynamic_tools );
      ("observation_clock_floor_ms", J.opt J.int64 m.crm_observation_clock_floor_ms);
      ( "multi_agent_version",
        J.some
          (Proto.opt_or_null
             (fun v -> J.String (Proto.multi_agent_version_to_string v))
             m.crm_multi_agent_version) );
      ( "last_started_turn_id",
        J.some (Proto.opt_or_null (fun s -> J.String s) m.crm_last_started_turn_id) );
      ( "turn_attribution",
        J.opt Proto.turn_attribution_to_json m.crm_turn_attribution );
      ( "previous_turn_settings",
        J.some
          (Proto.opt_or_null
             (fun p ->
               J.obj
                 [ ("model", J.some (J.String p.prev_model));
                   ( "cyber_access_program",
                     J.opt
                       (fun c -> J.String (Proto.cyber_access_program_to_string c))
                       p.prev_cyber_access_program );
                   ( "comp_hash",
                     J.some (Proto.opt_or_null (fun s -> J.String s) p.prev_comp_hash) );
                   ( "realtime_active",
                     J.some
                       (Proto.opt_or_null (fun b -> J.Bool b) p.prev_realtime_active) ) ])
             m.crm_previous_turn_settings) ) ]

(* resume_multi_agent_version over a rollout item (turn_context or
   compacted resume_metadata; everything else None). *)
let resume_multi_agent_version_of_item = function
  | R.Item_turn_context t -> t.multi_agent_version
  | R.Item_compacted c ->
      Option.bind c.resume_metadata (fun m ->
          (compaction_resume_metadata_full_of_json m).crm_multi_agent_version)
  | _ -> None

(* multi_agent_version_from_items: latest matching session_meta wins,
   else latest resume_multi_agent_version scanning backwards. *)
let multi_agent_version_from_items items thread_id =
  let rec find_meta = function
    | [] -> None
    | R.Item_session_meta line :: rest
      when (match thread_id with None -> true | Some id -> line.meta.id = id) -> (
        match line.meta.multi_agent_version with
        | Some _ as v -> v
        | None -> find_meta rest)
    | _ :: rest -> find_meta rest
  in
  match find_meta (List.rev items) with
  | Some _ as v -> v
  | None ->
      let rec find_resume = function
        | [] -> None
        | item :: rest -> (
            match resume_multi_agent_version_of_item item with
            | Some _ as v -> v
            | None -> find_resume rest)
      in
      find_resume (List.rev items)

(* latest_dynamic_tools: first session_meta owns the thread; scan
   backwards for DynamicToolsUpdated / compacted snapshot belonging to
   it (no meta = any); fallback meta.dynamic_tools. *)
let latest_dynamic_tools_full items =
  let metadata =
    List.find_map
      (function R.Item_session_meta line -> Some line.meta | _ -> None)
      items
  in
  let rec scan = function
    | [] -> None
    | item :: rest -> (
        let candidate =
          match item with
          | R.Item_dynamic_tools_updated { thread_id; tools } -> Some (thread_id, tools)
          | R.Item_compacted c ->
              Option.bind c.resume_metadata (fun m ->
                  Option.map
                    (fun d -> (d.snapshot_thread_id, d.snapshot_tools))
                    (compaction_resume_metadata_full_of_json m).crm_dynamic_tools)
          | _ -> None
        in
        match candidate with
        | Some (thread_id, tools)
          when (match metadata with None -> true | Some meta -> meta.id = thread_id) ->
            Some tools
        | _ -> scan rest)
  in
  match scan (List.rev items) with
  | Some _ as v -> v
  | None -> Option.bind metadata (fun meta -> meta.dynamic_tools)

(* latest_disabled_plugin_ids: owned ThreadSettingsApplied snapshot
   wins; else only the LATEST turn_context (missing field = None, no
   resurrection from older turns). *)
let latest_disabled_plugin_ids_full items thread_id =
  let rec scan_settings = function
    | [] -> None
    | R.Item_event_msg { event = Proto.ThreadSettingsApplied_event e; _ } :: _
      when e.thread_id = Some thread_id ->
        Some e.thread_settings.Codex_event_payloads.tss_disabled_plugin_ids
    | _ :: rest -> scan_settings rest
  in
  match scan_settings (List.rev items) with
  | Some _ as v -> v
  | None ->
      let rec scan_turn = function
        | [] -> None
        | R.Item_turn_context t :: _ -> t.disabled_plugin_ids
        | _ :: rest -> scan_turn rest
      in
      scan_turn (List.rev items)

(* retained_source.rs typed codecs: {id:{message_id,turn_id,role},
   revision: ResponseItemId, complete}. The early raw [retained_source]
   view above predates this shape; use these for wire work. *)
type retained_source_typed = {
  rst_message_id : string;
  rst_turn_id : string;
  rst_role : retained_source_role;
  rst_revision : response_item_id;
  rst_complete : bool;
}

let retained_source_role_of_string = function
  | "user" -> Some Role_user
  | "assistant" -> Some Role_assistant
  | _ -> None

let retained_source_typed_to_json s =
  J.obj
    [ ( "id",
        J.some
          (J.obj
             [ ("message_id", J.some (J.String s.rst_message_id));
               ("turn_id", J.some (J.String s.rst_turn_id));
               ("role", J.some (J.String (retained_source_role_to_string s.rst_role))) ]) );
      ("revision", J.some (response_item_id_to_json s.rst_revision));
      ("complete", J.some (J.Bool s.rst_complete)) ]

let retained_source_typed_of_json j =
  match J.find "id" j with
  | Some (J.Object _ as id) -> (
      match
        ( J.opt_string id "message_id",
          J.opt_string id "turn_id",
          Option.bind (J.opt_string id "role") retained_source_role_of_string,
          Option.bind (J.find "revision" j) response_item_id_of_json )
      with
      | Some message_id, Some turn_id, Some role, Some revision -> (
          (* complete is a required bool upstream; a missing or
             wrong-typed value is not fabricated false (round 74) *)
          match J.find "complete" j with
          | Some (J.Bool rst_complete) ->
              Some
                { rst_message_id = message_id;
                  rst_turn_id = turn_id;
                  rst_role = role;
                  rst_revision = revision;
                  rst_complete }
          | _ -> None)
      | _ -> None)
  | _ -> None

let retained_source_full_of_typed s =
  { source_message_id = s.rst_message_id;
    source_turn_id = s.rst_turn_id;
    source_role = s.rst_role;
    source_revision = s.rst_revision;
    source_complete = s.rst_complete }

(* sender_user_messages.rs codecs (bound = sender_messages_bound,
   MAX_ID_BYTES 128 floor-char-boundary on both receiver ids). *)
let sender_user_messages_max_id_bytes = 128

let sender_user_messages_of_json j =
  { receiver_turn_id = Option.value (J.opt_string j "receiver_turn_id") ~default:"";
    receiver_message_id =
      Option.value (J.opt_string j "receiver_message_id") ~default:"";
    sender_text = Option.value (J.opt_string j "text") ~default:"" }

(* guardian_history.rs: GuardianRetainedOmissions {user_instructions,
   assistant_context} (both default false, always serialized);
   GuardianHistoryCheckpoint = seq of Entry {flattened ItemPayload,
   guardian_metadata?} where ItemPayload = item fields + id_allocation?. *)
type guardian_retained_omissions = {
  omissions_user_instructions : bool;
  omissions_assistant_context : bool;
}

let guardian_retained_omissions_default =
  { omissions_user_instructions = false; omissions_assistant_context = false }

let guardian_retained_omissions_to_json o =
  J.obj
    [ ("user_instructions", J.some (J.Bool o.omissions_user_instructions));
      ("assistant_context", J.some (J.Bool o.omissions_assistant_context)) ]

let guardian_retained_omissions_of_json j =
  { omissions_user_instructions = J.bool_or j "user_instructions" false;
    omissions_assistant_context = J.bool_or j "assistant_context" false }

type guardian_history_entry = {
  gh_item : Models.response_item;
  gh_id_allocation : response_item_id_allocation option;
  gh_metadata : J.t option; (* CodexHarnessMetadata raw *)
}

let guardian_history_entry_to_json e =
  match Models.response_item_to_json e.gh_item with
  | J.Object fields ->
      J.Object
        (fields
        @ (match e.gh_id_allocation with
           | Some a -> [ ("id_allocation", allocation_to_json a) ]
           | None -> [])
        @ (match e.gh_metadata with
           | Some m -> [ ("guardian_metadata", m) ]
           | None -> []))
  | other -> other

let guardian_history_entry_of_json j =
  match j with
  | J.Object fields ->
      let metadata = List.assoc_opt "guardian_metadata" fields in
      let allocation =
        Option.bind (List.assoc_opt "id_allocation" fields) allocation_of_json
      in
      let item_fields =
        List.filter
          (fun (k, _) -> k <> "guardian_metadata" && k <> "id_allocation")
          fields
      in
      (match Models.response_item_of_json (J.Object item_fields) with
       | Ok item ->
           Ok
             { gh_item = item; gh_id_allocation = allocation; gh_metadata = metadata }
       | Error e -> Error e)
  | _ -> Error "guardian_history entry: expected object"

let guardian_history_checkpoint_to_json entries =
  J.Array (List.map guardian_history_entry_to_json entries)

let guardian_history_checkpoint_of_json = function
  | J.Array xs -> Models.map_result guardian_history_entry_of_json xs
  | _ -> Error "guardian_history: expected array"

(* compaction_checkpoint.rs: latest opaque checkpoint + producer hash.
   Malformed checkpoints stay visible (latest returns them; is_usable
   is the gate), so consumers cannot fall back to an older grant. *)
type compaction_checkpoint_typed = {
  checkpoint_item : Models.response_item;
  checkpoint_model_hash : string option;
}

let compaction_checkpoint_from_item item model_hash =
  match item with
  | Models.Compaction _ | Models.Context_compaction _ ->
      Some { checkpoint_item = item; checkpoint_model_hash = model_hash }
  | _ -> None

let compaction_checkpoint_is_usable c =
  match c.checkpoint_item with
  | Models.Compaction { id = Some _; encrypted_content; _ } ->
      encrypted_content <> ""
  | Models.Context_compaction { id = Some _; encrypted_content = Some content; _ } ->
      content <> ""
  | _ -> false

let compaction_checkpoint_is_compatible_with c reviewer_model_hash =
  match (c.checkpoint_model_hash, reviewer_model_hash) with
  | Some producer, Some reviewer -> producer <> "" && producer = reviewer
  | _ -> false

(* latest over (item, metadata) envelopes, scanning backwards;
   model_hash = metadata.compaction_model_hash. *)
let compaction_checkpoint_latest envelopes =
  let rec scan = function
    | [] -> None
    | (item, metadata) :: rest -> (
        let model_hash =
          Option.bind metadata (fun m -> J.opt_string m "compaction_model_hash")
        in
        match compaction_checkpoint_from_item item model_hash with
        | Some _ as v -> v
        | None -> scan rest)
  in
  scan (List.rev envelopes)

let compaction_checkpoint_latest_in_rollout items =
  compaction_checkpoint_latest
    (List.filter_map
       (function
         | R.Item_response_item { item; metadata } -> Some (item, metadata)
         | _ -> None)
       items)

(* RetainedContextEvent wire (tag="type", snake_case):
   accepted_file_audio {evidence:{turn_id,model,provider,file_ids[]}},
   verified_answer {flattened answer, acceptance_order?},
   delivered_assistant_message {flattened message, acceptance_order,
   retained_source?} -- but on the rollout wire a delivered message is
   rewritten as a ResponseItem (rollout_payload.rs), see below. *)
let retained_event_typed_to_json = function
  | Event_accepted_file_audio evidence ->
      J.obj
        [ ("type", J.some (J.String "accepted_file_audio"));
          ("evidence", J.some (accepted_file_audio_to_json evidence)) ]
  | Event_verified_answer { answer; acceptance_order } -> (
      match verified_answer_to_json answer with
      | J.Object fields ->
          J.Object
            (("type", J.String "verified_answer") :: fields
            @ (match acceptance_order with
               | Some o -> [ ("acceptance_order", J.int64 o) ]
               | None -> []))
      | other -> other)
  | Event_delivered_assistant_message { message; acceptance_order; retained_source } -> (
      match retained_user_message_to_json message with
      | J.Object fields ->
          J.Object
            (("type", J.String "delivered_assistant_message") :: fields
            @ [ ("acceptance_order", J.int64 acceptance_order) ]
            @ (match retained_source with
               | Some s ->
                   [ ( "retained_source",
                       retained_source_typed_to_json
                         { rst_message_id = s.source_message_id;
                           rst_turn_id = s.source_turn_id;
                           rst_role = s.source_role;
                           rst_revision = s.source_revision;
                           rst_complete = s.source_complete } ) ]
               | None -> []))
      | other -> other)

let retained_event_typed_of_json j =
  match J.opt_string j "type" with
  | Some "accepted_file_audio" -> (
      match J.find "evidence" j with
      | Some (J.Object _ as e) ->
          Ok
            (Event_accepted_file_audio
               { afa_turn_id = Option.value (J.opt_string e "turn_id") ~default:"";
                 afa_model = Option.value (J.opt_string e "model") ~default:"";
                 afa_provider = Option.value (J.opt_string e "provider") ~default:"";
                 afa_file_ids =
                   List.sort_uniq String.compare (J.string_list e "file_ids") })
      | _ -> Error "accepted_file_audio: missing evidence")
  | Some "verified_answer" ->
      Ok
        (Event_verified_answer
           { answer = verified_answer_of_json j;
             acceptance_order = J.opt_int64 j "acceptance_order" })
  | Some "delivered_assistant_message" ->
      Ok
        (Event_delivered_assistant_message
           { message = retained_user_message_of_json j;
             acceptance_order =
               Option.value (J.opt_int64 j "acceptance_order") ~default:0L;
             retained_source =
               Option.bind
                 (Option.bind (J.find "retained_source" j)
                    retained_source_typed_of_json)
                 (fun s -> Some (retained_source_full_of_typed s)) })
  | Some other -> Error ("unknown variant `" ^ other ^ "` for RetainedContextEvent")
  | None -> Error "RetainedContextEvent: missing field `type`"

(* rollout_payload.rs delivered-message rewrite: complete text stays,
   incomplete becomes the unavailable notice; the original incomplete
   text rides in metadata.delivered_assistant_message marker. *)
let code_mode_delivery_complete = "codex:code-mode-delivery:v1:complete"
let code_mode_delivery_incomplete_prefix = "codex:code-mode-delivery:v1:incomplete:"

let code_mode_delivery_unavailable =
  "The content of a confirmed assistant message is unavailable. Do not infer \
   what was asked or authorized."

let delivered_assistant_message_to_rollout_item message acceptance_order
    retained_source =
  let text =
    if message.rum_complete then message.rum_text else code_mode_delivery_unavailable
  in
  let marker =
    if message.rum_complete then code_mode_delivery_complete
    else code_mode_delivery_incomplete_prefix ^ message.rum_text
  in
  let item =
    Models.Message
      { encrypted_content = None;
        status = None;
        id = message.rum_message_id;
        role = "assistant";
        content =
          [ Models.Output_text { text; annotations = None; logprobs = None } ];
        phase = None;
        passthrough =
          Some
            { Models.passthrough_default with
              Models.pt_turn_id = Some message.rum_turn_id } }
  in
  let metadata =
    J.obj
      [ ( "retained_source",
          J.opt
            (fun s ->
              retained_source_typed_to_json
                { rst_message_id = s.source_message_id;
                  rst_turn_id = s.source_turn_id;
                  rst_role = s.source_role;
                  rst_revision = s.source_revision;
                  rst_complete = s.source_complete })
            retained_source );
        ("delivered_assistant_message", J.some (J.String marker));
        ("user_input_order", J.some (J.int64 acceptance_order)) ]
  in
  R.Item_response_item { item; metadata = Some metadata }

(* Inverse: recognize the rewrite on decode. All guards must hold:
   assistant message, single output_text, passthrough turn_id,
   metadata user_input_order + delivered marker. *)
let delivered_assistant_message_of_rollout_item = function
  | R.Item_response_item
      { item =
          Models.Message
            { id; role = "assistant";
              content = [ Models.Output_text { text; _ } ];
              passthrough = Some passthrough; _ };
        metadata = Some metadata } -> (
      match
        ( passthrough.Models.pt_turn_id,
          J.opt_int64 metadata "user_input_order",
          J.opt_string metadata "delivered_assistant_message" )
      with
      | Some turn_id, Some acceptance_order, Some marker ->
          let decoded =
            if marker = code_mode_delivery_complete then Some (text, true)
            else if
              String.length marker
              >= String.length code_mode_delivery_incomplete_prefix
              && String.sub marker 0
                   (String.length code_mode_delivery_incomplete_prefix)
                 = code_mode_delivery_incomplete_prefix
            then
              Some
                ( String.sub marker
                    (String.length code_mode_delivery_incomplete_prefix)
                    (String.length marker
                    - String.length code_mode_delivery_incomplete_prefix),
                  false )
            else None
          in
          Option.map
            (fun (text, complete) ->
              Event_delivered_assistant_message
                { message =
                    { rum_turn_id = turn_id;
                      rum_message_id = id;
                      rum_text = text;
                      rum_complete = complete;
                      rum_origin = Origin_user;
                      rum_phase = None };
                  acceptance_order;
                  retained_source =
                    Option.bind
                      (Option.bind (J.find "retained_source" metadata)
                         retained_source_typed_of_json)
                      (fun s -> Some (retained_source_full_of_typed s)) })
            decoded
      | _ -> None)
  | _ -> None

(* retained_assistant_messages.rs *)
let rc_has_omitted_assistant_messages ctx =
  ctx.rc_assistant_messages_incomplete
  || List.exists (fun e -> not e.ord_value.rum_complete) ctx.rc_assistant_messages

(* record_assistant_message: bound first; Local(None) unsequenced sources
   are left to legacy selection (no omission recorded). A retained
   identical entry is a duplicate; a changed one replaces in place at a
   fresh order. Empty complete messages record nothing but still consume
   the duplicate-removal/order path upstream. [next_revision] mints the
   retained revision (ThreadContextIds::next_item "retained") and is
   only called when the message has an id. *)
let rc_record_assistant_message ctx ~next_revision message source =
  let message = retained_message_bound (rc_assistant_record_bytes ctx) message in
  match source with
  | Source_local None -> (ctx, None)
  | _ ->
      let empty = message.rum_complete && message.rum_text = "" in
      let inherited = source = Source_inherited in
      let previous =
        List.find_opt
          (fun e ->
            message.rum_message_id <> None
            && e.ord_value.rum_message_id = message.rum_message_id)
          ctx.rc_assistant_messages
      in
      (match previous with
       | Some e
         when e.ord_value = message && e.ord_inherited = inherited && not empty ->
           (ctx, ordered_source Role_assistant e)
       | _ ->
           let ctx =
             match previous with
             | None -> ctx
             | Some e ->
                 { ctx with
                   rc_assistant_messages =
                     List.filter (fun x -> x != e) ctx.rc_assistant_messages }
           in
           let ctx, order =
             if inherited then (ctx, rc_next_inherited_order ctx)
             else rc_record_order ctx (retained_source_acceptance_order source)
           in
           if empty then (ctx, None)
           else
             let revision =
               match message.rum_message_id with
               | Some _ -> Some (next_revision ())
               | None -> None
             in
             let entry =
               { ord_revision = revision;
                 ord_inherited = inherited;
                 ord_order = order;
                 ord_value = message }
             in
             let ctx =
               { ctx with
                 rc_assistant_messages = ctx.rc_assistant_messages @ [ entry ] }
             in
             (rc_bound_assistant_family ctx, ordered_source Role_assistant entry))

(* reconciled_retained_context.rs: read-only recovery. Recovered live
   user messages supplement (never clear) the checkpoint's missing
   record; heartbeat versions coalesce after ordering, per scope
   (inherited vs local); latest input turn tracked independently. *)
type reconciled_retained_context = {
  reconciled_base : retained_context option;
  reconciled_recovered : (retained_context_order * retained_user_message) list;
  reconciled_latest_user_turn_id : string option;
  reconciled_missing_user_messages : bool;
}

let same_user_message_source retained candidate =
  match retained.rum_message_id with
  | Some id -> candidate.rum_message_id = Some id
  | None ->
      candidate.rum_turn_id = retained.rum_turn_id
      && candidate.rum_text = retained.rum_text

let reconciled_retained_context_new base live_messages =
  let missing =
    ref
      (match base with
       | None -> true
       | Some ctx -> rc_has_missing_user_messages ctx)
  in
  let retained_entries =
    match base with None -> [] | Some ctx -> rc_ordered_entries ctx
  in
  let latest_user_input =
    ref
      (List.find_map
         (function
           | order, Entry_user_message m -> Some (order, m.rum_turn_id)
           | _ -> None)
         (List.rev retained_entries))
  in
  let recover =
    match base with None -> true | Some ctx -> not (rc_user_messages_complete ctx)
  in
  let matched = ref [] in
  let used_orders = ref (List.map fst retained_entries) in
  let recovered = ref [] in
  List.iter
    (fun (order, message) ->
      (match order with
       | Some o ->
           let o = Order_local o in
           (match !latest_user_input with
            | None -> latest_user_input := Some (o, message.rum_turn_id)
            | Some (latest, _) ->
                if compare_retained_order o latest > 0 then
                  latest_user_input := Some (o, message.rum_turn_id))
       | None -> ());
      if recover then begin
        let already =
          List.exists
            (fun (index, (_, entry)) ->
              match entry with
              | Entry_user_message retained ->
                  same_user_message_source retained message
                  && not (List.mem index !matched)
                  && (matched := index :: !matched; true)
              | _ -> false)
            (List.mapi (fun i e -> (i, e)) retained_entries)
        in
        if not already then
          match order with
          | Some o when not (List.mem (Order_local o) !used_orders) ->
              used_orders := Order_local o :: !used_orders;
              recovered := (Order_local o, message) :: !recovered
          | _ -> missing := true
      end)
    live_messages;
  { reconciled_base = base;
    reconciled_recovered = List.rev !recovered;
    reconciled_latest_user_turn_id =
      Option.map snd !latest_user_input;
    reconciled_missing_user_messages = !missing }

let reconciled_ordered_entries r =
  let entries =
    (match r.reconciled_base with
     | None -> []
     | Some ctx -> rc_ordered_entries ctx)
    @ List.map
        (fun (order, m) -> (order, Entry_user_message m))
        r.reconciled_recovered
  in
  let entries =
    List.stable_sort
      (fun (a, _) (b, _) -> compare_retained_order a b)
      entries
  in
  (* heartbeat coalescing: within one scope (inherited/local run), a
     heartbeat whose automation_id+instructions repeat the last seen
     version is dropped; unparseable heartbeat text clears versions. *)
  let versions = ref [] in
  let previous_scope = ref None in
  List.filter
    (fun (order, entry) ->
      let inherited =
        match order with Order_inherited _ -> true | Order_local _ -> false
      in
      if !previous_scope <> Some inherited then begin
        versions := [];
        previous_scope := Some inherited
      end;
      match entry with
      | Entry_user_message message when message.rum_origin = Origin_heartbeat -> (
          match heartbeat_parse message.rum_text with
          | None ->
              versions := [];
              true
          | Some hb ->
              let previous = List.assoc_opt hb.automation_id !versions in
              versions :=
                (hb.automation_id, hb.instructions)
                :: List.remove_assoc hb.automation_id !versions;
              previous <> Some hb.instructions)
      | _ -> true)
    entries

let reconciled_unmatched_user_messages r messages =
  let sources =
    List.filter_map
      (function _, Entry_user_message m -> Some m | _ -> None)
      (reconciled_ordered_entries r)
  in
  List.filter
    (fun message ->
      not (List.exists (fun s -> same_user_message_source s message) sources))
    messages

(* model_id_ordinals.rs full fold. Allocation provenance lives in the
   sibling id_allocation field (ItemPayload) and in structured
   revision/retained_source ids; plain strings contribute nothing.
   The early [next_model_id_ordinals] trailing-digit view is superseded
   by this fold over wire JSON + typed items. *)
let allocation_ordinal_of_json j =
  Option.map (fun a -> a.alloc_model_id.mfi_ordinal) (allocation_of_json j)

let envelope_ordinal_of_json item_json metadata_json =
  max_opt
    (Option.bind (J.find "id_allocation" item_json) allocation_ordinal_of_json)
    (Option.bind metadata_json (fun m ->
         Option.bind (J.find "retained_source" m) (fun s ->
             Option.bind (J.find "revision" s) (fun rev ->
                 Option.bind (response_item_id_of_json rev) item_ordinal))))

let retained_context_max_source_ordinal_of_json j =
  let entries key =
    List.filter_map
      (fun e ->
        Option.bind (J.find "revision" e) (fun rev ->
            Option.bind (response_item_id_of_json rev) item_ordinal))
      (J.array_or j key)
  in
  List.fold_left
    (fun acc v -> max_opt acc (Some v))
    None
    (entries "user_messages" @ entries "assistant_messages")

let window_ordinal_of_json j =
  Option.bind (context_window_id_of_json j) (fun w ->
      Option.map (fun id -> id.mfi_ordinal) (context_window_id_allocation w))

let next_model_id_ordinals_full items =
  let item = ref None and window = ref None in
  let bump r v = r := max_opt !r v in
  List.iter
    (function
      | R.Item_session_meta line ->
          bump window
            (match line.meta.context_window with
             | Some cw ->
                 Option.map
                   (fun id -> id.mfi_ordinal)
                   (context_window_id_allocation cw.P.scw_window_id)
             | None -> None)
      | R.Item_compacted c ->
          (match c.resume_metadata with
           | Some m ->
               bump item
                 (match
                    (compaction_resume_metadata_full_of_json m)
                      .crm_next_item_ordinal
                  with
                  | Some n when n > 0L -> Some (Int64.sub n 1L)
                  | _ -> None)
           | None -> ());
          let replacement =
            match c.replacement_history with None -> [] | Some xs -> xs
          in
          let replacement_metadata =
            match c.replacement_history_metadata with
            | None -> List.map (fun _ -> None) replacement
            | Some xs -> List.map (fun x -> Some x) xs
          in
          List.iter2
            (fun ri meta ->
              bump item
                (envelope_ordinal_of_json (Models.response_item_to_json ri) meta))
            replacement
            (replacement_metadata
            @ List.init
                (max 0 (List.length replacement - List.length replacement_metadata))
                (fun _ -> None));
          (match c.guardian_history with
           | Some (J.Array entries) ->
               List.iter
                 (fun e ->
                   bump item
                     (envelope_ordinal_of_json e (J.find "guardian_metadata" e)))
                 entries
           | _ -> ());
          (match c.retained_context with
           | Some rc -> bump item (retained_context_max_source_ordinal_of_json rc)
           | None -> ());
          bump window
            (match c.window_id with
             | Some wid ->
                 Option.map
                   (fun id -> id.mfi_ordinal)
                   (context_window_id_allocation wid)
             | None -> None)
      | R.Item_response_item { item = ri; metadata } ->
          bump item
            (envelope_ordinal_of_json (Models.response_item_to_json ri) metadata)
      | R.Item_inter_agent_communication comm ->
          bump item
            (Option.bind comm.id (fun id ->
                 item_ordinal (Item_id_text id)))
      | R.Item_retained_context payload -> (
          match retained_event_typed_of_json payload with
          | Ok
              (Event_delivered_assistant_message
                 { retained_source = Some src; _ }) ->
              bump item (item_ordinal src.source_revision)
          | _ -> ())
      | _ -> ())
    items;
  let next = function None -> 0L | Some v -> Int64.add v 1L (* wrapping *) in
  (next !item, next !window)

(* stamp_item_ordinals: advance the cursor in append order, writing
   next_item_ordinal into each compacted checkpoint that carries
   resume_metadata (only when the cursor is nonzero). *)
let stamp_item_ordinals_full next items =
  let cursor = ref next in
  let items =
    List.map
      (fun item ->
        cursor := max !cursor (fst (next_model_id_ordinals_full [ item ]));
        match item with
        | R.Item_compacted c when c.resume_metadata <> None && !cursor <> 0L ->
            let metadata =
              match c.resume_metadata with
              | Some (J.Object fields) ->
                  let fields =
                    List.filter (fun (k, _) -> k <> "next_item_ordinal") fields
                  in
                  J.Object (("next_item_ordinal", J.int64 !cursor) :: fields)
              | Some other -> other
              | None -> J.Null
            in
            R.Item_compacted { c with resume_metadata = Some metadata }
        | other -> other)
      items
  in
  (!cursor, items)

(* initial_context_ids.rs: a resumed thread already owns its window --
   scan backwards for the latest compacted window_id (validated) or the
   session_meta of THIS conversation carrying context_window; forked/
   new/cleared allocate a fresh UUIDv7 window. context_ids_from_rollout
   upstream ignores records (Uuid allocator); kept as the allocator
   surface above. *)
let resumed_window_id items conversation_id =
  let rec scan = function
    | [] -> None
    | R.Item_compacted c :: rest -> (
        match Option.bind c.window_id context_window_id_validated with
        | Some _ as v -> v
        | None -> scan rest)
    | R.Item_session_meta line :: rest when line.meta.id = conversation_id -> (
        match
          Option.bind line.meta.context_window (fun cw ->
              context_window_id_validated cw.P.scw_window_id)
        with
        | Some _ as v -> v
        | None -> scan rest)
    | _ :: rest -> scan rest
  in
  scan (List.rev items)

let initialize_context_ids ~resumed =
  match resumed with
  | Some (items, conversation_id) -> (
      match resumed_window_id items conversation_id with
      | Some window -> window
      | None -> thread_context_ids_next_window ())
  | None -> thread_context_ids_next_window ()

(* ---- Round 9 (history crate surface): lib.rs / retained_context.rs
   bodies the history unit tests exercise that earlier rounds only
   registered. ---- *)

(* retained_source.rs RetainedContext::source: the entry must be the
   retained record itself (pointer identity upstream; value identity
   within its family here, first match), verified answers have none. *)
let rc_source ctx entry =
  let find role entries message =
    Option.bind
      (List.find_opt (fun e -> e.ord_value = message) entries)
      (ordered_source role)
  in
  match entry with
  | Entry_user_message message -> find Role_user ctx.rc_user_messages message
  | Entry_assistant_message message ->
      find Role_assistant ctx.rc_assistant_messages message
  | Entry_verified_answer _ -> None

(* retained_context.rs record_and_capture: bound the event first
   (delivered message at the assistant record limit, verified answer
   at MAX_RECORD_BYTES), record it, and fill the captured event's
   retained_source from the retained record. Returns
   (ctx, recorded, captured_event). *)
let rc_record_and_capture ctx ~next_revision event =
  let event =
    match event with
    | Event_delivered_assistant_message
        { message; acceptance_order; retained_source } ->
        Event_delivered_assistant_message
          { message =
              retained_message_bound (rc_assistant_record_bytes ctx) message;
            acceptance_order;
            retained_source }
    | Event_verified_answer { answer; acceptance_order } ->
        Event_verified_answer
          { answer = verified_answer_bound answer; acceptance_order }
    | Event_accepted_file_audio _ as event -> event
  in
  let ctx, recorded, source = rc_record_event ctx ~next_revision event in
  let captured =
    match event with
    | Event_delivered_assistant_message
        { message; acceptance_order; retained_source = _ } ->
        Event_delivered_assistant_message
          { message; acceptance_order; retained_source = source }
    | other -> other
  in
  (ctx, recorded, captured)

(* retained_context.rs MessageRetention::saved: scan backwards; the
   latest owned ThreadSettingsApplied snapshot decides (its
   guardian_retention, possibly cleared), otherwise a compacted
   checkpoint's retained_context.message_retention for this thread. *)
let message_retention_saved items thread_id =
  let rec scan = function
    | [] -> None
    | R.Item_event_msg
        { event = Proto.ThreadSettingsApplied_event e; _ } :: _
      when e.thread_id = Some thread_id ->
        Option.map
          (fun policy ->
            { retention_thread_id = thread_id;
              retention_policy =
                { assistant_record_bytes =
                    Option.map Int64.to_int policy.P.assistant_record_bytes;
                  user_record_bytes =
                    Option.map Int64.to_int policy.P.user_record_bytes } })
          e.thread_settings.P.tss_guardian_retention
    | R.Item_compacted c :: rest -> (
        match
          Option.bind c.retained_context (fun j ->
              (retained_context_of_json j).rc_message_retention)
        with
        | Some retention when retention.retention_thread_id = thread_id ->
            Some retention
        | _ -> scan rest)
    | _ :: rest -> scan rest
  in
  scan (List.rev items)

(* lib.rs InitialHistory::get_history_mode / get_dynamic_tools /
   get_multi_agent_version over the rollout-item history. *)
let initial_history_get_history_mode history default_history_mode =
  match history with
  | R.Initial_new | R.Initial_cleared -> default_history_mode
  | R.Initial_resumed _ | R.Initial_forked _ -> (
      match
        List.find_map
          (function
            | R.Item_session_meta line -> Some line.meta.history_mode
            | _ -> None)
          (R.initial_history_items history)
      with
      | Some mode -> mode
      | None -> default_history_mode)

let initial_history_get_dynamic_tools history =
  latest_dynamic_tools_full (R.initial_history_items history)

let initial_history_get_multi_agent_version history =
  match history with
  | R.Initial_new | R.Initial_cleared -> None
  | R.Initial_resumed r ->
      multi_agent_version_from_items r.history (Some r.conversation_id)
  | R.Initial_forked items -> multi_agent_version_from_items items None
