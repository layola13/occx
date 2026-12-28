(* Protocol round 67: adversarial negative probes over the
   turn-input wire (protocol/src/turn_input.rs TurnInput /
   AnnotatedResponseItem / ResponseItemAnnotations /
   InjectedResponseItem / ItemRetention / TurnAttribution).
   Primary occurrence census is complete; rounds 48-66 closed
   the event, rollout, response-item, session/turn, user-input
   and model-catalog wires. This round covers the submission
   surface a forged / corrupted turn payload could use to
   smuggle provenance or retention: TurnAttribution lineage
   (turn / parent / root ids, initiating agent path), the
   retain / kind annotations that keep a function-call output
   in later context, the wrapped injected-item retention
   policy, and the externally tagged TurnInput arms (whose
   codec was absent and is added strict this round). Each
   probe is a wire that necessarily violates an upstream serde
   constraint and asserts interception on the main path
   (Proto.turn_attribution_of_json_result inside turn_started,
   Surface.annotated/injected/turn_input_of_json) or the gate
   sub-path, never a fail-open default: duplicate known fields
   must not let the first spelling win, required Option fields
   without a serde default must not be fabricated as None, a
   wrong-typed retain flag or unknown annotation kind must not
   degrade to false / None, and the serde(skip) retention
   variant must not be spellable on the wire. Controls pin
   upstream defaults and degradations: client_turn_id and the
   annotation fields carry serde defaults, required Options
   accept null, unknown extra / duplicate unknown fields are
   ignored, a raw injected item ignores a forged retention
   sibling, and the wrapped injected form goes through
   serde_json::Value upstream so duplicate keys collapse
   last-spelling-wins (not a duplicate-field error).
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Surface = Codex_protocol_turn_permission_event_surface
module Aux = Codex_protocol_auxiliary_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* turn_started attribution, submission *)
  | Gate_connected_round67

let wiring_registry =
  [
    ("turn_attribution_of_json_result", Reached_inside_protocol);
    ("response_item_annotations_of_json", Reached_inside_protocol);
    ("annotated_response_item_of_json", Reached_inside_protocol);
    ("injected_response_item_of_json", Reached_inside_protocol);
    ("turn_input_of_json", Reached_inside_protocol);
    ("turn_input_gate", Gate_connected_round67);
  ]

(* Gate sub-path: a turn input off the wire is only honoured
   when it parses strictly. *)
let turn_input_gate json = Surface.turn_input_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let str s = J.String s

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields
let dup fields key value = fields @ [ (key, value) ]

let attribution_fields =
  [
    ("turn_id", str "turn-1");
    ("client_turn_id", str "client-1");
    ("turn_trigger", str "user");
    ("parent_turn_id", J.Null);
    ("initiating_agent_path", str "/root/worker_1");
    ("root_turn_id", str "turn-1");
  ]

let attribution fields = Proto.turn_attribution_of_json_result (obj fields)

let message_item =
  obj
    [
      ("type", str "message");
      ("role", str "user");
      ( "content",
        J.Array [ obj [ ("type", str "input_text"); ("text", str "hi") ] ] );
    ]

let annotations_fields = [ ("retain", J.Bool true); ("kind", str "delegation") ]

let annotated_fields =
  [ ("item", message_item); ("annotations", obj annotations_fields) ]

let annotated fields = Surface.annotated_response_item_of_json (obj fields)
let annotations fields = Surface.response_item_annotations_of_json (obj fields)

let injected_fields = [ ("item", message_item); ("retention", str "always") ]
let injected fields = Surface.injected_response_item_of_json (obj fields)

let user_input_fields =
  [
    ( "content",
      J.Array [ obj [ ("type", str "text"); ("text", str "hi") ] ] );
    ("client_id", str "client-1");
  ]

let turn_input variant fields =
  Surface.turn_input_of_json (obj [ (variant, obj fields) ])

let inter_agent_fields =
  [
    ("author", str "/root");
    ("recipient", str "/root/worker_1");
    ("content", str "do it");
    ("trigger_turn", J.Bool true);
  ]

let checks =
  [
    ( "attribution_dup_identity_not_first_spelling",
      is_error (attribution (dup attribution_fields "turn_id" (str "forged")))
      && is_error
           (attribution (dup attribution_fields "root_turn_id" (str "forged")))
      && is_ok (attribution attribution_fields) );
    ( "attribution_turn_id_not_fabricated",
      is_error (attribution (without attribution_fields "turn_id"))
      && is_error
           (attribution (set_field attribution_fields "turn_id" (J.Number "1")))
      && is_error (attribution (set_field attribution_fields "turn_id" J.Null))
    );
    ( "attribution_required_option_trigger_parent_absent",
      is_error (attribution (without attribution_fields "turn_trigger"))
      && is_error (attribution (without attribution_fields "parent_turn_id")) );
    ( "attribution_required_option_root_initiating_absent",
      is_error (attribution (without attribution_fields "root_turn_id"))
      && is_error
           (attribution (without attribution_fields "initiating_agent_path")) );
    ( "attribution_required_option_wrong_type",
      is_error
        (attribution (set_field attribution_fields "turn_trigger" (J.Bool true)))
      && is_error
           (attribution
              (set_field attribution_fields "parent_turn_id" (J.Number "1")))
      && is_error
           (attribution
              (set_field attribution_fields "root_turn_id" (J.Array []))) );
    ( "attribution_forged_agent_path",
      List.for_all
        (fun path ->
          is_error
            (attribution
               (set_field attribution_fields "initiating_agent_path" (str path))))
        [ "worker_1"; "/etc/passwd"; "/root/../etc"; "/root/Worker";
          "/root/worker_1/"; "/morpheus/worker_1"; ""; "/root/root" ] );
    ( "attribution_controls_defaults_and_nulls",
      is_ok (attribution (without attribution_fields "client_turn_id"))
      && is_ok
           (attribution
              (set_field
                 (set_field attribution_fields "turn_trigger" J.Null)
                 "initiating_agent_path" J.Null))
      && is_ok
           (attribution
              (set_field attribution_fields "initiating_agent_path"
                 (str "/morpheus")))
      && is_ok
           (attribution
              (dup (dup attribution_fields "future" (str "a")) "future"
                 (str "b"))) );
    ( "annotations_retain_wrong_type_not_false",
      is_error (annotations (set_field annotations_fields "retain" (str "true")))
      && is_error
           (annotations (set_field annotations_fields "retain" (J.Number "1")))
      && is_error (annotations (set_field annotations_fields "retain" J.Null))
    );
    ( "annotations_kind_unknown_not_none",
      is_error (annotations (set_field annotations_fields "kind" (str "prompt")))
      && is_error
           (annotations (set_field annotations_fields "kind" (str "tool_result")))
      && is_error
           (annotations (set_field annotations_fields "kind" (J.Number "1"))) );
    ( "annotations_dup_not_first_spelling",
      is_error (annotations (dup annotations_fields "retain" (J.Bool false)))
      && is_error (annotations (dup annotations_fields "kind" (str "automation")))
    );
    ( "annotated_annotations_non_object_not_default",
      is_error (annotated (set_field annotated_fields "annotations" J.Null))
      && is_error
           (annotated (set_field annotated_fields "annotations" (str "retain")))
      && is_error
           (annotated (set_field annotated_fields "annotations" (J.Array []))) );
    ( "annotated_dup_not_first_spelling",
      is_error (annotated (dup annotated_fields "item" message_item))
      && is_error
           (annotated
              (dup annotated_fields "annotations"
                 (obj [ ("retain", J.Bool false) ]))) );
    ( "annotated_item_not_fabricated",
      is_error (annotated (without annotated_fields "item"))
      && is_error (annotated (set_field annotated_fields "item" J.Null))
      && is_error
           (annotated
              (set_field annotated_fields "item"
                 (obj [ ("type", str "message") ]))) );
    ( "annotated_controls_defaults",
      (match annotated (without annotated_fields "annotations") with
       | Ok a -> not a.Surface.annotations.retain && a.annotations.kind = None
       | Error _ -> false)
      && is_ok (annotated (set_field annotated_fields "annotations" (obj [])))
      && is_ok
           (annotated
              (set_field annotated_fields "annotations"
                 (obj [ ("kind", J.Null) ])))
      && is_ok (annotated (dup annotated_fields "future" (str "x"))) );
    ( "injected_retention_unknown_not_spellable",
      is_error (injected (set_field injected_fields "retention" (str "unspecified")))
      && is_error
           (injected (set_field injected_fields "retention" (str "always_in_thread")))
      && is_error (injected (set_field injected_fields "retention" (str "forever")))
    );
    ( "injected_retention_absent_or_wrong_type",
      is_error (injected (without injected_fields "retention"))
      && is_error
           (injected (set_field injected_fields "retention" (J.Bool true)))
      && is_error (injected (set_field injected_fields "retention" J.Null)) );
    ( "injected_item_not_fabricated",
      is_error (injected (without injected_fields "item"))
      && is_error (injected (set_field injected_fields "item" (str "message")))
      && is_error
           (injected
              (set_field injected_fields "item"
                 (obj [ ("type", str "message") ]))) );
    ( "injected_raw_form_controls",
      (match
         Surface.injected_response_item_of_json
           (obj
              [
                ("type", str "message");
                ("role", str "user");
                ( "content",
                  J.Array
                    [ obj [ ("type", str "input_text"); ("text", str "hi") ] ]
                );
                ("retention", str "always");
              ])
       with
       | Ok injected -> injected.Surface.retention = Aux.Retention_unspecified
       | Error _ -> false)
      && is_error
           (Surface.injected_response_item_of_json
              (obj [ ("type", J.Null); ("item", message_item);
                     ("retention", str "always") ])) );
    ( "injected_wrapped_duplicate_keys_last_wins",
      (match
         injected (dup injected_fields "retention" (str "default"))
       with
       | Ok injected -> injected.Surface.retention = Aux.Retention_default
       | Error _ -> false)
      && is_ok (injected (dup injected_fields "future" (str "x"))) );
    ( "turn_input_user_arm_strict",
      is_error (turn_input "UserInput" (without user_input_fields "content"))
      && is_error
           (turn_input "UserInput"
              (set_field user_input_fields "content" (str "hi")))
      && is_error (turn_input "UserInput" (without user_input_fields "client_id"))
      && is_error
           (turn_input "UserInput"
              (set_field user_input_fields "client_id" (J.Number "1")))
      && is_error
           (turn_input "UserInput" (dup user_input_fields "client_id" J.Null)) );
    ( "turn_input_user_content_element_strict",
      is_error
        (turn_input "UserInput"
           (set_field user_input_fields "content"
              (J.Array [ obj [ ("type", str "skill"); ("name", str "s") ] ])))
      && is_error
           (turn_input "UserInput"
              (set_field user_input_fields "content"
                 (J.Array [ obj [ ("type", str "telepathy") ] ])))
      && is_error
           (turn_input "UserInput"
              (set_field user_input_fields "content" (J.Array [ str "hi" ]))) );
    ( "turn_input_response_and_annotated_arms_strict",
      is_error
        (Surface.turn_input_of_json
           (obj [ ("ResponseItem", obj [ ("type", str "message") ]) ]))
      && is_error
           (turn_input "AnnotatedResponseItem"
              (set_field annotated_fields "annotations"
                 (obj [ ("retain", str "yes") ])))
      && is_error
           (turn_input "AnnotatedResponseItem"
              (without annotated_fields "item")) );
    ( "turn_input_inter_agent_arm_strict",
      is_error
        (turn_input "InterAgentCommunication"
           (set_field inter_agent_fields "author" (str "root")))
      && is_error
           (turn_input "InterAgentCommunication"
              (without inter_agent_fields "trigger_turn"))
      && is_error
           (turn_input "InterAgentCommunication"
              (dup inter_agent_fields "recipient" (str "/root/other"))) );
    ( "turn_input_externally_tagged_shape",
      is_error
        (Surface.turn_input_of_json
           (obj
              [
                ("UserInput", obj user_input_fields);
                ("ResponseItem", message_item);
              ]))
      && is_error
           (Surface.turn_input_of_json
              (obj [ ("user_input", obj user_input_fields) ]))
      && is_error (Surface.turn_input_of_json (str "UserInput"))
      && is_error (Surface.turn_input_of_json (obj [ ("UserInput", J.Null) ]))
      && is_error (Surface.turn_input_of_json (obj [])) );
    ( "turn_input_controls_all_arms",
      is_ok (turn_input "UserInput" user_input_fields)
      && is_ok
           (turn_input "UserInput"
              (set_field user_input_fields "client_id" J.Null))
      && is_ok
           (Surface.turn_input_of_json (obj [ ("ResponseItem", message_item) ]))
      && is_ok (turn_input "AnnotatedResponseItem" annotated_fields)
      && is_ok (turn_input "InterAgentCommunication" inter_agent_fields)
      && is_ok
           (turn_input "UserInput" (dup user_input_fields "future" (str "x"))) );
    ( "turn_input_gate_intercepts_forged_client_id",
      is_error
        (turn_input_gate
           (obj
              [
                ( "UserInput",
                  obj (dup user_input_fields "client_id" (str "forged")) );
              ]))
      && is_ok
           (turn_input_gate (obj [ ("UserInput", obj user_input_fields) ])) );
  ]

let check_count = List.length checks
