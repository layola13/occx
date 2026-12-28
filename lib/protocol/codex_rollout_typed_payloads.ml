(* Rollout/history typed payload precision (round 6).
   Upstream: codex-rs/history/src/{lib,rollout_payload,
   retained_context,retained_source,sender_user_messages,
   guardian_history,compaction_resume_metadata}.rs,
   codex-rs/protocol/src/{security_risk,realtime,mcp}.rs, and the
   serde derive semantics those payloads exercise on the rollout
   wire (internally tagged RolloutItemWire, flattened ItemPayload,
   untagged WindowIdWire, BTreeMap/BTreeSet ordering, skip rules).
   Earlier rounds left several payloads as raw JSON in
   Codex_rollout (security_risk_score, retained_context,
   realtime_item, compacted subfields, response-item metadata)
   because the envelope layer must preserve unknown future items;
   this module is the strict typed layer over the same wire:
   CodexHarnessMetadata in full, SecurityRiskScore, RealtimeItem,
   McpResourceOriginCheckpoint, RetainedContext checkpoint/event
   strict defaults, CompactedItem assembled from typed subfields
   (including the legacy numeric window_id), and RolloutItemWire
   strict encode/decode for all 13 classes including the
   delivered-assistant-message rewrite, rejected-audio injection
   rules, id_allocation reattachment, and turn_context
   compatibility fields.
   Reuse (iron rule): typed shapes already transcribed in
   Codex_history/Codex_event_payloads/Codex_models are reused
   unchanged (retained source, sender messages, guardian omissions,
   resume metadata, realtime content, response items); no ococ
   surface fits these codex persistence semantics. *)

module J = Codex_json
module P = Codex_event_payloads
module Models = Codex_models
module Proto = Codex_protocol_types
module R = Codex_rollout
module H = Codex_history

(* ================= strict serde helpers ===========================
   Wording mirrors serde_derive + serde_json: missing field,
   duplicate field, invalid type with expected shape. Unknown
   fields are ignored (no deny_unknown_fields upstream on these
   payloads) but reported by [unknown_fields] for callers that
   audit forward compatibility. *)

let ( let* ) = Result.bind

let type_name = function
  | J.Null -> "null"
  | J.Bool _ -> "boolean"
  | J.Number _ -> "number"
  | J.String _ -> "string"
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"

let invalid_type expected j =
  Error
    (Printf.sprintf "invalid type: %s, expected %s" (type_name j) expected)

let fields_of = function
  | J.Object fields -> Ok fields
  | j -> invalid_type "struct" j

let check_duplicates known fields =
  let seen = ref [] in
  let rec go = function
    | [] -> Ok ()
    | (k, _) :: rest ->
        if List.mem k known && List.mem k !seen then
          Error (Printf.sprintf "duplicate field `%s`" k)
        else begin
          if List.mem k known then seen := k :: !seen;
          go rest
        end
  in
  go fields

let unknown_fields known j =
  match j with
  | J.Object fields ->
      List.filter_map
        (fun (k, _) -> if List.mem k known then None else Some k)
        fields
  | _ -> []

let req_field fields name =
  match List.assoc_opt name fields with
  | Some v -> Ok v
  | None -> Error (Printf.sprintf "missing field `%s`" name)

let as_string_strict = function
  | J.String s -> Ok s
  | j -> invalid_type "a string" j

let as_bool_strict = function
  | J.Bool b -> Ok b
  | j -> invalid_type "a boolean" j

let as_u64_strict = function
  | J.Number n -> (
      match Int64.of_string_opt n with
      | Some v when v >= 0L && not (String.contains n '.')
                    && not (String.contains n 'e')
                    && not (String.contains n 'E') ->
          Ok v
      | _ -> Error (Printf.sprintf "invalid value: number `%s`, expected u64" n))
  | j -> invalid_type "u64" j

let as_i64_strict = function
  | J.Number n -> (
      match Int64.of_string_opt n with
      | Some v
        when not (String.contains n '.') && not (String.contains n 'e')
             && not (String.contains n 'E') ->
          Ok v
      | _ -> Error (Printf.sprintf "invalid value: number `%s`, expected i64" n))
  | j -> invalid_type "i64" j

let as_f64_strict = function
  | J.Number n -> (
      match float_of_string_opt n with
      | Some v -> Ok v
      | None -> Error (Printf.sprintf "invalid value: number `%s`, expected f64" n))
  | j -> invalid_type "f64" j

let as_array_strict = function
  | J.Array xs -> Ok xs
  | j -> invalid_type "a sequence" j

let map_result f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> (
        match f x with Ok v -> go (v :: acc) rest | Error e -> Error e)
  in
  go [] xs

let opt_field fields name decode =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match decode v with Ok x -> Ok (Some x) | Error e -> Error e)

let opt_string_field fields name = opt_field fields name as_string_strict
let opt_u64_field fields name = opt_field fields name as_u64_strict
let opt_i64_field fields name = opt_field fields name as_i64_strict

let bool_field_default fields name =
  match List.assoc_opt name fields with
  | None -> Ok false
  | Some v -> as_bool_strict v

let string_list_strict j =
  let* xs = as_array_strict j in
  map_result as_string_strict xs

let opt_string_list_field fields name =
  opt_field fields name string_list_strict

(* BTreeMap<String, V>: keys sorted, duplicate keys last-wins. *)
let btree_map_of_json decode j =
  let* fields = fields_of j in
  let* entries =
    map_result
      (fun (k, v) ->
        match decode v with Ok x -> Ok (k, x) | Error e -> Error e)
      fields
  in
  let sorted =
    List.stable_sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  let rec dedupe = function
    | (k, _) :: ((k', _) :: _ as rest) when k = k' -> dedupe rest
    | x :: rest -> x :: dedupe rest
    | [] -> []
  in
  Ok (dedupe sorted)

let btree_map_to_json encode entries =
  J.Object
    (List.map (fun (k, v) -> (k, encode v))
       (List.stable_sort (fun (a, _) (b, _) -> String.compare a b) entries))

(* BTreeSet<String>: sorted, deduplicated. *)
let btree_set_of_json j =
  let* xs = string_list_strict j in
  Ok (List.sort_uniq String.compare xs)

let btree_set_to_json xs =
  J.Array
    (List.map (fun s -> J.String s) (List.sort_uniq String.compare xs))

let str_list_to_json xs = J.Array (List.map (fun s -> J.String s) xs)

(* ================= SecurityRiskScore ==============================
   protocol/src/security_risk.rs: scores BTreeMap<String, f64>,
   call_id/action/sampled_at optional skip-none; sampled_at is
   chrono DateTime<Utc> (RFC 3339 on the wire). *)

type security_risk_score = {
  srs_scores : (string * float) list;
  srs_call_id : string option;
  srs_action : J.t option; (* serde_json::Value, opaque upstream *)
  srs_sampled_at : string option;
}

(* chrono DateTime<Utc> deserialize (unit-test round 10):
   YYYY-MM-DDTHH:MM:SS[.frac](Z|+-HH:MM[:SS]) with a real
   calendar date and in-range fields; the earlier shape-only
   check accepted month 99, forged offsets and non-digit
   fractions into the snapshot.  Same acceptance as the
   rfc3339_valid transcribed for turn metadata, plus the
   space separator chrono's RFC 3339 parser allows. *)
let rfc3339_utc_valid s =
  let n = String.length s in
  let digit i = i < n && s.[i] >= '0' && s.[i] <= '9' in
  let num i len =
    let rec go k acc =
      if k = len then Some acc
      else if digit (i + k) then go (k + 1) ((acc * 10) + Char.code s.[i + k] - 48)
      else None
    in
    go 0 0
  in
  if n < 20 then false
  else
    match (num 0 4, num 5 2, num 8 2, num 11 2, num 14 2, num 17 2) with
    | Some year, Some month, Some day, Some hour, Some minute, Some second
      when s.[4] = '-' && s.[7] = '-'
           && (s.[10] = 'T' || s.[10] = 't' || s.[10] = ' ')
           && s.[13] = ':' && s.[16] = ':' ->
        let leap = year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0) in
        let days_in_month =
          match month with
          | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
          | 4 | 6 | 9 | 11 -> 30
          | 2 -> if leap then 29 else 28
          | _ -> 0
        in
        if
          month < 1 || month > 12 || day < 1 || day > days_in_month
          || hour > 23 || minute > 59 || second > 60
        then false
        else
          let i = ref 19 in
          if !i < n && s.[!i] = '.' then (
            incr i;
            let start = !i in
            while !i < n && digit !i do
              incr i
            done;
            if !i = start then i := -1);
          if !i < 0 || !i >= n then false
          else if s.[!i] = 'Z' || s.[!i] = 'z' then !i = n - 1
          else if s.[!i] = '+' || s.[!i] = '-' then
            (!i + 6 = n || (!i + 9 = n && s.[!i + 6] = ':'))
            && s.[!i + 3] = ':'
            && (match (num (!i + 1) 2, num (!i + 4) 2) with
                | Some h, Some m ->
                    h <= 23 && m <= 59
                    && (!i + 6 = n
                        || (match num (!i + 7) 2 with
                            | Some sec -> sec <= 59
                            | None -> false))
                | _ -> false)
          else false
    | _ -> false

let security_risk_score_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates [ "scores"; "call_id"; "action"; "sampled_at" ] fields
  in
  let* scores_json = req_field fields "scores" in
  let* srs_scores = btree_map_of_json as_f64_strict scores_json in
  let* srs_call_id = opt_string_field fields "call_id" in
  let srs_action =
    match List.assoc_opt "action" fields with
    | None | Some J.Null -> None
    | Some v -> Some v
  in
  let* srs_sampled_at = opt_string_field fields "sampled_at" in
  match srs_sampled_at with
  | Some ts when not (rfc3339_utc_valid ts) ->
      Error (Printf.sprintf "invalid value: string \"%s\", expected RFC 3339 date-time" ts)
  | _ -> Ok { srs_scores; srs_call_id; srs_action; srs_sampled_at }

let security_risk_score_to_json s =
  J.obj
    [
      ("scores", J.some (btree_map_to_json J.float s.srs_scores));
      ("call_id", J.opt (fun v -> J.String v) s.srs_call_id);
      ("action", J.opt (fun v -> v) s.srs_action);
      ("sampled_at", J.opt (fun v -> J.String v) s.srs_sampled_at);
    ]

(* ================= RealtimeItem strict ============================
   protocol/src/realtime.rs. The lenient codec in
   Codex_event_payloads defaults missing fields; this strict form
   enforces required id/realtime_session_id, the flattened content
   tag, and per-variant required fields and enum spellings. *)

let realtime_item_strict_of_json j =
  let* fields = fields_of j in
  let* id_json = req_field fields "id" in
  let* ri_id = as_string_strict id_json in
  let* session_json = req_field fields "realtime_session_id" in
  let* ri_realtime_session_id = as_string_strict session_json in
  let* ri_observed_at_ms = opt_i64_field fields "observed_at_ms" in
  let* type_json = req_field fields "type" in
  let* tag = as_string_strict type_json in
  let req_string name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let role_of name =
    let* s = req_string name in
    match s with
    | "user" -> Ok P.Transcript_user
    | "assistant" -> Ok P.Transcript_assistant
    | other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected `user` or `assistant`" other)
  in
  let* ri_content =
    match tag with
    | "realtime_session_started" -> Ok P.Realtime_session_started
    | "frame" ->
        let* channels_json = req_field fields "channels" in
        let* channels = fields_of channels_json in
        let* vt_json = req_field channels "voice_transcript" in
        let* vt = fields_of vt_json in
        let* role_json = req_field vt "role" in
        let* role_s = as_string_strict role_json in
        let* rvt_role =
          match role_s with
          | "user" -> Ok P.Transcript_user
          | "assistant" -> Ok P.Transcript_assistant
          | other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `user` or `assistant`"
                   other)
        in
        let* text_json = req_field vt "text" in
        let* rvt_text = as_string_strict text_json in
        Ok (P.Realtime_frame { voice_transcript = { rvt_role; rvt_text } })
    | "transcript_segment" ->
        let* role = role_of "role" in
        let* text = req_string "text" in
        Ok (P.Realtime_transcript_segment { role; text })
    | "bem_item_promoted" ->
        let* turn_id = req_string "turn_id" in
        let* item_id = req_string "item_id" in
        let* presentation_json = req_field fields "presentation" in
        let* presentation = P.bem_item_presentation_of_json presentation_json in
        Ok (P.Realtime_bem_item_promoted { turn_id; item_id; presentation })
    | "realtime_session_closed" ->
        let* outcome_s = req_string "outcome" in
        let* outcome =
          match outcome_s with
          | "ended" -> Ok P.Realtime_ended
          | "failed" -> Ok P.Realtime_failed
          | other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `ended` or `failed`" other)
        in
        let* final_frame_sequence = opt_u64_field fields "final_frame_sequence" in
        Ok (P.Realtime_session_closed { outcome; final_frame_sequence })
    | "turn_input_accepted" ->
        let* handoff_id = req_string "handoff_id" in
        let* turn_id = req_string "turn_id" in
        let* mode_s = req_string "mode" in
        let* mode =
          match mode_s with
          | "start" -> Ok P.Realtime_handoff_start
          | "steer" -> Ok P.Realtime_handoff_steer
          | other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `start` or `steer`" other)
        in
        let* ids_json = req_field fields "source_event_ids" in
        let* source_event_ids = string_list_strict ids_json in
        let* input_item_id = req_string "input_item_id" in
        let* input = req_string "input" in
        Ok
          (P.Realtime_turn_input_accepted
             { handoff_id; turn_id; mode; source_event_ids; input_item_id; input })
    | "session_input_saved" ->
        let* reason_s = req_string "reason" in
        let* reason =
          match reason_s with
          | "chunk" -> Ok P.Session_input_chunk
          | "session_end" -> Ok P.Session_input_session_end
          | other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `chunk` or `session_end`"
                   other)
        in
        let* ids_json = req_field fields "source_event_ids" in
        let* source_event_ids = string_list_strict ids_json in
        let* input_item_id = req_string "input_item_id" in
        let* input = req_string "input" in
        Ok
          (P.Realtime_session_input_saved
             { reason; source_event_ids; input_item_id; input })
    | other ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected one of `realtime_session_started`, \
              `frame`, `transcript_segment`, `bem_item_promoted`, \
              `realtime_session_closed`, `turn_input_accepted`, \
              `session_input_saved`"
             other)
  in
  Ok { P.ri_id; ri_realtime_session_id; ri_observed_at_ms; ri_content }

let realtime_item_strict_to_json = P.realtime_item_to_json

(* ================= McpResourceOriginCheckpoint ====================
   protocol/src/mcp.rs. *)

type mcp_resource_origin = {
  mro_call_id : string;
  mro_turn_id : string option;
  mro_tool : string;
  mro_connector_id : string;
  mro_link_id : string option;
  mro_uri : string;
  mro_ambiguous_account : bool;
}

type mcp_resource_origin_checkpoint = {
  mroc_origins : mcp_resource_origin list;
  mroc_turns : string list;
  mroc_current_turn_id : string option;
}

let mcp_resource_origin_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates
      [ "call_id"; "turn_id"; "tool"; "connector_id"; "link_id"; "uri";
        "ambiguous_account" ]
      fields
  in
  let req name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let* mro_call_id = req "call_id" in
  let* mro_turn_id = opt_string_field fields "turn_id" in
  let* mro_tool = req "tool" in
  let* mro_connector_id = req "connector_id" in
  let* mro_link_id = opt_string_field fields "link_id" in
  let* mro_uri = req "uri" in
  let* mro_ambiguous_account = bool_field_default fields "ambiguous_account" in
  Ok
    {
      mro_call_id;
      mro_turn_id;
      mro_tool;
      mro_connector_id;
      mro_link_id;
      mro_uri;
      mro_ambiguous_account;
    }

let mcp_resource_origin_to_json o =
  J.obj
    [
      ("call_id", J.some (J.String o.mro_call_id));
      ("turn_id", J.opt (fun v -> J.String v) o.mro_turn_id);
      ("tool", J.some (J.String o.mro_tool));
      ("connector_id", J.some (J.String o.mro_connector_id));
      ("link_id", J.opt (fun v -> J.String v) o.mro_link_id);
      ("uri", J.some (J.String o.mro_uri));
      ( "ambiguous_account",
        if o.mro_ambiguous_account then J.some (J.Bool true) else None );
    ]

let mcp_resource_origin_checkpoint_of_json j =
  let* fields = fields_of j in
  let* origins_json = req_field fields "origins" in
  let* origins_array = as_array_strict origins_json in
  let* mroc_origins = map_result mcp_resource_origin_of_json origins_array in
  let* turns_json = req_field fields "turns" in
  let* mroc_turns = string_list_strict turns_json in
  let* mroc_current_turn_id = opt_string_field fields "current_turn_id" in
  Ok { mroc_origins; mroc_turns; mroc_current_turn_id }

let mcp_resource_origin_checkpoint_to_json c =
  J.obj
    [
      ( "origins",
        J.some (J.Array (List.map mcp_resource_origin_to_json c.mroc_origins)) );
      ("turns", J.some (str_list_to_json c.mroc_turns));
      ("current_turn_id", J.opt (fun v -> J.String v) c.mroc_current_turn_id);
    ]

(* ================= CodexHarnessMetadata ===========================
   history/src/lib.rs, declaration order and skip rules verbatim.
   serde(skip) fields (prepared_file_image_dimensions,
   producer_bounded_tool_audio, content_format) never appear on the
   wire and are ignored if present. client_authored has only
   #[serde(default)], so it always serializes. *)

type realtime_handoff_metadata = {
  rhm_event_id : string;
  rhm_realtime_session_id : string;
  rhm_observed_at_ms : int64;
  rhm_handoff_id : string;
  rhm_mode : P.realtime_handoff_mode;
  rhm_source_event_ids : string list;
}

type realtime_session_input_metadata = {
  rsim_event_id : string;
  rsim_realtime_session_id : string;
  rsim_observed_at_ms : int64;
  rsim_source_event_ids : string list;
}

type image_replay_source = {
  irs_prepared_url_digest : int list; (* Vec<u8> *)
  irs_detail : Models.image_detail option; (* always serialized *)
  irs_original_data_url : string;
}

type guardian_mcp_handoff = { gmh_recipient : string option (* AgentPath *) }

type codex_harness_metadata = {
  chm_realtime_handoff : realtime_handoff_metadata option;
  chm_realtime_session_input : realtime_session_input_metadata option;
  chm_realtime_session_end_input : bool;
  chm_history_sequence : int64 option;
  chm_sampled_through_sequence : int64 option;
  chm_image_replay_sources : image_replay_source list;
  chm_file_audio_transcripts : (string * string) list; (* BTreeMap *)
  chm_inline_audio_transcripts : string option list;
  chm_omitted_tool_audio_transcripts : string list; (* BTreeSet *)
  chm_guardian_sources : H.retained_source_full list;
  chm_guardian_review_ids : P.response_item_id list;
  chm_guardian_mcp_handoff : guardian_mcp_handoff option;
  chm_guardian_source_order_guidance : bool;
  chm_guardian_retained_omissions : H.guardian_retained_omissions option;
  chm_retained_source : H.retained_source_full option;
  chm_additional_context_tool_output : bool;
  chm_client_authored : bool;
  chm_retain_across_windows : bool option;
  chm_retain_in_children : bool option;
  chm_history_truncation_token_limit : int64 option;
  chm_tool_audio_budget_applied : bool;
  chm_delivered_assistant_message : string option;
  chm_delivered_assistant_message_incomplete : bool;
  chm_harness_authored_configuration : bool;
  chm_compaction_without_file_error_sources : bool;
  chm_compaction_model_hash : string option;
  chm_user_input_order : int64 option;
  chm_compaction_output : bool;
  chm_inherited_user_message : bool;
  chm_sender_user_messages : H.sender_user_messages_typed option;
}

let codex_harness_metadata_default =
  {
    chm_realtime_handoff = None;
    chm_realtime_session_input = None;
    chm_realtime_session_end_input = false;
    chm_history_sequence = None;
    chm_sampled_through_sequence = None;
    chm_image_replay_sources = [];
    chm_file_audio_transcripts = [];
    chm_inline_audio_transcripts = [];
    chm_omitted_tool_audio_transcripts = [];
    chm_guardian_sources = [];
    chm_guardian_review_ids = [];
    chm_guardian_mcp_handoff = None;
    chm_guardian_source_order_guidance = false;
    chm_guardian_retained_omissions = None;
    chm_retained_source = None;
    chm_additional_context_tool_output = false;
    chm_client_authored = false;
    chm_retain_across_windows = None;
    chm_retain_in_children = None;
    chm_history_truncation_token_limit = None;
    chm_tool_audio_budget_applied = false;
    chm_delivered_assistant_message = None;
    chm_delivered_assistant_message_incomplete = false;
    chm_harness_authored_configuration = false;
    chm_compaction_without_file_error_sources = false;
    chm_compaction_model_hash = None;
    chm_user_input_order = None;
    chm_compaction_output = false;
    chm_inherited_user_message = false;
    chm_sender_user_messages = None;
  }

let harness_metadata_is_default m = m = codex_harness_metadata_default

let retained_source_full_to_json s =
  H.retained_source_typed_to_json
    {
      H.rst_message_id = s.H.source_message_id;
      rst_turn_id = s.H.source_turn_id;
      rst_role = s.H.source_role;
      rst_revision = s.H.source_revision;
      rst_complete = s.H.source_complete;
    }

let retained_source_full_of_json j =
  let* fields = fields_of j in
  let* () = check_duplicates [ "id"; "revision"; "complete" ] fields in
  let* () =
    match List.assoc_opt "id" fields with
    | Some (J.Object id_fields) ->
        check_duplicates [ "message_id"; "turn_id"; "role" ] id_fields
    | _ -> Ok ()
  in
  match H.retained_source_typed_of_json j with
  | Some s -> Ok (H.retained_source_full_of_typed s)
  | None -> Error "invalid type: map, expected struct RetainedSource"

let realtime_handoff_metadata_of_json j =
  let* fields = fields_of j in
  let req name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let* rhm_event_id = req "event_id" in
  let* rhm_realtime_session_id = req "realtime_session_id" in
  let* observed = req_field fields "observed_at_ms" in
  let* rhm_observed_at_ms = as_i64_strict observed in
  let* rhm_handoff_id = req "handoff_id" in
  let* mode_s = req "mode" in
  let* rhm_mode =
    match mode_s with
    | "start" -> Ok P.Realtime_handoff_start
    | "steer" -> Ok P.Realtime_handoff_steer
    | other ->
        Error
          (Printf.sprintf "unknown variant `%s`, expected `start` or `steer`"
             other)
  in
  let* ids = req_field fields "source_event_ids" in
  let* rhm_source_event_ids = string_list_strict ids in
  Ok
    {
      rhm_event_id;
      rhm_realtime_session_id;
      rhm_observed_at_ms;
      rhm_handoff_id;
      rhm_mode;
      rhm_source_event_ids;
    }

let realtime_handoff_metadata_to_json m =
  J.obj
    [
      ("event_id", J.some (J.String m.rhm_event_id));
      ("realtime_session_id", J.some (J.String m.rhm_realtime_session_id));
      ("observed_at_ms", J.some (J.int64 m.rhm_observed_at_ms));
      ("handoff_id", J.some (J.String m.rhm_handoff_id));
      ( "mode",
        J.some (J.String (P.realtime_handoff_mode_to_string m.rhm_mode)) );
      ("source_event_ids", J.some (str_list_to_json m.rhm_source_event_ids));
    ]

let realtime_session_input_metadata_of_json j =
  let* fields = fields_of j in
  let req name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let* rsim_event_id = req "event_id" in
  let* rsim_realtime_session_id = req "realtime_session_id" in
  let* observed = req_field fields "observed_at_ms" in
  let* rsim_observed_at_ms = as_i64_strict observed in
  let* ids = req_field fields "source_event_ids" in
  let* rsim_source_event_ids = string_list_strict ids in
  Ok
    {
      rsim_event_id;
      rsim_realtime_session_id;
      rsim_observed_at_ms;
      rsim_source_event_ids;
    }

let realtime_session_input_metadata_to_json m =
  J.obj
    [
      ("event_id", J.some (J.String m.rsim_event_id));
      ("realtime_session_id", J.some (J.String m.rsim_realtime_session_id));
      ("observed_at_ms", J.some (J.int64 m.rsim_observed_at_ms));
      ("source_event_ids", J.some (str_list_to_json m.rsim_source_event_ids));
    ]

let image_replay_source_of_json j =
  let* fields = fields_of j in
  let* digest_json = req_field fields "prepared_url_digest" in
  let* digest_array = as_array_strict digest_json in
  let* irs_prepared_url_digest =
    map_result
      (fun v ->
        let* n = as_u64_strict v in
        if n > 255L then
          Error
            (Printf.sprintf "invalid value: integer `%Ld`, expected u8" n)
        else Ok (Int64.to_int n))
      digest_array
  in
  let* detail_json = req_field fields "detail" in
  let* irs_detail =
    match detail_json with
    | J.Null -> Ok None
    | J.String s -> (
        match Models.image_detail_of_string s with
        | Some d -> Ok (Some d)
        | None ->
            Error
              (Printf.sprintf
                 "unknown variant `%s`, expected one of `auto`, `low`, \
                  `high`, `original`"
                 s))
    | other -> invalid_type "enum ImageDetail" other
  in
  let* url_json = req_field fields "original_data_url" in
  let* irs_original_data_url = as_string_strict url_json in
  Ok { irs_prepared_url_digest; irs_detail; irs_original_data_url }

let image_replay_source_to_json s =
  J.obj
    [
      ( "prepared_url_digest",
        J.some (J.Array (List.map J.int s.irs_prepared_url_digest)) );
      ( "detail",
        J.some
          (match s.irs_detail with
           | None -> J.Null
           | Some d -> J.String (Models.image_detail_to_string d)) );
      ("original_data_url", J.some (J.String s.irs_original_data_url));
    ]

let guardian_mcp_handoff_of_json j =
  let* fields = fields_of j in
  let* gmh_recipient = opt_string_field fields "recipient" in
  Ok { gmh_recipient }

let guardian_mcp_handoff_to_json h =
  J.obj [ ("recipient", J.opt (fun v -> J.String v) h.gmh_recipient) ]

let harness_metadata_known_fields =
  [
    "realtime_handoff"; "realtime_session_input";
    "realtime_session_end_input"; "history_sequence";
    "sampled_through_sequence"; "image_replay_sources";
    "file_audio_transcripts"; "inline_audio_transcripts";
    "omitted_tool_audio_transcripts"; "guardian_sources";
    "guardian_review_ids"; "guardian_mcp_handoff";
    "guardian_source_order_guidance"; "guardian_retained_omissions";
    "retained_source"; "additional_context_tool_output";
    "client_authored"; "retain_across_windows"; "retain_in_children";
    "fallback_token_limit_override"; "tool_audio_budget_applied";
    "delivered_assistant_message";
    "delivered_assistant_message_incomplete";
    "harness_authored_configuration";
    "compaction_without_file_error_sources"; "compaction_model_hash";
    "user_input_order"; "compaction_output"; "inherited_user_message";
    "sender_user_messages";
  ]

let codex_harness_metadata_of_json j =
  let* fields = fields_of j in
  let* () = check_duplicates harness_metadata_known_fields fields in
  let opt name decode = opt_field fields name decode in
  let vec name decode =
    match List.assoc_opt name fields with
    | None -> Ok []
    | Some v ->
        let* xs = as_array_strict v in
        map_result decode xs
  in
  let* chm_realtime_handoff = opt "realtime_handoff" realtime_handoff_metadata_of_json in
  let* chm_realtime_session_input =
    opt "realtime_session_input" realtime_session_input_metadata_of_json
  in
  let* chm_realtime_session_end_input =
    bool_field_default fields "realtime_session_end_input"
  in
  let* chm_history_sequence = opt_u64_field fields "history_sequence" in
  let* chm_sampled_through_sequence =
    opt_u64_field fields "sampled_through_sequence"
  in
  let* chm_image_replay_sources = vec "image_replay_sources" image_replay_source_of_json in
  let* chm_file_audio_transcripts =
    match List.assoc_opt "file_audio_transcripts" fields with
    | None -> Ok []
    | Some v -> btree_map_of_json as_string_strict v
  in
  let* chm_inline_audio_transcripts =
    vec "inline_audio_transcripts" (function
      | J.Null -> Ok None
      | J.String s -> Ok (Some s)
      | other -> invalid_type "an option" other)
  in
  let* chm_omitted_tool_audio_transcripts =
    match List.assoc_opt "omitted_tool_audio_transcripts" fields with
    | None -> Ok []
    | Some v -> btree_set_of_json v
  in
  let* chm_guardian_sources = vec "guardian_sources" retained_source_full_of_json in
  let* chm_guardian_review_ids =
    vec "guardian_review_ids" (fun v ->
        match P.response_item_id_of_json v with
        | Some id -> Ok id
        | None -> Error "invalid type: expected ResponseItemId")
  in
  let* chm_guardian_mcp_handoff =
    opt "guardian_mcp_handoff" guardian_mcp_handoff_of_json
  in
  let* chm_guardian_source_order_guidance =
    bool_field_default fields "guardian_source_order_guidance"
  in
  let* chm_guardian_retained_omissions =
    opt "guardian_retained_omissions" (fun v ->
        let* omissions_fields = fields_of v in
        let* user = bool_field_default omissions_fields "user_instructions" in
        let* assistant =
          bool_field_default omissions_fields "assistant_context"
        in
        (* upstream struct has no serde defaults: both required *)
        let* _ = req_field omissions_fields "user_instructions" in
        let* _ = req_field omissions_fields "assistant_context" in
        Ok
          {
            H.omissions_user_instructions = user;
            omissions_assistant_context = assistant;
          })
  in
  let* chm_retained_source = opt "retained_source" retained_source_full_of_json in
  let* chm_additional_context_tool_output =
    bool_field_default fields "additional_context_tool_output"
  in
  let* chm_client_authored = bool_field_default fields "client_authored" in
  let* chm_retain_across_windows =
    opt "retain_across_windows" as_bool_strict
  in
  let* chm_retain_in_children = opt "retain_in_children" as_bool_strict in
  let* chm_history_truncation_token_limit =
    opt_u64_field fields "fallback_token_limit_override"
  in
  let* chm_tool_audio_budget_applied =
    bool_field_default fields "tool_audio_budget_applied"
  in
  let* chm_delivered_assistant_message =
    opt_string_field fields "delivered_assistant_message"
  in
  let* chm_delivered_assistant_message_incomplete =
    bool_field_default fields "delivered_assistant_message_incomplete"
  in
  let* chm_harness_authored_configuration =
    bool_field_default fields "harness_authored_configuration"
  in
  let* chm_compaction_without_file_error_sources =
    bool_field_default fields "compaction_without_file_error_sources"
  in
  let* chm_compaction_model_hash =
    opt_string_field fields "compaction_model_hash"
  in
  let* chm_user_input_order = opt_u64_field fields "user_input_order" in
  let* chm_compaction_output = bool_field_default fields "compaction_output" in
  let* chm_inherited_user_message =
    bool_field_default fields "inherited_user_message"
  in
  let* chm_sender_user_messages =
    opt "sender_user_messages" (fun v ->
        let* sender_fields = fields_of v in
        let req name =
          let* x = req_field sender_fields name in
          as_string_strict x
        in
        let* receiver_turn_id = req "receiver_turn_id" in
        let* receiver_message_id = req "receiver_message_id" in
        let* sender_text = req "text" in
        Ok { H.receiver_turn_id; receiver_message_id; sender_text })
  in
  Ok
    {
      chm_realtime_handoff;
      chm_realtime_session_input;
      chm_realtime_session_end_input;
      chm_history_sequence;
      chm_sampled_through_sequence;
      chm_image_replay_sources;
      chm_file_audio_transcripts;
      chm_inline_audio_transcripts;
      chm_omitted_tool_audio_transcripts;
      chm_guardian_sources;
      chm_guardian_review_ids;
      chm_guardian_mcp_handoff;
      chm_guardian_source_order_guidance;
      chm_guardian_retained_omissions;
      chm_retained_source;
      chm_additional_context_tool_output;
      chm_client_authored;
      chm_retain_across_windows;
      chm_retain_in_children;
      chm_history_truncation_token_limit;
      chm_tool_audio_budget_applied;
      chm_delivered_assistant_message;
      chm_delivered_assistant_message_incomplete;
      chm_harness_authored_configuration;
      chm_compaction_without_file_error_sources;
      chm_compaction_model_hash;
      chm_user_input_order;
      chm_compaction_output;
      chm_inherited_user_message;
      chm_sender_user_messages;
    }

let codex_harness_metadata_to_json m =
  let skip_bool name value =
    (name, if value then J.some (J.Bool true) else None)
  in
  let skip_vec name encode values =
    (name, if values = [] then None else J.some (J.Array (List.map encode values)))
  in
  J.obj
    [
      ( "realtime_handoff",
        J.opt realtime_handoff_metadata_to_json m.chm_realtime_handoff );
      ( "realtime_session_input",
        J.opt realtime_session_input_metadata_to_json
          m.chm_realtime_session_input );
      skip_bool "realtime_session_end_input" m.chm_realtime_session_end_input;
      ("history_sequence", J.opt J.int64 m.chm_history_sequence);
      ( "sampled_through_sequence",
        J.opt J.int64 m.chm_sampled_through_sequence );
      skip_vec "image_replay_sources" image_replay_source_to_json
        m.chm_image_replay_sources;
      ( "file_audio_transcripts",
        if m.chm_file_audio_transcripts = [] then None
        else
          J.some
            (btree_map_to_json (fun s -> J.String s)
               m.chm_file_audio_transcripts) );
      skip_vec "inline_audio_transcripts"
        (function None -> J.Null | Some s -> J.String s)
        m.chm_inline_audio_transcripts;
      ( "omitted_tool_audio_transcripts",
        if m.chm_omitted_tool_audio_transcripts = [] then None
        else J.some (btree_set_to_json m.chm_omitted_tool_audio_transcripts) );
      skip_vec "guardian_sources" retained_source_full_to_json
        m.chm_guardian_sources;
      skip_vec "guardian_review_ids" P.response_item_id_to_json
        m.chm_guardian_review_ids;
      ( "guardian_mcp_handoff",
        J.opt guardian_mcp_handoff_to_json m.chm_guardian_mcp_handoff );
      skip_bool "guardian_source_order_guidance"
        m.chm_guardian_source_order_guidance;
      ( "guardian_retained_omissions",
        J.opt H.guardian_retained_omissions_to_json
          m.chm_guardian_retained_omissions );
      ("retained_source", J.opt retained_source_full_to_json m.chm_retained_source);
      skip_bool "additional_context_tool_output"
        m.chm_additional_context_tool_output;
      ("client_authored", J.some (J.Bool m.chm_client_authored));
      ("retain_across_windows", J.opt (fun b -> J.Bool b) m.chm_retain_across_windows);
      ("retain_in_children", J.opt (fun b -> J.Bool b) m.chm_retain_in_children);
      ( "fallback_token_limit_override",
        J.opt J.int64 m.chm_history_truncation_token_limit );
      skip_bool "tool_audio_budget_applied" m.chm_tool_audio_budget_applied;
      ( "delivered_assistant_message",
        J.opt (fun s -> J.String s) m.chm_delivered_assistant_message );
      skip_bool "delivered_assistant_message_incomplete"
        m.chm_delivered_assistant_message_incomplete;
      skip_bool "harness_authored_configuration"
        m.chm_harness_authored_configuration;
      skip_bool "compaction_without_file_error_sources"
        m.chm_compaction_without_file_error_sources;
      ( "compaction_model_hash",
        J.opt (fun s -> J.String s) m.chm_compaction_model_hash );
      ("user_input_order", J.opt J.int64 m.chm_user_input_order);
      skip_bool "compaction_output" m.chm_compaction_output;
      skip_bool "inherited_user_message" m.chm_inherited_user_message;
      ( "sender_user_messages",
        J.opt H.sender_messages_to_json m.chm_sender_user_messages );
    ]

(* lib.rs confirmed_delivery / mark_retained_sources_incomplete *)
let harness_confirmed_delivery m =
  if m.chm_delivered_assistant_message_incomplete then Some ("", true)
  else
    Option.map
      (fun text -> (text, text = ""))
      m.chm_delivered_assistant_message

let harness_mark_retained_sources_incomplete m =
  {
    m with
    chm_guardian_review_ids = [];
    chm_guardian_source_order_guidance = false;
    chm_guardian_retained_omissions = None;
    chm_retained_source =
      Option.map
        (fun s -> { s with H.source_complete = false })
        m.chm_retained_source;
    chm_guardian_sources =
      List.map
        (fun s -> { s with H.source_complete = false })
        m.chm_guardian_sources;
  }

(* ================= RetainedContext strict =========================
   retained_context.rs checkpoint shape: verified_answers and
   incomplete are required; user_messages_incomplete defaults to
   true for old checkpoints (missing_message_history); the other
   families default empty/false; sender_deliveries skips when
   empty. Ordered<T> flattens the value beside revision/inherited/
   order. *)

let retained_user_message_strict_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates
      [ "turn_id"; "message_id"; "text"; "complete"; "origin"; "phase" ]
      fields
  in
  let req name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let* rum_turn_id = req "turn_id" in
  (* message_id is Option without serde(default): absent is
     still None upstream (round 74) *)
  let* rum_message_id =
    match List.assoc_opt "message_id" fields with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> Ok (Some s)
    | Some other -> invalid_type "an option" other
  in
  let* rum_text = req "text" in
  let* complete_json = req_field fields "complete" in
  let* rum_complete = as_bool_strict complete_json in
  let* rum_origin =
    match List.assoc_opt "origin" fields with
    | None -> Ok H.Origin_user
    | Some (J.String "user") -> Ok H.Origin_user
    | Some (J.String "heartbeat") -> Ok H.Origin_heartbeat
    | Some (J.String other) ->
        Error
          (Printf.sprintf
             "unknown variant `%s`, expected `user` or `heartbeat`" other)
    | Some other -> invalid_type "enum UserInputOrigin" other
  in
  let* rum_phase =
    match List.assoc_opt "phase" fields with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match Models.message_phase_of_string s with
        | Some p -> Ok (Some p)
        | None -> Error (Printf.sprintf "unknown variant `%s`" s))
    | Some other -> invalid_type "enum MessagePhase" other
  in
  Ok
    {
      H.rum_turn_id;
      rum_message_id;
      rum_text;
      rum_complete;
      rum_origin;
      rum_phase;
    }

let verified_answer_strict_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates [ "turn_id"; "call_id"; "questions" ] fields
  in
  let req name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let* va_turn_id = req "turn_id" in
  let* va_call_id = req "call_id" in
  let* questions_json = req_field fields "questions" in
  let* questions_array = as_array_strict questions_json in
  let* questions =
    map_result
      (fun q ->
        let* qfields = fields_of q in
        let* () = check_duplicates [ "question"; "answer" ] qfields in
        let* question_json = req_field qfields "question" in
        let* question = as_string_strict question_json in
        let* answer_json = req_field qfields "answer" in
        let* answer = as_string_strict answer_json in
        Ok { H.question; answer })
      questions_array
  in
  Ok { H.va_turn_id; va_call_id; questions }

let accepted_file_audio_strict_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates [ "turn_id"; "model"; "provider"; "file_ids" ] fields
  in
  let req name =
    let* v = req_field fields name in
    as_string_strict v
  in
  let* afa_turn_id = req "turn_id" in
  let* afa_model = req "model" in
  let* afa_provider = req "provider" in
  let* ids_json = req_field fields "file_ids" in
  let* afa_file_ids = btree_set_of_json ids_json in
  Ok { H.afa_turn_id; afa_model; afa_provider; afa_file_ids }

let ordered_strict_of_json value_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates [ "revision"; "inherited"; "order" ] fields
  in
  let* ord_revision =
    match List.assoc_opt "revision" fields with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.response_item_id_of_json v with
        | Some id -> Ok (Some id)
        | None -> Error "invalid type: expected ResponseItemId")
  in
  let* ord_inherited = bool_field_default fields "inherited" in
  let* ord_order =
    match List.assoc_opt "order" fields with
    | None -> Ok 0L
    | Some v -> as_u64_strict v
  in
  let* ord_value = value_of_json j in
  Ok { H.ord_revision; ord_inherited; ord_order; ord_value }

let retained_context_strict_of_json j =
  let* fields = fields_of j in
  let* () =
    check_duplicates
      [
        "accepted_file_audio"; "verified_answers"; "incomplete";
        "user_messages"; "user_messages_incomplete"; "assistant_messages";
        "message_retention"; "assistant_messages_incomplete"; "next_order";
        "sender_deliveries";
      ]
      fields
  in
  let* rc_accepted_file_audio =
    opt_field fields "accepted_file_audio" accepted_file_audio_strict_of_json
  in
  let* verified_json = req_field fields "verified_answers" in
  let* verified_array = as_array_strict verified_json in
  let* rc_verified_answers =
    map_result (ordered_strict_of_json verified_answer_strict_of_json)
      verified_array
  in
  let* incomplete_json = req_field fields "incomplete" in
  let* rc_verified_answers_incomplete = as_bool_strict incomplete_json in
  let family name =
    match List.assoc_opt name fields with
    | None -> Ok []
    | Some v ->
        let* xs = as_array_strict v in
        map_result
          (ordered_strict_of_json retained_user_message_strict_of_json)
          xs
  in
  let* rc_user_messages = family "user_messages" in
  let* rc_user_messages_incomplete =
    match List.assoc_opt "user_messages_incomplete" fields with
    | None -> Ok true (* missing_message_history *)
    | Some v -> as_bool_strict v
  in
  let* rc_assistant_messages = family "assistant_messages" in
  let* rc_message_retention =
    opt_field fields "message_retention" (fun v ->
        let* retention_fields = fields_of v in
        let* () =
          check_duplicates
            [ "thread_id"; "assistant_record_bytes"; "user_record_bytes" ]
            retention_fields
        in
        let* thread_json = req_field retention_fields "thread_id" in
        let* retention_thread_id = as_string_strict thread_json in
        let* retention_thread_id =
          match Codex_ids.Thread_id.from_string retention_thread_id with
          | Ok normalized -> Ok normalized
          | Error e -> Error ("message_retention.thread_id: " ^ e)
        in
        (* GuardianRetentionPolicy is flattened beside thread_id *)
        let opt_usize name =
          match List.assoc_opt name retention_fields with
          | None | Some J.Null -> Ok None
          | Some x ->
              let* n = as_u64_strict x in
              Ok (Some (Int64.to_int n))
        in
        let* assistant_record_bytes = opt_usize "assistant_record_bytes" in
        let* user_record_bytes = opt_usize "user_record_bytes" in
        Ok
          {
            H.retention_thread_id;
            retention_policy =
              { H.assistant_record_bytes; user_record_bytes };
          })
  in
  let* rc_assistant_messages_incomplete =
    bool_field_default fields "assistant_messages_incomplete"
  in
  let* rc_next_order =
    match List.assoc_opt "next_order" fields with
    | None -> Ok 0L
    | Some v -> as_u64_strict v
  in
  let* rc_sender_deliveries =
    match List.assoc_opt "sender_deliveries" fields with
    | None -> Ok []
    | Some v ->
        let* xs = as_array_strict v in
        map_result
          (ordered_strict_of_json (fun sender ->
               let* sender_fields = fields_of sender in
               let* () =
                 check_duplicates
                   [ "receiver_turn_id"; "receiver_message_id"; "text" ]
                   sender_fields
               in
               let req name =
                 let* x = req_field sender_fields name in
                 as_string_strict x
               in
               let* receiver_turn_id = req "receiver_turn_id" in
               let* receiver_message_id = req "receiver_message_id" in
               let* sender_text = req "text" in
               Ok { H.receiver_turn_id; receiver_message_id; sender_text }))
          xs
  in
  Ok
    {
      H.rc_accepted_file_audio;
      rc_verified_answers;
      rc_verified_answers_incomplete;
      rc_user_messages;
      rc_user_messages_incomplete;
      rc_assistant_messages;
      rc_message_retention;
      rc_assistant_messages_incomplete;
      rc_next_order;
      rc_sender_deliveries;
    }

(* RetainedContextEvent strict: tag required, variants exact. *)
let retained_context_event_strict_of_json j =
  let* fields = fields_of j in
  let* type_json = req_field fields "type" in
  let* tag = as_string_strict type_json in
  match tag with
  | "accepted_file_audio" ->
      let* () = check_duplicates [ "type"; "evidence" ] fields in
      let* evidence_json = req_field fields "evidence" in
      let* evidence = accepted_file_audio_strict_of_json evidence_json in
      Ok (H.Event_accepted_file_audio evidence)
  | "verified_answer" ->
      let* () = check_duplicates [ "type"; "acceptance_order" ] fields in
      let* answer = verified_answer_strict_of_json j in
      let* acceptance_order = opt_u64_field fields "acceptance_order" in
      Ok (H.Event_verified_answer { answer; acceptance_order })
  | "delivered_assistant_message" ->
      let* () =
        check_duplicates
          [ "type"; "acceptance_order"; "retained_source" ] fields
      in
      let* message = retained_user_message_strict_of_json j in
      let* order_json = req_field fields "acceptance_order" in
      let* acceptance_order = as_u64_strict order_json in
      let* retained_source =
        opt_field fields "retained_source" retained_source_full_of_json
      in
      Ok
        (H.Event_delivered_assistant_message
           { message; acceptance_order; retained_source })
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `accepted_file_audio`, \
            `verified_answer`, `delivered_assistant_message`"
           other)

(* ================= CompactedItem typed ============================
   rollout_payload.rs CompactedItemWire: replacement_history items
   are ItemPayloads (flattened item + id_allocation), metadata is
   a parallel list present only when some envelope carries
   metadata (missing entries serialize as default metadata), and
   window_id is untagged: a number is the legacy window number. *)

type response_item_envelope = {
  rie_item : Models.response_item;
  rie_id_allocation : P.response_item_id_allocation option;
  rie_metadata : codex_harness_metadata option;
}

type compacted_item_typed = {
  cit_message : string;
  cit_replacement_history : response_item_envelope list option;
  cit_guardian_history : response_item_envelope list option;
  cit_retained_context : H.retained_context option;
  cit_mcp_resource_origins : mcp_resource_origin_checkpoint option;
  cit_window_number : int64 option;
  cit_first_window_id : P.context_window_id option;
  cit_previous_window_id : P.context_window_id option;
  cit_window_id : P.context_window_id option;
  cit_compaction_response_id : string option;
  cit_latest_token_usage_record : Proto.token_usage_record option;
  cit_resume_metadata : H.compaction_resume_metadata_full option;
}

(* ItemPayload decode: strip id_allocation, decode the item, then
   reattach the allocation only when the item carries an id;
   an allocation beside an id-less item is dropped upstream. *)
let item_payload_of_json j =
  let* fields = fields_of j in
  let allocation =
    Option.bind (List.assoc_opt "id_allocation" fields) P.allocation_of_json
  in
  let item_fields =
    List.filter (fun (k, _) -> k <> "id_allocation") fields
  in
  let* item = Models.response_item_of_json (J.Object item_fields) in
  let allocation =
    match J.opt_string (Models.response_item_to_json item) "id" with
    | Some _ -> allocation
    | None -> None
  in
  Ok (item, allocation)

let item_payload_to_json (item, allocation) =
  match Models.response_item_to_json item with
  | J.Object fields ->
      J.Object
        (fields
        @ (match allocation with
           | Some alloc -> [ ("id_allocation", P.allocation_to_json alloc) ]
           | None -> []))
  | other -> other

let compacted_item_typed_of_json j =
  let* fields = fields_of j in
  let* message_json = req_field fields "message" in
  let* cit_message = as_string_strict message_json in
  let* replacement_items =
    opt_field fields "replacement_history" (fun v ->
        let* xs = as_array_strict v in
        map_result item_payload_of_json xs)
  in
  let* replacement_metadata =
    opt_field fields "replacement_history_metadata" (fun v ->
        let* xs = as_array_strict v in
        map_result codex_harness_metadata_of_json xs)
  in
  let* cit_replacement_history =
    match (replacement_items, replacement_metadata) with
    | Some items, Some metadata ->
        if List.length items <> List.length metadata then
          Error
            (Printf.sprintf
               "replacement_history_metadata has %d entries for %d history \
                items"
               (List.length metadata) (List.length items))
        else
          Ok
            (Some
               (List.map2
                  (fun (rie_item, rie_id_allocation) metadata ->
                    { rie_item; rie_id_allocation; rie_metadata = Some metadata })
                  items metadata))
    | Some items, None ->
        Ok
          (Some
             (List.map
                (fun (rie_item, rie_id_allocation) ->
                  { rie_item; rie_id_allocation; rie_metadata = None })
                items))
    | None, Some _ ->
        Error "replacement_history_metadata requires replacement_history"
    | None, None -> Ok None
  in
  let* cit_guardian_history =
    opt_field fields "guardian_history" (fun v ->
        let* xs = as_array_strict v in
        map_result
          (fun entry ->
            let* entry_fields = fields_of entry in
            let* metadata =
              opt_field entry_fields "guardian_metadata"
                codex_harness_metadata_of_json
            in
            let item_json =
              J.Object
                (List.filter
                   (fun (k, _) -> k <> "guardian_metadata")
                   entry_fields)
            in
            let* rie_item, rie_id_allocation = item_payload_of_json item_json in
            Ok { rie_item; rie_id_allocation; rie_metadata = metadata })
          xs)
  in
  let* cit_retained_context =
    opt_field fields "retained_context" retained_context_strict_of_json
  in
  let* cit_mcp_resource_origins =
    opt_field fields "mcp_resource_origins"
      mcp_resource_origin_checkpoint_of_json
  in
  let* window_number_field = opt_u64_field fields "window_number" in
  let window_id_of name =
    match List.assoc_opt name fields with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.context_window_id_of_json v with
        | Some id -> Ok (Some id)
        | None -> Error "invalid type: expected ContextWindowId")
  in
  let* cit_first_window_id = window_id_of "first_window_id" in
  let* cit_previous_window_id = window_id_of "previous_window_id" in
  (* WindowIdWire untagged: string/object id, or legacy number *)
  let* cit_window_id, cit_window_number =
    match List.assoc_opt "window_id" fields with
    | None | Some J.Null -> Ok (None, window_number_field)
    | Some (J.Number _ as v) -> (
        match as_u64_strict v with
        | Ok legacy ->
            Ok
              ( None,
                match window_number_field with
                | Some _ as existing -> existing
                | None -> Some legacy )
        | Error e -> Error e)
    | Some v -> (
        match P.context_window_id_of_json v with
        | Some id -> Ok (Some id, window_number_field)
        | None -> Error "invalid type: expected ContextWindowId")
  in
  let* cit_compaction_response_id =
    opt_string_field fields "compaction_response_id"
  in
  let* cit_latest_token_usage_record =
    opt_field fields "latest_token_usage_record" (fun v ->
        Proto.token_usage_record_of_json_result v)
  in
  let* cit_resume_metadata =
    opt_field fields "resume_metadata" (fun v ->
        H.compaction_resume_metadata_full_of_json_result v)
  in
  Ok
    {
      cit_message;
      cit_replacement_history;
      cit_guardian_history;
      cit_retained_context;
      cit_mcp_resource_origins;
      cit_window_number;
      cit_first_window_id;
      cit_previous_window_id;
      cit_window_id;
      cit_compaction_response_id;
      cit_latest_token_usage_record;
      cit_resume_metadata;
    }

let compacted_item_typed_to_json c =
  let replacement_history, replacement_metadata =
    match c.cit_replacement_history with
    | None -> (None, None)
    | Some envelopes ->
        let items =
          J.Array
            (List.map
               (fun e -> item_payload_to_json (e.rie_item, e.rie_id_allocation))
               envelopes)
        in
        let metadata =
          if List.exists (fun e -> e.rie_metadata <> None) envelopes then
            Some
              (J.Array
                 (List.map
                    (fun e ->
                      codex_harness_metadata_to_json
                        (Option.value e.rie_metadata
                           ~default:codex_harness_metadata_default))
                    envelopes))
          else None
        in
        (Some items, metadata)
  in
  J.obj
    [
      ("message", J.some (J.String c.cit_message));
      ("replacement_history", replacement_history);
      ("replacement_history_metadata", replacement_metadata);
      ( "guardian_history",
        J.opt
          (fun envelopes ->
            J.Array
              (List.map
                 (fun e ->
                   match
                     item_payload_to_json (e.rie_item, e.rie_id_allocation)
                   with
                   | J.Object fields ->
                       J.Object
                         (fields
                         @ (match e.rie_metadata with
                            | Some metadata ->
                                [
                                  ( "guardian_metadata",
                                    codex_harness_metadata_to_json metadata );
                                ]
                            | None -> []))
                   | other -> other)
                 envelopes))
          c.cit_guardian_history );
      ( "retained_context",
        J.opt H.retained_context_to_json c.cit_retained_context );
      ( "mcp_resource_origins",
        J.opt mcp_resource_origin_checkpoint_to_json
          c.cit_mcp_resource_origins );
      ("window_number", J.opt J.int64 c.cit_window_number);
      ("first_window_id", J.opt P.context_window_id_to_json c.cit_first_window_id);
      ( "previous_window_id",
        J.opt P.context_window_id_to_json c.cit_previous_window_id );
      ("window_id", J.opt P.context_window_id_to_json c.cit_window_id);
      ( "compaction_response_id",
        J.some
          (match c.cit_compaction_response_id with
           | None -> J.Null
           | Some s -> J.String s) );
      ( "latest_token_usage_record",
        J.some
          (match c.cit_latest_token_usage_record with
           | None -> J.Null
           | Some record -> Proto.token_usage_record_to_json record) );
      ( "resume_metadata",
        J.opt H.compaction_resume_metadata_full_to_json c.cit_resume_metadata );
    ]

(* ================= RolloutItemWire strict =========================
   rollout_payload.rs: internally tagged by "type", snake_case,
   payload envelope per variant; response_item alone carries a
   sibling metadata field. Unknown tags are a serde unknown-variant
   error at this layer (the rollout reader's Item_unknown tolerance
   lives in Codex_rollout, above this). *)

let rollout_wire_variants =
  [
    "session_meta"; "dynamic_tools_updated"; "response_item";
    "inter_agent_communication"; "inter_agent_communication_metadata";
    "compacted"; "turn_context"; "token_usage_record"; "world_state";
    "retained_context"; "security_risk_score"; "event_msg";
    "realtime_item";
  ]

type rollout_item_typed =
  | Typed_session_meta of Proto.session_meta_line
  | Typed_dynamic_tools_updated of {
      thread_id : string;
      tools : Proto.dynamic_tool_spec list;
    }
  | Typed_response_item of response_item_envelope
  | Typed_inter_agent_communication of {
      communication : Proto.inter_agent_communication;
      id_allocation : P.response_item_id_allocation option;
    }
  | Typed_inter_agent_communication_metadata of { trigger_turn : bool }
  | Typed_compacted of compacted_item_typed
  | Typed_turn_context of Proto.turn_context_item
  | Typed_token_usage_record of Proto.token_usage_record
  | Typed_world_state of Proto.world_state_item
  | Typed_retained_context of H.retained_event_typed
  | Typed_security_risk_score of security_risk_score
  | Typed_event_msg of {
      event : Proto.event_msg;
      rejected_audio_file_ids : string list;
    }
  | Typed_realtime_item of P.realtime_item

let rollout_item_typed_type = function
  | Typed_session_meta _ -> "session_meta"
  | Typed_dynamic_tools_updated _ -> "dynamic_tools_updated"
  | Typed_response_item _ -> "response_item"
  | Typed_inter_agent_communication _ -> "inter_agent_communication"
  | Typed_inter_agent_communication_metadata _ ->
      "inter_agent_communication_metadata"
  | Typed_compacted _ -> "compacted"
  | Typed_turn_context _ -> "turn_context"
  | Typed_token_usage_record _ -> "token_usage_record"
  | Typed_world_state _ -> "world_state"
  | Typed_retained_context _ -> "retained_context"
  | Typed_security_risk_score _ -> "security_risk_score"
  | Typed_event_msg _ -> "event_msg"
  | Typed_realtime_item _ -> "realtime_item"

(* EventMsg payload with rejected-audio side channel: on encode,
   non-empty rejected ids require a failed TurnComplete and are
   injected into payload.error; on decode they are extracted only
   for TurnComplete, other events keep the field forwarded into
   the event object (where serde ignores it inside error). *)
let event_payload_to_json event rejected_audio_file_ids =
  if rejected_audio_file_ids = [] then Ok (Proto.event_msg_to_json event)
  else
    match event with
    | Proto.Turn_complete_event { error = Some _; _ } -> (
        match Proto.event_msg_to_json event with
        | J.Object fields -> (
            match List.assoc_opt "error" fields with
            | Some (J.Object error_fields) ->
                let error =
                  J.Object
                    (error_fields
                    @ [
                        ( "rejected_audio_file_ids",
                          str_list_to_json rejected_audio_file_ids );
                      ])
                in
                Ok
                  (J.Object
                     (List.map
                        (fun (k, v) -> if k = "error" then (k, error) else (k, v))
                        fields))
            | _ -> Error "audio rejection requires a failed turn")
        | _ -> Error "audio rejection requires a failed turn")
    | _ -> Error "audio rejection requires a failed turn"

let event_payload_of_json payload =
  let* fields = fields_of payload in
  let is_turn_complete =
    match List.assoc_opt "type" fields with
    | Some (J.String ("task_complete" | "turn_complete")) -> true
    | _ -> false
  in
  if not is_turn_complete then
    let* event = Proto.event_msg_of_json payload in
    Ok (event, [])
  else
    (* inspect only the error field, forward everything else *)
    let rejected, forwarded =
      match List.assoc_opt "error" fields with
      | Some (J.Object error_fields) -> (
          match List.assoc_opt "rejected_audio_file_ids" error_fields with
          | Some ids_json ->
              ( Some ids_json,
                J.Object
                  (List.map
                     (fun (k, v) ->
                       if k = "error" then
                         ( k,
                           J.Object
                             (List.filter
                                (fun (ek, _) ->
                                  ek <> "rejected_audio_file_ids")
                                error_fields) )
                       else (k, v))
                     fields) )
          | None -> (None, payload))
      | _ -> (None, payload)
    in
    let* event = Proto.event_msg_of_json forwarded in
    let* rejected_audio_file_ids =
      match rejected with
      | None -> Ok []
      | Some ids_json -> string_list_strict ids_json
    in
    Ok (event, rejected_audio_file_ids)

let rollout_item_typed_of_json j =
  let* fields = fields_of j in
  let* type_json = req_field fields "type" in
  let* tag = as_string_strict type_json in
  if not (List.mem tag rollout_wire_variants) then
    Error
      (Printf.sprintf "unknown variant `%s`, expected one of %s" tag
         (String.concat ", "
            (List.map (fun v -> "`" ^ v ^ "`") rollout_wire_variants)))
  else
    let* payload = req_field fields "payload" in
    match tag with
    | "session_meta" ->
        let* line = Proto.session_meta_line_of_json payload in
        Ok (Typed_session_meta line)
    | "dynamic_tools_updated" ->
        let* payload_fields = fields_of payload in
        let* thread_json = req_field payload_fields "thread_id" in
        let* thread_id = as_string_strict thread_json in
        let* tools_json = req_field payload_fields "tools" in
        let* tools_array = as_array_strict tools_json in
        let* tools = map_result Proto.dynamic_tool_spec_of_json_result tools_array in
        Ok (Typed_dynamic_tools_updated { thread_id; tools })
    | "response_item" ->
        let* rie_item, rie_id_allocation = item_payload_of_json payload in
        let* rie_metadata =
          opt_field fields "metadata" codex_harness_metadata_of_json
        in
        (* delivered-assistant-message rewrite recognition *)
        let as_rollout_item =
          R.Item_response_item
            {
              item = rie_item;
              metadata =
                Option.map codex_harness_metadata_to_json rie_metadata;
            }
        in
        (match H.delivered_assistant_message_of_rollout_item as_rollout_item with
         | Some event -> Ok (Typed_retained_context event)
         | None ->
             Ok (Typed_response_item { rie_item; rie_id_allocation; rie_metadata }))
    | "inter_agent_communication" ->
        let* payload_fields = fields_of payload in
        let allocation =
          Option.bind
            (List.assoc_opt "id_allocation" payload_fields)
            P.allocation_of_json
        in
        let stripped =
          J.Object
            (List.filter (fun (k, _) -> k <> "id_allocation") payload_fields)
        in
        let* communication = Proto.inter_agent_communication_of_json_result stripped in
        (* ItemPayload: allocation reattaches only beside an id. *)
        let id_allocation =
          match communication.Proto.id with
          | Some _ -> allocation
          | None -> None
        in
        Ok (Typed_inter_agent_communication { communication; id_allocation })
    | "inter_agent_communication_metadata" ->
        let* payload_fields = fields_of payload in
        let* trigger_json = req_field payload_fields "trigger_turn" in
        let* trigger_turn = as_bool_strict trigger_json in
        Ok (Typed_inter_agent_communication_metadata { trigger_turn })
    | "compacted" ->
        let* compacted = compacted_item_typed_of_json payload in
        Ok (Typed_compacted compacted)
    | "turn_context" ->
        let* context = Proto.turn_context_item_of_json payload in
        Ok (Typed_turn_context context)
    | "token_usage_record" ->
        let* record = Proto.token_usage_record_of_json_result payload in
        Ok (Typed_token_usage_record record)
    | "world_state" ->
        let* world = Proto.world_state_item_of_json_result payload in
        Ok (Typed_world_state world)
    | "retained_context" ->
        let* event = retained_context_event_strict_of_json payload in
        Ok (Typed_retained_context event)
    | "security_risk_score" ->
        let* score = security_risk_score_of_json payload in
        Ok (Typed_security_risk_score score)
    | "event_msg" ->
        let* event, rejected_audio_file_ids = event_payload_of_json payload in
        Ok (Typed_event_msg { event; rejected_audio_file_ids })
    | "realtime_item" ->
        let* item = realtime_item_strict_of_json payload in
        Ok (Typed_realtime_item item)
    | _ -> Error "unreachable rollout variant"

(* TurnContext wire compatibility: serialize_turn_context appends
   sandbox_policy (always) and file_system_sandbox_policy (only
   when it differs from the legacy projection) after the flattened
   context fields. The permission-profile conversion itself is the
   sandbox track's; callers supply the two JSON values. *)
let turn_context_wire_to_json ?sandbox_policy ?file_system_sandbox_policy
    context =
  match Proto.turn_context_item_to_json context with
  | J.Object fields ->
      J.Object
        (fields
        @ (match sandbox_policy with
           | Some policy -> [ ("sandbox_policy", policy) ]
           | None -> [])
        @ (match file_system_sandbox_policy with
           | Some policy -> [ ("file_system_sandbox_policy", policy) ]
           | None -> []))
  | other -> other

let rollout_item_typed_to_json item =
  let tagged tag payload_fields =
    Ok (J.obj (("type", J.some (J.String tag)) :: payload_fields))
  in
  match item with
  | Typed_session_meta line ->
      tagged "session_meta"
        [ ("payload", J.some (Proto.session_meta_line_to_json line)) ]
  | Typed_dynamic_tools_updated { thread_id; tools } ->
      tagged "dynamic_tools_updated"
        [
          ( "payload",
            J.some
              (J.obj
                 [
                   ("thread_id", J.some (J.String thread_id));
                   ( "tools",
                     J.some
                       (J.Array
                          (List.map Proto.dynamic_tool_spec_to_json tools)) );
                 ]) );
        ]
  | Typed_response_item envelope ->
      tagged "response_item"
        [
          ( "payload",
            J.some
              (item_payload_to_json
                 (envelope.rie_item, envelope.rie_id_allocation)) );
          ( "metadata",
            J.opt codex_harness_metadata_to_json envelope.rie_metadata );
        ]
  | Typed_inter_agent_communication { communication; id_allocation } ->
      tagged "inter_agent_communication"
        [
          ( "payload",
            J.some
              (match Proto.inter_agent_communication_to_json communication with
               | J.Object fields ->
                   J.Object
                     (fields
                     @ (match id_allocation with
                        | Some alloc ->
                            [ ("id_allocation", P.allocation_to_json alloc) ]
                        | None -> []))
               | other -> other) );
        ]
  | Typed_inter_agent_communication_metadata { trigger_turn } ->
      tagged "inter_agent_communication_metadata"
        [
          ( "payload",
            J.some (J.obj [ ("trigger_turn", J.some (J.Bool trigger_turn)) ]) );
        ]
  | Typed_compacted compacted ->
      tagged "compacted"
        [ ("payload", J.some (compacted_item_typed_to_json compacted)) ]
  | Typed_turn_context context ->
      tagged "turn_context"
        [ ("payload", J.some (Proto.turn_context_item_to_json context)) ]
  | Typed_token_usage_record record ->
      tagged "token_usage_record"
        [ ("payload", J.some (Proto.token_usage_record_to_json record)) ]
  | Typed_world_state world ->
      tagged "world_state"
        [ ("payload", J.some (Proto.world_state_item_to_json world)) ]
  | Typed_retained_context
      (H.Event_delivered_assistant_message
         { message; acceptance_order; retained_source }) ->
      (* rollout wire rewrites delivered messages as response items *)
      let rewritten =
        H.delivered_assistant_message_to_rollout_item message acceptance_order
          retained_source
      in
      Ok (R.rollout_item_to_json rewritten)
  | Typed_retained_context event ->
      tagged "retained_context"
        [ ("payload", J.some (H.retained_event_typed_to_json event)) ]
  | Typed_security_risk_score score ->
      tagged "security_risk_score"
        [ ("payload", J.some (security_risk_score_to_json score)) ]
  | Typed_event_msg { event; rejected_audio_file_ids } -> (
      match event_payload_to_json event rejected_audio_file_ids with
      | Ok payload -> tagged "event_msg" [ ("payload", J.some payload) ]
      | Error e -> Error e)
  | Typed_realtime_item item ->
      tagged "realtime_item"
        [ ("payload", J.some (realtime_item_strict_to_json item)) ]

(* ---- Round 9 (history crate surface): lib.rs realtime projection
   and rollout_payload.rs JsonSchema shape. ---- *)

(* ResponseItemEnvelope::validated_realtime_handoff /
   realtime_handoff_item: a user message with an id, a single
   input_text and a passthrough turn_id, beside realtime_handoff
   metadata. *)
let envelope_realtime_handoff_item envelope =
  match envelope.rie_metadata with
  | Some { chm_realtime_handoff = Some metadata; _ } -> (
      match envelope.rie_item with
      | Models.Message
          { id = Some input_item_id; role = "user";
            content = [ Models.Input_text { text } ]; passthrough; _ } -> (
          match
            Option.bind passthrough (fun p -> p.Models.pt_turn_id)
          with
          | Some turn_id ->
              Some
                { P.ri_id = metadata.rhm_event_id;
                  ri_realtime_session_id = metadata.rhm_realtime_session_id;
                  ri_observed_at_ms = Some metadata.rhm_observed_at_ms;
                  ri_content =
                    P.Realtime_turn_input_accepted
                      { handoff_id = metadata.rhm_handoff_id;
                        turn_id;
                        mode = metadata.rhm_mode;
                        source_event_ids = metadata.rhm_source_event_ids;
                        input_item_id;
                        input = text } }
          | None -> None)
      | _ -> None)
  | _ -> None

(* ResponseItemEnvelope::realtime_session_input_item: chunk receipt
   projected from its canonical model input (no turn_id required). *)
let envelope_realtime_session_input_item envelope =
  match envelope.rie_metadata with
  | Some { chm_realtime_session_input = Some metadata; _ } -> (
      match envelope.rie_item with
      | Models.Message
          { id = Some input_item_id; role = "user";
            content = [ Models.Input_text { text } ]; _ } ->
          Some
            { P.ri_id = metadata.rsim_event_id;
              ri_realtime_session_id = metadata.rsim_realtime_session_id;
              ri_observed_at_ms = Some metadata.rsim_observed_at_ms;
              ri_content =
                P.Realtime_session_input_saved
                  { reason = P.Session_input_chunk;
                    source_event_ids = metadata.rsim_source_event_ids;
                    input_item_id;
                    input = text } }
      | _ -> None)
  | _ -> None

(* RolloutItem::realtime_item / event_msg accessors. *)
let rollout_item_typed_realtime_item = function
  | Typed_realtime_item item -> Some item
  | Typed_response_item envelope -> (
      match envelope_realtime_handoff_item envelope with
      | Some _ as item -> item
      | None -> envelope_realtime_session_input_item envelope)
  | _ -> None

let rollout_item_typed_event_msg = function
  | Typed_event_msg { event; _ } -> Some event
  | _ -> None

(* rollout_payload.rs RolloutItemWire JsonSchema (schemars derive):
   oneOf over the 13 tagged variants, each requiring type+payload;
   response_item alone carries sibling metadata; its payload is the
   flattened ItemPayload definition (item fields + id_allocation),
   shared by CompactedItem.replacement_history items, whose
   metadata sidecar items reference CodexHarnessMetadata. Neither
   replacement_history nor its sidecar is required. *)
let rollout_item_schema =
  let ref name = J.obj [ ("$ref", J.some (J.String ("#/definitions/" ^ name))) ] in
  let variant tag payload_ref extra_properties =
    J.obj
      [ ("type", J.some (J.String "object"));
        ("required",
         J.some (J.Array [ J.String "type"; J.String "payload" ]));
        ("properties",
         J.some
           (J.obj
              ([ ("type",
                  J.some
                    (J.obj
                       [ ("type", J.some (J.String "string"));
                         ("enum", J.some (J.Array [ J.String tag ])) ]));
                 ("payload", J.some (ref payload_ref)) ]
              @ extra_properties))) ]
  in
  let payload_item_ref = "ItemPayload_ResponseItem" in
  J.obj
    [ ("$schema", J.some (J.String "http://json-schema.org/draft-07/schema#"));
      ("title", J.some (J.String "RolloutItem"));
      ("oneOf",
       J.some
         (J.Array
            [ variant "session_meta" "SessionMetaLine" [];
              variant "dynamic_tools_updated" "DynamicToolsUpdatedPayload" [];
              variant "response_item" payload_item_ref
                [ ("metadata", J.some (ref "CodexHarnessMetadata")) ];
              variant "inter_agent_communication"
                "ItemPayload_InterAgentCommunication" [];
              variant "inter_agent_communication_metadata"
                "InterAgentCommunicationMetadataPayload" [];
              variant "compacted" "CompactedItem" [];
              variant "turn_context" "TurnContextItem" [];
              variant "token_usage_record" "TokenUsageRecord" [];
              variant "world_state" "WorldStateItem" [];
              variant "retained_context" "RetainedContextEvent" [];
              variant "security_risk_score" "SecurityRiskScore" [];
              variant "event_msg" "EventMsg" [];
              variant "realtime_item" "RealtimeItem" [] ]));
      ("definitions",
       J.some
         (J.obj
            [ (payload_item_ref,
               J.some
                 (J.obj
                    [ ("type", J.some (J.String "object"));
                      ("properties",
                       J.some
                         (J.obj
                            [ ("id_allocation",
                               J.some (ref "ResponseItemIdAllocation")) ])) ]));
              ("CompactedItem",
               J.some
                 (J.obj
                    [ ("type", J.some (J.String "object"));
                      ("required",
                       J.some
                         (J.Array
                            [ J.String "message";
                              J.String "compaction_response_id";
                              J.String "latest_token_usage_record" ]));
                      ("properties",
                       J.some
                         (J.obj
                            [ ("message",
                               J.some
                                 (J.obj
                                    [ ("type", J.some (J.String "string")) ]));
                              ("replacement_history",
                               J.some
                                 (J.obj
                                    [ ("type", J.some (J.String "array"));
                                      ("items", J.some (ref payload_item_ref)) ]));
                              ("replacement_history_metadata",
                               J.some
                                 (J.obj
                                    [ ("type", J.some (J.String "array"));
                                      ("items",
                                       J.some (ref "CodexHarnessMetadata")) ])) ])) ]));
              ("CodexHarnessMetadata",
               J.some
                 (J.obj
                    [ ("type", J.some (J.String "object"));
                      ("required",
                       J.some (J.Array [ J.String "client_authored" ])) ])) ])) ]
