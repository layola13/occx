(* Protocol round 74: adversarial negative probes over the
   retained-context evidence wire (history/src/retained_context.rs
   RetainedContext checkpoint + RetainedContextEvent,
   retained_source.rs RetainedSource, sender_user_messages.rs,
   heartbeat.rs UserInputOrigin, protocol.rs
   GuardianRetentionPolicy / MessagePhase). Primary occurrence
   census is complete; round 62 probed the rollout envelope tag
   and the accepted_file_audio evidence shape, but the compacted
   checkpoint's retained_context was only checked to be an
   object and the verified_answer / delivered_assistant_message
   event arms only had acceptance_order validated on the main
   rollout path, so forged host evidence (a verified answer with
   no identity, an incomplete flag cleared by a wrong type, a
   heartbeat origin near-miss read as ordinary input) was
   honoured. Each probe is a wire that necessarily violates an
   upstream serde constraint (or a control pinning an upstream
   default / degradation) and asserts interception on the main
   path (Codex_rollout.rollout_item_of_json compacted /
   retained_context arms) and the typed strict layer
   (retained_context_strict_of_json /
   retained_context_event_strict_of_json), plus the gate
   sub-path. Controls pin upstream semantics: no
   deny_unknown_fields anywhere on this wire (unknown and
   duplicate-unknown fields ignored), Option fields absent or
   null are None (including message_id, which carries no serde
   default but is still Option), legacy checkpoints default
   user_messages_incomplete to true and the other families to
   empty / false / 0, origin and phase default and skip on
   serialize, file_ids is a BTreeSet (duplicates deduped,
   sorted), and wire roundtrip holds. Registered divergences,
   not probed as upstream-accept: MessagePhase skill / mention
   struct variants are valid upstream but the occx phase type
   carries only the three unit variants (round 56), and u64
   orders above i64 max error in the typed layer (int64
   storage). ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Rollout = Codex_rollout
module Typed = Codex_rollout_typed_payloads
module History = Codex_history

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* rollout_item_of_json arm, typed layer *)
  | Gate_connected_round74

let wiring_registry =
  [
    ("rollout_item_of_json compacted arm", Reached_inside_protocol);
    ("rollout_item_of_json retained_context arm", Reached_inside_protocol);
    ("compacted_item_of_json", Reached_inside_protocol);
    ("retained_context_payload_r", Reached_inside_protocol);
    ("retained_context_strict_of_json", Reached_inside_protocol);
    ("retained_context_event_strict_of_json", Reached_inside_protocol);
    ("retained_source_typed_of_json", Reached_inside_protocol);
    ("retained_context_gate", Gate_connected_round74);
  ]

(* Gate sub-path: a retained-context rollout line off the wire
   is only honoured when it parses strictly end to end. *)
let retained_context_gate json = Rollout.rollout_item_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let str s = J.String s
let num i = J.Number (string_of_int i)

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields
let dup fields key value = fields @ [ (key, value) ]

let question_fields =
  [ ("question", str "Publish?"); ("answer", str "Yes, but never publicly.") ]

let answer_fields =
  [
    ("turn_id", str "turn-1");
    ("call_id", str "ask-1");
    ("questions", J.Array [ obj question_fields ]);
  ]

let ordered_answer_fields = ("order", num 1) :: answer_fields

let message_fields =
  [
    ("turn_id", str "turn-1");
    ("message_id", str "msg-1");
    ("text", str "Keep the repository private.");
    ("complete", J.Bool true);
    ("origin", str "heartbeat");
    ("phase", str "final_answer");
  ]

let ordered_message_fields = ("order", num 2) :: message_fields

let audio_fields =
  [
    ("turn_id", str "turn-1");
    ("model", str "model-1");
    ("provider", str "provider-1");
    ("file_ids", J.Array [ str "file-b"; str "file-a" ]);
  ]

let retention_fields =
  [
    ("thread_id", str "01900000-0000-7000-8000-000000000001");
    ("assistant_record_bytes", num 4096);
    ("user_record_bytes", num 8192);
  ]

let sender_fields =
  [
    ("order", num 3);
    ("receiver_turn_id", str "turn-2");
    ("receiver_message_id", str "msg-2");
    ("text", str "delivered text");
  ]

let checkpoint_fields =
  [
    ("accepted_file_audio", obj audio_fields);
    ("verified_answers", J.Array [ obj ordered_answer_fields ]);
    ("incomplete", J.Bool false);
    ("user_messages", J.Array [ obj ordered_message_fields ]);
    ("user_messages_incomplete", J.Bool false);
    ("assistant_messages", J.Array []);
    ("message_retention", obj retention_fields);
    ("assistant_messages_incomplete", J.Bool false);
    ("next_order", num 4);
    ("sender_deliveries", J.Array [ obj sender_fields ]);
  ]

let source_fields =
  [
    ( "id",
      obj
        [
          ("message_id", str "msg-1");
          ("turn_id", str "turn-1");
          ("role", str "assistant");
        ] );
    ("revision", str "msg_7");
    ("complete", J.Bool true);
  ]

let answer_event_fields =
  ("type", str "verified_answer")
  :: answer_fields
  @ [ ("acceptance_order", num 1) ]

let delivered_event_fields =
  ("type", str "delivered_assistant_message")
  :: message_fields
  @ [ ("acceptance_order", num 2); ("retained_source", obj source_fields) ]

let audio_event_fields =
  [ ("type", str "accepted_file_audio"); ("evidence", obj audio_fields) ]

(* main path: rollout envelope around a payload *)
let line tag payload =
  obj [ ("type", str tag); ("payload", obj payload) ]

let compacted checkpoint =
  Rollout.rollout_item_of_json
    (line "compacted"
       [ ("message", str "summary"); ("retained_context", obj checkpoint) ])

let event fields = Rollout.rollout_item_of_json (line "retained_context" fields)

let typed_checkpoint fields = Typed.retained_context_strict_of_json (obj fields)

let typed_event fields = Typed.retained_context_event_strict_of_json (obj fields)

(* both layers must agree *)
let both_error_checkpoint fields =
  is_error (compacted fields) && is_error (typed_checkpoint fields)

let both_ok_checkpoint fields =
  is_ok (compacted fields) && is_ok (typed_checkpoint fields)

let both_error_event fields =
  is_error (event fields) && is_error (typed_event fields)

let both_ok_event fields = is_ok (event fields) && is_ok (typed_event fields)

let with_answer answer =
  set_field checkpoint_fields "verified_answers" (J.Array [ obj answer ])

let with_message message =
  set_field checkpoint_fields "user_messages" (J.Array [ obj message ])

let checks =
  [
    ( "checkpoint_verified_answers_required",
      both_error_checkpoint (without checkpoint_fields "verified_answers")
      && both_error_checkpoint
           (set_field checkpoint_fields "verified_answers" J.Null)
      && both_error_checkpoint
           (set_field checkpoint_fields "verified_answers" (obj []))
      && both_ok_checkpoint checkpoint_fields );
    ( "checkpoint_incomplete_not_cleared",
      both_error_checkpoint (without checkpoint_fields "incomplete")
      && both_error_checkpoint
           (set_field checkpoint_fields "incomplete" (str "false"))
      && both_error_checkpoint
           (set_field checkpoint_fields "incomplete" J.Null)
      && both_error_checkpoint
           (set_field checkpoint_fields "incomplete" (num 0))
      && (match typed_checkpoint checkpoint_fields with
          | Ok ctx -> not ctx.History.rc_verified_answers_incomplete
          | Error _ -> false) );
    ( "checkpoint_verified_answer_identity_not_fabricated",
      both_error_checkpoint (with_answer (without ordered_answer_fields "turn_id"))
      && both_error_checkpoint
           (with_answer (without ordered_answer_fields "call_id"))
      && both_error_checkpoint
           (with_answer (set_field ordered_answer_fields "call_id" (num 1)))
      && both_error_checkpoint
           (with_answer (without ordered_answer_fields "questions"))
      && both_error_checkpoint
           (with_answer
              (set_field ordered_answer_fields "questions"
                 (J.Array [ obj (without question_fields "answer") ])))
      && both_error_checkpoint
           (with_answer
              (set_field ordered_answer_fields "questions"
                 (J.Array [ obj (set_field question_fields "question" J.Null) ])))
      && both_error_checkpoint
           (with_answer
              (set_field ordered_answer_fields "questions" (J.Array [ num 1 ])))
      && (match typed_checkpoint checkpoint_fields with
          | Ok ctx -> (
              match ctx.History.rc_verified_answers with
              | [ entry ] ->
                  entry.History.ord_value.History.va_call_id = "ask-1"
              | _ -> false)
          | Error _ -> false) );
    ( "checkpoint_user_message_strict",
      both_error_checkpoint (with_message (without ordered_message_fields "text"))
      && both_error_checkpoint
           (with_message (without ordered_message_fields "complete"))
      && both_error_checkpoint
           (with_message
              (set_field ordered_message_fields "complete" (str "true")))
      && both_error_checkpoint
           (with_message (set_field ordered_message_fields "turn_id" J.Null))
      && both_error_checkpoint
           (with_message (set_field ordered_message_fields "message_id" (num 1)))
      && both_ok_checkpoint checkpoint_fields );
    ( "checkpoint_origin_near_miss_not_user",
      both_error_checkpoint
           (with_message
              (set_field ordered_message_fields "origin" (str "heartbeatt")))
      && both_error_checkpoint
           (with_message (set_field ordered_message_fields "origin" J.Null))
      && both_error_checkpoint
           (with_message (set_field ordered_message_fields "origin" (num 1)))
      && (match
            typed_checkpoint
              (with_message (without ordered_message_fields "origin"))
          with
          | Ok ctx -> (
              match ctx.History.rc_user_messages with
              | [ entry ] ->
                  entry.History.ord_value.History.rum_origin
                  = History.Origin_user
              | _ -> false)
          | Error _ -> false)
      && (match typed_checkpoint checkpoint_fields with
          | Ok ctx -> (
              match ctx.History.rc_user_messages with
              | [ entry ] ->
                  entry.History.ord_value.History.rum_origin
                  = History.Origin_heartbeat
              | _ -> false)
          | Error _ -> false) );
    ( "checkpoint_phase_strict",
      both_error_checkpoint
           (with_message
              (set_field ordered_message_fields "phase" (str "final")))
      && both_error_checkpoint
           (with_message (set_field ordered_message_fields "phase" (num 1)))
      && both_ok_checkpoint
           (with_message (without ordered_message_fields "phase"))
      && both_ok_checkpoint
           (with_message (set_field ordered_message_fields "phase" J.Null)) );
    ( "checkpoint_ordered_provenance_strict",
      both_error_checkpoint
           (with_answer (set_field ordered_answer_fields "order" (num (-1))))
      && both_error_checkpoint
           (with_answer
              (set_field ordered_answer_fields "order" (J.Number "1.5")))
      && both_error_checkpoint
           (with_answer (set_field ordered_answer_fields "order" (str "1")))
      && both_error_checkpoint
           (with_answer
              (("inherited", str "true") :: ordered_answer_fields))
      && both_error_checkpoint
           (with_answer (("revision", num 1) :: ordered_answer_fields))
      && both_error_checkpoint
           (with_answer
              (("revision", obj [ ("id", str "msg_1") ])
               :: ordered_answer_fields))
      && both_ok_checkpoint
           (with_answer (("revision", str "msg_1") :: ordered_answer_fields))
      && both_ok_checkpoint
           (with_answer (without ordered_answer_fields "order")) );
    ( "checkpoint_accepted_audio_strict",
      both_error_checkpoint
           (set_field checkpoint_fields "accepted_file_audio"
              (obj (without audio_fields "provider")))
      && both_error_checkpoint
           (set_field checkpoint_fields "accepted_file_audio"
              (obj (without audio_fields "file_ids")))
      && both_error_checkpoint
           (set_field checkpoint_fields "accepted_file_audio"
              (obj
                 (set_field audio_fields "file_ids"
                    (J.Array [ str "file-a"; num 1 ]))))
      && both_error_checkpoint
           (set_field checkpoint_fields "accepted_file_audio" (str "audio"))
      && both_ok_checkpoint
           (set_field checkpoint_fields "accepted_file_audio" J.Null)
      && both_ok_checkpoint (without checkpoint_fields "accepted_file_audio") );
    ( "checkpoint_message_retention_provenance",
      both_error_checkpoint
           (set_field checkpoint_fields "message_retention"
              (obj (set_field retention_fields "thread_id" (str "thread-1"))))
      && both_error_checkpoint
           (set_field checkpoint_fields "message_retention"
              (obj (without retention_fields "thread_id")))
      && both_error_checkpoint
           (set_field checkpoint_fields "message_retention"
              (obj
                 (set_field retention_fields "assistant_record_bytes"
                    (num (-1)))))
      && both_error_checkpoint
           (set_field checkpoint_fields "message_retention"
              (obj
                 (set_field retention_fields "user_record_bytes" (str "8192"))))
      && both_ok_checkpoint
           (set_field checkpoint_fields "message_retention"
              (obj [ ("thread_id", str "01900000-0000-7000-8000-000000000001") ]))
      && both_ok_checkpoint
           (set_field checkpoint_fields "message_retention" J.Null) );
    ( "checkpoint_sender_delivery_strict",
      both_error_checkpoint
           (set_field checkpoint_fields "sender_deliveries"
              (J.Array [ obj (without sender_fields "receiver_message_id") ]))
      && both_error_checkpoint
           (set_field checkpoint_fields "sender_deliveries"
              (J.Array [ obj (set_field sender_fields "text" J.Null) ]))
      && both_error_checkpoint
           (set_field checkpoint_fields "sender_deliveries" (obj []))
      && both_ok_checkpoint (without checkpoint_fields "sender_deliveries")
      && both_ok_checkpoint checkpoint_fields );
    ( "checkpoint_family_shapes_strict",
      both_error_checkpoint
           (set_field checkpoint_fields "user_messages" (obj []))
      && both_error_checkpoint
           (set_field checkpoint_fields "user_messages" (J.Array [ num 1 ]))
      && both_error_checkpoint
           (set_field checkpoint_fields "next_order" (num (-1)))
      && both_error_checkpoint
           (set_field checkpoint_fields "next_order" (str "4"))
      && both_error_checkpoint
           (set_field checkpoint_fields "assistant_messages_incomplete"
              (str "false"))
      && both_error_checkpoint
           (set_field checkpoint_fields "user_messages_incomplete" J.Null)
      && both_error_checkpoint
           (set_field checkpoint_fields "assistant_messages" J.Null) );
    ( "checkpoint_duplicate_fields_rejected",
      both_error_checkpoint (dup checkpoint_fields "incomplete" (J.Bool true))
      && both_error_checkpoint
           (dup checkpoint_fields "verified_answers" (J.Array []))
      && both_error_checkpoint
           (with_answer (dup ordered_answer_fields "turn_id" (str "turn-2")))
      && both_error_checkpoint
           (with_answer
              (set_field ordered_answer_fields "questions"
                 (J.Array [ obj (dup question_fields "answer" (str "No.")) ])))
      && both_error_checkpoint
           (with_message (dup ordered_message_fields "complete" (J.Bool false)))
      && both_error_checkpoint
           (set_field checkpoint_fields "message_retention"
              (obj
                 (dup retention_fields "thread_id"
                    (str "01900000-0000-7000-8000-000000000002")))) );
    ( "event_verified_answer_identity_not_fabricated",
      both_error_event (without answer_event_fields "turn_id")
      && both_error_event (without answer_event_fields "call_id")
      && both_error_event (set_field answer_event_fields "call_id" (num 1))
      && both_error_event (without answer_event_fields "questions")
      && both_error_event
           (set_field answer_event_fields "questions"
              (J.Array [ obj (without question_fields "question") ]))
      && both_ok_event answer_event_fields );
    ( "event_verified_answer_order_strict",
      both_error_event
           (set_field answer_event_fields "acceptance_order" (num (-1)))
      && both_error_event
           (set_field answer_event_fields "acceptance_order" (J.Number "1.5"))
      && both_error_event
           (set_field answer_event_fields "acceptance_order" (str "1"))
      && both_ok_event (without answer_event_fields "acceptance_order")
      && both_ok_event
           (set_field answer_event_fields "acceptance_order" J.Null) );
    ( "event_delivered_message_strict",
      both_error_event (without delivered_event_fields "text")
      && both_error_event (without delivered_event_fields "complete")
      && both_error_event
           (set_field delivered_event_fields "complete" (str "true"))
      && both_error_event (without delivered_event_fields "turn_id")
      && both_error_event
           (set_field delivered_event_fields "origin" (str "heartbeatt"))
      && both_error_event (without delivered_event_fields "acceptance_order")
      && both_error_event
           (set_field delivered_event_fields "acceptance_order" J.Null)
      && both_ok_event delivered_event_fields );
    ( "event_delivered_source_provenance_strict",
      both_error_event
           (set_field delivered_event_fields "retained_source"
              (obj (without source_fields "complete")))
      && both_error_event
           (set_field delivered_event_fields "retained_source"
              (obj (set_field source_fields "complete" (str "true"))))
      && both_error_event
           (set_field delivered_event_fields "retained_source"
              (obj
                 (set_field source_fields "id"
                    (obj
                       [
                         ("message_id", str "msg-1");
                         ("turn_id", str "turn-1");
                         ("role", str "system");
                       ]))))
      && both_error_event
           (set_field delivered_event_fields "retained_source"
              (obj
                 (set_field source_fields "id"
                    (obj [ ("turn_id", str "turn-1"); ("role", str "user") ]))))
      && both_error_event
           (set_field delivered_event_fields "retained_source"
              (obj (set_field source_fields "revision" (num 7))))
      && both_error_event
           (set_field delivered_event_fields "retained_source"
              (obj (dup source_fields "complete" (J.Bool false))))
      && both_ok_event (without delivered_event_fields "retained_source")
      && both_ok_event
           (set_field delivered_event_fields "retained_source" J.Null) );
    ( "event_audio_evidence_strict",
      both_error_event (without audio_event_fields "evidence")
      && both_error_event
           (set_field audio_event_fields "evidence"
              (obj (without audio_fields "model")))
      && both_error_event
           (set_field audio_event_fields "evidence"
              (obj (dup audio_fields "provider" (str "provider-2"))))
      && both_error_event (dup audio_event_fields "evidence" (obj audio_fields))
      && both_ok_event audio_event_fields );
    ( "event_tag_strict",
      both_error_event (set_field answer_event_fields "type" (str "verified"))
      && both_error_event (set_field answer_event_fields "type" (num 1))
      && both_error_event (without answer_event_fields "type")
      && both_error_event (dup answer_event_fields "type" (str "verified_answer"))
      && both_error_event
           (dup delivered_event_fields "type"
              (str "delivered_assistant_message")) );
    ( "typed_message_id_absent_is_none",
      (match
         typed_checkpoint
           (with_message (without ordered_message_fields "message_id"))
       with
       | Ok ctx -> (
           match ctx.History.rc_user_messages with
           | [ entry ] ->
               entry.History.ord_value.History.rum_message_id = None
           | _ -> false)
       | Error _ -> false)
      && both_ok_checkpoint
           (with_message (without ordered_message_fields "message_id"))
      && both_ok_checkpoint
           (with_message (set_field ordered_message_fields "message_id" J.Null))
      && both_ok_event (without delivered_event_fields "message_id") );
    ( "typed_checkpoint_defaults_control",
      (match
         typed_checkpoint
           [
             ("verified_answers", J.Array [ obj ordered_answer_fields ]);
             ("incomplete", J.Bool true);
           ]
       with
       | Ok ctx ->
           ctx.History.rc_verified_answers_incomplete
           && ctx.History.rc_user_messages_incomplete
           && ctx.History.rc_user_messages = []
           && ctx.History.rc_assistant_messages = []
           && not ctx.History.rc_assistant_messages_incomplete
           && ctx.History.rc_next_order = 0L
           && ctx.History.rc_sender_deliveries = []
           && ctx.History.rc_accepted_file_audio = None
           && ctx.History.rc_message_retention = None
       | Error _ -> false)
      && both_ok_checkpoint
           [
             ("verified_answers", J.Array []);
             ("incomplete", J.Bool false);
           ] );
    ( "typed_event_defaults_control",
      (match typed_event (without answer_event_fields "acceptance_order") with
       | Ok (History.Event_verified_answer { acceptance_order; _ }) ->
           acceptance_order = None
       | _ -> false)
      && (match
            typed_event (without delivered_event_fields "retained_source")
          with
          | Ok
              (History.Event_delivered_assistant_message
                 { retained_source; message; _ }) ->
              retained_source = None
              && message.History.rum_origin = History.Origin_heartbeat
          | _ -> false)
      && (match
            typed_event
              (without (without delivered_event_fields "origin") "phase")
          with
          | Ok (History.Event_delivered_assistant_message { message; _ }) ->
              message.History.rum_origin = History.Origin_user
              && message.History.rum_phase = None
              && J.find "origin" (History.retained_user_message_to_json message)
                 = None
              && J.find "phase" (History.retained_user_message_to_json message)
                 = None
              && J.find "message_id"
                   (History.retained_user_message_to_json
                      { message with History.rum_message_id = None })
                 = Some J.Null
          | _ -> false) );
    ( "checkpoint_unknown_ignored_control",
      both_ok_checkpoint
        (checkpoint_fields @ [ ("future", num 1); ("future", num 2) ])
      && both_ok_checkpoint
           (with_answer (ordered_answer_fields @ [ ("future", num 1) ]))
      && both_ok_checkpoint
           (with_message (ordered_message_fields @ [ ("future", num 1) ])) );
    ( "checkpoint_file_ids_btree_control",
      (match
         typed_checkpoint
           (set_field checkpoint_fields "accepted_file_audio"
              (obj
                 (set_field audio_fields "file_ids"
                    (J.Array [ str "file-b"; str "file-a"; str "file-b" ]))))
       with
       | Ok ctx -> (
           match ctx.History.rc_accepted_file_audio with
           | Some audio ->
               audio.History.afa_file_ids = [ "file-a"; "file-b" ]
           | None -> false)
       | Error _ -> false)
      && both_ok_event
           (set_field audio_event_fields "evidence"
              (obj
                 (set_field audio_fields "file_ids"
                    (J.Array [ str "file-b"; str "file-b" ])))) );
    ( "event_unknown_ignored_control",
      both_ok_event (answer_event_fields @ [ ("future", num 1); ("future", num 2) ])
      && both_ok_event (delivered_event_fields @ [ ("future", num 1) ])
      && both_ok_event (audio_event_fields @ [ ("future", num 1) ]) );
    ( "wire_roundtrip",
      (match typed_checkpoint checkpoint_fields with
       | Ok ctx -> (
           match
             Typed.retained_context_strict_of_json
               (History.retained_context_to_json ctx)
           with
           | Ok again -> again = ctx
           | Error _ -> false)
       | Error _ -> false)
      && (match typed_event delivered_event_fields with
          | Ok event -> (
              match
                Typed.retained_context_event_strict_of_json
                  (History.retained_event_typed_to_json event)
              with
              | Ok again -> again = event
              | Error _ -> false)
          | Error _ -> false)
      && (match compacted checkpoint_fields with
          | Ok (Rollout.Item_compacted item) ->
              item.Rollout.retained_context = Some (obj checkpoint_fields)
          | _ -> false) );
    ( "wiring_registry_and_gate",
      List.length wiring_registry = 8
      && is_error
           (retained_context_gate
              (line "retained_context"
                 (without answer_event_fields "call_id")))
      && is_ok (retained_context_gate (line "retained_context" answer_event_fields))
      && is_error
           (retained_context_gate
              (line "compacted"
                 [
                   ("message", str "summary");
                   ( "retained_context",
                     obj (without checkpoint_fields "incomplete") );
                 ])) );
  ]

let check_count = List.length checks
