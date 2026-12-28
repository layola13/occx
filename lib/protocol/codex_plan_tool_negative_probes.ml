(* Protocol round 70: adversarial negative probes over the
   plan-tool wire (protocol/src/plan_tool.rs StepStatus /
   PlanItemArg / UpdatePlanArgs). Primary occurrence census
   is complete; round 55 already closed the plan_update event
   envelope in codex_protocol_types.ml. This round covers
   what that left: the update_plan tool arguments a model
   emits (core parse_update_plan_arguments is a bare
   serde_json::from_str::<UpdatePlanArgs>), whose decoder in
   codex_event_payloads.ml was fully fail-open -- it never
   returned Error: a missing / wrong-typed plan degraded to
   an empty plan, a missing / wrong-typed step to "", a
   bogus / missing / wrong-typed status silently to pending,
   a wrong-typed explanation cleared to None, and the
   deny_unknown_fields boundary on both structs was ignored
   (forged extra fields, duplicate known fields first-win).
   Serialization also omitted a None explanation, where
   upstream Option without skip_serializing_if emits null
   (the event layer patched the null back in). Each probe
   is a wire that necessarily violates an upstream serde
   constraint and asserts interception on the main path
   (Payloads.update_plan_args_of_json, Proto.event_msg_of_json)
   or the gate sub-path, never a fail-open default. Controls
   pin upstream semantics: explanation is serde(default)
   Option (absent or null is None, present string is Some),
   an empty plan and an empty step string are valid (no
   upstream validation), all three snake_case statuses parse
   distinctly, and canonical serialization always carries
   explanation (null when None) with wire roundtrip. The
   tools track keeps its own parse_update_plan_args copy;
   overlap registered only, nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Payloads = Codex_event_payloads

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* plan_update event, serde-attr surfaces *)
  | Gate_connected_round70

let wiring_registry =
  [
    ("update_plan_args_of_json", Reached_inside_protocol);
    ("update_plan_args_to_json", Reached_inside_protocol);
    ("plan_update event payload", Reached_inside_protocol);
    ("update_plan_gate", Gate_connected_round70);
  ]

(* Gate sub-path: plan arguments off the wire are only
   honoured when they parse strictly. *)
let update_plan_gate json = Payloads.update_plan_args_of_json json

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

let item_fields = [ ("step", str "write code"); ("status", str "in_progress") ]
let item2_fields = [ ("step", str "run tests"); ("status", str "pending") ]

let args_fields =
  [
    ("explanation", str "starting work");
    ("plan", J.Array [ obj item_fields; obj item2_fields ]);
  ]

let args fields = Payloads.update_plan_args_of_json (obj fields)

let with_item fields =
  set_field args_fields "plan" (J.Array [ obj fields; obj item2_fields ])

let event_fields = ("type", str "plan_update") :: args_fields

let checks =
  [
    ( "args_unknown_field_denied",
      is_error (args (args_fields @ [ ("future", J.Bool true) ]))
      && is_error (args (args_fields @ [ ("type", str "plan_update") ]))
      && is_error (args (args_fields @ [ ("steps", J.Array []) ]))
      && is_ok (args args_fields) );
    ( "item_unknown_field_denied",
      is_error (args (with_item (item_fields @ [ ("future", J.Bool true) ])))
      && is_error (args (with_item (item_fields @ [ ("id", str "1") ])))
      && is_error
           (args
              (set_field args_fields "plan"
                 (J.Array
                    [ obj item_fields; obj (item2_fields @ [ ("note", str "x") ]) ])))
      && is_ok (args args_fields) );
    ( "args_missing_plan_rejected",
      is_error (args (without args_fields "plan"))
      && is_error (args [ ("explanation", str "only this") ])
      && is_error (args []) );
    ( "plan_wrong_type_rejected",
      is_error (args (set_field args_fields "plan" (str "write code")))
      && is_error (args (set_field args_fields "plan" (obj item_fields)))
      && is_error (args (set_field args_fields "plan" J.Null))
      && is_error (args (set_field args_fields "plan" (num 2)))
      && is_error (args (set_field args_fields "plan" (J.Bool true))) );
    ( "plan_element_non_object_rejected",
      is_error
        (args (set_field args_fields "plan" (J.Array [ str "write code" ])))
      && is_error (args (set_field args_fields "plan" (J.Array [ J.Null ])))
      && is_error
           (args
              (set_field args_fields "plan"
                 (J.Array [ J.Array [ str "write code"; str "pending" ] ])))
      && is_error
           (args
              (set_field args_fields "plan"
                 (J.Array [ obj item_fields; num 1 ]))) );
    ( "item_missing_step_rejected",
      is_error (args (with_item (without item_fields "step")))
      && is_error (args (with_item [ ("status", str "completed") ])) );
    ( "step_wrong_type_rejected",
      is_error (args (with_item (set_field item_fields "step" (num 1))))
      && is_error (args (with_item (set_field item_fields "step" J.Null)))
      && is_error (args (with_item (set_field item_fields "step" (J.Bool true))))
      && is_error (args (with_item (set_field item_fields "step" (obj []))))
      && is_error
           (args (with_item (set_field item_fields "step" (J.Array [ str "a" ])))) );
    ( "item_missing_status_not_pending",
      is_error (args (with_item (without item_fields "status")))
      && is_error (args (with_item [ ("step", str "write code") ])) );
    ( "status_bogus_spelling_rejected",
      List.for_all
        (fun s ->
          is_error (args (with_item (set_field item_fields "status" (str s)))))
        [
          "done";
          "in-progress";
          "InProgress";
          "inProgress";
          "IN_PROGRESS";
          "complete";
          "";
          " pending";
        ] );
    ( "status_wrong_type_rejected",
      is_error (args (with_item (set_field item_fields "status" (num 1))))
      && is_error (args (with_item (set_field item_fields "status" J.Null)))
      && is_error
           (args (with_item (set_field item_fields "status" (J.Bool true))))
      && is_error
           (args
              (with_item
                 (set_field item_fields "status"
                    (obj [ ("in_progress", obj []) ])))) );
    ( "explanation_wrong_type_not_cleared",
      is_error (args (set_field args_fields "explanation" (num 1)))
      && is_error (args (set_field args_fields "explanation" (J.Bool true)))
      && is_error (args (set_field args_fields "explanation" (obj [])))
      && is_error
           (args (set_field args_fields "explanation" (J.Array [ str "why" ]))) );
    ( "duplicate_explanation_first_not_win",
      is_error (args (dup args_fields "explanation" (str "forged")))
      && is_error
           (args
              (dup (set_field args_fields "explanation" J.Null) "explanation"
                 (str "forged"))) );
    ( "duplicate_plan_first_not_win",
      is_error (args (dup args_fields "plan" (J.Array [])))
      && is_error
           (args
              (dup (set_field args_fields "plan" (J.Array [])) "plan"
                 (J.Array [ obj item_fields ]))) );
    ( "duplicate_step_first_not_win",
      is_error (args (with_item (dup item_fields "step" (str "forged")))) );
    ( "duplicate_status_first_not_win",
      is_error
        (args (with_item (dup item_fields "status" (str "completed"))))
      && is_error
           (args
              (with_item
                 (dup (set_field item_fields "status" (str "pending")) "status"
                    (str "completed")))) );
    ( "duplicate_unknown_field_denied",
      is_error
        (args (args_fields @ [ ("future", str "x"); ("future", str "y") ]))
      && is_error
           (args
              (with_item
                 (item_fields @ [ ("future", str "x"); ("future", str "y") ]))) );
    ( "args_non_object_rejected",
      is_error (Payloads.update_plan_args_of_json (J.Array []))
      && is_error (Payloads.update_plan_args_of_json J.Null)
      && is_error (Payloads.update_plan_args_of_json (str "plan"))
      && is_error (Payloads.update_plan_args_of_json (num 1))
      && is_error (Payloads.update_plan_args_of_json (J.Bool true)) );
    ( "explanation_absent_or_null_control",
      (match args (without args_fields "explanation") with
       | Ok a -> a.Payloads.upa_explanation = None
       | Error _ -> false)
      && (match args (set_field args_fields "explanation" J.Null) with
          | Ok a -> a.Payloads.upa_explanation = None
          | Error _ -> false)
      && (match args args_fields with
          | Ok a -> a.Payloads.upa_explanation = Some "starting work"
          | Error _ -> false)
      && (match args (set_field args_fields "explanation" (str "")) with
          | Ok a -> a.Payloads.upa_explanation = Some ""
          | Error _ -> false) );
    ( "empty_plan_and_step_control",
      (match args [ ("plan", J.Array []) ] with
       | Ok a -> a.Payloads.upa_plan = [] && a.Payloads.upa_explanation = None
       | Error _ -> false)
      && is_ok
           (args
              (with_item
                 [ ("step", str ""); ("status", str "completed") ]))
      && is_ok
           (args
              (with_item
                 [ ("step", str "写代码"); ("status", str "pending") ])) );
    ( "all_statuses_parse_distinctly_control",
      List.for_all
        (fun (wire, status) ->
          match
            args (with_item (set_field item_fields "status" (str wire)))
          with
          | Ok a -> (
              match a.Payloads.upa_plan with
              | first :: _ ->
                  first.Payloads.pia_status = status
                  && Payloads.step_status_to_string status = wire
                  && Payloads.step_status_of_string wire = Some status
              | [] -> false)
          | Error _ -> false)
        [
          ("pending", Payloads.Step_pending);
          ("in_progress", Payloads.Step_in_progress);
          ("completed", Payloads.Step_completed);
        ]
      && Payloads.step_status_of_string "done" = None );
    ( "serialization_explanation_null_when_none",
      (match args [ ("plan", J.Array []) ] with
       | Ok a ->
           let json = Payloads.update_plan_args_to_json a in
           J.find "explanation" json = Some J.Null
           && J.find "plan" json = Some (J.Array [])
           && Payloads.update_plan_args_of_json json = Ok a
       | Error _ -> false)
      && (match args (without args_fields "explanation") with
          | Ok a ->
              J.find "explanation" (Payloads.update_plan_args_to_json a)
              = Some J.Null
          | Error _ -> false) );
    ( "serialization_canonical_roundtrip",
      (match args args_fields with
       | Ok a ->
           Payloads.update_plan_args_to_json a = obj args_fields
           && Payloads.update_plan_args_of_json
                (Payloads.update_plan_args_to_json a)
              = Ok a
       | Error _ -> false) );
    ( "event_main_path_intercepts_forged_plan",
      is_ok (Proto.event_msg_of_json (obj event_fields))
      && is_error
           (Proto.event_msg_of_json
              (obj
                 (set_field event_fields "plan"
                    (J.Array
                       [
                         obj (set_field item_fields "status" (str "done"));
                       ]))))
      && is_error
           (Proto.event_msg_of_json
              (obj (event_fields @ [ ("future", J.Bool true) ])))
      && is_error
           (Proto.event_msg_of_json (obj (without event_fields "plan")))
      && is_error
           (Proto.event_msg_of_json
              (obj
                 (set_field event_fields "plan"
                    (J.Array [ obj (item_fields @ [ ("id", str "1") ]) ])))) );
    ( "event_explanation_absent_and_serialization_control",
      (match Proto.event_msg_of_json (obj (without event_fields "explanation")) with
       | Ok event ->
           let json = Proto.event_msg_to_json event in
           J.find "type" json = Some (str "plan_update")
           && J.find "explanation" json = Some J.Null
           && is_ok (Proto.event_msg_of_json json)
       | Error _ -> false)
      && (match Proto.event_msg_of_json (obj event_fields) with
          | Ok event -> Proto.event_msg_of_json (Proto.event_msg_to_json event) = Ok event
          | Error _ -> false) );
    ( "update_plan_gate_intercepts_forged_args",
      is_error
        (update_plan_gate
           (obj (with_item (set_field item_fields "status" (str "done")))))
      && is_error
           (update_plan_gate (obj (args_fields @ [ ("future", J.Bool true) ])))
      && is_error (update_plan_gate (obj (without args_fields "plan")))
      && is_ok (update_plan_gate (obj args_fields)) );
    ( "controls_valid_wire_roundtrip",
      (match args args_fields with
       | Ok a ->
           List.length a.Payloads.upa_plan = 2
           && Payloads.update_plan_args_of_json
                (Payloads.update_plan_args_to_json a)
              = Ok a
       | Error _ -> false)
      && List.length wiring_registry = 4 );
  ]

let check_count = List.length checks
