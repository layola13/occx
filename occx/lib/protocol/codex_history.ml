(* History domain types beyond the rollout envelope (round 2).
   Upstream: codex-rs/history/src/{lib,heartbeat,initialization,
   compaction_checkpoint,compaction_resume_metadata,guardian_history,
   initial_context_ids,model_id_ordinals,reconciled_retained_context,
   retained_assistant_messages,retained_context,retained_source,
   rollout_payload,sender_user_messages}.rs.
   Reuse: no ococ equivalent (opencode session/message shapes carry
   opencode semantics; lion criterion => re-transcribe). JSON via
   Codex_json (ococ lib/json.ml value-shape reference, see its header).
   Deep retained-context reconciliation stays raw-preserving:
   STUB: retained_context.rs full reconciliation/ordering proof logic
   (859L) - entries round-trip losslessly, ordering by acceptance_order
   implemented; verified-answer authorization semantics deferred. *)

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
