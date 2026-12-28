(* Protocol round 71: adversarial negative probes over the
   request-user-input wire (protocol/src/request_user_input.rs
   RequestUserInputArgs / Question / Option / Answer /
   Response / Event). Primary occurrence census is complete;
   round 53 closed the event envelope strict form, but against
   the upstream custom Deserialize it overshot: the wire
   struct reads isBlocking as Option<bool> unwrap_or(true)
   and autoResolutionMs / options as plain Option, so a
   missing (or null) isBlocking is legacy-true and a missing
   autoResolutionMs / options is None (upstream
   request_user_input_tests.rs pins the legacy default).
   The model-emitted Args and the client Response had types
   but no decoder at all. Each probe is a wire that
   necessarily violates an upstream serde constraint (or a
   control pinning an upstream default) and asserts
   interception / the exact default on the main path
   (Payloads.request_user_input_args_of_json,
   Payloads.request_user_input_response_of_json,
   Proto.event_msg_of_json) or the gate sub-path, never a
   fail-open downgrade: Args isBlocking is a plain bool
   (missing / null / wrong type errors, unlike the event),
   autoResolutionMs is u64 (negative / float / string
   errors), duplicate known fields error on every derive
   struct, unknown fields are ignored (no
   deny_unknown_fields anywhere on this wire), a forged
   reply_id never crosses the event wire, and serialization
   skips None autoResolutionMs / options and never emits
   reply_id. ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Payloads = Codex_event_payloads

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event envelope, question codec *)
  | Gate_connected_round71

let wiring_registry =
  [
    ("request_user_input_args_of_json", Gate_connected_round71);
    ("request_user_input_args_to_json", Gate_connected_round71);
    ("request_user_input_response_of_json", Gate_connected_round71);
    ("request_user_input_response_to_json", Gate_connected_round71);
    ("request_user_input event payload", Reached_inside_protocol);
    ("request_user_input_gate", Gate_connected_round71);
  ]

(* Gate sub-path: model-emitted question arguments are only
   honoured when they parse strictly. *)
let request_user_input_gate json =
  Payloads.request_user_input_args_of_json json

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

let option_fields = [ ("label", str "Yes"); ("description", str "Continue.") ]

let question_fields =
  [
    ("id", str "q1");
    ("header", str "Confirm");
    ("question", str "Continue?");
    ("isOther", J.Bool true);
    ("isSecret", J.Bool false);
    ("options", J.Array [ obj option_fields ]);
  ]

let args_fields =
  [
    ("questions", J.Array [ obj question_fields ]);
    ("isBlocking", J.Bool true);
    ("autoResolutionMs", num 60000);
  ]

let args fields = Payloads.request_user_input_args_of_json (obj fields)

let with_question fields =
  set_field args_fields "questions" (J.Array [ obj fields ])

let event_fields =
  [
    ("type", str "request_user_input");
    ("call_id", str "call-1");
    ("turn_id", str "turn-1");
    ("questions", J.Array [ obj question_fields ]);
    ("isBlocking", J.Bool true);
    ("autoResolutionMs", num 60000);
  ]

let event fields = Proto.event_msg_of_json (obj fields)

let event_blocking fields =
  match event fields with
  | Ok (Proto.RequestUserInput_event e) -> Some e.Proto.is_blocking
  | _ -> None

let response_fields =
  [
    ( "answers",
      obj [ ("q1", obj [ ("answers", J.Array [ str "Yes" ]) ]) ] );
  ]

let response fields =
  Payloads.request_user_input_response_of_json (obj fields)

let checks =
  [
    ( "args_missing_is_blocking_rejected",
      is_error (args (without args_fields "isBlocking"))
      && is_error (args (set_field args_fields "isBlocking" J.Null))
      && is_ok (args args_fields) );
    ( "args_is_blocking_wrong_type_rejected",
      is_error (args (set_field args_fields "isBlocking" (str "true")))
      && is_error (args (set_field args_fields "isBlocking" (num 1)))
      && is_error
           (args
              (without args_fields "isBlocking"
              @ [ ("is_blocking", J.Bool true) ])) );
    ( "args_missing_questions_rejected",
      is_error (args (without args_fields "questions"))
      && is_error (args [])
      && is_error (args (set_field args_fields "questions" J.Null)) );
    ( "args_questions_wrong_type_rejected",
      is_error (args (set_field args_fields "questions" (obj question_fields)))
      && is_error (args (set_field args_fields "questions" (str "q1")))
      && is_error
           (args (set_field args_fields "questions" (J.Array [ str "q1" ])))
      && is_error
           (args (set_field args_fields "questions" (J.Array [ J.Null ]))) );
    ( "args_auto_resolution_ms_u64_strict",
      is_error (args (set_field args_fields "autoResolutionMs" (num (-1))))
      && is_error
           (args (set_field args_fields "autoResolutionMs" (J.Number "1.5")))
      && is_error (args (set_field args_fields "autoResolutionMs" (str "60")))
      && is_error (args (set_field args_fields "autoResolutionMs" (J.Bool true)))
      && is_ok (args (set_field args_fields "autoResolutionMs" (num 0))) );
    ( "args_auto_resolution_ms_absent_or_null_none",
      (match args (without args_fields "autoResolutionMs") with
       | Ok a -> a.Payloads.ruia_auto_resolution_ms = None
       | Error _ -> false)
      && (match args (set_field args_fields "autoResolutionMs" J.Null) with
          | Ok a -> a.Payloads.ruia_auto_resolution_ms = None
          | Error _ -> false)
      && (match args args_fields with
          | Ok a -> a.Payloads.ruia_auto_resolution_ms = Some 60000L
          | Error _ -> false) );
    ( "args_duplicate_known_field_rejected",
      is_error (args (dup args_fields "isBlocking" (J.Bool false)))
      && is_error (args (dup args_fields "questions" (J.Array [])))
      && is_error (args (dup args_fields "autoResolutionMs" J.Null)) );
    ( "args_unknown_field_ignored_control",
      (match args (args_fields @ [ ("future", J.Bool true) ]) with
       | Ok a -> a.Payloads.ruia_is_blocking
       | Error _ -> false)
      && is_ok (args (args_fields @ [ ("call_id", str "call-1") ])) );
    ( "question_required_strings_strict",
      is_error (args (with_question (without question_fields "id")))
      && is_error (args (with_question (without question_fields "header")))
      && is_error (args (with_question (without question_fields "question")))
      && is_error (args (with_question (set_field question_fields "id" (num 1))))
      && is_error
           (args (with_question (set_field question_fields "header" J.Null))) );
    ( "question_is_other_is_secret_default_bool_strict",
      is_error
           (args (with_question (set_field question_fields "isOther" (str "true"))))
      && is_error
           (args (with_question (set_field question_fields "isSecret" J.Null)))
      && is_error
           (args (with_question (set_field question_fields "isOther" (num 1))))
      && (match
            args
              (with_question
                 (without question_fields "isOther"
                 @ [ ("is_other", J.Bool true) ]))
          with
          | Ok a -> (
              match a.Payloads.ruia_questions with
              | [ q ] -> not q.Payloads.ruiq_is_other
              | _ -> false)
          | Error _ -> false)
      && (match
            args
              (with_question
                 (without (without question_fields "isOther") "isSecret"))
          with
          | Ok a -> (
              match a.Payloads.ruia_questions with
              | [ q ] -> (not q.Payloads.ruiq_is_other) && not q.Payloads.ruiq_is_secret
              | _ -> false)
          | Error _ -> false) );
    ( "question_options_absent_or_null_none",
      (match args (with_question (without question_fields "options")) with
       | Ok a -> (
           match a.Payloads.ruia_questions with
           | [ q ] -> q.Payloads.ruiq_options = None
           | _ -> false)
       | Error _ -> false)
      && (match args (with_question (set_field question_fields "options" J.Null)) with
          | Ok a -> (
              match a.Payloads.ruia_questions with
              | [ q ] -> q.Payloads.ruiq_options = None
              | _ -> false)
          | Error _ -> false) );
    ( "question_options_wrong_type_rejected",
      is_error (args (with_question (set_field question_fields "options" (obj option_fields))))
      && is_error
           (args
              (with_question
                 (set_field question_fields "options" (J.Array [ str "Yes" ]))))
      && is_error
           (args
              (with_question
                 (set_field question_fields "options"
                    (J.Array [ obj (without option_fields "label") ]))))
      && is_error
           (args
              (with_question
                 (set_field question_fields "options"
                    (J.Array
                       [ obj (set_field option_fields "description" (num 1)) ])))) );
    ( "question_duplicate_known_field_rejected",
      is_error (args (with_question (dup question_fields "id" (str "q2"))))
      && is_error
           (args (with_question (dup question_fields "options" J.Null)))
      && is_error
           (args
              (with_question
                 (set_field question_fields "options"
                    (J.Array [ obj (dup option_fields "label" (str "No")) ])))) );
    ( "event_missing_is_blocking_defaults_true",
      event_blocking (without event_fields "isBlocking") = Some true
      && event_blocking (set_field event_fields "isBlocking" J.Null) = Some true
      && event_blocking (set_field event_fields "isBlocking" (J.Bool false))
         = Some false );
    ( "event_is_blocking_wrong_type_rejected",
      is_error (event (set_field event_fields "isBlocking" (str "true")))
      && is_error (event (set_field event_fields "isBlocking" (num 1)))
      && is_error (event (dup event_fields "isBlocking" (J.Bool false))) );
    ( "event_auto_resolution_ms_absent_none_and_u64_strict",
      (match event (without event_fields "autoResolutionMs") with
       | Ok (Proto.RequestUserInput_event e) -> e.Proto.auto_resolution_ms = None
       | _ -> false)
      && is_error (event (set_field event_fields "autoResolutionMs" (num (-1))))
      && is_error
           (event (set_field event_fields "autoResolutionMs" (J.Number "1.5")))
      && is_error (event (dup event_fields "autoResolutionMs" J.Null)) );
    ( "event_forged_reply_id_never_crosses_wire",
      (match
         event (event_fields @ [ ("reply_id", str "00000000-0000-0000-0000-000000000001") ])
       with
       | Ok (Proto.RequestUserInput_event e) ->
           e.Proto.reply_id = None
           && J.find "reply_id" (Proto.event_msg_to_json (Proto.RequestUserInput_event e))
              = None
       | _ -> false)
      && is_ok (event event_fields) );
    ( "event_questions_and_call_id_strict",
      is_error (event (without event_fields "questions"))
      && is_error (event (without event_fields "call_id"))
      && is_error (event (set_field event_fields "call_id" (num 1)))
      && is_error (event (dup event_fields "call_id" (str "call-2")))
      && is_error
           (event
              (set_field event_fields "questions"
                 (J.Array [ obj (without question_fields "id") ])))
      && is_ok
           (event
              (set_field event_fields "questions"
                 (J.Array [ obj (without question_fields "options") ]))) );
    ( "event_turn_id_default_string_strict",
      (match event (without event_fields "turn_id") with
       | Ok (Proto.RequestUserInput_event e) -> e.Proto.turn_id = ""
       | _ -> false)
      && is_error (event (set_field event_fields "turn_id" (num 7)))
      && is_error (event (set_field event_fields "turn_id" J.Null)) );
    ( "response_missing_or_wrong_answers_rejected",
      is_error (response [])
      && is_error (response [ ("answers", J.Null) ])
      && is_error (response [ ("answers", J.Array []) ])
      && is_error (response [ ("answers", str "Yes") ])
      && is_ok (response response_fields) );
    ( "response_answer_shape_strict",
      is_error (response [ ("answers", obj [ ("q1", obj []) ]) ])
      && is_error
           (response [ ("answers", obj [ ("q1", obj [ ("answers", str "Yes") ]) ]) ])
      && is_error
           (response
              [ ("answers", obj [ ("q1", obj [ ("answers", J.Array [ num 1 ]) ]) ]) ])
      && is_error (response [ ("answers", obj [ ("q1", str "Yes") ]) ])
      && is_error
           (response
              [
                ( "answers",
                  obj
                    [
                      ( "q1",
                        obj
                          [
                            ("answers", J.Array [ str "Yes" ]);
                            ("answers", J.Array [ str "No" ]);
                          ] );
                    ] );
              ]) );
    ( "response_duplicate_top_field_rejected_map_key_last_wins",
      is_error (response (dup response_fields "answers" (obj [])))
      && (match
            response
              [
                ( "answers",
                  obj
                    [
                      ("q1", obj [ ("answers", J.Array [ str "Yes" ]) ]);
                      ("q1", obj [ ("answers", J.Array [ str "No" ]) ]);
                    ] );
              ]
          with
          | Ok r ->
              r.Payloads.ruir_answers
              = [ ("q1", { Payloads.ruia_answers = [ "No" ] }) ]
          | Error _ -> false) );
    ( "response_unknown_field_ignored_and_empty_control",
      is_ok (response (response_fields @ [ ("future", J.Bool true) ]))
      && (match response [ ("answers", obj []) ] with
          | Ok r -> r.Payloads.ruir_answers = []
          | Error _ -> false)
      && (match response response_fields with
          | Ok r ->
              Payloads.request_user_input_response_of_json
                (Payloads.request_user_input_response_to_json r)
              = Ok r
          | Error _ -> false) );
    ( "args_serialization_skips_none_and_roundtrips",
      (match args (without args_fields "autoResolutionMs") with
       | Ok a ->
           let json = Payloads.request_user_input_args_to_json a in
           J.find "autoResolutionMs" json = None
           && J.find "isBlocking" json = Some (J.Bool true)
           && Payloads.request_user_input_args_of_json json = Ok a
       | Error _ -> false)
      && (match args args_fields with
          | Ok a ->
              Payloads.request_user_input_args_of_json
                (Payloads.request_user_input_args_to_json a)
              = Ok a
          | Error _ -> false)
      && (match args (with_question (without question_fields "options")) with
          | Ok a -> (
              match J.find "questions" (Payloads.request_user_input_args_to_json a) with
              | Some (J.Array [ q ]) -> J.find "options" q = None
              | _ -> false)
          | Error _ -> false) );
    ( "gate_intercepts_forged_args",
      is_error (request_user_input_gate (obj (without args_fields "isBlocking")))
      && is_error
           (request_user_input_gate
              (obj (set_field args_fields "autoResolutionMs" (num (-5)))))
      && is_ok (request_user_input_gate (obj args_fields)) );
    ( "controls_valid_wire_roundtrip",
      (match args args_fields with
       | Ok a ->
           List.length a.Payloads.ruia_questions = 1 && a.Payloads.ruia_is_blocking
       | Error _ -> false)
      && (match event event_fields with
          | Ok e -> Proto.event_msg_of_json (Proto.event_msg_to_json e) = Ok e
          | Error _ -> false)
      && List.length wiring_registry = 6 );
  ]

let check_count = List.length checks
