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
  { revision = Option.value (J.opt_string j "revision") ~default:"";
    role = J.opt_string j "role"; raw = j }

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
          bump window (Option.bind c.window_id item_ordinal_of_id)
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
  ord_revision : string option;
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
    rc_user_messages_incomplete = true (* missing_message_history *);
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
          | Some r -> [ ("revision", J.String r) ]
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
  source_revision : string;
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
  | Event_delivered_assistant_message { message; acceptance_order; _ } ->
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
           let revision =
             match message.rum_message_id with
             | Some _ -> Some (next_revision ())
             | None -> None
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
  { ord_revision = J.opt_string j "revision";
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
